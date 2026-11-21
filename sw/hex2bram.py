#!/usr/bin/env python3
"""Genera rtl/imem_hw.sv: memoria de instrucciones SINCRONA (BSRAM), con el programa ya dentro del
propio archivo (sin $readmemh ni rutas). El tamano se fija con --words (potencia de 2), asi la memoria
tiene su tamano completo aunque el programa sea corto.
Uso: python3 sw/hex2bram.py sw/io_test.hex rtl/imem_hw.sv [--words 1024]"""
import sys, os, argparse
ap = argparse.ArgumentParser()
ap.add_argument("hex"); ap.add_argument("out"); ap.add_argument("--words", type=int, default=1024)
args = ap.parse_args()
words = [int(l.strip(), 16) for l in open(args.hex) if l.strip()]
depth = args.words
if depth & (depth - 1) or depth > 32768: sys.exit("--words debe ser potencia de 2 y <= 32768")
if len(words) > depth: sys.exit(f"El programa tiene {len(words)} palabras y la memoria solo {depth}: usa --words {1 << (len(words)-1).bit_length()}")
aw = depth.bit_length() - 1
L = [f"// GENERADO por sw/hex2bram.py desde {os.path.basename(args.hex)} ({len(words)} de {depth} palabras). NO editar a mano.",
     "// Para cambiar de programa:  make rom PROG=<nombre>",
     "module imem_hw (",
     "    input  logic        clk,",
     "    input  logic [31:0] addr,      // direccion en bytes (la del ciclo SIGUIENTE)",
     "    output logic [31:0] rdata,     // instruccion, registrada",
     "    // escritura por el cargador UART (procesador detenido)",
     "    input  logic        we,",
     "    input  logic [15:0] waddr,     // indice de palabra",
     "    input  logic [31:0] wdata",
     ");",
     f"    logic [31:0] mem [{depth-1}:0];",
     "",
     "    initial begin",
     f"        for (int i = 0; i < {depth}; i++) mem[i] = 32'h00000013;   // nop"]
L += [f"        mem[{i}] = 32'h{w:08X};" for i, w in enumerate(words)]
L += ["    end", "", "    always_ff @(posedge clk) begin",
      f"        if (we && waddr < 16'd{depth}) mem[waddr[{aw-1}:0]] <= wdata;",
      f"        rdata <= mem[addr[{aw+1}:2]];", "    end", "endmodule", ""]
open(args.out, "w").write("\n".join(L))
print(f"{args.out}: {len(words)} palabras en una memoria de {depth} ({depth*4//1024} KiB)")
