// Prueba del cargador por UART sobre el TOP completo: el testbench hace de PC.
// Envia los flujos que genera sw/upload.py (+s1/+n1, +s2/+n2) bit a bit por uart_rxd.
//   1. Sin cargar nada, corre el programa del bitstream (suma de los DIP).
//   2. Carga programa + datos (varios paquetes) y ejecuta: los LEDs muestran el dato cargado.
//   3. Carga otro programa encima.  4. Checksum erroneo -> responde 'E'.  5. Recuperacion.
//   6. Tiempo de espera: un paquete a medias no deja la CPU detenida para siempre.
//   7. El boton de reset no recarga el programa de arranque encima del cargado por UART.
module uart_boot_tb;
  localparam int CPB = 10;  // ciclos de reloj por bit (27 MHz / 2.7 Mbaudios)
  logic clk = 0, rst_btn = 1, uart_rxd = 1;
  wire uart_txd;
  logic [7:0] a_val = 3, b_val = 4;
  wire  [7:0] sw_a_pin = ~a_val, sw_b_pin = ~b_val;
  wire  [3:0] sw_op_pin = 4'hF;
  logic [8:0] leds;
  logic [5:0] bled;
  int errors = 0, nK = 0, nE = 0;
  logic [7:0] mem1[0:4095], mem2[0:4095];
  int n1, n2;
  string f1, f2;

  top_tn9k #(
      .CLK_DIV_LOG2(0),
      .POR_BITS(4),
      .UART_BAUD(2_700_000),
      .BOOT_TIMEOUT(6000)
  ) dut (
      .clk,
      .rst_btn,
      .sw_a(sw_a_pin),
      .sw_b(sw_b_pin),
      .sw_op(sw_op_pin),
      .uart_rxd,
      .uart_txd,
      .led_ext(leds),
      .led_board(bled)
  );

  initial forever #5 clk = ~clk;

  // ---- el PC transmite ----
  task automatic send_byte(input logic [7:0] b);
    uart_rxd = 0;
    repeat (CPB) @(posedge clk);
    for (int i = 0; i < 8; i++) begin
      uart_rxd = b[i];
      repeat (CPB) @(posedge clk);
    end
    uart_rxd = 1;
    repeat (CPB) @(posedge clk);
  endtask
  task automatic send_mem1();
    for (int i = 0; i < n1; i++) send_byte(mem1[i]);
  endtask
  task automatic send_mem2();
    for (int i = 0; i < n2; i++) send_byte(mem2[i]);
  endtask

  // ---- el PC recibe las respuestas ----
  initial
    forever begin
      logic [7:0] v;
      @(negedge uart_txd);
      repeat (CPB + CPB / 2) @(posedge clk);
      for (int i = 0; i < 8; i++) begin
        v[i] = uart_txd;
        repeat (CPB) @(posedge clk);
      end
      if (v == "K") nK++;
      else if (v == "E") nE++;
      else begin
        errors++;
        $display("FAIL: respuesta inesperada %h", v);
      end
    end

  task automatic expect_leds(input string what, input logic [8:0] e);
    repeat (300) @(posedge clk);
    #1;
    if (leds !== e) begin
      errors++;
      $display("FAIL %s: LEDs = %h (esperado %h)", what, leds, e);
    end
  endtask
  task automatic expect_ack(input string what, input int k, input int e);
    repeat (400) @(posedge clk);  // enviar una respuesta por UART tarda ~100 ciclos
    if (nK !== k || nE !== e) begin
      errors++;
      $display("FAIL %s: respuestas K=%0d E=%0d (esperado K=%0d E=%0d)", what, nK, nE, k, e);
    end
  endtask

  initial begin
    if (!$value$plusargs(
            "s1=%s", f1
        ) || !$value$plusargs(
            "n1=%d", n1
        ) || !$value$plusargs(
            "s2=%s", f2
        ) || !$value$plusargs(
            "n2=%d", n2
        )) begin
      $display("ERROR: faltan +s1= +n1= +s2= +n2=");
      $finish;
    end
    $readmemh(f1, mem1);
    $readmemh(f2, mem2);

    repeat (200) @(posedge clk);
    expect_leds("1) programa del bitstream (3 + 4)", 9'd7);
    a_val = 8'd10;
    b_val = 8'd20;  // el programa debe seguir repitiendose (bucle completo)
    expect_leds("1b) el programa del bitstream sigue en bucle (10 + 20)", 9'd30);
    a_val = 8'd3;
    b_val = 8'd4;

    send_mem1();  // 3 paquetes + ejecutar = 4 'K'
    expect_ack("2) acuses", 4, 0);
    expect_leds("2) dato cargado por UART", 9'h1A5);

    send_mem2();  // 1 paquete + ejecutar = 2 'K'
    expect_ack("3) acuses", 6, 0);
    expect_leds("3) programa nuevo", 9'h055);

    // 4) paquete con checksum erroneo
    send_byte(8'hA5);
    send_byte(8'h00);
    send_byte(8'h00);
    send_byte(8'h00);
    send_byte(8'h01);
    send_byte(8'h00);
    send_byte(8'h13);
    send_byte(8'h00);
    send_byte(8'h00);
    send_byte(8'h00);
    send_byte(8'hFF);  // la suma real seria 13
    expect_ack("4) checksum malo", 6, 1);
    if (dut.cpu_hold !== 1'b1) begin
      errors++;
      $display("FAIL 4): la CPU deberia seguir detenida");
    end

    send_mem1();  // 5) se recupera
    expect_ack("5) acuses", 10, 1);
    expect_leds("5) recuperacion", 9'h1A5);

    // 6) tiempo de espera: solo la cabecera, nada mas
    send_byte(8'hA5);
    repeat (50) @(posedge clk);
    if (dut.cpu_hold !== 1'b1) begin
      errors++;
      $display("FAIL 6): la CPU deberia detenerse al recibir 0xA5");
    end
    if (leds !== 9'd0) begin
      errors++;
      $display("FAIL 6): LEDs deberian estar apagados con la CPU detenida");
    end
    repeat (7000) @(posedge clk);
    if (dut.cpu_hold !== 1'b0) begin
      errors++;
      $display("FAIL 6): la CPU no se solto tras el tiempo de espera");
    end
    expect_leds("6) tras el tiempo de espera", 9'h1A5);

    // 7) el boton de reset reinicia el programa cargado por UART; NO vuelve a copiar el programa del bitstream
    rst_btn = 0;
    repeat (40) @(posedge clk);
    rst_btn = 1;
    expect_leds("7) tras el reset sigue el programa cargado (no el de arranque)", 9'h1A5);

    if (errors == 0) $display("UART_BOOT: TODAS LAS PRUEBAS PASARON");
    else $display("UART_BOOT: %0d errores", errors);
    $finish;
  end
endmodule
