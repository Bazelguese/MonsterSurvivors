"""Martin pescatore, stadio 3: il maestro di spada. Il becco e' la spada, l'ala d'acciaio e' il mantello: gli fa da ventaglio, da lama larga
e da scudo. Non si muove quasi mai, e mai due cose insieme; quando si muove tutto, e' un colpo solo. Dopo, ogni piuma torna al suo posto,
una alla volta, dall'alto al basso, con un clic.
Fermo: le piume si alzano e si richiudono in fila. Colpisce: raccoglie il collo a esse, aspetta, e un affondo lunghissimo; resta li'; scuote
la punta. Piomba: su chiuso, in cima apre le due ali e si ferma, poi giu' col becco a piombo. Soffia: un fendente d'ala, da dietro in avanti.
Posa: la punta dell'ala traccia un arco per terra. Chiama: gonfia la gola bianca e fa tintinnare il mantello. Incita: un inchino, con l'ala
portata al petto. Schiva: l'ala davanti, come uno scudo. Stanco: appoggiato al becco come a un bastone. Contento: il saluto con la spada.
Trionfa: un taglio verso il cielo, le ali tutte aperte, e le piume che rientrano."""

import numpy as np

import rig_martin
from rig_four import TAU, curve
from rig_moves import wave

SOIL = -186.0      # quanto scende la punta del becco per toccare terra
FLOOR = 253.0
# Quanto ogni piuma prende dell'apertura (fan = l'ala vicina, veil = l'altra), e in che ordine parte.
FAN = {"p1": (1.0, 0), "p2": (0.8, 1), "p3": (0.6, 2), "p4": (0.4, 3), "p5": (0.2, 4), "p6": (0.0, 5), "tuft": (0.35, 0), "q4": (0.42, 1), "q5": (0.32, 2), "q6": (0.18, 3), "q7": (0.06, 4)}
# Le piume dell'altra ala: quanto prendono dell'apertura, e quanto si allungano da aperte.
VEIL = {"f1": (1.0, 1.12), "f2": (0.93, 1.15), "f3": (0.86, 1.12), "f4": (0.79, 1.02), "f5": (0.72, 0.9), "f6": (0.65, 0.75), "g1": (0.96, 0.95), "g2": (0.83, 0.95), "g3": (0.7, 0.85)}
# Quanto e' lunga l'altra ala mentre gira (gradi, lunghezza): si ritira, passa dietro al petto, e cresce solo quando punta gia' in avanti.
GROW = [(0, 0.0), (12, -0.5), (25, -0.72), (84, -0.72), (116, 0.7), (135, 1.0)]
LATE = 0.018
PLUMES = ("p1", "p2", "p3", "p4", "p5", "p6")


def blades(clip, how):
    """arm = tutta l'ala (gradi, + = su e indietro, - = in avanti davanti al petto), fan = quanto si apre (gradi della piuma piu' in alto),
    veil = l'altra ala, che si apre in avanti e in su (90 = dritta avanti, 150 = quasi in piedi). Le piume partono una dopo l'altra."""
    t, s, loop = clip["tracks"], clip["seconds"], clip["loop"]
    n = len(t["body.giro"])
    for key, table in (("arm", {"arm": (1.0, 0)}), ("fan", FAN)):
        value = np.resize(curve(s, how.get(key, 0.0), loop), n)
        for bone, (share, late) in table.items():
            turn = rig_martin.later(value, LATE * late, s, loop)
            if not loop:
                turn = np.append(turn[:-1], value[-1])
            t[f"{bone}.giro"] = np.asarray(t.get(f"{bone}.giro", 0.0), float) + share * turn
    if "veil" in how:
        value = np.resize(curve(s, how["veil"], loop), n)
        size = np.interp(value, *zip(*GROW))
        for bone, (share, most) in VEIL.items():
            long = np.where(size > 0, size * most, size)
            t[f"{bone}.giro"] = -share * value
            t[f"{bone}.lungo"] = long
            t[f"{bone}.largo"] = 0.4 * long + 0.16 * np.maximum(size, 0.0)
    return clip


