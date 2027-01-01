"""Ratto canguro, stadio 3: il lottatore. Guardia bassa, mai fermo sui piedi, e colpisce solo coi calci: capriola col tallone che cala, trivella dall'alto,
calcio che lancia un mulinello di sabbia. I ventagli alle caviglie si allargano a ogni colpo, le due code fanno da timone, da sgabello e da scudo."""

import numpy as np

from rig_four import TAU
from rig_hopper import hidden_effects, put, rise, still, tread
from rig_moves import wave

TRUNK = {
    "dietro": "2 6", "giu": "-34 -20", "stesa": "-22 -6", "su": "44 74", "dritta": "66 88", "avanti": "64 116", "addosso": "140 178", "piede": "-66 -86", "puntello": "-30 -44",
}
BRANCH = {
    "a_dietro": "12 14 10 4 10", "b_dietro": "2 -4 -6 0 8",
    "a_su": "84 98 106 108 96", "b_su": "68 80 86 92 92",
    "a_ampia": "120 150 150 130 104", "b_ampia": "50 38 40 58 80",
    "a_avanti": "118 158 184 192 180", "b_avanti": "104 146 172 184 176",
    "a_giu": "-6 -2 4 8 14", "b_giu": "-16 -6 0 2 8",
    "a_piede": "-96 -104 -118 -150 -180", "b_piede": "-78 -80 -70 -34 0",
    "a_puntello": "-40 -30 -10 0 6", "b_puntello": "-50 -40 -20 0 4",
    "a_croce": "58 74 92 118 128", "b_croce": "118 108 90 66 58",
    "a_scudo": "128 168 200 232 256", "b_scudo": "116 156 188 222 250",
    "a_ruota": "160 220 270 320 360", "b_ruota": "150 210 260 310 350",
    "a_addosso": "190 198 200 196 190", "b_addosso": "184 194 198 198 194",
    "a_dritta": "92 92 92 92 92", "b_dritta": "84 84 86 88 90",
}


def words(text, how):
    return " ".join(f"{w.split(':')[0]}:{how(float(w.split(':')[1])):.3f}" for w in text.split())


def side(slim):
    """Di profilo: l'anca lontana scivola dietro a quella vicina (riga 0-1)."""
    return {"hipf_x": words(slim, lambda v: -36 * v)}


def beside(slim, x):
    """Anche il piede lontano si mette in riga con quello vicino."""
    return [x, words(slim, lambda v: -70 * v)]


def shiver(much, times, late=0.0):
    return lambda p: much * np.sin(TAU * (times * p + late))


def tails(trunk, a, b, lag=0.012, quiver=()):
    return {"trunk": (trunk, {"lag": lag}), "ta": (a, {"lag": lag, "quiver": quiver}), "tb": (b, {"lag": lag, "quiver": quiver})}


def loops(h, s, trunk, a, b, much=(4.0, 8.0), times=1, late=(0.0, 0.25, 0.4)):
    t = h.tails
    return {"trunk": t["trunk"].sway(s, trunk, much[0], times, 0.3, late[0]), "ta": t["ta"].sway(s, a, much[1], times, 0.45, late[1]), "tb": t["tb"].sway(s, b, much[1], times, 0.45, late[2])}


def open_fans(near, far=None):
    """I ventagli si allargano (1 = una volta e mezza) e si richiudono; non girano mai."""
    far = far or near
    made = {}
    for bone, how in (("fan_near", near), ("fan_far", far)):
        made[f"{bone}_lungo"], made[f"{bone}_largo"] = words(how, lambda v: 0.42 * v), words(how, lambda v: 0.6 * v)
    return made


