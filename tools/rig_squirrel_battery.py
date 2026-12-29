"""Scossetto: una pila con le zampe. Tutto quello che fa lo carica: striscia i piedi, si sfrega le mani, rotola; il pelo gli si
rizza sempre di piu', e a un certo punto si scarica in un colpo solo e gli si affloscia addosso. Allora ricomincia da capo."""

import numpy as np

from rig_float import EVEN, both, off_ground
from rig_four import TAU, book, curve, gait, layers, rise, scaled
from rig_moves import wave

OFF = -0.985


def fur(*lines):
    """Quanto e' rizzato il pelo, tutto insieme: 0 = come nel disegno, 0.2 = carico, -0.25 = scarico."""
    return layers(*({**both("fur", line, 1.0), **both("crest", line, 1.0)} for line in lines))


def zap(line):
    """I lampi: OFF = spenti."""
    return {**both("zap1", line, EVEN), **both("zap2", line, EVEN), **both("zap3", line, EVEN)}


def rub(start, end, step=0.09, much=24.0):
    """Le mani che si sfregano: una va mentre l'altra torna."""
    near, far, t, side = [f"{start}:0"], [f"{start}:0"], start + step, 1
    while t < end - 1e-6:
        near.append(f"{t:.3f}:{-34 + side * much / 2:.0f}")
        far.append(f"{t:.3f}:{-20 - side * much / 2:.0f}")
        t, side = t + step, -side
    return " ".join(near + [f"{end + 0.1:.3f}:0"]), " ".join(far + [f"{end + 0.1:.3f}:0"])


def twice(clip, s, extra):
    """Due salti in un giro: lo stesso passo due volte, piu' quello che cambia da un salto all'altro."""
    t = clip["tracks"]
    for name, v in t.items():
        t[name] = np.concatenate([np.asarray(v)[:-1], np.asarray(v)])
    n = len(t["body.y"])
    for name, how in extra.items():
        more = curve(s, how, True)
        t[name] = np.asarray(t.get(name, np.zeros(n)), float) + np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(more)), more)
    clip["carried"] = {foot: np.concatenate([v[:-1], v]) for foot, v in clip["carried"].items()}
    clip["seconds"] = s
    clip["stride"] *= 2
    return clip


