# Scrive i dati della brughiera (docs/PIANO_ZONE.md): le colline
# (data/terrain/moor.tres), gli otto luoghi (data/zones_spike/) e i numeri
# (data/config/zones_spike.tres, solo posti e premi: il resto sono i valori di
# scripts/zones_spike/zones_config.gd). Dalla radice: python3 tools/moor_data.py
import math, os, random
from line_data import LINES
SIDE = 480.0
RADIUS, LAIR_RADIUS = 29.0, 22.0


def around(*spots):
    """Punti dati come (gradi, distanza dal centro)."""
    return [(math.cos(math.radians(a)) * far, math.sin(math.radians(a)) * far) for a, far in spots]


# L'articolo di ogni luogo, per le frasi ("Liberi la Torbiera", "alla Torbiera").
ARTICLES = {"stones": "il", "oak": "la", "springs": "la", "tower": "la", "ridge": "la", "mill": "il", "bog": "la", "nest": "il"}
RIDGE_TURN = -35.0  # da che parte è lunga la Cresta
PLACES = [  # file, nome, che cosa c'è in mezzo, centro, dove si accende il premio, da dove arriva
    # l'orda (vuoto = da ogni lato), se si vede uscire da lì, forma (mezza lunghezza, mezza
    # larghezza; niente = un cerchio). Quali sono roccaforti, elemento, esercito, guardiano e
    # premio li sorteggia ZonesDraw.
    ("stones", "Cerchio di pietre", 0, (-123.0, -91.0), (5.6, 4.2), [], False, None),
    ("oak", "Quercia folgorata", 1, (131.0, -83.0), (-7.6, 4.8), [], False, None),
    ("springs", "Fonte calda", 2, (-144.0, 101.0), (0.0, 0.0), around((88.6, 25.0), (208.6, 25.0)), False, None),
    ("tower", "Torre caduta", 3, (5.0, 10.0), (-6.0, 6.0), [], False, None),
    ("ridge", "Cresta di ferro", 4, (151.0, 106.0), (0.0, 0.0), around((RIDGE_TURN, 35.0), (RIDGE_TURN + 180.0, 35.0)), False, (40.0, 13.0)),
    ("mill", "Mulino spezzato", 5, (197.0, 8.0), (-7.0, 6.0), [], False, None),
    ("bog", "Torbiera", 6, (-197.0, -3.0), (0.0, 0.0), around((45.0, 17.0), (135.0, 17.0), (225.0, 17.0), (315.0, 17.0)), True, None),
    ("nest", "Grande nido", 7, (5.0, 161.0), (0.0, 0.0), [], False, None),
]
BOG_POOLS = [(x, y, 4.2) for x, y in around((45.0, 17.0), (135.0, 17.0), (225.0, 17.0), (315.0, 17.0))] + [(1.0, 21.0, 2.4), (-22.0, -2.0, 2.8)]
BOSSES = ["padrone", "lombrico", "squalo", "coro"]  # chi ci può essere nella tana (docs/PIANO_BOSS_SORTEGGIO.md)
SPREADS = {"ridge": 1.6}  # quanto si sparpaglia chi arriva da un punto (senza: 3.5)
# La cosa speciale di ogni luogo (ZonesTrickData): genere, frase, colore dell'effetto, punti,
# larghezze, e i numeri che servono a quel genere. I suoni sono in data/sounds/, i disegni in data/vfx/.
TRICKS = {
    "stones": (1, "Una tecnica che tocca una pietra riparte da quella di fronte", "0.5, 0.9, 1", around(*[(7.0 + 30.0 * n, 14.5) for n in range(12)]), [0.8],
               dict(echo_share=0.5)),
    "oak": (2, "Ogni 20 secondi cade un fulmine: porta l'orda sotto l'albero", "0.98, 0.85, 0.2", [(0.0, 0.0)], [12.0],
            dict(every=20.0, warning=3.0, enemy_damage=30.0, tamer_damage=8.0, toll=10, sheet_size=5.0, sheet="thunder", warning_sound="elite_warning", strike_sound="technique_lightning")),
    "springs": (2, "Le pozze eruttano a turno: chi c'è sopra vola", "0.25, 0.5, 0.95", around((28.6, 8.5), (148.6, 8.5), (268.6, 8.5)), [4.4, 3.6, 4.0],
                dict(every=4.0, warning=2.0, enemy_damage=8.0, tamer_damage=5.0, lift=2.2, shove=3.0, toll=3, sheet_size=2.0, sheet="pillar", strike_sound="technique_water")),
    "tower": (5, "Suona la campana con E: ne arrivano 100 insieme, poi 10 secondi di calma", "1, 0.82, 0.29", [(9.0, 4.0)], [1.0],
              dict(crowd=40, call_size=100, calm=10.0, reach=3.0, strike_sound="bell_toll")),
    "ridge": (0, "Arrivano in fila dalle due punte: usa i colpi in linea", "0.75, 0.78, 0.85", [], [1.0], {}),
    "mill": (4, "La pala gira e spinge via tutti: camminale davanti", "0.8, 0.6, 0.4", [(0.0, 0.0)], [0.9, 21.0],
             dict(speed=14.0, warning=2.0, enemy_damage=6.0, tamer_damage=5.0, lift=1.0, shove=4.0, toll=8)),
    "bog": (6, "Batti i nemici attorno a una pozza e si chiude. Il fango rallenta chi non vola", "0.55, 0.42, 0.25", [p[:2] for p in BOG_POOLS], [p[2] for p in BOG_POOLS],
            dict(kills_to_dry=60, kill_reach=10.0, mud_pace=0.55, strike_sound="technique_earth")),
    "nest": (3, "Ogni 30 secondi passa la madre: la sua ombra spazza via tutti", "0.6, 0.85, 1", [(0.0, 0.0)], [6.0],
             dict(every=30.0, warning=2.5, speed=15.0, enemy_damage=30.0, tamer_damage=8.0, lift=1.4, shove=4.0, toll=15, warning_sound="duel_roar", strike_sound="technique_air")),
}
# Dove può stare l'ostacolo di ogni luogo: Rovi e Palude fra i nemici, Rupe e Occhio verso il bordo; tutti
# e due lontani da premio, cosa speciale e punti da cui arriva l'orda.
OBSTACLE_SPOTS = {
    "stones": around((200.0, 9.5), (285.0, 22.5)), "oak": around((60.0, 17.0), (320.0, 22.5)), "springs": around((328.6, 15.0), (328.6, 22.5)),
    "tower": around((95.0, 14.0), (20.0, 21.5)), "ridge": [(13.1, -7.4), (-5.0, 13.8)], "mill": around((150.0, 24.0), (60.0, 24.0)),
    "bog": around((270.0, 9.5), (275.0, 23.5)), "nest": around((111.0, 8.5), (250.0, 22.5)),
}
GROUNDS = {  # nome, cosa fa, Pattern, numeri (ZonesGroundData), terra scura, terra chiara, luce, toni delle cose sparse, quanto brillano, quanto sono alte
    "embers": ("Campo di braci", "I nemici arrivano già scottati", 0, dict(burn_damage=0.5, burn_seconds=5.0),
               "0.10, 0.08, 0.09", "0.24, 0.18, 0.17", "1, 0.45, 0.12", ("0.07, 0.05, 0.06", "0.16, 0.11, 0.11", "0.3, 0.2, 0.17"), 1.0, 0.6),
    "thorns": ("Rovi sani", "Pungono e rallentano i nemici", 1, dict(slow=0.2, sting=0.25),
               "0.13, 0.25, 0.13", "0.27, 0.45, 0.2", "0.75, 0.95, 0.4", ("0.09, 0.2, 0.1", "0.2, 0.42, 0.19", "0.48, 0.7, 0.3"), 0.0, 1.0),
    "rubble": ("Campo di macerie", "I nemici arrivano ammaccati, e vanno piano", 2, dict(slow=0.3, unbalance_seconds=4.0),
               "0.24, 0.2, 0.16", "0.5, 0.42, 0.31", "0.75, 0.55, 0.25", ("0.2, 0.17, 0.15", "0.42, 0.36, 0.28", "0.68, 0.6, 0.46"), 0.0, 1.0),
    "shards": ("Campo di schegge", "Chi corre si taglia", 3, dict(sting=0.5, stings_runners_only="true"),
               "0.17, 0.19, 0.22", "0.36, 0.4, 0.45", "0.88, 0.95, 1", ("0.16, 0.18, 0.22", "0.42, 0.46, 0.53", "0.85, 0.9, 0.97"), 0.15, 1.0),
    "clearwater": ("Acqua pulita", "Ai corrotti fa male", 4, dict(sting=0.4),
                   "0.07, 0.24, 0.31", "0.16, 0.44, 0.5", "0.72, 0.96, 1", ("0.1, 0.25, 0.3", "0.3, 0.55, 0.58", "0.56, 0.8, 0.8"), 0.0, 0.55),
    "windswept": ("Aria pulita", "I nemici picchiano più piano, e si vede più lontano", 5, dict(weaken=0.35, view=1.18),
                  "0.23, 0.31, 0.24", "0.47, 0.57, 0.42", "0.86, 0.98, 0.95", ("0.17, 0.24, 0.2", "0.38, 0.47, 0.37", "0.7, 0.78, 0.62"), 0.0, 0.5),
    "charged": ("Campo carico", "Ogni 5 secondi una scossa corre sul campo", 6, dict(shock_every=5.0, shock_speed=15.0, shock_damage=2.0, shock_stun=0.5),
                "0.13, 0.12, 0.19", "0.27, 0.26, 0.34", "1, 0.9, 0.35", ("0.12, 0.11, 0.17", "0.3, 0.28, 0.36", "0.72, 0.7, 0.62"), 1.0, 1.0),
    "gazed": ("Sguardo voltato", "Chi finisce nello sguardo perde le forze", 7, dict(gaze_width=0.3, gaze_swing=1.3, gaze_seconds=9.0, slow=0.5, weaken=0.5, sting=1.5, lasts=1.5),
              "0.17, 0.09, 0.17", "0.34, 0.2, 0.32", "1, 0.55, 0.85", ("0.15, 0.09, 0.15", "0.35, 0.22, 0.34", "0.7, 0.48, 0.64"), 0.9, 1.0),
}
OBSTACLES = [  # file, ZonesObstacleData.Kind, nome, con l'articolo, quando cade, elementi, terreni, colore, larghezza
    ("brambles", 0, "Rovi corrotti", "i Rovi", ("I Rovi bruciano!", "I Rovi sono guariti!"), ("fire", "nature"), ("embers", "thorns"), "0.8, 0.42, 0.72", 2.8),
    ("cliff", 1, "Rupe pericolante", "la Rupe", ("La Rupe è crollata!", "La Rupe è in schegge!"), ("earth", "metal"), ("rubble", "shards"), "0.72, 0.62, 0.78", 3.0),
    ("marsh", 2, "Palude di miasmi", "la Palude", ("La Palude è lavata!", "I miasmi sono spazzati!"), ("water", "air"), ("clearwater", "windswept"), "0.7, 0.8, 0.3", 3.0),
    ("eye", 3, "Pietra con l'occhio", "l'Occhio", ("L'Occhio si sovraccarica!", "L'Occhio cambia padrone!"), ("lightning", "corruption"), ("charged", "gazed"), "0.95, 0.3, 0.32", 2.6),
]
STARTS = [(0.0, -75.0), (82.0, 18.0), (0.0, 86.0), (-78.0, 22.0)]
LAIRS = [(0.0, -179.0), (-189.0, -184.0), (189.0, -184.0)]
AT = {p[0]: p[3] for p in PLACES}
ROADS = [(STARTS[0], AT["tower"]), (STARTS[0], AT["stones"]), (STARTS[0], AT["oak"]), (STARTS[0], LAIRS[0]),
         (STARTS[1], AT["tower"]), (STARTS[1], AT["mill"]), (STARTS[1], AT["ridge"]), (STARTS[2], AT["tower"]), (STARTS[2], AT["nest"]),
         (STARTS[3], AT["tower"]), (STARTS[3], AT["bog"]), (STARTS[3], AT["springs"]), (AT["stones"], LAIRS[1]), (AT["oak"], LAIRS[2]),
         (AT["stones"], AT["bog"]), (AT["springs"], AT["nest"]), (AT["nest"], AT["ridge"]), (AT["oak"], AT["mill"])]
