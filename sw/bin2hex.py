#!/usr/bin/env python3
"""Convierte un .bin (little-endian) a .hex: una palabra de 32 bits por linea.
Uso: python3 sw/bin2hex.py programa.bin > programa.hex"""
import sys
data = open(sys.argv[1], "rb").read()
data += b"\x00" * (-len(data) % 4)
for i in range(0, len(data), 4):
    print(f"{int.from_bytes(data[i:i+4], 'little'):08X}")
