"""Monta la tavola della Bardatura. python3 tavola.py <cartella delle foto> (foto: test_bard_model -- --shots=... --only=giro,stadi)"""
import os, sys
from PIL import Image, ImageDraw, ImageFont
P = sys.argv[1]; HERE = os.path.dirname(os.path.abspath(__file__))
F = os.path.join(HERE, "../../../art/fonts/rajdhani/Rajdhani-%s.ttf")
W, H = 2600, 1990; im = Image.new("RGB", (W, H), (13, 13, 17)); d = ImageDraw.Draw(im)
big, name, t = (ImageFont.truetype(F % k, s) for k, s in (("Bold", 76), ("Bold", 42), ("SemiBold", 32)))
def shot(n, x, y, w, h, box):
    im.paste(Image.open("%s/%s.png" % (P, n)).convert("RGB").crop(box).resize((w, h), Image.LANCZOS), (x, y))
d.text((40, 16), "LA BARDATURA SPIRITATA", font=big, fill=(236, 228, 216)); d.text((880, 48), "una bestia sola, un carattere per tipo. Nella brughiera: sopra di fronte, sotto da dietro.", font=t, fill=(150, 146, 160))
KINDS = (("neutral", "Neutra"), ("fire", "Fuoco"), ("water", "Acqua"), ("earth", "Terra"), ("nature", "Natura"), ("air", "Aria"), ("lightning", "Fulmine"), ("metal", "Metallo"), ("corruption", "Corruzione"))
for i, (n, a) in enumerate(KINDS):
    x, y = 40 + (i % 5) * 506, 124 + (i // 5) * 930
    shot("giro_%s_128" % n, x, y, 494, 440, (290, 60, 970, 666)); shot("giro_%s_40" % n, x, y + 448, 494, 420, (270, 85, 990, 697))
    d.text((x + 14, y + 6), a, font=name, fill=(236, 228, 216))
x, y = 40 + 4 * 506, 124 + 930
for i in range(3):
    shot("stadio_fire_%d" % i, x, y + i * 292, 494, 284, (150, 120, 1090, 660))
    d.text((x + 14, y + i * 292 + 4), "Stadio %d" % (i + 1), font=t, fill=(233, 176, 72))
im.save(os.path.join(HERE, "tavola.jpg"), quality=90)
