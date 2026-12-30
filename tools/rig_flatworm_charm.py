"""La planaria di mezzo: un serpente ipnotico che litiga con se stesso. La testa guarda di qua, l'occhio sul fianco guarda di la'; e'
sempre l'occhio che decide per primo dove andare, e il corpo gli va dietro. Il collo si carica a S e frusta, l'occhio si spalanca e
lancia un'onda sola mentre la testa si tappa la faccia. Quando sviene si addormenta prima la testa; l'occhio resta li' ancora un po'."""

import numpy as np

import rig_flatworm as fw
import rig_squid
from rig_four import TAU, WHEN, curve, follow, layers
from rig_float import EVEN
from rig_flatworm_gum import horns
from rig_moves import wave
from rig_squid import size

times = rig_squid.times
LIDS = {"near": (14.6, 13.6, 16.6, 13.8), "far": (6.2, 11.0, 13.6, 5.8), "big": (20.6, 20.4, 24.8, 19.2)}


def curl(how, lag=0.035):
    return follow({"tail1": 0.24, "tail2": 0.28, "tail3": 0.28, "tail4": 0.2}, how, lag)


def neck(n1=0.0, n2=0.0, n3=0.0, n4=0.0, head=0.0, long=0.0):
    """Il collo osso per osso, dalla base (+ = si piega in avanti e in giu'); long = quanto si allunga."""
    return {"n1": n1, "n2": n2, "n3": n3, "n4": n4, "head": head, **{f"n{k}_lungo": long for k in range(1, 5)}, **{f"n{k}_largo": times(long, 0.15) for k in range(1, 5)}}


def sway(much, turns, late=0.13, at=0.0, mid=(0, 0, 0, 0, 0), nod=-1.7):
    """L'onda che sale per il collo, dalla base alla testa; la testa resta quasi dritta."""
    a = {f"n{k + 1}": wave(much * (0.7, 1.0, 1.1, 0.9)[k], at + late * k, turns, mid[k]) for k in range(4)}
    a["head"] = wave(nod * much, at + late * 1.6, turns, mid[4])
    return a


def look(x=0.0, y=0.0):
    """Dove guarda la testa."""
    return {"iris_near_x": times(x, 0.5), "iris_near_y": times(y, 0.5), "pupil_near_x": x, "pupil_near_y": y, "iris_far_x": times(x, 0.15), "pupil_far_x": times(x, 0.35), "iris_far_y": times(y, 0.4), "pupil_far_y": times(y, 0.8)}


def peer(x=0.0, y=0.0, wide=0.0, shut_=0.0, dot=0.0):
    """L'occhio grande: dove guarda (da fermo guarda indietro: -4..12), quanto si gonfia, quanto e' chiuso, quanto si stringe la pupilla (dot)."""
    return {"iris_big_x": times(x, 0.22), "iris_big_y": times(y, 0.25), "pupil_big_x": x, "pupil_big_y": y, **size("bulge", wide, EVEN), "lid_big": shut_, **size("pupil_big", dot, EVEN)}


def droop(near, far=None, lag=0.03):
    """I lobi piegati alla radice, giu' davanti alla faccia come due mani sugli occhi."""
    far = near if far is None else far
    return layers(follow({f"ln{k + 1}": s for k, s in enumerate((0.6, 0.64, 0.12, -0.08, -0.2))}, near, lag), follow({f"lf{k + 1}": s for k, s in enumerate((0.46, 0.42, 0.32, 0.08, -0.2))}, far, lag))


def shut(how):
    return {"lid_near": how, "lid_far": how}


