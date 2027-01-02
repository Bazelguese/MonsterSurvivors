"""Ricetta del serpente delle correnti, stadio 3: il ciclone. Non tocca terra: nuota nell'aria. Il corpo e' un tubo come nei due piccoli
(davanti, dietro, coda), e addosso gli viaggiano sette nuvole: ognuna sta su un punto del tubo e lo segue un attimo dopo. La criniera ha una
ciocca sopra il collo e le altre dietro. Si sforna con python3 tools/rig_bake.py serpente_3."""

import numpy as np

import rig_dots
import rig_moves
from rig_core import Part, aside_bones, curve, ellipse, near_to, poly_mask
from rig_serpent import Rope, Tube, crumbs, swirl, dark_lines, heal, share
from rig_serpent_wind import tornado

NAME = "serpente_3"
PICTURE = "serpente_3"
BLOCK = 1.34
INK = (4, 3, 4)
FLOATS = True
CRUMBS = 14      # i pezzetti staccati piu' piccoli di tanto spariscono

# Il tubo: (pancia, dorso), dalla nuca alla punta della coda.
SECTIONS = [
    ((131, 73), (142, 50)), ((140, 73), (158, 57)), ((147, 77), (173, 64)), ((149.6, 85), (182, 76)), ((150, 93), (184, 87)), ((147.6, 101), (184, 98)), ((142.6, 108), (181, 110)),
    ((135, 114.4), (175, 121)), ((126, 120), (166, 131.6)), ((116, 126.4), (156, 141.6)), ((106, 134), (146, 151)), ((95, 142.6), (135, 159.6)), ((84, 152), (123, 167)), ((74, 162), (114, 176)),
    ((66, 173.6), (109, 187)), ((60.6, 187), (108, 197)), ((59.6, 201), (111, 204)), ((63, 214), (116, 208)), ((71, 226), (122.6, 210)), ((82, 236), (129, 211)), ((95, 242), (135, 211)),
    ((110, 245), (140, 210)), ((126, 245.6), (145, 208)), ((141, 243), (148, 205.6)), ((154, 238), (150, 203)), ((165, 230), (152, 200.6)), ((174, 219), (153, 199)), ((180, 207), (154, 198)), ((183, 195), (154, 197)),
    ((180, 183), (152.6, 197.4)), ((170, 174.6), (149, 199)), ((156, 172), (143, 202)), ((142, 175), (134, 205)), ((127, 182), (125, 208)), ((112, 189), (114, 211)), ((98, 193), (101, 214)), ((84, 195), (86, 217)),
    ((70, 194), (71, 215.6)), ((58, 188), (57, 209)), ((50, 180), (45, 198)), ((45, 171), (37, 185)), ((42.4, 160), (30.6, 169)), ((43, 150), (29.6, 152)), ((47, 141), (35, 138)), ((53, 135), (45, 129)),
    ((60, 133.4), (58, 125.6)), ((66, 136), (70, 130)), ((67.4, 141), (75, 140)), ((65, 145), (73, 149)), ((61, 146), (65, 154)), ((58, 144), (55, 150)),
]
CUT = {"front": (0, 28), "back": (26, 38), "tail": (34, 50)}
TUBE = Tube(SECTIONS, bones=36)
MARK = TUBE.marks
CURL = int(np.searchsorted(TUBE.at, MARK[42]))

BLUE, SEA, NAVY, NIGHT, DEEP = (76, 136, 198), (58, 106, 164), (38, 68, 112), (30, 46, 72), (22, 32, 50)
CREAM, SAND, BARK = (238, 230, 186), (166, 148, 134), (98, 84, 80)
SNOW, MIST, LILAC, SHADE = (244, 244, 248), (196, 204, 234), (152, 162, 210), (118, 118, 170)
RED, WINE, TONGUE = (140, 44, 56), (66, 18, 30), (228, 98, 92)

