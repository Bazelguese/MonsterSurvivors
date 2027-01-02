"""Ratto canguro, stadio 2: la molla. Si comprime e scoppia: ogni gesto comincia schiacciandosi sulle cosce tonde. Le due mani in cima alla
coda fanno per conto loro: si strofinano, battono, gli coprono gli occhi, lo reggono da terra come un trampolino. Quelle davanti stanno li' a guardare."""

import numpy as np

from rig_four import TAU
from rig_hopper import hidden_effects, put, rise, shadow, still, tread
from rig_moves import wave

TRUNK = {
    "alta": "44 84 98 98",
    "dritta": "70 88 92 92",
    "dietro": "10 10 6 4",
    "giu": "-34 -24 -8 0",
    "stesa": "-18 -8 0 2",
    "avanti": "56 92 128 158",
    "sopra": "88 128 162 184",               # scavalca la testa
    "sdraiata": "20 106 162 176",            # da steso sulla schiena, gli gira attorno e gli arriva sul petto
    "occhi": "50 82 122 165",
    "piede": "-62 -80 -92 -96",              # in piedi sulla coda
    "puntello": "-20 -34 -36 -32",           # si appoggia indietro
    "gomitolo": "60 130 200 260",
}
BRANCH = {
    "a_aperta": "156 150 136 124", "b_aperta": "50 36 28 24",
    "a_chiusa": "112 98 82 72", "b_chiusa": "116 108 104 104",
    "a_vento": "176 160 120 90", "b_vento": "6 20 60 90",
    "a_dietro": "24 14 4 0", "b_dietro": "-6 -6 0 4",
    "a_terra": "6 0 -4 -8", "b_terra": "-12 -4 0 0",
    "punta": "176 180 182 184",              # indica davanti
    "chiama": "120 130 160 200",
    "giu": "200 236 258 268",                # scende davanti al muso
    "occhi": "168 200 240 270",
    "a_piede": "-104 -98 -120 -178", "b_piede": "-80 -86 -60 -6",
    "a_puntello": "-30 -24 -8 0", "b_puntello": "-44 -30 -4 0",
    "a_vittoria": "150 120 96 90", "b_vittoria": "56 72 88 92",
    "a_petto": "30 -22 -58 -80", "b_petto": "14 -10 -40 -70",
    "frusta": "70 40 10 -10",
}


def words(text, how):
    return " ".join(f"{w.split(':')[0]}:{how(float(w.split(':')[1])):.3f}" for w in text.split())


def feet(x="0:0", y="0:0", g="0:0", near=None, slim=None):
    """I due piedi insieme. near = quello vicino, se fa altro. slim = quando si mette di profilo (riga 0-1): l'anca lontana scivola dietro alla pancia
    e i piedi si affiancano."""
    shift = slim or "0:0"
    far = ([x, words(shift, lambda v: -58 * v)], [y, words(shift, lambda v: 3 * v)], g)
    return {"hn": near or (x, y, g), "hf": far, "hipf_x": words(shift, lambda v: -46 * v), "hipf_y": words(shift, lambda v: 4 * v)}


def shiver(much, times, late=0.0):
    return lambda p: much * np.sin(TAU * (times * p + late))


def hands(h, s, trunk, a, b, lag=0.012, quiver=()):
    """La coda e le sue due mani: tre righe di pose."""
    return {"trunk": (trunk, {"lag": lag}), "ta": (a, {"lag": lag, "quiver": quiver}), "tb": (b, {"lag": lag, "quiver": quiver})}


def loops(h, s, trunk, a, b, much=(4.0, 6.0), times=1, late=(0.0, 0.25, 0.45), more=((), (), ())):
    t = h.tails
    return {"trunk": t["trunk"].sway(s, trunk, much[0], times, 0.3, late[0], more[0]), "ta": t["ta"].sway(s, a, much[1], times, 0.3, late[1], more[1]), "tb": t["tb"].sway(s, b, much[1], times, 0.3, late[2], more[2])}


