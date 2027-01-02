"""Il cactus patriarca: vecchio, enorme, solenne. Il fiore si apre e si chiude come un respiro, il collo si inarca e la testa pende. In
fondo alla coda i quattro figli hanno una vita loro: cantano, litigano, si nascondono, e quando lui decide partono tutti insieme."""

import numpy as np

import rig_cactus
from rig_devil import Bloom, Rows
from rig_float import EVEN, quicken
from rig_four import TAU, act, book, curve, gait, later, layers, rise, scaled
from rig_moves import wave
from rig_quills import snapped

NECK = ("neck1", "neck2", "neck3", "arch", "head")
TAIL = ("tail1", "tail2", "tail3", "tail4", "tail5")
KIDS = ("k1", "k2", "k3", "k4")
# Quando volano insieme: dove sta ognuno attorno al centro del mucchio, e quanto il suo mezzo e' lontano dal suo perno (avanti, in su).
PLACE = {"k1": ((17, 1), (9, 18)), "k2": ((-1, 15), (3, 20)), "k3": ((-18, 0), (-3, 16)), "k4": ((0, -14), (11, -3))}
# Il bocciolo chiuso, petalo per petalo: quanto si scosta di lato la base (+ = a sinistra nel disegno), quanto si inclina (+ = a sinistra), quanto
# si allunga. Le basi stanno larghe e le punte si toccano: una goccia.
BUD = {"petal1": (0, 0, 0.42), "petal9": (2.0, 2, 0.34), "petal2": (-2.0, -2, 0.34), "petal8": (4.2, -5, 0.24), "petal3": (-4.2, 5, 0.24), "petal7": (3.6, -10, 0.2), "petal4": (-4.4, 7, 0.26), "petal5": (-2.6, 12, 0.2), "petal6": (0, 0, 0.26)}
LAG = {"k2": 0.0, "k1": 0.05, "k3": 0.1, "k4": 0.15}


def aimed(clip, recipe, root, bones, hows):
    """Dove guarda ogni osso della catena nel mondo, comunque stia il corpo: gradi in piu' del disegno."""
    t, s, loop = clip["tracks"], clip["seconds"], clip["loop"]
    before = np.asarray(rig_cactus.frame(recipe, clip)[2][root], float)
    for bone, how in zip(bones, hows):
        now = curve(s, how, loop)
        t[f"{bone}.giro"] = now - before
        before = now


