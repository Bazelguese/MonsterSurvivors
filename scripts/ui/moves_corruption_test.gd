extends CanvasLayer
## Scena di prova del passo M28 delle mosse: la Corruzione
## (scenes/tests/test_moves_corruption.tscn). Le 4 mosse nuove (Contagion,
## Blight, Bloodlust, Wither) e le alterazioni di Forma e Finale accese in
## questo passo per le mosse di Corruzione nel gioco (Grave Burst, Miasma,
## Contagion, Blight, Bloodlust, Wither; Shadow Brood le ha dal passo M25),
## più le loro proprie (lo Scambio di Grave Burst, rimasto spento dal passo
## M10, ora c'è: i nemici che sopravvivono corrono più in fretta). Niente
## squadra: la prova fa da squadra (il mostro che lancia è il tasso, al posto
## 0, fermo accanto al domatore). Niente al caso: nemici messi a mano, fermi
## (inchiodati, o liberi ma senza velocità), gli altri tolti; dove si prova
## che corrono, due nemici liberi con la stessa velocità, uno dentro e uno
## fuori.
##
## 1. I dati: genere, gesto, stato (il corrotto; Bloodlust non colpisce
##    nessuno), la riga della lista del tasso collegata al file (Wither è
##    quella da obiettivo, "saziare dal massimo"), la descrizione; le 3
##    alterazioni nel gioco di ognuna delle 7 mosse di Corruzione; tutte le
##    righe del tasso hanno un file.
## 2. Le mosse nuove fanno quello che dicono, con gli effetti a schermo.
## 3. Ogni alterazione di Forma e Finale (e le proprie), presa sulla copia
##    della mossa come fa la squadra (MoveAlterationData.apply_to): cambia
##    quello che dice e niente altro.
## Il danno in più della squadra di Bloodlust (un potenziamento di Potenza di
## tutta la squadra) si prova nella squadra, in test_alterations (parte 11).
## Alla fine: "Corruzione: tutto come previsto (N controlli)." Con
## -- --quit-at-end si chiude da sola; -- --pose=N (1-10) lancia di continuo
## una mossa (vedi POSES) per guardarla.

const CONTAGION: TechniqueData = preload("res://data/moves/corruption/contagion.tres")
const BLIGHT: TechniqueData = preload("res://data/moves/corruption/blight.tres")
const BLOODLUST: TechniqueData = preload("res://data/moves/corruption/bloodlust.tres")
const WITHER: TechniqueData = preload("res://data/moves/corruption/wither.tres")
const GRAVE_BURST: TechniqueData = preload("res://data/moves/corruption/grave_burst.tres")
const MIASMA: TechniqueData = preload("res://data/moves/corruption/miasma.tres")
const SHADOW_BROOD: TechniqueData = preload("res://data/moves/corruption/shadow_brood.tres")
const TASSO: MonsterData = preload("res://data/monsters/tasso_occhi.tres")
const ALTERATIONS: MoveAlterationsConfig = preload("res://data/config/move_alterations.tres")
## Le mosse nuove: [mossa, gesto, livello della riga (0 = da obiettivo), obiettivo].
const NEW_MOVES: Array = [
	[CONTAGION, TechniqueData.Gesture.CHAIN, 3, MoveEntry.Goal.NONE],
	[BLIGHT, TechniqueData.Gesture.LINGERING_AREA, 6, MoveEntry.Goal.NONE],
	[BLOODLUST, TechniqueData.Gesture.BOOST, 12, MoveEntry.Goal.NONE],
	[WITHER, TechniqueData.Gesture.SINGLE_STRIKE, 0, MoveEntry.Goal.SATED_AT_MAX],
]
## Le mosse di Corruzione e le loro alterazioni nel gioco (le 3 di ognuna,
## scritte a mano da MOSSE.md).
const MOVES_IN_STEP: Array = [
	[GRAVE_BURST, ["point_strike_shape", "point_strike_burst", "grave_burst_trade"]],
	[MIASMA, ["cone_shape", "cone_burst", "miasma_stronger"]],
	[WITHER, ["single_strike_shape", "single_strike_finale", "wither_trade"]],
	[BLIGHT, ["lingering_shape", "lingering_trade", "blight_trade"]],
	[CONTAGION, ["chain_shape", "chain_burst", "contagion_finale"]],
	[SHADOW_BROOD, ["summon_shape", "summon_finale", "shadow_brood_trade"]],
	[BLOODLUST, ["boost_shape", "boost_burst", "bloodlust_finale"]],
]
## Le pose: [mossa, alterazioni prese].
const POSES: Array = [
	[CONTAGION, []],
	[BLIGHT, []],
	[BLOODLUST, []],
	[WITHER, []],
	[GRAVE_BURST, [&"point_strike_shape"]],
	[GRAVE_BURST, [&"grave_burst_trade"]],
	[MIASMA, [&"cone_shape"]],
	[CONTAGION, [&"chain_shape", &"contagion_finale"]],
	[BLIGHT, [&"lingering_shape"]],
	[WITHER, [&"single_strike_shape"]],
]
## Il mostro che lancia sta qui rispetto al domatore e mira verso destra.
const CASTER_OFFSET: Vector2 = Vector2(-3.0, 3.0)
const AIM: Vector2 = Vector2.RIGHT
const SIDE: Vector2 = Vector2.DOWN
## Il centro mirato dei colpi su un cerchio, rispetto al mostro.
const CIRCLE_AT: Vector2 = Vector2(7.0, 0.0)
const ENEMY_HP: float = 1000.0
const TAMER_HP: int = 100
const DAMAGE_TOLERANCE: float = 0.001
const SIZE_TOLERANCE: float = 0.001
const FIND_TOLERANCE: float = 0.05
const SECONDS_TOLERANCE: float = 0.05
## Secondi di gioco da aspettare.
const WAIT_SHORT: float = 0.15
## Gli scatti delle aree a terra: si aspetta tanto da vederne un paio.
const WAIT_TICKS: float = 0.6
## Le aree a terra delle prove durano così poco (la prova aspetta che finiscano).
const SHORT_DURATION: float = 1.5
const POSE_EVERY: float = 3.0
const CLEAR_RADIUS: float = 200.0
## Quanto si aspetta al massimo che finiscano le aree delle prove di prima.
const CLEAR_WAIT: float = 8.0
const KILL_DAMAGE: float = 1.0e9
## Contagion: dove sta il primo nemico (lontano dal domatore) e il passo fra
## un nemico e il successivo lungo la catena.
const CHAIN_FIRST: Vector2 = Vector2(0.0, 4.0)
const CHAIN_STEP: float = 2.5
## Blight: i due nemici che camminano (dentro e fuori), la loro velocità e
## per quanto si guardano; quanto si può sbagliare il rapporto delle velocità.
const WALK_SPEED: float = 1.0
const WALK_SECONDS: float = 0.5
const SPEED_TOLERANCE: float = 0.05
## Bloodlust: quanti nemici uccide la squadra mentre dura, e il colpo al domatore.
const LUST_KILLS: int = 10
const TAMER_HIT: float = 10.0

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
var _caster_shift: Vector2 = Vector2.ZERO

