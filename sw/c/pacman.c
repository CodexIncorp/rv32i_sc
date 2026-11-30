#include <stdint.h>
#include <stdbool.h>
#include "pacman_hw.h"
#include "ili9486.h"

/* ============================================================================
 * 1. GRAFICOS DE 8x8 (2bpp: 16 bytes/tile) Y FUENTE HUD (1bpp: 8 bytes/glifos)
 * ============================================================================ */
static const uint16_t PAL_MAZE[4]   __attribute__((aligned(4))) = { COL_BLACK, COL_WALL_BLUE, COL_PEACH, COL_WHITE };
static const uint16_t PAL_PACMAN[4] __attribute__((aligned(4))) = { COL_BLACK, COL_YELLOW, COL_WHITE, COL_RED };
static const uint16_t PAL_BLINKY[4] __attribute__((aligned(4))) = { COL_BLACK, COL_RED, COL_WHITE, COL_NAVY };
static const uint16_t PAL_PINKY[4]  __attribute__((aligned(4))) = { COL_BLACK, COL_PINK, COL_WHITE, COL_NAVY };
static const uint16_t PAL_INKY[4]   __attribute__((aligned(4))) = { COL_BLACK, COL_CYAN, COL_WHITE, COL_NAVY };
static const uint16_t PAL_CLYDE[4]  __attribute__((aligned(4))) = { COL_BLACK, COL_ORANGE, COL_WHITE, COL_NAVY };
static const uint16_t PAL_FRIGHT[4] __attribute__((aligned(4))) = { COL_BLACK, COL_BLUE, COL_WHITE, COL_PEACH };
static const uint16_t PAL_FLASH[4]  __attribute__((aligned(4))) = { COL_BLACK, COL_WHITE, COL_RED, COL_NAVY };
static const uint16_t PAL_EYES[4]   __attribute__((aligned(4))) = { COL_BLACK, COL_BLACK, COL_WHITE, COL_NAVY };

enum {
    T_EMPTY = 0,
    T_WALL  = 1,
    T_DOT   = 2,
    T_ENERG = 3,
    T_GATE  = 4
};

static const uint8_t TILE_GFX[5][16] __attribute__((aligned(4))) = {
    { 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 },
    {
        0x55, 0x55,
        0x40, 0x01,
        0x45, 0x51,
        0x44, 0x11,
        0x44, 0x11,
        0x45, 0x51,
        0x40, 0x01,
        0x55, 0x55
    },
    {
        0x00, 0x00,
        0x00, 0x00,
        0x00, 0x00,
        0x02, 0x80,
        0x02, 0x80,
        0x00, 0x00,
        0x00, 0x00,
        0x00, 0x00
    },
    {
        0x00, 0x00,
        0x0A, 0xA0,
        0x2A, 0xA8,
        0x2A, 0xA8,
        0x2A, 0xA8,
        0x2A, 0xA8,
        0x0A, 0xA0,
        0x00, 0x00
    },
    {
        0x00, 0x00,
        0x00, 0x00,
        0x00, 0x00,
        0xAA, 0xAA,
        0xAA, 0xAA,
        0x00, 0x00,
        0x00, 0x00,
        0x00, 0x00
    }
};

static const uint8_t PAC_GFX[5][16] __attribute__((aligned(4))) = {
    {
        0x05, 0x50,
        0x15, 0x54,
        0x55, 0x55,
        0x55, 0x55,
        0x55, 0x55,
        0x55, 0x55,
        0x15, 0x54,
        0x05, 0x50
    },
    {
        0x05, 0x50,
        0x15, 0x54,
        0x55, 0x50,
        0x55, 0x00,
        0x55, 0x00,
        0x55, 0x50,
        0x15, 0x54,
        0x05, 0x50
    },
    {
        0x05, 0x50,
        0x15, 0x54,
        0x05, 0x55,
        0x00, 0x55,
        0x00, 0x55,
        0x05, 0x55,
        0x15, 0x54,
        0x05, 0x50
    },
    {
        0x04, 0x10,
        0x14, 0x14,
        0x54, 0x15,
        0x55, 0x55,
        0x55, 0x55,
        0x55, 0x55,
        0x15, 0x54,
        0x05, 0x50
    },
    {
        0x05, 0x50,
        0x15, 0x54,
        0x55, 0x55,
        0x55, 0x55,
        0x55, 0x55,
        0x54, 0x15,
        0x14, 0x14,
        0x04, 0x10
    }
};

