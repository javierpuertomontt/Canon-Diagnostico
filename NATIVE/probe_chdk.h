/* SPDX-License-Identifier: GPL-2.0-or-later
 * Include once from core/main.c of verified CHDK release 1.6.1 / r6355.
 * Observes a symbol already used by CHDK. No callbacks, key changes,
 * menu drawing, memory dereference through the recorded pointer, or flash writes.
 */
#include "ultra_probe_logic.h"
extern int canon_menu_active;
static struct ultra_trace ultra_menu_trace;
static int ultra_menu_enabled;
static void ultra_menu_start(void)
{
    /* The known RAM symbol must be supplied by sx60hs/100h stubs. */
    if ((unsigned long)&canon_menu_active != 0x0000c240UL) return;
    if (stat("A/ULNPROBE.TXT",0)!=0) return;
    ultra_reset(&ultra_menu_trace,(unsigned)get_tick_count(),0x0000c23cU);
    ultra_menu_enabled=1;
}
static void ultra_menu_flush(void)
{
    int fd=-1;
    char path[32], line[96];
    unsigned i;
    for(i=1;i<=999;i++) {
        sprintf(path,"A/ULN%03u.LOG",i);
        if(stat(path,0)!=0) {
            fd=open(path,O_WRONLY|O_CREAT,0777);
            break;
        }
    }
    if(fd<0) return;
    static const char header[]="SX60 ULTRA PASSIVE TRACE 0.1\r\nms,raw,playback,normal_gui\r\n";
    if(write(fd,header,sizeof(header)-1)!=(int)(sizeof(header)-1)) { close(fd); return; }
    for(i=0;i<ultra_menu_trace.count;i++) {
        const struct ultra_event *e=&ultra_menu_trace.items[i];
        sprintf(line,"%u,%08x,%u,%u\r\n",e->ms,e->value,e->playback,e->normal_gui);
        int n=strlen(line);
        if(write(fd,line,n)!=n) {close(fd); return;}
    }
    sprintf(line,"END count=%u open=%u close=%u full=%u\r\n",
            ultra_menu_trace.count,ultra_menu_trace.saw_open,ultra_menu_trace.saw_close,ultra_menu_trace.full);
    write(fd,line,strlen(line));
    close(fd);
}
static void ultra_menu_poll(void)
{
    if(!ultra_menu_enabled) return;
    unsigned raw=*(volatile unsigned *)&canon_menu_active;
    unsigned busy=shooting_in_progress() || is_video_recording() ||
          camera_info.state.state_shooting_progress==SHOOTING_PROGRESS_PROCESSING;
    if(ultra_tick(&ultra_menu_trace,(unsigned)get_tick_count(),raw,
       !!camera_info.state.mode_play,!!camera_info.state.gui_mode_none,busy)) {
        ultra_menu_enabled=0;
        ultra_menu_flush();
    }
}
