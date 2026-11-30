#include "ili9486.h"
#include "pacman_hw.h"

/* Configuracion de orientacion horizontal (480x320) y orden de color en MADCTL (0x36):
 * Bit 7 (MY)  = 0 o 1 (espejo vertical)
 * Bit 6 (MX)  = 0 o 1 (espejo horizontal)
 * Bit 5 (MV)  = 1     (intercambia filas/columnas -> modo horizontal 480x320)
 * Bit 3 (BGR) = 1     (orden BGR habitual en paneles ILI9486; cambiar a 0 si R y B salen invertidos)
 * Valores tipicos en horizontal: 0x28, 0xE8, 0x68 o 0xA8.
 */
#define ILI9486_MADCTL_VAL 0x28u
#define LCD_INVERT_COLORS  0

static uint32_t lcd_ctrl_shadow = LCD_CS_N | LCD_RST_N;

static inline void lcd_wait(void) {
    while (REG_LCD_CTRL & LCD_BUSY) {}
}

static inline void lcd_write16(uint16_t w) {
    lcd_wait();
    REG_LCD_DATA = w;
}

static void lcd_cmd(uint8_t cmd) {
    lcd_wait();
    lcd_ctrl_shadow &= ~(LCD_CS_N | LCD_RS);
    REG_LCD_CTRL = lcd_ctrl_shadow;
    REG_LCD_DATA = (uint16_t)cmd;
}

static void lcd_data8(uint8_t data) {
    lcd_wait();
    lcd_ctrl_shadow = (lcd_ctrl_shadow & ~LCD_CS_N) | LCD_RS;
    REG_LCD_CTRL = lcd_ctrl_shadow;
    REG_LCD_DATA = (uint16_t)data;
}

static void lcd_end(void) {
    lcd_wait();
    lcd_ctrl_shadow |= LCD_CS_N;
    REG_LCD_CTRL = lcd_ctrl_shadow;
}

static void lcd_set_window(uint16_t x0, uint16_t y0, uint16_t x1, uint16_t y1) {
    lcd_cmd(0x2Au); /* CASET (columnas: 0..479 en horizontal) */
    lcd_data8((uint8_t)(x0 >> 8));
    lcd_data8((uint8_t)(x0 & 0xFFu));
    lcd_data8((uint8_t)(x1 >> 8));
    lcd_data8((uint8_t)(x1 & 0xFFu));

    lcd_cmd(0x2Bu); /* PASET (paginas/filas: 0..319 en horizontal) */
    lcd_data8((uint8_t)(y0 >> 8));
    lcd_data8((uint8_t)(y0 & 0xFFu));
    lcd_data8((uint8_t)(y1 >> 8));
    lcd_data8((uint8_t)(y1 & 0xFFu));

    lcd_cmd(0x2Cu); /* RAMWR */
    lcd_wait();
    lcd_ctrl_shadow = (lcd_ctrl_shadow & ~LCD_CS_N) | LCD_RS;
    REG_LCD_CTRL = lcd_ctrl_shadow;
}

void lcd_init(void) {
    /* 1. Reset por hardware */
    lcd_ctrl_shadow = LCD_CS_N;
    REG_LCD_CTRL = lcd_ctrl_shadow;
    delay_ms(20);

    lcd_ctrl_shadow = LCD_CS_N | LCD_RST_N;
    REG_LCD_CTRL = lcd_ctrl_shadow;
    delay_ms(120);

    /* 2. Reset por software y despertar */
    lcd_cmd(0x01u); /* SWRESET */
    lcd_end();
    delay_ms(120);

    lcd_cmd(0x11u); /* SLPOUT */
    lcd_end();
    delay_ms(120);

    /* 3. Formato de pixel: 16-bit RGB565 (0x55 para interfaz paralela 16-bit ILI9486) */
    lcd_cmd(0x3Au); /* COLMOD */
    lcd_data8(0x55u);
    lcd_end();

    /* 4. Orientacion horizontal 480x320 */
    lcd_cmd(0x36u); /* MADCTL */
    lcd_data8(ILI9486_MADCTL_VAL);
    lcd_end();

#if LCD_INVERT_COLORS
    lcd_cmd(0x21u); /* INVON */
#else
    lcd_cmd(0x20u); /* INVOFF */
#endif
    lcd_end();
    delay_ms(10);

    lcd_cmd(0x13u); /* NORON */
    lcd_end();
    delay_ms(10);

    lcd_cmd(0x29u); /* DISPON */
    lcd_end();
    delay_ms(20);

    lcd_fill_screen(COL_BLACK);
}

void lcd_fill_rect(uint16_t x0, uint16_t y0, uint16_t w, uint16_t h, uint16_t color) {
    if (w == 0u || h == 0u) return;
    if (x0 >= LCD_W || y0 >= LCD_H) return;
    uint16_t x1 = x0 + w - 1u;
    uint16_t y1 = y0 + h - 1u;
    if (x1 >= LCD_W) x1 = LCD_W - 1u;
    if (y1 >= LCD_H) y1 = LCD_H - 1u;

    lcd_set_window(x0, y0, x1, y1);
    uint32_t total = (uint32_t)(x1 - x0 + 1u) * (uint32_t)(y1 - y0 + 1u);
    for (uint32_t i = 0; i < total; i++) {
        lcd_write16(color);
    }
    lcd_end();
}

void lcd_fill_screen(uint16_t color) {
    lcd_fill_rect(0, 0, LCD_W, LCD_H, color);
}

void lcd_draw_tile_2bpp(uint8_t tx, uint8_t ty, const uint8_t tile[16], const uint16_t pal[4]) {
    uint16_t x0 = GAME_X_OFF + ((uint16_t)tx << 3);
    uint16_t y0 = GAME_Y_OFF + ((uint16_t)ty << 3);
    lcd_set_window(x0, y0, x0 + 7u, y0 + 7u);

    /* Cada fila de 8 pixeles ocupa 2 bytes (MSB a LSB); en bus paralelo de 16 bits
     * cada pixel sale en un unico pulso WR. */
    for (uint8_t row = 0; row < 8u; row++) {
        uint8_t b0 = tile[(row << 1) + 0u];
        uint8_t b1 = tile[(row << 1) + 1u];
        lcd_write16(pal[(b0 >> 6) & 3u]);
        lcd_write16(pal[(b0 >> 4) & 3u]);
        lcd_write16(pal[(b0 >> 2) & 3u]);
        lcd_write16(pal[b0 & 3u]);
        lcd_write16(pal[(b1 >> 6) & 3u]);
        lcd_write16(pal[(b1 >> 4) & 3u]);
        lcd_write16(pal[(b1 >> 2) & 3u]);
        lcd_write16(pal[b1 & 3u]);
    }
    lcd_end();
}

void lcd_draw_glyph_1bpp(uint8_t tx, uint8_t ty, const uint8_t glyph[8], uint16_t fg, uint16_t bg) {
    uint16_t x0 = GAME_X_OFF + ((uint16_t)tx << 3);
    uint16_t y0 = GAME_Y_OFF + ((uint16_t)ty << 3);
    lcd_set_window(x0, y0, x0 + 7u, y0 + 7u);

    for (uint8_t row = 0; row < 8u; row++) {
        uint8_t bits = glyph[row];
        for (uint8_t col = 0; col < 8u; col++) {
            lcd_write16((bits & (0x80u >> col)) ? fg : bg);
        }
    }
    lcd_end();
}
