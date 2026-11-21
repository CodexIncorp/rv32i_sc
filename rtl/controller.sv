// Unidad de control del monociclo: decodificador principal + de ALU + decision de rama + seleccion del PC.
module controller
  import rv32i_pkg::*;
  import alu_pkg::*;
(
    input  logic        [6:0] op,
    input  logic        [2:0] funct3,
    input  logic              funct7_5,
    input  logic              zero,
    negative,
    overflow,
    carry,  // flags de la ALU (resta, para ramas)
    output result_src_t       result_src,
    output logic              mem_write,
    output pc_sel_t           pc_sel,
    output logic              alu_src,
    output alu_a_src_t        alu_a_src,
    output logic              reg_write,
    output imm_src_t          imm_src,
    output alu_op_t           alu_control,
    output logic              is_load
);
  logic branch, jump, jalr, taken;
  alu_dec_op_t alu_dec_op;

  main_dec md (
      .op,
      .reg_write,
      .imm_src,
      .alu_src,
      .alu_a_src,
      .mem_write,
      .result_src,
      .branch,
      .jump,
      .jalr,
      .is_load,
      .alu_dec_op
  );

  alu_dec ad (
      .op5(op[5]),
      .funct3,
      .funct7_5,
      .alu_dec_op,
      .alu_control
  );

  branch_unit bu (
      .funct3,
      .zero,
      .negative,
      .overflow,
      .carry,
      .taken
  );

  always_comb begin
    if (jalr) pc_sel = PC_JALR;
    else if (jump | (branch & taken)) pc_sel = PC_TARGET;
    else pc_sel = PC_PLUS4;
  end
endmodule