def clips(r, points, weights):
    made = {}
    write = fw.do_with(r, made, {**WHEN, "colpito": (1.0, None)})

    def do(title, s=None, loop=False, stretch=0.0, oh=0.0, **how):
        """stretch = il corpo sotto il collo, lungo o schiacciato; oh = la bocca tonda."""
        clip = write(title, s, loop, **how)
        t, s = clip["tracks"], clip["seconds"]
        a, mouth = curve(s, stretch, loop), curve(s, oh, loop)
        for bone, much in (("body", 1.0), ("hips", 0.7)):
            t[f"{bone}.lungo"] = t.get(f"{bone}.lungo", 0.0) + much * a
            t[f"{bone}.largo"] = t.get(f"{bone}.largo", 0.0) + much * np.where(a > 0, -0.25 * a, -0.85 * a)
        t["mouth.via"] = np.where(mouth > 0.3, 1.0, 0.0)
        t["oh.via"] = 1.0 - t["mouth.via"]
        t["oh.lungo"], t["oh.largo"] = mouth - 1.0, 1.4 * (mouth - 1.0)
        return clip

    # Fermo: ondeggia piano. L'occhio si volta per primo verso un rumore e sporge; la testa fa finta di niente, guarda dall'altra parte, e solo dopo si gira a vedere.
    do("fermo", 5.0, loop=True, stretch=wave(0.016, 0.0, 2), **layers(sway(4.0, 2), neck(head="0:0 1.2:0 1.7:-12 2.6:-12 3.1:8 4.0:6 4.6:0 5.0:0", n3="0:0 1.2:0 1.7:-6 2.6:-6 3.1:6 4.0:5 4.6:0 5.0:0")), bulge_x="0:0 .5:0 .7:6 2.8:6 3.4:0 5.0:0",
       **horns([wave(7.0, 0.1, 2), "0:0 1.2:0 1.8:-14 2.7:-6 3.2:14 4.2:2 4.8:0 5.0:0"], [wave(7.0, 0.22, 2), "0:0 1.2:0 1.9:-12 2.7:-4 3.3:14 4.2:2 4.8:0 5.0:0"]), **curl([wave(9.0, 0.4, 2), "0:0 3.4:0 3.8:20 4.5:0 5.0:0"]),
       **look("0:0 1.1:0 1.2:-3.5 2.7:-3.5 2.8:3.5 4.1:3.5 4.2:0 5.0:0", "0:0 1.1:0 1.2:2 2.7:2 2.8:0 5.0:0"), **shut("0:0 .3:0 .38:1 .46:0 2.66:0 2.74:1 2.82:0 5.0:0"), **peer("0:0 .4:0 .48:11 2.9:11 3.0:4 3.6:4 3.7:0 5.0:0", "0:0 .4:0 .48:2 2.9:2 3.0:7 3.6:7 3.7:0 5.0:0", "0:0 .4:0 .55:.09 2.8:.07 3.3:0 5.0:0", "0:0 .62:0 .7:.0 3.9:0 4.0:1 4.14:1 4.28:0 5.0:0"))
    # Cammina: scivola sulla pianta; l'occhio si sporge a ogni passo e il resto lo raggiunge ondeggiando.
    clip = do("cammina", 1.2, loop=True, stretch=wave(0.02, 0.0, 2), y=wave(1.4, 0.3, 2, 1.0), x=wave(3.0, 0.15, 1), bulge_x=wave(6.0, 0.0, 1, 3.0), **sway(7.0, 1), hips_x=wave(5.0, 0.4, 1), **horns(wave(13.0, 0.3, 1, -4.0), wave(13.0, 0.4, 1, -4.0)), **curl(wave(16.0, 0.3, 1)), **look(2.0), **peer(9.0, wave(1.5, 0.0, 1), 0.04))
    fw.paws(r, clip, {"sole5": 0.1, "sole4": 0.26, "sole3": 0.42, "sole2": 0.58, "sole1": 0.74}, 0.62, 30.0, 5.0, 6.0)
    # Corre: basso, il collo spara avanti e ondeggia come una biscia, l'occhio avanti a tutti.
    clip = do("corre", 0.52, loop=True, stretch=wave(0.05, 0.0, 1, -0.08), x=wave(5.0, 0.2, 1, 4.0), y=wave(2.0, 0.3, 2, 2.0), roll=3.0, bulge_x=wave(6.0, 0.0, 1, 12.0), **sway(9.0, 1, mid=(28.0, 10.0, -6.0, -10.0, -8.0), nod=-1.1), hips_x=wave(12.0, 0.45, 1), **horns(wave(14.0, 0.3, 1, -36.0), wave(14.0, 0.4, 1, -44.0)), **curl(wave(24.0, 0.3, 1, -14.0)), **look(3.5), **shut(0.12), **peer(12.0, 0.0, wave(0.05, 0.0, 1, 0.08)))
    fw.paws(r, clip, {"sole5": 0.08, "sole4": 0.22, "sole3": 0.36, "sole2": 0.5, "sole1": 0.64}, 0.46, 50.0, 10.0, 12.0)
    # Galoppa: non salta: nuota a un dito da terra, sull'onda della sua pianta, il collo a S che resta fermo in alto mentre sotto tutto corre.
    clip = do("galoppa", 0.6, loop=True, stretch=wave(0.05, 0.1, 1, -0.02), x=wave(4.0, 0.0, 1, 2.0), y=wave(5.0, 0.0, 1, 14.0), roll=wave(3.5, 0.22, 1, -2.0), bulge_x=wave(4.0, 0.3, 1, 10.0), bulge_y=wave(5.0, 0.4, 1, 2.0), **sway(9.0, 1, mid=(34.0, 8.0, -14.0, -18.0, -6.0)), hips_y=wave(9.0, 0.55, 1, 4.0), hips_x=-10.0, **horns(wave(16.0, 0.3, 1, -58.0), wave(16.0, 0.4, 1, -66.0)), **curl(wave(24.0, 0.35, 1, -16.0)), **look(3.5, wave(1.0, 0.0, 1)), **shut(0.2), **peer(12.0, 0.0, 0.14))
    for name, waves in fw.ripple(r, 15.0, 3, 1.0, lift=9.0).items():
        for way, how in waves.items():
            clip["tracks"][f"{name}.{way}"] = curve(0.6, how, True)
    clip["stride"] = 3 * 176.0
    # Colpisce: l'occhio trova il bersaglio; il collo si carica a S, tutto indietro... e frusta: la testa arriva dritta in fondo, i lobi scavalcano.
    do("morde", carry=0.0, x=".1:3 .34:-16 .4:-18 .47:16 .58:14 .74:-3 .9:0", roll=".34:-5 .4:-6 .47:5 .58:4 .76:-2 .95:0", stretch=".2:.02 .34:-.13 .4:-.15 .47:.08 .6:.02 .76:-.03 .95:0", bulge_x=".04:0 .12:10 .34:8 .47:16 .6:8 .8:-3 1.0:0", hips_x=".34:6 .47:-10 .6:-6 .8:2 1.0:0",
       **neck(".1:-6 .3:-42 .39:-46 .455:52 .56:50 .68:-14 .84:5 1.0:0", ".1:-4 .3:-34 .4:-38 .465:36 .56:30 .7:-10 .86:4 1.02:0", ".12:2 .32:36 .41:40 .475:-6 .58:-4 .72:10 .88:-4 1.04:0", ".12:2 .32:42 .42:48 .48:-28 .6:-18 .74:10 .9:-4 1.05:0", ".12:0 .32:8 .42:10 .485:-34 .56:-24 .66:-18 .78:8 .92:-3 1.06:0", ".32:-.1 .4:-.12 .465:.42 .56:.32 .7:-.06 .85:0"),
       **horns(".12:-8 .32:-30 .42:-38 .47:-60 .52:86 .6:66 .72:-20 .86:12 1.05:0", ".12:-8 .32:-30 .42:-38 .47:-60 .53:62 .6:50 .72:-20 .86:12 1.05:0", 0.01), **curl(".34:26 .4:32 .48:-46 .62:-30 .78:22 .92:-8 1.08:0"), **look(".12:0 .2:3.5 .7:3.5 .8:0"), **shut(".3:0 .38:.4 .45:.3 .48:1 .58:1 .68:0"), **peer(".02:0 .07:12 .7:12 .84:0", ".04:0 .1:1 .7:1 .8:0", ".04:0 .14:.14 .34:.04 .47:.24 .62:.12 .85:0", ".1:0 .3:.28 .42:.28 .47:0 .9:0 .96:1 1.04:1 1.1:0"))
    # Piomba: salta l'OCCHIO: scatta lui e si porta dietro il corpo come un pesce all'amo, col collo che resta indietro e poi si abbatte davanti come una mazza.
    do("piomba", carry=".25:0 .32:1 .64:1 .69:0", y=".14:-4 .28:-4 .42:56 .52:66 .6:50 .68:2 1.0:0", x=".14:-8 .28:-12 .42:6 .6:22 .68:20 .95:16 1.25:0", roll=".28:4 .38:-16 .5:-12 .62:8 .69:6 .9:2 1.1:0", stretch=".12:.03 .27:-.26 .34:.22 .46:.08 .6:.04 .69:-.3 .8:-.16 .95:-.2 1.12:.06 1.25:0", bulge_x=".04:0 .1:10 .22:2 .3:24 .44:24 .6:14 .7:4 .9:8 1.2:0", bulge_y=".1:4 .24:-12 .3:20 .44:24 .58:4 .69:-12 .8:4 .9:0", hips_x=".3:0 .4:-16 .55:-10 .7:4 1.0:0", hips_y=".3:0 .4:-14 .56:4 .7:0",
       **neck(".14:-4 .27:-20 .34:-26 .46:-36 .58:-34 .685:62 .8:52 .95:54 1.1:10 1.25:0", ".27:-10 .36:-20 .48:-24 .6:-26 .69:38 .8:34 .95:36 1.1:6 1.25:0", ".27:10 .38:-16 .5:-6 .61:-22 .7:16 .8:10 .95:12 1.1:0 1.25:0", ".27:14 .4:-8 .5:16 .62:-14 .705:-24 .8:-30 .95:-28 1.12:-6 1.25:0", ".27:10 .4:6 .5:24 .62:0 .71:-58 .8:-46 .95:-52 1.08:-30 1.15:8 1.3:0", ".34:0 .46:.14 .6:.2 .69:.26 .8:.08 .95:.08 1.15:0"),
       **horns(".27:-20 .36:-40 .5:-26 .62:-60 .7:20 .75:86 .86:60 .96:74 1.12:-20 1.28:0", ".27:-20 .36:-40 .5:-26 .62:-60 .7:20 .76:64 .86:40 .96:52 1.12:-20 1.28:0", 0.012), **curl(".27:30 .36:-40 .5:-44 .62:-16 .7:46 .82:10 .95:20 1.15:0"), **look(".05:0 .12:-3 .24:-3 .3:3.5 .62:3.5 .75:0"), **shut(".6:0 .67:1 .98:1 1.04:.4 1.1:.4 1.2:0"), **peer(".02:0 .06:12 .7:12 .78:6 .98:6 1.1:0", ".02:0 .06:6 .26:6 .3:7 .5:-4 .7:-6 .78:3 .98:3 1.1:0", ".04:.1 .24:-.08 .31:.26 .5:.2 .69:-.06 .8:.16 1.1:0", ".68:0 .71:.5 .76:0 1.18:0 1.24:1 1.3:0"), oh=".28:0 .32:1.2 .56:1 .64:0")
    # Soffia: la testa ha capito e si tappa gli occhi coi lobi, tutta indietro; l'occhio si sporge davanti, si stringe, si accende... e si spalanca: un'onda sola.
    clip = do("soffia", carry=0.0, x=".12:-5 .32:-14 .38:-16 .43:14 .55:8 .72:0 .95:0", roll=".14:0 .32:-5 .38:-6 .43:4 .56:2 .8:0", stretch=".14:-.03 .32:-.12 .38:-.14 .43:.1 .56:.0 .8:0", bulge_x=".05:0 .14:14 .3:10 .37:6 .43:32 .55:27 .7:18 .9:0", bulge_y=".14:0 .3:-3 .43:10 .6:6 .85:0", hips_x=".32:6 .43:-8 .6:0",
       **neck(".1:-6 .24:-34 .38:-38 .43:-40 .55:-36 .72:-22 .95:0", ".1:-4 .24:-24 .38:-26 .44:-22 .55:-20 .72:-14 .95:0", ".12:2 .26:22 .4:26 .47:4 .56:10 .72:10 .95:0", ".12:4 .26:26 .4:30 .47:8 .58:16 .74:10 .98:0", ".12:0 .24:20 .4:24 .48:6 .58:14 .76:8 1.0:0"),
       **layers(droop(".08:0 .22:190 .7:186 .9:-10 1.05:0", ".08:0 .22:170 .7:166 .9:-10 1.05:0", 0.012), horns(".43:0 .48:-24 .58:4 .7:0")), **curl(".3:30 .38:40 .44:-40 .58:-16 .8:10 1.0:0"), **shut(".1:0 .18:1 .74:1 .84:0"), **peer(".03:0 .07:10 .75:10 .9:0", ".05:0 .1:1 .75:1 .9:0", ".07:0 .15:.12 .3:.0 .37:-.08 .42:.55 .55:.45 .7:.24 .95:0", ".12:0 .3:.42 .385:.5 .41:0 .94:0 1.0:1 1.07:1 1.13:0", ".3:0 .37:-.4 .42:.3 .6:.2 .85:0"))
    # Posa: l'occhio si china a guardare un punto per terra e lo cova, a palpebra bassa; la testa, in alto, guarda per aria come se non c'entrasse.
    do("posa", carry=0.0, x=".12:-3 .32:8 .5:10 .66:8 .85:0", stretch=".12:.05 .32:-.2 .42:-.24 .5:-.18 .6:-.24 .74:.06 .92:0", roll=".12:-3 .32:8 .6:9 .76:-3 .95:0", bulge_x=".04:0 .1:8 .32:26 .6:28 .76:4 .95:0", bulge_y=".1:6 .32:-6 .42:-10 .5:-4 .6:-10 .76:8 .95:0",
       **neck(".12:4 .32:-24 .6:-28 .8:4 1.0:0", ".12:4 .32:-16 .6:-20 .8:2 1.0:0", ".32:2 .5:-6 .6:6 .8:0", ".32:-6 .5:-14 .62:0 .8:0", ".12:6 .32:-14 .42:-8 .5:-22 .6:-8 .72:18 .85:-4 1.0:0"),
       **horns(".12:10 .34:-24 .46:-10 .56:-26 .7:20 .86:-8 1.05:0", ".12:10 .34:-34 .46:-20 .56:-36 .7:20 .86:-8 1.05:0"), **curl(".12:-20 .34:50 .46:34 .56:54 .74:-20 .95:0"), **look(".14:0 .22:-3 .44:-3 .48:3 .64:3 .68:0", ".14:0 .22:4 .62:4 .7:-3 .82:0"), **peer(".02:0 .06:10 .7:10 .82:0", ".04:0 .08:-7 .68:-7 .8:0", ".06:.1 .32:.16 .44:.24 .5:.12 .6:.24 .8:0", ".2:0 .34:.45 .62:.45 .7:0 .88:0 .94:1 1.02:0"), oh=".3:0 .36:.8 .44:.4 .5:.9 .6:.4 .66:0")
    # Chiama: una volta tanto d'accordo: testa e occhio si alzano insieme, dondolando, con lo stesso sguardo in su.
    do("chiama", carry=0.0, stretch=".12:-.14 .28:.3 .45:.24 .62:.32 .84:.26 1.0:-.08 1.15:0", x=".12:4 .3:-4 .5:5 .7:-4 .86:0 1.1:0", y=".12:-2 .3:0", bulge_y=".12:-8 .3:24 .45:16 .62:28 .84:18 1.0:-6 1.15:0", bulge_x=".3:8 .5:12 .7:6 .86:8 1.1:0",
       **neck(".12:26 .3:-14 .5:10 .7:-14 .86:-4 1.0:8 1.15:0", ".12:14 .32:-10 .52:12 .72:-12 .88:-4 1.04:4 1.18:0", ".12:-6 .34:-4 .54:10 .74:-8 .9:0 1.1:0", ".12:-12 .34:-14 .56:4 .76:-14 .9:-6 1.1:0", ".12:-4 .3:-26 .5:-32 .7:-24 .86:-20 1.02:10 1.18:0", ".12:-.1 .3:.26 .84:.22 1.0:-.04 1.15:0"),
       **horns(".12:-20 .3:44 .45:20 .62:46 .8:24 1.0:-20 1.16:0", ".12:-20 .3:-16 .45:-34 .62:-12 .8:-30 1.0:-20 1.16:0"), **curl(".12:-24 .3:44 .5:24 .7:48 .88:20 1.05:-8 1.2:0"), **look(".2:0 .26:2 .88:2 1.0:0", ".2:0 .26:4 .88:4 1.0:0"), **peer(".1:0 .16:8 .9:8 1.04:0", ".1:0 .16:8 .9:8 1.04:0", ".12:-.06 .3:.3 .45:.2 .62:.34 .84:.2 1.04:0", ".12:.3 .2:0"), oh=".24:0 .3:1.1 .42:.6 .54:1.2 .68:.6 .8:1 .88:0")
    # Incita: botta e risposta: un cenno la testa, un cenno l'occhio, un cenno la testa... e poi avanti tutti e due.
    do("incita", carry=0.0, x=".16:0 .55:2 .8:-10 .95:16 1.12:12 1.36:0", roll=".8:-3 .95:4 1.2:0", stretch=".8:0 .86:-.12 .95:.08 1.1:0", bulge_y=".22:0 .3:-10 .4:18 .5:0 .72:0 .84:-6 .95:10 1.2:0", bulge_x=".22:0 .4:12 .52:4 .8:-4 .94:28 1.14:20 1.36:0",
       **neck(".08:-8 .2:26 .32:0 .5:-10 .62:26 .74:0 .84:-24 .96:34 1.14:26 1.4:0", ".08:-4 .2:14 .32:0 .5:-6 .62:14 .74:0 .84:-16 .97:16 1.14:12 1.4:0", ".84:10 .97:-6 1.4:0", ".08:-4 .21:8 .33:0 .5:-4 .63:8 .75:0 .84:14 .98:-16 1.14:-12 1.4:0", ".08:-10 .22:20 .34:-4 .5:-12 .64:20 .76:-2 .84:6 .98:-18 1.14:-14 1.4:0", ".84:-.06 .96:.2 1.14:.12 1.36:0"),
       **horns(".1:-20 .24:34 .36:0 .52:-20 .66:34 .78:0 .86:-40 1.0:44 1.14:22 1.26:32 1.44:0", None, 0.018), **curl(".3:20 .42:-14 .8:30 .98:-34 1.2:-10 1.4:0"), **look(".26:0 .32:-3.5 .46:-3.5 .54:0 .84:0 .9:3.5 1.2:3.5 1.34:0", ".26:0 .32:-2 .46:-2 .54:0"), **peer(".02:0 .06:9 .2:9 .26:0 .44:0 .5:9 1.24:9 1.36:0", ".02:0 .06:7 .2:7 .26:0 .44:0 .5:7 .68:7 .76:0", ".28:0 .4:.24 .52:0 .84:0 .95:.28 1.16:.16 1.4:0", ".26:0 .31:.8 .38:0 1.3:0 1.36:1 1.44:0"), oh=".84:0 .92:1.2 1.08:1 1.16:0")
    # Colpito: la testa schizza da una parte e l'occhio dall'altra; un'onda corre su e giu' per il collo, le pupille girano in tondo.
    spin = lambda p: np.where((p > 0.06) & (p < 0.6), 1.0, 0.0) * (1 - p)
    do("colpito", carry=0.0, x=".05:-12 .16:-4 .28:-14 .42:-4 .56:-2 .75:0", roll=".05:-7 .16:4 .28:-4 .42:2 .6:0", stretch=".05:-.14 .15:.08 .26:-.08 .4:.04 .6:0", bulge_x=".05:18 .15:-16 .26:14 .37:-10 .48:7 .6:-3 .75:0", bulge_y=".05:-8 .15:10 .26:-6 .37:6 .5:0",
       **neck(".05:-40 .16:16 .28:-22 .4:10 .54:-6 .7:0", ".06:-22 .17:16 .29:-16 .42:8 .56:-6 .72:0", ".07:14 .19:10 .31:-14 .44:8 .58:0 .72:0", ".08:28 .2:-16 .32:16 .45:-8 .6:4 .74:0", ".06:-26 .15:8 .27:-12 .39:10 .5:-12 .64:5 .8:0", ".05:.12 .16:-.1 .28:.08 .4:0"),
       **horns(".06:44 .16:-40 .28:36 .4:-24 .54:14 .7:-6 .85:0", ".06:44 .16:-40 .28:46 .4:-34 .54:18 .7:-6 .85:0", 0.024), **curl(".06:-46 .17:40 .3:-26 .44:16 .6:0"), **look(lambda p: 3.4 * spin(p) * np.cos(TAU * 5 * p), lambda p: 3.4 * spin(p) * np.sin(TAU * 5 * p)), **shut(".01:0 .04:1 .09:1 .13:0 .7:0 .76:1 .84:0"), **peer(lambda p: 5 * spin(p) + 8 * spin(p) * np.cos(-TAU * 4 * p), lambda p: 7 * spin(p) * np.sin(-TAU * 4 * p), ".05:.24 .15:-.1 .26:.18 .38:-.05 .5:.06 .7:0", ".58:0 .62:.5 .72:.5 .8:0"), oh=".03:0 .06:1.2 .3:1 .42:0")
    # Schiva: il collo si butta tutto indietro, come sotto un bastone, e la testa finisce sopra la coda; l'occhio si abbassa e guarda passare.
    do("schiva", carry=0.0, x=".06:2 .13:-10 .35:-12 .46:2 .55:0", roll=".13:-4 .35:-4 .46:0", stretch=".05:.04 .13:-.3 .35:-.26 .45:.08 .55:0", bulge_y=".13:-6 .35:-6 .45:4 .55:0", bulge_x=".13:-6 .35:-4 .45:4 .55:0", **neck(".05:8 .13:-50 .35:-53 .46:8 .55:0", ".05:4 .14:-38 .35:-40 .47:6 .55:0", ".14:-14 .35:-16 .47:4 .55:0", ".14:14 .24:18 .35:14 .47:4 .55:0", ".05:-4 .14:40 .24:46 .35:40 .47:-6 .55:0", ".13:.1 .35:.1 .46:0"),
       **horns(".06:20 .14:-14 .24:34 .36:26 .47:10 .55:0", None, 0.01), **curl(".14:-40 .35:-44 .46:20 .55:0"), **look(".1:0 .15:3.5 .22:3.5 .3:-3 .38:-3 .45:0", ".1:0 .15:-3 .38:-3 .45:0"), **peer(".01:0 .04:11 .2:11 .3:-4 .36:-4 .44:0", ".06:0 .14:7 .36:7 .44:0", ".13:-.06 .35:-.04 .45:.08 .55:0", ".08:0 .14:.35 .34:.35 .4:0 .55:0"))
    # Torna: scivola indietro tirata dall'occhio, col collo e la testa che restano la' davanti e arrivano per ultimi, a frusta.
    do("balza", carry=0.0, x="0:26 .3:-8 .42:-4 .55:0 .7:0", y="0:3 .3:3 .42:0 .7:0", stretch="0:-.06 .3:-.1 .42:.05 .55:0 .7:0", bulge_x="0:-14 .1:-22 .28:-18 .42:8 .54:0 .7:0", bulge_y="0:4 .2:8 .42:-4 .54:0 .7:0", hips_x="0:-10 .2:-14 .42:6 .55:0 .7:0", **neck("0:34 .12:48 .24:44 .4:-20 .52:6 .62:0 .7:0", "0:20 .12:30 .26:30 .42:-24 .54:8 .64:0 .7:0", "0:-10 .28:6 .44:-20 .56:10 .66:0 .7:0", "0:-20 .28:-22 .44:16 .56:-6 .7:0", "0:-18 .28:-40 .38:-20 .46:34 .58:-10 .7:0", "0:.2 .12:.3 .28:.2 .42:-.08 .55:0 .7:0"),
       **horns("0:26 .2:40 .34:20 .46:-60 .56:26 .7:0", None, 0.014), **curl("0:-40 .2:-50 .4:30 .54:-10 .7:0"), **look("0:3 .3:3 .4:0 .7:0"), **shut("0:0 .38:0 .44:1 .5:1 .56:0 .7:0"), **peer("0:-4 .34:-4 .42:4 .56:4 .62:0 .7:0", 0.0, "0:.12 .3:.1 .43:-.05 .55:0 .7:0", 0.0), oh="0:.8 .3:.8 .36:0 .7:0", soles={f"sole{k}": {"x": f"0:{26 + 2 * k} .3:{-8} .42:-3 .55:0 .7:0"} for k in range(1, 6)})
    # Cade: la testa si addormenta per prima: ciondola, il collo cede e si stende davanti. L'occhio la guarda, si guarda attorno, resiste... e si chiude.
    lying = do("cade", carry=0.0, x=".2:-4 .36:-6 .6:-30 1.0:-34", stretch=".2:.0 .36:.03 .56:-.12 .66:-.05 .84:-.12 .96:-.42 1.0:-.42", bulge_x=".3:0 .5:-6 .64:8 .8:4 1.0:2", bulge_y=".3:4 .56:-4 .66:3 .84:-2 1.0:-9", hips_x=".5:0 1.0:-8",
       **neck(".1:4 .2:-4 .32:-10 .54:60 .62:52 .72:56 1.0:60", ".1:4 .22:-2 .34:-6 .55:26 .63:20 .73:22 1.0:24", ".12:4 .24:6 .36:2 .56:0 .64:-4 .74:-4 1.0:-4", ".12:4 .24:10 .36:0 .56:-8 .66:-16 1.0:-16", ".1:14 .2:2 .27:24 .36:8 .52:4 .6:-34 .68:-20 .78:-24 1.0:-24", ".4:0 .56:.16 .66:.08 1.0:.08"),
       **layers(horns(".1:14 .2:0 .28:26 .4:-20 .5:-30 .56:0", None), droop(".5:0 .64:150 .72:122 .82:134 1.0:134", ".5:0 .64:100 .72:76 .82:86 1.0:86")), **curl(".3:0 .56:24 .68:-30 .8:-20 .95:-34 1.0:-34"), **look(0.0, ".05:0 .2:-2 1.0:-2"), **shut(".02:0 .1:.6 .16:.3 .26:1 .32:1 .36:.7 .44:1 1.0:1"), **peer(".2:0 .24:9 .7:9 .74:-3 .84:-3 .88:6 1.0:6", ".2:0 .24:6 .44:6 .5:0 .56:-3 .7:-3 .74:4 .84:4 .9:-3 1.0:-3", ".22:0 .3:.12 .56:.16 .8:.08 1.0:-.04", ".6:0 .64:.5 .68:.1 .78:.3 .84:.7 .91:1 1.0:1"))
    made["si_rialza"] = fw.rising(r, made, lying, 1.5, 0.5, 1.0)
    # Si rialza: si apre l'occhio, da' una spinta alla testa che dorme, un'altra, e quella si tira su di scatto.
    extra = do("prova", 1.5, bulge_y=".3:0 .4:16 .48:0 .58:24 .7:4 .9:0", bulge_x=".3:0 .4:-8 .48:0 .58:-10 .7:0", stretch=".34:0 .46:.18 .9:.1 1.05:.06 1.2:0", **neck(".56:0 .64:-10 .8:-8 1.0:-14 1.14:8 1.3:0", ".8:0 1.0:-10 1.16:6 1.3:0", ".8:0 1.04:-8 1.2:4 1.32:0", ".8:0 1.04:10 1.2:-4 1.32:0", ".34:0 .42:8 .5:0 .6:12 .7:0 .98:-14 1.12:12 1.26:-4 1.4:0"), **horns(".7:0 .95:-40 1.1:30 1.26:-10 1.42:0", None), **curl(".3:0 .42:20 .54:0 .9:26 1.1:-14 1.3:0"),
               **shut("0:1 .6:1 .66:.5 .72:1 .9:1 .98:0 1.2:0 1.28:1 1.36:0 1.5:0"), **peer("0:0 .3:3 .8:3 1.0:0", "0:0 .2:0 .3:4 .7:4 .9:6 1.05:0", "0:0 .22:.1 .8:.1 1.0:0", "0:1 .1:1 .18:.5 .24:.8 .3:0 1.5:0"))
    made.pop("prova")
    t = made["si_rialza"]["tracks"]
    for name, values in extra["tracks"].items():
        t[name] = values if name.startswith(("lid", "oh", "mouth")) else t.get(name, 0.0) + values
    return moods(r, made, do, points, weights)


