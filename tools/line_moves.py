#!/usr/bin/env python3
"""Le firme delle linee entrate dopo la falena (docs/nuovo_sistema/firme.md): scarabeo,
barracuda, sfinge e il secondo gruppo (squalo, lombrico, coniglio, leone), il terzo (montone, scorpione, pipistrello, axolotl), il quarto (cavalluccio, cervo, scoiattolo, clamidosauro), il quinto (elefante, pesce palla, upupa, formica), il sesto (cuculo, martin pescatore, istrice, lucciola), il settimo (ghepardo, rana che medita, gipeto, bruco di ferro), l'ottavo (grillo, canocchia, casuario, diavolo spinoso), il nono (cactus, calamaro volante, rana pescatrice, chitone), il decimo (vespa, planaria, fregata, ragno palombaro), l'undicesimo (megattera, granchio scultore, ratto canguro, serpente delle correnti), il dodicesimo (geco, stella canestro). Numeri e frasi, dell'orda e del duello, si cambiano nelle tabelle qui
sotto e si rilancia

    python3 tools/line_moves.py            scrive i file
    python3 tools/line_moves.py --check    controlla e basta

Scrive data/moves/signatures/ e data/duel_moves/signatures/. Tiene quello che scrivono gli
altri strumenti (disegni, trains, scheletri, apertura). I numeri sono segnaposto.
"""
import sys

from common_moves import ROOT, SHEETS, enum_of, kept, value
from mixed_moves import CIRCLE, CONE, LINE, NO_AIM, PHYSICAL, pieces

LIGHT, MEDIUM, HEAVY = 0, 1, 2
PREPARE, PUSH, CLOSE = 0, 1, 2
BURN, SLOW, UNBALANCED, WEAKENED, CONFUSED, CHARGED, ARMOR_BROKEN, CORRUPTED = range(1, 9)
DEFENDS, ASSISTS, DEFLECTS, RESCUES = range(4)
WHEN = enum_of("scripts/resources/duel_move_bonus.gd", "When")
ALL = -1

