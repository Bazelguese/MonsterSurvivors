class_name SharkTest
extends NewLineTest
## Lo squalo nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il secondo gruppo, e
## firme.md): la pressione, la Testata, Pile Driver, Full Throttle, le tre passive e come evolve.
## Scena: scenes/tests/test_shark.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, pressione, testata, maglio, gas, tubo, testardo, incudine, mira o cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const SHARK_GROUPS: PackedStringArray = ["dati", "pressione", "testata", "maglio", "gas", "tubo", "testardo", "incudine", "mira", "cresce"]
const SHARK_EXPECTED: int = 54
const DRIVER: String = "signatures/pile_driver"
const THROTTLE: String = "signatures/full_throttle"
const BITE: String = "body/chomp"
const SWELL: String = "water/rogue_wave"
const RIPPLE: String = "water/ripple"


func _file_name() -> String:
	return "squalo"


func _own_moves() -> PackedStringArray:
	return [DRIVER, THROTTLE, BITE, SWELL]


func _mate_moves() -> PackedStringArray:
	return [HIT, RIPPLE]


func _groups() -> PackedStringArray:
	return SHARK_GROUPS


func _expected() -> int:
	return SHARK_EXPECTED


func _center() -> Vector2:
	return _squad._tamer_pos


# --- La pressione ---

func _test_pressione() -> void:
	_hold(0.0)
	await _frames(330)
	_check(_held() > 0.9 and _held() < 1.3, "da sola sale di uno ogni 5 secondi", _held())
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Pressione ") and _wheel.tab_line(SELF).contains("pressione"), "si legge nella scheda e nella lista del Focus", [_game.get_node("Hud").shown_gauge(SELF), _wheel.tab_line(SELF)])
	await _ready_again(SELF)
	_hold(1.0)
	var i: int = _place(_at(SELF) + Vector2(2.0, 0.0))
	await _launch(SELF, SWELL, _at(SELF), _horde._pos[i])
	await _frames(3)
	_check(_held() > 2.9 and _held() < 3.2, "ogni sua mossa d'Acqua ne dà due", _held())
	await _photo("pressione")
	await _clear()
	# Il Metallo ne spende metà, e fa più danno.
	var drops: PackedFloat32Array = []
	for held: float in [0.0, 4.0] as Array[float]:
		await _ready_again(SELF)
		_hold(held)
		var prey: int = _place(_at(SELF) + Vector2(1.2, 0.0))
		await _launch(SELF, BITE, _at(SELF), _horde._pos[prey])
		await _until(func() -> bool: return _horde._hp[prey] < LIFE, 90)
		drops.append(LIFE - _horde._hp[prey])
		if held == 4.0:
			_check(absf(_held() - 2.0) < 0.2, "una mossa di Metallo ne spende metà", _held())
		await _clear()
	_check(absf(drops[1] / drops[0] - 1.3) < 0.04, "e fa il 15% in più per ognuna spesa", drops)
	_hold(0.0)


# --- La testata ---

func _test_testata() -> void:
	_hold(4.0)
	var from: Vector2 = _at(SELF)
	var near: int = _place(from + Vector2(1.6, 0.0))
	var far: int = _place(from + Vector2(-2.4, 1.0))
	await _base()
	await _photo("testata")
	_check(_horde._hp[near] < LIFE and _horde._hp[far] == LIFE and _marked_by(near, "metal"), "sul più vicino, e lascia il segno del Metallo", [_horde._hp[near], _horde._hp[far]])
	_check(_held() >= 4.0, "non spende pressione", _held())
	await _clear()


# --- Pile Driver ---

