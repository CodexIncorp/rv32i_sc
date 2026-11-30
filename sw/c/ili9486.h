#ifndef ILI9486_H
#define ILI9486_H

#include <stdint.h>

/* Orientacion horizontal (480x320) */
#define LCD_W         480u
#define LCD_H         320u

/* Tablero clasico de Pac-Man: 28x36 tiles de 8x8 = 224x288 pixeles */
#define GAME_COLS     28u
#define GAME_ROWS     36u
#define GAME_X_OFF    128u /* (480 - 224) / 2 = centrado horizontal */
#define GAME_Y_OFF    16u  /* (320 - 288) / 2 = centrado vertical */

/* Colores RGB565 */
#define COL_BLACK     0x0000u
#define COL_WHITE     0xFFFFu
#define COL_YELLOW    0xFFE0u
#define COL_BLUE      0x001Fu
#define COL_WALL_BLUE 0x19FFu
#define COL_RED       0xF800u
#define COL_PINK      0xFC18u
#define COL_CYAN      0x07FFu
#define COL_ORANGE    0xFD20u
#define COL_PEACH     0xFE75u
#define COL_NAVY      0x0010u
#define COL_GREEN     0x07E0u

void lcd_init(void);
void lcd_fill_rect(uint16_t x0, uint16_t y0, uint16_t w, uint16_t h, uint16_t color);
void lcd_fill_screen(uint16_t color);
void lcd_draw_tile_2bpp(uint8_t tx, uint8_t ty, const uint8_t tile[16], const uint16_t pal[4]);
void lcd_draw_glyph_1bpp(uint8_t tx, uint8_t ty, const uint8_t glyph[8], uint16_t fg, uint16_t bg);

#endif /* ILI9486_H */
