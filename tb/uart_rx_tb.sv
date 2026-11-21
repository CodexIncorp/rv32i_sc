// Receptor UART: tolerancia a la velocidad del PC (+-4 %), fase aleatoria respecto al reloj,
// error de trama (bit de parada en 0) y pulsos espurios. Tiempos en unidades de simulacion:
// reloj = 1000, un bit nominal = 16 ciclos = 16000.
module uart_rx_tb;
  logic clk = 0, rx = 1, valid;
  logic [7:0] data;
  int         errors = 0;
  int         count = 0;
  logic [7:0] last = '0;

  uart_rx #(
      .CLKS_PER_BIT(16)
  ) dut (
      .clk,
      .rx,
      .valid,
      .data
  );

  initial forever #500 clk = ~clk;

  always_ff @(posedge clk)
    if (valid) begin
      count <= count + 1;
      last  <= data;
    end

  task automatic send(input logic [7:0] b, input int tbit, input logic stop);
    int dly;
    dly = $urandom_range(999, 0);  // fase aleatoria respecto al reloj
    #(dly);
    rx = 0;
    #(tbit);
    for (int i = 0; i < 8; i++) begin
      rx = b[i];
      #(tbit);
    end
    rx = stop;
    #(tbit);
    rx = 1;
    #(2 * tbit);
  endtask

  task automatic run(input string name, input int tbit);
    for (int k = 0; k < 150; k++) begin
      logic [7:0] b;
      int prev_n;
      b = 8'($urandom);
      prev_n = count;
      send(b, tbit, 1'b1);
      if (count != prev_n + 1 || last !== b) begin
        errors++;
        $display("FAIL %s: enviado %h, recibido %h (recibidos %0d)", name, b, last, count - prev_n);
      end
    end
  endtask

  initial begin
    #5000;
    run("velocidad nominal", 16000);
    run("4% mas rapido", 15360);
    run("4% mas lento", 16640);

    begin  // bit de parada erroneo: no debe entregarse el byte
      int prev_n = count;
      send(8'h5A, 16000, 1'b0);
      if (count != prev_n) begin
        errors++;
        $display("FAIL: acepto un byte con error de trama");
      end
    end
    begin  // pulso espurio corto: no es un byte
      int prev_n = count;
      rx = 0;
      #3000;
      rx = 1;
      #40000;
      if (count != prev_n) begin
        errors++;
        $display("FAIL: un pulso espurio produjo un byte");
      end
    end
    send(8'hA5, 16000, 1'b1);  // y despues sigue funcionando
    if (last !== 8'hA5) begin
      errors++;
      $display("FAIL: no se recupero tras los errores");
    end

    if (errors == 0) $display("UART_RX: TODAS LAS PRUEBAS PASARON (450 bytes con 3 velocidades)");
    else $display("UART_RX: %0d errores", errors);
    $finish;
  end
endmodule
