"""Ragno palombaro, stadio 1: un ragnetto impacciato sotto una bolla troppo grande, che galleggia e lo tira in su. Cammina in punta di
piedi per non farla scoppiare; quando si arrabbia se la butta davanti sopra la testa come un gavettone (morde); la gonfia e ci si appende come a
un palloncino, poi ricade di peso (piomba); la strizza e sputa una palla d'acqua sola (soffia). Per chiamare la fa ribollire, per giocare
la scodinzola, se prende una botta e' lei a tremare come gelatina. Quando sviene le finisce sopra a pancia in su, e l'acqua continua a dondolare."""

import numpy as np

import rig_spider as sp
from rig_ant import many, say
from rig_four import TAU, book, gait, layers, scaled
from rig_moves import wave

FRONT, MIDDLE, BACK = ("fn", "ff"), ("mn", "mf"), ("hn", "hf")
ALL = FRONT + MIDDLE + BACK
MOUTH = (80, 176)
BUBBLE = (174, 104.5)


def jelly(how):
    """La bolla si schiaccia (-) o si allunga (+) senza perdere acqua."""
    less = scaled(how, -0.6) if isinstance(how, str) else (lambda p: -0.6 * how(p)) if callable(how) else -0.6 * how
    return {"bubble_lungo": how, "bubble_largo": less}


def swollen(how):
    """La bolla si gonfia tutta."""
    return {"bubble_lungo": how, "bubble_largo": scaled(how, 1.4) if isinstance(how, str) else (lambda p: 1.4 * how(p)) if callable(how) else 1.4 * how}


def palps(near, far=None):
    """Le zampine davanti alla bocca: + = in avanti e in su."""
    turn = lambda how: scaled(how, -1.0) if isinstance(how, str) else (lambda p: -how(p)) if callable(how) else -how
    return {"palp_near": turn(near), "palp_far": turn(near if far is None else far)}


def level(how):
    """Quanta acqua c'e': - = il pelo si abbassa."""
    return {f"w{k}_y": how for k in (1, 2, 3, 4)}


def paddle(start, end, much=9.0, beat=0.09, feet=ALL):
    """Zampetta nel vuoto, ogni piede per conto suo."""
    out = {}
    for k, foot in enumerate(feet):
        a = start + 0.012 * k
        out[f"{foot}_x"] = f"{a:.3f}:0 {a + 0.02:.3f}~{end:.3f}:0:{much * (1 if k % 2 else 0.8):.1f}:{beat + 0.008 * (k % 3):.3f} {end + 0.05:.3f}:0"
        out[f"{foot}_y"] = f"{a:.3f}:0 {a + 0.05:.3f}~{end:.3f}:0:{much * 0.7:.1f}:{beat + 0.006 * (k % 4):.3f} {end + 0.05:.3f}:0"
    return out


