extends CanvasLayer
## Scena di prova del passo M34 delle mosse: la parte della squadra nelle
## reazioni della Corruzione (le reazioni sui nemici le controlla
## test_reactions). Squadra: il tasso (Corruzione), la medusa e il colibrì.
## Controlla:
## 1. la regola dei bersagli (DESIGN.md, "La Corruzione", Bersagli): coi suoi
##    graffi il tasso non torna su un nemico già corrotto (col segno o lo stato
##    della Corruzione) se ne ha un altro a tiro; se lo sono tutti, il più
##    vicino. Un mostro che non è di Corruzione (la medusa) prende sempre il
##    più vicino;
## 2. Ritorno (Corruzione + Aria), il prezzo: le tecniche usate negli ultimi
##    secondi del Ritorno tornano in ricarica dall'inizio; quelle usate prima
##    e quelle pronte restano come sono; un'altra reazione non tocca le
##    ricariche.
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Corruzione nella squadra: tutto come previsto (N controlli)." oppure cosa
## non va. Con -- --quit-at-end si chiude da sola.
##
## Niente al caso: i nemici li mette la prova, inchiodati; gli attacchi base
## sono fermi tranne quando la prova lascia partire un graffio del tasso; il
## tasso è tenuto fermo; la fame tenuta a zero.

const TASSO: int = 0
const MEDUSA: int = 1
const COLIBRI: int = 2
const CHOMP: TechniqueData = preload("res://data/moves/body/chomp.tres")
const MIASMA: TechniqueData = preload("res://data/moves/corruption/miasma.tres")
const PLAIN_KIND: int = 0
const KILL_DAMAGE: float = 10000000.0
const SAME_POINT: float = 0.05
const TAMER_HP: int = 100000
## Dove si mettono i due nemici da graffiare, rispetto al tasso: uno più
## vicino da una parte, uno un po' più lontano dall'altra.
const CLOSE: Vector2 = Vector2(1.0, 0.0)
const OTHER: Vector2 = Vector2(-1.4, 0.0)
const TOLERANCE: float = 0.001

static var _quit_at_end: bool = false

## Tasso, medusa, colibrì.
@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var tamer: Tamer
@export var type_chart: TypeChart
@export var corruption: TypeData
@export var air: TypeData

var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _time: float = 0.0
var _label: Label
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _frozen: Array[bool] = [true, true, true]
var _claws: Array = []  # [frame, centro]
var _fired: Array = []  # reazioni dell'orda


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
	_label = Label.new()
	_label.position = Vector2(16.0, 820.0)
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	squad.techniques_ready.connect(_on_techniques)
	squad.techniques_changed.connect(_on_techniques)
	squad.base_area_attack_fired.connect(func(_shape: TechniqueData.Shape, a: Vector2, _b: Vector2, _size: float, attack: AttackInfo) -> void:
		if attack.source == TASSO and attack.technique == null:
			_claws.append([Engine.get_process_frames(), a]))
	horde.reactions_triggered.connect(func(reaction: ReactionData, _positions: PackedVector2Array, _links: PackedVector2Array, _source: int) -> void: _fired.append(reaction))
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	squad.set_start_moves(TASSO, [CHOMP, MIASMA] as Array[TechniqueData])
	squad.on_squad_chosen(squad_members)
	_run.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	if squad._attack_timer.size() == squad_members.size():
		for m: int in squad_members.size():
			if _frozen[m]:
				squad._attack_timer[m] = INF
				squad._hits_left[m] = 0
		squad._held[TASSO] = 1
		squad._set_hunger(TASSO, 0.0)
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)


func _run() -> void:
	print("Corruzione nella squadra: prova.")
	_label.text = "Corruzione nella squadra: prova in corso..."
	await _wait(0.5)
	squad._hold_position[TASSO] = squad._world_positions[TASSO]
	await _wait(0.1)
	await _test_targets()
	await _test_rewind_price()
	_report()


# --- 1. La regola dei bersagli ---------------------------------------------------

