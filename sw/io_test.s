# io_test.s - Prueba de hardware: suma dos DIP switches de 8 bits y la muestra en 9 LEDs.
# Mapa de I/O (alcanzable con inmediato negativo desde x0, no requiere lui):
#   0xFFFFFFF0 (-16)  SW_A  (lectura)  bits [7:0]
#   0xFFFFFFF4 (-12)  SW_B  (lectura)  bits [7:0]
#   0xFFFFFFF8 (-8)   LEDS  (escritura/lectura) bits [8:0]
loop:   lw   x1, -16(x0)        # x1 = SW_A
        lw   x2, -12(x0)        # x2 = SW_B
        add  x3, x1, x2         # x3 = A + B  (hasta 510: caben en 9 bits)
        sw   x3, -8(x0)         # LEDS = resultado
        jal  x0, loop           # repetir para siempre
