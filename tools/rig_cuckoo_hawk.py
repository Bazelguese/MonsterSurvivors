"""Il cuculo, stadio 3: il predatore vero. Non finge piu' e non fa rumore. Sta fermo in aria con la testa inchiodata mentre il corpo gli
balla sotto, come i falchi; plana invece di battere; la coda a ventaglio fa da timone. Pochi gesti, grandi, e ognuno una volta sola."""

import numpy as np

from rig_float import afloat, off_ground, stride
from rig_four import TAU, book, curve, follow, layers, rise
from rig_moves import wave

NEAR = ("w1", "w2", "w3", "w4", "w5", "w6", "w7", "w8", "w9", "w10", "w11", "w12")
FAR = ("wf1", "wf2", "wf3", "wf4")
# Quanto gira ogni osso perche' l'ala, da alzata com'e' nel disegno, si chiuda verso la coda; chiusa si accorcia.
FOLD = {"wa": -40, "wb": -19, "w1": 14, "w2": 15, "w3": 24, "w4": 26, "w5": 32, "w6": 36, "w7": 33, "w8": 42, "w9": 29, "w10": 52, "w11": 50, "w12": 56}
SHORT = {"wa_largo": -0.3, "wb_lungo": -0.45, "wb_largo": -0.35, "w1_largo": -0.2, "w2_largo": -0.35, "w3_largo": -0.35, "w4_largo": -0.35, "w5_largo": -0.25, "w6_largo": -0.2, "w7_largo": -0.15}
FOLD_FAR = {"wfa": -115, "wf1": 15, "wf2": 38, "wf3": 58, "wf4": 70}
SHORT_FAR = {"wfa_lungo": -0.2, "wf1_lungo": -0.3, "wf2_lungo": -0.3, "wf3_largo": -0.3}
# Distesa a terra: tutta l'ala piatta all'indietro, penna per penna.
LIMP = {"wa": -52, "wb": -36, "w1": 44, "w2": 42, "w3": 50, "w4": 50, "w5": 55, "w6": 58, "w7": 54, "w8": 64, "w9": 38, "w10": 64, "w11": 62, "w12": 70}
# L'ala gira attorno alla spalla, le punte in ritardo.
SWING = {"wa": 1.0, "wb": 0.3, "w1": 0.12, "w2": 0.2, "w3": 0.2, "w4": 0.18, "w5": 0.16, "w6": 0.12}
SWING_FAR = {"wfa": 1.0, "wf1": 0.1, "wf2": 0.2, "wf3": 0.25, "wf4": 0.2}
# Un colpo d'ala visto di fianco (0 = alta, 1 = di taglio, 2 = tutta giu'): l'ala gira alla spalla e si assottiglia, mai sotto THIN, e in
# tutto il colpo le penne restano ferme rispetto all'ala. L'ala c'e' due volte, col sopra e col rovescio (le ossa col nome dopo UNDER): di
# taglio una sparisce e compare l'altra, e nessuna delle due si schiaccia mai a zero.
UNDER = "w"
THIN = 0.38
# La punta dell'ala alzata, in gradi sopra l'orizzonte; e quanto l'ala lontana si piega indietro, dietro il corpo, a ogni unita' di colpo.
RAISED, BACK, BACK_MOST = 38.0, -62.0, -128.0
FAN = {"w1": 1.0, "w2": 0.6, "w3": 0.2, "w4": -0.2, "w5": -0.4, "w6": -0.5, "w7": -0.6, "w8": -0.7, "w9": -0.7, "w10": -0.6, "w11": -0.4, "w12": -0.3}
FAN_FAR = {"wf1": 1.0, "wf2": 0.4, "wf3": -0.3, "wf4": -0.8}
RUDDER = {"tu": 1.0, "tm": 0.0, "tl": -1.0}
TUCK = {"near1": 1.0, "near2": 0.5, "far1": 1.0, "far2": 0.5}


def beat(t, down):
    """L'ala vicina giu' di quanto dice down. Si assottiglia tutta insieme, come un foglio che si inclina, e quello che manca all'angolo lo
    fa la spalla: cosi' la punta scende di un passo regolare anche mentre l'ala e' di taglio."""
    tall = np.clip(1.0 - down, -1.0, 1.0)
    up = np.radians(RAISED)
    none = np.zeros(len(down))
    bones = ("wa", "wb", *NEAR)
    first = {f"{b}.{c}": np.asarray(t.get(f"{b}.{c}", none), float) for b in bones for c in ("giro", "lungo", "largo")}
    for name, way in (("", 1.0), (UNDER, -1.0)):
        flat = way * np.maximum(way * tall, THIN)
        turn = RAISED * tall - np.degrees(np.arctan2(flat * np.sin(up), np.cos(up)))
        for bone in bones:
            long = first[f"{bone}.lungo"]
            high = way * np.maximum((1.0 + long) * np.abs(flat), THIN)
            t[f"{name}{bone}.lungo"] = high - 1.0
            t[f"{name}{bone}.largo"] = first[f"{bone}.largo"] - 0.4 * long + 0.4 * (high - 1.0)
            # Vista di taglio, una penna girata di tanto sembra girata di poco; e dal rovescio gira al contrario.
            t[f"{name}{bone}.giro"] = first[f"{bone}.giro"] + turn if bone == "wa" else first[f"{bone}.giro"] * flat
            t[f"{name}{bone}.via"] = (tall * way < 0 if way > 0 else tall >= 0).astype(float)