static const uint8_t GHOST_GFX[2][16] __attribute__((aligned(4))) = {
    {
        0x05, 0x50,
        0x15, 0x54,
        0x5B, 0x6D,
        0x5B, 0x6D,
        0x55, 0x55,
        0x55, 0x55,
        0x55, 0x55,
        0x44, 0x11
    },
    {
        0x05, 0x50,
        0x15, 0x54,
        0x5B, 0x6D,
        0x5B, 0x6D,
        0x55, 0x55,
        0x55, 0x55,
        0x55, 0x55,
        0x11, 0x44
    }
};

enum {
    G_0, G_1, G_2, G_3, G_4, G_5, G_6, G_7, G_8, G_9,
    G_A, G_D, G_E, G_G, G_H, G_I, G_L, G_M, G_N, G_O, G_P, G_R, G_S, G_U, G_V, G_W, G_Y,
    G_EXCL, G_SPACE
};

static const uint8_t FONT_8X8[][8] __attribute__((aligned(4))) = {
    {0x3C, 0x66, 0x6E, 0x76, 0x66, 0x66, 0x3C, 0x00}, /* 0 */
    {0x18, 0x38, 0x18, 0x18, 0x18, 0x18, 0x7E, 0x00}, /* 1 */
    {0x3C, 0x66, 0x06, 0x1C, 0x30, 0x66, 0x7E, 0x00}, /* 2 */
    {0x3C, 0x66, 0x06, 0x1C, 0x06, 0x66, 0x3C, 0x00}, /* 3 */
    {0x0E, 0x1E, 0x36, 0x66, 0x7F, 0x06, 0x06, 0x00}, /* 4 */
    {0x7E, 0x60, 0x7C, 0x06, 0x06, 0x66, 0x3C, 0x00}, /* 5 */
    {0x1C, 0x30, 0x60, 0x7C, 0x66, 0x66, 0x3C, 0x00}, /* 6 */
    {0x7E, 0x66, 0x0C, 0x18, 0x18, 0x18, 0x18, 0x00}, /* 7 */
    {0x3C, 0x66, 0x66, 0x3C, 0x66, 0x66, 0x3C, 0x00}, /* 8 */
    {0x3C, 0x66, 0x66, 0x3E, 0x06, 0x0C, 0x38, 0x00}, /* 9 */
    {0x18, 0x3C, 0x66, 0x66, 0x7E, 0x66, 0x66, 0x00}, /* A */
    {0x78, 0x6C, 0x66, 0x66, 0x66, 0x6C, 0x78, 0x00}, /* D */
    {0x7E, 0x60, 0x60, 0x78, 0x60, 0x60, 0x7E, 0x00}, /* E */
    {0x3C, 0x66, 0x60, 0x6E, 0x66, 0x66, 0x3E, 0x00}, /* G */
    {0x66, 0x66, 0x66, 0x7E, 0x66, 0x66, 0x66, 0x00}, /* H */
    {0x3C, 0x18, 0x18, 0x18, 0x18, 0x18, 0x3C, 0x00}, /* I */
    {0x60, 0x60, 0x60, 0x60, 0x60, 0x60, 0x7E, 0x00}, /* L */
    {0x63, 0x77, 0x7F, 0x6B, 0x63, 0x63, 0x63, 0x00}, /* M */
    {0x66, 0x76, 0x7E, 0x7E, 0x6E, 0x66, 0x66, 0x00}, /* N */
    {0x3C, 0x66, 0x66, 0x66, 0x66, 0x66, 0x3C, 0x00}, /* O */
    {0x7C, 0x66, 0x66, 0x7C, 0x60, 0x60, 0x60, 0x00}, /* P */
    {0x7C, 0x66, 0x66, 0x7C, 0x6C, 0x66, 0x66, 0x00}, /* R */
    {0x3C, 0x66, 0x60, 0x3C, 0x06, 0x66, 0x3C, 0x00}, /* S */
    {0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x3C, 0x00}, /* U */
    {0x66, 0x66, 0x66, 0x66, 0x66, 0x3C, 0x18, 0x00}, /* V */
    {0x63, 0x63, 0x63, 0x6B, 0x7F, 0x77, 0x63, 0x00}, /* W */
    {0x66, 0x66, 0x3C, 0x18, 0x18, 0x18, 0x18, 0x00}, /* Y */
    {0x18, 0x18, 0x18, 0x18, 0x18, 0x00, 0x18, 0x00}, /* ! */
    {0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00}  /* SPACE */
};

