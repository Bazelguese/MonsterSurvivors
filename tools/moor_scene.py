# Scrive la scena della prova sulla brughiera (scenes/moor.tscn):
# eredita scenes/main.tscn e cambia solo dati, come test_canyon_game.tscn, da cui
# prende l'elenco dei nodi col rilievo. Dalla radice: python3 tools/moor_scene.py
import re
canyon = open("scenes/tests/test_canyon_game.tscn").read()
grounded = re.findall(r'\[node name="(\w+)" parent="\."\]\nterrain =', canyon)
EXT = [
    ("PackedScene", "res://scenes/main.tscn", "main"), ("Resource", "res://data/terrain/moor.tres", "moor"),
    ("Resource", "res://data/config/moor_arena.tres", "arena"), ("Resource", "res://data/config/zones_spike.tres", "zones"),
    ("Resource", "res://data/config/zones_monster_levels.tres", "levels"), ("Resource", "res://data/waves/moor.tres", "wave"),
    ("Resource", "res://data/config/tamer.tres", "tamer"), ("Script", "res://scripts/zones_spike/zones_moor.gd", "s_moor"), ("Shader", "res://shaders/moor_shade.gdshader", "shade_shader"), ("Script", "res://scripts/zones_spike/zones_ride.gd", "s_ride"), ("Script", "res://scripts/zones_spike/zones_bard.gd", "s_bard"), ("PackedScene", "res://scenes/bard_model.tscn", "bard_model"), ("Resource", "res://data/sounds/bard_melt.tres", "bard_melt"), ("Resource", "res://data/sounds/bard_close.tres", "bard_close"), ("Resource", "res://data/sounds/bard_fall.tres", "bard_fall"), ("Resource", "res://data/sounds/bard_hoof.tres", "bard_hoof"), ("Resource", "res://data/sounds/lantern_shut.tres", "lantern_shut"),
    ("Script", "res://scripts/zones_spike/zones_war.gd", "s_war"), ("Script", "res://scripts/zones_spike/zones_horde.gd", "s_horde"),
    ("Script", "res://scripts/zones_spike/zones_hud.gd", "s_hud"), ("Script", "res://scripts/zones_spike/zones_guard.gd", "s_guard"),
    ("Script", "res://scripts/zones_spike/zones_draw.gd", "s_draw"), ("Script", "res://scripts/zones_spike/zones_prizes.gd", "s_prizes"),
    ("Script", "res://scripts/zones_spike/zones_prize_view.gd", "s_prize_view"), ("Script", "res://scripts/zones_spike/zones_prize_screen.gd", "s_prize_screen"),
    ("Resource", "res://data/config/prize_film.tres", "prize_film"), ("Script", "res://scripts/ui/prize_light.gd", "s_prize_light"), ("Resource", "res://data/config/field_bones.tres", "field_bones"),
    ("Script", "res://scripts/zones_spike/zones_lair.gd", "s_lair"), ("Script", "res://scripts/zones_spike/zones_lair_view.gd", "s_lair_view"),
    ("Script", "res://scripts/zones_spike/zones_lair_screen.gd", "s_lair_screen"), ("Script", "res://scripts/zones_spike/zones_reveal.gd", "s_reveal"),
    ("Script", "res://scripts/zones_spike/zones_tricks.gd", "s_tricks"), ("Script", "res://scripts/zones_spike/zones_trick_view.gd", "s_trick_view"), ("Material", "res://data/zones_spike/moor_mark.tres", "mark"), ("Resource", "res://data/marks/boss.tres", "mark_boss"), ("Resource", "res://data/marks/place.tres", "mark_place"),
    ("Script", "res://scripts/zones_spike/zones_giant.gd", "s_giant"), ("Script", "res://scripts/zones_spike/zones_giant_view.gd", "s_giant_view"), ("Script", "res://scripts/zones_spike/zones_giant_hud.gd", "s_giant_hud"),
    ("Script", "res://scripts/zones_spike/zones_entrance.gd", "s_entrance"), ("Script", "res://scripts/zones_spike/zones_threshold.gd", "s_threshold"), ("Resource", "res://data/config/zones_threshold.tres", "threshold"), ("Script", "res://scripts/zones_spike/zones_entrance_view.gd", "s_entrance_view"), ("Resource", "res://data/config/zones_entrance.tres", "entrance"), ("Resource", "res://data/config/zones_fall.tres", "fall"), ("Resource", "res://data/config/zones_rise.tres", "rise"),
    ("Shader", "res://shaders/moor_scene.gdshader", "scene_shader"), ("Shader", "res://shaders/moor_scarf.gdshader", "scarf_shader"), ("FontFile", "res://art/fonts/grenze_gotisch/GrenzeGotisch-Bold.woff2", "name_font"),
    ("Script", "res://scripts/zones_spike/zones_errands.gd", "s_errands"), ("Script", "res://scripts/zones_spike/zones_errand_view.gd", "s_errand_view"), ("Script", "res://scripts/zones_spike/zones_errand_hud.gd", "s_errand_hud"),
    ("Script", "res://scripts/zones_spike/zones_relics.gd", "s_relics"), ("Script", "res://scripts/zones_spike/zones_relic_screen.gd", "s_relic_screen"),
    ("Script", "res://scripts/zones_spike/zones_altars.gd", "s_altars"), ("Script", "res://scripts/zones_spike/zones_altar_view.gd", "s_altar_view"), ("PackedScene", "res://art/relics/altar.glb", "altar"), ("Texture2D", "res://art/relics/altar_cloth.png", "altar_cloth"),
    ("Shader", "res://shaders/tamer_light.gdshader", "glow_shader"), ("Resource", "res://data/sounds/altar_rise.tres", "altar_rise"), ("Resource", "res://data/sounds/relic_shown.tres", "relic_shown"),
    ("Script", "res://scripts/zones_spike/zones_pack.gd", "s_pack"), ("Material", "res://data/zones_spike/moor_errand.tres", "errand"), ("Resource", "res://data/sounds/elite_impact.tres", "break"),
    ("Script", "res://scripts/zones_spike/zones_events.gd", "s_events"), ("Script", "res://scripts/zones_spike/zones_event_hud.gd", "s_event_hud"), ("Script", "res://scripts/zones_spike/zones_event_view.gd", "s_event_view"), ("Script", "res://scripts/zones_spike/zones_war_signs.gd", "s_war_signs"), ("Script", "res://scripts/zones_spike/zones_loot_view.gd", "s_loot_view"), ("Script", "res://scripts/zones_spike/zones_shield_view.gd", "s_shield_view"), ("Shader", "res://shaders/moor_shield.gdshader", "shield_shader"), ("Script", "res://scripts/zones_spike/zones_trail_view.gd", "s_trail_view"), ("Resource", "res://data/config/zones_solo.tres", "print_numbers"), ("Material", "res://data/zones_spike/moor_prints.tres", "prints"), ("Script", "res://scripts/zones_spike/zones_event_scene.gd", "s_event_scene"), ("Resource", "res://data/config/zones_event_scenes.tres", "event_scenes"),
    ("Script", "res://scripts/zones_spike/zones_squad_select.gd", "s_squad_select"), ("Script", "res://scripts/zones_spike/zones_offers.gd", "s_offers"), ("Script", "res://scripts/zones_spike/zones_offer_screen.gd", "s_offer_screen"),
    ("Script", "res://scripts/zones_spike/zones_obstacles.gd", "s_obstacles"), ("Script", "res://scripts/zones_spike/zones_obstacle_hud.gd", "s_obstacle_hud"), ("Script", "res://scripts/zones_spike/zones_obstacle_view.gd", "s_obstacle_view"),
    ("Material", "res://data/zones_spike/moor_obstacle.tres", "obstacle"),
    ("Script", "res://scripts/zones_spike/zones_visit.gd", "s_visit"), ("Script", "res://scripts/zones_spike/zones_visit_view.gd", "s_visit_view"),
    ("Script", "res://scripts/zones_spike/zones_passages.gd", "s_passages"), ("Script", "res://scripts/zones_spike/zones_passage_hud.gd", "s_passage_hud"), ("Script", "res://scripts/zones_spike/zones_passage_view.gd", "s_passage_view"),
    ("Script", "res://scripts/zones_spike/zones_storm.gd", "s_storm"), ("Script", "res://scripts/zones_spike/zones_storm_view.gd", "s_storm_view"), ("Shader", "res://shaders/moor_rain.gdshader", "rain_shader"), ("Shader", "res://shaders/moor_miasma.gdshader", "mist_shader"), ("Shader", "res://shaders/moor_eye.gdshader", "eye_shader"),
    ("Script", "res://scripts/zones_spike/zones_quarter.gd", "s_quarter"), ("Resource", "res://data/types/fire.tres", "fire"), ("Resource", "res://data/sounds/attack_fire.tres", "burn"), ("Resource", "res://data/sounds/moor_fire.tres", "fire_near"),
    ("Script", "res://scripts/zones_spike/zones_map.gd", "s_map"), ("Script", "res://scripts/zones_spike/zones_mark.gd", "s_mark"), ("Script", "res://scripts/zones_spike/zones_story.gd", "s_story"), ("PackedScene", "res://scenes/tamer_model.tscn", "tamer_model"), ("PackedScene", "res://scenes/zones_branch.tscn", "branch"),
    ("Script", "res://scripts/zones_spike/zones_fog_view.gd", "s_fog_view"), ("Script", "res://scripts/zones_spike/zones_day.gd", "s_day"), ("Script", "res://scripts/zones_spike/zones_roads.gd", "s_roads"), ("Script", "res://scripts/zones_spike/zones_trail.gd", "s_trail"), ("Shader", "res://shaders/moor_fog.gdshader", "fog_shader"),
    ("Resource", "res://data/types/lightning.tres", "lightning"), ("Resource", "res://data/vfx/thunder.tres", "bolt_sheet"), ("Resource", "res://data/sounds/attack_lightning.tres", "bolt_warning"),
    ("Resource", "res://data/sounds/technique_lightning.tres", "bolt_strike"), ("Resource", "res://data/sounds/thunder_far.tres", "thunder_far"), ("Resource", "res://data/sounds/storm_rain.tres", "storm_rain"),
    ("Resource", "res://data/config/zones_reserve.tres", "reserve_numbers"), ("Resource", "res://data/config/roster.tres", "roster"), ("Resource", "res://data/config/squad.tres", "squad_numbers"),
    ("Resource", "res://data/sounds/elite_warning.tres", "warning"),
    ("Texture2D", "res://art/moor/trader.png", "trader"),
    ("Resource", "res://data/sounds/duel_stomp.tres", "stomp"), ("Resource", "res://data/sounds/duel_roar.tres", "roar"), ("Resource", "res://data/sounds/hit_weak.tres", "hit"),
    ("Resource", "res://data/types/earth.tres", "earth"), ("Resource", "res://data/types/chart.tres", "chart"), ("Resource", "res://data/config/monster_stats_wide.tres", "stats"), ("Resource", "res://data/config/links.tres", "links"),
] + [("Material", f"res://data/zones_spike/moor_{n}.tres", n) for n in ("ground", "plants", "banners", "oak", "rocks", "prize", "wood", "iron", "shell", "dead", "reeds", "stone")] \
  + [("ArrayMesh", f"res://art/maps/canyon/rock_{n}.obj", f"rock{n}") for n in (1, 2, 3, 6, 9, 12, 13, 14, 15)]
