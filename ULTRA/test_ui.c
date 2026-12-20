/* Desktop regression test for the same UI handlers included in core/gui.c. */
#include <assert.h>
#include <stdio.h>
#include <string.h>
#include "color.h"

enum { COLOR_BLACK, COLOR_GREY_DK, COLOR_WHITE, COLOR_BLUE_DK, COLOR_BLUE, COLOR_CYAN };
enum { KEY_LEFT=1, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_SET };
enum { DRAW_FILLED=8, FONT_HEIGHT=32, FONT_WIDTH=14 };
static struct { int disp_left, disp_right, height; } camera_screen={0,639,480};
int active_bitmap_buffer;
static struct { struct {int mode_rec,mode_photo;} state; } camera_info={{1,1}};
enum {KEY_SHOOT_HALF=17,KEY_SHOOT_FULL};
static int tick, shots, pressed;
static int get_tick_count(void){return tick;}
static long get_exposure_counter(void){return shots;}
static int shooting_in_progress(void){return pressed!=0;}
static int shooting_is_flash_ready(void){return 1;}
static int shooting_get_drive_mode(void){return 0;}
static void kbd_key_press(int k){pressed=k;}
static void kbd_key_release(int k){if(pressed==k)pressed=0;}
static int key, texts, preview;
static const char *palette[]={"#101318","#303438","#ffffff","#173764","#245992","#60c8ea"};

static void draw_rectangle(int x,int y,int r,int b,twoColors c,int flags)
{
    assert(x>=0 && y>=0 && r<=639 && b<=479 && flags==DRAW_FILLED);
    if(preview) printf("<rect x='%d' y='%d' width='%d' height='%d' fill='%s'/>\n",
                       x,y,r-x+1,b-y+1,palette[BG_COLOR(c)]);
}
static void draw_hline(int x,int y,int n,color c) {
    draw_rectangle(x,y,x+n-1,y,MAKE_COLOR(c,c),DRAW_FILLED);
}
static void draw_vline(int x,int y,int n,color c) {
    draw_rectangle(x,y,x,y+n-1,MAKE_COLOR(c,c),DRAW_FILLED);
}
static void draw_string(int x,int y,const char *s,twoColors c)
{
    size_t w=strlen(s)*FONT_WIDTH;
    assert(x+(int)w<=640 && y+FONT_HEIGHT<=480);
    ++texts;
    if(!preview) return;
    printf("<text x='%d' y='%d' font-family='monospace' font-size='23' textLength='%zu' lengthAdjust='spacingAndGlyphs' fill='%s'>",x,y+24,w,palette[FG_COLOR(c)]);
    for(;*s;++s) {
        if(*s=='<') fputs("&lt;",stdout);
        else if(*s=='>') fputs("&gt;",stdout);
        else putchar(*s);
    }
    puts("</text>");
}
static long kbd_get_clicked_key(void) { return key; }
unsigned int GetFreeCardSpaceKb(void) { return 60000*1024; }
long stat_get_vbatt(void) { return 7900; }
#include "ultra_ui.h"

static void click(int k) { key=k; assert(ultra_keys()==1); ultra_draw(0); }
int main(void)
{
    ultra_reset();
    preview=1;
    puts("<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 640 480'><rect width='640' height='480' fill='#101318'/>");
    ultra_draw(0);
    puts("</svg>");
    preview=0;
    assert(texts>0);
    texts=0; ultra_draw(0); assert(texts==0);
    active_bitmap_buffer=1; ultra_draw(0); assert(texts>0);
    click(KEY_RIGHT); assert(seconds==6);
    click(KEY_DOWN); click(KEY_LEFT); assert(target==9);
    click(KEY_SET); assert(phase==HALF_PRESS);
    interval_poll(); assert(phase==FULL_PRESS);
    tick=200; interval_poll(); shots++; interval_poll();
    assert(completed==1 && phase==WAIT_START);
    tick=5999; interval_poll(); assert(!pressed);
    tick=6000; interval_poll(); assert(pressed);
    ultra_cancel(); assert(!pressed && phase==IDLE);
    return 0;
}
