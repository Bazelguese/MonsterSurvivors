"""Immagine di controllo degli occhi segnati in data/config/eyes.tres.

Disegna ogni sprite segnato con un cerchio rosso per occhio e il nome sotto,
così Davide può dire dove correggere. Uso:
    python3 tools/eyes_check.py <immagine.png>
"""
import re
import sys

from PIL import Image, ImageDraw

TILE = 300
COLUMNS = 6
LABEL = 40


def read_eyes(path):
    text = open(path, encoding="utf-8").read()
    textures = {key: value for value, key in re.findall(r'path="res://(art/sprites/[^"]+)" id="([^"]+)"', text)}
    entries = []
    for block in text.split("[sub_resource")[1:]:
        sprite = re.search(r'sprite = ExtResource\("([^"]+)"\)', block)
        eyes = re.search(r"eyes = PackedVector3Array\(([^)]*)\)", block)
        note = re.search(r'note = "([^"]*)"', block)
        if not sprite:
            continue
        numbers = [float(x) for x in eyes.group(1).split(",")] if eyes and eyes.group(1).strip() else []
        points = [tuple(numbers[i:i + 3]) for i in range(0, len(numbers), 3)]
        entries.append((textures[sprite.group(1)], points, note.group(1) if note else ""))
    return entries


def main():
    entries = read_eyes("data/config/eyes.tres")
    rows = (len(entries) + COLUMNS - 1) // COLUMNS
    sheet = Image.new("RGB", (COLUMNS * TILE, rows * (TILE + LABEL)), (40, 40, 50))
    draw = ImageDraw.Draw(sheet)
    for index, (path, points, note) in enumerate(entries):
        x0 = (index % COLUMNS) * TILE
        y0 = (index // COLUMNS) * (TILE + LABEL)
        sprite = Image.open(path).convert("RGBA").resize((TILE, TILE), Image.LANCZOS)
        tile = Image.new("RGBA", (TILE, TILE), (70, 70, 82, 255))
        tile.alpha_composite(sprite)
        sheet.paste(tile.convert("RGB"), (x0, y0))
        for u, v, r in points:
            cx, cy, rr = x0 + u * TILE, y0 + v * TILE, max(r * TILE, 3)
            draw.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], outline=(255, 30, 30), width=2)
            draw.ellipse([cx - 1, cy - 1, cx + 1, cy + 1], fill=(255, 30, 30))
        name = path.split("/")[-1][:-4]
        label = "%d. %s: %d %s%s" % (index + 1, name, len(points), "occhio" if len(points) == 1 else "occhi", " (dubbio)" if note else "")
        draw.text((x0 + 6, y0 + TILE + 6), label, fill=(255, 255, 255))
    sheet.save(sys.argv[1])


if __name__ == "__main__":
    main()