# Il sentiero in cima alla Cresta, per tutta la sua lunghezza.
ROADS.append(tuple((AT["ridge"][0] + p[0], AT["ridge"][1] + p[1]) for p in around((RIDGE_TURN, 33.0), (RIDGE_TURN + 180.0, 33.0))))
# Il dosso della Cresta: colline basse in fila.
RIDGE = [(AT["ridge"][0] + p[0], AT["ridge"][1] + p[1], 17.0, 2.6) for p in around(*[(RIDGE_TURN, -32.0 + 8.0 * k) for k in range(9)])]
HILLS, SEED, ERRAND_SPOTS = 150, 41, 30
PLAIN = 40.0  # quanto è largo il campo della grande carica (plain_radius di ZonesConfig)
MAX_STEEP = 0.26  # altezza / raggio: con questa la collina sale al massimo di 22 gradi


def far(p, q):
    return math.hypot(p[0] - q[0], p[1] - q[1])


def to_road(p, road):
    """Distanza di p da un sentiero."""
    (ax, ay), (bx, by) = road
    dx, dy = bx - ax, by - ay
    t = max(0.0, min(1.0, ((p[0] - ax) * dx + (p[1] - ay) * dy) / (dx * dx + dy * dy)))
    return far(p, (ax + dx * t, ay + dy * t))


