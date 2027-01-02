#!/usr/bin/env python3
"""Le statistiche nuove dei mostri e cosa allena ogni mossa (DESIGN.md, "Mosse,
statistiche e crescita: il sistema nuovo"). Le tabelle qui sotto sono quelle
decise con Davide il 2026-12-25/26 (docs/nuovo_sistema/parole_della_scheda.md):
per cambiare un numero si cambia qui e si rilancia

    python3 tools/monster_values.py            scrive i file
    python3 tools/monster_values.py --check    controlla e basta

Scrive data/values/<mostro>.tres e il campo values dei mostri che sono nel
gioco, e il campo trains di ogni mossa di data/moves. I mostri e le mosse che
nel gioco non ci sono ancora restano solo nelle tabelle.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
# L'ordine di MonsterData.Stat: il numero e' quello scritto nei file.
STATS = ["POWER", "ATTACK_SPEED", "COOLDOWN", "AREA", "REACH", "MOVE_SPEED", "LIFE", "DEFENSE", "MAGIC_DEFENSE", "AFFINITY"]
# L'ordine delle colonne qui sotto (quello della wiki) e il campo di MonsterValues.
COLUMNS = ["POWER", "AFFINITY", "ATTACK_SPEED", "COOLDOWN", "AREA", "REACH", "MOVE_SPEED", "LIFE", "DEFENSE", "MAGIC_DEFENSE"]
FIELDS = ["power", "affinity", "attack_speed", "cooldown", "area", "reach", "movement", "life", "defense", "magic_defense"]
TOTAL = 500

# Mostro: indole, poi i dieci valori nell'ordine di COLUMNS.
VALUES = {
    "Furetto": ("MOVE_SPEED", [60, 45, 75, 50, 45, 30, 95, 45, 30, 25]),
    "Medusa": ("AFFINITY", [30, 80, 45, 70, 70, 55, 30, 35, 25, 60]),
    "Talpa": ("POWER", [75, 30, 40, 45, 50, 70, 45, 50, 65, 30]),
    "Lumaca": ("AREA", [30, 60, 40, 50, 95, 35, 20, 70, 45, 55]),
    "Colibrì": ("REACH", [55, 45, 70, 50, 25, 95, 70, 30, 15, 45]),
    "Lemure": ("COOLDOWN", [55, 45, 65, 75, 50, 40, 50, 45, 30, 45]),
    "Tartaruga": ("LIFE", [85, 50, 25, 40, 45, 20, 10, 95, 95, 35]),
    "Tasso": ("ATTACK_SPEED", [75, 30, 90, 45, 30, 15, 65, 75, 50, 25]),
    "Falena": ("AFFINITY", [30, 75, 65, 50, 50, 95, 25, 40, 20, 50]),
    "Scarabeo": ("AREA", [55, 45, 45, 45, 75, 15, 65, 50, 75, 30]),
    "Barracuda": ("REACH", [80, 40, 25, 50, 30, 90, 50, 55, 45, 35]),
    "Sfinge": ("MAGIC_DEFENSE", [35, 70, 50, 70, 50, 50, 35, 45, 40, 55]),
    "Coniglio": ("MAGIC_DEFENSE", [55, 65, 70, 50, 30, 30, 55, 45, 40, 60]),
    "Leone": ("AREA", [40, 55, 45, 50, 80, 70, 30, 50, 30, 50]),
    "Lombrico": ("COOLDOWN", [50, 45, 50, 70, 75, 15, 30, 70, 45, 50]),
    "Squalo": ("POWER", [85, 35, 30, 45, 50, 25, 70, 65, 70, 25]),
    "Montone": ("POWER", [70, 50, 40, 50, 60, 25, 50, 75, 50, 30]),
    "Scorpione": ("DEFENSE", [75, 50, 30, 45, 55, 30, 20, 70, 90, 35]),
    "Pipistrello": ("MOVE_SPEED", [60, 40, 55, 45, 30, 50, 90, 45, 45, 40]),
    "Axolotl": ("LIFE", [50, 65, 45, 70, 45, 35, 30, 80, 30, 50]),
    "Cavalluccio": ("REACH", [35, 75, 70, 50, 50, 75, 15, 35, 45, 50]),
    "Cervo": ("AREA", [65, 45, 50, 40, 65, 55, 60, 55, 30, 35]),
    "Scoiattolo volante": ("ATTACK_SPEED", [45, 40, 90, 50, 30, 30, 90, 40, 25, 60]),
    "Clamidosauro": ("MOVE_SPEED", [50, 50, 45, 55, 85, 40, 80, 35, 35, 25]),
    "Elefante d’argilla": ("AFFINITY", [35, 85, 30, 65, 65, 60, 15, 80, 40, 25]),
    "Pesce palla": ("DEFENSE", [50, 60, 35, 40, 65, 20, 40, 75, 70, 45]),
    "Upupa": ("LIFE", [55, 70, 50, 60, 60, 45, 40, 35, 25, 60]),
    "Formica corazzata": ("POWER", [70, 55, 45, 40, 15, 20, 60, 60, 85, 50]),
    "Cuculo": ("LIFE", [40, 80, 30, 50, 60, 30, 45, 85, 35, 45]),
    "Martin pescatore": ("POWER", [80, 35, 40, 35, 45, 85, 85, 35, 30, 30]),
    "Istrice": ("DEFENSE", [65, 45, 60, 40, 40, 65, 25, 50, 80, 30]),
    "Lucciola": ("COOLDOWN", [45, 65, 60, 80, 55, 50, 45, 30, 20, 50]),
    "Ghepardo": ("ATTACK_SPEED", [70, 35, 100, 35, 20, 15, 100, 50, 35, 40]),
    "Rana che medita": ("MAGIC_DEFENSE", [30, 75, 20, 90, 70, 40, 20, 55, 40, 60]),
    "Gipeto": ("DEFENSE", [80, 50, 30, 30, 20, 75, 65, 60, 55, 35]),
    "Bruco di ferro": ("AFFINITY", [60, 70, 65, 50, 45, 35, 35, 40, 65, 35]),
    "Grillo lottatore": ("MOVE_SPEED", [75, 40, 55, 40, 50, 20, 75, 60, 50, 35]),
    "Canocchia": ("ATTACK_SPEED", [65, 70, 75, 45, 40, 15, 30, 55, 65, 40]),
    "Casuario": ("REACH", [70, 35, 45, 45, 45, 75, 60, 60, 45, 20]),
    "Diavolo spinoso": ("MAGIC_DEFENSE", [35, 60, 25, 50, 50, 25, 25, 85, 80, 65]),
    "Cactus": ("COOLDOWN", [50, 65, 35, 45, 60, 70, 20, 75, 55, 25]),
    "Calamaro volante": ("AREA", [60, 50, 60, 40, 65, 40, 95, 30, 20, 40]),
    "Rana pescatrice": ("AFFINITY", [55, 80, 30, 55, 55, 70, 25, 50, 35, 45]),
    "Chitone": ("ATTACK_SPEED", [60, 55, 65, 35, 35, 15, 35, 70, 95, 35]),
    "Vespa": ("POWER", [80, 40, 70, 35, 15, 55, 85, 30, 60, 30]),
    "Planaria": ("LIFE", [45, 60, 40, 50, 45, 25, 30, 95, 40, 70]),
    "Fregata": ("REACH", [65, 75, 45, 50, 60, 60, 75, 30, 15, 25]),
    "Ragno palombaro": ("AREA", [50, 70, 30, 45, 80, 65, 15, 60, 50, 35]),
    "Megattera": ("AREA", [55, 60, 25, 40, 90, 45, 20, 90, 35, 40]),
    "Granchio scultore": ("DEFENSE", [50, 45, 30, 55, 50, 30, 15, 70, 100, 55]),
    "Ratto canguro": ("ATTACK_SPEED", [70, 35, 80, 40, 35, 25, 90, 35, 45, 45]),
    "Serpente delle correnti": ("COOLDOWN", [40, 70, 50, 75, 60, 50, 60, 40, 15, 40]),
    "Geco elettrostatico": ("AFFINITY", [60, 75, 70, 45, 35, 30, 60, 50, 35, 40]),
    "Stella canestro": ("POWER", [65, 65, 45, 30, 55, 80, 10, 65, 45, 40]),
}

# I mostri che sono nel gioco: il loro file in data/monsters.
IN_GAME = {
    "Furetto": "furetto_mascherato",
    "Medusa": "medusa_ciclope",
    "Talpa": "talpa_geode",
    "Lumaca": "lumaca_felce",
    "Colibrì": "colibri_vortice",
    "Lemure": "lemure",
    "Tartaruga": "tartaruga_cyborg",
    "Tasso": "tasso_occhi",
    "Falena": "falena",
    "Scarabeo": "scarabeo",
    "Barracuda": "barracuda",
    "Sfinge": "sfinge",
    "Squalo": "squalo",
    "Lombrico": "lombrico",
    "Coniglio": "coniglio",
    "Leone": "leone",
    "Montone": "agnello",
    "Scorpione": "scorpione",
    "Pipistrello": "pipistrello",
    "Axolotl": "axolotl",
    "Cavalluccio": "cavalluccio",
    "Cervo": "cervo",
    "Scoiattolo volante": "scoiattolo",
    "Clamidosauro": "clamidosauro",
    "Elefante d’argilla": "elefante",
    "Pesce palla": "pescepalla",
    "Upupa": "upupa",
    "Formica corazzata": "formica",
    "Cuculo": "cuculo",
    "Martin pescatore": "martin",
    "Istrice": "istrice",
    "Lucciola": "lucciola",
    "Ghepardo": "ghepardo",
    "Rana che medita": "rana",
    "Gipeto": "gipeto",
    "Bruco di ferro": "bruco",
    "Grillo lottatore": "grillo",
    "Canocchia": "canocchia",
    "Casuario": "casuario",
    "Diavolo spinoso": "diavolo",
    "Cactus": "cactus",
    "Calamaro volante": "calamaro",
    "Rana pescatrice": "rana_pescatrice",
    "Chitone": "chitone",
    "Vespa": "vespa",
    "Planaria": "planaria",
    "Fregata": "fregata",
    "Ragno palombaro": "ragno",
    "Megattera": "megattera",
    "Granchio scultore": "granchio",
    "Ratto canguro": "ratto_canguro",
    "Serpente delle correnti": "serpente",
    "Geco elettrostatico": "geco",
    "Stella canestro": "stella_canestro",
}

# Che statistica allena ogni mossa, per nome.
TRAINS = {
    "POWER": [
        "Swallow Whole", "Castles in the Air", "Bite Off More Than You Can Chew",
        "Straight to the Point", "Take the Plunge",
        "Chip off the Old Block", "Bigger Fish to Fry", "Get the Ball Rolling",
        "Punch-Drunk", "No Stone Unturned", "Heads or Tails",
        "Chomp", "Pinpoint", "Head-On", "Assalto", "Powder Keg", "Boulder Toss", "Downdraft", "Skybolt",
        "Coup de Grâce", "Grave Burst", "Wither", "Flèche", "Unfurl", "Heartpiercer", "Clamp Down", "Ravage",
        "Tide Cannon", "Lion’s Tooth", "Pile Driver", "Ballast Drop", "Talon Drop", "Shedding Bolt",
        "Hothead", "Rekindle", "Crunch Time", "Deep Dive", "Bolt from the Blue", "Bone to Pick",
        "Cutting Edge", "Nectar Theft", "Shrapnel",
    ],
    "AFFINITY": [
        "Come Full Circle", "High Five", "Opposites Attract",
        "Cough It Up",
        "Hook, Line and Sinker", "Scratch the Surface",
        "Face the Music", "Burst Your Bubble", "Thorn in the Side",
        "Rend", "Stuzzica", "Hot Breath", "Fan the Flames", "Sea Spray", "Ripple", "Tremor", "Spore Burst",
        "Sirocco", "Ball Lightning", "Can Opener", "Miasma", "Contagion", "Third Eye", "Doomlight",
        "Backdraft", "Flash Flood", "Mud Pack", "Crosswind", "Jump Start", "Scapegoat",
        "Drifting Garden", "Clay Cast", "Lights Out", "All Wrapped Up",
    ],
    "ATTACK_SPEED": [
        "Bite the Dust",
        "Flurry", "Crystal Shower", "Thorn Volley", "Needlestorm", "Second Wind", "Thunderhead",
        "Wing Frenzy", "Stormcatcher", "Last Laugh", "Buried Bolt", "Hair Trigger", "Spare Gill",
        "Pins and Needles", "Hot Pursuit",
    ],
    "COOLDOWN": [
        "Pearls Before Swine",
        "Whiplash", "Flare", "Wind Shear", "Quick Charge", "Overclock", "Velvet Rub", "Hall of Mirrors",
        "Deep Breath", "Pass the Torch",
    ],
    "AREA": [
        "Turn the Tide",
        "In over Your Head",
        "Family Ties", "Perfect Storm",
        "Tail Sweep", "Buca", "Lava Flow", "Wildfire", "Downpour", "Upheaval", "Bramble Patch", "Puffball",
        "Dust Devil", "Static Pulse", "Caltrops", "Blight", "Maelstrom", "Frond Fan", "Blow a Fuse",
        "Fire Lily", "Khamsin", "Glass Quake", "Lodestone", "Corona Dash", "Memory Lane", "Burnout",
        "Eye of the Storm", "Live Wire",
    ],
    "REACH": [
        "Lead by the Nose",
        "Break New Ground",
        "Feather Dart", "Eye Beam", "Flame Lance", "Water Jet", "Forked Lightning", "Railshot", "Fault Line",
        "Coil Shot", "Snout Shot",
    ],
    "MOVE_SPEED": [
        "By Leaps and Bounds",
        "Daylight Robbery",
        "Fly-by-Night",
        "Ringside",
        "Wing Buffet", "Battering Ram", "Grapple", "Hoist", "Spallata", "Blaze Trail", "Rogue Wave",
        "Ground Pound", "Slipstream", "Flash Step", "Bayonet Charge", "Undermine", "Heatseeker",
        "Full Throttle", "Updraft Glide", "Hot Air", "Empty Nest", "Stampede", "Flotsam", "Hit and Run",
    ],
    "LIFE": [
        "Joined at the Hip", "Off with Her Head",
        "Latch On", "Feast", "Tangle", "Lecca ferite", "Hot Spring", "Ebb Tide", "Honeypot", "Sproutlings",
        "Shadow Brood", "Make a Wish", "Gill Tide", "Full Bloom", "Taproot", "Bloodletting",
    ],
    "DEFENSE": [
        "A Line in the Sand", "With Open Arms",
        "Bodyguard", "Riparo", "Bubble Guard", "Sinkhole", "Rampart", "Flytrap", "Tripwire", "Ironclad",
        "Hedgehog", "Riposte", "Bear Trap", "Backlash", "Gatekeeper", "Hardheaded", "Puff Up", "Bare Bones",
    ],
    "MAGIC_DEFENSE": [
        "Evil Eye", "Shriek", "Incoraggia", "Fairy Ring", "Headwind", "Bloodlust", "Transfix", "Harbinger",
        "Peekaboo", "Grim Visage", "Frill Fright", "Follow the Leader", "Big Mouth", "Spotlight", "Whetstone",
    ],
}


def moves_in_game():
    for path in sorted((ROOT / "data/moves").rglob("*.tres")):
        if path.parent.name == "test":
            continue
        text = path.read_text(encoding="utf-8")
        name = re.search(r'^display_name = "(.*)"', text, re.M)
        if 'script_class="TechniqueData"' in text.split("\n", 1)[0] and name:
            yield path, text, name[1]


def set_field(text, name, line):
    """Il campo name nella parte [resource], messo o cambiato (subito dopo script)."""
    head, body = text.rsplit("[resource]\n", 1)
    if re.search(rf"^{name} = .*$", body, re.M):
        body = re.sub(rf"^{name} = .*$", line, body, count=1, flags=re.M)
    else:
        body = re.sub(r"^(script = .*)$", r"\1\n" + line, body, count=1, flags=re.M)
    return head + "[resource]\n" + body


def main():
    check = "--check" in sys.argv
    problems, changed = [], []

    def put(path, text):
        old = path.read_text(encoding="utf-8") if path.exists() else ""
        if old != text:
            changed.append(str(path.relative_to(ROOT)))
            if not check:
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(text, encoding="utf-8")

    for name, (nature, values) in VALUES.items():
        if sum(values) != TOTAL or min(values) < 10 or max(values) > 100 or nature not in STATS:
            problems.append(f"{name}: totale {sum(values)}, indole {nature}")
    for name, file in IN_GAME.items():
        nature, values = VALUES[name]
        lines = "".join(f"{f} = {v}\n" for f, v in zip(FIELDS, values))
        put(ROOT / f"data/values/{file}.tres",
            '[gd_resource type="Resource" script_class="MonsterValues" format=3]\n\n'
            '[ext_resource type="Script" path="res://scripts/resources/monster_values.gd" id="1"]\n\n'
            f'[resource]\nscript = ExtResource("1")\nnature = {STATS.index(nature)}\n{lines}')
        path = ROOT / f"data/monsters/{file}.tres"
        if not path.exists():
            continue  # lo scrive tools/line_data.py
        text = path.read_text(encoding="utf-8")
        if 'id="values"' not in text:
            text = text.replace("[sub_resource", f'[ext_resource type="Resource" path="res://data/values/{file}.tres" id="values"]\n\n[sub_resource', 1)
        put(path, set_field(text, "values", 'values = ExtResource("values")'))
    stat_of = {}
    for stat, names in TRAINS.items():
        for name in names:
            if name in stat_of:
                problems.append(f"{name} allena due statistiche")
            stat_of[name] = stat
    for path, text, name in moves_in_game():
        if name not in stat_of:
            problems.append(f"{name} ({path.relative_to(ROOT)}) non allena niente")
            continue
        put(path, set_field(text, "trains", f"trains = {STATS.index(stat_of[name])}"))
    for line in problems:
        print("NO", line)
    print(f"{len(VALUES)} mostri, {len(stat_of)} mosse nelle tabelle; file {'da cambiare' if check else 'scritti'}: {len(changed)}")
    return 1 if problems or (check and changed) else 0


if __name__ == "__main__":
    sys.exit(main())
