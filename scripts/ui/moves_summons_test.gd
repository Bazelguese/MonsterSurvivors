extends CanvasLayer
## Scena di prova del passo M25 delle mosse: le evocazioni
## (scenes/tests/test_moves_summons.tscn). Sproutlings (Natura, nella lista
## della lumaca) e Shadow Brood (Corruzione, nella lista del tasso): creature
## che combattono da sole per qualche secondo, tenute dal sistema Evocazioni
## (scripts/systems/summons.gd). Niente squadra: la prova fa da squadra (il
## mostro che lancia è al posto 0, fermo accanto al domatore). Niente al caso:
## nemici messi a mano e fermi, gli altri tolti; le creature cercano la preda
## a turni fissi.
##
## 1. I dati: genere, gesto, stato, la riga della lista collegata al file, la
##    descrizione; le alterazioni nel gioco di ognuna.
## 2. Le mosse fanno quello che dicono: le creature nascono attorno al punto
##    mirato, mordono solo i nemici dentro il cerchio (danno e stato
##    dell'elemento, uccisioni del mostro che le ha evocate), spariscono finito
##    il tempo; i germogli si moltiplicano uccidendo fino al massimo; la covata
##    costa vita al domatore (mai fino a morire, anche con lo scudo).
## 3. Ogni alterazione di Forma e Finale del gesto e le proprie: cambia quello
##    che dice e niente altro.
## 4. A schermo: un riquadro per creatura (e la sua ombra) nel MultiMesh, in
##    piedi verso la camera anche quando gira; gli effetti a volume giusti.
## 5. Il tempo a frame con 300 nemici e le evocazioni al massimo.
## Alla fine: "Evocazioni: tutto come previsto (N controlli)." Con
## -- --quit-at-end si chiude da sola; -- --pose=N (1-6) lancia di continuo
## una mossa (vedi POSES) per guardarla.

const SPROUTLINGS: TechniqueData = preload("res://data/moves/nature/sproutlings.tres")
const SHADOW_BROOD: TechniqueData = preload("res://data/moves/corruption/shadow_brood.tres")
const LUMACA: MonsterData = preload("res://data/monsters/lumaca_felce.tres")
const TASSO: MonsterData = preload("res://data/monsters/tasso_occhi.tres")
const ALTERATIONS: MoveAlterationsConfig = preload("res://data/config/move_alterations.tres")
## Le mosse: [mossa, chi la impara, cartella, obiettivo della riga, stato, alterazioni nel gioco].
const MOVES: Array = [
	[SPROUTLINGS, LUMACA, "/nature", MoveEntry.Goal.BRAMBLE_KILLS, TypeData.ElementState.NONE, ["summon_shape", "summon_finale", "sproutlings_shape"]],
	[SHADOW_BROOD, TASSO, "/corruption", MoveEntry.Goal.ENEMIES_CORRUPTED, TypeData.ElementState.NONE, ["summon_shape", "summon_finale", "shadow_brood_trade"]],
]
## Le pose: [mossa, alterazioni prese].
const POSES: Array = [
	[SPROUTLINGS, []],
	[SHADOW_BROOD, []],
	[SPROUTLINGS, [&"summon_shape"]],
	[SHADOW_BROOD, [&"summon_finale"]],
	[SPROUTLINGS, [&"sproutlings_shape"]],
	[SHADOW_BROOD, [&"shadow_brood_trade"]],
]
## Il mostro che lancia sta qui rispetto al domatore; il centro mirato è qui
## rispetto al mostro.
const CASTER_OFFSET: Vector2 = Vector2(-3.0, 3.0)
const CIRCLE_AT: Vector2 = Vector2(7.0, 0.0)
const ENEMY_HP: float = 1000.0
const WEAK_HP: float = 1.0
const DAMAGE_TOLERANCE: float = 0.001
const SIZE_TOLERANCE: float = 0.001
const FIND_TOLERANCE: float = 0.05
## Quanto lontano dal suo posto a riposo può stare una creatura (si scostano
## fra loro).
const REST_TOLERANCE: float = 0.6
const WAIT_SHORT: float = 0.1
const WAIT_BITES: float = 2.0
const WAIT_LIMIT: float = 10.0
## Quanto dura un'evocazione nelle prove della sua fine (si accorcia la copia).
const SHORT_DURATION: float = 1.0
const POSE_EVERY: float = 9.0
const CLEAR_RADIUS: float = 200.0
const KILL_DAMAGE: float = 1.0e9
## Il tempo a frame: nemici, evocazioni, misure, quanto possono costare.
const PERF_ENEMIES: int = 300
const PERF_SPROUT_GROUPS: int = 4
const PERF_SPROUTS: int = 8
const PERF_BROOD_GROUPS: int = 2
const PERF_GATHER: float = 1.5
const PERF_ROUNDS: int = 15
const PERF_BLOCKS: int = 6
const PERF_FRAME: float = 1.0 / 60.0
const PERF_MAX_MS: float = 1.0
const TURN_DEGREES: float = 25.0

@export var horde: Horde
@export var combat: CombatSystem
@export var summons: SummonSystem
@export var attack_effects: AttackEffects
@export var volume_effects: VolumeEffects
@export var tamer: Tamer

var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _quit_at_end: bool = false
var _pose: int = 0
var _label: Label
var _game_time: float = 0.0

