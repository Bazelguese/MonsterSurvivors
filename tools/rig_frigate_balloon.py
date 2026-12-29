"""Fregata, stadio 1: un pallone permaloso. Prima di fare qualunque cosa si gonfia, e piu' e' offeso piu' si gonfia; dopo, si sgonfia. Colpisce
di pancia, col pallone, e ci rimbalza via; sputa una palla di fuoco sola, trattenuta finche' puo'; piomba rotolando e rimbalzando sulla sacca;
corre a balzi come una palla. Le alucce sbattono fortissimo e non servono a niente. Per schivare si sgonfia di colpo; se lo colpiscono la sacca
si ammacca e lui finisce seduto; quando sviene l'aria gli esce tutta e resta di schiena, zampette in su, la sacca floscia di lato."""

import numpy as np

from rig_core import step
from rig_four import TAU, gait, later, layers, rise
from rig_frigate import GONE, Place, carry, count, flicker, grown, lasting, line, on_floor, scale, writer
from rig_moves import RATE, wave

MOUTH = (60, 62)        # da dove esce il fuoco, fra le due meta' del becco
ROUND = [(88 + 69 * np.cos(a), 137 + 69 * np.sin(a)) for a in np.arange(0, TAU, TAU / 16)]
# I punti che toccano terra: il giro della sacca, la pancia, la testa, il becco, le ali e la coda.
POINTS = [("sac2" if x < 108 else "sac", x, y) for x, y in ROUND if x < 140] + [("body", 50, 196), ("body", 66, 206), ("body", 125, 224), ("body", 150, 228), ("body", 185, 224), ("body", 205, 200), ("body", 214, 170), ("head", 175, 60), ("head", 140, 52), ("head", 198, 90), ("head", 16, 60), ("head", 50, 42),
                                                                                  ("wn2", 226, 192), ("wn2", 185, 206), ("wf1", 6, 150), ("tail1", 252, 148), ("tail2", 252, 188)]
OWN = {"air": 1.0, "tall": 1.0, "wide": 1.0, "glow": 1.0, "lick": 0.0}


def flap(much, rate, base=0.0):
    """Le alucce che sbattono: gradi, volte al secondo (o al giro, se il movimento gira in tondo)."""
    near = lambda p, late=0.0: base + much * np.sin(TAU * (rate * p - late))
    return {"wn1": near, "wn2": lambda p: 0.5 * near(p, 0.12), "wf1": lambda p: -0.7 * near(p, 0.05)}


def wings(how, tip=0.35, lag=0.015):
    """Le due ali da una riga: + = su."""
    from rig_four import scaled
    return {"wn1": how, "wn2": scaled(later(how, lag), tip), "wf1": scaled(later(how, lag / 2), -0.8)}


