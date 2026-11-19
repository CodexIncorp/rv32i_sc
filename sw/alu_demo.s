# alu_demo.s - La ALU de 8 bits, ejecutada por el procesador.
# Entradas:  SW_A (-16), SW_B (-12), SW_OP (-4).   Salida: LEDS (-8), 9 bits.
# OP:  0 add  1 sub  2 and  3 or  4 xor  5 sll  6 srl  7 sra  8 slt  9 sltu   (>9 -> 0)
# Los operandos de 8 bits entran sin signo; sra y slt los usan con signo (extendidos a 32 bits).
# En los LEDs se ve el resultado en 9 bits: en add el bit 8 es el acarreo; en sub, el borrow.
loop:   lw   x1, -16(x0)        # x1 = A
        lw   x2, -12(x0)        # x2 = B
        lw   x3, -4(x0)         # x3 = OP
        slli x6, x1, 24         # x6 = A con signo (8 -> 32 bits)
        srai x6, x6, 24
        slli x7, x2, 24         # x7 = B con signo
        srai x7, x7, 24
        addi x5, x0, 0          # resultado por defecto = 0 (OP no valido)
        beq  x3, x0, op_add
        addi x4, x0, 1
        beq  x3, x4, op_sub
        addi x4, x0, 2
        beq  x3, x4, op_and
        addi x4, x0, 3
        beq  x3, x4, op_or
        addi x4, x0, 4
        beq  x3, x4, op_xor
        addi x4, x0, 5
        beq  x3, x4, op_sll
        addi x4, x0, 6
        beq  x3, x4, op_srl
        addi x4, x0, 7
        beq  x3, x4, op_sra
        addi x4, x0, 8
        beq  x3, x4, op_slt
        addi x4, x0, 9
        beq  x3, x4, op_sltu
        jal  x0, show
op_add: add  x5, x1, x2
        jal  x0, show
op_sub: sub  x5, x1, x2
        jal  x0, show
op_and: and  x5, x1, x2
        jal  x0, show
op_or:  or   x5, x1, x2
        jal  x0, show
op_xor: xor  x5, x1, x2
        jal  x0, show
op_sll: sll  x5, x1, x2
        jal  x0, show
op_srl: srl  x5, x1, x2
        jal  x0, show
op_sra: sra  x5, x6, x2
        jal  x0, show
op_slt: slt  x5, x6, x7
        jal  x0, show
op_sltu: sltu x5, x1, x2
show:   sw   x5, -8(x0)
        jal  x0, loop
