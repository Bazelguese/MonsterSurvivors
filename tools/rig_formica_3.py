"""Ricetta della formica corazzata, stadio 3: il soldato. Un testone di pietra a cuore piu' pesante di tutto il resto, due mandibole di
pietra come una tagliola, un collo sottile, una piastra a spunzoni sulla schiena e sei zampe alte. Si sforna con python3 tools/rig_bake.py formica_3."""

import rig_ant
import rig_ant_soldier
import rig_bug
import rig_cut
import rig_dots
from rig_core import Part, ellipse, smooth_shape, step
from rig_four import Four

NAME = "formica_3"
PICTURE = "formica_3"
BLOCK = 2.8
INK = (0, 0, 0)
INK_MAX = 0.075              # la pancia e' quasi nera: piu' su la sua pelle passerebbe per contorno
SPUR = 9.0
TIDY = True
STONE, SHADE = (126, 88, 75), (80, 58, 50)
GREEN, OLIVE = (108, 158, 63), (50, 74, 30)
TEAL, GREY, MOSS = (0, 70, 54), (75, 89, 69), (73, 82, 59)
NIGHT, FAR = (10, 34, 24), (0, 56, 43)          # la pancia, e le zampe dell'altro lato
ROLES = {**rig_bug.ROLES, "prowl": "incede"}      # da élite

