extends CanvasLayer
## Scena di prova del passo M21 delle mosse: Acqua e occhi
## (scenes/tests/test_moves_water_eyes.tscn). Le 5 mosse nuove (Rogue Wave,
## Evil Eye, Eye Beam coi dati; Hot Spring, la pozza sotto il domatore, ed Ebb
## Tide, il domatore che ricorda il danno degli ultimi secondi) e le
## alterazioni di Forma, Finale e Scia accese in questo passo per le mosse
## d'Acqua e degli occhi (Water Jet, Sea Spray, Ripple, Downpour, Bubble Guard
## e le nuove), più gli Scambi delle protezioni che chiedono codice (Bubble
## Guard che para un colpo solo, "dura il doppio, protegge metà").
## Niente squadra: la prova fa da squadra (il mostro che lancia è la medusa,
## al posto 0, ferma accanto al domatore). Il domatore c'è davvero: scudo,
## cure, vita persa e chi l'ha colpito passano dai segnali veri. Niente al
## caso: nemici messi a mano, fermi, gli altri tolti.
## Ripple che parte dal domatore lanciato dalla squadra si prova in
## test_alterations (parte 8).
##
## 1. I dati: genere, gesto, stato (il rallentato; Evil Eye in mano al tasso il
##    corrotto), le righe delle liste di medusa e tasso collegate ai file, la
##    descrizione, le 3 alterazioni di ognuna nel gioco (anche le mosse
##    d'Acqua di prima).
## 2. Le mosse nuove: ognuna fa quello che dice.
## 3. Ogni alterazione accesa: cambia quello che dice e niente altro.
## Alla fine: "Acqua e occhi: tutto come previsto (N controlli)." Con
## -- --quit-at-end si chiude da sola; -- --pose=N (vedi POSES) lancia di
## continuo una mossa per guardarla.

const ROGUE_WAVE: TechniqueData = preload("res://data/moves/water/rogue_wave.tres")
const HOT_SPRING: TechniqueData = preload("res://data/moves/water/hot_spring.tres")
const EBB_TIDE: TechniqueData = preload("res://data/moves/water/ebb_tide.tres")
const EVIL_EYE: TechniqueData = preload("res://data/moves/body/evil_eye.tres")
const EYE_BEAM: TechniqueData = preload("res://data/moves/body/eye_beam.tres")
const WATER_JET: TechniqueData = preload("res://data/moves/water/water_jet.tres")
const SEA_SPRAY: TechniqueData = preload("res://data/moves/water/sea_spray.tres")
const RIPPLE: TechniqueData = preload("res://data/moves/water/ripple.tres")
const DOWNPOUR: TechniqueData = preload("res://data/moves/water/downpour.tres")
const BUBBLE_GUARD: TechniqueData = preload("res://data/moves/water/bubble_guard.tres")
const MEDUSA: MonsterData = preload("res://data/monsters/medusa_ciclope.tres")
const TASSO: MonsterData = preload("res://data/monsters/tasso_occhi.tres")
const WATER: TypeData = preload("res://data/types/water.tres")
const ALTERATIONS: MoveAlterationsConfig = preload("res://data/config/move_alterations.tres")
## Le mosse nuove: [mossa, gesto, livello nella lista della medusa (0 = da
## obiettivo), obiettivo, cartella].
const NEW_MOVES: Array = [
	[ROGUE_WAVE, TechniqueData.Gesture.CONE, 9, MoveEntry.Goal.NONE, "/water"],
	[HOT_SPRING, TechniqueData.Gesture.TAMER_GUARD, 6, MoveEntry.Goal.NONE, "/water"],
	[EBB_TIDE, TechniqueData.Gesture.TAMER_GUARD, 0, MoveEntry.Goal.TAMER_SAVED, "/water"],
	[EVIL_EYE, TechniqueData.Gesture.SINGLE_STRIKE, 3, MoveEntry.Goal.NONE, "/body"],
	[EYE_BEAM, TechniqueData.Gesture.LONG_LINE, 12, MoveEntry.Goal.NONE, "/body"],
]
## Le pose: [mossa, alterazioni prese].
const POSES: Array = [
	[ROGUE_WAVE, []],
	[EVIL_EYE, []],
	[EYE_BEAM, []],
	[HOT_SPRING, []],
	[EBB_TIDE, []],
	[WATER_JET, [&"water_jet_shape"]],
	[WATER_JET, [&"long_line_shape", &"water_jet_shape"]],
	[SEA_SPRAY, [&"cone_shape"]],
	[ROGUE_WAVE, [&"cone_shape", &"rogue_wave_trade"]],
	[RIPPLE, [&"ripple_finale"]],
	[DOWNPOUR, []],
	[DOWNPOUR, [&"downpour_clouds"]],
	[DOWNPOUR, [&"rain_shape"]],
	[EYE_BEAM, [&"long_line_shape"]],
	[HOT_SPRING, [&"hot_spring_shape", &"guard_finale"]],
	[BUBBLE_GUARD, [&"guard_finale", &"bubble_guard_trade"]],
]
## Il mostro che lancia sta qui rispetto al domatore e mira verso destra.
const CASTER_OFFSET: Vector2 = Vector2(-3.0, 3.0)
const AIM: Vector2 = Vector2.RIGHT
## Il centro mirato dei colpi su un cerchio, rispetto al mostro.
const CIRCLE_AT: Vector2 = Vector2(7.0, 0.0)
const ENEMY_HP: float = 1000.0
const DAMAGE_TOLERANCE: float = 0.001
const SIZE_TOLERANCE: float = 0.001
const SECONDS_TOLERANCE: float = 0.05
const FIND_TOLERANCE: float = 0.05
## Secondi di gioco da aspettare.
const WAIT_SHORT: float = 0.15
const POSE_EVERY: float = 3.0
const CLEAR_RADIUS: float = 200.0
## Quanto si aspetta al massimo che finiscano le aree delle prove di prima.
const CLEAR_WAIT: float = 15.0
const KILL_DAMAGE: float = 1.0e9
## Il colpo che il domatore prende nelle prove dello scudo e di Ebb Tide.
const TAMER_HIT: float = 10.0
## Quanto si sposta il domatore nelle prove delle cose che lo seguono.
const TAMER_STEP: Vector2 = Vector2(4.0, 0.0)

@export var horde: Horde
@export var combat: CombatSystem
@export var attack_effects: AttackEffects
@export var volume_effects: VolumeEffects
@export var tamer: Tamer

var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _quit_at_end: bool = false
var _pose: int = 0
var _label: Label
var _marker: MeshInstance3D
var _game_time: float = 0.0

var _capturing: bool = false
var _areas: Array = []  # [forma, a, b, misura, colpo, secondi della prova]
var _grounds: Array = []  # [forma, a, b, misura, secondi, variante]
var _shown: Array = []  # [forma, a, b, misura, variante]
var _volumes: Array[VfxVolume] = []
var _rewound: Array[int] = []
## Le cure chieste dal combattimento (la quota di ognuna), dall'ultimo _heals.clear().
var _heals: Array[float] = []
var _broken: int = 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = clampi(arg.trim_prefix("--pose=").to_int(), 0, POSES.size())
	combat.area_damage_requested.connect(_on_area)
	combat.ground_area_started.connect(_on_ground)
	combat.hit_area_shown.connect(_on_shown)
	attack_effects.volume_requested.connect(_on_volume)
	tamer.rewound.connect(func(amount: int) -> void: _rewound.append(amount))
	tamer.shield_broken.connect(func() -> void: _broken += 1)
	combat.tamer_heal_requested.connect(func(fraction: float) -> void: _heals.append(fraction))
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.offset_right = -16.0
	_label.offset_top = 16.0
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	_make_marker()
	if _pose > 0:
		_run_pose(_pose - 1)
	else:
		_run()


## Vita dei mostri (V7): altri mostri fermi, dopo quello che lancia (slot 1, 2...).
var _extra_monsters: PackedVector2Array = PackedVector2Array()


func _process(delta: float) -> void:
	_game_time += delta
	var at: Vector2 = _caster()
	if _marker != null:
		_marker.global_position = Vector3(at.x, 0.3, at.y)
	# Il combattimento sa dov'è il mostro (i getti che girano partono da lui),
	# più i mostri in più di una prova (vita dei mostri, V7: Hot Spring).
	var positions: PackedVector2Array = PackedVector2Array([at])
	positions.append_array(_extra_monsters)
	combat.on_monster_positions_changed(positions)


# --- Le prove -------------------------------------------------------------------

func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_move_tamer(Vector2.ZERO)
	combat.on_techniques_ready([_live(RIPPLE)] as Array[TechniqueData], [MEDUSA] as Array[MonsterData], PackedInt32Array([0]))
	_check_data()
	_label.text = "Mosse nuove"
	await _test_rogue_wave()
	await _test_water_jet()
	await _test_sea_spray()
	await _test_deep_mark()
	await _test_downpour()
	_test_guarded_monsters()
	await _test_evil_eye()
	await _test_eye_beam()
	await _test_hot_spring()
	await _test_ebb_tide()
	_label.text = "Alterazioni"
	await _test_jet_fan()
	await _test_jet_sweep()
	await _test_beam_alterations()
	await _test_cone_rings()
	await _test_rogue_trade()
	await _test_ripple()
	await _test_downpour_follows()
	await _test_downpour_clouds()
	await _test_evil_eye_alterations()
	await _test_bubble_guard()
	await _test_spring_alterations()
	await _test_ebb_alterations()
	_finish()


