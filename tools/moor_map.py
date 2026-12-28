#!/usr/bin/env python3
"""Il forno delle miniature dei luoghi della brughiera (la strada della fine della partita). Il libro
della mappa lo fa tools/book_model.py.

  python3 tools/moor_map.py            fotografa la brughiera (circa 2 minuti) e ritaglia
  python3 tools/moor_map.py --cut      ritaglia soltanto, dalle foto dell'ultima volta
  python3 tools/moor_map.py --wood     lo stesso per il Bosco vecchio (art/wood/map, data/wood/map_art.tres)

Le foto le fa scenes/tests/moor_map_bake.tscn, con uno schermo finto; restano in .godot/moor_map.
Scrive art/moor/map/*.png e data/zones_spike/map_art.tres. Va rilanciato (e poi si importa) se
cambiano le costruzioni dei luoghi o i colori della brughiera.
"""
import math, os, re, subprocess, sys
import numpy as np
from PIL import Image, ImageFilter

HOME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW, OUT = os.path.join(HOME, ".godot/moor_map"), os.path.join(HOME, "art/moor/map")
DATA = os.path.join(HOME, "data/zones_spike/map_art.tres")
WIDE, HIGH = 1920, 1080
TILT, TALL = math.radians(36.0), 52.0  # la camera delle miniature: gli stessi di zones_map_bake.gd
PIXEL = HIGH / TALL
# file, e quanto è larga la zolla (raggio, in unità): la tana e poi i luoghi nell'ordine di Landmark.
PLACES = [("lair", 27.0), ("stones", 17.0), ("oak", 12.0), ("springs", 13.5), ("tower", 20.0), ("ridge", 24.0), ("mill", 16.5), ("bog", 23.0), ("nest", 14.5)]
KNOWN = [name for name, _ in PLACES[1:]] + ["father"]  # l'ordine di Landmark
WOOD = "--wood" in sys.argv
if WOOD:  # i luoghi nell'ordine di data/config/zones_wood.tres; l'Albero padre è fotografato tre volte più largo
    RAW, OUT, DATA = (os.path.join(HOME, p) for p in (".godot/wood_map", "art/wood/map", "data/wood/map_art.tres"))
    PLACES = [("lair", 27.0), ("oak", 12.0), ("springs", 13.5), ("ridge", 24.0), ("bog", 23.0), ("nest", 14.5), ("stones", 17.0), ("father", 11.0)]
SMALL = 0.5  # le miniature si salvano a metà: sullo schermo sono larghe 300 pixel al massimo
EARTH = np.array([[14, 12, 14], [30, 25, 25], [52, 42, 36], [82, 66, 50]], float)
yy, xx = np.mgrid[0:HIGH, 0:WIDE]


