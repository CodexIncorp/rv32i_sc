# lui, auipc, jal, jalr (bit 0 forzado a 0, rd == rs1) y llamada/retorno de funcion.
        lui   x1, 0x12345
        lui   x2, 0xFFFFF
        lui   x3, 0x80000
        auipc x4, 0
        auipc x5, 1
        auipc x6, 0xFFFFF
        auipc x8, 0
        addi  x8, x8, 13
        jalr  x9, 0(x8)
        addi  x10, x10, 1
        auipc x11, 0
        jalr  x11, 12(x11)
        addi  x12, x12, 55
        addi  x12, x12, 1
        jal   x1, func
        addi  x13, x13, 1
        jal   x0, fin
func:   addi  x14, x14, 9
        jalr  x0, 0(x1)
fin:    jal   x15, fin2
        addi  x16, x16, 77
fin2:   sw    x1, 0(x0)
        sw    x15, 4(x0)
done:   jal   x0, done
