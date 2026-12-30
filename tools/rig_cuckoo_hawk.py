"""Il cuculo, stadio 3: il gran bugiardo. Non strilla piu': gli basta il collare. Lo apre a fiore, petalo dopo petalo, e sembra grande il
doppio; quando non serve lo richiude e torna una cosa sottile e veloce. Ogni gesto comincia o finisce li': apre per spaventare, per frenare,
per farsi guardare mentre fa altro. Le ali battono larghe e lente, di remo, e la testa resta ferma mentre il corpo le va dietro."""

import numpy as np

from rig_cuckoo_hang import hang, place, screened, table
from rig_float import afloat, off_ground, stride
from rig_four import TAU, book, curve, follow, layers, rise
from rig_moves import wave

NEAR = ("w1", "w2", "w3", "w4", "w5", "w6", "w7", "w8", "w9")
FAR = ("wf1", "wf2", "wf3", "wf4", "wf5", "wf6")
WHISKER, WHISKER_FAR = ("wn1", "wn2", "wn3", "wn4"), ("wm1", "wm2", "wm3", "wm4")
# Quanto gira ogni osso perche' l'ala, da alzata com'e' nel disegno, si chiuda verso la coda. Si chiude quasi tutta d'un pezzo
# e si stringe: se le penne girassero ognuna per conto suo si accavallerebbero.
FOLD = {"wa": -86, "wb": -14, "w1": -14, "w2": -8, "w3": 0, "w4": 7, "w5": 12, "w6": 16, "w7": 20, "w8": 22, "w9": 24}
FOLD_FAR = {"wfa": -126, "wf1": -26, "wf2": -8, "wf3": 10, "wf4": 16, "wf5": 14, "wf6": 24}
NARROW = {f"{bone}_{c}": v for bone in ("wa", "wb", *NEAR) for c, v in (("lungo", -0.14), ("largo", -0.42))}
NARROW_FAR = {f"{bone}_{c}": v for bone in ("wfa", *FAR) for c, v in (("lungo", -0.2), ("largo", -0.28))}
# L'ala gira attorno alla spalla, le punte in ritardo.
SWING = {"wa": 1.0, "wb": 0.22, "w1": 0.1, "w2": 0.12, "w3": 0.12, "w4": 0.12, "w5": 0.1, "w6": 0.08, "w7": 0.06}
SWING_FAR = {"wfa": 1.0, "wf1": 0.08, "wf2": 0.12, "wf3": 0.16, "wf4": 0.14, "wf5": 0.1}
FAN = {"w1": 0.8, "w2": 0.5, "w3": 0.15, "w4": -0.15, "w5": -0.4, "w6": -0.5, "w7": -0.6, "w8": -0.6, "w9": -0.5}
FAN_FAR = {"wf1": 0.9, "wf2": 0.5, "wf3": -0.2, "wf4": -0.5, "wf5": -0.7, "wf6": -0.9}
RUDDER = {"tl": -0.5, "t1": -0.5, "t2": -0.15, "t3": 0.3, "t4": 0.65, "t5": 0.9}
TUCK = {"near1": 1.0, "near2": 0.4, "far1": 1.0, "far2": 0.4}
# Le ali ci sono due volte, col sopra e col rovescio (le ossa col nome dopo UNDER): di taglio una sparisce e compare l'altra, e nessuna si
# schiaccia mai sotto THIN. RAISED = quanto sta alta l'ala nel disegno, in gradi.
UNDER = "w"
THIN = 0.38
WINGS = ((("wa", "wb", *NEAR), 47.0), (("wfa", *FAR), 80.0))
# I petali in fila lungo il giro (da dietro la nuca, giu' per il petto, fin sopra il becco) e verso dove guarda ognuno (gradi, 0 = la coda).
RING = {"pt": 73, "pa": 42, "pb": 22, "pc": 3, "pd": -27, "pe": -53, "pf": -96, "pg": -123, "ph": -155, "pi": 165, "p3": 160, "p1": 136, "p2": 108, "p4": 85}
BEHIND = ("p3", "p1", "p2", "p4")
LAID = -14.0        # chiusi, si stendono tutti verso il corpo


def beat(t, down, bones, raised):
    """Un colpo d'ala visto di fianco (0 = alta, 1 = di taglio, 2 = tutta giu'). L'ala si assottiglia tutta insieme, come un foglio che si
    inclina, e quello che manca all'angolo lo fa la spalla: la punta scende di un passo regolare anche mentre l'ala e' di taglio."""
    tall = np.clip(1.0 - down, -1.0, 1.0)
    up = np.radians(raised)
    none = np.zeros(len(down))
    first = {f"{b}.{c}": np.asarray(t.get(f"{b}.{c}", none), float) for b in bones for c in ("giro", "lungo", "largo")}
    for name, way in (("", 1.0), (UNDER, -1.0)):
        flat = way * np.maximum(way * tall, THIN)
        turn = raised * tall - np.degrees(np.arctan2(flat * np.sin(up), np.cos(up)))
        for bone in bones:
            long = first[f"{bone}.lungo"]
            high = way * np.maximum((1.0 + long) * np.abs(flat), THIN)
            t[f"{name}{bone}.lungo"] = high - 1.0
            t[f"{name}{bone}.largo"] = first[f"{bone}.largo"] - 0.4 * long + 0.4 * (high - 1.0)
            # Vista di taglio, una penna girata di tanto sembra girata di poco; e dal rovescio gira al contrario.
            t[f"{name}{bone}.giro"] = first[f"{bone}.giro"] + turn if bone == bones[0] else first[f"{bone}.giro"] * flat
            t[f"{name}{bone}.via"] = (tall * way < 0 if way > 0 else tall >= 0).astype(float)


