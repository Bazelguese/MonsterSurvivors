"""I cimeli della famiglia Squadra: Fischietto d'osso, Sedia vuota, Campanella."""
import numpy as np

from model_core import hexes, noise, rot, smooth
from relic_core import *


# --- Campanella ------------------------------------------------------------------------------
BELL_TURN = rot(z=-13, x=6)
CHIP = 3               # lo spicchio dell'orlo dove manca un pezzo
BELL_SIDES = 14


def bell(m):
    def broken(p, c):
        # Un morso nell'orlo, largo tre spicchi, e il metallo un po' ammaccato.
        p = np.array(p, float)
        low = smooth(-.16, -.31, p[1])
        off = min(abs(c - CHIP), BELL_SIDES - abs(c - CHIP))
        p[1] += low * {0: .115, 1: .065}.get(off, 0)
        p[[0, 2]] *= 1 - .045 * noise(np.array([p * 5 + 3]), 5)[0] - low * {0: .10, 1: .03}.get(off, 0)
        return p
    t = lambda rows: tilt(rows, BELL_TURN)
    outer = lathe([(.300, .0), (.300, .075), (.275, .150), (.215, .195), (.09, .215), (-.05, .238), (-.15, .275), (-.235, .335), (-.285, .385), (-.315, .388)], BELL_SIDES, broken)
    inner = lathe([(-.315, .388), (-.318, .340), (-.20, .270), (-.02, .205), (.17, .165), (.23, .0)], BELL_SIDES, broken)
    m.sheet("outer", t(outer), ONE, True, paint="bell")
    # Il dentro guarda in dentro: il verso lo decide la ricetta.
    m.sheet("inner", t(inner), ONE, True, paint="hollow", settled=True, density=.7)
    a = np.radians(np.linspace(-20, 200, 8))
    m.sheet("loop", t(pipe(np.stack([.088 * np.cos(a), .335 + .088 * np.sin(a), 0 * a], 1), .029, 5)), ONE, True, paint="loop")
    # Il batacchio pende dritto: la campana è storta, lui no.
    top = BELL_TURN @ np.array([0, .20, 0])
    end = np.array([top[0] * .5 - .015, -.400, .03])
    m.sheet("rod", pipe([top, top * .4 + end * .6, end], .018, 4), ONE, True, paint="iron")
    m.sheet("clapper", lathe([(.075, 0), (.055, .055), (0, .078), (-.052, .058), (-.082, 0)], 7) + end, ONE, True, paint="clapper")
    # Una striscia di cuoio annodata all'anello, strappata in fondo.
    a = np.radians(np.arange(0, 361, 60))
    knot = np.array([-.072, .388, 0])
    m.sheet("knot", t(pipe(knot + np.stack([.044 * np.cos(a), .030 * np.cos(a), .048 * np.sin(a)], 1), .019, 4)), ONE, True, paint="strap")
    for way, wide in (([(-.105, .385, .010), (-.175, .335, .050), (-.225, .205, .080), (-.262, .065, .085), (-.325, -.030, .120)], (.026, .034, .036, .034, .010)),
                      ([(-.100, .370, -.020), (-.170, .320, -.060), (-.215, .235, -.085)], (.022, .028, .012))):
        way = t(way)
        wide = np.array(wide)[:, None] * np.array([.45, .25, 1.0])
        strip = np.stack([way - wide, way + wide], 1)
        m.sheet("strap", strip, ONE, paint="strap")
        m.sheet("strap", strip - (.004, 0, .004), ONE, flip=True, paint="strap")


def rusted(t, out, q, seed):
    """Il verde del bronzo: cola in giù dai rilievi e resta negli angoli, a chiazze sfumate."""
    streak = noise(np.stack([q[:, 0] * 15, q[:, 1] * 2.6, q[:, 2] * 15], 1), seed)
    grain = noise(q * 38, seed + 1)
    under = np.maximum(smooth(.05, .145, q[:, 1]) * (q[:, 1] < .150), smooth(-.23, -.120, q[:, 1]) * (q[:, 1] < -.118))
    where = streak * .72 + grain * .30 + under * .26 + (1 - t["dark"]) * .30
    # Il bordo delle chiazze si dirada a puntini, come il fango del cappotto.
    k = where > .70 + .16 * noise(t["p"] * 60, seed + 2)
    return np.where(k[:, None], shade(t, GREEN_RUST, .06 + t["lit"] * .62 + (streak - .5) * .7), out)


