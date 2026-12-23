# Scrive la scena della prova sulla brughiera (scenes/tests/test_zones_spike.tscn):
# eredita scenes/main.tscn e cambia solo dati, come test_canyon_game.tscn, da cui
# prende l'elenco dei nodi col rilievo. Dalla radice: python3 tools/moor_scene.py
import re
canyon = open("scenes/tests/test_canyon_game.tscn").read()
grounded = re.findall(r'\[node name="(\w+)" parent="\."\]\nterrain =', canyon)
EXT = [
    ("PackedScene", "res://scenes/main.tscn", "main"), ("Resource", "res://data/terrain/moor.tres", "moor"),
    ("Resource", "res://data/config/moor_arena.tres", "arena"), ("Resource", "res://data/config/zones_spike.tres", "zones"),
    ("Resource", "res://data/config/zones_monster_levels.tres", "levels"), ("Resource", "res://data/waves/moor.tres", "wave"),
    ("Resource", "res://data/config/tamer.tres", "tamer"), ("Script", "res://scripts/zones_spike/zones_moor.gd", "s_moor"), ("Script", "res://scripts/zones_spike/zones_ride.gd", "s_ride"),
    ("Script", "res://scripts/zones_spike/zones_war.gd", "s_war"), ("Script", "res://scripts/zones_spike/zones_horde.gd", "s_horde"),
    ("Script", "res://scripts/zones_spike/zones_hud.gd", "s_hud"), ("Script", "res://scripts/zones_spike/zones_guard.gd", "s_guard"),
] + [("Material", f"res://data/zones_spike/moor_{n}.tres", n) for n in ("ground", "plants", "banners", "oak", "rocks")] \
  + [("ArrayMesh", f"res://art/maps/canyon/rock_{n}.obj", f"rock{n}") for n in (1, 6, 9, 12, 13, 14, 15)]
MORE = {  # che altro cambia nei nodi della partita
    "Arena": 'config = ExtResource("arena")\nmesh = SubResource("ground_mesh")\n',
    "Tamer": 'arena = ExtResource("arena")\n', "Minimap": 'arena = ExtResource("arena")\n',
    "Horde": 'script = ExtResource("s_horde")\narena = ExtResource("arena")\nzones = ExtResource("zones")\n',
}
LINKS = """
squad_chosen SquadSelect ZonesWar on_squad_chosen
squad_chosen SquadSelect ZonesRide on_squad_chosen
squad_chosen SquadSelect ZonesHud on_squad_chosen
sim_speed_changed TimeSystem Moor on_sim_speed_changed
sim_speed_changed TimeSystem ZonesWar on_sim_speed_changed
sim_speed_changed TimeSystem ZonesRide on_sim_speed_changed
choosing_changed TimeSystem ZonesRide on_choosing_changed
choosing_changed TimeSystem ZonesHud on_choosing_changed
position_changed Tamer Moor on_tamer_position_changed
position_changed Tamer ZonesWar on_tamer_position_changed
position_changed Tamer ZonesRide on_tamer_position_changed
position_changed Tamer ZonesHud on_tamer_position_changed
ground_view_changed CameraRig ZonesWar on_ground_view_changed
tilt_changed CameraRig Moor on_tilt_changed
turn_changed CameraRig Moor on_turn_changed
field_changed Reserve ZonesRide on_field_changed
monster_knocked_out MonsterHealth ZonesRide on_monster_knocked_out
monster_revived MonsterHealth ZonesRide on_monster_revived
run_ended RunSystem ZonesWar on_run_ended
run_ended RunSystem ZonesRide on_run_ended
boss_requested RunSystem ZonesWar on_boss_requested
band_wanted ZonesWar Horde on_band_wanted
band_ordered ZonesWar Horde on_band_ordered
band_moved ZonesWar Horde on_band_moved
band_merged ZonesWar Horde on_band_merged
band_born Horde ZonesWar on_band_born
band_lost Horde ZonesWar on_band_lost
band_returned Horde ZonesWar on_band_returned
armies_changed ZonesWar ZonesHud on_armies_changed
marchers_changed ZonesWar ZonesHud on_marchers_changed
stronghold_entered ZonesWar ZonesHud on_stronghold_entered
stronghold_entered ZonesWar ZonesRide on_stronghold_entered
hostile_ground_changed ZonesWar ZonesRide on_hostile_ground_changed
stronghold_freed ZonesWar ZonesHud on_stronghold_freed
stronghold_freed ZonesWar Moor on_stronghold_freed
column_departed ZonesWar ZonesHud on_column_departed
column_arrived ZonesWar ZonesHud on_column_arrived
sim_speed_changed TimeSystem ZonesGuard on_sim_speed_changed
position_changed Tamer ZonesGuard on_tamer_position_changed
armies_changed ZonesWar ZonesGuard on_armies_changed
stronghold_entered ZonesWar ZonesGuard on_stronghold_entered
stronghold_left ZonesWar ZonesGuard on_stronghold_left
guardian_born Horde ZonesGuard on_guardian_born
elite_defeated Horde ZonesGuard on_elite_defeated
elite_removed Horde ZonesGuard on_elite_removed
pact_accepted PactSystem ZonesGuard on_pact_accepted
pact_declined PactSystem ZonesGuard on_pact_declined
guardian_announced ZonesGuard Sounds on_elite_announced
guardian_called ZonesGuard ZonesWar on_guardian_called
guardian_called ZonesGuard ZonesHud on_guardian_called
guardian_wanted ZonesGuard Horde on_guardian_wanted
guardian_shown ZonesGuard AttackEffects on_hit_area_shown
guardian_fell ZonesGuard ZonesWar on_guardian_fell
escape_started ZonesGuard ZonesWar on_escape_started
band_routed ZonesWar Horde on_band_routed
band_scattered ZonesWar Horde on_band_scattered
fugitives_left ZonesWar ZonesHud on_fugitives_left
fugitives_stopped ZonesWar ZonesHud on_fugitives_stopped
alarm_raised ZonesWar ZonesHud on_alarm_raised
mounted_changed ZonesRide Squad on_mounted_changed
mounted_changed ZonesRide ZonesHud on_mounted_changed
momentum_changed ZonesRide ZonesHud on_momentum_changed
pace_changed ZonesRide Tamer on_pace_changed
seat_changed ZonesRide Tamer on_seat_changed
camera_pulled ZonesRide CameraRig on_pull_changed
trample_requested ZonesRide Horde on_trample_requested
charge_shown ZonesRide AttackEffects on_hit_area_shown
refused ZonesRide ZonesHud on_refused
saddle_changed Squad ZonesRide on_saddle_changed
landmarks_changed ZonesHud Minimap on_landmarks_changed
""".strip().split("\n")
out = ["[gd_scene format=3]\n"]
out += [f'[ext_resource type="{t}" path="{p}" id="{i}"]' for t, p, i in EXT]
out.append('\n[sub_resource type="PlaneMesh" id="ground_mesh"]\nresource_local_to_scene = true\nmaterial = ExtResource("ground")\n')
out.append('[sub_resource type="Environment" id="sky"]\nbackground_mode = 1\nbackground_color = Color(0.102, 0.1333, 0.149, 1)\n'
           'ambient_light_source = 2\nambient_light_color = Color(1, 1, 1, 1)\nambient_light_energy = 0.6\n')
