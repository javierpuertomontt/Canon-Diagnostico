/* SPDX-License-Identifier: GPL-2.0-or-later
 * Pure proposal/confirmation rules. Never changes the capture mode.
 * Values are the SX60HS Canon codes, not positions read off the physical dial.
 */
#ifndef ULTRA_FUNC_POLICY_H
#define ULTRA_FUNC_POLICY_H

enum ultra_mode {
    UF_UNKNOWN=0, UF_P=1, UF_TV=2, UF_AV=4, UF_M=8, UF_VIDEO=16, UF_AUTO=32
};
#define UF_PASM (UF_P|UF_TV|UF_AV|UF_M)
#define UF_ALL (UF_PASM|UF_VIDEO|UF_AUTO)
enum ultra_decision {UF_BLOCK, UF_TURN, UF_READY, UF_CONFIRM};
enum ultra_kind {UF_PHOTO_MODE=1, UF_IMAGE_QUALITY, UF_MOVIE_MODE};
struct ultra_choice {
    unsigned kind, allowed, suggested;
};
struct ultra_advice {
    enum ultra_decision result;
    unsigned target;
    const char *message;
};

static unsigned ultra_effective_mode(int code)
{
    /* Some CHDK reports give signed shorts. An unknown property never
       silently becomes P, M or video. C1/C2 can inherit an effective mode. */
    if (code < -32768 || code > 65535) return UF_UNKNOWN;
    switch ((unsigned short)code) {
        case 32768: return UF_AUTO;
        case 32770: return UF_M;
        case 32771: return UF_AV;
        case 32772: return UF_TV;
        case 32773: return UF_P;
        case 2643: case 2650: case 2651: return UF_VIDEO;
        default: return UF_UNKNOWN;
    }
}
static const char *ultra_turn_message(unsigned target)
{
    switch (target) {
        case UF_P: return "Gira la rueda a P";
        case UF_TV: return "Gira la rueda a Tv";
        case UF_AV: return "Gira la rueda a Av";
        case UF_M: return "Gira la rueda a M";
        case UF_VIDEO: return "Gira la rueda a Video";
        case UF_AUTO: return "Gira la rueda a AUTO";
        default: return "Modo sin verificar";
    }
}
/* Called anew on highlight, on a dial change and on a fresh confirmation.
 * Only the caller can implement a feature, after verifying its prerequisites.
 * No active profile is retained on close, playback, or a mode transition. */
static struct ultra_advice ultra_guide(struct ultra_choice c, unsigned mode,
    int in_func, int available, int confirmed)
{
    struct ultra_advice a={UF_BLOCK,0,"Opcion no disponible"};
    if (!in_func || !available || !mode || (mode & (mode-1)) ||
        (mode & ~UF_ALL) || !c.allowed || (c.allowed & ~UF_ALL) ||
        !c.suggested || (c.suggested & (c.suggested-1)) ||
        !(c.suggested & c.allowed)) return a;
    if (c.kind == UF_MOVIE_MODE) {
        if (c.allowed != UF_VIDEO) return a;
    } else if ((c.kind!=UF_PHOTO_MODE && c.kind!=UF_IMAGE_QUALITY) ||
               (c.allowed & UF_VIDEO)) return a;
    if (!(mode & c.allowed)) {
        a.result=UF_TURN;
        a.target=c.suggested;
        a.message=ultra_turn_message(a.target);
    } else {
        a.result=confirmed ? UF_CONFIRM : UF_READY;
        a.message=confirmed ? "Modo compatible" : "Confirma con FUNC./SET";
    }
    return a;
}
#endif