def trail(r, clip, floor=FLOOR):
    """L'acciaio non entra per terra: se le punte toccano, l'ala si alza quanto basta e striscia (dietro o davanti, da che parte sta)."""
    t = clip["tracks"]
    for arm, tips in (("arm", r.tips),):
        n = len(t["body.giro"])
        base = np.asarray(t.get(f"{arm}.giro", np.zeros(n)), float) * np.ones(n)
        more, sign = np.zeros(n), None
        for _ in range(45):
            t[f"{arm}.giro"] = base + more
            spots = np.stack([rig_martin.place(r, t, bone, np.array((x, -y), float)) for bone, x, y in tips])
            deep = np.maximum(-spots[:, 1] - floor, 0.0)
            if sign is None:
                root = rig_martin.place(r, t, arm, r.root[arm])
                low = spots[:, 0][deep.argmax(0), np.arange(n)]
                sign = np.where(low >= root[0], 1.0, -1.0)
            if deep.max() <= 0.3:
                break
            more = more + sign * np.minimum(deep.max(0) * 0.45, 5.0)
        wide = np.pad(more, 5, mode="wrap" if clip["loop"] else "edge")
        most = np.stack([np.roll(wide, k) for k in (-2, -1, 0, 1, 2)])
        most = most[np.abs(most).argmax(0), np.arange(len(wide))]
        t[f"{arm}.giro"] = base + np.convolve(most, np.ones(5) / 5, "same")[5:-5]
    return clip


def split(how):
    return {k: how.pop(k) for k in ("arm", "fan", "veil") if k in how}


def one(at, much, up=0.1, stay=0.16, down=0.05, over=0.2):
    """Una piuma sola: si alza, aspetta, si richiude con un clic (rimbalza appena)."""
    return f"{at:.3f}:0 {at + up:.3f}:{much} {at + up + stay:.3f}:{much} {at + up + stay + down:.3f}:{-much * over:.2f} {at + up + stay + down + 0.06:.3f}:0"


def row(start, step, much, names=PLUMES, **how):
    """Le piume in fila, una alla volta."""
    return {name: one(start + step * i, much, **how) for i, name in enumerate(names)}


