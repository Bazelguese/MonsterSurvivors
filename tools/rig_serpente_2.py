"""Ricetta del serpente delle correnti, stadio 2: il cobra danzatore, col collo alto sopra una spira sola e il mantello che gli scende dalla
nuca. Il corpo e' un tubo come nel piccolo (davanti, dietro, coda); le due falde del mantello hanno il bordo libero (cape davanti, veil
dietro) e si gonfiano come una vela. Si sforna con python3 tools/rig_bake.py serpente_2."""

import numpy as np

import rig_dots
import rig_moves
from rig_core import RES, Part, aside_bones, curve, ellipse, over
from rig_serpent import Mantle, Rope, Tube, crumbs, dark_lines, heal, share
from rig_serpent_wind import crescent, hood

NAME = "serpente_2"
PICTURE = "serpente_2"
BLOCK = 1.34
INK = (4, 3, 4)
CRUMBS = 14      # i pezzetti staccati piu' piccoli di tanto spariscono

# Il tubo senza il mantello: (pancia, dorso), dalla nuca alla punta della coda.
SECTIONS = [
    ((104, 57), (114, 40)), ((113, 59), (124, 45)), ((124, 63), (137, 51)), ((132, 72), (149, 58)), ((136, 84), (157, 72)), ((136, 97), (160, 88)), ((130, 107), (159, 103)),
    ((122, 116), (153, 118)), ((110, 126), (142, 131)), ((97, 136), (129, 143)), ((86, 147), (119, 154)), ((78, 160), (114, 168)), ((75, 175), (113, 181)), ((75, 190), (115, 193)),
    ((79, 206), (121, 202)), ((86, 220), (129, 209)), ((97, 233), (138, 213)), ((112, 244), (148, 215.5)), ((130, 251), (159, 216)), ((150, 253), (170, 214.5)), ((170, 250), (181, 212)),
    ((188, 244), (190, 208)), ((203, 234), (198, 202)), ((214, 221), (205, 195)), ((220, 205), (209, 188)), ((221, 190), (207, 184)), ((216, 176), (201, 190)), ((204, 167), (190, 201)),
    ((186, 164), (176, 205)), ((166, 165), (162, 209)), ((148, 170), (147, 211)), ((130, 177), (131, 213)), ((112, 184), (114, 215)), ((94, 190), (97, 218)), ((78, 194), (82, 222)),
    ((62, 193), (62, 217)), ((52, 185), (45, 205)), ((47, 174), (37, 188)), ((49, 163), (35.5, 170)), ((54, 157), (41, 155)), ((60, 157), (52, 149)), ((65, 160), (65, 150)), ((66, 166), (71, 160)), ((62, 169), (68, 174)), ((57, 168), (60, 176)),
]
CUT = {"front": (0, 26), "back": (23, 37), "tail": (32, 44)}
TUBE = Tube(SECTIONS, bones=32)
MARK = TUBE.marks

BLUE, SEA, NAVY, NIGHT, FOAM = (112, 166, 216), (83, 130, 182), (52, 83, 129), (30, 50, 86), (246, 250, 252)
CREAM, SAND = (250, 236, 202), (226, 196, 142)
LILAC, SHADE = (214, 219, 243), (172, 168, 206)
RED, WINE, TONGUE, BONE = (132, 48, 52), (66, 20, 30), (226, 98, 88), (250, 232, 196)

