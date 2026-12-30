"""Vespa perforatrice, stadio 3: la regina lanciere. Pesa e comanda: non ha fretta, si fa largo. Le due guaine sono una tenaglia attorno
all'ago: si spalancano per minacciare, agganciano la preda, e in mezzo affonda l'ago; piantate per terra le fanno da sgabello."""

import numpy as np

from rig_core import smooth_shape
from rig_float import afloat, stride
from rig_four import TAU, book, follow, rise
from rig_moves import wave
from rig_wasp import LILAC, MINT, PETROL, STEEL, add, buzz, chain, even, grown, hide, level, pin, shoot

HOVER = 8.0
TAIL = {"ab1": 0.34, "ab2": 0.24, "ab3": 0.2, "ab4": 0.22}
WINGS = ("wing_near", "wing_low", "wing_far", "wing_fin")


# --- Gli effetti ---

def lunge(part):
    """La stoccata: una lancia di luce sola, a punta davanti e a coda di rondine dietro, tutta attorno all'ago. Perno a meta'."""
    x, y = 180.0, 128.0
    for k, color in enumerate((PETROL, LILAC, STEEL)):
        w, d = 25.0 - 7.0 * k, 9.0 * k
        part.fill([(x - 138 + 1.7 * d, y), (x - 96 + d, y - 0.52 * w), (x - 54, y - w), (x - 14, y - 0.66 * w), (x + 34 - 1.6 * d, y - 0.9 * w), (x + 6, y), (x + 34 - 1.6 * d, y + 0.9 * w), (x - 14, y + 0.66 * w), (x - 54, y + w), (x - 96 + d, y + 0.52 * w)], color)
    return part.stroke([(x - 8, y), (x - 112, y)], 3.0, MINT)


def comet(part):
    """La scia della picchiata: una fiammata sola che parte dalla punta e si sfrangia in tre code lassu', dietro al corpo. Perno a meta'."""
    for k, color in enumerate((PETROL, LILAC, (226, 226, 250))):
        spot = lambda u, v: (-7.0 + u * 270.0 + 9.0 * k * (1 - 2 * u), 128.0 + v * (1 - 0.16 * k))
        left, right = [spot(u, -52.0 * u ** 0.62) for u in np.linspace(0, 0.72, 14)], [spot(u, 52.0 * u ** 0.62) for u in np.linspace(0.72, 0, 14)]
        part.fill(left + [spot(0.86, -34), spot(0.68 - 0.05 * k, -20), spot(1.0 - 0.05 * k, 0), spot(0.68 - 0.05 * k, 20), spot(0.86, 34)] + right, color)
    return part


def blade(part):
    """La grande lama che parte: una foglia d'acciaio col filo e la nervatura, e la sua coda. Perno a meta'."""
    x, y = 138.0, 128.0
    part.fill(smooth_shape([(x - 20, y - 20), (x + 30, y - 16), (x + 84, y - 3), (x + 98, y), (x + 84, y + 3), (x + 30, y + 16), (x - 20, y + 20)]), PETROL)
    part.fill(smooth_shape([(x - 20, y - 16), (x + 28, y - 11), (x + 76, y - 1.6), (x + 88, y), (x + 76, y + 1.6), (x + 28, y + 11), (x - 20, y + 16)]), LILAC)
    part.stroke([(x, y), (x + 62, y)], 3.4, STEEL)
    leaf = [(x - 118, y), (x - 84, y - 18), (x - 40, y - 30), (x - 8, y - 27), (x + 8, y - 34), (x + 4, y - 12), (x + 14, y), (x + 4, y + 12), (x + 8, y + 34), (x - 8, y + 27), (x - 40, y + 30), (x - 84, y + 18)]
    part.fill(leaf, (228, 232, 250), 5.0)
    part.fill([(x - 108, y + 1), (x - 82, y + 14), (x - 40, y + 25), (x - 8, y + 22), (x + 2, y + 25), (x - 2, y + 10), (x + 8, y + 1)], (146, 150, 202))
    part.stroke([(x - 104, y), (x + 6, y)], 3.6, PETROL).stroke([(x - 80, y - 12), (x - 40, y - 22), (x - 12, y - 20)], 3.0, (255, 255, 255))
    return part


# --- Il corpo ---

def tail(how, lag=0.012):
    """L'addome, in gradi in tutto: + = indietro e in su, - = avanti sotto la pancia."""
    return chain(TAIL, how, lag)


def tongs(how, near=1.0, far=1.0):
    """Le guaine: + = si spalancano, - = si stringono sull'ago."""
    return {"claw_near": both(how, near), "claw_far": both(how, -far)}


def both(how, share):
    if isinstance(how, list):
        return [both(one, share) for one in how]
    if callable(how):
        return lambda p: share * how(p)
    if isinstance(how, str):
        made = []
        for pair in how.split():
            at, value, *rest = pair.split(":")          # anche un tremito: da~a:attorno:quanto:ogni
            made.append(":".join([at, f"{float(value) * share:.3f}"] + [f"{float(v) * abs(share):.3f}" for v in rest[:1]] + rest[1:]))
        return " ".join(made)
    return how * share


def shake(much, times, late=0.0):
    return lambda p: much * np.sin(TAU * (times * p + late))


