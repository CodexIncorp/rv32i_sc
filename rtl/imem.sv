// Memoria de instrucciones (ROM), lectura combinacional. DEPTH palabras de 32 bits.
// INIT_FILE: archivo .hex, una palabra en hexadecimal por linea.
module imem #(
    parameter int    DEPTH     = 64,
    parameter string INIT_FILE = "sw/riscvtest.hex"
) (
    input  logic [31:0] a,  // direccion en bytes (PC)
    output logic [31:0] rd
);
  localparam int AW = $clog2(DEPTH);
  logic [31:0] rom[DEPTH-1:0];

  initial begin
    for (int i = 0; i < DEPTH; i++) rom[i] = 32'h0000_0013;  // nop (addi x0,x0,0)
    if (INIT_FILE != "") $readmemh(INIT_FILE, rom);
  end

  assign rd = rom[a[AW+1:2]];  // a[1:0] siempre 00: se ignoran
endmodule
