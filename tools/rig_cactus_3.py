"""Ricetta del cactus, stadio 3: il patriarca. Collo alto che si piega in cima, il fiore grande con nove petali, la testa che pende davanti
con quattro spine lunghe come baffi, quattro zampe di legno, cinque segmenti di coda e in fondo quattro figli, ognuno col suo osso.
Si sforna con python3 tools/rig_bake.py cactus_3."""

import numpy as np

import rig_cactus
import rig_cactus_elder
import rig_core
import rig_cut
import rig_devil
import rig_dots
import rig_moves
import rig_quills
from rig_core import Part, ellipse, smooth_shape, spread, step
from rig_four import Four

NAME = "cactus_3"
PICTURE = "cactus_3"
BLOCK = 1.4
INK = (8, 8, 6)
INK_MAX = 0.13
INK_REACH = 3.0
ROLES = rig_moves.ROLES
GREEN, SHADE, DEEP, MAW, WOOD = (128, 138, 48), (66, 92, 62), (34, 62, 40), (60, 10, 12), (112, 66, 68)

SPIKES = {
    "wisk1": ("head", (9, 122), (4, 115)), "wisk2": ("head", (44, 114), (53, 97)),      # a due a due: le spine lunghe si toccano
    "crest1": ("neck3", (90, 86.5), (93, 84)), "crest2": ("neck3", (97, 102), (101, 101)), "crest3": ("neck2", (99, 123), (104, 122)), "crest4": ("neck1", (103, 137), (107, 137)),
    "crest5": ("body", (125, 153), (126, 149)), "crest6": ("body", (138, 151), (139, 147)),
    "tail_a": ("tail1", (157, 143), (157, 140)), "tail_b": ("tail1", (177, 140), (179, 134)), "tail_c": ("tail1", (187, 181), (192, 186)), "tail_d": ("tail2", (207, 136), (205, 131)), "tail_e": ("tail2", (227, 162), (232, 167)),
    "tail_f": ("tail3", (214, 117), (209, 116)), "tail_g": ("tail3", (246, 107), (250, 105)), "tail_h": ("tail3", (246, 127), (250, 129)), "tail_i": ("tail4", (207, 101), (205, 104)),
}
THORNS = rig_cactus.spikes(rig_core.load_source(PICTURE), SPIKES)
FLOWER = (39.5, 67.5)
BEND = (52, 104)         # il centro dell'arco del collo, sotto il fiore
# I nove petali: la punta e dove comincia lo spicchio (gradi, in senso antiorario dalla destra).
TIPS = {"petal1": (37, 43), "petal9": (19, 55), "petal8": (11, 69), "petal7": (14, 86), "petal6": (35, 92), "petal5": (58, 82), "petal4": (70, 69), "petal3": (68, 50), "petal2": (56, 42)}
ORDER = ("petal1", "petal9", "petal2", "petal8", "petal3", "petal7", "petal4", "petal5", "petal6")      # da dietro: nel bocciolo quelli di sotto finiscono davanti
EDGE = {"petal1": (77, 129), "petal9": (129, 171), "petal8": (171, 211), "petal7": (211, 243), "petal6": (243, 287), "petal5": (287, 338), "petal4": (338, 368), "petal3": (8, 43), "petal2": (43, 77)}


def wedge(low, high, far=48):
    ways = np.radians(np.linspace(low, high, 6))
    return [FLOWER] + [(FLOWER[0] + far * np.cos(a), FLOWER[1] - far * np.sin(a)) for a in ways]


