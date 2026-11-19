// Las 6 ramas, con los flags REALES de la ALU (resta), contra comparaciones de SystemVerilog.
module branch_unit_tb;
  import alu_pkg::*;
  logic [31:0] a, b, r;
  logic carry, zero, overflow, negative, taken;
  logic [2:0] f3;
  int errors = 0, checks = 0;

  alu #(
      .W(32)
  ) u_alu (
      .A(a),
      .B(b),
      .OP(OP_SUB),
      .OUTR(r),
      .carry,
      .zero,
      .overflow,
      .negative
  );
  branch_unit u_bu (
      .funct3(f3),
      .zero,
      .negative,
      .overflow,
      .carry,
      .taken
  );

  function automatic logic ref_taken(input logic [2:0] f, input logic [31:0] x, y);
    case (f)
      3'b000:  return x == y;
      3'b001:  return x != y;
      3'b100:  return $signed(x) < $signed(y);
      3'b101:  return $signed(x) >= $signed(y);
      3'b110:  return x < y;
      3'b111:  return x >= y;
      default: return 1'b0;
    endcase
  endfunction

  task automatic check(input logic [31:0] x, y);
    a = x;
    b = y;
    for (int f = 0; f < 8; f++) begin
      f3 = f[2:0];
      #1;
      checks++;
      if (taken !== ref_taken(f3, x, y)) begin
        errors++;
        $display("FAIL f3=%b A=%h B=%h: taken=%b esperado=%b", f3, x, y, taken, ref_taken(f3, x, y
                 ));
      end
    end
  endtask

  logic [31:0] corners[0:9] = '{
      32'd0,
      32'd1,
      32'd2,
      32'h7FFFFFFF,
      32'h80000000,
      32'h80000001,
      32'hFFFFFFFF,
      32'hFFFFFFFE,
      32'h12345678,
      32'hFFFF0000
  };
  initial begin
    for (int i = 0; i < 10; i++) for (int j = 0; j < 10; j++) check(corners[i], corners[j]);
    for (int k = 0; k < 3000; k++) check($urandom, $urandom);
    if (errors == 0)
      $display("BRANCH_UNIT: TODAS LAS PRUEBAS PASARON (%0d comprobaciones)", checks);
    else $display("BRANCH_UNIT: %0d errores", errors);
    $finish;
  end
endmodule
