"""Ricetta di Ghignaspina (coniglio, stadio 3, disegno nuovo): cammina sulle braccia lunghissime, la maschera di legno appesa
davanti, i rami fioriti, le orecchie di foglia, la criniera, e una coda di quindici vertebre (un osso l'una) che finisce in un
aculeo solo. Si sforna con python3 tools/rig_bake.py ghignaspina."""

import numpy as np

import rig_bunny_sting
import rig_cut
import rig_dots
import rig_moves
from rig_core import RES, Part, cut, grid, moved, near_to, nearest, patches, poly_mask, rotated, smooth_shape, spread, step, wipe
from rig_four import Four

NAME = "coniglio_3"
PICTURE = "coniglio_3"
BLOCK = 1.0
INK = (3, 5, 5)
INK_MAX = 0.12
SPUR = 6.0
TIDY = True
# Da elite: il passo pesante (prowl).
ROLES = {**rig_moves.ROLES, "prowl": "incede"}

# Dove si snoda la coda: a meta' di ogni collo fra due vertebre, cosi' le vertebre restano intere.
NECKS = [(170, 155), (179, 144), (188, 135), (196, 124), (203, 111), (213, 98), (222, 85.5), (227, 72), (229, 57), (228, 41), (222, 28), (214, 18), (205.5, 12), (195.5, 10), (184, 11), (176, 18)]
TAIL = [f"tail{k + 1}" for k in range(15)] + ["sting"]

