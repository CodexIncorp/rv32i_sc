module regfile_tb;
  logic clk = 0, we3 = 0;
  logic [4:0] a1, a2, a3;
  logic [31:0] wd3, rd1, rd2;
  int errors = 0;

  regfile dut (.*);
  initial forever #5 clk = ~clk;

  task automatic expect32(input string name, input logic [31:0] got, exp);
    if (got !== exp) begin
      errors++;
      $display("FAIL %s: obtenido %h, esperado %h", name, got, exp);
    end
  endtask

  task automatic write_reg(input logic [4:0] r, input logic [31:0] d);
    a3  = r;
    wd3 = d;
    we3 = 1;
    @(posedge clk);
    #1;
    we3 = 0;
  endtask

  initial begin
    a1  = 0;
    a2  = 0;
    a3  = 0;
    wd3 = 0;
    #1;
    write_reg(5'd5, 32'hDEADBEEF);
    write_reg(5'd31, 32'h12345678);
    a1 = 5'd5;
    a2 = 5'd31;
    #1;
    expect32("lectura x5 (puerto 1)", rd1, 32'hDEADBEEF);
    expect32("lectura x31 (puerto 2)", rd2, 32'h12345678);

    write_reg(5'd0, 32'hFFFFFFFF);  // x0 no se puede escribir
    a1 = 5'd0;
    #1;
    expect32("x0 sigue en 0", rd1, 32'd0);

    a3  = 5'd7;
    wd3 = 32'hCAFEF00D;
    we3 = 0;  // sin we3 no escribe
    @(posedge clk);
    #1;
    a1 = 5'd7;
    #1;
    expect32("sin we3 no escribe", rd1, 32'd0);

    write_reg(5'd5, 32'h00000001);  // sobrescribir
    a1 = 5'd5;
    #1;
    expect32("sobrescritura x5", rd1, 32'd1);

    if (errors == 0) $display("REGFILE: TODAS LAS PRUEBAS PASARON");
    else $display("REGFILE: %0d errores", errors);
    $finish;
  end
endmodule
