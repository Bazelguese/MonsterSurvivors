"""Scrive la scena della notte nel Bosco vecchio (scenes/wood.tscn), dalla radice: python3 tools/wood_scene.py

Eredita scenes/moor.tscn e cambia solo dati, come moor_scene.py fa con main.tscn: una cosa nuova della brughiera arriva anche
qui da sola, se i suoi numeri vengono da config, terrain e arena. Da rilanciare quando moor.tscn ha un nodo nuovo.
"""
import re

moor = open("scenes/moor.tscn").read()
canyon = open("scenes/tests/test_canyon_game.tscn").read()
nodes = dict(re.findall(r'^\[node name="(\w+)"[^\n]*parent="\."[^\n]*\]\n((?:[^\[\n][^\n]*\n)*)', moor, re.M))
shaped = re.findall(r'\[node name="(\w+)" parent="\."\]\n(?:[^\[\n][^\n]*\n)*?map_shape =', canyon)
SWAP = {'ExtResource("zones")': 'ExtResource("wood_zones")', 'ExtResource("moor")': 'ExtResource("wood_terrain")', 'ExtResource("arena")': 'ExtResource("wood_arena")'}
MATERIALS = ["ground", "water", "fall", "sky", "trees", "grey", "red", "black", "plants"]
EXT = [("PackedScene", "res://scenes/moor.tscn", "base"), ("Resource", "res://data/config/zones_wood.tres", "wood_zones"), ("Resource", "res://data/wilds/wood_terrain.tres", "wood_terrain"),
       ("Resource", "res://data/config/wood_arena.tres", "wood_arena"), ("Resource", "res://data/wilds/wood_shape.tres", "shape"), ("Resource", "res://data/wilds/land.tres", "data"),
       ("Resource", "res://data/config/wilds.tres", "numbers"), ("Script", "res://scripts/zones_spike/zones_wood.gd", "s_wood"),
       ("Script", "res://scripts/systems/wilds_land.gd", "s_land"), ("Script", "res://scripts/systems/wilds_growth.gd", "s_growth"), ("Script", "res://scripts/systems/wilds_glimmer.gd", "s_glimmer"), ("Resource", "res://data/wood/map_art.tres", "map_art")]
SHADERS = ["wilds_spark", "wilds_beam", "wilds_ground", "wilds_tree", "wilds_plant", "wilds_rock", "wilds_water", "wilds_fall", "hub_sky"]  # si preparano durante il caricamento
EXT += [("Shader", f"res://shaders/{s}.gdshader", f"sh_{s}") for s in SHADERS]
EXT += [("Material", f"res://data/wilds/{m}.tres", f"w_{m}") for m in MATERIALS]
MORE = {  # che altro cambia nei nodi della brughiera
    "Moor": 'script = ExtResource("s_wood")\nland = NodePath("../Land")\ngrowth = NodePath("../Growth")\nglimmer = NodePath("../Glimmer")\ncamera = NodePath("../CameraRig")\nshape = ExtResource("shape")\ndata = ExtResource("data")\n'
            'numbers = ExtResource("numbers")\nfog_span = Vector2(90, 420)\nis_built = false\n',
    "Arena": "draws_ground = false\n",
    "ZonesStory": 'art = ExtResource("map_art")\noutside = "nel Bosco vecchio"\n',
    "ZonesEvents": 'map_shape = ExtResource("shape")\n',
    "StoryKeeper": "comes_back = false\n",
    "DuelGate": 'back_scene = "res://scenes/wood.tscn"\n',
    "ZonesEntrance": 'map_shape = ExtResource("shape")\nmiddle = Vector2(-300, 60)\n',
    "ZonesThreshold": "middle = Vector2(-300, 60)\n",
    "ShaderWarmup": "place_shaders = Array[Shader]([" + ", ".join(f'ExtResource("sh_{s}")' for s in SHADERS) + "])\n",
    "ZonesErrandView": "fog_span = Vector2(90, 420)\n",
    "ZonesObstacleView": "fog_span = Vector2(90, 420)\n",
    "ZonesShieldView": "fog_span = Vector2(90, 420)\n",
    "ZonesTrailView": "fog_span = Vector2(90, 420)\n",
    "ZonesEventScene": 'map_shape = ExtResource("shape")\n',
}
LISTS = {"Moor": 'node_paths=PackedStringArray("land", "growth", "glimmer", "camera")'}
WILD = '''[node name="Land" type="Node3D" parent="." index="0"]
script = ExtResource("s_land")
config = ExtResource("numbers")
terrain = ExtResource("wood_terrain")
data = ExtResource("data")
ground_material = ExtResource("w_ground")
water_material = ExtResource("w_water")
fall_material = ExtResource("w_fall")
sky_material = ExtResource("w_sky")
tree_material = ExtResource("w_trees")
grey_material = ExtResource("w_grey")
red_material = ExtResource("w_red")
black_material = ExtResource("w_black")

[node name="Growth" type="Node3D" parent="." index="0"]
script = ExtResource("s_growth")
config = ExtResource("numbers")
terrain = ExtResource("wood_terrain")
data = ExtResource("data")
plant_material = ExtResource("w_plants")
tree_material = ExtResource("w_trees")
is_night = true

[node name="Glimmer" type="Node3D" parent="." index="0"]
script = ExtResource("s_glimmer")
config = ExtResource("numbers")
terrain = ExtResource("wood_terrain")
'''
parts = []
for name in list(nodes) + sorted({*shaped, *MORE} - set(nodes)):
    body = nodes.get(name, "")
    lines = [line.split(" = ")[0] + " = " + SWAP[line.split(" = ", 1)[1]] for line in body.splitlines() if line.split(" = ", 1)[-1] in SWAP]
    own = MORE.get(name, "")
    if own.startswith("script = "):  # lo script per primo, poi i suoi valori
        first, own = own.split("\n", 1)
        lines.insert(0, first)
    text = "".join(line + "\n" for line in lines) + ('map_shape = ExtResource("shape")\n' if name in shaped else "") + own
    if text:
        parts.append(f'[node name="{name}" parent="."{" " + LISTS[name] if name in LISTS else ""}]\n{text}')
head = "[gd_scene format=3]\n\n" + "".join(f'[ext_resource type="{t}" path="{p}" id="{i}"]\n' for t, p, i in EXT)
open("scenes/wood.tscn", "w").write(head + '\n[node name="Main" instance=ExtResource("base")]\n\n' + WILD + "\n" + "\n".join(parts))
print(f"scenes/wood.tscn: {len(parts)} nodi cambiati, {len(shaped)} con gli ostacoli")
