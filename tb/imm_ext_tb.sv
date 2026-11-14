// Vectores tomados de riscvtest.s y de codificaciones estandar conocidas.
module imm_ext_tb;
  import rv32i_pkg::*;
  logic     [31:0] instr;
  imm_src_t        immsrc;
  logic     [31:0] immext;
  int              errors = 0;

  imm_ext dut (
      .instr (instr[31:7]),
      .immsrc(immsrc),
      .immext(immext)
  );

  task automatic check(input string name, input logic [31:0] i, input imm_src_t s,
                       input logic [31:0] exp);
    instr  = i;
    immsrc = s;
    #1;
    if (immext !== exp) begin
      errors++;
      $display("FAIL %s: obtenido %h, esperado %h", name, immext, exp);
    end
  endtask

  initial begin
    check("I: addi x7,x3,-9", 32'hFF718393, IMM_I, 32'hFFFFFFF7);
    check("I: addi x2,x0,5", 32'h00500113, IMM_I, 32'h00000005);
    check("I: lw x2,96(x0)", 32'h06002103, IMM_I, 32'h00000060);
    check("S: sw x7,84(x3)", 32'h0471AA23, IMM_S, 32'h00000054);
    check("S: sw x2,0x20(x3)", 32'h0221A023, IMM_S, 32'h00000020);
    check("B: beq x5,x7,end", 32'h02728863, IMM_B, 32'h00000030);
    check("B: beq x4,x0,around", 32'h00020463, IMM_B, 32'h00000008);
    check("B: beq x0,x0,-4", 32'hFE000EE3, IMM_B, 32'hFFFFFFFC);
    check("J: jal x3,end", 32'h008001EF, IMM_J, 32'h00000008);
    check("J: jal x0,-4", 32'hFFDFF06F, IMM_J, 32'hFFFFFFFC);
    check("U: lui x1,0x12345", 32'h123450B7, IMM_U, 32'h12345000);

    if (errors == 0) $display("IMM_EXT: TODAS LAS PRUEBAS PASARON");
    else $display("IMM_EXT: %0d errores", errors);
    $finish;
  end
endmodule