def bloom(t, seconds, loop, how, late, limp, stir):
    """Il collare: how = quanto e' aperto (1 = un fiore intero, 0 = il disegno, -1 = chiuso lungo il collo); late = ogni petalo dopo quello
    prima; limp = quanto penzola; stir = quanto trema."""
    n = len(t["body.y"])
    at = np.linspace(0, seconds, n)
    k, soft, shiver = (curve(seconds, line, loop) for line in (how, limp, stir))
    rate = max(round(17 * seconds), 1) / seconds
    t["fan.lungo"] = t["fan.largo"] = 0.3 * np.maximum(k, 0) - 0.55 * np.maximum(-k, 0)
    for i, (petal, look) in enumerate(RING.items()):
        back = at - late * i
        mine = np.interp(back % seconds if loop else np.maximum(back, 0), at, k)
        if not loop:
            mine[-1] = k[-1]
        opened, shut = np.maximum(mine, 0), np.maximum(-mine, 0)
        # Quelli dietro la testa sono disegnati gia' aperti: da fermi stanno accorciati, nascosti.
        size = 0.5 * opened - 0.12 * shut - 0.42 if petal in BEHIND else 0.3 * opened - 0.4 * shut
        to = lambda aim: (aim - look + 180) % 360 - 180
        turn = shut * np.clip(0.3 * to(LAID), -34, 34) + soft * np.clip(0.4 * to(-90), -38, 38) + shiver * np.sin(TAU * rate * at - 1.9 * i)
        t[f"{petal}.lungo"], t[f"{petal}.largo"], t[f"{petal}.giro"] = size, 1.4 * size, turn


