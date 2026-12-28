"""I gesti solo di Lampuro: la coda di lampadine e' il suo stendardo. La sventola quando vince, gli ciondola spenta davanti
quando e' stanco, gli fa da puntello quando si piega all'indietro. I nomi dei gesti sono quelli di rig_lemur."""

import numpy as np

from rig_lemur import act
from rig_moods import FLINCH, JOY, TRIUMPH, looped
from rig_moves import RATE

TAU = 2 * np.pi
# Dove punta ogni pezzo di coda da steso (gradi, 0 = dritto indietro, + = in su): il bulbo posa per ultimo.
FLAT = (-30, -6, 1, 3, 2, 4)


def own(body):
    return {"sferza": smash(body), "piomba": plunge(body), "posa": dip(body), "chiama": conduct(body), "incita": lasso(body), "teme": hide(body), "pronto": guard(body), "sussulta": jolt(body), "schiva": limbo(body), "stanco": weary(body), "esulta": fist(body), "trionfa": banner(body)}


def limbo(body):
    """Si piega tutto all'indietro, la coda lo regge, e il colpo gli passa sopra."""
    s = 0.56
    return act(body, s, (0.13, 0.36), crouch=[(0, 0), (0.04, -2), (0.14, 8), (0.24, 8), (0.37, -5), (0.47, 2), (s, 0)], ahead=[(0, 0), (0.13, -12), (0.24, -10), (0.38, 2), (s, 0)], lean=[(0, 0), (0.13, -14), (0.24, -13), (0.38, 7), (0.48, -1), (s, 0)],
               trunk=[(0, 0), (0.04, 4), (0.14, -52), (0.24, -48), (0.38, 11), (0.48, -2), (s, 0)], head=[(0, 0), (0.14, 24), (0.24, 26), (0.38, -8), (0.48, 2), (s, 0)], arms=[(0, 0), (0.05, -10), (0.15, 34), (0.25, 28), (0.39, -14), (0.49, 3), (s, 0)],
               tail=[(0, 0), (0.05, 8), (0.16, -46), (0.25, -40), (0.41, 18), (0.51, -2), (s, 0)], curl=[(0, 0), (0.17, 20), (0.27, 10), (0.43, -12), (s, 0)], ears=[(0, 0), (0.13, 24), (0.26, 10), (0.4, -8), (s, 0)], lids=[(0, 0), (0.07, 0.4), (0.24, 0.3), (0.35, 0), (s, 0)])


def weary(body):
    """La coda e' troppo pesante da tenere su: il bulbo gli ciondola davanti, e lui curvo dietro."""
    s = 2.6
    made = looped(lambda s, r: act(body, s, (), crouch=r([(0, 8), (0.3, 11), (0.8, 6), (1.3, 13), (1.6, 13), (2.6, 8)]), ahead=r([(0, -5), (1.3, 6), (2.6, -5)]), lean=r([(0, 2), (1.3, 12), (2.6, 2)]), trunk=r([(0, 17), (0.65, 12), (1.3, 22), (2.0, 14), (2.6, 17)]), head=r([(0, 16), (0.9, 20), (1.4, 32), (1.62, 34), (1.75, 14), (2.0, 18), (2.6, 16)]),
                                   arms=r([(0, -34), (0.7, -29), (1.4, -40), (2.6, -34)]), tail=r([(0, 60), (0.7, 54), (1.4, 68), (2.1, 58), (2.6, 60)]), curl=r([(0, 26), (0.5, 16), (1.1, 30), (1.7, 34), (2.2, 22), (2.6, 26)]), ears=r([(0, 24), (0.65, 20), (1.3, 28), (2.6, 24)]),
                                   lids=r([(0, 0.55), (0.9, 0.6), (1.2, 1.0), (1.62, 1.0), (1.72, 0.2), (2.0, 0.5), (2.6, 0.55)])), s)
    made.pop("beats", None)
    return made