/* ============================================================================
 * 2. MAPA ARCADE DE 28x36 TILES
 * ============================================================================ */
static const char MAZE_TEMPLATE[GAME_ROWS][GAME_COLS + 1] = {
    "                            ",
    "                            ",
    "                            ",
    "WWWWWWWWWWWWWWWWWWWWWWWWWWWW",
    "W............WW............W",
    "W.WWWW.WWWWW.WW.WWWWW.WWWW.W",
    "WoWWWW.WWWWW.WW.WWWWW.WWWWoW",
    "W.WWWW.WWWWW.WW.WWWWW.WWWW.W",
    "W..........................W",
    "W.WWWW.WW.WWWWWWWW.WW.WWWW.W",
    "W.WWWW.WW.WWWWWWWW.WW.WWWW.W",
    "W......WW....WW....WW......W",
    "WWWWWW.WWWWW WW WWWWW.WWWWWW",
    "     W.WWWWW WW WWWWW.W     ",
    "     W.WW          WW.W     ",
    "     W.WW WWW--WWW WW.W     ",
    "WWWWWW.WW W      W WW.WWWWWW",
    "      .   W      W   .      ",
    "WWWWWW.WW W      W WW.WWWWWW",
    "     W.WW WWWWWWWW WW.W     ",
    "     W.WW          WW.W     ",
    "     W.WW WWWWWWWW WW.W     ",
    "WWWWWW.WW WWWWWWWW WW.WWWWWW",
    "W............WW............W",
    "W.WWWW.WWWWW.WW.WWWWW.WWWW.W",
    "W.WWWW.WWWWW.WW.WWWWW.WWWW.W",
    "Wo..WW.......  .......WW..oW",
    "WWW.WW.WW.WWWWWWWW.WW.WW.WWW",
    "WWW.WW.WW.WWWWWWWW.WW.WW.WWW",
    "W......WW....WW....WW......W",
    "W.WWWWWWWWWW.WW.WWWWWWWWWW.W",
    "W.WWWWWWWWWW.WW.WWWWWWWWWW.W",
    "W..........................W",
    "WWWWWWWWWWWWWWWWWWWWWWWWWWWW",
    "                            ",
    "                            "
};

/* ============================================================================
 * 3. ESTADO DEL JUEGO
 * ============================================================================ */
enum {
    DIR_NONE = 0,
    DIR_UP,
    DIR_DOWN,
    DIR_LEFT,
    DIR_RIGHT
};

enum {
    GHOST_SCATTER = 0,
    GHOST_CHASE,
    GHOST_FRIGHTENED,
    GHOST_EATEN
};

typedef struct {
    int8_t tx, ty;
    int8_t prev_tx, prev_ty;
    uint8_t dir;
    uint8_t next_dir;
    uint8_t anim;
} Pacman;

typedef struct {
    int8_t tx, ty;
    int8_t prev_tx, prev_ty;
    int8_t home_tx, home_ty;
    int8_t scatter_tx, scatter_ty;
    uint8_t dir;
    uint8_t mode;
    uint8_t release_timer;
} Ghost;

static uint8_t maze[GAME_ROWS][GAME_COLS];
static uint32_t dirty_rows[GAME_ROWS];
static Pacman pac;
static Ghost ghosts[4];
static uint32_t score;
static uint32_t high_score;
static uint16_t dots_left;
static uint16_t fright_timer;
static uint16_t mode_timer;
static uint8_t ghost_combo;
static uint8_t lives;
static uint8_t level;
static uint8_t tick_count;
static bool scatter_phase;

