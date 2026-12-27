extends CanvasLayer
## Scena di prova del passo M26 delle mosse: Aria e Fulmine, con le ali
## (scenes/tests/test_moves_air_lightning.tscn). Le 8 mosse nuove (Sirocco,
## Headwind, Wing Buffet, Downdraft, Dust Devil, Ball Lightning, Flash Step,
## Overclock) e le alterazioni di Forma, Finale e Scia accese in questo passo
## per le mosse d'Aria, di Fulmine e delle ali. Niente squadra: la prova fa da
## squadra (il mostro che lancia è il colibrì, al posto 0, fermo accanto al
## domatore). Niente al caso: nemici messi a mano, fermi (inchiodati, o liberi
## ma senza velocità dove si prova una spinta o un risucchio), gli altri tolti.
##
## 1. I dati: genere, gesto, stato (confuso per l'Aria, carico per il
##    Fulmine), la riga della lista del colibrì o del lemure collegata al
##    file, la descrizione; le 3 alterazioni nel gioco di ognuna delle 19 mosse
##    d'Aria, di Fulmine e delle ali.
## 2. Le mosse nuove fanno quello che dicono, con gli effetti a schermo.
## 3. Ogni alterazione di Forma, Finale e Scia (e le proprie di numeri delle
##    mosse nuove), presa sulla copia della mossa come fa la squadra
##    (MoveAlterationData.apply_to): cambia quello che dice e niente altro.
## 4. Le barriere (passo M23) fermano ogni spostamento dei nemici, anche quelli
##    di queste mosse: la spinta verso l'asse di Headwind, la spinta di Wing
##    Buffet, la folata all'arrivo di Slipstream, il risucchio di Dust Devil;
##    i colpi invece le passano.
## Overclock, Quick Charge con la sua Forma, Skybolt col suo Finale e
## Needlestorm con la Forma del colpo singolo forte si provano nella squadra,
## in test_alterations (parte 10).
## Alla fine: "Aria e Fulmine: tutto come previsto (N controlli)." Con
## -- --quit-at-end si chiude da sola; -- --pose=N (1-14) lancia di continuo
## una mossa (vedi POSES) per guardarla.

const SIROCCO: TechniqueData = preload("res://data/moves/air/sirocco.tres")
const HEADWIND: TechniqueData = preload("res://data/moves/air/headwind.tres")
const WING_BUFFET: TechniqueData = preload("res://data/moves/body/wing_buffet.tres")
const DOWNDRAFT: TechniqueData = preload("res://data/moves/air/downdraft.tres")
const DUST_DEVIL: TechniqueData = preload("res://data/moves/air/dust_devil.tres")
const BALL_LIGHTNING: TechniqueData = preload("res://data/moves/lightning/ball_lightning.tres")
const FLASH_STEP: TechniqueData = preload("res://data/moves/lightning/flash_step.tres")
const OVERCLOCK: TechniqueData = preload("res://data/moves/lightning/overclock.tres")
const SLIPSTREAM: TechniqueData = preload("res://data/moves/air/slipstream.tres")
const WIND_SHEAR: TechniqueData = preload("res://data/moves/air/wind_shear.tres")
const NEEDLESTORM: TechniqueData = preload("res://data/moves/air/needlestorm.tres")
const SECOND_WIND: TechniqueData = preload("res://data/moves/air/second_wind.tres")
const SKYBOLT: TechniqueData = preload("res://data/moves/lightning/skybolt.tres")
const STATIC_PULSE: TechniqueData = preload("res://data/moves/lightning/static_pulse.tres")
const FORKED_LIGHTNING: TechniqueData = preload("res://data/moves/lightning/forked_lightning.tres")
const THUNDERHEAD: TechniqueData = preload("res://data/moves/lightning/thunderhead.tres")
const QUICK_CHARGE: TechniqueData = preload("res://data/moves/lightning/quick_charge.tres")
const FEATHER_DART: TechniqueData = preload("res://data/moves/body/feather_dart.tres")
const COLIBRI: MonsterData = preload("res://data/monsters/colibri_vortice.tres")
const LEMURE: MonsterData = preload("res://data/monsters/lemure.tres")
const ALTERATIONS: MoveAlterationsConfig = preload("res://data/config/move_alterations.tres")
## Le mosse nuove: [mossa, gesto, cartella, linea, livello della riga (0 =
## da obiettivo), obiettivo].
const NEW_MOVES: Array = [
	[SIROCCO, TechniqueData.Gesture.CONE, "/air", COLIBRI, 3, MoveEntry.Goal.NONE],
	[WING_BUFFET, TechniqueData.Gesture.CONE, "/body", COLIBRI, 6, MoveEntry.Goal.NONE],
	[HEADWIND, TechniqueData.Gesture.CONE, "/air", COLIBRI, 9, MoveEntry.Goal.NONE],
	[DOWNDRAFT, TechniqueData.Gesture.SINGLE_STRIKE, "/air", COLIBRI, 0, MoveEntry.Goal.HEARTBEAT_MAX_SECONDS],
	[DUST_DEVIL, TechniqueData.Gesture.PULL, "/air", COLIBRI, 0, MoveEntry.Goal.ENEMIES_CONFUSED],
	[BALL_LIGHTNING, TechniqueData.Gesture.POINT_STRIKE, "/lightning", LEMURE, 3, MoveEntry.Goal.NONE],
	[FLASH_STEP, TechniqueData.Gesture.DASH, "/lightning", LEMURE, 9, MoveEntry.Goal.NONE],
	[OVERCLOCK, TechniqueData.Gesture.BOOST, "/lightning", LEMURE, 0, MoveEntry.Goal.BATTERY_FULL],
]
## Le mosse di questa prova che lasciano lo stato del loro elemento.
const LEAVES_STATE: Array = [SIROCCO, BALL_LIGHTNING, OVERCLOCK]
## Le mosse d'Aria, di Fulmine e delle ali con le alterazioni accese in
## questo passo, e quali sono (le 3 nel gioco di ognuna, scritte a mano da
## MOSSE.md).
const MOVES_IN_STEP: Array = [
	[SLIPSTREAM, ["dash_trail", "dash_burst", "slipstream_finale"]],
	[WIND_SHEAR, ["long_line_shape", "long_line_burst", "wind_shear_finale"]],
	[SIROCCO, ["cone_shape", "cone_burst", "sirocco_stronger"]],
	[HEADWIND, ["cone_shape", "cone_burst", "headwind_shape"]],
	[NEEDLESTORM, ["single_strike_shape", "single_strike_finale", "needlestorm_trade"]],
	[DOWNDRAFT, ["single_strike_shape", "single_strike_finale", "downdraft_trade"]],
	[DUST_DEVIL, ["pull_finale", "pull_trade", "dust_devil_stronger"]],
	[SECOND_WIND, ["boost_shape", "boost_burst", "second_wind_trade"]],
	[SKYBOLT, ["point_strike_shape", "point_strike_burst", "skybolt_finale"]],
	[BALL_LIGHTNING, ["point_strike_shape", "point_strike_burst", "ball_lightning_trade"]],
	[FLASH_STEP, ["dash_trail", "dash_burst", "flash_step_finale"]],
	[STATIC_PULSE, ["ring_shape", "ring_burst", "static_pulse_stronger"]],
	[FORKED_LIGHTNING, ["chain_shape", "chain_burst", "forked_lightning_shape"]],
	[THUNDERHEAD, ["rain_shape", "rain_burst", "thunderhead_shape"]],
	[QUICK_CHARGE, ["boost_shape", "boost_burst", "quick_charge_shape"]],
	[OVERCLOCK, ["boost_shape", "boost_burst", "overclock_trade"]],
	[WING_BUFFET, ["cone_shape", "cone_burst", "wing_buffet_trade"]],
	[FEATHER_DART, ["long_line_shape", "long_line_burst", "feather_dart_trade"]],
]
## Le pose: [mossa, alterazioni prese].
const POSES: Array = [
	[SIROCCO, []],
	[HEADWIND, []],
	[WING_BUFFET, []],
	[DOWNDRAFT, []],
	[DUST_DEVIL, []],
	[BALL_LIGHTNING, []],
	[FLASH_STEP, []],
	[SLIPSTREAM, [&"dash_trail", &"slipstream_finale"]],
	[WIND_SHEAR, [&"long_line_shape", &"wind_shear_finale"]],
	[HEADWIND, [&"headwind_shape"]],
	[DUST_DEVIL, [&"pull_finale"]],
	[FORKED_LIGHTNING, [&"chain_shape"]],
	[THUNDERHEAD, [&"thunderhead_shape"]],
	[FLASH_STEP, [&"dash_trail", &"flash_step_finale"]],
]
## Il mostro che lancia sta qui rispetto al domatore e mira verso destra.
const CASTER_OFFSET: Vector2 = Vector2(-3.0, 3.0)
const AIM: Vector2 = Vector2.RIGHT
const SIDE: Vector2 = Vector2.DOWN
## Il centro mirato dei colpi su un cerchio, rispetto al mostro.
const CIRCLE_AT: Vector2 = Vector2(7.0, 0.0)
const ENEMY_HP: float = 1000.0
const DAMAGE_TOLERANCE: float = 0.001
const SIZE_TOLERANCE: float = 0.001
const FIND_TOLERANCE: float = 0.05
const SECONDS_TOLERANCE: float = 0.05
## Secondi di gioco da aspettare.
const WAIT_SHORT: float = 0.15
const POSE_EVERY: float = 3.0
const CLEAR_RADIUS: float = 200.0
## Quanto si aspetta al massimo che finiscano le aree delle prove di prima.
const CLEAR_WAIT: float = 8.0
const KILL_DAMAGE: float = 1.0e9
## Le barriere (passo M23): quanto sono spesse le barriere di prova, quanto è
## grande un nemico di prova e quanto si può sbagliare il punto di contatto.
const WALL_THICKNESS: float = 0.2
const ENEMY_RADIUS: float = 0.4
const CONTACT_TOLERANCE: float = 0.08
## Forked Lightning: dove stanno i nemici attorno al primo.
## (lontano dal domatore, che sposterebbe chi gli sta addosso).
const CHAIN_FIRST: Vector2 = Vector2(0.0, 4.0)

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
var _areas: Array = []  # [forma, a, b, misura, colpo, secondi di gioco]
var _grounds: Array = []  # [forma, a, b, misura, secondi, variante]
var _shown: Array = []  # [forma, a, b, misura, variante]
var _volumes: Array[VfxVolume] = []
var _vortex: Array = []  # [acceso, centro, raggio]
var _bolts: Array = []  # [punto, sul nemico, centro]
var _seeks: Array = []  # [punto, su un carico]


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = clampi(arg.trim_prefix("--pose=").to_int(), 0, POSES.size())
	combat.area_damage_requested.connect(_on_area)
	combat.ground_area_started.connect(_on_ground)
	combat.hit_area_shown.connect(_on_shown)
	combat.vortex_changed.connect(func(active: bool, center: Vector2, radius: float, _speed: float, _source: int, _technique: TechniqueData) -> void:
		if _capturing:
			_vortex.append([active, center, radius]))
	combat.bolt_fell.connect(func(point: Vector2, on_enemy: bool, center: Vector2, _radius: float) -> void:
		if _capturing:
			_bolts.append([point, on_enemy, center]))
	horde.seek_landed.connect(func(point: Vector2, on_charged: bool, _attack: AttackInfo) -> void:
		if _capturing:
			_seeks.append([point, on_charged]))
	attack_effects.volume_requested.connect(_on_volume)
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


