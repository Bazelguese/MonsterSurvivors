"""Gigliofuso: un'armatura che vola, e sopra ci cresce un fiore di fuoco. E' pesante e solenne: le elitre stanno alte e ferme,
frullano solo le ali roventi, e il corpo ci pende sotto con le zampe a penzoloni. Il giglio e' il suo respiro: si chiude in
bocciolo quando prende forza, sboccia quando la da' via. Il cuore batte sempre. Se si spegne, il fiore appassisce per ultimo."""

import numpy as np

from rig_float import afloat, stride
from rig_four import RATE, TAU, book, curve, later, layers, rise, scaled
from rig_moves import wave
from rig_worm import flicker

SPLAY = {"l1": -1.0, "l2": -0.7, "l3": -0.2, "l4": -0.4, "l5": 0.7, "l6": 1.0}      # da che parte si apre ogni zampa

SHARE = {"l1": 0.15, "l2": 0.2, "l3": 0.6}


def shells(how, late=0.015):
    """Le elitre: + = si alzano, - = si chiudono sulla schiena."""
    if isinstance(how, str):
        return {"er": how, "el": scaled(later(how, late), -0.9)}
    return {"er": how, "el": (lambda p: -0.9 * how(p)) if callable(how) else -0.9 * how}


def lily(how):
    """Il giglio: + = sboccia, - = si chiude in bocciolo."""
    k = lambda much: scaled(how, much) if isinstance(how, str) else (lambda p: much * how(p)) if callable(how) else much * how

    def bent(up, down):
        """Un tanto aprendosi, un altro chiudendosi."""
        turn = lambda v: v * np.where(np.asarray(v) < 0, down, up)
        if isinstance(how, str):
            return " ".join(scaled(w, down if float(w.split(":")[1]) < 0 else up) for w in how.split())
        return (lambda p: turn(how(p))) if callable(how) else float(turn(how))
    return {"crest_largo": k(0.16), "crest_lungo": bent(0.12, -0.04), "tip_lungo": bent(0.2, 0.12), "tip_largo": bent(0.1, 0.0), "petal_l": bent(9.0, 32.0), "petal_m": bent(6.0, 17.0), "petal_n": bent(-6.0, -15.0), "petal_r": bent(-9.0, -28.0),
            **{f"{name}_{way}": bent(much, 0.03) for name in ("petal_l", "petal_m", "petal_n", "petal_r") for way, much in (("lungo", 0.17), ("largo", 0.12))}}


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


FLAT = {"l1": (-14, -78), "l2": (-6, -86), "l3": (-38, -46), "l4": (-58, -28), "l5": (32, 44), "l6": (4, 62)}      # coscia e punta di ogni zampa stesa per terra


TUCK = {"l1": (6, 58), "l2": (12, 50), "l3": (-24, 70), "l4": (-34, 66), "l5": (24, -76), "l6": (12, -70)}      # raccolte sotto la pancia
REACH = {"l1": (-4, -34), "l2": (6, -48), "l3": (-34, -18), "l4": (-40, -14), "l5": (-52, -10), "l6": (-58, -6)}      # tese in avanti, ad afferrare


def fold(much, how, pose=FLAT, made=None):
    """Le zampe in una posa: much = quanto (0-1); how = il dondolio che ci si somma. made = si aggiunge a un'altra posa."""
    made = made or legs(how, 0.01)
    for name, (thigh, shin) in pose.items():
        made[f"{name}a"].append(scaled(much, thigh))
        made[f"{name}b"].append(scaled(much, shin))
    return made


HIND = {"l4": (26, -18), "l5": (18, 16), "l6": (4, 26)}      # quelle dietro restano sotto di lui quando si erge
PAWS = {"l1": (-4, 20), "l2": (4, 12), "l3": (-26, 30)}      # quelle davanti si alzano aperte


