# Prueba del cargador: muestra 0x55 en los LEDs.
        addi x1, x0, 0x55
        sw   x1, -8(x0)
done:   jal  x0, done