MORE = {  # che altro cambia nei nodi della partita
    "Arena": 'config = ExtResource("arena")\nmesh = SubResource("ground_mesh")\n',
    "Tamer": 'arena = ExtResource("arena")\n', "Minimap": 'arena = ExtResource("arena")\n',
    "CardScene": 'prize_config = ExtResource("prize_film")\n',
    "Summons": 'script = ExtResource("s_pack")\nzones = ExtResource("zones")\n',
    "Horde": 'script = ExtResource("s_horde")\narena = ExtResource("arena")\nzones = ExtResource("zones")\n',
}
LINKS = """
class_chosen SquadSelect ZonesDraw on_class_chosen
squad_chosen SquadSelect ZonesDraw on_squad_chosen
run_drawn ZonesDraw Horde on_run_drawn
run_drawn ZonesDraw Moor on_run_drawn
run_drawn ZonesDraw ZonesLairView on_run_drawn
start_drawn ZonesDraw Tamer on_start_drawn
focus_gifted ZonesPrizes TimeSystem on_focus_gifted
focus_gifted ZonesPrizes DuelGate on_focus_gifted
run_drawn ZonesDraw ZonesGuard on_run_drawn
run_drawn ZonesDraw ZonesHud on_run_drawn
run_drawn ZonesDraw ZonesMap on_run_drawn
run_drawn ZonesDraw ZonesWar on_run_drawn
run_drawn ZonesDraw ZonesPrizes on_run_drawn
run_drawn ZonesDraw ZonesPrizeView on_run_drawn
guardian_settled ZonesGuard ZonesPrizes on_guardian_settled
position_changed Tamer ZonesPrizes on_tamer_position_changed
hp_changed Tamer ZonesPrizes on_tamer_hp_changed
choosing_changed TimeSystem ZonesPrizes on_choosing_changed
scene_changed TimeSystem ZonesPrizes on_scene_changed
prompt_changed PactSystem ZonesPrizes on_pact_prompt_changed
techniques_ready Squad ZonesPrizes on_techniques_ready
techniques_changed Squad ZonesPrizes on_techniques_ready
monster_stages_changed Squad ZonesPrizes on_monster_stages_changed
field_changed Reserve ZonesPrizes on_field_changed
life_changed MonsterHealth ZonesPrizes on_life_changed
gift_moves_listed MovesSystem ZonesPrizes on_gift_moves_listed
move_learned MovesSystem ZonesPrizes on_move_learned
learning_changed MovesSystem ZonesPrizes on_learning_changed
choice_changed ZonesPrizes TimeSystem on_prize_changed
stages_offered ZonesPrizes ZonesPrizeScreen on_stages_offered
moves_offered ZonesPrizes ZonesPrizeScreen on_moves_offered
monster_picked ZonesPrizeScreen ZonesPrizes on_monster_picked
move_picked ZonesPrizeScreen ZonesPrizes on_move_picked
left ZonesPrizeScreen ZonesPrizes on_choice_left
choice_changed ZonesPrizeScreen Sounds on_squad_choice_changed
choice_refused ZonesPrizeScreen Sounds on_squad_choice_refused
moves_wanted ZonesPrizes MovesSystem on_gift_moves_wanted
move_gifted ZonesPrizes MovesSystem on_move_gifted
stage_gifted ZonesPrizes EvolutionSystem on_stage_gifted
levels_gifted ZonesPrizes MonsterLevels add_levels
tamer_healed ZonesPrizes Tamer on_heal_requested
squad_healed ZonesPrizes MonsterHealth on_squad_healed
prize_shown ZonesPrizes AttackEffects on_hit_area_shown
states_changed ZonesPrizes ZonesPrizeView on_states_changed
sim_speed_changed TimeSystem ZonesPrizeView on_sim_speed_changed
states_changed ZonesPrizes ZonesHud on_prize_states_changed
prompt_changed ZonesPrizes ZonesHud on_prize_prompt_changed
told ZonesPrizes ZonesHud on_told
run_drawn ZonesDraw ZonesLair on_run_drawn
run_drawn ZonesDraw ZonesLairScreen on_run_drawn
stronghold_freed ZonesWar ZonesLair on_stronghold_freed
position_changed Tamer ZonesLair on_tamer_position_changed
run_clock_changed RunSystem ZonesLair on_run_clock_changed
states_changed ZonesPrizes ZonesLair on_prize_states_changed
prompt_changed PactSystem ZonesLair on_pact_prompt_changed
choosing_changed TimeSystem ZonesLair on_choosing_changed
scene_changed TimeSystem ZonesLair on_scene_changed
boss_requested RunSystem ZonesLair on_boss_requested
run_ended RunSystem ZonesLair on_run_ended
choice_changed ZonesLair TimeSystem on_prize_changed
confirm_offered ZonesLair ZonesLairScreen on_confirm_offered
choice_changed ZonesLairScreen Sounds on_squad_choice_changed
descended ZonesLair ZonesGiant on_descended
descended ZonesLair ZonesHud on_descended
brought ZonesLair Tamer on_start_drawn
opened ZonesLair ZonesGiant on_lair_opened
strength_changed ZonesLair ZonesGiant on_boss_strength_changed
strength_changed ZonesLair DuelGate on_boss_strength_changed
strength_changed ZonesLair ZonesHud on_boss_strength_changed
opened ZonesLair ZonesLairView on_opened
opened ZonesLair ZonesHud on_lair_opened
prompt_changed ZonesLair ZonesHud on_lair_prompt_changed
run_drawn ZonesDraw ZonesGiant on_run_drawn
run_drawn ZonesDraw ZonesGiantView on_run_drawn
run_drawn ZonesDraw ZonesGiantHud on_run_drawn
position_changed Tamer ZonesGiant on_tamer_position_changed
monster_positions_changed Squad ZonesGiant on_monster_positions_changed
burrow_changed Squad ZonesGiant on_burrow_changed
field_changed Reserve ZonesGiant on_field_changed
sim_speed_changed TimeSystem ZonesGiant on_sim_speed_changed
scene_changed TimeSystem ZonesGiant on_scene_changed
shot_landed TimeSystem ZonesGiant on_shot_landed
run_ended RunSystem ZonesGiant on_run_ended
boss_requested RunSystem ZonesGiant on_boss_requested
band_born Horde ZonesGiant on_band_born
band_lost Horde ZonesGiant on_band_lost
band_returned Horde ZonesGiant on_band_returned
band_wanted ZonesGiant Horde on_band_wanted
band_ordered ZonesGiant Horde on_band_ordered
area_struck ZonesGiant Horde on_area_struck
tamer_struck ZonesGiant Tamer take_damage
focus_granted ZonesGiant TimeSystem on_focus_granted
rush_called ZonesGiant Squad on_rush_called
rush_called ZonesGiant CameraRig on_rush_called
tamer_shoved ZonesGiant Tamer on_shoved
fence_changed ZonesGiant Tamer on_fence_changed
monster_struck ZonesGiant MonsterHealth on_monster_struck
strike_shown ZonesGiant AttackEffects on_hit_area_shown
sound_wanted ZonesGiant Sounds play
shaken ZonesGiant CameraRig on_shaken
camera_shared ZonesGiant CameraRig on_shared_changed
clock_held ZonesGiant RunSystem on_clock_held
arena_entered ZonesGiant ZonesRide on_stronghold_entered
hostile_ground_changed ZonesGiant ZonesRide on_hostile_ground_changed
arena_entered ZonesGiant ZonesWar on_arena_entered
arena_entered ZonesGiant ZonesLairView on_arena_entered
marks_changed ZonesGiant ZonesTricks on_giant_marks_changed
boss_floored ZonesGiant DuelGate on_boss_floored
boss_called ZonesGiant RunSystem on_boss_called
time_ran_out RunSystem ZonesGiant on_time_ran_out
clock_skipped ZonesLair RunSystem on_clock_skipped
fan_struck ZonesGiant Horde on_fan_struck
surfaced ZonesGiant Horde on_giant_surfaced
surfaced ZonesGiant ZonesTricks on_giant_surfaced
surfaced ZonesGiant ZonesWar on_giant_surfaced
surfaced ZonesGiant ZonesGuard on_giant_surfaced
surfaced ZonesGiant ZonesRelics on_giant_surfaced
surfaced ZonesGiant ZonesPrizes on_giant_surfaced
surfaced ZonesGiant ZonesHud on_giant_surfaced
surfaced ZonesGiant ZonesLair on_giant_surfaced
surfaced ZonesGiant ZonesLairView on_surfaced
blow_chosen ZonesGiant ZonesGiantView on_blow_chosen
blow_chosen ZonesGiant ZonesGiantHud on_blow_chosen
enraged ZonesGiant ZonesGiantView on_enraged
enraged ZonesGiant ZonesGiantHud on_enraged
phase_timed ZonesGiant ZonesGiantView on_phase_timed
phase_changed ZonesGiant ZonesGiantView on_phase_changed
position_changed Tamer ZonesGiantView on_tamer_position_changed
posed ZonesGiant ZonesGiantView on_posed
paw_struck ZonesGiant ZonesGiantView on_paw_struck
sim_speed_changed TimeSystem ZonesGiantView on_sim_speed_changed
phase_changed ZonesGiant ZonesGiantHud on_phase_changed
posed ZonesGiant ZonesGiantHud on_posed
slammed ZonesGiant ZonesGiantHud on_slammed
stagger_changed ZonesGiant ZonesGiantHud on_stagger_changed
paw_struck ZonesGiant ZonesGiantHud on_paw_struck
aim_told ZonesGiant ZonesGiantHud on_aim_told
aim_moved AimPreview ZonesGiant on_aim_moved
techniques_ready Squad ZonesGiant on_techniques_changed
techniques_changed Squad ZonesGiant on_techniques_changed
choosing_changed TimeSystem ZonesGiantHud on_choosing_changed
focus_changed TimeSystem ZonesGiantHud on_focus_changed
view_mode_changed CameraRig ZonesGiantHud on_view_mode_changed
told ZonesLair ZonesHud on_told
sim_speed_changed TimeSystem ZonesLairView on_sim_speed_changed
squad_chosen SquadSelect ZonesWar on_squad_chosen
run_drawn ZonesDraw ZonesTricks on_run_drawn
squad_chosen SquadSelect ZonesTricks on_squad_chosen
sim_speed_changed TimeSystem ZonesTricks on_sim_speed_changed
position_changed Tamer ZonesTricks on_tamer_position_changed
stronghold_freed ZonesWar ZonesTricks on_stronghold_freed
prompt_changed PactSystem ZonesTricks on_pact_prompt_changed
choosing_changed TimeSystem ZonesTricks on_choosing_changed
scene_changed TimeSystem ZonesTricks on_scene_changed
run_ended RunSystem ZonesTricks on_run_ended
boss_requested RunSystem ZonesTricks on_boss_requested
enemies_defeated_by Horde ZonesTricks on_enemies_defeated_by
area_damage_requested CombatSystem ZonesTricks on_area_damage_requested
aim_area_changed AimPreview ZonesTricks on_aim_area_changed
area_struck ZonesTricks Horde on_area_struck
echo_requested ZonesTricks Horde on_area_damage_requested
mud_changed ZonesTricks Horde on_mud_changed
tamer_struck ZonesTricks Tamer take_damage
tamer_shoved ZonesTricks Tamer on_shoved
tamer_slowed ZonesTricks ZonesRide on_tamer_slowed
techniques_ready Squad ZonesRide on_techniques_ready
techniques_changed Squad ZonesRide on_techniques_ready
monster_stages_changed Squad ZonesRide on_monster_stages_changed
place_passed ZonesTricks ZonesWar on_place_passed
crowd_called ZonesTricks ZonesWar on_crowd_called
column_called ZonesTricks ZonesWar on_column_called
gates_changed ZonesTricks ZonesWar on_gates_changed
strike_shown ZonesTricks AttackEffects on_hit_area_shown
sound_wanted ZonesTricks Sounds play
pool_changed ZonesTricks Moor on_pool_changed
marks_changed ZonesTricks ZonesTrickView on_marks_changed
charge_changed ZonesTricks ZonesTrickView on_charge_changed
echo_shown ZonesTricks ZonesTrickView on_echo_shown
blade_turned ZonesTricks ZonesTrickView on_blade_turned
bell_rung ZonesTricks ZonesTrickView on_bell_rung
sim_speed_changed TimeSystem ZonesTrickView on_sim_speed_changed
bell_prompt_changed ZonesTricks ZonesHud on_bell_prompt_changed
told ZonesTricks ZonesHud on_told
told ZonesWar ZonesHud on_told
squad_chosen SquadSelect ZonesRide on_squad_chosen
squad_chosen SquadSelect ZonesHud on_squad_chosen
sim_speed_changed TimeSystem Moor on_sim_speed_changed
sim_speed_changed TimeSystem ZonesWar on_sim_speed_changed
sim_speed_changed TimeSystem ZonesRide on_sim_speed_changed
choosing_changed TimeSystem ZonesRide on_choosing_changed
choosing_changed TimeSystem ZonesHud on_choosing_changed
focus_changed TimeSystem ZonesHud on_focus_changed
position_changed Tamer Moor on_tamer_position_changed
position_changed Tamer ZonesWar on_tamer_position_changed
position_changed Tamer ZonesRide on_tamer_position_changed
position_changed Tamer ZonesHud on_tamer_position_changed
ground_view_changed CameraRig ZonesWar on_ground_view_changed
tilt_changed CameraRig Moor on_tilt_changed
turn_changed CameraRig Moor on_turn_changed
field_changed Reserve ZonesRide on_field_changed
monster_knocked_out MonsterHealth ZonesBard on_monster_knocked_out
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
seat_changed ZonesRide ZonesBard on_seat_changed
seat_changed ZonesBard Tamer on_seat_changed
ridden ZonesBard Tamer on_ridden
alighted ZonesBard Tamer on_alighted
stood_aside ZonesBard Tamer on_stood_aside
turn_changed CameraRig ZonesBard on_turn_changed
steed_changed ZonesBard Squad on_steed_changed
steed_ready ZonesBard Squad on_steed_ready
hand_moved Tamer ZonesBard on_hand_moved
light_tinted ZonesBard Tamer on_light_tinted
lantern_moved ZonesBard ZonesEntranceView on_lantern_moved
climb_changed ZonesRide Squad on_climb_changed
climb_changed ZonesRide ZonesBard on_climb_changed
charged ZonesRide ZonesBard on_charged
steed_lit Squad ZonesBard on_steed_lit
staged_changed ZonesEntrance ZonesBard on_staged_changed
staged_changed EvolutionScene ZonesBard on_staged_changed
run_ended RunSystem ZonesBard on_run_ended
sound_wanted ZonesBard Sounds play
steed_entered Squad ZonesBard on_steed_entered
mounted_changed ZonesRide ZonesBard on_mounted_changed
momentum_changed ZonesRide ZonesBard on_momentum_changed
position_changed Tamer ZonesBard on_tamer_position_changed
walked Tamer ZonesBard on_tamer_walked
monster_damaged MonsterHealth ZonesBard on_monster_damaged
sim_speed_changed TimeSystem ZonesBard on_sim_speed_changed
techniques_ready Squad ZonesBard on_techniques_ready
techniques_changed Squad ZonesBard on_techniques_ready
monster_stages_changed Squad ZonesBard on_monster_stages_changed
hoof_fell ZonesBard AttackEffects on_monster_stepped
camera_pulled ZonesRide CameraRig on_pull_changed
trample_requested ZonesRide Horde on_trample_requested
charge_shown ZonesRide AttackEffects on_hit_area_shown
refused ZonesRide ZonesHud on_refused
saddle_changed Squad ZonesRide on_saddle_changed
landmarks_changed ZonesHud Minimap on_landmarks_changed
message_told ZonesHud Hud on_message_told
boards_changed Hud ZonesHud on_boards_changed
boards_changed Hud ZonesErrandHud on_boards_changed
boards_changed Hud ZonesWarSigns on_boards_changed
boards_changed Hud ZonesObstacleHud on_boards_changed
message_told ZonesErrandHud Hud on_message_told
message_told ZonesEventHud Hud on_message_told
message_told ZonesObstacleHud Hud on_message_told
message_told ZonesPassageHud Hud on_message_told
message_told ZonesGiantHud Hud on_message_told
run_drawn ZonesDraw ZonesErrandView on_run_drawn
run_drawn ZonesDraw ZonesErrandHud on_run_drawn
run_drawn ZonesDraw Summons on_run_drawn
run_drawn ZonesDraw ZonesErrands on_run_drawn
squad_chosen SquadSelect ZonesErrands on_squad_chosen
squad_chosen SquadSelect ZonesErrandHud on_squad_chosen
sim_speed_changed TimeSystem ZonesErrands on_sim_speed_changed
sim_speed_changed TimeSystem ZonesErrandView on_sim_speed_changed
position_changed Tamer ZonesErrands on_tamer_position_changed
position_changed Tamer ZonesErrandHud on_tamer_position_changed
stronghold_entered ZonesWar ZonesErrands on_stronghold_entered
stronghold_left ZonesWar ZonesErrands on_stronghold_left
stronghold_freed ZonesWar ZonesErrands on_stronghold_freed
techniques_ready Squad ZonesErrands on_techniques_changed
techniques_changed Squad ZonesErrands on_techniques_changed
shot_landed TimeSystem ZonesErrands on_shot_landed
aim_moved AimPreview ZonesErrands on_aim_moved
run_ended RunSystem ZonesErrands on_run_ended
boss_requested RunSystem ZonesErrands on_boss_requested
arena_entered ZonesGiant ZonesErrands on_arena_entered
arena_entered ZonesGiant ZonesErrandHud on_arena_entered
guards_changed ZonesWar ZonesErrands on_guards_changed
guards_changed ZonesWar ZonesErrandHud on_guards_changed
guards_alerted ZonesWar ZonesErrands on_guards_alerted
guard_moved ZonesErrands ZonesWar on_guard_moved
guards_dismissed ZonesErrands ZonesWar on_guards_dismissed
roamer_wanted ZonesErrands Horde on_roamer_wanted
roamer_moved ZonesErrands Horde on_roamer_moved
roamer_worn ZonesErrands Horde on_roamer_worn
stone_woken ZonesErrands Horde on_stone_woken
roamer_born Horde ZonesWar on_roamer_born
roamer_gone Horde ZonesWar on_roamer_gone
roamer_left Horde ZonesErrands on_roamer_left
roamer_gone Horde ZonesErrands on_roamer_gone
pack_wanted ZonesErrands Summons on_pack_wanted
pack_led ZonesErrands Summons on_pack_led
pack_freed ZonesErrands Summons on_pack_freed
pack_changed Summons ZonesErrandHud on_pack_changed
told Summons ZonesHud on_told
heart_broken ZonesErrands ZonesLair on_heart_broken
heart_broken ZonesErrands ZonesLairScreen on_heart_broken
vein_broken ZonesErrands ZonesLairScreen on_vein_broken
shell_broken ZonesErrands DuelGate on_shell_broken
rage_broken ZonesErrands DuelGate on_rage_broken
sleep_broken ZonesErrands DuelGate on_sleep_broken
eyes_broken ZonesErrands ZonesGiant on_eyes_broken
sleep_broken ZonesErrands ZonesGiant on_sleep_broken
eyes_broken ZonesErrands DuelGate on_eyes_broken
strike_shown ZonesErrands AttackEffects on_hit_area_shown
sound_wanted ZonesErrands Sounds play
shaken ZonesErrands CameraRig on_shaken
told ZonesErrands ZonesHud on_told
states_changed ZonesErrands ZonesHud on_errand_states_changed
states_changed ZonesErrands ZonesErrandView on_states_changed
states_changed ZonesErrands ZonesErrandHud on_states_changed
spots_changed ZonesErrands ZonesHud on_errand_spots_changed
spots_changed ZonesErrands ZonesErrandHud on_spots_changed
call_changed ZonesErrands ZonesHud on_call_changed
call_changed ZonesErrands ZonesErrandHud on_call_changed
vein_struck ZonesErrands ZonesErrandView on_vein_struck
vein_struck ZonesErrands ZonesErrandHud on_vein_struck
aim_told ZonesErrands ZonesErrandHud on_aim_told
choosing_changed TimeSystem ZonesErrandHud on_choosing_changed
focus_changed TimeSystem ZonesErrandHud on_focus_changed
run_drawn ZonesDraw ZonesRelics on_run_drawn
class_chosen SquadSelect ZonesRelics on_class_chosen
run_drawn ZonesDraw ZonesAltars on_run_drawn
solids_built Moor ZonesAltars on_solids_built
guardian_down ZonesGuard ZonesAltars on_guardian_down
guardian_settled ZonesGuard ZonesAltars on_guardian_settled
hunter_settled ZonesGuard ZonesAltars on_guardian_settled
host_felled Horde ZonesAltars on_host_felled
loot_won ZonesEvents ZonesAltars on_loot_won
event_shown ZonesEvents ZonesAltars on_event_shown
position_changed Tamer ZonesAltars on_tamer_position_changed
prompt_changed PactSystem ZonesAltars on_pact_prompt_changed
choosing_changed TimeSystem ZonesAltars on_choosing_changed
scene_changed TimeSystem ZonesAltars on_scene_changed
sim_speed_changed TimeSystem ZonesAltars on_sim_speed_changed
descended ZonesLair ZonesAltars on_descended
surfaced ZonesGiant ZonesAltars on_giant_surfaced
boss_requested RunSystem ZonesAltars on_boss_requested
run_ended RunSystem ZonesAltars on_run_ended
relics_changed ZonesRelics ZonesAltars on_relics_changed
relics_dimmed ZonesRelics ZonesAltars on_relics_dimmed
relic_placed ZonesRelics ZonesAltars on_relic_placed
opened ZonesAltars ZonesRelics on_altar_opened
altars_changed ZonesAltars ZonesAltarView on_altars_changed
altars_changed ZonesAltars ZonesHud on_altars_changed
altars_changed ZonesAltars ZonesLair on_altars_changed
altars_changed ZonesAltars ZonesEvents on_altars_changed
prompt_changed ZonesAltars ZonesHud on_altar_prompt_changed
told ZonesAltars ZonesHud on_told
strike_shown ZonesAltars AttackEffects on_hit_area_shown
shaken ZonesAltars CameraRig on_shaken
sound_wanted ZonesAltars Sounds play
sim_speed_changed TimeSystem ZonesAltarView on_sim_speed_changed
choosing_changed TimeSystem ZonesRelics on_choosing_changed
sim_speed_changed TimeSystem ZonesRelics on_sim_speed_changed
focus_changed TimeSystem ZonesRelics on_focus_changed
descended ZonesLair ZonesRelics on_descended
boss_requested RunSystem ZonesRelics on_boss_requested
run_ended RunSystem ZonesRelics on_run_ended
techniques_ready Squad ZonesRelics on_techniques_ready
techniques_changed Squad ZonesRelics on_techniques_ready
technique_launched Squad ZonesRelics on_technique_launched
area_damage_requested CombatSystem ZonesRelics on_area_damage_requested
field_changed Reserve ZonesRelics on_field_changed
swap_made Reserve ZonesRelics on_swap_made
monster_knocked_out MonsterHealth ZonesRelics on_monster_knocked_out
monster_revived MonsterHealth ZonesRelics on_monster_revived
position_changed Tamer ZonesRelics on_tamer_position_changed
mounted_changed ZonesRide ZonesRelics on_mounted_changed
enemies_defeated Horde ZonesRelics on_enemies_defeated
pack_changed Summons ZonesRelics on_pack_changed
states_changed ZonesErrands ZonesRelics on_errand_states_changed
choice_changed ZonesRelics TimeSystem on_prize_changed
relics_offered ZonesRelics ZonesRelicScreen on_relics_offered
relic_picked ZonesRelicScreen ZonesRelics on_relic_picked
choice_changed ZonesRelicScreen Sounds on_squad_choice_changed
told ZonesRelics ZonesHud on_told
relics_changed ZonesRelics Horde on_relics_changed
relics_changed ZonesRelics Summons on_relics_changed
relics_changed ZonesRelics DuelGate on_relics_changed
first_free_changed ZonesRelics TimeSystem on_first_free_changed
first_free_changed ZonesRelics TechniqueWheel on_first_free_changed
regen_changed ZonesRelics TimeSystem on_regen_changed
focus_granted ZonesRelics TimeSystem on_focus_granted
echo_requested ZonesRelics Horde on_area_damage_requested
strike_shown ZonesRelics AttackEffects on_hit_area_shown
double_armed ZonesRelics Horde on_double_armed
wave_wanted ZonesRelics Horde on_wave_wanted
power_changed ZonesRelics Squad on_power_changed
haste_changed ZonesRelics Squad on_haste_changed
recharge_wanted ZonesRelics Squad on_recharge_wanted
rider_fights_changed ZonesRelics Squad on_rider_fights_changed
free_launch_wanted ZonesRelics Squad on_free_launch_wanted
charge_granted ZonesRelics AllOutSystem on_charge_granted
seed_elements_changed ZonesRelics ZonesLairScreen on_seed_elements_changed
mark_chosen ZonesLairScreen DuelGate on_mark_chosen
stronghold_freed ZonesWar DuelGate on_stronghold_freed
pack_changed Summons DuelGate on_pack_changed
run_drawn ZonesDraw ZonesEvents on_run_drawn
run_drawn ZonesDraw ZonesEventHud on_run_drawn
run_drawn ZonesDraw ZonesWarSigns on_run_drawn
run_drawn ZonesDraw ZonesEventView on_run_drawn
squad_chosen SquadSelect ZonesEvents on_squad_chosen
run_clock_changed RunSystem ZonesEvents on_run_clock_changed
sim_speed_changed TimeSystem ZonesEvents on_sim_speed_changed
sim_speed_changed TimeSystem ZonesEventView on_sim_speed_changed
choosing_changed TimeSystem ZonesEvents on_choosing_changed
scene_changed TimeSystem ZonesEvents on_scene_changed
run_ended RunSystem ZonesEvents on_run_ended
boss_requested RunSystem ZonesEvents on_boss_requested
arena_entered ZonesGiant ZonesEvents on_arena_entered
position_changed Tamer ZonesEvents on_tamer_position_changed
stronghold_entered ZonesWar ZonesEvents on_stronghold_entered
stronghold_left ZonesWar ZonesEvents on_stronghold_left
armies_changed ZonesWar ZonesEvents on_armies_changed
guardian_called ZonesGuard ZonesEvents on_guardian_called
guardian_settled ZonesGuard ZonesEvents on_guardian_settled
holding_changed ZonesGuard ZonesEvents on_holding_changed
hunter_fell ZonesGuard ZonesEvents on_hunter_fell
pack_changed Summons ZonesEvents on_pack_changed
host_beaten Horde ZonesEvents on_host_beaten
captive_born Horde ZonesEvents on_captive_born
pact_accepted PactSystem ZonesEvents on_pact_accepted
told ZonesEvents ZonesHud on_told
event_shown ZonesEvents ZonesHud on_event_shown
event_shown ZonesEvents ZonesEventHud on_event_shown
event_shown ZonesEvents ZonesWarSigns on_event_shown
event_shown ZonesEvents ZonesEventView on_event_shown
event_changed ZonesEvents ZonesErrands on_event_changed
host_called ZonesEvents ZonesWar on_host_called
host_left ZonesEvents ZonesWar on_host_left
host_set ZonesWar Horde on_host_set
host_line_set ZonesWar Horde on_host_line_set
field_cleared ZonesWar Horde on_field_cleared
captive_wanted ZonesEvents Horde on_captive_wanted
stage_ensured ZonesEvents EvolutionSystem on_stage_ensured
hunt_called ZonesEvents ZonesGuard on_hunt_called
hunt_ended ZonesEvents ZonesGuard on_hunt_ended
hunter_called ZonesGuard ZonesWar on_hunter_called
hunter_wanted ZonesGuard Horde on_hunter_wanted
hunter_recalled ZonesGuard Horde on_hunter_recalled
hunter_left Horde ZonesGuard on_hunter_left
hunter_fell ZonesGuard ZonesWar on_hunter_fell
guard_left ZonesGuard ZonesWar on_guard_left
stronghold_emptied ZonesGuard ZonesWar on_stronghold_emptied
told ZonesGuard ZonesHud on_told
charge_changed ZonesEvents ZonesWar on_charge_changed
charge_changed ZonesEvents Horde on_charge_changed
charge_changed ZonesEvents ZonesRide on_charge_changed
charge_changed ZonesEvents Summons on_charge_changed
charge_changed ZonesEvents ZonesErrandHud on_charge_changed
charge_changed ZonesEvents Sounds on_rush_changed
trample_requested Summons Horde on_trample_requested
fence_changed ZonesEvents Tamer on_fence_changed
scene_held ZonesEvents TimeSystem on_scene_held
armies_scaled ZonesEvents ZonesWar on_armies_scaled
army_grown ZonesEvents ZonesWar on_army_grown
giant_wounded ZonesEvents ZonesGiant on_wounded
relics_changed ZonesRelics ZonesEvents on_relics_changed
prompt_changed PactSystem ZonesEvents on_pact_prompt_changed
trader_prompt_changed ZonesEvents ZonesEventHud on_trader_prompt_changed
trade_wanted ZonesEvents ZonesRelics on_trade_wanted
trade_offered ZonesRelics ZonesRelicScreen on_trade_offered
relic_given ZonesRelicScreen ZonesRelics on_relic_given
trade_ended ZonesRelics ZonesEvents on_trade_ended
tamer_healed ZonesEvents Tamer on_heal_requested
squad_healed ZonesEvents MonsterHealth on_squad_healed
levels_shared ZonesEvents MonsterLevels on_levels_shared
band_hurried ZonesWar Horde on_band_hurried
host_moved ZonesWar ZonesEvents on_host_moved
host_reached ZonesWar ZonesEvents on_host_reached
host_escaped ZonesWar ZonesEvents on_host_escaped
theft_wanted ZonesEvents ZonesRelics on_theft_wanted
loot_carried ZonesEvents Horde on_loot_carried
loot_carried ZonesEvents ZonesLootView on_loot_carried
bearer_moved Horde ZonesEvents on_bearer_moved
bearer_moved Horde ZonesLootView on_bearer_moved
loot_passed Horde ZonesEvents on_loot_passed
secret_wanted ZonesEvents ZonesReveal on_secret_wanted
secret_wanted ZonesRelics ZonesReveal on_secret_wanted
secret_offered ZonesRelics ZonesRelicScreen on_secret_offered
secret_picked ZonesRelicScreen ZonesRelics on_secret_picked
sight_changed ZonesReveal ZonesRelics on_sight_changed
relic_brought ZonesEvents ZonesRelics on_relic_brought
band_rested ZonesWar Horde on_band_rested
band_roused ZonesWar Horde on_band_roused
host_woken Horde ZonesWar on_host_woken
host_woken Horde ZonesEvents on_host_woken
host_joined ZonesWar ZonesEvents on_host_joined
mounted_changed ZonesRide ZonesWar on_mounted_changed
band_shielded ZonesWar Horde on_band_shielded
monster_positions_changed Squad Horde on_monster_positions_changed
shields_told Horde ZonesShieldView on_shields_told
shield_broken Horde ZonesShieldView on_shield_broken
sound_wanted ZonesShieldView Sounds play
event_shown ZonesEvents ZonesTrailView on_event_shown
light_changed ZonesDay ZonesShieldView on_light_changed
light_changed ZonesDay ZonesTrailView on_light_changed
sim_speed_changed TimeSystem ZonesLootView on_sim_speed_changed
sim_speed_changed TimeSystem ZonesShieldView on_sim_speed_changed
sim_speed_changed TimeSystem ZonesTrailView on_sim_speed_changed
relic_stolen ZonesRelics ZonesEvents on_relic_stolen
loot_won ZonesEvents ZonesRelics on_loot_won
stronghold_freed ZonesWar ZonesRelics on_stronghold_freed
host_sent ZonesEvents ZonesWar on_host_sent
enemies_defeated Horde ZonesEvents on_enemies_defeated
moon_changed ZonesEvents ZonesWar on_moon_changed
moon_changed ZonesEvents Horde on_moon_changed
moon_changed ZonesEvents ZonesEventView on_moon_changed
moon_changed ZonesEvents ZonesDay on_moon_changed
gain_scaled ZonesEvents ZonesStorm on_gain_scaled
gain_scaled ZonesStorm MonsterLevels on_xp_scaled
gain_scaled ZonesStorm ProgressionSystem on_xp_scaled
gain_scaled ZonesEvents AllOutSystem on_charge_scaled
all_out_gifted ZonesEvents DuelGate on_all_out_gifted
elite_wanted ZonesEvents Horde on_elite_requested
tilt_changed CameraRig ZonesEventView on_tilt_changed
turn_changed CameraRig ZonesEventView on_turn_changed
sound_wanted ZonesEvents Sounds play
shaken ZonesEvents CameraRig on_shaken
empties_changed ZonesGuard ZonesEventHud on_empties_changed
armies_changed ZonesWar ZonesEventHud on_armies_changed
position_changed Tamer ZonesEventHud on_tamer_position_changed
choosing_changed TimeSystem ZonesEventHud on_choosing_changed
focus_changed TimeSystem ZonesEventHud on_focus_changed
focus_changed TimeSystem ZonesWarSigns on_focus_changed
code_drawn ZonesDraw ZonesOffers on_code_drawn
first_chosen SquadSelect ZonesOffers on_first_chosen
level_wanted ZonesOfferScreen Sounds hold
offered ZonesOffers ZonesOfferScreen on_offered
moves_asked ZonesOffers ZonesOfferScreen on_moves_asked
offer_picked ZonesOfferScreen ZonesOffers on_offer_picked
reroll_asked ZonesOfferScreen ZonesOffers on_reroll_asked
moves_picked ZonesOfferScreen ZonesOffers on_moves_picked
back_asked ZonesOfferScreen ZonesOffers on_back_asked
squad_ready ZonesOffers SquadSelect on_squad_ready
first_reopened ZonesOffers SquadSelect on_first_reopened
choice_changed ZonesOfferScreen Sounds on_squad_choice_changed
choice_refused ZonesOfferScreen Sounds on_squad_choice_refused
places_changed Reserve ZonesPrizes on_places_changed
places_changed Reserve ZonesRelics on_places_changed
places_changed Reserve ReserveStrip on_places_changed
places_changed Reserve PactScreen on_places_changed
places_offered ZonesPrizes ZonesPrizeScreen on_places_offered
spot_told ZonesPrizes ZonesPrizeScreen on_spot_told
field_changed Reserve ZonesPrizeScreen on_field_changed
watched ZonesPrizeScreen CardScene on_prize_watched
hurried ZonesPrizeScreen CardScene on_prize_hurried
accepted ZonesPrizeScreen CardScene on_prize_accepted
left ZonesPrizeScreen CardScene on_prize_left
prize_filmed_changed CardScene ZonesPrizeScreen on_filmed_changed
prize_filmed_changed CardScene HudCurtain on_prize_filmed_changed
prize_ready_changed CardScene ZonesPrizeScreen on_ready_changed
prize_given CardScene ZonesPrizeScreen on_given
prize_lit CardScene PrizeLight on_prize_lit
tilt_changed CameraRig PrizeLight on_tilt_changed
turn_changed CameraRig PrizeLight on_turn_changed
circle_wanted CardScene Squad on_circle_wanted
circle_told Squad CardScene on_circle_told
circle_placed CardScene Squad on_circle_placed
circle_called CardScene Squad on_circle_called
circle_tried CardScene Squad on_circle_tried
circle_veiled CardScene Squad on_circle_veiled
circle_cheered CardScene Squad on_circle_cheered
circle_settled CardScene Squad on_circle_settled
monster_put CardScene Squad on_monster_put
tamer_put CardScene Tamer on_start_drawn
staged_changed EvolutionScene ZonesPrizeView on_staged_changed
based CardScene EvolutionScene on_based
place_picked ZonesPrizeScreen ZonesPrizes on_place_picked
place_gifted ZonesPrizes Reserve on_place_gifted
run_drawn ZonesDraw ZonesObstacleView on_run_drawn
run_drawn ZonesDraw ZonesObstacleHud on_run_drawn
run_drawn ZonesDraw ZonesObstacles on_run_drawn
keys_drawn ZonesDraw SquadSelect on_keys_changed
keys_drawn ZonesDraw ZonesOfferScreen on_keys_changed
keys_changed ZonesObstacles PactScreen on_keys_changed
squad_chosen SquadSelect ZonesObstacles on_squad_chosen
squad_chosen SquadSelect ZonesObstacleHud on_squad_chosen
sim_speed_changed TimeSystem ZonesObstacles on_sim_speed_changed
sim_speed_changed TimeSystem ZonesObstacleView on_sim_speed_changed
choosing_changed TimeSystem ZonesObstacles on_choosing_changed
choosing_changed TimeSystem ZonesObstacleHud on_choosing_changed
focus_changed TimeSystem ZonesObstacleHud on_focus_changed
scene_changed TimeSystem ZonesObstacles on_scene_changed
position_changed Tamer ZonesObstacles on_tamer_position_changed
position_changed Tamer ZonesObstacleHud on_tamer_position_changed
tilt_changed CameraRig ZonesObstacleView on_tilt_changed
turn_changed CameraRig ZonesObstacleView on_turn_changed
techniques_ready Squad ZonesObstacles on_techniques_changed
techniques_changed Squad ZonesObstacles on_techniques_changed
monster_stages_changed Squad ZonesObstacles on_monster_stages_changed
field_changed Reserve ZonesObstacles on_field_changed
monster_knocked_out MonsterHealth ZonesObstacles on_monster_knocked_out
monster_revived MonsterHealth ZonesObstacles on_monster_revived
prompt_changed PactSystem ZonesObstacles on_pact_prompt_changed
shot_landed TimeSystem ZonesObstacles on_shot_landed
aim_moved AimPreview ZonesObstacles on_aim_moved
stronghold_freed ZonesWar ZonesObstacles on_stronghold_freed
run_ended RunSystem ZonesObstacles on_run_ended
boss_requested RunSystem ZonesObstacles on_boss_requested
arena_entered ZonesGiant ZonesObstacles on_arena_entered
arena_entered ZonesGiant ZonesObstacleHud on_arena_entered
ground_changed ZonesObstacles Horde on_ground_changed
ground_healed ZonesObstacles Horde on_ground_healed
shock_moved ZonesObstacles Horde on_shock_moved
gaze_moved ZonesObstacles Horde on_gaze_moved
ground_changed ZonesObstacles Moor on_ground_changed
shock_moved ZonesObstacles Moor on_shock_moved
gaze_moved ZonesObstacles Moor on_gaze_moved
view_opened ZonesObstacles CameraRig on_opened_changed
ground_changed ZonesObstacles ZonesObstacleView on_ground_changed
gaze_moved ZonesObstacles ZonesObstacleView on_gaze_moved
position_changed Tamer ZonesObstacleView on_tamer_position_changed
ground_changed ZonesObstacles ZonesHud on_ground_changed
ground_healed ZonesObstacles ZonesHud on_ground_healed
pair_struck ZonesObstacles Horde on_stone_woken
helper_called ZonesObstacles ZonesObstacleView on_helper_called
states_changed ZonesObstacles ZonesObstacleView on_states_changed
states_changed ZonesObstacles ZonesObstacleHud on_states_changed
prompt_changed ZonesObstacles ZonesObstacleHud on_prompt_changed
aim_told ZonesObstacles ZonesObstacleHud on_aim_told
told ZonesObstacles ZonesHud on_told
strike_shown ZonesObstacles AttackEffects on_hit_area_shown
sound_wanted ZonesObstacles Sounds play
shaken ZonesObstacles CameraRig on_shaken
run_drawn ZonesDraw ZonesStorm on_run_drawn
squad_chosen SquadSelect ZonesStorm on_squad_chosen
sim_speed_changed TimeSystem ZonesStorm on_sim_speed_changed
position_changed Tamer ZonesStorm on_tamer_position_changed
threat_updated Horde ZonesStorm on_threat_updated
run_ended RunSystem ZonesStorm on_run_ended
boss_requested RunSystem ZonesStorm on_boss_requested
arena_entered ZonesGiant ZonesStorm on_arena_entered
relics_changed ZonesRelics ZonesStorm on_relics_changed
storm_called ZonesEvents ZonesStorm on_storm_called
storm_released ZonesEvents ZonesStorm on_storm_released
army_thinned ZonesEvents ZonesWar on_army_thinned
bolt_fallen ZonesStorm Horde on_bolt_fallen
tamer_struck ZonesStorm Tamer take_damage
marks_changed ZonesStorm ZonesTricks on_storm_marks_changed
strike_shown ZonesStorm AttackEffects on_hit_area_shown
sound_wanted ZonesStorm Sounds play
told ZonesStorm ZonesHud on_told
storm_moved ZonesStorm Moor on_storm_moved
storm_moved ZonesStorm ZonesStormView on_storm_moved
storm_moved ZonesStorm ZonesHud on_storm_moved
under_changed ZonesStorm ZonesHud on_under_changed
flashed ZonesStorm ZonesStormView on_flashed
flash_changed ZonesStormView Moor on_flash_changed
sim_speed_changed TimeSystem ZonesStormView on_sim_speed_changed
position_changed Tamer ZonesStormView on_tamer_position_changed
choosing_changed TimeSystem ZonesStormView on_choosing_changed
run_drawn ZonesDraw ZonesQuarter on_run_drawn
squad_chosen SquadSelect ZonesQuarter on_squad_chosen
sim_speed_changed TimeSystem ZonesQuarter on_sim_speed_changed
position_changed Tamer ZonesQuarter on_tamer_position_changed
monster_positions_changed Squad ZonesQuarter on_monster_positions_changed
burrow_changed Squad ZonesQuarter on_burrow_changed
field_changed Reserve ZonesQuarter on_field_changed
run_ended RunSystem ZonesQuarter on_run_ended
boss_requested RunSystem ZonesQuarter on_boss_requested
arena_entered ZonesGiant ZonesQuarter on_arena_entered
flames_moved ZonesQuarter Moor on_flames_moved
flames_burnt ZonesQuarter Horde on_flames_burnt
tamer_struck ZonesQuarter Tamer take_damage
monster_struck ZonesQuarter MonsterHealth on_monster_struck
inside_changed ZonesQuarter ZonesHud on_quarter_inside_changed
danger_changed ZonesQuarter ZonesHud on_danger_changed
told ZonesQuarter ZonesHud on_told
sound_wanted ZonesQuarter Sounds play
flower_wanted Horde Pickups on_flower_wanted
levels_shared ZonesErrands MonsterLevels on_levels_shared
fog_changed ZonesEvents ZonesWar on_fog_changed
fog_changed ZonesEvents ZonesGuard on_fog_changed
fog_changed ZonesEvents Horde on_fog_changed
fog_changed ZonesEvents ZonesHud on_fog_changed
fog_changed ZonesEvents Minimap on_fog_changed
fog_changed ZonesEvents ZonesFogView on_fog_changed
event_shown ZonesEvents ZonesFogView on_event_shown
rare_wanted ZonesEvents Horde on_rare_wanted
walker_dismissed ZonesEvents Horde on_walker_dismissed
walker_moved Horde ZonesEvents on_walker_moved
walker_left Horde ZonesEvents on_walker_left
walker_fell Horde ZonesEvents on_walker_fell
crushed Horde ZonesEvents on_crushed
hunter_struck Horde ZonesEvents on_hunter_struck
choice_granted ZonesEvents PactSystem on_choice_granted
colossus_wanted ZonesEvents Horde on_colossus_wanted
host_led ZonesEvents ZonesWar on_host_led
camera_widened Horde CameraRig on_widened_changed
stronghold_seized ZonesEvents ZonesWar on_stronghold_seized
stronghold_seized ZonesEvents ZonesGuard on_stronghold_seized
lord_wanted ZonesGuard Horde on_lord_wanted
stronghold_freed ZonesWar ZonesEvents on_stronghold_freed
stronghold_retaken ZonesWar ZonesEvents on_stronghold_retaken
stronghold_retaken ZonesWar ZonesHud on_stronghold_retaken
stronghold_retaken ZonesWar Moor on_stronghold_retaken
stronghold_retaken ZonesWar ZonesLair on_stronghold_retaken
stronghold_retaken ZonesWar ZonesTricks on_stronghold_retaken
stronghold_retaken ZonesWar ZonesErrands on_stronghold_retaken
stronghold_retaken ZonesWar DuelGate on_stronghold_retaken
passives_asked PactSystem PactScreen on_passives_asked
passive_picked PactScreen PactSystem on_passive_picked
recruit_passive_chosen PactSystem Squad on_recruit_passive_chosen
guardian_surprised ZonesGuard ZonesWar on_guardian_surprised
muster_changed ZonesEvents ZonesWar on_muster_changed
aways_changed ZonesWar ZonesGuard on_aways_changed
aways_changed ZonesWar ZonesHud on_aways_changed
war_called ZonesEvents ZonesWar on_war_called
war_called ZonesEvents ZonesGuard on_war_called
war_worn ZonesEvents ZonesWar on_war_worn
war_worn ZonesEvents ZonesGuard on_war_worn
war_picked ZonesEvents ZonesWar on_war_picked
band_helped ZonesWar Horde on_band_helped
war_broken ZonesEvents ZonesWar on_war_broken
war_broken ZonesEvents ZonesGuard on_war_broken
war_ended ZonesEvents ZonesWar on_war_ended
war_ended ZonesEvents ZonesGuard on_war_ended
warriors_changed ZonesWar ZonesEvents on_warriors_changed
warriors_beaten ZonesWar ZonesEvents on_warriors_beaten
band_warring ZonesWar Horde on_band_warring
band_settled ZonesWar Horde on_band_settled
bands_clashed ZonesWar Horde on_bands_clashed
clash_shown ZonesWar AttackEffects on_hit_area_shown
duelist_wanted ZonesGuard Horde on_duelist_wanted
guardian_worn ZonesGuard Horde on_guardian_worn
camera_widened ZonesEvents CameraRig on_widened_changed
sim_speed_changed TimeSystem ZonesFogView on_sim_speed_changed
position_changed Tamer ZonesFogView on_tamer_position_changed
focus_changed TimeSystem ZonesFogView on_focus_changed
boulder_set ZonesPassages ZonesPassageView on_boulder_set
run_drawn ZonesDraw ZonesPassageView on_run_drawn
run_drawn ZonesDraw ZonesPassageHud on_run_drawn
run_drawn ZonesDraw ZonesPassages on_run_drawn
squad_chosen SquadSelect ZonesPassages on_squad_chosen
states_changed ZonesErrands ZonesPassages on_errand_states_changed
states_changed ZonesErrands ZonesPassageView on_states_changed
sim_speed_changed TimeSystem ZonesPassages on_sim_speed_changed
sim_speed_changed TimeSystem ZonesPassageView on_sim_speed_changed
position_changed Tamer ZonesPassages on_tamer_position_changed
position_changed Tamer ZonesPassageView on_tamer_position_changed
hp_changed Tamer ZonesPassages on_tamer_hp_changed
choosing_changed TimeSystem ZonesPassages on_choosing_changed
scene_changed TimeSystem ZonesPassages on_scene_changed
charge_changed ZonesEvents ZonesPassageHud on_charge_changed
mounted_changed ZonesRide ZonesPassages on_mounted_changed
techniques_ready Squad ZonesPassages on_techniques_ready
techniques_changed Squad ZonesPassages on_techniques_ready
monster_stages_changed Squad ZonesPassages on_monster_stages_changed
field_changed Reserve ZonesPassages on_field_changed
life_changed MonsterHealth ZonesPassages on_life_changed
monster_knocked_out MonsterHealth ZonesPassages on_monster_knocked_out
monster_revived MonsterHealth ZonesPassages on_monster_revived
run_ended RunSystem ZonesPassages on_run_ended
boss_requested RunSystem ZonesPassages on_boss_requested
arena_entered ZonesGiant ZonesPassages on_arena_entered
gift_moves_listed MovesSystem ZonesPassages on_gift_moves_listed
move_learned MovesSystem ZonesPassages on_move_learned
learning_changed MovesSystem ZonesPassages on_learning_changed
move_picked ZonesPrizeScreen ZonesPassages on_move_picked
left ZonesPrizeScreen ZonesPassages on_choice_left
tilt_changed CameraRig ZonesPassageView on_tilt_changed
turn_changed CameraRig ZonesPassageView on_turn_changed
monster_sent ZonesPassages Reserve on_monster_sent
monster_returned ZonesPassages Reserve on_monster_returned
away_changed ZonesPassages DuelGate on_away_changed
passage_done ZonesPassages ZonesErrands on_passage_done
fits_changed ZonesPassages ZonesErrands on_fits_changed
prompt_changed ZonesPassages ZonesPassageHud on_prompt_changed
trip_begun ZonesPassages ZonesPassageView on_trip_begun
trip_over ZonesPassages ZonesPassageView on_trip_over
trip_left ZonesPassages ZonesPassageHud on_trip_left
boulder_moved ZonesPassages ZonesPassageView on_boulder_moved
guard_moved ZonesPassages ZonesWar on_guard_moved
area_struck ZonesPassages Horde on_area_struck
strike_shown ZonesPassages AttackEffects on_hit_area_shown
sound_wanted ZonesPassages Sounds play
shaken ZonesPassages CameraRig on_shaken
told ZonesPassages ZonesHud on_told
tamer_healed ZonesPassages Tamer on_heal_requested
squad_healed ZonesPassages MonsterHealth on_squad_healed
card_gifted ZonesPassages ProgressionSystem on_card_gifted
moves_wanted ZonesPassages MovesSystem on_gift_moves_wanted
choice_changed ZonesPassages TimeSystem on_prize_changed
moves_offered ZonesPassages ZonesPrizeScreen on_moves_offered
move_gifted ZonesPassages MovesSystem on_move_gifted
run_clock_changed RunSystem ZonesDay on_run_clock_changed
sim_speed_changed TimeSystem ZonesDay on_sim_speed_changed
light_changed ZonesDay Moor on_light_changed
light_changed ZonesDay Horde on_light_changed
light_changed ZonesDay ZonesErrandView on_light_changed
light_changed ZonesDay ZonesObstacleView on_light_changed
light_changed ZonesDay ZonesStormView on_light_changed
light_changed ZonesDay ZonesFogView on_light_changed
run_drawn ZonesDraw ZonesRoads on_run_drawn
run_drawn ZonesDraw ZonesTrail on_run_drawn
stronghold_freed ZonesWar ZonesRoads on_stronghold_freed
stronghold_freed ZonesWar ZonesTrail on_stronghold_freed
stronghold_retaken ZonesWar ZonesRoads on_stronghold_retaken
stronghold_retaken ZonesWar ZonesTrail on_stronghold_retaken
position_changed Tamer ZonesRoads on_tamer_position_changed
position_changed Tamer ZonesTrail on_tamer_position_changed
momentum_changed ZonesRide ZonesRoads on_momentum_changed
momentum_changed ZonesRide ZonesTrail on_momentum_changed
sim_speed_changed TimeSystem ZonesRoads on_sim_speed_changed
sim_speed_changed TimeSystem ZonesTrail on_sim_speed_changed
event_changed ZonesEvents ZonesRoads on_event_changed
event_changed ZonesEvents ZonesTrail on_event_changed
arena_entered ZonesGiant ZonesRoads on_arena_entered
arena_entered ZonesGiant ZonesTrail on_arena_entered
spots_changed ZonesErrands ZonesTrail on_spots_changed
states_changed ZonesErrands ZonesTrail on_states_changed
fits_changed ZonesPassages ZonesTrail on_fits_changed
fugitives_left ZonesWar ZonesTrail on_fugitives_left
fugitives_stopped ZonesWar ZonesTrail on_fugitives_stopped
alarm_raised ZonesWar ZonesTrail on_alarm_raised
flower_wanted ZonesTrail Pickups on_flower_wanted
roads_changed ZonesRoads Moor on_roads_changed
roads_changed ZonesRoads ZonesWar on_roads_changed
free_road_changed ZonesRoads ZonesRide on_free_road_changed
runners_wanted ZonesRoads Summons on_runners_wanted
runners_dismissed ZonesRoads Summons on_runners_dismissed
told ZonesRoads ZonesHud on_told
gait_changed ZonesRide Horde on_gait_changed
gait_changed ZonesRide ZonesHud on_gait_changed
trail_dropped ZonesRide CombatSystem on_trail_dropped
sparks_requested ZonesRide Horde on_sparks_requested
sparked Horde AttackEffects on_chain_struck
dust_raised ZonesRide AttackEffects on_summon_born
focus_flower_collected Pickups ZonesRide on_flower_collected
focus_doubled ZonesRide TimeSystem on_focus_granted
mask_changed ZonesRide ZonesWar on_mask_changed
trampled Horde ZonesRide on_trampled
elite_bumped Horde ZonesRide on_elite_bumped
boss_drawn ZonesDraw DuelGate on_boss_drawn
sight_changed ZonesReveal ZonesLairScreen on_sight_changed
revealed ZonesReveal ZonesHud on_revealed
notches_changed ZonesReveal DuelGate on_boss_notches_changed
run_drawn ZonesDraw ZonesReveal on_run_drawn
stronghold_freed ZonesWar ZonesReveal on_stronghold_freed
stronghold_retaken ZonesWar ZonesReveal on_stronghold_retaken
opened ZonesLair ZonesReveal on_lair_opened
map_wanted PauseMenu ZonesMap on_map_wanted
back_wanted ZonesMap PauseMenu back
moved ZonesMap Sounds on_menu_moved
marked ZonesMap Sounds on_menu_chosen
unmarked ZonesMap Sounds on_back
mark_wanted ZonesMap ZonesMark on_mark_wanted
mark_changed ZonesMark ZonesMap on_mark_changed
mark_moved ZonesMark Minimap on_mark_moved
run_drawn ZonesDraw ZonesMark on_run_drawn
position_changed Tamer ZonesMark on_tamer_position_changed
choosing_changed TimeSystem ZonesMark on_choosing_changed
stronghold_freed ZonesWar ZonesMark on_stronghold_freed
stronghold_retaken ZonesWar ZonesMark on_stronghold_retaken
marchers_changed ZonesWar ZonesMark on_marchers_changed
states_changed ZonesErrands ZonesMark on_errand_states_changed
spots_changed ZonesErrands ZonesMark on_errand_spots_changed
altars_changed ZonesAltars ZonesMark on_altars_changed
event_shown ZonesEvents ZonesMark on_event_shown
storm_moved ZonesStorm ZonesMark on_storm_moved
arena_entered ZonesGiant ZonesMark on_arena_entered
surfaced ZonesGiant ZonesMark on_giant_surfaced
look_chosen SquadSelect ZonesMap on_look_chosen
class_chosen SquadSelect ZonesMap on_class_chosen
run_clock_changed RunSystem ZonesMap on_run_clock_changed
position_changed Tamer ZonesMap on_tamer_position_changed
armies_changed ZonesWar ZonesMap on_armies_changed
marchers_changed ZonesWar ZonesMap on_marchers_changed
stronghold_freed ZonesWar ZonesMap on_stronghold_freed
stronghold_retaken ZonesWar ZonesMap on_stronghold_retaken
aways_changed ZonesWar ZonesMap on_aways_changed
states_changed ZonesPrizes ZonesMap on_prize_states_changed
altars_changed ZonesAltars ZonesMap on_altars_changed
roads_changed ZonesRoads ZonesMap on_roads_changed
states_changed ZonesObstacles ZonesMap on_obstacles_changed
ground_changed ZonesObstacles ZonesMap on_ground_changed
ground_healed ZonesObstacles ZonesMap on_ground_healed
opened ZonesLair ZonesMap on_lair_opened
strength_changed ZonesLair ZonesMap on_boss_strength_changed
sight_changed ZonesReveal ZonesMap on_sight_changed
states_changed ZonesErrands ZonesMap on_errand_states_changed
spots_changed ZonesErrands ZonesMap on_errand_spots_changed
call_changed ZonesErrands ZonesMap on_call_changed
event_shown ZonesEvents ZonesMap on_event_shown
event_told ZonesEventHud ZonesMap on_event_told
storm_moved ZonesStorm ZonesMap on_storm_moved
techniques_ready Squad ZonesMap on_techniques_changed
techniques_changed Squad ZonesMap on_techniques_changed
monster_stages_changed Squad ZonesMap on_monster_stages_changed
monster_knocked_out MonsterHealth ZonesMap on_monster_knocked_out
monster_revived MonsterHealth ZonesMap on_monster_revived
relics_wanted PauseMenu ZonesBranch on_wanted
back_wanted ZonesBranch PauseMenu back
moved ZonesBranch Sounds on_menu_moved
run_drawn ZonesDraw ZonesBranch on_run_drawn
relics_changed ZonesRelics ZonesBranch on_relics_changed
relics_dimmed ZonesRelics ZonesBranch on_relics_dimmed
altars_changed ZonesAltars ZonesBranch on_altars_changed
descended ZonesLair ZonesBranch on_descended
surfaced ZonesGiant ZonesBranch on_giant_surfaced
run_drawn ZonesDraw ZonesStory on_run_drawn
stronghold_freed ZonesWar ZonesStory on_stronghold_freed
stronghold_retaken ZonesWar ZonesStory on_stronghold_retaken
stronghold_entered ZonesWar ZonesStory on_stronghold_entered
stronghold_left ZonesWar ZonesStory on_stronghold_left
descended ZonesLair ZonesStory on_descended
relics_changed ZonesRelics ZonesStory on_relics_changed
event_finished ZonesEvents ZonesStory on_event_finished
step_told ZonesStory StoryKeeper on_step_told
place_changed ZonesStory StoryKeeper on_place_changed
strongholds_changed ZonesStory StoryKeeper on_strongholds_changed
art_told ZonesStory StoryKeeper on_art_told
entrance_wanted ZonesGiant ZonesEntrance on_entrance_wanted
rise_wanted ZonesGiant ZonesEntrance on_rise_wanted
solids_built Moor ZonesEntrance on_solids_built
solids_built Moor EvolutionScene on_solids_built
grass_parted EvolutionScene Moor on_grass_parted
boxed Moor CardScene on_boxed
boxed ZonesObstacleView CardScene on_boxed
boxed ZonesErrandView CardScene on_boxed
boxed ZonesPassageView CardScene on_boxed
boxed ZonesGiantView CardScene on_boxed
held_changed CardScene ZonesGiantView on_scene_held
grass_parted CardScene ZonesGiantView on_grass_parted
steed_paced CardScene ZonesBard on_sim_speed_changed
grass_parted CardScene Moor on_grass_parted
grass_parted CardScene ZonesObstacleView on_grass_parted
staged_changed CardScene ZonesTrickView on_staged_changed
staged_changed CardScene ZonesPrizeView on_staged_changed
staged_changed CardScene ZonesErrandView on_staged_changed
staged_changed CardScene ZonesPassageView on_staged_changed
staged_changed CardScene ZonesAltarView on_staged_changed
staged_changed CardScene ZonesEventView on_staged_changed
staged_changed CardScene ZonesLootView on_staged_changed
staged_changed CardScene ZonesShieldView on_staged_changed
staged_changed CardScene ZonesTrailView on_staged_changed
staged_changed CardScene ZonesVisitView on_staged_changed
staged_changed CardScene ZonesObstacleView on_staged_changed
position_changed Tamer ZonesEntrance on_tamer_position_changed
ended ZonesEntrance ZonesGiant on_entrance_ended
staged_changed ZonesEntrance TimeSystem on_staged_changed
staged_changed ZonesEntrance CameraLook on_staged_changed
staged_changed ZonesEntrance Tamer on_staged_changed
staged_changed ZonesEntrance HudCurtain on_menu_shown_changed
staged_changed ZonesEntrance MonsterBars on_staged_changed
staged_changed ZonesEntrance TargetMarks on_staged_changed
staged_changed ZonesEntrance AttackEffects on_staged_changed
staged_changed ZonesEntrance VolumeEffects on_staged_changed
staged_changed ZonesEntrance Projectiles on_staged_changed
staged_changed ZonesEntrance FruitShots on_staged_changed
staged_changed ZonesEntrance HitEffects on_staged_changed
staged_changed ZonesEntrance Pickups on_staged_changed
staged_changed ZonesEntrance BrambleView on_staged_changed
staged_changed ZonesEntrance ZonesLootView on_staged_changed
staged_changed ZonesEntrance ZonesShieldView on_staged_changed
staged_changed ZonesEntrance ZonesTrailView on_staged_changed
staged_changed ZonesEntrance ZonesVisitView on_staged_changed
staged_changed ZonesEntrance BarrierView on_staged_changed
staged_changed ZonesEntrance Summons on_staged_changed
staged_changed ZonesEntrance LinkView on_staged_changed
staged_changed ZonesEntrance EliteReturn on_staged_changed
staged_changed ZonesEntrance EliteBones on_staged_changed
framed ZonesEntrance CameraRig on_directed
released ZonesEntrance CameraRig on_released
shaken ZonesEntrance CameraRig on_shaken
tamer_led ZonesEntrance Tamer on_led
squad_placed ZonesEntrance Squad on_staged
crowd_hushed ZonesEntrance Horde on_hushed
crowd_unhushed ZonesEntrance Horde on_unhushed
boss_led ZonesEntrance ZonesGiantView on_led
boss_acted ZonesEntrance ZonesGiantView on_acted
boss_met ZonesEntrance ZonesGiantView on_met
voiced ZonesGiantView Sounds play
voice_held ZonesGiantView Sounds hold
boss_slammed ZonesEntrance ZonesGiantView on_slammed
boss_tinted ZonesEntrance ZonesGiantView on_tinted
planted ZonesGiantView ZonesEntrance on_planted
music_hushed ZonesEntrance Sounds on_music_hushed
sound_wanted ZonesEntrance Sounds play
shot_started ZonesEntrance ZonesEntranceView on_shot_started
shot_moved ZonesEntrance ZonesEntranceView on_shot_moved
name_shown ZonesEntrance ZonesEntranceView on_name_shown
closed ZonesEntrance ZonesEntranceView on_closed
run_drawn ZonesDraw ZonesEntranceView on_run_drawn
run_drawn ZonesDraw ZonesEntrance on_run_drawn
boss_parried ZonesEntrance ZonesGiantView on_parried
monster_led ZonesEntrance Squad on_stage_leap
opened ZonesLair ZonesEntranceView on_opened
surfaced ZonesGiant ZonesEntranceView on_surfaced
surfaced ZonesGiant Moor on_surfaced
sank Moor ZonesObstacleView set_position
sank Moor ZonesErrandView set_position
sank Moor ZonesPassageView set_position
sank Moor ZonesPrizeView set_position
sank Moor ZonesAltarView set_position
fall_wanted ZonesGiant ZonesEntrance on_fall_wanted
dimmed ZonesGiant Hd2dFilter on_dimmed
fall_started ZonesEntrance DuelGate on_fall_started
fall_ended ZonesEntrance ZonesGiant on_fall_ended
crowd_swept ZonesEntrance Horde on_swept
crowd_gone ZonesEntrance Horde on_swept_away
boss_eyes_lit ZonesEntrance ZonesGiantView on_eyes_lit
boss_eyes_lit ZonesEntrance ZonesEntranceView on_eyes_lit
eyes_moved ZonesGiantView ZonesEntrance on_eyes_moved
hand_moved ZonesGiantView ZonesEntrance on_hand_moved
tamer_looked ZonesEntrance Tamer on_looked
boss_seen ZonesEntrance ZonesGiantView on_boss_seen
eyes_moved ZonesGiantView ZonesEntranceView on_eyes_moved
run_ended RunSystem ZonesEntrance on_run_ended
boss_requested RunSystem ZonesEntrance on_boss_requested
pace_wanted ZonesEntrance Horde on_sim_speed_changed
pace_wanted ZonesEntrance Tamer on_stage_pace
pace_wanted ZonesEntrance ZonesGiantView on_sim_speed_changed
pace_wanted ZonesEntrance ZonesLairView on_sim_speed_changed
sim_speed_changed TimeSystem ZonesEntrance on_sim_speed_changed
run_drawn ZonesDraw ZonesThreshold on_run_drawn
position_changed Tamer ZonesThreshold on_tamer_position_changed
monster_positions_changed Squad ZonesThreshold on_monster_positions_changed
field_changed Reserve ZonesThreshold on_field_changed
confirm_offered ZonesLair ZonesThreshold on_confirm_offered
words_wanted ZonesThreshold ZonesLairScreen on_words_wanted
looked ZonesLairScreen ZonesThreshold on_looked
marking_changed ZonesLairScreen ZonesThreshold on_marking_changed
entered ZonesLairScreen ZonesThreshold on_entered
left ZonesLairScreen ZonesThreshold on_left
entered ZonesThreshold ZonesLair on_entered
left ZonesThreshold ZonesLair on_left
staged_changed ZonesThreshold ZonesBard on_staged_changed
staged_changed ZonesThreshold Tamer on_staged_changed
staged_changed ZonesThreshold HudCurtain on_menu_shown_changed
staged_changed ZonesThreshold MonsterBars on_staged_changed
staged_changed ZonesThreshold TargetMarks on_staged_changed
staged_changed ZonesThreshold AttackEffects on_staged_changed
staged_changed ZonesThreshold VolumeEffects on_staged_changed
staged_changed ZonesThreshold Projectiles on_staged_changed
staged_changed ZonesThreshold HitEffects on_staged_changed
staged_changed ZonesThreshold Pickups on_staged_changed
staged_changed ZonesThreshold BrambleView on_staged_changed
staged_changed ZonesThreshold ZonesLootView on_staged_changed
staged_changed ZonesThreshold ZonesShieldView on_staged_changed
staged_changed ZonesThreshold ZonesTrailView on_staged_changed
staged_changed ZonesThreshold ZonesVisitView on_staged_changed
staged_changed ZonesThreshold BarrierView on_staged_changed
staged_changed ZonesThreshold Summons on_staged_changed
staged_changed ZonesThreshold LinkView on_staged_changed
staged_changed ZonesThreshold EliteReturn on_staged_changed
staged_changed ZonesThreshold EliteBones on_staged_changed
framed ZonesThreshold CameraRig on_directed
released ZonesThreshold CameraRig on_released
tamer_led ZonesThreshold Tamer on_led
tamer_looked ZonesThreshold Tamer on_looked
squad_placed ZonesThreshold Squad on_staged
dismounted ZonesThreshold ZonesRide dismount
crowd_posed ZonesThreshold Horde on_crowd_posed
crowd_unposed ZonesThreshold Horde on_crowd_unposed
grass_parted ZonesThreshold Moor on_grass_parted
music_hushed ZonesThreshold Sounds on_music_hushed
sound_wanted ZonesThreshold Sounds play
shot_started ZonesThreshold ZonesEntranceView on_shot_started
dimmed ZonesThreshold ZonesEntranceView on_dimmed
closed ZonesThreshold ZonesEntranceView on_threshold_closed
run_drawn ZonesDraw ZonesVisit on_run_drawn
run_drawn ZonesDraw ZonesVisitView on_run_drawn
field_changed Reserve ZonesEvents on_field_changed
visit_began ZonesEvents ZonesVisit on_visit_began
visit_over ZonesEvents ZonesVisit on_visit_over
visit_won ZonesEvents ZonesReveal on_visit_won
progressed ZonesVisit ZonesEvents on_visit_progressed
visit_ended ZonesVisit ZonesEvents on_visit_ended
sim_speed_changed TimeSystem ZonesVisit on_sim_speed_changed
sim_speed_changed TimeSystem ZonesVisitView on_sim_speed_changed
scene_changed TimeSystem ZonesVisit on_scene_changed
shot_landed TimeSystem ZonesVisit on_shot_landed
aim_moved AimPreview ZonesVisit on_aim_moved
techniques_ready Squad ZonesVisit on_techniques_changed
techniques_changed Squad ZonesVisit on_techniques_changed
position_changed Tamer ZonesVisit on_tamer_position_changed
position_changed Tamer ZonesVisitView on_tamer_position_changed
turn_changed CameraRig ZonesVisitView on_turn_changed
turn_changed CameraRig ZonesVisit on_turn_changed
monster_positions_changed Squad ZonesVisit on_monster_positions_changed
field_changed Reserve ZonesVisit on_field_changed
burrow_changed Squad ZonesVisit on_burrow_changed
monster_knocked_out MonsterHealth ZonesVisit on_monster_knocked_out
monster_revived MonsterHealth ZonesVisit on_monster_revived
guests_moved ZonesVisit ZonesVisitView on_guests_moved
darkened ZonesVisit Hd2dFilter on_dimmed
monster_seized ZonesVisit Squad on_monster_seized
monster_seized ZonesVisit ZonesRide on_monster_seized
seized_changed Squad TechniqueWheel on_seized_changed
seized_changed Squad Hud on_seized_changed
area_struck ZonesVisit Horde on_area_struck
crowd_called ZonesVisit ZonesWar on_scream_heard
tamer_struck ZonesVisit Tamer take_damage
tamer_shoved ZonesVisit Tamer on_shoved
marks_changed ZonesVisit ZonesTricks on_giant_marks_changed
aim_told ZonesVisit ZonesGiantHud on_guest_aimed
focus_granted ZonesVisit TimeSystem on_focus_granted
struck_told ZonesVisit ZonesGiantHud on_guest_struck
told ZonesVisit ZonesHud on_told
sound_wanted ZonesVisit Sounds play
shaken ZonesVisit CameraRig on_shaken
camera_widened ZonesVisit CameraRig on_widened_changed
camera_led ZonesVisit CameraRig on_led
camera_kept ZonesVisit CameraRig on_rush_called
staged_changed ZonesEventScene ZonesBard on_staged_changed
staged_changed ZonesEventScene TimeSystem on_staged_changed
staged_changed ZonesEventScene CameraLook on_staged_changed
staged_changed ZonesEventScene Tamer on_staged_changed
staged_changed ZonesEventScene HudCurtain on_menu_shown_changed
staged_changed ZonesEventScene MonsterBars on_staged_changed
staged_changed ZonesEventScene TargetMarks on_staged_changed
staged_changed ZonesEventScene AttackEffects on_staged_changed
staged_changed ZonesEventScene VolumeEffects on_staged_changed
staged_changed ZonesEventScene Projectiles on_staged_changed
staged_changed ZonesEventScene FruitShots on_staged_changed
staged_changed ZonesEventScene HitEffects on_staged_changed
staged_changed ZonesEventScene Pickups on_staged_changed
staged_changed ZonesEventScene BrambleView on_staged_changed
staged_changed ZonesEventScene ZonesLootView on_staged_changed
staged_changed ZonesEventScene ZonesShieldView on_staged_changed
staged_changed ZonesEventScene ZonesTrailView on_staged_changed
staged_changed ZonesEventScene BarrierView on_staged_changed
staged_changed ZonesEventScene Summons on_staged_changed
staged_changed ZonesEventScene LinkView on_staged_changed
staged_changed ZonesEventScene EliteReturn on_staged_changed
staged_changed ZonesEventScene EliteBones on_staged_changed
pace_wanted ZonesEventScene Horde on_sim_speed_changed
pace_wanted ZonesEventScene ZonesWar on_sim_speed_changed
pace_wanted ZonesEventScene ZonesVisit on_sim_speed_changed
pace_wanted ZonesEventScene ZonesVisitView on_sim_speed_changed
framed ZonesEventScene CameraRig on_directed
released ZonesEventScene CameraRig on_released
grass_parted ZonesEventScene Moor on_grass_parted
sound_wanted ZonesEventScene Sounds play
shot_started ZonesEventScene ZonesEntranceView on_shot_started
shot_moved ZonesEventScene ZonesEntranceView on_shot_moved
title_shown ZonesEventScene ZonesEntranceView on_title_shown
dimmed ZonesEventScene ZonesEntranceView on_dimmed
closed ZonesEventScene ZonesEntranceView on_scene_closed
run_drawn ZonesDraw ZonesEventScene on_run_drawn
event_shown ZonesEvents ZonesEventScene on_event_shown
position_changed Tamer ZonesEventScene on_tamer_position_changed
solids_built Moor ZonesEventScene on_solids_built
radar_changed Horde ZonesEventScene on_radar_changed
focus_changed TimeSystem ZonesEventScene on_focus_changed
scene_changed TimeSystem ZonesEventScene on_scene_changed
choosing_changed TimeSystem ZonesEventScene on_choosing_changed
event_scenes_changed Settings ZonesEventScene on_scenes_allowed
sim_speed_changed TimeSystem ZonesEventScene on_sim_speed_changed
""".strip().split("\n")
out = ["[gd_scene format=3]\n"]
out += [f'[ext_resource type="{t}" path="{p}" id="{i}"]' for t, p, i in EXT]
out.append('\n[sub_resource type="PlaneMesh" id="ground_mesh"]\nresource_local_to_scene = true\nmaterial = ExtResource("ground")\n')
out.append('[sub_resource type="Environment" id="sky"]\nbackground_mode = 1\nbackground_color = Color(0.102, 0.1333, 0.149, 1)\n'
           'ambient_light_source = 2\nambient_light_color = Color(1, 1, 1, 1)\nambient_light_energy = 0.6\n')
