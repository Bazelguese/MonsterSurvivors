"""Il cactus germoglio: una palla scontrosa. Quando si offende si gonfia e drizza le spine; quando ha fretta rotola. Il cactussino che ha
dietro lo ammira e rifa' tutto quello che fa lui, un attimo dopo e un po' peggio."""

import numpy as np

import rig_cactus
from rig_devil import Bloom, Rows
from rig_float import EVEN
from rig_four import TAU, act, book, gait, layers, later, rise, scaled
from rig_moves import wave
from rig_quills import snapped

ROW = {"rim1": 0, "rim2": 0, "chin": 0, "rim3": 1, "face1": 1, "face2": 1, "face3": 1, "face4": 2, "face5": 2, "mid1": 3, "mid2": 3, "mid3": 3, "top1": 3, "mid4": 4, "side1": 4, "top2": 5, "side2": 5,
       "side3": 5, "side4": 6, "top3": 6, "back1": 7}
PUP = {"pup1": 0, "pup2": 1, "pup3": 0, "pup4": 1}
FACE = {"eye_near": 1.0, "eye_far": 0.35, "mouth": 0.9, "face1": 0.7, "face2": 0.7, "face4": 0.9, "face5": 1.0, "mid1": 0.9, "mid2": 0.7, "mid4": 0.9, "mid3": 0.5, "side1": 0.6, "side2": 0.4, "side4": 0.3, "side3": 0.2}


def times(how, much):
    """La stessa cosa, piu' forte o piu' piano, comunque sia scritta."""
    return [times(h, much) for h in how] if isinstance(how, list) else scaled(how, much) if isinstance(how, str) else (lambda p: much * how(p)) if callable(how) else much * how


def swell(how):
    """Tutta la palla si gonfia."""
    return {"puff": how, "ball_lungo": how, "ball_largo": times(how, EVEN), "crown_lungo": times(how, 0.8), "crown_largo": times(how, 0.8 * EVEN)}


def flat(how):
    """Tutta la palla si schiaccia (meno: si allunga)."""
    return {"squash": how, "ball_lungo": times(how, -1.0), "ball_largo": times(how, 0.1), "crown_lungo": times(how, -0.8), "crown_largo": times(how, 0.1)}


def look(x=None, y=None):
    """La faccia scivola sulla palla: cosi' la palla si gira. x = verso il muso, y = in su."""
    out = {}
    for name, share in FACE.items():
        if x is not None:
            out[f"{name}_x"] = times(x, share)
        if y is not None:
            out[f"{name}_y"] = times(y, share)
    return out


def pup(size=None, long=None, up=None, out=None, lift=None):
    """Il germoglio: size = si gonfia, long = si allunga, up = si drizza sul gambo (gradi), out e lift = quanto si sporge (pixel)."""
    made = {}
    if size is not None:
        made |= {"pup_lungo": size, "pup_largo": times(size, EVEN)}
    if long is not None:
        made = layers(made, {"pup_lungo": long})
    if up is not None:
        made |= {"tail1_giro": times(up, 0.45), "tail2_giro": times(up, 0.55)}
    if out is not None:
        made["tail2_x"] = times(out, -1.0)
    if lift is not None:
        made["tail2_y"] = lift
    return made


