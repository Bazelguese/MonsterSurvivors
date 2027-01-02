#!/usr/bin/env python3
"""Le squadre del duello di prova con le mosse a due scheletri (tasto M): scrive
data/duel/prova_miste_1.tres e prova_miste_2.tres; prova_falena.tres e
prova_gruppo_uno.tres, prova_gruppo_due.tres, prova_gruppo_tre.tres, prova_gruppo_quattro.tres, prova_gruppo_cinque.tres, prova_gruppo_sei.tres, prova_gruppo_sette.tres, prova_gruppo_otto.tres, prova_gruppo_nove.tres, prova_gruppo_dieci.tres, prova_gruppo_undici.tres e prova_gruppo_dodici.tres sono le squadre coi mostri nuovi (tools/line_data.py). Accanto a ogni mossa della
seconda serie c'è chi mette lo stato che lei cerca. Si cambiano qui."""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FERRET = ("furetto_mascherato", ["signatures/fleche", "fire/backdraft", "fire/pass_the_torch", "fire/lava_flow"])
MEDUSA = ("medusa_ciclope", ["signatures/maelstrom", "water/flash_flood", "water/ripple", "water/flotsam"])
TURTLE = ("tartaruga_cyborg", ["signatures/clamp_down", "metal/can_opener", "metal/shrapnel", "metal/whetstone"])
LEMUR = ("lemure", ["signatures/blow_a_fuse", "lightning/live_wire", "lightning/jump_start", "lightning/forked_lightning"])
SNAIL = ("lumaca_felce", ["signatures/unfurl", "nature/spore_burst", "nature/nectar_theft", "nature/taproot"])
MOLE = ("talpa_geode", ["signatures/undermine", "earth/mud_pack", "earth/boulder_toss", "body/stampede"])
BIRD = ("colibri_vortice", ["signatures/heartpiercer", "air/sirocco", "air/crosswind", "body/hit_and_run"])
BADGER = ("tasso_occhi", ["signatures/third_eye", "corruption/scapegoat", "body/chomp", "corruption/bloodletting"])
MOTH = ("falena", ["body/evil_eye", "signatures/doomlight", "signatures/harbinger", "fire/flare"])
SCOUT = ("tasso_occhi", ["signatures/third_eye", "signatures/ravage", "corruption/scapegoat", "corruption/miasma"])
SCARAB = ("scarabeo", ["signatures/heatseeker", "signatures/fire_lily", "metal/ironclad", "fire/hot_breath"])
PIKE = ("barracuda", ["signatures/coil_shot", "signatures/tide_cannon", "body/chomp", "water/water_jet"])
SPHINX = ("sfinge", ["signatures/gatekeeper", "signatures/khamsin", "earth/tremor", "body/wing_buffet"])
SHARK = ("squalo", ["signatures/pile_driver", "signatures/full_throttle", "water/ripple", "body/chomp"])
WORM = ("lombrico", ["signatures/buried_bolt", "signatures/glass_quake", "body/bodyguard", "lightning/static_pulse"])
RABBIT = ("coniglio", ["signatures/peekaboo", "signatures/last_laugh", "nature/spore_burst", "corruption/miasma"])
LION = ("leone", ["signatures/make_a_wish", "signatures/lions_tooth", "air/wind_shear", "nature/thorn_volley"])
RAM = ("agnello", ["signatures/hothead", "signatures/hardheaded", "body/head_on", "fire/flare"])
SCORPION = ("scorpione", ["signatures/ballast_drop", "signatures/lodestone", "metal/can_opener", "earth/tremor"])
BAT = ("pipistrello", ["signatures/talon_drop", "signatures/grim_visage", "body/shriek", "metal/bayonet_charge"])
AXOLOTL = ("axolotl", ["signatures/spare_gill", "signatures/gill_tide", "corruption/blight", "water/ripple"])
SEAHORSE = ("cavalluccio", ["signatures/snout_shot", "signatures/drifting_garden", "water/bubble_guard", "nature/spore_burst"])
DEER = ("cervo", ["signatures/velvet_rub", "signatures/shedding_bolt", "body/hoist", "lightning/static_pulse"])
SQUIRREL = ("scoiattolo", ["signatures/hair_trigger", "signatures/updraft_glide", "lightning/live_wire", "air/dust_devil"])
FRILL = ("clamidosauro", ["signatures/frill_fright", "signatures/corona_dash", "air/headwind", "fire/flare"])
ELEPHANT = ("elefante", ["signatures/clay_cast", "signatures/memory_lane", "earth/tremor", "body/bodyguard"])
PUFFER = ("pescepalla", ["signatures/puff_up", "signatures/hot_air", "water/bubble_guard", "fire/hot_breath"])
HOOPOE = ("upupa", ["signatures/rekindle", "signatures/full_bloom", "body/pinpoint", "fire/flare"])
ANT = ("formica", ["signatures/follow_the_leader", "signatures/crunch_time", "body/chomp", "earth/rampart"])
CUCKOO = ("cuculo", ["signatures/big_mouth", "signatures/empty_nest", "body/wing_buffet", "corruption/miasma"])
MARTIN = ("martin", ["signatures/deep_dive", "signatures/hall_of_mirrors", "body/pinpoint", "metal/caltrops"])
PORCUPINE = ("istrice", ["signatures/pins_and_needles", "signatures/bolt_from_the_blue", "metal/hedgehog", "lightning/live_wire"])
FIREFLY = ("lucciola", ["signatures/spotlight", "signatures/lights_out", "body/eye_beam", "lightning/quick_charge"])
CHEETAH = ("ghepardo", ["signatures/hot_pursuit", "signatures/burnout", "body/chomp", "fire/fan_the_flames"])
FROG = ("rana", ["signatures/deep_breath", "signatures/eye_of_the_storm", "water/bubble_guard", "water/ripple"])
VULTURE = ("gipeto", ["signatures/bone_to_pick", "signatures/bare_bones", "body/pinpoint", "corruption/miasma"])
GRUB = ("bruco", ["signatures/all_wrapped_up", "signatures/cutting_edge", "metal/ironclad", "metal/can_opener"])
CRICKET = ("grillo", ["signatures/ringside", "signatures/face_the_music", "body/head_on", "fire/fan_the_flames"])
MANTIS = ("canocchia", ["signatures/punch_drunk", "signatures/burst_your_bubble", "body/flurry", "water/bubble_guard"])
CASSOWARY = ("casuario", ["signatures/break_new_ground", "signatures/no_stone_unturned", "body/rend", "earth/ground_pound"])
CACTUS = ("cactus", ["signatures/family_ties", "signatures/chip_off_the_old_block", "nature/bramble_patch", "nature/nectar_theft"])
SQUID = ("calamaro", ["signatures/fly_by_night", "signatures/perfect_storm", "body/hit_and_run", "air/downdraft"])
ANGLER = ("rana_pescatrice", ["signatures/hook_line_and_sinker", "signatures/bigger_fish_to_fry", "body/chomp", "lightning/quick_charge"])
CHITON = ("chitone", ["signatures/scratch_the_surface", "signatures/get_the_ball_rolling", "body/backlash", "metal/coup_de_grace"])
WASP = ("vespa", ["signatures/lead_by_the_nose", "signatures/straight_to_the_point", "body/pinpoint", "metal/tripwire"])
FLATWORM = ("planaria", ["signatures/joined_at_the_hip", "signatures/off_with_her_head", "body/eye_beam", "corruption/bloodletting"])
FRIGATE = ("fregata", ["signatures/daylight_robbery", "signatures/cough_it_up", "body/whiplash", "fire/fan_the_flames"])
DIVER = ("ragno", ["signatures/in_over_your_head", "signatures/take_the_plunge", "body/grapple", "water/bubble_guard"])
WHALE = ("megattera", ["signatures/turn_the_tide", "signatures/swallow_whole", "body/shriek", "water/bubble_guard"])
CRAB = ("granchio", ["signatures/a_line_in_the_sand", "signatures/castles_in_the_air", "body/battering_ram", "body/bodyguard"])
JUMPER = ("ratto_canguro", ["signatures/bite_the_dust", "signatures/by_leaps_and_bounds", "body/whiplash", "earth/crystal_shower"])
SNAKE = ("serpente", ["signatures/pearls_before_swine", "signatures/come_full_circle", "body/hoist", "air/headwind"])
GECKO = ("geco", ["signatures/high_five", "signatures/opposites_attract", "lightning/live_wire", "body/rend"])
STAR = ("stella_canestro", ["signatures/with_open_arms", "signatures/bite_off_more_than_you_can_chew", "corruption/blight", "body/feast"])
DEVIL = ("diavolo", ["signatures/thorn_in_the_side", "signatures/heads_or_tails", "body/bodyguard", "nature/taproot"])
SQUADS = {"prova_miste_1": ([FERRET, MEDUSA, TURTLE, LEMUR], [SNAIL, MOLE]), "prova_miste_2": ([SNAIL, MOLE, BIRD, BADGER], [FERRET, MEDUSA]),
          "prova_falena": ([MOTH, SCOUT, FERRET, LEMUR], [MEDUSA, TURTLE]),
          "prova_gruppo_uno": ([SPHINX, SCARAB, PIKE, FERRET], [MOTH, TURTLE]),
          "prova_gruppo_due": ([LION, RABBIT, SHARK, WORM], [BIRD, TURTLE]),
          "prova_gruppo_tre": ([RAM, SCORPION, BAT, AXOLOTL], [LION, LEMUR]),
          "prova_gruppo_quattro": ([FRILL, DEER, SQUIRREL, SEAHORSE], [WORM, SHARK]),
          "prova_gruppo_cinque": ([ELEPHANT, HOOPOE, PUFFER, ANT], [SEAHORSE, FERRET]),
          "prova_gruppo_sei": ([CUCKOO, PORCUPINE, FIREFLY, MARTIN], [MEDUSA, FERRET]),
          "prova_gruppo_sette": ([CHEETAH, FROG, VULTURE, GRUB], [MEDUSA, FERRET]),
          "prova_gruppo_otto": ([CRICKET, MANTIS, CASSOWARY, DEVIL], [MEDUSA, FERRET]),
          "prova_gruppo_nove": ([CACTUS, SQUID, ANGLER, CHITON], [MEDUSA, FERRET]),
          "prova_gruppo_dieci": ([WASP, FLATWORM, FRIGATE, DIVER], [MEDUSA, FERRET]),
          "prova_gruppo_undici": ([CRAB, JUMPER, WHALE, SNAKE], [MEDUSA, FERRET]),
          "prova_gruppo_dodici": ([GECKO, STAR, FERRET, LEMUR], [MEDUSA, TURTLE])}