def stand(much, tucked):
    """Eretto: poggia sulle zampe dietro e tiene su quelle davanti; tucked = quanto era raccolto prima."""
    return fold(much, "0:0", {**HIND, **PAWS}, fold(tucked, "0:0", TUCK))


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
    # Da elite, che va a 1,6 unita' al secondo grande 2,8 (146 pixel del disegno): il calabrone che ha scelto: si abbassa e risale a pendolo,
    # il corno puntato, le elitre larghe, e le sei zampe aperte sotto di lui che si chiudono a ogni affondo come per prendere.
    do("incede", 1.0, loop=True, y=wave(6.0, 0.0, 1, 2.0), x=wave(3.0, 0.25, 1), roll=wave(4.5, 0.2, 1, 9.0), head=wave(-3.5, 0.2, 1, 3.0), reach=2.0, **shells(wave(4.0, 0.05, 1, 13.0)), **legs(wave(15.0, 0.3, 1, -4.0)), crest=wave(5.0, 0.4, 1, -10.0), tip=wave(6.0, 0.55, 1, -8.0), **lily(wave(0.35, 0.1, 1, 0.5)), lid=0.15)
    do("corre", 0.8, loop=True, y=wave(3.0, 0.0, 1), roll=wave(2.0, 0.25, 1, 13.0), head=-8.0, **shells(wave(2.0, 0.0, 1, -4.0)), **legs(wave(4.0, 0.0, 1, 30.0)), crest=wave(3.0, 0.4, 1, -22.0), tip=wave(4.0, 0.6, 1, -14.0), crest_largo=-0.1)
    do("galoppa", 0.5, loop=True, y=wave(2.0, 0.0, 1), x=3.0, roll=wave(1.5, 0.25, 1, 19.0), head=-12.0, **shells(-12.0), **legs(wave(3.0, 0.0, 1, 44.0)), crest=wave(3.0, 0.4, 1, -34.0), tip=wave(5.0, 0.6, 1, -20.0), crest_largo=-0.22, crest_lungo=0.12, lid=0.3)
    # Colpisce: una carica di corna: si raccoglie (bocciolo, elitre giu'), entra basso, e solleva. Il fiore si apre sul colpo.
    do("morde", x=".1:-6 .2:-15 .27:-9 .41:-19 .46:19 .54:9 .64:14 .84:3 1.04:0", y=".1:3 .2:-3 .28:4 .41:-2 .465:-8 .58:13 .72:9 1.0:0", roll=".2:12 .28:4 .41:16 .465:10 .57:-20 .72:-12 .92:3 1.05:0", head=".2:10 .28:4 .41:15 .465:8 .56:-14 .75:-6 1.0:0", **shells(".34:-16 .41:-20 .48:8 .6:14 .85:0"), **lily(".34:-1.0 .41:-1.2 .48:.6 .58:1.2 .8:.3 1.05:0"), crest=".34:8 .41:10 .47:-26 .58:14 .8:-3 1.0:0", tip=".41:6 .48:-24 .6:16 .85:0", **legs(".2:-10 .28:-4 .41:-14 .48:30 .62:-10 .9:0"), lid=".34:.4 .44:.4 .47:.8 .6:0")
    # Piomba: si chiude tutto e si raccoglie, un sasso; scatta su col muso al cielo e le elitre spalancate; si rovescia e picchia, zampe avanti. E dove tocca, sboccia.
    do("piomba", y=".14:-10 .3:-15 .4:24 .49:39 .56:35 .67:-13 .74:-8 .92:-11 1.1:7 1.3:0", x=".14:-4 .3:-9 .46:-3 .58:6 .67:17 .92:11 1.22:0", roll=".28:10 .42:-34 .51:-14 .58:26 .655:36 .7:12 .8:3 1.1:-6 1.3:0", head=".28:14 .42:-14 .54:4 .65:-16 .7:2 .9:0", squash=".2:.03 .3:.05 .36:-.03 .66:0 .69:.09 .76:.02 .92:0", **shells(".12:-18 .3:-30 .38:38 .5:36 .58:14 .65:-8 .69:26 .82:10 1.05:4 1.3:0"), **lily(".14:-1.1 .3:-1.5 .42:.5 .54:-.5 .65:-1.1 .7:2.2 .8:1.5 .95:1.1 1.3:0"), crest=".3:6 .42:10 .54:-14 .65:-38 .7:12 .84:-4 1.0:0", tip=".3:4 .42:-20 .65:-20 .72:14 .95:0",
       **fold(".5:0 .6:1 .68:.9 .8:0", ".32:0 .42:30 .52:10 .62:0", REACH, fold(".12:.7 .29:1 .38:0", "0:0", TUCK)), lid=".1:0 .2:.6 .32:.6 .36:0 .6:.3 .68:1 .84:.2 1.0:0")
    # Soffia: il giglio si china in avanti sopra la sua testa e soffia lui: una lingua di fuoco lunga.
    do("soffia", rear=".22:-3 .3:-4 .37:-6 .58:-5 .85:0", x=".3:4 .37:-6 .58:-9 .92:0", y=".22:-5 .3:-6 .37:2 .58:1 .9:0", head=".22:8 .3:10 .37:18 .58:16 .82:0", crest=".22:-14 .31:-18 .37:42 .58:38 .8:-4 .95:0", tip=".22:-12 .31:-16 .37:26 .58:22 .8:-6 .95:0", crest_largo=".22:-.24 .31:-.3 .37:.12 .58:.06 .8:0", crest_lungo=".22:-.05 .31:-.08 .38:.3 .58:.22 .8:0", tip_lungo=[".31:-.2 .38:1.0 .58:.8 .75:0", ".38~.58:0:.14:.03"], **shells(".22:-8 .31:-10 .37:12 .58:9 .85:0"), **legs(".22:-8 .38:22 .58:16 .9:0"), lid=".22:.6 .32:.7 .37:0")
    # Posa: scende e ci si appoggia: le zampe toccano una alla volta, le ali tacciono; cova; riparte.
    do("posa", y=".14:5 .34:-15 .42:-13 .62:-15 .9:7 1.08:0", squash=".34:0 .38:.05 .48:.02 .62:.03 .75:0", roll=".34:2 .62:2 .85:-4 1.05:0", head=".34:12 .62:14 .85:-3 1.0:0", **shells(".14:5 .4:-18 .62:-18 .74:10 .95:0"), **lily(".34:-.6 .5:-1.2 .62:-1.2 .74:1.0 1.05:0"), **legs(".14:-6 .34:0", 0.0, ".34:22 .62:24 .8:-8 1.05:0"), lid=".34:.5 .6:.6 .7:0")
    # Chiama: suona come una campana: tre rintocchi, ognuno piu' in alto, e a ogni rintocco il fiore si apre di piu'.
    do("chiama", y=".12:-6 .26:7 .36:2 .5:13 .6:7 .76:18 .88:14 1.06:-3 1.2:0", roll=".12:6 .26:-10 .38:5 .5:-11 .62:4 .76:-13 .88:-8 1.06:3 1.2:0", head=".12:9 .26:-10 .38:0 .5:-12 .62:-3 .76:-14 .88:-10 1.05:4 1.2:0", **lily(".12:-1.2 .2:-1.2 .28:.2 .38:-.1 .52:1.2 .62:.9 .78:2.2 .88:2.0 1.0:.6 1.2:0"), tip_y=".22:0 .5:3 .86:8 1.05:0", **shells(".12:-14 .26:12 .37:0 .5:18 .61:6 .77:26 .88:20 1.05:-3 1.2:0"), crest=".12:5 .28:8 .4:-5 .52:9 .64:-4 .78:10 .9:0", tip=".5~.86:0:4:.05", **legs(".12:8 .28:-12 .4:8 .52:-13 .64:8 .78:-14 1.1:0", 0.02, ".12:-8 .5:12 .86:18 1.1:0"), lid=".12:.7 .24:.7 .34:0")
    # Incita: batte le elitre come due scudi: tac, tac; e poi il fiore, aperto, a tutti.
    do("incita", **shells(".18:12 .26:-24 .36:12 .44:-24 .54:-10 .84:-14 .94:18 1.15:10 1.36:0", 0.0), y=".2:3 .27:-4 .37:3 .45:-4 .84:-7 .96:12 1.15:6 1.38:0", roll=".27:3 .37:-3 .45:3 .84:7 .96:-12 1.15:-6 1.38:0", head=".18:-4 .27:7 .37:-4 .45:7 .84:10 .96:-12 1.2:-4 1.38:0", **lily(".18:.3 .27:-.7 .37:.3 .45:-.7 .84:-1.3 .95:1.8 1.15:1.0 1.38:0"), crest=".27:6 .37:-4 .45:6 .84:6 .96:-10 1.2:0", **legs(".2:-5 .28:7 .38:-5 .46:7 .84:-10 .98:16 1.3:0"), lid=".24:0 .27:.7 .34:0 .42:0 .45:.7 .55:0 .84:.6 .92:0")
    # Colpito: si piega in due sul colpo, le zampe raccolte, le elitre che sbattono; il giglio si affloscia e perde la fiamma. Poi si riaccende.
    do("colpito", 1.05, x=".06:-14 .2:-11 .3:-13 .46:-9 .8:0", roll=".05:-12 .17:26 .3:20 .42:25 .56:18 .72:-5 .9:0", y=".05:3 .18:-13 .34:-9 .46:-12 .68:3 .85:0", squash=".05:-.03 .18:.07 .4:.04 .6:0", head=".05:-10 .18:22 .44:26 .6:12 .74:-6 .95:0", **shells("^.05:14 .16:-14 .3:-6 .44:-12 .62:10 .85:0", 0.03), **layers(lily(".06:-.6 .2:-1.5 .46:-1.6 .66:.6 .8:.2 1.0:0"), {"tip_lungo": ".06:-.1 .2:-.45 .46:-.5 .64:0", "crest_lungo": ".18:-.12 .46:-.16 .62:0", "tip_largo": ".08:-.2 .2:-.4 .46:-.45 .64:0"}), crest=".06:24 .18:-34 .32:-22 .46:-30 .64:8 .85:0", tip=".07:20 .2:-12 .34:-4 .47:-10 .66:8 .9:0", **fold(".07:0 .18:.8 .46:.7 .64:0", ".05:-22 .16:0", TUCK), lid=".04:1 .42:1 .5:.4 .7:0")
    # Schiva: si butta indietro rovesciandosi: un'elitra fa da freno, zampe e fiore restano dov'erano; le ali lo riprendono.
    do("schiva", y=".04:-3 .13:6 .2:-3 .27:-1 .38:4 .5:0", x=".04:3 .13:-27 .22:-22 .28:-24 .52:0", roll=".04:6 .13:-37 .22:-28 .3:-30 .43:7 .52:0", head=".04:0 .13:22 .28:18 .46:0", er=".04:-6 .13:46 .28:36 .42:4 .5:0", el=".04:6 .14:14 .28:10 .42:-4 .5:0", **lily(".12:-1.0 .28:-.7 .4:.7 .52:0"), crest=".13:44 .22:30 .3:26 .44:-12 .53:0", tip=".14:28 .24:12 .32:16 .45:-10 .53:0", **legs(".03:0 .13:-52 .24:-34 .3:-38 .44:14 .53:0", 0.008), lid=".07:.5 .28:.3 .38:0")
    do("balza", y="0:-11 .09:10 .16:6 .28:25 .35:13 .42:-11 .52:4 .58:1 .64:0", x="0:-5 .1:-7 .28:3 .42:5 .52:-2 .64:0", squash=".4:0 .44:.06 .54:0", roll="0:8 .09:-12 .17:3 .28:-10 .37:9 .43:-3 .54:3 .62:0", **shells("0:-14 .08:22 .16:-8 .25:28 .35:-2 .43:16 .6:0"), **lily("0:-.9 .14:.5 .3:-.4 .44:1.2 .62:0"), crest="0:4 .12:-14 .3:6 .45:10 .6:0", **legs("0:0 .1:18 .18:4 .28:22 .38:-14 .46:0", 0.012, "0:16 .12:-12 .3:-6 .42:22 .58:0"), lid=".38:0 .43:.8 .54:0")
    # Cade: le ali tossiscono e si spengono; il peso lo tira giu'; le zampe toccano, cedono, e gli si aprono ai lati: la corazza picchia
    # per terra di pancia. Le elitre calano come un coperchio. Il giglio, ultimo, si piega.
    do("cade", y=".07:5 .16:-2 .22:3 .4:-20 .46:-17 .57:-41 .64:-37 .72:-46 1.0:-46", x=".07:-6 .3:-3 1.0:-3", roll=".07:-10 .16:8 .24:-7 .4:6 .5:-4 .58:2 .68:0 1.0:0", squash=".39:0 .43:.06 .5:.0 .58:.13 .66:.02 .74:.05 1.0:.05", head=".07:-9 .24:6 .42:12 .5:0 .6:18 .68:10 .8:15 1.0:14", **shells(".07:14 .22:8 .4:22 .56:12 .62:-10 .72:-16 .8:-11 1.0:-14"), petal_l=".07:12 .4:14 .6:-6 .78:-34 .92:-82 1.0:-79", petal_m=".07:8 .4:9 .6:-4 .78:-20 .92:-54 1.0:-51", petal_n=".07:-8 .4:-9 .6:2 .92:-8 1.0:-6", petal_r=".07:-12 .4:-14 .6:4 .92:20 1.0:18", crest_largo=".1:0 .6:-.05 .92:-.2 1.0:-.2", crest_lungo=".5:0 .6:-.1 .7:.04 .92:-.12 1.0:-.12", tip_lungo=".07:-.3 .15:.1 .3:-.4 .5:-.2 .92:-.6 1.0:-.6", crest=".07:-8 .24:8 .42:-12 .58:16 .7:-4 .82:-36 .92:-62 1.0:-58", tip=".08:-10 .42:-16 .6:14 .94:-14 1.0:-12", **fold(".44:0 .56:1 .64:1 .72:1 1.0:1", ".07:-12 .2:12 .36:-6 .46:0"), lid=".05:1 .14:.2 .3:.4 .42:1 .52:.5 .74:1 1.0:1")
    # Si rialza: un battito. Un altro. La brace sale nel gambo e il fiore si raddrizza prima di lui; poi le ali prendono, e lo sollevano a fatica.
    made["si_rialza"] = rise(r, made["cade"], 1.6, (0.7, 1.12), crest=".12:0 .5:34 .64:42 .8:24 1.05:4 1.3:0", tip=".12:0 .55:26 .7:32 .9:14 1.2:0", **lily(".4:0 .7:.4 .92:-.6 1.06:1.6 1.3:.5 1.5:0"), y=".22:0 .26:1.5 .32:0 .5:0 .54:2 .6:0 .8:3 1.0:6 1.14:8 1.32:-2 1.5:0", head=".5:0 .66:-9 .9:-6 1.1:-8 1.35:0", **shells(".5:0 .74:9 .9:4 1.06:26 1.25:4 1.45:0"), roll=".78:0 .92:4 1.08:-7 1.25:3 1.45:0", lid=".24:0 .28:-.4 .36:0 .54:0 .6:-1 .7:-.8 1.1:0")
    # Stanco: basso, il fiore quasi chiuso, il volo che cede e riprende. Impaurito: tutto chiuso, un elmo. Pronto: aperto e rovente.
    do("stanco", 2.8, loop=True, y="0:-6 .9:-10 1.3:-13 1.55:1 1.8:-3 2.2:-6", roll="0:6 .9:9 1.3:14 1.6:-3 2.1:4", head="0:11 .9:14 1.3:20 1.6:2 2.1:9", **shells("0:-10 .9:-14 1.3:-22 1.55:10 2.0:-7"), **lily("0:-.8 1.3:-1.3 1.6:-.2 2.1:-.7"), crest="0:-18 1.3:-34 1.62:2 2.1:-14", tip="0:-14 1.3:-26 1.66:8 2.2:-10", **legs("0:4 1.3:-8 1.6:14 2.0:2"), lid="0:.5 1.2:1 1.45:.9 1.58:0 2.0:.4")
    do("teme", 1.0, loop=True, y="0:-8 .22:-12 .3:-7 .58:-11 .7:-13 .82:-7 1.0:-8", x=[lambda p: 0.6 * np.sin(TAU * 15 * p), "0:-6 .22:-10 .3:-5 .5:-7 .7:-12 .82:-5 1.0:-6"], roll="0:-3 .22:1 .32:-6 .56:-4 .7:2 .84:-6 1.0:-3", head="0:12 .22:17 .32:8 .6:12 .7:18 .84:8 1.0:12", reach=-3.0, **shells(lambda p: -27.0 + 0.8 * np.sin(TAU * 15 * p)), **lily(-1.4), crest=-4.0, **legs(0.0, 0.0, -14.0), lid="0:.3 .5:.3 .56:1 .64:.3")
    do("pronto", 0.9, loop=True, y=lambda p: 2.0 + 2.2 * np.sin(TAU * p) + 1.6 * np.sin(2 * TAU * p + 1.0), x=lambda p: -3.0 + 1.2 * np.sin(2 * TAU * p + 2.2), roll=lambda p: 4.0 + 1.6 * np.sin(2 * TAU * p - 0.6), head=lambda p: 6.0 + 1.8 * np.sin(TAU * p + 2.0), **shells(wave(3.0, 0.0, 1, 9.0)), **lily(wave(0.3, 0.0, 1, 0.9)), crest=wave(2.0, 0.3, 1, 4.0), tip=wave(5.0, 0.0, 2), **legs(wave(4.0, 0.0, 1, -6.0), 0.0, 8.0), lid=0.3)
    # Contento: scende e saltella sulle zampe, due volte, battendo le elitre come mani. Vinto: si raccoglie... e si erge sulle zampe dietro, le elitre spalancate, e il giglio sboccia grande.
    do("esulta", y=".09:-16 .13:-15 .2:4 .28:-15 .32:-15 .4:7 .5:-13 .55:-9 .66:0", squash=".08:.0 .1:.06 .15:-.02 .28:.0 .3:.07 .36:-.02 .5:.05 .58:0", roll=".1:3 .2:-8 .3:5 .4:8 .5:-3 .62:0", head=".09:8 .2:-12 .3:8 .4:-14 .52:4 .62:0", **shells(".08:-14 .14:30 .2:-6 .26:-10 .33:32 .4:-4 .5:14 .62:0", 0.0), **lily(".1:-.7 .22:1.0 .3:-.6 .42:1.2 .6:0"), crest=".1:-6 .2:20 .31:-8 .41:-22 .52:8 .63:0", tip=".12:-8 .22:22 .33:-8 .43:-24 .54:8 .63:0", **legs("0:0", 0.0, ".09:16 .2:-22 .29:18 .4:-24 .5:14 .63:0"), lid=".14:0 .18:.7 .46:.7 .54:0")
    do("trionfa", y=".12:-13 .3:-15 .46:2 .56:-1 .84:0 1.04:0", x=".12:4 .46:-7 .84:-7 1.06:0", squash=".12:.05 .3:.07 .42:-.05 .54:-.03 .84:-.03 1.0:0", roll=".12:12 .3:15 .46:-41 .56:-35 .84:-37 1.05:0", head=".12:14 .3:18 .46:-2 .56:8 .84:6 1.02:0", er=".12:-22 .3:-26 .46:72 .54:60 .66:66 .84:64 1.04:0", fr1=".3:0 .46:36 .84:34 1.04:0", fr2=".3:0 .46:36 .84:34 1.04:0", el=".12:20 .3:24 .46:12 .54:4 .66:8 .84:6 1.04:0", **lily(".12:-1.2 .3:-1.5 .42:-.8 .56:2.5 .66:2.1 .84:2.3 1.04:0"), crest=".3:8 .44:26 .56:33 .84:31 1.05:0", tip=[".44:-10 .56:6 .84:4 1.04:0", ".6~.84:0:5:.045"], tip_y=".44:0 .58:9 .84:8 1.02:0",
       **stand(".12:0 .3:0 .46:1 .84:1 1.04:0", ".12:.5 .3:.6 .4:0"), lid=".08:.6 .3:.8 .4:0")
    do("sussulta", y=".06:-9 .16:3 .26:5 .38:-2 .5:0", x=".06:3 .18:-7 .34:-5 .56:0", roll=".06:10 .18:-8 .32:3 .46:0", **shells("^.05:-20 .16:-16 .28:4 .45:0", 0.0), **lily("^.06:-1.0 .2:-.4 .34:.4 .5:0"), head=".06:12 .18:-6 .32:3 .46:0", **legs(".07:-16 .22:10 .42:0", 0.01), lid=".06:.9 .16:.9 .24:0")
    flicker(made, ("crest", "tip"), 0.5, out=())      # nella caduta il giglio si piega da se'
    buzz(made, {"": 1.0, "fermo": wave(0.12, 0.0, 2, 0.9), "corre": 1.15, "galoppa": 1.3, "morde": ".34:.6 .42:1.5 .6:1.2 1.0:1", "piomba": "0:1 .12:.4 .29:.2 .36:1.7 .5:1.6 .6:.6 .66:.6 .72:1.3 1.0:1.4 1.4:1", "colpito": "0:1 .08:.2 .46:.35 .6:1.4 1.05:1", "esulta": "0:1 .08:.3 .14:1.8 .28:.5 .34:1.9 .66:1", "trionfa": "0:1 .12:.4 .32:.3 .44:1.8 .84:1.5 1.12:1", "posa": "0:1 .34:.4 .42:.1 .6:.1 .7:1.5 1.15:1", "cade": "0:1 .08:1.4 .15:.2 .22:1.3 .3:.2 .36:.5 .42:0 1.0:0", "si_rialza": "0:0 .74:0 .82:.8 .88:.2 .98:1.4 1.6:1", "schiva": ".1:.3 .22:1.6 .6:1", "stanco": "0:.7 1.2:.35 1.45:1.3 2.0:.7", "teme": 0.8, "pronto": 1.3, "chiama": ".3:1 .86:1.5 1.2:1"})
    heart(made, {"cammina": 1.4, "incede": 2.0, "corre": 2.5, "galoppa": 4.0, "teme": 3.0, "pronto": 2.2, "stanco": 0.7, "chiama": 1.6, "si_rialza": 1.9, "cade": 2.0})
    afloat(made, 12.0, lost=0.4, found=(0.6, 1.1))
    return stride(made, cammina=100.0, incede=146.3, corre=210.0, galoppa=370.0)
