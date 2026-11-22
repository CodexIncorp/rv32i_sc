# hw_counter.s - Contador binario en los 9 LEDs, un paso cada ~0.5 s con CLK_DIV_LOG2 = 2 (CPU a 6.75 MHz).
# Sirve para medir la frecuencia real de la CPU con un cronometro y para probar el boton de reset.
# Tiempo por paso = (2*DELAY + 6) ciclos / f_cpu.  Si cambias CLK_DIV_LOG2, ajusta DELAY.
        .ifndef DELAY
        .equ DELAY, 1687500
        .endif
        li   x1, 0
loop:   sw   x1, -8(x0)
        li   x2, DELAY
dl:     addi x2, x2, -1
        bne  x2, x0, dl
        addi x1, x1, 1
        jal  x0, loop
