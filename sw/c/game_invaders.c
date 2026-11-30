#include "arcade.h"

/* ============================================================================
 * SPACE INVADERS (Formacion 4x8, escudos, Pausa con START -> A:CONT / B:EXIT)
 * ============================================================================ */
#define INV_ROWS 4
#define INV_COLS 8
#define MAX_EBULLETS 4

static const uint16_t PAL_SHIP[4]   __attribute__((aligned(4))) = { COL_BLACK, COL_GREEN, COL_WHITE, COL_CYAN };
static const uint16_t PAL_ALIEN1[4] __attribute__((aligned(4))) = { COL_BLACK, COL_CYAN, COL_WHITE, COL_BLUE };
static const uint16_t PAL_ALIEN2[4] __attribute__((aligned(4))) = { COL_BLACK, COL_PINK, COL_WHITE, COL_RED };
static const uint16_t PAL_SHIELD[4] __attribute__((aligned(4))) = { COL_BLACK, COL_YELLOW, COL_ORANGE, COL_WHITE };

static const uint8_t SHIP_GFX[16] __attribute__((aligned(4))) = {
    0x00,0x00, 0x01,0x40, 0x01,0x40, 0x05,0x50,
    0x15,0x54, 0x55,0x55, 0x55,0x55, 0x50,0x05
};

static const uint8_t ALIEN_GFX[2][16] __attribute__((aligned(4))) = {
    { 0x10,0x04, 0x05,0x50, 0x15,0x54, 0x59,0x65, 0x55,0x55, 0x05,0x50, 0x14,0x14, 0x40,0x01 },
    { 0x10,0x04, 0x05,0x50, 0x15,0x54, 0x59,0x65, 0x55,0x55, 0x15,0x54, 0x41,0x41, 0x10,0x04 }
};

static const uint8_t SHIELD_GFX[16] __attribute__((aligned(4))) = {
    0x05,0x50, 0x15,0x54, 0x55,0x55, 0x55,0x55,
    0x55,0x55, 0x54,0x15, 0x50,0x05, 0x50,0x05
};

static const uint8_t EMPTY_TILE[16] __attribute__((aligned(4))) = { 0 };

typedef struct {
    int8_t x, y;
    bool active;
} Bullet;

static uint8_t alien_alive[INV_ROWS];
static uint8_t shields[4];
static int8_t form_x, form_y, form_dir;
static int8_t ship_x;
static Bullet p_bullet;
static Bullet e_bullets[MAX_EBULLETS];
static uint32_t inv_score;
static uint8_t inv_lives, inv_wave, inv_anim;

static void draw_inv_hud(void) {
    arcade_print_str(2, 0, "SCORE", COL_WHITE);
    arcade_print_str(12, 0, "WAVE", COL_CYAN);
    arcade_print_str(20, 0, "LIVES", COL_GREEN);
    arcade_draw_number(7, 1, inv_score, 6, COL_WHITE);
    arcade_draw_number(15, 1, inv_wave, 2, COL_WHITE);
    arcade_draw_number(24, 1, inv_lives, 1, COL_WHITE);
}

static void draw_shields(void) {
    for (uint8_t s = 0; s < 4u; s++) {
        uint8_t sx = (uint8_t)(4u + s * 6u);
        const uint8_t *gfx = (shields[s] > 0u) ? SHIELD_GFX : EMPTY_TILE;
        lcd_draw_tile_2bpp(sx, 28, gfx, PAL_SHIELD);
        lcd_draw_tile_2bpp((uint8_t)(sx + 1u), 28, gfx, PAL_SHIELD);
    }
}

static void draw_formation(bool visible) {
    for (uint8_t r = 0; r < INV_ROWS; r++) {
        const uint16_t *pal = (r < 2u) ? PAL_ALIEN2 : PAL_ALIEN1;
        for (uint8_t c = 0; c < INV_COLS; c++) {
            if ((alien_alive[r] & (1u << c)) == 0u) continue;
            uint8_t tx = (uint8_t)(form_x + (c << 1));
            uint8_t ty = (uint8_t)(form_y + (r << 1));
            if (tx < GAME_COLS && ty < GAME_ROWS) {
                lcd_draw_tile_2bpp(tx, ty, visible ? ALIEN_GFX[inv_anim] : EMPTY_TILE, pal);
            }
        }
    }
}

static void init_wave(void) {
    for (uint8_t r = 0; r < INV_ROWS; r++) alien_alive[r] = 0xFFu;
    for (uint8_t s = 0; s < 4u; s++) shields[s] = 3u;
    form_x = 3;
    form_y = 4;
    form_dir = 1;
    ship_x = 13;
    p_bullet.active = false;
    for (uint8_t i = 0; i < MAX_EBULLETS; i++) e_bullets[i].active = false;
    inv_anim = 0u;
    draw_shields();
    draw_formation(true);
    lcd_draw_tile_2bpp((uint8_t)ship_x, 32, SHIP_GFX, PAL_SHIP);
}

