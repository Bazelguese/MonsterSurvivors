extends Node
## Le regole di chi parte con un mostro solo (docs/superpowers/plans/2026-12-27-collezione-q1-partire-da-soli.md,
## passo 1): i posti vengono dalla classe, e finché il mostro è uno in tutto, a terra non si perde.
## scenes/tests/test_solo_rules.tscn; con -- --quit-at-end si chiude da sola.

const RESERVE: ReserveConfig = preload("res://data/config/zones_reserve.tres")
const HEALTH: MonsterHealthConfig = preload("res://data/config/monster_health.tres")
const ROSTER: RosterData = preload("res://data/config/roster.tres")
const FIRE: TypeData = preload("res://data/types/fire.tres")
const HUNTER: ClassData = preload("res://data/classes/cacciatore.tres")
const SPECIALIST: ClassData = preload("res://data/classes/specialista.tres")
const STRATEGIST: ClassData = preload("res://data/classes/stratega.tres")
const BIG_HIT: float = 100000.0
const LIFE: float = 100.0

var _checks: int = 0
var _failures: int = 0
var _places: Array = []
var _free: int = -1
var _ends: int = 0
var _last: Dictionary = {}


func _ready() -> void:
	_check_places()
	_check_recruits()
	_check_lone()
	_check_company()
	_check_told()
	print("PARTIRE DA SOLI, REGOLE: %d controlli, %d sbagliati" % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(1 if _failures > 0 else 0)


func _new_reserve(tamer_class: ClassData, from_class: bool, count: int = 1) -> ReserveSystem:
	var reserve: ReserveSystem = ReserveSystem.new()
	reserve.config = RESERVE
	reserve.places_from_class = from_class
	add_child(reserve)
	reserve.places_changed.connect(func(field: int, bench: int, _f: bool, _r: bool) -> void: _places = [field, bench])
	reserve.room_changed.connect(func(free: int, _next: int) -> void: _free = free)
	reserve.on_class_chosen(tamer_class)
	reserve.on_squad_chosen(ROSTER.monsters.slice(0, count))
	return reserve


func _check_places() -> void:
	for row: Array in [[HUNTER, 2, 2], [SPECIALIST, 3, 2], [STRATEGIST, 4, 1]]:
		var reserve: ReserveSystem = _new_reserve(row[0], true)
		var called: String = (row[0] as ClassData).display_name
		_check(_places == [row[1], row[2]], "%s, da solo: %d posti in campo e %d in riserva" % [called, row[1], row[2]], str(_places))
		_check(_free == row[1] - 1 + row[2], "%s: gli altri sono liberi" % called, str(_free))
		_check(reserve.field() == PackedInt32Array([0]), "%s: in campo c'è solo il primo" % called)
		reserve.queue_free()
	var before: ReserveSystem = _new_reserve(STRATEGIST, false)
	_check(_places == [1, 1], "senza la regola i posti sono i mostri scelti, come sempre", str(_places))
	before.queue_free()
	var full: ReserveSystem = _new_reserve(HUNTER, true, 2)
	_check(_places == [2, 2] and full.field().size() == 2, "con la squadra intera non cambia niente", str(_places))
	full.queue_free()


func _check_recruits() -> void:
	var reserve: ReserveSystem = _new_reserve(STRATEGIST, true)
	reserve.on_monster_replaced(1, ROSTER.monsters[1], 1, null)
	_check(reserve.field() == PackedInt32Array([0, 1]) and reserve.reserve().is_empty(), "il primo patto va in campo", str(reserve.field()))
	for k: int in [2, 3, 4]:
		reserve.on_monster_replaced(k, ROSTER.monsters[k], 1, null)
	_check(reserve.field() == PackedInt32Array([0, 1, 2, 3]) and reserve.reserve() == PackedInt32Array([4]), "pieno il campo, si va in riserva", "%s %s" % [reserve.field(), reserve.reserve()])
	_check(_free == 0, "e non c'è più posto", str(_free))
	reserve.queue_free()


func _new_health(gets_up: bool, count: int) -> MonsterHealth:
	var health: MonsterHealth = MonsterHealth.new()
	health.config = HEALTH
	health.lone_gets_up = gets_up
	add_child(health)
	health.set_process(false)
	_ends = 0
	health.all_knocked_out.connect(func() -> void: _ends += 1)
	for k: int in count:
		_arrive(health, k)
	health.on_tamer_position_changed(Vector3(100.0, 0.0, 100.0))
	return health


func _arrive(health: MonsterHealth, monster: int) -> void:
	health.on_vitals_changed(monster, LIFE, 0.0, 0.0, ROSTER.monsters[monster].elements())


func _fell(health: MonsterHealth, monster: int) -> void:
	health.on_monster_struck(monster, BIG_HIT, FIRE, true)


func _check_lone() -> void:
	var health: MonsterHealth = _new_health(true, 1)
	_fell(health, 0)
	_check(health.is_down(0) and _ends == 0, "da solo, a terra: la partita non è finita")
	for n: int in 101:
		health.advance(0.1)
	_check(not health.is_down(0) and is_equal_approx(health.life_of(0), LIFE * HEALTH.revive_life_share), "e si rialza come sempre", str(health.life_of(0)))
	_fell(health, 0)
	health.on_field_changed(PackedInt32Array([0]), PackedInt32Array())
	_check(_ends == 0, "vale ogni volta")
	health.queue_free()
	health = _new_health(false, 1)
	_fell(health, 0)
	_check(_ends == 1, "senza la regola, a terra l'ultimo è finita")
	health.queue_free()


func _check_company() -> void:
	var health: MonsterHealth = _new_health(true, 2)
	_fell(health, 0)
	_check(_ends == 0, "in due: ne cade uno, si continua")
	_fell(health, 1)
	_check(_ends == 1, "in due: cadono tutti e due, è finita")
	health.queue_free()
	health = _new_health(true, 1)
	_fell(health, 0)
	_arrive(health, 1)
	health.on_field_changed(PackedInt32Array([0, 1]), PackedInt32Array())
	_check(_ends == 0, "il secondo arriva col primo a terra: si continua")
	_fell(health, 1)
	_check(_ends == 1, "e se cade anche lui è finita")
	health.queue_free()
	health = _new_health(true, 2)
	health.on_field_changed(PackedInt32Array([0]), PackedInt32Array([1]))
	_fell(health, 0)
	_check(_ends == 1, "uno in riserva conta: a terra chi è in campo, è finita")
	health.queue_free()


# Chi avvisa davanti alla tana lo sa da qui.
func _check_told() -> void:
	var told: Array[bool] = []
	var health: MonsterHealth = MonsterHealth.new()
	health.config = HEALTH
	add_child(health)
	health.lone_changed.connect(func(alone: bool) -> void: told.append(alone))
	_arrive(health, 0)
	health.on_field_changed(PackedInt32Array([0]), PackedInt32Array())
	_check(told == [true], "con un mostro solo in tutto lo dice, una volta", str(told))
	_arrive(health, 0)
	_fell(health, 0)
	_check(told == [true], "e non lo ripete quando cresce o va a terra", str(told))
	_arrive(health, 1)
	health.on_field_changed(PackedInt32Array([0]), PackedInt32Array([1]))
	_check(told == [true, false], "il secondo in riserva: non si è più soli", str(told))
	health.on_field_changed(PackedInt32Array([0]), PackedInt32Array())
	_check(told == [true, false], "e nemmeno se è via per un passaggio", str(told))
	health.queue_free()


func _check(is_right: bool, what: String, more: String = "") -> void:
	_checks += 1
	if not is_right:
		_failures += 1
	print("%s %s%s" % ["[ok]" if is_right else "[NO]", what, "" if more.is_empty() else " (%s)" % more])
