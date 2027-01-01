"""I piccoli segni sopra ai mostri e ai nemici (SignView), in pixel art: il cerchietto del secondo occhio
del cavalluccio, le corna cadute del cervo, una punta accesa, una scossa del pelo (due forme), l'impronta e la
palla di fango dell'elefante, la preda della formica, cenere, fiore e favilla dell'upupa.
Uso: python3 tools/sign_sprites.py  (scrive art/rig/signs.png, wiles.png, yarns.png, bouts.png, kin.png, bells.png, bell_dome.png, sights.png, castle.png e glimpses.png, poi si importa)"""

import math
from pathlib import Path

import numpy as np
from PIL import Image

from vfx_core import GREY, MAIN, WARM, Frame
from vfx_group_eight import blaze, boulder, bubble, burst_bubble, capsule, fang, flower, stroke, sunburst, thorn
from vfx_group_nine import bulb, facet, kid, star
from vfx_group_ten import dome
from vfx_group_twelve import maw, palm

SIDE = 32
PICTURES = {
    # . vuoto, # scuro, a b c d dal piu' scuro al piu' chiaro
    "eye": ("water", """
................
................
.....######.....
...##dccccd##...
..#dc######cd#..
..#c#......#c#..
.#d#...##...#d#.
.#c#..#dd#..#c#.
.#c#..#dd#..#c#.
.#d#...##...#d#.
..#c#......#c#..
..#dc######cd#..
...##dccccd##...
.....######.....
................
................"""),
    "antler": ("bone", """
................
.#............#.
#d#..#....#..#d#
#c#.#d#..#d#.#c#
#c#.#c#..#c#.#c#
.#c##c#..#c##c#.
.#cccc#..#cccc#.
..##bc#..#cb##..
#...#bc##cb#...#
d#..#bbccbb#..#d
#c##.#bbbb#.##c#
.#cc##bbbb##cc#.
..#bbbb##bbbb#..
...####..####...
................
................"""),
    "tip": ("volt", """
................
................
.......##.......
......#dd#......
......#dd#......
.....#dccd#.....
.....#dccd#.....
....#dcccc d#...
....#dcbbcd#....
....#dcbbcd#....
.....#dccd#.....
.....#dccd#.....
......#dd#......
.......##.......
................
................"""),
    "spark": ("volt", """
................
.........###....
........#dd#....
.......#dc#.....
......#dc#......
.....#dc####....
....#dccccd#....
....#####cd#....
.......#cd#.....
......#cd#......
.....#cd#.......
.....#d#........
.....##.........
................
................
................"""),
    "spark2": ("volt", """
................
................
...##.......##..
..#dd#.....#dd#.
..#dcd#...#dcd#.
...#dcd###dcd#..
....#dcddcd#....
.....#dccd#.....
......#dd#......
.......##.......
................
................
................
................
................
................"""),
    # Il pallino di un'impronta: grigio, lo colora l'elemento.
    "print": ("pale", """
................
................
................
.....######.....
....#bccccb#....
...#bcddccbb#...
...#cddccccb#...
...#cdccccbb#...
...#ccccccba#...
...#bcccbbaa#...
...#bbbbbaa##...
....#aaaaaa#....
.....######.....
................
................
................"""),
    # La preda della formica: due mandibole che si chiudono verso il basso.
    "prey": ("amber", """
................
..##........##..
.#dc#......#cd#.
#dcb#......#bcd#
#dcb#......#bcd#
#dcb##....##bcd#
#dcbb#....#bbcd#
.#dcbb#..#bbcd#.
.#dccb#..#bccd#.
..#dcb#..#bcd#..
...#dc#..#cd#...
....#c#..#c#....
.....#....#.....
................
................
................"""),
    "ash": ("ash", """
................
................
................
................
................
................
.......##.......
......#dd#......
.....#dccd#.....
....#dcecbc#....
...#dcbbcbbb#...
..#dcbebbabeb#..
.#ccbbabbbbabb#.
#cbbabbebabbaab#
################
................"""),
    "petal": ("petal", """
................
.....##..##.....
....#dd##dd#....
...#dccddccd#...
..##dcbddbcd##..
.#dd#cbffbc#dd#.
.#dccbfeefbccd#.
..#dcbfeefbcd#..
.#dccbbffbbccd#.
.#dd#cbbbbc#dd#.
..##dcb##bcd##..
....#dd##dd#....
.....###g##.....
.......#g#......
......#gg#......
.......##......."""),
    "mud": ("mud", """
................
................
.....#####......
...##cdddc##....
..#ccddddccb#...
..#cddddcccbb#..
.#ccddcccccbb#..
.#bcccccccbba#..
.#bbccccbbbba#..
.#bbbccbbbbaa#..
..#bbbbbbbaa##..
..##aabbaaaa#...
....##aaaa##.#..
......####..#b#.
..........##.#..
................"""),
    "ember": ("ember", """
................
................
.......##.......
......#dd#......
.....#cddc#.....
....#bcddcb#....
...#bccddccb#...
..#bcddddddcb#..
..#bcddddddcb#..
...#bccddccb#...
....#bcddcb#....
.....#cddc#.....
......#dd#......
.......##.......
................
................"""),
}
# I segni del sesto gruppo (WileView), su un foglio loro: chi imbocca il cuculo, chi e' abbagliato, gli
# aculei dell'istrice, l'uovo, la falsa luce, la piuma lucida, lo specchio.
WILES = {
    "heart": ("rose", """
................
................
..####....####..
.#ddcc#..#cccb#.
#ddccccccccccbb#
#dcccccccccccbb#
#dcccccccccccba#
#cccccccccccbba#
.#cccccccccbba#.
..#cccccccbba#..
...#ccccbbba#...
....#cccbba#....
.....#cbba#.....
......#ba#......
.......##.......
................"""),
    "star": ("volt", """
.......##.......
......#dd#......
......#dd#......
.....#dccd#.....
.....#dccd#.....
######dccd######
#ddddcccccdddd#.
.#dccccccccccd#.
..#dccccccccd#..
...#dccccccd#...
...#dccccccd#...
..#dcccddcccd#..
..#dccd##dccd#..
.#dcd##..##dcd#.
.#d##......##d#.
..#..........#.."""),
    "quill": ("quill", """
.......##.......
.......##.......
......#dd#......
......#dc#......
......#dc#......
......#dc#......
.....#dccb#.....
.....#dccb#.....
.....#dccb#.....
.....#dcbb#.....
.....#ccbb#.....
.....#bbaa#.....
.....#bbaa#.....
......#ba#......
......#ba#......
.......##......."""),
    "egg": ("egg", """
......####......
.....#dddc#.....
....#dddccb#....
...#dddcccbb#...
...#ddcebccb#...
..#dddcccccbb#..
..#ddccccebbb#..
..#dcecccccba#..
..#dcccccccba#..
..#cccebccbba#..
..#ccccccbbaa#..
...#cccbbbaa#...
#fg#bbbbaaa#gf#.
.#fgg####ggfgf#.
..#ffgfgfgffg#..
...##########..."""),
    "light": ("volt", """
......####......
.....#a..a#.....
......#aa#......
....########....
...#aaaaaaaa#...
...#bccccccb#...
...#bcddddcb#...
...#bcddddcb#...
...#bcddddcb#...
...#bcddddcb#...
...#bccddccb#...
...#bbccccbb#...
...#aaaaaaaa#...
....########....
.....#aaaa#.....
......####......"""),
    "feather": ("glass", """
............##..
..........##dd#.
.........#dddc#.
.......##dddcc#.
......#dddccb#..
.....#dddcccb#..
....#dddccbb#...
....#ddccc#b#...
...#dddcc#bb#...
...#ddcc#bb#....
..#ddcc#bba#....
..#dcc#bba#.....
..#cc#aa##......
.#c#.##.........
#c#.............
#...............
"""),
    "mirror": ("glass", """
.....######.....
....#aaaaaa#....
...#abccccba#...
..#abcddccbba#..
..#acddddcbba#..
..#acdddccbba#..
..#acddccbbba#..
..#acdccbbbca#..
..#acccbbbcda#..
..#accbbbcdda#..
..#abbbbcddca#..
..#abbbcddcba#..
...#abbccbba#...
....#aaaaaa#....
.....######.....
....##....##...."""),
}
# I segni del settimo gruppo (YarnView): l'osso, un giro di seta, il bozzolo chiuso, la farfalla di lama ad ali
# aperte e chiuse, la zeta di chi dorme, lo sbuffo di chi ansima, un pezzo di filo teso.
YARNS = {
    "bone": ("pale", """
................
..##............
.#dd#...........
.#dcd##.........
#ddccd#.........
#dcccdc#........
.##dccdc#.......
...#dccdc#......
....#dccdc#.....
.....#dccdc##...
......#cbccccc#.
.......#cccccb#.
........#ccbc##.
........#ccb#...
.........##b#...
...........#...."""),
    "band": ("silk", """
................
................
................
................
................
...###....###...
.##ddd####ddd##.
#ddccbb##bbccdd#
#dcb#......#bcd#
#dccb######bccd#
.##ddccccccdd##.
...##dddddd##...
.....######.....
................
................
................"""),
    "cocoon": ("silk", """
......####......
.....#dccb#.....
....#dcddcb#....
...#dccccddb#...
...#ddcccbbb#...
..#dccddccbba#..
..#cccccddbba#..
..#ddccccbbba#..
..#dcdddccbba#..
..#cccccdddba#..
..#dddccccbba#..
..#cccddccbaa#..
...#ccccddba#...
...#cbbccbba#...
....#bbbbaa#....
.....######....."""),
    "moth": ("steel", """
................
.##..........##.
.#dd##....##dd#.
.#dccd#..#dccd#.
..#dccd##dccd#..
..#dcccddcccd#..
...#dccccccd#...
...##bccccb##...
....#bbccbb#....
...#bbcaacbb#...
..#bbb#aa#bbb#..
..#bb#.##.#bb#..
..#b#......#b#..
...#........#...
................
................"""),
    "moth2": ("steel", """
................
.....#....#.....
....#d#..#d#....
....#dc##cd#....
....#dcddcd#....
.....#cddc#.....
.....#cccc#.....
.....#bccb#.....
......#aa#......
.....#baab#.....
.....#b##b#.....
.....#b##b#.....
......#..#......
................
................
................"""),
    "sleep": ("glass", """
................
................
..###########...
..#ddddddddd#...
..#cccccccdd#...
..#######cd#....
.......#cd#.....
......#cd#......
.....#cd#.......
....#cd#........
...#cd#######...
..#cddddddddd#..
..#cccccccccc#..
..############..
................
................"""),
    "puff": ("smoke", """
................
.....####.......
...##dddd##.....
..#ddddcccc###..
.#dddccccccccb#.
.#ddcccccccccb#.
#ddccccccccccbb#
#dcccccbbccccbb#
#dccccccbbbccba#
.#ccccccbbbbba#.
.#bcccccbbbbba#.
..#bbbbbbbbaa#..
...##bbb##aa#...
.....###..##....
................
................"""),
    "strand": ("silk", """
................
................
................
................
................
................
################
dddddddddddddddd
cdcdcdcdcdcdcdcd
################
................
................
................
................
................
................"""),
}
# Le cifre sopra agli elite: quanti aculei hanno.
DIGITS = ["111101101101111", "010110010010111", "111001111100111", "111001111001111", "101101111001001",
          "111100111001111", "111100111101111", "111001010010010", "111101111101111", "111101111001111"]
