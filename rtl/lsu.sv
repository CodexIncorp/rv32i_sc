// Unidad de carga/almacenamiento: accesos de byte, media palabra y palabra.
//  - Escritura: alinea el dato y genera un habilitador por byte (we[3:0]).
//  - Lectura:   elige el byte/half de la palabra leida y extiende con o sin signo.
// Solo accesos alineados (lh/sh en direcciones pares, lw/sw en multiplos de 4); no hay trampas.
// funct3: 000 lb/sb  001 lh/sh  010 lw/sw  100 lbu  101 lhu
module lsu (
    input  logic        mem_write,
    input  logic [ 2:0] funct3,
    input  logic [ 1:0] addr_lo,     // addr[1:0]
    input  logic [31:0] wdata,       // rs2
    output logic [31:0] wdata_al,    // dato alineado para la memoria
    output logic [ 3:0] we,          // habilitador por byte
    input  logic [31:0] rdata_word,  // palabra leida (alineada)
    output logic [31:0] rdata        // dato del load, ya extendido
);
  // ---- escritura ----
  always_comb begin
    wdata_al = wdata;
    we       = 4'b0000;
    if (mem_write) begin
      case (funct3[1:0])
        2'b00: begin  // sb
          wdata_al = {4{wdata[7:0]}};
          case (addr_lo)
            2'd0:    we = 4'b0001;
            2'd1:    we = 4'b0010;
            2'd2:    we = 4'b0100;
            default: we = 4'b1000;
          endcase
        end
        2'b01: begin  // sh
          wdata_al = {2{wdata[15:0]}};
          we       = addr_lo[1] ? 4'b1100 : 4'b0011;
        end
        default: we = 4'b1111;  // sw
      endcase
    end
  end

  // ---- lectura ----
  logic [ 7:0] b;
  logic [15:0] h;
  always_comb begin
    case (addr_lo)
      2'd0:    b = rdata_word[7:0];
      2'd1:    b = rdata_word[15:8];
      2'd2:    b = rdata_word[23:16];
      default: b = rdata_word[31:24];
    endcase
    h = addr_lo[1] ? rdata_word[31:16] : rdata_word[15:0];

    case (funct3)
      3'b000:  rdata = {{24{b[7]}}, b};  // lb
      3'b001:  rdata = {{16{h[15]}}, h};  // lh
      3'b100:  rdata = {24'd0, b};  // lbu
      3'b101:  rdata = {16'd0, h};  // lhu
      default: rdata = rdata_word;  // lw
    endcase
  end
endmodule
