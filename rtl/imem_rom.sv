// GENERADO por sw/hex2rom.py desde alu_demo.hex (49 palabras). NO editar a mano.
// Para cambiar de programa:  make rom PROG=<nombre>
module imem_rom (
    input  logic [31:0] a,  // direccion en bytes (PC)
    output logic [31:0] rd
);
  always_comb begin
    case (a[7:2])
      6'd0: rd = 32'hFF002083;
      6'd1: rd = 32'hFF402103;
      6'd2: rd = 32'hFFC02183;
      6'd3: rd = 32'h01809313;
      6'd4: rd = 32'h41835313;
      6'd5: rd = 32'h01811393;
      6'd6: rd = 32'h4183D393;
      6'd7: rd = 32'h00000293;
      6'd8: rd = 32'h04018863;
      6'd9: rd = 32'h00100213;
      6'd10: rd = 32'h04418863;
      6'd11: rd = 32'h00200213;
      6'd12: rd = 32'h04418863;
      6'd13: rd = 32'h00300213;
      6'd14: rd = 32'h04418863;
      6'd15: rd = 32'h00400213;
      6'd16: rd = 32'h04418863;
      6'd17: rd = 32'h00500213;
      6'd18: rd = 32'h04418863;
      6'd19: rd = 32'h00600213;
      6'd20: rd = 32'h04418863;
      6'd21: rd = 32'h00700213;
      6'd22: rd = 32'h04418863;
      6'd23: rd = 32'h00800213;
      6'd24: rd = 32'h04418863;
      6'd25: rd = 32'h00900213;
      6'd26: rd = 32'h04418863;
      6'd27: rd = 32'h0500006F;
      6'd28: rd = 32'h002082B3;
      6'd29: rd = 32'h0480006F;
      6'd30: rd = 32'h402082B3;
      6'd31: rd = 32'h0400006F;
      6'd32: rd = 32'h0020F2B3;
      6'd33: rd = 32'h0380006F;
      6'd34: rd = 32'h0020E2B3;
      6'd35: rd = 32'h0300006F;
      6'd36: rd = 32'h0020C2B3;
      6'd37: rd = 32'h0280006F;
      6'd38: rd = 32'h002092B3;
      6'd39: rd = 32'h0200006F;
      6'd40: rd = 32'h0020D2B3;
      6'd41: rd = 32'h0180006F;
      6'd42: rd = 32'h402352B3;
      6'd43: rd = 32'h0100006F;
      6'd44: rd = 32'h007322B3;
      6'd45: rd = 32'h0080006F;
      6'd46: rd = 32'h0020B2B3;
      6'd47: rd = 32'hFE502C23;
      6'd48: rd = 32'hF41FF06F;
      default: rd = 32'h00000013;  // nop
    endcase
  end
endmodule
