// SX60 Ultra V1.0, GPL-2.0-or-later. Included in the CHDK GUI translation unit.
#include "sd_card.h"
#include "battery.h"

static int ultra_page, ultra_row;
static volatile int ultra_dirty;

static void ultra_reset(void)
{
    ultra_page = ultra_row = 0;
    ultra_dirty = 1;
}

static void ultra_draw(int force)
{
    static const char *const labels[] = {"Guia de tercios", "Reloj en pantalla"};
    char status[48];
    int x = camera_screen.disp_left + 12;
    int right = camera_screen.disp_right - 12;
    int y = camera_screen.height / 6;
    int line = FONT_HEIGHT + 10;
    twoColors panel = MAKE_COLOR(COLOR_GREY_DK, COLOR_WHITE);
    twoColors title = MAKE_COLOR(COLOR_BLUE_DK, COLOR_WHITE);
    if (!force && !ultra_dirty) return;
    ultra_dirty = 0;
    draw_rectangle(x, y, right, y+7*line, panel, DRAW_FILLED);
    draw_rectangle(x, y, right, y+line, title, DRAW_FILLED);
    // A viewfinder emblem: four corners around the centre.
    int cx=x+10, cy=y+6;
    for (int i=0; i<2; ++i) {
        draw_hline(cx,cy+12*i,5,COLOR_CYAN);
        draw_hline(cx+9,cy+12*i,5,COLOR_CYAN);
        draw_vline(cx+13*i,cy,4,COLOR_CYAN);
        draw_vline(cx+13*i,cy+9,4,COLOR_CYAN);
    }
    draw_string(x+32, y+4, "SX60 Ultra  V1.0", title);
    draw_string(x+12, y+line+5, ultra_page ? "< Estado >" : "< Fotografia >", panel);
    if (ultra_page) {
        draw_string(x+12, y+2*line+5, "PowerShot SX60 HS  /  GM1.00H", panel);
        sprintf(status, "SD libre: %u MiB", GetFreeCardSpaceKb()/1024);
        draw_string(x+12, y+3*line+5, status, panel);
        sprintf(status, "Bateria: %ld mV", stat_get_vbatt());
        draw_string(x+12, y+4*line+5, status, panel);
        draw_string(x+12, y+5*line+5, "SET  Actualizar", panel);
    } else {
        for (int i=0; i<2; ++i) {
            int top=y+(2+i)*line;
            twoColors row_colors=i==ultra_row ? MAKE_COLOR(COLOR_BLUE, COLOR_WHITE) : panel;
            draw_rectangle(x+6, top, right-6, top+line-1, row_colors, DRAW_FILLED);
            draw_string(x+12, top+4, labels[i], row_colors);
            draw_string(right-8*FONT_WIDTH, top+4,
                        (i ? conf.show_clock : conf.show_grid_lines) ? "Si" : "No", row_colors);
        }
        draw_string(x+12, y+4*line+5, "Visibles en modo foto", panel);
        draw_string(x+12, y+5*line+5, "Arriba/abajo   SET Cambiar", panel);
    }
    draw_string(x+12, y+6*line+5, "Izq/der Pagina   MENU Salir", panel);
}

static int ultra_keys(void)
{
    switch (kbd_get_clicked_key()) {
    case KEY_LEFT: case KEY_RIGHT: ultra_page ^= 1; break;
    case KEY_UP: case KEY_DOWN: if (!ultra_page) ultra_row ^= 1; break;
    case KEY_SET:
        if (!ultra_page) {
            if (ultra_row) conf.show_clock = !conf.show_clock;
            else conf.show_grid_lines = !conf.show_grid_lines;
        }
        break;
    default: return 0;
    }
    ultra_dirty = 1;
    return 1;
}
