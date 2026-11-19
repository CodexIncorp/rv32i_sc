// Decide si una rama se toma, a partir de los flags de la ALU restando rs1 - rs2.
//   beq  (000): zero            bne  (001): !zero
//   blt  (100): N xor V         bge  (101): !(N xor V)      (con signo)
//   bltu (110): borrow          bgeu (111): !borrow         (sin signo)
module branch_unit (
    input  logic [2:0] funct3,
    input  logic       zero,
    negative,
    overflow,
    carry,  // carry = borrow de la resta
    output logic       taken
);
  logic lt_signed;
  assign lt_signed = negative ^ overflow;

  always_comb begin
    case (funct3)
      3'b000:  taken = zero;
      3'b001:  taken = ~zero;
      3'b100:  taken = lt_signed;
      3'b101:  taken = ~lt_signed;
      3'b110:  taken = carry;
      3'b111:  taken = ~carry;
      default: taken = 1'b0;
    endcase
  end
endmodule
