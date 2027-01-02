"""Rana pescatrice, stadio 3: la trappola vivente. Sta ferma e spalancata per ore e poi scatta: le quattro appendici sono le dita di una mano
che si apre piano e si CHIUDE di colpo. Corre remando con le dita, chiama con un dito solo, se ha paura si chiude come un fiore e sbircia
di fra le dita, se si spaventa scatta a vuoto e riapre un dito alla volta. Quando sviene la trappola si scarica e si affloscia aperta."""

import numpy as np

from rig_angler import GONE, bring, flicker, lights, pin, placer, ride, spin, tie
from rig_float import EVEN, afloat, lay_down, off_ground, stride
from rig_four import TAU, book, curve, layers, rise
from rig_moves import wave

# Le pose della mano, un dito alla volta (a = davanti sopra, b = davanti sotto, c = dietro sopra, d = dietro sotto).
OPEN = dict(a=[122, 104, 92, 84, 78], b=[196, 206, 220, 236, 250], c=[24, 34, 50, 66, 78], d=[-39, -52, -74, -98, -120, -138])
WIDE = dict(a=[112, 84, 66, 60, 62], b=[204, 222, 238, 248, 252], c=[16, 14, 22, 36, 50], d=[-34, -30, -36, -52, -74, -94])
FIST = dict(a=[146, 178, 214, 246, 272], b=[202, 190, 164, 132, 100], c=[58, 104, 146, 182, 214], d=[-68, -108, -146, -178, -208, -232])
AHEAD = dict(a=[142, 160, 176, 186, 192], b=[208, 200, 190, 180, 172], c=[56, 96, 136, 164, 180], d=[-62, -98, -132, -154, -168, -178])
BEHIND = dict(a=[96, 60, 32, 16, 8], b=[226, 262, 296, 324, 340], c=[14, 2, -4, -6, -6], d=[-34, -24, -14, -8, -4, -2])
CROWN = dict(a=[128, 108, 92, 74, 58], b=[196, 160, 128, 104, 90], c=[44, 72, 96, 114, 128], d=[-20, 10, 40, 66, 88, 104])
LIMP = dict(a=[140, 176, 212, 214, 196], b=[200, 190, 182, 178, 176], c=[44, 14, -16, -34, -30], d=[-36, -18, -4, 0, 4, 6])
LUMP = [((61, 214), "jaw"), ((84, 215), "jaw"), ((108, 211), "jaw"), ((140, 180), "body"), ((188, 152), "tail1"), ((206, 118), "tail2"), ((206, 88), "tail3")]


def mix(one, two, share):
    """Una posa fra due."""
    return {k: [p * (1 - share) + q * share for p, q in zip(one[k], two[k])] for k in one}


