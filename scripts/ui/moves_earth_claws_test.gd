extends CanvasLayer
## Scena di prova del passo M22 delle mosse: Terra e artigli
## (scenes/tests/test_moves_earth_claws.tscn). Le 2 mosse nuove di Terra
## (Upheaval e Ground Pound, coi dati; sono le mosse da obiettivo della talpa)
## e le alterazioni di Forma e Finale accese in questo passo per le mosse di
## Terra e degli artigli (Boulder Toss, Upheaval, Ground Pound, Tremor,
## Sinkhole, Crystal Shower, Rend, Flurry). Niente squadra: la prova fa da
## squadra (il mostro che lancia è la talpa, al posto 0, fermo accanto al
## domatore o spostato a mano). Niente al caso: nemici messi a mano, fermi,
## gli altri tolti.
##
## 1. I dati: genere, gesto della Terra, stato (lo sbilanciato), la riga della
##    lista della talpa collegata al file, la descrizione; le 3 alterazioni
##    nel gioco di ognuna delle 8 mosse di Terra e degli artigli.
## 2. Le mosse nuove: Upheaval (un pilastro stretto, sbilanciato lungo) e
##    Ground Pound (il colpo quando atterra, niente prima), con gli effetti a
##    schermo della libreria.
## 3. Ogni alterazione di Forma e Finale, presa sulla copia della mossa come fa
##    la squadra (MoveAlterationData.apply_to): cambia quello che dice e niente
##    altro (stesso danno per colpo, stesso stato).
## Tremor che parte dal domatore e Flurry che si ricarica a metà se uccide si
## provano nella squadra, in test_alterations (parte 9).
## Alla fine: "Terra e artigli: tutto come previsto (N controlli)." Con
## -- --quit-at-end si chiude da sola; -- --pose=N (1-11) lancia di continuo
## una mossa (vedi POSES) per guardarla.

const UPHEAVAL: TechniqueData = preload("res://data/moves/earth/upheaval.tres")
const GROUND_POUND: TechniqueData = preload("res://data/moves/earth/ground_pound.tres")
const BOULDER_TOSS: TechniqueData = preload("res://data/moves/earth/boulder_toss.tres")
const TREMOR: TechniqueData = preload("res://data/moves/earth/tremor.tres")
const SINKHOLE: TechniqueData = preload("res://data/moves/earth/sinkhole.tres")
const CRYSTAL_SHOWER: TechniqueData = preload("res://data/moves/earth/crystal_shower.tres")
const REND: TechniqueData = preload("res://data/moves/body/rend.tres")
const TAIL_SWEEP: TechniqueData = preload("res://data/moves/body/tail_sweep.tres")
const FLURRY: TechniqueData = preload("res://data/moves/body/flurry.tres")
const TALPA: MonsterData = preload("res://data/monsters/talpa_geode.tres")
const ALTERATIONS: MoveAlterationsConfig = preload("res://data/config/move_alterations.tres")
## Le mosse nuove, il loro gesto e l'obiettivo della riga della talpa.
const NEW_MOVES: Array = [
	[UPHEAVAL, TechniqueData.Gesture.POINT_STRIKE, MoveEntry.Goal.ENEMIES_KNOCKED_DOWN],
	[GROUND_POUND, TechniqueData.Gesture.LEAP, MoveEntry.Goal.FULL_CHARGE_SURFACING],
]
## Le mosse di Terra e degli artigli con le alterazioni accese in questo
## passo, e quali sono (le 3 nel gioco di ognuna, scritte a mano da MOSSE.md).
const MOVES_IN_STEP: Array = [
	[BOULDER_TOSS, ["point_strike_shape", "point_strike_burst", "boulder_toss_finale"]],
	[UPHEAVAL, ["point_strike_shape", "point_strike_burst", "upheaval_trade"]],
	[GROUND_POUND, ["leap_shape", "leap_trade", "ground_pound_burst"]],
	[TREMOR, ["ring_shape", "ring_burst", "tremor_stronger"]],
	[SINKHOLE, ["lingering_shape", "lingering_trade", "sinkhole_finale"]],
	[CRYSTAL_SHOWER, ["rain_shape", "rain_burst", "crystal_shower_finale"]],
	[REND, ["cone_shape", "cone_burst", "rend_stronger"]],
	[FLURRY, ["single_strike_shape", "single_strike_finale", "flurry_burst"]],
]
## Le pose: [mossa, alterazioni prese].
const POSES: Array = [
	[UPHEAVAL, []],
	[GROUND_POUND, []],
	[BOULDER_TOSS, [&"point_strike_shape", &"boulder_toss_finale"]],
	[UPHEAVAL, [&"point_strike_shape"]],
	[UPHEAVAL, [&"upheaval_trade"]],
	[GROUND_POUND, [&"leap_shape"]],
	[SINKHOLE, [&"lingering_shape"]],
	[SINKHOLE, [&"sinkhole_finale"]],
	[CRYSTAL_SHOWER, [&"rain_shape", &"crystal_shower_finale"]],
	[REND, [&"cone_shape"]],
	[FLURRY, [&"single_strike_shape"]],
]
## Il mostro che lancia sta qui rispetto al domatore e mira verso destra.
const CASTER_OFFSET: Vector2 = Vector2(-3.0, 3.0)
const AIM: Vector2 = Vector2.RIGHT
## Il centro mirato dei colpi su un cerchio, rispetto al mostro.
const CIRCLE_AT: Vector2 = Vector2(7.0, 0.0)
const ENEMY_HP: float = 1000.0
const DAMAGE_TOLERANCE: float = 0.001
const SIZE_TOLERANCE: float = 0.001
const FIND_TOLERANCE: float = 0.05
const SECONDS_TOLERANCE: float = 0.05
## Secondi di gioco da aspettare.
const WAIT_SHORT: float = 0.15
const WAIT_TICKS: float = 1.0
const POSE_EVERY: float = 3.0
const CLEAR_RADIUS: float = 200.0
## Quanto si aspetta al massimo che finiscano le aree delle prove di prima.
const CLEAR_WAIT: float = 8.0
const KILL_DAMAGE: float = 1.0e9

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
## Dov'è il mostro che lancia, rispetto al posto solito (le prove che lo spostano).
var _caster_shift: Vector2 = Vector2.ZERO

var _capturing: bool = false
var _areas: Array = []  # [forma, a, b, misura, colpo, secondi di gioco]
var _grounds: Array = []  # [forma, a, b, misura, secondi, variante]
var _shown: Array = []  # [forma, a, b, misura, variante]
var _volumes: Array[VfxVolume] = []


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
	# Il combattimento sa dov'è il mostro (le aree che lo seguono).
	combat.on_monster_positions_changed(PackedVector2Array([at]))


# --- Le prove -------------------------------------------------------------------

