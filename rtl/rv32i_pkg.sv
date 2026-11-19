// Constantes compartidas del procesador RV32I.
// Cada package nuevo debe anadirse a RTL_PKGS (Makefile) y a .vscode/settings.json.
package rv32i_pkg;
  // Formato de inmediato (el libro usa 2 bits; con lui/auipc hacen falta 5 formatos)
  typedef enum logic [2:0] {
    IMM_I = 3'b000,
    IMM_S = 3'b001,
    IMM_B = 3'b010,
    IMM_J = 3'b011,
    IMM_U = 3'b100
  } imm_src_t;

  // Selector del multiplexor de resultado (que se escribe en rd)
  typedef enum logic [1:0] {
    RES_ALU = 2'b00,  // resultado de la ALU
    RES_MEM = 2'b01,  // dato leido de memoria (lw)
    RES_PC4 = 2'b10   // PC + 4 (jal)
  } result_src_t;

  // "ALUOp" del decodificador principal (tabla 7.3 del libro)
  typedef enum logic [1:0] {
    ADEC_ADD   = 2'b00,  // lw, sw: sumar para calcular la direccion
    ADEC_SUB   = 2'b01,  // beq: restar para comparar
    ADEC_FUNCT = 2'b10   // tipo R / tipo I-ALU: decidir con funct3/funct7
  } alu_dec_op_t;

  // Origen del operando A de la ALU (lui usa 0, auipc usa el PC)
  typedef enum logic [1:0] {
    ASRC_RS1  = 2'b00,
    ASRC_PC   = 2'b01,
    ASRC_ZERO = 2'b10
  } alu_a_src_t;

  // Siguiente PC: secuencial, destino de rama/jal (PC + imm), o jalr (rs1 + imm)
  typedef enum logic [1:0] {
    PC_PLUS4  = 2'b00,
    PC_TARGET = 2'b01,
    PC_JALR   = 2'b10
  } pc_sel_t;

  // Opcodes RV32I (instr[6:0])
  localparam logic [6:0] OPC_LOAD   = 7'b0000011;
  localparam logic [6:0] OPC_OPIMM  = 7'b0010011;
  localparam logic [6:0] OPC_STORE  = 7'b0100011;
  localparam logic [6:0] OPC_OP     = 7'b0110011;
  localparam logic [6:0] OPC_BRANCH = 7'b1100011;
  localparam logic [6:0] OPC_JAL    = 7'b1101111;
  localparam logic [6:0] OPC_JALR   = 7'b1100111;
  localparam logic [6:0] OPC_LUI    = 7'b0110111;
  localparam logic [6:0] OPC_AUIPC  = 7'b0010111;
endpackage
