#include <assert.h>
#include <stdio.h>
#include <string.h>
#include "../probe_logic.h"
#define PHOTO (UF_REC|UF_PHOTO|UF_NORMAL)
static struct ultra_sample closed(void) {
    struct ultra_sample s={0,0,0,0,65535,0,0,UF_P,PHOTO};
    return s;
}
static int tick(struct ultra_trace *t,unsigned ms,struct ultra_sample s)
{ return ultra_tick(t,ms,&s); }
static void navigation(void) {
    struct ultra_trace t;
    struct ultra_sample s=closed();
    ultra_reset(&t,0);
    assert(!tick(&t,0,s));
    s.keys=UF_SET;
    assert(!tick(&t,10,s) && t.count==1);
    assert(!tick(&t,40,s) && t.armed);
    s.keys=0; s.pending=1;
    assert(!tick(&t,90,s) && !t.observed);
    s.pending=0; s.state=3; s.item=11; s.row=4; s.group=32781;
    assert(!tick(&t,160,s) && t.observed==1);
    s.keys=UF_DOWN; s.row++; s.item=13; s.group=32787;
    assert(!tick(&t,240,s));
    s.keys=UF_RIGHT; s.option=1;
    assert(!tick(&t,300,s));
    assert(!tick(&t,350,s) && t.count==6);
    s.keys=UF_SET;
    assert(!tick(&t,430,s) && !t.armed);
    s=closed();
    assert(!tick(&t,500,s) && t.closed==1);
    s.context|=UF_BUSY;
    assert(!tick(&t,4600,s));
    s.context=PHOTO;
    assert(!tick(&t,4800,s));
    assert(tick(&t,8900,s));
    assert(!tick(&t,8950,s));
}
static void negative(void) {
    struct ultra_trace t;
    for (unsigned i=0;i<12;i++) {
        struct ultra_sample s=closed();
        ultra_reset(&t,0);
        assert(!tick(&t,0,s));
        s.keys=UF_SET;
        if (i==0) s.context|=UF_GENERAL;
        if (i==1) s.context=UF_NORMAL;  /* playback */
        if (i==2) s.context=UF_REC|UF_NORMAL; /* video */
        if (i==3) s.context&=~UF_NORMAL; /* ALT */
        if (i==4) s.context|=UF_BUSY;
        if (i==5) s.keys=UF_MENU;
        if (i==6) s.keys=0;
        assert(!tick(&t,50,s));
        s.keys=0;
        s.state=i==7?4:3;
        s.row=i==8?14:4;
        s.item=i==9?35:10;
        s.group=32780;
        if(i==10) s.mode=UF_M;
        assert(!tick(&t,i==11?1500:120,s));
        assert(!t.observed && !t.closed);
        assert(!tick(&t,UF_DURATION,s));
        assert(tick(&t,UF_DURATION+100,closed()));
    }
    ultra_reset(&t,0);
    struct ultra_sample s=closed();
    assert(!tick(&t,0,s));
    s.keys=UF_SET;
    assert(!tick(&t,40,s));
    assert(tick(&t,UF_DURATION+30,closed()) && !t.observed);
    ultra_reset(&t,0);
    for (unsigned i=0;i<UF_LIMIT;i++) {
        s.state=3; s.option=i;
        assert(!tick(&t,i*50,s));
    }
    assert(t.full && t.count==UF_LIMIT);
    s=closed();s.context|=UF_GENERAL;
    assert(!tick(&t,11000,s));
    assert(tick(&t,11100,closed()));
    ultra_reset(&t,0xffffff00u);
    assert(!tick(&t,0xffffff00u,closed()));
    assert(!tick(&t,0x10,s));
    assert(t.events[1].ms==272u);
}
static void guide(void) {
    assert(ultra_effective_mode(-32763)==UF_P);
    assert(ultra_effective_mode(32770)==UF_M);
    assert(ultra_effective_mode(32771)==UF_AV);
    assert(ultra_effective_mode(32772)==UF_TV);
    assert(ultra_effective_mode(32773)==UF_P);
    assert(ultra_effective_mode(2643)==UF_VIDEO);
    assert(ultra_effective_mode(2651)==UF_VIDEO);
    assert(ultra_effective_mode(4173)==UF_UNKNOWN);
    assert(ultra_effective_mode(-1)==UF_UNKNOWN);
    assert(ultra_effective_mode(0x18005)==UF_UNKNOWN);
    struct ultra_choice m={UF_PHOTO_MODE,UF_M,UF_M};
    struct ultra_advice a=ultra_guide(m,UF_P,1,1,1);
    assert(a.result==UF_TURN && a.target==UF_M && !strcmp(a.message,"Gira la rueda a M"));
    assert(ultra_guide(m,UF_M,1,1,0).result==UF_READY);
    assert(ultra_guide(m,UF_M,1,1,1).result==UF_CONFIRM);
    assert(ultra_guide(m,UF_M,0,1,1).result==UF_BLOCK);
    assert(ultra_guide(m,UF_M,1,0,1).result==UF_BLOCK);
    assert(ultra_guide(m,UF_UNKNOWN,1,1,1).result==UF_BLOCK);
    struct ultra_choice q={UF_IMAGE_QUALITY,UF_PASM,UF_P};
    assert(ultra_guide(q,UF_AV,1,1,1).result==UF_CONFIRM);
    assert(ultra_guide(q,UF_TV,1,1,0).result==UF_READY);
    assert(ultra_guide(q,UF_AUTO,1,1,0).target==UF_P);
    q.suggested=UF_VIDEO;
    assert(ultra_guide(q,UF_P,1,1,1).result==UF_BLOCK);
    struct ultra_choice v={UF_MOVIE_MODE,UF_VIDEO,UF_VIDEO};
    assert(ultra_guide(v,UF_P,1,1,1).target==UF_VIDEO);
    assert(ultra_guide(v,UF_VIDEO,1,1,0).result==UF_READY);
    for (unsigned i=UF_P;i<=UF_AUTO;i*=2) {
        struct ultra_choice c={i==UF_VIDEO?UF_MOVIE_MODE:UF_PHOTO_MODE,i,i};
        for (unsigned j=UF_P;j<=UF_AUTO;j*=2) {
            a=ultra_guide(c,j,1,1,1);
            assert(a.result==(i==j?UF_CONFIRM:UF_TURN));
            if(i!=j) assert(a.target==i && strstr(a.message,"Gira la rueda a "));
        }
    }
}
int main(void) {
    guide(); navigation(); negative();
    puts("FUNC./SET logic OK: native candidates, negative controls, mode guidance, timeout and limits.");
    return 0;
}
