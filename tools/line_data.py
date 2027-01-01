#!/usr/bin/env python3
"""I mostri entrati dopo i primi otto (docs/nuovo_sistema/mostri.md): tutto quello che il
gioco sa di una linea nuova sta nella tabella LINES. Per cambiare un numero, una mossa o un
livello si cambia qui e si rilancia

    python3 tools/line_data.py            scrive i file
    python3 tools/line_data.py --check    controlla e basta

Scrive data/monsters/<linea>.tres, il contatore del duello (data/duel_lines/), i tre
nemici corrotti (data/enemies/) e i posti dove stanno gli elenchi di mostri e nemici. Valori,
passive e mosse comuni li prende dagli altri strumenti (monster_values, passives,
common_moves), che vanno lanciati prima. Le roccaforti (data/config/zones_spike.tres) le
aggiorna tools/moor_data.py, che legge LINES da qui. I numeri sono segnaposto.
"""
import re
import sys
from pathlib import Path

import monster_values
import fruits
import passives

ROOT = Path(__file__).resolve().parent.parent


def enum_of(script, name):
    """I nomi di un elenco (enum) di uno script, in ordine: il posto è il numero."""
    text = (ROOT / script).read_text(encoding="utf-8")
    body = re.search(rf"enum {name} \{{(.*?)\n?\}}", text, re.S)[1]
    body = re.sub(r"##[^\n]*", "", body)
    return [item.split("=")[0].strip() for item in body.split(",") if item.strip()]


MONSTER, STAGE, ENTRY = "scripts/resources/monster_data.gd", "scripts/resources/stage_data.gd", "scripts/resources/move_entry.gd"
BEHAVIOR, ZONE, ATTACK = enum_of(MONSTER, "Behavior"), enum_of(MONSTER, "Zone"), enum_of(MONSTER, "BaseAttack")
EVOLUTION, FEAT, GOAL = enum_of(STAGE, "Evolution"), enum_of(STAGE, "Feat"), enum_of(ENTRY, "Goal")
FILL = enum_of("scripts/resources/gauge_data.gd", "Fill")
PARTS = enum_of("scripts/resources/technique_data.gd", "BodyPart")

