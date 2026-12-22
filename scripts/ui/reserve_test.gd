extends Node
## Scena di prova della riserva, passo R3 (docs/PIANO_RISERVA.md):
## scenes/tests/test_reserve.tscn. Apre la scena di gioco vera con lo Stratega
## (furetto, medusa, talpa), riempie la riserva col tasto di debug F8 e
## controlla che chi è in riserva tenga tutto e non faccia niente, e che il
## cambio lo riporti com'era. Il tempo della vita lo fa passare la prova.
## Con -- --quit-at-end si chiude da sola.

const FIRE: TypeData = preload("res://data/types/fire.tres")
const ENEMY: EnemyData = preload("res://data/enemies/fire.tres")
const BIG_HIT: float = 100000.0

@onready var _select: SquadSelect = $Main/SquadSelect
@onready var _squad: Squad = $Main/Squad
@onready var _reserve: ReserveSystem = $Main/Reserve
@onready var _health: MonsterHealth = $Main/MonsterHealth
@onready var _levels: MonsterLevels = $Main/MonsterLevels
@onready var _evolution: EvolutionSystem = $Main/EvolutionSystem
@onready var _moves: MovesSystem = $Main/MovesSystem
@onready var _progression: ProgressionSystem = $Main/ProgressionSystem
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _wheel: TechniqueWheel = $Main/TechniqueWheel
@onready var _hud: Hud = $Main/Hud
@onready var _gate: DuelGate = $Main/DuelGate