def clips(r, shell, hull):
    made, write = book(r)
    do = lambda title, *parts, **how: say(write, title, *parts, **how)
    feet = sp.every
    # Fermo: la bolla galleggia e respira. Ogni tanto lo tira su, in punta di piedi: lui se ne accorge, si aggrappa per terra e la riporta giu'.
    do("fermo", 4.4, loop=True, y="0:0 .6:1.2 1.2:0 1.8:1 2.3:3 2.9:9 3.15:9.6 3.32:-5 3.5:-2 3.8:0 4.4:0", x="0:0 3.2:0 3.34:-1.5 3.6:0 4.4:0", lid="1.1:0 1.17:1 1.25:0 3.2:0 3.27:1 3.4:.5 3.52:0",
       *many(jelly("0:0 .6:.012 1.2:-.008 1.8:.012 2.9:.06 3.18:.065 3.34:-.08 3.48:.045 3.62:-.025 3.8:.01 4.4:0"), {"bubble": "0:0 1.1:-2 2.2:1.5 3.0:-1 3.34:4 3.6:-2 4.0:0 4.4:0", "head": "0:0 .7:-3 1.5:3 2.4:2 3.0:-8 3.18:-9 3.36:9 3.7:3 4.4:0"},
             palps("0:0 .4:8 .8:-4 1.3:6 1.9:0 2.5:10 3.1:22 3.32:-14 3.6:6 4.4:0", "0:0 .5:-5 .9:8 1.5:-3 2.0:5 2.6:-4 3.1:24 3.34:-12 3.7:4 4.4:0"), {"water": wave(2.0, 0.1, 3)}, sp.boil(4.4, 1.1, slow=0.5)))
    # Cammina in punta di piedi: ogni passo alto e attento, la bolla che va dove vuole lei, mezzo passo dopo.
    made["cammina"] = gait(r, 0.84, r.starts, 0.6, 22.0, 17.0, curl=0.0, **layers({"y": lambda p: 5.0 + 1.6 * np.sin(2 * TAU * (p - 0.1)), "bubble": wave(5.0, 0.3, 1), "head": [wave(2.4, 0.1, 2, 2.0), wave(3.4, 0.35, 1)]}, jelly(wave(0.03, 0.2, 2, 0.01)), {"water": wave(5.0, 0.5, 1)},
                                                                                       palps(wave(9.0, 0.0, 1), wave(9.0, 0.5, 1)), sp.boil(0.84, 1.6)))
    # Corre: zampette fittissime, il corpo basso e proteso, la bolla rimasta indietro che sbatte.
    made["corre"] = gait(r, 0.42, r.starts, 0.46, 32.0, 13.0, curl=0.0, **layers({"y": lambda p: -4.0 + 2.4 * np.sin(2 * TAU * (p - 0.05)), "roll": wave(1.6, 0.0, 2, 3.0), "bubble": wave(4.0, 0.2, 2, -11.0), "head": wave(3.0, 0.3, 2, -4.0)}, jelly(wave(0.05, 0.25, 2, -0.05)),
                                                                                     {"water": wave(6.0, 0.45, 2, -8.0)}, palps(wave(12.0, 0.0, 2, -10.0), wave(12.0, 0.5, 2, -10.0)), sp.boil(0.42, 3.0)))
    # Galoppa: rimbalza sulla bolla: una squadra di zampe spinge, volano tutti e due, l'altra squadra li riprende.
    made["galoppa"] = gait(r, 0.28, r.starts, 0.18, 48.0, 20.0, curl=0.0, **layers({"y": lambda p: 1.0 + 7.0 * np.sin(2 * TAU * (p - 0.2)), "roll": wave(4.0, 0.28, 2, 3.0), "bubble": wave(8.0, 0.5, 2, -9.0), "head": [wave(5.0, 0.55, 2, -5.0), wave(3.0, 0.6, 1)]}, jelly(wave(0.11, 0.24, 2, 0.0)),
                                                                                       {"water": wave(9.0, 0.6, 2, -8.0)}, palps(wave(16.0, 0.1, 2, -14.0), wave(16.0, 0.2, 2, -14.0)), sp.boil(0.28, 4.0)))
    # Morde: si siede sulla bolla, la schiaccia, prende la rincorsa... e la butta davanti sopra la testa, lui attaccato dietro con le zampe all'aria. SPLASH. Lei lo rispara in piedi.
    do("morde", x=".12:-4 .3:-17 .37:-18 .46:50 .52:56 .6:34 .72:2 .84:-6 1.0:0", y=".12:-6 .3:-14 .37:-12 .42:26 .47:0 .6:14 .68:8 .74:-14 .84:5 .94:-3 1.06:0", roll=".12:7 .3:-30 .37:-32 .46:98 .52:106 .6:80 .7:10 .77:-10 .88:5 1.0:0", lid=".28:0 .36:.35 .42:.3 .455:1 .54:1 .62:0 .76:0 .8:1 .88:0",
       *many({"bubble": ".12:6 .3:-14 .37:-16 .46:30 .52:36 .6:0 .72:-14 .82:9 .94:-4 1.06:0", "head": ".12:6 .3:16 .37:18 .46:-20 .54:-10 .7:12 .8:-6 .95:0", "water": ".3:0 .37:-10 .46:30 .55:-34 .68:26 .82:-16 .96:8 1.15:0"},
             jelly(".12:-.04 .3:-.15 .37:-.17 .43:.24 .468:-.36 .52:-.26 .59:.2 .67:-.12 .76:.12 .86:-.07 .96:.03 1.06:0"), palps(".3:20 .37:24 .46:-26 .6:20 .75:-10 .95:0"), sp.boil(1.15, "0:1 .3:5 .46:10 .7:7 1.0:2 1.15:1"),
             {"ff_y": ".12:0 .24:34 .37:40 .42:20 .47:0", "ff_x": ".12:0 .24:14 .37:18 .43:0", "fn_y": ".12:0 .26:22 .37:26 .42:0", "fn_x": ".12:0 .26:10 .37:12 .43:0", "hn_x": ".46:0 .5:-10 .6:0", "hn_y": ".46:0 .5:14 .6:-6 .66:0", "mn_y": ".46:0 .51:-12 .6:8 .66:0", "hf_y": ".46:0 .52:-10 .62:0", "fn_g": 0.0}))
    # Piomba: la gonfia, la bolla lo solleva come un palloncino e lui penzola sotto zampettando; poi fa pssst, e viene giu' di peso, spiaccicato, con l'acqua che schizza ai lati.
    do("piomba", x=".14:-5 .3:4 .5:2 .68:8 .9:3 1.1:0", y=".14:-15 .3:17 .4:12 .58:8 .68:-22 .76:-27 .87:7 .97:-9 1.08:3 1.2:0", roll=".14:-4 .3:5 .42:36 .56:30 .64:6 .7:-3 .86:3 1.0:0", lid=".12:0 .17:1 .22:.2 .3:0 .6:0 .66:1 .78:1 .84:.4 .92:0",
       *many({"bubble": ".14:6 .3:-3 .42:-8 .56:-4 .64:-10 .7:14 .8:-8 .94:5 1.1:0", "head": ".14:9 .3:-9 .42:12 .5:4 .57:13 .64:-8 .7:12 .84:-10 1.0:4 1.15:0", "water": ".3:0 .4:-10 .5:8 .6:-6 .7:22 .82:-24 .96:15 1.1:-7 1.3:0"},
             swollen(".14:-.05 .3:.16 .54:.17 .62:.02 .68:0"), jelly(".14:-.1 .28:.08 .42:.03 .64:.16 .705:-.36 .78:-.24 .87:.2 .97:-.13 1.08:.07 1.2:-.02 1.32:0"), palps(".14:-10 .3:16 .45:-12 .55:14 .7:36 .8:10 1.0:-8 1.2:0"), sp.boil(1.4, "0:1 .25:4 .6:3 .7:10 1.0:4 1.4:1"), paddle(0.36, 0.58, 8.0), {"ff_x": ".32:0 .42:-26 .56:-24 .64:0", "ff_y": ".32:0 .42:-26 .56:-26 .64:0", "hn_x": ".32:0 .42:34 .56:32 .64:0", "hn_y": ".32:0 .42:-34 .56:-34 .64:0", "mn_x": ".32:0 .42:16 .56:15 .64:0", "mn_y": ".32:0 .42:-14 .56:-14 .64:0"},
             feet(FRONT, x=".62:0 .69:17 .82:17 .92:0"), feet(MIDDLE, x=".62:0 .69:-3 .82:-3 .92:0"), feet(BACK, x=".62:0 .69:-15 .82:-15 .94:0"), feet(FRONT, y=".82:0 .87:6 .92:0"), feet(BACK, y=".84:0 .89:6 .94:0")))
    # Soffia: la gonfia d'aria e d'acqua, si inarca indietro... la strizza tutta, e dalla bocca esce una palla d'acqua sola, grande quasi quanto lui. Il rinculo lo trascina; la bolla, mezza vuota, si riempie piano.
    do("soffia", x=".12:-5 .24:-19 .34:26 .42:6 .52:-13 .7:-9 .9:0", y=".12:-3 .24:4 .34:-11 .46:-6 .7:-2 .95:0", roll=".12:-5 .24:-20 .34:21 .46:6 .7:0", lid=".14:0 .22:.5 .3:.6 .345:0 .5:0 .7:.6 .8:0",
       *many({"bubble": ".12:-6 .24:-15 .34:25 .44:16 .6:-7 .75:4 .95:0", "head": ".12:-5 .24:-17 .335:15 .44:8 .6:-4 .8:0", "head_x": ".24:-5 .34:13 .5:4 .7:0", "water": ".24:-12 .36:24 .5:-18 .65:12 .8:-6 1.0:0"},
             swollen(".12:.05 .24:.17 .3:.06 .35:-.14 .5:-.12 .75:-.04 1.0:0"), jelly(".22:0 .26:-.06 .34:.26 .42:.14 .5:-.08 .6:.06 .72:-.03 .9:0"), level(".28:0 .37:-26 .55:-25 .78:-9 1.05:0"), sp.boil(1.15, "0:1 .24:7 .4:4 .7:3 1.15:1"), palps(".12:-10 .24:-26 .33:50 .48:42 .7:6 .95:0", ".12:-10 .24:-26 .33:62 .48:52 .7:8 .95:0"),
             feet(FRONT, x=".4:0 .47:-9 .7:-9 .8:0", y=".7:0 .75:7 .8:0"), feet(BACK, x=".38:0 .45:-10 .72:-10 .82:0", y=".72:0 .77:7 .82:0"), feet(MIDDLE, x=".4:0 .46:-9 .74:-9 .84:0", y=".74:0 .79:7 .84:0")))
    # Posa: gonfia un palloncino fra le zampine, lo appoggia per terra piano piano, e ci da' due pacchette: stai li'.
    do("posa", x=".12:-3 .24:0 .36:12 .7:12 .95:0", y=".12:0 .24:5 .36:-16 .5:-14 .74:-13 .95:0", roll=".24:-7 .36:11 .74:10 .95:0", lid=".1:0 .15:.7 .24:.7 .3:0 .76:0 .81:1 .88:0",
       *many({"bubble": ".12:-3 .24:-9 .36:10 .46:4 .74:5 .95:0", "head": ".12:-4 .24:-11 .36:16 .5:12 .57:17 .64:12 .71:17 .8:8 .98:0", "water": ".24:-6 .38:12 .5:-8 .65:4 .95:0"}, jelly(".12:.03 .24:.08 .36:-.1 .46:.05 .6:-.02 .8:0"), level(".1:0 .28:-9 .8:-6 1.1:0"), sp.boil(1.15, "0:1 .2:3 .5:1.5 1.15:1"),
             palps(".12:24 .24:52 .36:16 .46:20 .52:42 .575:14 .64:40 .7:14 .8:24 1.0:0", ".12:28 .24:62 .36:22 .46:26 .55:46 .61:20 .68:44 .74:20 .82:24 1.0:0")))
    # Chiama: ritto in punta di piedi, due zampe al cielo, e la bolla ribolle come una pentola: una colonna di bollicine, tre scrolloni.
    do("chiama", y=".12:-14 .28:12 .4:7 .48:14 .6:7 .68:14 .78:8 .86:13 1.0:-6 1.15:0", x=".12:3 .28:-8 .86:-7 1.05:0", roll=".12:5 .28:-15 .86:-14 1.02:3 1.15:0", lid=".12:0 .17:1 .25:0 .4:.0",
       *many({"bubble": ".12:7 .28:-7 .4:7 .5:-8 .6:7 .7:-8 .8:6 .9:-4 1.1:0", "head": ".12:8 .28:-15 .5:-10 .7:-15 .86:-12 1.02:5 1.2:0", "water": ".28:0 .4:-10 .5:11 .6:-11 .7:11 .8:-9 .95:5 1.15:0"}, jelly(".12:-.1 .28:.12 .4:-.05 .48:.12 .6:-.05 .68:.12 .78:-.05 .86:.1 1.0:-.08 1.12:.03 1.25:0"),
             sp.boil(1.3, "0:1 .2:4 .35:9 .8:9 1.0:4 1.3:1"), palps(".12:-10 .28:44 .5:24 .7:46 .86:30 1.05:0", ".12:-10 .28:30 .5:50 .7:28 .86:44 1.05:0"),
             {"ff_y": ".14:0 .28:62 .4:46 .5:66 .6:46 .7:66 .8:50 .9:30 1.0:0", "ff_x": ".14:0 .28:4 .4:-8 .5:8 .6:-8 .7:8 .8:-4 1.0:0", "fn_y": ".14:0 .3:46 .42:62 .52:42 .62:62 .72:42 .82:56 .92:26 1.02:0", "fn_x": ".14:0 .3:42 .42:50 .52:36 .62:50 .72:36 .82:42 1.02:0"}))
    # Incita: si volta di sedere e scodinzola la bolla, un due tre, poi due saltelli: dai, dai!
    do("incita", x=".14:5 .3:-3 .5:3 .7:-3 .9:2 1.1:0", y=".12:-9 .24:-3 .36:-8 .46:-3 .56:-8 .66:-3 .8:-13 .9:15 1.0:-11 1.1:13 1.2:-10 1.32:2 1.42:0", roll=".12:6 .7:6 .85:0 .9:-6 1.0:3 1.1:-6 1.2:3 1.4:0", lid=".2:0 .25:.8 .6:.8 .68:0 .98:0 1.02:1 1.08:0",
       *many({"bubble": ".12:-4 .22:15 .34:-14 .46:15 .58:-14 .7:12 .82:-4 .92:0 1.02:4 1.12:-4 1.24:3 1.4:0", "head": ".12:5 .22:-9 .34:8 .46:-9 .58:8 .7:-6 .82:8 .9:-12 1.02:6 1.1:-12 1.22:6 1.42:0", "water": ".22:-16 .34:18 .46:-18 .58:18 .7:-14 .85:8 1.0:-6 1.2:4 1.5:0"},
             jelly(".12:-.06 .7:-.02 .8:-.12 .9:.16 1.0:-.15 1.1:.15 1.2:-.13 1.32:.05 1.44:0"), sp.boil(1.5, "0:1 .3:4 .7:4 1.1:6 1.5:1"), palps(".12:10 .3:-10 .5:14 .7:-6 .9:44 1.0:10 1.1:44 1.22:6 1.44:0"),
             feet(ALL, y=".84:0 .9:13 .96:0 1.04:0 1.1:11 1.16:0")))
    # Colpito: il colpo lo prende la bolla: si ammacca, lo tira via, e continua a tremare come gelatina mentre lui cerca i piedi.
    do("colpito", 0.85, x=".05:-15 .14:-32 .3:-24 .42:-9 .55:-3 .7:0", y=".05:6 .13:9 .2:-14 .32:-4 .42:-8 .56:0", roll=".05:-13 .13:-21 .24:-7 .34:6 .46:-4 .6:0", lid=".02:1 .2:1 .3:.5 .4:.8 .5:0",
       *many({"bubble": ".04:14 .11:-22 .2:15 .29:-11 .38:8 .47:-5 .58:3 .7:0", "head": ".04:-22 .12:-26 .22:14 .32:-10 .44:7 .58:0", "water": ".04:-20 .12:34 .24:-32 .37:24 .5:-14 .65:7 .85:0"}, jelly(".045:-.3 .1:.26 .17:-.24 .24:.19 .31:-.15 .38:.11 .45:-.08 .52:.05 .6:-.03 .7:0"),
             sp.boil(0.85, "0:3 .08:12 .3:9 .6:4 .85:1"), palps(".05:46 .16:-20 .28:20 .4:-8 .6:0", ".05:30 .16:-26 .3:16 .42:-6 .6:0"),
             feet(FRONT, x=".08:0 .14:-15 .4:-15 .48:0", y=".06:0 .11:16 .16:0 .4:0 .44:7 .48:0"), feet(MIDDLE, x=".05:0 .12:-24 .36:-24 .45:0", y=".05:0 .09:12 .14:0 .36:0 .4:7 .45:0"), feet(BACK, x=".04:0 .1:-26 .34:-26 .43:0", y=".04:0 .08:9 .12:0 .34:0 .39:7 .43:0")))
    # Schiva: la bolla lo strappa via verso l'alto e all'indietro, le zampe penzoloni; si posa come una piuma.
    do("schiva", x=".05:4 .13:-26 .28:-32 .42:-8 .55:0", y=".04:-9 .13:32 .24:37 .36:12 .43:-6 .5:0", roll=".05:4 .13:-17 .28:-10 .42:3 .55:0", lid=".08:0 .12:.6 .26:.6 .34:0",
       *many({"bubble": ".05:8 .13:-13 .28:6 .42:-4 .55:0", "head": ".05:8 .14:14 .28:-6 .42:6 .55:0", "water": ".13:20 .26:-14 .4:9 .55:0"}, swollen(".05:-.04 .13:.12 .28:.11 .4:0"), jelly(".05:-.12 .13:.14 .3:.04 .43:-.1 .5:.03 .55:0"), sp.boil(0.55, "0:1 .13:5 .55:2"), palps(".05:-8 .14:-24 .3:12 .45:0"), paddle(0.1, 0.32, 9.0, 0.07)))
    # Torna indietro: una capriola all'indietro rotolando sulla bolla, boing, e di nuovo in piedi.
    do("balza", x="0:10 .1:4 .3:-6 .42:-4 .6:0", y="0:-12 .05:-8 .13:16 .24:24 .34:12 .42:-18 .5:5 .58:-3 .66:0", roll="0:9 .05:-8 .13:-104 .24:-218 .34:-330 .42:-366 .5:-357 .6:-360 .7:-360", lid="0:0 .06:.7 .32:.7 .38:0 .42:1 .5:0",
       *many({"bubble": "0:8 .08:-12 .2:-6 .34:8 .43:14 .52:-6 .62:0", "head": "0:10 .1:16 .3:14 .42:-10 .52:6 .64:0", "water": ".1:24 .24:-20 .36:16 .45:-20 .58:8 .7:0"}, jelly("0:-.14 .07:.14 .2:.04 .34:.1 .425:-.24 .5:.12 .58:-.05 .68:0"), sp.boil(0.7, "0:3 .2:7 .45:9 .7:2"), palps("0:10 .1:-20 .3:-16 .43:34 .55:-4 .66:0"),
             feet(FRONT, x=".36:0 .43:9 .54:9 .62:0"), feet(BACK, x=".36:0 .43:-9 .54:-9 .62:0")))
    # Cade: barcolla, la bolla pesa piu' di lui e se lo porta dietro: finisce a pancia in su sopra di lei. Le zampette si raccolgono piano, come fanno i ragni; l'acqua dondola ancora.
    do("cade", x=".1:-5 .22:6 .34:-6 .56:-12 .8:-9 1.0:-9", y=".1:3 .22:-7 .32:4 .4:8 1.0:8", roll=".1:-8 .22:8 .32:-14 .42:-62 .56:-166 .64:-196 .76:-172 .88:-184 1.0:-180", lid=".06:1 .12:.3 .26:.5 .4:.8 .52:1 1.0:1",
       *many({"bubble": ".1:-12 .22:13 .34:-15 .46:-6 .6:9 .72:-6 .86:3 1.0:0", "head": ".1:-12 .22:14 .34:-8 .48:18 .6:-10 .7:20 .82:12 1.0:14", "water": ".1:14 .22:-18 .34:20 .48:-24 .6:30 .74:-20 .88:12 1.0:-5"}, jelly(".1:.06 .22:-.09 .34:.08 .5:.04 .6:-.26 .69:-.06 .78:-.19 .88:-.13 1.0:-.15"),
             sp.boil(1.0, "0:1 .3:5 .6:10 .8:4 1.0:1.5"), palps(".1:20 .22:-16 .34:16 .5:-20 .62:30 .75:-14 .9:-22 1.0:-24"), level(".5:0 1.0:-8"),
             {"fn_y": ".6:0 .66:12 .74:-10 .84:4 1.0:0", "ff_x": ".58:0 .66:14 .76:-10 .88:0", "mn_x": ".6:0 .68:-12 .78:8 .9:0", "hn_y": ".62:0 .7:12 .8:-6 .92:0"}))
    do("si_rialza", 1.35, x="0:-9 .7:-9 .95:3 1.1:0", y="0:8 .7:8 .86:16 .97:-13 1.07:4 1.18:0", roll="0:-180 .14:-180 .28:-194 .42:-156 .56:-197 .72:-128 .86:-12 .97:9 1.08:-4 1.18:0", lid="0:1 .24:1 .3:.4 .44:.5 .5:1 .56:.4 .9:0 .97:1 1.05:0 1.16:0 1.2:1 1.26:0",
       *many({"bubble": ".14:0 .28:9 .42:-10 .56:11 .7:-12 .86:-8 .97:15 1.08:-7 1.2:0", "head": "0:14 .14:14 .28:-6 .42:12 .56:-10 .7:16 .88:-8 .98:12 1.08:-7 1.17:6 1.26:0", "water": "0:-5 .14:4 .3:-16 .44:18 .58:-20 .74:24 .9:-20 1.02:14 1.16:-6 1.35:0"}, jelly("0:-.15 .14:-.15 .7:-.17 .8:.1 .88:.12 .98:-.24 1.08:.12 1.18:-.05 1.28:0"),
             sp.boil(1.35, "0:1.5 .5:5 .95:9 1.35:1"), palps("0:-24 .14:-24 .3:20 .44:-10 .58:22 .74:-10 .96:26 1.1:0"), level("0:-8 .5:-8 .9:0"), paddle(0.24, 0.7, 10.0, 0.08)))
    # Stanco: la bolla si e' afflosciata e gli pesa addosso, l'acqua bassa; ansima, la testa scivola giu', lei cala; una scrollata, e su di nuovo.
    do("stanco", 3.6, loop=True, x="0:3 2.4:8 2.7:8 2.9:0 3.6:3", y=["0:-16 1.4:-20 2.5:-18 2.72:-18 2.88:-9 3.15:-18 3.6:-16", wave(1.6, 0.0, 4)], roll="0:5 1.4:7 2.5:10 2.72:10 2.9:-3 3.15:6 3.6:5", lid_near="0:.55 1.2:.62 2.3:1 2.72:1 2.85:.1 3.1:.4 3.6:.55", lid_far="0:.5 1.2:.6 2.2:1 2.72:1 2.85:.1 3.1:.35 3.6:.5", lid_top="0:.5 2.0:1 2.75:1 2.88:0 3.6:.5", lid_side="0:.6 1.8:1 2.74:1 2.88:0 3.6:.6",
       *many({"bubble": ["0:-9 1.4:-12 2.5:-18 2.72:-18 2.9:4 3.1:-12 3.6:-9", wave(1.5, 0.1, 4)], "head": "0:10 1.4:14 2.5:16 2.72:16 2.9:-9 3.1:13 3.6:10", "water": ["2.7:0 2.92:-16 3.1:12 3.3:-7 3.6:0", wave(2.0, 0.3, 4)]}, {"bubble_lungo": ["0:-.15 1.4:-.18 2.5:-.25 2.72:-.25 2.9:-.04 3.05:-.2 3.6:-.15", wave(0.025, 0.05, 4)], "bubble_largo": "0:.05 2.6:.09 2.9:0 3.1:.06 3.6:.05"},
             level("0:-20 2.5:-24 2.9:-14 3.6:-20"), palps("0:-12 2.5:-24 2.72:-24 2.9:16 3.1:-10 3.6:-12"), sp.boil(3.6, 0.8, slow=0.5)))
    # Impaurito: si fa piccolo sotto la bolla e le zampe strette; trema lui, e l'acqua con lui, tutta a cerchi.
    shake = lambda v, late=0.0: lambda p: v * np.sin(TAU * 20 * np.asarray(p) + late)
    do("teme", 1.6, loop=True, x=[-9.0, shake(0.9)], y=[lambda p: -22.0 + 1.5 * np.sin(TAU * p), shake(0.4, 1.0)], roll=[8.0, shake(0.5)], lid_near="0:.25 .7:.25 .78:1 .86:.15 1.6:.25", lid_far="0:.2 .7:.2 .78:1 .86:.1 1.6:.2", lid_top="0:.4 .8:1 .9:.3 1.6:.4", lid_side="0:.4 .8:1 .9:.3 1.6:.4",
       *many({"bubble": [lambda p: 17.0 + 1.6 * np.sin(TAU * p), shake(0.7, 2.0)], "head": ["0:9 .5:9 .62:3 1.2:3 1.34:9 1.6:9", shake(0.8, 1.0)], "water": shake(1.8)}, jelly([-0.07, shake(0.014)][0]), sp.boil(1.6, 3.2, slow=3.0), palps([30.0, 40.0][0], 40.0),
             feet(FRONT, x=-9.0), feet(BACK, x=8.0)))
    # Pronto: molleggia sulle zampe e si carica la bolla: su, giu', piu' tesa ogni volta; l'acqua comincia a bollire.
    do("pronto", 1.0, loop=True, x=wave(4.0, 0.0, 1, 2.0), y="0:-8 .16:-15 .3:-5 .42:-9 .58:-18 .76:-1 .88:-11 1.0:-8", roll="0:-5 .16:-2 .3:-7 .58:1 .76:-11 .9:-5 1.0:-5", lid=0.14,
       *many({"bubble": wave(4.0, 0.15, 2, -6.0), "head": "0:5 .2:8 .34:3 .6:10 .8:0 .92:6 1.0:5", "water": wave(6.0, 0.4, 1)}, jelly(wave(0.055, 0.12, 2, 0.02)), sp.boil(1.0, 4.2, slow=1.5), palps(wave(10.0, 0.0, 2, 22.0), wave(10.0, 0.3, 2, 26.0)), {"ff_y": lambda p: 13.0 * max(np.sin(TAU * p), 0.0), "fn_y": lambda p: 9.0 * max(-np.sin(TAU * p), 0.0)}))
    # Contento: due boing sulla bolla, di qua e di la', con le zampine che applaudono.
    do("esulta", y=".07:-14 .17:13 .24:8 .31:-13 .41:11 .5:-9 .58:2", x=".17:6 .31:4 .42:-6 .55:0", roll=".07:3 .17:-13 .31:3 .42:11 .54:0", lid=".12:0 .15:1 .26:1 .32:0 .38:0 .41:1 .48:0",
       *many({"bubble": ".07:-4 .17:8 .31:-8 .42:-10 .52:5 .62:0", "head": ".07:9 .17:-15 .31:8 .42:-15 .52:6 .62:0", "water": ".17:16 .31:-18 .43:14 .55:-6 .66:0"}, jelly(".07:-.16 .17:.2 .31:-.2 .41:.17 .5:-.13 .58:.04 .66:0"), sp.boil(0.66, "0:1 .2:7 .45:7 .66:1"), palps(".07:-8 .15:46 .2:20 .25:46 .31:14 .38:46 .44:20 .5:36 .62:0", ".07:-8 .15:20 .2:50 .25:20 .31:44 .38:20 .44:48 .5:14 .62:0"),
             feet(ALL, y=".1:0 .17:15 .26:0 .35:0 .41:12 .48:0"), feet(FRONT, x=".1:0 .17:10 .26:0 .35:0 .41:8 .48:0"), feet(BACK, x=".1:0 .17:-9 .26:0 .35:0 .41:-9 .48:0")))
    # Vinto: gonfia la bolla al massimo, prende il volo, lassu' balla con tutte le zampe... e lei fa pssst: giu' di sedere, plop, contentissimo.
    do("trionfa", y=".09:-17 .24:26 .5:36 .66:30 .75:-4 .82:-22 .9:7 .98:-7 1.06:0", x=".24:4 .4:-7 .55:7 .7:-4 .85:0", roll=".09:5 .24:-12 .38:15 .52:-15 .66:12 .76:-18 .84:-8 .94:4 1.04:0", lid=".2:0 .25:1 .6:1 .68:0 .78:0 .81:1 .92:0",
       *many({"bubble": ".09:7 .24:4 .38:-10 .52:10 .66:-10 .78:-14 .86:10 .96:-5 1.06:0", "head": ".09:12 .24:-16 .38:9 .52:-14 .66:8 .8:16 .9:-9 1.02:0", "water": ".24:10 .38:-16 .52:16 .66:-14 .8:20 .93:-13 1.12:0"}, swollen(".09:-.05 .24:.13 .58:.2 .68:.04 .78:0"), jelly(".09:-.15 .22:.14 .4:.02 .7:.16 .81:-.3 .89:.17 .97:-.09 1.06:.02 1.12:0"),
             sp.boil(1.12, "0:1 .3:7 .7:6 .85:10 1.12:1"), palps(".09:-10 .2:50 .3:16 .4:50 .5:16 .6:50 .7:20 .82:44 .95:0", ".09:-10 .2:20 .3:56 .4:20 .5:56 .6:20 .7:50 .82:30 .95:0"), paddle(0.2, 0.68, 14.0, 0.075), feet(FRONT, x=".74:0 .81:14 .9:14 .98:0"), feet(BACK, x=".74:0 .81:-12 .9:-12 .98:0")))
    # Sussulta: un salto dritto in su, l'acqua che sobbalza per conto suo, e subito giu' con le zampine sugli occhi.
    do("sussulta", y=".04:-4 .1:15 .19:-19 .4:-17 .56:0", x=".08:-5 .2:-10 .42:-8 .58:0", roll=".08:-9 .2:7 .42:6 .57:0", lid=".05:0 .09:0 .15:1 .34:1 .42:.3 .5:0",
       *many({"bubble": ".08:-9 .2:12 .3:7 .42:9 .57:0", "head": ".08:-15 .2:14 .42:12 .57:0", "water": ".08:12 .18:-22 .3:15 .42:-7 .6:0"}, jelly(".04:-.05 .1:.2 .2:-.22 .28:.06 .36:-.08 .5:0"), sp.boil(0.6, "0:1 .12:9 .3:5 .6:1"), palps(".08:20 .18:86 .38:84 .54:0", ".08:20 .18:80 .38:78 .54:0"), feet(ALL, y=".05:0 .1:14 .16:0")))
    tucks = {"morde": (".38:0 .43:1 .62:1 .7:0", 0.0), "piomba": (".3:0 .37:1 .58:1 .66:0", 0.0), "schiva": (".07:0 .12:1 .34:1 .42:0", 0.05), "balza": ("0:0 .05:0 .1:1 .32:1 .4:0", "0:0 .12:.3 .3:.3 .4:0"), "trionfa": (".14:0 .2:1 .7:1 .78:0", 0.0),
             "cade": (".32:0 .42:1 1.0:1", ".5:0 .66:-.05 1.0:.4"), "si_rialza": ("0:1 .84:1 .93:0", "0:.4 .16:.4 .3:.1 .7:.1 .86:.2 .93:0")}
    whens = {"morde": (".41:0 .46:1 .56:1 .62:0", None), "cade": (".34:0 .5:1 1.0:1", [(0, 0), (.42, 14), (.52, 14), (.6, 0), (.67, 8), (.74, 0), (1, 0)]), "si_rialza": ("0:1 .76:1 .86:0", [(0, 0), (.6, 0), (.68, 13), (1.35, 14)])}
    for title, clip in made.items():
        tuck, pull = tucks.get(title, (None, 0.0))
        when, above = whens.get(title, (None, None))
        sp.ground(r, shell, hull, clip, tuck, pull, when, above, most=1.3 if clip.get("stride") else 1.18)
    sp.on_water(made, shine="shine")
    sp.rising(made, r.bones, ("b1", "b2", "b3", "b4"), "bubble", BUBBLE, 69.0, 34.0, {"chiama": 4.0, "soffia": 2.6, "pronto": 2.4, "morde": 2.0, "piomba": 1.8, "trionfa": 3.0, "esulta": 3.0, "colpito": 3.0, "stanco": 0.5, "incita": 2.0, "sussulta": 3.0})
    # La palla d'acqua: nasce sulla bocca, cresce, parte dritta e scoppia. Quella che posa resta li' per terra.
    for title, clip in made.items():
        n = len(clip["tracks"]["body.y"])
        at = np.linspace(0, clip["seconds"], n)
        if title == "posa":
            held = np.interp(at, [0, .24, .36, 9], [0, 0, 1, 1])
            size = np.interp(at, [0, .08, .24, .3, .36, .41, .47, .53, .98, 1.1, 9], [.04, .04, .62, .6, .66, .56, .64, .6, .6, .04, .04])
            sp.carry(clip, r.bones, "orb", "head", (62, 190), dx=8.0 * size, dy=0.0)
            x, y = clip["tracks"]["orb.x"].copy(), clip["tracks"]["orb.y"].copy()
            sp.put(clip, r.bones, "orb", 20.0, 2.0 + 26.0 * size)
            for axis, from_ in (("x", x), ("y", y)):
                clip["tracks"][f"orb.{axis}"] = from_ * (1 - held) + held * clip["tracks"][f"orb.{axis}"]
        else:
            size = np.interp(at, [0, .22, .3, .36, .44, .62, 9], [.05, .05, .5, 1.25, 1.45, 1.6, 1.6])
            fly = np.clip((at - 0.35) / 0.29, 0, 1)
            sp.carry(clip, r.bones, "orb", "head", MOUTH, dx=20.0 * size + 150.0 * fly, dy=4.0 * size + 16.0 * np.sin(np.pi * 0.7 * fly), still=False if title != "soffia" else False)
            if title == "soffia":
                k = int(round(0.35 * 60))
                pose = {a: clip["tracks"][f"orb.{a}"].copy() for a in "xy"}
                sp.put(clip, r.bones, "orb", 0.0, 0.0)
                zero = {a: clip["tracks"][f"orb.{a}"].copy() for a in "xy"}
                # Da quando e' partita non lo segue piu'.
                for a in "xy":
                    away = pose[a] - zero[a]
                    free = away[k] + ({"x": 20.0, "y": 4.0}[a] * (size - size[k]) + {"x": 150.0 * fly, "y": 16.0 * np.sin(np.pi * 0.7 * fly)}[a])
                    clip["tracks"][f"orb.{a}"] = zero[a] + np.where(np.arange(n) >= k, free, away)
        wobble = 0.09 * np.sin(TAU * 7.0 * at) * (at > 0.3)
        clip["tracks"]["orb.lungo"], clip["tracks"]["orb.largo"] = size * (1 + wobble) - 1.0, size * (1 - wobble) - 1.0 + 0.4 * (size * (1 + wobble) - 1.0)
        # Gli schizzi.
        if title == "morde":
            sp.carry(clip, r.bones, "splat", "bubble", (174, 40), turn=90.0)
            clip["tracks"]["splat.x"] = clip["tracks"]["splat.x"]
            sp.big(clip, "splat", ".44:0.22 .48:1.05 .55:1.25 .62:0.9 1.15:0.5", ".44:0.5 .48:0.95 .55:1.2 .62:1.35 1.15:0.5")
        elif title == "soffia":
            sp.put(clip, r.bones, "splat", clip_place(clip, r, 0.62)[0] - 16, clip_place(clip, r, 0.62)[1], turn=90.0)
            sp.big(clip, "splat", ".6:0.25 .645:0.85 .7:0.9 .78:0.4 1.15:0.4", ".6:0.417 .645:0.75 .7:0.958 .78:1.083 1.15:0.417")
        else:
            sp.put(clip, r.bones, "flood", 132.0, np.interp(at, [0, .66, .78, 9], [2, 4, 16, 16]))
            sp.big(clip, "flood", ".66:0.133 .71:0.978 .78:1.111 .88:0.356 1.0:0.222" if title == "piomba" else "0:1", ".66:0.476 .71:0.905 .78:1.095 .88:1.19 1.0:1.19" if title == "piomba" else "0:1")
    sp.shown(made, "orb", {"soffia": (0.225, 0.625), "posa": (0.085, 1.09)})
    sp.shown(made, "splat", {"morde": (0.45, 0.63), "soffia": (0.62, 0.785)})
    sp.shown(made, "flood", {"piomba": (0.675, 0.88)})
    return made


def clip_place(clip, r, when):
    """Dove sta la palla d'acqua in quel momento: x del disegno e quota da terra."""
    from rig_spines import stood
    pivot, at, _, _ = stood(r.bones, clip["tracks"])
    x, y = at["orb"][int(round(when * 60))]
    return x, y
