// Prueba del top real (con la ROM generada de io_test): LEDs = SW_A + SW_B.
// Dos instancias: CPU sin dividir y CPU dividida entre 4. Pines con polaridad real (DIP activo en bajo).
module top_tn9k_tb;
  logic clk = 0, rst_btn = 1;
  logic [7:0] a_val = 0, b_val = 0;
  wire [7:0] sw_a_pin = ~a_val, sw_b_pin = ~b_val;
  wire [3:0] sw_op_pin = 4'hF;  // OP = 0 (sin uso en io_test)
  logic [8:0] led0, led1;
  logic [5:0] bled0, bled1;
  wire txd0, txd1;
  int errors = 0;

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

  task automatic test_sum(input logic [7:0] a, b);
    logic [8:0] exp;
    exp   = {1'b0, a} + {1'b0, b};
    a_val = a;
    b_val = b;
    repeat (120) @(posedge clk);
    #1;
    if (led0 !== exp || led1 !== exp) begin
      errors++;
      $display("FAIL %0d + %0d: esperado %0d, div0=%0d div2=%0d", a, b, exp, led0, led1);
    end
  endtask

  initial begin
    repeat (120) @(posedge clk);  // reset de encendido y arranque
    test_sum(8'd0, 8'd0);
    test_sum(8'd1, 8'd2);
    test_sum(8'd100, 8'd155);
    test_sum(8'd200, 8'd100);  // 300: usa el noveno LED
    test_sum(8'd255, 8'd255);  // 510: maximo
    test_sum(8'hAA, 8'h55);

    rst_btn = 0;
    repeat (40) @(posedge clk);
    #1;  // boton de reset: LEDs a 0
    if (led0 !== 9'd0 || led1 !== 9'd0) begin
      errors++;
      $display("FAIL: el reset no apaga los LEDs");
    end
    rst_btn = 1;
    test_sum(8'd7, 8'd8);  // y se recupera

    if (errors == 0) $display("TOP: TODAS LAS PRUEBAS PASARON");
    else $display("TOP: %0d errores", errors);
    $finish;
  end
endmodule