func _test_targets() -> void:
	var group: String = "bersagli"
	_kill_all()
	await _wait(0.1)
	var origin: Vector2 = squad._world_positions[TASSO]
	var close: Vector2 = origin + CLOSE
	var other: Vector2 = origin + OTHER
	_place(PackedVector2Array([close, other]))
	await _wait(0.05)
	var first: Array = await _one_claw()
	_check(group, "il primo graffio va sul più vicino, che prende il segno della Corruzione", not first.is_empty() and (first[1] as Vector2).distance_to(close) < SAME_POINT and _mark_of(close) == horde._type_index[corruption], str(first))
	var second: Array = await _one_claw()
	_check(group, "il secondo non torna su di lui (già corrotto): va sull'altro, più lontano", not second.is_empty() and (second[1] as Vector2).distance_to(other) < SAME_POINT, str(second))
	var third: Array = await _one_claw()
	_check(group, "corrotti tutti e due: torna sul più vicino", not third.is_empty() and (third[1] as Vector2).distance_to(close) < SAME_POINT, str(third))
	# Lo stato corrotto vale come il segno.
	_kill_all()
	await _wait(0.1)
	_place(PackedVector2Array([close, other]))
	_corrupt(close)
	# Un mostro che non è di Corruzione prende sempre il più vicino.
	var reach: float = 5.0
	var medusa_target: Vector2 = squad._base_target(squad_members[MEDUSA], origin, reach)
	var tasso_target: Vector2 = squad._base_target(squad_members[TASSO], origin, reach)
	_check(group, "la medusa (Acqua) mira il più vicino anche se è corrotto; il tasso no", medusa_target.distance_to(close) < SAME_POINT and tasso_target.distance_to(other) < SAME_POINT, "%s / %s" % [str(medusa_target - origin), str(tasso_target - origin)])
	var by_state: Array = await _one_claw()
	_check(group, "chi ha lo stato corrotto (senza segno) è già corrotto: il graffio va sull'altro", not by_state.is_empty() and (by_state[1] as Vector2).distance_to(other) < SAME_POINT, str(by_state))
	_kill_all()
	await _wait(0.1)


# --- 2. Ritorno: il prezzo -------------------------------------------------------

func _test_rewind_price() -> void:
	var group: String = "Ritorno, il prezzo"
	var rewind: ReactionData = _reaction("Ritorno")
	var other_reaction: ReactionData = _reaction("Mutazione")
	_check(group, "Ritorno ha il prezzo sulle ricariche, %s s" % _num(rewind.rewind_seconds), rewind.rewind_recharges and rewind.rewind_seconds > 0.0, "")
	# Tre tecniche con ricarica lunga: una usata da poco, una da prima, una pronta.
	var slots: Array[int] = []
	for slot: int in _techniques.size():
		if _techniques[slot].cooldown > rewind.rewind_seconds + 1.5:
			slots.append(slot)
	_check(group, "la squadra ha almeno tre tecniche con la ricarica più lunga di %s s" % _num(rewind.rewind_seconds + 1.5), slots.size() >= 3, str(slots))
	if slots.size() < 3:
		return
	var recent: int = slots[0]
	var older: int = slots[1]
	var ready: int = slots[2]
	var origin: Vector2 = squad._world_positions[TASSO]
	for order: int in 2:
		var tag: String = "%s (%s)" % [group, "segno d'Aria, tecnica di Corruzione" if order == 0 else "segno della Corruzione, tecnica d'Aria"]
		_kill_all()
		await _wait(0.1)
		_place(PackedVector2Array([origin + Vector2(0.0, -4.0)]))
		var at: Vector2 = origin + Vector2(0.0, -4.0)
		var recent_left: float = _techniques[recent].cooldown - rewind.rewind_seconds * 0.5
		var older_left: float = _techniques[older].cooldown - (rewind.rewind_seconds + 1.0)
		_hit(at, air if order == 0 else corruption, false)
		_fired.clear()
		squad._cooldown_left[recent] = recent_left
		squad._cooldown_left[older] = older_left
		squad._cooldown_left[ready] = 0.0
		_hit(at, corruption if order == 0 else air, true)
		_check(tag, "scatta Ritorno, una volta", _fired.size() == 1 and _fired[0] == horde._reactions[horde.type_chart.reactions.find(rewind)], str(_fired.size()))
		_check(tag, "%s, usata %s s fa, torna in ricarica dall'inizio (%s s)" % [_techniques[recent].display_name, _num(rewind.rewind_seconds * 0.5), _num(_techniques[recent].cooldown)], _near(squad._cooldown_left[recent], _techniques[recent].cooldown), _num(squad._cooldown_left[recent]))
		_check(tag, "%s, usata %s s fa (prima del Ritorno), resta com'era; quella pronta resta pronta" % [_techniques[older].display_name, _num(rewind.rewind_seconds + 1.0)], _near(squad._cooldown_left[older], older_left) and is_zero_approx(squad._cooldown_left[ready]), "%s / %s" % [_num(squad._cooldown_left[older]), _num(squad._cooldown_left[ready])])
	# Un'altra reazione della Corruzione non tocca le ricariche.
	_kill_all()
	await _wait(0.1)
	var spot: Vector2 = origin + Vector2(0.0, -4.0)
	_place(PackedVector2Array([spot]))
	_hit(spot, other_reaction.element_b, false)
	var before: float = _techniques[recent].cooldown - 0.5
	squad._cooldown_left[recent] = before
	_fired.clear()
	_hit(spot, corruption, true)
	_check(group, "%s non tocca le ricariche" % other_reaction.display_name, _fired.size() == 1 and _near(squad._cooldown_left[recent], before), _num(squad._cooldown_left[recent]))
	_kill_all()
	await _wait(0.2)


