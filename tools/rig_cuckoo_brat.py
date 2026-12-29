"""Il cuculo, stadio 1: il pulcino che pretende. Non fa niente da solo: sta seduto, spalanca il becco e urla finche' qualcuno non lo
imbocca. Chiudere il becco gli costa fatica, e gli scappa subito aperto. Colpisce ingoiando; spinge fuori gli altri con la schiena,
come nel nido; se nessuno lo guarda batte i piedi. Quando ha paura il becco, per una volta, e' chiuso."""

import numpy as np

from rig_four import TAU, book, curve, gait, layers, rise
from rig_moves import wave

SHUT = 72.0      # di quanto scende la testa a becco chiuso

ARM = (-27.0, -66.0)     # a becco chiuso, dal perno della testa a quello della mascella


def turned(made):
    """Gli spostamenti di un osso valgono rispetto allo schermo, non al corpo: quando il pulcino si inclina o si rovescia la testa deve
    scendere lungo il suo collo, non verso terra. Si gira lo spostamento con chi la porta. Va chiamato per ultimo, dopo off_ground."""
    # Alzandosi il piede lontano si stacca da terra col corpo.
    made["si_rialza"]["tracks"]["hf.y"] = made["si_rialza"]["tracks"]["hf.y"] + curve(1.3, "0:0 .45:0 .53:40 .56:44 .62:8 .68:0 1.3:0")
    for clip in made.values():
        t = clip["tracks"]
        none = np.zeros(len(t["body.y"]))
        lean = np.radians(t["body.giro"] + t.get("chest.giro", none))
        for name in ("head", "jaw"):
            a, x, y = lean, t.get(f"{name}.x", none), t.get(f"{name}.y", none)
            t[f"{name}.x"], t[f"{name}.y"] = x * np.cos(a) + y * np.sin(a), y * np.cos(a) - x * np.sin(a)
    return made