def clips(r, recipe):
    made, do = book(r)
    crest = {f"crest{k}": k - 1 for k in range(1, 7)}
    q = Rows([t for t in recipe.THORNS if t.name in crest], (104, 180), crest)
    spine = {t.name: TAIL.index(t.parent) for t in recipe.THORNS if t.name.startswith("tail")}
    p = Rows([t for t in recipe.THORNS if t.name in spine], (200, 200), spine)
    beard = ("wisk1", "wisk2")
    b = Bloom(recipe.TIPS, recipe.FLOWER, 94.0, tight=1.0)
    # Chiuso e' una goccia: ogni petalo pende verso il mezzo, e quello di sotto finisce davanti a tutti.
    for name, (_, aside, _) in BUD.items():
        b.turn[name] += aside
    petals = b.closed

    def closed(how, lag=0.006):
        """Quando il fiore si chiude i petali si raccolgono in su, uno sopra l'altro, il cuore ci sparisce dentro e sotto spunta il calice."""
        def part(shape):
            if callable(how):
                return lambda t: shape(how(t))
            return " ".join((f"{m.split(':')[0]}:{shape(float(m.split(':')[1])):.3f}") for m in how.split()) if isinstance(how, str) else float(shape(how))
        full = lambda v: np.clip(v, 0.0, 1.0)      # oltre l'aperto (sotto zero) resta com'e'
        late = lambda v: np.clip((v - 0.3) / 0.5, 0.0, 1.0)
        grown = {f"{n}_lungo": part(lambda v, k=k: k * full(v)) for n, (_, _, k) in BUD.items()}
        # A meta' strada i petali si allargano: allungandosi diventano magri, e in mezzo si aprirebbe un varco che taglia il fiore in due.
        grown.update({f"{n}_largo": part(lambda v, k=k: 0.4 * k * full(v) + 0.42 * np.sin(np.pi * full(v)) - (0.2 + 0.4 * k) * late(v)) for n, (_, _, k) in BUD.items()})
        grown.update({f"{n}_x": part(lambda v, k=k: k * full(v)) for n, (k, _, _) in BUD.items() if k})
        return {**petals(part(lambda v: min(v / 0.85, 1.02)), lag), **grown, "heart_lungo": part(lambda v: -0.985 * late(v)), "heart_largo": part(lambda v: -0.985 * EVEN * late(v)), "flower_y": part(lambda v: -7.0 * full(v))}

    b.closed = closed
    # I baffi si aprono (+) e si chiudono: quelli di sinistra e di destra ognuno dalla sua parte.
    whisk = lambda how: {"wisk1": how, "wisk2": minus(how)}
    minus = lambda how: [minus(h) for h in how] if isinstance(how, list) else (lambda t: -how(t)) if callable(how) else " ".join(f"{v.split(':')[0]}:{-float(v.split(':')[1])}" for v in how.split()) if isinstance(how, str) else -how
    mine = lambda how: {"lid_near": how, "lid_far": how}
    maw = lambda how: {"show_mouth_lungo": how}
    def each(what, how, lag=0.0, who=KIDS):
        """La stessa cosa a tutti i figli, uno dopo l'altro."""
        return {what.format(k): later(how, lag * LAG[k]) if isinstance(how, str) else how for k in who}
    wide = lambda how: scaled(how, EVEN) if isinstance(how, str) else (lambda t: EVEN * how(t)) if callable(how) else EVEN * how
    even = lambda rows: {k: wide(v) if k.endswith("_largo") else v for k, v in rows.items()}      # crescono restando uguali
    big = lambda how, lag=0.0, who=KIDS: {**each("{}_lungo", how, lag, who), **each("{}_largo", wide(how), lag, who)}
    shut = lambda how, lag=0.0, who=KIDS: each("lid_{}", how, lag, who)
    sing = lambda how, lag=0.0, who=KIDS: each("show_{}_lungo", how, lag, who)
    neck, tail = {}, {}
    # Fermo: il fiore respira, il collo dondola appena. Dietro, i due figli davanti litigano a spallate; quello in cima canta; quello in fondo si nasconde e rispunta. Lui, senza voltarsi, chiude gli occhi: pazienza.
    do("fermo", 7.0, loop=True, y=wave(1.0, 0.0, 2), hips_giro=wave(0.6, 0.2, 2), **mine("0:0 2.3:0 2.4:1 4.0:1 4.1:0 6.2:0 6.25:1 6.35:0 7.0:0"),
       **layers(b.closed(lambda t: 0.18 - 0.18 * np.cos(TAU * 2 * t)), b.flutter(wave(1.5, 0.3, 4)), whisk(wave(3.0, 0.2, 2)), q.shaken(wave(1.5, 0.1, 2), 0.03),
                {"k1": "0:0 1.4:0 1.6:-16 1.75:4 2.0:-18 2.15:4 2.4:-14 2.8:0 7.0:0", "k4": "0:0 1.5:0 1.68:14 1.85:-4 2.08:18 2.25:-2 2.5:12 2.9:0 7.0:0", "k2": ["0:0 4.2:0 4.5:8 4.9:-8 5.3:8 5.7:-8 6.1:0 7.0:0", wave(2.0, 0.1, 2)], "k3": wave(3.0, 0.4, 2)},
                {"k3_lungo": "0:0 .5:0 .62:-.55 1.3:-.55 1.5:.08 1.65:0 7.0:0", "k3_largo": "0:0 .5:0 .62:-.4 1.3:-.4 1.5:.05 1.65:0 7.0:0"},
                {"show_k2_lungo": "0:0 4.4:0 4.405:60 4.8:60 4.805:0 5.1:0 5.105:60 5.9:60 5.905:0 7.0:0", "show_k1_lungo": "0:0 1.55:0 1.555:60 2.5:60 2.505:0 7.0:0"}))
    neck["fermo"] = (wave(1.0, 0.0, 2), wave(1.8, 0.08, 2), wave(2.6, 0.16, 2), wave(3.0, 0.26, 2), [wave(3.0, 0.4, 2), "0:0 2.2:0 2.7:7 3.8:7 4.3:0 7.0:0"])
    tail["fermo"] = (wave(1.2, 0.1, 2), wave(2.2, 0.2, 2), wave(3.4, 0.3, 2), wave(4.5, 0.4, 2), wave(5.5, 0.5, 2))
    # Va: un passo alla volta, come in processione: il collo va avanti e indietro a ogni passo, il fiore annuisce, i figli ondeggiano tutti insieme.
    made["cammina"] = gait(r, 1.5, (0.0, 0.5, 0.72, 0.22), 0.66, 34.0, (13.0, 12.0), curl=(14.0, 12.0), late=0.7, y=lambda t: 1.6 * np.sin(TAU * (2 * t + 0.1)), x=lambda t: 1.5 * np.sin(TAU * (2 * t + 0.35)), roll=lambda t: 1.6 * np.sin(TAU * t), hips_giro=lambda t: -2.5 * np.sin(TAU * (t - 0.1)),
                           **layers(b.closed(lambda t: 0.17 + 0.15 * np.sin(TAU * t)), whisk(wave(4.0, 0.3, 2)), q.shaken(wave(2.0, 0.2, 2), 0.03), each("{}", wave(6.0, 0.6, 2))))
    neck["cammina"] = (wave(4.0, 0.05, 2), wave(6.0, 0.13, 2), wave(6.0, 0.24, 2), wave(6.0, 0.36, 2, -2.0), wave(8.0, 0.5, 2))
    tail["cammina"] = (wave(4.0, 0.1), wave(7.0, 0.2), wave(10.0, 0.3), wave(12.0, 0.42), wave(13.0, 0.54))
    # Corre: il collo si abbassa in avanti come una trave, la testa punta la strada; la coda si alza alta dietro e i figli gridano per la velocita'.
    made["corre"] = gait(r, 0.6, (0.0, 0.5, 0.5, 0.0), 0.42, 50.0, (20.0, 17.0), curl=(24.0, 20.0), late=0.7, y=lambda t: 1.0 + 4.0 * np.sin(TAU * (2 * t + 0.05)), roll=lambda t: 3.0 + 1.6 * np.sin(TAU * 2 * t), hips_giro=lambda t: -4.0 * np.sin(TAU * (t - 0.1)),
                         **layers(b.closed(0.28), b.flutter(wave(5.0, 0.2, 2)), whisk(wave(5.0, 0.2, 2, -8.0)), q.shaken(wave(3.0, 0.2, 2, -8.0), 0.03), each("{}", wave(7.0, 0.7, 2, -8.0)), sing(60.0, who=("k2", "k3"))))
    neck["corre"] = (wave(3.0, 0.0, 2, 20.0), wave(4.0, 0.08, 2, 36.0), wave(5.0, 0.16, 2, 40.0), wave(5.0, 0.26, 2, 10.0), wave(7.0, 0.4, 2, -24.0))
    tail["corre"] = (wave(5.0, 0.0, 2, 10.0), wave(7.0, 0.08, 2, 4.0), wave(9.0, 0.16, 2, -16.0), wave(10.0, 0.25, 2, -34.0), wave(12.0, 0.35, 2, -40.0))
    # Galoppa: una frana. Alza davanti, ricade, e il collo gli fa da bilanciere, su quando il corpo scende; la coda schiocca e i figli stanno in aria mezzo tempo.
    made["galoppa"] = gait(r, 0.3333333, (0.0, 0.12, 0.5, 0.62), 0.28, 67.0, (28.0, 24.0), curl=(30.0, 26.0), late=0.7, y=lambda t: 12.0 + 10.0 * np.sin(TAU * (t + 0.62)), roll=lambda t: 8.0 * np.sin(TAU * (t + 0.86)), hips_giro=lambda t: -9.0 * np.sin(TAU * (t + 0.02)),
                           **layers(b.closed(0.9), whisk(-16.0), q.shaken(wave(6.0, 0.2, 1, -14.0), 0.03), each("{}_y", lambda t: 5.0 + 6.0 * np.sin(TAU * (t + 0.2))), each("{}", wave(12.0, 0.8, 1, -10.0)), shut(1.0, who=("k3", "k4"))))
    neck["galoppa"] = (wave(8.0, 0.5, 1, 14.0), wave(12.0, 0.58, 1, 26.0), wave(14.0, 0.66, 1, 30.0), wave(16.0, 0.76, 1, 4.0), wave(16.0, 0.9, 1, -22.0))
    tail["galoppa"] = (wave(9.0, 0.2, 1, 0.0), wave(13.0, 0.3, 1, -8.0), wave(17.0, 0.42, 1, -26.0), wave(20.0, 0.54, 1, -50.0), wave(22.0, 0.66, 1, -56.0))
    # Colpisce: va' da papa'. Abbassa il collo per farsi da parte, porta tutta la coda a terra dietro, e la cala sopra la schiena come una fionda: parte solo il figlio in punta, gli altri tre strillano e restano su. Al suo posto ne rispunta uno.
    do("morde", 1.25, x=".12:-8 .34:-18 .39:-18 .46:22 .6:16 .95:0", y=".34:-10 .39:-11 .46:-2 .6:-4 .9:0", rear=".14:-4 .34:-8 .46:5 .6:2 .8:0", hips_giro=".34:-9 .39:-10 .46:11 .6:6 .85:0", hn_y=".38:0 .42:12 .5:0", hf_y=".4:0 .44:8 .52:0", ff_x=".3:0 .46:10 .84:10 1.0:0",
       **mine(".36:0 .4:1 .54:1 .6:0"), **layers(b.closed(".14:.3 .32:.7 .42:.8 .5:.1 .7:0 1.0:0"), whisk(".2:8 .34:14 .46:-18 .6:-4 .9:0"), q.lowered(".2:0 .34:.8 .5:.3 .8:0", 0.004), {f"tail{k}_lungo": ".14:0 .34:-.08 .45:.26 .56:.04 .7:0" for k in range(1, 6)},
                shut(".3:0 .33:1 .42:1 .43:0"), sing(".43:0 .435:60 .74:60 .745:0"), each("{}_y", ".5:0 .56:12 .64:0 .69:4 .74:0", 0.4, ("k2", "k3", "k4")),
                {"k1_lungo": ".6:0 .66:-.985 .92:-.985 1.0:-.4 1.1:.14 1.17:-.05 1.23:0", "k1_largo": wide(".6:0 .66:-.985 .92:-.985 1.0:-.4 1.1:.14 1.17:-.05 1.23:0")}))
    neck["morde"] = (".14:4 .34:20 .4:22 .47:14 .62:6 .9:0", ".14:6 .34:30 .4:33 .48:24 .64:10 .92:0", ".14:6 .35:34 .41:38 .49:30 .66:12 .94:0", ".14:4 .36:14 .42:18 .5:10 .68:4 .96:0", ".14:-4 .37:-22 .43:-28 .51:-10 .7:-4 .98:0")
    tail["morde"] = (".14:-14 .34:-40 .4:-42 .46:66 .56:60 .78:10 1.05:0", ".14:-20 .34:-62 .4:-64 .465:82 .57:72 .82:8 1.07:0", ".14:-26 .34:-76 .41:-82 .47:70 .58:56 .86:4 1.1:0", ".14:-20 .34:-58 .42:-84 .475:48 .6:24 .88:-6 1.12:0", ".14:-10 .34:-40 .43:-90 .48:22 .62:0 .9:-8 1.14:0")
    # Piomba: si siede sulla coda come su una molla, sale a collo ritto e fiore spalancato, e viene giu' a quattro zampe come una torre. I figli continuano a salire un pezzo, strillando, e gli tornano in groppa uno per volta.
    do("piomba", 1.35, y=".16:-8 .3:-14 .4:44 .52:84 .62:62 .7:0 .77:-14 .86:-10 1.05:0", x=".3:-16 .5:0 .7:14 .95:8 1.25:0", rear=".16:6 .3:14 .4:10 .55:-4 .7:0", front=".28:0 .34:1 .64:1 .7:0", back=".34:0 .39:1 .64:1 .7:0", squash=".16:.05 .3:.12 .38:-.06 .62:0 .73:.16 .84:.08 1.05:0",
       fn_x=".34:0 .5:-10 .7:16 1.0:16 1.15:0", ff_x=".34:0 .5:-6 .7:22 1.05:22 1.2:0", hn_x=".34:0 .5:12 .7:-10 1.1:-10 1.24:0", hf_x=".34:0 .5:12 .7:-10 1.14:-10 1.28:0", fn_g=".34:0 .5:24 .68:0", hn_g=".34:0 .5:24 .68:0", ff_g=".34:0 .5:20 .68:0", hf_g=".34:0 .5:20 .68:0",
       **mine(".68:0 .71:1 .9:1 .95:0"), **layers(b.closed(".16:.4 .3:.9 .42:-.1 .64:-.1 .71:.8 .9:.4 1.2:0"), {"flower_lungo": ".36:0 .46:.25 .66:.2 .74:0", "flower_largo": wide(".36:0 .46:.25 .66:.2 .74:0")}, whisk(".3:-10 .48:26 .7:-20 .95:0"), q.raised(".3:0 .46:.8 .8:.6 1.05:0", 0.01),
                each("{}_y", ".6:0 .68:20 .76:44 .84:36 .93:0 .97:6 1.01:0", 0.6), big(".68:0 .8:.15 .92:.1 .95:-.2 1.02:.06 1.08:0", 0.6), sing(".42:0 .425:60 .94:60 .945:0", 0.4)))
    neck["piomba"] = (".16:8 .3:16 .4:-8 .55:-6 .72:14 .84:10 1.15:0", ".16:18 .3:34 .42:-10 .56:-10 .73:30 .86:16 1.17:0", ".16:22 .3:44 .44:-12 .58:-12 .74:44 .88:18 1.19:0", ".16:10 .3:26 .46:-26 .6:-22 .75:38 .9:8 1.21:0", ".16:4 .3:6 .48:-30 .62:-10 .76:22 .92:-6 1.23:0")
    tail["piomba"] = (".16:-16 .3:-40 .42:-34 .56:14 .72:-20 .88:4 1.1:0", ".16:-20 .3:-56 .44:-50 .58:20 .74:-30 .9:6 1.12:0", ".16:-20 .3:-70 .46:-78 .6:24 .76:-20 .92:8 1.14:0", ".16:-10 .3:-60 .48:-100 .62:20 .78:0 .94:8 1.16:0", ".16:0 .3:-50 .5:-100 .64:16 .8:10 .96:6 1.18:0")
    # Soffia: raccoglie la coda dietro, i figli si stringono a mazzo; la frustata passa sopra la schiena e loro partono in avanti tutti insieme, a testa bassa. Sulla coda rimasta nuda ne rispuntano quattro: il cactus fa cosi'.
    do("soffia", 1.4, x=".14:-6 .32:-12 .42:14 .6:10 .95:0", y=".32:-7 .42:-4 .6:-3 .85:0", roll=".32:-5 .42:6 .6:4 .85:0", hips_giro=".32:-5 .42:7 .6:4 .85:0", hn_y=".35:0 .4:8 .47:0", **mine(".28:0 .32:1 .44:1 .48:0"),
       **layers(b.closed(".28:.9 .44:.95 .6:.1 .9:0"), whisk(".3:12 .43:-20 .6:0"), q.lowered(".2:0 .34:.7 .6:.5 .8:0", 0.004), p.raised(".2:0 .34:.8 .44:0"), {f"tail{k}_lungo": ".2:0 .33:-.1 .42:.22 .54:.05 .7:0" for k in range(1, 6)},
                big(".2:0 .33:-.12 .4:.05 .46:.3 .66:.3 .68:-.985 .9:-.985 1.0:-.5 1.12:.14 1.2:-.05 1.28:0"), sing(".4:0 .405:60 .66:60 .665:0"), shut(".3:0 .33:1 .39:1 .4:0 .9:0 .905:1 1.16:1 1.2:0")))
    neck["soffia"] = (".14:-6 .32:-12 .43:10 .6:8 .95:0", ".14:-8 .32:-18 .44:26 .6:20 .97:0", ".14:-8 .32:-20 .45:42 .6:32 .99:0", ".14:-6 .32:-16 .46:36 .6:28 1.01:0", ".14:0 .32:-10 .47:14 .6:8 .8:-6 1.03:0")
    tail["soffia"] = (".14:-20 .32:-46 .36:-46 .43:64 .54:58 .8:6 1.05:0", ".14:-20 .32:-56 .37:-54 .435:76 .55:66 .84:4 1.07:0", ".14:-10 .32:-50 .38:-60 .44:60 .56:50 .88:2 1.1:0", ".14:10 .32:-10 .39:-70 .445:34 .57:20 .9:-6 1.12:0", ".14:16 .32:16 .4:-80 .45:14 .58:0 .92:-8 1.14:0")
    # Posa: s'inchina fino a posare il muso a terra e apre il fiore li' davanti: benedice il posto. Pianta una zampa, piano. Dietro, sopra la sua schiena, i quattro si allungano a guardare zitti.
    do("posa", 1.3, x=".34:8 .8:8 1.15:0", y=".34:-12 .8:-12 1.1:0", kneel=".34:7 .8:7 1.05:0", fn_x=".12:0 .3:22 .85:22 1.02:0", fn_y=".12:0 .22:18 .32:0 .52:0 .58:12 .63:0 .85:0 .94:10 1.02:0", **mine(".28:0 .33:1 .78:1 .84:0"),
       **layers(b.closed(".2:.95 .36:.9 .5:-.05 .78:-.05 1.05:0"), {"flower_lungo": ".4:0 .54:.16 .78:.12 1.0:0", "flower_largo": wide(".4:0 .54:.16 .78:.12 1.0:0")}, whisk(".36:0 .54:18 .78:14 1.0:0"), q.lowered(".2:0 .4:.8 .8:.8 1.05:0", 0.01), each("{}", ".2:0 .42:10 .8:12 1.05:0", 0.6), {"k3_lungo": ".3:0 .5:.25 .8:.25 1.05:0"}))
    neck["posa"] = (".14:6 .36:46 .8:46 1.12:0", ".14:8 .38:72 .8:72 1.14:0", ".14:6 .4:84 .8:84 1.16:0", ".14:0 .42:66 .52:70 .8:70 1.18:0", ".14:-6 .44:8 .54:14 .8:14 1.05:-8 1.24:0")
    tail["posa"] = (".36:24 .8:26 1.1:0", ".38:34 .8:36 1.12:0", ".4:30 .8:32 1.14:0", ".42:20 .8:22 1.16:0", ".44:8 .8:8 1.18:0")
    # Chiama: collo ritto quanto e' lungo, il fiore spalancato piu' che puo', e i figli in coro: prima la cima, poi gli altri tre, poi tutti, con la coda alzata come un candelabro.
    do("chiama", 1.5, y=".14:-6 .34:3 1.05:3 1.3:0", rear=".14:-2 .34:6 1.05:6 1.3:0", **mine(".2:0 .24:1 1.05:1 1.1:0"),
       **layers(b.closed(".16:1.0 .22:1.0 .4:-.06 1.02:-.06 1.3:0"), b.flutter([".42~1.02:0:5:.12"]), {k: ".16:-.12 .22:-.15 .42:.42 .55:.34 .68:.44 .84:.34 .96:.44 1.1:.2 1.32:0" for k in ("flower_lungo",)}, {"flower_largo": wide(".16:-.12 .22:-.15 .42:.42 .55:.34 .68:.44 .84:.34 .96:.44 1.1:.2 1.32:0")}, whisk(".2:-8 .42:24 1.0:24 1.25:0"), maw(".4:0 .405:60 1.02:60 1.025:0"), q.raised(".2:0 .4:.9 1.0:.9 1.25:0", 0.02),
                {"show_k2_lungo": ".34:0 .345:60 1.04:60 1.045:0"}, sing(".5:0 .505:60 1.04:60 1.045:0", 1.0, ("k1", "k3", "k4")), even({f"{k}_{c}": f".2:-.08 {.34 + LAG[k]:.2f}:.28 {.5 + LAG[k]:.2f}:.1 .74:.34 .86:.14 .98:.34 1.12:-.05 1.25:0" for k in KIDS for c in ("lungo", "largo")})))
    neck["chiama"] = (".14:12 .34:-10 1.04:-10 1.34:0", ".14:20 .36:-12 1.05:-12 1.35:0", ".14:24 .38:-12 1.06:-12 1.36:0", ".14:20 .4:-42 .68:-36 .96:-44 1.08:-40 1.38:0", ".14:4 .42:-34 1.08:-34 1.4:0")
    tail["chiama"] = (".14:-10 .36:34 1.04:34 1.32:0", ".14:-12 .38:44 1.05:44 1.34:0", ".14:-10 .4:10 1.06:10 1.36:0", ".14:-6 .42:-30 .7:-24 .96:-32 1.08:-28 1.38:0", ".14:0 .44:-46 .7:-38 .96:-48 1.09:-44 1.4:0")
    # Incita: dirige il coro. Il collo va di qua e di la' col fiore per bacchetta, largo e lento, e i figli rispondono a turno, piegandosi tutti dalla parte dove va lui.
    do("incita", 1.5, x=".2:-6 .5:6 .8:-6 1.1:6 1.35:0", roll=".2:-2 .5:2 .8:-2 1.1:2 1.35:0", **mine(".1:0 .14:1 1.2:1 1.25:0"), **layers(b.closed(".2:.3 .5:0 .8:.3 1.1:-.1 1.35:0"), whisk(".2:14 .5:-8 .8:14 1.1:-8 1.35:0"), q.shaken(".2:-12 .5:12 .8:-12 1.1:12 1.35:0", 0.02),
       {"show_k1_lungo": ".24:0 .245:60 .5:60 .505:0", "show_k4_lungo": ".24:0 .245:60 .5:60 .505:0", "show_k3_lungo": ".54:0 .545:60 .8:60 .805:0", "show_k2_lungo": ".84:0 .845:60 1.24:60 1.245:0"},
       even({f"{k}_{c}": h for c in ("lungo", "largo") for k, h in {"k1": ".22:0 .32:.3 .5:.05 .9:.05 1.02:.25 1.25:0", "k4": ".24:0 .36:.3 .52:.05 .9:.05 1.04:.25 1.25:0", "k3": ".5:0 .62:.32 .8:.05 .92:.05 1.06:.25 1.25:0", "k2": ".8:0 .94:.34 1.1:.2 1.28:0"}.items()})))
    neck["incita"] = (".2:-12 .5:16 .8:-14 1.1:18 1.4:0", ".22:-20 .52:26 .82:-22 1.12:28 1.41:0", ".24:-24 .54:32 .84:-26 1.14:34 1.42:0", ".26:-32 .56:26 .86:-34 1.16:28 1.43:0", ".28:-20 .58:20 .88:-22 1.18:22 1.44:0")
    tail["incita"] = (".24:-10 .54:14 .84:-10 1.14:14 1.4:0", ".26:-18 .56:22 .86:-18 1.16:22 1.42:0", ".28:-26 .58:26 .88:-26 1.18:26 1.43:0", ".3:-30 .6:26 .9:-30 1.2:26 1.44:0", ".32:-32 .62:26 .92:-32 1.22:26 1.45:0")
    # Colpito: il collo gli si piega indietro come una canna, il fiore si stropiccia. I figli spariscono tutti dentro la coda; poi rispuntano a uno a uno: e' passato?
    do("colpito", 1.1, x="^.05:-10 .16:-30 .3:-24 .6:-30 .95:0", y="^.05:3 .16:-9 .3:-4 .5:-10 .85:0", roll="^.05:-8 .2:4 .45:-3 .7:0", squash=".04:0 .16:.08 .45:.06 .7:0", ff_y="^.05:12 .13:0", ff_x="^.05:-14 .55:-14 .72:0", **mine(".01:0 .02:1 .52:1 .56:0"), **layers(b.flutter("^.05:30 .15:-18 .27:12 .42:0"), b.closed(".05:0 .18:.95 .5:.92 .85:0"), whisk("^.05:-26 .2:16 .5:10 .8:0"), q.raised("^.05:1.0 .3:.8 .8:0", 0.006), maw("^.04:60 .16:60 .165:0"),
       big("^.05:.1 .13:-.5 .56:-.5 .68:.1 .76:0", 1.6), shut(".02:0 .03:1 .6:1 .64:0", 1.6)))
    neck["colpito"] = ("^.05:-22 .16:-26 .45:-6 .55:-4 .85:0", "^.06:-40 .18:-34 .34:16 .5:18 .87:0", "^.07:-54 .2:-30 .38:42 .55:38 .89:0", "^.08:-70 .22:-20 .42:44 .57:36 .91:0", "^.09:-52 .22:26 .34:-10 .46:30 .6:14 .93:0")
    tail["colpito"] = ("^.05:-16 .2:12 .5:14 .85:0", "^.06:-24 .22:20 .5:22 .87:0", "^.07:-34 .24:28 .5:28 .89:0", "^.08:-40 .26:30 .5:26 .91:0", "^.09:-44 .28:24 .5:20 .93:0")
    # Schiva: non si scomoda: piega il collo di lato e all'indietro, come una palma nel vento, quel tanto che basta; il colpo passa dov'era il fiore. I figli, dietro, fanno lo stesso.
    do("schiva", 0.6, x=".07:8 .18:-14 .34:-24 .44:-16 .57:0", y=".07:3 .18:-8 .34:-5 .5:0", roll=".07:4 .18:-7 .34:-10 .46:3 .57:0", ff_x=".06:0 .16:16 .32:16 .48:0", hn_x=".06:0 .16:-10 .32:-10 .48:0", **mine(".08:0 .1:1 .34:1 .37:0"), **layers(b.closed(".14:.9 .32:.9 .5:0"), whisk(".15:-22 .32:-18 .5:0"), q.lowered(".06:0 .14:1.0 .3:1.0 .46:0", 0.003), p.lowered(".06:0 .14:1.0 .3:1.0 .46:0", 0.003), shut(".1:0 .12:1 .36:1 .39:0"), big(".08:0 .16:-.2 .34:-.2 .46:0")))
    neck["schiva"] = (".06:4 .15:-34 .32:-38 .5:0", ".07:6 .16:-54 .32:-60 .52:0", ".08:8 .17:-58 .32:-64 .54:0", ".08:8 .18:-46 .32:-50 .55:0", ".09:8 .19:-20 .32:-34 .56:0")
    tail["schiva"] = (".15:-22 .32:-24 .5:0", ".16:-26 .32:-30 .52:0", ".17:-34 .32:-40 .54:0", ".18:-46 .32:-54 .55:0", ".19:-50 .32:-60 .56:0")
    # Balza: un passo indietro a piedi pari, pesante: il collo resta avanti, si allunga, poi rientra con una frustata lenta; il fiore si chiude per il vento.
    do("balza", x="0:6 .1:-8 .3:-4 .42:-12 .6:-4 .74:0", y="0:-10 .06:0 .18:24 .26:25 .42:0 .48:-10 .62:0", roll="0:-3 .14:6 .34:-5 .46:-2 .6:0", front="0:0 .06:0 .09:1 .36:1 .42:0", back="0:0 .06:0 .09:1 .36:1 .42:0", fn_x="0:0 .18:14 .4:-8 .56:-8 .7:0", ff_x="0:0 .18:16 .4:-8 .56:-8 .7:0", hn_x="0:0 .18:10 .4:-12 .56:-12 .7:0", hf_x="0:0 .18:10 .4:-12 .56:-12 .7:0", squash="0:.08 .1:-.04 .38:0 .47:.12 .58:0", **mine("0:0 .4:0 .42:1 .54:1 .57:0"),
       **layers(b.closed("0:.3 .16:1.0 .4:.9 .5:-.1 .66:0"), whisk("0:0 .16:24 .42:-16 .58:0"), q.shaken("0:0 .14:14 .3:-8 .46:-16 .6:0", 0.01), each("{}", "0:0 .16:18 .34:-14 .5:-26 .62:8 .7:0", 0.1), each("{}_y", "0:0 .3:0 .38:10 .5:0 .7:0", 0.3)))
    neck["balza"] = ("0:12 .14:20 .32:0 .46:26 .6:-4 .72:0", "0:18 .15:38 .33:4 .47:42 .62:-6 .72:0", "0:20 .16:50 .34:6 .49:52 .64:-6 .73:0", "0:16 .17:34 .35:-10 .5:42 .65:-6 .73:0", "0:0 .18:-20 .36:-26 .51:24 .66:-4 .73:0")
    tail["balza"] = ("0:-10 .15:22 .32:-20 .47:-26 .62:6 .72:0", "0:-10 .16:28 .33:-28 .48:-40 .63:8 .72:0", "0:-8 .17:30 .34:-34 .5:-50 .64:10 .73:0", "0:0 .18:26 .35:-40 .51:-54 .66:10 .73:0", "0:0 .19:20 .36:-40 .52:-50 .67:10 .73:0")
    # Cade: i ginocchi cedono, il collo ondeggia, cerca ancora la luce... e viene giu' lungo disteso, col fiore che si affloscia. La coda si stende dietro e i figli chiudono gli occhi uno per uno.
    do("cade", 2.0, x=".3:-8 .6:-36 1.0:-42 2.0:-42", y=".25:-6 .5:-18 .7:-32 .8:-28 .92:-33 2.0:-33", kneel=".2:0 .4:9 .7:11 .9:10 2.0:10", squash=".5:0 .72:.14 .8:.08 .92:.13 2.0:.13", fn_x=".36:0 .66:-6 2.0:-6", ff_x=".3:0 .56:-28 2.0:-28", hn_x=".5:0 .76:-34 2.0:-34", hf_x=".5:0 .76:-30 2.0:-30", hn_y=".5:0 .62:6 .76:0", hf_y=".5:0 .62:6 .76:0",
       **mine(".2:0 .26:1 .36:1 .4:0 .74:0 .82:1 2.0:1"), **layers(b.closed(".3:.5 .5:.1 .8:.5 1.2:1.0 2.0:1.0"), {"flower_giro": ".6:0 .96:20 1.2:34 2.0:34", "flower_lungo": ".8:0 1.2:-.2 2.0:-.2", "flower_largo": wide(".8:0 1.2:-.2 2.0:-.2")}, whisk(".3:-10 .6:14 1.0:-16 2.0:-16"), q.lowered(".5:0 .9:.8 2.0:.8", 0.02), p.lowered(".9:0 1.3:.7 2.0:.7", 0.02), maw(".14:0 .145:60 .5:60 .505:0"),
                {"lid_k4": "1.0:0 1.06:1 2.0:1", "lid_k1": "1.2:0 1.26:1 2.0:1", "lid_k3": "1.42:0 1.48:1 2.0:1", "lid_k2": "1.5:0 1.54:1 1.6:0 1.72:0 1.8:1 2.0:1"}, {"k4": "1.0:0 1.2:16 2.0:16", "k1": "1.2:0 1.4:24 2.0:24", "k3": "1.42:0 1.62:-24 2.0:-24", "k2": "1.66:0 1.9:-14 2.0:-14"}, {f"{k}_lungo": f"{t}:0 {t + .2:.1f}:-.14 2.0:-.14" for k, t in (("k4", 1.0), ("k1", 1.2), ("k3", 1.4), ("k2", 1.6))}))
    neck["cade"] = (".2:-10 .42:10 .6:-4 .82:80 .9:72 1.0:80 2.0:80", ".2:-16 .44:16 .62:-10 .84:90 .92:80 1.02:90 2.0:90", ".2:-18 .46:18 .64:-16 .86:80 .94:74 1.04:84 2.0:84", ".2:-26 .48:14 .66:-34 .88:24 .97:8 1.07:14 2.0:14", ".2:-16 .5:22 .66:20 .82:86 .92:78 1.0:86 1.12:80 1.2:90 2.0:90")
    tail["cade"] = (".3:-6 .7:10 1.06:-30 2.0:-30", ".3:-8 .7:14 1.08:-40 2.0:-40", ".3:-10 .7:16 1.0:0 1.14:-62 2.0:-62", ".3:-10 .7:18 1.04:0 1.2:-84 2.0:-84", ".3:-10 .7:18 1.08:0 1.26:-100 2.0:-100")
    end = made["cade"]["tracks"]
    parts = tuple(crest) + tuple(spine) + beard + tuple(b.turn) + ("flower",)
    keep = {"tracks": {k: v for k, v in end.items() if k.split(".")[0] in parts}}
    # Si rialza: come una pianta che cerca il sole: prima il fiore si riapre, da solo, e sale; dietro sale il collo; poi le zampe, una per volta. Gli ultimi a svegliarsi sono i figli, con uno sbadiglio.
    made["si_rialza"] = rise(r, keep, 1.9, (0.1, 0.55), x="0:-42 .4:-42 .7:-20 .92:-28 1.35:0", y="0:-33 .6:-33 .82:-24 .92:-26 1.2:2 1.35:0", squash="0:.13 .6:.13 1.0:.02 1.2:0", kneel="0:10 .5:10 .8:0", dive=".6:0 .84:7 .95:6 1.15:0", hn_x="0:-34 .6:-34 .7:0", hn_y=".6:0 .65:9 .7:0", hf_x="0:-30 .72:-30 .82:0", hf_y=".72:0 .77:9 .82:0", fn_x="0:-6 .9:-6 1.02:0", fn_y=".9:0 .96:14 1.02:0", ff_x="0:-28 1.02:-28 1.14:0", ff_y="0:0 1.02:0 1.08:14 1.14:0",
        **mine("0:1 .5:1 .56:0 1.2:0 1.23:1 1.3:0"), **layers(b.closed(".2:0 .5:-.2 .8:0"), whisk(".4:0 .6:16 .9:0"), {"lid_k4": "0:1 1.3:1 1.35:0", "lid_k1": "0:1 1.18:1 1.22:0", "lid_k3": "0:1 1.42:1 1.46:0", "lid_k2": "0:1 1.06:1 1.1:0"}, {"k4": "0:16 .9:16 1.3:0", "k1": "0:24 .9:24 1.2:0", "k3": "0:-24 .9:-24 1.4:0", "k2": "0:-14 .9:-14 1.15:0"},
                 {f"{k}_lungo": f"0:-.14 {t}:-.14 {t + .16:.2f}:.24 {t + .3:.2f}:0" for k, t in (("k4", 1.3), ("k1", 1.18), ("k3", 1.42), ("k2", 1.06))}, {"show_k2_lungo": "0:0 1.08:0 1.085:60 1.3:60 1.305:0", "show_k3_lungo": "0:0 1.44:0 1.445:60 1.64:60 1.645:0"}))
    neck["si_rialza"] = ("0:80 .3:80 .7:14 .95:24 1.2:-6 1.4:0", "0:90 .24:90 .62:16 .95:36 1.2:-8 1.42:0", "0:84 .18:84 .56:10 .95:40 1.2:-8 1.44:0", "0:14 .1:14 .4:-36 .6:-30 .95:16 1.22:-14 1.46:0", "0:90 .14:90 .46:10 .66:-24 .98:10 1.26:-6 1.48:0")
    tail["si_rialza"] = ("0:-30 .6:-30 1.0:8 1.3:0", "0:-40 .62:-40 1.03:10 1.35:0", "0:-62 .64:-62 1.06:12 1.4:0", "0:-84 .66:-84 1.09:10 1.45:0", "0:-100 .68:-100 1.12:10 1.5:0")
    # Stanco: il collo non regge piu' il fiore: pende fino a terra e ogni tanto ci riprova, un palmo, e ricade. I figli dormono uno sull'altro; uno solo e' sveglio e lo guarda.
    do("stanco", 4.0, loop=True, y=lambda t: -13.0 + 2.0 * np.sin(TAU * 2 * t), squash=lambda t: 0.06 - 0.02 * np.sin(TAU * 2 * t), kneel=4.0, fn_x=12.0, ff_x=10.0, **mine("0:1 1.9:1 1.96:0 2.5:0 2.6:1 4.0:1"), **layers(b.closed("0:.9 1.9:.9 2.2:.4 2.6:.9 4.0:.9"), {"flower_giro": wave(4.0, 0.2, 2, 26.0), "flower_lungo": -0.12, "flower_largo": wide(-0.12)}, whisk(wave(3.0, 0.2, 2, -14.0)), q.lowered(0.6), p.lowered(0.5), shut(1.0, who=("k1", "k3", "k4")), {"k1": wave(2.0, 0.2, 2, 16.0), "k4": wave(2.0, 0.3, 2, 10.0), "k3": wave(2.0, 0.1, 2, 20.0), "k2": "0:-8 1.8:-8 2.2:10 2.7:10 3.2:-8 4.0:-8", "lid_k2": "0:0 .8:0 .84:1 .92:0 3.4:0 3.44:1 3.52:0 4.0:0"}))
    lift = lambda low, high: f"0:{low} 1.7:{low} 2.15:{high} 2.4:{high + 1} 2.75:{low + 3} 3.0:{low} 4.0:{low}"
    neck["stanco"] = ([lift(36, 26), wave(1.5, 0.0, 2)], [lift(68, 48), wave(2.0, 0.05, 2)], [lift(92, 62), wave(2.0, 0.1, 2)], [lift(64, 34), wave(2.0, 0.15, 2)], [lift(4, -10), wave(3.0, 0.2, 2)])
    tail["stanco"] = (wave(1.5, 0.1, 2, -26.0), wave(2.0, 0.15, 2, -30.0), wave(2.5, 0.2, 2, -34.0), wave(3.0, 0.25, 2, -20.0), wave(3.0, 0.3, 2, -10.0))
    # Impaurito: il collo rientra a esse, il fiore serrato, la testa stretta al petto; i figli si sono ritirati tutti nella coda, che si e' chiusa su se stessa. Trema solo un po': ha una dignita'.
    shiver = lambda size, late=0.0: lambda t: size * np.sin(TAU * 10 * t + late)
    do("teme", 1.0, loop=True, x=lambda t: -14.0 + shiver(0.8)(t), y=-9.0, squash=0.05, rear=3.0, fn_x=-12.0, ff_x=-14.0, hn_x=6.0, hf_x=6.0, **mine("0:0 .55:0 .58:1 .66:0 1.0:0"), **layers(b.closed(1.15), {"flower_lungo": -0.15, "flower_largo": wide(-0.15)}, whisk(lambda t: -16.0 + shiver(3.0)(t)), q.raised(lambda t: 0.8 + 0.1 * np.sin(TAU * 10 * t), 0.0), p.raised(0.9), big(-0.45, who=("k1", "k3", "k4")), big(lambda t: -0.3 + 0.12 * np.sin(TAU * t), who=("k2",)), shut(1.0, who=("k1", "k3", "k4")), each("{}", shiver(5.0, 2.0))))
    neck["teme"] = (lambda t: -26.0 + shiver(0.8)(t), lambda t: -8.0 + shiver(1.0, 0.4)(t), lambda t: 24.0 + shiver(1.0, 0.8)(t), lambda t: 34.0 + shiver(1.2, 1.2)(t), lambda t: 26.0 + shiver(1.6, 1.6)(t))
    tail["teme"] = (lambda t: 34.0 + shiver(0.8, 0.5)(t), lambda t: 54.0 + shiver(1.0, 1.0)(t), lambda t: 66.0 + shiver(1.2, 1.5)(t), lambda t: 60.0 + shiver(1.5, 2.0)(t), lambda t: 50.0 + shiver(2.0, 2.5)(t))
    # Pronto: il collo caricato indietro come una mazza sulla spalla, il fiore chiuso a pugno, un piede che raspa. Dietro i figli fanno la guardia: due guardano avanti, due indietro.
    do("pronto", 1.6, loop=True, y=wave(1.4, 0.0, 2, -5.0), x=wave(1.2, 0.1, 1, -6.0), dive=3.0, fn_x="0:8 .5:8 .7:16 .85:-6 1.0:16 1.15:-6 1.3:8 1.6:8", fn_y="0:0 .5:0 .6:10 .7:0 .9:0 .95:9 1.0:0 1.2:0 1.25:7 1.3:0 1.6:0", ff_x=10.0, hn_x=-8.0, hf_x=-6.0, **mine(0.0), **layers(b.closed(wave(0.1, 0.0, 2, 0.95)), whisk(wave(3.0, 0.1, 2, 14.0)), q.raised(wave(0.1, 0.0, 2, 0.7), 0.03), p.raised(0.5), {"k1": wave(5.0, 0.0, 2, 8.0), "k4": wave(5.0, 0.2, 2, 6.0), "k2": wave(5.0, 0.4, 2, -4.0), "k3": wave(5.0, 0.6, 2, -14.0)}, big(wave(0.05, 0.1, 2, 0.06))))
    neck["pronto"] = (wave(2.0, 0.0, 2, -16.0), wave(2.5, 0.08, 2, -26.0), wave(3.0, 0.16, 2, -22.0), wave(3.0, 0.24, 2, 2.0), wave(3.0, 0.32, 2, 16.0))
    tail["pronto"] = (wave(2.0, 0.1, 2, 14.0), wave(3.0, 0.2, 2, 18.0), wave(4.0, 0.3, 2, 6.0), wave(5.0, 0.4, 2, -10.0), wave(5.0, 0.5, 2, -16.0))
    # Contento: ride sotto i baffi: la testa sobbalza, il fiore frulla. I figli saltano a turno sulla coda come i tasti di un pianoforte.
    do("esulta", 1.1, y=".1:-3 .2:1 .3:-3 .4:1 .5:-3 .6:1 .72:-3 .85:0", **mine(".1:0 .13:1 .82:1 .86:0"), **layers(b.closed(".12:.4 .28:-.05 .8:-.05 1.0:0"), b.flutter([".15~.85:0:9:.12"]), whisk(".12:0 .22:20 .34:4 .46:20 .58:4 .7:20 .95:0"), maw(".14:0 .145:60 .8:60 .805:0"),
       {f"{k}_y": " ".join(f"{t + d:.2f}:{v}" for t in (.1, .46) for d, v in ((i * .09, 0), (i * .09 + .08, 17), (i * .09 + .17, 0))) for i, k in enumerate(("k3", "k2", "k1", "k4"))}, sing(".12:0 .125:60 .9:60 .905:0", 0.6)))
    neck["esulta"] = (".12:5 .24:-6 .8:-4 1.02:0", ".12:8 .26:-8 .8:-6 1.03:0", ".12:8 .28:-8 .8:-6 1.04:0", ".12:8 .22:-14 .34:-2 .46:-14 .58:-2 .7:-14 .85:-4 1.05:0", ".12:6 .2:-22 .31:4 .42:-22 .53:4 .64:-22 .75:2 1.06:0")
    tail["esulta"] = (".12:-6 .3:12 .8:10 1.0:0", ".12:-8 .32:14 .8:12 1.02:0", ".12:-8 .34:0 .8:0 1.03:0", ".12:-4 .36:-22 .8:-20 1.04:0", ".12:0 .38:-30 .8:-28 1.05:0")
    # Vinto: si drizza sulle zampe di dietro, enorme, e apre il fiore al cielo: resta li', senza muoversi, come un monumento. I figli alzano la coda e fanno la hola.
    do("trionfa", 1.6, x=".14:4 .4:-22 1.05:-22 1.4:0", y=".14:-8 .4:0 1.05:0 1.22:-9 1.4:0", rear=".14:-3 .42:33 .6:31 1.0:33 1.2:-2 1.35:0", front=".14:0 .22:1 1.08:1 1.17:0", fn_x=".2:0 .42:10 1.05:10 1.2:0", fn_y=".2:0 .4:8 1.05:8 1.17:0", ff_x=".2:0 .42:-4 1.05:-4 1.2:0", fn_g=".2:0 .42:34 1.05:34 1.18:0", ff_g=".2:0 .42:18 1.05:18 1.18:0", **mine(".3:0 .34:1 1.05:1 1.1:0"),
       **layers(b.closed(".14:.9 .3:.8 .5:-.06 1.05:-.06 1.35:0"), {k: ".3:0 .52:.32 .78:.24 1.0:.32 1.3:0" for k in ("flower_lungo",)}, {"flower_largo": wide(".3:0 .52:.32 .78:.24 1.0:.32 1.3:0")}, whisk(".2:0 .46:18 1.0:18 1.3:0"), q.raised(".2:0 .46:.8 1.0:.8 1.3:0", 0.02), maw(".4:0 .405:60 1.05:60 1.055:0"), even({f"{k}_{c}": f".3:0 {.44 + i * .1:.2f}:.34 {.6 + i * .1:.2f}:0 {.78 + i * .08:.2f}:.3 {.92 + i * .08:.2f}:0" for i, k in enumerate(("k3", "k2", "k1", "k4")) for c in ("lungo", "largo")}), sing(".4:0 .405:60 1.1:60 1.105:0", 1.2)))
    neck["trionfa"] = (".14:16 .42:-14 1.05:-14 1.22:14 1.45:0", ".14:26 .44:-8 1.05:-8 1.24:24 1.47:0", ".14:32 .46:-4 1.05:-4 1.26:28 1.49:0", ".14:20 .48:-46 1.05:-46 1.28:22 1.51:0", ".14:0 .5:-38 1.05:-38 1.3:14 1.53:0")
    tail["trionfa"] = (".14:-14 .42:-20 1.05:-20 1.25:6 1.45:0", ".14:-14 .44:0 1.05:0 1.27:8 1.47:0", ".14:-10 .46:8 .7:14 .9:2 1.05:8 1.29:8 1.49:0", ".14:-4 .48:-20 .72:-10 .92:-28 1.05:-20 1.31:8 1.51:0", ".14:0 .5:-34 .74:-24 .94:-42 1.05:-34 1.33:8 1.53:0")
    # Sussulta: il fiore si chiude di scatto, tac, e il collo si raddrizza; i figli spariscono e resta fuori solo quello in cima, che controlla.
    do("sussulta", 0.7, x="^.05:-10 .3:-8 .6:0", y="^.05:5 .12:-2 .3:-1 .6:0", **mine("0:0 .34:0 .37:1 .44:0"), **layers(b.closed("^.05:1.2 .32:1.0 .62:0"), {"flower_lungo": "^.05:-.15 .3:-.05 .6:0", "flower_largo": wide("^.05:-.15 .3:-.05 .6:0")}, whisk("^.05:26 .2:12 .6:0"), q.raised("^.05:1.2 .3:.8 .6:0", 0.0), p.raised("^.05:1.2 .3:.8 .6:0", 0.0), big("^.05:-.5 .3:-.5 .46:.06 .56:0", 0.6, ("k1", "k3", "k4")), {"k2_lungo": "^.05:.3 .2:.1 .55:0", "k2": "^.05:0 .16:14 .3:-14 .46:0"}, maw("^.04:60 .16:60 .165:0")))
    neck["sussulta"] = ("^.05:-12 .2:-10 .6:0", "^.055:-16 .2:-12 .61:0", "^.06:-18 .2:-12 .62:0", "^.065:-34 .2:-22 .63:0", "^.07:-30 .16:-6 .26:-16 .64:0")
    tail["sussulta"] = ("^.05:24 .2:18 .58:0", "^.055:30 .2:22 .59:0", "^.06:8 .2:8 .6:0", "^.065:-14 .2:-8 .61:0", "^.07:-20 .2:-10 .62:0")
    for title in made:
        aimed(made[title], recipe, "body", NECK, neck[title])
        aimed(made[title], recipe, "hips", TAIL, tail[title])
        # Il bocciolo si abbassa verso il collo, comunque il collo sia girato.
        t, turn = made[title]["tracks"], rig_cactus.frame(recipe, made[title])[2]
        for bone in ("flower", "heart"):
            deep, way = np.asarray(t.get(f"{bone}.y", 0.0), float), np.radians(turn["arch"])
            t[f"{bone}.x"], t[f"{bone}.y"] = deep * np.sin(way), deep * np.cos(way)
    rig_cactus.grounded(made, recipe, recipe.EDGES, 0.0, {"cade": "0:0 .5:0 .9:1 2.0:1", "si_rialza": "0:1 .5:1 .8:0 1.9:0"}, 1.0)
    thrown(made, recipe)
    quicken(made, "cade", 1.0)      # chi lo guarda da nemico lo vede a terra poco piu' di un secondo: deve arrivarci
    return snapped(made, half=False)