BONES = [
    ("body", None, (152, 166), (140, 140)),
    ("chest", "body", (140, 148), (112, 112)),
    ("head", "chest", (94, 116), (72, 112)),
    ("lid_far", "head", (62, 105), (62, 118)),
    ("lid_near", "head", (83, 104), (83, 118)),
    ("ear_far", "head", (74, 80), (70, 52)), ("ear_tip_far", "ear_far", (76, 48), (94, 18)),
    ("ear_near", "head", (94, 80), (116, 56)), ("ear_tip_near", "ear_near", (118, 54), (150, 36)),
    ("bf1", "head", (62, 88), (48, 62)), ("bf2", "bf1", (46, 58), (40, 22)), ("bf3", "bf1", (54, 82), (34, 70)), ("bf4", "bf1", (48, 54), (54, 34)), ("bf5", "bf1", (42, 55), (20, 43)),
    ("bn1", "head", (92, 88), (110, 62)), ("bn2", "bn1", (114, 54), (118, 18)), ("bn3", "bn1", (120, 46), (143, 32)), ("bn4", "bn1", (110, 64), (131, 65)), ("bn5", "bn1", (98, 70), (95, 54)),
    ("mane1", "chest", (128, 100), (154, 98)), ("mane2", "chest", (136, 118), (160, 130)), ("mane3", "chest", (112, 138), (106, 160)),
    ("scut", "body", (174, 160), (190, 165)),
] + [(name, TAIL[k - 1] if k else "body", NECKS[k], (NECKS + [(170, 61)])[k + 1]) for k, name in enumerate(TAIL)] + [
    ("fn1", "chest", (123, 128), (131, 168)), ("fn2", "fn1", (131, 168), (127, 206)), ("fn3", "fn2", (127, 206), (114, 250)),
    ("ff1", "chest", (92, 128), (81, 170)), ("ff2", "ff1", (81, 170), (72, 204)), ("ff3", "ff2", (72, 204), (66, 248)),
    ("hn1", "body", (161, 168), (158, 208)), ("hn2", "hn1", (158, 208), (187, 203)), ("hn3", "hn2", (187, 203), (160, 242)),
    ("hf1", "body", (139, 166), (115, 202)), ("hf2", "hf1", (115, 202), (136, 199)), ("hf3", "hf2", (136, 199), (110, 237)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
# I rami sono secchi: tremano fitto e poco. Orecchie e criniera sono foglie: molli.
LOOSE = [(name, 0.1, 520.0, 7.0) for name in ("bf2", "bf3", "bf4", "bf5", "bn2", "bn3", "bn4", "bn5")] + [
    ("ear_far", 0.18, 150.0, 10.0), ("ear_tip_far", 0.4, 90.0, 8.0), ("ear_near", 0.16, 150.0, 10.0), ("ear_tip_near", 0.36, 95.0, 8.0),
    ("mane1", 0.25, 130.0, 10.0), ("mane2", 0.25, 120.0, 10.0), ("mane3", 0.3, 130.0, 10.0), ("scut", 0.3, 170.0, 9.0)]

CHAIN = [(156, 0), (256, 0), (256, 110), (215, 140), (192, 152), (183, 152.5), (175.5, 154), (175.5, 159), (169, 153), (163, 144), (170, 130), (205, 70), (205, 40), (190, 25), (182, 30), (175, 66), (156, 66)]
BRANCH_NEAR = [(84, 88), (88, 84), (92, 81), (97, 78), (98, 75), (94, 75.5), (92, 70), (90, 66), (88, 61), (92, 60), (92, 53), (98, 52), (106, 52), (106, 58), (102, 62), (104, 66), (108, 60), (109, 50), (114, 47), (112, 24), (109, 14), (118, 14), (120, 17), (128, 17), (130, 28), (125, 32), (124, 40), (128, 31), (138, 30), (147, 29), (147, 36), (140, 37.5), (131, 37), (130, 47), (122, 51), (118, 58), (112, 62), (134, 60), (134, 68), (126, 73), (118, 71), (113, 68), (104, 76), (100, 84), (98, 92), (92, 95), (87, 93)]
BRANCH_FAR = [(14, 10), (56, 10), (56, 30), (60, 42), (56, 60), (58, 70), (64, 80), (66, 83), (61, 91), (58, 93), (40, 90), (14, 60)]
MASK = [(66, 78), (72, 76), (80, 75.5), (86, 77), (91, 81), (99, 88), (103, 98), (105, 110), (104, 125), (101, 135), (96, 142), (90, 149), (84, 152), (79, 151), (72, 147), (66, 139), (60, 128), (56, 116), (55, 105), (57, 95), (61, 90), (65, 83)]
EAR_FAR = [(62, 10), (104, 10), (104, 45), (92, 60), (88, 66), (84, 72), (80, 79), (66, 82), (62, 74), (62, 60)]
EAR_NEAR = [(84, 80), (86, 70), (88, 58), (100, 50), (112, 36), (118, 30), (130, 20), (160, 20), (160, 50), (130, 66), (112, 74), (106, 79), (99, 81), (92, 84)]
MANE = [(96, 84), (100, 80), (106, 77), (125, 73), (143, 78), (143, 90), (160, 93), (158, 108), (166, 130), (158, 137), (148, 133.5), (146, 141), (141, 139.5), (138, 143), (128, 141), (119, 141), (121, 161), (112, 164), (92, 158), (90, 148), (96, 142), (101, 135)]
# Le foglie sulla spalla: il braccio esce di li' sotto e, quando si alza, passa davanti al resto della criniera.
TUFT = [(105.5, 121), (107, 114), (112, 109), (116, 111), (119, 106.5), (125, 107.5), (128, 111), (132, 110), (136.5, 115), (138, 121), (134, 120), (132, 122.5), (129, 121), (126, 122.5), (125.5, 126), (123, 128), (121, 126.5), (119, 122.5), (116, 122), (113.5, 125), (111, 124)]
ARM_NEAR = [(113, 121), (134, 121), (134, 141), (137, 160), (141, 180), (145, 190), (145, 215), (143, 232), (132, 240), (122, 256), (94, 256), (92, 235), (99, 217), (110, 205), (112, 202), (119, 190.5), (116, 188), (120.5, 182), (122, 172), (118.5, 168), (121, 160), (119.5, 143), (113.5, 131)]
FAR_TOES = [[(102, 239), (102.5, 231), (108, 228), (109, 231.5), (106.5, 239.5)], [(115, 239.5), (116.5, 234), (121, 230.5), (122, 237.5), (118, 240)]]
THIGH_NEAR = [(149, 222), (146, 205), (147, 191), (143.5, 191), (144.5, 187), (149, 180), (150, 165), (152, 158), (157, 153.5), (165, 153.5), (171, 157), (175.5, 163), (177, 175), (175, 190), (170, 199), (172, 203), (174, 207), (172, 212), (168, 215), (168, 222)]
# Lo stinco e il piede sono due pezzi duri, girati uno sull'altro nel tallone: un pezzo solo, li', si strizzava.
SHANK_NEAR = [(170, 197), (180, 188), (196, 188), (196, 200.5), (188, 204.5), (182.5, 207), (181, 213), (173, 215), (174, 207), (171, 203)]
FOOT_NEAR = [(182.5, 207), (188, 204.5), (196, 200.5), (202, 214), (198, 230), (186, 245), (165, 250), (148, 248), (155, 233), (178, 222), (181, 213)]
ARM_FAR = [(60, 150), (72, 146), (84, 151), (92, 150), (92, 215), (84, 256), (44, 256), (44, 225), (50, 200), (62, 175)]
THIGH_FAR = [(97, 215), (97, 190), (112, 172), (122, 166), (122, 182), (116, 188), (119, 190.5), (112, 202), (106, 212)]
PUFF = [(175.5, 154), (195, 148), (195, 180), (178, 180), (177, 168)]
SKIN, SKIN_DARK, LEAF, LEAF_DARK, OLIVE = (191, 186, 147), (146, 145, 88), (82, 138, 47), (52, 83, 55), (118, 125, 82)


def neat(src, front, backs, line=2.4, edge=2.2, teal=False, keep=None):
    """La riga scura attorno a chi sta davanti va con lui; quello che ne resta sul pezzo dietro prende il colore del pezzo.
    teal = le ombre verdi scure non sono righe: restano dove sono. keep = dove non si tocca niente."""
    whole, rgb = src[..., 3] > 0.5, src[..., :3]
    inside = whole & ~near_to(~whole, 3.4)
    if keep is not None:
        inside &= ~keep
    for back in backs:
        has = lambda part: part.real[..., 3] > 0.5
        front.take_mask(src, has(back) & inside & near_to(has(front), line) & (rgb.max(-1) < 0.27) & ~((rgb[..., 1] - rgb[..., 0] > 0.04) & (rgb.max(-1) > 0.1) & teal))
        back.real[..., 3] *= ~has(front)
        close = near_to(has(front), edge)
        good = has(back) & ~near_to(has(front), edge + 1.2) & (rgb.max(-1) > 0.3) & ((rgb.min(-1) < 0.62) | (back.name == "mask"))
        dy, dx, far = nearest(good)
        ys, xs = np.nonzero(has(back) & inside & close & (far < 9 * RES))
        rgb[ys, xs] = rgb[ys + dy[ys, xs], xs + dx[ys, xs]]


def give(src, giver, taker, which):
    """Le briciole di colore di un altro: which(rgb) dice quali."""
    spot = (giver.real[..., 3] > 0.5) & which(src[..., :3])
    giver.real[..., 3] *= ~spot
    taker.take_mask(src, spot)


def pins(shown, most=12):
    """I forellini: vuoti chiusi di pochi pixel (contati uno per uno: patches ne guarda uno ogni tre e li salta)."""
    empty, found = ~shown, set()
    for start in map(tuple, np.argwhere(empty & spread(shown, 2.0)).tolist()):
        if start in found:
            continue
        spot = [start]
        for y, x in spot:       # l'elenco cresce mentre lo si scorre; oltre most e' un vuoto vero, e ci si ferma
            if len(spot) > most:
                break
            spot += [q for q in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)) if 0 <= q[0] < empty.shape[0] and 0 <= q[1] < empty.shape[1] and empty[q] and q not in spot]
        if len(spot) <= most:
            found.update(spot)
    return sorted(found)


