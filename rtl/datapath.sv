// Camino de datos del monociclo (fig. 7.15 del libro).
module datapath
  import rv32i_pkg::*;
  import alu_pkg::*;
(
    input  logic               clk,
    reset,
    // control
    input  result_src_t        result_src,
    input  logic               pc_src,
    alu_src,
    reg_write,
    input  imm_src_t           imm_src,
    input  alu_op_t            alu_control,
    output logic               zero,
    // memoria de instrucciones
    output logic        [31:0] pc,
    input  logic        [31:0] instr,
    // memoria de datos
    output logic        [31:0] alu_result,
    write_data,
    input  logic        [31:0] read_data
);
  logic [31:0] pc_next, pc_plus4, pc_target;
  logic [31:0] imm_ext, rd1, rd2, src_b, result;
  logic alu_carry, alu_ovf, alu_neg;  // flags sin usar por ahora

  // ---- logica del PC ----
  always_ff @(posedge clk)
    if (reset) pc <= 32'd0;
    else pc <= pc_next;

  assign pc_plus4  = pc + 32'd4;
  assign pc_target = pc + imm_ext;
  assign pc_next   = pc_src ? pc_target : pc_plus4;

  // ---- banco de registros ----
  regfile regs (
      .clk,
      .we3(reg_write),
      .a1 (instr[19:15]),
      .a2 (instr[24:20]),
      .a3 (instr[11:7]),
      .wd3(result),
      .rd1,
      .rd2
  );

  imm_ext ext (
      .instr (instr[31:7]),
      .immsrc(imm_src),
      .immext(imm_ext)
  );

  // ---- ALU ----
  assign src_b = alu_src ? imm_ext : rd2;

  alu #(
      .W(32)
  ) alu_i (
      .A(rd1),
      .B(src_b),
      .OP(alu_control),
      .OUTR(alu_result),
      .carry(alu_carry),
      .zero,
      .overflow(alu_ovf),
      .negative(alu_neg)
  );

  assign write_data = rd2;

  // ---- resultado que se escribe en rd ----
  always_comb begin
    case (result_src)
      RES_ALU: result = alu_result;
      RES_MEM: result = read_data;
      RES_PC4: result = pc_plus4;
      default: result = '0;
    endcase
  end
endmodule
