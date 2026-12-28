"""La tavola della mappa a regioni: nomi e confini, cosa resta caricato, le vedute. python3 tavola_regioni.py <cartella delle immagini>"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__)); IN = sys.argv[1]; ROOT = os.path.join(HERE, "../../../../")
F = lambda n, w="Bold": ImageFont.truetype(os.path.join(ROOT, "art/fonts/rajdhani/Rajdhani-%s.ttf" % w), n)
pic = lambda n: Image.open(os.path.join(IN, n + ".png")).convert("RGB")
base = pic("regioni"); P = json.load(open(os.path.join(IN, "regioni.json"))); R = base.width / 1920; names = P.pop("nomi"); area = P.pop("area"); P = {n: (v[0] * R, v[1] * R, int(v[2])) for n, v in P.items()}
idm = np.asarray(pic("regioni_id").resize(base.size, Image.NEAREST)).astype(int); lev = np.where(idm < 60, 0, np.where(idm < 200, 1, 2)); who = lev[..., 0] + 3 * lev[..., 1] + 9 * lev[..., 2]; who[who > 10] = 26
who = np.asarray(Image.fromarray(who.astype("uint8")).filter(ImageFilter.ModeFilter(13))).astype(int)
near = {k: set() for k in range(11)}
for dx, dy in ((60, 0), (0, 60), (0, 24), (24, 0)): # vicine = si toccano, o si guardano dalle due sponde
    o = np.roll(who, (-dy, -dx), (0, 1)); hit = np.bincount(((who * 32 + o)[(o != who) & (o < 11) & (who < 11)]).ravel(), minlength=1024)
    for a in range(11):
        for b in range(11):
            if a != b and hit[a * 32 + b] + hit[b * 32 + a] > 9000: near[a].add(b); near[b].add(a)
near[0].add(10); near[10].add(0) # le due sponde della foce
edge = np.zeros(who.shape, bool)
for dx, dy in ((3, 0), (0, 3)):
    o = np.roll(who, (-dy, -dx), (0, 1)); edge |= (o != who) & (o < 11) & (who < 11)
yy, xx = np.indices(who.shape); edge = np.asarray(Image.fromarray((edge * 255).astype("uint8")).filter(ImageFilter.MaxFilter(5))) > 0; dash = ((xx + yy) // 20) % 2 == 0
def text(D, x, y, t, col, n, anchor="mm"): D.text((x, y), t, font=F(n), fill=col, anchor=anchor, stroke_width=max(4, n // 7), stroke_fill=(16, 14, 12))
def fire(D, x, y, on, r=26):
    D.ellipse((x - r, y - r, x + r, y + r), fill=(64, 40, 22) if on else (34, 33, 33), outline=(244, 170, 60) if on else (200, 192, 174), width=5); u = r / 26
    D.polygon([(x, y - 18 * u), (x + 11 * u, y + 2 * u), (x + 7 * u, y + 13 * u), (x - 7 * u, y + 13 * u), (x - 11 * u, y + 2 * u)], fill=(240, 110, 36) if on else (124, 118, 106))
BIG = {0: (228, 238, 186), 1: (255, 190, 140), 2: (255, 226, 140), 3: (255, 200, 214)}
m = np.asarray(base).astype(float); m[edge & dash] = (250, 244, 226); m = Image.fromarray(m.astype("uint8")); D = ImageDraw.Draw(m)
for n, (x, y, k) in P.items():
    if n.startswith("falo"): fire(D, x, y, k == 0)
    elif n.startswith("varco"): D.polygon([(x, y - 17), (x + 17, y), (x, y + 17), (x - 17, y)], fill=(250, 244, 226), outline=(20, 16, 14), width=4)
    elif n == "passo": D.ellipse((x - 36, y - 36, x + 36, y + 36), outline=(255, 236, 120), width=8); text(D, x + 8, y + 62, "IL PASSO", (255, 236, 120), 42)
    elif not n.startswith("terra"): text(D, x, y + (52 if n != "L'isola" else 44), n, (238, 232, 214), 30)
AT = [(620, 935), (362, 782), (712, 700), (450, 487), (500, 268), (780, 287), (1235, 288), (1000, 525), (1330, 575), (1310, 802), (1075, 890)]
for k, n in enumerate(names): text(D, AT[k][0] * 1.659, (AT[k][1] - 97) * 1.659, n.upper(), BIG[P["terra%d" % k][2]], 44)
def loaded(here): # vicino vero, lontano finto
    a = np.asarray(base).astype(float); g = a.mean(axis=2, keepdims=True); far = np.clip(np.floor((g * 0.55 + np.array([64, 72, 84])) / 26) * 26, 0, 255)[...]; hz = np.isin(who, [k for k in range(11) if k != here and k not in near[here]]); out = a.copy(); out[hz] = far[hz]; nb = np.isin(who, list(near[here])); out[nb] = a[nb] * 0.80; out[who == here] = np.clip(a[who == here] * 1.18, 0, 255)
    ring = np.asarray(Image.fromarray(((who == here) * 255).astype("uint8")).filter(ImageFilter.MaxFilter(13))).astype(int) - np.asarray(Image.fromarray(((who == here) * 255).astype("uint8"))).astype(int) > 0; out[ring] = (255, 214, 90)
    q = Image.fromarray(out.astype("uint8")); d = ImageDraw.Draw(q); x, y, _ = P["terra%d" % here]; text(d, x, y, "SEI QUI", (255, 226, 120), 84)
    for k in near[here]: x, y, _ = P["terra%d" % k]; text(d, x, y, "pronta", (240, 236, 220), 60)
    for k in range(11):
        if k != here and k not in near[here]: x, y, _ = P["terra%d" % k]; text(d, x, y, "sagoma", (190, 198, 210), 52)
    return q
CUT = (330, 60, 2610, 1620); m = m.crop(CUT); W = 2000; H = round(m.height * W / m.width); w = (W - 10) // 2; h2 = round(m.height * w / m.width); h = w * 9 // 16; T = 112; B = 58; o = Image.new("RGB", (W, T + H + 2 * B + h2 + h + 6), (18, 17, 16)); D = ImageDraw.Draw(o)
D.text((16, 0), "Terra intatta: undici regioni", font=F(56), fill=(240, 230, 206)); x = 20
D.ellipse((20, 78, 40, 98), fill=(240, 130, 40)); D.text((50, 68), "falò da cui si parte", font=F(28, "SemiBold"), fill=(206, 198, 178)); D.ellipse((310, 78, 330, 98), fill=(170, 162, 146)); D.text((340, 68), "falò da accendere, uno per regione", font=F(28, "SemiBold"), fill=(206, 198, 178)); D.polygon([(780, 76), (792, 88), (780, 100), (768, 88)], fill=(250, 244, 226)); D.text((802, 68), "varco fra due regioni", font=F(28, "SemiBold"), fill=(206, 198, 178)); D.ellipse((1070, 78, 1090, 98), outline=(255, 236, 120), width=4); D.text((1100, 68), "l'unico punto per passare il torrente", font=F(28, "SemiBold"), fill=(206, 198, 178))
o.paste(m.resize((W, H), Image.LANCZOS), (0, T)); y = T + H
D.text((16, y + 8), "Cosa c'è davvero attorno a te, all'inizio e nel canyon: le regioni che toccano la tua sono pronte, le altre sono sagome", font=F(34, "SemiBold"), fill=(226, 214, 186))
for i, k in enumerate((0, 5)): o.paste(loaded(k).crop(CUT).resize((w, h2), Image.LANCZOS), (i * (w + 10), y + B))
y += B + h2; D.text((16, y + 8), "Cosa vedi tu: il muro del canyon dal Bosco vecchio, il Dente nero dall'orlo della gola", font=F(34, "SemiBold"), fill=(226, 214, 186))
for i, n in enumerate(("veduta", "veduta2")): o.paste(pic(n).resize((w, h), Image.LANCZOS), (i * (w + 10), y + B))
o.save(os.path.join(HERE, "..", "regioni.jpg"), quality=87); m.save(os.path.join(HERE, "..", "regioni_pianta.jpg"), quality=88)
u = [a * 100 / 480 ** 2 for a in area]; print("\n".join("%-22s %3.0f%% della brughiera di oggi, vicine %s" % (n, v * 100, [names[q] for q in sorted(near[k])]) for k, (n, v) in enumerate(zip(names, u)))); print("tutta: %.1f volte; canyon %.0f%% della terra" % (sum(u), 100 * sum(area[4:7]) / sum(area)))
