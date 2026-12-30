"""Ricetta del geco elettrostatico, stadio 1: il gechino seduto, tondo, con la bocca aperta, la manina alzata verso di noi e il ricciolone
della coda. Si sforna con python3 tools/rig_bake.py geco_1."""

import numpy as np

import rig_core
import rig_cut
import rig_dots
import rig_gecko
import rig_gecko_mime
import rig_gecko_sticky
import rig_moves
from rig_core import aside_bones, RES, Part, ellipse, grid, near_to, poly_mask, smooth_shape, step
from rig_gecko import Arm, Gecko, Tail, limb
from rig_wasp import Small, joint

NAME = "geco_1"
PICTURE = "geco_1"
BLOCK = 2.4
INK = (6, 4, 6)
ROLES = rig_moves.ROLES
YELLOW, GOLD, DARK, SLATE, CREAM, BEIGE, PINK = (243, 218, 36), (198, 155, 36), (112, 78, 24), (74, 73, 78), (242, 228, 212), (203, 179, 163), (214, 134, 120)

TAIL = Tail([(166, 190), (192, 162), (209, 134), (219, 106), (221, 78), (215, 52), (201, 31), (181, 18), (161, 18), (146, 29), (141, 44), (148, 58), (161, 63), (171, 54), (167, 45)], (28, 28, 26, 23, 19, 16, 12, 9, 6),
            [("tail_a", 0.0, 0.60), ("tail_b", 0.60, 0.86), ("tail_c", 0.86, 1.0)], curl=6, soft=2.4)
CORNER, SIZES = (128, 110), {"zap": 0.8, "clap": 0.7, "mark": 0.8, "slam": 0.7}      # le scariche si dipingono grandi, e i loro punti da fermi stanno fuori dal foglio
ASIDE = tuple(SIZES)
SHOULDER, ELBOW = (112, 151), (126, 183)       # la spalla sta sotto la guancia, dove nel disegno la copre la mano
BONES = [
    ("body", None, (124, 226), (120, 196)),
    ("chest", "body", (122, 198), (106, 160)),
    ("head", "chest", (112, 134), (62, 96)),
    ("jaw", "head", (84, 128), (24, 134)),
    ("tongue1", "head", (58, 131), (40, 131)), ("tongue2", "tongue1", (40, 131), (22, 130)), ("tongue3", "tongue2", (22, 130), (6, 128)),
    ("pupil", "head", (92, 106), (92, 112)),
    ("lid_near", "head", (90.5, 90.4), (90.5, 121)), ("lid_far", "head", (22, 84.4), (22, 104.6)),
    *TAIL.bones(),
    ("drawn", "chest", (126, 184), (136, 162)), ("arm", "chest", SHOULDER, ELBOW), ("fore", "arm", ELBOW, (136, 162)), ("hand", "fore", (136, 162), (136, 150)),
    ("disc", "hand", (136, 163), (136, 151)),
    ("nt", "hand", (121, 158), (102, 150)), ("n1", "hand", (134, 149), (134, 119)), ("n2", "hand", (152, 150), (165, 131)), ("n3", "hand", (153, 164), (180, 163)),
    ("arc_a", "hand", (136, 163), (136, 140)), ("arc_b", "hand", (136, 163), (136, 140)), ("arc_c", "hand", (136, 163), (136, 140)),
    ("armf", "chest", (64, 182), (46, 192)), ("handf", "armf", (46, 192), (32, 200)),
    ("f1", "handf", (36, 186), (18, 183)), ("f2", "handf", (38, 196), (18, 204)), ("f3", "handf", (45, 200), (45, 221)),
    ("hn1", "body", (164, 190), (152, 212)), ("hn2", "hn1", (152, 212), (162, 232)), ("hn3", "hn2", (162, 232), (146, 246)),
    ("hf1", "body", (104, 206), (80, 216)), ("hf2", "hf1", (80, 216), (92, 231)), ("hf3", "hf2", (92, 231), (64, 236)),
    *aside_bones({n: CORNER for n in SIZES}),
]
LEGS = rig_gecko.way_of(BONES, [("hn1", "hn2", "hn3"), ("hf1", "hf2", "hf3")])
LOOSE = [("tail12", 0.05, 150.0, 5.0)]