def clips(r, bones, picture):
    made, write = book(r)
    beats = {}

    def do(title, s=None, loop=False, down=0.0, down_far=None, swing=0.0, swing_far=None, fold=0.0, fold_far=None, fan=0.0, rudder=0.0, tuck=0.0, open=0.0, late=0.006, limp=0.0, stir=0.0, droop=None, more=(), lag=0.01, **how):
        """down = il colpo d'ala; swing = gradi attorno alla spalla (piu' = in su); fold = ali chiuse; fan = penne aperte; rudder = coda a
        ventaglio; tuck = zampe verso la coda (meno = artigli avanti); open, late, limp, stir = il collare; droop = dove pendono i filamenti."""
        same = lambda v, near: near if v is None else v
        shut, shut_far = fold, same(fold_far, fold)
        write(title, s, loop, **layers(how, *more, follow(SWING, swing, lag), follow(SWING_FAR, same(swing_far, swing), lag), follow(FOLD, shut, lag * 0.5), follow(FOLD_FAR, shut_far, lag * 0.5),
                                       follow(NARROW, shut, 0.0), follow(NARROW_FAR, shut_far, 0.0),
                                       follow(FAN, fan, 0.004), follow(FAN_FAR, fan, 0.004), follow(RUDDER, rudder, 0.006), follow(TUCK, tuck, 0.015)))
        beats[title] = (down, same(down_far, down), droop)
        clip = made[title]
        bloom(clip["tracks"], clip["seconds"], loop, open, late, limp, stir)

    # Fermo: remate larghe e pigre, la testa inchiodata. Qualcosa si muove laggiu': sbircia, e in un lampo il collare e' un fiore enorme. Niente: lo richiude un petalo alla volta, con comodo.
    do("fermo", 5.0, loop=True, x="0:0 1.2:2 2.5:-3 3.2:1 5.0:0", y="0:0 .3:6 .8:-2 1.25:6 1.8:-2 2.4:-4 2.75:7 3.4:3 4.0:-3 4.35:5 5.0:0", roll="0:0 1.2:3 2.4:5 2.6:-7 3.3:-5 4.2:2 5.0:0", down="0:0 .34:1.45 .72:0 .96:0 1.3:1.45 1.7:0 2.5:.1 2.72:1.3 2.95:0 3.5:.12 4.1:0 4.4:1.4 4.8:0 5.0:0", swing="0:0 .34:-6 .72:4 1.3:-6 1.7:4 2.55:12 3.4:10 4.1:3 4.4:-6 5.0:0", fan="0:0 .3:7 .7:-3 1.25:7 1.7:-3 2.6:9 3.4:7 4.35:7 5.0:0", lag=0.02, rudder="0:0 .4:6 .9:-3 1.4:6 2.0:-6 2.65:20 3.3:16 4.2:0 5.0:0", tail="0:0 .4:-7 .9:5 1.4:-7 2.0:6 2.65:-12 3.3:-8 4.4:5 5.0:0", tuck="0:0 .4:10 1.4:10 2.65:-22 3.3:-16 4.4:8 5.0:0",
       head="0:0 1.9:0 1.97:11 2.5:12 2.58:-6 3.3:-4 3.7:0 5.0:0", jaw="0:-6 1.0:-22 2.5:-24 2.6:12 3.1:8 3.4:-22 4.6:-20 5.0:-6", open="0:-.12 .4:.1 .9:-.2 1.4:.06 2.0:-.6 2.5:-.75 2.64:1.12 3.3:1.0 3.9:-.5 4.5:-.3 5.0:-.12", late=0.022, stir="0:0 2.6:0 2.7:2.5 3.2:1.2 3.4:0 5.0:0", lid="0:.1 1.0:.1 1.06:1 1.12:1 1.2:.1 1.95:.45 2.5:.45 2.58:0 3.3:0 3.8:.7 4.4:.5 5.0:.1")
    # Cammina: nuota nell'aria come una medusa: il collare si apre mentre le ali salgono e si strizza a ogni remata.
    do("cammina", 1.7, loop=True, x="0:-2 .4:4 .9:0 1.7:-2", y="0:-4 .35:-6 .65:8 1.0:5 1.7:-4", roll="0:4 .35:0 .65:12 1.1:8 1.7:4", down="0:0 .24:.06 .62:1.8 .8:1.7 1.2:.2 1.5:0 1.7:0", swing="0:4 .3:10 .62:-6 .9:-10 1.4:0 1.7:4", fan="0:2 .3:-4 .6:9 .95:-4 1.7:2", rudder="0:4 .4:12 .7:-10 1.1:-4 1.7:4", tail="0:10 .4:2 .75:26 1.2:18 1.7:10", tuck="0:34 .7:58 1.7:34", neck="0:-4 .65:-10 1.7:-4", head="0:-2 .35:3 .65:-5 1.1:-3 1.7:-2", jaw=-22.0, open="0:.35 .28:.75 .62:-.8 .9:-.7 1.3:0 1.7:.35", late=0.012, lid=0.18, lag=0.022)
    # Incede: da élite: la sfilata. Il collare resta un fiore tutto aperto e fa la ruota a onde; le ali scendono piano a mantello, la testa punta prima uno e poi l'altro.
    do("incede", 1.6, loop=True, x=wave(2.5, 0.0, 1), y="0:-3 .4:-6 .8:6 1.2:2 1.6:-3", roll="0:-7 .5:-3 .9:-9 1.6:-7", down="0:.1 .3:.2 .7:1.35 .95:1.2 1.3:.3 1.6:.1", swing="0:6 .35:12 .7:-2 1.0:-6 1.6:6", fan="0:8 .4:4 .8:12 1.2:9 1.6:8", rudder=wave(6.0, 0.2, 1, 8.0), tail="0:4 .45:-6 .95:14 1.6:4", tuck=30.0, neck=wave(3.0, 0.1, 1, 6.0), head=wave(5.0, 0.35, 1, 3.0), jaw=-14.0, open="0:.8 .25:1 .55:.78 .8:1 1.1:.8 1.35:1 1.6:.8", late=0.02, lid=0.3, lag=0.022)
    # Corre: chiude tutto, si stende e rema fondo: due colpi e una scivolata, la coda dietro come uno strascico.
    do("corre", 1.0, loop=True, x="0:0 .28:5 .55:0 .75:4 1.0:0", y="0:-3 .13:-6 .27:6 .42:0 .56:9 .78:4 1.0:-3", roll="0:20 .14:15 .28:26 .42:19 .56:28 .8:23 1.0:20", down="0:0 .06:0 .24:1.75 .36:.1 .42:0 .57:1.75 .74:.4 .92:0 1.0:0", swing="0:-6 .06:4 .24:-14 .4:2 .57:-16 .78:-20 1.0:-6", fan="0:2 .22:11 .36:-5 .55:11 .74:0 1.0:2", rudder="0:-4 .28:-10 .44:0 .6:-10 .85:4 1.0:-4", tail="0:42 .16:34 .32:56 .46:42 .62:58 .85:50 1.0:42", tuck=66.0, neck="0:-6 .28:-11 .42:-6 .56:-12 1.0:-6", head="0:-13 .14:-8 .28:-16 .42:-12 .56:-18 .8:-14 1.0:-13", jaw=-24.0, open="0:-.7 .14:-.45 .28:-1 .42:-.6 .56:-1 .8:-.85 1.0:-.7", late=0.004, lid=0.25)
    # Galoppa: una freccia: ali a meta', punte che frullano, collare sparito.
    do("galoppa", 0.42, loop=True, x=wave(2.0, 0.1, 2, 2.0), y=wave(4.0, 0.2, 2, 3.0), roll=wave(2.5, 0.0, 2, 30.0), down=wave(0.6, 0.0, 2, 0.62), swing=wave(8.0, 0.1, 2, -6.0), fold=wave(0.08, 0.25, 2, 0.34), rudder=wave(3.0, 0.2, 2, -10.0), tail=wave(6.0, 0.35, 2, 58.0), tuck=76.0, neck=wave(3.0, 0.3, 2, -12.0), head=wave(-3.0, 0.3, 2, -15.0), jaw=-24.0, open=wave(0.08, 0.3, 2, -0.95), late=0.0, lid=0.35, puff=-0.03)
    # Morde: "guarda che fiore". Si impenna col collare tutto aperto, tremante; e da dietro il fiore, chiuso di colpo, parte il becco come una lancia.
    do("morde", x=".12:-8 .3:-20 .36:-22 .455:36 .56:33 .72:30 .9:4 1.05:0", y=".12:5 .3:17 .36:16 .46:-6 .56:-5 .72:-8 .88:12 1.05:0", roll=".12:-6 .3:-22 .36:-24 .455:13 .56:10 .74:12 .9:-6 1.05:0", neck=".3:10 .36:12 .455:-7 .56:-5 .74:-5 .9:2 1.05:0", neck_x=".36:0 .455:9 .56:8 .74:6 .88:0", head=".12:8 .3:14 .36:17 .455:-6 .5:-3 .56:2 .62:-7 .68:3 .74:-6 .9:4 1.05:0", jaw=".12:-18 .3:-24 .4:14 .455:-24 .74:-24 .84:6 1.05:0", open=".12:-.3 .26:1.1 .36:1.2 .44:-1 .72:-1 .86:.3 1.05:0", late=0.004, stir=".2:0 .28:4 .37:5 .43:0",
       down=".12:.5 .24:0 .37:0 .46:1.75 .56:1.6 .7:.5 .78:0 .9:1.5 1.0:.1 1.1:0", swing=".12:-6 .3:22 .37:26 .46:-14 .56:-18 .74:-6 .9:-6 1.05:0", fan=".3:14 .37:16 .46:2 .74:-4 .9:8 1.05:0", rudder=".3:24 .37:26 .47:-16 .74:-10 .9:8 1.05:0", tail=".12:-8 .3:-16 .37:-18 .47:46 .6:36 .74:38 .9:-6 1.05:0", tuck=".3:-34 .37:-38 .47:60 .74:54 .92:0", lid=".12:.2 .3:0 .44:.5 .74:.5 .86:0")
    # Piomba: sale, si chiude tutto come un ombrello e cade di punta; a un palmo da terra l'ombrello si apre.
    do("piomba", x=".14:-4 .3:-6 .5:-2 .62:9 .68:22 .88:20 1.08:3 1.26:0", y=".12:-7 .22:16 .34:38 .46:54 .54:50 .67:-4 .76:-9 .88:-6 1.04:13 1.26:0", roll=".14:-6 .3:-16 .4:-6 .5:38 .6:62 .65:56 .72:-20 .88:-14 1.06:8 1.26:0", down=".1:0 .22:1.8 .34:.1 .44:0 .65:.1 .71:0 .84:.3 .92:0 1.03:1.7 1.16:.1 1.26:0", swing=".1:8 .22:-8 .36:12 .5:0 .62:0 .7:24 .88:18 1.04:-8 1.2:0", fold=".38:0 .5:.85 .64:.9 .7:0", fan=".6:-6 .71:16 .88:10 1.05:0", rudder=".3:-8 .6:-20 .71:28 .88:22 1.08:0", tail=".14:8 .3:0 .5:52 .64:62 .72:-24 .88:-18 1.08:6 1.26:0", tuck=".2:20 .4:60 .62:80 .7:-66 .88:-58 1.04:10 1.26:0",
       neck=".4:2 .6:-12 .72:14 .88:10 1.08:0", head=".14:5 .3:12 .44:16 .6:-12 .72:14 .88:10 1.08:-4 1.26:0", jaw=".1:-22 .62:-24 .7:14 .86:6 .98:-20 1.26:0", open=".14:-.3 .34:.5 .44:.6 .54:-1 .65:-1 .705:1.2 .88:1.05 1.02:-.4 1.26:0", late=0.004, stir=".7:0 .74:4 .9:0", lid=".4:.3 .6:.5 .7:0 .86:.2 1.1:0")
    # Soffia: si fa piccolo, collare stretto, ali chiuse davanti; poi si apre TUTTO insieme e urla. I petali vibrano finche' ha fiato, e si afflosciano da se'.
    do("soffia", x=".28:-9 .335:-10 .385:12 .6:7 .8:-1 .95:0", y=".12:-4 .28:-9 .335:-10 .39:13 .6:9 .78:-3 .95:0", roll=[".28:14 .335:16 .39:-15 .6:-10 .8:4 .95:0", ".4~.62:0:1.2:.03"], puff=".28:-.05 .335:-.06 .39:.07 .6:.04 .8:0", down=".12:.6 .28:1.75 .335:1.8 .385:0 .62:0 .78:.9 .92:0", swing=".28:-16 .335:-18 .385:26 .6:20 .8:-4 .95:0", fan=".28:-8 .335:-9 .385:20 .6:15 .8:0", rudder=".28:-20 .335:-22 .385:28 .6:22 .85:0", tail=".28:22 .335:25 .39:-14 .6:-9 .85:3 1.0:0", tuck=".28:50 .335:54 .39:-40 .6:-30 .9:0", neck=".28:12 .335:14 .385:-9 .6:-7 .85:0", head=[".28:14 .335:17 .385:-12 .6:-9 .72:6 .9:0", ".4~.62:0:2:.03"], jaw=".12:-20 .335:-24 .385:20 .6:15 .7:-14 .95:0",
       open=".14:-.5 .3:-1 .335:-1 .385:1.3 .6:1.12 .78:-.4 .95:0", late=0.0, stir=".385:0 .4:5 .58:4 .66:0", limp=".6:0 .74:.6 .86:.3 1.0:0", lid=".14:.4 .3:.9 .335:.9 .37:.1 .6:.3 .7:.6 .9:0")
    # Posa: il mestiere di famiglia: si cala con la coda a terra, si guarda intorno dietro il collare chiuso, lascia li' il suo, e via.
    do("posa", x=".12:4 .24:4 .34:0 .6:-1 .8:-6 1.0:0", y=".12:8 .24:0 .34:-15 .5:-17 .58:-14 .64:-18 .8:14 1.0:0", roll=".12:4 .24:-14 .34:-30 .5:-32 .64:-30 .8:-6 1.0:0", down=".12:.2 .24:.7 .36:.55 .5:.7 .6:.5 .7:0 .82:1.7 .94:.1 1.05:0", swing=".24:8 .36:16 .6:14 .76:20 .86:-8 1.0:0", fan=".24:6 .36:12 .6:10 .8:0", rudder=".24:10 .36:34 .6:32 .8:-6 1.0:0", tail=".24:14 .34:34 .5:32 .58:40 .64:30 .82:-10 1.0:0", tuck=".24:-20 .36:-44 .58:-44 .63:-14 .8:20 1.0:0", neck=".24:8 .34:20 .6:20 .8:0", head=".24:6 .34:14 .4:22 .46:22 .5:0 .57:0 .62:14 .82:-4 1.0:0", jaw=".1:-24 .84:-24 1.0:0", open=".12:-.3 .3:-1 .6:-1 .68:-.9 .8:.7 .92:.4 1.05:0", lid=".3:.6 .46:.5 .5:0 .57:0 .6:1 .66:1 .74:.2 .9:0")
    # Chiama: "cu... cu". Due note, e a ogni nota il collare sboccia un petalo dopo l'altro. Poi ascolta chi ci e' cascato.
    do("chiama", x=".16:-3 .3:3 .5:-2 .64:4 .9:2 1.1:0 1.22:0", y=".14:-7 .28:8 .44:-3 .6:12 .78:6 1.0:2 1.25:0", roll=".14:10 .28:-16 .44:4 .6:-22 .8:-14 .96:6 1.1:5 1.25:0", down=".14:1.2 .28:0 .4:.1 .48:1.3 .6:0 .82:.1 .96:1.2 1.1:0 1.25:0", swing=".14:-6 .28:18 .46:-4 .6:24 .8:16 1.0:0", fan=".28:10 .46:0 .6:16 .8:10 1.0:0", rudder=".14:-10 .28:16 .46:-6 .6:26 .82:18 1.05:0", tail=".14:16 .28:-10 .46:12 .62:-18 .82:-12 1.05:4 1.25:0", tuck=".14:30 .28:-20 .46:16 .6:-30 .84:-10 1.1:0", neck=".14:10 .28:-8 .46:8 .6:-11 .8:-8 .96:4 1.2:0", head=".14:14 .28:-20 .38:-16 .47:12 .6:-26 .76:-22 .94:14 1.12:14 1.25:0", jaw=".12:-24 .2:-22 .27:16 .37:12 .42:-24 .52:-22 .59:20 .75:16 .84:-24 1.12:-22 1.25:0",
       open=".12:-.7 .27:.85 .36:.7 .46:-.6 .59:1.25 .78:1.05 .94:-.4 1.1:-.3 1.25:0", late=0.007, stir=".58:0 .62:3 .76:2 .84:0", lid=".12:.4 .27:.9 .38:.9 .46:.4 .58:1 .78:1 .88:.1 1.0:0 1.25:0")
    # Incita: si sposta di lato, il collare fa da sipario, e l'ala tesa dice: prego, dopo di voi.
    do("incita", x=".12:3 .24:8 .5:-12 .9:-13 1.1:-4 1.3:0", y=".14:4 .24:10 .5:-2 .9:-5 1.1:5 1.3:0", roll=".12:6 .24:-10 .5:14 .7:12 .8:18 .9:13 1.1:-4 1.3:0", down=".14:.3 .24:0 .4:1.0 .52:1.62 .9:1.58 1.08:.4 1.24:0", down_far=".14:.3 .24:0 .5:.1 .9:.14 1.06:1.2 1.24:0", swing=".24:12 .52:-34 .68:-28 .78:-42 .9:-34 1.1:0", swing_far=".24:8 .5:16 .9:12 1.1:0", fan=".24:8 .52:14 .9:12 1.1:0", rudder=".24:14 .5:-10 .9:-8 1.15:0", tail=".24:-10 .5:30 .9:26 1.15:-3 1.3:0", tuck=".24:-10 .5:46 .9:42 1.2:0", neck=".24:6 .5:8 .9:7 1.15:0", head=".24:-8 .5:8 .68:6 .78:20 .9:9 1.1:-3 1.28:0", jaw=".14:-24 .66:-24 .72:8 .8:-24 1.1:-24 1.3:0", open=".2:-.6 .3:-.7 .5:1.0 .9:.85 1.1:-.2 1.3:0", late=0.011, lid=".2:.3 .5:.5 .7:.5 .78:1 .86:.5 1.1:0")
    # Colpito: il fiore gli scoppia al contrario, petali da tutte le parti: sotto e' magro, e si vede. Precipita, si riprende, e si rimette il collare addosso in fretta.
    do("colpito", 1.0, x=".06:-24 .2:-30 .36:-22 .5:-16 .7:-6 .95:0", y=".06:9 .18:-2 .34:-14 .44:-12 .58:8 .76:-3 .95:0", roll=".06:-26 .17:-4 .32:26 .42:22 .56:-14 .72:5 .95:0", down=".06:0 .15:.7 .3:.35 .42:.05 .54:1.75 .66:.1 .8:1.0 .92:0", down_far=".06:.2 .16:1.5 .32:1.6 .42:.3 .55:1.75 .67:.1 .8:1.0 .92:0", swing=".05:30 .15:-16 .3:20 .42:28 .55:-12 .72:6 .92:0", fan=".05:22 .18:-6 .42:14 .6:4 .9:0", rudder=".06:30 .2:-14 .42:22 .7:4 .95:0", tail=".06:-22 .18:34 .34:4 .46:24 .6:-10 .8:4 .95:0", tuck=".06:-46 .2:36 .34:-20 .5:40 .8:6 .95:0", neck=".06:-14 .18:14 .34:6 .56:0", head=".05:-22 .15:24 .3:-10 .44:-16 .6:9 .8:-3 .95:0", jaw=".05:20 .2:8 .36:14 .5:-24 .8:-22 .95:0",
       open=".05:1.35 .15:-.4 .25:-1 .46:-1 .56:-.6 .66:.6 .78:.2 .95:0", late=0.002, stir=".03:0 .06:14 .16:9 .3:3 .4:0 .6:0 .68:5 .78:0", limp=".12:0 .24:.8 .44:.7 .58:0", lid=".04:1 .34:1 .42:.2 .6:0 .72:.6 .95:0")
    # Schiva: si chiude come un ventaglio, sottile, e il colpo passa; poi il collare scatta fuori: mancato.
    do("schiva", x=".05:2 .13:-20 .28:-25 .4:-7 .55:0", y=".05:4 .13:-9 .27:-13 .38:8 .55:0", roll=".05:-5 .13:24 .28:29 .39:-10 .55:0", down=".05:.1 .12:.45 .28:.5 .35:0 .45:1.0 .55:0", swing=".13:-10 .28:-12 .37:16 .5:0", fold=".04:0 .12:.8 .28:.86 .36:0", fan=".13:-8 .28:-8 .38:12 .5:0", rudder=".13:-20 .28:-20 .37:22 .55:0", tail=".05:-6 .13:50 .28:44 .38:-14 .55:0", tuck=".12:76 .28:76 .39:-14 .52:0", neck=".13:-10 .28:-10 .39:6 .52:0", head=".13:-14 .28:-17 .38:12 .47:9 .55:0", jaw=".06:-24 .34:-24 .39:12 .46:-10 .55:0", open=".04:-.3 .11:-1 .29:-1 .365:1.1 .45:.7 .55:0", late=0.003, stir=".35:0 .38:4 .5:0", lid=".08:.6 .28:.6 .36:0")
    # Balza: arriva a ritroso col collare e la coda aperti a paracadute, artigli avanti, e si riappende in aria.
    do("balza", x="0:12 .12:5 .3:-4 .42:-7 .56:1 .7:0", y="0:-4 .12:14 .26:18 .42:-9 .54:7 .7:0", roll="0:14 .12:-8 .26:-24 .42:-26 .56:7 .7:0", down="0:1.6 .1:1.2 .2:0 .4:.12 .45:0 .54:1.6 .64:.1 .7:0", swing="0:-10 .14:6 .28:24 .42:28 .54:-6 .7:0", fan="0:4 .2:6 .3:18 .42:20 .56:0", rudder="0:-12 .16:10 .28:32 .44:28 .6:0", tail="0:34 .14:0 .28:-16 .42:-20 .56:14 .7:0", tuck="0:50 .16:10 .3:-48 .42:-54 .55:18 .7:0", neck="0:-6 .28:12 .42:14 .56:0 .7:0", head="0:-8 .14:4 .28:12 .42:14 .56:-6 .7:0", jaw="0:-24 .4:-20 .46:6 .56:-22 .7:0", open="0:-1 .1:-.8 .22:1.15 .42:1.0 .54:-.7 .7:0", late=0.005, stir=".2:0 .25:3 .42:3 .48:0", lid="0:.4 .3:.1 .42:.6 .54:0 .7:0")
    # Cade: prova l'ultima bugia: apre il collare piu' che puo'. Non regge: i petali si afflosciano uno per uno, le ali cedono, e viene giu' disteso.
    do("cade", x=".08:-14 .2:-8 .35:0 .46:6 1.0:8", y=".08:14 .2:12 .32:4 .44:-56 .5:-50 .58:-60 1.0:-60", roll=".08:-22 .2:-12 .32:12 .44:26 .52:12 .6:14 1.0:14", squash=".4:0 .46:.12 .53:0 .6:.05 1.0:.05", down=".08:0 .16:.6 .26:.1 .34:.5 .44:0 1.0:0", down_far=".08:.2 .18:1.0 .3:.3 .42:0 1.0:0", swing=".07:26 .18:-6 .27:16 .38:26 .5:6 .58:12 .66:6 1.0:6", swing_far=".07:20 .27:10 .44:0 1.0:0", fold=".26:0 .34:.2 .5:.96 1.0:1", fold_far=".26:0 .4:.8 .48:1 1.0:1", fan=".07:18 .2:4 .27:14 .44:0 .6:7 1.0:7", rudder=".08:24 .22:10 .36:-8 .5:-6 .6:4 1.0:4", tail=".08:-20 .22:6 .34:20 .46:62 .54:54 .64:60 1.0:60", tuck=".08:-46 .24:10 .4:70 1.0:74",
       neck=".08:-12 .22:-6 .34:8 .46:-6 .54:12 .62:8 1.0:8", neck_y=".36:0 .5:-6 .62:-8 1.0:-8", head=".07:-20 .2:-12 .32:18 .46:-16 .54:22 .6:16 .68:20 1.0:20", jaw=".07:18 .26:12 .36:-10 .5:8 .62:-14 1.0:-16", open=".07:.4 .12:.2 .24:1.3 .3:1.15 .42:-.4 .56:-.8 1.0:-.8", late=0.013, stir=".18:0 .24:5 .32:7 .42:0", limp=".28:0 .46:.8 .6:1 1.0:1", lid=".06:.8 .18:0 .3:.1 .42:.8 .5:.6 .6:1 1.0:1", droop=".44:0 .58:-60 1.0:-74")
    # Si rialza: un petalo si alza da solo a controllare. Poi un altro. Via libera: un colpo d'ali ed e' di nuovo un fiore.
    made["si_rialza"] = rise(r, made["cade"], 1.4, (0.46, 0.76), **layers(dict(x=".5:0 .66:-5 .84:3 1.05:0", y=".4:0 .56:3 .66:-3 .8:19 .96:-3 1.15:3 1.3:0", roll=".4:0 .58:-7 .68:5 .8:-14 .98:4 1.2:0", tail=".46:0 .66:10 .8:-18 .98:9 1.2:0", neck=".24:0 .36:-8 .46:-5 .6:0", head=".24:0 .36:-10 .5:-2 .68:10 .82:-10 1.0:4 1.2:0", jaw=".6:0 .8:14 .92:-20 1.2:0"),
                                                                       follow(SWING, ".4:0 .56:10 .68:22 .8:0 .93:10 1.06:-4 1.2:0", 0.01), follow(SWING_FAR, ".5:0 .68:14 .8:0 1.2:0", 0.01), follow(FAN, ".6:0 .8:14 .95:0", 0.004), follow(RUDDER, ".6:0 .8:22 1.0:-4 1.2:0", 0.0), follow(TUCK, ".5:0 .7:-24 .84:30 1.1:8 1.3:0", 0.01)))
    beats["si_rialza"] = (".58:0 .68:0 .8:1.75 .93:.05 1.06:1.2 1.2:0",) * 2 + ("0:-74 .4:-74 .7:-10 .9:0",)
    t = made["si_rialza"]["tracks"]
    t["lid_near.lungo"] = np.clip(curve(1.4, "0:1 .24:1 .32:.4 .42:.4 .5:1 .56:1 .66:.3 .8:0 1.4:0"), 0, 1)
    bloom(t, 1.4, False, "0:-.8 .5:-.8 .66:-.5 .82:1.15 1.0:.8 1.2:0", 0.006, "0:1 .46:1 .68:.1 .8:0", ".76:0 .84:4 1.0:0")
    for petal, start in (("pb", 0.1), ("pa", 0.26)):
        lift = curve(1.4, f"{start}:0 {start + .07}:1 {start + .13}:.7 {start + .2}:1 .52:.9 .62:0")
        t[f"{petal}.giro"] = t[f"{petal}.giro"] * (1 - lift) + 8.0 * lift
        t[f"{petal}.lungo"], t[f"{petal}.largo"] = (t[f"{petal}.{c}"] * (1 - lift) + v * lift for c, v in (("lungo", 0.1), ("largo", 0.14)))
    # Stanco: il collare gli pesa. Ogni volta che lo tira su, quello ricade; due remate per restare in aria, e un'altra bugia che non riesce.
    do("stanco", 3.0, loop=True, x="0:0 .8:3 1.5:4 2.2:-1 3.0:0", y="0:-3 .3:-5 .8:-9 1.3:-12 1.6:-12 1.85:0 2.05:-4 2.35:6 3.0:-3", roll="0:4 .8:7 1.5:12 1.85:-3 2.1:3 2.35:-3 3.0:4", down="0:.3 .8:.42 1.4:.5 1.62:0 1.88:1.7 2.08:.05 2.34:1.7 2.65:.2 3.0:.3", swing="0:-14 .8:-20 1.4:-26 1.62:4 1.88:-14 2.08:2 2.34:-14 2.65:-8 3.0:-14", fan="0:-3 1.4:-6 1.7:4 1.88:8 2.05:-4 2.32:8 3.0:-3", lag=0.03, rudder="0:-8 1.4:-14 1.9:10 2.5:4 3.0:-8", tail="0:-6 .8:-9 1.5:-12 1.75:0 2.0:-10 2.2:4 2.5:-8 3.0:-6", tuck="0:-6 1.5:-10 1.9:14 2.4:10 3.0:-6", far1="0:12 1.5:16 2.0:0 3.0:12",
       neck="0:12 .8:15 1.5:22 1.85:5 2.1:11 2.35:5 3.0:12", head="0:12 .8:15 1.5:20 1.85:2 2.1:10 2.35:4 3.0:12", jaw="0:4 .8:7 1.5:9 1.8:-14 2.4:0 3.0:4", open="0:-.5 .4:-.55 .75:.15 .95:-.3 1.5:-.7 1.9:.5 2.1:0 2.36:.35 2.7:-.3 3.0:-.5", late=0.02, limp="0:.8 .5:.8 .75:.3 1.0:.8 1.5:1 1.9:.1 2.4:.2 3.0:.8", lid="0:.45 .7:.5 1.1:.8 1.35:1 1.58:1 1.68:.2 2.1:.4 2.4:.25 3.0:.45")
    # Teme: tutto chiuso, la testa ritirata nel collare come in un bavero, l'ala lontana davanti. Trema. Prova ad aprire: due petali, e li richiude.
    do("teme", 2.0, loop=True, x=lambda p: -10.0 + 0.8 * np.sin(TAU * 21 * p), y=wave(1.5, 0.0, 2, 6.0), roll=lambda p: -10.0 + 0.7 * np.sin(TAU * 21 * p + 1), down=0.0, swing=lambda p: -4.0 + 1.2 * np.sin(TAU * 19 * p), fold=0.86, fan=-4.0, rudder=-20.0, tail=lambda p: 10.0 + 1.6 * np.sin(TAU * 20 * p), tuck=44.0, neck="0:22 .9:22 1.02:10 1.4:10 1.52:22 2.0:22", head="0:18 .9:18 1.0:2 1.18:2 1.24:10 1.42:10 1.52:18 2.0:18", reach=-13.0, jaw=lambda p: -23.0 + 2.5 * np.sin(TAU * 24 * p), open="0:-1 .92:-1 1.06:.25 1.36:.15 1.48:-1 2.0:-1", late=0.004, stir="0:2.2 .9:2.2 1.05:6 1.4:6 1.5:2.2 2.0:2.2", limp=0.15, lid="0:.75 .9:.75 1.0:0 1.2:0 1.24:.5 1.28:0 1.42:0 1.52:.75 2.0:.75")
    # Pronto: il fiore aperto e, in mezzo, il becco puntato. Fermo. Si muove solo un'onda che gli gira fra i petali.
    do("pronto", 1.6, loop=True, x=wave(0.6, 0.0, 1, 4.0), y=wave(1.2, 0.0, 1, 3.0), roll=wave(0.8, 0.2, 1, 4.0), down=wave(0.04, 0.0, 2, 0.05), swing=wave(1.5, 0.0, 2, 16.0), fan=wave(1.2, 0.0, 4, 9.0), rudder=wave(2.0, 0.0, 2, 14.0), tail=wave(3.0, 0.1, 1, 4.0), tuck=-28.0, neck=8.0, head=wave(1.0, 0.3, 1, 5.0), jaw=-24.0, open=wave(0.16, 0.0, 1, 0.92), late=1.6 / 14, stir=0.7, lid=0.4)
    # Esulta: pop! pop! il collare scatta due volte, e lui con lui.
    do("esulta", x=".12:-2 .3:3 .5:1 .64:0", y=".08:-8 .18:10 .3:-3 .42:12 .54:-3 .64:0", roll=".08:8 .18:-12 .3:4 .42:-16 .54:4 .64:0", down=".08:.2 .12:0 .2:1.7 .3:.1 .34:0 .43:1.7 .54:.1 .64:0", swing=".1:14 .2:-4 .31:16 .43:-4 .56:6 .64:0", fan=".1:-4 .2:14 .31:-2 .43:14 .6:0", rudder=".08:-10 .19:24 .31:-6 .43:26 .56:0", tail=".08:14 .2:-12 .31:10 .43:-14 .55:4 .64:0", tuck=".08:20 .19:-24 .31:20 .43:-26 .56:0", neck=".08:6 .2:-7 .31:4 .43:-8 .56:0", head=".08:12 .2:-13 .31:6 .43:-16 .55:4 .64:0", jaw=".06:-24 .14:-22 .19:14 .28:-24 .38:-20 .43:16 .52:-18 .64:0", open=".08:-.9 .17:1.1 .29:-.9 .4:1.25 .5:.8 .64:0", late=0.002, stir=".14:0 .18:4 .3:0 .38:0 .42:5 .54:0", lid=".12:.4 .2:.9 .26:.5 .42:1 .5:.9 .56:0")
    # Trionfa: chiude tutto e aspetta gli occhi di tutti; poi lo svela petalo per petalo, un giro intero, le ali alte; in fondo un mezzo inchino, senza smettere di guardarti.
    do("trionfa", x=".12:-3 .3:-4 .56:2 .8:6 .92:5 1.05:0", y=".12:-7 .3:4 .56:14 .7:14 .84:-4 .94:-4 1.05:0", roll=".12:12 .28:2 .56:-20 .7:-19 .84:20 .94:18 1.05:2 1.12:0", down=".12:1.6 .2:1.5 .36:.6 .5:0 .72:.05 .84:1.5 .94:1.45 1.06:.1 1.12:0", down_far=".12:1.6 .2:1.5 .36:.6 .5:0 .94:.1 1.12:0", swing=".12:-16 .22:-16 .5:20 .7:24 .84:-24 .94:-24 1.08:0", swing_far=".12:-10 .22:-10 .5:12 .94:12 1.08:0", fan=".2:-6 .5:14 .7:16 .84:10 1.08:0", rudder=".2:-20 .5:22 .7:27 .84:14 1.08:0", tail=".12:26 .22:24 .5:-10 .7:-14 .84:26 .94:24 1.1:0", tuck=".2:56 .5:-20 .7:-24 .84:36 .94:32 1.08:0", neck=".12:12 .22:12 .5:-7 .7:-8 .84:10 .94:9 1.08:0", head=".12:18 .22:18 .5:-8 .7:-12 .84:8 .94:8 1.08:0", jaw=".08:-24 .58:-24 .64:12 .74:8 .82:-24 1.0:-24 1.12:0", open=".1:-1 .2:-1 .32:1.25 .8:1.2 .94:1.0 1.08:0", late=0.026, stir=".6:0 .66:3 .78:0", lid=".12:.9 .22:.9 .32:.3 .6:.6 .8:.35 .96:.35 1.06:0")
    # Sussulta: il collare gli si chiude da solo, clac, e resta una cosina magra. Un petalo solo e' rimasto dritto.
    do("sussulta", x=".06:-8 .3:-10 .58:0", y=".05:6 .15:-9 .32:-10 .46:4 .58:0", roll=".06:-10 .16:6 .32:7 .58:0", down=".05:0 .13:.4 .34:.35 .4:0 .47:1.3 .54:0 .58:0", swing=".05:18 .13:-4 .34:-2 .5:0", fold=".05:0 .12:.66 .32:.7 .41:0", fan=".05:12 .12:-6 .32:-6 .46:0", rudder=".05:16 .12:-20 .34:-20 .5:4 .58:0", tail=".06:-12 .15:24 .34:20 .58:0", tuck=".06:-30 .14:50 .34:50 .56:0", neck=".06:-8 .15:12 .34:10 .56:0", head=".06:-12 .14:10 .22:6 .34:6 .54:0", jaw=".04:16 .11:-24 .42:-24 .58:0", open=".045:.9 .1:-1 .34:-1 .46:.3 .58:0", late=0.001, stir=".08:0 .11:5 .3:3 .4:0", lid=".3:0 .4:0 .44:1 .48:1 .54:0")
    t = made["sussulta"]["tracks"]
    lift = curve(made["sussulta"]["seconds"], ".1:0 .15:1 .3:1 .36:0")
    for c, v in (("giro", 6.0), ("lungo", 0.12), ("largo", 0.17)):
        t[f"pa.{c}"] = t[f"pa.{c}"] * (1 - lift) + v * lift
    afloat(made, 12.0)
    at = table(bones)
    ends = {}
    for title, clip in made.items():
        t, s, loop = clip["tracks"], clip["seconds"], clip["loop"]
        near, far, droop = beats[title]
        for line, (names, raised) in zip((near, far), WINGS):
            beat(t, curve(s, line, loop), names, raised)
        # La palpebra oltre meta' si chiude del tutto: a tre quarti, sotto restava un filo rosso a U, un sorriso.
        if "lid_near.lungo" in t:
            t["lid_near.lungo"] = np.interp(t["lid_near.lungo"], (0.0, 0.5, 0.58), (0.0, 0.5, 1.0))
        # Raccolte, le zampe si fermano contro la pancia: non passano dall'altra parte.
        for bone in TUCK:
            t[f"{bone}.giro"] = np.where(t[f"{bone}.giro"] > 0, 0.7, 1.0) * t[f"{bone}.giro"]
        # Raccolte del tutto, spariscono sotto le piume della pancia invece di spuntare a pezzetti.
        for leg in ("near", "far"):
            in_ = np.clip((t[f"{leg}1.giro"] - 12.0) / 20.0, 0, 1)
            in_ = in_ * in_ * (3 - 2 * in_)
            t[f"{leg}1.giro"], t[f"{leg}2.giro"] = t[f"{leg}1.giro"] * (1 - 0.75 * in_), t[f"{leg}2.giro"] * (1 - 0.75 * in_)
            t[f"{leg}1.y"] = t.get(f"{leg}1.y", 0.0) + 22.0 * in_
            # Ormai coperte: col corpo steso spunterebbero di sopra, fra la groppa e la coda.
            t[f"{leg}1.via"] = t[f"{leg}2.via"] = (in_ > 0.8).astype(float)
        screened(clip, bones, ("neck",))
        # La testa resta inchiodata nel vuoto col suo collare: chi si muove e' il corpo.
        if title in ("fermo", "pronto"):
            x, y, whole = place(t, at, "neck", at["neck"][1], len(t["body.y"]))
            t["neck.x"], t["neck.y"], t["neck.giro"] = t.get("neck.x", 0.0) + 0.75 * (x - x[0]), t.get("neck.y", 0.0) + 0.75 * (y - y[0]), 2 * t.get("neck.giro", 0.0) - whole
        off_ground({title: clip}, bones, picture, room=-2.0 if title in ("cade", "si_rialza") else 0.0)
        for chain, late in ((WHISKER, 10.5), (WHISKER_FAR, 9.8)):
            last = hang(clip, bones, chain, start=ends.get(chain) if title == "si_rialza" else None, target=curve(s, droop, loop) if droop else None, end=title != "cade", speed=late)
            if title == "cade":
                ends[chain] = last
    made["teme"]["slow"] = (0.5, ["lid_near", "neck", "head", "fan", "wa", "wb", "wfa", *NEAR, *FAR])     # testa e ali vengono da lontano: arrivano piano, senza scatto
    return stride(made, cammina=110.0, incede=236.0, corre=230.0, galoppa=170.0)