var _capturing: bool = false
var _areas: Array = []  # [forma, a, b, misura, colpo, secondi di gioco]
var _grounds: Array = []  # [forma, a, b, misura, secondi, variante]
var _volumes: Array[VfxVolume] = []
var _links: Array = []  # i salti della catena (chain_struck): un elenco di punti per colpo
var _life_costs: PackedFloat32Array = PackedFloat32Array()
var _vulnerabilities: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = clampi(arg.trim_prefix("--pose=").to_int(), 0, POSES.size())
	combat.area_damage_requested.connect(_on_area)
	combat.ground_area_started.connect(_on_ground)
	combat.tamer_life_cost_requested.connect(func(fraction: float) -> void:
		if _capturing:
			_life_costs.append(fraction))
	combat.tamer_vulnerability_changed.connect(func(multiplier: float) -> void:
		if _capturing:
			_vulnerabilities.append(multiplier))
	horde.chain_struck.connect(func(links: PackedVector2Array, _type: TypeData) -> void:
		if _capturing:
			_links.append(links))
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
	# Il combattimento sa dov'è il mostro (l'area che lo segue).
	combat.on_monster_positions_changed(PackedVector2Array([at]))


# --- Le prove -------------------------------------------------------------------

func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	# Il mostro al posto 0 è il tasso.
	var live: TechniqueData = _live(WITHER)
	combat.on_techniques_ready([live] as Array[TechniqueData], [TASSO] as Array[MonsterData], PackedInt32Array([0]))
	_check_data()
	_label.text = "Mosse nuove"
	await _test_contagion()
	await _test_contagion_passes()
	await _test_blight()
	await _test_blight_runs()
	await _test_bloodlust()
	await _test_wither()
	await _test_wither_corrupted()
	await _test_grave_burst()
	await _test_wither_elite()
	_label.text = "Alterazioni"
	await _test_grave_triangle()
	await _test_grave_trade()
	await _test_miasma_ring()
	await _test_wither_second()
	await _test_wither_trade()
	await _test_blight_follows()
	await _test_blight_trade()
	await _test_contagion_split()
	await _test_contagion_finale()
	await _test_bloodlust_finale()
	_test_numbers_only()
	_finish()


# 1. I dati delle mosse nuove e le alterazioni del passo.
func _check_data() -> void:
	for row: Array in NEW_MOVES:
		var move: TechniqueData = row[0]
		var tag: String = move.display_name
		_check(tag, "catalogo della Corruzione, gesto giusto e del suo elemento", move.move_kind == TechniqueData.MoveKind.ELEMENT and move.gesture == row[1] and move.type == TASSO.primary_type and move.type.gestures.has(move.gesture) and move.resource_path.get_base_dir().ends_with("/corruption"), "genere %d, gesto %d" % [move.move_kind, move.gesture])
		if move == BLOODLUST:
			_check(tag, "non colpisce nessuno: nessuno stato (il prezzo è del domatore)", move.element_state() == TypeData.ElementState.NONE and move.effect == TechniqueData.Effect.SQUAD_BOOST, "")
		else:
			_check(tag, "lascia il corrotto" if move == MIASMA else "lascia solo il segno, non il corrotto", move.leaves_element_state == (move == MIASMA), "")
		var entry: MoveEntry = _row(TASSO, move.display_name)
		var where: String = ("livello %d" % row[2]) if row[2] > 0 else ("obiettivo %s" % MoveEntry.Goal.keys()[row[3]])
		_check(tag, "la riga della lista del tasso (%s) è collegata al file" % where, entry != null and entry.move == move and (entry.level == row[2] if row[2] > 0 else entry.goal == row[3] and MovesSystem.COUNTED_GOALS.has(entry.goal)), "")
		_check(tag, "la descrizione si scrive: \"%s\"" % TechniqueInfo.describe(move), TechniqueInfo.describe(move) != "", "")
	for row: Array in MOVES_IN_STEP:
		var move: TechniqueData = row[0]
		var names: PackedStringArray = PackedStringArray()
		for alteration: MoveAlterationData in _rules().alteration_options_for(move, {}):
			names.append(String(alteration.id))
		_check(move.display_name, "le sue alterazioni nel gioco (%s)" % ", ".join(names), names == PackedStringArray(row[1]), "attese %s" % ", ".join(PackedStringArray(row[1])))
	var empty: PackedStringArray = PackedStringArray()
	for entry: MoveEntry in TASSO.start_moves + TASSO.level_moves + TASSO.goal_moves:
		if entry.move == null:
			empty.append(entry.planned_name)
	_check("dati", "tutte le righe delle liste del tasso hanno un file (%d)" % (TASSO.start_moves.size() + TASSO.level_moves.size() + TASSO.goal_moves.size()), empty.is_empty(), ", ".join(empty))


func _rules() -> MoveUpgradesConfig:
	return load("res://data/config/move_upgrades.tres") as MoveUpgradesConfig


# --- 2. Le mosse nuove ------------------------------------------------------------

# I nemici in fila della catena: il primo e poi uno ogni CHAIN_STEP, quanti
# ne servono per i salti più uno che la catena non raggiunge.
func _chain_spots(origin: Vector2, count: int) -> Array:
	var first: Vector2 = origin + CHAIN_FIRST
	var spots: Array = []
	for k: int in count:
		spots.append(first + AIM * CHAIN_STEP * k)
	return spots