def fist(body):
    """Esulta alzando un pugno solo, con la coda che gli scatta dritta sopra la testa."""
    s = JOY
    raised = [(0, 0), (0.1, -14), (0.22, 48), (0.31, 34), (0.4, 50), (0.56, 0), (s, 0)]
    return act(body, s, (), {"an1.giro": [(at, -v * 0.5) for at, v in raised], "af1.giro": [(at, -0.55 * v) for at, v in raised]}, crouch=[(0, 0), (0.1, 10), (0.22, -7), (0.31, -1), (0.4, -6), (0.54, 5), (s, 0)], lean=[(0, 0), (0.1, 3), (0.22, -5), (0.4, -4), (s, 0)],
               trunk=[(0, 0), (0.1, 10), (0.22, -12), (0.4, -10), (0.56, 2), (s, 0)], head=[(0, 0), (0.1, 9), (0.22, -18), (0.4, -16), (0.56, 3), (s, 0)], arms=[(0, 0), (0.1, -18), (0.22, 22), (0.4, 20), (0.56, -4), (s, 0)], tail=[(0, 0), (0.1, 22), (0.24, -32), (0.42, -26), (0.58, 4), (s, 0)],
               curl=[(0, 0), (0.12, 18), (0.26, -30), (0.44, -18), (0.6, 4), (s, 0)], ears=[(0, 0), (0.1, 12), (0.24, -12), (0.56, 8), (s, 0)], lids=[(0, 0), (0.12, 0.6), (0.18, 0), (s, 0)])


def banner(body):
    """Trionfa: braccia al cielo, e la coda sventola come una bandiera di luce, da dietro a davanti."""
    s = TRIUMPH
    return act(body, s, (), crouch=[(0, 0), (0.1, 11), (0.22, -8), (0.4, 1), (0.52, -6), (0.68, 2), (0.8, -7), (0.95, 8), (1.05, -1), (s, 0)], lean=[(0, 0), (0.22, 5), (0.46, -7), (0.72, 6), (0.95, 0), (s, 0)], trunk=[(0, 0), (0.1, 10), (0.24, -4), (0.48, -14), (0.72, -3), (0.96, 5), (s, 0)],
               head=[(0, 0), (0.1, 10), (0.24, -18), (0.48, -10), (0.72, -20), (0.96, 5), (s, 0)], arms=[(0, 0), (0.1, -28), (0.24, 64), (0.36, 50), (0.48, 66), (0.6, 52), (0.76, 66), (0.96, -8), (1.06, 2), (s, 0)], tail=[(0, 0), (0.1, 16), (0.28, -66), (0.52, 52), (0.76, -60), (0.98, 10), (s, 0)],
               curl=[(0, 0), (0.16, 22), (0.34, -34), (0.58, 34), (0.82, -30), (1.02, 6), (s, 0)], ears=[(0, 0), (0.1, 14), (0.24, -14), (0.96, 12), (s, 0)], lids=[(0, 0), (0.12, 0.6), (0.2, 0), (0.44, 0), (0.5, 1), (0.8, 1), (0.9, 0), (s, 0)])


def smash(body):
    """Si alza in punta con la coda tutta indietro, la cala con tutto il corpo e resta li' a premere: la corrente passa."""
    return act(body, 1.3, (0.4, 0.52, 0.86, 1.16), {"t6.giro": ".5:0 .56~0.84:0:7"}, crouch=".2:7 .38:-9 .44:-8 .53:18 .62:13 .74:16 .86:13 1.02:-5 1.14:3 1.24:0", ahead=".2:-5 .4:-17 .53:22 .72:18 .86:18 1.04:-4 1.18:0", lean=".2:3 .4:-17 .53:25 .62:20 .74:26 .88:20 1.05:-8 1.2:0",
               trunk=".2:6 .4:-28 .53:32 .62:25 .74:33 .88:25 1.05:-9 1.2:0", head=".2:-4 .4:10 .53:-32 .62:-22 .74:-33 .88:-22 1.05:7 1.2:0", arms=".2:-14 .4:48 .53:-24 .74:-16 .88:-20 1.05:12 1.2:0", tail=".2:16 .4:-46 .53:100 .62:88 .74:98 .88:82 1.07:-18 1.2:0", curl=".2:10 .4:-30 .54:20 .62:-4 .74:16 .9:0 1.07:-10 1.2:0",
               ears=".4:20 .53:-14 .88:-6 1.05:12 1.2:0", lids=".3:.3 .84:.35 1.0:0")


def plunge(body):
    """La coda lo lancia come una molla; in aria si apre a braccia larghe, poi piomba con mani e coda insieme e rimbalza via."""
    return act(body, 1.4, (0.3, 0.68, 0.88, 1.18), crouch=".12:-5 .27:20 .31:21 .4:-12 .54:-4 .68:14 .75:20 .88:9 1.0:-10 1.18:12 1.3:-2", up=".31:0 .43:14 .58:17 .67:0 .88:0 1.02:12 1.17:0", ahead=".27:-10 .5:2 .68:12 .88:9 1.18:0", lean=".27:14 .42:-28 .55:6 .68:34 .8:27 .88:31 1.03:-26 1.19:7 1.32:0",
               trunk=".12:-6 .28:24 .42:-28 .57:-8 .69:34 .88:29 1.04:-24 1.2:9 1.33:0", head=".28:-16 .42:18 .57:12 .69:-36 .88:-28 1.04:20 1.2:-4 1.32:0", arms=".12:14 .28:-42 .42:46 .58:60 .69:-12 .88:-8 1.04:52 1.2:-10 1.32:0", tail=".12:-10 .28:44 .43:-60 .58:-48 .7:86 .8:66 .88:80 1.05:-46 1.22:10 1.33:0",
               curl=".28:30 .45:-30 .6:-10 .72:16 .9:0 1.06:-20 1.22:6", ears=".28:16 .42:30 .58:-10 .7:-20 .9:-10 1.04:26 1.2:-6", lids=".2:.4 .4:0 .62:0 .68:.7 .8:.35 .9:.35 1.0:0")


