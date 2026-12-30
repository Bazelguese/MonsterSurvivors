"""Upupa, stadio 2: una ballerina che tira di scherma. Il becco e' il fioretto, l'ala la cappa, il fuoco in testa la frusta e la
torcia: si allunga e si assottiglia quando chiama, si butta avanti quando lo getta, quasi si spegne quando le fa male.
Colpisce con un affondo e poi saluta, piomba dall'alto con una frustata di fuoco, soffia chinando la testa come una torcia,
posa con un giro di gamba e una riverenza, chiama sulle punte, incita battendo i piedi, schiva come un torero, cade in avanti,
piegata su se stessa come alla fine di un balletto."""

import numpy as np

from rig_float import off_ground
from rig_four import TAU, follow, gait, rise
from rig_hoopoe import add, embers, folded, writer
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_moves import wave

LICKS = [f"flick{k}" for k in range(1, 10)]
FIRE = {"flame1": (2.0, 0.03, 0.9, 0.0), "flame2": (3.0, 0.05, 1.1, 0.2), "flick1": (9.0, 0.16, 1.7, 0.1), "flick2": (8.0, 0.14, 1.3, 0.5), "flick3": (8.0, 0.14, 1.5, 0.8),
        "flick4": (7.0, 0.13, 1.2, 0.35), "flick5": (7.0, 0.14, 1.4, 0.65), "flick6": (7.0, 0.14, 1.3, 0.05), "flick7": (8.0, 0.14, 1.6, 0.45), "flick8": (8.0, 0.13, 1.5, 0.75), "flick9": (9.0, 0.16, 1.7, 0.3)}
# Di quanto si allarga ogni lingua quando il fuoco si apre (al contrario: si stringe in una punta sola).
OPEN = {"flick1": 10.0, "flick2": 16.0, "flick3": 16.0, "flick4": 6.0, "flick5": -4.0, "flick6": -12.0, "flick7": -18.0, "flick8": -18.0, "flick9": -12.0}
QUIET = ("stanco", "teme", "pronto")     # gli umori che durano
SPARKS = {"spark1": (0.75, 0.0, 3.0), "spark2": (0.9, 0.35, -5.0), "spark3": (0.8, 0.7, -4.0)}


def fire(how, lag=0.03):
    """Il fuoco intero si piega: gradi, + = in avanti, - = all'indietro; le lingue arrivano dopo."""
    made = follow({"flame1": 0.38, "flame2": 0.3}, how, lag)
    made.update({name: line for name, line in zip(LICKS, [list(follow({"a": 0.0, "b": 0.0, name: 0.32}, how, lag).values())[-1] for name in LICKS])})
    return made


def cape(how, lag=0.02):
    """L'ala vicina: gradi, + = alzata, - = giu' e in avanti."""
    return follow({"wing1": 0.8, "wing2": 0.35}, how, lag)


def finish(title, clip, lines):
    n = len(clip["tracks"]["body.x"])
    big, tall, open_ = (np.asarray(lines.get(k, np.full(n, v)), float) for k, v in (("fire", 1.0), ("tall", 0.0), ("open", 0.0)))
    for bone in ("flame1", "flame2", *LICKS):
        less = np.clip(big, 0.1, None) ** (0.6 if bone.startswith("flame") else 1.0) - 1.0
        share = 1.0 if bone.startswith("flame") else 1.3
        add(clip, f"{bone}.lungo", less + share * tall)
        add(clip, f"{bone}.largo", 1.4 * less + 0.4 * share * tall - 0.35 * np.maximum(tall, 0) * share)
    for bone, degrees in OPEN.items():
        add(clip, f"{bone}.giro", degrees * open_)
    folded(clip, "wingf", lines.get("far", np.zeros(n)))
    embers(clip, FIRE, 0.55 + 0.45 * big)
    # Le faville: salgono, si spengono, e ne esce un'altra dal fuoco.
    s, at = clip["seconds"], np.linspace(0, 1, n)
    for bone, (rate, late, aside) in SPARKS.items():
        turns = max(round(s * rate), 1)
        u = (at * turns + (late if clip["loop"] else 0.0)) % 1.0
        out = np.clip(u / 0.55, 0, 1)
        back = np.clip((u - 0.62) / 0.38, 0, 1)
        gone = u < 0.6
        size = np.where(gone, 1 - out ** 5, np.sqrt(back)) * np.clip(lines.get("sparks", big) * 1.6 - 0.6, 0, 1.25)
        if title in QUIET:
            # Negli umori stanno spente e ferme: accese, passando da un umore all'altro si vedrebbero saltare indietro.
            folded(clip, bone, np.zeros(n))
            continue
        add(clip, f"{bone}.y", np.where(gone, 24 * out, -16 * (1 - back)))
        add(clip, f"{bone}.x", np.where(gone, aside * out * 1.6, -aside * 2.4 * (1 - back)))
        folded(clip, bone, size)


