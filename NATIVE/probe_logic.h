/* SPDX-License-Identifier: GPL-2.0-or-later
 * SX60HS 100h. Passive correlation, without key interception or UI changes.
 * All signals except the general Canon menu are unverified on hardware.
 */
#ifndef ULTRA_PROBE_LOGIC_H
#define ULTRA_PROBE_LOGIC_H
#include "func_policy.h"
#define UF_LIMIT 128u
#define UF_DURATION 90000u
#define UF_SAMPLE_MS 30u
#define UF_SETTLE_MS 4000u
#define UF_REC 1u
#define UF_PHOTO 2u
#define UF_NORMAL 4u
#define UF_GENERAL 8u
#define UF_BUSY 16u
#define UF_SET 1u
#define UF_UP 2u
#define UF_DOWN 4u
#define UF_LEFT 8u
#define UF_RIGHT 16u
#define UF_MENU 32u

struct ultra_sample {
    unsigned short state, pending, item, row, group, option;
    unsigned short keys, mode, context;
};
struct ultra_event {unsigned ms; struct ultra_sample s;};
struct ultra_trace {
    struct ultra_event events[UF_LIMIT];
    unsigned count, start, last_sample, last_change, set_time;
    unsigned armed, observed, closed, full, finished, in_cycle;
};
static void ultra_reset(struct ultra_trace *t, unsigned now)
{
    t->count=t->armed=t->observed=t->closed=t->full=t->finished=t->in_cycle=0;
    t->start=t->last_change=t->set_time=now;
    t->last_sample=now-UF_SAMPLE_MS;
}
static int ultra_context(const struct ultra_sample *s)
{
    return s->context==(UF_REC|UF_PHOTO|UF_NORMAL) && !(s->keys & UF_MENU);
}
static int ultra_baseline(const struct ultra_sample *s)
{
    return ultra_context(s) && !s->state && !s->pending;
}
static int ultra_equal(const struct ultra_sample *a, const struct ultra_sample *b)
{
    return a->state==b->state && a->pending==b->pending && a->item==b->item &&
        a->row==b->row && a->group==b->group && a->option==b->option &&
        a->keys==b->keys && a->mode==b->mode && a->context==b->context;
}
static int ultra_due(const struct ultra_trace *t, unsigned now)
{
    return !t->finished && now-t->last_sample>=UF_SAMPLE_MS;
}
/* A SET press by itself proves nothing. Require a previous closed sample,
 * a SET edge and a change in the candidate panel data. Keep the raw trace
 * even if this hypothesis fails so that it can be checked against video. */
static int ultra_tick(struct ultra_trace *t,unsigned now,const struct ultra_sample *s)
{
    const struct ultra_sample *p;
    if (!ultra_due(t,now)) return 0;
    t->last_sample=now;
    p=t->count ? &t->events[t->count-1].s : 0;
    if (!t->full && now-t->start<=UF_DURATION && (!p || !ultra_equal(p,s))) {
        struct ultra_event *event=&t->events[t->count++];
        event->ms=now-t->start;
        event->s=*s;
        t->last_change=now;
        if (!ultra_context(s) || (p && p->mode!=s->mode)) {
            t->armed=t->in_cycle=0;
        } else {
            if (p && ultra_baseline(p) && !(p->keys&UF_SET) && (s->keys&UF_SET)
                    && !t->in_cycle) {
                t->armed=1;
                t->set_time=now;
            }
            if (t->armed && now-t->set_time>1200u) t->armed=0;
            if (t->armed && (s->state&3u) && !(s->state&~3u) && !s->pending &&
                    s->item<35u && s->row<14u && s->group!=65535u) {
                t->armed=0;
                t->in_cycle=1;
                t->observed++;
            }
            if (t->in_cycle && ultra_baseline(s)) {
                t->closed++;
                t->in_cycle=0;
            }
        }
        if (t->count==UF_LIMIT) t->full=1;
    }
    /* A disconnected or unfinished log is never a positive result. */
    if (ultra_baseline(s) && !s->keys &&
        (now-t->start>=UF_DURATION || t->full ||
         (t->closed && now-t->last_change>=UF_SETTLE_MS))) {
        t->finished=1;
        return 1;
    }
    return 0;
}
#endif
