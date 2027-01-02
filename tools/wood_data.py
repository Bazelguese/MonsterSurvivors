"""I dati della notte nel Bosco vecchio (data/wood/ e data/config/zones_wood.tres), dalla radice: python3 tools/wood_data.py

Parte dai dati della brughiera (tools/moor_data.py, da lanciare prima se sono cambiati) e cambia solo quello che è del
posto: luoghi, partenza, tane, sentieri, ore. I posti stanno in tools/wood_places.py, che legge anche il forno della terra:
se cambiano si rilancia pure quello. Quello che manca ancora (attività, eventi...) è nel piano, passo N4.
"""
import math
import random
import re
from pathlib import Path

import numpy as np
from PIL import Image

import wood_places as wood

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data/wood"
OLD = ROOT / "data/zones_spike"
MIDDLE = (-300.0, 60.0)


def around(*spots):
    return [(math.cos(math.radians(a)) * far, math.sin(math.radians(a)) * far) for a, far in spots]


def pack(points, digits=1):
    return "PackedVector2Array(%s)" % ", ".join(("%.*f" % (digits, v)).rstrip("0").rstrip(".") for p in points for v in p)


# I luoghi che ci sono anche nella brughiera: stesso file, altro posto. Il nome cambia dove serve.
SAME = {"oak": None, "springs": None, "ridge": None, "bog": None, "nest": None, "stones": "Cerchio di massi"}
FATHER_TRICK = '''[gd_resource type="Resource" script_class="ZonesTrickData" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/zones_trick_data.gd" id="1"]
[ext_resource type="Resource" path="res://data/vfx/leaf_fan.tres" id="sheet"]
[ext_resource type="Resource" path="res://data/sounds/technique_nature.tres" id="strike_sound"]

[resource]
script = ExtResource("1")
kind = 2
hint = "Dai suoi rami cadono ghiande grandi come massi: porta l'orda dove cadranno"
color = Color(0.62, 0.86, 0.36, 1)
spots = %s
sizes = PackedFloat32Array(5)
every = 5.0
warning = 2.2
enemy_damage = 18.0
tamer_damage = 6.0
lift = 1.2
shove = 3.0
toll = 6
sheet_size = 3.0
sheet = ExtResource("sheet")
strike_sound = ExtResource("strike_sound")
''' % pack(around((200, 9), (330, 12), (90, 6), (250, 17), (30, 19)))
FATHER = '''[gd_resource type="Resource" script_class="StrongholdData" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/stronghold_data.gd" id="1"]
[ext_resource type="Resource" path="res://data/wood/trick_father.tres" id="2"]

[resource]
script = ExtResource("1")
display_name = "Albero padre"
article = "l'"
landmark = 8
center = Vector2(%s, %s)
radius = 29.0
prize_spot = Vector2(0, -7)
trick = ExtResource("2")
obstacle_spots = %s
''' % (*wood.AT["father"], pack(around((150, 13), (60, 22.5))))