static const int8_t DX[5]       = { 0,  0,  0, -1,  1 };
static const int8_t DY[5]       = { 0, -1,  1,  0,  0 };
static const uint8_t OPP_DIR[5] = { DIR_NONE, DIR_DOWN, DIR_UP, DIR_RIGHT, DIR_LEFT };

/* ============================================================================
 * 4. UTILIDADES DE TABLERO Y RENDERIZADO DIFERENCIAL
 * ============================================================================ */
static inline void mark_dirty(int8_t tx, int8_t ty) {
    if (tx >= 0 && tx < (int8_t)GAME_COLS && ty >= 0 && ty < (int8_t)GAME_ROWS) {
        dirty_rows[(uint8_t)ty] |= (1u << (uint8_t)tx);
    }
}

static void mark_all_dirty(void) {
    for (uint8_t y = 0; y < GAME_ROWS; y++) {
        dirty_rows[y] = 0x0FFFFFFFu;
    }
}

static void print_glyphs(uint8_t tx, uint8_t ty, const uint8_t *glyphs, uint8_t count, uint16_t fg) {
    for (uint8_t i = 0; i < count; i++) {
        if ((uint8_t)(tx + i) < GAME_COLS) {
            lcd_draw_glyph_1bpp((uint8_t)(tx + i), ty, FONT_8X8[glyphs[i]], fg, COL_BLACK);
        }
    }
}

static void draw_number(uint8_t tx_right, uint8_t ty, uint32_t val, uint8_t digits, uint16_t fg) {
    for (uint8_t i = 0; i < digits; i++) {
        uint8_t d = (uint8_t)(val % 10u);
        val /= 10u;
        lcd_draw_glyph_1bpp((uint8_t)(tx_right - i), ty, FONT_8X8[G_0 + d], fg, COL_BLACK);
    }
}

static void draw_hud(void) {
    static const uint8_t lbl_1up[3]  = { G_1, G_U, G_P };
    static const uint8_t lbl_high[4] = { G_H, G_I, G_G, G_H };

    print_glyphs(2, 0, lbl_1up, 3, COL_WHITE);
    print_glyphs(11, 0, lbl_high, 4, COL_WHITE);
    draw_number(6, 1, score, 6, COL_WHITE);
    draw_number(16, 1, high_score, 6, COL_WHITE);

    for (uint8_t x = 0; x < GAME_COLS; x++) {
        lcd_draw_tile_2bpp(x, 34, TILE_GFX[T_EMPTY], PAL_MAZE);
    }

    uint8_t shown_lives = (lives > 0u) ? (uint8_t)(lives - 1u) : 0u;
    if (shown_lives > 5u) shown_lives = 5u;

    for (uint8_t i = 0; i < shown_lives; i++) {
        lcd_draw_tile_2bpp((uint8_t)(2u + (i << 1)), 34, PAC_GFX[2], PAL_PACMAN);
    }

    lcd_draw_glyph_1bpp(23, 34, FONT_8X8[G_L], COL_CYAN, COL_BLACK);
    draw_number(26, 34, level, 2, COL_WHITE);
}

static void render_dirty_tiles(void) {
    bool blink_off = ((tick_count >> 2) & 1u) != 0u;

    for (uint8_t ty = 3; ty <= 33; ty++) {
        uint32_t mask = dirty_rows[ty];
        if (mask == 0u) continue;
        dirty_rows[ty] = 0u;

        for (uint8_t tx = 0; tx < GAME_COLS; tx++) {
            if ((mask & (1u << tx)) == 0u) continue;

            int8_t ghost_idx = -1;
            for (uint8_t g = 0; g < 4u; g++) {
                if (ghosts[g].tx == (int8_t)tx && ghosts[g].ty == (int8_t)ty) {
                    ghost_idx = (int8_t)g;
                    break;
                }
            }

            if (ghost_idx >= 0) {
                const Ghost *gh = &ghosts[(uint8_t)ghost_idx];
                uint8_t frame = (tick_count >> 1) & 1u;
                const uint16_t *pal = PAL_BLINKY;
                if (ghost_idx == 1) pal = PAL_PINKY;
                else if (ghost_idx == 2) pal = PAL_INKY;
                else if (ghost_idx == 3) pal = PAL_CLYDE;

                if (gh->mode == GHOST_EATEN) {
                    pal = PAL_EYES;
                } else if (gh->mode == GHOST_FRIGHTENED) {
                    pal = (fright_timer < 18u && ((fright_timer >> 1) & 1u)) ? PAL_FLASH : PAL_FRIGHT;
                }

                lcd_draw_tile_2bpp(tx, ty, GHOST_GFX[frame], pal);
                continue;
            }

            if (pac.tx == (int8_t)tx && pac.ty == (int8_t)ty) {
                uint8_t sprite = 0u;
                if ((pac.anim & 1u) != 0u) {
                    if (pac.dir == DIR_RIGHT) sprite = 1u;
                    else if (pac.dir == DIR_LEFT) sprite = 2u;
                    else if (pac.dir == DIR_UP) sprite = 3u;
                    else if (pac.dir == DIR_DOWN) sprite = 4u;
                }
                lcd_draw_tile_2bpp(tx, ty, PAC_GFX[sprite], PAL_PACMAN);
                continue;
            }

            uint8_t cell = maze[ty][tx];
            if (cell == T_ENERG && blink_off) {
                cell = T_EMPTY;
            }
            lcd_draw_tile_2bpp(tx, ty, TILE_GFX[cell], PAL_MAZE);
        }
    }
}

