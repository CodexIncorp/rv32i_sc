# Prueba del cargador: muestra en los LEDs la palabra 0 de la RAM (cargada por UART).
        lw   x1, 0(x0)
        sw   x1, -8(x0)
done:   jal  x0, done
