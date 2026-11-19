// GENERADO por sw/hex2rom.py desde io_test.hex (5 palabras). NO editar a mano.
// Para cambiar de programa:  make rom PROG=<nombre>
module imem_rom (
    input  logic [31:0] a,  // direccion en bytes (PC)
    output logic [31:0] rd
);
  always_comb begin
    case (a[7:2])
      6'd0: rd = 32'hFF002083;
      6'd1: rd = 32'hFF402103;
      6'd2: rd = 32'h002081B3;
      6'd3: rd = 32'hFE302C23;
      6'd4: rd = 32'hFF1FF06F;
      default: rd = 32'h00000013;  // nop
    endcase
  end
endmodule