def dip(body):
    """Resta dritto, a braccia aperte, e fa scendere la coda davanti a se' come una gru: il bulbo tocca due volte."""
    return act(body, 1.2, (0.24, 0.34, 0.5, 0.95), crouch=".2:6 .34:-6 .42:-1 .5:-7 .66:-5 .82:6 .98:0", ahead=".2:6 .34:-10 .66:-9 .95:0", lean=".2:5 .34:-13 .42:-10 .5:-14 .66:-12 .95:0", trunk=".2:9 .34:-15 .42:-9 .5:-16 .66:-13 .82:5 .98:0", head=".2:-5 .34:32 .42:24 .5:33 .66:29 .82:-5 .98:0",
               arms=".2:-24 .34:20 .42:12 .5:22 .66:18 .84:-8 1.0:0", tail=".2:-34 .35:134 .42:112 .51:134 .66:121 .94:-10 1.08:0", curl=".2:-16 .35:20 .42:6 .51:22 .66:18 .92:-8 1.06:0", ears=".34:-14 .66:-10 .84:10 1.0:0", lids=".26:0 .36:.45 .66:.45 .8:0")


def conduct(body):
    """Chiama come un direttore d'orchestra: si raccoglie, e in tre riprese tira su braccia, busto e coda, fino al lampo."""
    return act(body, 1.35, (0.28, 0.86, 1.1), {"t6.giro": ".82:0 .86~1.0:0:6"}, crouch=".14:18 .28:7 .4:11 .54:1 .66:5 .84:-10 .96:-8 1.1:7 1.22:0", lean=".14:7 .28:2 .4:5 .54:-3 .84:-8 .96:-7 1.1:3 1.22:0", trunk=".14:24 .28:13 .4:17 .54:1 .66:6 .84:-20 .96:-17 1.1:6 1.22:0", head=".14:22 .28:8 .4:14 .54:-6 .66:3 .84:-32 .96:-27 1.1:7 1.22:0",
               arms=".14:-50 .28:-8 .4:-18 .54:30 .66:20 .84:68 .96:62 1.1:-10 1.22:0", tail=".14:52 .28:30 .4:36 .54:4 .66:10 .84:-34 .96:-30 1.1:14 1.24:0", curl=".14:34 .28:10 .4:20 .54:-8 .66:4 .84:-32 .96:-26 1.1:10 1.24:0", ears=".14:22 .3:4 .4:12 .54:-6 .84:-18 1.1:14 1.24:0", lids=".1:1 .22:1 .32:.4 .42:.5 .54:0")


def lasso(body):
    """Per gli altri: la coda gli gira sopra la testa come un lazo, e lui le balla sotto passando il peso da un piede all'altro."""
    return act(body, 1.5, (0.2, 0.55), {"af1.giro": ".4:24 .62:-26 .82:26 1.02:-24 1.22:0", "an1.giro": ".4:24 .62:-26 .82:26 1.02:-24 1.22:0"}, crouch=".1:5 .2:9 .3:-2 .4:6 .52:-4 .62:7 .72:-4 .82:7 .92:-4 1.02:7 1.14:-3 1.26:3 1.4:0", ahead=".2:-7 .4:9 .62:-9 .82:9 1.02:-8 1.22:0", lean=".2:-10 .4:14 .62:-16 .82:16 1.02:-14 1.22:5 1.36:0",
               trunk=".2:12 .4:-16 .62:4 .82:-18 1.02:4 1.22:-3 1.36:0", head=".2:6 .4:-18 .62:-4 .82:-20 1.02:-4 1.22:2 1.36:0", arms=".2:-16 .4:40 1.02:42 1.22:0", tail=".2:-34 .4:56 .62:-62 .82:60 1.02:-54 1.22:22 1.38:0", curl=".2:20 .3:-26 .51:34 .72:-34 .92:34 1.12:-24 1.3:0", ears=".2:12 .4:-14 .62:14 .82:-14 1.02:12 1.22:0", lids=".5:0 .58:1 1.06:1 1.16:0")


