#ifndef ARCADE_H
#define ARCADE_H

#include <stdint.h>
#include <stdbool.h>
#include "pacman_hw.h"
#include "ili9486.h"

#ifndef REG_BUZZER
#define REG_BUZZER (*(volatile uint32_t *)0xFFFFFFECu)
#endif

/* Reloj real del SoC (27 MHz / 4 = 6.75 MHz con CLK_DIV_LOG2 = 2) */
#ifndef SYS_CLK_HZ
#define SYS_CLK_HZ 6750000u
#endif

#ifndef GAME_W
#define GAME_W ((uint16_t)(GAME_COLS * 8u))
#endif

#ifndef GAME_H
#define GAME_H ((uint16_t)(GAME_ROWS * 8u))
#endif

#ifndef COL_MAGENTA
#define COL_MAGENTA COL_PINK
#endif

/* Codigos de glifos en FONT_8X8 */
enum {
    G_0, G_1, G_2, G_3, G_4, G_5, G_6, G_7, G_8, G_9,
    G_A, G_B, G_C, G_D, G_E, G_F, G_G, G_H, G_I, G_J,
    G_K, G_L, G_M, G_N, G_O, G_P, G_Q, G_R, G_S, G_T,
    G_U, G_V, G_W, G_X, G_Y, G_Z,
    G_EXCL, G_COLON, G_DASH, G_GT, G_DOT, G_SLASH, G_SPACE
};

extern const uint8_t FONT_8X8[][8];

void arcade_clear_board(void);
void arcade_print(uint8_t tx, uint8_t ty, const uint8_t *glyphs, uint8_t count, uint16_t fg);
void arcade_print_str(uint8_t tx, uint8_t ty, const char *str, uint16_t fg);
void arcade_draw_number(uint8_t tx_right, uint8_t ty, uint32_t val, uint8_t digits, uint16_t fg);
uint32_t arcade_rand(void);
void arcade_tone(uint32_t freq_hz, uint32_t duration_ms);

/* Puntos de entrada de los 3 juegos (retornan al menu si el usuario sale con B) */
void play_pacman(void);
void play_tetris(void);
void play_invaders(void);

#endif