def moods(r, made, do, points, weights):
    # Stanca: il collo e' uno straccio, la testa ciondola quasi a terra; l'occhio la guarda di traverso e ogni tanto la scuote.
    do("stanco", 3.2, loop=True, stretch=wave(0.03, 0.0, 2, -0.14), x=-4.0, bulge_x="0:4 2.0:4 2.1:-6 2.2:8 2.35:4 3.2:4", bulge_y="0:-4 2.0:-4 2.1:8 2.25:-6 2.4:-4 3.2:-4", **neck(wave(3.0, 0.0, 1, 50.0), wave(3.0, 0.08, 1, 20.0), "0:0 2.1:2 2.2:-6 2.4:2 3.2:0", "0:-10 2.1:-6 2.22:-18 2.45:-6 3.2:-10", ["0:-20 2.1:-16 2.24:-28 2.5:-16 2.8:-22 3.2:-20", wave(3.0, 0.2, 1)]),
       **droop(wave(8.0, 0.2, 1, 120.0), wave(8.0, 0.28, 1, 86.0)), **curl(wave(6.0, 0.3, 1, -28.0)), **look(0.0, -3.0), **shut("0:.62 1.2:.62 1.5:1 2.1:1 2.2:.2 2.5:.4 2.8:.62 3.2:.62"), **peer("0:9 1.0:9 1.1:-3 1.7:-3 1.8:9 3.2:9", "0:-3 1.0:-3 1.1:0 1.7:0 1.8:-3 3.2:-3", -0.02, "0:.42 .6:.42 .68:1 .82:1 .9:.42 1.9:.42 2.0:.1 2.4:.1 2.7:.42 3.2:.42"))
    # Impaurita: la testa si nasconde dietro l'occhio, coi lobi sugli occhi; l'occhio, lasciato li' davanti, si stringe e trema guardando dappertutto.
    do("teme", 1.6, loop=True, x=lambda p: -8.0 + np.sin(TAU * 17 * p), stretch=wave(0.02, 0.0, 3, -0.16), bulge_x=lambda p: -4.0 + 0.8 * np.sin(TAU * 21 * p), **neck(-52.0, -36.0, -6.0, 34.0, lambda p: 50.0 + 1.4 * np.sin(TAU * 13 * p)), **droop(lambda p: 186.0 + 2.0 * np.sin(TAU * 17 * p), lambda p: 160.0 + 2.0 * np.sin(TAU * 17 * p), 0.0), **curl(wave(4.0, 0.0, 3, 40.0)), **shut(1.0), **peer("0:12 .4:12 .46:-3 .8:-3 .86:12 1.3:12 1.36:3 1.5:3 1.6:12", "0:0 .4:0 .46:5 .8:5 .86:-2 1.3:-2 1.36:-7 1.5:-7 1.6:0", wave(0.03, 0.0, 3, -0.04), "0:.3 .82:.3 .87:1 .93:.3 1.6:.3", -0.3))
    made["teme"]["slow"] = (0.95, [f"l{side}{k}" for side in "nf" for k in range(1, 6)])     # i lobi sono lunghi: si chiudono sugli occhi, non scattano
    # Pronta: il collo gia' a S, dondola piano come un cobra; stavolta guardano tutti e due avanti.
    do("pronto", 1.2, loop=True, stretch=wave(0.02, 0.1, 2, -0.08), x=wave(2.4, 0.3, 1, -4.0), roll=wave(1.2, 0.05, 2, 0.0), bulge_x=wave(3.0, 0.1, 1, 8.0), **sway(4.0, 1, 0.16, mid=(-22.0, -16.0, 18.0, 20.0, 2.0)), **horns(wave(9.0, 0.2, 2, -22.0), wave(9.0, 0.3, 2, -26.0), 0.0), **curl(wave(12.0, 0.3, 2, 20.0)), **look(3.5), **shut(0.16), **peer(12.0, 0.0, wave(0.03, 0.0, 2, 0.08), 0.18))
    # Contenta: saltano uno alla volta: prima l'occhio, poi la testa.
    do("esulta", carry=".08:0 .12:1 .42:1 .5:0", y=".09:-4 .22:18 .34:14 .46:0 .66:0", roll=".09:4 .2:-8 .34:6 .5:0", stretch=".09:-.24 .17:.22 .3:0 .46:-.18 .56:.06 .66:0", bulge_y=".06:-10 .16:26 .28:-6 .4:14 .5:-8 .6:2 .66:0", **neck(".08:20 .2:-10 .3:16 .42:-12 .54:4 .66:0", ".08:10 .2:-14 .3:14 .42:-12 .54:4 .66:0", ".08:-10 .22:-4 .32:6 .44:-4 .66:0", ".08:-14 .22:-16 .34:4 .44:-8 .66:0", ".08:-4 .24:-24 .36:4 .48:14 .58:-4 .66:0", ".08:-.12 .2:.2 .34:.04 .48:-.08 .66:0"), **horns(".09:36 .19:-40 .3:40 .42:0 .5:36 .6:-10 .66:0", ".09:36 .19:-40 .3:-40 .42:-10 .5:36 .6:-10 .66:0", 0.01), **curl(".09:30 .2:-44 .32:40 .48:-20 .66:0"), **look(0.0, 2.0), **shut(".14:0 .22:1 .44:1 .52:0"), **peer(".04:0 .1:6 .5:6 .6:0", ".04:0 .1:6 .5:4 .6:0", ".06:-.05 .16:.26 .3:.05 .4:.2 .52:0", ".28:0 .33:1 .4:0"), oh=".12:0 .18:1.3 .4:1.1 .47:0")
    # Trionfa: il collo disegna un otto nell'aria e l'occhio lo segue con lo sguardo; alla fine le due si guardano, soddisfatte.
    do("trionfa", carry=0.0, stretch=".1:-.12 .24:.14 .5:.06 .76:.12 .92:-.08 1.12:0", x=".24:-2 .5:4 .76:-2 1.0:0", roll=".1:3 .3:-4 .56:4 .8:-3 1.0:0", **neck(".1:24 .22:-34 .36:8 .5:40 .64:4 .78:-32 .92:6 1.12:0", ".1:12 .24:-30 .38:14 .52:18 .66:-4 .8:-26 .94:6 1.12:0", ".12:-6 .26:-22 .4:12 .54:2 .68:-14 .82:-12 .96:4 1.12:0", ".12:-10 .28:-4 .42:14 .56:-10 .7:-20 .84:4 .98:0 1.12:0", ".1:-4 .24:34 .4:-22 .52:-24 .66:0 .8:36 .92:16 1.02:12 1.12:0", ".1:-.06 .24:.2 .5:.24 .78:.2 .94:0"), bulge_y=".1:-6 .24:10 .5:4 .76:12 .92:0", **horns(".12:20 .26:-50 .4:30 .54:50 .7:-40 .84:-10 .96:20 1.12:0", None, 0.022), **curl(".12:20 .28:-30 .46:36 .66:-24 .84:30 1.0:0"), **shut(".2:0 .28:1 .76:1 .84:0"), **look(".84:0 .9:-3.5 1.02:-3.5 1.1:0", ".84:0 .9:-3 1.02:-3 1.1:0"), **peer(".1:0 .2:-3 .34:4 .48:12 .62:6 .76:-3 .9:4 1.02:4 1.1:0", ".1:0 .2:7 .9:7 1.04:7 1.1:0", ".1:0 .24:.16 .8:.16 1.0:0", ".92:0 .96:1 1.03:1 1.08:0"))
    # Trasale: il collo scatta dritto come un palo e l'occhio si serra; poi l'occhio sbircia, e il collo si sgonfia.
    do("sussulta", carry=0.0, x=".06:-9 .2:-4 .34:-9 .48:2 .6:0", roll=".06:-3 .3:0 .6:0", stretch=".06:.14 .24:.08 .36:-.1 .6:0", bulge_x=".06:-12 .28:-8 .4:4 .6:0", bulge_y=".06:-4 .3:-2 .6:0", **neck(".06:-16 .24:-10 .4:10 .6:0", ".07:-8 .24:-4 .4:8 .6:0", ".07:-4 .4:2 .6:0", ".07:4 .24:0 .6:0", ".06:-14 .16:4 .3:-2 .42:10 .6:0", ".06:.34 .24:.26 .38:-.1 .5:0 .6:0"), **horns(".07:36 .16:12 .28:20 .42:-14 .6:0", None, 0.008), **curl(".07:50 .22:36 .38:-16 .6:0"), **look(".04:0 .08:3.5 .3:3.5 .42:0"), **peer(".3:0 .34:11 .46:11 .54:0", 0.0, ".06:-.12 .28:-.06 .4:.1 .6:0", ".02:0 .06:1 .28:1 .36:.35 .46:.2 .54:0", -0.2), oh=".03:0 .07:1.1 .26:.8 .34:0")
    ball = made["soffia"]
    rig_squid.fly(ball, "wave", x=".4:-34 .5:34 .6:86 .75:128 .9:150 1.15:150", y=".4:-18 .5:-8 .9:0 1.15:0", big=".4:-.86 .46:-.4 .54:-.02 .64:.14 .9:.22 1.15:.22")
    fw.only(made, ["wave", "glow"], {"soffia": {"wave": [(0.405, 0.88)], "glow": [(0.2, 0.225), (0.27, 0.3), (0.335, 0.56)]}})
    for title, clip in made.items():
        t = clip["tracks"]
        if title != "soffia":
            t["wave.lungo"], t["wave.largo"] = -0.9, -1.2
        far = np.asarray(t["lid_far.lungo"], float)
        t["lid_far.lungo"] = np.where(far < 0.35, 0.0, far)  # l'occhio di la' e' di taglio: una palpebra appena calata sporgerebbe
    rig_squid.lids(made, LIDS)
    fw.eyes_follow(made, {"near": ("head", ["iris_near", "pupil_near"]), "far": ("head", ["iris_far", "pupil_far"]), "big": ("bulge", ["iris_big", "pupil_big", "glow"])}, LIDS)
    fw.turned_with(fw.evened(made), ("hips", "bulge"))
    fw.folded(r, made, "head", ("n2", "n3"), hide=9.0, never=("fermo", "cammina"))
    for clip in made.values():      # tutto dentro = spento: se il muso si stira non deve spuntarne un filo
        clip["tracks"]["chin.via"] = (clip["tracks"]["chin.y"] > 8.9) * 1.0
    fw.planted(r, made)
    fw.above(r, made, points, weights, lies={"piomba": 2.0, "stanco": 2.0, "cade": 2.0, "si_rialza": 2.0})
    fw.rest_on(r, made, points, weights)
    return fw.tidy(made)