def clips(r, bones, picture, rim):
    made, do = book(r)
    near, far = rub(1.5, 3.0)
    # Fermo: si sfrega le mani, il pelo sale, sale... pof. Resta li' tutto sgonfio, sbatte gli occhi, e si riprende piano.
    do("fermo", 5.6, loop=True, y=[wave(1.0, 0.0, 3), "0:0 1.5:0 2.9:4 3.04:-9 3.2:1 3.4:0"], roll=["0:0 1.4:0", "1.6~3.0:0:1.4:.045"], arm1=near, armf1=far, arm2=scaled(near, 0.5), **fur("0:0 1.5:0 2.96:.2 ^3.05:-.2 3.16:-.13 3.26:-.19 4.2:-.17 5.3:0", "1.8~3.0:0:.022:.03"),
       **zap(f"0:0 1.5:0 2.96:.25 ^3.05:.5 3.1:{OFF} 4.3:{OFF} 4.36:.1 4.42:{OFF} 4.9:{OFF} 4.98:.15 5.1:0"), head="0:0 1.4:0 2.0:7 2.9:-5 3.08:10 3.4:5 4.0:-6 4.4:-6 4.9:0", lid="0:0 .7:0 .78:1 .86:0 2.2:.3 2.9:.3 3.03:1 3.24:1 3.3:0 3.5:0 3.56:1 3.62:0 3.68:1 3.76:0", ears="0:0 1.6:0 2.9:-16 3.06:24 3.4:6 4.0:0 4.6:0 4.68:-14 4.78:0", tail="0:0 2.9:8 3.06:-12 3.3:3 3.5:-3 3.7:0")
    # Va: striscia i piedi per terra, come sul tappeto, apposta. Il pelo frizza.
    made["cammina"] = gait(r, 0.46, (0.0, 0.5), 0.58, 26.0, 3.0, curl=-4.0, late=0.5, y=wave(1.2, 0.2, 2, -4.0), roll=wave(3.2, 0.0, 1, 2.0), head=wave(-3.0, 0.1, 1, 3.0), arm1=wave(14.0, 0.0, 1), armf1=wave(-14.0, 0.0, 1), tail=wave(5.0, 0.2, 1, 3.0), **fur(lambda p: 0.05 + 0.022 * np.sin(TAU * 7 * p)), **zap(lambda p: 0.06 + 0.1 * np.sin(TAU * 5 * p)), ears=wave(4.0, 0.0, 2))
    # Corre a zig-zag: un salto a piedi pari di qua, uno di la'.
    hop = gait(r, 0.27, (0.0, 0.06), 0.4, 62.0, 13.0, curl=-16.0, late=0.6, lift=lambda p: 10.0 * np.maximum(np.sin(TAU * (p - 0.36)), 0), y=lambda p: 12.0 * np.sin(TAU * (p - 0.34)) - 1.0, squash=lambda p: -0.05 * np.sin(TAU * (p - 0.32)), rear=wave(4.0, 0.1, 1, -5.0), head=wave(-5.0, 0.2, 1, -2.0), tail=wave(-7.0, 0.3, 1, -4.0), ears=wave(8.0, 0.4, 1, -12.0), arm1=wave(12.0, 0.3, 1, -14.0), armf1=wave(-12.0, 0.3, 1, -8.0))
    made["corre"] = twice(hop, 0.54, {"body.giro": wave(8.0, 0.0, 1), "head.giro": wave(-6.0, 0.0, 1), **{f"{b}.{c}": (lambda p: 0.07 + 0.02 * np.sin(TAU * 9 * p)) for b in ("fur", "crest") for c in ("lungo", "largo")}})
    # Galoppa: rotola. Il pelo fa tutto lui, le zampe se le tiene in tasca.
    roll = lambda p: 360.0 * p
    do("galoppa", 0.6, loop=True, roll=roll, y=-16.0, front=1.0, tumble=1.0, back=1.0, hn_y=6.0, hf_y=10.0, squash=lambda p: 0.03 * np.sin(TAU * 2 * p), head=14.0, arm1=-16.0, armf1=16.0, tail=12.0, ears=-20.0, lid=0.75, **fur(lambda p: -0.02 + 0.03 * np.sin(TAU * 6 * p)), **zap(lambda p: 0.1 + 0.2 * np.sin(TAU * 4 * p)))
    near, far = rub(0.06, 0.3, 0.06, 30.0)
    # Colpisce: si sfrega, allunga un ditino, tac. La scossa. Il pelo gli schizza via tutto intorno e poi gli cade addosso.
    do("morde", x=".3:-6 .38:-7 .46:22 .6:18 .85:-2 1.0:0", y=[".3:-7 .38:-8 .46:3 .62:-5 .8:2 .92:0", ".08~.36:0:1.6:.03"], rear=".3:5 .38:6 .46:-13 .6:-9 .82:3 .98:0", hf_x=".38:0 .46:20 .66:20 .82:0", hf_y=".38:0 .42:10 .46:0 .66:0 .74:9 .82:0", arm1=[near, ".3:0 .38:-10 .46:30 .58:24 .74:0"], arm2=scaled(near, 0.5), armf1=[far, ".3:0 .39:24 .46:-88 .58:-80 .74:0"], armf2=[".38:0 .46:-16 .58:-12 .72:0"], armf1_lungo=".4:0 .46:.3 .58:.22 .7:0", head=".3:9 .4:12 .46:-7 .54:-4 .64:12 .8:-4 .96:0", **fur(".3:.1 .4:.17 ^.475:.42 .54:.3 .64:-.22 .72:-.14 .8:-.19 .95:-.1 1.1:0", ".1~.44:0:.03:.02"), **zap(f".3:.15 .44:.3 ^.475:.75 .54:.3 .58:{OFF} .92:{OFF} .96:.1 1.04:0"), lid=".32:.4 .44:.5 .48:1 .56:1 .62:0 .7:1 .76:0", ears=".38:-22 .48:26 .66:-6 .82:0", tail=".38:12 .48:-14 .62:5 .76:-3 .9:0")
    # Piomba: salta, si appallottola a mezz'aria, gira una volta e cade di pancia: tutta la carica in terra.
    do("piomba", y=".12:-8 .28:-14 .4:58 .52:80 .6:64 .67:12 .72:-2 .77:-6 .82:-15 .96:3 1.08:0", x=".28:-6 .52:4 .68:12 .96:8 1.2:0", roll=[(lambda p: 360.0 * np.clip((p * 1.4 - 0.34) / 0.3, 0, 1)), ".28:-8 .36:0"], tumble=".34:0 .38:1 .6:1 .66:0", back=".3:0 .34:1 .64:1 .68:0", squash=".12:.05 .28:.08 .38:-.08 .56:.05 .66:-.05 .7:.17 .77:.03 .84:.08 .98:0", hn_y=".34:0 .44:12 .6:12 .68:0", hf_y=".34:0 .44:14 .6:14 .68:0", head=".28:10 .4:16 .6:12 .7:14 .82:-6 1.0:0", arm1=".28:20 .4:-20 .6:-20 .7:-70 .84:-50 1.0:0", armf1=".28:20 .4:20 .6:20 .7:-58 .84:-42 1.0:0",
       **fur(".28:.1 .5:.16 .66:.2 ^.705:.46 .78:.25 .88:-.2 .96:-.13 1.04:-.17 1.3:0", ".3~.66:0:.025:.025"), **zap(f".28:.2 .66:.4 ^.705:.8 .78:.3 .84:{OFF} 1.14:{OFF} 1.18:.1 1.28:0"), lid=".28:.3 .36:1 .74:1 .84:0 .92:1 .98:0", ears=".28:-14 .5:-20 .7:28 .86:-6 1.0:0", tail=".28:10 .5:14 .7:-16 .84:6 1.0:0")
    # Soffia: si scrolla come un cane bagnato, e gli partono tutti gli aghi di luce.
    do("soffia", x=".24:5 .34:-8 .5:-4 .7:0", y=".24:-9 .34:4 .46:-4 .62:0", rear=".24:-7 .34:9 .5:4 .7:0", head=[".24:15 .34:-10 .5:-5 .72:0", ".36~.6:0:6:.035"], roll=[".24:0 .36:0", ".34~.62:0:5:.035"], arm1=".24:-26 .34:44 .5:36 .72:0", armf1=".24:-20 .34:-44 .5:-36 .72:0", **fur(".24:-.09 .3:-.1 ^.35:.44 .42:.2 .48:.34 .58:.05 .66:-.18 .74:-.1 .84:-.15 1.04:0"), **zap(f".24:.1 .3:.2 ^.35:.7 .4:{OFF} .44:.5 .5:{OFF} .88:{OFF} .92:.1 1.02:0"), lid=".2:.4 .28:1 .6:1 .68:0 .78:1 .84:0", ears=".24:-18 .35:28 .5:-10 .6:12 .74:0", tail=[".24:10 .35:-16 .5:4 .7:0", ".36~.6:0:7:.04"])
    # Posa: si gira, si strappa un ciuffo dalla coda (ahi) e lo mette giu' con due dita.
    do("posa", rear=".1:7 .16:8 .34:-15 .5:-13 .62:-15 .85:0", x=".14:-6 .34:8 .6:8 .85:0", y=".14:2 .34:-5 .6:-5 .85:0", head=".1:-14 .17:-16 .2:-8 .34:14 .6:12 .74:-9 .95:0", arm1=".1:60 .16:66 .2:30 .34:-52 .5:-42 .6:-50 .7:-20 .9:0", arm2=".1:36 .16:44 .2:10 .34:-14 .6:-10 .85:0", armf1=".16:-20 .34:-46 .6:-40 .85:0", **fur(".1:.03 .16:.08 ^.21:-.14 .27:-.03 .34:-.07 .62:-.1 .72:.05 .9:0"), **zap(f".14:.1 .18:.4 .22:{OFF} .5:{OFF} .56:.1 .66:0"), lid=".12:.2 .18:1 .26:1 .32:0 .5:.3 .62:0", ears=".18:24 .34:-8 .6:-8 .72:16 .9:0", tail=".12:9 .21:-13 .3:4 .42:0", hf_x=".2:0 .3:-4 .66:-4 .82:0", hf_y=".2:0 .25:7 .3:0 .66:0 .74:7 .82:0")
    # Chiama: si gonfia, si gonfia, le guance piene, trema, non si vede piu' la faccia... BUM. E resta un cosino magro magro.
    near, far = rub(0.1, 0.8, 0.055, 26.0)
    do("chiama", y=[".28:-7 .8:2 .87:-15 .96:2 1.08:0", ".3~.84:0:2.2:.03"], squash=".28:.05 .8:-.05 .87:.12 1.0:0", **fur(".12:.05 .28:.1 .5:.2 .7:.3 .84:.4 ^.89:.66 .95:-.27 1.02:-.17 1.1:-.23 1.26:0", ".25~.86:0:.035:.022"), **zap(f".12:{OFF} .2:0 .28:.1 .5:.3 .84:.55 ^.89:.95 .94:{OFF} 1.14:{OFF} 1.2:.1 1.28:0"), arm1=[near, ".84:0 .89:50 1.04:40 1.2:0"], arm2=scaled(near, 0.6), armf1=[far, ".84:0 .89:-50 1.04:-40 1.2:0"], head=".28:9 .6:12 .84:15 .9:-15 1.02:-3 1.12:-7 1.26:0", lid=".28:.5 .6:.8 .8:1 .9:1 .98:0 1.08:0 1.12:1 1.17:0", ears=".28:-14 .84:-28 .9:32 1.04:6 1.2:0", tail=".28:6 .84:14 .9:-18 1.0:6 1.14:0", hf_x=".84:0 .89:-10 1.08:-10 1.2:0", hn_x=".84:0 .89:10 1.04:10 1.16:0", hf_y=".84:0 .87:8 .9:0", hn_y=".84:0 .87:8 .9:0")
    # Incita: batte le mani, e a ogni battito il pelo fa un salto. Poi un pugnetto in aria.
    do("incita", arm1=".12:-24 .19:-66 .26:-24 .37:-24 .44:-66 .51:-24 .62:-24 .69:-66 .78:-10 .92:-150 1.16:-146 1.36:0", arm2=".12:20 .19:-18 .26:20 .37:20 .44:-18 .51:20 .62:20 .69:-18 .8:0 .92:-20 1.16:-10 1.34:0", armf1=".12:-44 .19:-2 .26:-44 .37:-44 .44:-2 .51:-44 .62:-44 .69:-2 .82:10 .92:-84 1.16:-78 1.36:0", y=".12:-5 .19:4 .28:-5 .44:4 .53:-5 .69:4 .82:-11 .94:16 1.04:-6 1.16:1 1.3:0", back=".84:0 .88:1 .98:1 1.02:0", **fur(".12:0 ^.2:.13 .3:0 ^.45:.2 .56:.03 ^.7:.28 .84:.08 ^.93:.38 1.08:.14 1.3:0"), **zap(f".14:0 .2:.4 .28:{OFF} .4:{OFF} .45:.5 .54:{OFF} .65:{OFF} .7:.6 .8:.1 .93:.6 1.1:.1 1.3:0"), head=".12:6 .19:-4 .28:6 .44:-4 .53:6 .69:-4 .82:12 .94:-16 1.16:-12 1.36:0", ears=".19:14 .3:-6 .44:14 .55:-6 .69:14 .82:-14 .94:22 1.2:0", lid=".17:.3 .26:0 .42:.3 .51:0 .67:.3 .8:0 .9:.8 1.14:.8 1.22:0", tail=".19:-7 .3:4 .44:-7 .55:4 .69:-9 .82:9 .94:-14 1.1:4 1.26:0")
    # Colpito: come un cuscino: si schiaccia tutto dentro, e rimbalza fuori due volte.
    do("colpito", 0.9, x="^.06:-20 .2:-12 .5:-3 .7:0", y=".06:-6 .18:5 .3:-3 .44:0", rear=".06:15 .2:-6 .34:3 .5:0", squash=".06:.1 .17:-.07 .28:.05 .4:0", **fur(".04:-.12 .08:-.26 .18:.24 .29:-.1 .4:.08 .52:-.03 .64:0"), **zap(f".03:.6 .07:{OFF} .16:{OFF} .19:.4 .25:{OFF} .4:{OFF} .44:.1 .54:0"), head=".05:-15 .18:14 .32:-5 .5:0", arm1=".06:-50 .2:20 .4:0", armf1=".06:-30 .2:20 .4:0", hn_x=".03:0 .1:-16 .5:-16 .62:0", hn_y=".03:0 .06:8 .1:0 .5:0 .56:7 .62:0", hf_x=".04:0 .12:-12 .54:-12 .66:0", hf_y=".04:0 .08:9 .12:0 .54:0 .6:7 .66:0", lid=".04:1 .26:1 .32:0 .4:.7 .48:0", ears=".06:-30 .2:22 .36:-8 .5:0", tail=".06:-16 .2:12 .34:-5 .48:0")
    # Schiva: si fa magro come un dito, pelo tutto incollato, e il colpo gli passa accanto.
    do("schiva", x=".05:3 .13:-24 .3:-22 .45:0", y=".04:-7 .1:14 .15:0 .32:-3 .38:7 .45:0", squash=".05:.06 .13:-.12 .3:-.1 .42:.04 .52:0", **fur(".05:.06 .13:-.24 .3:-.22 .4:.12 .52:0"), **zap(f".05:.2 .11:{OFF} .33:{OFF} .39:.4 .5:0"), back=".06:0 .08:1 .13:1 .16:0 .33:0 .35:1 .42:1 .45:0", hn_x=".13:0 .16:-22 .33:-22 .36:0", hf_x=".13:0 .16:-22 .33:-22 .36:0", rear=".13:4 .3:3 .44:0", head=".13:-5 .3:-4 .44:0", arm1=".13:16 .3:14 .44:0", armf1=".13:-14 .3:-12 .44:0", tail=".13:16 .3:14 .42:-8 .53:0", ears=".12:-30 .3:-26 .42:10 .53:0", lid=".1:0 .16:-.1 .3:-.1 .4:0")
    # Balza: come un soffione: su in un attimo, giu' adagio, il pelo largo.
    do("balza", y="0:-14 .06:8 .15:40 .24:44 .34:22 .42:-11 .52:3 .62:0", squash="0:.07 .08:-.08 .24:0 .4:-.03 .44:.1 .54:-.02 .64:0", back="0:0 .03:0 .06:1 .39:1 .42:0", **fur("0:-.08 .1:-.12 .22:.24 .34:.2 .43:-.1 .53:.04 .64:0"), **zap(".1:0 .22:.3 .43:-.3 .56:0"), roll="0:0 .2:5 .34:-5 .43:0", hn_y=".06:0 .16:-4 .36:0", hf_y=".06:0 .16:4 .36:0", arm1="0:10 .1:20 .22:-70 .34:-60 .44:10 .56:0", armf1="0:10 .1:14 .22:-64 .34:-56 .44:4 .56:0", head="0:9 .12:-9 .3:2 .44:9 .56:0", tail="0:-6 .1:12 .24:-12 .36:-8 .44:8 .56:0", ears="0:-8 .12:-18 .26:14 .44:-10 .58:0", lid=".4:0 .44:.7 .52:0")
    # Cade: l'ultima scarica gli scappa da sola; si siede sulla coda, la coda non tiene, e va giu' all'indietro coi piedi in aria.
    do("cade", x=".07:-10 .3:-12 .6:-26 1.0:-26", roll=".08:-12 .2:6 .32:-8 .56:-72 .64:-62 .72:-70 1.0:-70", y=".08:3 .2:-6 .34:-4 .5:-14 .6:-30 .7:-26 1.0:-28", tumble=".32:0 .5:1 1.0:1", back=".3:0 .44:1 1.0:1", **fur(".05:-.1 .12:.36 .2:-.05 .32:.06 .5:-.05 .58:-.2 .66:-.08 .74:-.18 1.0:-.16"), **zap(f".04:0 .1:.8 .17:{OFF} .24:{OFF} .28:.2 .33:{OFF} .58:{OFF} .62:0 .66:{OFF} 1.0:{OFF}"), head=".07:-14 .2:12 .36:-10 .56:14 .66:-8 .76:3 1.0:0", arm1=".08:-40 .22:-90 .32:-40 .56:-120 .68:-70 1.0:-76", armf1=".08:-40 .22:12 .32:-10 .56:-60 .68:-26 1.0:-32", hn_y=".4:0 .56:10 .66:0 .74:4 1.0:2", hf_y=".4:0 .56:14 .66:2 .74:8 1.0:6", hn_g=".4:0 .56:-24 .68:-4 1.0:-8", hf_g=".4:0 .56:-18 .68:-2 1.0:-6", tail=".1:-14 .22:8 .36:-6 .58:-16 .7:-10 1.0:-12", ears=".08:-26 .22:16 .5:-10 .6:24 .74:14 1.0:16", lid=".06:1 .14:0 .4:.3 .56:1 1.0:1")
    # Si rialza: dondola sulla schiena, una volta, due, e la terza rotola in piedi. Il pelo torna su con uno schiocco.
    made["si_rialza"] = rise(r, made["cade"], 1.5, (0.72, 1.02), roll=".2:0 .34:-12 .5:16 .66:-20 .8:0 1.06:10 1.2:-4 1.34:0", y=".9:0 1.02:9 1.12:-9 1.24:2 1.36:0", **fur(".9:0 1.02:-.05 1.1:-.12 ^1.18:.32 1.28:-.05 1.4:0"), **zap(f".5:0 .54:.8 .58:0 1.0:-.9 1.12:-.9 ^1.18:.5 1.3:0"), head=".34:-8 .5:8 .66:-10 .9:12 1.08:-12 1.24:4 1.38:0", arm1=".34:20 .5:-20 .66:30 .9:0", armf1=".34:-20 .5:20 .66:-30 .9:0", lid=".3:0 .4:-.6 .7:-.8 1.0:0 1.16:1 1.24:0", ears=".5:-20 .9:0 1.18:20 1.34:0", tail=".5:8 .7:-10 .95:14 1.12:-6 1.3:0")
    # Stanco: scarico: il pelo gli pende addosso, un lampo ogni tanto che non prende. Impaurito: si fa piccolo e il pelo lo copre. Pronto: si sfrega, scoppietta.
    do("stanco", 3.4, loop=True, y=wave(1.6, 0.0, 1, -8.0), squash=wave(0.02, 0.5, 1, 0.05), rear=-4.0, **fur(wave(0.012, 0.0, 1, -0.2)), **zap(f"0:{OFF} 1.9:{OFF} 1.94:-.2 1.99:{OFF} 2.06:-.5 2.12:{OFF} 3.4:{OFF}"), head=wave(3.0, 0.15, 1, 15.0), arm1=wave(3.0, 0.1, 1, 6.0), armf1=wave(-3.0, 0.1, 1, 4.0), ears=wave(3.0, 0.2, 1, -22.0), lid="0:.55 1.9:.7 1.96:.1 2.3:.2 2.9:.55", tail=wave(2.0, 0.1, 1, -8.0))
    do("teme", 0.8, loop=True, y=lambda p: -10.0 + 0.9 * np.sin(TAU * 11 * p), x=-5.0, squash=0.07, rear=2.0, **fur(lambda p: 0.2 + 0.03 * np.sin(TAU * 11 * p + 1.0)), **zap(f"0:0 .3:0 .33:{OFF} .38:{OFF} .4:.3 .46:0"), head=lambda p: 15.0 + 1.2 * np.sin(TAU * 11 * p + 2.0), arm1=-66.0, arm2=-26.0, armf1=-42.0, ears=-30.0, tail=12.0, lid="0:0 .5:0 .55:.9 .61:0")
    do("pronto", 0.8, loop=True, y=wave(2.5, 0.0, 4, -5.0), rear=wave(1.0, 0.0, 2, -4.0), **fur(lambda p: 0.14 + 0.035 * np.sin(TAU * 9 * p)), **zap(lambda p: 0.2 + 0.18 * np.sin(TAU * 7 * p)), arm1=wave(15.0, 0.0, 4, -40.0), armf1=wave(-15.0, 0.0, 4, -20.0), arm2=wave(8.0, 0.0, 4, -14.0), head=wave(1.5, 0.1, 2, 8.0), ears=wave(5.0, 0.0, 2, 12.0), tail=wave(5.0, 0.0, 2, 6.0), lid=0.25)
    # Contento: un saltello e il pelo che fa pof. Vinto: tre pof, ognuno piu' grosso, come i fuochi.
    do("esulta", y=".08:-9 .18:22 .28:-8 .37:3 .48:0", back=".1:0 .12:1 .25:1 .28:0", squash=".08:.06 .17:-.06 .29:.08 .4:0", **fur(".08:-.08 ^.19:.32 .3:.02 .4:.1 .54:0"), **zap(".08:0 ^.19:.6 .32:0"), arm1=".08:16 .18:-140 .32:-120 .48:0", armf1=".08:14 .18:-76 .32:-66 .48:0", head=".08:9 .19:-13 .32:-7 .48:0", ears=".08:-10 .19:24 .32:-6 .5:0", tail=".08:7 .19:-13 .32:5 .46:0", lid=".14:0 .18:1 .4:1 .47:0")
    do("trionfa", y=".08:-8 .17:14 .26:-8 .35:22 .46:-9 .56:36 .7:-14 .8:3 .9:0", back=".09:0 .11:1 .23:1 .25:0 .27:0 .29:1 .43:1 .45:0 .47:0 .49:1 .66:1 .69:0", squash=".08:.05 .17:-.05 .26:.07 .35:-.06 .46:.08 .56:-.07 .71:.13 .82:0", **fur("^.17:.18 .26:-.06 ^.36:.3 .46:-.06 ^.57:.5 .7:.05 .78:-.2 .86:-.12 1.04:0"), **zap(f"^.17:.4 .24:{OFF} .3:{OFF} ^.36:.6 .43:{OFF} .5:{OFF} ^.57:.9 .68:.1 .74:{OFF} .9:{OFF} .94:.2 1.04:0"), arm1=".08:10 .17:-120 .26:-40 .35:-140 .46:-40 .56:-150 .72:-70 .96:0", armf1=".08:10 .17:-60 .26:-8 .35:-74 .46:-8 .56:-88 .72:-34 .96:0", head=".08:7 .17:-10 .26:7 .35:-12 .46:7 .57:-17 .72:12 .84:-5 1.0:0", ears=".17:20 .26:-10 .35:22 .46:-10 .57:28 .72:-14 .86:6 1.0:0", tail=".17:-10 .26:8 .35:-12 .46:9 .57:-16 .72:10 .86:0", lid=".12:0 .17:.9 .64:.9 .74:0 .82:1 .88:0")
    # Sussulta: diventa il doppio.
    do("sussulta", y="^.05:15 .13:-7 .22:0", x="^.05:-6 .34:-5 .52:0", back=".01:0 .03:1 .09:1 .12:0", squash="^.05:-.07 .14:.06 .24:0", **fur("^.055:.5 .3:.38 .54:0", ".08~.36:0:.03:.025"), **zap(f"^.055:.7 .12:{OFF} .16:.3 .22:{OFF} .3:0"), head="^.05:-11 .16:5 .4:0", arm1="^.05:-60 .34:-50 .5:0", armf1="^.05:-40 .34:-34 .5:0", ears="^.05:32 .36:26 .54:0", tail="^.05:-14 .3:-8 .5:0", lid=".05:0 .1:-.1 .3:0 .34:1 .4:0")
    made["galoppa"]["stride"] = 920.0
    made = off_ground(made, bones, picture, room=-5.5, extra=rim, legs=r.legs)
    # Rotolando su, il pelo morbido resta indietro e arriva piu' in basso: un poco d'aria.
    t = made["si_rialza"]["tracks"]
    t["body.y"] = t["body.y"] + curve(made["si_rialza"]["seconds"], ".5:0 .67:5 .84:0")
    return made