def clips(r, recipe):
    made, do = book(r)
    q = Rows(recipe.THORNS, (118, 150), ROW)
    p = Rows([t for t in recipe.THORNS if t.name.startswith("pup")], (230, 166), PUP)
    b = Bloom({n: tip for n, (tip, _) in recipe.PETALS.items()}, recipe.FLOWER, 104.0)
    shout = lambda how, wide=None: {"show_mouth_lungo": times(how, 60.0), "mouth_lungo": wide or 0.0}
    tail = lambda how: {"tail": how}
    # Fermo: due respiri e, a meta', qualcosa lo infastidisce: guarda di la', si gonfia, le spine si drizzano fila per fila, sbuffa. Il germoglio guarda, ci pensa, e si gonfia anche lui; poi ci riprova da solo.
    do("fermo", 5.6, loop=True, y=wave(0.8, 0.0, 3), lid="0:0 .8:0 .86:1 .94:0 3.05:0 3.1:1 3.3:1 3.36:0 4.7:0 4.76:1 4.84:0 5.6:0", rear="0:0 1.7:0 2.1:4 2.9:5 3.2:-3 3.6:0 5.6:0",
       **layers(swell(["0:0 1.7:-.02 2.1:.09 2.9:.1 3.15:-.045 3.6:0 5.6:0", wave(0.014, 0.0, 3)]), look("0:0 .3:0 .5:-7 1.3:-7 1.55:5 2.9:6 3.5:0 5.6:0", "0:0 1.55:0 2.1:4 2.9:4 3.2:-3 3.7:0 5.6:0"), q.raised("0:0 1.75:0 2.0:.85 2.9:.75 3.1:-.15 3.4:0 5.6:0", 0.05), q.longer("0:0 1.75:0 2.0:.22 2.9:.2 3.1:0 5.6:0", 0.05), q.shaken(wave(1.6, 0.1, 3), 0.02),
                b.closed("0:0 1.7:.2 2.1:.7 2.9:.7 3.12:-.45 3.7:-.1 4.4:0 5.6:0"), b.flutter(wave(2.0, 0.2, 3), 0.1),
                pup(size="0:0 2.5:0 2.8:.16 3.4:.17 3.6:-.06 3.9:0 4.3:0 4.55:.2 4.75:.2 4.9:-.08 5.2:0 5.6:0", up=["0:0 1.2:0 1.5:14 2.4:16 2.8:6 3.6:-6 4.0:4 4.55:12 4.9:-10 5.3:0 5.6:0", wave(2.5, 0.3, 3)]), p.raised("0:0 2.6:0 2.8:.8 3.4:.8 3.6:0 4.35:0 4.55:.8 4.75:.8 4.95:0 5.6:0")))
    # Va: come un giocattolo a molla, dondola da una parte all'altra a passi corti e pestati. Il germoglio dondola al contrario.
    sway = lambda late=0.0: lambda t: np.sin(TAU * (t - late))
    made["cammina"] = gait(r, 0.8, (0.0, 0.5, 0.45), 0.6, 34.0, (12.0, 12.0), curl=(14.0, 12.0), late=0.7, y=lambda t: 3.0 + 2.6 * np.sin(TAU * (2 * t - 0.12)), roll=lambda t: 7.5 * np.tanh(2.4 * np.sin(TAU * (t - 0.05))) + 1.6 * np.sin(TAU * (4 * t)), x=lambda t: 3.0 * np.sin(TAU * (2 * t + 0.3)) + 1.5 * np.sin(TAU * (t + 0.2)),
                           **layers(flat(lambda t: 0.035 * np.cos(TAU * (2 * t - 0.1))), look(lambda t: 4.0 * sway(0.12)(t)), q.shaken(lambda t: 6.0 * sway(0.2)(t), 0.012), b.flutter(wave(5.0, 0.2, 2)), pup(up=lambda t: -16.0 * sway(0.16)(t), size=lambda t: 0.04 * np.sin(TAU * (2 * t - 0.3)))))
    # Corre: a testa bassa, ingrugnato, i piedini che mulinano; le spine pettinate indietro e il germoglio che sventola come una bandierina.
    made["corre"] = gait(r, 0.3, (0.0, 0.5, 0.42), 0.42, 30.0, (13.0, 10.0), curl=(26.0, 22.0), late=0.7, y=lambda t: 3.0 + 3.0 * np.sin(TAU * (2 * t - 0.1)), x=lambda t: 3.0 * np.sin(TAU * (t + 0.4)), roll=lambda t: 9.0 + 2.5 * np.sin(TAU * (t + 0.1)) + 2.0 * np.sin(TAU * (2 * t + 0.35)),
                         **layers(flat(lambda t: -0.03 + 0.05 * np.cos(TAU * (2 * t - 0.12))), look(3.0, -3.0), q.shaken(wave(5.0, 0.3, 2, -13.0), 0.02), b.closed(0.6), b.flutter(wave(5.0, 0.2, 2)), pup(up=wave(16.0, 0.1, 2, 6.0), out=wave(3.0, 0.3, 2, 5.0), size=-0.04)))
    # Galoppa: si chiude e rotola. Piedini raccolti, fiore chiuso, il germoglio schiacciato addosso che gira con lui; a ogni giro un sobbalzo sul fiore.
    made["galoppa"] = act(r, 0.4, None, True, roll=lambda t: 360.0 * t, tumble=1.0, front=1.0, back=1.0, y=lambda t: 5.0 + 4.0 * np.abs(np.sin(np.pi * (t + 0.35))),
                          **layers(flat(lambda t: 0.03 * np.sin(TAU * 2 * t)), q.shaken(-16.0), q.raised(0.25), b.closed(0.95), {"flower_lungo": -0.35, "flower_largo": -0.35}, pup(size=-0.2, up=wave(6.0, 0.2, 1, 8.0), out=-16.0)))
    made["galoppa"]["stride"] = 560.0
    # Colpisce: va' da papa'. Si siede sul germoglio e lo schiaccia come una molla; poi una sgroppata, il sedere per aria, e quello gli vola sopra la testa e piomba davanti. Lui gli sbuffa dietro, tutto spine. Dietro ne spunta un altro.
    do("morde", x=".12:-4 .32:-16 .38:-17 .46:20 .54:18 .7:4 .9:0", y=".12:-1 .32:-4 .38:-4 .43:12 .5:6 .58:0 .74:4 .82:0", roll=".12:-5 .32:-20 .38:-21 .44:30 .52:24 .64:-7 .78:3 .92:0", back=".38:0 .43:1 .53:1 .62:0",
       **layers(flat(".12:.03 .32:.18 .38:.2 .43:-.12 .52:0 .62:.13 .74:-.03 .88:0"), swell(".12:0 .32:-.04 .44:.1 .56:.05 .72:-.02 .86:0"), look(".32:-5 .4:-5 .47:7 .6:4 .8:0", ".32:4 .47:-6 .7:0"), q.lowered(".1:0 .3:.7 .38:.7 .42:0"), q.raised(".4:0 .46:.8 .58:.7 .75:0", 0.004), b.closed(".1:.2 .32:.8 .4:.8 .47:-.7 .6:-.4 .8:0"), shout(".42:0 .43:1 .6:1 .61:0"),
                {"pup_lungo": ".12:0 .3:-.34 .37:-.38 .4:.3 .47:.1 .485:-.3 .54:.1 .6:0 .66:-.985 .88:-.985 .96:.3 1.03:-.08 1.1:0", "pup_largo": ".12:0 .3:.3 .37:.34 .4:-.15 .47:0 .485:.25 .54:-.05 .6:0 .66:-1.38 .88:-1.38 .96:.4 1.03:-.1 1.1:0"}, pup(up=".12:-10 .32:-22 .4:20 .8:0")), lid=".3:0 .33:1 .4:1 .42:0 .62:0 .65:1 .72:0")
    # Piomba: salta, si fa palla, un giro e mezzo in aria con le spine lunghe, e viene giu' come un riccio di castagna. Schiacciato, rimbalza, e i piedini tornano fuori.
    do("piomba", y=".14:-3 .28:-8 .36:34 .48:92 .54:94 .62:58 .69:0 .76:0 .86:20 .96:0 1.06:5 1.14:0", x=".14:4 .28:-12 .4:10 .55:-2 .69:12 .8:0 .92:6 1.1:0", roll=".14:-6 .28:-16 .36:20 .69:362 .78:372 .9:352 1.02:364 1.15:360 1.4:360", tumble=".32:0 .38:1 .72:1 .84:0", front=".3:0 .36:1 .72:1 .82:0", back=".3:0 .36:1 .72:1 .82:0",
       **layers(flat(".14:.05 .28:.24 .35:-.14 .45:0 .66:-.06 .705:.3 .76:.22 .86:-.09 .97:.13 1.08:-.03 1.2:0"), q.lowered(".2:0 .3:.6 .38:0"), q.raised(".34:0 .46:.9 .8:.8 1.0:0", 0.006), q.longer(".34:0 .46:.6 .74:.7 .95:0", 0.004), b.closed(".2:.3 .34:.95 .68:.95 .74:-.8 .9:-.2 1.1:0"), pup(size=".34:0 .42:-.14 .66:-.14 .78:.12 .9:-.05 1.05:0", up=".28:-16 .4:10 .68:10 .76:44 .9:-16 1.02:12 1.2:0")), lid=".3:0 .34:1 .62:1 .64:0 .7:0 .72:1 .8:1 .84:0")
    # Soffia: si riempie d'aria fino a scoppiare, si pianta... e spara davanti le spine del muso, tutte insieme. Resta sgonfio e spelacchiato; le spine rispuntano una alla volta, plop plop plop.
    shots = ["rim2", "rim1", "rim3", "chin", "face1", "face2"]
    do("soffia", x=".1:-3 .24:-12 .34:-15 .39:-5 .46:-24 .6:-20 .8:-8 .95:0", y=".24:3 .34:4 .4:0", roll=".1:3 .24:-12 .34:-17 .385:11 .5:-4 .7:2 .9:0",
       **layers(swell(".1:-.03 .24:.17 .31:.2 .35:.25 .4:-.1 .55:-.12 .8:-.03 .98:0"), flat(".3:0 .39:.1 .5:.04 .7:0"), look(".24:5 .34:6 .4:-4 .7:0", ".24:7 .34:9 .4:-3 .7:0"), {k: v for k, v in q.raised(".08:0 .28:1.0 .4:1 .5:-.2 .7:0", 0.006).items() if k not in shots}, {f"{n}_{c}": f".34:0 .37:{v} {.66 + .05 * k:.2f}:{v} {.71 + .05 * k:.2f}:{-.3 * v:.2f} {.76 + .05 * k:.2f}:{.08 * v:.2f} {.82 + .05 * k:.2f}:0" for k, n in enumerate(shots) for c, v in (("lungo", -.985), ("largo", -1.38))},
                {"show_dart_lungo": ".375:0 .38:60 .6:60 .605:0", "show_dart_largo": ".37:-.5 .41:0 .6:0"}, b.closed(".1:.4 .3:1.0 .355:1.0 .4:-1.0 .6:-.7 .9:0"), shout(".365:0 .37:1 .56:1 .565:0"), pup(size=".24:.1 .34:.2 .42:-.1 .6:0 .72:.14 .85:0", up=".24:18 .34:24 .42:-24 .56:14 .72:-6 .9:0"), p.raised(".2:0 .34:1 .5:0")), lid=".2:0 .24:1 .355:1 .365:0 .58:0 .61:1 .78:1 .81:0")
    # Posa: si scrolla il sedere, il germoglio si stacca, gli vola sopra la testa e si pianta davanti a terra. Lui controlla. E dietro, pop, ne spunta gia' un altro.
    do("posa", roll=[".08:0 .24:0 .34:0 .42:6 .6:8 .72:-4 .9:0", ".04~.22:0:6:.05"], x=".2:-6 .28:5 .45:4 .7:-4 .9:0", y=".08:-2 .2:-6 .26:7 .34:0 .44:-2 .9:0",
       **layers(flat(".1:.06 .2:.15 .27:-.09 .36:.05 .5:.04 .68:0 .76:.1 .86:-.03 .96:0"), look(".1:-4 .22:-4 .34:6 .6:7 .78:-6 .95:0", ".1:0 .24:10 .30:8 .36:-6 .6:-6 .8:2 .95:0"), q.shaken([".04~.24:0:9:.05", ".24:0 .3:10 .4:-4 .5:0"], 0.006), b.flutter([".04~.24:0:10:.05"]), b.closed(".26:0 .34:-.6 .5:-.3 .8:0"),
                {"pup_lungo": ".1:0 .2:-.12 .26:.2 .335:.12 .355:-.4 .42:.1 .5:0 .58:-.3 .63:-.985 .74:-.985 .82:.3 .88:-.1 .95:.05 1.02:0", "pup_largo": ".1:0 .2:.1 .26:-.12 .335:-.05 .355:.3 .42:-.05 .5:0 .58:.1 .63:-1.38 .74:-1.38 .82:.42 .88:-.14 .95:.07 1.02:0"}, pup(up=".12:-10 .2:-24 .28:20 .5:0 .8:26 .9:-10 1.0:0", out=".2:6 .27:-16 .7:-16 .82:5 .95:0")), lid=".44:0 .47:1 .52:0")
    # Chiama: pesta un piede, si riempie e strilla tre volte, col fiore che si spalanca a ogni strillo. Il germoglio si allunga sul gambo e strilla con lui, sempre un po' fuori tempo.
    puffs = ".1:-.04 .26:.1 .33:.22 .42:.08 .5:.24 .6:.08 .68:.27 .84:.2 .98:-.05 1.1:.02 1.2:0"
    do("chiama", rear=".1:-4 .28:12 .33:19 .42:9 .5:20 .6:9 .68:23 .84:18 .98:-4 1.1:0", y=".1:-3 .28:0 .33:9 .42:0 .5:10 .6:0 .68:13 .84:4 .98:-3 1.1:0", front=".24:0 .3:1 .88:1 .97:0", ff_y=".04:0 .1:14 .16:0", ff_x=".04:0 .1:8 .16:6 1.0:6 1.1:0",
       **layers(swell(puffs), look(".28:3 .84:3 1.0:0", ".1:-5 .28:6 .33:10 .42:5 .5:11 .6:5 .68:12 .84:9 1.0:-2 1.15:0"), q.raised(".2:0 .33:1.0 .42:.4 .5:1.0 .6:.4 .68:1.1 .84:.8 1.0:0", 0.01), q.longer(".24:0 .33:.4 .42:.1 .5:.4 .6:.1 .68:.5 .84:.3 1.0:0", 0.01), b.closed(".1:.5 .26:.9 .33:-1.0 .42:.2 .5:-1.0 .6:.2 .68:-1.1 .84:-.8 1.05:0"),
                shout(".3:0 .305:1 .39:1 .395:0 .47:0 .475:1 .56:1 .565:0 .65:0 .655:1 .85:1 .855:0"), pup(size=".3:0 .42:.2 .5:0 .6:.22 .7:0 .78:.26 .92:0", long=".3:0 .42:.2 .5:-.05 .6:.2 .7:-.05 .78:.24 .95:0", up=".1:-6 .3:30 .42:42 .5:28 .6:44 .7:30 .78:48 .92:20 1.08:-8 1.2:0", out=".2:0 .34:12 .84:14 1.0:0", lift=".2:0 .34:10 .42:16 .5:8 .6:16 .7:8 .78:18 .92:6 1.05:0"), p.raised(".3:0 .42:1 .9:1 1.05:0")), lid=".29:0 .31:1 .39:1 .41:0 .46:0 .48:1 .56:1 .58:0 .64:0 .66:1 .82:1 .84:0")
    # Incita: due panciate di spalla al compagno, brusche: su, su. Alla terza si ferma, guarda dall'altra parte e fa finta di niente; il germoglio invece annuisce contento.
    do("incita", x=".1:-14 .2:34 .3:10 .4:-8 .55:42 .66:20 .8:4 1.3:0", y=".1:-1 .16:8 .2:3 .3:0 .4:-1 .49:12 .55:4 .66:0", roll=".1:-9 .2:15 .3:-3 .4:-11 .55:20 .68:-6 .85:-3 1.2:-2 1.4:0", front=".12:0 .15:1 .22:1 .3:0 .42:0 .46:1 .58:1 .68:0", back=".13:0 .17:1 .21:1 .3:0 .43:0 .48:1 .56:1 .68:0",
       **layers(flat(".1:.09 .16:-.05 .21:.13 .3:-.02 .4:.1 .49:-.06 .565:.16 .68:-.03 .8:0"), look(".1:0 .2:7 .35:3 .55:8 .72:0 .82:-13 1.2:-13 1.4:0", ".55:2 .8:5 1.2:5 1.4:0"), q.shaken(".1:-8 .22:14 .32:-5 .42:-8 .57:18 .7:-6 .85:0", 0.01), b.closed(".1:.4 .22:-.5 .4:.4 .57:-.8 .8:-.1 1.0:.3 1.3:0"), pup(up=[".1:-10 .25:24 .4:-8 .6:30 .78:6 1.35:0 1.5:0", ".78:0 .86:26 .94:0 1.02:26 1.1:0 1.18:26 1.28:0"], size=".78:0 .86:.1 .94:0 1.02:.1 1.1:0 1.18:.1 1.3:0")), lid=".84:0 .88:1 1.2:1 1.24:0")
    # Colpito: il colpo gli entra nella pancia e lui rotola via; torna su come un pupazzo che non sa cadere, di qua, di la', sempre meno.
    do("colpito", 0.95, x="^.05:-18 .18:-38 .34:-26 .52:-12 .7:-3 .88:0", roll="^.05:-30 .18:-54 .34:28 .5:-19 .65:11 .78:-5 .9:0", y=".05:5 .18:3 .34:3 .5:1 .6:0", tumble=".02:0 .07:1 .26:1 .36:.3 .5:0", front=".02:0 .05:1 .28:1 .42:.4 .6:0", back=".04:0 .08:1 .26:1 .42:.4 .6:0",
       **layers(flat("^.05:-.2 .12:.12 .22:-.04 .34:.06 .5:0"), {"ball_x": "^.05:-14 .13:8 .24:-3 .34:0"}, look("^.05:-8 .18:7 .34:-7 .5:5 .65:-2 .8:0"), q.lowered("^.05:.8 .3:.6 .55:0", 0.003), q.shaken("^.06:-14 .2:18 .36:-14 .52:9 .68:-4 .85:0", 0.004), b.flutter("^.06:26 .2:-18 .36:16 .52:-10 .7:0"), pup(up="^.07:46 .2:-34 .38:30 .54:-20 .7:10 .88:0", size="^.07:-.12 .25:.06 .45:0", out=".08:8 .3:0")), lid=".01:0 .02:1 .5:1 .53:0 .66:0 .69:1 .76:0", show_mouth_lungo="^.05:60 .2:60 .21:0")
    # Schiva: si lascia cadere seduto all'indietro sul germoglio, pancia e piedini in su: il colpo gli passa sopra. Il germoglio, sotto, si schiaccia, poi lo rispinge in piedi.
    do("schiva", x=".04:4 .12:-26 .19:-34 .25:-20 .31:-30 .4:-4 .48:0", roll=".04:5 .12:-54 .18:-72 .25:-44 .31:-60 .4:12 .49:0", y=".04:-3 .13:0 .4:4 .5:0", tumble=".03:0 .08:1 .32:1 .41:0", front=".02:0 .05:1 .33:1 .42:0", back=".03:0 .07:1 .3:1 .4:0", fn_y=".1:0 .18:7 .28:-2 .38:0", ff_y=".1:0 .2:-4 .28:6 .38:0",
       **layers(flat(".04:.08 .14:.12 .28:.13 .39:-.08 .48:.04 .53:0"), look(".13:4 .28:4 .42:0", ".13:7 .28:7 .42:0"), q.lowered(".04:0 .12:.9 .28:.9 .4:0", 0.003), b.closed(".1:.6 .28:.6 .42:-.4 .52:0"), {"pup_lungo": ".1:0 .18:-.34 .28:-.36 .36:.2 .46:0", "pup_largo": ".1:0 .18:.2 .28:.22 .36:-.1 .46:0"}, pup(up=".1:20 .2:40 .28:40 .4:-14 .5:0")), lid=".08:0 .1:1 .24:1 .27:0")
    # Balza: rimbalza indietro come una palla di gomma: un salto lungo, uno corto, uno cortissimo. Il germoglio ci sta sopra a molla.
    do("balza", y="0:-2 .05:4 .16:46 .24:50 .34:26 .42:0 .5:13 .565:0 .61:4 .65:0", x="0:6 .16:2 .42:-7 .5:-2 .6:0", roll="0:-8 .1:-18 .24:4 .36:12 .42:6 .47:-7 .55:4 .63:0", tumble="0:0 .08:.8 .34:.8 .42:0", front="0:0 .03:0 .06:1 .38:1 .43:0 .46:1 .53:1 .57:0", back="0:0 .03:0 .06:1 .38:1 .43:0 .46:1 .53:1 .57:0",
       **layers(flat("0:.24 .06:-.16 .18:-.04 .3:-.05 .4:-.1 .435:.22 .5:-.07 .57:.1 .63:-.02 .69:0"), q.shaken("0:0 .1:-14 .26:10 .43:20 .52:-8 .6:6 .69:0", 0.006), b.closed("0:.5 .12:.7 .3:-.3 .43:-.7 .52:.2 .6:-.2 .69:0"), pup(up="0:-10 .1:30 .24:-24 .36:-30 .44:34 .53:-14 .6:12 .69:0", size="0:-.1 .2:.06 .43:-.12 .52:.05 .65:0"), look(None, "0:-3 .15:5 .3:-5 .43:-6 .5:2 .6:0")), lid="0:0 .4:0 .42:1 .47:0")
    # Cade: barcolla, gonfio per finta... e si rovescia: rotola all'indietro, dondola sulla schiena, resta coi piedini per aria. Il germoglio si stacca, rotola e si ferma li' accanto.
    do("cade", x=".12:6 .24:-4 .4:-20 .6:-16 .8:-6 1.0:-8", roll=".12:9 .24:-10 .36:-60 .5:-140 .62:-172 .74:-126 .85:-156 .94:-141 1.0:-145", y=".12:0 .24:2 .4:4 .6:0 1.0:0", tumble=".22:0 .32:1 1.0:1", front=".2:0 .27:1 1.0:1", back=".26:0 .34:1 1.0:1",
       fn_x=".5:0 .62:-8 .74:10 .86:3 1.0:5", fn_y=".5:0 .66:6 .8:-10 1.0:-9", fn_g=".5:0 .7:34 1.0:30", ff_x=".5:0 .64:8 .78:-6 .9:-9 1.0:-9", ff_y=".5:0 .68:-4 .84:-12 1.0:-11", ff_g=".5:0 .72:-30 1.0:-26", hn_y=".5:0 .7:8 .84:-6 1.0:-5", hn_x=".5:0 .7:-8 .84:-3 1.0:-3", hn_g=".5:0 .74:-34 1.0:-28",
       **layers(swell(".12:.08 .22:.12 .32:-.02 1.0:-.03"), flat(".5:0 .62:.14 .74:.05 .84:.12 1.0:.12"), look(".12:4 .24:-6 .5:0 1.0:0", ".5:0 .62:-6 1.0:-4"), q.raised(".08:0 .18:.8 .28:0", 0.01), q.lowered(".3:0 .5:.6 .64:1.0 1.0:.95", 0.004), q.shaken(".4:0 .62:14 .76:-8 .9:0", 0.006), b.closed(".1:.6 .3:.2 .56:-1.1 .7:-.8 1.0:-1.0"), b.flutter(".6:0 .76:10 1.0:8"), {"flower_giro": ".5:0 .66:26 .8:18 1.0:22", "flower_lungo": ".5:0 .7:-.22 1.0:-.2"},
                pup(size=".2:0 .3:-.05 .56:-.1 .62:.05 1.0:-.06"), p.lowered(".5:0 .7:.8 1.0:.8")), lid=".2:0 .22:1 .28:1 .3:0 .44:0 .46:1 1.0:1", show_mouth_lungo=".26:0 .27:60 .5:60 .51:0", mouth_lungo=".5:0 .6:-.3 1.0:-.3")
    end = made["cade"]["tracks"]
    keep = {"tracks": {k: v for k, v in end.items() if k.split(".")[0] in ROW or k.split(".")[0] in PUP or k.split(".")[0] in b.turn or k.startswith(("flower", "mouth"))}}
    # Si rialza: dondola sulla schiena, sempre di piu', finche' non torna su. Si volta: il germoglio? Quello arriva a balzelli e si riattacca da solo. Lui sbuffa: era ora.
    made["si_rialza"] = rise(r, keep, 1.6, (0.56, 0.9), x="0:-8 .7:-8 .86:4 1.05:0", roll="0:-145 .1:-145 .2:-168 .32:-118 .45:-182 .58:-112 .68:-60 .8:14 .9:-9 1.0:3 1.1:0", y="0:0 .66:0 .74:14 .84:0", tumble="0:1 .66:1 .78:0", front="0:1 .7:1 .8:0", back="0:1 .64:1 .74:0",
        fn_x="0:5 .2:-8 .32:12 .45:-10 .6:0 .8:0", fn_y="0:-9 .5:-6 .66:0", fn_g="0:30 .5:14 .7:0", ff_x="0:-9 .24:6 .36:-10 .5:6 .66:0", ff_y="0:-11 .5:-8 .66:0", ff_g="0:-26 .5:-10 .7:0", hn_x="0:-3 .3:8 .45:-6 .64:0", hn_y="0:-5 .5:-4 .64:0", hn_g="0:-28 .5:-14 .68:0",
        **layers(swell("0:-.03 .5:-.03 .8:.02 1.2:0 1.34:.08 1.46:-.03 1.56:0"), flat("0:.12 .5:.08 .7:-.06 .82:.16 .92:-.04 1.02:0"), look("0:0 .84:0 .96:-14 1.2:-14 1.34:0", "0:-4 .6:0 1.0:-3 1.3:3 1.5:0"), q.raised("1.0:0 1.3:.5 1.42:-.1 1.55:0", 0.012), b.closed("1.2:0 1.36:.5 1.48:-.5 1.58:0"), pup(size="0:-.06 .5:-.06 .72:.05 .8:-.08 .92:.05 1.0:-.08 1.1:.04 1.18:.16 1.3:-.06 1.4:0", up="1.12:0 1.2:24 1.32:-14 1.46:0")), lid="0:1 .34:1 .37:0 .66:0 .68:1 .76:1 .79:0 1.34:0 1.37:1 1.46:1 1.49:0")
    # Stanco: un pallone bucato. Largo e basso, sbuffa; il germoglio gli penzola dietro quasi a terra e ogni tanto prova a tirarsi su.
    do("stanco", 3.2, loop=True, x="0:0 .9:-1 1.3:-5 1.6:3 2.2:4 3.2:0", y="0:0 .9:0 1.1:3 1.35:3 1.5:-1 3.2:0", roll="0:5 .8:6 1.2:0 1.5:8 2.4:7 3.2:5", **layers(flat(lambda t: 0.27 + 0.045 * np.sin(TAU * (2 * t))), swell(lambda t: -0.02 + 0.02 * np.sin(TAU * (2 * t + 0.1))), look(2.0, wave(2.0, 0.1, 2, -8.0)), q.lowered(0.75), q.shaken(wave(4.0, 0.2, 2), 0.02), b.closed(wave(0.1, 0.1, 2, -1.05)), {"flower_giro": wave(3.0, 0.2, 2, 14.0)}, pup(up=["0:-42 1.3:-44 1.7:-14 1.95:-16 2.15:-52 2.35:-38 3.2:-42", wave(3.0, 0.2, 2)], size=-0.05), p.lowered(0.6)),
       lid="0:1 .9:1 .93:0 1.5:0 1.54:1 3.2:1", show_mouth_lungo="0:0 .95:0 .96:60 1.45:60 1.46:0 3.2:0", hn_x=-6.0, ff_x=8.0)
    # Impaurito: si fa piccolo, una palla tutta spine dritte, e trema. Il germoglio si e' nascosto dietro di lui: spunta solo un pezzetto.
    shiver = lambda size, late=0.0: lambda t: size * np.sin(TAU * 12 * t + late)
    do("teme", 1.0, loop=True, x=lambda t: -9.0 + shiver(1.1)(t), y=0.0, roll=lambda t: -5.0 + shiver(0.8, 1.0)(t), fn_x=-7.0, ff_x=-14.0, hn_x=12.0, **layers(swell(-0.09), flat(0.09), look(-6.0, -6.0), q.raised(lambda t: 1.0 + 0.06 * np.sin(TAU * 11 * t), 0.0), q.longer(0.3), b.closed(1.05), {"flower_lungo": -0.2, "flower_largo": -0.2}, pup(size=-0.16, up=shiver(3.0, 2.0), out=-24.0)), lid="0:0 .5:0 .53:1 .62:0 1.0:0")
    # Pronto: basso e gonfio, le spine a mezz'asta che ondeggiano, gratta a terra col piede. Il germoglio gli si sporge sopra la spalla per vedere.
    do("pronto", 1.2, loop=True, x="0:4 .2:5 .28:-1 .4:7 .52:-1 .64:7 .74:1 .84:9 1.2:4", y="0:0 .28:2 .4:0 .52:2 .64:0 .74:2 .84:-1 1.2:0", roll="0:7 .2:8 .28:3 .42:10 .52:4 .66:10 .75:6 .86:12 1.2:7", ff_x="0:4 .2:4 .32:20 .44:-6 .56:20 .68:-6 .8:4 1.2:4", ff_y="0:0 .2:0 .28:11 .36:0 .44:0 .5:11 .58:0 .68:0 .74:8 .8:0 1.2:0", **layers(flat(wave(0.02, 0.0, 2, 0.06)), swell(wave(0.02, 0.2, 2, 0.05)), look(5.0, wave(1.5, 0.0, 1, -1.0)), q.raised(wave(0.15, 0.0, 2, 0.6), 0.05), q.longer(wave(0.06, 0.0, 2, 0.16), 0.05), b.closed(0.75), pup(up=wave(7.0, 0.1, 1, 38.0), out=8.0, lift=wave(4.0, 0.2, 2, 14.0)), p.raised(0.6)))
    # Contento: non vuole farlo vedere. Sta li' ingrugnato... ma il fiore gli si apre da solo, e gli scappa un saltello. Il germoglio fa le capriole sul gambo.
    do("esulta", y=".08:-1 .2:26 .32:0 .4:13 .5:0", front=".08:0 .12:1 .28:1 .32:0 .35:1 .47:1 .5:0", back=".08:0 .12:1 .28:1 .32:0 .35:1 .47:1 .5:0", tumble=".1:0 .15:.6 .28:.6 .32:0", roll=".08:4 .2:-10 .32:5 .42:9 .52:-2 .62:0",
       **layers(flat(".08:.16 .16:-.12 .28:-.03 .335:.17 .41:-.06 .51:.1 .6:0"), look(".1:-6 .25:-11 .45:-9 .62:0", ".08:-3 .2:6 .33:-4 .42:4 .6:0"), b.closed(".04:.5 .1:.6 .18:-1.2 .4:-1.0 .62:0"), b.flutter([".18~.5:0:7:.05"]), q.shaken(".1:-7 .22:10 .34:-12 .44:7 .56:0", 0.006), pup(size=".08:-.1 .2:.2 .32:0 .42:.2 .56:0", up=".08:-14 .2:46 .32:4 .42:50 .54:-6 .64:0", lift=".1:0 .2:14 .32:0 .42:14 .54:0", out=".1:0 .2:9 .5:9 .62:0"), {"pup_giro": ".14:0 .5:-360 .66:-360"}), lid=".12:0 .15:1 .5:1 .53:0")
    # Vinto: lancia in aria il germoglio con un colpo di sedere, si gonfia piu' che puo', e lo riprende al volo proprio dove stava. Neanche si volta: sapeva gia'.
    do("trionfa", y=".1:-2 .2:12 .3:0 .9:0", roll=[".1:-12 .2:20 .32:-6 .5:-8 .76:-9 .84:-4 .92:4 1.02:0"], x=".1:3 .2:-4 .4:0", back=".12:0 .16:1 .24:1 .3:0", front=".5:0 .56:0 .6:.0",
       **layers(flat(".1:.17 .19:-.1 .3:.05 .42:0 .84:0 .88:.12 .97:-.03 1.08:0"), swell(".26:0 .44:.18 .52:.24 .78:.24 .86:.1 1.0:0"), look(".4:0 .52:6 .8:6 1.0:0", ".3:0 .48:9 .8:9 1.0:0"), q.raised(".28:0 .42:1.0 .8:1.0 .95:0", 0.012), q.longer(".28:0 .42:.45 .8:.45 .95:0", 0.012), b.closed(".1:.6 .3:.7 .46:-1.2 .8:-1.1 1.08:0"), b.flutter([".5~.8:0:6:.05"]), pup(up=".1:-36 .19:34 .3:0 .84:0 .88:-34 .97:16 1.08:0", size=".2:.1 .5:.2 .84:.1 .885:-.18 .96:.08 1.06:0", out=".22:0 .28:-14 .8:-14 .85:0")), lid=".4:0 .44:1 .82:1 .86:0")
    # Sussulta: tutte le spine su in un colpo e un salto sul posto, rigido; il germoglio sparisce dietro e poi rispunta piano.
    do("sussulta", y="^.05:20 .13:0", x="^.05:-7 .3:-7 .54:0", front=".01:0 .03:1 .1:1 .13:0", back=".01:0 .03:1 .1:1 .13:0", roll="^.05:-10 .14:3 .3:-2 .5:0", **layers(flat("^.05:-.14 .15:.13 .26:0"), swell("^.06:.1 .3:.06 .54:0"), look("^.05:-6 .3:-5 .54:0", "^.05:7 .2:2 .54:0"), q.raised("^.055:1.2 .3:.9 .56:0", 0.0), q.longer("^.055:.8 .16:.45 .34:.35 .56:0", 0.0), b.closed("^.055:1.1 .32:.9 .56:0"), pup(size="^.06:-.2 .3:-.16 .54:0", out="^.07:-30 .3:-28 .54:0", up="^.06:20 .3:6 .54:0")), eye_near_lungo="^.05:.3 .3:.22 .5:0", eye_near_largo="^.05:.42 .3:.3 .5:0", eye_far_lungo="^.05:.2 .3:.15 .5:0", lid=".36:0 .39:1 .46:0", show_mouth_lungo="^.05:60 .16:60 .17:0")
    # Le spine che partono: volano dritte davanti, grandi, spariscono e rispuntano una alla volta.
    rig_cactus.inside(made, recipe, "galoppa", "flower", 26.0, (118, 140))
    rig_cactus.inside(made, recipe, "piomba", "flower", ".34:0 .42:20 .64:20 .74:0", (118, 140))
    for foot in ("fn", "ff", "hn"):
        rig_cactus.inside(made, recipe, "galoppa", foot, 16.0, (118, 140))
    # Dove il germoglio resta attaccato conta anche lui, quando si guarda chi tocca terra.
    alone = ("morde", "posa", "cade", "si_rialza", "trionfa")
    rig_cactus.grounded({k: v for k, v in made.items() if k not in alone}, recipe, recipe.EDGES, 1.0, {"galoppa": "0:0 .4:0"}, 2.0)
    made["galoppa"]["tracks"]["body.y"] = made["galoppa"]["tracks"]["body.y"] + 7.0
    for foot in ("fn", "ff", "hn"):
        made["galoppa"]["tracks"][f"{foot}.y"] = made["galoppa"]["tracks"][f"{foot}.y"] + 7.0
    body = {k: v for k, v in recipe.EDGES.items() if not k.startswith("pup")}
    rig_cactus.grounded({k: made[k] for k in alone}, recipe, body, 1.0, {"cade": "0:0 .5:0 .64:1 1.0:1", "si_rialza": "0:1 .5:1 .7:0 1.6:0"}, 6.0)
    thrown(made, recipe)
    return snapped(made, half=False)


