#include "arcade.h"

/* ============================================================================
 * TETRIS (Tablero 10x20 en tiles de 8x8, rotacion A/B, Hard/Soft Drop, Pausa)
 * ============================================================================ */
#define TET_W 10
#define TET_H 20
#define BOARD_X 4
#define BOARD_Y 8

static const uint16_t PIECE_COLORS[8] = {
    COL_BLACK,
    COL_CYAN,     /* I */
    COL_YELLOW,   /* O */
    COL_MAGENTA,  /* T */
    COL_GREEN,    /* S */
    COL_RED,      /* Z */
    COL_BLUE,     /* J */
    COL_ORANGE    /* L */
};

/* 7 piezas x 4 rotaciones x 4 bloques (dx, dy) */
static const int8_t TET_SHAPES[7][4][4][2] = {
    /* I */
    {
        {{0,1},{1,1},{2,1},{3,1}},
        {{2,0},{2,1},{2,2},{2,3}},
        {{0,2},{1,2},{2,2},{3,2}},
        {{1,0},{1,1},{1,2},{1,3}}
    },
    /* O */
    {
        {{1,0},{2,0},{1,1},{2,1}},
        {{1,0},{2,0},{1,1},{2,1}},
        {{1,0},{2,0},{1,1},{2,1}},
        {{1,0},{2,0},{1,1},{2,1}}
    },
    /* T */
    {
        {{1,0},{0,1},{1,1},{2,1}},
        {{1,0},{1,1},{2,1},{1,2}},
        {{0,1},{1,1},{2,1},{1,2}},
        {{1,0},{0,1},{1,1},{1,2}}
    },
    /* S */
    {
        {{1,0},{2,0},{0,1},{1,1}},
        {{1,0},{1,1},{2,1},{2,2}},
        {{1,1},{2,1},{0,2},{1,2}},
        {{0,0},{0,1},{1,1},{1,2}}
    },
    /* Z */
    {
        {{0,0},{1,0},{1,1},{2,1}},
        {{2,0},{1,1},{2,1},{1,2}},
        {{0,1},{1,1},{1,2},{2,2}},
        {{1,0},{0,1},{1,1},{0,2}}
    },
    /* J */
    {
        {{0,0},{0,1},{1,1},{2,1}},
        {{1,0},{2,0},{1,1},{1,2}},
        {{0,1},{1,1},{2,1},{2,2}},
        {{1,0},{1,1},{0,2},{1,2}}
    },
    /* L */
    {
        {{2,0},{0,1},{1,1},{2,1}},
        {{1,0},{1,1},{1,2},{2,2}},
        {{0,1},{1,1},{2,1},{0,2}},
        {{0,0},{1,0},{1,1},{1,2}}
    }
};

static uint8_t tet_board[TET_H][TET_W];
static uint8_t cur_piece, cur_rot, next_piece;
static int8_t cur_x, cur_y;
static uint32_t tet_score;
static uint16_t tet_lines;
static uint8_t tet_level;

static void draw_tet_cell(uint8_t tx, uint8_t ty, uint8_t color_idx) {
    uint16_t px = (uint16_t)(GAME_X_OFF + ((uint16_t)tx << 3));
    uint16_t py = (uint16_t)(GAME_Y_OFF + ((uint16_t)ty << 3));
    if (color_idx == 0u) {
        lcd_fill_rect(px, py, 8, 8, COL_BLACK);
    } else {
        uint16_t c = PIECE_COLORS[color_idx];
        lcd_fill_rect(px, py, 8, 8, COL_WHITE);
        lcd_fill_rect((uint16_t)(px + 1u), (uint16_t)(py + 1u), 6, 6, c);
    }
}

static void draw_tet_frame(void) {
    uint16_t bx = (uint16_t)(GAME_X_OFF + (BOARD_X << 3) - 2);
    uint16_t by = (uint16_t)(GAME_Y_OFF + (BOARD_Y << 3) - 2);
    uint16_t bw = (TET_W << 3) + 4;
    uint16_t bh = (TET_H << 3) + 4;
    lcd_fill_rect(bx, by, bw, 2, COL_WALL_BLUE);
    lcd_fill_rect(bx, (uint16_t)(by + bh - 2), bw, 2, COL_WALL_BLUE);
    lcd_fill_rect(bx, by, 2, bh, COL_WALL_BLUE);
    lcd_fill_rect((uint16_t)(bx + bw - 2), by, 2, bh, COL_WALL_BLUE);

    arcade_print_str(8, 2, "TETRIS", COL_CYAN);
    arcade_print_str(17, 7, "SCORE", COL_WHITE);
    arcade_print_str(17, 11, "LINES", COL_WHITE);
    arcade_print_str(17, 15, "LEVEL", COL_WHITE);
    arcade_print_str(17, 19, "NEXT", COL_YELLOW);
}

