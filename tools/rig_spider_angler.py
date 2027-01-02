"""Ragno palombaro, stadio 2: il burattinaio. Il corpo sta quasi fermo e aspetta; a lavorare sono i due bracci lunghissimi, che lui muove come le
mani di chi pesca e tira i fili. Un braccio parte a frusta e aggancia, l'altro cala dall'alto (morde); insieme disegnano un cerchio nell'aria e
ne esce un'onda sola (soffia); alzati e incrociati tirano i fili a tutti (chiama). Quando sviene e' lui il burattino a cui li hanno tagliati: le
zampe cedono a coppie, e per ultimi cadono molli i due bracci."""

import numpy as np

import rig_spider as sp
from rig_ant import many, say
from rig_four import TAU, book, gait, layers
from rig_moves import wave

FRONT, MIDDLE, BACK = ("fn", "ff"), ("mn", "mf"), ("hn",)
ALL = FRONT + MIDDLE + BACK
ROD_TIP, HOOK_TIP = (17, 75), (163, 40)


def palps(near, far):
    return {"palp_near": near, "palp_far": far}


def level(how):
    """Quanta acqua c'e' nella cupola: - = il pelo si abbassa."""
    return {f"w{k}_y": how for k in (1, 2, 3, 4)}


def clips(r, shell, hull, tips):
    made, write = book(r)
    do = lambda title, *parts, **how: say(write, title, *parts, **how)
    feet = sp.every
    rod = lambda base, curl, lag=0.03: sp.arm("rod", base, curl, lag)          # il braccio davanti
    hook = lambda base, curl, lag=0.03: sp.arm("hook", base, curl, lag)        # quello che passa sopra la cupola
    turn = lambda much, late, times=1, mid=0.0: lambda p: mid + much * np.sin(TAU * (times * np.asarray(p) - late))
    # Fermo: il corpo non si muove, respira appena. I bracci pescano: uno sta su e dondola, l'altro da' due tocchi alla lenza e aspetta. Gli occhi si chiudono uno dopo l'altro.
    do("fermo", 5.2, loop=True, y="0:0 1.0:2 1.9:-.6 2.4:-1.6 2.9:-1.2 3.7:1.6 4.5:.2 5.2:0", lid_far="1.0:0 1.07:1 1.16:0", lid_side="1.05:0 1.12:1 1.21:0", lid_near="1.12:0 1.2:1 1.3:0", lid_low="1.18:0 1.26:1 1.36:0",
       *many(rod(["0:0 .6:6 1.6:-4 2.4:7 2.54:16 2.68:6 2.84:17 3.0:6 4.0:-5 5.2:0"], ["0:0 .8:14 1.8:-12 2.4:-20 2.54:18 2.68:-16 2.84:20 3.0:-10 4.2:12 5.2:0"], 0.05), hook(["0:0 1.2:-6 2.6:4 3.6:-3 5.2:0"], ["0:0 1.0:12 2.2:-14 3.4:16 4.4:-6 5.2:0"], 0.06),
             {"head": "0:0 1.4:2 2.3:-4 2.9:-3 3.6:2 5.2:0", "dome": lambda p: 0.8 * np.sin(2 * TAU * np.asarray(p) - 0.8), "water": wave(4.0, 0.1, 2)}, palps("0:0 .5:8 .9:-4 1.6:5 3.0:0 3.4:9 3.8:0 5.2:0", "0:0 .7:-8 1.2:5 2.0:0 3.2:-9 3.7:3 5.2:0"), sp.boil(5.2, 0.8, slow=0.4)))
    # Cammina: zampe lente e precise, un artiglio alla volta che cerca il posto; i bracci davanti tastano la strada, uno su e uno giu'.
    made["cammina"] = gait(r, 0.96, r.starts, 0.62, 30.0, 15.0, curl=10.0, **layers({"y": lambda p: -2.0 + 1.5 * np.sin(2 * TAU * np.asarray(p)), "dome": wave(1.2, 0.2, 2), "head": [wave(1.4, 0.3, 2, 1.0), wave(2.2, 0.1, 1)], "water": wave(5.0, 0.4, 1)}, rod(turn(9.0, 0.0, 1, 12.0), turn(16.0, 0.2, 1, -8.0), 0.05),
                                                                                       hook(turn(9.0, 0.5, 1, 6.0), turn(16.0, 0.7), 0.05), palps(wave(7.0, 0.0, 2), wave(7.0, 0.3, 2)), sp.boil(0.96, 1.2)))
    # Corre: basso, la testa avanti, i due bracci distesi all'indietro che frustano.
    made["corre"] = gait(r, 0.44, r.starts, 0.46, 46.0, 14.0, curl=16.0, **layers({"y": lambda p: -9.0 + 1.8 * np.sin(2 * TAU * np.asarray(p)), "roll": wave(1.2, 0.0, 2, 3.0), "dome": wave(1.8, 0.2, 2, -3.0), "head": wave(2.0, 0.3, 2, -4.0), "water": wave(6.0, 0.4, 2, -5.0)}, rod(turn(5.0, 0.1, 2, -34.0), turn(20.0, 0.3, 2, -44.0), 0.05),
                                                                                    hook(turn(5.0, 0.35, 2, -20.0), turn(20.0, 0.5, 2, -58.0), 0.05), palps(wave(10.0, 0.0, 2, -8.0), wave(10.0, 0.4, 2, -8.0)), sp.boil(0.44, 2.0)))
    # Galoppa: falcate lunghissime rasoterra; i bracci si tirano avanti a ogni slancio, come chi si aggrappa a una fune.
    made["galoppa"] = gait(r, 0.34, r.starts, 0.24, 56.0, 18.0, curl=24.0, **layers({"y": lambda p: -11.0 + 4.5 * np.sin(2 * TAU * (np.asarray(p) - 0.2)), "roll": wave(2.6, 0.25, 2, 3.0), "dome": wave(3.0, 0.45, 2, -4.0), "head": [wave(2.4, 0.5, 2, -6.0), wave(3.0, 0.2, 1)], "water": wave(8.0, 0.6, 2, -5.0)}, rod(turn(24.0, 0.0, 1, 6.0), turn(34.0, 0.15, 1, -44.0), 0.06),
                                                                                      hook(turn(24.0, 0.5, 1, 20.0), turn(34.0, 0.65, 1, -56.0), 0.06), palps(wave(12.0, 0.1, 2, -12.0), wave(12.0, 0.3, 2, -12.0)), sp.boil(0.34, 3.0)))
    # Morde: i bracci si caricano dietro; uno parte a frusta e aggancia, dritto davanti; lui tira, e l'altro cala dall'alto come una mazza.
    do("morde", x=".1:-6 .34:-24 .44:20 .54:24 .64:0 .74:16 .86:10 1.04:0", y=".1:-4 .34:-13 .44:-6 .54:-9 .64:-5 .74:-17 .86:-8 1.04:0", roll=".34:-9 .44:6 .56:6 .64:-5 .74:9 .88:3 1.04:0", lid=".3:0 .36:.45 .42:0 .7:0 .73:.6 .82:0",
       *many(rod(".12:6 .32:-46 .43:72 .54:70 .65:30 .8:14 1.0:0", ".12:20 .3:44 .42:-122 .5:-96 .56:-52 .66:36 .8:20 1.0:0", 0.012), hook(".12:-4 .32:-28 .44:-34 .58:-30 .72:124 .82:112 .96:20 1.1:0", ".12:8 .32:-20 .5:22 .6:36 .715:-104 .82:-80 .96:10 1.1:0", 0.014),
             {"head": ".34:-10 .44:12 .56:8 .65:-8 .74:14 .9:2 1.05:0", "dome": ".34:-4 .46:6 .64:-4 .76:6 .9:-2 1.05:0", "water": ".34:-9 .46:14 .62:-13 .76:14 .92:-6 1.1:0"}, palps(".34:-20 .44:26 .56:10 .65:-18 .74:26 .95:0", ".34:20 .44:-22 .6:16 .74:-24 .95:0"), sp.boil(1.15, "0:1 .3:4 .5:6 .75:8 1.1:1"),
             feet(FRONT, x=".36:0 .45:22 .62:22 .7:0", y=".34:0 .4:20 .45:0 .62:0 .67:10 .72:0", g=".34:0 .4:-26 .46:0")))
    # Piomba: pianta i bracci a terra davanti, ci si issa sopra come sui trampoli, e si lascia cadere con tutti gli artigli in avanti.
    do("piomba", x=".12:-8 .3:-16 .5:6 .68:36 .88:26 1.18:0", y=".12:-9 .3:-24 .42:26 .55:40 .68:-22 .78:-26 .92:-8 1.04:3 1.2:0", roll=".3:9 .42:-13 .56:-17 .68:13 .8:9 1.0:-2 1.18:0", lid=".55:0 .64:.5 .72:1 .8:0",
       *many(rod(".12:-14 .24:52 .32:62 .5:40 .58:-10 .68:-40 .84:-16 1.05:0", ".12:16 .25:-50 .34:-56 .5:-70 .62:-90 .72:20 .9:12 1.1:0", 0.012), hook(".12:-14 .25:86 .33:104 .5:78 .6:10 .7:-34 .88:-10 1.1:0", ".12:16 .26:-74 .34:-80 .52:-60 .64:-80 .74:24 .92:12 1.14:0", 0.012),
             {"head": ".3:10 .45:-13 .6:-10 .69:16 .84:4 1.05:0", "dome": ".3:3 .45:-6 .6:-5 .7:10 .82:-4 .95:3 1.1:0", "water": ".3:9 .45:-12 .6:-10 .71:15 .85:-13 1.0:8 1.2:0", "dome_lungo": ".6:0 .7:-.12 .8:.05 .92:0"}, palps(".3:-14 .5:20 .68:34 .9:0", ".3:14 .5:-20 .68:-30 .9:0"), sp.boil(1.4, "0:1 .4:4 .7:11 1.0:3 1.4:1"),
             feet(FRONT, x=".36:0 .5:18 .67:40 .9:40 1.02:0", y=".36:0 .46:34 .58:58 .68:0 .9:0 .96:10 1.02:0", g=".36:0 .5:-44 .6:-56 .68:-8 .9:-8 1.0:0"), feet(MIDDLE, x=".4:0 .52:10 .68:24 .92:24 1.06:0", y=".4:0 .55:44 .69:0 .92:0 .99:9 1.06:0", g=".4:0 .55:-26 .69:0"),
             {"hn_x": ".42:0 .56:-6 .7:10 .94:10 1.1:0", "hn_y": ".42:0 .56:34 .7:0 .94:0 1.02:9 1.1:0", "hn_g": ".42:0 .56:24 .7:0"}))
    # Soffia: le due punte disegnano un cerchio nell'aria, l'acqua ci si raccoglie; poi i bracci spingono avanti insieme, e parte UNA onda, alta piu' di lui.
    do("soffia", x=".1:-4 .24:-16 .34:22 .5:18 .75:4 .95:0", y=".1:5 .24:9 .34:-13 .5:-11 .75:-2 .95:0", roll=".24:-10 .34:8 .5:6 .75:0", lid=".12:0 .18:.6 .28:.6 .33:0 .6:0",
       *many(rod(".06:28 .12:4 .18:24 .25:-22 .345:64 .5:58 .7:16 .95:0", ".05:-40 .1:36 .16:-44 .23:40 .345:-110 .5:-96 .7:-10 .95:0", 0.01), hook(".07:78 .13:50 .19:72 .25:10 .35:98 .5:92 .72:20 1.0:0", ".04:20 .1:-56 .16:20 .23:-10 .35:-104 .52:-92 .72:-6 1.0:0", 0.01),
             {"head": ".1:-4 .24:-12 .34:13 .5:8 .75:0", "dome": ".24:-4 .35:7 .5:3 .8:0", "water": ".1:10 .18:-10 .25:-12 .36:15 .5:-12 .68:8 .9:0", "dome_lungo": ".24:.07 .34:-.08 .5:.02 .7:0"}, palps(".24:-22 .34:34 .55:20 .8:0", ".24:22 .34:-30 .55:-18 .8:0"), level(".2:0 .36:-9 .6:-9 .95:0"), sp.boil(1.15, "0:2 .2:8 .4:5 .7:3 1.1:1"),
             feet(FRONT, x=".28:0 .35:20 .62:20 .74:0", y=".28:0 .32:12 .355:0 .62:0 .68:10 .74:0", g=".28:0 .32:-20 .36:0")))
    # Posa: cala la lenza: la goccia scende appesa alla punta del braccio, tocca terra, lui molla e ritira la mano piano piano.
    do("posa", x=".24:8 .5:10 .95:0", y=".24:-14 .34:-19 .5:-18 .95:0", roll=".24:7 .34:10 .5:9 .95:0", lid=".05:0 .14:.4 .5:.4 .58:0 .62:0 .68:1 .76:0",
       *many(rod(".1:14 .24:58 .34:66 .5:64 .62:50 .95:0", ".1:10 .24:-34 .34:-52 .48:-50 .56:-86 .7:-30 .95:0", 0.012), hook(".24:-16 .5:-20 .7:-8 .95:0", ".24:26 .5:38 .7:10 .95:0"), {"head": ".12:4 .34:15 .5:14 .75:4 .95:0", "water": ".34:9 .5:-5 .7:3 .95:0"}, level(".05:0 .2:-5 .8:-5 1.1:0"), palps(".2:16 .4:22 .6:6 .9:0", ".2:-16 .4:-20 .6:-6 .9:0"), sp.boil(1.15, "0:1 .2:2 1.1:1")))
    # Chiama: si drizza, i bracci salgono, si incrociano sopra la testa e danno tre strappi, come chi tira su tutti i fili insieme.
    do("chiama", x=".28:-10 .86:-9 1.1:0", y=".12:-14 .28:9 .42:-4 .5:11 .62:-4 .7:12 .8:-2 .88:9 1.1:0", roll=".12:4 .28:-13 .86:-12 1.1:0", lid=".28:.5 .4:0 .44:.6 .5:0 .62:.6 .7:0 .8:.6 .88:0",
       *many(rod(".12:20 .28:-46 .42:-30 .5:-50 .62:-30 .7:-52 .8:-32 .88:-50 1.05:0", ".12:30 .28:-104 .42:-60 .5:-112 .62:-60 .7:-114 .8:-64 .88:-106 1.08:0", 0.015), hook(".12:-10 .28:48 .42:34 .5:52 .62:34 .7:54 .8:36 .88:50 1.05:0", ".12:20 .28:-84 .42:-34 .5:-92 .62:-34 .7:-94 .8:-38 .88:-86 1.08:0", 0.015),
             {"head": ".12:8 .28:-14 .42:-4 .5:-15 .62:-4 .7:-16 .8:-5 .9:-13 1.1:0", "dome": ".28:-3 .42:3 .5:-4 .62:3 .7:-4 .8:2 .9:-2 1.1:0", "water": ".28:0 .42:-11 .52:11 .62:-11 .72:11 .84:-8 1.0:4 1.2:0"}, palps(".28:-22 .5:16 .7:-22 .9:10 1.1:0", ".28:22 .5:-16 .7:22 .9:-10 1.1:0"), sp.boil(1.3, "0:1 .25:6 .6:10 .9:8 1.3:1"),
             {"ff_y": ".16:0 .3:26 .84:24 .96:0", "ff_g": ".16:0 .3:-22 .84:-20 .96:0", "ff_x": ".16:0 .3:8 .84:8 .96:0"}))
    # Incita: fa schioccare le due fruste sopra la testa, una e poi l'altra, e un colpo secco di tutte e due: muoversi!
    do("incita", y=".2:-6 .34:3 .55:-6 .7:3 .92:-12 1.02:8 1.2:0", x=".34:6 .55:-5 .7:6 .92:-8 1.04:9 1.3:0", roll=".34:4 .55:-4 .7:4 .92:-7 1.04:6 1.3:0", lid=".95:0 1.0:.6 1.12:0",
       *many(rod(".18:-34 .32:46 .44:10 .8:-6 .92:-40 1.03:52 1.2:14 1.42:0", ".18:40 .31:-104 .36:-30 .46:14 .8:10 .92:40 1.03:-110 1.1:-36 1.26:10 1.45:0", 0.02), hook(".3:-10 .52:-24 .68:84 .78:30 .92:-22 1.05:92 1.22:20 1.45:0", ".3:10 .52:40 .67:-96 .73:-20 .84:14 .92:36 1.05:-100 1.13:-30 1.3:10 1.48:0", 0.02),
             {"head": ".18:-6 .33:8 .52:-6 .69:8 .92:-10 1.04:12 1.3:0", "dome": ".2:-3 .34:3 .54:-3 .7:3 .92:-4 1.05:5 1.3:0", "water": ".22:-9 .36:10 .55:-10 .72:11 .93:-12 1.08:13 1.3:-5 1.5:0"}, palps(".3:14 .5:-10 .7:14 .92:-20 1.04:26 1.3:0", ".3:-14 .5:10 .7:-14 .92:20 1.04:-26 1.3:0"), sp.boil(1.5, "0:1 .3:3 .7:4 1.05:8 1.5:1")))
    # Colpito: il corpo vola indietro e i bracci restano un attimo dov'erano, poi arrivano a frusta tutti insieme.
    do("colpito", 0.85, x=".06:-20 .14:-34 .32:-26 .5:-6 .65:0", y=".05:5 .15:-20 .3:-10 .5:-3 .65:0", roll=".05:-11 .14:-16 .28:4 .42:-4 .58:0", lid=".02:1 .26:1 .36:.4 .5:0",
       *many(rod(".08:36 .16:44 .28:-34 .42:14 .58:-4 .72:0", ".07:-70 .15:-90 .27:52 .4:-26 .55:12 .72:0", 0.02), hook(".09:44 .18:52 .3:-26 .45:12 .6:-4 .74:0", ".08:-60 .17:-74 .29:50 .43:-24 .58:10 .74:0", 0.02), {"head": ".05:-20 .13:-24 .24:12 .36:-7 .55:0", "dome": ".05:7 .14:-9 .25:6 .36:-4 .5:0", "dome_lungo": ".05:-.1 .13:.1 .22:-.06 .32:.03 .45:0", "water": ".06:-14 .16:16 .28:-15 .42:11 .58:-6 .75:0"},
             palps(".06:34 .18:-16 .34:8 .55:0", ".06:-34 .18:16 .34:-8 .55:0"), sp.boil(0.85, "0:2 .08:12 .3:7 .6:3 .85:1"), feet(BACK, x=".05:0 .12:-28 .4:-28 .5:0", y=".05:0 .085:10 .12:0 .4:0 .45:9 .5:0"), feet(MIDDLE, x=".06:0 .14:-26 .44:-26 .55:0", y=".06:0 .1:9 .14:0 .44:0 .49:9 .55:0"), feet(FRONT, x=".08:0 .16:-18 .48:-18 .58:0", y=".07:0 .12:18 .16:0 .48:0 .53:9 .58:0", g=".07:0 .12:-24 .17:0")))
    # Schiva: si appiattisce e scivola via di lato, coi bracci richiusi a gabbia sopra di se'.
    do("schiva", x=".05:5 .13:-40 .3:-38 .5:0", y=".05:-6 .13:-38 .3:-34 .5:0", roll=".13:4 .3:3 .5:0", lid=".08:0 .13:.6 .28:.5 .38:0", *many(rod(".12:20 .3:22 .5:0", ".12:58 .3:64 .5:0", 0.012), hook(".12:36 .3:38 .52:0", ".12:40 .3:46 .52:0", 0.012), {"head": ".13:9 .3:5 .5:0", "dome_lungo": ".05:0 .13:-.1 .3:-.05 .45:0", "water": ".07:-8 .15:15 .3:-10 .45:5 .55:0"}, palps(".13:30 .3:20 .5:0", ".13:-30 .3:-20 .5:0"), sp.boil(0.55, "0:1 .13:6 .55:2"),
                                                                                                                       feet(ALL, x=".04:0 .13:-34 .3:-34 .46:0", y=".04:0 .08:11 .13:0 .3:0 .38:9 .46:0")))
    # Torna indietro: un balzo solo, basso, spinto dai bracci puntati a terra; atterra molle e i bracci tornano su per ultimi.
    do("balza", x="0:18 .42:0 .7:0", y="0:-14 .06:-20 .18:24 .28:22 .42:-20 .52:-5 .62:0", roll="0:8 .1:-6 .26:-9 .42:6 .54:0", lid=".36:0 .42:.6 .5:0", *many(rod("0:62 .1:66 .22:20 .36:-24 .48:-30 .66:0", "0:-60 .1:-74 .24:-90 .4:10 .54:16 .68:0", 0.015), hook("0:98 .1:104 .24:40 .38:-14 .5:-20 .68:0", "0:-74 .1:-86 .26:-80 .42:10 .56:16 .69:0", 0.015), {"head": "0:9 .1:-9 .3:-5 .43:12 .56:0", "dome": "0:4 .15:-6 .3:-4 .44:7 .54:-2 .64:0", "water": "0:9 .15:-12 .3:-8 .44:15 .56:-7 .7:0"}, palps("0:14 .2:-14 .44:22 .6:0", "0:-14 .2:14 .44:-20 .6:0"), sp.boil(0.7, "0:3 .2:4 .44:8 .7:2"),
                                                                                                                   feet(FRONT, x="0:0 .1:0 .25:12 .4:0", y=".08:0 .2:26 .41:0", g=".08:0 .22:-20 .41:0"), feet(MIDDLE, x="0:0 .1:0 .25:4 .4:0", y=".1:0 .22:22 .42:0"), feet(BACK, x="0:0 .1:0 .25:-10 .42:0", y=".12:0 .24:26 .43:0", g=".12:0 .25:18 .42:0")))
    # Cade: gli hanno tagliato i fili: cedono le zampe davanti, poi le altre, il corpo si affloscia; i bracci restano su un attimo, soli, e poi crollano molli.
    do("cade", x=".1:-4 .24:8 .5:6 1.0:6", y=".08:3 .2:-18 .3:-20 .42:-40 .55:-60 1.0:-60", roll=".08:-4 .22:13 .32:12 .46:-3 .58:4 .7:1 1.0:2", lid_near=".1:1 .2:.3 .4:.6 .55:1 1.0:1", lid_low=".1:1 .2:.3 .45:.6 .6:1 1.0:1", lid_far=".1:1 .2:.2 .5:.6 .66:1 1.0:1", lid_side=".1:1 .2:.2 .5:.5 .7:1 1.0:1",
       *many(rod(".1:-10 .3:-16 .5:-12 .6:-4 .8:98 .87:90 .94:96 1.0:95", ".1:10 .3:-30 .5:-40 .62:-30 .8:-160 .88:-140 1.0:-150", 0.02), hook(".1:10 .3:16 .5:8 .64:6 .85:-47 .92:-41 1.0:-44", ".1:14 .3:-20 .5:-16 .66:-30 .86:-170 .93:-150 1.0:-158", 0.02),
             {"head": ".1:-8 .22:14 .4:6 .56:18 .64:10 .78:13 1.0:13", "dome": ".22:4 .42:-3 .56:3 .66:0 1.0:0", "dome_lungo": ".5:0 .57:-.14 .66:-.03 .74:-.08 1.0:-.07", "water": ".22:12 .42:-10 .57:15 .68:-13 .8:8 .92:-4 1.0:-2"}, palps(".2:14 .5:-10 .6:-26 1.0:-24", ".2:-14 .5:10 .6:22 1.0:20"), sp.boil(1.0, "0:1 .3:3 .57:10 .8:3 1.0:.8"), level(".5:0 1.0:-4"),
             feet(FRONT, x=".16:0 .3:26 .6:34 1.0:34", g=".16:0 .3:-40 .6:-56 1.0:-56"), {"mn_x": ".34:0 .55:-18 1.0:-18", "mf_x": ".3:0 .52:20 1.0:20", "mn_g": ".34:0 .55:62 1.0:62", "mf_g": ".3:0 .52:-60 1.0:-60", "hn_x": ".42:0 .62:-26 1.0:-26", "hn_g": ".42:0 .62:58 1.0:58"}))
    do("si_rialza", 1.4, x="0:6 .4:6 .8:-4 1.1:0", y="0:-60 .3:-60 .55:-40 .7:-46 .9:-8 1.0:4 1.15:0", roll="0:2 .3:2 .55:-8 .7:4 .9:-4 1.1:0", lid_near="0:1 .3:1 .42:.3 .52:1 .62:.3 .9:0", lid_low="0:1 .34:1 .46:.3 .54:1 .66:.3 .95:0", lid_far="0:1 .4:1 .52:.4 .8:0", lid_side="0:1 .44:1 .56:.4 .84:0",
       *many(rod("0:95 .16:95 .32:70 .46:60 .7:56 .95:10 1.2:0", "0:-150 .16:-150 .32:-70 .46:-56 .7:-50 1.0:20 1.25:0", 0.02), hook("0:-44 .2:-44 .4:30 .54:98 .7:92 .95:30 1.25:0", "0:-158 .2:-158 .4:-90 .54:-84 .72:-70 1.0:24 1.3:0", 0.02),
             {"head": "0:13 .3:13 .5:-6 .7:8 .92:-7 1.1:3 1.25:0", "dome_lungo": "0:-.07 .3:-.07 .6:.04 .8:-.05 .95:.04 1.1:0", "water": "0:-2 .3:-2 .55:-11 .72:11 .92:-10 1.1:6 1.3:0"}, palps("0:-24 .3:-24 .5:10 .8:0", "0:20 .3:20 .5:-10 .8:0"), sp.boil(1.4, "0:.8 .6:4 .95:5 1.4:1"), level("0:-4 .5:-4 1.0:0"),
             feet(FRONT, x="0:34 .44:34 .62:0", g="0:-56 .44:-56 .62:0", y=".44:0 .53:12 .62:0"), {"mn_x": "0:-18 .56:-18 .74:0", "mf_x": "0:20 .6:20 .78:0", "mn_g": "0:62 .56:62 .74:0", "mf_g": "0:-60 .6:-60 .78:0", "hn_x": "0:-26 .68:-26 .86:0", "hn_g": "0:58 .68:58 .86:0"}))
    # Stanco: il corpo quasi a terra, i bracci troppo pesanti: uno striscia la punta davanti, l'altro penzola di dietro; ogni tanto prova a rialzarli.
    do("stanco", 4.0, loop=True, x=wave(1.5, 0.0, 1, 4.0), y=["0:-30 1.6:-36 2.4:-38 2.7:-24 3.2:-31 4.0:-30", wave(2.0, 0.0, 4)], roll="0:5 1.6:7 2.4:8 2.7:1 3.2:5 4.0:5", lid_near="0:.6 1.6:.75 2.2:1 2.55:1 2.7:.2 3.2:.5 4.0:.6", lid_low="0:.6 1.8:1 2.6:1 2.75:.3 4.0:.6", lid_far="0:.5 1.6:1 2.6:1 2.75:.2 4.0:.5", lid_side="0:.7 1.5:1 2.6:1 2.8:.3 4.0:.7",
       *many(rod(["0:62 1.6:68 2.3:70 2.7:30 3.2:58 4.0:62", wave(1.5, 0.1, 4)], "0:-60 1.6:-68 2.4:-78 2.7:10 3.3:-50 4.0:-60", 0.05), hook(["0:-36 1.6:-40 2.4:-42 2.75:-16 3.3:-33 4.0:-36", wave(1.5, 0.3, 4)], "0:-92 1.6:-98 2.4:-104 2.8:-40 3.4:-84 4.0:-92", 0.05),
             {"head": "0:13 1.6:17 2.4:21 2.7:3 3.2:12 4.0:13", "dome_lungo": [-0.05, wave(0.035, 0.05, 4)][1], "water": ["2.6:0 2.8:-8 3.1:6 3.5:0", wave(2.0, 0.2, 4)]}, palps("0:-14 2.4:-20 2.7:8 3.2:-12 4.0:-14", "0:12 2.4:18 2.7:-8 3.2:10 4.0:12"), level("0:-9 2.5:-11 2.8:-5 3.4:-9 4.0:-9"), sp.boil(4.0, 0.6, slow=0.4), feet(FRONT, x=10.0), feet(BACK, x=-10.0)))
    # Impaurito: si chiude i bracci intorno come le sbarre di una gabbia e trema la' sotto; un occhio alla volta guarda se e' passata.
    shake = lambda v, late=0.0: lambda p: v * np.sin(TAU * 21 * np.asarray(p) + late)
    do("teme", 1.6, loop=True, x=[-12.0, shake(0.8)], y=[-27.0, shake(0.5, 1.0)], roll=[-4.0, shake(0.4)], lid_near="0:.9 .5:.9 .6:.1 .95:.1 1.05:.9 1.6:.9", lid_low="0:.2 .4:.2 .5:1 1.3:1 1.4:.2 1.6:.2", lid_far="0:.5 .6:.2 1.0:.5 1.6:.5", lid_side=0.6,
       *many(rod([26.0, wave(3.0, 0.0, 1), shake(1.2)], [52.0, wave(5.0, 0.2, 1)], 0.02), hook([50.0, wave(3.0, 0.5, 1), shake(1.0, 2.0)], [30.0, wave(5.0, 0.7, 1)], 0.02), {"head": [13.0, shake(0.9, 1.0)], "water": shake(1.6)}, palps(26.0, -26.0), sp.boil(1.6, 2.6, slow=3.0), feet(FRONT, x=-12.0), feet(BACK, x=12.0)))
    # Pronto: basso e immobile, i bracci tesi in avanti come due lame; solo le punte girano, piano.
    do("pronto", 1.2, loop=True, x="0:6 .5:7 .7:9 .8:6 1.2:6", y="0:-17 .45:-20.5 .7:-20 .8:-14.5 .95:-17.5 1.2:-17", roll="0:4 .5:5.5 .72:5 .82:2.5 1.2:4", lid=0.3, *many(rod(wave(4.0, 0.0, 1, 24.0), wave(18.0, 0.2, 1, -20.0), 0.05), hook(wave(4.0, 0.5, 1, 58.0), wave(18.0, 0.7, 1, -52.0), 0.05), {"head": wave(1.5, 0.1, 1, -5.0), "dome": wave(1.0, 0.2, 2), "water": wave(3.0, 0.3, 1)}, palps(wave(9.0, 0.0, 2, 10.0), wave(9.0, 0.5, 2, -10.0)), sp.boil(1.2, 3.2, slow=1.4), feet(FRONT, x=8.0), feet(BACK, x=-8.0)))
    slow = [f"{bone}{k}" for bone in ("rod", "hook") for k in range(1, 7)] + ["w1", "w2", "w3", "w4"]     # i bracci sono lunghi: arrivano piano, senza scatto
    made["teme"]["slow"] = made["pronto"]["slow"] = (0.5, slow)
    # Contento: rotea i due bracci come nastri, uno per verso, e fa un inchino solo col corpo.
    do("esulta", y=".1:5 .22:-9 .36:6 .5:-6 .62:0", roll=".1:-5 .22:7 .36:-5 .5:3 .62:0", x=".22:5 .36:-4 .6:0", lid=".18:0 .22:1 .34:1 .42:0", *many(rod(".1:-40 .22:34 .34:-38 .46:30 .6:0", ".06:30 .16:-90 .27:40 .38:-86 .5:20 .62:0", 0.02), hook(".1:60 .22:-14 .34:62 .46:-10 .6:0", ".06:-70 .16:36 .27:-80 .38:30 .5:-20 .62:0", 0.02), {"head": ".1:-10 .22:10 .36:-10 .5:5 .62:0", "water": ".12:-11 .24:13 .38:-12 .52:8 .66:0"}, palps(".1:20 .2:-14 .3:20 .4:-14 .5:12 .62:0", ".1:-20 .2:14 .3:-20 .4:14 .5:-12 .62:0"), sp.boil(0.66, "0:1 .2:6 .45:6 .66:1")))
    # Vinto: si drizza, allarga i bracci come davanti a un pubblico, li fa girare in un cerchio lento e largo, e li chiude in un inchino.
    do("trionfa", x=".2:-12 .6:-10 .8:12 1.0:0", y=".08:-10 .22:16 .6:15 .78:-22 .88:-18 1.05:0", roll=".22:-17 .6:-16 .78:13 .88:11 1.05:0", lid=".16:0 .22:.6 .6:.6 .72:1 .88:1 .98:0",
       *many(rod(".08:20 .22:22 .4:-50 .56:-20 .66:30 .78:52 .9:44 1.08:0", ".08:30 .22:-120 .4:-96 .56:-110 .68:-40 .78:50 .9:44 1.1:0", 0.02), hook(".08:-10 .22:-26 .4:40 .56:14 .66:40 .78:98 .9:88 1.08:0", ".08:20 .22:-130 .4:-80 .56:-110 .68:-40 .78:20 .9:16 1.1:0", 0.02), {"head": ".08:9 .22:-16 .6:-14 .78:18 .9:14 1.06:0", "dome": ".22:-4 .6:-3 .78:6 1.0:0", "water": ".22:11 .36:-8 .5:8 .64:-6 .8:15 .95:-8 1.1:0"}, palps(".22:26 .4:8 .6:26 .78:-14 1.05:0", ".22:-26 .4:-8 .6:-26 .78:14 1.05:0"), sp.boil(1.12, "0:1 .3:7 .6:7 .8:9 1.1:1"),
             feet(FRONT, x=".1:0 .22:14 .62:14 .76:0", y=".1:0 .22:42 .4:34 .55:44 .66:30 .76:0", g=".1:0 .22:-40 .6:-40 .76:0")))
    # Sussulta: scatta indietro e tutti e due i bracci si drizzano dritti come peli; poi, piano, si riarricciano.
    do("sussulta", x=".06:-9 .2:-15 .4:-11 .58:0", y=".05:8 .13:-13 .4:-10 .58:0", roll=".06:-7 .2:-4 .58:0", lid=".04:0 .08:1 .15:0", *many(rod(".07:-22 .3:-18 .58:0", ".07:-150 .28:-136 .44:-40 .59:0", 0.004), hook(".07:22 .3:18 .58:0", ".07:-150 .28:-136 .44:-40 .59:0", 0.004), {"head": ".06:-14 .2:6 .4:3 .57:0", "water": ".08:12 .2:-12 .34:8 .5:0"}, palps(".07:30 .3:24 .55:0", ".07:-30 .3:-24 .55:0"), sp.boil(0.6, "0:1 .1:9 .3:5 .6:1"), feet(FRONT, x=".04:0 .1:-12 .44:-12 .54:0", y=".04:0 .07:12 .1:0 .44:0 .49:7 .54:0", g=".04:0 .07:-20 .1:0")))
    whens = {"cade": (".4:0 .56:1 1.0:1", [(0, 0), (.5, 8), (.57, 0), (.63, 4), (.68, 0), (1, 0)]), "si_rialza": ("0:1 .36:1 .5:0", [(0, 0), (.36, 0), (.5, 10), (1.4, 10)])}
    lies = {"cade": ".16:0 .3:.5 .58:1 1.0:1", "si_rialza": "0:1 .44:1 .66:0"}
    for title, clip in made.items():
        when, above = whens.get(title, (None, None))
        sp.level(clip, "water", "dome")
        sp.ground(r, shell, hull, clip, when=when, above=above, most=1.3 if clip.get("stride") else 1.18, tips=tips, lie=lies.get(title))
        for name in ("rod", "hook"):
            sp.limp(shell, clip, [f"{name}{k}" for k in range(1, 7)], room=11.0)
    sp.rising(made, r.bones, ("b1", "b2", "b3"), "dome", (154, 133), 33.0, 14.0, {"chiama": 4.0, "soffia": 3.0, "pronto": 2.0, "morde": 2.0, "piomba": 2.0, "trionfa": 3.0, "esulta": 3.0, "colpito": 3.0, "stanco": 0.5, "incita": 2.0})
    # L'acqua dei bracci: il cerchio disegnato, l'onda che ne esce, la goccia calata.
    clip = made["soffia"]
    at = np.linspace(0, clip["seconds"], len(clip["tracks"]["body.y"]))
    sp.put(clip, r.bones, "ring", np.interp(at, [0, .24, .36], [34, 34, 10]), np.interp(at, [0, .24, .36], [132, 136, 80]), turn=np.interp(at, [0, .4], [0, 700]))
    sp.big(clip, "ring", ".05:0.189 .22:1.019 .3:1.094 .36:0.83 1.15:0.83")
    go = np.clip((at - 0.33) / 0.33, 0, 1)
    sp.put(clip, r.bones, "wave", 14.0 - 150.0 * go ** 0.8, 2.0)
    sp.big(clip, "wave", ".32:0.289 .38:1.033 .5:1.198 .58:1.033 .66:0.413 1.15:0.413", ".32:0.413 .38:0.909 .5:1.074 .58:1.198 .66:1.281 1.15:1.24")
    clip = made["posa"]
    at = np.linspace(0, clip["seconds"], len(clip["tracks"]["body.y"]))
    size = np.interp(at, [0, .05, .2, .34, .4, .46, .52, 1.0, 1.1, 9], [.1, .1, 1.5, 1.6, 1.35, 1.75, 1.6, 1.6, .1, .1])
    sp.carry(clip, r.bones, "drop", "rod6", ROD_TIP, dy=-5.0 * size)
    held = {a: clip["tracks"][f"drop.{a}"].copy() for a in "xy"}
    k = int(round(0.4 * 60))
    sp.put(clip, r.bones, "drop", 0.0, 0.0)
    zero = clip["tracks"]["drop.y"].copy()
    held["y"] = zero + np.maximum(held["y"] - zero, 9.0 * size)
    spot = [held[a][k] - clip["tracks"][f"drop.{a}"][k] for a in "xy"]
    sp.put(clip, r.bones, "drop", -spot[0], np.maximum(9.0 * size, 2.0))
    for a in "xy":
        clip["tracks"][f"drop.{a}"] = np.where(at >= 0.4, clip["tracks"][f"drop.{a}"], held[a])
    clip["tracks"]["drop.lungo"], clip["tracks"]["drop.largo"] = size - 1.0, 1.4 * (size - 1.0)
    sp.shown(made, "ring", {"soffia": (0.05, 0.35)})
    sp.shown(made, "wave", {"soffia": (0.33, 0.655)})
    sp.shown(made, "drop", {"posa": (0.05, 1.09)})
    return made
