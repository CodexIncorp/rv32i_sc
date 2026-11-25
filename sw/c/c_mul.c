/* Programa 2: x = DIP A, y = DIP B; mul = x * y (libgcc, por software).
 * LED 0 encendido si mul != 10, apagado si mul == 10.
 * Se repite en bucle para que al mover los DIP el LED responda sin reiniciar.
 * Pruebas: A=2,B=5 -> apagado;  A=1,B=10 -> apagado;  A=3,B=3 -> encendido. */
#include "hw.h"

int x, y;
int mul, res;

int main(void)
{
    for (;;) {
        x = SW_A & 0xFF;
        y = SW_B & 0xFF;
        mul = x * y;
        if (mul != 10) {
            res = 1;        /* enciende LED */
        } else {
            res = 0;        /* LED apagado */
        }
        LEDS = res;
    }
}