func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	# Il mostro al posto 0 è la talpa (l'elemento degli artigli).
	var live: TechniqueData = _live(UPHEAVAL)
	combat.on_techniques_ready([live] as Array[TechniqueData], [TALPA] as Array[MonsterData], PackedInt32Array([0]))
	_check_data()
	_label.text = "Mosse nuove"
	await _test_upheaval()
	await _test_ground_pound()
	_label.text = "Alterazioni"
	await _test_boulder_center()
	await _test_three_falls()
	await _test_pit_holds()
	await _test_lodged()
	await _test_triangle(BOULDER_TOSS)
	await _test_triangle(UPHEAVAL)
	await _test_bounce()
	await _test_upheaval_trade()
	await _test_landing_ring()
	await _test_tremor_from_tamer()
	await _test_sinkhole_follows()
	await _test_sinkhole_close()
	await _test_crystals_follow()
	await _test_shards()
	await _test_rend_wounds()
	await _test_rend_ring()
	await _test_tail_back()
	await _test_flurry_second()
	_finish()


# 1. I dati delle mosse nuove e le alterazioni del passo.
func _check_data() -> void:
	for row: Array in NEW_MOVES:
		var move: TechniqueData = row[0]
		var tag: String = move.display_name
		_check(tag, "catalogo della Terra, gesto giusto e della Terra", move.move_kind == TechniqueData.MoveKind.ELEMENT and move.gesture == row[1] and move.type.gestures.has(move.gesture) and move.resource_path.get_base_dir().ends_with("/earth"), "genere %d, gesto %d" % [move.move_kind, move.gesture])
		_check(tag, "lascia lo sbilanciato (solo Upheaval), o soltanto il segno", (move.element_state() == TypeData.ElementState.UNBALANCED) == (move == UPHEAVAL) and move.leaves_mark, "")
		var entry: MoveEntry = _talpa_row(move.display_name)
		_check(tag, "la riga da obiettivo della talpa (%s) è collegata al file" % MoveEntry.Goal.keys()[row[2]], entry != null and entry.move == move and entry.goal == row[2] and MovesSystem.COUNTED_GOALS.has(entry.goal), "")
		_check(tag, "la descrizione si scrive: \"%s\"" % TechniqueInfo.describe(move), TechniqueInfo.describe(move) != "", "")
	for row: Array in MOVES_IN_STEP:
		var move: TechniqueData = row[0]
		var names: PackedStringArray = PackedStringArray()
		for alteration: MoveAlterationData in _rules().alteration_options_for(move, {}):
			names.append(String(alteration.id))
		_check(move.display_name, "le sue 3 alterazioni sono nel gioco (%s)" % ", ".join(names), names == PackedStringArray(row[1]), "attese %s" % ", ".join(PackedStringArray(row[1])))
	# Le Forme dei gesti accese qui restano spente per le mosse degli altri gruppi.
	var others: PackedStringArray = PackedStringArray()
	# (Dal passo M28 tutte le mosse nel gioco col colpo su un punto accendono
	# la sua Forma: si prova su una copia di Boulder Toss che non la accende
	# per sé, cioè senza gesture_alterations_ready, come una mossa di un
	# gruppo che non l'ha ancora fatta.)
	var bare: TechniqueData = (load("res://data/moves/earth/boulder_toss.tres") as TechniqueData).duplicate() as TechniqueData
	bare.gesture_alterations_ready = PackedInt32Array()
	for alteration: MoveAlterationData in ALTERATIONS.of_gesture(bare.gesture):
		if alteration.family == MoveAlterationData.Family.SHAPE and ALTERATIONS.is_in_game(alteration, bare):
			others.append("%s: %s" % [bare.display_name, alteration.id])
	_check("dati", "la Forma del colpo su un punto non si accende da sola (una copia di Boulder Toss che non la accende per sé non ce l'ha)", others.is_empty(), ", ".join(others))


# Le regole dei potenziamenti, come le legge la squadra.
func _rules() -> MoveUpgradesConfig:
	return load("res://data/config/move_upgrades.tres") as MoveUpgradesConfig


