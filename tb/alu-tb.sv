module alu_tb;
  import alu_pkg::*;
  localparam int W = 32;

  logic [W-1:0] A, B, OUTR;
  alu_op_t OP;
  logic carry, zero, overflow, negative;
  int errors = 0;

  alu #(.W(W)) dut (.*);

  task automatic check(input alu_op_t op, input logic [W-1:0] a, b, exp);
    OP = op;
    A  = a;
    B  = b;
    #1;
    if (OUTR !== exp) begin
      errors++;
      $display("FAIL %s A=%h B=%h -> %h (esperado %h)", op.name(), a, b, OUTR, exp);
    end
  endtask

  task automatic check_flag(input bit ok, input string msg);
    if (!ok) begin
      errors++;
      $display("FAIL %s", msg);
    end
  endtask

  initial begin
    check(OP_ADD, 32'd5, 32'd7, 32'd12);
    check(OP_ADD, 32'hFFFFFFFF, 32'd1, 32'd0);
    check_flag(carry && zero, "FAIL flags ADD carry/zero");
    check(OP_ADD, 32'h7FFFFFFF, 32'd1, 32'h80000000);
    check_flag(overflow && negative, "FAIL flags ADD ovf/neg");
    check(OP_SUB, 32'd5, 32'd7, 32'hFFFFFFFE);
    check_flag(carry && negative, "FAIL flags SUB borrow");
    check(OP_SUB, 32'h80000000, 32'd1, 32'h7FFFFFFF);
    check_flag(overflow, "FAIL flag SUB ovf");
    check(OP_AND, 32'hF0F0F0F0, 32'hFF00FF00, 32'hF000F000);
    check(OP_OR, 32'hF0F0F0F0, 32'hFF00FF00, 32'hFFF0FFF0);
    check(OP_XOR, 32'hF0F0F0F0, 32'hFF00FF00, 32'h0FF00FF0);
    check(OP_SLL, 32'h00000001, 32'd31, 32'h80000000);
    check(OP_SLL, 32'h00000001, 32'd33, 32'h00000002);  // solo B[4:0]
    check(OP_SRL, 32'h80000000, 32'd31, 32'h00000001);
    check(OP_SRA, 32'h80000000, 32'd31, 32'hFFFFFFFF);
    check(OP_SRA, 32'h40000000, 32'd30, 32'h00000001);
    check(OP_SLT, 32'hFFFFFFFF, 32'd1, 32'd1);  // -1 < 1
    check(OP_SLTU, 32'hFFFFFFFF, 32'd1, 32'd0);  // 4294967295 > 1
    check(OP_SLT, 32'd3, 32'd3, 32'd0);

    if (errors == 0) $display("ALU: TODAS LAS PRUEBAS PASARON");
    else $display("ALU: %0d errores", errors);
    $finish;
  end
endmodule