def clips(h, bones, edge, sizes):
    do = h.do
    rub = lambda k: (lambda p: (0.55 + 0.45 * np.sin(TAU * (6 * p + k))) * np.exp(-((p - 0.55) / 0.16) ** 4))
    # Fermo: respira come una molla che lavora; le mani della coda ogni tanto si strofinano: hanno un'idea.
    do("fermo", 4.0, loop=True, y=wave(2.0, 0.0, 4, -1.0), squash=wave(0.022, 0.5, 4), head="0:0 .6:3 1.3:-3 2.2:-2 2.5:5 3.2:4 4:0", snout_y=wave(0.8, 0.0, 8), ears="0:0 1.2:0 1.28:-14 1.4:4 1.6:0 2.9:0 2.98:12 3.14:0 4:0", lid="0:0 .9:0 .97:1 1.02:1 1.1:0 1.9:0 2.05:.45 2.9:.45 3.0:0 4:0",
       arn2=wave(5.0, 0.2, 4), arf2=wave(5.0, 0.6, 4), **loops(h, 4.0, "disegno", "disegno", "disegno", (3.0, 4.0), 2, more=((), [("a_chiusa", rub(0.0))], [("b_chiusa", rub(0.5))])))
    # Cammina: dondola pesante, un coscione per volta, e le mani della coda tengono l'equilibrio.
    s, ground, reach = 0.8, 0.62, 46.0
    do("cammina", s, loop=True, y=wave(4.0, 0.05, 2), rear=wave(4.0, 0.0, 1), hips_giro=wave(4.0, 0.25, 1), chest_giro=wave(4.0, 0.6, 1), head=wave(5.0, 0.4, 1), squash=wave(0.05, 0.3, 2), ears=wave(5.0, 0.2, 2), arn1=wave(12.0, 0.0), arf1=wave(12.0, 0.5),
       hn=tread(s, 0.0, ground, reach, 18.0, 34.0, 0.0, 22.0), hf=tread(s, 0.5, ground, reach, 18.0, 34.0, 0.0, 22.0), **loops(h, s, "disegno", "disegno", "disegno", (8.0, 12.0), 1))["stride"] = reach / ground
    # Corre: una molla sola. Giu', tutto schiacciato; su, lungo lungo; le mani della coda si aprono in cima e si chiudono sotto.
    s, ground, reach = 0.56, 0.34, 96.0
    up = lambda p: max(0.0, np.sin(TAU * (p - 0.34) / 1.32)) if 0.34 < p < 1 else 0.0
    do("corre", s, loop=True, y=["0:-6 .08:-30 .17:4 .22:12 .56:-6", lambda p: 46 * up(p)], x=wave(5.0, 0.15), rear="0:-4 .08:-12 .18:22 .34:8 .56:-4", squash="0:.04 .08:.3 .18:-.2 .34:-.04 .56:.04", ham_near_lungo="0:0 .08:-.22 .18:.12 .3:0 .56:0", ham_near_largo="0:0 .08:.14 .18:-.05 .3:0 .56:0", hips_giro="0:0 .08:12 .18:-14 .36:8 .56:0", head="0:4 .08:16 .18:-20 .34:-2 .56:4", ears="0:0 .08:-26 .2:28 .36:-10 .56:0",
       arn1="0:0 .08:20 .2:-50 .36:-10 .56:0", arf1="0:0 .08:16 .2:-40 .36:-10 .56:0", hipf_x=-46.0, hipf_y=4.0, hn=tread(s, 0.0, ground, reach, 46.0, 62.0, -8.0, 60.0), hf=slide(tread(s, 0.03, ground, reach, 48.0, 62.0, -8.0, 60.0)),
       trunk=h.tails["trunk"].go(s, "0:dietro*.4+disegno*.6 .08:disegno .2:giu*.4+dietro*.6 .36:alta .56:dietro*.4+disegno*.6"), ta=h.tails["ta"].go(s, "0:a_aperta .08:a_chiusa .2:a_dietro*.6+disegno*.4 .36:a_vento .56:a_aperta"), tb=h.tails["tb"].go(s, "0:b_aperta .08:b_chiusa .2:b_dietro*.6+disegno*.4 .36:b_vento .56:b_aperta"))["stride"] = reach / ground
    # Galoppa: basso e lunghissimo, un colpo di molla dietro l'altro, la coda tesa dietro come una fionda.
    s, ground, reach = 0.34, 0.24, 90.0
    do("galoppa", s, loop=True, y="0:-4 .04:-16 .09:-4 .18:30 .28:14 .34:-4", x=wave(6.0, 0.2), rear="0:-10 .04:-14 .1:6 .2:-4 .34:-10", squash="0:.08 .04:.18 .1:-.14 .22:-.04 .34:.08", hips_giro="0:14 .05:8 .11:-20 .22:-4 .34:14", chest_giro="0:-6 .1:10 .22:0 .34:-6", head="0:4 .05:10 .11:-14 .22:0 .34:4", ears=wave(10.0, 0.2, 1, -26.0), arn1=wave(20.0, 0.1, 1, -26.0), arf1=wave(20.0, 0.2, 1, -26.0), hipf_x=-46.0, hipf_y=4.0,
       hn=tread(s, 0.0, ground, reach, 44.0, 62.0, 0.0, 70.0), hf=slide(tread(s, 0.05, ground, reach, 46.0, 62.0, 0.0, 70.0)), **loops(h, s, "dietro", "a_dietro", "b_dietro", (10.0, 12.0), 1, (0.0, 0.3, 0.35)))["stride"] = reach / ground
    # Colpisce: si schiaccia, punta a terra le due mani della coda e si lancia: calcio a piedi uniti, tutto disteso, appeso al suo trampolino.
    do("morde", x=".1:-8 .2:-24 .34:-30 .4:0 .46:26 .58:24 .7:6 .84:0", y=".1:-14 .22:-22 .34:-28 .4:18 .46:40 .56:38 .66:14 .74:-22 .84:6 .96:-4 1.06:0", rear=".1:-8 .24:6 .34:4 .4:34 .46:52 .57:50 .7:14 .78:-8 .92:0", hips_giro=".34:0 .42:-14 .47:-20 .58:-14 .72:6 .86:0", squash=".1:.12 .22:.2 .34:.32 .41:-.2 .47:-.1 .58:-.06 .74:.26 .86:-.08 1.0:0", ham_near_lungo=".34:-.12 .42:.2 .58:.1 .72:-.1 .86:0",
       head=".1:8 .24:16 .34:20 .42:-14 .47:6 .58:8 .74:16 .9:0", ears=".12:-16 .34:-34 .44:36 .58:16 .74:-24 .92:0", arn1=".2:0 .34:20 .46:-70 .58:-60 .72:20 .9:0", arf1=".2:0 .34:16 .46:-60 .58:-50 .72:16 .9:0", lid=".2:0 .34:.45 .5:.45 .64:0",
       **feet("0:0 .34:0 .4:50 .46:128 .57:124 .66:40 .74:0", "0:0 .34:0 .4:44 .46:88 .57:84 .66:32 .74:0", "0:0 .34:0 .38:30 .43:-40 .46:-52 .57:-48 .66:-20 .74:0", slim="0:0 .22:0 .34:.5 .44:1 .6:1 .74:0 1.15:0"),
       **hands(h, 1.15, ".12:dietro .22:stesa .34:stesa .42:puntello .58:puntello .72:dietro .84:alta .98:disegno", ".12:a_aperta .22:a_terra .34:a_terra .42:a_puntello .58:a_puntello .72:a_dietro .84:a_vento .98:disegno", ".12:b_aperta .22:b_terra .34:b_terra .42:b_puntello .58:b_puntello .72:b_dietro .84:b_vento .98:disegno", 0.006))
    # Piomba: palla di molla. Si carica, schizza su, in cima si apre come un ombrello, e viene giu' di sedere.
    do("piomba", x=".28:-12 .4:4 .66:6 .9:4 1.08:0", y=".12:-18 .28:-36 .36:34 .48:104 .54:106 .6:80 .68:-20 .76:-30 .86:16 .96:-14 1.08:4 1.2:0", rear=".28:-8 .38:20 .52:10 .64:30 .72:26 .86:8 1.0:0", squash=".12:.18 .28:.38 .36:-.24 .5:0 .62:-.12 .71:.42 .8:.24 .88:-.14 .98:.12 1.1:-.03 1.22:0", ham_near_lungo=".28:-.24 .36:.18 .5:0 .72:-.26 .88:.12 1.0:0", ham_near_largo=".28:.16 .4:0 .72:.18 .88:0",
       head=".28:22 .37:-18 .5:12 .62:16 .71:26 .86:-14 1.0:8 1.14:0", ears=".28:-34 .4:-30 .54:34 .66:36 .74:-34 .9:14 1.06:0", arn1=".28:20 .4:-20 .54:-80 .66:-90 .74:30 .92:0", arf1=".28:16 .4:-20 .54:-70 .66:-80 .74:24 .92:0", back=".3:0 .37:1 .62:1 .69:0", lid=".2:0 .28:.6 .36:0 .66:0 .7:1 .78:1 .86:0",
       **feet("0:0 .3:0 .38:-10 .5:14 .62:34 .7:26 .84:18 .94:0", "0:0 .32:0 .38:-4 .5:18 .62:26 .7:16 .78:6 .86:12 .94:0", "0:0 .3:0 .35:50 .44:60 .54:10 .64:-40 .72:-46 .8:-20 .9:0"),
       **hands(h, 1.4, ".14:gomitolo*.4+alta*.6 .28:gomitolo .36:giu .46:alta .54:dritta .64:dritta .72:giu .82:dietro .94:alta 1.1:disegno", ".14:a_chiusa .28:a_chiusa .37:a_terra .46:a_aperta .52:a_vento .64:a_vento .74:a_dietro .88:a_vento 1.1:disegno", ".14:b_chiusa .28:b_chiusa .37:b_terra .46:b_aperta .52:b_vento .64:b_vento .74:b_dietro .88:b_vento 1.1:disegno", 0.008))
    # Soffia: tum tum tum, il piede vicino rulla; poi su, e giu' con tutti e due: davanti esplode una colonna di sabbia.
    do("soffia", x=".2:-6 .27:0 .34:10 .6:8 .8:0", y=".05:3 .09:-3 .13:3 .17:-3 .21:6 .27:44 .3:34 .345:-24 .42:-14 .5:-20 .66:-6 .8:0", rear=".2:6 .27:16 .345:-16 .5:-12 .7:0", squash=".05:0 .09:.06 .13:0 .17:.06 .21:.02 .27:-.2 .345:.34 .44:.16 .54:.2 .7:-.05 .84:0", ham_near_lungo=".22:0 .28:.12 .35:-.2 .5:-.1 .7:0", head=".05:-4 .09:6 .13:-4 .17:6 .27:-22 .345:22 .5:12 .64:-6 .84:0", ears=".2:0 .28:-30 .36:30 .5:-16 .7:0", lid=".22:0 .33:.8 .42:.2 .56:0",
       arn1=".2:0 .27:-60 .345:20 .6:0", arf1=".2:0 .27:-50 .345:16 .6:0", **feet("0:0 .2:0 .27:4 .345:14 .7:14 .82:0", "0:0 .21:0 .27:40 .31:34 .345:0 .7:0 .76:10 .82:0", "0:0 .2:0 .25:26 .31:-24 .345:0", near=("0:0 .2:0 .27:4 .345:14 .7:14 .82:0", "0:0 .02:0 .055:22 .085:0 .105:0 .14:22 .165:0 .185:0 .215:22 .27:42 .31:34 .345:0 .7:0 .76:10 .82:0", "0:0 .055:-26 .085:0 .1:0 .14:-26 .165:0 .185:0 .215:-20 .25:26 .31:-24 .345:0")),
       **hands(h, 1.15, ".2:alta .28:dritta .345:giu .46:dietro .62:alta .84:disegno", ".08:a_aperta .16:a_chiusa .28:a_vento .35:a_terra .46:a_dietro .62:a_vittoria .86:disegno", ".08:b_aperta .16:b_chiusa .28:b_vento .35:b_terra .46:b_dietro .62:b_vittoria .86:disegno", 0.006))
    # Posa: lui sta seduto a guardare: le mani della coda gli passano sopra la testa e battono la sabbia, una alla volta. Fatto.
    do("posa", y=".1:-6 .3:-10 .8:-8 .95:0", x=".2:-14 .75:-14 .95:0", rear=".14:0 .28:10 .7:12 .92:0", squash=".12:.06 .3:.08 .75:.06 .92:0", head=".16:-8 .28:10 .36:16 .46:12 .54:18 .64:12 .76:-10 .92:0", lid=".3:0 .34:.7 .4:.2 .44:.7 .5:.2 .54:.7 .6:.2 .8:0", ears=".2:-12 .34:14 .46:-6 .56:12 .8:0", arn1=".2:0 .3:24 .74:24 .9:0", arf1=".2:0 .3:20 .74:20 .9:0",
       **hands(h, 1.15, ".12:alta .24:sopra .72:sopra .86:alta .98:disegno", ".12:a_aperta .24:giu^-34 .33:giu .38:giu^-34 .44:giu^-34 .53:giu .58:giu^-30 .66:giu .74:giu^-40 .86:a_vittoria 1.0:disegno", ".12:b_aperta .24:giu^-40 .33:giu^-34 .43:giu^6 .48:giu^-34 .54:giu^-34 .62:giu^6 .74:giu^-44 .86:b_vittoria 1.0:disegno", 0.0))
    # Chiama: rulla coi piedi, uno e l'altro, e le mani della coda battono il tempo lassu'.
    clap = lambda one, two: " ".join(f"{0.24 + 0.1 * k:.2f}:{one if k % 2 == 0 else two}" for k in range(7))
    tap = lambda k0: " ".join(f"{0.24 + 0.1 * k + d:.3f}:{v}" for k in range(k0, 6, 2) for d, v in ((0.0, 0), (0.05, 24), (0.1, 0)))
    tip = lambda k0: " ".join(f"{0.24 + 0.1 * k + d:.3f}:{v}" for k in range(k0, 6, 2) for d, v in ((0.0, 0), (0.05, -24), (0.1, 0)))
    do("chiama", y=[".12:-14 .24:6 .86:4 1.0:-6 1.12:0", ".24~.86:0:4:.05"], rear=".12:-6 .26:22 .86:22 1.02:0", squash=".12:.18 .24:-.08 .86:-.06 1.0:.08 1.12:0", head=[".12:10 .26:-26 .86:-26 1.04:0", ".26~.86:0:6:.1"], ears=[".12:-20 .28:14 .86:14 1.04:0", ".26~.86:0:10:.1"], arn1=".14:0 .26:-50 .36:-20 .46:-50 .56:-20 .66:-50 .76:-20 .86:-50 1.0:0", arf1=".14:0 .26:-20 .36:-50 .46:-20 .56:-50 .66:-20 .76:-50 .86:-20 1.0:0", lid=".2:0 .28:1 .8:1 .88:0",
       hn=("0:0", "0:0 " + tap(0) + " .9:0", "0:0 " + tip(0) + " .9:0"), hf=("0:0", "0:0 " + tap(1) + " .9:0", "0:0 " + tip(1) + " .9:0"),
       **hands(h, 1.3, ".12:dietro .24:dritta .86:dritta 1.0:alta 1.12:disegno", ".12:a_dietro " + clap("a_aperta", "a_chiusa") + " 1.0:a_vento 1.14:disegno", ".12:b_dietro " + clap("b_aperta", "b_chiusa") + " 1.0:b_vento 1.14:disegno", 0.0))
    # Incita: una mano della coda indica il nemico, l'altra fa "forza, venite"; lui annuisce a ogni colpo.
    do("incita", x=".14:-6 .26:14 .9:14 1.2:0", y=".12:-16 .24:6 .4:-6 .55:4 .7:-6 .85:4 1.05:-4 1.2:0", rear=".12:-4 .26:8 .9:8 1.2:0", squash=".12:.18 .24:-.08 .4:.07 .55:-.05 .7:.07 .85:-.05 1.05:.04 1.2:0", head=".12:12 .24:-14 .4:8 .55:-10 .7:8 .85:-10 1.05:0", ears=".12:-20 .26:20 .4:-10 .55:14 .7:-10 .85:14 1.1:0", arn1=".14:0 .26:-70 .9:-70 1.1:0", arf1=".14:0 .26:-30 .9:-30 1.1:0",
       **hands(h, 1.5, ".12:dietro .24:avanti .95:avanti 1.25:disegno", ".12:a_dietro .24:punta .4:punta^8 .55:punta^-6 .7:punta^8 .85:punta^-6 .98:punta 1.28:disegno", ".12:b_dietro .26:b_aperta .4:chiama .55:b_aperta .7:chiama .85:b_aperta .98:chiama 1.28:disegno", 0.01))
    # Colpito: schiacciato come una frittella; poi la molla scatta: su, troppo, giu', un po' meno, e trema finche' si ferma.
    do("colpito", 1.0, x=".05:-10 .14:-16 .5:-10 .8:0", y=".07:-29 .15:-33 .26:40 .32:44 .43:-34 .54:14 .64:-14 .74:5 .84:0", rear=".05:16 .15:-4 .28:10 .43:-6 .56:6 .7:0", squash=".07:.42 .15:.46 .26:-.3 .33:-.18 .43:.32 .54:-.16 .64:.14 .74:-.06 .84:0", ham_near_lungo=".07:-.44 .15:-.46 .26:.22 .43:-.2 .54:.1 .64:0", ham_near_largo=".07:.2 .15:.2 .26:0 .43:.12 .54:0", head=".04:-20 .1:26 .16:22 .28:-26 .43:24 .54:-16 .64:12 .74:-6 .86:0", ears=".06:40 .16:-40 .28:-36 .4:36 .5:-30 .6:22 .74:-10 .88:0", lid=".03:1 .2:1 .26:0 .4:0 .44:1 .5:.4 .74:.4 .84:0",
       arn1=".06:-50 .16:30 .28:-90 .43:30 .56:-30 .7:0", arf1=".06:-40 .16:26 .28:-80 .43:26 .56:-26 .7:0", **feet("0:0", "0:0 .2:0 .27:26 .33:28 .42:0", "0:0 .2:0 .26:44 .34:-20 .42:0"),
       **hands(h, 1.0, ".07:giu .15:giu .27:dritta .34:dritta .44:dietro .56:alta .68:dietro*.4+disegno*.6 .82:disegno", ".07:a_terra .15:a_terra .27:a_chiusa .34:a_vento .45:a_dietro .56:a_aperta .7:a_chiusa*.5+disegno*.5 .84:disegno", ".07:b_terra .15:b_terra .27:b_chiusa .34:b_vento .45:b_dietro .56:b_aperta .7:b_chiusa*.5+disegno*.5 .84:disegno", 0.006))
    # Schiva: le mani della coda spingono da terra e lui sale su dritto; il colpo passa sotto.
    do("schiva", y=".05:-20 .13:52 .22:74 .3:62 .4:-16 .48:4 .54:0", x=".05:-2 .2:-10 .4:-4 .52:0", squash=".05:.26 .13:-.22 .24:-.02 .4:.26 .48:-.06 .54:0", rear=".12:6 .24:-6 .4:0", head=".05:10 .13:-10 .24:22 .4:12 .5:0", ears=".05:-20 .13:-30 .26:26 .4:-20 .52:0", back=".06:0 .12:1 .32:1 .38:0", arn1=".1:0 .22:-50 .4:0", arf1=".1:0 .22:-40 .4:0", **feet("0:0 .08:0 .22:14 .36:0", "0:0 .08:0 .22:16 .3:10 .38:0", "0:0 .08:0 .13:40 .24:0 .38:0"),
       **hands(h, 0.55, ".05:stesa .13:piede .24:piede .33:giu .42:dietro .54:disegno", ".05:a_aperta .13:a_piede^360 .24:a_piede^360 .34:a_aperta .44:a_aperta .54:disegno", ".05:b_terra .13:b_piede .24:b_piede .34:b_terra .44:b_aperta .54:disegno", 0.0))
    # Balza indietro: un rimbalzo solo, alto, con la coda che fa da contrappeso davanti.
    do("balza", x="0:0 .08:10 .24:-10 .42:-4 .6:0", y="0:0 .08:-28 .18:40 .26:56 .34:36 .43:-26 .54:8 .62:-3 .7:0", squash="0:0 .08:.3 .17:-.22 .28:0 .43:.32 .54:-.1 .64:0", rear="0:0 .08:-14 .2:24 .32:6 .43:-10 .56:0", head="0:0 .08:16 .2:-16 .32:12 .43:18 .56:-6 .66:0", ears="0:0 .08:-24 .2:30 .34:20 .44:-28 .58:0", ham_near_lungo="0:0 .08:-.2 .17:.18 .3:0 .43:-.2 .56:0", back="0:0 .1:0 .16:1 .35:1 .41:0", arn1="0:0 .08:16 .22:-60 .43:20 .6:0", arf1="0:0 .08:16 .22:-50 .43:20 .6:0",
       **feet("0:0 .1:0 .2:14 .3:10 .41:0", "0:0 .11:0 .2:6 .28:14 .35:6 .41:0", "0:0 .1:0 .15:46 .24:20 .34:-22 .42:0"), **hands(h, 0.7, "0:disegno .08:alta .2:avanti .32:alta .43:dietro .56:disegno", "0:disegno .08:a_chiusa .2:a_aperta .32:a_vento .44:a_terra .58:disegno", "0:disegno .08:b_chiusa .2:b_chiusa .32:b_vento .44:b_terra .58:disegno", 0.006))
    # Cade: gli cedono le molle, si siede, dondola avanti, dondola indietro... e va giu' di schiena, i piedoni per aria. Poi cadono anche quelli.
    do("cade", x=".12:-6 .28:12 .5:-24 .62:-34 1.0:-34", y=".1:-26 .2:-22 .3:-24 .5:-40 .6:-71 1.0:-71", rear=".12:10 .26:0", roll=".14:0 .28:16 .4:-20 .5:-70 .6:-138 .67:-126 .74:-134 1.0:-134", squash=".1:.24 .2:.12 .3:.18 .46:.05 .6:.14 .68:.02 .78:.08 1.0:.08", front=".3:0 .45:1 1.0:1", back=".34:0 .5:1 1.0:1", tumble=".34:0 .5:1 1.0:1", chest_giro=".4:0 .6:-10 1.0:-10",
       head=".1:18 .2:-6 .3:24 .44:10 .54:26 .61:-20 .68:4 .76:-8 1.0:-8", ears=".12:-26 .3:-34 .5:30 .62:-30 .74:0 1.0:0", lid=".08:.5 .2:.4 .3:.8 .44:.5 .56:1 1.0:1", arn1=".2:0 .4:-60 .6:-120 .7:-70 .78:-86 1.0:-86", arf1=".2:0 .4:-50 .6:-130 .72:-80 .8:-94 1.0:-94", arn2=".5:0 .7:40 1.0:40", arf2=".5:0 .7:40 1.0:40",
       hn=("0:0 .5:0 .6:-10 .74:-14 .84:-40 1.0:-40", "0:0 .5:0 .6:30 .72:24 .84:-34 .88:-28 .93:-34 1.0:-34", "0:0 .5:0 .6:-30 .74:-10 .84:56 1.0:56"), hf=("0:0 .5:0 .6:-30 .78:-34 .9:-64 1.0:-64", "0:0 .5:0 .6:30 .76:26 .88:-30 .92:-25 .97:-30 1.0:-30", "0:0 .5:0 .6:-30 .78:-6 .9:118 1.0:118"),
       **hands(h, 1.0, ".12:giu .3:alta .44:avanti .56:sopra^60 .66:sopra^30 .8:sdraiata 1.0:sdraiata", ".12:a_terra .3:a_aperta .44:a_aperta .58:a_vento .72:a_aperta^-60 .86:a_petto 1.0:a_petto", ".12:b_terra .3:b_aperta .44:b_aperta .58:b_vento .74:b_aperta^-40 .9:b_petto 1.0:b_petto", 0.004))
    # Si rialza: le mani della coda si svegliano per prime, spingono da terra, e la molla lo rimette in piedi di scatto.
    rise(h, "si_rialza", 1.5, (0.46, 0.8), {"trunk": ".22:- .5:stesa*.5+giu*.5 .66:giu .8:giu .94:alta 1.12:disegno", "ta": ".18:- .28:a_petto^30 .36:a_petto^-20 .52:a_terra .8:a_terra .96:a_vento 1.14:disegno", "tb": ".22:- .32:b_petto^30 .4:b_petto^-20 .54:b_terra .8:b_terra .96:b_vento 1.14:disegno"}, y=".46:0 .7:10 .86:-26 .98:20 1.1:-10 1.22:0", squash=".46:0 .7:-.08 .86:.28 .98:-.16 1.1:.1 1.24:0", head=".3:0 .4:-10 .5:0 .7:14 .86:18 .98:-20 1.1:10 1.24:0", ears=".6:0 .74:24 .88:-24 1.0:26 1.12:-10 1.26:0", lid=".34:0 .42:-.6 .5:-.6 .54:0 .72:-1 .8:0", ham_near_lungo=".74:0 .86:-.2 .98:.14 1.1:0")
    # Stanco: molla scarica. Sprofonda fra le cosce, le mani della coda per terra a palmo in su; ogni tanto prova a tirarsi su, e ricasca.
    do("stanco", 2.6, loop=True, y=["0:-34 1.2:-38 1.5:-24 1.72:-40 2.6:-34", wave(2.4, 0.0, 5)], x="0:-4 2.6:-4", squash=["0:.26 1.2:.3 1.5:.16 1.72:.34 2.6:.26", wave(0.03, 0.5, 5)], rear="0:-6 1.2:-8 1.5:2 1.72:-10 2.6:-6", head=["0:20 1.2:26 1.5:4 1.74:30 2.6:20", wave(2.0, 0.2, 5)], nod="0:6 1.2:9 1.5:2 1.74:10 2.6:6", ears="0:-40 1.3:-46 1.5:-20 1.76:-50 2.6:-40", lid="0:.6 1.2:.9 1.46:.2 1.74:1 2.0:.8 2.6:.6", ham_near_lungo=-0.16, ham_near_largo=0.1, ham_far_lungo=-0.14, ham_far_largo=0.08,
       arn1=wave(3.0, 0.0, 1, 14.0), arf1=wave(3.0, 0.2, 1, 12.0), hn=(12.0, 0.0, 0.0), hf=(10.0, 0.0, 0.0), **loops(h, 2.6, "stesa", "a_terra", "b_terra", (1.0, 2.5), 1))
    # Ha paura: le mani della coda gli coprono gli occhi. Una si sposta: sbircia. No no no.
    peek = lambda p: float(np.clip((p - 0.42) / 0.06, 0, 1) * np.clip((0.68 - p) / 0.04, 0, 1))
    do("teme", 1.8, loop=True, x=[shiver(1.3, 27), "0:-10 1.8:-10"], y=["0:-26 .74:-26 .84:-16 1.2:-16 1.28:-30 1.8:-26"], squash="0:.2 .74:.2 .84:.12 1.2:.12 1.28:.26 1.8:.2", rear="0:-2 .84:4 1.2:4 1.28:-4 1.8:-2", head=["0:8 .74:8 .84:0 1.2:0 1.28:12 1.8:8", shiver(1.4, 27, 0.3)], ears=["0:-40 .74:-40 .84:-16 1.2:-16 1.28:-46 1.8:-40", shiver(4.0, 27)], lid="0:1 .74:1 .84:0 1.2:0 1.28:1 1.8:1", arn1=[shiver(5.0, 27), 10.0], arf1=[shiver(5.0, 27, 0.5), 10.0],
       trunk=h.tails["trunk"].sway(1.8, "occhi", 1.2, 13), ta=h.tails["ta"].sway(1.8, "occhi", 1.6, 13, more=[("a_aperta", lambda p: 0.35 * peek(p))]), tb=h.tails["tb"].sway(1.8, "occhi", 1.6, 13, late=0.3, more=[("a_aperta", lambda p: 0.6 * peek(p))]))
    # Pronto: carica e scarica, le mani della coda si aprono e si chiudono come quelle di un lottatore.
    do("pronto", 0.9, loop=True, y="0:-16 .16:-22 .34:4 .5:-14 .62:-20 .78:2 .9:-16", x="0:6 .34:12 .5:4 .78:-2 .9:6", squash="0:.14 .16:.2 .34:-.06 .5:.12 .62:.18 .78:-.05 .9:.14", rear=wave(5.0, 0.0, 2, 2.0), head=wave(5.0, 0.2, 2, 4.0), ears=wave(10.0, 0.4, 2, -12.0), ham_near_lungo=wave(0.09, 0.6, 2), arn1=wave(12.0, 0.0, 2, -30.0), arf1=wave(12.0, 0.3, 2, -24.0), lid=0.3,
       **loops(h, 0.9, "alta", "a_aperta*.6+a_chiusa*.4", "b_aperta*.6+b_chiusa*.4", (5.0, 18.0), 2, (0.0, 0.0, 0.5)))
    # Contento: su di un colpo, e le mani della coda battono due volte sopra la testa.
    do("esulta", y=".07:-28 .18:44 .27:50 .34:34 .44:-20 .54:6 .64:0", squash=".07:.3 .17:-.2 .28:-.04 .44:.26 .54:-.08 .64:0", rear=".07:-6 .2:18 .34:12 .46:0", head=".07:14 .18:-22 .26:-10 .34:-20 .45:12 .58:0", ears=".07:-24 .2:26 .32:-14 .46:-20 .6:0", back=".08:0 .13:1 .36:1 .42:0", arn1=".07:20 .2:-110 .34:-100 .46:10 .6:0", arf1=".07:20 .2:-110 .34:-100 .46:10 .6:0", lid=".1:0 .17:1 .36:1 .42:0", ham_near_lungo=".07:-.2 .17:.16 .3:0 .44:-.18 .56:0", **feet("0:0 .1:0 .22:10 .4:0", "0:0 .1:0 .22:8 .34:8 .41:0", "0:0 .09:0 .15:44 .25:0 .4:0"),
       **hands(h, 0.66, ".07:dietro .16:dritta .36:dritta .46:alta .6:disegno", ".07:a_dietro .15:a_aperta .2:a_chiusa .26:a_aperta .32:a_chiusa .42:a_vento .6:disegno", ".07:b_dietro .15:b_aperta .2:b_chiusa .26:b_aperta .32:b_chiusa .42:b_vento .6:disegno", 0.0))
    # Vinto: si mette in piedi sulla coda, che lo alza come un trofeo; lui agita i pugnetti e scalcia di gioia lassu'.
    do("trionfa", y=".08:-30 .22:64 .3:70 .4:66 .52:72 .64:66 .76:72 .86:60 .96:-18 1.05:4 1.12:0", squash=".08:.3 .18:-.18 .3:0 .86:-.06 .96:.24 1.05:-.04 1.12:0", rear=".08:-8 .24:30 .82:30 .96:-4 1.08:0", head=".08:16 .24:-26 .34:-14 .46:-28 .58:-14 .7:-28 .82:-16 .96:12 1.08:0", ears=".08:-26 .22:26 .36:-14 .5:20 .64:-14 .78:20 .96:-20 1.1:0", back=".1:0 .16:1 .88:1 .94:0", lid=".2:0 .28:1 .78:1 .86:0",
       arn1=".1:20 .22:-120 .34:-80 .46:-130 .58:-80 .7:-130 .82:-90 .96:0", arf1=".1:20 .22:-90 .34:-130 .46:-80 .58:-130 .7:-80 .82:-120 .96:0", hn=("0:0 .12:0 .24:20 .36:0 .48:24 .6:0 .72:24 .9:0", "0:0 .12:0 .24:16 .36:0 .48:18 .6:0 .72:18 .92:0", "0:0 .1:0 .16:40 .26:0 .36:30 .48:-10 .6:30 .72:-10 .92:0"), hf=("0:0 .12:0 .24:0 .36:24 .48:0 .6:24 .72:0 .9:0", "0:0 .12:0 .24:0 .36:18 .48:0 .6:18 .72:0 .92:0", "0:0 .1:0 .16:40 .26:30 .36:-10 .48:30 .6:-10 .72:30 .92:0"),
       **hands(h, 1.12, ".08:stesa .2:piede .8:piede .9:giu 1.02:dietro*.5+disegno*.5 1.12:disegno", ".08:a_aperta .2:a_piede^360 .8:a_piede^360 .91:a_aperta 1.04:a_aperta 1.12:disegno", ".08:b_terra .2:b_piede .8:b_piede .9:b_terra 1.04:b_aperta 1.12:disegno", 0.0))
    # Sussulta: le mani della coda scattano in alto, "non sono stato io"; lui si stira tutto e ricade.
    do("sussulta", y=".05:-10 .13:28 .2:30 .3:-16 .4:5 .5:0", x=".06:0 .14:-12 .3:-10 .52:0", squash=".05:.14 .13:-.24 .22:-.14 .31:.2 .42:-.04 .54:0", rear=".05:0 .13:14 .24:10 .34:0", head=".05:4 .13:-28 .24:-16 .32:10 .5:0", ears=".06:-10 .13:36 .24:26 .34:-16 .52:0", arn1=".07:0 .14:-130 .26:-120 .36:0", arf1=".07:0 .14:-120 .26:-110 .36:0", ham_near_lungo=".05:-.1 .13:.2 .3:-.12 .44:0", **feet("0:0 .08:0 .14:6 .28:0", "0:0 .07:0 .13:18 .2:18 .29:0", "0:0 .07:0 .13:40 .22:10 .29:0"),
       **hands(h, 0.6, ".06:dietro .13:dritta .28:dritta .4:alta .54:disegno", ".06:a_dietro .13:a_vittoria .28:a_vittoria^4 .42:a_aperta .56:disegno", ".06:b_dietro .13:b_vittoria .28:b_vittoria^-4 .42:b_aperta .56:disegno", 0.0, [(0.12, 0.34, 7.0, 9.0)]))
    made = h.finish(edge, 3.0)
    still(made, bones)
    effects(made, bones, sizes)
    made["teme"]["slow"] = (0.6, [row[0] for row in bones])     # si rannicchia tutto: ci arriva piano, code comprese
    return made