# --- Aiuti -------------------------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _reaction(display_name: String) -> ReactionData:
	for reaction: ReactionData in type_chart.reactions:
		if reaction.display_name == display_name:
			return reaction
	push_error("Reazione %s non trovata." % display_name)
	return null


# Un colpo senza danno su un nemico solo: un attacco base (solo il segno) o
# il colpo di lancio di una tecnica (fa reagire), di un mostro della squadra.
func _hit(point: Vector2, element: TypeData, technique: bool) -> void:
	var attack: AttackInfo = AttackInfo.new(0.0, element, false)
	attack.single_target = true
	attack.can_react = technique
	attack.source = TASSO
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, point, point, 0.05, attack)


# Lascia partire un solo graffio del tasso: risponde [frame, centro] (vuoto se non parte).
func _one_claw() -> Array:
	var from: int = _claws.size()
	_frozen[TASSO] = false
	squad._attack_timer[TASSO] = 0.0
	var waited: float = 0.0
	while _claws.size() == from and waited < 2.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	_frozen[TASSO] = true
	squad._attack_timer[TASSO] = INF
	squad._hits_left[TASSO] = 0
	await get_tree().process_frame
	return _claws[from] if _claws.size() > from else []


func _place(points: PackedVector2Array, kind: int = PLAIN_KIND) -> void:
	var first: int = horde._count
	horde.spawn(points.size(), kind)
	for k: int in points.size():
		var i: int = first + k
		horde._pos[i] = points[k]
		horde._knock[i] = Vector2.ZERO
		horde._pin_left[i] = INF


func _corrupt(point: Vector2) -> void:
	var taint: AttackInfo = AttackInfo.new(0.0, null, false)
	taint.leaves_mark = false
	taint.single_target = true
	taint.corrupt_seconds = 1000.0
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, point, point, 0.05, taint)


func _mark_of(point: Vector2) -> int:
	for k: int in horde._count:
		if horde._hp[k] > 0.0 and horde._pos[k].distance_to(point) < SAME_POINT:
			return horde._mark[k]
	return -1


func _kill_all() -> void:
	var at: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 1000.0, kill)


func _num(value: float) -> String:
	return str(snappedf(value, 0.01))


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= TOLERANCE * maxf(absf(expected), 1.0)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _report() -> void:
	var title: String = "Corruzione nella squadra"
	if _failures.is_empty():
		print("%s: tutto come previsto (%d controlli)." % [title, _checks])
		_label.text = "%s: tutto come previsto (%d controlli)." % [title, _checks]
	else:
		print("%s: qualcosa non va (%d controlli su %d):" % [title, _failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
		_label.text = "%s: %d controlli non vanno (vedi Output)" % [title, _failures.size()]
	if _quit_at_end:
		get_tree().quit()
