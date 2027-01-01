"""Upupa, stadio 3: un sacerdote del sole, lento e solenne. Attorno al viso ha un girasole che si chiude e sboccia: i petali
seguono il sole, si serrano quando ha paura, si afflosciano quando cade; dietro brucia una corona di fiamme. Le ali sono un mantello.
Colpisce chiudendo il fiore e riaprendolo di scatto sul becco, piomba librandosi come un sole e battendo a terra le due ali a
ventaglio, soffia sventolando il fuoco con le ali, posa inginocchiandosi, chiama con la fioritura intera, incita benedicendo con
un'ala e poi con l'altra, schiva avvolto nel mantello, cade in avanti con le ali distese e i petali appassiti."""

import numpy as np

from rig_float import off_ground
from rig_four import TAU, follow, gait, rise
from rig_hoopoe import add, writer
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_moves import wave

HEART = (110.0, 88.0)
# Le punte dei petali e delle fiammelle, in giro attorno al viso (da sinistra in basso, in senso orario).
PETALS = [(57, 96), (55, 69), (64, 46), (83, 31), (110, 23), (140, 30), (163, 48), (175, 76), (174, 98), (161, 119), (139, 137), (118, 146), (84, 137), (74, 117)]
FLARES = [(49, 80), (51, 55), (64, 30), (85, 12), (96, 27), (116, 11), (148, 4), (168, 25), (187, 48), (189, 82), (162, 110), (150, 131), (127, 146), (90, 137)]


def angle(tip):
    return np.degrees(np.arctan2(HEART[1] - tip[1], tip[0] - HEART[0]))


def near(how, lag=0.03):
    """L'ala vicina: gradi, + = su e poi avanti sopra la testa, - = giu' e poi avanti sul petto, come un mantello."""
    return follow({"wn1": 0.62, "wn2": 0.24, "wn3": 0.18}, how, lag)


def far(how, lag=0.03):
    """L'ala lontana: gradi, + = giu' davanti, - = su e indietro."""
    return follow({"wf1": 0.62, "wf2": 0.24, "wf3": 0.18}, how, lag)


def both(how, lag=0.03):
    """Le due ali insieme: + = alzate, - = calate ai fianchi."""
    from rig_four import scaled
    other = scaled(how, -1.0) if isinstance(how, str) else (lambda p: -how(p)) if callable(how) else -how
    return {**near(how, lag), **far(other, lag)}


def sized(clip, bone, way, longer, wider=0.0):
    """Allunga (o accorcia) un petalo nel suo verso: le ossa si allungano solo in su o di lato, quindi si dosano i due."""
    c, s = np.cos(np.radians(way)) ** 2, np.sin(np.radians(way)) ** 2
    tall, broad = longer * s + wider * c, longer * c + wider * s
    add(clip, f"{bone}.lungo", tall)
    add(clip, f"{bone}.largo", broad + 0.4 * tall)


def finish(title, clip, lines):
    """shut = quanto il fiore e' chiuso (sotto zero: spalancato), turn = di quanto gira, droop = petali che pendono, wind = piegati
    (+ = in avanti), glow = quanto brucia la corona, lag = ogni petalo un attimo dopo quello prima."""
    s, n = clip["seconds"], len(clip["tracks"]["body.x"])
    at = np.linspace(0, s, n)
    get = lambda name, base=0.0: np.asarray(lines.get(name, np.full(n, base)), float)
    shut, droop, wind, glow, lag = get("shut"), get("droop"), get("wind"), get("glow", 1.0), float(get("lag").max())
    add(clip, "ring.giro", get("turn"))
    gate = 1.0 if clip["loop"] else np.clip(np.minimum(at, s - at) * 7, 0, 1)
    turns = max(round(s * 0.45), 1)
    fast = max(round(s * 1.4), 1)

    def leaned(degrees, late):
        a = np.radians(degrees)
        toward = lambda way: np.sin(np.radians(way) - a)
        back = lambda v: np.interp((at - late) % s if clip["loop"] else np.maximum(at - late, 0.0), at, v)
        return back(droop) * toward(-90.0) + back(wind) * toward(180.0), back(shut)
    for k, tip in enumerate(PETALS):
        way = angle(tip)
        bent, closed = leaned(way, lag * k + 0.012 * (k % 3))
        # Chiudendosi si accorcia e si raccoglie verso l'alto, come un bocciolo.
        bent = bent + 70.0 * np.clip(closed, 0, 1) * np.sin(np.radians(90.0 - way))
        ripple = gate * np.sin(TAU * (turns * at / s - k / len(PETALS)))
        add(clip, f"petal{k + 1}.giro", bent + 2.6 * ripple)
        sized(clip, f"petal{k + 1}", way, -0.40 * closed + 0.035 * gate * np.sin(TAU * (turns * at / s - 2 * k / len(PETALS) + 0.2)) - 0.0022 * np.abs(droop), -0.12 * np.clip(closed, 0, 1))
    for k, tip in enumerate(FLARES):
        bent, closed = leaned(angle(tip), lag * k + 0.03)
        u = fast * at / s
        add(clip, f"flare{k + 1}.giro", 0.2 * bent + gate * (5.0 * np.sin(TAU * (u - 0.37 * k)) + 3.0 * np.sin(TAU * (2 * u - 0.61 * k))))
        sized(clip, f"flare{k + 1}", angle(tip), 0.14 * np.clip(glow - 1.0, 0.0, 0.8) + 0.45 * np.minimum(glow - 1.0, 0.0) - 0.6 * np.clip(closed, -0.3, 1) + gate * np.clip(glow, 0, 1.0) * (0.10 * np.sin(TAU * (2 * u - 0.53 * k)) + 0.05 * np.sin(TAU * (3 * u - 0.29 * k))), -0.4 * np.clip(closed, 0, 1))
    # Il vento la piega tutta insieme: girando ognuna per conto suo le fiamme si stirerebbero a blocchi.
    add(clip, "corona.giro", 0.3 * wind)
    grown = 0.18 * (glow - 1.0) - 0.60 * np.clip(np.maximum(shut, np.interp((at - 14 * lag) % s if clip["loop"] else np.maximum(at - 14 * lag, 0), at, shut)), -0.3, 1)
    grown = np.clip(grown, -0.72, 0.4)
    add(clip, "corona.lungo", grown)
    add(clip, "corona.largo", 1.4 * grown)