# 1. I dati.
func _check_data() -> void:
	for row: Array in NEW_MOVES:
		var move: TechniqueData = row[0]
		var tag: String = move.display_name
		var body: bool = row[4] == "/body"
		var kind_ok: bool = move.move_kind == (TechniqueData.MoveKind.BODY if body else TechniqueData.MoveKind.ELEMENT) and move.gesture == row[1] and move.resource_path.get_base_dir().ends_with(row[4])
		if body:
			kind_ok = kind_ok and move.body_part == TechniqueData.BodyPart.EYES and MEDUSA.body_part_type(0, TechniqueData.BodyPart.EYES) == WATER
		else:
			kind_ok = kind_ok and move.type == WATER and WATER.gestures.has(move.gesture)
		_check(tag, "%s, gesto giusto" % ("catalogo del corpo (occhi)" if body else "catalogo dell'Acqua"), kind_ok, "genere %d, gesto %d" % [move.move_kind, move.gesture])
		if move == ROGUE_WAVE or move == EYE_BEAM:
			_check(tag, "lascia solo il segno: non rallenta", not move.leaves_element_state and move.leaves_mark, "")
		else:
			_check(tag, "lascia il rallentato (lo stato dell'Acqua)", move.element_in(MEDUSA, 0).element_state == TypeData.ElementState.SLOW and move.leaves_element_state, "")
		var entry: MoveEntry = _row(MEDUSA, move.display_name)
		var where_ok: bool = entry != null and entry.move == move
		if entry != null and int(row[2]) > 0:
			where_ok = where_ok and entry.level == row[2]
		elif entry != null:
			where_ok = where_ok and entry.goal == row[3]
		_check(tag, "la riga della lista della medusa è collegata al file (%s)" % ("livello %d" % row[2] if int(row[2]) > 0 else "obiettivo %s" % MoveEntry.Goal.keys()[row[3]]), where_ok, "")
		_check(tag, "la descrizione si scrive: \"%s\"" % TechniqueInfo.describe(move), TechniqueInfo.describe(move) != "", "")
	var tasso_row: MoveEntry = _row(TASSO, "Evil Eye")
	_check("Evil Eye", "nella lista del tasso (livello 9) è collegata al file, e in mano a lui corrompe", tasso_row != null and tasso_row.move == EVIL_EYE and tasso_row.level == 9 and EVIL_EYE.element_in(TASSO, 0).element_state == TypeData.ElementState.CORRUPTED, "")
	# Le 3 alterazioni nel gioco: delle mosse nuove e di quelle d'Acqua di prima.
	for move: TechniqueData in [ROGUE_WAVE, HOT_SPRING, EBB_TIDE, EVIL_EYE, EYE_BEAM, WATER_JET, SEA_SPRAY, RIPPLE, DOWNPOUR, BUBBLE_GUARD]:
		var options: Array[MoveAlterationData] = _rules().alteration_options_for(move, {})
		var names: PackedStringArray = PackedStringArray()
		for alteration: MoveAlterationData in options:
			names.append(String(alteration.id))
		_check(move.display_name, "le sue 3 alterazioni sono nel gioco (%s)" % ", ".join(names), options.size() == 3, "")


# Le regole dei potenziamenti, come le legge la squadra.
func _rules() -> MoveUpgradesConfig:
	return load("res://data/config/move_upgrades.tres") as MoveUpgradesConfig


# Rogue Wave: un cono largo che fa danno e porta tutti nello stesso punto.
func _test_rogue_wave() -> void:
	var tag: String = "Rogue Wave"
	var live: TechniqueData = _live(ROGUE_WAVE)
	await _clear_field()
	var origin: Vector2 = _caster()
	var half: float = deg_to_rad(live.angle_degrees) * 0.5
	var inside: Array[Vector2] = [Vector2(live.attack_range * 0.5, 0.0), Vector2.from_angle(half * 0.7) * live.attack_range * 0.7]
	var outside: Array[Vector2] = [Vector2(live.attack_range + 1.5, 0.0), Vector2(-1.5, 0.0)]
	for p: Vector2 in inside:
		_free(_place(origin + p, ENEMY_HP))
	for p: Vector2 in outside:
		_free(_place(origin + p, ENEMY_HP))
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	var push_ok: bool = true
	var hit_ok: bool = true
	for p: Vector2 in inside:
		var i: int = _find(origin + p)
		var expected: Vector2 = (AIM * live.knockback_distance - p) * horde._kind_knockback[horde._type[i]]
		push_ok = push_ok and i != -1 and horde._knock[i].distance_to(expected) <= SIZE_TOLERANCE
		hit_ok = hit_ok and i != -1 and absf(ENEMY_HP - horde._hp[i] - live.damage) <= DAMAGE_TOLERANCE and horde._status[i] == 0 and horde._mark[i] != 0
	var out_ok: bool = true
	for p: Vector2 in outside:
		var i: int = _find(origin + p)
		out_ok = out_ok and i != -1 and is_equal_approx(horde._hp[i], ENEMY_HP) and horde._status[i] == 0 and horde._knock[i] == Vector2.ZERO
	_check(tag, "i 2 nel cono: %s di danno e il segno, senza rallentarli" % _num(live.damage), hit_ok, "")
	_check(tag, "vanno tutti nello stesso punto, a %s dal mostro" % _num(live.knockback_distance), push_ok, "")
	_check(tag, "i 2 fuori (lontano e dietro): niente", out_ok, "")
	await _wait(WAIT_SHORT)
	_capturing = false
	var launch: Array = _technique_areas(live)
	_check(tag, "il colpo di lancio: cono lungo %s e aperto %s°, fa reagire" % [_num(live.attack_range), _num(live.angle_degrees)], launch.size() == 1 and launch[0][0] == TechniqueData.Shape.CONE and absf((launch[0][1] as Vector2).distance_to(launch[0][2]) - live.attack_range) <= SIZE_TOLERANCE and (launch[0][4] as AttackInfo).can_react, "")
	_check_volumes(tag, [attack_effects.config.waves_volume])


# Evil Eye: uno sguardo su un nemico solo (il più vicino al centro mirato):
# danno e lo stato della mossa che dura il doppio. In mano al tasso il corrotto.
func _test_evil_eye() -> void:
	var tag: String = "Evil Eye"
	for case: Array in [[MEDUSA, "medusa"], [TASSO, "tasso"]]:
		var live: TechniqueData = _live(EVIL_EYE, [], case[0])
		await _clear_field()
		var origin: Vector2 = _caster()
		var center: Vector2 = origin + CIRCLE_AT
		var near: Vector2 = center + Vector2(0.3, 0.0)
		var also_inside: Vector2 = center + Vector2(-0.6, live.radius * 0.6)
		_place(near, ENEMY_HP)
		_place(also_inside, ENEMY_HP)
		await get_tree().process_frame
		_begin_capture()
		_launch(live, origin)
		var i: int = _find(near)
		var j: int = _find(also_inside)
		var hit_ok: bool = i != -1 and absf(ENEMY_HP - horde._hp[i] - live.damage) <= DAMAGE_TOLERANCE
		var other_ok: bool = j != -1 and is_equal_approx(horde._hp[j], ENEMY_HP) and horde._status[j] == 0
		var state_ok: bool = false
		var state_text: String = ""
		if case[0] == MEDUSA:
			state_ok = i != -1 and _slowed_for(i, WATER.state_seconds * 2.0)
			state_text = "rallentato %s s (il doppio)" % _num(WATER.state_seconds * 2.0)
		else:
			var corrupt: TypeData = EVIL_EYE.element_in(TASSO, 0)
			state_ok = i != -1 and horde._status[i] & Horde.STATUS_CORRUPTED != 0 and absf(horde._corrupt_left[i] - corrupt.state_seconds * 2.0) <= SECONDS_TOLERANCE
			state_text = "corrotto %s s (il doppio)" % _num(corrupt.state_seconds * 2.0)
		_check(tag, "(%s) il più vicino al centro mirato: %s di danno e %s" % [case[1], _num(live.damage), state_text], hit_ok and state_ok, "")
		_check(tag, "(%s) l'altro nel cerchio: niente (un nemico solo)" % case[1], other_ok, "")
		await _wait(WAIT_SHORT)
		_capturing = false
		if case[0] == MEDUSA:
			_check_volumes(tag, [_library_volume(EVIL_EYE.vfx_sheet)])


