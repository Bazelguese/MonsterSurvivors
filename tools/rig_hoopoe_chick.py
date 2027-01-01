"""Upupa, stadio 1: un pulcino curioso con la testa a piccone, che pesa quanto lui. Tutto passa dal becco: becchetta, fruga, si
pianta, ci si appoggia quando e' stanco. L'umore lo dice la cresta: piatta = paura, a ventaglio = sorpresa o gioia.
Colpisce a due beccate, piomba a freccia e resta piantato, soffia un getto dritto dal becco, posa scavando e poi ci si siede,
chiama con tre inchini (up, up, up), schiva appiattendosi a terra, vola a farfalla, cade di schiena con le zampe all'aria."""

import numpy as np

from rig_float import off_ground
from rig_four import TAU, follow, gait, layers, rise
from rig_hoopoe import bob, embers, folded, writer
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_moves import wave

# Le lingue ripiegate dietro la fiamma: di quanto girano e quanto crescono a ventaglio tutto aperto.
FAN = {"fan1": (23.0, 0.86), "fan2": (46.0, 0.80), "fan3": (69.0, 0.70), "fan4": (-24.0, 0.74)}
FIRE = {"crest1": (1.6, 0.015, 0.9, 0.0), "crest2": (3.2, 0.03, 1.1, 0.18), "crest3": (6.0, 0.07, 1.3, 0.36), "tuft1": (4.0, 0.08, 1.5, 0.5),
        "tuft2": (5.0, 0.08, 1.7, 0.1), "lick1": (4.5, 0.08, 1.4, 0.25), "lick2": (5.0, 0.08, 1.6, 0.6),
        "fan1": (3.0, 0.03, 1.5, 0.1), "fan2": (3.0, 0.03, 1.4, 0.4), "fan3": (3.0, 0.03, 1.6, 0.7), "fan4": (3.0, 0.03, 1.5, 0.9)}


def crest(how, lag=0.02):
    """La fiamma intera: gradi, + = in avanti, - = giu' sulla schiena; la punta arriva dopo."""
    return follow({"crest1": 0.5, "crest2": 0.32, "crest3": 0.3}, how, lag)


def flap(how, lag=0.012):
    """L'ala vicina: gradi, + = alzata, - = giu' e in avanti."""
    return follow({"wing1": 0.8, "wing2": 0.35}, how, lag)


def smooth_in(fan):
    """Le lingue sono gia' quasi intere quando cominciano ad aprirsi (da chiuse stanno nascoste dietro la fiamma)."""
    u = np.clip(fan * 1.9, 0, 1)
    return u * u * (3 - 2 * u) * (0.94 + 0.06 * np.clip(fan, 0, 1.2))


def beats(times, much, middle):
    return lambda p: middle + much * np.sin(TAU * times * p)


def finish(title, clip, lines):
    n = len(clip["tracks"]["body.x"])
    fan = lines.get("fan", np.zeros(n))
    for bone, (degrees, big) in FAN.items():
        clip["tracks"][f"{bone}.giro"] = degrees * np.clip(fan, 0, 1.3)
        folded(clip, bone, big * smooth_in(fan))
    # Aprendosi, anche la fiamma e i ciuffi davanti si allargano.
    for bone, share in (("crest1", 2.0), ("tuft1", 10.0), ("tuft2", 14.0), ("lick1", -8.0), ("lick2", -10.0)):
        clip["tracks"][f"{bone}.giro"] = np.asarray(clip["tracks"].get(f"{bone}.giro", 0.0), float) + share * fan
    folded(clip, "wingf", lines.get("far", np.zeros(n)))
    embers(clip, FIRE, lines.get("fire", np.ones(n)))


# Il fondo della pancia e delle piume di coscia: accucciandosi non deve passare sotto terra.
BELLY = [((100, 200), "chest"), ((92, 214), "body"), ((112, 212), "body"), ((150, 231), "body"), ((176, 231), "body"), ((188, 222), "body"), ((221, 3), "crest3"), ((190, 150), "body"), ((186, 172), "body"), ((168, 146), "chest")]