out.append('[node name="Main" instance=ExtResource("main")]\n')
out.append('[node name="Moor" type="Node3D" parent="." index="0"]\nscript = ExtResource("s_moor")\nconfig = ExtResource("zones")\nterrain = ExtResource("moor")\nshade_shader = ExtResource("shade_shader")\n'
           'arena = ExtResource("arena")\nground_material = ExtResource("ground")\nplant_material = ExtResource("plants")\n'
           'banner_material = ExtResource("banners")\noak_material = ExtResource("oak")\nrock_material = ExtResource("rocks")\n'
           + "".join(f'{n}_material = ExtResource("{m}")\n' for n, m in (("wood", "wood"), ("iron", "iron"), ("shell", "shell"), ("dead", "dead"), ("reed", "reeds"), ("stone", "stone"))) +
           'standing_shapes = Array[Mesh]([ExtResource("rock1"), ExtResource("rock12"), ExtResource("rock6")])\n'
           'boulder_shapes = Array[Mesh]([ExtResource("rock15"), ExtResource("rock13"), ExtResource("rock14"), ExtResource("rock9")])\niron_shapes = Array[Mesh]([ExtResource("rock2"), ExtResource("rock3")])\nsky = SubResource("sky")\n')
for name in grounded:
    out.append(f'[node name="{name}" parent="."]\nterrain = ExtResource("moor")\n' + MORE.get(name, ""))