static uint8_t count_aliens(void) {
    uint8_t total = 0u;
    for (uint8_t r = 0; r < INV_ROWS; r++) {
        uint8_t m = alien_alive[r];
        while (m) { total += (m & 1u); m >>= 1; }
    }
    return total;
}

static bool inv_pause_dialog(void) {
    arcade_print_str(3, 18, "PAUSE  A:CONT  B:EXIT ", COL_YELLOW);
    arcade_tone(440u, 30u);
    while (read_buttons() & BTN_START) delay_ms(15);
    while (1) {
        uint8_t b = read_buttons();
        if (b & BTN_B) {
            arcade_tone(330u, 35u);
            while (read_buttons() & BTN_B) delay_ms(15);
            return true;
        }
        if (b & (BTN_START | BTN_A)) {
            arcade_tone(587u, 25u);
            while (read_buttons() & (BTN_START | BTN_A)) delay_ms(15);
            break;
        }
        delay_ms(15);
    }
    arcade_print_str(3, 18, "                      ", COL_BLACK);
    draw_formation(true);
    return false;
}

void play_invaders(void) {
    while (1) {
        arcade_clear_board();
        inv_score = 0u;
        inv_lives = 3u;
        inv_wave = 1u;
        draw_inv_hud();
        init_wave();

        uint8_t prev_btn = read_buttons();
        uint8_t step_timer = 0u;
        uint8_t shoot_cd = 0u;

        while (inv_lives > 0u) {
            REG_LEDS = (uint32_t)((1u << inv_lives) - 1u);

            uint8_t btn = read_buttons();
            uint8_t newly = (uint8_t)(btn & ~prev_btn);
            prev_btn = btn;

            if (newly & BTN_START) {
                if (inv_pause_dialog()) return;
                prev_btn = read_buttons();
            }

            int8_t new_sx = ship_x;
            if ((btn & BTN_LEFT) && ship_x > 1) new_sx--;
            if ((btn & BTN_RIGHT) && ship_x < (int8_t)(GAME_COLS - 2)) new_sx++;
            if (new_sx != ship_x) {
                lcd_draw_tile_2bpp((uint8_t)ship_x, 32, EMPTY_TILE, PAL_SHIP);
                ship_x = new_sx;
                lcd_draw_tile_2bpp((uint8_t)ship_x, 32, SHIP_GFX, PAL_SHIP);
            }

            if (shoot_cd > 0u) shoot_cd--;
            if (!p_bullet.active && ((newly & BTN_A) || ((btn & BTN_B) && shoot_cd == 0u))) {
                p_bullet.x = ship_x;
                p_bullet.y = 31;
                p_bullet.active = true;
                shoot_cd = 6u;
                arcade_tone(1175u, 14u);
            }

            if (p_bullet.active) {
                lcd_draw_tile_2bpp((uint8_t)p_bullet.x, (uint8_t)p_bullet.y, EMPTY_TILE, PAL_SHIP);
                p_bullet.y--;
                if (p_bullet.y < 3) {
                    p_bullet.active = false;
                } else {
                    if (p_bullet.y == 28) {
                        for (uint8_t s = 0; s < 4u; s++) {
                            uint8_t sx = (uint8_t)(4u + s * 6u);
                            if (shields[s] > 0u && (p_bullet.x == (int8_t)sx || p_bullet.x == (int8_t)(sx + 1u))) {
                                shields[s]--;
                                draw_shields();
                                p_bullet.active = false;
                                break;
                            }
                        }
                    }
                    if (p_bullet.active) {
                        for (uint8_t r = 0; r < INV_ROWS && p_bullet.active; r++) {
                            int8_t ay = (int8_t)(form_y + (r << 1));
                            if (p_bullet.y != ay) continue;
                            for (uint8_t c = 0; c < INV_COLS; c++) {
                                if ((alien_alive[r] & (1u << c)) == 0u) continue;
                                int8_t ax = (int8_t)(form_x + (c << 1));
                                if (p_bullet.x == ax) {
                                    alien_alive[r] &= (uint8_t)~(1u << c);
                                    p_bullet.active = false;
                                    lcd_draw_tile_2bpp((uint8_t)ax, (uint8_t)ay, EMPTY_TILE, PAL_ALIEN1);
                                    inv_score += (uint32_t)(INV_ROWS - r) * 20u;
                                    arcade_draw_number(7, 1, inv_score, 6, COL_WHITE);
                                    arcade_tone(330u, 22u);
                                    break;
                                }
                            }
                        }
                    }
                    if (p_bullet.active) {
                        uint16_t px = (uint16_t)(GAME_X_OFF + ((uint16_t)p_bullet.x << 3) + 3);
                        uint16_t py = (uint16_t)(GAME_Y_OFF + ((uint16_t)p_bullet.y << 3) + 1);
                        lcd_fill_rect(px, py, 2, 6, COL_YELLOW);
                    }
                }
            }

            uint8_t alive = count_aliens();
            if (alive == 0u) {
                inv_wave++;
                draw_inv_hud();
                arcade_print_str(8, 17, "NEXT WAVE!", COL_CYAN);
                arcade_tone(523u, 70u);
                arcade_tone(659u, 70u);
                arcade_tone(784u, 120u);
                delay_ms(500);
                arcade_print_str(8, 17, "          ", COL_BLACK);
                init_wave();
                continue;
            }

            uint8_t move_period = (uint8_t)(3u + (alive >> 2));
            if (move_period > inv_wave) move_period = (uint8_t)(move_period - (inv_wave - 1u));
            if (move_period < 2u) move_period = 2u;

            step_timer++;
            if (step_timer >= move_period) {
                static const uint16_t step_notes[4] = { 165, 147, 131, 110 };
                step_timer = 0u;
                draw_formation(false);
                inv_anim ^= 1u;

                int8_t min_c = INV_COLS, max_c = -1, max_r = -1;
                for (uint8_t r = 0; r < INV_ROWS; r++) {
                    if (alien_alive[r] != 0u) max_r = (int8_t)r;
                    for (uint8_t c = 0; c < INV_COLS; c++) {
                        if (alien_alive[r] & (1u << c)) {
                            if ((int8_t)c < min_c) min_c = (int8_t)c;
                            if ((int8_t)c > max_c) max_c = (int8_t)c;
                        }
                    }
                }

                int8_t left_edge = (int8_t)(form_x + (min_c << 1));
                int8_t right_edge = (int8_t)(form_x + (max_c << 1));
                if ((form_dir > 0 && right_edge >= (int8_t)(GAME_COLS - 2)) ||
                    (form_dir < 0 && left_edge <= 1)) {
                    form_dir = (int8_t)(-form_dir);
                    form_y++;
                } else {
                    form_x = (int8_t)(form_x + form_dir);
                }

                draw_formation(true);
                arcade_tone(step_notes[(form_x + form_y) & 3], 10u);

                if ((form_y + (max_r << 1)) >= 27) {
                    inv_lives = 0u;
                    break;
                }

                if ((arcade_rand() & 3u) == 0u) {
                    for (uint8_t b = 0; b < MAX_EBULLETS; b++) {
                        if (!e_bullets[b].active) {
                            uint8_t rc = (uint8_t)(arcade_rand() % INV_COLS);
                            for (int8_t r = INV_ROWS - 1; r >= 0; r--) {
                                if (alien_alive[(uint8_t)r] & (1u << rc)) {
                                    e_bullets[b].x = (int8_t)(form_x + (rc << 1));
                                    e_bullets[b].y = (int8_t)(form_y + (r << 1) + 1);
                                    e_bullets[b].active = true;
                                    break;
                                }
                            }
                            break;
                        }
                    }
                }
            }

            for (uint8_t b = 0; b < MAX_EBULLETS; b++) {
                if (!e_bullets[b].active) continue;
                lcd_draw_tile_2bpp((uint8_t)e_bullets[b].x, (uint8_t)e_bullets[b].y, EMPTY_TILE, PAL_SHIP);
                e_bullets[b].y++;
                if (e_bullets[b].y >= 33) {
                    e_bullets[b].active = false;
                    continue;
                }
                if (e_bullets[b].y == 28) {
                    for (uint8_t s = 0; s < 4u; s++) {
                        uint8_t sx = (uint8_t)(4u + s * 6u);
                        if (shields[s] > 0u && (e_bullets[b].x == (int8_t)sx || e_bullets[b].x == (int8_t)(sx + 1u))) {
                            shields[s]--;
                            draw_shields();
                            e_bullets[b].active = false;
                            break;
                        }
                    }
                }
                if (!e_bullets[b].active) continue;
                if (e_bullets[b].y == 32 && e_bullets[b].x == ship_x) {
                    e_bullets[b].active = false;
                    inv_lives--;
                    draw_inv_hud();
                    lcd_fill_rect((uint16_t)(GAME_X_OFF + ((uint16_t)ship_x << 3)),
                                  (uint16_t)(GAME_Y_OFF + (32u << 3)), 8, 8, COL_RED);
                    arcade_tone(185u, 120u);
                    arcade_tone(110u, 220u);
                    lcd_draw_tile_2bpp((uint8_t)ship_x, 32, SHIP_GFX, PAL_SHIP);
                    break;
                }
                uint16_t bx = (uint16_t)(GAME_X_OFF + ((uint16_t)e_bullets[b].x << 3) + 3);
                uint16_t by = (uint16_t)(GAME_Y_OFF + ((uint16_t)e_bullets[b].y << 3) + 1);
                lcd_fill_rect(bx, by, 2, 6, COL_RED);
            }

            delay_ms(32);
        }

        REG_LEDS = 0x155u;
        arcade_print_str(9, 17, "GAME OVER", COL_RED);
        arcade_print_str(5, 30, "A:AGAIN   B:MENU", COL_WHITE);
        arcade_tone(220u, 160u);
        arcade_tone(147u, 260u);
        while (1) {
            uint8_t b = read_buttons();
            if (b & BTN_B) {
                arcade_tone(330u, 35u);
                while (read_buttons() & BTN_B) delay_ms(15);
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