RAMPS = {"silk": ["26401c", "8fae62", "d3e6a4", "fbffe8"], "steel": ["1c222a", "5f6f80", "aebccb", "ffffff"], "smoke": ["6a6468", "948e90", "bcb6b6", "ece8e6"],
         "rose": ["4a1024", "b8324e", "f0607e", "ffc4d0"], "quill": ["1c2026", "5a636e", "a6b0ba", "f2f6fa"],
         "egg": ["2c2030", "8a7a90", "c8bcd0", "f4eef6", "7a4a90", "c79a4a", "8a5e24"], "glass": ["16303c", "3f7f98", "8fd0e0", "ecffff"],
         "water": ["14304a", "1f5f94", "3fa3d8", "bff0ff"], "bone": ["3a2a22", "8a6a48", "c9a874", "f4e4bd"], "volt": ["4a3508", "c08a12", "ffd23c", "fff6c4"],
         "pale": ["3c3c3c", "b0b0b0", "d8d8d8", "ffffff"], "amber": ["4a2408", "c25a14", "ff9a2e", "ffe08a"],
         "ash": ["2c2a30", "6e6a74", "a29ea8", "dcd8e0", "ff8a3a"], "petal": ["4a1430", "d2527a", "ff8fae", "ffd6e2", "ffd23c", "fff2a8", "4f9a3c"],
         "mud": ["2e1c10", "7a5030", "a87244", "d2a06a"], "ember": ["5a1406", "e2491c", "ff9a2e", "fff0b0"]}