# Upheaval: un pilastro stretto sotto il punto; lo sbilanciato dura molto di
# più di quello normale della Terra.
func _test_upheaval() -> void:
	var tag: String = "Upheaval"
	var live: TechniqueData = _live(UPHEAVAL)
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var inside: Vector2 = center + Vector2(0.0, live.radius * 0.6)
	var outside: Vector2 = center + Vector2(live.radius + 1.0, 0.0)
	_place(inside, ENEMY_HP)
	_place(outside, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	var hits: Array = _technique_areas(live)
	_check(tag, "un cerchio di raggio %s nel punto mirato, della Terra, fa reagire" % _num(live.radius), hits.size() == 1 and hits[0][0] == TechniqueData.Shape.CIRCLE and (hits[0][1] as Vector2).distance_to(center) <= SIZE_TOLERANCE and absf(hits[0][3] - live.radius) <= SIZE_TOLERANCE and (hits[0][4] as AttackInfo).can_react and (hits[0][4] as AttackInfo).attack_type == live.type, str(hits.size()))
	var i: int = _find(inside)
	_check(tag, "chi è dentro: %s di danno e sbilanciato %s s (quello normale della Terra: %s s)" % [_num(live.damage), _num(live.unbalance_seconds), _num(live.type.state_seconds)], i != -1 and absf(ENEMY_HP - horde._hp[i] - live.damage) <= DAMAGE_TOLERANCE and absf(horde._unbalance_left[i] - live.unbalance_seconds) <= SECONDS_TOLERANCE and live.unbalance_seconds > live.type.state_seconds * 2.0, "sbilanciato %s" % (_num(horde._unbalance_left[i]) if i != -1 else "?"))
	var o: int = _find(outside)
	_check(tag, "chi è fuori: niente", o != -1 and is_equal_approx(horde._hp[o], ENEMY_HP) and horde._status[o] == 0, "")
	await _wait(WAIT_SHORT)
	_capturing = false
	_check_volumes(tag, [attack_effects.config.spikes_volume])


# Ground Pound: il mostro salta sul punto e piomba giù; il colpo quando atterra.
func _test_ground_pound() -> void:
	var tag: String = "Ground Pound"
	var live: TechniqueData = _live(GROUND_POUND)
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var inside: Vector2 = center + Vector2(-live.radius * 0.5, 0.0)
	var outside: Vector2 = center + Vector2(0.0, live.radius + 1.0)
	_place(inside, ENEMY_HP)
	_place(outside, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	var flight: float = origin.distance_to(center) / live.dash_speed
	_check(tag, "al lancio niente: il mostro è in volo", _technique_areas(live).is_empty() and is_equal_approx(_hp_at(inside), ENEMY_HP), "")
	await _wait(flight * 0.6)
	_check(tag, "a metà salto ancora niente", _technique_areas(live).is_empty(), "")
	await _wait(flight * 0.4 + WAIT_SHORT)
	_capturing = false
	var hits: Array = _technique_areas(live)
	# Più lungo è il salto, più fa male.
	var far: float = 1.0 + minf(origin.distance_to(center) * live.leap_growth, live.leap_growth_max)
	_check(tag, "atterrato (%s s): un cerchio di raggio %s nel punto, %s di danno, fa reagire" % [_num(flight), _num(live.radius), _num(live.damage * far)], hits.size() == 1 and (hits[0][1] as Vector2).distance_to(center) <= SIZE_TOLERANCE and absf(hits[0][3] - live.radius) <= SIZE_TOLERANCE and is_equal_approx((hits[0][4] as AttackInfo).damage, live.damage * far) and (hits[0][4] as AttackInfo).can_react, str(hits.size()))
	var i: int = _find(inside)
	_check(tag, "chi è dentro: il danno e il segno della Terra, niente sbilanciato; chi è fuori niente", i != -1 and absf(ENEMY_HP - horde._hp[i] - live.damage * far) <= DAMAGE_TOLERANCE and horde._unbalance_left[i] <= 0.0 and horde._mark[i] != 0 and is_equal_approx(_hp_at(outside), ENEMY_HP), "sbilanciato %s" % (_num(horde._unbalance_left[i]) if i != -1 else "?"))
	_check(tag, "niente a terra dopo (non è un balzo di fuoco)", _grounds.is_empty() and combat._burns.is_empty(), str(_grounds.size()))
	_check(tag, "si vede l'onda d'urto all'atterraggio", _shown.size() == 1 and _shown[0][4] == TechniqueData.Vfx.SHOCKWAVE, str(_shown))
	_check_volumes(tag, [attack_effects.config.slam_volume])


# --- 3. Le alterazioni ------------------------------------------------------

# La Forma del colpo su un punto: tre colpi più piccoli a triangolo, attorno
# al punto. Senza: chi è appena oltre il bordo, dalla parte opposta al mostro,
# non è preso; con: lo prende la punta lontana (una volta sola). Stesso danno
# per colpo, stesso stato.
func _test_triangle(move: TechniqueData) -> void:
	var tag: String = "%s, tre colpi a triangolo" % move.display_name
	var plain: TechniqueData = _live(move)
	var split: TechniqueData = _live(move, [&"point_strike_shape"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	var beyond: Vector2 = center + AIM * (plain.radius + horde.enemy_types[0].radius + plain.radius * 0.15)
	_place(beyond, ENEMY_HP)
	await get_tree().process_frame
	_launch(plain, origin)
	_check(tag, "senza: chi è appena oltre il bordo, dalla parte opposta al mostro, non è preso", is_equal_approx(_hp_at(beyond), ENEMY_HP), "vita %s" % _num(_hp_at(beyond)))
	await _clear_field()
	var points: PackedVector2Array = split.strike_points(origin, center, split.radius)
	for point: Vector2 in points:
		_place(point, ENEMY_HP)
	_place(beyond, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(split, origin)
	_capturing = false
	var hits: Array = _technique_areas(split)
	var shapes_ok: bool = hits.size() == 3
	for k: int in hits.size():
		shapes_ok = shapes_ok and hits[k][0] == TechniqueData.Shape.CIRCLE and absf(hits[k][3] - plain.radius * 0.6) <= SIZE_TOLERANCE and (hits[k][1] as Vector2).distance_to(points[k]) <= SIZE_TOLERANCE and absf((hits[k][1] as Vector2).distance_to(center) - split.radius * split.split_spread) <= SIZE_TOLERANCE
	_check(tag, "tre cerchi di raggio %s (0,6 volte) attorno al punto mirato, il primo dalla parte opposta al mostro" % _num(plain.radius * 0.6), shapes_ok and points[0].x > center.x, str(hits.size()))
	var each: bool = true
	var due: float = plain.damage * (1.0 + plain.center_bonus)
	for point: Vector2 in points:
		var i: int = _find(point)
		each = each and i != -1 and absf(ENEMY_HP - horde._hp[i] - due) <= DAMAGE_TOLERANCE and (horde._status[i] & Horde.STATUS_UNBALANCED != 0) == (move == UPHEAVAL)
	_check(tag, "ogni punta prende il danno di prima (%s)" % _num(due), each, "")
	_check(tag, "chi è appena oltre il bordo lo prende la punta lontana, una volta (%s)" % _num(ENEMY_HP - _hp_at(beyond)), absf(ENEMY_HP - _hp_at(beyond) - plain.damage) <= DAMAGE_TOLERANCE, "")
	_check(tag, "fanno reagire tutti e tre i colpi", hits.size() == 3 and hits.all(func(h: Array) -> bool: return (h[4] as AttackInfo).can_react), "")


# Boulder Toss col suo Finale: il macigno rimbalza una volta più avanti, nella
# direzione del lancio, con metà danno. Con la Forma: rimbalza ogni colpo.
func _test_bounce() -> void:
	var tag: String = "Boulder Toss, rimbalza"
	var plain: TechniqueData = _live(BOULDER_TOSS)
	var bounce: TechniqueData = _live(BOULDER_TOSS, [&"boulder_toss_finale"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var landing: Vector2 = center + AIM * plain.radius * bounce.bounce_distance
	var beyond: Vector2 = landing + AIM * (plain.radius * 0.5)
	await _clear_field()
	_place(beyond, ENEMY_HP)
	_begin_capture()
	_launch(plain, origin)
	await _wait(bounce.bounce_seconds + WAIT_SHORT)
	_capturing = false
	_check(tag, "senza: un colpo solo, chi è più avanti non è toccato", _technique_areas(plain).size() == 1 and is_equal_approx(_hp_at(beyond), ENEMY_HP), "")
	await _clear_field()
	_place(center, ENEMY_HP)
	_place(beyond, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(bounce, origin)
	var first: Array = _technique_areas(bounce)
	_check(tag, "con: al lancio lo stesso colpo di prima (raggio %s, %s di danno), chi è più avanti per ora no" % [_num(plain.radius), _num(plain.damage)], first.size() == 1 and (first[0][1] as Vector2).distance_to(center) <= SIZE_TOLERANCE and absf(first[0][3] - plain.radius) <= SIZE_TOLERANCE and is_equal_approx((first[0][4] as AttackInfo).damage, plain.damage) and is_equal_approx(_hp_at(beyond), ENEMY_HP), "")
	await _wait(bounce.bounce_seconds + WAIT_SHORT)
	_capturing = false
	var hits: Array = _technique_areas(bounce)
	var second: Array = hits[1] if hits.size() == 2 else []
	_check(tag, "dopo %s s il rimbalzo: un cerchio uguale %s più avanti nella direzione del lancio, metà danno (%s), senza reazioni" % [_num(bounce.bounce_seconds), _num(plain.radius * bounce.bounce_distance), _num(plain.damage * 0.5)], hits.size() == 2 and (second[1] as Vector2).distance_to(landing) <= SIZE_TOLERANCE and absf(second[3] - plain.radius) <= SIZE_TOLERANCE and is_equal_approx((second[4] as AttackInfo).damage, plain.damage * 0.5) and not (second[4] as AttackInfo).can_react, str(hits.size()))
	_check(tag, "chi è più avanti prende metà danno (%s); chi era al centro solo il primo colpo" % _num(ENEMY_HP - _hp_at(beyond)), absf(ENEMY_HP - _hp_at(beyond) - plain.damage * 0.5 * (1.0 + plain.center_bonus)) <= DAMAGE_TOLERANCE and absf(ENEMY_HP - _hp_at(center) - plain.damage * (1.0 + plain.center_bonus)) <= DAMAGE_TOLERANCE, "")
	_check(tag, "si vede anche il rimbalzo", _shown.size() == 1 and (_shown[0][1] as Vector2).distance_to(landing) <= SIZE_TOLERANCE, str(_shown.size()))
	# Con la Forma a triangolo rimbalza ogni colpo, nella stessa direzione.
	tag = "Boulder Toss, tre a triangolo che rimbalzano"
	var both: TechniqueData = _live(BOULDER_TOSS, [&"point_strike_shape", &"boulder_toss_finale"])
	await _clear_field()
	_begin_capture()
	_launch(both, origin)
	await _wait(both.bounce_seconds + WAIT_SHORT)
	_capturing = false
	hits = _technique_areas(both)
	var points: PackedVector2Array = both.strike_points(origin, center, both.radius)
	var ok: bool = hits.size() == 6
	for k: int in mini(hits.size() - 3, 3):
		ok = ok and (hits[k + 3][1] as Vector2).distance_to(points[k] + AIM * both.radius * both.bounce_distance) <= SIZE_TOLERANCE and is_equal_approx((hits[k + 3][4] as AttackInfo).damage, plain.damage * 0.5)
	_check(tag, "tre colpi e tre rimbalzi, ognuno più avanti del suo colpo", ok, str(hits.size()))


# Upheaval col suo Scambio: pilastro largo il doppio, ma lo sbilanciato dura
# quanto quello normale della Terra.
func _test_upheaval_trade() -> void:
	var tag: String = "Upheaval, pilastro doppio"
	var trade: TechniqueData = _live(UPHEAVAL, [&"upheaval_trade"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var wide: Vector2 = center + Vector2(0.0, UPHEAVAL.radius * 1.6)
	await _clear_field()
	_place(wide, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(trade, origin)
	_capturing = false
	var hits: Array = _technique_areas(trade)
	_check(tag, "un cerchio di raggio %s (il doppio), stesso danno (%s)" % [_num(UPHEAVAL.radius * 2.0), _num(UPHEAVAL.damage)], hits.size() == 1 and absf(hits[0][3] - UPHEAVAL.radius * 2.0) <= SIZE_TOLERANCE and is_equal_approx((hits[0][4] as AttackInfo).damage, UPHEAVAL.damage), str(hits.size()))
	var i: int = _find(wide)
	_check(tag, "chi era fuori dal pilastro stretto è preso, sbilanciato quanto quello normale (%s s, non %s)" % [_num(trade.type.state_seconds), _num(UPHEAVAL.unbalance_seconds)], i != -1 and absf(ENEMY_HP - horde._hp[i] - UPHEAVAL.damage) <= DAMAGE_TOLERANCE and absf(horde._unbalance_left[i] - trade.type.state_seconds) <= SECONDS_TOLERANCE, "sbilanciato %s" % (_num(horde._unbalance_left[i]) if i != -1 else "?"))


# Ground Pound con la Forma del salto: l'atterraggio diventa un anello che si
# allarga fino al doppio del raggio; ognuno è preso una volta, quando
# l'anello lo raggiunge.
func _test_landing_ring() -> void:
	var tag: String = "Ground Pound, anello che si allarga"
	var plain: TechniqueData = _live(GROUND_POUND)
	var ring: TechniqueData = _live(GROUND_POUND, [&"leap_shape"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var near: Vector2 = center + Vector2(0.0, plain.radius * 0.3)
	var far: Vector2 = center + Vector2(0.0, plain.radius * 1.6)
	var outside: Vector2 = center + Vector2(0.0, -(plain.radius * ring.landing_ring + 1.0))
	var flight: float = origin.distance_to(center) / plain.dash_speed
	await _clear_field()
	_place(far, ENEMY_HP)
	await get_tree().process_frame
	_launch(plain, origin)
	await _wait(flight + WAIT_SHORT)
	_check(tag, "senza: chi è a %s dal punto (fuori dal cerchio di %s) non è preso" % [_num(plain.radius * 1.6), _num(plain.radius)], is_equal_approx(_hp_at(far), ENEMY_HP), "")
	await _clear_field()
	_place(near, ENEMY_HP)
	_place(far, ENEMY_HP)
	_place(outside, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(ring, origin)
	await _wait(flight + ring.ring_seconds * 0.2)
	_check(tag, "appena atterrato l'anello prende chi è vicino, non ancora chi è lontano", _hp_at(near) < ENEMY_HP and is_equal_approx(_hp_at(far), ENEMY_HP), "")
	await _wait(ring.ring_seconds + WAIT_SHORT)
	_capturing = false
	var due: float = plain.damage * (1.0 + minf(CIRCLE_AT.length() * plain.leap_growth, plain.leap_growth_max))
	_check(tag, "allargandosi prende anche chi è lontano; tutti e due una volta sola (%s di danno)" % _num(due), absf(ENEMY_HP - _hp_at(near) - due) <= DAMAGE_TOLERANCE and absf(ENEMY_HP - _hp_at(far) - due) <= DAMAGE_TOLERANCE, "%s, %s" % [_num(ENEMY_HP - _hp_at(near)), _num(ENEMY_HP - _hp_at(far))])
	_check(tag, "chi è fuori anche dall'anello finale (%s) mai" % _num(plain.radius * ring.landing_ring), is_equal_approx(_hp_at(outside), ENEMY_HP), "")
	var hits: Array = _technique_areas(ring)
	var biggest: float = 0.0
	var holes: bool = hits.size() > 2
	for k: int in hits.size():
		biggest = maxf(biggest, hits[k][3])
		holes = holes and (hits[k][1] as Vector2).distance_to(center) <= SIZE_TOLERANCE and (k == 0 or is_equal_approx((hits[k][4] as AttackInfo).inner_radius, hits[k - 1][3]))
	_check(tag, "%d pezzi d'anello attorno al punto, ognuno dal bordo di quello prima, fino a %s" % [hits.size(), _num(biggest)], holes and absf(biggest - plain.radius * ring.landing_ring) <= SIZE_TOLERANCE, "")
	var stamps: Array = hits.map(func(h: Array) -> float: return h[5])
	var spread: float = stamps.max() - stamps.min() if not stamps.is_empty() else 0.0
	_check(tag, "l'anello si allarga in %s s (%s s fra il primo e l'ultimo pezzo)" % [_num(ring.ring_seconds), _num(spread)], spread > ring.ring_seconds * 0.7 and spread <= ring.ring_seconds + SECONDS_TOLERANCE, "")
	_check(tag, "si vede un'onda grande quanto l'anello finale", _shown.size() == 1 and absf(_shown[0][3] - plain.radius * ring.landing_ring) <= SIZE_TOLERANCE, str(_shown))


# Tremor con la Forma dell'onda: parte dal domatore. Qui solo i dati e il
# colpo nel punto dove la squadra la fa partire (il domatore): che la squadra
# la lanci da lì si prova in test_alterations (parte 9).
func _test_tremor_from_tamer() -> void:
	var tag: String = "Tremor, parte dal domatore"
	var plain: TechniqueData = _live(TREMOR)
	var from_tamer: TechniqueData = _live(TREMOR, [&"ring_shape"])
	_check(tag, "senza mira come prima, stesso raggio e danno; segnata \"parte dal domatore\"", from_tamer.from_tamer and not plain.from_tamer and from_tamer.shape == TechniqueData.Shape.NO_AIM and is_equal_approx(from_tamer.radius, plain.radius) and is_equal_approx(from_tamer.damage, plain.damage) and TechniqueInfo.describe(from_tamer).contains("parte dal domatore"), TechniqueInfo.describe(from_tamer))
	await _clear_field()
	var at_tamer: Vector2 = _tamer()
	var by_tamer: Vector2 = at_tamer + Vector2(0.0, -plain.radius * 0.5)
	_place(by_tamer, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	attack_effects.on_technique_launched(0, from_tamer, _caster(), at_tamer, at_tamer)
	combat.on_technique_launched(0, from_tamer, _caster(), at_tamer, at_tamer)
	_capturing = false
	var hits: Array = _technique_areas(from_tamer)
	_check(tag, "il cerchio è attorno al domatore e prende chi gli sta vicino", hits.size() == 1 and (hits[0][1] as Vector2).distance_to(at_tamer) <= SIZE_TOLERANCE and absf(ENEMY_HP - _hp_at(by_tamer) - plain.damage) <= DAMAGE_TOLERANCE, str(hits.size()))


# Sinkhole con la Forma dell'area che resta: segue il mostro.
func _test_sinkhole_follows() -> void:
	var tag: String = "Sinkhole, segue il mostro"
	var follow: TechniqueData = _live(SINKHOLE, [&"lingering_shape"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var shift: Vector2 = Vector2(0.0, follow.radius * 3.0)
	await _clear_field()
	_place(center, ENEMY_HP)
	_place(center + shift, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(follow, origin)
	await _wait(WAIT_SHORT)
	_caster_shift = shift
	await _wait(WAIT_SHORT)
	var reached: float = _hp_at(center + shift)
	var mark: int = _areas.size()
	await _wait(WAIT_TICKS)
	_capturing = false
	var late: Array = _areas.slice(mark).filter(func(h: Array) -> bool: return (h[4] as AttackInfo).technique == follow)
	_check(tag, "spostato il mostro, la voragine va con lui: gli scatti dopo (%d) sono tutti nel posto nuovo" % late.size(), late.size() >= 2 and late.all(func(h: Array) -> bool: return (h[1] as Vector2).distance_to(center + shift) <= SIZE_TOLERANCE), "")
	_check(tag, "chi è dove è arrivata prende danno", _hp_at(center + shift) < reached, "")
	_check(tag, "a terra si rivede dov'è (polvere)", _grounds.size() >= 2 and (_grounds[_grounds.size() - 1][1] as Vector2).distance_to(center + shift) <= SIZE_TOLERANCE and _grounds.all(func(g: Array) -> bool: return g[5] == TechniqueData.Vfx.CRACKS), "%d" % _grounds.size())
	_caster_shift = Vector2.ZERO


# Boulder Toss: nel mezzo il triplo, attorno il danno normale.
func _test_boulder_center() -> void:
	var tag: String = "Boulder Toss"
	var live: TechniqueData = _live(BOULDER_TOSS)
	await _clear_field()
	var center: Vector2 = _caster() + CIRCLE_AT
	var side: Vector2 = center + Vector2(0.0, live.radius * 0.9)
	_place(center, ENEMY_HP)
	_place(side, ENEMY_HP)
	_launch(live, _caster())
	_check(tag, "nel mezzo %s di danno, attorno %s; niente sbilanciato" % [_num(ENEMY_HP - _hp_at(center)), _num(ENEMY_HP - _hp_at(side))], is_equal_approx(ENEMY_HP - _hp_at(center), live.damage * 3.0) and is_equal_approx(ENEMY_HP - _hp_at(side), live.damage) and horde._status[_find(center)] == 0, "")


# Un colpo qualunque, che può mandare a terra chi è sbilanciato.
func _tap(at: Vector2) -> void:
	var tap: AttackInfo = AttackInfo.new(1.0, null, true)
	tap.leaves_mark = false
	tap.can_react = true
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.3, tap)


func _stand_up(at: Vector2) -> void:
	horde._down_left[_find(at)] = 0.001
	await get_tree().process_frame
	await get_tree().process_frame


# Upheaval: lo sbilanciato vale per tre cadute.
func _test_three_falls() -> void:
	var tag: String = "Upheaval"
	var live: TechniqueData = _live(UPHEAVAL)
	await _clear_field()
	var center: Vector2 = _caster() + CIRCLE_AT
	_place(center, ENEMY_HP)
	_launch(live, _caster())
	var falls: int = 0
	for k: int in 5:
		_tap(center)
		if horde._state[_find(center)] == Horde.STATE_DOWNED:
			falls += 1
			await _stand_up(center)
	_check(tag, "cade a ogni colpo per 3 volte, poi non più (%d)" % falls, falls == 3 and live.unbalance_falls == 3, "")


# Sinkhole: chi è a terra lì dentro si rialza solo quando si richiude; non sbilancia.
func _test_pit_holds() -> void:
	var tag: String = "Sinkhole"
	var live: TechniqueData = _live(SINKHOLE)
	await _clear_field()
	var center: Vector2 = _caster() + CIRCLE_AT
	var outside: Vector2 = center + Vector2(0.0, live.radius + 2.0)
	for at: Vector2 in [center, outside]:
		_place(at, ENEMY_HP)
	_launch(live, _caster())
	_check(tag, "non sbilancia chi ci entra", horde._status[_find(center)] == 0, "")
	for at: Vector2 in [center, outside]:
		var i: int = _find(at)
		horde._status[i] |= Horde.STATUS_UNBALANCED
		horde._unbalance_left[i] = 1.0
		horde._unbalance_falls[i] = 1
		_tap(at)
	await _wait(live.duration - 0.5)
	_check(tag, "poco prima che si richiuda chi è dentro è ancora a terra, chi è fuori è in piedi da un pezzo", horde._state[_find(center)] == Horde.STATE_DOWNED and horde._state[_find(outside)] == Horde.STATE_NORMAL, "")
	await _wait(1.0)
	_check(tag, "richiusa, si rialza", horde._state[_find(center)] == Horde.STATE_NORMAL, "")


# Crystal Shower: i cristalli restano addosso e scoppiano quando il nemico cade.
func _test_lodged() -> void:
	var tag: String = "Crystal Shower"
	var live: TechniqueData = _live(CRYSTAL_SHOWER)
	await _clear_field()
	var bursts: Array = []
	var note: Callable = func(point: Vector2, _attack: AttackInfo) -> void: bursts.append(point)
	horde.lodged_burst.connect(note)
	horde.lodged_burst.connect(combat.on_lodged_burst)
	var at: Vector2 = _caster() + CIRCLE_AT
	var near: Vector2 = at + Vector2(0.0, 1.3)
	_place(at, ENEMY_HP)
	_place(near, ENEMY_HP)
	for k: int in 6:
		var crystal: AttackInfo = AttackInfo.new(live.damage, live.type, false)
		crystal.lodge_damage = live.lodge_damage
		crystal.lodge_max = live.lodge_max
		crystal.lodge_seconds = live.lodge_seconds
		horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.3, crystal)
	var i: int = _find(at)
	_check(tag, "sei cristalli a segno: ne restano conficcati %d, il massimo" % horde._lodged[i], horde._lodged[i] == live.lodge_max, "")
	horde._status[i] |= Horde.STATUS_UNBALANCED
	horde._unbalance_left[i] = 1.0
	horde._unbalance_falls[i] = 1
	var before: float = horde._hp[i]
	var beside: float = _hp_at(near)
	_tap(at)
	var due: float = 1.0 + live.lodge_damage * live.lodge_max * horde.combat_config.downed_damage_taken
	_check(tag, "quando cade scoppiano tutti (%s di danno, preso a terra), il vicino non prende niente" % _num(before - _hp_at(at)), is_equal_approx(before - _hp_at(at), due) and is_equal_approx(_hp_at(near), beside) and bursts.size() == 1 and horde._lodged[_find(at)] == 0, "atteso %s" % _num(due))
	await _clear_field()
	_place(at, ENEMY_HP)
	_launch(live, _caster())
	await _wait(live.duration + WAIT_SHORT)
	_check(tag, "lanciata davvero ne lascia (%d), e senza sbilanciare" % horde._lodged[_find(at)], horde._lodged[_find(at)] > 0 and horde._status[_find(at)] == 0, "")
	await _wait(live.lodge_seconds)
	_check(tag, "dopo %s s i cristalli si staccano" % _num(live.lodge_seconds), horde._lodged[_find(at)] == 0, "")
	horde.lodged_burst.disconnect(note)
	horde.lodged_burst.disconnect(combat.on_lodged_burst)


# Sinkhole col suo Finale: quando si richiude colpisce chi è ancora dentro.
func _test_sinkhole_close() -> void:
	var tag: String = "Sinkhole, si richiude"
	var plain: TechniqueData = _live(SINKHOLE)
	var close: TechniqueData = _live(SINKHOLE, [&"sinkhole_finale"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var big: float = plain.damage * close.close_hit
	await _clear_field()
	_begin_capture()
	_launch(plain, origin)
	await _wait(plain.duration + WAIT_SHORT)
	_capturing = false
	_check(tag, "senza: nessun colpo grosso alla fine (solo il lancio)", _technique_areas(plain).filter(func(h: Array) -> bool: return (h[4] as AttackInfo).damage >= plain.damage - DAMAGE_TOLERANCE).size() == 1, "")
	await _clear_field()
	_begin_capture()
	_launch(close, origin)
	await _wait(close.duration - 0.3)
	var still: Vector2 = center + Vector2(close.radius * 0.5, 0.0)
	var outside: Vector2 = center + Vector2(0.0, close.radius + 1.0)
	_place(still, ENEMY_HP)
	_place(outside, ENEMY_HP)
	await _wait(0.6)
	_capturing = false
	var closing: Array = _technique_areas(close).filter(func(h: Array) -> bool: return is_equal_approx((h[4] as AttackInfo).damage, big))
	_check(tag, "con: quando si richiude un colpo da %s (1,5 volte il lancio) su tutto il cerchio, senza reazioni" % _num(big), closing.size() == 1 and (closing[0][1] as Vector2).distance_to(center) <= SIZE_TOLERANCE and absf(closing[0][3] - close.radius) <= SIZE_TOLERANCE and not (closing[0][4] as AttackInfo).can_react, str(closing.size()))
	var lost: float = ENEMY_HP - _hp_at(still)
	_check(tag, "chi è ancora dentro lo prende (%s in tutto, con gli ultimi scatti)" % _num(lost), lost >= big - DAMAGE_TOLERANCE and lost <= big + close.damage_per_second, "")
	_check(tag, "chi è fuori no", is_equal_approx(_hp_at(outside), ENEMY_HP), "")
	_check(tag, "si vede l'onda quando si richiude", _shown.size() == 1 and _shown[0][4] == TechniqueData.Vfx.SHOCKWAVE, str(_shown.size()))


# Crystal Shower con la Forma della pioggia: segue il domatore. Il domatore si
# sposta a metà pioggia: i cristalli dopo cadono spostati come lui.
func _test_crystals_follow() -> void:
	var tag: String = "Crystal Shower, segue il domatore"
	var plain: TechniqueData = _live(CRYSTAL_SHOWER)
	var follow: TechniqueData = _live(CRYSTAL_SHOWER, [&"rain_shape"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var shift: Vector2 = Vector2(0.0, -6.0)
	var home: Vector3 = tamer.global_position
	var expected: PackedVector2Array = PackedVector2Array()
	for n: int in plain.hits:
		expected.append(center + Vector2.from_angle(CombatSystem.GOLDEN_ANGLE * n) * plain.radius * sqrt((n + 0.5) / plain.hits))
	await _clear_field()
	_begin_capture()
	_launch(plain, origin)
	await _wait(plain.duration * 0.5)
	combat.on_tamer_position_changed(home + Vector3(shift.x, 0.0, shift.y))
	await _wait(plain.duration * 0.5 + WAIT_SHORT)
	_capturing = false
	combat.on_tamer_position_changed(home)
	var flashes: Array = _crystal_flashes()
	_check(tag, "senza: i %d cristalli cadono tutti nel cerchio mirato, anche se il domatore si sposta" % plain.hits, flashes.size() == plain.hits and range(flashes.size()).all(func(n: int) -> bool: return (flashes[n][1] as Vector2).distance_to(expected[n]) <= SIZE_TOLERANCE), str(flashes.size()))
	await _clear_field()
	_begin_capture()
	_launch(follow, origin)
	await _wait(follow.duration * 0.5)
	var before: int = _crystal_flashes().size()
	combat.on_tamer_position_changed(home + Vector3(shift.x, 0.0, shift.y))
	await _wait(follow.duration * 0.5 + WAIT_SHORT)
	_capturing = false
	combat.on_tamer_position_changed(home)
	flashes = _crystal_flashes()
	var ok: bool = flashes.size() == follow.hits and before > 0 and before < follow.hits
	for n: int in flashes.size():
		var where: Vector2 = expected[n] if n < before else expected[n] + shift
		ok = ok and (flashes[n][1] as Vector2).distance_to(where) <= SIZE_TOLERANCE
	_check(tag, "con: i primi %d cadono dove si è mirato, gli altri %d spostati come il domatore" % [before, flashes.size() - before], ok, str(flashes.size()))


# Crystal Shower col suo Finale: i cristalli restano a terra come schegge.
func _test_shards() -> void:
	var tag: String = "Crystal Shower, schegge"
	var plain: TechniqueData = _live(CRYSTAL_SHOWER)
	var shards: TechniqueData = _live(CRYSTAL_SHOWER, [&"crystal_shower_finale"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	_begin_capture()
	_launch(plain, origin)
	await _wait(plain.duration + WAIT_SHORT)
	_capturing = false
	_check(tag, "senza: niente a terra", _grounds.is_empty(), str(_grounds.size()))
	await _clear_field()
	_begin_capture()
	_launch(shards, origin)
	await _wait(shards.duration + WAIT_SHORT)
	var ok: bool = _grounds.size() == shards.hits
	for n: int in mini(_grounds.size(), shards.hits):
		var point: Vector2 = center + Vector2.from_angle(CombatSystem.GOLDEN_ANGLE * n) * shards.radius * sqrt((n + 0.5) / shards.hits)
		ok = ok and (_grounds[n][1] as Vector2).distance_to(point) <= SIZE_TOLERANCE and absf(_grounds[n][3] - shards.hit_radius) <= SIZE_TOLERANCE and is_equal_approx(_grounds[n][4], shards.shard_seconds) and _grounds[n][5] == TechniqueData.Vfx.SPIKES
	_check(tag, "con: una scheggia per cristallo (%d), dove è caduto, grande come il suo colpo (%s), per %s s, a spuntoni" % [_grounds.size(), _num(shards.hit_radius), _num(shards.shard_seconds)], ok, "")
	# Un nemico che passa sopra una scheggia, a pioggia finita.
	var first: Vector2 = center + Vector2.from_angle(0.0) * shards.radius * sqrt(0.5 / shards.hits)
	_place(first, ENEMY_HP)
	await _wait(WAIT_TICKS)
	_capturing = false
	var lost: float = ENEMY_HP - _hp_at(first)
	var expected: float = shards.shard_damage_per_second * WAIT_TICKS
	_check(tag, "chi ci passa sopra si ferisce (%s in %s s; %s al secondo)" % [_num(lost), _num(WAIT_TICKS), _num(shards.shard_damage_per_second)], lost >= expected * 0.7 and lost <= expected * 1.3, "")
	var crystals: Array = _technique_areas(shards).filter(func(h: Array) -> bool: return is_equal_approx((h[4] as AttackInfo).damage, plain.damage))
	_check(tag, "i cristalli sono gli stessi (danno %s)" % _num(plain.damage), crystals.size() <= shards.hits and _crystal_flashes().size() == shards.hits, "")


# Rend riapre le ferite: chi brucia, o è dentro un'area che fa danno, prende subito
# qualche secondo di quel danno in più, e la bruciatura non si accorcia.
func _test_rend_wounds() -> void:
	var tag: String = "Rend, le ferite"
	var live: TechniqueData = _live(REND)
	var origin: Vector2 = _caster()
	var clean: Vector2 = origin + AIM * live.attack_range * 0.5 + Vector2(0.0, -1.2)
	var burning: Vector2 = origin + AIM * live.attack_range * 0.5
	var inside: Vector2 = origin + AIM * live.attack_range * 0.5 + Vector2(0.0, 1.2)
	for renews: bool in [false, true]:
		if renews:
			live = _live(REND, [&"rend_stronger"])
		await _clear_field()
		for at: Vector2 in [clean, burning, inside]:
			_place(at, ENEMY_HP)
		await get_tree().process_frame
		var fire: AttackInfo = AttackInfo.new(0.0, null, false)
		fire.leaves_mark = false
		fire.burn_damage_per_second = 4.0
		fire.burn_seconds = 1.5
		horde._apply_attack_states(_find(burning), fire)
		# Un'area che fa 6 al secondo, solo su chi è dentro.
		var area: AttackInfo = AttackInfo.new(6.0 * CombatSystem.BURN_TICK, REND.element_in(TALPA, 0), false)
		area.leaves_mark = false
		combat._add_burn([inside, inside, 0.2, area, 3.0, 0.0, REND.element_in(TALPA, 0), TechniqueData.Shape.CIRCLE, CombatSystem.BURN_TICK], TechniqueData.Vfx.AUTO)
		await _wait(CombatSystem.BURN_TICK * 1.5)
		var before: PackedFloat32Array = PackedFloat32Array([_hp_at(clean), _hp_at(burning), _hp_at(inside)])
		var left: float = horde._burn_left[_find(burning)]
		_launch(live, origin)
		if renews:
			var full: float = (load("res://data/types/fire.tres") as TypeData).state_seconds
			_check(tag, "col suo Stato più forte la bruciatura riparte da capo (%s s, gliene restavano %s)" % [_num(horde._burn_left[_find(burning)]), _num(left)], is_equal_approx(horde._burn_left[_find(burning)], full), "")
			continue
		_check(tag, "chi non ha ferite prende il colpo e basta (%s), e solo il segno" % _num(live.damage), absf(before[0] - _hp_at(clean) - live.damage) <= DAMAGE_TOLERANCE and horde._status[_find(clean)] == 0, _num(before[0] - _hp_at(clean)))
		_check(tag, "chi brucia prende anche %s s di bruciatura (%s), che non si accorcia" % [_num(live.reopens_seconds), _num(4.0 * live.reopens_seconds)], absf(before[1] - _hp_at(burning) - live.damage - 4.0 * live.reopens_seconds) <= DAMAGE_TOLERANCE and is_equal_approx(horde._burn_left[_find(burning)], left), _num(before[1] - _hp_at(burning)))
		_check(tag, "chi è dentro un'area che fa danno ne prende altri %s s (%s)" % [_num(live.reopens_seconds), _num(6.0 * live.reopens_seconds)], absf(before[2] - _hp_at(inside) - live.damage - 6.0 * live.reopens_seconds) <= DAMAGE_TOLERANCE, _num(before[2] - _hp_at(inside)))
	await _wait(3.0)


# Tail Sweep: due colpi, uno all'andata e uno al ritorno; niente spinta.
func _test_tail_back() -> void:
	var tag: String = "Tail Sweep"
	for wide: bool in [false, true]:
		var live: TechniqueData = _live(TAIL_SWEEP, [&"tail_sweep_trade"]) if wide else _live(TAIL_SWEEP)
		var origin: Vector2 = _caster()
		var near: Vector2 = origin + AIM * live.radius * 0.6
		var edge: Vector2 = origin - AIM * live.radius * 1.45
		await _clear_field()
		_place(near, ENEMY_HP)
		_place(edge, ENEMY_HP)
		await get_tree().process_frame
		_launch(live, origin)
		var first: float = ENEMY_HP - _hp_at(near)
		await _wait(live.return_seconds + 0.15)
		_check(tag, "%s: %s all'andata e %s in tutto, nessuna spinta" % ["Scambio" if wide else "due colpi", _num(first), _num(ENEMY_HP - _hp_at(near))], absf(first - live.damage) <= DAMAGE_TOLERANCE and absf(ENEMY_HP - _hp_at(near) - live.damage * 2.0) <= DAMAGE_TOLERANCE and horde._knock[_find(near)] == Vector2.ZERO, "")
		_check(tag, "chi è appena fuori: %s" % ("lo prende solo il ritorno, più largo" if wide else "niente"), absf(ENEMY_HP - _hp_at(edge) - (live.damage if wide else 0.0)) <= DAMAGE_TOLERANCE, _num(ENEMY_HP - _hp_at(edge)))


# Rend con la Forma del cono: diventa un cerchio attorno al mostro, più corto.
func _test_rend_ring() -> void:
	var tag: String = "Rend, cerchio attorno a sé"
	var ring: TechniqueData = _live(REND, [&"cone_shape"])
	var origin: Vector2 = _caster()
	var behind: Vector2 = origin - AIM * REND.attack_range * 0.4
	var front: Vector2 = origin + AIM * REND.attack_range * 0.9
	await _clear_field()
	_place(behind, ENEMY_HP)
	_place(front, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(ring, origin)
	_capturing = false
	var hits: Array = _technique_areas(ring)
	_check(tag, "un cerchio attorno al mostro di raggio %s (0,6 volte la gittata), stesso danno, della Terra degli artigli" % _num(REND.attack_range * 0.6), hits.size() == 1 and hits[0][0] == TechniqueData.Shape.CIRCLE and (hits[0][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and absf(hits[0][3] - REND.attack_range * 0.6) <= SIZE_TOLERANCE and is_equal_approx((hits[0][4] as AttackInfo).damage, REND.damage) and (hits[0][4] as AttackInfo).attack_type == REND.element_in(TALPA, 0), str(hits.size()))
	_check(tag, "prende chi è dietro, non più chi era in fondo al cono", _hp_at(behind) < ENEMY_HP and is_equal_approx(_hp_at(front), ENEMY_HP), "")


# Flurry con la Forma del colpo singolo forte: ogni graffio prende anche un
# secondo nemico, con metà danno. Col Finale: segnata "se uccide, ricarica a
# metà" (che la squadra la dimezzi si prova in test_alterations, parte 9).
func _test_flurry_second() -> void:
	var tag: String = "Flurry, anche un secondo nemico"
	var plain: TechniqueData = _live(FLURRY)
	var two: TechniqueData = _live(FLURRY, [&"single_strike_shape"])
	var origin: Vector2 = _caster()
	var near: Vector2 = origin + AIM * FLURRY.attack_range * 0.4
	var far: Vector2 = origin + AIM * FLURRY.attack_range * 0.8
	await _clear_field()
	_place(near, ENEMY_HP)
	_place(far, ENEMY_HP)
	await get_tree().process_frame
	_launch(plain, origin)
	await _wait(FLURRY.duration + WAIT_SHORT)
	_check(tag, "senza: i %d graffi tutti sul più vicino (%s), niente all'altro" % [FLURRY.hits, _num(FLURRY.damage * FLURRY.hits)], absf(ENEMY_HP - _hp_at(near) - FLURRY.damage * FLURRY.hits) <= DAMAGE_TOLERANCE and is_equal_approx(_hp_at(far), ENEMY_HP), "")
	await _clear_field()
	_place(near, ENEMY_HP)
	_place(far, ENEMY_HP)
	await get_tree().process_frame
	_launch(two, origin)
	await _wait(FLURRY.duration + WAIT_SHORT)
	_check(tag, "con: il più vicino prende tutti i graffi pieni (%s), il secondo metà di ognuno (%s)" % [_num(FLURRY.damage * FLURRY.hits), _num(FLURRY.damage * FLURRY.hits * 0.5)], absf(ENEMY_HP - _hp_at(near) - FLURRY.damage * FLURRY.hits) <= DAMAGE_TOLERANCE and absf(ENEMY_HP - _hp_at(far) - FLURRY.damage * FLURRY.hits * 0.5) <= DAMAGE_TOLERANCE, "%s, %s" % [_num(ENEMY_HP - _hp_at(near)), _num(ENEMY_HP - _hp_at(far))])
	var finale: TechniqueData = _live(FLURRY, [&"single_strike_finale"])
	_check("Flurry, se uccide ricarica a metà", "segnata sulla mossa (ricarica x0.5 se uccide), niente altro cambia", is_equal_approx(finale.kill_recharge, 0.5) and finale.hits == FLURRY.hits and is_equal_approx(finale.damage, FLURRY.damage) and TechniqueInfo.describe(finale).contains("se uccide"), TechniqueInfo.describe(finale))


# --- Le pose --------------------------------------------------------------------

func _run_pose(k: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var pose: Array = POSES[k]
	var ids: Array[StringName] = []
	for id: StringName in pose[1]:
		ids.append(id)
	var live: TechniqueData = _live(pose[0], ids)
	combat.on_techniques_ready([live] as Array[TechniqueData], [TALPA] as Array[MonsterData], PackedInt32Array([0]))
	_label.text = "%d. %s %s\n%s" % [k + 1, live.display_name, str(pose[1]), TechniqueInfo.describe(live)]
	var origin: Vector2 = _caster()
	for p: Vector2 in [CIRCLE_AT, CIRCLE_AT + Vector2(1.5, 1.0), CIRCLE_AT + Vector2(4.5, 0.0), Vector2(2.0, 0.0), Vector2(1.0, 0.5), Vector2(-1.5, 0.5)]:
		_place(origin + p, KILL_DAMAGE)
	await _wait(0.5)
	var turn: float = 0.0
	while true:
		_launch(live, _caster())
		var end: float = _game_time + POSE_EVERY
		while _game_time < end:
			if live.follows_caster:
				turn += get_process_delta_time()
				_caster_shift = Vector2(sin(turn) * 3.0, 0.0)
			await get_tree().process_frame


# --- Aiuti ----------------------------------------------------------------------

func _caster() -> Vector2:
	return _tamer() + CASTER_OFFSET + _caster_shift


func _tamer() -> Vector2:
	var p: Vector3 = tamer.global_position
	return Vector2(p.x, p.z)


# La copia della mossa come quella in campo della squadra (in mano alla
# talpa), con le alterazioni ids prese come le prende la squadra.
func _live(move: TechniqueData, ids: Array[StringName] = []) -> TechniqueData:
	var copy: TechniqueData = move.duplicate() as TechniqueData
	copy.type = move.element_in(TALPA, 0)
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
# l'effetto a schermo, poi il combattimento (slot 0 = la talpa). Le senza mira
# partono dal mostro, o dal domatore con la Forma dell'onda.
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
	attack_effects.on_technique_launched(0, live, origin, a, b)
	combat.on_technique_launched(0, live, origin, a, b)


# La riga da obiettivo della talpa col nome dato.
func _talpa_row(name: String) -> MoveEntry:
	for entry: MoveEntry in TALPA.goal_moves:
		if entry.planned_name == name:
			return entry
	return null


# I colpi chiesti all'orda dalla copia live.
func _technique_areas(live: TechniqueData) -> Array:
	return _areas.filter(func(area: Array) -> bool: return (area[4] as AttackInfo).technique == live)


# I lampi dei cristalli caduti (registrati), in ordine.
func _crystal_flashes() -> Array:
	return _shown.filter(func(s: Array) -> bool: return is_equal_approx(s[3], CombatSystem.CRYSTAL_FLASH_RADIUS))


# Gli effetti a volume che il lancio deve aver chiesto, e che siano
# nell'elenco di data/config/volume_effects.tres.
func _check_volumes(tag: String, expected: Array) -> void:
	for volume: VfxVolume in expected:
		_check(tag, "effetto a schermo: %s, nell'elenco di volume_effects.tres" % (volume.resource_path.get_file() if volume != null else "-"), volume != null and _volumes.has(volume) and volume_effects.config.volumes.has(volume), _volume_names())


func _clear_field() -> void:
	# Prima finiscono le aree e i colpi lasciati dalle prove di prima.
	var waited: float = 0.0
	while waited < CLEAR_WAIT and not (combat._burns.is_empty() and combat._living.is_empty() and combat._leaps.is_empty() and combat._rings.is_empty() and combat._crystal_rains.is_empty() and combat._flurries.is_empty()):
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
	material.albedo_color = Color(0.75, 0.55, 0.25)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	_marker = MeshInstance3D.new()
	_marker.mesh = mesh
	add_child(_marker)


func _finish() -> void:
	if _failures.is_empty():
		print("Terra e artigli: tutto come previsto (%d controlli)." % _checks)
		_label.text = "Terra e artigli: tutto come previsto (%d controlli)" % _checks
	else:
		print("Terra e artigli: %d controlli su %d non vanno:" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - " + failure)
		_label.text = "Terra e artigli: %d controlli non vanno" % _failures.size()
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
