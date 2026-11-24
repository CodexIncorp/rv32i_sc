module main_dec_tb;
  import rv32i_pkg::*;
  logic [6:0] op;
  logic reg_write, alu_src, mem_write, branch, jump;
  imm_src_t    imm_src;
  result_src_t result_src;
  alu_dec_op_t alu_dec_op;
  alu_a_src_t  alu_a_src;
  logic jalr, is_load;
  int errors = 0;

  main_dec dut (.*);

  // Compara solo los campos que la tabla no marca como "x"
  task automatic chk(input string name, input logic [6:0] opc, input logic rw, input logic as,
                     input logic mw, input logic br, input logic jp);
    op = opc;
    #1;
    if ({reg_write, alu_src, mem_write, branch, jump} !== {rw, as, mw, br, jp}) begin
      errors++;
      $display("FAIL %s: RW=%b AS=%b MW=%b BR=%b JP=%b", name, reg_write, alu_src, mem_write,
               branch, jump);
    end
  endtask
  task automatic chk_imm(input string name, input imm_src_t e);
    if (imm_src !== e) begin
      errors++;
      $display("FAIL %s imm_src=%0d", name, imm_src);
    end
  endtask
  task automatic chk_res(input string name, input result_src_t e);
    if (result_src !== e) begin
      errors++;
      $display("FAIL %s result_src=%0d", name, result_src);
    end
  endtask
  task automatic chk_aop(input string name, input alu_dec_op_t e);
    if (alu_dec_op !== e) begin
      errors++;
      $display("FAIL %s alu_dec_op=%0d", name, alu_dec_op);
    end
  endtask

  task automatic chk_asrc(input string name, input alu_a_src_t e);
    if (alu_a_src !== e) begin
      errors++;
      $display("FAIL %s alu_a_src=%0d", name, alu_a_src);
    end
  endtask
  task automatic chk_jalr(input string name, input logic e);
    if (jalr !== e) begin
      errors++;
      $display("FAIL %s jalr=%b", name, jalr);
    end
  endtask

  task automatic chk_load(input string name, input logic e);
    if (is_load !== e) begin
      errors++;
      $display("FAIL %s is_load=%b", name, is_load);
    end
  endtask

  initial begin
    //          nombre   opcode      RW AS MW BR JP
    chk("lw", OPC_LOAD, 1, 1, 0, 0, 0);
    chk_imm("lw", IMM_I);
    chk_res("lw", RES_MEM);
    chk_aop("lw", ADEC_ADD);
    chk_load("lw", 1);
    chk("sw", OPC_STORE, 0, 1, 1, 0, 0);
    chk_imm("sw", IMM_S);
    chk_aop("sw", ADEC_ADD);
    chk_load("sw", 0);
    chk("R", OPC_OP, 1, 0, 0, 0, 0);
    chk_res("R", RES_ALU);
    chk_aop("R", ADEC_FUNCT);
    chk("beq", OPC_BRANCH, 0, 0, 0, 1, 0);
    chk_imm("beq", IMM_B);
    chk_aop("beq", ADEC_SUB);
    chk("addi", OPC_OPIMM, 1, 1, 0, 0, 0);
    chk_imm("addi", IMM_I);
    chk_res("addi", RES_ALU);
    chk_aop("addi", ADEC_FUNCT);
    chk("jal", OPC_JAL, 1, 0, 0, 0, 1);
    chk_imm("jal", IMM_J);
    chk_res("jal", RES_PC4);
    chk("lui", OPC_LUI, 1, 1, 0, 0, 0);
    chk_imm("lui", IMM_U);
    chk_asrc("lui", ASRC_ZERO);
    chk_res("lui", RES_ALU);
    chk("auipc", OPC_AUIPC, 1, 1, 0, 0, 0);
    chk_imm("auipc", IMM_U);
    chk_asrc("auipc", ASRC_PC);
    chk("jalr", OPC_JALR, 1, 1, 0, 0, 0);
    chk_imm("jalr", IMM_I);
    chk_res("jalr", RES_PC4);
    chk_jalr("jalr", 1);
    chk("addi (jalr=0)", OPC_OPIMM, 1, 1, 0, 0, 0);
    chk_jalr("addi", 0);
    chk_asrc("addi", ASRC_RS1);
    chk("invalido", 7'b1111111, 0, 0, 0, 0, 0);  // no debe escribir ni saltar
    chk("cero", 7'b0000000, 0, 0, 0, 0,
        0);  // memoria sin inicializar (instruccion 0): se ejecuta como nop

    if (errors == 0) $display("MAIN_DEC: TODAS LAS PRUEBAS PASARON");
    else $display("MAIN_DEC: %0d errores", errors);
    $finish;
  end
endmodule