def photos():
    os.makedirs(RAW, exist_ok=True)
    runs = [subprocess.Popen(["xvfb-run", "-a", "-s", f"-screen 0 {WIDE}x{HIGH}x24", os.path.join(HOME, "tools/godot.sh"), "--path", HOME, "--resolution", f"{WIDE}x{HIGH}",
                              f"res://scenes/tests/{'wood' if WOOD else 'moor'}_map_bake.tscn", "--", f"--to={RAW}", f"--part={part}"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) for part in range(4)]
    for run in runs:
        told = run.communicate()[0]
        if "SHADER ERROR" in told or "SCRIPT ERROR" in told or run.returncode:
            sys.exit(told[-3000:])


def photo(name):
    return np.array(Image.open(os.path.join(RAW, name + ".png")).convert("RGBA")).astype(float)


def grain(cell, seed):
    return np.random.RandomState(seed).rand(HIGH // cell + 1, WIDE // cell + 1).repeat(cell, 0).repeat(cell, 1)[:HIGH, :WIDE]


def earth(top, deep, light):
    """La terra sotto una zolla: la forma di sopra, ripetuta più in basso."""
    side, layer = np.zeros_like(top), np.zeros(top.shape)
    for k in range(deep, 0, -1):
        low = np.roll(top, k, 0)
        low[:k] = False
        side |= low
        layer[low] = k
    tone = 0.55 - 0.35 * light - 0.3 * layer / deep + 0.25 * (grain(4, 3) - 0.5)
    out = np.zeros((*top.shape, 4))
    out[side] = np.concatenate([EARTH[np.clip((tone * 4).astype(int), 0, 3)], np.full((*top.shape, 1), 255.0)], -1)[side]
    return out


def lit(rgb, gain, vivid):
    grey = rgb.mean(-1, keepdims=True)
    return np.clip((grey + (rgb - grey) * vivid) * gain + 6, 0, 255)


def mini(k, name, radius, state):
    ground, things = photo(f"place_{k}_{state}_ground"), photo(f"place_{k}_{state}_things")
    gain, vivid = (1.45, 1.05) if state == "free" else (1.4, 0.8)
    squash = math.sin(TILT)
    turn = np.arctan2((yy - HIGH / 2) / squash, xx - WIDE / 2)
    ragged = 1 + 0.03 * np.sin(turn * 5 + k) + 0.02 * np.sin(turn * 11 + 2) + 0.012 * np.sin(turn * 23)
    d = np.hypot(xx - WIDE / 2, (yy - HIGH / 2) / squash) / (radius * PIXEL) / ragged
    disc = d < 1
    # Delle costruzioni resta chi ha i piedi sulla zolla: la colonna sopra il disco.
    feet = disc | ((d < 1.1) & (yy < HIGH / 2))
    above = np.zeros_like(disc)
    for up in range(0, int(11 * PIXEL), 6):
        above |= np.roll(feet, -up, 0)
    out = earth(disc, int(2.6 * PIXEL), np.clip((xx - WIDE / 2) / (radius * PIXEL), -1, 1))
    out[disc] = np.concatenate([lit(ground[..., :3], gain, vivid), np.full((HIGH, WIDE, 1), 255.0)], -1)[disc]
    rim = disc & (d > 0.975)
    out[rim, :3] = np.clip(out[rim, :3] * 1.3 + 18, 0, 255)
    solid = (things[..., 3] > 127) & above
    out[solid] = np.concatenate([lit(things[..., :3], gain, vivid), np.full((HIGH, WIDE, 1), 255.0)], -1)[solid]
    # Il ritaglio tiene il centro della zolla a metà: chi la disegna deve sapere solo quanto è in basso.
    rows, cols = np.where(out[..., 3] > 0)
    half = max(WIDE // 2 - cols.min(), cols.max() + 1 - WIDE // 2)
    box = (WIDE // 2 - half, rows.min(), WIDE // 2 + half, rows.max() + 1)
    im = Image.fromarray(out.astype("uint8")).crop(box)
    size = (round(im.width * SMALL), round(im.height * SMALL))
    im.resize(size, Image.LANCZOS).save(os.path.join(OUT, f"{name}_{state}.png"))
    return [size[0] / 2, (HIGH / 2 - box[1]) * SMALL, 2 * radius * PIXEL * SMALL]


def main():
    if "--cut" not in sys.argv:
        photos()
    os.makedirs(OUT, exist_ok=True)
    told = []
    for k, (name, radius) in enumerate(PLACES):
        told.append(mini(k, name, radius, "held"))
        if k > 0:
            mini(k, name, radius, "free")
    lines = ['[gd_resource type="Resource" script_class="ZonesMapArt" format=3]\n', '[ext_resource type="Script" path="res://scripts/zones_spike/zones_map_art.gd" id="1"]']
    # Un luogo che questa mappa non ha lascia il suo posto alla miniatura della brughiera: non si vede mai.
    here = {name: row for (name, _), row in zip(PLACES, told)}
    names = ["lair"] + (KNOWN if WOOD else KNOWN[:-1])
    folder = {n: OUT[len(HOME) + 1:] if n in here else "art/moor/map" for n in names}
    told = [here.get(n, [1.0, 1.0, 1.0]) for n in names]
    lines += [f'[ext_resource type="Texture2D" path="res://{folder[n]}/{n}_held.png" id="{n}_held"]' for n in names]
    lines += [f'[ext_resource type="Texture2D" path="res://{folder[n]}/{n}_free.png" id="{n}_free"]' for n in names[1:]]
    lines += ['\n[resource]', 'script = ExtResource("1")', 'lair = ExtResource("lair_held")',
              "held = Array[Texture2D]([" + ", ".join(f'ExtResource("{n}_held")' for n in names[1:]) + "])",
              "free = Array[Texture2D]([" + ", ".join(f'ExtResource("{n}_free")' for n in names[1:]) + "])",
              "lair_middle = Vector3(" + ", ".join(f"{v:.1f}" for v in told[0]) + ")",
              "middles = PackedVector3Array(" + ", ".join(f"{v:.1f}" for row in told[1:] for v in row) + ")"]
    open(DATA, "w").write("\n".join(lines) + "\n")
    print("scritte", len(os.listdir(OUT)), "cose in", OUT[len(HOME) + 1:])


main()
