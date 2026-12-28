"""Martin pescatore, stadio 3: il maestro di spada. Non si muove quasi mai, e mai due cose insieme: prima una lama del mantello, poi
un'altra, poi l'occhio. Quando si muove tutto, e' un colpo solo; e dopo rimette ogni lama al suo posto, una alla volta, con un clic.
Fermo: le lame si alzano e si richiudono in fila, dall'alto al basso. Colpisce: immobile, un affondo lungo col collo dritto, resta li';
scuote il becco e rinfodera. Piomba: in aria apre tutto il mantello, un attimo fermo, e cala il becco dall'alto come una spada. Soffia:
apre il ventaglio lama per lama e lo chiude di colpo in avanti. Posa: su un piede solo, disegna un cerchio a terra con la lama di dietro.
Chiama: non grida, fa tintinnare tutto il mantello. Incita: un inchino profondo. Schiva: si piega appena all'indietro, il resto lo fa il mantello.
Stanco: appoggiato al becco come a un bastone. Trionfa: un taglio verso il cielo, il mantello tutto aperto, e le lame che rientrano."""

import numpy as np

import rig_martin
from rig_four import TAU, curve
from rig_moves import wave

SOIL = -166.0      # quanto scende la punta del becco per toccare terra
# Quanto ogni lama prende dell'apertura del mantello (fan = vicino, veil = lontano), e in che ordine parte.
FAN = {"cape": (0.34, 0), "skirt": (0.12, 2), "b1": (-0.22, 0), "b2": (-0.3, 1), "b3": (0.6, 0), "b4": (0.42, 1), "b5": (0.12, 2), "b6": (0.3, 2), "b7": (-0.08, 3), "b8": (0.02, 4), "b9": (0.3, 4)}
VEIL = {"veil": (0.05, 0), "k0": (0.3, 0), "k1": (0.62, 0), "k2": (0.66, 1), "k3": (0.5, 2), "k4": (0.34, 3), "k5": (0.1, 4)}
# La piu' alta (k1) nasce dentro il petto, non sul collo: il collo si piega indietro e la lascerebbe li' da sola.
# Ogni lama lontana gira soprattutto sulla sua radice: se girasse tutto il mantello, quelle basse si staccherebbero dal petto.
LATE = 0.022


def blades(clip, how):
    """fan e veil = quanto si aprono i due mantelli (gradi della lama piu' in alto), lame una dopo l'altra."""
    t, s, loop = clip["tracks"], clip["seconds"], clip["loop"]
    n = len(t["body.giro"])
    for key, sign, table in (("fan", 1.0, FAN), ("veil", -1.0, VEIL)):
        value = np.resize(curve(s, how.get(key, 0.0), loop), n)
        for bone, (share, late) in table.items():
            turn = rig_martin.later(value, LATE * late, s, loop)
            if not loop:
                turn = np.append(turn[:-1], value[-1])
            t[f"{bone}.giro"] = np.asarray(t.get(f"{bone}.giro", 0.0), float) + sign * share * turn
    return clip


def split(how):
    return {k: how.pop(k) for k in ("fan", "veil") if k in how}


def one(at, much, up=0.1, stay=0.16, down=0.05, over=0.2):
    """Una lama sola: si alza, aspetta, si richiude con un clic (rimbalza appena)."""
    return f"{at:.3f}:0 {at + up:.3f}:{much} {at + up + stay:.3f}:{much} {at + up + stay + down:.3f}:{-much * over:.2f} {at + up + stay + down + 0.06:.3f}:0"


