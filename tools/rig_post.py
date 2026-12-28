"""Crisalume: un bozzolo chiuso, ma sveglio. Non ha gambe ne' braccia: e' una torre con qualcosa dentro. Sta immobile e guarda
fuori dalla crepa; poi quello che c'e' dentro si muove, la seta si gonfia, e la torre intera va dove va lui. Dondola sui
bordi della base come un misirizzi (non cade mai, finche' cade), colpisce lasciandosi andare addosso come un tronco tagliato.
La candela in cima dice quello che la faccia non puo' dire.

Le ossa: base (per terra), low, mid, top uno sull'altro; ef e en gli occhi, che si spostano dentro la crepa; lid_far e lid_near.
Si scrive come in rig_four, coi nomi di questo corpo:
  tilt = la torre intera si inclina sul bordo della base (gradi, + = in avanti); bend = si piega ad arco; snake = una S;
  squash = si schiaccia e si allarga (- = si allunga); inside = {quota}: low_largo, mid_largo, top_largo, dove preme quello che c'e' dentro;
  eye_x, eye_y = dove guarda (pixel); stare = occhi piu' grandi; lid; tall, lean = la fiamma."""

import numpy as np

from rig_four import TAU, WHEN, curve
from rig_moth_candle import fit_lids, flame
from rig_moves import MOODS, RATE, keys, paw, wave
from rig_worm import flicker

ROLES = {"stand": "fermo", "go": "saltella", "run": "saltella", "hit": "testata", "leap": "piomba", "cast": "sguardo", "place": "posa", "call": "chiama",
         "help": "sboccia", "hurt": "colpito", "dodge": "schiva", "hop": "balza", "fall": "cade", "rise": "si_rialza", **MOODS, "gallop": "galoppa"}
TIMES = {**WHEN, "testata": WHEN["morde"], "sguardo": WHEN["soffia"], "sboccia": WHEN["incita"]}

HALF = 46.0        # mezza larghezza della base: inclinandosi gira sul bordo
LONG = 80.0        # meta' della sua altezza: steso, resta al centro del suo posto
LIE = -80.0        # quanto si rovescia cadendo


def act(s, beats=None, loop=False, tall=0.0, lean=0.0, lid=0.0, eye_x=0.0, eye_y=0.0, stare=0.0, **how):
    c = lambda name, late=0.0: curve(s, how.pop(name, 0.0), loop)
    n = len(curve(s, 0.0, loop))
    at = np.arange(n) / RATE

    def after(values, seconds):
        if loop:
            return np.interp((at - seconds) % s, at, values)
        moved = np.interp(at - seconds, at, values)
        moved[-1] = values[-1]
        return moved
    tilt, bend, snake, squash = c("tilt"), c("bend"), c("snake"), c("squash")
    edge = np.radians(np.abs(tilt))
    fallen = np.sign(tilt) * np.clip((np.abs(tilt) - 30.0) / 50.0, 0.0, 1.0)
    t = {"base.giro": tilt, "base.y": c("y") + HALF * np.sin(edge), "base.x": c("x") - fallen * LONG,
         "low.giro": 0.36 * bend + snake, "mid.giro": after(0.34 * bend, 0.02) - 1.7 * after(snake, 0.02), "top.giro": after(0.30 * bend, 0.045) + 0.9 * after(snake, 0.045)}
    for bone, share in (("low", 1.0), ("mid", 0.9), ("top", 0.45)):
        t[f"{bone}.lungo"], t[f"{bone}.largo"] = -0.17 * share * squash, 0.11 * share * squash
    big = curve(s, stare, loop)
    for eye, wide in (("ef", 0.7), ("en", 1.0)):
        t[f"{eye}.x"], t[f"{eye}.y"] = wide * curve(s, eye_x, loop), curve(s, eye_y, loop)
        t[f"{eye}.lungo"], t[f"{eye}.largo"] = big, 1.4 * wide * big
    for name in ("lid_near", "lid_far"):
        t[f"{name}.lungo"] = curve(s, lid, loop) + curve(s, how.pop(name, 0.0), loop)
    how.update(flame(tall, lean))
    for name, value in how.items():
        bone, _, channel = name.rpartition("_")
        t[f"{bone}.{channel}"] = t.get(f"{bone}.{channel}", 0.0) + curve(s, value, loop)
    clip = {"seconds": s, "loop": loop, "tracks": t}
    if beats is not None:
        clip["beats"] = beats
    return clip


