"""Algiardino: non e' piu' un animale che fa finta di essere un'alga: e' il posto in cui si nascondeva. Si muove come si muove
un giardino sott'acqua: la corrente entra da una parte e lo attraversa, viticcio dopo viticcio. Lento, grande, piantato sulla
curva della coda; si stacca da terra solo per andare, e allora sono le foglie della schiena a remare. Tutto in lui si tende e
si allenta, tranne il muso. Tocca col muso come uno stocco, abbraccia coi viticci, frusta con la coda che si srotola, e la
stessa coda la pianta come una radice. Le ninfee dicono come sta: spalancate se e' fiero, chiuse se dorme, teme o sviene."""

import numpy as np

from rig_float import both, stride
from rig_four import TAU, book, follow, layers, rise
from rig_moves import keys, wave

# Di quanto gira la strada della coda a ogni giuntura: tolta tutta, la spirale e' stesa.
TURN = {"c2": 20, "c3": 34, "c4": 21, "c5": 17, "c6": 48, "c7": 28, "c8": 42, "c9": 32, "c10": 36, "c11": 49, "c12": 39, "c13": 45, "c14": 34, "c15": 16}
SPINE = {"s1": 0.6, "s2": 0.7, "s3": 0.6, "s4": 0.5, "n1": -0.8, "n2": -0.9}
SHUT = {"p_a": 4, "p_b": 1, "p_h": 26, "p_d": -46, "p_i": 38, "p_g": -4, "p_j": 62, "p_k": 75, "p_l": 75, "p_m": 135}
WIDE = {"p_b": 5, "p_a": 18, "p_h": -11, "p_d": 26, "p_i": -15, "p_g": 14, "p_j": -18, "p_k": -22, "p_l": -26, "p_m": -22}
LEAVES = {"l1a": 1.0, "l2a": 0.9, "l3a": 0.8, "l4a": 0.7}
TIPS = {"l1b": 0.6, "l2b": 0.6, "l3b": 0.6, "l4b": 0.8, "l1c": 0.9, "l2c": 0.9, "l3c": 0.9}
MANTLE = {"l1a_y": -8, "l2a_y": -5, "l1a": -92, "l2a": -74, "l3a": -52, "l4a": -26, "l1b": -16, "l2b": -10, "l3b": -6, "l4b": -10, "l1c": 10, "l2c": -6, "l3c": -10}
# Quanto gira ogni stame per puntare davanti, e i tempi del suo tremolio.
AIM = {"m1": 74, "m2": 62, "m3": 66, "m4": 92, "m5": 104, "m6": -96, "m7": 70}
BEAT = {"m1": (3, 0.0), "m2": (4, 0.3), "m3": (2, 0.55), "m4": (5, 0.8), "m5": (3, 0.4), "m6": (4, 0.1), "m7": (2, 0.7)}
JOINTS = "abcdefghij"
WRAPS = [w + c for w in ("w1", "w2") for c in JOINTS]
# Dove nascono i due viticci dell'abbraccio: di quanto si spostano (a sinistra, in su) dalla coda, di cui sono la copia, per stare dentro il petto.
ROOTS = {"w1a": (82.0, 44.0, ("body", "s1", "s2", "s3")), "w2a": (82.0, 14.0, ("body", "s1", "s2"))}
HIDDEN = -0.985
STEADY = 0.36      # quando ha smesso di cadere: da qui i viticci pendono fermi