BONES = [
    ("body", None, (166, 204), (166, 168)),
    ("hips", "body", (200, 196), (240, 194)),
    ("rump", "body", (202, 200), (214, 200)),
    ("chest", "body", (170, 192), (146, 176)),
    ("neck", "chest", (136, 172), (128, 146)),
    ("head", "neck", (134, 134), (104, 70)),
    ("ear_near", "head", (134, 68), (152, 55)), ("ear_near2", "ear_near", (152, 55), (180, 55)),
    ("ear_far", "head", (70, 70), (54, 60)), ("ear_far2", "ear_far", (54, 60), (18, 54)),
    ("lid_near", "head", (117, 94), (117, 108)),
    ("jaw_near", "head", (118, 125), (40, 170)), ("jaw_far", "head", (66, 112), (16, 170)),
    ("fn1", "chest", (152, 188), (151, 208)), ("fn2", "fn1", (151, 208), (146, 240)), ("fn3", "fn2", (146, 240), (130, 248)),
    ("ff1", "chest", (120, 186), (113, 208)), ("ff2", "ff1", (113, 208), (107, 232)), ("ff3", "ff2", (107, 232), (90, 241)),
    ("mn1", "chest", (178, 190), (181, 210)), ("mn2", "mn1", (181, 210), (184, 240)), ("mn3", "mn2", (184, 240), (198, 247)),
    ("mf1", "chest", (178, 190), (181, 210)), ("mf2", "mf1", (181, 210), (184, 238)), ("mf3", "mf2", (184, 238), (194, 244)),
    ("hn1", "rump", (206, 192), (217, 208)), ("hn2", "hn1", (217, 208), (231, 235)), ("hn3", "hn2", (231, 235), (250, 238)),
    ("hf1", "rump", (206, 192), (217, 208)), ("hf2", "hf1", (217, 208), (231, 233)), ("hf3", "hf2", (231, 233), (247, 236)),
]
LEGS = [("fn1", "fn2", "fn3", 1), ("ff1", "ff2", "ff3", 1), ("mn1", "mn2", "mn3", -1), ("mf1", "mf2", "mf3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("ear_near", 0.14, 170.0, 11.0), ("ear_near2", 0.26, 130.0, 10.0), ("ear_far", 0.14, 170.0, 11.0), ("ear_far2", 0.26, 130.0, 10.0)]

EAR_FAR = [(12, 46), (40, 46), (58, 54), (64, 58), (71, 64), (73.4, 70), (72.6, 72.4), (68, 73), (60, 71), (40, 62), (12, 62)]
EAR_NEAR = [(131.4, 68), (134, 63), (138, 59), (143, 54), (150, 50), (179, 50), (181.4, 53), (181.4, 58), (179, 60.4), (152, 60.4), (147, 61), (143, 65), (138, 69), (134, 71), (131, 70)]
JAW_FAR = [(0, 120), (36, 106), (62, 103), (69.8, 106), (70, 112), (66, 114.6), (65.4, 122), (65, 134), (58, 136), (46, 142), (38, 153), (28, 160), (28, 178), (0, 178)]
JAW_NEAR = [(105.4, 117), (124, 117), (129, 121), (131, 126), (131, 142), (122, 158), (113, 170), (100, 181), (70, 190), (40, 186), (34, 177), (34, 158), (59, 157), (59, 144), (84, 144), (96, 141.6), (102.4, 137.4), (105.4, 134)]
HEAD = [(62, 0), (200, 0), (200, 60), (187, 90), (165, 118), (157, 124), (146, 128), (138, 138), (133, 141), (131, 141), (131, 117), (105, 117), (105.4, 134), (102, 139), (66, 140), (65.4, 114.6), (70, 112), (69.8, 106), (62, 103)]
THORAX = [(157, 124), (146, 128), (138.4, 138), (139, 146), (142, 155), (146, 166), (145, 171), (140, 174), (131, 177), (118, 177.4), (122, 183), (123, 190), (128.6, 201), (130, 218), (191, 218), (197, 204), (198, 186), (204, 166), (204, 100), (170, 100)]
FN = [(142.4, 193), (146, 190), (148.6, 186.4), (153, 186.4), (156, 191), (159.6, 194), (159.6, 206), (157, 210), (157, 226), (153.6, 240), (153.6, 256), (124, 256), (126, 245), (136, 239), (139.6, 232), (140, 212), (142.4, 205)]
MN = [(169, 197), (171.4, 191), (172.4, 188.6), (180, 188.6), (183, 193), (186, 198), (187, 205), (190.4, 209), (190.4, 236), (199, 241), (200, 253), (178, 253), (174, 244), (174, 222), (174, 212), (169.4, 209)]
HN = [(194.6, 200), (196.6, 193), (198.6, 184), (206, 183), (212, 188), (215, 193), (218.6, 199), (224, 200), (232, 214), (238, 228), (240, 230), (256, 230), (256, 245), (228, 245), (218, 226), (212, 217), (212, 206), (206, 211), (198, 210)]
GASTER = [(197, 170), (197, 186), (196.5, 196), (194, 203), (190.6, 204), (190.6, 230), (225, 236), (238, 233), (256, 226), (256, 158), (205, 158)]
FF = [(82, 248), (84, 236), (98, 228), (100, 204), (106, 198), (108, 186), (114, 180), (121, 180), (122, 189), (126, 197), (128.6, 201), (125, 209), (119, 224), (114, 248)]


def build_parts(src):
    # Il lampo dell'occhio nel disegno e' rimasto bucato: gli si ridà il suo bianco. E via due granelli chiari fra le zampe e sotto il muso.
    spot = rig_cut.area_of([(111, 96), (120, 96), (120, 106), (111, 106)]) & (src[..., 3] < 0.9)
    src[spot] = (0.8, 0.87, 0.74, 1.0)
    rig_cut.erase(src, [(94, 135.4), (101.6, 135.4), (101.6, 139.6), (94, 139.6)], [(189.6, 229.6), (194, 229.6), (194, 235), (189.6, 235)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(shade=0.97, line=5.0)
    leg = lambda name: new(name, [f"{name}{k}" for k in (1, 2, 3)])
    ear_near, ear_far = new("ear_near", ["ear_near", "ear_near2"]), new("ear_far", ["ear_far", "ear_far2"])
    jaw_near, jaw_far = new("jaw_near", ["jaw_near"]), new("jaw_far", ["jaw_far"])
    head, neck, thorax, gaster = new("head", ["head"]), new("neck", ["neck", "chest"]), new("thorax", ["chest"]), new("gaster", ["hips"])
    fn, mn, hn, ff, hf, mf = (leg(n) for n in ("fn", "mn", "hn", "ff", "hf", "mf"))
    # Sotto le antenne l'elmo continua, e sotto la mandibola il labbro.
    head.fill([(144, 48), (185, 48), (185, 63), (144, 63)], SHADE)
    head.fill([(129, 72), (131, 64), (140, 55), (147, 52), (147, 64), (138, 72)], INK)
    head.fill([(67, 58), (76, 58), (76, 75), (67, 75)], INK)
    head.fill([(103, 108), (131, 108), (131, 120), (103, 120)], OLIVE, 5.0)
    jaw_far.fill(smooth_shape([(54, 107), (70, 104), (80, 110), (78, 119), (68, 122), (54, 120)]), SHADE, 5.0)
    head.stroke([(133, 119), (133.4, 128), (134, 139)], 4.6)
    # Il collo: un tubo che entra nell'elmo e sotto la piastra.
    neck.fill(smooth_shape([(125, 131), (134, 125), (144, 129), (150, 146), (154, 168), (146, 180), (126, 181), (115, 172), (117, 153)]), TEAL, 5.0)
    neck.fill(smooth_shape([(130, 128), (141, 128), (147, 148), (150, 168), (142, 175), (131, 170), (128, 150)]), GREY)
    thorax.fill(smooth_shape([(139, 152), (136, 142), (142, 133), (150, 128), (160, 129), (170, 136), (168, 148), (150, 155)]), SHADE, 5.0)
    thorax.fill([(142, 184), (192, 184), (194, 206), (180, 214), (142, 208)], MOSS)
    thorax.stroke([(188, 170), (196.6, 180), (196, 196), (190, 208), (182, 214)], 5.0)
    gaster.fill(smooth_shape([(184, 186), (194, 172), (208, 166), (216, 184), (216, 226), (198, 227), (186, 212)]), NIGHT, 5.0)
    gaster.fill([(212, 194), (226, 194), (240, 228), (222, 229), (210, 212)], NIGHT)
    ff.fill(smooth_shape([(107, 192), (111, 179), (122, 175), (133, 184), (131, 199), (121, 209), (110, 206)]), (39, 58, 38), 5.0)
    # Le altre due zampe di la' nel disegno non si vedono: stanno dietro alle compagne di qua, ed escono solo camminando.
    mf.fill([(172, 191), (184, 191), (187, 206), (188, 236), (196, 243), (196, 249), (182, 249), (178, 240), (177, 210), (172, 206)], FAR, 5.0)
    hf.fill([(199, 189), (212, 189), (216, 201), (223, 203), (232, 220), (238, 232), (251, 233), (251, 241), (230, 241), (219, 224), (212, 212), (200, 208)], FAR, 5.0)
    rig_cut.share(src, [(ear_near, EAR_NEAR), (ear_far, EAR_FAR), (jaw_near, JAW_NEAR), (head, HEAD), (jaw_far, JAW_FAR), (fn, FN), (mn, MN), (hn, HN), (gaster, GASTER), (ff, FF), (thorax, THORAX), (neck, None)],
                  ink_max=INK_MAX, wide=7.0, crumb=9.0, even=1.0)
    # La palpebra: chiusa e' una riga corta quasi dritta.
    near = new("lid_near", ["lid_near"])
    near.fill(ellipse(117, 101, 9.4, 7.6), GREEN)
    near.fill([(108, 103), (126, 103), (124, 108.4), (110, 108.4)], OLIVE)
    near.stroke([(109.4, 102.4), (117, 103.4), (124.6, 102)], 3.4)
    parts = [hf, mf, ff, gaster, neck, thorax, hn, mn, fn, jaw_far, head, near, jaw_near, ear_far, ear_near]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    if part.name.startswith("ear"):
        w.chain(part.bones, 5.0)
    elif part.name == "neck":
        low = step(158, 176, w.y)
        w.put("chest", low).put("neck", 1 - low)
    else:
        w.leg(part.bones, -5.0, 2.0)


def clips():
    hull = {"head": [(96, 8), (170, 12), (188, 44), (70, 24), (66, 40), (64, 64), (64, 100), (49, 118), (66, 122), (70, 138), (85, 138), (133, 141), (126, 152)], "chest": [(188, 108), (198, 134), (125, 200), (150, 214), (172, 214)], "hips": [(205, 164), (240, 172), (253, 196), (244, 222), (222, 231), (194, 228)]}
    blades = {"jaw_near": [(36, 178), (52, 188), (74, 188), (96, 181)], "jaw_far": [(8, 168), (16, 176), (26, 172), (3, 150), (12, 130), (32, 113)]}
    return rig_ant_soldier.clips(Four(BONES, down=40.0, splay=(18.0, 14.0, -16.0, -12.0), middle=(168, 176)), rig_ant.Shell(BONES), hull, blades)
