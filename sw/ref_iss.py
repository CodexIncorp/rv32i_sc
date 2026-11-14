#!/usr/bin/env python3
"""Modelo de referencia minimo (ISS) para validar .hex sin hardware.
Soporta: addi slti andi ori add sub and or slt lw sw beq jal.
Uso: python3 sw/ref_iss.py sw/riscvtest.hex"""
import sys
M = 0xFFFFFFFF
def s32(v): v &= M; return v - (1 << 32) if v >> 31 else v
def sx(v, b): v &= (1 << b) - 1; return v - (1 << b) if v >> (b - 1) else v

def run(words, max_steps=10000):
    pc, reg, mem, writes = 0, [0] * 32, {}, []
    for _ in range(max_steps):
        i = words[pc // 4]
        op, rd, f3 = i & 0x7F, (i >> 7) & 31, (i >> 12) & 7
        rs1, rs2, f7 = (i >> 15) & 31, (i >> 20) & 31, i >> 25
        a, b, npc, wb = reg[rs1], reg[rs2], pc + 4, None
        if op == 0x33:                                   # R-type
            if   f3 == 0: wb = a - b if f7 == 0x20 else a + b
            elif f3 == 2: wb = int(s32(a) < s32(b))
            elif f3 == 6: wb = a | b
            elif f3 == 7: wb = a & b
            else: raise SystemExit(f"R-type no soportado @0x{pc:X}")
        elif op == 0x13:                                 # I-type ALU
            imm = sx(i >> 20, 12)
            if   f3 == 0: wb = a + imm
            elif f3 == 2: wb = int(s32(a) < imm)
            elif f3 == 6: wb = a | (imm & M)
            elif f3 == 7: wb = a & (imm & M)
            else: raise SystemExit(f"I-type no soportado @0x{pc:X}")
        elif op == 0x03:                                 # lw
            wb = mem.get((a + sx(i >> 20, 12)) & M, 0)
        elif op == 0x23:                                 # sw
            addr = (a + sx(((i >> 25) << 5) | ((i >> 7) & 31), 12)) & M
            mem[addr] = b; writes.append((addr, b))
        elif op == 0x63:                                 # beq
            imm = sx((i >> 31) << 12 | ((i >> 7) & 1) << 11 |
                     ((i >> 25) & 63) << 5 | ((i >> 8) & 15) << 1, 13)
            if f3 == 0 and a == b: npc = pc + imm
        elif op == 0x6F:                                 # jal
            imm = sx((i >> 31) << 20 | ((i >> 12) & 255) << 12 |
                     ((i >> 20) & 1) << 11 | ((i >> 21) & 1023) << 1, 21)
            wb, npc = pc + 4, pc + imm
        else:
            raise SystemExit(f"opcode no soportado 0x{op:02X} @0x{pc:X}")
        if wb is not None and rd: reg[rd] = wb & M
        if npc == pc: return reg, writes                 # bucle infinito = fin
        pc = npc
    raise SystemExit("no termino")

if __name__ == "__main__":
    words = [int(l, 16) for l in open(sys.argv[1]) if l.strip()]
    reg, writes = run(words)
    print("escrituras (addr, dato):", [(a, v) for a, v in writes])
    print("RESULTADO:", "OK (25 en [100])" if (100, 25) in writes else "FALLO")
