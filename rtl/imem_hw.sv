// GENERADO por sw/hex2bram.py desde io_test.hex (5 de 4096 palabras). NO editar a mano.
// Para cambiar de programa:  make rom PROG=<nombre>
module imem_hw (
    input  logic        clk,
    input  logic [31:0] addr,   // direccion en bytes (la del ciclo SIGUIENTE)
    output logic [31:0] rdata,  // instruccion, registrada
    // escritura por el cargador UART (procesador detenido)
    input  logic        we,
    input  logic [15:0] waddr,  // indice de palabra
    input  logic [31:0] wdata
);
  logic [31:0] mem[4095:0];

  initial begin
    for (int i = 0; i < 4096; i++) mem[i] = 32'h00000013;  // nop
    mem[0] = 32'hFF002083;
    mem[1] = 32'hFF402103;
    mem[2] = 32'h002081B3;
    mem[3] = 32'hFE302C23;
    mem[4] = 32'hFF1FF06F;
  end

  always_ff @(posedge clk) begin
    if (we && waddr < 16'd4096) mem[waddr[11:0]] <= wdata;
    rdata <= mem[addr[13:2]];
  end
endmodule