# File: (nome, elemento, carattere, numeri).
MOVES = {
    "heatseeker": ("Heatseeker", "metal", "hook", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=14.0, radius=2.6, damage=14.0, cooldown=9.0, dash_speed=30.0, leap_height=1.8,
        leaves_element_state=False, seeks_burning=20.0, drinks_burn=1.0, stays_seconds=4.0, effect="LEAP_AND_BURN")),
    "fire_lily": ("Fire Lily", "fire", "snowball", dict(
        shape=NO_AIM, radius=2.6, damage=16.0, cooldown=13.0, burn_damage_per_second=4.0, burn_seconds=4.0, burn_head_start=3,
        gauge_spend=ALL, gauge_text="spende tutto il calore", gauge_damage_bonus=2.0, gauge_area_bonus=1.0, effect="DAMAGE")),
    "coil_shot": ("Coil Shot", "lightning", "hook", dict(
        shape=LINE, attack_range=16.0, width=0.9, damage=11.0, cooldown=1.5,
        gauge_spend=1, gauge_needs=1, gauge_text="spende un anello", effect="DAMAGE")),
    "tide_cannon": ("Tide Cannon", "water", "snowball", dict(
        shape=LINE, attack_range=16.0, width=1.5, damage=14.0, cooldown=14.0, end_burst=1.5, end_burst_damage=1.0, end_burst_sheet="tide_burst",
        gauge_spend=ALL, gauge_text="spende tutti gli anelli", gauge_damage_bonus=2.0, gauge_area_bonus=0.5, effect="DAMAGE")),
    "gatekeeper": ("Gatekeeper", "earth", "helper", dict(
        shape=NO_AIM, from_tamer=True, radius=2.6, damage=0.0, cooldown=14.0, duration=4.0, stun_seconds=2.0, petrifies=True, leaves_element_state=False,
        gauge_spend=ALL, gauge_text="spende tutti i sigilli", gauge_seconds_bonus=1.5, effect="WARD")),
    "khamsin": ("Khamsin", "air", "opener", dict(
        shape=NO_AIM, from_tamer=True, radius=2.4, damage=0.0, cooldown=22.0, duration=3.0, knockback_distance=1.6, confuse_seconds=3.0,
        gauge_spend=ALL, gauge_text="spende tutti i sigilli", gauge_seconds_bonus=1.0, gauge_area_bonus=0.6, effect="WARD")),
    "pile_driver": ("Pile Driver", "metal", "closer", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=9.0, radius=1.8, damage=22.0, cooldown=8.0, dash_speed=26.0, leap_height=2.6,
        gauge_spend=ALL, gauge_text="spende tutta la pressione", gauge_damage_bonus=1.25, gauge_area_bonus=0.5, effect="LEAP_AND_BURN")),
    "full_throttle": ("Full Throttle", "water", "helper", dict(
        shape=CONE, attack_range=4.5, angle_degrees=60.0, damage=0.0, cooldown=24.0, leaves_mark=False, slow_fraction=0.5, slow_seconds=3.0, blows_behind=True,
        gauge_gain=5.0, gauge_over=5.0, gauge_over_seconds=8.0, effect="DAMAGE")),
    "buried_bolt": ("Buried Bolt", "lightning", "hook", dict(
        shape=NO_AIM, radius=8.0, hit_radius=0.55, damage=12.0, cooldown=5.0, picks=0,
        gauge_spend=ALL, gauge_needs=1, gauge_text="spende tutti gli anelli: un fulmine l'uno", effect="SCATTER")),
    "glass_quake": ("Glass Quake", "earth", "domino", dict(
        damage_class=PHYSICAL, shape=NO_AIM, radius=2.2, damage=16.0, cooldown=15.0,
        gauge_text="cresce con gli anelli accesi, e non li spegne", gauge_damage_bonus=0.8, gauge_area_bonus=0.9, effect="DAMAGE")),
    "peekaboo": ("Peekaboo", "nature", "helper", dict(
        shape=NO_AIM, from_tamer=True, radius=2.0, damage=0.0, cooldown=9.0, weaken_fraction=0.6, weaken_seconds=6.0,
        gauge_spend=ALL, gauge_text="chiude il sorriso", gauge_area_bonus=1.5, effect="WARD")),
    "last_laugh": ("Last Laugh", "corruption", "harvest", dict(
        shape=NO_AIM, from_tamer=True, radius=3.6, damage=7.0, cooldown=26.0, duration=6.0, hit_radius=0.7, stings_every=0.4, sting_sheet="tail_sting",
        gauge_gain=5.0, gauge_text="spalanca il sorriso", effect="WARD")),
    "make_a_wish": ("Make a Wish", "air", "opener", dict(
        shape=NO_AIM, from_tamer=True, radius=16.0, hit_radius=1.0, damage=0.0, cooldown=22.0, confuse_seconds=3.0, picks=1, plants_seeds=True, full_heal=0.1,
        gauge_spend=ALL, gauge_needs=1, effect="SCATTER")),
    "lions_tooth": ("Lion’s Tooth", "nature", "blaster", dict(
        shape=NO_AIM, from_tamer=True, radius=16.0, hit_radius=1.0, damage=13.0, cooldown=20.0, weaken_fraction=0.7, weaken_seconds=5.0, picks=2, pick_count=5, effect="SCATTER")),
    "hothead": ("Hothead", "fire", "snowball", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=8.0, radius=1.6, damage=16.0, cooldown=8.0, dash_speed=26.0, leap_height=0.0, charges=True,
        gauge_spend=ALL, gauge_text="spende tutta la rabbia", gauge_damage_bonus=1.25, gauge_area_bonus=0.5, effect="LEAP_AND_BURN")),
    "hardheaded": ("Hardheaded", "earth", "pivot", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=9.0, radius=1.8, damage=0.0, cooldown=16.0, duration=5.0, leaves_mark=False,
        wall_in_person=True, barrier_life=1.0, barrier_thickness=0.9, effect="DAMAGE")),
    "ballast_drop": ("Ballast Drop", "earth", "snowball", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=6.0, radius=1.5, damage=16.0, cooldown=9.0, scrap_seconds=8.0,
        gauge_spend=ALL, gauge_text="spende tutti i pezzi", gauge_per_unit=True, gauge_damage_bonus=0.12, gauge_area_bonus=0.07, effect="DAMAGE")),
    "lodestone": ("Lodestone", "metal", "pivot", dict(
        shape=NO_AIM, radius=4.0, damage=0.0, cooldown=14.0, duration=4.0, pull_speed=2.4, vortex_state=True, pulls_to_self=True, recall_damage=6.0,
        gauge_text="cresce coi pezzi, senza spenderli", gauge_per_unit=True, gauge_area_bonus=0.07, effect="PULL")),
    "talon_drop": ("Talon Drop", "metal", "blaster", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=10.0, radius=1.9, damage=11.0, cooldown=8.0, dash_speed=22.0, leap_height=3.0, prey_damage=1.6,
        gauge_spend=ALL, gauge_text="cade con tutte le prede", gauge_per_unit=True, gauge_damage_bonus=0.6, effect="LEAP_AND_BURN")),
    "grim_visage": ("Grim Visage", "corruption", "harvest", dict(
        shape=CONE, attack_range=6.0, angle_degrees=80.0, damage=0.0, cooldown=24.0, terror_seconds=3.0, leaves_mark=False, prey_focus=8.0,
        gauge_spend=ALL, gauge_text="divora tutte le prede", effect="DAMAGE")),
    "spare_gill": ("Spare Gill", "corruption", "helper", dict(
        damage_class=PHYSICAL, shape=NO_AIM, from_tamer=True, radius=3.4, hit_radius=0.6, damage=7.0, cooldown=4.0, duration=6.0, stings_every=1.0, sting_sheet="gill_bite", graft_seconds=10.0,
        gauge_spend=1, gauge_needs=1, gauge_text="stacca una branchia", effect="WARD")),
    "gill_tide": ("Gill Tide", "water", "sap", dict(
        shape=NO_AIM, from_tamer=True, radius=3.6, damage=0.0, cooldown=26.0, slow_fraction=0.5, slow_seconds=4.0, heal_fraction=0.05, heal_per_missing=0.8,
        gauge_gain=6.0, gauge_text="le branchie ricrescono tutte", effect="HEAL_AND_SCALD")),
    "snout_shot": ("Snout Shot", "water", "hook", dict(
        shape=LINE, attack_range=13.0, width=0.75, damage=8.0, cooldown=4.0, second_eye=True, effect="DAMAGE")),
    "drifting_garden": ("Drifting Garden", "nature", "helper", dict(
        shape=CIRCLE, attack_range=11.0, radius=1.7, damage=0.0, cooldown=13.0, duration=6.0, weaken_fraction=0.4, state_inside_only=True, one_per_monster=True,
        second_eye=True, tally="GARDEN_WEAKENED", effect="DAMAGE_AND_BURN")),
    "velvet_rub": ("Velvet Rub", "nature", "helper", dict(
        shape=NO_AIM, radius=2.8, damage=0.0, cooldown=6.0, weaken_fraction=0.4, weaken_seconds=5.0,
        gauge_gain=2.0, gauge_per_unit=True, gauge_area_bonus=0.1, gauge_text="+2 punte; più larga del 10% per punta", effect="DAMAGE")),
    "shedding_bolt": ("Shedding Bolt", "lightning", "domino", dict(
        shape=CIRCLE, attack_range=13.0, radius=1.2, damage=13.0, cooldown=9.0, chain_range=4.5, gauge_jumps=True, chain_returns=True,
        gauge_spend=ALL, gauge_needs=1, gauge_text="spende tutte le punte: un salto l'una", effect="CHAIN")),
    "hair_trigger": ("Hair Trigger", "lightning", "blaster", dict(
        shape=NO_AIM, radius=6.5, hit_radius=0.6, damage=9.0, cooldown=5.0, picks=3, pick_count=5, pick_full=25,
        gauge_spend=ALL, gauge_text="spende tutto il pelo: da 5 a 25 nemici", effect="SCATTER")),
    "updraft_glide": ("Updraft Glide", "air", "helper", dict(
        shape=LINE, attack_range=11.0, width=2.2, damage=0.0, cooldown=9.0, dash_speed=10.0, passes_walls=True, glide_height=0.9, effect="DASH")),
    "frill_fright": ("Frill Fright", "air", "opener", dict(
        shape=CONE, attack_range=5.5, angle_degrees=100.0, damage=0.0, cooldown=9.0, terror_seconds=2.5, knockback_distance=1.6, leaves_element_state=False,
        opens_seconds=8.0, gauge_gain=1.0, gauge_text="apre il collare", effect="KNOCKBACK")),
    "corona_dash": ("Corona Dash", "fire", "hook", dict(
        shape=NO_AIM, from_tamer=True, radius=2.9, damage=3.0, cooldown=16.0, duration=6.0, ring_hole=0.68, laps_tamer=True, tally="RING_BURNED",
        gauge_spend=ALL, gauge_area_bonus=0.5, gauge_text="col collare aperto è più largo, e lo chiude", effect="WARD")),
    "clay_cast": ("Clay Cast", "earth", "helper", dict(
        shape=CIRCLE, attack_range=9.0, radius=2.4, damage=0.0, cooldown=8.0, casts_print=True, effect="DAMAGE")),
    "memory_lane": ("Memory Lane", "water", "harvest", dict(
        shape=NO_AIM, radius=60.0, damage=15.0, cooldown=18.0, picks=5, pick_count=5,
        gauge_spend=ALL, gauge_needs=1, gauge_text="usa tutte le impronte", effect="SCATTER")),
    "puff_up": ("Puff Up", "water", "opener", dict(
        damage_class=PHYSICAL, shape=NO_AIM, radius=3.0, damage=3.0, cooldown=10.0, knockback_distance=3.0, swell_seconds=6.0, effect="KNOCKBACK")),
    "hot_air": ("Hot Air", "fire", "domino", dict(
        damage_class=PHYSICAL, shape=LINE, attack_range=8.0, width=0.9, damage=9.0, cooldown=9.0, dash_speed=22.0, bounces=2, bounces_each=4, bounce_reach=7.0,
        gauge_spend=ALL, gauge_text="spende tutta la paura: 4 rimbalzi in più a grado", effect="BALLOON")),
    "rekindle": ("Rekindle", "fire", "harvest", dict(
        shape=NO_AIM, radius=60.0, hit_radius=1.5, damage=14.0, cooldown=9.0, picks=4, pick_count=1,
        gauge_spend=ALL, gauge_needs=1, gauge_text="usa tutta la cenere", effect="SCATTER")),
    "full_bloom": ("Full Bloom", "nature", "sap", dict(
        shape=NO_AIM, radius=60.0, hit_radius=1.8, damage=0.0, cooldown=20.0, picks=4, pick_count=1, bloom_seconds=10.0, bloom_tamer=0.02, bloom_monster=0.05,
        gauge_spend=ALL, gauge_needs=1, gauge_text="usa tutta la cenere", effect="SCATTER")),
    "follow_the_leader": ("Follow the Leader", "nature", "helper", dict(
        shape=CIRCLE, attack_range=14.0, radius=1.4, damage=0.0, cooldown=22.0, duration=6.0, rally_haste=0.5, rally_worth=2.0,
        leaves_mark=False, leaves_element_state=False, effect="RALLY")),
    "crunch_time": ("Crunch Time", "earth", "closer", dict(
        damage_class=PHYSICAL, shape=NO_AIM, attack_range=9.0, radius=0.6, damage=24.0, cooldown=9.0, dash_speed=26.0, seeks_prey=True, prey_head_start=3,
        leaves_element_state=False, gauge_spend=ALL, gauge_per_unit=True, gauge_damage_bonus=0.15, gauge_text="spende i punti d'odore", effect="DAMAGE")),
    "big_mouth": ("Big Mouth", "corruption", "helper", dict(
        shape=NO_AIM, radius=5.0, damage=0.0, cooldown=11.0, fool_seconds=4.0, fool_elite_seconds=1.5, effect="DAMAGE")),
    "empty_nest": ("Empty Nest", "air", "blaster", dict(
        damage_class=PHYSICAL, shape=CONE, attack_range=9.0, angle_degrees=70.0, damage=16.0, cooldown=11.0, knockback_distance=2.5, flings_fooled=True, fling_elite=1.5,
        leaves_element_state=False, effect="KNOCKBACK")),
    "deep_dive": ("Deep Dive", "air", "snowball", dict(
        damage_class=PHYSICAL, shape=NO_AIM, attack_range=60.0, radius=2.0, damage=16.0, cooldown=9.0, dash_speed=26.0, leap_height=2.8, seeks_shoal=True,
        crowd_growth=0.05, crowd_growth_max=1.0, crowd_elite=5, leaves_element_state=False, effect="LEAP_AND_BURN")),
    "hall_of_mirrors": ("Hall of Mirrors", "metal", "helper", dict(
        shape=NO_AIM, attack_range=60.0, radius=2.0, damage=0.0, cooldown=20.0, duration=6.0, seeks_shoal=True, mirror_share=0.4, effect="DAMAGE")),
    "pins_and_needles": ("Pins and Needles", "metal", "opener", dict(
        damage_class=PHYSICAL, shape=NO_AIM, radius=3.4, damage=5.0, cooldown=5.0, plants_quills=2, quills_small=1, effect="DAMAGE")),
    "bolt_from_the_blue": ("Bolt from the Blue", "lightning", "hook", dict(
        shape=NO_AIM, radius=60.0, hit_radius=1.1, damage=13.0, cooldown=18.0, picks=6, pick_count=1, quill_bonus=0.2, quill_first=2.0, gauge_needs=1, effect="SCATTER")),
    "spotlight": ("Spotlight", "lightning", "opener", dict(
        shape=CIRCLE, attack_range=12.0, radius=2.4, damage=0.0, cooldown=8.0, dazzle_seconds=4.0, dazzle_elite_seconds=2.0, lit_area=1.5, effect="DAMAGE")),
    "lights_out": ("Lights Out", "corruption", "harvest", dict(
        damage_class=PHYSICAL, shape=NO_AIM, radius=6.0, hit_radius=0.9, damage=12.0, cooldown=9.0, picks=7, pick_count=8, dark_picks=16, effect="SCATTER")),
    "hot_pursuit": ("Hot Pursuit", "fire", "domino", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=60.0, radius=0.7, damage=4.0, cooldown=11.0, dash_speed=20.0, single_target=True,
        chase_least=2, chase_most=12, chase_first=0.42, chase_last=0.13, chase_reach=6.0,
        gauge_spend=ALL, gauge_text="spende tutto il fiato, da 2 a 12 morsi", effect="CHASE")),
    "burnout": ("Burnout", "lightning", "blaster", dict(
        shape=NO_AIM, radius=2.3, damage=11.0, cooldown=10.0, tired_least=0.5, tired_most=2.5, tired_area=0.6, refills_to=0.8,
        gauge_text="", effect="DAMAGE")),
    "deep_breath": ("Deep Breath", "water", "pivot", dict(
        shape=NO_AIM, damage=0.0, cooldown=45.0, duration=5.0, recharge_speed=2.0, boost_others_only=True, full_readies=True, leaves_mark=False,
        gauge_text="non spende i punti", gauge_per_unit=True, gauge_seconds_bonus=0.2, effect="SQUAD_BOOST")),
    "eye_of_the_storm": ("Eye of the Storm", "air", "snowball", dict(
        shape=NO_AIM, radius=4.2, damage=2.5, cooldown=20.0, duration=3.0, ring_hole=0.5, hit_radius=0.0, stings_every=0.5, whirl_speed=5.0,
        slow_fraction=0.5, slow_seconds=1.0, leaves_element_state=False,
        gauge_text="non spende i punti", gauge_per_unit=True, gauge_seconds_bonus=0.3334, gauge_area_bonus=0.06, effect="WARD")),
    "bone_to_pick": ("Bone to Pick", "corruption", "harvest", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=15.0, radius=0.7, damage=20.0, cooldown=9.0, dash_speed=24.0, leap_height=2.6, single_target=True, marks_trophy=True,
        corrupt_seconds=10.0, gauge_text="non spende i trofei", gauge_per_unit=True, gauge_damage_bonus=0.3, effect="LEAP_AND_BURN")),
    "bare_bones": ("Bare Bones", "earth", "helper", dict(
        shape=NO_AIM, damage=0.0, cooldown=30.0, duration=12.0, bones_tamer=2, leaves_mark=False, leaves_element_state=False,
        gauge_needs=1, gauge_text="un osso per trofeo", effect="BONES")),
    "all_wrapped_up": ("All Wrapped Up", "nature", "helper", dict(
        shape=CIRCLE, attack_range=10.0, radius=2.6, damage=0.0, cooldown=12.0, wraps=True, effect="DAMAGE")),
    "cutting_edge": ("Cutting Edge", "metal", "blaster", dict(
        damage_class=PHYSICAL, shape=NO_AIM, radius=60.0, hit_radius=0.7, damage=24.0, cooldown=18.0, picks=8, pick_count=1, butterfly_seconds=6.0, butterfly_share=0.2,
        gauge_needs=1, gauge_text="", effect="SCATTER")),
    "ringside": ("Ringside", "fire", "opener", dict(
        shape=CIRCLE, attack_range=11.0, radius=3.0, damage=0.0, cooldown=12.0, dash_speed=20.0, leap_height=2.4, watch_seconds=4.0, watch_most=12,
        leaves_element_state=False, effect="LEAP_AND_BURN")),
    "face_the_music": ("Face the Music", "fire", "snowball", dict(
        shape=CONE, attack_range=8.0, angle_degrees=90.0, damage=16.0, cooldown=11.0, burn_damage_per_second=4.0, burn_seconds=4.0, flees_below=0.35, terror_seconds=2.5,
        gauge_text="tutte le vittorie, senza spenderle", gauge_per_unit=True, gauge_damage_bonus=0.25, effect="DAMAGE")),
    "punch_drunk": ("Punch-Drunk", "water", "domino", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=8.0, radius=0.8, damage=12.0, cooldown=8.0, dash_speed=24.0, leap_height=0.3, single_target=True,
        slow_fraction=0.4, slow_seconds=4.0, plants_bubbles=3, reels_seconds=4.0, effect="LEAP_AND_BURN")),
    "burst_your_bubble": ("Burst Your Bubble", "water", "blaster", dict(
        shape=NO_AIM, radius=60.0, hit_radius=1.2, damage=13.0, cooldown=14.0, picks=9, pick_count=1, again_share=0.5,
        gauge_needs=1, gauge_text="", effect="SCATTER")),
    "break_new_ground": ("Break New Ground", "earth", "opener", dict(
        damage_class=PHYSICAL, shape=LINE, attack_range=9.0, width=1.8, damage=0.0, cooldown=10.0, dash_speed=20.0, knockback_distance=1.6,
        unbalance_seconds=6.0, digs_stones=3, effect="DASH")),
    "no_stone_unturned": ("No Stone Unturned", "earth", "blaster", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=14.0, radius=1.4, damage=18.0, cooldown=12.0, again_share=0.5,
        gauge_needs=1, gauge_text="", effect="STONES")),
    "thorn_in_the_side": ("Thorn in the Side", "nature", "harvest", dict(
        shape=CIRCLE, attack_range=12.0, radius=0.8, damage=0.0, cooldown=9.0, single_target=True, weaken_fraction=0.3, weaken_seconds=3.0,
        thorn_seconds=10.0, thorn_damage=12.0, thorn_reach=5.0, effect="DAMAGE")),
    "heads_or_tails": ("Heads or Tails", "nature", "closer", dict(
        damage_class=PHYSICAL, shape=NO_AIM, radius=3.2, damage=20.0, cooldown=15.0, fuse_seconds=2.0, lure_radius=7.5, tired_least=1.0, tired_most=2.0, refills_to=1.0,
        gauge_text="", effect="DAMAGE")),
    "family_ties": ("Family Ties", "nature", "domino", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=12.0, radius=2.2, damage=4.0, cooldown=11.0, weaken_fraction=0.3, weaken_seconds=4.0,
        effect="CALL_HOME")),
    "chip_off_the_old_block": ("Chip off the Old Block", "nature", "blaster", dict(
        damage_class=PHYSICAL, shape=NO_AIM, radius=60.0, hit_radius=2.0, damage=17.0, cooldown=13.0, picks=10, pick_count=1, again_share=0.5,
        gauge_text="", effect="SCATTER")),
    "fly_by_night": ("Fly-by-Night", "air", "opener", dict(
        shape=LINE, attack_range=13.0, width=1.6, damage=5.0, cooldown=11.0, dash_speed=26.0, dazzle_seconds=2.0,
        dark_wake_seconds=8.0, dark_wake_width=1.7, slow_fraction=0.3, slow_seconds=2.0, effect="DASH")),
    "perfect_storm": ("Perfect Storm", "air", "harvest", dict(
        shape=NO_AIM, radius=60.0, hit_radius=3.0, damage=15.0, cooldown=14.0, again_share=0.5, pull_speed=7.0, duration=1.5,
        gauge_needs=1, gauge_spend=ALL, gauge_text="spegne tutte le scie", effect="STORM")),
    "hook_line_and_sinker": ("Hook, Line and Sinker", "lightning", "anchor", dict(
        shape=CIRCLE, attack_range=12.0, radius=0.8, damage=6.0, cooldown=10.0, single_target=True, charge_seconds=6.0, wire_seconds=6.0, wire_reach=6.0,
        effect="DAMAGE")),
    "bigger_fish_to_fry": ("Bigger Fish to Fry", "lightning", "closer", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=12.0, radius=0.8, damage=26.0, cooldown=13.0, single_target=True, wire_bonus=0.35, next_bite_reach=8.0,
        gauge_spend=ALL, gauge_text="stacca tutti i fili", effect="DAMAGE")),
    "scratch_the_surface": ("Scratch the Surface", "metal", "opener", dict(
        damage_class=PHYSICAL, shape=CONE, attack_range=5.0, angle_degrees=120.0, damage=4.0, cooldown=9.0, armor_break_bonus=0.25, armor_break_seconds=6.0, scrapes=2,
        effect="DAMAGE")),
    "get_the_ball_rolling": ("Get the Ball Rolling", "metal", "snowball", dict(
        damage_class=PHYSICAL, shape=LINE, attack_range=9.0, width=1.5, damage=15.0, cooldown=13.0, dash_speed=18.0, roll_reach=9.0, again_share=0.5, gauge_per_unit=True,
        gauge_spend=ALL, gauge_text="spende tutta la limatura", effect="ROLL")),
    "lead_by_the_nose": ("Lead by the Nose", "metal", "helper", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=12.0, radius=0.8, damage=4.0, cooldown=10.0, single_target=True, opens_holes=True,
        lead_seconds=6.0, lead_range=9.0, lead_room=1.6, lead_elite=2.0, effect="DAMAGE")),
    "straight_to_the_point": ("Straight to the Point", "metal", "blaster", dict(
        damage_class=PHYSICAL, shape=LINE, attack_range=16.0, width=1.3, damage=13.0, cooldown=13.0, dash_speed=32.0, opens_holes=True,
        holed_damage=2.0, holed_returns=True, effect="DASH")),
    "joined_at_the_hip": ("Joined at the Hip", "corruption", "domino", dict(
        shape=CIRCLE, attack_range=11.0, radius=2.6, damage=4.0, cooldown=12.0, ties=3, tie_seconds=8.0, tie_share=0.5, life_price=0.08, effect="DAMAGE")),
    "off_with_her_head": ("Off with Her Head", "corruption", "closer", dict(
        damage_class=PHYSICAL, shape=NO_AIM, from_tamer=True, radius=9.0, hit_radius=1.3, damage=16.0, cooldown=16.0, picks=0, pick_count=3,
        life_paid=0.34, life_bonus=2.0, births_pieces=True, effect="SCATTER")),
    "daylight_robbery": ("Daylight Robbery", "fire", "opener", dict(
        shape=LINE, attack_range=13.0, width=1.8, damage=5.0, cooldown=11.0, dash_speed=26.0, steals_states=True, robs_every=20.0, carries_loot=True, effect="DASH")),
    "cough_it_up": ("Cough It Up", "fire", "closer", dict(
        shape=CONE, attack_range=7.0, angle_degrees=75.0, damage=14.0, cooldown=14.0, spits_states=True, gauge_spend=ALL, gauge_per_unit=True, gauge_damage_bonus=0.3,
        gauge_text="svuota la gola", effect="DAMAGE")),
    "in_over_your_head": ("In over Your Head", "water", "pivot", dict(
        shape=CIRCLE, attack_range=13.0, radius=2.2, damage=4.0, cooldown=11.0, slow_fraction=0.5, slow_seconds=3.0, effect="BELL")),
    "take_the_plunge": ("Take the Plunge", "water", "closer", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=11.0, radius=2.2, damage=13.0, cooldown=14.0, dash_speed=26.0, leap_height=3.0,
        seeks_bell=True, bell_wave=4.5, bell_push=3.0, bell_missing=0.6, gauge_spend=ALL, gauge_per_unit=True, gauge_damage_bonus=0.08,
        gauge_text="rompe la campana", effect="LEAP_AND_BURN")),
    "turn_the_tide": ("Turn the Tide", "water", "hook", dict(
        shape=NO_AIM, radius=8.0, damage=3.0, cooldown=10.0, knockback_distance=5.0, slow_fraction=0.5, slow_seconds=2.5, effect="TIDE")),
    "swallow_whole": ("Swallow Whole", "water", "closer", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=12.0, radius=2.6, damage=15.0, cooldown=14.0, dash_speed=24.0, crowd_growth=0.08, crowd_growth_max=1.0,
        swallow_seconds=0.8, tide_wide=1.7, tide_heal=0.06, effect="BURROW")),
    "a_line_in_the_sand": ("A Line in the Sand", "earth", "helper", dict(
        shape=CIRCLE, attack_range=11.0, radius=4.5, damage=0.0, cooldown=11.0, duration=8.0, unbalance_seconds=4.0, slow_fraction=0.5, slow_seconds=3.0,
        effect="SAND_LINE")),
    "castles_in_the_air": ("Castles in the Air", "earth", "blaster", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=14.0, radius=1.8, damage=15.0, cooldown=13.0, unbalance_seconds=5.0, throws_castle=True, sand_missing=0.6, fuse_seconds=0.45,
        gauge_spend=ALL, gauge_per_unit=True, gauge_damage_bonus=0.45, gauge_area_bonus=0.25, gauge_text="lancia il castello", effect="DAMAGE")),
    "bite_the_dust": ("Bite the Dust", "earth", "opener", dict(
        shape=CONE, attack_range=6.5, angle_degrees=80.0, damage=3.0, cooldown=9.0, dazzle_seconds=3.0, dazzle_elite_seconds=1.0, dazzle_elite_every=15.0,
        keeps_row=True, row_more=3, leaves_element_state=False, effect="DAMAGE")),
    "by_leaps_and_bounds": ("By Leaps and Bounds", "earth", "snowball", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=15.0, radius=2.2, damage=12.0, cooldown=12.0, dash_speed=26.0, leap_height=5.0, keeps_row=True, restarts_row=True,
        gauge_damage_bonus=2.0, gauge_text="non perde i rimbalzi", leaves_element_state=False, effect="LEAP_AND_BURN")),
    "pearls_before_swine": ("Pearls Before Swine", "air", "pivot", dict(
        shape=CIRCLE, attack_range=12.0, radius=3.0, damage=2.0, cooldown=12.0, duration=3.0, hangs=10, hangs_each=5, slow_fraction=0.5, slow_seconds=3.0,
        leaves_element_state=False, effect="PEARL_TOSS")),
    "come_full_circle": ("Come Full Circle", "air", "closer", dict(
        shape=NO_AIM, radius=8.0, width=1.4, damage=7.0, cooldown=15.0, dash_speed=34.0, slam_seconds=1.0, slam_share=2.0,
        gauge_spend=ALL, gauge_text="un giro per carica", leaves_element_state=False, effect="CIRCUIT")),
    "high_five": ("High Five", "lightning", "helper", dict(
        shape=NO_AIM, damage=0.0, cooldown=9.0, ally_target=1, duration=12.0, five_uses=1, leaves_mark=False, leaves_element_state=False, effect="HIGH_FIVE")),
    "opposites_attract": ("Opposites Attract", "lightning", "domino", dict(
        shape=NO_AIM, radius=60.0, hit_radius=1.1, damage=4.0, cooldown=14.0, picks=11, pick_count=1, clash_share=3.5, knockback_distance=4.0, gauge_needs=1, gauge_text="",
        effect="SCATTER")),
    "with_open_arms": ("With Open Arms", "corruption", "hook", dict(
        shape=CONE, attack_range=6.5, angle_degrees=110.0, damage=4.0, cooldown=12.0, duration=5.0, net_holds=8, slow_fraction=0.5, slow_seconds=1.0,
        effect="EMBRACE")),
    "bite_off_more_than_you_can_chew": ("Bite Off More Than You Can Chew", "corruption", "closer", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=9.0, radius=1.2, single_target=True, damage=11.0, cooldown=13.0, bite_growth=0.5, gift_times=2.0,
        full_seconds=6.0, effect="MOUTHFUL")),
}

