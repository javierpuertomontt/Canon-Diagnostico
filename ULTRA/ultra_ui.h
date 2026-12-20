// SX60 Ultra V1.0, GPL-2.0-or-later. Included in the CHDK GUI translation unit.
#include "sd_card.h"
#include "battery.h"

extern int active_bitmap_buffer;
static int ultra_page, reference_bv, measured_bv, has_reference;
static unsigned painted[2];
static char status_line[48];
static volatile unsigned revision;

static void ultra_reset(void)
{
    ultra_page = 0;
    ++revision;
}

static void ultra_draw(int force)
{
    int x = camera_screen.disp_left + 12;
    int right = camera_screen.disp_right - 12;
    int y = camera_screen.height / 6;
    int line = FONT_HEIGHT + 10;
    twoColors panel = MAKE_COLOR(COLOR_GREY_DK, COLOR_WHITE);
    twoColors title = MAKE_COLOR(COLOR_BLUE_DK, COLOR_WHITE);
    unsigned frame = revision;
    int buffer = active_bitmap_buffer & 1;
    if (!force && painted[buffer] == frame) return;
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
    draw_string(x+12, y+line+5, ultra_page ? "< Estado >" : "< Fotometro relativo >", panel);
    if (ultra_page) {
        char reading[48];
        sprintf(reading,"SD libre: %u MiB",GetFreeCardSpaceKb()/1024);
        draw_string(x+12,y+3*line+5,reading,panel);
        sprintf(reading,"Bateria: %ld mV",stat_get_vbatt());
        draw_string(x+12,y+4*line+5,reading,panel);
        draw_string(x+12,y+2*line+5,"PowerShot SX60 HS / GM1.00H",panel);
    } else {
        draw_string(x+12,y+2*line+5,"SET  Medir luz",panel);
        draw_string(x+12,y+3*line+5,"Abajo  Nueva referencia",panel);
        draw_string(x+12,y+4*line+5,status_line[0] ? status_line : "SET para fijar referencia",panel);
    }
    draw_string(x+12,y+6*line+5,"Izq/der Pagina   MENU Salir",panel);
    if ((active_bitmap_buffer & 1) == buffer) painted[buffer] = frame;
}

static int ultra_keys(void)
{
    switch (kbd_get_clicked_key()) {
    case KEY_LEFT: case KEY_RIGHT: ultra_page ^= 1; break;
    case KEY_DOWN:
        if (!ultra_page) { has_reference=0; status_line[0]=0; }
        break;
    case KEY_SET:
        if (ultra_page) break;
        if (!camera_info.state.mode_rec || !camera_info.state.mode_photo) {
            strcpy(status_line,"Requiere modo foto");
            break;
        }
        measured_bv = shooting_get_bv96();
        if (!has_reference) {
            reference_bv = measured_bv;
            has_reference = 1;
            strcpy(status_line,"Referencia fijada");
        } else {
            int delta = measured_bv-reference_bv;
            int hundredths = ((delta<0 ? -delta : delta)*100+48)/96;
            sprintf(status_line,"Cambio: %c%d.%02d EV",delta<0 ? '-' : '+',hundredths/100,hundredths%100);
        }
        break;
    default: return 0;
    }
    ++revision;
    return 1;
}