def hills():
    rng, found = random.Random(SEED), []
    for _ in range(60000):
        if len(found) == HILLS:
            break
        reach = rng.uniform(9.0, 19.0)
        half = SIDE / 2 - reach - 3.0
        p = (rng.uniform(-half, half), rng.uniform(-half, half))
        height = min(reach * rng.uniform(0.17, MAX_STEEP), 4.0)
        clear = (all(far(p, place[3]) > (place[7][0] if place[7] else RADIUS) + reach + 1.0 for place in PLACES)
                 and all(far(p, lair) > 24.0 + reach for lair in LAIRS) and all(far(p, start) > 9.0 + reach for start in STARTS)
                 and all(to_road(p, road) > 5.0 + reach * 0.6 for road in ROADS)
                 and all(far(p, q) > (reach + q[2]) * 0.72 for q in found))
        if clear:
            found.append((p[0], p[1], reach, height))
    return found


def errand_spots():
    """I posti delle attività: radure lontane da luoghi, tane, partenze e bordo, vicino ai sentieri."""
    rng, found, lumps = random.Random(SEED + 1), [], RIDGE + hills()
    # Sulla mappa grande, sopra e sotto ogni luogo ci sono nome e premio: lì niente simboli.
    named = [(place[3], place[7][0] if place[7] else RADIUS) for place in PLACES]
    for apart in (50.0, 44.0, 38.0, 36.0):
        for _ in range(30000):
            if len(found) == ERRAND_SPOTS:
                return found
            half = SIDE / 2 - 24.0
            p = (rng.uniform(-half, half), rng.uniform(-half, half))
            if (all(far(p, place[3]) > (place[7][0] if place[7] else RADIUS) + 23.0 for place in PLACES)
                    and all(far(p, lair) > LAIR_RADIUS + 24.0 for lair in LAIRS) and all(far(p, start) > 30.0 for start in STARTS)
                    and all(abs(p[0] - at[0]) > 62.0 or not wide - 2.0 < abs(p[1] - at[1]) < wide + 32.0 for at, wide in named)
                    and 5.0 < min(to_road(p, road) for road in ROADS) < 60.0
                    and all(far(p, hill) > hill[2] * 0.75 + 3.0 for hill in lumps) and all(far(p, q) > apart for q in found)):
                found.append(p)
    return found


def plains():
    """I campi della grande carica: larghi, lontani da luoghi, tane e bordo, dove il terreno è più piano."""
    lumps, found = RIDGE + hills(), []
    half = int(SIDE / 2 - PLAIN - 8)
    spots = [(float(x), float(y)) for x in range(-half, half + 1, 6) for y in range(-half, half + 1, 6)]
    spots = [p for p in spots if all(far(p, place[3]) > (place[7][0] if place[7] else RADIUS) + PLAIN + 3.0 for place in PLACES)
             and all(far(p, lair) > LAIR_RADIUS + PLAIN + 3.0 for lair in LAIRS)]
    spots.sort(key=lambda p: sum(hill[3] * max(0.0, PLAIN + hill[2] - far(p, hill)) for hill in lumps))
    for p in spots:
        if all(far(p, q) > 60.0 for q in found):
            found.append(p)
    return found


def number(v):
    return f"{v:.1f}".rstrip("0").rstrip(".")


rows = ", ".join("Vector4(%s)" % ", ".join(number(v) for v in hill) for hill in RIDGE + hills())
open("data/terrain/moor.tres", "w").write(f"""[gd_resource type="Resource" script_class="TerrainData" format=3]

[ext_resource type="Script" path="res://scripts/resources/terrain_data.gd" id="1"]

[resource]
script = ExtResource("1")
size = {SIDE}
cell = 1.0
hills = Array[Vector4]([{rows}])
""")
def spots(points):
    return "PackedVector2Array(%s)" % ", ".join(f"{number(x)}, {number(y)}" for x, y in points)


