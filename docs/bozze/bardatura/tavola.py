"""Monta la tavola del corpo della Bardatura. python3 tavola.py <cartella delle foto> (foto: test_bard_model -- --shots=... --only=giro,stadi)"""
import os, sys
from PIL import Image, ImageDraw, ImageFont
P = sys.argv[1]; HERE = os.path.dirname(os.path.abspath(__file__))
F = os.path.join(HERE, "../../../art/fonts/rajdhani/Rajdhani-%s.ttf")
W, H = 2480, 2130; im = Image.new("RGB", (W, H), (13, 13, 17)); d = ImageDraw.Draw(im)
big, name, t = (ImageFont.truetype(F % k, s) for k, s in (("Bold", 76), ("Bold", 40), ("SemiBold", 32)))
def shot(n, x, y, w, h, box):
    im.paste(Image.open("%s/%s.png" % (P, n)).convert("RGB").crop(box).resize((w, h), Image.LANCZOS), (x, y))
d.text((40, 16), "LA BARDATURA", font=big, fill=(236, 228, 216)); d.text((560, 48), "il modello vero, nella brughiera. Sopra di fronte, sotto da dietro.", font=t, fill=(150, 146, 160))
for i, (n, a) in enumerate((("fire", "Furetto"), ("water", "Medusa"), ("earth", "Talpa"), ("nature", "Lumaca"), ("air", "Colibrì"), ("lightning", "Lemure"), ("metal", "Tartaruga"), ("corruption", "Tasso"))):
    x, y = 40 + (i % 4) * 605, 120 + (i // 4) * 820
    shot("giro_%s_128" % n, x, y, 585, 420, (240, 60, 1040, 634)); shot("giro_%s_40" % n, x, y + 428, 585, 330, (200, 95, 1080, 591))
    d.text((x + 14, y + 6), a, font=name, fill=(236, 228, 216))
d.text((40, 1772), "Il segno cresce con lo stadio", font=name, fill=(233, 176, 72))
for i, n in enumerate(("stadio_fire_0", "stadio_fire_1", "stadio_fire_2", "stadio_nature_0", "stadio_nature_1", "stadio_nature_2")):
    shot(n, 40 + i * 403, 1826, 390, 270, (190, 105, 1050, 700))
im.save(os.path.join(HERE, "tavola.jpg"), quality=90)