# Petto e pancia: stendendosi non devono passare sotto terra.
BELLY = [((89, 190), "chest"), ((94, 178), "chest"), ((99, 192), "chest"), ((112, 202), "body"), ((130, 205), "body"), ((160, 206), "body"), ((104, 144), "head"), ((52, 163), "beak")]


def clips(r, bones, legs, picture):
    made, do = writer(r, finish)
    # Ferma: il peso passa da un'anca all'altra; poi raccoglie una zampa, resta in equilibrio sull'altra, e la posa di punta.
    do("fermo", 5.6, loop=True, extra={"tall": "0:0 3.5:0 4.0:.12 4.7:.1 5.2:0 5.6:0", "far": "0:0 3.5:0 3.8:.9 4.8:.9 5.1:0 5.6:0"},
       x=["0:0 .8:4 1.6:0 2.3:-3 3.0:0 3.5:0 3.9:-7 4.8:-7 5.3:0 5.6:0"], y=["0:0 .8:-2 1.6:0 2.3:-2.5 3.0:0 3.6:-2 4.0:3 4.7:3 5.1:-3 5.6:0"], kneel="0:0 .8:4 1.6:0 2.3:-4 3.0:0 3.9:-7 4.7:-6 5.2:3 5.6:0", chest="0:0 .8:-4 1.6:0 2.3:4 3.0:0 4.0:-3 4.8:-3 5.6:0",
       neck="0:0 .9:-4 1.7:0 2.4:4 3.1:0 4.0:-4 4.8:-2 5.6:0", head="0:0 .5:-6 1.3:-6 1.6:6 2.6:7 3.0:0 3.6:4 4.0:-12 4.5:-10 5.0:6 5.6:0", hf_y="0:0 3.55:0 3.9:26 4.7:26 5.0:8 5.15:0 5.6:0", hf_x="0:0 3.55:0 3.9:-6 4.7:-6 5.0:16 5.2:16 5.35:0 5.6:0", hf_g="0:0 3.55:0 3.9:-52 4.7:-52 5.05:-24 5.2:0 5.6:0",
       **cape("0:0 .8:4 1.6:0 3.5:0 3.95:30 4.7:26 5.2:0 5.6:0"), wingf="0:0 3.5:0 3.95:46 4.7:42 5.2:0 5.6:0", tail1="0:0 .8:-5 1.6:0 2.3:5 3.0:0 3.9:10 4.8:8 5.6:0", **fire("0:0 .9:-5 1.7:0 2.4:6 3.1:0 3.7:8 4.1:-6 4.8:-3 5.2:6 5.6:0", 0.06), lid="0:0 1.36:0 1.44:1 1.52:0 3.1:0 3.17:1 3.25:0 3.32:1 3.4:0")
    # Va: passi incrociati di punta, il petto alto, le anche che vanno da una parte e il fuoco dall'altra.
    made["cammina"] = gait(r, 0.92, (0.0, 0.5), 0.56, 38.0, 17.0, curl=40.0, late=0.7, x=wave(2.0, 0.1, 2), y=wave(2.4, 0.2, 2, 1.5), kneel=wave(3.0, 0.1, 2, -5.0), chest=wave(4.0, 0.0, 1), neck=wave(-3.0, 0.1, 1, -2.0), head=wave(3.0, 0.3, 2, -2.0), **fire(wave(7.0, 0.3, 1, -5.0), 0.05), tail1=wave(8.0, 0.1, 1, 6.0), **cape(wave(5.0, 0.15, 1, 8.0)))
    finish("cammina", made["cammina"], {})
    # Corre: falcate lunghe, il fioretto davanti, il fuoco che le fa da scia.
    made["corre"] = gait(r, 0.44, (0.0, 0.5), 0.36, 58.0, 22.0, curl=52.0, late=0.7, y=wave(5.0, 0.12, 2, 2.0), kneel=wave(3.0, 0.3, 2, 22.0), neck=wave(3.0, 0.1, 2, 4.0), head=wave(3.0, 0.2, 2, -28.0), **fire(wave(8.0, 0.35, 2, -52.0), 0.03), tail1=wave(8.0, 0.2, 2, 8.0), **cape(wave(8.0, 0.1, 2, 20.0)))
    finish("corre", made["corre"], {"tall": np.full(len(made["corre"]["tracks"]["body.x"]), 0.15)})
    # Galoppa: un grande salto a gambe aperte dopo l'altro, con le ali che la tengono su.
    sail = lambda p: 26.0 + 40.0 * np.sin(TAU * (2 * p + 0.1))
    made["galoppa"] = gait(r, 0.6, (0.0, 0.5), 0.2, 67.0, 20.0, curl=44.0, late=0.5, lift=lambda p: 9.0 + 9.0 * np.sin(TAU * (2 * p - 0.31)), y=lambda p: 9.0 + 14.0 * np.sin(TAU * (2 * p - 0.31)), kneel=lambda p: 12.0 - 9.0 * np.sin(TAU * (2 * p - 0.12)), neck=wave(4.0, 0.0, 2, 2.0), head=wave(5.0, 0.4, 2, -18.0),
                            **fire(wave(12.0, 0.05, 2, -46.0), 0.04), tail1=wave(12.0, 0.3, 2, 6.0), **cape(sail, 0.03), wingf=lambda p: sail(p) * 0.9 + 14.0, wing1_lungo=0.12, wing1_largo=0.1)
    n = len(made["galoppa"]["tracks"]["body.x"])
    finish("galoppa", made["galoppa"], {"far": np.ones(n), "tall": np.full(n, 0.12)})
    # Colpisce: si raccoglie in guardia con l'ala alta dietro, un affondo lungo lungo, resta li' tesa; torna, e saluta col fioretto.
    do("morde", extra={"far": ".1:0 .26:.9 .62:.9 .76:0", "tall": ".34:-.1 .46:.4 .6:.2 .74:0"}, x=".1:5 .3:-17 .36:-18 .46:48 .6:46 .74:-4 .9:0", y=".1:0 .32:-9 .36:-9 .46:-9 .6:-8 .74:4 .92:3 1.05:0", kneel=".1:3 .32:-13 .46:20 .6:18 .74:-6 .92:-6 1.06:0", hf_x=".34:0 .45:58 .62:58 .74:0", hf_y=".36:0 .4:12 .45:0 .62:0 .68:10 .74:0", hf_g=".36:0 .41:-20 .45:0", hn_x=".14:0 .22:-10 .7:-10 .8:0", hn_y=".14:0 .18:6 .22:0 .7:0 .75:5 .8:0",
       chest=".32:-7 .46:8 .6:7 .76:0", neck=".32:-20 .46:4 .6:3 .76:-8 .94:-6 1.06:0", neck_lungo=".32:-.1 .46:.34 .6:.3 .74:0", head=[".1:-4 .32:10 .46:-58 .6:-54 .74:-6 .86:-62 .96:-60 1.08:0", ".47~.58:0:1.6:.03"], **fire(".32:18 .46:-58 .6:-40 .74:14 .88:-20 1.04:6 1.12:0"), tail1=".32:-12 .46:20 .6:14 .76:-8 .92:0", **cape(".12:6 .3:86 .36:88 .46:46 .6:52 .76:-10 .9:-26 1.0:-20 1.1:0"), wingf=".12:6 .3:100 .36:100 .46:66 .6:70 .76:0", lid=".3:0 .34:.45 .6:.45 .7:0 .86:.0 .9:1 .97:1 1.02:0")
    # Piomba: salta alta, si inarca tutta col fuoco dietro le spalle, e scendendo lo tira avanti come una frusta.
    do("piomba", extra={"far": ".28:0 .36:1 .64:1 .74:0", "fire": ".3:.8 .5:1.1 .66:1.12 .84:1.05 1.05:.95 1.2:1", "tall": ".3:-.2 .5:.15 .64:.25 .74:.15 .88:.05 1.1:0", "open": ".5:-.6 .64:-.9 .7:-.4 .86:-.3 1.0:.5 1.15:0"}, y=".16:-14 .29:-19 .4:40 .52:66 .58:60 .68:-14 .74:-10 .84:-13 1.0:4 1.12:-2 1.24:0", x=".29:-4 .52:8 .68:26 .84:25 1.1:0", kneel=".16:10 .29:14 .42:-16 .54:-26 .68:40 .84:36 1.0:-7 1.14:0", back=".31:0 .34:1 .62:1 .67:0",
       hn_g=".32:0 .44:-30 .56:-44 .66:0", hf_g=".32:0 .44:-46 .56:-20 .66:0", hf_x=".34:0 .5:16 .62:18 .68:34 .84:34 .96:0", hn_x=".34:0 .5:-14 .66:-6 .84:-6 .96:0", hf_y=".84:0 .9:8 .97:0", chest=".29:6 .5:-14 .68:10 .84:8 1.0:0", neck=".29:12 .5:-16 .68:24 .84:22 1.0:-10 1.14:0", head=".29:10 .5:-26 .58:-30 .68:22 .84:18 1.0:-16 1.14:4 1.26:0", **fire(".16:-10 .29:-26 .44:-40 .56:-84 .67:-30 .74:-26 .86:-32 1.0:-34 1.14:14 1.28:0", 0.022), **cape(".29:-18 .38:80 .54:96 .68:-20 .8:-10 1.0:18 1.16:0"), wingf=".29:-18 .38:92 .54:108 .68:-10 .8:0", tail1=".29:14 .5:-18 .68:22 .84:14 1.0:-8 1.16:0", lid=".62:0 .68:1 .82:1 .92:0")
    # Soffia: butta indietro la testa, poi si inchina fino in fondo: il fuoco va dritto avanti, lungo come un getto.
    do("soffia", extra={"fire": ".22:.72 .33:1.12 .58:1.1 .74:.85 1.0:1", "tall": ".22:-.15 .34:.42 .44:.3 .52:.4 .6:.3 .74:0", "open": ".22:.3 .34:-.95 .6:-.8 .76:0"}, x=".22:-14 .33:12 .58:8 .8:-3 .95:0", y=".22:4 .33:-13 .58:-12 .8:3 .95:0", kneel=".22:-17 .33:33 .58:31 .8:-5 .95:0", hn_x=".22:0 .3:-14 .72:-14 .84:0", hn_y=".22:0 .26:8 .3:0 .72:0 .78:6 .84:0", hf_x=".24:0 .32:14 .7:14 .82:0", hf_y=".24:0 .28:8 .32:0 .7:0 .76:6 .82:0",
       chest=".22:-9 .33:8 .58:8 .8:0", neck=".22:-14 .33:20 .58:19 .8:-6 .97:0", head=[".22:-34 .33:36 .58:34 .8:-12 1.0:0", ".36~.58:0:1.6:.05"], **fire([".22:-40 .33:-32 .58:-36 .72:-26 .88:10 1.04:0", ".36~.6:0:5:.06"]), jaw=".22:0 .3:0", tail1=".22:-14 .34:20 .58:16 .8:-8 .98:0", **cape(".22:-16 .33:74 .58:66 .78:-6 .96:0"), wingf=".22:-16 .33:92 .58:84", lid=".24:0 .3:1 .58:1 .7:0")
    # Posa: disegna un cerchio per terra con la punta del piede, batte, e chiude con una riverenza con l'ala stesa come una gonna.
    do("posa", extra={"far": ".2:0 .3:.9 .56:.9 .64:.9 .9:.9 1.0:0", "fire": ".4:1 .5:1.45 .62:1.0 .9:1", "open": ".42:0 .5:1 .66:0"}, x=".14:-6 .4:-7 .52:2 .68:-4 .9:-4 1.05:0", y=".14:2 .4:2 .51:-7 .58:-1 .7:-20 .9:-19 1.06:0", kneel=".14:-6 .4:-8 .51:9 .58:2 .7:20 .9:18 1.06:0", hf_x=".1:6 .22:30 .32:24 .4:-10 .46:4 .5:18 .58:18 .68:-34 .92:-34 1.04:0", hf_y=".06:4 .22:10 .32:2 .4:9 .46:20 .5:0 .58:0 .62:8 .68:0 .92:0 .98:6 1.04:0", hf_g=".06:-20 .22:-34 .4:-30 .46:-30 .5:0 .6:0 .66:-26 .92:-26 1.04:0",
       chest=".14:-4 .4:-4 .51:6 .7:7 .9:6 1.05:0", neck=".14:-6 .4:-6 .51:8 .7:14 .9:12 1.05:0", head=".14:12 .3:14 .4:4 .51:16 .58:0 .7:-16 .9:-14 1.06:0", **fire(".2:-10 .4:-14 .51:26 .6:-8 .72:10 .9:4 1.08:0"), tail1=".2:8 .4:8 .51:-14 .7:16 .9:14 1.05:0", **cape(".16:30 .4:38 .51:-14 .6:14 .71:66 .9:60 1.06:0"), wingf=".16:40 .4:50 .51:0 .6:24 .71:86 .9:80 1.06:0", lid=".14:.5 .42:.5 .47:0 .62:0 .7:1 .9:1 .99:0")
    # Chiama: sale sulle punte, ali su, il fuoco si stringe in una colonna sottile; poi tutto scoppia aperto col grido.
    do("chiama", extra={"far": ".06:0 .16:1 .96:1 1.1:0", "tall": ".1:-.1 .3:.55 .5:.75 .6:.5 .86:.3 1.05:0", "open": ".1:0 .3:-.9 .5:-1.1 .6:1.4 .86:1.2 1.08:0", "fire": ".1:.85 .3:.85 .5:.8 .6:1.3 .86:1.25 1.08:1"}, y=".1:-9 .3:9 .5:12 .6:-8 .68:-4 .86:-4 1.02:2 1.14:0", x=".3:2 .5:3 .6:-4 .86:-3 1.05:0", hn_g=".12:0 .28:-26 .52:-28 .59:0", hf_g=".12:0 .28:-26 .52:-28 .59:0", hn_y=".12:0 .28:6 .52:7 .59:0", hf_y=".12:0 .28:6 .52:7 .59:0", hf_x=".56:0 .61:18 .92:18 1.02:0",
       kneel=".1:6 .3:-7 .5:-9 .6:-15 .86:-14 1.04:2 1.14:0", chest=".3:-4 .5:-5 .6:-12 .86:-10 1.04:0", neck=".1:8 .3:-5 .5:-6 .6:-8 .86:-7 1.05:0", neck_lungo=".1:-.1 .3:.24 .5:.3 .6:.1 .86:.1 1.0:0", head=[".1:12 .3:-4 .5:4 .6:-40 .86:-36 1.02:6 1.16:0", ".62~.86:0:2:.05"], jaw=".5:0 .59:19 .84:15 .96:0", **fire(".1:14 .3:0 .5:0 .6:34 .86:32 1.04:-6 1.18:0"), tail1=".1:10 .3:-8 .6:24 .86:20 1.05:0",
       **cape(".1:-20 .3:98 .5:108 .6:30 .7:44 .86:38 1.06:0"), wingf=".1:-20 .3:112 .5:122 .6:48 .7:62 .86:54 1.06:0", lid=".12:.6 .3:.7 .5:1 .57:1 .61:.0 .7:.5 .86:.5 .96:0")
    # Incita: batte i piedi per terra, uno due uno due tre, le ali sui fianchi; poi getta la testa e resta in posa.
    do("incita", extra={"far": ".1:0 .18:.9 1.24:.9 1.38:0", "fire": ".2:1.25 .27:.9 .36:1.25 .43:.9 .52:1.3 .59:.95 .68:1.3 .74:.9 .84:1.35 1.2:1.2 1.4:1", "open": ".7:0 .85:.9 1.2:.7 1.4:0"}, y=".1:4 .2:-6 .27:3 .36:-6 .43:3 .52:-6 .59:3 .68:-6 .75:5 .84:-10 .94:-5 1.2:-5 1.4:0", x=".2:4 .36:-4 .52:4 .68:-4 .84:2 1.2:0 1.4:0", kneel=".2:-4 .36:-9 .52:-4 .68:-9 .84:-15 1.2:-14 1.4:0",
       hf_y=".08:0 .14:22 .2:0 .4:0 .46:22 .52:0 .72:0 .78:26 .84:0 1.26:0 1.33:7 1.4:0", hf_g=".08:0 .14:-34 .2:0 .4:0 .46:-34 .52:0 .72:0 .78:-40 .84:0", hf_x=".72:0 .84:20 1.26:20 1.4:0", hn_y=".24:0 .3:18 .36:0 .56:0 .62:18 .68:0", hn_g=".24:0 .3:-30 .36:0 .56:0 .62:-30 .68:0", chest=".2:5 .36:-6 .52:5 .68:-6 .84:-10 1.2:-9 1.4:0", neck=".2:-8 .36:2 .52:-8 .68:2 .84:-8 1.2:-6 1.4:0", head=".2:-4 .36:8 .52:-4 .68:10 .76:20 .84:-34 1.2:-30 1.42:0",
       **fire(".2:-10 .36:12 .52:-10 .68:12 .76:28 .86:4 1.0:16 1.2:12 1.44:0"), tail1=".2:12 .36:-10 .52:12 .68:-10 .84:26 1.2:22 1.42:0", **cape(".16:50 .28:42 .36:54 .44:44 .52:56 .6:44 .68:56 .76:16 .85:92 1.2:84 1.42:0"), wingf=".16:62 .28:54 .36:66 .44:56 .52:68 .6:56 .68:68 .76:28 .85:106 1.2:98 1.42:0", lid=".18:.6 .7:.6 .8:.2 .86:1 1.16:1 1.24:0")
    # Colpita: la botta la fa girare via su una gamba sola, il fuoco quasi spento; annaspa con le ali, e si riaccende con uno sbuffo.
    do("colpito", 1.0, extra={"fire": ".07:.3 .4:.24 .62:.35 .72:1.5 .84:1.1 1.0:1", "tall": ".07:.3 .2:0 .72:.3 .86:0", "far": ".04:0 .12:1 .62:1 .74:0"}, x=".07:-22 .22:-30 .4:-24 .56:-28 .74:-6 .9:0", y=".07:6 .2:1 .4:3 .56:0 .68:-11 .82:3 .94:0", kneel=".07:-34 .2:-40 .34:-20 .46:-36 .58:-16 .7:14 .84:-4 .94:0", hf_x=".03:0 .1:24 .24:34 .46:26 .6:-10 .68:-10 .8:0", hf_y=".03:0 .1:30 .24:40 .36:26 .46:36 .6:0 .72:0 .76:5 .8:0", hf_g=".03:0 .1:40 .24:46 .46:36 .6:0", hn_x=".05:0 .14:-14 .62:-14 .7:-20 .78:0", hn_y=".05:0 .09:10 .14:0 .62:0 .7:7 .78:0",
       chest=".07:-16 .22:-10 .46:-12 .68:8 .84:0", neck=".07:-24 .22:18 .34:-6 .46:14 .58:-4 .7:14 .84:0", head=".07:-44 .22:20 .34:-12 .46:16 .58:-10 .7:20 .82:-8 .94:0", jaw=".05:18 .2:9 .5:4 .62:0", **fire(".07:54 .2:-40 .34:16 .46:-22 .58:12 .7:24 .84:-10 .96:0"), tail1=".07:-24 .24:16 .46:-14 .68:16 .86:0", **cape(".09:100 .2:50 .32:104 .44:44 .56:90 .7:-12 .86:0"), wingf=".09:74 .2:110 .32:50 .44:108 .56:52 .7:0", lid=".04:1 .2:1 .26:.5 .6:.6 .66:1 .73:0")
    # Schiva: da torero: si toglie di lato inarcata, e davanti resta solo l'ala, che sventola come la cappa.
    do("schiva", extra={"far": ".05:0 .1:.9 .36:.9 .44:0"}, x=".04:4 .13:-28 .32:-33 .54:0", y=".13:7 .3:5 .44:-5 .54:0", kneel=".13:-24 .3:-20 .44:5 .54:0", chest=".13:-12 .3:-9 .46:0", hn_x=".03:0 .1:-32 .36:-34 .46:0", hn_y=".03:0 .07:12 .11:0 .36:0 .41:10 .46:0", hf_x=".06:0 .15:-14 .36:-16 .5:0", hf_y=".06:0 .1:10 .15:0 .4:0 .45:8 .5:0", hf_g=".06:0 .13:-22 .34:-22 .42:0", neck=".13:-10 .3:-6 .46:0", head=".13:28 .3:26 .46:-4 .54:0",
       **fire(".05:-10 .14:40 .24:18 .34:22 .46:-14 .55:0", 0.02), tail1=".13:20 .32:14 .46:-6 .54:0", **cape(".05:20 .13:-96 .2:-70 .28:-104 .36:-60 .47:10 .55:0", 0.03), wing1_lungo=".05:0 .13:.3 .34:.28 .46:0", wing2_lungo=".05:0 .13:.3 .34:.28 .46:0", wingf=".1:30 .2:60 .36:40", lid=".08:0 .13:.6 .34:.6 .42:0")
    # Balza: salto del gatto all'indietro: su un ginocchio, su l'altro, e giu' in punta con le zampe unite.
    do("balza", extra={"far": "0:0 .06:1 .4:1 .5:0"}, y="0:-9 .08:12 .2:38 .28:34 .42:-12 .53:4 .64:0", x="0:2 .2:0 .42:0", kneel="0:6 .1:-10 .24:-6 .42:10 .54:-5 .66:0", back="0:0 .02:0 .05:1 .38:1 .42:0", hn_y=".04:0 .13:26 .24:20 .34:4 .42:0", hn_x=".04:0 .13:14 .24:10 .42:0", hn_g=".04:0 .13:-46 .26:-40 .42:0", hf_y=".1:0 .23:30 .32:18 .42:0", hf_x=".1:0 .23:-4 .34:8 .42:0", hf_g=".1:0 .23:-56 .33:-40 .42:0", neck=".1:-6 .24:-4 .43:9 .56:-4 .66:0", head=".1:8 .24:-10 .43:14 .56:-6 .66:0", **fire(".1:26 .26:14 .38:-10 .45:26 .57:-10 .68:0"), tail1=".12:16 .3:-14 .44:14 .6:0", **cape("0:-14 .12:76 .26:52 .36:78 .45:-8 .58:6 .68:0"), wingf="0:-14 .12:90 .26:66 .36:92 .45:0", lid=".38:0 .43:.6 .5:0")
    # Cade: un ultimo slancio sulle punte, poi le ginocchia cedono e si ripiega in avanti fino a terra, il collo steso, il fuoco un lumicino.
    do("cade", extra={"fire": ".12:.7 .3:.9 .55:.4 .7:.2 1.0:.2", "far": ".08:0 .2:1 .5:1 .62:0", "open": ".5:0 .75:-.6 1.0:-.6"}, x=".1:-9 .3:-3 .5:4 .66:20 1.0:22", y=".1:3 .28:8 .36:5 .5:-17 .58:-25 .67:-51 .73:-51 .8:-62 1.0:-64", kneel=".1:-12 .28:-14 .36:-8 .5:22 .64:70 .7:64 .78:70 1.0:70", hn_g=".14:0 .27:-24 .36:-20 .44:0 1.0:0", hf_g=".14:0 .27:-24 .36:-20 .44:0 1.0:0", hn_y=".14:0 .27:6 .36:5 .44:0 1.0:0", hf_y=".14:0 .27:6 .36:5 .44:0 1.0:0", hn_x=".44:0 .58:-42 .67:-54 .8:-46 1.0:-44", hf_x=".44:0 .58:-38 .67:-50 .8:-42 1.0:-40", chest=".1:-10 .28:-8 .5:6 .64:0 1.0:0",
       neck=".1:-16 .28:-8 .5:16 .64:8 .72:26 1.0:26", head=".1:-22 .28:-12 .42:16 .54:-10 .64:-84 .7:-98 .78:-104 1.0:-104", jaw=".06:10 .2:0 .62:0 .72:7 .8:4 1.0:4", **fire(".1:-24 .28:6 .5:-30 .64:-46 .74:-34 1.0:-36"), tail1=".1:-14 .28:8 .5:-20 .66:-46 .74:-56 1.0:-56", **cape(".1:40 .28:104 .4:96 .52:60 .64:6 .74:-34 1.0:-34"), wingf=".1:54 .28:116 .4:108 .52:72 .64:0", lid=".06:1 .16:.4 .34:.7 .46:1 1.0:1")
    # Si rialza: si tira su con le ali, prima il collo, poi un ginocchio, poi l'altro; uno scrollone e il fuoco riprende.
    clip = rise(r, made["cade"], 1.4, (0.34, 0.76), head=".2:0 .3:10 .5:-18 .74:18 .9:-10 1.06:4 1.16:0", neck=".3:-10 .5:-14 .76:14 .92:-8 1.1:0", kneel=".3:4 .5:0 .74:16 .92:-10 1.08:3 1.2:0", y=".2:3 .36:12 .54:22 .66:8 .74:-8 .92:6 1.08:-2 1.2:0", hf_y=".5:0 .6:14 .7:0", hn_y=".66:0 .76:12 .86:0", hn_x=".34:0 .54:-20 .7:-8 .8:0", hf_x=".34:0 .52:-16 .66:0", **cape(".26:-6 .36:44 .46:-14 .6:36 .76:-10 .94:66 1.06:40 1.24:0"), **fire(".5:0 .76:16 .9:-16 1.04:12 1.2:0"), tail1=".5:10 .76:-12 .94:14 1.12:0", lid=".28:0 .4:-.5 .5:-.2 .7:0 .8:0 .86:.7 .94:0")
    made["si_rialza"] = clip
    at = np.linspace(0, 1.4, len(clip["tracks"]["body.x"]))
    line = lambda *points: np.interp(at, [p[0] for p in points], [p[1] for p in points])
    finish("si_rialza", clip, {"sparks": line((0, 0), (0.5, 0.2), (0.92, 1.2), (1.4, 1)), "fire": line((0, 1), (0.74, 1), (0.92, 1.5), (1.15, 1.05), (1.4, 1)), "open": line((0, 0), (0.74, 0), (0.92, 0.8), (1.2, 0), (1.4, 0)), "tall": line((0, 0), (0.74, 0), (0.92, 0.35), (1.15, 0), (1.4, 0))})
    # Stanca: accasciata sulle gambe larghe, l'ala che striscia, il fuoco che va e viene. Impaurita: si stringe nell'ala come in uno scialle, un lumicino in testa.
    do("stanco", 2.8, loop=True, extra={"fire": "0:.42 .5:.34 .9:.54 1.3:.32 1.9:.38 2.2:.24 2.5:.52 2.8:.42"}, y="0:-17 .7:-15 1.05:-12 1.4:-21 1.9:-18 2.8:-17", x=wave(1.6, 0.25, 1, 2.0), kneel="0:25 .7:23 1.05:20 1.45:29 1.95:26 2.8:25", hf_x=16.0, hn_x=-10.0, chest=wave(2.0, 0.1, 1, 8.0), chest_largo=wave(.04, 0.0, 1), neck=wave(3.0, 0.12, 1, 24.0), head="0:-6 .65:-7 1.1:-12 1.55:0 2.1:-5 2.8:-6", jaw=wave(1.5, 0.1, 1, 2.5), **fire(wave(6.0, 0.3, 1, -58.0), 0.1), tail1=wave(3.0, 0.1, 1, -26.0), **cape(wave(3.0, 0.15, 1, -30.0)), lid="0:.5 .7:.6 1.1:1 1.7:1 2.0:.45 2.8:.5")
    do("teme", 0.8, loop=True, extra={"fire": lambda p: 0.42 + 0.05 * np.sin(TAU * 5 * p), "open": -0.8, "tall": 0.1}, x=-10.0, y=lambda p: -13.0 + 0.8 * np.sin(TAU * 9 * p), kneel=-10.0, hn_x=-4.0, hf_x=-14.0, chest=-6.0, neck=lambda p: -14.0 + 1.2 * np.sin(TAU * 9 * p), head=lambda p: 30.0 + 1.4 * np.sin(TAU * 9 * p + 1), head_y=-6.0, **fire(-24.0), tail1=lambda p: -18.0 + 2 * np.sin(TAU * 9 * p), **cape(lambda p: -88.0 + 2.0 * np.sin(TAU * 9 * p), 0.0), wing1_lungo=0.12, lid="0:0 .4:0 .46:.9 .52:0 .8:0")
    # Pronta: in guardia, molleggia sulle ginocchia, il fioretto fermo sul bersaglio e l'ala alta dietro.
    do("pronto", 0.8, loop=True, extra={"fire": 1.15, "tall": lambda p: 0.12 + 0.06 * np.sin(TAU * 4 * p), "far": 0.9}, y=wave(3.4, 0.0, 2, -9.0), x=wave(2.0, 0.2, 2, 2.0), kneel=wave(1.5, 0.2, 2, 3.0), hf_x=20.0, hn_x=-12.0, neck=wave(1.5, 0.3, 2, -2.0), head=wave(-3.0, 0.2, 2, -26.0), **fire(wave(5.0, 0.2, 2, -8.0)), tail1=wave(6.0, 0.1, 2, 8.0), **cape(wave(5.0, 0.15, 2, 74.0)), wingf=wave(5.0, 0.2, 2, 88.0), lid=.3)
    # Contenta: un salto dritto battendo i piedi in aria. Vinto: due colpi di tacco, poi si apre tutta col fuoco che ruggisce.
    do("esulta", extra={"far": ".04:0 .12:1 .38:1 .5:0", "tall": ".06:-.1 .2:.4 .34:.1 .5:0", "open": ".06:0 .2:.6 .36:0"}, y=".08:-12 .2:30 .25:28 .36:-10 .46:4 .56:0", back=".09:0 .12:1 .31:1 .35:0", kneel=".08:7 .2:-7 .36:8 .47:-3 .58:0", hn_g=".1:0 .15:-44 .3:-44 .36:0", hf_g=".1:0 .15:-44 .3:-44 .36:0", hn_x=".1:0 .14:10 .18:-12 .22:12 .26:-12 .3:6 .35:0", hf_x=".1:0 .14:-10 .18:12 .22:-12 .26:12 .3:-6 .35:0", neck=".08:8 .2:-7 .36:8 .5:0", head=".08:10 .2:-20 .36:10 .48:-4 .6:0", jaw=".1:0 .2:12 .32:0", **fire(".08:-12 .16:-24 .28:12 .37:24 .48:-8 .6:0"), tail1=".08:10 .2:-18 .37:16 .5:-4 .6:0", **cape(".08:-20 .17:104 .28:80 .37:-10 .5:4 .6:0"), wingf=".08:-20 .17:118 .28:94 .37:0", lid=".12:0 .18:.9 .3:.9 .36:0")
    do("trionfa", extra={"far": ".06:0 .14:.9 .96:.9 1.06:0", "fire": ".12:1.2 .2:.85 .28:1.25 .38:.7 .5:1.7 .88:1.55 1.06:1", "tall": ".38:-.2 .5:.4 .64:.2 .76:.36 .88:.2 1.04:0", "open": ".38:-.5 .52:.9 .88:.8 1.06:0"}, y=".06:5 .12:-6 .2:6 .28:-6 .38:-18 .5:7 .6:3 .88:3 1.0:-3 1.08:0", x=".12:3 .28:-3 .38:0 .5:4 .88:3 1.05:0", kneel=".12:4 .28:4 .38:26 .5:-13 .88:-12 1.02:4 1.1:0", hf_y=".02:0 .07:20 .12:0 .42:0 .46:10 .5:0 .92:0 .97:7 1.02:0", hf_g=".02:0 .07:-34 .12:0", hf_x=".42:0 .5:24 .92:24 1.02:0", hn_y=".18:0 .23:20 .28:0", hn_g=".18:0 .23:-34 .28:0 .42:0 .52:-14 .9:-12 1.0:0",
       chest=".12:4 .28:4 .38:8 .5:-8 .88:-7 1.02:0", neck=".12:6 .2:-4 .28:6 .38:14 .5:-5 .88:-4 1.04:0", head=[".12:6 .2:-8 .28:6 .38:12 .5:-26 .88:-24 1.04:4 1.11:0", ".54~.86:0:1.8:.05"], jaw=".42:0 .5:18 .86:15 .96:0", **fire([".12:10 .28:-10 .38:8 .51:6 .7:24 .88:18 1.05:0", ".54~.88:0:4:.08"]), tail1=".12:-8 .28:8 .38:-14 .5:28 .88:24 1.05:0", **cape(".12:34 .2:20 .28:36 .38:-34 .52:112 .66:100 .78:110 .9:98 1.06:0"), wingf=".12:44 .2:30 .28:46 .38:-24 .52:128 .66:116 .78:126 .9:114 1.06:0", lid=".4:0 .5:.8 .86:.8 .96:0")
    # Sussulta: scatta sulle punte con una zampa raccolta, e il fuoco le schizza dritto in su.
    do("sussulta", extra={"tall": "^.06:.8 .2:.5 .36:.1 .5:0", "open": "^.06:-1.1 .3:-.6 .5:0"}, y="^.06:11 .26:7 .42:-4 .54:0", x="^.06:-9 .3:-6 .52:0", kneel="^.06:-9 .3:-6 .5:0", hn_g="^.06:-26 .28:-20 .42:0", hn_y="^.06:6 .28:4 .42:0", hf_y="^.06:30 .28:22 .42:0", hf_g="^.06:-50 .28:-40 .42:0", hf_x="^.06:4 .42:0", neck="^.06:-8 .3:-5 .5:0", neck_lungo="^.06:.24 .28:.14 .46:0", head="^.06:12 .22:-6 .42:0", **fire("^.06:0 .2:10 .34:-8 .52:0"), tail1="^.06:-24 .24:10 .42:0", **cape("^.06:44 .2:26 .42:0"), jaw="^.06:12 .2:0", lid=".1:0 .32:0 .36:1 .42:0")
    return off_ground(made, bones, picture, room=1.0, legs=legs, extra=BELLY)
