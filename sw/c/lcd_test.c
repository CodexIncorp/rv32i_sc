#include <stdint.h>
#include "pacman_hw.h"
#include "ili9486.h"

/* Prueba de etapa 1 (verificacion de hardware):
 * 1. Inicializa ILI9486 en horizontal (480x320).
 * 2. Dibuja un marco azul del area de juego (224x288 centrado en X=128, Y=16).
 * 3. Dibuja 3 bloques de color (Rojo, Verde, Azul) arriba a la izquierda para
 *    confirmar orientacion (0,0) y orden RGB565.
 * 4. Mueve un cuadrado amarillo de 16x16 con los botones Up/Down/Left/Right
 *    y cambia de color con A/B/Start/Select para verificar los 8 botones.
 */
int main(void) {
    REG_LEDS = 0x1u; /* LED de estado: iniciando */
    lcd_init();
    REG_LEDS = 0x3u; /* LED de estado: LCD inicializado */

    /* Marco azul delimitando la zona exacta del futuro tablero de Pac-Man (224x288) */
    lcd_fill_rect(GAME_X_OFF - 2u, GAME_Y_OFF - 2u, 228u, 292u, COL_WALL_BLUE);
    lcd_fill_rect(GAME_X_OFF, GAME_Y_OFF, 224u, 288u, COL_BLACK);

    /* Marcas de esquina superior izquierda (0,0) para verificar orientacion y colores */
    lcd_fill_rect(8u, 8u,  24u, 24u, COL_RED);
    lcd_fill_rect(36u, 8u, 24u, 24u, COL_GREEN);
    lcd_fill_rect(64u, 8u, 24u, 24u, COL_BLUE);

    uint16_t px = GAME_X_OFF + 104u;
    uint16_t py = GAME_Y_OFF + 136u;
    uint16_t cur_col = COL_YELLOW;

    lcd_fill_rect(px, py, 16u, 16u, cur_col);

    while (1) {
        uint8_t btn = read_buttons();
        /* Refleja los botones presionados en los LEDs de depuracion */
        REG_LEDS = (uint32_t)btn;

        if (btn != 0u) {
            /* Borrar posicion anterior */
            lcd_fill_rect(px, py, 16u, 16u, COL_BLACK);

            if ((btn & BTN_UP)    && py > GAME_Y_OFF + 4u)           py -= 4u;
            if ((btn & BTN_DOWN)  && py < GAME_Y_OFF + 288u - 20u)   py += 4u;
            if ((btn & BTN_LEFT)  && px > GAME_X_OFF + 4u)           px -= 4u;
            if ((btn & BTN_RIGHT) && px < GAME_X_OFF + 224u - 20u)   px += 4u;

            if (btn & BTN_A)      cur_col = COL_YELLOW;
            if (btn & BTN_B)      cur_col = COL_CYAN;
            if (btn & BTN_START)  cur_col = COL_PINK;
            if (btn & BTN_SELECT) cur_col = COL_ORANGE;

            lcd_fill_rect(px, py, 16u, 16u, cur_col);
            delay_ms(40);
        } else {
            delay_ms(10);
        }
    }

    return 0;
}
