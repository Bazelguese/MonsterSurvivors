extends CanvasLayer
## Scena di prova del passo M27 delle mosse: Metallo
## (scenes/tests/test_moves_metal.tscn). Le 5 mosse nuove della lista della
## tartaruga (Bayonet Charge, Railshot coi dati; Ironclad, Coup de Grâce,
## Tripwire con un po' di codice) e le alterazioni di Forma, Finale e Scia
## accese in questo passo per le mosse di Metallo e per Battering Ram (corpo e
## guscio, nella lista della tartaruga): Bayonet Charge, Railshot, Coup de
## Grâce, Ironclad, Tripwire, Caltrops, Can Opener, Battering Ram. Niente
## squadra: la prova fa da squadra (il mostro che lancia è la tartaruga, al
## posto 0, fermo accanto al domatore). Niente al caso: nemici messi a mano,
## fermi (o liberi dove si prova la spinta), gli altri tolti; il domatore vero,
## collegato a scudo e corazza.
##
## 1. I dati: genere, gesto, stato, la riga della lista della tartaruga
##    collegata al file, la descrizione; le alterazioni nel gioco di ognuna
##    delle mosse del passo.
## 2. Le mosse nuove fanno quello che dicono, con gli effetti a schermo della
##    libreria.
## 3. Ogni alterazione di Forma, Finale e Scia (e le proprie), presa sulla
##    copia della mossa come fa la squadra (MoveAlterationData.apply_to):
##    cambia quello che dice e niente altro.
## Le alterazioni di Scambio e Raffica fatte solo di numeri le prova
## test_alterations (qui anche lo Scambio di Ironclad, che rallenta il domatore).
## Alla fine: "Metallo: tutto come previsto (N controlli)." Con -- --quit-at-end
## si chiude da sola; -- --pose=N (1-12) lancia di continuo una mossa (vedi
## POSES) per guardarla.

const BAYONET_CHARGE: TechniqueData = preload("res://data/moves/metal/bayonet_charge.tres")
const RAILSHOT: TechniqueData = preload("res://data/moves/metal/railshot.tres")
const COUP_DE_GRACE: TechniqueData = preload("res://data/moves/metal/coup_de_grace.tres")
const IRONCLAD: TechniqueData = preload("res://data/moves/metal/ironclad.tres")
const TRIPWIRE: TechniqueData = preload("res://data/moves/metal/tripwire.tres")
const CALTROPS: TechniqueData = preload("res://data/moves/metal/caltrops.tres")
const CAN_OPENER: TechniqueData = preload("res://data/moves/metal/can_opener.tres")
const HEDGEHOG: TechniqueData = preload("res://data/moves/metal/hedgehog.tres")
const BATTERING_RAM: TechniqueData = preload("res://data/moves/body/battering_ram.tres")
const TARTARUGA: MonsterData = preload("res://data/monsters/tartaruga_cyborg.tres")
## Il muro del passo M23: la barriera ferma i corpi dei nemici, anche quelli
## spinti da Battering Ram.
const RAMPART: TechniqueData = preload("res://data/moves/earth/rampart.tres")
const ALTERATIONS: MoveAlterationsConfig = preload("res://data/config/move_alterations.tres")
## Le mosse nuove: [mossa, gesto, riga della tartaruga (livello, o l'obiettivo;
## nessuno dei due = dal passo N7 la tartaruga non la impara)].
const NEW_MOVES: Array = [
	[IRONCLAD, TechniqueData.Gesture.TAMER_GUARD, 6, MoveEntry.Goal.NONE],
	[BAYONET_CHARGE, TechniqueData.Gesture.DASH, 0, MoveEntry.Goal.NONE],
	[RAILSHOT, TechniqueData.Gesture.LONG_LINE, 12, MoveEntry.Goal.NONE],
	[TRIPWIRE, TechniqueData.Gesture.TRAP, 0, MoveEntry.Goal.TRAP_CATCHES],
	[COUP_DE_GRACE, TechniqueData.Gesture.SINGLE_STRIKE, 0, MoveEntry.Goal.NONE],
]
## Le mosse con le alterazioni accese in questo passo, e quali sono (quelle
## nel gioco di ognuna, scritte a mano da MOSSE.md).
const MOVES_IN_STEP: Array = [
	[BAYONET_CHARGE, ["dash_burst", "bayonet_charge_trail", "bayonet_charge_finale"]],
	[RAILSHOT, ["long_line_shape", "long_line_burst", "railshot_stronger"]],
	[COUP_DE_GRACE, ["single_strike_shape", "single_strike_finale", "coup_de_grace_shape"]],
	[IRONCLAD, ["guard_finale", "guard_trade", "ironclad_trade"]],
	[TRIPWIRE, ["trap_shape", "tripwire_shape"]],
	[CALTROPS, ["trap_shape", "caltrops_shape"]],
	[CAN_OPENER, ["single_strike_shape", "single_strike_finale", "can_opener_trade"]],
	[HEDGEHOG, ["barrier_finale", "hedgehog_trade", "hedgehog_stronger"]],
	[BATTERING_RAM, ["dash_trail", "dash_burst", "battering_ram_trade"]],
]
## Le pose: [mossa, alterazioni prese].
const POSES: Array = [
	[BAYONET_CHARGE, []],
	[RAILSHOT, []],
	[COUP_DE_GRACE, []],
	[IRONCLAD, []],
	[TRIPWIRE, []],
	[BAYONET_CHARGE, [&"bayonet_charge_trail", &"bayonet_charge_finale"]],
	[RAILSHOT, [&"long_line_shape"]],
	[TRIPWIRE, [&"tripwire_shape"]],
	[TRIPWIRE, [&"trap_shape"]],
	[CALTROPS, [&"caltrops_shape"]],
	[CALTROPS, [&"trap_shape"]],
	[BATTERING_RAM, [&"dash_trail"]],
]
## Il mostro che lancia sta qui rispetto al domatore e mira verso destra.
const CASTER_OFFSET: Vector2 = Vector2(-3.0, 3.0)
const AIM: Vector2 = Vector2.RIGHT
## Il centro mirato dei colpi su un cerchio, rispetto al mostro.
const CIRCLE_AT: Vector2 = Vector2(5.0, 0.0)
const ENEMY_HP: float = 1000.0
const DAMAGE_TOLERANCE: float = 0.001
const SIZE_TOLERANCE: float = 0.001
const FIND_TOLERANCE: float = 0.05
const SECONDS_TOLERANCE: float = 0.05
## Secondi di gioco da aspettare.
const WAIT_SHORT: float = 0.15
const WAIT_TICKS: float = 1.0
## Le cose che durano tanto, nelle prove della loro fine, durano invece questo.
const SHORT_DURATION: float = 1.0
const POSE_EVERY: float = 3.5
const CLEAR_RADIUS: float = 200.0
const KILL_DAMAGE: float = 1.0e9
const TAMER_HP: int = 100000
## Il colpo sul domatore nelle prove della corazza.
const TAMER_HIT: float = 100.0
## Quanti frame si guarda il domatore camminare (Scambio di Ironclad).
const WALK_FRAMES: int = 10
const SPEED_TOLERANCE: float = 0.01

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
var _placed: Array = []  # [centro, raggio, secondi]
var _removed: Array = []  # [centro]
var _sprung: Array = []  # [punto]
var _slows: Array = []  # [quota]


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = clampi(arg.trim_prefix("--pose=").to_int(), 0, POSES.size())
	combat.area_damage_requested.connect(_on_area)
	combat.ground_area_started.connect(_on_ground)
	combat.hit_area_shown.connect(_on_shown)
	combat.trap_placed.connect(func(center: Vector2, radius: float, seconds: float, _color: Color) -> void:
		if _capturing:
			_placed.append([center, radius, seconds]))
	combat.trap_removed.connect(func(center: Vector2) -> void:
		if _capturing:
			_removed.append(center))
	combat.trap_sprung.connect(func(point: Vector2) -> void:
		if _capturing:
			_sprung.append(point))
	combat.tamer_slow_changed.connect(func(fraction: float) -> void:
		if _capturing:
			_slows.append(fraction))
	attack_effects.volume_requested.connect(_on_volume)
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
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
	combat.on_monster_positions_changed(PackedVector2Array([at]))


