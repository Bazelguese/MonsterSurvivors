class_name DeerTest
extends NewLineTest
## Il cervo nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il quarto gruppo, e
## firme.md): il Ciuffo di muschio, le punte, Velvet Rub, Shedding Bolt, Hoist, le tre passive e come evolve.
## Scena: scenes/tests/test_deer.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, ciuffo, punte, velluto, fulmine, regalo, capobanda, fischio, hoist, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "ciuffo", "punte", "velluto", "fulmine", "regalo", "capobanda", "fischio", "hoist", "mira", "cresce"]
const MY_COUNT: int = 44
const RUB: String = "signatures/velvet_rub"
const BOLT: String = "signatures/shedding_bolt"
const HOIST: String = "body/hoist"

var _links: PackedVector2Array = PackedVector2Array()
var _deeds: Dictionary[StringName, int] = {}


func _file_name() -> String:
	return "cervo"


func _own_moves() -> PackedStringArray:
	return [RUB, BOLT, HOIST]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _calm() -> void:
	if not _squad.deed_done.is_connected(_note):
		_squad.deed_done.connect(_note)
		_horde.deed_done.connect(_note)
	_hold(0.0)
	_squad._held[SELF] = 0
	_squad._surface_left[SELF] = 0.0
	_squad._antlers.clear()
	await _frames(30)
	_deeds.clear()


func _note(deed: StringName, count: int, _monster: int) -> void:
	_deeds[deed] = _deeds.get(deed, 0) + count


func _done(deed: StringName) -> int:
	return _deeds.get(deed, 0)


func _power() -> float:
	return _squad._stat_multiplier(SELF, MonsterData.Stat.POWER)


# --- Il Ciuffo di muschio e le punte ---

func _test_ciuffo() -> void:
	await _calm()
	var i: int = _place(_at(SELF) + Vector2(4.0, 0.0))
	await _base()
	await _until(func() -> bool: return _horde._hp[i] < LIFE, 90)
	_check(_horde._hp[i] < LIFE and _marked_by(i, "nature"), "il ciuffo prende il più vicino e lascia il segno di Natura", _horde._hp[i])
	await _photo("ciuffo")
	await _clear()


func _test_punte() -> void:
	for stage: int in 3:
		_squad.set_stage(SELF, stage)
		await _calm()
		_hold(99.0)
		_check(absf(_held() - [3.0, 5.0, 8.0][stage]) < 0.01, "stadio %d: al massimo %d punte" % [stage + 1, [3, 5, 8][stage]], _held())
	await _frames(20)
	_check(_squad._signs != null and _squad._signs.shown() == 8, "otto luci sulle corna", _squad._signs.shown() if _squad._signs != null else -1)
	await _photo("punte")
	_hold(0.0)
	await _frames(60 * 6 + 5)
	_check(absf(_held() - 1.0) < 0.05, "ne spunta una ogni sei secondi", _held())
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Corna 1") and _wheel.tab_line(SELF).contains("corna"), "si legge nella scheda e nella lista del Focus", [_game.get_node("Hud").shown_gauge(SELF), _wheel.tab_line(SELF)])
	_squad.set_stage(SELF, 0)
	await _calm()


# --- Velvet Rub ---

func _test_velluto() -> void:
	_squad.set_stage(SELF, 2)
	for held: int in [0, 5] as Array[int]:
		await _calm()
		await _ready_again(SELF)
		_hold(held)
		var from: Vector2 = _at(SELF)
		var inside: int = _place(from + Vector2(1.5, 0.0))
		var edge: int = _place(from + Vector2(0.0, _live(SELF, RUB).radius + 1.0))
		await _launch(SELF, RUB, from, from)
		await _frames(6)
		await _photo("velluto_%d" % held)
		_check(_horde._status[inside] & Horde.STATUS_WEAKENED != 0 and _horde._hp[inside] == LIFE, "indebolisce chi ha attorno, senza danno", _horde._status[inside])
		_check((_horde._status[edge] & Horde.STATUS_WEAKENED != 0) == (held == 5), "con %d punte la nuvola è %s" % [held, "più larga" if held == 5 else "quella di sempre"], _horde._status[edge])
		_check(absf(_held() - (held + 2.0)) < 0.2, "e dà due punte, senza spenderle", _held())
		await _clear()
	_squad.set_stage(SELF, 0)
	await _calm()


# --- Shedding Bolt ---

