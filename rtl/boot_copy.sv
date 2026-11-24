// Copia el programa por defecto (boot_rom.sv, en logica) a la memoria de instrucciones UNA vez, al configurarse
// la FPGA (los registros arrancan con el valor inicial: busy = 1). El boton de reset NO lo repite: asi un programa
// cargado por UART sobrevive a un reset. Mientras copia, el procesador esta detenido (busy).
module boot_copy (
    input  logic        clk,
    output logic        busy,
    output logic        we,
    output logic [15:0] waddr,
    output logic [31:0] wdata
);
  logic [ 8:0] idx = '0;
  logic        busy_q = 1'b1;
  logic [31:0] data;
  logic [15:0] count;

  boot_rom rom (
      .addr(idx),
      .data,
      .count
  );

  always_ff @(posedge clk)
    if (busy_q) begin
      if (16'(idx) + 16'd1 >= count) busy_q <= 1'b0;
      idx <= idx + 9'd1;
    end

  assign busy  = busy_q;
  assign we    = busy_q && (count != 16'd0);
  assign waddr = 16'(idx);
  assign wdata = data;
endmodule