# --- Le prove -------------------------------------------------------------------

func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	# Il mostro al posto 0 è la tartaruga.
	var live: TechniqueData = _live(BAYONET_CHARGE)
	combat.on_techniques_ready([live] as Array[TechniqueData], [TARTARUGA] as Array[MonsterData], PackedInt32Array([0]))
	_check_data()
	_label.text = "Mosse nuove"
	await _test_bayonet_charge()
	await _test_railshot()
	await _test_railshot_broken()
	await _test_caltrops_inside()
	await _test_coup_de_grace()
	await _test_ironclad()
	await _test_tripwire()
	_label.text = "Alterazioni"
	await _test_dash_trail()
	await _test_bayonet_caltrops()
	await _test_bayonet_finale()
	await _test_railshot_fan()
	await _test_railshot_stronger()
	await _test_second_target(COUP_DE_GRACE)
	await _test_second_target(CAN_OPENER)
	await _test_coup_weakest()
	_test_kill_recharge()
	await _test_ironclad_finale()
	await _test_ironclad_guard_trade()
	await _test_ironclad_trade()
	await _test_guards()
	await _test_tripwire_split()
	await _test_tripwire_cross()
	await _test_caltrops_split()
	await _test_caltrops_line()
	await _test_ram_against_wall()
	_finish()


# 1. I dati delle mosse nuove e le alterazioni del passo.
func _check_data() -> void:
	for row: Array in NEW_MOVES:
		var move: TechniqueData = row[0]
		var tag: String = move.display_name
		var element: TypeData = move.element_in(TARTARUGA, 0)
		var folder_ok: bool = move.resource_path.get_base_dir().ends_with("/metal")
		_check(tag, "mossa di catalogo del Metallo, gesto %s (uno dei gesti del Metallo), nella cartella giusta" % TechniqueData.Gesture.keys()[row[1]], move.move_kind == TechniqueData.MoveKind.ELEMENT and move.gesture == row[1] and move.type.gestures.has(move.gesture) and folder_ok and element != null and element.display_name == "Metallo", "genere %d, gesto %d" % [move.move_kind, move.gesture])
		# Ironclad non ferisce: lo stato lo mette solo il suo Finale.
		var breaks: bool = move in [CAN_OPENER, CALTROPS, IRONCLAD]
		_check(tag, "lascia l'armatura rotta" if breaks else "lascia solo il segno, non l'armatura rotta", move.leaves_element_state == breaks, "")
		var entry: MoveEntry = _turtle_row(move.display_name)
		var where: String = ("livello %d" % row[2]) if row[2] > 0 else "obiettivo \"%s\"" % (entry.goal_text if entry != null else "?")
		if row[2] == 0 and row[3] == MoveEntry.Goal.NONE:
			_check(tag, "la tartaruga non la impara più", entry == null, "")
			_check(tag, "la descrizione si scrive: \"%s\"" % TechniqueInfo.describe(move), TechniqueInfo.describe(move) != "", "")
			continue
		var row_ok: bool = entry != null and entry.move == move and entry.exists()
		if row[2] > 0:
			row_ok = row_ok and entry.level == row[2]
		else:
			row_ok = row_ok and entry.goal == row[3] and MovesSystem.COUNTED_GOALS.has(entry.goal)
		_check(tag, "la riga della tartaruga (%s) è collegata al file" % where, row_ok, "")
		_check(tag, "la descrizione si scrive: \"%s\"" % TechniqueInfo.describe(move), TechniqueInfo.describe(move) != "", "")
	for row: Array in MOVES_IN_STEP:
		var move: TechniqueData = row[0]
		var names: PackedStringArray = PackedStringArray()
		for alteration: MoveAlterationData in _rules().alteration_options_for(move, {}):
			names.append(String(alteration.id))
		_check(move.display_name, "le sue alterazioni nel gioco (%s)" % ", ".join(names), names == PackedStringArray(row[1]), "attese %s" % ", ".join(PackedStringArray(row[1])))
	# Tutte le righe della lista della tartaruga hanno un file.
	var missing: PackedStringArray = PackedStringArray()
	for entry: MoveEntry in TARTARUGA.start_moves + TARTARUGA.level_moves + TARTARUGA.goal_moves + TARTARUGA.stage_moves:
		if not entry.exists():
			missing.append(entry.planned_name)
	_check("dati", "tutte le righe della lista della tartaruga hanno un file", missing.is_empty(), ", ".join(missing))


func _rules() -> MoveUpgradesConfig:
	return load("res://data/config/move_upgrades.tres") as MoveUpgradesConfig