def clips(h, bones, edge, sizes):
    do = h.do
    # Fermo: guardia bassa, il peso va da una gamba all'altra; ogni tanto la mano scrolla via la sabbia.
    do("fermo", 3.4, loop=True, y=wave(2.2, 0.0, 2, -3.0), x=wave(3.0, 0.0, 1), rear=wave(1.6, 0.2, 2), chest_giro=wave(1.6, 0.35, 2), head="0:0 .5:2 1.1:-4 1.7:-2 1.85:5 2.6:3 3.4:0", ears="0:0 1.1:0 1.18:-16 1.3:5 1.5:0 3.4:0", lid="0:0 .7:0 .76:1 .81:1 .88:0 2.5:0 2.56:1 2.61:1 2.68:0 3.4:0", whisk_up=wave(2.5, 0.3, 2), whisk_low=wave(4.0, 0.5, 2),
       arn1="0:0 1.8:0 2.0:-30 2.5:-26 2.8:0 3.4:0", arn2="0:0 1.8:0 1.95:-40 2.05:20 2.15:-40 2.25:20 2.35:-30 2.7:0 3.4:0", arf1=wave(5.0, 0.2, 2), arf2=wave(6.0, 0.4, 2), **loops(h, 3.4, "disegno", "disegno", "disegno", (3.0, 7.0), 1, (0.0, 0.2, 0.55)))
    # Cammina: passo da caccia, lungo e molleggiato, la testa ferma e bassa, le spalle che ruotano.
    s, ground, reach = 1.14, 0.6, 62.0
    do("cammina", s, loop=True, y=wave(4.0, 0.05, 2, -6.0), dive=6.0, chest_giro=wave(5.0, 0.1), hips_giro=wave(5.0, 0.6), head=wave(3.0, 0.6, 1, -6.0), arn1=wave(26.0, 0.0, 1, -34.0), arn2=wave(14.0, 0.15, 1, -20.0), arf1=wave(22.0, 0.5, 1, 6.0), arf2=wave(12.0, 0.65),
       hn=tread(s, 0.0, ground, reach, 22.0, 40.0, 0.0, 30.0), hf=tread(s, 0.5, ground, reach, 22.0, 40.0, 0.0, 30.0), fan_near_lungo=wave(0.06, 0.2), fan_far_lungo=wave(0.06, 0.7), **loops(h, s, "disegno", "disegno", "disegno", (6.0, 11.0), 1, (0.0, 0.2, 0.7)))["stride"] = reach / ground
    # Da élite: passi lunghi da lottatore. Ogni piede si pianta e il corpo ci affonda sopra, poi la molla lo rialza; mani basse e pronte, testa ferma.
    s, ground, reach = 0.98, 0.56, 88.0
    do("incede", s, loop=True, y=wave(7.0, 0.05, 2, -9.0), x=wave(3.0, 0.3, 2), dive=10.0, squash=wave(0.05, 0.55, 2), chest_giro=wave(7.0, 0.1), hips_giro=wave(7.0, 0.6), head=wave(3.0, 0.3, 2, -10.0), ears=-8.0, arn1=wave(20.0, 0.0, 1, -24.0), arn2=wave(10.0, 0.15, 1, -44.0), arf1=wave(18.0, 0.5, 1, 14.0), arf2=wave(10.0, 0.65, 1, -24.0),
       hn=tread(s, 0.0, ground, reach, 32.0, 50.0, -4.0, 44.0), hf=tread(s, 0.5, ground, reach, 32.0, 50.0, -4.0, 44.0), fan_near_lungo=wave(0.12, 0.05, 1, 0.05), fan_near_largo=wave(0.14, 0.05, 1, 0.05), fan_far_lungo=wave(0.12, 0.55, 1, 0.05), fan_far_largo=wave(0.14, 0.55, 1, 0.05),
       **loops(h, s, "disegno", "disegno", "disegno", (8.0, 14.0), 1, (0.0, 0.2, 0.7)))["stride"] = reach / ground
    # Corre: balzi alternati, potenti, una gamba per volta; i ventagli si aprono a ogni spinta.
    s, ground, reach = 0.6, 0.27, 112.0
    do("corre", s, loop=True, y=wave(12.0, 0.02, 2, 4.0), dive=wave(3.0, 0.3, 2, 14.0), chest_giro=wave(9.0, 0.1), hips_giro=wave(8.0, 0.6), head=wave(4.0, 0.4, 2, -14.0), ears=-18.0, squash=wave(0.05, 0.5, 2), arn1=wave(56.0, 0.0, 1, -60.0), arn2=wave(20.0, 0.1, 1, -50.0), arf1=wave(56.0, 0.5, 1, 20.0), arf2=wave(20.0, 0.6, 1, -20.0), hipf_x=-36.0,
       hn=tread(s, 0.0, ground, reach, 40.0, 70.0, -8.0, 74.0), hf=slide(tread(s, 0.5, ground, reach, 40.0, 70.0, -8.0, 74.0)), fan_near_lungo=wave(0.16, 0.1, 1, 0.1), fan_near_largo=wave(0.2, 0.1, 1, 0.12), fan_far_lungo=wave(0.16, 0.6, 1, 0.1), fan_far_largo=wave(0.2, 0.6, 1, 0.12),
       **loops(h, s, "dietro*.6+disegno*.4", "a_dietro*.6+disegno*.4", "b_dietro*.6+disegno*.4", (8.0, 16.0), 1, (0.0, 0.25, 0.6)))["stride"] = 2 * reach / (2 * ground)
    # Galoppa: rasente, a gambe spalancate: due tocchi secchi, tac-tac, e un volo lungo con le code tese.
    s, ground, reach = 0.4, 0.22, 100.0
    do("galoppa", s, loop=True, y="0:-14 .06:-20 .12:-12 .18:-8 .27:22 .34:8 .4:-14", dive="0:22 .1:18 .18:30 .28:24 .4:22", x=wave(5.0, 0.1), chest_giro="0:6 .1:0 .2:-8 .3:4 .4:6", hips_giro="0:-8 .1:8 .2:10 .3:-10 .4:-8", head=wave(4.0, 0.3, 1, -24.0), ears=-34.0, arn1=wave(16.0, 0.0, 1, 4.0), arn2=-10.0, arf1=wave(16.0, 0.2, 1, 60.0), arf2=20.0, hipf_x=-36.0,
       hn=tread(s, 0.0, ground, reach, 34.0, 70.0, 0.0, 80.0), hf=slide(tread(s, 0.2, ground, reach, 34.0, 70.0, 0.0, 80.0)), fan_near_lungo=0.12, fan_far_lungo=0.12, **loops(h, s, "dietro", "a_dietro", "b_dietro", (6.0, 12.0), 1, (0.0, 0.2, 0.3)))["stride"] = reach / ground
    # Colpisce: capriola in avanti per aria e il tallone cala come un'ascia: dietro resta una falce di sabbia. Atterra basso, in guardia.
    do("morde", x=".12:-10 .2:-14 .34:10 .46:34 .6:50 .74:46 .92:12 1.06:0", y=".12:-26 .2:-30 .28:34 .36:66 .42:52 .47:6 .54:-14 .72:-18 .88:2 .98:4 1.08:0", roll=".18:0 .24:-14 .3:90 .37:205 .43:292 .48:342 .54:366 .64:360 1.15:360", tumble=".2:0 .26:1 .46:1 .5:0", back=".2:0 .25:1 .46:1 .5:0", squash=".12:.1 .2:.16 .28:-.1 .4:0 .55:.16 .7:.1 .84:-.04 1.0:0",
       head=".12:14 .2:20 .28:30 .42:24 .5:-20 .6:-8 .74:-6 .94:0", ears=".12:-20 .3:-40 .5:30 .64:-10 .84:0", arn1=".2:-40 .32:-150 .46:-60 .56:30 .74:20 .94:0", arn2=".2:-30 .32:-60 .5:0", arf1=".2:-20 .32:60 .46:-60 .6:-40 .8:0", lid=".3:0 .34:.4 .5:.3 .62:0",
       fan_near_giro=".2:0 .4:40 .47:52 .53:0 .66:0", hn=(".2:0 .27:-6 .34:10 .4:70 .43:90 .47:136 .5:134 .74:130 .86:60 .96:0", ".2:0 .27:-6 .34:14 .4:80 .44:20 .47:8 .5:0 .74:0 .86:22 .96:0", ".2:0 .27:30 .34:0 .4:-60 .46:-34 .5:0 .74:0 .86:16 .96:0"), hf=([".2:0 .28:-20 .36:-60 .42:-56 .48:-34 .56:-30 .74:-30 .84:-14 .94:0"], ".2:0 .28:4 .36:0 .42:4 .47:18 .53:0 .76:0 .84:12 .94:0", ".2:0 .28:40 .4:50 .5:10 .56:16 .76:16 .84:10 .94:0"), **side("0:0 .2:0 .28:1 .46:1 .56:0 1.15:0"),
       **open_fans("0:0 .2:0 .3:.2 .42:.1 .47:-.25 .57:-.25 .7:-.2 .76:0 1.15:0", "0:0 .2:0 .32:.3 .5:.3 .7:0 1.15:0"), **tails(".12:stesa .2:giu .28:su .42:avanti .5:su .62:su .8:dietro .98:disegno", ".12:a_giu .2:a_giu .28:a_ampia .36:a_ruota .43:a_ruota^70 .5:a_ampia .64:a_su .82:a_ampia .98:disegno", ".12:b_giu .2:b_giu .28:b_ampia .36:b_ruota .43:b_ruota^70 .5:b_ampia .64:b_su .82:b_ampia .98:disegno", 0.004))
    # Piomba: sale altissimo tutto raccolto, poi gambe unite e giu' a trivella: gira su se stesso e i ventagli si tirano dietro un imbuto di sabbia.
    do("piomba", x=".28:-10 .42:4 .68:6 .9:4 1.12:0", y=".14:-24 .28:-40 .36:40 .46:120 .54:132 .6:110 .68:14 .74:-34 .84:-38 .98:-6 1.1:4 1.22:0", rear=".28:-12 .36:16 .46:-14 .54:36 .66:38 .76:-16 .9:-10 1.06:0", squash=".14:.1 .28:.2 .36:-.16 .48:.1 .58:-.12 .68:-.12 .75:.22 .86:.12 1.0:-.05 1.14:0",
       head=".28:18 .36:-22 .46:16 .56:4 .66:20 .76:12 .9:-8 1.1:0", ears=".28:-26 .4:-36 .52:20 .64:40 .76:-24 .96:10 1.12:0", back=".3:0 .36:1 .64:1 .69:0", arn1=".28:20 .38:-60 .48:-120 .58:-150 .66:-150 .76:20 .96:0", arn2=".28:0 .48:-40 .66:-10 .8:0", arf1=".28:40 .38:-30 .48:-50 .58:-90 .66:-90 .78:20 .96:0", lid=".66:0 .7:.8 .8:.3 .96:0",
       hn=(".3:0 .37:-10 .47:26 .54:34 .66:34 .74:10 .84:8 .98:0", ".3:0 .37:-10 .47:40 .54:-16 .62:-30 .68:-6 .72:0 .9:0 .96:12 1.04:0", ".3:0 .35:50 .46:10 .54:40 .62:62 .68:40 .73:0 .92:0 .97:20 1.04:0"), hf=([".3:0 .37:-8 .47:-40 .54:-54 .66:-54 .74:-24 .9:-14 1.04:0"], ".3:0 .37:-10 .47:36 .54:-10 .62:-24 .68:-10 .72:0 .92:0 .98:10 1.06:0", ".3:0 .35:50 .46:10 .54:40 .62:62 .68:40 .73:0 .92:0 .98:16 1.06:0"), **side("0:0 .32:0 .42:1 .67:1 .74:0 1.4:0"),
       turned=[(0.545, 0.59), (0.63, 0.66)], **open_fans("0:0 .28:0 .5:.1 .6:.7 .68:.9 .76:1.1 .94:.2 1.1:0 1.4:0"), **tails(".14:dietro .28:giu .36:giu .48:su .56:dritta .67:dritta .76:dietro .9:su 1.1:disegno", ".14:a_dietro .28:a_giu .37:a_giu .48:a_ampia .56:a_dritta .67:a_dritta .76:a_ampia .92:a_su 1.12:disegno", ".14:b_dietro .28:b_giu .37:b_giu .48:b_ampia .56:b_dritta .67:b_dritta .76:b_ampia .92:b_su 1.12:disegno", 0.004))
    # Soffia: carica la gamba, si piega indietro sulle code e scocca un calcio alto: dal piede parte la spirale che ha sulla coscia, fatta di sabbia.
    do("soffia", x=".12:-8 .24:-14 .345:16 .5:14 .72:4 .9:0", y=".12:-10 .24:-14 .345:14 .5:12 .7:-8 .84:3 .94:0", rear=".12:-6 .24:-10 .3:16 .345:34 .5:32 .7:4 .84:0", hips_giro=".24:10 .345:-16 .5:-12 .7:0", squash=".24:.1 .345:-.08 .5:-.04 .7:.06 .86:0", head=".12:8 .24:14 .345:16 .5:18 .7:4 .88:0", ears=".24:-24 .345:30 .54:10 .74:-10 .9:0", arn1=".12:10 .24:-50 .345:30 .5:30 .72:0", arn2=".24:-60 .345:0", arf1=".12:0 .24:40 .345:-90 .5:-80 .74:0", arf2=".24:30 .345:-30 .74:0",
       fan_near_giro=".24:0 .345:46 .52:40 .66:0", hn=(".08:0 .16:-30 .26:-34 .345:150 .5:140 .62:60 .74:0", ".08:0 .16:14 .26:36 .345:98 .5:92 .62:40 .74:0", ".08:0 .16:50 .26:60 .345:14 .5:14 .62:0 .74:0"), hf=([".08:0 .3:0"], "0:0", "0:0 .3:0 .345:20 .5:18 .64:0"), **side("0:0 .16:0 .3:1 .56:1 .74:0 1.15:0"),
       **open_fans("0:0 .2:-.1 .3:.2 .36:.5 .5:.4 .7:.1 .8:0 1.15:0", "0:0 .345:.25 .6:0 1.15:0"), **tails(".12:dietro .24:stesa .345:puntello .5:puntello .66:stesa .8:dietro .96:disegno", ".12:a_ampia .24:a_avanti .345:a_puntello .5:a_puntello .66:a_giu .8:a_ampia .96:disegno", ".12:b_ampia .24:b_avanti .345:b_puntello .5:b_puntello .66:b_giu .8:b_ampia .96:disegno", 0.004))
    # Posa: tira una riga con l'alluce da dietro in avanti, larga; la sabbia si alza lungo la riga; poi un pestone, e guai a chi passa.
    do("posa", x=".1:-4 .3:-10 .44:2 .56:4 .8:0", y=".1:-10 .2:-16 .36:-18 .46:2 .5:-10 .56:-16 .74:-6 .92:0", rear=".12:6 .3:12 .44:10 .52:-8 .7:0", hips_giro=".12:8 .34:-12 .5:4 .7:0", head=".1:16 .3:18 .42:6 .52:20 .68:-14 .84:-10 1.0:0", arn1=".12:-20 .34:26 .5:-30 .74:-60 .9:0", arn2=".5:0 .62:-70 .84:-70 1.0:0", arf1=".12:30 .34:-40 .54:30 .8:0", ears=".12:-12 .52:-20 .68:16 .9:0", lid=".1:0 .2:.4 .44:.4 .5:0",
       hn=(".06:0 .12:-36 .16:-40 .34:104 .4:96 .46:60 .5:50 .74:50 .86:10 .96:0", ".06:0 .12:14 .16:9 .34:9 .4:34 .46:40 .5:0 .76:0 .86:16 .96:0", ".06:0 .12:40 .16:34 .34:-16 .4:-20 .46:-10 .5:0 .78:0 .86:20 .96:0"), hf=("0:0", "0:0", "0:0"), **side("0:0 .1:0 .2:.6 .46:.6 .6:0 1.15:0"),
       **open_fans("0:0 .12:0 .24:0 .34:0 .42:.1 .5:.5 .66:.1 .8:0 1.15:0", "0:0 .48:0 .52:.3 .7:0 1.15:0"), **tails(".12:dietro .34:su .5:stesa .66:su .9:disegno", ".12:a_dietro .34:a_ampia .5:a_giu .66:a_su .92:disegno", ".12:b_dietro .34:b_ampia .5:b_giu .66:b_su .92:disegno", 0.008))
    # Chiama: si siede sulle due code e rulla coi piedi nell'aria, petto in fuori: e' il richiamo del branco.
    beat = lambda up, k0: "0:0 .14:0 " + " ".join(f"{0.24 + 0.09 * k:.2f}:{up if (k + k0) % 2 == 0 else 0}" for k in range(8)) + " .98:0"
    do("chiama", x=".14:-10 .28:6 .86:6 1.04:0", y=[".12:-26 .26:54 .34:60 .84:60 .96:-14 1.06:4 1.16:0", ".26~.86:0:3:.045"], rear=".12:-8 .26:34 .84:34 .98:-4 1.1:0", squash=".12:.14 .26:-.08 .84:-.04 .97:.12 1.1:0", back=".14:0 .2:1 .88:1 .95:0", head=[".12:14 .28:-30 .84:-30 1.0:6 1.14:0", ".28~.86:0:6:.09"], ears=".12:-24 .28:24 .84:20 .98:-20 1.14:0", arn1=".14:0 .28:-150 .84:-150 1.0:0", arn2=".28:30 .84:30 1.0:0", arf1=".14:0 .28:-90 .84:-90 1.0:0", arf2=".28:30 .84:30 1.0:0", lid=".24:0 .3:.8 .82:.8 .9:0", chest_giro=".26:-8 .84:-8 1.0:0",
       hn=(beat(46, 0), beat(26, 0), "0:0 .14:0 .2:40 .28:-10 .86:-10 .96:0"), hf=(beat(28, 1), beat(28, 1), "0:0 .14:0 .2:40 .28:-10 .86:-10 .96:0"), **open_fans("0:0 .16:0 .28:.4 .84:.4 1.0:0 1.3:0"),
       **tails(".12:stesa .24:piede .84:piede .94:giu 1.02:dietro 1.16:disegno", ".12:a_ampia .24:a_piede^360 .82:a_piede^360 .92:a_ampia 1.04:a_ampia 1.18:disegno", ".12:b_giu .24:b_piede .82:b_piede .92:b_giu 1.04:b_dietro 1.18:disegno", 0.0))
    # Incita: due pacche sulla coscia, ciaf ciaf, e il braccio scatta avanti con le code: su, tocca a voi.
    do("incita", x=".1:-4 .5:-6 .6:18 .95:16 1.24:0", y=".12:-8 .22:-4 .3:-10 .4:-5 .5:-14 .6:6 .95:4 1.24:0", rear=".12:0 .5:10 .6:-14 .95:-12 1.24:0", chest_giro=".5:-6 .6:10 .95:8 1.24:0", head=".14:14 .24:6 .32:14 .5:-8 .6:-6 .74:-12 .86:-4 .98:-10 1.24:0", ears=".2:-14 .32:-14 .6:26 .8:10 1.24:0", arn1=".06:0 .12:-66 .2:-40 .28:-68 .36:-44 .5:30 .6:-172 .95:-168 1.2:0", arn2=".12:-20 .2:-50 .28:-16 .5:0 .6:14 .95:14 1.2:0", arf1=".5:20 .62:-30 .95:-30 1.2:0",
       hn=("0:0 .52:0 .6:0", "0:0", "0:0"), hf=("0:0 .5:0 .56:14 .62:26 .98:26 1.08:12 1.18:0", "0:0 .5:0 .56:18 .62:0 .98:0 1.08:14 1.18:0", "0:0"), **open_fans("0:0 .1:0 .14:.3 .22:.05 .3:.3 .4:0 1.5:0", "0:0 .56:0 .64:.6 .86:.15 1.1:0 1.5:0"),
       **tails(".14:dietro .3:su .5:stesa .6:avanti .95:avanti 1.26:disegno", ".14:a_ampia .3:a_su .5:a_giu .62:a_avanti .78:a_avanti^10 .95:a_avanti 1.28:disegno", ".14:b_ampia .3:b_su .5:b_giu .62:b_avanti .78:b_avanti^10 .95:b_avanti 1.28:disegno", 0.008))
    # Colpito: piegato in due, i piedi arano la sabbia all'indietro, le code si piantano e lo fermano. Poi si pulisce il muso.
    do("colpito", 0.95, x=".05:-14 .2:-52 .34:-56 .5:-44 .7:-10 .84:0", y=".05:6 .14:-20 .3:-26 .5:-12 .7:2 .84:0", dive=".04:0 .1:28 .3:30 .5:8 .66:-4 .8:0", hips_giro=".08:-16 .3:-14 .5:0", chest_giro=".05:14 .3:12 .5:0", squash=".06:-.08 .2:.14 .4:.1 .6:0", head=".04:-40 .12:26 .3:30 .46:0 .56:-14 .72:0", ears=".05:40 .2:-36 .4:-20 .6:10 .8:0", lid=".03:1 .3:1 .38:.4 .5:0", arn1=".05:-60 .16:-110 .34:-100 .5:-150 .62:-150 .8:0", arn2=".16:-40 .4:-40 .5:-10 .56:-60 .62:-10 .8:0", arf1=".05:-60 .16:10 .4:10 .6:0",
       hn=(".04:0 .2:-44 .34:-48 .52:-48 .62:-20 .74:0", ".52:0 .62:16 .74:0", ".04:0 .1:-12 .3:-10 .4:0"), hf=(".04:0 .2:-34 .34:-38 .6:-38 .7:-16 .82:0", ".6:0 .7:14 .82:0", ".04:0 .1:-12 .3:-10 .4:0"), **open_fans("0:0 .04:0 .1:.5 .3:.4 .5:0 .95:0"),
       **tails(".06:avanti .16:stesa .34:stesa .52:dietro .7:su .86:disegno", ".06:a_avanti .16:a_giu .34:a_giu .52:a_dietro .7:a_ampia .88:disegno", ".06:b_avanti .16:b_giu .34:b_giu .52:b_dietro .7:b_ampia .88:disegno", 0.006))
    # Schiva: si piega all'indietro sulle ginocchia, il colpo gli passa sopra i baffi; e torna su.
    do("schiva", x=".05:4 .14:-20 .3:-22 .42:4 .52:0", y=".05:-4 .14:-44 .3:-46 .42:-4 .52:0", rear=".05:-4 .14:52 .3:54 .42:-6 .52:0", chest_giro=".14:-18 .3:-18 .44:0", head=".05:4 .14:-6 .3:-8 .42:10 .53:0", ears=".05:0 .14:-30 .3:-20 .44:14 .54:0", arn1=".06:0 .15:40 .3:44 .44:0", arf1=".06:0 .15:-90 .3:-100 .44:0", whisk_up=".12:14 .3:-10 .5:0", squash=".14:.08 .3:.08 .44:-.04 .53:0", hn=("0:0", "0:0", "0:0"), hf=("0:0", "0:0", "0:0 .14:-8 .3:-8 .42:0"), **open_fans("0:0 .05:0 .14:.25 .3:.2 .44:0 .55:0"),
       **tails(".06:dietro .14:stesa .3:stesa .42:dietro .54:disegno", ".06:a_dietro .14:a_giu .3:a_giu .42:a_ampia .54:disegno", ".06:b_dietro .14:b_giu .3:b_giu .42:b_ampia .54:disegno", 0.0))
    # Balza indietro: salto mortale all'indietro, raccolto, e giu' in guardia.
    do("balza", x="0:0 .08:8 .24:-10 .42:-6 .62:0", y="0:0 .08:-26 .16:40 .25:66 .33:44 .42:-26 .54:4 .64:0", roll="0:0 .1:0 .17:-60 .25:-190 .33:-310 .41:-364 .48:-360 .7:-360", tumble="0:0 .1:0 .14:1 .36:1 .41:0", back="0:0 .1:0 .14:1 .36:1 .41:0", squash="0:0 .08:.14 .17:-.1 .26:.12 .42:.16 .54:-.04 .64:0", head="0:0 .08:12 .16:-30 .28:20 .42:10 .56:-4 .66:0", ears="0:0 .1:-20 .25:-30 .44:-14 .6:0", arn1="0:0 .08:20 .18:-140 .3:-90 .44:20 .62:0", arf1="0:0 .08:20 .18:-90 .3:-20 .44:20 .62:0",
       hn=("0:0 .12:0 .2:-4 .28:10 .38:0", "0:0 .12:0 .2:0 .28:30 .36:10 .41:0", "0:0 .1:0 .15:40 .26:30 .36:-10 .42:0"), hf=("0:0 .12:0 .2:-12 .28:-10 .38:0", "0:0 .12:0 .2:0 .28:26 .36:10 .41:0", "0:0 .1:0 .15:40 .26:30 .36:-10 .42:0"), **open_fans("0:0 .1:0 .2:.4 .32:.3 .43:.6 .56:.1 .7:0"),
       **tails("0:disegno .08:stesa .16:giu .25:su .36:avanti .44:dietro .58:disegno", "0:disegno .08:a_giu .16:a_giu .25:a_ampia .36:a_su .45:a_ampia .6:disegno", "0:disegno .08:b_giu .16:b_giu .25:b_ampia .36:b_su .45:b_ampia .6:disegno", 0.004))
    # Cade: un ginocchio, prova a reggersi... e va giu' lungo, di faccia. Le code restano su un istante e gli cascano addosso.
    do("cade", x=".1:-6 .24:-4 .36:4 .5:26 .6:34 1.0:34", y=".08:6 .22:-44 .36:-40 .5:-60 .6:-86 .66:-80 .72:-86 1.0:-86", rear=".08:10 .22:4 .34:8 .46:0", roll=".34:0 .46:18 .58:52 .66:46 .72:50 1.0:50", chest_giro=".1:-10 .22:12 .34:4 .5:0 .6:-8 1.0:-8", hips_giro=".5:0 .6:4 1.0:4", squash=".22:.1 .4:0 .6:.12 .68:0 .74:.04 1.0:.04", head=".06:-24 .22:22 .34:-6 .46:-4 .6:-50 .66:-36 .74:-43 1.0:-43", ears=".08:26 .22:-24 .4:10 .6:-30 .74:-6 1.0:-6", lid=".04:.8 .14:.3 .3:.7 .4:.5 .5:1 1.0:1", whisk_up=".5:0 .62:-16 .76:0 1.0:0",
       arn1=".08:-40 .22:-86 .36:-90 .5:-140 .6:-190 1.0:-190", arn2=".22:-10 .5:0 .6:10 1.0:10", arf1=".08:-40 .22:40 .4:20 .52:-60 .62:-78 1.0:-78", arf2=".5:0 .62:-30 1.0:-30",
       hn=(".08:0 .2:-20 .36:-22 .5:-46 .62:-74 1.0:-74", ".08:0 .2:4 .36:4 .5:40 .62:36 .67:42 .73:35 1.0:35", ".08:0 .2:44 .36:50 .5:110 .62:160 1.0:162"), hf=(".08:0 .16:14 .22:10 .4:10 .52:-60 .66:-126 1.0:-126", ".08:0 .15:12 .22:0 .4:0 .52:30 .66:22 .72:28 .78:22 1.0:22", ".08:0 .22:0 .4:10 .54:100 .66:156 1.0:158"), **side("0:0 .4:0 .58:1 1.0:1"), **open_fans("0:0 .1:.2 .2:.3 .34:0 .5:-.9 1.0:-.9"),
       **tails(".08:su .22:dietro .36:su .5:su .62:dritta .78:addosso^10 .86:addosso 1.0:addosso", ".08:a_ampia .22:a_dietro .36:a_su .5:a_su .62:a_dritta .7:a_su^20 .82:a_addosso^-16 .88:a_addosso .92:a_addosso^-6 .97:a_addosso 1.0:a_addosso", ".08:b_ampia .22:b_dietro .36:b_su .5:b_su .62:b_dritta .74:b_su^20 .86:b_addosso^-16 .92:b_addosso .96:b_addosso^-4 1.0:b_addosso", 0.0))
    # Si rialza: le code gli scivolano di dosso, punta le mani, un ginocchio, e su: scrolla i ventagli e si rimette in guardia.
    rise(h, "si_rialza", 1.6, (0.42, 0.68), {"trunk": ".2:- .4:su .7:dietro .96:su 1.2:disegno", "ta": ".16:- .34:a_su .7:a_dietro .98:a_ampia 1.24:disegno", "tb": ".2:- .4:b_su .7:b_dietro .98:b_ampia 1.24:disegno"}, y=".42:0 .56:0 .72:-14 .86:-20 1.02:4 1.2:0", rear=".42:0 .56:16 .72:10 .9:-6 1.06:0", head=".28:0 .36:-12 .46:4 .6:-20 .8:14 .96:-14 1.04:10 1.12:-8 1.24:0", ears=".6:0 .9:-24 1.0:20 1.08:-20 1.2:0", lid=".3:0 .38:-.6 .46:-.4 .54:-1 .6:0 .9:0", squash=".56:-.04 .86:.12 1.02:-.05 1.18:0",
         hn=("0:0 .6:0 .74:6 .9:0", "0:0 .5:0 .6:20 .72:0", "0:0 .5:0 .62:10 .8:0"), hf=("0:0 .5:0 .66:20 .9:0", "0:0 .5:0 .62:18 .74:0", "0:0 .5:0 .62:10 .78:0"), **open_fans("0:-.9 .46:-.9 .66:0 .9:0 1.0:.5 1.06:.1 1.14:.4 1.26:0 1.6:0"))
    # Stanco: mani sulle ginocchia, schiena curva, soffia forte; le code per terra.
    do("stanco", 2.4, loop=True, x="0:-4 2.4:-4", y=[wave(3.0, 0.0, 4), "0:-22 1.1:-24 1.3:-34 1.6:-20 2.4:-22"], dive=[wave(2.0, 0.1, 4), "0:12 1.1:14 1.3:22 1.6:8 2.4:12"], chest_giro=wave(3.0, 0.25, 4, 6.0), chest_lungo=wave(0.05, 0.0, 4), head=["0:10 1.1:18 1.3:28 1.6:-12 1.9:4 2.4:10", wave(3.0, 0.4, 4)], ears="0:-24 1.3:-34 1.6:-10 2.4:-24", lid="0:.5 1.1:.7 1.3:1 1.5:.3 1.9:.4 2.4:.5", whisk_up=wave(3.0, 0.3, 4, -30.0), whisk_low=wave(3.0, 0.4, 4, -20.0),
       arn1=wave(4.0, 0.1, 4, -76.0), arn2=wave(3.0, 0.2, 4, -34.0), arf1=wave(4.0, 0.2, 4, 20.0), arf2=wave(3.0, 0.3, 4, -10.0), hn=("0:0 2.4:0", 0.0, 0.0), hf=("0:0 2.4:0", 0.0, 0.0), fan_near_lungo=-0.14, fan_near_largo=-0.1, fan_far_lungo=-0.14, fan_far_largo=-0.1, **loops(h, 2.4, "stesa", "a_giu", "b_giu", (1.0, 3.0), 1))
    # Ha paura: guardia chiusa, i pugni davanti al muso, un piede gia' indietro; le code gli fanno da tetto. Trema ma non scappa.
    do("teme", 1.7, loop=True, x=[shiver(1.2, 25), "0:-20 .7:-20 .8:-26 1.1:-24 1.7:-20"], y=["0:-32 .7:-32 .78:-42 1.1:-34 1.7:-32"], rear="0:10 .7:10 .8:16 1.1:12 1.7:10", chest_giro=[shiver(1.0, 25, 0.3), "0:8 1.7:8"], head=["0:14 .4:10 .7:12 .78:26 1.1:16 1.7:14", shiver(1.4, 25)], ears=["0:-30 .78:-44 1.1:-34 1.7:-30", shiver(3.0, 25)], lid="0:.2 .7:.2 .76:1 .92:1 1.0:.3 1.7:.2", squash="0:.06 .78:.12 1.1:.08 1.7:.06",
       arn1=[shiver(2.5, 25), -176.0], arn2=[shiver(2.5, 25, 0.4), -74.0], arf1=[shiver(2.5, 25, 0.2), -44.0], arf2=[shiver(2.5, 25, 0.6), -64.0], hn=(-26.0, 0.0, 14.0), hf=(-4.0, 0.0, 0.0), fan_near_lungo=0.18, fan_near_largo=0.22, fan_far_lungo=0.18, fan_far_largo=0.22, **loops(h, 1.7, "avanti", "a_scudo", "b_scudo", (1.0, 1.6), 12, (0.0, 0.2, 0.5)))
    # Pronto: saltella come un pugile, un piede e l'altro, i pugni su, un gancio a vuoto.
    do("pronto", 0.96, loop=True, y=["0:-26 .12:-8 .24:-26 .36:-8 .48:-26 .6:-8 .72:-26 .84:-8 .96:-26"], x=wave(12.0, 0.0, 1, 4.0), dive=wave(3.0, 0.25, 2, 3.0), chest_giro=wave(7.0, 0.1, 1), head=wave(4.0, 0.3, 2, -4.0), ears=wave(8.0, 0.1, 2), arn1="0:-150 .24:-140 .5:-146 .58:-190 .68:-150 .96:-150", arn2="0:-66 .5:-70 .58:-6 .68:-66 .96:-66", arf1=wave(14.0, 0.2, 2, -44.0), arf2=wave(10.0, 0.4, 2, -40.0),
       hn=(wave(4.0, 0.0, 2), skip(0.96, 0.0), wave(6.0, 0.2, 2, 6.0)), hf=(wave(4.0, 0.0, 2), skip(0.96, 0.5), wave(6.0, 0.2, 2, 6.0)), fan_near_lungo=wave(0.1, 0.0, 4, 0.05), fan_far_lungo=wave(0.1, 0.5, 4, 0.05), **loops(h, 0.96, "disegno", "disegno", "disegno", (6.0, 12.0), 2, (0.0, 0.2, 0.55)))
    # Contento: salta e tira una forbice per aria, un calcio di qua e uno di la'.
    do("esulta", y=".07:-24 .18:46 .27:58 .35:36 .44:-20 .54:4 .64:0", rear=".07:-6 .18:14 .27:-6 .36:8 .46:0", squash=".07:.12 .18:-.1 .3:0 .45:.14 .58:0", head=".07:12 .18:-24 .3:-14 .45:10 .58:0", ears=".07:-20 .2:24 .34:-14 .5:0", back=".08:0 .13:1 .37:1 .42:0", lid=".12:0 .18:.9 .34:.9 .4:0", arn1=".07:10 .18:-170 .34:-160 .48:0", arn2=".18:30 .34:30 .48:0", arf1=".07:10 .18:-90 .34:-100 .48:0",
       fan_near_giro=".1:0 .17:40 .23:30 .3:0", hn=("0:0 .1:0 .17:122 .21:116 .29:-54 .33:-46 .42:0", "0:0 .1:0 .17:64 .21:58 .29:22 .35:10 .42:0", "0:0 .09:0 .17:6 .21:6 .29:60 .36:10 .42:0"), hf=("0:0 .1:0 .17:-70 .21:-64 .29:38 .33:34 .42:0", "0:0 .1:0 .17:18 .21:22 .29:60 .33:52 .42:0", "0:0 .09:0 .17:60 .21:50 .29:0 .36:0 .42:0"), **open_fans("0:0 .1:0 .18:.7 .26:.2 .4:0 .66:0", "0:0 .1:0 .22:.1 .3:.7 .4:0 .66:0"),
       **tails(".07:stesa .18:su .34:su .46:dietro .6:disegno", ".07:a_giu .18:a_ampia .28:a_su .36:a_ampia .47:a_dietro .61:disegno", ".07:b_giu .18:b_ampia .28:b_su .36:b_ampia .47:b_dietro .61:disegno", 0.004))
    # Vinto: un piede sul nemico che non c'e' piu', petto in fuori, i pugni sui fianchi, e le due code che si incrociano in alto come spade.
    do("trionfa", x=".08:-6 .2:6 .3:10 .88:10 1.04:0", y=".08:-20 .18:30 .28:10 .34:14 .86:14 .96:-6 1.06:0", rear=".08:-6 .2:14 .34:16 .86:16 1.0:0", chest_giro=".2:-4 .34:-10 .86:-10 1.0:0", squash=".08:.12 .18:-.1 .3:.06 .4:-.03 .86:-.03 1.0:0", head=".08:14 .2:-10 .34:-26 .5:-18 .62:-28 .74:-18 .86:-24 1.02:0", ears=".08:-20 .2:20 .34:-6 .5:12 .64:-6 .86:8 1.02:0", lid=".3:0 .36:.8 .82:.8 .9:0", arn1=".08:0 .2:-120 .32:-56 .86:-56 1.02:0", arn2=".2:0 .32:-86 .86:-86 1.02:0", arf1=".08:0 .2:-60 .32:30 .86:30 1.02:0", arf2=".32:50 .86:50 1.02:0",
       hn=("0:0 .1:0 .2:8 .3:0", "0:0 .1:0 .2:22 .3:6 .86:6 .96:0", "0:0 .1:0 .2:30 .3:12 .86:12 .96:0"), hf=("0:0 .1:0 .2:30 .3:28 .86:28 .98:0", "0:0 .1:0 .2:52 .3:34 .86:34 .92:36 1.0:0", "0:0 .1:0 .2:20 .3:-6 .86:-6 1.0:0"), **open_fans("0:0 .1:0 .2:.4 .3:.7 .46:.3 .84:.3 1.0:0 1.12:0"),
       **tails(".08:stesa .2:su .3:dritta .86:dritta 1.0:su 1.12:disegno", ".08:a_giu .2:a_ampia .32:a_croce^-10 .4:a_croce .86:a_croce 1.0:a_ampia 1.12:disegno", ".08:b_giu .2:b_ampia .32:b_croce^10 .4:b_croce .86:b_croce 1.0:b_ampia 1.12:disegno", 0.0))
    # Sussulta: mezzo passo indietro e la guardia e' gia' su; le code si drizzano, i ventagli si aprono. Falso allarme.
    do("sussulta", x=".05:0 .12:-24 .28:-24 .44:-6 .54:0", y=".05:6 .12:12 .2:-18 .3:-16 .44:0", rear=".05:0 .12:14 .28:8 .44:0", chest_giro=".12:6 .3:6 .46:0", squash=".06:-.06 .12:-.08 .2:.1 .34:0", head=".04:-20 .12:-10 .2:10 .34:4 .48:0", ears=".05:30 .16:24 .32:0", arn1=".05:0 .13:-160 .32:-160 .5:0", arn2=".05:0 .13:-70 .32:-70 .5:0", arf1=".05:0 .13:-60 .32:-60 .5:0", arf2=".05:0 .13:-50 .32:-50 .5:0",
       hn=("0:0 .05:0 .14:-34 .32:-34 .42:-14 .5:0", "0:0 .05:0 .1:18 .16:0 .32:0 .41:12 .5:0", "0:0 .05:0 .1:20 .16:8 .34:8 .5:0"), hf=("0:0 .06:0 .15:-16 .36:-16 .54:0", "0:0 .06:0 .11:14 .17:0 .37:0 .45:10 .54:0", "0:0"), **open_fans("0:0 .05:0 .12:.8 .28:.55 .44:0 .6:0"),
       **tails(".06:dietro .13:dritta .3:dritta .44:su .56:disegno", ".06:a_dietro .13:a_dritta .3:a_dritta .44:a_su .57:disegno", ".06:b_dietro .13:b_dritta .3:b_dritta .44:b_su .57:disegno", 0.0, [(0.12, 0.34, 8.0, 10.0)]))
    made = h.finish(edge)
    still(made, bones)
    effects(made, bones, sizes)
    made["teme"]["slow"] = (0.6, [row[0] for row in bones])     # si rannicchia tutto: ci arriva piano, code comprese
    return made


