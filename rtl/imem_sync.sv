// Memoria de instrucciones SINCRONA para SIMULACION (carga un .hex con $readmemh).
// El hardware usa rtl/imem_hw.sv (generado con "make rom"), que no depende de rutas de archivo.
module imem_sync #(
    parameter int    WORDS     = 1024,
    parameter string INIT_FILE = ""
) (
    input  logic        clk,
    input  logic [31:0] addr,  // direccion en bytes
    output logic [31:0] rdata
);
  localparam int AW = $clog2(WORDS);
  logic [31:0] mem[WORDS-1:0];

  initial begin
    for (int i = 0; i < WORDS; i++) mem[i] = 32'h0000_0013;  // nop
    if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
  end

  always_ff @(posedge clk) rdata <= mem[addr[AW+1:2]];
endmodule
