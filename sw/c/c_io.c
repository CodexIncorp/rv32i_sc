/* Suma de los DIP A y B en los LEDs (como io_test.s, pero en C). */
#include "hw.h"
int main(void)
{
    for (;;) LEDS = SW_A + SW_B;
}
