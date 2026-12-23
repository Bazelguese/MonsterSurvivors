# Scrive i dati della brughiera (prova 1, docs/PIANO_ZONE.md): le colline
# (data/terrain/moor.tres), le tre roccaforti (data/zones_spike/) e i numeri
# (data/config/zones_spike.tres, solo posti ed eserciti: il resto sono i valori di
# scripts/zones_spike/zones_config.gd). Dalla radice: python3 tools/moor_data.py
import math, random
SIDE = 480.0
PLACES = [  # file, nome, che cosa c'è in mezzo, centro, esercito, vivi attorno, dove si accende
    # il premio rispetto al centro. L'elemento, il guardiano e il premio li sorteggia ZonesDraw.
    ("stones", "Cerchio di pietre", 0, (-123.0, -91.0), 600, 120, (5.6, 4.2)),
    ("oak", "Quercia folgorata", 1, (131.0, -83.0), 700, 190, (-7.6, 4.8)),
    ("springs", "Fonte calda", 2, (-144.0, 101.0), 800, 260, (0.0, 0.0)),
]
RADIUS, LAIR, LAIR_RADIUS = 29.0, (0.0, -179.0), 10.0
HILLS, SEED = 150, 41
MAX_STEEP = 0.26  # altezza / raggio: con questa la collina sale al massimo di 22 gradi


def far(p, q):
    return math.hypot(p[0] - q[0], p[1] - q[1])


def to_segment(p, b):
    """Distanza di p dal sentiero dritto che va dalla partenza a b."""
    t = max(0.0, min(1.0, (p[0] * b[0] + p[1] * b[1]) / (b[0] ** 2 + b[1] ** 2)))
    return far(p, (b[0] * t, b[1] * t))


def hills():
    rng, found = random.Random(SEED), []
    for _ in range(20000):
        if len(found) == HILLS:
            break
        reach = rng.uniform(9.0, 19.0)
        half = SIDE / 2 - reach - 3.0
        p = (rng.uniform(-half, half), rng.uniform(-half, half))
        height = min(reach * rng.uniform(0.17, MAX_STEEP), 4.0)
        clear = (all(far(p, place[3]) > RADIUS + reach + 1.0 for place in PLACES)
                 and far(p, LAIR) > 24.0 + reach and far(p, (0.0, 0.0)) > 9.0 + reach
                 and all(to_segment(p, b) > 5.0 + reach * 0.6 for b in [q[3] for q in PLACES] + [LAIR])
                 and all(far(p, q) > (reach + q[2]) * 0.72 for q in found))
        if clear:
            found.append((p[0], p[1], reach, height))
    return found


def number(v):
    return f"{v:.1f}".rstrip("0").rstrip(".")


rows = ", ".join("Vector4(%s)" % ", ".join(number(v) for v in hill) for hill in hills())
open("data/terrain/moor.tres", "w").write(f"""[gd_resource type="Resource" script_class="TerrainData" format=3]

[ext_resource type="Script" path="res://scripts/resources/terrain_data.gd" id="1"]

[resource]
script = ExtResource("1")
size = {SIDE}
cell = 1.0
hills = Array[Vector4]([{rows}])
""")
for name, label, landmark, center, army, field, spot in PLACES:
    open(f"data/zones_spike/{name}.tres", "w").write(f"""[gd_resource type="Resource" script_class="StrongholdData" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/stronghold_data.gd" id="1"]

[resource]
script = ExtResource("1")
display_name = "{label}"
landmark = {landmark}
center = Vector2({number(center[0])}, {number(center[1])})
radius = {RADIUS}
army = {army}
field = {field}
prize_spot = Vector2({number(spot[0])}, {number(spot[1])})
""")
PRIZES = [  # file, ZonesPrizeData.Kind, nome, colore, cosa fa
    ("cure", 0, "Cura", "0.45, 0.92, 0.55", "Domatore e mostri tornano sani, riserva compresa. Chi è a terra si rialza."),
    ("evolution", 1, "Evoluzione", "1, 0.8, 0.3", "Un mostro in campo sale di stadio subito."),
    ("moves", 2, "Mosse scordate", "0.45, 0.78, 1", "Un mostro in campo impara una mossa rifiutata, lasciata o non ancora arrivata."),
]
for name, kind, label, color, sentence in PRIZES:
    open(f"data/zones_spike/prize_{name}.tres", "w").write(f"""[gd_resource type="Resource" script_class="ZonesPrizeData" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/zones_prize_data.gd" id="1"]

[resource]
script = ExtResource("1")
kind = {kind}
display_name = "{label}"
color = Color({color}, 1)
sentence = "{sentence}"
""")
ELEMENTS = ["fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption"]
links = "\n".join(f'[ext_resource type="Resource" path="res://data/zones_spike/{p[0]}.tres" id="p{k}"]' for k, p in enumerate(PLACES))
links += "".join(f'\n[ext_resource type="Resource" path="res://data/enemies/{e}_elite.tres" id="g{k}"]' for k, e in enumerate(ELEMENTS))
links += "".join(f'\n[ext_resource type="Resource" path="res://data/zones_spike/prize_{p[0]}.tres" id="r{k}"]' for k, p in enumerate(PRIZES))
guards = ", ".join(f'ExtResource("g{k}")' for k in range(len(ELEMENTS)))
prizes = ", ".join(f'ExtResource("r{k}")' for k in range(len(PRIZES)))
names = ", ".join(f'ExtResource("p{k}")' for k in range(len(PLACES)))
open("data/config/zones_spike.tres", "w").write(f"""[gd_resource type="Resource" script_class="ZonesConfig" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/zones_config.gd" id="1"]
[ext_resource type="Script" path="res://scripts/zones_spike/stronghold_data.gd" id="2"]
[ext_resource type="Script" path="res://scripts/resources/enemy_data.gd" id="3"]
[ext_resource type="Script" path="res://scripts/zones_spike/zones_prize_data.gd" id="4"]
[ext_resource type="Resource" path="res://data/bosses/rampasso.tres" id="boss"]
{links}

[resource]
script = ExtResource("1")
strongholds = Array[ExtResource("2")]([{names}])
lair = Vector2({number(LAIR[0])}, {number(LAIR[1])})
lair_radius = {LAIR_RADIUS}
boss = ExtResource("boss")
guardians = Array[ExtResource("3")]([{guards}])
prizes = Array[ExtResource("4")]([{prizes}])
""")
print(rows.count("Vector4"), "colline")