def row(start, step, much, names=("b3", "b4", "b5", "b6", "b7", "b9", "b8"), **how):
    """Le lame in fila, una alla volta."""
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

    # Fermo: solo il respiro. Una lama alla volta si alza e si richiude, giu' per il mantello; poi quelle lontane. Un battito d'occhi, lento.
    near = row(0.5, 0.42, 26.0)
    do("fermo", 5.6, loop=True, puff=wave(0.022, 0.0, 2), y=wave(1.2, 0.05, 2), lean="0:0 3.6:0 4.0:9 4.7:9 5.2:0", look="0:0 3.5:0 3.62:15 4.7:15 4.95:0", k1=one(3.7, -30.0), k2=one(4.0, -26.0), k3=one(4.3, -22.0), lid="0:0 2.3:0 2.5:1 2.95:1 3.15:0 5.0:0", crest="0:0 3.5:0 3.62:-10 4.0:0", **near)
    # Va: passi lunghi e alti, il piede si posa di punta, il busto non oscilla; le lame gli vanno dietro.
    made["cammina"] = gait(1.12, (0.0, 0.5), 0.6, 44.0, 24.0, curl=30.0, x=0.0, y=lambda p: 1.5 * nod(p + 0.05) + 2.0, kneel=2.0, fan=lambda p: 12.0 + 9.0 * nod(p), veil=lambda p: 10.0 - 7.0 * nod(p + 0.1), lean=6.0, look=-3.0, tail1=lambda p: 6.0 * nod(p + 0.1))
    # Corre: tutto inclinato in avanti, la testa bassa davanti, il mantello teso dietro.
    made["corre"] = gait(0.46, (0.0, 0.5), 0.36, 54.0, 20.0, curl=40.0, roll=26.0, x=4.0, y=lambda p: 4.0 * np.sin(TAU * (2 * p + 0.6)), kneel=lambda p: 14.0 + 4.0 * nod(p + 0.1), lean=34.0, look=6.0, tall=0.08, fan=lambda p: 14.0 + 7.0 * nod(p + 0.2), veil=lambda p: -16.0 + 6.0 * nod(p), tail1=lambda p: 10.0 + 6.0 * nod(p + 0.2), crest=-12.0)
    # Al galoppo: a balzi lunghi e radenti, il mantello aperto che lo tiene su.
    made["galoppa"] = gait(0.52, (0.0, 0.42), 0.14, 60.0, 24.0, curl=50.0, roll=lambda p: 34.0 + 5.0 * np.sin(TAU * p), x=6.0, y=lambda p: 10.0 * np.sin(TAU * (p + 0.4)) + 8.0, kneel=lambda p: 18.0 + 6.0 * nod(p + 0.2), lean=30.0, look=4.0, tall=0.1, fan=lambda p: 62.0 - 26.0 * np.sin(TAU * (p + 0.2)), veil=lambda p: 26.0 - 20.0 * np.sin(TAU * (p + 0.2)), tail1=lambda p: 12.0 + 8.0 * np.sin(TAU * (p + 0.1)), crest=-14.0)
    # Colpisce: le lame si stringono, si abbassa di un dito, e niente si muove. Poi l'affondo: collo e becco una riga sola. Resta. Scuote la
    # punta di lato, e torna dritto mentre le lame si richiudono.
    do("morde", x=".14:-7 .4:-9 .465:30 .7:30 .86:12 1.0:0", y=".14:-7 .4:-8 .465:-15 .7:-15 .9:0", roll=".14:-6 .4:-8 .465:34 .7:33 .88:8 1.02:0", fold=".14:22 .4:26 .455:-8 .7:-6 .84:0", lean=".4:-6 .465:44 .7:42 .88:6 1.04:0", tall=".4:0 .465:.24 .7:.2 .84:0", look=".14:2 .4:2 .465:4 .7:4 .76:26 .8:-8 .88:0", hf_x=".4:0 .465:34 .8:34 .94:0", hf_y=".4:0 .43:10 .465:0 .8:0 .87:10 .94:0",
       fan=".12:-8 .4:-10 .5:40 .62:30 .72:34 .95:0", veil=".12:-6 .4:-8 .5:34 .7:26 .95:0", crest=".4:8 .47:-20 .7:-8 .9:0", tail1=".4:-8 .47:16 .7:8 .95:0", lid=".1:0 .2:.5 .43:.5 .46:0 .88:0 .95:1 1.05:1 1.12:0")
    # Piomba: su stretto nel mantello; in cima lo apre tutto e si ferma, appeso; poi giu', e il becco scende dall'alto come una spada.
    do("piomba", y=".14:-16 .28:-18 .44:70 .56:84 .64:78 .7:0 .8:-20 1.0:-20 1.2:0", x=".14:-4 .28:-6 .5:-4 .64:4 .7:20 1.0:20 1.25:0", back=".29:0 .33:1 .66:1 .7:0", roll=".14:14 .28:16 .4:-6 .56:-20 .64:-20 .7:38 .8:42 1.0:38 1.22:0", lean=".14:12 .28:14 .44:-6 .56:-30 .64:-34 .7:46 .8:50 1.0:44 1.2:0", look=".14:14 .28:10 .44:-12 .56:-52 .64:-58 .7:34 .8:40 1.0:30 1.18:0", tall=".6:0 .7:.16 .82:.04 1.0:0",
       fan=".14:-10 .4:-14 .5:78 .64:92 .7:58 .78:20 .84:40 1.0:22 1.3:0", veil=".14:-6 .4:-10 .5:70 .64:80 .7:10 .8:34 1.0:16 1.3:0", hn_g=".33:0 .46:-30 .62:-26 .69:0", hf_g=".33:0 .46:34 .62:28 .69:0", crest=".4:-12 .58:18 .7:-26 .86:8 1.1:0", tail1=".4:18 .58:-14 .72:20 .9:-6 1.1:0", lid=".5:0 .54:.4 .66:.4 .7:0 1.02:0 1.1:1 1.2:1 1.28:0")
    # Soffia: il ventaglio si apre lama per lama, dietro; e si chiude tutto in una volta, in avanti: parte il vento.
    do("soffia", fan=".08:0 .27:88 .3:88 .35:-34 .5:-26 .8:0", veil=".08:0 .27:20 .3:20 .36:86 .5:70 .84:0", x=".27:-10 .3:-10 .35:15 .5:13 .8:0", roll=".27:-7 .3:-7 .35:20 .5:17 .8:0", lean=".27:-10 .35:14 .5:12 .8:0", look=".27:-6 .35:4 .5:4 .8:0", y=".27:3 .35:-9 .5:-8 .8:0", kneel=".3:0 .36:8 .5:7 .8:0", tail1=".27:-12 .36:20 .55:4 .8:0", crest=".3:8 .37:-22 .55:0", lid=".2:0 .28:1 .34:1 .38:0", puff=".27:.05 .36:-.02 .6:0")
    # Posa: su un piede solo, si gira, e la lama di dietro disegna un cerchio per terra. Il piede si riposa nel mezzo.
    do("posa", roll=".22:-16 .34:-20 .52:-8 .64:-4 .8:0", y=".22:-8 .34:-14 .52:-10 .66:-3 .84:0", x=".22:6 .34:12 .52:-6 .66:-4 .85:0", hf_x=".08:0 .22:12 .4:22 .52:10 .6:6 .7:6 .84:0", hf_y=".08:0 .2:30 .46:34 .56:10 .62:0 .7:0 .77:6 .84:0", hf_g=".08:0 .22:36 .46:30 .6:0", lean=".22:30 .5:36 .7:24 .9:0", look=".22:34 .36:40 .52:28 .7:24 .9:0", b8=".12:0 .24:34 .34:8 .46:-26 .54:-34 .64:20 .74:0", b9=".12:0 .24:26 .34:34 .46:6 .54:-10 .66:16 .78:0", b6=".12:0 .26:22 .5:10 .7:0", skirt=".14:0 .24:14 .36:10 .52:-16 .68:0", fan=".1:0 .24:10 .7:0", veil=".12:0 .28:40 .54:52 .7:0", tail1=".22:12 .4:-14 .56:12 .75:0",
       lid=".2:0 .28:.45 .58:.45 .66:0")
    # Chiama: alza il becco piano, a occhi chiusi, e tutto il mantello vibra; due clic di becco. Chi deve sentire, sente.
    ring = lambda a, b, much, step=0.05: f"{a}~{b}:0:{much}:{step}"
    do("chiama", lean=".24:-22 .9:-24 1.1:0", look=".26:-34 .5:-30 .62:-44 .9:-40 1.12:0", tall=".26:.06 .9:.08 1.1:0", y=".12:-3 .3:3 .9:4 1.1:0", fan=".1:0 .28:30 .5:34 .6:22 .7:46 .9:40 1.04:-6 1.12:0", veil=".1:0 .28:34 .5:38 .6:26 .7:52 .9:46 1.06:-4 1.14:0", lid=".12:0 .24:1 .94:1 1.04:0", jaw=".3:0 .33:15 .37:0 .66:0 .69:19 .74:0", puff=".28:.04 .55:.01 .68:.05 .95:0", crest=".24:12 .66:20 .9:14 1.1:0",
       **{b: [ring(0.3 + 0.02 * i, 0.52 + 0.02 * i, 9), ring(0.64 + 0.02 * i, 0.92 + 0.01 * i, 12)] for i, b in enumerate(("b3", "b4", "b5", "b6", "b7", "b8", "b9"))}, **{f"k{i}": [ring(0.32, 0.54, 8), ring(0.66, 0.94, 11)] for i in range(1, 5)})
    # Incita: un inchino, fondo e lento, il mantello che si apre sopra la schiena. A te. Poi si raddrizza.
    do("incita", roll=".14:-4 .4:48 .82:50 1.1:0", x=".14:2 .4:-10 .82:-10 1.1:0", y=".4:-18 .82:-19 1.1:0", lean=".14:-6 .42:26 .82:27 1.12:0", look=".14:-6 .42:42 .82:44 1.12:0", hf_x=".14:0 .3:14 .86:14 1.02:0", hf_y=".14:0 .22:8 .3:0 .86:0 .94:8 1.02:0", fan=".2:0 .46:60 .6:52 .7:62 .86:52 1.06:-8 1.16:0", veil=".2:0 .46:-14 .82:-14 1.1:0", lid=".28:0 .4:1 .84:1 .94:0", crest=".4:14 .8:10 1.1:0", tail1=".4:-14 .8:-10 1.1:0")
    # Colpito: le lame saltano tutte da una parte e dall'altra, scivola indietro senza staccare i piedi, un ginocchio giu'. Le rimette a posto.
    do("colpito", 1.1, x=".05:-13 .14:-30 .4:-30 .6:-22 .85:0", roll=".05:-12 .12:-14 .24:18 .4:22 .6:14 .84:0", y=".05:-10 .12:-14 .24:-22 .42:-23 .6:-12 .84:0", lean=".05:-46 .12:-50 .24:34 .42:36 .6:16 .84:0", look=".05:-40 .12:-46 .24:44 .42:46 .56:12 .8:0", hn_x=".05:-10 .14:-26 .62:-26 .76:0", hf_x=".05:-12 .14:-26 .74:-26 .88:0", hn_y=".6:0 .68:9 .76:0", hf_y=".72:0 .8:9 .88:0", fan=".05:80 .12:92 .22:20 .3:46 .44:34 .6:30 .9:0", veil=".05:40 .12:46 .22:16 .32:40 .46:28 .9:0", jaw=".04:16 .14:4 .22:0", lid=".04:1 .4:1 .47:0", crest=".05:30 .18:-24 .32:0", tail1=".03:20 .06:44 .13:40 .24:-14 .4:-8 .6:0", b4=".1~.4:0:14:.07", b6=".1~.4:0:12:.07", k2=".1~.4:0:12:.07")
    # Schiva: mezzo passo. Il busto si piega all'indietro, il becco resta puntato, e il mantello lontano gli passa davanti.
    do("schiva", roll=".05:4 .14:-20 .26:-22 .42:4 .54:0", x=".05:3 .14:-13 .27:-15 .42:-4 .54:0", y=".1:-14 .14:-18 .27:-20 .42:0", hn_x=".04:0 .13:-30 .34:-30 .46:0", hn_y=".04:0 .08:12 .13:0 .34:0 .4:9 .46:0", lean=".14:34 .27:36 .42:-4 .54:0", fold=".14:14 .27:14 .4:0", look=".14:6 .27:6 .42:0", veil=".05:-6 .15:74 .26:60 .36:6 .5:0", fan=".05:-4 .15:-20 .27:-14 .36:26 .5:0", skirt=".04:0 .14:20 .27:20 .42:0", b9=".04:0 .14:10 .27:10 .42:0", b7=".04:0 .14:12 .27:12 .42:0", crest=".12:-16 .3:12 .5:0", tail1=".04:0 .12:46 .3:40 .46:-6 .55:0")
    # Balza: si alza su una zampa sola come una gru, un saltello, e giu' sull'altra.
    do("balza", y="0:-10 .1:8 .2:26 .28:22 .42:-9 .54:0", back=".04:0 .08:1 .38:1 .42:0", roll="0:10 .12:-10 .3:-8 .42:8 .58:0", hf_g=".05:0 .14:62 .3:66 .41:0", hn_g=".05:0 .16:14 .3:-10 .41:0", hf_y=".05:0 .15:26 .3:22 .41:0", hf_x=".05:0 .15:16 .3:12 .41:0", lean="0:12 .14:-14 .3:-10 .44:10 .6:0", look="0:6 .14:-10 .3:-4 .44:10 .6:0", fan="0:-8 .1:30 .22:64 .34:56 .42:14 .5:-6 .6:0", veil="0:-6 .1:24 .22:58 .34:50 .42:10 .5:-6 .6:0", tail1="0:10 .16:14 .32:-12 .46:8 .62:0", crest="0:8 .16:-14 .32:10 .5:0", lid=".42:0 .46:1 .52:1 .58:0")
    # Cade: resta in piedi, gia' vinto; chiude gli occhi; le lame gli cadono aperte una dopo l'altra. Poi cedono le ginocchia, il busto, e per ultimo il collo, lungo a terra.
    do("cade", lid=".04:0 .14:1 1.0:1", fan=".06:-6 .16:10 .34:44 .5:60 .62:20 .72:-44 .82:-30 1.0:-34", veil=".06:0 .2:14 .36:36 .56:10 .68:-30 1.0:-34", y=".1:2 .28:-6 .38:-24 .5:-34 .62:-46 .68:-42 .76:-45 1.0:-45", roll=".1:-3 .28:2 .38:-8 .5:24 .62:78 .7:73 .78:76 1.0:76", x=".28:-3 .5:-16 .64:-34 1.0:-34", lean=".1:-6 .28:4 .4:-16 .52:-4 .64:-8 .74:16 .84:14 1.0:14", curl=".4:0 .56:6 .68:-4 1.0:0", look=".14:4 .28:10 .42:-6 .54:4 .66:-12 .74:6 .82:-1 1.0:-1", jaw=".56:0 .66:9 .78:2 1.0:2", n3=".56:0 .7:-14 1.0:-14", n4=".56:0 .7:-46 1.0:-46",
       hn_x=".36:0 .5:-24 .62:-40 1.0:-40", hf_x=".36:0 .5:-16 .62:-32 1.0:-32", hn_y=".34:0 .46:10 .6:5 1.0:5", hf_y=".34:0 .46:10 .6:5 1.0:5", hn_g=".36:0 .6:84 1.0:84", hf_g=".36:0 .6:84 1.0:84", crest=".3:10 .62:-20 .72:14 .84:-8 1.0:-8", tail1=".3:-8 .62:8 .74:-46 .84:-36 1.0:-38")
    nail("cade", "0:0 .56:0 .7:1 1.0:1", x=58.0, y=-157.0)
    # Si rialza: prima le lame, che si piantano e lo tirano su; il busto dritto; la testa per ultima. E si richiude il mantello.
    made["si_rialza"] = blades(rig_martin.rise(r, made["cade"], 1.6, (0.3, 0.86), y=".3:0 .5:-3 .84:6 1.0:-5 1.16:0", x=".4:0 .8:5 1.1:0", lid=".5:0 .84:0 1.1:0", hn_y=".5:0 .62:10 .74:0", hf_y=".62:0 .74:10 .86:0", tail1=".5:6 .9:-6 1.2:0"), dict(fan=".1:0 .24:34 .5:40 .8:46 .96:26 1.1:34 1.3:-6 1.42:0", veil=".1:0 .24:24 .5:34 .9:30 1.14:36 1.3:-6 1.42:0"))
    nail("si_rialza", "0:1 .3:1 .56:0", x=58.0, y=-157.0)
    # Stanco: appoggiato al becco come a un bastone; il mantello pende aperto, il respiro grosso. Ogni tanto il ginocchio cede.
    do("stanco", 3.0, loop=True, roll=[wave(2.0, 0.0, 2), 44.0], x="0:-10 1.9:-10 2.05:-4 2.3:-10", y=[wave(2.5, 0.0, 2), "0:-14 1.9:-14 2.05:-25 2.35:-14"], lean=62.0, curl=20.0, look="0:66 1.9:66 2.05:74 2.35:66", fan=[wave(6.0, 0.05, 2), "0:-14 2.0:-14 2.1:14 2.4:-14"], veil=[wave(5.0, 0.1, 2), 26.0], puff=wave(0.04, 0.0, 2), lid="0:.5 1.2:.5 1.3:1 1.95:1 2.02:0 2.5:0 2.7:.5", crest=-14.0, tail1=[wave(4.0, 0.2, 2), 8.0])
    nail("stanco", 1.0, what="tip", x=-26.0, y=SOIL)
    # Impaurito: si chiude nel mantello fino agli occhi, e le lame battono fra loro.
    shake = lambda much, times: lambda p: much * np.sin(TAU * times * p)
    do("teme", 1.8, loop=True, roll=4.0, x=[shake(1.2, 26), -8.0], y=[shake(0.6, 25), "0:-38 .9:-38 1.0:-28 1.4:-28 1.5:-38"], kneel=14.0, fold="0:42 .9:42 1.0:28 1.4:30 1.5:42", lean="0:16 .9:16 1.0:8 1.4:8 1.5:16", look=[shake(1.2, 24), "0:16 .9:16 1.0:-8 1.12:-8 1.2:12 1.4:12 1.5:16"], fan=[shake(4.0, 27), -16.0], veil=[shake(4.0, 25), 30.0], k1=-10.0, k0=-20.0, b1=[shake(3.0, 28), 16.0], b2=[shake(4.0, 26), -16.0], crest=[shake(3.0, 25), -18.0], tail1=[shake(3.0, 24), -14.0], lid="0:1 .88:1 .96:0 1.4:0 1.48:1")
    # Pronto: basso, il collo raccolto, e una lama sola alzata dietro. Solo quella si muove.
    do("pronto", 1.6, loop=True, x=-8.0, y=[wave(1.0, 0.0, 1), -14.0], roll=12.0, fold=[wave(1.5, 0.1, 1), 34.0], lean=8.0, look=4.0, hf_x=20.0, hn_x=-10.0, b3="0:58 .5:58 .56:74 .7:60 1.1:60 1.16:74 1.3:58", b4="0:20 .5:20 .6:28 1.1:20 1.2:28 1.4:20", b1="0:-8 .8:-12", veil=[wave(3.0, 0.1, 1), 16.0], lid="0:.45 .8:.45", crest=6.0, tail1=[wave(4.0, 0.2, 1), 6.0])
    # Contento: il saluto con la spada. Mantello chiuso, collo dritto e becco al cielo, un istante; un fendente netto in avanti e il
    # mantello si apre a ventaglio; poi le lame rientrano in ordine, una dopo l'altra, e un cenno a occhi chiusi.
    home = {f"b{b}": f".38:0 .4:0 {0.44 + 0.035 * i:.3f}:{12 + 3 * i} {0.49 + 0.035 * i:.3f}:-8 {0.54 + 0.035 * i:.3f}:0" for i, b in enumerate((3, 4, 5, 6, 7, 9, 8))}
    do("esulta", 0.86, look=".05:12 .13:-78 .25:-80 .31:34 .42:30 .56:4 .64:16 .72:14 .82:0", lean=".05:12 .13:-14 .25:-15 .31:54 .42:48 .56:4 .82:0", roll=".05:6 .13:-9 .25:-10 .31:30 .42:26 .58:0", x=".05:3 .13:-7 .25:-8 .31:16 .42:14 .58:0", y=".05:-9 .13:7 .25:8 .31:-13 .42:-12 .58:0", tall=".05:0 .13:.2 .25:.2 .31:.16 .42:.1 .56:0", hf_x=".25:0 .31:26 .46:26 .56:0", hf_y=".25:0 .28:9 .31:0 .46:0 .51:9 .56:0",
       fan=".05:-6 .13:-14 .25:-14 .32:84 .42:78 .56:26 .66:-6 .74:0", veil=".05:-4 .13:-12 .25:-12 .32:54 .42:50 .58:14 .68:-4 .75:0", crest=".13:18 .25:16 .32:-22 .5:6 .7:0", tail1=".05:10 .13:-16 .25:-16 .32:26 .45:16 .62:0", lid=".08:0 .13:1 .24:1 .28:0 .58:0 .63:1 .74:1 .8:0", **home)
    # Vinto: un taglio dal basso verso il cielo; il mantello si apre intero, e lui resta li' col becco in alto; poi le lame rientrano, clic, clic, clic, e l'occhio si chiude.
    do("trionfa", look=".1:44 .14:44 .2:-62 .62:-58 .76:4 .9:12 1.0:0", lean=".1:40 .14:40 .2:-20 .62:-18 .78:4 1.0:0", roll=".1:24 .14:25 .2:-7 .62:-6 .8:0", y=".1:-12 .14:-12 .2:6 .62:4 .78:0", x=".1:6 .2:-6 .62:-5 .8:0", tall=".14:0 .2:.14 .3:.08 .62:.06 .8:0", fan=".12:-12 .15:-12 .26:104 .56:96 .62:100 .86:-6 .94:0", veil=".12:-10 .15:-10 .26:92 .56:84 .62:88 .9:-6 .98:0", hf_x=".04:0 .12:20 .66:20 .78:0", hf_y=".04:0 .08:7 .12:0 .66:0 .72:9 .78:0", crest=".12:14 .22:-24 .4:8 .8:0", tail1=".12:14 .24:-18 .6:-10 .85:0", lid=".74:0 .82:1 1.0:1 1.08:0", jaw=".18:0 .22:14 .5:10 .6:0")
    # Sussulta: scatta l'occhio, e una lama sola esce dal fodero. Rientra piano.
    do("sussulta", b3=".05:62 .24:56 .42:0", b1=".05:-16 .22:-12 .42:0", b4=".07:20 .24:16 .42:0", look=".05:-9 .2:-7 .4:0", fold=".05:14 .2:12 .4:0", y=".06:-4 .2:-3 .4:0", crest=".05:26 .2:14 .4:0", veil=".06:14 .22:10 .42:0", tail1=".05:-12 .2:0", lid=".3:0 .36:1 .44:1 .52:0")
    return made, holds