# Nel duello: peso, ruolo, coreografia, frase intera, riga della lista, campi, condizioni,
# effetti e, per chi si usa anche in difesa, (etichetta, frase, pezzi).
DUEL = {
    "heatseeker": (MEDIUM, CLOSE, "ASSAULT", "Rompe l'armatura. Preparata, beve la bruciatura: una tacca a strato, fino a 3.",
                   "rompe l'armatura", dict(damage=26.0),
                   [dict(when="BURN", maximum=3, consumes=True, line_gain=1, gain_each=True, text_on="beve il fuoco: +{n} calore", text_off="se brucia si scalda")], [],
                   (DEFENDS, "Prende lui il colpo, −45%. Se il boss brucia, +1 calore.",
                    [("TAKE", dict(amount=0.45)), ("NOTCHES", dict(count=1, only_if=True, bonus=dict(when="BURN")))])),
    "fire_lily": (HEAVY, CLOSE, "ASSAULT", "Un'ondata di fuoco. Preparata, spende tutto il calore: ogni tacca aggiunge danno. Il boss resta a bruciare forte.",
                  "bruciatura: +{burning} strati", dict(damage=36.0, state_amount=3, notch_spend=ALL, notch_damage=0.12), [], []),
    "coil_shot": (LIGHT, PREPARE, "SHOT", "Spende un anello: ferisce il boss e gli lascia una carica, che scatta al colpo dopo.",
                  "lascia una carica", dict(damage=15.0, notch_spend=1, notch_needs=1), [], [],
                  (DEFLECTS, "Gli spara mentre attacca: −25%, 8 danni. Spende un anello.",
                   [("CUT", dict(amount=0.25)), ("DAMAGE", dict(amount=8.0)), ("NOTCHES", dict(count=-1))])),
    "tide_cannon": (HEAVY, CLOSE, "SHOT", "Una cannonata d'acqua. Preparata, spende tutti gli anelli: ognuno aggiunge danno. Il boss resta rallentato.",
                    "lo rallenta", dict(damage=34.0, notch_spend=ALL, notch_damage=0.14), [], []),
    "gatekeeper": (MEDIUM, PREPARE, "SUPPORT", "Per un turno il domatore prende metà danno. Spende tutti i sigilli: un turno in più l'uno.",
                   "domatore −{guard}%, turni: {turns}", dict(notch_spend=ALL), [], [("GUARD", dict(turns=1, amount=0.5, per_notch=1, on_tamer=True))],
                   (DEFLECTS, "La zampa del boss diventa di pietra: −40%. Se ha un sigillo lo spende: −80%.",
                    [("CUT", dict(amount=0.4, bonus=dict(when="LINE", multiply=1.0))), ("NOTCHES", dict(count=-1, only_if=True, bonus=dict(when="LINE")))])),
    "khamsin": (HEAVY, PREPARE, "SKY", "Il vento del deserto confonde il boss e lo avvicina alla caduta. Spende tutti i sigilli: ognuno fa durare la confusione un attacco in più.",
                "confuso, attacchi: {lasts}", dict(notch_spend=ALL), [], [("STATE", dict(tick_amount=1, per_notch=1)), ("SHOVE", dict())]),
    "pile_driver": (MEDIUM, CLOSE, "LEAP", "Il maglio cade sul boss e gli rompe l'armatura. Preparata, spende tutta la pressione: ogni tacca aggiunge danno.",
                    "rompe l'armatura", dict(damage=24.0, notch_spend=ALL, notch_damage=0.25), [], []),
    "full_throttle": (LIGHT, PREPARE, "SUPPORT", "+5 pressione, anche oltre il massimo, fino al prossimo giro. I getti spingono il boss e lo rallentano.",
                      "+5 pressione, fino a 10; rallentato", dict(), [],
                      [("OVERFILL", dict(count=5, maximum=5, turns=2)), ("SHOVE", dict()), ("STATE", dict(tick_amount=2))],
                      (RESCUES, "Porta via il bersaglio: −60%. +1 pressione.", [("CUT", dict(amount=0.6)), ("NOTCHES", dict(count=1))])),
    "buried_bolt": (LIGHT, PREPARE, "SKY", "Spende tutti gli anelli: un fulmine da sotto terra per ognuno. Il boss resta carico.",
                    "lascia una carica", dict(damage=6.0, notch_spend=ALL, notch_needs=1, notch_hits=True), [], []),
    "glass_quake": (HEAVY, CLOSE, "ASSAULT", "Cade lungo disteso e lo sbilancia. Preparata, ogni anello acceso aggiunge danno, e resta.",
                    "lo sbilancia", dict(damage=32.0, notch_spend=ALL, notch_keeps=True, notch_damage=0.12), [], [],
                    (DEFLECTS, "La terra trema e il boss inciampa: −33%, e un altro 5% per ogni anello acceso. Gli anelli restano.",
                     [("CUT", dict(amount=0.33, bonus=dict(when="LINE", per_count=0.05)))])),
    "peekaboo": (LIGHT, PREPARE, "ASSAULT", "Salta fuori e il boss, sorpreso, colpisce più piano. Il sorriso si chiude: ogni dente lo fa durare un turno in più.",
                 "indebolito, turni del boss: {lasts}", dict(notch_spend=ALL), [], [("STATE", dict(tick_amount=1, per_notch=1))],
                 (DEFLECTS, "Salta fuori all'ultimo momento e il boss esita: −33%, e un altro 10% per ogni dente. Il sorriso si chiude.",
                  [("CUT", dict(amount=0.33, bonus=dict(when="LINE", per_count=0.1))), ("NOTCHES", dict(count=-99))])),
    "last_laugh": (HEAVY, PREPARE, "PLACE", "Il sorriso si apre del tutto e ci resta. Per due turni, a ogni attacco del boss, il pungiglione lo colpisce e lo lascia corrotto.",
                   "+5 denti", dict(), [], [("TRAP", dict(damage=9.0, turns=2, always=True, tick_state=CORRUPTED, note="{sting} a ogni suo attacco, 2 turni"))]),
    "make_a_wish": (MEDIUM, PREPARE, "SHOT", "Soffia via tutti i semi e confonde il boss. Al giro dopo ognuno lo ferisce e lascia un fiore. Con 5 semi cura anche te.",
                    "confuso", dict(notch_spend=ALL, notch_needs=1, plants_seeds=True, full_heal=0.1), [], [("STATE", dict(tick_amount=1))],
                    (DEFLECTS, "Gli soffia i semi negli occhi: −45%. Ne spende uno.",
                     [("CUT", dict(amount=0.45, only_if=True, bonus=dict(when="LINE"))), ("NOTCHES", dict(count=-1))])),
    "lions_tooth": (HEAVY, CLOSE, "PLACE", "Un dente di leone morde e indebolisce il boss. Preparata, mordono tutti quelli a terra, e poi spariscono.",
                    "indebolito", dict(damage=13.0, flower_hits=True), [], []),
    "hothead": (MEDIUM, CLOSE, "ASSAULT", "Una testata e uno scoppio. Preparata, spende tutta la rabbia: più ce n'è, più fa male.",
                "", dict(damage=20.0, notch_spend=ALL, notch_damage=0.25), [], []),
    "hardheaded": (MEDIUM, PREPARE, "SUPPORT", "Si pianta davanti: prende lui a metà il prossimo attacco, e sbilancia il boss. +2 rabbia, e non parte da solo.",
                   "il prossimo attacco va su di lui, −50%, e sbilancia il boss; +2 rabbia", dict(), [],
                   [("TAUNT", dict(amount=0.5, tick_state=UNBALANCED)), ("SHOVE", dict())],
                   (DEFENDS, "Fa muro davanti al bersaglio: −55%. +1 rabbia.", [("CUT", dict(amount=0.55)), ("NOTCHES", dict(count=1))])),
    "ballast_drop": (MEDIUM, CLOSE, "SKY", "I pezzi gli piombano addosso e lo sbilanciano. Preparata, spende tutta la zavorra: ogni tacca, più danno.",
                     "lo sbilancia", dict(damage=22.0, notch_spend=ALL, notch_damage=0.25), [], []),
    "talon_drop": (MEDIUM, CLOSE, "LEAP", "Schegge dall'alto: gli rompono l'armatura. Preparata, le spende tutte: più danno l'una.",
                   "gli rompe l'armatura", dict(damage=24.0, notch_spend=ALL, notch_damage=0.25), [], [],
                   (RESCUES, "Afferra il compagno, lo porta in alto e lo rimette giù: −60%. Le schegge restano.", [("CUT", dict(amount=0.6))])),
    "grim_visage": (HEAVY, PREPARE, "SUPPORT", "La faccia sulle ali: il boss salta il prossimo attacco, mai due turni di fila, e resta corrotto. Divora le schegge: Focus per ognuna.",
                    "salta un attacco; corrotto", dict(rests=True, notch_spend=ALL, notch_focus=6.0, guard_note="in guardia: lo rallenta e basta"), [],
                    [("STUN", dict(terror=True)), ("STATE", dict(tick_state=CORRUPTED))]),
    "spare_gill": (LIGHT, PREPARE, "SHOT", "Stacca una branchia: il ciuffo morde il boss adesso e per altri 2 turni, e lo lascia corrotto.",
                   "morde adesso e per 2 turni; corrotto", dict(damage=9.0, notch_spend=1, notch_needs=1), [], [("LINGER", dict(turns=2, damage=6.0, tick_state=CORRUPTED)), ("SHOVE", dict())]),
    "gill_tide": (HEAVY, PREPARE, "SUPPORT", "Cura chi scegli, o lo rialza: di più per ogni branchia che manca, e poi tornano tutte. Il boss rallenta.",
                  "cura {heal}% chi scegli, o lo rialza; rallentato", dict(rests=True, refills=True), [], [("HEAL", dict(amount=0.12, per_missing=0.06, revives=True)), ("STATE", dict(tick_state=SLOW))],
                  (DEFENDS, "Un'onda davanti al bersaglio: −33%. Poi lo cura del 5%, e di un altro 4% per ogni branchia che manca.",
                   [("CUT", dict(amount=0.33)), ("HEAL", dict(amount=0.05, bonus=dict(when="LINE_MISSING", per_count=0.04)))])),
    "lodestone": (MEDIUM, PREPARE, "PLACE", "Tira il boss in avanti e gli rompe l'armatura. I pezzi tornano da lui: +2 zavorra.",
                  "gli rompe l'armatura; +2 zavorra", dict(rests=True), [], [("STATE", dict(tick_state=ARMOR_BROKEN)), ("SHOVE", dict())],
                  (DEFENDS, "Tira il colpo su di sé: ne prende il 33% in meno, e un altro 8% per ogni tacca di zavorra. I pezzi restano.",
                   [("TAKE", dict(amount=0.33, bonus=dict(when="LINE", per_count=0.08)))])),
    "snout_shot": (LIGHT, CLOSE, "SHOT", "Due getti: uno ferisce il boss e lo rallenta, l'altro gli bagna la zampa. Il suo prossimo attacco fa il 20% in meno.",
                   "rallentato; il prossimo attacco −{weak}%", dict(damage=12.0), [], [("WEAKEN", dict(amount=0.2))]),
    "drifting_garden": (MEDIUM, PREPARE, "PLACE", "Due ciuffi di alghe gli crescono sotto e si avvolgono alle zampe: resta indebolito per due turni.",
                        "indebolito, turni del boss: {lasts}", dict(), [], [("STATE", dict(tick_amount=2)), ("SHOVE", dict())],
                        (DEFLECTS, "Le alghe si avvolgono alla zampa e la frenano: −33%.", [("CUT", dict(amount=0.33))])),
    "velvet_rub": (LIGHT, PREPARE, "SUPPORT", "Si sfrega le corna: le spore indeboliscono il boss, e spuntano due punte.",
                   "indebolito; +2 punte", dict(), [], [("STATE", dict(tick_amount=1)), ("SHOVE", dict())],
                   (DEFLECTS, "Spore negli occhi del boss: −33%. Le corna mettono una punta.", [("CUT", dict(amount=0.33))])),
    "shedding_bolt": (HEAVY, CLOSE, "SKY", "Le corna diventano fulmini. Preparata, spende le punte: ognuna fa più danno. Il boss resta carico.",
                      "lascia una carica", dict(damage=24.0, notch_spend=ALL, notch_damage=0.25), [], []),
    "hair_trigger": (LIGHT, CLOSE, "ASSAULT", "Scarica il pelo sul boss. Preparata, spende le tacche: ognuna fa più danno. Lo lascia carico.",
                     "lascia una carica", dict(damage=12.0, notch_spend=ALL, notch_damage=0.25), [], [],
                     (DEFLECTS, "Il boss tocca il pelo, prende la scossa e ritira la zampa: −33%, 4 danni e altri 3 per tacca. Le spende.",
                      [("CUT", dict(amount=0.33)), ("DAMAGE", dict(amount=4.0, bonus=dict(when="LINE", per_count=3.0))), ("NOTCHES", dict(count=-99))])),
    "updraft_glide": (MEDIUM, PREPARE, "LEAP", "Plana sopra il boss e lo confonde: metà dei colpi del suo prossimo attacco li prende lui. Il pelo prende due tacche.",
                      "confuso; +2 pelo", dict(), [], [("STATE", dict(tick_amount=1)), ("SHOVE", dict())]),
    "frill_fright": (MEDIUM, PREPARE, "SUPPORT", "Apre il collare di scatto: il boss salta il prossimo attacco, mai due turni di fila. Il collare resta aperto.",
                     "salta un attacco; apre il collare", dict(guard_note="in guardia: lo rallenta e basta"), [], [("STUN", dict(terror=True)), ("SHOVE", dict())],
                     (DEFLECTS, "Il collare si apre a metà del colpo e il boss salta indietro: −55%. Resta aperto.", [("CUT", dict(amount=0.55)), ("NOTCHES", dict(count=1))])),
    "corona_dash": (HEAVY, PREPARE, "ASSAULT", "Un anello di fuoco attorno alla squadra: per due turni il boss lo attraversa a ogni attacco. Col collare aperto brucia di più, e si chiude.",
                    "", dict(notch_spend=ALL, notch_damage=0.5), [], [("TRAP", dict(damage=7.0, turns=2, always=True, tick_state=BURN, note="{sting} e bruciatura a ogni suo attacco, 2 turni"))]),
    "clay_cast": (LIGHT, PREPARE, "SHOT", "Il boss prende lo stato dell'ultima mossa di un compagno. Se nessuno ne ha ancora fatte, resta sbilanciato.",
                  "lascia {cast}", dict(), [], [("CAST", dict(tick_state=UNBALANCED)), ("SHOVE", dict())],
                  (DEFLECTS, "Una lastra d'argilla fresca si mette davanti al colpo: −33%, e ne prende l'impronta.", [("CUT", dict(amount=0.33))])),
    "memory_lane": (HEAVY, CLOSE, "SKY", "Un getto d'acqua. Preparata, uno per ogni impronta, e poi si cancellano. Il boss rallenta.",
                    "lo rallenta", dict(damage=11.0, notch_spend=ALL, notch_hits=True), [], []),
    "puff_up": (MEDIUM, PREPARE, "ASSAULT", "Si gonfia di colpo e spinge indietro il boss, che rallenta. La paura va al massimo.",
                "rallentato; paura al massimo", dict(), [], [("STATE", dict(tick_state=SLOW)), ("SHOVE", dict())],
                (DEFENDS, "Si gonfia davanti al bersaglio, come un cuscino: −55%. +2 paura.", [("CUT", dict(amount=0.55))])),
    "hot_air": (MEDIUM, CLOSE, "ASSAULT", "Rimbalza sul boss una volta. Preparata, una volta per tacca, e la bruciatura cresce a ogni colpo.",
                "uno strato di bruciatura a colpo", dict(damage=7.5, notch_spend=ALL, notch_hits=True, state_per_hit=True), [], []),
    "rekindle": (MEDIUM, CLOSE, "PLACE", "Una fiammata. Preparata, una per ogni tacca di cenere. Il boss resta a bruciare.",
                 "lascia la bruciatura", dict(damage=8.0, notch_spend=ALL, notch_hits=True), [], []),
    "full_bloom": (HEAVY, PREPARE, "SUPPORT", "La cenere fiorisce: ogni tacca cura chi scegli. Il boss resta indebolito dal profumo.",
                   "cura {heal}% chi scegli; indebolito", dict(notch_spend=ALL, notch_needs=1), [], [("HEAL", dict(amount=0.0, amount_per_notch=0.05)), ("STATE", dict(tick_amount=1))],
                   (DEFLECTS, "Un fiore enorme si apre davanti al bersaglio: −33%. Con una tacca di cenere la spende, e lo cura dell'8%.",
                    [("CUT", dict(amount=0.33)), ("HEAL", dict(amount=0.08, only_if=True, bonus=dict(when="LINE"))), ("NOTCHES", dict(count=-1, only_if=True, bonus=dict(when="LINE")))])),
    "follow_the_leader": (MEDIUM, PREPARE, "PLACE", "Tutti addosso: fino a fine giro i colpi dei compagni fanno il 25% in più, e l'odore cresce il doppio.",
                          "i compagni +{rally}% in questo giro; odore doppio", dict(), [], [("RALLY", dict(amount=0.25, count=1)), ("SHOVE", dict())]),
    "crunch_time": (HEAVY, CLOSE, "ASSAULT", "Le mandibole si chiudono sul boss. Preparata, spende l'odore: più danno a tacca.",
                    "", dict(damage=30.0, notch_spend=ALL, notch_damage=0.25, leaves_state=False), [], [],
                    (DEFLECTS, "Le mandibole afferrano la zampa al volo: −55%. +1 odore.", [("CUT", dict(amount=0.55))])),
    "big_mouth": (MEDIUM, PREPARE, "SUPPORT", "Il boss ci casca: si china su quella bocca aperta e perde l'equilibrio. Resta corrotto. +2 inganno.",
                  "corrotto", dict(), [], [("STATE", dict(tick_state=CORRUPTED)), ("SHOVE", dict())],
                  (DEFLECTS, "Davanti al colpo c'è un pulcino che ha fame, e il boss esita: −33%. +1 inganno.", [("CUT", dict(amount=0.33))])),
    "empty_nest": (HEAVY, CLOSE, "SHOT", "Una raffica di vento. Preparata, una per ogni tacca d'inganno, e poi tornano a zero.",
                   "una raffica per tacca", dict(damage=8.5, notch_spend=ALL, notch_hits=True, leaves_state=False), [], []),
    "deep_dive": (MEDIUM, CLOSE, "LEAP", "Un tuffo solo, dall'alto. Preparato, spende tutta la pazienza: +25% di danno a tacca.",
                  "", dict(damage=17.0, notch_spend=ALL, notch_damage=0.25, leaves_state=False), [], [],
                  (DEFLECTS, "Piomba di becco sulla zampa e la devia: −33%, e 6 danni al boss. +1 pazienza.", [("CUT", dict(amount=0.33)), ("DAMAGE", dict(amount=6.0))])),
    "hall_of_mirrors": (HEAVY, PREPARE, "PLACE", "Specchi attorno al boss: armatura rotta, e per due giri le mosse dei compagni rimbalzano, più piano.",
                        "armatura rotta; 2 giri: le mosse dei compagni rimbalzano (+{mirror}%)", dict(), [], [("STATE", dict(tick_state=ARMOR_BROKEN)), ("MIRRORS", dict(turns=2, amount=0.3))],
                        (DEFLECTS, "Una piuma d'acciaio si pianta davanti al bersaglio: −25%, e quello che toglie torna al boss.", [("CUT", dict(amount=0.25)), ("REFLECT", dict(amount=0.25))])),
    "pins_and_needles": (LIGHT, PREPARE, "PLACE", "Gli aculei partono da ogni lato: due restano nel boss, e l'armatura si rompe.",
                         "armatura rotta", dict(damage=5.0), [], [("SHOVE", dict())],
                         (DEFENDS, "Gli dà le spalle, con gli aculei dritti: −25%, e un aculeo resta nella zampa.", [("CUT", dict(amount=0.25))])),
    "bolt_from_the_blue": (HEAVY, CLOSE, "SKY", "Una saetta. Preparata, una per ogni aculeo piantato nel boss, e poi spariscono. Resta carico.",
                           "lo lascia carico", dict(damage=8.5, notch_spend=ALL, notch_hits=True), [], []),
    "spotlight": (LIGHT, PREPARE, "SHOT", "Un lampo negli occhi: il boss resta carico. Con la luce accesa, nel suo turno fa anche meno male.",
                  "carico", dict(), [], [("STATE", dict(tick_state=CHARGED)), ("SHOVE", dict()),
                                        ("WEAKEN", dict(amount=0.25, turns=1, needs=dict(when="LINE", at_least=1, text_off="luce spenta: i colpi restano forti"), note="luce accesa: nel suo turno fa {weaken}% in meno"))],
                  (DEFLECTS, "Un lampo in faccia al boss: −25%. Con la luce accesa −55%.", [("CUT", dict(amount=0.25, bonus=dict(when="LINE", multiply=1.2)))])),
    "lights_out": (MEDIUM, CLOSE, "ASSAULT", "Tre artigliate al buio, sei se la luce è già spenta. Il boss resta corrotto.",
                   "lo corrompe", dict(damage=6.0, hits=3), [dict(when="LINE_MISSING", always=True, extra_hits=3, text_on="al buio: 6 colpi", text_off="luce accesa: 3 colpi", closes_from=0)], []),
    "hot_pursuit": (MEDIUM, PREPARE, "ASSAULT", "Un morso per ogni tacca di fiato, e le spende tutte. Il boss resta a bruciare.",
                    "lascia la bruciatura", dict(damage=5.5, notch_spend=ALL, notch_hits=True), [], [],
                    (DEFLECTS, "Gli sfreccia sotto il naso, e il boss guarda lui: −33%. Costa una tacca di fiato.",
                     [("CUT", dict(amount=0.33, only_if=True, bonus=dict(when="LINE"))), ("NOTCHES", dict(count=-1))])),
    "burnout": (MEDIUM, CLOSE, "ASSAULT", "Una scossa. Preparata, una per ogni tacca di fiato che gli manca, e poi ne riprende 4. Il boss resta carico.",
                "lascia una carica; +4 fiato", dict(damage=8.0, missing_hits=True), [], []),
    "deep_breath": (MEDIUM, PREPARE, "SUPPORT", "Un compagno che riposa torna pronto. Con 5 tacche, tutti. La calma resta.",
                    "chi riposa torna pronto", dict(rests=True), [], [("CLEAR_REST", dict(all_from=5))]),
    "eye_of_the_storm": (HEAVY, CLOSE, "PLACE", "Una folata; preparata, una per tacca di calma. Il boss rallenta.",
                         "rallentato", dict(damage=8.5, notch_spend=ALL, notch_keeps=True, notch_hits=True, leaves_state=False), [], [("STATE", dict(tick_state=SLOW))],
                         (DEFLECTS, "Il vento gira attorno al bersaglio e porta via il colpo: −50%. Se eri tu, la calma non si dimezza.", [("CUT", dict(amount=0.5))])),
    "bone_to_pick": (MEDIUM, CLOSE, "LEAP", "Un colpo di becco. Preparato, uno per ogni trofeo, e i trofei restano. Il boss resta corrotto.",
                     "lo corrompe", dict(damage=8.0, notch_spend=ALL, notch_keeps=True, notch_hits=True), [], []),
    "bare_bones": (HEAVY, PREPARE, "SUPPORT", "Un osso per trofeo, uno a testa, il primo a chi scegli: ognuno dimezza un colpo, e poi torna.",
                   "un osso a testa: il prossimo colpo fa metà", dict(rests=True, notch_needs=1), [], [("BONES", dict(amount=0.5, one_attack=True))],
                   (DEFENDS, "Un osso si pianta davanti al bersaglio: −55%. Gli serve un trofeo, che poi torna.", [("CUT", dict(amount=0.55, only_if=True, bonus=dict(when="LINE")))])),
    "all_wrapped_up": (LIGHT, PREPARE, "SHOT", "La seta si avvolge alle zampe del boss, che inciampa e resta indebolito. +2 fili.",
                       "indebolito; +2 fili", dict(), [], [("STATE", dict(tick_amount=1)), ("SHOVE", dict())],
                       (DEFENDS, "Chiude il bersaglio in un bozzolo un attimo prima del colpo: −50%. +1 filo.", [("CUT", dict(amount=0.5))])),
    "cutting_edge": (HEAVY, CLOSE, "ASSAULT", "Una farfalla; preparata, una per filo, e tornano al giro dopo. Armatura rotta.",
                     "gli rompe l'armatura", dict(damage=7.5, notch_spend=ALL, notch_hits=True), [], [("RETURN", dict(turns=1, damage=4.0, count=0, per_notch=1, note="{again} al giro dopo, una volta per filo"))]),
    "ringside": (MEDIUM, PREPARE, "LEAP", "Lo sfida: il boss brucia, e nel suo turno attacca prima il grillo, a metà danno. Se regge è una vittoria.",
                 "brucia; il primo attacco va su di lui, −{guard}%", dict(), [], [("STATE", dict(tick_amount=1)), ("TAUNT", dict(amount=0.5))],
                 (DEFENDS, "Prende lui il colpo, −50%. Se resta in piedi è una vittoria.", [("TAKE", dict(amount=0.5))])),
    "face_the_music": (HEAVY, CLOSE, "SHOT", "Un'onda di fuoco. Preparata, una in più per ogni vittoria. Il boss resta a bruciare, e le vittorie restano.",
                       "lascia la bruciatura", dict(damage=7.0, notch_spend=ALL, notch_keeps=True, notch_hits=True, notch_adds=True), [], []),
    "punch_drunk": (LIGHT, PREPARE, "ASSAULT", "Un pugno solo. Il boss rallenta, e gli restano due bolle in più.",
                    "rallentato; +2 bolle", dict(damage=13.0), [], [],
                    (DEFLECTS, "Va incontro al colpo col suo: −35%. Al boss resta una bolla.",
                     [("CUT", dict(amount=0.35)), ("NOTCHES", dict(count=1))])),
    "burst_your_bubble": (HEAVY, CLOSE, "SKY", "Un colpo col colore di una bolla. Preparata, scoppiano tutte: un colpo l'una, ognuna col suo elemento.",
                          "ogni bolla col suo elemento", dict(damage=8.0, notch_spend=ALL, notch_hits=True, notch_elements=True, leaves_state=False), [], []),
    "break_new_ground": (MEDIUM, PREPARE, "ASSAULT", "Ara la terra sotto il boss, che perde l'appoggio. +2 sassi.",
                         "sbilanciato; +2 sassi", dict(), [], [("STATE", dict(tick_amount=1)), ("SHOVE", dict())],
                         (DEFENDS, "Alza i sassi davanti al bersaglio: −45%. +1 sasso.", [("CUT", dict(amount=0.45)), ("NOTCHES", dict(count=1))])),
    "no_stone_unturned": (HEAVY, CLOSE, "SHOT", "Un sasso. Preparata, uno per tacca, e le spende tutte. Il boss resta sbilanciato.",
                          "lo sbilancia", dict(damage=9.0, notch_spend=ALL, notch_hits=True), [], []),
    "thorn_in_the_side": (LIGHT, PREPARE, "SHOT", "Gli pianta una spina: per due turni, a ogni attacco si ferisce. Resta indebolito.",
                          "indebolito, turni del boss: {lasts}", dict(), [], [("STATE", dict(tick_amount=1)), ("TRAP", dict(damage=8.0, turns=2, always=True, one_each=True, note="{sting} a ogni suo attacco, 2 turni"))],
                          (DEFLECTS, "La pianta mentre arriva il colpo: −30%, e 9 danni.", [("CUT", dict(amount=0.3)), ("DAMAGE", dict(amount=9.0))])),
    "heads_or_tails": (HEAVY, CLOSE, "LEAP", "Offre la testa, poi la coda: due colpi. Preparata, il secondo cresce per ogni morso che manca. Poi tornano tutti.",
                       "indebolito; tornano tutti i morsi", dict(damage=18.0, hits=2, later_missing=0.2), [], []),
    "family_ties": (MEDIUM, PREPARE, "ASSAULT", "I figli lo tirano tutti insieme, e perde l'appoggio. +2 figli, e in questo giro nessuno torna a casa.",
                    "sbilanciato; +2 figli, e restano", dict(notch_stay=True), [], [("STATE", dict(tick_state=UNBALANCED)), ("SHOVE", dict())],
                    (DEFLECTS, "Un figlio salta sulla zampa che colpisce: −35%. Resta attaccato.", [("CUT", dict(amount=0.35)), ("NOTCHES", dict(count=1))])),
    "chip_off_the_old_block": (HEAVY, CLOSE, "SHOT", "Si gonfia e spara tutte le spine. Preparata, lo fa anche ogni figlio attaccato. Poi tornano a casa.",
                               "un colpo per figlio, più il suo", dict(damage=9.0, notch_spend=ALL, notch_hits=True, notch_adds=True, leaves_state=False), [], []),
    "fly_by_night": (LIGHT, PREPARE, "ASSAULT", "Gli passa davanti agli occhi e lo lascia al buio. +2 scie.",
                     "rallentato; +2 scie", dict(damage=6.0, leaves_state=False), [], [("STATE", dict(tick_state=SLOW))],
                     (DEFLECTS, "Gli passa davanti agli occhi mentre colpisce: −40%. +1 scia.", [("CUT", dict(amount=0.4)), ("NOTCHES", dict(count=1))])),
    "perfect_storm": (HEAVY, CLOSE, "SKY", "Solleva una scia. Preparata, tutte: un colpo l'una. Se hanno già agito due elementi, il primo vale doppio.",
                      "un colpo per scia", dict(damage=9.5, notch_spend=ALL, notch_hits=True, first_elements=1.0, leaves_state=False), [], []),
    "hook_line_and_sinker": (LIGHT, PREPARE, "SHOT", "Abbocca: resta carico. In questo giro ogni compagno che lo colpisce fa scattare una piccola scossa.",
                             "carico; ogni compagno che lo colpisce: una scossa da {a}, una a testa", dict(damage=6.0), [], [("SNAG", dict(damage=4.0))],
                             (DEFLECTS, "Tira il filo mentre colpisce: −35%.", [("CUT", dict(amount=0.35))])),
    "bigger_fish_to_fry": (HEAVY, CLOSE, "ASSAULT", "Un morso. Preparata, un colpo per ogni filo, e li spende tutti. Se il boss era carico, l'ultimo è più forte.",
                           "un colpo per filo", dict(damage=10.0, notch_spend=ALL, notch_hits=True, last_state=CHARGED, last_bonus=0.5, leaves_state=False), [], []),
    "scratch_the_surface": (MEDIUM, PREPARE, "ASSAULT", "Una leccata che non finisce più: armatura rotta, e gli toglie 2 scaglie.",
                            "armatura rotta; +2 scaglie tolte", dict(damage=5.0), [], [],
                            (DEFENDS, "Devia il colpo sulle piastre: −45%. Il boss perde una scaglia.", [("CUT", dict(amount=0.45)), ("NOTCHES", dict(count=1))])),
    "get_the_ball_rolling": (HEAVY, CLOSE, "ASSAULT", "Una rotolata. Preparata, una in più per ogni scaglia tolta. Le scaglie restano tolte.",
                             "un colpo per scaglia, più il primo", dict(damage=9.0, notch_spend=ALL, notch_keeps=True, notch_hits=True, notch_adds=True, leaves_state=False), [], []),
    "lead_by_the_nose": (LIGHT, PREPARE, "ASSAULT", "Il primo attacco del turno dopo va sul mostro che ha più vita. Foro più profondo di 2.",
                         "armatura rotta; foro +2; il primo attacco dopo va su chi ha più vita", dict(damage=10.0), [], [("LEAD", dict())],
                         (DEFLECTS, "Punge la zampa che sta per colpire, e il colpo parte storto: −55%.", [("CUT", dict(amount=0.55))])),
    "straight_to_the_point": (HEAVY, CLOSE, "ASSAULT", "Lo trapassa in volo. Preparata, un colpo in più ogni 2 di profondità. Il foro resta.",
                              "gli rompe l'armatura", dict(damage=20.0, notch_spend=ALL, notch_keeps=True, notch_hits=True, notch_adds=True, notch_every=2), [], []),
    "joined_at_the_hip": (LIGHT, PREPARE, "SUPPORT", "Fino alla fine del turno dopo un terzo del danno che fa a un mostro torna a lui. Costa un po' di vita. +1 pezzo.",
                          "corrotto; un terzo di quello che toglie ai mostri gli torna", dict(life_price=0.08), [], [("STATE", dict(tick_state=CORRUPTED)), ("TIE", dict(amount=0.33))],
                          (DEFENDS, "Si mette in mezzo: −50%, l'altra metà la prende lei, e altrettanto torna al boss.", [("CUT", dict(amount=0.5)), ("SPLIT", dict(amount=0.5)), ("REFLECT", dict(amount=0.5))])),
    "off_with_her_head": (HEAVY, CLOSE, "SHOT", "Paga un terzo della vita che ha, e tre teste mordono: più ne paga, più fanno male. Riprende tutte le tacche.",
                          "poi ha di nuovo 5 pezzi", dict(damage=16.0, hits=3, refills=True, life_paid=0.34, life_bonus=1.5, leaves_state=False), [], []),
    "daylight_robbery": (LIGHT, PREPARE, "ASSAULT", "Gli ruba qualcosa: il primo attacco del turno dopo è più debole. Una tacca per ogni stato che ha.",
                         "il prossimo attacco −{weaken}%; stati rubati: {robbed}", dict(damage=10.0, robs_states=True, leaves_state=False), [], [("WEAKEN", dict(amount=0.5))],
                         (DEFLECTS, "Gli ruba un po' di forza mentre colpisce: −55%. +1 tacca.", [("CUT", dict(amount=0.55)), ("NOTCHES", dict(count=1))])),
    "cough_it_up": (HEAVY, CLOSE, "SHOT", "Un soffio. Preparata, uno per ogni stato in gola, e li spende tutti. Il boss riprende l'ultimo stato che aveva perso.",
                    "lascia la bruciatura; il boss riprende: {regain}", dict(damage=10.0, notch_spend=ALL, notch_hits=True), [], [("REGAIN", dict())]),
    "in_over_your_head": (MEDIUM, PREPARE, "SKY", "La campana gli cade addosso: rallenta, e perde l'appoggio. Si chiude di 2.",
                          "rallentato; campana +2", dict(), [], [("STATE", dict(tick_state=SLOW)), ("SHOVE", dict())],
                          (DEFENDS, "Mette il bersaglio sotto la campana: il colpo la attraversa piano, −45%.", [("CUT", dict(amount=0.45))])),
    "take_the_plunge": (HEAVY, CLOSE, "LEAP", "Si tuffa. Preparata, un colpo in più ogni 2 tacche. Poi la campana si rompe.",
                        "rallentato; la campana si rompe", dict(damage=15.0, notch_spend=ALL, notch_hits=True, notch_adds=True, notch_every=2), [], []),
    "turn_the_tide": (LIGHT, PREPARE, "PLACE", "La marea si gira di colpo, e il boss perde l'appoggio: spiazzato, e rallentato.",
                      "la marea si gira; rallentato", dict(), [], [("TURN_TIDE", dict()), ("STATE", dict(tick_state=SLOW)), ("SHOVE", dict())],
                      (DEFENDS, "Alza l'acqua davanti a chi sta per essere colpito: −45%.", [("CUT", dict(amount=0.45))])),
    "swallow_whole": (HEAVY, CLOSE, "LEAP", "Le bolle si chiudono, poi la bocca: due colpi. Con la bassa marea sono tre, con l'alta cura un po' la squadra.",
                      "lo rallenta", dict(damage=12.0, hits=2), [dict(when="LINE_MISSING", always=True, extra_hits=1, closes_from=0, text_on="bassa marea: un colpo in più")],
                      [("HEAL_ALL", dict(amount=0.1, needs=dict(when="LINE"), note="alta marea: cura tutti del {heal}%"))]),
    "a_line_in_the_sand": (LIGHT, PREPARE, "PLACE", "Una riga nella sabbia: al primo attacco del turno dopo il boss la passa, si ferisce e perde una tacca di Squilibrio.",
                           "", dict(), [], [("TRAP", dict(damage=10.0, staggers=1, note="al suo primo attacco {sting} danni e +1 Squilibrio"))],
                           (DEFENDS, "La traccia all'ultimo momento: il colpo si ferma a metà strada, −45%.", [("CUT", dict(amount=0.45))])),
    "castles_in_the_air": (HEAVY, CLOSE, "SHOT", "Un mucchio di sabbia. Preparata, un colpo per ogni piano del castello, e li spende tutti. Il boss resta sbilanciato.",
                           "sbilanciato; un colpo per piano", dict(damage=9.0, notch_spend=ALL, notch_hits=True), [], []),
    "bite_the_dust": (LIGHT, PREPARE, "ASSAULT", "Sabbia negli occhi: il boss è distratto, e il primo attacco del turno dopo è più debole. +1 rimbalzo.",
                      "il prossimo attacco −{weaken}%; +1 rimbalzo", dict(damage=4.0, leaves_state=False), [], [("WEAKEN", dict(amount=0.2))],
                      (DEFLECTS, "Gli scalcia la sabbia negli occhi mentre colpisce: −40%.", [("CUT", dict(amount=0.4))])),
    "by_leaps_and_bounds": (HEAVY, CLOSE, "LEAP", "Un colpo solo, dal cielo. Preparata, ogni rimbalzo lo rende più forte. Poi torna a terra: li spende tutti.",
                            "ogni rimbalzo +25%", dict(damage=19.0, notch_spend=ALL, notch_damage=0.25, leaves_state=False), [], []),
    "pearls_before_swine": (LIGHT, PREPARE, "SHOT", "Il boss guarda la perla: è distratto. +1 carica per ogni mostro che ha già agito.",
                            "confuso; mostri che hanno già agito: +{acted} cariche", dict(gain_acted=True), [], [("STATE", dict(tick_amount=1))],
                            (DEFLECTS, "La perla passa davanti al boss mentre colpisce: il colpo va storto, −40%.", [("CUT", dict(amount=0.4))])),
    "come_full_circle": (HEAVY, CLOSE, "SKY", "Un giro della perla. Preparata, uno per ogni carica, e le spende tutte.",
                         "un colpo per carica; confuso", dict(damage=9.0, notch_spend=ALL, notch_hits=True), [], []),
    "high_five": (LIGHT, PREPARE, "SUPPORT", "Batte il cinque a un compagno, e il boss si gira. Il prossimo compagno che lo colpisce lo lascia carico.",
                  "il prossimo compagno lo lascia carico", dict(), [], [("PASS_STATE", dict(count=1, tick_state=CHARGED))],
                  (DEFENDS, "Batte il cinque a chi sta per essere colpito: −35%, e il boss prende la scossa.", [("CUT", dict(amount=0.35)), ("STATE", dict(state=CHARGED))])),
    "opposites_attract": (HEAVY, CLOSE, "SKY", "Batte i palmi, e tutto gli vola addosso. Preparata, un colpo per ogni tacca di carica, e le spende tutte.",
                          "un colpo per tacca; carico", dict(damage=9.0, notch_spend=ALL, notch_hits=True), [], []),
    "with_open_arms": (MEDIUM, PREPARE, "PLACE", "Abbraccia il boss con tutte le braccia: resta corrotto e logorato. Le bocche prendono un boccone in più.",
                       "corrotto; +1 boccone in più", dict(), [], [("STATE", dict(tick_state=CORRUPTED))],
                       (DEFENDS, "Apre le braccia davanti a chi sta per essere colpito: il colpo ci si impiglia, −45%.", [("CUT", dict(amount=0.45))])),
    "bite_off_more_than_you_can_chew": (HEAVY, CLOSE, "ASSAULT", "Tre morsi, e il boss resta corrotto. Preparata, ogni boccone li rende più forti. Poi li spende tutti.",
                                        "ogni boccone +20%; corrotto", dict(damage=6.5, hits=3, notch_spend=ALL, notch_damage=0.2), [], []),
}


