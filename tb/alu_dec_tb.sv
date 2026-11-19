module alu_dec_tb;
  import rv32i_pkg::*;
  import alu_pkg::*;
  logic op5, funct7_5;
  logic        [2:0] funct3;
  alu_dec_op_t       alu_dec_op;
  alu_op_t           alu_control;
  int                errors = 0;

  alu_dec dut (.*);

  task automatic chk(input string name, input alu_dec_op_t d, input logic o5, input logic [2:0] f3,
                     input logic f75, input alu_op_t exp);
    alu_dec_op = d;
    op5 = o5;
    funct3 = f3;
    funct7_5 = f75;
    #1;
    if (alu_control !== exp) begin
      errors++;
      $display("FAIL %s: obtenido %s, esperado %s", name, alu_control.name(), exp.name());
    end
  endtask

  initial begin
    chk("lw/sw -> add", ADEC_ADD, 1'b0, 3'b010, 1'b0, OP_ADD);
    chk("beq -> sub", ADEC_SUB, 1'b0, 3'b000, 1'b0, OP_SUB);
    // tipo R (op5 = 1)
    chk("add", ADEC_FUNCT, 1'b1, 3'b000, 1'b0, OP_ADD);
    chk("sub", ADEC_FUNCT, 1'b1, 3'b000, 1'b1, OP_SUB);
    chk("sll", ADEC_FUNCT, 1'b1, 3'b001, 1'b0, OP_SLL);
    chk("slt", ADEC_FUNCT, 1'b1, 3'b010, 1'b0, OP_SLT);
    chk("sltu", ADEC_FUNCT, 1'b1, 3'b011, 1'b0, OP_SLTU);
    chk("xor", ADEC_FUNCT, 1'b1, 3'b100, 1'b0, OP_XOR);
    chk("srl", ADEC_FUNCT, 1'b1, 3'b101, 1'b0, OP_SRL);
    chk("sra", ADEC_FUNCT, 1'b1, 3'b101, 1'b1, OP_SRA);
    chk("or", ADEC_FUNCT, 1'b1, 3'b110, 1'b0, OP_OR);
    chk("and", ADEC_FUNCT, 1'b1, 3'b111, 1'b0, OP_AND);
    // tipo I (op5 = 0): addi NUNCA debe restar aunque el bit 30 del inmediato sea 1
    chk("addi", ADEC_FUNCT, 1'b0, 3'b000, 1'b0, OP_ADD);
    chk("addi (bit30=1)", ADEC_FUNCT, 1'b0, 3'b000, 1'b1, OP_ADD);
    chk("slti", ADEC_FUNCT, 1'b0, 3'b010, 1'b0, OP_SLT);
    chk("sltiu", ADEC_FUNCT, 1'b0, 3'b011, 1'b0, OP_SLTU);
    chk("xori", ADEC_FUNCT, 1'b0, 3'b100, 1'b0, OP_XOR);
    chk("ori", ADEC_FUNCT, 1'b0, 3'b110, 1'b0, OP_OR);
    chk("andi", ADEC_FUNCT, 1'b0, 3'b111, 1'b0, OP_AND);
    chk("slli", ADEC_FUNCT, 1'b0, 3'b001, 1'b0, OP_SLL);
    chk("srli", ADEC_FUNCT, 1'b0, 3'b101, 1'b0, OP_SRL);
    chk("srai", ADEC_FUNCT, 1'b0, 3'b101, 1'b1, OP_SRA);

    if (errors == 0) $display("ALU_DEC: TODAS LAS PRUEBAS PASARON");
    else $display("ALU_DEC: %0d errores", errors);
    $finish;
  end
endmodule