out.append('[node name="Main" instance=ExtResource("main")]\n')
out.append('[node name="Moor" type="Node3D" parent="." index="0"]\nscript = ExtResource("s_moor")\nconfig = ExtResource("zones")\nterrain = ExtResource("moor")\n'
           'arena = ExtResource("arena")\nground_material = ExtResource("ground")\nplant_material = ExtResource("plants")\n'
           'banner_material = ExtResource("banners")\noak_material = ExtResource("oak")\nrock_material = ExtResource("rocks")\n'
           'standing_shapes = Array[Mesh]([ExtResource("rock1"), ExtResource("rock12"), ExtResource("rock6")])\n'
           'boulder_shapes = Array[Mesh]([ExtResource("rock15"), ExtResource("rock13"), ExtResource("rock14"), ExtResource("rock9")])\n')
for name in grounded:
    out.append(f'[node name="{name}" parent="."]\nterrain = ExtResource("moor")\n' + MORE.get(name, ""))
out.append('[node name="WorldEnvironment" parent="Arena" index="1"]\nenvironment = SubResource("sky")\n')
out.append('[node name="RunSystem" parent="."]\nwave = ExtResource("wave")\n')
out.append('[node name="MonsterLevels" parent="."]\nconfig = ExtResource("levels")\n')
out.append('[node name="SquadSelect" parent="."]\nmap_view_scene = ""\ncanyon_game_scene = ""\nmoor_game_scene = ""\n')
for name, kind, script in (("ZonesWar", "Node", "s_war"), ("ZonesGuard", "Node", "s_guard"), ("ZonesRide", "Node", "s_ride"), ("ZonesHud", "CanvasLayer", "s_hud")):
    out.append(f'[node name="{name}" type="{kind}" parent="."]\nscript = ExtResource("{script}")\nconfig = ExtResource("zones")\n'
               + ('terrain = ExtResource("moor")\narena = ExtResource("arena")\n' if script == "s_hud" else "")
               + ('tamer_data = ExtResource("tamer")\n' if script == "s_ride" else ""))
for link in LINKS:
    signal, source, target, method = link.split()
    out.append(f'[connection signal="{signal}" from="{source}" to="{target}" method="{method}"]')
out.append('\n[editable path="Arena"]')
open("scenes/tests/test_zones_spike.tscn", "w").write("\n".join(out) + "\n")
print(len(grounded), "nodi col rilievo")