func _test_fulmine() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	_hold(8.0)
	var from: Vector2 = _at(SELF)
	var many: Array[int] = []
	for k: int in 9:
		many.append(_place(from + Vector2(3.0 + 1.2 * k, 0.4 * (k % 2))))
	await _launch(SELF, BOLT, _horde._pos[many[0]], _horde._pos[many[0]])
	await _frames(4)
	await _photo("fulmine")
	var hit: int = many.filter(func(i: int) -> bool: return _horde._hp[i] < LIFE).size()
	_check(hit == 9, "otto punte: il primo e altri otto", hit)
	_check(many.all(func(i: int) -> bool: return _horde._status[i] & Horde.STATUS_CHARGED != 0 or _horde._hp[i] <= 0.0), "tutti restano carichi")
	_check(_held() < 0.2 and _done(&"GAUGE_SPENT") == 8 and _done(&"LONG_BOLT") == 1, "spende tutte le punte", [_held(), _deeds])
	await _clear()
	# Tre nemici soli: il fulmine torna indietro, e dalla seconda volta fa metà.
	await _calm()
	await _ready_again(SELF)
	_hold(4.0)
	var few: Array[int] = []
	for k: int in 3:
		few.append(_place(from + Vector2(3.0 + 1.5 * k, 0.0)))
	_links = PackedVector2Array()
	_horde.chain_struck.connect(func(points: PackedVector2Array, _type: TypeData) -> void: _links = points, CONNECT_ONE_SHOT)
	await _launch(SELF, BOLT, _horde._pos[few[0]], _horde._pos[few[0]])
	await _frames(4)
	_check(_links.size() == 8 and few.any(func(i: int) -> bool: return _links[7].distance_to(_horde._pos[i]) < 0.1), "finiti i nemici torna indietro: quattro salti anche con tre nemici", _links.size())
	await _clear()
	# Uno solo: ripassa sempre su di lui.
	await _calm()
	await _ready_again(SELF)
	_hold(4.0)
	var one: int = _place(from + Vector2(3.0, 0.0))
	var blows: Array = []
	var hear: Callable = func(_positions: PackedVector2Array, amounts: PackedFloat32Array, _colors: PackedColorArray, _weak: PackedByteArray) -> void: blows.append_array(Array(amounts))
	_horde.enemies_hit.connect(hear)
	await _launch(SELF, BOLT, _horde._pos[one], _horde._pos[one])
	await _frames(4)
	_horde.enemies_hit.disconnect(hear)
	_check(blows.size() == 5 and absf(blows[1] / blows[0] - 0.5) < 0.01 and absf(blows[4] / blows[0] - 0.5) < 0.01, "su uno solo ripassa quattro volte, ognuna a metà", blows)
	await _clear()
	await _calm()
	_check(_squad._gauges.refusal(SELF, _live(SELF, BOLT), 0.0) != "", "senza punte non parte", _squad._gauges.refusal(SELF, _live(SELF, BOLT), 0.0))
	_squad.set_stage(SELF, 0)
	await _calm()


# --- Le passive ---

func _test_regalo() -> void:
	_squad.set_stage(SELF, 2)
	for on: bool in [true, false]:
		_give(SELF, "corna_in_regalo" if on else "")
		await _calm()
		await _ready_again(SELF)
		_hold(8.0)
		var from: Vector2 = _at(SELF)
		await _launch(SELF, BOLT, from + Vector2(9.0, 0.0), from + Vector2(9.0, 0.0))
		await _frames(20)
		_check((_squad._antlers.fallen.size() == 1) == on, "le corna restano a terra" if on else "senza la passiva no", _squad._antlers.fallen.size())
		if on:
			await _photo("corna_a_terra")
			_squad._offsets[FERRET_HERE] = from - _squad._tamer_pos
			_squad._world_positions[FERRET_HERE] = from
			var crowd: Array[int] = []
			for k: int in 6:
				crowd.append(_place(from + Vector2(2.0 + 1.2 * k, 0.0)))
			await _ready_again(FERRET_HERE)
			await _launch(FERRET_HERE, HIT, from, from + Vector2(2.0, 0.0))
			await _frames(6)
			var charged: int = crowd.filter(func(i: int) -> bool: return _horde._status[i] & Horde.STATUS_CHARGED != 0).size()
			_check(charged == 4 and _squad._antlers.fallen.is_empty(), "il compagno che lancia da lì fa un fulmine ogni due punte, e le mangia", [charged, _squad._antlers.fallen.size()])
			await _photo("corna_mangiate")
			await _clear()
			await _calm()
			await _ready_again(SELF)
			_hold(8.0)
			await _launch(SELF, BOLT, from + Vector2(9.0, 0.0), from + Vector2(9.0, 0.0))
			await _frames(60 * 8 + 20)
			_check(_squad._antlers.fallen.is_empty(), "dopo otto secondi si perdono", _squad._antlers.fallen.size())
		await _clear()
	_give(SELF, "")
	_squad.set_stage(SELF, 0)
	await _calm()


func _test_capobanda() -> void:
	var all_out: AllOutSystem = _game.get_node("AllOutSystem")
	for on: bool in [true, false]:
		_give(SELF, "capobanda" if on else "")
		await _calm()
		var i: int = _place(_at(SELF) + Vector2(2.0, 0.0))
		all_out._hit()
		await _frames(3)
		_check((_horde._status[i] & Horde.STATUS_WEAKENED != 0) == on and _horde._hp[i] < LIFE, "l'All-Out indebolisce tutti" if on else "senza la passiva no", _horde._status[i])
		await _photo("capobanda_%s" % on)
		await _clear()
	await _calm()


