# io_echo.s - Prueba de cableado de los DIP: LEDs[7:0] = A xor B.
#   B = 0  -> los LEDs reflejan A bit a bit        A = 0  -> reflejan B
#   A = B  -> todos apagados                       el noveno LED siempre apagado
loop:   lw   x1, -16(x0)        # SW_A
        lw   x2, -12(x0)        # SW_B
        xor  x3, x1, x2
        sw   x3, -8(x0)
        jal  x0, loop