func _process(delta: float) -> void:
	_game_time += delta
	var at: Vector2 = _caster()
	if _marker != null:
		_marker.global_position = Vector3(at.x, 0.3, at.y)
	# Il combattimento sa dov'è il mostro (Thunderhead cade attorno a lui).
	combat.on_monster_positions_changed(PackedVector2Array([at]))


# --- Le prove -------------------------------------------------------------------

func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	# Il mostro al posto 0 è il colibrì (le ali sono d'Aria).
	var live: TechniqueData = _live(SIROCCO)
	combat.on_techniques_ready([live] as Array[TechniqueData], [COLIBRI] as Array[MonsterData], PackedInt32Array([0]))
	_check_data()
	_label.text = "Mosse nuove"
	await _test_sirocco()
	await _test_headwind()
	await _test_wind_shear_states()
	await _test_downdraft_confused()
	await _test_slipstream_carry()
	_test_second_wind()
	await _test_push(WING_BUFFET)
	await _test_downdraft()
	await _test_dust_devil()
	await _test_ball_lightning()
	await _test_flash_step()
	await _test_lightning_charges()
	await _test_static_field()
	_test_overclock_data()
	_label.text = "Alterazioni"
	await _test_dash_trail(SLIPSTREAM, Horde.STATUS_CONFUSED)
	await _test_dash_trail(FLASH_STEP, Horde.STATUS_CHARGED)
	await _test_slipstream_finale()
	await _test_flash_step_finale()
	await _test_wind_shear_finale()
	await _test_feather_back()
	await _test_fan(FEATHER_DART)
	await _test_sirocco_stronger()
	await _test_headwind_axis()
	await _test_cone_ring(WING_BUFFET)
	await _test_wing_buffet_trade()
	await _test_downdraft_trade()
	await _test_downdraft_second()
	await _test_dust_devil_finale()
	await _test_dust_devil_stronger()
	await _test_triangle(SKYBOLT)
	await _test_triangle(BALL_LIGHTNING)
	await _test_ball_trade()
	await _test_static_pulse_from_tamer()
	await _test_chain_split()
	await _test_chain_farthest()
	await _test_thunderhead_follows()
	await _test_thunderhead_seeks()
	await _test_barriers()
	_test_numbers_only()
	_finish()


# 1. I dati delle mosse nuove e le alterazioni del passo.
func _check_data() -> void:
	for row: Array in NEW_MOVES:
		var move: TechniqueData = row[0]
		var tag: String = move.display_name
		var body: bool = row[2] == "/body"
		var kind_ok: bool = move.move_kind == (TechniqueData.MoveKind.BODY if body else TechniqueData.MoveKind.ELEMENT)
		if body:
			kind_ok = kind_ok and move.body_part == TechniqueData.BodyPart.WINGS and move.element_in(COLIBRI, 0) == COLIBRI.primary_type
		_check(tag, "catalogo giusto (%s), gesto giusto e del suo elemento" % row[2].trim_prefix("/"), kind_ok and move.gesture == row[1] and move.type.gestures.has(move.gesture) and move.resource_path.get_base_dir().ends_with(row[2]), "genere %d, gesto %d" % [move.move_kind, move.gesture])
		# Dal passo N7 lo stato del suo elemento lo lascia una mossa sola per elemento.
		var state: TypeData.ElementState = TypeData.ElementState.NONE
		if LEAVES_STATE.has(move):
			state = move.type.element_state
		_check(tag, "lascia %s" % ("lo stato del suo elemento" if state != TypeData.ElementState.NONE else ("solo il segno" if move.leaves_mark else "né stato né segno")), move.element_state() == state and move.leaves_mark == (move != WING_BUFFET), "")
		var entry: MoveEntry = _row(row[3], move.display_name)
		var line: String = (row[3] as MonsterData).display_name if (row[3] as MonsterData).display_name != "" else (row[3] as MonsterData).resource_path.get_file()
		var where: String = ("livello %d" % row[4]) if row[4] > 0 else ("obiettivo %s" % MoveEntry.Goal.keys()[row[5]])
		_check(tag, "la riga della lista (%s, %s) è collegata al file" % [line, where], entry != null and entry.move == move and (entry.level == row[4] if row[4] > 0 else entry.goal == row[5] and MovesSystem.COUNTED_GOALS.has(entry.goal)), "")
		_check(tag, "la descrizione si scrive: \"%s\"" % TechniqueInfo.describe(move), TechniqueInfo.describe(move) != "", "")
	for row: Array in MOVES_IN_STEP:
		var move: TechniqueData = row[0]
		var names: PackedStringArray = PackedStringArray()
		for alteration: MoveAlterationData in _rules().alteration_options_for(move, {}):
			names.append(String(alteration.id))
		_check(move.display_name, "le sue alterazioni nel gioco (%s)" % ", ".join(names), names == PackedStringArray(row[1]), "attese %s" % ", ".join(PackedStringArray(row[1])))
	# Le Forme accese qui restano spente per le mosse degli altri gruppi.
	var others: PackedStringArray = PackedStringArray()
	# (Dal passo M28 le provano copie delle mosse di questo passo che non le
	# accendono per sé, cioè senza gesture_alterations_ready: Grave Burst e
	# Miasma, che si usavano prima, ora le hanno; così Caltrops e Battering Ram,
	# dal passo M27.)
	for row: Array in MOVES_IN_STEP:
		var move: TechniqueData = (row[0] as TechniqueData).duplicate() as TechniqueData
		move.gesture_alterations_ready = PackedInt32Array()
		for alteration: MoveAlterationData in ALTERATIONS.of_gesture(move.gesture):
			if alteration.family != MoveAlterationData.Family.BURST and alteration.family != MoveAlterationData.Family.TRADE and ALTERATIONS.is_in_game(alteration, move):
				others.append("%s: %s" % [move.display_name, alteration.id])
	_check("dati", "le alterazioni dei gesti accese qui non si accendono da sole (le %d mosse del passo, copiate senza gesture_alterations_ready, non ne hanno)" % MOVES_IN_STEP.size(), others.is_empty(), ", ".join(others))


func _rules() -> MoveUpgradesConfig:
	return load("res://data/config/move_upgrades.tres") as MoveUpgradesConfig


# --- 2. Le mosse nuove ------------------------------------------------------------