func _test_fischio() -> void:
	_give(SELF, "fischio_d_inizio")
	await _calm()
	await _ready_again(SELF)
	_squad._inborn.open_burst()
	var from: Vector2 = _at(SELF)
	var i: int = _place(from + Vector2(2.5, 0.0))
	var other: int = _place(from + Vector2(2.5, 1.5))
	_horde._set_hitter(SELF, null)
	_horde._topple(i)
	await _frames(6)
	var first: float = LIFE - _horde._hp[i]
	_check(first > 0.0 and _horde._mark[i] != 0, "chi cade per mano sua prende un attacco base da ogni compagno", first)
	await _photo("fischio")
	_horde._set_hitter(SELF, null)
	_horde._topple(other)
	await _frames(6)
	_check(_horde._hp[other] == LIFE, "una volta sola per raffica", _horde._hp[other])
	_give(SELF, "")
	await _clear()
	await _calm()


# --- Hoist ---

func _test_hoist() -> void:
	_squad.set_stage(SELF, 1)
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var spot: Vector2 = from + Vector2(3.0, 0.0)
	var i: int = _place(spot)
	var to: Vector2 = spot + Vector2(0.0, 7.0)
	await _launch(SELF, HOIST, spot, to)
	await _frames(12)
	await _photo("hoist_volo")
	_check(_horde.lift_of(i) > 0.4 and _horde._pos[i].distance_to(spot) > 0.5, "lo solleva e lo porta via", [_horde.lift_of(i), _horde._pos[i]])
	await _frames(60)
	_check(_horde._pos[i].distance_to(to) < 0.6 and _horde._hp[i] == LIFE and _horde._state[i] == Horde.STATE_NORMAL, "cade dove si voleva, in piedi e senza danno", [_horde._pos[i].distance_to(to), _horde._hp[i], _horde._state[i]])
	await _clear()
	await _ready_again(SELF)
	var big: int = _elite(spot)
	var small: int = _place(spot + Vector2(0.8, 0.0))
	await _launch(SELF, HOIST, spot, to)
	await _frames(80)
	_check(absf(_horde._pos[big].distance_to(spot) - 3.5) < 0.6 and _horde._pos[small].distance_to(spot) < 2.0, "sceglie il più grosso; un élite vola la metà", [_horde._pos[big].distance_to(spot), _horde._pos[small].distance_to(spot)])
	_check(_horde._stagger[big] == 2 or _horde._state[big] == Horde.STATE_DOWNED, "e fa due passi verso la caduta", _horde._stagger[big])
	await _photo("hoist_elite")
	await _clear()
	_squad.set_stage(SELF, 0)
	await _calm()


# --- La mira ---

func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	_hold(6.0)
	await _frames(4)
	await _open_focus()
	var at: Vector2 = _at(SELF) + Vector2(3.0, 0.0)
	_place(at)
	_place(at + Vector2(0.6, 0.6))
	await _aim_at(SELF, HOIST, at)
	await _frames(10)
	_check(_horde._aim_picked.size() == 1, "si accende solo chi volerà, non tutto il cerchio", _horde._aim_picked)
	_check(_says("Primo clic") and not _aim.is_on_second(), "Hoist chiede chi lanciare", _aim.card_lines())
	await _photo("mira_hoist_1")
	await _confirm()
	_check(_aim.is_on_second() and _says("Secondo clic") and _aim._chosen != -1, "poi dove lanciarlo", _aim.card_lines())
	await _photo("mira_hoist_2")
	await _confirm()
	_check(_squad._queue_slots.size() == 1 and _squad._queue_a[0].distance_to(at) < 2.0 and _squad._queue_b[0].distance_to(_squad._queue_a[0]) > 0.5, "e va in coda coi due punti", [_squad._queue_a, _squad._queue_b, at])
	_time._set_focus_active(false)
	await _frames(240)
	_squad.set_stage(SELF, 0)
	await _clear()
	await _calm()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _calm()
	var before: int = evolution._progress[SELF]
	_hold(2.9)
	_squad._gauges.rise(SELF, 1.0)
	await _frames(3)
	_check(evolution._progress[SELF] == before + 1, "ogni volta che le corna sono piene conta per Cervolto", evolution._progress[SELF])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	await _calm()
	await _ready_again(SELF)
	_hold(5.0)
	before = evolution._progress[SELF]
	var from: Vector2 = _at(SELF)
	var first: Vector2 = from + Vector2(3.0, 0.0)
	for k: int in 4:
		_place(first + Vector2(1.2 * k, 0.0))
	await _launch(SELF, BOLT, first, first)
	await _frames(20)
	_check(evolution._progress[SELF] == before + 6, "poi contano i nemici toccati dal fulmine", [before, evolution._progress[SELF]])
	evolution._stage[SELF] = 0
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()
	await _calm()
