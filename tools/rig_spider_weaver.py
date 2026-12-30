"""Ragno palombaro, stadio 3: la tessitrice, vecchia e regale. Non ha mai fretta: alza le due zampe davanti, il telo d'acqua fra loro si apre come
una vela, poi si butta avanti con tutto il corpo e l'acqua si abbatte come una cascata (morde). La cupola le bolle dentro e davanti le si alza un'onda piu' alta di lei (soffia); ritta
sulle zampe di dietro apre tutti i teli a ventaglio (chiama); per schivare si chiude nella sua tenda. Quando sviene i teli si sgonfiano, scende
piano e composta sulle zampe raccolte, e per ultima si ferma, e cala, l'acqua nella cupola."""

import numpy as np

import rig_spider as sp
from rig_ant import many, say
from rig_four import TAU, book, gait, layers
from rig_moves import wave

ALL = ("fn", "ff", "gf", "mn", "hn")


def palps(near, far=None):
    return {"palp_near": near, "palp_far": near if far is None else far}


def jaws(how):
    """Le zanne: + = si aprono."""
    other = " ".join(f"{a.split(':')[0]}:{-float(a.split(':')[1]):g}" for a in how.split()) if isinstance(how, str) else (lambda p: -how(p)) if callable(how) else -how
    return {"jaw_near": how, "jaw_far": other}


def level(how):
    """Quanta acqua c'e' nella cupola: - = il pelo si abbassa."""
    return {f"w{k}_y": how for k in (1, 2, 3, 4)}


def lids(how, late=0.0):
    """Sei occhi: si chiudono a coppie, dall'alto in basso."""
    from rig_four import later
    pairs = (("one", "two"), ("far", "near"), ("low", "lower"))
    return {f"lid_{n}": later(how, late * k) if late else how for k, pair in enumerate(pairs) for n in pair}


def front(y=None, x=None, g=None, split=0.0):
    """Le due zampe davanti insieme, col telo quasi chiuso; split = di quanto la seconda resta indietro."""
    out = {}
    for foot, much in (("ff", 1.0), ("gf", 1.0 - split)):
        for what, line in (("y", y), ("x", x), ("g", g)):
            if line is not None:
                out[f"{foot}_{what}"] = line if much == 1.0 else [(lambda p, v=line, m=much: m * v(p))] if callable(line) else " ".join(f"{a.split(':')[0]}:{float(a.split(':')[1]) * much:g}" for a in line.split()) if isinstance(line, str) else line * much
    return out


