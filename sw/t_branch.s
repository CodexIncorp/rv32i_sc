# Las 6 ramas (tomada / no tomada) con valores con y sin signo, y saltos HACIA ATRAS.
# x10 (y x11 la ultima): se activa un bit por cada rama que NO se toma.
        li   x1, -1
        li   x2, 1
        li   x3, 0x80000000
        li   x4, 0x7FFFFFFF
        li   x10, 0
        blt  x1, x2, 1f
        ori  x10, x10, 0x001
1:      bge  x1, x2, 2f
        ori  x10, x10, 0x002
2:      bltu x1, x2, 3f
        ori  x10, x10, 0x004
3:      bgeu x1, x2, 4f
        ori  x10, x10, 0x008
4:      beq  x2, x2, 5f
        ori  x10, x10, 0x010
5:      bne  x2, x2, 6f
        ori  x10, x10, 0x020
6:      blt  x3, x4, 7f
        ori  x10, x10, 0x040
7:      bge  x3, x4, 8f
        ori  x10, x10, 0x080
8:      bltu x3, x4, 9f
        ori  x10, x10, 0x100
9:      bgeu x3, x4, 10f
        ori  x10, x10, 0x200
10:     bge  x2, x2, 11f
        ori  x10, x10, 0x400
11:     bgeu x2, x2, 12f
        ori  x11, x11, 0x001
12:
# --- bucles hacia atras ---
        li   x5, 10
        li   x6, 0
loop1:  add  x6, x6, x5
        addi x5, x5, -1
        bne  x5, x0, loop1
        li   x7, 0
        li   x8, 5
loop2:  addi x7, x7, 3
        addi x8, x8, -1
        blt  x0, x8, loop2
        li   x20, 3
loop3:  addi x20, x20, -1
        bge  x20, x0, loop3
        li   x21, 3
loop4:  addi x21, x21, -1
        bgeu x21, x0, loop4_end
        jal  x0, loop4
loop4_end:
        jal  x0, start2
body:   addi x9, x9, 7
        jal  x0, after
start2: jal  x0, body
after:  sw   x6, 0(x0)
        sw   x7, 4(x0)
        sw   x10, 8(x0)
        sw   x11, 12(x0)
done:   jal  x0, done