PEARL = (110.6, 52.8)
NEAR = [(104, 73), (112, 73), (119, 79), (126, 90), (133, 98), (142, 104), (146.4, 107), (142, 112), (132, 111.4), (121, 104), (114, 94), (109, 84), (104, 80)]
FAR = [(92, 74), (92.4, 80), (90.6, 84), (91, 90), (88, 98), (84, 104), (78, 106), (74, 102), (76, 96), (80, 94), (82, 84), (86, 77)]
HORN = [(124, 47), (131, 40), (139, 27), (149, 12), (154, 3), (159, 1), (163, 6), (158, 15), (149, 30), (141, 44), (134, 53), (127, 52)]
HORN_FAR = [(106, 48), (107, 34), (111, 20), (116, 8), (120, 1), (126, 0.6), (130, 6), (128.6, 14), (123, 15.6), (120, 13), (117, 18), (114.6, 28), (113.6, 47)]
EAR = [(127.4, 60), (134, 54), (146, 47), (158, 43), (160.6, 46), (154, 52), (152, 55), (154.6, 57), (154, 59.6), (150, 61), (148.6, 65), (148.6, 70), (144, 72), (142, 76), (144, 81), (138, 81), (132, 77), (129, 72), (130, 66)]
JAW = [(107, 80.4), (112, 77.6), (119, 74.6), (125, 71.6), (131, 71), (133, 77), (124, 82), (112, 85), (107, 84)]
HEAD = [(88, 88), (89, 72), (96, 62), (97, 50), (100, 31), (108, 31), (109, 47), (124, 47), (136, 53), (128, 60), (130.6, 66), (130, 72), (132, 78), (122, 82), (110, 85), (107, 93), (98, 93), (91, 90)]
CREST = [(113.6, 48), (114.6, 28), (118, 14), (122, 12), (123, 15), (131, 12), (142, 6), (148, 3), (152, 7), (153, 11), (160, 8), (170, 9), (175, 15), (175, 20), (182, 21), (192, 21), (201, 30), (201, 35), (195, 41), (183, 42), (176, 47), (170, 49), (162, 45.6), (158.6, 41.6), (150, 39.6), (139, 41), (128, 47)]
MANE = [(130, 62), (134, 50), (140, 41), (150, 39.6), (158.6, 41.6), (162, 45.6), (170, 49), (176, 47), (183, 42), (192, 37), (204, 41), (212, 54), (212, 60), (216, 60), (218, 57), (213, 53), (213, 47), (221, 47), (229, 58), (227, 70), (217, 77), (206, 69.4), (198, 63), (189, 59), (184, 63), (180, 68), (163, 69.4), (147, 66.4)]
LOCKS = [(180, 68), (184, 62), (189, 58), (198, 62), (206, 69), (217, 76), (221, 80), (221, 92), (218, 108), (209, 107.4), (206, 110), (210, 116), (203, 123), (195, 120), (195, 128), (188, 137), (185, 145), (176, 145), (174, 148), (168, 155), (152, 157), (148, 150), (160, 140), (166, 130), (176, 118), (182, 104), (183, 92), (182, 76)]
FRONT = [(138, 74), (147, 66), (163, 69), (178, 67.5), (184, 76), (186, 92), (184, 106), (177, 121), (167, 133), (157, 143), (148, 153), (136, 162), (122, 169), (114, 178), (111, 190), (108, 200), (112, 207.5), (125, 211), (140, 211.6), (147, 205), (150, 197), (157, 188.5), (163, 186), (170, 188), (186, 190), (186, 200),
         (181, 214), (167, 233), (158, 242), (140, 247), (100, 247), (92, 244), (80, 238), (66, 226), (58, 211), (57, 196), (59, 184), (68, 166), (84, 149), (97, 138), (116, 123), (133, 111), (143, 103), (147, 92), (145, 80)]
