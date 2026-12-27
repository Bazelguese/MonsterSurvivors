"""Turbomaglio: uno squalo che si fa portare dai motori. Le due turbine sono sue braccia: si inclinano per prime, spingono, e il
corpo gli va dietro un attimo dopo, trascinato. In volo e' un aereo: vira, plana, picchia; per frenare le gira in avanti.
La pressione sale e ogni tanto la deve sfiatare, una turbina per volta: pff, pff. Se una si spegne, sbanda."""

import numpy as np

from rig_float import afloat, stride
from rig_four import RATE, TAU, book, curve, later, rise, scaled
from rig_moves import wave


def jet(side, how, late=0.02):
    """Quanto spinge una turbina (1 = il doppio, -1 = spenta): i due pezzi del getto, il secondo dopo."""
    first, second = f"j{side}1_lungo", f"j{side}2_lungo"
    if callable(how):
        return {first: lambda p: 0.35 * how(p), second: lambda p: 0.5 * how(p - late)}
    if not isinstance(how, str):
        return {first: 0.35 * how, second: 0.5 * how}
    return {first: scaled(how, 0.35), second: scaled(later(how, late), 0.5)}


def jets(how, late=0.02):
    return {**jet("n", how, late), **jet("f", how, late)}


def nozzles(text, late=0.015):
    """Le due turbine si inclinano: + = il getto in su e la spinta in giu'; quella lontana un filo dopo."""
    return {"tn": text, "tf": later(text, late)} if isinstance(text, str) else {"tn": text, "tf": text}


def spin(made, bones, speed):
    """Le ventole girano sempre: speed = {momento: riga o numero, in giri al secondo}, "" per gli altri. In tondo fanno giri interi."""
    for title, clip in made.items():
        s = clip["seconds"]
        pace = np.asarray(curve(s, speed.get(title, speed[""])), float)
        turns = np.concatenate([[0.0], np.cumsum((pace[1:] + pace[:-1]) / 2 / RATE)])
        if clip["loop"]:
            turns = turns * max(round(turns[-1]), 1) / turns[-1]
        for bone in bones:
            clip["tracks"][f"{bone}.giro"] = -360.0 * turns
    return made


def settle(made, far=0.2):
    """I getti restano appesi al mondo: quando il muso scende non si alzano dritti; spenti, rientrano del tutto. La turbina lontana
    sta su un perno corto: si inclina meno (far), se no se ne stacca."""
    for clip in made.values():
        t = clip["tracks"]
        n = len(t["body.y"])
        t["tf.giro"] = np.where((v := np.asarray(t.get("tf.giro", np.zeros(n)), float)) < 0, far * v, 0.7 * v)
        lean = np.maximum(np.asarray(t["body.giro"], float), -12.0)
        for bone in ("jn1", "jf1"):
            t[f"{bone}.giro"] = np.asarray(t.get(f"{bone}.giro", np.zeros(n)), float) - 0.6 * lean
        for name in ("jn1.lungo", "jn2.lungo", "jf1.lungo", "jf2.lungo"):
            if name in t:
                v = np.asarray(t[name], float)
                off = np.where(v < -0.3, np.maximum(-0.3 + 2.0 * (v + 0.3), -0.95), v)
                t[name] = off
                t[name.replace("lungo", "largo")] = np.minimum((off + 0.3) * 1.3, 0.0)
        # Del tutto spento il getto si toglie, se no ne resta un filo.
        for one, two in (("jn1", "jn2"), ("jf1", "jf2")):
            if f"{one}.lungo" in t:
                t[f"{one}.via"] = t[f"{two}.via"] = (np.asarray(t[f"{one}.lungo"], float) < -0.8).astype(float)
    return made