def clips(r, strands, bones, picture, wires, tips, links):
    made, write = book(r)
    offs = [f"show_off_{n}" for s in strands.values() for n in s.names[-2:]]
    wait = []

    def lamp(clip, off="0:0", quiet="0:0", arc="0:0", glint=0.0, bolt=0.0, fat=1.0, aim=90.0, turn=0.0, root="mouth", **each):
        """off = le punte spente; quiet = i fulmini del disegno spenti; arc = gli archi fra le punte (o uno solo: ac, ab, bd, cd); glint = i luccichii
        (o uno solo: glint_a...); bolt = la scarica, che nasce dalla bocca o in mezzo alle punte (root), verso aim (90 = in avanti, 0 = in su)."""
        s, loop, t = clip["seconds"], clip["loop"], clip["tracks"]
        dark = lights(s, off, loop)
        for name in offs:
            t[f"{name}.lungo"] = dark
        hush = np.maximum(dark, lights(s, quiet, loop))
        n = np.arange(len(hush))
        for k, (names, tracts) in enumerate(wires):
            blink = np.isin((n // 3 + 4 * k) % 19, (3, 8 + k)) & (n > 5) & (n < len(n) - 6)
            wait.append((clip, names, tracts, np.maximum(hush, blink.astype(float))))
        for k, link in enumerate(links):
            on = lights(s, each.get(link, arc), loop) * (1 - dark) * ((n // 2 + 2 * k) % 7 != 3)
            for end in (0, 1):
                t[f"show_arc_{link}{end}.lungo"] = on
        for k in strands:
            size = np.clip(curve(s, each.get(f"glint_{k}", glint), loop), 0, None)
            t[f"glint_{k}.lungo"] = flicker(np.maximum(size - 1, GONE), 0.0, 0.1, -0.07, 0.04)
            t[f"glint_{k}.largo"] = EVEN * t[f"glint_{k}.lungo"]
            t[f"glint_{k}.giro"] = curve(s, turn, loop)
        long = np.clip(curve(s, bolt, loop), 0, None)
        t["bolt.lungo"] = np.maximum(long - 1, GONE)
        t["bolt.largo"] = flicker(np.maximum(np.where(long > 0.02, np.clip(long * 1.6, 0, 1) * fat, 0.0) - 1, GONE), 0.0, -0.4, 0.2, -0.2) + 0.4 * t["bolt.lungo"]
        clip["bolt"] = (root, curve(s, aim, loop))

    def finish(clip, gape):
        s, loop, t = clip["seconds"], clip["loop"], clip["tracks"]
        t["jaw.giro"] = t.get("jaw.giro", 0.0) + curve(s, gape, loop)
        for name in ("show_fangs_up", "show_fangs_low"):
            t[f"{name}.lungo"] = (t["jaw.giro"] > 13.0).astype(float)
        for name in ("lid_near", "lid_far"):
            shut = np.asarray(t[f"{name}.lungo"], float)
            t[f"{name}.lungo"], t[f"{name}.largo"] = np.where(shut < 0.35, 0.0, shut), np.where(shut < 0.35, -0.99, 0.0)

    def do(title, s=None, loop=False, hand=(), sway=None, lag=None, tilt=False, gape=0.0, light=None, more=(), **how):
        """hand = [(secondi, posa della mano)]: ogni posa e' un dizionario di dita (chi manca torna com'e' disegnato); lag = il ritardo lungo
        il dito, o un dizionario; tilt = le pose sono contate dal terreno invece che dal corpo."""
        write(title, s, loop, **layers(how, *more))
        clip = made[title]
        s, t = clip["seconds"], clip["tracks"]
        for n, (k, strand) in enumerate(strands.items()):
            moments = [(at[k] if isinstance(at, dict) else at, (pose or {}).get(k)) for at, pose in hand] or [(0, None)]
            turn = [how.get("roll", 0.0), how.get("head", 0.0)] if tilt else None
            for name, values in strand.to(s, moments, loop, turn, lag, sway and (lambda u, j, n=n: sway(u, j, n))).items():
                t[f"{name}.giro"] = values
        finish(clip, gape)
        lamp(clip, **(light or {}))

    turns = lambda first, step, order="acdb": {k: first + step * n for n, k in enumerate(order)}      # un dito dopo l'altro
    swing = lambda much, times=1, late=0.09, apart=0.25: lambda u, j, n: much * (j + 1) / 5 * np.sin(TAU * (times * u - late * j - apart * n))
    ring = lambda s, size: {f"glint_{k}": wave(size, 0.25 * n, 1, size) for n, k in enumerate("abdc")}

    # Fermo: la trappola in attesa. Si arma piano, un dito alla volta, e resta spalancata senza muoversi; solo l'occhio scivola. Poi un falso allarme: un dito scatta.
    do("fermo", 5.6, loop=True, y="0:0 1.8:3 3.4:3 3.62:6 4.4:5 5.6:0", x="0:0 2.0:-4 3.4:-4 3.6:2 4.2:0 5.6:0", roll="0:0 1.9:-4 3.4:-4 3.6:2 4.4:1 5.6:0", head="0:0 1.9:-3 3.4:-3 3.58:4 4.2:0 5.6:0", tail="0:0 1.4:5 2.6:-3 3.4:-3 3.7:7 4.6:-4 5.6:0",
       hand=[(turns(0.0, 0.0), None), (turns(1.3, 0.22), OPEN), (turns(3.3, 0.02), OPEN), (turns(3.52, 0.05), mix(OPEN, FIST, 0.4)), (turns(3.9, 0.08), mix(OPEN, WIDE, 0.2)), (turns(5.0, 0.1), None)], sway=lambda u, j, n: 1.6 * (j + 1) / 5 * np.sin(TAU * (2 * u - 0.1 * j - 0.25 * n)),
       gape="0:0 1.6:10 3.4:13 3.56:-2 3.8:4 4.6:0 5.6:0", fin=wave(5.0, 0.0, 2), fin2=wave(6.0, 0.15, 2), fluke=wave(5.0, 0.2, 2), ridge1=wave(2.0, 0.0, 2), ridge2=wave(2.0, 0.2, 2), spine1="0:0 1.8:8 3.4:8 3.56:-6 4.2:0 5.6:0", spine2="0:0 1.8:-8 3.4:-8 3.56:6 4.2:0 5.6:0",
       lid="0:0 2.9:0 2.96:1 3.06:0 4.5:0 4.56:1 4.66:0 5.6:0", light=dict(ac="0:0 2.2:1 2.36:0 3.5:1 3.66:0", ab="0:0 2.6:1 2.72:0 3.54:1 3.7:0", glint_a="0:0 3.45:0 3.55:.8 3.8:0 5.6:0"))
    # Cammina: avanza remando piano: le dita si aprono e si richiudono una dopo l'altra, come i remi di una barca.
    do("cammina", 1.8, loop=True, x=wave(2.5, 0.3, 2), y=wave(3.0, 0.1, 2), roll=wave(3.0, 0.0, 1), head=wave(3.5, 0.4, 1), tail=wave(12.0, 0.2, 1), fluke=wave(12.0, 0.45, 1), sway=swing(26.0, 1, 0.1), lag=0.0,
       fin=wave(16.0, 0.0, 1), fin2=wave(14.0, 0.18, 1), ridge1=wave(4.0, 0.2, 1), ridge2=wave(4.0, 0.3, 1), spine1=wave(8.0, 0.1, 1), spine2=wave(8.0, 0.6, 1), gape=wave(3.0, 0.0, 1, 4.0))
    # Corre: a rana: spalanca le dita davanti, le tira indietro tutte insieme e scivola.
    do("corre", 0.96, loop=True, x="0:-6 .2:-8 .42:12 .66:5 .96:-6", y="0:9 .2:12 .42:10 .7:7 .96:9", roll="0:4 .2:7 .42:-6 .7:-2 .96:4", head="0:-4 .2:-7 .42:7 .7:0 .96:-4", squash="0:.03 .2:.07 .42:-.07 .7:-.02 .96:.03", tail="0:-10 .2:-18 .42:20 .66:-4 .96:-10", fluke="0:-10 .24:-18 .48:22 .72:-6 .96:-10",
       hand=[(0.0, mix(OPEN, AHEAD, 0.5)), (0.2, OPEN), (0.42, BEHIND), (0.62, mix(BEHIND, WIDE, 0.3))], lag=0.02, fin="0:16 .2:26 .42:-24 .7:-8 .96:16", fin2="0:10 .24:16 .48:-18 .74:-4 .96:10", spine1="0:0 .2:10 .42:-12 .96:0", spine2="0:0 .2:-10 .42:12 .96:0", gape=wave(4.0, 0.0, 1, 5.0))
    # Galoppa: raccolta come un siluro, le dita in scia, la coda che sbatte a destra e a sinistra e il corpo che si avvita a scatti.
    do("galoppa", 0.6, loop=True, x=wave(3.0, 0.2, 2), y=wave(4.0, 0.1, 1), roll=wave(5.0, 0.0, 1, -16.0), head=wave(6.0, 0.4, 1, 9.0), squash=-0.05, tail=wave(24.0, 0.2, 1, -34.0), fluke=wave(28.0, 0.5, 1, -10.0),
       hand=[(0, BEHIND)], sway=lambda u, j, n: 13.0 * (j + 1) / 5 * np.sin(TAU * (u - 0.13 * j - 0.18 * n)), lag=0.0, fin=wave(12.0, 0.2, 1, -22.0), fin2=wave(12.0, 0.4, 1, -8.0), ridge1=-14.0, ridge2=-14.0, spine1=wave(6.0, 0.0, 1, 26.0), spine2=wave(6.0, 0.3, 1, -14.0), gape=wave(4.0, 0.0, 1, 12.0))
    # Colpisce: la tagliola. Si tira indietro e si spalanca tutta, dita e bocca, e sta immobile un attimo; poi CLAC, si chiude; tiene stretto e strattona.
    do("morde", x=".12:-12 .2:-16 .37:-17 .46:26 .56:22 .64:26 .72:21 .84:8 1.04:0", y=".12:8 .22:39 .37:43 .46:4 .7:0 .9:0", roll=".12:-10 .22:-16 .37:-17 .455:11 .54:7 .62:13 .7:6 .86:-2 1.04:0", head=".12:-8 .22:-13 .37:-14 .455:10 .54:4 .62:11 .7:4 .86:0", squash=".22:.05 .37:.06 .46:-.07 .54:.02 .7:0",
       hand=[(0.2, WIDE), (0.375, mix(WIDE, BEHIND, 0.1)), (0.445, FIST), (0.56, mix(FIST, AHEAD, 0.15)), (0.66, FIST), (0.8, mix(FIST, OPEN, 0.7))], lag=0.004, tail=".2:16 .37:18 .47:-24 .6:-8 .8:6 1.0:0", fluke=".2:14 .37:16 .5:-30 .64:-6 .84:0", fin=".2:26 .37:30 .47:-30 .7:-10 .95:0", fin2=".2:14 .47:-18 .7:0",
       ridge1=".2:12 .46:-16 .7:0", ridge2=".2:12 .46:-16 .7:0", spine1=".2:20 .46:-24 .7:-8 .9:0", spine2=".2:-20 .46:22 .7:8 .9:0", gape=".1:12 .2:44 .38:50 .45:-4 .7:-2 .8:4 .95:0", lid=".4:0 .46:.6 .66:.6 .74:0",
       light=dict(quiet=".1:1 .8:0", ac=".22:1 .3:0", glint=".14:0 .24:.35 .37:.4 .45:1.4 .56:.7 .66:.8 .76:0", turn="0:0 .4:0 .7:70 1.15:70"))
    # Piomba: sale raccolta, si avvita su se stessa come una trivella e cade a bocca avanti; si pianta e si richiude su quello che c'e' sotto.
    do("piomba", x=".14:4 .3:-6 .5:-6 .68:10 .8:8 1.1:0", y=".14:14 .3:28 .46:46 .56:58 .67:62 .76:38 .9:14 1.1:-2 1.25:0", roll=".12:8 .28:-30 .42:-160 .56:-300 .67:-328 .78:-330 .95:-366 1.1:-358 1.25:-360 1.4:-360", head=".12:6 .3:-6 .55:4 .68:14 .8:10 1.0:0", squash=".12:.08 .3:-.06 .55:-.05 .68:.14 .78:-.02 .95:0",
       hand=[(0.13, OPEN), (0.28, AHEAD), (0.5, mix(AHEAD, FIST, 0.3)), (0.62, WIDE), (0.72, FIST), (0.86, FIST), (1.04, mix(FIST, OPEN, 0.8))], lag=0.006, tail=".12:-12 .3:14 .5:10 .68:-26 .8:12 1.0:-4 1.2:0", fluke=".12:-10 .3:16 .55:10 .7:-30 .84:14 1.05:0", fin=".12:20 .3:-26 .55:-20 .69:30 .85:0", fin2=".3:-12 .69:18 .85:0",
       ridge1=".3:-10 .69:14 .85:0", ridge2=".3:-10 .69:14 .85:0", spine1=".3:16 .69:-22 .9:0", spine2=".3:-16 .69:22 .9:0", gape=".28:0 .5:16 .62:44 .68:48 .74:-3 .9:0", light=dict(quiet=".2:1 .95:0", ac=".56:1 .64:0", glint=".28:.5 .6:.35 .69:.3 .74:1.1 .84:.7 .98:0", turn="0:0 .3:0 .7:90 1.4:90"))
    # Lancia: le quattro punte si stringono in cerchio davanti alla bocca, gli archi le uniscono, e dal cerchio parte la scarica; il rinculo le spalanca.
    do("soffia", x=".12:6 .26:10 .335:10 .39:-30 .52:-34 .72:-8 .95:0", y=".14:-4 .3:-2 .38:6 .52:5 .8:0", roll=".14:7 .3:9 .335:9 .39:-9 .52:-7 .74:2 .95:0", head=".14:6 .3:8 .39:-10 .52:-8 .74:0", squash=".28:.06 .33:.08 .39:-.07 .6:0", puff=".28:.05 .39:-.03 .6:0",
       hand=[(0.17, AHEAD), (0.33, mix(AHEAD, FIST, 0.35)), (0.385, mix(AHEAD, OPEN, 0.55)), (0.52, mix(AHEAD, OPEN, 0.5)), (0.7, WIDE), (0.86, mix(WIDE, OPEN, 0.6))], lag=0.003, tail=".3:-14 .39:22 .52:12 .74:-6 .95:0", fluke=".3:-12 .4:28 .56:8 .78:-6 .95:0", fin=".3:18 .39:-30 .55:-16 .8:0", fin2=".3:8 .4:-16 .6:0",
       ridge1=".39:12 .6:0", ridge2=".39:12 .6:0", spine1=".3:-10 .39:20 .6:8 .85:0", spine2=".3:10 .39:-20 .6:-8 .85:0", gape=".14:4 .32:16 .37:46 .52:40 .6:8 .75:0", lid=".2:0 .27:.5 .34:.5 .37:0", light=dict(quiet=".1:1 .8:0", arc=".17:1 .345:0", glint=".12:0 .2:.4 .32:.9 .37:.7 .5:.5 .58:0", bolt=".335:0 .355:1.15 .5:1.25 .545:0", fat=1.5, turn="0:0 .2:0 .55:90 1.15:90"))
    # Posa: arma la trappola: pianta le due dita di sotto per terra, le guarda accendersi, poi ritira la mano pian piano e si allontana senza far rumore.
    do("posa", x=".16:4 .3:10 .5:10 .7:-10 .86:-8 1.05:0", y=".14:12 .28:33 .36:32 .5:31 .7:16 .86:6 1.05:0", roll=".14:-6 .3:-16 .5:-17 .7:-6 .9:-1 1.05:0", head=".14:4 .3:14 .5:18 .62:8 .8:-6 1.0:0", squash=".3:-.04 .36:.05 .5:.04 .7:0",
       hand=[(0.16, dict(OPEN, d=[-50, -70, -86, -96, -100, -102])), (0.31, dict(a=[128, 128, 140, 156, 168], b=[214, 238, 258, 270, 274], c=[30, 60, 92, 122, 146], d=[-56, -78, -90, -96, -98, -98])), (0.5, dict(a=[128, 132, 148, 166, 178], b=[214, 238, 258, 270, 274], c=[30, 60, 96, 128, 152], d=[-56, -78, -90, -96, -98, -98])),
             (turns(0.68, 0.05), mix(OPEN, FIST, 0.3)), (0.95, mix(OPEN, FIST, 0.1))], lag=0.008, tilt=True, tail=".16:8 .3:-12 .5:-14 .7:10 .9:-4 1.05:0", fluke=".3:-12 .5:-14 .72:12 .95:0", fin=".16:-14 .34:14 .5:10 .7:-16 .95:0", fin2=".34:8 .7:-10 .95:0", spine1=".3:-10 .5:-12 .75:0", spine2=".3:10 .5:12 .75:0",
       gape=".2:0 .3:8 .5:8 .7:0", lid=".52:0 .58:1 .64:0", light=dict(quiet=".2:1 .9:0", bd=".31:1 .7:0", glint_b=".28:0 .34:.5 .5:.4 .68:.2 .74:0", glint_d=".28:0 .34:.5 .5:.4 .68:.2 .74:0", turn="0:0 .7:60 1.15:60"))
    # Chiama: alza la coda e solleva le quattro punte in cerchio, come una corona; gli archi la chiudono e dal mezzo parte la scarica verso il cielo.
    do("chiama", x=".16:4 .34:0 .84:0 1.05:0", y=".16:4 .34:-4 .5:0 .66:-4 .78:0 .9:0 1.05:4 1.25:0", roll=".16:6 .34:-10 .5:-7 .66:-11 .78:-14 .9:-13 1.06:5 1.25:0", head=".16:10 .34:-14 .5:-10 .66:-14 .78:-20 .9:-18 1.06:6 1.25:0", squash=".16:.09 .34:-.04 .7:.02 .78:-.09 .92:-.05 1.06:.05 1.25:0",
       hand=[(0.16, mix(OPEN, WIDE, 0.6)), (turns(0.32, 0.03), CROWN), (0.66, mix(CROWN, FIST, 0.08)), (0.78, mix(CROWN, OPEN, 0.2)), (0.92, mix(CROWN, OPEN, 0.25)), (1.08, mix(OPEN, WIDE, 0.8))], lag=0.01, sway=lambda u, j, n: 3.0 * (j + 1) / 5 * np.sin(TAU * (9 * u - 0.25 * n)) * (0.25 < u < 0.62), tail=".16:-14 .36:14 .6:10 .78:22 .92:16 1.08:-8 1.25:0",
       fluke=".16:-14 .4:12 .64:6 .8:24 1.08:-12 1.25:0", fin=".16:20 .34:-12 .66:-8 .79:-32 .92:-26 1.1:8 1.25:0", fin2=".34:-8 .79:-16 1.1:0", ridge1=".34:8 .79:14 1.05:0", ridge2=".34:8 .79:14 1.05:0", spine1=".34:14 .79:24 1.05:0", spine2=".34:-14 .79:-24 1.05:0", gape=".3:0 .5:10 .7:12 .78:42 .92:38 1.02:0", lid=".3:0 .36:.6 .7:.6 .76:0",
       light=dict(quiet=".2:1 1.0:0", ac=".4:1 .74:0", ab=".46:1 .74:0", cd=".52:1 .74:0", glint=".3:0 .42:.6 .6:.5 .74:.8 .8:.9 .92:.7 1.0:0", bolt=".73:0 .755:1.0 .9:1.1 .95:0", fat=1.5, aim=0.0, root="crown", turn="0:0 1.0:120 1.3:120"))
    # Incita: chiama con un dito solo, vieni, vieni, vieni: le altre tre dita stanno larghe e ferme; alla fine strizza l'occhio.
    hook, flat = [150, 150, 148, 144, 140], [156, 186, 226, 268, 306]
    rest = {k: v for k, v in OPEN.items() if k != "a"}
    do("incita", 1.5, x=".2:-4 .4:5 1.1:5 1.4:0", y=".2:4 .5:0 1.1:2 1.4:0", roll=".2:-5 .4:5 .62:3 .8:6 .98:3 1.2:-3 1.4:0", head=".2:-6 .4:8 .55:4 .7:9 .85:4 1.0:9 1.16:-8 1.4:0",
       hand=[(0.24, dict(rest, a=hook)), (0.42, dict(rest, a=flat)), (0.55, dict(rest, a=hook)), (0.7, dict(rest, a=flat)), (0.84, dict(rest, a=hook)), (0.98, dict(rest, a=flat)), (1.16, dict(rest, a=hook)), (1.3, mix(OPEN, WIDE, 0.3))], lag=0.012, tail=".2:8 .5:-6 .8:4 1.1:-6 1.4:0", fluke=".2:8 .55:-10 .85:8 1.15:-8 1.4:0", fin=".3:10 .7:-6 1.1:10 1.4:0", fin2=".3:6 1.1:6 1.4:0",
       gape=".2:0 .4:8 1.0:8 1.16:16 1.35:0", light=dict(glint_a=".24:0 .4:.7 .55:.4 .7:.7 .84:.4 .98:.7 1.16:1.1 1.3:0", ab="1.12:1 1.26:0"))
    t = made["incita"]["tracks"]
    t["lid_near.lungo"], t["lid_near.largo"] = (lambda v: (v, np.where(v < 0.35, -0.99, 0.0)))(np.clip(curve(1.5, "0:0 1.06:0 1.12:1 1.28:1 1.36:0 1.5:0"), 0, 1))
    # Colpito: la mano si apre di botto, le dita volano ognuna per conto suo, e poi si stringono tutte dove fa male.
    do("colpito", 0.95, x=".05:-12 .13:-28 .3:-20 .5:-10 .85:0", y=".06:8 .15:2 .3:-3 .6:0", roll=".05:-26 .14:-18 .26:20 .4:14 .6:-4 .85:0", head=".04:-20 .12:16 .24:-8 .42:14 .66:-3 .85:0", squash=".04:.1 .12:-.07 .24:.05 .45:0",
       hand=[(turns(0.07, 0.012), dict(a=[92, 60, 30, 6, -10], b=[222, 250, 274, 290, 300], c=[10, -6, -14, -10, 0], d=[-30, -10, 10, 24, 34, 40])), (turns(0.19, 0.02, "dbca"), mix(OPEN, WIDE, 0.4)), (0.36, mix(FIST, AHEAD, 0.2)), (0.52, FIST), (turns(0.68, 0.04), OPEN)], lag=0.01, tail=".06:-22 .16:26 .3:-14 .48:8 .8:0", fluke=".08:-24 .19:28 .34:-14 .52:6 .8:0", fin=".05:30 .16:-26 .32:14 .6:0", fin2=".08:16 .2:-16 .4:0",
       ridge1=".06:14 .18:-10 .4:0", ridge2=".06:14 .18:-10 .4:0", spine1=".06:22 .2:-14 .45:0", spine2=".06:-22 .2:14 .45:0", gape=".03:0 .06:34 .16:20 .28:6 .5:2 .7:0", lid=".03:1 .17:1 .22:0 .36:0 .4:1 .54:1 .6:0", light=dict(quiet=".03:1 .1:0 .16:1 .22:0 .3:1 .66:0", off=".03:1 .09:0 .14:1 .18:0"))
    # Schiva: si chiude come una cozza e si lascia cadere via di sbieco; il colpo passa dove c'era la bocca aperta.
    do("schiva", x=".05:3 .15:-26 .32:-31 .44:-8 .55:0", y=".05:6 .15:4 .3:2 .44:2 .55:0", roll=".05:-6 .15:20 .32:24 .44:4 .55:0", head=".05:-8 .15:12 .32:12 .44:-3 .55:0", squash=".05:-.04 .15:.09 .3:.08 .42:-.03 .55:0", hand=[(0.045, OPEN), (0.14, mix(FIST, AHEAD, -0.1)), (0.31, FIST), (0.43, mix(FIST, OPEN, 0.8))], lag=0.0,
       tail=".05:-8 .15:-16 .3:-20 .44:8 .55:0", fluke=".05:-8 .16:-24 .32:-20 .46:8 .55:0", fin=".05:10 .15:-34 .3:-30 .46:0", fin2=".15:-16 .3:-12 .46:0", spine1=".15:-20 .3:-18 .46:0", spine2=".15:20 .3:18 .46:0", gape=".03:6 .1:-3 .32:-3 .4:0", lid=".12:0 .15:.6 .3:.6 .36:0", light=dict(quiet=".08:1 .4:0"))
    # Balza indietro: si da' la spinta da terra con le dita di sotto, come un ragno.
    do("balza", x="0:-12 .1:-16 .22:6 .36:4 .5:-2 .7:0", y="0:4 .1:2 .22:16 .34:8 .5:-3 .7:0", roll="0:12 .1:15 .22:-15 .38:-6 .54:2 .7:0", head="0:10 .1:14 .22:-12 .4:4 .54:0", squash="0:.09 .1:.11 .22:-.09 .4:.04 .56:0", hand=[(0, dict(a=[136, 140, 160, 190, 216], b=[190, 200, 236, 270, 296], c=[30, 50, 84, 120, 150], d=[-20, -30, -66, -100, -126, -146])), (0.1, dict(a=[138, 144, 166, 198, 226], b=[186, 196, 236, 274, 300], c=[30, 54, 90, 128, 160], d=[-14, -24, -66, -104, -132, -152])), (0.22, dict(a=[110, 92, 78, 66, 56], b=[230, 262, 276, 282, 284], c=[20, 20, 26, 36, 46], d=[-64, -84, -92, -94, -94, -92])), (0.42, OPEN)], lag=0.006,
       tail="0:-18 .1:-22 .24:22 .4:-8 .55:0", fluke="0:-16 .1:-20 .26:26 .44:-8 .6:0", fin="0:22 .1:26 .22:-30 .44:8 .6:0", fin2="0:12 .22:-16 .46:0", spine1="0:-8 .22:16 .5:0", spine2="0:8 .22:-16 .5:0", gape="0:0 .2:14 .4:4 .55:0", lid=".4:0 .45:1 .53:0")
    # Cade: scatta un'ultima volta a vuoto, senza forza; le luci muoiono, la coda si affloscia giu' dietro e le dita si aprono per terra una dopo l'altra.
    do("cade", x=".12:8 .3:2 .5:-4 1.0:-6", y=".12:6 .28:8 .46:-22 .54:-16 .62:-24 1.0:-24", roll=".1:8 .2:4 .32:10 .46:-24 .54:-16 .64:-22 1.0:-22", head=".1:8 .2:-6 .32:14 .48:4 .56:12 .66:8 1.0:8", squash=".1:-.04 .3:.02 .47:.12 .55:.02 .64:.07 1.0:.07",
       hand=[(0.1, mix(OPEN, FIST, 0.8)), (0.2, mix(OPEN, FIST, 0.3)), (0.32, mix(OPEN, LIMP, 0.4)), (0.46, dict(a=[112, 120, 140, 156, 166], b=[190, 170, 160, 160, 164], c=[40, 44, 40, 30, 20], d=[-20, 6, 16, 16, 10, 6])), (turns(0.62, 0.05, "dbac"), LIMP), (1.0, LIMP)], lag=0.01, tilt=True,
       tail1=".3:4 .46:-8 .6:-20 .7:-17 1.0:-17", tail2=".3:4 .48:4 .64:-26 .74:-22 1.0:-22", tail3=".3:0 .5:14 .68:-26 .78:-22 1.0:-22", tail4=".3:0 .52:16 .72:-20 .82:-16 1.0:-16", fluke=".3:0 .54:20 .74:-34 .86:-26 1.0:-26", fin=".1:-10 .3:6 .47:26 .58:-4 .68:8 1.0:8", fin2=".3:4 .5:20 .6:-8 .7:6 1.0:6", ridge1=".3:0 .5:12 .66:18 1.0:18", ridge2=".3:0 .5:10 .66:-14 1.0:-14", spine1=".3:0 .5:-20 .64:16 1.0:16", spine2=".3:0 .5:20 .66:18 1.0:18",
       gape=".08:-2 .2:14 .34:8 .47:16 .56:4 .64:9 1.0:7", lid=".12:0 .2:.55 .3:.55 .38:1 1.0:1", light=dict(quiet=".1:1 .16:0 .2:1 1.0:1", off=".12:1 .18:0 .26:1 .3:0 .34:1 1.0:1", arc=".08:1 .12:0"))
    # Si rialza: un dito tasta il terreno, poi l'altro; ci si puntella sopra, si tira su, scrolla la coda e riarma la mano.
    clip = made["si_rialza"] = rise(r, made["cade"], 1.3, (0.42, 0.78), x=".3:0 .5:6 .66:-4 .9:0", y=".2:0 .36:-1 .52:32 .66:36 .74:22 .82:10 1.05:0", roll=".3:0 .46:10 .6:-10 .76:6 .95:-3 1.15:0", head=".22:0 .34:-10 .5:12 .66:-14 .84:8 1.05:0", squash=".34:.03 .5:-.06 .7:.03 .9:0", arm_a4=".1:0 .2:30 .3:-20 .4:20 .55:0", arm_a5=".1:0 .22:34 .32:-26 .42:24 .6:0", arm_b3=".3:0 .46:30 .62:0", arm_d3=".3:0 .46:-34 .64:0", arm_d4=".3:0 .46:-30 .64:0",
                                 tail1=".5:0 .66:12 .8:-10 .94:6 1.1:0", tail3=".5:0 .7:18 .84:-14 .98:8 1.15:0", fluke=".5:0 .74:24 .88:-18 1.02:10 1.2:0", fin=".3:0 .5:-20 .7:14 .9:-6 1.1:0")
    t = clip["tracks"]
    for lid in ("lid_near", "lid_far"):
        t[f"{lid}.lungo"] = np.clip(curve(1.3, "0:1 .26:1 .34:.5 .46:.5 .52:1 .6:0 .84:0 .9:1 .98:0 1.3:0"), 0, 1)
    t["jaw.giro"] = curve(1.3, "0:0 1.3:0")
    finish(clip, "0:7 .3:9 .5:2 .66:14 .84:0 1.3:0")
    lamp(clip, off="0:1 .24:0 .28:1 .5:0 .56:1 .62:0", quiet="0:1 .7:0 .76:1 .82:0", glint_a=".2:0 .27:.6 .34:0", glint=".5:0 .64:.35 .76:0")
    # Stanco: la trappola non sta piu' aperta da sola: le dita calano, la bocca si chiude; si riscuote, la riapre a fatica, e ricala.
    droop = dict(a=[136, 168, 206, 228, 236], b=[214, 240, 258, 266, 268], c=[30, 50, 80, 112, 140], d=[-50, -72, -86, -94, -98, -100])
    do("stanco", 3.8, loop=True, y="0:18 1.6:26 2.0:15 2.5:14 3.8:18", x="0:0 1.9:-2 2.2:2 3.8:0", roll="0:8 1.6:17 1.95:-2 2.4:1 3.8:8", head="0:8 1.6:18 1.85:0 2.05:4 2.5:3 3.8:8", squash="0:.03 1.6:.08 2.0:-.02 2.8:.02 3.8:.03", tail="0:-18 1.6:-30 2.05:2 2.6:-6 3.8:-18", fluke="0:-22 1.6:-36 2.1:0 3.8:-22",
       hand=[(0, mix(droop, OPEN, 0.25)), (1.6, droop), (2.0, mix(droop, OPEN, 0.85)), (2.5, mix(droop, OPEN, 0.7)), (3.2, mix(droop, OPEN, 0.45))], lag=0.05, fin="0:12 1.6:22 2.05:-4 2.6:4 3.8:12", fin2="0:8 1.6:14 2.1:0 3.8:8", ridge1="0:8 1.6:14 2.0:0 3.8:8", ridge2="0:-8 1.6:-12 2.0:0 3.8:-8", spine1="0:-10 1.6:-18 2.0:4 3.8:-10", spine2="0:10 1.6:18 2.0:-4 3.8:10",
       gape="0:12 1.6:3 1.95:16 2.3:20 3.0:16 3.8:12", lid="0:.55 .8:.6 1.3:1 1.82:1 1.92:0 2.5:.5 3.8:.55", light=dict(quiet="0:1 1.95:0 2.1:1 2.2:0 2.34:1 3.8:1", off="0:0 .9:1 1.95:0 2.02:1 2.1:0 3.2:1 3.3:0"))
    # Impaurito: chiusa come un fiore di notte, tutta dentro le dita, che trema; ogni tanto un dito si scosta e l'occhio sbircia.
    shy = dict(FIST, c=[62, 112, 156, 196, 232], a=[150, 186, 226, 262, 290])
    do("teme", 1.5, loop=True, x=lambda p: -12.0 + 0.9 * np.sin(TAU * 19 * p), y=wave(1.5, 0.0, 1, 2.0), roll=wave(1.5, 0.0, 1, 14.0), head=wave(1.5, 0.3, 1, 14.0), squash=0.09, tail=wave(2.0, 0.0, 1, 16.0), fluke=wave(3.0, 0.2, 1, 24.0),
       hand=[(0, shy), (0.6, shy), (0.78, dict(shy, c=[44, 70, 96, 124, 150])), (1.05, dict(shy, c=[44, 70, 96, 124, 150])), (1.2, shy)], sway=lambda u, j, n: 1.7 * np.sin(TAU * (17 * u + 0.2 * j + 0.3 * n)), lag=0.0, fin=wave(3.0, 0.0, 4, -30.0), fin2=-12.0, ridge1=-16.0, ridge2=-16.0, spine1=-20.0, spine2=20.0,
       lid="0:1 .66:1 .74:0 1.04:0 1.12:1 1.5:1", light=dict(quiet="0:1 1.5:1", off="0:1 .8:0 .86:1 1.5:1"))
    # Pronto: la mano spalancata che ondeggia come un cobra; un arco corre in tondo da una punta all'altra.
    do("pronto", 1.4, loop=True, x="0:0 .35:3 .7:-4 1.05:2 1.4:0", y=wave(3.0, 0.0, 2, 7.0), roll=wave(4.0, 0.0, 1, -10.0), head=wave(5.0, 0.35, 1, -3.0), tail=wave(8.0, 0.1, 1, 4.0), fluke=wave(12.0, 0.3, 1), hand=[(0, mix(OPEN, WIDE, 0.35))], sway=lambda u, j, n: 13.0 * (j + 1) / 5 * np.sin(TAU * (u - 0.1 * j + (0.0 if n in (0, 2) else 0.5))), lag=0.0,
       fin=wave(10.0, 0.2, 2, -10.0), fin2=wave(8.0, 0.35, 2), ridge1=6.0, ridge2=6.0, spine1=wave(6.0, 0.0, 1, 12.0), spine2=wave(6.0, 0.5, 1, -12.0), gape=wave(4.0, 0.2, 1, 20.0), light=dict(ab="0:1 .3:0", bd=".35:1 .65:0 1.4:0", cd=".7:1 1.0:0 1.4:0", ac="1.05:1 1.35:0", **ring(1.4, 0.2)))
    # Esulta: tamburella con le dita, una dopo l'altra, due volte.
    tap = lambda k: dict({n: OPEN[n] for n in OPEN}, **{k: FIST[k]})
    do("esulta", x=".1:4 .3:-3 .46:4 .62:0", y=".1:-2 .2:4 .34:-2 .46:5 .6:0", roll=".1:3 .22:-5 .34:4 .48:-6 .62:0", head=".1:6 .22:-6 .34:7 .48:-8 .62:0", hand=[(0.06, OPEN), (0.14, tap("a")), (0.21, tap("c")), (0.28, tap("d")), (0.35, tap("b")), (0.42, tap("a")), (0.5, mix(OPEN, WIDE, 0.6)), (0.58, mix(OPEN, WIDE, 0.2))], lag=0.004,
       tail=".12:-10 .26:12 .4:-10 .52:10 .64:0", fluke=".14:-14 .28:16 .42:-14 .54:12 .66:0", fin=".1:12 .22:-14 .34:12 .48:-16 .64:0", fin2=".12:8 .24:-8 .36:8 .5:-8 .64:0", gape=".1:4 .4:8 .48:26 .58:18 .66:0", lid=".4:0 .45:1 .56:1 .6:0", light=dict(glint_a=".06:0 .14:.9 .2:0 .36:0 .42:.9 .5:0", glint_c=".14:0 .21:.9 .27:0", glint_d=".2:0 .28:.9 .34:0", glint_b=".28:0 .35:.9 .41:0", arc=".47:1 .56:0"))
    # Trionfa: chiude la mano a pugno, piano, come chi tiene la preda; lo alza, lo scuote, e la riapre di colpo tutta accesa.
    do("trionfa", x=".2:6 .4:0 .8:-2 1.05:0", y=".2:0 .42:16 .52:11 .6:18 .68:12 .78:28 .92:24 1.08:0", roll=".2:12 .42:-22 .5:-13 .58:-25 .66:-14 .78:-30 .92:-24 1.08:0", head=".2:9 .42:-10 .78:-16 .92:-12 1.08:0", squash=".2:.07 .42:-.03 .7:.03 .78:-.08 .95:0",
       hand=[(0.08, OPEN), (turns(0.26, 0.03, "dbca"), FIST), (0.7, mix(FIST, AHEAD, -0.12)), (0.79, WIDE), (0.92, mix(WIDE, OPEN, 0.4))], lag=0.008, tail=".2:-14 .44:12 .56:4 .66:14 .8:26 .94:16 1.1:0", fluke=".2:-16 .46:14 .6:4 .7:14 .82:34 .96:14 1.1:0", fin=".2:18 .44:-10 .6:-4 .79:-36 .94:-26 1.1:0", fin2=".2:8 .79:-18 1.1:0", ridge1=".79:16 1.0:0", ridge2=".79:16 1.0:0", spine1=".3:-14 .7:-14 .79:26 1.0:0", spine2=".3:14 .7:14 .79:-26 1.0:0",
       gape=".1:6 .28:-2 .7:-2 .78:46 .92:38 1.05:0", lid=".22:0 .28:.6 .68:.6 .74:0", light=dict(quiet=".2:1 .74:0", arc=".77:1 .98:0", glint=".3:.4 .7:.6 .79:1.0 .92:.7 1.02:0", turn="0:0 .7:0 1.0:80 1.12:80"))
    # Sussulta: scatta a vuoto per riflesso, resta li' chiusa a fissare il niente, poi riapre un dito alla volta.
    do("sussulta", x=".05:-5 .12:-8 .3:-4 .5:0", y=".05:5 .12:2 .3:0", roll=".05:-7 .12:3 .3:2 .5:0", head=".05:-9 .12:6 .3:4 .46:0", squash=".05:.05 .12:-.03 .3:0", hand=[(0.075, mix(OPEN, FIST, 0.85)), (turns(0.17, 0.05, "bdca"), mix(OPEN, FIST, 0.8)), (turns(0.3, 0.05, "bdca"), OPEN)], lag=0.002,
       tail=".06:-14 .16:8 .32:0", fluke=".07:-16 .18:10 .36:0", fin=".05:-22 .2:-10 .4:0", fin2=".06:-10 .3:0", spine1=".05:-16 .3:0", spine2=".05:16 .3:0", gape=".04:10 .08:-3 .3:0", light=dict(quiet=".05:1 .4:0", arc=".06:1 .12:0"))

    solid = [b for b in bones if not b[0].startswith(("show", "bolt", "glint"))]
    afloat(made, 10.0)
    outer = [((21, 229), "arm_b4"), ((40, 229), "arm_b5"), ((56, 222), "arm_b5"), ((12, 200), "arm_b3"), ((84, 244), "arm_d5"), ((72, 226), "arm_d6"), ((100, 250), "arm_d5"), ((126, 242), "arm_d4"), ((138, 226), "arm_d3"), ((86, 66), "arm_a5"), ((66, 72), "arm_a4"), ((143, 78), "arm_c5"), ((160, 100), "arm_c5"), ((162, 122), "arm_c4")]
    off_ground(made, solid, picture, room=0.0, extra=LUMP + outer)
    lay_down(made, 13.0)
    for clip, names, tracts, dark in wait:
        for wire, tract in zip(names, tracts):
            ride(clip["tracks"], bones, wire, tract, dark)
    for clip in made.values():
        t = clip["tracks"]
        for link in links:
            tie(t, bones, f"show_arc_{link}0", f"show_arc_{link}1", [(strands[k].names[-1], tips[k]) for k in link], 8.0)
        place, tree = placer(t, bones, len(t["body.giro"]))
        at_point = lambda bone, point: (lambda turn, at: at + spin(turn, np.array([point[0], -point[1]], float) - tree[bone][1]))(*place(bone))
        for k in strands:
            bring(t, bones, f"glint_{k}", strands[k].names[-1], tips[k])
        root, aim = clip["bolt"]
        spots = [at_point(strands[k].names[-1], tips[k]) for k in ("a", "c")]
        pin(t, place, tree, "bolt", at_point("head", (66, 204)) if root == "mouth" else sum(spots) / 2 + np.array([0.0, -14.0]))
        t["bolt.giro"] = aim - np.degrees(place("body")[0])
    made["teme"]["slow"] = (0.6, [n for n in [b[0] for b in bones] if n.startswith(("arm", "tail", "wa", "wb", "wc", "wd"))] + ["fluke", "glint_a", "glint_b", "glint_c", "glint_d", "bolt"])      # sono lunghe: si chiudono piano
    return stride(made, cammina=60.0, corre=165.0, galoppa=330.0)
