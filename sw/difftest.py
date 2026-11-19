#!/usr/bin/env python3
"""Prueba diferencial: ejecuta cada programa en el RTL (Verilator) y en el ISS de Python
y compara traza de PCs, registros, RAM y LEDs.
  - Programas dirigidos: sw/t_*.s
  - Programas aleatorios: --rand N (semillas 1..N)
Uso: python3 sw/difftest.py --bin /tmp/rv32i_sc/core_dump_tb/Vcore_dump_tb --rand 100"""
import argparse, glob, os, re, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import rv32i_iss, gen_random

TMP = "/tmp/rv32i_sc/diff"
AS, OBJCOPY = "riscv64-unknown-elf-as", "riscv64-unknown-elf-objcopy"

def assemble(src, name):
    o, b, h = (f"{TMP}/{name}.{e}" for e in ("o", "bin", "hex"))
    p = subprocess.run([AS, "-march=rv32i", "-mabi=ilp32", "-o", o, src], capture_output=True, text=True)
    if p.returncode != 0:
        sys.exit(f"ERROR al ensamblar {src}:\n{p.stderr}")
    subprocess.run([OBJCOPY, "-O", "binary", "-j", ".text", o, b], check=True)
    data = open(b, "rb").read()
    data += b"\x00" * (-len(data) % 4)
    with open(h, "w") as f:
        for i in range(0, len(data), 4):
            f.write(f"{int.from_bytes(data[i:i+4], 'little'):08x}\n")
    return h

def run_rtl(binpath, hexfile):
    out = subprocess.run([binpath, f"+hex={hexfile}"], capture_output=True, text=True, timeout=120).stdout
    return [l for l in out.splitlines() if re.match(r"^([PRML] |TIMEOUT|ERROR)", l)]

def run_iss(hexfile):
    iss = rv32i_iss.ISS(rv32i_iss.load_hex(hexfile))
    iss.run()
    return iss.dump()

def compare(name, src, binpath):
    h = assemble(src, name)
    a, b = run_iss(h), run_rtl(binpath, h)
    if a == b:
        return True, len(rv32i_iss.load_hex(h)), sum(1 for l in a if l.startswith("P "))
    for i in range(max(len(a), len(b))):
        la, lb = (a[i] if i < len(a) else "<fin>"), (b[i] if i < len(b) else "<fin>")
        if la != lb:
            print(f"  DIFERENCIA en {name}, linea {i}:  ISS = {la}   RTL = {lb}")
            if i > 0: print(f"  (linea anterior: {a[i-1]})")
            break
    return False, 0, 0

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--bin", required=True)
    ap.add_argument("--rand", type=int, default=100)
    args = ap.parse_args()
    os.makedirs(TMP, exist_ok=True)
    fails, total, instrs = [], 0, 0

    for src in sorted(glob.glob(f"{HERE}/t_*.s")):
        name = os.path.basename(src)[:-2]
        ok, _, n = compare(name, src, args.bin)
        total += 1; instrs += n
        print(f"  {'OK ' if ok else 'FALLO'}  {name}  ({n} instrucciones ejecutadas)")
        if not ok: fails.append(name)

    for seed in range(1, args.rand + 1):
        src = f"{TMP}/rand_{seed}.s"
        open(src, "w").write(gen_random.gen(seed))
        ok, _, n = compare(f"rand_{seed}", src, args.bin)
        total += 1; instrs += n
        if not ok:
            fails.append(f"rand_{seed}"); print(f"  FALLO  rand_{seed}  (programa: {src})")

    if fails:
        print(f"DIFFTEST: {len(fails)} FALLOS de {total}: {', '.join(fails[:10])}")
        sys.exit(1)
    print(f"DIFFTEST: TODAS LAS PRUEBAS PASARON ({total} programas, {instrs} instrucciones comparadas, sin diferencias)")

if __name__ == "__main__":
    main()
