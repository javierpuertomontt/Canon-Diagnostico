#include <assert.h>
#include <stdio.h>
#include "../probe_logic.h"
int main(void) {
    struct ultra_trace t;
    unsigned closed=0xc23c, open=0x00123400;
    ultra_reset(&t,1000,closed);
    assert(!ultra_tick(&t,1000,closed,0,1,0));
    assert(t.count==1);
    assert(!ultra_tick(&t,1100,open,0,1,0));
    assert(t.saw_open && t.count==2);
    assert(!ultra_tick(&t,1200,open,0,1,0) && t.count==2);
    assert(!ultra_tick(&t,1300,closed,0,1,0));
    assert(t.saw_close && t.count==3);
    assert(!ultra_tick(&t,5300,closed,0,1,1)); /* never flush while busy */
    assert(ultra_tick(&t,5400,closed,0,1,0));
    assert(!ultra_tick(&t,5500,closed,0,1,0)); /* only once */
    ultra_reset(&t,0,closed);
    assert(!ultra_tick(&t,0,closed,0,1,0));
    assert(!ultra_tick(&t,90000,open,0,1,0)); /* wait until menu closed */
    assert(ultra_tick(&t,90100,closed,0,1,0));
    ultra_reset(&t,0,closed);
    for(unsigned i=0;i<ULTRA_PROBE_LIMIT;i++)
        assert(!ultra_tick(&t,i*100,open+i,0,1,0));
    assert(t.count==ULTRA_PROBE_LIMIT && t.full);
    assert(!ultra_tick(&t,10000,closed,0,0,0)); /* no flush in ALT */
    assert(ultra_tick(&t,10100,closed,0,1,0));
    ultra_reset(&t,0xffffff00u,closed);
    assert(!ultra_tick(&t,0xffffff00u,closed,0,1,0));
    assert(!ultra_tick(&t,0x00000010u,open,0,1,0));
    assert(t.items[1].ms==272u);
    puts("Native probe logic OK: transitions, limit, busy, normal GUI, timeout, wrap.");
}
