// Sistema: nucleo RV32I + RAM de datos (con acceso por byte) + perifericos mapeados en memoria.
// La memoria de instrucciones queda FUERA (la instancia el top o el testbench).
//
// Mapa de memoria de datos:
//   0x00000000 - ...   RAM (RAM_WORDS palabras; se repite si se pasa de su tamano)
//   0xFFFFFFF0         SW_A  (R)   bits [7:0]
//   0xFFFFFFF4         SW_B  (R)   bits [7:0]
//   0xFFFFFFF8         LEDS  (R/W) bits [8:0]
//   0xFFFFFFFC         SW_OP (R)   bits [3:0]
module riscv_soc #(
    parameter int RAM_WORDS = 64  // RAM de datos, en palabras de 32 bits (potencia de 2)
) (
    input  logic        clk,
    reset,
    // memoria de instrucciones (externa)
    output logic [31:0] pc,
    output logic [31:0] imem_addr,      // direccion para la memoria de instrucciones (sincrona)
    input  logic [31:0] instr,          // instruccion, registrada
    // perifericos (ya sincronizados con clk)
    input  logic [ 7:0] sw_a,
    sw_b,
    input  logic [ 3:0] sw_op,
    output logic [ 8:0] leds,
    // carga de la RAM de datos por el cargador UART (el procesador esta detenido mientras tanto)
    input  logic        ld_dmem_we,
    input  logic [15:0] ld_dmem_waddr,  // indice de palabra
    input  logic [31:0] ld_dmem_wdata,
    // depuracion
    output logic [31:0] write_data,
    data_addr,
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

  // ---- decodificacion de direcciones ----
  logic       is_io;
  logic [1:0] io_idx;
  assign is_io  = (data_addr[31:4] == 28'hFFFFFFF);
  assign io_idx = data_addr[3:2];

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
  assign ld_ok = ld_dmem_we && (ld_dmem_waddr < 16'(RAM_WORDS));      // ignora escrituras fuera de rango
  dmem #(
      .DEPTH(RAM_WORDS)
  ) dm (
      .clk,
      .we(ld_ok ? 4'hF : (we & {4{~is_io}})),
      .a (ld_ok ? {14'd0, ld_dmem_waddr, 2'b00} : data_addr),
      .wd(ld_ok ? ld_dmem_wdata : wdata_al),
      .rd(ram_rdata)
  );

  // ---- registro de LEDs ----
  always_ff @(posedge clk) begin
    if (reset) leds_q <= '0;
    else if (is_io && io_idx == 2'd2) begin
      if (we[0]) leds_q[7:0] <= wdata_al[7:0];
      if (we[1]) leds_q[8] <= wdata_al[8];
    end
  end
  assign leds = leds_q;

  // ---- lectura de perifericos ----
  always_comb begin
    case (io_idx)
      2'd0:    io_rdata = {24'd0, sw_a};
      2'd1:    io_rdata = {24'd0, sw_b};
      2'd2:    io_rdata = {23'd0, leds_q};
      default: io_rdata = {28'd0, sw_op};   // 2'd3
    endcase
  end

  assign rd_word = is_io ? io_rdata : ram_rdata;
endmodule