def clips(r):
    made, do = book(r)
    fins = lambda text: {"fin": text, "fin_far": later(text, 0.03), "vent": text} if isinstance(text, str) else {"fin": text, "fin_far": text, "vent": text}
    # Fermo: sospeso sui getti come un elicottero, si appoggia ora su uno ora sull'altro. Poi sfiata: una, l'altra, e ogni sbuffo lo sposta.
    do("fermo", 4.8, loop=True, y="0:0 1.2:4 2.4:0 2.9:-2 3.0:3 3.4:-1 3.5:4 4.0:1", roll="0:0 1.2:-2 2.4:1 2.95:0 3.05:-5 3.35:0 3.52:4 3.9:0", x="0:0 1.2:2 2.4:-1 3.05:3 3.5:-2 4.1:0", tn="0:0 .9:6 2.0:-5 2.9:-9 3.0:12 3.4:3 4.0:0", tf="0:0 1.1:-5 2.2:6 3.3:-9 3.46:12 3.9:3 4.3:0", **jet("n", "0:0 .6:.12 1.2:-.1 1.8:.1 2.4:-.1 2.9:-.5 2.98:1.0 3.12:.2 3.6:0"), **jet("f", "0:0 .6:-.1 1.2:.12 1.8:-.1 2.4:.1 3.36:-.5 3.44:1.0 3.58:.2 4.0:0"),
       head="0:0 1.2:2 2.4:-2 3.06:4 3.5:-3 4.0:0", c1=wave(3.0, 0.0, 1), tail=wave(6.0, 0.15, 1), lid="1.6:0 1.66:1 1.75:0 2.94:0 3.0:1 3.1:0 3.42:0 3.48:1 3.58:0", **fins(wave(3.0, 0.1, 2)))
    # Va: le turbine in avanti di spinta, il corpo inclinato e fermo come un'ala; vira piano da una parte e dall'altra.
    do("cammina", 1.6, loop=True, roll=wave(4.0, 0.1, 1, 6.0), y=wave(4.0, 0.0, 1), body_largo=wave(0.03, 0.2, 1), head=wave(-2.0, 0.1, 1, -3.0), c1=wave(3.0, 0.2, 1), tail=wave(7.0, 0.3, 1), tn=wave(5.0, 0.0, 1, -8.0), tf=wave(5.0, 0.5, 1, -8.0), **jet("n", wave(0.15, 0.0, 2, 0.35)), **jet("f", wave(0.15, 0.5, 2, 0.35)), **fins(-10.0))
    do("corre", 0.8, loop=True, roll=wave(3.0, 0.1, 1, 10.0), y=wave(3.0, 0.0, 1), head=wave(-2.0, 0.1, 1, -6.0), reach=3.0, c1=wave(2.0, 0.2, 2), tail=wave(5.0, 0.3, 2, -4.0), tn=wave(2.0, 0.0, 2, -14.0), tf=wave(2.0, 0.5, 2, -14.0), **jets(wave(0.15, 0.0, 3, 0.8)), **fins(-20.0), sail=-4.0)
    do("galoppa", 0.5, loop=True, roll=wave(1.5, 0.1, 1, 13.0), y=wave(2.0, 0.0, 1), x=wave(0.8, 0.0, 5, 2.0), head=-9.0, reach=5.0, c1=wave(1.5, 0.2, 2), tail=wave(4.0, 0.3, 2, -6.0), tn=wave(1.5, 0.0, 3, -18.0), tf=wave(1.5, 0.5, 3, -18.0), **jets(wave(0.2, 0.0, 3, 1.15)), lid=0.3, **fins(-28.0), sail=-6.0)
    # Colpisce: gira le turbine, le manda su di giri tenendosi indietro, poi molla: parte tutto insieme. Impatto; inverte la spinta e frena.
    do("morde", x=".12:-3 .34:-12 .4:-13 .46:20 .56:23 .74:12 1.04:0", roll=".34:-8 .4:-7 .46:9 .56:12 .72:-7 .9:2 1.04:0", neck=".34:-9 .4:-10 .47:12 .6:6 .8:0", head=[".34:-9 .4:-9 .47:13 .58:5 .75:-4 .95:0"], squash=".46:0 .485:.07 .56:0", y=[".34:3 .46:-2 .72:4 .95:0", ".18~.38:0:.8:.022"], **nozzles(".1:14 .3:-20 .44:-22 .54:-10 .62:34 .78:28 1.0:0"), **jets(".1:-.4 .2:.2 .3:.7 .4:1.2 .5:.9 .57:-.5 .64:1.0 .78:.6 1.0:0"), lid=".3:.4 .46:.3 .48:1 .56:.2 .7:0", c1=".38:-5 .5:9 .68:-7 .9:0", tail=".38:-12 .5:22 .68:-16 .9:4 1.04:0", **fins(".38:14 .5:-22 .66:22 .9:0"), sail=".4:3 .5:-6 .7:3 .9:0")
    # Piomba: si impenna sui getti, in cima li spegne... silenzio, cade di muso... li riaccende a un palmo da terra. BUM.
    do("piomba", y=".12:-7 .3:2 .42:22 .54:27 .67:-5 .76:-3 .9:-3 1.08:12 1.26:0", roll=".3:-14 .42:-26 .54:12 .64:36 .68:33 .76:25 .9:22 1.06:-14 1.22:3 1.34:0", x=".3:-6 .54:2 .67:11 .9:7 1.2:0", squash=".64:-.04 .69:.13 .78:.02 .9:0", neck=".5:-5 .66:6 .76:-3 .95:0", head=".42:6 .6:-8 .68:12 .78:0 .95:0", **nozzles(".12:20 .3:-30 .45:-12 .55:0 .62:-16 .7:-10 .88:20 1.04:26 1.25:0"), **jets(".12:-.4 .24:1.2 .4:1.0 .47:-.85 .57:-.9 .62:1.4 .7:.4 .84:-.3 1.0:1.0 1.2:0"), c1=".3:-6 .54:-8 .72:12 .9:0", tail=".3:-14 .54:-16 .72:26 .86:-6 1.1:6 1.25:0", lid=".5:.4 .66:.3 .69:1 .8:.2 1.0:0", **fins(".3:18 .54:-26 .7:22 .95:-6 1.15:0"), sail=".7:-7 .82:3 1.0:0")
    # Soffia: punta tutte e due le turbine all'indietro... no, avanti: gira i motori e ti spara addosso il getto, e lui rincula.
    do("soffia", x=".24:4 .34:3 .4:-13 .55:-15 .95:0", roll=".24:8 .34:6 .42:-9 .55:-6 .8:0", **nozzles(".1:-10 .24:-34 .3:-34 .37:22 .56:18 .8:-4 1.0:0"), **jets(".12:-.5 .3:-.6 .35:1.7 .44:1.3 .55:1.4 .7:.1 .95:0"), head=".24:7 .34:5 .42:-5 .56:-2 .8:0", neck=".24:4 .4:-4 .7:0", y=[".24:-3 .42:4 .6:3 .9:0", ".36~.56:0:1.2:.022"], jaw=".2:0 .34:9 .55:6 .7:0", lid=".2:.5 .32:.5 .36:1 .55:.6 .7:0", tail=".3:10 .42:-18 .6:8 .8:0", c1=".3:4 .42:-7 .6:0", **fins(".3:-14 .42:24 .6:10 .85:0"), sail=".42:6 .6:0")
    # Posa: scende in verticale come un elicottero, tocca appena, e risale: i getti a terra si allargano.
    do("posa", y=".16:5 .34:-9 .4:-6 .62:-8 .92:4 1.08:0", roll=".16:-4 .34:5 .62:4 .92:-3 1.05:0", **nozzles(".16:-24 .34:-40 .62:-38 .9:-12 1.08:0"), **jets(".12:.3 .24:-.3 .34:.9 .5:.5 .62:.6 .8:1.1 1.0:0"), head=".34:9 .62:8 .85:0", neck=".34:6 .62:5 .85:0", c1=".3:5 .62:4 .9:0", tail=".3:12 .62:10 .92:-4 1.05:0", lid=".3:.4 .6:.4 .72:0", **fins(".2:-10 .36:20 .62:16 .9:0"), jaw=".36:5 .5:5 .65:0")
    # Chiama: tutto il gas da fermo: trema da capo a coda, il fischio sale, il muso si alza.
    do("chiama", rear=".12:-5 .3:14 .86:18 1.06:-3 1.2:0", y=".12:-5 .3:5 .86:9 1.06:-2 1.2:0", x=".3~.86:0:1.3:.02", **nozzles(".12:10 .28:-26 .86:-34 1.05:6 1.2:0"), **jets(".12:-.6 .28:.5 .5:.9 .7:1.2 .86:1.6 .95:-.4 1.1:0"), head=[".12:6 .3:-6 .86:-8 1.05:3 1.2:0", ".34~.86:0:1.2:.024"], jaw=".28:8 .86:10 1.0:0", lid=".28:.6 .86:.8 1.0:0", c1=".3:-6 .86:-8 1.06:4 1.2:0", tail=".3:-14 .86:-18 1.06:8 1.2:0", **fins(".3:-20 .86:-26 1.06:8 1.2:0"), sail=".3~.86:0:1.5:.03")
    # Incita: due sbuffi di clacson, sinistra e destra, e una virata a coltello.
    do("incita", tn=".2:-8 .5:-12 .57:22 .7:0 1.0:-14 1.3:0", tf=".6:-10 .71:22 .84:0 1.0:-14 1.3:0", **jet("n", ".3:-.5 .5:-.6 .56:1.5 .66:0 .86:-.3 .95:1.2 1.15:.4 1.35:0"), **jet("f", ".3:-.3 .64:-.6 .7:1.5 .8:0 .86:-.3 .95:1.2 1.15:.4 1.35:0"), roll=".2:4 .5:4 .57:-9 .66:0 .71:8 .82:2 .98:-16 1.15:-8 1.35:0", y=".2:-5 .5:-6 .58:2 .66:-2 .72:4 .84:-3 1.0:13 1.2:5 1.38:0", head=".5:-6 .58:9 .66:-3 .72:9 .84:3 1.0:-7 1.25:0", squash=".5:.05 .58:-.03 .84:.05 .98:-.05 1.2:0", lid=".2:.5 .5:.5 .56:0 .9:0 .96:.8 1.1:.8 1.2:0", c1=".58:8 .72:-8 1.0:-8 1.25:0", tail=".58:16 .72:-16 .86:8 1.0:-22 1.2:4 1.38:0", **fins(".5:12 .6:-14 .72:14 1.0:-24 1.3:0"), jaw=".94:0 1.0:9 1.15:6 1.3:0")
    # Colpito: una turbina perde un colpo, lui sbanda da quella parte, poi si raddrizza a strappi.
    do("colpito", 1.0, x=".06:-13 .3:-9 .7:0", roll=".07:-14 .2:13 .34:-9 .46:6 .6:-3 .74:0", y=".08:4 .22:-6 .38:2 .5:-2 .65:0", **jet("n", ".05:-.9 .16:.9 .2:-.7 .28:.8 .33:-.5 .42:.7 .6:0"), **jet("f", ".06:.8 .2:.2 .4:.4 .6:0"), tn=".07:24 .2:-14 .34:10 .5:0", tf=".07:-10 .22:12 .4:0", neck=".06:-7 .2:5 .36:0", head=".06:-9 .2:8 .34:-4 .5:0", lid=".04:1 .2:1 .28:0", c1=".08:-7 .22:7 .4:0", tail=".1:-18 .24:16 .4:-8 .6:0", **fins(".07:24 .22:-14 .42:0"), sail=".08:-6 .22:3 .36:0")
    # Schiva: spinta di lato: le turbine si girano e lo portano via prima che il corpo se ne accorga.
    do("schiva", **nozzles(".04:-36 .14:-30 .26:20 .4:0"), **jets(".03:1.6 .13:1.2 .2:-.4 .28:.9 .44:0"), y=".04:-2 .14:15 .3:10 .5:0", x=".05:2 .14:-9 .3:-6 .5:0", roll=".06:7 .15:-13 .28:7 .4:-2 .5:0", head=".06:-6 .15:8 .3:-3 .45:0", c1=".06:6 .16:-8 .34:0", tail=".08:12 .18:-20 .32:8 .48:0", lid=".08:.5 .3:.3 .4:0", **fins(".12:26 .3:-8 .48:0"))
    do("balza", y="0:-6 .1:9 .24:15 .36:6 .42:-7 .5:3 .6:0", squash="0:.05 .1:-.05 .42:.09 .52:0", roll="0:4 .12:-9 .26:2 .42:6 .54:-2 .64:0", **nozzles("0:-20 .12:-30 .28:-6 .36:-34 .44:-20 .6:0"), **jets("0:.6 .08:1.4 .2:-.4 .3:-.5 .36:1.3 .44:.4 .6:0"), head="0:4 .12:-6 .42:9 .54:0", tail="0:-10 .14:18 .3:-12 .44:16 .58:0", c1="0:-3 .14:6 .44:6 .58:0", **fins("0:10 .12:-22 .3:14 .44:18 .58:0"), lid=".38:0 .43:.9 .52:0")
    # Cade: si spegne la vicina: sbanda e gira; tossisce; si spegne l'altra. Un aereo senza motori. Le ventole girano ancora un po'.
    do("cade", x=".06:-7 .3:-2 .6:6 1.0:6", y=".07:5 .2:0 .3:-3 .44:-17 .52:-9 .6:-14 .68:-13 1.0:-13", roll=".07:-9 .18:15 .28:-7 .36:20 .45:24 .54:-4 .64:3 .72:0 1.0:0", **jet("n", ".05:.4 .1:-1.3 .16:.3 .2:-1.5 .3:-1.8 1.0:-1.8"), **jet("f", ".1:.6 .26:.8 .3:-.9 .34:.5 .38:-1.6 .5:-1.8 1.0:-1.8"), tn=".1:10 .2:-14 .45:12 .56:26 .64:14 .7:18 1.0:18", tf=".2:14 .45:-10 .58:20 .66:10 1.0:13", neck=".3:-5 .5:7 .6:3 1.0:4", head=".07:-8 .3:6 .47:-9 .56:9 .66:3 1.0:4", squash=".44:0 .47:.11 .56:0 1.0:.02", lid=".05:1 .14:0 .3:.4 .46:1 .54:.6 .66:1 1.0:1", c1=".2:8 .36:-8 .5:6 .62:-4 1.0:-3", tail=".1:-14 .22:18 .36:-18 .5:20 .6:-16 .7:-8 1.0:-10", **fins(".1:22 .25:-20 .44:-26 .54:8 1.0:4"), sail=".46:-6 .56:0", jaw=".5:7 .64:3 1.0:3")
    # Si rialza: l'avviamento: cof... cof cof... e si accende. Prima la vicina lo tira su storto, poi l'altra lo raddrizza.
    made["si_rialza"] = rise(r, made["cade"], 1.5, (0.62, 0.98), **jet("n", ".16:0 .2:1.7 .25:0 .4:0 .44:2.0 .49:.4 .54:2.4 .62:1.4 .9:.9 1.2:0"), **jet("f", ".28:0 .32:1.4 .37:0 .7:0 .74:2.2 .8:.6 .86:2.4 1.0:.8 1.25:0"), y=".18:0 .22:4 .3:0 .33:3 .4:0 .46:5 .52:2 .6:6 .8:3 .92:6 1.05:-2 1.2:0", roll=".18:0 .22:-4 .3:0 .33:3 .4:0 .5:-7 .66:-14 .76:-10 .9:6 1.02:-2 1.15:0", tn=".18:-20 .28:0 .42:-30 .7:-34 1.0:-12 1.2:0", tf=".3:-20 .4:0 .7:-26 .9:-30 1.2:0", lid=".2:-.6 .3:0 .44:-1 .62:0 1.06:0 1.12:1 1.2:0", head=".22:-4 .3:0 .5:-8 .7:-5 .92:6 1.05:0", tail=".22:8 .33:-8 .46:14 .6:-10 .8:12 1.0:-6 1.15:0", **fins(".22:-8 .33:8 .5:-22 .75:10 1.0:-6 1.15:0"))
    # Stanco: poca pressione: una turbina va, l'altra tossisce. Impaurito: motori indietro, pronto a scappare. Pronto: su di giri, trattenuto.
    do("stanco", 3.2, loop=True, y="0:-4 1.0:-6 1.6:-9 1.75:-3 2.2:-4", roll="0:4 1.0:7 1.6:10 1.75:2 2.2:3", head=wave(2.0, 0.2, 1, 7.0), lid="0:.5 1.2:.8 1.55:.9 1.72:.2 2.0:.5", tn="0:8 1.6:14 1.72:-10 2.0:6", tf=wave(3.0, 0.1, 1, 5.0), **jet("n", "0:-.7 1.3:-1.1 1.6:-1.2 1.68:.7 1.8:-.6 2.4:-.6"), **jet("f", wave(0.15, 0.0, 3, -0.5)), c1=wave(2.0, 0.1, 1, -3.0), tail=wave(4.0, 0.2, 1, -8.0), **fins(wave(2.0, 0.1, 1, 8.0)))
    do("teme", 1.0, loop=True, x=lambda p: -9.0 + 0.8 * np.sin(TAU * 16 * p), y=-2.0, roll=-7.0, neck=-6.0, head=12.0, tn=lambda p: 26.0 + 1.5 * np.sin(TAU * 12 * p), tf=lambda p: 24.0 + 1.5 * np.sin(TAU * 12 * p + 1), **jets(wave(0.25, 0.0, 6, -0.3)), c1=-6.0, tail=-14.0, **fins(18.0), lid="0:.15 .5:.15 .56:1 .64:.15")
    do("pronto", 0.8, loop=True, x=lambda p: -5.0 + 0.7 * np.sin(TAU * 14 * p), y=wave(1.5, 0.0, 1, 2.0), roll=-5.0, neck=-6.0, head=-3.0, **nozzles(wave(1.5, 0.0, 6, -20.0)), **jets(wave(0.2, 0.0, 4, 0.7)), c1=wave(2.0, 0.0, 2), tail=wave(5.0, 0.1, 2, -6.0), **fins(wave(2.0, 0.0, 2, 10.0)), lid=0.3)
    do("esulta", **jet("n", ".08:-.5 .14:1.6 .24:0 .32:1.3 .42:0 .55:0"), **jet("f", ".08:-.5 .22:1.6 .32:0 .4:1.3 .5:0"), y=".08:-4 .2:12 .3:8 .4:12 .52:-3 .62:0", roll=".08:4 .17:-13 .26:10 .35:-9 .45:7 .56:0", tn=".08:12 .16:-26 .4:-10 .56:0", tf=".14:12 .24:-26 .44:-10 .56:0", head=".08:6 .17:-7 .26:5 .35:-5 .5:0", tail=".1:-10 .2:18 .29:-16 .38:12 .52:0", lid=".18:0 .22:.8 .44:.8 .54:0", jaw=".16:7 .4:6 .54:0", **fins(".1:12 .2:-22 .34:8 .5:0"))
    do("trionfa", **jets(".1:-.7 .2:1.8 .34:.4 .46:-.6 .56:2.0 .8:1.2 .9:-.3 1.04:0"), y=".1:-6 .26:16 .42:2 .5:-2 .66:22 .84:12 1.04:0", roll=".1:6 .24:-20 .38:14 .48:10 .62:-30 .8:-16 .92:5 1.04:0", x=".48:-4 .66:5 .9:0", **nozzles(".1:20 .22:-30 .42:10 .56:-34 .8:-10 .92:16 1.04:0"), head=".1:6 .24:-8 .38:9 .62:-9 .86:4 1.0:0", c1=".24:-7 .4:9 .64:-9 .86:4 1.0:0", tail=".12:-12 .26:20 .42:-18 .66:22 .84:-10 1.02:0", jaw=".22:8 .4:2 .6:10 .8:8 .96:0", lid=".22:0 .28:.8 .4:0 .56:0 .62:.8 .82:.8 .94:0", **fins(".12:14 .26:-26 .44:16 .64:-30 .88:8 1.02:0"))
    do("sussulta", x=".07:-11 .3:-7 .6:0", y=".07:6 .2:0", roll=".07:-10 .2:5 .34:0", **nozzles(".06:28 .2:-8 .34:0"), **jets(".05:-.7 .12:1.1 .24:0"), head=".07:-8 .2:7 .4:0", tail=".08:-18 .22:10 .36:0", c1=".08:-6 .22:0", lid=".08:0 .13:1 .22:0", **fins(".07:22 .24:-6 .4:0"))
    settle(made)
    afloat(made, 12.0, bob=0.8, bobs=2)
    spin(made, ("wn", "wf"), {"": 1.6, "fermo": 1.0, "cammina": 2.0, "corre": 4.0, "galoppa": 5.0, "morde": ".34:5 .5:4 .6:0 .7:4 .9:2 1.15:1.4", "soffia": ".3:.4 .36:6 .56:5 .8:1", "chiama": ".3:3 .86:7 1.0:1", "piomba": ".3:5 .46:.3 .58:.3 .64:6 .8:1 1.0:4", "cade": "0:2 .2:1.5 .5:1 .8:.2 1.0:0", "si_rialza": "0:0 .18:.8 .3:.1 .44:2 .7:3 1.5:1.6", "stanco": 0.6, "teme": 3.0, "pronto": 4.0, "trionfa": 4.0})
    return stride(made, cammina=110.0, corre=240.0, galoppa=380.0)
