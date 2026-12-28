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


def eased(v, loop, soft=(1, 2, 3, 2, 1)):
    """Un getto e' aria: cresce e si spegne in fretta, ma mai da un fotogramma all'altro."""
    wide = np.concatenate([v[-3:-1], v, v[1:3]]) if loop else np.pad(v, 2, mode="edge")
    return np.convolve(wide, np.array(soft) / sum(soft), "valid")


def settle(made, far=0.2):
    """I getti restano appesi al mondo: quando il muso scende non si alzano dritti; spenti, rientrano del tutto. La turbina lontana
    sta su un perno corto: si inclina meno (far), se no se ne stacca."""
    for clip in made.values():
        t = clip["tracks"]
        n = len(t["body.y"])
        t["tf.giro"] = np.where((v := np.asarray(t.get("tf.giro", np.zeros(n)), float)) < 0, far * v, 0.7 * v)
        # Col seno chi fa un giro intero ritrova i getti com'erano.
        lean = np.maximum(np.degrees(np.sin(np.radians(np.asarray(t["body.giro"], float)))), -12.0)
        for bone in ("jn1", "jf1"):
            t[f"{bone}.giro"] = np.asarray(t.get(f"{bone}.giro", np.zeros(n)), float) - 0.6 * lean
        for name in ("jn1.lungo", "jn2.lungo", "jf1.lungo", "jf2.lungo"):
            if name in t:
                v = eased(np.asarray(t[name], float), clip["loop"])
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
    do("cammina", 1.6, loop=True, roll="0:7 .16:0 .45:9 .8:4 .96:10 1.3:3", y="0:-4 .25:3 .6:-1 .8:-3 1.05:4 1.4:0", x="0:0 .2:4 .7:-1 1.0:4", body_largo=wave(0.03, 0.2, 1), head="0:-3 .2:-7 .5:1 .8:-2 1.0:-7 1.3:0", c1="0:3 .2:-6 .5:5 .85:3 1.05:-5 1.35:4", tail="0:8 .24:-15 .55:12 .85:6 1.1:-14 1.4:10", tn="0:2 .15:-16 .5:-4 1.0:-9", tf="0:-9 .5:-2 .8:2 .95:-16 1.3:-4", **jet("n", "0:0 .1:1.3 .3:.4 .8:.1"), **jet("f", "0:.1 .3:0 .8:0 .9:1.3 1.1:.4"), **fins(wave(5.0, 0.2, 2, -10.0)))
    do("corre", 0.8, loop=True, roll="0:12 .1:5 .3:13 .4:10 .5:4 .7:14", y="0:-3 .12:2 .3:-1 .4:-2 .52:3 .7:-1", x="0:2 .12:6 .35:1 .52:6", head="0:-6 .12:-12 .3:-4 .4:-7 .52:-12 .7:-3", reach=3.0, c1=wave(6.0, 0.2, 2), tail=wave(14.0, 0.3, 2, -4.0), tn="0:-8 .1:-24 .35:-12", tf="0:-14 .4:-8 .5:-24 .72:-12", **jet("n", "0:.7 .07:1.8 .25:.9 .6:.6"), **jet("f", "0:.8 .35:.6 .47:1.8 .65:.9"), **fins(wave(5.0, 0.1, 2, -20.0)), sail=-4.0)
    do("galoppa", 0.5, loop=True, roll="0:17 .08:10 .22:16 .32:10 .42:16", y=wave(2.5, 0.0, 2), x="0:2 .08:7 .2:3 .32:7", head=wave(3.0, 0.1, 2, -11.0), reach=5.0, c1=wave(5.0, 0.2, 2), tail=wave(13.0, 0.3, 2, -6.0), tn="0:-16 .08:-27 .3:-18", tf="0:-20 .24:-16 .33:-27", **jet("n", "0:1.1 .06:2.2 .2:1.3"), **jet("f", "0:1.2 .25:1.1 .31:2.2 .42:1.3"), lid=0.3, **fins(wave(4.0, 0.0, 2, -28.0)), sail=-6.0)
    # Colpisce: gira le turbine, le manda su di giri tenendosi indietro, poi molla: parte tutto insieme. Impatto; inverte la spinta e frena.
    do("morde", x=".12:-3 .34:-12 .4:-13 .46:20 .56:23 .74:12 1.04:0", roll=".34:-8 .4:-7 .46:9 .56:12 .72:-7 .9:2 1.04:0", neck=".34:-9 .4:-10 .47:12 .6:6 .8:0", head=[".34:-9 .4:-9 .47:13 .58:5 .75:-4 .95:0"], squash=".46:0 .485:.07 .56:0", y=[".34:3 .46:-2 .72:4 .95:0", ".18~.38:0:.8:.022"], **nozzles(".1:14 .3:-20 .44:-22 .54:-10 .62:34 .78:28 1.0:0"), **jets(".1:-.4 .2:.2 .3:.7 .4:1.2 .5:.9 .57:-.5 .64:1.0 .78:.6 1.0:0"), lid=".3:.4 .46:.3 .48:1 .56:.2 .7:0", c1=".38:-5 .5:9 .68:-7 .9:0", tail=".38:-12 .5:22 .68:-16 .9:4 1.04:0", **fins(".38:14 .5:-22 .66:22 .9:0"), sail=".4:3 .5:-6 .7:3 .9:0")
    # Piomba: si impenna sui getti, in cima li spegne... silenzio, cade di muso... li riaccende a un palmo da terra. BUM.
    do("piomba", y=".12:-7 .3:2 .42:22 .54:27 .67:-5 .76:-3 .9:-3 1.08:12 1.26:0", roll=".3:-14 .42:-26 .54:12 .64:36 .68:33 .76:25 .9:22 1.06:-14 1.22:3 1.34:0", x=".3:-6 .54:2 .67:11 .9:7 1.2:0", squash=".64:-.04 .69:.13 .78:.02 .9:0", neck=".5:-5 .66:6 .76:-3 .95:0", head=".42:6 .6:-8 .68:12 .78:0 .95:0", **nozzles(".12:20 .3:-30 .45:-12 .55:0 .62:-16 .7:-10 .88:20 1.04:26 1.25:0"), **jets(".12:-.4 .24:1.2 .4:1.0 .47:-.85 .57:-.9 .62:1.4 .7:.4 .84:-.3 1.0:1.0 1.2:0"), c1=".3:-6 .54:-8 .72:12 .9:0", tail=".3:-14 .54:-16 .72:26 .86:-6 1.1:6 1.25:0", lid=".5:.4 .66:.3 .69:1 .8:.2 1.0:0", **fins(".3:18 .54:-26 .7:22 .95:-6 1.15:0"), sail=".7:-7 .82:3 1.0:0")
    # Soffia: punta tutte e due le turbine all'indietro... no, avanti: gira i motori e ti spara addosso il getto, e lui rincula.
    do("soffia", x=".24:4 .34:3 .4:-13 .55:-15 .95:0", roll=".24:8 .34:6 .42:-9 .55:-6 .8:0", **nozzles(".1:-10 .24:-34 .3:-34 .37:22 .56:18 .8:-4 1.0:0"), **jets(".12:-.5 .3:-.6 .35:1.7 .44:1.3 .55:1.4 .7:.1 .95:0"), head=".24:7 .34:5 .42:-5 .56:-2 .8:0", neck=".24:4 .4:-4 .7:0", y=[".24:-3 .42:4 .6:3 .9:0", ".36~.56:0:1.2:.022"], jaw=".2:0 .34:9 .55:6 .7:0", lid=".2:.5 .32:.5 .36:1 .55:.6 .7:0", tail=".3:10 .42:-18 .6:8 .8:0", c1=".3:4 .42:-7 .6:0", **fins(".3:-14 .42:24 .6:10 .85:0"), sail=".42:6 .6:0")
    # Posa: atterra in verticale: gira le turbine verso terra, si schiaccia sulla pancia, tocca e risale.
    do("posa", y=".16:12 .34:-15 .4:-11 .62:-14 .92:5 1.08:0", roll=".16:-15 .3:-8 .36:9 .62:8 .92:-6 1.05:0", tn=".14:-30 .3:-84 .62:-80 .9:-20 1.08:0", tf=".16:-24 .34:-40 .62:-38 .9:-12 1.08:0", **jets(".12:.4 .24:-.5 .34:-.3 .5:-.8 .62:-.6 .8:1.1 1.0:0"), head=".16:-6 .34:13 .62:11 .85:0", neck=".34:8 .62:7 .85:0", c1=".16:-6 .3:8 .62:6 .9:0", tail=".16:-14 .32:26 .62:20 .92:-8 1.05:0", lid=".3:.4 .36:1 .56:1 .72:0", squash=".3:0 .36:.09 .5:.03 .7:0", **fins(".16:-16 .36:34 .62:28 .9:0"), jaw=".36:7 .5:5 .65:0")
    # Chiama: tutto il gas da fermo: trema da capo a coda, il fischio sale, il muso si alza.
    do("chiama", rear=".12:-5 .3:14 .86:18 1.06:-3 1.2:0", y=".12:-5 .3:5 .86:9 1.06:-2 1.2:0", x=".3~.86:0:1.3:.02", **nozzles(".12:10 .28:-26 .86:-34 1.05:6 1.2:0"), **jets(".12:-.6 .28:.5 .5:.9 .7:1.2 .86:1.6 .95:-.4 1.1:0"), head=[".12:6 .3:-6 .86:-8 1.05:3 1.2:0", ".34~.86:0:1.2:.024"], jaw=".28:8 .86:10 1.0:0", lid=".28:.6 .86:.8 1.0:0", c1=".3:-6 .86:-8 1.06:4 1.2:0", tail=".3:-14 .86:-18 1.06:8 1.2:0", **fins(".3:-20 .86:-26 1.06:8 1.2:0"), sail=".3~.86:0:1.5:.03")
    # Incita: due sbuffi di clacson, sinistra e destra, e una virata a coltello.
    do("incita", tn=".2:-8 .5:-12 .57:30 .7:0 1.0:-20 1.3:0", tf=".6:-10 .71:30 .84:0 1.0:-14 1.3:0", **jet("n", ".3:-.5 .5:-.6 .56:1.5 .66:0 .86:-.3 .95:1.2 1.15:.4 1.35:0"), **jet("f", ".3:-.3 .64:-.6 .7:1.5 .8:0 .86:-.3 .95:1.2 1.15:.4 1.35:0"), roll=".2:7 .5:9 .57:-20 .65:-6 .71:18 .82:10 .98:-42 1.12:-30 1.36:0", y=".2:-6 .5:-8 .58:6 .66:-2 .72:6 .84:-5 1.0:24 1.14:18 1.38:0", x=".5:0 .58:-6 .72:4 .84:0 1.0:6 1.3:0", head=".5:-8 .58:12 .66:-4 .72:-12 .84:4 1.0:-9 1.25:0", squash=".5:.07 .58:-.03 .84:.07 .98:-.05 1.2:0", lid=".2:.5 .5:.5 .56:0 .9:0 .96:.8 1.1:.8 1.2:0", c1=".58:10 .72:-10 .84:8 1.0:-14 1.25:0", tail=".58:22 .72:-22 .86:18 1.0:-30 1.2:6 1.38:0", **fins(".5:16 .6:-22 .72:20 1.0:-36 1.3:0"), jaw=".94:0 1.0:14 1.15:10 1.3:0")
    # Colpito: una turbina perde un colpo e lui sbanda da una parte, dall'altra, dall'altra ancora, sempre meno.
    do("colpito", 1.0, x=".06:-21 .17:-11 .3:-18 .44:-5 .58:-7 .78:0", roll=".07:-34 .22:30 .36:-20 .5:12 .64:-5 .8:0", y=".08:6 .24:-9 .38:3 .52:-3 .68:0", **jet("n", ".05:-.9 .16:.9 .2:-.7 .28:.8 .33:-.5 .42:.7 .6:0"), **jet("f", ".06:.8 .2:.2 .4:.4 .6:0"), tn=".07:40 .22:-26 .36:18 .54:0", tf=".07:-10 .22:12 .4:0", neck=".06:-10 .2:8 .36:0", head=".06:-14 .2:12 .34:-7 .5:0", lid=".04:1 .2:1 .28:0 .34:1 .42:0", c1=".09:-16 .25:14 .4:-8 .56:0", tail=".1:-34 .26:28 .42:-16 .6:0", **fins(".07:38 .23:-28 .38:14 .55:0"), sail=".08:-9 .22:6 .38:0", squash=".05:.1 .13:-.05 .26:.03 .4:0", jaw=".06:14 .22:4 .4:0")
    # Schiva: turbine a terra e tutto il gas: si impenna e il corpo gli va dietro, trascinato in su.
    do("schiva", tn=".04:-70 .15:-60 .27:34 .42:0", tf=".04:-36 .14:-30 .26:20 .4:0", **jets(".03:1.6 .14:1.3 .22:-.4 .3:1.1 .46:0"), y=".04:-4 .15:28 .3:20 .5:0", x=".05:3 .15:-16 .3:-12 .5:0", roll=".05:12 .15:-54 .26:-40 .36:12 .46:-4 .52:0", head=".05:-8 .15:22 .27:14 .38:-6 .5:0", c1=".05:8 .16:-14 .34:4 .5:0", tail=".06:18 .17:-34 .32:22 .44:-8 .52:0", lid=".08:.5 .3:.3 .4:0", **fins(".13:44 .3:-20 .48:0"), squash=".04:.07 .14:-.05 .3:0")
    do("balza", y=".08:-9 .24:26 .32:22 .42:-9 .5:4 .6:0", squash=".08:.09 .15:-.05 .42:.11 .52:0", roll=".08:-6 .2:26 .28:14 .37:-30 .43:-10 .53:5 .64:0", tn=".08:-34 .18:-66 .28:-30 .36:-84 .44:-40 .6:0", tf=".08:-20 .12:-30 .28:-6 .36:-34 .44:-20 .6:0", **jets(".06:.8 .12:1.5 .22:.2 .3:-.4 .36:1.2 .44:.2 .6:0"), head=".08:6 .2:-14 .36:16 .43:12 .54:0", tail=".09:-14 .2:28 .3:8 .38:-32 .46:14 .58:0", c1=".09:-5 .2:14 .37:-14 .46:6 .58:0", **fins(".08:14 .18:-32 .3:6 .38:30 .46:20 .58:0"), lid=".38:0 .43:1 .52:0")
    # Cade: si spegne la vicina: sbanda; tossisce; si spegne l'altra. Un aereo senza motori: muso, pancia, e resta li' con le ali aperte e le turbine penzoloni.
    do("cade", x=".06:-9 .3:4 .46:10 .6:20 .8:23 1.0:23", y=".07:6 .2:0 .3:0 .44:-24 .5:-16 .58:-21 .66:-22 1.0:-22", roll=".07:-16 .18:26 .27:-14 .36:40 .44:40 .55:6 .66:8 .82:20 .9:16 1.0:17", **jet("n", ".05:.4 .1:-1.3 .16:.3 .2:-1.5 .3:-1.8 1.0:-1.8"), **jet("f", ".1:.6 .26:.8 .3:-.9 .34:.5 .38:-1.6 .5:-1.8 1.0:-1.8"), tn=".1:16 .2:-24 .45:14 .56:-40 .68:0 .84:52 .92:40 1.0:44", tn_y=".68:0 .84:-15 .92:-11 1.0:-13", tf=".2:14 .45:-10 .58:-20 .7:0 .86:60 1.0:50", neck=".3:-6 .44:-4 .58:5 .7:6 .84:14 1.0:13", head=".07:-12 .3:8 .45:-14 .58:9 .68:5 .84:2 1.0:2", squash=".43:0 .47:.1 .54:.02 .6:.1 .7:.05 1.0:.07", lid=".05:1 .14:0 .3:.4 .46:1 .54:.7 .62:1 1.0:1", c1=".2:14 .36:-12 .48:10 .6:-22 .72:-16 .86:-51 1.0:-49", tail=".1:-22 .22:28 .36:-26 .48:30 .6:-46 .72:-36 .86:-58 1.0:-54", fin=".1:30 .25:-26 .44:-34 .56:66 .66:52 .84:30 1.0:34", fin_far=".1:22 .25:-20 .44:-24 .56:150 .66:136 1.0:140", fin_far_y=".46:0 .56:10 1.0:10", vent=".1:22 .25:-20 .44:-26 .56:56 1.0:40", sail=".46:-6 .6:6 .68:0 .84:-50 .92:-38 1.0:-42", sail_y=".68:0 .84:-11 1.0:-11", jaw=".46:9 .54:2 .62:0 .7:3 .84:9 1.0:8")
    # Si rialza: l'avviamento: cof... cof cof... e si accende. Prima la vicina lo tira su storto, poi l'altra lo raddrizza.
    made["si_rialza"] = rise(r, made["cade"], 1.5, (0.62, 0.98), **jet("n", ".16:0 .2:1.7 .25:0 .4:0 .44:2.0 .49:.4 .54:2.4 .62:1.4 .9:.9 1.2:0"), **jet("f", ".28:0 .32:1.4 .37:0 .7:0 .74:2.2 .8:.6 .86:2.4 1.0:.8 1.25:0"), y=".18:0 .22:4 .3:0 .33:3 .4:0 .46:7 .52:7 .6:8 .8:3 .92:6 1.05:-2 1.2:0", roll=".18:0 .22:-4 .3:0 .33:3 .4:0 .5:-7 .66:-14 .76:-10 .9:6 1.02:-2 1.15:0", tn=".18:-20 .28:0 .42:-30 .7:-34 1.0:-12 1.2:0", tf=".3:-20 .4:0 .7:-26 .9:-30 1.2:0", lid=".2:-.6 .3:0 .44:-1 .62:0 1.06:0 1.12:1 1.2:0", head=".22:-4 .3:0 .5:-8 .7:-5 .92:6 1.05:0", tail=".22:8 .33:-8 .46:14 .6:-3 .8:12 1.0:-6 1.15:0", **fins(".22:-8 .33:8 .5:-22 .75:10 1.0:-6 1.15:0"))
    # Stanco: poca pressione: cala di muso, una turbina penzola e ogni tanto tossisce e lo tira su. Impaurito: si ritrae a motori indietro. Pronto: in partenza, muso basso e gas tirato.
    do("stanco", 3.2, loop=True, y="0:-9 1.0:-13 1.6:-18 1.76:-6 2.3:-8", roll="0:15 1.0:20 1.6:27 1.78:8 2.3:12", head=wave(3.0, 0.2, 1, 12.0), neck=4.0, lid="0:.5 1.2:.8 1.45:1 1.6:1 1.74:.2 2.1:.5", tn="0:26 1.6:40 1.74:-10 2.2:20", tf=wave(4.0, 0.1, 1, 9.0), **jet("n", "0:-.8 1.3:-1.3 1.6:-1.5 1.7:.7 1.85:-.6 2.4:-.7"), **jet("f", wave(0.15, 0.0, 3, -0.5)), c1=wave(3.0, 0.15, 1, -16.0), tail=wave(5.0, 0.25, 1, -30.0), jaw=wave(2.5, 0.0, 2, 6.0), squash=wave(0.02, 0.1, 2, 0.02), fin=wave(4.0, 0.1, 1, 30.0), fin_far=wave(4.0, 0.15, 1, -26.0), vent=wave(3.0, 0.2, 1, 18.0))
    do("teme", 1.0, loop=True, x=lambda p: -18.0 + 1.1 * np.sin(TAU * 11 * p), y="0:-11 .4:-11.5 .47:-6 .6:-5 .68:-13 .8:-11", roll="0:-25 .4:-25 .47:-17 .6:-16 .68:-26 .8:-25", neck=6.0, head=lambda p: 30.0 + 1.4 * np.sin(TAU * 11 * p + 2), reach=-4.0, tn=lambda p: 58.0 + 2.0 * np.sin(TAU * 12 * p), tf=lambda p: 34.0 + 1.5 * np.sin(TAU * 12 * p + 1), **jets(wave(0.25, 0.0, 6, -0.2)), c1=-18.0, tail=lambda p: -38.0 + 3 * np.sin(TAU * 11 * p), fin=lambda p: 44.0 + 2 * np.sin(TAU * 11 * p), fin_far=-36.0, vent=26.0, squash=0.05, lid="0:0 .5:0 .56:1 .64:0")
    do("pronto", 0.8, loop=True, x=lambda p: -10.0 + 0.8 * np.sin(TAU * 11 * p), y=wave(1.5, 0.0, 1, -1.0), roll=wave(1.0, 0.0, 1, 15.0), neck=5.0, head=-12.0, tn=wave(2.0, 0.0, 6, -52.0), tf=wave(1.5, 0.0, 6, -20.0), **jets(wave(0.2, 0.0, 4, 0.8)), c1=wave(2.0, 0.0, 2, 12.0), tail=wave(5.0, 0.1, 2, 20.0), **fins(wave(2.0, 0.0, 2, -26.0)), sail=-6.0, lid=0.4)
    do("esulta", **jet("n", ".08:-.5 .14:1.6 .24:0 .32:1.3 .42:0 .55:0"), **jet("f", ".08:-.5 .22:1.6 .32:0 .4:1.3 .5:0"), y=".08:-6 .18:26 .28:18 .38:26 .52:-5 .62:0", roll=".08:8 .17:-36 .27:24 .37:-26 .47:16 .58:0", x=".17:-6 .27:6 .37:-5 .47:3 .58:0", tn=".08:20 .17:-50 .28:10 .38:-34 .56:0", tf=".14:12 .24:-26 .44:-10 .56:0", head=".08:9 .17:-10 .27:-12 .37:8 .47:-6 .58:0", c1=".09:6 .19:-14 .29:14 .39:-10 .52:0", tail=".1:14 .2:-30 .3:28 .4:-22 .54:0", lid=".14:0 .2:1 .46:1 .54:0", jaw=".16:12 .4:10 .54:0", **fins(".1:18 .19:-36 .29:24 .39:-24 .54:0"), squash=".08:.08 .16:-.05 .4:0 .5:.07 .6:0")
    do("trionfa", **jets(".1:-.7 .17:1.8 .36:1.5 .5:.6 .6:1.4 .8:1.0 .92:-.3 1.04:0"), y=".1:-10 .2:16 .34:44 .48:26 .56:2 .7:18 .86:14 1.0:-4 1.08:0", x=".1:-4 .2:12 .34:0 .46:-14 .58:4 .75:4 1.0:0", roll=".1:10 .2:-50 .34:-190 .46:-310 .56:-364 .7:-392 .84:-388 .98:-356 1.06:-360 1.11:-360 1.12:-360", tn=".1:26 .2:-26 .5:-26 .62:-54 .84:-40 .96:12 1.06:0", tf=".1:14 .2:-24 .5:-20 .62:-30 .84:-20 1.04:0", head=".1:8 .2:-14 .46:-12 .58:8 .7:-12 .86:-8 1.0:4 1.08:0", c1=".12:8 .24:-16 .46:-16 .6:12 .74:-10 .9:0 1.0:0", tail=".12:14 .24:-26 .46:-24 .6:28 .74:-26 .9:10 1.04:0", jaw=".2:6 .56:4 .66:16 .84:14 .98:0", lid=".2:.4 .52:.4 .6:0 .66:1 .86:1 .96:0", **fins(".12:16 .24:-30 .5:-28 .6:20 .72:-38 .86:-30 1.02:0"), squash=".09:.09 .2:-.05 .54:.06 .66:-.04 .9:0")
    do("sussulta", x=".07:-16 .3:-11 .6:0", y=".06:8 .2:-14 .36:3 .5:0", roll=".07:-32 .2:16 .34:-7 .48:0", tn=".06:52 .2:-30 .36:8 .5:0", tf=".06:28 .2:-8 .34:0", **jets(".05:-.9 .14:-.9 .22:1.5 .36:0"), head=".07:-13 .2:12 .34:-4 .46:0", tail=".08:-34 .22:26 .36:-8 .5:0", c1=".08:-14 .22:12 .36:0", lid=".08:0 .13:1 .22:0", **fins(".07:36 .22:-24 .4:0"), squash=".04:.07 .1:-.06 .22:.05 .36:0")
    settle(made)
    afloat(made, 12.0, bob=0.8, bobs=2)
    spin(made, ("wn", "wf"), {"": 1.6, "fermo": 1.0, "cammina": 2.0, "corre": 4.0, "galoppa": 5.0, "morde": ".34:5 .5:4 .6:0 .7:4 .9:2 1.15:1.4", "soffia": ".3:.4 .36:6 .56:5 .8:1", "chiama": ".3:3 .86:7 1.0:1", "piomba": ".3:5 .46:.3 .58:.3 .64:6 .8:1 1.0:4", "cade": "0:2 .2:1.5 .5:1 .8:.2 1.0:0", "si_rialza": "0:0 .18:.8 .3:.1 .44:2 .7:3 1.5:1.6", "stanco": 0.6, "teme": 3.0, "pronto": 4.0, "trionfa": 4.0})
    return stride(made, cammina=110.0, corre=240.0, galoppa=380.0)