/* ============================================================================
 * 5. LOGICA DE MOVIMIENTO, IA DE FANTASMAS Y COLISIONES
 * ============================================================================ */
static int8_t wrap_tx(int8_t x) {
    if (x < 0) return (int8_t)(GAME_COLS - 1u);
    if (x >= (int8_t)GAME_COLS) return 0;
    return x;
}

static bool can_walk(int8_t tx, int8_t ty, bool allow_gate) {
    if (ty < 3 || ty > 33) return false;
    tx = wrap_tx(tx);
    uint8_t cell = maze[(uint8_t)ty][(uint8_t)tx];
    if (cell == T_WALL) return false;
    if (cell == T_GATE && !allow_gate) return false;
    return true;
}

static void reset_positions(void) {
    pac.tx = 13;
    pac.ty = 26;
    pac.prev_tx = 13;
    pac.prev_ty = 26;
    pac.dir = DIR_LEFT;
    pac.next_dir = DIR_LEFT;
    pac.anim = 1;

    const int8_t init_x[4]  = { 13, 13, 12, 15 };
    const int8_t init_y[4]  = { 14, 17, 17, 17 };
    const int8_t scat_x[4]  = { 25,  2, 27,  0 };
    const int8_t scat_y[4]  = {  3,  3, 33, 33 };
    const uint8_t rel[4]    = {  0,  8, 20, 32 };

    for (uint8_t i = 0; i < 4u; i++) {
        ghosts[i].tx = init_x[i];
        ghosts[i].ty = init_y[i];
        ghosts[i].prev_tx = init_x[i];
        ghosts[i].prev_ty = init_y[i];
        ghosts[i].home_tx = 13;
        ghosts[i].home_ty = 17;
        ghosts[i].scatter_tx = scat_x[i];
        ghosts[i].scatter_ty = scat_y[i];
        ghosts[i].dir = DIR_UP;
        ghosts[i].mode = GHOST_SCATTER;
        ghosts[i].release_timer = rel[i];
    }

    fright_timer = 0;
    mode_timer = 0;
    scatter_phase = true;
}

static void load_level(void) {
    dots_left = 0;
    for (uint8_t y = 0; y < GAME_ROWS; y++) {
        for (uint8_t x = 0; x < GAME_COLS; x++) {
            char c = MAZE_TEMPLATE[y][x];
            uint8_t t = T_EMPTY;
            if (c == 'W') t = T_WALL;
            else if (c == '.') { t = T_DOT; dots_left++; }
            else if (c == 'o') { t = T_ENERG; dots_left++; }
            else if (c == '-') t = T_GATE;
            maze[y][x] = t;
        }
    }
    reset_positions();
}

static void show_banner(const uint8_t *msg, uint8_t len, uint8_t start_tx, uint16_t color, uint32_t wait_ms) {
    print_glyphs(start_tx, 20, msg, len, color);
    if (wait_ms > 0) {
        delay_ms(wait_ms);
        for (uint8_t i = 0; i < len; i++) {
            mark_dirty((int8_t)(start_tx + i), 20);
        }
        render_dirty_tiles();
    }
}