def slide(track):
    """Il piede lontano quando corre di profilo: accanto a quello vicino."""
    x, y, g = track
    return x - 58.0, y + 3.0, g


def effects(made, bones, sizes):
    # La colonna salta su davanti, alta piu' di lui; poi ricade su se stessa.
    put(made["soffia"], bones, "geyser", sizes["geyser"], (0.345, 0.95), "0:-84", 1.0, 0.0, "0:.7 .345:.7 .42:1.0 .5:1.1 .7:1.12 .95:1.2", "0:.1 .345:.12 .4:.8 .46:1.25 .54:1.15 .68:1.05 .8:.6 .95:.05")
    put(made["piomba"], bones, "crown", sizes["crown"], (0.675, 1.05), "0:118", 1.0, 0.0, "0:.6 .675:.66 .76:1.25 .88:1.5 1.05:1.66", "0:.2 .675:.3 .75:1.35 .84:1.0 .94:.5 1.05:.06")
    put(made["posa"], bones, "mound", sizes["mound"], (0.32, 1.15), "0:-4", 1.0, 0.0, "0:.5 .32:.6 .42:.9 .54:1.05 .66:1.2 1.0:1.2 1.15:1.1", "0:.8 .32:.6 .38:1.1 .43:.8 .48:1.15 .53:.8 .58:1.15 .62:.8 .7:1.0 1.0:1.0 1.15:.05")
    hidden_effects(made, ("geyser", "crown", "mound"), bones)
    # Le mani della coda davanti: sugli occhi quando ha paura, sul petto quando e' steso.
    copies = [([f"t{k}{n}" for n in (2, 3, 4)], [f"over_{k}{n}" for n in (2, 3, 4)]) for k in "ab"]
    for title, start, end in (("teme", 0.0, 9.0), ("cade", 0.72, 9.0), ("si_rialza", 0.0, 0.42)):
        clip = shadow(made[title], bones, copies)
        at = np.linspace(0, clip["seconds"], len(clip["tracks"]["body.y"]))
        for copy in copies[0][1] + copies[1][1]:
            clip["tracks"][f"{copy}.via"] = np.where((at >= start) & (at <= end), 0.0, 1.0)
    hidden_effects(made, copies[0][1] + copies[1][1], bones)
    for clip in made.values():
        clip["tracks"]["mouth.via"] = np.ones(2)
    talk(made)


def talk(made):
    for title, spans in {"chiama": ((0.24, 0.34), (0.44, 0.54), (0.64, 0.74)), "colpito": ((0.05, 0.4),), "incita": ((0.2, 0.32), (0.5, 0.62), (0.8, 0.92)), "esulta": ((0.12, 0.42),), "trionfa": ((0.2, 0.86),), "sussulta": ((0.08, 0.3),), "stanco": ((0.0, 2.7),), "morde": ((0.4, 0.62),), "piomba": ((0.48, 0.74),), "cade": ((0.04, 0.34), (0.5, 0.66))}.items():
        clip = made[title]
        at = np.linspace(0, clip["seconds"], len(clip["tracks"]["body.y"]))
        clip["tracks"]["mouth.via"] = 1.0 - np.any([(at >= a) & (at <= b) for a, b in spans], 0)