def clips(r):
    made, write = book(r)

    def mouth(clip, shut, loop):
        """shut = quanto e' chiuso il becco: 0 = spalancato come nel disegno, 1 = chiuso, sotto zero = ancora di piu'."""
        t = clip["tracks"]
        k = np.minimum(curve(clip["seconds"], shut, loop), 1.03)
        t["head.y"] = t["head.y"] - SHUT * k
        for name, much in (("beak.giro", 15.0), ("jaw.giro", -43.0), ("jaw.y", 8.0), ("tongue.lungo", -0.82), ("tongue.largo", -0.33), ("crest.giro", 10.0)):
            t[name] = t.get(name, 0.0) + much * k
        # A becco chiuso la mascella gira insieme alla testa, se no le passa attraverso.
        with_head = np.clip(k, 0, 1) ** 2
        g = np.radians(t["head.giro"])
        t["jaw.giro"] = t["jaw.giro"] + t["head.giro"] * with_head
        t["jaw.x"] = -(ARM[0] * (np.cos(g) - 1) + ARM[1] * np.sin(g)) * with_head
        t["jaw.y"] = t["jaw.y"] - (ARM[1] * (np.cos(g) - 1) - ARM[0] * np.sin(g)) * with_head
        t["tongue.lungo"] = t["tongue.lungo"] - 0.14 * np.clip(k, 0, 1) ** 6
        for name in ("tongue.lungo", "tongue.largo"):
            t[name] = np.minimum(t[name], 0.25)

    def do(title, s=None, loop=False, shut=0.0, more=(), **how):
        write(title, s, loop, **layers(how, *more))
        mouth(made[title], shut, loop)

    def step(title, s, starts, ground, stride, high, curl=14.0, shut=0.0, more=(), **how):
        made[title] = gait(r, s, starts, ground, stride, high, curl, **layers(how, *more))
        mouth(made[title], shut, True)

    # I moncherini che tremano per chiedere da mangiare: quanto (gradi) e in che momenti.
    beg = lambda text, times=0: {"stub": text, "stubfar": text}

    def flutter(clip, much, rate=9.0, loop=False):
        t = clip["tracks"]
        amount = curve(clip["seconds"], much, loop)
        at = np.linspace(0, clip["seconds"], len(amount))
        rate = max(round(rate * clip["seconds"]), 1) / clip["seconds"]
        t["stub.giro"] = t["stub.giro"] + amount * np.sin(TAU * rate * at)
        t["stubfar.giro"] = t["stubfar.giro"] + amount * np.sin(TAU * rate * at - 1.3)

    # Fermo: ansima a becco aperto. Prova a chiuderlo: si blocca a meta', trema, ci riesce... e gli scappa aperto. Allora chiede, coi moncherini che frullano.
    do("fermo", 5.0, loop=True, x="0:0 .7:2 1.4:-1 2.0:-3 2.5:-3 2.78:3 3.1:-1 5.0:0", y="0:0 .35:1.5 .7:0 1.05:1.5 1.4:-1 2.0:-4 2.5:-5 2.76:4 2.95:-1 3.2:1 3.45:-1 3.7:1.5 3.95:-1 4.2:1 4.6:0 5.0:0", roll="0:0 .7:2 1.4:-1.5 2.0:3 2.5:4 2.76:-5 3.0:1.5 3.4:-2 3.9:2 4.4:-1.5 5.0:0", puff="0:0 1.3:0 2.0:.03 2.5:.045 2.76:-.02 3.0:0 5.0:0",
       shut="0:.02 .35:-.03 .7:.04 1.05:-.03 1.4:.06 1.62:.42 1.72:.38 1.82:.45 1.92:.39 2.02:.47 2.2:1 2.55:1 2.68:.9 2.78:-.17 2.94:.07 3.1:-.05 3.35:.05 3.6:-.07 3.85:.05 4.1:-.07 4.4:.04 5.0:.02", head="0:0 .7:-2 1.4:2 2.1:4 2.55:5 2.78:-9 3.1:-5 4.2:-6 5.0:0", lid="0:0 .9:0 .97:1 1.03:1 1.1:0 1.6:.25 2.05:.45 2.2:.3 2.55:.35 2.72:0 3.7:0 3.76:1 3.82:1 3.9:0", tail="0:0 .7:4 1.4:-3 2.2:-8 2.78:12 3.2:0 3.7:6 4.3:-3 5.0:0", crest="0:0 1.4:3 2.2:-6 2.78:14 3.2:-3 5.0:0", stub="0:0 .7:4 1.4:0 2.1:-9 2.55:-10 2.8:18 4.2:12 4.6:0 5.0:0", stubfar="0:0 .8:4 1.4:0 2.1:-6 2.55:-7 2.85:18 4.2:12 4.6:0 5.0:0",
       tongue="0:0 .3:3 .7:-3 1.1:3 1.4:0 2.7:0 2.9:-7 3.2:5 3.5:-5 3.8:5 4.1:-4 4.5:0", pupil_x="0:0 .5:0 .62:1.8 1.3:1.8 1.42:0 2.05:0 2.15:-1.6 2.6:-1.6 2.75:1.5 4.4:1.5 4.55:0 5.0:0")
    flutter(made["fermo"], "0:0 2.8:0 2.95:9 4.0:9 4.4:0 5.0:0", 8.0, True)
    # Cammina: ciondola da un piede all'altro coi moncherini in fuori, il becco che sbatacchia: e' troppo grosso per le sue gambe.
    step("cammina", 0.84, (0.0, 0.5), 0.6, 26.0, 11.0, 20.0, x=wave(2.0, 0.1, 2), y=wave(2.6, 0.05, 2, 1.0), roll=wave(7.5, 0.32, 1), head=wave(5.0, 0.12, 2, -2.0), shut=wave(0.07, 0.3, 2, 0.06), tail=wave(11.0, 0.45, 1), stub=wave(9.0, 0.5, 1, 16.0), stubfar=wave(-9.0, 0.5, 1, 14.0), crest=wave(7.0, 0.35, 2), tongue=wave(5.0, 0.4, 2), pupil_x=0.8)
    # Corre: tutto sbilanciato in avanti, il becco che arriva prima di lui; i piedi gli stanno dietro come possono.
    step("corre", 0.44, (0.0, 0.5), 0.42, 50.0, 18.0, 22.0, x=wave(2.5, 0.0, 2, -2.0), y=wave(6.0, 0.12, 2, 4.0), roll=wave(4.0, 0.3, 1, 21.0), head=wave(6.0, 0.2, 2, -6.0), shut=wave(0.24, 0.4, 2, 0.24), tail=wave(12.0, 0.35, 2, 10.0), stub=wave(24.0, 0.1, 2, 22.0), stubfar=wave(24.0, 0.35, 2, 20.0), crest=wave(9.0, 0.4, 2, 6.0), tongue=wave(9.0, 0.5, 2, 8.0), pupil_x=1.5)
    # Galoppa: rimbalza a piedi pari come una palla, e a ogni atterraggio il becco si richiude di botto e si riapre in volo.
    step("galoppa", 0.36, (0.0, 0.05), 0.17, 52.0, 20.0, 20.0, back=lambda p: 0.0, x=wave(3.0, 0.1), y="0:-6 .05:-7 .12:12 .19:25 .26:15 .33:-2 .36:-6", roll="0:12 .06:9 .16:-3 .27:7 .36:12", squash="0:.12 .05:.1 .14:-.07 .24:-.04 .33:.06 .36:.12", head="0:6 .1:-9 .24:-12 .36:6", shut="0:.5 .05:.42 .13:.02 .2:-.1 .29:.06 .36:.5", tail="0:-8 .1:18 .24:-2 .36:-8", stub="0:36 .1:-14 .22:44 .36:36", stubfar="0:32 .1:-14 .22:42 .36:32", crest="0:-8 .1:20 .24:4 .36:-8", tongue="0:0 .12:12 .25:4 .36:0")
    # Ingoia: si rovescia indietro col becco piu' largo che puo', si butta in avanti e ci chiude dentro tutto; manda giu' in due bocconi, la pancia si gonfia, e riapre: ancora.
    do("morde", x=".12:3 .28:-16 .35:-18 .46:26 .56:25 .74:20 .9:4 1.05:0", y=".1:-3 .28:5 .35:6 .46:-7 .56:-5 .62:-2 .7:-8 .78:-1 .86:-6 1.0:2 1.15:0", roll=".1:3 .28:-17 .35:-19 .46:24 .56:20 .66:3 .74:-6 .9:-2 1.04:2 1.15:0", shut=".12:.1 .28:-.24 .36:-.28 .455:1.02 .5:.96 .56:1.02 .8:1 .86:.96 .95:-.12 1.05:.06 1.15:0", head=".28:-13 .36:-15 .46:6 .56:8 .66:-13 .72:-7 .79:-14 .95:-5 1.1:0", puff=".28:-.02 .46:0 .6:.02 .66:.09 .72:.05 .8:.12 .92:.07 1.1:0", squash=".28:-.04 .46:.03 .6:0",
       lid=".34:0 .43:.9 .6:.9 .68:.55 .86:.6 .94:0", tail=".28:-12 .4:-14 .5:20 .66:4 .8:12 1.0:0", stub=".28:-14 .36:-16 .46:44 .6:26 .7:4 .78:20 .95:0", stubfar=".28:-14 .36:-16 .48:44 .62:26 .7:4 .8:20 1.0:0", crest=".3:-12 .46:22 .6:6 .8:12 1.0:0", tongue=".3:-10 .42:6 .9:0 1.0:-8 1.12:0", hn_x=".36:0 .43:8 .8:8 .95:0", hn_y=".36:0 .4:7 .44:0")
    # Piomba col sedere: si volta quasi di schiena, salta, e atterra seduto su chi gli toglie il posto; ci rimbalza sopra una volta, comodo.
    do("piomba", x=".14:4 .3:-8 .5:-4 .68:12 .88:12 1.06:3 1.25:0", y=".14:-10 .22:-11 .32:18 .46:34 .56:30 .68:-3 .76:5 .84:-3 .92:-2 1.06:7 1.2:-1 1.32:0", roll=".14:12 .24:14 .34:-6 .5:-34 .6:-46 .69:-38 .78:-30 .86:-35 .95:-30 1.08:7 1.22:-2 1.35:0", back=".22:0 .28:1 .66:1 .74:1 .92:1 1.08:0", tumble=".28:0 .42:1 .94:1 1.08:0", squash=".14:.12 .24:.13 .33:-.08 .55:-.04 .68:.2 .76:.02 .84:.13 .95:.1 1.06:-.05 1.2:0", shut=".14:.35 .24:.4 .36:-.1 .56:-.15 .68:.62 .76:.2 .84:.5 .95:.4 1.08:-.12 1.24:.03 1.36:0",
       head=".2:8 .4:-6 .58:6 .68:12 .78:4 .86:10 1.08:-6 1.3:0", lid=".62:0 .68:.9 .74:.3 .84:.8 .94:.5 1.06:0", tail=".2:12 .4:-22 .6:20 .7:44 .9:36 1.08:14 1.25:0", stub=".18:-20 .34:44 .44:10 .54:48 .68:30 .76:52 .86:34 1.08:-8 1.25:0", stubfar=".18:-20 .36:44 .46:10 .56:48 .7:30 .78:52 .88:34 1.1:-8 1.27:0", hn_g=".3:0 .4:12 .56:0 .66:-3 .9:-3 1.08:0", hf_g=".3:0 .5:-10 .66:-14 .9:-12 1.08:0", hn_y=".5:0 .64:17 .92:17 1.08:0", hn_x=".5:0 .64:7 .92:7 1.08:0", crest=".2:8 .4:-14 .68:20 .8:-6 .9:8 1.1:0")
    # Strilla: tira dentro tutta l'aria a becco chiuso finche' e' una palla; poi il becco esplode e lui urla con tutto il corpo, la lingua che vibra.
    do("soffia", x=".12:-5 .24:-9 .31:-10 .36:9 .6:6 .8:2 1.0:0", y=".12:2 .24:4 .31:5 .36:-4 .5:-2 .62:-3 .85:2 1.0:0", roll=".12:-5 .24:-12 .31:-14 .365:15 .45:11 .6:12 .82:-3 1.0:0", puff=".1:.03 .24:.19 .31:.23 .37:-.05 .6:-.07 .8:.02 1.0:0", shut=".1:.5 .18:1 .31:1.02 .355:-.3 .42:-.22 .48:-.33 .54:-.22 .6:-.32 .66:-.2 .84:.1 1.0:0", head=[".12:4 .31:9 .37:-10 .62:-8 .85:3 1.0:0", ".37~.64:0:2.2:.03"], lid=".1:.3 .2:1 .3:1 .37:0 .5:.35 .66:.35 .78:0",
       tail=".24:-14 .31:-16 .38:24 .62:14 .85:-4 1.0:0", stub=".14:-10 .31:-16 .38:50 .62:42 .85:-6 1.0:0", stubfar=".14:-10 .31:-16 .38:50 .62:42 .85:-6 1.0:0", crest=".31:-12 .38:26 .62:18 .85:0", more=[{"tongue": ".36:0 .4:-6 .64:-4 .8:0"}, {"tongue": ".37~.66:0:9:.025"}])
    flutter(made["soffia"], ".36:0 .42:14 .6:12 .75:0", 12.0)
    # Butta giu' l'uovo: testa a terra, sedere in aria, e spinge indietro con la schiena; una volta non basta, la seconda si'. Poi controlla.
    do("posa", x=".14:5 .26:7 .34:-9 .4:-2 .5:-17 .62:-12 .8:2 .95:0", y=".14:-9 .26:-6 .34:3 .4:-6 .5:7 .6:3 .76:-3 .95:0", dive=".14:12 .26:22 .34:30 .4:20 .5:38 .58:35 .74:6 .9:-3 1.05:0", back=".2:0 .34:.35 .42:.2 .5:.4 .62:.3 .76:0", shut=".12:.55 .24:.9 .34:.8 .42:.95 .5:.7 .58:.75 .72:.2 .84:-.1 1.0:0", head=".14:8 .26:10 .34:4 .42:12 .5:2 .6:4 .76:-10 .92:-4 1.08:0", squash=".26:.07 .34:-.06 .41:.08 .5:-.09 .62:0", lid=".2:.4 .3:.6 .34:1 .4:.5 .5:1 .58:1 .68:0", tail=".2:-10 .34:22 .42:0 .5:36 .62:20 .8:-8 1.0:0", stub=".14:20 .28:-14 .35:34 .42:-6 .51:52 .62:30 .8:0", stubfar=".14:20 .3:-14 .37:34 .44:-6 .53:52 .64:30 .82:0", crest=".2:14 .36:-10 .52:-18 .7:12 .9:0", pupil_x=".6:0 .7:-2.2 .92:-2.2 1.0:0")
    # Fa i capricci: testa al cielo, batte i piedi uno dopo l'altro e a ogni pestata un urlo.
    do("chiama", x=".12:3 .28:-6 .86:-5 1.1:0", y=".12:-8 .26:4 .34:-3 .42:5 .5:-3 .58:5 .66:-3 .74:5 .84:-4 1.0:2 1.15:0", roll=".12:6 .27:-13 .35:-7 .43:-16 .51:-9 .59:-16 .67:-9 .75:-17 .86:-9 1.05:3 1.2:0", shut=".12:.8 .2:.7 .27:-.25 .35:.22 .43:-.28 .51:.2 .59:-.28 .67:.2 .75:-.34 .88:-.1 1.05:.08 1.2:0", head=".12:8 .28:-12 .36:-6 .43:-14 .51:-7 .59:-14 .67:-7 .76:-15 .9:-8 1.1:2 1.2:0", lid=".1:.5 .24:.9 .84:.9 .94:0", tail=".27:16 .35:-4 .43:16 .51:-4 .59:16 .67:-4 .75:18 .9:-4 1.1:0", stub=".12:-14 .27:46 .35:8 .43:50 .51:8 .59:50 .67:8 .75:54 .9:10 1.1:0", stubfar=".12:-14 .3:46 .38:8 .46:50 .54:8 .62:50 .7:8 .78:54 .92:10 1.12:0",
       hn_y=".2:0 .28:15 .35:0 .5:0 .59:15 .66:0", hf_y=".34:0 .43:15 .5:0 .66:0 .75:15 .83:0", hn_g=".2:0 .28:14 .35:0 .5:0 .59:14 .66:0", hf_g=".34:0 .43:14 .5:0 .66:0 .75:14 .83:0", crest=".27:18 .35:0 .43:18 .51:0 .59:18 .67:0 .76:20 1.0:0", tongue=".27:-8 .35:4 .43:-8 .51:4 .59:-8 .67:4 .76:-9 1.0:0")
    # Incita: batte il becco come le mani, clap clap CLAP, saltellando sul sedere.
    do("incita", y=".14:3 .22:-6 .34:4 .44:-7 .64:7 .76:10 .86:-9 .98:-5 1.14:3 1.3:0", x=".22:3 .34:-1 .44:4 .7:-6 .86:7 1.05:2 1.3:0", roll=".12:-5 .22:6 .33:-6 .44:7 .62:-10 .76:-12 .86:13 1.0:8 1.16:-3 1.35:0", shut=".13:-.12 .21:1 .26:.95 .34:-.14 .43:1 .49:.94 .64:-.24 .78:-.28 .86:1.02 1.0:.98 1.12:-.12 1.26:.04 1.4:0", head=".13:-7 .22:7 .34:-8 .44:8 .64:-13 .78:-15 .87:10 1.0:7 1.16:-5 1.35:0", squash=".22:.08 .33:-.04 .44:.09 .7:-.07 .86:.14 1.0:.08 1.15:-.03 1.3:0", lid=".18:0 .22:.8 .3:0 .4:0 .44:.8 .54:0 .82:0 .87:1 1.02:1 1.1:0", tail=".13:10 .23:-10 .34:12 .45:-12 .7:18 .88:-16 1.1:8 1.35:0", stub=".13:-10 .22:30 .34:-12 .44:34 .7:-20 .87:56 1.02:40 1.2:-5 1.4:0", stubfar=".15:-10 .24:30 .36:-12 .46:34 .72:-20 .89:56 1.04:40 1.22:-5 1.4:0", crest=".22:16 .34:-6 .45:16 .7:-10 .88:26 1.1:-4 1.3:0")
    # Colpito: il becco gli si chiude di botto, occhi tondi, finisce seduto all'indietro coi piedi per aria; un istante di silenzio... poi piange.
    do("colpito", 1.0, x=".07:-17 .2:-22 .36:-20 .54:-6 .76:1 1.0:0", y=".06:5 .16:-2 .24:-4 .36:-4 .54:2 .7:-2 .84:1 1.0:0", roll=".07:-26 .18:-38 .28:-31 .38:-34 .56:12 .7:5 .84:-3 1.0:0", back=".05:0 .1:1 .38:1 .54:0", tumble=".05:0 .14:1 .38:1 .54:0", shut=".05:1.02 .4:1 .47:.9 .56:-.3 .64:-.05 .72:-.24 .8:.02 .9:-.07 1.0:0", head=".06:20 .18:-6 .3:4 .4:0 .56:-12 .72:-8 .9:3 1.0:0", squash=".06:.14 .14:-.02 .22:.13 .34:.06 .5:0", lid=".03:1 .12:1 .17:0 .42:0 .52:.7 .76:.7 .86:0", pupil_x=".14:0 .18:-1.6 .42:-1.6 .5:0",
       tail=".08:26 .2:34 .3:40 .4:30 .5:0 .6:14 .8:0", stub=".07:60 .18:16 .28:36 .42:26 .56:46 .8:10 .95:0", stubfar=".09:60 .2:16 .3:36 .42:26 .58:46 .8:10 .95:0", crest=".07:34 .18:-10 .3:10 .5:0 .58:16 .8:0", hn_g=".05:0 .16:-16 .36:-12 .54:0", hf_g=".05:0 .16:-26 .36:-14 .54:0", hn_y=".05:0 .16:8 .38:8 .54:0", tongue=".5:0 .57:-9 .66:6 .74:-7 .9:0")
    flutter(made["colpito"], ".5:0 .58:10 .74:10 .9:0", 10.0)
    # Schiva: si fa piatto, il becco chiuso contro terra: il colpo gli passa sopra. Poi rispunta come un tappo.
    do("schiva", x=".05:2 .13:-10 .28:-12 .4:-2 .55:0", y=".04:5 .13:-11 .28:-12 .37:7 .46:-2 .55:0", roll=".05:-6 .13:13 .28:12 .37:-9 .47:2 .55:0", squash=".04:-.06 .13:.23 .28:.24 .37:-.09 .47:.02 .55:0", shut=".05:.4 .12:1.02 .28:1 .36:-.2 .46:.06 .55:0", head=".04:-6 .13:15 .28:14 .37:-12 .47:2 .55:0", lid=".06:.7 .12:1 .2:1 .25:.2 .34:0", tail=".05:10 .13:-20 .28:-18 .38:20 .55:0", stub=".05:20 .13:-24 .28:-24 .38:42 .52:0", stubfar=".05:20 .13:-22 .28:-22 .39:42 .52:0", crest=".05:14 .13:-16 .28:-14 .38:22 .55:0", hf_x=".05:0 .13:-5 .28:-5 .38:0")
    # Balza: punta il becco per terra e si spinge via con quello, come un saltatore con l'asta; atterra sul sedere e si raddrizza.
    do("balza", x="0:12 .08:4 .2:-4 .32:2 .42:-7 .55:-2 .7:0", y="0:-10 .07:-3 .16:16 .28:17 .42:-6 .5:-3 .6:3 .7:0", roll="0:34 .07:26 .18:-10 .3:-26 .42:-20 .5:-24 .6:5 .7:0", back="0:1 .1:1 .44:1 .58:0", tumble="0:.6 .12:.5 .3:1 .46:1 .58:0", shut="0:1 .06:1 .16:.3 .3:-.12 .41:.6 .5:.3 .6:-.08 .7:0", head="0:14 .08:-4 .2:-10 .34:6 .42:12 .54:-5 .7:0", squash="0:.1 .08:-.1 .26:-.03 .42:.2 .5:.06 .6:-.03 .7:0", lid="0:.4 .1:0 .38:0 .43:.9 .5:.2 .56:0", tail="0:24 .12:-18 .3:10 .43:-14 .56:8 .7:0", stub="0:10 .08:-20 .18:50 .28:10 .36:50 .46:20 .6:0", stubfar="0:10 .1:-20 .2:50 .3:10 .38:50 .48:20 .62:0", crest="0:10 .12:-18 .3:8 .43:20 .6:0", hn_g="0:0 .2:14 .34:-6 .42:-12 .58:0", hf_g="0:0 .2:8 .42:-12 .58:0")
    # Cade: barcolla, chiude il becco di colpo, si rovescia sulla schiena; un rimbalzo, i piedi per aria che si fermano, il becco che si riapre molle e la lingua di fuori.
    write("cade", None, False, x=".1:-6 .22:4 .34:-10 .5:-16 1.0:-16", y=".09:4 .2:-3 .32:12 .45:-104 .54:-88 .64:-108 .72:-106 1.0:-106", roll=".1:-14 .2:8 .32:-34 .45:-100 .54:-88 .64:-97 1.0:-96", back=".16:0 .28:1 1.0:1", tumble=".16:0 .3:1 1.0:1", head=".1:12 .2:-6 .34:14 .46:-24 .56:0 .68:-15 .8:-12 1.0:-12", squash=".34:0 .46:.02 .6:0 1.0:0", lid=".05:1 .14:.4 .3:.5 .44:1 1.0:1", tail=".1:20 .3:-60 .46:-150 .54:-206 .62:-186 .72:-198 1.0:-194", stub=".1:50 .24:10 .34:56 .46:20 .56:52 .66:62 1.0:60", stubfar=".1:50 .24:10 .36:56 .48:-30 .58:-60 .7:-52 1.0:-54", crest=".1:26 .3:-10 .46:130 .6:100 .72:126 1.0:122", tongue=".4:0 .5:14 .7:20 1.0:20", tongue_y=".4:0 .56:14 1.0:16",
       hn_g=".3:0 .46:-24 .56:14 .66:-10 .76:4 .86:0 1.0:0", hf_g=".3:0 .46:-30 .56:20 .68:-14 .78:6 .88:0 1.0:0", hn_x=".3:0 .48:-6 .6:4 .74:0 1.0:0", pupil_y="0:0 1.0:0")
    # Si rialza: scalcia, si dondola due volte per prendere la spinta, si ritrova seduto e la prima cosa che fa e' aprire il becco.
    made["si_rialza"] = rise(r, made["cade"], 1.3, (0.40, 0.64), roll=".14:-9 .28:12 .4:-10 .62:14 .76:20 .92:-7 1.06:3 1.2:0", y=".14:3 .28:2 .42:4 .58:8 .74:2 .88:-6 1.02:3 1.16:0", squash=".6:-.04 .86:.12 1.0:-.04 1.15:0", tail=".5:0 .74:-20 .9:16 1.1:0", stub=".14:20 .28:-20 .42:20 .6:30 .86:40 1.02:-6 1.2:0", stubfar=".5:0 .7:40 .88:30 1.04:-6 1.2:0", crest=".7:-10 .9:18 1.1:0", hn_g=".1:0 .16:-26 .26:20 .36:-24 .5:0", hf_g=".1:0 .2:22 .3:-24 .4:20 .54:0", hf_y=".45:0 .57:12 .7:0", head=".3:0 .7:10 .9:-12 1.08:3 1.25:0")
    mouth(made["cade"], ".06:1 .3:1 .42:.8 .47:.2 .56:.7 .66:.5 .84:.62 1.0:.62", False)
    mouth(made["si_rialza"], "0:.62 .16:.5 .28:.7 .42:.95 .84:1 .9:.8 1.0:-.24 1.1:.05 1.3:0", False)
    made["si_rialza"]["tracks"]["lid_near.lungo"] = np.clip(curve(1.3, "0:1 .2:1 .3:.4 .4:1 .5:.5 .66:.6 .84:.3 .92:0 1.12:0 1.16:1 1.2:1 1.26:0"), 0, 1)
    # Stanco: non ha piu' la forza di tenere su la testa: il becco cala a meta', la lingua pende fuori; ogni tanto prova a riaprirlo, e ricade.
    do("stanco", 3.2, loop=True, x="0:3 .8:5 1.6:0 2.0:1 2.5:6 3.2:3", y="0:-10 .4:-8 .8:-11 1.2:-7 1.65:-2 1.95:-3 2.35:-13 2.8:-11 3.2:-10", roll="0:11 .8:13 1.2:8 1.65:-1 1.95:1 2.4:16 2.8:12 3.2:11", squash="0:.07 .8:.09 1.65:.0 2.4:.12 3.2:.07", shut="0:.55 .4:.44 .8:.56 1.2:.4 1.65:.05 1.95:.12 2.35:.82 2.6:.62 2.9:.48 3.2:.55", head="0:13 .4:10 .8:14 1.2:8 1.65:-7 1.95:-3 2.4:19 2.8:14 3.2:13", lid="0:.55 .8:.65 1.2:.5 1.65:.2 1.95:.35 2.3:1 2.7:1 2.9:.55 3.2:.55", tail="0:-14 1.6:-4 2.4:-18 3.2:-14", stub="0:-17 .4:-13 .8:-18 1.65:4 2.4:-24 3.2:-17", stubfar="0:-14 .8:-15 1.65:4 2.4:-20 3.2:-14", crest="0:-12 1.65:4 2.4:-16 3.2:-12", tongue="0:12 .4:9 .8:13 1.6:3 2.4:15 3.2:12", tongue_x="0:7 1.6:2 2.4:9 3.2:7", hn_x=-4.0, hf_x=4.0)
    # Impaurito: il becco e' chiuso. Tutto dentro, una palla coi moncherini davanti; solo gli occhi girano, e ogni tanto gli scappa un filo di voce.
    do("teme", 1.6, loop=True, x=lambda p: -10.0 + 0.8 * np.sin(TAU * 17 * p), y=wave(1.0, 0.0, 2, -7.0), roll=lambda p: -8.0 + 1.5 * np.sin(TAU * p) + 0.7 * np.sin(TAU * 17 * p + 1), squash=wave(0.02, 0.0, 2, 0.14), shut="0:1 .7:1 .8:.78 .9:.84 1.0:.8 1.14:1 1.6:1", head=lambda p: 12.0 + 1.2 * np.sin(TAU * 17 * p + 2), lid="0:0 1.2:0 1.26:1 1.32:1 1.4:0", stub=lambda p: -27.0 + 3.0 * np.sin(TAU * 14 * p), stubfar=lambda p: -20.0 + 3.0 * np.sin(TAU * 14 * p + 1), tail=lambda p: -18.0 + 1.5 * np.sin(TAU * 16 * p), crest=lambda p: -16.0 + 2.0 * np.sin(TAU * 16 * p), pupil_x="0:2.2 .5:2.2 .58:-2.2 1.05:-2.2 1.14:2.2 1.6:2.2", pupil_y=0.6, hf_x=5.0)
    # Pronto: piegato in avanti, il becco a mezz'asta che morde l'aria: adesso me lo dai.
    do("pronto", 1.2, loop=True, x=wave(2.0, 0.1, 2, 5.0), y=wave(2.0, 0.0, 2, -6.0), roll=wave(2.0, 0.2, 2, 12.0), shut="0:.25 .12:.3 .2:.72 .26:.66 .36:.2 .6:.28 .8:.24 .9:.72 .96:.66 1.06:.2 1.2:.25", head=wave(3.0, 0.3, 2, -10.0), tail=wave(8.0, 0.0, 4, 12.0), stub=wave(8.0, 0.0, 6, 24.0), stubfar=wave(8.0, 0.3, 6, 22.0), crest=wave(4.0, 0.0, 4, 10.0), lid=0.25, tongue=wave(4.0, 0.2, 4), pupil_x=1.6, hn_x=-5.0, hf_x=6.0)
    # Esulta: un saltello a becco spalancato, i moncherini che frullano.
    do("esulta", y=".1:-10 .3:3 .5:-10 .6:0", roll=".1:9 .2:-12 .3:-6 .42:-10 .52:7 .62:0", back=".12:0 .18:.6 .42:.6 .5:0", squash=".1:.12 .22:-.07 .42:-.02 .51:.12 .62:0", shut=".09:.75 .19:-.3 .27:.2 .35:-.3 .44:.1 .51:.5 .62:0", head=".1:9 .22:-14 .42:-9 .52:6 .62:0", lid=".12:.4 .2:.8 .42:.8 .5:0", tail=".1:-12 .22:20 .42:4 .52:-8 .64:0", stub=".1:-20 .2:46 .42:40 .54:0", stubfar=".1:-20 .2:46 .42:40 .54:0", crest=".1:-12 .22:24 .4:8 .52:-6 .64:0", tongue=".2:-8 .3:6 .42:-6 .55:0")
    flutter(made["esulta"], ".14:0 .22:20 .4:20 .52:0", 11.0)
    # Trionfa: il primo salto a petto in fuori; il secondo lo passa a sbattere tutto quello che ha; poi un rutto, soddisfatto.
    do("trionfa", y=".09:-10 .3:3 .53:-11 .76:4 .96:-9 1.06:2", x=".21:-3 .53:2 .76:-4 1.0:3 1.1:0", roll=".09:9 .21:-15 .36:-9 .53:9 .65:-19 .78:-14 .95:10 1.04:3 1.12:0", back=".12:0 .2:.6 .44:.6 .52:0 .58:0 .66:.6 .86:.6 .94:0", squash=".09:.12 .22:-.06 .53:.15 .66:-.08 .95:.13 1.05:-.02 1.12:0", puff=".21:.08 .4:.09 .53:0 .66:.1 .86:.1 .97:0", shut=".09:.9 .4:1 .52:1 .62:-.32 .7:.15 .78:-.32 .88:.8 .94:.9 .99:-.1 1.06:.05 1.12:0", head=".09:9 .22:-13 .42:-8 .53:10 .66:-16 .8:-13 .95:10 1.0:-6 1.1:0", lid=".12:.7 .45:.7 .56:.2 .64:.9 .84:.9 .95:.3 1.06:0", tail=".09:-12 .22:18 .53:-12 .66:26 .8:8 .96:-10 1.1:0", stub=".09:-16 .22:22 .42:16 .53:-22 .65:50 .84:44 .97:0", stubfar=".09:-16 .22:22 .42:16 .53:-22 .65:50 .84:44 .97:0", crest=".09:-10 .22:16 .53:-14 .66:28 .84:12 .97:-6 1.1:0", tongue=".62:-8 .7:6 .78:-8 .9:0")
    flutter(made["trionfa"], ".58:0 .66:24 .84:24 .95:0", 11.0)
    # Sussulta: il becco si chiude con uno scatto e resta chiuso; si vedono solo due occhi.
    do("sussulta", x=".07:-10 .2:-8 .42:-3 .58:0", y=".06:6 .18:-7 .36:-5 .56:0", roll=".07:-15 .2:-7 .4:-3 .56:0", squash=".06:-.05 .18:.13 .36:.09 .56:0", shut=".055:1.02 .36:1 .46:.55 .6:0", head=".07:-8 .2:10 .4:6 .58:0", lid=".04:.9 .1:.9 .15:0", pupil_x=".12:0 .16:2 .42:2 .55:0", tail=".07:22 .2:-12 .4:-6 .58:0", stub=".07:48 .2:-18 .4:-12 .58:0", stubfar=".07:48 .22:-16 .42:-10 .58:0", crest=".07:30 .2:-12 .4:-6 .58:0")
    return made
