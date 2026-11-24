// Memoria de instrucciones del HARDWARE (un puerto, lectura sincrona: la instruccion llega registrada).
// Mientras el cargador escribe (we = 1) la direccion es la de escritura; el resto del tiempo es la del PC.
// El procesador esta detenido durante la carga. Las escrituras pasadas del tamano se envuelven.
//
// En SIMULACION (Verilator) es una instancia de dmem. En SINTESIS (Gowin) se instancian DIRECTAMENTE
// bloques BSRAM (primitiva SP): GowinSynthesis NO infiere BSRAM para esta memoria cuando pasa de 512
// palabras (cae a flip-flops: ~15.9k DFF contra un limite de 6693). Cada bloque es de 2048 x 8 bits;
// hay 4 carriles de byte (los 4 bytes de la palabra) por cada banco de 2048 palabras.
// WORDS debe ser multiplo de 2048 en hardware: 4096 = 16 KiB = 8 bloques de los 26 disponibles.
module imem_hw #(
    parameter int WORDS = 4096  // palabras de 32 bits: 4096 = 16 KiB
) (
    input  logic        clk,
    input  logic [31:0] addr,   // direccion en bytes (la del ciclo SIGUIENTE)
    output logic [31:0] rdata,  // instruccion, registrada
    input  logic        we,
    input  logic [15:0] waddr,  // indice de palabra
    input  logic [31:0] wdata
);
  wire [31:0] a = we ? {14'd0, waddr, 2'b00} : addr;

`ifdef VERILATOR
  dmem #(
      .DEPTH(WORDS)
  ) ram (
      .clk,
      .we({4{we}}),
      .a (a),
      .wd(wdata),
      .rd(rdata)
  );
`else
  localparam int NB = WORDS / 2048;  // bancos de 2048 palabras
  localparam int BW = (NB > 1) ? $clog2(NB) : 1;

  wire  [  10:0] idx = a[12:2];  // indice de palabra dentro del banco
  wire  [BW-1:0] bank = (NB > 1) ? a[12+BW:13] : 1'b0;

  logic [BW-1:0] bank_q;  // banco leido: la salida llega un ciclo despues
  always_ff @(posedge clk) bank_q <= bank;

  wire [NB*32-1:0] dall;  // salida de cada banco, 32 bits

  genvar b, l;
  generate
    for (b = 0; b < NB; b++) begin : bk
      for (l = 0; l < 4; l++) begin : ln
        wire [31:0] do_w;
        SP #(
            .READ_MODE (1'b0),   // salida sin registro extra: latencia de 1 ciclo
            .WRITE_MODE(2'b00),  // normal
            .BIT_WIDTH (8),
            .BLK_SEL   (3'b000),
            .RESET_MODE("SYNC")
        ) sp (
            .DO    (do_w),
            .CLK   (clk),
            .OCE   (1'b1),
            .CE    (bank == b),               // el banco se selecciona con CE
            .RESET (1'b0),
            .WRE   (we),
            .AD    ({idx, 3'b000}),           // x8: AD[13:3] = direccion
            .DI    ({24'd0, wdata[8*l+:8]}),
            .BLKSEL(3'b000)
        );
        assign dall[b*32+8*l+:8] = do_w[7:0];
      end
    end
  endgenerate

  assign rdata = dall[bank_q*32+:32];
`endif
endmodule