def clips(r, bones, picture):
    made, write = book(r)
    beats = {}

    def do(title, s=None, loop=False, down=0.0, down_far=None, swing=0.0, swing_far=None, fold=0.0, fold_far=None, limp=0.0, fan=0.0, rudder=0.0, tuck=0.0, more=(), lag=0.01, **how):
        """down = il colpo d'ala; swing = gradi attorno alla spalla; fold = ali chiuse; fan = penne aperte; rudder = coda a ventaglio;
        tuck = zampe raccolte verso la coda (meno = artigli avanti)."""
        same = lambda v, near: near if v is None else v
        beats[title] = (down, same(down_far, down))
        write(title, s, loop, **layers(how, *more, follow(SWING, swing, lag), follow(SWING_FAR, same(swing_far, swing), lag), follow(FOLD, fold, lag * 0.5), follow(SHORT, fold, lag * 0.5), follow(FOLD_FAR, same(fold_far, fold), lag * 0.5), follow(SHORT_FAR, same(fold_far, fold), lag * 0.5), follow(LIMP, limp, lag * 0.5), follow(FAN, fan, 0.004), follow(FAN_FAR, fan, 0.004), follow(RUDDER, rudder, 0.0), follow(TUCK, tuck, 0.015)))

    # Fermo: appeso al vento. Due colpetti d'ala, poi le ali tese tremano appena; la testa non si muove di un filo. Una volta sola gira lo sguardo, di scatto, e lo rimette.
    do("fermo", 4.8, loop=True, x="0:0 1.2:2 2.4:-2 3.6:1 4.8:0", y="0:0 .5:5 1.1:-2 1.6:4 2.6:-4 3.4:2 4.1:-3 4.8:0", roll="0:0 1.2:3 2.4:-3 3.6:3 4.8:0", down="0:0 .16:.75 .3:0 .46:.75 .62:0 1.1:.12 2.4:.3 3.3:.1 3.5:.8 3.66:0 4.0:.1 4.8:0", swing=[wave(1.5, 0.0, 6), "0:0 1.2:-6 2.6:-10 3.4:2 4.8:0"], fan=wave(2.0, 0.3, 3), lag=0.02, rudder="0:0 .5:-6 1.3:12 2.2:16 2.9:-4 3.6:10 4.8:0", tail="0:0 .8:-6 1.7:8 2.8:-7 3.8:6 4.8:0", tuck="0:0 1.4:14 3.0:6 4.8:0",
       head="0:0 2.2:0 2.26:-13 2.86:-13 2.92:0 4.8:0", crest="0:0 1.0:4 2.2:-3 2.3:12 2.8:9 2.95:-5 3.6:3 4.8:0", ruff="0:0 1.2:3 2.3:-6 2.9:-5 3.2:3 4.8:0", lid="0:.12 1.7:.12 1.76:1 1.82:1 1.9:.12 2.2:.12 2.3:0 2.85:0 2.95:.3 4.0:.2 4.8:.12")
    # Cammina: plana, e basta. Si piega da una parte e dall'altra come un aquilone, la coda corregge.
    do("cammina", 2.0, loop=True, x=wave(2.0, 0.2, 1), y=wave(5.0, 0.0, 1), roll=wave(6.0, 0.15, 1, 17.0), down=wave(0.14, 0.3, 1, 0.34), down_far=wave(0.18, 0.8, 1, 0.34), swing=wave(6.0, 0.25, 1, -20.0), swing_far=wave(6.0, 0.75, 1, -14.0), fan=wave(3.0, 0.1, 2, 4.0), rudder=wave(8.0, 0.0, 1, 10.0), tail=wave(9.0, 0.45, 1), tuck=46.0, neck=-6.0, head=wave(-5.0, 0.15, 1, -10.0), crest=wave(4.0, 0.4, 1, -10.0), ruff=wave(3.0, 0.5, 1, -6.0), lid=0.12)
    # Corre: due colpi fondi, poi una planata lunga e tesa.
    do("corre", 1.1, loop=True, x="0:0 .3:4 .7:1 1.1:0", y="0:-2 .13:-5 .27:6 .4:1 .55:11 .8:4 1.1:-2", roll="0:22 .14:17 .27:25 .4:20 .54:27 .8:24 1.1:22", down="0:.1 .06:0 .22:1.6 .34:.05 .5:1.65 .66:.5 1.1:.35", swing="0:-14 .06:8 .22:-10 .34:8 .5:-10 .7:-24 1.1:-22", fan="0:2 .22:10 .34:-6 .5:10 .7:4 1.1:2", fold="0:.12 .34:.1 .66:.1 1.1:.12", rudder="0:4 .3:-8 .6:-8 .8:8 1.1:4", tail="0:2 .16:9 .3:-7 .46:8 .6:-6 .85:4 1.1:2", tuck=62.0, neck=-8.0, head="0:-14 .14:-9 .27:-17 .4:-12 .54:-19 .8:-16 1.1:-14", crest="0:-14 .16:-6 .3:-18 .46:-8 .6:-20 1.1:-14", ruff=-9.0, lid=0.2)
    # Galoppa: steso come una freccia, ali mezze chiuse, colpi corti e fitti solo con le punte.
    do("galoppa", 0.42, loop=True, x=wave(2.0, 0.1, 2, 2.0), y=wave(4.0, 0.2, 2, 4.0), roll=wave(2.0, 0.0, 2, 33.0), down=wave(0.62, 0.0, 2, 0.75), swing=wave(9.0, 0.1, 2, -18.0), fold=wave(0.1, 0.25, 2, 0.42), fold_far=wave(0.1, 0.25, 2, 0.22), rudder=-9.0, tail=wave(5.0, 0.35, 2, -4.0), tuck=74.0, neck=wave(3.0, 0.3, 2, -12.0), head=wave(-3.0, 0.3, 2, -19.0), crest=wave(5.0, 0.4, 2, -24.0), ruff=wave(4.0, 0.5, 2, -14.0), lid=0.3, puff=-0.04)
    # Morde: non col becco. Si impenna senza un suono, artigli avanti; cala, stringe, resta li' un istante; strappa e se ne va.
    do("morde", x=".14:-6 .3:-15 .36:-13 .46:30 .56:27 .74:29 .9:4 1.05:0", y=".14:4 .3:22 .36:20 .46:-13 .56:-9 .74:-12 .88:14 1.05:0", roll=".14:-5 .3:-26 .37:-28 .46:-17 .56:-12 .74:-16 .88:9 1.05:0", down=".14:.3 .24:0 .36:0 .46:.5 .56:.1 .66:.6 .76:0 .86:1.5 .98:.1 1.1:0", swing=".3:16 .36:20 .46:34 .56:24 .74:30 .86:-10 1.02:0", fan=".3:12 .46:16 .74:12 .9:0", rudder=".28:20 .46:26 .74:24 .92:-4 1.05:0", tail=".28:-20 .36:-24 .46:-38 .74:-34 .9:14 1.05:0",
       tuck=".16:20 .3:-34 .36:-40 .45:-86 .52:-78 .74:-84 .88:20 1.05:0", near2=".34:0 .43:-34 .48:26 .74:30 .84:0", far2=".34:0 .43:-30 .5:24 .74:28 .84:0", neck=".3:12 .46:16 .74:18 .9:-4 1.05:0", head=".3:14 .46:12 .56:6 .64:16 .74:12 .9:-6 1.05:0", crest=".3:-10 .46:26 .74:18 .9:-8 1.05:0", ruff=".3:-6 .46:16 .74:12 .9:0", lid=".2:.2 .4:0 .5:.35 .74:.35 .84:0")
    # Piomba: un colpo solo, sale, si chiude... e cade a testa in giu' come un sasso. Apre tutto all'ultimo istante, artigli avanti.
    do("piomba", x=".14:-4 .3:-6 .48:-2 .6:6 .68:20 .88:18 1.08:3 1.26:0", y=".12:-7 .22:14 .34:38 .46:56 .54:52 .67:-6 .76:-12 .88:-9 1.04:13 1.26:0", roll=".14:-6 .3:-22 .4:-10 .5:42 .6:72 .655:64 .72:-26 .88:-18 1.06:8 1.26:0", down=".1:0 .24:1.5 .34:.2 .42:.1 .52:.55 .65:.6 .71:0 .8:.35 .9:0 1.02:1.5 1.16:.1 1.26:0", swing=".1:14 .24:-8 .36:14 .5:0 .62:0 .7:36 .88:26 1.04:-8 1.2:0", fold=".36:0 .5:.4 .6:.5 .655:.45 .71:-.12 .88:0", fan=".6:-4 .71:20 .88:12 1.05:0", rudder=".3:-10 .6:-13 .71:30 .88:24 1.08:0", tail=".14:8 .3:-14 .5:8 .6:4 .71:-38 .88:-30 1.08:6 1.26:0",
       tuck=".2:20 .4:60 .6:80 .7:-88 .88:-78 1.04:20 1.26:0", neck=".4:4 .6:-12 .72:20 .88:16 1.08:0", head=".14:4 .3:12 .44:20 .6:-14 .72:22 .88:16 1.08:-4 1.26:0", crest=".3:-14 .6:-26 .72:30 .88:14 1.08:0", ruff=".6:-16 .72:20 .9:6 1.08:0", lid=".4:.3 .6:.45 .7:0 .86:.2 1.1:0")
    # Soffia: le ali salgono piano, piano, fino a toccarsi. Un colpo solo, e poi niente si muove piu'.
    do("soffia", x=".28:-7 .335:-6 .39:-14 .6:-11 .95:0", y=".12:-4 .28:10 .33:12 .39:17 .55:13 .75:-2 .95:0", roll=".28:-15 .335:-17 .39:12 .6:8 .8:-2 .95:0", down=".12:.2 .28:0 .335:0 .385:1.75 .6:1.8 .78:.5 .95:0", swing=".12:-8 .28:26 .335:30 .385:16 .6:12 .8:0", swing_far=".12:-8 .28:-22 .335:-26 .385:14 .6:10 .8:0", fan=".28:-10 .335:-12 .385:22 .6:16 .8:0", rudder=".28:-10 .385:26 .6:20 .85:0", tail=".28:-16 .335:-19 .39:24 .6:15 .85:-3 1.0:0", tuck=".28:16 .39:40 .6:34 .9:0", neck=".28:8 .335:10 .385:-8 .6:-6 .85:0", head=".28:10 .335:12 .385:-9 .6:-7 .85:0", crest=".28:-14 .335:-16 .4:28 .6:16 .85:0", ruff=".28:-8 .39:18 .6:10 .85:0", lid=".14:.4 .32:.5 .37:0 .6:0 .7:.4 .9:0")
    # Posa: passa radente: la coda striscia per terra e lascia il segno, lui non si volta nemmeno.
    do("posa", x=".12:-9 .24:-12 .34:9 .5:18 .7:12 .95:0", y=".12:10 .22:7 .34:-10 .5:-11 .66:-7 .84:11 1.0:0", roll=".12:-6 .24:8 .34:18 .42:3 .52:-4 .64:0 .84:-10 1.0:0", down=".12:.1 .24:.5 .36:.55 .6:.55 .74:0 .86:1.4 .98:.1 1.08:0", swing=".12:8 .24:-18 .36:-26 .6:-26 .76:12 .9:-6 1.05:0", fan=".24:4 .36:10 .6:10 .8:0", rudder=".24:-8 .36:32 .6:30 .8:4 1.0:0", tail=".12:-6 .24:16 .34:-16 .42:-23 .5:-15 .58:-23 .66:-15 .84:12 1.0:0", tuck=".2:30 .34:80 .6:80 .85:20 1.0:0", neck=".34:-6 .5:6 .84:0", head=".12:4 .24:-6 .34:-12 .5:4 .66:2 .84:6 1.0:0", crest=".24:-8 .36:-18 .6:-14 .8:10 1.0:0", ruff=".36:-10 .6:-8 .85:0", lid=".3:.45 .6:.55 .68:1 .74:1 .84:0")
    # Chiama: sale a spirale, senza fretta, di qua e di la'; in cima un grido solo.
    do("chiama", x=".16:-13 .34:0 .5:13 .68:2 .86:-5 1.05:-3 1.22:0", y=".12:-6 .34:8 .5:14 .68:22 .86:33 .98:31 1.14:6 1.25:0", roll=".12:8 .2:16 .36:-6 .5:-20 .66:-4 .86:-24 1.0:-20 1.16:4 1.26:0", chest_largo=".16:0 .34:-.16 .5:0 .68:-.14 .8:0", down=".12:.5 .26:.2 .4:.55 .54:.15 .7:.5 .84:0 1.02:0 1.12:1.0 1.22:0", down_far=".12:.2 .26:.6 .4:.15 .54:.6 .7:.2 .84:0 1.02:0 1.12:1.0 1.22:0", swing=".16:-24 .34:-4 .5:-22 .68:0 .86:24 1.0:20 1.16:0", fan=".5:4 .86:18 1.0:14 1.18:0", rudder=".16:14 .34:-6 .5:14 .7:-4 .86:24 1.0:20 1.2:0", tail=".16:14 .34:-6 .5:-16 .7:4 .88:-24 1.02:-18 1.24:0", tuck=".3:40 .7:46 .9:10 1.2:0",
       neck=".7:0 .86:-10 1.0:-8 1.18:0", head=".2:-8 .5:14 .7:4 .85:-22 1.0:-18 1.16:4 1.26:0", jaw=".1:-26 .8:-30 .86:26 .98:22 1.04:-20 1.25:0", crest=".2:-8 .5:-12 .86:26 1.0:18 1.2:0", ruff=".5:-6 .86:20 1.0:12 1.2:0", lid=".3:.4 .76:.6 .84:.1 .98:.1 1.03:1 1.08:1 1.16:0")
    # Incita: si mette davanti e indica la preda con tutta l'ala; la tiene li'. Un cenno della testa: andate.
    do("incita", x=".12:-4 .22:-8 .55:10 .9:12 1.1:4 1.3:0", y=".14:4 .24:8 .55:-2 .9:-4 1.1:5 1.3:0", roll=".12:-8 .22:-13 .55:13 .74:11 .82:17 .92:12 1.1:-4 1.3:0", down=".14:.2 .24:0 .55:.1 .9:.15 1.06:.9 1.2:0", swing=".14:8 .24:20 .5:80 .58:73 .9:77 1.08:20 1.24:0", swing_far=".14:-6 .24:-10 .5:-30 .9:-28 1.08:0", fan=".24:8 .5:-10 .9:-8 1.1:4 1.25:0", rudder=".24:12 .55:-8 .9:-6 1.15:0", tail=".24:-12 .55:16 .9:13 1.15:-3 1.3:0", tuck=".24:-10 .55:44 .9:40 1.2:0", neck=".24:8 .55:-6 .9:-4 1.15:0", head=".24:9 .55:-13 .72:-12 .8:9 .88:-8 1.1:3 1.28:0", crest=".24:-8 .56:18 .8:8 .88:20 1.15:0", ruff=".55:10 .9:8 1.15:0", lid=".2:.5 .5:.1 .74:.1 .8:.5 .88:0 1.1:0")
    # Colpito: un'ala gli cede, si avvita di lato e viene giu'; l'altra lo riprende a un palmo da terra. Si raddrizza piano, gelido.
    do("colpito", 1.0, x=".06:-24 .2:-30 .36:-20 .5:-15 .7:-6 .95:0", y=".06:9 .18:2 .34:-15 .44:-13 .6:5 .76:-3 .95:0", roll=".06:-30 .16:-8 .32:44 .42:38 .56:-14 .72:5 .95:0", down=".06:0 .14:.6 .3:.2 .44:.1 .55:1.5 .68:.1 .8:.6 .92:0", down_far=".06:.3 .16:1.4 .34:1.5 .44:.2 .55:1.6 .68:.1 .92:0", swing=".05:40 .14:-10 .3:24 .42:36 .56:-10 .72:8 .92:0", fold=".08:0 .18:.62 .3:.66 .42:.05 .55:0", fold_far=".08:0 .2:.4 .36:.4 .5:0", fan=".05:26 .18:-6 .42:18 .6:4 .9:0", rudder=".06:30 .2:-6 .42:26 .7:6 .95:0", tail=".06:32 .18:-26 .34:28 .46:18 .6:-12 .8:4 .95:0", tuck=".06:-46 .2:30 .34:-30 .5:40 .8:6 .95:0", near2=".06:-20 .2:24 .4:0", neck=".06:-18 .18:14 .34:8 .56:0", head=".05:-26 .16:24 .32:-20 .44:-26 .6:7 .8:-3 .95:0", jaw=".05:20 .2:14 .4:-24 .9:0", crest=".05:34 .18:-18 .34:20 .56:-8 .9:0", ruff=".05:28 .2:-10 .4:8 .7:0", lid=".04:1 .36:1 .44:.3 .7:.5 .95:0")
    # Schiva: si mette di taglio. Il colpo passa dove un attimo prima c'erano le ali.
    do("schiva", x=".05:2 .13:-17 .28:-21 .4:-6 .55:0", y=".05:3 .13:-9 .26:-12 .38:6 .55:0", roll=".05:-5 .13:26 .28:30 .4:-5 .55:0", puff=".05:0 .13:-.2 .28:-.22 .38:.04 .5:0", down=".05:.2 .11:.8 .28:.86 .36:.1 .46:.4 .55:0", swing=".05:6 .13:-28 .28:-32 .38:12 .5:0", fan=".13:-10 .28:-10 .38:10 .5:0", rudder=".13:-13 .28:-13 .37:20 .55:0", tail=".05:-6 .13:10 .28:-6 .39:-14 .55:0", tuck=".12:80 .28:80 .4:0", neck=".13:-10 .28:-10 .4:0", head=".13:-14 .28:-18 .4:4 .52:0", crest=".13:-22 .28:-20 .38:14 .55:0", ruff=".13:-12 .28:-12 .38:8 .55:0", lid=".08:.5 .28:.5 .38:0")
    # Balza: arriva frenando: coda spalancata sotto di se', ali avanti a paracadute, artigli aperti. Tocca e si riappende in aria.
    do("balza", x="0:9 .12:4 .3:-4 .42:-7 .56:1 .7:0", y="0:-4 .12:13 .26:19 .42:-12 .54:7 .7:0", roll="0:18 .12:-6 .26:-30 .42:-34 .56:6 .7:0", down="0:.65 .1:.35 .2:0 .34:.45 .42:0 .53:1.4 .64:.1 .7:0", swing="0:-10 .14:14 .28:36 .42:42 .54:-6 .7:0", fan="0:10 .2:4 .3:20 .42:22 .56:0", rudder="0:-10 .16:10 .28:32 .44:28 .6:0", tail="0:6 .14:-14 .28:-36 .42:-42 .56:12 .7:0", tuck="0:40 .16:10 .3:-54 .42:-60 .55:20 .7:0", near2="0:0 .3:-26 .42:-20 .5:0 .7:0", neck="0:-6 .28:14 .42:17 .56:0 .7:0", head="0:-10 .14:6 .28:16 .42:20 .56:-6 .7:0", crest="0:-16 .2:6 .42:24 .56:-8 .7:0", ruff="0:-6 .3:12 .42:14 .56:0 .7:0", lid="0:.4 .3:.1 .42:.5 .54:0 .7:0")
    # Cade: colpito in aria. Un'ala si piega, gira su se stesso, viene giu' di pancia; il collo si distende per ultimo, la coda cade piatta.
    do("cade", x=".08:-14 .2:-6 .35:4 .46:8 1.0:10", y=".08:16 .2:6 .34:-14 .42:-7 .5:-15 .6:-14 1.0:-15", roll=".08:-38 .2:20 .3:52 .37:30 .44:17 .5:23 .58:20 1.0:20", squash=".32:0 .37:.24 .44:.06 .54:.16 1.0:.16", down=".08:0 .16:.7 .3:.3 .38:0 1.0:0", down_far=".08:.3 .2:1.2 .34:.6 .42:0 1.0:0", swing=".07:40 .2:-14 .3:26 .37:20 .43:-7 .5:4 .58:0 1.0:0", swing_far=".07:30 .2:-10 .34:10 .44:-46 .5:-36 .58:-42 1.0:-42", limp=".1:0 .2:.5 .3:.34 .4:1 1.0:1", fold_far=".1:0 .22:.7 .32:.5 .42:.92 1.0:.92", fan=".07:24 .2:0 .38:14 .5:5 1.0:5", rudder=".08:24 .24:-8 .38:20 .5:12 1.0:12", tail=".08:30 .22:-24 .33:30 .42:-7 .5:5 .58:2 .66:8 1.0:8", tuck=".08:-50 .24:30 .4:70 1.0:66", near2=".2:0 .42:30 1.0:30", far2=".2:0 .42:30 1.0:30",
       neck=".08:-20 .2:16 .34:-14 .42:18 .5:8 .62:27 1.0:26", neck_y=".34:0 .5:-3 .62:-7 1.0:-7", head=".07:-28 .2:20 .34:-26 .42:-10 .5:-34 .62:-27 .7:-30 1.0:-29", head_y=".36:0 .5:-2 .62:-5 1.0:-5", jaw=".07:22 .3:16 .5:-26 .62:-14 1.0:-16", crest=".08:32 .22:-20 .38:18 .5:-20 .62:4 .74:-4 1.0:-4", ruff=".08:26 .24:-12 .4:16 .56:-10 1.0:-8", lid=".06:.8 .2:.2 .32:.6 .42:.9 .5:.7 .62:1 1.0:1")
    # Si rialza: un occhio si riaccende. Tira dentro l'ala, si solleva sui gomiti, e con un colpo solo e' di nuovo in aria.
    made["si_rialza"] = rise(r, made["cade"], 1.4, (0.44, 0.74), **layers(dict(x=".5:0 .66:-5 .84:3 1.05:0", y=".4:0 .56:3 .66:-3 .8:19 .96:-3 1.15:3 1.3:0", roll=".4:0 .58:-9 .68:4 .8:-15 .98:4 1.2:0", tail=".46:0 .66:10 .8:-20 .98:9 1.2:0", neck=".22:0 .34:-9 .44:-7 .6:0", head=".22:0 .34:-6 .5:2 .68:12 .82:-9 1.0:4 1.2:0", crest=".24:0 .34:14 .5:4 .68:-12 .84:20 1.05:-4 1.25:0", ruff=".3:0 .4:10 .7:-6 .84:14 1.1:0"),
                                                                       follow(SWING, ".4:0 .56:14 .68:32 .8:0 .93:10 1.06:-4 1.2:0", 0.01), follow(SWING_FAR, ".5:0 .68:14 .8:0 1.2:0", 0.01), follow(FAN, ".6:0 .8:18 .95:0", 0.004), follow(RUDDER, ".6:0 .8:20 1.0:-4 1.2:0", 0.0), follow(TUCK, ".5:0 .7:-24 .84:36 1.1:8 1.3:0", 0.01)))
    beats["si_rialza"] = (".58:0 .68:0 .8:1.75 .93:.05 1.06:.9 1.2:0",) * 2
    lying = made["si_rialza"]["tracks"]
    lying["lid_near.lungo"] = np.clip(np.interp(np.linspace(0, 1.4, len(lying["body.y"])), [0, 0.2, 0.3, 0.42, 0.5, 0.56, 0.66, 0.78, 1.4], [1, 1, 0.45, 0.4, 1, 1, 0.3, 0, 0]), 0, 1)
    # Stanco: basso, collo giu', una zampa penzoloni. Affonda, e ogni volta ci vogliono due colpi pesanti per tornare su.
    do("stanco", 3.0, loop=True, x="0:0 .8:3 1.5:4 2.2:-1 3.0:0", y="0:-3 .3:-5 .8:-9 1.3:-13 1.6:-13 1.85:0 2.05:-4 2.35:6 3.0:-3", roll="0:7 .8:11 1.5:17 1.85:1 2.1:6 2.35:0 3.0:7", down="0:.4 .8:.55 1.4:.66 1.62:.02 1.85:1.55 2.05:.08 2.32:1.6 2.6:.3 3.0:.4", swing="0:-22 .8:-28 1.4:-34 1.62:4 1.85:-14 2.05:2 2.32:-14 2.6:-14 3.0:-22", fan="0:-4 1.4:-7 1.7:4 1.85:8 2.05:-4 2.32:8 3.0:-4", lag=0.03, rudder="0:-6 1.4:-10 1.9:10 2.5:6 3.0:-6", tail="0:-14 .8:-18 1.5:-22 1.75:-8 2.0:-20 2.2:-4 2.5:-16 3.0:-14", tuck="0:-6 1.5:-10 1.9:14 2.4:10 3.0:-6", far1="0:12 1.5:16 2.0:0 3.0:12",
       neck="0:16 .8:20 1.5:27 1.85:9 2.1:15 2.35:8 3.0:16", head="0:15 .8:17 1.5:22 1.85:4 2.1:12 2.35:5 3.0:15", jaw="0:10 .8:12 1.5:14 1.8:-10 2.4:4 3.0:10", crest="0:-16 1.5:-24 1.9:-2 2.4:-6 3.0:-16", ruff="0:-10 1.5:-14 1.9:4 3.0:-10", lid="0:.45 .7:.55 1.1:.8 1.35:1 1.58:1 1.68:.2 2.1:.4 2.4:.25 3.0:.45")
    # Teme: si chiude nelle ali come in un mantello, coda sotto, collo rientrato. Trema. Ogni tanto apre un occhio.
    do("teme", 2.0, loop=True, x=lambda p: -10.0 + 0.8 * np.sin(TAU * 21 * p), y="0:54 .9:54 1.02:66 1.4:66 1.52:54 2.0:54", roll=lambda p: -4.0 + 0.7 * np.sin(TAU * 21 * p + 1), swing=[lambda p: 1.5 * np.sin(TAU * 19 * p), "0:-98 .9:-98 1.02:-86 1.4:-86 1.52:-98 2.0:-98"], swing_far=[lambda p: 1.5 * np.sin(TAU * 19 * p + 1), -20.0], down=0.32, down_far=0.0, fold=0.2, fold_far=0.8, fan=-4.0, rudder=-12.0, tail=lambda p: -34.0 + 1.6 * np.sin(TAU * 20 * p), tuck=30.0, neck="0:24 .9:24 1.02:12 1.4:12 1.52:24 2.0:24", head="0:12 .9:12 1.0:-6 1.18:-6 1.24:4 1.42:4 1.52:12 2.0:12", jaw=-30.0, crest="0:-26 .9:-26 1.02:-6 1.4:-6 1.52:-26 2.0:-26", ruff=-14.0, lid="0:.75 .9:.75 1.0:0 1.2:0 1.24:.5 1.28:0 1.42:0 1.52:.75 2.0:.75")
    # Pronto: immobile. Testa bassa sulla preda, ali alte, artigli aperti. Si muove solo la punta della coda, come un gatto.
    do("pronto", 1.6, loop=True, x=wave(0.6, 0.0, 1, 5.0), y=wave(1.2, 0.0, 1, 3.0), roll=wave(0.8, 0.2, 1, 8.0), down=0.04, swing=wave(1.2, 0.0, 2, 20.0), swing_far=wave(1.2, 0.0, 2, -12.0), fan=wave(1.0, 0.0, 4, 9.0), rudder=wave(2.0, 0.0, 2, 13.0), tail=wave(3.0, 0.1, 1, -12.0), tuck=-28.0, near2=-20.0, far2=-16.0, neck=13.0, head=wave(1.0, 0.3, 1, 2.0), jaw=-34.0, crest=wave(2.0, 0.0, 2, 14.0), ruff=9.0, lid=0.36, more=[dict(tm="0:0 .3:0 .4:14 .5:-10 .6:4 .7:0 1.6:0", tl="0:0 .34:0 .44:12 .54:-9 .66:0 1.6:0")])
    # Esulta: un colpo solo, secco, che lo tira su; e gia' e' tornato serio.
    do("esulta", x=".12:-2 .3:5 .5:1 .64:0", y=".1:-10 .24:15 .36:12 .5:-3 .64:0", roll=".1:9 .24:-23 .36:-19 .5:4 .64:0", down=".07:.2 .13:0 .24:1.8 .33:1.7 .42:0 .54:.4 .64:0", swing=".12:24 .24:10 .34:8 .44:20 .64:0", fan=".12:-6 .24:20 .36:14 .6:0", rudder=".12:-8 .24:26 .4:16 .64:0", tail=".12:12 .26:-24 .4:-12 .52:7 .64:0", tuck=".12:-30 .26:50 .42:20 .62:0", neck=".12:8 .26:-10 .4:-6 .6:0", head=".12:12 .26:-15 .4:-12 .52:4 .64:0", jaw=".12:-20 .4:-24 .62:0", crest=".12:-14 .26:26 .4:14 .62:0", ruff=".12:-6 .26:16 .45:0", lid=".12:.4 .24:.7 .4:.7 .5:0")
    # Trionfa: un giro della morte, tutto intero e senza un battito; poi si pianta in aria ad ali spalancate.
    do("trionfa", x=".14:-6 .3:12 .46:4 .6:-12 .74:-2 .9:0", y=".12:-9 .28:12 .45:26 .6:16 .74:-3 .84:6 1.05:0", roll=".12:16 .2:0 .3:-90 .45:-190 .6:-300 .72:-378 .86:-368 1.08:-360 1.12:-360", down=".1:.3 .2:1.3 .3:.1 .6:.1 .74:.1 .84:0 1.05:0", swing=".12:10 .3:-16 .6:-20 .74:28 .92:24 1.08:0", fold=".2:0 .32:.3 .56:.34 .7:0", fan=".3:-4 .6:-4 .76:20 .92:16 1.08:0", rudder=".3:10 .6:12 .76:28 .92:22 1.08:0", tail=".12:10 .3:-24 .6:-26 .76:-14 .9:-8 1.08:0", tuck=".2:60 .6:70 .76:-20 .95:-8 1.08:0", neck=".3:-12 .6:-14 .76:6 1.0:0", head=".12:6 .3:-18 .6:-20 .76:6 .92:2 1.05:0", jaw=".7:-20 .78:22 .9:16 .98:-10 1.1:0", crest=".3:-20 .6:-22 .76:28 .92:18 1.08:0", ruff=".3:-10 .6:-10 .76:16 1.0:0", lid=".25:.4 .6:.4 .72:0")
    # Sussulta: si spegne tutto: penne chiuse, coda chiusa, cade di un palmo; gli occhi spalancati. Poi si riapre, piano.
    do("sussulta", x=".06:-7 .3:-9 .58:0", y=".05:3 .15:-11 .32:-12 .46:3 .58:0", roll=".06:-8 .16:5 .32:6 .58:0", down=".05:.3 .1:0 .34:0 .44:1.0 .52:0 .58:0", swing=".05:14 .12:0 .34:4 .5:0", fold=".04:0 .1:.68 .32:.7 .42:0", fan=".05:10 .12:-6 .32:-6 .46:0", rudder=".05:10 .12:-14 .34:-14 .5:4 .58:0", tail=".06:10 .14:-10 .34:-8 .58:0", tuck=".06:-20 .14:50 .34:50 .56:0", neck=".06:-10 .16:14 .34:12 .56:0", head=".06:-10 .14:-6 .2:-12 .34:-12 .54:0", jaw=".1:-30 .4:-30 .58:0", crest=".05:24 .14:-24 .34:-22 .56:0", ruff=".05:16 .14:-14 .34:-12 .56:0", lid=".3:0 .4:0 .44:1 .48:1 .54:0")
    afloat(made, 14.0)
    for title, clip in made.items():
        t = clip["tracks"]
        near, far = (curve(clip["seconds"], line, clip["loop"]) for line in beats[title])
        beat(t, near)
        # L'ala lontana non si schiaccia: si piega indietro e sparisce dietro il corpo.
        sweep = np.maximum(BACK * far + t["wfa.giro"], np.minimum(BACK_MOST, t["wfa.giro"]))
        t["wfa.giro"] = sweep
        # Raccolte, le zampe si fermano contro la pancia: non passano dall'altra parte.
        for bone in TUCK:
            t[f"{bone}.giro"] = np.where(t[f"{bone}.giro"] > 0, 0.6, 1.0) * t[f"{bone}.giro"]
    # Fermo: la testa resta inchiodata nel vuoto, chi si muove e' il corpo.
    for title in ("fermo", "pronto"):
        t = made[title]["tracks"]
        lean = np.radians(t["body.giro"])
        fore, up = 112.0 - 62.0, 198.0 - 152.0
        t["head.x"] = t["head.x"] - (t["body.x"] - t["body.x"][0]) - (fore * np.cos(lean) + up * np.sin(lean)) + (fore * np.cos(lean[0]) + up * np.sin(lean[0]))
        t["head.y"] = t["head.y"] - (t["body.y"] - t["body.y"][0]) - (up * np.cos(lean) - fore * np.sin(lean)) + (up * np.cos(lean[0]) - fore * np.sin(lean[0]))
        t["head.giro"] = t["head.giro"] - (t["body.giro"] - t["body.giro"][0])
    for title, clip in made.items():
        off_ground({title: clip}, bones, picture, room=0.0, extra=[((90, 211), "chest"), ((114, 214), "body"), ((70, 204), "chest")])
    return stride(made, cammina=110.0, corre=230.0, galoppa=170.0)
