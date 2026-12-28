"""Gigliofuso: un'armatura che vola, e sopra ci cresce un fiore di fuoco. E' pesante e solenne: le elitre stanno alte e ferme,
frullano solo le ali roventi, e il corpo ci pende sotto con le zampe a penzoloni. Il giglio e' il suo respiro: si chiude in
bocciolo quando prende forza, sboccia quando la da' via. Il cuore batte sempre. Se si spegne, il fiore appassisce per ultimo."""

import numpy as np

from rig_float import afloat, stride
from rig_four import RATE, TAU, book, curve, later, rise, scaled
from rig_moves import wave
from rig_worm import flicker

SPLAY = {"l1": -1.0, "l2": -0.7, "l3": -0.2, "l4": -0.4, "l5": 0.7, "l6": 1.0}      # da che parte si apre ogni zampa

SHARE = {"l1": 0.15, "l2": 0.45, "l3": 0.6}


def shells(how, late=0.015):
    """Le elitre: + = si alzano, - = si chiudono sulla schiena."""
    if isinstance(how, str):
        return {"er": how, "el": scaled(later(how, late), -0.9)}
    return {"er": how, "el": (lambda p: -0.9 * how(p)) if callable(how) else -0.9 * how}


def lily(how):
    """Il giglio: + = sboccia, - = si chiude in bocciolo."""
    k = lambda much: scaled(how, much) if isinstance(how, str) else (lambda p: much * how(p)) if callable(how) else much * how
    return {"crest_largo": k(0.3), "crest_lungo": k(0.12), "tip_lungo": k(0.35)}


def legs(how, lag=0.02, open_=0.0):
    """Le zampe che pendono: how = tutte insieme (+ = indietro), una dopo l'altra; open_ = quanto si aprono a raggiera."""
    made = {}
    for k, (name, side) in enumerate(SPLAY.items()):
        text = later(how, lag * k) if isinstance(how, str) else (lambda p, d=0.05 * k: how(p - d)) if callable(how) else how
        half = scaled(text, 0.6) if isinstance(text, str) else (lambda p, t=text: 0.6 * t(p - 0.05)) if callable(text) else 0.6 * text
        if name in SHARE:      # le prime tre hanno la coscia gia' in avanti: vanno indietro con la punta, se no penzolano staccate sotto il petto
            half, text = scaled(text, 0.8) if isinstance(text, str) else (lambda p, t=text: 0.8 * t(p - 0.05)) if callable(text) else 0.8 * text, scaled(text, SHARE[name]) if isinstance(text, str) else (lambda p, t=text, k=SHARE[name]: k * t(p)) if callable(text) else SHARE[name] * text
        made[f"{name}a"] = [text, scaled(open_, side) if isinstance(open_, str) else open_ * side]
        made[f"{name}b"] = [half, scaled(open_, -0.75 * side) if isinstance(open_, str) else -0.75 * open_ * side]
    return made


FLAT = {"l1": (-14, -78), "l2": (-44, -48), "l3": (-38, -46), "l4": (-58, -28), "l5": (32, 44), "l6": (4, 62)}      # coscia e punta di ogni zampa stesa per terra


def fold(much, how):
    """Le zampe che cedono: much = quanto sono stese ai lati (0-1); how = il dondolio di prima."""
    made = legs(how, 0.01)
    for name, (thigh, shin) in FLAT.items():
        made[f"{name}a"].append(scaled(much, thigh))
        made[f"{name}b"].append(scaled(much, shin))
    return made


def buzz(made, power):
    """Le quattro ali di fuoco frullano; power = {momento: quanto}, "" per gli altri. Senza forza si abbassano e si accorciano."""
    for title, clip in made.items():
        t, s = clip["tracks"], clip["seconds"]
        how = curve(s, power.get(title, power[""]))
        at = np.arange(len(how)) / RATE
        beats = max(round(11 * s), 1) / s
        for name, much, side, late in (("fr1", 22, 1, 0.0), ("fr2", 19, 1, 0.35), ("fl1", 22, -1, 0.1), ("fl2", 19, -1, 0.45)):
            t[f"{name}.giro"] = t.get(f"{name}.giro", 0.0) + side * (much * how * np.sin(TAU * (beats * at - late)) - 26.0 * np.clip(1 - how, 0, 1))
            t[f"{name}.lungo"] = 0.12 * (how - 1) - 0.4 * np.clip(0.6 - how, 0, 1)
            t[f"{name}.largo"] = -0.6 * np.clip(0.6 - how, 0, 1)
    return made