PEARL = (89.6, 28.4)
WHISKER_FAR = [(71, 80), (72, 73), (75.4, 68.6), (80, 68.6), (90, 84), (90, 104), (80, 112), (58, 112), (56, 98), (70, 100), (78, 100), (79, 90), (74, 78)]
WHISKER_NEAR = [(99, 57), (111, 55.6), (120, 63), (124, 76), (125, 90), (132, 101), (145, 103.6), (146.6, 106), (146, 111.6), (134, 111.6), (120, 104), (114, 92), (112.6, 74), (108, 64), (100, 62)]
FAN = [(100, 37), (110, 25), (128, 8), (142, 4), (148, 14), (138, 25), (141, 30), (137, 37), (139, 44.6), (124, 43), (112, 41), (106, 42)]
HORN = [(66, 40), (66, 10), (80, 0), (92, 2), (88, 16), (81, 24), (79, 33), (73, 36)]
HEAD = [(58, 76), (60, 50), (70, 36), (78, 28), (98, 24), (104, 40), (124, 43), (123, 51), (112, 57), (108, 58), (99, 58), (99, 62), (88, 66), (90, 76)]
TUFT = [(84, 24), (90, 6), (110, 0), (126, 8), (142, 14), (158, 20), (164, 40), (158, 46), (150, 48), (138, 42), (126, 40), (98, 36)]
CAPE = [(119, 40), (138, 42), (150, 47), (157, 44), (172, 50), (188, 64), (188, 86), (184, 112), (176, 132), (160, 146), (148, 160), (138, 172), (134, 178), (133, 190), (142, 198), (156, 189), (176, 191), (213, 180), (208, 190), (200, 201), (190, 208.6), (175, 214), (160, 216.6),
        (146, 215.4), (133, 211.6), (122.6, 204), (116.4, 194), (113.6, 182), (113.6, 168), (117.6, 155), (127, 144.6), (139, 133.6), (149, 123), (156, 111), (160, 97), (160, 82), (156, 68), (148, 57), (134, 51), (122, 45.6)]
FRONT = [(108, 56), (113, 57.4), (124, 61.6), (132, 71), (136.6, 84), (134.6, 97), (128, 107), (123, 115.4), (111, 126), (98, 137.4), (87, 148), (79.6, 159), (73, 166), (71.6, 176), (71.6, 192), (75, 208), (83, 222), (92, 256), (130, 256), (190, 256), (228, 226), (226, 186), (214, 178), (208, 189.6), (200, 201), (190, 208.6), (175, 214),
         (160, 216.6), (146, 215.4), (133, 211.6), (122.6, 204), (116.4, 194), (113.6, 182), (113.6, 168), (117.6, 155), (127, 144.6), (139, 133.6), (149, 123), (156, 111), (160.6, 97), (160.6, 82), (156.6, 68), (148, 56.6), (134, 50.6), (120, 42)]
VEIL = [(108, 58), (138, 60), (138, 100), (128, 112), (84, 150), (78, 170), (71.4, 170), (71.4, 132), (84, 116), (104, 98), (112, 80)]
EYE = [(87, 53), (95, 45.6), (103, 41.4), (111, 41), (110.4, 48), (104.6, 54.8), (97, 56)]

CAPE_AT = [MARK[k] for k in (3, 6, 9, 12, 15, 18, 22)]       # a che punto del tubo sta ogni osso del bordo libero
VEIL_AT = [MARK[k] for k in (3, 6, 8, 10, 12)]
HEM_AT = [float(np.interp(k, range(len(MARK)), MARK)) for k in (24, 26.5, 29, 32, 35)]      # il risvolto chiaro della spira dietro


def _edge(prefix, at, side):
    """Le ossa del bordo del mantello: fuori dal tubo, dal lato della pancia (-1) o del dorso (1)."""
    mid, top = TUBE.on(TUBE.mid, at), TUBE.on(TUBE.top, at)
    p = mid + (top - mid) * side * 2.0
    return [(f"{prefix}{k}", "body", tuple(np.round(a, 2)), tuple(np.round(b, 2))) for k, (a, b) in enumerate(zip(p, np.vstack([p[1:], 2 * p[-1] - p[-2]])))]


