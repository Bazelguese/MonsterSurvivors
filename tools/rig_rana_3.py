"""Ricetta della rana, stadio 3: il rospo enorme seduto, la pancia chiara, la mano aperta e i nastri di vento e d'acqua che gli girano
attorno. I nastri stanno tutti sullo stesso cerchio (centro C): ognuno e' un osso che gira li'. Uno passa davanti alla schiena e finisce
sulla pancia: la sua punta e' un osso a parte, cosi' girando si mette in fila cogli altri. Il corpo e' un pezzo solo, senza collo.
Si sforna con python3 tools/rig_bake.py rana_3."""

import numpy as np

import rig_cut
import rig_moves
import rig_toad_wind
from rig_core import Part, ellipse, near_to, patches, smooth_shape, step
from rig_dots import sweep
from rig_float import Float
from rig_spines import above_ground, stood, swell

NAME = "rana_3"
PICTURE = "rana_3"
BLOCK = 2.0
INK = (8, 9, 12)
SKIN, LIGHT, SHADE, BACK, BELLY, UNDER, TAN = (110, 151, 181), (120, 165, 197), (93, 129, 155), (52, 60, 65), (221, 221, 192), (89, 85, 86), (176, 166, 142)
ROLES = rig_moves.ROLES
LEGS = []
C = (140, 124)

BONES = [
    ("body", None, (140, 222), (140, 150)),
    ("chest", "body", (142, 180), (142, 110)), ("belly", "chest", (112, 188), (106, 110)),
    ("head", "chest", (136, 96), (112, 52)), ("sac", "head", (100, 82), (96, 114)),
    ("lid_near", "head", (140, 63.5), (140, 78)), ("lid_mid", "head", (108, 55), (108, 66)), ("lid_far", "head", (92, 60), (92, 68)),
    ("arm", "chest", (184, 128), (150, 142)), ("hand", "arm", (153, 144), (116, 154)),
    ("farm", "chest", (80, 92), (48, 92)), ("fhand", "farm", (45, 88), (26, 62)),
    ("leg_near", "body", (172, 192), (124, 208)), ("foot_near", "leg_near", (121, 214), (96, 196)),
    ("leg_far", "body", (62, 192), (38, 180)),
    ("air", "body", C, (140, 60)),
    ("r1", "air", C, (45, 50)), ("r1tip", "r1", (112, 7), (166, 15)), ("r2", "air", C, (248, 110)), ("r2tip", "r2", (222, 146), (152, 149)), ("r2top", "r2", (212, 48), (172, 26)),
    ("r3", "air", C, (150, 230)), ("r3tip", "r3", (94, 226), (126, 253)), ("wisp", "r3", (142, 238), (168, 246)),
]
LOOSE = [("r1tip", 0.2, 90.0, 7.0), ("r2top", 0.2, 90.0, 7.0), ("r3tip", 0.25, 90.0, 7.0), ("wisp", 0.4, 80.0, 6.0), ("belly", 0.05, 120.0, 6.0), ("hand", 0.1, 150.0, 11.0), ("fhand", 0.1, 150.0, 11.0)]

