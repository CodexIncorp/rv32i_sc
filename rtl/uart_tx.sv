// Transmisor UART 8N1.
module uart_tx #(
    parameter int CLKS_PER_BIT = 59
) (
    input  logic       clk,
    input  logic       start,  // pulso de 1 ciclo (ignorado si busy)
    input  logic [7:0] data,
    output logic       busy,
    output logic       tx
);
  localparam logic [15:0] FULL = 16'(CLKS_PER_BIT - 1);

  logic [ 9:0] sh = '1;
  logic [ 3:0] n = '0;
  logic [15:0] cnt = '0;
  logic        busy_q = 1'b0;

  always_ff @(posedge clk) begin
    if (!busy_q) begin
      if (start) begin
        sh     <= {1'b1, data, 1'b0};  // parada, datos, inicio (sale primero el inicio)
        n      <= '0;
        cnt    <= '0;
        busy_q <= 1'b1;
      end
    end else if (cnt == FULL) begin
      cnt <= '0;
      sh  <= {1'b1, sh[9:1]};
      if (n == 4'd9) busy_q <= 1'b0;
      else n <= n + 4'd1;
    end else cnt <= cnt + 16'd1;
  end

  assign busy = busy_q;
  assign tx   = busy_q ? sh[0] : 1'b1;
endmodule
