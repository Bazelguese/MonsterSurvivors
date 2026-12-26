"""I cimeli della famiglia Domatore: Sella di nuvola, Bastone del pastore, Stivali del viandante."""
import numpy as np

from model_core import hexes, noise, rot, smooth
from relic_core import *

# --- Sella di nuvola -------------------------------------------------------------------------
HIDE = hexes("0b0705 21140b 40281a 68452d 94704c")
MIST = [(92, 122, 156), (138, 170, 204), (192, 218, 242)]
SADDLE_TURN = rot(x=8)


def saddle(m):
    """Lungo x: a sinistra il pomo, a destra la paletta. Di traverso scende sui fianchi."""
    along = np.array([-1, -.76, -.54, -.38, -.04, .30, .46, .72, 1])
    across = np.radians(np.linspace(-124, 124, 11))

    def skin(grow):
        rows = []
        for x in along:
            lift = .150 * smooth(-.45, -1, x) + .175 * smooth(.35, 1, x)
            wide = .150 - .045 * smooth(-.2, -1, x) + .020 * smooth(.2, 1, x)
            flap = .055 + .245 * max(1 - (abs(x + .04) / .52) ** 3, 0) ** .5      # i fianchi, lunghi e tondi in mezzo
            row = []
            for a in across:
                side, top = np.sin(a), np.cos(a)
                over = max(abs(a) - np.pi / 2, 0) / (np.radians(124) - np.pi / 2)
                y = .115 + (wide + grow) * max(top, 0) + lift * max(top, 0) ** .7 - over * flap
                z = np.sign(side) * ((wide + grow) * min(abs(side) if abs(a) < np.pi / 2 else 1, 1) + over * .055)
                row.append((x * .335 + .030 * lift * np.sign(x) * 4 * max(top, 0), y, z))
            rows.append(row)
        return tilt(np.array(rows), SADDLE_TURN)
    m.sheet("hide", skin(.016), ONE, flip=True, paint="hide")
    m.sheet("under", skin(.0), ONE, paint="under", density=.6)
    # Il pomo di ferro, e il bordo arrotolato della paletta.
    t = lambda p: tilt(p, SADDLE_TURN)
    m.sheet("neck", t(pipe([(-.325, .345, 0), (-.358, .415, 0), (-.392, .465, 0)], [.050, .034, .030], 6)), ONE, True, paint="leather")
    m.sheet("pommel", t(tilt(lathe([(.034, 0), (.026, .046), (.0, .060), (-.024, .040), (-.030, 0)], 7), rot(z=24)) + (-.402, .482, 0)), ONE, True, paint="rusty")
    back = skin(.020)[-1][2:9]
    m.sheet("roll", capped(pipe(back, [.014, .024, .028, .030, .028, .024, .014], 5)), ONE, True, paint="leather")
    # Le staffe: una cinghia per lato, un ferro solo (l'altro si è perso).
    for z, long in ((1, .300), (-1, .150)):
        strip = np.array([[(-.050 + w, .060 - long * k, z * (.215 + .012 * np.sin(k * 5))) for w in (-.022, .022)] for k in (0, .33, .66, 1)])
        for flip, push in ((z < 0, .006), (z > 0, -.002)):
            m.sheet("belt", t(strip + (0, 0, z * push)), ONE, flip=flip, paint="leather")
    foot = np.array([(-.050, -.225, .215), (-.115, -.300, .215), (-.122, -.352, .215), (.022, -.352, .215), (.015, -.300, .215), (-.050, -.225, .215)])
    m.sheet("stirrup", t(pipe(foot, .015, 4)), ONE, True, paint="rusty")
    # Il filo di nebbia che la tiene su.
    for way, size in (([(-.420, -.105, .10), (-.230, -.190, .17), (.040, -.165, .05), (.230, -.215, -.09), (.420, -.130, -.05), (.455, -.035, .02), (.385, .015, .05)], .034),
                      ([(.360, -.260, .08), (.180, -.330, .13), (-.080, -.290, .02), (-.270, -.335, -.08), (-.400, -.265, -.04)], .026),
                      ([(-.180, -.420, .05), (.010, -.455, .02), (.190, -.410, -.03)], .017)):
        way = curve(way, 9)
        taper = np.sin(np.linspace(.06, np.pi - .06, 9)) ** .6
        m.sheet("mist", capped(pipe(way, size * taper, 5)), ONE, True, paint="mist")