func _test_maglio() -> void:
	var drops: PackedFloat32Array = []
	for held: float in [0.0, 5.0] as Array[float]:
		_hold(held)
		await _ready_again(SELF)
		var from: Vector2 = _at(SELF)
		var spot: Vector2 = _center() + (from - _center()).normalized() * -3.0
		var under: int = _place(spot)
		var beside: int = _place(spot + Vector2(2.7, 0.0))
		var before: Vector2 = _horde._pos[under]
		await _launch(SELF, DRIVER, spot, spot)
		await _until(func() -> bool: return _horde._hp[under] < LIFE, 90)
		await _frames(5)
		await _photo("maglio_%d" % held)
		drops.append(LIFE - _horde._hp[under])
		_check(_horde._status[under] & Horde.STATUS_ARMOR_BROKEN != 0, "piomba lì e rompe l'armatura")
		_check((_horde._hp[beside] < LIFE) == (held == 5.0), "a pressione piena arriva più largo" if held == 5.0 else "senza pressione è piccolo", _horde._hp[beside])
		_check(_horde._pos[under].distance_to(before) < 0.6, "non spinge nessuno", _horde._pos[under].distance_to(before))
		_check(_held() < 0.3, "e la pressione è a zero", _held())
		await _frames(40)
		await _clear()
	_check(absf(drops[1] / drops[0] - 2.25) < 0.08, "a pressione piena fa due volte e un quarto il danno", drops)


# --- Full Throttle ---

func _test_gas() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(20)
	_hold(5.0)
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	# Alle spalle ha il domatore: la mira manda i getti di lì (LaunchForecast.behind).
	var ahead: Vector2 = -LaunchForecast.behind(from, _center(), from + Vector2(3.0, 0.0))
	var front: int = _place(from + ahead * 3.0)
	var back: int = _place(from - ahead * 3.0)
	await _launch(SELF, THROTTLE, from, from - ahead * 4.5)
	await _frames(6)
	await _photo("gas")
	_check(_held() > 9.5 and _squad._gauges.maximum(SELF) == 10.0, "la pressione sale oltre il massimo, fino a dieci", [_held(), _squad._gauges.maximum(SELF)])
	_check(_horde._status[back] & Horde.STATUS_SLOW != 0 and _horde._status[front] & Horde.STATUS_SLOW == 0, "i getti rallentano chi sta dietro, non chi sta davanti")
	_check(_horde._hp[back] == LIFE and _horde._hp[front] == LIFE, "e non fanno danno", [_horde._hp[back], _horde._hp[front]])
	# La prossima di Metallo, qualunque sia, la spende tutta.
	_horde._pos[front] = _at(SELF) + Vector2(1.2, 0.0)
	await _launch(SELF, BITE, _at(SELF), _horde._pos[front])
	await _until(func() -> bool: return _horde._hp[front] < LIFE, 90)
	_check(_held() < 0.3 and _squad._gauges.maximum(SELF) == 5.0, "la prossima mossa di Metallo la spende tutta, e il massimo torna cinque", [_held(), _squad._gauges.maximum(SELF)])
	await _frames(20)
	await _clear()
	# Pile Driver a dieci: tre volte e mezza.
	var drops: PackedFloat32Array = []
	for over: bool in [false, true]:
		await _ready_again(SELF)
		_hold(5.0 if over else 0.0)
		var spot: Vector2 = _center() + Vector2(0.0, 2.0)
		var under: int = _place(spot)
		if over:
			await _launch(SELF, THROTTLE, _at(SELF), _at(SELF) - ahead * 4.5)
			await _frames(6)
		await _launch(SELF, DRIVER, spot, spot)
		await _until(func() -> bool: return _horde._hp[under] < LIFE, 90)
		drops.append(LIFE - _horde._hp[under])
		if over:
			await _frames(4)
			await _photo("maglio_10")
		await _frames(40)
		await _clear()
	_check(absf(drops[1] / drops[0] - 3.5) < 0.12, "Pile Driver a dieci fa tre volte e mezza il danno", drops)
	# Se non la usa in tempo, quella in più si perde.
	await _ready_again(SELF)
	_hold(5.0)
	await _launch(SELF, THROTTLE, _at(SELF), _at(SELF) - ahead * 4.5)
	await _frames(520)
	_check(_held() == 5.0 and _squad._gauges.maximum(SELF) == 5.0, "dopo 8 secondi quella in più si perde", [_held(), _squad._gauges.maximum(SELF)])
	_squad.set_stage(SELF, 0)
	await _frames(20)
	await _clear()