def hide(body):
    """Ha paura: si accuccia dietro la sua coda, tirata davanti come un lenzuolo; il bulbo va e viene, e lui sbircia di lato."""
    s = 1.6
    at = np.arange(int(round(s * RATE)) + 1) / RATE
    quake = lambda much, shift=0.0: much * np.sin(TAU * (at * 8.125 + shift))
    return bare(act(body, s, (), {"show_dark.lungo": lit(s, (0.1, 0.16), (0.24, 0.34), (1.2, 1.26), (1.34, 1.5)), "head.x": ".5:0 .72:-9 1.05:-9 1.28:0"}, loop=True, crouch=["0:17 .5:17 .72:12 1.05:12 1.3:17", quake(0.6)], ahead=[-10.0, quake(1.0, 0.3)], lean=-14.0, trunk=["0:22 .5:22 .72:10 1.05:10 1.3:22", quake(1.0, 0.2)],
                    head=["0:14 .5:14 .72:-8 .86:-4 1.05:-9 1.3:14", quake(1.8, 0.4)], arms=[-34.0, quake(3.0)], tail=[54.0, quake(0.9, 0.1)], curl=[27.0, quake(2.4, 0.5)], ears=["0:36 .5:36 .7:-8 1.06:-8 1.28:36", quake(3.0, 0.1)], lids="0:.8 .5:.8 .64:0 1.1:0 1.22:.8"))


def guard(body):
    """Pronto: piantato a gambe larghe, la coda alta davanti come quella di uno scorpione, le mani che cercano la presa."""
    return bare(act(body, 1.2, (), {"hf.x": 11.0, "hn.x": -11.0}, loop=True, crouch="0:17 .3:12 .6:18 .9:12", ahead="0:-4 .6:6", lean="0:6 .6:13", trunk="0:14 .3:18 .6:13 .9:19", head="0:-22 .3:-26 .6:-21 .9:-27", arms="0:26 .3:6 .6:28 .9:6", tail="0:38 .3:50 .6:36 .9:52", curl="0:10 .15:22 .3:4 .45:22 .6:8 .75:24 .9:4 1.05:22",
                    ears="0:-14 .4:-14 .46:4 .53:-16 .6:-14", lids=0.32))


def jolt(body):
    """La coda gli scatta dritta e lo tira su di peso: ricade accucciato, con le mani avanti."""
    return bare(act(body, FLINCH, (), {"show_dark.lungo": lit(FLINCH, (0.1, 0.16), (0.2, 0.25))}, up=".03:0 .12:14 .23:0", crouch=".03:4 .1:-10 .24:13 .42:8", ahead=".1:-12 .26:-9 .44:-5", lean=".1:-24 .25:-12 .42:-7", trunk=".1:-24 .25:16 .42:9", head=".1:-14 .23:26 .42:10", arms=".08:62 .25:20 .42:12",
                    tail=".07:20 .15:-62 .3:-26 .44:-12", curl=".08:20 .16:-40 .3:20 .44:8", ears=".08:-20 .24:36 .44:22", lids=".2:0 .25:1 .3:1 .38:0"))


def lit(s, *off):
    """Il bulbo spento (1) nei tratti dati, acceso (0) negli altri."""
    at = np.arange(int(round(s * RATE)) + 1) / RATE
    dark = np.zeros(len(at))
    for start, end in off:
        dark[(at >= start - 1e-6) & (at <= end + 1e-6)] = 1.0
    return dark


# L'ultima posa da steso, a pancia in giu': i gesti, e le ossa mosse a parte.
SPENT = {"crouch": 15, "ahead": 26, "lean": 122, "trunk": 14, "head": -20, "arms": 0, "ears": 20}
LIMBS = {"hf.x": -4, "hn.x": 12, "af1.giro": -70, "af2.giro": 6, "an1.giro": -112, "an2.giro": -10}