static void draw_tet_stats(void) {
    arcade_draw_number(22, 8, tet_score, 6, COL_WHITE);
    arcade_draw_number(21, 12, tet_lines, 4, COL_WHITE);
    arcade_draw_number(20, 16, tet_level, 2, COL_WHITE);

    for (uint8_t y = 0; y < 4u; y++) {
        for (uint8_t x = 0; x < 4u; x++) {
            draw_tet_cell((uint8_t)(17u + x), (uint8_t)(21u + y), 0u);
        }
    }
    for (uint8_t i = 0; i < 4u; i++) {
        uint8_t nx = (uint8_t)(17 + TET_SHAPES[next_piece][0][i][0]);
        uint8_t ny = (uint8_t)(21 + TET_SHAPES[next_piece][0][i][1]);
        draw_tet_cell(nx, ny, (uint8_t)(next_piece + 1u));
    }
}

static void redraw_tet_board(void) {
    for (uint8_t y = 0; y < TET_H; y++) {
        for (uint8_t x = 0; x < TET_W; x++) {
            draw_tet_cell((uint8_t)(BOARD_X + x), (uint8_t)(BOARD_Y + y), tet_board[y][x]);
        }
    }
}

static void draw_active_piece(bool visible) {
    uint8_t col = visible ? (uint8_t)(cur_piece + 1u) : 0u;
    for (uint8_t i = 0; i < 4u; i++) {
        int8_t bx = (int8_t)(cur_x + TET_SHAPES[cur_piece][cur_rot][i][0]);
        int8_t by = (int8_t)(cur_y + TET_SHAPES[cur_piece][cur_rot][i][1]);
        if (bx >= 0 && bx < TET_W && by >= 0 && by < TET_H) {
            draw_tet_cell((uint8_t)(BOARD_X + bx), (uint8_t)(BOARD_Y + by), col);
        }
    }
}

static bool tet_fits(uint8_t piece, uint8_t rot, int8_t px, int8_t py) {
    for (uint8_t i = 0; i < 4u; i++) {
        int8_t bx = (int8_t)(px + TET_SHAPES[piece][rot][i][0]);
        int8_t by = (int8_t)(py + TET_SHAPES[piece][rot][i][1]);
        if (bx < 0 || bx >= TET_W || by >= TET_H) return false;
        if (by >= 0 && tet_board[(uint8_t)by][(uint8_t)bx] != 0u) return false;
    }
    return true;
}

static void lock_and_clear_lines(void) {
    for (uint8_t i = 0; i < 4u; i++) {
        int8_t bx = (int8_t)(cur_x + TET_SHAPES[cur_piece][cur_rot][i][0]);
        int8_t by = (int8_t)(cur_y + TET_SHAPES[cur_piece][cur_rot][i][1]);
        if (bx >= 0 && bx < TET_W && by >= 0 && by < TET_H) {
            tet_board[(uint8_t)by][(uint8_t)bx] = (uint8_t)(cur_piece + 1u);
        }
    }

    uint8_t cleared = 0u;
    for (int8_t y = TET_H - 1; y >= 0; y--) {
        bool full = true;
        for (uint8_t x = 0; x < TET_W; x++) {
            if (tet_board[(uint8_t)y][x] == 0u) { full = false; break; }
        }
        if (full) {
            cleared++;
            for (int8_t yy = y; yy > 0; yy--) {
                for (uint8_t x = 0; x < TET_W; x++) {
                    tet_board[(uint8_t)yy][x] = tet_board[(uint8_t)(yy - 1)][x];
                }
            }
            for (uint8_t x = 0; x < TET_W; x++) tet_board[0][x] = 0u;
            y++;
        }
    }

    if (cleared > 0u) {
        static const uint16_t line_pts[5] = { 0, 100, 300, 500, 800 };
        tet_lines = (uint16_t)(tet_lines + cleared);
        tet_score += (uint32_t)line_pts[cleared] * (uint32_t)tet_level;
        tet_level = (uint8_t)(1u + (tet_lines / 10u));
        REG_LEDS = (uint32_t)((1u << cleared) - 1u);
        redraw_tet_board();
    }
}

static bool spawn_piece(void) {
    cur_piece = next_piece;
    next_piece = (uint8_t)(arcade_rand() % 7u);
    cur_rot = 0u;
    cur_x = 3;
    cur_y = 0;
    draw_tet_stats();
    if (!tet_fits(cur_piece, cur_rot, cur_x, cur_y)) return false;
    draw_active_piece(true);
    return true;
}

