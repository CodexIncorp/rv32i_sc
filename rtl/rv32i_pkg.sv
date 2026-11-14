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
endpackage
