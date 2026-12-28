"""Ricetta della sfinge, stadio 1: un leoncino che spunta da un blocco di pietra. Il blocco e' duro e non si
piega: si muovono la testa, le zampe e la coda. Si sforna con python3 tools/rig_bake.py sfinge."""

import rig_moves
import rig_sphinx_block
import numpy as np

from rig_core import RES, Part, near_to, nearest, smooth_shape, step
from rig_cut import erase
from rig_four import Four

NAME = "sfinge_1"
PICTURE = "sfinge_1"
CRUMBS = 6      # granelli staccati da togliere (pixel dello sprite)
BLOCK = 1.0
INK = (14, 10, 6)
INK_MAX = 0.13
SPUR = 5.0
TIDY = True
FUR, FUR_DARK = (240, 199, 114), (176, 134, 72)

BONES = [
    ("body", None, (150, 176), (110, 150)),
    ("hips", "body", (178, 176), (205, 170)),
    ("chest", "body", (130, 176), (95, 176)),
    ("head", "chest", (76, 146), (30, 146)),
    ("ear_far", "head", (30, 106), (20, 86)),
    ("ear_near", "head", (88, 106), (102, 94)),
    ("lid_far", "head", (25, 122), (25, 147)),
    ("lid_near", "head", (71, 126), (71, 150)),
    ("tail1", "hips", (204, 184), (224, 188)),
    ("tail2", "tail1", (224, 188), (252, 174)),
    ("fn1", "chest", (122, 166), (120, 200)),
    ("fn2", "fn1", (120, 200), (116, 220)),
    ("fn3", "fn2", (116, 220), (92, 246)),
    ("ff1", "chest", (68, 184), (68, 202)),
    ("ff2", "ff1", (68, 202), (66, 214)),
    ("ff3", "ff2", (66, 214), (44, 232)),
    ("hn1", "hips", (184, 170), (190, 200)),
    ("hn2", "hn1", (190, 200), (188, 214)),
    ("hn3", "hn2", (188, 214), (164, 234)),
    ("hf1", "hips", (136, 170), (137, 192)),
    ("hf2", "hf1", (137, 192), (135, 204)),
    ("hf3", "hf2", (135, 204), (111, 221)),
]
ROLES = rig_moves.ROLES
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("ear_near", 0.3, 190.0, 12.0), ("ear_far", 0.3, 190.0, 12.0), ("tail1", 0.4, 110.0, 10.0), ("tail2", 0.7, 80.0, 8.0)]

HEAD = [(12, 101), (13, 88), (20, 83), (30, 83), (38, 88), (42, 98), (43, 110), (48, 111), (60, 106), (68, 100), (80, 98), (86, 93), (97, 91), (106, 95), (110.5, 104), (110.5, 116), (105, 126), (98, 129.5), (98, 150),
        (94, 161), (80, 170), (66, 178.5), (54, 184), (42, 183), (32, 178), (28, 170), (21, 165), (20, 155), (16, 146), (17, 138), (20, 130), (18, 120), (19, 113), (13, 103)]
FRONT = [(100, 178), (103, 171), (112, 161), (124, 153.5), (130, 153), (134, 155.5), (137, 160), (139.3, 166), (139.2, 190), (139.6, 200), (139.6, 208), (138.5, 213), (138, 222), (137, 230), (136, 238), (129, 247), (106, 257), (84, 256), (67, 248), (66.5, 237),
         (70, 229), (76, 224.5), (84, 219.5), (88, 219), (97.5, 209), (98, 206), (101, 204.5), (104, 203), (103, 198.5), (100.6, 191)]
FRONT_FAR = [(47.5, 198.5), (53, 196), (57, 198), (60, 199.5), (63, 203), (66, 202.5), (70, 200.5), (76, 200), (82, 200.5), (86, 204.5), (88, 211), (88, 219), (84, 219.5), (76, 224.5), (70, 229), (66.5, 237), (64, 240), (52, 241), (38, 238), (28, 233), (20, 227), (20, 220), (24, 212), (30, 205), (38, 203.5), (45, 202)]
HIND = [(159.4, 166), (156.5, 170), (154, 178), (153, 186), (154, 193), (157, 198), (159.5, 202), (157, 205), (153, 207.5), (149.5, 211), (146.5, 217), (146, 222), (142, 226), (149, 236), (164, 242), (186, 243), (207, 231), (215, 220), (213, 207), (205.6, 197),
        (207.6, 191), (208.4, 179), (206.6, 169), (203.5, 163.5), (199, 162), (194, 160), (191.5, 157), (192.5, 153.5), (187, 150.8), (180, 150.8), (172, 152.3), (165, 155.3), (160.8, 159.6), (163.5, 160), (160.5, 164.5)]