static void step_pacman(void) {
    pac.prev_tx = pac.tx;
    pac.prev_ty = pac.ty;

    if (pac.next_dir != DIR_NONE) {
        int8_t nx = wrap_tx((int8_t)(pac.tx + DX[pac.next_dir]));
        int8_t ny = (int8_t)(pac.ty + DY[pac.next_dir]);
        if (can_walk(nx, ny, false)) {
            pac.dir = pac.next_dir;
        }
    }

    int8_t nx = wrap_tx((int8_t)(pac.tx + DX[pac.dir]));
    int8_t ny = (int8_t)(pac.ty + DY[pac.dir]);
    if (can_walk(nx, ny, false)) {
        mark_dirty(pac.tx, pac.ty);
        pac.tx = nx;
        pac.ty = ny;
        pac.anim++;
        mark_dirty(pac.tx, pac.ty);
    }

    uint8_t cell = maze[(uint8_t)pac.ty][(uint8_t)pac.tx];
    if (cell == T_DOT || cell == T_ENERG) {
        maze[(uint8_t)pac.ty][(uint8_t)pac.tx] = T_EMPTY;
        dots_left--;

        if (cell == T_DOT) {
            score += 10u;
        } else {
            score += 50u;
            uint16_t dur = (level < 5u) ? (uint16_t)(56u - (level << 3)) : 16u;
            fright_timer = dur;
            ghost_combo = 0;

            for (uint8_t i = 0; i < 4u; i++) {
                if (ghosts[i].mode != GHOST_EATEN) {
                    ghosts[i].mode = GHOST_FRIGHTENED;
                    ghosts[i].dir = OPP_DIR[ghosts[i].dir];
                }
            }
        }

        if (score > high_score) high_score = score;
        draw_number(6, 1, score, 6, COL_WHITE);
        draw_number(16, 1, high_score, 6, COL_WHITE);
    }
}

static void get_ghost_target(uint8_t idx, int8_t *out_x, int8_t *out_y) {
    const Ghost *gh = &ghosts[idx];

    if (gh->mode == GHOST_EATEN) {
        *out_x = gh->home_tx;
        *out_y = gh->home_ty;
        return;
    }

    if (gh->mode == GHOST_SCATTER) {
        *out_x = gh->scatter_tx;
        *out_y = gh->scatter_ty;
        return;
    }

    if (idx == 0) {
        *out_x = pac.tx;
        *out_y = pac.ty;
    } else if (idx == 1) {
        *out_x = (int8_t)(pac.tx + (DX[pac.dir] << 2));
        *out_y = (int8_t)(pac.ty + (DY[pac.dir] << 2));
    } else if (idx == 2) {
        int8_t px = (int8_t)(pac.tx + (DX[pac.dir] << 1));
        int8_t py = (int8_t)(pac.ty + (DY[pac.dir] << 1));
        *out_x = (int8_t)(px + (px - ghosts[0].tx));
        *out_y = (int8_t)(py + (py - ghosts[0].ty));
    } else {
        int16_t dx = (int16_t)gh->tx - (int16_t)pac.tx;
        int16_t dy = (int16_t)gh->ty - (int16_t)pac.ty;
        if (dx < 0) dx = -dx;
        if (dy < 0) dy = -dy;
        if ((dx + dy) > 8) {
            *out_x = pac.tx;
            *out_y = pac.ty;
        } else {
            *out_x = gh->scatter_tx;
            *out_y = gh->scatter_ty;
        }
    }
}