def clips(r, shell, hull, tips, veil):
    made, write = book(r)
    do = lambda title, *parts, **how: say(write, title, *parts, **how)
    feet = sp.every
    far = lambda base, curl, lag=0.04: sp.arm("far", base, curl, lag)
    near = lambda base, curl, lag=0.04: sp.arm("near", base, curl, lag)
    turn = lambda much, late, times=1, mid=0.0: lambda p: mid + much * np.sin(TAU * (times * np.asarray(p) - late))
    r.starts = [{"fn": 0.0, "ff": 0.5, "gf": 0.54, "mn": 0.57, "hn": 0.1}[f] for f in r.feet]      # le due davanti insieme: il telo resta chiuso
    ripple = [{"fn": 0.0, "mn": 0.2, "hn": 0.42, "ff": 0.55, "gf": 0.59}[f] for f in r.feet]          # di corsa le zampe partono a onda, una dopo l'altra: non si incrociano
    # Fermo: respira largo e lento e si dondola sulle zampe, l'addome sale e scende; con le zampine e le zanne tesse un filo, si china a guardarlo, e riprende.
    do("fermo", 6.0, loop=True, x="0:0 1.5:-3 3.0:3 4.6:-1 6.0:0", y="0:0 1.4:5 2.8:-5 4.4:4 6.0:0", roll="0:0 1.6:-2 3.0:3 4.2:1 5.2:-1 6.0:0",
       *many(far(["0:0 1.5:-5 3.2:5 4.6:-2 6.0:0"], ["0:0 1.2:14 2.9:-14 4.6:10 6.0:0"], 0.09), near(["0:0 1.9:5 3.6:-5 6.0:0"], ["0:0 1.7:-13 3.4:14 5.0:-8 6.0:0"], 0.09), {"head": "0:0 1.0:2 2.6:7 3.8:9 4.6:-3 6.0:0", "dome": "0:0 1.7:3 3.1:-3.4 4.7:3 6.0:0", "dome_lungo": "0:0 1.5:.03 2.9:-.02 4.5:.026 6.0:0", "water": wave(5.0, 0.1, 1)},
             palps("0:0 .4:14 .8:-8 1.2:16 1.6:-6 2.0:12 2.6:-14 3.8:-12 4.4:10 4.8:-6 6.0:0", "0:0 .5:-10 .9:14 1.3:-8 1.7:14 2.1:-6 2.7:10 3.8:8 4.5:-8 4.9:6 6.0:0"), jaws("0:0 .7:10 1.0:0 1.3:8 1.6:0 6.0:0"), lids("4.9:0 5.02:1 5.2:0", 0.07), sp.boil(6.0, 1.0, slow=0.35)))
    # Cammina: solenne, le zampe larghe e lente; a ogni passo il corpo si alza e si riabbassa, e l'addome gli va dietro in ritardo.
    made["cammina"] = gait(r, 1.2, r.starts, 0.64, 32.0, 14.0, curl=8.0, **layers({"y": [wave(2.6, 0.1, 2, -2.0), wave(2.0, 0.4, 1)], "roll": wave(1.8, 0.2, 1), "dome": wave(3.4, 0.38, 1), "head": wave(3.0, 0.55, 1, 1.0), "water": wave(6.0, 0.5, 1)}, far(turn(4.0, 0.0), turn(14.0, 0.2), 0.08), near(turn(4.0, 0.5), turn(14.0, 0.7), 0.08), palps(wave(6.0, 0.0, 1), wave(6.0, 0.5, 1)), sp.boil(1.2, 1.5)))
    # Corre: bassa, le antenne indietro, l'addome che rimbalza e l'acqua che sbatte contro il fondo della cupola.
    made["corre"] = gait(r, 0.52, ripple, 0.48, 46.0, 15.0, curl=14.0, **layers({"y": [wave(3.4, 0.05, 2, -5.0), wave(1.8, 0.3, 1)], "roll": wave(2.2, 0.05, 2, 2.5), "dome": wave(4.6, 0.3, 2, -3.0), "head": [wave(2.6, 0.3, 2, -4.0), wave(2.4, 0.0, 1)], "water": wave(8.0, 0.5, 2, -3.0)}, far(turn(4.0, 0.1, 2, -10.0), turn(16.0, 0.3, 2, -10.0), 0.06), near(turn(4.0, 0.3, 2, -8.0), turn(16.0, 0.5, 2, -8.0), 0.06),
                                                                                    palps(wave(8.0, 0.0, 2, -10.0), wave(8.0, 0.4, 2, -10.0)), sp.boil(0.52, 3.0)))
    # Galoppa: falcate enormi, raccolta e distesa; l'addome le va su e giu' come un mantice.
    made["galoppa"] = gait(r, 0.38, ripple, 0.3, 62.0, 20.0, curl=20.0, **layers({"y": [wave(6.0, 0.22, 2, -4.0), wave(3.0, 0.1, 1)], "roll": [wave(3.4, 0.3, 2, 2.0), wave(1.8, 0.0, 1)], "dome": wave(6.5, 0.52, 2, -4.0), "head": [wave(3.4, 0.55, 2, -5.0), wave(3.4, 0.3, 1)], "water": wave(10.0, 0.6, 2, -3.0)}, far(turn(7.0, 0.2, 2, -14.0), turn(24.0, 0.4, 2, -16.0), 0.06), near(turn(7.0, 0.35, 2, -11.0), turn(24.0, 0.55, 2, -14.0), 0.06),
                                                                                      palps(wave(12.0, 0.1, 2, -14.0), wave(12.0, 0.3, 2, -14.0)), sp.boil(0.38, 4.0)))
    # Da élite: passi lunghi e pesanti, la campana che dondola di lato e le due vele che si aprono a turno come un mantello.
    made["incede"] = gait(r, 0.8, r.starts, 0.56, 67.0, 24.0, curl=16.0, **layers({"y": [wave(4.0, 0.1, 2, -1.0), wave(2.0, 0.4, 1)], "roll": wave(3.0, 0.2, 1, -2.0), "dome": wave(5.4, 0.38, 1, 2.0), "head": wave(4.0, 0.55, 1, 3.0), "water": wave(10.0, 0.5, 1)}, far(turn(7.0, 0.0, 1, 4.0), turn(24.0, 0.2, 1, 6.0), 0.08), near(turn(7.0, 0.5, 1, 4.0), turn(24.0, 0.7, 1, 6.0), 0.08), palps(wave(9.0, 0.0, 1, 6.0), wave(9.0, 0.5, 1, 6.0)), sp.boil(0.8, 2.0)))
    for title, back in (("cammina", 6.0), ("incede", 8.0), ("corre", 11.0), ("galoppa", 15.0)):          # le zampe vicine lavorano piu' indietro: davanti mancherebbe il ginocchio
        for foot, much in (("fn", 1.0), ("mn", 0.7), ("hn", 0.4)):
            made[title]["tracks"][f"{foot}.x"] = made[title]["tracks"][f"{foot}.x"] - much * back
        made[title]["tracks"]["fn.y"] = made[title]["tracks"]["fn.y"] * 0.55
    # Morde: si siede indietro e apre la vela fra le due zampe davanti, piena, altissima... e ci si butta dietro con tutto il corpo: le zampe calano lontano
    # davanti alla testa e l'acqua si abbatte come una cascata. Resta li' piantata, poi si tira indietro.
    do("morde", x=".1:4 .3:-26 .37:-29 .45:35 .5:38 .6:37 .78:12 .92:4 1.06:0", y=".1:-16 .3:24 .37:27 .45:-27 .5:-31 .6:-29 .78:-17 .92:4 1.06:0", roll=".1:7 .3:-22 .37:-25 .45:17 .52:14 .6:15 .78:3 1.06:0",
       *many(far(".12:6 .34:-16 .46:-24 .54:30 .64:14 .8:-6 1.0:0", ".12:14 .34:-34 .46:-46 .56:50 .68:-10 .82:12 1.02:0", 0.02), near(".12:6 .34:-14 .46:-22 .54:28 .64:14 .8:-6 1.0:0", ".12:14 .34:-30 .46:-42 .56:46 .68:-10 .82:12 1.02:0", 0.02), {"head": ".1:8 .33:-10 .45:12 .52:2 .6:4 .78:9 .95:0", "dome": ".1:4 .33:-9 .45:12 .52:3 .6:6 .78:-6 .95:0", "dome_lungo": ".3:.05 .45:-.08 .52:.03 .62:0", "water": ".32:10 .47:-15 .6:12 .76:-10 .92:5 1.1:0"},
             palps(".3:-16 .45:34 .62:30 .8:-10 1.0:0"), jaws(".3:0 .44:26 .62:22 .74:-8 .85:12 .95:0"), lids(".4:0 .45:.7 .56:.4 .64:0"), sp.boil(1.15, "0:1 .3:6 .5:9 .8:4 1.1:1"),
             {"gf_y": ".08:0 .2:50 .3:110 .37:116 .41:58 .45:-38 .62:-38 .72:-8 .86:0", "gf_x": ".08:0 .2:-6 .3:-60 .37:-68 .41:6 .45:46 .62:46 .86:0", "gf_g": ".08:0 .2:-60 .3:-140 .37:-150 .41:-100 .45:-14 .62:-12 .86:0",
              "ff_y": ".08:0 .2:36 .3:66 .37:70 .41:44 .45:-14 .64:-14 .74:6 .88:0", "ff_x": ".08:0 .3:-12 .37:-14 .41:22 .45:52 .64:52 .88:0", "ff_g": ".08:0 .3:-84 .37:-90 .41:-60 .45:-10 .64:-10 .88:0",
              "hn_x": ".36:0 .46:20 .7:20 .84:0", "hn_y": ".36:0 .41:10 .46:0 .7:0 .77:10 .84:0", "mn_x": ".38:0 .47:18 .74:18 .88:0", "mn_y": ".38:0 .425:10 .47:0 .74:0 .81:9 .88:0", "fn_x": ".1:0 .24:-12 .38:-12 .46:20 .78:20 .92:0", "fn_y": ".1:0 .17:8 .24:0 .38:0 .42:12 .46:0 .78:0 .85:10 .92:0"}))
    # Piomba: si accuccia, salta coi teli dietro spalancati, come una medusa, l'addome che le penzola; resta sospesa... e cade a piombo, schiacciata.
    do("piomba", x=".2:6 .34:-4 .44:-14 .6:-10 .68:20 .9:20 1.18:0", y=".14:-24 .3:-28 .4:24 .48:50 .62:55 .69:-34 .78:-38 .94:-12 1.06:3 1.2:0", roll=".2:-5 .32:-9 .44:6 .6:11 .69:-4 .84:4 1.06:0",
       *many(far(".28:8 .44:-16 .6:-10 .7:26 .86:8 1.08:0", ".28:16 .44:-40 .6:-54 .72:46 .9:12 1.12:0", 0.025), near(".28:8 .44:-14 .6:-10 .7:24 .86:8 1.08:0", ".28:16 .44:-36 .6:-50 .72:42 .9:12 1.12:0", 0.025), {"head": ".2:-8 .32:-6 .44:8 .6:15 .7:3 .86:9 1.06:0", "dome": ".3:5 .44:-11 .6:-4 .7:12 .8:-6 .94:2 1.06:0", "dome_lungo": ".3:-.07 .46:.07 .69:-.14 .8:.05 .94:0", "water": ".3:7 .44:-11 .6:8 .71:-14 .86:11 1.04:-6 1.25:0"},
             palps(".28:-12 .5:18 .7:-18 .9:0"), jaws(".4:0 .6:22 .7:-8 .85:0"), lids(".64:0 .69:.8 .78:0"), sp.boil(1.4, "0:1 .4:4 .7:11 1.0:4 1.4:1"), front(".34:0 .52:44 .6:36 .69:0 .9:0 .97:9 1.04:0", ".34:0 .52:6 .62:10 .69:22 .9:22 1.04:0", ".34:0 .52:10 .62:-10 .69:0"),
             {"fn_x": ".34:0 .52:-14 .69:-6 .9:-6 1.04:0", "fn_y": ".34:0 .52:46 .6:40 .69:0 .92:0 .98:9 1.04:0", "fn_g": ".34:0 .52:-30 .69:0", "mn_x": ".34:0 .52:-4 .69:4 .94:4 1.08:0", "mn_y": ".34:0 .52:46 .69:0 .94:0 1.01:9 1.08:0", "hn_x": ".34:0 .52:-24 .69:-8 .96:-8 1.1:0", "hn_y": ".34:0 .52:50 .69:0 .96:0 1.03:9 1.1:0", "hn_g": ".34:0 .52:40 .69:0"}))
    # Soffia: si alza e raccoglie, la cupola bolle da scoppiare; batte a terra le zampe davanti, e davanti a lei si alza un'onda alta come una casa che corre avanti.
    do("soffia", x=".12:-4 .26:-20 .345:16 .5:12 .75:3 .95:0", y=".12:-16 .26:24 .345:-27 .5:-22 .75:-4 .95:0", roll=".12:7 .26:-15 .345:11 .5:8 .75:0",
       *many(far(".24:-12 .35:24 .5:12 .72:-5 .95:0", ".24:-26 .36:44 .55:-14 .75:10 .98:0", 0.02), near(".24:-10 .35:22 .5:12 .72:-5 .95:0", ".24:-24 .36:40 .55:-14 .75:10 .98:0", 0.02), {"head": ".12:7 .26:-12 .345:15 .5:7 .75:0", "dome": ".12:4 .26:-8 .35:12 .5:3 .7:0", "dome_lungo": ".12:.03 .27:.13 .345:-.12 .45:.04 .6:0", "dome_largo": ".12:.01 .27:.05 .345:.02 .5:0", "water": ".1:7 .18:-7 .26:10 .36:-14 .5:11 .68:-6 .9:0"}, level(".26:4 .36:-10 .6:-9 1.0:0"),
             palps(".26:-22 .345:24 .5:16 .8:0"), jaws(".2:0 .34:26 .5:22 .7:0"), lids(".12:0 .2:.7 .3:.7 .345:0"), sp.boil(1.15, "0:2 .15:7 .28:13 .4:8 .7:3 1.1:1"), front(".1:0 .26:62 .31:48 .345:0 .66:0 .73:9 .8:0", ".1:0 .26:14 .345:22 .66:22 .8:0", ".1:0 .26:-52 .345:0"),
             {"fn_y": ".12:0 .26:26 .345:0 .7:0 .76:8 .82:0", "fn_x": ".12:0 .26:-10 .345:6 .7:6 .82:0", "fn_g": ".12:0 .26:-18 .345:0"}))
    # Posa: si china fino a terra, stende un velo d'acqua, lo liscia due volte con le zampe davanti e si raddrizza a guardarlo.
    do("posa", x=".24:6 .6:12 .95:0", y=".24:-16 .34:-26 .64:-24 .95:0", roll=".24:7 .34:13 .64:12 .8:-4 .98:0", *many(far(".34:12 .6:16 .8:-5 1.0:0", ".34:24 .6:30 .8:-10 1.02:0"), near(".34:10 .6:14 .8:-5 1.0:0", ".34:20 .6:26 .8:-10 1.02:0"), {"head": ".2:3 .34:10 .44:6 .52:10 .62:6 .8:-6 1.0:0", "dome": ".34:6 .44:2 .52:7 .64:4 .8:-5 1.0:0", "water": ".34:-9 .6:5 .8:6 1.0:0"},
                                                                                                          palps(".2:14 .32:30 .42:10 .52:28 .62:8 .9:0"), jaws(".3:8 .6:0"), lids(".8:0 .87:1 .96:0", 0.03), sp.boil(1.15, "0:1 .3:3 1.1:1"), front(".08:0 .2:24 .34:3 .44:9 .52:3 .6:9 .68:3 .78:14 .92:0", ".08:0 .2:14 .34:28 .43:6 .52:30 .61:8 .7:26 .92:0", ".08:0 .2:-26 .34:-14 .7:-14 .9:0", 0.25)))
    # Chiama: ritta sulle zampe di dietro, tutti i teli spalancati a ventaglio; li fa fremere tre volte, e la cupola ribolle.
    do("chiama", x=".12:4 .28:-26 .86:-24 1.12:0", y=".12:-20 .28:26 .4:20 .5:29 .6:21 .7:30 .8:22 .88:26 1.12:0", roll=".12:8 .28:-28 .4:-24 .5:-31 .6:-25 .7:-32 .8:-26 .9:-28 1.12:0",
       *many(far(".12:8 .28:-10 .42:22 .52:-8 .62:22 .72:-8 .86:14 1.1:0", ".12:14 .28:-50 .42:16 .52:-50 .62:16 .72:-52 .88:0 1.12:0", 0.025), near(".12:8 .28:14 .42:-8 .52:18 .62:-8 .72:20 .86:0 1.1:0", ".12:14 .28:30 .42:-46 .52:24 .62:-46 .72:26 .88:-20 1.12:0", 0.025), {"head": ".12:9 .28:12 .5:4 .7:12 .88:8 1.1:0", "dome": ".12:5 .28:-4 .4:3 .5:-5 .6:3 .7:-5 .9:2 1.1:0", "water": ".28:0 .4:-11 .5:11 .6:-11 .7:11 .84:-8 1.0:4 1.2:0", "dome_lungo": ".28:.05 .4:0 .5:.07 .6:0 .7:.07 .88:0"},
             palps(".28:34 .4:14 .5:34 .6:14 .7:34 .9:10 1.1:0"), jaws(".28:26 .88:24 1.0:0"), lids(".12:0 .17:1 .26:0"), sp.boil(1.3, "0:1 .25:8 .6:13 .9:9 1.3:1"),
             {"gf_y": ".14:0 .22:50 .3:112 .42:98 .52:118 .62:98 .72:118 .84:98 .93:44 1.02:0", "gf_x": ".14:0 .22:-6 .3:-62 .42:-44 .52:-68 .62:-44 .72:-68 .84:-48 .93:-10 1.02:0", "gf_g": ".14:0 .22:-60 .3:-140 .42:-118 .52:-150 .62:-118 .72:-150 .84:-116 1.0:0", "ff_y": ".14:0 .3:68 .42:68 .52:66 .62:68 .72:66 .86:56 1.04:0", "ff_x": ".14:0 .3:-14 .86:-12 1.04:0", "ff_g": ".14:0 .3:-84 .42:-92 .52:-78 .62:-92 .72:-78 .86:-70 1.02:0",
              "fn_y": ".16:0 .32:34 .42:28 .52:37 .62:28 .72:37 .88:26 1.06:0", "fn_x": ".16:0 .32:-4 .88:-4 1.06:0", "fn_g": ".16:0 .32:-52 .42:-38 .52:-58 .62:-38 .72:-58 .88:-36 1.04:0"}))
    # Incita: batte a terra le zampe davanti come il pettine di un telaio, tre colpi in fila, ogni volta con tutto il peso; l'ultimo e' il piu' alto.
    do("incita", x=".9:-10 1.04:12 1.3:0", y=".14:8 .24:-13 .4:8 .5:-14 .66:8 .76:-15 .92:18 1.04:-19 1.3:0", roll=".14:-7 .24:6 .4:-7 .5:6 .66:-7 .76:7 .92:-13 1.04:11 1.3:0", *many(far(".16:-6 .27:9 .42:-6 .53:9 .68:-6 .79:9 .93:-12 1.06:24 1.35:0", ".16:-10 .27:18 .42:-10 .53:18 .68:-10 .79:18 .94:-30 1.08:46 1.4:0", 0.02), near(".16:-6 .27:8 .42:-6 .53:8 .68:-6 .79:8 .93:-10 1.06:20 1.35:0", ".16:-10 .27:16 .42:-10 .53:16 .68:-10 .79:16 .94:-28 1.08:42 1.4:0", 0.02),
                                                                                                                                                 {"head": ".14:-5 .25:7 .4:-5 .51:7 .66:-5 .77:7 .92:-10 1.05:13 1.3:0", "dome": ".16:-6 .27:7 .42:-6 .53:7 .68:-6 .79:8 .93:-8 1.06:11 1.3:0", "water": ".16:6 .27:-9 .42:7 .53:-10 .68:7 .79:-10 .93:10 1.08:-14 1.25:7 1.5:0"}, palps(".24:16 .4:-6 .5:16 .66:-6 .76:16 1.0:28 1.3:0"), jaws(".9:0 1.02:24 1.2:0"), sp.boil(1.5, "0:1 .25:4 .75:6 1.05:9 1.5:1"),
                                                                                                                                                 front(".04:0 .15:32 .24:0 .3:0 .41:32 .5:0 .56:0 .67:34 .76:0 .82:0 .93:58 1.04:0", ".82:0 .93:12 1.04:18 1.2:18 1.34:0", ".04:0 .15:-26 .24:0 .3:0 .41:-26 .5:0 .56:0 .67:-26 .76:0 .82:0 .93:-44 1.04:0", 0.12)))
    # Colpito: si inarca di colpo, l'addome sbatte in avanti e l'acqua da un capo all'altro della cupola; poi si siede, e si ricompone, offesa.
    do("colpito", 0.95, x=".06:-14 .14:-28 .34:-22 .6:-6 .8:0", y=".05:7 .13:13 .24:-26 .4:-16 .6:-3 .8:0", roll=".06:-15 .14:-21 .26:8 .42:-5 .6:2 .8:0", *many(far(".07:22 .16:30 .28:-20 .44:9 .62:-3 .82:0", ".07:-26 .17:50 .3:-44 .46:20 .64:-8 .84:0", 0.02), near(".07:20 .16:27 .28:-18 .44:9 .62:-3 .82:0", ".07:-24 .17:46 .3:-40 .46:18 .64:-8 .84:0", 0.02),
                                                                                                                                     {"head": ".05:-20 .13:-22 .25:15 .4:-7 .58:3 .75:0", "dome": ".05:13 .14:-13 .26:10 .4:-5 .55:0", "dome_lungo": ".05:-.13 .13:.09 .24:-.1 .36:.03 .46:0", "water": ".06:14 .17:-17 .3:15 .45:-10 .62:6 .8:0"}, palps(".05:34 .16:-14 .3:8 .5:0"), jaws(".04:28 .2:18 .4:0"), lids(".02:1 .26:1 .4:.5 .55:0"), sp.boil(0.95, "0:3 .1:13 .35:7 .7:2 .95:1"),
                                                                                                                                     front(".04:0 .11:46 .22:22 .3:0", ".04:0 .11:4 .3:0", ".04:0 .11:-40 .3:0"),
                                                                                                                                     {"fn_x": ".06:0 .16:-18 .5:-18 .64:0", "fn_y": ".06:0 .11:9 .16:0 .5:0 .57:8 .64:0", "hn_x": ".05:0 .14:-24 .54:-24 .68:0", "hn_y": ".05:0 .095:10 .14:0 .54:0 .61:9 .68:0", "mn_x": ".05:0 .15:-20 .58:-20 .72:0", "mn_y": ".05:0 .1:9 .15:0 .58:0 .65:9 .72:0"}))
    # Schiva: si abbassa di colpo e scivola via di lato, le zampe davanti piegate sul petto; l'addome le sbanda dietro, alto.
    do("schiva", x=".06:6 .14:-40 .3:-43 .5:0", y=".05:10 .14:-28 .3:-34 .42:-8 .5:0", roll=".05:7 .14:-9 .3:-5 .42:5 .5:0", *many(far(".13:-12 .3:-14 .5:0", ".13:-34 .3:-30 .52:0", 0.012), near(".13:-10 .3:-12 .5:0", ".13:-28 .3:-24 .52:0", 0.012), {"head": ".05:-8 .13:16 .3:20 .42:-4 .5:0", "dome": ".06:-6 .15:15 .3:9 .42:-5 .52:0", "water": ".07:8 .15:-13 .3:9 .45:-4 .55:0", "dome_lungo": ".13:-.08 .3:-.04 .45:0"}, palps(".13:-20 .3:-18 .5:0"), lids(".08:0 .13:.6 .3:.6 .4:0"), sp.boil(0.55, "0:1 .14:7 .55:2"),
                                                                                                                 front(".02:0 .12:22 .3:20 .46:0", ".02:0 .12:-46 .3:-48 .46:0", ".02:0 .12:34 .3:36 .46:0"),
                                                                                                                 {"fn_x": ".04:0 .13:-46 .3:-46 .46:0", "fn_y": ".04:0 .08:12 .13:0 .3:0 .38:10 .46:0", "mn_x": ".04:0 .13:-38 .32:-38 .47:0", "mn_y": ".04:0 .08:10 .13:0 .32:0 .39:9 .47:0", "hn_x": ".04:0 .13:-34 .34:-34 .48:0", "hn_y": ".04:0 .08:10 .13:0 .34:0 .41:9 .48:0"}))
    # Torna indietro: si lascia portare dal vento coi teli di dietro aperti, l'addome che pende, e tocca terra una zampa dopo l'altra.
    do("balza", x="0:14 .4:0 .7:0", y="0:-14 .06:-18 .18:24 .3:34 .43:-18 .5:-22 .58:-5 .68:0", roll="0:-4 .14:8 .3:-10 .44:-6 .52:4 .62:0", *many(far("0:20 .16:28 .32:10 .46:-10 .66:0", "0:20 .16:40 .34:-10 .5:-18 .68:0", 0.02), near("0:18 .16:26 .32:10 .46:-10 .66:0", "0:18 .16:36 .34:-10 .5:-18 .68:0", 0.02), {"head": "0:-6 .14:10 .3:-9 .44:-4 .52:9 .64:0", "dome": "0:5 .16:-9 .32:-3 .45:11 .55:-4 .66:0", "water": "0:-9 .16:12 .32:-8 .46:-12 .58:6 .7:0", "dome_lungo": "0:-.05 .18:.06 .44:-.11 .55:.03 .66:0"}, palps("0:14 .2:-16 .45:14 .62:0"), lids(".36:0 .43:.7 .52:0"), sp.boil(0.7, "0:4 .2:4 .45:9 .7:2"),
                                                                                                             front(".05:0 .18:36 .32:28 .42:0", ".05:0 .18:-6 .42:0", ".05:0 .18:22 .42:0"),
                                                                                                             {"fn_y": ".06:0 .2:32 .33:24 .4:0", "fn_x": ".06:0 .2:-14 .4:0", "fn_g": ".06:0 .2:-14 .4:0", "mn_y": ".08:0 .22:30 .38:0", "hn_y": ".1:0 .23:28 .36:0", "hn_x": ".1:0 .23:-14 .36:0"}))
    # Cade: i teli si sgonfiano, le zampe si raccolgono; scende piano, dritta come una regina, si posa; la testa si piega, le antenne calano. L'acqua dondola ancora, si ferma, e cala.
    do("cade", x=".1:-5 .3:0 .6:4 1.0:4", y=".08:5 .3:-16 .55:-40 .7:-60 1.0:-60", roll=".08:-6 .24:-3 .5:2 .66:5 .74:3 .84:5 1.0:5", *many(far(".1:-8 .3:-10 .5:6 .72:74 .82:92 .9:86 1.0:90", ".1:-14 .3:20 .5:30 .72:40 .84:92 1.0:85", 0.015), near(".1:-8 .3:-10 .54:6 .77:80 .87:102 .94:96 1.0:100", ".1:-14 .3:18 .54:28 .75:30 .87:82 1.0:75", 0.015),
                                                                                                                           {"head": ".08:-10 .28:-4 .55:6 .72:20 .8:17 1.0:18", "dome": ".3:-1 .68:3 .78:1 1.0:2", "dome_lungo": ".4:0 .7:-.08 .8:-.04 1.0:-.06", "water": ".1:8 .28:-9 .48:8 .7:-10 .82:6 .92:-2 1.0:-1"}, level(".55:0 .85:-10 1.0:-14"), palps(".1:12 .5:-6 .72:-64 1.0:-60", ".1:12 .5:-6 .76:-78 1.0:-74"), jaws(".1:18 .4:4 .75:14 1.0:12"),
                                                                                                                           lids(".06:.8 .14:.3 .4:.5 .6:1 1.0:1", 0.04), sp.boil(1.0, "0:2 .3:3 .7:5 .85:1.5 1.0:.4"),
                                                                                                                           {"ff_x": ".16:0 .6:-26 1.0:-26", "ff_g": ".16:0 .6:58 1.0:58", "gf_x": ".14:0 .58:-22 1.0:-22", "gf_g": ".14:0 .58:86 1.0:86", "fn_x": ".2:0 .64:-10 1.0:-10", "fn_g": ".2:0 .64:-30 1.0:-30", "mn_x": ".24:0 .66:8 1.0:8", "mn_g": ".24:0 .66:-58 1.0:-58", "hn_x": ".26:0 .68:26 1.0:26", "hn_g": ".26:0 .68:-62 1.0:-62"}))
    do("si_rialza", 1.5, x="0:4 .5:2 1.0:-4 1.3:0", y="0:-60 .4:-60 .62:-44 .76:-48 1.0:-4 1.12:5 1.35:0", roll="0:5 .4:5 .6:-6 .78:0 1.0:-5 1.3:0", *many(far("0:90 .3:90 .5:54 .8:-16 1.05:6 1.35:0", "0:85 .3:85 .55:10 .82:-20 1.08:16 1.4:0", 0.03), near("0:100 .36:100 .56:56 .86:-14 1.1:6 1.38:0", "0:75 .36:75 .6:10 .88:-18 1.12:14 1.42:0", 0.03), {"head": "0:18 .34:18 .5:-4 .74:6 1.0:-9 1.35:0", "dome": "0:2 .4:2 .7:-2 1.0:0", "dome_lungo": "0:-.06 .4:-.06 .8:.04 1.05:0", "water": "0:-1 .4:-1 .62:9 .8:-8 1.02:8 1.25:-4 1.45:0"}, level("0:-14 .4:-14 .95:2 1.2:0"),
                                                                                                                                     palps("0:-60 .36:-60 .6:14 1.0:0", "0:-74 .36:-74 .64:14 1.0:0"), jaws("0:12 .4:12 .6:22 .9:0"), lids("0:1 .3:1 .46:.3 .56:.9 .66:0", 0.04), sp.boil(1.5, "0:.4 .5:3 .9:7 1.5:1"),
                                                                                                                                     {"ff_x": "0:-26 .5:-26 .72:0", "ff_g": "0:58 .5:58 .7:0", "ff_y": ".5:0 .62:22 .72:0", "gf_x": "0:-22 .58:-22 .8:0", "gf_g": "0:86 .58:86 .78:0", "gf_y": ".58:0 .7:18 .8:0", "fn_x": "0:-10 .54:-10 .76:0", "fn_g": "0:-30 .54:-30 .76:0", "mn_x": "0:8 .62:8 .84:0", "mn_g": "0:-58 .62:-58 .84:0", "hn_x": "0:26 .66:26 .9:0", "hn_g": "0:-62 .66:-62 .9:0"}))
    # Stanco: i teli molli, la cupola mezza vuota che si alza e si abbassa a fatica; le antenne trascinate; la testa cede e si riprende con dignita'.
    do("stanco", 4.4, loop=True, x="0:3 2.6:6 3.0:1 4.4:3", y=["0:-26 1.8:-31 2.7:-36 3.0:-22 3.5:-28 4.4:-26", wave(1.6, 0.0, 3)], roll="0:4 1.8:5 2.7:9 3.0:0 3.5:5 4.4:4", *many(far("0:58 1.8:66 2.7:76 3.05:20 3.6:50 4.4:58", "0:110 1.8:116 2.7:120 3.1:10 3.7:90 4.4:110", 0.06), near("0:-6 1.8:-9 2.7:-13 3.05:8 3.6:-2 4.4:-6", "0:-44 1.8:-52 2.7:-60 3.1:10 3.7:-34 4.4:-44", 0.06),
                                                                                                                                                                  {"head": "0:12 1.8:15 2.7:23 3.0:-4 3.5:11 4.4:12", "dome_lungo": lambda p: -0.05 + 0.045 * np.sin(3 * TAU * np.asarray(p)), "dome": wave(1.0, 0.1, 3, 1.0), "water": ["2.9:0 3.1:9 3.4:-6 3.8:0", wave(2.0, 0.3, 3)]}, level("0:-11 2.7:-14 3.1:-6 3.6:-11 4.4:-11"), palps("0:-14 2.7:-22 3.0:8 3.5:-12 4.4:-14"), jaws("0:10 2.7:16 3.0:4 4.4:10"), lids("0:.6 1.8:.75 2.4:1 2.85:1 3.0:.2 3.5:.5 4.4:.6", 0.05), sp.boil(4.4, 0.7, slow=0.4),
                                                                                                                                                                  {"ff_x": -8.0, "gf_x": -6.0, "hn_x": 8.0}))
    # Impaurito: si rannicchia piatta per terra, le zampe tirate strette davanti al muso come sbarre, le antenne arrotolate sopra; sbircia un attimo, e torna giu'.
    shake = lambda v, late=0.0: lambda p: v * np.sin(TAU * 24 * np.asarray(p) + late)
    do("teme", 1.8, loop=True, x=[-14.0, shake(0.7)], y=["0:-46 .7:-47 .82:-36 1.2:-35 1.34:-48 1.8:-46", shake(0.5, 1.0)], roll=["0:5 .7:5 .82:-2 1.2:-2 1.34:6 1.8:5", shake(0.4)], *many(far([-6.0, shake(0.8)], [-58.0, wave(6.0, 0.0, 1)]), near([0.0, shake(0.8, 1.0)], [-64.0, wave(6.0, 0.4, 1)]), {"head": ["0:16 .7:16 .82:4 1.2:4 1.34:18 1.8:16", shake(0.8, 1.0)], "dome": [7.0, shake(0.6)], "dome_lungo": -0.07, "water": shake(1.8)}, palps(-26.0), lids("0:.7 .7:.7 .82:0 1.2:0 1.32:.8 1.8:.7"), sp.boil(1.8, 3.0, slow=3.0),
                                                                                                                                         {"ff_x": -30.0, "ff_y": lambda p: -10.0 + 0.8 * np.sin(TAU * 24 * np.asarray(p)), "ff_g": 14.0, "gf_x": -30.0, "gf_y": lambda p: -30.0 + 0.8 * np.sin(TAU * 24 * np.asarray(p) + 1), "gf_g": 14.0, "fn_x": -14.0, "mn_x": 2.0, "hn_x": 12.0}))
    # Pronto: bassa, le zampe larghe piantate, il corpo che dondola avanti e indietro e l'addome alzato che gli fa da contrappeso; le zanne si aprono piano.
    do("pronto", 1.6, loop=True, x=wave(8.0, 0.0, 1), y="0:-24 .4:-29 .8:-23 1.2:-29 1.6:-24", roll="0:3 .4:6 .8:1 1.2:-3 1.6:3", *many(far(turn(5.0, 0.0, 1, -10.0), turn(14.0, 0.2, 1, -20.0), 0.06), near(turn(5.0, 0.5, 1, -9.0), turn(14.0, 0.7, 1, -18.0), 0.06), {"head": "0:-4 .4:-9 .8:-2 1.2:3 1.6:-4", "dome": wave(4.5, 0.3, 1, 9.0), "water": wave(7.0, 0.3, 1)}, palps(wave(10.0, 0.0, 2, 14.0), wave(10.0, 0.4, 2, 14.0)), jaws(lambda p: 12.0 + 10.0 * np.sin(2 * TAU * np.asarray(p))), {f"lid_{n}": 0.2 for n in ("one", "two", "far", "near", "low", "lower")}, sp.boil(1.6, 4.0, slow=1.2),
                                                                                                                          {"ff_x": 14.0, "ff_y": -8.0, "ff_g": -8.0, "gf_x": 18.0, "gf_y": -22.0, "gf_g": -8.0}, {"fn_x": -15.0, "mn_x": -8.0, "hn_x": -18.0}))
    # Contento: tamburella per terra con le zampe davanti, una e l'altra; il corpo molleggia, l'addome balla e l'acqua con lui.
    do("esulta", x=".12:4 .24:-4 .36:4 .48:-3 .62:0", y=".07:10 .14:-9 .22:11 .3:-10 .38:11 .46:-8 .54:5 .64:0", roll=".12:-5 .24:5 .36:-5 .48:4 .62:0", *many(far(".14:-8 .3:18 .46:-8 .62:0", ".14:-20 .3:40 .47:-18 .64:0", 0.02), near(".14:12 .3:-8 .46:12 .62:0", ".14:30 .3:-26 .47:20 .64:0", 0.02), {"head": ".12:7 .24:-6 .36:7 .48:-5 .62:0", "dome": ".09:-9 .2:10 .32:-10 .44:9 .56:-4 .66:0", "dome_lungo": ".07:.06 .14:-.08 .22:.07 .3:-.08 .38:.07 .46:-.06 .56:0", "water": ".09:14 .2:-15 .32:15 .44:-13 .56:7 .66:0"}, palps(".12:26 .24:-8 .36:26 .48:-6 .62:0", ".12:-8 .24:26 .36:-8 .48:22 .62:0"), jaws(".12:18 .24:2 .36:18 .48:4 .6:0"), lids(".2:0 .27:1 .38:1 .46:0"), sp.boil(0.66, "0:2 .2:14 .45:12 .66:2"),
                                                                                                            {"ff_y": ".02:0 .08:20 .14:0 .24:0 .3:20 .36:0 .44:0 .5:14 .56:0", "ff_g": ".02:0 .08:-16 .14:0 .24:0 .3:-16 .36:0", "gf_y": ".12:0 .18:20 .24:0 .34:0 .4:20 .46:0 .54:0", "gf_g": ".12:0 .18:-16 .24:0 .34:0 .4:-16 .46:0", "fn_y": ".12:0 .18:12 .24:0 .34:0 .4:12 .46:0", "mn_y": ".02:0 .08:10 .14:0 .24:0 .3:10 .36:0"}))
    # Vinto: si alza lentissima, apre un telo, poi l'altro, tiene la posa immobile con l'acqua in tempesta... e richiude tutto.
    do("trionfa", x=".12:4 .3:-18 .8:-17 1.05:0", y=".12:-20 .3:22 .5:30 .8:29 1.05:0", roll=".12:5 .3:-20 .5:-26 .8:-25 1.05:0", *many(far(".1:10 .32:-12 .5:-14 .8:-12 1.05:0", ".1:20 .32:-46 .5:-56 .8:-50 1.06:0", 0.03), near(".1:10 .32:26 .5:30 .8:28 1.05:0", ".1:20 .32:-20 .5:-34 .8:-30 1.06:0", 0.03), {"head": ".1:8 .32:-3 .5:-6 .8:-4 1.0:6 1.1:0", "dome": ".12:8 .34:-7 .5:-9 .8:-8 1.0:5 1.1:0", "dome_lungo": ".12:-.06 .3:.06 .8:.07 1.0:0", "water": ".2:-8 .36:11 .5:-11 .64:11 .78:-10 .95:6 1.12:0"},
                                                                                                              palps(".12:-8 .34:34 .8:32 1.05:0"), jaws(".3:26 .8:24 1.0:0"), lids(".1:0 .18:1 .34:1 .44:0"), sp.boil(1.12, "0:1 .35:12 .8:12 1.1:1"),
                                                                                                              {"gf_y": ".08:0 .18:50 .3:106 .5:120 .8:118 .9:50 .98:0", "gf_x": ".08:0 .18:-6 .3:-58 .5:-72 .8:-72 .9:-10 .98:0", "gf_g": ".08:0 .18:-60 .3:-140 .5:-156 .8:-158 .97:0", "ff_y": ".1:0 .3:60 .5:68 .8:67 1.0:0", "ff_x": ".1:0 .3:-14 .8:-16 1.0:0", "ff_g": ".1:0 .3:-80 .5:-90 .8:-90 .99:0", "fn_y": ".28:0 .46:36 .8:35 1.0:0", "fn_x": ".28:0 .46:-4 .8:-4 1.0:0", "fn_g": ".28:0 .46:-60 .8:-60 1.0:0"}))
    # Sussulta: scatta alta sulle punte, tutta stretta, le placche che si serrano; ricade seduta e si guarda attorno, un po' seccata.
    do("sussulta", x=".07:-12 .2:-6 .4:-3 .58:0", y=".07:24 .13:20 .22:-18 .34:-6 .58:0", roll=".07:-10 .2:5 .34:-3 .58:0", *many(far(".07:18 .2:26 .42:10 .59:0", ".08:-30 .2:36 .42:12 .59:0", 0.01), near(".07:16 .2:24 .42:10 .59:0", ".08:-28 .2:34 .42:12 .59:0", 0.01), {"head": ".06:-14 .16:8 .28:-6 .42:4 .57:0", "dome": ".06:9 .14:4 .23:-9 .34:4 .46:0", "dome_lungo": ".07:.08 .22:-.1 .34:.02 .46:0", "water": ".08:-13 .2:12 .34:-8 .5:0"}, palps(".06:24 .2:-16 .55:0"), jaws(".06:20 .2:0"), lids(".04:0 .08:1 .18:.2 .5:0"), sp.boil(0.6, "0:1 .1:11 .3:6 .6:1"),
                                                                                                    front(".03:0 .08:22 .2:0", ".03:0 .1:-22 .3:-22 .4:-10 .5:0", ".03:0 .1:16 .3:14 .5:0"), {"hn_x": ".03:0 .1:18 .32:18 .46:0", "hn_y": ".03:0 .065:8 .1:0 .32:0 .39:8 .46:0", "mn_x": ".03:0 .1:8 .34:8 .48:0", "fn_x": ".03:0 .1:-10 .3:-10 .44:0", "fn_y": ".03:0 .065:8 .1:0 .3:0 .37:8 .44:0"}))
    whens = {"cade": (".5:0 .7:1 1.0:1", [(0, 0), (1, 0)]), "si_rialza": ("0:1 .42:1 .56:0", [(0, 0), (.42, 0), (.56, 8), (1.5, 8)])}
    lies = {"cade": ".2:0 .68:1 1.0:1", "si_rialza": "0:1 .52:1 .84:0"}
    for title, clip in made.items():
        when, above = whens.get(title, (None, None))
        sp.level(clip, "water", "dome", most=7.0)
        sp.ground(r, shell, hull, clip, when=when, above=above, most=1.3 if clip.get("stride") else 1.2, tips=tips, lie=lies.get(title))
        for name in ("far", "near"):
            sp.limp(shell, clip, [f"{name}{k}" for k in range(1, 7)], room=9.0)
    sp.rising(made, r.bones, ("b1", "b2", "b3"), "dome", (172, 113), 28.0, 14.0, {"chiama": 5.0, "soffia": 4.0, "pronto": 2.0, "morde": 2.0, "piomba": 2.0, "trionfa": 4.0, "esulta": 3.0, "colpito": 3.0, "stanco": 0.4, "incita": 2.0})
    fold, ribs, claw = veil
    sp.low_knees(made, r.bones, r.feet)
    sp.drape(made, r.bones, "gf", "ff", fold, ribs, claw, {"morde": (0.12, 0.8), "chiama": (0.17, 0.98), "trionfa": (0.12, 0.93)})
    clip = made["morde"]                                            # la cascata: nasce sopra la testa, si rovescia in avanti e batte a terra
    at = np.linspace(0, clip["seconds"], len(clip["tracks"]["body.y"]))
    sp.put(clip, r.bones, "blade", np.interp(at, [.4, .455, .6, .78], [20, -20, -22, -26]), np.interp(at, [.4, .455, 1], [40, 7, 7]), turn=np.interp(at, [.4, .455, 1], [-46, 0, 0]))
    sp.big(clip, "blade", ".4:.8 .455:1.5 .5:1.36 .6:1.38 .68:.9 .74:.3 1.15:.3", ".4:.8 .455:1.2 .5:1.3 .6:1.28 .68:1.4 .74:1.5 1.15:1.5")
    clip = made["soffia"]
    at = np.linspace(0, clip["seconds"], len(clip["tracks"]["body.y"]))
    go = np.clip((at - 0.38) / 0.3, 0, 1)
    sp.put(clip, r.bones, "wave", -8.0 - 170.0 * go ** 1.2, 7.0)
    sp.big(clip, "wave", ".3:.12 .36:.84 .42:1.2 .56:1.2 .62:.95 .69:.4 1.15:.4", ".3:.8 .36:.95 .42:1.0 .56:1.15 .69:1.5 1.15:1.5")
    clip = made["posa"]
    at = np.linspace(0, clip["seconds"], len(clip["tracks"]["body.y"]))
    sp.put(clip, r.bones, "pool", 2.0, 5.0)
    sp.big(clip, "pool", ".28:.2 .36:1.2 .44:1.0 1.0:1.0 1.12:.1 1.15:.1", ".28:.3 .36:1.2 .44:1.5 .52:1.6 .6:1.9 1.0:1.9 1.12:1.2 1.15:1.2")
    sp.shown(made, "blade", {"morde": (0.405, 0.735)})
    sp.shown(made, "wave", {"soffia": (0.31, 0.685)})
    sp.shown(made, "pool", {"posa": (0.28, 1.12)})
    return made
