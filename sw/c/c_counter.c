/* Contador binario en los LEDs, ~0.5 s por paso con la CPU a 6.75 MHz.
 * Cada vuelta del bucle de espera son unos 4 ciclos: ajusta ESPERA si cambias CLK_DIV_LOG2. */
#include "hw.h"
#define ESPERA 800000u

int main(void)
{
    uint32_t n = 0;
    for (;;) {
        LEDS = n++;
        for (volatile uint32_t i = 0; i < ESPERA; i++) { }
    }
}
