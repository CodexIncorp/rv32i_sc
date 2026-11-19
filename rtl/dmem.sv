// Memoria de datos (RAM): lectura combinacional, escritura sincrona. DEPTH palabras de 32 bits.
module dmem #(
    parameter int DEPTH = 64
) (
    input  logic        clk,
    input  logic        we,
    input  logic [31:0] a,    // direccion en bytes
    input  logic [31:0] wd,
    output logic [31:0] rd
);
  localparam int AW = $clog2(DEPTH);
  logic [31:0] ram[DEPTH-1:0];

  initial begin
    for (int i = 0; i < DEPTH; i++) ram[i] = '0;
  end

  always_ff @(posedge clk) if (we) ram[a[AW+1:2]] <= wd;

  assign rd = ram[a[AW+1:2]];
endmodule
