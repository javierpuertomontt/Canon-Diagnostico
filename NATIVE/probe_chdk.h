/* SPDX-License-Identifier: GPL-2.0-or-later
 * Include once in core/main.c, SX60HS 100h only.
 * CHDK SpyTask observes the standard keys without consuming them.
 * No key emulation, drawing, firmware calls by address or writes to Canon RAM.
 */
#include "probe_logic.h"
#include "string.h"
extern int canon_menu_active;
static struct ultra_trace ultra_menu_trace;
static int ultra_menu_enabled;

static void ultra_menu_start(void)
{
    if (strcmp(camera_info.platform,"sx60hs") || strcmp(camera_info.platformsub,"100h"))
        return;
    if (stat("A/ULFPROBE.TXT",0)!=0) return;
    if ((unsigned long)&canon_menu_active!=0x0000c240UL) return;
    if (strncmp((const char *)0xfc15c1f9UL,"GM1.00H",7)!=0) return;
    ultra_reset(&ultra_menu_trace,(unsigned)get_tick_count());
    ultra_menu_enabled=1;
}
static int ultra_write_line(int fd,const char *line)
{
    int n=(int)strlen(line);
    return write(fd,line,n)==n;
}
static void ultra_menu_flush(void)
{
    int fd=-1;
    char path[32],line[128];
    unsigned i;
    for (i=1;i<=99;i++) {
        sprintf(path,"A/ULF%03u.LOG",i);
        if (stat(path,0)!=0) {
            fd=open(path,O_WRONLY|O_CREAT,0777);
            break;
        }
    }
    if (fd<0) return;
    if (!ultra_write_line(fd,"SX60HS GM1.00H FUNC CANDIDATES N0.2\r\n"
        "ms,state,pending,item,row,group,option,keys,mode,context\r\n")) goto out;
    for (i=0;i<ultra_menu_trace.count;i++) {
        const struct ultra_event *e=&ultra_menu_trace.events[i];
        const struct ultra_sample *s=&e->s;
        sprintf(line,"%u,%u,%u,%u,%u,%u,%u,%u,%u,%u\r\n",e->ms,
            (unsigned)s->state,(unsigned)s->pending,(unsigned)s->item,
            (unsigned)s->row,(unsigned)s->group,(unsigned)s->option,
            (unsigned)s->keys,(unsigned)s->mode,(unsigned)s->context);
        if (!ultra_write_line(fd,line)) goto out;
    }
    sprintf(line,"END count=%u candidates=%u closed=%u full=%u\r\n",
        ultra_menu_trace.count,ultra_menu_trace.observed,ultra_menu_trace.closed,
        ultra_menu_trace.full);
    ultra_write_line(fd,line);
out:
    close(fd);
}
/* Read only fixed, aligned scalar fields in the initialized RAM range.
 * Never follow a pointer taken from a menu item. */
static void ultra_menu_poll(void)
{
    struct ultra_sample s;
    unsigned now;
    if (!ultra_menu_enabled) return;
    now=(unsigned)get_tick_count();
    if (!ultra_due(&ultra_menu_trace,now)) return;
    s.context=(camera_info.state.mode_rec ? UF_REC : 0) |
        (camera_info.state.mode_photo ? UF_PHOTO : 0) |
        (camera_info.state.gui_mode_none ? UF_NORMAL : 0) |
        ((*(volatile int *)&canon_menu_active!=0x0000c23c) ? UF_GENERAL : 0) |
        ((is_video_recording() || shooting_in_progress() ||
         camera_info.state.state_shooting_progress==SHOOTING_PROGRESS_PROCESSING ||
         kbd_is_key_pressed(KEY_SHOOT_HALF)) ? UF_BUSY : 0);
    s.mode=ultra_effective_mode(shooting_mode_chdk2canon(camera_info.state.mode_shooting));
    s.keys=0;
    if (s.context==(UF_REC|UF_PHOTO|UF_NORMAL)) {
        s.keys=(kbd_is_key_pressed(KEY_SET) ? UF_SET : 0) |
            (kbd_is_key_pressed(KEY_UP) ? UF_UP : 0) |
            (kbd_is_key_pressed(KEY_DOWN) ? UF_DOWN : 0) |
            (kbd_is_key_pressed(KEY_LEFT) ? UF_LEFT : 0) |
            (kbd_is_key_pressed(KEY_RIGHT) ? UF_RIGHT : 0) |
            (kbd_is_key_pressed(KEY_MENU) ? UF_MENU : 0);
    }
    s.state=*(const volatile unsigned short *)0x00026fd8UL;
    s.pending=!!*(const volatile unsigned *)0x00026fe0UL;
    s.item=*(const volatile unsigned short *)0x00027064UL;
    s.row=*(const volatile unsigned short *)0x00027066UL;
    s.group=*(const volatile unsigned short *)0x00027068UL;
    s.option=*(const volatile unsigned short *)0x000270aaUL;
    if (ultra_tick(&ultra_menu_trace,now,&s)) {
        ultra_menu_enabled=0;
        ultra_menu_flush();
    }
}
