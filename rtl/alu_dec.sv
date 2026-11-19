// Decodificador de ALU (tabla 7.3 del libro, ampliado a todas las operaciones de RV32I).
module alu_dec
  import rv32i_pkg::*;
  import alu_pkg::*;
(
    input  logic              op5,         // instr[5]: distingue tipo R (1) de tipo I (0)
    input  logic        [2:0] funct3,
    input  logic              funct7_5,    // instr[30]
    input  alu_dec_op_t       alu_dec_op,
    output alu_op_t           alu_control
);
  always_comb begin
    case (alu_dec_op)
      ADEC_ADD: alu_control = OP_ADD;  // lw, sw
      ADEC_SUB: alu_control = OP_SUB;  // beq
      default: begin  // ADEC_FUNCT
        case (funct3)
          3'b000:  alu_control = (op5 && funct7_5) ? OP_SUB : OP_ADD;  // sub solo en tipo R
          3'b001:  alu_control = OP_SLL;
          3'b010:  alu_control = OP_SLT;
          3'b011:  alu_control = OP_SLTU;
          3'b100:  alu_control = OP_XOR;
          3'b101:  alu_control = funct7_5 ? OP_SRA : OP_SRL;
          3'b110:  alu_control = OP_OR;
          default: alu_control = OP_AND;  // 3'b111
        endcase
      end
    endcase
  end
endmodule
