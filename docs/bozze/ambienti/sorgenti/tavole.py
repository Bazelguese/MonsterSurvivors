"""Mette insieme le tavole: a sinistra la telecamera del gioco, a destra la più bassa. python3 tavole.py <cartella delle immagini>"""
import os, sys
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); IN = sys.argv[1]
NAMES = [("lago", "Il lago"), ("palude", "La palude"), ("foresta", "La foresta"), ("vulcano", "Il vulcano"), ("altopiano", "L'altopiano"), ("cratere", "Il cratere"), ("neve", "La neve"), ("costa", "La costa"), ("grano", "I campi"), ("grotta", "La grotta")]
font = ImageFont.truetype(os.path.join(HERE, "../../../../art/fonts/rajdhani/Rajdhani-Bold.ttf"), 42)
for part in range(2):
    W, H, T = 1120, 630, 58; rows = NAMES[part * 5:part * 5 + 5]
    s = Image.new("RGB", (W * 2 + 12, (H + T) * 5), (18, 17, 16)); d = ImageDraw.Draw(s)
    for i, (k, t) in enumerate(rows):
        d.text((16, i * (H + T) + 4), "%d  %s" % (part * 5 + i + 1, t), font=font, fill=(236, 226, 204))
        for q, end in enumerate(("", "_vista")): s.paste(Image.open(os.path.join(IN, k + end + ".png")).convert("RGB").resize((W, H), Image.LANCZOS), (q * (W + 12), i * (H + T) + T))
    s.save(os.path.join(HERE, "..", "tavola_%d.jpg" % (part + 1)), quality=86)