HEART = ellipse(39.5, 67, 11.6, 10.6)
KIDS = {      # il figlio: dove e' attaccato, il segmento che lo porta, il suo profilo, gli occhi, la bocca
    "k1": ((190, 91), "tail5", [(160, 54), (178, 53), (190, 60), (190.5, 70), (194, 74), (194.5, 86), (190, 90), (180, 90.4), (172, 87.6), (160, 82)], ((170.4, 73.4), (178, 70)), (174.6, 75.6)),
    "k2": ((207, 83), "tail4", [(188, 58), (190.5, 52), (192, 44), (214, 44), (222, 56), (218, 72), (214, 80), (210, 84), (202, 83), (196, 78), (194, 72), (191, 70)], ((197.6, 60), (205.4, 59)), (202.6, 62.6)),
    "k3": ((229, 90), "tail4", [(219, 72), (221, 60), (234, 54), (248, 66), (247, 82), (236, 89), (232, 91), (224, 89), (220, 82)], ((227, 71), (234.6, 73)), (231, 75)),
    "k4": ((189, 95), "tail5", [(160, 84), (170, 88), (178, 90.4), (189.5, 91), (190, 98), (188, 106), (182, 114), (164, 112), (160, 98)], ((171.8, 101), (178, 96)), (176.6, 99.6)),
}
BONES = [
    ("body", None, (118, 236), (118, 180)), ("hips", "body", (148, 186), (160, 165)),
    ("neck1", "body", (78, 184), (78, 152)), ("neck2", "neck1", (78, 150), (79, 118)), ("neck3", "neck2", (79, 116), (76, 88)), ("arch", "neck3", (72, 86), (44, 80)), ("head", "arch", (34, 92), (30, 150)),
    ("lid_near", "head", (34.5, 133), (34.5, 146)), ("lid_far", "head", (19.5, 136), (19.5, 146)), ("show_mouth", "head", (30, 146), (30, 156)),
    ("flower", "arch", FLOWER, (39.5, 40)), ("heart", "flower", FLOWER, (39.5, 57)), ("calyx", "flower", (39.5, 74), (39.5, 58)),
    ("tail1", "hips", (158, 166), (194, 156)), ("tail2", "tail1", (196, 155), (228, 136)), ("tail3", "tail2", (228, 134), (232, 102)), ("tail4", "tail3", (232, 100), (208, 88)), ("tail5", "tail4", (207, 88), (190, 92)),
    ("fn3", None, (82, 238), (58, 246)), ("ff3", None, (40, 226), (14, 232)), ("hn3", None, (174, 218), (160, 228)), ("hf3", None, (134, 214), (120, 222)),
] + [(k, seg, at, profile[1]) for k, (at, seg, profile, _, _) in KIDS.items()] \
  + [(f"lid_{k}", k, tuple(np.mean(eyes, 0) - (0, 4)), tuple(np.mean(eyes, 0) + (0, 4))) for k, (_, _, _, eyes, _) in KIDS.items()] + [(f"show_{k}", k, mouth, (mouth[0], mouth[1] + 4)) for k, (_, _, _, _, mouth) in KIDS.items()] \
  + [(n, "flower", FLOWER, tip) for n, tip in TIPS.items()] + [t.bone() for t in THORNS]
LEGS = []
LOOSE = [("flower", 0.12, 160.0, 9.0)] + [(t.name, 0.1, 240.0, 10.0) for t in THORNS]