def drawn(name):
    ramp, text = PICTURES.get(name) or WILES.get(name) or YARNS[name]
    tones = [tuple(int(h[k:k + 2], 16) for k in (0, 2, 4)) for h in RAMPS[ramp]]
    out = np.zeros((16, 16, 4), np.uint8)
    for y, row in enumerate(text.strip("\n").split("\n")):
        for x, c in enumerate(row.replace(" ", "")[:16]):
            if c == "#":
                out[y, x] = tones[0] + (255,)
            elif c in "abcdefg":
                out[y, x] = tones["abcdefg".index(c)] + (255,)
    return out.repeat(SIDE // 16, 0).repeat(SIDE // 16, 1)


def digit(k):
    """Una cifra grossa, bianca col bordo scuro."""
    bits = np.array([int(c) for c in DIGITS[k]]).reshape(5, 3).repeat(2, 0).repeat(2, 1)
    out = np.zeros((16, 16, 4), np.uint8)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            ys, xs = np.nonzero(bits)
            out[ys + 3 + dy, xs + 5 + dx] = (22, 26, 32, 255)
    ys, xs = np.nonzero(bits)
    out[ys + 3, xs + 5] = (246, 250, 255, 255)
    return out.repeat(SIDE // 16, 0).repeat(SIDE // 16, 1)


# I segni dell'ottavo gruppo (BoutView), disegnati con gli attrezzi del forno degli effetti: la bolla e due
# momenti in cui scoppia, il sasso in due versi, la sua ombra e la scia, la sfida del grillo in due momenti,
# gli occhi di chi guarda, la spina nel fianco, il fiore della testa finta da chiuso ad aperto (cinque
# gradini), la testa finta lasciata a terra, il cactus.
BOUTS = ["bubble", "pop", "pop_late", "stone", "stone_turned", "shade", "trail", "rival", "rival_high", "watcher", "thorn",
         "flower_0", "flower_1", "flower_2", "flower_3", "flower_4", "decoy", "cactus"]
# In grigio: il colore glielo dà il gioco.
DYED = ("bubble", "pop", "pop_late", "stone", "stone_turned", "trail")
GREYS = (0.09, 0.2, 0.34, 0.48, 0.6, 0.74, 0.9, 1.0)
# Le scale degli altri: quella dell'elemento, la neutra e quella calda.
TONES = {"nature": ["0e1c10", "18381a", "265826", "3a7c30", "58a23a", "86c84a", "bce674", "ecffba"],
         "pale": ["1c2420", "33403a", "54645a", "6c7c70", "c4ccb8", "e2e6d2", "f6f6ea", "ffffff"],
         "fire": ["2a0d12", "5c1414", "9c2318", "d8451a", "f77a22", "ffb23c", "ffe584", "fffbe0"]}


def bout(name):
    """Un segno da 32 pixel, col centro in mezzo."""
    f = Frame(SIDE, SIDE, (16, 16))
    kind, _, step = name.partition("_")
    if kind == "bubble":
        bubble(f, 0, 0, 13.5)
    elif name == "pop":
        burst_bubble(f, 0, 0, 9.5, 0.3, 1.0, 1.0, 8)
    elif name == "pop_late":
        burst_bubble(f, 0, 0, 9.0, 0.58, 1.0, 1.0, 8)
    elif kind == "stone":
        boulder(f, 0, 0, 12.5, 151 if not step else 158)
    elif kind == "shade":
        f.disc(0, 0, 13, 0, MAIN, 1.0, 0.62)
    elif kind == "trail":
        for y, long, wide in ((-7, 9, 1.1), (0, 13, 1.7), (7, 10, 1.1)):
            capsule(f, -long, y, long, y, wide, 5)
            capsule(f, 0, y, long, y, wide * 0.6, 7)
    elif kind == "rival":
        # Due antenne incrociate, e la fiamma dove si toccano.
        tall = 15 if step else 12
        blaze(f, 0, 14, -1.571, tall + 7, 6.6, 0.35 if step else 0.8, 1)
        for side in (-1, 1):
            points = [(side * (11.5 - 23 * u) * (1.0 - 0.25 * u), 11 - 25 * u ** 0.8) for u in np.linspace(0.0, 1.0, 9)]
            points.append((points[-1][0] - side * 3.4, points[-1][1] + 1.6))
            stroke(f, points, 2.3, ((1.0, 0), (0.5, 7)), 1.0, 0.35)
    elif kind == "watcher":
        for side in (-1, 1):
            f.disc(side * 6.4, 0, 6.6, 0, GREY)
            f.disc(side * 6.4, 0, 5.3, 7, GREY)
            f.disc(side * 6.4 + 1.6, 1.4, 2.7, 0, GREY)
    elif kind == "thorn":
        thorn(f, 13, 11, 0.7, 27, 6.6, 1.0, 0.2)
    elif kind == "flower":
        open_ = int(step) / 4.0
        droop = 0.0 if step != "0" else 2.0
        flower(f, 0, 9 - 7.5 * open_ + droop, 11.5 + 2.8 * open_, open_, 1.0, 0.9 if step == "0" else 0.0)
    elif kind == "decoy":
        # La gobba spinosa: sembra una testa. Il fiore ci va sopra, a parte.
        for n in range(9):
            a = -math.pi + math.pi * (n + 0.5) / 9
            fang(f, math.cos(a) * 15.4, 11 + math.sin(a) * 21, a, 9, 2.2, 1.0, 1, 0.0)
        for grow, step_ in ((1.0, 0), (0.9, 3), (0.68, 4)):
            f.fill(((f.px + (1.6 if step_ == 4 else 0)) / (12.6 * grow)) ** 2 + ((f.py - 12) / (17.5 * grow)) ** 2 <= 1.0, step_)
        f.fill(f.py > 12, 0, MAIN, 0.0)
        for x, y in ((-4, 1), (4, 3), (-7, 8), (0, 8), (7, 9)):
            fang(f, x, y - 4, -1.571, 6.5, 1.9, 1.0, 1, 0.0)
        for side in (-1, 1):
            f.disc(side * 9.5, 12.5, 3.4, 0)
            f.disc(side * 9.5, 12.5, 2.4, 3)
    elif kind == "cactus":
        for grow, step_ in ((1.0, 0), (0.74, 3), (0.34, 5)):
            capsule(f, 0, 12, 0, -7, 6.2 * grow, step_)
            capsule(f, -10, 3, -10, -2, 3.4 * grow, step_)
            capsule(f, -10, 4, -3, 5, 3.2 * grow, step_)
            capsule(f, 10, 0, 10, -5, 3.4 * grow, step_)
            capsule(f, 10, 0, 3, 2, 3.2 * grow, step_)
        for x, y in ((-3, -6), (3, -2), (-2, 2), (3, 6), (-3, 10), (-11, -1), (11, -4)):
            f.put(x, y, 7), f.put(x + 1, y - 1, 7)
        flower(f, 0, -11, 5.0, 1.0)
    if name in DYED:
        ramps = np.array([[(g * 255,) * 3 for g in GREYS]] * 3)
    else:
        ramps = np.array([[[int(h[k:k + 2], 16) for k in (0, 2, 4)] for h in TONES[ramp]] for ramp in ("fire" if kind == "rival" else "nature", "pale", "fire")])
    out = np.zeros((SIDE, SIDE, 4), np.uint8)
    out[..., :3] = ramps[f.ramp, f.step]
    out[..., 3] = np.where(f.cover > 0.5, 255, 0)
    return out


# I segni del nono gruppo (KinView): figli del cactus, scie e vortici del calamaro volante, fili della rana
# pescatrice, piastre e conca del chitone.
KIN = ["kid", "kid_shut", "rooted", "shade", "streak", "ink", "ink_tip", "whirl_0", "whirl_1", "whirl_2", "cloud_0", "cloud_1", "wire", "bead", "bulb",
       "spark", "spark_late", "plate", "plate_turned", "bare", "hollow", "dust"]
KIN_TONES = {"kid": "nature", "rooted": "nature", "streak": "wind", "ink": "wind", "whirl": "wind", "cloud": "wind", "wire": "volt", "bead": "volt", "bulb": "volt", "spark": "volt",
             "plate": "steel", "bare": "steel", "hollow": "soil", "dust": "soil"}
TONES |= {"wind": ["10233c", "1b3a5e", "2f6190", "4c8fc0", "78bbe0", "a8dcf2", "d8f4fc", "ffffff"],
          "volt": ["3a2606", "6b4a0c", "a87a14", "dba520", "f6cb3a", "ffe372", "fff4b4", "ffffff"],
          "steel": ["14171f", "2a3040", "464f64", "68748c", "8f9bb2", "b6c1d2", "dde4ee", "ffffff"],
          "soil": ["1c1712", "332a20", "4e4232", "6c5d46", "8d7d60", "b0a07e", "d0c4a2", "ece4cc"],
          "dusk": ["12121c", "1c1c2a", "2a2a3c", "3d3d54", "565672", "7c7c98", "a8a8c0", "d8d8e8"]}


def kin(name):
    """Un segno da 32 pixel, col centro in mezzo (la conca e le scie sono viste da sopra)."""
    f = Frame(SIDE, SIDE, (16, 16))
    kind, _, step = name.partition("_")
    if kind == "kid":
        kid(f, 0, 0, 9.4, 0.12, 1.0, 0.56, 0.0, 1.0 if step else 0.0)
    elif kind == "rooted":
        # Piantato: si è allungato, ha fatto due braccia e un fiore in testa.
        for grow, step_ in ((1.0, 0), (0.78, 3), (0.4, 5)):
            capsule(f, -10.5, 0, -10.5, -4, 3.4 * grow, step_)
            capsule(f, -10.5, 2, -4, 4, 3.0 * grow, step_)
            capsule(f, 10.5, 3, 10.5, -1, 3.4 * grow, step_)
            capsule(f, 10.5, 4, 4, 6, 3.0 * grow, step_)
            capsule(f, 0, 9, 0, -3, 7.4 * grow, step_)
        for x in (-3.4, 3.4):
            capsule(f, x, 13, x, -8, 0.5, 1)
        for x, y, a in ((-8, 9, 2.7), (8, 9, 0.4), (-7.6, -6, 3.6), (7.6, -7, -0.5), (-14, -5, 3.5), (14, -2, -0.4)):
            fang(f, x + math.cos(a) * 4, y + math.sin(a) * 4, a, 6, 1.7, 1.0, 1, 0.0)
        for side in (-1, 1):
            f.disc(side * 2.9, 1.5, 2.1, 0)
            f.disc(side * 2.9, 1.5, 1.3, 5, WARM)
        flower(f, 0, -11, 4.6, 1.0)
    elif kind == "shade":
        f.disc(0, 0, 13, 0, MAIN, 1.0, 0.62)
    elif kind == "streak":
        # Una riga di vento vista da sopra: la testa tonda e chiara davanti, la coda che finisce in niente.
        for n in range(27):
            x = -15 + n
            half = 3.6 * (n / 26) ** 1.1
            capsule(f, x, 0, x, 0, half + 0.9, 2)
        for wide, step_ in ((1.0, 5), (0.5, 7)):
            for n in range(27):
                capsule(f, -15 + n, 0, -15 + n, 0, 3.6 * wide * (n / 26) ** 1.1, step_)
    elif kind == "ink":
        # Un tratto della striscia: nero pieno, coi bordi che ondeggiano e si chiudono coi tratti vicini.
        edge = 11.5 + 1.6 * np.sin((f.px + 16) * math.tau / 16)
        f.fill(np.abs(f.py) <= edge + 1.4, 2)
        f.fill(np.abs(f.py) <= edge, 0, GREY)
        f.fill(np.abs(f.py + 4.5 - np.sin((f.px + 16) * math.tau / 32) * 2) <= 0.8, 1, GREY)
        if step:
            f.cover[f.px > 12 - 0.16 * f.py ** 2] = 0.0
    elif kind == "whirl":
        # Un giro del vortice visto un po' da sopra: l'arco davanti è chiaro, quello dietro scuro.
        turn = math.tau * int(step) / 3
        for front in (False, True):
            for n in range(60):
                a = turn + 4.9 * n / 59
                if (math.sin(a) >= 0) != front:
                    continue
                fat = 0.6 + 2.0 * n / 59
                capsule(f, math.cos(a) * 13, math.sin(a) * 5.2, math.cos(a) * 13, math.sin(a) * 5.2, fat + 0.9, 1)
            for n in range(60):
                a = turn + 4.9 * n / 59
                if (math.sin(a) >= 0) != front:
                    continue
                fat = 0.6 + 2.0 * n / 59
                capsule(f, math.cos(a) * 13, math.sin(a) * 5.2, math.cos(a) * 13, math.sin(a) * 5.2, fat, 5 if front else 3)
                if front:
                    capsule(f, math.cos(a) * 13, math.sin(a) * 5.2 - 0.5, math.cos(a) * 13, math.sin(a) * 5.2 - 0.5, fat * 0.4, 7)
    elif kind == "cloud":
        lumps = ((-8, 3, 6.5), (0, -1, 8.5), (8, 3, 6.5), (3, 4, 7)) if step == "0" else ((-7, 1, 7.5), (2, -2, 8), (9, 4, 5.5), (-1, 5, 6))
        for grow, step_, lift in ((1.6, 0, 0), (0.0, 1, 0), (-1.8, 3, -1.6), (-4.4, 4, -3.0)):
            for x, y, r in lumps:
                if r + grow > 1.5:
                    f.disc(x, y + lift, r + grow, step_, GREY)
        f.cover[f.py > 9.5] = 0.0
    elif kind == "wire":
        # Un tratto di filo: il contorno scuro e l'anima chiara; in altezza ne riempie un quarto.
        for half, step_ in ((4.2, 1), (2.6, 4), (1.2, 7)):
            f.fill(np.abs(f.py) <= half, step_)
    elif kind == "bead":
        f.disc(0, 0, 9, 3), f.disc(0, 0, 6.5, 5), f.disc(0, 0, 4, 7)
        for a in range(4):
            capsule(f, 0, 0, math.cos(a * 1.571) * 14, math.sin(a * 1.571) * 14, 0.8, 7)
    elif kind == "bulb":
        # L'esca: la goccia di luce appesa al suo gambo.
        capsule(f, 0, -16, 0, -8, 2.6, 0, GREY)
        capsule(f, 0, -16, 0, -8, 1.4, 3, GREY)
        f.disc(0, 3, 12.0, 1), f.disc(0, 3, 10.8, 4), f.disc(-0.6, 2.4, 8.6, 5), f.disc(-1.4, 1.4, 5.4, 7)
    elif kind == "spark":
        reach = (15, 9) if not step else (12, 3)
        for wide, step_ in ((1.9, 3), (1.1, 7)) if not step else ((1.4, 3), (0.7, 5)):
            for n in range(8):
                a = math.tau * n / 8 + 0.2
                near = 0 if not step else 7
                bend = 0.35 if n % 2 else -0.35
                far = reach[0] if n % 2 else reach[0] * 0.72
                mid = (math.cos(a + bend) * (near + far) * 0.5, math.sin(a + bend) * (near + far) * 0.5)
                capsule(f, math.cos(a) * near, math.sin(a) * near, *mid, wide, step_)
                capsule(f, *mid, math.cos(a) * far, math.sin(a) * far, wide * 0.8, step_)
        if not step:
            f.disc(0, 0, 4.5, 7)
    elif kind == "plate":
        # Una piastra: curva di sopra, a punta di sotto.
        body = [(-11, -6), (-5, -11), (5, -11), (11, -6), (9, 4), (0, 13), (-9, 4)] if not step else [(-13, -2), (-4, -7), (8, -6), (13, 1), (3, 6), (-8, 6)]
        facet(f, [(x * 1.16, y * 1.16) for x, y in body], 0)
        facet(f, body, 4)
        half = [body[0], body[1], body[2], (0, 0)] if not step else [body[0], body[1], body[2], (0, -1)]
        facet(f, half, 6)
        capsule(f, *body[1], *body[2], 0.6, 7)
    elif kind == "bare":
        # Dov'era la corazza: quattro righe raschiate a vivo.
        for n, x in enumerate((-9, -3, 3, 9)):
            tall = 11 if n in (1, 2) else 8
            points = [(x + 3.0 - 6.0 * u + 0.8 * math.sin(u * 9), -tall + 2 * tall * u) for u in np.linspace(0.0, 1.0, 9)]
            stroke(f, points, 2.4, ((1.0, 0),), 1.0, 0.3)
            stroke(f, points, 1.4, ((1.0, 7),), 1.0, 0.3)
    elif kind == "hollow":
        # La conca: l'orlo di terra rialzato, chiaro verso chi guarda, e il fondo scuro con le righe della lima.
        d = np.hypot(f.px / 15.5, f.py / 11.5)
        f.fill(d <= 1.0, 4), f.fill((d <= 1.0) & (f.py > 2), 6), f.fill(d <= 0.84, 0), f.fill((d <= 0.78) & (f.py > -2), 1), f.fill((d <= 0.62) & (f.py > 1), 2)
        for x in (-6, -2, 2, 6):
            capsule(f, x, -4, x + 1, 5, 0.5, 3)
    elif kind == "dust":
        for x, y, r in ((-6, 3, 6), (3, 0, 8), (9, 5, 4.5)):
            f.disc(x, y, r + 1, 3)
        for x, y, r in ((-6, 3, 6), (3, 0, 8), (9, 5, 4.5)):
            f.disc(x, y, r - 0.6, 5), f.disc(x - 1.5, y - 1.5, r * 0.5, 6)
    ramps = np.array([[[int(h[k:k + 2], 16) for k in (0, 2, 4)] for h in TONES[ramp]] for ramp in (KIN_TONES.get(kind, "nature"), "pale" if kind in ("kid", "rooted") else "dusk", "fire")])
    out = np.zeros((SIDE, SIDE, 4), np.uint8)
    out[..., :3] = ramps[f.ramp, f.step]
    out[..., 3] = np.where(f.cover > 0.5, 255, 0)
    return out


# I segni del decimo gruppo (BellView): fori, luce che esce e anello al naso della vespa; cordoni di carne e vita dei
# pezzi della planaria; gola, gemme, braci e bottino della fregata; filo, cappio e cerchio della campana del ragno.
BELLS = ["prick", "hole", "hole_lit", "ray", "chevron", "ring", "cord", "rope", "rope_tip", "lump", "sac", "gem", "gem_next", "ember", "ember_late", "loot", "loot_trail",
         "silk", "lasso", "crest", "slot", "bead", "bead_full", "bar", "life", "shade", "arc", "left"]
BELL_TONES = {"prick": "steel", "hole": "steel", "ray": "steel", "chevron": "steel", "ring": "steel", "cord": "steel", "rope": "flesh", "lump": "flesh", "bar": "flesh", "life": "flesh",
              "loot": "fire", "silk": "water", "lasso": "water", "crest": "water", "slot": "water", "bead": "water", "arc": "water", "left": "steel"}
BELL_DYED = ("sac", "gem", "gem_next", "ember", "ember_late")
TONES |= {"flesh": ["1c0716", "4a1038", "821c60", "b02a82", "dc42a4", "f474c4", "ffb4e2", "fff0fa"],
          "water": ["0a1a3a", "123a70", "1c5fa8", "2f8ad4", "56b2ec", "92d6f8", "d0f0fe", "ffffff"]}


def bell(name):
    """Un segno da 32 pixel, col centro in mezzo."""
    f = Frame(SIDE, SIDE, (16, 16))
    kind, _, step = name.partition("_")
    if kind == "prick":
        # Una puntura: la goccia scura con la luce sopra.
        f.disc(0, 0, 11, 7), f.disc(0, 0, 8.6, 0), f.disc(-2, -2.4, 2.6, 5)
    elif kind == "hole":
        # Il foro: l'orlo d'acciaio strappato, il buio, e la luce che si vede dall'altra parte.
        for n in range(8):
            a = math.tau * n / 8 + 0.2
            fang(f, math.cos(a) * 9, math.sin(a) * 9, a, 6.5, 3.6, 1.0, 6, 0.0)
        f.disc(0, 0, 12.4, 0), f.disc(0, 0, 11, 5), f.disc(0, 0, 9.2, 0)
        f.disc(1.2, 0.8, 6.4 if step else 5.2, 6), f.disc(1.2, 0.8, 5.2 if step else 3.6, 7)
    elif kind == "ray":
        # La luce che esce da dietro, vista da sopra: larga e piena accanto al foro, poi si apre e finisce.
        for n in range(30):
            u = n / 29
            half = 3.2 + 6.4 * u
            for share, step_ in ((1.0, 5), (0.62, 6), (0.26, 7)):
                f.fill((np.abs(f.px + 15 - n) <= 0.5) & (np.abs(f.py) <= half * share), step_, MAIN, 1.0 - u ** 1.5)
    elif kind == "chevron":
        for x in (-7, 4):
            for wide, step_ in ((3.6, 0), (2.2, 7)):
                capsule(f, x - 5, -9, x + 5, 0, wide, step_), capsule(f, x - 5, 9, x + 5, 0, wide, step_)
    elif kind == "ring":
        for half, step_ in ((4.6, 0), (3.2, 4), (1.8, 7)):
            f.fill(np.abs(np.hypot(f.px / 0.86, f.py) - 10.5) <= half, step_)
        f.fill((np.abs(np.hypot(f.px / 0.86, f.py) - 10.5) <= 2.4) & (f.py > 3), 3)
    elif kind in ("cord", "silk"):
        for half, step_ in ((4.6, 0 if kind == "cord" else 1), (3.0, 4 if kind == "cord" else 5), (1.5, 7)):
            f.fill(np.abs(f.py) <= half, step_)
        if kind == "cord":
            f.fill((np.abs(f.py) <= 3.0) & ((f.px + f.py + 32) % 8 < 2), 2)
    elif kind == "rope":
        # Un tratto di carne: la schiena lucida, la pancia scura, e una piega.
        lump = 9.0 + 1.6 * np.sin((f.px + 16) * math.tau / 32)
        if step:
            lump = lump * np.sqrt(np.clip((15.5 - f.px) / 14.0, 0.0, 1.0))
        f.fill(np.abs(f.py) <= lump + 2.0, 0)
        for share, step_, up in ((1.0, 2, 0.0), (0.8, 4, -1.0), (0.42, 5, -2.6)):
            f.fill(np.abs(f.py - up) <= lump * share, step_)
        f.fill((np.abs(f.py + 4.6) <= 1.1) & (np.abs(f.px + 3) <= 7), 7)
    elif kind == "lump":
        for r, step_, dx in ((14.5, 0, 0), (12.6, 2, 0), (10.8, 4, -1), (6.4, 5, -2.4), (2.6, 7, -4)):
            f.disc(dx, dx * 0.9, r, step_)
    elif kind == "sac":
        # La gola piena: tesa, lucida, con le pieghe che si aprono.
        f.fill((f.px / 14.8) ** 2 + ((f.py + 0.6) / 14.8) ** 2 <= 1.0, 0)
        for grow, step_, dx in ((0.88, 2, 0.0), (0.76, 3, -0.8), (0.52, 4, -2.0), (0.28, 5, -3.2)):
            f.fill(((f.px - dx) / (14.8 * grow)) ** 2 + ((f.py + 0.6 - dx) / (14.8 * grow)) ** 2 <= 1.0, step_)
        # Le pieghe solo in alto, dove si stringe sotto il becco; in basso la brace che ci gira dentro.
        for x in (-7.5, -2.5, 2.5, 7.5):
            stroke(f, [(x * 0.55, -13), (x, -6.5 + abs(x) * 0.3)], 1.2, ((1.0, 1),), 1.0, 0.8)
        blaze(f, 3.5, 11, -1.9, 15, 4.4, 0.3, 1, 1.0)
        f.disc(-5.6, -6.2, 2.4, 7)
    elif kind == "gem":
        cut = lambda k: [(0, -12 * k), (10 * k, -3 * k), (6.4 * k, 9 * k), (-6.4 * k, 9 * k), (-10 * k, -3 * k)]
        grow = 1.3 if step else 1.16
        facet(f, cut(grow), 7 if step else 0)
        if step:
            facet(f, cut(1.12), 0)
        facet(f, cut(0.94), 3)
        facet(f, [(0, -11.2), (-9.4, -2.8), (0, 1)], 6), facet(f, [(0, -11.2), (9.4, -2.8), (0, 1)], 4)
        facet(f, [(-9.4, -2.8), (-6, 8.4), (0, 1)], 4), f.disc(-3.4, -4.6, 1.5, 7)
    elif kind == "ember":
        if not step:
            fall = [(0, 14), (-9, 5), (-7, -3), (-3, -8), (0, -15), (4, -7), (8, -2), (9, 5)]
            for grow, step_ in ((1.0, 0), (0.82, 3), (0.6, 5), (0.34, 7)):
                points = [(x * grow, 4 + (y - 4) * grow) for x, y in fall]
                for a, b in zip(points, points[1:] + points[:1]):
                    f.tri(0, 4, *a, *b, step_)
        else:
            for n in range(7):
                a = math.tau * n / 7
                f.disc(math.cos(a) * 11, math.sin(a) * 7, 3.2, 0), f.disc(math.cos(a) * 11, math.sin(a) * 7, 2.2, 5)
    elif kind == "loot":
        # Il colpo rubato: una fiammata ritorta, viva, o la scia che si lascia dietro.
        if step:
            for n in range(28):
                half = 7.5 * (n / 27) ** 1.3
                capsule(f, -15 + n, 0, -15 + n, 0, half, 3)
            for share, step_ in ((0.62, 5), (0.24, 7)):
                for n in range(28):
                    capsule(f, -15 + n, 0, -15 + n, 0, 7.5 * share * (n / 27) ** 1.3, step_)
        else:
            sunburst(f, 0, 0, 15.8, 6, 0.2, 1.0, 0.5, ((1.0, 0), (0.86, 3), (0.62, 5)))
            f.disc(0, 0, 8.6, 5), f.disc(0, 0, 5.6, 7)
    elif kind == "lasso":
        for half, step_ in ((3.4, 1), (2.2, 5), (1.0, 7)):
            f.fill(np.abs(np.hypot(f.px, f.py * 2.6) - 12) <= half * (1.0 + 0.5 * np.abs(f.py) / 5), step_)
    elif kind == "crest":
        # Un tratto dell'onda vista da sopra: davanti (in basso) la schiuma a smerli, dietro l'acqua che si dirada. Si
        # chiude coi tratti vicini.
        edge = 9 + 2.2 * np.abs(np.sin((f.px + 16) * math.tau / 32)) + 1.2 * np.sin((f.px + 16) * math.tau / 16)
        deep = np.clip((edge - f.py) / 22, 0.0, 1.0)
        wet = f.py <= edge
        sieve = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])[np.arange(SIDE)[:, None] % 4, np.arange(SIDE)[None, :] % 4] / 16.0
        f.fill(wet & (sieve < 1.0 - 1.15 * deep), 3), f.fill(wet & (sieve < 0.9 - 1.5 * deep), 4)
        f.fill(wet & (f.py >= edge - 6.0), 5), f.fill(wet & (f.py >= edge - 3.8), 7), f.fill((f.py > edge) & (f.py <= edge + 1.6), 1)
        f.fill(np.abs(f.py - edge + 11 + 1.5 * np.sin(f.px * 0.6)) <= 0.9, 6)
    elif kind == "slot":
        f.disc(0, 0, 12, 0), f.disc(0, 0, 10, 3), f.disc(0, 0, 6.6, 1)
    elif kind == "bead":
        f.disc(0, 0, 13, 0), f.disc(0, 0, 11, 5 if not step else 6), f.disc(-1.5, -1.5, 7.5, 6 if not step else 7), f.disc(-3.5, -3.5, 2.8, 7)
    elif kind == "bar":
        f.fill((np.abs(f.px) <= 16) & (np.abs(f.py) <= 16), 0)
    elif kind == "life":
        f.fill(np.abs(f.py) <= 16, 4), f.fill(f.py < -5, 6), f.fill(f.py > 8, 3)
    elif kind == "left":
        f.fill(np.abs(f.py) <= 16, 7)
    elif kind == "shade":
        f.disc(0, 0, 13, 0, MAIN, 1.0, 0.62)
    elif kind == "arc":
        # Un tratto del cerchio a terra: quanto tempo resta alla campana.
        f.fill((np.abs(f.py) <= 7.5) & (np.abs(f.px) <= 14.5), 1), f.fill((np.abs(f.py) <= 4.6) & (np.abs(f.px) <= 12.5), 6)
    grey = [(g * 255,) * 3 for g in GREYS]
    main = grey if name in BELL_DYED else [[int(h[k:k + 2], 16) for k in (0, 2, 4)] for h in TONES[BELL_TONES.get(kind, "dusk")]]
    rest = [[int(h[k:k + 2], 16) for k in (0, 2, 4)] for h in TONES["dusk"]]
    ramps = np.array([main, rest, main], dtype=float)
    out = np.zeros((SIDE, SIDE, 4), np.uint8)
    out[..., :3] = ramps[f.ramp, f.step]
    out[..., 3] = np.where(f.cover > 0.5, 255, 0)
    return out