var _capturing: bool = false
var _requests: Array = []  # [mossa, colpo, mostro, centro, raggio]
var _combat_areas: Array = []  # colpi chiesti dal combattimento
var _areas: Array = []  # [forma, a, b, misura, colpo] chiesti dalle evocazioni
var _shown: Array = []  # [a, misura, variante, foglio]
var _born: PackedVector2Array = PackedVector2Array()
var _kills: Array = []  # [fonte, mossa, posizione]
var _costs: PackedFloat32Array = PackedFloat32Array()
var _volumes: Array[VfxVolume] = []


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = clampi(arg.trim_prefix("--pose=").to_int(), 0, POSES.size())
	combat.summon_requested.connect(_on_requested)
	combat.area_damage_requested.connect(_on_combat_area)
	summons.area_damage_requested.connect(_on_area)
	summons.hit_area_shown.connect(_on_shown)
	summons.summon_born.connect(_on_born)
	summons.tamer_life_cost_requested.connect(_on_cost)
	horde.enemies_defeated_by.connect(_on_defeated)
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
	if _pose > 0:
		_run_pose(_pose - 1)
	else:
		_run()


func _process(delta: float) -> void:
	_game_time += delta
	combat.on_monster_positions_changed(PackedVector2Array([_caster()]))


# --- Le prove -------------------------------------------------------------------

func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_check_data()
	_label.text = "Le mosse"
	await _test_sproutlings()
	await _test_multiply()
	await _test_other_kills()
	await _test_end(SPROUTLINGS, LUMACA)
	await _test_brood()
	await _test_brood_cost()
	await _test_brood_feeds()
	_label.text = "Alterazioni"
	await _test_big(SPROUTLINGS, LUMACA)
	await _test_big(SHADOW_BROOD, TASSO)
	await _test_finale(SPROUTLINGS, LUMACA)
	await _test_finale(SHADOW_BROOD, TASSO)
	await _test_follow_tamer()
	await _test_brood_trade()
	_label.text = "A schermo"
	await _test_drawing()
	await _test_time()
	_finish()


# 1. I dati delle due mosse e le loro alterazioni.
func _check_data() -> void:
	for row: Array in MOVES:
		var move: TechniqueData = row[0]
		var learner: MonsterData = row[1]
		var tag: String = move.display_name
		var element: TypeData = move.element_in(learner, 0)
		var gesture_ok: bool = move.gesture == TechniqueData.Gesture.SUMMON and move.type.gestures.has(move.gesture)
		_check(tag, "mossa di catalogo dell'elemento, gesto Evocazione, in data/moves%s/" % row[2], move.move_kind == TechniqueData.MoveKind.ELEMENT and gesture_ok and move.resource_path.get_base_dir().ends_with(row[2]) and element == move.type, "genere %d, gesto %d" % [move.move_kind, move.gesture])
		_check(tag, "evoca %d creature per %s s, nessun colpo al lancio (effetto DAMAGE con summon_count)" % [move.summon_count, _num(move.duration)], move.summon_count > 0 and move.duration > 0.0 and move.damage > 0.0 and move.summon_bite_seconds > 0.0 and move.effect == TechniqueData.Effect.DAMAGE and move.shape == TechniqueData.Shape.CIRCLE, "")
		_check(tag, "lascia lo stato del suo elemento (%s)" % TypeData.ElementState.keys()[row[4]], move.element_state() == row[4], "")
		var entry: MoveEntry = _row(learner, move.display_name)
		_check(tag, "la riga da obiettivo di %s è collegata al file e l'obiettivo si conta" % learner.display_name, entry != null and entry.move == move and entry.goal == row[3] and MovesSystem.COUNTED_GOALS.has(entry.goal), "")
		_check(tag, "la descrizione si scrive: \"%s\"" % TechniqueInfo.describe(move), TechniqueInfo.describe(move).contains("creature per"), "")
		var names: PackedStringArray = PackedStringArray()
		for alteration: MoveAlterationData in _rules().alteration_options_for(move, {}):
			names.append(String(alteration.id))
		_check(tag, "le sue alterazioni nel gioco (%s)" % ", ".join(names), names == PackedStringArray(row[5]), "attese %s" % ", ".join(PackedStringArray(row[5])))
		_check(tag, "lo sprite delle creature ha il suo MultiMesh pronto dall'avvio", move.summon_sprite != null and summons.config.sprites.has(move.summon_sprite) and summons._looks.has(move.summon_sprite), "")
	var shape: MoveAlterationData = ALTERATIONS.of_gesture(TechniqueData.Gesture.SUMMON)[0]
	var finale: MoveAlterationData = ALTERATIONS.of_gesture(TechniqueData.Gesture.SUMMON)[1]
	_check("dati", "Forma e Finale del gesto Evocazione accesi solo mossa per mossa (in_game spento)", not shape.in_game and not finale.in_game and shape.family == MoveAlterationData.Family.SHAPE and finale.family == MoveAlterationData.Family.FINALE, "")


func _rules() -> MoveUpgradesConfig:
	return load("res://data/config/move_upgrades.tres") as MoveUpgradesConfig


