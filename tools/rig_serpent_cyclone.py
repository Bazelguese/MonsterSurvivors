"""Serpente, stadio 3: il ciclone. Non sta mai fermo: nuota nell'aria e l'onda gli corre dalla testa alla coda. Mordendo affonda la testa e il
corpo le passa sopra come una frusta, fino al colpo di coda; per soffiare si arrotola attorno alla perla e la apre in un tornado solo; per
chiamare sale a spirale con le nuvole che gli girano attorno; vincendo vola in cerchio dietro alla perla; svenendo perde quota girando, le
nuvole si sgonfiano e resta disteso in un'ansa con la criniera sparsa."""

import numpy as np

from rig_float import EVEN
from rig_four import WHEN
from rig_moves import wave
from rig_serpent import Pose, Snake, effect

HIDDEN = ("u1", "u2", "gust", "glow")
SIDES = {"puffA": 0.0, "puffB": 0.35, "puffC": 0.7, "puffR": 0.5, "backA": 0.2, "backB": 0.85, "backC": 0.6}


def clips(tube, bones, puffs, curl, rope, slim):
    k = Snake(tube, bones, neck=1, pin=9, slim=slim, rope=rope, hidden=HIDDEN, curl=curl, floor=252.0, belly=(8, 16), riders=puffs)
    R = k.rest
    beats = lambda title: dict(s=WHEN[title][0], beats=WHEN[title][1])
    even = lambda name, text: {f"{name}_lungo": text, f"{name}_largo": " ".join(f"{w.split(':')[0]}:{float(w.split(':')[1]) * EVEN:.3f}" for w in text.split())}
    neck = lambda degrees, times, turns, shift=0.0: (degrees, times, turns, shift, (0, 12))
    tail = lambda degrees, times, turns, shift=0.0: (degrees, times, turns, shift, (17, 30))
    pack = {(17, 21): 0.72}

    def hair(up, more=0.0, times=2, s0=0.0):
        """La criniera: up = quanto si alza (gradi: verso dietro), in ritardo dalla radice alle punte."""
        return dict(mane1=wave(4.0 + more, s0, times, 0.1 * up), mane2=wave(7.0 + more, s0 + 0.12, times), mane3=wave(10.0 + more, s0 + 0.24, times), lock1=wave(4.0 + more, s0 + 0.08, times, 0.85 * up),
                    lock2=wave(7.0 + more, s0 + 0.2, times, 0.14 * up), lock3=wave(10.0 + more, s0 + 0.32, times, 0.06 * up), lockr=wave(8.0 + more, s0 + 0.24, times, -0.2 * up))

    def beard(text, late=0.03, share=(1.0, -0.8)):
        """I baffi seguono con la stessa riga, il vicino al contrario del lontano."""
        def shifted(much, by):
            return " ".join(f"{max(float(a) + (by if 0 < i < len(text.split()) - 1 else 0), 0):.3f}:{float(b) * much:.1f}" for i, (a, b) in enumerate(w.split(":") for w in text.split()))
        return dict(far1=shifted(share[0], 0), far2=shifted(share[0] * 0.6, late), far3=shifted(share[0] * 0.5, 2 * late), near1=shifted(share[1], 0), near2=shifted(share[1] * 0.6, late), near3=shifted(share[1] * 0.5, 2 * late))

    def mane(text, late=0.03):
        def shifted(much, by):
            return " ".join(f"{max(float(a) + (by if 0 < i < len(text.split()) - 1 else 0), 0):.3f}:{float(b) * much:.1f}" for i, (a, b) in enumerate(w.split(":") for w in text.split()))
        return dict(mane1=shifted(0.45, 0), mane2=shifted(0.35, late), mane3=shifted(0.4, 2 * late), lock1=shifted(1.0, 0), lock2=shifted(0.3, late), lock3=shifted(0.25, 2 * late), lockr=shifted(0.3, 2 * late))

    around = lambda s, times, wide, tall, start, end: {f"{n}_{c}": _orbit(s, times, wide if c == "x" else tall, start, end, SIDES[n] + (0.25 if c == "y" else 0.0)) for n in puffs for c in ("x", "y")}

    k.clip("fermo", 4.0, [(0, R)], loop=True, ground=False, lift=wave(3.0, 0.0, 1, 5.0), waves=[neck(4.5, 0.9, 1), (5.0, 1.0, 1, -0.3, (12, 30))], follow=0.1, head="0:0 1.0:-2 2.0:0 3.0:3 4.0:0", nod=wave(1.6, 0.15, 1), trail=0.10,
           lid="0:0 2.3:0 2.4:1 2.5:1 2.64:0 4.0:0", lidf="0:0 2.3:0 2.4:1 2.5:1 2.64:0 4.0:0", ear=wave(4.0, 0.2, 2), crest1=wave(1.5, 0.1, 1), crest2=wave(3.0, 0.2, 1), far1=wave(6.0, 0.0, 1), far2=wave(8.0, 0.12, 1), far3=wave(10.0, 0.24, 1),
           near1=wave(5.0, 0.1, 1), near2=wave(7.0, 0.22, 1), near3=wave(10.0, 0.34, 1), puff={n: wave(0.04, at, 1, 1.0) for n, at in SIDES.items()}, **hair(8.0, 0.0, 1))

    stroll = k.line([(112, 98), (140, 90), (166, 108), (164, 144), (136, 172), (128, 204), (156, 224), (196, 212), (222, 178), (250, 166), (282, 180), (306, 172)], pack=pack)
    swim = k.line([(76, 128), (108, 116), (142, 130), (164, 164), (192, 190), (228, 186), (252, 156), (280, 138), (312, 150), (340, 164), (368, 156)], pack=pack)
    dash = k.line([(44, 146), (78, 138), (120, 146), (160, 164), (204, 168), (248, 154), (292, 148), (334, 156), (372, 158), (408, 150)], pack=pack)

    def flow(title, s, pose, stride, high, much, times, up, **how):
        k.clip(title, s, [(0, pose)], loop=True, ground=False, lift=wave(high * 0.3, 0.0, 1, high), waves=[(much, times, 1, 0.0, (2, 31))], follow=0.1, stride=stride, trail=0.04, rope=[(0, 9)],
               ear=wave(5.0, 0.2, 1, how.pop("ears", 0.0)), crest1=wave(2.0, 0.1, 1, how.pop("crest", 0.0)), crest2=wave(4.0, 0.2, 1, how.pop("fold", 0.0)), far1=wave(6.0, 0.0, 1, how.pop("whisk", 0.0)), far2=wave(8.0, 0.15, 1), far3=wave(10.0, 0.3, 1),
               near1=wave(5.0, 0.1, 1, how.pop("near", 0.0)), near2=wave(7.0, 0.25, 1), near3=wave(10.0, 0.4, 1), **hair(up, 0.0, 1), **how)
    flow("cammina", 1.4, stroll, 130.0, 16.0, 10.0, 1.3, 30.0, head=wave(3.0, 0.3, 1, 2.0))
    # Da élite: il collo resta alto e fermo, e sotto tutto il corpo serpeggia largo.
    flow("incede", 1.15, stroll, 190.0, 20.0, 15.0, 1.3, 44.0, head=wave(4.0, 0.3, 1, 4.0), whisk=-16.0, near=10.0, crest=8.0, fold=8.0)
    flow("corre", 0.8, swim, 230.0, 22.0, 16.0, 1.5, 62.0, head=wave(4.0, 0.3, 1, 0.0), whisk=-40.0, near=26.0, crest=-8.0, fold=-10.0)
    flow("galoppa", 0.56, dash, 330.0, 40.0, 15.0, 1.7, 84.0, head=wave(4.0, 0.3, 1, -4.0), whisk=-74.0, near=44.0, crest=-16.0, fold=-20.0, ears=-10.0, lid=0.2, lidf=0.2, puff=0.9)

    # Il morso e' tutto il corpo: la testa affonda e la schiena la spinge distesa; poi le spire si richiudono sotto di lei, piano.
    rear = R.bent((0, 6, -26), (5, 14, 26)).longer(0, 13, 0.06).moved(-16, 8)
    dive = k.line([(44, 190), (74, 178), (104, 146), (136, 116), (176, 106), (214, 122), (240, 152), (262, 160), (286, 140), (308, 126)], pack=pack)
    swell = R.bent((0, 6, 20), (5, 14, -16)).moved(14, -2)
    k.clip("morde", **beats("morde"), poses=[(0, R), (0.26, rear), (0.34, rear.bent((0, 6, -6))), (0.46, dive), (0.58, dive.moved(3, 4)), (0.74, swell), (1.0, R.bent((3, 9, 7))), (1.15, R)], rope=[(0.38, 1.0)], lag=0.05, ground=False, lift="0:0 .3:8 .46:2 .6:0 1.15:0", follow=0.0, trail=0.04,
           head=".2:-8 .34:-16 .45:16 .58:14 .74:8 .95:-4 1.15:0", jaw=".22:0 .38:40 .45:44 .49:0 .7:0", lid=".2:.3 .4:0 .47:.7 .7:.5 .9:0", lidf=".2:.3 .4:0 .47:.7 .7:.5 .9:0", ear=".3:16 .46:-26 .7:-10 .95:0", crest1=".3:6 .46:-12 .7:-6 .95:0", crest2=".3:8 .47:-18 .75:-6 1.0:0",
           puff=".3:1.08 .46:.92 .74:1.12 1.0:1", **beard("0:0 .3:18 .45:-60 .62:-30 .78:14 1.0:0 1.15:0"), **mane("0:0 .28:-14 .44:70 .6:50 .76:70 .88:80 1.0:14 1.15:0"))

    # Sale, si rovescia e viene giu' dritto come una colonna d'aria.
    crouch = R.bent((0, 5, 20), (5, 14, -30)).longer(0, 16, -0.12).moved(-6, -4)
    climb = k.line([(96, 40), (124, 32), (148, 52), (142, 92), (118, 124), (122, 162), (150, 184), (152, 220), (128, 246), (134, 276), (160, 290)], pack=pack)
    pillar = k.line([(76, 196), (92, 172), (100, 136), (92, 98), (104, 60), (120, 24), (112, -14), (124, -52), (140, -84), (132, -112)], pack=pack)
    k.clip("piomba", **beats("piomba"), poses=[(0, R), (0.2, crouch), (0.28, crouch.longer(0, 16, -0.04)), (0.47, climb), (0.55, climb), (0.68, pillar), (0.76, pillar.moved(0, 2)), (0.98, stroll.moved(10, 0)), (1.4, R)], rope=[(0.36, 1.22)], lag=0.04, ground=False,
           lift="0:0 .26:-1 .46:72 .55:80 .68:19 .82:25 1.0:14 1.4:0", follow=0.0, trail=0.04, head=".2:6 .28:10 .44:-14 .54:10 .64:52 .72:50 .84:14 1.0:-6 1.2:0", jaw=".5:0 .62:34 .68:40 .76:6 .9:0", lid=".2:.4 .4:0 .66:.4 .71:.9 .84:0", lidf=".2:.4 .4:0 .66:.4 .71:.9 .84:0",
           ear=".3:-10 .46:-20 .66:-28 .76:18 .95:0", crest1=".46:-8 .66:-12 .76:8 .95:0", crest2=".46:-12 .66:-16 .77:14 .95:0", puff=".28:.86 .5:1.0 .66:.8 .73:1.3 .9:1.05 1.2:1", **beard("0:0 .28:12 .46:-24 .64:-62 .74:36 .95:-6 1.4:0"), **mane("0:0 .28:-16 .46:-30 .56:10 .66:92 .76:100 .9:40 1.05:-8 1.4:0"))

    # Si arrotola attorno alla perla; poi si apre di colpo, e davanti sale il tornado.
    ring = k.line([(116, 122), (144, 106), (170, 124), (168, 158), (140, 178), (108, 190), (96, 216), (128, 234), (172, 228), (204, 200), (212, 156), (196, 110), (160, 78)], pack={(17, 21): 0.8})
    burst = k.line([(100, 112), (130, 104), (156, 122), (160, 156), (142, 186), (146, 214), (176, 222), (210, 204), (232, 172), (262, 164), (288, 174)], pack=pack)
    k.clip("soffia", **beats("soffia"), poses=[(0, R), (0.22, ring), (0.33, ring.longer(0, 24, -0.08)), (0.44, burst), (0.68, burst.bent((0, 12, 6))), (1.15, R)], rope=[(0.12, 1.02)], lag=0.04, ground=False, lift="0:0 .3:14 .44:4 .6:8 1.15:0", follow=0.0, trail=0.04,
           head=".18:14 .32:24 .43:-14 .64:-8 .9:2 1.15:0", jaw=".34:0 .42:42 .62:34 .78:0", lid=".12:.6 .24:1 .34:1 .4:0 .5:.3 .8:0", lidf=".12:.6 .24:1 .34:1 .4:0 .5:.3 .8:0", ear=".3:-14 .44:22 .7:6 .95:0", crest1=".3:-6 .44:8 .8:0", crest2=".3:-8 .45:14 .8:0",
           puff=".3:.72 .43:1.28 .6:1.1 .9:1", glow_via="0:1 .06:1 .07:0 .5:0 .51:1 1.15:1", **even("glow", "0:-.5 .07:-.5 .2:.2 .26:0 .34:.8 .42:.2 .5:-.6 1.15:-.6"), **beard("0:0 .3:20 .43:-56 .64:-20 .9:4 1.15:0"), **mane("0:0 .3:-20 .43:66 .62:30 .9:-4 1.15:0"))
    effect(k.made["soffia"], "gust", bones, 0.37, 0.93, ".37:26 .46:4 .62:-22 .93:-60", ".37:210 .44:166 .55:150 .7:146 .84:156 .93:196", ".37:.24 .43:.72 .52:1.08 .66:1.2 .8:1.1 .88:.7 .93:.3", ".37:-8 .47:5 .57:-4 .67:4 .77:-4 .87:3 .93:0")

    # Si china a posare: il corpo gli fa da cornice, la perla brilla.
    bow = k.line([(80, 190), (100, 164), (132, 150), (164, 162), (180, 192), (208, 212), (240, 200), (252, 168), (236, 140), (206, 132)], pack=pack)
    k.clip("posa", **beats("posa"), poses=[(0, R), (0.18, rear), (0.38, bow), (0.64, bow.bent((0, 9, 4))), (1.15, R)], rope=[(0.28, 1.0)], lag=0.06, ground=False, lift="0:0 .2:8 .4:2 .6:4 1.15:0", follow=0.0, head=".18:-8 .36:20 .5:12 .62:18 .9:-4 1.15:0", lid=".28:0 .36:1 .56:1 .7:0", lidf=".28:0 .36:1 .56:1 .7:0",
           ear=".2:8 .38:-12 .62:-6 .9:0", crest2=".2:6 .4:-10 .7:0", puff=".3:1 .44:1.16 .62:1.06 1.0:1", glow_via="0:1 .33:1 .34:0 .74:0 .75:1 1.15:1", **even("glow", "0:-.6 .34:-.5 .46:.3 .6:0 .74:-.6 1.15:-.6"), **beard("0:0 .2:10 .38:-22 .6:10 .85:-6 1.15:0"), **mane("0:0 .2:-12 .4:74 .62:70 .82:30 .95:-4 1.15:0"))

    # Sale avvitandosi: il corpo e' un'elica in piedi, e le nuvole le girano attorno.
    helix = k.line([(104, 40), (134, 34), (164, 56), (156, 88), (118, 106), (88, 130), (104, 160), (146, 172), (168, 198), (142, 224), (108, 236), (92, 262)], pack=pack)
    xileh = k.line([(108, 36), (138, 34), (160, 60), (140, 90), (106, 104), (98, 136), (128, 162), (160, 180), (156, 210), (122, 226), (106, 246), (118, 270)], pack=pack)
    k.clip("chiama", **beats("chiama"), poses=[(0, R), (0.14, crouch), (0.32, helix), (0.50, xileh), (0.68, helix), (0.86, xileh), (1.3, R)], rope=[(0.22, 1.12)], lag=0.05, ground=False, lift="0:0 .14:-1 .34:44 .6:52 .86:50 1.02:42 1.16:14 1.3:0", follow=0.0, trail=0.05, head=".14:8 .32:-22 .5:-14 .68:-22 .86:-16 1.05:4 1.3:0",
           jaw=".14:0 .3:44 .84:38 .95:0", lid=".3:.7 .84:.7 .95:0", lidf=".3:.7 .84:.7 .95:0", ear=".3:20 .84:16 1.05:0", crest1=".3:8 .84:8 1.05:0", crest2=".3:14 .5:6 .68:14 .84:10 1.05:0", puff=".14:.9 .34:1.22 .84:1.22 1.1:1", glow_via="0:1 .22:1 .23:0 .92:0 .93:1 1.3:1",
           **even("glow", "0:-.6 .23:-.5 .36:.6 .48:.2 .6:.8 .72:.3 .84:.7 .92:-.5 1.3:-.5"), **beard("0:0 .3:-34 .48:-10 .66:-40 .84:-16 1.05:6 1.3:0"), **mane("0:0 .14:-14 .32:60 .5:20 .68:64 .86:24 1.05:-6 1.3:0"), **around(1.3, 2, 46.0, 13.0, 0.18, 1.02))

    # Fa scudo: gira attorno a uno spazio vuoto davanti a se' e ruggisce da una parte e dall'altra.
    guard = k.line([(96, 112), (126, 102), (152, 120), (150, 152), (122, 176), (102, 202), (124, 228), (168, 228), (204, 202), (216, 154), (204, 100), (170, 54), (122, 30), (76, 36)], pack={(17, 21): 0.86})
    draug = k.line([(120, 98), (150, 96), (170, 120), (158, 152), (126, 170), (104, 196), (122, 226), (164, 232), (202, 210), (214, 166), (194, 120), (156, 86), (110, 66)], pack={(17, 21): 0.86})
    k.clip("incita", **beats("incita"), poses=[(0, R), (0.24, guard), (0.46, draug), (0.68, guard), (0.90, draug), (1.06, guard), (1.5, R)], rope=[(0.12, 1.34)], lag=0.08, ground=False, lift="0:0 .3:12 1.0:12 1.5:0", follow=0.0, head=".24:14 .46:-16 .68:14 .9:-16 1.06:6 1.3:0 1.5:0", jaw=".2:30 .34:6 .46:36 .57:6 .68:30 .8:6 .9:36 1.05:0",
           lid=".2:.4 .95:.4 1.1:0", lidf=".2:.4 .95:.4 1.1:0", ear=".24:14 .46:-10 .68:14 .9:-10 1.15:0", crest1=".24:5 .46:-5 .68:5 .9:-5 1.15:0", crest2=".25:10 .47:-8 .69:10 .91:-8 1.15:0", puff=".24:1.14 .35:1 .46:1.14 .57:1 .68:1.14 .79:1 .9:1.14 1.2:1",
           **beard("0:0 .24:-24 .46:20 .68:-24 .9:20 1.1:0 1.5:0"), **mane("0:0 .24:30 .46:-6 .68:30 .9:-6 1.1:10 1.5:0"))

    # Il colpo gli corre dentro: prima salta la testa, poi il collo, poi la schiena, e la coda schiocca per ultima.
    bash = R.bent((0, 5, -52), (4, 12, 10)).moved(-14, 4)
    fold = R.bent((0, 6, 34), (5, 14, -30)).longer(0, 13, -0.10).moved(-20, 2)
    k.clip("colpito", 1.0, [(0, R), (0.09, bash), (0.26, fold), (0.44, rear.moved(-8, 0)), (0.64, R.bent((0, 9, 10)).moved(-6, 2)), (1.0, R)], lag=0.14, ground=False, lift="0:0 .1:8 .26:2 .5:6 1.0:0", waves=[(".06:0 .16:17 .4:12 .7:4 .9:0", 1.4, 3.0, 0.0, (8, 31))], follow=0.1, trail=0.07,
           head=".07:-34 .24:22 .42:-10 .62:4 .85:0", jaw=".05:42 .18:8 .32:22 .52:0", lid=".04:1 .32:1 .5:.5 .8:0", lidf=".04:1 .32:1 .5:.5 .8:0", ear=".08:-30 .24:22 .44:-10 .65:0", crest1=".08:-12 .26:8 .5:0", crest2=".1:-18 .28:14 .5:0",
           puff=".08:1.3 .24:.78 .44:1.08 .7:1", **beard("0:0 .09:44 .25:-34 .44:18 .65:-6 1.0:0"), **mane("0:0 .1:-50 .26:44 .44:-18 .66:8 1.0:0"))

    # Il corpo si sfila all'indietro e lascia per un attimo le nuvole dov'era.
    slip = k.line([(150, 70), (180, 66), (204, 86), (208, 120), (194, 152), (202, 184), (232, 196), (262, 180), (282, 150), (308, 142), (330, 152)], pack=pack)
    k.clip("schiva", **beats("schiva"), poses=[(0, R), (0.13, slip), (0.28, slip.moved(-8, 4)), (0.55, R)], rope=[(0.08, 0.45)], lag=0.03, ground=False, lift="0:0 .14:12 .28:14 .55:0", follow=0.0, trail=0.13, head=".12:-12 .26:4 .42:6 .55:0", lid=".1:.5 .3:.4 .45:0", lidf=".1:.5 .3:.4 .45:0", ear=".12:18 .3:-8 .48:0", crest2=".12:12 .3:-6 .48:0",
           puff=".1:.8 .2:.6 .36:.9 .5:1", **beard("0:0 .12:40 .28:12 .42:-10 .55:0"), **mane("0:0 .12:-46 .28:-10 .42:16 .55:0"))

    # Un cerchio stretto all'indietro, come un pesce che si gira.
    hoop = k.line([(128, 52), (158, 48), (182, 70), (176, 104), (148, 124), (124, 146), (128, 176), (160, 186), (196, 172), (220, 144), (236, 112)], pack=pack)
    k.clip("balza", **beats("balza"), poses=[(0, crouch), (0.13, hoop), (0.32, hoop.bent((0, 12, 14))), (0.48, crouch.moved(6, 0)), (0.7, R)], rope=[(0.08, 0.42)], lag=0.05, ground=False, lift="0:-1 .14:34 .28:44 .46:2 .56:6 .7:0", follow=0.0, head="0:10 .12:-18 .3:8 .46:12 .58:-4 .7:0", ear="0:-8 .14:18 .32:-12 .5:8 .65:0", crest2="0:-6 .14:12 .32:-10 .5:6 .65:0",
           lid=".4:0 .47:.6 .56:0", lidf=".4:0 .47:.6 .56:0", puff="0:.85 .16:1.1 .34:1 .48:1.18 .62:1", **beard("0:10 .12:30 .3:-28 .46:16 .6:-4 .7:0"), **mane("0:-14 .12:-40 .3:40 .47:-16 .6:4 .7:0"))

    # Perde quota girando, le nuvole si sgonfiano; resta disteso in un'ansa.
    sink = k.line([(92, 146), (116, 126), (146, 134), (158, 162), (140, 190), (118, 208), (134, 230), (172, 232), (204, 220), (218, 194), (208, 168)], pack=pack)
    lying = k.line([(92, 212), (122, 224), (160, 231), (206, 231), (250, 228), (276, 210), (262, 190), (230, 187), (200, 194), (174, 192)], pack=pack)
    flat = {n: ".3:1 .55:.7 .76:.42 1.0:.36" if n in ("puffA", "puffB", "puffC", "puffR") else ".3:1 .5:.5 .62:.02 1.0:.02" for n in puffs}
    k.clip("cade", **beats("cade"), poses=[(0, R), (0.12, R.bent((0, 6, -16))), (0.40, sink), (0.64, lying), (1.0, lying)], rope=[(0.28, 1.0)], lag=0.06, lean=0.0, ground=False, lift="0:0 .12:10 .3:17 .5:29 .6:19 .7:7 1.0:7", follow=0.0, trail=0.05, head=".12:-14 .3:10 .46:26 .62:14 .7:-3 .78:2 1.0:2", nod="0:0 .56:0 .66:3 .76:2 1.0:2",
           lid=".06:0 .16:.5 .28:.2 .4:1 1.0:1", lidf=".06:0 .16:.5 .28:.2 .4:1 1.0:1", jaw=".1:10 .3:16 .6:26 .72:12 1.0:12", ear=".12:14 .4:22 .66:-24 1.0:-20", crest1=".12:4 .4:8 .68:-20 .8:-16 1.0:-17", crest2=".12:6 .42:12 .7:-24 .82:-18 1.0:-20", hornf="0:0 1.0:0",
           far1=".12:14 .4:-30 .58:-20 .66:-62 .8:-52 1.0:-54", far2=".44:-20 .7:-6 1.0:-8", far3=".74:-12 1.0:-10", near1=".12:-12 .4:26 .66:22 .8:26 1.0:25", near2=".44:16 .7:14 1.0:12", near3=".74:-10 1.0:-8",
           mane1=".12:-10 .4:30 .66:-12 .8:-4 1.0:-6", mane2=".14:-8 .42:18 .7:-16 .84:-8 1.0:-10", mane3=".16:-8 .44:18 .74:-14 .9:-6 1.0:-8", lock1=".12:-14 .4:40 .66:92 .8:80 1.0:82", lock2=".14:-8 .42:20 .7:14 .84:22 1.0:20", lock3=".16:-8 .44:16 .74:24 .9:16 1.0:18", lockr=".44:-10 .7:-30 1.0:-26",
           puff=flat, u1_via="0:1 .62:1 .63:0 1.0:0", u2_via="0:1 .62:1 .63:0 1.0:0", u1=".6:-10 .74:14 1.0:12", u2=".6:-10 .78:18 1.0:16")
    last = {name: float(np.asarray(v)[-1]) for name, v in k.made["cade"]["tracks"].items()}
    hold = lambda name, a, b: f"0:{last.get(name, 0.0):.2f} {a}:{last.get(name, 0.0):.2f} {b}:0"
    k.clip("si_rialza", 1.6, [(0, lying), (0.3, lying), (0.66, sink), (1.0, stroll), (1.24, rear), (1.6, R)], rope=[(0, 1.18)], lag=0.07, lean=0.0, ground=False, lift="0:7 .3:7 .42:18 .54:22 .7:12 1.0:16 1.3:10 1.6:0", follow=0.0, trail=0.05, head="0:2 .2:2 .28:-5 .36:2 .6:22 .9:-6 1.1:-16 1.3:4 1.6:0", nod="0:2 .3:2 .5:0",
           lid="0:1 .24:1 .3:.6 .38:1 .6:.6 .7:1 .8:.2 1.6:0", lidf="0:1 .24:1 .3:.6 .38:1 .6:.6 .7:1 .8:.2 1.6:0", jaw="0:12 .3:12 .5:0 1.04:0 1.12:30 1.3:0", puff={n: ("0:.36 .4:.36" if n in ("puffA", "puffB", "puffC", "puffR") else "0:.02 .5:.02") + " .8:.8 1.12:1.22 1.4:1" for n in puffs}, u1_via="0:0 .46:0 .47:1 1.6:1", u2_via="0:0 .46:0 .47:1 1.6:1", u1="0:12 .3:12 .46:-10", u2="0:16 .3:16 .46:-10",
           **{b: hold(f"{b}.giro", 0.3, 0.9) for b in ("ear", "crest1", "crest2", "far1", "far2", "far3", "near1", "near2", "near3", "mane1", "mane2", "mane3", "lock1", "lock2", "lock3", "lockr")})

    droop = k.line([(96, 150), (116, 126), (146, 116), (174, 130), (184, 162), (198, 192), (232, 206), (270, 206), (306, 210), (330, 204)], pack=pack)
    k.clip("stanco", 2.8, [(0, droop), (1.4, droop.bent((0, 9, 7)).moved(0, -2)), (2.8, droop)], loop=True, ground=False, rope=[(0, 9)], lag=0.25, lift=wave(1.0, 0.0, 2, 2.0), waves=[(3.0, 1.0, 1, 0.0, (3, 30))], follow=0.0, trail=0.2, head="0:22 .7:26 1.4:18 2.1:27 2.8:22", jaw="0:12 .7:4 1.4:12 2.1:4 2.8:12", lid="0:.55 1.2:.5 1.45:1 1.8:1 2.0:.6 2.8:.55",
           lidf="0:.55 1.2:.5 1.45:1 1.8:1 2.0:.6 2.8:.55", ear=wave(3.0, 0.0, 2, -18.0), crest1=-10.0, crest2=-16.0, puff=wave(0.04, 0.0, 2, 0.70), far1=wave(3.0, 0.0, 2, 20.0), far2=6.0, near1=wave(3.0, 0.2, 2, -10.0), near2=-10.0, mane1=wave(2.0, 0.0, 1, -16.0), mane2=wave(3.0, 0.1, 1, -14.0), mane3=-10.0, lock1=wave(2.0, 0.1, 1, -14.0), lock2=wave(3.0, 0.2, 1, -6.0), lock3=0.0)

    ball = k.line([(108, 136), (136, 118), (162, 132), (162, 162), (136, 180), (108, 194), (102, 216), (130, 232), (170, 226), (198, 200), (204, 160), (190, 124), (160, 104)], pack={(17, 21): 0.8})
    k.clip("teme", 1.4, [(0, ball), (0.7, ball.longer(0, 24, -0.05)), (1.4, ball)], loop=True, ground=False, rope=[(0, 9)], lag=0.0, lift=wave(1.0, 0.0, 7, 4.0), follow=0.0, reach=wave(1.4, 0.0, 14), head="0:12 .5:12 .6:0 .95:0 1.05:12 1.4:12", lid="0:0 .52:0 .56:.8 .6:0 1.4:0", lidf="0:0 .52:0 .56:.8 .6:0 1.4:0", jaw=6.0,
           ear=wave(4.0, 0.0, 14, -24.0), crest1=-14.0, crest2=wave(2.0, 0.0, 14, -22.0), puff=wave(0.05, 0.0, 14, 0.8), far1=wave(4.0, 0.0, 14, 20.0), near1=wave(4.0, 0.3, 14, -14.0), mane1=wave(2.0, 0.0, 14, 10.0), mane2=8.0, lock1=wave(2.0, 0.3, 14, 16.0), lock2=6.0)

    # Teso: testa bassa in avanti, il corpo raccolto dietro a molla, la coda che frusta.
    spring = k.line([(92, 136), (118, 122), (146, 132), (152, 162), (134, 186), (146, 214), (180, 214), (194, 184), (182, 152), (200, 128), (228, 128)], pack=pack)
    k.clip("pronto", 1.2, [(0, spring), (0.6, spring.longer(0, 20, 0.05)), (1.2, spring)], loop=True, ground=False, rope=[(0, 9)], lag=0.10, lift=wave(2.0, 0.0, 2, 6.0), waves=[tail(12.0, 1.0, 3)], follow=0.0, head=wave(3.0, 0.1, 2, -2.0), lid=0.3, lidf=0.3, jaw="0:4 .5:4 .58:16 .8:16 .9:4 1.2:4", ear=wave(5.0, 0.0, 3, 12.0), crest1=4.0, crest2=wave(3.0, 0.1, 3, 10.0),
           puff=wave(0.06, 0.0, 2, 1.08), far1=wave(8.0, 0.0, 3, -14.0), far2=wave(8.0, 0.2, 3), near1=wave(7.0, 0.1, 3, 12.0), near2=wave(8.0, 0.3, 3), **hair(30.0, 1.0, 3))

    # Una capriola stretta, tutto intero, con le nuvole che scoppiano di gioia.
    loop = k.line([(92, 164), (120, 180), (152, 174), (174, 148), (176, 112), (156, 84), (122, 74), (88, 86), (70, 114), (76, 146), (98, 150)], pack={(17, 21): 0.9})
    k.clip("esulta", 0.66, [(0, R), (0.16, loop), (0.44, loop), (0.66, R)], rope=[(0.08, 0.56)], lag=0.02, ground=False, spin="0:0 .12:0 .5:-360 .66:-360", spin_at=(124.0, 124.0), lift="0:0 .1:4 .3:34 .52:6 .66:0", lean=1.0, follow=0.0, head=".14:8 .3:-8 .5:6 .66:0", jaw=".1:0 .2:34 .46:28 .58:0", lid=".12:.85 .5:.85 .6:0", lidf=".12:.85 .5:.85 .6:0",
           ear=".14:14 .4:-14 .58:0", crest2=".14:10 .4:-10 .58:0", puff=".12:.9 .3:1.3 .5:1.1 .62:1", **beard("0:0 .14:-20 .34:-44 .5:14 .66:0"), **mane("0:0 .14:20 .32:62 .5:-14 .66:0"))
    # Il giro della vittoria: insegue la perla in un cerchio grande.
    chase = k.line([(76, 178), (108, 198), (150, 196), (188, 172), (208, 132), (198, 88), (166, 56), (124, 46), (84, 60), (60, 92), (56, 126)], pack={(17, 21): 0.9})
    k.clip("trionfa", 1.12, [(0, R), (0.16, chase), (0.90, chase), (1.12, R)], rope=[(0.08, 1.04)], lag=0.03, ground=False, spin="0:0 .1:0 .3:-70 .74:-300 .92:-360 1.12:-360", spin_at=(136.0, 122.0), lift="0:0 .16:14 .3:34 .74:34 .92:8 1.12:0", waves=[(".16:0 .3:9 .76:9 .9:0", 1.6, 2.0, 0.0, (4, 28))], follow=0.0, head=".14:4 .3:10 .74:10 .92:-8 1.05:0",
           jaw=".18:0 .28:36 .72:30 .88:0", lid=".2:.8 .84:.8 .95:0", lidf=".2:.8 .84:.8 .95:0", pearl_x="0:0 .14:0 .28:40 .74:40 .9:0 1.12:0", pearl_y="0:0 .14:0 .28:18 .74:18 .9:0 1.12:0", glow_via="0:1 .13:1 .14:0 .92:0 .93:1 1.12:1", **even("glow", "0:-.5 .14:-.4 .28:.5 .5:.2 .74:.5 .92:-.5 1.12:-.5"),
           ear=wave(8.0, 0.0, 3), crest2=".2:-10 .74:-10 .95:0", puff=".14:1 .3:1.2 .74:1.2 .95:1", **beard("0:0 .2:-30 .4:-50 .72:-44 .92:12 1.12:0"), **mane("0:0 .2:40 .4:66 .72:66 .9:70 1.02:8 1.12:0"))

    k.clip("sussulta", 0.6, [(0, R), (0.09, R.bent((0, 6, -20), (5, 14, 12)).longer(0, 13, 0.10).moved(-8, 6)), (0.26, fold.moved(8, 0)), (0.6, R)], lag=0.05, ground=False, lift="0:0 .09:16 .28:6 .6:0", follow=0.0, trail=0.05, head=".08:-16 .26:4 .5:0", jaw=".08:26 .3:4 .45:0", lid=".12:0 .22:0 .28:1 .34:0", lidf=".12:0 .22:0 .28:1 .34:0",
           ear=".08:30 .3:10 .52:0", crest1=".08:10 .3:4 .5:0", crest2=".08:20 .3:8 .52:0", puff=".05:1 .1:1.42 .24:1.2 .5:1", **beard("0:0 .08:-40 .26:-14 .44:8 .6:0"), **mane("0:0 .08:46 .26:18 .46:-6 .6:0"))
    for title in ("teme", "pronto"):          # si avvolge e si srotola tutto: ci arriva piano, criniera e baffi compresi
        k.made[title]["slow"] = (0.75, [row[0] for row in bones])
    return k.made


def _orbit(s, times, much, start, end, phase):
    """Una nuvola gira attorno al corpo da start a end: avanti e indietro, e poco in su e in giu'."""
    n = int(round(s * 60)) + 1
    t = np.linspace(0, s, n)
    on = np.clip((t - start) / 0.14, 0, 1) * np.clip((end - t) / 0.14, 0, 1)
    on = on * on * (3 - 2 * on)
    return " ".join(f"{a:.4f}:{much * b * np.sin(2 * np.pi * (times * a / s + phase)):.2f}" for a, b in zip(t, on))