CLOUDS = {
    "puffA": [(119, 148), (120, 140), (126, 132), (133, 123), (141, 120.4), (150, 122), (158, 121.4), (164, 126), (165, 134), (160, 141), (158, 149), (153, 152), (151, 154), (152, 162), (143, 168), (130, 169), (124, 166), (116.6, 161), (120, 156.6), (122, 155)],
    "puffB": [(74, 204), (75, 192), (80, 185), (90, 181.6), (96, 182), (101, 185.4), (108, 185.6), (112.6, 193), (114, 200), (122, 206.6), (110, 209), (104, 213.8), (92, 212.8), (82, 213.4), (75, 209)],
    "puffC": [(99, 235), (103, 229), (108, 223), (115, 220.4), (122, 221.6), (126, 225.6), (133, 224.6), (140, 228), (143, 233), (152, 233), (158, 229), (163, 227), (165, 232), (158, 244), (146, 251), (138, 256), (122, 256), (106, 256), (97, 247), (98, 240)],
    "puffR": [(136, 184), (130, 184.4), (131, 180), (138, 175), (138, 169), (150, 164), (159, 164), (167, 170), (175, 173), (180, 184), (187, 190), (187, 200), (181, 210), (170, 213), (163, 217.6), (156, 217.6), (161, 211), (161, 204), (158, 196), (157, 189), (150, 186.6)],
}
BEHIND = {
    "backA": [(90, 147), (90, 106), (129, 106), (133, 116), (134, 122), (116, 130)],
    "backB": [(74, 160), (60, 160), (46, 174), (48, 190), (54, 199), (61, 206), (70, 190), (76, 164)],
    "backC": [(70, 211), (62, 210.6), (54, 214), (54, 228), (62, 245), (90, 246), (98, 244), (80, 226)],
}
EYE = [(108.6, 68.6), (114, 63), (121, 59.4), (128.4, 57.6), (126, 66), (119, 70.4), (112, 70.6)]
EYE_FAR = [(96.6, 60), (101.6, 61), (101.6, 68), (97, 69)]

