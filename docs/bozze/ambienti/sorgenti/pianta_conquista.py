"""La pianta di "due brughiere e un solo passo", poi la tavola. python3 pianta_conquista.py <cartella delle immagini>"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); IN = sys.argv[1]; ROOT = os.path.join(HERE, "../../../../")
F = lambda n, w="Bold": ImageFont.truetype(os.path.join(ROOT, "art/fonts/rajdhani/Rajdhani-%s.ttf" % w), n)
WIDE, TALL, K = 960.0, 720.0, 2.1; PW, PH = int(WIDE * K), int(TALL * K)
xs = (np.arange(PW) + .5) / K - WIDE / 2; zs = (np.arange(PH) + .5) / K - TALL / 2; X, Z = np.meshgrid(xs, zs)
def noise(cell, seed, vx=None, vz=None):
    r = np.random.default_rng(seed); g = r.random((int(TALL / cell) + 4, int(WIDE / cell) + 4)); u = (X + WIDE / 2) / cell; v = (Z + TALL / 2) / cell; i = u.astype(int); j = v.astype(int); f = u - i; h = v - j; f = f * f * (3 - 2 * f); h = h * h * (3 - 2 * h)
    return (g[j, i] * (1 - f) + g[j, i + 1] * f) * (1 - h) + (g[j + 1, i] * (1 - f) + g[j + 1, i + 1] * f) * h
N = noise(60, 1) * .55 + noise(24, 2) * .3 + noise(9, 3) * .15; FINE = noise(5, 4) * .6 + noise(2.2, 5) * .4
sm = lambda a, b, t: (lambda q: q * q * (3 - 2 * q))(np.clip((t - a) / (b - a), 0, 1))
hexa = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)
def seg(a, b):
    d = np.array(b, float) - a; t = np.clip(((X - a[0]) * d[0] + (Z - a[1]) * d[1]) / (d @ d), 0, 1); return np.hypot(X - a[0] - d[0] * t, Z - a[1] - d[1] * t)
line = lambda pts: np.min([seg(p, q) for p, q in zip(pts, pts[1:])], axis=0)
def curve(pts, n=12):
    p = [pts[0]] + pts + [pts[-1]]; out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = (np.array(q, float) for q in p[i - 1:i + 3]); out += [tuple(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)) for t in np.arange(n) / n]
    return out + [pts[-1]]
mid = curve([(30, 380), (-10, 280), (36, 180), (-14, 80), (20, -10), (0, -90), (-22, -170), (24, -250), (0, -380)])
gorge = 27 - line(mid) + (N - .5) * 16; wide = (1 - np.hypot(np.abs(X) ** 1.15 / 215 ** 1.15, (Z + 262) / 178)) * 150 + (N - .5) * 46
c = np.maximum(gorge, wide); inside = c > 0; open_ = sm(6, 34, wide)
RA, RB = ((-222, -205), (-150, -190)), ((222, -205), (150, -205)); rr = np.minimum(seg(*RA), seg(*RB))
depth = np.where(rr < 8, np.clip(c / 40, 0, 1) * 9, 3 * (sm(0, 3, c) + sm(9, 12, c) + sm(19, 22, c))) * open_ + 15 * sm(0, 6, c) * (1 - open_)
k = N + (FINE - .5) * .12; im = np.zeros((PH, PW, 3))
for m, t in ((~inside & (X < 0), ["2c362b", "3b4833", "5c6640"]), (~inside & (X >= 0), ["3d3324", "55462c", "7d6a3c"]), (inside, ["55392e", "6d4b3b", "8c654c"])):
    im[m] = np.where(k[..., None] < .44, hexa(t[0]), np.where(k[..., None] < .56, hexa(t[1]), hexa(t[2])))[m]
im[(~inside) & (noise(3, 9) > .82) & (N > .5)] = hexa("a8923a"); im[inside] *= (1 - .55 * (1 - open_) * sm(0, 10, c))[inside][:, None]
high = -depth + N * 5; gz, gx = np.gradient(high, 1 / K); st = np.hypot(*np.gradient(-depth, 1 / K)); s_ = st > .45
im[s_] = np.where(FINE[..., None] > .5, hexa("a87050"), hexa("5a362a"))[s_]; im *= np.clip(1 + (gx * .7 + gz * .9) * .5, .45, 1.5)[..., None]
CA, CC, CB = (-250, 150), (-62, -232), (262, 120); PASS = (2, -205)
ROADS = [[CA, (-330, 40), (-370, -80)], [CA, (-400, 200)], [CA, (-190, 280)], [CA, (-190, 20), (-250, -120), RA[0]], [RA[0], RA[1], CC, (-30, -212), PASS, (60, -205), RB[1], RB[0]], [RB[0], (270, -110), (190, 0), CB], [CB, (390, 40)], [CB, (370, 250)], [CB, (160, 270)], [CB, (330, -60), (390, -190)], [(-370, -80), (-385, -240)], [CC, (-95, -300)], [(60, -205), (110, -300)]]
for r in ROADS:
    d = line(curve(r)) + (FINE - .5) * 3; im[d < 3.0] = np.where(inside[..., None], hexa("b99470"), hexa("8d7d58"))[d < 3.0]
d = line(mid) + (FINE - .5) * 2; im[d < 6.4] = hexa("8fbcb0"); im[d < 5.2] = hexa("28606a"); ford = np.hypot(X - PASS[0], Z - PASS[1]) + (FINE - .5) * 3 < 9; im[ford & (d < 6.4)] = hexa("8fbcb0")
s = Image.fromarray(np.clip(im, 0, 255).astype("uint8")); D = ImageDraw.Draw(s); at = lambda p: ((p[0] + WIDE / 2) * K, (p[1] + TALL / 2) * K)
def label(x, y, t, col, n=32): D.text((x, y), t, font=F(n), fill=col, anchor="mm", stroke_width=5, stroke_fill=(16, 14, 12))
for n, p, kind in [("Cerchio di pietre", (-385, -260), 0), ("Torbiera", (-372, -80), 0), ("Fonte calda", (-410, 205), 0), ("Torre caduta", (-185, 285), 0), ("Quercia folgorata", (392, -205), 0), ("Mulino spezzato", (400, 35), 0), ("Grande nido", (155, 275), 0), ("Cresta di ferro", (375, 262), 0), ("Le guglie", (-100, -305), 1), ("Cascata", (112, -305), 1)]:
    x, y = at(p); r = 29 * K; col = (226, 214, 160) if kind == 0 else (255, 160, 96)
    for i in range(24): D.arc((x - r, y - r, x + r, y + r), i * 15, i * 15 + 9, fill=col, width=4)
    D.polygon([(x, y - 17), (x + 13, y), (x, y + 17), (x - 13, y)], fill=(176, 32, 54), outline=(20, 14, 12)); label(x, y + 38, n, col)
def fire(p, on):
    x, y = at(p); D.ellipse((x - 46, y - 46, x + 46, y + 46), fill=(58, 70, 40) if on else (40, 38, 38), outline=(232, 170, 64) if on else (150, 140, 124), width=5)
    D.line((x - 24, y + 26, x + 24, y + 18), fill=(110, 72, 42), width=7); D.line((x - 24, y + 18, x + 24, y + 26), fill=(84, 54, 34), width=7)
    f = [(x, y - 32), (x + 17, y + 4), (x + 10, y + 20), (x - 10, y + 20), (x - 17, y + 4)]
    if on: D.polygon(f, fill=(232, 96, 32)); D.polygon([(x, y - 10), (x + 9, y + 10), (x, y + 20), (x - 9, y + 10)], fill=(255, 214, 110))
    else: D.line(f + [f[0]], fill=(170, 160, 142), width=4)
fire(CA, True); fire(CC, False); fire(CB, False); x, y = at(PASS); D.ellipse((x - 40, y - 40, x + 40, y + 40), outline=(255, 236, 130), width=7); label(x + 6, y + 64, "Il passo", (255, 236, 130), 40)
for t, p in (("PRIMA BRUGHIERA", (-260, 60)), ("SECONDA BRUGHIERA", (285, 200))): label(*at(p), t, (246, 240, 224), 48)
label(*at((0, -336)), "CANYON", (246, 240, 224), 48); x, y = at((-12, 165)); g = Image.new("RGBA", (560, 70)); ImageDraw.Draw(g).text((280, 35), "gola: non si passa", font=F(38), fill=(255, 190, 150), anchor="mm", stroke_width=5, stroke_fill=(16, 14, 12)); g = g.rotate(90, expand=True, resample=Image.BICUBIC); s.paste(g, (int(x) - 35, int(y) - 280), g)
one = (~inside & (X < 0)).sum() / K / K; two = (~inside & (X >= 0)).sum() / K / K; print("prima %.0f%%, seconda %.0f%% della brughiera di oggi; canyon aperto %.0f%% di quello di oggi (140x140)" % (one / 480 ** 2 * 100, two / 480 ** 2 * 100, ((wide > 0) & inside).sum() / K / K / 140 ** 2 * 100))
length = lambda p: sum(np.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(p, p[1:])); print("da un accampamento all'altro: %.0f unità" % sum(length(curve(ROADS[i])) for i in (3, 4, 5)))
W, H = 1003, 564; T = 150; o = Image.new("RGB", (PW, T + PH + 20 + 2 * H), (18, 17, 16)); D = ImageDraw.Draw(o)
D.text((16, 2), "Due brughiere, un solo passo", font=F(56), fill=(240, 230, 206)); D.text((18, 62), "Una gola le divide a metà e non si attraversa. Più avanti si apre in un canyon vero, e lì c'è l'unico punto per andare dall'altra parte", font=F(32, "SemiBold"), fill=(186, 176, 152)); x = 20
for col, t in (((232, 110, 40), "accampamento da cui si parte"), ((150, 140, 124), "accampamenti da accendere"), ((226, 214, 160), "luoghi della brughiera"), ((255, 160, 96), "luoghi del canyon"), ((255, 236, 130), "l'unico passaggio")):
    D.ellipse((x, 114, x + 20, 134), fill=col); D.text((x + 30, 104), t, font=F(28, "SemiBold"), fill=(206, 198, 178)); x += 62 + F(28, "SemiBold").getlength(t)
o.paste(s, (0, T))
for i, n in enumerate(("gola", "gola_vista", "passo", "passo_vista")): o.paste(Image.open(os.path.join(IN, n + ".png")).convert("RGB").resize((W, H), Image.LANCZOS), ((i % 2) * (W + 10), T + PH + 10 + (i // 2) * (H + 10)))
o.save(os.path.join(HERE, "..", "conquista.jpg"), quality=87); s.save(os.path.join(HERE, "..", "conquista_pianta.jpg"), quality=88)
