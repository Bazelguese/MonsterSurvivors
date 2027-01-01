"""Il calamaro volante piccolo: timidissimo e curioso, tutto molla. Il mantello e' un palloncino d'acqua: si riempie, trattiene il fiato, e
schizza via di punta, coi tentacoli in fascio dietro. Le pinne battono come orecchie quando pensa. Sta in punta di riccioli, e ogni cosa
coraggiosa che fa la fa a occhi chiusi, poi sbircia com'e' andata. Se lo spaventano stringe i tentacoli e diventa un siluro. Cadendo si
affloscia di lato come un sacco sgonfio, e per rialzarsi si rigonfia."""

import numpy as np

import rig_squid
from rig_four import TAU, book, curve, follow, gait, layers, rise
from rig_moves import wave
from rig_squid import size, times

BODY = ("body", "head", "tip1", "tip2")
AIRY = ("air", "bunch", "spread", "fist", "toes")


def fins(how, lag=0.02):
    """Le pinne come orecchie (+ = in su, tutte e due)."""
    return layers(follow({"ear_near": 0.8, "ear_near2": 0.45}, how, lag), follow({"ear_far": -0.7, "ear_far2": -0.4}, how, lag))


def tip(how, lag=0.03):
    """La punta del mantello (+ = verso il muso)."""
    return follow({"tip1": 0.42, "tip2": 0.44}, how, lag)


def look(x=0.0, y=0.0):
    """Dove guarda (pixel: avanti, in su)."""
    return {"pupil_near_x": x, "pupil_near_y": y, "pupil_far_x": times(x, 0.4), "pupil_far_y": y}


def scared_eyes(how):
    """Le pupille si spalancano: da trattino (0) a palla (1)."""
    return {"wide": how}


def oh(how):
    """La boccuccia: 1 = una O grande."""
    return {"mouth_lungo": times(how, 0.7), "mouth_largo": times(how, 1.5)}


