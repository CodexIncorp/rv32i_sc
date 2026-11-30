#include "arcade.h"

/* ============================================================================
 * MENU PRINCIPAL SELECTOR DE JUEGOS + SUSPENSION (MANTENER B)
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

static void lcd_send_cmd(uint8_t cmd) {
    while (REG_LCD_CTRL & 1u) { }
    /* cs_n=0, rs=0 (cmd), rst_n=1 -> 0b100 = 0x4 */
    REG_LCD_CTRL = 0x4u;
    REG_LCD_DATA = (uint32_t)cmd;
    while (REG_LCD_CTRL & 1u) { }
    /* cs_n=1, rs=1, rst_n=1 -> 0b111 = 0x7 */
    REG_LCD_CTRL = 0x7u;
}

static void enter_sleep_mode(void) {
    arcade_clear_board();
    arcade_print_str(8, 16, "SLEEPING...", COL_CYAN);
    arcade_tone(523u, 60u);
    arcade_tone(392u, 60u);
    arcade_tone(262u, 110u);

    /* Esperar a que suelte B antes de dormir */
    while (read_buttons() & BTN_B) delay_ms(15);

    /* Apagar display y entrar en modo Sleep IN del ILI9486 */
    lcd_fill_rect(0, 0, 480, 320, COL_BLACK);
    lcd_send_cmd(0x28u); /* Display OFF */
    delay_ms(20);
    lcd_send_cmd(0x10u); /* Enter Sleep Mode */
    delay_ms(120);

    REG_LEDS = 0u;
    REG_BUZZER = 0u;

    /* Esperar hasta que el usuario presione START o A para despertar */
    while (1) {
        uint8_t b = read_buttons();
        if (b & (BTN_START | BTN_A)) {
            while (read_buttons() & (BTN_START | BTN_A)) delay_ms(15);
            break;
        }
        delay_ms(30);
    }

    /* Despertar ILI9486 (Sleep OUT + Display ON) */
    lcd_send_cmd(0x11u); /* Sleep OUT */
    delay_ms(120);
    lcd_send_cmd(0x29u); /* Display ON */
    delay_ms(20);

    arcade_tone(262u, 55u);
    arcade_tone(392u, 55u);
    arcade_tone(523u, 90u);
}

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
        arcade_print_str(3, 25, "START : PAUSE", COL_WHITE);
        arcade_print_str(3, 27, "HOLD B: SLEEP", COL_WHITE);
    } else if (sel == 1u) {
        arcade_print_str(3, 23, "L/R/DN: MOVE  UP:DROP", COL_WHITE);
        arcade_print_str(3, 25, "A / B : ROTATE PIECE", COL_WHITE);
        arcade_print_str(3, 27, "START : PAUSE  B:SLEEP", COL_WHITE);
    } else {
        arcade_print_str(3, 23, "L / R : MOVE SHIP", COL_WHITE);
        arcade_print_str(3, 25, "A / B : FIRE LASER", COL_WHITE);
        arcade_print_str(3, 27, "START : PAUSE  B:SLEEP", COL_WHITE);
    }

    arcade_print_str(5, 32, blink ? "PRESS START OR A" : "                ", COL_YELLOW);
}

int main(void) {
    REG_BUZZER = 0u;
    lcd_init();

    uint8_t selected = 0u;
    uint8_t prev_btn = read_buttons();
    uint8_t anim_tick = 0u;
    uint8_t hold_b_ticks = 0u;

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

        /* Mantener B presionado (~1.5 s = 60 ticks de 25 ms) para suspender */
        if (btn & BTN_B) {
            hold_b_ticks++;
            if (hold_b_ticks == 12u) {
                arcade_print_str(5, 34, "HOLD B TO SLEEP...", COL_ORANGE);
            }
            if (hold_b_ticks >= 60u) {
                hold_b_ticks = 0u;
                enter_sleep_mode();
                arcade_clear_board();
                prev_btn = read_buttons();
                anim_tick = 0u;
                draw_menu_screen(selected, true);
                continue;
            }
        } else {
            if (hold_b_ticks >= 12u) {
                arcade_print_str(5, 34, "                  ", COL_BLACK);
            }
            hold_b_ticks = 0u;
        }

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
            hold_b_ticks = 0u;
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
