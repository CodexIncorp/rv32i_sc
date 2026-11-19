# Desplazamientos (incluidos cantidades >= 32 en registro), comparaciones y logicas con valores extremos.
        li   x1, 0x80000001
        li   x2, 33
        li   x3, 31
        sll  x4, x1, x2
        srl  x5, x1, x2
        sra  x6, x1, x2
        sll  x7, x1, x3
        srl  x8, x1, x3
        sra  x9, x1, x3
        slli x10, x1, 31
        srli x11, x1, 31
        srai x12, x1, 31
        srai x13, x1, 1
        srli x14, x1, 1
        slli x15, x1, 1
        li   x16, -1
        li   x17, 1
        slt  x18, x16, x17
        sltu x19, x16, x17
        slti x20, x16, 0
        sltiu x21, x16, 0
        sltiu x22, x17, -1
        slti x23, x17, -1
        sub  x24, x17, x16
        sub  x25, x16, x17
        addi x26, x16, -2048
        xori x27, x1, -1
        andi x28, x1, 0x7ff
        ori  x29, x1, -256
        add  x0, x1, x1
        addi x30, x0, 0
done:   jal  x0, done