def clips(r):
    made, write = book(r)

    def dress(clip, stretch=0.0, full=0.0, **ways):
        """stretch = lungo e sottile (meno = schiacciato); full = quanto e' pieno d'acqua, piu' in basso che in punta."""
        s, loop, t = clip["seconds"], clip["loop"], clip["tracks"]
        a, b = curve(s, stretch, loop), curve(s, full, loop)
        for bone, much, round_ in (("body", 0.6, 0.7), ("head", 1.0, 1.0), ("tip1", 1.0, 0.75), ("tip2", 1.0, 0.45)):
            t[f"{bone}.lungo"] = t.get(f"{bone}.lungo", 0.0) + much * a + 0.32 * round_ * b
            t[f"{bone}.largo"] = t.get(f"{bone}.largo", 0.0) - 0.42 * much * a + 1.2 * round_ * b
        return rig_squid.arms(clip, None, ways.pop("air", 0.0), None, **ways)

    def do(title, s=None, loop=False, **how):
        mine, wide = {k: how.pop(k) for k in ("stretch", "full") + AIRY if k in how}, how.pop("wide", 0.0)
        for k in ("front", "back", "tumble"):
            how.setdefault(k, mine.get("air", 0.0))
        write(title, s, loop, **how)
        dress(made[title], **mine)
        made[title]["wide"] = curve(made[title]["seconds"], wide, loop)

    # Fermo: respira come una borraccia molle. Una pinna si drizza, sbircia di la', si sporge... no, niente: rientra tutto in fretta.
    do("fermo", 4.8, loop=True, y=[wave(1.6, 0.1, 3), "0:0 1.5:0 1.9:3 2.7:4 3.0:-4 3.3:1 4.8:0"], x="0:0 1.4:0 1.9:5 2.7:7 2.98:-5 3.3:-1 3.7:0 4.8:0", head="0:0 1.4:-1 1.9:6 2.7:8 2.98:-5 3.25:2 3.6:0 4.8:0", stretch=[wave(0.022, 0.1, 3), "0:0 1.5:0 1.9:.06 2.7:.08 2.98:-.12 3.2:.04 3.5:0 4.8:0"], full=wave(0.022, 0.35, 3),
       **layers(tip([wave(4.0, 0.3, 3), "0:0 1.5:0 1.9:-8 2.7:-10 3.0:16 3.3:-6 3.6:0 4.8:0"]), fins([wave(3.0, 0.2, 3), "0:0 1.02:0 1.1:22 1.22:0 1.32:18 1.46:12 2.7:16 2.95:-22 3.3:6 3.7:0 4.8:0"])), **look("0:0 .5:0 .62:-6 1.1:-6 1.22:6 2.7:6 2.86:-3 3.5:-3 3.62:0 4.8:0", "0:0 .5:0 .62:1 1.1:1 1.25:2 2.7:2 2.9:0 4.8:0"), **scared_eyes("0:0 2.7:0 2.82:.55 3.2:.4 3.6:0 4.8:0"),
       **oh("0:0 1.4:0 1.9:.2 2.8:.5 3.2:0 4.8:0"), lid="0:0 .3:0 .38:1 .46:0 2.94:0 3.0:.7 3.12:0 3.9:0 3.98:1 4.06:0 4.16:0 4.24:1 4.32:0 4.8:0")
    # Cammina: in punta di riccioli, piano, il mantello che dondola da una parte e dall'altra come un budino.
    made["cammina"] = dress(gait(r, 0.96, (0.0, 0.5, 0.75, 0.25), 0.62, 26.0, 9.0, curl=16.0, y=wave(2.2, 0.1, 2, 2.0), x=wave(1.5, 0.2, 2), roll=wave(3.0, 0.0, 1), head=wave(4.0, 0.12, 1, 3.0), **layers(tip(wave(13.0, 0.3, 1, -4.0)), fins(wave(9.0, 0.25, 2, 4.0))), **look(3.0)), stretch=wave(0.045, 0.15, 2, 0.02))
    # Corre: sgambetta svelto svelto, mantello buttato avanti, pinne schiacciate, occhi strizzati per meta'.
    made["corre"] = dress(gait(r, 0.44, (0.0, 0.5, 0.6, 0.1), 0.46, 40.0, 15.0, curl=26.0, y=wave(4.0, 0.1, 2, 0.0), x=wave(2.0, 0.3, 2), roll=wave(4.0, 0.0, 1, 11.0), head=wave(5.0, 0.15, 2, 9.0), **layers(tip(wave(10.0, 0.35, 2, -26.0)), fins(wave(12.0, 0.2, 2, -34.0))), **look(5.0), lid=0.25, **oh(wave(0.2, 0.0, 2, 0.4))), stretch=wave(0.09, 0.2, 2, 0.02))
    # Galoppa: vola come i calamari veri: si riempie, e SPUT, via di punta coi tentacoli in fascio; poi plana a pinne larghe e si riempie di nuovo.
    do("galoppa", 0.66, loop=True, air=1.0, y="0:22 .1:12 .2:30 .36:48 .52:38 .66:22", x="0:-8 .1:-14 .2:12 .36:8 .52:-2 .66:-8", roll="0:52 .1:44 .2:62 .36:68 .52:60 .66:52", stretch="0:-.04 .1:-.2 .2:.32 .36:.16 .52:.04 .66:-.04", full="0:.1 .1:.24 .19:-.05 .36:-.03 .52:.02 .66:.1", bunch="0:.45 .08:.4 .22:1.05 .36:1 .52:.75 .66:.45", head="0:4 .1:8 .2:-6 .4:-2 .66:4",
       **layers(tip("0:5 .1:9 .22:-6 .4:2 .66:5"), fins("0:8 .1:16 .22:-46 .36:-8 .48:20 .57:6 .66:8", 0.01)), **look(-4.0, 2.0), **oh("0:.2 .1:.6 .2:0 .5:0 .66:.2"), lid="0:0 .08:.5 .24:.6 .36:0 .66:0")
    made["cammina"]["stride"], made["corre"]["stride"] = 26.0 / 0.62, 40.0 / 0.46
    made["galoppa"]["stride"] = 640.0
    # Colpisce: si riempie d'acqua fino agli occhi, trattiene il fiato, li chiude... e si spara: un siluro, di punta. Rimbalza indietro come una palla e sbircia.
    do("morde", air=".4:0 .44:1 .74:1 .84:0", x=".12:-5 .3:-20 .4:-24 .46:52 .52:50 .62:30 .74:10 .86:-3 1.0:0", y=".12:3 .3:-13 .4:-18 .46:26 .53:30 .63:38 .74:18 .84:-9 .94:3 1.05:0", roll=".3:-10 .4:-13 .46:76 .53:66 .64:22 .76:-9 .88:3 1.0:0", stretch=".12:.05 .3:-.2 .4:-.27 .445:.42 .47:.1 .5:-.3 .57:.14 .68:-.04 .84:-.2 .93:.08 1.03:0", full=".1:.05 .3:.24 .4:.3 .44:-.04 .6:0", bunch=".4:0 .445:1.15 .52:1 .62:0", spread=".53:0 .64:.9 .76:.3 .84:0", head=".3:-5 .4:-7 .46:4 .6:0",
       **layers(tip(".12:5 .3:-14 .4:-18 .46:0 .5:16 .58:-14 .7:8 .84:14 .95:-5 1.08:0"), fins(".12:12 .3:26 .4:30 .45:-66 .53:-54 .64:34 .8:-14 .92:6 1.05:0", 0.01)), lid=".14:0 .28:1 .52:1 .62:.2 .7:0", **scared_eyes(".56:0 .66:.7 .9:.4 1.08:0"), **oh(".1:.3 .3:-.3 .42:-.3 .5:.9 .7:.5 .95:0"))
    # Piomba: salta altissimo, apre i tentacoli come un ombrello e si lascia cadere addosso: PLOP, resta appiccicato come una ventosa; tira... e si stacca di scatto.
    do("piomba", air=".28:0 .32:1 .68:1 .72:0", x=".28:-6 .5:8 .68:14 .9:14 1.05:10 1.25:0", y=".14:-10 .28:-20 .44:50 .54:60 .62:44 .68:0 .72:-16 .86:-14 .96:6 1.02:10 1.08:22 1.2:-4 1.32:0", roll=".28:4 .4:-6 .56:-3 .68:0 .96:0 1.08:-8 1.25:0", stretch=".14:-.12 .28:-.26 .36:.34 .5:.06 .6:-.05 .66:.26 .72:-.42 .8:-.28 .87:-.36 1.0:.3 1.06:.34 1.12:-.12 1.24:.05 1.35:0", full=".14:.06 .28:.16 .36:0 .52:.1 .64:.04 .72:.12 .86:.08 1.0:-.03 1.2:0", bunch=".3:0 .37:1 .46:.3 .54:0", spread=".42:0 .54:1.15 .64:1.0 .7:.3 .76:.34 .96:.28 1.06:0",
       **layers(tip(".28:10 .38:-16 .54:-4 .62:0 .7:-20 .76:24 .84:-12 .98:10 1.08:-20 1.18:10 1.32:0"), fins(".28:-20 .38:-50 .52:44 .64:50 .71:-40 .8:16 .9:0 1.05:-24 1.15:30 1.3:0", 0.01)), lid=".3:0 .38:.4 .56:0 .64:0 .69:1 .82:1 .88:0 .97:.6 1.05:.6 1.12:0", **scared_eyes(".42:0 .56:.6 .66:0"), **oh(".3:-.2 .5:.8 .68:-.3 .9:0 1.06:.6 1.25:0"), **look("0:0 .84:0 .9:-5 1.2:0 1.4:0", "0:0 .84:0 .9:-3 1.2:0 1.4:0"))
    # Soffia: si riempie dal basso, ogni ricciolo si solleva, diventa una palla... e l'aria gli esce tutta insieme: rincula sgonfio, con la punta che gli casca davanti.
    do("soffia", air=0.0, x=".12:-3 .3:-11 .35:-13 .41:-2 .52:-13 .7:-9 1.0:0", y=".12:-4 .28:10 .35:13 .41:-10 .54:-14 .7:-9 .86:2 1.0:0", head=".12:4 .3:-12 .35:-15 .41:20 .52:14 .7:6 .88:-2 1.0:0", stretch=".12:-.05 .3:.03 .35:.02 .41:-.24 .5:-.12 .62:-.2 .8:-.06 .92:.04 1.05:0", full=".08:-.03 .2:.18 .3:.36 .35:.4 .41:.04 .5:-.12 .7:-.1 .9:0", toes=".12:0 .28:1 .35:1.1 .41:0", spread=".41:0 .47:.3 .62:.1 .8:0",
       **layers(tip(".12:8 .3:-10 .35:-14 .42:30 .52:44 .66:46 .82:16 .95:-6 1.08:0"), fins(".12:-10 .3:36 .35:42 .42:-34 .55:-26 .72:-30 .9:8 1.05:0", 0.012)), lid=".12:0 .26:.75 .35:1 .4:.35 .6:.45 .78:.2 .9:0", **oh(".06:.5 .16:.9 .26:-.3 .35:-.45 .39:1.9 .52:1.5 .66:.5 .8:.7 1.0:0"), mouth_x=".35:-2 .4:5 .54:4 .7:0")
    # Posa: allarga i tentacoli come una gonna, ci si siede sopra come una gallina, si assesta da una parte e dall'altra; poi si alza in punta e guarda sotto.
    do("posa", y=".12:6 .28:-20 .34:-26 .44:-22 .52:-25 .66:5 .8:8 .95:0", x=".12:3 .3:0 .4:5 .48:-5 .56:2 .7:-4 .9:0", roll=".34:0 .4:6 .48:-7 .55:2 .66:0", head=".12:-6 .3:4 .42:4 .56:6 .68:24 .84:26 1.0:0", stretch=".12:.1 .3:-.12 .35:-.24 .44:-.14 .52:-.2 .66:.12 .82:.1 1.0:0", full=".3:.06 .5:.08 .66:0", spread=".12:.1 .3:.42 .54:.42 .66:0", toes=".6:0 .7:1.1 .86:1 1.0:0",
       **layers(tip(".12:-10 .3:8 .4:-14 .48:16 .56:-6 .7:-18 .86:-12 1.0:0"), fins(".12:14 .32:-26 .4:-10 .48:-26 .56:-10 .68:24 .86:18 1.05:0")), lid=".22:0 .32:1 .54:1 .64:0", **look(".6:0 .7:4 .88:4 1.0:0", ".6:0 .7:-7 .88:-7 1.0:0"), **scared_eyes(".62:0 .74:.4 .92:0"), **oh(".3:-.2 .56:-.2 .7:.6 .9:.2 1.05:0"))
    # Chiama: si tira su, alto e sottile, e sventola le pinne come due fazzoletti; poi si accorge che l'hanno visto tutti e si nasconde nel suo mantello.
    do("chiama", y=".12:-10 .3:10 .8:10 .92:-14 1.06:-18 1.18:-4 1.3:0", x=".12:-2 .4:-3 .5:3 .6:-3 .7:3 .8:0 1.0:-5 1.2:0", head=".12:4 .3:-5 .4:4 .5:-5 .6:4 .7:-5 .8:0 .95:8 1.1:6 1.25:0", stretch=".12:-.16 .28:.36 .4:.3 .6:.32 .8:.3 .92:-.26 1.06:-.32 1.18:-.06 1.3:0", toes=".14:0 .3:1.1 .8:1 .9:0", fist=".84:0 .96:.25 1.1:.25 1.2:0",
       **layers(tip(".12:14 .3:-8 .4:14 .5:-14 .6:14 .7:-14 .8:4 .95:36 1.1:40 1.24:0"), fins(".12:-24 .24:46 .32:-6 .4:48 .48:-6 .56:48 .64:-6 .72:48 .82:30 .94:-60 1.1:-62 1.24:0", 0.01)), **oh(".2:0 .3:1.2 .4:.3 .5:1.2 .62:.3 .72:1 .82:0"), lid=".3:0 .4:.6 .7:.6 .78:0 .9:0 .98:.6 1.12:.6 1.2:0", **scared_eyes(".76:0 .84:.9 1.06:.7 1.25:0"), **look(".76:0 .82:6 .88:-6 1.1:-6 1.2:0"))
    # Incita: saltella sul posto battendo le pinne, una, due; e la terza gli da' una spinta col corpo intero, come a dire "vai tu!", e si ripara dietro.
    do("incita", air=".1:0 .14:.6 .28:.6 .34:0 .46:0 .5:.6 .64:.6 .7:0", y=".09:-9 .2:16 .32:-9 .44:-10 .56:20 .7:-12 .84:-6 1.0:4 1.2:-10 1.4:0", x=".2:2 .56:3 .8:-10 .94:16 1.06:14 1.24:-10 1.42:0", head=".09:4 .2:-6 .32:6 .56:-8 .7:6 .82:-14 .94:22 1.06:18 1.24:-6 1.42:0", stretch=".09:-.16 .2:.2 .32:-.16 .44:-.14 .56:.24 .7:-.2 .82:-.08 .94:.18 1.06:.1 1.24:-.18 1.4:0", spread=".1:0 .2:.3 .3:0 .48:0 .56:.4 .66:0",
       **layers(tip(".09:12 .2:-14 .32:16 .56:-18 .7:18 .82:-20 .95:26 1.08:10 1.24:18 1.42:0"), fins(".09:-24 .18:46 .25:-10 .32:-24 .54:50 .62:-10 .7:-26 .82:20 .94:-36 1.06:-20 1.24:-44 1.42:0", 0.01)), **oh(".14:.9 .3:0 .5:1 .66:0 .9:1.3 1.08:.6 1.2:0"), lid=".12:0 .2:.7 .28:0 .5:0 .56:.7 .64:0 1.16:0 1.24:.8 1.34:0", **look(".7:0 .8:-4 .9:6 1.1:6 1.25:-3 1.42:0"))
    # Colpito: la botta gli passa dentro come in un budino: si schiaccia, l'onda sale fino alla punta, che frusta; scivola via coi tentacoli stretti e resta li' a tremolare.
    do("colpito", 1.0, air=".04:0 .1:.7 .22:.7 .3:0", x=".05:-16 .16:-36 .3:-38 .5:-30 .7:-12 .9:0", y=".05:-14 .14:16 .27:-14 .38:2 .5:-7 .62:1 .75:0", roll=".05:-10 .15:-24 .28:9 .4:-6 .52:4 .66:0", head=".05:-22 .14:-12 .27:20 .38:-14 .5:9 .62:-5 .76:0", stretch=".04:-.36 .13:.3 .24:-.3 .34:.2 .45:-.14 .56:.09 .68:-.04 .8:0", full=".04:.14 .13:-.04 .24:.1 .36:0", fist=".04:0 .1:.8 .22:.7 .32:.1 .5:0",
       **layers(tip(".05:40 .14:-46 .26:40 .37:-32 .49:22 .61:-12 .74:5 .86:0", 0.035), fins(".05:-50 .15:40 .28:-34 .4:22 .54:-12 .7:0", 0.015)), lid=".03:1 .24:1 .32:.3 .5:.5 .62:1 .7:0", **scared_eyes(".24:0 .36:.8 .7:.4 .92:0"), **oh(".04:1.6 .2:1 .4:.5 .7:.2 .85:0"))
    # Schiva: si fa sottile come un filo e si piega all'indietro a banana: il colpo gli passa davanti alla pancia.
    do("schiva", y=".05:-6 .14:4 .34:4 .46:-5 .55:0", x=".05:3 .14:-12 .34:-13 .46:2 .55:0", head=".05:4 .14:-28 .34:-31 .44:8 .55:0", stretch=".05:-.12 .14:.42 .34:.38 .45:-.16 .55:0", toes=".08:0 .14:.8 .34:.8 .42:0", **layers(tip(".05:6 .14:-34 .34:-44 .46:20 .55:0", 0.015), fins(".05:10 .14:-66 .34:-66 .46:20 .55:0", 0.005)), **scared_eyes(".08:0 .14:1 .36:.8 .5:0"), **look("0:0 .14:6 .36:6 .5:0 .55:0"), **oh(".14:-.4 .36:-.3 .5:0"))
    # Torna: schizza indietro come fanno davvero, di punta, si ferma con le pinne aperte e atterra di tentacoli, molleggiando.
    do("balza", air="0:1 .36:1 .44:0", x="0:30 .12:8 .3:-8 .44:-5 .58:2 .7:0", y="0:14 .12:24 .26:22 .36:12 .44:-12 .54:4 .62:-2 .7:0", roll="0:-62 .12:-72 .24:-44 .36:-8 .44:4 .56:-3 .7:0", stretch="0:.3 .12:.22 .26:-.04 .36:.1 .45:-.26 .55:.09 .64:-.03 .7:0", full="0:-.04 .2:.04 .45:.06 .6:0", bunch="0:1.1 .14:1 .26:.2 .34:0", spread=".18:0 .3:.8 .4:.1 .46:0", **layers(tip("0:0 .16:0 .28:18 .38:-10 .46:22 .56:-8 .7:0"), fins("0:-60 .12:-50 .26:50 .36:36 .46:-20 .58:6 .7:0", 0.01)), lid="0:.5 .14:.4 .24:0 .43:0 .47:.8 .54:0", **oh("0:-.3 .2:.3 .45:.6 .6:0"), **look("0:4 .6:3 .7:0"))
    # Cade: trattiene il fiato, trema... e la bolla scoppia: si affloscia di lato come un sacco vuoto, la punta per terra, i tentacoli molli.
    do("cade", front=0.0, back=0.0, tumble=0.0, air=".34:0 .6:1 1.0:1", x=".12:-3 .3:3 .5:-6 .68:-14 1.0:-14", y=".1:4 .22:6 .34:-6 .5:-20 .66:-52 .76:-46 .84:-52 1.0:-52", roll=".12:4 .22:-5 .32:4 .46:-22 .66:-88 .76:-78 .86:-86 1.0:-86", stretch=".1:.06 .2:.03 .34:-.12 .5:-.16 .66:.12 .74:.0 .84:.12 1.0:.09", full=".06:.1 .16:.26 .22:.28 .32:.05 .5:-.12 .66:-.2 .74:-.12 .84:-.26 1.0:-.25", bunch=".4:0 .7:.35 1.0:.4", head=".34:6 .5:-6 .7:-6 .8:2 1.0:-2",
       **layers(tip(".12:-8 .22:-10 .34:22 .5:36 .66:20 .78:-34 .88:-24 1.0:-26"), {"ear_near": ".4:0 .72:44 .84:64 .92:56 1.0:60"}, fins(".1:20 .22:34 .36:-34 .5:-10 .68:66 .78:44 1.0:52")), lid=".14:0 .2:.5 .26:.2 .44:1 1.0:1", **oh(".08:.4 .2:-.4 .27:1.8 .5:1 .7:.5 1.0:.4"))
    made["si_rialza"] = rise(r, made["cade"], 1.5, (0.5, 0.86), y=".5:0 .7:10 .86:14 1.0:-8 1.12:3 1.26:0", head=".9:0 1.0:6 1.12:-4 1.26:0", **layers(tip(".2:0 .3:14 .4:0 .5:24 .62:0 1.0:26 1.12:-20 1.24:8 1.36:0"), fins(".3:0 .42:10 .5:0 .62:22 .86:30 1.0:-16 1.14:10 1.3:0")), lid=".8:0 1.04:0 1.1:1 1.16:0 1.24:1 1.3:0", **oh(".2:.3 .5:.9 .8:1.2 1.0:0"))
    t = made["si_rialza"]["tracks"]
    keep = {k: np.array(v, float) for k, v in t.items() if k.split(".")[0] in ("fn", "ff", "hn", "hf")}
    dress(made["si_rialza"], stretch="0:0 .3:-.03 .5:.02 .86:.16 1.0:-.16 1.12:.08 1.26:0", full="0:0 .14:0 .24:.12 .32:.07 .44:.24 .52:.19 .66:.4 .86:.3 1.0:.06 1.2:0")
    made["si_rialza"]["tracks"].update(keep)
    # Stanco: mezzo vuoto, la punta gli casca sul muso; ogni tanto prova a tirarla su, regge un attimo e gli ricade.
    do("stanco", 3.2, loop=True, y="0:-15 .8:-18 1.3:-15 1.7:-7 2.0:-9 2.3:-21 2.6:-17 3.2:-15", x="0:0 1.7:-2 2.3:3 3.2:0", head="0:14 .8:16 1.3:13 1.7:0 2.0:3 2.3:20 2.7:15 3.2:14", stretch="0:-.2 .8:-.24 1.3:-.2 1.7:-.04 2.0:-.08 2.3:-.3 2.6:-.22 3.2:-.2", full="0:-.06 .8:-.03 1.3:-.07 1.7:.08 2.0:.04 2.3:-.08 3.2:-.06", **layers(tip("0:40 .8:43 1.3:40 1.72:4 2.0:12 2.32:50 2.6:40 3.2:40"), fins("0:-40 .8:-46 1.3:-38 1.7:-6 2.0:-16 2.35:-54 2.7:-42 3.2:-40")), lid="0:.55 .7:.62 1.2:.55 1.6:.15 2.0:.3 2.25:1 2.6:1 2.8:.55 3.2:.55", **oh("0:.3 .4:.7 .8:.2 1.2:.7 1.6:0 2.0:.2 2.3:1 2.7:.3 3.2:.3"), **look(0.0, -2.0))
    # Impaurito: un siluro in piedi: sottile, tentacoli stretti a pugno, pinne incollate, pupille enormi; trema tutto e ogni tanto guarda di qua e di la'.
    do("teme", 1.6, loop=True, x=lambda p: -9.0 + 1.5 * np.sin(TAU * 21 * p), y=4.0, head=lambda p: -7.0 + 0.9 * np.sin(TAU * 17 * p), stretch=[wave(0.02, 0.0, 4), 0.24], full=-0.03, fist=0.5, **layers(tip(lambda p: 4.0 + 1.8 * np.sin(TAU * 21 * p), 0.0), fins(lambda p: -64.0 + 3.0 * np.sin(TAU * 21 * p), 0.0)), **scared_eyes(wave(0.05, 0.0, 6, 1.0)), **look("0:4 .5:4 .56:-6 .9:-6 .96:4 1.6:4"), **oh(-0.35), lid="0:0 1.2:0 1.25:1 1.3:0 1.6:0")
    # Pronto: accucciato e mezzo pieno, molleggia sui riccioli, le pinne dritte; si fa coraggio col fiato corto.
    do("pronto", 1.0, loop=True, y=wave(3.6, 0.0, 2, -13.0), x=wave(1.2, 0.1, 1, -4.0), head=wave(2.0, 0.2, 2, 7.0), stretch=wave(0.06, 0.05, 2, -0.12), full=wave(0.03, 0.4, 2, 0.13), **layers(tip(wave(7.0, 0.25, 2, -6.0)), fins(wave(7.0, 0.2, 2, 28.0))), **look(5.0), lid=0.22, **oh(wave(0.25, 0.0, 2, 0.1)))
    # Contento: schizza in su lungo lungo, apre tutti i tentacoli a stella, e ricade molleggiando.
    do("esulta", air=".07:0 .12:1 .44:1 .52:0", y=".09:-14 .2:26 .32:24 .5:-12 .6:0", stretch=".09:-.28 .17:.36 .28:.02 .44:.12 .52:-.24 .6:.05 .66:0", full=".09:.1 .2:0 .3:.08 .5:0", bunch=".1:0 .16:.8 .22:0", spread=".17:0 .25:1.25 .36:1.1 .47:0", roll=".09:0 .28:-7 .5:0", **layers(tip(".09:16 .18:-14 .3:-20 .46:12 .56:-6 .66:0"), fins(".09:-30 .17:-36 .28:48 .37:34 .5:-14 .66:0", 0.01)), lid=".12:0 .2:1 .42:1 .5:0", **oh(".14:0 .22:1.4 .4:1 .52:0"))
    # Trionfa: un saltino di prova; poi si riempie tutto, si stacca da terra come una mongolfiera e resta su a colpi di pinne, senza crederci.
    do("trionfa", air=".07:0 .12:.8 .34:.8 .42:0 .54:0 .6:1 .92:1 1.0:0", y=".09:-10 .2:12 .34:4 .44:-10 .53:-15 .66:30 .76:36 .86:28 .98:-11 1.08:0", roll=".2:8 .44:0 .66:-9 .76:7 .86:-5 1.0:0", stretch=".09:-.2 .2:.16 .42:-.16 .53:-.26 .62:.24 .72:.02 .9:.06 .99:-.24 1.07:.04 1.12:0", full=".09:.06 .2:0 .44:.1 .53:.2 .64:.16 .74:.34 .86:.3 .98:.04 1.1:0", spread=".12:0 .2:.4 .34:.1 .42:0 .6:0 .7:.5 .8:.4 .88:.55 .98:0", bunch=".55:0 .61:.8 .68:0",
       **layers(tip(".09:12 .2:-16 .42:14 .53:10 .64:-22 .76:14 .88:-10 1.0:16 1.12:0"), fins(".09:-20 .2:40 .42:-20 .54:-40 .63:46 .69:-6 .75:46 .81:-6 .87:46 .93:0 1.02:-14 1.12:0", 0.005)), lid=".12:0 .2:.8 .32:0 .64:0 .7:.4 .84:.4 .92:0", **scared_eyes(".6:0 .72:.35 .9:0"), **oh(".14:.9 .34:.2 .5:-.3 .64:1.2 .88:1.2 1.0:0"))
    # Trasale: scatta su dritto come un chiodo, occhi enormi, pinne in alto; poi stringe tutto.
    do("sussulta", y=".06:12 .16:9 .28:-10 .42:-4 .6:0", x=".06:-7 .3:-9 .6:0", head=".06:-10 .28:6 .6:0", stretch=".06:.38 .16:.28 .28:-.2 .4:-.06 .6:0", toes=".05:1.2 .18:.9 .27:0", **layers(tip(".06:-12 .18:6 .28:22 .4:-6 .6:0"), fins(".06:62 .18:50 .28:-56 .42:-30 .6:0", 0.006)), **scared_eyes(".05:1.1 .22:.9 .5:.3 .6:0"), **oh(".06:1.4 .2:.4 .3:-.3 .5:0"), lid=".24:0 .28:.7 .4:.2 .5:0")
    rig_squid.puffs(made, ["puff"], {"soffia": {"puff": [(0.385, 0.76)]}})
    rig_squid.fly(made["soffia"], "puff", x=".385:26 .5:92 .76:158 1.0:158", y=".385:-8 .5:-2 .76:12 1.0:12", big=".385:-.8 .42:-.55 .5:-.15 .62:.05 .71:.1 .76:-.9 1.0:-.9", turn=".385:0 .5:-6 .62:5 .76:-4 1.0:0")
    for clip in made.values():
        for eye in ("near", "far"):
            clip["tracks"][f"lid_wide_{eye}.lungo"] = np.zeros(len(clip["tracks"]["body.y"])) + clip.get("wide", 0.0)
    return rig_squid.lids(made, {"near": (23.6, 24.0, 30.8, 22.0), "far": (11.0, 23.6, 28.4, 10.6)})