# Srotolato, dalla schiena alla coda il corpo e' un pezzo solo: si assottiglia piano e scurisce, e il mantello ci finisce sotto a punta.
SLIM = [(0, 21), (0.55, 22), (0.75, 17), (0.86, 12), (1, 7)]
ROPE = Rope(TUBE, MARK[15], 541, [(200, 21.8), (250, 22.4), (300, 22.8), (380, 20.4), (455, 16.2), (505, 12.4), (541, 8.8)], SLIM, squeeze=[(330, 500, 0.5)], tuck={"cape": (0, 0, 0, 0.2, 0.55, 0.95, 1.0), "hem": (1.0,) * 5})
# In corsa il mantello e' un pezzo suo, col bordo pulito; quello del disegno, e la falda sotto la gola, rientrano contro il collo.
MANTLE = Mantle(TUBE, 30, 278, [(30, 1), (34, 9), (42, 16), (58, 22), (90, 25), (130, 24), (170, 18), (210, 10), (250, 3.4), (278, 0.5)], {"cape": 0.5, "veil": 1.0})

WIND = {"gust": (132, 128), "hood": (128, 118)}      # il vento e la vela nel foglio dipinto
ASIDE = tuple(WIND) + tuple(ROPE.names) + tuple(MANTLE.names)
BONES = [("body", None, (146, 252), (146, 150))] + TUBE.rows() + _edge("cape", CAPE_AT, 1) + _edge("veil", VEIL_AT, -1) + _edge("hem", HEM_AT, -0.5) + [
    ("head", "body", (112, 50), (66, 50)),
    ("jaw", "head", (107, 56), (72, 62)),
    ("fan", "head", (104, 39), (146, 12)), ("horn", "head", (74, 36), (84, 4)),
    ("puff1", "head", (104, 34), (110, 6)), ("puff2", "head", (134, 40), (150, 20)), 
    ("far1", "head", (76, 70), (84, 88)), ("far2", "far1", (84, 88), (78, 106)), ("far3", "far2", (78, 106), (60, 104)),
    ("near1", "head", (104, 59), (117, 72)), ("near2", "near1", (117, 72), (121, 95)), ("near3", "near2", (121, 95), (146, 108)),
    ("u1", "head", (92, 59), (72, 62)), ("u2", "u1", (72, 62), (52, 66)),
    ("glow", "head", PEARL, (PEARL[0], PEARL[1] - 16)),
    *aside_bones(WIND), *ROPE.rows(), *MANTLE.rows(),
    ("lid", "head", (101, 42), (97, 56)),
]
LEGS = []
LOOSE = [("far1", 0.10, 180.0, 15.0), ("far2", 0.14, 130.0, 11.0), ("far3", 0.18, 100.0, 9.0), ("near1", 0.10, 180.0, 15.0), ("near2", 0.14, 130.0, 11.0), ("near3", 0.18, 100.0, 9.0),
         ("puff1", 0.10, 170.0, 12.0), ("puff2", 0.10, 170.0, 12.0), ("fan", 0.08, 220.0, 16.0), ("horn", 0.05, 240.0, 18.0)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    span = lambda name: [MARK[k] for k in CUT[name]]
    names = lambda name: [n for n, at, end in zip(TUBE.names, TUBE.at, np.append(TUBE.at[1:], TUBE.long)) if end > span(name)[0] - 1 and at < span(name)[1] + 1]
    front, back, tail = (new(n, names(n)) for n in ("front", "back", "tail"))
    back.bones = back.bones + [b[0] for b in BONES if b[0].startswith("hem")]
    capes, veils = [b[0] for b in BONES if b[0].startswith("cape")], [b[0] for b in BONES if b[0].startswith("veil")]
    cape, veil = new("cape", names("front") + capes), new("veil", names("front") + veils)
    head, jaw, pearl, fan, horn, tuft = new("head", ["head"]), new("jaw", ["jaw"]), new("pearl", ["head"]), new("fan", ["fan"]), new("horn", ["horn"]), new("tuft", ["puff1", "puff2"])
    near, far = new("near", ["near1", "near2", "near3"]), new("far", ["far1", "far2", "far3"])
    rest = new("rest", ["head"])
    lines = dark_lines(src, 0.34, 4.6)
    share(src, [(pearl, ellipse(*PEARL, 10.2, 10.2)), (near, WHISKER_NEAR), (far, WHISKER_FAR), (fan, FAN), (horn, HORN), (head, HEAD), (cape, CAPE), (tuft, TUFT), (front, FRONT), (veil, VEIL),
                (tail, [(0, 140), (80, 140), (80, 176), (92, 190), (92, 240), (0, 240)]), (back, [(76, 140), (240, 140), (240, 240), (76, 240)]), (rest, None)], lines, wide=3.6, even=0.5)
    m = MARK
    for part in (front, veil, cape):
        heal(part, [near], zone=[(98, 60), (150, 66), (150, 116), (112, 116)], src=src)
    heal(tuft, [fan, pearl, horn])
    heal(head, [fan, pearl], zone=[(74, 30), (120, 22), (126, 46), (96, 50), (78, 44)])
    neck = [(-1, SAND), (-0.1, SEA)]
    skin = [(-1, SEA), (-0.7, NAVY), (0.7, NIGHT)]
    front.under = TUBE.paint(0, m[4], [(0, neck)], block=BLOCK, line=2.4)
    # Sotto il baffo il collo continua, colla sua riga fra la pancia e il blu.
    patch = TUBE.paint(66, 100, [(66, [(-1.25, CREAM), (-0.22, (110, 74, 56)), (-0.12, BLUE)])], block=BLOCK, line=-99, wide=1.25)
    at, side = TUBE.where(66, 100, 1.25)[:2]
    low = np.nan_to_num(side - np.interp(np.nan_to_num(at), [66, 84, 100], [-1.08, -1.12, -1.0]), nan=-1.0)
    patch[(low < 0.13) & (patch[..., 3] > 0.5), :3] = (0.12, 0.08, 0.07)
    patch[..., 3] *= low > 0
    front.under = over(front.under, patch)
    # Fra il corpo e il mantello non si apre niente: sotto il bordo c'e' ancora mantello.
    strip = TUBE.paint(m[2], m[19], [(m[2], [(-2, SHADE)])], block=BLOCK, line=-99, wide=1.5)
    side = TUBE.where(m[2], m[19], 1.5)[1]
    strip[..., 3] *= np.nan_to_num(side) > 0.6
    front.under = over(strip, front.under)
    back.under = TUBE.paint(m[23], m[37], [(m[23], skin)], [(m[31], 0.0, 16, 6, SHADE), (m[33], -0.2, 9, 5, SHADE)], block=BLOCK, line=2.4)
    tail.under = TUBE.paint(m[31], m[36], [(m[31], skin)], block=BLOCK, line=2.4)
    veil.fill([(114, 62), (130, 66), (146, 78), (150, 98), (120, 146), (96, 172), (86, 182), (76, 174), (75, 160), (84, 128), (110, 100)], SHADE)
    veil.fill([(113, 70), (124, 66), (128, 90), (118, 104), (112, 96)], SHADE)
    veil.stroke(curve([(114, 60), (118, 70), (117, 84), (112, 94)]), 2.6)
    for part in (front, back, tail, veil):
        part.outlined = False
        crumbs(part)
    # Sotto la perla, le corna e i baffi la testa continua.
    head.fill([(74, 34), (86, 24), (104, 24), (112, 36), (112, 44), (76, 46)], BLUE)
    head.fill([(98, 52), (114, 48), (120, 52), (112, 59), (99, 62)], SEA)
    horn.fill([(66, 42), (70, 30), (80, 26), (84, 36), (78, 46)], BLUE)
    fan.fill([(98, 42), (104, 34), (114, 34), (114, 42)], BLUE)
    tuft.fill([(86, 20), (92, 10), (110, 5), (128, 14), (146, 22), (152, 40), (130, 46), (98, 40)], (222, 218, 212))
    jaw.fill([(114, 46), (92, 44), (76, 48), (70, 58), (73, 62.6), (88, 62.4), (112, 58)], CREAM)
    jaw.fill([(112, 44), (92, 43), (77, 47), (74.4, 56), (90, 58), (110, 54)], RED)
    jaw.fill([(110, 45), (92, 46), (84, 50), (92, 54), (108, 51)], WINE)
    tongue = new("show_tongue", ["u1", "u2"])
    tongue.fill([(94, 56), (76, 58), (58, 60), (46, 56), (52, 64), (44, 71), (60, 67), (76, 65), (94, 62)], INK)
    tongue.fill([(94, 57.4), (76, 59.6), (57, 62), (50, 59.6), (55, 64), (50, 67.6), (60, 65.2), (76, 63.4), (94, 60.6)], TONGUE)
    glow = new("show_glow", ["glow"])
    for r, tone in ((18, (120, 190, 240)), (15.4, (190, 226, 250)), (12, FOAM)):
        glow.fill(ellipse(*PEARL, r, r), tone)
    lid = new("lid", ["lid"])
    lid.fill(EYE, BLUE)
    lid.stroke(curve([(89, 53), (96, 53), (103, 51.4), (109, 48)]), 2.2)
    sail = hood(new("show_hood", ["hood"]), WIND["hood"], BLOCK, ((244, 246, 254), LILAC, SHADE), INK, (150, 150, 196))
    parts = [sail, tuft, tail, back, veil, front, cape, horn, jaw, tongue, far, head, lid, glow, pearl, fan, near, crescent(new("show_gust", ["gust"]), WIND["gust"], BLOCK)]
    rope = ROPE.paint(new("show_rope", ROPE.names), [
        (0, [(-1, SEA), (-0.5, BLUE), (0.62, SEA)]), (300, [(-1, SEA), (-0.5, BLUE), (0.6, SEA)]),
        (350, [(-1, SEA), (-0.3, (96, 148, 200)), (0.55, (70, 112, 164))]), (430, [(-1, NAVY), (-0.6, (58, 96, 148)), (0.5, (66, 82, 142))]), (505, [(-1, NIGHT), (-0.55, NAVY), (0.45, (66, 74, 134))]), (560, [(-1, NIGHT), (-0.5, (34, 62, 104)), (0.4, (62, 74, 138))])],
        [([(222, 0.36), (230, 0.1), (239, 0.2), (243, 0.62), (252, 0.66), (256, 0.24), (268, 0.1), (277, -0.2), (290, -0.1)], [1.4, 3, 5, 4, 5, 4, 5, 4, 1.4], FOAM), ([(306, 0.5), (314, 0.2), (326, 0.26), (334, 0.6), (346, 0.4), (354, 0.0), (376, 0.1)], [1.4, 4, 4.6, 4, 4.6, 4, 1.4], (214, 220, 244)),
         ([(400, 0.40), (412, 0.0), (430, 0.06), (440, 0.44), (456, 0.2), (474, -0.1)], [1.4, 3.6, 4, 4, 3.4, 1.4], (142, 146, 200)), ([(488, 0.26), (500, -0.1), (510, 0.16)], [2, 3.4, 2], (92, 104, 164))], block=BLOCK, ink=INK, ends=(0, 6.0),
        belly=([(200, 0.04), (225, -0.08), (262, -0.36), (300, -0.68), (345, -0.92), (360, -1.1)], (236, 210, 166), (213, 177, 131), (84, 58, 44)))
    parts.insert([p.name for p in parts].index("cape") + 1, rope)
    parts.insert(parts.index(rope), MANTLE.paint(new("show_mantle", MANTLE.names), [(0, SHADE), (0.2, (196, 198, 228)), (0.45, LILAC), (0.8, (228, 232, 248))], (42, FOAM), block=BLOCK, ink=INK))
    parts.insert(parts.index(veil), throat(new("throat", names("front")), front))
    rig_dots.sweep(src, parts)
    return parts


def throat(part, front):
    """La riga nera della gola: segue il bordo vero della pancia e si muove con lui. Da fermo sta tutta dietro la falda; quando in corsa la falda
    rientra e' il contorno del collo."""
    start, end = 38.0, 158.0
    at, down = np.arange(start, end, 1.0), np.arange(-0.6, -1.45, -0.02)
    mid, top = TUBE.on(TUBE.mid, at), TUBE.on(TUBE.top, at)
    inside = np.stack([front.real[tuple(((mid + (top - mid) * v)[:, ::-1] * RES).astype(int).T)][:, 3] > 0.5 for v in down])
    edge = np.where(inside.any(0), down[len(down) - 1 - inside[::-1].argmax(0)], np.nan)
    edge[(at > 66) & (at < 90)] = np.nan      # qui passa il baffo
    good = ~np.isnan(edge)
    edge = np.interp(at, at[good], edge[good])
    bell = np.hanning(13)[1:-1]
    edge = np.convolve(np.pad(edge, 5, "edge"), bell / bell.sum(), "valid")
    s, v = TUBE.where(start, end, 1.5)
    s, v = np.nan_to_num(s), np.nan_to_num(v, nan=9.0)
    wide = np.interp(s, [start, start + 8, end - 12, end], [0.0, 2.0, 2.0, 0.0]) / np.interp(s, TUBE.s, TUBE.half)
    part.under = np.zeros((*s.shape, 4), np.float32)
    part.under[(v < -0.7) & (v > np.interp(s, at, edge) - wide)] = (0.03, 0.02, 0.03, 1.0)
    part.img = None
    part.outlined = False
    return part


def _rim(w, part, side, prefix, at):
    """Il mantello: attaccato al tubo dove comincia, libero sul bordo."""
    s, v = TUBE.across(w.x, w.y, MARK[0], MARK[25])
    share_of = TUBE.share(s)
    free = np.clip((v * side - (0.96 if side > 0 else 0.5)) / 0.36, 0, 1)
    for name, value in zip(TUBE.names, share_of.T):
        w.put(name, value * (1 - free))
    at = np.asarray(at)
    k = np.clip(np.searchsorted(at, s, side="right") - 1, 0, len(at) - 2)
    u = np.clip((s - at[k]) / (at[k + 1] - at[k]), 0, 1)
    for i in range(len(at)):
        w.put(f"{prefix}{i}", free * (np.where(k == i, 1 - u, 0) + np.where(k + 1 == i, u, 0)))


def weigh(part, w):
    if part.name in CUT or part.name == "throat":
        a, b = [MARK[k] for k in CUT.get(part.name, CUT["front"])]
        at = TUBE.follow(w.x, w.y, a, b, wide=1.6 if part.name == "back" else 1.25)
        if part.name == "tail":      # il ricciolo e' un pezzo solo: gira tutto con l'osso da cui parte
            stiff = np.clip((184 - w.y) / 12, 0, 1) * (w.x < 76)
            at *= 1 - stiff[:, None]
            at[:, 24] += stiff
        if part.name == "back":
            s, v = TUBE.across(w.x, w.y, MARK[23], MARK[37])
            free = np.clip((-v - 0.9) / 0.16, 0, 1)
            at *= 1 - free[:, None]
            for i in range(len(HEM_AT)):
                w.put(f"hem{i}", free * np.interp(s, HEM_AT, np.arange(len(HEM_AT)) == i))
        for name, value in zip(TUBE.names, at.T):
            w.put(name, value)
    elif part.name == "show_rope":
        ROPE.weigh(w)
    elif part.name == "show_mantle":
        MANTLE.weigh(w)
    elif part.name == "cape":
        _rim(w, part, 1, "cape", CAPE_AT)
    elif part.name == "veil":
        _rim(w, part, -1, "veil", VEIL_AT)
    else:
        w.chain(part.bones, 4.0)


ROLES = {**rig_moves.ROLES}


def clips():
    import rig_serpent_cobra
    return rig_serpent_cobra.clips(TUBE, BONES, dict(cape=CAPE_AT, veil=VEIL_AT, hem=HEM_AT), ROPE, SLIM, MANTLE)
