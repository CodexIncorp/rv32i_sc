// Nucleo RISC-V RV32I de "un ciclo por instruccion", salvo los loads, que usan 2 ciclos.
//
// Por que 2 ciclos en los loads: las memorias grandes de la FPGA (BSRAM) leen de forma SINCRONA.
//   - Instrucciones: se resuelve sin costo dando a la memoria la direccion del PC siguiente (imem_addr).
//   - Datos: la direccion de un load sale de la ALU en el mismo ciclo, asi que el dato llega al ciclo
//     siguiente. Ciclo A (stall = 1): se presenta la direccion; el PC y los registros no cambian.
//     Ciclo B (stall = 0): el dato esta disponible, se escribe rd y el PC avanza.
// Mientras reset = 1 no se escribe ni en registros ni en memoria.
module riscv_single
  import rv32i_pkg::*;
  import alu_pkg::*;
(
    input  logic        clk,
    reset,
    output logic [31:0] pc,
    output logic [31:0] imem_addr,
    input  logic [31:0] instr,
    output logic        mem_write,
    output logic [ 2:0] mem_funct3,  // tamano/signo del acceso (instr[14:12])
    output logic [31:0] alu_result,
    write_data,
    input  logic [31:0] read_data
);
  logic zero, negative, overflow, carry, alu_src, reg_write, mem_write_c, is_load;
  logic ld_wait, stall;
  pc_sel_t     pc_sel;
  result_src_t result_src;
  alu_a_src_t  alu_a_src;
  imm_src_t    imm_src;
  alu_op_t     alu_control;

  controller c (
      .op(instr[6:0]),
      .funct3(instr[14:12]),
      .funct7_5(instr[30]),
      .zero,
      .negative,
      .overflow,
      .carry,
      .result_src,
      .mem_write(mem_write_c),
      .pc_sel,
      .alu_src,
      .alu_a_src,
      .reg_write,
      .imm_src,
      .alu_control,
      .is_load
  );

  // ---- espera de los loads ----
  assign stall = is_load & ~ld_wait;
  always_ff @(posedge clk)
    if (reset) ld_wait <= 1'b0;
    else ld_wait <= stall;

  datapath dp (
      .clk,
      .reset,
      .result_src,
      .pc_sel,
      .alu_src,
      .alu_a_src,
      .reg_write,
      .stall,
      .imm_src,
      .alu_control,
      .zero,
      .negative,
      .overflow,
      .carry,
      .pc,
      .imem_addr,
      .instr,
      .alu_result,
      .write_data,
      .read_data
  );

  assign mem_write  = mem_write_c & ~reset;
  assign mem_funct3 = instr[14:12];
endmodule