def thrown(made, recipe):
    """Il germoglio che si stacca: lo tira addosso a qualcuno, lo semina, gli cade accanto, lo lancia in aria."""
    rig_cactus.flown(made, recipe, "morde", "pup", ".375:0 .4:1 .67:1 .68:0", ".375:-104 .4:-60 .43:40 .47:122 .54:150 .6:172 .67:190", ".375:90 .4:190 .43:216 .47:44 .5:36 .55:74 .61:36 .67:36", ".375:0 .47:330 .6:460 .67:500")
    rig_cactus.flown(made, recipe, "soffia", "show_dart", "0:1 1.1:1", ".375:78 .42:104 .5:132 .6:170", ".3:112 .6:110", "0:0")
    rig_cactus.flown(made, recipe, "posa", "pup", ".2:0 .235:1 .64:1 .65:0", ".2:-102 .29:20 .345:124 .7:124", ".2:96 .27:236 .345:34 .42:26 .5:28 .62:12 .7:12", ".2:0 .345:300 .42:362 .7:360")
    rig_cactus.flown(made, recipe, "cade", "pup", ".26:0 .34:1 1.0:1", ".26:-104 .4:-150 .52:-142 .7:-133 .84:-137 1.0:-136", ".26:92 .34:88 .46:34 .52:44 .6:35 1.0:35", ".26:0 .46:-70 .7:-150 .84:-134 1.0:-138")
    rig_cactus.flown(made, recipe, "si_rialza", "pup", "0:1 1.08:1 1.17:0", "0:-136 .5:-136 .64:-134 .8:-140 1.0:-128 1.17:-110", "0:35 .5:35 .58:35 .68:54 .78:35 .86:35 .94:56 1.02:31 1.05:31 1.13:92 1.17:88", "0:-138 .5:-138 .68:-60 .8:-20 .95:0 1.17:0")
    rig_cactus.flown(made, recipe, "trionfa", "pup", ".17:0 .21:1 .82:1 .87:0", ".17:-104 .5:-96 .85:-104", ".17:86 .3:210 .5:282 .7:212 .87:88", ".17:0 .46:-230 .8:0")