def write(name, field, bench):
    refs, subs, names = [], [], []
    for n, (monster, moves) in enumerate(field + bench):
        refs.append(f'[ext_resource type="Resource" path="res://data/monsters/{monster}.tres" id="m{n}"]')
        refs += [f'[ext_resource type="Resource" path="res://data/moves/{move}.tres" id="m{n}_{k}"]' for k, move in enumerate(moves)]
        subs += [f'[sub_resource type="Resource" id="fighter_{n}"]', 'script = ExtResource("2")', f'monster = ExtResource("m{n}")', "stage = 3",
                 "power_multiplier = 2.0", 'moves = Array[ExtResource("3")]([%s])' % ", ".join(f'ExtResource("m{n}_{k}")' for k in range(len(moves))), ""]
        names.append(f'SubResource("fighter_{n}")')
    out = ['[gd_resource type="Resource" script_class="DuelSetup" format=3]', "",
           '[ext_resource type="Script" path="res://scripts/resources/duel_setup.gd" id="1"]',
           '[ext_resource type="Script" path="res://scripts/resources/duel_fighter.gd" id="2"]',
           '[ext_resource type="Script" path="res://scripts/resources/technique_data.gd" id="3"]'] + refs + [""] + subs + [
           "[resource]", 'script = ExtResource("1")',
           'fighters = Array[ExtResource("2")]([%s])' % ", ".join(names[:len(field)]),
           'reserve = Array[ExtResource("2")]([%s])' % ", ".join(names[len(field):]),
           "level = 14", "tamer_hp = 100", "tamer_max_hp = 100", "focus = 100.0", "all_out_charge = 60.0"]
    (ROOT / f"data/duel/{name}.tres").write_text("\n".join(out) + "\n", encoding="utf-8")


for name, (field, bench) in SQUADS.items():
    write(name, field, bench)
print("Squadre di prova scritte:", ", ".join(SQUADS))