# Sproutlings: tre germogli nascono attorno al punto mirato, nessun colpo al
# lancio; mordono chi è dentro il cerchio (danno e indebolito), non chi è fuori.
func _test_sproutlings() -> void:
	var tag: String = "Sproutlings"
	var live: TechniqueData = _ready_move(SPROUTLINGS, LUMACA)
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var inside: Vector2 = center + Vector2(live.radius * 0.6, 0.0)
	var outside: Vector2 = center + Vector2(0.0, live.radius + summons.config.home_slack + 1.5)
	_place(inside, ENEMY_HP)
	_place(outside, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_check(tag, "il combattimento la passa alle evocazioni (centro mirato, raggio %s) e non chiede colpi al lancio" % _num(live.radius), _requests.size() == 1 and (_requests[0][3] as Vector2).distance_to(center) <= SIZE_TOLERANCE and absf(_requests[0][4] - live.radius) <= SIZE_TOLERANCE and _requests[0][2] == 0 and _combat_areas.is_empty(), str(_requests.size()))
	var spots_ok: bool = summons.creature_count() == live.summon_count and _born.size() == live.summon_count
	for k: int in summons.creature_count():
		var expected: Vector2 = center + Vector2.from_angle(TAU * k / live.summon_count) * live.radius * summons.config.spawn_spread
		spots_ok = spots_ok and summons._pos[k].distance_to(expected) <= SIZE_TOLERANCE and _born[k].distance_to(expected) <= SIZE_TOLERANCE
	_check(tag, "nascono %d germogli in cerchio attorno al punto mirato, ognuno da una nuvoletta" % live.summon_count, spots_ok, "%d, %d" % [summons.creature_count(), _born.size()])
	var group: SummonSystem.SummonGroup = summons._groups[0]
	_check(tag, "solo il primo morso fa reagire (è il colpo di lancio); gli altri sono copie col danno %s" % _num(live.damage), group.launch.can_react and not group.bite.can_react and is_equal_approx(group.bite.damage, live.damage) and group.bite.technique == live and group.bite.source == 0, "")
	await _wait(WAIT_BITES)
	_capturing = false
	var i: int = _find(inside)
	var lost: float = ENEMY_HP - horde._hp[i] if i != -1 else 0.0
	var bites: int = roundi(lost / live.damage)
	_check(tag, "chi è dentro il cerchio è morso più volte, %s a morso (%s in %s s)" % [_num(live.damage), _num(lost), _num(WAIT_BITES)], i != -1 and bites >= 2 and absf(lost - bites * live.damage) <= DAMAGE_TOLERANCE * bites, "")
	_check(tag, "e porta il segno della Natura, senza indebolito", i != -1 and horde._mark[i] != 0 and horde._status[i] & Horde.STATUS_WEAKENED == 0, "")
	_check(tag, "chi è fuori dal cerchio: mai morso", is_equal_approx(_hp_at(outside), ENEMY_HP), "")
	var bite_shown: Array = _shown.filter(func(s: Array) -> bool: return s[3] == live.vfx_sheet)
	_check(tag, "a ogni morso l'effetto del morso (il foglio della mossa) sul nemico", bite_shown.size() == bites, "%d effetti, %d morsi" % [bite_shown.size(), bites])
	_check(tag, "nessun colpo ad area: i germogli mordono uno alla volta", _areas.is_empty(), str(_areas.size()))
	_check_volumes(tag, [attack_effects.config.poof_volume])


# Sproutlings: ogni nemico ucciso da un morso fa nascere un germoglio dove è
# morto, fino al massimo (8: 3 + 5); le uccisioni sono della lumaca.
func _test_multiply() -> void:
	var tag: String = "Sproutlings"
	var live: TechniqueData = _ready_move(SPROUTLINGS, LUMACA)
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var weak: PackedVector2Array = PackedVector2Array()
	var victims: int = live.summon_max - live.summon_count + 2
	for k: int in victims:
		weak.append(center + Vector2.from_angle(TAU * (k + 0.5) / victims) * live.radius * 0.7)
		_place(weak[k], WEAK_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	var until: float = _game_time + WAIT_LIMIT
	while _game_time < until and _kills.size() < victims:
		await get_tree().process_frame
	await _wait(WAIT_SHORT)
	_capturing = false
	var group: SummonSystem.SummonGroup = summons._groups[0] if not summons._groups.is_empty() else null
	_check(tag, "i germogli uccidono i %d nemici deboli del cerchio" % victims, _kills.size() == victims, str(_kills.size()))
	var theirs: bool = not _kills.is_empty()
	for kill: Array in _kills:
		theirs = theirs and kill[0] == 0 and kill[1] == live
	_check(tag, "le uccisioni sono della lumaca (posto 0) e di Sproutlings", theirs, "")
	_check(tag, "ne nascono %d nuovi, poi basta: %d in campo (il massimo)" % [live.summon_max - live.summon_count, live.summon_max], group != null and group.born == live.summon_max - live.summon_count and summons.alive_of(live) == live.summon_max, "nati %d, in campo %d" % [group.born if group != null else -1, summons.alive_of(live)])
	var where_ok: bool = _born.size() == live.summon_max
	for k: int in range(live.summon_count, _born.size()):
		var found: bool = false
		for p: Vector2 in weak:
			found = found or _born[k].distance_to(p) <= FIND_TOLERANCE
		where_ok = where_ok and found
	_check(tag, "ogni germoglio nuovo nasce dove è morto il nemico, da una nuvoletta", where_ok, str(_born.size()))


# Sproutlings: un nemico ucciso da altro (o da un colpo senza mossa) non fa
# nascere germogli.
func _test_other_kills() -> void:
	var tag: String = "Sproutlings"
	var live: TechniqueData = _ready_move(SPROUTLINGS, LUMACA)
	await _clear_field()
	var origin: Vector2 = _caster()
	var far: Vector2 = origin + CIRCLE_AT + Vector2(0.0, live.radius + 6.0)
	_place(far, WEAK_HP)
	_place(far + Vector2(1.5, 0.0), WEAK_HP)
	await get_tree().process_frame
	_launch(live, origin)
	await get_tree().process_frame
	var other: AttackInfo = AttackInfo.new(KILL_DAMAGE, SHADOW_BROOD.type, false)
	other.source = 0
	other.technique = _ready_move(SHADOW_BROOD, TASSO)
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, far, far, 0.3, other)
	var plain: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, far + Vector2(1.5, 0.0), far + Vector2(1.5, 0.0), 0.3, plain)
	await _wait(WAIT_SHORT)
	_check(tag, "i nemici uccisi da un'altra mossa o da un colpo qualunque non fanno nascere germogli", summons.alive_of(live) == live.summon_count and summons._groups[0].born == 0, str(summons.alive_of(live)))