# Le ore: quello che serve alle costruzioni della brughiera, e la luce della Terra intatta (WildsHourData).
MOOR = "soil grass_low grass_high path_color leaf_low leaf_high flower moss free_low free_high free_bloom".split()
HOURS = [  # file, nome, da che secondo, ora della brughiera da cui prende le costruzioni, tinta, bordo dell'orda, luce
    ("dusk", "Tramonto", 0, "rust", (1.12, 0.92, 0.86), (1.2, 0.1),
     dict(fog="945a56", sun_color=(1.08, 0.80, 0.66), shade_color=(0.36, 0.33, 0.52), haze_color=(0.62, 0.34, 0.34), haze_sun=(1.0, 0.55, 0.30), wood_air=(0.33, 0.22, 0.26),
          sky_low=(0.95, 0.50, 0.28), sky_mid=(0.60, 0.28, 0.36), sky_high=(0.22, 0.14, 0.34), sky_cloud=(0.95, 0.58, 0.42)), 0.1),
    ("night", "Notte", 90, "night", (0.74, 0.84, 1.06), (1.5, 0.25),
     dict(fog="1b2a42", sun_color=(0.58, 0.80, 1.12), shade_color=(0.24, 0.33, 0.56), haze_color=(0.13, 0.19, 0.34), haze_sun=(0.25, 0.36, 0.58), wood_air=(0.08, 0.15, 0.22),
          sky_low=(0.16, 0.24, 0.40), sky_mid=(0.07, 0.11, 0.25), sky_high=(0.03, 0.04, 0.13), sky_cloud=(0.17, 0.24, 0.42)), 1.0),
    ("moon", "Luna rossa", 90, "moon", (1.15, 0.92, 0.98), (1.3, 0.15),
     dict(fog="3a2026", sun_color=(1.00, 0.60, 0.62), shade_color=(0.44, 0.28, 0.44), haze_color=(0.30, 0.13, 0.18), haze_sun=(0.60, 0.22, 0.22), wood_air=(0.20, 0.11, 0.15),
          sky_low=(0.42, 0.14, 0.17), sky_mid=(0.20, 0.07, 0.15), sky_high=(0.08, 0.03, 0.10), sky_cloud=(0.45, 0.18, 0.22)), 0.6),
]

# Com'è il Bosco a quell'ora ("Luci nella notte", scelto da Davide il 2026-12-28): di notte blu, coi funghi che fanno luce;
# al tramonto ancora caldo, e le luci si accendono appena. Poi quanto è fitta la foschia bassa e quanto fanno luce (dream).
LOOKS = {
    "dusk": dict(
        wood_soil="2b2c1a", wood_low="3f4a24", wood_high="66703a", litter_low="38291a", litter_high="604628", moss_low="4f6430", moss_high="7f8f48",
        fallen_low="7a4a24", fallen_high="a87434", trail_low="4e3d2a", trail_high="80684a", plant_low="3c5226", plant_high="8a9a4a",
        wood_leaf="3a4c22", wood_leaf_high="86863a", bark_dark="46342a", bark_light="826a52", stone_low="4a4644", stone_mid="78706a",
        stone_high="a89c90", bell="b0a4e8", foxglove="d8b0c8", cap="d8b088", glow_color="b0a060", mist_color="7a5a58", beam_tone="5a3a24",
        spark_tone="ffd070"),
    "night": dict(
        wood_soil="151d1e", wood_low="1b3634", wood_high="2f5a4c", litter_low="1c1a1c", litter_high="35302e", moss_low="24484a", moss_high="3d7466",
        fallen_low="4a4038", fallen_high="6d6250", trail_low="454258", trail_high="7a7690", plant_low="183a38", plant_high="4c8a70",
        wood_leaf="17353a", wood_leaf_high="3b7068", bark_dark="3a3444", bark_light="74708a", stone_low="2a3040", stone_mid="4c5870",
        stone_high="8b9ab0", bell="8f9cf0", foxglove="d8d2f0", cap="7ff2dc", glow_color="3fd6c0", mist_color="2e4f78", beam_tone="2a4a78",
        spark_tone="c8f07a"),
    "moon": dict(
        wood_soil="151d1e", wood_low="33292f", wood_high="5a444a", litter_low="1c1a1c", litter_high="35302e", moss_low="4a3a48", moss_high="78586a",
        fallen_low="4a4038", fallen_high="6d6250", trail_low="4e3c46", trail_high="826a74", plant_low="38303a", plant_high="86687a",
        wood_leaf="3a2630", wood_leaf_high="7a4c58", bark_dark="3a3444", bark_light="74708a", stone_low="2a3040", stone_mid="4c5870",
        stone_high="8b9ab0", bell="e098b0", foxglove="d8d2f0", cap="ff8a90", glow_color="e0505c", mist_color="5c2c3c", beam_tone="6a2830",
        spark_tone="ffa080"),
}
MIST = {"dusk": (0.45, 0.15), "night": (0.75, 1.0), "moon": (0.7, 0.85)}