out.append('[node name="WorldEnvironment" parent="Arena" index="1"]\nenvironment = SubResource("sky")\n')
out.append('[node name="RunSystem" parent="."]\nwave = ExtResource("wave")\nboss_comes_out = true\n')
out.append('[node name="MonsterLevels" parent="."]\nconfig = ExtResource("levels")\n')
out.append('[node name="EvolutionSystem" parent="."]\nlevels_config = ExtResource("levels")\n')
out.append('[node name="ZonesPrizeView" type="Node3D" parent="."]\nscript = ExtResource("s_prize_view")\nconfig = ExtResource("zones")\nterrain = ExtResource("moor")\nmaterial = ExtResource("prize")\n')
out.append('[node name="PrizeLight" type="Node3D" parent="."]\nscript = ExtResource("s_prize_light")\nterrain = ExtResource("moor")\nbones_config = ExtResource("field_bones")\nfilm = ExtResource("prize_film")\n')
out.append('[node name="ZonesAltarView" type="Node3D" parent="."]\nscript = ExtResource("s_altar_view")\nconfig = ExtResource("zones")\nterrain = ExtResource("moor")\nmodel = ExtResource("altar")\ncloth = ExtResource("altar_cloth")\n'
           'light_material = ExtResource("prize")\nglow_shader = ExtResource("glow_shader")\n')
