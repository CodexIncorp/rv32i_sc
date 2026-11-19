#!/usr/bin/env python3
"""Genera rtl/imem_rom.sv (ROM sintetizable, sin archivos externos) desde un .hex.
Asi el hardware no depende de rutas de archivo (el problema de $readmemh en Gowin).
Uso: python3 sw/hex2rom.py sw/io_test.hex rtl/imem_rom.sv"""
import sys, os
src, dst = sys.argv[1], sys.argv[2]
words = [int(l.strip(), 16) for l in open(src) if l.strip()]
depth = 64
while depth < len(words): depth *= 2
aw = depth.bit_length() - 1
lines = [
    f"// GENERADO por sw/hex2rom.py desde {os.path.basename(src)} ({len(words)} palabras). NO editar a mano.",
    "// Para cambiar de programa:  make rom PROG=<nombre>",
    "module imem_rom (",
    "    input  logic [31:0] a,      // direccion en bytes (PC)",
    "    output logic [31:0] rd",
    ");",
    "    always_comb begin",
    f"        case (a[{aw+1}:2])",
]
for i, w in enumerate(words):
    lines.append(f"            {aw}'d{i}: rd = 32'h{w:08X};")
lines += ["            default: rd = 32'h00000013;   // nop", "        endcase", "    end", "endmodule", ""]
open(dst, "w").write("\n".join(lines))
print(f"{dst}: {len(words)} palabras, profundidad {depth}")