def clips(r, bones, legs, picture):
    made, do = writer(r, finish)
    # Fermo: ascolta per terra con la testa di lato, tac tac tac, tira su qualcosa, guarda in alto: e la cresta gli si apre un po'.
    do("fermo", 5.2, loop=True, extra={"fan": "0:0 3.05:0 3.3:.6 3.6:.5 4.1:.45 4.55:0 5.2:0"},
       y=[wave(1.0, 0.0, 3), "0:0 1.3:0 1.6:-9 2.55:-9 2.9:0"], kneel="0:0 .7:0 1.0:8 1.3:8 1.6:29 2.5:29 2.85:-3 3.1:0", chest=[wave(1.2, 0.1, 3), "0:0 1.3:0 1.6:5 2.5:5 2.8:0"],
       neck="0:0 .7:-3 1.3:-3 1.6:4 1.72:9 1.86:1 2.0:9 2.14:1 2.28:10 2.42:3 2.55:5 2.8:-8 3.0:0", head="0:0 .3:0 .5:-7 .75:-7 .95:10 1.3:10 1.6:-3 1.72:4 1.86:-8 2.0:4 2.14:-8 2.28:5 2.42:-4 2.55:0 2.8:-16 3.3:-14 3.7:-12 4.1:-2 5.2:0",
       **crest("0:0 1.3:0 1.65:9 2.5:6 2.85:-12 3.15:4 4.1:3 4.6:0"), jaw="0:0 2.28:0 2.42:7 2.6:3 2.75:3 2.85:9 2.95:0 3.02:7 3.12:0", tail1="0:0 1.3:0 1.6:9 1.76:3 1.95:10 2.15:4 2.35:9 2.8:-8 3.1:0 4.2:0 4.3:-6 4.4:5 4.5:-4 4.62:0", **flap("0:0 2.7:0 2.85:12 3.0:-2 3.15:0 4.2:0 4.3:8 4.42:0"),
       lid="0:0 .32:0 .38:1 .46:0 1.66:.0 2.3:0 3.55:0 3.61:1 3.69:0 3.8:0 3.86:1 3.94:0")
    # Va: passetti corti; la testa resta indietro e poi scatta, e la fiamma le dondola dietro.
    made["cammina"] = gait(r, 0.58, (0.0, 0.5), 0.6, 26.0, 9.0, curl=18.0, late=0.8, y=wave(1.8, 0.1, 2, 1.0), kneel=wave(2.0, 0.3, 2, 5.0), neck=lambda p: bob(-7.0)(p), head=lambda p: bob(5.0)(p) - 3.0, head_x=bob(3.4), **crest(wave(6.0, 0.35, 2, -2.0), 0.05), tail1=wave(5.0, 0.2, 2, 2.0), **flap(wave(2.0, 0.1, 2)))
    finish("cammina", made["cammina"], {})
    # Corre: becco avanti, cresta piatta, zampette fitte, e le ali un po' aperte per non cadere.
    made["corre"] = gait(r, 0.32, (0.0, 0.5), 0.36, 38.0, 14.0, curl=34.0, late=0.8, y=wave(4.0, 0.12, 2, 3.0), kneel=wave(3.0, 0.3, 2, 20.0), neck=wave(3.0, 0.1, 2, -6.0), head=wave(3.0, 0.2, 2, -13.0), **crest(wave(5.0, 0.35, 2, -26.0), 0.03), tail1=wave(8.0, 0.2, 2, -8.0), **flap(beats(2, 10.0, 20.0)))
    finish("corre", made["corre"], {})
    # Galoppa: vola a farfalla, come le upupe vere: due colpi d'ala larghi e molli, un tuffetto a ali chiuse, e su di nuovo.
    air = "0:8 .15:80 .32:-40 .47:76 .64:-38 .8:-6 1.0:8"
    late_air = "0:22 .15:106 .32:-8 .47:102 .64:-6 .8:12 1.0:22"
    do("galoppa", 1.0, loop=True, extra={"far": 1.0}, y="0:26 .16:18 .32:36 .46:31 .62:48 .8:40 1.0:26", kneel="0:34 .16:26 .32:12 .46:20 .62:8 .8:28 1.0:34", front=1.0, back=1.0, tumble=1.0, hn_g=wave(6.0, 0.2, 2, -34.0), hf_g=wave(6.0, 0.4, 2, -28.0), hn_x=-16.0, hf_x=-20.0, hn_y=2.0, hf_y=8.0,
       neck="0:-6 .32:-4 .62:-2 1.0:-6", head="0:-22 .16:-16 .32:-12 .46:-14 .62:-8 .8:-20 1.0:-22", **crest("0:-20 .16:-8 .32:-26 .46:-10 .62:-26 .8:-18 1.0:-20", 0.04), **follow({"wing1": 1.0, "wing2": 0.4}, air, 0.03), wingf=late_air, tail1="0:6 .3:-14 .44:4 .58:-14 .8:8 1.0:6")
    made["galoppa"]["stride"] = 980.0
    # Colpisce: due beccate. La prima assaggia; per la seconda si rizza tutto, picchia, resta infilzato, tira, e viene via di colpo.
    do("morde", extra={"fan": ".76:0 .86:1 .95:.8 1.1:0"}, x=".12:7 .2:2 .34:-9 .46:26 .7:24 .8:-7 .94:-2 1.05:0", y=".12:-8 .2:2 .34:8 .46:0 .54:0 .6:-1 .66:1 .72:-3 .82:7 .94:-3 1.02:0", kneel=".04:-3 .12:18 .2:6 .34:-20 .45:23 .56:25 .7:23 .82:-16 .95:4 1.06:0", chest=".12:4 .34:-8 .46:8 .72:7 .82:-6 .96:0", neck=".04:-6 .12:8 .2:0 .34:-15 .46:9 .58:5 .66:11 .72:6 .82:-14 .95:3 1.05:0",
       head=".04:-6 .12:5 .2:0 .34:-20 .46:-1 .57:4 .65:-6 .72:3 .82:-22 .94:5 1.05:0", **crest(".12:8 .2:-4 .34:-14 .47:22 .58:4 .7:9 .84:-14 .95:7 1.07:0"), jaw=".78:0 .84:14 .93:0", tail1=".12:8 .34:-12 .46:18 .6:8 .82:-12 .96:0", **flap(".34:40 .46:-8 .6:10 .67:34 .73:8 .83:60 .94:-4 1.05:0"), lid=".42:0 .46:.8 .72:.7 .8:0")
    # Piomba: sale frullando, chiude tutto, si gira a becco in giu' come una freccia e si pianta: le zampe scalciano, poi ricade seduto.
    do("piomba", extra={"fan": ".12:0 .3:.5 .42:0 .9:0 1.02:.9 1.16:.5 1.3:0", "far": ".26:0 .32:1 .5:1 .56:0"}, y=".14:-10 .28:-14 .38:32 .5:64 .57:62 .68:6 .84:8 .9:22 1.0:-8 1.12:3 1.25:0", x=".28:-6 .5:2 .68:20 .84:20 1.0:4 1.2:0", kneel=".14:8 .28:12 .4:-12 .5:-4 .62:92 .84:90 .92:40 1.0:-10 1.14:0", front=".29:0 .32:1 .95:1 1.0:0", back=".29:0 .32:1 .95:1 1.0:0", tumble=".29:0 .4:1 .92:1 1.0:0",
       hn_g=".3:0 .4:-30 .62:-40 .7:20 .76:-44 .82:22 .9:-10 1.0:0", hf_g=".3:0 .4:-26 .62:-34 .7:-44 .76:20 .82:-40 .9:-10 1.0:0", hn_x=".5:0 .66:-6 .7:8 .76:-10 .82:8 .92:0", hf_x=".5:0 .66:-6 .7:-10 .76:8 .82:-8 .92:0", chest=".28:6 .4:-6 .6:0 1.0:6 1.12:0", neck=".28:8 .4:-10 .6:-6 .68:-14 .84:-10 1.0:12 1.12:-3 1.24:0", head=".28:8 .4:-14 .56:-26 .68:-26 .84:-24 .92:-24 1.0:14 1.12:-6 1.26:0",
       **crest(".28:-12 .4:10 .5:14 .62:-20 .68:-24 .74:14 .84:-4 .92:-30 1.02:16 1.16:-3 1.28:0"), **flap(".28:-20 .33:70 .38:-30 .43:70 .48:-26 .54:10 .6:0 .84:0 .92:60 1.02:-10 1.14:0"), wingf=".28:-20 .33:70 .38:-30 .43:70 .48:-26 .54:10", tail1=".28:10 .4:-14 .68:-10 .76:14 .9:-12 1.02:14 1.16:0", lid=".6:0 .68:1 .8:1 .88:0 1.0:.8 1.08:0")
    # Soffia: aspira (il petto si gonfia e la fiamma gli rientra in testa), apre il becco e il fuoco parte dritto: dietro, la cresta fa da scarico.
    do("soffia", extra={"fire": ".24:.2 .34:2.4 .6:2.2 .8:1 1.15:1"}, x=".24:-9 .33:10 .42:1 .6:-2 .8:-3 1.0:0", y=".24:-6 .33:3 .4:-3 .6:-3 .8:0", kneel=".24:-14 .33:16 .42:9 .6:9 .8:-3 1.0:0", chest=".24:-10 .33:7 .6:4 .8:0", chest_largo=".2:.17 .26:.18 .34:-.06 .6:-.05 .8:0", neck=".24:4 .33:-7 .6:-7 .82:2 1.0:0", head=[".24:27 .33:-40 .42:-30 .6:-30 .8:5 1.0:0", ".38~.6:0:1.6:.04"], jaw=".24:0 .3:3 .35:20 .58:18 .7:0",
       **crest([".24:12 .35:-6 .6:-4 .8:6 1.0:0", ".36~.6:0:3:.045"]), crest1_lungo=".24:-.3 .28:-.32 .36:.1 .58:.08 .8:0", crest2_lungo=".24:-.36 .28:-.38 .38:.2 .58:.16 .82:0", crest3_lungo=".24:-.3 .28:-.3 .39:.36 .58:.3 .84:0", lick1_lungo=".24:-.3 .36:.3 .58:.26 .8:0", lick2_lungo=".24:-.3 .36:.35 .58:.3 .8:0", tail1=".24:12 .34:-12 .6:-8 .82:0", **flap(".24:14 .34:52 .42:36 .6:42 .82:-3 1.0:0"), lid=".2:.7 .28:.7 .34:.35 .58:.35 .68:0",
       hn_x=".24:0 .32:-9 .8:-9 .94:0", hn_y=".24:0 .28:5 .32:0 .8:0 .87:5 .94:0")
    # Posa: tre colpetti in tondo per fare la buca, una raspata con la zampa, e ci si siede sopra a covarla.
    do("posa", extra={"fan": ".7:0 .82:.5 .95:.4 1.1:0"}, x=".1:5 .46:5 .66:9 .92:9 1.08:0", y=".1:-10 .44:-10 .54:4 .65:-20 .72:-16 .8:-20 .92:-19 1.08:0", kneel=".09:29 .42:29 .54:0 .65:-5 1.0:0", chest=".09:5 .42:5 .54:0", neck=".05:2 .11:9 .18:1 .25:9 .32:1 .39:9 .46:0 .55:-5 .66:0 .9:0 1.04:0", head=".05:-4 .11:3 .18:-8 .25:3 .32:-8 .39:4 .46:-6 .55:-12 .66:10 .9:10 1.04:0", **crest(".11:9 .39:9 .54:-10 .66:6 .9:3 1.06:0"),
       body_largo=".56:0 .65:.14 .72:.09 .8:.14 .92:.12 1.06:0", body_lungo=".56:0 .65:-.09 .8:-.08 .92:-.08 1.06:0", tail1=".1:8 .4:6 .54:-10 .65:14 .72:-6 .79:14 .86:-4 .93:4 1.04:0", **flap(".54:34 .66:14 .73:24 .8:12 .92:14 1.05:0"), hn_x=".42:0 .47:10 .52:-12 .58:0", hn_y=".42:0 .45:7 .48:0 .52:0 .55:6 .58:0", lid=".62:0 .7:1 .92:1 1.0:0")
    # Chiama: up, up, up: il collo gonfio, il becco contro il petto, e a ogni verso la cresta si apre di piu'.
    do("chiama", extra={"fan": ".16:0 .28:.5 .38:.25 .5:.8 .6:.5 .74:1.15 .88:1.1 1.05:.2 1.2:0"}, y=".14:6 .28:-9 .38:4 .5:-11 .6:5 .74:-13 .88:-13 1.02:3 1.16:0", kneel=".14:-10 .28:10 .38:-6 .5:12 .6:-8 .74:14 .88:12 1.02:-5 1.16:0", chest_largo=".14:0 .28:.14 .38:.03 .5:.18 .6:.05 .74:.24 .88:.21 1.02:0", neck=".14:-10 .28:9 .38:-4 .5:10 .6:-6 .74:11 .88:9 1.02:-6 1.16:0", neck_largo=".14:0 .28:.2 .38:.04 .5:.26 .6:.06 .74:.34 .88:.3 1.02:0", head=".14:-16 .28:10 .38:-8 .5:13 .6:-10 .74:15 .88:12 1.02:-10 1.18:0",
       jaw=".2:0 .27:10 .36:0 .42:0 .49:11 .58:0 .66:0 .73:13 .86:9 .96:0", **crest(".14:-14 .28:8 .38:-4 .5:8 .6:-4 .74:4 .88:2 1.02:-10 1.16:0"), tail1=".14:8 .28:-10 .38:6 .5:-12 .6:6 .74:-15 .88:-12 1.02:6 1.14:0", **flap(".14:0 .28:16 .38:-2 .5:20 .6:-2 .74:30 .88:26 1.02:-4 1.14:0"), lid=".22:.0 .28:1 .34:1 .39:0 .44:0 .5:1 .57:1 .62:0 .68:0 .74:1 .9:1 .98:0")
    # Incita: saltella sul posto frullando, e apre e chiude la cresta come un ventaglio: dai, dai, dai! Poi punta il becco.
    do("incita", extra={"fan": ".06:0 .21:.9 .33:.3 .45:1 .57:.3 .69:1.05 .82:.35 .95:.9 1.2:.7 1.42:0", "far": ".08:0 .14:.9 .8:.9 .88:0"}, y=".1:-9 .2:15 .31:-7 .43:17 .55:-7 .67:19 .8:-11 .94:-5 1.2:-5 1.4:0", kneel=".1:6 .2:-8 .31:5 .43:-9 .55:5 .67:-10 .8:8 .94:15 1.2:14 1.4:0", back=".12:0 .15:.9 .26:.9 .3:0 .34:0 .37:.9 .5:.9 .54:0 .58:0 .61:.9 .74:.9 .79:0", hn_g=".12:0 .2:-22 .3:0 .36:0 .43:-22 .54:0 .6:0 .67:-22 .79:0", hf_g=".12:0 .2:-16 .3:0 .36:0 .43:-16 .54:0 .6:0 .67:-16 .79:0",
       neck=".1:7 .2:-8 .31:6 .43:-8 .55:6 .67:-9 .8:8 .94:-4 1.2:-4 1.4:0", head=".1:7 .2:-12 .31:5 .43:-12 .55:5 .67:-14 .8:8 .94:-14 1.2:-12 1.38:0", jaw=".14:0 .2:12 .3:0 .37:0 .43:12 .54:0 .61:0 .67:13 .78:0", **crest(".1:-8 .2:8 .31:-6 .43:8 .55:-6 .67:9 .8:-10 .94:4 1.2:3 1.4:0"), **flap(".1:-14 .16:60 .22:-20 .28:50 .34:-14 .4:62 .46:-20 .52:50 .58:-14 .64:62 .7:-20 .78:14 .94:20 1.2:18 1.4:0"), wingf=".1:-14 .16:60 .22:-20 .28:50 .34:-14 .4:62 .46:-20 .52:50 .58:-14 .64:62 .7:-20 .8:0", tail1=".1:8 .2:-14 .31:8 .43:-14 .55:8 .67:-14 .82:8 .94:-10 1.2:-8 1.4:0", lid=".86:0 .92:.35 1.2:.35 1.3:0")
    # Colpito: la testa, pesante, parte indietro e lo tira a sedere; la fiamma gli finisce sugli occhi; se la scrolla via.
    do("colpito", 0.95, extra={"fan": ".04:0 .08:.5 .2:0", "fire": ".1:.2 .5:.3 .8:1 .95:1"}, x=".07:-18 .2:-22 .5:-20 .72:-6 .88:0", y=".07:7 .18:-12 .27:-7 .34:-10 .56:-9 .74:3 .86:0", kneel=".07:-24 .2:-16 .3:-19 .52:-14 .7:6 .86:0", back=".02:0 .05:.7 .12:.7 .16:0", hn_x=".13:0 .17:-6 .6:-6 .68:-14 .8:0", hf_x=".13:0 .17:6 .6:6 .76:0", hn_y=".1:0 .14:9 .2:0 .6:0 .68:6 .78:0", hf_y=".1:0 .14:12 .22:3 .3:0 .6:0", hf_g=".1:0 .15:-30 .3:-12 .5:-10 .66:0",
       chest=".07:-10 .2:10 .5:7 .7:0", neck=".06:-20 .18:16 .28:6 .4:12 .47:2 .54:12 .61:2 .68:8 .82:0", head=".06:-26 .18:22 .28:12 .4:16 .47:-6 .54:14 .61:-8 .68:8 .82:-4 .92:0", **crest(".06:-30 .19:52 .3:36 .4:44 .47:-10 .54:32 .61:-14 .7:12 .84:0"), jaw=".05:16 .16:5 .3:0", tail1=".06:-18 .2:22 .4:8 .47:-8 .54:10 .61:-6 .74:0", **flap(".07:58 .2:16 .34:34 .5:22 .7:-4 .85:0"), lid=".04:1 .38:1 .44:.6 .62:1 .68:0")
    # Schiva: fa come le upupe vere: si appiattisce a terra, cresta chiusa e ali larghe, e scivola indietro da li'.
    do("schiva", x=".05:4 .13:-14 .3:-34 .38:-30 .55:0", y=".04:3 .12:-18 .34:-18 .44:4 .52:0", kneel=".12:36 .34:34 .44:-6 .53:0", hn_x=".05:0 .12:-12 .3:-34 .4:-30 .45:-20 .53:0", hf_x=".05:0 .12:8 .3:-14 .4:-14 .47:-8 .54:0", hn_y=".38:0 .44:5 .52:0", hf_y=".42:0 .48:5 .54:0", neck=".12:18 .34:16 .46:-6 .54:0", neck_y=".12:-10 .34:-10 .44:0", head=".12:-46 .34:-46 .46:-8 .54:0", **crest(".12:-44 .34:-44 .46:14 .54:0", 0.008), body_largo=".12:.14 .34:.13 .46:0", body_lungo=".12:-.12 .34:-.12 .46:0", tail1=".12:-14 .34:-14 .46:10 .54:0", **flap(".06:24 .13:-2 .34:0 .45:44 .54:0"), lid=".1:0 .14:.5 .34:.5 .4:0")
    # Balza: un frullo all'indietro col sedere per primo, le zampe a penzoloni, e si ferma dondolando.
    do("balza", extra={"far": "0:0 .05:1 .36:1 .44:0", "fan": ".3:0 .42:.6 .6:0"}, y="0:-8 .08:14 .2:38 .3:26 .42:-9 .52:3 .62:0", x="0:3 .2:0 .42:0", kneel="0:4 .1:-14 .24:-8 .36:6 .43:10 .54:-4 .64:0", back="0:0 .03:0 .06:1 .37:1 .42:0", hn_g=".06:0 .16:28 .34:16 .42:0", hf_g=".06:0 .16:20 .34:26 .42:0", hn_x=".06:0 .2:7 .42:0", neck=".1:7 .24:-6 .43:10 .56:-3 .66:0", head=".1:8 .24:-6 .43:12 .56:-6 .66:0", **crest(".1:16 .24:20 .36:-12 .44:12 .58:-4 .68:0"), tail1=".1:18 .3:-16 .44:14 .6:0", **flap("0:0 .05:66 .11:-26 .17:64 .23:-24 .29:56 .35:-14 .42:30 .54:-4 .64:0"), wingf="0:0 .05:66 .11:-26 .17:64 .23:-24 .29:56 .35:-14 .42:30", lid=".4:0 .44:.7 .52:0")
    # Cade: la testa gli gira, barcolla su una zampa, e il piccone lo tira giu' all'indietro: di schiena, zampe all'aria che poi si posano, la cresta stesa per terra quasi spenta.
    do("cade", extra={"fire": "0:1 .3:.7 .55:.15 1.0:.12"}, x=".12:-6 .24:7 .35:-3 .58:-34 1.0:-36", y=".12:3 .24:-3 .35:3 .45:4 .6:-76 .67:-62 .76:-80 1.0:-80", kneel=".12:-13 .24:10 .35:-15 .48:-62 .6:-134 .67:-122 .76:-136 1.0:-136", tumble=".36:0 .5:1 1.0:1", back=".32:0 .46:1 1.0:1", hf_y=".1:0 .19:9 .29:0 .36:5 .44:0 1.0:0", chest=".12:-5 .24:8 .35:-9 .59:8 1.0:8", neck=".12:-10 .24:13 .35:-14 .5:20 .62:26 .7:36 .8:30 1.0:30", head=".12:-14 .24:18 .35:-18 .5:26 .62:32 .7:52 .8:42 1.0:44",
       **crest(".12:-10 .24:14 .36:-8 .58:22 .7:-10 .8:-2 1.0:-4"), crest2_lungo=".4:0 .7:-.12 1.0:-.14", crest3_lungo=".4:0 .7:-.3 1.0:-.34", lick1_lungo=".4:0 .7:-.2 1.0:-.24", lick2_lungo=".4:0 .7:-.2 1.0:-.24", jaw=".57:0 .62:14 .72:5 1.0:6", hn_g=".46:0 .59:-20 .68:24 .8:34 1.0:36", hf_g=".46:0 .59:-10 .72:34 .86:46 1.0:48", hn_x=".5:0 .64:4 .82:-4 1.0:-4", **flap(".12:44 .24:-6 .35:48 .48:30 .6:-34 .7:-14 .8:-34 1.0:-34"), tail1=".12:-12 .35:10 .58:20 .67:-16 .76:-2 1.0:-6", lid=".08:.8 .17:.2 .3:.4 .38:.6 .58:1 1.0:1")
    # Si rialza: un frullo da ribaltato, si mette seduto, scrolla la testa e la cresta riprende fuoco.
    clip = rise(r, made["cade"], 1.4, (0.5, 0.78), hn_g=".1:0 .2:-20 .3:14 .4:-20 .5:0", hf_g=".1:0 .2:16 .3:-20 .4:12 .5:0", head=".2:4 .34:12 .48:26 .64:-6 .86:14 .94:-12 1.02:12 1.1:-8 1.2:0", neck=".5:-10 .84:9 .94:-4 1.04:4 1.16:0", kneel=".22:-6 .34:8 .44:-8 .6:14 .82:10 .98:0", y=".5:0 .64:18 .8:-13 .94:-9 1.1:2 1.2:0", **flap(".2:0 .28:40 .36:-12 .44:46 .52:-14 .6:60 .7:-10 .84:16 1.0:0"), **crest(".5:0 .7:20 .86:-10 .94:22 1.02:-16 1.1:12 1.24:0"), tail1=".6:-16 .84:14 .94:-8 1.02:8 1.12:0", lid=".3:0 .4:-.5 .5:-.2 .7:0 .86:0 .9:.9 1.04:.9 1.1:0")
    made["si_rialza"] = clip
    n = len(clip["tracks"]["body.x"])
    at = np.linspace(0, 1.4, n)
    finish("si_rialza", clip, {"fan": np.interp(at, [0, 1.04, 1.14, 1.3, 1.4], [0, 0, 0.7, 0.1, 0]), "fire": np.interp(at, [0, 0.6, 1.1, 1.4], [0.12, 0.3, 1.5, 1.0])})
    # Stanco: usa il becco come un bastone: la punta a terra, il corpo che gli pende dietro, le palpebre che cedono. Impaurito: schiacciato, cresta piatta, trema.
    do("stanco", 3.2, loop=True, extra={"fire": .5}, y=wave(1.6, 0.0, 1, -9.0), kneel=wave(1.6, 0.0, 1, 22.0), chest=wave(1.5, 0.1, 1, 5.0), chest_largo=wave(.03, 0.0, 1), neck=wave(-1.5, 0.05, 1, 10.0), head=wave(-1.6, 0.0, 1, 6.0), **crest(wave(3.0, 0.2, 1, -72.0), 0.12), crest2_lungo=-.08, crest3_lungo=-.16, **flap(wave(2.0, 0.2, 1, -5.0)), tail1=wave(2.0, 0.1, 1, -10.0), lid="0:.45 1.0:.6 1.5:1 2.3:1 2.6:.4 3.2:.45")
    do("teme", 0.8, loop=True, extra={"fire": .5}, y=lambda p: -17.0 + 0.8 * np.sin(TAU * 10 * p), x=-8.0, kneel=-4.0, hf_x=6.0, hn_x=-3.0, neck=24.0, neck_y=-13.0, head=lambda p: -8.0 + 1.2 * np.sin(TAU * 10 * p), head_y=-6.0, **crest(lambda p: -62.0 + 1.5 * np.sin(TAU * 10 * p), 0.0), crest2_lungo=-.1, crest3_lungo=-.1, body_largo=.06, body_lungo=-.06, **flap(lambda p: -3.0 + 1.6 * np.sin(TAU * 10 * p)), tail1=lambda p: -8.0 + 2.0 * np.sin(TAU * 10 * p), lid="0:0 .5:0 .55:.8 .6:0")
    made["teme"]["slow"] = (0.3, ["crest1", "crest2", "crest3", "tuft1", "tuft2", "lick1", "lick2"])     # sono lunghe: arrivano piano, senza scatto
    # Pronto: il becco puntato, il sedere che si dimena, la cresta mezza aperta che freme.
    do("pronto", 0.8, loop=True, extra={"fan": lambda p: 0.5 + 0.1 * np.sin(TAU * 4 * p), "fire": 1.4}, y=wave(1.6, 0.0, 2, -8.0), x=2.0, kneel=wave(1.5, 0.25, 2, 19.0), neck=-6.0, head=wave(1.5, 0.2, 2, -8.0), **crest(wave(3.0, 0.3, 2, 2.0)), tail1=wave(12.0, 0.0, 4, -4.0), **flap(wave(4.0, 0.1, 4, 18.0)), hn_x=-9.0, hf_x=5.0, body_x=wave(1.6, 0.0, 4))
    # Contento: un saltino, e la cresta gli scoppia aperta. Vinto: tamburella col becco come un picchio, poi salta frullando a cresta spalancata.
    do("esulta", extra={"fan": ".09:0 .22:1.1 .34:.95 .48:.35 .62:0"}, y=".08:-9 .19:12 .29:-7 .39:3 .5:0", back=".09:0 .11:.9 .25:.9 .28:0", hn_g=".1:0 .19:-24 .28:0", hf_g=".1:0 .19:-18 .28:0", kneel=".08:7 .19:-13 .3:6 .42:0", neck=".08:8 .19:-10 .3:7 .44:0", head=".08:9 .19:-17 .3:6 .42:-4 .54:0", jaw=".12:0 .19:14 .3:0", **crest(".08:-14 .19:12 .3:-8 .42:4 .56:0"), tail1=".08:8 .19:-18 .3:12 .42:-6 .54:0", **flap(".08:-10 .15:56 .22:-14 .29:40 .4:-4 .52:0"), lid=".16:0 .2:.8 .3:.8 .36:0")
    do("trionfa", extra={"fan": ".5:0 .6:1.15 .86:1.05 .97:.8 1.09:0", "far": ".5:0 .55:.95 .84:.95 .9:0", "fire": ".5:1 .6:1.8 .9:1.6 1.12:1"}, y=".08:-9 .4:-9 .49:-13 .62:25 .74:20 .87:-9 .98:2 1.06:0", x=".08:3 .4:3 .6:0", kneel=".08:29 .4:28 .5:14 .62:-18 .76:-14 .88:8 1.0:0", back=".5:0 .53:.95 .8:.95 .86:0", hn_g=".5:0 .62:-26 .7:10 .78:-26 .86:0", hf_g=".5:0 .62:10 .7:-26 .78:10 .86:0", chest=".08:5 .4:5 .52:0",
       neck=".06:2 .12:9 .18:1 .24:9 .3:1 .36:9 .42:2 .5:8 .62:-12 .84:-8 .9:8 1.02:0", head=".06:-5 .12:3 .18:-8 .24:3 .3:-8 .36:4 .42:-4 .5:10 .62:-22 .72:-12 .8:-22 .9:6 1.02:0", jaw=".54:0 .6:14 .68:3 .76:14 .86:0", **crest(".12:7 .4:5 .5:-12 .62:12 .76:6 .88:-8 1.0:3 1.1:0"), tail1=".12:8 .18:2 .24:8 .3:2 .36:8 .5:10 .62:-18 .74:6 .88:12 1.0:0", **flap(".4:0 .5:-10 .56:80 .63:-26 .7:76 .77:-22 .83:66 .9:-6 1.0:0"), wingf=".5:-10 .56:105 .63:0 .7:100 .77:0 .83:80 .9:0", lid=".6:0 .64:.9 .82:.9 .9:0")
    # Sussulta: la cresta si spalanca di colpo e lui si allunga magro magro.
    do("sussulta", extra={"fan": "^.06:1.15 .26:1 .4:.4 .56:0"}, y="^.05:9 .14:3 .34:2 .5:0", x="^.05:-7 .34:-5 .54:0", kneel="^.05:-14 .3:-9 .5:0", chest_largo="^.05:-.12 .3:-.08 .5:0", neck="^.05:-9 .3:-6 .5:0", neck_lungo="^.06:.3 .3:.2 .48:0", neck_largo="^.06:-.1 .3:-.06 .48:0", head="^.05:6 .16:-3 .34:0", **crest("^.06:14 .2:4 .4:0", 0.004), tail1="^.05:-20 .2:8 .36:0", **flap("^.05:30 .2:8 .4:0"), jaw="^.05:12 .2:0", lid=".05:0 .3:0 .34:1 .4:0")
    return off_ground(made, bones, picture, room=1.0, legs=legs, extra=BELLY)