FOLDERS = {"sheet": "res://data/vfx/%s.tres", "warning_sound": "res://data/sounds/%s.tres", "strike_sound": "res://data/sounds/%s.tres"}
for name, (kind, hint, color, points, sizes, numbers) in TRICKS.items():
    files = [(key, FOLDERS[key] % numbers[key]) for key in FOLDERS if key in numbers]
    links = "".join(f'\n[ext_resource type="Resource" path="{path}" id="{key}"]' for key, path in files)
    values = "".join(f"\n{key} = " + (f'ExtResource("{key}")' if key in FOLDERS else str(v)) for key, v in numbers.items())
    open(f"data/zones_spike/trick_{name}.tres", "w").write(f"""[gd_resource type="Resource" script_class="ZonesTrickData" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/zones_trick_data.gd" id="1"]{links}

[resource]
script = ExtResource("1")
kind = {kind}
hint = "{hint}"
color = Color({color}, 1)
spots = PackedVector2Array({", ".join(f"{x:.3f}, {y:.3f}" for x, y in points)})
sizes = PackedFloat32Array({", ".join(str(v) for v in sizes)}){values}
""")
for name, label, landmark, center, spot, gates, sprout, half in PLACES:
    open(f"data/zones_spike/{name}.tres", "w").write(f"""[gd_resource type="Resource" script_class="StrongholdData" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/stronghold_data.gd" id="1"]
[ext_resource type="Resource" path="res://data/zones_spike/trick_{name}.tres" id="2"]

[resource]
script = ExtResource("1")
display_name = "{label}"
article = "{ARTICLES[name]}"
landmark = {landmark}
center = Vector2({number(center[0])}, {number(center[1])})
radius = {half[0] if half else RADIUS}
half_width = {half[1] if half else 0.0}
turn = {RIDGE_TURN if half else 0.0}
prize_spot = Vector2({number(spot[0])}, {number(spot[1])})
gates = {spots(gates)}
gates_in_sight = {str(sprout).lower()}
gate_spread = {SPREADS.get(name, 3.5)}
trick = ExtResource("2")
obstacle_spots = {spots(OBSTACLE_SPOTS[name])}
""")
for name, (label, sentence, pattern, numbers, dark, light, glow, parts, part_glow, part_size) in GROUNDS.items():
    values = "".join(f"\n{key} = {value}" for key, value in numbers.items())
    open(f"data/zones_spike/ground_{name}.tres", "w").write(f"""[gd_resource type="Resource" script_class="ZonesGroundData" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/zones_ground_data.gd" id="1"]

[resource]
script = ExtResource("1")
display_name = "{label}"
sentence = "{sentence}"
pattern = {pattern}{values}
soil_dark = Color({dark}, 1)
soil_light = Color({light}, 1)
glow = Color({glow}, 1)
part_dark = Color({parts[0]}, 1)
part_mid = Color({parts[1]}, 1)
part_light = Color({parts[2]}, 1)
part_glow = {part_glow}
part_size = {part_size}
""")
for name, kind, label, named, fallen, elements, grounds, color, width in OBSTACLES:
    links = "".join(f'\n[ext_resource type="Resource" path="res://data/types/{e}.tres" id="t{k}"]' for k, e in enumerate(elements))
    links += "".join(f'\n[ext_resource type="Resource" path="res://data/zones_spike/ground_{g}.tres" id="g{k}"]' for k, g in enumerate(grounds))
    open(f"data/zones_spike/obstacle_{name}.tres", "w").write(f"""[gd_resource type="Resource" script_class="ZonesObstacleData" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/zones_obstacle_data.gd" id="1"]
[ext_resource type="Script" path="res://scripts/resources/type_data.gd" id="2"]
[ext_resource type="Script" path="res://scripts/zones_spike/zones_ground_data.gd" id="3"]{links}

[resource]
script = ExtResource("1")
kind = {kind}
display_name = "{label}"
named = "{named}"
fallen = PackedStringArray("{fallen[0]}", "{fallen[1]}")
elements = Array[ExtResource("2")]([ExtResource("t0"), ExtResource("t1")])
grounds = Array[ExtResource("3")]([ExtResource("g0"), ExtResource("g1")])
color = Color({color}, 1)
width = {width}
""")
PRIZES = [  # file, ZonesPrizeData.Kind, nome, colore, cosa fa
    ("cure", 0, "Cura", "0.45, 0.92, 0.55", "Domatore e mostri tornano sani, riserva compresa. Chi è a terra si rialza."),
    ("evolution", 1, "Evoluzione", "1, 0.8, 0.3", "Un mostro in campo sale di stadio subito."),
    ("moves", 2, "Mosse scordate", "0.45, 0.78, 1", "Un mostro in campo impara una mossa rifiutata, lasciata o non ancora arrivata."),
    ("levels", 3, "Due livelli", "1, 0.58, 0.32", "Tutta la squadra sale di due livelli, riserva compresa."),
    ("focus", 4, "Focus +40", "0.74, 0.62, 1", "Il Focus massimo sale di 40, anche nel duello."),
    ("place", 5, "Un posto in più", "1, 0.62, 0.78", "Un mostro in più con te: in campo o in riserva, lo decidi tu."),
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
ERRANDS = [  # file, ZonesErrandData.Kind, nome, colore, cosa fare, cosa dà, chiamata, quante, guardie, in campo, larghezza, da dove si accorgono
    ("pack", 0, "Branco in fuga", "1, 0.86, 0.5", "Ferma chi lo insegue", "Il branco combatte con te finché cade", "Un branco è circondato", 3, 60, 45, 3.6, 17.0),
    ("elite", 1, "Élite vagante", "1, 0.42, 0.34", "Buttalo a terra", "Il patto con lui", "Un élite vaga", 3, 30, 30, 5.0, 15.0),
    ("vein", 2, "Vena della tana", "0.95, 0.3, 0.6", "Spaccala con le mosse", "Il boss perde un'arma", "Una vena della tana batte", 2, 100, 60, 10.0, 17.0),
    ("stone", 3, "Pietra dormiente", "0.7, 0.85, 1", "Svegliala con una mossa di un altro elemento", "Una reazione enorme", "Una pietra dormiente brilla", 4, 40, 40, 7.5, 15.0),
    ("passage", 4, "Vai tu!", "0.72, 0.95, 0.62", "Mandaci un mostro adatto", "Una cura, una carta o una mossa", "C'è un passaggio", 2, 0, 0, 4.5, 11.0),
]
PASSAGES = [  # file, ZonesPassageData.Kind, nome, colore, chi ci riesce, in due parole, chiamata, stadi (da, a), vola, sempre, nemici
    ("tunnel", 0, "Cunicolo", "0.95, 0.75, 0.5", "Ci passa chi è piccolo: stadio 1, o la linea della talpa", "Piccoli", "C'è un cunicolo", 0, 0, False, "talpa_geode", 0),
    ("boulder", 1, "Masso in bilico", "0.8, 0.85, 0.95", "Lo spinge chi è grosso: stadio 3, o la linea della tartaruga", "Grossi", "C'è un masso in bilico", 2, 2, False, "tartaruga_cyborg", 40),
    ("ledge", 2, "Sporgenza", "0.65, 0.95, 0.95", "Ci arriva chi vola, galleggia o ha le ali", "Chi vola", "C'è una sporgenza", 0, 2, True, "", 0),
]
for name, kind, label, color, who, short, call, first, last, wings, always, guards in PASSAGES:
    line = f'[ext_resource type="Resource" path="res://data/monsters/{always}.tres" id="m"]\n' if always else ""
    open(f"data/zones_spike/passage_{name}.tres", "w").write(f"""[gd_resource type="Resource" script_class="ZonesPassageData" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/zones_passage_data.gd" id="1"]
[ext_resource type="Script" path="res://scripts/resources/monster_data.gd" id="2"]
{line}
[resource]
script = ExtResource("1")
kind = {kind}
display_name = "{label}"
color = Color({color}, 1)
who = "{who}"
short_who = "{short}"
call = "{call}"
from_stage = {first}
to_stage = {last}
needs_wings = {str(wings).lower()}
always = Array[ExtResource("2")]([{'ExtResource("m")' if always else ""}])
guards = {guards}
""")
for name, kind, label, color, hint, reward, call, copies, guards, field, spread, notice in ERRANDS:
    open(f"data/zones_spike/errand_{name}.tres", "w").write(f"""[gd_resource type="Resource" script_class="ZonesErrandData" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/zones_errand_data.gd" id="1"]

[resource]
script = ExtResource("1")
kind = {kind}
display_name = "{label}"
color = Color({color}, 1)
hint = "{hint}"
reward = "{reward}"
call = "{call}"
copies = {copies}
guards = {guards}
field = {field}
spread = {spread}
notice = {notice}
""")
EVENTS = [  # file, ZonesEventData.Kind, atto, nome, colore, cosa fare, cosa dà, a lasciarlo stare, chiamata, durata, quanti, in campo, larghezza, stadio 2, quanti ne servono
    ("rally", 0, 0, "Raduno", "0.55, 0.95, 0.75", "Dormono: la prima mossa fa il doppio. Mandane a terra 20", "Il patto con uno di loro, già allo stadio 2", "Vanno a ingrossare un esercito", 20, 60, 80, 80, 8.0, 0.35, 20),
    ("storm", 8, 0, "Il temporale si ferma", "0.62, 0.74, 1", "Porta le nuvole su una roccaforte", "Il 30% dell'esercito in meno, e dentro esperienza doppia", "Niente", 20, 90, 0, 0, 0.0, 0.0, 1),
    ("hunt", 1, 1, "La caccia", "1, 0.36, 0.3", "Batti il guardiano che ti insegue: i colpi dei luoghi gli fanno il triplo", "La sua roccaforte resta senza guardiano", "Torna a casa, e là saranno in due", 20, 90, 0, 0, 0.0, 0.0, 1),
    ("trader", 3, 0, "Il viandante", "0.98, 0.7, 0.4", "Raggiungilo e premi E", "Un cimelio per un altro, o un segreto della tana", "Se ne va", 20, 60, 0, 0, 0.0, 0.0, 0),
    ("gusher", 4, 0, "Filone aperto", "1, 0.86, 0.36", "Battine 50: dieci insieme lo fanno risalire", "L'esperienza che resta nel filone", "Si svuota", 20, 40, 60, 60, 8.0, 0.2, 50),
    ("rare", 10, 0, "Creatura rara", "1, 0.6, 0.85", "Segui le sue impronte e mettila a terra", "Il patto, con la passiva che vuoi tu", "Se ne va", 20, 40, 0, 0, 0.0, 0.0, 1),
    ("thieves", 5, 1, "I ladri", "0.8, 0.56, 1", "Ferma chi ha il cimelio, o battine 16", "Il cimelio torna, e ne scegli un altro fra tre", "Resta spento fino a una roccaforte libera", 15, 60, 24, 24, 3.0, 0.0, 16),
    ("assault", 6, 1, "Assalto", "1, 0.52, 0.26", "Battine 200: i primi hanno gli scudi, aggirali", "La roccaforte resta mezza vuota", "Rientrano stanchi: un quarto in meno", 20, 75, 0, 130, 5.0, 0.3, 200),
    ("fog", 9, 1, "Nebbia", "0.72, 0.84, 0.88", "Arriva al centro di una roccaforte", "Il guardiano esce subito, senza battaglia", "Passa", 20, 60, 0, 0, 0.0, 0.0, 1),
    ("colossus", 11, 1, "Il Colosso", "1, 0.6, 0.42", "Mettilo a terra prima che arrivi: i suoi pestoni schiacciano anche i suoi", "Il patto con lui, già allo stadio 3", "La roccaforte ricade, con 300 nemici", 20, 90, 100, 100, 9.0, 0.4, 1),
    ("moon", 7, 2, "Luna rossa", "1, 0.27, 0.32", "Battine 200, 500, 900", "Cura, All-Out pieno per il duello, un livello", "Passa", 20, 60, 0, 0, 0.0, 1.0, 500),
    ("muster", 12, 2, "L'ultimo schieramento", "0.96, 0.5, 0.5", "Entra in una roccaforte vuota", "Il guardiano è da solo, senza esercito", "Dopo due minuti tornano dentro", 20, 120, 0, 0, 0.0, 0.0, 1),
    ("war", 13, 2, "Guerra fra corrotti", "1, 0.52, 0.72", "Aiuta una parte, o aspetta e colpisci chi resta", "Un esercito a pezzi, o due a metà", "Chi vince prende i superstiti dell'altro", 25, 60, 0, 0, 0.0, 0.0, 80),
    ("charge", 2, 2, "La grande carica", "1, 0.8, 0.25", "Travolgi i corrotti", "Gli eserciti rimasti si dimezzano", "Un esercito cresce di 150", 75, 60, 500, 230, 34.0, 0.3, 300),
    ("wisps", 15, 0, "Fuochi fatui", "0.5, 0.86, 1", "Seguili al galoppo. A coppie sono occhi: non andarci", "Una creatura sana viene con te, senza prezzo", "Si spengono", 30, 50, 0, 0, 0.0, 0.0, 1),
    ("star", 16, 0, "Cade una stella", "1, 0.93, 0.62", "Porta i corrotti nell'ombra, poi esci", "Esperienza doppia, e con 80 il Focus pieno", "Cade lo stesso, e non dà niente", 8, 20, 500, 150, 12.0, 0.2, 80),
    ("dare", 17, 0, "La sfida", "1, 0.66, 0.4", "Entra nel cerchio: combatte uno solo dei tuoi", "Tre livelli a chi combatte", "Se ne vanno", 60, 45, 60, 60, 9.0, 0.2, 1),
    ("night", 18, 1, "La notte scorsa", "0.78, 0.62, 1", "Metti a terra i suoi mostri", "Un patto con uno dei suoi", "Se ne va", 60, 90, 0, 0, 0.0, 0.0, 0),
    ("awake", 19, 2, "La brughiera si sveglia", "0.55, 0.95, 0.6", "Porta i corrotti nei luoghi: li colpiscono loro", "I luoghi restano con te, e gli eserciti calano", "Si riaddormenta", 20, 90, 0, 0, 0.0, 0.0, 150),
    # In più rispetto ai tre; nome, frasi e durata li prende dal boss uscito (tools/boss_visits.py).
    ("visit", 14, 3, "Il boss si fa vivo", "0.93, 0.9, 0.82", "", "Sai chi c'è nella tana, e il duello comincia con lui già scosso", "", 6, 60, 0, 0, 0.0, 0.0, 3),
]
for name, kind, act, label, color, hint, reward, cost, call, seconds, size, field, spread, two, goal in EVENTS:
    open(f"data/zones_spike/event_{name}.tres", "w").write(f"""[gd_resource type="Resource" script_class="ZonesEventData" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/zones_event_data.gd" id="1"]

[resource]
script = ExtResource("1")
kind = {kind}
act = {act}
display_name = "{label}"
color = Color({color}, 1)
hint = "{hint}"
reward = "{reward}"
cost = "{cost}"
call_seconds = {call}.0
seconds = {seconds}.0
size = {size}
field = {field}
spread = {spread}
stage_two = {two}
goal = {goal}
""")
RELICS = [  # file, Kind, Family, nome, colore, nella partita, nel duello, misura, misura nel duello, quanti, raggio, secondi (docs/PIANO_ZONE.md, sezione 3)
    ("hourglass", 0, 0, "Clessidra crepata", "0.98, 0.78, 0.36", "La prima mossa di ogni Focus è gratis, ma il Focus non si ricarica più da solo.", "La prima mossa di ogni giro è gratis, ma non arriva Focus a inizio giro.", 0, 0, 0, 0, 0),
    ("comet", 1, 0, "Coda di cometa", "0.55, 0.8, 1", "La terza mossa di una raffica, se colpisce, si ripete a metà danno.", "La terza mossa del giro si ripete a metà danno. In due mostri, la seconda.", 0.5, 0.5, 3, 0, 0.5),
    ("strings", 2, 0, "Tre corde", "0.94, 0.86, 0.58", "Una raffica con tre elementi diversi ridà 30 Focus.", "Un giro con tre elementi diversi ridà 15 Focus. In due mostri ne bastano due.", 30, 15, 3, 0, 0),
    ("mortar", 3, 1, "Mortaio d'ossidiana", "0.3, 0.66, 0.48", "Dopo una reazione resta il segno del secondo elemento, pronto per un'altra.", "Dopo una reazione il boss tiene il segno del secondo elemento.", 0, 0, 0, 0, 0),
    ("glass", 4, 1, "Vetro di fulmine", "0.6, 0.95, 0.95", "La prima reazione dopo ogni Focus scoppia due volte.", "La prima reazione di ogni giro scoppia due volte.", 0, 2, 0, 2.5, 0.4),
    ("seed", 5, 1, "Seme testardo", "0.62, 0.9, 0.42", "Chi cade con un segno addosso lo passa ai tre nemici più vicini.", "Il boss comincia col segno che scegli tu, all'entrata della tana.", 0, 0, 3, 5, 0),
    ("whistle", 6, 2, "Fischietto d'osso", "0.95, 0.9, 0.78", "Chi entra dalla riserva lancia subito una sua mossa, gratis.", "La prima mossa del duello è gratis.", 0, 0, 0, 0, 0),
    ("chair", 7, 2, "Sedia vuota", "0.86, 0.58, 0.36", "Con un mostro a terra, o un posto libero in campo, gli altri fanno il 40% di danno in più.", "Con un mostro a terra, gli altri fanno il 40% di danno in più.", 0.4, 0.4, 0, 0, 0),
    ("bell", 8, 2, "Campanella", "1, 0.84, 0.4", "Quando un mostro va a terra, gli altri hanno subito pronte tutte le mosse.", "Quando un mostro va a terra, la mossa seguente è gratis.", 0, 0, 0, 0, 0),
    ("saddle", 9, 3, "Sella di nuvola", "0.78, 0.88, 1", "Il mostro che cavalchi continua ad attaccare.", "Il primo colpo che prendi in ogni turno del boss fa metà danno.", 0, 0.5, 0, 0, 0),
    ("staff", 10, 3, "Bastone del pastore", "0.8, 0.68, 0.42", "Quando stai fermo, i mostri attaccano il 40% più in fretta.", "Dopo un intervento, la prima mossa del giro seguente fa il 40% di danno in più.", 0.4, 0.4, 0, 0, 0.25),
    ("boots", 11, 3, "Stivali del viandante", "0.9, 0.5, 0.34", "Correre carica l'All-Out, a piedi e in sella.", "L'All-Out parte carico almeno a metà.", 0.12, 0.5, 0, 0, 0),
    ("banner", 12, 4, "Stendardo rubato", "0.92, 0.36, 0.5", "Ogni 100 nemici battuti, un'onda manda a terra chi ti circonda.", "Quando il boss si rialza la prima volta ha già un colpo di Squilibrio ogni due roccaforti libere.", 0, 2, 100, 5.5, 0),
    ("rod", 14, 4, "Parafulmine", "0.72, 0.84, 1", "Ogni tanto, quando vuole lui, cade un fulmine sui nemici. Sotto il temporale i fulmini colpiscono solo loro.", "Ogni due giri cade un fulmine sul boss, che resta Carico se non ha già un segno.", 45, 80, 2, 6, 0),
    ("horn", 13, 4, "Corno d'ambra", "1, 0.7, 0.26", "I branchi che hai salvato restano con te fino al boss.", "Il branco morde il boss a ogni giro.", 0, 4, 0, 0, 0),
]
for name, kind, family, label, color, sentence, duel, amount, duel_amount, count, radius, seconds in RELICS:
    mark = '\n[ext_resource type="Resource" path="res://data/types/lightning.tres" id="3"]' if name == "rod" else ""
    # Chi ha già il suo modello in 3D (tools/relic_model.py) ha anche la foto nuova.
    baked = os.path.exists(f"art/relics/{name}.glb")
    photo = f"art/relics/{name}_photo.png" if baked else f"art/moor/relics/{name}.png"
    if baked:
        mark += f'\n[ext_resource type="PackedScene" path="res://art/relics/{name}.glb" id="4"]\n[ext_resource type="Texture2D" path="res://art/relics/{name}_cloth.png" id="5"]'
    shape = 'model = ExtResource("4")\ncloth = ExtResource("5")\n' if baked else ""
    open(f"data/zones_spike/relic_{name}.tres", "w").write(f"""[gd_resource type="Resource" script_class="RelicData" format=3]

[ext_resource type="Script" path="res://scripts/resources/relic_data.gd" id="1"]
[ext_resource type="Texture2D" path="res://{photo}" id="2"]{mark}

[resource]
script = ExtResource("1")
kind = {kind}
family = {family}
display_name = "{label}"
color = Color({color}, 1)
picture = ExtResource("2")
{shape}sentence = "{sentence}"
duel_sentence = "{duel}"
amount = {float(amount)}
duel_amount = {float(duel_amount)}
count = {count}
radius = {float(radius)}
seconds = {float(seconds)}
{'element = ExtResource("3")' + chr(10) if name == "rod" else ''}""")
QUARTERS = [  # file, ZonesQuarterData.Kind, nome, colore, la regola, cosa costa, e i colori: terra, erba bassa, erba alta, quello che spicca, foglie scure, foglie chiare
    ("bloom", 0, "Ginestra in fiore", "1, 0.86, 0.3", "Chi cade lascia fiori di Focus", "Le roccaforti lì hanno 200 nemici in più",
     "0.115, 0.135, 0.085", "0.19, 0.225, 0.12", "0.33, 0.37, 0.17", "1, 0.82, 0.22", "0.2, 0.26, 0.13", "0.56, 0.6, 0.28"),
    ("fire", 1, "Incendio", "1, 0.5, 0.2", "Il fuoco va col vento e brucia tutti", "Anche te e i tuoi mostri",
     "0.085, 0.075, 0.072", "0.17, 0.135, 0.105", "0.32, 0.245, 0.15", "1, 0.45, 0.12", "0.2, 0.15, 0.1", "0.58, 0.44, 0.24"),
    ("flood", 2, "Allagato", "0.45, 0.8, 1", "Il Fulmine salta da un nemico bagnato all'altro", "",
     "0.06, 0.115, 0.13", "0.115, 0.2, 0.185", "0.22, 0.34, 0.28", "0.55, 0.84, 0.88", "0.12, 0.22, 0.2", "0.42, 0.6, 0.48"),
    ("infested", 3, "Infestato", "0.95, 0.45, 0.62", "Le attività valgono doppio", "Fuori dalle roccaforti il doppio dei nemici",
     "0.12, 0.085, 0.095", "0.205, 0.15, 0.155", "0.335, 0.265, 0.25", "0.85, 0.25, 0.42", "0.2, 0.13, 0.14", "0.56, 0.42, 0.4"),
]
# I quattro pezzi girano attorno alla Torre, che non è di nessuno: (x, z, larghezza, altezza).
QUARTER_AREAS = [(30, -240, 210, 282), (-30, 42, 270, 198), (-240, -38, 210, 278), (-240, -240, 270, 202)]
for name, kind, label, color, hint, cost, *tones in QUARTERS:
    shades = "".join(f"{field} = Color({tone}, 1)\n" for field, tone in zip(("soil", "low", "high", "glow", "leaf_low", "leaf_high"), tones))
    open(f"data/zones_spike/quarter_{name}.tres", "w").write(f"""[gd_resource type="Resource" script_class="ZonesQuarterData" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/zones_quarter_data.gd" id="1"]

[resource]
script = ExtResource("1")
kind = {kind}
display_name = "{label}"
color = Color({color}, 1)
hint = "{hint}"
cost = "{cost}"
{shades}""")
# Il giorno che passa (docs/PIANO_BRUGHIERA.md): da che secondo, i colori, le nuvole, la pioggerella e il bordo dell'orda.
HOURS = [
    ("iron", "Ferro", 0, dict(fog="1a2226", soil="191f20", grass_low="27332f", grass_high="475348", path_color="4b4d49", leaf_low="2a3a34", leaf_high="8b9474",
                              flower="565a55", moss="3f5140", free_low="24443a", free_high="4f8056", free_bloom="e3a0c4"), (1, 1, 1), 0.5, 0.25, 1, 0),
    ("rust", "Ruggine", 600, dict(fog="2c1f1e", soil="2b211d", grass_low="452f22", grass_high="704d2f", path_color="5b4a3a", leaf_low="4a3220", leaf_high="a06a34",
                                  flower="6b3b2c", moss="6b4a24", free_low="33402a", free_high="6f7a38", free_bloom="d98bb0"), (1.1, 0.97, 0.9), 0.4, 0, 1, 0),
    ("night", "Notte", 900, dict(fog="1c2a3c", soil="10151f", grass_low="1d2b3f", grass_high="35506b", path_color="3a4252", leaf_low="1a2b40", leaf_high="7d9ab0",
                                 flower="44506a", moss="263a4a", free_low="17383f", free_high="2f7270", free_bloom="f0b4d8"), (0.8, 0.87, 1.0), 0.42, 0, 1.5, 0.25),
    # La Luna rossa: non ha un'ora sua, la usa ZonesDay finché dura l'evento.
    ("moon", "Luna rossa", 900, dict(fog="2a2328", soil="2a232b", grass_low="3d3540", grass_high="6a606b", path_color="5e5560", leaf_low="3a333e", leaf_high="b09fae",
                                     flower="6b5560", moss="4a444e", free_low="2c3f3e", free_high="5a8078", free_bloom="f0b4d8"), (1.15, 1.0, 1.05), 0.4, 0, 1.3, 0.15),
]
for name, label, start, colors, tint, cloud, rain, wide, light in HOURS:
    shades = "".join(f"{field} = Color({', '.join(str(round(int(tone[k:k + 2], 16) / 255, 4)) for k in (0, 2, 4))}, 1)\n" for field, tone in colors.items())
    open(f"data/zones_spike/hour_{name}.tres", "w").write(f"""[gd_resource type="Resource" script_class="ZonesHourData" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/zones_hour_data.gd" id="1"]

[resource]
script = ExtResource("1")
display_name = "{label}"
from = {float(start)}
{shades}tint = Color({", ".join(map(str, tint))}, 1)
cloud_dark = {cloud}
rain = {float(rain)}
rim_wide = {float(wide)}
rim_light = {float(light)}
""")
# Come corre ogni elemento (docs/PIANO_STRADA.md, sezione 4): file dell'elemento, ZonesGaitData.Kind, nome,
# cosa fa, quante volte, danno, quanto arriva, ogni quanto, quanto dura, il disegno.
GAITS = [
    ("fire", 0, "Scia di fiamme", "a slancio pieno lascia fuoco dietro di sé", 1, 5, 1.3, 0.5, 2.5, ""),
    ("water", 1, "Onda", "chi travolge resta bagnato", 1, 0, 0, 0, 0, ""),
    ("earth", 2, "Aratro", "travolge largo il doppio", 2, 0, 0, 0, 0, ""),
    ("nature", 3, "Fiori", "i fiori raccolti danno il doppio di Focus", 2, 0, 0, 0, 0, ""),
    ("air", 4, "Vento", "arriva a slancio pieno in un secondo", 1, 0, 0, 0, 1, ""),
    ("lightning", 5, "Scosse", "colpisce chi passa ai lati", 1, 10, 5.5, 0.35, 0, ""),
    ("metal", 6, "Ariete", "butta a terra anche gli élite", 1, 0, 0, 0, 6, ""),
    ("corruption", 7, "Uno di loro", "le pattuglie non ti attaccano, finché non ne travolgi", 1, 0, 0, 0, 10, ""),
]
for name, kind, label, hint, factor, damage, reach, every, seconds, sheet in GAITS:
    more = f'\n[ext_resource type="Resource" path="res://data/vfx/{sheet}.tres" id="3"]' if sheet else ""
    open(f"data/zones_spike/gait_{name}.tres", "w").write(f"""[gd_resource type="Resource" script_class="ZonesGaitData" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/zones_gait_data.gd" id="1"]
[ext_resource type="Resource" path="res://data/types/{name}.tres" id="2"]{more}

[resource]
script = ExtResource("1")
kind = {kind}
element = ExtResource("2")
display_name = "{label}"
hint = "{hint}"
factor = {float(factor)}
damage = {float(damage)}
reach = {float(reach)}
every = {float(every)}
seconds = {float(seconds)}
{'sheet = ExtResource("3")' + chr(10) if sheet else ''}""")
ELEMENTS = ["fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption"]
# Le linee entrate dopo le prime otto hanno anche loro il guardiano (tools/line_data.py).
GUARDIANS = ELEMENTS + list(LINES)
links = "\n".join(f'[ext_resource type="Resource" path="res://data/zones_spike/{p[0]}.tres" id="p{k}"]' for k, p in enumerate(PLACES))
links += "".join(f'\n[ext_resource type="Resource" path="res://data/enemies/{e}_elite.tres" id="g{k}"]' for k, e in enumerate(GUARDIANS))
links += "".join(f'\n[ext_resource type="Resource" path="res://data/zones_spike/prize_{p[0]}.tres" id="r{k}"]' for k, p in enumerate(PRIZES))
links += "".join(f'\n[ext_resource type="Resource" path="res://data/zones_spike/errand_{p[0]}.tres" id="e{k}"]' for k, p in enumerate(ERRANDS))
links += "".join(f'\n[ext_resource type="Resource" path="res://data/zones_spike/passage_{p[0]}.tres" id="y{k}"]' for k, p in enumerate(PASSAGES))
links += "".join(f'\n[ext_resource type="Resource" path="res://data/zones_spike/relic_{r[0]}.tres" id="c{k}"]' for k, r in enumerate(RELICS))
links += "".join(f'\n[ext_resource type="Resource" path="res://data/zones_spike/event_{e[0]}.tres" id="v{k}"]' for k, e in enumerate(EVENTS))
links += "".join(f'\n[ext_resource type="Resource" path="res://data/zones_spike/obstacle_{o[0]}.tres" id="o{k}"]' for k, o in enumerate(OBSTACLES))
links += "".join(f'\n[ext_resource type="Resource" path="res://data/zones_spike/quarter_{q[0]}.tres" id="q{k}"]' for k, q in enumerate(QUARTERS))
links += "".join(f'\n[ext_resource type="Resource" path="res://data/zones_spike/hour_{h[0]}.tres" id="h{k}"]' for k, h in enumerate(HOURS))
links += "".join(f'\n[ext_resource type="Resource" path="res://data/zones_spike/gait_{g[0]}.tres" id="a{k}"]' for k, g in enumerate(GAITS))
gaits = ", ".join(f'ExtResource("a{k}")' for k in range(len(GAITS)))
hours = ", ".join(f'ExtResource("h{k}")' for k in range(len(HOURS) - 1))
passages = ", ".join(f'ExtResource("y{k}")' for k in range(len(PASSAGES)))
quarters = ", ".join(f'ExtResource("q{k}")' for k in range(len(QUARTERS)))
areas = ", ".join("Rect2(%s)" % ", ".join(map(str, a)) for a in QUARTER_AREAS)
obstacles = ", ".join(f'ExtResource("o{k}")' for k in range(len(OBSTACLES)))
events = ", ".join(f'ExtResource("v{k}")' for k in range(len(EVENTS)))
relics = ", ".join(f'ExtResource("c{k}")' for k in range(len(RELICS)))
errands = ", ".join(f'ExtResource("e{k}")' for k in range(len(ERRANDS)))
guards = ", ".join(f'ExtResource("g{k}")' for k in range(len(GUARDIANS)))
prizes = ", ".join(f'ExtResource("r{k}")' for k in range(len(PRIZES)))
names = ", ".join(f'ExtResource("p{k}")' for k in range(len(PLACES)))
paths = ", ".join("Vector4(%s)" % ", ".join(number(v) for v in a + b) for a, b in ROADS)
open("data/config/zones_spike.tres", "w").write(f"""[gd_resource type="Resource" script_class="ZonesConfig" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/zones_config.gd" id="1"]
[ext_resource type="Script" path="res://scripts/zones_spike/stronghold_data.gd" id="2"]
[ext_resource type="Script" path="res://scripts/resources/enemy_data.gd" id="3"]
[ext_resource type="Script" path="res://scripts/zones_spike/zones_prize_data.gd" id="4"]
[ext_resource type="Script" path="res://scripts/zones_spike/zones_errand_data.gd" id="5"]
[ext_resource type="Script" path="res://scripts/resources/relic_data.gd" id="6"]
[ext_resource type="Script" path="res://scripts/zones_spike/zones_event_data.gd" id="7"]
[ext_resource type="Script" path="res://scripts/zones_spike/zones_obstacle_data.gd" id="8"]
[ext_resource type="Script" path="res://scripts/zones_spike/zones_quarter_data.gd" id="9"]
[ext_resource type="Script" path="res://scripts/zones_spike/zones_passage_data.gd" id="10"]
[ext_resource type="Script" path="res://scripts/zones_spike/zones_hour_data.gd" id="11"]
[ext_resource type="Script" path="res://scripts/zones_spike/zones_gait_data.gd" id="12"]
[ext_resource type="Resource" path="res://data/zones_spike/pack_bite.tres" id="bite"]
[ext_resource type="Resource" path="res://data/zones_spike/colossus_stomp.tres" id="stomp"]
[ext_resource type="Script" path="res://scripts/resources/boss_data.gd" id="13"]
[ext_resource type="Resource" path="res://data/zones_spike/map_book.tres" id="map_book"]
{chr(10).join(f'[ext_resource type="Resource" path="res://data/bosses/{name}.tres" id="boss_{name}"]' for name in BOSSES)}
{links}

[resource]
script = ExtResource("1")
places = Array[ExtResource("2")]([{names}])
starts = {spots(STARTS)}
lairs = {spots(LAIRS)}
paths = Array[Vector4]([{paths}])
lair_radius = {LAIR_RADIUS}
map_book = ExtResource("map_book")
bosses = Array[ExtResource("13")]([{", ".join(f'ExtResource("boss_{name}")' for name in BOSSES)}])
guardians = Array[ExtResource("3")]([{guards}])
prizes = Array[ExtResource("4")]([{prizes}])
relics = Array[ExtResource("6")]([{relics}])
errand_kinds = Array[ExtResource("5")]([{errands}])
errand_spots = {spots(errand_spots())}
passage_kinds = Array[ExtResource("10")]([{passages}])
gaits = Array[ExtResource("12")]([{gaits}])
pack_bite = ExtResource("bite")
colossus_stomp = ExtResource("stomp")
event_kinds = Array[ExtResource("7")]([{events}])
plains = {spots(plains())}
obstacle_kinds = Array[ExtResource("8")]([{obstacles}])
quarter_kinds = Array[ExtResource("9")]([{quarters}])
quarter_areas = Array[Rect2]([{areas}])
hours = Array[ExtResource("11")]([{hours}])
moon_look = ExtResource("h{len(HOURS) - 1}")
""")
print(rows.count("Vector4"), "colline")
