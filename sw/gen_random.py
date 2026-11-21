#!/usr/bin/env python3
"""Generador de programas RV32I aleatorios (ensamblador) para la prueba diferencial.
Solo usa instrucciones que el procesador implementa; ramas y saltos solo hacia adelante
(los saltos hacia atras se prueban en sw/t_branch.s y sw/t_jump.s). RAM: 0..255, accesos alineados.
Uso: python3 sw/gen_random.py <semilla> > prog.s"""
import random, sys

R_OPS  = ["add", "sub", "sll", "slt", "sltu", "xor", "srl", "sra", "or", "and"]
I_OPS  = ["addi", "slti", "sltiu", "xori", "ori", "andi"]
SH_OPS = ["slli", "srli", "srai"]
BR_OPS = ["beq", "bne", "blt", "bge", "bltu", "bgeu"]

def gen(seed):
    r = random.Random(seed)
    lines, nlab = [], [0]

    def rs():  return r.randint(0, 15)
    def rd():  return r.choice([0] + list(range(1, 16)) * 6)      # x0 de vez en cuando
    def imm12():
        return r.choice([0, -1, 1, 2047, -2048, r.randint(-2048, 2047), r.randint(-2048, 2047)])

    def simple():
        k = r.random()
        if   k < 0.34: return f"{r.choice(R_OPS)} x{rd()}, x{rs()}, x{rs()}"
        elif k < 0.54: return f"{r.choice(I_OPS)} x{rd()}, x{rs()}, {imm12()}"
        elif k < 0.62: return f"{r.choice(SH_OPS)} x{rd()}, x{rs()}, {r.randint(0, 31)}"
        elif k < 0.67: return f"lui x{rd()}, {r.getrandbits(20)}"
        elif k < 0.71: return f"auipc x{rd()}, {r.getrandbits(20)}"
        elif k < 0.80:                                              # stores
            op = r.choice(["sw", "sh", "sb"])
            off = {"sw": r.randrange(0, 256, 4), "sh": r.randrange(0, 256, 2), "sb": r.randrange(0, 256)}[op]
            return f"{op} x{rs()}, {off}(x0)"
        else:                                                       # loads
            op = r.choice(["lw", "lh", "lhu", "lb", "lbu"])
            off = {"lw": r.randrange(0, 256, 4), "lh": r.randrange(0, 256, 2), "lhu": r.randrange(0, 256, 2),
                   "lb": r.randrange(0, 256), "lbu": r.randrange(0, 256)}[op]
            return f"{op} x{rd()}, {off}(x0)"

    def label():
        nlab[0] += 1
        return f"L{nlab[0]}"

    for x in range(1, 16):                                          # valores iniciales variados
        v = r.getrandbits(32)
        lines.append(f"li x{x}, {v - (1 << 32) if v >> 31 else v}")

    for w in range(0, 64):                                          # RAM con datos variados: una direccion mal calculada se nota
        lines.append(f"sw x{1 + w % 15}, {4 * w}(x0)")
        if w % 5 == 4: lines.append(f"addi x{1 + (w // 5) % 15}, x{1 + (w // 5) % 15}, {r.randint(-2048, 2047)}")

    for _ in range(r.randint(60, 160)):
        k = r.random()
        if k < 0.72:
            lines.append(simple())
        elif k < 0.88:                                              # rama hacia adelante
            a = rs()
            b = a if r.random() < 0.25 else rs()
            L = label()
            lines.append(f"{r.choice(BR_OPS)} x{a}, x{b}, {L}")
            lines += [simple() for _ in range(r.randint(1, 3))]
            lines.append(f"{L}:")
        elif k < 0.92:                                              # acceso con REGISTRO base (rd puede ser el propio base)
            base = r.randrange(0, 125, 4)
            lines.append(f"li x27, {base}")
            op = r.choice(["lw", "lh", "lhu", "lb", "lbu", "sw", "sh", "sb"])
            step = {"lw": 4, "sw": 4, "lh": 2, "lhu": 2, "sh": 2}.get(op, 1)
            off = r.randrange(0, 124, step)
            if op[0] == "l":
                dst = 27 if r.random() < 0.5 else rd()
                lines.append(f"{op} x{dst}, {off}(x27)")
                lines.append(f"add x{rd()}, x{dst}, x{rs()}")             # uso inmediato del dato cargado
            else:
                lines.append(f"{op} x{rs()}, {off}(x27)")
        elif k < 0.95:                                              # jal hacia adelante
            L = label()
            lines.append(f"jal x{rd()}, {L}")
            lines += [simple() for _ in range(r.randint(1, 3))]
            lines.append(f"{L}:")
        else:                                                       # jalr hacia adelante (salta 1 instruccion)
            lines += ["auipc x28, 0", f"jalr x{r.choice([0, 29, 15])}, 12(x28)", simple()]

    lines.append("done: jal x0, done")
    return "\n".join(lines) + "\n"

if __name__ == "__main__":
    sys.stdout.write(gen(int(sys.argv[1])))
