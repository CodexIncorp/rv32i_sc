/* Programa 1: suma de dos globales inicializadas, resultado en los LEDs.
 * x e y estan en .data: hay que subir tambien el .dmem.hex (--dmem).
 * Esperado: LEDs = 11 = 0b000001011 (bits 0, 1 y 3 encendidos). */
#include "hw.h"

int x = 5;
int y = 6;
int suma;

int main(void)
{
    suma = x + y;
    LEDS = suma;
    for (;;) { }
}
