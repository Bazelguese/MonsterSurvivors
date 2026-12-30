"""Grillo lottatore, stadio 3: il campione che canta. Un vecchio maestro del ring: non spreca un passo, colpisce una volta sola e poi resta
immobile. Le ali a vetrata sono il suo palco: se le sfrega fitto e la criniera si accende.
Fermo accorda le ali; cammina col mantello che ondeggia; corre ad ali chiuse; galoppa planando. Morde con un affondo solo e lo tiene;
piomba coi due talloni avanti, appeso alle ali; soffia col mantice delle ali, una sforbiciata; posa con un inchino; chiama con una nota
lunga, testa al cielo; incita battendo il tempo come un direttore; incassa chiudendosi nelle ali; schiva alzando il mantello, come un torero;
torna indietro planando; cade in ginocchio e il sipario cala; si rialza e la criniera si riaccende da capo a fondo; esulta scalciando
all'indietro; vince col bis: tre strofe, ognuna piu' alta."""

import numpy as np

from rig_ant import touch
from rig_cricket import feet, flames, flicker, leash, scaled, settle, shut, writer
from rig_four import TAU, follow, gait, layers
from rig_moves import wave

NEAR = {"ear_near": 0.44, "ear_near2": 0.34, "ear_near3": 0.3}       # gradi: + = in avanti e giu', - = indietro
FAR = {"ear_far": 0.44, "ear_far2": 0.34, "ear_far3": 0.3}
LICKS = {"lick_n": (9.0, 0.16, 1.2, 0.1), "lick_f": (9.0, 0.16, 1.35, 0.5), "lick_c1": (8.0, 0.12, 1.1, 0.0), "lick_c2": (7.0, 0.12, 1.1, 0.2), "lick_c3": (7.0, 0.12, 1.1, 0.4), "lick_c4": (7.0, 0.12, 1.1, 0.6)}
CHAINS = [("ear_near", "ear_near2", "ear_near3"), ("ear_far", "ear_far2", "ear_far3")]
STATELY = (0.0, 0.5, 0.5, 0.0, 0.25, 0.75)          # quando si posa ogni zampa: fn, ff, hn, hf, mn, mf
MOST = {"all": 1.22, "mf": 1.5, "fn": 1.3, "hn": 1.1, "hf": 1.1}
HIND, HANDS, MID = ("hn", "hf"), ("fn", "ff"), ("mn", "mf")


def jaws(line):
    """Il baffo: + = si apre."""
    return {"jaw_near": line, "jaw_far": scaled(line, -0.8) if isinstance(line, str) else (lambda p: -0.8 * line(p))}


def wings(near, far=None, wide=None):
    """Le ali, dalla spalla: + = verso la testa, - = giu' sul dorso. La punta resta un poco indietro. wide = larghezza in piu' o in meno."""
    far = scaled(near, 1.15, 0.02) if far is None else far
    made = {"wing_near": near, "wing_far": far, "wing_near2": scaled(near, 0.14, 0.05), "wing_far2": scaled(far, 0.14, 0.05)}
    if wide is not None:
        made["wing_near_largo"], made["wing_far_largo"] = wide, wide
    return made


def song(size, rate, start, end, late=0.0):
    """Lo sfregamento: tante passate svelte fra start e end, che crescono e si spengono morbide."""
    def way(p):
        p = np.asarray(p, float)
        return size * np.sin(TAU * rate * (p - start) + late) * np.clip((p - start) / 0.06, 0, 1) * np.clip((end - p) / 0.06, 0, 1)
    return way


def rub(size, seconds, *spans, rate=11.0):
    """Le due ali una contro l'altra: spans = (da, a) in secondi."""
    made = {}
    for bone, much in (("wing_near", size), ("wing_far", -size), ("wing_near2", size * 0.4), ("wing_far2", -size * 0.4)):
        made[bone] = [song(much, rate * seconds, a / seconds, b / seconds) for a, b in spans]
    return layers(*({bone: one for bone, one in ((b, h[k]) for b, h in made.items())} for k in range(len(spans))))


def mane(line, fan=0.0):
    """La criniera: 0 = com'e' disegnata, 1 = alta il doppio, -0.6 = brace. Le lingue dietro arrivano un attimo dopo."""
    made = {"crest_lungo": line}
    for k in (1, 2, 3, 4):
        made[f"lick_c{k}_lungo"] = scaled(line, 0.45, 0.025 * k)
        if fan:
            made[f"lick_c{k}"] = scaled(line, fan * (1.0 if k % 2 else -0.6), 0.03 * k)
    return made


