"""Fregata, stadio 3: una regina che danza. Tutto e' ampio e lento, e finisce in una posa: le ali si aprono come un sipario, le due code la
seguono come nastri. Colpisce rovesciandosi all'indietro: le code di brace frustano in avanti e disegnano un arco di fuoco solo. Soffia dopo aver
tambureggiato sulla sacca: il fuoco le sale lungo il collo, si vede salire, ed esce a cono, enorme. Chiama con la raggiera spalancata, a colpi di
becco. Quando sviene il fuoco le si spegne dall'alto in basso e lei si corica su un fianco, le code stese."""

import numpy as np

from rig_float import afloat, stride
from rig_four import TAU, later, layers, rise
from rig_four import scaled as scaled_row
from rig_frigate import Place, breathe, carry, count, flicker, grown, lasting, line, on_floor, scale, stream, writer
from rig_moves import wave

MOUTH = (92, 59)
HOVER = 14.0
OWN = {"air": 1.0, "tall": 1.0, "wide": 1.0, "glow": 1.0}
POINTS = [("head", 56, 83), ("head", 60, 66), ("c2", 140, 4), ("c3", 170, 8), ("c4", 184, 30), ("c5", 166, 52), ("sac", 115, 148), ("sac", 90, 126), ("body", 120, 170), ("sp4", 81, 144), ("sp5", 94, 156), ("sp10", 166, 151), ("sp9", 175, 132), ("sp6", 150, 65), ("cl1", 117, 172), ("cl2", 138, 168),
          ("ta4", 72, 246), ("ta4", 66, 230), ("ta3", 84, 210), ("ta2", 112, 206), ("tb4", 84, 243), ("tb4", 104, 252), ("tb3", 134, 232), ("tb2", 146, 205),
          ("wla", 16, 124), ("wla", 24, 90), ("wlb", 20, 165), ("wlc", 43, 140), ("wlc", 60, 133), ("wl2", 76, 66), ("wrc", 237, 156), ("wrb", 240, 118), ("wrd", 205, 128), ("wra", 210, 63), ("wr2", 165, 57)]


def slow(how, d):
    return later(how, d) if isinstance(how, str) else (lambda p: how(p - d)) if callable(how) else how


def scaled(how, much):
    """Come rig_four.scaled, ma anche per un'onda o un numero."""
    return scaled_row(how, much) if isinstance(how, str) else (lambda p: much * how(p)) if callable(how) else much * how


def wings(up, fan=None, right=None, lag=0.03):
    """Il sipario: up = quanto si alzano (gradi, + = in su), fan = quanto si aprono le penne; right = quella destra, se fa altro."""
    r = up if right is None else right
    out = {"wl1": scaled(up, -0.55), "wl2": scaled(slow(up, lag), -0.45), "wr1": scaled(r, 0.55), "wr2": scaled(slow(r, lag), 0.45)}
    if fan is not None:
        late = slow(fan, 2 * lag)
        out |= {"wla": scaled(late, -0.8), "wlb": scaled(late, 0.15), "wlc": scaled(late, 0.9), "wra": scaled(late, 0.8), "wrb": scaled(late, 0.35), "wrc": scaled(late, -0.2), "wrd": scaled(late, -0.9)}
    return out


def tails(how, lag=0.05, shares=(0.30, 0.30, 0.24, 0.20), other=0.86, curl=None):
    """Le due code come nastri: ogni pezzo arriva dopo quello prima, la seconda coda dopo la prima. + = all'indietro, - = in avanti."""
    out = {}
    for k, share in enumerate(shares):
        out[f"ta{k + 1}"] = scaled(slow(how, lag * k), share)
        out[f"tb{k + 1}"] = scaled(slow(how, lag * (k + 0.7)), share * other)
    if curl is not None:
        out = layers(out, {f"{t}{k}": scaled(slow(curl, lag * k), 0.5) for t in ("ta", "tb") for k in (3, 4)})
    return out


def crest(how, lag=0.02):
    """La cresta: + = si apre a raggiera, - = si chiude."""
    return {name: scaled(slow(how, lag * k), much) for k, (name, much) in enumerate((("c1", 0.7), ("c2", 0.5), ("c3", 0.12), ("c4", -0.3), ("c5", -0.7)))}