def hop(s, ground, stride, high, much=1.0, tall=0.0):
    """Il passo: si carica, scatta tutto allungato, ricade sul bordo davanti e si riassesta. La parte sopra arriva dopo."""
    c = lambda text: " ".join(f"{float(w.split(':')[0]) * s:.4f}:{float(w.split(':')[1]) * much:.4f}" for w in text.split())
    clip = act(s, None, True, squash=c("0:.5 .1:1.25 .24:.9 .4:-1.3 .56:-.7 .76:-.2 .9:.9 1:.5"), bend=c("0:-12 .12:4 .3:20 .44:10 .62:-10 .84:-16 1:-12"), tilt=c("0:0 .22:3 .42:9 .6:0 .8:-9 .92:-3 1:0"),
               snake=c("0:3 .2:0 .44:-5 .7:2 .9:6 1:3"), low_largo=c("0:.03 .14:.08 .4:-.03 .9:.07 1:.03"), lean=c("0:10 .14:24 .42:-34 .66:-20 .88:26 1:10"), tall=tall, lid=c("0:0 .84:0 .91:.6 .99:0 1:0"), eye_y=c("0:-1 .15:-2 .5:2 .8:-1 1:-1"), eye_x=1.5)
    foot = paw(s, 0.0, ground, stride, high, 0.0, 0.9)
    t = clip["tracks"]
    t["base.y"], t["base.x"] = foot["y"] + t["base.y"] * 0.5, foot["x"]
    # Il corpo avanza sempre uguale: resta indietro solo la base, e la parte sopra si piega per seguirla.
    t["low.x"] = -0.45 * foot["x"]
    clip["stride"] = stride / ground
    return clip


def rise(lying):
    """Prima gli occhi: dove sono? Uno strattone da dentro, non basta. Un altro. Al terzo e' in piedi, e dondola finche' si ferma."""
    s = 1.5
    clip = act(s, (), tilt=".3:0 .4:20 .5:2 .54:0 .64:32 .72:12", bend=".24:0 .38:26 .48:-6 .54:0 .64:32 .74:4 .92:24 1.06:-14 1.2:8 1.34:-3 1.44:0", squash=".28:0 .34:.5 .4:-.4 .56:.7 .64:-.7 .8:.9 .92:-1.2 1.04:.7 1.16:-.3 1.3:0", mid_largo=".28:0 .36:.12 .46:0 .56:.18 .66:0", snake=".9:0 1.02:4 1.14:-3 1.3:0",
               tall=".5:0 .74:.2 .95:1.6 1.15:.4 1.4:0", lean=".34:0 .44:-20 .6:16 .9:-34 1.06:26 1.2:-12 1.36:0", eye_y=".16:0 .24:3 .36:3 .5:-2 .7:0", stare=".6:0 .9:.14 1.2:0")
    lead = {name: float(np.asarray(values)[-1]) for name, values in lying["tracks"].items()}
    out = lambda v: keys(s, [(0, v), (0.72, v), (0.94, 0.0), (s, 0)])
    for name, v in lead.items():
        if abs(v) > 1e-6 and not name.startswith(("lid", "base")):
            clip["tracks"][name] = clip["tracks"][name] + out(v)
    # La torre gira sul bordo della base; arrivata su passa di la', torna, passa ancora: un misirizzi.
    tilt = clip["tracks"]["base.giro"] + keys(s, [(0, LIE), (0.72, LIE), (0.92, 15.0), (1.05, -10.0), (1.18, 6.0), (1.3, -2.5), (1.42, 0), (s, 0)])
    fallen = np.sign(tilt) * np.clip((np.abs(tilt) - 30.0) / 50.0, 0.0, 1.0)
    clip["tracks"]["base.giro"], clip["tracks"]["base.y"], clip["tracks"]["base.x"] = tilt, HALF * np.sin(np.radians(np.abs(tilt))), -fallen * LONG
    down = curve(s, "0:1 .12:1 .17:0 .28:0 .32:1 .36:0 .92:0 .97:1 1.05:0", False)
    for name in ("lid_near", "lid_far"):
        clip["tracks"][f"{name}.lungo"] = down
    return clip