def paint_bell(t):
    q = own(t, BELL_TURN)
    y, a = q[:, 1], np.arctan2(q[:, 0], q[:, 2])
    v = .06 + t["lit"] * .74 + (noise(t["p"] * 19, 301) - .5) * .42 - wear(t) * .20
    out = shade(t, BRONZE, v)
    out = rusted(t, out, q, 303)
    # Due filetti in rilievo, e fra loro gli anelli intrecciati del legame, uno dopo l'altro.
    for at in (.165, -.105):
        out = line(BRONZE[0], out, np.abs(y - at + .014) < .008, .8)
        out = np.where((np.abs(y - at) < .009)[:, None], shade(t, GOLD, .10 + t["lit"] * .62 - wear(t) * .7), out)
    around = np.mod(a / (2 * np.pi) * 7, 1) - .5
    x = around * 2 * np.pi * .225 / 7
    for cx in (-.034, .034):
        on = np.abs(np.hypot(x - cx, y - .030) - .052) < .011
        out = np.where(on[:, None], shade(t, GOLD, .04 + t["lit"] * .58 - wear(t) * .70), out)
    # L'orlo consumato dalle mani: lì è ancora oro. E dove manca il pezzo il metallo è vivo.
    lip = (y < -.262 + .022 * noise(t["p"] * 30, 305)) | ((t["v"] > .955))
    worn = noise(t["p"] * 9, 309)
    out = np.where((lip & (worn > .30))[:, None], shade(t, GOLD, .02 + t["lit"] * .72 + (worn - .5) * .9 - wear(t) * .35), out)
    # La crepa che sale dal morso.
    chip = 2 * np.pi * CHIP / BELL_SIDES
    way = chip + (noise(np.stack([y * 16, y * 0, y * 0], 1), 307) - .5) * .42
    crack = (np.abs(np.angle(np.exp(1j * (a - way)))) < .035 + .05 * smooth(.0, -.22, y)) & (y < .09)
    return line((6, 5, 4), out, crack, .95)


def paint_hollow(t):
    q = own(t, BELL_TURN)
    out = shade(t, BRONZE, .05 + t["lit"] * .30 + noise(t["p"] * 15, 311) * .18)
    return np.where((q[:, 1] < -.292)[:, None], shade(t, GOLD, .20 + t["lit"] * .55), out)


def paint_loop(t):
    return shade(t, BRONZE, .22 + t["lit"] * .80 - wear(t) * .3)


def paint_iron(t):
    return shade(t, IRON, .14 + t["lit"] * .70 + (noise(t["p"] * 30, 321) - .5) * .4)


def paint_clapper(t):
    return shade(t, GOLD, .20 + t["lit"] * .85 - wear(t) * .4)


def paint_strap(t):
    return line(LEATHER[4], shade(t, LEATHER, leather(t, 331, .34)), (t["name"] == "strap") & (np.abs(t["u"] - .5) > .40), .45)


# --- Fischietto d'osso -----------------------------------------------------------------------
WHISTLE_WAY = curve([(-.345, .215, .0), (-.130, .110, .030), (.110, -.045, .030), (.330, -.225, .0)], 8)
HOLES = (.36, .50, .64)


