// Banco de registros RV32I: 32 x 32 bits, 2 lecturas combinacionales, 1 escritura sincrona.
// x0 vale siempre 0 (no se puede escribir).
module regfile (
    input logic clk,
    input logic we3,  // habilita escritura
    input logic [4:0] a1,
    a2,
    a3,  //rs1, rs2, rd
    input logic [31:0] wd3,  // dato a escribir
    output logic [31:0] rd1,
    rd2  // datos leidos
);
  logic [31:0] rf[31:0];  // 32 registros de 32 bits

  initial begin
    for (int i = 0; i < 32; i++) rf[i] = '0;
  end

  always_ff @(posedge clk) if (we3 && (a3 != 5'd0)) rf[a3] <= wd3;  // escribir en el registro a3

  assign rd1 = (a1 == 5'd0) ? 32'd0 : rf[a1];  // leer registro a1
  assign rd2 = (a2 == 5'd0) ? 32'd0 : rf[a2];  // leer registro a2
endmodule
