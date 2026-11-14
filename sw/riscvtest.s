# riscvtest.s  (Harris & Harris, fig. 7.64)
# Prueba: add, sub, and, or, slt, addi, lw, sw, beq, jal
# Si todo funciona, escribe 25 en la direccion 100.
main:   addi x2, x0, 5          # x2 = 5                 0x00
        addi x3, x0, 12         # x3 = 12                0x04
        addi x7, x3, -9         # x7 = 3                 0x08
        or   x4, x7, x2         # x4 = 7                 0x0C
        and  x5, x3, x4         # x5 = 4                 0x10
        add  x5, x5, x4         # x5 = 11                0x14
        beq  x5, x7, end        # no se toma             0x18
        slt  x4, x3, x4         # x4 = 0                 0x1C
        beq  x4, x0, around     # se toma                0x20
        addi x5, x0, 0          # no se ejecuta          0x24
around: slt  x4, x7, x2         # x4 = 1                 0x28
        add  x7, x4, x5         # x7 = 12                0x2C
        sub  x7, x7, x2         # x7 = 7                 0x30
        sw   x7, 84(x3)         # [96] = 7               0x34
        lw   x2, 96(x0)         # x2 = 7                 0x38
        add  x9, x2, x5         # x9 = 18                0x3C
        jal  x3, end            # x3 = 0x44              0x40
        addi x2, x0, 1          # no se ejecuta          0x44
end:    add  x2, x2, x9         # x2 = 25                0x48
        sw   x2, 0x20(x3)       # [100] = 25             0x4C
done:   beq  x2, x2, done       # bucle infinito         0x50