# La campana grande sta su un foglio suo: tre pose che ondeggiano, poi le stesse da piena (più chiara e tesa).
DOME = 96


def bell_dome(pose, full, low):
    # Una campana larga e' bassa: alta in proporzione coprirebbe mezza battaglia.
    tall, body = (32, 0.3 if full else 0.13) if low else (52, 0.42 if full else 0.2)
    f = Frame(DOME, DOME, (DOME // 2, 58))
    dome(f, 0, 0, 44 + 1.5 * full, tall + 2 * full, 1.0, 0.05 * math.sin(math.tau * pose / 3), math.tau * pose / 24, body, 7 if low else 5, 0.7)
    ramp = np.array([[int(h[k:k + 2], 16) for k in (0, 2, 4)] for h in TONES["water"]])
    out = np.zeros((DOME, DOME, 4), np.uint8)
    out[..., :3] = ramp[np.minimum(f.step + (1 if full else 0), 7)]
    out[..., 3] = np.where(f.cover > 0.5, 255, 0)
    return out


# I segni dell'undicesimo gruppo (SightView): la riva e le bolle della megattera; palline, riga, mattoni e ritratto del
# granchio; la molla, lo schizzo e il tamburo del ratto canguro; la perla del serpente, le sue cariche, l'aria e la pioggia.
SIGHTS = ["foam", "swell", "drip", "bubble", "brick", "brick_wet", "brick_glass", "puff", "portrait", "pellet", "furrow", "furrow_end", "splash", "splash_late",
          "stumble", "spring", "spring_late", "drum", "pearl", "pearl_full", "mote", "mote_out", "breeze", "ripple", "rain", "rain_hit", "halo"]
SIGHT_TONES = {"foam": "water", "swell": "water", "drip": "water", "bubble": "water", "rain": "water", "pearl": "wind", "mote": "wind", "breeze": "wind", "ripple": "wind", "halo": "wind"}
TONES |= {"sand": ["1e140c", "3c2815", "6b4a26", "96703a", "bf9350", "ddb876", "f2dcaa", "fffaea"],
          "damp": ["120d10", "261c1c", "44332a", "644b36", "836546", "a4845c", "cbb48c", "f0e8d6"],
          "glass": ["0e2a2c", "1a4a4c", "2b7674", "48a8a0", "80d4c8", "b4eee2", "dcfcf4", "ffffff"]}
STUFFS = ("sand", "damp", "glass")


def inked(f, ramps):
    """I colori di un disegno finito, coi pixel vuoti trasparenti."""
    table = np.array([[[int(h[k:k + 2], 16) for k in (0, 2, 4)] for h in TONES[name]] for name in ramps], dtype=float)
    out = np.zeros(f.step.shape + (4,), np.uint8)
    out[..., :3] = table[f.ramp, f.step]
    out[..., 3] = np.where(f.cover > 0.5, 255, 0)
    return out


def sight(name):
    """Un segno da 32 pixel, col centro in mezzo."""
    f = Frame(SIDE, SIDE, (16, 16))
    kind, _, step = name.partition("_")
    tone = SIGHT_TONES.get(kind, "sand")
    if kind in ("foam", "swell"):
        # Un tratto di riva visto da sopra: davanti (in basso) la schiuma a smerli, dietro l'acqua che si dirada. Si chiude coi vicini.
        edge = 8 + 2.0 * np.abs(np.sin((f.px + 16) * math.tau / 32)) + 1.0 * np.sin((f.px + 16) * math.tau / 16)
        deep = np.clip((edge - f.py) / (15 if kind == "foam" else 23), 0.0, 1.0)
        wet = f.py <= edge
        sieve = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])[np.arange(SIDE)[:, None] % 4, np.arange(SIDE)[None, :] % 4] / 16.0
        f.fill(wet & (sieve < 0.9 - 1.2 * deep), 4)
        if kind == "swell":
            f.fill(wet & (f.py >= edge - 10.0), 4), f.fill(np.abs(f.py - edge + 12 + 1.5 * np.sin(f.px * 0.6)) <= 0.9, 6)
        f.fill(wet & (f.py >= edge - 5.5), 5), f.fill(wet & (f.py >= edge - 3.4), 7), f.fill((f.py > edge) & (f.py <= edge + 1.4), 1)
    elif kind == "drip":
        # Il limite della marea: due gocce schiacciate.
        for x, r in ((-7, 3.6), (7, 2.8)):
            capsule(f, x - 2, 0, x + 2, 0, r + 1.2, 2), capsule(f, x - 2, 0, x + 2, 0, r, 6)
    elif kind == "bubble":
        bubble(f, 0, 0, 13.5)
    elif kind == "brick":
        tone = {"wet": "damp", "glass": "glass"}.get(step, "sand")
        if step == "glass":
            # Una scheggia.
            facet(f, [(-10, 9), (-3, -14), (3, -12), (11, 5), (2, 12)], 0), facet(f, [(-7, 7), (-2, -11), (1, 9)], 6), facet(f, [(-2, -11), (2, -10), (8, 5), (1, 9)], 4)
        else:
            facet(f, [(-12, -9), (10, -11), (12, 8), (-10, 11)], 0), facet(f, [(-10, -7), (8, -9), (10, 6), (-8, 9)], 4)
            facet(f, [(-10, -7), (8, -9), (7, -4), (-9, -2)], 6), facet(f, [(4, -3), (8, -4), (10, 6), (4, 7)], 3)
    elif kind == "puff":
        for x, y, r in ((-6, 3, 8), (6, 4, 7.4), (0, -4, 9)):
            f.disc(x, y, r + 1.2, 1)
        for x, y, r in ((-6, 3, 8), (6, 4, 7.4), (0, -4, 9)):
            f.disc(x, y, r, 4), f.disc(x - 1.6, y - 2, r * 0.68, 5)
        f.disc(-2, -7, 3.4, 6)
    elif kind == "portrait":
        # Un ritratto in cornice: la faccia di chi si guarda.
        f.fill((np.abs(f.px) <= 13.5) & (np.abs(f.py) <= 15.5), 0), f.fill((np.abs(f.px) <= 12) & (np.abs(f.py) <= 14), 5), f.fill((np.abs(f.px) <= 12) & (f.py < -12), 7)
        f.fill((np.abs(f.px) <= 9) & (np.abs(f.py) <= 11), 1)
        facet(f, [(-7, -1), (-8, -9), (-2, -5)], 4), facet(f, [(7, -1), (8, -9), (2, -5)], 4)
        f.disc(0, 1, 7.2, 4), f.disc(-1.5, -0.5, 4.6, 5)
        for x in (-3, 3):
            f.disc(x, 0, 2.2, 7), f.disc(x + 0.5, 0.5, 1.1, 0)
        capsule(f, -2.4, 5, 2.4, 5, 0.7, 1)
    elif kind == "pellet":
        f.disc(0, 0, 13, 0), f.disc(0, 0, 11.4, 3), f.disc(-1.6, -1.8, 9, 4), f.disc(-3, -3.4, 6, 5), f.disc(-4.4, -5, 2.6, 7)
        for x, y in ((4, 3), (1, 7), (7, -2), (-4, 5)):
            f.disc(x, y, 1.1, 2)
    elif kind == "furrow":
        # La riga nella sabbia: il solco scuro fra due argini chiari; si attacca ai tratti vicini.
        if step:
            for share, step_ in ((1.0, 0), (0.86, 4), (0.5, 1)):
                f.fill((f.px <= 6) & (np.abs(f.py) <= 11.5 * share * np.sqrt(np.clip(1.0 - np.clip(f.px + 6, 0, None) / 12.5, 0, 1))), step_)
            f.fill((f.py < -5) & (f.py > -9) & (f.px < 0), 6)
        else:
            wave = 0.9 * np.sin((f.px + 16) * math.tau / 32) + 0.7 * np.sin((f.px + 16) * math.tau / 16)
            f.fill(np.abs(f.py - wave * 0.4) <= 11.5, 0), f.fill(np.abs(f.py - wave * 0.4) <= 10, 4)
            f.fill((f.py - wave * 0.4 > -10) & (f.py - wave * 0.4 <= -6.6), 6), f.fill((f.py - wave * 0.4 >= 5.6) & (f.py - wave * 0.4 <= 8), 5)
            f.fill(np.abs(f.py - wave) <= 5, 1), f.fill((f.py - wave >= -5) & (f.py - wave <= -2.8), 0)
    elif kind == "splash":
        # Lo schizzo di sabbia, in piedi: due ciuffi che si aprono.
        tall, wide = (25, 11) if not step else (17, 14)
        for way in (-1, 1):
            line = [(way * (1.5 + wide * (n / 11) ** 0.9), 13 - tall * math.sin(n / 11 * 2.3)) for n in range(12)]
            stroke(f, line, 4.6 if not step else 3.0, ((1.0, 0), (0.74, 4), (0.36, 6)), 1.0, 0.6)
        f.disc(0, 12, 4.5, 0), f.disc(0, 12, 3.2, 4)
    elif kind == "stumble":
        sunburst(f, 0, 0, 15.8, 5, -math.pi / 2, 1.0, 0.45, ((1.0, 0), (0.8, 5), (0.46, 7)))
    elif kind == "spring":
        # La molla sotto i piedi: archi schiacciati, poi distesi.
        for n in range(3):
            y = (9 - 5.4 * n) if not step else (12 - 10 * n)
            wide = 13 - 2.2 * n
            line = [(wide * v, y + (3.4 if not step else 1.4) * v * v) for v in np.linspace(-1, 1, 11)]
            for half, step_ in ((2.6, 0), (1.5, 6 if n else 7)):
                for p, q in zip(line, line[1:]):
                    capsule(f, *p, *q, half * (0.8 if step else 1.0), step_)
    elif kind == "drum":
        # Un tratto d'onda nel terreno, battuta dai piedi.
        f.fill(np.abs(f.py) <= 6.5, 0), f.fill(np.abs(f.py) <= 5, 4), f.fill((f.py > 0.5) & (f.py <= 4), 7)
    elif kind == "pearl":
        # La perla: lattea, con l'ombra a mezzaluna e l'iride; carica è accesa.
        lit = 1 if step else 0
        if lit:
            sunburst(f, 0, 0, 15.8, 8, 0.2, 1.0, 0.76, ((1.0, 4), (0.84, 6)))
        r = 11.4 if lit else 12.6
        f.disc(0, 0, r + 1.4, 0), f.disc(0, 0, r, 3 + lit), f.disc(-r * 0.1, -r * 0.13, r * 0.87, 5 + lit), f.disc(-r * 0.16, -r * 0.2, r * 0.68, 6)
        d, a = f.polar(0, 0)
        f.fill((np.abs(d - r * 0.62) <= 0.8) & (np.cos(a - 0.9) > 0.3), 4), f.fill((np.abs(d - r * 0.36) <= 0.7) & (np.cos(a + 1.4) > 0.5), 4)
        f.disc(-r * 0.36, -r * 0.4, r * 0.24, 7)
    elif kind == "mote":
        # Una carica: una goccia d'aria piena, o il suo posto vuoto.
        f.disc(0, 0, 13, 0)
        if step:
            f.disc(0, 0, 10.6, 2), f.disc(0, 0, 6.8, 1)
        else:
            f.disc(0, 0, 11, 5), f.disc(-1.4, -1.6, 7.6, 6), f.disc(-3.4, -3.6, 3, 7)
    elif kind == "breeze":
        # Un tratto di nastro d'aria.
        for half, step_ in ((13, 2), (9.6, 4), (5.4, 6), (2.2, 7)):
            f.fill(np.abs(f.py) <= half, step_)
    elif kind == "ripple":
        # Un tratto di cerchio d'aria a terra.
        f.fill((np.abs(f.py) <= 7.5) & (np.abs(f.px) <= 14.5), 2), f.fill((np.abs(f.py) <= 4.8) & (np.abs(f.px) <= 12.5), 6)
    elif kind == "rain":
        if step:
            # La goccia che batte a terra: una coroncina.
            for half, step_ in ((3.0, 1), (1.7, 6)):
                f.fill(np.abs(np.hypot(f.px, (f.py - 6) * 2.4) - 10) <= half, step_)
            for x in (-7, 0, 7):
                capsule(f, x, 1, x * 1.35, -7 if x else -11, 1.8, 7)
        else:
            capsule(f, 0, -14, 0, 9, 2.6, 2), capsule(f, 0, -6, 0, 9.5, 2.4, 5), capsule(f, 0, 4, 0, 10, 2.0, 7)
    elif kind == "halo":
        # Il cerchio sotto la perla posata.
        f.fill(np.abs(np.hypot(f.px, f.py) - 12.5) <= 2.8, 2), f.fill(np.abs(np.hypot(f.px, f.py) - 12.5) <= 1.5, 7)
    return inked(f, (tone, "pale", "fire"))