def color(v):
    v = [int(v[k:k + 2], 16) / 255 for k in (0, 2, 4)] if isinstance(v, str) else v
    return "Color(%s, 1)" % ", ".join(str(round(c, 4)) for c in v)


def hour(name, label, start, like, tint, rim, light, stars):
    old = (OLD / f"hour_{like}.tres").read_text()
    lines = ["%s = %s" % (field, re.search(rf"^{field} = (.*)$", old, re.M)[1]) for field in MOOR]
    lines += ["%s = %s" % (field, color(v)) for field, v in {**light, **LOOKS[name]}.items()]
    lines += ["mist_most = %s" % MIST[name][0], "dream = %s" % MIST[name][1]]
    return f'''[gd_resource type="Resource" script_class="WildsHourData" format=3]

[ext_resource type="Script" path="res://scripts/resources/wilds_hour_data.gd" id="1"]

[resource]
script = ExtResource("1")
display_name = "{label}"
from = {float(start)}
{chr(10).join(lines)}
sky_stars = {stars}
tint = {color(tint)}
cloud_dark = 0.3
rim_wide = {rim[0]}
rim_light = {rim[1]}
'''


def places():
    names = []
    for name, label in SAME.items():
        text = (OLD / f"{name}.tres").read_text()
        text = re.sub(r"^center = .*$", "center = Vector2(%s, %s)" % wood.AT[name], text, flags=re.M)
        if label:
            text = re.sub(r"^display_name = .*$", f'display_name = "{label}"', text, flags=re.M)
        (OUT / f"{name}.tres").write_text(text)
        names.append(name)
    (OUT / "trick_father.tres").write_text(FATHER_TRICK)
    (OUT / "father.tres").write_text(FATHER)
    return names + ["father"]