def thrown(made, recipe):
    """Il figlio in punta che parte da solo; e i quattro che partono insieme: un mucchio solo, con uno davanti, uno sopra, uno sotto e uno dietro."""
    rig_cactus.flown(made, recipe, "morde", "k1", ".435:0 .46:1 .66:1 .68:0", ".43:50 .46:86 .52:112 .6:134 .66:150", ".43:196 .46:176 .52:142 .6:98 .66:70", ".43:0 .66:-250")
    clip = made["soffia"]
    s = clip["seconds"]
    x, y = curve(s, ".4:20 .43:70 .5:150 .6:200 .68:232"), curve(s, ".4:190 .43:186 .5:158 .6:122 .68:96")
    hold, giro = curve(s, ".395:0 .435:1 .68:1 .684:0"), curve(s, ".4:0 .68:40")
    _, at, turn, _ = rig_cactus.frame(recipe, clip)
    for k, (spot, mid) in PLACE.items():
        # Il mucchio gira appena in avanti tutto intero; ognuno resta al suo posto.
        a = np.radians(giro)
        way = np.array([spot[0] * 1.3 - mid[0] * 1.3, spot[1] * 1.3 - mid[1] * 1.3])
        px, py = x + way[0] * np.cos(a) + way[1] * np.sin(a), y - way[0] * np.sin(a) + way[1] * np.cos(a)
        rig_cactus.add(clip, k, hold * (128.0 - px - at[k][:, 0]), hold * (py - at[k][:, 1]))
        clip["tracks"][f"{k}.giro"] = np.asarray(clip["tracks"].get(f"{k}.giro", 0.0), float) + hold * (giro - turn[k])
