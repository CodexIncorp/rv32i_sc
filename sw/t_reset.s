# La primera instruccion NO debe ejecutarse durante el reset: x1 debe quedar en 1, x2 en 5.
        addi x1, x1, 1
        sw   x1, 0(x0)
        addi x2, x2, 5
        sw   x2, 4(x0)
done:   jal  x0, done