# Contagion: parte dal nemico più vicino al tasso e salta ai vicini; ognuno prende
# il danno della mossa e tutti gli stati che aveva il primo, a metà.
func _test_contagion() -> void:
	var tag: String = "Contagion"
	var live: TechniqueData = _live(CONTAGION)
	await _clear_field()
	var origin: Vector2 = _caster()
	var spots: Array = _chain_spots(origin, live.chain_jumps + 2)
	for p: Vector2 in spots:
		_place(p, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_capturing = false
	var hits: Array = _technique_areas(live)
	_check(tag, "il primo colpo è sul nemico più vicino al tasso (entro %s), uno solo, fa reagire" % _num(live.attack_range), hits.size() == 1 and (hits[0][1] as Vector2).distance_to(spots[0]) <= SIZE_TOLERANCE and (hits[0][4] as AttackInfo).single_target and (hits[0][4] as AttackInfo).can_react, str(hits.size()))
	var taken: Array = spots.map(func(p: Vector2) -> bool: return absf(ENEMY_HP - _hp_at(p) - live.damage) <= DAMAGE_TOLERANCE)
	var expected: Array = []
	for k: int in spots.size():
		expected.append(k <= live.chain_jumps)
	_check(tag, "salta %d volte ai vicini (entro %s): i primi %d prendono %s di danno, l'ultimo niente (%s)" % [live.chain_jumps, _num(live.chain_range), live.chain_jumps + 1, _num(live.damage), str(taken)], taken == expected and is_equal_approx(_hp_at(spots[spots.size() - 1]), ENEMY_HP), "")
	_check(tag, "se il primo non ha niente addosso, nessuno prende stati", spots.all(func(p: Vector2) -> bool: return horde._status[_find(p)] == 0), "")
	_check(tag, "a schermo i salti da un nemico all'altro (%d)" % (_links[0].size() / 2 if not _links.is_empty() else 0), _links.size() == 1 and (_links[0] as PackedVector2Array).size() == live.chain_jumps * 2, "")


# Il primo ha addosso tre stati: i vicini li prendono tutti a metà, e lui li tiene.
func _test_contagion_passes() -> void:
	var tag: String = "Contagion"
	var live: TechniqueData = _live(CONTAGION)
	await _clear_field()
	var origin: Vector2 = _caster()
	var spots: Array = _chain_spots(origin, live.chain_jumps + 2)
	for p: Vector2 in spots:
		_place(p, ENEMY_HP)
	await get_tree().process_frame
	var first: int = _find(spots[0])
	var states: AttackInfo = AttackInfo.new(0.0, null, false)
	states.leaves_mark = false
	states.burn_damage_per_second = 8.0
	states.burn_seconds = 5.0
	states.armor_break_bonus = 0.4
	states.armor_break_seconds = 6.0
	states.stun_seconds = 2.0
	horde._apply_attack_states(first, states)
	_launch(live, origin)
	var ok: bool = true
	for k: int in range(1, live.chain_jumps + 1):
		var i: int = _find(spots[k])
		ok = ok and is_equal_approx(horde._burn_dps[i], 4.0) and absf(horde._burn_left[i] - 5.0) <= SECONDS_TOLERANCE
		ok = ok and is_equal_approx(horde._armor_bonus[i], 0.2) and absf(horde._armor_left[i] - 6.0) <= SECONDS_TOLERANCE
		ok = ok and absf(horde._stun_left[i] - 1.0) <= SECONDS_TOLERANCE
	_check(tag, "il primo brucia, è stordito e ha l'armatura rotta: i %d vicini prendono tutto a metà (forza, o tempo per lo stordito)" % live.chain_jumps, ok, "")
	_check(tag, "lui i suoi li tiene interi, e quello oltre i salti non prende niente", is_equal_approx(horde._burn_dps[first], 8.0) and is_equal_approx(horde._armor_bonus[first], 0.4) and horde._status[_find(spots[spots.size() - 1])] == 0, "")


# Blight: un'area che resta dove si mira; chi è dentro prende tanto danno, il
# segno, e corre più in fretta finché ci sta (il prezzo).
func _test_blight() -> void:
	var tag: String = "Blight"
	var live: TechniqueData = _live(BLIGHT)
	live.duration = SHORT_DURATION
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var outside: Vector2 = center + AIM * (live.radius + 1.5)
	var inside: int = _place(center, ENEMY_HP)
	_place(outside, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	var hits: Array = _technique_areas(live)
	_check(tag, "un cerchio di raggio %s dove si mira, che resta a terra %s s" % [_num(live.radius), _num(live.duration)], hits.size() == 1 and hits[0][0] == TechniqueData.Shape.CIRCLE and absf(hits[0][3] - live.radius) <= SIZE_TOLERANCE and _grounds.size() == 1 and absf(_grounds[0][4] - live.duration) <= SECONDS_TOLERANCE, "%d colpi, %d a terra" % [hits.size(), _grounds.size()])
	inside = _find(center)
	_check(tag, "al lancio chi è dentro prende solo il primo scatto (%s), non è corrotto, e corre il %d%% più in fretta" % [_num(live.damage_per_second * CombatSystem.BURN_TICK), roundi(live.haste_fraction * 100.0)], inside != -1 and absf(ENEMY_HP - horde._hp[inside] - live.damage_per_second * CombatSystem.BURN_TICK) <= DAMAGE_TOLERANCE and horde._status[inside] & Horde.STATUS_CORRUPTED == 0 and is_equal_approx(horde.haste_of(inside), live.haste_fraction), "corre %s" % (_num(horde.haste_of(inside)) if inside != -1 else "?"))
	var after_launch: float = horde._hp[inside]
	await _wait(WAIT_TICKS)
	inside = _find(center)
	_check(tag, "finché resta dentro: %s al secondo a scatti e corre ancora" % _num(live.damage_per_second), inside != -1 and horde._hp[inside] < after_launch - live.damage_per_second * WAIT_TICKS * 0.5 and horde.haste_of(inside) > 0.0, "%s" % _num(after_launch - horde._hp[inside]) if inside != -1 else "")
	_check(tag, "chi è fuori: niente", is_equal_approx(_hp_at(outside), ENEMY_HP) and horde._status[_find(outside)] == 0 and is_zero_approx(horde.haste_of(_find(outside))), "")
	# Esce dall'area: dopo poco non corre più.
	horde._pos[inside] = outside + SIDE * 2.0
	await _wait(live.haste_seconds + WAIT_TICKS)
	inside = _find(outside + SIDE * 2.0)
	_capturing = false
	_check(tag, "uscito dall'area, dopo %s s non corre più" % _num(live.haste_seconds), inside != -1 and is_zero_approx(horde.haste_of(inside)), "")
	_check_volumes(tag)


# Blight: due nemici che camminano verso il domatore con la stessa velocità,
# uno dentro l'area e uno fuori: quello dentro va il 30% più in fretta.
func _test_blight_runs() -> void:
	var tag: String = "Blight, il prezzo"
	var live: TechniqueData = _live(BLIGHT)
	live.duration = SHORT_DURATION
	var ratio: float = await _walk_ratio(live)
	_check(tag, "chi cammina dentro va %s volte più in fretta di chi cammina fuori (%s)" % [_num(1.0 + live.haste_fraction), _num(ratio)], absf(ratio - (1.0 + live.haste_fraction)) <= SPEED_TOLERANCE, "")


# Il rapporto fra la strada fatta da un nemico che cammina dentro l'area
# della copia live e da uno uguale che cammina fuori, nello stesso tempo.
func _walk_ratio(live: TechniqueData) -> float:
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var far: Vector2 = center + SIDE * (live.radius + 4.0)
	_walk(_place(center, ENEMY_HP))
	_walk(_place(far, ENEMY_HP))
	await get_tree().process_frame
	_launch(live, origin)
	await _wait(WAIT_SHORT)
	var a: int = _find_near(center, live.radius)
	var b: int = _find_near(far, live.radius)
	var start_a: Vector2 = horde._pos[a]
	var start_b: Vector2 = horde._pos[b]
	await _wait(WALK_SECONDS)
	a = _find_near(start_a, live.radius)
	b = _find_near(start_b, live.radius)
	var went_a: float = horde._pos[a].distance_to(start_a) if a != -1 else 0.0
	var went_b: float = horde._pos[b].distance_to(start_b) if b != -1 else 0.0
	return went_a / went_b if went_b > 0.0001 else 0.0


# Bloodlust: finché dura il domatore prende più danno; quando finisce torna
# come prima. Conta i nemici uccisi intanto dalla squadra (per il Finale).
func _test_bloodlust() -> void:
	var tag: String = "Bloodlust"
	var live: TechniqueData = _live(BLOODLUST)
	await _clear_field()
	tamer.on_heal_requested(1.0)
	var origin: Vector2 = _caster()
	_begin_capture()
	_launch(live, origin)
	_check(tag, "non colpisce nessuno: nessun colpo al lancio", _technique_areas(live).is_empty(), "")
	_check(tag, "il domatore prende da adesso x%s il danno, per %s s" % [_num(1.0 + live.tamer_damage_taken), _num(live.duration)], _vulnerabilities.size() == 1 and is_equal_approx(_vulnerabilities[0], 1.0 + live.tamer_damage_taken) and is_equal_approx(tamer.vulnerability(), 1.0 + live.tamer_damage_taken) and combat._bloodlusts.size() == 1 and absf(float(combat._bloodlusts[0][0]) - live.duration) <= SECONDS_TOLERANCE, "")
	var hp: int = tamer.hp
	tamer.take_damage(TAMER_HIT)
	_check(tag, "un colpo da %s gli toglie %s" % [_num(TAMER_HIT), _num(TAMER_HIT * (1.0 + live.tamer_damage_taken))], hp - tamer.hp == roundi(TAMER_HIT * (1.0 + live.tamer_damage_taken)), "%d" % (hp - tamer.hp))
	# La squadra uccide dei nemici: contano; quelli che muoiono per altro no.
	for k: int in LUST_KILLS:
		_place(origin + CIRCLE_AT + SIDE * 0.1 * k, ENEMY_HP)
	_place(origin - CIRCLE_AT, ENEMY_HP)
	await get_tree().process_frame
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	kill.can_react = false
	kill.source = 0
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, origin + CIRCLE_AT, origin + CIRCLE_AT, 2.0, kill)
	var other: AttackInfo = kill.with_damage(KILL_DAMAGE)
	other.source = AttackInfo.SOURCE_NONE
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, origin - CIRCLE_AT, origin - CIRCLE_AT, 1.0, other)
	await _wait(WAIT_SHORT)
	_check(tag, "conta i %d nemici uccisi intanto dalla squadra (non quelli uccisi da altro)" % LUST_KILLS, combat.bloodlust_kills() == PackedInt32Array([LUST_KILLS]), str(combat.bloodlust_kills()))
	# Finisce: torna come prima, e senza il Finale niente vita.
	hp = tamer.hp
	combat._bloodlusts[0][0] = WAIT_SHORT * 0.5
	await _wait(WAIT_SHORT)
	_capturing = false
	_check(tag, "finito, il domatore torna a prendere il danno di sempre; senza il Finale nessuna vita in più", combat._bloodlusts.is_empty() and is_equal_approx(tamer.vulnerability(), 1.0) and _vulnerabilities[_vulnerabilities.size() - 1] == 1.0 and tamer.hp == hp, "")
	hp = tamer.hp
	tamer.take_damage(TAMER_HIT)
	_check(tag, "un colpo da %s gli toglie di nuovo %s" % [_num(TAMER_HIT), _num(TAMER_HIT)], hp - tamer.hp == roundi(TAMER_HIT), "%d" % (hp - tamer.hp))
	tamer.on_heal_requested(1.0)
	_check_volumes(tag)


