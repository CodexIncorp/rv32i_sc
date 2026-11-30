#include "arcade.h"

/* ============================================================================
 * MENU PRINCIPAL SELECTOR DE JUEGOS (RV32I ARCADE SYSTEM - 480x320 + AUDIO)
 * ============================================================================ */
static const uint16_t PAL_ICON_PAC[4] __attribute__((aligned(4))) = { COL_BLACK, COL_YELLOW, COL_WHITE, COL_RED };
static const uint16_t PAL_ICON_TET[4] __attribute__((aligned(4))) = { COL_BLACK, COL_CYAN, COL_ORANGE, COL_WHITE };
static const uint16_t PAL_ICON_INV[4] __attribute__((aligned(4))) = { COL_BLACK, COL_GREEN, COL_WHITE, COL_RED };

static const uint8_t ICON_PAC[16] __attribute__((aligned(4))) = {
    0x05,0x50, 0x15,0x54, 0x55,0x50, 0x55,0x00, 0x55,0x00, 0x55,0x50, 0x15,0x54, 0x05,0x50
};
static const uint8_t ICON_TET[16] __attribute__((aligned(4))) = {
    0x00,0x00, 0x05,0x40, 0x05,0x40, 0x55,0x54, 0x55,0x54, 0x00,0x00, 0x00,0x00, 0x00,0x00
};
static const uint8_t ICON_INV[16] __attribute__((aligned(4))) = {
    0x10,0x04, 0x05,0x50, 0x15,0x54, 0x59,0x65, 0x55,0x55, 0x05,0x50, 0x14,0x14, 0x40,0x01
};

static void draw_menu_screen(uint8_t sel, bool blink) {
    arcade_print_str(4, 2, "RV32I ARCADE SYSTEM", COL_CYAN);
    arcade_print_str(7, 4, "TANG NANO 9K", COL_YELLOW);

    arcade_print_str(2, 7, "------------------------", COL_WALL_BLUE);

    const char *names[3] = {
        "1. PAC-MAN",
        "2. TETRIS",
        "3. SPACE INVADERS"
    };
    const uint8_t *icons[3] = { ICON_PAC, ICON_TET, ICON_INV };
    const uint16_t *pals[3] = { PAL_ICON_PAC, PAL_ICON_TET, PAL_ICON_INV };

    for (uint8_t i = 0; i < 3u; i++) {
        uint8_t row = (uint8_t)(10u + i * 3u);
        bool active = (i == sel);
        arcade_print_str(2, row, active ? ">" : " ", COL_YELLOW);
        lcd_draw_tile_2bpp(4, row, icons[i], pals[i]);
        arcade_print_str(6, row, names[i], active ? COL_WHITE : COL_PEACH);
    }

    arcade_print_str(2, 19, "------------------------", COL_WALL_BLUE);
    arcade_print_str(3, 21, "CONTROLS:", COL_CYAN);

    for (uint8_t r = 23; r <= 27; r++) {
        arcade_print_str(3, r, "                      ", COL_BLACK);
    }

    if (sel == 0u) {
        arcade_print_str(3, 23, "D-PAD : MOVE", COL_WHITE);
        arcade_print_str(3, 25, "A / ST: RESTART", COL_WHITE);
        arcade_print_str(3, 27, "SELECT: BACK TO MENU", COL_WHITE);
    } else if (sel == 1u) {
        arcade_print_str(3, 23, "L/R/DN: MOVE / SOFT", COL_WHITE);
        arcade_print_str(3, 25, "UP:DROP  A/B:ROTATE", COL_WHITE);
        arcade_print_str(3, 27, "START : PAUSE / MENU", COL_WHITE);
    } else {
        arcade_print_str(3, 23, "L / R : MOVE SHIP", COL_WHITE);
        arcade_print_str(3, 25, "A / B : FIRE LASER", COL_WHITE);
        arcade_print_str(3, 27, "START : PAUSE / MENU", COL_WHITE);
    }

    arcade_print_str(5, 32, blink ? "PRESS START OR A" : "                ", COL_YELLOW);
}

int main(void) {
    REG_BUZZER = 0u;
    lcd_init();

    uint8_t selected = 0u;
    uint8_t prev_btn = read_buttons();
    uint8_t anim_tick = 0u;

    arcade_clear_board();
    draw_menu_screen(selected, true);
    arcade_tone(523u, 45u);
    arcade_tone(659u, 45u);
    arcade_tone(784u, 70u);

    while (1) {
        REG_LEDS = (uint32_t)(1u << selected);
        uint8_t btn = read_buttons();
        uint8_t newly = (uint8_t)(btn & ~prev_btn);
        prev_btn = btn;

        bool changed = false;
        if (newly & BTN_UP) {
            selected = (selected == 0u) ? 2u : (uint8_t)(selected - 1u);
            changed = true;
        }
        if (newly & (BTN_DOWN | BTN_SELECT)) {
            selected = (uint8_t)((selected + 1u) % 3u);
            changed = true;
        }

        if (changed) {
            anim_tick = 0u;
            draw_menu_screen(selected, true);
            arcade_tone(880u, 18u);
        }

        if (newly & (BTN_START | BTN_A)) {
            arcade_tone(523u, 40u);
            arcade_tone(659u, 40u);
            arcade_tone(784u, 65u);
            while (read_buttons() & (BTN_START | BTN_A)) delay_ms(15);
            if (selected == 0u) play_pacman();
            else if (selected == 1u) play_tetris();
            else play_invaders();

            REG_BUZZER = 0u;
            arcade_clear_board();
            prev_btn = read_buttons();
            anim_tick = 0u;
            draw_menu_screen(selected, true);
            continue;
        }

        anim_tick++;
        if ((anim_tick & 15u) == 0u) {
            draw_menu_screen(selected, ((anim_tick >> 4) & 1u) == 0u);
        }

        (void)arcade_rand();
        delay_ms(25);
    }

    return 0;
}