# La fine: finito il tempo spariscono tutte (senza il Finale, niente scoppi).
func _test_end(move: TechniqueData, learner: MonsterData) -> void:
	var tag: String = move.display_name
	var live: TechniqueData = _ready_move(move, learner)
	live.duration = SHORT_DURATION
	await _clear_field()
	_place(_caster() + CIRCLE_AT, ENEMY_HP)
	_begin_capture()
	_launch(live, _caster())
	await _wait(SHORT_DURATION - WAIT_SHORT * 2.0)
	var before: int = summons.creature_count()
	await _wait(WAIT_SHORT * 2.0 + summons.config.pop_seconds + WAIT_SHORT)
	_capturing = false
	_check(tag, "finiti i %s s spariscono tutte insieme" % _num(SHORT_DURATION), before == live.summon_count and summons.creature_count() == 0 and summons._groups.is_empty(), "%d prima, %d dopo" % [before, summons.creature_count()])
	_check(tag, "senza il Finale, sparendo non scoppiano", _areas.is_empty() and _shown.filter(func(s: Array) -> bool: return s[2] == TechniqueData.Vfx.BURST).is_empty(), str(_areas.size()))


# Shadow Brood: cinque creature, mordono chi è nel cerchio.
func _test_brood() -> void:
	var tag: String = "Shadow Brood"
	var live: TechniqueData = _ready_move(SHADOW_BROOD, TASSO)
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var inside: Vector2 = center + Vector2(0.0, -live.radius * 0.5)
	var outside: Vector2 = center + Vector2(live.radius + summons.config.home_slack + 1.5, 0.0)
	_place(inside, ENEMY_HP)
	_place(outside, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_check(tag, "nascono %d creature attorno al punto mirato, nessun colpo al lancio" % live.summon_count, summons.creature_count() == live.summon_count and _combat_areas.is_empty() and _born.size() == live.summon_count, str(summons.creature_count()))
	await _wait(WAIT_BITES)
	_capturing = false
	var i: int = _find(inside)
	_check(tag, "chi è dentro è morso (almeno %s), senza corrotto" % _num(live.damage), i != -1 and ENEMY_HP - horde._hp[i] >= live.damage - DAMAGE_TOLERANCE and horde._status[i] & Horde.STATUS_CORRUPTED == 0, "vita persa %s" % (_num(ENEMY_HP - horde._hp[i]) if i != -1 else "?"))
	_check(tag, "chi è fuori dal cerchio: mai morso", is_equal_approx(_hp_at(outside), ENEMY_HP), "")
	var theirs: bool = true
	for k: int in summons.creature_count():
		theirs = theirs and summons._group[k].bite.source == 0 and summons._group[k].bite.technique == live
	_check(tag, "i morsi sono del tasso (posto 0) e della mossa (le imprese, l'obiettivo dei corrotti)", theirs, "")


# Shadow Brood: ogni nemico finito le fa restare un po' di più, fino a un massimo.
func _test_brood_feeds() -> void:
	var tag: String = "Shadow Brood"
	var live: TechniqueData = _ready_move(SHADOW_BROOD, TASSO)
	await _clear_field()
	_launch(live, _caster())
	var group: SummonSystem.SummonGroup = summons._groups[0]
	var before: float = group.seconds_left
	var eaten: Callable = func(count: int) -> void:
		var many: Array[TechniqueData] = []
		many.resize(count)
		many.fill(live)
		var places: PackedVector2Array = PackedVector2Array()
		places.resize(count)
		summons.on_enemies_defeated_by(PackedInt32Array(), many, [] as Array[EnemyData], PackedByteArray(), PackedByteArray(), places)
	eaten.call(3)
	_check(tag, "tre nemici finiti: restano %s s in più, senza aumentare di numero" % _num(live.feed_seconds * 3.0), absf(group.seconds_left - before - live.feed_seconds * 3.0) <= DAMAGE_TOLERANCE and summons.alive_of(live) == live.summon_count, _num(group.seconds_left - before))
	eaten.call(40)
	_check(tag, "con tanti si fermano a %s s in più" % _num(live.feed_max), absf(group.seconds_left - before - live.feed_max) <= DAMAGE_TOLERANCE, _num(group.seconds_left - before))
	summons.clear()


# Shadow Brood: costa vita al domatore, al lancio, mai fino a morire; lo
# scudo non lo para.
func _test_brood_cost() -> void:
	var tag: String = "Shadow Brood"
	var live: TechniqueData = _ready_move(SHADOW_BROOD, TASSO)
	await _clear_field()
	tamer.hp = tamer.data.max_hp
	var cost: int = ceili(tamer.data.max_hp * live.tamer_life_cost)
	_begin_capture()
	_launch(live, _caster())
	_check(tag, "al lancio il domatore paga il %s%% della vita massima (%d di %d)" % [_num(live.tamer_life_cost * 100.0), cost, tamer.data.max_hp], _costs.size() == 1 and is_equal_approx(_costs[0], live.tamer_life_cost) and tamer.hp == tamer.data.max_hp - cost, "%d" % tamer.hp)
	summons.clear()
	tamer.on_shield_changed(true)
	tamer.hp = tamer.data.max_hp
	_launch(live, _caster())
	tamer.on_shield_changed(false)
	_check(tag, "lo scudo non lo para: è un prezzo, non un colpo", tamer.hp == tamer.data.max_hp - cost, "%d" % tamer.hp)
	summons.clear()
	tamer.hp = 2
	_launch(live, _caster())
	var two: int = tamer.hp
	summons.clear()
	_launch(live, _caster())
	_check(tag, "non uccide mai: con 2 HP ne resta 1, con 1 resta 1 (e la covata nasce lo stesso)", two == 1 and tamer.hp == 1 and summons.creature_count() == live.summon_count, "%d, %d" % [two, tamer.hp])
	_check(tag, "Sproutlings invece non costa niente", SPROUTLINGS.tamer_life_cost == 0.0, "")
	_capturing = false
	summons.clear()
	tamer.hp = tamer.data.max_hp
	tamer.hp_changed.emit(tamer.hp, tamer.data.max_hp)


# Forma del gesto: una creatura grande invece di tante piccole. Il suo morso
# prende tutti quelli vicini e fa il danno di tutte le piccole insieme; i
# germogli grandi non si moltiplicano.
func _test_big(move: TechniqueData, learner: MonsterData) -> void:
	var tag: String = "%s, Forma" % move.display_name
	var base: TechniqueData = _ready_move(move, learner)
	var live: TechniqueData = _ready_move(move, learner, [&"summon_shape"])
	_check(tag, "cambia solo summon_big (x%s)" % _num(live.summon_big), _changed(base, live) == PackedStringArray(["summon_big"]), ", ".join(_changed(base, live)))
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	# Tre nemici attaccati fra loro, dentro il cerchio, e uno debole dietro di
	# loro: la creatura va sul più vicino e li prende tutti insieme.
	var reach: float = live.hit_radius * live.summon_big
	var cluster: PackedVector2Array = PackedVector2Array([center + Vector2(1.5, 0.0), center + Vector2(1.5, reach * 0.4), center + Vector2(1.5, -reach * 0.4)])
	for p: Vector2 in cluster:
		_place(p, ENEMY_HP)
	var weak: Vector2 = center + Vector2(1.5 + reach * 0.4, 0.0)
	_place(weak, WEAK_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	var group: SummonSystem.SummonGroup = summons._groups[0]
	_check(tag, "nasce una creatura sola, nel punto mirato, alta x%s (%s)" % [_num(live.summon_big), _num(group.size)], summons.creature_count() == 1 and summons._pos[0].distance_to(center) <= SIZE_TOLERANCE and absf(group.size - live.summon_size * live.summon_big) <= SIZE_TOLERANCE, str(summons.creature_count()))
	var until: float = _game_time + WAIT_LIMIT
	while _game_time < until and _areas.size() < 2:
		await get_tree().process_frame
	_capturing = false
	var first: Array = _areas[0] if not _areas.is_empty() else []
	var total: float = live.damage * live.summon_count
	_check(tag, "il suo morso è un cerchio di raggio %s attorno a lei, col danno di tutte (%s = %s x %d)" % [_num(reach), _num(total), _num(live.damage), live.summon_count], not first.is_empty() and first[0] == TechniqueData.Shape.CIRCLE and absf(first[3] - reach) <= SIZE_TOLERANCE and is_equal_approx((first[4] as AttackInfo).damage, total), "")
	_check(tag, "il primo morso fa reagire, gli altri no", _areas.size() >= 2 and (_areas[0][4] as AttackInfo).can_react and not (_areas[1][4] as AttackInfo).can_react, str(_areas.size()))
	var hit_all: bool = true
	for p: Vector2 in cluster:
		var lost: float = ENEMY_HP - _hp_at(p)
		hit_all = hit_all and lost >= total - DAMAGE_TOLERANCE
	_check(tag, "prende tutti i nemici attaccati fra loro, non solo il primo", hit_all, "")
	await _wait(WAIT_BITES)
	_check(tag, "uccidendo non si moltiplica: resta una", summons.alive_of(live) == 1 and _find(weak) == -1 and summons._groups[0].born == 0, "%d" % summons.alive_of(live))


# Finale del gesto: quando una creatura sparisce scoppia (summon_burst volte
# il morso, nel cerchio di summon_burst_size volte il morso), senza reazioni.
func _test_finale(move: TechniqueData, learner: MonsterData) -> void:
	var tag: String = "%s, Finale" % move.display_name
	var base: TechniqueData = _ready_move(move, learner)
	var live: TechniqueData = _ready_move(move, learner, [&"summon_finale"])
	_check(tag, "cambia solo summon_burst e summon_burst_size", _changed(base, live) == PackedStringArray(["summon_burst", "summon_burst_size"]), ", ".join(_changed(base, live)))
	live.duration = SHORT_DURATION
	await _clear_field()
	var origin: Vector2 = _caster()
	_begin_capture()
	_launch(live, origin)
	var spots: PackedVector2Array = summons._pos.duplicate()
	await _wait(SHORT_DURATION + summons.config.pop_seconds + WAIT_SHORT)
	_capturing = false
	var radius: float = live.hit_radius * live.summon_burst_size
	var bursts_ok: bool = _areas.size() == live.summon_count
	for k: int in _areas.size():
		var area: Array = _areas[k]
		var attack: AttackInfo = area[4]
		bursts_ok = bursts_ok and area[0] == TechniqueData.Shape.CIRCLE and absf(area[3] - radius) <= SIZE_TOLERANCE and is_equal_approx(attack.damage, live.damage * live.summon_burst) and not attack.can_react and attack.technique == live
		bursts_ok = bursts_ok and (area[1] as Vector2).distance_to(spots[k]) <= REST_TOLERANCE
	_check(tag, "ognuna delle %d creature, sparendo, scoppia dov'è: raggio %s, danno %s, senza reazioni" % [live.summon_count, _num(radius), _num(live.damage * live.summon_burst)], bursts_ok, str(_areas.size()))
	_check(tag, "lo scoppio si vede (scoppio della libreria)", _shown.filter(func(s: Array) -> bool: return s[2] == TechniqueData.Vfx.BURST).size() == live.summon_count, "")
	_check_volumes(tag, [attack_effects.config.blast_volume])


# Forma propria di Sproutlings: i germogli seguono il domatore e combattono
# attorno a lui, invece che dove nascono.
func _test_follow_tamer() -> void:
	var tag: String = "Sproutlings, Forma propria"
	var base: TechniqueData = _ready_move(SPROUTLINGS, LUMACA)
	var live: TechniqueData = _ready_move(SPROUTLINGS, LUMACA, [&"sproutlings_shape"])
	_check(tag, "cambia solo follows_tamer", _changed(base, live) == PackedStringArray(["follows_tamer"]), ", ".join(_changed(base, live)))
	await _clear_field()
	var origin: Vector2 = _caster()
	var aimed: Vector2 = origin + CIRCLE_AT
	_place(aimed, ENEMY_HP)
	_launch(live, origin)
	_check(tag, "nascono attorno al domatore (non dove si mira)", summons.creature_count() == live.summon_count and _all_near(_tamer(), live.radius * summons.config.spawn_spread + REST_TOLERANCE), "")
	await _wait(WAIT_BITES * 0.5)
	_check(tag, "il nemico nel punto mirato, lontano dal domatore, non è morso", is_equal_approx(_hp_at(aimed), ENEMY_HP) and _tamer().distance_to(aimed) > live.radius + summons.config.home_slack, "")
	var moved: Vector2 = Vector2(0.0, -7.0)
	_move_tamer(moved)
	await _wait(WAIT_BITES)
	_check(tag, "il domatore si sposta e loro lo seguono", _all_near(_tamer(), live.radius * summons.config.spawn_spread + REST_TOLERANCE), "")
	var near: Vector2 = _tamer() + Vector2(live.radius * 0.5, 0.0)
	_place(near, ENEMY_HP)
	await _wait(WAIT_BITES)
	_check(tag, "e mordono chi gli è vicino", _hp_at(near) <= ENEMY_HP - live.damage + DAMAGE_TOLERANCE, _num(_hp_at(near)))
	_move_tamer(-moved)
	summons.clear()


# Scambio proprio di Shadow Brood: il doppio delle creature, il doppio di vita.
func _test_brood_trade() -> void:
	var tag: String = "Shadow Brood, Scambio"
	var base: TechniqueData = _ready_move(SHADOW_BROOD, TASSO)
	var live: TechniqueData = _ready_move(SHADOW_BROOD, TASSO, [&"shadow_brood_trade"])
	_check(tag, "cambia solo quante creature (%d invece di %d) e quanto costano (%s%% invece di %s%%)" % [live.summon_count, base.summon_count, _num(live.tamer_life_cost * 100.0), _num(base.tamer_life_cost * 100.0)], _changed(base, live) == PackedStringArray(["summon_count", "summon_max", "tamer_life_cost"]) and live.summon_count == base.summon_count * 2 and is_equal_approx(live.tamer_life_cost, base.tamer_life_cost * 2.0), ", ".join(_changed(base, live)))
	await _clear_field()
	tamer.hp = tamer.data.max_hp
	_launch(live, _caster())
	_check(tag, "nascono %d creature e il domatore paga %d HP" % [live.summon_count, ceili(tamer.data.max_hp * live.tamer_life_cost)], summons.creature_count() == live.summon_count and tamer.hp == tamer.data.max_hp - ceili(tamer.data.max_hp * live.tamer_life_cost), "%d, %d" % [summons.creature_count(), tamer.hp])
	summons.clear()
	tamer.hp = tamer.data.max_hp
	tamer.hp_changed.emit(tamer.hp, tamer.data.max_hp)


# 4. A schermo: un riquadro per creatura nel MultiMesh del suo sprite (e la
# sua ombra), in piedi verso la camera, anche quando la camera gira.
func _test_drawing() -> void:
	var tag: String = "a schermo"
	await _clear_field()
	_launch(_ready_move(SPROUTLINGS, LUMACA), _caster())
	_launch(_ready_move(SHADOW_BROOD, TASSO), _caster())
	await _wait(WAIT_SHORT)
	var ok: bool = true
	for move: TechniqueData in [SPROUTLINGS, SHADOW_BROOD]:
		var look: Array = summons._looks[move.summon_sprite]
		var body: MultiMesh = look[0]
		var shadow: MultiMesh = look[1]
		ok = ok and look[5] == move.summon_count and body.visible_instance_count == move.summon_count and shadow.visible_instance_count == move.summon_count
	_check(tag, "un riquadro per creatura nel MultiMesh del suo sprite, e la sua ombra (%d + %d)" % [SPROUTLINGS.summon_count, SHADOW_BROOD.summon_count], ok, "")
	for turn: float in [0.0, TURN_DEGREES]:
		summons.on_camera_turn_changed(turn)
		await get_tree().process_frame
		var view: Basis = CameraConfig.sprite_basis(summons._view_tilt, turn)
		var look: Array = summons._looks[SPROUTLINGS.summon_sprite]
		# Il primo riquadro scritto (la prima creatura: un germoglio).
		var buffer: PackedFloat32Array = look[3]
		var x_axis: Vector3 = Vector3(buffer[0], buffer[4], buffer[8])
		var y_axis: Vector3 = Vector3(buffer[1], buffer[5], buffer[9])
		var standing: bool = y_axis.normalized().is_equal_approx(view.y) and absf(x_axis.normalized().dot(view.x)) > 0.999
		var feet: Vector2 = Vector2(buffer[3], buffer[11])
		var turn_param: Vector2 = (look[2] as ShaderMaterial).get_shader_parameter(&"view_turn")
		_check(tag, "camera girata di %s°: le creature guardano la camera, stanno dove sono, l'ombra sa quanto è girata" % _num(turn), look[5] == SPROUTLINGS.summon_count and standing and feet.distance_to(summons._pos[0]) <= SIZE_TOLERANCE and turn_param.is_equal_approx(Vector2(sin(deg_to_rad(turn)), cos(deg_to_rad(turn)))), "")
	summons.on_camera_turn_changed(0.0)
	summons.clear()
	await get_tree().process_frame
	_check(tag, "tolte, i MultiMesh sono vuoti", (summons._looks[SPROUTLINGS.summon_sprite][0] as MultiMesh).visible_instance_count == 0 and summons._looks[SPROUTLINGS.summon_sprite][5] == 0, "")


# 5. Il tempo a frame: 300 nemici e le evocazioni al massimo (4 Sproutlings
# da 8 germogli e 2 Shadow Brood col loro Scambio: 52 creature).
func _test_time() -> void:
	var group: String = "tempo a frame"
	await _clear_field()
	var t: Vector2 = _tamer()
	for k: int in PERF_ENEMIES:
		var angle: float = k * 2.39996323
		var i: int = _place(t + Vector2.from_angle(angle) * (2.0 + 12.0 * float(k) / PERF_ENEMIES), 1.0e9)
		horde._pin_left[i] = 0.0
	var sprout: TechniqueData = _ready_move(SPROUTLINGS, LUMACA)
	sprout.summon_count = PERF_SPROUTS
	sprout.duration = 1000.0
	var brood: TechniqueData = _ready_move(SHADOW_BROOD, TASSO, [&"shadow_brood_trade"])
	brood.duration = 1000.0
	brood.tamer_life_cost = 0.0
	for k: int in PERF_SPROUT_GROUPS:
		combat.on_technique_launched(0, sprout, t, t + Vector2.from_angle(TAU * k / PERF_SPROUT_GROUPS) * 5.0, t)
	for k: int in PERF_BROOD_GROUPS:
		combat.on_technique_launched(0, brood, t, t + Vector2.from_angle(PI * 0.25 + PI * k) * 5.0, t)
	await _wait(PERF_GATHER)
	var count: int = summons.creature_count()
	var best: float = INF
	for block: int in PERF_BLOCKS:
		var start: int = Time.get_ticks_usec()
		for k: int in PERF_ROUNDS:
			summons.step(PERF_FRAME)
			summons._draw()
		best = minf(best, (Time.get_ticks_usec() - start) / 1000.0 / PERF_ROUNDS)
		await get_tree().process_frame
	print("  tempo a frame delle evocazioni: %.3f ms con %d creature e %d nemici" % [best, count, horde._count])
	_check(group, "con %d nemici e %d creature, le evocazioni (ciclo e disegno) costano meno di %.1f ms a frame" % [PERF_ENEMIES, count, PERF_MAX_MS], horde._count >= PERF_ENEMIES and count == PERF_SPROUT_GROUPS * PERF_SPROUTS + PERF_BROOD_GROUPS * brood.summon_count and best < PERF_MAX_MS, "%.3f ms" % best)
	summons.clear()


# --- Per guardare -------------------------------------------------------------------

func _run_pose(k: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var pose: Array = POSES[k]
	var ids: Array[StringName] = []
	for id: StringName in pose[1]:
		ids.append(id)
	var learner: MonsterData = LUMACA if pose[0] == SPROUTLINGS else TASSO
	var live: TechniqueData = _ready_move(pose[0], learner, ids)
	_label.text = "%d. %s %s\n%s" % [k + 1, live.display_name, str(pose[1]), TechniqueInfo.describe(live)]
	while true:
		await _clear_field()
		var center: Vector2 = _caster() + CIRCLE_AT
		if live.follows_tamer:
			center = _tamer()
		for j: int in 9:
			var i: int = _place(center + Vector2.from_angle(TAU * j / 9.0) * (1.5 + 1.2 * (j % 3)), 60.0 if j % 2 == 0 else ENEMY_HP)
			horde._pin_left[i] = 0.0
			horde._speed[i] = 0.5
		tamer.hp = tamer.data.max_hp
		_launch(live, _caster())
		await _wait(POSE_EVERY)


# --- Aiuti ----------------------------------------------------------------------

func _caster() -> Vector2:
	return _tamer() + CASTER_OFFSET


func _tamer() -> Vector2:
	var p: Vector3 = tamer.global_position
	return Vector2(p.x, p.z)


func _move_tamer(by: Vector2) -> void:
	tamer.global_position += Vector3(by.x, 0.0, by.y)
	tamer.position_changed.emit(tamer.global_position)


# La copia della mossa come quella in campo della squadra (in mano a
# learner, al posto 0), con le alterazioni ids prese come le prende la
# squadra; il combattimento sa che il posto 0 è quel mostro.
func _ready_move(move: TechniqueData, learner: MonsterData, ids: Array[StringName] = []) -> TechniqueData:
	var copy: TechniqueData = move.duplicate() as TechniqueData
	copy.type = move.element_in(learner, 0)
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
	combat.on_techniques_ready([copy] as Array[TechniqueData], [learner] as Array[MonsterData], PackedInt32Array([0]))
	return copy


# Lancia la copia live come la squadra: prima l'effetto a schermo, poi il
# combattimento (slot 0), mirando il cerchio a CIRCLE_AT dal mostro.
func _launch(live: TechniqueData, origin: Vector2) -> void:
	var a: Vector2 = origin + CIRCLE_AT
	attack_effects.on_technique_launched(0, live, origin, a, a)
	combat.on_technique_launched(0, live, origin, a, a)


func _row(learner: MonsterData, name: String) -> MoveEntry:
	for entry: MoveEntry in learner.level_moves + learner.goal_moves:
		if entry.planned_name == name:
			return entry
	return null


# I numeri della mossa che cambiano fra base e live.
func _changed(base: TechniqueData, live: TechniqueData) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for property: Dictionary in base.get_property_list():
		if property.usage & PROPERTY_USAGE_STORAGE == 0:
			continue
		var name: String = property.name
		if name == "resource_path" or name == "resource_name" or name == "script" or name == "type":
			continue
		if base.get(name) != live.get(name):
			names.append(name)
	return names


func _all_near(point: Vector2, reach: float) -> bool:
	for k: int in summons.creature_count():
		if summons._pos[k].distance_to(point) > reach:
			return false
	return summons.creature_count() > 0


func _check_volumes(tag: String, expected: Array) -> void:
	for volume: VfxVolume in expected:
		_check(tag, "effetto a schermo: %s, nell'elenco di volume_effects.tres" % (volume.resource_path.get_file() if volume != null else "-"), volume != null and _volumes.has(volume) and volume_effects.config.volumes.has(volume), _volume_names())


func _clear_field() -> void:
	summons.clear()
	await get_tree().process_frame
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
	_requests.clear()
	_combat_areas.clear()
	_areas.clear()
	_shown.clear()
	_born.clear()
	_kills.clear()
	_costs.clear()
	_volumes.clear()
	_capturing = true


func _wait(seconds: float) -> void:
	var until: float = _game_time + seconds
	while _game_time < until:
		await get_tree().process_frame


func _finish() -> void:
	if _failures.is_empty():
		print("Evocazioni: tutto come previsto (%d controlli)." % _checks)
		_label.text = "Evocazioni: tutto come previsto (%d controlli)" % _checks
	else:
		print("Evocazioni: %d controlli su %d non vanno:" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - " + failure)
		_label.text = "Evocazioni: %d controlli non vanno" % _failures.size()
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

func _on_requested(technique: TechniqueData, attack: AttackInfo, monster: int, _origin: Vector2, center: Vector2, radius: float) -> void:
	if _capturing:
		_requests.append([technique, attack, monster, center, radius])


func _on_combat_area(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if _capturing:
		_combat_areas.append([shape, a, b, size, attack])


func _on_area(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if _capturing:
		_areas.append([shape, a, b, size, attack])


func _on_shown(_shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, _color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet) -> void:
	if _capturing:
		_shown.append([a, size, vfx, sheet])


func _on_born(at: Vector2, _radius: float, _color: Color) -> void:
	if _capturing:
		_born.append(at)


func _on_cost(fraction: float) -> void:
	if _capturing:
		_costs.append(fraction)


func _on_defeated(sources: PackedInt32Array, techniques: Array[TechniqueData], _kinds: Array[EnemyData], _corrupted: PackedByteArray, _causes: PackedByteArray, positions: PackedVector2Array) -> void:
	if not _capturing:
		return
	for k: int in sources.size():
		_kills.append([sources[k], techniques[k], positions[k]])


func _on_volume(volume: VfxVolume, _at: Vector2, _size: float, _color: Color, _seconds: float, _follow: bool, _delay: float, _direction: Vector2, _across: float) -> void:
	if _capturing:
		_volumes.append(volume)
