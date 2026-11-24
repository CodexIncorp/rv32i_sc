// Top de la placa Tang Nano 9K: reloj, reset, switches, LEDs, UART y el procesador.
// Es el UNICO archivo que conoce los pines y su polaridad.
module top_tn9k #(
    parameter int CLK_DIV_LOG2 = 2,  // CPU a 27 MHz / 2^N (0 = sin dividir). Empezar lento.
    parameter int IMEM_WORDS = 4096,  // memoria de instrucciones: 4096 palabras = 16 KiB
    parameter int RAM_WORDS = 2048,  // RAM de datos: 2048 palabras = 8 KiB
    parameter int POR_BITS = 16,  // reset al encender: 2^POR_BITS ciclos de 27 MHz
    parameter bit RST_ACTIVE_LOW = 1,  // boton de reset: 1 = activo en bajo
    parameter bit SW_ACTIVE_LOW = 1,  // DIP a GND con pull-up interno: "ON" lee 0
    parameter bit LED_ACTIVE_LOW = 0,  // LEDs externos: 0 = el pin en alto enciende
    parameter int UART_BAUD = 115200,  // velocidad del cargador por UART
    parameter int BOOT_TIMEOUT   = 0        // ciclos sin recibir bytes antes de soltar la CPU (0 = medio segundo)
) (
    input  logic       clk,       // 27 MHz
    input  logic       rst_btn,
    input  logic [7:0] sw_a,
    sw_b,  // DIP switches de datos
    input  logic [3:0] sw_op,     // DIP switches de operacion
    input  logic       uart_rxd,  // desde el PC (UART del depurador USB)
    output logic       uart_txd,  // hacia el PC
    output logic [8:0] led_ext,   // 9 LEDs externos
    output logic [5:0] led_board  // LEDs de la placa (activos en bajo)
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

  // ---------------- reset: POR + boton, desactivacion sincrona ----------------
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

  // ---------------- entradas: polaridad + sincronizacion ----------------
  logic [19:0] sw_raw, sw_clean;
  assign sw_raw = SW_ACTIVE_LOW ? ~{sw_op, sw_b, sw_a} : {sw_op, sw_b, sw_a};
  sync2 #(
      .W(20)
  ) sync_sw (
      .clk(cpu_clk),
      .d  (sw_raw),
      .q  (sw_clean)
  );

  // ---------------- cargador de programas por UART ----------------
  localparam int CPU_HZ = 27_000_000 / (1 << CLK_DIV_LOG2);
  localparam int CPB    = (CPU_HZ + UART_BAUD / 2) / UART_BAUD;             // ciclos por bit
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

  // programa por defecto: se copia a la memoria de instrucciones una vez al encender
  boot_copy bc (
      .clk(cpu_clk),
      .busy(copy_busy),
      .we(copy_we),
      .waddr(copy_waddr),
      .wdata(copy_wdata)
  );

  // la CPU esta detenida durante el reset, mientras se carga un programa por UART y mientras se copia el de arranque
  assign core_reset = reset | cpu_hold | copy_busy;

  riscv_soc #(
      .RAM_WORDS(RAM_WORDS)
  ) soc (
      .clk(cpu_clk),
      .reset(core_reset),
      .pc,
      .imem_addr,
      .instr,
      .sw_a(sw_clean[7:0]),
      .sw_b(sw_clean[15:8]),
      .sw_op(sw_clean[19:16]),
      .leds,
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

  // ---------------- salidas ----------------
  assign led_ext = LED_ACTIVE_LOW ? ~leds : leds;

  // LEDs de la placa (activos en bajo): [0] latido, [1] reset activo, [2] cargando un programa
  logic [5:0] board_on;
  assign board_on  = {3'b000, cpu_hold, reset, free_cnt[24]};
  assign led_board = ~board_on;
endmodule
