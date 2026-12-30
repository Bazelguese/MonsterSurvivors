"""Rana pescatrice, stadio 1: un pescatore ingenuo, che abbocca alla sua stessa lucina. La fa dondolare per attirare gli altri e finisce lui a
seguirla con gli occhi. Colpisce lanciando la lenza (tutta indietro, poi una frustata in avanti con la goccia che scoppia); piomba con una
capriola a mazza ferrata; lancia caricando la goccia finche' scocca; posa la goccia a terra come un'esca e la strappa via; chiama
facendosi faro; se ha paura spegne la luce e ci si nasconde sotto. Quando sviene resta a pancia all'aria e la lenza cade per ultima."""

import numpy as np

from rig_angler import GONE, bring, flicker, lights, with_the_head
from rig_float import EVEN, afloat, lay_down, off_ground, stride
from rig_four import TAU, book, curve, layers, rise
from rig_moves import wave

LIMP_1 = [-10, -5, 8, 16, 12, 6, 12]      # la lenza stesa a terra con una gobba in mezzo, contata dal terreno
# Il dorso, che nel disegno sta sotto l'antenna: a pancia all'aria e' quello che tocca terra.
BACK = [((x, y), "body") for x, y in ((60, 126), (74, 120), (88, 117), (103, 117), (117, 120), (130, 126), (145, 138))]


