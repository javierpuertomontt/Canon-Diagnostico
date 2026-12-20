// SX60 Ultra V1.0, GPL-2.0-or-later. Included in the CHDK GUI translation unit.
#include "sd_card.h"
#include "battery.h"

extern int active_bitmap_buffer;
#include "file_counter.h"
static int ultra_page, selected, seconds=5, target=10, completed;
enum interval_phase { IDLE, WAIT_START, HALF_PRESS, FULL_PRESS, WAIT_COUNTER };
static enum interval_phase phase;
static unsigned due, started, phase_start;
static long counter;
static unsigned painted[2];
static char status_line[48];
static volatile unsigned revision;

void ultra_cancel(void)
{
    if (phase != IDLE) {
        kbd_key_release(KEY_SHOOT_FULL);
        kbd_key_release(KEY_SHOOT_HALF);
        phase=IDLE;
        ++revision;
    }
}

static void interval_poll(void)
{
    unsigned now=get_tick_count();
    if (phase==IDLE) return;
    if (!camera_info.state.mode_rec || !camera_info.state.mode_photo || shooting_get_drive_mode()!=0) {
        strcpy(status_line,"Requiere foto individual");
        ultra_cancel();
        return;
    }
    switch (phase) {
    case WAIT_START:
        if ((int)(now-due)<0 || shooting_in_progress()) return;
        counter=get_exposure_counter();
        started=phase_start=now;
        kbd_key_press(KEY_SHOOT_HALF);
        phase=HALF_PRESS;
        break;
    case HALF_PRESS:
        if (shooting_in_progress() && shooting_is_flash_ready()) {
            kbd_key_press(KEY_SHOOT_FULL);
            phase_start=now;
            phase=FULL_PRESS;
        } else if (now-phase_start>=8000) {
            strcpy(status_line,"Disparo sin preparar");
            ultra_cancel();
        }
        break;
    case FULL_PRESS:
        if (now-phase_start<150) return;
        kbd_key_release(KEY_SHOOT_FULL);
        kbd_key_release(KEY_SHOOT_HALF);
        phase=WAIT_COUNTER;
        break;
    case WAIT_COUNTER:
        if (!shooting_in_progress() && get_exposure_counter()!=counter) {
            ++completed;
            sprintf(status_line,"%s %d/%d",completed==target ? "Fin" : "Capturas",completed,target);
            phase=completed==target ? IDLE : WAIT_START;
            due=started+seconds*1000;
            ++revision;
        } else if (now-phase_start>=180000) {
            strcpy(status_line,"Captura sin confirmar");
            ultra_cancel();
        }
        break;
    default: break;
    }
}

static void ultra_reset(void)
{
    ultra_page = selected = 0;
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
    draw_string(x+12, y+line+5, ultra_page ? "< Estado >" : "< Intervalometro >", panel);
    if (ultra_page) {
        char reading[48];
        sprintf(reading,"SD libre: %u MiB",GetFreeCardSpaceKb()/1024);
        draw_string(x+12,y+3*line+5,reading,panel);
        sprintf(reading,"Bateria: %ld mV",stat_get_vbatt());
        draw_string(x+12,y+4*line+5,reading,panel);
        draw_string(x+12,y+2*line+5,"PowerShot SX60 HS / GM1.00H",panel);
    } else {
        char setting[48];
        sprintf(setting,"%c Intervalo: %d s",selected==0 ? '>' : ' ',seconds);
        draw_string(x+12,y+2*line+5,setting,panel);
        sprintf(setting,"%c Fotos: %d",selected==1 ? '>' : ' ',target);
        draw_string(x+12,y+3*line+5,setting,panel);
        draw_string(x+12,y+4*line+5,status_line[0] ? status_line : "Foto individual",panel);
        draw_string(x+12,y+5*line+5,phase ? "SET Cancelar" : "SET Iniciar",panel);
    }
    draw_string(x+12,y+6*line+5,"Arr/ab Fila  Izq/der Ajustar  MENU Salir",panel);
    if ((active_bitmap_buffer & 1) == buffer) painted[buffer] = frame;
}

static int ultra_keys(void)
{
    int key=kbd_get_clicked_key();
    if (phase!=IDLE) {
        if (key==KEY_SET) { strcpy(status_line,"Cancelado"); ultra_cancel(); }
        else interval_poll();
        return 0;
    }
    switch (key) {
    case KEY_UP: case KEY_DOWN:
        selected=(selected+(key==KEY_DOWN ? 1 : 2))%3;
        ultra_page=selected==2;
        break;
    case KEY_LEFT: case KEY_RIGHT: {
        int step=key==KEY_RIGHT ? 1 : -1;
        int *value=selected ? &target : &seconds;
        if (!ultra_page && *value+step>=1 && *value+step<=99) *value+=step;
        break;
    }
    case KEY_SET:
        if (!ultra_page) {
            completed=0;
            due=get_tick_count();
            strcpy(status_line,"Capturas 0");
            phase=WAIT_START;
            interval_poll();
        }
        break;
    default: return 0;
    }
    ++revision;
    return 1;
}