def clips(r, body, hull):
    made, do, hold = writer(r)
    near, far = (lambda how: follow(NEAR, how, 0.035)), (lambda how: follow(FAR, how, 0.035))
    # Fermo: respira largo, il mantello si apre e si chiude piano; una volta per giro accorda le ali, una passatina, e la criniera risponde.
    do("fermo", 4.8, near([wave(7.0, 0.1, 1), wave(2.5, 0.3, 3)]), far([wave(7.0, 0.35, 1), wave(2.5, 0.6, 3)]), jaws("0:0 1.4:0 1.6:9 2.0:0 4.8:0"), wings("0:0 1.2:-7 2.6:3 2.8:9 3.3:9 3.6:2 4.8:0", "0:0 1.2:-8 2.6:1 2.8:5 3.3:5 3.6:1 4.8:0"), rub(3.0, 4.8, (2.75, 3.3)), mane("0:0 2.7:0 3.1:.3 3.5:.22 4.2:0 4.8:0"), loop=True,
       y=wave(2.0, 0.2, 2, -1.5), roll=wave(0.9, 0.1, 1), chest=wave(1.6, 0.0, 2), head=["0:0 2.6:0 2.8:-4 3.3:-4 3.7:0 4.8:0", wave(1.2, 0.3, 2)], lid="1.0:0 1.07:1 1.16:0 2.7:0 2.8:.6 3.3:.6 3.4:0", hips=wave(1.0, 0.4, 2))
    # Cammina: passo da cerimonia. Il busto quasi fermo e alto, il mantello d'ali che ondeggia un tempo dopo le anche.
    made["cammina"] = gait(r, 1.0, STATELY, 0.6, 30.0, (15.0, 18.0), curl=(12.0, 8.0), y=wave(2.6, 0.1, 2, -2.0), x=wave(1.5, 0.0, 2), roll=wave(1.2, 0.2, 1, -2.0), hips=wave(3.0, 0.6, 1), chest=wave(1.5, 0.1, 2, -2.0), head=wave(1.6, 0.35, 2, 2.0),
                           **layers(near(wave(7.0, 0.2, 1, -4.0)), far(wave(7.0, 0.5, 1, -4.0)), {"wing_near": wave(5.0, 0.35, 1, -4.0), "wing_far": wave(5.0, 0.45, 1, -5.0), "wing_near2": wave(3.0, 0.55, 1), "wing_far2": wave(3.0, 0.65, 1)}))
    # Corre: chiude il mantello sul dorso e si allunga; passi lunghi, la criniera tirata indietro.
    made["corre"] = gait(r, 0.52, STATELY, 0.42, 46.0, (18.0, 22.0), curl=(20.0, 16.0), y=wave(4.0, 0.15, 2, -7.0), x=wave(2.0, 0.1, 2, 4.0), roll=wave(2.0, 0.25, 2, 6.0), hips=wave(3.5, 0.5, 2, -4.0), chest=wave(1.5, 0.4, 2, 3.0), head=wave(2.0, 0.45, 2, -5.0),
                         **layers(near(wave(6.0, 0.3, 2, -26.0)), far(wave(6.0, 0.4, 2, -32.0)), {"wing_near": wave(4.0, 0.3, 2, -34.0), "wing_far": wave(4.0, 0.4, 2, -46.0), "wing_near2": wave(3.0, 0.5, 2, -4.0), "wing_far2": wave(3.0, 0.6, 2, -5.0), "crest_lungo": 0.1, "lick_c1": wave(5.0, 0.2, 2, -22.0), "lick_c2": wave(5.0, 0.3, 2, -14.0), "lick_c3": wave(5.0, 0.4, 2, -12.0)}))
    # Incede: da élite: il campione sale sul ring: petto in fuori, le ali alzate come una mantella che si gonfia a ogni spallata, i baffi aperti, le antenne puntate su chi ha scelto.
    made["incede"] = gait(r, 0.7, STATELY, 0.5, 51.0, (17.0, 21.0), curl=(16.0, 12.0), y=wave(3.6, 0.1, 2, -4.0), x=wave(3.0, 0.1, 1, 3.0), roll=wave(3.4, 0.2, 1, -3.0), hips=wave(4.0, 0.6, 1), chest=wave(2.4, 0.1, 1, -5.0), head=wave(2.4, 0.35, 1, 5.0),
                          **layers(near(wave(5.0, 0.2, 2, 9.0)), far(wave(5.0, 0.35, 2, 9.0)), jaws(wave(3.0, 0.4, 2, 7.0)), {"wing_near": wave(8.0, 0.3, 1, 7.0), "wing_far": wave(8.0, 0.42, 1, 5.0), "wing_near2": wave(6.0, 0.5, 1, 2.0), "wing_far2": wave(6.0, 0.62, 1, 2.0)}, {"crest_lungo": wave(0.1, 0.2, 2, 0.16), "lick_c1": wave(5.0, 0.2, 2, -8.0), "lick_c2": wave(5.0, 0.3, 2, -5.0), "lick_c3": wave(5.0, 0.4, 2, -4.0)}))
    # Galoppa: balzi lunghi e una planata. Le zampe da salto spingono insieme, le ali si aprono per aria e si chiudono all'appoggio.
    made["galoppa"] = gait(r, 0.5, (0.5, 0.56, 0.0, 0.05, 0.42, 0.62), 0.28, 62.0, (20.0, 22.0), curl=(26.0, 24.0), y=wave(9.0, 0.45, 1, 0.0), x=wave(6.0, 0.35, 1, 2.0), roll=wave(6.0, 0.0, 1, 2.0), hips=wave(8.0, 0.3, 1), chest=wave(3.0, 0.2, 1), head=wave(5.0, 0.3, 1, -3.0),
                           **layers(near(wave(9.0, 0.2, 1, -22.0)), far(wave(9.0, 0.28, 1, -28.0)), {"wing_near": wave(17.0, 0.55, 1, -15.0), "wing_far": wave(18.0, 0.58, 1, -20.0), "wing_near2": wave(8.0, 0.75, 1), "wing_far2": wave(8.0, 0.78, 1), "lick_c1": wave(8.0, 0.2, 1, -18.0), "lick_c2": wave(7.0, 0.3, 1, -12.0)}))
    for title in ("cammina", "corre", "incede", "galoppa"):
        made[title]["tracks"]["mf.x"] += 12.0       # la zampetta in mezzo, lontana: appoggia un poco piu' avanti, se no si piega tutta
        hold(title, {})
    # Morde: un colpo solo. Chiude le ali e gli occhi, si raccoglie; un affondo dritto come una spada, CLAC; e resta li', immobile, a guardarlo cadere.
    do("morde", near(".2:-10 .34:-34 .46:-52 .52:20 .62:-6 .74:-10 1.1:0"), far(".2:-12 .34:-40 .46:-60 .52:10 .62:-10 .74:-14 1.1:0"), jaws(".2:4 .34:40 .43:46 .465:-16 .76:-13 .95:4 1.08:0"), wings(".2:-22 .34:-40 .44:-52 .5:-34 .6:-42 .76:-42 .94:6 1.06:0"), mane(".3:-.45 .42:-.3 .5:.9 .62:.5 .8:.2 1.0:0", -20.0),
       feet(HANDS, ".33:0 .39:34 .44:48 .78:48 .97:0", ".33:0 .38:18 .445:0 .78:0 .87:14 .97:0", 0.01), feet(MID, ".34:0 .45:28 .8:28 .98:0", ".34:0 .39:12 .455:0 .8:0 .88:10 .98:0", 0.01), feet(HIND, ".12:0 .24:-24 .84:-24 .98:0", ".12:0 .18:9 .24:0 .84:0 .91:10 .98:0", 0.03),
       x=".2:-16 .34:-26 .46:56 .52:50 .74:51 .9:14 1.06:0", y=".2:-12 .34:-20 .4:-8 .46:-20 .54:-16 .76:-16 .92:-3 1.06:0", roll=".2:-5 .34:-9 .46:12 .54:9 .76:9 .92:-3 1.06:0", chest=".34:-8 .46:9 .76:7 .94:-3 1.06:0", head=".2:10 .34:16 .42:-10 .46:8 .54:2 .76:2 .92:-3 1.06:0", reach=".34:4 .46:-12 .76:-9 .95:0",
       hips=".34:-9 .46:9 .76:7 1.0:0", squash=".34:.05 .46:-.07 .56:-.02 .76:-.02 .95:0", lid=".12:0 .22:1 .36:1 .41:0 .6:0 .68:.5 .82:.5 .95:0", fire=".34:.6 .47:1.6 .6:.9 .76:.8 1.0:1")
    # Piomba: salta alto, si appende alle ali spalancate, rovescia il corpo e arriva coi due talloni avanti; rimbalza e si posa composto.
    do("piomba", near(".18:10 .3:20 .42:-30 .56:-10 .7:34 .84:-8 1.1:0"), far(".18:6 .3:14 .42:-36 .56:-14 .7:26 .84:-10 1.1:0"), jaws(".6:0 .68:24 .78:-6 .95:0"), wings(".18:-20 .3:-44 .38:-60 .46:14 .56:22 .66:12 .74:-30 .9:8 1.1:-4 1.25:0"), mane(".28:-.4 .42:.5 .66:.3 .72:1.0 .9:.2 1.1:0", 14.0),
       front=".3:0 .36:1 .84:1 .93:0", back=".32:0 .38:1 .76:1 .86:0", tumble=".34:0 .5:.8 .7:.8 .84:0", hn_x=".34:0 .4:-34 .49:-4 .59:66 .69:150 .75:128 .91:0", hn_y=".34:0 .4:-24 .49:14 .59:34 .69:34 .75:16 .82:0 .93:0", hf_x=".35:0 .41:-30 .51:-4 .6:56 .71:136 .76:116 .92:0", hf_y=".35:0 .41:-22 .51:8 .61:22 .71:18 .76:8 .82:0 .94:0",
       fn_y=".36:0 .5:12 .74:16 .9:0", ff_y=".36:0 .5:12 .74:14 .9:0", mn_y=".36:0 .5:14 .74:10 .9:0", x=".18:-10 .29:-12 .44:4 .58:16 .69:42 .78:26 .9:8 1.05:0", y=".18:-16 .29:-24 .4:44 .5:66 .58:62 .69:30 .78:38 .84:22 .92:-16 1.0:-8 1.2:0", roll=".18:3 .29:7 .4:-20 .5:-40 .6:-54 .69:-62 .78:-46 .9:4 1.02:0", head=".29:-8 .42:14 .6:30 .69:40 .8:24 .92:-4 1.1:0", hips=".29:-8 .4:12 .6:-10 .69:12 .9:-4 1.1:0", chest=".29:4 .6:8 .69:4 .92:4 1.1:0",
       squash=".29:.08 .4:-.07 .58:0 .69:-.05 .9:.1 1.02:0", lid=".66:0 .7:.7 .82:0 .96:0 1.02:.5 1.2:0", fire=".29:.5 .4:1.4 .56:.8 .69:.9 .84:1.1 .92:.6 1.15:1")
    # Soffia: il mantice. Le ali vanno tutte indietro, poi una sforbiciata sola, svelta, e si chiudono avanti: la criniera vola dalla testa verso il nemico.
    do("soffia", near(".12:-8 .24:-30 .35:46 .5:30 .7:-6 1.0:0"), far(".12:-10 .24:-36 .35:36 .5:22 .7:-8 1.0:0"), jaws(".2:-8 .3:20 .36:40 .5:32 .68:0"), wings(".12:-20 .24:-62 .3:-50 .355:36 .42:20 .47:40 .56:32 .76:-8 .98:0", ".12:-24 .24:-76 .3:-60 .355:12 .42:26 .47:8 .56:16 .76:-10 .98:0", ".24:.06 .355:-.2 .5:-.1 .7:0"), mane(".1:.1 .24:-.35 .36:1.0 .5:.7 .7:-.3 .95:0"),
       {"crest": ".24:-8 .36:16 .5:12 .7:0", "lick_c1": ".24:-10 .36:52 .5:40 .72:-8 .95:0", "lick_c2": ".24:-10 .37:44 .5:34 .73:-8 .95:0", "lick_c3": ".24:-8 .38:30 .52:24 .74:-6 .95:0"}, feet(HANDS, ".26:0 .34:16 .6:16 .76:0", ".26:0 .3:12 .35:0 .6:0 .68:9 .76:0", 0.01),
       x=".12:-4 .24:-18 .355:22 .48:18 .72:-2 .95:0", y=".12:3 .24:7 .355:-15 .5:-13 .72:-2 .95:0", roll=".12:-4 .24:-13 .355:9 .5:8 .72:-2 .95:0", chest=".24:-8 .355:7 .5:6 .74:0", head=".12:-5 .24:-14 .355:10 .5:7 .72:-3 .95:0", reach=".24:4 .355:-7 .5:-5 .7:0", hips=".24:6 .355:-7 .5:-5 .76:0", puff=".12:.02 .24:.05 .355:-.02 .6:0", lid=".22:0 .28:.7 .345:0 .55:0 .62:.5 .78:0", fire=".24:.6 .36:1.7 .5:1.3 .7:.7 1.0:1")
    # Posa: l'inchino del campione. Un piede avanti, il petto a terra, le ali spalancate dietro; lascia li' la brace e risale piano.
    do("posa", near(".14:-14 .34:30 .54:26 .8:-6 1.08:0"), far(".14:-18 .34:20 .54:16 .8:-8 1.08:0"), jaws(".24:-8 .34:14 .5:14 .7:0"), wings(".12:-8 .24:-26 .36:4 .54:6 .8:-4 1.08:0", ".12:-8 .24:-34 .36:22 .54:24 .8:-4 1.08:0"), mane(".2:.1 .34:.9 .44:.5 .56:-.45 .8:-.3 1.06:0"), {"lick_c1": ".24:0 .36:34 .5:20 .7:0", "lick_c2": ".24:0 .37:26 .5:16 .7:0"},
       fn_x=".1:0 .22:22 .33:40 .72:40 .92:0", fn_y=".1:0 .22:26 .335:0 .72:0 .82:12 .92:0", mf_x=".2:0 .34:-8 .7:-8 .9:0", x=".14:-6 .24:-4 .35:16 .54:16 .8:3 1.05:0", y=".14:4 .24:6 .35:-26 .44:-24 .54:-25 .82:-3 1.05:0", roll=".14:-4 .24:-7 .35:15 .44:14 .54:15 .82:1 1.05:0", chest=".24:-5 .35:12 .54:13 .82:1 1.05:0", head=".24:-8 .35:14 .54:18 .7:8 .9:-2 1.08:0", hips=".24:3 .35:-9 .54:-9 .85:0", squash=".24:-.03 .35:.04 .5:.01 .8:0", lid=".28:0 .36:1 .6:1 .74:.3 .95:0", fire=".24:.9 .36:1.3 .56:.7 .85:.8 1.1:1")
    # Chiama: la nota lunga. Petto e testa al cielo, le ali dritte sopra il dorso che si sfregano fitte, sempre piu' forte; la criniera sale come una torcia.
    do("chiama", near(".2:12 .34:20 .86:30 .98:4 1.2:0"), far(".2:8 .34:14 .86:22 .98:-2 1.2:0"), jaws(".2:-6 .32:22 .84:34 .92:44 1.08:0"), wings(".12:-14 .2:-26 .31:46 .86:60 .93:-2 1.05:-14 1.24:0", ".12:-14 .2:-30 .31:28 .86:42 .93:6 1.05:-12 1.24:0"), rub(7.5, 1.3, (.28, .88)), mane(".2:-.35 .34:.2 .6:.6 .86:1.0 .94:1.15 1.1:.2 1.28:0", 5.0),
       x=".2:5 .32:-8 .86:-10 1.0:-4 1.2:0", y=".12:-6 .2:-13 .32:6 .86:9 .98:2 1.1:-3 1.24:0", roll=".2:4 .32:-10 .86:-13 1.0:-5 1.2:0", chest=".2:6 .32:-13 .86:-17 1.0:-5 1.2:0", head=[".2:10 .32:-16 .86:-22 1.0:-8 1.2:0", song(1.6, 14.0, .26, .66)], hips=".2:-4 .32:6 .86:7 1.1:0", puff=".2:.0 .34:.03 .86:.05 1.0:0", squash=".2:.05 .32:-.03 .86:-.03 1.05:.03 1.2:0", lid=".22:0 .34:1 .84:1 .96:0", fire=".2:.6 .34:1.1 .86:1.7 .96:1.4 1.2:1", ff_y=".22:0 .34:10 .86:14 1.02:0")
    # Incita: il direttore d'orchestra. Alza la zampa davanti e batte il tempo: uno, due, e sul tre le ali si spalancano di colpo.
    do("incita", near(".2:-12 .32:16 .5:-12 .62:18 .84:-26 1.0:36 1.2:12 1.45:0"), far(".2:-12 .32:8 .5:-16 .62:10 .84:-32 1.0:26 1.2:8 1.45:0"), jaws(".3:0 .34:16 .46:0 .6:0 .64:16 .76:0 .94:0 1.0:42 1.24:24 1.42:0"), wings(".2:-14 .34:-6 .5:-20 .64:-10 .86:-56 1.0:16 1.08:8 1.26:8 1.46:0", ".2:-18 .34:-8 .5:-26 .64:-12 .86:-70 1.0:28 1.08:20 1.26:18 1.46:0"), mane(".2:0 .34:.3 .5:0 .64:.4 .86:-.3 1.0:1.1 1.24:.5 1.46:0", 12.0),
       fn_x=".08:0 .2:78 .32:82 .5:76 .62:84 .84:66 .98:86 1.24:84 1.32:60 1.42:0", fn_y=".08:0 .13:40 .2:104 .32:52 .5:110 .62:52 .84:124 .98:58 1.24:64 1.34:34 1.42:0", x=".2:-6 .32:-2 .5:-7 .62:-1 .84:-12 1.0:10 1.24:8 1.44:0", y=".2:3 .32:-4 .5:4 .62:-5 .84:9 1.0:-8 1.12:-4 1.24:-5 1.44:0", roll=".2:-7 .32:-2 .5:-8 .62:-1 .84:-14 1.0:4 1.24:2 1.44:0", chest=".2:-4 .32:1 .5:-5 .62:2 .84:-9 1.0:5 1.24:3 1.44:0", head=".2:-8 .32:7 .5:-9 .62:9 .84:-14 1.0:5 1.24:0 1.44:0",
       hips=".84:7 1.0:-5 1.3:0", squash=".84:-.03 1.0:.05 1.14:0", lid=".3:0 .34:.7 .44:0 .6:0 .64:.7 .74:0 .82:1 .95:1 1.0:0", fire=".34:1.2 .5:.9 .64:1.3 .86:.6 1.0:1.8 1.26:1.3 1.5:1")
    # Colpito: il colpo gli chiude le ali addosso come un ventaglio e gli spegne la criniera; un ginocchio a terra, poi si ricompone con un colpo d'ali.
    do("colpito", 0.95, near(".06:42 .18:-34 .34:20 .54:26 .74:-8 .93:0"), far(".06:34 .18:-42 .34:12 .54:18 .74:-10 .93:0"), jaws(".05:36 .2:20 .4:4 .7:0"), wings(".07:-44 .18:-58 .4:-54 .58:-50 .7:16 .8:-6 .93:0", ".07:-30 .18:-78 .4:-70 .58:-66 .7:22 .8:-6 .93:0", ".07:-.3 .2:-.15 .5:0"), mane(".05:-.5 .16:-.7 .5:-.66 .7:.7 .84:.2 .94:0", -14.0), feet(HANDS + MID, ".05:0 .2:-26 .62:-26 .8:0", ".05:0 .12:9 .2:0 .62:0 .71:12 .8:0", 0.015), hn_x=".06:0 .2:-20 .64:-20 .82:0", hf_x=".08:0 .22:-22 .66:-22 .84:0", hn_y=".64:0 .73:10 .82:0", hf_y=".66:0 .75:10 .84:0",
       x=".06:-28 .18:-46 .32:-48 .56:-42 .72:-14 .9:0", y=".06:6 .16:0 .3:-29 .4:-27 .56:-29 .72:3 .92:0", roll=".06:-18 .15:-20 .3:12 .42:10 .56:12 .72:-6 .92:0", chest=".06:-8 .3:10 .56:12 .72:-5 .92:0", head=".05:-34 .14:-26 .3:20 .42:14 .56:22 .72:-10 .92:0", hips=".06:10 .3:-12 .56:-10 .74:4 .92:0", squash=".05:.05 .16:-.05 .31:.08 .44:.02 .7:-.04 .9:0", lid=".02:1 .52:1 .66:0", fire=".05:.5 .2:.3 .5:.35 .7:1.5 .93:1")
    # Schiva: il torero. Non salta: si gira di fianco, si fa alto e stretto, il mantello d'ali si alza tutto da una parte e il colpo passa; il piede dietro nemmeno si muove.
    do("schiva", near(".08:-10 .16:-12 .3:-4 .42:12 .54:0"), far(".08:-12 .16:-19 .3:-10 .42:8 .54:0"), jaws(".3:0 .4:14 .5:0"), wings(".05:-14 .15:60 .28:68 .38:20 .46:-10 .54:0", ".05:-16 .15:34 .28:40 .38:14 .46:-12 .54:0", ".05:0 .15:.12 .28:.12 .42:0"), mane(".13:.4 .3:.2 .5:0", -40.0), feet(HANDS + MID, ".04:0 .14:-24 .32:-24 .44:0", ".04:0 .09:9 .14:0 .32:0 .38:8 .44:0", 0.008),
       x=".05:4 .14:-40 .27:-44 .38:-12 .46:3 .54:0", y=".05:-5 .14:-14 .27:-16 .38:-4 .46:2 .54:0", roll=".05:3 .14:-17 .27:-20 .38:-4 .46:2 .54:0", chest=".14:-12 .27:-14 .4:0", head=".05:4 .14:20 .27:24 .38:6 .54:0", hips=".14:9 .27:8 .42:0", squash=".05:.04 .14:-.03 .27:.03 .4:0", lid=".08:0 .13:.6 .3:.6 .36:0", fire=".13:1.4 .28:1.1 .4:.8 .55:1")
    # Torna indietro: apre le ali e plana all'indietro, un colpo d'ala, e il mantello gli ricade addosso mentre posa i piedi.
    do("balza", near("0:-26 .16:26 .34:36 .46:-14 .69:0"), far("0:-30 .16:20 .34:28 .46:-18 .69:0"), jaws("0:10 .2:0"), wings("0:-30 .1:-54 .2:34 .3:14 .41:26 .5:-24 .6:-8 .69:0", "0:-36 .1:-66 .2:26 .3:6 .41:20 .5:-30 .6:-10 .69:0"), mane("0:.2 .14:-.2 .24:.5 .42:-.1 .54:.3 .69:0", 20.0), feet(HANDS + HIND + MID, "0:26 .1:26 .26:8 .41:-8 .52:-8 .66:0", "0:0 .1:0 .2:30 .3:34 .415:0", 0.006),
       x="0:30 .1:30 .24:8 .36:-10 .44:-14 .56:-6 .69:0", y="0:-10 .09:-22 .18:22 .27:36 .35:22 .43:-18 .52:-12 .69:0", roll="0:6 .1:8 .2:-14 .32:-10 .43:5 .54:3 .69:0", chest="0:3 .2:-8 .32:-5 .43:6 .69:0", head="0:-2 .1:-8 .2:8 .32:12 .43:-6 .69:0", hips="0:-6 .18:10 .43:-7 .6:0", squash="0:.04 .09:.09 .2:-.06 .43:.09 .54:0", lid=".4:0 .45:.7 .56:0", fire="0:.7 .1:.5 .2:1.6 .36:1.1 .43:.6 .6:1.1 .7:1")
    # Cade: resta in piedi un attimo di troppo, tenta una nota che si rompe; cede sulle ginocchia, il sipario delle ali cala, e la testa si posa.
    do("cade", near(".08:26 .2:-26 .34:-10 .5:0 1.0:0"), far(".08:20 .2:-32 .34:-14 .5:0 1.0:0"), jaws(".06:36 .2:10 .32:24 .5:4 1.0:8"), wings(".07:-34 .18:6 .3:10 .44:-52 .52:-64 .6:-58 1.0:-60", ".07:-40 .18:0 .3:4 .44:-64 .54:-84 .62:-76 1.0:-79"), rub(6.0, 1.0, (.17, .33), rate=14.0), mane("0:0 .06:-.4 .24:.2 .36:-.5 .56:-.72 1.0:-.72"),
       {"fn_x": ".28:0 .44:-36 1.0:-36", "fn_y": ".28:0 .36:8 .44:0", "ff_x": ".3:0 .46:30 1.0:30", "ff_y": ".3:0 .38:6 .46:0"}, mn_x=".3:0 .46:-14 1.0:-14", hn_x=".3:0 .4:-30 .56:-116 1.0:-118", hn_y=".3:0 .4:12 .54:0", hf_x=".34:0 .44:-24 .6:-96 1.0:-98", hf_y=".34:0 .44:12 .58:0", x=".07:-16 .2:-22 .32:-12 .46:4 .58:8 1.0:8", y=".07:4 .18:8 .28:2 .4:-38 .47:-33 .55:-40 1.0:-40", roll=".07:-12 .18:-14 .3:-6 .42:10 .5:7 .58:12 1.0:12", chest=".07:-6 .18:-10 .32:0 .46:20 .54:14 .62:19 1.0:19",
       head=".06:-28 .18:-16 .32:-20 .48:8 .56:22 .64:16 1.0:17", nod=".4:0 .56:8 1.0:8", hips=".18:6 .42:-14 .56:-10 1.0:-10", squash=".3:0 .42:.09 .5:.02 .6:.04 1.0:.04", lid=".02:.8 .14:.3 .3:.5 .44:1 1.0:1", fire="0:1 .08:.6 .24:.8 .4:.4 .6:.26 1.0:.22")
    # Si rialza: prima solo la testa; poi le ali fanno leva, si alza su un ginocchio, e una passata d'ali gli riaccende la criniera da capo a fondo.
    do("si_rialza", 1.35, near("0:0 .24:0 .46:-6 .78:-34 .96:14 1.2:0"), far("0:0 .24:0 .46:-14 .78:-40 .96:8 1.2:0"), jaws("0:8 .4:0 .8:-6 .96:30 1.2:0"), wings("0:-60 .2:-60 .34:-50 .5:-52 .7:-30 .8:24 1.02:24 1.16:-6 1.34:0", "0:-79 .2:-79 .34:-68 .5:-68 .7:-40 .8:2 1.02:2 1.16:-8 1.34:0"), rub(6.0, 1.35, (.78, 1.04)), mane("0:-.72 .5:-.7 .76:-.6 .9:.5 1.02:1.0 1.2:.2 1.34:0", 6.0),
       {"fn_x": "0:-36 .4:-36 .56:0", "fn_y": "0:0 .4:0 .48:12 .56:0", "ff_x": "0:30 .46:30 .62:0", "ff_y": "0:0 .46:0 .54:8 .62:0"}, mn_x="0:-14 .5:-14 .66:0", mn_y=".5:0 .58:10 .66:0", hn_x="0:-118 .4:-118 .6:0", hn_y="0:0 .44:0 .52:16 .6:0", hf_x="0:-98 .46:-98 .66:0", hf_y="0:0 .5:0 .58:16 .66:0", x="0:8 .3:10 .5:0 .7:-8 .9:-5 1.15:0", y="0:-40 .2:-40 .34:-36 .46:-40 .66:-14 .8:3 1.0:5 1.2:0", roll="0:12 .2:12 .4:2 .56:-10 .7:-4 .84:-8 1.02:-8 1.2:0", chest="0:19 .2:18 .36:6 .56:-4 .84:-10 1.02:-11 1.2:0",
       head="0:17 .14:17 .32:-12 .46:4 .62:14 .84:-14 1.02:-16 1.2:0", nod="0:8 .3:0", hips="0:-10 .4:-4 .6:8 .84:3 1.1:0", squash="0:.04 .46:.07 .66:-.02 .8:0", lid="0:1 .18:1 .3:.4 .46:.8 .66:.3 .8:1 1.0:1 1.1:0", fire="0:.22 .4:.3 .7:.5 .9:1.3 1.05:1.6 1.34:1")
    # Stanco: le ali gli pesano, posate sul dorso; il petto basso, la testa che cala e si riprende. Prova una passata e non esce niente.
    do("stanco", 3.8, near([84.0, wave(6.0, 0.2, 2)]), far([66.0, wave(6.0, 0.35, 2)]), jaws(wave(5.0, 0.3, 2, 8.0)), wings("0:-46 1.9:-50 2.3:-34 2.8:-34 3.1:-52 3.8:-46", "0:-58 1.9:-63 2.3:-46 2.8:-46 3.1:-66 3.8:-58"), rub(2.5, 3.8, (2.3, 2.8), rate=5.0), mane("0:-.5 2.3:-.55 2.55:-.36 2.9:-.6 3.8:-.5"), {"fn_x": 6.0, "ff_x": 6.0}, loop=True,
       x=[8.0, wave(1.5, 0.1, 2)], y=[-19.0, wave(3.0, 0.0, 2)], roll=[8.0, wave(1.2, 0.1, 2)], chest=[9.0, wave(2.4, 0.05, 2)], hips=[-8.0, wave(1.5, 0.3, 2)], head=["0:15 1.7:22 2.3:8 2.8:9 3.2:20 3.8:15", wave(2.0, 0.25, 2)], nod=6.0, squash=[0.02, wave(0.02, 0.5, 2)], lid="0:.55 1.5:.85 1.9:1 2.2:.5 2.8:.55 3.3:.9 3.8:.55", fire="0:.42 1.9:.34 2.5:.46 3.8:.42")
    # Impaurito: chi perde smette di cantare. Ali strette e basse che tremano, criniera ridotta a brace, si tira indietro sulle zampe da salto; e uno sguardo oltre l'ala.
    shake = lambda v, late=0.0: lambda p: v * np.sin(TAU * 17.0 * np.asarray(p) + late)
    do("teme", 1.6, near([-38.0, shake(1.5)]), far([-46.0, shake(1.5, 2.0)]), jaws("0:-10 1.6:-10"), {"wing_near": [-38.0, "0:0 .7:4 .9:-3 1.6:0", shake(2.4)], "wing_far": [-52.0, "0:0 .7:4 .9:-3 1.6:0", shake(2.4, 2.0)], "wing_near_largo": -0.42, "wing_far_largo": -0.38, "crest_lungo": [-0.55, wave(0.05, 0.0, 2)]}, {"fn_x": -12.0, "ff_x": -12.0, "mn_x": -8.0, "mf_x": -10.0}, loop=True,
       x=["0:-26 .7:-24 .9:-30 1.6:-26", shake(0.8, 1.0)], y=[-26.0, shake(0.6)], roll=["0:-11 .7:-9 .9:-13 1.6:-11", shake(0.4)], chest=-6.0, head=["0:20 .7:9 .9:25 1.6:20", shake(0.9, 1.5)], hips=[10.0, shake(0.8, 2.0)], reach="0:8 .7:3 .9:10 1.6:8", squash=0.05, lid="0:0 .3:0 .36:1 .44:0 .9:0 .96:.7 1.1:.7 1.2:0 1.6:0", fire=lambda p: 0.5 + 0.05 * np.sin(TAU * 2 * p))
    # Pronto: non si agita. Le ali salgono a mezz'asta, un piede batte il tempo, la criniera pulsa su ogni battuta; lo sguardo fermo.
    beat = lambda p: np.maximum(np.sin(TAU * 2 * np.asarray(p)), 0.0) ** 2
    do("pronto", 1.4, near(wave(9.0, 0.1, 1, 10.0)), far(wave(9.0, 0.4, 1, 6.0)), jaws(wave(5.0, 0.3, 2, 6.0)), {"wing_near": wave(5.0, 0.2, 1, 10.0), "wing_far": wave(5.0, 0.3, 1, 14.0), "wing_near2": wave(3.0, 0.4, 1), "wing_far2": wave(3.0, 0.5, 1), "crest_lungo": lambda p: 0.15 + 0.5 * beat(p - 0.06), "fn_y": lambda p: 13.0 * beat(p + 0.12), "fn_x": 8.0}, loop=True,
       x=wave(2.0, 0.25, 1, 4.0), y=wave(2.0, 0.1, 2, -7.0), roll=wave(1.2, 0.3, 1, -3.0), chest=wave(1.5, 0.2, 2, -4.0), head=wave(1.6, 0.6, 2, 6.0), hips=wave(1.5, 0.6, 2, 3.0), lid=0.18, fire=lambda p: 1.1 + 0.4 * beat(p - 0.05))
    # Contento: il calcio del campione. Si pianta davanti e scalcia all'indietro con tutte e due le zampe da salto; le fiamme disegnano l'arco.
    do("esulta", near(".1:14 .24:-34 .4:20 .64:0"), far(".1:10 .24:-40 .4:14 .64:0"), jaws(".2:0 .27:30 .38:10 .55:0"), wings(".1:-12 .22:-30 .3:-24 .42:16 .54:-4 .64:0"), mane(".1:-.2 .26:.8 .44:.2 .62:0", 14.0), hn_x=".1:0 .17:-26 .25:-104 .31:-96 .4:-20 .47:0", hn_y=".1:0 .17:44 .25:84 .31:80 .4:34 .47:0", hf_x=".12:0 .19:-20 .27:-88 .33:-80 .42:-16 .49:0", hf_y=".12:0 .19:38 .27:62 .33:58 .42:28 .49:0", mn_x=".12:0 .24:14 .46:0", mn_y=".12:0 .2:10 .28:12 .44:0",
       x=".1:-6 .24:14 .33:12 .5:-3 .65:0", y=".1:-15 .2:-2 .26:4 .34:0 .48:-14 .58:0", roll=".1:-4 .24:21 .32:18 .48:-5 .6:0", chest=".1:-2 .24:-9 .34:-7 .5:0", head=".1:6 .24:-20 .34:-14 .5:4 .62:0", hips=".1:-8 .25:14 .33:10 .5:-5 .62:0", squash=".1:.07 .24:-.05 .48:.07 .58:0", lid=".14:0 .22:.8 .36:.8 .44:0", fire=".1:.5 .25:1.9 .36:1.4 .5:.6 .66:1")
    # Vinto: il bis. Tre strofe corte, ognuna piu' in alto della prima, e sull'ultima le ali si spalancano a ventaglio e la criniera divampa.
    do("trionfa", near(".1:10 .24:-12 .36:8 .5:-8 .62:6 .78:12 1.0:10 1.12:0"), far(".1:6 .24:-16 .36:4 .5:-14 .62:2 .78:4 1.0:3 1.12:0"), jaws(".14:0 .22:18 .32:0 .42:0 .5:24 .58:0 .7:46 .96:36 1.08:0"), wings(".08:-14 .16:20 .29:20 .36:-22 .44:42 .57:42 .64:-40 .73:12 .8:4 .98:4 1.05:-10 1.12:0", ".08:-14 .16:4 .29:4 .36:-26 .44:25 .57:25 .64:-52 .73:68 .8:58 .98:60 1.05:4 1.12:0", ".6:0 .72:.14 .98:.12 1.1:0"),
       rub(6.0, 1.12, (.14, .3), (.42, .58)), rub(3.0, 1.12, (.72, 1.0), rate=14.0), mane(".1:-.2 .22:.4 .35:0 .5:.75 .62:0 .75:1.35 .96:1.1 1.12:0", 7.0), fn_x=".6:0 .74:30 .96:28 1.08:0", fn_y=".6:0 .74:44 .96:40 1.08:0",
       x=".1:-3 .22:0 .36:-4 .5:-2 .62:-6 .75:-10 .97:-9 1.1:0", y=".1:-9 .2:-2 .3:-3 .37:-12 .48:4 .57:3 .64:-16 .75:14 .85:11 .97:12 1.05:-6 1.12:0", roll=".1:3 .2:-3 .37:4 .48:-9 .57:-8 .64:6 .75:-24 .97:-22 1.06:2 1.12:0", chest=".1:3 .2:-5 .37:4 .48:-9 .64:6 .75:-14 .97:-13 1.07:0", head=".1:7 .2:-7 .36:9 .48:-12 .63:12 .75:-14 .97:-10 1.07:2 1.12:0", hips=".37:-3 .48:3 .64:-7 .75:10 .97:9 1.08:0", squash=".1:.03 .37:.04 .64:.07 .75:-.06 .97:-.03 1.05:.05 1.12:0", lid=".16:0 .2:1 .28:1 .34:0 .44:0 .48:1 .56:1 .62:0 .72:.9 .96:.9 1.04:0", fire=".1:.7 .22:1.2 .36:.8 .5:1.5 .63:.6 .75:2.0 .97:1.6 1.12:1")
    # Sussulta: un'ala sola scatta su come uno scudo, le antenne tirate indietro che tornano una dopo l'altra; il resto di lui non si e' mosso quasi.
    do("sussulta", near(".05:-14 .13:-18 .24:-14 .36:9 .46:-3 .58:0"), far(".05:-18 .13:-25 .36:-19 .48:7 .58:0"), jaws(".1:-12 .4:-8 .56:0"), wings(".05:-10 .13:50 .24:44 .42:44 .52:-6 .59:0", ".05:-12 .13:-44 .24:-38 .42:-38 .52:-6 .59:0"), mane(".07:.9 .16:-.3 .3:.15 .5:0", 24.0), fn_x=".04:0 .12:-10 .42:-10 .55:0", fn_y=".04:0 .1:26 .16:30 .4:28 .55:0",
       x=".06:-12 .13:-17 .24:-12 .42:-11 .58:0", y=".05:5 .13:-13 .24:-9 .42:-10 .58:0", roll=".06:-9 .13:-4 .24:-6 .42:-5 .58:0", chest=".06:-8 .13:2 .4:0", head=".05:-16 .13:10 .24:4 .33:4 .4:-5 .58:0", hips=".13:7 .42:5 .58:0", squash=".05:-.05 .13:.08 .24:.02 .5:0", lid=".03:1 .08:0", fire=".06:1.7 .15:.6 .3:1.1 .58:1")
    down = {"cade": "0:0 .34:0 .56:1 1.0:1", "si_rialza": "0:1 .24:1 .46:0"}
    for title, clip in made.items():
        flat = {"cade": ".4:0 .5:1 1.0:1", "si_rialza": "0:1 .3:1 .5:0"}.get(title)
        touch(body, clip, hull, when=flat, above=0.0 if flat else None)
        leash(body, clip, MOST)
        settle(body, clip, CHAINS, when=down.get(title), room=14.0)
        flames(body, clip, {"hn": "fire_n", "hf": "fire_f"}, title)
        flicker(clip, LICKS)
        shut(clip)
        for key in ("fire", "carried"):
            clip.pop(key, None)
    return made