TAIL = [(208.4, 179), (212, 178.5), (222, 168), (256, 160), (256, 190), (246, 204), (232, 208), (214, 203), (205.6, 197), (207.6, 191)]
FAR = [(139.6, 207.6), (147, 207.4), (152, 206.4), (152.5, 207.7), (149.5, 211), (146.5, 217), (146, 222), (137.5, 222), (138.5, 213)]     # l'ombra sotto la pancia: e' il calcagno della zampa lontana
# Lo sfondo rimasto nel ritaglio, fra una zampa e l'altra.
HOLES = [[(83, 217), (90, 204.6), (98, 207), (98, 210), (93, 218), (86, 220)], [(62, 237), (68, 233), (68, 239), (62, 239)], [(136, 221), (147, 217.6), (147, 223), (136, 223)]]
STONE, SIDE_STONE, EARTH, SHADE = (162, 147, 123), (119, 108, 94), (75, 56, 40), (62, 57, 51)
RUMP = [(26, 184), (30, 194), (36, 198), (50, 196.5), (60, 198.5), (66, 201), (78, 199), (90, 202), (104, 204.6), (122, 206), (140, 206.6), (156, 205), (172, 206.4), (194, 204), (205, 196), (208.6, 182), (207.6, 166), (200, 153)]


def paint_block(body):
    """La pietra che sta sotto la testa e le zampe: gli stessi sassi larghi e gli stessi toni di quella che si vede."""
    body.fill([(9, 86), (113, 86), (113, 206), (60, 199), (32, 196), (12, 180)], STONE)
    for shape, color in [([(9, 84), (15, 86), (17, 104), (14, 132), (9, 134)], (92, 85, 74)), ([(44, 97), (78, 97), (72, 111), (59, 119), (46, 116)], (190, 167, 134)), ([(86, 102), (112, 102), (112, 128), (92, 132), (84, 120)], (180, 167, 143)),
                         ([(24, 128), (44, 126), (48, 148), (30, 154), (22, 148)], (148, 135, 114)), ([(64, 130), (90, 135), (86, 154), (70, 158), (58, 148)], (166, 153, 130)), ([(92, 136), (112, 131), (112, 158), (98, 164), (90, 156)], (174, 160, 137)),
                         ([(30, 157), (56, 152), (66, 162), (52, 174), (32, 172)], (142, 130, 110))]:
        body.fill(shape, color)
    for line in [[(24, 98), (46, 99.5), (72, 100), (112, 100.5)], [(22, 126), (46, 124), (62, 128), (90, 133), (112, 129)], [(20, 154), (48, 150), (68, 160), (90, 156), (100, 165)]]:
        body.stroke(line, 1.2, (122, 111, 95))
    body.fill([(14, 176), (52, 175), (74, 164), (92, 168), (100, 186), (104, 203), (60, 199), (32, 196)], SHADE)
    for shape in ([(33, 170), (48, 172), (45, 187), (40, 194), (35, 193), (32, 186)], [(56, 174), (70, 170), (66, 186), (62, 196), (56, 190), (53, 182)], [(74, 170), (88, 172), (96, 182), (86, 194), (78, 190)]):
        body.fill(shape, (108, 99, 86))
    # Il fianco dietro le zampe: grigio in alto, terra in basso, come il pezzo che si vede in mezzo.
    body.fill([(113, 140), (206, 140), (210, 170), (207, 194), (196, 205), (112, 206), (103, 203), (102, 176)], SIDE_STONE)
    body.fill([(112, 188), (138, 187), (160, 189), (208, 184), (206, 196), (194, 205), (110, 206)], EARTH)
    body.fill([(112, 197), (138, 195), (160, 197), (208, 192), (204, 198), (194, 205), (110, 206)], (92, 67, 46))
    body.stroke(RUMP, 4.6)