ALL = [(0, 0), (256, 0), (256, 256), (0, 256)]
HEAD = [(0, 84), (20, 86), (44, 84), (45, 98), (49, 107), (51.5, 112), (50, 160), (0, 162)]
FN = [(79, 196), (80, 190), (86, 185), (98, 182), (110, 186), (117, 191), (113, 202), (108, 212), (94, 230), (98, 246), (70, 256), (48, 252), (50, 238), (70, 226), (77, 206)]
FF = [(40, 184), (49, 180), (52, 190), (56, 201), (64, 206), (63, 214), (48, 226), (54, 234), (30, 244), (0, 240), (0, 224), (30, 212)]
HN = [(131, 194), (133, 186), (142, 182), (152, 180), (160, 178), (168, 186), (180, 194), (198, 218), (196, 236), (150, 236), (150, 222), (164, 212), (150, 210.4), (143, 206), (138, 203)]
HF = [(117, 204), (127, 202.4), (138, 201), (143, 206), (152, 216), (150, 224), (134, 230), (110, 226), (112, 214), (124, 210)]
T1 = [(148, 158), (150, 148), (154, 136), (182, 128), (192, 146), (196.4, 156), (196.6, 172), (198, 190), (166, 190), (162, 176)]
T2 = [(192, 146), (200, 126), (212, 134), (222, 130.6), (229.4, 134), (232, 141), (240, 170), (196, 176), (196.6, 156)]
T3 = [(204, 112), (218, 104), (222, 99.6), (232, 96.4), (242, 100), (256, 100), (256, 134), (232, 141), (229.4, 134), (222, 130.6), (216, 130), (204, 122)]
T4 = [(204.4, 80), (212, 84), (222, 88), (232, 90), (236, 96), (222, 100), (216, 108), (200, 108), (206, 96)]
T5 = [(188, 78), (204.4, 80), (206, 97), (188, 100)]
SKIN = smooth_shape([(52, 150), (52, 190), (60, 204), (74, 208), (92, 207), (116, 206), (134, 204), (150, 200), (162, 190), (162, 174), (156, 164), (146, 157), (120, 156), (104, 150), (97, 120), (92, 92), (84, 76), (70, 68), (52, 66), (36, 71), (25, 80), (24, 92), (36, 99), (49, 105)])
FORMS = {
    "skin": (SKIN, 1.0, "skin", ALL, 0),
    "fn": (smooth_shape([(80, 208), (82, 190), (98, 183), (112, 190), (110, 208), (96, 222)]), 0.8, "skin", FN, 0),
    "hn": (smooth_shape([(134, 198), (138, 186), (152, 180), (164, 188), (168, 200), (150, 206)]), 0.8, "skin", HN, 0),
    "ff": (ALL, 0.8, "skin", FF, 0), "hf": (ALL, 0.8, "skin", HF, 0),
    "tail1": [smooth_shape([(149, 160), (154, 148), (168, 142), (184, 143), (194, 151), (198, 164), (194, 177), (182, 186), (168, 188), (156, 182), (150, 172)])],
    "tail2": [smooth_shape([(193, 158), (198, 144), (210, 134), (222, 131), (231, 137), (234, 150), (228, 163), (216, 171), (202, 173), (194, 168)])],
    "tail3": [smooth_shape([(217, 112), (222, 101), (232, 96), (243, 101), (249, 113), (247, 128), (240, 139), (228, 143), (219, 136), (216, 124)])],
    "tail4": [smooth_shape([(204, 90), (208, 81), (218, 78), (230, 81), (237, 92), (236, 102), (226, 105), (214, 102), (206, 97)])],
    "tail5": [smooth_shape([(184, 90), (188, 82), (198, 79), (208, 81), (212, 90), (208, 98), (196, 99), (187, 96)])],
}
SHAPES = {n: [] for n in list(KIDS) + ["heart"]}
SHAPES.update({n: [wedge(*EDGE[n], far=14)] for n in TIPS})
SHAPES["skin"] = [SKIN]
SHAPES["head"] = [smooth_shape([(15, 128), (18, 108), (22, 94), (28, 85), (37, 80), (46, 84), (48, 98), (46, 116), (46, 136), (42, 150), (30, 152), (18, 149)])]
EYES = [ellipse(34, 141, 7, 6), ellipse(19.6, 142.6, 5, 5), [(18, 145), (42, 145), (42, 153), (18, 153)]]
EDGES = {}


