"""La tavola del plastico: nomi sopra all'immagine, poi quattro luoghi da vicino. python3 tavola_mondo.py <cartella delle immagini>"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); IN = sys.argv[1]; ROOT = os.path.join(HERE, "../../../../")
F = lambda n, w="Bold": ImageFont.truetype(os.path.join(ROOT, "art/fonts/rajdhani/Rajdhani-%s.ttf" % w), n)
s = Image.open(os.path.join(IN, "mondo.png")).convert("RGB"); D = ImageDraw.Draw(s); P = json.load(open(os.path.join(IN, "mondo.json"))); R = s.width / 1920 # le coordinate escono sulla finestra da 1920
P = {n: [[a * R, b * R] for a, b in v] if n == "oggi" else [v[0] * R, v[1] * R, v[2]] for n, v in P.items()}
COL = {0: (222, 226, 170), 1: (255, 176, 120), 2: (246, 214, 124), 20: (255, 240, 140)}
def label(x, y, t, col, n=36): D.text((x, y), t, font=F(n), fill=col, anchor="mm", stroke_width=6, stroke_fill=(16, 14, 12))
q = P.pop("oggi")
for i in range(0, 96, 2): D.line([tuple(q[i]), tuple(q[i + 1])], fill=(255, 255, 255), width=7)
bx = sum(p[0] for p in q) / len(q); by = max(p[1] for p in q)
label(bx, by + 28, "la brughiera di oggi, in scala", (255, 255, 255), 34)
for n, (x, y, k) in P.items():
    if n.startswith("campo"):
        r = 27; D.ellipse((x - r, y - r, x + r, y + r), fill=(64, 40, 22) if k == 11 else (34, 33, 33), outline=(244, 170, 60) if k == 11 else (190, 182, 164), width=5)
        f = [(x, y - 18), (x + 11, y + 2), (x + 7, y + 13), (x - 7, y + 13), (x - 11, y + 2)]; D.polygon(f, fill=(240, 110, 36) if k == 11 else (120, 114, 102))
    elif n == "gola": label(x + 170, y, "la gola: non si passa", COL[1], 36)
    elif n == "Il passo": D.ellipse((x - 34, y - 34, x + 34, y + 34), outline=COL[20], width=7); label(x, y + 60, "IL PASSO", COL[20], 44)
    elif n == "L'isola": label(x + 105, y + 6, "L'isola", COL[20], 36)
    else: label(x, y + (70 if k != 1 else 56), n, COL[k])
s = s.crop((0, 90, s.width, s.height)); W = 2000; m = s.resize((W, round(s.height * W / s.width)), Image.LANCZOS); T = 150; w = (W - 10) // 2; h = w * 9 // 16; o = Image.new("RGB", (W, T + m.height + 2 * (h + 10)), (18, 17, 16)); D = ImageDraw.Draw(o)
D.text((16, 2), "Due brughiere, un solo passo: la mappa grande", font=F(56), fill=(240, 230, 206)); D.text((18, 62), "2400 per 1800 unità: diciannove volte la brughiera di oggi. Venti luoghi, sette accampamenti, un solo punto per passare", font=F(32, "SemiBold"), fill=(186, 176, 152)); x = 20
for col, t in (((244, 150, 50), "accampamento da cui si parte"), ((170, 162, 146), "da accendere"), (COL[0], "prima brughiera"), (COL[1], "canyon"), (COL[2], "seconda brughiera"), (COL[20], "passaggio e segreto")):
    D.ellipse((x, 114, x + 20, 134), fill=col); D.text((x + 30, 104), t, font=F(28, "SemiBold"), fill=(206, 198, 178)); x += 62 + F(28, "SemiBold").getlength(t)
o.paste(m, (0, T))
for i, (n, t) in enumerate((("lago", "Lago nero: case sull'acqua"), ("ossario", "Ossario: le ossa di qualcosa di enorme"), ("cratere", "Cratere: è caduta una pietra viva"), ("rocca", "Rocca del boss: si vede da lontano"))):
    v = Image.open(os.path.join(IN, "mondo_%s.png" % n)).convert("RGB").resize((w, h), Image.LANCZOS); ImageDraw.Draw(v).text((18, h - 50), t, font=F(34), fill=(246, 238, 214), stroke_width=5, stroke_fill=(16, 14, 12)); o.paste(v, ((i % 2) * (w + 10), T + m.height + 10 + (i // 2) * (h + 10)))
o.save(os.path.join(HERE, "..", "mondo.jpg"), quality=87); s.save(os.path.join(HERE, "..", "mondo_pianta.jpg"), quality=88)