def plug(image):
    """Chiude i forellini col colore del vicino piu' prossimo."""
    shown = image[..., 3] > 0.5
    spots = pins(shown)
    if spots:
        dy, dx, _ = nearest(shown)
        ys, xs = np.array(spots).T
        image[ys, xs] = image[ys + dy[ys, xs], xs + dx[ys, xs]]
    return len(spots)


def build_parts(src):
    # Lo sfondo rimasto fra le orecchie, fra il ramo e l'orecchio, fra il braccio e la coscia.
    wipe(src, [(83, 58), (91, 58), (91, 71), (81, 77), (81, 70)], [(59, 73), (64, 73), (68, 83), (62, 83)], [(142, 206), (149, 206), (149, 213), (142, 213)], [(66, 224), (74, 224), (74, 234), (66, 234)])
    plug(src)
    # Il filo chiaro rimasto sull'orlo della riga nera.
    shown = src[..., 3] > 0.5
    empty = patches(~shown)
    outside = max(empty, key=lambda patch: patch.sum())
    dy, dx, _ = nearest(shown)
    for hole in empty:      # un pixel bucato in mezzo a un osso o a un fiore
        if hole.sum() < 4 * RES * RES:
            ys, xs = np.nonzero(hole)
            src[ys, xs] = src[ys + dy[ys, xs], xs + dx[ys, xs]]
    halo = shown & near_to(outside, 1.4) & (src[..., :3].min(-1) > 0.16) & (np.ptp(src[..., :3], axis=-1) < 0.12)
    src[halo, :3] = np.array(INK) / 255.0
    r, g, b = src[..., 0], src[..., 1], src[..., 2]
    wood = (r - g > 0.05) | (b - g > 0.0) | (np.minimum(np.minimum(r, g), b) > 0.68)
    twig = ((poly_mask(BRANCH_NEAR) > 0.5) & wood) | (poly_mask([(136.5, 32.5), (142, 30.8), (145, 30.5), (145, 33.5), (142, 35), (136.5, 36)]) > 0.5)
    arm_area = (poly_mask(ARM_NEAR) > 0.5) & ~rig_cut.area_of(FAR_TOES)
    whole = src.copy()
    new = lambda name, *bones: Part(name, bones or [name], BLOCK, INK).reach(outlined=True, line=3.6)
    tail = Part("tail", TAIL, BLOCK, INK)
    puff = new("puff", "scut").fill(smooth_shape([(164, 164), (166, 154), (176, 154), (184, 162), (180, 172), (168, 174)]), LEAF_DARK)
    # La zampa dietro lontana e' quella vicina, spostata e girata: se ne vedono solo la coscia davanti e la punta di due unghie.
    thigh_f, foot_f = new("thigh_far", "hf1"), new("foot_far", "hf3")
    shank_f = new("shank_far", "hf2").fill(smooth_shape([(108, 203), (111, 196.5), (118, 194.5), (127, 193), (135, 191.5), (142, 194), (143.5, 200), (139, 205.5), (130, 206.5), (120, 209), (112, 209)]), (122, 121, 74))
    foot_f.reach(outlined=False).under = moved(cut(whole, FOOT_NEAR), -50, -5, (0.8, 0.82, 0.8))
    round_end = [(148, 208), (147, 191), (149, 180), (150, 165), (152, 158), (157, 153.5), (165, 153.5), (171, 157), (175.5, 163), (177, 175), (175, 190), (170, 199), (170, 206), (165, 212), (155, 213)]
    thigh_f.under = moved(rotated(cut(whole, round_end), (150, 212), -30), -46, -7, (0.76, 0.77, 0.62))
    # Verso la parte che si vede il colore sale fino al suo, senza una riga in mezzo.
    thigh_f.under[..., :3] = np.clip(thigh_f.under[..., :3] * (1 + 0.3 * step(127, 114, grid()[0]))[..., None], 0, 1)
    arm_f = new("arm_far", "ff1", "ff2", "ff3").fill(smooth_shape([(71, 158), (74, 140), (84, 122), (96, 116), (104, 124), (99, 138), (90, 150), (88, 160)]), SKIN_DARK)
    belly = new("belly", "body", "chest").fill(smooth_shape([(112, 140), (120, 118), (136, 112), (147, 122), (153, 137), (169, 150), (176, 166), (172, 184), (152, 188), (134, 182), (120, 166)]), OLIVE)
    shank = new("shank_near", "hn2").fill(smooth_shape([(151, 209), (153, 201), (162, 199), (172, 199), (180, 196), (187, 194), (192, 198), (193.5, 204), (190, 210), (184, 211), (176, 209), (168, 214), (156, 215)]), SKIN_DARK)
    foot = new("foot_near", "hn3")
    thigh = new("thigh_near", "hn1")
    # La criniera e' un pezzo solo, intera anche dietro la maschera e sotto il braccio: chiara sopra, scura sotto, a foglie.
    mane = new("mane", "chest", "mane1", "mane2", "mane3").fill([(98, 82), (84, 88), (76, 98), (80, 102), (71, 110), (77, 114), (69, 124), (77, 127), (71, 138), (80, 138), (79, 147), (88, 144), (92, 152), (100, 150), (112, 158), (121, 156), (126, 149), (130, 153), (135, 145), (140, 141), (144, 132), (138, 116), (126, 98), (114, 90)], LEAF_DARK)
    mane.fill([(112, 82), (99, 83), (88, 87), (80, 95), (86, 97), (79, 105), (89, 106), (84, 114), (92, 114), (89, 123), (98, 120), (100, 129), (106, 125), (110, 132), (115, 127), (119, 135), (124, 128), (129, 134), (133, 125), (140, 127), (140, 114), (126, 98)], LEAF)
    for curl, tone in (([(92, 97), (96, 94), (100, 97), (98, 101)], 0), ([(88, 110), (92, 107), (96, 110), (94, 114)], 0), ([(97, 108), (101, 105), (104, 108), (102, 112)], 0), ([(84, 121), (88, 119), (91, 122), (89, 126)], 1), ([(94, 134), (98, 131), (102, 134), (100, 139)], 1), ([(84, 134), (88, 131), (91, 134), (89, 138)], 1), ([(122, 142), (126, 139), (129, 142), (127, 146)], 1), ([(114, 143), (118, 140), (121, 143), (119, 147)], 1)):
        mane.stroke([(x, y + 1.4) for x, y in curl[:3]], 1.8, (112, 168, 50) if not tone else (78, 124, 54)).stroke(curl, 1.3, (18, 42, 34))
    arm = new("arm_near", "fn1", "fn2", "fn3").fill(smooth_shape([(113, 134), (111, 123), (116, 114), (125, 112), (133, 116), (136, 126), (134, 140)]), SKIN)
    # In cima un filo di foglia scura, come nel disegno: la riga nera spunterebbe dalla criniera quando il braccio gira.
    arm.reach(outlined=False).stroke([(112.5, 131), (111, 123), (116, 114), (125, 112), (133, 116), (135.5, 126)], 1.2, (24, 50, 38))
    tuft = new("tuft", "chest")
    ear_f = new("ear_far", "ear_far", "ear_tip_far").fill(smooth_shape([(66, 78), (74, 76), (84, 76), (84, 86), (76, 91), (68, 88)]), SKIN_DARK)
    ear_n = new("ear_near", "ear_near", "ear_tip_near").fill(smooth_shape([(86, 78), (94, 74), (104, 76), (100, 86), (92, 90), (86, 87)]), SKIN_DARK)
    branch_f = new("branch_far", "bf1", "bf2", "bf3", "bf4", "bf5").fill(smooth_shape([(58, 84), (64, 80), (71, 86), (70, 95), (62, 96)]), (74, 50, 40))
    # Sotto il ramo che le passa davanti l'orecchia e' intera: verde in cima, chiara in mezzo, scura sotto.
    ear_n.fill([(88, 80), (90, 72), (96, 62), (106, 50), (117, 39), (124, 31), (134, 27), (148, 24), (148, 36), (154, 40), (140, 52), (126, 60), (114, 66), (106, 76), (100, 82)], (150, 155, 88))
    ear_n.fill([(112, 48), (124, 31), (134, 27), (148, 24), (148, 36), (154, 40), (140, 52), (128, 54), (122, 50), (118, 54)], (88, 143, 50))
    ear_n.fill([(100, 82), (108, 71), (116, 62), (128, 57), (140, 50), (140, 54), (126, 61), (114, 67), (106, 77)], (60, 88, 58))
    ear_n.fill([(92, 78), (99, 65), (106, 55), (111, 51), (110, 58), (102, 68), (97, 78)], (186, 180, 128))
    mask = new("mask", "head").fill([(82, 80), (92, 80), (100, 90), (100, 98), (88, 97)], (208, 204, 200))
    branch_n = new("branch_near", "bn1", "bn2", "bn3", "bn4", "bn5")
    rig_cut.share(src, [(tail, CHAIN), (branch_n, twig), (mask, MASK), (branch_f, BRANCH_FAR), (ear_n, EAR_NEAR), (ear_f, EAR_FAR), (tuft, TUFT), (arm, arm_area), (mane, MANE), (thigh, THIGH_NEAR), (foot, FOOT_NEAR), (shank, SHANK_NEAR), (belly, None), (arm_f, ARM_FAR), (thigh_f, THIGH_FAR), (foot_f, FAR_TOES), (puff, PUFF)], INK_MAX, 3.9, even=0.6)
    green = lambda c: (c[..., 1] > c[..., 0] + 0.05) & (c[..., 1] > c[..., 2] + 0.05) & (c[..., 1] > 0.2)
    x, y = grid()
    link = poly_mask([(130, 33.2), (142.5, 31.3), (143, 33.6), (137, 35.6), (130, 36)]) > 0.5      # il rametto fino all'ultimo bocciolo
    give(src, branch_n, ear_n, lambda c: green(c) & ~link)
    ear_n.real[..., 3] *= ~link
    src[link & ((src[..., 0] < 0.24) | green(src[..., :3])), :3] = (0.28, 0.17, 0.12)
    branch_n.take_mask(src, link)
    # Attorno alla radice del ramo: gli spini di riga che non sono suoi.
    far_off = ~near_to((branch_n.real[..., 3] > 0.5) & (src[..., :3].max(-1) > 0.24), 1.2) & (y > 70) & (y < 98) & (x < 112)
    left = (x - 90) * 1.35 + (y - 88) < 0
    give(src, branch_n, mask, lambda c: far_off & left & (y > 80))
    give(src, branch_n, ear_n, lambda c: far_off & (y <= 80))
    give(src, branch_n, mane, lambda c: far_off & ~left & (y > 80))
    give(src, mask, ear_f, lambda c: green(c) & (y < 82))
    give(src, mask, mane, green)
    rim = poly_mask([(82, 58), (91.5, 58), (92, 66), (89.5, 82), (82, 82)]) > 0.5      # il contorno fra le due orecchie
    neat(src, branch_n, (ear_n, ear_f, mask, mane), 1.8, teal=True, keep=rim)
    neat(src, mask, (ear_n, ear_f), 1.0, 1.4, keep=rim)
    neat(src, mask, (branch_f, tuft, mane))
    neat(src, tuft, (arm, mane), 1.2, 1.4)
    neat(src, arm, (mane, belly), 1.6)
    neat(src, arm, (thigh_f,), 2.4, 4.5)
    neat(src, thigh, (shank,), 1.6)
    inner = ~near_to(outside, 3.6)
    rig_cut.touch_up(src, shank, [(168, 198), (180, 198), (180, 207), (168, 209)], SKIN_DARK, lambda c: inner & (green(c) | (c.max(-1) < 0.45)))
    rig_cut.touch_up(src, ear_n, [(124, 33), (146, 27), (147, 38), (128, 42)], (88, 143, 50), lambda c: inner & (branch_n.real[..., 3] < 0.5) & (c.max(-1) < 0.45))
    rig_cut.touch_up(src, arm, [(124, 112), (134, 112), (134, 124), (124, 124)], SKIN_DARK, lambda c: c.max(-1) < 0.42)
    rig_cut.touch_up(src, belly, [(138, 168), (151, 168), (151, 182), (138, 182)], OLIVE, lambda c: c[..., 0] > 0.55)
    # Le unghie della zampa lontana: i colori della copia, cosi' quella che si vede e quella nascosta sono una sola.
    toes = (foot_f.real[..., 3] > 0.5) & (foot_f.under[..., 3] > 0.5)
    src[toes, :3] = foot_f.under[toes, :3]
    parts = [puff, shank_f, foot_f, thigh_f, arm_f, belly, shank, foot, thigh, mane, arm, tuft, ear_f, ear_n, branch_f, mask, branch_n]
    # Gli occhi sono luci dietro al legno: chiusi, resta una fessura quasi dritta.
    for name, shape, slit in (("lid_far", [(59, 109), (60.5, 105.5), (63.5, 107.5), (66, 114), (65, 117.5), (62, 117), (59.5, 113.5)], [(60.8, 115.4), (64.6, 116.2)]),
                              ("lid_near", [(73.5, 113), (77, 108), (84, 105.5), (91.5, 105.5), (91.8, 111), (88.5, 116), (81, 118.3), (74.5, 118.5)], [(75.8, 116.6), (82, 115.8), (89.2, 112.8)])):
        lid = Part(name, [name], BLOCK / 2, INK).fill(smooth_shape(shape), (205, 200, 196))
        parts.append(lid.stroke(slit, 1.9, (38, 22, 16)))
    # La coda sta davanti a tutto: quando punge gli passa sopra la maschera.
    parts.append(tail)
    rig_dots.sweep(src, parts)
    # Anche i tagli ne lasciano: alla fine si chiudono nel disegno, e pezzo per pezzo col colore che c'e' li'.
    plug(src)
    for part in parts:
        if part.real is not None:
            spots = pins(part.real[..., 3] > 0.5)
            if spots:
                mine = np.zeros(src.shape[:2], bool)
                mine[tuple(np.array(spots).T)] = True
                part.take_mask(src, mine & (src[..., 3] > 0.5))
    return parts


def weigh(part, w):
    name = part.name
    if name == "belly":
        front = step(158, 126, w.x)
        w.put("chest", front).put("body", 1 - front)
    elif name == "mane":
        out = step(130, 160, w.x)
        down = step(104, 116, w.y)
        tip = step(138, 160, w.y) * step(136, 122, w.x)
        w.put("mane1", out * (1 - down)).put("mane2", out * down).put("mane3", tip * (1 - out)).put("chest", (1 - out) * (1 - tip))
    elif name.startswith("arm"):
        w.leg(part.bones, -12.0, 5.0)
    elif name == "tail":
        w.chain(part.bones, 9.0)
    else:
        w.chain(part.bones, 7.0)


def clips():
    return rig_bunny_sting.clips(Four(BONES, hip=(160, 176), shoulder=(108, 140), middle=(130, 150)))