def clips(r, bones, spines, small):
    rows = {}

    def finish(title, clip, lines):
        rows[title] = lines
        t, n = clip["tracks"], count(clip)
        breathe(clip, lines, OWN, fires=(("fire", 1.4, 0.0, 0.07, 3.0), ("core", 2.1, 0.3, 0.12, 5.0)), most=1.22, still=("arc", "burst", "fan", "blow", "blow2"))
        # La fiamma del collo e le braci in punta alle code, col loro passo; si accendono e si spengono a parte.
        for bone, name, rate, late, much, bend in (("tf1", "low", 1.9, 0.1, 0.08, 1.0), ("tf2", "high", 2.3, 0.4, 0.10, 1.5)):
            up, fat, lean = flicker(clip, bone, rate, late, much, bend)
            size = lasting(clip, lines[name], 1.0) if isinstance(lines.get(name), str) else line(clip, lines.get(name, 1.0))
            scale(clip, bone, size * up, np.minimum(size, 1.0) * fat)
        for bone, late in (("ta4", 0.0), ("tb4", 0.4)):
            up, fat, lean = flicker(clip, bone, 1.7, late, 0.06, 4.0)
            t[f"{bone}.lungo"], t[f"{bone}.largo"] = up - 1.0, fat - 1.0
            t[f"{bone}.giro"] = t.get(f"{bone}.giro", 0.0) + lean
        for k in (1, 2, 3):
            up, fat, lean = flicker(clip, f"g{k}", 4.0, 0.3 * k, 0.12, 3.0)
            size = line(clip, lines.get(f"g{k}", 0.0))
            scale(clip, f"g{k}", size * up, size * fat)
        # La raggiera: ogni spina si allunga nel suo verso, dall'alto in basso.
        for k, (name, a, b) in enumerate(spines):
            way = np.array(b, float) - np.array(a, float)
            way /= np.hypot(*way)
            much = line(clip, lines.get("ruff", 0.0))
            shift = int(round(1.2 * (k % 5)))
            much = np.roll(much, shift) if clip["loop"] else np.concatenate([np.full(shift, much[0]), much[:n - shift]])
            turn = np.radians(t["body.giro"])
            dx, dy = way[0] * np.cos(turn) + way[1] * np.sin(turn), way[1] * np.cos(turn) - way[0] * np.sin(turn)
            t[f"{name}.x"], t[f"{name}.y"] = -dx * much, -dy * much

    made, do = writer(r, finish)
    # Ferma: sospesa, le ali respirano, le code fanno onde lente; poi si allunga il collo, apre appena la raggiera, si lascia guardare.
    do("fermo", 6.0, loop=True, y="0:0 1.1:6 2.5:-3 3.7:8 5.0:1 6.0:0", roll=[wave(1.6, 0.2, 1)], n1="0:0 2.6:0 3.3:-5 4.4:-5 5.2:0 6.0:0", n2="0:0 2.6:0 3.4:7 4.4:7 5.3:0 6.0:0", head="0:0 1.4:3 2.6:0 3.4:-9 4.4:-10 5.2:3 6.0:0", **wings(wave(5.0, 0.15, 2), "0:0 2.6:0 3.4:9 4.5:8 5.3:0 6.0:0"), **tails(wave(7.0, 0.1, 2), 0.07, curl=wave(5.0, 0.4, 1)), **crest("0:0 2.6:0 3.3:16 4.5:13 5.2:-3 6.0:0"), lid="0:.08 1.7:.08 1.78:1 1.86:.08 3.0:.08 3.6:.55 4.4:.5 4.7:.08 5.5:.08 5.58:1 5.66:.08 6.0:.08",
       extra={"air": [wave(0.02, 0.1, 2, 1.0), "0:0 2.6:0 3.4:.1 4.4:.1 5.2:0 6.0:0"], "ruff": "0:0 2.6:0 3.4:5 4.5:4.5 5.3:0 6.0:0", "glow": "0:1 2.6:1 3.6:1.12 4.6:1 6.0:1"})
    # Va: scivola in avanti a passi di danza, un'ala su e una giu'. Corre: distesa, le code dietro come nastri. Galoppa: a grandi bracciate.
    do("cammina", 1.6, loop=True, x=2.0, y=wave(4.0, 0.0, 2), roll=wave(5.0, 0.1, 1, 5.0), n1=wave(3.0, 0.3, 1, -3.0), n2=wave(3.0, 0.4, 1, 2.0), head=wave(4.0, 0.6, 1, -4.0), **wings(wave(14.0, 0.0, 1, 4.0), wave(5.0, 0.2, 1), wave(14.0, 0.5, 1, 4.0)), **tails(wave(12.0, 0.25, 1, 18.0), 0.08), lid=0.2, cl1=8.0, cl2=8.0, extra={"air": wave(0.025, 0.3, 1, 1.0)})
    # Da élite: plana a petto in fuori con la sacca accesa; una bracciata larga, poi resta appesa alle ali aperte, le code a strascico.
    do("incede", 1.5, loop=True, x="0:0 .4:5 1.0:3 1.5:0", y="0:-5 .3:8 .75:10 1.2:0 1.5:-5", roll="0:2 .35:-6 .9:-3 1.5:2", n1="0:0 .4:-6 1.0:-4 1.5:0", n2="0:0 .45:8 1.0:6 1.5:0", head="0:-4 .4:6 1.0:2 1.5:-4", **wings("0:30 .15:26 .42:-34 .6:-28 1.1:-8 1.5:30", "0:12 .38:-6 .7:8 1.1:10 1.5:12", lag=0.05), **tails(wave(13.0, 0.2, 1, 34.0), 0.1), **crest(wave(5.0, 0.2, 1, 6.0)), lid=0.2, cl1=14.0, cl2=14.0,
       extra={"air": wave(0.05, 0.1, 1, 1.05), "ruff": 2.0, "glow": wave(0.12, 0.1, 1, 1.12)})
    do("corre", 0.9, loop=True, x=6.0, y="0:-4 .2:8 .45:10 .7:0 .9:-4", roll="0:24 .25:18 .55:27 .9:24", n1="0:8 .3:2 .6:10 .9:8", n2="0:8 .3:4 .6:10 .9:8", head="0:-34 .3:-26 .6:-37 .9:-34", **wings("0:34 .22:-30 .42:-20 .68:30 .9:34", "0:12 .22:-8 .5:-4 .72:10 .9:12", lag=0.05), **tails(wave(12.0, 0.1, 1, 62.0), 0.09, (0.42, 0.28, 0.18, 0.12)), **crest(-14.0), lid=0.4, cl1=26.0, cl2=26.0, extra={"air": 0.94, "ruff": -3.0, "glow": wave(0.08, 0.2, 2, 1.08)})
    do("galoppa", 0.8, loop=True, x="0:-6 .24:10 .5:4 .8:-6", y="0:-12 .16:4 .34:26 .54:14 .8:-12", roll="0:34 .18:18 .36:14 .58:32 .8:34", n1="0:-10 .2:16 .4:12 .8:-10", n2="0:-12 .24:18 .44:12 .8:-12", head="0:-16 .2:-42 .44:-34 .8:-16", **wings("0:56 .1:44 .27:-56 .4:-44 .62:36 .8:56", "0:16 .24:-7 .5:-4 .66:12 .8:16", lag=0.05), **tails(wave(26.0, 0.1, 1, 56.0), 0.10, (0.42, 0.30, 0.20, 0.14)), **crest(-20.0), lid=0.5, cl1=30.0, cl2=30.0, extra={"air": wave(0.06, 0.3, 1, 0.95), "tall": wave(0.05, 0.1, 1, 1.0), "ruff": -4.0, "glow": wave(0.10, 0.2, 1, 1.1)})
    stride(made, incede=228.0, cammina=150.0, corre=380.0, galoppa=540.0)
    # Colpisce: si china e raccoglie le code dietro; poi si rovescia, e le code frustano in avanti e in su: un arco solo.
    do("morde", x=".14:-8 .32:-28 .37:-26 .46:26 .56:42 .76:20 1.04:0", y=".14:-2 .32:10 .37:8 .46:30 .56:42 .68:40 .84:14 1.04:0", roll=".14:8 .32:26 .37:24 .46:-34 .55:-50 .68:-38 .86:-6 1.04:0", n1=".14:6 .32:14 .46:-18 .58:-10 .76:6 1.04:0", n2=".14:4 .32:12 .46:-14 .58:6 .76:4 1.04:0", head=".14:6 .32:-12 .46:26 .58:34 .76:10 1.04:0", **wings(".14:-10 .32:34 .38:30 .47:-34 .58:-22 .78:16 1.06:0", ".32:14 .47:-6 .6:12 .8:4 1.0:0"),
       **{"ta1": ".14:14 .32:34 .37:32 .455:-19 .55:-34 .7:-20 .9:-4 1.06:0", "ta2": ".16:12 .33:30 .385:34 .46:26 .56:21 .72:2 .92:4 1.06:0", "ta3": ".18:8 .34:22 .39:34 .465:16 .57:15 .74:-6 .92:4 1.08:0", "ta4": ".2:6 .36:18 .4:36 .475:-50 .58:-60 .75:-24 .93:6 1.09:0", "tb1": ".14:12 .32:28 .375:30 .46:-22 .56:-38 .72:-24 .92:-4 1.08:0", "tb2": ".16:10 .33:26 .39:32 .465:5 .57:4 .74:-4 .94:6 1.08:0", "tb3": ".18:8 .34:18 .395:32 .47:25 .58:21 .75:-2 .94:4 1.09:0", "tb4": ".2:6 .36:14 .405:30 .48:18 .59:13 .76:-4 .95:6 1.1:0"},
       **crest(".32:-14 .47:26 .7:8 .95:0"), lid=".14:.3 .32:.6 .4:.1 .6:.3 .9:.1 1.05:0", cl1=".32:14 .46:-24 .7:-8 .9:0", cl2=".32:14 .46:-24 .7:-8 .9:0", extra={"air": ".14:1.04 .32:1.26 .38:1.24 .47:.86 .7:.94 .95:1", "glow": ".32:1.2 .47:.9 .9:1", "ruff": ".32:-4 .47:9 .7:3 .9:0"})
    # Piomba: sale e si chiude nel sipario; scende dritta e, toccando, spalanca tutto: le divampa attorno una corona di fuoco.
    do("piomba", x=".14:-8 .28:-10 .46:26 .56:46 .68:66 .76:68 .92:42 1.18:0", y=".14:-6 .26:-10 .42:64 .5:74 .57:64 .68:2 .73:-2 .84:10 1.0:22 1.2:0", roll=".14:8 .28:10 .42:-10 .54:4 .68:-8 .76:-4 .95:-10 1.18:0", squash=".26:.05 .42:-.05 .56:-.06 .69:.09 .78:-.03 .9:0", n1=".14:8 .28:10 .44:-10 .56:12 .68:-6 .78:-14 1.0:-2 1.18:0", n2=".14:8 .28:10 .44:-8 .56:14 .68:0 .78:-8 1.0:0 1.18:0", head=".14:8 .28:4 .44:-14 .56:26 .66:20 .75:-20 .9:-14 1.18:0", **wings(".14:-14 .26:-24 .36:44 .46:36 .56:-62 .66:-60 .72:58 .84:50 1.0:-8 1.16:8 1.28:0", ".26:-4 .36:14 .56:-8 .66:-8 .73:26 .88:18 1.05:0", lag=0.015), **tails(".14:10 .28:14 .42:-24 .56:4 .66:0 .73:34 .84:20 1.0:-14 1.2:0", 0.03, curl=".6:0 .74:-30 .9:-14 1.1:0"),
       **crest(".28:-14 .42:14 .58:-20 .66:-20 .74:30 .9:22 1.12:0"), lid=".14:.4 .28:.2 .54:.8 .66:.9 .72:.1 1.0:.2 1.2:0", cl1=".5:10 .68:-16 .9:0", cl2=".5:10 .68:-16 .9:0", extra={"air": ".28:1.1 .46:1.3 .66:1.36 .74:1.06 .9:.9 1.12:1", "tall": ".66:1.02 .71:.84 .8:1.1 .9:1", "glow": ".46:1.15 .66:1.22 .78:1.1 1.0:.9 1.2:1", "ruff": ".28:-3 .56:-3 .66:-3 .73:15 .9:10 1.12:0"})
    # Soffia: tre colpi di becco sulla sacca; il fuoco sale lungo il collo; poi spalanca il becco e la fiammata riempie tutto davanti.
    do("soffia", x=".1:-4 .24:-14 .33:-18 .4:12 .5:-16 .84:-30 .98:-10 1.12:0", y=".1:4 .24:14 .33:18 .4:4 .84:8 1.1:0", roll=".1:-2 .24:-8 .33:-14 .4:12 .55:6 .84:0 1.1:0", n1=".05:8 .09:3 .13:9 .17:3 .21:9 .33:-14 .4:12 .84:6 1.08:0", n2=".05:22 .09:10 .13:24 .17:10 .21:24 .33:-18 .4:16 .84:10 1.08:0", head=".05:40 .09:14 .13:42 .17:14 .21:42 .33:14 .4:-34 .5:-30 .84:-30 .96:-8 1.1:0", jaw=[".32:0 .38:27 .84:25 .94:4 1.02:0", ".42~.84:0:2:.04"], **wings(".1:10 .24:26 .33:38 .41:-26 .55:-4 .7:-14 .84:6 1.0:14 1.14:0", ".24:10 .33:16 .42:-4 .6:10 .84:8 1.0:0"), **tails(".12:-10 .33:-34 .42:30 .6:44 .84:36 1.0:6 1.14:0", 0.04), **crest(".12:-10 .3:-16 .4:29 .6:28 .84:28 1.02:0"), lid=".06:.6 .22:.7 .32:.9 .38:.1 .84:.25 1.0:0", cl1=".33:-8 .42:16 .84:10 1.0:0", cl2=".33:-8 .42:16 .84:10 1.0:0",
       extra={"air": ".05:.96 .08:1.12 .13:1.06 .17:1.26 .21:1.18 .28:1.44 .35:1.4 .45:1.16 .84:.72 .96:.9 1.08:1", "tall": ".05:.93 .08:1.05 .13:.92 .17:1.05 .21:.92 .26:1.04 .32:1", "wide": ".05:1.05 .08:.97 .13:1.06 .17:.97 .21:1.06 .26:1", "glow": ".21:1.15 .3:1.22 .5:1.1 .84:.75 1.05:1", "g1": ".2:0 .25:1.0 .32:.9 .8:.8 .86:0", "g2": ".24:0 .29:1.05 .34:1.0 .8:.9 .87:0", "g3": ".28:0 .33:1.1 .8:1.0 .88:0", "ruff": ".1:3 .2:5 .33:7 .41:14 .84:9 1.02:0"})
    # Posa: scende in un inchino e lascia una corona di fuoco piccola davanti a se', soffiandola piano.
    do("posa", x=".12:-6 .24:-8 .36:16 .6:14 .82:-4 1.0:0", y=".12:8 .24:12 .36:-8 .6:-8 .82:4 1.0:0", roll=".12:-4 .24:-6 .36:20 .6:20 .82:-3 1.0:0", n1=".12:-6 .24:-10 .36:20 .6:18 .82:-3 1.0:0", n2=".12:-6 .24:-10 .36:18 .6:16 .82:-3 1.0:0", head=".12:-4 .24:-6 .36:14 .6:8 .82:-6 1.0:0", jaw=".28:0 .36:18 .56:16 .64:0", **wings(".12:8 .24:18 .37:40 .6:44 .82:-8 1.0:0", ".24:6 .4:14 .62:14 .84:0"), **tails(".24:-14 .38:30 .6:26 .82:-10 1.02:0", 0.04), **crest(".24:-8 .38:14 .62:10 .84:0"), lid=".24:.4 .36:.7 .6:.7 .8:.2 1.0:0", extra={"air": ".12:1.04 .24:1.22 .36:1.1 .6:.86 .84:1.03 1.0:1", "glow": ".24:1.15 .6:.85 1.0:1", "g3": ".24:0 .34:.9 .56:.8 .64:0", "g2": ".2:0 .3:.9 .52:.8 .6:0", "ruff": ".24:2 .4:6 .64:4 .84:0"})
    # Chiama: si apre tutta, raggiera, cresta, ali, sacca al massimo, e batte il tamburo.
    beat = lambda up, down, first=0.34, gap=0.17, many=4: " ".join(f"{first + gap * k:.3f}:{down} {first + gap * k + 0.075:.3f}:{up}" for k in range(many))
    do("chiama", y=".14:-8 .28:16 .9:20 1.12:0", x=".14:0 .3:-6 .9:-6 1.1:0", roll=".14:6 .28:-8 .9:-8 1.1:0", n1=".14:10 .26:-8 " + beat(-4, 8) + " 1.12:0", n2=".14:10 .26:-10 " + beat(-2, 24) + " 1.12:0", head=".14:6 .26:-14 " + beat(-6, 46) + " 1.12:0", **wings(".14:-34 .28:62 .4:56 .6:64 .8:56 .92:60 1.1:-6 1.22:0", ".14:-6 .3:30 .9:28 1.1:0"), **tails(".14:8 .3:-16 .5:14 .7:-14 .9:12 1.12:0", 0.04, curl=".14:0 .34:-26 .9:-24 1.12:0"), **crest(".14:-20 .28:28 .9:27 1.08:-6 1.2:0"), lid=".14:.6 .28:.7 .9:.7 1.02:.1 1.16:0", cl1=".3:-10 .9:-10 1.1:0", cl2=".3:-10 .9:-10 1.1:0",
       extra={"air": ".14:.92 .27:1.36 .34:1.3 .42:1.42 .51:1.36 .59:1.48 .68:1.4 .76:1.54 .85:1.44 .93:1.5 1.1:1.02 1.2:1", "tall": ".31:1 .345:.91 .4:1.04 .47:1 .515:.91 .57:1.04 .64:1 .685:.91 .74:1.04 .81:1 .855:.91 .92:1.03 1.05:1", "wide": ".31:1 .345:1.05 .4:.98 .47:1 .515:1.05 .57:.98 .64:1 .685:1.05 .74:.98 .81:1 .855:1.05 .92:.98 1.05:1", "glow": ".27:1.15 .42:1.22 .9:1.22 1.1:1", "ruff": ".14:-3 .28:17 .42:15 .6:18 .9:17 1.1:0", "g1": ".36:0 .44:.7 .5:.4 .61:.8 .67:.4 .78:.9 .84:.4 .92:.7 1.0:0", "g2": ".55:0 .64:.7 .7:.4 .8:.9 .86:.5 .94:.7 1.02:0"})
    # Incita: raccoglie un'ala sul petto e la lancia in avanti, tutta distesa: andate.
    do("incita", x=".18:-10 .4:-16 .56:26 .8:30 1.1:16 1.4:0", y=".18:4 .4:12 .56:18 .8:22 1.1:12 1.4:0", roll=".18:8 .4:14 .56:-12 .8:-10 1.1:-4 1.4:0", n1=".18:6 .4:12 .56:-10 .9:-8 1.35:0", n2=".18:6 .4:14 .56:-6 .9:-6 1.35:0", head=".18:4 .4:10 .56:-16 .7:-12 .9:-16 1.35:0", jaw=".5:0 .57:18 .72:8 .84:18 1.0:0", **wings(".18:-26 .4:-58 .56:66 .8:58 1.1:44 1.34:-4 1.46:0", ".18:-4 .4:-8 .58:26 .9:20 1.3:0", right=".18:20 .4:40 .56:-20 .8:20 1.1:26 1.34:0"), **tails(".18:16 .4:34 .57:-40 .75:-16 1.0:-22 1.35:0", 0.05), **crest(".4:-18 .57:29 .9:28 1.3:0"), lid=".18:.5 .4:.8 .52:.1 1.1:.1 1.2:1 1.28:.1 1.4:0", extra={"air": ".18:1.04 .4:1.3 .58:1.18 .9:1.16 1.3:1", "glow": ".4:1.2 .6:1.22 1.3:1", "ruff": ".4:-4 .58:12 .9:9 1.3:0", "g1": ".48:0 .56:.9 .9:.6 1.05:0", "g2": ".5:0 .6:.9 .9:.6 1.05:0"})
    # Colpita: il fuoco cala di colpo, si piega in due all'indietro, le code e le penne vanno per conto loro; si ricompone e riapre tutto, gelida.
    do("colpito", 1.1, x="^.05:-14 .16:-42 .3:-46 .56:-36 .8:-12 1.02:0", y="^.05:8 .16:14 .3:-6 .44:-8 .7:8 1.02:0", roll="^.05:-14 .15:-34 .3:-20 .46:14 .62:10 .82:-4 1.02:0", n1="^.05:16 .13:-20 .28:14 .46:22 .64:14 .84:-6 1.04:0", n2="^.05:20 .13:-28 .27:16 .46:20 .64:12 .84:-6 1.04:0", head="^.05:30 .13:-36 .26:26 .44:24 .62:14 .84:-12 1.04:0", jaw="^.05:26 .2:18 .34:4 .44:0", **wings("^.05:40 .14:-50 .26:-20 .4:-50 .6:-44 .8:34 .96:-6 1.06:0", "^.05:20 .16:-8 .3:6 .46:-8 .64:-6 .82:16 1.0:0", lag=0.02), **tails("^.05:26 .16:-60 .32:30 .48:-10 .64:14 .84:-10 1.04:0", 0.03, curl="^.08:-30 .24:34 .44:0"), **crest("^.05:32 .18:-26 .34:6 .6:-14 .82:26 1.02:0"), lid="^.04:1 .34:1 .42:.6 .56:1 .7:.5 .84:.1 1.0:0", cl1="^.05:-20 .2:24 .44:0", cl2="^.05:-26 .2:20 .46:0",
       extra={"air": "^.05:.84 .14:1.06 .26:.8 .5:.78 .8:1.18 1.0:1", "tall": "^.05:.8 .13:1.14 .22:.9 .34:1.05 .46:1", "wide": "^.05:1.18 .13:.9 .22:1.08 .34:.97 .46:1", "glow": "^.05:.45 .3:.55 .6:.6 .82:1.2 1.04:1", "low": "^.05:.4 .5:.4 .8:1.1 1.0:1", "high": "^.05:.15 .56:.2 .84:1.1 1.04:1", "ruff": "^.05:12 .16:-3 .6:-3 .82:10 1.0:0"})
    # Schiva: gira su se' stessa e si fa di lato, un'ala alta e una bassa, le code che chiudono il giro.
    do("schiva", x=".05:4 .15:-26 .3:-34 .46:-6 .55:0", y=".04:8 .13:-2 .25:28 .35:20 .46:-6 .55:0", roll=".05:6 .15:-26 .3:-30 .43:-4 .55:0", n1=".05:4 .15:16 .3:18 .44:0", n2=".05:4 .15:14 .3:18 .44:0", head=".05:-12 .15:-22 .26:-4 .36:12 .46:-6 .55:0", **wings(".05:-10 .14:50 .28:58 .42:-10 .55:0", ".14:14 .3:14 .44:0", right=".05:-10 .14:-50 .28:-56 .42:10 .55:0", lag=0.015), **tails(".05:-8 .16:58 .28:40 .42:-24 .55:0", 0.025, curl=".16:30 .3:20 .46:0"), **crest(".14:-16 .3:-10 .43:14 .54:0"), lid=".05:.5 .3:.5 .44:0", extra={"air": ".14:.86 .3:.88 .44:1.05 .54:1", "ruff": ".14:-5 .3:-4 .43:4 .54:0"})
    # Balza: torna indietro posandosi come una veste: le code toccano per prime, le ali scendono dopo.
    do("balza", x="0:34 .2:18 .42:-5 .54:3 .68:0", y="0:30 .16:40 .32:24 .42:-6 .54:4 .68:0", roll="0:10 .2:-10 .36:-14 .46:5 .58:0", n1="0:-10 .2:8 .4:12 .52:-5 .66:0", n2="0:-8 .2:8 .4:14 .52:-5 .66:0", head="0:-8 .2:4 .42:14 .54:-6 .67:0", **wings("0:-30 .14:40 .3:58 .42:30 .52:-12 .62:4 .7:0", "0:-8 .16:14 .4:20 .54:0"), **tails("0:24 .2:-26 .36:-20 .46:20 .58:-6 .7:0", 0.03, curl=".3:0 .44:-24 .58:0"), **crest("0:-10 .3:10 .44:22 .6:0"), lid="0:.3 .3:.4 .42:.9 .52:.2 .64:0", cl1="0:20 .3:-20 .46:0", cl2="0:20 .3:-20 .46:0", extra={"air": "0:1.06 .36:1.12 .54:1", "tall": ".36:1 .43:.92 .52:1.04 .62:1", "ruff": "0:0 .34:4 .44:7 .62:0"})
    # Cade: il fuoco si spegne dall'alto in basso; le ali si chiudono, scende su un fianco e si corica, il collo e le code stesi.
    do("cade", tumble=1.0, x=".1:-8 .3:2 .5:16 .7:28 1.0:28", y=".1:10 .24:4 .42:-20 .6:-60 1.0:-60", roll=".1:-14 .24:4 .4:30 .54:70 .62:88 .7:82 .8:85 1.0:85", n1=".1:-14 .26:14 .42:18 .58:4 .7:14 1.0:12", n2=".1:-18 .26:20 .42:22 .58:-4 .7:10 1.0:9", head=".1:-24 .26:26 .42:18 .56:-56 .68:-100 .78:-90 1.0:-93", jaw=".08:24 .24:8 .5:4 .62:12 .72:7 1.0:7", **{"wl1": ".1:-24 .3:22 .46:20 .6:-10 .72:-19 1.0:-18", "wl2": ".1:-20 .3:16 .46:40 .62:68 .74:60 1.0:61", "wla": ".5:6 .7:8 1.0:8", "wlc": ".5:-4 .7:-6 1.0:-6", "wr1": ".1:24 .3:-14 .46:-20 .6:26 .74:12 .84:17 1.0:16", "wr2": ".1:20 .3:-10 .46:-6 .6:10 .74:-66 .86:-56 1.0:-58", "wra": ".5:-6 .74:-8 1.0:-8", "wrd": ".5:4 .74:6 1.0:6"},
       **{"ta1": ".1:-10 .3:10 .5:-14 .62:-16 .74:-6 1.0:-7", "ta2": ".12:-12 .32:14 .52:8 .64:34 .76:36 1.0:36", "ta3": ".14:-12 .34:12 .54:16 .66:26 .78:22 1.0:23", "ta4": ".16:-14 .36:14 .56:-10 .68:-28 .8:-36 1.0:-35", "tb1": ".1:-10 .3:10 .5:-12 .62:-12 .74:-12 1.0:-12", "tb2": ".12:-12 .32:12 .52:-6 .64:-2 .76:2 1.0:1", "tb3": ".14:-12 .34:12 .54:10 .66:22 .78:26 1.0:25", "tb4": ".16:-14 .36:14 .56:14 .68:34 .8:28 1.0:29"}, c1=".1:20 .4:-10 .6:6 1.0:6", c2=".1:14 .4:-8 .6:8 1.0:6", c3=".1:4 .5:2 1.0:2", c4=".1:-10 .4:6 1.0:4", c5=".1:-20 .4:10 1.0:8", lid=".05:1 .14:1 .24:.4 .4:.6 .52:1 1.0:1", cl1=".5:10 .7:26 1.0:24", cl2=".5:10 .7:20 1.0:18",
       extra={"air": ".1:1.05 .26:.94 .5:.82 .64:.7 1.0:.68", "tall": ".56:1 .64:1.06 .72:.98 1.0:1", "wide": ".56:1 .64:.9 .72:.96 1.0:.95", "high": ".06:1 .2:.02 1.0:.02", "low": ".16:1 .34:.02 1.0:.02", "glow": ".26:.9 .5:.55 .66:.3 .8:.2 1.0:.2", "ruff": ".1:4 .3:-3 .6:-3 1.0:-3", "lying": ".5:0 .6:.8 .68:1 1.0:1"})
    # Si rialza: il fuoco si riaccende dal fondo della sacca, risale il collo, e la tira su; per ultime si riaprono le ali.
    clip = rise(r, made["cade"], 1.4, (0.36, 0.78), y=".4:0 .6:24 .8:18 1.0:-6 1.16:3 1.3:0", n1=".3:0 .5:-10 .74:8 .96:-6 1.2:0", n2=".3:0 .5:-10 .74:10 .96:-8 1.2:0", head=".24:0 .36:8 .5:-10 .74:12 .96:-14 1.2:0", **wings(".36:0 .56:-20 .74:-10 .92:52 1.08:20 1.2:-5 1.32:0", ".5:-6 .92:22 1.1:6 1.3:0"), **tails(".4:0 .6:-20 .8:18 1.0:-12 1.2:0", 0.04), **crest(".5:-10 .92:36 1.1:14 1.3:0"), lid=".3:0 .4:-.5 .5:-.2 .66:-.5 .9:.3 1.1:0")
    for name in list(clip["tracks"]):
        if name.split(".")[0] in ("sac", "fire", "core", "tf1", "tf2", "g1", "g2", "g3", "arc", "burst", "fan", "blow", "blow2") and name.endswith((".lungo", ".largo")) or name.startswith("sp"):
            clip["tracks"].pop(name)
    finish("si_rialza", clip, {"air": "0:.68 .3:.68 .5:.9 .74:1.1 .92:1.24 1.1:1.04 1.4:1", "wide": "0:.95 .3:.95 .5:1 1.4:1", "glow": "0:.2 .12:.2 .3:.6 .5:1 .92:1.2 1.4:1", "low": "0:.02 .34:.02 .5:1 1.4:1", "high": "0:.02 .46:.02 .62:1 1.4:1", "ruff": "0:-3 .6:-3 .92:12 1.14:3 1.3:0 1.4:0"})
    made["si_rialza"] = clip
    # Stanca: ali e testa giu', la fiamma bassa. Impaurita: chiusa in se', il collo ritratto. Pronta: collo basso, code alzate dietro come due fruste.
    do("stanco", 3.0, loop=True, y="0:-5 .7:-9 1.75:-16 1.95:-3 2.4:-7 3.0:-5", roll="0:8 1.7:14 1.95:5 2.4:9 3.0:8", n1=wave(3.0, 0.2, 1, 24.0), n2=wave(3.0, 0.25, 1, 28.0), head="0:0 .8:4 1.75:14 1.92:-12 2.3:4 3.0:0", jaw=lambda p: 7.0 + 7.0 * np.sin(TAU * (3 * p + 0.1)), **wings(wave(6.0, 0.15, 1, -40.0), -5.0), **tails(wave(5.0, 0.2, 1, -8.0), 0.07), **crest(-22.0), lid="0:.6 .7:.7 1.1:1 1.8:1 1.9:.2 2.3:.5 3.0:.6", extra={"air": wave(0.05, 0.1, 3, 0.74), "tall": 1.08, "glow": wave(0.06, 0.1, 3, 0.55), "low": wave(0.06, 0.2, 3, 0.5), "high": 0.12, "ruff": -3.0})
    shake = lambda much, base=0.0, late=0.0: (lambda p: base + much * np.sin(TAU * (13 * p - late)))
    do("teme", 1.0, loop=True, x=shake(1.0, -14.0), y=shake(0.8, 2.0, 0.2), roll=shake(0.8, -8.0, 0.1), n1=shake(1.0, -30.0), n2=shake(1.0, 40.0, 0.2), head="0:4 .34:4 .4:-9 .7:-9 .76:4 1.0:4", jaw=shake(4.0, 6.0), wl1=shake(1.6, 34.0), wl2=shake(2.0, 34.0, 0.2), wla=5.0, wlc=-4.0, wr1=shake(1.6, -34.0, 0.3), wr2=shake(2.0, -34.0, 0.1), wra=-5.0, wrd=4.0, **tails(shake(1.6, 26.0), 0.0, curl=24.0), **crest(shake(1.5, -26.0), 0.0), lid="0:0 .36:0 .4:.8 .46:0 .7:0 .75:.7 .81:0 1.0:0", extra={"air": lambda p: 0.68 + 0.01 * np.sin(TAU * 13 * p), "glow": 0.5, "low": 0.45, "high": 0.2, "ruff": -3.0})
    do("pronto", 1.6, loop=True, x=wave(6.0, 0.0, 1, 4.0), y=wave(4.0, 0.1, 2), roll=wave(3.0, 0.2, 1, 14.0), n1=wave(4.0, 0.3, 1, 14.0), n2=wave(4.0, 0.4, 1, 8.0), head="0:-28 .44:-30 .56:-14 .68:-38 .84:-26 1.6:-28", **wings(wave(8.0, 0.1, 2, 34.0), wave(5.0, 0.3, 2, 12.0)), **tails(wave(12.0, 0.2, 1, 96.0), 0.07, (0.34, 0.30, 0.24, 0.12)), **crest(wave(5.0, 0.0, 2, 16.0)), lid=0.42, cl1=wave(6.0, 0.0, 2, -8.0), cl2=wave(6.0, 0.5, 2, -8.0), extra={"air": wave(0.03, 0.1, 2, 1.14), "glow": wave(0.08, 0.1, 2, 1.14), "ruff": wave(2.0, 0.1, 2, 6.0), "g1": wave(0.12, 0.2, 2, 0.5)})
    # Contenta: un passo di danza, di qua e di la'. Vinto: si apre come un pavone, e dietro le divampa la corona. Sussulta: si gonfia tutta di spine.
    do("esulta", x=".1:-10 .22:-16 .4:16 .52:10 .66:0", y=".08:-6 .2:18 .3:2 .42:22 .54:0 .66:0", roll=".08:6 .2:-20 .3:0 .42:20 .54:4 .66:0", n1=".2:14 .42:-14 .6:0", n2=".2:14 .42:-14 .6:0", head=".08:6 .2:10 .42:-20 .58:0", **wings(".08:-14 .2:58 .3:20 .42:-10 .56:0 .66:0", ".2:16 .42:6 .6:0", right=".08:-14 .2:-10 .3:20 .42:60 .56:6 .66:0", lag=0.02), **tails(".1:-10 .22:44 .42:-46 .56:-8 .66:0", 0.03, curl=".2:16 .42:-20 .6:0"), **crest(".1:-10 .2:24 .42:27 .6:0"), lid=".1:.6 .2:.9 .45:.9 .58:0", extra={"air": ".1:.96 .2:1.2 .3:1.06 .42:1.24 .6:1", "glow": ".2:1.2 .42:1.22 .62:1", "ruff": ".2:7 .3:3 .42:9 .6:0"})
    do("trionfa", y=".16:-12 .36:-18 .8:-15 1.0:0", x=".36:-2 .8:-2 1.0:0", roll=".16:8 .36:-6 .8:-6 1.0:0", n1=".16:14 .36:-6 .8:-6 1.0:0", n2=".16:18 .36:-6 .8:-4 1.0:0", head=".16:18 .36:-14 .55:-18 .8:-14 1.0:0", jaw=".34:0 .42:20 .74:16 .84:0", **wings(".16:-48 .3:-40 .4:16 .56:8 .8:12 1.0:0", ".16:-8 .4:26 .8:22 1.0:0", lag=0.02), **tails(".16:12 .38:-14 .58:10 .78:-10 1.02:0", 0.04, curl=".2:10 .42:-24 .8:-20 1.0:0"), **crest(".16:-24 .4:30 .8:28 1.02:0"), lid=".14:.8 .32:.9 .4:.15 .6:.5 .8:.5 1.0:0", cl1=".4:-14 .8:-12 1.0:0", cl2=".4:-14 .8:-12 1.0:0", extra={"air": ".16:.88 .32:1.2 .42:1.46 .8:1.4 1.0:1", "glow": ".16:.9 .42:1.22 .8:1.22 1.0:1", "ruff": ".16:-3 .32:-3 .42:18 .8:16 1.0:0", "g1": ".32:0 .4:.9 .76:.8 .86:0", "g2": ".35:0 .43:.9 .76:.8 .86:0", "g3": ".38:0 .46:.9 .74:.8 .84:0"})
    do("sussulta", x="^.06:-8 .2:-5 .42:0", y="^.06:14 .18:4 .3:-3 .46:0", roll="^.06:-10 .18:-4 .32:2 .46:0", n1="^.06:-14 .18:8 .32:0", n2="^.06:-12 .18:10 .34:0", head="^.06:-14 .18:8 .34:-3 .48:0", **wings("^.06:46 .17:14 .3:-6 .46:0", "^.06:24 .2:4 .36:0", lag=0.015), **tails("^.06:-24 .18:18 .32:-4 .48:0", 0.025, curl="^.08:-20 .24:0"), **crest("^.05:32 .18:18 .34:4 .5:0"), lid=".02:0 .1:.7 .18:0", cl1="^.06:-20 .2:6 .34:0", cl2="^.06:-24 .2:6 .34:0", extra={"air": "^.06:1.2 .16:.94 .28:1.03 .42:1", "glow": "^.06:1.22 .2:.85 .42:1", "ruff": "^.05:16 .18:8 .34:0"})

    afloat(made, HOVER, lost=0.5, found=(0.3, 0.6))
    for title, clip in made.items():
        on_floor(clip, bones, POINTS, 251.0, lying=rows[title].get("lying"))
    # L'arco: gira con le code attorno al corpo, si allarga e si assottiglia.
    clip = made["morde"]
    n = count(clip)
    x, y = Place(clip["tracks"], bones, n).point("body", (130, 162))
    scale(clip, "arc", line(clip, ".39:0 .43:.72 .5:1.02 .58:1.08 .66:1.09 .73:0"), line(clip, ".39:0 .43:.72 .5:1.02 .58:1.08 .66:1.09 .73:0"))
    carry(clip, bones, "arc", (x, y), line(clip, "0:276 .39:276 .46:166 .55:138 .7:122 1.15:122"))
    # Le vampate: una forma sola, che si allarga e basta.
    def flare(title, at, size, turn=0.0, wide=None, bone="burst"):
        clip = made[title]
        up, fat, lean = flicker(clip, bone, 5.0, 0.0, 0.05, 1.5)
        much = line(clip, size)
        scale(clip, bone, much * up, (much if wide is None else line(clip, wide)) * fat)
        carry(clip, bones, bone, at(Place(clip["tracks"], bones, count(clip))), turn + lean)
    flare("piomba", lambda p: (p.point("body", (124, 168))[0], np.full(p.n, 242.0)), ".67:0 .72:.9 .8:1.2 .88:1.16 .98:0", wide=".67:0 .72:1.1 .8:1.36 .88:1.4 .98:0")
    flare("posa", lambda p: (np.full(p.n, 40.0), np.full(p.n, 246.0)), ".37:0 .46:.4 .56:.5 .9:.46 1.04:0", wide=".37:0 .46:.36 .56:.44 .9:.42 1.04:0")
    # Il rogo sta a terra dietro la coda e sale oltre le ali e la cresta.
    flare("trionfa", lambda p: (p.point("body", (124, 150))[0], np.full(p.n, 250.0)), ".34:0 .4:.55 .48:.98 .56:.94 .66:1.0 .76:.92 .84:.5 .92:0", wide=".34:0 .4:.7 .48:.92 .56:1.0 .66:.96 .76:1.0 .84:.7 .92:0", bone="fan")
    stream(made["soffia"], bones, ("blow", "blow2"), "head", MOUTH, ".36:0 .4:.52 .46:.84 .56:.88 .78:.9 .86:.74 .93:0", ".36:0 .4:.4 .46:.86 .58:1.04 .78:1.08 .86:.6 .93:0", "0:4 .5:6 .84:2 1.15:2")
    grown(made, bones, (118, 125), small)
    return made