def move_file(key, effects):
    name, element, character, numbers = MOVES[key]
    path = ROOT / f"data/moves/signatures/{key}.tres"
    lines, refs = kept(path, "skeletons", "trains", "vfx", "vfx_sheet")
    out = ['[gd_resource type="Resource" script_class="TechniqueData" format=3]', "",
           '[ext_resource type="Script" path="res://scripts/resources/technique_data.gd" id="1"]',
           f'[ext_resource type="Resource" path="res://data/types/{element}.tres" id="2"]',
           f'[ext_resource type="Resource" path="res://data/duel_moves/signatures/{key}.tres" id="duel_version"]',
           f'[ext_resource type="Resource" path="res://data/characters/{character}.tres" id="character"]'] + refs + [
           "", "[resource]", 'script = ExtResource("1")'] + lines + [f'display_name = "{name}"', 'type = ExtResource("2")', "move_kind = 1"]
    for field, v in numbers.items():
        if field in ("end_burst_sheet", "sting_sheet"):
            if (ROOT / f"data/vfx/{v}.tres").exists():
                out.insert(6, f'[ext_resource type="Resource" path="res://data/vfx/{v}.tres" id="{field[:-6]}"]')
                out.append(f'{field} = ExtResource("{field[:-6]}")')
            continue
        out.append(f"{field} = {effects.index(v) if field == 'effect' else '&' + value(v) if field == 'tally' else value(v)}")
    out += ['duel = ExtResource("duel_version")', 'character = ExtResource("character")']
    return path, "\n".join(out) + "\n"