# Il bordo di sotto delle ali, ogni punto col suo osso.
EDGES = {"wn": [((234, 80), 3), ((224, 126), 3), ((207, 147), 2), ((192, 158), 2), ((180, 167), 1), ((226, 62), 3), ((236, 104), 3)],
         "wf": [((25, 66), 3), ((18, 90), 3), ((19, 106), 3), ((28, 124), 2), ((40, 140), 2), ((54, 153), 1), ((34, 68), 3)]}


def tips_up(made, bones, floor=256.0):
    """Le ali sono piu' lunghe della sua altezza: dove la punta andrebbe sotto terra l'ala si ripiega (si accorcia) quanto basta."""
    bone = {b[0]: (b[1], np.array(b[2], float), np.array(b[3], float)) for b in bones}
    folds = np.linspace(0, 0.66, 23)
    for clip in made.values():
        t = clip["tracks"]
        n = len(t["body.y"])
        get = lambda name: np.asarray(t[name], float) if name in t else np.zeros(n)
        for wing, edge in EDGES.items():
            chain = ["body", "chest", f"{wing}1", f"{wing}2", f"{wing}3"]
            need = np.full(n, folds[-1])
            for fold in folds[::-1]:
                # Dove finiscono le ossa, come le muove il gioco: una dopo l'altra, dal corpo alla punta.
                x, y, turn, place, last = 0.0, 0.0, 0.0, {}, None
                for name in chain:
                    pivot = bone[name][1]
                    if last is not None:
                        dx, dy = (pivot - bone[last][1])[:, None] * size
                        x, y = x + dx * np.cos(turn) + dy * np.sin(turn), y - dx * np.sin(turn) + dy * np.cos(turn)
                    else:
                        x, y = pivot
                    x, y = x - get(f"{name}.x"), y - get(f"{name}.y")
                    turn = turn + np.radians(get(f"{name}.giro"))
                    small = fold if name.startswith(wing) else 0.0
                    long = get(f"{name}.lungo")
                    size = np.array([1 - 0.4 * long + get(f"{name}.largo") - small, 1 + long - small])
                    place[name], last = (x, y, turn, size), name
                low = np.full(n, -np.inf)
                for point, at in edge:
                    x, y, turn, size = place[f"{wing}{at}"]
                    dx, dy = (np.array(point, float) - bone[f"{wing}{at}"][1])[:, None] * size
                    low = np.maximum(low, y - dx * np.sin(turn) + dy * np.cos(turn))
                need = np.where(low <= floor, fold, need)
            pad = "wrap" if clip["loop"] else "edge"
            wide = np.max(np.stack([np.roll(np.pad(need, 6, mode=pad), k)[6:-6] for k in range(-3, 4)]), 0)
            soft = np.convolve(np.pad(wide, 3, mode=pad), np.ones(7) / 7, "valid")
            for k in (1, 2, 3):
                add(clip, f"{wing}{k}.lungo", -soft)
                add(clip, f"{wing}{k}.largo", -1.4 * soft)
    return made


# Petto e fianchi: accucciandosi o stendendosi non passano sotto terra.
BELLY = [((84, 160), "chest"), ((86, 176), "body"), ((98, 188), "body"), ((151, 178), "body")]