# Wither: un nemico solo, il più vicino al punto mirato, perde una parte
# della sua vita massima (più il danno della mossa) e resta corrotto.
func _test_wither() -> void:
	var tag: String = "Wither"
	var live: TechniqueData = _live(WITHER)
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
	var i: int = _find(target)
	var expected: float = live.damage + horde._kind_max_hp[horde._type[i]] * live.max_hp_damage if i != -1 else 0.0
	_check(tag, "il più vicino al punto mirato perde %s + il %d%% della vita massima (%s), senza corrotto" % [_num(live.damage), roundi(live.max_hp_damage * 100.0), _num(expected)], i != -1 and absf(ENEMY_HP - horde._hp[i] - expected) <= DAMAGE_TOLERANCE and horde._status[i] & Horde.STATUS_CORRUPTED == 0, "%s" % _num(ENEMY_HP - horde._hp[i]) if i != -1 else "")
	_check(tag, "l'altro, anche se dentro il cerchio, niente", is_equal_approx(_hp_at(next), ENEMY_HP), "")
	_check(tag, "senza il suo Scambio il domatore non paga niente", _life_costs.is_empty(), "")
	_check_volumes(tag)


func _corrupt(i: int) -> void:
	var taint: AttackInfo = AttackInfo.new(0.0, null, false)
	taint.leaves_mark = false
	taint.corrupt_seconds = 30.0
	horde._apply_attack_states(i, taint)


