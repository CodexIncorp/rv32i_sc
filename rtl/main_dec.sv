// Decodificador principal RV32I (base del libro, tabla 7.6, ampliado con lui, auipc y jalr).
// Fences y llamadas al sistema (ecall/ebreak/csr) no estan implementados: se ejecutan como nop.
module main_dec
  import rv32i_pkg::*;
(
    input  logic        [6:0] op,
    output logic              reg_write,
    output imm_src_t          imm_src,
    output logic              alu_src,     // 1: SrcB = inmediato
    output alu_a_src_t        alu_a_src,   // SrcA: rs1 / PC / 0
    output logic              mem_write,
    output result_src_t       result_src,
    output logic              branch,
    output logic              jump,        // jal
    output logic              jalr,        // jalr
    output logic              is_load,     // lb/lh/lw/lbu/lhu (el nucleo los ejecuta en 2 ciclos)
    output alu_dec_op_t       alu_dec_op
);
  always_comb begin
    // valores por defecto = instruccion no soportada: no hace nada
    reg_write  = 1'b0;
    imm_src    = IMM_I;
    alu_src    = 1'b0;
    alu_a_src  = ASRC_RS1;
    mem_write  = 1'b0;
    result_src = RES_ALU;
    branch     = 1'b0;
    jump       = 1'b0;
    jalr       = 1'b0;
    is_load    = 1'b0;
    alu_dec_op = ADEC_ADD;

    case (op)
      OPC_LOAD: begin
        reg_write = 1;
        imm_src = IMM_I;
        alu_src = 1;
        is_load = 1;
        result_src = RES_MEM;
        alu_dec_op = ADEC_ADD;
      end
      OPC_STORE: begin
        imm_src = IMM_S;
        alu_src = 1;
        mem_write = 1;
        alu_dec_op = ADEC_ADD;
      end
      OPC_OP: begin
        reg_write  = 1;
        alu_dec_op = ADEC_FUNCT;
      end
      OPC_BRANCH: begin
        imm_src = IMM_B;
        branch = 1;
        alu_dec_op = ADEC_SUB;
      end
      OPC_OPIMM: begin
        reg_write = 1;
        imm_src = IMM_I;
        alu_src = 1;
        alu_dec_op = ADEC_FUNCT;
      end
      OPC_JAL: begin
        reg_write = 1;
        imm_src = IMM_J;
        result_src = RES_PC4;
        jump = 1;
      end
      OPC_JALR: begin
        reg_write = 1;
        imm_src = IMM_I;
        alu_src = 1;
        result_src = RES_PC4;
        jalr = 1;
        alu_dec_op = ADEC_ADD;
      end
      OPC_LUI: begin
        reg_write = 1;
        imm_src = IMM_U;
        alu_src = 1;
        alu_a_src = ASRC_ZERO;
        alu_dec_op = ADEC_ADD;
      end  // rd = 0 + imm
      OPC_AUIPC: begin
        reg_write = 1;
        imm_src = IMM_U;
        alu_src = 1;
        alu_a_src = ASRC_PC;
        alu_dec_op = ADEC_ADD;
      end  // rd = PC + imm
      default: ;
    endcase
  end
endmodule