def clips(r):
    made, plain = rig_martin.book(r)
    holds = []

    def do(title, s=None, loop=False, **how):
        own = split(how)
        plain(title, s, loop, **how)
        blades(made[title], own)

    def gait(*args, **how):
        own = split(how)
        return blades(rig_martin.gait(r, *args, **how), own)
    nail = lambda title, much, what="head", **where: holds.append((title, dict(much=much, what=what, **where)))
    nod = lambda p: np.sin(TAU * 2 * p)

    # Fermo: solo il respiro. Una piuma alla volta si alza e si richiude, giu' per il mantello. Poi il becco si gira piano a guardare, e torna.
    do("fermo", 5.6, loop=True, puff=wave(0.018, 0.0, 2), y=wave(1.0, 0.05, 2), arm=wave(1.6, 0.1, 2), lean="0:0 3.6:0 4.1:8 4.7:8 5.2:0", fold="0:0 3.5:0 4.1:10 4.7:10 5.2:0", look="0:0 3.5:0 3.62:11 4.7:11 4.86:0", crest="0:0 3.5:0 3.62:-9 4.1:0", plume1="0:0 3.5:0 3.62:12 4.2:0", plume2="0:0 3.55:0 3.67:9 4.2:0",
       lid="0:0 2.7:0 2.85:1 3.2:1 3.36:0 5.0:0", bib_largo=wave(0.03, 0.1, 2), **row(0.4, 0.36, 15.0))
    # Va: passi lunghi e alti, il piede si posa di punta, il busto non oscilla; il mantello gli striscia dietro.
    made["cammina"] = gait(1.0, (0.0, 0.5), 0.6, 40.0, 20.0, curl=26.0, y=lambda p: 1.5 * nod(p + 0.05) + 2.0, kneel=2.0, arm=lambda p: 4.0 + 3.0 * nod(p + 0.15), fan=lambda p: 6.0 + 6.0 * nod(p), lean=lambda p: 6.0 + 3.0 * nod(p + 0.1), fold=lambda p: 10.0 - 5.0 * nod(p + 0.1), look=0.0, tail1=lambda p: 6.0 * nod(p + 0.1))
    # Corre: tutto inclinato in avanti, collo e becco una riga sola, l'ala tesa dietro.
    # Incede: da élite: il duellante che misura la distanza: basso, il becco puntato e fermo come una lama, l'ala d'acciaio aperta di fianco; un passo lungo, e si pianta.
    made["incede"] = gait(0.8, (0.0, 0.5), 0.46, 54.0, 18.0, curl=30.0, roll=8.0, x=2.0, y=lambda p: -4.0 + 2.6 * nod(p + 0.05), kneel=lambda p: 7.0 + 2.0 * nod(p + 0.1), lean=lambda p: 17.0 + 3.0 * nod(p + 0.12), fold=lambda p: 14.0 - 4.0 * nod(p + 0.1), look=2.0, arm=lambda p: 14.0 + 4.0 * nod(p + 0.2), fan=lambda p: 14.0 + 6.0 * nod(p + 0.3), tail1=lambda p: 8.0 * nod(p + 0.15), crest=-6.0, plume1=lambda p: 8.0 + 4.0 * nod(p + 0.3), plume2=lambda p: 6.0 + 3.0 * nod(p + 0.36))
    made["corre"] = gait(0.46, (0.0, 0.5), 0.36, 48.0, 17.0, curl=38.0, roll=24.0, x=4.0, y=lambda p: 4.0 * np.sin(TAU * (2 * p + 0.6)), kneel=lambda p: 12.0 + 3.0 * nod(p + 0.1), lean=38.0, look=4.0, tall=0.05, arm=lambda p: -2.0 + 5.0 * nod(p + 0.2), fan=lambda p: -14.0 + 5.0 * nod(p + 0.3), tail1=lambda p: 10.0 + 6.0 * nod(p + 0.2), crest=8.0, plume1=-14.0, plume2=-12.0)
    # Al galoppo: a balzi lunghi e radenti, e l'ala che batte una volta a balzo per tenerlo su.
    made["galoppa"] = gait(0.52, (0.0, 0.42), 0.14, 54.0, 21.0, curl=46.0, roll=lambda p: 30.0 + 5.0 * np.sin(TAU * p), x=6.0, y=lambda p: 10.0 * np.sin(TAU * (p + 0.4)) + 8.0, kneel=lambda p: 16.0 + 5.0 * nod(p + 0.2), lean=36.0, look=3.0, tall=0.06, arm=lambda p: 34.0 - 34.0 * np.sin(TAU * (p + 0.2)), fan=lambda p: 14.0 - 22.0 * np.sin(TAU * (p + 0.12)), tail1=lambda p: 12.0 + 8.0 * np.sin(TAU * (p + 0.1)), crest=8.0, plume1=-14.0, plume2=-12.0)
    # Colpisce: il collo si raccoglie a esse, il mantello si stringe, e niente si muove. Poi l'affondo: collo e becco una riga sola, lunghissima.
    # Resta. Scuote la punta, e torna dritto mentre le piume si richiudono.
    do("morde", x=".14:-8 .4:-11 .465:30 .7:30 .86:11 1.0:0", y=".14:-7 .4:-9 .465:-16 .7:-16 .9:0", roll=".14:-6 .4:-9 .465:30 .7:29 .88:7 1.02:0", fold=".14:42 .4:50 .455:-6 .7:-5 .84:12 1.0:0", lean=".14:8 .4:8 .465:52 .7:50 .88:8 1.04:0", tall=".4:0 .465:.14 .7:.11 .84:0", look=".14:2 .4:2 .465:2 .7:2 .76:24 .8:-9 .88:0", hf_x=".4:0 .465:32 .8:32 .94:0", hf_y=".4:0 .43:10 .465:0 .8:0 .87:10 .94:0",
       arm=".14:-3 .4:-4 .48:26 .62:18 .72:20 .95:0", fan=".12:-16 .4:-20 .5:26 .66:16 .8:20 1.02:0", crest=".4:-6 .47:14 .7:6 .9:0", plume1=".4:10 .47:-18 .7:-8 .9:0", plume2=".4:8 .47:-15 .7:-6 .9:0", tail1=".4:-8 .47:16 .7:8 .95:0", lid=".1:0 .2:.45 .43:.45 .46:0 .88:0 .95:1 1.05:1 1.12:0")
    # Piomba: su stretto nel mantello; in cima apre tutte e due le ali e si ferma, appeso; poi giu', e il becco scende dall'alto come una spada.
    do("piomba", y=".14:-14 .28:-16 .44:66 .56:80 .64:74 .7:0 .8:-18 1.0:-18 1.2:0", x=".14:-4 .28:-6 .5:-4 .64:4 .7:18 1.0:18 1.25:0", back=".29:0 .33:1 .66:1 .7:0", roll=".14:12 .28:14 .4:-6 .56:-14 .64:-12 .7:34 .8:38 1.0:34 1.22:0", lean=".14:12 .28:14 .44:-8 .56:-26 .64:-28 .7:36 .8:42 1.0:36 1.2:0", fold=".14:26 .28:30 .44:0 .56:26 .64:30 .7:-8 .84:0", look=".14:10 .28:6 .44:-20 .56:18 .64:22 .7:40 .8:46 1.0:34 1.18:0",
       arm=".14:-4 .3:-6 .38:-6 .5:70 .64:84 .7:40 .8:14 .9:20 1.1:0", fan=".14:-16 .38:-24 .5:18 .64:26 .7:-14 .8:20 1.0:12 1.25:0", veil=".36:0 .5:140 .64:150 .72:0", hn_g=".33:0 .46:-30 .62:-26 .69:0", hf_g=".33:0 .46:34 .62:28 .69:0", crest=".4:8 .58:-12 .7:16 .86:-6 1.1:0", plume1=".4:-12 .58:16 .7:-18 .86:6 1.1:0", plume2=".4:-10 .58:13 .7:-16 .86:5 1.1:0", tail1=".4:18 .58:-14 .72:20 .9:-6 1.1:0", lid=".5:0 .54:.35 .66:.35 .7:0 1.02:0 1.1:1 1.2:1 1.28:0")
    # Soffia: un fendente d'ala. La porta su dietro, stretta come una lama; un istante; e la cala in avanti aprendola: parte il vento.
    do("soffia", arm=".1:12 .24:78 .3:82 .37:-84 .46:-92 .6:-60 .84:0", fan=".1:0 .24:-22 .3:-24 .37:22 .5:26 .66:12 .9:0", x=".24:-9 .3:-10 .37:15 .5:13 .8:0", roll=".24:-9 .3:-10 .37:20 .5:17 .8:0", lean=".24:14 .3:15 .37:22 .5:18 .8:0", fold=".24:26 .3:28 .37:0", look=".24:4 .37:2 .5:2 .8:0", y=".24:3 .3:3 .37:-9 .5:-8 .8:0", kneel=".3:0 .38:7 .5:6 .8:0", hf_x=".3:0 .37:20 .66:20 .8:0", hf_y=".3:0 .34:8 .37:0 .66:0 .73:8 .8:0", tail1=".24:-12 .38:20 .55:4 .8:0", crest=".3:-6 .39:14 .55:0", plume1=".3:8 .39:-16 .55:0", plume2=".3:7 .39:-14 .55:0", lid=".16:0 .24:.6 .32:.6 .36:0", puff=".24:.04 .37:-.02 .6:0")
    # Posa: si abbassa, porta l'ala avanti rasoterra e con la punta traccia un arco; lo guarda; e la ritira.
    do("posa", arm=".12:0 .24:-58 .36:-74 .56:-104 .66:-108 .78:-50 .96:0", fan=".12:-10 .24:-20 .6:-24 .8:-8 1.0:0", roll=".22:14 .5:22 .66:20 .88:0", kneel=".22:8 .6:10 .86:0", y=".22:-8 .5:-12 .66:-11 .88:0", x=".22:-6 .5:2 .66:2 .88:0", lean=".22:20 .4:26 .56:34 .68:32 .9:0", fold=".22:22 .4:16 .56:8 .9:0", look=".2:30 .36:38 .56:30 .68:30 .74:40 .9:0", hf_x=".08:0 .18:20 .8:20 .94:0", hf_y=".08:0 .13:9 .18:0 .8:0 .87:9 .94:0", tail1=".22:12 .4:-8 .56:12 .8:0", lid=".2:0 .28:.45 .62:.45 .7:0", crest=".24:-6 .6:-8 .9:0", plume1=".24:8 .6:6 .9:0")
    # Chiama: alza il becco piano, a occhi chiusi, la gola si gonfia; e due clic secchi di becco, col mantello che vibra. Chi deve sentire, sente.
    ring = lambda a, b, much, step=0.05: f"{a}~{b}:0:{much}:{step}"
    do("chiama", lean=".24:-12 .9:-13 1.1:0", fold=".24:14 .32:4 .56:16 .66:2 .92:6 1.1:0", look=".26:-34 .5:-30 .62:-46 .9:-42 1.12:0", tall=".26:.04 .9:.05 1.1:0", y=".12:-3 .3:3 .9:4 1.1:0", arm=".1:0 .3:20 .5:16 .68:30 .9:26 1.06:-3 1.16:0", fan=".1:0 .3:14 .5:8 .68:24 .9:18 1.06:-6 1.16:0", lid=".12:0 .24:1 .94:1 1.04:0", jaw=".3:0 .33:13 .37:0 .66:0 .69:17 .74:0",
       bib_largo=".12:0 .28:.45 .34:.2 .56:.55 .7:.24 .92:.34 1.06:0", bib_lungo=".12:0 .28:.2 .34:.08 .56:.24 .7:.1 .92:.14 1.06:0", n3_largo=".12:0 .28:.22 .34:.06 .56:.28 .7:.08 .92:.12 1.06:0", n2_largo=".12:0 .28:.3 .34:.1 .56:.36 .7:.12 .92:.18 1.06:0", puff=".28:.03 .55:.03 .68:.01 .95:0", crest=".24:-10 .66:-18 .9:-12 1.1:0", plume1=".24:14 .66:22 .9:14 1.1:0", plume2=".24:11 .66:18 .9:11 1.1:0",
       **{b: [ring(0.32 + 0.02 * i, 0.52 + 0.02 * i, 4), ring(0.66 + 0.02 * i, 0.92 + 0.01 * i, 6)] for i, b in enumerate(PLUMES)})
    # Incita: un inchino, fondo e lento, con l'ala portata al petto, da cavaliere. A te. Poi si raddrizza e la riapre.
    do("incita", roll=".14:-4 .4:34 .82:36 1.1:0", x=".14:2 .4:-10 .82:-10 1.1:0", y=".4:-14 .82:-15 1.1:0", lean=".14:-6 .42:30 .82:32 1.12:0", fold=".14:0 .42:14 .82:14 1.1:0", look=".14:-6 .42:44 .82:48 1.12:0", hf_x=".14:0 .3:20 .86:20 1.02:0", hf_y=".14:0 .22:8 .3:0 .86:0 .94:8 1.02:0", arm=".12:16 .2:22 .44:-96 .82:-98 1.04:14 1.2:0", fan=".12:10 .2:14 .44:-26 .82:-26 1.04:20 1.24:0", lid=".28:0 .4:1 .84:1 .94:0", crest=".4:-10 .8:-8 1.1:0", plume1=".4:12 .8:9 1.1:0", tail1=".4:-14 .8:-10 1.1:0")
    # Colpito: le piume saltano tutte, il collo gli va indietro, scivola senza staccare i piedi, un ginocchio giu'. Le rimette a posto.
    do("colpito", 1.1, x=".05:-13 .14:-28 .4:-28 .6:-20 .85:0", roll=".05:-12 .12:-14 .24:16 .4:20 .6:12 .84:0", y=".05:-6 .12:-9 .24:-18 .42:-19 .6:-10 .84:0", lean=".05:-34 .12:-38 .24:34 .42:36 .6:16 .84:0", look=".05:-34 .12:-38 .24:42 .42:44 .56:10 .8:0", hn_x=".05:-10 .14:-24 .62:-24 .76:0", hf_x=".05:-12 .14:-24 .74:-24 .88:0", hn_y=".6:0 .68:9 .76:0", hf_y=".72:0 .8:9 .88:0", arm=".05:28 .12:32 .24:6 .34:18 .48:8 .7:4 .9:0", fan=".05:24 .12:30 .22:-6 .32:22 .46:10 .7:8 .95:0", jaw=".04:16 .14:4 .22:0", lid=".04:1 .4:1 .47:0", crest=".05:-22 .18:14 .32:0", plume1=".05:26 .18:-14 .32:0", plume2=".05:22 .18:-12 .32:0", tail1=".03:20 .06:34 .13:30 .24:-14 .4:-8 .6:0", p2=".1~.4:0:9:.07", p4=".1~.4:0:8:.06", p5=".1~.4:0:7:.08", q5=".1~.4:0:9:.07")
    # Schiva: mezzo passo indietro, e l'ala gli passa davanti come uno scudo; dietro, il collo e' tutto raccolto. Poi la spalanca e la riporta a posto.
    do("schiva", arm=".04:8 .13:-100 .3:-104 .42:18 .55:0", fan=".04:4 .13:14 .3:12 .42:16 .55:0", x=".05:3 .13:-12 .3:-14 .43:-2 .55:0", y=".1:-10 .14:-15 .3:-16 .43:2 .55:0", roll=".05:3 .13:-8 .3:-9 .43:4 .55:0", hn_x=".04:0 .13:-24 .33:-24 .46:0", hn_y=".04:0 .08:10 .13:0 .33:0 .4:9 .46:0", fold=".04:0 .14:56 .3:58 .43:0", lean=".14:16 .3:17 .43:0", look=".14:3 .3:3 .43:0", lid=".08:0 .13:.4 .3:.4 .36:0", crest=".12:10 .3:6 .5:0", plume1=".12:-16 .3:-10 .43:8 .55:0", plume2=".12:-14 .3:-8 .43:7 .55:0", tail1=".12:20 .3:14 .46:-6 .55:0")
    # Balza: si alza su una zampa sola come una gru, un colpo d'ala, e giu' sull'altra.
    do("balza", y="0:-8 .1:8 .2:26 .28:22 .42:-9 .54:0", back=".04:0 .08:1 .38:1 .42:0", roll="0:8 .12:-8 .3:-6 .42:8 .58:0", hf_g=".05:0 .14:56 .3:60 .41:0", hn_g=".05:0 .16:14 .3:-10 .41:0", hf_y=".05:0 .15:22 .3:18 .41:0", hf_x=".05:0 .15:14 .3:10 .41:0", lean="0:10 .14:-10 .3:-8 .44:10 .6:0", fold="0:20 .14:-4 .3:0 .43:24 .6:0", look="0:4 .14:-8 .3:-2 .44:8 .6:0", arm="0:0 .08:48 .2:62 .3:14 .38:22 .46:0", fan="0:-10 .08:10 .2:22 .3:2 .42:10 .52:-4 .6:0", veil="0:0 .04:0 .16:122 .24:120 .36:0", tail1="0:10 .16:14 .32:-12 .46:8 .62:0", crest="0:-4 .16:10 .32:-6 .5:0", plume1="0:4 .16:-14 .32:8 .5:0", lid=".42:0 .46:1 .52:1 .58:0")
    # Cade: resta in piedi, gia' vinto; chiude gli occhi; le piume cedono una dopo l'altra. Poi le ginocchia, il busto, e per ultimo il collo, lungo a terra.
    do("cade", lid=".04:0 .14:1 1.0:1", arm=".08:3 .34:0 .5:16 .62:30 .72:-30 .82:-20 1.0:-24", fan=".06:-4 .16:10 .34:26 .5:20 .62:22 .74:-4 .84:10 1.0:7", y=".1:2 .28:-6 .38:-16 .5:-22 .62:-28 .68:-24 .76:-27 1.0:-27", roll=".1:-3 .28:2 .38:-8 .5:22 .62:70 .7:64 .78:67 1.0:67", x=".28:-3 .5:-14 .64:-26 1.0:-26", lean=".1:-6 .28:4 .4:-12 .52:2 .64:6 .74:22 1.0:22", fold=".14:0 .3:14 .42:20 .56:0", look=".14:4 .28:14 .42:-6 .54:6 .66:-8 .74:6 .82:0 1.0:0", jaw=".56:0 .66:9 .78:2 1.0:2", n3=".56:0 .7:-14 1.0:-14", n4=".56:0 .7:-44 1.0:-44",
       hn_x=".36:0 .5:-20 .62:-34 1.0:-34", hf_x=".36:0 .5:-14 .62:-26 1.0:-26", hn_y=".34:0 .46:10 .6:4 1.0:4", hf_y=".34:0 .46:10 .6:4 1.0:4", hn_g=".36:0 .6:84 1.0:84", hf_g=".36:0 .6:84 1.0:84", crest=".3:-6 .62:14 .72:-10 .84:14 1.0:14", plume1=".3:6 .62:-14 .74:8 1.0:-6", plume2=".3:5 .62:-12 .74:7 1.0:-6", tail1=".3:-8 .62:8 .74:-30 .84:-24 1.0:-25")
    nail("cade", "0:0 .56:0 .7:1 1.0:1", x=84.0, y=-184.0)
    # Si rialza: prima l'ala, che si pianta e lo tira su; il busto dritto; la testa per ultima. E si richiude il mantello.
    made["si_rialza"] = blades(rig_martin.rise(r, made["cade"], 1.6, (0.3, 0.86), y=".3:0 .5:-3 .84:6 1.0:-5 1.16:0", x=".4:0 .8:5 1.1:0", lid=".5:0 .84:0 1.1:0", hn_y=".5:0 .62:10 .74:0", hf_y=".62:0 .74:10 .86:0", tail1=".5:6 .9:-6 1.2:0"), dict(arm=".1:0 .28:-24 .5:-20 .74:0 .96:18 1.2:-2 1.34:0", fan=".1:0 .24:20 .5:22 .8:24 1.0:26 1.24:-6 1.4:0"))
    nail("si_rialza", "0:1 .3:1 .56:0", x=84.0, y=-184.0)
    # Stanco: appoggiato al becco come a un bastone; il mantello pende, il respiro grosso. Ogni tanto il ginocchio cede.
    do("stanco", 3.0, loop=True, roll=[wave(1.8, 0.0, 2), 26.0], x="0:-12 1.9:-12 2.05:-6 2.3:-12", y=[wave(2.2, 0.0, 2), "0:-10 1.9:-10 2.05:-19 2.35:-10"], lean=70.0, curl=8.0, look="0:46 1.9:46 2.05:51 2.35:46", arm=[wave(3.0, 0.05, 2), "0:-8 2.0:-8 2.1:6 2.4:-8"], fan=[wave(4.0, 0.1, 2), 6.0], puff=wave(0.035, 0.0, 2), lid="0:.5 1.2:.5 1.3:1 1.95:1 2.02:0 2.5:0 2.7:.5", crest=9.0, plume1=-12.0, plume2=-9.0, tail1=[wave(4.0, 0.2, 2), 8.0])
    nail("stanco", 1.0, what="tip", x=54.0, y=SOIL)
    # Impaurito: si chiude dietro all'ala fino agli occhi, e le piume battono fra loro. Ogni tanto l'abbassa di un dito e guarda.
    shake = lambda much, times: lambda p: much * np.sin(TAU * times * p)
    do("teme", 1.8, loop=True, arm=[shake(1.2, 25), "0:-112 .9:-112 1.0:-94 1.4:-94 1.5:-112"], fan=[shake(2.5, 27), "0:12 .9:12 1.0:4 1.4:4 1.5:12"], roll=6.0, x=[shake(1.0, 26), -8.0], y=[shake(0.6, 25), "0:-20 .9:-20 1.0:-15 1.4:-15 1.5:-20"], kneel=10.0, fold="0:62 .9:62 1.0:48 1.4:48 1.5:62", lean="0:18 .9:18 1.0:14 1.4:14 1.5:18", look=[shake(1.2, 24), "0:14 .9:14 1.0:-6 1.12:-6 1.2:8 1.4:8 1.5:14"], crest=[shake(2.0, 25), 10.0], plume1=[shake(2.0, 24), -14.0], plume2=[shake(2.0, 26), -12.0], tail1=[shake(3.0, 24), -14.0], lid="0:1 .88:1 .96:0 1.4:0 1.48:1")
    # Pronto: basso, il collo raccolto a esse, e una piuma sola alzata. Solo quella si muove.
    do("pronto", 1.6, loop=True, x=-8.0, y=[wave(0.9, 0.0, 1), -12.0], roll=10.0, fold=[wave(1.5, 0.1, 1), 48.0], lean=12.0, look=2.0, hf_x=20.0, hn_x=-10.0, p1="0:30 .5:30 .56:42 .7:31 1.1:31 1.16:42 1.3:30", p2="0:10 .5:10 .6:15 1.1:10 1.2:15 1.4:10", tuft="0:8 .5:8 .56:14 .7:8 1.1:8 1.16:14 1.3:8", arm=[wave(1.2, 0.2, 1), 6.0], lid="0:.4 .8:.4", crest=-5.0, plume1=7.0, plume2=5.0, tail1=[wave(4.0, 0.2, 1), 6.0])
    # Contento: il saluto con la spada. Mantello stretto, collo dritto e becco al cielo, un istante; un fendente netto in avanti e il
    # mantello si apre a ventaglio; poi le piume rientrano in ordine, una dopo l'altra, e un cenno a occhi chiusi.
    home = {p: f".4:0 {0.46 + 0.04 * i:.3f}:{8 + 2 * i} {0.51 + 0.04 * i:.3f}:-6 {0.56 + 0.04 * i:.3f}:0" for i, p in enumerate(PLUMES)}
    do("esulta", 0.86, look=".05:12 .13:-74 .25:-76 .31:24 .42:20 .56:0 .64:14 .72:12 .82:0", lean=".05:12 .13:-6 .25:-7 .31:44 .42:39 .56:4 .82:0", fold=".05:20 .13:-4 .25:-4 .31:-6 .44:0 .56:14 .82:0", roll=".05:6 .13:-6 .25:-7 .31:24 .42:20 .58:0", x=".05:3 .13:-6 .25:-7 .31:16 .42:14 .58:0", y=".05:-8 .13:6 .25:7 .31:-11 .42:-10 .58:0", tall=".05:0 .13:.1 .25:.1 .31:.1 .42:.05 .56:0", hf_x=".25:0 .31:26 .46:26 .56:0", hf_y=".25:0 .28:9 .31:0 .46:0 .51:9 .56:0",
       arm=".05:-2 .13:-6 .25:-6 .32:50 .42:46 .6:0", fan=".05:-10 .13:-26 .25:-26 .32:30 .42:28 .6:-4 .7:0", crest=".13:-10 .25:-9 .32:14 .5:-4 .7:0", plume1=".13:14 .25:12 .32:-18 .5:6 .7:0", plume2=".13:12 .25:10 .32:-15 .5:5 .7:0", tail1=".05:10 .13:-14 .25:-14 .32:24 .45:14 .62:0", lid=".08:0 .13:1 .24:1 .28:0 .58:0 .63:1 .74:1 .8:0", **home)
    # Vinto: un taglio dal basso verso il cielo; le ali si aprono intere, e lui resta li' col becco in alto; poi le piume rientrano, clic, clic, clic, e l'occhio si chiude.
    do("trionfa", look=".1:40 .14:40 .2:-54 .62:-50 .76:4 .9:12 1.0:0", lean=".1:36 .14:36 .2:10 .62:10 .78:4 1.0:0", fold=".1:10 .14:10 .2:0 .8:0", roll=".1:20 .14:21 .2:-7 .62:-6 .8:0", y=".1:-10 .14:-10 .2:6 .62:4 .78:0", x=".1:6 .2:-6 .62:-5 .8:0", tall=".14:0 .2:.1 .3:.06 .62:.05 .8:0", arm=".12:-4 .15:-4 .26:86 .56:80 .62:82 .84:-3 .92:0", fan=".12:-18 .15:-18 .26:6 .56:3 .62:5 .86:-6 .95:0", veil=".12:0 .25:150 .56:144 .64:146 .8:0", hf_x=".04:0 .12:20 .66:20 .78:0", hf_y=".04:0 .08:7 .12:0 .66:0 .72:9 .78:0", crest=".12:8 .22:-16 .4:-6 .8:0", plume1=".12:-10 .22:22 .4:10 .8:0", plume2=".12:-8 .22:18 .4:8 .8:0", tail1=".12:14 .24:-18 .6:-10 .85:0", lid=".74:0 .82:1 1.0:1 1.08:0", jaw=".18:0 .22:13 .5:9 .6:0")
    # Sussulta: scatta l'occhio, e una piuma sola esce dal fodero. Rientra piano.
    do("sussulta", p1=".05:36 .24:32 .42:0", p2=".07:12 .24:10 .42:0", tuft=".05:14 .24:12 .42:0", look=".05:-9 .2:-7 .4:0", fold=".05:22 .2:19 .4:0", y=".06:-4 .2:-3 .4:0", crest=".05:-18 .2:-10 .4:0", plume1=".05:24 .2:14 .4:0", plume2=".05:20 .2:12 .4:0", arm=".06:7 .22:5 .42:0", tail1=".05:-12 .2:0", lid=".3:0 .36:1 .44:1 .52:0")
    for clip in made.values():
        trail(r, clip)
    return made, holds