def whistle(m):
    size = [.070, .068, .070, .072, .075, .080, .088, .078]
    m.sheet("tube", capped(pipe(WHISTLE_WAY, size, 8)), ONE, True, paint="tube")
    # In fondo l'osso si allarga, segato: dentro è vuoto.
    end, d = WHISTLE_WAY[-1], (WHISTLE_WAY[-1] - WHISTLE_WAY[-2]) / np.linalg.norm(WHISTLE_WAY[-1] - WHISTLE_WAY[-2])
    m.sheet("flare", pipe([end - d * .035, end + d * .025, end + d * .070, end + d * .085], [.078, .094, .112, .100], 8), ONE, True, paint="bone")
    hollow = pipe([end + d * .085, end + d * .078, end + d * .010], [.100, .066, .050], 8)
    m.sheet("hollow", np.concatenate([hollow, np.repeat(hollow[-1:].mean(axis=1, keepdims=True), 8, 1)]), ONE, True, paint="marrow", settled=True)
    # Il becco: tagliato di sbieco, col fischio aperto sopra.
    a, along = WHISTLE_WAY[0], (WHISTLE_WAY[1] - WHISTLE_WAY[0]) / np.linalg.norm(WHISTLE_WAY[1] - WHISTLE_WAY[0])
    m.sheet("beak", capped(pipe([a + along * .02, a - along * .055, a - along * .100], [.064, .050, .034], 6)), ONE, True, paint="bone")
    # Il cordino passa attorno all'osso e pende in un cappio annodato.
    grip = WHISTLE_WAY[5]
    ringed = [grip + rot(z=-34) @ np.array([0, .092 * np.cos(b), .092 * np.sin(b)]) for b in np.radians(np.arange(0, 361, 45))]
    m.sheet("cord", pipe(ringed, .017, 4), ONE, True, paint="leather")
    low = grip + (-.045, -.085, .035)
    m.sheet("cord", pipe(curve([low, low + (-.150, -.070, .03), low + (-.265, -.200, .0), low + (-.190, -.330, -.03), low + (-.060, -.280, -.02), low + (-.020, -.130, .0), low], 13), .015, 4), ONE, True, paint="leather")
    m.sheet("knot", rounded(low, .036), ONE, True, paint="leather", hard=True)
    for k, x in enumerate((.035, .070)):
        m.sheet("cord", pipe([low, low + (x, -.075, .02), low + (x + .010, -.160 - .05 * k, .01)], [.015, .014, .008], 4), ONE, True, paint="leather")


def rounded(middle, r, n=6):
    return lathe([(r, 0), (r * .6, r * .82), (-r * .45, r * .9), (-r, 0)], n) + np.asarray(middle, float)


def paint_tube(t):
    out = bone(t, .20, 625)
    v = (t["v"] * t["h"] - .070) / (t["h"] - .148)
    a = np.angle(np.exp(1j * 2 * np.pi * (t["u"] - UP)))
    # Incisioni riempite di nero: anelli, denti, e i due anelli del legame vicino al nodo.
    for at in (.225, .255, .735, .765, .925):
        out = line(BONE[0], out, np.abs(v - at) < .0075, .9)
    zig = np.abs(np.mod(t["u"] * 10, 1) - .5) * 2
    out = line(BONE[0], out, np.abs(v - .845 - (zig - .5) * .055) < .011, .9)
    # I fori, e la bocca del fischio.
    for at in HOLES:
        r = np.hypot((v - at) * .84, a * .072)
        out = line(BONE[1], out, r < .034, .8)
        out = line(BONE[0], out, r < .025)
    mouth = (np.abs(v - .115) < .042) & (np.abs(a) < .62)
    out = line(BONE[4], out, (np.abs(v - .165) < .010) & (np.abs(a) < .70), .8)
    return line(BONE[0], out, mouth)


def paint_marrow(t):
    far = t["v"] * t["h"]
    return np.where((far < .034)[:, None], bone(t, .26, 627), shade(t, BONE, .02 + t["lit"] * .12))


UP = .62       # la parte del tubo dove stanno i fori


# --- Sedia vuota -----------------------------------------------------------------------------
BLANKET = hexes("1e0d06 54260f 95491d d07a3a eda669")
CHAIR_TURN = rot(z=-5)