# Eye Beam: un raggio sottile e lungo che trapassa tutta la fila.
func _test_eye_beam() -> void:
	var tag: String = "Eye Beam"
	var live: TechniqueData = _live(EYE_BEAM)
	await _clear_field()
	var origin: Vector2 = _caster()
	var inside: Array[Vector2] = [Vector2(live.attack_range * 0.2, 0.0), Vector2(live.attack_range * 0.5, 0.0), Vector2(live.attack_range * 0.9, live.width * 0.2)]
	var outside: Array[Vector2] = [Vector2(live.attack_range + 1.5, 0.0), Vector2(live.attack_range * 0.5, live.width * 0.5 + 1.0)]
	for p: Vector2 in inside:
		_place(origin + p, ENEMY_HP)
	for p: Vector2 in outside:
		_place(origin + p, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	var hit_ok: bool = true
	for p: Vector2 in inside:
		var i: int = _find(origin + p)
		hit_ok = hit_ok and i != -1 and absf(ENEMY_HP - horde._hp[i] - live.damage) <= DAMAGE_TOLERANCE and horde._status[i] == 0
	var out_ok: bool = true
	for p: Vector2 in outside:
		out_ok = out_ok and is_equal_approx(_hp_at(origin + p), ENEMY_HP)
	_check(tag, "trapassa: i 3 sulla linea lunga %s prendono %s, solo il segno" % [_num(live.attack_range), _num(live.damage)], hit_ok, "")
	_check(tag, "i 2 fuori (oltre e di lato): niente", out_ok, "")
	# La resistenza non conta: si fa resistere all'Acqua la specie di prova.
	var kind: int = horde._type[_find(origin + inside[0])]
	var bits: int = horde._kind_resist_bits[kind]
	horde._kind_resist_bits[kind] = bits | (horde._type_bit[WATER] as int)
	for move: TechniqueData in [EYE_BEAM, WATER_JET]:
		var shot: TechniqueData = _live(move)
		await _clear_field()
		_place(origin + inside[0], ENEMY_HP)
		await get_tree().process_frame
		horde._pin_left[_find(origin + inside[0])] = 0.0
		_launch(shot, origin)
		var share: float = 1.0 if move == EYE_BEAM else horde.type_chart.resistance_multiplier
		_check(tag, "su chi resiste %s fa %s" % [move.display_name, "il danno pieno" if share == 1.0 else "il danno ridotto"], absf(ENEMY_HP - _hp_at(origin + inside[0]) - shot.damage * share) <= DAMAGE_TOLERANCE, _num(ENEMY_HP - _hp_at(origin + inside[0])))
	horde._kind_resist_bits[kind] = bits
	await _wait(WAIT_SHORT)
	_capturing = false
	var launch: Array = _technique_areas(live)
	_check(tag, "una linea sola, larga %s" % _num(live.width), launch.size() == 1 and launch[0][0] == TechniqueData.Shape.LINE and absf(launch[0][3] - live.width) <= SIZE_TOLERANCE, "")
	_check_volumes(tag, [attack_effects.config.beam_volume])


# Hot Spring: la pozza dove era il domatore: lo cura a scatti finché ci sta
# dentro, non si sposta con lui; ai nemici non fa niente.
func _test_hot_spring() -> void:
	var tag: String = "Hot Spring"
	var live: TechniqueData = _live(HOT_SPRING)
	await _clear_field()
	var spot: Vector2 = _tamer_at()
	var inside: Vector2 = spot + Vector2(live.radius * 0.6, 0.0)
	var outside: Vector2 = spot + Vector2(0.0, live.radius + 1.0)
	_place(inside, ENEMY_HP)
	_place(outside, ENEMY_HP)
	tamer.hp = 50
	# Vita dei mostri (V7): un mostro nella pozza e uno fuori.
	var monster_heals: Array = []
	var on_monster_heal: Callable = func(m: int, share: float) -> void: monster_heals.append([m, share])
	combat.monster_heal_requested.connect(on_monster_heal)
	_extra_monsters = PackedVector2Array([spot + Vector2(0.0, -live.radius * 0.5), outside + Vector2(1.0, 0.0)])
	await get_tree().process_frame
	_begin_capture()
	_launch(live, _caster())
	var i: int = _find(inside)
	var j: int = _find(outside)
	_check(tag, "un nemico nella pozza: niente rallentato, danno o segno", i != -1 and horde._status[i] == 0 and is_equal_approx(horde._hp[i], ENEMY_HP) and horde._mark[i] == 0, "")
	_check(tag, "chi è fuori: niente", j != -1 and horde._status[j] == 0, "")
	var tick: int = ceili(tamer.data.max_hp * live.heal_fraction)
	await _first_heal()
	_check(tag, "nella pozza il domatore guarisce di %d a ogni secondo (%s%% al secondo)" % [tick, _num(live.heal_fraction * 100.0)], _heals_ok(live.heal_fraction) and tamer.hp == 50 + tick * _heals.size(), "hp %d, cure %s" % [tamer.hp, str(_heals)])
	_move_tamer(spot + Vector2(live.radius + 2.0, 0.0))
	_heals.clear()
	await _wait(1.0 + WAIT_SHORT)
	_check(tag, "uscito dalla pozza: niente più cura, la pozza resta dov'era", _heals.is_empty() and combat._springs.size() == 1 and combat._springs[0].center.distance_to(spot) <= SIZE_TOLERANCE, "hp %d" % tamer.hp)
	var inside_heals: int = 0
	var outside_heals: int = 0
	for h: Array in monster_heals:
		if h[0] == 1 and is_equal_approx(h[1], live.heal_fraction):
			inside_heals += 1
		elif h[0] == 2:
			outside_heals += 1
	_check(tag, "vita dei mostri: cura anche il mostro nella pozza (%s%% della sua vita a ogni secondo), non quello fuori" % _num(live.heal_fraction * 100.0), inside_heals >= 1 and outside_heals == 0, str(monster_heals))
	combat.monster_heal_requested.disconnect(on_monster_heal)
	_extra_monsters = PackedVector2Array()
	_move_tamer(spot)
	await _wait(live.duration)
	_capturing = false
	_check(tag, "dopo %s s la pozza non c'è più, e non ha mai colpito nessuno" % _num(live.duration), _technique_areas(live).is_empty() and combat._springs.is_empty(), "")
	_check_volumes(tag, [attack_effects.config.mist_volume, attack_effects.config.heal_volume])
	tamer.hp = tamer.data.max_hp


# Ebb Tide: torna la vita persa negli ultimi secondi (quella più vecchia no),
# e una volta sola.
func _test_ebb_tide() -> void:
	var tag: String = "Ebb Tide"
	var live: TechniqueData = _live(EBB_TIDE)
	await _clear_field()
	_place(_tamer_at() + Vector2(1.5, 0.0), ENEMY_HP)
	tamer.take_damage(TAMER_HIT)
	await _wait(live.duration + 0.5)
	tamer.take_damage(TAMER_HIT)
	await _wait(0.5)
	tamer.take_damage(TAMER_HIT * 0.5)
	var hp: int = tamer.hp
	var recent: int = int(TAMER_HIT + TAMER_HIT * 0.5)
	_check(tag, "il domatore ha perso %d negli ultimi %s s (e %d prima)" % [recent, _num(live.duration), int(TAMER_HIT)], tamer.lost_in_last(live.duration) == recent and hp == tamer.data.max_hp - recent - int(TAMER_HIT), "persi %d, hp %d" % [tamer.lost_in_last(live.duration), hp])
	_begin_capture()
	_rewound.clear()
	_launch(live, _caster())
	_check(tag, "lanciata: tornano %d HP (quelli più vecchi di %s s no)" % [recent, _num(live.duration)], tamer.hp == hp + recent and _rewound.size() == 1 and _rewound[0] == recent, "hp %d, %s" % [tamer.hp, str(_rewound)])
	var i: int = _find(_tamer_at() + Vector2(1.5, 0.0))
	_check(tag, "niente colpi sui nemici (senza i suoi Finali)", _technique_areas(live).is_empty() and i != -1 and horde._status[i] == 0, "")
	_launch(live, _caster())
	_check(tag, "lanciata di nuovo subito: niente (quella vita è già tornata)", tamer.hp == hp + recent and _rewound.size() == 1, "hp %d" % tamer.hp)
	await _wait(WAIT_SHORT)
	_capturing = false
	_check_volumes(tag, [attack_effects.config.waves_volume, attack_effects.config.heal_volume])
	tamer.hp = tamer.data.max_hp


# --- 3. Alterazioni -------------------------------------------------------------

# Water Jet e la Forma della linea lunga: tre getti a ventaglio, più corti.
func _test_jet_fan() -> void:
	var tag: String = "Water Jet, tre linee a ventaglio"
	var plain: TechniqueData = _live(WATER_JET)
	var live: TechniqueData = _live(WATER_JET, [&"long_line_shape"])
	await _clear_field()
	var origin: Vector2 = _caster()
	var side: Vector2 = Vector2.from_angle(deg_to_rad(live.fan_degrees) * 0.5) * live.attack_range * 0.8
	_free(_place(origin + side, ENEMY_HP))
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	var lines: Array = _technique_areas(live)
	var same: bool = lines.size() == 3
	for area: Array in lines:
		same = same and area[0] == TechniqueData.Shape.LINE and absf(area[3] - plain.width) <= SIZE_TOLERANCE and is_equal_approx((area[4] as AttackInfo).damage, plain.damage) and is_equal_approx((area[4] as AttackInfo).strong_bonus, plain.strong_bonus)
	_check(tag, "3 linee lunghe %s (0,7 volte), stesso danno e larghezza" % _num(live.attack_range), same and absf(live.attack_range - plain.attack_range * 0.7) <= SIZE_TOLERANCE, "%d linee" % lines.size())
	_check(tag, "quella di lato prende il nemico che la linea sola non prenderebbe", absf(ENEMY_HP - _hp_at(origin + side) - plain.damage) <= DAMAGE_TOLERANCE, "")
	_capturing = false


# Water Jet, la sua Forma: dopo il colpo di lancio il getto gira piano di
# lato (sempre dalla stessa parte) e copre l'arco in sweep_seconds.
func _test_jet_sweep() -> void:
	var tag: String = "Water Jet, il getto gira"
	var plain: TechniqueData = _live(WATER_JET)
	var live: TechniqueData = _live(WATER_JET, [&"water_jet_shape"])
	await _clear_field()
	var origin: Vector2 = _caster()
	var steps: int = live.sweep_hits - 1
	var turn: float = deg_to_rad(live.sweep_degrees) / steps
	var reached: Vector2 = Vector2.from_angle(turn * 3) * plain.attack_range * 0.6
	var other_side: Vector2 = Vector2.from_angle(-turn * 2) * plain.attack_range * 0.6
	_free(_place(origin + reached, ENEMY_HP))
	_free(_place(origin + other_side, ENEMY_HP))
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_check(tag, "al lancio un getto solo, dritto: il nemico a %s° non è ancora preso" % _num(rad_to_deg(turn * 3)), _technique_areas(live).size() == 1 and is_equal_approx(_hp_at(origin + reached), ENEMY_HP), "")
	await _wait(live.sweep_seconds + WAIT_SHORT)
	_capturing = false
	var lines: Array = _technique_areas(live)
	var angles_ok: bool = lines.size() == live.sweep_hits
	for k: int in lines.size():
		var area: Array = lines[k]
		var direction: Vector2 = (area[2] as Vector2) - (area[1] as Vector2)
		angles_ok = angles_ok and absf(AIM.angle_to(direction) - turn * k) <= 0.001 and absf(direction.length() - plain.attack_range) <= SIZE_TOLERANCE and is_equal_approx((area[4] as AttackInfo).damage, plain.damage)
		if k > 0:
			angles_ok = angles_ok and not (area[4] as AttackInfo).can_react
	_check(tag, "%d getti in %s s, girati di %s° l'uno, fino a %s°, stesso danno e lunghezza; solo il primo fa reagire" % [live.sweep_hits, _num(live.sweep_seconds), _num(rad_to_deg(turn)), _num(live.sweep_degrees), ], angles_ok, "%d getti" % lines.size())
	_check(tag, "il nemico a %s° preso una volta (%s), quello dall'altra parte mai" % [_num(rad_to_deg(turn * 3)), _num(plain.damage)], absf(ENEMY_HP - _hp_at(origin + reached) - plain.damage) <= DAMAGE_TOLERANCE and is_equal_approx(_hp_at(origin + other_side), ENEMY_HP), "")
	# Con anche la Forma a ventaglio: ogni getto sono tre linee.
	var both: TechniqueData = _live(WATER_JET, [&"long_line_shape", &"water_jet_shape"])
	await _clear_field()
	_begin_capture()
	_launch(both, origin)
	await _wait(both.sweep_seconds + WAIT_SHORT)
	_capturing = false
	_check(tag, "con anche le tre linee a ventaglio: ogni giro sono 3 linee (%d in tutto)" % _technique_areas(both).size(), _technique_areas(both).size() == both.sweep_hits * 3, "")


# Eye Beam: tre raggi a ventaglio; lo Scambio: non trapassa, triplo sul primo.
func _test_beam_alterations() -> void:
	var tag: String = "Eye Beam"
	var plain: TechniqueData = _live(EYE_BEAM)
	var fan: TechniqueData = _live(EYE_BEAM, [&"long_line_shape"])
	await _clear_field()
	var origin: Vector2 = _caster()
	_begin_capture()
	_launch(fan, origin)
	_capturing = false
	_check(tag, "tre raggi a ventaglio, più corti (%d)" % _technique_areas(fan).size(), _technique_areas(fan).size() == 3 and is_equal_approx(fan.damage, plain.damage) and absf(fan.attack_range - plain.attack_range * 0.7) <= SIZE_TOLERANCE, "")
	var trade: TechniqueData = _live(EYE_BEAM, [&"eye_beam_trade"])
	await _clear_field()
	var first: Vector2 = origin + Vector2(plain.attack_range * 0.3, 0.0)
	var second: Vector2 = origin + Vector2(plain.attack_range * 0.6, 0.0)
	_place(first, ENEMY_HP)
	_place(second, ENEMY_HP)
	await get_tree().process_frame
	_launch(trade, origin)
	_check(tag, "Scambio: il primo sulla linea prende il triplo (%s), quello dietro niente" % _num(plain.damage * 3.0), absf(ENEMY_HP - _hp_at(first) - plain.damage * 3.0) <= DAMAGE_TOLERANCE and is_equal_approx(_hp_at(second), ENEMY_HP) and trade.attack_range == plain.attack_range, "")


# Sea Spray e Rogue Wave, la Forma del cono: un cerchio attorno al mostro
# (raggio 0,6 volte la gittata), che prende anche chi è dietro; Rogue Wave
# spinge lontano dal mostro tutto attorno.
func _test_cone_rings() -> void:
	for move: TechniqueData in [SEA_SPRAY, ROGUE_WAVE]:
		var tag: String = "%s, cerchio attorno a sé" % move.display_name
		var plain: TechniqueData = _live(move)
		var live: TechniqueData = _live(move, [&"cone_shape"])
		await _clear_field()
		var origin: Vector2 = _caster()
		var behind: Vector2 = Vector2(-live.radius * 0.6, 0.0)
		var far: Vector2 = Vector2(live.radius + 1.0, 0.0)
		_free(_place(origin + behind, ENEMY_HP))
		_place(origin + far, ENEMY_HP)
		await get_tree().process_frame
		_begin_capture()
		_launch(live, origin)
		_capturing = false
		var i: int = _find(origin + behind)
		var areas: Array = _technique_areas(live)
		_check(tag, "senza mira, raggio %s (0,6 volte la gittata %s)" % [_num(live.radius), _num(plain.attack_range)], live.shape == TechniqueData.Shape.NO_AIM and absf(live.radius - plain.attack_range * 0.6) <= SIZE_TOLERANCE and areas.size() == 1 and areas[0][0] == TechniqueData.Shape.CIRCLE and (areas[0][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE, "")
		var ok: bool = i != -1 and absf(ENEMY_HP - horde._hp[i] - plain.damage) <= DAMAGE_TOLERANCE and (horde._status[i] & Horde.STATUS_SLOW != 0) == (move == SEA_SPRAY) and is_equal_approx(_hp_at(origin + far), ENEMY_HP)
		if move == ROGUE_WAVE:
			ok = ok and horde._knock[i].distance_to(behind.normalized() * plain.knockback_distance * horde._kind_knockback[horde._type[i]]) <= SIZE_TOLERANCE
		_check(tag, "chi è dietro il mostro: %s; chi è oltre il cerchio no" % ("stesso danno, spinto via dal mostro" if move == ROGUE_WAVE else "rallentato, senza danno"), ok, "")


# Rogue Wave, lo Scambio: li porta lontano il doppio, metà danno.
func _test_rogue_trade() -> void:
	var tag: String = "Rogue Wave, Scambio"
	var plain: TechniqueData = _live(ROGUE_WAVE)
	var live: TechniqueData = _live(ROGUE_WAVE, [&"rogue_wave_trade"])
	await _clear_field()
	var origin: Vector2 = _caster()
	var p: Vector2 = Vector2(plain.attack_range * 0.5, 0.0)
	var i: int = _free(_place(origin + p, ENEMY_HP))
	await get_tree().process_frame
	_launch(live, origin)
	i = _find(origin + p)
	_check(tag, "li porta a %s dal mostro, il doppio, e fa metà danno (%s), stesso cono" % [_num(plain.knockback_distance * 2.0), _num(plain.damage * 0.5)], i != -1 and horde._knock[i].distance_to((AIM * plain.knockback_distance * 2.0 - p) * horde._kind_knockback[horde._type[i]]) <= SIZE_TOLERANCE and absf(ENEMY_HP - horde._hp[i] - plain.damage * 0.5) <= DAMAGE_TOLERANCE and live.angle_degrees == plain.angle_degrees, "")


# Ripple: la Forma (parte dal domatore) è un numero che la squadra legge; il
# suo Finale: dopo un attimo l'anello si ritira e tira chi è dentro verso il centro.
func _test_ripple() -> void:
	var tag: String = "Ripple"
	var shaped: TechniqueData = _live(RIPPLE, [&"ring_shape"])
	_check(tag, "Forma: parte dal domatore (la squadra mette il centro su di lui: test_alterations)", shaped.from_tamer and not _live(RIPPLE).from_tamer and shaped.radius == RIPPLE.radius, "")
	var live: TechniqueData = _live(RIPPLE, [&"ripple_finale"])
	await _clear_field()
	var origin: Vector2 = _caster()
	var inside: Vector2 = Vector2(live.radius * 0.7, 0.0)
	var outside: Vector2 = Vector2(0.0, live.radius + 1.5)
	var i: int = _free(_place(origin + inside, ENEMY_HP))
	_free(_place(origin + outside, ENEMY_HP))
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	i = _find(origin + inside)
	_check(tag, "al lancio: danno %s, nessuna spinta" % _num(live.damage), i != -1 and absf(ENEMY_HP - horde._hp[i] - live.damage) <= DAMAGE_TOLERANCE and horde._knock[i] == Vector2.ZERO and _technique_areas(live).size() == 1, "")
	await _wait(live.recoil_seconds * 0.5)
	_check(tag, "prima di %s s non si ritira" % _num(live.recoil_seconds), _pulls().is_empty(), "")
	await _wait(live.recoil_seconds * 0.5 + WAIT_SHORT)
	_capturing = false
	var pulls: Array = _pulls()
	var pull_ok: bool = pulls.size() == 1 and (pulls[0][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and absf(pulls[0][3] - live.radius) <= SIZE_TOLERANCE
	if pull_ok:
		var attack: AttackInfo = pulls[0][4]
		pull_ok = attack.knockback_inward and is_equal_approx(attack.knockback, live.ring_recoil) and attack.damage == 0.0 and not attack.leaves_mark
	_check(tag, "dopo %s s l'anello si ritira: tira verso il centro di %s chi è dentro, senza danno" % [_num(live.recoil_seconds), _num(live.ring_recoil)], pull_ok, "%d" % pulls.size())
	var j: int = _find_near(origin + inside, live.ring_recoil + 0.5)
	_check(tag, "chi era dentro si è avvicinato al centro, chi era fuori no", j != -1 and horde._pos[j].distance_to(origin) < inside.length() - 0.05 and _find(origin + outside) != -1 and is_equal_approx(_hp_at(origin + outside), ENEMY_HP), "")


# Downpour, la Forma della pioggia: si sposta col domatore, alla stessa
# distanza e dalla stessa parte (la pioggia a terra si vede come nebbia d'acqua).
func _test_downpour_follows() -> void:
	var tag: String = "Downpour, segue il domatore"
	var live: TechniqueData = _live(DOWNPOUR, [&"rain_shape"])
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	_begin_capture()
	_launch(live, origin)
	_move_tamer(_tamer_at() + TAMER_STEP)
	await _wait(0.6)
	_capturing = false
	var areas: Array = _technique_areas(live)
	var last: Array = areas[areas.size() - 1] if not areas.is_empty() else []
	_check(tag, "le gocce a terra seguono il domatore: il cerchio è spostato quanto lui", not last.is_empty() and (last[1] as Vector2).distance_to(center + TAMER_STEP) <= SIZE_TOLERANCE and absf(last[3] - live.radius) <= SIZE_TOLERANCE and (areas[0][1] as Vector2).distance_to(center) <= SIZE_TOLERANCE, str(last.slice(0, 4)) if not last.is_empty() else "")
	var drawn: bool = false
	for ground: Array in _grounds:
		drawn = drawn or ((ground[1] as Vector2).distance_to(center + TAMER_STEP) <= SIZE_TOLERANCE and ground[5] == TechniqueData.Vfx.CRACKS)
	_check(tag, "si rivede dov'è adesso, come nebbia d'acqua", drawn, "")
	_move_tamer(Vector2.ZERO)


# Downpour, la sua Forma: due nuvole più piccole, su due nemici diversi.
func _test_downpour_clouds() -> void:
	var tag: String = "Downpour, due nuvole"
	var plain: TechniqueData = _live(DOWNPOUR)
	var live: TechniqueData = _live(DOWNPOUR, [&"downpour_clouds"])
	await _clear_field()
	var center: Vector2 = _caster() + CIRCLE_AT
	var other: Vector2 = center + Vector2(0.0, live.radius * 2.0)
	_place(center, ENEMY_HP)
	_place(other, ENEMY_HP)
	await get_tree().process_frame
	_launch(live, _caster())
	await _wait(1.5)
	var spots: Array = combat._living.map(func(area: CombatSystem.LivingArea) -> Vector2: return area.a)
	_check(tag, "due nuvole di raggio %s, una su ognuno (%s)" % [_num(plain.radius * 0.7), str(spots)], spots.size() == 2 and (spots[0] as Vector2).distance_to(center) <= FIND_TOLERANCE and (spots[1] as Vector2).distance_to(other) <= FIND_TOLERANCE and is_equal_approx(live.radius, plain.radius * 0.7), "")
	_check(tag, "piove su tutti e due", _hp_at(center) < ENEMY_HP and _hp_at(other) < ENEMY_HP, "")


# Water Jet: +80% a chi è rallentato, stordito o fermo; agli altri il danno normale.
func _test_water_jet() -> void:
	var tag: String = "Water Jet"
	var live: TechniqueData = _live(WATER_JET)
	await _clear_field()
	var origin: Vector2 = _caster()
	var spots: Array[Vector2] = []
	for k: int in 4:
		spots.append(origin + Vector2(2.0 + k * 2.0, 0.0))
		_free(_place(spots[k], ENEMY_HP))
	horde._apply_statuses(_find(spots[1]), 0.5, 5.0, 0.0)
	horde._apply_statuses(_find(spots[2]), 0.0, 0.0, 5.0)
	horde._pin_left[_find(spots[3])] = 5.0
	_launch(live, origin)
	var taken: Array = spots.map(func(p: Vector2) -> float: return ENEMY_HP - _hp_at(p))
	var strong: float = live.damage * (1.0 + live.strong_bonus)
	_check(tag, "libero %s, rallentato, stordito o in trappola %s (%s)" % [_num(live.damage), _num(strong), str(taken)], is_equal_approx(taken[0], live.damage) and taken.slice(1).all(func(hit: float) -> bool: return absf(hit - strong) <= DAMAGE_TOLERANCE), "")
	_check(tag, "lascia solo il segno: chi era libero non è rallentato", horde._status[_find(spots[0])] == 0 and horde._mark[_find(spots[0])] != 0, "")


# Sea Spray: nessun danno né segno, quasi fermi; su un élite metà.
func _test_sea_spray() -> void:
	var tag: String = "Sea Spray"
	var live: TechniqueData = _live(SEA_SPRAY)
	await _clear_field()
	var spot: Vector2 = _caster() + Vector2(2.0, 0.0)
	_place(spot, ENEMY_HP)
	_launch(live, _caster())
	var i: int = _find(spot)
	_check(tag, "niente danno né segno, rallentato del %d%% per %s s" % [roundi(live.slow_fraction * 100.0), _num(live.slow_seconds)], is_equal_approx(horde._hp[i], ENEMY_HP) and horde._mark[i] == 0 and _slowed_for(i, live.slow_seconds) and is_equal_approx(horde._slow_factor[i], 1.0 - live.slow_fraction) and live.slow_fraction >= 0.8, "")


# Ripple: il segno resta dopo la prima reazione; la seconda vale metà, poi basta.
func _test_deep_mark() -> void:
	var tag: String = "Ripple, bagnato a fondo"
	var live: TechniqueData = _live(RIPPLE)
	await _clear_field()
	var spot: Vector2 = _caster() + Vector2(1.5, 0.0)
	_place(spot, ENEMY_HP * 100.0)
	_launch(live, _caster())
	var i: int = _find(spot)
	_check(tag, "segno per 2 reazioni, senza rallentare", horde._mark_uses[i] == 2 and horde._status[i] == 0, "")
	var worth: Array = []
	for name: String in ["fire", "lightning"]:
		var spark: AttackInfo = AttackInfo.new(1.0, load("res://data/types/%s.tres" % name), true)
		spark.can_react = true
		horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, spot, spot, 0.3, spark)
		worth.append([horde._spent_worth[_find(spot)], horde._mark[_find(spot)] != 0])
	_check(tag, "Fuoco e poi Fulmine reagiscono tutti e due: la prima intera col segno che resta, la seconda a metà (%s)" % str(worth), worth == [[1.0, true], [0.5, false]], "")
	var normal: TechniqueData = _live(WATER_JET)
	_launch(normal, _caster())
	_check(tag, "un segno normale vale una reazione sola", horde._mark_uses[_find(spot)] == 1 and is_equal_approx(horde._mark_worth[_find(spot)], 1.0), "")


# Downpour: la nuvola segue il suo nemico; se cade passa al più vicino; bagna
# ognuno una volta sola.
func _test_downpour() -> void:
	var tag: String = "Downpour"
	var live: TechniqueData = _live(DOWNPOUR)
	await _clear_field()
	var center: Vector2 = _caster() + CIRCLE_AT
	_place(center, ENEMY_HP)
	var other: Vector2 = center + Vector2(0.0, live.radius + 3.0)
	_place(other, ENEMY_HP)
	await get_tree().process_frame
	_launch(live, _caster())
	var i: int = _find(center)
	_check(tag, "al lancio %s di danno e il segno, senza rallentare" % _num(live.damage), horde._mark[i] != 0 and horde._status[i] == 0 and is_equal_approx(ENEMY_HP - horde._hp[i], live.damage), "")
	horde._mark[i] = 0
	# Cammina: la nuvola gli resta sopra.
	var at: Vector2 = center
	for step: int in 60:
		var walker: int = _find(at)
		at += Vector2(0.05, 0.0)
		horde._pos[walker] = at
		await get_tree().process_frame
	_check(tag, "il nemico si sposta di 3 e la nuvola è sempre su di lui", combat._living.size() == 1 and combat._living[0].a.distance_to(at) <= 0.15, str(combat._living[0].a - at))
	_check(tag, "non lo bagna una seconda volta", horde._mark[_find(at)] == 0, "")
	_check(tag, "chi è lontano dalla nuvola non prende niente", is_equal_approx(_hp_at(other), ENEMY_HP), "")
	horde._hp[_find(at)] = 0.0
	await _wait(1.2)
	_check(tag, "caduto lui, passa al più vicino e lo bagna", combat._living.size() == 1 and combat._living[0].a.distance_to(other) <= 0.15 and _hp_at(other) < ENEMY_HP and horde._mark[_find(other)] != 0, "")


# Bubble Guard ed Ebb Tide sui mostri (li fa MonsterHealth).
func _test_guarded_monsters() -> void:
	var health: MonsterHealth = MonsterHealth.new()
	health.config = load("res://data/config/monster_health.tres")
	add_child(health)
	health.set_process(false)
	var none: Array[TypeData] = [WATER]
	for m: int in 2:
		health.on_vitals_changed(m, 100.0, 0.0, 0.0, none)
	var metal: TypeData = load("res://data/types/metal.tres")
	var bubble: TechniqueData = _live(BUBBLE_GUARD)
	health.on_monster_shielded(0, bubble.shield_share, bubble.duration, bubble.guard_share, bubble.shield_hits)
	for k: int in 3:
		health.on_monster_struck(0, 500.0, metal, true)
	_check("Bubble Guard", "si mira un alleato, anche un mostro: per %s s i colpi non gli fanno niente" % _num(bubble.duration), bubble.ally_target == TechniqueData.AllyTarget.STANDING and is_equal_approx(health.life_of(0), 100.0), "")
	health.advance(bubble.duration + 0.1)
	health.on_monster_struck(0, 30.0, metal, true)
	_check("Bubble Guard", "finita la bolla il colpo arriva", health.life_of(0) < 100.0, str(health.life_of(0)))
	var once: TechniqueData = _live(BUBBLE_GUARD, [&"bubble_guard_trade"])
	health.on_monster_shielded(1, once.shield_share, once.duration, once.guard_share, once.shield_hits)
	health.on_monster_struck(1, 30.0, metal, true)
	var kept: bool = is_equal_approx(health.life_of(1), 100.0)
	health.on_monster_struck(1, 30.0, metal, true)
	_check("Bubble Guard", "col suo Scambio regge un colpo solo anche su un mostro", kept and health.life_of(1) < 100.0, "")
	# Ebb Tide: il mostro 0 ha perso vita adesso, il mostro 1 va a terra.
	var tide: TechniqueData = _live(EBB_TIDE)
	health.advance(tide.duration + 0.5)
	var before: PackedFloat32Array = [health.life_of(0), health.life_of(1)]
	health.on_monster_struck(0, 20.0, metal, true)
	health.on_monster_struck(1, 5000.0, metal, true)
	var fell: bool = health.is_down(1)
	health.on_rewind_requested(tide.duration, tide.guard_share)
	_check("Ebb Tide", "ai mostri torna la vita persa negli ultimi %s s, non quella di prima; chi è appena caduto si rialza" % _num(tide.duration), fell and not health.is_down(1) and is_equal_approx(health.life_of(0), before[0]) and is_equal_approx(health.life_of(1), before[1]) and before[0] < 100.0, "%s da %s" % [str([health.life_of(0), health.life_of(1)]), str(before)])
	health.on_rewind_requested(tide.duration, tide.guard_share)
	_check("Ebb Tide", "una volta sola", is_equal_approx(health.life_of(0), before[0]), "")
	health.queue_free()


# Evil Eye: la Forma del colpo singolo forte (anche un secondo nemico, metà
# danno), lo Scambio (stato il triplo, ricarica doppia), la Raffica (stato il
# triplo da prima: si prova coi numeri, la raffica vera in test_alterations).
func _test_evil_eye_alterations() -> void:
	var tag: String = "Evil Eye"
	var plain: TechniqueData = _live(EVIL_EYE)
	var live: TechniqueData = _live(EVIL_EYE, [&"single_strike_shape"])
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var near: Vector2 = center + Vector2(0.3, 0.0)
	var second: Vector2 = center + Vector2(-0.6, plain.radius * 0.6)
	_place(near, ENEMY_HP)
	_place(second, ENEMY_HP)
	await get_tree().process_frame
	_launch(live, origin)
	var j: int = _find(second)
	_check(tag, "Forma: anche il secondo nel cerchio, e i suoi stati durano il doppio", absf(ENEMY_HP - _hp_at(near) - plain.damage) <= DAMAGE_TOLERANCE and j != -1 and absf(ENEMY_HP - horde._hp[j] - plain.damage * 0.5) <= DAMAGE_TOLERANCE and _slowed_for(j, WATER.state_seconds * 2.0), "")
	# Gli altri stati che ha già: anche loro il doppio, mai oltre il massimo.
	await _clear_field()
	_place(near, ENEMY_HP)
	await get_tree().process_frame
	var k: int = _find(near)
	var burn: AttackInfo = AttackInfo.new(0.0, null, false)
	burn.leaves_mark = false
	burn.burn_damage_per_second = 0.01
	burn.burn_seconds = 3.0
	burn.stun_seconds = 1.0
	burn.unbalance_seconds = plain.stretch_max * 0.9
	burn.charge_seconds = plain.stretch_max * 2.0
	horde._apply_attack_states(k, burn)
	_launch(plain, origin)
	_check(tag, "raddoppia tutti gli stati che ha: brucia %s s (erano 3), stordito %s s (era 1), sbilanciato %s s (si ferma a %s); chi durava di più resta com'è" % [_num(horde._burn_left[k]), _num(horde._stun_left[k]), _num(horde._unbalance_left[k]), _num(plain.stretch_max)], absf(horde._burn_left[k] - 6.0) <= SECONDS_TOLERANCE and absf(horde._stun_left[k] - 2.0) <= SECONDS_TOLERANCE and absf(horde._unbalance_left[k] - plain.stretch_max) <= SECONDS_TOLERANCE and absf(horde._charge_left[k] - plain.stretch_max * 2.0) <= SECONDS_TOLERANCE, "")
	var trade: TechniqueData = _live(EVIL_EYE, [&"evil_eye_trade"])
	await _clear_field()
	_place(near, ENEMY_HP)
	await get_tree().process_frame
	_launch(trade, origin)
	var i: int = _find(near)
	_check(tag, "Scambio: gli stati durano il triplo (%s s), ricarica doppia (%s s)" % [_num(WATER.state_seconds * 3.0), _num(plain.cooldown * 2.0)], i != -1 and _slowed_for(i, WATER.state_seconds * 3.0) and is_equal_approx(trade.cooldown, plain.cooldown * 2.0) and absf(ENEMY_HP - horde._hp[i] - plain.damage) <= DAMAGE_TOLERANCE, "")
	var burst: MoveAlterationData = _rules().alteration_of(EVIL_EYE, &"evil_eye_burst")
	var copy: TechniqueData = plain.duplicate() as TechniqueData
	if burst != null:
		burst.apply_to(copy, burst.burst_times(true, false, 1, false))
	_check(tag, "Raffica: da prima gli stati durano il triplo (x%s), non da seconda" % _num(copy.stretches_states), burst != null and burst.burst == MoveAlterationData.Burst.FIRST and is_equal_approx(copy.stretches_states, 3.0) and burst.burst_times(false, true, 1, false) == 0, "")


# Bubble Guard: il Finale (finito lo scudo, i vicini rallentati), lo Scambio
# del gesto (dura il doppio, para metà), il suo Scambio (para un colpo solo,
# ricarica metà), e il Finale anche quando la bolla scoppia.
func _test_bubble_guard() -> void:
	var tag: String = "Bubble Guard"
	var plain: TechniqueData = _live(BUBBLE_GUARD)
	await _clear_field()
	_reset_tamer()
	_launch(plain, _caster())
	tamer.take_damage(TAMER_HIT)
	_check(tag, "senza alterazioni lo scudo para tutto", tamer.hp == tamer.data.max_hp, "hp %d" % tamer.hp)
	await _wait(plain.duration + WAIT_SHORT)
	tamer.take_damage(TAMER_HIT)
	_check(tag, "finito lo scudo (%s s) il colpo arriva" % _num(plain.duration), tamer.hp == tamer.data.max_hp - int(TAMER_HIT), "hp %d" % tamer.hp)
	# Finale: lo stato ai vicini quando finisce.
	var live: TechniqueData = _live(BUBBLE_GUARD, [&"guard_finale"])
	await _clear_field()
	_reset_tamer()
	var near: Vector2 = _tamer_at() + Vector2(live.finale_state_radius * 0.7, 0.0)
	var far: Vector2 = _tamer_at() + Vector2(0.0, live.finale_state_radius + 1.0)
	_place(near, ENEMY_HP)
	_place(far, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, _caster())
	await _wait(live.duration * 0.5)
	_check(tag, "Finale: mentre dura i vicini non hanno niente", horde._status[_find(near)] == 0, "")
	await _wait(live.duration * 0.5 + WAIT_SHORT)
	_capturing = false
	var i: int = _find(near)
	_check(tag, "Finale: finito, chi è entro %s dal domatore resta rallentato (numeri dell'Acqua), senza danno; chi è più in là no" % _num(live.finale_state_radius), i != -1 and horde._status[i] & Horde.STATUS_SLOW != 0 and is_equal_approx(horde._hp[i], ENEMY_HP) and horde._status[_find(far)] == 0 and not _shown.is_empty(), "")
	# Lo Scambio del gesto: dura il doppio, para metà.
	var half: TechniqueData = _live(BUBBLE_GUARD, [&"guard_trade"])
	await _clear_field()
	_reset_tamer()
	_launch(half, _caster())
	tamer.take_damage(TAMER_HIT)
	_check(tag, "Scambio del gesto: para metà (perde %d su %d)" % [int(TAMER_HIT * 0.5), int(TAMER_HIT)], tamer.hp == tamer.data.max_hp - int(TAMER_HIT * 0.5), "hp %d" % tamer.hp)
	await _wait(plain.duration + 0.5)
	tamer.take_damage(TAMER_HIT)
	_check(tag, "Scambio del gesto: dopo %s s dura ancora (%s s in tutto)" % [_num(plain.duration + 0.5), _num(half.duration)], tamer.hp == tamer.data.max_hp - int(TAMER_HIT), "hp %d" % tamer.hp)
	await _wait(half.duration)
	# Il suo Scambio: un colpo solo, poi scoppia (col Finale, subito).
	var once: TechniqueData = _live(BUBBLE_GUARD, [&"bubble_guard_trade", &"guard_finale"])
	await _clear_field()
	_reset_tamer()
	_place(near, ENEMY_HP)
	await get_tree().process_frame
	_broken = 0
	_launch(once, _caster())
	tamer.take_damage(TAMER_HIT)
	i = _find(near)
	_check(tag, "il suo Scambio: para il primo colpo e scoppia subito (col Finale: i vicini rallentati)", tamer.hp == tamer.data.max_hp and _broken == 1 and combat.guard_left() <= 0.0 and i != -1 and horde._status[i] & Horde.STATUS_SLOW != 0, "hp %d, scoppi %d" % [tamer.hp, _broken])
	tamer.take_damage(TAMER_HIT)
	_check(tag, "il suo Scambio: il secondo colpo arriva; ricarica a metà (%s s)" % _num(plain.cooldown * 0.5), tamer.hp == tamer.data.max_hp - int(TAMER_HIT) and is_equal_approx(once.cooldown, plain.cooldown * 0.5), "hp %d" % tamer.hp)
	_reset_tamer()


# Hot Spring: la sua Forma (la pozza gli resta sotto, più piccola), il Finale
# del gesto (finita, i vicini al domatore rallentati), lo Scambio (dura il
# doppio, cura metà).
func _test_spring_alterations() -> void:
	var tag: String = "Hot Spring"
	var plain: TechniqueData = _live(HOT_SPRING)
	var live: TechniqueData = _live(HOT_SPRING, [&"hot_spring_shape"])
	await _clear_field()
	_reset_tamer()
	tamer.hp = 50
	var spot: Vector2 = _tamer_at()
	_begin_capture()
	_launch(live, _caster())
	_move_tamer(spot + TAMER_STEP)
	await _first_heal()
	await get_tree().process_frame
	_check(tag, "Forma: la pozza (raggio %s, 0,6 volte) gli resta sotto quando si sposta, e lo cura" % _num(live.radius), absf(live.radius - plain.radius * 0.6) <= SIZE_TOLERANCE and combat._springs[0].center.distance_to(spot + TAMER_STEP) <= SIZE_TOLERANCE and _heals_ok(plain.heal_fraction) and tamer.hp == 50 + ceili(tamer.data.max_hp * plain.heal_fraction) * _heals.size(), "hp %d, cure %s" % [tamer.hp, str(_heals)])
	_capturing = false
	await _wait(live.duration)
	_move_tamer(Vector2.ZERO)
	# Il Finale: finita la pozza, i vicini al domatore restano rallentati.
	var finale: TechniqueData = _live(HOT_SPRING, [&"guard_finale"])
	await _clear_field()
	_reset_tamer()
	# Fuori dalla pozza (col suo ingombro) ma dentro il Finale.
	var r: float = horde.enemy_types[0].radius
	var outside_pool: Vector2 = _tamer_at() + Vector2(0.0, (finale.radius + finale.finale_state_radius) * 0.5 + r)
	_place(outside_pool, ENEMY_HP)
	await get_tree().process_frame
	_launch(finale, _caster())
	# Si guarda poco prima della fine e appena finita, frame per frame (anche
	# con la macchina carica).
	while not combat._springs.is_empty() and combat._springs[0].left > 1.0:
		await get_tree().process_frame
	_check(tag, "Finale: mentre dura, chi è fuori dalla pozza ma vicino non ha niente", horde._status[_find(outside_pool)] == 0, "")
	while not combat._springs.is_empty():
		await get_tree().process_frame
	var i: int = _find(outside_pool)
	_check(tag, "Finale: finita, chi è entro %s dal domatore resta rallentato" % _num(finale.finale_state_radius), i != -1 and horde._status[i] & Horde.STATUS_SLOW != 0 and combat._springs.is_empty(), "")
	# Lo Scambio del gesto: dura il doppio, cura metà.
	var trade: TechniqueData = _live(HOT_SPRING, [&"guard_trade"])
	await _clear_field()
	_reset_tamer()
	tamer.hp = 50
	_launch(trade, _caster())
	_check(tag, "Scambio del gesto: la pozza dura %s s" % _num(plain.duration * 2.0), combat._springs.size() == 1 and is_equal_approx(combat._springs[0].left, plain.duration * 2.0), "")
	await _first_heal()
	var half_tick: int = ceili(tamer.data.max_hp * plain.heal_fraction * 0.5)
	_check(tag, "Scambio del gesto: cura metà (%d al secondo)" % half_tick, _heals_ok(plain.heal_fraction * 0.5) and tamer.hp == 50 + half_tick * _heals.size(), "hp %d, cure %s" % [tamer.hp, str(_heals)])
	_reset_tamer()


# Ebb Tide: il Finale "Memoria" (chi l'ha colpito in quei secondi resta
# rallentato, anche un nemico vero dell'orda), il Finale del gesto (i vicini
# rallentati), lo Scambio (ricorda il doppio, torna metà).
func _test_ebb_alterations() -> void:
	var tag: String = "Ebb Tide"
	var plain: TechniqueData = _live(EBB_TIDE)
	var memory: TechniqueData = _live(EBB_TIDE, [&"ebb_tide_finale"])
	await _clear_field()
	_reset_tamer()
	var at: Vector2 = _tamer_at()
	# Un nemico vero che colpisce il domatore: attaccato a lui, col suo colpo.
	var touch: float = tamer.data.radius + horde.enemy_types[0].radius
	var striker_at: Vector2 = at + Vector2(touch, 0.0)
	var s: int = _place(striker_at, ENEMY_HP)
	horde._attack_damage[s] = TAMER_HIT
	horde._attack_timer[s] = 0.0
	var recent_at: Vector2 = at + Vector2(0.0, 3.0)
	var old_at: Vector2 = at + Vector2(0.0, -3.0)
	var idle_at: Vector2 = at + Vector2(-3.0, 0.0)
	var recent: int = _place(recent_at, ENEMY_HP)
	var old: int = _place(old_at, ENEMY_HP)
	_place(idle_at, ENEMY_HP)
	horde._struck_tamer_at[recent] = horde._anim_time - plain.duration * 0.5
	horde._struck_tamer_at[old] = horde._anim_time - plain.duration * 2.0
	var waited: float = 0.0
	while tamer.hp == tamer.data.max_hp and waited < 3.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	s = _find(striker_at)
	horde._attack_damage[s] = 0.0
	_check(tag, "Memoria: il nemico attaccato al domatore lo colpisce davvero (%d HP) e l'orda se lo ricorda" % (tamer.data.max_hp - tamer.hp), tamer.hp < tamer.data.max_hp and s != -1 and horde._anim_time - horde._struck_tamer_at[s] <= 0.1, "")
	var hp: int = tamer.hp
	_launch(memory, _caster())
	var striker_ok: bool = _slowed_for(_find(striker_at), memory.slow_seconds)
	var recent_ok: bool = _slowed_for(_find(recent_at), memory.slow_seconds) and is_equal_approx(horde._slow_factor[_find(recent_at)], 1.0 - memory.slow_fraction)
	var others_ok: bool = horde._status[_find(old_at)] == 0 and horde._status[_find(idle_at)] == 0
	_check(tag, "Memoria: chi l'ha colpito negli ultimi %s s resta rallentato (%s s, -%d%%), senza danno" % [_num(memory.duration), _num(memory.slow_seconds), roundi(memory.slow_fraction * 100.0)], striker_ok and recent_ok and is_equal_approx(_hp_at(recent_at), ENEMY_HP), "")
	_check(tag, "Memoria: chi l'ha colpito prima, o mai, no", others_ok, "")
	_check(tag, "Memoria: la vita torna lo stesso", tamer.hp == tamer.data.max_hp and hp < tamer.data.max_hp, "hp %d" % tamer.hp)
	# Il Finale del gesto: subito, i vicini al domatore rallentati.
	var finale: TechniqueData = _live(EBB_TIDE, [&"guard_finale"])
	await _clear_field()
	_reset_tamer()
	var near: Vector2 = at + Vector2(finale.finale_state_radius * 0.6, 0.0)
	var far: Vector2 = at + Vector2(finale.finale_state_radius + 1.0, 0.0)
	_place(near, ENEMY_HP)
	_place(far, ENEMY_HP)
	await get_tree().process_frame
	_launch(finale, _caster())
	_check(tag, "Finale del gesto: subito i vicini (entro %s) rallentati, chi è più in là no" % _num(finale.finale_state_radius), _slowed_for(_find(near), finale.slow_seconds) and horde._status[_find(far)] == 0, "")
	# Lo Scambio: ricorda il doppio dei secondi, torna metà.
	var trade: TechniqueData = _live(EBB_TIDE, [&"guard_trade"])
	await _clear_field()
	_reset_tamer()
	tamer.take_damage(TAMER_HIT * 2.0)
	await _wait(plain.duration + 0.5)
	hp = tamer.hp
	_launch(trade, _caster())
	_check(tag, "Scambio del gesto: ricorda %s s (torna anche il colpo di %s s fa), ma metà (%d su %d)" % [_num(trade.duration), _num(plain.duration + 0.5), int(TAMER_HIT), int(TAMER_HIT * 2.0)], tamer.hp == hp + int(TAMER_HIT) and is_equal_approx(trade.duration, plain.duration * 2.0), "hp %d da %d" % [tamer.hp, hp])
	_reset_tamer()


# --- Pose -----------------------------------------------------------------------

func _run_pose(k: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_move_tamer(Vector2.ZERO)
	var pose: Array = POSES[k]
	var ids: Array[StringName] = []
	for id: StringName in pose[1]:
		ids.append(id)
	var live: TechniqueData = _live(pose[0], ids)
	combat.on_techniques_ready([live] as Array[TechniqueData], [MEDUSA] as Array[MonsterData], PackedInt32Array([0]))
	_label.text = "%d. %s %s\n%s" % [k + 1, live.display_name, str(pose[1]), TechniqueInfo.describe(live)]
	var origin: Vector2 = _caster()
	for p: Vector2 in [CIRCLE_AT, CIRCLE_AT + Vector2(1.5, 1.0), Vector2(2.0, 0.0), Vector2(4.0, -1.0), Vector2(-1.5, 0.5), Vector2(3.0, 3.5), Vector2(5.0, 1.5)]:
		_place(origin + p, KILL_DAMAGE)
	await _wait(0.5)
	var turn: float = 0.0
	while true:
		_launch(live, _caster())
		var end: float = _game_time + POSE_EVERY
		while _game_time < end:
			if live.follows_tamer:
				turn += get_process_delta_time()
				_move_tamer(Vector2(sin(turn) * 3.0, 0.0))
			await get_tree().process_frame


# --- Aiuti ----------------------------------------------------------------------

func _caster() -> Vector2:
	return _tamer_at() + CASTER_OFFSET


func _tamer_at() -> Vector2:
	return Vector2(tamer.global_position.x, tamer.global_position.z)


# Sposta il domatore in at e lo dice a tutti, come quando cammina.
func _move_tamer(at: Vector2) -> void:
	tamer.global_position = Vector3(at.x, tamer.global_position.y, at.y)
	tamer.position_changed.emit(tamer.global_position)


# Il domatore torna come nuovo: vita piena, dov'era, niente memoria della vita persa.
func _reset_tamer() -> void:
	tamer.hp = tamer.data.max_hp
	tamer._loss_times = PackedFloat32Array()
	tamer._loss_amounts = PackedInt32Array()
	tamer._pending_damage = 0.0


# La copia della mossa come quella in campo della squadra (in mano a monster),
# con le alterazioni ids prese come le prende la squadra.
func _live(move: TechniqueData, ids: Array[StringName] = [], monster: MonsterData = MEDUSA) -> TechniqueData:
	var copy: TechniqueData = move.duplicate() as TechniqueData
	copy.type = move.element_in(monster, 0)
	copy.origin = move
	if copy.helps_ally():
		copy.ally = TechniqueData.ALLY_TAMER
	for id: StringName in ids:
		var found: MoveAlterationData = null
		for alteration: MoveAlterationData in ALTERATIONS.alterations_for(move):
			if alteration.id == id:
				found = alteration
		if found == null or not ALTERATIONS.is_in_game(found, move):
			push_error("%s non ha l'alterazione %s nel gioco" % [move.display_name, id])
			continue
		found.apply_to(copy)
	return copy


# Lancia la copia live dal punto origin verso destra, come la squadra: prima
# l'effetto a schermo, poi il combattimento (slot 0 = la medusa). Le senza
# mira partono dal mostro (o dal domatore, con from_tamer).
func _launch(live: TechniqueData, origin: Vector2) -> void:
	var a: Vector2 = origin
	var b: Vector2 = origin
	match live.shape:
		TechniqueData.Shape.CIRCLE:
			a = origin + CIRCLE_AT
			b = a
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			b = origin + AIM * live.attack_range
		TechniqueData.Shape.NO_AIM:
			if live.from_tamer:
				a = _tamer_at()
				b = a
	attack_effects.on_technique_launched(0, live, origin, a, b)
	combat.on_technique_launched(0, live, origin, a, b)


# La riga (inizio, livello, obiettivo) della lista di monster col nome dato.
func _row(monster: MonsterData, name: String) -> MoveEntry:
	var entries: Array[MoveEntry] = []
	entries.append_array(monster.start_moves)
	entries.append_array(monster.level_moves)
	entries.append_array(monster.goal_moves)
	for entry: MoveEntry in entries:
		if entry.planned_name == name:
			return entry
	return null


# I colpi chiesti all'orda dalla copia live.
func _technique_areas(live: TechniqueData) -> Array:
	return _areas.filter(func(area: Array) -> bool: return (area[4] as AttackInfo).technique == live)


# I colpi che tirano verso il centro (l'anello di Ripple che si ritira).
func _pulls() -> Array:
	return _areas.filter(func(area: Array) -> bool: return (area[4] as AttackInfo).knockback_inward)


# Aspetta la prima cura della pozza (da adesso; al massimo qualche secondo).
func _first_heal() -> void:
	_heals.clear()
	var waited: float = 0.0
	while _heals.is_empty() and waited < 3.0:
		await get_tree().process_frame
		waited += get_process_delta_time()


# Se è arrivata almeno una cura e ognuna vale fraction (la quota di un secondo).
func _heals_ok(fraction: float) -> bool:
	return not _heals.is_empty() and _heals.all(func(f: float) -> bool: return is_equal_approx(f, fraction))


# Se il nemico i è rallentato per circa seconds secondi (appena preso).
func _slowed_for(i: int, seconds: float) -> bool:
	return i != -1 and horde._status[i] & Horde.STATUS_SLOW != 0 and absf(horde._slow_left[i] - seconds) <= SECONDS_TOLERANCE


# L'effetto a volume di un foglio della libreria (vuoto se non ce l'ha).
func _library_volume(sheet: VfxSheet) -> VfxVolume:
	var k: int = attack_effects.config.library.find(sheet)
	return attack_effects.config.library_volumes[k] if k >= 0 and k < attack_effects.config.library_volumes.size() else null


# Gli effetti a volume che il lancio deve aver chiesto, e che siano
# nell'elenco di data/config/volume_effects.tres.
func _check_volumes(tag: String, expected: Array) -> void:
	for volume: VfxVolume in expected:
		_check(tag, "effetto a schermo: %s, nell'elenco di volume_effects.tres" % (volume.resource_path.get_file() if volume != null else "-"), volume != null and _volumes.has(volume) and volume_effects.config.volumes.has(volume), _volume_names())


func _clear_field() -> void:
	# Prima finiscono le aree, gli scudi e i colpi lasciati dalle prove di prima.
	var waited: float = 0.0
	while waited < CLEAR_WAIT and not (combat._burns.is_empty() and combat._living.is_empty() and combat._springs.is_empty() and combat._sweeps.is_empty() and combat._recoils.is_empty() and combat.guard_left() <= 0.0):
		await get_tree().process_frame
		waited += get_process_delta_time()
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	kill.can_react = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_at(), _tamer_at(), CLEAR_RADIUS, kill)
	await get_tree().process_frame
	await get_tree().process_frame


# Un nemico di prova fermo in at, con quella vita; risponde il suo indice.
func _place(at: Vector2, hp: float) -> int:
	horde.spawn(1, 0)
	var i: int = horde._count - 1
	horde._pos[i] = at
	horde._knock[i] = Vector2.ZERO
	horde._pin_left[i] = INF
	horde._hp[i] = hp
	return i


# Il nemico i non è più inchiodato (le spinte lo spostano) ma non cammina.
func _free(i: int) -> int:
	horde._pin_left[i] = 0.0
	horde._speed[i] = 0.0
	return i


func _find(at: Vector2) -> int:
	return _find_near(at, FIND_TOLERANCE)


func _find_near(at: Vector2, tolerance: float) -> int:
	for i: int in horde._count:
		if horde._hp[i] > 0.0 and horde._pos[i].distance_to(at) <= tolerance:
			return i
	return -1


func _hp_at(at: Vector2) -> float:
	var i: int = _find(at)
	return horde._hp[i] if i != -1 else 0.0


func _begin_capture() -> void:
	_areas.clear()
	_grounds.clear()
	_shown.clear()
	_volumes.clear()
	_capturing = true


func _wait(seconds: float) -> void:
	var until: float = _game_time + seconds
	while _game_time < until:
		await get_tree().process_frame


func _make_marker() -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.35
	mesh.bottom_radius = 0.35
	mesh.height = 0.6
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.55, 0.95)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	_marker = MeshInstance3D.new()
	_marker.mesh = mesh
	add_child(_marker)


func _finish() -> void:
	if _failures.is_empty():
		print("Acqua e occhi: tutto come previsto (%d controlli)." % _checks)
		_label.text = "Acqua e occhi: tutto come previsto (%d controlli)" % _checks
	else:
		print("Acqua e occhi: %d controlli su %d non vanno:" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - " + failure)
		_label.text = "Acqua e occhi: %d controlli non vanno" % _failures.size()
	if _quit_at_end:
		get_tree().quit()


func _check(tag: String, text: String, ok: bool, detail: String) -> void:
	_checks += 1
	var line: String = "%s: %s" % [tag, text]
	if detail != "":
		line += " (%s)" % detail
	print("[%s] %s" % ["ok" if ok else "NO", line])
	if not ok:
		_failures.append(line)


func _num(value: float) -> String:
	return str(roundi(value)) if is_equal_approx(value, roundf(value)) else "%.2f" % value


func _volume_names() -> String:
	var names: PackedStringArray = PackedStringArray()
	for volume: VfxVolume in _volumes:
		var name: String = volume.resource_path.get_file()
		if not names.has(name):
			names.append(name)
	return ", ".join(names)


# --- Segnali registrati --------------------------------------------------------

func _on_area(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if _capturing:
		_areas.append([shape, a, b, size, attack])


func _on_ground(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, seconds: float, _color: Color, vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void:
	if _capturing:
		_grounds.append([shape, a, b, size, seconds, vfx])


func _on_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, _color: Color, vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void:
	if _capturing:
		_shown.append([shape, a, b, size, vfx])


func _on_volume(volume: VfxVolume, _at: Vector2, _size: float, _color: Color, _seconds: float, _follow: bool, _delay: float, _direction: Vector2, _across: float) -> void:
	if _capturing:
		_volumes.append(volume)