# file: tutto della linea. I numeri di "own" sono campi di MonsterData.
LINES = {
    "falena": dict(
        name="Falena",
        elements=("corruption", "fire"),
        role="La sentinella del presagio",
        pitch="con lo sguardo, anche con Evil Eye, lascia presagi; poi li accende tutti insieme, dovunque siano.",
        zone="PERIMETER",
        own=dict(radius=0.5, move_speed=16.0, base_attack_kind="GLANCE", base_damage=5.0, base_attack_interval=1.0,
                 base_attack_range=12.0, base_attack_radius=0.6, side_check_interval=1.5, replant_interval=7.0,
                 power=2, attack_speed=4, cooldown=3, area=3, reach=5, movement=2, life=3, defense=1, magic_defense=3,
                 growth_main_a=4, growth_main_b=1, omen_max=3, omen_elite_max=5),
        attack_sheet="glance",
        stages=[
            dict(name="Lumarva", face=(4, 128, 132, 118), size=1.1, saddle=(0.64, 0.59), behavior="PATROL_EDGE",
                 parts=[("EYES", 0)], signatures=[("signatures/doomlight", "Doomlight")]),
            dict(name="Crisalume", face=(66, 66, 112, 112), size=1.6, saddle=(0.5, 0.28), behavior="PLANT", carries=False,
                 parts=[("EYES", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="OMENS_PLACED", evolution_count=100, fallback_level=6)),
            dict(name="Nefalena", face=(40, 44, 100, 92), size=2.2, saddle=(0.47, 0.36), behavior="PATROL_EDGE", floats=True,
                 parts=[("EYES", 0), ("WINGS", 1)], signatures=[("signatures/harbinger", "Harbinger")],
                 when=dict(evolution="FEAT", evolution_feat="ELITE_APPEARS", evolution_count=1, evolution_level=10, fallback_level=12)),
        ],
        start=["body/evil_eye", "fire/flare", "fire/lava_flow", "corruption/contagion"],
        levels=[("corruption/grave_burst", 3), ("fire/pass_the_torch", 6), ("fire/flame_lance", 9)],
        late=[(move, 3) for move in ("body/wing_buffet", "fire/blaze_trail", "fire/fan_the_flames", "corruption/shadow_brood",
                                     "fire/backdraft", "corruption/scapegoat")],
        goals=[("fire/wildfire", "OMENS_FULFILLED", 100, "presagi avverati"),
               ("fire/powder_keg", "OMENS_AT_ONCE", 20, "presagi avverati con un solo Doomlight"),
               ("corruption/wither", "ENEMIES_CORRUPTED", 150, "nemici corrotti")],
        duel=dict(display_name="presagio", gain_base_attack=1, moves=[("body/evil_eye", 1), ("signatures/harbinger", 3)]),
        enemies=("Falena corrotta", ["fire/flame_lance", "signatures/harbinger"]),
        # Gli occhi di ogni stadio nel disegno: posto (da sinistra, dall'alto) e raggio, in quote.
        eyes=[[(0.273, 0.735, 0.058), (0.082, 0.735, 0.036)], [(0.47, 0.465, 0.05), (0.328, 0.453, 0.036)],
              [(0.365, 0.31, 0.042), (0.273, 0.31, 0.032)]],
    ),
    "scarabeo": dict(
        name="Scarabeo",
        elements=("fire", "metal"),
        role="Il cacciaincendi",
        pitch="corre dove i nemici bruciano e lì si scalda; poi lascia andare tutto il calore in un colpo solo.",
        zone="FIELD",
        own=dict(radius=0.5, move_speed=11.0, base_attack_kind="GROUND_SLAM", base_damage=5.0, base_attack_interval=1.5, base_attack_range=1.7,
                 power=3, attack_speed=3, cooldown=3, area=4, reach=2, movement=4, life=3, defense=4, magic_defense=2, growth_main_a=3, growth_main_b=7),
        gauge=dict(display_name="Calore", unit="grado", fill="NEAR_BURNING", maximums=(10, 10, 10), seconds_each=1.0, radius=3.5,
                   fade_per_second=0.25, base_area_bonus=1.0),
        attack_sheet="heat_flash",
        stages=[
            dict(name="Bracolo", face=(20, 74, 192, 150), size=1.1, saddle=(0.62, 0.31), behavior="FOLLOW_FIRE",
                 parts=[("SHELL", 1)], signatures=[("signatures/heatseeker", "Heatseeker")]),
            dict(name="Fornacio", face=(28, 112, 100, 90), size=1.6, saddle=(0.60, 0.42), behavior="FOLLOW_FIRE",
                 parts=[("SHELL", 1)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_FILLED", evolution_count=5, fallback_level=6)),
            dict(name="Gigliofuso", face=(42, 104, 92, 84), size=2.3, saddle=(0.40, 0.50), behavior="FOLLOW_FIRE", floats=True,
                 parts=[("SHELL", 1), ("WINGS", 0)], signatures=[("signatures/fire_lily", "Fire Lily")],
                 when=dict(evolution="FEAT", evolution_feat="BURNED_NEARBY", evolution_count=150, fallback_level=12)),
        ],
        start=["body/battering_ram", "fire/hot_breath", "fire/blaze_trail", "metal/can_opener"],
        levels=[("fire/lava_flow", 3), ("fire/fan_the_flames", 6), ("metal/ironclad", 9)],
        late=[("body/backlash", 2), ("fire/flare", 3)],
        goals=[("fire/powder_keg", "GAUGE_FILLED", 8, "volte rovente"),
               ("fire/wildfire", "BURNED_NEARBY", 100, "nemici caduti bruciando accanto a lui"),
               ("metal/coup_de_grace", "ENEMIES_KNOCKED_DOWN", 60, "nemici mandati a terra")],
        duel=dict(display_name="calore", base_damage_per_notch=0.2, base_keeps=True, gain_burning=1, moves=[]),
        enemies=("Scarabeo corrotto", ["fire/lava_flow", "body/battering_ram"]),
        eyes=[[(0.5, 0.59, 0.08), (0.2, 0.55, 0.055)], [(0.345, 0.672, 0.045), (0.178, 0.672, 0.02)],
              [(0.283, 0.63, 0.028), (0.205, 0.625, 0.016)]],
    ),
    "barracuda": dict(
        name="Barracuda",
        elements=("water", "lightning"),
        role="Il cannone",
        pitch="sta fermo sul bordo ad accendere i suoi anelli; poi li spara dritti nella fila, uno alla volta o tutti insieme.",
        zone="PERIMETER",
        own=dict(radius=0.5, move_speed=12.0, base_attack_kind="PROJECTILE", base_damage=4.0, base_attack_interval=1.4, side_check_interval=1.5,
                 power=4, attack_speed=2, cooldown=3, area=2, reach=5, movement=3, life=3, defense=2, magic_defense=2, growth_main_a=0, growth_main_b=4),
        gauge=dict(display_name="Anelli", unit="anello", fill="STANDING", maximums=(2, 4, 5), seconds_each=4.0),
        attack_sheet="water_dart",
        stages=[
            dict(name="Bobinotto", face=(6, 60, 128, 116), size=1.1, saddle=(0.50, 0.25), behavior="CANNON", floats=True,
                 parts=[("BITE", 0), ("TAIL", 0)], signatures=[("signatures/coil_shot", "Coil Shot")]),
            dict(name="Silurago", face=(4, 150, 112, 98), size=1.8, saddle=(0.46, 0.67), behavior="CANNON", floats=True,
                 parts=[("BITE", 0), ("TAIL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="TECHNIQUE_STRIKES", feat_technique="signatures/coil_shot", evolution_count=150, fallback_level=6)),
            dict(name="Rotaiodonte", face=(12, 120, 120, 106), size=2.3, saddle=(0.60, 0.40), behavior="CANNON", floats=True,
                 parts=[("BITE", 0), ("TAIL", 0)], signatures=[("signatures/tide_cannon", "Tide Cannon")],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_FILLED", evolution_count=10, fallback_level=12)),
        ],
        start=["body/chomp", "water/water_jet", "water/downpour", "lightning/skybolt"],
        levels=[("lightning/ball_lightning", 2), ("lightning/forked_lightning", 3), ("body/feast", 6), ("lightning/live_wire", 7), ("water/rogue_wave", 9),
                ("lightning/jump_start", 10), ("lightning/static_pulse", 11), ("lightning/quick_charge", 12)],
        late=[("body/whiplash", 3)],
        goals=[("lightning/thunderhead", "GAUGE_FILLED", 8, "volte tutti gli anelli accesi"),
               ("lightning/overclock", "ENEMIES_CHARGED", 120, "nemici lasciati carichi")],
        duel=dict(display_name="anelli", one_name="anello", gain_per_round=1, gain_resting=1, moves=[]),
        enemies=("Barracuda corrotto", ["water/water_jet", "lightning/skybolt"]),
        eyes=[[(0.33, 0.42, 0.08)], [(0.2, 0.72, 0.028)], [(0.305, 0.655, 0.022)]],
    ),
    "sfinge": dict(
        name="Sfinge",
        elements=("earth", "air"),
        role="La guardiana dell'enigma",
        pitch="chiede una cosa alla squadra: se la fate in tempo vi dà un sigillo, e coi sigilli difende il domatore.",
        zone="AROUND",
        own=dict(radius=0.5, move_speed=9.0, base_attack_kind="SENTRY", base_damage=6.5, base_attack_interval=1.5, base_attack_range=7.0, base_attack_radius=0.8,
                 guard_distance=1.6, hop_pause=0.6, hop_slack=2.2, leap_speed=12.0, leap_height=1.0,
                 power=2, attack_speed=3, cooldown=4, area=3, reach=3, movement=2, life=3, defense=3, magic_defense=3, growth_main_a=9, growth_main_b=2),
        gauge=dict(display_name="Sigilli", unit="sigillo", fill="RIDDLES", maximums=(3, 3, 3), riddles="data/config/riddles.tres"),
        attack_sheet="sand_splinter",
        stages=[
            dict(name="Scolpino", face=(4, 84, 124, 104), size=1.1, saddle=(0.60, 0.20), behavior="SIT_BESIDE",
                 parts=[("CLAWS", 0), ("TAIL", 0)], signatures=[("signatures/gatekeeper", "Gatekeeper")]),
            dict(name="Arenigma", face=(4, 44, 130, 112), size=1.6, saddle=(0.60, 0.55), behavior="SIT_BESIDE",
                 parts=[("CLAWS", 0), ("TAIL", 0), ("WINGS", 1)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="RIDDLES_SOLVED", evolution_count=5, fallback_level=6)),
            dict(name="Erosfinge", face=(0, 30, 92, 80), size=2.3, saddle=(0.45, 0.48), behavior="GUARD",
                 parts=[("CLAWS", 0), ("TAIL", 0), ("WINGS", 1)], signatures=[("signatures/khamsin", "Khamsin")],
                 when=dict(evolution="FEAT", evolution_feat="RIDDLES_SOLVED", evolution_count=10, fallback_level=12)),
        ],
        start=["earth/tremor", "earth/rampart", "air/headwind"],
        levels=[("earth/sinkhole", 6), ("earth/ground_pound", 9)],
        late=[("body/feather_dart", 2), ("air/crosswind", 2), ("body/wing_buffet", 3), ("air/wind_shear", 3)],
        goals=[("air/second_wind", "RIDDLES_SOLVED", 6, "enigmi risolti"),
               ("earth/upheaval", "ENEMIES_KNOCKED_DOWN", 60, "nemici mandati a terra")],
        duel=dict(display_name="sigilli", one_name="sigillo", maximum=3, moves=[]),
        enemies=("Sfinge corrotta", ["earth/tremor", "air/headwind"]),
        eyes=[[(0.275, 0.54, 0.06), (0.10, 0.53, 0.045)], [(0.255, 0.41, 0.038), (0.09, 0.39, 0.026)],
              [(0.17, 0.33, 0.024), (0.065, 0.31, 0.017)]],
    ),
    "coniglio": dict(
        name="Coniglio",
        elements=("nature", "corruption"),
        role="L'amico immaginario",
        pitch="il sorriso della maschera si allarga da solo: più è largo, più è forte la sua Corruzione e più debole la Natura.",
        zone="AROUND",
        own=dict(radius=0.5, move_speed=9.5, base_attack_kind="SENTRY", base_damage=3.0, base_attack_interval=0.8, base_attack_range=6.5, base_attack_radius=0.4,
                 guard_distance=1.5, hop_seconds=0.24, hop_pause=0.2, hop_slack=0.5,
                 power=3, attack_speed=4, cooldown=3, area=2, reach=2, movement=3, life=2, defense=2, magic_defense=3, growth_main_a=1, growth_main_b=9),
        gauge=dict(display_name="Sorriso", unit="dente", fill="NEAR_TAMER", maximums=(5, 5, 5), seconds_each=6.0, seconds_pressed=3.0, radius=5.0,
                   rising_element="corruption", rising_damage=0.10, falling_element="nature", falling_damage=0.06, high_from=3),
        attack_sheet="ear_thorn",
        stages=[
            dict(name="Corteccino", face=(30, 40, 110, 96), size=1.1, saddle=(0.68, 0.46), behavior="HOP_BESIDE",
                 parts=[("EYES", 1)], signatures=[("signatures/peekaboo", "Peekaboo")]),
            dict(name="Ghignello", face=(44, 44, 86, 76), size=1.8, saddle=(0.60, 0.38), behavior="GUARD",
                 parts=[("EYES", 1), ("CLAWS", 1)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_FILLED", evolution_count=4, fallback_level=6)),
            dict(name="Ghignaspina", face=(32, 66, 98, 86), size=2.3, saddle=(0.56, 0.42), behavior="GUARD",
                 parts=[("EYES", 1), ("CLAWS", 1), ("TAIL", 1)], signatures=[("signatures/last_laugh", "Last Laugh")],
                 when=dict(evolution="FEAT", evolution_feat="CORRUPTED_HIGH", evolution_count=100, fallback_level=12)),
        ],
        start=["nature/spore_burst", "corruption/miasma"],
        levels=[("nature/thorn_volley", 2), ("nature/puffball", 3), ("body/evil_eye", 5), ("nature/taproot", 6), ("corruption/scapegoat", 7), ("corruption/contagion", 8),
                ("nature/sproutlings", 9)],
        late=[("body/flurry", 2), ("body/rend", 2), ("nature/bramble_patch", 2), ("nature/flytrap", 2), ("corruption/bloodletting", 2), ("body/whiplash", 3)],
        goals=[("nature/fairy_ring", "ENEMIES_WEAKENED", 200, "nemici indeboliti"),
               ("corruption/shadow_brood", "GAUGE_FULL_SECONDS", 60, "secondi a sorriso pieno"),
               ("corruption/bloodlust", "KILLS_NEAR_TAMER", 100, "nemici battuti vicino al domatore")],
        duel=dict(display_name="denti", one_name="dente", gain_per_round=1, gain_tamer_struck=1, rising_element="corruption", rising_damage=0.10,
                  falling_element="nature", falling_damage=0.06, moves=[("signatures/last_laugh", 5)]),
        enemies=("Coniglio corrotto", ["nature/spore_burst", "corruption/miasma"]),
        eyes=[[(0.21, 0.36, 0.05), (0.375, 0.36, 0.055)], [(0.255, 0.31, 0.03), (0.36, 0.305, 0.036)], [(0.243, 0.44, 0.016), (0.326, 0.434, 0.027)]],
    ),
    "leone": dict(
        name="Leone",
        elements=("air", "nature"),
        role="Il seminatore",
        pitch="le sue mosse d'Aria lasciano semi sui nemici: germogliano, e il campo si riempie di denti di leone.",
        zone="PERIMETER",
        own=dict(radius=0.5, move_speed=10.0, base_attack_kind="GLANCE", base_damage=3.5, base_attack_interval=1.1, base_attack_range=12.0, base_attack_radius=0.6,
                 side_check_interval=1.5, replant_interval=7.0,
                 power=2, attack_speed=2, cooldown=3, area=4, reach=4, movement=2, life=3, defense=2, magic_defense=3, growth_main_a=3, growth_main_b=9),
        gauge=dict(display_name="Semi", unit="seme", fill="CLOCK", maximums=(4, 10, 15), seconds_each=2.0, seeds="data/config/seeds.tres"),
        attack_sheet="lion_puff",
        stages=[
            dict(name="Gemmaleo", face=(38, 44, 132, 116), size=1.1, saddle=(0.60, 0.62), behavior="PLANT",
                 parts=[("TAIL", 1)], signatures=[]),
            dict(name="Soffileo", face=(4, 30, 142, 126), size=1.8, saddle=(0.60, 0.51), behavior="PATROL_EDGE",
                 parts=[("TAIL", 1), ("CLAWS", 1)], signatures=[("signatures/make_a_wish", "Make a Wish")],
                 when=dict(evolution="FEAT", evolution_feat="SEEDS_SOWN", evolution_count=60, fallback_level=6)),
            dict(name="Tarassaleone", face=(4, 62, 130, 116), size=2.3, saddle=(0.56, 0.59), behavior="PATROL_EDGE",
                 parts=[("TAIL", 1), ("CLAWS", 1), ("BITE", 0)], signatures=[("signatures/lions_tooth", "Lion’s Tooth")],
                 when=dict(evolution="FEAT", evolution_feat="FLOWERS_GROWN", evolution_count=50, fallback_level=12)),
        ],
        start=["nature/thorn_volley", "nature/puffball", "air/wind_shear", "air/needlestorm"],
        levels=[("body/whiplash", 3), ("air/sirocco", 6), ("nature/taproot", 7), ("nature/fairy_ring", 9), ("air/crosswind", 10), ("air/second_wind", 12)],
        late=[("body/rend", 2), ("body/stampede", 2), ("body/chomp", 3), ("body/feast", 3)],
        goals=[("nature/sproutlings", "SEEDS_SOWN", 150, "nemici seminati"),
               ("nature/bramble_patch", "REACTIONS_MADE", 50, "reazioni Polline", dict(reaction="polline")),
               ("air/downdraft", "STRUCK_AT_ONCE", 10, "nemici presi con un solo Make a Wish", dict(techniques=["signatures/make_a_wish"]))],
        duel=dict(display_name="semi", one_name="seme", gain_per_round=1, sowing_element="air", seed_move="data/duel/semi.tres", flowers_max=5, moves=[]),
        enemies=("Leone corrotto", ["air/wind_shear", "nature/thorn_volley"]),
        eyes=[[(0.255, 0.40, 0.035), (0.435, 0.425, 0.045)], [(0.13, 0.44, 0.03), (0.275, 0.44, 0.036)], [(0.12, 0.485, 0.024), (0.2, 0.49, 0.026)]],
    ),
    "squalo": dict(
        name="Squalo",
        elements=("metal", "water"),
        role="Il maglio",
        pitch="le mosse d'Acqua gli danno pressione, quelle di Metallo la spendono e colpiscono più forte.",
        zone="FIELD",
        own=dict(radius=0.5, move_speed=11.0, base_attack_kind="CLAWS", base_damage=8.0, base_attack_interval=1.8, base_attack_range=2.6, base_attack_radius=0.7,
                 base_attack_hits=1, lunge_pause=0.5,
                 power=5, attack_speed=2, cooldown=3, area=3, reach=2, movement=4, life=4, defense=4, magic_defense=1, growth_main_a=0, growth_main_b=5),
        gauge=dict(display_name="Pressione", unit="pressione", fill="CLOCK", maximums=(5, 5, 5), seconds_each=5.0, feeding_element="water", feeding_gain=2.0,
                   spending_element="metal", spending_share=0.5, spending_damage=0.15),
        attack_sheet="headbutt",
        stages=[
            dict(name="Martellotto", face=(0, 124, 134, 122), size=1.1, saddle=(0.42, 0.55), behavior="ZIGZAG", floats=True,
                 parts=[("BITE", 0), ("SHELL", 0), ("TAIL", 0)], signatures=[("signatures/pile_driver", "Pile Driver")]),
            dict(name="Turbomaglio", face=(0, 122, 124, 112), size=1.8, saddle=(0.36, 0.585), behavior="LUNGE", floats=True,
                 parts=[("BITE", 0), ("SHELL", 0), ("TAIL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="ARMOR_BROKEN", evolution_count=80, fallback_level=6)),
            dict(name="Incudone", face=(0, 126, 124, 112), size=2.4, saddle=(0.34, 0.57), behavior="LUNGE", floats=True,
                 parts=[("BITE", 0), ("SHELL", 0), ("TAIL", 0)], signatures=[("signatures/full_throttle", "Full Throttle")],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_SPENT_FULL", evolution_count=10, fallback_level=12)),
        ],
        start=["body/chomp", "water/rogue_wave", "metal/can_opener", "metal/bayonet_charge"],
        levels=[("body/tail_sweep", 2), ("water/sea_spray", 3), ("body/battering_ram", 6), ("body/feast", 7), ("metal/shrapnel", 8), ("water/water_jet", 9),
                ("water/downpour", 12)],
        late=[("water/flash_flood", 2)],
        goals=[("metal/coup_de_grace", "KILLS_ARMOR_BROKEN", 100, "nemici battuti con l'armatura rotta"),
               ("metal/railshot", "STRUCK_AT_ONCE", 10, "nemici presi con un solo Pile Driver", dict(techniques=["signatures/pile_driver"]))],
        duel=dict(display_name="pressione", gain_per_round=1, feeding_element="water", feeding_gain=2, spending_element="metal", spending_share=0.5,
                  spending_damage=0.15, moves=[("signatures/full_throttle", 0)]),
        enemies=("Squalo corrotto", ["water/rogue_wave", "metal/bayonet_charge"]),
        eyes=[[(0.043, 0.677, 0.02), (0.43, 0.729, 0.022)], [(0.055, 0.715, 0.02), (0.361, 0.77, 0.022)], [(0.053, 0.715, 0.016), (0.33, 0.77, 0.02)]],
    ),    "lombrico": dict(
        name="Lombrico",
        elements=("lightning", "earth"),
        role="La batteria coi piedi",
        pitch="ogni passo del domatore gli accende un anello di vetro; poi un fulmine esce da terra sotto i nemici più vicini.",
        zone="AROUND",
        own=dict(radius=0.5, move_speed=8.0, base_attack_kind="CLAWS", base_damage=2.5, base_attack_interval=0.7, base_attack_range=3.4, base_attack_radius=0.5,
                 base_attack_hits=1, guard_distance=1.7, orbit_radius=2.4, hop_pause=0.8, hop_slack=2.2, leap_speed=8.0, leap_height=0.2,
                 power=3, attack_speed=3, cooldown=4, area=4, reach=1, movement=2, life=4, defense=2, magic_defense=3, growth_main_a=2, growth_main_b=3),
        gauge=dict(display_name="Anelli", unit="anello", fill="STEPS", maximums=(2, 5, 9), steps_each=12.0),
        attack_sheet="glass_spark",
        stages=[
            dict(name="Lombrillo", face=(10, 52, 128, 116), size=1.1, saddle=(0.66, 0.53), behavior="GUARD",
                 parts=[("SHELL", 1)], signatures=[("signatures/buried_bolt", "Buried Bolt")]),
            dict(name="Vetrolombro", face=(2, 112, 70, 64), size=1.7, saddle=(0.60, 0.66), behavior="ORBIT",
                 parts=[("SHELL", 1)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_GAINED", evolution_count=20, fallback_level=6)),
            dict(name="Folgoverme", face=(18, 38, 96, 84), size=2.4, saddle=(0.71, 0.755), behavior="SIT_BESIDE",
                 parts=[("SHELL", 0), ("BITE", 1)], signatures=[("signatures/glass_quake", "Glass Quake")],
                 when=dict(evolution="FEAT", evolution_feat="TECHNIQUE_STRIKES", feat_technique="signatures/buried_bolt", evolution_count=60, fallback_level=12)),
        ],
        start=["lightning/ball_lightning", "lightning/static_pulse", "body/bodyguard"],
        levels=[("lightning/forked_lightning", 3), ("lightning/jump_start", 6), ("earth/rampart", 7), ("earth/sinkhole", 8), ("lightning/quick_charge", 9),
                ("earth/mud_pack", 10)],
        late=[("earth/crystal_shower", 2), ("body/backlash", 2), ("body/chomp", 3)],
        goals=[("earth/upheaval", "ENEMIES_KNOCKED_DOWN", 60, "nemici mandati a terra"),
               ("lightning/thunderhead", "REACTIONS_MADE", 50, "reazioni Folgorite", dict(reaction="folgorite")),
               ("lightning/overclock", "GAUGE_SPENT_FULL", 10, "Buried Bolt con tutti gli anelli accesi")],
        duel=dict(display_name="anelli", one_name="anello", gain_per_attack=1, moves=[]),
        enemies=("Lombrico corrotto", ["lightning/skybolt", "earth/tremor"]),
        eyes=[[(0.125, 0.41, 0.022), (0.31, 0.43, 0.026)], [(0.045, 0.61, 0.02), (0.16, 0.615, 0.022)], [(0.178, 0.25, 0.013), (0.258, 0.232, 0.021)]],
    ),

    "agnello": dict(
        name="Montone",
        elements=("fire", "earth"),
        second_from=3,
        role="Una testata è una testata",
        pitch="ogni zuccata lo arrabbia; al limite parte da solo, quindi lancialo tu un attimo prima.",
        zone="AROUND",
        own=dict(radius=0.5, move_speed=12.0, base_attack_kind="BUTT", base_damage=9.0, base_attack_interval=1.7, base_attack_range=5.5, base_attack_radius=0.8,
                 guard_distance=1.7, hop_seconds=0.26, hop_pause=0.2, hop_slack=0.5,
                 power=4, attack_speed=2, cooldown=3, area=3, reach=2, movement=3, life=4, defense=3, magic_defense=2, growth_main_a=0, growth_main_b=6),
        gauge=dict(display_name="Rabbia", unit="rabbia", fill="BUTTS", maximums=(5, 5, 5), hits_each=3.0, bumps_each=5.0,
                   outburst="signatures/hothead", outburst_share=0.5, outburst_wait=3.0, outburst_stay=5.0, outburst_text="sbuffa!"),
        attack_sheet="butt",
        stages=[
            dict(name="Batuffoco", face=(2, 70, 150, 126), size=1.1, saddle=(0.60, 0.20), behavior="HOP_BESIDE",
                 parts=[("CLAWS", 0), ("SHELL", 0)], signatures=[("signatures/hothead", "Hothead")]),
            dict(name="Falovello", face=(4, 106, 164, 112), size=1.9, saddle=(0.70, 0.33), behavior="GUARD",
                 parts=[("CLAWS", 0), ("SHELL", 0), ("HORNS", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_FILLED", evolution_count=5, fallback_level=6)),
            dict(name="Pomicorno", face=(44, 88, 116, 128), size=2.5, saddle=(0.70, 0.27), behavior="GUARD",
                 parts=[("CLAWS", 0), ("SHELL", 0), ("HORNS", 1)], signatures=[("signatures/hardheaded", "Hardheaded")],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_SPENT_FULL", evolution_count=10, fallback_level=12)),
        ],
        start=["body/bodyguard", "fire/flare", "fire/hot_breath", "fire/fan_the_flames"],
        levels=[("fire/pass_the_torch", 3), ("body/stampede", 6), ("fire/wildfire", 9), ("earth/tremor", 12, 3)],
        late=[("body/head_on", 2), ("fire/blaze_trail", 2), ("fire/backdraft", 2), ("fire/lava_flow", 3), ("earth/boulder_toss", 3), ("earth/ground_pound", 3)],
        goals=[("fire/powder_keg", "GAUGE_FILLED", 10, "volte a rabbia piena")],
        duel=dict(display_name="rabbia", gain_base_attack=1, gain_mate_struck=1, outburst="signatures/hothead", outburst_share=0.5,
                  moves=[("signatures/hardheaded", 2)]),
        enemies=("Montone corrotto", ["fire/flare", "fire/blaze_trail"]),
        eyes=[[(0.150, 0.665, 0.030), (0.350, 0.660, 0.038)], [(0.240, 0.722, 0.018), (0.405, 0.715, 0.030)], [(0.310, 0.694, 0.018), (0.425, 0.668, 0.018)]],
    ),
    "scorpione": dict(
        name="Scorpione",
        elements=("earth", "metal"),
        second_from=2,
        role="Il ferrovecchio",
        pitch="i nemici che cadono vicino gli lasciano pezzi addosso: più ne ha, più è forte e più è lento.",
        zone="FIELD",
        own=dict(radius=0.5, move_speed=9.0, base_attack_kind="CLAWS", base_damage=13.0, base_attack_interval=2.3, base_attack_range=2.8, base_attack_radius=0.95,
                 base_attack_hits=1,
                 power=4, attack_speed=1, cooldown=3, area=3, reach=1, movement=1, life=4, defense=5, magic_defense=1, growth_main_a=0, growth_main_b=7),
        gauge=dict(display_name="Zavorra", unit="pezzo", fill="SCRAPS", maximums=(4, 8, 12), falls_each=3.0, elite_falls=3.0, radius=4.5,
                   weight_damage=0.04, weight_slow=0.04),
        attack_sheet="tail_drop",
        stages=[
            dict(name="Sassorpio", face=(2, 94, 130, 130), size=1.1, saddle=(0.55, 0.38), behavior="WALK_TO_HORDE",
                 parts=[("TENTACLES", 0), ("TAIL", 0), ("SHELL", 0)], signatures=[("signatures/ballast_drop", "Ballast Drop")]),
            dict(name="Magnetorpio", face=(38, 66, 112, 112), size=1.9, saddle=(0.60, 0.50), behavior="WALK_TO_HORDE",
                 parts=[("TENTACLES", 1), ("TAIL", 1), ("SHELL", 1)], signatures=[("signatures/lodestone", "Lodestone")],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_GAINED", evolution_count=60, fallback_level=6)),
            dict(name="Scavatorpio", face=(38, 106, 96, 96), size=2.6, saddle=(0.53, 0.44), behavior="WALK_TO_HORDE",
                 parts=[("TENTACLES", 1), ("TAIL", 1), ("SHELL", 1)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="TECHNIQUE_PULLS", feat_technique="signatures/lodestone", evolution_count=150, fallback_level=12)),
        ],
        start=["body/whiplash", "body/grapple", "earth/boulder_toss", "earth/tremor"],
        levels=[("metal/railshot", 7, 2), ("metal/hedgehog", 12, 2)],
        late=[("metal/can_opener", 2), ("metal/shrapnel", 2), ("earth/sinkhole", 3)],
        goals=[("earth/upheaval", "ENEMIES_KNOCKED_DOWN", 60, "nemici mandati a terra"),
               ("metal/caltrops", "GAUGE_FILLED", 10, "volte a zavorra piena", dict(stage=2)),
               ("metal/coup_de_grace", "KILLS_ARMOR_BROKEN", 100, "nemici battuti con l'armatura rotta", dict(stage=2))],
        duel=dict(display_name="zavorra", gain_mate_hits=1, moves=[("signatures/lodestone", 2)]),
        enemies=("Scorpione corrotto", ["earth/boulder_toss", "body/whiplash"]),
        eyes=[[(0.170, 0.655, 0.040), (0.395, 0.695, 0.070)], [(0.205, 0.540, 0.020), (0.425, 0.540, 0.030)], [(0.330, 0.595, 0.020), (0.255, 0.600, 0.014)]],
    ),
    "pipistrello": dict(
        name="Pipistrello",
        elements=("metal", "corruption"),
        second_from=3,
        role="Rapisce i nemici vicino a te, e li usa come sassi",
        pitch="si porta via i nemici che ti arrivano addosso; con Talon Drop decidi tu su chi farli cadere.",
        zone="FIELD",
        own=dict(radius=0.5, move_speed=16.0, base_attack_kind="SWOOP", base_damage=6.0, base_attack_interval=1.0, base_attack_range=4.5, base_attack_radius=0.6,
                 power=3, attack_speed=3, cooldown=2, area=1, reach=3, movement=5, life=2, defense=2, magic_defense=2, growth_main_a=5, growth_main_b=0),
        gauge=dict(display_name="Prede", unit="preda", fill="PREY", maximums=(1, 2, 3), seconds_each=4.0, hold_seconds=10.0, radius=7.0),
        attack_sheet="swoop_claw",
        stages=[
            dict(name="Pipiferro", face=(6, 20, 172, 150), size=0.8, saddle=(0.72, 0.52), behavior="WALK_TO_HORDE",
                 parts=[("CLAWS", 0)], signatures=[("signatures/talon_drop", "Talon Drop")]),
            dict(name="Aquilaccio", face=(48, 118, 98, 98), size=2.1, saddle=(0.54, 0.68), behavior="ZIGZAG", floats=True,
                 parts=[("CLAWS", 0), ("WINGS", 0), ("BITE", 0), ("VOICE", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_GAINED", evolution_count=25, fallback_level=6)),
            dict(name="Facciala", face=(34, 122, 112, 112), size=2.5, saddle=(0.54, 0.66), behavior="ZIGZAG", floats=True,
                 parts=[("CLAWS", 0), ("WINGS", 1), ("BITE", 0), ("VOICE", 0)], signatures=[("signatures/grim_visage", "Grim Visage")],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_SPENT_FULL", evolution_count=10, fallback_level=12)),
        ],
        start=["body/flurry", "metal/can_opener"],
        levels=[("metal/whetstone", 3), ("metal/caltrops", 7, 2), ("metal/tripwire", 8, 2), ("metal/coup_de_grace", 9), ("corruption/miasma", 12, 3)],
        late=[("body/wing_buffet", 2), ("body/chomp", 2), ("body/shriek", 2), ("body/hit_and_run", 2),
              ("corruption/wither", 3), ("corruption/bloodlust", 3), ("corruption/bloodletting", 3)],
        goals=[("metal/bayonet_charge", "GAUGE_GAINED", 60, "prede afferrate", dict(stage=2)),
               ("body/rend", "GAUGE_SPENT_FULL", 15, "Talon Drop con tutte le prede"),
               ("corruption/shadow_brood", "ENEMIES_TERRIFIED", 100, "nemici terrorizzati", dict(stage=3))],
        duel=dict(display_name="schegge", one_name="scheggia", gain_base_attack=1, gain_defending=1, moves=[]),
        enemies=("Pipistrello corrotto", ["body/flurry", "metal/bayonet_charge"]),
        eyes=[[(0.160, 0.460, 0.030), (0.420, 0.485, 0.034)], [(0.265, 0.700, 0.018), (0.395, 0.720, 0.022)], [(0.230, 0.730, 0.050), (0.460, 0.730, 0.055)]],
    ),
    "axolotl": dict(
        name="Axolotl",
        elements=("corruption", "water"),
        second_from=2,
        role="Si stacca pezzi di sé per combattere. Più gliene mancano, più ti cura",
        pitch="stacca un ciuffo che ti difende da vicino; quando gliene restano pochi, Gill Tide ti cura tantissimo.",
        zone="AROUND",
        own=dict(radius=0.5, move_speed=9.0, base_attack_kind="GULP", base_damage=8.0, base_attack_interval=1.5, base_attack_range=3.2, base_attack_radius=0.7, base_attack_pull=1.3,
                 guard_distance=1.6, hop_seconds=0.3, hop_pause=0.25, hop_slack=0.5,
                 power=3, attack_speed=2, cooldown=4, area=2, reach=2, movement=1, life=5, defense=1, magic_defense=3, growth_main_a=2, growth_main_b=6),
        gauge=dict(display_name="Branchie", unit="branchia", fill="CLOCK", maximums=(6, 6, 6), seconds_each=8.0, starts_full=True, weight_damage=0.1),
        attack_sheet="gulp",
        stages=[
            dict(name="Rosetto", face=(60, 46, 194, 140), size=1.0, saddle=(0.30, 0.68), behavior="GUARD", flipped=True,
                 parts=[("CLAWS", 0), ("TAIL", 0)], signatures=[("signatures/spare_gill", "Spare Gill")]),
            dict(name="Branchiolo", face=(2, 72, 164, 142), size=1.8, saddle=(0.62, 0.60), behavior="GUARD", floats=True,
                 parts=[("CLAWS", 0), ("TAIL", 1)], signatures=[("signatures/gill_tide", "Gill Tide")],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_SPENT", evolution_count=20, fallback_level=6)),
            dict(name="Eternotl", face=(2, 112, 116, 100), size=2.4, saddle=(0.56, 0.70), behavior="GUARD", floats=True,
                 parts=[("CLAWS", 0), ("TAIL", 1), ("BITE", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="TAMER_HEALED", evolution_count=8, fallback_level=12)),
        ],
        start=["body/tail_sweep", "corruption/miasma", "corruption/contagion"],
        levels=[("corruption/blight", 3), ("corruption/bloodletting", 5), ("water/ripple", 7, 2), ("water/flotsam", 8, 2), ("water/bubble_guard", 9, 2)],
        late=[("water/sea_spray", 2), ("water/flash_flood", 2), ("body/chomp", 3), ("body/feast", 3), ("water/rogue_wave", 3)],
        goals=[("corruption/wither", "ENEMIES_CORRUPTED", 150, "nemici corrotti"),
               ("water/ebb_tide", "HEALED_LOW", 5, "Gill Tide con almeno 4 branchie in meno", dict(stage=2))],
        duel=dict(display_name="branchie", one_name="branchia", starts_full=True, gain_per_round=1, gain_every=2, base_damage_per_notch=0.1, base_keeps=True, moves=[]),
        enemies=("Axolotl corrotto", ["corruption/miasma", "water/ripple"]),
        eyes=[[(0.610, 0.525, 0.034), (0.800, 0.520, 0.030)], [(0.130, 0.730, 0.034), (0.355, 0.720, 0.040)], [(0.120, 0.670, 0.020), (0.235, 0.690, 0.022)]],
    ),
    "cavalluccio": dict(
        name="Cavalluccio",
        elements=("water", "nature"),
        second_from=2,
        role="Guarda due nemici insieme. Uno lo scegli tu, l'altro lui",
        pitch="spruzza due nemici alla volta, da lontano; le sue firme partono anche dove guarda l'altro occhio.",
        zone="PERIMETER",
        own=dict(radius=0.5, move_speed=4.0, base_attack_kind="TWIN", base_damage=3.0, base_attack_interval=1.1, base_attack_range=10.0, base_attack_radius=0.6,
                 replant_interval=8.0,
                 power=2, attack_speed=4, cooldown=3, area=3, reach=4, movement=1, life=2, defense=3, magic_defense=3, growth_main_a=4, growth_main_b=1),
        attack_sheet="twin_squirt",
        stages=[
            dict(name="Galoppino", face=(34, 14, 150, 136), size=1.1, saddle=(0.58, 0.50), behavior="PLANT",
                 parts=[("EYES", 0), ("TAIL", 0)], signatures=[("signatures/snout_shot", "Snout Shot")]),
            dict(name="Frondimare", face=(28, 34, 126, 116), size=2.0, saddle=(0.56, 0.48), behavior="PLANT", floats=True,
                 parts=[("EYES", 0), ("TAIL", 0), ("TENTACLES", 1)], signatures=[("signatures/drifting_garden", "Drifting Garden")],
                 when=dict(evolution="FEAT", evolution_feat="TWIN_HITS", evolution_count=200, fallback_level=6)),
            dict(name="Algiardino", face=(10, 40, 120, 116), size=2.6, saddle=(0.52, 0.38), behavior="PLANT", floats=True,
                 parts=[("EYES", 0), ("TAIL", 0), ("TENTACLES", 1)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="GARDEN_WEAKENED", evolution_count=150, fallback_level=12)),
        ],
        start=["body/evil_eye", "water/downpour"],
        levels=[("body/eye_beam", 3), ("water/bubble_guard", 5), ("water/flotsam", 7), ("nature/spore_burst", 8, 2), ("water/ebb_tide", 10)],
        late=[("water/sea_spray", 2), ("body/tangle", 2), ("nature/nectar_theft", 2)],
        goals=[("nature/sproutlings", "BOTH_TUFTS", 15, "Drifting Garden con nemici in tutti e due i ciuffi", dict(stage=2))],
        duel=None,
        enemies=("Cavalluccio corrotto", ["water/downpour", "body/eye_beam"]),
        eyes=[[(0.460, 0.330, 0.066), (0.215, 0.310, 0.034)], [(0.435, 0.355, 0.045), (0.275, 0.330, 0.024)], [(0.200, 0.355, 0.018)]],
    ),
    "cervo": dict(
        name="Cervo",
        elements=("nature", "lightning"),
        second_from=2,
        role="Le sue corna crescono da sole. Più aspetti, più il fulmine salta",
        pitch="mette punte sulle corna col tempo; poi le fa cadere, e diventano un fulmine che attraversa l'orda.",
        zone="PERIMETER",
        own=dict(radius=0.5, move_speed=9.0, base_attack_kind="PROJECTILE", base_damage=5.0, base_attack_interval=1.3,
                 power=4, attack_speed=3, cooldown=2, area=4, reach=3, movement=4, life=3, defense=2, magic_defense=2, growth_main_a=0, growth_main_b=3),
        gauge=dict(display_name="Corna", unit="punta", shown_as="TIPS", fill="CLOCK", maximums=(3, 5, 8), seconds_each=6.0),
        attack_sheet="moss_tuft",
        stages=[
            dict(name="Muschietto", face=(28, 24, 128, 124), size=1.1, saddle=(0.62, 0.55), behavior="PATROL_EDGE",
                 parts=[("CLAWS", 0)], signatures=[("signatures/velvet_rub", "Velvet Rub")]),
            dict(name="Cervolto", face=(20, 10, 118, 124), size=2.3, saddle=(0.60, 0.48), behavior="PATROL_EDGE",
                 parts=[("CLAWS", 0), ("HORNS", 1)], signatures=[("signatures/shedding_bolt", "Shedding Bolt")],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_FILLED", evolution_count=5, fallback_level=6)),
            dict(name="Ramofolgore", face=(20, 8, 126, 130), size=2.8, saddle=(0.62, 0.50), behavior="PATROL_EDGE",
                 parts=[("CLAWS", 0), ("HORNS", 1)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="TECHNIQUE_STRIKES", evolution_count=300, feat_technique="signatures/shedding_bolt", fallback_level=12)),
        ],
        start=["nature/thorn_volley", "nature/fairy_ring"],
        levels=[("nature/bramble_patch", 3), ("body/stampede", 5), ("nature/taproot", 7), ("lightning/skybolt", 8, 2), ("lightning/static_pulse", 9, 2), ("nature/puffball", 10), ("lightning/thunderhead", 12, 2)],
        late=[("body/head_on", 2), ("body/hoist", 2), ("lightning/flash_step", 2)],
        goals=[("lightning/ball_lightning", "LONG_BOLT", 10, "Shedding Bolt con almeno 5 punte", dict(stage=2)),
               ("nature/sproutlings", "ENEMIES_WEAKENED", 150, "nemici indeboliti")],
        duel=dict(display_name="punte", one_name="punta", gain_per_round=1, gain_defending=1, moves=[("signatures/velvet_rub", 2)]),
        enemies=("Cervo corrotto", ["nature/thorn_volley", "nature/bramble_patch"]),
        eyes=[[(0.390, 0.390, 0.034), (0.235, 0.370, 0.020)], [(0.320, 0.370, 0.030), (0.200, 0.360, 0.018)], [(0.325, 0.375, 0.025)]],
    ),
    "scoiattolo": dict(
        name="Scoiattolo volante",
        elements=("lightning", "air"),
        second_from=2,
        role="Si strofina contro i nemici, si carica e scatta tutto insieme",
        pitch="corre in mezzo all'orda e si riempie di scosse; Hair Trigger le scarica su chi ha più vicino.",
        zone="FIELD",
        own=dict(radius=0.45, move_speed=15.0, base_attack_kind="SPARK", base_damage=2.5, base_attack_interval=0.6, base_attack_range=4.5, base_attack_radius=0.6, base_attack_bounces=3,
                 power=3, attack_speed=5, cooldown=3, area=2, reach=2, movement=5, life=2, defense=1, magic_defense=3, growth_main_a=1, growth_main_b=5),
        gauge=dict(display_name="Pelo", unit="scossa", shown_as="SPARKS", fill="BRUSH", maximums=(25, 25, 25), seconds_each=3.0, radius=0.35),
        attack_sheet="static_spark",
        stages=[
            dict(name="Scossetto", face=(22, 76, 118, 104), size=0.9, saddle=(0.50, 0.50), behavior="ZIGZAG", carries=False,
                 parts=[("TAIL", 0), ("CLAWS", 0)], signatures=[("signatures/hair_trigger", "Hair Trigger")]),
            dict(name="Planello", face=(30, 34, 110, 100), size=1.9, saddle=(0.48, 0.52), behavior="ZIGZAG",
                 parts=[("TAIL", 0), ("CLAWS", 0), ("WINGS", 1)], signatures=[("signatures/updraft_glide", "Updraft Glide")],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_FILLED", evolution_count=10, fallback_level=6)),
            dict(name="Cumulone", face=(20, 100, 106, 96), size=2.5, saddle=(0.44, 0.60), behavior="ZIGZAG", floats=True,
                 parts=[("TAIL", 0), ("CLAWS", 0), ("WINGS", 1)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="TECHNIQUE_STRIKES", evolution_count=300, feat_technique="signatures/updraft_glide", fallback_level=12)),
        ],
        start=["body/tail_sweep", "lightning/static_pulse", "lightning/skybolt", "lightning/flash_step"],
        levels=[("lightning/ball_lightning", 3), ("lightning/live_wire", 5), ("air/slipstream", 7, 2), ("body/hit_and_run", 8), ("lightning/thunderhead", 12, 2)],
        late=[("air/crosswind", 2), ("air/downdraft", 3)],
        goals=[("lightning/forked_lightning", "GAUGE_FILLED", 20, "pelo pieno"),
               ("air/dust_devil", "ENEMIES_CONFUSED", 150, "nemici confusi", dict(stage=2)),
               ("air/second_wind", "GLIDED", 500, "nemici sorvolati", dict(stage=3))],
        duel=dict(display_name="pelo", gain_acting=1, gain_defending=1, moves=[("signatures/updraft_glide", 1)]),
        enemies=("Scoiattolo corrotto", ["lightning/skybolt", "lightning/flash_step"]),
        eyes=[[(0.300, 0.490, 0.030), (0.150, 0.490, 0.018)], [(0.320, 0.330, 0.040), (0.190, 0.315, 0.022)], [(0.280, 0.585, 0.022)]],
    ),
    "clamidosauro": dict(
        name="Clamidosauro",
        elements=("air", "fire"),
        second_from=3,
        role="A collare chiuso corre. A collare aperto si ferma e respinge tutti",
        pitch="corre lungo il bordo; quando apre il collare si pianta, e soffia via chiunque arrivi da quella parte.",
        zone="PERIMETER",
        own=dict(radius=0.5, move_speed=12.0, base_attack_kind="CONE", base_damage=4.0, base_attack_interval=1.0, base_attack_range=4.2, base_attack_angle_degrees=36.0,
                 power=3, attack_speed=3, cooldown=3, area=5, reach=2, movement=5, life=2, defense=2, magic_defense=1, growth_main_a=3, growth_main_b=5),
        gauge=dict(display_name="Collare", unit="apertura", fill="FRILL", maximums=(1, 1, 1), seconds_each=6.0, hold_seconds=5.0, radius=4.0, crowd=8, open_wider=3.0, open_push=1.3, facing_count=5),
        attack_sheet="frill_gust",
        stages=[
            dict(name="Collarino", face=(94, 4, 158, 150), size=1.1, saddle=(0.46, 0.62), behavior="PATROL_EDGE", flipped=True,
                 parts=[("TAIL", 0)], signatures=[("signatures/frill_fright", "Frill Fright")]),
            dict(name="Sventolo", face=(8, 14, 176, 166), size=1.9, saddle=(0.56, 0.68), behavior="PATROL_EDGE",
                 parts=[("TAIL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="ENEMIES_TERRIFIED", evolution_count=50, fallback_level=6)),
            dict(name="Solecorsa", face=(8, 10, 176, 166), size=2.7, saddle=(0.60, 0.68), behavior="PATROL_EDGE",
                 parts=[("TAIL", 0), ("CLAWS", 0), ("SHELL", 0)], signatures=[("signatures/corona_dash", "Corona Dash")],
                 when=dict(evolution="FEAT", evolution_feat="FRILL_SECONDS", evolution_count=60, fallback_level=12)),
        ],
        start=["body/whiplash", "air/headwind", "air/sirocco", "air/wind_shear"],
        levels=[("air/slipstream", 3), ("air/dust_devil", 9), ("fire/hot_breath", 12, 3), ("body/battering_ram", 13, 3), ("fire/fan_the_flames", 14, 3), ("fire/backdraft", 15, 3), ("body/tail_sweep", 16, 3)],
        late=[("fire/flare", 3), ("body/rend", 3)],
        goals=[("air/downdraft", "ENEMIES_TERRIFIED", 150, "nemici spaventati"),
               ("fire/wildfire", "RING_BURNED", 150, "nemici accesi con Corona Dash", dict(stage=3))],
        duel=dict(display_name="collare", one_name="collare aperto", none_text="collare chiuso", maximum=1, move_damage_per_notch=0.4, gain_struck=1, shuts_after=1, holds_help=True, moves=[("signatures/frill_fright", 1)]),
        enemies=("Clamidosauro corrotto", ["air/headwind", "body/whiplash"]),
        eyes=[[(0.640, 0.195, 0.045)], [(0.380, 0.330, 0.045), (0.225, 0.340, 0.022)], [(0.375, 0.360, 0.020)]],
    ),
    "elefante": dict(
        name="Elefante d’argilla",
        elements=("earth", "water"),
        second_from=3,
        role="Si ricorda cosa hanno fatto i compagni, e lo rifà a modo suo",
        pitch="ogni mossa di un compagno gli lascia un'impronta: poi passa quello stato a tutto un gruppo, e colpisce dove avete già colpito.",
        zone="PERIMETER",
        own=dict(radius=0.6, move_speed=3.5, base_attack_kind="LOB", base_damage=4.0, base_attack_interval=1.9, base_attack_range=10.5, base_attack_radius=1.3, base_attack_flight=0.7, base_attack_height=3.4,
                 replant_interval=7.0,
                 power=2, attack_speed=2, cooldown=4, area=4, reach=4, movement=1, life=5, defense=3, magic_defense=2, growth_main_a=3, growth_main_b=6),
        gauge=dict(display_name="Impronte", unit="impronta", shown_as="PRINTS", fill="PRINTS", maximums=(2, 3, 5), hold_seconds=12.0),
        attack_sheet="mud_splat",
        stages=[
            dict(name="Impastino", face=(28, 26, 136, 120), size=1.2, saddle=(0.44, 0.15), behavior="PLANT",
                 parts=[("SHELL", 0), ("CLAWS", 0), ("TENTACLES", 0)], signatures=[("signatures/clay_cast", "Clay Cast")]),
            dict(name="Mastargilla", face=(8, 4, 184, 144), size=2.4, saddle=(0.72, 0.25), behavior="PLANT",
                 parts=[("SHELL", 0), ("CLAWS", 0), ("TENTACLES", 0), ("HORNS", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="PRINTS_TAKEN", evolution_count=20, fallback_level=6)),
            dict(name="Elefonte", face=(30, 52, 140, 112), size=3.0, saddle=(0.68, 0.32), behavior="PLANT", floats=True,
                 parts=[("SHELL", 0), ("CLAWS", 0), ("TENTACLES", 0), ("HORNS", 0), ("EYES", 1)], signatures=[("signatures/memory_lane", "Memory Lane")],
                 when=dict(evolution="FEAT", evolution_feat="TECHNIQUE_STRIKES", evolution_count=200, feat_technique="signatures/clay_cast", fallback_level=12)),
        ],
        start=["earth/ground_pound", "earth/tremor", "earth/rampart"],
        levels=[("earth/mud_pack", 5), ("earth/boulder_toss", 7, 2), ("body/bodyguard", 8, 2), ("earth/upheaval", 9, 2), ("body/stampede", 10, 2), ("water/sea_spray", 13, 3), ("water/bubble_guard", 14, 3),
                ("water/rogue_wave", 15, 3), ("water/ripple", 16, 3), ("water/hot_spring", 17, 3), ("water/flash_flood", 18, 3)],
        late=[("body/grapple", 2), ("body/head_on", 2), ("body/hoist", 2), ("water/water_jet", 3), ("water/downpour", 3), ("body/evil_eye", 3)],
        goals=[("water/ebb_tide", "MEMORIES", 100, "nemici presi con Memory Lane", dict(stage=3)),
               ("water/flotsam", "LONG_MEMORY", 5, "Memory Lane con almeno 4 impronte", dict(stage=3)),
               ("body/tangle", "ENEMIES_SLOWED", 150, "nemici rallentati", dict(stage=3))],
        duel=dict(display_name="impronte", one_name="impronta", gain_mate_moves=1, gain_defending=1, moves=[]),
        enemies=("Elefante corrotto", ["earth/boulder_toss", "earth/tremor"]),
        eyes=[[(0.460, 0.340, 0.034), (0.285, 0.315, 0.030)], [(0.448, 0.218, 0.024)], [(0.463, 0.340, 0.018), (0.367, 0.273, 0.028)]],
    ),
    "pescepalla": dict(
        name="Pesce palla",
        elements=("water", "fire"),
        second_from=2,
        role="Più ha paura, più si gonfia. Poi lascia andare tutto e rimbalza",
        pitch="punge chi gli sta attorno e si gonfia quando vi colpiscono; Hot Air lo fa schizzare via da un nemico all'altro.",
        zone="FIELD",
        own=dict(radius=0.5, move_speed=8.0, base_attack_kind="GROUND_SLAM", base_damage=5.0, base_attack_interval=1.6, base_attack_range=1.7,
                 walk_stop_distance=0.8,
                 power=3, attack_speed=2, cooldown=2, area=4, reach=1, movement=2, life=4, defense=4, magic_defense=3, growth_main_a=3, growth_main_b=7),
        gauge=dict(display_name="Paura", unit="grado", fill="FEAR", maximums=(5, 5, 5), seconds_each=6.0, hold_seconds=4.0, radius=8.0, base_area_bonus=0.75, weight_slow=0.12, swells=0.5, scare_each=1.0, elite_scare=2.0),
        attack_sheet="spine_burst",
        stages=[
            dict(name="Bollicino", face=(16, 70, 160, 152), size=1.0, saddle=(0.50, 0.36), behavior="WALK_TO_HORDE", floats=True,
                 parts=[("SHELL", 0)], signatures=[("signatures/puff_up", "Puff Up")]),
            dict(name="Spinampa", face=(4, 56, 156, 152), size=1.8, saddle=(0.50, 0.28), behavior="WALK_TO_HORDE", floats=True,
                 parts=[("SHELL", 0)], signatures=[("signatures/hot_air", "Hot Air")],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_FILLED", evolution_count=8, fallback_level=6)),
            dict(name="Balardente", face=(0, 104, 124, 120), size=2.8, saddle=(0.44, 0.42), behavior="WALK_TO_HORDE", floats=True,
                 parts=[("SHELL", 0), ("TAIL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="TECHNIQUE_STRIKES", evolution_count=200, feat_technique="signatures/hot_air", fallback_level=12)),
        ],
        start=["water/water_jet", "water/sea_spray", "water/ripple", "water/bubble_guard"],
        levels=[("fire/powder_keg", 7, 2), ("water/hot_spring", 9, 2), ("fire/lava_flow", 13, 3), ("water/rogue_wave", 14, 3), ("water/downpour", 15, 3)],
        late=[("fire/hot_breath", 2), ("fire/fan_the_flames", 2), ("fire/flare", 3), ("body/tail_sweep", 3)],
        goals=[("fire/backdraft", "GAUGE_SPENT_FULL", 5, "Hot Air con la paura al massimo", dict(stage=3))],
        duel=dict(display_name="paura", gain_anyone_struck=1, gain_defending=2, moves=[("signatures/puff_up", 5)]),
        enemies=("Pesce palla corrotto", ["water/ripple", "water/water_jet"]),
        eyes=[[(0.395, 0.570, 0.070), (0.130, 0.515, 0.040)], [(0.165, 0.490, 0.032)], [(0.128, 0.648, 0.024), (0.035, 0.652, 0.012)]],
    ),
    "upupa": dict(
        name="Upupa",
        elements=("fire", "nature"),
        second_from=3,
        role="Chi muore bruciando lascia cenere. Con quella ferisce o cura, scegli tu",
        pitch="sta accanto al domatore; riaccende la cenere dei nemici caduti, o la fa fiorire per curarvi.",
        zone="AROUND",
        own=dict(radius=0.45, move_speed=8.0, base_attack_kind="EMBER", base_damage=3.5, base_attack_interval=1.1, base_attack_range=6.0, base_attack_radius=0.9, base_attack_flight=0.24, base_attack_height=0.5,
                 guard_distance=2.2, hop_seconds=0.28, hop_pause=0.35, hop_slack=1.0,
                 power=3, attack_speed=3, cooldown=4, area=4, reach=3, movement=2, life=2, defense=1, magic_defense=4, growth_main_a=3, growth_main_b=2),
        gauge=dict(display_name="Cenere", unit="mucchietto", fill="ASH", maximums=(5, 8, 12), hold_seconds=15.0),
        attack_sheet="ember_pop",
        stages=[
            dict(name="Upupilla", face=(24, 14, 156, 156), size=1.0, saddle=(0.66, 0.66), behavior="HOP_BESIDE", carries=False,
                 parts=[("BEAK", 0)], signatures=[("signatures/rekindle", "Rekindle")]),
            dict(name="Upupira", face=(44, 2, 140, 166), size=1.8, saddle=(0.68, 0.66), behavior="HOP_BESIDE",
                 parts=[("BEAK", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="ASH_LEFT", evolution_count=60, fallback_level=6)),
            dict(name="Florupupa", face=(44, 4, 148, 150), size=2.5, saddle=(0.54, 0.68), behavior="GUARD",
                 parts=[("BEAK", 0), ("WINGS", 1)], signatures=[("signatures/full_bloom", "Full Bloom")],
                 when=dict(evolution="FEAT", evolution_feat="TECHNIQUE_STRIKES", evolution_count=200, feat_technique="signatures/rekindle", fallback_level=12)),
        ],
        start=["body/pinpoint", "fire/flare", "fire/flame_lance"],
        levels=[("fire/fan_the_flames", 8, 2), ("nature/thorn_volley", 13, 3)],
        late=[("fire/wildfire", 2), ("fire/pass_the_torch", 2), ("body/wing_buffet", 3), ("nature/honeypot", 3), ("nature/nectar_theft", 3)],
        goals=[("nature/spore_burst", "BLOOMS_PICKED", 60, "fiori colti", dict(stage=3))],
        duel=dict(display_name="cenere", gain_burning=1, squad_element="fire", gain_element_moves=1, moves=[]),
        enemies=("Upupa corrotta", ["fire/flame_lance", "fire/flare"]),
        eyes=[[(0.445, 0.425, 0.036)], [(0.450, 0.470, 0.030)], [(0.438, 0.355, 0.022)]],
    ),
    "formica": dict(
        name="Formica corazzata",
        elements=("nature", "earth"),
        second_from=2,
        role="Sceglie una preda, e tutta la squadra ci va addosso",
        pitch="morde un nemico solo; i compagni lo attaccano per primo, e più lo colpiscono più la sua stretta finale fa male.",
        zone="FIELD",
        own=dict(radius=0.5, move_speed=12.0, base_attack_kind="GULP", base_damage=7.0, base_attack_interval=0.95, base_attack_range=2.0, base_attack_radius=0.5,
                 walk_stop_distance=1.0,
                 power=4, attack_speed=3, cooldown=2, area=1, reach=1, movement=4, life=4, defense=5, magic_defense=3, growth_main_a=0, growth_main_b=7),
        gauge=dict(display_name="Odore", unit="punto", fill="SCENT", maximums=(10, 10, 10), hold_seconds=5.0, radius=7.0, reach=5.0),
        attack_sheet="pincer_snap",
        stages=[
            dict(name="Mollica", face=(2, 72, 142, 146), size=1.0, saddle=(0.70, 0.53), behavior="STALK",
                 parts=[("BITE", 0), ("SHELL", 0)], signatures=[("signatures/follow_the_leader", "Follow the Leader")]),
            dict(name="Formaglia", face=(2, 72, 164, 166), size=1.9, saddle=(0.66, 0.58), behavior="STALK",
                 parts=[("BITE", 0), ("SHELL", 1)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="PREY_FELLED", evolution_count=15, fallback_level=6)),
            dict(name="Formidabile", face=(2, 6, 194, 182), size=2.8, saddle=(0.70, 0.66), behavior="STALK",
                 parts=[("BITE", 1), ("SHELL", 1)], signatures=[("signatures/crunch_time", "Crunch Time")],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_FILLED", evolution_count=10, fallback_level=12)),
        ],
        start=["body/chomp", "nature/fairy_ring", "nature/flytrap", "nature/honeypot"],
        levels=[("nature/puffball", 3), ("body/feast", 5), ("nature/nectar_theft", 7, 2), ("earth/rampart", 8, 2), ("earth/upheaval", 9, 2), ("earth/mud_pack", 10, 2), ("earth/tremor", 11, 2), ("earth/sinkhole", 13, 2), ("earth/crystal_shower", 14, 2)],
        late=[("body/latch_on", 2), ("body/bodyguard", 2), ("earth/boulder_toss", 2)],
        goals=[("body/backlash", "ELITE_HITS", 8, "colpi presi dagli élite", dict(stage=2)),
               ("nature/sproutlings", "RALLIES", 10, "Follow the Leader")],
        duel=dict(display_name="odore", gain_mate_hits=1, gain_mate_bases=1, gain_defending=1, moves=[]),
        enemies=("Formica corrotta", ["body/chomp", "nature/flytrap"]),
        eyes=[[(0.350, 0.630, 0.042), (0.122, 0.625, 0.028)], [(0.470, 0.665, 0.034)], [(0.452, 0.392, 0.026)]],
    ),
    "cuculo": dict(
        name="Cuculo",
        elements=("corruption", "air"),
        second_from=3,
        role="I nemici lo prendono per un pulcino e si fermano a imboccarlo",
        pitch="chi gli passa vicino si ferma e non attacca più; da grande li butta fuori dal nido, addosso agli altri.",
        zone="FIELD",
        own=dict(radius=0.5, move_speed=7.0, base_attack_kind="CONE", base_damage=3.0, base_attack_interval=1.3, base_attack_range=2.4, base_attack_angle_degrees=80.0,
                 walk_stop_distance=0.8,
                 power=2, attack_speed=1, cooldown=3, area=3, reach=1, movement=2, life=5, defense=2, magic_defense=2, growth_main_a=6, growth_main_b=3),
        gauge=dict(display_name="Ingannati", unit="ingannato", fill="NEST", maximums=(3, 5, 8), hold_seconds=4.0, seconds_each=8.0, radius=2.0, elite_seconds=1.5),
        attack_sheet="maw_snap",
        stages=[
            dict(name="Boccucù", face=(0, 4, 168, 150), size=1.1, saddle=(0.68, 0.43), behavior="WALK_TO_HORDE",
                 parts=[("VOICE", 0)], signatures=[("signatures/big_mouth", "Big Mouth")]),
            dict(name="Scroccucù", face=(0, 30, 142, 126), size=1.8, saddle=(0.52, 0.50), behavior="WALK_TO_HORDE",
                 parts=[("VOICE", 0), ("WINGS", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="FOOLED", evolution_count=60, fallback_level=6)),
            dict(name="Falcucù", face=(4, 74, 150, 118), size=2.7, saddle=(0.56, 0.52), behavior="WALK_TO_HORDE", floats=True,
                 parts=[("VOICE", 0), ("WINGS", 1)], signatures=[("signatures/empty_nest", "Empty Nest")],
                 when=dict(evolution="FEAT", evolution_feat="FOOLED_LOUD", evolution_count=200, fallback_level=12)),
        ],
        start=["body/shriek", "corruption/miasma", "corruption/wither", "corruption/bloodlust"],
        levels=[("corruption/scapegoat", 4), ("air/sirocco", 13, 3), ("air/wind_shear", 14, 3)],
        late=[("body/wing_buffet", 2), ("air/headwind", 3), ("air/slipstream", 3), ("body/feather_dart", 3)],
        goals=[("corruption/contagion", "FOOLED", 100, "nemici ingannati")],
        duel=dict(display_name="inganno", gain_others_attacked=1, gain_defending=1, moves=[("signatures/big_mouth", 2)]),
        enemies=("Cuculo corrotto", ["corruption/miasma", "corruption/contagion"]),
        eyes=[[(0.422, 0.155, 0.038)], [(0.250, 0.205, 0.030)], [(0.302, 0.378, 0.026)]],
    ),
    "martin": dict(
        name="Martin pescatore",
        elements=("air", "metal"),
        second_from=3,
        role="Cerca il banco più fitto di nemici, e ci si tuffa",
        pitch="un cerchio d'acqua a terra mostra il banco: più nemici ci sono dentro, più i suoi colpi fanno male.",
        zone="PERIMETER",
        own=dict(radius=0.5, move_speed=16.0, base_attack_kind="JET", base_damage=7.0, base_attack_interval=1.9, base_attack_range=11.0, base_attack_width=0.7,
                 replant_interval=6.0,
                 power=4, attack_speed=2, cooldown=2, area=2, reach=4, movement=4, life=2, defense=1, magic_defense=1, growth_main_a=0, growth_main_b=4),
        gauge=dict(display_name="Banco", unit="nemico", fill="SHOAL", maximums=(20, 20, 20), crowd=5, radii=(2.0, 2.5, 3.0), reach=14.0, elite_worth=5, crowd_damage=0.03, crowd_damage_most=0.6),
        attack_sheet="air_lance",
        stages=[
            dict(name="Aghetto", face=(92, 0, 160, 118), size=1.3, saddle=(0.68, 0.62), behavior="PLANT",
                 parts=[("BEAK", 0), ("VOICE", 0)], signatures=[("signatures/deep_dive", "Deep Dive")]),
            dict(name="Tuffardo", face=(36, 78, 132, 98), size=1.9, saddle=(0.60, 0.70), behavior="PLANT", floats=True,
                 parts=[("BEAK", 0), ("VOICE", 0), ("WINGS", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="TECHNIQUE_STRIKES", evolution_count=80, feat_technique="signatures/deep_dive", fallback_level=6)),
            dict(name="Specchiardo", face=(56, 0, 136, 104), size=2.6, saddle=(0.60, 0.45), behavior="PLANT",
                 parts=[("BEAK", 0), ("VOICE", 0), ("WINGS", 1)], signatures=[("signatures/hall_of_mirrors", "Hall of Mirrors")],
                 when=dict(evolution="FEAT", evolution_feat="SHOALS_HIT", evolution_count=10, fallback_level=12)),
        ],
        start=["body/pinpoint", "air/wind_shear", "air/needlestorm"],
        levels=[("body/shriek", 4), ("body/hit_and_run", 8, 2), ("metal/caltrops", 13, 3), ("metal/whetstone", 14, 3)],
        late=[("body/feather_dart", 2), ("air/slipstream", 2), ("metal/can_opener", 3), ("metal/bayonet_charge", 3)],
        goals=[("metal/coup_de_grace", "SHOAL_CAUGHT", 150, "nemici presi nel banco", {"stage": 3})],
        duel=dict(display_name="pazienza", gain_resting=2, gain_defending=1, moves=[]),
        enemies=("Martin pescatore corrotto", ["air/wind_shear", "metal/bayonet_charge"]),
        eyes=[[(0.612, 0.170, 0.040)], [(0.404, 0.447, 0.030)], [(0.416, 0.172, 0.022)]],
    ),
    "istrice": dict(
        name="Istrice",
        elements=("metal", "lightning"),
        second_from=3,
        role="Pianta aculei nei nemici, e poi li usa per chiamare il fulmine",
        pitch="chi ha un aculeo addosso punge quelli che gli stanno attaccati; da grande una saetta cade su tutti quelli che ne hanno.",
        zone="PERIMETER",
        own=dict(radius=0.55, move_speed=6.0, base_attack_kind="PROJECTILE", base_damage=5.0, base_attack_interval=1.35, side_check_interval=1.5,
                 power=3, attack_speed=3, cooldown=2, area=2, reach=3, movement=1, life=3, defense=4, magic_defense=1, growth_main_a=7, growth_main_b=0),
        gauge=dict(display_name="Aculei", unit="aculeo", fill="QUILLS", maximums=(30, 30, 30), counts_only=True, radius=1.0, seconds_each=2.0, hold_seconds=3.0, weight_damage=0.1, per_enemy=5, per_elite=10),
        attack_sheet="steel_quill",
        stages=[
            dict(name="Arruffino", face=(0, 74, 152, 118), size=1.3, saddle=(0.52, 0.38), behavior="PATROL_EDGE",
                 parts=[("SHELL", 0)], signatures=[("signatures/pins_and_needles", "Pins and Needles")]),
            dict(name="Spillone", face=(28, 92, 124, 100), size=1.9, saddle=(0.46, 0.46), behavior="PATROL_EDGE",
                 parts=[("SHELL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="QUILLS_PLANTED", evolution_count=60, fallback_level=6)),
            dict(name="Saettistrice", face=(22, 104, 128, 98), size=2.6, saddle=(0.50, 0.48), behavior="PATROL_EDGE",
                 parts=[("SHELL", 0)], signatures=[("signatures/bolt_from_the_blue", "Bolt from the Blue")],
                 when=dict(evolution="FEAT", evolution_feat="PINCUSHIONS", evolution_count=20, fallback_level=12)),
        ],
        start=["metal/hedgehog", "metal/caltrops"],
        levels=[("metal/shrapnel", 8, 2), ("lightning/thunderhead", 13, 3), ("lightning/overclock", 14, 3)],
        late=[("metal/railshot", 2), ("metal/bayonet_charge", 2), ("lightning/static_pulse", 3), ("lightning/skybolt", 3), ("lightning/forked_lightning", 3)],
        goals=[("lightning/live_wire", "QUILLS_PLANTED", 120, "aculei piantati", {"stage": 3})],
        duel=dict(display_name="aculei", one_name="aculeo", gain_struck=1, gain_defending=1, moves=[("signatures/pins_and_needles", 2)]),
        enemies=("Istrice corrotto", ["metal/railshot", "lightning/skybolt"]),
        eyes=[[(0.222, 0.650, 0.040)], [(0.288, 0.635, 0.032)], [(0.300, 0.637, 0.030), (0.174, 0.645, 0.020)]],
    ),
    "lucciola": dict(
        name="Lucciola",
        elements=("lightning", "corruption"),
        second_from=3,
        role="Si accende e si spegne. Con la luce acceca, col buio caccia",
        pitch="la luce cambia ogni 4 secondi: Spotlight va meglio accesa, Lights Out va meglio spenta.",
        zone="AROUND",
        own=dict(radius=0.45, move_speed=8.0, base_attack_kind="FLASH", base_damage=3.5, base_attack_interval=1.0, base_attack_range=6.0, base_attack_radius=1.1,
                 guard_distance=2.2, orbit_radius=2.4, hop_seconds=0.28, hop_pause=0.35, hop_slack=1.0, ardor_glow_size=0.85, ardor_glow_strength=0.9,
                 power=2, attack_speed=3, cooldown=4, area=3, reach=3, movement=2, life=1, defense=1, magic_defense=3, growth_main_a=2, growth_main_b=1),
        gauge=dict(display_name="Luce", unit="luce", fill="BLINK", maximums=(1, 1, 1), seconds_each=4.0, starts_full=True, on_text="accesa", off_text="spenta"),
        attack_sheet="lamp_spark",
        stages=[
            dict(name="Lumicino", face=(0, 88, 126, 118), size=1.1, saddle=(0.58, 0.34), behavior="HOP_BESIDE", glow=(0.80, 0.64),
                 parts=[("EYES", 0)], signatures=[("signatures/spotlight", "Spotlight")]),
            dict(name="Lampetta", face=(6, 92, 112, 116), size=1.7, saddle=(0.40, 0.52), behavior="ORBIT", floats=True, glow=(0.80, 0.68),
                 parts=[("EYES", 0), ("WINGS", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="DAZZLED_LIT", evolution_count=60, fallback_level=6)),
            dict(name="Malaluce", face=(36, 4, 112, 122), size=2.6, saddle=(0.52, 0.38), behavior="ORBIT", floats=True, glow=(0.67, 0.80),
                 parts=[("EYES", 1), ("WINGS", 0), ("CLAWS", 0)], signatures=[("signatures/lights_out", "Lights Out")],
                 when=dict(evolution="FEAT", evolution_feat="DAZZLED", evolution_count=200, fallback_level=12)),
        ],
        start=["lightning/ball_lightning", "lightning/quick_charge"],
        levels=[("lightning/jump_start", 5), ("lightning/overclock", 8, 2), ("corruption/contagion", 13, 3), ("corruption/scapegoat", 14, 3)],
        late=[("lightning/flash_step", 2), ("body/flurry", 3), ("body/evil_eye", 3), ("body/eye_beam", 3)],
        goals=[("corruption/shadow_brood", "DAZZLED", 120, "nemici abbagliati", {"stage": 3})],
        duel=dict(display_name="luce", maximum=1, starts_full=True, flips=True, full_text="accesa", none_text="spenta", moves=[]),
        enemies=("Lucciola corrotta", ["lightning/ball_lightning", "corruption/contagion"]),
        eyes=[[(0.270, 0.628, 0.052), (0.052, 0.592, 0.028)], [(0.248, 0.690, 0.046), (0.068, 0.655, 0.024)], [(0.346, 0.356, 0.036), (0.595, 0.848, 0.060), (0.215, 0.352, 0.022)]],
    ),
    "ghepardo": dict(
        name="Ghepardo",
        elements=("fire", "lightning"),
        second_from=2,
        role="Corre finché ha fiato, poi si ferma. E da sfinito esplode",
        pitch="morde il nemico più vicino e corre già verso il prossimo; finito il fiato ansima, e per un po' non attacca.",
        zone="FIELD",
        own=dict(radius=0.5, move_speed=13.0, base_attack_kind="PASSING", base_damage=2.6, base_attack_interval=0.5, base_attack_range=1.3, base_attack_radius=0.6,
                 ardor_glow_size=0.62, ardor_glow_strength=0.85,
                 power=4, attack_speed=5, cooldown=2, area=1, reach=1, movement=5, life=3, defense=2, magic_defense=2, growth_main_a=1, growth_main_b=0),
        gauge=dict(display_name="Fiato", unit="fiato", fill="BREATH", maximums=(8, 11, 14), starts_full=True, seconds_each=1.0, hold_seconds=4.0, rest_speed=2.0),
        attack_sheet="hot_heel",
        stages=[
            dict(name="Micciolo", face=(8, 0, 136, 168), size=1.2, saddle=(0.54, 0.61), behavior="SPRINT", glow=(0.35, 0.18),
                 parts=[("CLAWS", 0), ("TAIL", 0)], signatures=[("signatures/hot_pursuit", "Hot Pursuit")]),
            dict(name="Scattardo", face=(0, 136, 98, 78), size=2.2, saddle=(0.50, 0.67), behavior="SPRINT", glow=(0.21, 0.63),
                 parts=[("CLAWS", 0), ("TAIL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="BREATHLESS", evolution_count=12, fallback_level=6)),
            dict(name="Sciabolampo", face=(0, 50, 126, 128), size=2.6, saddle=(0.55, 0.49), behavior="SPRINT", glow=(0.42, 0.32),
                 parts=[("CLAWS", 0), ("TAIL", 1), ("BITE", 1)], signatures=[("signatures/burnout", "Burnout")],
                 when=dict(evolution="FEAT", evolution_feat="CHASE_KILLS", evolution_count=40, fallback_level=12)),
        ],
        start=["body/whiplash", "fire/blaze_trail", "fire/flare"],
        levels=[("fire/fan_the_flames", 4), ("fire/wildfire", 5), ("body/hit_and_run", 8, 2)],
        late=[("lightning/flash_step", 2), ("lightning/quick_charge", 2), ("lightning/jump_start", 2), ("body/chomp", 3), ("body/feast", 3), ("lightning/skybolt", 3)],
        goals=[("lightning/live_wire", "BURNED_OUT", 100, "nemici presi con Burnout", {"stage": 3})],
        duel=dict(display_name="fiato", starts_full=True, gain_unspent=2, moves=[("signatures/burnout", 4)]),
        enemies=("Ghepardo corrotto", ["fire/blaze_trail", "lightning/skybolt"]),
        eyes=[[(0.265, 0.510, 0.046), (0.098, 0.490, 0.028)], [(0.135, 0.752, 0.028), (0.034, 0.740, 0.016)], [(0.146, 0.436, 0.030), (0.036, 0.425, 0.018)]],
    ),
    "rana": dict(
        name="Rana che medita",
        elements=("water", "air"),
        second_from=3,
        role="Più a lungo nessuno ti ferisce, più diventa forte e ricarica gli altri",
        pitch="la calma cresce da sola e si dimezza quando ti feriscono; al massimo, le mosse degli altri tornano subito pronte.",
        zone="AROUND",
        own=dict(radius=0.55, move_speed=8.0, base_attack_kind="GROUND_SLAM", base_damage=4.5, base_attack_interval=3.0, base_attack_range=2.5, base_attack_push=1.0,
                 guard_distance=1.9, hop_seconds=0.3, hop_pause=0.5, hop_slack=1.8, leap_speed=10.0, leap_height=1.1,
                 power=2, attack_speed=1, cooldown=5, area=4, reach=2, movement=1, life=3, defense=2, magic_defense=3, growth_main_a=8, growth_main_b=2),
        gauge=dict(display_name="Calma", unit="calma", fill="CALM", maximums=(5, 5, 5), seconds_each=8.0, base_area_bonus=0.6),
        attack_sheet="calm_ring",
        stages=[
            dict(name="Girinello", face=(0, 102, 190, 142), size=1.2, saddle=(0.50, 0.47), behavior="HOP_BESIDE",
                 parts=[], signatures=[("signatures/deep_breath", "Deep Breath")]),
            dict(name="Ranasana", face=(24, 22, 124, 116), size=1.8, saddle=(0.58, 0.44), behavior="SIT_BESIDE",
                 parts=[], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_FILLED", evolution_count=3, fallback_level=6)),
            dict(name="Levirana", face=(70, 34, 116, 88), size=2.7, saddle=(0.67, 0.28), behavior="SIT_BESIDE", floats=True,
                 parts=[], signatures=[("signatures/eye_of_the_storm", "Eye of the Storm")],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_FULL_SECONDS", evolution_count=60, fallback_level=12)),
        ],
        start=["water/sea_spray", "water/ripple"],
        levels=[("water/flash_flood", 4), ("water/flotsam", 8, 2), ("water/downpour", 13, 3), ("air/downdraft", 14, 3), ("air/crosswind", 15, 3), ("water/ebb_tide", 16, 3)],
        late=[("water/bubble_guard", 2), ("water/hot_spring", 2), ("water/rogue_wave", 3), ("air/headwind", 3), ("air/dust_devil", 3)],
        goals=[("air/second_wind", "DEEP_CALM", 5, "Deep Breath con la calma al massimo", {"stage": 3})],
        duel=dict(display_name="calma", starts_with=2, gain_tamer_safe=2, halves_tamer_struck=True, moves=[]),
        enemies=("Rana corrotta", ["water/sea_spray", "air/headwind"]),
        eyes=[[(0.345, 0.700, 0.070), (0.058, 0.670, 0.045)], [(0.370, 0.325, 0.055), (0.152, 0.300, 0.034)], [(0.545, 0.276, 0.030), (0.362, 0.246, 0.016), (0.423, 0.236, 0.022)]],
    ),
    "gipeto": dict(
        name="Gipeto",
        elements=("corruption", "earth"),
        second_from=3,
        role="Si porta addosso un osso per ogni élite battuto, fino al boss",
        pitch="ogni osso lo rende più forte, e resta fino alla fine; da grande le ossa diventano scudi per la squadra.",
        zone="PERIMETER",
        own=dict(radius=0.55, move_speed=9.0, base_attack_kind="BONE", base_damage=11.0, base_attack_interval=2.6, base_attack_range=12.0, base_attack_radius=1.0, base_attack_height=2.6,
                 base_attack_flight=0.45, side_check_interval=1.5,
                 power=4, attack_speed=2, cooldown=2, area=1, reach=4, movement=3, life=3, defense=3, magic_defense=2, growth_main_a=7, growth_main_b=0),
        gauge=dict(display_name="Trofei", unit="trofeo", fill="TROPHIES", maximums=(5, 5, 5), starts_with=1, guard_each=0.05, marked_worth=2),
        attack_sheet="bone_crack",
        stages=[
            dict(name="Ossicino", face=(16, 0, 138, 120), size=1.2, saddle=(0.60, 0.46), behavior="PATROL_EDGE",
                 parts=[("BEAK", 0), ("CLAWS", 0)], signatures=[("signatures/bone_to_pick", "Bone to Pick")]),
            dict(name="Collarosso", face=(18, 0, 108, 94), size=2.1, saddle=(0.60, 0.28), behavior="PATROL_EDGE",
                 parts=[("BEAK", 0), ("CLAWS", 0), ("WINGS", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="TROPHIES_HELD", evolution_count=2, fallback_level=6)),
            dict(name="Avvoltosso", face=(0, 26, 130, 88), size=2.7, saddle=(0.48, 0.38), behavior="PATROL_EDGE",
                 parts=[("BEAK", 1), ("CLAWS", 0), ("WINGS", 0)], signatures=[("signatures/bare_bones", "Bare Bones")],
                 when=dict(evolution="FEAT", evolution_feat="TROPHIES_HELD", evolution_count=4, fallback_level=12)),
        ],
        start=["corruption/miasma", "corruption/grave_burst", "corruption/wither", "corruption/blight"],
        levels=[("corruption/bloodletting", 5)],
        late=[("body/wing_buffet", 2), ("body/pinpoint", 3), ("earth/boulder_toss", 3), ("earth/ground_pound", 3)],
        goals=[("earth/crystal_shower", "TROPHIES_HELD", 5, "trofei addosso", {"stage": 3})],
        duel=dict(display_name="trofei", one_name="trofeo", starts_with=3, gain_boss_down=1, moves=[]),
        enemies=("Gipeto corrotto", ["corruption/miasma", "earth/boulder_toss"]),
        eyes=[[(0.380, 0.240, 0.052)], [(0.270, 0.142, 0.024)], [(0.238, 0.287, 0.024)]],
    ),
    "bruco": dict(
        name="Bruco di ferro",
        elements=("nature", "metal"),
        second_from=2,
        role="Chiude i nemici nei bozzoli, e poi ne fa uscire farfalle di metallo",
        pitch="qualche filo di seta e il nemico resta chiuso, fermo; da grande apre tutti i bozzoli in un colpo solo.",
        zone="FIELD",
        own=dict(radius=0.5, move_speed=6.0, base_attack_kind="THREAD", base_damage=3.0, base_attack_interval=0.9, base_attack_range=6.5, base_attack_radius=0.5,
                 walk_stop_distance=3.0, replant_interval=7.0,
                 power=3, attack_speed=3, cooldown=3, area=2, reach=2, movement=2, life=2, defense=3, magic_defense=2, growth_main_a=9, growth_main_b=7),
        gauge=dict(display_name="Bozzoli", unit="bozzolo", fill="COCOONS", maximums=(24, 24, 24), counts_only=True, threads=(4, 3, 3), thread_seconds=5.0, hold_seconds=6.0, elite_seconds=3.0, roll=2.0),
        attack_sheet="silk_thread",
        stages=[
            dict(name="Brucotto", face=(0, 72, 138, 150), size=1.2, saddle=(0.65, 0.46), behavior="WALK_TO_HORDE",
                 parts=[], signatures=[("signatures/all_wrapped_up", "All Wrapped Up")]),
            dict(name="Corazzolo", face=(60, 68, 118, 110), size=1.7, saddle=(0.60, 0.20), behavior="PLANT", carries=False,
                 parts=[], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="COCOONS_SPUN", evolution_count=25, fallback_level=6)),
            dict(name="Falceottero", face=(42, 66, 100, 118), size=2.7, saddle=(0.50, 0.37), behavior="WALK_TO_HORDE",
                 parts=[("CLAWS", 1), ("HORNS", 1), ("WINGS", 1)], signatures=[("signatures/cutting_edge", "Cutting Edge")],
                 when=dict(evolution="FEAT", evolution_feat="WRAPPED", evolution_count=150, fallback_level=12)),
        ],
        start=["nature/spore_burst", "nature/honeypot"],
        levels=[("nature/nectar_theft", 4), ("metal/bayonet_charge", 13, 3), ("metal/whetstone", 14, 3), ("metal/shrapnel", 15, 3)],
        late=[("metal/tripwire", 2), ("metal/ironclad", 2), ("metal/hedgehog", 2), ("body/rend", 3), ("body/hoist", 3), ("metal/can_opener", 3)],
        goals=[("metal/coup_de_grace", "BUTTERFLIES", 60, "farfalle uscite dai bozzoli", {"stage": 3})],
        duel=dict(display_name="fili", one_name="filo", gain_acting=1, gain_defending=1, moves=[("signatures/all_wrapped_up", 1)]),
        enemies=("Bruco corrotto", ["nature/spore_burst", "metal/bayonet_charge"]),
        eyes=[[(0.330, 0.575, 0.062), (0.060, 0.565, 0.034)], [(0.395, 0.412, 0.046), (0.268, 0.462, 0.020)], [(0.333, 0.547, 0.018), (0.272, 0.563, 0.016)]],
    ),
    "grillo": dict(
        name="Grillo lottatore",
        elements=("fire",),
        role="Sfida il più grosso, uno alla volta, e chi vince canta",
        pitch="sceglie un rivale e attacca solo quello; più incontri vince di fila, più è svelto e più il suo canto brucia.",
        zone="FIELD",
        own=dict(radius=0.5, move_speed=14.0, base_attack_kind="HEADER", base_damage=9.0, base_attack_interval=1.3, base_attack_range=5.0, base_attack_radius=0.6,
                 walk_stop_distance=3.0, ardor_glow_size=0.62, ardor_glow_strength=0.85,
                 power=4, attack_speed=3, cooldown=2, area=2, reach=1, movement=4, life=3, defense=3, magic_defense=2, growth_main_a=0, growth_main_b=5),
        gauge=dict(display_name="Vittorie", unit="vittoria", fill="STREAK", maximums=(5, 5, 5), seconds_each=5.0, hold_seconds=12.0, elite_seconds=30.0, elite_worth=2,
                   reach=8.0, lost_each=2, haste_each=0.06),
        attack_sheet="flying_header",
        stages=[
            dict(name="Zompino", face=(26, 92, 120, 98), size=1.1, saddle=(0.60, 0.60), behavior="DUEL", glow=(0.83, 0.42),
                 parts=[("HORNS", 0), ("CLAWS", 0)], signatures=[("signatures/ringside", "Ringside")]),
            dict(name="Tenagrillo", face=(14, 92, 104, 84), size=1.8, saddle=(0.57, 0.60), behavior="DUEL", glow=(0.81, 0.40),
                 parts=[("HORNS", 0), ("CLAWS", 0), ("BITE", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="RIVALS_BEATEN", evolution_count=8, fallback_level=6)),
            dict(name="Cantabrace", face=(18, 88, 92, 74), size=2.6, saddle=(0.43, 0.53), behavior="DUEL", glow=(0.78, 0.34),
                 parts=[("HORNS", 0), ("CLAWS", 0), ("BITE", 0), ("WINGS", 0), ("VOICE", 0)], signatures=[("signatures/face_the_music", "Face the Music")],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_FILLED", evolution_count=2, fallback_level=12)),
        ],
        start=["body/head_on", "fire/flare", "fire/wildfire"],
        levels=[("body/hit_and_run", 5), ("fire/powder_keg", 8, 2)],
        late=[("body/chomp", 2), ("body/latch_on", 2), ("body/wing_buffet", 3), ("body/shriek", 3), ("fire/fan_the_flames", 3)],
        goals=[("fire/backdraft", "ELITE_RIVALS", 10, "élite battuti come rivali", {"stage": 3})],
        duel=dict(display_name="vittorie", one_name="vittoria", starts_with=1, gain_boss_down=1, gain_attacked=1, lost_down=True, moves=[]),
        enemies=("Grillo corrotto", ["fire/flare", "body/chomp"]),
        eyes=[[(0.400, 0.565, 0.075), (0.165, 0.552, 0.040)], [(0.285, 0.490, 0.044), (0.130, 0.482, 0.028)], [(0.264, 0.470, 0.036), (0.145, 0.470, 0.020)]],
    ),
    "canocchia": dict(
        name="Canocchia",
        elements=("water",),
        role="Ogni pugno lascia una bolla, e la bolla scoppia col colore dei compagni",
        pitch="pugni velocissimi, uno alla volta; ogni bolla prende l'elemento di chi colpisce dopo, e scoppiando ferisce anche i vicini.",
        zone="FIELD",
        own=dict(radius=0.5, move_speed=8.0, base_attack_kind="JAB", base_damage=2.6, base_attack_interval=0.45, base_attack_range=2.1, base_attack_radius=0.5,
                 walk_stop_distance=1.2,
                 power=3, attack_speed=5, cooldown=2, area=2, reach=1, movement=2, life=3, defense=3, magic_defense=2, growth_main_a=9, growth_main_b=1),
        gauge=dict(display_name="Bolle", unit="bolla", fill="BUBBLES", maximums=(40, 40, 40), counts_only=True, per_enemy=3, per_elite=5, hold_seconds=5.0, radius=1.1, weight_damage=1.0),
        attack_sheet="snap_jab",
        stages=[
            dict(name="Gancetto", face=(8, 60, 112, 110), size=1.2, saddle=(0.55, 0.56), behavior="WALK_TO_HORDE",
                 parts=[("CLAWS", 0), ("EYES", 0)], signatures=[("signatures/punch_drunk", "Punch-Drunk")]),
            dict(name="Guantonda", face=(66, 0, 92, 92), size=2.0, saddle=(0.58, 0.26), behavior="WALK_TO_HORDE", carries=False,
                 parts=[("CLAWS", 0), ("EYES", 0), ("SHELL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="BUBBLES_POPPED", evolution_count=60, fallback_level=6)),
            dict(name="Pavonda", face=(46, 26, 70, 90), size=2.7, saddle=(0.44, 0.42), behavior="WALK_TO_HORDE",
                 parts=[("CLAWS", 0), ("EYES", 0), ("SHELL", 0)], signatures=[("signatures/burst_your_bubble", "Burst Your Bubble")],
                 when=dict(evolution="FEAT", evolution_feat="BUBBLES_COLORED", evolution_count=40, fallback_level=12)),
        ],
        start=["water/water_jet", "water/ripple", "body/flurry"],
        levels=[("body/evil_eye", 4), ("water/bubble_guard", 5)],
        late=[("water/sea_spray", 2), ("body/backlash", 2), ("water/flash_flood", 2), ("water/rogue_wave", 3)],
        goals=[("water/downpour", "BUBBLES_AT_ONCE", 30, "bolle scoppiate insieme", {"stage": 3})],
        duel=dict(display_name="bolle", one_name="bolla", gain_acting=1, pop_damage=9.0, moves=[("signatures/punch_drunk", 2)]),
        enemies=("Canocchia corrotta", ["water/water_jet", "body/flurry"]),
        eyes=[[(0.115, 0.300, 0.042), (0.314, 0.308, 0.044)], [(0.350, 0.070, 0.036), (0.464, 0.048, 0.034)], [(0.243, 0.172, 0.038), (0.366, 0.172, 0.040)]],
    ),
    "casuario": dict(
        name="Casuario",
        elements=("earth",),
        role="Tira fuori i sassi da terra, e li prende a calci",
        pitch="ogni sasso calciato attraversa i nemici, si ferma più in là e resta lì: lo può calciare di nuovo.",
        zone="FIELD",
        own=dict(radius=0.5, move_speed=12.0, base_attack_kind="KICK", base_damage=9.0, base_attack_interval=1.9, base_attack_range=9.0, base_attack_radius=0.8,
                 base_attack_push=1.2, walk_stop_distance=3.5,
                 power=4, attack_speed=2, cooldown=2, area=2, reach=4, movement=3, life=3, defense=2, magic_defense=1, growth_main_a=4, growth_main_b=0),
        gauge=dict(display_name="Sassi", unit="sasso", fill="STONES", maximums=(2, 4, 6), seconds_each=8.0, reach=6.0, radius=0.55),
        attack_sheet="stone_kick",
        stages=[
            dict(name="Raspino", face=(28, 0, 90, 92), size=1.2, saddle=(0.52, 0.34), behavior="KICKABOUT",
                 parts=[("CLAWS", 0)], signatures=[("signatures/break_new_ground", "Break New Ground")]),
            dict(name="Calciosauro", face=(8, 0, 92, 100), size=2.0, saddle=(0.46, 0.37), behavior="KICKABOUT",
                 parts=[("CLAWS", 0), ("TAIL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="STONES_KICKED", evolution_count=40, fallback_level=6)),
            dict(name="Elmosauro", face=(0, 44, 142, 116), size=2.6, saddle=(0.56, 0.45), behavior="KICKABOUT",
                 parts=[("CLAWS", 0), ("TAIL", 0), ("HORNS", 0), ("SHELL", 0)], signatures=[("signatures/no_stone_unturned", "No Stone Unturned")],
                 when=dict(evolution="FEAT", evolution_feat="LONG_KICK", evolution_count=10, fallback_level=12)),
        ],
        start=["earth/boulder_toss", "earth/tremor"],
        levels=[("earth/ground_pound", 5), ("earth/upheaval", 8, 2)],
        late=[("body/rend", 2), ("body/tail_sweep", 2), ("body/stampede", 2), ("body/head_on", 3), ("body/battering_ram", 3), ("earth/crystal_shower", 3)],
        goals=[("earth/rampart", "STONES_RESTING", 6, "sassi fermi in campo", {"stage": 3})],
        duel=dict(display_name="sassi", one_name="sasso", gain_per_round=1, gain_boss_down=1, moves=[("signatures/break_new_ground", 2)]),
        enemies=("Casuario corrotto", ["earth/boulder_toss", "body/tail_sweep"]),
        eyes=[[(0.325, 0.200, 0.040), (0.145, 0.182, 0.025)], [(0.250, 0.258, 0.034), (0.086, 0.245, 0.020)], [(0.264, 0.520, 0.028)]],
    ),
    "diavolo": dict(
        name="Diavolo spinoso",
        elements=("nature",),
        role="Offre una testa finta: i morsi per te li prende lei",
        pitch="chi sta per morderti morde la testa finta e si punge; finiti i morsi si affloscia, poi ricresce.",
        zone="AROUND",
        own=dict(radius=0.55, move_speed=8.0, base_attack_kind="SPINES", base_damage=4.0, base_attack_interval=1.7, base_attack_range=8.0, base_attack_radius=0.5, base_attack_hits=3,
                 guard_distance=1.6,
                 power=2, attack_speed=1, cooldown=3, area=3, reach=1, movement=1, life=5, defense=4, magic_defense=3, growth_main_a=6, growth_main_b=7),
        gauge=dict(display_name="Testa finta", unit="morso", fill="DECOY", maximums=(6, 9, 12), starts_full=True, seconds_each=3.0, elite_worth=3, weight_damage=0.8, radius=3.0),
        attack_sheet="back_spines",
        stages=[
            dict(name="Spinotto", face=(2, 104, 108, 108), size=1.1, saddle=(0.42, 0.47), behavior="GUARD",
                 parts=[("SHELL", 0)], signatures=[("signatures/thorn_in_the_side", "Thorn in the Side")]),
            dict(name="Fiorfinto", face=(18, 148, 104, 96), size=1.9, saddle=(0.55, 0.53), behavior="GUARD",
                 parts=[("SHELL", 0), ("TAIL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="HEAD_BITES", evolution_count=60, fallback_level=6)),
            dict(name="Saguardo", face=(6, 104, 108, 140), size=2.6, saddle=(0.52, 0.66), behavior="GUARD",
                 parts=[("SHELL", 0), ("TAIL", 0)], signatures=[("signatures/heads_or_tails", "Heads or Tails")],
                 when=dict(evolution="FEAT", evolution_feat="HEAD_ELITE_BITES", evolution_count=15, fallback_level=12)),
        ],
        start=["body/bodyguard", "body/backlash", "nature/bramble_patch", "nature/thorn_volley"],
        levels=[("nature/taproot", 5), ("nature/flytrap", 8, 2)],
        late=[("nature/honeypot", 2), ("body/whiplash", 2), ("body/tail_sweep", 3), ("nature/spore_burst", 3), ("nature/nectar_theft", 3)],
        goals=[("nature/sproutlings", "HEAD_BITES", 200, "morsi presi dalla testa finta", {"stage": 3})],
        duel=dict(display_name="morsi", one_name="morso", starts_full=True, gain_per_round=1, squad_element="water", gain_element_moves=5, head_cut=0.5, head_cost=2, moves=[("signatures/heads_or_tails", 5)]),
        enemies=("Diavolo corrotto", ["nature/thorn_volley", "body/tail_sweep"]),
        eyes=[[(0.270, 0.685, 0.055), (0.090, 0.655, 0.044)], [(0.284, 0.853, 0.025)], [(0.262, 0.848, 0.028), (0.163, 0.845, 0.014)]],
    ),
    "cactus": dict(
        name="Cactus",
        elements=("nature",),
        role="Lancia i figli, e loro tornano trascinandosi dietro i nemici",
        pitch="ogni figlio si aggrappa a un nemico e lo rallenta; quando lo chiama torna a casa, e se lo porta dietro.",
        zone="PERIMETER",
        own=dict(radius=0.6, move_speed=5.0, base_attack_kind="CHILD", base_damage=7.0, base_attack_interval=1.8, base_attack_range=11.0, base_attack_radius=0.6,
                 replant_interval=7.0,
                 power=2, attack_speed=2, cooldown=3, area=3, reach=4, movement=1, life=4, defense=3, magic_defense=1, growth_main_a=2, growth_main_b=3),
        gauge=dict(display_name="Figli", unit="figlio", fill="CHILDREN", maximums=(1, 2, 4), starts_full=True, counts_only=True, hold_seconds=6.0, radius=1.3, weight_damage=0.25, weight_slow=0.4),
        attack_sheet="tossed_child",
        stages=[
            dict(name="Pungotto", face=(6, 84, 130, 116), size=1.2, saddle=(0.52, 0.24), behavior="PLANT", carries=False,
                 parts=[("SHELL", 0)], signatures=[("signatures/family_ties", "Family Ties")]),
            dict(name="Baliospino", face=(4, 124, 98, 104), size=2.0, saddle=(0.46, 0.55), behavior="PLANT",
                 parts=[("SHELL", 0), ("TAIL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="CHILDREN_STUCK", evolution_count=40, fallback_level=6)),
            dict(name="Spinarca", face=(2, 38, 96, 120), size=2.7, saddle=(0.50, 0.61), behavior="PLANT",
                 parts=[("SHELL", 0), ("TAIL", 0), ("HORNS", 0)], signatures=[("signatures/chip_off_the_old_block", "Chip off the Old Block")],
                 when=dict(evolution="FEAT", evolution_feat="DRAGGED_HOME", evolution_count=60, fallback_level=12)),
        ],
        start=["nature/thorn_volley", "nature/bramble_patch", "nature/honeypot"],
        levels=[("nature/taproot", 5), ("nature/sproutlings", 8, 2)],
        late=[("body/tail_sweep", 2), ("body/whiplash", 2), ("nature/spore_burst", 3), ("nature/nectar_theft", 3)],
        goals=[("nature/flytrap", "BIG_HAUL", 10, "volte cinque nemici trascinati a casa insieme", {"stage": 3})],
        duel=dict(display_name="figli", one_name="figlio", gain_acting=1, starts_bare=True, leave_round=1, weigh_each=0.03, moves=[("signatures/family_ties", 1)]),
        enemies=("Cactus corrotto", ["nature/thorn_volley", "nature/bramble_patch"]),
        eyes=[[(0.345, 0.667, 0.040), (0.155, 0.675, 0.028)], [(0.218, 0.797, 0.024), (0.118, 0.825, 0.020), (0.548, 0.385, 0.018), (0.470, 0.416, 0.014)], [(0.128, 0.550, 0.020), (0.068, 0.560, 0.015)]],
    ),
    "calamaro": dict(
        name="Calamaro volante",
        elements=("air",),
        role="Attraversa il campo, e dove due scie si incrociano nasce un vortice",
        pitch="passa sempre sopra di te da un lato all'altro; ogni volo lascia una scia di vento, e due scie incrociate fanno un vortice.",
        zone="FIELD",
        own=dict(radius=0.45, move_speed=18.0, base_attack_kind="CROSSING", base_damage=5.5, base_attack_interval=1.7, base_attack_range=7.0, base_attack_width=1.0,
                 power=3, attack_speed=3, cooldown=2, area=3, reach=2, movement=5, life=1, defense=1, magic_defense=2, growth_main_a=3, growth_main_b=5),
        gauge=dict(display_name="Scie", unit="scia", fill="WAKES", maximums=(2, 3, 4), counts_only=True, hold_seconds=5.0, radius=0.7, roll=1.6, haste_each=0.15, reach=2.2, seconds_each=2.0, weight_damage=0.6),
        attack_sheet="wing_crossing",
        stages=[
            dict(name="Ventosino", face=(34, 72, 118, 104), size=1.2, saddle=(0.58, 0.14), behavior="CROSS_OVER",
                 parts=[("TENTACLES", 0)], signatures=[("signatures/fly_by_night", "Fly-by-Night")]),
            dict(name="Planamaro", face=(18, 100, 110, 112), size=1.9, saddle=(0.54, 0.52), behavior="CROSS_OVER",
                 parts=[("TENTACLES", 0), ("WINGS", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="CROSSINGS", evolution_count=40, fallback_level=6)),
            dict(name="Falcalamaro", face=(4, 146, 106, 92), size=2.6, saddle=(0.52, 0.66), behavior="CROSS_OVER",
                 parts=[("TENTACLES", 0), ("WINGS", 0)], signatures=[("signatures/perfect_storm", "Perfect Storm")],
                 when=dict(evolution="FEAT", evolution_feat="WHIRLS_BORN", evolution_count=40, fallback_level=12)),
        ],
        start=["air/wind_shear", "body/tangle", "air/slipstream"],
        levels=[("air/dust_devil", 5), ("air/sirocco", 8, 2)],
        late=[("body/wing_buffet", 2), ("body/hit_and_run", 2), ("air/headwind", 2), ("air/downdraft", 3), ("air/crosswind", 3)],
        goals=[("air/second_wind", "WHIRLS_AT_ONCE", 4, "vortici insieme", {"stage": 3})],
        duel=dict(display_name="scie", one_name="scia", gain_acting=1, starts_bare=True, leave_round=1, gain_two_elements=1, moves=[("signatures/fly_by_night", 1)]),
        enemies=("Calamaro corrotto", ["air/wind_shear", "body/wing_buffet"]),
        eyes=[[(0.448, 0.432, 0.085), (0.210, 0.437, 0.060)], [(0.297, 0.670, 0.060), (0.127, 0.675, 0.044)], [(0.225, 0.835, 0.044), (0.080, 0.805, 0.030)]],
    ),
    "rana_pescatrice": dict(
        name="Rana pescatrice",
        elements=("lightning",),
        role="Tende un filo elettrico fra sé e i compagni: chi sta in mezzo prende la scossa",
        pitch="collega chi usa una mossa: più i mostri stanno larghi, più nemici restano in mezzo alla corrente.",
        zone="PERIMETER",
        own=dict(radius=0.5, move_speed=7.0, base_attack_kind="WIRE", base_damage=3.6, base_attack_interval=1.4, base_attack_range=7.0, base_attack_radius=0.6,
                 replant_interval=6.0,
                 power=2, attack_speed=2, cooldown=3, area=3, reach=4, movement=1, life=3, defense=2, magic_defense=2, growth_main_a=9, growth_main_b=4),
        gauge=dict(display_name="Fili", unit="filo", fill="WIRES", maximums=(1, 2, 4), counts_only=True, reach=10.0, radius=0.55),
        attack_sheet="wire_shock",
        stages=[
            dict(name="Boccaluce", face=(18, 116, 118, 112), size=1.1, saddle=(0.50, 0.49), behavior="PLANT",
                 parts=[("EYES", 0)], signatures=[("signatures/hook_line_and_sinker", "Hook, Line and Sinker")]),
            dict(name="Doppiesca", face=(24, 128, 92, 82), size=2.0, saddle=(0.48, 0.52), behavior="PLANT",
                 parts=[("EYES", 0), ("TENTACLES", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="WIRE_HITS", evolution_count=150, fallback_level=6)),
            dict(name="Tagliolampo", face=(40, 112, 108, 106), size=2.7, saddle=(0.60, 0.44), behavior="PLANT",
                 parts=[("EYES", 0), ("TENTACLES", 0), ("BITE", 0), ("TAIL", 0)], signatures=[("signatures/bigger_fish_to_fry", "Bigger Fish to Fry")],
                 when=dict(evolution="FEAT", evolution_feat="ELITES_HOOKED", evolution_count=6, fallback_level=12)),
        ],
        start=["lightning/static_pulse", "lightning/live_wire", "lightning/quick_charge"],
        levels=[("lightning/ball_lightning", 5), ("lightning/overclock", 8, 2)],
        late=[("lightning/forked_lightning", 2), ("lightning/jump_start", 2), ("body/chomp", 3), ("body/latch_on", 3)],
        goals=[("lightning/thunderhead", "WIRE_AT_ONCE", 20, "nemici presi da una scossa sola", {"stage": 3})],
        duel=dict(display_name="fili", one_name="filo", starts_bare=True, gain_after_mates=1, gain_linked_struck=1, moves=[]),
        enemies=("Rana pescatrice corrotta", ["lightning/static_pulse", "body/chomp"]),
        eyes=[[(0.315, 0.715, 0.052), (0.135, 0.612, 0.030)], [(0.275, 0.680, 0.030), (0.150, 0.682, 0.020)], [(0.380, 0.738, 0.032), (0.197, 0.730, 0.014)]],
    ),
    "chitone": dict(
        name="Chitone",
        elements=("metal",),
        role="Gratta via le difese, e chi resta nudo non resiste più a niente",
        pitch="poche leccate e un nemico è nudo: da lì ogni elemento gli fa danno pieno. La limatura gli corazza le piastre.",
        zone="AROUND",
        own=dict(radius=0.55, move_speed=8.0, base_attack_kind="LICK", base_damage=3.2, base_attack_interval=0.95, base_attack_range=4.2, base_attack_width=0.9, base_attack_hits=3,
                 guard_distance=1.7,
                 power=3, attack_speed=4, cooldown=2, area=2, reach=1, movement=2, life=4, defense=5, magic_defense=2, growth_main_a=1, growth_main_b=7),
        gauge=dict(display_name="Limatura", unit="piastra", fill="FILINGS", maximums=(8, 8, 8), elite_worth=3, guard_each=0.03, radii=(3.0, 3.0, 2.0), per_elite=10, crowd_damage=0.15),
        attack_sheet="rasp_lick",
        stages=[
            dict(name="Grattino", face=(0, 142, 142, 100), size=1.1, saddle=(0.58, 0.37), behavior="GUARD",
                 parts=[("SHELL", 0)], signatures=[("signatures/scratch_the_surface", "Scratch the Surface")]),
            dict(name="Raspalingua", face=(4, 0, 92, 126), size=2.2, saddle=(0.74, 0.62), behavior="GUARD",
                 parts=[("SHELL", 0), ("BITE", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="STRIPPED", evolution_count=60, fallback_level=6)),
            dict(name="Rullospina", face=(0, 48, 100, 118), size=2.7, saddle=(0.68, 0.60), behavior="GUARD",
                 parts=[("SHELL", 0), ("BITE", 0), ("HORNS", 0)], signatures=[("signatures/get_the_ball_rolling", "Get the Ball Rolling")],
                 when=dict(evolution="FEAT", evolution_feat="GAUGE_FILLED", evolution_count=3, fallback_level=12)),
        ],
        start=["metal/can_opener", "metal/hedgehog", "body/backlash"],
        levels=[("metal/whetstone", 5), ("metal/shrapnel", 8, 2)],
        late=[("body/chomp", 2), ("body/latch_on", 2), ("body/head_on", 3), ("body/battering_ram", 3), ("metal/caltrops", 3)],
        goals=[("metal/coup_de_grace", "STRIPPED", 100, "nemici messi a nudo", {"stage": 3})],
        duel=dict(display_name="scaglie", one_name="scaglia", gain_acting=1, starts_bare=True, strips_every=2, moves=[("signatures/scratch_the_surface", 1)]),
        enemies=("Chitone corrotto", ["metal/hedgehog", "body/chomp"]),
        eyes=[[(0.405, 0.808, 0.034), (0.130, 0.725, 0.030)], [(0.225, 0.090, 0.018), (0.090, 0.090, 0.015)], [(0.195, 0.435, 0.024), (0.053, 0.442, 0.015)]],
    ),
    "vespa": dict(
        name="Vespa",
        elements=("metal",),
        role="Fora un nemico, e il colpo di un compagno gli esce dalla schiena",
        pitch="punge sempre lo stesso nemico; quando è forato, la mossa di un compagno ci entra ed esce su chi gli sta dietro.",
        zone="PERIMETER",
        own=dict(radius=0.45, move_speed=16.0, base_attack_kind="STAB", base_damage=9.0, base_attack_interval=1.2, base_attack_range=7.5, base_attack_radius=0.6,
                 side_check_interval=1.5,
                 power=4, attack_speed=4, cooldown=2, area=1, reach=3, movement=5, life=1, defense=3, magic_defense=1, growth_main_a=0, growth_main_b=5),
        gauge=dict(display_name="Fori", unit="foro", fill="HOLES", maximums=(9, 9, 9), counts_only=True, threads=(3, 3, 2), elite_worth=2, per_enemy=1, per_elite=3, reach=6.0, radius=0.9, weight_damage=0.55),
        attack_sheet="wasp_stab",
        stages=[
            dict(name="Ronzago", face=(2, 50, 122, 118), size=1.1, saddle=(0.53, 0.36), behavior="PATROL_EDGE", floats=True,
                 parts=[("WINGS", 0), ("STING", 0)], signatures=[("signatures/lead_by_the_nose", "Lead by the Nose")]),
            dict(name="Stoccalama", face=(26, 66, 76, 78), size=1.9, saddle=(0.42, 0.37), behavior="PATROL_EDGE", floats=True,
                 parts=[("WINGS", 0), ("STING", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="HOLED", evolution_count=40, fallback_level=6)),
            dict(name="Lancialata", face=(60, 84, 60, 54), size=2.6, saddle=(0.45, 0.35), behavior="PATROL_EDGE", floats=True,
                 parts=[("WINGS", 0), ("STING", 0)], signatures=[("signatures/straight_to_the_point", "Straight to the Point")],
                 when=dict(evolution="FEAT", evolution_feat="THROUGH_HOLES", evolution_count=80, fallback_level=12)),
        ],
        start=["metal/can_opener", "metal/bayonet_charge", "metal/whetstone", "body/wing_buffet"],
        levels=[("metal/railshot", 5), ("metal/caltrops", 8, 2)],
        late=[("body/hit_and_run", 2), ("metal/tripwire", 2), ("metal/shrapnel", 3), ("body/pinpoint", 3)],
        goals=[("metal/coup_de_grace", "HOLED_ELITES", 6, "élite battuti mentre erano forati", {"stage": 3})],
        duel=dict(display_name="profondità del foro", gain_acting=1, starts_bare=True, lost_leaving=True, hole_from=3, hole_cost=2, moves=[("signatures/lead_by_the_nose", 1)]),
        enemies=("Vespa corrotta", ["metal/railshot", "metal/bayonet_charge"]),
        eyes=[[(0.297, 0.437, 0.095), (0.072, 0.420, 0.045)], [(0.275, 0.395, 0.045), (0.137, 0.422, 0.026)], [(0.344, 0.430, 0.022), (0.281, 0.437, 0.012)]],
    ),
    "planaria": dict(
        name="Planaria",
        elements=("corruption",),
        role="Si divide in pezzi, e ognuno combatte; la vita però è una sola",
        pitch="quando un élite la ferisce si stacca un pezzo che attacca da solo: più pezzi, più colpi, ma se la dividono.",
        zone="AROUND",
        own=dict(radius=0.5, move_speed=8.0, base_attack_kind="NUDGE", base_damage=6.5, base_attack_interval=1.3, base_attack_range=3.4, base_attack_radius=0.6,
                 guard_distance=1.7,
                 power=2, attack_speed=2, cooldown=3, area=2, reach=1, movement=2, life=5, defense=2, magic_defense=4, growth_main_a=6, growth_main_b=9),
        gauge=dict(display_name="Pezzi", unit="pezzo", fill="PIECES", maximums=(1, 2, 3), counts_only=True, hold_seconds=12.0, seconds_each=5.0, radius=2.3, weight_damage=0.5),
        attack_sheet="soft_headbutt",
        stages=[
            dict(name="Lobina", face=(14, 72, 110, 100), size=1.1, saddle=(0.58, 0.66), behavior="GUARD",
                 parts=[], signatures=[("signatures/joined_at_the_hip", "Joined at the Hip")]),
            dict(name="Duepareri", face=(30, 74, 92, 76), size=1.9, saddle=(0.52, 0.66), behavior="GUARD",
                 parts=[("EYES", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="PIECES_SPLIT", evolution_count=12, fallback_level=6)),
            dict(name="Occhidra", face=(112, 150, 82, 76), size=2.6, saddle=(0.66, 0.62), behavior="GUARD",
                 parts=[("EYES", 0)], signatures=[("signatures/off_with_her_head", "Off with Her Head")],
                 when=dict(evolution="FEAT", evolution_feat="TIED_FALLEN", evolution_count=60, fallback_level=12)),
        ],
        start=["corruption/blight", "corruption/contagion", "corruption/shadow_brood"],
        levels=[("corruption/bloodlust", 5), ("corruption/wither", 8, 2)],
        late=[("body/evil_eye", 2), ("corruption/bloodletting", 2), ("body/eye_beam", 3), ("corruption/miasma", 3)],
        goals=[("corruption/scapegoat", "PIECES_LOST", 15, "pezzi abbattuti dagli élite", {"stage": 3})],
        duel=dict(display_name="pezzi", one_name="pezzo", starts_bare=True, gain_struck=1, gain_paying=1, stands_from=3, stands_share=0.25, moves=[]),
        enemies=("Planaria corrotta", ["corruption/blight", "corruption/miasma"]),
        eyes=[[(0.356, 0.497, 0.065), (0.106, 0.461, 0.035), (0.708, 0.834, 0.025)], [(0.383, 0.419, 0.045), (0.143, 0.416, 0.022), (0.567, 0.758, 0.070)],
              [(0.590, 0.731, 0.075), (0.425, 0.203, 0.013), (0.487, 0.203, 0.013), (0.209, 0.578, 0.012), (0.287, 0.589, 0.012), (0.690, 0.378, 0.012), (0.760, 0.384, 0.012)]],
    ),
    "fregata": dict(
        name="Fregata",
        elements=("fire",),
        role="Ruba gli stati a chi cade e li tiene in gola, poi li sputa tutti insieme",
        pitch="chi cade vicino a lei le lascia in gola lo stato che aveva: riempila durante l'orda, e sputa tutto sull'élite.",
        zone="FIELD",
        own=dict(radius=0.45, move_speed=14.0, base_attack_kind="STOOP", base_damage=8.0, base_attack_interval=1.5, base_attack_range=8.0, base_attack_radius=0.9, base_attack_hits=2,
                 orbit_radius=2.6,
                 power=3, attack_speed=2, cooldown=3, area=3, reach=3, movement=4, life=1, defense=1, magic_defense=1, growth_main_a=9, growth_main_b=5),
        gauge=dict(display_name="In gola", unit="stato", fill="POUCH", maximums=(2, 3, 4), radius=8.0),
        attack_sheet="frigate_dive",
        stages=[
            dict(name="Gonfiobecco", face=(8, 18, 168, 120), size=1.2, saddle=(0.74, 0.33), glow=(0.32, 0.54), behavior="ORBIT", floats=True,
                 parts=[("WINGS", 0), ("BEAK", 0)], signatures=[("signatures/daylight_robbery", "Daylight Robbery")]),
            dict(name="Corsarala", face=(2, 90, 100, 110), size=2.1, saddle=(0.40, 0.54), glow=(0.34, 0.65), behavior="ORBIT", floats=True,
                 parts=[("WINGS", 0), ("BEAK", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="STATES_STOLEN", evolution_count=40, fallback_level=6)),
            dict(name="Goladifuoco", face=(50, 20, 100, 84), size=2.7, saddle=(0.58, 0.36), glow=(0.45, 0.47), behavior="ORBIT", floats=True,
                 parts=[("WINGS", 0), ("BEAK", 0), ("TAIL", 0), ("VOICE", 0)], signatures=[("signatures/cough_it_up", "Cough It Up")],
                 when=dict(evolution="FEAT", evolution_feat="RICH_BREATHS", evolution_count=6, fallback_level=12)),
        ],
        start=["fire/flare", "fire/hot_breath", "body/wing_buffet"],
        levels=[("body/pinpoint", 5), ("fire/fan_the_flames", 8, 2)],
        late=[("fire/pass_the_torch", 2), ("body/hit_and_run", 2), ("fire/blaze_trail", 2), ("body/whiplash", 3), ("body/shriek", 3), ("fire/flame_lance", 3)],
        goals=[("fire/backdraft", "FULL_POUCH", 10, "volte con quattro stati diversi in gola", {"stage": 3})],
        duel=dict(display_name="stati in gola", one_name="stato in gola", gain_states_most=2, gain_state_ended=1, moves=[]),
        enemies=("Fregata corrotta", ["fire/flare", "body/wing_buffet"]),
        eyes=[[(0.586, 0.347, 0.040)], [(0.206, 0.540, 0.014)], [(0.440, 0.180, 0.015)]],
    ),
    "ragno": dict(
        name="Ragno palombaro",
        elements=("water",),
        role="Pesca i nemici uno a uno e li mette da parte in una campana d'acqua",
        pitch="chi finisce nella campana resta fermo e bagnato: riempila, e decidi tu quando romperla.",
        zone="PERIMETER",
        own=dict(radius=0.5, move_speed=5.0, base_attack_kind="NET", base_damage=4.5, base_attack_interval=1.2, base_attack_range=13.0, base_attack_radius=0.6,
                 replant_interval=9.0,
                 power=2, attack_speed=1, cooldown=2, area=5, reach=4, movement=1, life=3, defense=3, magic_defense=2, growth_main_a=3, growth_main_b=9),
        gauge=dict(display_name="Campana", unit="nemico", fill="BELL", maximums=(6, 10, 16), hold_seconds=15.0, reach=13.0, radii=(1.6, 2.0, 2.5), weight_slow=0.4, slow_seconds=3.0, crowd_damage=0.8),
        attack_sheet="silk_net",
        stages=[
            dict(name="Tuffolino", face=(52, 112, 108, 82), size=1.1, saddle=(0.66, 0.12), behavior="PLANT",
                 parts=[("SHELL", 0)], signatures=[("signatures/in_over_your_head", "In over Your Head")]),
            dict(name="Pescafondo", face=(80, 144, 62, 50), size=2.0, saddle=(0.60, 0.37), behavior="PLANT",
                 parts=[("SHELL", 0), ("TENTACLES", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="BELLED", evolution_count=60, fallback_level=6)),
            dict(name="Velabisso", face=(72, 146, 60, 60), size=2.6, saddle=(0.66, 0.31), behavior="PLANT",
                 parts=[("SHELL", 0), ("TENTACLES", 0)], signatures=[("signatures/take_the_plunge", "Take the Plunge")],
                 when=dict(evolution="FEAT", evolution_feat="BELL_FILLED", evolution_count=10, fallback_level=12)),
        ],
        start=["water/water_jet", "water/ripple", "water/bubble_guard"],
        levels=[("water/flotsam", 5), ("water/sea_spray", 8, 2)],
        late=[("body/tangle", 2), ("body/grapple", 2), ("water/rogue_wave", 3), ("water/flash_flood", 3)],
        goals=[("water/ebb_tide", "PLUNGED_AT_ONCE", 16, "nemici presi da un tuffo solo", {"stage": 3})],
        duel=dict(display_name="giri della campana", one_name="giro della campana", gain_acting=1, starts_bare=True, lost_leaving=True, full_loses_attack=True, mark_element="water", gain_mate_mark=1, moves=[("signatures/in_over_your_head", 1)]),
        enemies=("Ragno corrotto", ["water/water_jet", "water/ripple"]),
        eyes=[[(0.422, 0.644, 0.055), (0.294, 0.597, 0.045), (0.300, 0.503, 0.018), (0.503, 0.575, 0.020)],
              [(0.430, 0.644, 0.022), (0.372, 0.630, 0.016), (0.414, 0.672, 0.014), (0.356, 0.656, 0.012)],
              [(0.411, 0.681, 0.020), (0.347, 0.680, 0.016), (0.356, 0.640, 0.010), (0.403, 0.647, 0.010), (0.352, 0.709, 0.010), (0.390, 0.712, 0.010)]],
    ),
    "megattera": dict(
        name="Megattera",
        elements=("water",),
        role="Porta la marea: quando sale allontana i nemici, quando scende li ammucchia",
        pitch="attorno a lei l'acqua sale e scende da sola; decidi tu cosa fare in ognuno dei due momenti, o girala con un colpo di coda.",
        zone="FIELD",
        own=dict(radius=0.6, move_speed=4.5, base_attack_kind="FIN", base_damage=9.0, base_attack_interval=1.9, base_attack_range=4.6, base_attack_angle_degrees=120.0,
                 base_attack_push=1.0, walk_stop_distance=2.0,
                 power=3, attack_speed=1, cooldown=2, area=5, reach=3, movement=1, life=5, defense=2, magic_defense=2, growth_main_a=3, growth_main_b=6),
        gauge=dict(display_name="Marea", unit="marea", fill="TIDE", maximums=(1, 1, 1), starts_full=True, on_text="sale", off_text="scende", seconds_each=8.0, radii=(6.0, 8.0, 10.0),
                   push_speed=0.9, pull_speed=1.3, reach=3.0, turn_crowd=5, big_crowd=20),
        attack_sheet="tail_fin_slap",
        stages=[
            dict(name="Ricciolona", face=(2, 108, 120, 118), size=1.3, saddle=(0.50, 0.48), behavior="WALK_TO_HORDE", floats=True,
                 parts=[("TAIL", 0), ("SHELL", 0)], signatures=[("signatures/turn_the_tide", "Turn the Tide")]),
            dict(name="Ondanza", face=(28, 30, 112, 100), size=2.3, saddle=(0.58, 0.39), behavior="WALK_TO_HORDE", floats=True,
                 parts=[("TAIL", 0), ("SHELL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="TIDES_TURNED", evolution_count=25, fallback_level=6)),
            dict(name="Maremadre", face=(16, 16, 118, 90), size=3.0, saddle=(0.56, 0.33), behavior="WALK_TO_HORDE", floats=True,
                 parts=[("TAIL", 0), ("SHELL", 0), ("VOICE", 0)], signatures=[("signatures/swallow_whole", "Swallow Whole")],
                 when=dict(evolution="FEAT", evolution_feat="HEAPED", evolution_count=250, fallback_level=12)),
        ],
        start=["water/ripple", "water/bubble_guard", "water/hot_spring"],
        levels=[("water/sea_spray", 5), ("water/downpour", 8, 2)],
        late=[("body/tail_sweep", 2), ("water/flotsam", 2), ("body/shriek", 3), ("water/rogue_wave", 3)],
        goals=[("water/ebb_tide", "BIG_TURNS", 5, "volte che giri la marea su 20 nemici", {"stage": 3})],
        duel=dict(display_name="marea", maximum=1, starts_full=True, flips=True, full_text="alta", none_text="bassa", full_cut=0.25, empty_topples=1, moves=[]),
        enemies=("Megattera corrotta", ["water/ripple", "water/sea_spray"]),
        eyes=[[(0.325, 0.675, 0.035), (0.040, 0.665, 0.012)], [(0.390, 0.335, 0.032)], [(0.297, 0.222, 0.018)]],
    ),
    "granchio": dict(
        name="Granchio scultore",
        elements=("earth",),
        role="Costruisce un castello di sabbia dove ti fermi, e i nemici ci sbattono contro",
        pitch="se resti nello stesso posto viene su un piano alla volta, e da ogni piano partono palline; se te ne vai, crolla.",
        zone="AROUND",
        own=dict(radius=0.55, move_speed=6.0, base_attack_kind="PELLET", base_damage=8.0, base_attack_interval=1.6, base_attack_range=8.0, base_attack_radius=0.9, base_attack_flight=0.45,
                 guard_distance=1.7,
                 power=2, attack_speed=2, cooldown=3, area=3, reach=2, movement=1, life=4, defense=5, magic_defense=3, growth_main_a=7, growth_main_b=6),
        gauge=dict(display_name="Castello", unit="piano", fill="CASTLE", maximums=(1, 2, 3), seconds_each=6.0, reach=8.0, radius=1.2, bumps_each=12.0, shot_seconds=2.0, weight_damage=0.5,
                   wait_seconds=6.0),
        attack_sheet="sand_pellet",
        stages=[
            dict(name="Sassotto", face=(36, 66, 104, 110), size=1.1, saddle=(0.64, 0.37), behavior="GUARD",
                 parts=[("CLAWS", 0), ("SHELL", 0)], signatures=[("signatures/a_line_in_the_sand", "A Line in the Sand")]),
            dict(name="Carapietra", face=(50, 54, 90, 100), size=1.9, saddle=(0.56, 0.31), behavior="GUARD",
                 parts=[("CLAWS", 0), ("SHELL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="FLOORS_BUILT", evolution_count=15, fallback_level=6)),
            dict(name="Falcimonte", face=(46, 118, 90, 84), size=2.7, saddle=(0.46, 0.28), behavior="GUARD",
                 parts=[("CLAWS", 0), ("SHELL", 0)], signatures=[("signatures/castles_in_the_air", "Castles in the Air")],
                 when=dict(evolution="FEAT", evolution_feat="CASTLES_DONE", evolution_count=10, fallback_level=12)),
        ],
        start=["earth/boulder_toss", "earth/mud_pack", "body/flurry", "body/backlash"],
        levels=[("earth/rampart", 5), ("earth/ground_pound", 8, 2)],
        late=[("body/rend", 2), ("body/bodyguard", 2), ("body/battering_ram", 3), ("earth/crystal_shower", 3)],
        goals=[("earth/upheaval", "CASTLES_THROWN", 20, "castelli tirati", {"stage": 3})],
        duel=dict(display_name="piani", one_name="piano", gain_acting=1, gain_resting=1, tamer_cut=0.2, moves=[]),
        enemies=("Granchio corrotto", ["earth/boulder_toss", "earth/ground_pound"]),
        eyes=[[(0.262, 0.325, 0.045), (0.487, 0.340, 0.045)], [(0.273, 0.258, 0.030), (0.434, 0.272, 0.030)], [(0.269, 0.528, 0.018), (0.375, 0.494, 0.018)]],
    ),
    "ratto_canguro": dict(
        name="Ratto canguro",
        elements=("earth",),
        role="Salta sulle teste dei nemici: finché ne trova una, non tocca terra",
        pitch="ogni rimbalzo picchia più forte del primo, e quando atterra è una sventagliata di sabbia; più la folla è fitta, più va avanti.",
        zone="FIELD",
        own=dict(radius=0.45, move_speed=15.0, base_attack_kind="HOP", base_damage=5.0, base_attack_interval=0.45, base_attack_range=7.0, base_attack_radius=0.5,
                 walk_stop_distance=4.0,
                 power=4, attack_speed=4, cooldown=2, area=2, reach=1, movement=5, life=2, defense=3, magic_defense=3, growth_main_a=1, growth_main_b=5),
        gauge=dict(display_name="Rimbalzi", unit="rimbalzo", fill="HOPS", maximums=(6, 9, 12), reach=4.0, weight_damage=0.1, hold_seconds=2.0, radius=1.2, radius_each=0.16, long_row=12, strays_most=18.0),
        attack_sheet="head_stomp",
        stages=[
            dict(name="Scattino", face=(0, 136, 102, 102), size=1.1, saddle=(0.50, 0.57), behavior="WALK_TO_HORDE",
                 parts=[("CLAWS", 0)], signatures=[("signatures/bite_the_dust", "Bite the Dust")]),
            dict(name="Mollacoscia", face=(0, 86, 98, 94), size=1.8, saddle=(0.46, 0.42), behavior="WALK_TO_HORDE",
                 parts=[("CLAWS", 0), ("TAIL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="HEADS_HOPPED", evolution_count=150, fallback_level=6)),
            dict(name="Saltaduna", face=(8, 50, 92, 60), size=2.5, saddle=(0.44, 0.43), behavior="WALK_TO_HORDE",
                 parts=[("CLAWS", 0), ("TAIL", 0)], signatures=[("signatures/by_leaps_and_bounds", "By Leaps and Bounds")],
                 when=dict(evolution="FEAT", evolution_feat="FULL_ROWS", evolution_count=12, fallback_level=12)),
        ],
        start=["earth/tremor", "body/hit_and_run", "body/flurry"],
        levels=[("body/stampede", 5), ("earth/ground_pound", 8, 2)],
        late=[("body/tail_sweep", 2), ("body/whiplash", 2), ("body/rend", 3), ("earth/crystal_shower", 3)],
        goals=[("earth/upheaval", "LONG_ROWS", 10, "file di 12 rimbalzi", {"stage": 3})],
        duel=dict(display_name="rimbalzi", one_name="rimbalzo", gain_acting=1, gain_after_mate=1, lost_struck=True, moves=[("signatures/bite_the_dust", 1)]),
        enemies=("Ratto corrotto", ["earth/tremor", "earth/ground_pound"]),
        eyes=[[(0.185, 0.742, 0.035), (0.062, 0.730, 0.012)], [(0.177, 0.540, 0.030), (0.063, 0.520, 0.012)], [(0.133, 0.325, 0.020)]],
    ),
    "serpente": dict(
        name="Serpente delle correnti",
        elements=("air",),
        role="Ha una perla, e la passa ai compagni: chi ce l'ha solleva i nemici",
        pitch="la perla vola a chi usa una mossa e si carica a ogni mostro diverso; la mossa dopo, di chi ce l'ha, manda per aria chi colpisce.",
        zone="AROUND",
        own=dict(radius=0.45, move_speed=8.0, base_attack_kind="COIL", base_damage=4.0, base_attack_interval=1.1, base_attack_range=2.6,
                 orbit_radius=1.8,
                 power=2, attack_speed=3, cooldown=4, area=3, reach=3, movement=3, life=2, defense=1, magic_defense=2, growth_main_a=2, growth_main_b=9),
        gauge=dict(display_name="Perla", unit="carica", fill="PEARL", maximums=(3, 4, 5), hold_seconds=1.0, lift_each=3, radius=1.6),
        attack_sheet="air_coil",
        stages=[
            dict(name="Perlino", face=(24, 30, 140, 92), size=1.1, saddle=(0.66, 0.53), behavior="ORBIT",
                 parts=[("BITE", 0)], signatures=[("signatures/pearls_before_swine", "Pearls Before Swine")]),
            dict(name="Mantobra", face=(60, 0, 92, 78), size=2.0, saddle=(0.66, 0.61), behavior="ORBIT",
                 parts=[("BITE", 0), ("TAIL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="PEARL_PASSED", evolution_count=60, fallback_level=6)),
            dict(name="Ciclodrago", face=(84, 0, 104, 88), size=2.8, saddle=(0.58, 0.50), behavior="ORBIT", floats=True,
                 parts=[("BITE", 0), ("TAIL", 0), ("HORNS", 0)], signatures=[("signatures/come_full_circle", "Come Full Circle")],
                 when=dict(evolution="FEAT", evolution_feat="PEARL_FILLED", evolution_count=15, fallback_level=12)),
        ],
        start=["air/wind_shear", "air/slipstream", "body/chomp"],
        levels=[("air/headwind", 5), ("air/dust_devil", 8, 2)],
        late=[("body/whiplash", 2), ("body/latch_on", 2), ("body/head_on", 3), ("body/hoist", 3), ("air/downdraft", 3)],
        goals=[("air/second_wind", "PEARL_PASSES", 100, "passaggi della perla", {"stage": 3})],
        duel=dict(display_name="cariche", one_name="carica", gain_new_actor=1, lost_last=1, moves=[]),
        enemies=("Serpente corrotto", ["air/wind_shear", "air/dust_devil"]),
        eyes=[[(0.390, 0.320, 0.055), (0.185, 0.235, 0.032)], [(0.390, 0.190, 0.028)], [(0.466, 0.253, 0.016), (0.390, 0.250, 0.010)]],
    ),
    "geco": dict(
        name="Geco elettrostatico",
        elements=("lightning",),
        role="Ogni schiaffo lascia un più o un meno: gli opposti si attirano e si scontrano",
        pitch="una mano è più, l'altra meno; due nemici col segno opposto si volano addosso e scaricano, due col segno uguale si respingono.",
        zone="FIELD",
        own=dict(radius=0.45, move_speed=12.0, base_attack_kind="SLAP", base_damage=7.5, base_attack_interval=0.65, base_attack_range=2.6, base_attack_radius=0.5,
                 walk_stop_distance=1.6,
                 power=3, attack_speed=4, cooldown=2, area=2, reach=2, movement=3, life=3, defense=2, magic_defense=2, growth_main_a=9, growth_main_b=1),
        gauge=dict(display_name="Più e meno", unit="segnato", counts_only=True, fill="POLES", maximums=(30, 30, 30), hold_seconds=8.0, reach=5.0, radius=1.1, weight_damage=1.2,
                   pull_speed=9.0, push_speed=2.0, big_crowd=5, together=0.6),
        attack_sheet="static_slap",
        stages=[
            dict(name="Manina", face=(10, 70, 110, 84), size=1.1, saddle=(0.60, 0.47), behavior="WALK_TO_HORDE",
                 parts=[("CLAWS", 0)], signatures=[("signatures/high_five", "High Five")]),
            dict(name="Palmotuono", face=(26, 52, 92, 70), size=1.9, saddle=(0.62, 0.42), behavior="WALK_TO_HORDE",
                 parts=[("CLAWS", 0), ("TAIL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="PAIRS_CLASHED", evolution_count=50, fallback_level=6)),
            dict(name="Crestavolt", face=(24, 84, 82, 58), size=2.6, saddle=(0.57, 0.47), behavior="WALK_TO_HORDE",
                 parts=[("CLAWS", 0), ("TAIL", 0), ("BITE", 0)], signatures=[("signatures/opposites_attract", "Opposites Attract")],
                 when=dict(evolution="FEAT", evolution_feat="BIG_CLASHES", evolution_count=10, fallback_level=12)),
        ],
        start=["lightning/static_pulse", "lightning/quick_charge", "body/flurry", "lightning/live_wire"],
        levels=[("body/hit_and_run", 5), ("lightning/ball_lightning", 8, 2)],
        late=[("body/tail_sweep", 2), ("lightning/jump_start", 2), ("lightning/forked_lightning", 3), ("body/rend", 3), ("body/chomp", 3)],
        goals=[("lightning/overclock", "PAIRS_AT_ONCE", 8, "coppie in un colpo solo", {"stage": 3})],
        duel=dict(display_name="carica", gain_acting=1, gain_mate_hits=1, gain_mate_bases=1, mate_hits_state=6, moves=[]),
        enemies=("Geco corrotto", ["lightning/static_pulse", "lightning/ball_lightning"]),
        eyes=[[(0.352, 0.410, 0.050), (0.086, 0.370, 0.025)], [(0.310, 0.289, 0.035), (0.125, 0.316, 0.018)], [(0.230, 0.4375, 0.022), (0.122, 0.420, 0.012)]],
    ),
    "stella_canestro": dict(
        name="Stella canestro",
        elements=("corruption",),
        role="Le sue bocche afferrano i nemici, e chi mangiano ti lascia un regalo",
        pitch="ogni braccio si tiene un nemico e lo mangia un po' alla volta; quando cade cura, dà Focus o accorcia un'attesa. Se hanno fame mordono voi.",
        zone="PERIMETER",
        own=dict(radius=0.55, move_speed=5.0, base_attack_kind="HUG", base_damage=5.0, base_attack_interval=0.8, base_attack_range=8.0, base_attack_radius=0.5,
                 power=3, attack_speed=3, cooldown=2, area=3, reach=5, movement=1, life=4, defense=3, magic_defense=2, growth_main_a=4, growth_main_b=0),
        gauge=dict(display_name="Bocche", unit="preso", counts_only=True, fill="MOUTHS", maximums=(1, 2, 3), hold_seconds=6.0, seconds_each=8.0, bumps_each=5.0, radius=9.0,
                   gift_heal=0.04, gift_focus=4.0, gift_ready=1.0, hunger_bite=0.03),
        attack_sheet="star_arm",
        stages=[
            dict(name="Sorrisella", face=(44, 100, 108, 108), size=1.1, saddle=(0.42, 0.41), behavior="PLANT",
                 parts=[("TENTACLES", 0)], signatures=[("signatures/with_open_arms", "With Open Arms")]),
            dict(name="Trericcioli", face=(48, 138, 92, 96), size=2.0, saddle=(0.53, 0.60), behavior="PLANT",
                 parts=[("TENTACLES", 0), ("TAIL", 0)], signatures=[],
                 when=dict(evolution="FEAT", evolution_feat="EATEN", evolution_count=50, fallback_level=6)),
            dict(name="Boccanestro", face=(64, 160, 82, 80), size=2.7, saddle=(0.56, 0.60), behavior="PLANT",
                 parts=[("TENTACLES", 0), ("TAIL", 0), ("BITE", 0)], signatures=[("signatures/bite_off_more_than_you_can_chew", "Bite Off More Than You Can Chew")],
                 when=dict(evolution="FEAT", evolution_feat="GIFTS_LEFT", evolution_count=80, fallback_level=12)),
        ],
        start=["body/tangle", "corruption/blight", "body/grapple"],
        levels=[("corruption/bloodlust", 5), ("corruption/wither", 8, 2)],
        late=[("body/whiplash", 2), ("corruption/contagion", 2), ("body/chomp", 3), ("body/feast", 3), ("corruption/miasma", 3)],
        goals=[("corruption/grave_burst", "EATEN", 150, "nemici mangiati", {"stage": 3})],
        duel=dict(display_name="bocconi", one_name="boccone", gain_acting=1, gain_monster_struck=1, meal_heal=0.06, meal_focus=8.0, meal_shield=0.06, meal_bite=0.04,
                  moves=[("signatures/with_open_arms", 1)]),
        enemies=("Stella canestro corrotta", ["corruption/blight", "corruption/miasma"]),
        eyes=[[(0.225, 0.668, 0.045), (0.459, 0.703, 0.050)], [(0.225, 0.711, 0.025), (0.411, 0.714, 0.035)], [(0.327, 0.800, 0.018), (0.440, 0.803, 0.020)]],
    ),
}

# Il colore dei nemici di ogni elemento (quello dei nemici a un elemento solo).
STATS_OF = [dict(max_hp=10.0, move_speed=2.5, attack_damage=2.0, attack_interval=1.0, attack_windup=0.4, radius=0.4, sprite_size=1.0),
            dict(max_hp=22.0, move_speed=2.2, attack_damage=3.5, attack_interval=1.0, attack_windup=0.4, radius=0.55, sprite_size=1.35),
            dict(max_hp=300.0, move_speed=1.6, attack_damage=8.0, attack_interval=1.2, attack_windup=0.6, radius=0.7, sprite_size=2.8)]
SUFFIX = ["", "_2", "_elite"]


def value(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return f'"{v}"'
    return repr(v)


def title_of(key):
    return re.search(r'^display_name = "(.*)"', (ROOT / f"data/moves/{key}.tres").read_text(encoding="utf-8"), re.M)[1]


def ext(kind, path, id_):
    return f'[ext_resource type="{kind}" path="res://{path}" id="{id_}"]'


def typed(line, element):
    return f'ExtResource("type_{line["elements"].index(element)}")'


def monster_file(file, line):
    refs, subs = [], []
    script = "scripts/resources/"
    refs += [ext("Script", script + "monster_data.gd", "1"), ext("Script", script + "stage_data.gd", "2"),
             ext("Script", script + "passive_data.gd", "3"), ext("Script", script + "move_entry.gd", "row"),
             ext("Script", script + "body_part_data.gd", "part")]
    refs += [ext("Resource", f"data/types/{name}.tres", f"type_{k}") for k, name in enumerate(line["elements"])]
    refs += [ext("Texture2D", f"art/sprites/{file}_{k}.png", f"sprite_{k}") for k in (1, 2, 3)]
    if (ROOT / f"data/vfx/{line['attack_sheet']}.tres").exists():
        refs.append(ext("Resource", f"data/vfx/{line['attack_sheet']}.tres", "attack_sheet"))
    if line["duel"] is not None:
        refs.append(ext("Resource", f"data/duel_lines/{file}.tres", "duel_line"))
    refs += [ext("Resource", f"data/values/{file}.tres", "values"), ext("Resource", "data/config/common_moves.tres", "common")]
    known = []

    def row(id_, key, **more):
        ref = "move_" + key.split("/")[1]
        if ref not in known:
            known.append(ref)
            refs.append(ext("Resource", f"data/moves/{key}.tres", ref))
        # Le mosse e la reazione che contano per un obiettivo.
        links = ""
        if "techniques" in more:
            for other in (counted := more.pop("techniques")):
                if "move_" + other.split("/")[1] not in known:
                    known.append("move_" + other.split("/")[1])
                    refs.append(ext("Resource", f"data/moves/{other}.tres", known[-1]))
            refs.append(ext("Script", script + "technique_data.gd", "technique"))
            links += 'goal_techniques = Array[ExtResource("technique")]([' + ", ".join(f'ExtResource("move_{other.split("/")[1]}")' for other in counted) + "])\n"
        if "reaction" in more:
            reaction = more.pop("reaction")
            refs.append(ext("Resource", f"data/reactions/{reaction}.tres", f"reaction_{reaction}"))
            links += f'goal_reaction = ExtResource("reaction_{reaction}")\n'
        subs.append(f'[sub_resource type="Resource" id="{id_}"]\nscript = ExtResource("row")\nmove = ExtResource("{ref}")\n'
                    f'planned_name = "{title_of(key)}"\n' + "".join(f"{k} = {value(v)}\n" for k, v in more.items()) + links)
        return id_

    def many(kind, ids):
        return f'Array[ExtResource("{kind}")]([' + ", ".join(f'SubResource("{i}")' for i in ids) + "])"

    parts = {}
    for stage in line["stages"]:
        for part, element in stage["parts"]:
            if (part, element) not in parts:
                # La stessa parte può cambiare elemento crescendo (il corpo del lombrico).
                parts[part, element] = f"part_{part.lower()}" + ("_2" if any(other == part for other, _ in parts) else "")
                subs.append(f'[sub_resource type="Resource" id="{parts[part, element]}"]\nscript = ExtResource("part")\n'
                            f'part = {PARTS.index(part)}\ntype = ExtResource("type_{element}")\n')
    starts = [row(f"start_{k}", key) for k, key in enumerate(line["start"], 1)]
    levels = [row(f"level_{k}", key, level=level, **(dict(stage=more[0]) if more else {})) for k, (key, level, *more) in enumerate(line["levels"], 1)]
    late = [row(f"late_{k}", key, stage=stage) for k, (key, stage) in enumerate(line["late"], 1)]
    goals = [row(f"goal_{k}", key, goal=GOAL.index(goal), goal_count=count, goal_text=text, **(more[0] if more else {}))
             for k, (key, goal, count, text, *more) in enumerate(line["goals"], 1)]
    if "gauge" in line:
        refs.append(ext("Script", script + "gauge_data.gd", "gauge_script"))
        if "riddles" in line["gauge"]:
            refs.append(ext("Resource", line["gauge"]["riddles"], "riddles"))
        if "outburst" in line["gauge"]:
            refs.append(ext("Resource", f"data/moves/{line['gauge']['outburst']}.tres", "outburst"))
        if "seeds" in line["gauge"]:
            refs.append(ext("Resource", line["gauge"]["seeds"], "seeds"))
        subs.append('[sub_resource type="Resource" id="gauge"]\nscript = ExtResource("gauge_script")\n' + "".join(
            f"{k} = {FILL.index(v) if k == 'fill' else ('NONE', 'TIPS', 'SPARKS', 'PRINTS').index(v) if k == 'shown_as' else f'ExtResource("{k}")' if k in ('riddles', 'seeds', 'outburst') else typed(line, v) if k.endswith('_element') else 'PackedInt32Array(' + ', '.join(map(str, v)) + ')' if k in ('maximums', 'threads') else 'PackedFloat32Array(' + ', '.join(map(str, v)) + ')' if k == 'radii' else value(v)}\n"
            for k, v in line["gauge"].items()))
    for k, stage in enumerate(line["stages"], 1):
        signatures = [row(f"signature_{k}_{n}", key) for n, (key, _name) in enumerate(stage["signatures"], 1)]
        out = [f'[sub_resource type="Resource" id="stage_{k}"]', 'script = ExtResource("2")', f'display_name = "{stage["name"]}"',
               f'face_rect = Rect2({", ".join(map(str, stage["face"]))})', f'sprite = ExtResource("sprite_{k}")',
               f'sprite_size = {stage["size"]}', *(["sprite_faces_right = true"] if stage.get("flipped") else []), f'rig = "res://data/rig/{file}_{k}.tres"',
               f'saddle_point = Vector2({stage["saddle"][0]}, {stage["saddle"][1]})']
        if "glow" in stage:
            out.append(f'ardor_glow_point = Vector2({stage["glow"][0]}, {stage["glow"][1]})')
        if not stage.get("carries", True):
            out.append("can_carry = false")
        if stage.get("floats"):
            out.append("floats = true")
        out += [f"behavior = {BEHAVIOR.index(stage['behavior'])}", f"signatures = {many('row', signatures)}",
                f"body_parts = {many('part', [parts[p] for p in stage['parts']])}"]
        for name, v in stage.get("when", {}).items():
            if name == "feat_technique":
                out.append(f'feat_technique = ExtResource("move_{v.split("/")[1]}")')
                continue
            out.append(f"{name} = {EVOLUTION.index(v) if name == 'evolution' else FEAT.index(v) if name == 'evolution_feat' else v}")
        subs.append("\n".join(out) + "\n")
    first = line["stages"][0]
    out = ["[resource]", 'script = ExtResource("1")', 'values = ExtResource("values")', f'display_name = "{first["name"]}"',
           f'role = "{line["role"]}"', f'pitch = "{line["pitch"]}"', 'primary_type = ExtResource("type_0")']
    if len(line["elements"]) > 1:
        out.append('secondary_type = ExtResource("type_1")')
    if line.get("second_from", 1) > 1:
        out.append(f"second_from_stage = {line['second_from'] - 1}")
    out += [f"zone = {ZONE.index(line['zone'])}", f"behavior = {BEHAVIOR.index(first['behavior'])}", 'sprite = ExtResource("sprite_1")',
            f"sprite_size = {first['size']}", *(["sprite_faces_right = true"] if first.get("flipped") else [])]
    for name, v in line["own"].items():
        out.append(f"{name} = {ATTACK.index(v) if name == 'base_attack_kind' else value(v)}")
    if any('id="attack_sheet"' in ref for ref in refs):
        out.append('base_attack_vfx_sheet = ExtResource("attack_sheet")')
    if "gauge" in line:
        out.append('gauge = SubResource("gauge")')
    out += ["stages = " + many("2", ["stage_1", "stage_2", "stage_3"]), "start_moves = " + many("row", starts),
            "level_moves = " + many("row", levels), "stage_moves = " + many("row", late), "goal_moves = " + many("row", goals),
            *(['duel_line = ExtResource("duel_line")'] if line["duel"] is not None else []), 'common_moves = ExtResource("common")', "bones_on_field = true"]
    text = '[gd_resource type="Resource" script_class="MonsterData" format=3]\n\n' + "\n".join(refs) + "\n\n" + "\n".join(subs) + "\n" + "\n".join(out) + "\n"
    text = passives.monster_with(text, passives.WHO[file])
    if (ROOT / f"data/base_shots/{file}.tres").exists():
        # La scheda dei frutti (tools/fruits.py): si riscrive il mostro senza perderla.
        text = fruits.monster_with(text, file)
    return ROOT / f"data/monsters/{file}.tres", text


def duel_file(file, line):
    duel = dict(line["duel"])
    moves = duel.pop("moves")
    refs = [ext("Script", "scripts/resources/duel_line_data.gd", "1"), ext("Script", "scripts/resources/technique_data.gd", "2")]
    refs += [ext("Resource", f"data/moves/{key}.tres", f"move_{k}") for k, (key, _gain) in enumerate(moves, 1)]
    subs = ""
    if "seed_move" in duel:
        # Il germoglio: un colpo che torna al giro dopo.
        refs += [ext("Resource", duel["seed_move"], "seed_move"), ext("Script", "scripts/resources/duel_move_effect.gd", "effect")]
        subs = f'[sub_resource type="Resource" id="seed_effect"]\nscript = ExtResource("effect")\nkind = {enum_of("scripts/resources/duel_move_effect.gd", "Kind").index("RETURN")}\nturns = 1\ncount = 1\ndamage = 6.0\n\n'
        duel["seed_effect"] = None
    if "outburst" in duel:
        refs.append(ext("Resource", f"data/moves/{duel['outburst']}.tres", "outburst"))
    if any(k.endswith("_element") for k in duel):
        # Un elemento può non essere uno dei suoi (l'Acqua del diavolo).
        line = {**line, "elements": list(dict.fromkeys([*line["elements"], *(v for k, v in duel.items() if k.endswith("_element"))]))}
        refs += [ext("Resource", f"data/types/{name}.tres", f"type_{k}") for k, name in enumerate(line["elements"])]
    out = ["[resource]", 'script = ExtResource("1")'] + [f"{k} = {typed(line, v) if k.endswith('_element') else 'ExtResource("seed_move")' if k == 'seed_move' else 'SubResource("seed_effect")' if k == 'seed_effect' else 'ExtResource("outburst")' if k == 'outburst' else value(v)}" for k, v in duel.items()]
    out += ['moves = Array[ExtResource("2")]([' + ", ".join(f'ExtResource("move_{k}")' for k in range(1, len(moves) + 1)) + "])",
            "move_gains = PackedInt32Array(" + ", ".join(str(gain) for _key, gain in moves) + ")"]
    return ROOT / f"data/duel_lines/{file}.tres", ('[gd_resource type="Resource" script_class="DuelLineData" format=3]\n\n'
                                                   + "\n".join(refs) + "\n\n" + subs + "\n".join(out) + "\n")


def enemy_color(element):
    return re.search(r"^color = (.*)$", (ROOT / f"data/enemies/{element}.tres").read_text(encoding="utf-8"), re.M)[1]


def enemy_file(file, line, k):
    # Il secondo elemento può arrivare solo da uno stadio in poi (second_from).
    elements = line["elements"][:2 if k + 1 >= line.get("second_from", 1) else 1]
    name, moves = line["enemies"]
    names = [name, name + " (stadio 2)", f"{line['stages'][2]['name']} corrotta (élite)" if name.endswith("a") else f"{line['stages'][2]['name']} corrotto (élite)"]
    refs = [ext("Script", "scripts/resources/enemy_data.gd", "1"), ext("Script", "scripts/resources/type_data.gd", "2")]
    refs += [ext("Resource", f"data/types/{e}.tres", f"type_{n}") for n, e in enumerate(elements)]
    refs.append(ext("Resource", f"data/monsters/{file}.tres", "4"))
    out = ["[resource]", 'script = ExtResource("1")', f'display_name = "{names[k]}"',
           'types = Array[ExtResource("2")]([' + ", ".join(f'ExtResource("type_{n}")' for n in range(len(elements))) + "])"]
    out += [f"{key} = {v}" for key, v in STATS_OF[k].items()]
    out += [f"color = {enemy_color(elements[0])}", f"ring_color = {enemy_color(elements[-1])}", 'monster = ExtResource("4")', f"stage = {k + 1}"]
    if k == 2:
        refs.append(ext("Script", "scripts/resources/technique_data.gd", "tech_script"))
        refs += [ext("Resource", f"data/moves/{key}.tres", f"elite_tech_{n}") for n, key in enumerate(moves, 1)]
        out += ["elite = true", "stagger_hits = 3", "defeated_seconds = 8.0", "xp_worth = 40.0",
                'elite_techniques = Array[ExtResource("tech_script")]([' + ", ".join(f'ExtResource("elite_tech_{n}")' for n in range(1, len(moves) + 1)) + "])",
                "elite_attack_interval = 4.0", "elite_telegraph_seconds = 1.2", "elite_attack_damage = 15.0", "elite_aim_lead_seconds = 0.4"]
    return ROOT / f"data/enemies/{file}{SUFFIX[k]}.tres", ('[gd_resource type="Resource" script_class="EnemyData" format=3]\n\n'
                                                          + "\n".join(refs) + "\n\n" + "\n".join(out) + "\n")


def joined(text, field, kind, path, id_):
    """Il testo di un file con la risorsa path aggiunta in fondo all'elenco field."""
    if f'path="res://{path}"' not in text:
        end = text.index("\n", text.rindex("[ext_resource ")) + 1
        text = text[:end] + ext(kind, path, id_) + "\n" + text[end:]
    else:
        id_ = re.search(rf'path="res://{re.escape(path)}" id="([^"]+)"', text)[1]
    found = re.search(rf"^{field} = (?:Array\[[^\n]*?\]\()?\[(.*?)\]\)?$", text, re.M)
    if f'ExtResource("{id_}")' not in found[1]:
        text = text[:found.end(1)] + f', ExtResource("{id_}")' + text[found.end(1):]
    return text


def eyed(text, file, line):
    """Gli occhi dei tre disegni in data/config/eyes.tres."""
    for k, eyes in enumerate(line["eyes"], 1):
        ref, sub = f"s_{file}_{k}", f"e_{file}_{k}"
        spots = ", ".join(repr(v) for eye in eyes for v in eye)
        block = f'[sub_resource type="Resource" id="{sub}"]\nscript = ExtResource("2")\nsprite = ExtResource("{ref}")\neyes = PackedVector3Array({spots})\n\n'
        if f'id="{ref}"' not in text:
            end = text.index("\n", text.rindex("[ext_resource ")) + 1
            text = text[:end] + ext("Texture2D", f"art/sprites/{file}_{k}.png", ref) + "\n" + text[end:]
        text = re.sub(rf'\[sub_resource type="Resource" id="{sub}"\]\n.*?\n\n', "", text, flags=re.S)
        text = text.replace("[resource]", block + "[resource]", 1)
        if f'SubResource("{sub}")' not in text:
            text = re.sub(r"^(sprites = .*)\]\)$", rf'\1, SubResource("{sub}")])', text, flags=re.M)
    return text


def lists():
    """Gli elenchi del gioco in cui una linea nuova deve comparire."""
    paths = {name: ROOT / name for name in ("scenes/main.tscn", "data/config/roster.tres", "data/waves/fase_2.tres", "data/config/eyes.tres")}
    texts = {name: path.read_text(encoding="utf-8") for name, path in paths.items()}
    for file, line in LINES.items():
        for suffix in SUFFIX:
            texts["scenes/main.tscn"] = joined(texts["scenes/main.tscn"], "enemy_types", "Resource", f"data/enemies/{file}{suffix}.tres", f"enemy_{file}{suffix}")
        texts["data/config/roster.tres"] = joined(texts["data/config/roster.tres"], "monsters", "Resource", f"data/monsters/{file}.tres", file)
        texts["data/waves/fase_2.tres"] = joined(texts["data/waves/fase_2.tres"], "elites", "Resource", f"data/enemies/{file}_elite.tres", f"elite_{file}")
        texts["data/config/eyes.tres"] = eyed(texts["data/config/eyes.tres"], file, line)
    # Le scene di prova che vogliono un élite per linea.
    for name in ("test_elite", "test_elite_attacks", "test_pact_recruit"):
        path = ROOT / f"scenes/tests/{name}.tscn"
        text = path.read_text(encoding="utf-8")
        for file in LINES:
            text = joined(text, "enemy_types", "Resource", f"data/enemies/{file}_elite.tres", f"{file}_elite")
        paths[path.name], texts[path.name] = path, text
    return [(paths[name], text) for name, text in texts.items()]


def main():
    check = "--check" in sys.argv
    files = []
    for file, line in LINES.items():
        assert monster_values.IN_GAME.get(line["name"]) == file, f"{line['name']} non è in IN_GAME di monster_values.py"
        files += [monster_file(file, line)] + ([duel_file(file, line)] if line["duel"] is not None else []) + [enemy_file(file, line, k) for k in range(3)]
    files += lists()
    changed = [(path, text) for path, text in files if not path.exists() or path.read_text(encoding="utf-8") != text]
    for path, text in changed:
        print("da cambiare" if check else "scritto", path.relative_to(ROOT))
        if not check:
            path.write_text(text, encoding="utf-8")
    print(f"{len(LINES)} linee; file da cambiare: {len(changed)}")
    sys.exit(1 if check and changed else 0)


if __name__ == "__main__":
    main()