def paint_hide(t):
    p = own(t, SADDLE_TURN)
    out = shade(t, HIDE, leather(t, 701, .20))
    # Il sedile lucido dall'uso, le cuciture, e la pelle screpolata.
    seat = np.exp(-(p[:, 0] / .19) ** 2) * smooth(.20, .27, p[:, 1])
    out = np.where((seat > .45 + .25 * noise(p * 20, 702))[:, None], shade(t, HIDE, .34 + t["lit"] * .66), out)
    edge = np.minimum(t["u"], 1 - t["u"]) * t["w"]
    stitch = (np.abs(edge - .030) < .006) & (np.mod(p[:, 0], .034) < .020)
    out = line(HIDE[0], out, np.abs(edge - .030) < .010, .5)
    out = line((198, 178, 140), out, stitch, .8)
    crack = (np.abs(noise(p * 15, 703) - .5) < .012) & (noise(p * 7, 704) > .55)
    out = line(HIDE[0], out, crack, .8)
    # Due anelli intrecciati impressi sul fianco.
    for cx in (-.105, -.055):
        r = np.hypot(p[:, 0] - cx, p[:, 1] - .005)
        out = line(HIDE[0], out, np.abs(r - .042) < .008, .75)
    return line(HIDE[4], out, edge < .012, .5)


def paint_under(t):
    return shade(t, hexes("0d0c0a 24201a 453e32"), .12 + t["lit"] * .5 + (noise(t["p"] * 34, 705) - .5) * .5)


def paint_mist(t):
    x = noise(t["p"] * (5, 17, 17), 707) + .16 * t["n"][:, 1]
    return np.array(MIST, float)[np.digitize(x, (.46, .74))]


# --- Bastone del pastore ---------------------------------------------------------------------
BARK = hexes("0b0806 1f160e 3b2b1c 5e4830 8a6f4d")
STRAW = hexes("46331a 8a6c39 c9a963 ecd59a")
STAFF_WAY = curve([(.030, -.560, .0), (-.022, -.390, .020), (.026, -.200, -.012), (-.020, .010, .018), (.016, .190, -.010), (-.040, .320, .0), (-.005, .470, .022), (.130, .560, .012), (.275, .490, -.015), (.300, .340, -.022), (.205, .245, -.010), (.120, .275, .0)], 26)


def staff(m):
    k = np.linspace(0, 1, 26)
    size = np.interp(k, (0, .1, .55, .8, 1), (.030, .040, .046, .045, .026)) * (1 + .16 * np.sin(k * 41))
    rows = pipe(STAFF_WAY, size, 6)
    m.sheet("branch", capped(rows), ONE, True, paint="bark")
    # Nodi e un rametto tagliato.
    for at, x, z, r in ((6, .030, .012, .030), (11, -.032, .010, .034), (17, -.030, -.012, .032)):
        m.sheet("burl", lathe([(r * 1.3, 0), (r * .6, r * .8), (-r * .5, r * .9), (-r * 1.3, 0)], 6) + STAFF_WAY[at] + (x, 0, z), ONE, True, paint="bark")
    p = STAFF_WAY[14]
    m.sheet("twig", capped(pipe([p, p + (-.075, .045, .02), p + (-.120, .105, .025)], [.022, .017, .014], 5)), ONE, True, paint="bark")
    # La fascia di cuoio dove si tiene, legata con la corda di paglia, coi capi che pendono.
    m.sheet("grip", pipe(STAFF_WAY[8:14], [.052, .058, .058, .059, .058, .052], 7), ONE, True, paint="grip")
    for at in (8, 13):
        way = STAFF_WAY[at] + (STAFF_WAY[at + 1] - STAFF_WAY[at - 1]) * np.array([[-.26], [-.13], [.13], [.26]])
        m.sheet("cord", pipe(way, [.052, .066, .066, .052], 7), ONE, True, paint="straw")
    knot = STAFF_WAY[13] + (.030, -.010, .052)
    for x, long in ((.050, .165), (.095, .115), (.020, .110)):
        m.sheet("cord", pipe([knot, knot + (x * .8, -long * .4, .022), knot + (x, -long, .010)], [.015, .013, .009], 4), ONE, True, paint="straw")
    # Un ciuffo di lana impigliato nel riccio.
    tip = STAFF_WAY[-1]
    for k, (x, y, z, r) in enumerate(((-.004, -.022, .0, .064), (.036, -.040, .018, .046), (-.036, -.046, -.010, .046), (.002, -.080, .006, .040))):
        m.sheet("wool", lathe([(r, 0), (r * .55, r * .85), (-r * .35, r * .95), (-r, 0)], 6) + tip + (x, y, z), ONE, True, paint="wool")


