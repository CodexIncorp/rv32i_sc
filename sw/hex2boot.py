#!/usr/bin/env python3
"""Genera rtl/boot_rom.sv: el programa por defecto del bitstream, como una pequena ROM de LOGICA (sin
inicializar ninguna memoria). boot_copy.sv lo copia a la memoria de instrucciones al encender.
Maximo 512 palabras; para programas grandes usa el cargador UART (sw/upload.py).
Uso: python3 sw/hex2boot.py sw/io_test.hex rtl/boot_rom.sv"""
import sys, os
src, dst = sys.argv[1], sys.argv[2]
words = [int(l.strip(), 16) for l in open(src) if l.strip()]
if len(words) > 512: sys.exit(f"El programa por defecto tiene {len(words)} palabras; el maximo es 512. Para programas grandes usa sw/upload.py.")
L = [f"// GENERADO por sw/hex2boot.py desde {os.path.basename(src)} ({len(words)} palabras). NO editar a mano.",
     "// Para cambiar de programa:  make rom PROG=<nombre>",
     "module boot_rom (",
     "    input  logic [8:0]  addr,",
     "    output logic [31:0] data,",
     "    output logic [15:0] count       // numero de palabras",
     ");",
     f"    assign count = 16'd{len(words)};",
     "    always_comb begin",
     "        case (addr)"]
L += [f"            9'd{i}: data = 32'h{w:08X};" for i, w in enumerate(words)]
L += ["            default: data = 32'h00000000;", "        endcase", "    end", "endmodule", ""]
open(dst, "w").write("\n".join(L))
print(f"{dst}: {len(words)} palabras")