def build_parts(src):
    # Lo sfondo rimasto negli angoli chiusi: fra la testa e il collo, fra i figli.
    pale = (src[..., 3] > 0.5) & (src[..., :3].min(-1) > 0.55) & (src[..., :3].max(-1) - src[..., :3].min(-1) < 0.07)
    src[rig_core.spread(pale & (rig_cut.area_of([(44, 112), (54, 112), (54, 146), (44, 146)]) | rig_cut.area_of([(186, 60), (196, 60), (196, 74), (186, 74)])), 1.0), 3] = 0.0
    masks, taken = rig_cactus.taken(src, THORNS, INK_MAX, 4.4, shadow=0.0)
    thorns = rig_devil.pieces(src, THORNS, masks, BLOCK, INK)
    new = lambda name, *bones: Part(name, bones, BLOCK, INK)
    skin = new("skin", "body", "hips", "neck1", "neck2", "neck3", "arch")
    head = new("head", "head", "arch")
    fn, ff, hn, hf = new("fn", "body", "fn3"), new("ff", "body", "ff3"), new("hn", "hips", "hn3"), new("hf", "body", "hf3")
    tails = [new(f"tail{k}", f"tail{k}") for k in range(1, 6)]
    kids = {k: new(k, k) for k in KIDS}
    petals = {n: new(n, n) for n in TIPS}
    heart = new("heart", "heart")
    # Il calice: sta nascosto dietro al cuore, si vede quando il fiore e' chiuso.
    calyx = new("calyx", "calyx").fill(smooth_shape([(33, 61), (36, 65), (39.5, 59.5), (43, 65), (46, 61), (47.4, 68), (44, 74.6), (39.5, 76.6), (35, 74.6), (31.6, 68)]), GREEN, 2.0)
    calyx.stroke([(36.6, 67), (37.6, 73)], 1.6, SHADE).stroke([(42.4, 67), (41.4, 73)], 1.6, SHADE)
    cuts = [(heart, HEART)] + [(petals[n], wedge(*EDGE[n])) for n in TIPS] + [(kids[k], KIDS[k][2]) for k in ("k2", "k1", "k4", "k3")] + list(zip(tails, (T1, T2, T3, T4, T5))) + [(fn, FN), (hn, HN), (head, HEAD), (ff, FF), (hf, HF), (skin, None)]
    rig_cut.share(src, cuts, INK_MAX, 3.8, without=taken)
    only_flower(src, petals.values(), head, skin)
    rig_devil.hand_over(src, skin, [fn, hn, head], INK_MAX, 4.0, 4.6)
    maw = new("show_mouth", "show_mouth").fill([(20, 147), (30, 149), (40, 145), (39, 153), (32, 158), (25, 156)], MAW, 2.4)
    maw.fill([(22, 148), (30, 150), (38, 147), (37, 149.6), (30, 152), (23, 150.6)], (232, 214, 218), 0.0)
    lids = [new("lid_near", "lid_near").fill(ellipse(34.4, 140.6, 5.4, 5.4), GREEN, 0.0).stroke([(29.6, 141.8), (39.4, 141)], 2.4), new("lid_far", "lid_far").fill(ellipse(19.6, 142.2, 4, 4.4), SHADE, 0.0).stroke([(16, 143), (23, 143)], 2.2)]
    little = []
    for k, (_, _, _, eyes, mouth) in KIDS.items():
        lid = new(f"lid_{k}", f"lid_{k}")
        for x, y in eyes:
            lid.fill(ellipse(x, y, 2.7, 2.6), GREEN, 0.0).stroke([(x - 2.4, y + 0.3), (x + 2.4, y + 0.3)], 1.6)
        little.append([kids[k], new(f"show_{k}", f"show_{k}").fill(ellipse(mouth[0], mouth[1] + 1.0, 4.4, 4.2), MAW, 1.4), lid])
    named = lambda *starts: [thorns[t.name] for t in THORNS if t.name.startswith(starts)]
    for foot in (fn, ff, hn, hf, head):
        foot.line = 0
    ff.fill(smooth_shape([(44, 200), (46, 184), (56, 176), (68, 188), (66, 206), (54, 214)]), DEEP, 3.4)
    hf.fill(smooth_shape([(120, 212), (120, 194), (132, 184), (146, 194), (146, 210), (134, 216)]), DEEP, 3.4)
    parts = [ff, hf, tails[4]] + [tails[3]] + named("tail_i") + [tails[2]] + named("tail_f", "tail_g", "tail_h") + [tails[1]] + named("tail_d", "tail_e") + [tails[0]] + named("tail_a", "tail_b", "tail_c")
    parts += [skin, hn, fn] + named("crest") + [head, maw] + lids + named("wisk") + [petals[n] for n in ORDER] + [calyx, heart] + little[3] + little[0] + little[2] + little[1]
    rig_dots.sweep(src, parts)
    rig_cactus.strays(src, parts)
    trim(src, list(petals.values()), parts)
    scaly = scales(src, [heart] + list(petals.values()))
    rig_cactus.balls(src, parts, SHAPES, FORMS, INK_MAX, line=4.0, pure=9.0, ink=INK, ring_size=3.6)
    rig_dots.sweep(src, parts)
    SHAPES.update(ff=[], hf=[])
    for part in petals.values():
        part.line = 0
    parts = rig_devil.finish(src, parts, SHAPES, BLOCK, INK, INK_MAX, line=3.6, avoid=EYES, clean=2.4, limit=60, mend={"skin": scaly, "head": scaly})
    EDGES.update(rig_quills.rim(parts, skip=("show_mouth",)))
    return parts