def wings(s, much="0:1", spread=0.0, sweep=0.0, loop=False, beats=13.0, **own):
    """Il ronzio delle quattro ali; spread = quanto si aprono a ventaglio; sweep = tutte insieme (+ = verso la testa)."""
    fan = {"wing_near": 0.5, "wing_low": -0.55, "wing_far": 0.35, "wing_fin": 1.0}
    made = add(buzz(s, much, beats, loop, (9.0, 8.0, 7.0, 8.0), WINGS, 0.27), {n: both(spread, k) for n, k in fan.items()}, {n: sweep for n in WINGS})
    return add(made, own)


def horns(how, lag=0.025):
    """Le antenne (+ = in avanti e in giu')."""
    return add(follow({"ear_near": 0.55, "ear_near2": 0.5}, how, lag), follow({"ear_far": 0.5, "ear_far2": 0.45}, how, lag * 1.3))


def legs(swing=0.0, tuck=0.0, lag=0.02):
    """Le due zampe: swing + = all'indietro; tuck = raccolte."""
    return add(follow({"fn1": 0.7, "fn2": 0.4}, swing, lag), follow({"ff1": 0.65, "ff2": 0.45}, swing, lag * 1.5), follow({"fn1": 34.0, "fn2": -72.0, "ff1": 40.0, "ff2": -84.0}, tuck, 0.0))


def jaws(how):
    """Le mandibole (gradi: + = aperte)."""
    return {"jaw_near": both(how, 1.0), "jaw_far": both(how, -0.7)}


