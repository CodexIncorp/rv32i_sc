// Memoria de datos (RAM): 4 bancos de byte, lectura combinacional, escritura sincrona por byte.
module dmem #(
    parameter int DEPTH = 64  // palabras de 32 bits
) (
    input  logic        clk,
    input  logic [ 3:0] we,   // habilitador por byte
    input  logic [31:0] a,    // direccion en bytes
    input  logic [31:0] wd,
    output logic [31:0] rd
);
  localparam int AW = $clog2(DEPTH);

  genvar i;
  generate
    for (i = 0; i < 4; i++) begin : lane
      logic [7:0] mem[DEPTH-1:0];

      initial begin
        for (int k = 0; k < DEPTH; k++) mem[k] = 8'd0;
      end

      always_ff @(posedge clk) if (we[i]) mem[a[AW+1:2]] <= wd[8*i+:8];

      assign rd[8*i+:8] = mem[a[AW+1:2]];
    end
  endgenerate
endmodule