def clips(r, bones, legs, picture):
    made, do = writer(r, finish)
    # Fermo: il fiore segue il sole piano piano, poi si socchiude, come un battito di ciglia lunghissimo, e risboccia.
    do("fermo", 6.0, loop=True, extra={"turn": "0:0 1.2:9 2.4:9 3.3:-7 4.0:-7 5.2:2 6.0:0", "shut": "0:0 3.5:0 4.15:.62 4.5:.6 5.0:-.14 5.5:0 6.0:0", "glow": "0:1 3.5:1 4.2:.7 5.0:1.35 5.6:1 6.0:1", "lag": 0.012},
       y=[wave(1.4, 0.0, 2), "0:0 3.6:0 4.3:-5 5.0:3 5.6:0 6.0:0"], chest=wave(1.4, 0.15, 2), kneel="0:0 1.3:-2 2.5:-2 3.4:3 4.3:7 5.0:-3 6.0:0", neck="0:0 1.3:-3 2.5:-3 3.4:2 4.3:5 5.0:-4 6.0:0", head="0:0 1.2:-8 2.4:-8 3.3:6 4.2:13 5.0:-7 5.6:-2 6.0:0", tail1="0:0 4.3:-9 5.0:7 5.7:0 6.0:0",
       **both([wave(3.0, 0.1, 2), "0:0 3.5:0 4.3:-34 4.6:-34 5.1:12 5.7:0 6.0:0"][1], 0.08), lid="0:0 .9:0 .98:1 1.06:0 3.7:0 4.0:1 4.6:1 4.85:0")
    # Va: in processione: passo lungo e posato, il mantello calato che dondola, il fiore dritto.
    made["cammina"] = gait(r, 1.2, (0.0, 0.5), 0.6, 34.0, 13.0, curl=20.0, late=0.8, y=wave(2.4, 0.15, 2, 0.5), x=wave(1.0, 0.0, 2), kneel=wave(2.0, 0.1, 2, 2.0), neck=wave(-2.0, 0.15, 2), head=wave(3.0, 0.3, 2, -2.0), tail1=wave(5.0, 0.2, 2, -3.0), **near(wave(7.0, 0.2, 1, -104.0), 0.06), **far(wave(7.0, 0.2, 1, 78.0), 0.06))
    n = len(made["cammina"]["tracks"]["body.x"])
    finish("cammina", made["cammina"], {"turn": 5.0 * np.sin(TAU * np.linspace(0, 1, n)), "wind": np.full(n, -4.0)})
    # Incede: da élite: passo alto da ballerina, il petto in fuori, le ali aperte a mantello che si alzano a turno, la corona che gira piano.
    made["incede"] = gait(r, 0.84, (0.0, 0.5), 0.45, 56.0, 24.0, curl=34.0, late=0.7, y=wave(4.6, 0.12, 2, 2.0), x=wave(1.5, 0.0, 2), kneel=wave(3.0, 0.1, 2, -3.0), neck=wave(-3.0, 0.15, 2, -4.0), head=wave(4.0, 0.3, 2, 3.0), tail1=wave(9.0, 0.2, 2, -8.0), **near(wave(16.0, 0.2, 1, -66.0), 0.05), **far(wave(16.0, 0.7, 1, 40.0), 0.05))
    n = len(made["incede"]["tracks"]["body.x"])
    finish("incede", made["incede"], {"turn": 11.0 * np.sin(TAU * np.linspace(0, 1, n)), "wind": -8.0 + 3.0 * np.sin(TAU * 2 * np.linspace(0, 1, n)), "glow": np.full(n, 1.1)})
    # Corre: falcate con le ali che spingono, i petali tirati indietro dal vento.
    made["corre"] = gait(r, 0.5, (0.0, 0.5), 0.36, 54.0, 20.0, curl=36.0, late=0.7, y=wave(6.0, 0.12, 2, 4.0), kneel=wave(3.0, 0.3, 2, 20.0), neck=wave(2.0, 0.1, 2, 2.0), head=wave(4.0, 0.2, 2, -20.0), tail1=wave(7.0, 0.2, 2, 6.0), **near(wave(17.0, 0.05, 2, -46.0)), **far(wave(-17.0, 0.05, 2, 8.0)))
    n = len(made["corre"]["tracks"]["body.x"])
    finish("corre", made["corre"], {"wind": -20.0 + 4 * np.sin(TAU * 2 * np.linspace(0, 1, n)), "glow": np.full(n, 1.15)})
    # Galoppa: vola: colpi d'ala grandi e lenti, le zampe distese dietro, il sole che va per il cielo.
    beat = lambda p: 4.0 + 44.0 * np.sin(TAU * (p + 0.05)) + 9.0 * np.sin(TAU * (2 * p + 0.3))
    do("galoppa", 0.9, loop=True, extra={"wind": lambda p: -24.0 - 7.0 * np.sin(TAU * (p + 0.3)), "glow": 1.2, "shut": lambda p: 0.08 + 0.08 * np.sin(TAU * (p + 0.1))}, y=lambda p: 30.0 - 12.0 * np.sin(TAU * (p - 0.02)), kneel=lambda p: 36.0 + 5.0 * np.sin(TAU * (p + 0.1)), front=1.0, back=1.0, tumble=1.0, hn_x=-12.0, hf_x=-16.0, hn_g=wave(6.0, 0.2, 1, -36.0), hf_g=wave(6.0, 0.35, 1, -30.0), hn_y=-2.0, hf_y=4.0,
       neck=wave(3.0, 0.4, 1, -4.0), head=wave(4.0, 0.5, 1, -30.0), tail1=wave(9.0, 0.3, 1, 4.0), **near(lambda p: beat(p) - 22.0, 0.04), **far(lambda p: -beat(p) - 30.0, 0.04))
    made["galoppa"]["stride"] = 400.0
    # Colpisce: il fiore si serra in un bocciolo, il becco parte come una lancia, e sul colpo i petali scoppiano aperti.
    do("morde", extra={"shut": ".3:.95 .37:1 .46:-.26 .62:-.16 .8:.2 .95:0", "glow": ".3:.5 .38:.5 .46:1.7 .62:1.35 .85:1 1.15:1", "wind": ".38:0 .46:-22 .62:-12 .8:0", "turn": ".34:-14 .46:12 .7:8 .95:0"}, x=".3:-15 .37:-17 .46:36 .62:33 .8:-4 .98:0", y=".3:-5 .37:-6 .46:-7 .62:-7 .8:3 .98:0", kneel=".3:-14 .37:-15 .46:28 .62:26 .8:-5 .98:0", hf_x=".35:0 .45:36 .66:36 .78:0", hf_y=".36:0 .4:12 .45:0 .66:0 .72:9 .78:0", chest=".34:-6 .46:8 .62:7 .8:0",
       neck=".34:-14 .46:12 .62:11 .8:-4 .96:0", neck_lungo=".34:-.12 .46:.3 .62:.24 .78:0", head=[".3:16 .37:18 .46:-52 .62:-48 .8:4 .98:0", ".47~.62:0:1.5:.03"], tail1=".34:-12 .46:18 .62:12 .8:-6 .96:0", **near(".3:-70 .37:-74 .47:24 .62:14 .82:-10 1.0:0", 0.012), **far(".3:44 .37:48 .47:-34 .62:-26 .82:8 1.0:0", 0.012), lid=".2:0 .28:.8 .4:.8 .45:0")
    # Piomba: un colpo d'ala solo e sale; resta sospeso, spalancato, un sole; poi viene giu' e batte a terra le ali come due ventagli.
    do("piomba", extra={"shut": ".28:.6 .42:-.1 .56:-.24 .67:.35 .84:.2 1.05:0", "glow": ".28:.7 .5:1.7 .6:1.7 .7:1.2 1.0:1 1.4:1", "droop": ".3:0 .42:26 .54:0 .64:-52 .72:30 .86:12 1.05:0", "turn": ".3:0 .6:26 .8:20 1.1:0"}, y=".16:-10 .3:-20 .4:50 .52:80 .59:78 .68:-14 .84:-15 1.02:4 1.2:0", x=".3:-4 .55:8 .68:20 .84:19 1.1:0", kneel=".3:10 .42:-10 .56:-5 .68:27 .84:25 1.02:-5 1.2:0", back=".31:0 .35:1 .62:1 .67:0", hn_g=".33:0 .46:-34 .6:-20 .67:0", hf_g=".33:0 .46:-30 .6:-14 .67:0", hn_y=".34:0 .5:8 .62:4 .67:0", hf_y=".34:0 .5:12 .62:6 .67:0", hf_x=".62:0 .68:16 .88:16 1.0:0", hn_x=".62:0 .68:-10 .88:-10 1.0:0",
       chest=".3:6 .5:-6 .68:8 .84:6 1.0:0", neck=".3:8 .5:-6 .68:12 .84:10 1.05:0", head=".3:14 .42:4 .56:-12 .68:4 .84:4 1.02:-8 1.2:0", tail1=".3:12 .5:-16 .68:16 .84:8 1.05:0", **near(".14:20 .29:42 .4:-84 .5:-4 .58:34 .68:-126 .84:-120 1.02:10 1.2:0", 0.014), **far(".14:-20 .29:-50 .4:58 .5:4 .58:-34 .68:42 .84:38 1.02:-8 1.2:0", 0.014), lid=".64:0 .69:1 .82:1 .92:0")
    # Soffia: due sventagliate: le ali passano sopra la testa e spingono avanti le fiamme della corona.
    do("soffia", extra={"glow": ".22:.75 .34:1.9 .43:1.35 .53:2.0 .7:1.2 .95:1 1.15:1", "wind": ".22:-26 .34:44 .43:20 .53:46 .7:10 .9:0", "shut": ".22:.35 .34:-.1 .6:-.1 .8:0"}, x=".22:-13 .34:10 .43:3 .53:13 .72:2 .95:0", y=".22:4 .34:-7 .43:-2 .53:-9 .75:0", kneel=".22:-13 .34:14 .43:5 .53:17 .75:-3 .95:0", hf_x=".22:0 .3:14 .7:14 .82:0", hf_y=".22:0 .26:8 .3:0 .7:0 .76:7 .82:0", chest=".22:-8 .34:7 .43:2 .53:8 .75:0", neck=".22:-10 .34:6 .43:0 .53:8 .75:-3 .95:0", head=".22:-16 .34:-4 .43:-8 .53:-2 .75:4 .95:0",
       tail1=".22:-12 .34:12 .43:4 .53:14 .78:-4 .95:0", **near(".22:-46 .34:98 .43:18 .53:104 .72:20 .82:-10 1.02:0", 0.016), **far(".22:-42 .34:46 .43:-14 .53:52 .72:6 .85:0", 0.016), lid=".26:0 .33:.6 .56:.6 .68:0")
    # Posa: si inginocchia, le punte delle ali toccano terra, i petali si inchinano e poi si rialzano uno dopo l'altro.
    do("posa", extra={"droop": ".24:10 .46:46 .56:44 .74:-10 .95:0", "shut": ".24:.1 .48:.5 .58:.45 .78:-.14 1.0:0", "glow": ".3:.9 .5:.6 .72:1.5 1.0:1 1.15:1", "lag": .012}, y=".12:3 .34:-22 .48:-30 .62:-29 .85:-6 1.0:2 1.1:0", x=".34:3 .6:3 .95:0", kneel=".12:-5 .34:12 .5:20 .62:18 .86:-3 1.06:0", hn_x=".1:0 .24:-20 .74:-20 .86:0", hn_y=".1:0 .17:9 .24:0 .74:0 .8:9 .86:0", hn_g=".12:0 .24:-24 .74:-24 .86:0", chest=".34:4 .5:8 .62:7 .88:0", neck=".12:-5 .34:8 .5:13 .62:12 .86:-3 1.05:0", head=".12:-8 .34:10 .5:20 .62:18 .84:-12 1.05:0", tail1=".34:8 .5:16 .62:14 .86:-6 1.05:0",
       **near(".12:22 .34:-62 .48:-98 .62:-94 .82:24 1.04:0"), **far(".12:-22 .34:44 .48:66 .62:62 .82:-22 1.04:0"), lid=".24:0 .36:1 .62:1 .74:0")
    # Chiama: si avvolge nel mantello, il fiore chiuso, trema; poi la fioritura: ali, petali e fiamme si aprono insieme.
    do("chiama", extra={"shut": ".26:.95 .5:1.05 .6:-.3 .88:-.24 1.12:0", "glow": ".26:.4 .5:.35 .61:2.0 .86:1.6 1.12:1 1.3:1", "turn": ".28:-26 .5:-30 .64:20 .88:26 1.16:0", "lag": .004}, y=".26:-12 .5:-15 .6:10 .7:6 .88:6 1.08:-3 1.2:0", x=".26:-3 .5:-4 .6:3 .88:2 1.1:0", kneel=".26:9 .5:12 .6:-8 .88:-7 1.08:2 1.2:0", hn_g=".54:0 .6:-14 .88:-10 1.0:0", hf_g=".54:0 .6:-14 .88:-10 1.0:0", chest=".26:6 .5:8 .6:-9 .88:-8 1.1:0", neck=".26:10 .5:13 .6:-9 .88:-8 1.1:0", head=[".26:18 .5:24 .6:-17 .88:-14 1.1:3 1.22:0", ".3~.5:0:1.4:.035"], jaw=".54:0 .6:14 .82:11 .94:0", tail1=".26:-12 .5:-15 .6:16 .88:12 1.12:0",
       **near(".26:-132 .5:-138 .61:26 .72:14 .88:18 1.12:0", 0.014), **far(".26:134 .5:144 .61:-28 .72:-16 .88:-20 1.12:0", 0.014), lid=".18:0 .26:1 .52:1 .58:0 .72:0 .78:.6 .9:.6 1.0:0")
    # Incita: benedice: stende un'ala avanti, poi l'altra, e a ogni gesto il fiore fa uno scatto, come un ingranaggio del sole.
    do("incita", extra={"turn": ".14:-5 .24:27 .3:24 .62:24 .7:18 .8:51 .86:48 1.14:48 1.45:0", "glow": ".16:.9 .26:1.5 .5:1.05 .7:.9 .82:1.7 1.15:1.3 1.4:1 1.5:1", "shut": ".14:.2 .26:-.14 .5:0 .7:.2 .82:-.2 1.2:-.1 1.4:0"}, y=".14:-4 .28:3 .55:1 .7:-5 .84:5 1.15:4 1.4:0", x=".14:-3 .28:5 .55:3 .7:-3 .84:6 1.15:5 1.4:0", kneel=".14:-3 .28:7 .55:5 .7:-4 .84:5 1.15:4 1.4:0", chest=".28:4 .7:-3 .84:3 1.15:2 1.4:0", neck=".14:-4 .28:5 .55:3 .7:-6 .84:-4 1.15:-3 1.4:0", head=".14:-6 .28:10 .55:7 .7:8 .84:-12 1.15:-10 1.42:0", tail1=".14:-5 .28:8 .7:-6 .84:10 1.15:7 1.42:0",
       **far(".14:-26 .28:52 .54:46 .7:-10 .84:-30 1.15:-26 1.42:0"), **near(".14:-30 .28:-46 .54:-42 .68:-30 .84:88 1.15:80 1.42:0"), lid=".2:0 .28:.8 .5:.8 .6:0 .86:.6 1.12:.6 1.24:0")
    # Colpito: i petali gli volano tutti da una parte, un passo indietro, e un'ala si alza a fare da scudo.
    do("colpito", 0.95, extra={"wind": ".07:-74 .2:44 .32:-26 .44:14 .58:0", "shut": ".07:.15 .24:.55 .5:.45 .74:-.1 .9:0", "glow": ".07:.35 .3:.45 .55:.6 .76:1.3 .95:1", "turn": ".07:-20 .22:10 .5:4 .8:0"}, x=".07:-22 .22:-28 .5:-25 .74:-4 .9:0", y=".07:5 .22:-13 .34:-9 .5:-11 .74:2 .9:0", kneel=".07:-22 .22:10 .36:6 .5:9 .74:-2 .9:0", hn_x=".05:0 .14:-32 .58:-32 .7:0", hn_y=".05:0 .09:11 .14:0 .58:0 .64:9 .7:0", hf_x=".1:0 .2:-12 .64:-12 .78:0", hf_y=".1:0 .15:9 .2:0 .64:0 .71:7 .78:0", chest=".07:-12 .22:6 .5:5 .74:0", neck=".07:-20 .22:10 .5:9 .74:0", head=".07:-34 .21:20 .34:10 .5:15 .74:-6 .9:0", jaw=".05:15 .2:4 .34:0", tail1=".07:-20 .22:14 .5:8 .76:0",
       **near(".08:44 .24:96 .5:90 .72:-10 .9:0", 0.014), **far(".08:-44 .24:30 .5:26 .72:-6 .9:0", 0.014), lid=".04:1 .4:1 .5:.4 .62:.4 .7:0")
    # Schiva: si chiude nel mantello, fiore compreso, e scivola indietro come un'ombra; poi riapre.
    do("schiva", extra={"shut": ".12:.92 .32:.9 .44:-.12 .54:0", "glow": ".12:.35 .32:.35 .45:1.3 .55:1", "wind": ".1:24 .3:16 .42:0"}, x=".04:3 .13:-23 .2:-24 .29:-39 .35:-39 .55:0", y=".12:-8 .32:-9 .44:3 .54:0", kneel=".12:-13 .2:3 .32:8 .44:-3 .54:0", chest=".12:5 .32:4 .44:0", hn_x=".02:0 .12:-34 .36:-34 .46:0", hn_y=".02:0 .07:8 .12:0 .36:0 .41:8 .46:0", hf_x=".06:0 .16:-28 .4:-28 .5:0", hf_y=".06:0 .11:8 .16:0 .4:0 .45:8 .5:0", neck=".12:8 .32:7 .45:0", head=".12:18 .32:16 .45:-4 .54:0", tail1=".12:14 .32:8 .46:-4 .54:0", **near(".12:-112 .2:-132 .32:-130 .45:14 .55:0", 0.008), **far(".12:96 .2:138 .32:134 .45:-12 .55:0", 0.008), lid=".08:0 .13:.8 .3:.8 .38:0")
    # Balza: un colpo d'ala solo, all'indietro, e si posa aprendosi.
    do("balza", extra={"droop": ".08:-24 .2:30 .36:-26 .46:16 .6:0", "shut": ".1:.2 .26:-.1 .44:.2 .6:0", "glow": ".2:1.3 .5:1 .7:1"}, y="0:-10 .1:18 .22:46 .3:36 .42:-9 .54:3 .66:0", x="0:2 .2:0 .42:0", kneel="0:5 .12:-12 .28:-9 .43:8 .56:-2 .67:0", back="0:0 .03:0 .06:1 .37:1 .42:0", hn_g=".06:0 .18:22 .34:10 .42:0", hf_g=".06:0 .18:16 .34:16 .42:0", hn_y=".06:0 .2:5 .42:0", hf_y=".06:0 .2:9 .42:0", neck=".12:-6 .28:-3 .44:8 .58:0", head=".12:-8 .28:-4 .44:10 .58:-3 .67:0", tail1=".12:16 .3:-14 .44:12 .6:0", **near("0:38 .13:-92 .26:-20 .38:32 .5:-6 .66:0", 0.014), **far("0:-38 .13:60 .26:8 .38:-32 .5:6 .66:0", 0.014), lid=".38:0 .44:.7 .52:0")
    # Cade: i petali appassiscono, le ali calano, le ginocchia cedono: si stende in avanti con le ali aperte a terra e la corona quasi spenta.
    do("cade", extra={"droop": ".12:-14 .3:34 .5:52 .66:20 .74:46 1.0:44", "shut": ".12:.1 .3:.2 .6:.45 1.0:.52", "glow": ".12:.7 .35:.45 .6:.15 .75:.1 1.0:.1", "wind": ".1:-30 .24:0 1.0:0", "turn": ".3:0 .7:-10 1.0:-10"}, x=".1:-9 .3:-4 .46:2 .64:26 1.0:28", y=".1:3 .3:-6 .44:-14 .64:-62 .71:-54 .8:-64 1.0:-64", kneel=".1:-11 .3:-5 .44:8 .63:80 .71:72 .8:78 1.0:78", hn_x=".44:0 .62:-40 1.0:-42", hf_x=".44:0 .62:-36 1.0:-38", hn_g=".46:0 .64:-26 1.0:-30", hf_g=".46:0 .64:-22 1.0:-26", chest=".1:-9 .3:4 .46:6 .63:0 1.0:0", neck=".1:-14 .3:8 .46:16 .64:14 .72:24 1.0:24", head=".1:-20 .3:14 .46:22 .64:-86 .71:-96 .8:-104 1.0:-104", tail1=".1:-12 .3:-8 .64:-50 .73:-74 1.0:-72",
       **near(".1:26 .3:-50 .44:-74 .62:-92 .7:-124 .78:-118 1.0:-120", 0.016), **far(".1:-26 .3:34 .44:50 .62:-36 .7:-66 .78:-52 1.0:-54", 0.016), wf1_y=".5:0 .66:14 1.0:16", jaw=".62:0 .68:8 .8:3 1.0:3", lid=".08:.8 .16:.4 .36:.8 .44:1 1.0:1")
    # Si rialza: le ali spingono, il corpo si raddrizza ancora chiuso nel fiore appassito, e per ultimo sboccia.
    clip = rise(r, made["cade"], 1.4, (0.34, 0.78), head=".22:0 .34:12 .56:-14 .8:16 .98:-9 1.18:0", neck=".34:-8 .56:-6 .8:10 .98:-5 1.18:0", kneel=".34:3 .6:-4 .8:10 .98:-4 1.18:0", y=".36:8 .56:16 .8:-8 .98:4 1.18:0", hn_y=".62:0 .72:10 .82:0", hf_y=".5:0 .6:12 .7:0", hn_x=".34:0 .54:-16 .74:0", hf_x=".34:0 .52:-14 .68:0", **near(".24:-6 .36:34 .48:-10 .6:14 .8:-44 1.0:22 1.22:0"), **far(".24:4 .36:-30 .48:8 .6:-10 .8:30 1.0:-22 1.22:0"), tail1=".5:10 .8:-8 1.0:7 1.2:0", lid=".3:0 .42:-.5 .56:-.2 .74:0 .82:.5 .9:0")
    made["si_rialza"] = clip
    at = np.linspace(0, 1.4, len(clip["tracks"]["body.x"]))
    line = lambda *points: np.interp(at, [p[0] for p in points], [p[1] for p in points])
    finish("si_rialza", clip, {"shut": line((0, 0), (0.5, 0.1), (0.8, 0.6), (1.0, -0.2), (1.2, 0), (1.4, 0)), "glow": line((0, 1), (0.8, 0.8), (1.0, 1.7), (1.22, 1), (1.4, 1)), "lag": line((0, 0.012), (1.4, 0.012))})
    # Stanco: il mantello che striscia, i petali che pendono. Impaurito: tutto chiuso, fiore e ali, e trema.
    do("stanco", 3.4, loop=True, extra={"droop": wave(4.0, 0.1, 1, 44.0), "shut": wave(0.05, 0.3, 1, 0.24), "glow": lambda p: 0.5 + 0.12 * np.sin(TAU * p) + 0.06 * np.sin(TAU * 3 * p), "turn": wave(2.0, 0.2, 1, 5.0)}, y="0:-13 .9:-10 1.35:-7 1.75:-17 2.3:-14 3.4:-13", x=wave(1.2, 0.2, 1), kneel="0:15 .9:13 1.35:10 1.8:19 2.4:16 3.4:15", hf_x=8.0, hn_x=-6.0, chest=wave(1.6, 0.1, 1, 7.0), chest_largo=wave(0.03, 0.0, 1), neck=wave(2.0, 0.12, 1, 15.0), head="0:9 .8:8 1.4:3 1.95:15 2.6:10 3.4:9", tail1=wave(3.0, 0.1, 1, -16.0), **near(wave(3.0, 0.15, 1, -112.0), 0.08), **far(wave(-3.0, 0.15, 1, 84.0), 0.08), lid="0:.5 .8:.6 1.4:1 2.2:1 2.6:.5 3.4:.5")
    shiver = lambda much, late=0.0: (lambda p: much * np.sin(TAU * (8 * p + late)))
    do("teme", 0.8, loop=True, extra={"shut": lambda p: 0.98 + 0.04 * np.sin(TAU * 8 * p), "glow": 0.3, "turn": shiver(1.5)}, y=lambda p: -12.0 + 0.7 * np.sin(TAU * 8 * p), x=-8.0, kneel=-3.0, hf_x=-8.0, chest=4.0, neck=lambda p: 6.0 + 1.0 * np.sin(TAU * 8 * p), head=lambda p: 15.0 + 1.3 * np.sin(TAU * (8 * p + 0.2)), tail1=lambda p: -14.0 + 1.6 * np.sin(TAU * 8 * p), **near(lambda p: -134.0 + 1.6 * np.sin(TAU * 8 * p), 0.0), **far(lambda p: 146.0 - 1.4 * np.sin(TAU * 8 * p), 0.0), lid="0:0 .3:0 .36:.9 .42:0 .8:0")
    made["teme"]["slow"] = (0.4, ["wn1", "wn2", "wn3", "wf1", "wf2", "wf3", "petal1", "petal2", "petal3", "petal4", "petal5", "petal6", "petal7", "petal8", "petal9", "petal10", "petal11", "petal12", "petal13", "petal14", "flare1", "flare2", "flare3", "flare4", "flare5", "flare6", "flare7", "flare8", "flare9", "flare10", "flare11", "flare12", "flare13", "flare14", "corona", "ring"])     # sono lunghe: arrivano piano, senza scatto
    # Pronto: le ali a mezz'aria, i petali tesi che vibrano, il peso avanti.
    do("pronto", 0.9, loop=True, extra={"shut": lambda p: 0.14 + 0.07 * np.sin(TAU * 2 * p), "glow": lambda p: 1.25 + 0.15 * np.sin(TAU * 2 * p), "wind": 9.0, "turn": wave(3.0, 0.1, 1)}, y=wave(2.0, 0.0, 1, -9.0), x=wave(1.5, 0.2, 1, 3.0), kneel=wave(1.5, 0.2, 1, 11.0), hf_x=13.0, hn_x=-9.0, neck=wave(1.0, 0.3, 1, 3.0), head=wave(1.5, 0.35, 1, -14.0), tail1=wave(4.0, 0.2, 1, 8.0), **near(wave(6.0, 0.1, 1, -24.0)), **far(wave(-6.0, 0.1, 1, 16.0)), lid=0.0)
    # Contento: si alza sulle punte, il fiore fa uno scatto e la corona divampa. Vinto: l'alba: chino e chiuso, poi i petali si aprono uno dopo l'altro.
    do("esulta", extra={"turn": ".08:-8 .18:30 .24:23 .4:26 .6:0", "shut": ".08:.35 .18:-.24 .38:-.12 .58:0", "glow": ".08:.8 .19:1.7 .4:1.2 .66:1"}, y=".08:-9 .19:9 .36:6 .5:-2 .6:0", kneel=".08:5 .19:-7 .36:-5 .52:0", hn_g=".1:0 .19:-18 .36:-12 .48:0", hf_g=".1:0 .19:-18 .36:-12 .48:0", hn_y=".1:0 .19:4 .36:3 .48:0", hf_y=".1:0 .19:4 .36:3 .48:0", chest=".08:3 .19:-6 .36:-4 .52:0", neck=".08:6 .19:-7 .36:-5 .54:0", head=".08:10 .19:-14 .36:-9 .56:0", tail1=".08:-8 .19:14 .36:8 .56:0", **both(".08:-40 .2:26 .3:14 .4:18 .6:0", 0.014), lid=".14:0 .2:.8 .36:.8 .44:0")
    do("trionfa", extra={"shut": ".18:1 .36:1 .5:-.24 .88:-.18 1.05:0", "lag": .02, "glow": ".18:.4 .36:.35 .72:1.8 .9:1.5 1.12:1", "turn": ".2:-24 .36:-26 .8:10 1.08:0"}, y=".18:-22 .36:-23 .66:8 .88:7 1.02:-2 1.1:0", kneel=".18:15 .36:16 .66:-7 .88:-6 1.05:0", hn_g=".56:0 .68:-14 .88:-10 .98:0", hf_g=".56:0 .68:-14 .88:-10 .98:0", chest=".18:7 .36:8 .66:-8 .88:-7 1.05:0", neck=".18:12 .36:13 .66:-8 .88:-7 1.05:0", head=".18:24 .36:27 .66:-15 .88:-13 1.06:0", jaw=".56:0 .66:12 .84:9 .94:0", tail1=".18:-10 .36:-12 .68:14 .88:10 1.06:0", **near(".18:-120 .36:-128 .64:26 .76:14 .88:20 1.08:0", 0.03), **far(".18:84 .36:90 .64:-28 .76:-16 .88:-22 1.08:0", 0.03), lid=".12:0 .18:1 .46:1 .58:0 .7:.7 .86:.7 .96:0")
    # Sussulta: il fiore si chiude di scatto e le ali gli si stringono addosso.
    do("sussulta", extra={"shut": "^.06:1 .24:.85 .4:-.1 .52:0", "glow": ".05:.4 .24:.5 .42:1.2 .6:1", "turn": "^.06:-12 .3:-6 .5:0"}, y="^.06:7 .24:-4 .44:0", x="^.06:-10 .3:-7 .52:0", kneel="^.06:-9 .3:-5 .5:0", neck="^.06:-8 .28:-2 .46:0", head="^.06:-13 .22:8 .44:0", hf_y="^.06:10 .18:0 .4:0", hf_x="^.06:-6 .2:-10 .36:-8 .46:0", tail1="^.06:-20 .24:8 .42:0", **near("^.09:-92 .24:-104 .42:8 .54:0", 0.004), **far("^.09:62 .24:72 .42:-6 .54:0", 0.004), jaw="^.06:12 .2:0", lid=".3:0 .34:1 .4:0")
    off_ground(made, bones, picture, room=1.0, legs=legs, extra=BELLY)
    return tips_up(made, bones)