def clips(r, bones):
    made, do = book(r)
    # Ferma: sospesa, larga. L'addome pende e dondola piano; ogni tanto le tenaglie scattano, clac, e lei gira lo sguardo.
    do("fermo", 5.0, loop=True, y=wave(3.6, 0.0, 2), rear=wave(2.0, 0.2, 2), head=[wave(1.6, 0.35, 2), "0:0 1.4:0 1.8:8 2.8:7 3.3:-4 4.0:-3 4.6:0 5.0:0"], **tail(wave(6.0, 0.2, 2)), needle=wave(2.0, 0.4, 2), **tongs("0:4 1.0:8 2.0:4 2.5:22 2.62:-9 2.74:7 2.86:-6 3.1:0 4.0:7 5.0:4"), crest="0:0 1.6:0 2.0:9 3.0:8 3.6:0 5.0:0",
       **legs(wave(4.0, 0.3, 2)), **horns(["0:0 1.2:7 2.2:-12 3.2:-6 4.0:6 5.0:0"]), **jaws("0:0 2.5:0 2.62:14 2.8:0 3.7:0 3.85:9 4.0:0 5.0:0"), **wings(5.0, "0:1 5.0:1", wave(4.0, 0.0, 2), loop=True), lid="0:0 .9:0 .99:1 1.07:1 1.18:0 3.3:0 3.4:1 3.46:1 3.58:0 5.0:0")
    # Cammina: avanza pesante, un colpo d'ali e via; l'addome le va dietro come un pendolo e la tenaglia si apre a ogni passo.
    do("cammina", 1.1, loop=True, y="0:-5 .3:9 .6:3 .85:-6 1.1:-5", x="0:-3 .35:4 .8:0 1.1:-3", dive="0:9 .3:4 .65:12 1.1:9", head="0:-6 .3:2 .65:-9 1.1:-6", **tail("0:30 .28:2 .6:26 .85:40 1.1:30"), needle="0:6 .35:-10 .7:8 1.1:6", **tongs("0:0 .3:20 .6:4 .8:-6 1.1:0"), crest="0:-4 .3:5 .7:-6 1.1:-4",
       **legs("0:18 .3:-8 .65:20 1.1:18"), **horns("0:-16 .3:8 .7:-20 1.1:-16"), **wings(1.1, "0:1 .15:1.6 .5:1 1.1:1", "0:0 .15:14 .4:-8 .8:6 1.1:0", loop=True))
    # Da élite: si fa largo. Avanza a fronte alta, la cresta su, e a ogni bracciata la tenaglia si spalanca e si richiude, clac, davanti a tutti.
    do("incede", 1.3, loop=True, y="0:-3 .3:7 .65:2 .95:-6 1.3:-3", x="0:-4 .4:5 .9:1 1.3:-4", rear="0:14 .35:20 .7:10 1.3:14", head="0:12 .35:4 .62:16 .9:14 1.3:12", **tail("0:6 .3:-10 .52:-22 .68:2 .95:14 1.3:6"), needle="0:0 .5:-10 .66:8 1.3:0", **tongs("0:10 .3:30 .5:44 .6:-12 .72:4 1.3:10"),
       crest="0:8 .4:16 .62:4 .95:10 1.3:8", **legs("0:10 .35:-10 .7:14 1.3:10"), **horns("0:-10 .4:6 .64:-18 1.3:-10"), **jaws("0:4 .5:18 .62:-3 1.3:4"), **wings(1.3, "0:1 .2:1.5 .6:1 1.3:1", "0:8 .2:20 .55:-6 .9:6 1.3:8", loop=True))
    # Corre: bassa di fronte, cresta e mandibole davanti, l'addome steso dietro con la tenaglia chiusa.
    do("corre", 0.6, loop=True, y=wave(5.0, 0.1, 1, -12.0), x=wave(3.0, 0.35, 1), dive=wave(4.0, 0.0, 1, 17.0), head=wave(4.0, 0.3, 1, -14.0), **tail(wave(11.0, 0.2, 1, 78.0)), needle=wave(6.0, 0.45, 1, 16.0), **tongs(wave(7.0, 0.5, 1, -10.0)), crest=wave(4.0, 0.4, 1, -10.0),
       **legs(wave(8.0, 0.3, 1, 38.0), 0.35), **horns(wave(8.0, 0.35, 1, -46.0)), **jaws(8.0), **wings(0.6, "0:1.3 .6:1.3", -6.0, wave(5.0, 0.0, 1, -10.0), loop=True))
    # Galoppa: carica a testa bassa come un ariete, tutta tesa dietro la cresta; le ali battono larghe tutte insieme.
    do("galoppa", 0.42, loop=True, y=wave(7.0, 0.0, 1, -26.0), x=wave(4.0, 0.25, 1), dive=wave(5.0, 0.1, 1, 30.0), head=wave(5.0, 0.35, 1, -10.0), **tail(wave(13.0, 0.3, 1, 92.0)), needle=wave(8.0, 0.55, 1, 30.0), **tongs(wave(6.0, 0.6, 1, -14.0)), crest=wave(4.0, 0.5, 1, -16.0),
       **legs(wave(8.0, 0.4, 1, 52.0), 0.6), **horns(wave(9.0, 0.4, 1, -66.0)), **jaws(16.0), **wings(0.42, "0:.8 .42:.8", 0.0, wave(20.0, 0.0, 1, 4.0), loop=True, beats=14.3))
    # Colpisce: si tira indietro con la tenaglia spalancata; avanti: le guaine agganciano, si chiudono, e l'ago affonda in mezzo. Poi strappa.
    do("morde", x=".12:-8 .34:-30 .4:-6 .46:34 .6:38 .7:20 .84:-6 1.02:0", y=".12:6 .34:18 .46:6 .6:4 .78:12 1.0:0", dive=".12:4 .34:16 .4:0", rear=".36:0 .46:52 .6:54 .72:30 .86:-6 1.02:0", head=".12:-6 .34:-22 .46:36 .6:40 .7:18 .86:-5 1.0:0", **tail(".12:16 .34:74 .4:30 .46:-6 .6:-10 .72:14 .86:-8 1.04:0", 0.008),
       needle=".12:-6 .34:-26 .46:4 .6:4 .8:-6 1.0:0", **even("needle", ".12:0 .34:-.2 .43:-.1 .48:.3 .6:.24 .72:0"), **tongs(".12:14 .34:74 .42:70 .47:-6 .52:-14 .62:-12 .72:40 .84:-6 .96:3 1.05:0"), crest=".12:-4 .34:22 .46:-14 .62:-8 .8:5 1.0:0", **legs(".34:-34 .46:40 .6:30 .8:-10 1.0:0"), **horns(".12:8 .34:36 .46:-50 .62:-24 .8:10 1.0:0"), **jaws(".2:0 .34:30 .47:-6 .6:-6 .7:20 .85:0"),
       **wings(1.15, "0:1 .3:1.7 .42:.8 .48:.5 .62:1.4 1.0:1", ".12:6 .34:26 .46:-16 .6:-10 .8:6 1.0:0", ".34:8 .46:-20 .6:-14 .8:0"), lid=".3:0 .36:.4 .46:0")
    # Piomba: su, di traverso, la tenaglia si chiude e lei diventa una punta sola; giu' in diagonale; piantata, si schiaccia, e si strappa via.
    do("piomba", y=".12:-8 .3:34 .46:88 .54:90 .68:10 .75:4 .84:14 .92:10 1.04:34 1.22:0", x=".12:-4 .3:-20 .46:-40 .54:-40 .68:40 .92:40 1.06:12 1.25:0", rear=".12:-8 .3:22 .46:26 .54:14 .62:0", dive=".56:0 .68:2 .75:14 .84:4 .92:10 1.02:0", head=".12:8 .3:20 .5:22 .62:14 .68:4 .75:-22 .86:4 .96:-6 1.1:0", **tail(".12:-14 .3:30 .46:-16 .56:2 .68:4 .75:-14 .84:10 .92:0 1.05:-20 1.2:6 1.32:0", 0.006),
       needle=".3:-8 .5:0", **even("needle", ".5:0 .6:.16 .68:.1 .74:-.26 .92:-.2 1.0:.06 1.12:0"), **tongs(".12:6 .3:56 .46:40 .53:-16 .68:-16 .73:50 .84:30 .92:44 1.05:-8 1.2:4 1.32:0"), crest=".3:16 .5:-10 .68:-20 .76:18 .9:4 1.1:0", **legs(".3:-24 .5:20 .66:46 .75:-20 .9:0", ".3:0 .5:.5 .66:.5 .74:0"), **horns(".12:14 .3:-14 .5:-30 .66:-66 .75:40 .88:8 1.05:-14 1.25:0"), **jaws(".3:20 .5:0 .7:26 .9:8 1.05:0"),
       **wings(1.4, "0:1 .2:1.8 .48:1.4 .54:0 .68:0 .74:1.7 1.05:1.6 1.25:1", ".12:-8 .3:18 .5:10 .58:-6 .72:14 .95:6 1.2:0", ".12:0 .3:10 .5:0 .72:0", wing_near=".5:0 .58:22 .68:22 .75:-10 .9:0", wing_low=".5:0 .58:54 .68:56 .75:-14 .9:0", wing_far=".5:0 .58:-34 .68:-36 .75:12 .9:0", wing_fin=".5:0 .58:-46 .68:-50 .75:14 .9:0"), lid=".5:0 .56:.4 .68:.4 .72:0")
    # Soffia: porta la tenaglia davanti e la apre a tridente; le tre punte tremano; si chiude di colpo e parte una lama sola, enorme.
    do("soffia", x=".12:-6 .26:-14 .33:-20 .38:14 .48:-24 .64:-16 .82:-2 .96:0", y=".12:4 .26:12 .33:12 .46:18 .66:6 .9:0", rear=".1:16 .24:44 .33:50 .38:36 .48:62 .64:38 .84:-5 1.0:0", head=".1:12 .24:34 .33:40 .38:22 .48:38 .64:26 .84:-3 1.0:0", **tail(".1:16 .24:-4 .33:2 .38:-12 .48:24 .64:2 .84:-8 1.0:0", 0.006), needle=[".24:0", ".14~.34:0:4:.04"],
       **tongs([".1:20 .24:58 .33:72 .365:-14 .46:10 .6:26 .8:-4 .95:0", ".16~.33:0:5:.035"]), **even("needle", ".2:0 .33:-.24 .37:.12 .5:0"), crest=".12:0 .3:26 .38:-12 .5:12 .7:0", **legs(".12:-10 .3:-30 .38:26 .5:-20 .8:4 .95:0", ".12:0 .26:.4 .4:0"), **horns(".12:12 .3:34 .38:-46 .5:-10 .72:8 .95:0"), **jaws(".1:0 .3:26 .37:-5 .5:10 .7:0"),
       **wings(1.15, "0:1 .2:1.6 .33:2 .4:.6 .55:1.5 .9:1", ".12:4 .3:24 .37:-18 .5:12 .8:0", ".3:6 .38:22 .5:-6 .75:0"), lid=".2:0 .32:.5 .35:0")
    # Posa: ci si siede sopra. Le guaine si piantano a cavalletto, l'ago scende in mezzo e trivella, su e giu', su e giu'.
    do("posa", y=".1:14 .22:12 .28:0 .5:-3 .58:-4 .68:20 .84:-3 1.0:0", x=".1:-8 .26:6 .58:6 .72:0", rear=".1:10 .24:16 .5:20 .58:20 .7:6 .84:-4 1.0:0", head=".1:8 .26:34 .5:40 .58:40 .7:0 .84:-4 1.0:0", **tail(".1:44 .24:30 .5:28 .58:28 .7:52 .84:-6 1.0:0", 0.006), needle=".1:0 .24:14 .58:14 .72:0", **even("needle", ".22:-.36 .3:-.36 .345:.1 .39:-.3 .435:.12 .48:-.3 .53:.14 .6:.1 .68:-.1 .8:0"),
       claw_near=".1:40 .24:24 .28:36 .58:38 .7:-10 .85:3 1.0:0", claw_far=".1:-20 .24:-8 .28:4 .58:2 .7:18 .85:-3 1.0:0", crest=".26:-6 .58:-10 .7:16 .9:0", **legs(".12:-20 .3:-34 .56:-34 .7:24 .9:0"), **horns(".12:-14 .28:28 .56:36 .7:-28 .9:4 1.0:0"), **jaws(".28:0 .34:10 .58:10 .66:0"), **wings(1.15, "0:1 .15:1.5 .3:.8 .34:1.5 .56:1.6 .75:1.5 1.0:1", ".26:-10 .56:-14 .7:16 .9:0", ".26:-10 .56:-14 .7:6 .9:0"), lid=".3:0 .36:.4 .56:.4 .62:0")
    # Chiama: si alza e si fa enorme. Le quattro ali si spalancano e vibrano, la cresta in alto, la tenaglia aperta a corona.
    do("chiama", y=".12:-14 .28:22 .5:30 .86:34 1.0:-5 1.18:0", x=".12:4 .3:-6 .86:-6 1.05:0", rear=".12:-14 .28:24 .5:30 .86:38 1.0:-6 1.18:0", head=".12:16 .28:-10 .5:-16 .86:-24 .98:8 1.15:0", **tail([".12:30 .28:20 .5:14 .86:14 .98:-14 1.15:0", ".3~.86:0:9:.02"]), needle=".12:-10 .3:14 .86:14 1.0:-6 1.15:0", **tongs([".12:-12 .28:64 .5:72 .86:72 .94:-14 1.04:8 1.16:0", ".3~.86:0:3:.045"]), crest=[".12:-22 .28:32 .5:36 .86:36 1.0:-6 1.15:0", ".3~.86:0:3:.045"],
       **legs(".12:14 .28:-36 .86:-40 1.0:14 1.18:0"), **horns([".12:30 .28:-34 .5:-40 .86:-40 1.0:14 1.2:0", ".3~.86:0:4:.05"]), **jaws(".12:-4 .26:32 .5:26 .6:34 .86:30 .96:0"), **wings(1.3, "0:1 .15:.4 .3:1.1 .86:1.1 1.0:1.4 1.2:1", ".12:-26 .28:44 .5:50 .86:50 1.0:-10 1.18:0", ".12:-10 .28:0", beats=22.0), lid=".08:0 .14:1 .2:1 .27:0")
    # Incita: la lancia si alza e si abbassa davanti a tutti: la'. E due clac di tenaglia: avanti!
    do("incita", y=".14:16 .34:22 .5:4 .7:8 1.0:8 1.3:0", x=".14:-8 .34:-16 .5:20 .7:16 1.05:16 1.35:0", rear=".14:30 .34:70 .5:42 .6:46 1.05:44 1.3:0", head=".14:14 .34:40 .5:30 .62:36 .74:30 .86:36 1.05:32 1.3:0", **tail(".14:0 .34:-44 .5:4 .6:-4 1.05:-2 1.25:6 1.42:0"), needle=".34:-20 .5:6 .62:0", **tongs(".14:10 .34:-12 .52:-10 .66:46 .74:-14 .86:48 .94:-14 1.08:18 1.3:0"), crest=".14:10 .34:28 .5:-6 .66:12 .74:-2 .86:14 .96:0 1.3:0",
       **legs(".34:-20 .5:20 .8:-10 1.3:0", ".14:0 .34:.4 1.05:.4 1.3:0"), **horns(".34:-26 .5:30 .74:16 .9:28 1.1:12 1.4:0"), **jaws(".5:0 .66:24 .74:-4 .86:26 .94:-4 1.1:0"), **wings(1.5, "0:1 .3:1.7 .5:1 .7:1.4 1.2:1", ".14:14 .34:34 .5:-14 .7:10 1.05:10 1.3:0", ".34:14 .5:-10 .7:0"))
    # Colpita: l'aria le sparisce da sotto. Ali rovesciate, tenaglia all'aria; si accascia, resta appesa, poi si scrolla furiosa e risale.
    do("colpito", 1.0, x=".07:-26 .16:-34 .32:-28 .55:-14 .8:0", y=".07:12 .18:-10 .32:-34 .42:-30 .58:10 .7:16 .86:-2 1.0:0", roll=".07:-30 .16:-10 .32:34 .42:30 .56:-12 .72:-4 .88:0", head=".07:-34 .16:24 .32:30 .42:26 .54:-22 .6:16 .66:-14 .72:8 .84:0", **tail(".07:-46 .16:-10 .32:52 .42:40 .58:-26 .72:12 .9:0", 0.016), needle=".07:-24 .2:20 .4:-14 .6:8 .8:0", claw_near=".06:70 .16:20 .3:60 .44:30 .56:-14 .64:44 .72:-10 .85:0", claw_far=".06:-66 .16:-6 .3:40 .44:24 .56:14 .64:-44 .72:10 .85:0",
       crest=".07:-34 .3:-24 .42:-20 .54:34 .62:18 .7:28 .86:0", lid=".04:1 .38:1 .46:.3 .52:0", **legs(".07:-56 .2:30 .36:14 .56:-30 .7:8 .88:0"), **horns(".07:60 .18:-44 .34:48 .44:40 .56:-36 .66:10 .86:0"), **jaws(".06:34 .2:10 .4:6 .54:36 .7:30 .84:0"), **wings(1.0, "0:1 .05:0 .38:0 .48:1.6 .8:1.3 1.0:1", ".52:0 .58:34 .72:26 .88:0", wing_near=".07:50 .18:-40 .32:-58 .42:-50 .52:16 .64:0", wing_low=".07:72 .18:-30 .32:-46 .42:-40 .52:0", wing_far=".07:-66 .18:20 .32:38 .42:32 .52:0", wing_fin=".07:-60 .18:30 .32:56 .42:48 .52:0"))
    # Schiva: un colpo d'ali verso l'alto e l'addome tirato su sotto di se': il colpo le passa sotto.
    do("schiva", y=".04:-8 .13:34 .22:42 .32:28 .46:-3 .55:0", x=".04:-2 .13:-14 .26:-16 .5:0", rear=".04:-6 .13:22 .24:26 .36:6 .5:0", head=".04:6 .13:22 .26:20 .4:0", **tail(".04:14 .13:-52 .24:-66 .34:-20 .45:12 .55:0", 0.004), needle=".13:-26 .24:-30 .36:0", **tongs(".05:0 .13:-14 .26:-14 .36:20 .5:0"), crest=".13:-14 .26:-10 .36:8 .5:0", **legs(".05:10 .14:-20 .4:10 .54:0", ".06:0 .13:1 .28:1 .4:0"), **horns(".06:-16 .16:30 .3:20 .42:-10 .54:0"), **wings(0.55, "0:1 .06:.3 .24:.3 .3:1.6 .5:1", ".05:0 .54:0", ".04:20 .12:-44 .2:-36 .3:14 .42:0"), lid=".08:0 .14:.6 .24:.6 .32:0")
    # Balza indietro: ci mette tutte e quattro le ali in un colpo solo, in avanti, e intanto la tenaglia schiocca verso chi le sta davanti.
    do("balza", y="0:0 .07:-10 .2:30 .3:30 .42:-6 .52:2 .66:0", x="0:0 .07:6 .22:-12 .42:4 .6:0", dive="0:0 .07:10 .12:0", rear="0:0 .1:0 .22:34 .32:30 .43:0 .54:-3 .68:0", head="0:0 .07:-8 .22:30 .34:24 .44:0", **tail("0:0 .07:34 .2:-8 .32:-4 .44:18 .56:-5 .68:0", 0.006), needle="0:0 .22:8 .42:-6 .6:0", **tongs("0:0 .07:-8 .2:60 .27:-14 .32:16 .42:-6 .55:0"), crest="0:0 .07:-12 .22:20 .42:-6 .6:0", **legs("0:0 .08:24 .24:-32 .43:20 .6:0"), **horns("0:0 .08:-20 .22:34 .43:-12 .62:0"), **jaws("0:0 .2:24 .27:0"),
       **wings(0.7, "0:1 .06:.3 .24:.3 .32:1.8 .7:1", "0:0 .08:14 .2:-20 .32:10 .5:0", "0:0 .07:-34 .18:44 .28:26 .4:-6 .55:0"))
    # Cade: precipita sulla sua lancia, che si pianta. Resta li' infilzata un momento, le ali si spengono una dopo l'altra... e si rovescia.
    do("cade", y=".07:12 .16:14 .28:-40 .34:-48 .44:-42 .56:-46 .72:-108 .78:-104 .86:-116 1.0:-116", x=".1:-4 .28:0 .56:2 .72:22 .8:26 1.0:26", rear=".07:14 .16:-4 .26:0", dive=".2:0 .28:6 .34:14 .44:8 .56:14 .7:52 .76:38 .86:36 1.0:35", head=".07:20 .16:-10 .28:-14 .34:30 .46:16 .58:26 .7:-10 .8:-44 .88:-36 1.0:-38", **tail(".07:-20 .28:38 .34:26 .44:36 .56:30 .7:72 .8:42 .88:56 1.0:52", 0.01), needle=".07:-10 .28:2 .56:2 .72:24 .84:40 1.0:34", **even("needle", ".26:0 .32:-.34 .56:-.34 .66:0"),
       claw_near=".07:30 .2:-20 .28:-24 .34:44 .46:26 .58:30 .74:-4 .84:-14 1.0:-12", claw_far=".07:-40 .2:6 .34:-40 .46:-16 .58:-10 .74:30 .86:44 1.0:42", crest=".07:16 .3:-10 .36:14 .5:0 .72:20 .84:-46 .92:-38 1.0:-42", lid=".07:.6 .14:.2 .3:.5 .36:1 .44:.7 .54:1 1.0:1", **legs(".1:-30 .3:20 .5:0 .74:60 .84:46 1.0:48", ".6:0 .8:.3 1.0:.3"), **horns(".1:30 .28:-40 .36:50 .5:30 .72:-20 .84:78 1.0:72"), **jaws(".07:30 .3:10 .36:26 .6:14 .8:22 1.0:20"),
       **wings(1.0, "0:1 .1:1 .2:.4 .28:0 1.0:0", wing_near=".1:0 .22:36 .32:-10 .54:-6 .62:-58 .72:-40 .8:-84 .88:-74 1.0:-78", wing_low=".1:0 .22:52 .32:-20 .38:-58 .46:-48 .6:-34 .72:-14 .82:-46 .9:-36 1.0:-39", wing_far=".1:0 .22:-24 .32:10 .48:6 .55:52 .72:22 .84:80 .92:68 1.0:71", wing_fin=".1:0 .22:-30 .32:14 .42:10 .48:58 .56:40 .72:4 .84:60 .92:48 1.0:51"))
    # Si rialza: le guaine per prime, si puntellano come due grucce; le ali tornano una alla volta; si scrolla e ribalta la cresta indietro.
    made["si_rialza"] = rise(r, made["cade"], 1.6, (0.34, 0.8), y=".5:0 .7:10 .8:0 .98:20 1.14:22 1.3:-4 1.46:0", rear=".6:0 .8:10 .98:18 1.14:14 1.3:-4 1.46:0", head=".14:0 .22:-9 .32:0 .5:14 .72:0 .86:20 .98:-24 1.05:14 1.12:-12 1.2:0", **tail(".3:0 .5:-24 .7:-10 .9:-20 1.1:12 1.3:-6 1.45:0"), needle=".3:0 .5:-20 .8:0", claw_near=".08:0 .16:18 .24:0 .4:44 .7:40 .84:-6 .96:44 1.04:-12 1.16:0", claw_far=".08:0 .2:-14 .28:0 .44:-30 .7:-24 .84:6 .96:-44 1.04:12 1.16:0", crest=".5:0 .8:-10 .98:34 1.14:24 1.35:0", lid=".18:0 .28:-.6 .36:-.1 .48:-.9 .6:0", **legs(".4:0 .7:-24 1.0:-20 1.3:0"), **horns(".2:0 .3:-24 .42:0 .8:-10 1.0:-34 1.2:6 1.4:0"), **jaws(".3:0 .5:14 .8:0 .98:26 1.1:18 1.25:0"),
                             wing_near=[".34:0 .44:26 .52:0", buzz(1.6, "0:0 .6:0 .66:1 .74:.6 .84:1.6 1.2:1.6 1.6:1", names=WINGS)["wing_near"]], wing_low=[".42:0 .52:24 .6:0", buzz(1.6, "0:0 .7:0 .78:1 .9:1.6 1.2:1.4 1.6:1", names=WINGS)["wing_low"]], wing_far=[".5:0 .62:-24 .7:0 .98:14 1.14:12 1.35:0"], wing_fin=[".56:0 .7:-28 .8:0 .98:26 1.14:22 1.35:0"])
    # Stanca: seduta sulla sua tenaglia come su uno sgabello, l'ago a terra in mezzo; la testa cade, le ali pendono; ogni tanto prova a tirarsi su.
    do("stanco", 3.0, loop=True, y="0:-14 .5:-11 1.5:-20 2.0:-19 2.2:-6 2.6:-11 3.0:-14", x="0:4 1.5:8 2.2:2 3.0:4", dive="0:10 .6:8 1.6:18 2.2:4 2.6:9 3.0:10", head="0:20 .5:16 1.6:34 2.2:2 2.6:16 3.0:20", **tail("0:30 .6:32 1.6:22 2.2:38 2.6:32 3.0:30", 0.0), needle="0:6 1.6:4 3.0:6", claw_near="0:24 1.6:42 2.2:12 3.0:24", claw_far="0:-14 1.6:-30 2.2:-4 3.0:-14", crest="0:-18 1.6:-26 2.2:4 2.7:-14 3.0:-18", lid="0:.5 1.1:.7 1.6:1 1.95:1 2.15:.2 2.6:.4 3.0:.5", **legs("0:-14 1.6:-22 2.2:6 3.0:-14"), **horns("0:36 .8:42 1.7:56 2.25:8 2.6:30 3.0:36"), **jaws("0:12 1.5:22 2.2:4 3.0:12"),
       **wings(3.0, "0:.3 1.4:.15 1.9:.15 2.1:1.7 2.5:.6 3.0:.3", 0.0, loop=True, beats=11.0, wing_near="0:-46 1.6:-58 2.2:-6 2.7:-38 3.0:-46", wing_low="0:-34 1.6:-44 2.2:-4 2.7:-28 3.0:-34", wing_far="0:30 1.6:42 2.2:6 2.7:26 3.0:30", wing_fin="0:26 1.6:38 2.2:4 2.7:22 3.0:26"))
    # Impaurita: si chiude nella sua corazza. L'addome raccolto davanti alla pancia, cresta e ali appiattite; trema, e indietreggia a scatti.
    do("teme", 1.6, loop=True, x=[shake(0.9, 26), "0:-14 .5:-12 .62:-24 .9:-21 1.1:-29 1.6:-14"], y="0:-10 .5:-12 .62:-2 .9:-8 1.1:-1 1.6:-10", dive="0:16 .62:8 1.1:4 1.6:16", head=["0:18 .5:20 .62:-6 .9:10 1.1:-4 1.6:18", shake(1.0, 26, 0.2)], reach="0:-7 .62:-10 1.6:-7", **tail(["0:-62 .5:-58 .62:-84 .9:-74 1.1:-88 1.6:-62", shake(2.0, 26)], 0.0), needle="0:-24 .62:-34 1.6:-24", **tongs(["0:-14 1.6:-14", shake(2.4, 26, 0.4)]), crest="0:-28 .62:-36 1.6:-28",
       **legs(shake(2.0, 26), 0.9), **horns(["0:-60 .5:-56 .62:-82 .9:-70 1.1:-84 1.6:-60", shake(2.0, 26)]), **jaws(shake(7.0, 26, 0.1)), **wings(1.6, "0:.7 .5:.7 .62:1.6 .8:.8 1.1:1.6 1.3:.8 1.6:.7", 0.0, loop=True, wing_near="0:-30 .62:-6 .9:-24 1.1:-4 1.6:-30", wing_low="0:-6 .62:6 1.6:-6", wing_far="0:-34 .62:-14 .9:-30 1.1:-12 1.6:-34", wing_fin="0:-52 .62:-26 .9:-44 1.1:-24 1.6:-52"), lid="0:0 .54:0 .62:.7 .72:.7 .8:0 1.6:0")
    # Pronta: la tenaglia davanti che si apre e si chiude, clac... clac; la cresta alta; ferma come un muro.
    do("pronto", 1.2, loop=True, y=wave(3.0, 0.0, 1, 2.0), x=wave(3.0, 0.3, 1, 2.0), rear=wave(3.0, 0.1, 1, 30.0), head=wave(3.0, 0.3, 1, 20.0), **tail(wave(6.0, 0.2, 1, 0.0)), needle=wave(3.0, 0.3, 1, 4.0), **tongs("0:20 .26:50 .36:-13 .46:4 .8:44 .9:-13 1.02:8 1.2:20"), crest="0:16 .26:22 .36:10 .8:22 .9:12 1.2:16", **legs(wave(5.0, 0.3, 1, -14.0), 0.35), **horns(wave(6.0, 0.2, 1, 22.0)), **jaws("0:10 .26:24 .36:0 .8:22 .9:0 1.2:10"), **wings(1.2, "0:1.3 1.2:1.3", wave(4.0, 0.0, 1, 18.0), loop=True), lid=0.28)
    # Contenta: si impenna, e la tenaglia batte due colpi in aria.
    do("esulta", y=".08:-10 .2:24 .32:20 .42:24 .54:-3 .66:0", x=".08:-3 .2:4 .5:0", rear=".08:-8 .2:36 .42:38 .54:-3 .66:0", head=".08:8 .2:-2 .3:8 .4:-2 .54:0", **tail(".08:20 .2:-34 .42:-38 .53:12 .66:0", 0.005), needle=".2:-14 .42:-14 .54:0", **tongs(".08:-8 .18:58 .25:-14 .34:56 .41:-14 .5:8 .6:0"), crest=".08:-14 .2:28 .42:28 .55:0", **legs(".08:10 .2:-34 .42:-20 .54:10 .66:0"), **horns(".08:16 .2:-30 .3:10 .42:-20 .56:6 .66:0"), **jaws(".1:0 .18:26 .25:0 .34:26 .41:0"), **wings(0.66, "0:1 .1:1.6 .5:1.5 .66:1", ".08:-14 .2:34 .42:34 .54:0"), lid=".14:0 .2:.8 .42:.8 .48:0")
    # Vinto: la lancia al cielo. Si rovescia all'indietro, le ali spalancate, l'ago dritto in alto; poi giu', e lo pianta davanti a se'.
    do("trionfa", y=".08:-12 .24:20 .5:26 .66:24 .8:-8 .92:2 1.05:0", x=".08:4 .24:-8 .6:-10 .8:8 1.0:0", rear=".08:-12 .24:58 .4:66 .64:66 .76:24 .86:4 1.0:0", head=".08:12 .24:14 .4:26 .64:26 .78:10 .9:-4 1.05:0", **tail(".08:26 .24:-58 .4:-70 .64:-70 .76:10 .86:24 1.0:-4 1.1:0", 0.008), needle=".24:-14 .64:-16 .78:4 .95:0", **even("needle", ".24:0 .36:.18 .62:.18 .74:0 .8:-.16 .92:0"), **tongs(".08:-8 .24:-14 .38:50 .46:44 .62:52 .72:-14 .82:40 .95:0"), crest=".08:-18 .26:30 .62:34 .78:-10 1.0:0", **legs(".08:14 .26:-40 .62:-44 .78:24 1.0:0"),
       **horns(".08:20 .26:-30 .44:-40 .62:-36 .8:30 1.05:0"), **jaws(".2:0 .36:30 .6:30 .72:0"), **wings(1.12, "0:1 .12:1.5 .3:1.2 .64:1.2 .8:1.5 1.12:1", ".08:-20 .26:46 .64:50 .78:-14 .95:0", beats=18.0), lid=".3:0 .4:1 .58:1 .66:0")
    # Sussulta: si gonfia di colpo, ali e tenaglia spalancate: chi e' la'?
    do("sussulta", y=".06:12 .16:16 .3:-3 .44:0", x=".06:-10 .18:-14 .4:-4 .56:0", rear=".06:20 .16:14 .32:0", head=".06:-24 .16:-10 .3:10 .46:0", **tail(".06:-30 .16:-16 .3:12 .46:0", 0.006), **tongs(".05:-10 .13:64 .3:50 .42:-8 .54:0"), crest=".06:-18 .14:36 .3:28 .46:0", **legs(".06:-44 .18:10 .34:-6 .5:0"), **horns(".06:-50 .16:34 .28:14 .44:0"), **jaws(".05:0 .13:30 .3:20 .42:0"), **wings(0.6, "0:1 .06:.4 .16:1.8 .4:1.4 .6:1", ".05:-10 .14:48 .3:40 .46:0"), lid=".05:0 .3:0 .36:1 .44:0")
    afloat(made, HOVER, lost=0.3, found=(0.7, 0.95))
    return stride(made, incede=196.0, cammina=60.0, corre=150.0, galoppa=240.0)


def after(made, bones, sizes):
    """Dopo che il corpo e' al suo posto: gli effetti. Sono dipinti con la punta in giu' (270 gradi)."""
    names = list(sizes)
    pin(made, bones, names, ("body", (115, 108)))
    shoot(made, "morde", bones, "lance", ("needle", (128, 208)), 0.46, 0.6, 180.0, 30.0, start=36.0, slow=0.8, faces=270.0)
    shoot(made, "soffia", bones, "bolt", ("needle", (126, 211)), 0.355, 0.8, 180.0, 250.0, start=10.0, slow=0.4, faces=270.0)
    pin(made, bones, ["wake"], ("body", (168, 142)), ["piomba"])
    for name, size in sizes.items():
        grown(made, name, size)
    made["piomba"]["tracks"]["wake.giro"] = np.full(len(made["piomba"]["tracks"]["body.y"]), 232.0 - 270.0)
    level(made, ["wake"])
    hide(made, names, {("morde", "lance"): (0.43, 0.585), ("piomba", "wake"): (0.57, 0.69), ("soffia", "bolt"): (0.355, 0.8)})