R2 = [(166, 20), (205, 30), (256, 80), (256, 140), (240, 157), (222, 161.5), (212, 164.5), (195, 165), (180, 162.5), (163, 156.5), (150, 151.5), (148, 149), (150, 146.5), (170, 145), (190, 142.3), (205, 138), (216, 132), (221, 126), (224, 118), (227, 100), (222, 80), (182, 52), (182, 44)]
ARM = [(155, 131), (159, 121), (168, 114.5), (183, 113), (195, 120), (196, 132), (191, 144), (164, 147), (159, 157), (150, 163), (136, 167), (128, 170), (112, 163), (109, 158), (110, 151), (120, 146), (137, 147), (138.5, 137), (131, 137.5), (128, 131), (131, 125.5), (138, 125.5), (147, 130)]
LEG = [(81, 214), (81, 206), (84, 190), (98, 191), (100, 188), (108, 190), (114, 199), (119, 198), (122, 190), (133, 180), (139, 172), (152, 165), (172, 163.8), (181, 165.2), (188, 171), (191.5, 178), (190, 186), (187, 195), (182.5, 206), (168, 219), (150, 224), (134, 223), (128, 234), (117, 236), (104, 217), (92, 214)]
FARM = [(2, 72), (12, 54), (26, 51), (36, 53), (43, 78), (50, 75), (54, 82), (70, 82), (74, 73), (84, 72), (84, 84), (82, 100), (68, 110), (50, 110), (30, 98), (2, 82)]
LEG_FAR = [(14, 194), (18, 170), (32, 168), (32, 148), (50, 142), (52, 165), (58, 182), (66, 196), (84, 205), (66, 203), (58, 211), (50, 209), (38, 199), (16, 199)]
PALM = [(138.5, 137), (147, 137), (152, 144), (149, 151), (138, 153), (118, 153), (121, 149), (137, 147.5)]
SPOT = (108, 138, 160)
SPOTS = [(204, 140, 2.2, 5.0, -20), (213, 146, 2.0, 4.0, 10), (196, 152, 2.4, 4.4, 15), (206, 158, 2.2, 3.6, 25), (188, 168, 3.0, 2.0, -40), (197, 172, 2.2, 3.4, 30), (180, 190, 4.0, 2.2, -35), (188, 184, 2.0, 3.0, 40), (160, 198, 4.4, 2.2, -20), (174, 202, 3.4, 1.8, -35), (142, 207, 4.0, 1.8, -8), (152, 184, 2.6, 1.8, -30)]
WARTS = [(174, 173, 5.4), (164, 178, 4.6), (130, 200, 4.4)]
AIR_DARK, AIR_PALE = (140, 178, 205), (194, 231, 247)
TRUNK = [(82, 100), (83, 84), (83, 76), (90, 54), (110, 48), (122, 40), (138, 40), (150, 52), (165, 64), (184, 66), (200, 88), (218, 94), (220, 126), (220, 158), (212, 178), (202, 194), (186, 206), (168, 222), (120, 215), (84, 206), (66, 197), (58, 182), (50, 165), (49, 140), (56, 118), (68, 108)]