def felled(body, bones):
    """Le gambe cedono, si aggrappa all'aria con le braccia e cade lungo in avanti. La coda gli crolla dietro, e il bulbo si spegne."""
    end = lambda name, line: f"{line} 1.0:{(SPENT | LIMBS)[name]}"
    clip = act(body, 1.0, (0.35,), {"hf.x": end("hf.x", ".32:0 .56:-4"), "hn.x": end("hn.x", ".36:0 .62:12"), "af1.giro": end("af1.giro", ".09:-46 .3:-30 .5:-88 .6:-66"), "af2.giro": end("af2.giro", ".09:-20 .3:-10 .6:10"), "an1.giro": end("an1.giro", ".09:46 .32:20 .52:-96 .64:-118"), "an2.giro": end("an2.giro", ".09:20 .34:20 .66:-14"),
                                    "show_dark.lungo": lit(1.0, (0.1, 0.15), (0.5, 0.55), (0.62, 0.66), (0.74, 1.0))},
               crouch=end("crouch", ".08:-5 .28:9 .36:9 .52:17 .62:13 .72:15"), ahead=end("ahead", ".09:-13 .3:-4 .54:26"), lean=end("lean", ".09:-22 .28:24 .52:128 .62:116 .72:122"), trunk=end("trunk", ".09:-24 .28:26 .52:4 .62:18 .74:14"), head=end("head", ".08:-18 .28:24 .48:-28 .56:-10 .66:-24 .76:-20"),
               ears=end("ears", ".09:30 .3:-10 .56:30"), lids=".05:.9 .2:.4 .46:.6 .62:1 1.0:1", tail=".09:26 .3:0", curl=".1:20 .32:0")
    return laid(clip, bones)


def risen(body, lying):
    """Riapre gli occhi, si tira su puntando le mani, riporta i piedi sotto; per ultima si srotola la coda, e il bulbo si riaccende."""
    s = 1.1
    at = np.arange(int(round(s * RATE)) + 1) / RATE
    start = lambda name, line: f"0:{(SPENT | LIMBS)[name]} .14:{(SPENT | LIMBS)[name]} {line}"
    clip = act(body, s, (), {"hf.x": start("hf.x", ".3:-4 .5:0"), "hn.x": start("hn.x", ".26:12 .46:0"), "hf.y": ".3:0 .4:6 .5:0", "hn.y": ".26:0 .36:6 .46:0", "af1.giro": start("af1.giro", ".28:-54 .5:20 .7:-10 .9:0"), "af2.giro": start("af2.giro", ".3:26 .55:0"), "an1.giro": start("an1.giro", ".3:-96 .56:14 .74:-6 .92:0"), "an2.giro": start("an2.giro", ".56:6 .8:0"),
                             "show_dark.lungo": lit(s, (0.0, 0.5), (0.55, 0.6), (0.66, 0.69))},
               crouch=start("crouch", ".3:9 .42:3 .56:4 .66:-4 .78:3 .92:0"), ahead=start("ahead", ".56:-3 .8:0"), lean=start("lean", ".3:98 .6:-9 .77:4 .92:0"), trunk=start("trunk", ".28:-8 .44:20 .64:-8 .8:3 .94:0"), head=start("head", ".28:-34 .44:4 .6:-8 .68:10 .76:-9 .85:5 .95:0"), ears=start("ears", ".4:0 .6:-14 .7:12 .8:-6 .92:0"), lids="0:1 .13:1 .22:.3 .3:.9 .42:0")
    turned = clip["tracks"]["body.giro"]
    for i in range(6):
        name = f"t{i + 1}.giro"
        left = 1 - np.clip((at - 0.2 - 0.03 * i) / 0.56, 0, 1)
        left = left ** 3 * (10 - 15 * left + 6 * left ** 2)
        # La radice resta per terra mentre il busto si alza: segue il suo giro al contrario.
        clip["tracks"][name] = clip["tracks"][name] + left * (float(lying["tracks"][name][-1]) + (turned[0] - turned if i == 0 else 0.0))
    clip["beats"] = ()
    return clip


def bare(clip):
    clip.pop("beats", None)
    return clip


def laid(clip, bones):
    """Da steso la coda e' tutta per terra dietro di lui, posata un pezzo dopo l'altro."""
    t = clip["tracks"]
    at = np.arange(len(t["body.y"])) / RATE
    before = float(t["body.giro"][-1])
    for i, (_, (x0, y0), (x1, y1)) in enumerate(bones):
        drawn = np.degrees(np.arctan2(y0 - y1, x1 - x0))
        turn = (FLAT[i] - drawn - before + 180) % 360 - 180
        before += turn
        down = np.clip((at - 0.16 - 0.035 * i) / 0.34, 0, 1)
        down = down * down * (3 - 2 * down) + 0.05 * np.sin(np.pi * np.clip((at - 0.52 - 0.035 * i) / 0.2, 0, 1)) * -1.0
        name = f"t{i + 1}.giro"
        if i == 0:
            # La radice si posa sul terreno, comunque sia girato il busto in quel momento.
            turn = turn + t["body.giro"][-1] - t["body.giro"]
        t[name] = t[name] * (1 - np.clip(at / 0.3, 0, 1)) + turn * down
    return clip