def paint_bark(t):
    p = t["p"]
    twist = noise(np.stack([np.sin(t["u"] * 2 * np.pi + t["v"] * t["h"] * 9) * 2.6, np.cos(t["u"] * 2 * np.pi + t["v"] * t["h"] * 9) * 2.6, t["v"] * t["h"] * 3], 1), 711)
    out = shade(t, BARK, .12 + t["lit"] * .70 + (twist - .5) * .85)
    return line(BARK[0], out, np.abs(twist - .42) < .025, .8)


def paint_grip(t):
    out = shade(t, LEATHER, leather(t, 715, .36))
    turns = np.mod(t["v"] * 5.0 + t["u"], 1)
    out = line(LEATHER[0], out, turns < .16, .85)
    return line(LEATHER[4], out, np.abs(turns - .24) < .06, .45)


def paint_straw(t):
    twist = np.mod(t["u"] * 3 + t["v"] * t["h"] * 26, 1)
    return shade(t, STRAW, .28 + t["lit"] * .70 - .42 * (twist < .26))


def paint_wool(t):
    return shade(t, STRAW, .50 + t["lit"] * .52 + (noise(t["p"] * 24, 717) - .5) * .40)


# --- Stivali del viandante -------------------------------------------------------------------
LINING = hexes("2c0f06 6e2a10 b8542a e68a58")
COPPER = hexes("4a1f0c a3522a ee9462")


def boots(m):
    one = lambda p: np.asarray(p, float) @ rot(y=-14).T + (.150, -.33, .085)
    two = lambda p: np.asarray(p, float) @ rot(y=20).T + (-.165, -.33, -.065)
    boot(m, one, [(.0, .135, -.055), (-.006, .270, -.050), (.004, .420, -.058), (-.004, .560, -.052), (.0, .665, -.060)], [.088, .082, .092, .104, .114])
    # L'altro si è piegato su sé stesso.
    boot(m, two, [(.0, .135, -.055), (-.004, .270, -.050), (-.018, .385, -.050), (-.085, .455, -.045), (-.185, .440, -.035)], [.088, .083, .086, .098, .110])


