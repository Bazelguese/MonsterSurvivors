"""Le piante dall'alto dei tre modi di unire brughiera e canyon, poi le tavole. python3 piante_unioni.py <cartella delle immagini>"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); IN = sys.argv[1]; ROOT = os.path.join(HERE, "../../../../")
F = lambda n, w="Bold": ImageFont.truetype(os.path.join(ROOT, "art/fonts/rajdhani/Rajdhani-%s.ttf" % w), n)
SIDE, PX = 480.0, 1090
def noise(cell, seed):
    r = np.random.default_rng(seed); n = int(SIDE / cell) + 3; g = r.random((n, n)); t = (np.arange(PX) + 0.5) / PX * SIDE / cell; i = t.astype(int); f = t - i; f = f * f * (3 - 2 * f)
    a = g[np.ix_(i, i)] * (1 - f)[None, :] + g[np.ix_(i, i + 1)] * f[None, :]; b = g[np.ix_(i + 1, i)] * (1 - f)[None, :] + g[np.ix_(i + 1, i + 1)] * f[None, :]
    return a * (1 - f)[:, None] + b * f[:, None]
ax = (np.arange(PX) + 0.5) / PX * SIDE - SIDE / 2; X, Z = np.meshgrid(ax, ax)
N = noise(60, 1) * 0.55 + noise(24, 2) * 0.3 + noise(9, 3) * 0.15; FINE = noise(5, 4) * 0.6 + noise(2.2, 5) * 0.4
sm = lambda a, b, t: (lambda q: q * q * (3 - 2 * q))(np.clip((t - a) / (b - a), 0, 1))
hexa = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)
def seg(a, b): 
    d = np.array(b, float) - a; t = np.clip(((X - a[0]) * d[0] + (Z - a[1]) * d[1]) / (d @ d), 0, 1); return np.hypot(X - a[0] - d[0] * t, Z - a[1] - d[1] * t)
line = lambda pts: np.min([seg(p, q) for p, q in zip(pts, pts[1:])], axis=0)
def curve(pts, n=14):
    p = [pts[0]] + pts + [pts[-1]]; out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = (np.array(q, float) for q in p[i - 1:i + 3])
        out += [tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)) for t in np.arange(n) / n]
    return out + [pts[-1]]
MOOR, SAND = ["2c362b", "3b4833", "5c6640"], ["55392e", "6d4b3b", "8c654c"]
def plan(dry, depth, river, roads, places, starts, lairs, extra=(), camps=(), other=None):
    k = N + (FINE - 0.5) * 0.12; mask = dry + (FINE - 0.5) * 0.35 > 0.5; im = np.zeros((PX, PX, 3))
    for m, c in ((~mask, MOOR), (mask, SAND)):
        t = np.where(k[..., None] < 0.44, hexa(c[0]), np.where(k[..., None] < 0.56, hexa(c[1]), hexa(c[2]))); im[m] = t[m]
    if other is not None: # la seconda brughiera, più secca
        o = ~mask & other; im[o] = np.where(k[..., None] < 0.44, hexa("3d3324"), np.where(k[..., None] < 0.56, hexa("55462c"), hexa("7d6a3c")))[o]
    gorse = (~mask) & (noise(3, 9) > 0.80) & (N > 0.5); im[gorse] = hexa("a8923a")
    high = -depth + N * 5; gz, gx = np.gradient(high, SIDE / PX); steep = np.hypot(*np.gradient(-depth, SIDE / PX))
    im[steep > 0.45] = np.where((FINE[..., None] > 0.5), hexa("a87050"), hexa("5a362a"))[steep > 0.45]; im *= np.clip(1 + (gx * 0.7 + gz * 0.9) * 0.55, 0.5, 1.5)[..., None]
    for r in roads:
        d = line(curve(r)) + (FINE - 0.5) * 3; im[d < 2.6] = np.where(mask[..., None], hexa("b08a64"), hexa("857552"))[d < 2.6]
    if river is not None:
        d = line(curve(river)) + (FINE - 0.5) * 2; im[d < 5.2] = hexa("8fbcb0"); im[d < 4.2] = hexa("28606a")
    s = Image.fromarray(np.clip(im, 0, 255).astype("uint8")); d = ImageDraw.Draw(s); at = lambda p: ((p[0] / SIDE + 0.5) * PX, (p[1] / SIDE + 0.5) * PX)
    def label(p, t, c, dy): x, y = at(p); x = min(max(x, 14 + F(31).getlength(t) / 2), PX - 14 - F(31).getlength(t) / 2); d.text((x, y + dy), t, font=F(31), fill=c, anchor="mm", stroke_width=4, stroke_fill=(16, 14, 12))
    for n, p, kind in places:
        x, y = at(p); r = 66; col = (226, 214, 160) if kind == 0 else (255, 160, 96)
        for i in range(24):
            a = i * 15; d.arc((x - r, y - r, x + r, y + r), a, a + 9, fill=col, width=4)
        d.polygon([(x, y - 17), (x + 13, y), (x, y + 17), (x - 13, y)], fill=(176, 32, 54), outline=(20, 14, 12)); label(p, n, col, 38)
    for p in camps:
        x, y = at(p); d.ellipse((x - 46, y - 46, x + 46, y + 46), fill=(58, 70, 40), outline=(232, 170, 64), width=5)
        d.polygon([(x, y - 32), (x + 17, y + 4), (x + 10, y + 20), (x - 10, y + 20), (x - 17, y + 4)], fill=(232, 96, 32)); d.polygon([(x, y - 10), (x + 9, y + 10), (x, y + 20), (x - 9, y + 10)], fill=(255, 214, 110)); d.line((x - 24, y + 26, x + 24, y + 18), fill=(92, 58, 34), width=7); d.line((x - 24, y + 18, x + 24, y + 26), fill=(70, 44, 28), width=7)
    for p in starts:
        x, y = at(p); d.ellipse((x - 13, y - 13, x + 13, y + 13), fill=(240, 236, 220), outline=(20, 18, 14), width=3)
    for p in lairs:
        x, y = at(p); d.ellipse((x - 35, y - 35, x + 35, y + 35), fill=(26, 14, 28), outline=(150, 96, 190), width=4); label(p, "Tana", (206, 168, 236), 0)
    for n, p in extra: label(p, n, (255, 236, 190), 0)
    return s
P = dict(stones=("Cerchio di pietre", (-123, -91), 0), oak=("Quercia folgorata", (131, -83), 0), springs=("Fonte calda", (-144, 101), 0), tower=("Torre caduta", (5, 10), 0), ridge=("Cresta di ferro", (151, 106), 0), mill=("Mulino spezzato", (197, 8), 0), bog=("Torbiera", (-190, -3), 0), nest=("Grande nido", (5, 161), 0))
zero = np.zeros((PX, PX))
# 1: due terre affiancate
b = X - 12 - (N - 0.5) * 90 - Z * 0.12; mesa = sum((sm(1.0, 0.86, np.hypot((X - q[0]) / q[2], (Z - q[1]) / q[3]) + (N - .5) * .5) for q in ((205, -40, 26, 34), (96, -30, 18, 24), (120, 190, 40, 20), (214, 170, 20, 40), (90, -215, 50, 20))), zero)
one = plan(sm(-9, 9, b), -8 * mesa, [(70, -240), (110, -150), (150, -60), (120, 40), (160, 130), (175, 240)],
    [[(-40, 20), (-150, -110)], [(-40, 20), (-170, 20), (-150, 130)], [(-40, 20), (30, 10), (70, 60)], [(-40, 20), (30, -60), (60, -130)], [(60, -130), (180, -140)], [(70, 60), (200, 70)], [(-150, 130), (-40, 180), (60, 170)], [(-150, -110), (-30, -195)]],
    [("Cerchio di pietre", (-150, -115), 0), ("Torbiera", (-190, 15), 0), ("Fonte calda", (-140, 135), 0), ("Torre caduta", (-62, -60), 0), ("Le guglie", (60, -135), 1), ("Cascata", (180, -140), 1), ("Guado", (138, 30), 1), ("Ossario", (72, 130), 1)], [(-40, 20), (-60, 200)], [(-30, -200), (215, 85)])
# 2: il canyon spacca la brughiera
mid = curve([(-240, 150), (-150, 120), (-80, 40), (0, 20), (70, -40), (110, -130), (190, -190), (240, -200)]); c = 52 - line(mid) + (N - 0.5) * 34
ramps = [((-160, 40), (-128, 96)), ((-60, -45), (-40, 25)), ((60, 60), (20, 5)), ((35, -115), (90, -90)), ((185, -90), (140, -150)), ((-70, 125), (-105, 65))]; rr = np.min([seg(*r) for r in ramps], axis=0)
depth = np.where(rr < 7, np.clip(c / 30, 0, 1) * 9, 3 * (sm(0, 3, c) + sm(9, 12, c) + sm(19, 22, c)))
two = plan(sm(-1, 3, c), depth, [(p[0], p[1] + 5) for p in mid[::9]] + [(240, -195)], [list(r) for r in ramps] + [[(-160, 40), (-175, -30), (-150, -120)], [(-150, -120), (-60, -45), (35, -115), (20, -190)], [(60, 60), (150, 60), (185, -90)], [(60, 60), (30, 160), (-70, 125)], [(30, 160), (150, 170)]],
    [("Cerchio di pietre", (-150, -125), 0), ("Torre caduta", (15, -165), 0), ("Torbiera", (-185, -10), 0), ("Mulino spezzato", (178, 20), 0), ("Grande nido", (10, 165), 0), ("Guado", (-112, 72), 1), ("Le guglie", (22, 0), 1), ("Cascata", (150, -160), 1)], [(-60, -70), (95, 85), (-80, 170)], [(-205, 138), (170, 185)])
# 3: la brughiera con due forre
def forra(p, a, b2): return (1 - np.hypot((X - p[0]) / a, (Z - p[1]) / b2)) * min(a, b2) + (N - 0.5) * 16
c = np.maximum(forra((-125, 80), 62, 40), forra((140, -88), 46, 58)); rr = np.min([seg((-60, 70), (-100, 76)), seg((-190, 82), (-150, 80)), seg((92, -70), (120, -80)), seg((160, -30), (145, -60))], axis=0)
three = plan(sm(-1, 3, c), np.where(rr < 7, np.clip(c / 14, 0, 1) * 5, 5 * sm(0, 4, c)), None, [[(0, -75), (5, 10)], [(0, -75), (-123, -91)], [(0, -75), (92, -70)], [(5, 10), (-60, 70)], [(5, 10), (5, 161)], [(5, 10), (197, 8)], [(197, 8), (160, -30)], [(5, 161), (151, 106)], [(-190, 82), (-190, -3), (-123, -91)], [(0, -75), (0, -179)]],
    [P[k] for k in ("stones", "tower", "ridge", "mill", "nest", "bog")] + [("Forra del torrente", (-125, 80), 1), ("Forra delle guglie", (140, -88), 1)], [(0, -75), (82, 18), (0, 86)], [(0, -185), (-189, -184)])
W, H = 960, 540
MARKS = [('Prima brughiera', 395, 487), ('Canyon', 837, 551), ('Seconda brughiera', 1614, 453)] # dove stanno i falò nella foto (li scrive viaggio.gd)
# 4: come lo vuole Davide (28 dicembre): il canyon è una zona intera, fra due brughiere; un accampamento sicuro per zona
mid4 = curve([(-240, 185), (-140, 125), (-45, 35), (45, -20), (115, -110), (190, -165), (240, -225)]); M = np.array(mid4); c = 80 - line(mid4) + (N - 0.5) * 36
def across(k, side, a=98, b=44): # una rampa che attraversa l'orlo
    v = M[k + 1] - M[k - 1]; n = np.array([v[1], -v[0]]) / np.hypot(*v) * side; return (tuple(M[k] + n * a), tuple(M[k] + n * b))
R4 = [across(18, 1), across(40, 1), across(62, 1), across(24, -1), across(46, -1), across(66, -1)]; rr = np.min([seg(*r) for r in R4], axis=0)
top = [r[0] for r in R4]; low = [r[1] for r in R4]; side = X * 0.62 + Z * 0.78 > 0
four = plan(sm(-1, 3, c), np.where(rr < 7, np.clip(c / 30, 0, 1) * 9, 3 * (sm(0, 3, c) + sm(9, 12, c) + sm(19, 22, c))), [(p[0], p[1] + 4) for p in mid4[::9]] + [(240, -222)],
    [list(r) for r in R4] + [[(-95, -125), (-190, -60), top[0]], [(-95, -125), top[1]], [(-95, -125), (-180, -185)], [(-95, -125), (15, -190), top[2]], [(110, 120), top[4]], [(110, 120), (195, 20), top[5]], [(110, 120), (165, 195)], [(110, 120), (0, 185), top[3]], [low[0], (-120, 82), low[3]], [low[1], (-20, 60), low[4]], [low[2], (105, -45), low[5]]],
    [("Cerchio di pietre", (-185, -190), 0), ("Torbiera", (-195, -45), 0), ("Torre caduta", (25, -195), 0), ("Mulino spezzato", (190, 15), 0), ("Grande nido", (0, 190), 0), ("Cresta di ferro", (165, 195), 0), ("Guado", (-135, 95), 1), ("Le guglie", (68, -20), 1), ("Cascata", (180, -140), 1)],
    [], [(-85, -218), (-212, 200), (85, 205)], (), [(-95, -125), (-32, 68), (110, 120)], side)
def sheet(name, title, sub, plan_im, rows):
    s = Image.new("RGB", (PX + 10 + W, 150 + PX + (10 + 576 if len(rows) > 2 else 0)), (18, 17, 16)); d = ImageDraw.Draw(s)
    d.text((16, 2), title, font=F(52), fill=(240, 230, 206)); d.text((18, 58), sub, font=F(31, "SemiBold"), fill=(186, 176, 152)); s.paste(plan_im, (0, 150)); x = 20
    for col, t in (((226, 214, 160), "luoghi della brughiera"), ((255, 160, 96), "luoghi del canyon"), ((232, 110, 40), "accampamenti sicuri") if "4" in name else ((240, 236, 220), "possibili partenze"), ((150, 96, 190), "possibili tane del boss")):
        d.ellipse((x, 112, x + 20, 132), fill=col); d.text((x + 30, 102), t, font=F(28, "SemiBold"), fill=(206, 198, 178)); x += 62 + F(28, "SemiBold").getlength(t)
    pic = lambda n, w, h: Image.open(os.path.join(IN, n + ".png")).convert("RGB").resize((w, h), Image.LANCZOS)
    for i, r in enumerate(rows[:2]): s.paste(pic(r, W, H), (PX + 10, 150 + i * (H + 10)))
    for i, r in enumerate(rows[2:]): s.paste(pic(r, 1025, 576), (i * 1035, 160 + PX))
    s.save(os.path.join(HERE, "..", name), quality=87)
if __name__ == "__main__":
    sheet("unione_1_affiancate.jpg", "A  Due terre affiancate", "Metà brughiera e metà canyon, in piano: l'erba finisce e comincia la terra rossa", one, ["fianco", "fianco_vista"])
    sheet("unione_2_spaccatura.jpg", "B  Il canyon spacca la brughiera", "Sopra la brughiera, sotto il canyon: si scende e si risale dalle rampe", two, ["orlo", "fondo", "orlo_vista", "fondo_vista"])
    sheet("unione_3_forre.jpg", "C  La brughiera con due forre", "La brughiera di oggi, dove due dei luoghi da conquistare sono pezzi di canyon", three, ["forra", "forra_vista"])
    sheet("unione_4_tre_zone.jpg", "La mappa a tre zone", "Due brughiere, un canyon intero in mezzo, e in ogni zona un accampamento sicuro da cui si può partire", four, ["campo", "campo_vista"])
    s = Image.open(os.path.join(IN, "strada.png")).convert("RGB"); d = ImageDraw.Draw(s, "RGBA") # la scelta, disegnata sopra la strada
    import io; from fontTools.ttLib import TTFont # il carattere del gioco è compresso: si apre così (pip install fonttools brotli)
    t = TTFont(os.path.join(ROOT, "art/fonts/grenze/Grenze-BlackItalic.woff2")); t.flavor = None; o = io.BytesIO(); t.save(o); G = lambda n: ImageFont.truetype(io.BytesIO(o.getvalue()), n)
    for i, (t, x, y) in enumerate(MARKS):
        on = i == 0; f = G(56 if on else 40); w = f.getlength(t); y -= 34 if on else 24
        d.polygon([(x - w / 2 - 26, y - f.size * .62), (x + w / 2 + 34, y - f.size * .70), (x + w / 2 + 20, y + f.size * .62), (x - w / 2 - 34, y + f.size * .56)], fill=(232, 170, 40, 255) if on else (18, 14, 16, 225)); d.text((x, y - 2), t, font=f, fill=(22, 14, 12) if on else (240, 232, 214), anchor="mm")
    d.text((960, 74), "Dove ti accampi?", font=G(84), fill=(250, 244, 228), anchor="mm", stroke_width=5, stroke_fill=(24, 14, 12)); s.save(os.path.join(HERE, "..", "partenza_strada.jpg"), quality=90)
