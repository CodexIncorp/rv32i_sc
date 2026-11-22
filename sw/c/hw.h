#ifndef HW_H
#define HW_H
#include <stdint.h>

/* Perifericos mapeados en memoria (ver rtl/riscv_soc.sv) */
#define SW_A   (*(volatile uint32_t *)0xFFFFFFF0u)   /* DIP A, bits 7..0 (solo lectura) */
#define SW_B   (*(volatile uint32_t *)0xFFFFFFF4u)   /* DIP B, bits 7..0 (solo lectura) */
#define LEDS   (*(volatile uint32_t *)0xFFFFFFF8u)   /* LEDs, bits 8..0 */
#define SW_OP  (*(volatile uint32_t *)0xFFFFFFFCu)   /* DIP de operacion, bits 3..0 */


/* Detiene el programa con un salto a si mismo (las pruebas lo detectan como fin, incluso con -O0) */
#define HALT() __asm__ volatile ("1: j 1b")

#endif
