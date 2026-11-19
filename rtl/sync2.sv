// Sincronizador de 2 flip-flops para entradas asincronas (switches, botones).
module sync2 #(
    parameter int W = 1
) (
    input  logic         clk,
    input  logic [W-1:0] d,
    output logic [W-1:0] q
);
  logic [W-1:0] meta = '0, stable = '0;
  always_ff @(posedge clk) begin
    meta   <= d;
    stable <= meta;
  end
  assign q = stable;
endmodule
