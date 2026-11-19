// Sistema: nucleo + RAM de datos + perifericos mapeados en memoria (switches y LEDs).
// La memoria de instrucciones queda FUERA (la instancia el top o el testbench).
//
// Mapa de memoria de datos:
//   0x00000000 - ...   RAM (se repite si se pasa de su tamano)
//   0xFFFFFFF0         SW_A  (R)   bits [7:0]
//   0xFFFFFFF4         SW_B  (R)   bits [7:0]
//   0xFFFFFFF8         LEDS  (R/W) bits [8:0]
//   0xFFFFFFFC         SW_OP (R)   bits [3:0]   selector de operacion
module riscv_soc (
    input  logic        clk,
    reset,
    // memoria de instrucciones (externa)
    output logic [31:0] pc,
    input  logic [31:0] instr,
    // perifericos (ya sincronizados con clk)
    input  logic [ 7:0] sw_a,
    sw_b,
    input  logic [ 3:0] sw_op,
    output logic [ 8:0] leds,
    // depuracion
    output logic [31:0] write_data,
    data_addr,
    output logic        mem_write
);
  logic [31:0] ram_rdata, io_rdata, read_data;
  logic [8:0] leds_q;

  riscv_single core (
      .clk,
      .reset,
      .pc,
      .instr,
      .mem_write,
      .alu_result(data_addr),
      .write_data,
      .read_data
  );

  // ---- decodificacion de direcciones ----
  logic       is_io;
  logic [1:0] io_idx;
  assign is_io  = (data_addr[31:4] == 28'hFFFFFFF);
  assign io_idx = data_addr[3:2];

  // ---- RAM ----
  dmem dm (
      .clk,
      .we(mem_write & ~is_io),
      .a (data_addr),
      .wd(write_data),
      .rd(ram_rdata)
  );

  // ---- registro de LEDs ----
  always_ff @(posedge clk)
    if (reset) leds_q <= '0;
    else if (mem_write && is_io && io_idx == 2'd2) leds_q <= write_data[8:0];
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

  assign read_data = is_io ? io_rdata : ram_rdata;
endmodule