def errand_spots():
    """I posti delle attività: slarghi fra gli alberi, lontani da luoghi, tane, falò e bordo, vicino ai sentieri. Gli
    stessi margini della brughiera (moor_data.py); che ci sia spazio lo dicono i segni sfornati."""
    marks = np.asarray(Image.open(ROOT / "art/wilds/wood_walk.png"))
    x0, z0, cell = -1320.0, -1060.0, 2.0
    zs, xs = np.indices(marks.shape)
    xs, zs = x0 + xs * cell, z0 + zs * cell
    far = lambda p, q: math.hypot(p[0] - q[0], p[1] - q[1])

    def to_road(p):
        best = 1e9
        for a, b in wood.ROADS:
            dx, dz = b[0] - a[0], b[1] - a[1]
            t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / (dx * dx + dz * dz)))
            best = min(best, far(p, (a[0] + dx * t, a[1] + dz * t)))
        return best

    def room(p):
        j, i = int((p[1] - z0) / cell), int((p[0] - x0) / cell)
        part = (slice(j - 9, j + 10), slice(i - 9, i + 10))
        near = np.hypot(xs[part] - p[0], zs[part] - p[1])
        return not (marks[part][near < 6.5] != 0).any() and not (marks[part][near < 16] == 1).any()
    rng, found = random.Random(43), []
    for apart in (56.0, 50.0, 44.0, 38.0):
        for _ in range(12000):
            if len(found) == 30:
                return found
            p = (rng.uniform(-600, -30), rng.uniform(-300, 410))
            if (all(far(p, at) > (wood.RIDGE_HALF[0] if name == "ridge" else wood.RADIUS) + 23.0 for name, at in wood.AT.items())
                    and all(far(p, lair) > wood.LAIR_RADIUS + 24.0 for lair in wood.LAIRS) and far(p, wood.START) > 30.0 and far(p, wood.FATHER) > 34.0
                    and 5.0 < to_road(p) < 60.0 and all(far(p, q) > apart for q in found) and room(p)):
                found.append(p)
    return found


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    names = places()
    for one in HOURS:
        (OUT / f"hour_{one[0]}.tres").write_text(hour(*one))
    text = (ROOT / "data/config/zones_spike.tres").read_text()
    # Via i luoghi e le ore della brughiera, dentro quelli del Bosco.
    text = re.sub(r'^\[ext_resource [^\n]*id="[ph]\d+"\]\n', "", text, flags=re.M)
    links = "".join(f'[ext_resource type="Resource" path="res://data/wood/{n}.tres" id="p{k}"]\n' for k, n in enumerate(names))
    links += "".join(f'[ext_resource type="Resource" path="res://data/wood/hour_{h[0]}.tres" id="h{k}"]\n' for k, h in enumerate(HOURS))
    text = text.replace("\n[resource]\n", links + "\n[resource]\n", 1)

    def put(field, value):
        nonlocal text
        line = f"{field} = {value}"
        text, times = re.subn(rf"^{field} = .*$", lambda m: line, text, flags=re.M)
        if not times:
            text = text.rstrip("\n") + "\n" + line + "\n"
    text = text.replace("res://data/zones_spike/map_book.tres", "res://data/wood/map_book.tres")
    refs = lambda letter, count: ", ".join(f'ExtResource("{letter}{k}")' for k in range(count))
    put("places", 'Array[ExtResource("2")]([%s])' % refs("p", len(names)))
    put("starts", pack([wood.START]))
    put("lairs", pack(wood.LAIRS))
    put("paths", "Array[Vector4]([%s])" % ", ".join("Vector4(%s, %s, %s, %s)" % (*a, *b) for a, b in wood.ROADS))
    put("middle", "Vector2(%s, %s)" % MIDDLE)
    put("hours", 'Array[ExtResource("11")]([%s])' % refs("h", len(HOURS) - 1))
    put("moon_look", 'ExtResource("h%d")' % (len(HOURS) - 1))
    put("hour_seconds", "80.0")
    put("fresh_places", "1")
    spots = errand_spots()
    put("errand_spots", pack(spots))
    # La grande carica vuole un campo aperto, e nel bosco non c'è: esce dal mazzo degli eventi. Il boss che si fa
    # vivo è solo della brughiera (Davide, 2027-01-01: "Attinenti a solo la brughiera").
    put("plains", "PackedVector2Array()")
    for left_out in ("charge", "visit", "wisps", "star", "dare", "night", "awake"):
        line = re.search(r'\[ext_resource [^\n]*event_%s.tres" id="(\w+)"\]\n' % left_out, text)
        text = text.replace(line[0], "")
        kinds = re.search(r"^event_kinds = .*$", text, re.M)[0]
        text = text.replace(kinds, re.sub(r'(, )?ExtResource\("%s"\)' % line[1], "", kinds))
    # Dove passano creatura rara e Colosso, e quanto lontano comincia il temporale: il Bosco è più largo della brughiera.
    put("roam", "Rect2(-590, -285, 550, 685)")
    put("storm_ends", "380.0")
    put("quarter_areas", "Array[Rect2]([%s])" % ", ".join("Rect2(%g, %g, %g, %g)" % q for q in wood.QUARTERS))
    put("quarter_edge", "Rect2(%g, %g, %g, %g)" % wood.EDGE)
    (ROOT / "data/config/zones_wood.tres").write_text(text)
    (ROOT / "data/config/wood_arena.tres").write_text('''[gd_resource type="Resource" script_class="ArenaConfig" format=3]

[ext_resource type="Script" path="res://scripts/resources/arena_config.gd" id="1"]
[ext_resource type="Resource" path="res://data/wilds/wood_shape.tres" id="2"]

[resource]
script = ExtResource("1")
size = 2640.0
edge_margin = 4.0
shape = ExtResource("2")
''')
    print("Bosco di notte: %d luoghi, %d sentieri, %d ore, %d posti per le attività." % (len(names), len(wood.ROADS), len(HOURS), len(spots)))


main()