def clips(r):
    made, do_ = book(r)
    # k = quanto e' stesa la spirale: 0 com'e' disegnata, 1 dritta, sotto zero piu' stretta. first = da quale osso (i primi stanno a terra).
    coil = lambda how, lag=0.012, first=2: follow({c: -v for c, v in TURN.items() if int(c[1:]) >= first}, how, lag)
    sway = lambda how, lag=0.02: follow(SPINE, how, lag)
    shut = lambda how, lag=0.008: follow(SHUT, how, lag)
    wide = lambda how, lag=0.008: follow(WIDE, how, lag)
    row = lambda how, lag=0.02: follow(LEAVES, how, lag)
    tips = lambda how, lag=0.02: follow(TIPS, how, lag)
    mantle = lambda how, lag=0.01: follow(MANTLE, how, lag)
    soul = lambda how: {"vine_a_x": follow({"v": -4.0}, how)["v"], "vine_a_y": follow({"v": -5.0}, how)["v"], "vine_b_x": follow({"v": 5.0}, how)["v"], "vine_b_y": follow({"v": 2.0}, how)["v"], "s4_largo": follow({"v": 0.05}, how)["v"]}

    def aim(how, lag=0.012):
        return layers(follow({m + "a": v * 0.62 for m, v in AIM.items()}, how, lag), follow({m + "b": v * 0.38 for m, v in AIM.items()}, how, lag * 1.6))

    def quiver(much=6.0, times=1):
        """Gli stami tremano ognuno coi suoi tempi (solo nei movimenti in tondo)."""
        out = {}
        for m, (n, late) in BEAT.items():
            out[m + "a"] = lambda p, n=n, late=late: much * np.sin(TAU * (n * times * p - late))
            out[m + "b"] = lambda p, n=n, late=late: 1.5 * much * np.sin(TAU * (n * times * p - late - 0.16))
        return out

    def do(title, s=None, loop=False, grow=None, nape=None, **how):
        """grow = quando crescono i viticci dell'abbraccio: altrimenti restano raccolti nel busto. nape = quando il viticcio
        della schiena copre l'attacco delle foglie."""
        for i, bone in enumerate(WRAPS):
            how.update(both(bone, (lambda p: HIDDEN) if grow is None else grow(i % 10), 1.4))
        for bone in ("wnape_a", "wnape_b"):
            how.update(both(bone, nape or (lambda p: HIDDEN), 1.4))
        do_(title, s, loop, **how)
        still = ([] if grow else WRAPS) + ([] if nape else ["wnape_a", "wnape_b"])
        for bone in still:
            t = made[title]["tracks"]
            t[f"{bone}.lungo"], t[f"{bone}.largo"] = np.full(2, HIDDEN), np.full(2, 1.4 * HIDDEN)

    H, SHOWN = HIDDEN, lambda p: 0.0 * p
    # Fermo: la corrente lo attraversa due volte. La testa segue qualcosa che passa, piano; la spirale respira.
    do("fermo", 7.0, loop=True, lid="0:0 2.2:0 2.32:1 2.5:0 5.3:0 5.42:1 5.6:0", head="0:0 1.6:0 2.9:-10 4.1:-9 5.3:6 6.1:4 7.0:0", **layers(sway(wave(3.2, 0.0, 2), 0.05), coil(wave(0.055, 0.1, 2, 0.02), 0.03, 5), row(wave(4.5, 0.1, 2), 0.04), tips(wave(5.0, 0.25, 2), 0.05), wide(wave(0.28, 0.3, 1, 0.12), 0.03), soul(wave(0.4, 0.2, 2, 0.4)), quiver(6.0)))
    # Va: si stacca appena da terra e scivola ritto; la spirale si allenta e si stringe, ed e' lei che spinge: un colpo di coda, l'onda sale per il busto, e le foglie arrivano in ritardo.
    push = lambda p: 0.5 - 0.5 * np.cos(TAU * p)
    do("cammina", 1.6, loop=True, y=wave(5.0, 0.1, 1, 11.0), x=wave(4.0, 0.35, 1), body=wave(4.0, 0.0, 1), head=wave(-9.0, 0.42, 1, -4.0),
       **layers({"s1": 6.0}, sway(wave(13.0, 0.1, 1), 0.12), coil(lambda p: -0.12 + 0.62 * push(p + 0.1), 0.045), {"c1": wave(20.0, 0.5, 1, -8.0)}, row(wave(24.0, 0.55, 1, -4.0), 0.07), tips(wave(22.0, 0.8, 1), 0.05), quiver(6.0)))
    do("corre", 1.1, loop=True, y=wave(4.0, 0.1, 1, 24.0), body=wave(3.0, 0.2, 1, 17.0), head=wave(-3.0, 0.3, 1, -17.0), **layers(sway(wave(6.0, 0.1, 1), 0.08), {"n1": -8.0, "n2": -8.0}, coil(lambda p: 0.22 + 0.26 * push(p), 0.05), {"c1": wave(13.0, 0.35, 1, -16.0)}, row(wave(22.0, 0.15, 1, 4.0), 0.05), tips(wave(17.0, 0.4, 1), 0.05), quiver(4.0), aim(0.2)))
    # Galoppa: si stende e nuota. Le foglie si alzano piano, tutte aperte, e battono giu' di colpo: e' il battito che lo porta.
    stroke = lambda p: np.where(p % 1 < 0.6, 0.5 - 0.5 * np.cos(np.pi * (p % 1) / 0.6), 0.5 + 0.5 * np.cos(np.pi * ((p % 1) - 0.6) / 0.4))
    do("galoppa", 0.72, loop=True, y=lambda p: 40.0 - 9.0 * stroke(p - 0.06), body=wave(4.0, 0.0, 1, 38.0), head=wave(-5.0, 0.2, 1, -34.0), **layers(sway(wave(6.0, 0.2, 1), 0.1), {"n1": -10.0, "n2": -10.0, "s3": 10.0, "s4": 8.0}, coil(wave(0.13, 0.3, 1, 0.66), 0.07), {"c1": wave(13.0, 0.3, 1, -14.0)}, row(lambda p: -34.0 + 86.0 * stroke(p), 0.03), tips(lambda p: 26.0 - 52.0 * stroke(p - 0.16), 0.03), shut(0.22), quiver(4.0), aim(0.3), soul(lambda p: stroke(p))))
    # Colpisce: lo stocco. Il collo si ripiega, il muso si mette in linea e ci resta; poi tutta la schiena si stende dietro la punta.
    do("morde", x=".34:-10 .42:-12 .465:26 .6:22 .82:4 1.05:0", y=".34:0 .42:0 .47:6 .6:2 .8:0", head=".12:-24 .32:-78 .41:-80 .46:-66 .56:-58 .74:-34 .92:6 1.08:0", lid=".2:0 .32:.45 .42:.45 .46:0 .5:.6 .62:.3 .76:0",
       **layers({"s1": ".32:-22 .41:-25 .465:27 .58:22 .78:4 1.0:0", "s2": ".32:4 .41:5 .465:20 .58:14 .8:-3 1.0:0", "s3": ".32:14 .41:16 .47:15 .58:10 .8:-2 1.02:0", "s4": ".32:8 .41:9 .47:-10 .58:-6 .8:2 1.0:0", "n1": ".32:20 .41:23 .47:-18 .6:-10 .82:3 1.0:0", "n2": ".32:14 .41:16 .47:-16 .6:-8 .82:3 1.0:0"},
                coil(".32:-.2 .41:-.23 .48:.42 .62:.26 .84:-.04 1.0:0", 0.006, 4), aim(".14:.4 .34:1.5 .42:1.6 .47:1.5 .6:1.2 .84:0", 0.004), aim(".48~.7:0:.12:.03", 0.004), row(".32:26 .41:30 .5:-22 .66:-12 .86:4 1.0:0", 0.006), tips(".34:16 .42:18 .52:-24 .68:8 .9:0", 0.008), shut(".3:.35 .42:.4 .48:0 .9:0"), wide(".44:0 .5:.7 .66:.3 .86:0"), soul(".32:.8 .42:.9 .48:-.2 .7:0")))
    # Piomba: si carica sulla spirale, scatta su con le braccia di viticcio aperte, e chi c'e' sotto resta nell'abbraccio: stringe due volte.
    arms = lambda i: f"0:{H} {0.3 + 0.012 * i:.3f}:{H} {0.44 + 0.012 * i:.3f}:.05 {0.6 + 0.012 * i:.3f}:.2 {1.04 - 0.012 * i:.3f}:.2 {1.2 - 0.012 * i:.3f}:{H} 1.4:{H}"
    bend = lambda wrap, how: follow({wrap + c: -v for c, v in zip(JOINTS[1:], list(TURN.values())[5:])}, how, 0.006)
    do("piomba", nape=f"0:{H} .24:{H} .36:0 1.05:0 1.2:{H} 1.4:{H}", grow=arms, y=".12:0 .3:0 .36:18 .5:58 .58:52 .68:0 .8:0 .95:0", x=".3:-6 .5:6 .68:18 1.0:12 1.25:0", head=".28:16 .4:-26 .56:-20 .69:-34 .8:-30 .95:-18 1.2:0", lid=".64:0 .72:.8 .95:.6 1.05:0",
       **layers({"s1": ".28:-14 .38:-4 .54:-8 .69:26 .82:22 .98:16 1.22:0", "s2": ".28:18 .38:-8 .54:-6 .69:18 .82:20 .98:12 1.22:0", "s3": ".28:16 .38:-8 .54:-8 .69:14 .82:18 .98:10 1.22:0", "s4": ".28:-6 .4:-6 .69:12 .82:14 1.0:6 1.2:0", "n1": ".28:-8 .4:6 .54:8 .7:6 .84:9 1.0:4 1.2:0", "n2": ".28:-8 .4:8 .7:0 .84:2 1.0:2 1.2:0"},
                coil(".28:-.24 .38:.5 .54:.3 .66:.12 .74:-.16 .88:-.08 1.1:.04 1.28:0", 0.006), {"c1": ".28:0 .4:-46 .56:-34 .67:0"}, {"w1a": ".3:50 .54:44 .64:24 .72:-2 .8:4 .86:-4 .94:2 1.02:-2 1.2:30", "w2a": ".3:80 .54:80 .6:62 .66:46 .72:56 .8:54 .86:62 .94:56 1.02:60 1.2:80"},
                bend("w1", ".3:0 .54:.95 .64:.92 .72:.74 .8:.84 .86:.7 .94:.8 1.02:.72 1.2:0"), bend("w2", ".3:0 .54:1.05 .64:1.05 .72:1.3 .8:1.2 .86:1.34 .94:1.25 1.02:1.3 1.2:0"), row(".28:-26 .42:-34 .56:44 .68:6 .76:-12 1.0:0", 0.008), tips(".28:14 .44:24 .58:-20 .7:24 .84:-6 1.0:0", 0.008), aim(".3:-.1 .5:.5 .7:.9 .95:.7 1.2:0", 0.008), wide(".34:0 .52:1 .66:.8 .74:-.4 .9:0"), soul(".3:-.3 .5:1.2 .7:-.4 .84:-.5 1.0:.3 1.2:0")))
    # Lancia: la frustata. Si alza, la coda gli passa sotto ancora arrotolata e davanti si srotola tutta: schiocca dalla radice alla punta.
    do("soffia", y=".12:6 .24:26 .36:22 .55:18 .72:22 .95:6 1.08:0", x=".2:6 .3:4 .37:-8 .55:-4 .9:0", head=".22:-12 .3:-20 .37:-44 .56:-36 .8:-6 1.0:0", lid=".2:.4 .32:.4 .35:0 .39:.7 .5:.3 .62:0",
       **layers({"c1": ".12:8 .2:-20 .31:-62 .37:-66 .56:-64 .7:-50 .9:-12 1.05:0", "c2": ".2:0 .31:-30 .37:-30 .56:-30 .7:-24 .9:0", "c3": ".2:0 .31:-22 .37:-22 .56:-22 .7:-16 .9:0", "body": ".2:0 .31:-26 .37:-34 .56:-32 .7:-22 .9:0", "s1": ".2:8 .28:12 .36:16 .56:18 .8:10 1.0:0", "s2": ".2:6 .3:0 .36:-10 .56:-6 .8:2 1.0:0", "s3": ".2:4 .36:-4 .56:-2 .8:0", "s4": ".2:6 .36:-6 .56:-4 .8:0", "n1": ".22:8 .36:-10 .56:-6 .8:2 1.0:0", "n2": ".22:6 .36:-6 .56:-4 .8:0"},
                coil(".12:-.16 .27:-.2 .33:.62 .37:1.02 .5:.94 .6:.1 .74:-.2 .96:.04 1.08:0", 0.003), aim(".2:.3 .34:1 .56:.9 .8:0", 0.005), row(".2:36 .3:20 .38:-30 .56:-8 .78:14 1.0:0", 0.008), tips(".22:-16 .32:20 .42:-20 .6:8 .85:0", 0.01), shut(".24:.4 .34:.3 .42:0 .8:0"), wide(".34:0 .42:.8 .6:.5 .84:0"), soul(".26:1 .38:.2 .6:.6 .9:0")))
    # Posa: la radice. Si solleva, la coda si allunga giu' davanti a lui, tocca terra e ci spinge dentro la linfa, tre gonfiori che scendono.
    sap = lambda bone, i: f".36:0 {0.38 + 0.016 * i:.3f}:0 {0.42 + 0.016 * i:.3f}:.18 {0.47 + 0.016 * i:.3f}:0 {0.52 + 0.016 * i:.3f}:.18 {0.57 + 0.016 * i:.3f}:0 1.0:0"
    do("posa", x=".3:8 .6:8 .9:0", head=".22:4 .34:-30 .5:-24 .62:-30 .8:-4 1.0:0", lid=".3:.3 .42:.8 .6:.8 .74:0", **{f"{c}_largo": sap(c, i) for i, c in enumerate(["c1", *TURN])},
       **layers({"body": ".12:0 .34:26 .62:28 .84:4 1.0:0", "c1": ".12:4 .33:-90 .62:-92 .84:-16 1.02:0", "s1": ".2:-8 .34:18 .62:18 .85:0", "s2": ".34:6 .62:6 .85:0", "s3": ".34:4 .62:4 .85:0", "n1": ".34:16 .62:16 .86:0", "n2": ".34:12 .62:12 .86:0"},
                coil(".14:-.14 .24:.3 .34:.7 .62:.74 .8:.2 .92:-.05 1.05:0", 0.004), row(".16:24 .34:-30 .62:-34 .82:10 1.0:0", 0.01), tips(".2:-10 .36:14 .62:10 .85:0", 0.01), wide(".36:.2 .5:.7 .64:.6 .9:0"), soul(".3:0 .4:1 .47:.3 .52:1 .7:.4 .9:0"), aim(".34:-.12 .62:-.12 .86:0")))
    # Chiama: si raccoglie in un bocciolo... e sboccia dal basso in alto: coda, busto, foglie a ruota, stami, e per ultime le ninfee.
    do("chiama", nape=f"0:{H} .02:{H} .11:0 .2:0 .29:{H} 1.3:{H}", y=".14:0 .3:0 1.0:0", head=".14:6 .2:6 .36:-40 .48:-22 .6:-42 .72:-24 .86:-40 1.06:4 1.2:0", lid=".08:1 .26:1 .36:0 .5:.5 .84:.5 .94:0",
       **layers({"s1": ".14:-12 .2:-12 .3:-8 .86:-8 1.08:2 1.2:0", "s2": ".14:16 .2:16 .33:-14 .86:-14 1.08:2 1.2:0", "s3": ".14:16 .2:16 .35:12 .86:12 1.08:0", "s4": ".14:10 .2:10 .37:16 .86:16 1.08:0", "n1": ".14:14 .2:14 .39:-14 .86:-14 1.1:0", "n2": ".14:10 .2:10 .41:-14 .86:-14 1.1:0"},
                coil(".12:-.3 .19:-.3 .3:.3 .4:.16 .86:.2 1.04:-.05 1.18:0", 0.006, 3), mantle(".13:.8 .2:.85 .3:0 1.0:0"), row(".2:0 .36:56 .46:40 .86:44 1.08:-6 1.22:0", 0.018), tips(".2:0 .34:-30 .5:14 .86:8 1.08:0", 0.018), tips(".5~.86:0:5:.05", 0.006), shut(".13:1 .24:1 .42:0 1.2:0", 0.012), wide(".3:0 .5:1.35 .6:1.1 .86:1.15 1.08:0", 0.012), soul(".14:-.6 .22:-.6 .36:1.3 .86:1.2 1.1:0"), aim(".14:-.1 .36:.55 .5:.35 .86:.4 1.1:0", 0.016), aim(".48~.88:0:.1:.04", 0.006)))
    # Incita: offre i suoi fiori: china la nuca verso i compagni, le ninfee si spalancano una volta, due, e le foglie si chiudono a mantello.
    do("incita", nape=f"0:{H} .28:{H} .42:0 1.12:0 1.3:{H} 1.5:{H}", x=".2:-4 .5:8 1.0:6 1.3:0", head=".18:-14 .5:-24 .62:-18 .78:-26 1.05:-20 1.35:0", lid=".44:0 .54:1 1.0:1 1.1:0",
       **layers({"s1": ".18:-10 .5:16 .62:12 .78:17 1.04:13 1.34:0", "s2": ".18:-6 .5:10 .62:7 .78:11 1.04:8 1.34:0", "s3": ".18:-4 .5:12 1.04:10 1.34:0", "s4": ".18:-8 .5:12 1.04:10 1.34:0", "n1": ".18:-8 .5:10 1.04:8 1.34:0", "n2": ".18:6 .5:-16 1.04:-14 1.34:0", "bloom": ".2:-8 .5:12 .62:4 .78:14 1.04:10 1.3:0"},
                coil(".18:-.14 .5:.12 .62:.02 .78:.14 1.04:.08 1.34:0", 0.01, 4), row(".16:44 .28:52 .5:0 1.3:0", 0.012), mantle(".28:0 .54:.8 .64:.68 .8:.86 1.04:.8 1.34:0", 0.014), shut(".2:.6 .32:.6 .5:0 1.3:0"), wide(".3:0 .5:1.5 .64:.7 .78:1.6 1.02:1.3 1.32:0", 0.01), soul(".2:0 .5:1.2 .64:.5 .78:1.3 1.05:1 1.3:0"), aim(".2:-.15 .5:.4 .64:.25 .78:.45 1.05:.35 1.32:0", 0.012)))
    # Colpito: il colpo gli corre dentro: si piega il collo, poi il busto, poi la spirale, che si apre di schianto e si riavvolge.
    do("colpito", 1.1, x=".07:-12 .24:-7 .42:2 .6:0", head=".05:-24 .14:-28 .3:16 .46:-8 .64:0", lid=".03:0 .06:1 .22:.8 .36:0",
       **layers({"n2": ".06:-13 .2:12 .36:-5 .56:0", "n1": ".08:-14 .23:12 .4:-5 .6:0", "s4": ".1:-13 .26:12 .43:-5 .64:0", "s3": ".12:-11 .28:10 .46:-4 .68:0", "s2": ".13:-10 .3:9 .48:-4 .72:0", "s1": ".14:-10 .32:9 .5:-4 .76:0"},
                coil(".08:-.05 .2:.42 .34:-.2 .5:.12 .7:-.04 .9:0", 0.014, 3), row(".06:-20 .16:38 .32:-20 .5:10 .75:0", 0.012), tips(".08:26 .2:-34 .38:18 .56:-8 .8:0", 0.012), shut(".05:0 .12:.75 .24:.6 .5:0"), soul(".05:0 .12:1.6 .3:-.4 .5:0"), aim(".05:-.35 .16:.3 .32:-.15 .5:.06 .7:0", 0.012)))
    # Schiva: la canna: si corica tutto all'indietro senza spostare la radice, il colpo gli passa sul muso.
    do("schiva", x=".13:-6 .3:-5 .5:0", head=".12:22 .3:20 .46:-6 .55:0", lid=".1:.6 .28:.6 .4:0",
       **layers({"body": ".13:-12 .3:-11 .44:3 .55:0", "s1": ".13:-18 .3:-16 .44:6 .55:0", "s2": ".13:-14 .3:-12 .45:4 .55:0", "s3": ".14:-10 .3:-8 .46:2 .55:0", "s4": ".14:-10 .3:-8 .46:0", "n1": ".14:-6 .3:-5 .46:0", "n2": ".14:8 .3:7 .46:0"}, coil(".12:-.2 .3:-.16 .42:.08 .54:0", 0.004, 4), row(".12:30 .28:18 .42:-8 .54:0", 0.004), tips(".12:22 .3:-10 .44:0"), shut(".12:.5 .3:.4 .46:0"), aim(".12:-.4 .3:-.3 .44:.06 .54:0")))
    # Torna indietro: una remata in avanti lo porta via all'indietro, la coda distesa davanti; poi si riavvolge e si riappoggia.
    do("balza", y=".06:8 .2:34 .32:22 .42:0 .7:0", head="0:-20 .12:-32 .3:-10 .44:18 .56:-4 .7:0", lid=".4:0 .45:.8 .55:0",
       **layers({"s1": "0:4 .14:20 .3:12 .44:-10 .58:0", "s2": "0:-4 .14:-14 .3:-8 .45:14 .58:0", "s3": ".14:-10 .3:-4 .45:12 .58:0", "n1": ".14:10 .3:4 .46:10 .6:0", "n2": ".14:8 .46:8 .6:0", "c1": "0:-30 .14:-104 .26:-84 .4:0"}, coil("0:.1 .14:.56 .27:.3 .38:0 .46:-.24 .58:.06 .7:0", 0.003), row("0:30 .1:44 .22:-44 .36:12 .46:26 .6:0", 0.004), tips(".1:-16 .2:34 .34:-20 .47:20 .62:0", 0.004), wide(".16:.6 .36:.2 .5:0"), shut(".4:0 .46:.4 .6:0"), aim(".12:.7 .3:.4 .46:-.1 .6:0")))
    # Cade: perde la forma, dal basso in alto. La spirale si allenta e si scioglie, il busto si affloscia un viticcio dopo l'altro, la testa si posa per ultima.
    limp = {"m1": -30, "m2": -42, "m3": -52, "m4": 96, "m5": 84, "m6": 60, "m7": -46}
    do("cade", nape=f"0:{H} .2:{H} .36:0 1.0:0", x=".1:-3 .4:-20 .7:-80 1.0:-84", y=".2:0 .36:-24 .5:-60 .66:-80 1.0:-80", head=".08:-14 .22:4 .34:-28 .46:-66 .6:-104 .72:-80 .82:-89 1.0:-87", lid=".04:.7 .12:.2 .34:.5 .56:.8 .72:1 1.0:1",
       **layers({"c1": ".12:-6 .3:16 .4:12 .6:14 1.0:14", "s1": ".08:-6 .24:8 .4:26 .56:46 .64:38 .74:42 1.0:41", "s2": ".1:-6 .3:12 .46:34 .6:46 .68:42 .78:44 1.0:43", "s3": ".12:-4 .34:4 .5:20 .64:36 .72:32 .82:34 1.0:33", "s4": ".36:4 .54:0 .68:-6 1.0:-6", "n1": ".24:6 .4:-12 .56:-46 .72:-39 .86:-44 1.0:-43", "n2": ".26:5 .42:-10 .58:-38 .74:-27 .88:-33 1.0:-32", "bloom": ".3:0 .5:-20 .7:-128 .8:-108 .92:-120 1.0:-118"},
                coil(".08:-.08 .22:.3 .34:.62 .5:.9 .62:1.0 1.0:1.0", 0.012), follow({"c3": 10, "c5": 9, "c7": 4, "c8": 26, "c9": 30, "c10": 40, "c11": 46, "c12": 42, "c13": 46, "c14": 40, "c15": 16}, ".3:0 .62:.6 .8:1.1 .92:.95 1.0:1", 0.006), shut(".1:.3 .3:.5 .6:1 1.0:1", 0.01),
                follow({"l1a": -106, "l2a": -100, "l3a": -90, "l4a": -66}, ".06:-.1 .24:.12 .4:.2 .6:.52 .76:1.05 .88:.97 1.0:1", 0.014), follow({"l1b": 10, "l2b": 14, "l3b": 16, "l4b": 14, "l1c": 34, "l2c": 40, "l3c": 44}, ".3:-.6 .56:-1 .76:.6 .88:1.1 1.0:1", 0.014),
                follow({m + "a": 0.6 * v for m, v in limp.items()}, ".08:.6 .3:.3 .6:-.6 .78:1.2 .9:.9 1.0:1", 0.006), follow({m + "b": 0.6 * v for m, v in limp.items()}, ".1:.8 .34:.3 .62:-.8 .82:1.3 .93:.9 1.0:1", 0.006), soul(".08:1 .3:.6 .6:-.3 1.0:-.3")))
    # Si rialza: ricresce: la spirale si riavvolge e fa forza, il busto si drizza un pezzo per volta, le foglie si scrollano, le ninfee si riaprono.
    made["si_rialza"] = rise(r, made["cade"], 1.9, (0.42, 1.12), **layers(coil(".3:0 .6:-.3 .85:-.5 1.2:-.1 1.5:.05 1.8:0", 0.012), {"s1": ".4:0 .7:-14 1.0:-8 1.3:-5 1.55:2 1.75:0", "s2": ".5:0 .8:-12 1.1:4 1.35:-5 1.6:0", "s3": ".55:0 .86:-10 1.15:8 1.4:-3 1.65:0", "n1": ".7:0 1.0:26 1.25:10 1.5:-6 1.7:0", "n2": ".7:0 1.02:20 1.28:8 1.52:-5 1.7:0"},
                                                                                row(".9:0 1.15:34 1.3:-18 1.45:14 1.65:0", 0.02), tips(".9:0 1.18:-24 1.35:24 1.5:-12 1.75:0", 0.02), wide(".9:0 1.25:.2 1.5:.9 1.75:0", 0.015), aim(".8:0 1.15:.35 1.4:-.1 1.7:0", 0.02)), head=".6:0 .95:22 1.2:-16 1.45:-6 1.7:0", lid=".8:0 1.1:0 1.2:.6 1.26:1 1.38:0")
    away = keys(1.9, [(0, 0), (0.75, 0), (0.95, HIDDEN), (1.9, HIDDEN)])
    for bone in ("wnape_a", "wnape_b"):
        made["si_rialza"]["tracks"].update({f"{bone}.lungo": away, f"{bone}.largo": 1.4 * away})
    for bone in WRAPS:
        for part, much in (("lungo", 1.0), ("largo", 1.4)):
            made["si_rialza"]["tracks"][f"{bone}.{part}"] = np.full(2, much * HIDDEN)
    # Stanco: bassa marea: pende tutto, la spirale e' mezza sciolta a terra, le ninfee quasi chiuse; si appisola, e si risveglia di soprassalto.
    do("stanco", 4.4, loop=True, nape=SHOWN, head="0:-22 .9:-19 1.7:-9 2.5:2 2.95:6 3.15:-28 3.5:-20 3.8:-24 4.4:-22", lid="0:.4 1.4:.6 2.2:.9 2.5:1 3.0:1 3.12:0 3.6:.2 4.4:.4",
       **layers({"s1": wave(1.5, 0.0, 1, 12.0), "s2": wave(1.5, 0.05, 1, 12.0), "s3": wave(2.0, 0.1, 1, 14.0), "s4": wave(1.5, 0.12, 1, 8.0), "n1": wave(2.0, 0.15, 1, 12.0), "n2": wave(1.5, 0.18, 1, 4.0), "c1": 14.0, "bloom": wave(2.0, 0.2, 1, -14.0)}, coil(wave(0.03, 0.1, 1, 0.44), 0.02), row(wave(4.0, 0.2, 1, -84.0), 0.03), tips(wave(5.0, 0.3, 1, 14.0), 0.03), shut(wave(0.06, 0.1, 1, 0.66)), aim(-0.24), quiver(2.5), soul(-0.3), {"l1a_y": -7.0, "l2a_y": -5.0}))
    # Impaurito: bocciolo: la spirale strettissima, le foglie a mantello, il muso sotto; trema, e a meta' giro si stringe ancora.
    gasp = lambda p: np.where(p < 0.4, 0.0, np.where(p < 0.5, np.sin(np.pi * np.clip((p - 0.4) / 0.2, 0, 0.5)) ** 2, np.cos(np.pi * np.clip((p - 0.5) / 1.0, 0, 0.5)) ** 2))
    shake = lambda much, late=0.0: (lambda p: much * np.sin(TAU * (13 * p - late)))
    do("teme", 1.3, loop=True, nape=SHOWN, x=lambda p: -4.0 + 0.9 * np.sin(TAU * 13 * p + 1.0) - 2.0 * gasp(p), head=lambda p: -2.0 + 1.4 * np.sin(TAU * 13 * p) + 7.0 * gasp(p), lid="0:.25 .5:.25 .56:1 .66:.25",
       **layers({"s1": lambda p: -16.0 - 3.0 * gasp(p), "s2": lambda p: 20.0 + 3.0 * gasp(p), "s3": lambda p: 18.0 + 3.0 * gasp(p), "s4": 12.0, "n1": lambda p: 18.0 + 3.0 * gasp(p), "n2": 8.0}, {b: shake(0.8, 0.13 * i) for i, b in enumerate(SPINE)}, coil(lambda p: -0.27 - 0.05 * gasp(p), 0.0, 3), mantle(lambda p: 0.92 + 0.06 * gasp(p), 0.0), tips(shake(3.0), 0.05), shut(lambda p: 0.95 + 0.05 * gasp(p), 0.0), aim(-0.34), {m + "b": shake(5.0, 0.2 * i) for i, m in enumerate(AIM)}, soul(-0.6)))
    # Pronto: tutto teso: gli stami puntano avanti, le foglie mezze alzate, la spirale carica che pulsa.
    do("pronto", 1.5, loop=True, x=wave(1.5, 0.05, 1, -4.0), head=wave(2.5, 0.1, 1, -36.0), lid=0.2,
       **layers({"s1": wave(2.0, 0.0, 1, -20.0), "s2": wave(2.0, 0.1, 1, 12.0), "s3": 10.0, "s4": wave(2.0, 0.2, 1, 10.0), "n1": wave(2.0, 0.25, 1, 6.0), "n2": 4.0}, coil(wave(0.07, 0.0, 1, -0.17), 0.02, 3), row(wave(8.0, 0.0, 1, 40.0), 0.04), tips(wave(5.0, 0.2, 1, -6.0), 0.04), wide(wave(0.15, 0.1, 1, 0.45)), aim(wave(0.08, 0.0, 1, 1.15), 0.05), quiver(3.0), soul(wave(0.35, 0.0, 1, 0.7))))
    # Contento: due saltelli sulla molla della coda, e le ninfee si aprono di scatto con le foglie.
    do("esulta", x=".09:-3 .22:5 .34:-3 .46:3 .6:0", y=".09:0 .19:22 .29:2 .38:13 .48:0", head=".08:16 .18:-26 .26:-8 .34:-28 .44:4 .52:-6 .62:0", lid=".16:0 .22:.8 .4:.8 .5:0",
       **layers({"s1": ".08:-8 .2:-4 .44:-5 .58:0", "s2": ".08:12 .2:-8 .44:8 .58:0", "s3": ".08:10 .2:-6 .44:6 .58:0", "n1": ".08:10 .2:-12 .44:4 .58:0", "c1": ".09:0 .2:-34 .4:0"}, coil(".08:-.22 .18:.36 .32:.08 .43:-.2 .54:.05 .64:0", 0.003), row(".08:-20 .2:50 .3:10 .38:40 .5:-6 .62:0", 0.004), tips(".08:12 .2:-26 .32:22 .42:-10 .56:0", 0.004), wide(".1:-.3 .22:1.5 .4:1 .58:0", 0.004), soul(".2:1.2 .4:.8 .58:0"), aim(".08:-.2 .2:.5 .4:.2 .58:0", 0.004)))
    # Vinto: la spirale si srotola tutta verso l'alto dietro di lui, come una fontana, le foglie a ruota, le ninfee spalancate; poi si riavvolge.
    do("trionfa", y=".1:0 .3:26 .5:40 .74:38 .9:12 1.0:0", x=".1:-2 .4:6 .8:6 1.0:0", head=".1:20 .3:-30 .48:-42 .78:-40 .94:4 1.1:0", lid=".3:0 .46:.8 .76:.8 .88:0",
       **layers({"s1": ".1:-10 .32:4 .5:8 .78:8 1.0:0", "s2": ".1:14 .32:-8 .5:-10 .78:-10 1.0:0", "s3": ".1:12 .32:-2 .78:-2 1.0:0", "n1": ".1:12 .34:-14 .5:-18 .78:-17 1.0:0", "n2": ".1:8 .34:-12 .78:-14 1.0:0", "c1": ".1:0 .3:20 .5:38 .78:34 .98:0"}, coil(".1:-.26 .26:.5 .4:1.0 .56:.84 .72:.95 .9:.1 1.0:-.08 1.1:0", 0.006), row(".1:-24 .3:50 .46:34 .6:56 .74:36 .92:-6 1.08:0", 0.008), tips(".12:14 .32:-26 .48:16 .62:-18 .78:12 .95:0", 0.008), shut(".1:.5 .24:0 1.1:0"), wide(".2:0 .42:1.7 .56:1.2 .7:1.7 .84:1 1.05:0", 0.008), soul(".12:-.3 .4:1.5 .78:1.3 1.0:0"), aim(".1:-.2 .36:.6 .5:.3 .64:.6 .8:.3 1.0:0", 0.01)))
    # Sussulta: si richiude di scatto: ninfee, spirale e stami, poi riapre piano.
    do("sussulta", x=".05:-7 .14:0 .22:-5 .31:1 .44:0", head=".05:-24 .13:10 .2:-5 .27:8 .34:-3 .42:3 .54:0", lid=".04:0 .08:1 .2:0",
       **layers({"s1": ".06:-8 .2:4 .4:0", "s2": ".06:12 .24:3 .46:0", "s3": ".06:10 .24:3 .46:0", "n1": ".06:14 .22:4 .44:0", "n2": ".06:10 .22:3 .44:0"}, coil(".07:-.26 .2:-.2 .4:.05 .56:0", 0.004, 3), row(".06:34 .18:-26 .36:4 .52:0", 0.006), tips(".06:-20 .2:20 .4:0", 0.006), shut(".07:.95 .2:.85 .46:0", 0.004), aim(".05:.55 .16:-.2 .34:.04 .5:0", 0.005)))
    # Le radici dei viticci dell'abbraccio girano col busto, se no uscirebbero dalla schiena.
    for clip in made.values():
        for bone, (left, up, spine) in ROOTS.items():
            turn = [clip["tracks"][f"{name}.giro"] for name in spine if f"{name}.giro" in clip["tracks"]]
            angle = np.radians(sum(turn)) if turn else np.zeros(2)
            clip["tracks"][f"{bone}.x"] = np.cos(angle) * left + np.sin(angle) * up
            clip["tracks"][f"{bone}.y"] = np.cos(angle) * up - np.sin(angle) * left
    made["teme"]["slow"] = (0.42, [f"l{k}{part}" for k in range(1, 5) for part in "abc" if (k, part) != (4, "c")])     # le foglie sono lunghe: si raccolgono, non scattano
    return stride(made, cammina=90.0, corre=190.0, galoppa=300.0)