def tidy_edges(src, parts):
    """Lungo un taglio, il filo scuro sfumato di chi sta davanti resterebbe a chi sta dietro, come una seconda riga: prende il
    colore della pelle li' accanto."""
    masks = [part.real[..., 3] > 0.5 for part in parts]
    for k, part in enumerate(parts[:-1]):
        front = np.any(masks[k + 1:], 0)
        edge = masks[k] & near_to(front, 1.7)
        clean = masks[k] & ~near_to(front, 1.9)
        dy, dx, far = nearest(clean)
        ys, xs = np.nonzero(edge & (far < 3 * RES))
        src[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
        part.real[..., :3] = src[..., :3]


def build_parts(src):
    erase(src, *HOLES)
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=False, grow=0.0, keeps=True)
    # I puntini arancioni dello sfondo rimasti fuori dal contorno.
    rgb, whole = src[..., :3], src[..., 3] > 0.5
    src[whole & near_to(~whole, 2.6) & (rgb[..., 0] > 0.3) & (rgb[..., 0] - rgb[..., 2] > 0.12), 3] = 0.0
    everything = [(0, 0), (256, 0), (256, 256), (0, 256)]
    tail = new("tail", ["tail1", "tail2"]).take(src, TAIL)
    tail.fill(smooth_shape([(192, 181), (204, 178), (214, 184), (213, 192), (204, 195), (192, 194)]), (98, 70, 47), 4.6)

    hf = new("hind_far", ["hf1", "hf2", "hf3"]).take(src, FAR)
    hf.fill(smooth_shape([(120, 168), (134, 160), (148, 168), (148, 186), (143, 200), (142, 213), (136, 221), (122, 226), (106, 226), (101, 219), (103, 211), (112, 206), (121, 201), (119, 186)]), (78, 58, 41), 4.6)
    hf.fill(smooth_shape([(122, 170), (134, 163), (145, 170), (144, 184), (134, 190), (123, 184)]), (126, 97, 56))
    hf.fill(smooth_shape([(108, 209), (120, 206), (132, 208), (132, 213), (110, 214)]), (84, 78, 72))
    for x in (105, 113, 122):
        hf.fill(smooth_shape([(x - 3, 213), (x + 1, 209.5), (x + 4, 212), (x + 1, 216), (x - 2, 216.5)]), (132, 121, 102))
    for x in (109.5, 118.5):
        hf.stroke([(x + 1.5, 211), (x - 0.5, 216), (x - 0.5, 224)], 1.6)

    ff = new("front_far", ["ff1", "ff2", "ff3"]).take(src, FRONT_FAR)
    ff.fill(smooth_shape([(51, 204), (54, 188), (66, 178), (80, 182), (83, 198), (81, 212), (79, 224), (72, 230), (62, 233.5), (50, 220)]), (101, 73, 48), 4.6)
    ff.fill(smooth_shape([(51, 205), (54, 189), (65, 180), (74, 184), (76, 200), (70, 214), (56, 214)]), (109, 101, 91))

    hn = new("hind_near", ["hn1", "hn2", "hn3"]).take(src, HIND)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).take(src, FRONT)
    head = new("head", ["head", "ear_near", "ear_far"]).take(src, HEAD)
    body = new("body", ["chest", "body", "hips"])
    paint_block(body)
    body.take_rest(src, everything, [tail, hf, ff, hn, fn, head])
    parts = [tail, hf, ff, body, hn, fn, head]
    tidy_edges(src, parts)

    # Le palpebre coprono anche il giro nero dell'occhio e si chiudono con una riga quasi dritta: palpebre di pietra.
    far = new("lid_far", ["lid_far"])
    far.fill(smooth_shape([(18.6, 131), (21, 124), (25, 122), (29, 125), (32, 133), (32, 142), (28.5, 148), (24, 147), (20, 141)]), FUR)
    far.fill(smooth_shape([(20, 135), (31.5, 134), (31.5, 140), (20.5, 140.5)]), FUR_DARK)
    far.stroke([(19.6, 140), (25.5, 141.2), (32, 139.4)], 1.8)
    near = new("lid_near", ["lid_near"])
    near.fill(smooth_shape([(56, 143), (58.5, 134), (66, 126), (75, 124.4), (83, 128), (86, 136), (82.5, 145), (74, 151), (62, 152), (57, 149)]), FUR)
    near.fill(smooth_shape([(58, 139), (71, 138.6), (85, 135), (84.6, 141), (72, 144.4), (58, 145)]), FUR_DARK)
    near.stroke([(57, 144.4), (70, 144.6), (85.4, 140.4)], 2.0)
    return parts + [far, near]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        # La pietra e' tutta del corpo; solo l'attacco delle zampe segue petto e bacino.
        back = step(168, 206, x) * step(146, 164, y) * 0.8
        front = step(150, 116, x) * step(150, 200, y) * 0.5
        w.put("hips", back).put("chest", front).put("body", 1 - back - front)
    elif part.name == "tail":
        w.chain(part.bones, 3.0)
    elif part.name == "head":
        near = step(82, 92, x) * step(124, 108, y) * 0.9
        far = step(46, 34, x) * step(112, 98, y) * 0.9
        w.put("ear_near", near).put("ear_far", far).put("head", 1 - near - far)
    else:
        w.leg(part.bones, *((-9.0, 4.0) if part.name == "front_near" else (-5.0, 2.0)))




def clips():
    return rig_sphinx_block.clips(Four(BONES, down=26.0, splay=(38.0, 27.0, -10.0, -8.0)))