# --- Le passive ---

func _test_tubo() -> void:
	for on: bool in [false, true]:
		_give(SELF, "stesso_tubo" if on else "")
		_hold(1.0)
		await _ready_again(JELLY_HERE)
		var i: int = _place(_at(JELLY_HERE) + Vector2(1.5, 0.0))
		await _launch(JELLY_HERE, RIPPLE, _horde._pos[i], _horde._pos[i])
		await _frames(4)
		_check((_held() > 1.9) == on, "la mossa d'Acqua della medusa gli dà una pressione" if on else "senza la passiva no", _held())
		await _clear()


func _test_testardo() -> void:
	var water: TypeData = load("res://data/types/water.tres")
	for on: bool in [false, true]:
		_give(SELF, "testardo" if on else "")
		var i: int = _place(_at(SELF) + Vector2(1.5, 0.0))
		_resist(i, water)
		var drops: PackedFloat32Array = []
		for k: int in 3:
			await _ready_again(SELF)
			_hold(0.0)
			var before: float = _horde._hp[i]
			_horde._pos[i] = _at(SELF) + Vector2(1.5, 0.0)
			await _launch(SELF, SWELL, _at(SELF), _horde._pos[i])
			await _until(func() -> bool: return _horde._hp[i] < before, 90)
			drops.append(before - _horde._hp[i])
			await _frames(30)
		_check((drops[1] > drops[0] * 1.3) == on and absf(drops[2] - drops[1]) < 0.02, "la seconda mossa gli toglie la resistenza, e resta tolta" if on else "senza la passiva resiste sempre", drops)
		if on:
			var last: float = _horde._hp[i]
			await _ready_again(JELLY_HERE)
			var near: int = i
			_horde._pos[near] = _at(JELLY_HERE) + Vector2(1.0, 0.0)
			await _launch(JELLY_HERE, RIPPLE, _horde._pos[near], _horde._pos[near])
			await _frames(20)
			_check(_horde._notes.stripped[near] & _horde._type_bit[water] != 0, "e vale per tutta la squadra", last - _horde._hp[near])
		await _clear()


# Un nemico che resiste a un elemento: il primo della lista che ce l'ha.
func _resist(i: int, element: TypeData) -> void:
	for kind: EnemyData in _horde.enemy_types:
		if kind.monster != null and not kind.elite and _horde.type_chart.is_resisted(element, kind.monster.elements()):
			_horde._type[i] = _horde.enemy_types.find(kind)
			return


func _test_incudine() -> void:
	for on: bool in [false, true]:
		_give(SELF, "sull_incudine" if on else "")
		for held: float in [5.0, 3.0] as Array[float]:
			await _ready_again(SELF)
			_hold(held)
			var stuck: int = _place(_at(SELF) + Vector2(1.2, 0.0))
			_horde._pin_left[stuck] = 6.0
			await _launch(SELF, BITE, _at(SELF), _horde._pos[stuck])
			await _until(func() -> bool: return _horde._hp[stuck] < LIFE, 90)
			await _frames(3)
			var down: bool = _horde._state[stuck] == Horde.STATE_DOWNED
			_check(down == (on and held == 5.0), "a pressione piena manda a terra chi è inchiodato" if on and held == 5.0 else ("a pressione tre no" if on else "senza la passiva no"), held)
			if down:
				await _photo("incudine")
			await _clear()


# --- La mira ---