out.append('[node name="ZonesAltars" type="Node" parent="."]\nscript = ExtResource("s_altars")\nconfig = ExtResource("zones")\narena = ExtResource("arena")\nrise_sound = ExtResource("altar_rise")\nplace_sound = ExtResource("relic_shown")\n')
out.append('[node name="ZonesLairView" type="Node3D" parent="."]\nscript = ExtResource("s_lair_view")\nconfig = ExtResource("zones")\nterrain = ExtResource("moor")\nlight_material = ExtResource("prize")\n'
           'rock_material = ExtResource("rocks")\nplug_shapes = Array[Mesh]([ExtResource("rock13"), ExtResource("rock15"), ExtResource("rock14")])\n')
out.append('[node name="ZonesTrickView" type="Node3D" parent="."]\nscript = ExtResource("s_trick_view")\nconfig = ExtResource("zones")\nterrain = ExtResource("moor")\n'
           'mark_material = ExtResource("mark")\nboss_look = ExtResource("mark_boss")\nplace_look = ExtResource("mark_place")\nlight_material = ExtResource("prize")\noak_material = ExtResource("oak")\nwood_material = ExtResource("wood")\niron_material = ExtResource("iron")\n')
out.append('[node name="ZonesGiantView" type="Node3D" parent="."]\nscript = ExtResource("s_giant_view")\nconfig = ExtResource("zones")\nterrain = ExtResource("moor")\n')
out.append('[node name="ZonesEntrance" type="Node" parent="."]\nscript = ExtResource("s_entrance")\nconfig = ExtResource("entrance")\nfall_config = ExtResource("fall")\nrise_config = ExtResource("rise")\nterrain = ExtResource("moor")\n')
out.append('[node name="ZonesThreshold" type="Node" parent="."]\nscript = ExtResource("s_threshold")\nconfig = ExtResource("threshold")\nterrain = ExtResource("moor")\n')
out.append('[node name="ZonesEventScene" type="Node" parent="."]\nscript = ExtResource("s_event_scene")\nconfig = ExtResource("event_scenes")\nzones = ExtResource("zones")\nterrain = ExtResource("moor")\n')
out.append('[node name="ZonesEntranceView" type="Node3D" parent="."]\nscript = ExtResource("s_entrance_view")\nconfig = ExtResource("zones")\nscene_config = ExtResource("entrance")\nterrain = ExtResource("moor")\n'
           'light_shader = ExtResource("scene_shader")\nscarf_shader = ExtResource("scarf_shader")\nname_font = ExtResource("name_font")\n')
