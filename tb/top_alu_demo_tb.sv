// Prueba del top con la ROM de alu_demo: LEDs = A <op> B para todas las operaciones.
// El modelo de referencia esta escrito aqui, independiente del RTL del procesador.
module top_alu_demo_tb;
  logic clk = 0, rst_btn = 1;
  logic [7:0] a_val = 0, b_val = 0;
  logic [3:0] op_val = 0;
  wire  [7:0] sw_a_pin = ~a_val, sw_b_pin = ~b_val;
  wire  [3:0] sw_op_pin = ~op_val;
  logic [8:0] led0, led1;
  logic [5:0] bled0, bled1;
  wire txd0, txd1;
  int errors = 0, checks = 0;

  top_tn9k #(
      .CLK_DIV_LOG2(0),
      .POR_BITS(4)
  ) dut0 (
      .clk,
      .rst_btn,
      .sw_a(sw_a_pin),
      .sw_b(sw_b_pin),
      .sw_op(sw_op_pin),
      .uart_rxd(1'b1),
      .uart_txd(txd0),
      .led_ext(led0),
      .led_board(bled0)
  );
  top_tn9k #(
      .CLK_DIV_LOG2(2),
      .POR_BITS(4)
  ) dut1 (
      .clk,
      .rst_btn,
      .sw_a(sw_a_pin),
      .sw_b(sw_b_pin),
      .sw_op(sw_op_pin),
      .uart_rxd(1'b1),
      .uart_txd(txd1),
      .led_ext(led1),
      .led_board(bled1)
  );

  initial forever #5 clk = ~clk;

  function automatic logic [8:0] model(input logic [7:0] a, b, input logic [3:0] op);
    logic [31:0] za, zb, sa, sb, r;
    za = {24'd0, a};
    zb = {24'd0, b};
    sa = {{24{a[7]}}, a};
    sb = {{24{b[7]}}, b};
    case (op)
      4'd0:    r = za + zb;
      4'd1:    r = za - zb;
      4'd2:    r = za & zb;
      4'd3:    r = za | zb;
      4'd4:    r = za ^ zb;
      4'd5:    r = za << zb[4:0];
      4'd6:    r = za >> zb[4:0];
      4'd7:    r = $signed(sa) >>> zb[4:0];
      4'd8:    r = ($signed(sa) < $signed(sb)) ? 32'd1 : 32'd0;
      4'd9:    r = (za < zb) ? 32'd1 : 32'd0;
      default: r = 32'd0;
    endcase
    return r[8:0];
  endfunction

  task automatic check(input logic [7:0] a, b, input logic [3:0] op);
    logic [8:0] exp;
    exp = model(a, b, op);
    a_val = a;
    b_val = b;
    op_val = op;
    repeat (400) @(posedge clk);
    #1;
    checks++;
    if (led0 !== exp || led1 !== exp) begin
      errors++;
      $display("FAIL op=%0d A=%0d B=%0d: esperado %0d (%b), div0=%0d div2=%0d", op, a, b, exp, exp,
               led0, led1);
    end
  endtask

  logic [7:0] vals[0:5] = '{8'd0, 8'd1, 8'd7, 8'd127, 8'd128, 8'd255};

  initial begin
    repeat (150) @(posedge clk);
    for (int op = 0; op < 12; op++)
    for (int i = 0; i < 6; i++) for (int j = 0; j < 6; j++) check(vals[i], vals[j], op[3:0]);
    for (int k = 0; k < 120; k++)
    check(8'($urandom_range(255, 0)), 8'($urandom_range(255, 0)), 4'($urandom_range(11, 0)));

    if (errors == 0) $display("ALU_DEMO: TODAS LAS PRUEBAS PASARON (%0d comprobaciones)", checks);
    else $display("ALU_DEMO: %0d errores de %0d", errors, checks);
    $finish;
  end
endmodule
