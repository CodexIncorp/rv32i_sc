// Sistema: nucleo RV32I + RAM de datos (con acceso por byte) + perifericos mapeados en memoria.
// La memoria de instrucciones queda FUERA (la instancia el top o el testbench).
//
// Mapa de memoria de datos:
//   0x00000000 - ...   RAM (RAM_WORDS palabras; se repite si se pasa de su tamano)
//   0xFFFFFFE0         BTN      (R)   bits [7:0]  (Up, Down, Left, Right, A, B, Start, Select)
//   0xFFFFFFE4         LCD_CTRL (R/W) R: bit[0]=busy | W: bit[0]=cs_n, bit[1]=rs(dc), bit[2]=rst_n
//   0xFFFFFFE8         LCD_DATA (W)   bits [15:0] escribe bus DB[15:0] y dispara pulso WR
//   0xFFFFFFF0         SW_A     (R)   bits [7:0]  (compatibilidad con testbenches previos)
//   0xFFFFFFF4         SW_B     (R)   bits [7:0]
//   0xFFFFFFF8         LEDS     (R/W) bits [8:0]  (bits [5:0] disponibles en LEDs de placa)
//   0xFFFFFFFC         SW_OP    (R)   bits [3:0]
module riscv_soc #(
    parameter int RAM_WORDS = 64,  // RAM de datos, en palabras de 32 bits (potencia de 2)
    parameter int CLK_HZ    = 6_750_000
) (
    input  logic        clk,
    input  logic        reset,
    // memoria de instrucciones (externa)
    output logic [31:0] pc,
    output logic [31:0] imem_addr,      // direccion para la memoria de instrucciones (sincrona)
    input  logic [31:0] instr,          // instruccion, registrada
    // perifericos previos (compatibilidad)
    input  logic [ 7:0] sw_a,
    input  logic [ 7:0] sw_b,
    input  logic [ 3:0] sw_op,
    output logic [ 8:0] leds,
    // nuevos perifericos Pac-Man (ya sincronizados con clk)
    input  logic [ 7:0] buttons,
    output logic [15:0] lcd_db,
    output logic        lcd_cs,
    output logic        lcd_rs,
    output logic        lcd_wr,
    output logic        lcd_rst,
    output logic        buzzer,
    // carga de la RAM de datos por el cargador UART (el procesador esta detenido mientras tanto)
    input  logic        ld_dmem_we,
    input  logic [15:0] ld_dmem_waddr,  // indice de palabra
    input  logic [31:0] ld_dmem_wdata,
    // depuracion
    output logic [31:0] write_data,
    output logic [31:0] data_addr,
    output logic        mem_write
);
  logic [31:0] ram_rdata, io_rdata, rd_word, read_data, wdata_al;
  logic [8:0] leds_q;
  logic [3:0] we;
  logic [2:0] mem_funct3;

  riscv_single core (
      .clk,
      .reset,
      .pc,
      .imem_addr,
      .instr,
      .mem_write,
      .mem_funct3,
      .alu_result(data_addr),
      .write_data,
      .read_data
  );

  // ---- decodificacion de direcciones (0xFFFFFFE0 - 0xFFFFFFFC) ----
  logic       is_io;
  logic [2:0] io_idx;
  assign is_io  = (data_addr[31:5] == 27'h7FFFFFF);
  assign io_idx = data_addr[4:2];

  // ---- carga/almacenamiento por byte ----
  lsu u_lsu (
      .mem_write,
      .funct3(mem_funct3),
      .addr_lo(data_addr[1:0]),
      .wdata(write_data),
      .wdata_al,
      .we,
      .rdata_word(rd_word),
      .rdata(read_data)
  );

  // ---- RAM ----
  logic ld_ok;
  assign ld_ok = ld_dmem_we && (ld_dmem_waddr < 16'(RAM_WORDS));
  dmem #(
      .DEPTH(RAM_WORDS)
  ) dm (
      .clk,
      .we(ld_ok ? 4'hF : (we & {4{~is_io}})),
      .a (ld_ok ? {14'd0, ld_dmem_waddr, 2'b00} : data_addr),
      .wd(ld_ok ? ld_dmem_wdata : wdata_al),
      .rd(ram_rdata)
  );

  // ---- registro de LEDs (0xFFFFFFF8 -> io_idx == 3'd6) ----
  always_ff @(posedge clk) begin
    if (reset) leds_q <= '0;
    else if (is_io && io_idx == 3'd6) begin
      if (we[0]) leds_q[7:0] <= wdata_al[7:0];
      if (we[1]) leds_q[8] <= wdata_al[8];
    end
  end
  assign leds = leds_q;

  // ---- controlador bus paralelo 16-bit ILI9486 (0xFFFFFFE4 y 0xFFFFFFE8) ----
  // A 6.75 MHz (1 ciclo = 148.1 ns): 3 ciclos en bajo + 1 ciclo en alto
  // garantiza holgadamente el tiempo minimo de pulso WR (>= 148 ns) incluso a 27 MHz.
  logic lcd_cs_q, lcd_rs_q, lcd_rst_q;
  logic [15:0] lcd_db_q;
  logic [ 2:0] wr_cnt;
  logic        lcd_busy;

  assign lcd_busy = (wr_cnt != 3'd0);
  assign lcd_cs   = lcd_cs_q;
  assign lcd_rs   = lcd_rs_q;
  assign lcd_rst  = lcd_rst_q;
  assign lcd_db   = lcd_db_q;
  // WR activo en bajo durante wr_cnt == 4, 3, 2; sube en wr_cnt == 1 para flanco de captura limpio
  assign lcd_wr   = !(wr_cnt >= 3'd2);

  always_ff @(posedge clk) begin
    if (reset) begin
      lcd_cs_q  <= 1'b1;   // CS inactivo en alto
      lcd_rs_q  <= 1'b0;   // Comando por defecto
      lcd_rst_q <= 1'b1;   // Reset LCD inactivo en alto
      lcd_db_q  <= 16'd0;
      wr_cnt    <= 3'd0;
    end else begin
      if (wr_cnt != 3'd0) begin
        wr_cnt <= wr_cnt - 3'd1;
      end

      // Escritura en LCD_CTRL (0xFFFFFFE4 -> io_idx == 3'd1)
      if (is_io && io_idx == 3'd1 && we[0]) begin
        lcd_cs_q  <= wdata_al[0];
        lcd_rs_q  <= wdata_al[1];
        lcd_rst_q <= wdata_al[2];
      end

      // Escritura en LCD_DATA (0xFFFFFFE8 -> io_idx == 3'd2)
      if (is_io && io_idx == 3'd2 && (we[0] || we[1])) begin
        if (we[0]) lcd_db_q[7:0] <= wdata_al[7:0];
        if (we[1]) lcd_db_q[15:8] <= wdata_al[15:8];
        wr_cnt <= 3'd4;
      end
    end
  end

  // ----- Controlador del buzzer -----
  logic [31:0] buzz_half_q, buzz_cnt_q;
  logic buzzer_q;
  assign buzzer = buzzer_q;

  always_ff @(posedge clk) begin
    if (reset) begin
      buzz_half_q <= 32'd0;
      buzz_cnt_q  <= 32'd0;
      buzzer_q    <= 1'b0;
    end else begin
      if (is_io && io_idx == 3'd3 && we[0]) begin
        buzz_half_q <= wdata_al;
        buzz_cnt_q  <= 32'd0;
        if (wdata_al == 32'd0) buzzer_q <= 1'b0;
      end

      if (buzz_half_q == 32'd0) begin
        buzz_cnt_q <= 32'd0;
        buzzer_q   <= 1'b0;
      end else if (buzz_cnt_q >= (buzz_half_q - 32'd1)) begin
        buzz_cnt_q <= 32'd0;
        buzzer_q   <= ~buzzer_q;
      end else begin
        buzz_cnt_q <= buzz_cnt_q + 32'd1;
      end
    end
  end

  // ---- lectura de perifericos ----
  always_comb begin
    case (io_idx)
      3'd0:    io_rdata = {24'd0, buttons};  // 0xFFFFFFE0: BTN
      3'd1:    io_rdata = {28'd0, lcd_rst_q, lcd_rs_q, lcd_cs_q, lcd_busy};  // 0xFFFFFFE4: LCD_CTRL
      3'd2:    io_rdata = {16'd0, lcd_db_q};  // 0xFFFFFFE8: LCD_DATA
      3'd3:    io_rdata = buzz_half_q;  // 0xFFFFFFEC: BUZZER
      3'd4:    io_rdata = {24'd0, sw_a};  // 0xFFFFFFF0: SW_A
      3'd5:    io_rdata = {24'd0, sw_b};  // 0xFFFFFFF4: SW_B
      3'd6:    io_rdata = {23'd0, leds_q};  // 0xFFFFFFF8: LEDS
      default: io_rdata = {28'd0, sw_op};  // 0xFFFFFFFC: SW_OP
    endcase
  end

  assign rd_word = is_io ? io_rdata : ram_rdata;
endmodule