def heart(made, faster):
    """Il cuore: due colpi e una pausa. faster = {momento: battiti al secondo}."""
    for title, clip in made.items():
        s = clip["seconds"]
        n = len(clip["tracks"]["body.y"])
        p = np.linspace(0, 1, n) * max(round(s * faster.get(title, 1.1)), 1) % 1.0
        beat = 0.2 * np.exp(-((p - 0.15) / 0.07) ** 2) + 0.12 * np.exp(-((p - 0.38) / 0.07) ** 2)
        u = np.linspace(0, 1, n)
        live = 1 - np.clip((u - 0.3) / 0.5, 0, 1) if title == "cade" else np.clip((u - 0.08) / 0.3, 0, 1) if title == "si_rialza" else np.ones(n)
        for channel in ("core.lungo", "core.largo"):
            clip["tracks"][channel] = beat * np.maximum(live, 0.35) - 0.4 * (1 - live)
    return made


def clips(r):
    made, do = book(r)
    # Fermo: pende dalle sue ali come una campana. Il giglio si chiude, piano, un petalo sull'altro; e risboccia.
    do("fermo", 5.2, loop=True, y=wave(3.5, 0.0, 2), roll=wave(1.5, 0.2, 1), head="0:0 1.6:5 2.6:6 3.0:-5 4.0:-3 4.8:0", **lily("0:.2 1.6:-1.0 2.6:-1.1 3.0:.9 3.4:.6 4.4:.3"), **shells("0:0 1.6:-5 2.6:-6 3.0:6 3.8:2 4.6:0"), **legs(wave(6.0, 0.0, 2)), crest="0:0 1.6:3 2.6:3 3.0:-4 4.0:0", lid="1.6:0 1.9:.6 2.7:.6 2.9:0")
    # Va: un volo grosso, da calabrone: il muso basso, il corpo che oscilla, le zampe in coda. Al galoppo il fiore e' una scia.
    do("cammina", 1.4, loop=True, y=wave(4.0, 0.0, 1), roll=wave(2.5, 0.25, 1, 5.0), head=wave(-2.0, 0.3, 1, -3.0), **shells(wave(2.5, 0.0, 1, 2.0)), **legs(wave(5.0, 0.0, 1, 14.0)), crest=wave(3.0, 0.4, 1, -8.0), tip=-6.0)
    do("corre", 0.8, loop=True, y=wave(3.0, 0.0, 1), roll=wave(2.0, 0.25, 1, 13.0), head=-8.0, **shells(wave(2.0, 0.0, 1, -4.0)), **legs(wave(4.0, 0.0, 1, 30.0)), crest=wave(3.0, 0.4, 1, -22.0), tip=wave(4.0, 0.6, 1, -14.0), crest_largo=-0.1)
    do("galoppa", 0.5, loop=True, y=wave(2.0, 0.0, 1), x=3.0, roll=wave(1.5, 0.25, 1, 19.0), head=-12.0, **shells(-12.0), **legs(wave(3.0, 0.0, 1, 44.0)), crest=wave(3.0, 0.4, 1, -34.0), tip=wave(5.0, 0.6, 1, -20.0), crest_largo=-0.22, crest_lungo=0.12, lid=0.3)
    # Colpisce: una carica di corna: si raccoglie (bocciolo, elitre giu'), entra basso, e solleva. Il fiore si apre sul colpo.
    do("morde", x=".12:-3 .34:-15 .41:-16 .46:16 .62:13 1.04:0", y=".34:4 .41:3 .465:-7 .58:12 .72:9 1.0:0", roll=".34:12 .41:14 .465:10 .57:-20 .72:-12 .92:3 1.05:0", head=".34:12 .41:14 .465:8 .56:-14 .75:-6 1.0:0", **shells(".34:-16 .41:-20 .48:8 .6:14 .85:0"), **lily(".34:-1.0 .41:-1.2 .48:.6 .58:1.2 .8:.3 1.05:0"), crest=".34:8 .41:10 .47:-26 .58:14 .8:-3 1.0:0", tip=".41:6 .48:-24 .6:16 .85:0", **legs(".34:-12 .41:-14 .48:30 .62:-10 .9:0"), lid=".34:.4 .44:.4 .47:.8 .6:0")
    # Piomba: su, chiude tutto: corazza, ali, fiore. Una palla di metallo che viene giu'. E dove tocca, sboccia.
    do("piomba", y=".12:-6 .34:20 .5:31 .56:30 .67:-14 .74:-9 .92:-12 1.1:7 1.3:0", x=".34:-3 .67:9 .92:7 1.2:0", roll=".34:-10 .5:0 .62:20 .67:4 .8:0 1.1:-4 1.3:0", head=".34:-6 .5:12 .64:14 .69:-8 .9:0", squash=".66:0 .69:.09 .76:.02 .92:0", **shells(".12:-6 .3:12 .5:-26 .64:-30 .69:16 .8:8 1.05:3 1.3:0"), **lily(".34:-.4 .5:-1.4 .65:-1.5 .7:2.0 .8:1.3 .95:1.1 1.3:0"), crest=".5:4 .64:-14 .7:4 .9:0", tip=".64:-18 .72:8 .95:0", **legs(".34:16 .5:-6 .62:-14 .8:0", 0.0, ".5:-14 .62:-12 .69:34 .8:26 .95:22 1.12:-6 1.3:0"), lid=".45:.5 .62:.6 .68:1 .84:.2 1.0:0")
    # Soffia: il giglio si china in avanti sopra la sua testa e soffia lui: una lingua di fuoco lunga.
    do("soffia", rear=".22:-3 .3:-4 .37:-6 .58:-5 .85:0", x=".3:4 .37:-6 .58:-9 .92:0", y=".22:-5 .3:-6 .37:2 .58:1 .9:0", head=".22:8 .3:10 .37:18 .58:16 .82:0", crest=".22:-14 .31:-18 .37:42 .58:38 .8:-4 .95:0", tip=".22:-12 .31:-16 .37:26 .58:22 .8:-6 .95:0", crest_largo=".22:-.24 .31:-.3 .37:.12 .58:.06 .8:0", crest_lungo=".22:-.05 .31:-.08 .38:.3 .58:.22 .8:0", tip_lungo=[".31:-.2 .38:1.0 .58:.8 .75:0", ".38~.58:0:.14:.03"], **shells(".22:-8 .31:-10 .37:12 .58:9 .85:0"), **legs(".22:-8 .38:22 .58:16 .9:0"), lid=".22:.6 .32:.7 .37:0")
    # Posa: scende e ci si appoggia: le zampe toccano una alla volta, le ali tacciono; cova; riparte.
    do("posa", y=".14:5 .34:-15 .42:-13 .62:-15 .9:7 1.08:0", squash=".34:0 .38:.05 .48:.02 .62:.03 .75:0", roll=".34:2 .62:2 .85:-4 1.05:0", head=".34:12 .62:14 .85:-3 1.0:0", **shells(".14:5 .4:-18 .62:-18 .74:10 .95:0"), **lily(".34:-.6 .5:-1.2 .62:-1.2 .74:1.0 1.05:0"), **legs(".14:-6 .34:0", 0.0, ".34:22 .62:24 .8:-8 1.05:0"), lid=".34:.5 .6:.6 .7:0")
    # Chiama: il fiore si apre tutto, lentissimo, fino in fondo, e la fiamma in mezzo sale alta. Resta cosi'.
    do("chiama", y=".12:-5 .3:4 .86:12 1.06:-3 1.2:0", roll=".12:5 .3:-7 .86:-10 1.06:3 1.2:0", head=".12:9 .3:-8 .86:-12 1.05:4 1.2:0", **lily(".12:-1.2 .22:-1.2 .5:1.2 .86:2.1 1.0:.6 1.2:0"), tip_y=".22:0 .5:3 .86:8 1.05:0", **shells(".12:-12 .3:8 .86:16 1.05:-3 1.2:0"), crest=".12:5 .5:0 .86:0", tip=".5~.86:0:4:.05", **legs(".12:8 .3:-6 .86:-10 1.1:0", 0.02, ".12:-8 .5:12 .86:18 1.1:0"), lid=".12:.7 .24:.7 .34:0")
    # Incita: batte le elitre come due scudi: tac, tac; e poi il fiore, aperto, a tutti.
    do("incita", **shells(".18:12 .26:-24 .36:12 .44:-24 .54:-10 .84:-14 .94:18 1.15:10 1.36:0", 0.0), y=".2:3 .27:-4 .37:3 .45:-4 .84:-7 .96:12 1.15:6 1.38:0", roll=".27:3 .37:-3 .45:3 .84:7 .96:-12 1.15:-6 1.38:0", head=".18:-4 .27:7 .37:-4 .45:7 .84:10 .96:-12 1.2:-4 1.38:0", **lily(".18:.3 .27:-.7 .37:.3 .45:-.7 .84:-1.3 .95:1.8 1.15:1.0 1.38:0"), crest=".27:6 .37:-4 .45:6 .84:6 .96:-10 1.2:0", **legs(".2:-5 .28:7 .38:-5 .46:7 .84:-10 .98:16 1.3:0"), lid=".24:0 .27:.7 .34:0 .42:0 .45:.7 .55:0 .84:.6 .92:0")
    # Colpito: le elitre si chiudono di colpo, da sole, come uno scudo. TUNG. Oscilla come una campana; poi si riaprono.
    do("colpito", 1.05, x=".07:-9 .26:-5 .7:0", roll=".07:-10 .22:8 .38:-6 .54:3 .7:0", y=".07:-6 .26:-7 .5:0", **shells("^.05:-26 .3:-24 .52:4 .7:0", 0.0), head=".07:8 .3:10 .5:0", **lily("^.06:-1.2 .3:-1.0 .54:.5 .75:0"), crest=".07:-14 .22:10 .4:-6 .6:0", tip=".08:-16 .24:12 .42:0", **legs(".07:-20 .22:16 .38:-10 .54:5 .7:0", 0.01), lid=".04:1 .3:.8 .44:0")
    # Schiva: troppo pesante per saltare: si lascia cadere di fianco e le ali lo riprendono.
    do("schiva", y=".04:4 .14:-14 .28:-3 .38:3 .5:0", x=".04:2 .15:-20 .3:-14 .52:0", roll=".05:4 .15:-17 .3:5 .5:0", head=".15:12 .3:-3 .48:0", **shells(".06:10 .15:-14 .28:10 .5:0"), **lily(".14:-.9 .3:.6 .5:0"), crest=".14:26 .28:-8 .48:0", tip=".15:20 .3:-8 .5:0", **legs(".14:-26 .28:14 .5:0", 0.012), lid=".08:.6 .26:.3 .38:0")
    do("balza", y="0:-10 .12:13 .26:22 .36:8 .44:-10 .54:3 .64:0", squash=".42:0 .46:.06 .56:0", roll="0:5 .14:-7 .3:4 .44:2 .6:0", **shells("0:-10 .12:14 .3:-4 .44:12 .6:0"), **lily("0:-.8 .14:.7 .3:-.3 .45:.9 .62:0"), crest="0:4 .14:-12 .3:4 .45:8 .6:0", **legs("0:0 .14:22 .32:-10 .46:0", 0.012, "0:14 .12:-10 .3:-4 .43:22 .58:0"), lid=".4:0 .45:.8 .54:0")
    # Cade: le ali tossiscono e si spengono; il peso lo tira giu'; le zampe toccano, cedono, e gli si aprono ai lati: la corazza picchia
    # per terra di pancia. Le elitre calano come un coperchio. Il giglio, ultimo, si piega.
    do("cade", y=".07:5 .16:-2 .22:3 .4:-20 .46:-17 .57:-41 .64:-37 .72:-46 1.0:-46", x=".07:-6 .3:-3 1.0:-3", roll=".07:-10 .16:8 .24:-7 .4:6 .5:-4 .58:2 .68:0 1.0:0", squash=".39:0 .43:.06 .5:.0 .58:.13 .66:.02 .74:.05 1.0:.05", head=".07:-9 .24:6 .42:12 .5:0 .6:18 .68:10 .8:15 1.0:14", **shells(".07:14 .22:8 .4:22 .56:12 .62:-10 .72:-16 .8:-11 1.0:-14"), crest_largo=".1:0 .4:.1 .6:-.05 .92:-.42 1.0:-.42", crest_lungo=".5:0 .6:-.1 .7:.04 .92:-.12 1.0:-.12", tip_lungo=".07:-.3 .15:.1 .3:-.4 .5:-.2 .92:-.6 1.0:-.6", crest=".07:-8 .24:8 .42:-12 .58:16 .7:-4 .82:-36 .92:-62 1.0:-58", tip=".08:-10 .42:-16 .6:14 .94:-14 1.0:-12", **fold(".44:0 .56:1 .64:1 .72:1 1.0:1", ".07:-12 .2:12 .36:-6 .46:0"), lid=".05:1 .14:.2 .3:.4 .42:1 .52:.5 .74:1 1.0:1")
    # Si rialza: un battito. Un altro. La brace sale nel gambo e il fiore si raddrizza prima di lui; poi le ali prendono, e lo sollevano a fatica.
    made["si_rialza"] = rise(r, made["cade"], 1.6, (0.7, 1.12), crest=".12:0 .5:34 .64:42 .8:24 1.05:4 1.3:0", tip=".12:0 .55:26 .7:32 .9:14 1.2:0", **lily(".4:0 .7:.4 .92:-.6 1.06:1.6 1.3:.5 1.5:0"), y=".22:0 .26:1.5 .32:0 .5:0 .54:2 .6:0 .8:3 1.0:6 1.14:8 1.32:-2 1.5:0", head=".5:0 .66:-9 .9:-6 1.1:-8 1.35:0", **shells(".5:0 .74:9 .9:4 1.06:26 1.25:4 1.45:0"), roll=".78:0 .92:4 1.08:-7 1.25:3 1.45:0", lid=".24:0 .28:-.4 .36:0 .54:0 .6:-1 .7:-.8 1.1:0")
    # Stanco: basso, il fiore quasi chiuso, il volo che cede e riprende. Impaurito: tutto chiuso, un elmo. Pronto: aperto e rovente.
    do("stanco", 2.8, loop=True, y="0:-6 .9:-10 1.3:-13 1.55:1 1.8:-3 2.2:-6", roll="0:6 .9:9 1.3:14 1.6:-3 2.1:4", head="0:11 .9:14 1.3:20 1.6:2 2.1:9", **shells("0:-10 .9:-14 1.3:-22 1.55:10 2.0:-7"), **lily("0:-.8 1.3:-1.3 1.6:-.2 2.1:-.7"), crest="0:-18 1.3:-34 1.62:2 2.1:-14", tip="0:-14 1.3:-26 1.66:8 2.2:-10", **legs("0:4 1.3:-8 1.6:14 2.0:2"), lid="0:.5 1.2:1 1.45:.9 1.58:0 2.0:.4")
    do("teme", 1.0, loop=True, y=-8.0, x=lambda p: -6.0 + 0.6 * np.sin(TAU * 15 * p), roll=-3.0, head=12.0, reach=-3.0, **shells(lambda p: -27.0 + 0.8 * np.sin(TAU * 15 * p)), **lily(-1.4), crest=-4.0, **legs(0.0, 0.0, -14.0), lid="0:.3 .5:.3 .56:1 .64:.3")
    do("pronto", 0.9, loop=True, y=wave(2.5, 0.0, 1, 2.0), x=-3.0, roll=4.0, head=wave(1.5, 0.1, 1, 6.0), **shells(wave(3.0, 0.0, 1, 9.0)), **lily(wave(0.3, 0.0, 1, 0.9)), crest=wave(2.0, 0.3, 1, 4.0), tip=wave(5.0, 0.0, 2), **legs(wave(4.0, 0.0, 1, -6.0), 0.0, 8.0), lid=0.3)
    do("esulta", y=".1:-5 .22:11 .36:7 .5:-2 .62:0", roll=".1:4 .22:-9 .4:3 .56:0", **lily(".1:-1.0 .2:1.7 .32:.7 .42:1.4 .6:0"), **shells(".1:-10 .2:16 .3:4 .4:12 .56:0"), head=".1:7 .22:-9 .4:0", crest=".22:-6 .32:7 .42:-5 .56:0", **legs(".1:-8 .24:14 .5:0"), lid=".18:0 .22:.7 .42:.7 .52:0")
    do("trionfa", y=".1:-7 .28:8 .5:4 .62:20 .84:18 1.04:0", roll=".1:6 .28:-6 .5:3 .62:-15 .84:-12 1.04:0", head=".1:10 .28:-6 .5:8 .62:-14 .84:-12 1.02:0", **lily(".1:-1.2 .24:.8 .48:-1.2 .6:2.4 .84:2.0 1.04:0"), tip_y=".5:0 .64:8 .84:7 1.02:0", **shells(".1:-14 .24:10 .48:-18 .6:20 .84:16 1.04:0"), tip=".6~.84:0:5:.045", **legs(".1:-8 .28:12 .5:-6 .64:18 .9:0", 0.02, ".5:-8 .62:14 .84:12 1.04:0"), lid=".08:.6 .2:0 .44:.6 .54:0")
    do("sussulta", y=".07:6 .22:-3 .4:0", x=".07:-7 .3:-4 .6:0", roll=".07:-7 .22:3 .36:0", **shells("^.05:-20 .16:-16 .28:4 .45:0", 0.0), **lily("^.06:-1.0 .2:-.4 .34:.4 .5:0"), head=".07:-6 .22:4 .4:0", **legs(".07:-16 .22:10 .42:0", 0.01), lid=".06:.9 .16:.9 .24:0")
    flicker(made, ("crest", "tip"), 0.5, out=())      # nella caduta il giglio si piega da se'
    buzz(made, {"": 1.0, "fermo": wave(0.12, 0.0, 2, 0.9), "corre": 1.15, "galoppa": 1.3, "morde": ".34:.6 .42:1.5 .6:1.2 1.0:1", "piomba": "0:1 .3:1.5 .46:.5 .54:.05 .66:.05 .72:1.3 1.0:1.4 1.4:1", "posa": "0:1 .34:.4 .42:.1 .6:.1 .7:1.5 1.15:1", "cade": "0:1 .08:1.4 .15:.2 .22:1.3 .3:.2 .36:.5 .42:0 1.0:0", "si_rialza": "0:0 .74:0 .82:.8 .88:.2 .98:1.4 1.6:1", "schiva": ".1:.3 .22:1.6 .6:1", "stanco": "0:.7 1.2:.35 1.45:1.3 2.0:.7", "teme": 0.8, "pronto": 1.3, "chiama": ".3:1 .86:1.5 1.2:1"})
    heart(made, {"cammina": 1.4, "corre": 2.5, "galoppa": 4.0, "teme": 3.0, "pronto": 2.2, "stanco": 0.7, "chiama": 1.6, "si_rialza": 1.9, "cade": 2.0})
    afloat(made, 12.0, lost=0.4, found=(0.6, 1.1))
    return stride(made, cammina=100.0, corre=210.0, galoppa=370.0)
