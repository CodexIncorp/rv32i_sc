#ifndef PACMAN_HW_H
#define PACMAN_HW_H

#include <stdint.h>
#include <stdbool.h>

/* Perifericos existentes en riscv_soc.sv */
#define REG_SW_A      (*(volatile uint32_t *) 0xFFFFFFF0u)
#define REG_SW_B      (*(volatile uint32_t *) 0xFFFFFFF4u)
#define REG_LEDS      (*(volatile uint32_t *) 0xFFFFFFF8u)
#define REG_SW_OP     (*(volatile uint32_t *) 0xFFFFFFFCu)

/* Registros MMIO para Pac-Man (bus paralelo 16-bit ILI9486 + 8 botones) */
#define REG_BTN       (*(volatile uint32_t *) 0xFFFFFFE0u)
#define REG_LCD_CTRL  (*(volatile uint32_t *) 0xFFFFFFE4u)
#define REG_LCD_DATA  (*(volatile uint32_t *) 0xFFFFFFE8u)

/* Bits de REG_BTN (activos en 1 tras invertir pull-ups en hardware) */
#define BTN_UP        (1u << 0)
#define BTN_DOWN      (1u << 1)
#define BTN_LEFT      (1u << 2)
#define BTN_RIGHT     (1u << 3)
#define BTN_A         (1u << 4)
#define BTN_B         (1u << 5)
#define BTN_START     (1u << 6)
#define BTN_SELECT    (1u << 7)

/* Bits de REG_LCD_CTRL */
/* Lectura: */
#define LCD_BUSY      (1u << 0) /* 1 mientras el pulso WR esta activo */
/* Escritura: */
#define LCD_CS_N      (1u << 0) /* 0 = LCD seleccionado, 1 = inactivo */
#define LCD_RS        (1u << 1) /* 0 = Comando, 1 = Datos */
#define LCD_RST_N     (1u << 2) /* 0 = Reset LCD, 1 = Operacion normal */

#define HALT() do { while (1) {} } while (0)

/* Retardo aproximado en ms para CPU a 6.75 MHz (~4 ciclos/iteracion) */
static inline void delay_ms(uint32_t ms) {
    while (ms--) {
        for (volatile uint32_t i = 0; i < 1650u; i++) {
            __asm__ volatile ("nop");
        }
    }
}

static inline uint8_t read_buttons(void) {
    return (uint8_t) (REG_BTN & 0xFFu);
}

#endif /* PACMAN_HW_H */