# La pelle di ognuno; la riga nera se la dividono da soli (rig_cut).
HEAD = [(8, 104), (12, 98), (12, 86), (22, 78), (28, 78), (36, 66), (54, 68), (84, 74), (104, 76), (114, 88), (119, 100), (122, 116), (123, 130), (126, 146), (118, 143), (104, 136.4), (97, 134), (91, 127.6), (85, 126), (62, 123), (50, 119.5), (41, 113), (28, 111.6), (19, 118), (8, 118)]
HIND = [(139, 183), (150, 177.4), (180, 177.4), (178.4, 184), (178.4, 206), (178, 214), (186, 226), (188, 240), (182, 252), (150, 256), (124, 246), (127, 236), (139, 228), (138, 220), (134, 212), (134, 190)]
HIND_FAR = [(62, 197), (66, 198), (70, 206), (80, 216), (92, 224), (104, 227.6), (118, 228), (116, 236), (100, 244), (66, 250), (50, 242), (54, 224), (68, 224), (60, 214)]
ARM_FAR = [(48, 168), (54, 176), (62, 184), (70, 195), (66, 198), (56, 204), (56, 224), (34, 224), (34, 210), (10, 212), (10, 172), (38, 176)]
ARM = [(140, 197), (126, 196), (120, 187), (113, 181), (110, 176), (118, 174), (128, 176.6), (142, 180.6), (139, 190)]
TAIL_SKIN = [(160, 116), (176, 100), (188, 84), (120, 82), (120, 0), (256, 0), (256, 206), (178.6, 206), (178.6, 182), (180, 176), (178, 152), (172, 151), (174, 130)]
THUMB = [(94, 148), (102, 141), (106, 137.6), (118, 143), (121.4, 150), (121.4, 164), (113, 166), (104, 167.6), (94, 160)]
FINGER1 = [(121, 118), (130, 113), (140, 113), (148.4, 122), (148.4, 142), (143, 149.4), (126, 151), (121.4, 143)]
FINGER2 = [(148.4, 128), (151, 120), (163, 118), (170, 122), (174.6, 130), (174.6, 151), (164, 152), (160, 154.4), (148.4, 153)]
FINGER3 = [(157, 156), (163, 151.4), (178, 150), (184, 158), (184, 172), (176, 177.6), (150, 177.6), (147, 172), (157, 166)]
PALM = [(116, 151), (150, 149), (158, 158), (156, 168), (148, 179), (141, 181.4), (118, 174.6), (108, 172), (104, 166), (116, 163)]
SPARK_A = [[(136, 100), (160, 100), (160, 118), (150, 118), (143, 112), (142, 122.4), (136, 122.4)], [(110, 158), (121, 158), (121, 194), (100, 194), (100, 184), (110, 172)], [(177, 153), (190, 153), (190, 165), (177, 165)]]
SPARK_B = [[(94, 133), (107, 133), (107, 147), (94, 147)], [(166.6, 126), (186, 126), (186, 141), (166.6, 141)], [(141, 172), (152, 168), (152, 178), (172, 180), (172, 208), (148, 208), (148, 184), (141, 182)]]
SPARK_C = [[(118.6, 153), (128, 153), (128, 160), (118.6, 160)], [(127, 140.4), (142, 140.4), (149, 151), (160, 145.6), (160, 151), (151, 158), (142, 156), (127, 155)], [(147, 163.4), (163, 163.4), (163, 169), (147, 174)]]