def slide(track):
    """Il piede lontano quando corre di profilo: accanto a quello vicino."""
    x, y, g = track
    return x - 74.0, y, g


def skip(s, late):
    """Un saltellino per giro, su quattro tempi: prima un piede e poi l'altro."""
    return lambda p: 16.0 * max(0.0, np.sin(TAU * (2 * p + late)))


def effects(made, bones, sizes):
    # La falce: compare col tallone che scende, resta un attimo, si assottiglia e sparisce.
    put(made["morde"], bones, "arc", sizes["arc"], (0.44, 0.74), "0:62 .4:66 .47:56 .74:20", "0:140 .4:150 .47:136 .74:146", "0:-60 .44:-50 .485:0 .74:8", "0:.7 .44:.75 .485:1.05 .6:1.1 .74:1.12", None)
    # L'imbuto lo segue mentre scende e si schiaccia a terra; al suo posto la sabbia schizza ai lati.
    fall = made["piomba"]
    put(fall, bones, "drill", sizes["drill"], (0.555, 0.7), "0:74 .66:74 .7:104", "0:92 .55:96 .6:48 .64:16 .68:0 .72:0", 0.0, "0:.7 .55:.7 .61:1.3 .68:1.5 .72:1.7", "0:.8 .55:.8 .61:1.3 .68:1.2 .72:.5")
    put(fall, bones, "crown", sizes["crown"], (0.7, 1.08), "0:100", 1.0, 0.0, "0:.6 .7:.7 .78:1.35 .9:1.6 1.08:1.75", "0:.3 .7:.4 .77:1.4 .86:1.1 .96:.5 1.08:.06")
    # Il mulinello parte dal piede e va, sempre piu' grande.
    put(made["soffia"], bones, "whirl", sizes["whirl"], (0.345, 0.8), "0:0 .345:-54 .5:-124 .66:-190 .8:-244", "0:140 .345:140 .5:120 .8:96", 0.0, "0:.4 .345:.45 .46:1.0 .62:1.35 .74:1.4 .8:.7")
    # La riga: un'onda bassa e lunga che si alza dietro all'alluce, e resta.
    put(made["posa"], bones, "ridge", sizes["ridge"], (0.2, 1.15), "0:120 .2:110 .34:0 .5:-6 1.15:-6", 4.0, 0.0, "0:.3 .2:.3 .34:.7 .5:.72 .56:1.0 1.0:1.0 1.15:1.05", "0:.3 .2:.2 .34:.45 .48:.5 .55:1.25 .64:.85 .72:1 .98:1 1.15:.05")
    hidden_effects(made, ("arc", "drill", "whirl", "crown", "ridge"), bones)
    for clip in made.values():
        clip["tracks"]["mouth.via"] = np.ones(2)
    for title, spans in {"morde": ((0.4, 0.62),), "piomba": ((0.6, 0.9),), "soffia": ((0.32, 0.56),), "posa": ((0.48, 0.62),), "chiama": ((0.26, 0.86),), "incita": ((0.56, 0.72), (0.8, 0.92)), "colpito": ((0.04, 0.34),), "cade": ((0.04, 0.2), (0.44, 0.6)), "stanco": ((0.0, 1.2), (1.5, 2.4)), "esulta": ((0.13, 0.4),), "trionfa": ((0.3, 0.86),), "sussulta": ((0.05, 0.2),)}.items():
        clip = made[title]
        at = np.linspace(0, clip["seconds"], len(clip["tracks"]["body.y"]))
        clip["tracks"]["mouth.via"] = 1.0 - np.any([(at >= a) & (at <= b) for a, b in spans], 0)