def told(rows):
    """Le condizioni scritte per nome (when="BURN") col loro numero."""
    out = []
    for kind, fields in rows:
        out.append((kind, {k: {**v, "when": WHEN.index(v["when"])} if isinstance(v, dict) else v for k, v in fields.items()}))
    return out


def duel_file(key):
    weight, role, act, text, note, numbers, bonuses, effects, *more = DUEL[key]
    path = ROOT / f"data/duel_moves/signatures/{key}.tres"
    lines, refs = kept(path, *SHEETS)
    script = "scripts/resources/duel_"
    out = ['[gd_resource type="Resource" script_class="DuelMoveData" format=3]', "",
           f'[ext_resource type="Script" path="res://{script}move_data.gd" id="1"]', f'[ext_resource type="Script" path="res://{script}move_bonus.gd" id="2"]',
           f'[ext_resource type="Script" path="res://{script}move_effect.gd" id="3"]']
    if more:
        out += [f'[ext_resource type="Script" path="res://{script}intervention.gd" id="iv_i"]', f'[ext_resource type="Script" path="res://{script}intervention_part.gd" id="iv_p"]']
    out += refs + [""]
    for k, bonus in enumerate(bonuses, 1):
        out += [f'[sub_resource type="Resource" id="bonus_{k}"]', 'script = ExtResource("2")']
        out += [f"{field} = {WHEN.index(v) if field == 'when' else value(v)}" for field, v in bonus.items()] + [""]
    out += pieces("effect", "3", script + "move_effect.gd", told(effects))
    if more:
        style, said, parts = more[0]
        out += pieces("iv_part", "iv_p", script + "intervention_part.gd", told(parts))
        out += ['[sub_resource type="Resource" id="iv"]', 'script = ExtResource("iv_i")', f"style = {style}", f'text = "{said}"',
                'parts = Array[ExtResource("iv_p")]([%s])' % ", ".join(f'SubResource("iv_part_{k + 1}")' for k in range(len(parts))), ""]
    acts = enum_of(script + "move_data.gd", "Act")
    out += ["[resource]", 'script = ExtResource("1")', f"weight = {weight}", f"role = {role}"] + [line for line in lines if line.startswith("opening")]
    out += [f"act = {acts.index(act)}", f'text = "{text}"', f'note = "{note}"'] + [f"{field} = {value(v)}" for field, v in numbers.items()]
    if not numbers.get("damage"):
        out.append("leaves_state = false")
    if bonuses:
        out.append('bonuses = Array[ExtResource("2")]([%s])' % ", ".join(f'SubResource("bonus_{k + 1}")' for k in range(len(bonuses))))
    if effects:
        out.append('effects = Array[ExtResource("3")]([%s])' % ", ".join(f'SubResource("effect_{k + 1}")' for k in range(len(effects))))
    out.append('intervention = SubResource("iv")' if more else "attack_only = true")
    return path, "\n".join(out + [line for line in lines if not line.startswith("opening")]) + "\n"


def main():
    check = "--check" in sys.argv
    effects = enum_of("scripts/resources/technique_data.gd", "Effect")
    files = [move_file(key, effects) for key in MOVES] + [duel_file(key) for key in DUEL]
    changed = [(path, text) for path, text in files if not path.exists() or path.read_text(encoding="utf-8") != text]
    for path, text in changed:
        print("da cambiare" if check else "scritto", path.relative_to(ROOT))
        if not check:
            path.write_text(text, encoding="utf-8")
    print(f"{len(MOVES)} firme; file da cambiare: {len(changed)}")
    sys.exit(1 if check and changed else 0)


if __name__ == "__main__":
    main()