def build_parts(src):
    rig_core.CELL = 4       # la coda si arriccia stretta: la maglia piu' fitta
    # Il fondo grigio rimasto accanto al dito in alto non e' suo.
    x, y = grid()
    src[(poly_mask([(142, 107), (152, 107), (154, 129), (148, 129), (142, 112)]) > 0.5) & (src[..., :3].min(-1) > 0.5) & (src[..., :3].max(-1) - src[..., :3].min(-1) < 0.1), 3] = 0.0
    drawing = src.copy()
    air = poly_mask([(124, 98), (164, 98), (164, 119), (152, 119), (150, 127), (146.6, 122), (142, 117), (136, 116), (128, 117)]) > 0.5
    pads = (poly_mask(ellipse(136, 163.2, 12.8, 12.8)) > 0.5) | (np.min([np.hypot(x - a, y - b) for a, b in ((110.4, 152.6), (135, 133), (163, 138), (169.4, 163.6))], 0) < 8.6)
    clean, marks, holes = rig_gecko.unlit(src, {"arc_a": SPARK_A, "arc_b": SPARK_B, "arc_c": SPARK_C}, (YELLOW, GOLD, DARK, SLATE, CREAM, BEIGE), keep=pads, inside=~air)
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=False)
    head, body, hn, hf, armf, tail = (new(n, b) for n, b in (("head", ["head"]), ("torso", ["head", "jaw", "chest", "body"]), ("hind", ["body", "hn1", "hn2", "hn3"]), ("hind_far", ["body", "hf1", "hf2", "hf3"]),
                                                              ("arm_far", ["chest", "armf", "handf", "f1", "f2", "f3"]), ("tail", ["body", *TAIL.names])))
    arm, palm = new("arm", ["drawn"]), new("palm", ["hand"])
    thumb, one, two, three = (new(n, [b]) for n, b in (("thumb", "nt"), ("finger1", "n1"), ("finger2", "n2"), ("finger3", "n3")))
    body.tones = [INK, YELLOW, GOLD, BEIGE, (72, 46, 58), (166, 74, 78)]
    # Il busto intero: la schiena gialla dietro la mano, la pancia sotto la zampa, il collo dietro la testa.
    body.fill(smooth_shape([(92, 112), (112, 96), (126, 116), (142, 134), (158, 156), (170, 186), (170, 214), (150, 230), (120, 230), (100, 200), (92, 150)]), YELLOW, 4.4)
    body.fill(smooth_shape([(96, 118), (112, 112), (128, 140), (146, 166), (154, 196), (146, 222), (120, 224), (100, 190)]), GOLD)
    body.fill(smooth_shape([(70, 128), (96, 126), (114, 146), (128, 172), (136, 200), (134, 226), (100, 226), (80, 190)]), BEIGE)
    # La spalla e' corpo: il giallo del dorso scende fin sotto la guancia.
    body.fill(smooth_shape([(97, 136), (110, 124), (126, 130), (142, 146), (146, 164), (134, 172), (116, 169), (101, 161), (95, 148)]), YELLOW)
    # Dentro la bocca, anche dove la copre il labbro.
    body.fill([(24, 122), (28, 104), (44, 100), (66, 108), (84, 118), (82, 128), (60, 132), (40, 132)], (72, 46, 58)).fill([(40, 120), (56, 112), (78, 120), (76, 128), (52, 130)], (166, 74, 78))
    joint(hn, 162, 194, 17.0, YELLOW, 4.4).fill([(144, 184), (152, 178), (176, 178), (177, 206), (140, 206)], YELLOW)
    joint(hf, 104, 212, 15.0, GOLD, 4.0).fill([(74, 204), (100, 200), (112, 214), (108, 236), (84, 228)], GOLD)
    armf.fill(smooth_shape([(46, 176), (58, 170), (78, 180), (82, 194), (70, 202), (50, 200)]), GOLD, 4.0).fill(smooth_shape([(46, 178), (58, 174), (76, 184), (76, 192), (66, 198), (50, 196)]), GOLD)
    head.fill(smooth_shape([(96, 84), (112, 92), (119, 112), (121, 134), (110, 138), (96, 128)]), GOLD)
    joint(palm, 136, 163, 19.0, YELLOW, 4.0)
    for part, at, r in ((thumb, (119, 156), 7.0), (one, (134, 146), 8.6), (two, (154, 149), 7.6), (three, (156, 165), 7.6)):
        joint(part, *at, r, YELLOW, 0.4)
    tail.fill(smooth_shape([(136, 196), (150, 166), (168, 142), (186, 140), (196, 176), (184, 206), (160, 214)]), GOLD)
    # Le mani: prese dal disegno cosi' come sono, dito per dito.
    whole = clean[..., 3] > 0.5
    pads = whole & (clean[..., 2] > clean[..., 0] + 0.06) & (y > 120) & (x > 95)
    flesh = np.abs(clean[..., :3] - np.array(BEIGE) / 255).sum(-1) < 0.28
    taken = np.zeros_like(whole)
    for part, points in ((thumb, THUMB), (one, FINGER1), (three, FINGER3), (two, FINGER2), (palm, PALM)):
        mine = whole & rig_cut.area_of(points) & ~taken & ~(flesh & (part is thumb))
        taken |= mine
        part.keeps, part.grow = True, 0.0
        part.take_mask(clean, mine)
    rig_cut.share(clean, [(hn, HIND), (head, HEAD), (arm, ARM), (armf, ARM_FAR), (hf, HIND_FAR), (body, None), (tail, TAIL_SKIN)], ink_max=0.16, wide=3.4, crumb=10.0, without=taken)
    # I graffi gialli che la zampa ha lasciato sulla pancia.
    scratch = (poly_mask([(92, 126), (106, 124), (124, 150), (133, 178), (135, 220), (104, 224), (92, 190)]) > 0.5) & (body.real[..., 3] > 0.5) & ~near_to(np.abs(body.real[..., :3] - np.array(BEIGE) / 255).sum(-1) < 0.2, 0.1) & (np.abs(body.real[..., :3] - np.array(CREAM) / 255).sum(-1) > 0.2)
    left = poly_mask([(92, 126), (106, 124), (124, 150), (133, 178), (135, 200), (112, 186), (92, 172)]) > 0.5
    owned = np.any([p.real[..., 3] > 0.5 for p in (palm, thumb, one, two, three, hn, head)], 0)
    skinny = np.abs(clean[..., :3] - np.array(BEIGE) / 255).sum(-1) > 0.3
    arm.take_mask(clean, scratch | (left & whole & ~owned & skinny & (np.abs(clean[..., :3] - np.array(CREAM) / 255).sum(-1) > 0.3)))
    body.real[scratch] = 0.0
    # La luce del palmo e la pupilla sono pezzi loro.
    disc, pupil = new("disc", ["disc"]), new("pupil", ["pupil"])
    ring = (poly_mask(ellipse(136, 163.2, 12.4, 12.4)) > 0.5) & (palm.real[..., 3] > 0.5)
    dot = (poly_mask([(84, 103), (100, 103), (100, 111), (84, 111)]) > 0.5) & (clean[..., :3].max(-1) < 0.3)
    iris = rig_gecko.heal(clean, near_to(dot, 1.6), ((148, 74, 196), (196, 128, 240), (226, 180, 250)), 3.0)
    for part, mask in ((disc, ring), (pupil, dot)):
        part.keeps, part.grow = True, 0.0
        part.take_mask(clean, mask)
    # Sotto gli archetti ognuno ha il suo, ripulito.
    pieces = [head, body, hn, hf, armf, tail, arm, palm, thumb, one, two, three]
    for part in pieces:
        over = holes & (part.real[..., 3] > 0.5)
        part.under = np.where(over[..., None], clean, 0.0)
    head.under = np.where((near_to(dot, 1.2) & (poly_mask(ellipse(90.5, 106, 13, 13)) > 0.5))[..., None], iris, head.under)
    arcs = []
    for name in ("arc_a", "arc_b", "arc_c"):
        part = new(name, [name])
        part.keeps, part.grow, part.exact = True, 0.0, True
        part.take_mask(drawing, marks[name])
        arcs.append(part)
    src[..., :] = np.where(np.any(list(marks.values()), 0)[..., None], drawing, clean)
    # La coda in tre pezzi, che continuano un poco uno sotto l'altro.
    tails = []
    along = TAIL.along(x, y)
    curl = poly_mask([(126, 28), (150, 0), (166, 0), (166, 33), (182, 40), (182, 76), (126, 76)]) > 0.5
    along = np.where(curl, TAIL.along(x, y, 0.55, 1.0), np.minimum(along, 0.62))
    inner = poly_mask([(158.6, 38), (182, 38), (182, 76), (169, 76), (164.4, 57), (158.6, 52)]) > 0.5
    along = np.where(curl & ~inner, np.minimum(TAIL.along(x, y, 0.55, 0.9), 0.9), along)
    for name, a, b in TAIL.cuts:
        piece = new(name, ["body", *TAIL.names])
        piece.keeps, piece.grow = True, 0.0
        mine = tail.real[..., 3] > 0.5
        piece.take_mask(tail.real, mine & (along >= a) & (along < b if b < 1 else along <= b))
        more = mine & (along >= a - 0.035) & (along < b + 0.035)
        piece.under = np.where(more[..., None], clean, 0.0)
        if name == "tail_a":
            piece.img, piece.under = tail.img, np.where((more | (tail.under[..., 3] > 0.5))[..., None], np.where(more[..., None], clean, tail.under), 0.0)
        tails.append(piece)
    lids = [Part("lid_near", ["lid_near"], BLOCK, INK), Part("lid_far", ["lid_far"], BLOCK, INK)]
    rig_gecko_sticky.eyelids(*lids, YELLOW, GOLD)
    tongue = new("show_tongue", ["tongue1", "tongue2", "tongue3"])
    rig_gecko_sticky.tongue(tongue, PINK)
    zap, clap, mark, slam = (Part(f"show_{n}", [n], BLOCK * 1.1 * size, INK).reach(outlined=False) for n, size in SIZES.items())
    rig_gecko_sticky.zap(Small(zap, (128, 128), CORNER, 0.0, SIZES["zap"] * 1.35))
    rig_gecko_sticky.clap(Small(clap, (128, 128), CORNER, 0.0, SIZES["clap"]))
    rig_gecko_sticky.mark(Small(mark, (128, 128), CORNER, 0.0, SIZES["mark"]))
    rig_gecko_mime.slam(Small(slam, (128, 128), CORNER, 0.0, SIZES["slam"]))
    parts = [mark, tails[2], tails[1], tails[0], hf, armf, body, hn, head, pupil, *lids, arm, palm, disc, thumb, three, two, one, *arcs, tongue, zap]
    # Il braccio vero, rifatto intero: corto, cicciotto, con la riga attorno.
    skins = dict(skin=YELLOW, shade=GOLD, dark=SLATE, block=BLOCK, line=2.6)
    lines, flesh = zip(limb("arm", "arm", SHOULDER, ELBOW, (12.0, 11.6, 10.4), under=-1.0, stripes=[(0.5, 9.0, 0.7)], whole=False, **skins),
                       limb("fore", "fore", ELBOW, (136, 162), (10.4, 10.2, 9.6), under=1.0, **skins))
    k = parts.index(arm)
    parts[k:k + 1] = [arm, clap, slam, *lines, *flesh]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name.startswith("tail"):
        _, a, b = next(c for c in TAIL.cuts if c[0] == part.name)
        TAIL.weigh(w, a, b, ("body", 0.0, 0.16) if part.name == "tail_a" else None)
    elif part.name == "torso":
        # La mandibola gira attorno all'angolo della bocca; la gola la segue sfumando.
        angle = np.degrees(np.arctan2(y - 128, 84 - x))
        far = np.hypot(x - 84, y - 128)
        jaw = (1 - step(20, 52, angle)) * step(-60, -50, angle) * step(2, 16, far) * (x < 88)
        top = 1 - step(132, 168, y + 0.25 * (x - 60))
        low = step(176, 212, y)
        w.put("jaw", jaw).put("head", (1 - jaw) * top).put("body", (1 - jaw) * (1 - top) * low).put("chest", (1 - jaw) * (1 - top) * (1 - low))
    elif part.name in ("hind", "hind_far"):
        legs = part.bones[1:]
        w.leg(legs, -8.0, 2.0)
        if part.name == "hind":
            hip = 1 - step(178, 200, y)
        else:
            hip = step(92, 112, x) * (1 - step(224, 234, y))
        w.w *= (1 - hip)[:, None]
        w.add("body", hip)
    elif part.name == "arm_far":
        root = step(54, 72, x)
        w.put("chest", 0.5 * root)
        fa, fb, fc = (1 - step(28, 38, x)) * (y < 191), (1 - step(26, 38, x)) * (y >= 191), step(200, 208, y) * (x > 34)
        rest = np.clip(1 - fa - fb - fc, 0, 1)
        wrist = 1 - step(42, 54, x)
        w.put("f1", fa).put("f2", fb).put("f3", fc).put("handf", rest * wrist).put("armf", rest * (1 - wrist))
    elif part.name == "show_tongue":
        w.chain(part.bones, 4.0)


LIE = [((22, 140), "head"), ((12, 112), "head"), ((40, 74), "head"), ((100, 78), "head"), ((116, 92), "head"), ((60, 164), "chest"), ((150, 150), "chest"), ((168, 190), "body"), ((90, 220), "body"), ((130, 229), "body"), ((165, 215), "body"), ((174, 212), "body"), ((158, 226), "body"), ((146, 124), "chest"), ((194, 180), "body"), ((182, 206), "body"), ((68, 207), "chest"), ((80, 206), "chest"), ((204, 192), "body")]


def clips():
    rig_core.CELL = 5
    r = Gecko(BONES, TAIL, near=Arm("near", "arm", "fore", "hand", [(["nt"], -34.0), (["n1"], 0.0), (["n2"], 22.0), (["n3"], 30.0)], most=1.12, low=True, upright=55.0),
              far=Arm("far", "armf", None, "handf", [(["f1"], 20.0), (["f2"], 0.0), (["f3"], -30.0)], slide=True, most=1.35, upright=55.0), lie=LIE, middle=(112, 176), hip=(134, 204), shoulder=(96, 160))
    return rig_gecko_sticky.clips(r, SIZES)