def only_flower(src, petals, head, skin):
    """Gli spicchi sono larghi: ai petali resta il fiore col suo contorno, il verde attorno torna alla testa o al collo."""
    r, g, b = src[..., 0], src[..., 1], src[..., 2]
    red = (src[..., 3] > 0.5) & (r > g * 1.3) & (r > 0.45) & rig_cut.area_of(ellipse(*FLOWER, 36, 33))
    main = np.zeros_like(red)
    bit = rig_dots.loose(red)[0]
    main[bit[:, 0], bit[:, 1]] = True
    flower = main | (rig_core.spread(main, 3.4 * rig_core.RES) & (src[..., :3].max(-1) < 0.2))
    given = {head.name: head.real[..., 3] > 0.5, skin.name: skin.real[..., 3] > 0.5}
    low = rig_cut.area_of(HEAD)
    for part in petals:
        own = part.real[..., 3] > 0.5
        out = own & ~flower
        given[head.name] |= out & low
        given[skin.name] |= out & ~low
        part.real = None
        part.take_mask(src, own & flower)
    for part in (head, skin):
        part.real = None
        part.take_mask(src, given[part.name])


def trim(src, petals, parts):
    """I fili neri rimasti attaccati a un petalo vanno a chi gli sta accanto, se no girano con lui."""
    owner = np.full(src.shape[:2], -1)
    shown = [k for k, p in enumerate(parts) if not rig_core.hidden(p.name) and p.real is not None]
    for k in shown:
        owner[parts[k].real[..., 3] > 0.5] = k
    changed = owner.copy()
    for k in shown:
        if parts[k] not in petals:
            continue
        own = owner == k
        thin = own & ~spread(rig_cactus.erode(own, 1.1 * rig_core.RES), 1.1 * rig_core.RES + 1.0) & (src[..., :3].max(-1) < 0.35)
        others = rig_core.settle(np.where(own, -1, owner), src[..., 3] > 0.5)
        changed[thin] = others[thin]
    for k in shown:
        parts[k].real = None
        parts[k].take_mask(src, changed == k)


def scales(src, flower):
    """La pelle sotto il fiore: le scaglie a rombi del collo, piegate lungo l'arco. Torna il ritocco da dare a finish."""
    spot = spread(np.any([p.real[..., 3] > 0.5 for p in flower], 0), 3.0)
    ys, xs = np.mgrid[0:rig_core.SIDE, 0:rig_core.SIDE] / rig_core.RES
    (cx, cy), inner = BEND, 9.0
    far, way = np.hypot(xs - cx, ys - cy), np.arctan2(cy - ys, xs - cx)
    outer = np.interp(np.degrees(way), [0, 40, 80, 120, 150, 180], [44, 43, 37, 37, 33, 31])
    across = np.clip((far - inner) / (outer - inner), 0.0, 1.0)
    from_x = 58.0 + 32.0 * across
    from_y = 107.0 + (np.pi - way) * 26.0 * 1.25 % 42.0
    copy = src[np.clip((from_y * rig_core.RES).astype(int), 0, rig_core.SIDE - 1), np.clip((from_x * rig_core.RES).astype(int), 0, rig_core.SIDE - 1), :3].copy()

    def mend(image):
        put = spot & (image[..., 3] > 0.5) & (image[..., :3].max(-1) > 0.2)
        image[put, :3] = copy[put]
    return mend


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "skin":
        # Quanto e' collo: tutto cio' che sta sopra la spalla, sfumato dove entra nel corpo.
        neck = step(204, 172, y + 0.35 * np.maximum(x - 84, 0.0)) * step(122, 98, x)
        two, three = step(166, 136, y), step(132, 102, y)
        bend = step(82, 58, x + 0.25 * (y - 84)) * step(108, 92, y)
        back = step(134, 160, x)
        w.put("arch", neck * bend).put("neck3", neck * three * (1 - bend)).put("neck2", neck * two * (1 - three) * (1 - bend)).put("neck1", neck * (1 - two) * (1 - bend))
        w.put("hips", back).put("body", np.maximum(1 - neck - back, 0.0))
    elif part.name == "head":
        low = step(84, 104, y)
        w.put("head", low).put("arch", 1 - low)
    else:
        foot = {"fn": step(192, 222, y), "ff": step(190, 220, y), "hn": step(186, 212, y), "hf": step(196, 212, y)}[part.name]
        w.put(part.bones[1], foot).put(part.bones[0], 1 - foot)


def clips():
    import sys
    return rig_cactus_elder.clips(Four(BONES, middle=(110, 180), shoulder=(80, 214), hip=(150, 208), whip=[0.0] * (5 + sum(t.name.startswith("tail") for t in THORNS))), sys.modules[__name__])