def clips():
    made = {}

    def do(title, s=None, loop=False, **how):
        seconds, beats = TIMES.get(title, (s, None))
        made[title] = act(s or seconds, beats, loop, **how)
    still = lambda much, times=1: wave(much, 0.0, times)
    # Fermo: una torre. Si muovono solo gli occhi: di qua, di la'. Poi quello che c'e' dentro si rigira, la seta si gonfia da sotto a sopra, e la torre oscilla.
    do("fermo", 5.0, loop=True, bend="0:0 1.0:2 2.1:-2 2.9:-1 3.1:7 3.35:-6 3.6:4 3.9:-2 4.3:0", tilt=0.0, snake="0:0 2.8:0 3.02:5 3.25:-5 3.5:3 3.8:0", squash="0:0 .8:.25 1.7:-.1 2.6:.3 2.95:.7 3.2:-.6 3.45:.3 3.8:0 4.4:.2",
       low_largo="0:0 2.7:0 2.86:.1 3.05:0", mid_largo="0:0 2.86:0 3.02:.12 3.2:0", top_largo="0:0 3.02:0 3.16:.07 3.32:0", eye_x="0:0 .5:0 .56:3 1.3:3 1.38:-3 2.2:-3 2.28:0 3.1:0 3.16:2 3.5:-2 3.8:0", eye_y="0:0 .5:0 .56:-1 1.3:-1 1.38:2 2.2:2 2.28:0 2.9:0 3.0:-3 3.4:-1 3.8:0",
       lid="0:0 1.28:0 1.33:1 1.4:0 2.2:0 2.24:1 2.3:0 2.9:0 2.96:.5 3.3:.5 3.4:0 4.4:0 4.45:1 4.52:0", tall="0:0 2.9:.1 3.1:-.4 3.3:.7 3.7:0", lean="0:0 1.5:-5 2.8:4 3.05:-22 3.3:20 3.6:-10 4.0:0")
    made["saltella"] = hop(0.62, 0.46, 30.0, 26.0)
    made["galoppa"] = hop(0.34, 0.16, 62.0, 40.0, 1.0, -0.3)
    # Testata: quello dentro si tira indietro e preme sulla schiena; gli occhi due fessure. Poi si butta: la torre viene giu' tutta intera, batte, e torna su dondolando.
    do("testata", tilt=".12:-2 .34:-15 .4:-17 .46:31 .54:24 .6:27 .74:22 .92:-9 1.04:4 1.12:0", bend=".12:-6 .3:-26 .4:-30 .46:34 .53:12 .6:22 .74:14 .92:-14 1.04:6", squash=".12:.3 .34:1.1 .4:1.2 .455:-1.1 .5:.9 .58:-.2 .74:.2 .92:-.4 1.05:0", x=".34:-5 .46:14 .74:9 .95:0", mid_largo=".2:0 .36:.12 .44:0 .48:.1 .6:0",
       eye_x=".1:0 .2:-3 .4:-3 .45:3 .74:2 .95:0", lid=".08:0 .2:.45 .44:.45 .47:1 .56:.5 .74:.2 .9:0", stare=".4:0 .5:.0 1.0:0", tall=".34:-.6 .42:-.7 .48:1.5 .6:.9 .8:.2 1.0:0", lean=".34:20 .42:36 .47:-52 .54:46 .64:-10 .8:12 .95:0")
    # Piomba: si schiaccia fino a mezza altezza, parte come un tappo, per aria si ripiega in avanti; ricade di base, si allarga, e tutto il resto le cade addosso dopo.
    do("piomba", y=".3:0 .42:44 .52:56 .6:40 .68:0", x=".3:-3 .5:4 .68:9 .92:5 1.2:0", squash=".12:.6 .28:2.0 .33:2.1 .4:-1.9 .52:-.9 .64:-1.4 .69:2.0 .78:-.9 .88:.6 1.0:-.3 1.15:0", bend=".28:10 .4:-14 .54:20 .66:-10 .71:26 .82:-14 .95:9 1.1:-4 1.25:0", tilt=".3:0 .42:-8 .55:13 .68:0 .8:-6 .93:4 1.06:-2 1.16:0", low_largo=".64:0 .69:.12 .8:0",
       lid=".2:0 .3:.5 .42:0 .62:0 .68:1 .8:.3 .92:0", eye_y=".28:-3 .42:3 .56:-4 .7:0", stare=".34:0 .46:.14 .6:.1 .68:0", tall=".3:-.3 .4:-.9 .58:-.4 .68:-1.1 .8:1.3 1.0:.3 1.25:0", lean=".3:0 .42:-30 .55:36 .66:-20 .76:24 .9:-12 1.1:0")
    # Sguardo: chiude. Dentro qualcosa cresce, la seta tira. Apre: gli occhi riempiono la crepa e la fiamma sale; lui rincula appena.
    do("sguardo", squash=".12:.4 .24:1.1 .31:1.3 .35:-1.4 .5:-1.0 .7:-.2 .85:.2 1.0:0", low_largo=".1:0 .3:.11 .35:0", mid_largo=".12:0 .31:.15 .36:0", top_largo=".14:0 .32:.09 .37:.04 .6:0", bend=".24:14 .31:17 .36:-15 .5:-12 .62:-9 .8:5 .95:0", tilt=".31:0 .36:-6 .55:-4 .75:0", x=".31:2 .37:-7 .55:-6 .8:0",
       lid=".08:0 .14:1 .32:1 .345:0 .78:0 .83:1 .9:0", stare=".33:0 .37:.34 .46:.26 .6:.27 .78:0", eye_x=".3:0 .37:2 .6:2 .8:0", tall=".2:-.7 .32:-1.0 .38:1.9 .6:1.4 .8:.1 1.0:0", lean=".24:8 .32:12 .37:-26 .5:14 .62:-8 .8:0")
    # Posa: si inchina piano finche' la candela arriva quasi a terra; lascia cadere una goccia; torna su piano, per non spegnersi.
    do("posa", tilt=".1:-4 .34:16 .5:19 .62:18 .86:-5 1.02:0", bend=".1:-8 .34:46 .5:53 .62:50 .86:-12 1.02:4", squash=".1:-.3 .34:.5 .5:.8 .54:.4 .62:.6 .86:-.5 1.02:0", x=".34:4 .62:4 .9:0", eye_x=".1:0 .3:3 .7:3 .9:0", eye_y=".1:0 .3:-3 .7:-3 .84:3 1.0:0", lid=".28:0 .4:.35 .5:.35 .54:.8 .6:.35 .8:0", tall=".34:-.4 .5:-.7 .56:.5 .66:-.2 .86:.5 1.05:0", lean=".1:8 .34:-44 .5:-54 .62:-50 .86:16 1.02:0")
    # Chiama: si allunga come un faro, e il faro gira: gli occhi, poi la torre, poi la fiamma.
    do("chiama", squash=".12:1.1 .28:-1.6 .5:-1.9 .86:-1.8 .98:1.0 1.1:-.3 1.2:0", bend=".12:6 .28:-10 .42:-26 .6:22 .76:-22 .88:-6 1.0:8 1.16:0", snake=".28:0 .4:5 .58:-5 .74:5 .88:0", tilt=".3:0 .42:-5 .6:5 .76:-5 .9:0", eye_x=".24:0 .36:-3 .46:-3 .54:3 .64:3 .72:-3 .84:0", eye_y=".28:3 .86:3 1.0:-2 1.15:0", stare=".2:0 .32:.12 .84:.12 1.0:0", lid=".06:0 .12:.7 .22:0 .95:0 1.0:1 1.08:0",
       tall=".12:-.5 .3:1.0 .5:1.5 .86:1.8 1.0:-.4 1.2:0", lean=".28:0 .46:28 .64:-28 .8:26 .95:0")
    # Sboccia: quello che c'e' dentro si arrampica: un rigonfio parte dalla base, sale, arriva in cima... e la fiamma scoppia. Due volte: la seconda sul serio.
    do("sboccia", low_largo=".04:0 .12:.16 .24:0 .48:0 .6:.24 .74:0", mid_largo=".12:0 .22:.16 .34:0 .62:0 .74:.24 .88:0", top_largo=".22:0 .32:.1 .42:0 .76:0 .88:.17 .97:0", squash=".12:.6 .26:0 .36:-.5 .46:.3 .6:1.3 .76:.9 .9:.6 .97:-1.9 1.12:-1.2 1.28:.3 1.42:0", snake=".12:4 .22:-4 .32:3 .42:0 .6:6 .72:-6 .84:5 .95:0",
       bend=".36:-5 .5:0 .6:8 .9:12 .98:-16 1.14:-10 1.3:4 1.45:0", lid=".06:0 .12:.6 .36:.6 .4:0 .52:0 .58:1 .92:1 .96:0 1.36:0", stare=".94:0 1.0:.2 1.2:.1 1.36:0", eye_y=".94:0 1.0:3 1.2:3 1.36:0", tall=".22:-.3 .36:.7 .5:-.2 .8:-.9 .9:-1.0 .99:2.2 1.15:1.5 1.35:.3 1.48:0", lean=".3:10 .4:-10 .6:12 .74:-14 .86:12 .98:0 1.1:-12 1.24:10 1.4:0")
    # Colpito: la torre va giu' all'indietro sul bordo, quasi cade... resta li' un attimo... torna, passa di la', torna. Un occhio alla volta.
    do("colpito", 1.2, tilt=".06:-24 .16:-31 .24:-29 .38:14 .52:-9 .66:6 .8:-3 .92:0", bend=".05:-38 .14:-16 .26:-22 .4:26 .54:-13 .68:8 .82:-3 .95:0", squash=".04:1.4 .1:-.6 .24:0 .36:.8 .5:-.4 .64:.3 .8:0", x=".06:-12 .24:-14 .42:-6 .7:-3 .95:0", snake=".05:-7 .14:6 .24:0", mid_largo=".03:0 .06:-.1 .14:.1 .26:0",
       lid=".03:0 .05:1 .3:1 .36:.4 .5:.55 .7:.2 .85:0", lid_far=".3:0 .37:.6 .56:.4 .64:0", eye_x=".05:-3 .3:-3 .42:3 .56:2 .8:0", tall=".05:-1.0 .24:-1.1 .38:-.5 .5:.7 .7:.1 .9:0", lean=".05:70 .14:20 .24:34 .38:-40 .52:28 .66:-14 .82:0")
    # Schiva: la base resta dov'e', il resto si toglie: si piega all'indietro come una canna e il colpo passa sopra gli occhi.
    do("schiva", bend="^.1:-62 .2:-66 .27:-60 .38:20 .46:-8 .53:0", tilt="^.1:-11 .27:-12 .38:4 .5:0", squash="^.1:1.1 .27:.9 .38:-.8 .47:.2 .54:0", snake="^.1:5 .27:4 .4:-4 .52:0", x="^.1:-8 .27:-8 .4:0", eye_x="^.1:3 .28:3 .42:0", eye_y="^.1:4 .28:3 .42:0", lid=".04:0 .08:.35 .28:.35 .36:0", tall="^.1:-.7 .26:-.4 .38:.6 .53:0", lean="^.1:50 .22:-8 .38:-36 .47:16 .54:0")
    # Balza: un tappo di bottiglia.
    do("balza", y=".0:0 .06:4 .2:36 .32:26 .42:0", squash="0:1.8 .05:1.2 .11:-1.7 .24:-.6 .36:-1.1 .43:1.8 .52:-.8 .6:.3 .68:0", bend="0:12 .1:-12 .26:12 .4:-12 .46:20 .56:-9 .67:0", tilt="0:0 .14:-7 .3:8 .42:0 .52:-4 .64:0", low_largo="0:.08 .1:0 .38:0 .43:.1 .54:0", lid="0:.4 .08:0 .38:0 .43:1 .52:0", eye_y="0:-3 .12:3 .3:-3 .45:0", stare="0:0 .16:.12 .34:.05 .42:0", tall="0:.2 .1:-.8 .3:.1 .42:-.9 .54:.8 .69:0", lean="0:0 .12:-26 .3:26 .42:-14 .5:18 .64:0")
    # Cade: dondola una volta, due, sempre di piu'... la terza non torna. Batte, rimbalza, e quello dentro smette. La fiamma si fa piccola.
    do("cade", tilt=f".08:-16 .22:17 .37:-24 .42:-28 .58:{LIE} .66:{LIE + 13} .75:{LIE} .81:{LIE + 3} .87:{LIE} 1.0:{LIE}", bend=".07:-26 .2:24 .36:-20 .5:16 .585:-22 .67:12 .76:-6 .86:0 1.0:0", squash=".06:1.1 .16:-.3 .3:.4 .5:-.5 .59:.9 .68:-.3 .78:.2 1.0:.15", snake=".06:-5 .16:4 .56:0 .6:-5 .7:3 .8:0", mid_largo=".56:0 .6:.12 .7:0 1.0:0",
       lid=".04:0 .06:.9 .14:.2 .3:.4 .44:0 .55:0 .58:1 .68:.55 .84:1 1.0:1", eye_x=".08:-3 .24:3 .4:-3 .6:0", eye_y=".4:0 .5:3 .64:-1 1.0:0", stare=".36:0 .46:.18 .57:0", tall=".06:-.6 .22:.2 .4:-.3 .59:-1.0 .7:-.5 .85:-1.05 1.0:-1.1", lean=".06:44 .22:-26 .38:26 .52:-46 .6:50 .72:26 1.0:62")
    made["si_rialza"] = rise(made["cade"])
    # Stanco: pende in avanti sempre di piu', gli occhi scivolano giu'... sta per andare: si riprende con un sobbalzo. Impaurito: si e' fatto piccolo, gli occhi in fondo alla crepa. Pronto: una molla carica che batte.
    do("stanco", 3.4, loop=True, tilt="0:3 1.2:5 2.3:10 2.45:13 2.6:-4 2.8:2 3.4:3", bend="0:18 .6:20 1.2:22 2.3:38 2.45:42 2.6:4 2.8:16 3.4:18", squash="0:.7 .55:.35 1.1:.9 1.65:.6 2.3:1.3 2.45:1.3 2.6:-.3 2.8:.8 3.4:.7", low_largo="0:.05 1.2:.07 2.4:.09 2.6:0 3.4:.05", eye_y="0:-2 1.2:-3 2.4:-4 2.6:1 3.0:-1 3.4:-2", eye_x="0:1 2.4:2 2.6:0 3.4:1", lid="0:.5 1.2:.6 2.2:.92 2.42:1 2.5:.15 2.9:.3 3.4:.5", tall=wave(0.12, 0.0, 2, -0.65), lean="0:-14 1.2:-16 2.4:-32 2.6:20 2.8:-18 3.4:-14")
    do("teme", 1.0, loop=True, x=lambda p: -5.0 + 0.8 * np.sin(TAU * 14 * p), squash=lambda p: 1.5 + 0.08 * np.sin(TAU * 7 * p), bend=lambda p: -20.0 + 1.6 * np.sin(TAU * 14 * p), tilt=-3.0, snake=lambda p: 0.8 * np.sin(TAU * 14 * p + 1.0), eye_x=lambda p: -2.0 + 0.5 * np.sin(TAU * 11 * p), eye_y=1.0, stare=-0.2, lid="0:.12 .5:.12 .54:1 .62:.12 1.0:.12", tall=lambda p: -0.95 + 0.15 * np.sin(TAU * 5 * p), lean=lambda p: 14.0 + 7.0 * np.sin(TAU * 7 * p))
    do("pronto", 0.9, loop=True, tilt=still(1.0), bend=wave(3.0, 0.0, 1, 17.0), squash=wave(0.35, 0.0, 1, 1.0), mid_largo=lambda p: 0.08 * np.maximum(np.sin(TAU * p), 0.0) ** 3 + 0.05 * np.maximum(np.sin(TAU * (p - 0.17)), 0.0) ** 3, low_largo=0.04, eye_x=3.0, eye_y=-1.0, lid=0.42, tall=wave(0.3, 0.1, 1, 0.6), lean=wave(6.0, 0.2, 1, 10.0))
    # Contento: si dimena da dentro e fa un saltello. Vinto: la torre balla sui due bordi, poi su, piu' alta che puo', e la fiamma con lei. Sobbalza: di colpo tutto dritto, occhi enormi; poi si rimpicciolisce.
    do("esulta", y=".18:0 .28:20 .38:0", squash=".08:.5 .17:1.4 .24:-1.3 .33:-.6 .4:1.2 .5:-.5 .62:0", snake=".06:6 .13:-6 .2:5 .28:-5 .36:4 .46:-3 .58:0", bend=".17:6 .28:-10 .4:9 .52:-3 .64:0", lid=".1:0 .16:.6 .42:.6 .5:0", tall=".16:-.4 .28:1.0 .4:-.2 .5:.6 .64:0", lean=".08:14 .16:-14 .26:12 .38:-16 .5:8 .62:0")
    do("trionfa", tilt=".1:-13 .22:13 .34:-11 .45:4 .52:0", bend=".1:-20 .22:20 .34:-18 .46:12 .6:-16 .72:8 .84:-12 1.0:3 1.1:0", squash=".1:.2 .22:.3 .34:.3 .48:1.7 .58:-2.1 .72:-1.7 .84:-1.9 .97:.8 1.08:0", y=".5:0 .59:14 .67:0", snake=".5:0 .6:4 .72:-4 .84:3 1.0:0", eye_x=".1:-3 .22:3 .34:-3 .46:0", eye_y=".5:-2 .6:4 .84:4 1.0:0", stare=".5:0 .6:.18 .84:.18 .98:0", lid=".4:0 .46:1 .54:0", tall=".22:.3 .46:-.7 .6:2.2 .84:1.9 1.0:.2 1.1:0", lean=".1:24 .22:-24 .34:22 .48:0 .6:-14 .72:16 .84:-14 1.0:0")
    do("sussulta", y="^.05:12 .14:0", squash="^.05:-1.7 .14:1.6 .26:1.2 .44:-.3 .56:0", bend="^.05:-14 .16:-18 .3:-12 .5:0", x="^.05:-5 .3:-5 .54:0", tilt="^.05:-5 .16:0", stare="^.05:.3 .16:-.15 .32:-.15 .5:0", lid=".08:0 .13:1 .2:.1 .4:0", eye_x="^.05:3 .16:-2 .34:-2 .5:0", tall="^.05:-.9 .2:.6 .34:-.2 .52:0", lean="^.05:34 .18:-22 .34:8 .54:0")
    flicker(made, out=())
    return fit_lids(made)
