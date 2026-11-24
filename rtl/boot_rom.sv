// GENERADO por sw/hex2boot.py desde io_test.hex (5 palabras). NO editar a mano.
// Para cambiar de programa:  make rom PROG=<nombre>
module boot_rom (
    input  logic [ 8:0] addr,
    output logic [31:0] data,
    output logic [15:0] count  // numero de palabras
);
  assign count = 16'd5;
  always_comb begin
    case (addr)
      9'd0: data = 32'hFF002083;
      9'd1: data = 32'hFF402103;
      9'd2: data = 32'h002081B3;
      9'd3: data = 32'hFE302C23;
      9'd4: data = 32'hFF1FF06F;
      default: data = 32'h00000000;
    endcase
  end
endmodule
