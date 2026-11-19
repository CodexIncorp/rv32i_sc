// Nucleo RISC-V monociclo: controlador + camino de datos.
module riscv_single
  import rv32i_pkg::*;
  import alu_pkg::*;
(
    input  logic        clk,
    reset,
    output logic [31:0] pc,
    input  logic [31:0] instr,
    output logic        mem_write,
    output logic [31:0] alu_result,
    write_data,
    input  logic [31:0] read_data
);
  logic zero, pc_src, alu_src, reg_write;
  result_src_t result_src;
  imm_src_t    imm_src;
  alu_op_t     alu_control;

  controller c (
      .op(instr[6:0]),
      .funct3(instr[14:12]),
      .funct7_5(instr[30]),
      .zero,
      .result_src,
      .mem_write,
      .pc_src,
      .alu_src,
      .reg_write,
      .imm_src,
      .alu_control
  );

  datapath dp (
      .clk,
      .reset,
      .result_src,
      .pc_src,
      .alu_src,
      .reg_write,
      .imm_src,
      .alu_control,
      .zero,
      .pc,
      .instr,
      .alu_result,
      .write_data,
      .read_data
  );
endmodule