# Wither su un corrotto: la fetta è più grande.
func _test_wither_corrupted() -> void:
	var live: TechniqueData = _live(WITHER)
	await _clear_field()
	var center: Vector2 = _caster() + CIRCLE_AT
	_corrupt(_place(center, ENEMY_HP))
	await get_tree().process_frame
	_launch(live, _caster())
	var expected: float = (live.damage + ENEMY_HP * live.max_hp_damage * live.life_share_corrupted) * (1.0 + horde._corrupted_bonus)
	_check("Wither", "su un corrotto toglie il %d%% della vita invece del %d%% (più il +%d%% che c'è per tutti)" % [roundi(live.max_hp_damage * live.life_share_corrupted * 100.0), roundi(live.max_hp_damage * 100.0), roundi(horde._corrupted_bonus * 100.0)], absf(ENEMY_HP - _hp_at(center) - expected) <= DAMAGE_TOLERANCE, "%s, atteso %s" % [_num(ENEMY_HP - _hp_at(center)), _num(expected)])


# Grave Burst su un corrotto e uno no: il primo prende di più e torna normale.
func _test_grave_burst() -> void:
	var live: TechniqueData = _live(GRAVE_BURST)
	await _clear_field()
	var center: Vector2 = _caster() + CIRCLE_AT
	var clean: Vector2 = center + SIDE * 0.9
	var near: Vector2 = center + SIDE * (live.radius + 1.5)
	_corrupt(_place(center, ENEMY_HP))
	_place(clean, live.damage * 0.5)
	_place(near, ENEMY_HP)
	await get_tree().process_frame
	_launch(live, _caster())
	var expected: float = live.damage * (1.0 + live.strong_bonus) * (1.0 + horde._corrupted_bonus)
	var i: int = _find(center)
	_check("Grave Burst", "un corrotto prende %s invece di %s, e il corrotto finisce" % [_num(expected), _num(live.damage)], i != -1 and absf(ENEMY_HP - horde._hp[i] - expected) <= DAMAGE_TOLERANCE and horde._status[i] & Horde.STATUS_CORRUPTED == 0, _num(ENEMY_HP - _hp_at(center)))
	await _wait(WAIT_SHORT)
	_check("Grave Burst", "chi muore non corrompe più i vicini", _find(clean) == -1 and horde._status[_find(near)] == 0, "")


# Wither su un élite: la parte della vita massima è più piccola.
func _test_wither_elite() -> void:
	var tag: String = "Wither, élite"
	var live: TechniqueData = _live(WITHER)
	await _clear_field()
	var origin: Vector2 = _caster()
	var e: int = _place_elite(origin + CIRCLE_AT)
	await get_tree().process_frame
	e = _find(origin + CIRCLE_AT)
	var before: float = horde._hp[e]
	var max_hp: float = horde._kind_max_hp[horde._type[e]]
	_launch(live, origin)
	var expected: float = live.damage + max_hp * live.elite_max_hp_damage
	_check(tag, "sull'élite (vita %s): %s + il %d%% (%s), non il %d%%" % [_num(max_hp), _num(live.damage), roundi(live.elite_max_hp_damage * 100.0), _num(expected), roundi(live.max_hp_damage * 100.0)], absf(before - horde._hp[e] - expected) <= DAMAGE_TOLERANCE and live.elite_max_hp_damage < live.max_hp_damage, "%s" % _num(before - horde._hp[e]))


# --- 3. Le alterazioni ------------------------------------------------------------

# Grave Burst con la Forma del colpo su un punto: tre colpi più piccoli a
# triangolo attorno al punto, ognuno col danno della mossa.
func _test_grave_triangle() -> void:
	var tag: String = "Grave Burst, tre colpi a triangolo"
	var split: TechniqueData = _live(GRAVE_BURST, [&"point_strike_shape"])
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
		ok = ok and hits[k][0] == TechniqueData.Shape.CIRCLE and absf(hits[k][3] - GRAVE_BURST.radius * 0.6) <= SIZE_TOLERANCE and (hits[k][1] as Vector2).distance_to(points[k]) <= SIZE_TOLERANCE
	_check(tag, "tre cerchi di raggio %s attorno al punto mirato, il primo dalla parte opposta al tasso" % _num(GRAVE_BURST.radius * 0.6), ok and points[0].x > center.x, str(hits.size()))
	var each: bool = true
	for point: Vector2 in points:
		var i: int = _find(point)
		each = each and i != -1 and absf(ENEMY_HP - horde._hp[i] - GRAVE_BURST.damage) <= DAMAGE_TOLERANCE
	_check(tag, "ogni punta prende lo stesso danno (%s); nessuno corre (senza lo Scambio)" % _num(GRAVE_BURST.damage), each and points.size() == 3 and Array(points).all(func(p: Vector2) -> bool: return is_zero_approx(horde.haste_of(_find(p)))), "")