static bool tet_pause_dialog(void) {
    arcade_print_str(4, 30, "PAUSE  ST:CONT SEL:EXIT", COL_YELLOW);
    while (read_buttons() & BTN_START) delay_ms(15);
    while (1) {
        uint8_t b = read_buttons();
        if (b & BTN_SELECT) {
            while (read_buttons() & BTN_SELECT) delay_ms(15);
            return true;
        }
        if (b & (BTN_START | BTN_A)) {
            while (read_buttons() & (BTN_START | BTN_A)) delay_ms(15);
            break;
        }
        delay_ms(15);
    }
    arcade_print_str(4, 30, "                       ", COL_BLACK);
    return false;
}

void play_tetris(void) {
    while (1) {
        arcade_clear_board();
        for (uint8_t y = 0; y < TET_H; y++) {
            for (uint8_t x = 0; x < TET_W; x++) tet_board[y][x] = 0u;
        }
        tet_score = 0u;
        tet_lines = 0u;
        tet_level = 1u;
        next_piece = (uint8_t)(arcade_rand() % 7u);

        draw_tet_frame();
        redraw_tet_board();

        if (!spawn_piece()) break;

        uint8_t prev_btn = read_buttons();
        uint16_t grav_counter = 0u;
        uint8_t das_counter = 0u;

        while (1) {
            uint8_t btn = read_buttons();
            uint8_t newly = (uint8_t)(btn & ~prev_btn);
            prev_btn = btn;

            if (newly & BTN_START) {
                if (tet_pause_dialog()) return;
                prev_btn = read_buttons();
            }

            /* Movimiento horizontal (pulsacion o repeticion sostenida) */
            int8_t move_dx = 0;
            if (newly & BTN_LEFT) { move_dx = -1; das_counter = 0; }
            else if (newly & BTN_RIGHT) { move_dx = 1; das_counter = 0; }
            else if (btn & (BTN_LEFT | BTN_RIGHT)) {
                das_counter++;
                if (das_counter >= 6u) {
                    das_counter = 4u;
                    move_dx = (btn & BTN_LEFT) ? -1 : 1;
                }
            } else {
                das_counter = 0u;
            }

            if (move_dx != 0 && tet_fits(cur_piece, cur_rot, (int8_t)(cur_x + move_dx), cur_y)) {
                draw_active_piece(false);
                cur_x = (int8_t)(cur_x + move_dx);
                draw_active_piece(true);
            }

            /* Rotacion: A horario, B antihorario */
            uint8_t new_rot = cur_rot;
            if (newly & BTN_A) new_rot = (uint8_t)((cur_rot + 1u) & 3u);
            else if (newly & BTN_B) new_rot = (uint8_t)((cur_rot + 3u) & 3u);

            if (new_rot != cur_rot) {
                const int8_t kicks[3] = { 0, -1, 1 };
                for (uint8_t k = 0; k < 3u; k++) {
                    if (tet_fits(cur_piece, new_rot, (int8_t)(cur_x + kicks[k]), cur_y)) {
                        draw_active_piece(false);
                        cur_x = (int8_t)(cur_x + kicks[k]);
                        cur_rot = new_rot;
                        draw_active_piece(true);
                        break;
                    }
                }
            }

            /* Hard drop con UP */
            if (newly & BTN_UP) {
                draw_active_piece(false);
                while (tet_fits(cur_piece, cur_rot, cur_x, (int8_t)(cur_y + 1))) {
                    cur_y++;
                    tet_score += 2u;
                }
                draw_active_piece(true);
                lock_and_clear_lines();
                if (!spawn_piece()) break;
                grav_counter = 0u;
                delay_ms(30);
                continue;
            }

            /* Gravedad y Soft Drop con DOWN */
            uint16_t grav_limit = (tet_level < 10u) ? (uint16_t)(18u - tet_level) : 4u;
            if (btn & BTN_DOWN) grav_limit = 1u;

            grav_counter++;
            if (grav_counter >= grav_limit) {
                grav_counter = 0u;
                if (tet_fits(cur_piece, cur_rot, cur_x, (int8_t)(cur_y + 1))) {
                    draw_active_piece(false);
                    cur_y++;
                    if (btn & BTN_DOWN) {
                        tet_score += 1u;
                        arcade_draw_number(22, 8, tet_score, 6, COL_WHITE);
                    }
                    draw_active_piece(true);
                } else {
                    lock_and_clear_lines();
                    if (!spawn_piece()) break;
                }
            }

            delay_ms(22);
        }

        REG_LEDS = 0x155u;
        arcade_print_str(6, 17, "GAME OVER", COL_RED);
        arcade_print_str(4, 30, "A:AGAIN  SEL:MENU", COL_WHITE);
        delay_ms(400);
        while (1) {
            uint8_t b = read_buttons();
            if (b & BTN_SELECT) {
                while (read_buttons() & BTN_SELECT) delay_ms(15);
                return;
            }
            if (b & (BTN_START | BTN_A)) {
                while (read_buttons() & (BTN_START | BTN_A)) delay_ms(15);
                break;
            }
            delay_ms(20);
        }
    }
}