def clips(r, rod, bones, picture):
    made, write = book(r)

    def lamp(clip, off="0:0", lit="0:0", glint=0.0, bolt=0.0, fat=1.0, turn=0.0):
        """Le luci: off, lit = quando la goccia e' spenta o abbagliante; glint, bolt = quanto si vedono luccichio e fulmine (0 = niente)."""
        s, loop, t = clip["seconds"], clip["loop"], clip["tracks"]
        dark = lights(s, off, loop)
        for k in "89":
            t[f"show_off{k}.lungo"] = dark
            t[f"show_lit{k}.lungo"] = lights(s, lit, loop) * (1 - dark)
        size = np.clip(curve(s, glint, loop), 0, None)
        t["glint.lungo"] = flicker(np.maximum(size - 1, GONE), 0.0, 0.1, -0.07, 0.04)
        t["glint.largo"] = EVEN * t["glint.lungo"]
        t["glint.giro"] = curve(s, turn, loop)
        long = np.clip(curve(s, bolt, loop), 0, None)
        t["bolt.lungo"] = np.maximum(long - 1, GONE)
        wide = np.where(long > 0.02, np.clip(long * 1.6, 0, 1) * fat, 0.0)
        t["bolt.largo"] = flicker(np.maximum(wide - 1, GONE), 0.0, -0.45, 0.2, -0.2) + 0.4 * t["bolt.lungo"]

    def thin_lids(clip):
        """Palpebre e bocca chiuse a zero restano un filo: li' si stringono anche di lato, e spariscono."""
        for name in ("lid_near", "lid_far", "lid_gape"):
            clip["tracks"][f"{name}.largo"] = np.where(np.asarray(clip["tracks"][f"{name}.lungo"], float) < 0.16, -0.99, 0.0)
        shut = np.asarray(clip["tracks"]["lid_far.lungo"], float)      # l'occhio lontano, chiudendosi, rientra: senno' la palpebra sporge come un bernoccolo
        far = clip["tracks"].get("eye_far.x", np.zeros(len(shut)))
        clip["tracks"]["eye_far.x"] = far - 6.0 * np.clip(shut * 2, 0, 1)

    def do(title, s=None, loop=False, line=(), tilt=False, sway=None, lag=None, gape=0.0, light=None, more=(), **how):
        turn = how.get("roll") if tilt else None
        write(title, s, loop, **layers(how, *more))
        clip = made[title]
        s, t = clip["seconds"], clip["tracks"]
        for name, values in rod.to(s, line or [(0, None)], loop, turn, lag, sway).items():
            t[f"{name}.giro"] = values
        t["lid_gape.lungo"] = np.clip(curve(s, gape, loop), 0, 1)
        thin_lids(clip)
        lamp(clip, **(light or {}))

    swing = lambda much, times=1, late=0.09: lambda u, k: much * (k + 1) / 7 * np.sin(TAU * (times * u - late * k))

    # Fermo: galleggia e pesca. La goccia dondola, gli si avvicina al muso: lui la guarda, si sporge incantato, apre la bocca... e lei scappa su.
    do("fermo", 5.2, loop=True, y="0:0 .9:3 1.7:0 3.0:7 3.45:-5 4.2:2 5.2:0", x="0:0 1.6:0 2.6:4 3.2:7 3.5:-3 4.1:1 5.2:0", roll="0:0 1.1:-2 2.0:1 2.8:-5 3.2:-7 3.5:4 4.0:-1 5.2:0",
       line=[(0, None), (1.1, [24, 36, 62, 108, 146, 200, 240]), (2.2, [38, 54, 86, 134, 176, 226, 262]), (3.2, [44, 64, 98, 148, 190, 236, 268]), (3.5, [18, 28, 50, 90, 124, 170, 214]), (4.0, [32, 46, 76, 124, 164, 220, 258])], sway=swing(5.0, 2), lag=0.04,
       tail=wave(9.0, 0.1, 4), fin=wave(12.0, 0.0, 4, -3.0), fin2=wave(9.0, 0.18, 4), finfar=wave(12.0, 0.4, 4), dorsal=wave(4.0, 0.2, 2), up=wave(4.0, 0.3, 4), low=wave(-4.0, 0.3, 4),
       pupil_x="0:0 1.4:0 1.7:2.4 3.2:2.4 3.42:0 4.4:1 5.2:0", pupil_y="0:0 1.4:1 1.7:3 3.0:1.4 3.42:3.2 4.4:1 5.2:0", eye_far_x="0:0 1.7:1.4 3.2:1.4 3.5:0 5.2:0", gape="0:0 2.4:0 3.0:.6 3.25:.75 3.42:0 5.2:0",
       lid="0:0 .7:0 .77:1 .88:0 3.42:0 3.52:1 3.66:0 5.2:0", light=dict(lit="0:0 2.0:1 2.06:0 2.5:1 2.62:0 3.0:1 3.42:0 5.2:0", glint="0:0 1.9:0 2.05:.3 2.3:.1 2.55:.5 2.75:.25 3.1:.62 3.42:0 5.2:0"))
    # Cammina: l'asino e la carota. La goccia gli balla davanti al naso, e a ogni spinta di coda prova a raggiungerla.
    do("cammina", 1.3, loop=True, y=wave(3.0, 0.1, 2), x=wave(2.5, 0.3, 2), roll=wave(4.0, 0.0, 1, 2.0), line=[(0, [40, 58, 92, 140, 184, 232, 264]), (0.65, [34, 50, 82, 128, 170, 220, 256])], sway=swing(9.0, 1), lag=0.03,
       snout=wave(4.0, 0.55, 2), tail=wave(26.0, 0.1, 2), up=wave(8.0, 0.35, 2), low=wave(8.0, 0.35, 2), fin=wave(20.0, 0.0, 2, -10.0), fin2=wave(13.0, 0.2, 2), finfar=wave(18.0, 0.5, 2), dorsal=wave(5.0, 0.2, 2), pupil_x=1.8, pupil_y=wave(0.8, 0.0, 1, 2.0), eye_far_x=1.0, lid="0:0 .8:0 .86:1 .96:0 1.3:0", light=dict(glint=wave(0.05, 0, 2, 0.12)))
    # Corre: la insegue davvero, a bocca aperta; lei gli sfugge un attimo prima, due volte per giro.
    do("corre", 0.84, loop=True, x="0:0 .16:7 .36:-4 .58:9 .74:-3 .84:0", y=wave(4.0, 0.15, 2), roll="0:6 .16:-2 .36:11 .58:-3 .74:10 .84:6", line=[(0, [66, 82, 112, 150, 184, 222, 250]), (0.2, [84, 104, 134, 172, 204, 238, 262]), (0.42, [62, 78, 104, 140, 172, 210, 238]), (0.64, [86, 106, 138, 176, 208, 242, 266])], lag=0.02,
       snout=wave(5.0, 0.45, 2), tail=wave(30.0, 0.0, 2), up=wave(11.0, 0.25, 2), low=wave(11.0, 0.25, 2), fin=wave(24.0, 0.0, 2, -30.0), fin2=wave(12.0, 0.2, 2, -8.0), finfar=wave(20.0, 0.5, 2, -16.0), dorsal=wave(6.0, 0.2, 2, -8.0), gape="0:.2 .15:1 .3:.15 .56:1 .72:.15 .84:.2", pupil_x=2.2, pupil_y=1.5, eye_far_x=1.0, light=dict(glint=wave(0.08, 0, 2, 0.2)))
    # Galoppa: un siluro. Pinne chiuse, lenza stesa dietro come una bandiera, la coda frulla.
    do("galoppa", 0.6, loop=True, x=wave(2.0, 0.0, 3), y=wave(6.0, 0.1, 1), roll=wave(5.0, 0.35, 1, 6.0), squash=wave(0.03, 0.2, 3, 0.09), line=[(0, [40, 26, 14, 6, 0, -6, -14])], sway=lambda u, k: 13.0 * (0.35 + k / 7) * np.sin(TAU * (2 * u - 0.13 * k)), lag=0.0,
       snout=wave(3.0, 0.45, 3), tail=wave(30.0, 0.0, 3), up=wave(12.0, 0.2, 3, -6.0), low=wave(12.0, 0.2, 3, 6.0), fin=wave(8.0, 0.0, 3, 46.0), fin2=wave(6.0, 0.2, 3, 12.0), finfar=wave(8.0, 0.3, 3, 34.0), dorsal=-20.0, gape=wave(0.1, 0.0, 1, 0.25), pupil_x=2.0, light=dict(glint=wave(0.05, 0, 3, 0.2)))
    # Colpisce: la canna da pesca. Si impenna e porta la lenza tutta dietro la schiena, trattiene; poi la frusta in avanti e la goccia scoppia addosso a chi ha davanti. La riavvolge.
    do("morde", x=".1:4 .3:-20 .36:-22 .46:8 .6:5 .8:-4 1.0:0", y=".1:-4 .3:9 .36:10 .46:-3 .6:2 .8:3 1.0:0", roll=".1:7 .3:-27 .36:-30 .46:21 .58:14 .78:-6 1.0:0", squash=".1:.06 .3:-.06 .45:.1 .56:0",
       line=[(0.1, [40, 58, 92, 140, 184, 232, 264]), (0.27, [74, 60, 38, 14, -6, -22, -36]), (0.335, [80, 62, 36, 8, -16, -34, -50]), (0.41, [70, 100, 150, 200, 240, 262, 272]), (0.52, [76, 108, 160, 212, 252, 274, 284]), (0.68, [86, 116, 160, 212, 252, 280, 296]), (0.84, [30, 42, 66, 104, 140, 192, 232])], lag=0.012,
       tail=".12:-14 .3:26 .36:30 .46:-34 .6:18 .78:-8 1.0:0", up=".3:14 .46:-20 .6:8 .8:0", low=".3:14 .46:-20 .6:8 .8:0", fin=".12:14 .3:-46 .36:-50 .47:44 .62:10 .85:0", fin2=".3:-16 .47:24 .7:0", finfar=".3:-34 .47:30 .7:0", dorsal=".3:14 .46:-16 .7:0",
       pupil_x=".1:0 .3:-1 .46:2.6 .75:2.4 1.0:0", pupil_y=".1:0 .3:3.2 .46:0 1.0:0", gape=".26:0 .34:.35 .44:1 .66:.8 .82:0", lid=".3:.0 .34:.3 .42:0 .48:.55 .56:0", light=dict(lit=".3:1 .36:0 .4:1 .64:0", glint=".2:.1 .34:.5 .42:.55 .465:1.75 .56:1.2 .7:.15 .8:0", turn=".4:0 .7:40 1.15:40"))
    # Piomba: la mazza ferrata. Si arrotola, salta in avanti in capriola con la lenza tesa in fuori che gira con lui, e picchia la goccia a terra davanti a se'.
    do("piomba", y=".12:-8 .22:-9 .34:22 .5:50 .58:46 .68:-3 .76:-6 .9:10 1.04:-2 1.2:0", x=".22:-10 .5:0 .68:4 .9:0 1.2:0", roll="0:0 .22:-16 .3:-10 .5:190 .62:352 .68:392 .76:386 .94:350 1.08:364 1.22:360 1.4:360", squash=".12:.1 .22:.14 .34:-.08 .62:-.05 .7:.2 .82:-.06 .95:0",
       line=[(0.2, [60, 96, 146, 204, 262, 310, 344]), (0.36, [88, 84, 78, 70, 62, 54, 46]), (0.52, [92, 88, 84, 80, 76, 72, 66]), (0.65, [58, 82, 124, 172, 214, 242, 256]), (0.78, [64, 90, 134, 184, 226, 254, 268]), (0.95, [22, 28, 48, 90, 132, 190, 236]), (1.1, [32, 46, 76, 122, 160, 214, 252])], lag=0.006,
       tail=".22:24 .34:-26 .6:-18 .7:30 .86:-14 1.05:6 1.25:0", up=".22:10 .4:-14 .7:16 .9:0", low=".22:10 .4:-14 .7:16 .9:0", fin=".22:34 .4:-40 .62:-30 .72:36 .95:-8 1.15:0", fin2=".4:-14 .72:16 .95:0", finfar=".22:-20 .4:26 .72:-26 1.0:0", pupil_x=".2:2 1.2:0", lid=".2:.4 .32:0 .64:0 .69:1 .78:1 .86:0", gape=".3:0 .4:.8 .62:1 .7:.3 .9:0",
       light=dict(lit=".34:1 .84:0", glint=".2:.2 .4:.6 .62:.7 .69:1.9 .78:1.1 .95:.1 1.05:0", turn=".3:0 .8:60 1.4:60"))
    # Lancia: si tira la goccia sopra la testa e la carica, gonfio e a occhi stretti; poi la punta in avanti e il fulmine parte tutto da una parte, e lui rincula.
    do("soffia", x=".12:-3 .24:-9 .32:-10 .37:-24 .5:-20 .7:-4 .9:0", y=".12:-4 .28:4 .36:8 .5:6 .75:-2 .95:0", roll=".12:4 .26:12 .32:13 .37:-15 .52:-13 .7:4 .95:0", puff=".1:0 .28:.11 .33:.13 .38:-.05 .55:0",
       line=[(0.14, [42, 66, 106, 160, 214, 262, 296]), (0.26, [44, 78, 130, 192, 250, 300, 336]), (0.32, [42, 78, 132, 196, 256, 306, 342]), (0.35, [2, 0, 38, 106, 186, 222, 194]), (0.43, [2, 0, 38, 104, 180, 206, 174]), (0.52, [6, 4, 44, 108, 184, 212, 182]), (0.68, [40, 58, 94, 150, 204, 250, 280]), (0.84, [22, 32, 56, 100, 140, 196, 238])], lag=0.004,
       tail=".24:22 .32:24 .38:-30 .5:14 .7:-6 .9:0", up=".3:10 .38:-16 .55:0", low=".3:10 .38:-16 .55:0", fin=".26:26 .32:30 .38:-42 .52:-30 .75:6 .95:0", fin2=".3:12 .38:-18 .6:0", finfar=".28:-18 .38:30 .6:0", pupil_x=".14:1 .3:1.4 .38:2.6 .7:2 .95:0", pupil_y=".14:3.2 .32:3.2 .37:1 .95:0",
       lid=".16:0 .26:.4 .33:.45 .36:0 .55:0 .62:1 .7:0", gape=".32:0 .36:1 .5:.9 .62:.2 .75:0", light=dict(lit=".16:1 .54:0", off=".56:1 .78:0", glint=".12:.1 .2:.5 .3:1.25 .335:1.35 .36:1.0 .5:.8 .54:0", fat=1.7, bolt=".33:0 .355:1.2 .47:1.25 .53:0", turn=".1:0 .5:80 1.15:80"))
    # Posa: cala l'esca fino a terra, la appoggia piano, due colpetti; poi se la strappa via spenta (la luce e' rimasta la') e guarda se abboccano.
    do("posa", x=".14:-3 .34:8 .5:9 .62:-9 .8:-3 1.0:0", y=".14:4 .34:-3 .42:0 .5:-4 .62:8 .8:2 1.0:0", roll=".14:-5 .34:15 .42:11 .5:17 .62:-10 .78:3 1.0:0",
       line=[(0.14, [40, 60, 96, 142, 182, 226, 256]), (0.33, [104, 128, 160, 198, 232, 254, 262]), (0.42, [96, 120, 152, 190, 226, 250, 262]), (0.49, [106, 130, 162, 200, 234, 256, 264]), (0.62, [18, 20, 34, 70, 110, 160, 206]), (0.8, [36, 52, 84, 130, 170, 222, 256])], lag=0.008,
       tail=".14:-10 .34:16 .5:20 .62:-24 .8:8 1.0:0", up=".5:8 .62:-12 .85:0", low=".5:8 .62:-12 .85:0", fin=".2:-20 .34:16 .5:20 .62:-34 .82:8 1.0:0", fin2=".5:8 .62:-14 .85:0", finfar=".34:-16 .62:26 .85:0", pupil_x=".1:0 .24:2.4 .9:2.4 1.05:0", pupil_y=".1:0 .24:-.8 .9:-.8 1.05:0", lid=".52:0 .6:.6 .68:0 .86:0 .92:1 1.0:0", gape=".5:0 .6:.6 .8:.2 .95:0",
       light=dict(lit=".2:1 .56:0", off=".58:1 .96:0", glint=".18:0 .3:.5 .36:1.0 .43:.7 .5:1.4 .56:.9 .585:0 .96:0 1.0:.4 1.1:0"))
    # Chiama: il faro. Si mette col muso al cielo, tende la lenza dritta in su e lampeggia tre volte; al terzo il fulmine sale.
    do("chiama", y=".12:-8 .3:14 .42:4 .54:18 .66:7 .76:24 .88:22 1.0:-3 1.2:0", x=".12:3 .3:-6 .84:-7 1.05:2 1.2:0", roll=".12:9 .28:-38 .42:-20 .54:-42 .66:-22 .76:-48 .88:-46 1.0:6 1.18:0", squash=".12:.09 .3:-.06 .84:-.07 .98:.06 1.12:0", tilt=True,
       line=[(0.12, [44, 70, 110, 160, 206, 250, 276]), (0.28, [14, 34, 84, 132, 146, 118, 92]), (0.62, [20, 38, 84, 128, 140, 112, 86]), (0.84, [30, 46, 86, 124, 134, 106, 80]), (1.0, [44, 48, 70, 112, 156, 214, 258])], sway=lambda u, k: 3.0 * k / 7 * np.sin(TAU * 7 * u) * (0.2 < u < 0.7), lag=0.01,
       tail=".12:-16 .3:24 .42:4 .54:26 .66:6 .78:26 .9:-14 1.1:0", up=".3:10 .5:-6 .7:8 .9:0", low=".3:10 .5:-6 .7:8 .9:0", fin=".12:20 .28:-44 .42:-14 .54:-46 .66:-14 .8:-50 1.0:12 1.2:0", fin2=".3:-14 .54:-14 .8:-14 1.0:0", finfar=".28:36 .42:10 .54:36 .66:10 .8:40 1.0:0", pupil_y=".1:0 .25:3.2 .95:3.2 1.1:0", eye_far_y=".25:1.5 .95:1.5 1.1:0", gape=".26:0 .34:.7 .46:.2 .54:.8 .64:.2 .72:1 .88:1 1.0:0",
       light=dict(lit=".3:1 .4:0 .5:1 .6:0 .7:1 .92:0", glint=".28:0 .34:1.1 .42:.15 .54:1.4 .62:.2 .72:1.7 .88:1.5 .95:.1 1.05:0", bolt=".7:0 .73:.95 .86:.95 .91:0", turn=".28:0 .9:90 1.3:90"))
    # Incita: fa il tifo con la lucina, come un bastone da maggiorette: di qua, di la', di qua, e su.
    do("incita", y=".12:-5 .22:9 .36:-6 .48:10 .62:-6 .76:10 .9:-8 1.02:16 1.2:8 1.36:-2 1.5:0", x=".22:7 .48:-7 .76:8 1.02:0 1.5:0", roll=".12:-6 .22:13 .36:0 .48:-15 .62:0 .76:15 .9:6 1.02:-16 1.2:-10 1.36:3 1.5:0", squash=".12:.07 .22:-.04 .36:.08 .48:-.04 .62:.08 .76:-.04 .9:.11 1.02:-.07 1.25:0",
       line=[(0.22, [62, 92, 128, 162, 186, 208, 222]), (0.48, [36, 30, 30, 38, 48, 58, 66]), (0.76, [66, 98, 136, 170, 194, 214, 228]), (0.9, [40, 72, 118, 172, 224, 268, 296]), (1.04, [84, 88, 92, 94, 94, 92, 88]), (1.22, [70, 78, 92, 112, 130, 146, 158])], lag=0.014,
       tail=".12:-14 .22:22 .36:0 .48:-24 .62:0 .76:24 .9:-16 1.02:20 1.2:-8 1.4:0", up=".22:8 .48:-8 .76:8 1.02:-8 1.3:0", low=".22:8 .48:-8 .76:8 1.02:-8 1.3:0", fin=".12:16 .22:-34 .36:12 .48:-36 .62:12 .76:-36 .9:18 1.02:-52 1.2:-30 1.4:0", fin2=".22:-10 .48:-10 .76:-10 1.02:-16 1.4:0", finfar=".12:-12 .22:26 .36:-10 .48:26 .62:-10 .76:26 1.02:40 1.2:20 1.4:0",
       pupil_x=".22:2.4 .48:-1 .76:2.4 1.02:1 1.4:0", pupil_y=".22:2 .48:3 .76:2 1.02:3.4 1.2:3 1.4:0", gape=".14:0 .22:.8 .36:.2 .48:.8 .62:.2 .76:.8 .9:.1 1.02:1 1.24:.7 1.4:0", lid=".84:0 .9:.9 .98:0 1.3:0 1.36:1 1.44:0", light=dict(lit=".18:1 .28:0 .44:1 .54:0 .72:1 .82:0 .98:1 1.26:0", glint=".14:.1 .22:.8 .34:.15 .48:.8 .62:.15 .76:.9 .9:.2 1.02:1.7 1.2:.9 1.36:0", turn="0:0 1.1:120 1.5:120"))
    # Colpito: la botta lo spinge via e la lenza resta indietro; poi la goccia torna come un pendolo e gliene da' un'altra in fronte.
    do("colpito", 0.95, x=".05:-10 .13:-26 .3:-14 .46:-10 .53:-15 .66:-4 .85:0", y=".06:4 .15:7 .3:-3 .46:0 .53:-10 .66:2 .82:0", roll=".05:-10 .14:-34 .3:10 .45:-6 .53:15 .66:-5 .82:0", squash=".04:-.1 .1:-.16 .2:.06 .45:0 .52:.14 .62:-.04 .76:0", snout_lungo=".04:-.16 .12:.05 .24:0",
       line=[(0.1, [70, 104, 142, 172, 192, 208, 220]), (0.28, [14, 6, 10, 34, 62, 92, 120]), (0.5, [54, 102, 166, 236, 296, 338, 360]), (0.62, [40, 70, 120, 176, 220, 256, 280]), (0.78, [22, 32, 58, 102, 142, 198, 238])], lag=0.012,
       tail=".06:20 .15:-34 .3:22 .46:-6 .54:18 .7:-8 .88:0", up=".08:14 .2:-16 .36:6 .5:0", low=".08:14 .2:-16 .36:6 .5:0", fin=".05:-30 .14:46 .3:-20 .5:10 .56:-30 .74:6 .9:0", fin2=".08:-16 .2:18 .4:0", finfar=".05:26 .16:-30 .34:10 .55:20 .8:0", lid=".03:1 .2:1 .26:.1 .47:.1 .5:1 .7:1 .8:0", gape=".04:.8 .16:.3 .3:0 .5:0 .54:.7 .7:.1 .85:0", light=dict(off=".05:1 .14:0 .2:1 .24:0", lit=".5:1 .56:0", glint=".48:0 .52:.9 .6:.3 .7:0"))
    # Schiva: spegne la luce e ci passa sotto: giu' di pancia e indietro, la lenza che gli scorre piatta sopra.
    do("schiva", x=".05:5 .14:-24 .3:-27 .42:-8 .52:0", y=".05:5 .14:-9 .3:-8 .42:5 .52:0", roll=".05:-8 .14:20 .28:15 .42:-9 .52:0", squash=".05:-.06 .13:.24 .3:.2 .42:-.06 .52:0",
       line=[(0.06, [52, 74, 108, 150, 188, 232, 262]), (0.16, [10, 8, 14, 18, 14, 8, 0]), (0.3, [8, 4, 6, 10, 10, 10, 14]), (0.42, [36, 48, 76, 116, 150, 200, 240])], lag=0.008, tail=".05:-16 .14:30 .24:-10 .32:16 .42:-10 .52:0", up=".14:12 .3:-6 .45:0", low=".14:12 .3:-6 .45:0", fin=".06:-20 .14:58 .3:50 .42:-14 .52:0", fin2=".14:14 .3:10 .45:0", finfar=".14:40 .3:34 .45:0", dorsal=".14:-26 .3:-22 .45:0",
       lid=".08:0 .14:.5 .3:.4 .4:0", pupil_x=".14:2.6 .35:2.6 .5:0", pupil_y=".14:2.6 .35:2.6 .5:0", light=dict(off=".07:1 .4:0", glint=".4:0 .44:.4 .52:0"))
    # Balza indietro: due bracciate all'indietro, la lenza tesa davanti che fa da ancora.
    do("balza", x="0:12 .12:-2 .24:5 .36:-5 .5:-2 .7:0", y="0:-7 .1:10 .22:-2 .34:9 .43:-9 .54:3 .66:0", roll="0:10 .1:-18 .22:4 .34:-15 .44:8 .56:-3 .68:0", squash="0:.12 .1:-.07 .22:.04 .32:-.05 .43:.17 .54:-.03 .66:0",
       line=[(0, [60, 92, 130, 166, 192, 214, 228]), (0.12, [76, 112, 148, 176, 194, 208, 216]), (0.32, [64, 96, 134, 168, 192, 214, 230]), (0.45, [24, 30, 50, 86, 122, 172, 216]), (0.58, [32, 46, 76, 122, 162, 216, 254])], lag=0.01, tail="0:22 .1:-24 .22:18 .34:-22 .45:14 .58:-5 .7:0", up="0:8 .12:-10 .24:8 .36:-8 .5:0", low="0:8 .12:-10 .24:8 .36:-8 .5:0",
       fin="0:-46 .1:44 .22:-40 .33:42 .46:-12 .6:0", fin2="0:-12 .12:18 .24:-14 .36:16 .5:0", finfar="0:30 .1:-30 .22:26 .33:-30 .48:8 .62:0", pupil_x="0:2.6 .5:2.6 .66:0", lid=".4:0 .45:.7 .54:0", gape="0:.5 .14:.2 .3:.5 .45:0", light=dict(glint="0:.3 .5:.1 .65:0"))
    # Cade: la luce salta, lui si gira pian piano a pancia all'aria; la lenza resta su un momento da sola, poi cade anche lei e la goccia, spenta, rimbalza due volte.
    do("cade", x=".1:-8 .35:-10 1.0:-12", y=".1:5 .22:8 .35:4 .5:-30 .58:-22 .68:-34 1.0:-34", roll=".08:-14 .2:-8 .34:-70 .5:-186 .58:-170 .68:-181 1.0:-180", squash=".34:0 .5:.17 .58:-.02 .68:.08 1.0:.08", tilt=True,
       line=[(0.1, [60, 92, 130, 164, 190, 214, 232]), (0.24, [30, 40, 66, 106, 146, 200, 240]), (0.48, [56, 78, 94, 106, 114, 122, 130]), (0.6, [40, 66, 84, 92, 92, 88, 84]), (0.72, [6, 6, 6, 8, 8, 8, 8]), (0.79, [6, 8, 10, 12, 18, 26, 34]), (0.87, LIMP_1), (1.0, LIMP_1)], lag=0.004,
       tail=".08:18 .24:-12 .4:26 .52:-24 .62:8 .74:-14 1.0:-12", up=".3:8 .52:-16 .7:6 1.0:4", low=".3:8 .52:-16 .7:6 1.0:4", fin=".08:-26 .22:10 .4:-36 .54:22 .66:-24 .78:34 1.0:30", fin2=".4:-10 .54:16 .7:14 1.0:16", finfar=".2:16 .42:30 .56:-24 .7:30 1.0:26", dorsal=".5:10 .66:0 1.0:0",
       lid=".06:1 .14:.4 .26:.6 .36:1 1.0:1", gape=".06:.8 .2:.2 .34:.5 .5:.9 .66:.3 1.0:.35", light=dict(off=".06:1 .12:0 .18:1 .22:0 .3:1 1.0:1", glint=".1:0 .13:.5 .18:0 .21:.3 .24:0"))
    # Si rialza: la goccia fa due tentativi, si accende, e lui si raddrizza per andarle dietro.
    clip = made["si_rialza"] = rise(r, made["cade"], 1.25, (0.36, 0.7), y=".2:0 .36:-3 .56:16 .74:8 .9:-4 1.05:2 1.2:0", roll=".22:3 .34:10 .56:-14 .74:14 .9:-7 1.05:2 1.2:0", squash=".2:.05 .36:.07 .56:-.08 .8:.04 .95:0", tail=".2:10 .34:-14 .5:26 .66:-24 .82:14 1.0:-6 1.15:0", fin=".3:14 .5:-46 .66:30 .84:-20 1.05:0", finfar=".3:-10 .5:30 .7:-20 .9:0", rod5=".12:6 .3:-10 .5:14 .7:-12 .9:6 1.1:0", rod8=".12:-20 .2:8 .3:-26 .42:8 .7:0", pupil_x=".7:2.4 1.0:2.4 1.15:0", pupil_y=".7:3 1.0:3 1.15:0")
    t = clip["tracks"]
    for lid in ("lid_near", "lid_far"):
        t[f"{lid}.lungo"] = np.clip(curve(1.25, "0:1 .36:1 .44:.4 .5:1 .62:.3 .72:0 .92:0 .98:1 1.06:0 1.25:0"), 0, 1)
    t["lid_gape.lungo"] = np.clip(curve(1.25, "0:.35 .3:.2 .5:.8 .7:.5 .86:.7 1.05:0"), 0, 1)
    thin_lids(clip)
    lamp(clip, off="0:1 .14:0 .18:1 .3:0 .36:1 .5:0", lit=".5:1 .58:0 .86:1 .96:0", glint=".13:0 .15:.4 .18:0 .3:.5 .36:0 .5:0 .54:1.1 .66:.4 .84:.3 .9:.9 1.05:0")
    # Stanco: la lenza gli pesa. La goccia striscia per terra, sfrigola, si spegne; lui la guarda, tira su, e ricasca.
    do("stanco", 3.6, loop=True, y="0:-10 .9:-12 1.7:-4 2.2:-5 2.6:-14 3.6:-10", x="0:2 1.7:-2 2.6:4 3.6:2", roll="0:12 .9:14 1.7:4 2.2:5 2.62:18 3.1:15 3.6:12", squash="0:.07 .9:.1 1.7:-.02 2.2:0 2.65:.15 3.6:.07",
       line=[(0, [82, 122, 180, 228, 254, 262, 262]), (0.9, [86, 128, 188, 234, 256, 262, 260]), (1.8, [58, 84, 132, 188, 234, 256, 264]), (2.2, [60, 88, 138, 194, 238, 258, 264]), (2.65, [92, 136, 196, 238, 256, 260, 256]), (3.0, [84, 124, 182, 230, 254, 262, 262])], lag=0.03,
       tail=wave(8.0, 0.1, 1, -14.0), up=-6.0, low=-6.0, fin="0:14 1.0:18 1.8:-10 2.2:-6 2.7:26 3.6:14", fin2=8.0, finfar="0:-10 1.8:8 2.7:-18 3.6:-10", dorsal=-12.0, lid="0:.5 .9:.62 1.6:.3 2.1:.35 2.5:1 2.9:1 3.2:.5 3.6:.5", pupil_x=1.4, pupil_y=-0.6, gape="0:.3 .5:.45 .9:.25 1.5:.6 2.1:.1 2.5:.7 3.0:.35 3.6:.3",
       light=dict(off="0:1 .3:0 .36:1 .42:0 1.0:1 1.06:0 1.2:1 1.7:0 2.5:1 3.6:1", glint="0:0 .3:0 .33:.3 .36:0 1.66:0 1.75:.35 2.2:.2 2.5:0 3.6:0"))
    # Impaurito: spegne tutto, si tira la goccia addosso e ci si rannicchia sotto. Trema la lenza piu' di lui; gli occhi guardano in su.
    do("teme", 1.3, loop=True, x=lambda p: -10.0 + 0.8 * np.sin(TAU * 16 * p), y=wave(1.5, 0.0, 2, -7.0), roll=lambda p: 9.0 + 2.0 * np.sin(TAU * p), squash=wave(0.02, 0.0, 2, 0.12), line=[(0, [80, 127, 173, 220, 267, 313, 360])], sway=lambda u, k: 1.8 * np.sin(TAU * (14 * u + 0.2 * k)), lag=0.0,
       tail=wave(4.0, 0.0, 4, 34.0), up=12.0, low=12.0, fin=wave(3.0, 0.0, 6, -36.0), fin2=-14.0, finfar=wave(3.0, 0.3, 6, 20.0), dorsal=-18.0, pupil_x=wave(1.4, 0.0, 1, 0.8), pupil_y=3.2, eye_far_y=1.0, lid=0.0, light=dict(off="0:1 1.3:1"))
    # Pronto: la canna caricata all'indietro, la goccia che frigge, la coda che scodinzola: non vede l'ora.
    do("pronto", 1.2, loop=True, x="0:-6 .5:-1 .6:-6 .95:-2 1.05:-7 1.2:-6", y="0:-3 .3:0 .6:-5 .85:1 1.05:-5 1.2:-3", roll="0:-6 .5:-10 .62:-2 .95:-9 1.07:-3 1.2:-6", line=[(0, [96, 74, 50, 36, 50, 92, 134]), (0.6, [90, 64, 38, 24, 40, 84, 128])], sway=lambda u, k: 1.5 * np.sin(TAU * (9 * u + 0.15 * k)), lag=0.02,
       tail=wave(20.0, 0.0, 4, 6.0), up=wave(7.0, 0.2, 4), low=wave(7.0, 0.2, 4), fin=wave(10.0, 0.0, 2, -26.0), fin2=wave(8.0, 0.2, 2, -6.0), finfar=wave(10.0, 0.3, 2, 18.0), pupil_x=2.6, pupil_y=0.6, eye_far_x=1.0, gape=wave(0.1, 0.0, 1, 0.35), light=dict(glint=wave(0.18, 0.0, 3, 0.42), lit="0:1 .1:0 .4:1 .5:0 .8:1 .9:0"))
    # Esulta: prende al volo la sua lucina con la bocca, o quasi.
    do("esulta", y=".07:-5 .16:9 .23:2 .34:15 .44:3 .52:-4 .62:0", x=".16:4 .23:-1 .34:9 .5:2 .62:0", roll=".07:10 .16:-24 .23:2 .34:-34 .46:10 .55:-3 .62:0", squash=".09:.12 .2:-.08 .36:-.02 .52:.12 .62:0", line=[(0.09, [22, 26, 44, 82, 122, 176, 220]), (0.17, [66, 102, 146, 190, 226, 252, 268]), (0.24, [50, 80, 124, 172, 214, 246, 266]), (0.35, [70, 108, 156, 204, 244, 270, 284]), (0.52, [18, 24, 44, 86, 126, 182, 226])], lag=0.008,
       tail=".09:-18 .2:28 .28:-10 .36:26 .46:-8 .58:0", up=".2:10 .28:-8 .4:8 .56:0", low=".2:10 .28:-8 .4:8 .56:0", fin=".09:18 .2:-54 .28:-20 .36:-50 .5:14 .62:0", fin2=".2:-14 .36:-14 .56:0", finfar=".09:-14 .2:40 .28:14 .36:38 .5:-8 .62:0", gape=".08:0 .15:.9 .21:.1 .3:1 .36:.1 .5:0", pupil_y=".1:2 .22:3.2 .4:3.2 .55:0", pupil_x=".1:1 .22:2 .5:0", lid=".33:0 .37:1 .46:1 .54:0", light=dict(lit=".2:1 .4:0", glint=".12:.1 .22:.6 .34:1.6 .42:.7 .52:0", turn="0:0 .4:60 .66:60"))
    # Trionfa: un giro della morte dietro la sua luce, e poi la fa roteare sopra la testa come un lazo.
    lasso = {"rod4": curve(1.12, "0:0 .56:0 .84:360 1.0:360 1.12:360")}
    do("trionfa", y=".1:-8 .24:14 .36:12 .47:-3 .54:-7 .68:10 .84:11 .97:-5 1.08:0", x=".22:6 .36:-4 .5:0 .68:-3 .84:3 1.05:0", roll="0:0 .1:12 .22:-90 .36:-290 .46:-372 .54:-352 .62:-368 .76:-350 .88:-366 1.0:-360 1.12:-360", squash=".1:.12 .22:-.04 .42:0 .53:.14 .64:-.04 .88:0 .97:.1 1.08:0",
       line=[(0.1, [26, 32, 52, 92, 132, 186, 230]), (0.24, [50, 86, 126, 166, 200, 232, 256]), (0.44, [44, 76, 116, 160, 198, 236, 262]), (0.56, [60, 76, 96, 120, 146, 172, 192]), (0.72, [82, 88, 104, 122, 140, 158, 172]), (0.88, [80, 86, 100, 118, 136, 156, 172])], lag=0.006, more=(lasso,),
       tail=".1:-18 .24:26 .44:20 .54:-18 .64:22 .72:-6 .8:22 .9:-8 1.05:0", up=".24:10 .5:-8 .64:8 .8:8 1.0:0", low=".24:10 .5:-8 .64:8 .8:8 1.0:0", fin=".1:16 .24:-40 .44:-30 .54:16 .66:-50 .76:-22 .86:-50 1.0:8 1.1:0", fin2=".24:-12 .54:8 .66:-12 .86:-12 1.05:0", finfar=".1:-12 .24:30 .54:-10 .66:36 .76:14 .86:36 1.05:0", gape=".12:0 .24:.8 .44:.4 .54:.1 .64:1 .9:1 1.04:0", pupil_y=".2:2 .5:1 .64:3.2 .9:3.2 1.05:0", lid=".5:0 .54:.9 .62:0 .92:0 .96:1 1.06:0",
       light=dict(lit=".16:1 .5:0 .6:1 .96:0", glint=".1:.1 .24:.8 .44:.5 .54:.3 .66:1.3 .86:1.5 .97:.2 1.06:0", turn="0:0 1.0:200 1.12:200"))
    # Sussulta: la lenza gli si drizza sulla testa come un punto esclamativo, e la luce si spegne.
    do("sussulta", x=".07:-7 .16:-12 .3:-4 .38:-6 .5:0", y=".07:9 .15:-3 .24:2 .34:-1 .46:0", roll=".07:-12 .16:7 .26:4 .36:-3 .48:0", squash=".07:-.1 .2:.02 .4:0", line=[(0.07, [80, 88, 92, 92, 90, 88, 86]), (0.24, [74, 84, 92, 98, 102, 104, 104]), (0.42, [36, 50, 80, 124, 162, 214, 250])], lag=0.004, sway=lambda u, k: 4.0 * k / 7 * np.sin(TAU * 11 * u) * (0.15 < u < 0.5), tail=".07:28 .18:-8 .3:6 .45:0", up=".07:12 .25:0", low=".07:12 .25:0",
       fin=".07:-52 .24:-30 .48:0", fin2=".07:-14 .4:0", finfar=".07:36 .24:22 .48:0", pupil_x=".05:0 .1:2.6 .4:2.6 .55:0", gape=".05:.5 .3:.4 .46:0", light=dict(off=".05:1 .4:0", glint=".4:0 .44:.4 .55:0"))
    for clip in made.values():
        with_the_head(clip["tracks"])
    afloat(made, 14.0)
    solid = [b for b in bones if b[0] != "bolt"]
    off_ground(made, solid, picture, room=2.0, extra=BACK)
    lay_down(made, 0.0)
    for clip in made.values():
        clip["tracks"]["bolt.giro"] = np.full(len(clip["tracks"]["bolt.lungo"]), -90.0)      # disegnata coricata in cima al foglio: di suo esce dalla goccia
        bring(clip["tracks"], bones, "bolt", "rod9", (65, 60))
    rod_bones = [n for n in [b[0] for b in bones] if n.startswith("rod")] + ["glint", "bolt"]
    made["teme"]["slow"], made["pronto"]["slow"] = (0.6, rod_bones), (0.7, rod_bones)      # la canna e' lunga: si piega piano, senza scatti
    return stride(made, cammina=62.0, corre=165.0, galoppa=560.0)