def boot(m, put, way, radii):
    shaft = pipe(way, radii, 8, 22.5)
    m.sheet("shaft", put(shaft), ONE, True, paint="shaft")
    # Il risvolto: il dentro si vede dall'alto, ed è l'unica cosa ancora viva.
    way = np.array(way, float)
    inside = pipe(way[::-1][:3], np.array(radii[::-1][:3]) * (1.0, .80, .60), 8, 22.5)
    inside = np.concatenate([inside, np.repeat(inside[-1:].mean(axis=1, keepdims=True), 8, 1)])
    m.sheet("lining", put(inside), ONE, True, paint="lining", settled=True)
    d = (way[-1] - way[-2]) / np.linalg.norm(way[-1] - way[-2])
    m.sheet("cuff", put(pipe([way[-1] - d * .075, way[-1] - d * .035, way[-1] + d * .006], np.array((.98, 1.09, 1.06)) * radii[-1], 8, 22.5)), ONE, True, paint="cuff")
    rows = []
    for z, wide, high in ((-.158, .058, .130), (-.110, .080, .205), (-.010, .080, .215), (.075, .084, .140), (.160, .086, .108), (.225, .064, .088), (.248, .030, .060)):
        rows.append([(wide * x, .030 + (high - .030) * y, z) for x, y in ((0, 1), (-.74, .84), (-1, .30), (-.92, 0), (.92, 0), (1, .30), (.74, .84))])
    m.sheet("foot", put(capped(np.array(rows))), ONE, True, paint="foot")
    sole = [[(wide * x, y, z) for x, y in ((-1, .034), (-1, .0), (1, .0), (1, .034))] for z, wide in ((-.166, .050), (-.110, .088), (-.040, .076), (.060, .090), (.165, .094), (.235, .070), (.262, .034))]
    m.sheet("sole", put(capped(np.array(sole))), ONE, True, paint="sole", hard=True)
    heel = [[(.078 * x * k, y, -.100 + .062 * z * k) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, k in ((.004, 1.0), (-.036, .94))]
    m.sheet("heel", put(capped(np.array(heel))), ONE, True, paint="sole", hard=True)


def paint_shaft(t):
    out = shade(t, LEATHER, leather(t, 721, .26) - .16 * (np.abs(noise(t["p"] * (4, 24, 4), 722) - .5) < .07))
    # Una toppa cucita e i lacci davanti.
    a = np.angle(np.exp(1j * 2 * np.pi * (t["u"] - .5)))
    d = t["v"] * t["h"]
    for at in np.arange(.06, .40, .062):
        out = line(COPPER[1], out, np.abs(d - at - .020 * np.abs(a) / .5) * (np.abs(a) < .55) + 9 * (np.abs(a) >= .55) < .008, .95)
    return out


def paint_lining(t):
    return shade(t, LINING, .60 + t["lit"] * .55 - t["v"] * .75 + (noise(t["p"] * 30, 725) - .5) * .4)


def paint_cuff(t):
    out = shade(t, LINING, .20 + t["lit"] * .80 + (noise(t["p"] * 26, 726) - .5) * .55)
    return line(LINING[0], out, np.abs(t["v"] - .30) < .05, .7)


def paint_foot(t):
    p = t["p"]
    out = shade(t, LEATHER, leather(t, 731, .24))
    toe = smooth(.70, .82, t["v"])
    return np.where((toe > .5 + .4 * (noise(p * 26, 732) - .5))[:, None], shade(t, LEATHER, leather(t, 733, .42)), out)


def paint_sole(t):
    out = shade(t, WOOD, .06 + t["lit"] * .55 + (noise(t["p"] * 30, 735) - .5) * .4)
    # I chiodi di rame della risuolatura, in fila sul fianco.
    row = np.abs(np.mod(t["v"] * t["h"] / .046, 1) - .5)
    side = (np.abs(t["n"][:, 1]) < .5) & (np.abs(t["p"][:, 1] + .33 - .017) < .009)
    return out if t["name"] == "heel" else line(COPPER[2], out, side & (row < .20), .95)


PAINTERS = {"hide": paint_hide, "under": paint_under, "mist": paint_mist, "bark": paint_bark, "grip": paint_grip, "straw": paint_straw, "wool": paint_wool,
            "shaft": paint_shaft, "lining": paint_lining, "cuff": paint_cuff, "foot": paint_foot, "sole": paint_sole}

# Nome del file: ricetta, da che parte si fotografa (giro, inclinazione), colori che brillano.
RELICS = {"saddle": (saddle, -24, 14, MIST), "staff": (staff, 6, 6, []), "boots": (boots, 38, 14, [])}