# Sirocco: un cono di vento caldo, poco danno ma confonde a lungo.
func _test_sirocco() -> void:
	var tag: String = "Sirocco"
	var live: TechniqueData = _live(SIROCCO)
	await _clear_field()
	var origin: Vector2 = _caster()
	var inside: Vector2 = origin + AIM * live.attack_range * 0.6
	var behind: Vector2 = origin - AIM * 2.0
	_place(inside, ENEMY_HP)
	_place(behind, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_capturing = false
	var hits: Array = _technique_areas(live)
	_check(tag, "un cono lungo %s e aperto %s°, dell'Aria, fa reagire" % [_num(live.attack_range), _num(live.angle_degrees)], hits.size() == 1 and hits[0][0] == TechniqueData.Shape.CONE and absf(hits[0][3] - live.angle_degrees) <= SIZE_TOLERANCE and (hits[0][4] as AttackInfo).can_react and (hits[0][4] as AttackInfo).attack_type == live.type, str(hits.size()))
	var i: int = _find(inside)
	_check(tag, "chi è dentro: poco danno (%s) e confuso a lungo (%s s; quello normale dell'Aria: %s s)" % [_num(live.damage), _num(live.confuse_seconds), _num(live.type.state_seconds)], i != -1 and absf(ENEMY_HP - horde._hp[i] - live.damage) <= DAMAGE_TOLERANCE and absf(horde._confuse_left[i] - live.confuse_seconds) <= SECONDS_TOLERANCE and live.confuse_seconds > live.type.state_seconds, "confuso %s" % (_num(horde._confuse_left[i]) if i != -1 else "?"))
	_check(tag, "chi è dietro il mostro: niente", is_equal_approx(_hp_at(behind), ENEMY_HP) and horde._status[_find(behind)] == 0, "")
	_check_volumes(tag)


# Headwind: il vento resta; chi ci cammina contro è quasi fermo e si ferisce.
func _test_headwind() -> void:
	var tag: String = "Headwind"
	var live: TechniqueData = _live(HEADWIND)
	var origin: Vector2 = _caster()
	var far: Vector2 = AIM * live.attack_range * 0.75
	await _clear_field()
	# Senza vento: quanta strada fa in mezzo secondo.
	var i: int = _free(_place(origin + far, ENEMY_HP))
	horde._speed[i] = 2.0
	await _wait(0.5)
	var plain: float = horde._pos[i].distance_to(origin + far)
	await _clear_field()
	i = _free(_place(origin + far, ENEMY_HP))
	horde._speed[i] = 2.0
	var still: Vector2 = origin + far - AIM * 1.0 + SIDE * 1.7
	_place(still, ENEMY_HP)
	await get_tree().process_frame
	var from: Vector2 = horde._pos[i]
	_launch(live, origin)
	_check(tag, "al lancio solo il segno: niente danno, niente spinta, niente confuso", is_equal_approx(horde._hp[i], ENEMY_HP) and horde._mark[i] != 0 and horde._status[i] == 0 and horde._knock[i] == Vector2.ZERO, "")
	await _wait(0.5)
	var held: float = horde._pos[i].distance_to(from)
	_check(tag, "chi avanza contro il vento fa %s invece di %s: quasi fermo (−%d%%)" % [_num(held), _num(plain), roundi(live.wind_slow * 100.0)], held < plain * (1.0 - live.wind_slow) * 1.6 and plain > 0.5, "")
	await _wait(0.6)
	_check(tag, "e si ferisce (%s); chi è fermo no" % _num(ENEMY_HP - horde._hp[i]), horde._hp[i] < ENEMY_HP and is_equal_approx(_hp_at(still), ENEMY_HP), "")
	await _wait(live.duration - 1.1 + 0.6)
	var after: Vector2 = horde._pos[i]
	await _wait(0.3)
	_check(tag, "finito il vento riprende il suo passo", horde._pos[i].distance_to(after) > plain * 0.4, "%s, da %s" % [_num(horde._pos[i].distance_to(after)), after - origin])


# Wind Shear: due tagli a chi ha due stati diversi.
func _test_wind_shear_states() -> void:
	var tag: String = "Wind Shear"
	var live: TechniqueData = _live(WIND_SHEAR)
	var origin: Vector2 = _caster()
	await _clear_field()
	var spots: Array[Vector2] = [origin + AIM * 2.0, origin + AIM * 4.0, origin + AIM * 6.0]
	for spot: Vector2 in spots:
		_place(spot, ENEMY_HP)
	for k: int in 3:
		var i: int = _find(spots[k])
		if k >= 1:
			horde._status[i] |= Horde.STATUS_CONFUSED
			horde._confuse_left[i] = 5.0
		if k == 2:
			horde._status[i] |= Horde.STATUS_SLOW
			horde._slow_left[i] = 5.0
			horde._slow_factor[i] = 0.7
	_launch(live, origin)
	var lost: Array = spots.map(func(at: Vector2) -> float: return snappedf(ENEMY_HP - _hp_at(at), 0.01))
	_check(tag, "nessuno stato o uno: un taglio; due stati: due tagli", lost == [live.damage, live.damage, live.damage * 2.0], str(lost))
	_check(tag, "gli stati restano dove sono", horde._status[_find(spots[2])] & (Horde.STATUS_CONFUSED | Horde.STATUS_SLOW) == Horde.STATUS_CONFUSED | Horde.STATUS_SLOW, "")


# Downdraft: su un confuso fa molto più male, e la confusione finisce.
func _test_downdraft_confused() -> void:
	var tag: String = "Downdraft"
	var live: TechniqueData = _live(DOWNDRAFT)
	var origin: Vector2 = _caster()
	await _clear_field()
	var target: Vector2 = origin + CIRCLE_AT
	_place(target, ENEMY_HP)
	var i: int = _find(target)
	horde._status[i] |= Horde.STATUS_CONFUSED
	horde._confuse_left[i] = 5.0
	_launch(live, origin)
	_check(tag, "su un confuso +%d%% di danno, e la confusione finisce" % roundi(live.strong_bonus * 100.0), absf(ENEMY_HP - _hp_at(target) - live.damage * (1.0 + live.strong_bonus)) <= DAMAGE_TOLERANCE and horde._status[i] & Horde.STATUS_CONFUSED == 0, _num(ENEMY_HP - _hp_at(target)))


# Slipstream: se la linea passa sul domatore, il mostro lo porta con sé.
func _test_slipstream_carry() -> void:
	var tag: String = "Slipstream"
	var live: TechniqueData = _live(SLIPSTREAM)
	await _clear_field()
	var home: Vector3 = tamer.global_position
	var told: Array = []
	var hear: Callable = func(to: Vector2, delay: float, seconds: float) -> void:
		told.append([to, delay, seconds])
		tamer.on_carried(to, delay, seconds)
	combat.tamer_carried.connect(hear)
	combat.on_tamer_position_changed(home)
	_launch(live, _tamer() + SIDE * 3.0)
	_check(tag, "una linea che non passa sul domatore lo lascia dov'è", told.is_empty(), "")
	var start: Vector2 = _tamer() - AIM * 2.0
	_launch(live, start)
	_check(tag, "una linea che gli passa sopra lo prende", told.size() == 1 and (told[0][0] as Vector2).distance_to(start + AIM * (live.attack_range - CombatSystem.CARRY_SHORT)) <= SIZE_TOLERANCE, str(told))
	await _wait(2.0 / live.dash_speed + 0.03)
	var hp: int = tamer.hp
	tamer.take_damage(30.0)
	_check(tag, "in volo nessuno lo colpisce", tamer.hp == hp, "")
	await _wait(live.attack_range / live.dash_speed + 0.1)
	_check(tag, "arriva un passo prima del mostro", not told.is_empty() and _tamer().distance_to(told[0][0]) <= SIZE_TOLERANCE, str(_tamer()))
	tamer.take_damage(1.0)
	_check(tag, "a terra si colpisce di nuovo", tamer.hp == hp - 1, "")
	tamer.hp = hp
	combat.tamer_carried.disconnect(hear)
	tamer.global_position = home
	tamer.position_changed.emit(home)
	combat.on_tamer_position_changed(home)


# Second Wind: corre di più anche il domatore, meno dei mostri.
func _test_second_wind() -> void:
	var live: TechniqueData = _live(SECOND_WIND)
	var told: Array = []
	var hear: Callable = func(share: float, seconds: float) -> void: told.append([share, seconds])
	combat.tamer_hurried.connect(hear)
	_launch(live, _caster())
	combat.tamer_hurried.disconnect(hear)
	_check("Second Wind", "il domatore corre il %d%% in più per %s s, meno dei mostri" % [roundi(live.mend_haste * 100.0), _num(live.duration)], told == [[live.mend_haste, live.duration]] and 1.0 + live.mend_haste < minf(live.boost_multiplier, live.second_boost_multiplier), str(told))


# Wing Buffet: un cono che spinge indietro chi prende (lontano dal
# mostro), con il danno della mossa e il confuso dell'Aria.
func _test_push(move: TechniqueData) -> void:
	var tag: String = move.display_name
	var live: TechniqueData = _live(move)
	await _clear_field()
	var origin: Vector2 = _caster()
	var rel: Vector2 = AIM * live.attack_range * 0.5 + SIDE * 0.4
	var i: int = _free(_place(origin + rel, ENEMY_HP))
	var outside: Vector2 = origin + AIM * (live.attack_range + 1.5)
	_place(outside, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_capturing = false
	i = _find(origin + rel)
	var knock: Vector2 = rel.normalized() * live.knockback_distance * horde._kind_knockback[horde._type[i]] if i != -1 else Vector2.ZERO
	_check(tag, "un cono lungo %s: chi è dentro prende %s di danno, nessuno stato, e viene spinto lontano dal mostro di %s" % [_num(live.attack_range), _num(live.damage), _num(live.knockback_distance)], i != -1 and absf(ENEMY_HP - horde._hp[i] - live.damage) <= DAMAGE_TOLERANCE and horde._status[i] == 0 and horde._knock[i].distance_to(knock) <= SIZE_TOLERANCE, "spinta %s" % (str(horde._knock[i]) if i != -1 else "?"))
	_check(tag, "chi è oltre il cono: niente", is_equal_approx(_hp_at(outside), ENEMY_HP), "")
	_check(tag, "l'elemento è %s (%s)" % [live.type.display_name, "dalle ali del colibrì" if move.move_kind == TechniqueData.MoveKind.BODY else "del catalogo"], (_technique_areas(live)[0][4] as AttackInfo).attack_type == COLIBRI.primary_type, "")
	_check_volumes(tag)


# Downdraft: una colonna d'aria su un nemico solo, tanto danno.
func _test_downdraft() -> void:
	var tag: String = "Downdraft"
	var live: TechniqueData = _live(DOWNDRAFT)
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var target: Vector2 = center + SIDE * 0.3
	var next: Vector2 = center - SIDE * 0.9
	_place(target, ENEMY_HP)
	_place(next, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_capturing = false
	_check(tag, "colpisce solo il più vicino al punto mirato: %s di danno e il segno" % _num(live.damage), absf(ENEMY_HP - _hp_at(target) - live.damage) <= DAMAGE_TOLERANCE and horde._status[_find(target)] == 0 and horde._mark[_find(target)] != 0, "")
	_check(tag, "l'altro, anche se dentro il cerchio, niente", is_equal_approx(_hp_at(next), ENEMY_HP), "")
	_check_volumes(tag)


# Dust Devil: un mulinello dove si mira, che tira i nemici al centro e li
# ferisce, di più se dentro sono in tanti.
func _test_dust_devil() -> void:
	var tag: String = "Dust Devil"
	var live: TechniqueData = _live(DUST_DEVIL)
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var start: Vector2 = center + SIDE * live.radius * 0.7
	var i: int = _free(_place(start, ENEMY_HP))
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_check(tag, "il colpo di lancio, su uno solo: %s di danno e il segno, niente confuso" % _num(live.damage), absf(ENEMY_HP - horde._hp[i] - live.damage) <= DAMAGE_TOLERANCE and horde._status[i] == 0 and horde._mark[i] != 0, "")
	_check(tag, "il mulinello parte nel punto mirato, grande %s" % _num(live.radius), _vortex.size() == 1 and _vortex[0][0] and (_vortex[0][1] as Vector2).distance_to(center) <= SIZE_TOLERANCE and absf(_vortex[0][2] - live.radius) <= SIZE_TOLERANCE, str(_vortex))
	await _wait(live.type.state_seconds + 0.3)
	_check(tag, "dopo %s s è più vicino al centro, e finché gira si ferisce" % _num(live.type.state_seconds + 0.3), horde._pos[i].distance_to(center) < start.distance_to(center) - 0.5 and horde._hp[i] < ENEMY_HP - live.damage - live.damage_per_second, "a %s dal centro, confuso %s" % [_num(horde._pos[i].distance_to(center)), _num(horde._confuse_left[i])])
	await _wait(live.duration - live.type.state_seconds)
	_capturing = false
	_check(tag, "finito il tempo (%s s) il mulinello si spegne" % _num(live.duration), _vortex.size() == 2 and not _vortex[1][0], str(_vortex.size()))
	_check(tag, "senza il suo Finale niente scoppio alla fine", _technique_areas(live).all(func(h: Array) -> bool: return (h[4] as AttackInfo).damage <= live.damage + DAMAGE_TOLERANCE), "")
	_check_volumes(tag)
	# In quattro dentro: ognuno prende di più.
	await _clear_field()
	for k: int in 4:
		_place(center + SIDE * (0.4 + 0.4 * k), ENEMY_HP)
	_launch(live, origin)
	_check(tag, "in 4 dentro ognuno prende %s (+%d%% per ogni altro)" % [_num(live.damage * (1.0 + live.crowd_growth * 3.0)), roundi(live.crowd_growth * 100.0)], absf(ENEMY_HP - _hp_at(center + SIDE * 0.4) - live.damage * (1.0 + live.crowd_growth * 3.0)) <= DAMAGE_TOLERANCE, _num(ENEMY_HP - _hp_at(center + SIDE * 0.4)))
	for k: int in 40:
		_place(center + SIDE.rotated(k * 0.15) * 1.2, ENEMY_HP)
	var before: float = _hp_at(center + SIDE * 0.4)
	_launch(live, origin)
	_check(tag, "al massimo +%d%%" % roundi(live.crowd_growth_max * 100.0), absf(before - _hp_at(center + SIDE * 0.4) - live.damage * (1.0 + live.crowd_growth_max)) <= DAMAGE_TOLERANCE, _num(before - _hp_at(center + SIDE * 0.4)))
	await _clear_field()


# Ball Lightning: una sfera che scoppia dove si mira: poco danno, ma carica a lungo.
func _test_ball_lightning() -> void:
	var tag: String = "Ball Lightning"
	var live: TechniqueData = _live(BALL_LIGHTNING)
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var inside: Vector2 = center + SIDE * live.radius * 0.8
	var outside: Vector2 = center + SIDE * (live.radius + 1.0)
	_place(inside, ENEMY_HP)
	_place(outside, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_capturing = false
	var i: int = _find(inside)
	_check(tag, "un cerchio di raggio %s: chi è dentro prende %s di danno ed è carico a lungo (%s s; quello del Fulmine: %s s)" % [_num(live.radius), _num(live.damage), _num(live.charge_seconds), _num(live.type.state_seconds)], i != -1 and absf(ENEMY_HP - horde._hp[i] - live.damage) <= DAMAGE_TOLERANCE and absf(horde._charge_left[i] - live.charge_seconds) <= SECONDS_TOLERANCE and live.charge_seconds > live.type.state_seconds, "")
	_check(tag, "chi è fuori: niente", is_equal_approx(_hp_at(outside), ENEMY_HP) and horde._status[_find(outside)] == 0, "")
	_check_volumes(tag)


# I carichi (passo N7): quelli di Ball Lightning danno due scariche; Skybolt su un
# carico ridà Focus; Forked Lightning non conta i salti su chi ha già uno stato.
func _test_lightning_charges() -> void:
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var ball: TechniqueData = _live(BALL_LIGHTNING)
	var bolt: TechniqueData = _live(SKYBOLT)
	var back: Array = []
	var hear: Callable = func(amount: float) -> void: back.append(amount)
	horde.focus_returned.connect(hear)
	await _clear_field()
	_place(center, ENEMY_HP)
	await get_tree().process_frame
	_launch(bolt, origin)
	_check("Skybolt", "su chi non è carico non torna Focus, e non carica nessuno", back.is_empty() and horde._status[_find(center)] == 0, str(back))
	await _clear_field()
	_place(center, ENEMY_HP)
	await get_tree().process_frame
	_launch(ball, origin)
	var left: Array = []
	for k: int in 3:
		var before: float = _hp_at(center)
		_launch(bolt, origin)
		left.append(before - _hp_at(center) - bolt.damage > 0.5)
	_check("Ball Lightning", "i due colpi dopo fanno scattare una scarica l'uno, il terzo no", left == [true, true, false], str(left))
	_check("Skybolt", "ridà %s Focus a ogni lancio che prende un carico, meno del suo costo" % _num(SKYBOLT.charged_focus), back.size() == 2 and is_equal_approx(back[0], SKYBOLT.charged_focus), str(back))
	horde.focus_returned.disconnect(hear)
	# La fila del fulmine: con cinque indeboliti in mezzo arriva più lontano.
	var fork: TechniqueData = _live(FORKED_LIGHTNING)
	var reached: Array = []
	for weak: bool in [false, true]:
		await _clear_field()
		var spots: Array[Vector2] = []
		for k: int in fork.chain_jumps + 6:
			spots.append(origin + CHAIN_FIRST + AIM * 1.5 * k)
			var i: int = _place(spots[k], ENEMY_HP)
			if weak and k >= 1 and k <= 5:
				horde._status[i] |= Horde.STATUS_WEAKENED
				horde._weaken_left[i] = 30.0
		await get_tree().process_frame
		_launch(fork, origin)
		reached.append(spots.filter(func(at: Vector2) -> bool: return _hp_at(at) < ENEMY_HP).size())
	_check("Forked Lightning", "i salti su chi ha già uno stato non si contano: %s nemici invece di %s" % [reached[1], reached[0]], reached == [fork.chain_jumps + 1, fork.chain_jumps + 6], str(reached))
	# Flash Step: la prima della raffica fa più male, le altre no.
	var flash: TechniqueData = _live(FLASH_STEP)
	var dealt: Array = []
	for first: bool in [true, false]:
		await _clear_field()
		_place(origin + AIM * 4.0, ENEMY_HP)
		await get_tree().process_frame
		combat._burst_first_pending = first
		_launch(flash, origin)
		dealt.append(ENEMY_HP - _hp_at(origin + AIM * 4.0))
	_check("Flash Step", "prima della raffica fa +%d%%" % roundi(flash.opener_damage * 100.0), absf(dealt[0] - flash.damage * (1.0 + flash.opener_damage)) <= DAMAGE_TOLERANCE and absf(dealt[1] - flash.damage) <= DAMAGE_TOLERANCE, str(dealt))


# Static Pulse: dopo l'anello il mostro resta elettrico, e chi gli passa vicinissimo
# prende la scossa.
func _test_static_field() -> void:
	var tag: String = "Static Pulse"
	var live: TechniqueData = _live(STATIC_PULSE)
	var origin: Vector2 = _caster()
	var near: Vector2 = origin + AIM * live.radius * live.ground_share * 0.7
	var far: Vector2 = origin - AIM * live.radius * 0.95
	await _clear_field()
	_place(near, ENEMY_HP)
	_place(far, ENEMY_HP)
	await get_tree().process_frame
	_launch(live, origin)
	_check(tag, "l'anello prende tutti e due (%s), e non carica" % _num(live.damage), absf(ENEMY_HP - _hp_at(near) - live.damage) <= DAMAGE_TOLERANCE and absf(ENEMY_HP - _hp_at(far) - live.damage) <= DAMAGE_TOLERANCE and horde._status[_find(near)] == 0, "%s, %s" % [_num(ENEMY_HP - _hp_at(near)), _num(ENEMY_HP - _hp_at(far))])
	await _wait(live.duration + 0.3)
	var shock: float = ENEMY_HP - _hp_at(near) - live.damage
	_check(tag, "poi per %s s chi gli sta addosso prende la scossa, chi è più lontano no" % _num(live.duration), shock > live.damage_per_second * (live.duration - 1.0) and shock <= live.damage_per_second * live.duration + DAMAGE_TOLERANCE and absf(ENEMY_HP - _hp_at(far) - live.damage) <= DAMAGE_TOLERANCE, _num(shock))


# Flash Step: il mostro diventa un lampo e colpisce tutto lungo la linea.
func _test_flash_step() -> void:
	var tag: String = "Flash Step"
	var live: TechniqueData = _live(FLASH_STEP)
	await _clear_field()
	var origin: Vector2 = _caster()
	var on_line: Vector2 = origin + AIM * live.attack_range * 0.5
	var off_line: Vector2 = on_line + SIDE * (live.width + 1.0)
	_place(on_line, ENEMY_HP)
	_place(off_line, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	await _wait(WAIT_SHORT)
	_capturing = false
	var hits: Array = _technique_areas(live)
	_check(tag, "una linea dal mostro alla gittata (%s), larga %s, colpisce al lancio" % [_num(live.attack_range), _num(live.width)], hits.size() == 1 and hits[0][0] == TechniqueData.Shape.LINE and absf((hits[0][2] as Vector2).distance_to(origin) - live.attack_range) <= SIZE_TOLERANCE, str(hits.size()))
	_check(tag, "chi è sulla linea: %s di danno e il segno; chi è di lato niente" % _num(live.damage), absf(ENEMY_HP - _hp_at(on_line) - live.damage) <= DAMAGE_TOLERANCE and horde._status[_find(on_line)] == 0 and horde._mark[_find(on_line)] != 0 and is_equal_approx(_hp_at(off_line), ENEMY_HP), "")
	_check(tag, "lampo velocissimo (%s al secondo) e niente altro all'arrivo" % _num(live.dash_speed), live.dash_speed >= 100.0 and _shown.is_empty() and _grounds.is_empty(), "")
	_check_volumes(tag)


# Overclock: un potenziamento della squadra (lo tiene la squadra: provato in
# test_alterations); qui i dati e che il combattimento non colpisce nessuno.
func _test_overclock_data() -> void:
	var tag: String = "Overclock"
	var live: TechniqueData = _live(OVERCLOCK)
	_check(tag, "potenziamento della squadra senza mira, che non cambia statistiche: la prossima mossa parte due volte (%s)" % TechniqueInfo.describe(live), live.effect == TechniqueData.Effect.SQUAD_BOOST and live.shape == TechniqueData.Shape.NO_AIM and live.overclock_count == 1 and live.duration > 0.0 and is_equal_approx(live.boost_multiplier, 1.0) and is_equal_approx(live.recharge_speed, 1.0) and TechniqueInfo.describe(live).contains("la prossima mossa della squadra parte due volte"), "")
	_begin_capture()
	_launch(live, _caster())
	_capturing = false
	_check(tag, "il combattimento non colpisce nessuno", _technique_areas(live).is_empty(), "")


# --- 3. Le alterazioni ------------------------------------------------------

# La Scia dello scatto: lo stato dell'elemento resta lungo il percorso.
func _test_dash_trail(move: TechniqueData, bit: int) -> void:
	var tag: String = "%s, scia" % move.display_name
	var plain: TechniqueData = _live(move)
	var trail: TechniqueData = _live(move, [&"dash_trail"])
	var origin: Vector2 = _caster()
	var late: Vector2 = origin + AIM * plain.attack_range * 0.6
	await _clear_field()
	_begin_capture()
	_launch(plain, origin)
	await _wait(WAIT_SHORT)
	_place(late, ENEMY_HP)
	await _wait(0.5)
	_capturing = false
	_check(tag, "senza: niente resta a terra, chi arriva dopo sulla linea niente", _grounds.is_empty() and horde._status[_find(late)] == 0, "")
	await _clear_field()
	_begin_capture()
	_launch(trail, origin)
	await _wait(WAIT_SHORT)
	_place(late, ENEMY_HP)
	await _wait(0.5)
	_capturing = false
	_check(tag, "con: a terra una striscia dal mostro alla fine della linea, larga %s, per %s s (polvere)" % [_num(plain.width), _num(trail.trail_seconds)], _grounds.size() == 1 and _grounds[0][0] == TechniqueData.Shape.LINE and (_grounds[0][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and absf((_grounds[0][2] as Vector2).distance_to(origin) - plain.attack_range) <= SIZE_TOLERANCE and absf(_grounds[0][3] - plain.width) <= SIZE_TOLERANCE and is_equal_approx(_grounds[0][4], trail.trail_seconds) and _grounds[0][5] == TechniqueData.Vfx.CRACKS, str(_grounds))
	var i: int = _find(late)
	_check(tag, "chi ci arriva dopo prende lo stato (%s), senza danno" % live_state_name(plain), i != -1 and horde._status[i] & bit != 0 and is_equal_approx(horde._hp[i], ENEMY_HP), "")
	_check(tag, "lo scatto è lo stesso (danno %s, una linea)" % _num(plain.damage), _technique_areas(trail).filter(func(h: Array) -> bool: return (h[4] as AttackInfo).damage > 0.0).size() == 1 and is_equal_approx(trail.damage, plain.damage), "")


func live_state_name(move: TechniqueData) -> String:
	return TechniqueInfo.STATE_WORDS.get(move.type.element_state, "?")


# Slipstream col suo Finale: dove arriva, una folata spinge via chi è attorno.
func _test_slipstream_finale() -> void:
	var tag: String = "Slipstream, folata all'arrivo"
	var live: TechniqueData = _live(SLIPSTREAM, [&"slipstream_finale"])
	var origin: Vector2 = _caster()
	var arrival: Vector2 = origin + AIM * live.attack_range
	var travel: float = live.attack_range / live.dash_speed
	var radius: float = live.width * live.end_burst
	var near: Vector2 = arrival + SIDE * (radius * 0.7)
	await _clear_field()
	var i: int = _free(_place(near, ENEMY_HP))
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_check(tag, "al lancio niente all'arrivo (il mostro è in viaggio, %s s)" % _num(travel), _technique_areas(live).size() == 1 and _knock_of(near) == Vector2.ZERO, "")
	await _wait(travel + WAIT_SHORT * 0.5)
	_capturing = false
	var bursts: Array = _technique_areas(live).filter(func(h: Array) -> bool: return h[0] == TechniqueData.Shape.CIRCLE)
	var ok: bool = bursts.size() == 1 and (bursts[0][1] as Vector2).distance_to(arrival) <= SIZE_TOLERANCE and absf(bursts[0][3] - radius) <= SIZE_TOLERANCE
	if ok:
		var attack: AttackInfo = bursts[0][4]
		ok = attack.damage == 0.0 and not attack.leaves_mark and not attack.can_react and is_equal_approx(attack.knockback, live.end_burst_push)
	_check(tag, "all'arrivo un cerchio di raggio %s (%s volte la larghezza) che spinge di %s, senza danno né segno" % [_num(radius), _num(live.end_burst), _num(live.end_burst_push)], ok, str(bursts.size()))
	i = _find_near(near, live.end_burst_push + 0.5)
	_check(tag, "chi era lì vicino è spinto via dall'arrivo senza danno né stato", i != -1 and horde._pos[i].distance_to(arrival) > near.distance_to(arrival) + 0.05 and horde._status[i] == 0 and is_equal_approx(horde._hp[i], ENEMY_HP), "")
	_check(tag, "si vede l'onda all'arrivo", _shown.size() == 1 and (_shown[0][1] as Vector2).distance_to(arrival) <= SIZE_TOLERANCE, str(_shown.size()))


# Flash Step col suo Finale: dove riappare scarica un piccolo anello.
func _test_flash_step_finale() -> void:
	var tag: String = "Flash Step, anello all'arrivo"
	var plain: TechniqueData = _live(FLASH_STEP)
	var live: TechniqueData = _live(FLASH_STEP, [&"flash_step_finale"])
	var origin: Vector2 = _caster()
	var arrival: Vector2 = origin + AIM * live.attack_range
	var radius: float = live.width * live.end_burst
	var near: Vector2 = arrival + SIDE * (radius * 0.7)
	await _clear_field()
	_place(near, ENEMY_HP)
	await get_tree().process_frame
	_launch(plain, origin)
	await _wait(WAIT_SHORT)
	_check(tag, "senza: chi è accanto all'arrivo, fuori dalla linea, niente", is_equal_approx(_hp_at(near), ENEMY_HP), "")
	await _clear_field()
	_place(near, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	await _wait(WAIT_SHORT)
	_capturing = false
	var damage: float = live.damage * live.end_burst_damage
	_check(tag, "con: un anello di raggio %s all'arrivo, %s di danno (%s volte), senza stato, e non fa reagire" % [_num(radius), _num(damage), _num(live.end_burst_damage)], absf(ENEMY_HP - _hp_at(near) - damage) <= DAMAGE_TOLERANCE and horde._status[_find(near)] == 0 and _technique_areas(live).filter(func(h: Array) -> bool: return h[0] == TechniqueData.Shape.CIRCLE and not (h[4] as AttackInfo).can_react).size() == 1, "")
	_check(tag, "lo scatto è lo stesso (danno %s)" % _num(plain.damage), is_equal_approx(live.damage, plain.damage) and is_equal_approx(live.dash_speed, plain.dash_speed), "")


# Wind Shear col suo Finale: in fondo alla linea una folata che confonde. Con
# la Forma a ventaglio, una in fondo a ognuna delle tre linee.
func _test_wind_shear_finale() -> void:
	var tag: String = "Wind Shear, folata in fondo"
	var live: TechniqueData = _live(WIND_SHEAR, [&"wind_shear_finale"])
	var origin: Vector2 = _caster()
	var end: Vector2 = origin + AIM * live.attack_range
	var radius: float = live.width * live.end_burst
	var near: Vector2 = end + SIDE * (radius * 0.7)
	await _clear_field()
	_place(near, ENEMY_HP)
	await get_tree().process_frame
	_launch(_live(WIND_SHEAR), origin)
	_check(tag, "senza: chi è accanto al fondo, fuori dalla linea sottile, niente", horde._status[_find(near)] == 0, "")
	await _clear_field()
	_place(near, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_capturing = false
	var gusts: Array = _technique_areas(live).filter(func(h: Array) -> bool: return h[0] == TechniqueData.Shape.CIRCLE)
	_check(tag, "con: un cerchio di raggio %s in fondo, senza danno né segno" % _num(radius), gusts.size() == 1 and (gusts[0][1] as Vector2).distance_to(end) <= SIZE_TOLERANCE and absf(gusts[0][3] - radius) <= SIZE_TOLERANCE and (gusts[0][4] as AttackInfo).damage == 0.0 and not (gusts[0][4] as AttackInfo).leaves_mark, str(gusts.size()))
	var i: int = _find(near)
	_check(tag, "chi è lì è confuso, senza danno", i != -1 and horde._status[i] & Horde.STATUS_CONFUSED != 0 and is_equal_approx(horde._hp[i], ENEMY_HP), "")
	# Con il ventaglio: tre linee, tre folate.
	var fan: TechniqueData = _live(WIND_SHEAR, [&"long_line_shape", &"wind_shear_finale"])
	await _clear_field()
	_begin_capture()
	_launch(fan, origin)
	_capturing = false
	var lines: Array = _technique_areas(fan).filter(func(h: Array) -> bool: return h[0] == TechniqueData.Shape.LINE)
	gusts = _technique_areas(fan).filter(func(h: Array) -> bool: return h[0] == TechniqueData.Shape.CIRCLE)
	var ok: bool = lines.size() == 3 and gusts.size() == 3
	for k: int in mini(lines.size(), gusts.size()):
		ok = ok and (gusts[k][1] as Vector2).distance_to(lines[k][2]) <= SIZE_TOLERANCE
	_check(tag, "col ventaglio: tre linee (lunghe %s) e una folata in fondo a ognuna" % _num(fan.attack_range), ok, "%d linee, %d folate" % [lines.size(), gusts.size()])


# La Forma della linea lunga (tre linee a ventaglio), qui per Feather Dart.
func _test_fan(move: TechniqueData) -> void:
	var tag: String = "%s, tre linee a ventaglio" % move.display_name
	var fan: TechniqueData = _live(move, [&"long_line_shape"])
	var origin: Vector2 = _caster()
	await _clear_field()
	_begin_capture()
	_launch(fan, origin)
	_capturing = false
	var lines: Array = _technique_areas(fan)
	var ok: bool = lines.size() == 3
	for k: int in lines.size():
		ok = ok and lines[k][0] == TechniqueData.Shape.LINE and absf((lines[k][2] as Vector2).distance_to(origin) - move.attack_range * 0.7) <= SIZE_TOLERANCE and is_equal_approx((lines[k][4] as AttackInfo).damage, move.damage)
	_check(tag, "tre linee lunghe %s (0,7 volte), stesso danno (%s)" % [_num(move.attack_range * 0.7), _num(move.damage)], ok, str(lines.size()))


# Feather Dart: trapassa la fila, e dopo un po' rifà la stessa strada al contrario.
func _test_feather_back() -> void:
	var tag: String = "Feather Dart"
	var live: TechniqueData = _live(FEATHER_DART)
	var origin: Vector2 = _caster()
	var near: Vector2 = origin + AIM * live.attack_range * 0.3
	var far: Vector2 = origin + AIM * live.attack_range * 0.8
	await _clear_field()
	_place(near, ENEMY_HP)
	_place(far, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_check(tag, "all'andata prende tutti e due (%s), e lascia solo il segno" % _num(live.damage), absf(ENEMY_HP - _hp_at(near) - live.damage) <= DAMAGE_TOLERANCE and absf(ENEMY_HP - _hp_at(far) - live.damage) <= DAMAGE_TOLERANCE and horde._status[_find(near)] == 0, "")
	await _wait(live.return_seconds * 0.8)
	_check(tag, "prima di %s s niente" % _num(live.return_seconds), absf(ENEMY_HP - _hp_at(near) - live.damage) <= DAMAGE_TOLERANCE, "")
	await _wait(live.return_seconds * 0.2 + 0.2)
	_capturing = false
	var both: float = live.damage * (1.0 + live.return_share)
	_check(tag, "poi torna e li riprende (%s in tutto)" % _num(both), absf(ENEMY_HP - _hp_at(near) - both) <= DAMAGE_TOLERANCE and absf(ENEMY_HP - _hp_at(far) - both) <= DAMAGE_TOLERANCE, _num(ENEMY_HP - _hp_at(near)))
	var lines: Array = _technique_areas(live)
	_check(tag, "sulla stessa strada, al contrario, senza fare da secondo lancio", lines.size() == 2 and (lines[1][1] as Vector2).distance_to(lines[0][2]) <= SIZE_TOLERANCE and (lines[1][2] as Vector2).distance_to(lines[0][1]) <= SIZE_TOLERANCE and not (lines[1][4] as AttackInfo).can_react, str(lines.size()))


# Sirocco col suo Stato più forte: il confuso dura il doppio.
func _test_sirocco_stronger() -> void:
	var tag: String = "Sirocco, confuso doppio"
	var live: TechniqueData = _live(SIROCCO, [&"sirocco_stronger"])
	var origin: Vector2 = _caster()
	var inside: Vector2 = origin + AIM * SIROCCO.attack_range * 0.6
	await _clear_field()
	_place(inside, ENEMY_HP)
	await get_tree().process_frame
	_launch(live, origin)
	var i: int = _find(inside)
	_check(tag, "confuso %s s (il doppio di %s), stesso danno (%s)" % [_num(SIROCCO.confuse_seconds * 2.0), _num(SIROCCO.confuse_seconds), _num(SIROCCO.damage)], i != -1 and absf(horde._confuse_left[i] - SIROCCO.confuse_seconds * 2.0) <= SECONDS_TOLERANCE and absf(ENEMY_HP - horde._hp[i] - SIROCCO.damage) <= DAMAGE_TOLERANCE, "")


# Headwind con la sua Forma: spinge di lato verso l'asse del cono, e li ammucchia lì.
func _test_headwind_axis() -> void:
	var tag: String = "Headwind, spinge di lato"
	var plain: TechniqueData = _live(HEADWIND)
	var live: TechniqueData = _live(HEADWIND, [&"headwind_shape"])
	var origin: Vector2 = _caster()
	var off: Vector2 = AIM * HEADWIND.attack_range * 0.6 + SIDE * 1.2
	var on_axis: Vector2 = AIM * HEADWIND.attack_range * 0.3
	await _clear_field()
	var i: int = _free(_place(origin + off, ENEMY_HP))
	var j: int = _free(_place(origin + on_axis, ENEMY_HP))
	await get_tree().process_frame
	_launch(plain, origin)
	i = _find(origin + off)
	_check(tag, "senza: nessuna spinta, resta nel vento", i != -1 and horde._knock[i] == Vector2.ZERO, str(horde._knock[i]) if i != -1 else "")
	await _clear_field()
	i = _free(_place(origin + off, ENEMY_HP))
	j = _free(_place(origin + on_axis, ENEMY_HP))
	await get_tree().process_frame
	_launch(live, origin)
	i = _find(origin + off)
	j = _find(origin + on_axis)
	_check(tag, "con: chi è di lato è spinto verso l'asse, fin sopra l'asse (%s), non oltre" % _num(1.2), i != -1 and horde._knock[i].distance_to(-SIDE * 1.2) <= SIZE_TOLERANCE, str(horde._knock[i]) if i != -1 else "")
	_check(tag, "chi è già sull'asse resta lì", j != -1 and horde._knock[j].length() <= SIZE_TOLERANCE, "")
	await _wait(0.6)
	i = _find_near(origin + off - SIDE * 1.2, 0.1)
	_check(tag, "dopo la spinta è sull'asse", i != -1, "")


# La Forma del cono (diventa un cerchio attorno al mostro), qui per Wing Buffet.
func _test_cone_ring(move: TechniqueData) -> void:
	var tag: String = "%s, cerchio attorno a sé" % move.display_name
	var ring: TechniqueData = _live(move, [&"cone_shape"])
	var origin: Vector2 = _caster()
	var behind: Vector2 = origin - AIM * move.attack_range * 0.4
	await _clear_field()
	var i: int = _free(_place(behind, ENEMY_HP))
	await get_tree().process_frame
	_begin_capture()
	_launch(ring, origin)
	_capturing = false
	var hits: Array = _technique_areas(ring)
	_check(tag, "un cerchio attorno al mostro di raggio %s (0,6 volte la gittata), stesso danno" % _num(move.attack_range * 0.6), hits.size() == 1 and hits[0][0] == TechniqueData.Shape.CIRCLE and (hits[0][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and absf(hits[0][3] - move.attack_range * 0.6) <= SIZE_TOLERANCE and is_equal_approx((hits[0][4] as AttackInfo).damage, move.damage), str(hits.size()))
	i = _find(behind)
	_check(tag, "prende chi è dietro e lo spinge via dal mostro", i != -1 and is_equal_approx(horde._hp[i], ENEMY_HP - move.damage) and horde._knock[i].dot(behind - origin) > 0.0, "")


# Wing Buffet col suo Scambio: spinge il doppio, ventaglio largo la metà.
func _test_wing_buffet_trade() -> void:
	var tag: String = "Wing Buffet, Scambio"
	var live: TechniqueData = _live(WING_BUFFET, [&"wing_buffet_trade"])
	var origin: Vector2 = _caster()
	var rel: Vector2 = AIM * WING_BUFFET.attack_range * 0.5
	await _clear_field()
	var i: int = _free(_place(origin + rel, ENEMY_HP))
	await get_tree().process_frame
	_launch(live, origin)
	i = _find(origin + rel)
	_check(tag, "spinge il doppio (%s), ventaglio largo la metà (%s°)" % [_num(WING_BUFFET.knockback_distance * 2.0), _num(live.angle_degrees)], i != -1 and horde._knock[i].distance_to(rel.normalized() * WING_BUFFET.knockback_distance * 2.0 * horde._kind_knockback[horde._type[i]]) <= SIZE_TOLERANCE and is_equal_approx(horde._hp[i], ENEMY_HP) and is_equal_approx(live.angle_degrees, WING_BUFFET.angle_degrees * 0.5), "")


# Downdraft col suo Scambio: colpisce un attimo dopo, col doppio del danno.
func _test_downdraft_trade() -> void:
	var tag: String = "Downdraft, Scambio"
	var live: TechniqueData = _live(DOWNDRAFT, [&"downdraft_trade"])
	var origin: Vector2 = _caster()
	var target: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	_place(target, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_check(tag, "al lancio niente", _technique_areas(live).is_empty() and is_equal_approx(_hp_at(target), ENEMY_HP), "")
	await _wait(live.fuse_seconds * 0.6)
	_check(tag, "a metà attesa ancora niente", is_equal_approx(_hp_at(target), ENEMY_HP), "")
	await _wait(live.fuse_seconds * 0.4 + WAIT_SHORT)
	_capturing = false
	_check(tag, "dopo %s s il colpo, col doppio del danno (%s)" % [_num(live.fuse_seconds), _num(DOWNDRAFT.damage * 2.0)], absf(ENEMY_HP - _hp_at(target) - DOWNDRAFT.damage * 2.0) <= DAMAGE_TOLERANCE and _technique_areas(live).size() == 1, "")
	_check(tag, "mentre aspetta si vede un piccolo vortice (non una miccia di fuoco), poi il colpo", _volumes.has(attack_effects.config.vortex_volume) and not _volumes.has(attack_effects.config.flames_volume) and _shown.size() == 1, _volume_names())


# Downdraft con la Forma del colpo singolo forte: anche un secondo nemico,
# metà danno. Col Finale: segnata "se uccide, ricarica a metà".
func _test_downdraft_second() -> void:
	var tag: String = "Downdraft, anche un secondo nemico"
	var live: TechniqueData = _live(DOWNDRAFT, [&"single_strike_shape"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var target: Vector2 = center + SIDE * 0.3
	var next: Vector2 = center - SIDE * 0.9
	await _clear_field()
	_place(target, ENEMY_HP)
	_place(next, ENEMY_HP)
	await get_tree().process_frame
	_launch(live, origin)
	_check(tag, "il più vicino prende %s, il secondo metà (%s)" % [_num(DOWNDRAFT.damage), _num(DOWNDRAFT.damage * 0.5)], absf(ENEMY_HP - _hp_at(target) - DOWNDRAFT.damage) <= DAMAGE_TOLERANCE and absf(ENEMY_HP - _hp_at(next) - DOWNDRAFT.damage * 0.5) <= DAMAGE_TOLERANCE, "")
	var finale: TechniqueData = _live(DOWNDRAFT, [&"single_strike_finale"])
	_check("Downdraft, se uccide ricarica a metà", "segnata sulla mossa (ricarica x0.5 se uccide), niente altro cambia (la squadra la dimezza come per Chomp e Flurry)", is_equal_approx(finale.kill_recharge, 0.5) and is_equal_approx(finale.damage, DOWNDRAFT.damage) and TechniqueInfo.describe(finale).contains("se uccide"), TechniqueInfo.describe(finale))


# Il Finale del risucchio (Dust Devil): alla fine scoppia e ferisce chi è al
# centro (lo stesso codice del passo M24 per Grapple: pull_burst).
func _test_dust_devil_finale() -> void:
	var tag: String = "Dust Devil, scoppio al centro"
	var live: TechniqueData = _live(DUST_DEVIL, [&"pull_finale"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var radius: float = live.pull_burst_radius
	var damage: float = live.damage * live.pull_burst
	var middle: Vector2 = center + SIDE * radius * 0.5
	var edge: Vector2 = center + SIDE * (radius + 0.8)
	await _clear_field()
	_place(middle, ENEMY_HP)
	_place(edge, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	await _wait(live.duration * 0.7)
	_check(tag, "prima della fine nessuno scoppio", _technique_areas(live).all(func(h: Array) -> bool: return (h[4] as AttackInfo).damage <= live.damage), "")
	await _wait(live.duration * 0.3 + WAIT_SHORT)
	_capturing = false
	var bursts: Array = _technique_areas(live).filter(func(h: Array) -> bool: return (h[4] as AttackInfo).damage > live.damage + DAMAGE_TOLERANCE)
	_check(tag, "alla fine un cerchio di raggio %s al centro, %s di danno, senza reazioni" % [_num(radius), _num(damage)], bursts.size() == 1 and (bursts[0][1] as Vector2).distance_to(center) <= SIZE_TOLERANCE and absf(bursts[0][3] - radius) <= SIZE_TOLERANCE and is_equal_approx((bursts[0][4] as AttackInfo).damage, damage) and not (bursts[0][4] as AttackInfo).can_react, str(bursts.size()))
	_check(tag, "chi è al centro lo prende (%s in più), chi è appena fuori dal centro no" % _num(damage), absf(_hp_at(edge) - _hp_at(middle) - damage) <= DAMAGE_TOLERANCE, "%s, %s" % [_num(ENEMY_HP - _hp_at(middle)), _num(ENEMY_HP - _hp_at(edge))])
	_check(tag, "si vede l'onda", _shown.size() == 1 and (_shown[0][1] as Vector2).distance_to(center) <= SIZE_TOLERANCE, str(_shown.size()))


# Dust Devil col suo Stato più forte: chi esce dal mulinello resta confuso.
func _test_dust_devil_stronger() -> void:
	var tag: String = "Dust Devil, confonde"
	var live: TechniqueData = _live(DUST_DEVIL, [&"dust_devil_stronger"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var inside: Vector2 = center + SIDE * live.radius * 0.5
	await _clear_field()
	_place(inside, ENEMY_HP)
	await get_tree().process_frame
	_launch(live, origin)
	await _wait(live.duration + WAIT_SHORT)
	var i: int = _find(inside)
	var expected: float = live.type.state_seconds
	_check(tag, "finito il mulinello resta confuso circa %s s" % _num(expected), i != -1 and horde._confuse_left[i] > expected - 0.5 and horde._confuse_left[i] <= expected, "confuso %s" % (_num(horde._confuse_left[i]) if i != -1 else "?"))
	_check(tag, "stesso danno e stesso mulinello", is_equal_approx(live.damage, DUST_DEVIL.damage) and is_equal_approx(live.radius, DUST_DEVIL.radius) and is_equal_approx(live.duration, DUST_DEVIL.duration), "")


# La Forma del colpo su un punto: tre colpi più piccoli a triangolo.
func _test_triangle(move: TechniqueData) -> void:
	var tag: String = "%s, tre colpi a triangolo" % move.display_name
	var split: TechniqueData = _live(move, [&"point_strike_shape"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	var points: PackedVector2Array = split.strike_points(origin, center, split.radius)
	for point: Vector2 in points:
		_place(point, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(split, origin)
	_capturing = false
	var hits: Array = _technique_areas(split)
	var ok: bool = hits.size() == 3
	for k: int in hits.size():
		ok = ok and hits[k][0] == TechniqueData.Shape.CIRCLE and absf(hits[k][3] - move.radius * 0.6) <= SIZE_TOLERANCE and (hits[k][1] as Vector2).distance_to(points[k]) <= SIZE_TOLERANCE
	_check(tag, "tre cerchi di raggio %s attorno al punto mirato" % _num(move.radius * 0.6), ok and points[0].x > center.x, str(hits.size()))
	var each: bool = true
	for point: Vector2 in points:
		var i: int = _find(point)
		each = each and i != -1 and absf(ENEMY_HP - horde._hp[i] - move.damage) <= DAMAGE_TOLERANCE and (horde._status[i] & Horde.STATUS_CHARGED != 0) == move.leaves_element_state and horde._mark[i] != 0
	_check(tag, "ogni punta prende lo stesso danno (%s) e il segno" % _num(move.damage), each, "")


# Ball Lightning col suo Scambio: area doppia, niente danno, carica e basta.
func _test_ball_trade() -> void:
	var tag: String = "Ball Lightning, Scambio"
	var live: TechniqueData = _live(BALL_LIGHTNING, [&"ball_lightning_trade"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var wide: Vector2 = center + SIDE * BALL_LIGHTNING.radius * 1.7
	await _clear_field()
	_place(wide, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_capturing = false
	var hits: Array = _technique_areas(live)
	_check(tag, "un cerchio di raggio %s (il doppio), danno 0" % _num(BALL_LIGHTNING.radius * 2.0), hits.size() == 1 and absf(hits[0][3] - BALL_LIGHTNING.radius * 2.0) <= SIZE_TOLERANCE and (hits[0][4] as AttackInfo).damage == 0.0, str(hits.size()))
	var i: int = _find(wide)
	_check(tag, "chi era fuori dalla sfera normale è carico (%s s), senza danno" % _num(BALL_LIGHTNING.charge_seconds), i != -1 and is_equal_approx(horde._hp[i], ENEMY_HP) and absf(horde._charge_left[i] - BALL_LIGHTNING.charge_seconds) <= SECONDS_TOLERANCE, "")


# Static Pulse con la Forma dell'onda: parte dal domatore (la squadra mette lì
# il centro, come per Tremor e Ripple: test_alterations).
func _test_static_pulse_from_tamer() -> void:
	var tag: String = "Static Pulse, parte dal domatore"
	var live: TechniqueData = _live(STATIC_PULSE, [&"ring_shape"])
	_check(tag, "senza mira come prima, stesso raggio e danno; segnata \"parte dal domatore\"", live.from_tamer and not _live(STATIC_PULSE).from_tamer and live.shape == TechniqueData.Shape.NO_AIM and is_equal_approx(live.radius, STATIC_PULSE.radius) and TechniqueInfo.describe(live).contains("parte dal domatore"), TechniqueInfo.describe(live))
	await _clear_field()
	var at_tamer: Vector2 = _tamer()
	var by_tamer: Vector2 = at_tamer + Vector2(0.0, -live.radius * 0.5)
	_place(by_tamer, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, _caster())
	_capturing = false
	var hits: Array = _technique_areas(live)
	_check(tag, "il cerchio è attorno al domatore e prende chi gli sta vicino", hits.size() == 1 and (hits[0][1] as Vector2).distance_to(at_tamer) <= SIZE_TOLERANCE and absf(ENEMY_HP - _hp_at(by_tamer) - live.damage) <= DAMAGE_TOLERANCE, str(hits.size()))


# Forked Lightning con la Forma della catena: al primo salto si divide in due.
# I nemici: il primo, due ai suoi lati (vicino e meno vicino) e uno oltre ognuno.
func _test_chain_split() -> void:
	var tag: String = "Forked Lightning, due catene"
	var plain: TechniqueData = _live(FORKED_LIGHTNING)
	var split: TechniqueData = _live(FORKED_LIGHTNING, [&"chain_shape"])
	var origin: Vector2 = _caster()
	var first: Vector2 = origin + CHAIN_FIRST
	var spots: Array = [first, first + AIM * 2.0, first + AIM * 4.5, first - AIM * 2.5, first - AIM * 5.0]
	await _clear_field()
	for p: Vector2 in spots:
		_place(p, ENEMY_HP)
	await get_tree().process_frame
	_launch(plain, origin)
	var hit: Array = spots.map(func(p: Vector2) -> bool: return _hp_at(p) < ENEMY_HP)
	_check(tag, "senza: una catena sola, da una parte (%s)" % str(hit), hit == [true, true, true, false, false], "")
	await _clear_field()
	for p: Vector2 in spots:
		_place(p, ENEMY_HP)
	await get_tree().process_frame
	_launch(split, origin)
	hit = spots.map(func(p: Vector2) -> bool: return absf(ENEMY_HP - _hp_at(p) - plain.damage) <= DAMAGE_TOLERANCE)
	_check(tag, "con: due catene dal primo, una per parte, tutti presi una volta con lo stesso danno (%s)" % str(hit), hit.all(func(h: bool) -> bool: return h), "")


# Forked Lightning con la sua Forma: salta al nemico più lontano entro la portata.
func _test_chain_farthest() -> void:
	var tag: String = "Forked Lightning, salta al più lontano"
	var plain: TechniqueData = _live(FORKED_LIGHTNING)
	var far: TechniqueData = _live(FORKED_LIGHTNING, [&"forked_lightning_shape"])
	var origin: Vector2 = _caster()
	var first: Vector2 = origin + CHAIN_FIRST
	var near: Vector2 = first + SIDE * 2.0
	var distant: Vector2 = first + AIM * plain.chain_range * 0.9
	await _clear_field()
	for p: Vector2 in [first, near, distant]:
		_place(p, ENEMY_HP)
	await get_tree().process_frame
	_launch(plain, origin)
	_check(tag, "senza: salta al vicino, il lontano (fuori dalla portata dal vicino) no", _hp_at(near) < ENEMY_HP and is_equal_approx(_hp_at(distant), ENEMY_HP), "")
	await _clear_field()
	for p: Vector2 in [first, near, distant]:
		_place(p, ENEMY_HP)
	await get_tree().process_frame
	_launch(far, origin)
	_check(tag, "con: salta al lontano (%s dal primo); dal lontano il vicino è fuori portata" % _num(plain.chain_range * 0.9), absf(ENEMY_HP - _hp_at(distant) - plain.damage) <= DAMAGE_TOLERANCE and is_equal_approx(_hp_at(near), ENEMY_HP), "")


# Thunderhead con la Forma della pioggia: i fulmini cadono attorno al domatore.
func _test_thunderhead_follows() -> void:
	var tag: String = "Thunderhead, segue il domatore"
	var plain: TechniqueData = _live(THUNDERHEAD)
	var follow: TechniqueData = _live(THUNDERHEAD, [&"rain_shape"])
	await _clear_field()
	_begin_capture()
	_launch(plain, _caster())
	_capturing = false
	_check(tag, "senza: i fulmini cadono attorno al mostro", not _bolts.is_empty() and (_bolts[0][2] as Vector2).distance_to(_caster()) <= SIZE_TOLERANCE, str(_bolts.size()))
	await _clear_field()
	_begin_capture()
	_launch(follow, _caster())
	_capturing = false
	_check(tag, "con: attorno al domatore", not _bolts.is_empty() and (_bolts[0][2] as Vector2).distance_to(_tamer()) <= SIZE_TOLERANCE, str(_bolts.size()))


# Thunderhead con la sua Forma: i fulmini cadono sui nemici carichi.
func _test_thunderhead_seeks() -> void:
	var tag: String = "Thunderhead, sui carichi"
	var live: TechniqueData = _live(THUNDERHEAD, [&"thunderhead_shape"])
	var origin: Vector2 = _caster()
	var charged_at: Vector2 = origin + AIM * live.radius * 0.6
	var other_at: Vector2 = origin - AIM * live.radius * 0.6
	await _clear_field()
	var c: int = _place(charged_at, ENEMY_HP)
	_place(other_at, ENEMY_HP)
	horde._charge_left[c] = 30.0
	horde._charge_count[c] = 100
	horde._status[c] |= Horde.STATUS_CHARGED
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	await _wait(live.duration * 0.4)
	_capturing = false
	_check(tag, "ogni fulmine (%d) cade sul carico, mai sull'altro" % _seeks.size(), _seeks.size() >= 3 and _seeks.all(func(s: Array) -> bool: return s[1] and (s[0] as Vector2).distance_to(charged_at) <= SIZE_TOLERANCE) and is_equal_approx(_hp_at(other_at), ENEMY_HP), "")
	_check(tag, "e lì si vede, come gli altri fulmini", _bolts.size() == _seeks.size() and _shown.size() >= _seeks.size(), "%d, %d" % [_bolts.size(), _shown.size()])
	await _clear_field()
	_place(other_at, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_capturing = false
	_check(tag, "senza carichi nel cerchio cade come sempre (sul nemico vicino al punto scelto)", _seeks.size() == 1 and not _seeks[0][1] and (_seeks[0][0] as Vector2).distance_to(other_at) <= SIZE_TOLERANCE and _hp_at(other_at) < ENEMY_HP, str(_seeks))


# --- 4. Le barriere -----------------------------------------------------------

# Un muro di prova (come quelli di Rampart) da center, lungo direction per
# half_length da ogni parte, dato all'orda come fa il combattimento.
func _wall(center: Vector2, direction: Vector2, half_length: float) -> void:
	var info: BarrierInfo = BarrierInfo.new()
	info.id = 9000
	info.center = center
	info.direction = direction.normalized()
	info.half_length = half_length
	info.thickness = WALL_THICKNESS
	info.life = 100000.0
	info.seconds = 100.0
	horde.on_barriers_changed([info] as Array[BarrierInfo])


func _no_walls() -> void:
	horde.on_barriers_changed([] as Array[BarrierInfo])


# Le spinte e il risucchio di queste mosse si fermano contro un muro (la
# barriera del passo M23: ferma i corpi dei nemici, non i colpi).
func _test_barriers() -> void:
	var tag: String = "Barriere"
	var origin: Vector2 = _caster()
	var stop: float = WALL_THICKNESS * 0.5 + ENEMY_RADIUS
	# Headwind con la sua Forma: il muro sta fra il nemico e l'asse del cono.
	var axis: TechniqueData = _live(HEADWIND, [&"headwind_shape"])
	var off: Vector2 = origin + AIM * HEADWIND.attack_range * 0.6 + SIDE * 1.2
	var wall_y: float = 0.3
	await _clear_field()
	var i: int = _free(_place(off, ENEMY_HP))
	_wall(origin + AIM * HEADWIND.attack_range * 0.6 + SIDE * wall_y, AIM, 3.0)
	await get_tree().process_frame
	_launch(axis, origin)
	await _wait(0.6)
	var across: float = (horde._pos[i] - origin).dot(SIDE)
	_check(tag, "Headwind spinge verso l'asse: si ferma contro il muro (a %s dall'asse, contatto %s), non arriva all'asse; il colpo passa il muro" % [_num(across), _num(wall_y + stop)], absf(across - wall_y - stop) <= CONTACT_TOLERANCE and horde._mark[i] != 0, "")
	# Wing Buffet: spinto lontano dal mostro, contro un muro di traverso.
	var buffet: TechniqueData = _live(WING_BUFFET)
	var start: Vector2 = origin + AIM * 2.0
	var wall_x: float = 3.2
	await _clear_field()
	i = _free(_place(start, ENEMY_HP))
	_wall(origin + AIM * wall_x, SIDE, 3.0)
	await get_tree().process_frame
	_launch(buffet, origin)
	await _wait(0.6)
	var along: float = (horde._pos[i] - origin).dot(AIM)
	_check(tag, "Wing Buffet spinge lontano: si ferma contro il muro (a %s dal mostro, contatto %s)" % [_num(along), _num(wall_x - stop)], absf(along - wall_x + stop) <= CONTACT_TOLERANCE, "")
	# Slipstream col suo Finale: la folata all'arrivo spinge contro un muro.
	var gust: TechniqueData = _live(SLIPSTREAM, [&"slipstream_finale"])
	var arrival: Vector2 = origin + AIM * gust.attack_range
	await _clear_field()
	i = _free(_place(arrival + SIDE * 1.0, ENEMY_HP))
	_wall(arrival + SIDE * 1.6, AIM, 3.0)
	await get_tree().process_frame
	_launch(gust, origin)
	await _wait(0.8)
	var away: float = (horde._pos[i] - arrival).dot(SIDE)
	_check(tag, "Slipstream, la folata all'arrivo: si ferma contro il muro (a %s dall'arrivo, contatto %s)" % [_num(away), _num(1.6 - stop)], absf(away - 1.6 + stop) <= CONTACT_TOLERANCE, "")
	# Dust Devil: il mulinello tira verso il centro, il muro in mezzo lo ferma.
	var devil: TechniqueData = _live(DUST_DEVIL)
	var center: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	i = _free(_place(center + SIDE * devil.radius * 0.7, ENEMY_HP))
	_wall(center + SIDE * 1.0, AIM, 3.0)
	await get_tree().process_frame
	_launch(devil, origin)
	await _wait(devil.duration * 0.7)
	var from_center: float = (horde._pos[i] - center).dot(SIDE)
	_check(tag, "Dust Devil, il risucchio: si ferma contro il muro (a %s dal centro, contatto %s), non arriva al centro; il colpo passa" % [_num(from_center), _num(1.0 + stop)], absf(from_center - 1.0 - stop) <= CONTACT_TOLERANCE and horde._hp[i] < ENEMY_HP, "")
	_no_walls()
	await _wait(devil.duration * 0.3 + WAIT_SHORT)


# Le alterazioni che sono solo numeri sulle mosse di Aria e Fulmine (le
# provano nella squadra test_alterations): qui che cambino solo quello.
func _test_numbers_only() -> void:
	var second: TechniqueData = _live(SECOND_WIND, [&"boost_shape"])
	_check("Second Wind, Forma del potenziamento", "vale già per tutti: dura il doppio (%s s), stessa spinta" % _num(SECOND_WIND.duration * 2.0), is_equal_approx(second.duration, SECOND_WIND.duration * 2.0) and is_equal_approx(second.boost_multiplier, SECOND_WIND.boost_multiplier), "")
	var quick: TechniqueData = _live(QUICK_CHARGE, [&"quick_charge_shape"])
	_check("Quick Charge, sua Forma", "solo per chi la lancia, ricariche il doppio più veloci (x%s)" % _num(quick.recharge_speed), quick.boost_self_only and is_equal_approx(quick.recharge_speed, 1.0 + (QUICK_CHARGE.recharge_speed - 1.0) * 2.0) and is_equal_approx(quick.duration, QUICK_CHARGE.duration) and TechniqueInfo.describe(quick).contains("solo lui"), TechniqueInfo.describe(quick))
	var over: TechniqueData = _live(OVERCLOCK, [&"overclock_trade"])
	_check("Overclock, Scambio", "due tecniche, ricarica doppia (%s s)" % _num(over.cooldown), over.overclock_count == 2 and is_equal_approx(over.cooldown, OVERCLOCK.cooldown * 2.0), "")
	var shaped: TechniqueData = _live(OVERCLOCK, [&"boost_shape"])
	_check("Overclock, Forma del potenziamento", "resta armato il doppio (%s s)" % _num(shaped.duration), is_equal_approx(shaped.duration, OVERCLOCK.duration * 2.0) and shaped.overclock_count == 1, "")
	var sky: TechniqueData = _live(SKYBOLT, [&"skybolt_finale"])
	_check("Skybolt, Finale", "segnata \"se prende un carico, si ricarica subito\" (la squadra: test_alterations)", sky.charged_recharge and TechniqueInfo.describe(sky).contains("si ricarica subito") and is_equal_approx(sky.damage, SKYBOLT.damage), TechniqueInfo.describe(sky))
	var needles: TechniqueData = _live(NEEDLESTORM, [&"single_strike_shape", &"single_strike_finale"])
	_check("Needlestorm, Forma e Finale del colpo singolo forte", "un secondo ago a metà e la ricarica a metà se uccide (la squadra: test_alterations)", is_equal_approx(needles.second_target, 0.5) and is_equal_approx(needles.kill_recharge, 0.5) and needles.hits == NEEDLESTORM.hits, "")
	var feather: TechniqueData = _live(FEATHER_DART, [&"feather_dart_trade"])
	_check("Feather Dart, Scambio", "larga il doppio (%s), torna dopo il doppio del tempo (%s s)" % [_num(feather.width), _num(feather.return_seconds)], is_equal_approx(feather.width, FEATHER_DART.width * 2.0) and is_equal_approx(feather.return_seconds, FEATHER_DART.return_seconds * 2.0), "")


# --- Le pose --------------------------------------------------------------------

func _run_pose(k: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var pose: Array = POSES[k]
	var ids: Array[StringName] = []
	for id: StringName in pose[1]:
		ids.append(id)
	var live: TechniqueData = _live(pose[0], ids)
	combat.on_techniques_ready([live] as Array[TechniqueData], [COLIBRI] as Array[MonsterData], PackedInt32Array([0]))
	_label.text = "%d. %s %s\n%s" % [k + 1, live.display_name, str(pose[1]), TechniqueInfo.describe(live)]
	var origin: Vector2 = _caster()
	var spots: Array = [CIRCLE_AT, CIRCLE_AT + Vector2(1.5, 1.0), CIRCLE_AT + Vector2(-1.0, -1.5), Vector2(3.0, 0.0), Vector2(4.5, 1.0), Vector2(6.0, -0.8), Vector2(9.0, 1.2), Vector2(3.0, 2.0), Vector2(3.0, -2.5)]
	while true:
		for p: Vector2 in spots:
			if _find(origin + p) == -1:
				var i: int = _place(origin + p, ENEMY_HP)
				if live.seeks_charged and p == spots[0]:
					horde._charge_left[i] = 30.0
					horde._status[i] |= Horde.STATUS_CHARGED
		_launch(live, _caster())
		var end: float = _game_time + POSE_EVERY
		while _game_time < end:
			await get_tree().process_frame


# --- Aiuti ----------------------------------------------------------------------

func _caster() -> Vector2:
	return _tamer() + CASTER_OFFSET


func _tamer() -> Vector2:
	var p: Vector3 = tamer.global_position
	return Vector2(p.x, p.z)


# La copia della mossa come quella in campo della squadra (in mano al
# colibrì), con le alterazioni ids prese come le prende la squadra.
func _live(move: TechniqueData, ids: Array[StringName] = []) -> TechniqueData:
	var copy: TechniqueData = move.duplicate() as TechniqueData
	copy.type = move.element_in(COLIBRI, 0)
	copy.origin = move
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
# l'effetto a schermo, poi il combattimento (slot 0 = il colibrì). Le senza
# mira partono dal mostro (o dal domatore con la Forma dell'onda); la catena
# dal nemico più vicino al mostro.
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
				a = _tamer()
				b = a
	if live.effect == TechniqueData.Effect.CHAIN:
		var first: Vector2 = horde.nearest_enemy_position(origin, live.attack_range)
		if first.is_finite():
			a = first
			b = first
	attack_effects.on_technique_launched(0, live, origin, a, b)
	combat.on_technique_launched(0, live, origin, a, b)


# La riga della lista del mostro monster col nome dato (a livello o da obiettivo).
func _row(monster: MonsterData, name: String) -> MoveEntry:
	for entry: MoveEntry in monster.level_moves + monster.goal_moves:
		if entry.planned_name == name:
			return entry
	return null


# I colpi chiesti all'orda dalla copia live.
func _technique_areas(live: TechniqueData) -> Array:
	return _areas.filter(func(area: Array) -> bool: return (area[4] as AttackInfo).technique == live)


# Gli effetti a volume che il lancio ha chiesto: almeno uno, e tutti
# nell'elenco di data/config/volume_effects.tres.
func _check_volumes(tag: String) -> void:
	var missing: PackedStringArray = PackedStringArray()
	for volume: VfxVolume in _volumes:
		if not volume_effects.config.volumes.has(volume):
			missing.append(volume.resource_path.get_file())
	_check(tag, "effetti a schermo a volume (%s), tutti nell'elenco di volume_effects.tres" % _volume_names(), not _volumes.is_empty() and missing.is_empty(), ", ".join(missing))


func _clear_field() -> void:
	# Prima finiscono le aree e i colpi lasciati dalle prove di prima.
	var waited: float = 0.0
	while waited < CLEAR_WAIT and not (combat._burns.is_empty() and combat._living.is_empty() and combat._leaps.is_empty() and combat._bolt_rains.is_empty() and combat._vortices.is_empty() and combat._end_bursts.is_empty() and combat._pull_bursts.is_empty()):
		await get_tree().process_frame
		waited += get_process_delta_time()
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	kill.can_react = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _caster(), _caster(), CLEAR_RADIUS, kill)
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


# Lo libera dalla tagliola di prova (le spinte e i risucchi lo spostano) ma
# non cammina da solo.
func _free(i: int) -> int:
	horde._pin_left[i] = 0.0
	horde._speed[i] = 0.0
	return i


func _find(at: Vector2) -> int:
	return _find_near(at, FIND_TOLERANCE)


func _find_near(at: Vector2, tolerance: float) -> int:
	var best: int = -1
	var best_distance: float = tolerance
	for i: int in horde._count:
		if horde._hp[i] > 0.0 and horde._pos[i].distance_to(at) <= best_distance:
			best_distance = horde._pos[i].distance_to(at)
			best = i
	return best


func _hp_at(at: Vector2) -> float:
	var i: int = _find(at)
	return horde._hp[i] if i != -1 else 0.0


func _knock_of(at: Vector2) -> Vector2:
	var i: int = _find(at)
	return horde._knock[i] if i != -1 else Vector2.INF


func _begin_capture() -> void:
	_areas.clear()
	_grounds.clear()
	_shown.clear()
	_volumes.clear()
	_vortex.clear()
	_bolts.clear()
	_seeks.clear()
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
	material.albedo_color = Color(0.6, 0.85, 1.0)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	_marker = MeshInstance3D.new()
	_marker.mesh = mesh
	add_child(_marker)


func _finish() -> void:
	if _failures.is_empty():
		print("Aria e Fulmine: tutto come previsto (%d controlli)." % _checks)
		_label.text = "Aria e Fulmine: tutto come previsto (%d controlli)" % _checks
	else:
		print("Aria e Fulmine: %d controlli su %d non vanno:" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - " + failure)
		_label.text = "Aria e Fulmine: %d controlli non vanno" % _failures.size()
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
	return str(int(value)) if is_equal_approx(value, roundf(value)) else "%.2f" % value


func _volume_names() -> String:
	var names: PackedStringArray = PackedStringArray()
	for volume: VfxVolume in _volumes:
		var name: String = volume.resource_path.get_file() if volume != null else "-"
		if not names.has(name):
			names.append(name)
	return ", ".join(names)


# --- Segnali registrati --------------------------------------------------------

func _on_area(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if _capturing:
		_areas.append([shape, a, b, size, attack, _game_time])


func _on_ground(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, seconds: float, _color: Color, vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void:
	if _capturing:
		_grounds.append([shape, a, b, size, seconds, vfx])


func _on_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, _color: Color, vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void:
	if _capturing:
		_shown.append([shape, a, b, size, vfx])


func _on_volume(volume: VfxVolume, _at: Vector2, _size: float, _color: Color, _seconds: float, _follow: bool, _delay: float, _direction: Vector2, _across: float) -> void:
	if _capturing:
		_volumes.append(volume)