static void step_ghosts(void) {
    if (fright_timer > 0) {
        fright_timer--;
        if (fright_timer == 0) {
            for (uint8_t i = 0; i < 4u; i++) {
                if (ghosts[i].mode == GHOST_FRIGHTENED) {
                    ghosts[i].mode = scatter_phase ? GHOST_SCATTER : GHOST_CHASE;
                }
            }
        }
    } else {
        mode_timer++;
        if (mode_timer >= 60u) {
            mode_timer = 0;
            scatter_phase = !scatter_phase;
            for (uint8_t i = 0; i < 4u; i++) {
                if (ghosts[i].mode == GHOST_SCATTER || ghosts[i].mode == GHOST_CHASE) {
                    ghosts[i].mode = scatter_phase ? GHOST_SCATTER : GHOST_CHASE;
                    ghosts[i].dir = OPP_DIR[ghosts[i].dir];
                }
            }
        }
    }

    for (uint8_t i = 0; i < 4u; i++) {
        Ghost *gh = &ghosts[i];
        gh->prev_tx = gh->tx;
        gh->prev_ty = gh->ty;

        if (gh->mode == GHOST_FRIGHTENED && (tick_count & 1u) != 0) {
            mark_dirty(gh->tx, gh->ty);
            continue;
        }

        if (gh->release_timer > 0) {
            gh->release_timer--;
            mark_dirty(gh->tx, gh->ty);
            continue;
        }

        if (gh->mode == GHOST_EATEN && gh->tx == gh->home_tx && gh->ty == gh->home_ty) {
            gh->mode = scatter_phase ? GHOST_SCATTER : GHOST_CHASE;
        }

        int8_t target_x, target_y;
        bool in_house = (gh->ty >= 15 && gh->ty <= 18 && gh->tx >= 11 && gh->tx <= 16);
        bool allow_gate = in_house || (gh->mode == GHOST_EATEN);

        if (in_house && gh->mode != GHOST_EATEN) {
            target_x = 13;
            target_y = 14;
        } else {
            get_ghost_target(i, &target_x, &target_y);
        }

        uint8_t best_dir = DIR_NONE;
        uint32_t best_dist = 0xFFFFFFFFu;
        const uint8_t dir_prio[4] = { DIR_UP, DIR_LEFT, DIR_DOWN, DIR_RIGHT };

        for (uint8_t d_idx = 0; d_idx < 4u; d_idx++) {
            uint8_t d = dir_prio[d_idx];
            if (d == OPP_DIR[gh->dir]) continue;

            int8_t nx = wrap_tx((int8_t)(gh->tx + DX[d]));
            int8_t ny = (int8_t)(gh->ty + DY[d]);
            if (!can_walk(nx, ny, allow_gate)) continue;

            uint32_t dist;
            if (gh->mode == GHOST_FRIGHTENED) {
                dist = (uint32_t)((nx * 17 + ny * 31 + tick_count + i) & 0x3Fu);
            } else {
                int32_t dx = (int32_t)nx - (int32_t)target_x;
                int32_t dy = (int32_t)ny - (int32_t)target_y;
                if (dx < 0) dx = -dx;
                if (dy < 0) dy = -dy;
                dist = (uint32_t)(dx + dy);
            }

            if (dist < best_dist) {
                best_dist = dist;
                best_dir = d;
            }
        }

        if (best_dir == DIR_NONE) {
            best_dir = OPP_DIR[gh->dir];
        }

        int8_t nx = wrap_tx((int8_t)(gh->tx + DX[best_dir]));
        int8_t ny = (int8_t)(gh->ty + DY[best_dir]);
        if (can_walk(nx, ny, allow_gate)) {
            mark_dirty(gh->tx, gh->ty);
            gh->dir = best_dir;
            gh->tx = nx;
            gh->ty = ny;
            mark_dirty(gh->tx, gh->ty);
        }
    }
}

static bool check_collisions(void) {
    for (uint8_t i = 0; i < 4u; i++) {
        Ghost *gh = &ghosts[i];
        bool same_tile = (gh->tx == pac.tx && gh->ty == pac.ty);
        bool crossed = (gh->prev_tx == pac.tx && gh->prev_ty == pac.ty &&
                        gh->tx == pac.prev_tx && gh->ty == pac.prev_ty);

        if (!same_tile && !crossed) continue;

        if (gh->mode == GHOST_FRIGHTENED) {
            gh->mode = GHOST_EATEN;
            uint32_t bonus = 200u << ghost_combo;
            if (ghost_combo < 3u) ghost_combo++;
            score += bonus;
            if (score > high_score) high_score = score;

            draw_number(6, 1, score, 6, COL_WHITE);
            draw_number(16, 1, high_score, 6, COL_WHITE);

            mark_dirty(gh->tx, gh->ty);
            render_dirty_tiles();
            delay_ms(180);
        } else if (gh->mode != GHOST_EATEN) {
            return true;
        }
    }
    return false;
}

