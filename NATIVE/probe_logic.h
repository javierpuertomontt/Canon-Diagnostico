/* SPDX-License-Identifier: GPL-2.0-or-later
 * Bounded, passive native menu trace; no Canon memory writes or UI hooks. */
#ifndef ULTRA_PROBE_LOGIC_H
#define ULTRA_PROBE_LOGIC_H
#define ULTRA_PROBE_LIMIT 96u
#define ULTRA_PROBE_MS 90000u
#define ULTRA_QUIET_MS 4000u
struct ultra_event { unsigned ms, value, playback, normal_gui; };
struct ultra_trace {
    struct ultra_event items[ULTRA_PROBE_LIMIT];
    unsigned count, start, last_sample, last_change, closed;
    unsigned saw_open, saw_close, full, finished;
};
static void ultra_reset(struct ultra_trace *t, unsigned now, unsigned closed)
{
    t->count=0; t->start=now; t->last_sample=now-100u; t->last_change=now;
    t->closed=closed; t->saw_open=0; t->saw_close=0; t->full=0; t->finished=0;
}
/* True = flush once, when Canon menu is closed, normal GUI and no capture. */
static int ultra_tick(struct ultra_trace *t, unsigned now, unsigned value,
                      unsigned playback, unsigned normal_gui, unsigned busy)
{
    if(t->finished || now-t->last_sample<100u) return 0;
    t->last_sample=now;
    if(!t->full && now-t->start<=ULTRA_PROBE_MS) {
        int changed=t->count==0;
        if(!changed) {
            struct ultra_event *e=&t->items[t->count-1];
            changed=(e->value!=value || e->playback!=playback || e->normal_gui!=normal_gui);
        }
        if(changed) {
            struct ultra_event *e=&t->items[t->count++];
            e->ms=now-t->start; e->value=value; e->playback=playback; e->normal_gui=normal_gui;
            t->last_change=now;
            if(value!=t->closed && normal_gui) t->saw_open=1;
            if(value==t->closed && t->saw_open && normal_gui) t->saw_close=1;
            if(t->count==ULTRA_PROBE_LIMIT) t->full=1;
        }
    }
    if(value==t->closed && normal_gui && !busy &&
       ((t->saw_close && now-t->last_change>=ULTRA_QUIET_MS) ||
        now-t->start>=ULTRA_PROBE_MS || t->full)) {
        t->finished=1; return 1;
    }
    return 0;
}
#endif
