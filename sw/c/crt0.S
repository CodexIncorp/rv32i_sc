# Arranque: pila, puesta a cero de .bss (la RAM puede tener restos de otro programa), main().
        .section .text.start
        .globl  _start
_start:
        lui   sp, %hi(_stack_top)
        addi  sp, sp, %lo(_stack_top)
        lui   a0, %hi(__bss_start)
        addi  a0, a0, %lo(__bss_start)
        lui   a1, %hi(__bss_end)
        addi  a1, a1, %lo(__bss_end)
1:      bgeu  a0, a1, 2f
        sw    zero, 0(a0)
        addi  a0, a0, 4
        j     1b
2:      call  main
3:      j     3b                       # si main vuelve, bucle infinito