def chair(m):
    s = lambda *p: CHAIR_TURN @ (np.array(p, float) - (0, .03, 0))
    b = lambda a, c, w, d, **k: beam(m, s(*a), s(*c), w, d, "wood", **k)
    # Schienale: due montanti che piegano indietro, due traverse (una spaccata).
    for x in (-.215, .215):
        b((x, -.44, -.17), (x * 1.04, .47 - .05 * (x > 0), -.255), .026, .024, steps=4, lean=.022, seed=int(9 + x * 10))
    b((-.225, .400, -.248), (.225, .385, -.246), .038, .013)
    b((-.225, .170, -.225), (-.035, .185, -.222), .034, .012)
    b((.225, .160, -.225), (.090, .105, -.205), .032, .012)
    # Davanti: una gamba buona e una spezzata.
    b((-.215, -.44, .205), (-.205, .0, .195), .026, .024, steps=3, lean=.02, seed=3)
    b((.212, -.255, .205), (.205, .0, .195), .026, .024)
    stone(m, splinter(np.array([.018, .060, .016]), 53, 7), "wood", lambda p: p + s(.216, -.285, .203))
    # Il telaio, le traverse basse e il sedile sfondato.
    for a, c in (((-.225, -.020, .200), (.225, -.020, .200)), ((-.215, -.020, -.205), (.215, -.020, -.205)), ((-.215, -.020, .20), (-.215, -.020, -.205)), ((.215, -.020, .20), (.215, -.020, -.205)),
                 ((-.215, -.270, .20), (-.215, -.255, -.185)), ((-.205, -.300, -.185), (.205, -.290, -.185))):
        b(a, c, .020, .018)
    b((-.165, .008, .225), (-.170, .008, -.215), .052, .011)
    b((.168, .008, .225), (.165, .008, -.215), .050, .011)
    b((-.055, .008, -.215), (-.050, .004, -.040), .050, .010)
    b((-.058, .006, .222), (-.030, -.085, .070), .048, .010)
    b((.057, .008, .222), (.052, .004, .100), .048, .010)
    b((.057, .006, -.215), (.040, -.110, -.055), .046, .010)
    # La coperta, piegata sulla traversa alta: chi si sedeva qui non è tornato.
    profile = [(.085, -.196), (.200, -.192), (.330, -.196), (.430, -.212), (.462, -.248), (.430, -.286), (.320, -.300), (.215, -.302), (.215, -.318), (.330, -.318), (.445, -.302), (.488, -.250), (.448, -.192), (.335, -.172), (.200, -.166), (.085, -.172)]
    rows = []
    for k, x in enumerate(np.linspace(-.165, .150, 6)):
        wave = .010 * np.sin(k * 2.1)
        rows.append([s(x + .012 * np.sin(y * 9), y - (.030 * (k % 2) + .012 * k) * (y < .12) - .006 * k, z + wave * (y < .40)) for y, z in profile])
    m.sheet("blanket", capped(np.array(rows)), ONE, True, paint="blanket")


def paint_blanket(t):
    q = own(t, CHAIR_TURN)
    x, y = q[:, 0], q[:, 1]
    weave = noise(q * (60, 14, 14), 691) * .5 + noise(q * (14, 60, 14), 692) * .5
    v = .20 + t["lit"] * .66 + (weave - .5) * .62 - wear(t) * .35
    out = shade(t, BLANKET, v)
    # Righe tessute, scolorite.
    for at, wide in ((-.105, .014), (-.075, .006), (.075, .006), (.105, .014)):
        out = np.where((np.abs(x - at) < wide)[:, None], shade(t, BLANKET, v - .34), out)
    return line(BLANKET[4], out, (np.abs(x) < .010) & (noise(q * 30, 693) > .3), .7)


PAINTERS = {"bell": paint_bell, "hollow": paint_hollow, "loop": paint_loop, "iron": paint_iron, "clapper": paint_clapper, "strap": paint_strap,
            "tube": paint_tube, "marrow": paint_marrow, "blanket": paint_blanket}

# Nome del file: ricetta, da che parte si fotografa (giro, inclinazione), colori che brillano.
RELICS = {"whistle": (whistle, 0, 8, []), "chair": (chair, 26, 12, []), "bell": (bell, 22, 6, [])}
