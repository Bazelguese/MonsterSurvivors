"""Attrezzi della terza famiglia: luce morbida (non rossa), lino, lana, lacca, ottone, piume."""
from quiet import *
import kit
SOFT = []
PAL.update(linen=hexes("1b1a22 3f3c48 77727a aba49f d6cdbd f3ebd8"), fleece=hexes("201b1c 4b423e 81766a b3a692 d9ceb6 f2ead6"), silver=hexes("0a0c10 1f242b 434b55 7b8590 b6bec4 eef1ee"),
    petrol=hexes("03090c 081a20 0f3038 195057 2f7a78 6bb0a0"), bronze=hexes("0c0703 2a1608 573011 8a561f bd8a3a e8c778"), lacquer=hexes("120304 2e0708 5e0d0d 96190f c5341b e8693a"), jet=hexes("030304 08080b 101016 1b1b24 2b2b38 474759"),
    brass=hexes("0b0804 261b0b 513c18 86682b bd9a4a ecd591"), verdigris=hexes("06100f 12302c 235650 418379 76b3a2 b6dcc8"), char=hexes("050406 0c0a0e 16131a 241f2a 37303f 554b60"), oak=hexes("0d0704 24140b 45291a 6d452b 976844 c39a6d"))
def soft(rgb_of):
    """Colore acceso senza la spinta rossa dello shader (telo illuminato, candele)."""
    def f(t):
        c = np.clip(rgb_of(t), 0, 255); SOFT.append((t["r"], t["c"])); return c, np.ones(len(t["v"]), bool)
    return f
def _save(self, name):
    a = np.where(self.glow, 0, 255)
    for r, c in SOFT: a[r, c] = 128
    rgba = np.dstack([self.img, a]).astype(np.uint8); b = io.BytesIO(); Image.fromarray(self.img.astype(np.uint8)).save(b, "PNG"); write_glb(name + ".glb", self.m, b.getvalue(), {}, 24); Image.fromarray(rgba).save(name + ".png")
kit.Draft.save = _save
FIRE = lambda t: np.where(t["v"][:, None] < .35, V(255, 236, 178), np.where(t["v"][:, None] < .72, V(255, 196, 104), V(240, 128, 52)))
COMMON.update(flame=soft(FIRE), silver=lambda t: ramp(PAL["silver"], t["base"] * .62 + .40 * smooth(.35, .95, t["n"][:, 1]) - .10 + .16 * (np.abs(((t["v"] * 3.2) % 1) - .5) < .09) + .12 * (noise(t["p"] * V(5, 5, 5), 41) - .5), t["r"], t["c"]),
    linen=lambda t: ramp(PAL["linen"], t["base"] * .92 + .30 * (noise(t["p"] * V(9, 1.6, 9), 8) - .5) + .10, t["r"], t["c"]), jet=plain("jet", .0), oak=plain("oak", .02, 1., (8, 60, 60), .22, .05), brass=plain("brass", .02, 1.05, (30, 30, 30), .0), verd=plain("verdigris", -.05, 1.0, (30, 30, 30), .0), black=lambda t: np.tile(V(5, 4, 8), (len(t["v"]), 1)))
def lathe(self, name, c, prof, sides, paint, R=np.eye(3), squash=(1, 1), **k):
    """Tornito: prof = [(raggio, altezza)...] attorno all'asse y girato da R."""
    c = V(*c); g = [[c + R @ V(np.sin(a) * r * squash[0], y, np.cos(a) * r * squash[1]) for a in 2 * np.pi * np.arange(sides) / sides] for r, y in prof]
    self.m.sheet(name, g, ONE, closed=True, paint=paint, **k)
Draft.lathe = lathe
def slab(self, name, c, R, size, paint, power=9.0):
    """Asse squadrata: size = (x, y, z)."""
    c = V(*c); x, y, z = V(*size) / 2; self.tube(name, [c - R @ V(0, y, 0), c - R @ V(0, y * .985, 0), c + R @ V(0, y * .985, 0), c + R @ V(0, y, 0)], [x * .2, x, x, x * .2], 12, paint, flat=z / x, frame=(R @ V(1, 0, 0), R @ V(0, 0, 1)), power=power)
Draft.slab = slab
def wide(cls, name):  # alias
    run(cls, name)
