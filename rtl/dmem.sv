// Memoria de datos (RAM): 4 bancos de byte, escritura y LECTURA SINCRONAS (se infiere como BSRAM).
// El dato leido aparece registrado: llega un ciclo despues de presentar la direccion
// (por eso el nucleo ejecuta los loads en 2 ciclos). Lectura "primero lee": un acceso que lee y escribe
// la misma direccion en el mismo ciclo devuelve el valor anterior.
module dmem #(
    parameter int DEPTH = 64  // palabras de 32 bits (potencia de 2)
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
      logic [7:0] mem[DEPTH-1:0]  /* synthesis syn_ramstyle = "block_ram" */;

      // Sin bucle de inicializacion: GowinSynthesis limita los bucles a 2000 vueltas y la memoria de
      // bloques ya arranca en ceros. (Verilator tambien inicializa a cero por defecto.)
      always_ff @(posedge clk) begin
        if (we[i]) mem[a[AW+1:2]] <= wd[8*i+:8];
        rd[8*i+:8] <= mem[a[AW+1:2]];
      end
    end
  endgenerate
endmodule