# Bayonet Charge: il mostro scatta lungo la linea e rompe l'armatura a chi
# incontra (non spinge).
func _test_bayonet_charge() -> void:
	var tag: String = "Bayonet Charge"
	var live: TechniqueData = _live(BAYONET_CHARGE)
	await _clear_field()
	var origin: Vector2 = _caster()
	var near: Vector2 = origin + AIM * live.attack_range * 0.3
	var far: Vector2 = origin + AIM * live.attack_range * 0.8
	var aside: Vector2 = origin + AIM * live.attack_range * 0.5 + Vector2(0.0, live.width + 1.0)
	_place(near, ENEMY_HP)
	_place(far, ENEMY_HP)
	_place(aside, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	await _wait(WAIT_SHORT)
	_capturing = false
	var hits: Array = _technique_areas(live)
	_check(tag, "un colpo lungo la linea dello scatto (lunga %s, larga %s), %s di danno, fa reagire" % [_num(live.attack_range), _num(live.width), _num(live.damage)], hits.size() == 1 and hits[0][0] == TechniqueData.Shape.LINE and (hits[0][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and absf((hits[0][2] as Vector2).distance_to(origin) - live.attack_range) <= SIZE_TOLERANCE and absf(hits[0][3] - live.width) <= SIZE_TOLERANCE and is_equal_approx((hits[0][4] as AttackInfo).damage, live.damage) and (hits[0][4] as AttackInfo).can_react, str(hits.size()))
	var ok: bool = true
	for at: Vector2 in [near, far]:
		var i: int = _find(at)
		ok = ok and i != -1 and absf(ENEMY_HP - horde._hp[i] - live.damage) <= DAMAGE_TOLERANCE and not _broken(i) and horde._mark[i] != 0 and horde._knock[i] == Vector2.ZERO
	_check(tag, "chi incontra prende il danno e il segno, senza armatura rotta, e non è spinto", ok, "")
	_check(tag, "chi è di lato no", is_equal_approx(_hp_at(aside), ENEMY_HP) and not _broken(_find(aside)), "")
	_check(tag, "senza alterazioni non lascia niente a terra", _grounds.is_empty(), str(_grounds))
	_check_volumes(tag, [_library_volume(BAYONET_CHARGE.vfx_sheet)])
	# Un élite in mezzo: si ferma su di lui e lo infilza; chi è dietro non prende niente.
	await _clear_field()
	var middle: Vector2 = origin + AIM * live.attack_range * 0.55
	_place(near, ENEMY_HP)
	_place(far, ENEMY_HP)
	horde._elite_id[_place(middle, ENEMY_HP)] = 9999
	var stops: Array = []
	var hear: Callable = func(_source: int, at: Vector2) -> void: stops.append(at)
	horde.charge_stopped.connect(hear)
	await get_tree().process_frame
	_launch(live, origin)
	horde.charge_stopped.disconnect(hear)
	var elite: int = _find(middle)
	_check(tag, "un élite sulla strada prende x%s (%s), chi c'è prima il danno normale, chi c'è dietro niente" % [_num(live.skewer), _num(live.damage * live.skewer)], absf(ENEMY_HP - horde._hp[elite] - live.damage * live.skewer) <= DAMAGE_TOLERANCE and absf(ENEMY_HP - _hp_at(near) - live.damage) <= DAMAGE_TOLERANCE and is_equal_approx(_hp_at(far), ENEMY_HP), _num(ENEMY_HP - horde._hp[elite]))
	_check(tag, "e il mostro si ferma appena prima di lui", stops.size() == 1 and absf(origin.distance_to(stops[0]) - origin.distance_to(middle)) < 1.6 and origin.distance_to(stops[0]) < origin.distance_to(middle), str(stops))
	horde._elite_id[elite] = -1


# Railshot: un proiettile velocissimo che trapassa tutta la fila (nessun
# danno in meno) e arriva lontano.
func _test_railshot() -> void:
	var tag: String = "Railshot"
	var live: TechniqueData = _live(RAILSHOT)
	await _clear_field()
	var origin: Vector2 = _caster()
	var row: Array[Vector2] = [origin + AIM * 3.0, origin + AIM * 7.0, origin + AIM * (live.attack_range - 1.0)]
	var beyond: Vector2 = origin + AIM * (live.attack_range + 1.5)
	var aside: Vector2 = origin + AIM * 5.0 + Vector2(0.0, live.width + 1.0)
	for at: Vector2 in row:
		_place(at, ENEMY_HP)
	_place(beyond, ENEMY_HP)
	_place(aside, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	await _wait(WAIT_SHORT)
	_capturing = false
	var hits: Array = _technique_areas(live)
	_check(tag, "una linea lunga %s e larga %s, subito" % [_num(live.attack_range), _num(live.width)], hits.size() == 1 and hits[0][0] == TechniqueData.Shape.LINE and absf((hits[0][2] as Vector2).distance_to(origin) - live.attack_range) <= SIZE_TOLERANCE and absf(hits[0][3] - live.width) <= SIZE_TOLERANCE, str(hits.size()))
	var ok: bool = true
	for at: Vector2 in row:
		var i: int = _find(at)
		ok = ok and i != -1 and absf(ENEMY_HP - horde._hp[i] - live.damage) <= DAMAGE_TOLERANCE and not _broken(i)
	_check(tag, "trapassa tutta la fila: i 3 nemici in fila prendono %s di danno ognuno, senza armatura rotta" % _num(live.damage), ok, "")
	_check(tag, "chi è oltre la gittata o di lato no", is_equal_approx(_hp_at(beyond), ENEMY_HP) and is_equal_approx(_hp_at(aside), ENEMY_HP), "")
	_check_volumes(tag, [attack_effects.config.beam_volume])


# Railshot su chi ha l'armatura rotta: più danno, oltre a quello che prende da tutti.
func _test_railshot_broken() -> void:
	var live: TechniqueData = _live(RAILSHOT)
	var origin: Vector2 = _caster()
	var at: Vector2 = origin + AIM * 4.0
	await _clear_field()
	var i: int = _place(at, ENEMY_HP)
	horde._status[i] |= Horde.STATUS_ARMOR_BROKEN
	horde._armor_left[i] = 30.0
	horde._armor_bonus[i] = 0.25
	await get_tree().process_frame
	_launch(live, origin)
	var expected: float = live.damage * (1.0 + live.strong_bonus) * 1.25
	_check("Railshot", "su un'armatura rotta fa +%d%%, oltre al +25%% che c'è per tutti: %s" % [roundi(live.strong_bonus * 100.0), _num(expected)], absf(ENEMY_HP - _hp_at(at) - expected) <= DAMAGE_TOLERANCE, _num(ENEMY_HP - _hp_at(at)))


# Coup de Grâce: un colpo su un solo nemico (il più vicino al centro); se dopo
# il colpo ha meno della soglia della sua vita, è finito subito; sugli élite
# la soglia è più piccola.
func _test_coup_de_grace() -> void:
	var tag: String = "Coup de Grâce"
	var live: TechniqueData = _live(COUP_DE_GRACE)
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var first: Vector2 = center + Vector2(0.2, 0.0)
	var second: Vector2 = center + Vector2(0.0, live.radius * 0.8)
	_place(first, ENEMY_HP)
	_place(second, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	await get_tree().process_frame
	_capturing = false
	var i: int = _find(first)
	_check(tag, "colpisce solo il più vicino al centro: %s di danno, senza armatura rotta" % _num(live.damage), i != -1 and absf(ENEMY_HP - horde._hp[i] - live.damage) <= DAMAGE_TOLERANCE and not _broken(i) and is_equal_approx(_hp_at(second), ENEMY_HP), "")
	_check_volumes(tag, [_library_volume(COUP_DE_GRACE.vfx_sheet)])
	# La soglia: sotto, finito; appena sopra, vivo.
	var threshold: float = ENEMY_HP * live.execute_below
	await _clear_field()
	var low: Vector2 = center
	_place(low, threshold + live.damage - 1.0)
	await get_tree().process_frame
	var defeated_before: int = horde._defeated_total
	_launch(live, origin)
	await get_tree().process_frame
	_check(tag, "con %s di vita, dopo il colpo sotto il %d%% della vita (%s): finito subito, conta come ucciso" % [_num(threshold + live.damage - 1.0), roundi(live.execute_below * 100.0), _num(threshold)], _find(low) == -1 and horde._defeated_total == defeated_before + 1, "vita %s" % _num(_hp_at(low)))
	await _clear_field()
	_place(low, threshold + live.damage + 1.0)
	await get_tree().process_frame
	_launch(live, origin)
	await get_tree().process_frame
	_check(tag, "con %s di vita, dopo il colpo sopra la soglia: resta vivo" % _num(threshold + live.damage + 1.0), absf(_hp_at(low) - (threshold + 1.0)) <= DAMAGE_TOLERANCE, "vita %s" % _num(_hp_at(low)))
	# Un élite: la soglia è execute_elite_below.
	await _clear_field()
	var j: int = _place(low, threshold + live.damage - 1.0)
	horde._elite_id[j] = 9999
	await get_tree().process_frame
	_launch(live, origin)
	await get_tree().process_frame
	var alive: bool = _find(low) != -1
	_check(tag, "un élite con la stessa vita resta vivo: la sua soglia è il %d%%" % roundi(live.execute_elite_below * 100.0), alive and live.execute_elite_below < live.execute_below, "")
	if alive:
		horde._elite_id[_find(low)] = -1


# Ironclad: per qualche secondo il domatore prende meno danno; poi torna come prima.
func _test_ironclad() -> void:
	var tag: String = "Ironclad"
	var live: TechniqueData = _live(IRONCLAD)
	live.duration = SHORT_DURATION
	await _clear_field()
	_begin_capture()
	_launch(live, _caster())
	await get_tree().process_frame
	var lost: int = _tamer_loss(TAMER_HIT)
	var expected: int = roundi(TAMER_HIT * (1.0 - live.guard_share))
	_check(tag, "con la corazza un colpo da %s toglie %d (para il %d%%)" % [_num(TAMER_HIT), expected, roundi(live.guard_share * 100.0)], absi(lost - expected) <= 1, "tolti %d" % lost)
	_check(tag, "senza il suo Scambio il domatore cammina come sempre", is_zero_approx(tamer.guard_slow()) and _slows.is_empty(), str(_slows))
	_check_volumes(tag, [attack_effects.config.shield_volume])
	await _wait(SHORT_DURATION + WAIT_SHORT)
	_capturing = false
	lost = _tamer_loss(TAMER_HIT)
	_check(tag, "finita (%s s), il colpo toglie tutto: %d" % [_num(SHORT_DURATION), roundi(TAMER_HIT)], lost == roundi(TAMER_HIT), "tolti %d" % lost)
	_check(tag, "non colpisce nessuno: senza il suo Finale non lascia l'armatura rotta", _technique_areas(live).is_empty(), "")


# Tripwire: un filo dal mostro lungo la linea; il primo nemico che lo tocca fa
# scattare le lame su tutto il filo, poi sparisce. Se nessuno lo tocca scade.
func _test_tripwire() -> void:
	var tag: String = "Tripwire"
	var live: TechniqueData = _live(TRIPWIRE)
	await _clear_field()
	var origin: Vector2 = _caster()
	var end: Vector2 = origin + AIM * live.attack_range
	_begin_capture()
	_launch(live, origin)
	await _wait(WAIT_SHORT)
	var dots_ok: bool = not _placed.is_empty()
	for dot: Array in _placed:
		dots_ok = dots_ok and _segment_distance(dot[0], origin, end) <= SIZE_TOLERANCE and is_equal_approx(dot[2], live.duration)
	_check(tag, "un filo a terra dal mostro lungo %s (%d tagliole piccole in fila, per %s s), nessun colpo al lancio" % [_num(live.attack_range), _placed.size(), _num(live.duration)], dots_ok and combat._wires.size() == 1 and _technique_areas(live).is_empty(), str(_placed.size()))
	# Qualcuno lontano dal filo: niente.
	var aside: Vector2 = origin + AIM * 4.0 + Vector2(0.0, live.width + 1.0)
	_place(aside, ENEMY_HP)
	await _wait(WAIT_SHORT)
	_check(tag, "chi non lo tocca non lo fa scattare", combat._wires.size() == 1 and _sprung.is_empty() and is_equal_approx(_hp_at(aside), ENEMY_HP), "")
	# Due nemici sul filo: il primo che lo tocca fa scattare le lame su tutto il filo.
	var on_a: Vector2 = origin + AIM * 2.0
	var on_b: Vector2 = origin + AIM * (live.attack_range - 1.0)
	_place(on_a, ENEMY_HP)
	_place(on_b, ENEMY_HP)
	await _wait(WAIT_SHORT)
	_check(tag, "toccato, aspetta un attimo: le lame non sono ancora uscite", _technique_areas(live).is_empty() and combat._wires.size() == 1, "")
	var late: Vector2 = origin + AIM * 4.0
	_place(late, ENEMY_HP)
	await _wait(live.wire_delay)
	_capturing = false
	var hits: Array = _technique_areas(live)
	_check(tag, "scatta: le lame su tutto il filo (linea lunga %s, larga %s), una volta" % [_num(live.attack_range), _num(live.width)], hits.size() == 1 and hits[0][0] == TechniqueData.Shape.LINE and (hits[0][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and (hits[0][2] as Vector2).distance_to(end) <= SIZE_TOLERANCE and absf(hits[0][3] - live.width) <= SIZE_TOLERANCE and _sprung.size() == 1, "%d colpi, %d scatti" % [hits.size(), _sprung.size()])
	var ok: bool = true
	for at: Vector2 in [on_a, on_b, late]:
		var i: int = _find(at)
		ok = ok and i != -1 and absf(ENEMY_HP - horde._hp[i] - live.damage) <= DAMAGE_TOLERANCE and not _broken(i) and horde._pin_left[i] == INF
	_check(tag, "prendono %s di danno i due che lo toccavano e chi è arrivato dopo, senza armatura rotta (le lame non afferrano); chi è di lato no" % _num(live.damage), ok and is_equal_approx(_hp_at(aside), ENEMY_HP), "")
	_check(tag, "poi il filo sparisce (tolte tutte le sue tagliole piccole) e si vedono le lame (spuntoni lungo il filo)", combat._wires.is_empty() and _removed.size() == _placed.size() and _grounds.filter(func(g: Array) -> bool: return g[0] == TechniqueData.Shape.LINE and g[5] == TechniqueData.Vfx.SPIKES).size() == 1, "%d tolte su %d" % [_removed.size(), _placed.size()])
	# Se nessuno lo tocca scade.
	await _clear_field()
	var short: TechniqueData = _live(TRIPWIRE)
	short.duration = SHORT_DURATION
	_begin_capture()
	_launch(short, origin)
	await _wait(SHORT_DURATION + WAIT_SHORT)
	_capturing = false
	_check(tag, "se nessuno lo tocca scade dopo %s s, senza colpire" % _num(SHORT_DURATION), combat._wires.is_empty() and _removed.size() == _placed.size() and _technique_areas(short).is_empty() and _sprung.is_empty(), "")
	# Al massimo max_active fili a terra: sparisce il più vecchio.
	await _clear_field()
	var many: TechniqueData = _live(TRIPWIRE)
	_begin_capture()
	for k: int in many.max_active + 1:
		_launch(many, origin + Vector2(0.0, -2.0 * k))
	await get_tree().process_frame
	_capturing = false
	var oldest_gone: bool = combat._wires.size() == many.max_active and (combat._wires[0][0] as Vector2).distance_to(origin + Vector2(0.0, -2.0)) <= SIZE_TOLERANCE
	_check(tag, "al massimo %d fili a terra: col terzo sparisce il più vecchio" % many.max_active, oldest_gone and not _removed.is_empty(), str(combat._wires.size()))


# --- 3. Le alterazioni ------------------------------------------------------------

# Scatto in linea, Scia del gesto (Battering Ram): lo stato lungo il percorso,
# senza danno; senza l'alterazione niente.
func _test_dash_trail() -> void:
	var tag: String = "Battering Ram, Scia"
	var plain: TechniqueData = _live(BATTERING_RAM)
	var trail: TechniqueData = _live(BATTERING_RAM, [&"dash_trail"])
	var origin: Vector2 = _caster()
	await _clear_field()
	_begin_capture()
	_launch(plain, origin)
	await _wait(WAIT_SHORT)
	_capturing = false
	_check(tag, "senza: niente a terra", _grounds.is_empty(), str(_grounds))
	await _clear_field()
	_begin_capture()
	_launch(trail, origin)
	var on_path: Vector2 = origin + AIM * plain.attack_range * 0.5
	_place(on_path, ENEMY_HP)
	await _wait(WAIT_TICKS * 0.5)
	_capturing = false
	_check(tag, "con: a terra una striscia dal mostro alla fine dello scatto, larga %s, per %s s (polvere)" % [_num(plain.width), _num(trail.trail_seconds)], _grounds.size() == 1 and _grounds[0][0] == TechniqueData.Shape.LINE and (_grounds[0][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and absf((_grounds[0][2] as Vector2).distance_to(origin) - plain.attack_range) <= SIZE_TOLERANCE and absf(_grounds[0][3] - plain.width) <= SIZE_TOLERANCE and is_equal_approx(_grounds[0][4], trail.trail_seconds) and _grounds[0][5] == TechniqueData.Vfx.CRACKS, str(_grounds))
	var i: int = _find(on_path)
	_check(tag, "chi ci passa dopo prende l'armatura rotta, senza danno", i != -1 and _broken(i) and is_equal_approx(horde._hp[i], ENEMY_HP), "")
	_check(tag, "il resto non cambia (danno, gittata, spinta)", is_equal_approx(trail.damage, plain.damage) and is_equal_approx(trail.attack_range, plain.attack_range) and is_equal_approx(trail.knockback_distance, plain.knockback_distance), "")


# Bayonet Charge, Scia: triboli lungo il percorso (danno al secondo e
# armatura rotta), al posto della Scia del gesto.
func _test_bayonet_caltrops() -> void:
	var tag: String = "Bayonet Charge, Scia"
	var plain: TechniqueData = _live(BAYONET_CHARGE)
	var live: TechniqueData = _live(BAYONET_CHARGE, [&"bayonet_charge_trail"])
	var origin: Vector2 = _caster()
	await _clear_field()
	_begin_capture()
	_launch(live, origin)
	var on_path: Vector2 = origin + AIM * live.attack_range * 0.5
	_place(on_path, ENEMY_HP)
	await _wait(WAIT_TICKS)
	_capturing = false
	_check(tag, "triboli a terra lungo lo scatto, larghi %s, per %s s (spuntoni)" % [_num(live.width), _num(live.caltrop_seconds)], _grounds.size() == 1 and _grounds[0][0] == TechniqueData.Shape.LINE and absf((_grounds[0][2] as Vector2).distance_to(origin) - live.attack_range) <= SIZE_TOLERANCE and absf(_grounds[0][3] - live.width) <= SIZE_TOLERANCE and is_equal_approx(_grounds[0][4], live.caltrop_seconds) and _grounds[0][5] == TechniqueData.Vfx.SPIKES, str(_grounds))
	var i: int = _find(on_path)
	var per_second: float = live.damage * live.caltrop_damage
	var lost: float = ENEMY_HP - horde._hp[i] if i != -1 else 0.0
	# Dopo il primo scatto l'armatura rotta fa prendere di più.
	var low: float = per_second * WAIT_TICKS * 0.5
	var high: float = per_second * (WAIT_TICKS + 0.5) * (1.0 + live.type.state_amount)
	_check(tag, "chi ci passa prende %s al secondo (%s in %s s) e l'armatura rotta" % [_num(per_second), _num(lost), _num(WAIT_TICKS)], i != -1 and lost >= low and lost <= high and _broken(i), "atteso fra %s e %s" % [_num(low), _num(high)])
	_check(tag, "il colpo dello scatto non cambia; la Scia del gesto non c'è (la sostituisce)", is_equal_approx(live.damage, plain.damage) and live.trail_seconds == 0.0 and not _rules().alteration_options_for(BAYONET_CHARGE, {}).any(func(a: MoveAlterationData) -> bool: return a.id == &"dash_trail"), "")


# Bayonet Charge, Finale: quando il mostro arriva, l'armatura rotta a tutti
# quelli attorno all'arrivo (senza danno).
func _test_bayonet_finale() -> void:
	var tag: String = "Bayonet Charge, Finale"
	var plain: TechniqueData = _live(BAYONET_CHARGE)
	var live: TechniqueData = _live(BAYONET_CHARGE, [&"bayonet_charge_finale"])
	var origin: Vector2 = _caster()
	var end: Vector2 = origin + AIM * live.attack_range
	var radius: float = live.width * live.stop_state_radius
	var near: Vector2 = end + Vector2(0.0, radius * 0.8)
	var far: Vector2 = end + Vector2(0.0, radius + 1.0)
	# Senza: niente all'arrivo.
	await _clear_field()
	_place(near, ENEMY_HP)
	_begin_capture()
	_launch(plain, origin)
	await _wait(WAIT_TICKS * 0.6)
	_capturing = false
	_check(tag, "senza: chi è vicino all'arrivo (fuori dalla linea) non prende niente", not _broken(_find(near)) and _technique_areas(plain).size() == 1, "")
	await _clear_field()
	_place(near, ENEMY_HP)
	_place(far, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	var launched: float = _game_time
	_launch(live, origin)
	await get_tree().process_frame
	_check(tag, "prima che il mostro arrivi, ancora niente", not _broken(_find(near)), "")
	var travel: float = live.attack_range / live.dash_speed
	await _wait(travel + WAIT_SHORT)
	_capturing = false
	var stops: Array = _areas.filter(func(area: Array) -> bool: return area[0] == TechniqueData.Shape.CIRCLE)
	_check(tag, "all'arrivo (%s s dopo) un cerchio di raggio %s sull'arrivo" % [_num(travel), _num(radius)], stops.size() == 1 and (stops[0][1] as Vector2).distance_to(end) <= SIZE_TOLERANCE and absf(stops[0][3] - radius) <= SIZE_TOLERANCE and (stops[0][5] as float) - launched >= travel - SECONDS_TOLERANCE, str(stops))
	var i: int = _find(near)
	_check(tag, "chi è attorno prende l'armatura rotta senza danno; chi è più lontano no", i != -1 and _broken(i) and is_equal_approx(horde._hp[i], ENEMY_HP) and not _broken(_find(far)), "")


# Railshot, Forma della linea lunga: tre linee a ventaglio, più corte, stesso danno.
func _test_railshot_fan() -> void:
	var tag: String = "Railshot, Forma"
	var plain: TechniqueData = _live(RAILSHOT)
	var live: TechniqueData = _live(RAILSHOT, [&"long_line_shape"])
	var origin: Vector2 = _caster()
	await _clear_field()
	_begin_capture()
	_launch(live, origin)
	await get_tree().process_frame
	_capturing = false
	var hits: Array = _technique_areas(live)
	var ok: bool = hits.size() == live.fan_lines and live.fan_lines == 3
	for hit: Array in hits:
		ok = ok and hit[0] == TechniqueData.Shape.LINE and is_equal_approx((hit[4] as AttackInfo).damage, plain.damage) and (hit[2] as Vector2).distance_to(origin) <= plain.attack_range * 0.7 + SIZE_TOLERANCE
	_check(tag, "tre linee a ventaglio, lunghe %s invece di %s, stesso danno" % [_num(live.attack_range), _num(plain.attack_range)], ok and is_equal_approx(live.attack_range, plain.attack_range * 0.7), str(hits.size()))


# Railshot, Stato più forte: l'armatura rotta dura il doppio (stessa forza).
func _test_railshot_stronger() -> void:
	var tag: String = "Railshot, Stato più forte"
	var plain: TechniqueData = _live(RAILSHOT)
	var live: TechniqueData = _live(RAILSHOT, [&"railshot_stronger"])
	var origin: Vector2 = _caster()
	await _clear_field()
	var at: Vector2 = origin + AIM * 4.0
	_place(at, ENEMY_HP)
	await get_tree().process_frame
	_launch(live, origin)
	await get_tree().process_frame
	var i: int = _find(at)
	_check(tag, "l'armatura rotta dura %s s invece di %s, forte uguale (+%d%%)" % [_num(plain.type.state_seconds * 2.0), _num(plain.type.state_seconds), roundi(plain.type.state_amount * 100.0)], i != -1 and _broken(i) and absf(horde._armor_left[i] - plain.type.state_seconds * 2.0) <= SECONDS_TOLERANCE and is_equal_approx(horde._armor_bonus[i], plain.type.state_amount), "%s s" % (_num(horde._armor_left[i]) if i != -1 else "?"))
	_check(tag, "danno e linea non cambiano", is_equal_approx(live.damage, plain.damage) and is_equal_approx(live.attack_range, plain.attack_range) and is_equal_approx(live.width, plain.width), "")


# Colpo singolo forte, Forma: anche un secondo nemico, con metà danno.
func _test_second_target(move: TechniqueData) -> void:
	var tag: String = "%s, Forma del gesto" % move.display_name
	var live: TechniqueData = _live(move, [&"single_strike_shape"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var first: Vector2 = center + Vector2(0.1, 0.0)
	var second: Vector2 = center + Vector2(0.0, live.radius * 0.7)
	var third: Vector2 = center + Vector2(0.0, -live.radius * 0.9)
	await _clear_field()
	_place(first, ENEMY_HP)
	_place(second, ENEMY_HP)
	_place(third, ENEMY_HP)
	await get_tree().process_frame
	_launch(live, origin)
	await get_tree().process_frame
	_check(tag, "il più vicino prende %s, il secondo più vicino %s (metà), il terzo niente" % [_num(live.damage), _num(live.damage * 0.5)], absf(ENEMY_HP - _hp_at(first) - live.damage) <= DAMAGE_TOLERANCE and absf(ENEMY_HP - _hp_at(second) - live.damage * 0.5) <= DAMAGE_TOLERANCE and is_equal_approx(_hp_at(third), ENEMY_HP), "%s, %s, %s" % [_num(_hp_at(first)), _num(_hp_at(second)), _num(_hp_at(third))])


# Coup de Grâce, Forma: dentro il cerchio colpisce chi ha meno vita, non il più vicino.
func _test_coup_weakest() -> void:
	var tag: String = "Coup de Grâce, Forma"
	var live: TechniqueData = _live(COUP_DE_GRACE, [&"coup_de_grace_shape"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var nearest: Vector2 = center + Vector2(0.1, 0.0)
	var weak: Vector2 = center + Vector2(0.0, live.radius * 0.8)
	var weaker_out: Vector2 = center + Vector2(live.radius + 1.5, 0.0)
	await _clear_field()
	_place(nearest, ENEMY_HP)
	_place(weak, ENEMY_HP * 0.5)
	_place(weaker_out, ENEMY_HP * 0.3)
	await get_tree().process_frame
	_launch(live, origin)
	await get_tree().process_frame
	_check(tag, "prende chi ha meno vita nel cerchio (%s), non il più vicino; chi è fuori dal cerchio no" % _num(ENEMY_HP * 0.5), absf(ENEMY_HP * 0.5 - _hp_at(weak) - live.damage) <= DAMAGE_TOLERANCE and is_equal_approx(_hp_at(nearest), ENEMY_HP) and is_equal_approx(_hp_at(weaker_out), ENEMY_HP * 0.3), "")


# Colpo singolo forte, Finale (la squadra lo usa: test_alterations): il numero.
func _test_kill_recharge() -> void:
	for move: TechniqueData in [COUP_DE_GRACE, CAN_OPENER]:
		var live: TechniqueData = _live(move, [&"single_strike_finale"])
		_check("%s, Finale del gesto" % move.display_name, "se uccide, la ricarica che resta si dimezza (%s)" % TechniqueInfo.describe(live), is_equal_approx(live.kill_recharge, 0.5) and is_equal_approx(_live(move).kill_recharge, 1.0), "")


# Caltrops: l'armatura è rotta solo finché ci si sta sopra.
func _test_caltrops_inside() -> void:
	var tag: String = "Caltrops"
	var live: TechniqueData = _live(CALTROPS)
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	var i: int = _place(center, ENEMY_HP)
	await get_tree().process_frame
	_launch(live, origin)
	var held: bool = true
	for k: int in 4:
		await _wait(0.3)
		held = held and _broken(i)
	_check(tag, "chi ci sta sopra ha sempre l'armatura rotta", held, "")
	horde._pos[i] = center + Vector2(0.0, live.radius + 2.0)
	await _wait(TechniqueData.INSIDE_SECONDS + 0.2)
	_check(tag, "appena esce torna intera", not _broken(i), _num(horde._armor_left[i]))


# Protezione del domatore, Finale (Ironclad): quando finisce, l'armatura rotta
# ai nemici vicini al domatore.
func _test_ironclad_finale() -> void:
	var tag: String = "Ironclad, Finale"
	var live: TechniqueData = _live(IRONCLAD, [&"guard_finale"])
	live.duration = SHORT_DURATION
	await _clear_field()
	var tamer_at: Vector2 = _tamer()
	var near: Vector2 = tamer_at + Vector2(live.finale_state_radius * 0.7, 0.0)
	var far: Vector2 = tamer_at + Vector2(-(live.finale_state_radius + 1.0), 0.0)
	_place(near, ENEMY_HP)
	_place(far, ENEMY_HP)
	await get_tree().process_frame
	_launch(live, _caster())
	await _wait(SHORT_DURATION * 0.5)
	_check(tag, "mentre dura, niente", not _broken(_find(near)), "")
	await _wait(SHORT_DURATION * 0.5 + WAIT_SHORT)
	var i: int = _find(near)
	_check(tag, "finita, chi è entro %s dal domatore prende l'armatura rotta senza danno; chi è più lontano no" % _num(live.finale_state_radius), i != -1 and _broken(i) and is_equal_approx(horde._hp[i], ENEMY_HP) and not _broken(_find(far)), "")


# Protezione del domatore, Scambio (Ironclad): dura il doppio, protegge metà.
func _test_ironclad_guard_trade() -> void:
	var tag: String = "Ironclad, Scambio del gesto"
	var plain: TechniqueData = _live(IRONCLAD)
	var live: TechniqueData = _live(IRONCLAD, [&"guard_trade"])
	await _clear_field()
	_launch(live, _caster())
	await get_tree().process_frame
	var lost: int = _tamer_loss(TAMER_HIT)
	var expected: int = roundi(TAMER_HIT * (1.0 - plain.guard_share * 0.5))
	_check(tag, "dura %s s invece di %s e para il %d%% invece del %d%%: un colpo da %s toglie %d" % [_num(live.duration), _num(plain.duration), roundi(live.guard_share * 100.0), roundi(plain.guard_share * 100.0), _num(TAMER_HIT), expected], absi(lost - expected) <= 1 and is_equal_approx(live.duration, plain.duration * 2.0) and absf(combat.guard_left() - live.duration) <= SECONDS_TOLERANCE, "tolti %d" % lost)


# Ironclad, Scambio: para di più, ma il domatore cammina più piano finché dura.
func _test_ironclad_trade() -> void:
	var tag: String = "Ironclad, Scambio"
	var plain: TechniqueData = _live(IRONCLAD)
	var live: TechniqueData = _live(IRONCLAD, [&"ironclad_trade"])
	live.duration = SHORT_DURATION * 2.0
	await _clear_field()
	var normal: float = await _walk_speed()
	_begin_capture()
	_launch(live, _caster())
	await get_tree().process_frame
	var lost: int = _tamer_loss(TAMER_HIT)
	var expected: int = roundi(TAMER_HIT * (1.0 - live.guard_share))
	_check(tag, "para il %d%% invece del %d%%: un colpo da %s toglie %d" % [roundi(live.guard_share * 100.0), roundi(plain.guard_share * 100.0), _num(TAMER_HIT), expected], absi(lost - expected) <= 1 and live.guard_share > plain.guard_share, "tolti %d" % lost)
	var slowed: float = await _walk_speed()
	_check(tag, "il domatore cammina il %d%% più piano (%s invece di %s al secondo)" % [roundi(live.guard_slow * 100.0), _num(slowed), _num(normal)], normal > 0.0 and absf(slowed / normal - (1.0 - live.guard_slow)) <= SPEED_TOLERANCE and is_equal_approx(tamer.guard_slow(), live.guard_slow), "")
	await _wait(live.duration + WAIT_SHORT)
	_capturing = false
	var after: float = await _walk_speed()
	_check(tag, "finita, cammina di nuovo come prima", absf(after - normal) <= normal * SPEED_TOLERANCE and is_zero_approx(tamer.guard_slow()) and _slows.size() == 2 and is_zero_approx(_slows[1]), str(_slows))


# Gli scudi sul domatore non si sommano: conta il più forte, e quando finisce torna l'altro.
func _test_guards() -> void:
	var tag: String = "Due scudi insieme"
	var armor: TechniqueData = _live(IRONCLAD)
	armor.duration = SHORT_DURATION * 4.0
	var bubble: TechniqueData = (load("res://data/moves/water/bubble_guard.tres") as TechniqueData).duplicate()
	bubble.duration = SHORT_DURATION
	await _clear_field()
	var lost: Array[int] = []
	for technique: TechniqueData in [armor, bubble]:
		combat._raise_guard(technique, AttackInfo.new(0.0, null, false))
		await get_tree().process_frame
		lost.append(_tamer_loss(TAMER_HIT))
	_check(tag, "corazza %d%%, poi bolla %d%%: conta la bolla" % [roundi(armor.guard_share * 100.0), roundi(bubble.guard_share * 100.0)], absi(lost[0] - roundi(TAMER_HIT * (1.0 - armor.guard_share))) <= 1 and lost[1] == roundi(TAMER_HIT * (1.0 - bubble.guard_share)) and combat._guards.size() == 2, str(lost))
	await _wait(SHORT_DURATION + WAIT_SHORT)
	lost.append(_tamer_loss(TAMER_HIT))
	_check(tag, "finita la bolla vale di nuovo la corazza", absi(lost[2] - lost[0]) <= 1 and combat._guards.size() == 1, str(lost))
	combat._raise_guard(armor, AttackInfo.new(0.0, null, false))
	_check(tag, "la stessa mossa rifatta prende il posto della prima", combat._guards.size() == 1 and is_equal_approx(combat.guard_left(), armor.duration), "")
	combat._guards[0].left = 0.0
	combat._end_guards()


# Trappola, Forma (Tripwire): il filo diviso in tre fili più corti, ognuno
# scatta per conto suo.
func _test_tripwire_split() -> void:
	var tag: String = "Tripwire, Forma della trappola"
	var live: TechniqueData = _live(TRIPWIRE, [&"trap_shape"])
	var origin: Vector2 = _caster()
	var piece: float = live.attack_range / live.split_strikes
	await _clear_field()
	_begin_capture()
	_launch(live, origin)
	await get_tree().process_frame
	_check(tag, "%d fili lunghi %s, uno dopo l'altro" % [live.split_strikes, _num(piece)], combat._wires.size() == live.split_strikes and absf((combat._wires[0][0] as Vector2).distance_to(combat._wires[0][1]) - piece) <= SIZE_TOLERANCE and (combat._wires[2][1] as Vector2).distance_to(origin + AIM * live.attack_range) <= SIZE_TOLERANCE, str(combat._wires.size()))
	var on_first: Vector2 = origin + AIM * piece * 0.5
	_place(on_first, ENEMY_HP)
	await _wait(live.wire_delay + WAIT_SHORT)
	_capturing = false
	var hits: Array = _technique_areas(live)
	_check(tag, "chi tocca il primo fa scattare solo quello (lungo %s): gli altri due restano" % _num(piece), hits.size() == 1 and absf((hits[0][1] as Vector2).distance_to(hits[0][2]) - piece) <= SIZE_TOLERANCE and combat._wires.size() == live.split_strikes - 1 and absf(ENEMY_HP - _hp_at(on_first) - live.damage) <= DAMAGE_TOLERANCE, str(hits.size()))


# Tripwire, Forma: due fili incrociati a X, a metà strada; ognuno scatta per conto suo.
func _test_tripwire_cross() -> void:
	var tag: String = "Tripwire, Forma"
	var live: TechniqueData = _live(TRIPWIRE, [&"tripwire_shape"])
	var origin: Vector2 = _caster()
	var middle: Vector2 = origin + AIM * live.attack_range * 0.5
	await _clear_field()
	_begin_capture()
	_launch(live, origin)
	await get_tree().process_frame
	var ok: bool = combat._wires.size() == 2
	if ok:
		var d0: Vector2 = (combat._wires[0][1] as Vector2) - (combat._wires[0][0] as Vector2)
		var d1: Vector2 = (combat._wires[1][1] as Vector2) - (combat._wires[1][0] as Vector2)
		ok = absf(d0.length() - live.attack_range) <= SIZE_TOLERANCE and absf(d1.length() - live.attack_range) <= SIZE_TOLERANCE
		ok = ok and absf(rad_to_deg(absf(d0.angle_to(d1))) - live.wire_cross_degrees) <= 0.1
		ok = ok and ((combat._wires[0][0] as Vector2) + (combat._wires[0][1] as Vector2)).distance_to(middle * 2.0) <= SIZE_TOLERANCE
	_check(tag, "due fili lunghi %s incrociati a %s° a metà strada fra il mostro e la fine della linea" % [_num(live.attack_range), _num(live.wire_cross_degrees)], ok, "")
	# Un nemico sul braccio del primo filo, lontano dall'incrocio.
	var arm: Vector2 = (combat._wires[0][0] as Vector2).lerp(combat._wires[0][1], 0.15) if ok else middle
	_place(arm, ENEMY_HP)
	await _wait(live.wire_delay + WAIT_SHORT)
	_capturing = false
	_check(tag, "chi tocca un filo fa scattare solo quello: l'altro resta", _technique_areas(live).size() == 1 and combat._wires.size() == 1 and absf(ENEMY_HP - _hp_at(arm) - live.damage) <= DAMAGE_TOLERANCE, "")


# Trappola, Forma (Caltrops): tre aree di triboli più piccole a triangolo.
func _test_caltrops_split() -> void:
	var tag: String = "Caltrops, Forma della trappola"
	var plain: TechniqueData = _live(CALTROPS)
	var live: TechniqueData = _live(CALTROPS, [&"trap_shape"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	_begin_capture()
	_launch(live, origin)
	await get_tree().process_frame
	_capturing = false
	var hits: Array = _technique_areas(live)
	var points: PackedVector2Array = live.strike_points(origin, center, live.radius)
	var ok: bool = hits.size() == 3 and _grounds.size() == 3
	for k: int in mini(hits.size(), 3):
		ok = ok and (hits[k][1] as Vector2).distance_to(points[k]) <= SIZE_TOLERANCE and absf(hits[k][3] - plain.radius * 0.6) <= SIZE_TOLERANCE and is_equal_approx((hits[k][4] as AttackInfo).damage, plain.damage)
		ok = ok and (_grounds[k][1] as Vector2).distance_to(points[k]) <= SIZE_TOLERANCE and is_equal_approx(_grounds[k][4], plain.duration)
	_check(tag, "tre aree di raggio %s invece di una di %s, a triangolo attorno al punto, ognuna col suo colpo e i suoi triboli per %s s" % [_num(plain.radius * 0.6), _num(plain.radius), _num(plain.duration)], ok, "%d colpi, %d a terra" % [hits.size(), _grounds.size()])


# Caltrops, Forma: i triboli in una linea dal mostro al punto mirato.
func _test_caltrops_line() -> void:
	var tag: String = "Caltrops, Forma"
	var plain: TechniqueData = _live(CALTROPS)
	var live: TechniqueData = _live(CALTROPS, [&"caltrops_shape"])
	var origin: Vector2 = _caster()
	await _clear_field()
	var on_line: Vector2 = origin + AIM * live.attack_range * 0.4
	_place(on_line, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	await _wait(WAIT_TICKS)
	_capturing = false
	var hits: Array = _technique_areas(live)
	_check(tag, "una linea dal mostro lunga %s e larga %s (0,8 volte il raggio)" % [_num(live.attack_range), _num(live.width)], live.shape == TechniqueData.Shape.LINE and is_equal_approx(live.width, plain.radius * 0.8) and hits.size() >= 1 and hits[0][0] == TechniqueData.Shape.LINE and (hits[0][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and absf((hits[0][2] as Vector2).distance_to(origin) - live.attack_range) <= SIZE_TOLERANCE, str(hits.size()))
	_check(tag, "i triboli restano lungo la linea %s s (spuntoni)" % _num(plain.duration), _grounds.size() == 1 and _grounds[0][0] == TechniqueData.Shape.LINE and is_equal_approx(_grounds[0][4], plain.duration) and _grounds[0][5] == TechniqueData.Vfx.SPIKES, str(_grounds))
	var i: int = _find(on_line)
	_check(tag, "chi è sulla linea prende il colpo, poi danno al secondo e l'armatura rotta; il resto non cambia", i != -1 and horde._hp[i] < ENEMY_HP - plain.damage and _broken(i) and is_equal_approx(live.damage, plain.damage) and is_equal_approx(live.damage_per_second, plain.damage_per_second), "")


# Le barriere (passo M23) fermano i corpi: chi è spinto da Battering Ram verso
# un muro si ferma contro.
func _test_ram_against_wall() -> void:
	var tag: String = "Barriera"
	var wall: TechniqueData = RAMPART.duplicate() as TechniqueData
	wall.barrier_life = 1.0e9
	wall.duration = 100.0
	var ram: TechniqueData = _live(BATTERING_RAM)
	var origin: Vector2 = _caster()
	await _clear_field()
	# Un muro parallelo allo scatto, appena sopra (y più grande) la linea.
	var wall_at: Vector2 = origin + Vector2(4.0, ram.width * 0.5 + 1.0)
	combat.on_technique_launched(0, wall, wall_at + Vector2(0.0, -5.0), wall_at, wall_at)
	await get_tree().process_frame
	var free_at: Vector2 = origin + Vector2(4.0, 0.3)
	var i: int = _place(free_at, ENEMY_HP)
	_free_still(i)
	await get_tree().process_frame
	var reach: float = free_at.y + ram.knockback_distance
	_launch(ram, origin)
	await _wait(WAIT_TICKS)
	var y: float = horde._pos[i].y
	var face: float = wall_at.y - wall.barrier_thickness * 0.5
	_check(tag, "spinto da Battering Ram verso il muro, si ferma prima (y %s; il muro comincia a %s, senza muro arriverebbe a %s)" % [_num(y), _num(face), _num(reach)], y > free_at.y + 0.1 and y < face and reach > face, "")


# --- Le pose ---------------------------------------------------------------------

func _run_pose(k: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var pose: Array = POSES[k]
	var ids: Array[StringName] = []
	for id: StringName in pose[1]:
		ids.append(id)
	var live: TechniqueData = _live(pose[0], ids)
	combat.on_techniques_ready([live] as Array[TechniqueData], [TARTARUGA] as Array[MonsterData], PackedInt32Array([0]))
	_label.text = "%d. %s %s\n%s" % [k + 1, live.display_name, str(pose[1]), TechniqueInfo.describe(live)]
	var origin: Vector2 = _caster()
	while true:
		await _clear_field()
		for p: Vector2 in [CIRCLE_AT, CIRCLE_AT + Vector2(1.0, 1.0), CIRCLE_AT + Vector2(0.5, -0.8), Vector2(2.5, 0.0), Vector2(6.5, 0.3), Vector2(4.0, 2.4), Vector2(0.0, -4.5)]:
			_place(origin + p, ENEMY_HP)
		await _wait(0.5)
		_launch(live, _caster())
		await _wait(POSE_EVERY)


# --- Aiuti ----------------------------------------------------------------------

func _caster() -> Vector2:
	return _tamer() + CASTER_OFFSET


func _tamer() -> Vector2:
	var p: Vector3 = tamer.global_position
	return Vector2(p.x, p.z)


# La copia della mossa come quella in campo della squadra (in mano alla
# tartaruga), con le alterazioni ids prese come le prende la squadra.
func _live(move: TechniqueData, ids: Array[StringName] = []) -> TechniqueData:
	var copy: TechniqueData = move.duplicate() as TechniqueData
	copy.type = move.element_in(TARTARUGA, 0)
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
# l'effetto a schermo, poi il combattimento (slot 0 = la tartaruga). Le senza
# mira partono dal mostro.
func _launch(live: TechniqueData, origin: Vector2) -> void:
	var a: Vector2 = origin
	var b: Vector2 = origin
	# Ironclad: qui lo si dà sempre al domatore.
	if live.helps_ally() and live.ally == TechniqueData.ALLY_NONE:
		live.ally = TechniqueData.ALLY_TAMER
	match live.shape:
		TechniqueData.Shape.CIRCLE:
			a = origin + CIRCLE_AT
			b = a
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			b = origin + AIM * live.attack_range
	attack_effects.on_technique_launched(0, live, origin, a, b)
	combat.on_technique_launched(0, live, origin, a, b)


# Quanti HP toglie al domatore un colpo da amount (poi torna pieno). Il
# domatore toglie gli HP interi: le frazioni restano per il colpo dopo (per
# questo i controlli accettano un HP di scarto).
func _tamer_loss(amount: float) -> int:
	tamer.on_heal_requested(1.0)
	var before: int = tamer.hp
	tamer.take_damage(amount)
	var lost: int = before - tamer.hp
	tamer.on_heal_requested(1.0)
	return lost


# Quanto cammina il domatore al secondo di gioco, tenendo premuto "destra" per
# qualche frame (poi torna dov'era).
func _walk_speed() -> float:
	var start: Vector3 = tamer.global_position
	Input.action_press(&"move_right")
	await get_tree().process_frame
	var from: float = tamer.global_position.x
	var seconds: float = 0.0
	for k: int in WALK_FRAMES:
		await get_tree().process_frame
		seconds += get_process_delta_time()
	var walked: float = tamer.global_position.x - from
	Input.action_release(&"move_right")
	await get_tree().process_frame
	tamer.global_position = start
	tamer.position_changed.emit(start)
	return walked / seconds if seconds > 0.0 else 0.0


# La riga della tartaruga (a livello o da obiettivo) col nome dato.
func _turtle_row(name: String) -> MoveEntry:
	for entry: MoveEntry in TARTARUGA.level_moves + TARTARUGA.goal_moves + TARTARUGA.stage_moves:
		if entry.planned_name == name:
			return entry
	return null


func _technique_areas(live: TechniqueData) -> Array:
	return _areas.filter(func(area: Array) -> bool: return (area[4] as AttackInfo).technique == live)


# L'effetto a volume di un foglio della libreria (lo stesso posto in library_volumes).
func _library_volume(sheet: VfxSheet) -> VfxVolume:
	var index: int = attack_effects.config.library.find(sheet)
	return attack_effects.config.library_volumes[index] if index >= 0 and index < attack_effects.config.library_volumes.size() else null


# Gli effetti a volume che il lancio deve aver chiesto, e che siano
# nell'elenco di data/config/volume_effects.tres (anche tutti gli altri chiesti).
func _check_volumes(tag: String, expected: Array) -> void:
	for volume: VfxVolume in expected:
		_check(tag, "effetto a schermo: %s, nell'elenco di volume_effects.tres" % (volume.resource_path.get_file() if volume != null else "-"), volume != null and _volumes.has(volume) and volume_effects.config.volumes.has(volume), _volume_names())
	var outside: PackedStringArray = PackedStringArray()
	for volume: VfxVolume in _volumes:
		if not volume_effects.config.volumes.has(volume):
			outside.append(volume.resource_path.get_file())
	_check(tag, "tutti gli effetti a volume chiesti sono nell'elenco", outside.is_empty(), ", ".join(outside))


func _broken(i: int) -> bool:
	return i != -1 and horde._status[i] & Horde.STATUS_ARMOR_BROKEN != 0


# La distanza del punto p dal segmento da a a b.
static func _segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0) if ab.length_squared() > 0.0 else 0.0
	return p.distance_to(a + ab * t)


func _clear_field() -> void:
	# Prima finiscono le aree e i colpi lasciati dalle prove di prima.
	for burn: Array in combat._burns:
		burn[4] = 0.0
	combat._living.clear()
	combat._leaps.clear()
	combat._stops.clear()
	for trap: Array in combat._traps:
		combat.trap_removed.emit(trap[0])
	combat._traps.clear()
	for wire: Array in combat._wires:
		combat._remove_wire(wire)
	combat._wires.clear()
	combat._update_trap_lures()
	combat._barriers.clear()
	combat._emit_barriers()
	if combat.guard_left() > 0.0:
		for guard: CombatSystem.TamerGuard in combat._guards:
			guard.left = 0.0
		combat._end_guards()
	await get_tree().process_frame
	await get_tree().process_frame
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	kill.can_react = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _caster(), _caster(), CLEAR_RADIUS, kill)
	await get_tree().process_frame
	await get_tree().process_frame
	tamer.on_heal_requested(1.0)


# Un nemico di prova in at, con quella vita (fermo e inchiodato: niente lo
# sposta); risponde il suo indice.
func _place(at: Vector2, hp: float) -> int:
	horde.spawn(1, 0)
	var i: int = horde._count - 1
	horde._pos[i] = at
	horde._knock[i] = Vector2.ZERO
	horde._pin_left[i] = INF
	horde._hp[i] = hp
	return i


# Il nemico i non è inchiodato (si può spingere) ma non cammina.
func _free_still(i: int) -> void:
	horde._pin_left[i] = 0.0
	horde._speed[i] = 0.0


func _find(at: Vector2) -> int:
	for i: int in horde._count:
		if horde._hp[i] > 0.0 and horde._pos[i].distance_to(at) <= FIND_TOLERANCE:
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
	_placed.clear()
	_removed.clear()
	_sprung.clear()
	_slows.clear()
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
	material.albedo_color = Color(0.6, 0.62, 0.66)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	_marker = MeshInstance3D.new()
	_marker.mesh = mesh
	add_child(_marker)


func _finish() -> void:
	if _failures.is_empty():
		print("Metallo: tutto come previsto (%d controlli)." % _checks)
		_label.text = "Metallo: tutto come previsto (%d controlli)" % _checks
	else:
		print("Metallo: %d controlli su %d non vanno:" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - " + failure)
		_label.text = "Metallo: %d controlli non vanno" % _failures.size()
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
		var name: String = volume.resource_path.get_file()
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