var _checks: int = 0
var _failures: int = 0
var _fired: Dictionary = {}  # mostro -> attacchi base partiti
var _all_down: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await _frames(3)
	_health.set_process(false)
	_squad.base_attack_fired.connect(func(_o: Vector2, _d: Vector2, attack: AttackInfo, _h: bool, _r: float, _b: int, _br: float) -> void: _note(attack))
	_squad.base_area_attack_fired.connect(func(_s: TechniqueData.Shape, _a: Vector2, _b: Vector2, _size: float, attack: AttackInfo) -> void: _note(attack))
	# L'attacco base di Germolo (il quarto) è la scia che lascia camminando.
	_squad.trail_dropped.connect(func(_a: Vector2, _b: Vector2, _w: float, attack: AttackInfo, _s: float, _t: float) -> void: _note(attack))
	_health.all_knocked_out.connect(func() -> void: _all_down += 1)
	await _key(KEY_X)
	for code: Key in [KEY_1, KEY_2, KEY_3]:
		await _key(code)
	await _key(KEY_ENTER)
	await _frames(5)
	await _check_fill()
	await _check_swap()
	_check_life()
	_check_experience()
	_check_waiting()
	_check_cards()
	await _check_queue()
	_check_knockout()
	print("Riserva: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


# --- F8 riempie la riserva; chi è lì non fa niente -----------------------------------

func _check_fill() -> void:
	_check("all'inizio in campo i 3 scelti, riserva vuota", _field() == [0, 1, 2] and _out() == [])
	await _key(KEY_F8)
	_check("F8: un mostro nuovo in riserva", _squad.monsters.size() == 4 and _out() == [3], str(_out()))
	await _key(KEY_F8)
	_check("F8 ancora: due in riserva", _squad.monsters.size() == 5 and _out() == [3, 4], str(_out()))
	_check("e in campo sempre gli stessi", _field() == [0, 1, 2])
	_check("chi è in riserva ha le sue mosse e la sua passiva", _squad.moves_of(3).size() > 0 and _squad._passives[3] != null)
	_check("non si vede", not _squad._views[3].visible and not _squad._views[4].visible)
	_check("ha la vita piena", _health.life_of(3) > 0.0 and is_equal_approx(_health.life_of(3), _health.max_life_of(3)))
	_check("l'HUD ha 3 caselle", _panels() == 3, "%d" % _panels())
	_check("nel duello entrano in 3", _gate.snapshot().fighters.size() == 3)
	_check("Stratega e All-Out contano 3 mostri", $Main/CombatSystem._monster_count == 3 and $Main/AllOutSystem._monster_count == 3)
	var power: float = 0.0
	for i: int in 3:
		power += _squad._base_damage(i)
	_check("l'All-Out usa solo il danno di chi è in campo", absf($Main/AllOutSystem._squad_base_damage - power) < 0.01)
	($Main/Horde as Horde).spawn(60)
	_fired.clear()
	await get_tree().create_timer(4.0).timeout
	_check("in riserva non attacca (in campo sì)", not _fired.is_empty() and not _fired.has(3) and not _fired.has(4), str(_fired))
	var attacks: EliteAttacks = $Main/EliteAttacks
	_check("un élite non lo sceglie come bersaglio", attacks._strongest_attacker({"dealt_by": {3: 100.0, 1: 5.0}}) == 1)


# --- Il cambio -----------------------------------------------------------------------

func _check_swap() -> void:
	var file: Array[TechniqueData] = _squad.moves_of(0)
	var card: CardData = CardData.new()
	card.kind = CardData.Kind.STAT
	card.monster = 0
	card.stat = MonsterData.Stat.POWER
	card.stat_bonus = 0.5
	_squad.on_card_applied(card)
	_levels.add_levels(0, 1)
	var power: float = _squad._base_damage(0)
	var level: int = _levels.level_of(0)
	_check("la prova parte da un mostro cresciuto", level >= 2)
	var at: Vector2 = _squad._world_positions[0]
	_reserve.swap(0, 3)
	_check("al posto 1 c'è chi è entrato", _field() == [3, 1, 2] and _out() == [0, 4], "%s %s" % [_field(), _out()])
	_check("compare dov'era chi è uscito", _squad._world_positions[3].distance_to(at) < 0.01 and _squad._views[3].visible)
	_check("chi è uscito non si vede più", not _squad._views[0].visible)
	await _frames(3)
	_check("nel duello il primo è chi è entrato", _gate.snapshot().fighters[0].monster == _squad.monsters[3] and _gate.snapshot().fighters.size() == 3)
	var title: String = ""
	for label: Node in _panel(0).find_children("*", "Label", true, false):
		title += (label as Label).text + "|"
	_check("l'HUD lo mette nella prima casella", title.begins_with("1  " + _squad.monsters[3].name_at(0).to_upper()), title)
	await _key(KEY_SPACE)
	await _frames(3)
	for k: int in 3:
		await _key([KEY_1, KEY_2, KEY_3][k])
		_check("nel Focus il tasto %d apre il mostro %d" % [k + 1, _field()[k]], _wheel.shown()["monster"] == _field()[k], str(_wheel.shown()["monster"]))
	_check("e le schede sono 3", _wheel.shown()["tabs"].size() == 3)
	await _key(KEY_D)
	_check("D gira solo fra quelli in campo", _wheel.shown()["monster"] == 3)
	await _key(KEY_SPACE)
	await _frames(3)
	_fired.clear()
	await get_tree().create_timer(4.0).timeout
	_check("chi è entrato combatte, chi è uscito no", _fired.has(3) and not _fired.has(0), str(_fired))
	_reserve.swap(3, 0)
	_check("tornato com'era: livello, danno con la carta, mosse", _field() == [0, 1, 2] and _levels.level_of(0) == level and absf(_squad._base_damage(0) - power) < 0.01 and _squad.moves_of(0) == file)
	_reserve.swap(3, 0)
	_reserve.swap(0, 1)
	_check("un cambio che non ha senso non fa niente", _field() == [0, 1, 2] and _out() == [3, 4], "%s %s" % [_field(), _out()])


# --- Vita: ferma in riserva ------------------------------------------------------------

func _check_life() -> void:
	var full: float = _health.max_life_of(1)
	_health.on_monster_struck(1, 40.0, FIRE, true)
	var hurt: float = _health.life_of(1)
	_check("la prova parte da un mostro ferito", hurt < full)
	_reserve.swap(1, 3)
	_health.advance(60.0)
	_check("in riserva la vita non torna", is_equal_approx(_health.life_of(1), hurt), "%s" % _health.life_of(1))
	_health.on_leveled_up(1, 9)
	_health.on_monster_healed(1, 0.5)
	_check("neanche salendo di livello o con una cura", is_equal_approx(_health.life_of(1), hurt))
	_health.on_monster_struck(1, 10.0, FIRE, true)
	_check("e non si può colpire", is_equal_approx(_health.life_of(1), hurt))
	_reserve.swap(3, 1)
	_check("rientra ferito com'era", is_equal_approx(_health.life_of(1), hurt))
	_health.advance(60.0)
	_check("e in campo la vita torna", _health.life_of(1) > hurt)


# --- Esperienza ----------------------------------------------------------------------

func _check_experience() -> void:
	var before: Array[float] = []
	for i: int in 5:
		before.append(_total_xp(i))
	_kill(1, 6)
	var gain: float = _total_xp(1) - before[1]
	var share: float = gain / 3.0 * _levels.config.reserve_xp_share
	_check("la quota della riserva è la metà", is_equal_approx(_levels.config.reserve_xp_share, 0.5))
	_check("chi dà il colpo prende tutto, gli altri in campo niente", gain > 0.0 and is_equal_approx(_total_xp(0), before[0]))
	for i: int in [3, 4]:
		_check("riserva %d: guadagno / 3 x 0,5" % i, absf(_total_xp(i) - before[i] - share) < 0.01, "%s invece di %s" % [_total_xp(i) - before[i], share])


# --- Evoluzione, mosse e imprese aspettano ---------------------------------------------

func _check_waiting() -> void:
	_levels.add_levels(3, 30)
	_check("la prova: chi è in riserva è pronto a evolvere e a imparare", _evolution._is_waiting(3) and not _moves.pending_moves(3).is_empty())
	_evolution._try_start()
	_check("ma in riserva non evolve", _evolution._current != 3, str(_evolution._current))
	if _evolution._current >= 0:
		_evolution.on_passive_picked(0)
	var batch: Array = _moves._batch_for_pause()
	_check("e non gli si propongono mosse", batch.all(func(entry: Array) -> bool: return entry[0] != 3) and not _moves.pending_moves(3).is_empty())
	var goal: MoveEntry = null
	var who: int = -1
	for i: int in [3, 4]:
		for entry: MoveEntry in _squad.monsters[i].goal_moves:
			if goal == null and entry != null and MovesSystem.COUNTED_GOALS.has(entry.goal):
				goal = entry
				who = i
	var counted: int = _moves.goal_count(who, goal.goal)
	_moves._count_goal(who, goal.goal, 1)
	_check("le sue imprese non avanzano", _moves.goal_count(who, goal.goal) == counted, "%d" % counted)
	_reserve.swap(2, 3)
	_evolution._try_start()
	_check("tornato in campo evolve", _evolution._current == 3, str(_evolution._current))
	_evolution.on_passive_picked(0)
	_check("ed è allo stadio 2", _squad._stage[3] == 1)
	_reserve.swap(3, 2)
	_check("lo stadio resta anche in riserva", _squad._stage[3] == 1 and _field() == [0, 1, 2])


# --- Le carte ---------------------------------------------------------------------------

func _check_cards() -> void:
	var owners: Dictionary = {}
	for entry: Dictionary in _progression._candidates():
		owners[entry.monster] = true
	_check("le carte sono solo per chi è in campo", owners.has(0) and owners.has(1) and owners.has(2) and not owners.has(3) and not owners.has(4), str(owners.keys()))


# --- La coda --------------------------------------------------------------------------------

func _check_queue() -> void:
	# Le evoluzioni rimaste si chiudono prima: tengono fermo il gioco.
	for k: int in 12:
		await _frames(2)
		if _evolution._current >= 0:
			_evolution.on_passive_picked(0)
	while _moves.is_open():
		_moves.on_refuse_chosen()
	_time.on_focus_granted(1000.0)
	_squad._cooldown_left.fill(0.0)
	await _key(KEY_SPACE)
	await _frames(3)
	_check("il Focus è aperto", _wheel.shown()["level"] == "techniques", str(_wheel.shown()["level"]))
	var start: float = _time.focus
	var own: PackedInt32Array = _slots_of(0)
	var other: PackedInt32Array = _slots_of(1)
	_squad.on_technique_confirmed(own[0], Vector2.ZERO, Vector2.ONE)
	_squad.on_technique_confirmed(other[0], Vector2.ZERO, Vector2.ONE)
	var for_one: float = _time.focus_cost(0)
	_squad.on_technique_confirmed(other[1], Vector2.ZERO, Vector2.ONE)
	var spent: float = start - _time.focus
	_reserve.swap(0, 3)
	_check("le tecniche di chi esce lasciano la coda, le altre restano", _squad._queue_slots == PackedInt32Array([other[0], other[1]]), str(_squad._queue_slots))
	_check("e torna proprio il loro Focus", absf(_time.focus - (start - spent + for_one)) < 0.5, "%s invece di %s" % [_time.focus, start - spent + for_one])
	_squad.on_technique_confirmed(own[0], Vector2.ZERO, Vector2.ONE)
	_check("chi è in riserva non si mette in coda", _squad._queue_slots.size() == 2)
	_reserve.swap(3, 0)
	_squad.on_unqueue_requested()
	_squad.on_unqueue_requested()
	await _key(KEY_SPACE)
	await _frames(3)


# --- KO e sconfitta ---------------------------------------------------------------------------

func _check_knockout() -> void:
	_health.on_monster_struck(2, BIG_HIT, FIRE, true)
	_health.advance(4.0)
	_check("la prova: la talpa è a terra", _health.is_down(2))
	_reserve.swap(2, 4)
	_health.advance(60.0)
	_check("in riserva resta a terra: il tempo è fermo", _health.is_down(2))
	_reserve.swap(4, 2)
	_check("rientra ancora a terra", _health.is_down(2) and _squad._is_down(2))
	_health.advance(_health.config.knockout_seconds - 4.0 - 1.0)
	_check("il conto riprende da dov'era", _health.is_down(2))
	_health.advance(1.5)
	_check("e poi si rialza", not _health.is_down(2))
	# Due a terra e uno in piedi: se al suo posto entra uno a terra, è finita.
	_health._rescuer = -1
	_health.on_monster_struck(0, BIG_HIT, FIRE, true)
	_reserve.swap(0, 3)
	_health.on_monster_struck(1, BIG_HIT, FIRE, true)
	_health.on_monster_struck(2, BIG_HIT, FIRE, true)
	_check("con uno in piedi si continua", _all_down == 0)
	_reserve.swap(3, 0)
	_check("tutti quelli in campo a terra: sconfitta, anche con la riserva sana", _all_down == 1 and not _health.is_down(3) and not _health.is_down(4))


# --- Aiuti ---------------------------------------------------------------------------------------

func _field() -> Array:
	return Array(_reserve.field())


func _out() -> Array:
	return Array(_reserve.reserve())


func _slots_of(monster: int) -> PackedInt32Array:
	var slots: PackedInt32Array = PackedInt32Array()
	for slot: int in _squad._technique_owner.size():
		if _squad._technique_owner[slot] == monster:
			slots.append(slot)
	return slots


# L'esperienza presa in tutto dal mostro, livelli compresi.
func _total_xp(monster: int) -> float:
	var total: float = _levels._xp[monster]
	for level: int in range(1, _levels.level_of(monster)):
		total += _levels.needed_for(level)
	return total


func _kill(source: int, count: int) -> void:
	var sources: PackedInt32Array = PackedInt32Array()
	var techniques: Array[TechniqueData] = []
	var kinds: Array[EnemyData] = []
	var zeros: PackedByteArray = PackedByteArray()
	var places: PackedVector2Array = PackedVector2Array()
	for k: int in count:
		sources.append(source)
		techniques.append(null)
		kinds.append(ENEMY)
		zeros.append(0)
		places.append(Vector2.ZERO)
	_levels.on_enemies_defeated_by(sources, techniques, kinds, zeros, zeros, places)


func _note(attack: AttackInfo) -> void:
	if attack != null and attack.source >= 0:
		_fired[attack.source] = int(_fired.get(attack.source, 0)) + 1


func _panels() -> int:
	var count: int = 0
	while _panel(count) != null:
		count += 1
	return count


func _panel(index: int) -> Node:
	var found: int = 0
	for child: Node in _hud._slots.get_children():
		if child.is_queued_for_deletion():
			continue
		if found == index:
			return child
		found += 1
	return null


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail])


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)