def clips(r, bones):
    balls = {}

    def finish(title, clip, lines):
        t, n = clip["tracks"], count(clip)
        get = lambda name: lasting(clip, lines[name], OWN[name]) if isinstance(lines.get(name), str) else line(clip, lines.get(name, OWN[name]))
        air, tall, wide, glow, lick = (get(name) for name in OWN)
        for bone in ("sac", "sac2"):
            scale(clip, bone, air * tall, air * wide)
        # Molto gonfia scende un po': cosi' non spunta sopra la testa quando il becco si abbassa.
        t = clip["tracks"]
        t["sac.y"] = t.get("sac.y", 0.0) - 38.0 * np.clip(air * tall - 1.08, 0, 1)
        # Il fuoco: due strati piu' uno che esce quando divampa, ognuno col suo passo.
        for bone, rate, late, much, bend, size in (("fire", 1.7, 0.0, 0.07, 3.0, glow), ("core", 2.3, 0.3, 0.11, 6.0, glow), ("lick", 2.9, 0.6, 0.10, 5.0, np.minimum(lick, 0.95))):
            up, fat, lean = flicker(clip, bone, rate, late, much, bend)
            size = np.minimum(size, 1.36)
            scale(clip, bone, air * tall * size * up, air * wide * size * fat)
            t[f"{bone}.giro"] = t.get(f"{bone}.giro", 0.0) + lean
        # L'ala lontana sta accanto alla sacca: rientra quando si svuota, la spinge fuori quando si gonfia.
        far = np.where(air < 1, 78.0 * (1 - air), -56.0 * (air * wide - 1)) + line(clip, lines.get("hide", 0.0))
        a = np.radians(t["body.giro"])
        t["wf1.x"], t["wf1.y"] = -far * np.cos(a), far * np.sin(a)
        for bone in ("ball", "puff", "puff2"):
            t[f"{bone}.lungo"], t[f"{bone}.largo"] = np.full(n, GONE), np.full(n, 1.4 * GONE)
        on_floor(clip, bones, POINTS, 247.0 if title == "colpito" else 250.0, lying=lines.get("lying"))

    made, do = writer(r, finish)

    def ball(title, start, fly, size, turn="0:0"):
        """La palla di fuoco: esce dalla bocca a start; fly = (quanto va avanti, quanto sale) da li', size = quanto e' grande."""
        clip = made[title]
        n = count(clip)
        x, y = Place(clip["tracks"], bones, n).point("head", MOUTH)
        k = int(start * RATE)
        out = np.arange(n) >= k
        x, y = np.where(out, x[k], x), np.where(out, y[k], y)
        up, fat, lean = flicker(clip, "ball", 5.0, 0.0, 0.08, 4.0)
        much = line(clip, size)
        scale(clip, "ball", much * up, much * fat)
        carry(clip, bones, "ball", (x - line(clip, fly[0]), y - line(clip, fly[1])), line(clip, turn) + lean)

    def smoke(title, bone, at, start, long, way, size=1.0):
        """Uno sbuffo d'aria calda dalla bocca: nasce, cresce, se ne va verso way (avanti, in su) e sparisce."""
        clip = made[title]
        n = count(clip)
        when = np.arange(n) / RATE
        x, y = Place(clip["tracks"], bones, n).point("head", at)
        k = min(int(start * RATE), n - 1)
        u = np.clip((when - start) / long, 0, 1)
        much = size * step(0, 0.3, u) * (0.6 + 0.5 * u) * (1 - step(0.6, 1.0, u)) * (when >= start)
        scale(clip, bone, much)
        carry(clip, bones, bone, (x[k] - way[0] * (1 - (1 - u) ** 2), y[k] - way[1] * (1 - (1 - u) ** 2)), 30.0 * u)

    # Fermo: trattiene il fiato, offeso: si gonfia, stringe gli occhi, resiste... e gli scappa uno sbuffo; poi si scrolla le alucce.
    do("fermo", 5.2, loop=True, squash=[wave(0.012, 0.0, 3), "0:0 1.4:0 2.3:-.04 2.9:-.04 3.05:.06 3.3:0 5.2:0"], head=[wave(1.2, 0.2, 3), "0:0 1.4:0 2.3:-7 2.9:-8 3.05:8 3.4:2 4.0:0 5.2:0"], roll=["0:0 1.4:0 2.3:-3 2.9:-3 3.05:3 3.4:0 5.2:0"], jaw="0:0 2.98:0 3.05:16 3.25:8 3.4:0 5.2:0", **layers(wings("0:0 1.4:0 2.3:14 2.9:16 3.1:-4 3.4:0 4.0:0 5.2:0"), {"wn1": lambda p: 10 * np.sin(TAU * 40 * p) * step(0.78, 0.8, p) * step(0.92, 0.9, p), "wf1": lambda p: -8 * np.sin(TAU * 40 * p + 1) * step(0.78, 0.8, p) * step(0.92, 0.9, p)}),
       tail1=[wave(2.0, 0.1, 3), "0:0 4.0:0 4.1:14 4.25:-10 4.4:12 4.6:-6 4.8:0 5.2:0"], tail2=[wave(2.0, 0.2, 3), "0:0 4.0:0 4.12:10 4.28:-10 4.44:8 4.64:-4 4.82:0 5.2:0"], lid="0:.12 .8:.12 .86:1 .94:1 1.02:.12 1.6:.3 2.3:.72 2.9:.85 3.0:.1 3.6:.1 3.66:1 3.74:1 3.82:.12 5.2:.12", sac=[wave(1.2, 0.3, 3)], extra={"air": [lambda p: 1 + 0.02 * np.sin(TAU * 3 * p), "0:0 1.4:0 2.3:.13 2.9:.17 3.05:-.12 3.2:-.02 3.32:-.05 3.6:0 5.2:0"], "glow": "0:1 1.4:1 2.6:1.2 2.95:1.28 3.1:.75 3.6:1 5.2:1", "tall": "0:1 2.95:1 3.05:.94 3.15:1.06 3.26:.97 3.4:1 5.2:1"})
    smoke("fermo", "puff", (30, 60), 3.03, 0.8, (54, 26), 0.6)
    # Va: a passettini, dondolando tutto; la sacca va dall'altra parte. Corre: a gambette sotto quel pallone, le ali che frullano per niente.
    made["cammina"] = gait(r, 0.56, (0.0, 0.5), 0.56, 26.0, 11.0, curl=26.0, y=wave(2.4, 0.12, 2, 1.0), x=wave(1.2, 0.0, 2), roll=wave(5.0, 0.05, 1, 1.0), head=wave(3.0, 0.3, 1), sac=wave(-4.0, 0.2, 1), tail1=wave(7.0, 0.3, 1), tail2=wave(7.0, 0.4, 1), lid=0.2, **flap(6.0, 2, 3.0))
    finish("cammina", made["cammina"], {"tall": wave(0.03, 0.2, 2, 1.0), "wide": wave(-0.025, 0.2, 2, 1.0)})
    made["corre"] = gait(r, 0.4, (0.0, 0.5), 0.36, 44.0, 20.0, curl=44.0, late=0.7, y=wave(6.0, 0.12, 2, 5.0), x=3.0, roll=wave(6.0, 0.05, 1, 9.0), head=wave(4.0, 0.3, 2, -9.0), sac=wave(5.0, 0.35, 2), tail1=wave(10.0, 0.3, 2, 8.0), tail2=wave(10.0, 0.4, 2, 6.0), lid=0.35, **flap(24.0, 4, 24.0))
    finish("corre", made["corre"], {"tall": wave(0.07, 0.35, 2, 1.0), "wide": wave(-0.05, 0.35, 2, 1.0), "glow": wave(0.08, 0.1, 2, 1.1)})
    # Galoppa: una palla che rimbalza: batte a terra con la sacca, si schiaccia, e vola via con le zampette all'aria.
    do("galoppa", 0.5, loop=True, back=1.0, tumble=1.0, x="0:0 .25:4 .5:0", y="0:-4 .035:-6 .07:0 .16:46 .26:62 .36:48 .46:8 .5:-4", roll="0:30 .06:24 .2:-14 .32:4 .44:28 .5:30", squash="0:.05 .035:.09 .1:-.05 .26:0 .46:-.03 .5:.05", head="0:-14 .04:-22 .1:4 .26:-6 .42:-12 .5:-14", hn_x="0:-10 .12:-16 .28:-4 .42:-12 .5:-10", hf_x="0:-6 .12:-14 .28:4 .42:-8 .5:-6", hn_y="0:24 .04:24 .12:2 .26:8 .42:12 .5:24", hf_y="0:24 .04:24 .12:2 .26:10 .42:12 .5:24", hn_g=wave(16.0, 0.2, 2, 14.0), hf_g=wave(16.0, 0.6, 2, 14.0), tail1="0:18 .06:26 .2:-12 .4:14 .5:18", tail2="0:12 .06:20 .2:-14 .4:10 .5:12", sac="0:0 .1:-6 .3:3 .5:0", lid="0:.8 .06:1 .14:.3 .4:.3 .5:.8", **flap(30.0, 5, 34.0),
       extra={"air": 1.12, "tall": "0:.86 .035:.74 .09:1.14 .16:.95 .24:1.04 .34:1 .46:1.04 .5:.86", "wide": "0:1.1 .035:1.2 .09:.9 .16:1.04 .24:.97 .34:1 .46:.98 .5:1.1", "glow": "0:1.2 .06:1.35 .25:1.1 .5:1.2"})
    made["galoppa"]["stride"] = 500.0
    made["cammina"]["stride"], made["corre"]["stride"] = 26.0 / 0.56, 44.0 / 0.36
    # Colpisce: si gonfia fino a scoppiare, tirandosi indietro in punta di piedi... e parte di pancia: panciata col pallone, che si ammacca e lo
    # rispedisce indietro a saltelli.
    do("morde", x=".12:-6 .3:-30 .36:-34 .46:58 .5:56 .62:4 .74:-24 .84:-22 .96:-6 1.08:0", y=".12:-5 .28:4 .36:2 .41:24 .46:22 .5:20 .6:30 .7:14 .75:0 .8:-5 .88:8 .96:0", rear=".12:-5 .3:20 .36:23 .46:26 .52:20 .62:-8 .75:10 .86:-3 1.0:0", squash=".12:.06 .3:-.06 .36:-.07 .46:.04 .5:.1 .6:-.04 .76:.1 .88:-.02 1.0:0", head=".12:6 .3:-12 .36:-14 .46:-20 .52:10 .62:-12 .76:10 .9:-3 1.05:0", back=".36:0 .39:1 .7:1 .75:0", hn_x=".36:0 .46:20 .6:14 .75:-24 .84:-24 .9:0", hf_x=".36:0 .46:28 .6:8 .75:-22 .9:-22 .97:0", hn_y=".36:0 .46:12 .6:4 .74:0 .84:0 .87:9 .9:0", hf_y=".36:0 .46:16 .6:6 .74:0 .9:0 .935:9 .97:0", hn_g=".36:0 .46:-36 .62:20 .74:0", hf_g=".36:0 .46:-40 .62:24 .74:0", **wings(".12:-4 .3:44 .36:48 .43:-30 .5:-34 .58:60 .64:10 .7:58 .78:-10 .9:8 1.05:0"), tail1=".3:-20 .4:26 .52:-20 .64:14 .78:-14 .92:6 1.05:0", tail2=".3:-16 .42:24 .54:-20 .66:14 .8:-12 .94:5 1.06:0",
       lid=".1:.4 .28:.95 .36:1 .41:.2 .46:.9 .56:1 .66:.4 .9:.3 1.1:0", sac=".3:-4 .46:6 .52:-8 .6:5 .7:-3 .85:0", extra={"air": ".12:.92 .3:1.42 .36:1.48 .46:1.4 .56:1.24 .68:1.1 .8:.9 .92:1.04 1.05:1", "tall": ".36:1 .44:.98 .485:1.0 .54:.8 .6:1.1 .67:.95 .76:1.08 .86:.97 1.0:1", "wide": ".36:1 .43:1.02 .485:.76 .54:1.08 .6:.92 .67:1.06 .76:.94 .86:1.03 1.0:1", "glow": ".3:1.12 .36:1.2 .46:1.45 .56:1.2 .8:.8 1.05:1", "lick": ".3:0 .4:.5 .47:1.05 .56:.6 .66:0"})
    # Piomba: si carica come una molla, salta facendo una capriola intera e viene giu' di sacca: si spiaccica, rimbalza, e atterra in piedi.
    do("piomba", tumble=1.0, y=".14:-14 .26:-20 .34:12 .46:62 .56:66 .62:48 .68:-4 .71:-8 .76:8 .84:40 .9:34 1.0:0 1.05:-8 1.14:0", x=".26:-6 .5:14 .68:30 .84:14 1.0:2 1.1:0", roll=".14:5 .26:10 .32:0 .4:70 .54:290 .62:400 .68:426 .72:424 .84:350 .94:352 1.0:366 1.1:360 1.4:360", squash=".14:.08 .26:.18 .33:-.1 .5:0 .64:-.05 .7:.16 .77:-.06 .9:0 1.03:.14 1.12:-.02 1.22:0", head=".26:12 .34:-10 .5:14 .62:-10 .68:-24 .74:-30 .86:-4 1.02:12 1.14:-4 1.26:0", back=".29:0 .33:1 .98:1 1.0:0", hn_x=".3:0 .5:14 .66:-14 .8:-16 .96:0", hf_x=".3:0 .5:18 .66:-10 .8:-6 .96:0", hn_y=".3:0 .45:16 .66:18 .82:-2 .96:0", hf_y=".3:0 .45:18 .66:20 .82:-2 .96:0", hn_g=".3:0 .4:40 .54:290 .62:400 .68:440 .84:330 1.0:360 1.4:360", hf_g=".3:0 .4:40 .54:290 .62:400 .68:446 .84:320 1.0:360 1.4:360",
       **wings(".14:10 .26:34 .33:-34 .42:20 .6:30 .7:64 .76:-6 .82:56 .88:-4 .94:52 1.02:-14 1.14:8 1.26:0"), tail1=".26:14 .34:-20 .6:-14 .7:26 .8:-10 1.03:18 1.16:-6 1.28:0", tail2=".26:10 .34:-20 .6:-14 .7:24 .8:-10 1.03:18 1.16:-6 1.28:0", lid=".14:.3 .26:.6 .32:.2 .6:.4 .66:1 .78:1 .86:.2 1.02:1 1.1:.2 1.2:0", sac=".68:6 .78:-6 .9:3 1.03:-5 1.15:2 1.26:0", extra={"air": ".26:1.18 .4:1.26 .6:1.36 .72:1.34 .9:1.12 1.1:1", "tall": ".14:.95 .26:.84 .33:1.1 .45:1 .64:.95 .7:1.26 .77:.88 .84:1.05 .92:1.04 1.03:.82 1.12:1.08 1.22:.98 1.3:1", "wide": ".26:1.1 .33:.93 .45:1 .64:1.08 .7:.7 .77:1.18 .84:.93 .92:.98 1.03:1.12 1.12:.96 1.3:1", "glow": ".26:1.1 .6:1.2 .7:1.5 .9:1.1 1.1:1", "lick": ".6:0 .7:1.1 .8:.5 .88:0"})
    # Soffia: trattiene, trattiene, la sacca trema tutta... e sputa UNA palla grossa; il rinculo lo fa sedere, sgonfio.
    do("soffia", x=[".1:-3 .22:-14 .3:-16 .36:16 .42:10 .56:-22 .7:-16 .95:0", ".18~.31:0:1.6:.03"], y=".1:-3 .22:4 .3:3 .36:0 .5:-14 .62:-22 .74:-10 .9:3 1.0:0", rear=".1:0 .22:15 .3:18 .36:-16 .44:-6 .56:18 .7:12 .92:-3 1.04:0", squash=".22:-.06 .3:-.07 .36:.02 .5:.06 .62:.12 .8:.02 1.0:0", head=[".1:-4 .22:10 .3:14 .355:-14 .44:-20 .56:-6 .7:10 .9:-3 1.05:0", ".18~.31:0:2.5:.03"], jaw=".3:0 .345:32 .48:28 .6:12 .7:16 .85:6 1.0:0", hn_x=".5:0 .56:12 .84:12 .92:0", hn_y=".5:0 .53:8 .56:0 .84:0 .88:8 .92:0", hf_x=".46:0 .52:18 .88:18 .97:0", hf_y=".46:0 .49:9 .52:0 .88:0 .925:8 .97:0", **wings(".12:8 .22:46 .3:52 .36:-24 .46:40 .56:-8 .7:-20 .9:4 1.05:0"), tail1=".22:-14 .3:-18 .37:24 .56:-20 .75:8 .95:0", tail2=".22:-12 .3:-16 .38:22 .58:-18 .78:8 .97:0", lid=".1:.4 .2:.95 .31:1 .36:0 .54:.1 .62:.8 .8:.7 1.0:0", sac=["0:0 .22:-3 .36:8 .46:-6 .56:4 .7:0", ".16~.31:0:2.4:.03"],
       extra={"air": ".06:.95 .22:1.4 .31:1.46 .36:1.12 .42:.74 .52:.8 .6:.7 .75:.76 .92:1.05 1.02:1", "tall": ".2:1 .26:.9 .32:.88 .37:.9 .43:1.12 .5:.94 .58:1.1 .7:1.04 .9:1", "wide": ".31:1 .37:1.12 .43:.92 .5:1.05 .6:.96 .9:1", "glow": ".1:1 .22:1.3 .31:1.45 .37:.6 .6:.55 .8:.75 1.0:1", "lick": ".12:0 .22:.5 .31:1.0 .36:0"})
    ball("soffia", 0.35, (".34:0 .38:26 .48:64 .62:92 .74:106 .84:112 1.0:112", ".34:0 .5:-4 .72:-16 .84:-20 1.0:-20"), ".325:0 .37:.45 .45:1.1 .6:1.22 .7:1.28 .76:1.3 .83:0")
    # Posa: spinge, spinge, e gli scivola fuori dal becco una brace piccola, che depone davanti a se' e guarda con sospetto.
    do("posa", x=".12:-4 .24:-6 .36:10 .6:12 .84:-6 1.0:0", y=".12:3 .24:2 .36:-16 .5:-20 .64:-15 .84:3 1.0:0", kneel=".12:-4 .24:-8 .36:17 .5:21 .64:18 .84:-5 1.0:0", squash=".24:-.04 .36:.08 .5:.06 .84:-.02 1.0:0", head=".12:-4 .24:-8 .36:12 .46:9 .54:15 .64:10 .84:-8 1.0:0", jaw=".24:0 .34:24 .5:26 .58:8 .66:0", **wings(".12:6 .24:-6 .36:28 .5:34 .64:20 .84:-5 1.0:0"), tail1=".24:-8 .4:22 .6:16 .84:-8 1.0:0", tail2=".24:-8 .42:20 .62:14 .86:-8 1.02:0", lid=".12:.3 .24:.8 .34:.9 .42:.3 .62:.3 .72:.75 .9:.7 1.05:0", sac=".24:-3 .36:7 .5:3 .64:5 .84:-3 1.0:0", extra={"air": ".12:1.02 .24:1.2 .34:1.02 .42:.84 .6:.88 .84:1.04 1.0:1", "tall": ".24:1 .36:.86 .5:.9 .7:1 1.0:1", "wide": ".24:1 .36:1.08 .5:1.04 .7:1 1.0:1", "glow": ".24:1.25 .36:.8 .6:.85 .9:1"})
    clip = made["posa"]
    n = count(clip)
    mx, my = Place(clip["tracks"], bones, n).point("head", MOUTH)
    down = line(clip, ".34:0 .46:1 .5:.94 .54:1 1.0:1")
    k = int(0.36 * RATE)
    up, fat, lean = flicker(clip, "ball", 4.0, 0.0, 0.12, 6.0)
    much = line(clip, ".3:0 .38:.42 .46:.5 .52:.56 .9:.5 1.04:0")
    scale(clip, "ball", much * up, much * fat)
    out = np.arange(n) >= k
    carry(clip, bones, "ball", (np.where(out, mx[k], mx) - 4 * down, np.where(out, my[k], my) * (1 - down) + 216 * down), 64.0 + lean)
    # Chiama: tre strombazzate al cielo: a ognuna la sacca si svuota nel becco e si riempie, e lui salta sul posto.
    honk = lambda a, b, c, last: " ".join(f"{t0 + d:.3f}:{v}" for t0 in (0.28, 0.5, 0.72) for d, v in ((-0.07, a), (0.0, b), (0.07, c))) + last
    do("chiama", x=".14:3 .28:-6 .8:-6 1.0:0", y=honk(-9, 12, 2, " .92:0 1.02:-4 1.14:0"), rear=".12:-6 " + honk(9, 25, 17, " 1.0:-3 1.14:0"), back=".22:0 .26:.8 .3:.8 .345:0 .44:0 .48:.8 .52:.8 .565:0 .66:0 .7:.8 .74:.8 .785:0", squash=honk(.09, -.08, .02, " 1.0:.04 1.14:0"), head=".12:10 " + honk(-4, -24, -14, " 1.0:6 1.14:0"), jaw=".19:0 " + honk(2, 34, 14, " .9:0"), **wings(".12:-8 " + honk(4, 52, 20, " 1.0:-6 1.14:0")), tail1=honk(10, -20, 0, " 1.0:6 1.14:0"), tail2=honk(8, -20, 0, " 1.0:6 1.14:0"), lid=".12:.3 .24:.9 .8:1 .95:.2 1.1:0", sac=honk(-4, 6, -3, " 1.0:0"),
       extra={"air": ".12:1.05 .21:1.36 .28:1.02 .36:1.14 .43:1.4 .5:1.02 .58:1.16 .65:1.46 .73:.9 .82:.86 1.0:1.04 1.12:1", "tall": ".28:1.1 .34:.94 .43:.98 .5:1.1 .56:.94 .65:.98 .72:1.12 .8:.94 .95:1", "wide": ".28:.94 .34:1.04 .43:1.02 .5:.94 .56:1.04 .65:1.02 .72:.92 .8:1.04 .95:1", "glow": ".21:1.2 .28:1.4 .36:1 .43:1.2 .5:1.4 .58:1 .65:1.3 .72:1.5 .85:.9 1.1:1", "lick": ".22:0 .29:.7 .36:.1 .44:.2 .51:.8 .58:.1 .66:.2 .73:1 .84:0"})
    # Incita: pesta i piedi: uno, due, uno, due, e poi un salto con tutta la sacca per aria. Se non vi muovete si arrabbia.
    do("incita", y=".1:-6 .2:5 .28:-6 .38:5 .46:-6 .55:5 .64:-6 .74:4 .84:-15 .98:52 1.12:4 1.17:-12 1.28:3 1.4:0", rear=".2:4 .84:-10 .96:16 1.1:4 1.17:-6 1.32:0", roll=".1:0 .2:-6 .28:0 .38:6 .46:0 .55:-6 .64:0 .74:6 .84:0", squash=".1:.05 .2:-.03 .28:.05 .38:-.03 .46:.05 .55:-.03 .64:.05 .74:-.03 .84:.14 .96:-.08 1.17:.14 1.28:-.02 1.4:0", head=".1:6 .2:-5 .28:6 .38:-5 .46:6 .55:-5 .64:6 .74:-5 .84:12 .96:-18 1.1:-8 1.17:10 1.3:-3 1.42:0", hf_y=".12:0 .2:20 .27:0 .47:0 .55:20 .62:0", hf_g=".12:0 .2:-24 .27:0 .47:0 .55:-24 .62:0", hn_y=".3:0 .38:20 .45:0 .66:0 .74:20 .81:0", hn_g=".3:0 .38:-24 .45:0 .66:0 .74:-24 .81:0", back=".87:0 .9:1 1.09:1 1.13:0", jaw=".88:0 .96:26 1.12:18 1.24:0",
       **layers(wings(".1:0 .84:-14 .96:62 1.1:40 1.17:-8 1.3:5 1.42:0"), {"wn1": ".08~.8:12:20:.045", "wf1": ".1~.8:-10:16:.045"}), tail1=".1:10 .28:-8 .46:10 .64:-8 .84:16 .96:-24 1.17:18 1.32:-5 1.44:0", tail2=".1:-8 .28:10 .46:-8 .64:10 .84:14 .98:-24 1.19:18 1.34:-5 1.46:0", lid=".1:.5 .84:.6 .92:.1 1.12:.1 1.18:.8 1.3:.2 1.42:0", sac=".1:4 .28:-5 .46:5 .64:-5 .84:4 .96:-6 1.17:7 1.28:-3 1.4:0", extra={"air": ".1:1.03 .5:1.12 .84:1.3 .96:1.24 1.17:1.18 1.4:1", "tall": ".1:.95 .2:1.05 .28:.95 .38:1.05 .46:.95 .55:1.05 .64:.94 .74:1.05 .84:.86 .95:1.12 1.05:.97 1.17:.8 1.26:1.1 1.35:.98 1.44:1", "wide": ".1:1.03 .2:.97 .28:1.03 .38:.97 .46:1.03 .55:.97 .64:1.03 .74:.97 .84:1.09 .95:.94 1.17:1.14 1.26:.95 1.44:1", "glow": ".5:1.1 .84:1.2 .96:1.5 1.2:1.1 1.44:1", "lick": ".84:0 .96:1.15 1.08:.7 1.2:0"})
    # Colpito: la sacca si ammacca tutta, lui vola indietro e finisce seduto, la sacca che balla come un budino; poi si tira su, offesissimo.
    do("colpito", 1.1, x="^.05:-14 .16:-44 .24:-50 .6:-48 .78:-20 .96:0", y="^.05:6 .12:20 .22:-24 .27:-28 .34:-22 .4:-26 .6:-24 .74:6 .84:-4 .94:0", rear="^.05:20 .14:40 .24:26 .32:32 .44:28 .6:24 .76:-10 .9:4 1.02:0", squash="^.05:-.1 .22:.1 .28:.16 .36:.04 .6:.07 .74:-.06 .9:0", head="^.05:26 .13:-24 .25:20 .34:4 .44:12 .6:8 .76:-12 .9:4 1.04:0", jaw="^.05:26 .2:18 .3:4 .4:8 .52:0", back=".02:0 .06:1 .18:1 .24:.3 .62:.3 .7:0", hn_x=".04:0 .16:20 .24:16 .62:16 .8:-10 .92:0", hf_x=".04:0 .16:30 .24:28 .66:28 .84:-6 .98:0", hn_y=".04:0 .16:20 .25:7 .3:12 .36:9 .6:11 .7:13 .8:0", hf_y=".04:0 .16:26 .25:8 .3:16 .37:6 .62:6 .74:12 .84:0", hn_g=".04:0 .16:-50 .25:-34 .6:-34 .78:0", hf_g=".04:0 .16:-60 .26:-44 .62:-44 .82:0",
       **wings("^.05:66 .14:30 .22:60 .3:-26 .4:-10 .6:-18 .74:44 .86:-6 1.0:0"), tail1="^.05:-24 .16:20 .26:-10 .4:0 .74:14 .88:-6 1.02:0", tail2="^.05:-24 .16:20 .27:-6 .4:0 .74:14 .88:-6 1.02:0", lid="^.04:1 .34:1 .42:.4 .5:.5 .56:1 .64:1 .74:.6 1.0:.3 1.1:0", sac="^.05:-10 .13:12 .22:-12 .3:10 .38:-7 .46:5 .56:-2 .7:0", extra={"air": "^.05:.98 .16:.92 .5:.84 .64:.86 .84:1.2 .96:1.06 1.08:1", "tall": "^.05:1.08 .12:.8 .19:1.2 .27:.78 .34:1.14 .41:.9 .48:1.07 .56:.96 .66:1", "wide": "^.05:.52 .12:1.24 .19:.84 .27:1.16 .34:.88 .41:1.08 .48:.95 .56:1.03 .66:1", "glow": "^.05:.5 .3:.7 .6:.7 .84:1.3 1.05:1"})
    smoke("colpito", "puff", (30, 56), 0.07, 0.42, (40, 40), 0.8)
    # Schiva: fsss! si sgonfia di colpo e diventa la meta': il colpo passa sopra. Poi si rigonfia, pop.
    do("schiva", x=".04:3 .13:-18 .32:-22 .44:-4 .55:0", y=".04:3 .13:-26 .3:-28 .4:6 .48:-3 .55:0", rear=".13:-6 .3:-8 .4:8 .55:0", squash=".04:-.03 .13:.2 .3:.22 .39:-.08 .47:.04 .55:0", head=".04:-6 .13:12 .3:15 .4:-10 .5:3 .55:0", jaw=".03:0 .08:20 .2:4 .28:0", **wings(".04:20 .13:-16 .3:-18 .39:44 .48:-5 .55:0"), tail1=".13:24 .3:16 .4:-14 .5:0", tail2=".13:22 .3:14 .4:-14 .5:0", lid=".04:0 .1:1 .3:.9 .37:0", sac=".13:10 .3:8 .4:-5 .5:0", extra={"air": ".03:1.04 .13:.6 .3:.56 .385:1.24 .45:.95 .5:1", "tall": ".13:.86 .3:.9 .385:1.05 .45:.95 .52:1", "wide": ".13:1.1 .3:1.06 .385:1 .52:1", "glow": ".13:.7 .3:.7 .39:1.2 .5:1"})
    smoke("schiva", "puff", (34, 60), 0.05, 0.4, (70, 8), 0.75)
    # Balza: torna indietro a rimbalzo, sbattendo le ali fortissimo; tocca terra col sedere e la sacca gli va fin sotto il becco.
    do("balza", x="0:24 .2:10 .42:-6 .56:-2 .7:0", y="0:12 .1:34 .2:40 .32:20 .42:-14 .5:5 .58:-3 .66:0", rear="0:-12 .16:10 .3:16 .42:4 .52:-5 .64:0", squash="0:-.06 .2:0 .34:-.04 .43:.16 .52:-.04 .62:0", head="0:-10 .2:8 .34:-8 .44:14 .55:-5 .68:0", back="0:1 .38:1 .42:0", hn_x="0:-10 .2:10 .42:0", hf_x="0:-6 .2:16 .42:0", hn_g="0:30 .2:-10 .36:-26 .42:0", hf_g="0:36 .2:-14 .36:-30 .42:0", **layers(wings("0:30 .36:34 .44:-14 .54:8 .66:0"), {"wn1": ".02~.38:0:34:.035", "wn2": ".03~.38:0:18:.035", "wf1": ".02~.38:0:26:.035"}), tail1="0:10 .2:-14 .43:20 .54:-7 .68:0", tail2="0:10 .2:-14 .44:20 .56:-7 .68:0", lid="0:.3 .34:.4 .42:1 .5:.2 .6:0", sac="0:-6 .2:5 .43:-9 .52:5 .62:0", extra={"air": "0:1.12 .3:1.14 .5:1.04 .65:1", "tall": "0:1.06 .2:.96 .34:1.04 .43:.8 .51:1.13 .59:.95 .67:1", "wide": "0:.96 .2:1.03 .43:1.13 .51:.93 .59:1.03 .67:1"})
    # Cade: prova a rigonfiarsi, ma l'aria gli scappa: fa un mezzo giro su se' stesso come un palloncino, cade di schiena; le zampette restano su,
    # e la sacca vuota gli scivola di lato.
    do("cade", tumble=1.0, x=".08:-8 .2:-4 .34:-14 .5:-30 .62:-34 1.0:-34", y=".08:4 .18:-4 .3:14 .42:20 .56:-46 .62:-40 .7:-47 1.0:-47", roll=".08:-14 .18:5 .3:-10 .42:-46 .56:-112 .63:-101 .71:-107 1.0:-106", squash=".08:-.05 .2:.05 .32:-.05 .56:.12 .64:.02 .72:.06 1.0:.06", head=".08:-16 .2:12 .32:-10 .46:16 .57:-24 .65:-12 .74:-18 1.0:-17", jaw=".06:20 .16:4 .26:22 .44:14 .56:20 .66:6 1.0:7", back=".26:0 .32:1 1.0:1", hn_x=".3:0 .56:-2 .64:8 .72:2 1.0:3", hf_x=".3:0 .56:4 .64:16 .72:9 1.0:10", hn_y=".3:0 .56:-4 .64:6 .72:0 1.0:0", hf_y=".3:0 .56:4 .64:12 .72:6 1.0:6", hn_g=".3:0 .56:-90 .64:-134 .72:-108 .8:-116 1.0:-114", hf_g=".3:0 .56:-80 .64:-116 .72:-88 .8:-96 1.0:-94",
       **wings(".08:40 .16:10 .24:50 .3:14 .36:54 .46:20 .56:50 .62:24 .7:34 1.0:33"), tail1=".3:-10 .5:14 .58:-30 .66:-20 1.0:-22", tail2=".3:-10 .5:14 .58:-34 .66:-24 1.0:-26", lid=".04:1 .14:1 .2:.3 .34:.4 .46:.9 .54:1 1.0:1", sac=".08:-6 .2:6 .34:-6 .56:-26 .66:30 .76:44 .86:40 1.0:41", extra={"air": ".08:1.02 .18:.8 .24:.98 .4:.7 .56:.52 .7:.5 1.0:.5", "tall": ".18:1.1 .24:.94 .4:1.1 .56:1.3 .66:1 .76:1.2 1.0:1.18", "wide": ".18:.94 .4:.92 .56:.8 .66:.95 .76:.76 1.0:.78", "glow": ".1:.8 .24:.7 .5:.5 .7:.34 1.0:.3", "hide": ".3:0 .55:36 1.0:36", "lying": ".5:0 .56:1 .6:.6 .68:1 1.0:1"})
    smoke("cade", "puff", (40, 58), 0.1, 0.4, (60, 20), 0.8)
    smoke("cade", "puff2", (36, 60), 0.3, 0.5, (30, 70), 1.0)
    # Si rialza: la sacca si gonfia da sola, lo solleva da terra e lo rimette in piedi con un rimbalzo; poi si guarda attorno: che nessuno abbia visto.
    clip = rise(r, made["cade"], 1.3, (0.3, 0.6), y=".3:0 .42:40 .54:34 .66:-12 .74:6 .84:0", squash=".3:.02 .5:-.06 .66:.12 .76:-.03 .88:0", head=".3:0 .5:-10 .66:12 .8:-4 .9:16 .96:16 1.02:-14 1.12:-14 1.2:0", x=".5:6 .7:0", **wings(".2:0 .34:26 .42:-20 .5:40 .58:-10 .68:18 .8:-4 .9:0"), tail1=".5:-14 .68:14 .8:0", tail2=".5:-14 .7:14 .82:0", sac=".66:-8 .76:5 .86:0", lid=".3:0 .4:-.6 .5:-.2 .66:.5 .8:.2 .9:.4 1.2:.2")
    fallen = {name: made["cade"]["tracks"][name][-1] for name in ("sac.lungo", "sac.largo", "fire.lungo")}
    for name in list(clip["tracks"]):
        if name.split(".")[0] in ("sac2", "fire", "core", "lick", "wf1") and name.endswith((".lungo", ".largo", ".x")) or name in ("sac.lungo", "sac.largo"):
            clip["tracks"].pop(name)
    flat, slack = 1 + fallen["sac.lungo"], 1 + fallen["sac.largo"] - 0.4 * fallen["sac.lungo"]
    finish("si_rialza", clip, {"air": "0:1 1.3:1", "tall": f"0:{flat:.3f} .16:{flat:.3f} .3:.9 .42:1.24 .56:1.14 .67:.84 .76:1.1 .86:.97 .96:1 1.3:1", "wide": f"0:{slack:.3f} .16:{slack:.3f} .3:.86 .42:1.2 .56:1.1 .67:1.12 .76:.95 .86:1.02 .96:1 1.3:1", "glow": "0:.3 .16:.3 .42:1 .6:1.2 .9:1 1.3:1", "hide": "0:41 .3:41 .55:0 1.3:0"})
    made["si_rialza"] = clip
    # Stanco: la sacca vuota gli pende fra i piedi, ansima a becco aperto. Impaurito: piccolo piccolo, la fiamma un lumino, trema. Pronto: gonfio, saltella da un piede all'altro.
    do("stanco", 2.6, loop=True, y="0:-22 .65:-17 1.3:-22 1.95:-17 2.6:-22", kneel="0:12 .65:9 1.3:12 1.95:9 2.6:12", squash="0:.09 .65:.05 1.3:.09 1.95:.05 2.6:.09", head="0:20 .65:15 1.3:20 1.95:15 2.6:20", jaw="0:9 .65:20 1.3:9 1.95:20 2.6:9", **wings("0:-26 .65:-20 1.3:-26 1.95:-20 2.6:-26"), tail1=-22.0, tail2=-20.0, lid="0:.62 .9:.66 1.2:1 1.6:1 1.9:.6 2.6:.62", sac=wave(5.0, 0.2, 1, 12.0), extra={"air": wave(0.05, 0.05, 2, 0.68), "tall": wave(0.05, 0.1, 2, 1.2), "wide": wave(-0.03, 0.1, 2, 0.94), "glow": wave(0.08, 0.05, 2, 0.62)})
    shiver = lambda much, late=0.0: (lambda p: much * np.sin(TAU * (14 * p - late)))
    do("teme", 1.0, loop=True, x=[shiver(1.0), lambda p: -10.0], y=[shiver(0.6, 0.2), lambda p: -22.0], rear=[shiver(1.0, 0.3), lambda p: 9.0], squash=0.14, head=[shiver(1.6, 0.1), "0:16 .3:16 .36:6 .7:6 .76:16 1.0:16"], jaw=lambda p: 5 + 4 * np.sin(TAU * 14 * p), **layers(wings("0:-24 1.0:-24"), {"wn1": shiver(4.0), "wf1": shiver(4.0, 0.3)}), tail1=-24.0, tail2=-26.0, lid="0:.1 .3:.1 .34:.7 .4:0 .7:0 .74:.6 .8:.1 1.0:.1", sac=4.0, extra={"air": lambda p: 0.62 + 0.012 * np.sin(TAU * 14 * p), "tall": 0.96, "wide": 1.02, "glow": 0.55})
    do("pronto", 0.8, loop=True, x=wave(5.0, 0.0, 1), y=lambda p: 7.0 * abs(np.sin(TAU * p)) - 4.0, roll=wave(6.0, 0.0, 1), head=wave(5.0, 0.45, 1, -5.0), hn_y=lambda p: 12.0 * max(np.sin(TAU * p), 0), hf_y=lambda p: 12.0 * max(-np.sin(TAU * p), 0), **flap(14.0, 4, 16.0), tail1=wave(8.0, 0.2, 2, 6.0), tail2=wave(8.0, 0.3, 2, 6.0), lid=0.38, sac=wave(-5.0, 0.15, 1), extra={"air": wave(0.03, 0.1, 2, 1.16), "tall": wave(0.05, 0.3, 2, 1.0), "wide": wave(-0.04, 0.3, 2, 1.0), "glow": wave(0.12, 0.1, 2, 1.15)})
    # Contento: due rimbalzi sulla sacca, seduto sul suo pallone. Vinto: si gonfia al massimo, petto in fuori, e fa un ruttino di fuoco. Sussulta: un singhiozzo.
    do("esulta", y=".07:-12 .17:40 .27:-10 .37:46 .47:-14 .56:4 .65:0", rear=".07:-8 .17:16 .27:-8 .37:18 .47:-8 .58:0", squash=".07:.12 .15:-.07 .27:.12 .35:-.08 .47:.13 .56:-.03 .66:0", back=".09:0 .11:1 .23:1 .25:0 .29:0 .31:1 .43:1 .45:0", hn_g=".11:0 .17:34 .24:0 .31:0 .37:34 .44:0", hf_g=".11:0 .17:38 .24:0 .31:0 .37:38 .44:0", head=".07:12 .17:-18 .27:12 .37:-20 .47:12 .58:0", jaw=".1:0 .17:24 .26:4 .37:28 .47:0", **wings(".07:-14 .14:60 .19:20 .24:50 .29:-8 .34:64 .39:20 .44:46 .52:-6 .64:0"), tail1=".07:16 .17:-20 .27:16 .37:-20 .47:14 .6:0", tail2=".07:14 .17:-20 .27:14 .37:-20 .47:14 .6:0", lid=".08:0 .14:.9 .42:.9 .5:0", extra={"air": ".17:1.14 .47:1.12 .65:1", "tall": ".07:.86 .15:1.12 .27:.82 .35:1.14 .47:.82 .56:1.06 .66:1", "wide": ".07:1.08 .15:.94 .27:1.1 .35:.93 .47:1.1 .56:.97 .66:1", "glow": ".17:1.3 .47:1.2 .66:1", "lick": ".1:0 .18:.7 .27:.2 .37:.9 .48:0"})
    do("trionfa", x=".16:-3 .4:-6 .76:-6 .95:0", y=".12:-10 .4:6 .6:5 .66:-3 .72:8 .8:5 .94:0", rear=".12:-8 .4:15 .62:16 .67:6 .73:22 .8:14 .96:0", squash=".12:.1 .4:-.08 .62:-.08 .67:.04 .73:-.08 .9:0", head=".12:12 .4:-8 .62:-6 .67:8 .73:-20 .82:-10 .96:0", jaw=".64:0 .71:32 .8:14 .88:0", **wings(".12:-12 .4:44 .64:48 .72:64 .82:36 1.0:0"), tail1=".12:14 .4:-16 .67:-6 .74:-22 .96:0", tail2=".12:14 .4:-18 .67:-8 .74:-24 .96:0", lid=".1:.5 .4:.75 .64:.85 .72:.2 .84:.6 1.0:0", sac=".4:-3 .67:5 .74:-5 .9:0", extra={"air": ".12:.92 .4:1.4 .64:1.5 .72:1.2 .84:1.16 1.02:1", "tall": ".64:1 .72:1.08 .8:.95 .9:1", "wide": ".64:1 .72:.95 .8:1.03 .9:1", "glow": ".4:1.2 .66:1.4 .74:1 1.0:1", "lick": ".3:0 .5:.6 .66:1 .74:.2 .84:0"})
    ball("trionfa", 0.70, (".68:0 .78:12 .92:26", ".68:0 .78:30 .92:64"), ".68:0 .74:.55 .84:.72 .95:0", "0:-90 1.08:-90")
    do("sussulta", y="^.06:22 .14:0 .2:-8 .3:3 .42:0", rear="^.06:12 .16:-4 .3:0", back=".02:0 .05:.8 .1:.8 .14:0", squash="^.06:-.12 .16:.1 .28:-.02 .4:0", head="^.06:-20 .16:12 .3:-4 .44:0", jaw="^.06:26 .14:0", **wings("^.06:52 .16:-12 .28:8 .42:0"), tail1="^.06:-18 .17:14 .3:0", tail2="^.06:-18 .18:14 .32:0", lid=".03:0 .1:.9 .2:.9 .26:.1 .34:.6 .5:0", extra={"air": "^.06:1.3 .15:.96 .24:1.04 .36:1", "tall": "^.06:1.12 .15:.86 .24:1.06 .36:1", "wide": "^.06:.96 .15:1.08 .24:.97 .36:1", "glow": "^.06:1.5 .2:.9 .4:1", "lick": "^.06:.8 .16:0"})
    smoke("sussulta", "puff", (34, 56), 0.06, 0.4, (40, 30), 0.55)
    grown(made, bones, (120, 150), {"ball": 0.4})
    return made