out.append('[node name="ZonesErrandView" type="Node3D" parent="."]\nscript = ExtResource("s_errand_view")\nconfig = ExtResource("zones")\nterrain = ExtResource("moor")\nbody_material = ExtResource("errand")\n'
           'light_material = ExtResource("prize")\nstone_shape = ExtResource("rock1")\n')
out.append('[node name="ZonesEventView" type="Node3D" parent="."]\nscript = ExtResource("s_event_view")\ntrader_picture = ExtResource("trader")\nconfig = ExtResource("zones")\nterrain = ExtResource("moor")\nmaterial = ExtResource("prize")\n')
out.append('[node name="ZonesVisitView" type="Node3D" parent="."]\nscript = ExtResource("s_visit_view")\nconfig = ExtResource("zones")\nterrain = ExtResource("moor")\n')
out.append('[node name="ZonesVisit" type="Node" parent="."]\nscript = ExtResource("s_visit")\nconfig = ExtResource("zones")\nterrain = ExtResource("moor")\n')
out.append('[node name="ZonesLootView" type="Node3D" parent="."]\nscript = ExtResource("s_loot_view")\nterrain = ExtResource("moor")\n')
out.append('[node name="ZonesShieldView" type="MultiMeshInstance3D" parent="."]\nscript = ExtResource("s_shield_view")\nterrain = ExtResource("moor")\nshield_shader = ExtResource("shield_shader")\nbreak_sound = ExtResource("break")\n')
out.append('[node name="ZonesTrailView" type="MultiMeshInstance3D" parent="."]\nscript = ExtResource("s_trail_view")\nconfig = ExtResource("zones")\nprints = ExtResource("print_numbers")\nterrain = ExtResource("moor")\nmaterial = ExtResource("prints")\n')
out.append('[node name="ZonesObstacleView" type="Node3D" parent="."]\nscript = ExtResource("s_obstacle_view")\nconfig = ExtResource("zones")\nterrain = ExtResource("moor")\nbody_material = ExtResource("obstacle")\nmist_shader = ExtResource("mist_shader")\neye_shader = ExtResource("eye_shader")\n'
           'light_material = ExtResource("prize")\nrock_shapes = Array[Mesh]([ExtResource("rock6"), ExtResource("rock2"), ExtResource("rock3")])\nshard_shapes = Array[Mesh]([ExtResource("rock12"), ExtResource("rock9")])\n')