func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(20)
	_give(SELF, "sull_incudine")
	await _ready_again(SELF)
	_hold(5.0)
	await _open_focus()
	var spot: Vector2 = _center() + Vector2(3.0, 1.0)
	for k: int in 4:
		_place(spot + Vector2(0.7 * k - 1.0, 0.3 * k))
	await _aim_at(SELF, DRIVER, spot)
	await _frames(4)
	_check(_says("Adesso") and _aim.drawn_move(_aim._chosen).radius > _live(SELF, DRIVER).radius * 1.4, "Pile Driver mostra quanto è largo e quanto farebbe adesso", [_aim.card_lines(), _aim.drawn_move(_aim._chosen).radius])
	_check(_says("trattenuto"), "e con Sull'incudine dice che manda a terra chi è trattenuto", _aim.card_lines())
	await _photo("mira_maglio")
	await _aim_at(SELF, BITE, spot)
	await _frames(4)
	_check(_says("Adesso"), "anche Chomp, che ne spende metà, dice quanto farebbe", _aim.card_lines())
	await _aim_at(SELF, THROTTLE, _at(SELF) + Vector2(4.0, 0.0))
	await _frames(4)
	await _photo("mira_gas")
	_check(_aim.card_lines().size() > 1, "Full Throttle ha la sua carta", _aim.card_lines())
	# In coda dopo Full Throttle, Pile Driver conta già la pressione che avrà.
	await _confirm()
	await _aim_at(SELF, DRIVER, spot)
	await _frames(4)
	_check(_says("(x3.5)"), "dopo Full Throttle in coda, Pile Driver si mira già a pressione dieci", _aim.card_lines())
	await _photo("mira_dieci")
	_time._set_focus_active(false)
	await _frames(240)
	_give(SELF, "")
	_squad.set_stage(SELF, 0)
	_hold(0.0)
	await _clear()


# --- Come evolve e come impara ---

func _test_cresce() -> void:
	var evolution: EvolutionSystem = _game.get_node("EvolutionSystem")
	var moves: MovesSystem = _game.get_node("MovesSystem")
	evolution.process_mode = Node.PROCESS_MODE_INHERIT
	_hold(0.0)
	await _ready_again(SELF)
	var spot: Vector2 = _center() + Vector2(3.0, 0.0)
	for k: int in 3:
		_place(spot + Vector2(0.4 * k - 0.4, 0.0))
	var before: int = evolution._progress[SELF]
	await _launch(SELF, DRIVER, spot, spot)
	await _frames(60)
	_check(evolution._progress[SELF] == before + 3, "ogni armatura rotta conta per diventare Turbomaglio", [before, evolution._progress[SELF]])
	await _clear()
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	await _frames(20)
	before = evolution._progress[SELF]
	for held: float in [3.0, 5.0] as Array[float]:
		await _ready_again(SELF)
		_hold(held)
		await _launch(SELF, DRIVER, spot, spot)
		await _frames(60)
	_check(evolution._progress[SELF] == before + 1, "poi contano i Pile Driver a pressione piena", [before, evolution._progress[SELF]])
	evolution._stage[SELF] = 0
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	# Gli obiettivi.
	var broken: int = moves.goal_count(SELF, MoveEntry.Goal.KILLS_ARMOR_BROKEN)
	var i: int = _place(spot)
	_horde._status[i] |= Horde.STATUS_ARMOR_BROKEN
	_horde._hp[i] = 0.5
	var blow: AttackInfo = AttackInfo.new(5.0, null, false)
	blow.source = SELF
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, spot, spot, 0.5, blow)
	await _frames(4)
	_check(moves.goal_count(SELF, MoveEntry.Goal.KILLS_ARMOR_BROKEN) == broken + 1, "chi cade con l'armatura rotta conta per Coup de Grâce", [broken, moves.goal_count(SELF, MoveEntry.Goal.KILLS_ARMOR_BROKEN)])
	await _ready_again(SELF)
	_hold(5.0)
	for k: int in 7:
		_place(spot + Vector2.from_angle(k) * 0.8)
	await _launch(SELF, DRIVER, spot, spot)
	await _frames(60)
	_check(moves.goal_count(SELF, MoveEntry.Goal.STRUCK_AT_ONCE) == 7, "e per Railshot vale il gruppo più grosso preso in un colpo", moves.goal_count(SELF, MoveEntry.Goal.STRUCK_AT_ONCE))
	await _clear()
	for stage: int in [1, 2]:
		_squad.set_stage(SELF, stage)
		await _frames(30)
		await _photo("stadio_%d" % (stage + 1))
		_check(_squad._stage[SELF] == stage, "diventa %s" % _line.name_at(stage), _squad._stage[SELF])
	_hold(0.0)
	await _clear()
