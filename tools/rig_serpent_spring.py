"""Serpente, stadio 1: il cucciolo curioso, seduto su una molla che e' lui stesso. Rimbalza sulla ciambella per spostarsi; per mordere si
comprime nelle spire e scatta; soffia un ricciolo d'aria solo; per piombare si prende la coda in bocca e fa la ruota; se ha paura si tuffa
nelle spire e restano fuori gli occhi e i baffi; quando sviene si srotola come una lingua di Menelik e resta lungo disteso."""

import numpy as np

from rig_float import EVEN
from rig_four import WHEN
from rig_moves import wave
from rig_serpent import Pose, Snake, effect

HIDDEN = ("u1", "u2", "gust", "lip") + tuple(f"lip{k}" for k in range(3, 14))
TIP = (27, 31)
LIP = (150, 205)


def clips(tube, bones, rope, slim):
    k = Snake(tube, bones, neck=1, pin=12, slim=slim, rope=rope, hidden=HIDDEN, curl=28, floor=253.0, blob=[(-37, -8), (-37, 40), (-18, 50), (2, 48), (5, -14), (-18, -17)])
    R = k.rest
    beats = lambda title: dict(s=WHEN[title][0], beats=WHEN[title][1])
    much = lambda name, text: {f"{name}_lungo": text, f"{name}_largo": " ".join(f"{w.split(':')[0]}:{float(w.split(':')[1]) * EVEN:.3f}" for w in text.split())}
    tail = lambda degrees, times, turns, shift=0.0: (degrees, times, turns, shift, TIP)

    # Le pose.
    tall = R.bent((0, 8, -14)).longer(0, 7, 0.22)
    low = R.bent((0, 4, -50), (4, 9, 40)).longer(0, 7, -0.16)
    back = R.bent((0, 4, 26), (3, 9, -52)).longer(0, 7, -0.10)
    ahead = R.bent((0, 8, 34)).longer(0, 7, 0.06)
    shot = R.aimed(0, 9, 26, 3.0).longer(0, 9, -0.12)
    dart = R.aimed(0, 9, 15, 3.0).longer(0, 9, -0.24)
    hoop = k.line([(46, 92), (26, 138), (48, 196), (104, 228), (172, 216), (210, 164), (198, 92), (140, 50), (88, 56)], pack={(16, 25): 0.55})
    party = k.line([(8, 208), (60, 222), (120, 229), (190, 228), (250, 232), (290, 236), (322, 242), (350, 236)], pack={(0, 9): 0.86, (10, 26): 0.36})
    pole = k.line([(86, 38), (78, 72), (84, 108), (98, 142), (100, 176), (112, 206), (138, 224), (172, 228), (206, 220), (236, 200)], pack={(0, 9): 1.0, (10, 14): 0.8, (15, 25): 0.42})

    k.clip("fermo", 4.0, [(0, R)], loop=True, waves=[(2.6, 0.9, 2, 0.0, (0, 9)), tail(7.0, 1.4, 2, 0.2)], fat=lambda t, i: 0.018 * np.sin(2 * np.pi * (t / 2.0 - 0.02 * i)) * (i < 28),
           head="0:0 1.1:0 1.35:-11 2.2:-12 2.45:5 3.2:4 3.6:0 4.0:0", nod=wave(1.0, 0.1, 2), lid="0:0 0.62:0 0.7:1 0.76:1 0.86:0 2.3:0 2.38:1 2.44:1 2.54:0 4.0:0",
           fin=wave(4.0, 0.2, 2), far1=wave(4.0, 0.0, 2), far2=wave(5.0, 0.12, 2), far3=wave(6.0, 0.24, 2), near1=wave(3.0, 0.1, 2), near2=wave(5.0, 0.2, 2), near3=wave(7.0, 0.3, 2), jaw=wave(2.0, 0.2, 2))

    def bounce(title, s, stride, ground, high, press, lean, flight):
        """La molla che rimbalza: a terra la ciambella resta dov'e' (il corpo le passa sopra), in volo torna avanti."""
        half = stride * ground / 2 / 1.0
        c = lambda *p: " ".join(f"{a * s:.3f}:{v}" for a, v in p)
        g = ground
        k.clip(title, s, [(0, R), (g * 0.5 * s, low), (g * s, tall), ((g + 0.45 * (1 - g)) * s, flight), (s, R)], loop=True, lag=0.06 * s,
               shift=c((0, half), (g, -half), (g + 0.5 * (1 - g), 0), (1, half)), lift=c((0, 0), (g, 0), (g + 0.5 * (1 - g), high), (1, 0)),
               squash=c((0, 0.02), (g * 0.5, press), (g, -0.05), (g + 0.3 * (1 - g), -0.12), (0.93, -0.03), (1, 0.02)), slant=c((0, -lean), (g, lean), (g + 0.5 * (1 - g), 0.4 * lean), (1, -lean)),
               waves=[tail(16.0, 0.8, 1, 0.1)], head=c((0, 6), (g * 0.5, 12), (g, -10), (0.7, -4), (1, 6)), jaw=c((0, 0), (g, 8), (0.75, 16), (1, 0)), fin=c((0, 14), (g, -10), (0.8, 18), (1, 14)),
               far1=c((0, -14), (g, 10), (0.7, -20), (1, -14)), near1=c((0, 12), (g, -8), (0.7, 16), (1, 12)), stride=stride)
    bounce("cammina", 0.72, 74.0, 0.42, 13.0, 0.17, 5.0, ahead)
    bounce("corre", 0.50, 150.0, 0.40, 22.0, 0.19, 9.0, ahead)
    bounce("galoppa", 0.42, 372.0, 0.32, 34.0, 0.20, 14.0, R.aimed(0, 8, 40, 3.0).longer(0, 9, 0.10))

    k.clip("morde", **beats("morde"), poses=[(0, R), (0.16, back), (0.33, back.longer(0, 7, -0.14)), (0.45, shot), (0.56, dart), (0.66, shot), (0.86, ahead), (1.0, back.bent((0, 8, 22))), (1.15, R)], lag=0.035,
           squash=".14:.18 .32:.34 .40:-.06 .47:.04 .7:.02 .86:.14 .98:-.05 1.07:.03", slant=".2:-8 .33:-11 .44:9 .7:7 .95:-3", waves=[(".10:0 .2:3 .3:4 .36:0", 1.0, 9, 0.0, (0, 20)), tail(".3:18 .5:30 .9:10", 0.8, 3)],
           head=".16:18 .33:24 .44:-8 .5:14 .7:10 .95:-6", follow=0.2, jaw=".16:-6 .34:0 .41:44 .455:46 .5:-10 .7:-6 .84:0", lid=".2:.45 .36:.4 .42:.1 .48:.75 .66:.5 .84:0",
           fin=".3:-20 .46:34 .8:0", far1=".3:26 .46:-46 .7:-20 .95:10", far2=".32:20 .48:-40 .75:-10 1.0:8", near1=".3:-16 .46:30 .8:0", near2=".32:-10 .48:40 .8:0", near3=".34:-10 .5:46 .85:0")

    # La ruota: morde la coda, fa un giro e atterra di testa, poi si riavvolge.
    k.clip("piomba", **beats("piomba"), poses=[(0, R), (0.18, low), (0.26, low), (0.44, hoop), (0.60, hoop), (0.76, ahead.bent((0, 8, 14))), (0.98, tall), (1.2, R), (1.4, R)], rope=[(0.30, 0.84)], lag=0.02,
           squash=".14:.22 .27:.36 .36:-.04 .62:0 .77:.34 .88:-.10 .98:.12 1.1:-.04 1.22:0", spin="0:0 .28:0 .42:70 .56:235 .68:360 1.4:360", spin_at=(118.0, 138.0), lift=".30:0 .40:40 .50:74 .60:46 .67:10 .70:0 1.4:0", waves=[tail(".7:0 .85:20 1.2:0", 0.8, 3)],
           follow=0.55, head=".16:16 .28:20 .42:0 .68:0 .74:18 .9:-8 1.1:0", jaw=".28:0 .36:30 .42:10 .66:10 .72:36 .82:0", lid=".2:.4 .34:.1 .42:.6 .62:.6 .70:1 .8:.6 .95:0",
           far1=".28:20 .42:-30 .66:-34 .75:30 .95:-8 1.1:0", near1=".28:-10 .42:24 .66:26 .75:-20 .95:6 1.1:0", fin=".28:-14 .45:20 .68:20 .76:-22 .95:0")
    # In ruota la testa segue il cerchio: guarda avanti lungo il giro.

    gulp = lambda start, end: (lambda t, i: 0.24 * np.exp(-((i - np.interp(t, [start, end], [16.0, -1.0])) / 2.2) ** 2) * (start < t < end + 0.03))
    puff = ahead.bent((0, 8, -12)).longer(0, 7, -0.06)
    k.clip("soffia", **beats("soffia"), poses=[(0, R), (0.24, back.longer(0, 7, 0.10)), (0.32, back.longer(0, 7, 0.10)), (0.42, puff.bent((0, 8, 16))), (0.66, puff), (0.9, back.bent((0, 8, 34))), (1.15, R)], lag=0.03,
           fat=gulp(0.02, 0.30), squash=".12:.10 .28:-.07 .38:.14 .6:.08 .85:-.03 1.0:0", slant=".26:-9 .40:7 .66:5 .95:0",
           **much("head", ".10:0 .24:.18 .32:.24 .40:-.05 .6:0"), head=".24:-14 .33:-16 .41:14 .66:10 .95:-3", follow=0.3, jaw=".1:-8 .32:-10 .38:36 .62:30 .78:0", lid=".12:0 .24:.8 .33:.85 .40:.45 .62:.5 .8:0",
           fin=".26:-22 .4:36 .7:10 .9:0", far1=".28:30 .42:-34 .7:-22 .95:6", far2=".3:20 .44:-30 .72:-16 1.0:0", near1=".28:-18 .42:34 .7:20 .95:0", near2=".3:-10 .44:36 .72:20 1.0:0", waves=[tail(".3:20 .5:26 .9:0", 0.8, 3)])
    effect(k.made["soffia"], "gust", bones, 0.35, 0.80, ".34:-6 .42:-70 .55:-98 .8:-132", ".34:134 .42:120 .55:112 .8:102", "0:.2 .35:.25 .43:.95 .52:1.25 .70:1.2 .8:.7", ".34:-30 .5:0 .8:36")

    bow = R.bent((0, 4, 34), (3, 9, 44)).longer(0, 7, 0.10)
    k.clip("posa", **beats("posa"), poses=[(0, R), (0.2, tall), (0.35, bow), (0.62, bow), (0.86, tall), (1.15, R)], lag=0.03, squash=".18:-.06 .34:.10 .42:.03 .5:.08 .6:.04 .85:-.05 1.0:0",
           slant=".2:-4 .35:10 .6:10 .9:0", head=".2:-10 .33:22 .37:30 .44:16 .52:30 .6:20 .85:-6 1.0:0", nod=".33:6 .37:12 .44:2 .52:12 .62:4 .8:0", lid=".28:0 .36:1 .58:1 .7:0", fin=".35:26 .6:20 .9:0",
           waves=[tail(".2:0 .4:26 .7:20 1.0:0", 0.8, 3)], far1=".35:26 .6:20 .9:0", near1=".35:-20 .6:-14 .9:0")

    k.clip("chiama", **beats("chiama"), poses=[(0, R), (0.16, low), (0.32, tall.longer(0, 11, 0.2).bent((0, 6, -14))), (0.86, tall.longer(0, 11, 0.26).bent((0, 6, -18))), (1.0, low), (1.15, tall), (1.3, R)], lag=0.05,
           squash=".14:.22 .30:-.26 .5:-.20 .7:-.25 .86:-.22 .98:.16 1.1:-.04 1.2:0", head=".14:14 .32:-34 .86:-36 1.0:10 1.15:0", jaw=".14:0 .30:40 .42:30 .54:42 .66:30 .78:42 .9:0", lid=".3:.6 .84:.6 .95:0",
           waves=[(".2:0 .35:5 .8:6 .95:0", 1.0, 5, 0.0, (0, 20)), tail(".3:20 .85:26 1.1:0", 0.8, 5)], fin=".3:30 .5:14 .7:32 .9:0", far1=".3:-30 .6:-20 .86:-34 1.05:0", near1=".3:26 .6:16 .86:30 1.05:0")
    effect(k.made["chiama"], "gust", bones, 0.32, 0.92, ".3:50 .46:10 .7:-22 .86:-40", ".32:26 .46:-4 .7:-30 .86:-52", "0:.2 .32:.25 .46:.8 .7:1.15 .84:1.1 .92:.3", ".3:0 .92:-420")

    over = R.bent((22, 28, -86)).longer(22, 28, 0.8)
    k.clip("incita", **beats("incita"), poses=[(0, R), (0.18, low), (0.36, over.bent((0, 1, 0))), (0.5, over), (1.0, over), (1.25, R), (1.5, R)], lag=0.04,
           squash=".18:.20 .3:-.08 .42:.12 .54:-.07 .66:.12 .78:-.07 .9:.10 1.05:-.05 1.2:0", lift=".2:0 .3:14 .42:0 .54:12 .66:0 .78:12 .9:0 1.5:0", waves=[(".3:0 .45:14 .95:14 1.1:0", 0.4, 6, 0.0, (24, 31))],
           head=".18:12 .32:-14 .44:6 .56:-12 .68:6 .8:-12 .95:4 1.2:0", jaw=".3:26 .44:4 .56:26 .68:4 .8:26 .95:0", lid=".3:0 .42:.7 .8:.7 1.0:0", fin=".3:24 .44:-10 .56:24 .68:-10 .8:24 1.0:0")

    k.clip("colpito", 1.0, [(0, R), (0.09, back.bent((0, 8, -26))), (0.24, ahead.bent((0, 8, 16))), (0.42, back), (0.6, ahead.bent((0, 8, -18))), (0.8, R), (1.0, R)], lag=0.10,
           slant=".08:-24 .22:15 .38:-10 .54:6 .7:-3 .85:0", squash=".06:.20 .18:-.12 .3:.12 .44:-.06 .58:.04 .75:0", waves=[(".02:0 .1:9 .4:6 .8:0", 1.2, 5, 0.0, (0, 26)), tail(".1:36 .5:20 .9:0", 0.8, 4)],
           head=".07:-34 .2:20 .36:-12 .54:6 .75:0", follow=0.2, lid=".04:1 .3:1 .5:.5 .8:0", jaw=".06:36 .2:8 .36:20 .55:0", fin=".08:-34 .22:26 .4:-14 .6:0", far1=".08:30 .2:-24 .36:22 .55:0", far2=".12:26 .26:-24 .4:20 .6:0",
           near1=".08:-34 .2:26 .36:-14 .55:0", near2=".12:-24 .26:24 .4:-14 .6:0")

    flat = R.bent((0, 4, -34), (3, 8, 26)).longer(0, 7, -0.36)
    k.clip("schiva", **beats("schiva"), poses=[(0, R), (0.11, flat), (0.26, flat), (0.38, tall), (0.55, R)], lag=0.015, squash=".05:.2 .12:.50 .25:.47 .35:-.16 .45:.06 .53:0", slant=".12:-10 .26:-8 .4:0",
           head=".1:6 .26:4 .36:-10 .48:0", lid=".08:.0 .2:0 .34:.0", far1=".1:-40 .26:-34 .38:26 .5:0", near1=".1:34 .26:30 .38:-22 .5:0", fin=".1:30 .26:26 .38:-20 .5:0")

    k.clip("balza", **beats("balza"), poses=[(0, low), (0.10, tall.longer(0, 11, 0.14)), (0.28, ahead), (0.42, low), (0.54, tall), (0.7, R)], lag=0.04, squash="0:.30 .08:-.22 .2:-.18 .34:-.10 .42:.10 .47:.36 .56:-.10 .64:.03",
           slant="0:0 .1:-10 .3:8 .42:4 .5:0", lift="0:0 .1:8 .24:14 .4:0 .7:0", head="0:10 .1:-14 .3:8 .45:16 .56:-6 .66:0", jaw=".1:24 .4:10 .5:0", waves=[tail(".1:26 .5:20 .68:0", 0.8, 2)], fin=".1:-26 .3:30 .46:-20 .6:0",
           far1=".1:34 .3:-34 .46:26 .6:0", near1=".1:-26 .3:28 .46:-20 .6:0", lid=".4:0 .46:.7 .56:0")

    # Si srotola: la coda parte per prima e il resto le va dietro, piatto; la testa tocca, rimbalza e resta giu' con la lingua fuori.
    fell = dict(lid=".05:0 .14:.5 .24:.2 .36:.9 .46:1 1.0:1", u1_via="0:1 .60:1 .61:0 1.0:0", u2_via="0:1 .60:1 .61:0 1.0:0")
    k.clip("cade", **beats("cade"), lean=0.0, lift=".42:0 .47:3 .56:3 .62:0", poses=[(0, R), (0.10, tall), (0.20, back.bent((0, 8, -20))), (0.66, party), (1.0, party)], rope=[(0.28, 1.0)], lag=0.08, first=31,
           slant=".08:4 .2:-9 .34:6 .5:0", squash=".1:-.08 .3:.12 .5:0 .62:.10 .7:-.03 .78:0", follow=0.0, head=".1:-8 .22:-20 .34:16 .5:4 .62:18 .70:6 .78:14 .84:12 1.0:12", nod=".5:0 .60:5 .68:-3 .76:4 .84:4 1.0:4", jaw=".3:20 .55:14 .64:26 .74:16 1.0:16",
           fin=".3:-20 .55:34 .7:44 1.0:44", far1=".3:20 .55:-24 .66:60 .78:46 1.0:48", far2=".55:-30 .7:46 1.0:40", far3=".7:30 1.0:26", near1=".3:-20 .55:30 .68:-6 1.0:0", near2=".55:40 .72:26 1.0:30", near3=".55:40 .74:54 1.0:56", u1=".6:-20 .72:4 .8:0 1.0:0", u2=".6:-30 .74:14 .84:8 1.0:8", **fell)
    last = {name: float(np.asarray(v)[-1]) for name, v in k.made["cade"]["tracks"].items()}
    hold = lambda name, a, b: f"0:{last.get(name, 0.0):.2f} {a}:{last.get(name, 0.0):.2f} {b}:0"
    k.clip("si_rialza", 1.6, lean=0.0, poses= [(0, party), (0.34, party), (0.78, R.bent((0, 8, 30))), (0.98, tall.longer(0, 11, 0.1)), (1.14, low), (1.3, R), (1.6, R)], rope=[(0, 0.88)], lag=0.16, first=31, follow=0.0,
           squash=".3:0 .4:-.02 .82:.16 .96:-.16 1.1:.12 1.22:-.05 1.32:.02 1.45:0", waves=[(".1:0 .25:4 .4:0", 1.0, 5, 0.0, (0, 20)), tail(".5:0 .7:20 1.2:14 1.5:0", 0.8, 4)],
           head="0:12 .16:12 .24:4 .32:12 .5:-6 .8:18 .96:-16 1.1:10 1.3:0", nod="0:4 .3:4 .6:0", jaw="0:16 .3:16 .45:0 .9:0 1.0:16 1.15:0", lid="0:1 .2:1 .26:.6 .34:1 .5:.5 .62:1 .7:0 .84:.9 .92:0", u1_via="0:0 .44:0 .45:1 1.6:1", u2_via="0:0 .44:0 .45:1 1.6:1",
           u1="0:0 .3:0 .44:-10", u2="0:8 .3:8 .44:-10", **{b: hold(f"{b}.giro", 0.3, 0.8) for b in ("fin", "far1", "far2", "far3", "near1", "near2", "near3")})
    tracks = k.made["si_rialza"]["tracks"]
    assert abs(float(tracks["head.x"][0]) - last["head.x"]) < 1.5

    droop = R.bent((0, 3, 34), (2, 8, 30)).longer(0, 7, -0.10)
    k.clip("stanco", 2.4, [(0, droop), (1.2, droop.bent((0, 8, 7))), (2.4, droop)], loop=True, lag=0.2, squash="0:.12 .5:.17 1.2:.10 1.7:.17 2.4:.12", waves=[tail(4.0, 0.8, 1)], head="0:16 .6:20 1.2:14 1.8:21 2.4:16",
           jaw="0:14 .3:26 .6:14 .9:26 1.2:14 1.5:26 1.8:14 2.1:26 2.4:14", lid="0:.55 1.0:.5 1.2:1 1.5:1 1.7:.55 2.4:.55", u1_via=0.0, u2_via=0.0, u1="0:24 .6:32 1.2:24 1.8:32 2.4:24", u2="0:20 .6:30 1.2:20 1.8:30 2.4:20",
           s28=0.0, fin=26.0, far1=96.0, far2=26.0, far3=6.0, near1=-4.0, near2=26.0, near3=44.0)

    # Dentro la ciambella: la testa scende dietro l'orlo, e restano fuori occhi e baffi.
    dive = R.way.copy()
    dive[:5] = [R.way[5] + v for v in (205.0, 172.0, 118.0, 66.0, 26.0)]
    dive = Pose(dive, np.concatenate([[24.0, 24.0, 26.0, 26.0, 22.0], R.gap[5:]]), R.pin, R.spot)
    shake = wave(1.2, 0.0, 14)
    lips = {"lip_via": 0.0} | {f"lip{i}_via": 0.0 for i in range(3, 14)}
    k.clip("teme", 1.4, [(0, dive), (0.7, dive), (1.4, dive)], loop=True, lag=0.0, squash="0:.08 .35:.11 .7:.08 1.05:.11 1.4:.08", follow=0.0, head_at=([shake, 150.0], "0:187 .5:188 .62:175 .9:175 1.02:190 1.4:187"), head="0:-4 .6:-4 .7:-8 .9:0 1.05:-4 1.4:-4",
           waves=[tail(9.0, 1.6, 7)], lid="0:0 .56:0 .6:.8 .64:0 1.4:0", far1=[wave(3.0, 0.0, 14), 12.0], near1=[wave(3.0, 0.3, 14), -8.0], fin=-10.0, **lips)
    hidden = k.made["teme"]["tracks"]
    for i in range(3, 14):      # l'orlo si muove con le ossa che copia (il suo osso di testa resta attaccato al busto)
        for what in ("x", "y", "giro", "lungo", "largo"):
            if f"s{i}.{what}" in hidden:
                hidden[f"lip{i}.{what}"] = hidden[f"s{i}.{what}"].copy()
        a = np.radians(hidden["body.giro"])
        dx, dy = tube.pivots[i][0] - LIP[0], LIP[1] - tube.pivots[i][1]
        rx, ry = tube.pivots[i][0] - k.root[0], k.root[1] - tube.pivots[i][1]
        g = a + np.radians(hidden["lip.giro"])
        lx, ly = LIP[0] - k.root[0], k.root[1] - LIP[1]
        hidden[f"lip{i}.x"] = hidden[f"s{i}.x"] - (rx * np.cos(a) - ry * np.sin(a)) + (lx * np.cos(a) - ly * np.sin(a) - hidden["lip.x"]) + (dx * np.cos(g) - dy * np.sin(g))
        hidden[f"lip{i}.y"] = hidden[f"s{i}.y"] + (rx * np.sin(a) + ry * np.cos(a)) - (lx * np.sin(a) + ly * np.cos(a) + hidden["lip.y"]) - (dx * np.sin(g) + dy * np.cos(g))
        hidden[f"lip{i}.giro"] = hidden[f"s{i}.giro"] - hidden["lip.giro"]

    k.clip("pronto", 1.2, [(0, back), (0.3, back.longer(0, 7, -0.10)), (0.6, back), (0.9, back.longer(0, 7, -0.10)), (1.2, back)], loop=True, lag=0.06, squash="0:.15 .3:.22 .6:.15 .9:.22 1.2:.15", slant=-5.0, waves=[tail(13.0, 1.8, 6)],
           head="0:14 .3:18 .6:14 .9:18 1.2:14", lid=0.24, jaw=-4.0, fin=wave(5.0, 0.0, 2, -10.0), far1=wave(5.0, 0.0, 2, 14.0), near1=wave(5.0, 0.1, 2, -10.0))

    c = lambda *v: " ".join(f"{t}:{x}" for t, x in zip((".08", ".2", ".32", ".44", ".53", ".6"), v))
    k.clip("esulta", 0.66, [(0, R), (0.08, low), (0.2, tall.longer(0, 11, 0.12)), (0.34, tall.bent((0, 8, -16))), (0.5, low), (0.66, R)], lag=0.03, squash=c(.30, -.24, -.10, .06, .28, -.05), head=c(12, -24, 10, -14, 10, 0),
           jaw=c(0, 36, 30, 34, 10, 0), lid=c(.5, .8, .9, .8, .5, 0), fin=c(-20, 34, -16, 30, -14, 0), waves=[tail(".1:0 .2:34 .45:34 .6:0", 0.8, 3)], far1=c(20, -30, 24, -24, 16, 0), near1=c(-14, 26, -20, 22, -12, 0))
    # Tutto ritto sulla punta della coda, a dondolare.
    k.clip("trionfa", 1.12, [(0, R), (0.09, low), (0.34, pole), (0.74, pole), (1.02, low), (1.12, R)], lag=0.04, rope=[(0.14, 1.0)], lift=".8:0 .92:4 1.02:0 1.12:0", squash=".08:.26 .22:-.12 .34:.04 .5:0 .84:0 1.02:.20 1.08:-.03", slant=".25:0 .40:-9 .56:10 .72:-8 .86:0",
           follow=0.0, head=".08:10 .24:-18 .4:-6 .5:-20 .62:-6 .74:-20 .9:6 1.05:0", jaw=".2:34 .4:22 .5:36 .62:22 .74:36 .9:0", lid=".24:.85 .82:.85 .95:0", fin=".24:34 .36:-10 .48:34 .6:-10 .72:34 .9:0",
           waves=[(".2:0 .34:8 .72:8 .86:0", 0.8, 2.6, 0.0, (0, 11))], far1=".24:-34 .5:-10 .74:-34 .95:10 1.05:0", near1=".24:30 .5:8 .74:30 .95:-8 1.05:0")
    k.clip("sussulta", 0.6, [(0, R), (0.09, back.longer(0, 7, 0.16)), (0.28, back), (0.6, R)], lag=0.05, squash=".07:-.13 .2:.10 .32:.03 .45:0", slant=".08:-12 .28:-7 .55:0", head=".08:-20 .26:-8 .5:0", jaw=".08:22 .3:8 .45:0",
           lid=".1:0 .22:0 .28:1 .34:0", waves=[tail(".08:30 .4:12 .56:0", 0.8, 3)], fin=".08:-30 .3:-14 .52:0", far1=".08:-44 .3:-20 .52:0", near1=".08:34 .3:16 .52:0")
    for title in ("teme", "pronto"):          # si avvolge e si srotola tutto: ci arriva piano, criniera e baffi compresi
        k.made[title]["slow"] = (0.5, [row[0] for row in bones])
    return k.made