static void play_death_sequence(void) {
    const uint8_t frames[4] = { 1, 3, 2, 4 };
    for (uint8_t f = 0; f < 4u; f++) {
        lcd_draw_tile_2bpp((uint8_t)pac.tx, (uint8_t)pac.ty, PAC_GFX[frames[f]], PAL_PACMAN);
        delay_ms(140);
    }
    lcd_draw_tile_2bpp((uint8_t)pac.tx, (uint8_t)pac.ty, TILE_GFX[T_EMPTY], PAL_MAZE);
    delay_ms(300);
}

/* ============================================================================
 * 6. BUCLE PRINCIPAL
 * ============================================================================ */
int main(void) {
    static const uint8_t msg_ready[6]    = { G_R, G_E, G_A, G_D, G_Y, G_EXCL };
    static const uint8_t msg_gameover[9] = { G_G, G_A, G_M, G_E, G_SPACE, G_O, G_V, G_E, G_R };

    REG_LEDS = 0x001u;
    lcd_init();
    high_score = 0;

    while (1) {
        score = 0;
        lives = 3;
        level = 1;
        tick_count = 0;

        load_level();
        mark_all_dirty();
        draw_hud();
        render_dirty_tiles();
        show_banner(msg_ready, 6, 11, COL_YELLOW, 1200);

        while (lives > 0) {
            REG_LEDS = (uint32_t)((1u << lives) - 1u);

            for (uint8_t sub = 0; sub < 8u; sub++) {
                uint8_t btn = read_buttons();
                if (btn & BTN_UP)    pac.next_dir = DIR_UP;
                if (btn & BTN_DOWN)  pac.next_dir = DIR_DOWN;
                if (btn & BTN_LEFT)  pac.next_dir = DIR_LEFT;
                if (btn & BTN_RIGHT) pac.next_dir = DIR_RIGHT;
                delay_ms(12);
            }

            tick_count++;

            if ((tick_count & 3u) == 0) {
                if (maze[6][1] == T_ENERG)   mark_dirty(1, 6);
                if (maze[6][26] == T_ENERG)  mark_dirty(26, 6);
                if (maze[26][1] == T_ENERG)  mark_dirty(1, 26);
                if (maze[26][26] == T_ENERG) mark_dirty(26, 26);
            }

            step_pacman();
            if (check_collisions()) {
                play_death_sequence();
                lives--;
                if (lives == 0u) break;

                for (uint8_t i = 0; i < 4u; i++) {
                    mark_dirty(ghosts[i].tx, ghosts[i].ty);
                }
                reset_positions();
                for (uint8_t i = 0; i < 4u; i++) {
                    mark_dirty(ghosts[i].tx, ghosts[i].ty);
                }
                mark_dirty(pac.tx, pac.ty);
                draw_hud();
                render_dirty_tiles();
                show_banner(msg_ready, 6, 11, COL_YELLOW, 1000);
                continue;
            }

            step_ghosts();
            if (check_collisions()) {
                play_death_sequence();
                lives--;
                if (lives == 0u) break;

                for (uint8_t i = 0; i < 4u; i++) {
                    mark_dirty(ghosts[i].tx, ghosts[i].ty);
                }
                reset_positions();
                for (uint8_t i = 0; i < 4u; i++) {
                    mark_dirty(ghosts[i].tx, ghosts[i].ty);
                }
                mark_dirty(pac.tx, pac.ty);
                draw_hud();
                render_dirty_tiles();
                show_banner(msg_ready, 6, 11, COL_YELLOW, 1000);
                continue;
            }

            render_dirty_tiles();

            if (dots_left == 0u) {
                delay_ms(600);
                level++;
                load_level();
                mark_all_dirty();
                draw_hud();
                render_dirty_tiles();
                show_banner(msg_ready, 6, 11, COL_YELLOW, 1200);
            }
        }

        REG_LEDS = 0x155u;
        draw_hud();
        show_banner(msg_gameover, 9, 9, COL_RED, 0);
        delay_ms(500);
        while ((read_buttons() & (BTN_START | BTN_A)) == 0) {
            delay_ms(20);
        }
    }

    return 0;
}
