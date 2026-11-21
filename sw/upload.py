#!/usr/bin/env python3
"""Carga un programa en el procesador por UART, sin resintetizar.
  python3 sw/upload.py COM5 sw/prog.hex [--dmem sw/prog_data.hex] [--baud 115200]
  python3 sw/upload.py --dump flujo.mem --imem sw/prog.hex        (sin puerto serie: escribe los bytes, para simulacion)
Los archivos son .hex (una palabra de 32 bits en hexadecimal por linea) o .bin (little-endian).
Requiere pyserial:  pip install pyserial   (en Windows: py -m pip install pyserial)"""
import sys, argparse

def read_words(path):
    if path.endswith(".bin"):
        d = open(path, "rb").read(); d += b"\0" * (-len(d) % 4)
        return [int.from_bytes(d[i:i+4], "little") for i in range(0, len(d), 4)]
    return [int(l.strip(), 16) for l in open(path) if l.strip()]

def packets(target, words, chunk):
    """Un paquete por cada 'chunk' palabras: A5 destino addr(2) n(2) datos checksum."""
    for start in range(0, len(words), chunk):
        part = words[start:start + chunk]
        data = b"".join(w.to_bytes(4, "little") for w in part)
        yield bytes([0xA5, target, start & 255, start >> 8, len(part) & 255, len(part) >> 8]) + data + bytes([sum(data) & 255])

def build(imem, dmem, chunk=128, run=True):
    pk = []
    if dmem: pk += list(packets(1, dmem, chunk))
    if imem: pk += list(packets(0, imem, chunk))
    return pk, (bytes([0x5A]) if run else b"")

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("port", nargs="?"); ap.add_argument("imem_pos", nargs="?")
    ap.add_argument("--imem"); ap.add_argument("--dmem")
    ap.add_argument("--baud", type=int, default=115200)
    ap.add_argument("--chunk", type=int, default=128, help="palabras por paquete")
    ap.add_argument("--no-run", action="store_true")
    ap.add_argument("--dump", help="escribe el flujo de bytes (hex, uno por linea) en vez de usar el puerto")
    ap.add_argument("--imem-words", type=int, default=1024); ap.add_argument("--dmem-words", type=int, default=1024)
    a = ap.parse_args()
    imem_path = a.imem or a.imem_pos
    imem = read_words(imem_path) if imem_path else []
    dmem = read_words(a.dmem) if a.dmem else []
    if len(imem) > a.imem_words: sys.exit(f"El programa ({len(imem)} palabras) no cabe en la memoria de instrucciones ({a.imem_words}).")
    if len(dmem) > a.dmem_words: sys.exit(f"Los datos ({len(dmem)} palabras) no caben en la RAM ({a.dmem_words}).")
    pk, run = build(imem, dmem, a.chunk, not a.no_run)

    if a.dump:
        with open(a.dump, "w") as f:
            for b in b"".join(pk) + run: f.write(f"{b:02X}\n")
        print(f"{a.dump}: {len(b''.join(pk)) + len(run)} bytes, {len(pk)} paquetes"); return
    if not a.port: sys.exit("Falta el puerto serie (por ejemplo COM5 o /dev/ttyUSB1).")
    import serial
    s = serial.Serial(a.port, a.baud, timeout=2)
    s.reset_input_buffer()
    def send(b, what):
        s.write(b)
        r = s.read(1)
        if r != b"K": sys.exit(f"Error en {what}: respuesta {r!r} (se esperaba 'K'). Revisa el puerto, la velocidad y los pines UART.")
    for i, p in enumerate(pk): send(p, f"paquete {i + 1}/{len(pk)}")
    if run: send(run, "ejecutar")
    print(f"OK: {len(imem)} palabras de programa, {len(dmem)} de datos" + ("" if run else " (CPU detenida: falta enviar 0x5A)"))

if __name__ == "__main__":
    main()