# Grave Burst col suo Scambio: danno doppio, ma chi sopravvive corre più in fretta.
func _test_grave_trade() -> void:
	var tag: String = "Grave Burst, Scambio"
	var plain: TechniqueData = _live(GRAVE_BURST)
	var trade: TechniqueData = _live(GRAVE_BURST, [&"grave_burst_trade"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	_place(center, ENEMY_HP)
	await get_tree().process_frame
	_launch(plain, origin)
	var i: int = _find(center)
	_check(tag, "senza: %s di danno, nessuno corre" % _num(GRAVE_BURST.damage), i != -1 and absf(ENEMY_HP - horde._hp[i] - GRAVE_BURST.damage) <= DAMAGE_TOLERANCE and is_zero_approx(horde.haste_of(i)), "")
	await _clear_field()
	_place(center, ENEMY_HP)
	await get_tree().process_frame
	_launch(trade, origin)
	i = _find(center)
	_check(tag, "con: danno doppio (%s), e chi sopravvive corre il %d%% più in fretta per %s s" % [_num(GRAVE_BURST.damage * 2.0), roundi(trade.haste_fraction * 100.0), _num(trade.haste_seconds)], i != -1 and absf(ENEMY_HP - horde._hp[i] - GRAVE_BURST.damage * 2.0) <= DAMAGE_TOLERANCE and is_equal_approx(horde.haste_of(i), trade.haste_fraction) and absf(horde._haste_left[i] - trade.haste_seconds) <= SECONDS_TOLERANCE, "")
	_check(tag, "stesso raggio; solo danno e prezzo cambiano", is_equal_approx(trade.radius, GRAVE_BURST.radius) and TechniqueInfo.describe(trade).contains("chi sopravvive corre"), TechniqueInfo.describe(trade))
	await _wait(trade.haste_seconds + WAIT_SHORT)
	_check(tag, "passati %s s non corre più" % _num(trade.haste_seconds), is_zero_approx(horde.haste_of(_find(center))), "")


# Miasma con la Forma del cono: un cerchio attorno al tasso, più corto.
func _test_miasma_ring() -> void:
	var tag: String = "Miasma, cerchio attorno a sé"
	var ring: TechniqueData = _live(MIASMA, [&"cone_shape"])
	var origin: Vector2 = _caster()
	var radius: float = MIASMA.attack_range * 0.6
	var front: Vector2 = origin + AIM * radius * 0.7
	var behind: Vector2 = origin - AIM * radius * 0.7
	var beyond: Vector2 = origin - AIM * (radius + 1.0)
	await _clear_field()
	for p: Vector2 in [front, behind, beyond]:
		_place(p, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(ring, origin)
	_capturing = false
	var hits: Array = _technique_areas(ring)
	_check(tag, "senza mira, un cerchio di raggio %s (0,6 volte la gittata) attorno al tasso" % _num(radius), ring.shape == TechniqueData.Shape.NO_AIM and hits.size() == 1 and hits[0][0] == TechniqueData.Shape.CIRCLE and absf(hits[0][3] - radius) <= SIZE_TOLERANCE and (hits[0][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE, "")
	var both: bool = [front, behind].all(func(p: Vector2) -> bool: return absf(ENEMY_HP - _hp_at(p) - MIASMA.damage) <= DAMAGE_TOLERANCE and horde._status[_find(p)] & Horde.STATUS_CORRUPTED != 0)
	_check(tag, "davanti e dietro: poco danno (%s) e corrotti; più in là niente" % _num(MIASMA.damage), both and is_equal_approx(_hp_at(beyond), ENEMY_HP), "")


# Wither con la Forma del colpo singolo forte: anche un secondo nemico, metà
# di tutto (anche della parte di vita massima).
func _test_wither_second() -> void:
	var tag: String = "Wither, anche un secondo nemico"
	var live: TechniqueData = _live(WITHER, [&"single_strike_shape"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var target: Vector2 = center + SIDE * 0.3
	var next: Vector2 = center - SIDE * 0.9
	await _clear_field()
	_place(target, ENEMY_HP)
	_place(next, ENEMY_HP)
	await get_tree().process_frame
	_launch(live, origin)
	var full: float = WITHER.damage + ENEMY_HP * WITHER.max_hp_damage
	_check(tag, "il più vicino prende %s, il secondo metà (%s)" % [_num(full), _num(full * 0.5)], absf(ENEMY_HP - _hp_at(target) - full) <= DAMAGE_TOLERANCE and absf(ENEMY_HP - _hp_at(next) - full * 0.5) <= DAMAGE_TOLERANCE, "%s, %s" % [_num(ENEMY_HP - _hp_at(target)), _num(ENEMY_HP - _hp_at(next))])


# Wither col suo Scambio: il doppio della vita massima (anche sugli élite,
# sempre meno), ma il domatore paga un po' di vita.
func _test_wither_trade() -> void:
	var tag: String = "Wither, Scambio"
	var live: TechniqueData = _live(WITHER, [&"wither_trade"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	tamer.on_heal_requested(1.0)
	_place(center, ENEMY_HP)
	await get_tree().process_frame
	var hp: int = tamer.hp
	_begin_capture()
	_launch(live, origin)
	_capturing = false
	var full: float = WITHER.damage + ENEMY_HP * WITHER.max_hp_damage * 2.0
	_check(tag, "toglie %s + il %d%% della vita massima (%s)" % [_num(WITHER.damage), roundi(WITHER.max_hp_damage * 200.0), _num(full)], absf(ENEMY_HP - _hp_at(center) - full) <= DAMAGE_TOLERANCE, _num(ENEMY_HP - _hp_at(center)))
	var cost: int = ceili(TAMER_HP * live.tamer_life_cost)
	_check(tag, "il domatore paga il %s%% della vita (%d HP), una volta al lancio" % [_num(live.tamer_life_cost * 100.0), cost], _life_costs.size() == 1 and hp - tamer.hp == cost and cost > 0, "%d" % (hp - tamer.hp))
	_check(tag, "sugli élite il doppio della sua parte (%d%%), sempre meno che sugli altri" % roundi(live.elite_max_hp_damage * 100.0), is_equal_approx(live.elite_max_hp_damage, WITHER.elite_max_hp_damage * 2.0) and live.elite_max_hp_damage < live.max_hp_damage and is_equal_approx(live.damage, WITHER.damage) and TechniqueInfo.describe(live).contains("costa il"), TechniqueInfo.describe(live))
	tamer.on_heal_requested(1.0)


# Blight con la Forma dell'area che resta: segue il tasso.
func _test_blight_follows() -> void:
	var tag: String = "Blight, segue il mostro"
	var follow: TechniqueData = _live(BLIGHT, [&"lingering_shape"])
	follow.duration = SHORT_DURATION
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var shift: Vector2 = Vector2(0.0, BLIGHT.radius * 3.0)
	await _clear_field()
	_place(center + shift, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(follow, origin)
	await _wait(WAIT_SHORT)
	_caster_shift = shift
	await _wait(WAIT_SHORT)
	var mark: int = _areas.size()
	await _wait(WAIT_TICKS * 0.5)
	_capturing = false
	var late: Array = _areas.slice(mark).filter(func(h: Array) -> bool: return (h[4] as AttackInfo).technique == follow)
	_check(tag, "spostato il tasso, l'area va con lui: gli scatti dopo (%d) sono tutti nel posto nuovo" % late.size(), late.size() >= 1 and late.all(func(h: Array) -> bool: return (h[1] as Vector2).distance_to(center + shift) <= SIZE_TOLERANCE), "")
	var i: int = _find(center + shift)
	_check(tag, "chi è dove è arrivata è ferito e corre (il prezzo va con lei)", i != -1 and horde._hp[i] < ENEMY_HP and horde.haste_of(i) > 0.0, "")
	_caster_shift = Vector2.ZERO


# Blight col suo Scambio: chi è dentro non corre più, ma il danno è metà.
func _test_blight_trade() -> void:
	var tag: String = "Blight, Scambio"
	var live: TechniqueData = _live(BLIGHT, [&"blight_trade"])
	live.duration = SHORT_DURATION
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	_place(center, ENEMY_HP)
	await get_tree().process_frame
	_launch(live, origin)
	var i: int = _find(center)
	_check(tag, "danno metà al secondo (%s), e chi è dentro non corre" % _num(BLIGHT.damage_per_second * 0.5), i != -1 and absf(ENEMY_HP - horde._hp[i] - BLIGHT.damage_per_second * 0.5 * CombatSystem.BURN_TICK) <= DAMAGE_TOLERANCE and is_equal_approx(live.damage_per_second, BLIGHT.damage_per_second * 0.5) and is_zero_approx(horde.haste_of(i)), "")
	var ratio: float = await _walk_ratio(live)
	_check(tag, "chi cammina dentro va come chi cammina fuori (%s)" % _num(ratio), absf(ratio - 1.0) <= SPEED_TOLERANCE and is_equal_approx(live.radius, BLIGHT.radius), "")


# Contagion con la Forma della catena: al primo salto si divide in due.
func _test_contagion_split() -> void:
	var tag: String = "Contagion, due catene"
	var plain: TechniqueData = _live(CONTAGION)
	var split: TechniqueData = _live(CONTAGION, [&"chain_shape"])
	var origin: Vector2 = _caster()
	var first: Vector2 = origin + CHAIN_FIRST
	var spots: Array = [first, first + AIM * 2.4, first + AIM * 4.8, first - AIM * 2.6, first - AIM * 5.2]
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
	_check(tag, "con: due catene dal primo, una per parte, tutti presi una volta (%s)" % str(hit), hit.all(func(h: bool) -> bool: return h), "")


# Contagion col suo Finale: a ogni salto, il nemico da cui parte prende un colpo.
func _test_contagion_finale() -> void:
	var tag: String = "Contagion, chi lascia prende un colpo"
	var live: TechniqueData = _live(CONTAGION, [&"contagion_finale"])
	var origin: Vector2 = _caster()
	var spots: Array = _chain_spots(origin, live.chain_jumps + 2)
	await _clear_field()
	for p: Vector2 in spots:
		_place(p, ENEMY_HP)
	await get_tree().process_frame
	_launch(live, origin)
	var extra: float = live.damage * live.chain_source_hit
	var ok: bool = true
	var got: PackedStringArray = PackedStringArray()
	for k: int in spots.size():
		var expected: float = 0.0
		if k <= live.chain_jumps:
			expected = live.damage + (extra if k < live.chain_jumps else 0.0)
		got.append(_num(ENEMY_HP - _hp_at(spots[k])))
		ok = ok and absf(ENEMY_HP - _hp_at(spots[k]) - expected) <= DAMAGE_TOLERANCE
	_check(tag, "chi lascia saltando prende %s in più; l'ultimo preso no, quello oltre niente (%s)" % [_num(extra), ", ".join(got)], ok, "")
	_check(tag, "stessi salti e stesso danno a salto", live.chain_jumps == CONTAGION.chain_jumps and is_equal_approx(live.damage, CONTAGION.damage) and TechniqueInfo.describe(live).contains("prende un colpo"), "")


# Bloodlust col suo Finale: quando finisce, il domatore recupera vita per
# ogni nemico ucciso intanto dalla squadra; il prezzo resta.
func _test_bloodlust_finale() -> void:
	var tag: String = "Bloodlust, Finale"
	var live: TechniqueData = _live(BLOODLUST, [&"bloodlust_finale"])
	var origin: Vector2 = _caster()
	await _clear_field()
	tamer.on_heal_requested(1.0)
	_launch(live, origin)
	_check(tag, "il prezzo resta (x%s)" % _num(1.0 + live.tamer_damage_taken), is_equal_approx(tamer.vulnerability(), 1.0 + BLOODLUST.tamer_damage_taken), "")
	tamer.take_damage(float(TAMER_HP) * 0.5)
	for k: int in LUST_KILLS:
		_place(origin + CIRCLE_AT + SIDE * 0.1 * k, ENEMY_HP)
	await get_tree().process_frame
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	kill.can_react = false
	kill.source = 0
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, origin + CIRCLE_AT, origin + CIRCLE_AT, 2.0, kill)
	await _wait(WAIT_SHORT)
	var hp: int = tamer.hp
	_check(tag, "finché dura non cura niente", combat._bloodlusts.size() == 1 and tamer.hp == hp, "")
	combat._bloodlusts[0][0] = WAIT_SHORT * 0.5
	await _wait(WAIT_SHORT)
	var heal: int = ceili(TAMER_HP * live.kill_heal * LUST_KILLS)
	_check(tag, "finito, il domatore recupera il %s%% della vita per ognuno dei %d uccisi (%d HP) e torna a prendere il danno di sempre" % [_num(live.kill_heal * 100.0), LUST_KILLS, heal], tamer.hp - hp == heal and heal > 0 and is_equal_approx(tamer.vulnerability(), 1.0), "%d" % (tamer.hp - hp))
	tamer.on_heal_requested(1.0)


# Le alterazioni che sono solo numeri (o che la squadra usa: test_alterations).
func _test_numbers_only() -> void:
	var wide: TechniqueData = _live(BLIGHT, [&"lingering_trade"])
	_check("Blight, Scambio dell'area che resta", "grande il doppio (%s), dura metà (%s s), stesso prezzo" % [_num(wide.radius), _num(wide.duration)], is_equal_approx(wide.radius, BLIGHT.radius * 2.0) and is_equal_approx(wide.duration, BLIGHT.duration * 0.5) and is_equal_approx(wide.haste_fraction, BLIGHT.haste_fraction), "")
	var finale: TechniqueData = _live(WITHER, [&"single_strike_finale"])
	_check("Wither, se uccide ricarica a metà", "segnata sulla mossa (ricarica x0.5 se uccide), niente altro cambia (la squadra la dimezza come per Chomp)", is_equal_approx(finale.kill_recharge, 0.5) and is_equal_approx(finale.max_hp_damage, WITHER.max_hp_damage) and TechniqueInfo.describe(finale).contains("se uccide"), TechniqueInfo.describe(finale))
	var long: TechniqueData = _live(BLOODLUST, [&"boost_shape"])
	_check("Bloodlust, Forma del potenziamento", "vale già per tutti: dura il doppio (%s s), stessa forza e stesso prezzo" % _num(long.duration), is_equal_approx(long.duration, BLOODLUST.duration * 2.0) and is_equal_approx(long.boost_multiplier, BLOODLUST.boost_multiplier) and is_equal_approx(long.tamer_damage_taken, BLOODLUST.tamer_damage_taken), "")
	var jumps: TechniqueData = _live(CONTAGION)
	var burst: MoveAlterationData = _rules().alteration_of(CONTAGION, &"chain_burst")
	burst.apply_to(jumps, 2)
	_check("Contagion, Raffica della catena", "con altre due tecniche nella raffica salta %d volte invece di %d" % [jumps.chain_jumps, CONTAGION.chain_jumps], jumps.chain_jumps == CONTAGION.chain_jumps + 2, "")
	_check("Bloodlust", "la descrizione dice il potenziamento e il prezzo: \"%s\"" % TechniqueInfo.describe(BLOODLUST), TechniqueInfo.describe(BLOODLUST).contains("potenza") and TechniqueInfo.describe(BLOODLUST).contains("il domatore prende"), "")


# --- Le pose --------------------------------------------------------------------

func _run_pose(k: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var pose: Array = POSES[k]
	var ids: Array[StringName] = []
	for id: StringName in pose[1]:
		ids.append(id)
	var live: TechniqueData = _live(pose[0], ids)
	combat.on_techniques_ready([live] as Array[TechniqueData], [TASSO] as Array[MonsterData], PackedInt32Array([0]))
	_label.text = "%d. %s %s\n%s" % [k + 1, live.display_name, str(pose[1]), TechniqueInfo.describe(live)]
	var spots: Array = [CIRCLE_AT, CIRCLE_AT + Vector2(1.5, 1.0), CIRCLE_AT + Vector2(-1.0, -1.5), Vector2(3.0, 0.0), Vector2(4.5, 1.0), Vector2(6.0, -0.8), Vector2(9.0, 1.2), Vector2(3.0, 2.0), Vector2(3.0, -2.5), CHAIN_FIRST, CHAIN_FIRST + Vector2(2.5, 0.0), CHAIN_FIRST + Vector2(5.0, 0.0), CHAIN_FIRST - Vector2(2.5, 0.0)]
	var turn: float = 0.0
	while true:
		var origin: Vector2 = _caster()
		for p: Vector2 in spots:
			if _find(origin + p) == -1:
				_place(origin + p, ENEMY_HP)
		_launch(live, origin)
		var end: float = _game_time + POSE_EVERY
		while _game_time < end:
			if live.follows_caster:
				turn += get_process_delta_time()
				_caster_shift = Vector2(0.0, sin(turn) * 3.0)
			await get_tree().process_frame


# --- Aiuti ----------------------------------------------------------------------

func _caster() -> Vector2:
	return _tamer() + CASTER_OFFSET + _caster_shift


func _tamer() -> Vector2:
	var p: Vector3 = tamer.global_position
	return Vector2(p.x, p.z)


# La copia della mossa come quella in campo della squadra (in mano al
# tasso), con le alterazioni ids prese come le prende la squadra.
func _live(move: TechniqueData, ids: Array[StringName] = []) -> TechniqueData:
	var copy: TechniqueData = move.duplicate() as TechniqueData
	copy.type = move.element_in(TASSO, 0)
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
# l'effetto a schermo, poi il combattimento (slot 0 = il tasso). Le senza
# mira partono dal mostro; la catena dal nemico più vicino al mostro.
func _launch(live: TechniqueData, origin: Vector2) -> void:
	var a: Vector2 = origin
	var b: Vector2 = origin
	match live.shape:
		TechniqueData.Shape.CIRCLE:
			a = origin + CIRCLE_AT
			b = a
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			b = origin + AIM * live.attack_range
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
	while waited < CLEAR_WAIT and not (combat._burns.is_empty() and combat._living.is_empty() and combat._bloodlusts.is_empty()):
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


# Un élite di prova fermo in at (con la sua vita piena).
func _place_elite(at: Vector2) -> int:
	horde.on_elite_requested(horde.enemy_types[1])
	var i: int = horde._count - 1
	horde._pos[i] = at
	horde._knock[i] = Vector2.ZERO
	horde._pin_left[i] = INF
	return i


# Lo libera dalla tagliola di prova e lo fa camminare (verso il domatore)
# alla velocità di prova.
func _walk(i: int) -> int:
	horde._pin_left[i] = 0.0
	horde._speed[i] = WALK_SPEED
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


func _begin_capture() -> void:
	_areas.clear()
	_grounds.clear()
	_volumes.clear()
	_links.clear()
	_life_costs = PackedFloat32Array()
	_vulnerabilities = PackedFloat32Array()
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
	material.albedo_color = Color(0.85, 0.5, 0.8)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	_marker = MeshInstance3D.new()
	_marker.mesh = mesh
	add_child(_marker)


func _finish() -> void:
	if _failures.is_empty():
		print("Corruzione: tutto come previsto (%d controlli)." % _checks)
		_label.text = "Corruzione: tutto come previsto (%d controlli)" % _checks
	else:
		print("Corruzione: %d controlli su %d non vanno:" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - " + failure)
		_label.text = "Corruzione: %d controlli non vanno" % _failures.size()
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


func _on_volume(volume: VfxVolume, _at: Vector2, _size: float, _color: Color, _seconds: float, _follow: bool, _delay: float, _direction: Vector2, _across: float) -> void:
	if _capturing:
		_volumes.append(volume)
