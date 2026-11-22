#!/usr/bin/env python3
"""Simulador de referencia (ISS) de RV32I, escrito desde la tabla B.1 del libro.
Modela el MISMO sistema que el RTL: ROM de hasta 1024 palabras, RAM de 2048 palabras (se repite),
LEDs en 0xFFFFFFF8, switches leyendo 0. Imprime en el formato que usa core_dump_tb:
  P <pc>        un pc por instruccion ejecutada (la instruccion de bucle final, una vez)
  R xN <valor>  registros finales      M <i> <valor>  RAM final      L <leds>
Uso: python3 sw/rv32i_iss.py programa.hex"""
import sys

M32 = 0xFFFFFFFF
def s32(v):
    v &= M32
    return v - (1 << 32) if v & 0x80000000 else v
def sx(v, bits):
    v &= (1 << bits) - 1
    return v - (1 << bits) if v >> (bits - 1) else v

class ISS:
    RAM_WORDS, ROM_WORDS = 2048, 4096          # igual que core_dump_tb: RAM 8 KiB, instrucciones 16 KiB

    def __init__(self, words, dwords=None, junk=False):
        self.rom = list(words)
        self.reg = [0] * 32
        self.ram = [0xDEADBEEF if junk else 0] * self.RAM_WORDS       # junk: la RAM empieza con basura
        for i, w in enumerate(dwords or []): self.ram[i] = w
        self.leds = 0
        self.pc = 0
        self.trace = []
        self.timeout = False

    # ---------- memoria de datos ----------
    @staticmethod
    def is_io(a): return (a >> 4) == 0x0FFFFFFF

    def read_word(self, a):
        if self.is_io(a):
            return self.leds if ((a >> 2) & 3) == 2 else 0      # switches = 0 en las pruebas
        return self.ram[(a >> 2) % self.RAM_WORDS]

    def load(self, f3, a):
        w = self.read_word(a)
        b = (w >> (8 * (a & 3))) & 0xFF
        h = (w >> 16) & 0xFFFF if a & 2 else w & 0xFFFF
        return {0: sx(b, 8), 1: sx(h, 16), 4: b, 5: h}.get(f3, w) & M32

    def store(self, f3, a, d):
        size = f3 & 3
        if size == 0:   wd, we = (d & 0xFF) * 0x01010101, 1 << (a & 3)
        elif size == 1: wd, we = (d & 0xFFFF) * 0x00010001, 0xC if a & 2 else 0x3
        else:           wd, we = d & M32, 0xF
        if self.is_io(a):
            if ((a >> 2) & 3) == 2:
                if we & 1: self.leds = (self.leds & 0x100) | (wd & 0xFF)
                if we & 2: self.leds = (self.leds & 0xFF) | (((wd >> 8) & 1) << 8)
            return
        i = (a >> 2) % self.RAM_WORDS
        for lane in range(4):
            if (we >> lane) & 1:
                self.ram[i] = (self.ram[i] & ~(0xFF << (8 * lane))) | (((wd >> (8 * lane)) & 0xFF) << (8 * lane))

    # ---------- ejecucion ----------
    def step(self):
        pc = self.pc
        idx = (pc >> 2) % self.ROM_WORDS
        i = self.rom[idx] if idx < len(self.rom) else 0x13
        op, rd, f3 = i & 0x7F, (i >> 7) & 31, (i >> 12) & 7
        rs1, rs2, f7 = (i >> 15) & 31, (i >> 20) & 31, i >> 25
        a, b = self.reg[rs1], self.reg[rs2]
        npc, wb = (pc + 4) & M32, None

        if op == 0x37:   wb = i & 0xFFFFF000                                    # lui
        elif op == 0x17: wb = pc + (i & 0xFFFFF000)                             # auipc
        elif op == 0x6F:                                                         # jal
            imm = sx((i >> 31) << 20 | ((i >> 12) & 0xFF) << 12 | ((i >> 20) & 1) << 11 | ((i >> 21) & 0x3FF) << 1, 21)
            wb, npc = pc + 4, (pc + imm) & M32
        elif op == 0x67:                                                         # jalr
            npc, wb = (a + sx(i >> 20, 12)) & M32 & ~1, pc + 4
        elif op == 0x63:                                                         # ramas
            imm = sx((i >> 31) << 12 | ((i >> 7) & 1) << 11 | ((i >> 25) & 0x3F) << 5 | ((i >> 8) & 0xF) << 1, 13)
            t = {0: a == b, 1: a != b, 4: s32(a) < s32(b), 5: s32(a) >= s32(b), 6: a < b, 7: a >= b}.get(f3, False)
            if t: npc = (pc + imm) & M32
        elif op == 0x03: wb = self.load(f3, (a + sx(i >> 20, 12)) & M32)         # loads
        elif op == 0x23: self.store(f3, (a + sx(((i >> 25) << 5) | ((i >> 7) & 31), 12)) & M32, b)
        elif op in (0x13, 0x33):                                                 # ALU
            reg_type = op == 0x33
            y = b if reg_type else sx(i >> 20, 12) & M32
            sh = y & 31
            if f3 == 0:   wb = a - y if (reg_type and (i >> 30) & 1) else a + y
            elif f3 == 1: wb = a << sh
            elif f3 == 2: wb = int(s32(a) < s32(y))
            elif f3 == 3: wb = int(a < y)
            elif f3 == 4: wb = a ^ y
            elif f3 == 5: wb = (s32(a) >> sh) if (i >> 30) & 1 else (a >> sh)
            elif f3 == 6: wb = a | y
            else:         wb = a & y
        # cualquier otro opcode (fence, system...) se ejecuta como nop, igual que el RTL

        if wb is not None and rd: self.reg[rd] = wb & M32
        self.trace.append(pc)
        done = (npc == pc)
        self.pc = npc
        return done

    def run(self, max_steps=400000):
        for _ in range(max_steps):
            if self.step(): return
        self.timeout = True

    def dump(self):
        out = [f"P {p:08x}" for p in self.trace]
        out += [f"R x{r} {self.reg[r]:08x}" for r in range(1, 32)]
        out += [f"M {w} {self.ram[w]:08x}" for w in range(self.RAM_WORDS) if self.ram[w]]   # solo palabras distintas de cero
        out.append(f"L {self.leds:03x}")
        if self.timeout: out.append("TIMEOUT")
        return out

def load_hex(path):
    return [int(l.strip(), 16) for l in open(path) if l.strip()]

if __name__ == "__main__":
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("hex"); ap.add_argument("--dmem"); ap.add_argument("--junk", action="store_true")
    a = ap.parse_args()
    iss = ISS(load_hex(a.hex), load_hex(a.dmem) if a.dmem else None, a.junk)
    iss.run()
    print("\n".join(iss.dump()))
