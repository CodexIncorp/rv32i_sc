// Unidad de control del monociclo (fig. 7.16 del libro): decodificador principal + de ALU + logica de PCSrc.
module controller
  import rv32i_pkg::*;
  import alu_pkg::*;
(
    input  logic        [6:0] op,
    input  logic        [2:0] funct3,
    input  logic              funct7_5,
    input  logic              zero,
    output result_src_t       result_src,
    output logic              mem_write,
    output logic              pc_src,
    output logic              alu_src,
    output logic              reg_write,
    output imm_src_t          imm_src,
    output alu_op_t           alu_control
);
  logic branch, jump;
  alu_dec_op_t alu_dec_op;

  main_dec md (
      .op,
      .reg_write,
      .imm_src,
      .alu_src,
      .mem_write,
      .result_src,
      .branch,
      .jump,
      .alu_dec_op
  );

  alu_dec ad (
      .op5(op[5]),
      .funct3,
      .funct7_5,
      .alu_dec_op,
      .alu_control
  );

  assign pc_src = (branch & zero) | jump;
endmodule