PUFFS = {"puffA": (142, 142), "puffB": (94, 199), "puffC": (126, 238), "puffR": (165, 192), "backA": (114, 129), "backB": (60, 184), "backC": (72, 228)}
# Srotolato, il corpo dopo l'ultima nuvola davanti e' un pezzo solo fino al ricciolo: blu coi riccioli, poi sempre piu' notte.
SLIM = [(0, 15), (0.3, 19), (0.5, 20), (0.62, 16), (0.75, 13), (0.88, 9), (1, 5)]
ROPE = Rope(TUBE, MARK[20], 470, [(230, 17.6), (268, 19.8), (342, 16.6), (413, 12.8), (470, 8.8)], SLIM, y0=228.0)
WIND = {"gust": (128, 128)}
ASIDE = tuple(WIND) + tuple(ROPE.names)
BONES = [("body", None, (120, 250), (120, 140))] + TUBE.rows() + [(n, "body", p, (p[0], p[1] - 12)) for n, p in PUFFS.items()] + [
    ("head", "body", (136, 62), (94, 76)),
    ("jaw", "head", (127, 72), (98, 82)),
    ("pearl", "head", PEARL, (PEARL[0], PEARL[1] - 6)), ("glow", "pearl", PEARL, (PEARL[0], PEARL[1] - 12)),
    ("ear", "head", (130, 64), (156, 52)), ("horn", "head", (129, 48), (158, 4)), ("hornf", "head", (110, 45), (124, 3)),
    ("crest1", "head", (124, 46), (144, 8)), ("crest2", "crest1", (150, 40), (196, 30)),
    ("mane1", "head", (146, 54), (176, 54)), ("mane2", "mane1", (176, 54), (202, 60)), ("mane3", "mane2", (202, 60), (222, 58)),
    ("lock1", "head", (172, 60), (196, 78)), ("lock2", "lock1", (196, 78), (192, 104)), ("lock3", "lock2", (192, 104), (180, 142)), ("lockr", "lock1", (206, 80), (213, 104)),
    ("far1", "head", (91, 76), (85, 86)), ("far2", "far1", (85, 86), (84, 95)), ("far3", "far2", (84, 95), (77, 102)),
    ("near1", "head", (106, 77), (118, 87)), ("near2", "near1", (118, 87), (128, 100)), ("near3", "near2", (128, 100), (143, 108)),
    ("u1", "head", (114, 79), (98, 82)), ("u2", "u1", (98, 82), (80, 86)),
    *aside_bones(WIND), *ROPE.rows(),
    ("lid", "head", (120, 58), (114, 70)), ("lidf", "head", (99, 60), (99, 69)),
]
LEGS = []
LOOSE = [("far1", 0.10, 180.0, 15.0), ("far2", 0.14, 130.0, 11.0), ("far3", 0.18, 100.0, 9.0), ("near1", 0.10, 180.0, 15.0), ("near2", 0.14, 130.0, 11.0), ("near3", 0.18, 100.0, 9.0),
         ("mane1", 0.08, 170.0, 13.0), ("mane2", 0.12, 130.0, 11.0), ("mane3", 0.18, 100.0, 9.0), ("lock1", 0.08, 160.0, 13.0), ("lock2", 0.12, 120.0, 11.0), ("lock3", 0.18, 95.0, 9.0), ("lockr", 0.14, 110.0, 10.0),
         ("ear", 0.08, 220.0, 16.0), ("crest2", 0.07, 220.0, 16.0)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    span = lambda name: [MARK[k] for k in CUT[name]]
    names = lambda name: [n for n, at, end in zip(TUBE.names, TUBE.at, np.append(TUBE.at[1:], TUBE.long)) if end > span(name)[0] - 1 and at < span(name)[1] + 1]
    front, back, tail = (new(n, names(n)) for n in ("front", "back", "tail"))
    puffs = {n: new(n, [n]) for n in PUFFS}
    head, jaw, pearl, ear, horn, hornf = new("head", ["head"]), new("jaw", ["jaw"]), new("pearl", ["pearl"]), new("ear", ["ear"]), new("horn", ["horn"]), new("hornf", ["hornf"])
    crest, mane, locks = new("crest", ["crest1", "crest2"]), new("mane", ["mane1", "mane2", "mane3"]), new("locks", ["lock1", "lock2", "lock3", "lockr"])
    near, far = new("near", ["near1", "near2", "near3"]), new("far", ["far1", "far2", "far3"])
    rest = new("rest", ["head"])
    lines = dark_lines(src, 0.4, 4.6, [[(20, 120), (80, 120), (80, 216), (20, 216)], [(108, 176), (160, 176), (160, 212), (108, 212)]])
    share(src, [(pearl, ellipse(*PEARL, 7.2, 7.0)), (near, NEAR), (far, FAR), (horn, HORN), (ear, EAR), (jaw, JAW), (head, HEAD), (hornf, HORN_FAR), (crest, CREST)]
          + [(puffs[n], shape) for n, shape in CLOUDS.items()] + [(mane, MANE), (front, FRONT), (locks, LOCKS)] + [(puffs[n], shape) for n, shape in BEHIND.items()]
          + [(tail, [(0, 100), (84, 100), (84, 160), (70, 218), (0, 218)]), (back, [(104, 160), (190, 160), (190, 216), (104, 216)]), (rest, None)], lines, wide=3.6, even=0.5)
    m = MARK
    # Le schegge di pelle rimaste sull'orlo delle nuvole tornano al corpo; quelle di nuvola fuori dal tubo, alle nuvole dietro.
    for n in CLOUDS:
        r, b, mine = puffs[n].real[..., 0], puffs[n].real[..., 2], puffs[n].real[..., 3] > 0.5
        skin = mine & near_to(~mine, 4.0) & ((r - b > 0.05) | (b - r > 0.27))
        front.take_mask(src, skin)
        puffs[n].real[skin, 3] = 0.0
    hull = TUBE.hull(0, m[24], 0.85) | (front.real[..., :3].max(-1) < 0.26) & TUBE.hull(0, m[24], 1.05) | (front.real[..., 2] - front.real[..., 0] < 0.05) & (front.real[..., :3].max(-1) > 0.26) & TUBE.hull(0, m[24], 0.99)
    for piece, zone in ((puffs["backA"], [(95, 104), (138, 104), (138, 128), (106, 136), (95, 140)]), (puffs["backB"], [(40, 160), (76, 160), (68, 206), (40, 206)]), (puffs["backC"], [(50, 211), (74, 211), (104, 246), (50, 246)]), (locks, [(176, 66), (200, 66), (200, 150), (150, 158), (158, 138)])):
        loose = (front.real[..., 3] > 0.5) & ~hull & (poly_mask(zone) > 0.5)
        piece.take_mask(src, loose)
        front.real[loose, 3] = 0.0
    blue = (locks.real[..., 3] > 0.5) & (locks.real[..., 2] - locks.real[..., 0] > 0.27) & (poly_mask([(156, 104), (190, 90), (186, 124), (160, 146), (146, 146)]) > 0.5)
    front.take_mask(src, blue)
    locks.real[blue, 3] = 0.0
    # La coda che spunta da sotto la nuvola e' della coda.
    dark = puffs["backB"].real.copy()
    mine = (dark[..., 3] > 0.5) & (dark[..., :3].max(-1) < 0.36) & (poly_mask([(40, 174), (50, 181), (52, 192), (58, 199), (62, 203), (62, 212), (40, 212)]) > 0.5)
    tail.take_mask(src, mine)
    puffs["backB"].real[mine, 3] = 0.0
    dusk = [(-1, BARK), (0.05, NAVY)]
    day = [(-1, CREAM), (-0.2, SAND), (0.0, BLUE), (0.84, NAVY)]
    low = [(-1, BARK), (-0.42, BLUE), (0.9, NAVY)]
    turn = [(-1, NAVY), (-0.55, BLUE), (0.9, SEA)]
    plates = [(at, -0.6, 0.9, 15, SAND) for at in np.arange(m[5], m[18], 17.5)]
    front.under = TUBE.paint(0, m[28], [(0, dusk), (m[3], day), (m[16], day), (m[19], low), (m[22], turn)], plates, block=BLOCK, line=4.6, wide=0.98)
    back.under = TUBE.paint(m[25], m[38], [(m[25], [(-1, NAVY)]), (m[32], [(-1, NAVY)]), (m[36], [(-1, NIGHT)])], block=BLOCK, line=2.6)
    tail.under = TUBE.paint(m[34], m[40], [(m[34], [(-1, NIGHT)])], block=BLOCK, line=2.6)
    # Le nuvole dietro sono intere anche dove il corpo le copre: quando si srotola si vedono tutte.
    for n, lobes in (("backA", [(110, 133, 9), (121, 127, 11), (132, 133, 9), (120, 139, 11)]), ("backB", [(66, 180, 8), (76, 174, 8), (68, 193, 8), (79, 186, 11)]), ("backC", [(70, 219, 9), (82, 219, 10), (78, 230, 9), (92, 229, 9)])):
        for grow, tone, off in ((2.6, INK, 0), (0, SHADE, 0), (-1.4, LILAC, 1.4), (-4.6, MIST, 3.2)):
            for x, y, r in lobes:
                puffs[n].fill(ellipse(x - off, y - off, r + grow, r + grow), tone)
    locks.fill([(164, 54), (190, 60), (206, 70), (214, 84), (198, 100), (186, 116), (176, 134), (164, 148), (168, 134), (174, 112), (176, 92), (170, 74)], SHADE)
    locks.fill([(168, 58), (190, 60), (202, 72), (192, 82), (184, 104), (180, 116), (182, 96), (178, 78)], LILAC)
    mane.fill([(120, 56), (132, 38), (150, 30), (176, 36), (190, 46), (176, 60), (150, 65), (130, 66)], LILAC)
    crest.fill([(117, 47), (121, 20), (146, 8), (158, 14), (152, 40), (130, 49)], (150, 190, 222))
    for part in (front, back, tail, locks, mane, *puffs.values()):
        part.outlined = False
    for part in (front, back, tail, locks, mane):
        crumbs(part)
    head.fill([(99, 46), (112, 44), (136, 48), (142, 62), (133, 74), (112, 80), (94, 81), (98, 62)], BLUE)
    heal(head, [near, far, pearl], zone=[(96, 44), (122, 44), (122, 82), (90, 82)])
    heal(crest, [horn])
    hornf.fill([(105, 47), (108.6, 33), (113, 18), (119, 3), (126, 2), (127, 8), (122, 20), (118, 34), (116, 47)], INK)
    hornf.fill([(108, 45), (111, 33), (115.4, 19), (121, 6), (124, 6), (119.6, 19), (115.6, 34), (113.6, 45)], (232, 206, 162))
    jaw.fill([(96, 78), (112, 74), (128, 69), (134, 74), (124, 82), (110, 85.6), (97, 85)], NAVY)
    jaw.fill([(98, 77), (113, 73), (128, 69), (122, 78), (109, 82), (98, 82.4)], RED)
    jaw.fill([(108, 76), (124, 71), (119, 77), (109, 80)], WINE)
    tongue = new("show_tongue", ["u1", "u2"])
    tongue.fill([(118, 76), (100, 79), (86, 82), (74, 79), (80, 86), (74, 92), (88, 88.6), (102, 85.4), (118, 82)], INK)
    tongue.fill([(118, 77.6), (100, 80.6), (85, 84), (78, 82), (83, 86), (78.6, 89.4), (88, 87), (102, 83.8), (118, 80.4)], TONGUE)
    pearl.fill(ellipse(*PEARL, 7.8, 7.6), INK)
    glow = new("show_glow", ["glow"])
    for r, tone in ((15, (120, 190, 240)), (12.6, (196, 226, 250)), (9.6, (250, 252, 254))):
        glow.fill(ellipse(*PEARL, r, r), tone)
    lid, lidf = new("lid", ["lid"]), new("lidf", ["lidf"])
    lid.fill(EYE, BLUE)
    lid.stroke(curve([(110, 69), (116, 67.6), (122, 64.4), (127.6, 60)]), 2.4)
    lidf.fill(EYE_FAR, BLUE)
    lidf.stroke(curve([(98, 62), (99.6, 65), (99, 68)]), 2.0)
    P = puffs
    parts = [P["backC"], tail, P["backB"], P["backA"], back, locks, front, P["puffR"], P["puffC"], P["puffB"], P["puffA"], mane, hornf, crest, jaw, tongue, far, head, lidf, lid, ear, horn, glow, pearl, near, tornado(new("show_gust", ["gust"]), WIND["gust"], BLOCK)]
    violet, dusky = (112, 98, 184), (74, 70, 138)
    rope = ROPE.paint(new("show_rope", ROPE.names), [
        (0, [(-1, BARK), (-0.62, SEA), (-0.36, BLUE), (0.72, SEA)]), (262, [(-1, NAVY), (-0.6, SEA), (-0.3, BLUE), (0.7, SEA)]), (310, [(-1, NAVY), (-0.4, SEA), (0.56, (62, 88, 156))]), (360, [(-1, NIGHT), (-0.5, NAVY), (0.5, dusky)]),
        (410, [(-1, DEEP), (-0.5, NIGHT), (0.44, dusky)]), (480, [(-1, DEEP), (-0.5, NIGHT), (0.36, violet)])],
        [swirl(244, 0.1, 9, (238, 242, 250)), swirl(272, 0.1, 9, (206, 216, 242), -1), swirl(302, 0.05, 8, (160, 176, 220)), swirl(330, 0.05, 7, (122, 140, 196), -1), swirl(357, 0.0, 6, (98, 114, 172)), swirl(382, 0.0, 5, (80, 94, 152), -1),
         *[([(at, -0.5), (at + 5, -0.05), (at + 2, 0.4)], [1.4, 2.4, 1.4], (70, 84, 140)) for at in (402, 417, 432, 446)]], block=BLOCK, ink=INK, ends=(0, 5.0))
    parts.insert([p.name for p in parts].index(front.name), rope)
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    if part.name in CUT:
        a, b = [MARK[k] for k in CUT[part.name]]
        at = TUBE.follow(w.x, w.y, a, b)
        if part.name == "tail":      # il ricciolo e' un pezzo solo: gira tutto con l'osso da cui parte
            stiff = np.clip((152 - w.y) / 10, 0, 1) * (w.x < 82)
            at *= 1 - stiff[:, None]
            at[:, CURL] += stiff
        for name, value in zip(TUBE.names, at.T):
            w.put(name, value)
    elif part.name == "show_rope":
        ROPE.weigh(w)
    elif part.name == "crest":
        u = np.clip((w.x - 138) / 26, 0, 1)
        w.put("crest1", 1 - u).put("crest2", u)
    else:
        w.chain(part.bones, 4.0)


ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite


def clips():
    import rig_serpent_cyclone
    return rig_serpent_cyclone.clips(TUBE, BONES, PUFFS, CURL, ROPE, SLIM)