EDGE = [((52, 208), "leg_far"), ((20, 194), "leg_far"), ((112, 226), "foot_near"), ((124, 233), "foot_near"), ((86, 212), "foot_near"), ((150, 222), "leg_near"), ((166, 219), "leg_near"), ((190, 200), "body"), ((206, 180), "body"), ((218, 160), "body"), ((219, 120), "chest"), ((212, 98), "chest"), ((184, 68), "chest"),
        ((138, 42), "head"), ((112, 50), "head"), ((92, 56), "head"), ((84, 80), "head"), ((84, 100), "sac"), ((54, 125), "belly"), ((51, 150), "belly"), ((60, 180), "belly"), ((86, 203), "body"), ((4, 76), "fhand"), ((12, 58), "fhand"), ((30, 53), "fhand"), ((26, 94), "fhand"), ((60, 109), "farm"), ((112, 158), "hand"), ((130, 168), "hand")]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(line=3.0)
    wind = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=False)
    trunk = Part("trunk", ["body", "chest", "belly", "head", "sac"], BLOCK, INK).reach(line=3.0)
    # Dietro il braccio, la coscia e il nastro la schiena continua tonda, con le sue macchie chiare e le sue verruche.
    trunk.fill(smooth_shape([(150, 120), (184, 108), (213, 108), (218, 120), (221, 134), (223, 149), (221, 160), (215, 169), (208, 179), (199, 189), (188, 201), (174, 210), (156, 217), (138, 219), (120, 217), (104, 211), (100, 196), (130, 170)]), BACK)
    trunk.fill(smooth_shape([(152, 108), (176, 100), (192, 112), (190, 130), (178, 142), (158, 144)]), SKIN)
    trunk.fill(smooth_shape([(152, 118), (161, 132), (163, 148), (157, 164), (146, 178), (130, 189), (108, 192), (104, 176), (130, 150)]), UNDER).fill(smooth_shape([(104, 120), (140, 112), (153, 122), (156, 138), (154, 152), (145, 166), (130, 176), (104, 180)]), BELLY)
    trunk.fill([(66, 188), (110, 188), (122, 200), (118, 214), (84, 206)], UNDER)
    for x, y, wide, tall, turn in SPOTS:
        a = np.linspace(0, 2 * np.pi, 20)
        t = np.deg2rad(turn)
        trunk.fill([(x + wide * np.cos(k) * np.cos(t) - tall * np.sin(k) * np.sin(t), y + wide * np.cos(k) * np.sin(t) + tall * np.sin(k) * np.cos(t)) for k in a], SPOT)
    for x, y, r in WARTS:
        trunk.fill(ellipse(x, y, r, r * 0.9), SKIN).fill(ellipse(x - r * 0.25, y - r * 0.25, r * 0.5, r * 0.42), LIGHT).stroke(ellipse(x, y, r, r * 0.9, 16, -0.6, 2.4), 1.8)
    arm = new("arm", ["arm", "hand"]).fill(smooth_shape([(152, 142), (172, 136), (193, 136), (194, 146), (186, 154), (174, 157), (162, 155), (153, 152)]), BACK).fill(smooth_shape([(153, 141), (172, 136), (184, 138), (178, 147), (164, 150), (154, 149)]), SKIN)
    leg = new("leg_near", ["leg_near", "foot_near"])
    farm = new("farm", ["farm", "fhand"]).fill(smooth_shape([(74, 78), (86, 74), (104, 84), (104, 102), (86, 108), (70, 106)]), SHADE)
    far = new("leg_far", ["leg_far"]).fill(smooth_shape([(46, 150), (60, 146), (74, 160), (82, 178), (82, 192), (74, 200), (64, 197), (56, 186)]), SHADE)
    # Dietro il braccio sono due falci: quella di sotto spunta da dietro a quella di sopra, e tutte e due finiscono a punta.
    r1 = wind("r1", ["r1", "r1tip"]).fill(smooth_shape([(30, 104), (30, 96), (36, 86), (46, 76), (54, 82), (60, 98), (66, 114), (44, 116)]), AIR_DARK).fill(smooth_shape([(31, 104), (31, 97), (37, 87), (47, 77), (42, 88), (37, 100)]), AIR_PALE)
    r1.fill(smooth_shape([(58, 104), (66, 110), (67, 122), (73, 136), (92, 157), (74, 151), (60, 143), (50, 136), (54, 122)]), AIR_DARK)
    r1.fill(smooth_shape([(43, 70), (50, 80), (62, 87), (78, 92), (96, 93), (84, 87), (74, 79), (62, 70)]), AIR_DARK).fill(smooth_shape([(60, 74), (72, 82), (86, 90), (80, 84), (72, 76)]), AIR_PALE)
    r2 = wind("r2", ["r2", "r2tip", "r2top"])
    r3 = wind("r3", ["r3", "r3tip"]).fill(smooth_shape([(206, 181), (198, 176), (186, 176), (170, 181), (182, 184), (190, 190), (194, 200), (204, 194)]), AIR_DARK)
    r3.fill(smooth_shape([(96, 213), (104, 219), (117, 221.5), (133, 220.5), (152, 217), (152, 227), (117, 236), (99, 228)]), AIR_PALE).fill(smooth_shape([(87, 211), (89, 203), (96, 196), (107, 191), (101, 201), (98, 212)]), AIR_PALE)
    wisp = wind("wisp", ["wisp"])
    # Il vento si riconosce dal colore, dove tocca il vuoto: azzurro chiaro, o la riga blu.
    red, blue, there = src[..., 0], src[..., 2], src[..., 3] > 0.5
    pale = there & (((blue > 0.76) & (red > 0.5) & (blue > red + 0.05)) | ((red > 0.84) & (blue > red + 0.02)) | (blue - red > 0.36))
    empty = near_to(~there, 1.5)
    air = np.zeros(pale.shape, bool)
    for patch in patches(pale):
        if patch.sum() > 60 and (patch & empty).any():
            air |= patch
    ink = src[..., :3].max(-1) < 0.16

    def own(points):
        """Il poligono, meno il vento e meno la pancia che ci sta dentro solo perche' il taglio passa largo."""
        area = rig_cut.area_of(points)
        rim = area & near_to(~area, 1.5)
        out = np.zeros(area.shape, bool)
        for patch in patches(area & there & ~ink & (red > blue - 0.02)):
            if (patch & rim).any():
                out |= patch
        return area & ~air & (~out | rig_cut.area_of(PALM))

    bodies = np.any([rig_cut.area_of(p) for p in (ARM, LEG, FARM, LEG_FAR, TRUNK)], 0)
    air |= there & ~ink & (~bodies | (rig_cut.area_of([(130, 217), (170, 217), (170, 226), (130, 226)]) & (red > 0.6) & (blue > 0.6)))
    # La riga scura che il nastro si porta attorno, dove passa sul contorno della schiena, va col nastro: se no resta una spina.
    air |= there & near_to(air, 2.2) & rig_cut.area_of([(216, 118), (232, 118), (232, 163), (214, 163), (218, 152), (217, 134)])
    air |= there & rig_cut.area_of([(216, 160), (228, 160), (228, 167.5), (214, 167.5)])
    low = rig_cut.area_of([(76, 180), (226, 180), (226, 256), (76, 256)])
    small = rig_cut.area_of([(128, 236.5), (137, 236.5), (150, 240), (176, 236), (176, 256), (128, 256)])
    right = (rig_cut.area_of(R2) | rig_cut.area_of([(200, 110), (256, 110), (256, 172), (200, 172)])) & ~low
    for part, where in ((r2, right), (wisp, small), (r3, low & ~small), (r1, ~low & ~right)):
        part.reach(keeps=True, grow=0.0, outlined=False).take_mask(src, air & where)
    rig_cut.share(src, [(arm, own(ARM)), (leg, own(LEG)), (trunk, TRUNK), (farm, FARM), (far, near_to(rig_cut.area_of(LEG_FAR), 4.0) | rig_cut.area_of([(0, 130), (90, 130), (90, 236), (0, 236)]))], 0.16, 3.4, without=air)
    # L'orlo azzurro che il vento lascia sulla pelle.
    for part in (trunk, arm, leg, farm):
        rig_cut.touch_up(src, part, near_to(air, 1.6), BACK, lambda c: c[..., 2] - c[..., 0] > 0.12)
    rig_cut.touch_up(src, trunk, [(116, 126), (155, 126), (155, 152), (140, 154), (116, 152)], BELLY, lambda c: c.max(-1) < 0.8)
    rig_cut.touch_up(src, trunk, [(108, 148), (152, 146), (150, 158), (138, 166), (108, 164)], BELLY, lambda c: c.max(-1) < 0.7)
    # Le briciole di mano, coscia e nastro rimaste sulla schiena.
    rig_cut.touch_up(src, trunk, [(160, 145), (186, 145), (186, 164), (160, 164)], BACK, lambda c: c.max(-1) >= 0)
    rig_cut.touch_up(src, trunk, [(184, 150), (214, 150), (213, 164), (206, 172), (184, 172)], BACK, lambda c: (c.max(-1) < 0.2) | (c[..., 2] - c[..., 0] > 0.2))
    for part in (r1, r2, r3):
        rig_cut.touch_up(src, part, [(0, 0), (256, 0), (256, 256), (0, 256)], AIR_DARK, lambda c: c.max(-1) < 0.62)
    lid = Part("lid_near", ["lid_near"], BLOCK, INK).fill([(127.5, 70), (129, 64.5), (134, 62.5), (147, 62.5), (152, 66), (152, 71), (147, 78), (135, 78), (129, 74)], SHADE).stroke([(129, 72), (140, 73.4), (151, 72)], 3.0)
    lid_mid = Part("lid_mid", ["lid_mid"], BLOCK, INK).fill(ellipse(108.3, 60.3, 5.6, 5.8), SKIN).stroke([(103.5, 62), (108, 62.6), (113.4, 62)], 2.6)
    lid_far = Part("lid_far", ["lid_far"], BLOCK, INK).fill([(88.5, 66.5), (89, 60.5), (92, 59), (95.5, 60), (95.5, 67), (91, 68.5)], SHADE).stroke([(88.5, 65), (95.5, 65.4)], 2.4)
    parts = [r1, r3, wisp, far, farm, trunk, lid_far, lid_mid, lid, leg, arm, r2]
    sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "trunk":
        # Niente collo: la testa sfuma piano nelle spalle; il sacco e la pancia respirano ognuno per conto suo.
        head = step(92, 40, np.hypot((x - 112) / 1.05, y - 62))
        sac = step(1.0, 0.35, np.hypot((x - 97) / 24.0, (y - 97) / 20.0)) * step(80, 90, y)
        belly = step(1.0, 0.3, np.hypot((x - 96) / 76.0, (y - 146) / 58.0)) * (1 - head)
        head, belly = head * (1 - sac), belly * (1 - sac)
        rest = 1 - head - sac - belly
        chest = rest * step(196, 150, y)
        w.put("sac", sac).put("head", head).put("belly", belly).put("chest", chest).put("body", np.maximum(rest - chest, 0))
    elif part.name == "arm":
        w.chain(["arm", "hand"], 6.0)
    elif part.name == "farm":
        w.chain(["farm", "fhand"], 6.0)
    elif part.name == "leg_near":
        own = step(134, 116, x)
        w.put("foot_near", own).put("leg_near", 1 - own)
    elif part.name == "r1":
        tip = step(90, 130, x) * step(40, 30, y)
        w.put("r1tip", tip).put("r1", 1 - tip)
    elif part.name == "r2":
        tip = step(226, 204, x) * step(110, 126, y)
        top = step(226, 200, x) * step(76, 62, y)
        w.put("r2tip", tip).put("r2top", top).put("r2", 1 - tip - top)
    elif part.name == "r3":
        tip = step(222, 236, y) * step(120, 104, x)
        tip = np.maximum(tip, step(238, 246, y))
        w.put("r3tip", tip).put("r3", 1 - tip)


