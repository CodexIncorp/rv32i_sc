// ALU RV32I parametrizable (W = 32 por defecto).
// Flags en lógica POSITIVA (1 = verdadero). Cualquier inversión para LEDs
// activos en bajo se hace en el top de la placa, NO aquí.
module alu
  import alu_pkg::*;
#(
    parameter int W = 32
) (
    input  logic    [W-1:0] A,
    input  logic    [W-1:0] B,
    input  alu_op_t         OP,
    output logic    [W-1:0] OUTR,
    output logic            carry,     // ADD: acarreo | SUB: borrow (A < B sin signo)
    output logic            zero,
    output logic            overflow,  // desbordamiento con signo (ADD/SUB)
    output logic            negative
);
  localparam int SHW = $clog2(W);  // 5 bits para W = 32

  logic [    W:0] sumx;
  logic [SHW-1:0] shamt;

  assign shamt = B[SHW-1:0];  // RV32I: solo B[4:0]

  always_comb begin
    sumx     = '0;
    OUTR     = '0;
    carry    = 1'b0;
    overflow = 1'b0;

    case (OP)
      OP_ADD: begin
        sumx     = {1'b0, A} + {1'b0, B};
        OUTR     = sumx[W-1:0];
        carry    = sumx[W];
        overflow = (A[W-1] == B[W-1]) && (OUTR[W-1] != A[W-1]);
      end
      OP_SUB: begin
        sumx     = {1'b0, A} - {1'b0, B};
        OUTR     = sumx[W-1:0];
        carry    = sumx[W];  // borrow
        overflow = (A[W-1] != B[W-1]) && (OUTR[W-1] != A[W-1]);
      end
      OP_AND:  OUTR = A & B;
      OP_OR:   OUTR = A | B;
      OP_XOR:  OUTR = A ^ B;
      OP_SLL:  OUTR = A << shamt;
      OP_SRL:  OUTR = A >> shamt;
      OP_SRA:  OUTR = $signed(A) >>> shamt;
      OP_SLT:  OUTR = {{(W - 1) {1'b0}}, ($signed(A) < $signed(B))};
      OP_SLTU: OUTR = {{(W - 1) {1'b0}}, (A < B)};
      default: OUTR = '0;
    endcase
  end

  assign zero     = (OUTR == '0);
  assign negative = OUTR[W-1];
endmodule
