// Top de la placa Tang Nano 9K: reloj, reset (S1), 8 botones, TFT ILI9486 (16-bit), LEDs y UART.
// Es el UNICO archivo que conoce los pines y su polaridad.
module top_tn9k #(
    parameter int CLK_DIV_LOG2   = 2,       // CPU a 27 MHz / 2^N (2 = 6.75 MHz; 0 = 27 MHz)
    parameter int IMEM_WORDS     = 8192,    // memoria de instrucciones: 8192 palabras = 32 KiB
    parameter int RAM_WORDS      = 2048,    // RAM de datos: 2048 palabras = 8 KiB
    parameter int POR_BITS       = 16,      // reset al encender: 2^POR_BITS ciclos de 27 MHz
    parameter bit RST_ACTIVE_LOW = 1,       // boton S1 de reset: 1 = activo en bajo
    parameter bit BTN_ACTIVE_LOW = 1,       // botones a GND con pull-up interno: presionado = 0
    parameter int UART_BAUD      = 115200,  // velocidad del cargador por UART
    parameter int BOOT_TIMEOUT   = 0        // ciclos sin recibir bytes antes de soltar la CPU
) (
    input logic clk,  // 27 MHz (pin 52)
    input logic rst_btn,  // Boton S1 en la placa (pin 4)
    input  logic [ 7:0] btn,        // 8 pulsadores: [0]=Up,[1]=Down,[2]=Left,[3]=Right,[4]=A,[5]=B,[6]=Start,[7]=Select
    input logic uart_rxd,  // desde el PC (pin 18)
    output logic uart_txd,  // hacia el PC (pin 17)
    output logic [15:0] lcd_db,  // Bus paralelo 16 bits hacia ILI9486
    output logic lcd_cs,  // Chip Select LCD (activo en bajo)
    output logic lcd_rs,  // Register Select / DC (0=Cmd, 1=Dato)
    output logic lcd_wr,  // Write Strobe (flanco subida captura)
    output logic lcd_rst,  // Reset LCD (activo en bajo)
    output logic [5:0] led_board,  // LEDs de la placa (activos en bajo)
    output logic buzzer  // Buzzer / Sensor Piezoeléctrico Pasivo (Pin 63, 3.3 V + 470 ohm)
);
  // ---------------- reloj de la CPU ----------------
  logic [24:0] free_cnt = '0;
  always_ff @(posedge clk) free_cnt <= free_cnt + 25'd1;

  logic cpu_clk;
  generate
    if (CLK_DIV_LOG2 == 0) begin : g_nodiv
      assign cpu_clk = clk;
    end else begin : g_div
      assign cpu_clk = free_cnt[CLK_DIV_LOG2-1];
    end
  endgenerate

  // ---------------- reset: POR + boton S1, desactivacion sincrona ----------------
  logic [POR_BITS-1:0] por_cnt = '0;
  logic                por_done;
  assign por_done = &por_cnt;
  always_ff @(posedge clk) if (!por_done) por_cnt <= por_cnt + 1'b1;

  logic rst_async, reset;
  logic [1:0] rst_sync = 2'b11;
  assign rst_async = (RST_ACTIVE_LOW ? ~rst_btn : rst_btn) | ~por_done;
  always_ff @(posedge cpu_clk or posedge rst_async)
    if (rst_async) rst_sync <= 2'b11;
    else rst_sync <= {rst_sync[0], 1'b0};
  assign reset = rst_sync[1];

  // ---------------- botones: polaridad + sincronizacion (2 FF) ----------------
  logic [7:0] btn_raw, btn_clean;
  assign btn_raw = BTN_ACTIVE_LOW ? ~btn : btn;
  sync2 #(
      .W(8)
  ) sync_btn (
      .clk(cpu_clk),
      .d  (btn_raw),
      .q  (btn_clean)
  );

  // ---------------- cargador de programas por UART ----------------
  localparam int CPU_HZ = 27_000_000 / (1 << CLK_DIV_LOG2);
  localparam int CPB    = (CPU_HZ + UART_BAUD / 2) / UART_BAUD;
  localparam int TO     = (BOOT_TIMEOUT == 0) ? CPU_HZ / 2 : BOOT_TIMEOUT;

  logic rx_valid, tx_start, tx_busy, cpu_hold;
  logic [7:0] rx_data, tx_data;
  logic ld_imem_we, ld_dmem_we;
  logic [15:0] ld_imem_waddr, ld_dmem_waddr;
  logic [31:0] ld_imem_wdata, ld_dmem_wdata;

  uart_rx #(
      .CLKS_PER_BIT(CPB)
  ) urx (
      .clk(cpu_clk),
      .rx(uart_rxd),
      .valid(rx_valid),
      .data(rx_data)
  );
  uart_tx #(
      .CLKS_PER_BIT(CPB)
  ) utx (
      .clk(cpu_clk),
      .start(tx_start),
      .data(tx_data),
      .busy(tx_busy),
      .tx(uart_txd)
  );

  boot_loader #(
      .TIMEOUT(TO)
  ) bl (
      .clk(cpu_clk),
      .reset,
      .rx_valid,
      .rx_data,
      .tx_start,
      .tx_data,
      .tx_busy,
      .cpu_hold,
      .imem_we(ld_imem_we),
      .imem_waddr(ld_imem_waddr),
      .imem_wdata(ld_imem_wdata),
      .dmem_we(ld_dmem_we),
      .dmem_waddr(ld_dmem_waddr),
      .dmem_wdata(ld_dmem_wdata)
  );

  // ---------------- procesador + memoria de instrucciones ----------------
  logic [31:0] pc, imem_addr, instr, dbg_wdata, dbg_addr;
  logic [8:0] leds;
  logic dbg_we, core_reset;
  logic copy_busy, copy_we;
  logic [15:0] copy_waddr;
  logic [31:0] copy_wdata;

  boot_copy bc (
      .clk(cpu_clk),
      .busy(copy_busy),
      .we(copy_we),
      .waddr(copy_waddr),
      .wdata(copy_wdata)
  );

  assign core_reset = reset | cpu_hold | copy_busy;

  riscv_soc #(
      .RAM_WORDS(RAM_WORDS),
      .CLK_HZ   (CPU_HZ)
  ) soc (
      .clk(cpu_clk),
      .reset(core_reset),
      .pc,
      .imem_addr,
      .instr,
      .sw_a(8'd0),
      .sw_b(8'd0),
      .sw_op(4'd0),
      .leds,
      .buttons(btn_clean),
      .lcd_db,
      .lcd_cs,
      .lcd_rs,
      .lcd_wr,
      .lcd_rst,
      .buzzer(buzzer),
      .ld_dmem_we,
      .ld_dmem_waddr,
      .ld_dmem_wdata,
      .write_data(dbg_wdata),
      .data_addr(dbg_addr),
      .mem_write(dbg_we)
  );

  imem_hw #(
      .WORDS(IMEM_WORDS)
  ) rom (
      .clk(cpu_clk),
      .addr(imem_addr),
      .rdata(instr),
      .we(copy_we | ld_imem_we),
      .waddr(copy_busy ? copy_waddr : ld_imem_waddr),
      .wdata(copy_busy ? copy_wdata : ld_imem_wdata)
  );

  // ---------------- LEDs de la placa (activos en bajo) ----------------
  // [0] latido, [1] reset, [2] cargando UART, [5:3] bits bajos de REG_LEDS
  logic [5:0] board_on;
  assign board_on  = {leds[2:0], cpu_hold, reset, free_cnt[24]};
  assign led_board = ~board_on;
endmodule