def clips():
    made = rig_toad_wind.clips(Float(BONES, hip=(170, 222), shoulder=(60, 210), middle=(130, 150), late=0.05))
    swell(made, ["head", "chest", "belly"], 0.8)
    # Il vento non si inclina col corpo: resta dritto nel mondo.
    for clip in made.values():
        t = clip["tracks"]
        t["air.giro"] = t.get("air.giro", 0.0) - t["body.giro"]
    above_ground(made, BONES, EDGE, floor=18.0, lying=1.0)
    # E non finisce sotto terra: quando il cerchio si allarga o scatta, si alza.
    for title, clip in made.items():
        t = clip["tracks"]
        at = stood(BONES, t)[1]
        need = np.zeros(len(t["body.y"]))
        for name, far in (("r1", 116.0), ("r2", 116.0), ("r3", 124.0)):
            size = np.asarray(t.get(f"{name}.lungo", 0.0), float)
            need = np.maximum(need, np.where(size > -0.9, (far + 14.0 * np.clip(np.abs(size) / 0.05, 0, 1)) * (1 + size) - 1.0 - at[name][:, 1], 0.0))
        if title in ("cade", "si_rialza", "posa", "stanco"):
            continue
        wide = np.max([np.roll(np.pad(need, 3, mode="edge"), k)[3:-3] for k in (-2, -1, 0, 1, 2)], 0)
        t["air.y"] = t.get("air.y", 0.0) + np.convolve(np.pad(wide, 2, mode="edge"), np.ones(5) / 5, "valid")
    return rig_moves.softly(made, BONES, pronto=0.5)