# Il castello di sabbia sta su un foglio suo, un piano per disegno: per ogni materia (sabbia, bagnata, vetro) base, piano di
# mezzo e cima; poi le tre statue. Visto un po' dall'alto, come dalla partita: il piede è al centro del suo cerchio.
CASTLE = 96
CASTLE_FOOT = 62
CASTLE_FLOORS = ((44.0, 23.0, 7), (32.0, 21.0, 5), (21.0, 20.0, 4))
CASTLE_SQUASH = 0.36


def castle_floor(stuff, floor):
    wide, tall, teeth = CASTLE_FLOORS[floor]
    f = Frame(CASTLE, CASTLE, (CASTLE // 2, CASTLE_FOOT))
    flat, top = CASTLE_SQUASH, wide * 0.9
    hot = 1 if stuff == 2 else 0
    x, y = f.px, f.py
    side = np.clip((y + tall) / tall, 0.0, 1.0)
    reach = top + (wide - top) * side
    bow = np.sqrt(np.clip(1.0 - (x / np.maximum(reach, 1.0)) ** 2, 0.0, 1.0)) * reach * flat
    wall = (np.abs(x) <= reach) & (y <= bow) & (y >= -tall + bow * 0.96)

    def merlon(a):
        cx, cy = math.cos(a) * top * 0.95, -tall + math.sin(a) * top * 0.95 * flat
        half = max(top * 1.5 / teeth * abs(math.sin(a)) * 0.5, 1.6) + 1.4
        high = 6.5
        f.fill((np.abs(x - cx) <= half + 1.3) & (y <= cy + 2) & (y >= cy - high - 1.3), 0)
        f.fill((np.abs(x - cx) <= half) & (y <= cy + 2) & (y >= cy - high), 3 if cx > top * 0.35 else 4)
        f.fill((np.abs(x - cx) <= half) & (y <= cy - high + 1.8) & (y >= cy - high), 6)
        if cx < top * 0.3:
            f.fill((x - cx >= -half) & (x - cx <= -half + 1.4) & (y <= cy + 1) & (y >= cy - high), 6)

    back = [-math.pi * (k + 0.5) / teeth for k in range(teeth)]
    for a in back:
        merlon(a)
    # Il piano di sopra, poi il muro: in luce a sinistra, in ombra a destra.
    plate = np.hypot(x, (y + tall) / flat)
    f.fill(plate <= top + 1.5, 0), f.fill(plate <= top, 3 + hot), f.fill((plate <= top) & (x < 0) & (y + tall < 0), 2 + hot)
    f.fill((np.abs(x) <= reach + 1.6) & (y <= bow + 1.6) & (y >= -tall + bow * 0.96), 0)
    f.fill(wall, 4), f.fill(wall & (x > reach * 0.36), 3), f.fill(wall & (x > reach * 0.78), 2), f.fill(wall & (x < -reach * 0.5), 5), f.fill(wall & (x < -reach * 0.9), 4)
    f.fill(wall & (y >= bow - 3.2), 2), f.fill(wall & (np.abs(y - bow - (-tall * 0.5)) <= 0.8), 2 if stuff != 2 else 6)
    if stuff == 0:
        # I granelli.
        r = np.random.RandomState(floor + 3)
        f.fill(wall & (r.uniform(size=x.shape) > 0.955), 6), f.fill(wall & (r.uniform(size=x.shape) > 0.96), 2)
    elif stuff == 1:
        # Bagnata: cola, e luccica.
        for k in range(7):
            cx = -reach.max() * 0.8 + k * reach.max() * 0.27
            long = tall * (0.35 + 0.35 * abs(math.sin(k * 2.3 + floor)))
            f.fill(wall & (np.abs(x - cx) <= 1.3) & (y - bow + tall <= long), 6), f.fill(wall & (np.hypot(x - cx, y - bow + tall - long) <= 2.0), 7)
    else:
        # Vetro: le facce lucide, che riflettono di sbieco.
        for off, step_ in ((-0.62, 7), (-0.3, 5), (0.24, 6), (0.62, 5)):
            f.fill(wall & (np.abs(x - reach * off + (y - bow) * 0.45) <= reach * (0.06 if step_ == 7 else 0.1)), step_)
    # La porta, o la finestra.
    door = 5.4 if floor == 0 else 3.4
    foot, head = (wide * flat - 1.5, -2.0) if floor == 0 else (-tall * 0.3 + wide * flat, -tall * 0.62 + wide * flat)
    for grow, step_ in ((1.6, 2), (0.0, 0)):
        f.fill((np.abs(x) <= door + grow) & (y <= foot) & (y >= head), step_), f.fill(np.hypot(x, y - head) <= door + grow, step_)
    for a in back:
        merlon(-a)
    return inked(f, (STUFFS[stuff],) * 3)


def castle_statue(stuff):
    """La statua in cima: il busto dell'élite, con le corna, gli occhi vuoti e il piedistallo."""
    f = Frame(CASTLE, CASTLE, (CASTLE // 2, CASTLE_FOOT))
    for grow, dark in ((1.6, True), (0.0, False)):
        tone = lambda step: 0 if dark else step
        f.fill((np.abs(f.px) <= 12 + grow) & (f.py <= 3 + grow) & (f.py >= -3 - grow), tone(3))
        for way in (-1, 1):
            line = [(way * (6 + 9 * math.sin(v * 1.5)), -27 - 13 * v) for v in np.linspace(0, 1, 8)]
            for k, (p, q) in enumerate(zip(line, line[1:])):
                capsule(f, *p, *q, 3.4 * (1.0 - 0.1 * k) + grow, tone(5 if way < 0 else 3))
        capsule(f, 0, -4, 0, -12, 9 + grow, tone(4)), capsule(f, 0, -18, 0, -24, 10 + grow, tone(4))
    f.fill((np.hypot(f.px - 5, f.py + 20) <= 8) & (f.px > 3), 3), f.disc(-4, -25, 4.2, 6)
    for way in (-1, 1):
        f.disc(way * 4.4, -21, 2.6, 0)
    capsule(f, -4, -13.4, 4, -13.4, 1.0, 1)
    f.fill((np.abs(f.px) <= 11) & (f.py <= -1) & (f.py >= -3), 6)
    return inked(f, (STUFFS[stuff],) * 3)


# I segni del dodicesimo gruppo (GlimpseView): i più e i meno del geco (due forme, non solo due colori), gli archi che attirano, la coda persa, la mano che toccherà;
# le braccia e le bocche della stella canestro, la rete, i regali che volano, il cerotto di chi è stato assaggiato.
GLIMPSES = ["plus", "minus", "chevron", "zap", "zap_late", "burst", "tail", "tail_bent", "tail_back", "hand_plus", "hand_minus", "hand_five", "dash",
            "arm", "arm_thin", "curl", "coil", "maw", "maw_open", "maw_full", "maw_lick", "teeth", "heart", "drop", "clock", "trail", "thread", "bead", "bead_full", "slot", "plaster", "shade"]
GLIMPSE_TONES = {"plus": "azure", "minus": "violet", "chevron": "volt", "zap": "volt", "burst": "volt", "tail": "volt", "heart": "rose", "drop": "water", "clock": "nature", "bead": "flesh",
                 "slot": "flesh", "plaster": "skin", "shade": "dusk"}
GLIMPSE_DYED = ("dash", "trail", "thread")
TONES |= {"azure": ["06182e", "0c3a66", "1470b0", "22a4e4", "4cd0ff", "9ceaff", "dcfaff", "ffffff"],
          "violet": ["160626", "341058", "5c1e98", "8636d4", "ae62f6", "d09cff", "eed8ff", "ffffff"],
          "rose": ["2c0614", "5e0c26", "a01838", "de3450", "ff6474", "ffa0a2", "ffd8d4", "ffffff"],
          "skin": ["2a1710", "5c3826", "9a6a48", "cc9a6c", "ecc294", "f8dcb6", "fff0d8", "ffffff"]}


def glimpse(name):
    """Un segno da 32 pixel, col centro in mezzo; bocche, braccia e code sono rivolte a destra."""
    f = Frame(SIDE, SIDE, (16, 16))
    kind, _, step = name.partition("_")
    if kind == "plus":
        # Una croce grossa: quattro punte, alta quanto larga.
        for long, half, step_ in ((15, 6.6, 0), (13, 4.6, 7), (11.4, 3.2, 4)):
            f.fill((np.abs(f.px) <= long) & (np.abs(f.py) <= half), step_), f.fill((np.abs(f.py) <= long) & (np.abs(f.px) <= half), step_)
        f.fill((np.abs(f.px + 1) <= 1.2) & (np.abs(f.py) <= 10), 5), f.fill((np.abs(f.py + 1) <= 1.2) & (np.abs(f.px) <= 10), 5)
    elif kind == "minus":
        # Una lastra sdraiata, piena, a punte: mai scambiabile per la croce, nemmeno di sfuggita.
        for grow, step_ in ((1.0, 0), (0.86, 7), (0.72, 4)):
            f.fill(np.maximum(np.abs(f.py) / (8.4 * grow), (np.abs(f.px) + np.abs(f.py) * 0.62) / (16.0 * grow + 0.4)) <= 1.0, step_)
        f.fill((np.abs(f.py) <= 1.9) & (np.abs(f.px) <= 8.5), 7), f.fill((np.abs(f.py - 3.6) <= 1.0) & (np.abs(f.px) <= 7), 3)
    elif kind == "chevron":
        for wide, step_ in ((4.0, 0), (2.5, 6)):
            capsule(f, -5, -9, 6, 0, wide, step_), capsule(f, -5, 9, 6, 0, wide, step_)
    elif kind == "zap":
        # Un tratto di scossa da un capo all'altro: due pose che si alternano.
        ys = (0, -7, 5, -6, 0) if not step else (0, 6, -6, 7, 0)
        for wide, step_ in ((3.9, 2), (2.5, 5), (1.3, 7)):
            for k in range(4):
                capsule(f, -16 + 8 * k, ys[k], -8 + 8 * k, ys[k + 1], wide, step_)
    elif kind == "burst":
        sunburst(f, 0, 0, 15.5, 9, 0.2, 1.0, 0.45, ((1.0, 0), (0.86, 4), (0.64, 6), (0.4, 7)))
    elif kind == "tail":
        # La coda staccata, ritta sul moncone: gialla a righe nere, il ricciolo in cima che sferza.
        lean = {"": 0.0, "bent": 1.0, "back": -1.0}[step]
        points, x, y, a = [], -5.0 + 1.5 * lean, 14.0, -math.pi / 2 - 0.3 * lean
        for k in range(26):
            points.append((x, y))
            a += 0.03 + 0.42 * max(k - 8, 0) / 17 * (1.0 + 0.25 * lean) + 0.035 * lean
            x, y = x + math.cos(a) * 1.4, y + math.sin(a) * 1.4
        for grow, step_ in ((1.6, 0), (0.0, 4)):
            for k, (p, q) in enumerate(zip(points, points[1:])):
                capsule(f, *p, *q, 4.2 - 0.1 * k + grow, step_)
        for k, (p, q) in enumerate(zip(points, points[1:])):
            f.disc(p[0] - 1.2, p[1], 1.5 - 0.03 * k, 6)
        for k in (3, 8, 13, 18, 23):
            (px, py), (qx, qy) = points[k], points[k + 1]
            nx, ny, r = (py - qy) / 1.4, (qx - px) / 1.4, 4.0 - 0.1 * k
            capsule(f, px - nx * r, py - ny * r, px + nx * r, py + ny * r, 1.1, 0)
        f.disc(points[0][0], 14.6, 3.4, 0), f.disc(points[0][0], 14.2, 2.2, 7)
    elif kind == "hand":
        palm(f, 0, 4, 13.0, -math.pi / 2, 1.0, 1, 1.0, 0, {"plus": 1, "minus": -1, "five": 0}[step], (0, 4, 6, 7))
        if step == "five":
            f.disc(0, 4, 3.6, 0), f.disc(0, 4, 2.4, 7)
    elif kind == "dash":
        f.fill((np.abs(f.py) <= 9) & (np.abs(f.px) <= 14.5), 1), f.fill((np.abs(f.py) <= 5) & (np.abs(f.px) <= 12), 5)
    elif kind == "arm":
        # Un tratto di braccio: rosa, la schiena lucida, un anello scuro; quello sottile è viola, con l'uncino.
        r = 10.5 if not step else 8.0
        f.fill(np.abs(f.py) <= r + 2.4, 0), f.fill(np.abs(f.py) <= r, 4 if not step else 2)
        f.fill(np.abs(f.py + r * 0.42) <= r * 0.36, 5 if not step else 3)
        if step:
            f.tri(-3, r, 6, r, 5, 15.5, 0), f.tri(-1, r, 4, r, 4, 13.0, 6)
        else:
            f.disc(0, 0.5, 6.4, 1), f.disc(0, 0.5, 3.2, 5)
    elif kind == "curl":
        points, x, y, a = [], -14.0, 9.5, -0.25
        for k in range(38):
            points.append((x, y))
            a -= 0.03 + 0.34 * (k / 37) ** 1.5
            x, y = x + math.cos(a) * 1.5, y + math.sin(a) * 1.5
        for grow, step_, up in ((1.7, 0, 0.0), (0.0, 2, 0.0), (-2.2, 4, -1.0)):
            for k, (p, q) in enumerate(zip(points, points[1:])):
                capsule(f, p[0], p[1] + up, q[0], q[1] + up, max(5.0 - 0.075 * k + grow, 0.5), step_)
    elif kind == "coil":
        # Il giro davanti a chi è stretto: una fascia che scende in mezzo e sparisce dietro ai lati.
        bow = 5.5 * np.sqrt(np.clip(1.0 - (f.px / 15.8) ** 2, 0.0, 1.0))
        inside = np.abs(f.px) <= 15.6
        f.fill(inside & (np.abs(f.py - bow + 2) <= 7.4), 0), f.fill(inside & (np.abs(f.py - bow + 2) <= 5.4), 4), f.fill(inside & (np.abs(f.py - bow + 4) <= 1.9), 6)
        for x in (-9, 0, 9):
            y = 5.5 * math.sqrt(1.0 - (x / 15.8) ** 2) - 1.4
            f.disc(x, y, 3.2, 1), f.disc(x, y, 1.5, 5)
    elif kind == "maw":
        if step in ("", "open"):
            maw(f, 4.0, 1.0, 8.3, 0.0, 1.0 if step else 0.0)
        else:
            maw(f, 4.0, 1.0, 8.3, 0.0, 0.0)
        if step == "full":
            # Bocca piena: la guancia gonfia e lucida, e si vede che mastica contenta.
            f.disc(3.0, 5.4, 6.2, 0), f.disc(3.0, 5.4, 4.8, 4), f.disc(1.6, 4.0, 2.0, 6)
        elif step == "lick":
            f.disc(11.0, 5.4, 4.8, 0), f.disc(11.0, 5.4, 3.5, 5, MAIN), f.fill((np.abs(f.px - 11.0) <= 0.8) & (np.abs(f.py - 5.8) <= 2.2), 3)
    elif kind == "teeth":
        # Una mascella sola, coi denti in giù: due, una contro l'altra, fanno il morso.
        arch = -3.0 - 8.0 * np.sqrt(np.clip(1.0 - (f.px / 15.9) ** 2, 0.0, 1.0))
        f.fill((np.abs(f.px) <= 15.8) & (f.py >= arch - 1.5) & (f.py <= arch + 7.0), 0), f.fill((np.abs(f.px) <= 14.4) & (f.py >= arch + 0.4) & (f.py <= arch + 5.2), 3)
        for x in (-12, -6.5, 0, 6.5, 12):
            top = -3.0 - 8.0 * math.sqrt(1.0 - (x / 15.9) ** 2) + 4.2
            tall = 11.5 - abs(x) * 0.34
            f.tri(x - 4.2, top, x + 4.2, top, x, top + tall + 2.0, 0), f.tri(x - 2.9, top + 0.4, x + 2.9, top + 0.4, x, top + tall - 0.6, 7, GREY)
    elif kind == "heart":
        for r, step_ in ((0.0, 0), (1.9, 3), (3.4, 4)):
            for x in (-6, 6):
                f.disc(x, -4.5, 8.2 - r, step_)
            f.tri(-13.2 + r * 1.2, -0.6, 13.2 - r * 1.2, -0.6, 0, 14.6 - r * 1.35, step_)
        f.disc(-6.5, -6.5, 2.4, 7)
    elif kind == "drop":
        for grow, step_ in ((1.0, 0), (0.82, 3), (0.64, 5)):
            f.disc(0, 4.4, 10.2 * grow, step_), f.tri(-9.4 * grow, 1.5, 9.4 * grow, 1.5, 0, 4.4 - 19.0 * grow, step_)
        f.disc(-3.2, 3.0, 2.6, 7)
    elif kind == "clock":
        # Il tempo che torna: un quadrante con la freccia che gira indietro.
        f.disc(0, 0, 14.6, 0), f.disc(0, 0, 12.6, 5), f.disc(0, 0, 9.4, 1)
        capsule(f, 0, 0, 0, -6.4, 1.5, 7), capsule(f, 0, 0, -4.4, 2.2, 1.5, 7)
        f.tri(-15.5, -8.5, -3.0, -12.5, -6.5, -1.5, 0), f.tri(-13.2, -8.4, -5.0, -10.9, -7.4, -4.0, 7)
    elif kind == "trail":
        half = 7.5 * (f.px + 16) / 32
        f.fill((np.abs(f.py) <= half), 2), f.fill(np.abs(f.py) <= half * 0.6, 4), f.fill(np.abs(f.py) <= half * 0.25, 6)
    elif kind == "thread":
        f.fill(np.abs(f.py) <= 9.0, 1), f.fill(np.abs(f.py) <= 5.0, 5)
    elif kind == "bead":
        f.disc(0, 0, 13, 0), f.disc(0, 0, 11, 4 if not step else 6), f.disc(-1.5, -1.5, 7.0, 5 if not step else 7), f.disc(-3.5, -3.5, 2.6, 7)
    elif kind == "slot":
        f.disc(0, 0, 12, 0), f.disc(0, 0, 10, 3), f.disc(0, 0, 6.6, 0)
    elif kind == "plaster":
        # Un cerotto di traverso.
        u, v = (f.px + f.py) / 1.414, (f.py - f.px) / 1.414
        for grow, step_ in ((1.6, 0), (0.0, 4)):
            f.fill((np.abs(v) <= 5.0 + grow) & (np.hypot(np.maximum(np.abs(u) - 9.0, 0.0), v) <= 5.0 + grow), step_)
        f.fill((np.abs(u) <= 4.2) & (np.abs(v) <= 4.2), 6)
        for a in (-7.6, 7.6, 10.6, -10.6):
            f.fill((np.abs(u - a) <= 0.8) & (np.abs(np.abs(v) - 2.0) <= 0.8), 2)
    elif kind == "shade":
        f.disc(0, 0, 13, 0, MAIN, 1.0, 0.62)
    grey = [(g * 255,) * 3 for g in GREYS]
    tone = {"hand_plus": "azure", "hand_minus": "violet", "hand_five": "volt"}.get(name) or GLIMPSE_TONES.get(kind, "flesh")
    main = grey if kind in GLIMPSE_DYED else [[int(h[k:k + 2], 16) for k in (0, 2, 4)] for h in TONES[tone]]
    rest = [[int(h[k:k + 2], 16) for k in (0, 2, 4)] for h in TONES["pale"]]
    ramps = np.array([main, rest, main], dtype=float)
    out = np.zeros((SIDE, SIDE, 4), np.uint8)
    out[..., :3] = ramps[f.ramp, f.step]
    out[..., 3] = np.where(f.cover > 0.5, 255, 0)
    return out


RIG = Path(__file__).resolve().parent.parent / "art/rig"
for name, tiles in (("signs", [drawn(n) for n in PICTURES]), ("wiles", [drawn(n) for n in WILES] + [digit(k) for k in range(10)]), ("yarns", [drawn(n) for n in YARNS]),
                    ("bouts", [bout(n) for n in BOUTS]), ("kin", [kin(n) for n in KIN]), ("bells", [bell(n) for n in BELLS]),
                    ("bell_dome", [bell_dome(pose, full, low) for low in (False, True) for full in (False, True) for pose in range(3)]),
                    ("sights", [sight(n) for n in SIGHTS] + [digit(k) for k in range(10)]),
                    ("castle", [castle_floor(stuff, floor) for stuff in range(3) for floor in range(3)] + [castle_statue(stuff) for stuff in range(3)]),
                    ("glimpses", [glimpse(n) for n in GLIMPSES])):
    sheet = np.concatenate(tiles, 1)
    Image.fromarray(sheet).save(RIG / f"{name}.png")
    print(f"scritto art/rig/{name}.png", sheet.shape)