out.append('[node name="ZonesPassageView" type="Node3D" parent="."]\nscript = ExtResource("s_passage_view")\nconfig = ExtResource("zones")\nterrain = ExtResource("moor")\nrock_material = ExtResource("rocks")\nlight_material = ExtResource("prize")\n'
           'stone_shapes = Array[Mesh]([ExtResource("rock6"), ExtResource("rock1"), ExtResource("rock2"), ExtResource("rock3")])\n')
out.append('[node name="ZonesPassages" type="Node" parent="."]\nscript = ExtResource("s_passages")\nconfig = ExtResource("zones")\nterrain = ExtResource("moor")\narena = ExtResource("arena")\nroll_sound = ExtResource("stomp")\n')
out.append('[node name="ZonesStorm" type="Node" parent="."]\nscript = ExtResource("s_storm")\nconfig = ExtResource("zones")\nelement = ExtResource("lightning")\nsheet = ExtResource("bolt_sheet")\n'
           'warning_sound = ExtResource("bolt_warning")\nstrike_sound = ExtResource("bolt_strike")\nfar_sound = ExtResource("thunder_far")\nrain_sound = ExtResource("storm_rain")\n')
out.append('[node name="ZonesStormView" type="Node" parent="."]\nscript = ExtResource("s_storm_view")\nrain_shader = ExtResource("rain_shader")\n')
out.append('[node name="ZonesFogView" type="Node" parent="."]\nscript = ExtResource("s_fog_view")\nterrain = ExtResource("moor")\nfog_shader = ExtResource("fog_shader")\n')
out.append('[node name="ZonesBard" type="Node3D" parent="."]\nscript = ExtResource("s_bard")\nmodel_scene = ExtResource("bard_model")\nterrain = ExtResource("moor")\nmelt_sound = ExtResource("bard_melt")\nclose_sound = ExtResource("bard_close")\nfall_sound = ExtResource("bard_fall")\nhoof_sound = ExtResource("bard_hoof")\nlantern_sound = ExtResource("lantern_shut")\n')
out.append('[node name="ZonesDay" type="Node" parent="."]\nscript = ExtResource("s_day")\nconfig = ExtResource("zones")\n')
out.append('[node name="ZonesRoads" type="Node" parent="."]\nscript = ExtResource("s_roads")\nconfig = ExtResource("zones")\n')
out.append('[node name="ZonesTrail" type="Node" parent="."]\nscript = ExtResource("s_trail")\nconfig = ExtResource("zones")\narena = ExtResource("arena")\n')
out.append('[node name="ZonesQuarter" type="Node" parent="."]\nscript = ExtResource("s_quarter")\nconfig = ExtResource("zones")\nelement = ExtResource("fire")\nburn_sound = ExtResource("burn")\nnear_sound = ExtResource("fire_near")\n')
out.append('[node name="DuelGate" parent="."]\nback_scene = "res://scenes/moor.tscn"\n')
out.append('[node name="Reserve" parent="."]\nconfig = ExtResource("reserve_numbers")\n')
out.append('[node name="ZonesStory" type="Node" parent="."]\nscript = ExtResource("s_story")\n')
out.append('[node name="StoryKeeper" parent="."]\ntells_elites = false\nkeeps_first_only = true\n')
out.append('[node name="PauseMenu" parent="."]\nhas_map = true\nhas_relics = true\n')
out.append('[node name="ZonesBranch" parent="." instance=ExtResource("branch")]\n')
out.append('[node name="SquadSelect" parent="."]\nscript = ExtResource("s_squad_select")\n')
for name, kind, script in (("ZonesDraw", "Node", "s_draw"), ("ZonesPrizes", "Node", "s_prizes"), ("ZonesWar", "Node", "s_war"), ("ZonesTricks", "Node", "s_tricks"), ("ZonesGuard", "Node", "s_guard"), ("ZonesRide", "Node", "s_ride"), ("ZonesHud", "CanvasLayer", "s_hud"), ("ZonesPrizeScreen", "CanvasLayer", "s_prize_screen"), ("ZonesLair", "Node", "s_lair"), ("ZonesLairScreen", "CanvasLayer", "s_lair_screen"), ("ZonesReveal", "Node", "s_reveal"), ("ZonesRelics", "Node", "s_relics"), ("ZonesRelicScreen", "CanvasLayer", "s_relic_screen"), ("ZonesGiant", "Node", "s_giant"), ("ZonesGiantHud", "CanvasLayer", "s_giant_hud"), ("ZonesErrands", "Node", "s_errands"), ("ZonesErrandHud", "CanvasLayer", "s_errand_hud"), ("ZonesEvents", "Node", "s_events"), ("ZonesEventHud", "CanvasLayer", "s_event_hud"), ("ZonesWarSigns", "CanvasLayer", "s_war_signs"), ("ZonesOffers", "Node", "s_offers"), ("ZonesOfferScreen", "CanvasLayer", "s_offer_screen"), ("ZonesObstacles", "Node", "s_obstacles"), ("ZonesObstacleHud", "CanvasLayer", "s_obstacle_hud"), ("ZonesPassageHud", "Node", "s_passage_hud"), ("ZonesMark", "CanvasLayer", "s_mark"), ("ZonesMap", "CanvasLayer", "s_map")):
    out.append(f'[node name="{name}" type="{kind}" parent="."]\nscript = ExtResource("{script}")\n'
               + ('config = ExtResource("zones")\n' if script not in ("s_offers", "s_offer_screen") else "")
               + ('roster = ExtResource("roster")\n' if script == "s_offers" else "")
               + ('squad_config = ExtResource("squad_numbers")\nlinks_config = ExtResource("links")\n' if script == "s_offer_screen" else "")
               + ('reserve_config = ExtResource("reserve_numbers")\n' if script == "s_draw" else "")
               + ('terrain = ExtResource("moor")\n' if script in ("s_hud", "s_mark", "s_war_signs") else "")
               + ('arena = ExtResource("arena")\n' if script == "s_giant" else "")
               + ('tamer_scene = ExtResource("tamer_model")\n' if script == "s_map" else "")
               + ('tamer_data = ExtResource("tamer")\n' if script == "s_ride" else "")
               + ('chart = ExtResource("chart")\n' if script in ("s_draw", "s_offers", "s_offer_screen", "s_giant", "s_errands", "s_lair_screen", "s_reveal", "s_obstacles", "s_map") else "")
               + ('terrain = ExtResource("moor")\n' if script in ("s_giant_hud", "s_errand_hud", "s_event_hud", "s_obstacle_hud") else "")
               + ('call_sound = ExtResource("warning")\ncharge_sound = ExtResource("roar")\n' if script == "s_events" else "")
               + ('slam_type = ExtResource("earth")\nslam_sound = ExtResource("stomp")\nroar_sound = ExtResource("roar")\nhit_sound = ExtResource("hit")\n' if script == "s_giant" else "")
               + ('hit_sound = ExtResource("hit")\nbreak_sound = ExtResource("break")\n' if script == "s_errands" else "")
               + ('break_sound = ExtResource("break")\n' if script == "s_obstacles" else "")
               + ('stats_config = ExtResource("stats")\nlinks_config = ExtResource("links")\n' if script == "s_prize_screen" else ""))
for link in LINKS:
    signal, source, target, method = link.split()
    out.append(f'[connection signal="{signal}" from="{source}" to="{target}" method="{method}"]')
out.append('\n[editable path="Arena"]')
open("scenes/moor.tscn", "w").write("\n".join(out) + "\n")
print(len(grounded), "nodi col rilievo")
