// Camino de datos del monociclo RV32I.
module datapath
  import rv32i_pkg::*;
  import alu_pkg::*;
(
    input  logic               clk,
    reset,
    // control
    input  result_src_t        result_src,
    input  pc_sel_t            pc_sel,
    input  logic               alu_src,
    input  alu_a_src_t         alu_a_src,
    input  logic               reg_write,
    input  imm_src_t           imm_src,
    input  alu_op_t            alu_control,
    output logic               zero,
    negative,
    overflow,
    carry,
    // memoria de instrucciones
    output logic        [31:0] pc,
    input  logic        [31:0] instr,
    // memoria de datos
    output logic        [31:0] alu_result,
    write_data,
    input  logic        [31:0] read_data
);
  logic [31:0] pc_next, pc_plus4, pc_target;
  logic [31:0] imm_ext, rd1, rd2, src_a, src_b, result;

  // ---- logica del PC ----
  always_ff @(posedge clk)
    if (reset) pc <= 32'd0;
    else pc <= pc_next;

  assign pc_plus4  = pc + 32'd4;
  assign pc_target = pc + imm_ext;

  always_comb begin
    case (pc_sel)
      PC_TARGET: pc_next = pc_target;
      PC_JALR:   pc_next = {alu_result[31:1], 1'b0};  // jalr: (rs1 + imm) con el bit 0 en 0
      default:   pc_next = pc_plus4;
    endcase
  end

  // ---- banco de registros (sin escribir mientras haya reset) ----
  regfile regs (
      .clk,
      .we3(reg_write & ~reset),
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
  always_comb begin
    case (alu_a_src)
      ASRC_PC:   src_a = pc;
      ASRC_ZERO: src_a = 32'd0;
      default:   src_a = rd1;
    endcase
  end
  assign src_b = alu_src ? imm_ext : rd2;

  alu #(
      .W(32)
  ) alu_i (
      .A(src_a),
      .B(src_b),
      .OP(alu_control),
      .OUTR(alu_result),
      .carry,
      .zero,
      .overflow,
      .negative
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
