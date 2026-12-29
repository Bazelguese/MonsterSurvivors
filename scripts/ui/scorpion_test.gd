class_name ScorpionTest
extends NewLineTest
## Lo scorpione nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il terzo gruppo, e
## firme.md): il Colpo di coda, la zavorra e il suo peso, Ballast Drop, Lodestone, i pezzi a terra,
## le tre passive, la mira e come evolve. Scena: scenes/tests/test_scorpion.tscn.
## Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, coda, zavorra, lancio, calamita, trappole, duro, attira, mira, elementi o cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const SCORPION_GROUPS: PackedStringArray = ["dati", "coda", "zavorra", "lancio", "calamita", "trappole", "duro", "attira", "mira", "elementi", "cresce"]
const SCORPION_EXPECTED: int = 62
const DROP: String = "signatures/ballast_drop"
const STONE_PULL: String = "signatures/lodestone"
const PIT: String = "common/buca"
const SHOVE: String = "common/spallata"


func _file_name() -> String:
	return "scorpione"


func _own_moves() -> PackedStringArray:
	return [DROP, STONE_PULL, SHOVE]


func _mate_moves() -> PackedStringArray:
	return [HIT, PIT, SHOVE]


func _groups() -> PackedStringArray:
	return SCORPION_GROUPS


func _expected() -> int:
	return SCORPION_EXPECTED


func _center() -> Vector2:
	return _squad._tamer_pos


func _scraps() -> SquadScraps:
	return _squad._scraps


func _calm() -> void:
	_scraps().clear()
	_hold(0.0)
	_squad._held[SELF] = 0
	_squad._surface_left[SELF] = 0.0
	await _frames(40)


func _power() -> float:
	return _squad._stat_multiplier(SELF, MonsterData.Stat.POWER)


# --- Il Colpo di coda ---

func _test_coda() -> void:
	await _calm()
	var home: Vector2 = _at(SELF)
	var side: Vector2 = (home - _center()).normalized()
	var near: int = _place(home + side * 1.6)
	var beside: int = _place(home + side * 1.6 + side.orthogonal() * 0.7)
	var far: int = _place(home + side * 1.6 + side.orthogonal() * 2.6)
	await _base()
	await _photo("coda")
	_check(_horde._hp[near] < LIFE and _horde._hp[beside] < LIFE and _horde._hp[far] == LIFE, "prende il più vicino a lui e chi gli sta accanto", [_horde._hp[near], _horde._hp[beside], _horde._hp[far]])
	_check(_marked_by(near, "earth") and _horde._status[near] & Horde.STATUS_UNBALANCED == 0, "lascia il segno di Terra, non lo stato", _horde._mark[near])
	await _clear()
	await _calm()


# --- La zavorra ---

func _test_zavorra() -> void:
	await _calm()
	var light: Array = [_squad._base_damage(SELF), _squad._move_speed(SELF)]
	for k: int in 3:
		_kill(_place(_at(SELF) + Vector2(1.5 + 0.8 * k, 0.0)))
		await _frames(2)
	_check(absf(_held() - 1.0) < 0.01, "ogni tre nemici caduti vicino è un pezzo", _held())
	_kill(_place(_at(SELF) + Vector2(9.0, 0.0)))
	await _frames(2)
	_check(absf(_held() - 1.0) < 0.01, "chi cade lontano non conta", _held())
	_check(absf(_squad._base_damage(SELF) / light[0] - 1.04) < 0.001 and absf(_squad._move_speed(SELF) / light[1] - 0.96) < 0.001, "un pezzo: +4% ai suoi attacchi, -4% alla velocità", [_squad._base_damage(SELF) / light[0], _squad._move_speed(SELF) / light[1]])
	_hold(0.0)
	var big: int = _elite(_at(SELF) + Vector2(2.0, 0.0))
	_kill(big)
	await _frames(3)
	_check(absf(_held() - 3.0) < 0.01, "un élite ne vale tre", _held())
	for stage: int in 3:
		_squad.set_stage(SELF, stage)
		await _frames(2)
		_hold(99.0)
		_check(absf(_held() - [4.0, 8.0, 12.0][stage]) < 0.01, "stadio %d: al massimo %d" % [stage + 1, [4, 8, 12][stage]], _held())
	_check(absf(_scraps().weight(SELF) - 1.48) < 0.001 and absf(_scraps().pace(SELF) - 0.52) < 0.001, "a dodici colpisce quasi una volta e mezza, e va a metà", [_scraps().weight(SELF), _scraps().pace(SELF)])
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Zavorra 12") and _wheel.tab_line(SELF).contains("zavorra"), "si legge nella scheda e nella lista del Focus", [_game.get_node("Hud").shown_gauge(SELF), _wheel.tab_line(SELF)])
	await _frames(30)
	await _photo("zavorra_piena")
	_squad.set_stage(SELF, 0)
	await _clear()
	await _calm()


# --- Ballast Drop ---

func _test_lancio() -> void:
	_squad.set_stage(SELF, 2)
	var drops: PackedFloat32Array = []
	for held: int in [0, 6, 12] as Array[int]:
		await _calm()
		await _ready_again(SELF)
		_hold(held)
		var at: Vector2 = _at(SELF) + Vector2(4.0, 0.0)
		var i: int = _place(at)
		var edge: int = _place(at + Vector2(0.0, _live(SELF, DROP).radius + 0.6))
		await _launch(SELF, DROP, at, at)
		await _until(func() -> bool: return _horde._hp[i] < LIFE, 90)
		await _frames(8)
		await _photo("ballast_%d" % held)
		drops.append((LIFE - _horde._hp[i]) / _power())
		_check((_horde._hp[edge] < LIFE) == (held >= 6), "con %d pezzi l'area è %s" % [held, "più larga" if held >= 6 else "piccola"], _horde._hp[edge])
		_check(_held() < 0.01 and _scraps().spots().size() == held, "li butta tutti, e restano a terra", [_held(), _scraps().spots().size()])
		_check(_horde._status[i] & Horde.STATUS_UNBALANCED != 0, "chi prende resta sbilanciato")
		await _clear()
	_check(absf(drops[1] / drops[0] - 1.72) < 0.03 and absf(drops[2] / drops[0] - 2.44) < 0.03, "ogni pezzo aggiunge il 12% di danno", drops)
	_check(_combat._count_things() == 1, "dodici pezzi contano come una cosa sola", _combat._count_things())
	await _frames(60 * 8)
	_check(_scraps().spots().is_empty() and _combat._count_things() == 0, "e dopo otto secondi spariscono", _scraps().spots().size())
	_squad.set_stage(SELF, 0)
	await _calm()


# --- Lodestone ---

func _test_calamita() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var near: int = _place(from + Vector2(3.2, 0.0))
	var wide: int = _place(from + Vector2(0.0, 5.6))
	_horde._pin_left[near] = 0.0
	_horde._pin_left[wide] = 0.0
	_hold(12.0)
	await _launch(SELF, STONE_PULL, from, from)
	await _frames(50)
	await _photo("lodestone")
	_check(_horde._pos[near].distance_to(from) < 2.6 and _horde._pos[wide].distance_to(from) < 5.3, "tira i nemici verso di sé, e con dodici pezzi arriva più lontano", [_horde._pos[near].distance_to(from), _horde._pos[wide].distance_to(from)])
	_check(_horde._hp[near] == LIFE and _horde._status[near] & Horde.STATUS_ARMOR_BROKEN != 0, "senza danno, e con l'armatura rotta", [_horde._hp[near], _horde._status[near]])
	_check(_held() > 11.9 and _at(SELF).distance_to(from) < 0.3, "non spende la zavorra, e resta piantato finché tira", [_held(), _at(SELF).distance_to(from)])
	await _frames(60 * 4)
	_check(_squad._held[SELF] == 0, "poi si muove di nuovo")
	await _clear()
	# I pezzi a terra tornano, e feriscono chi trovano.
	await _calm()
	await _ready_again(SELF)
	_hold(4.0)
	from = _at(SELF)
	var at: Vector2 = from + Vector2(5.5, 0.0)
	await _launch(SELF, DROP, at, at)
	await _frames(20)
	var between: int = _place(from + Vector2(3.0, 0.0))
	_check(_scraps().spots().size() == 4 and _held() < 0.01, "quattro pezzi a terra", _scraps().spots().size())
	await _ready_again(SELF)
	await _launch(SELF, STONE_PULL, from, from)
	await _frames(12)
	await _photo("pezzi_tornano")
	await _until(func() -> bool: return _scraps().spots().is_empty(), 120)
	_check(absf(_held() - 4.0) < 0.01, "Lodestone li richiama, e gli tornano addosso", _held())
	_check(_horde._hp[between] < LIFE, "ferendo chi trovano sulla strada", LIFE - _horde._hp[between])
	await _frames(60 * 4)
	_squad.set_stage(SELF, 0)
	await _clear()
	await _calm()


# --- Le passive ---

func _test_trappole() -> void:
	for on: bool in [false, true]:
		_give(SELF, "attaccaticcio" if on else "")
		await _calm()
		var spot: Vector2 = _at(SELF) + Vector2(0.4, 0.0)
		for mate: int in [FERRET_HERE, JELLY_HERE]:
			await _ready_again(mate)
			await _launch(mate, PIT, spot, spot)
			await _frames(30)
		_check((_combat._traps.size() == 0 and _combat._inborn.carried_count() == 2) == on, "si porta via le trappole su cui passa" if on else "senza la passiva restano lì", [_combat._traps.size(), _combat._inborn.carried_count()])
		_check(_combat._count_things() == 2, "e contano ancora come cose della squadra", _combat._count_things())
		if on:
			await _photo("attaccaticcio")
			var i: int = _place(_at(SELF) + Vector2(1.6, 0.0))
			await _base()
			_check(_combat._inborn.carried_count() == 0 and _horde._status[i] & Horde.STATUS_STUN != 0, "al primo colpo scattano su chi ha preso", [_combat._inborn.carried_count(), _horde._status[i]])
			await _clear()
			await _ready_again(FERRET_HERE)
			spot = _at(SELF)
			await _launch(FERRET_HERE, PIT, spot, spot)
			await _frames(30)
			_give(SELF, "")
			await _frames(5)
			_check(_combat._traps.size() == 1 and _combat._inborn.carried_count() == 0, "se la perde le lascia dov'è", _combat._traps.size())
		await _clear()


func _test_duro() -> void:
	_squad.set_stage(SELF, 1)
	var earth: TypeData = load("res://data/types/earth.tres")
	for case: Array in [[true, 4.0, true], [true, 3.0, false], [false, 8.0, false]]:
		_give(SELF, "duro_a_cadere" if case[0] else "")
		await _calm()
		_hold(case[1])
		await _frames(3)
		_health.on_monster_struck(SELF, 1.0e6, earth, true)
		await _frames(3)
		_check(_health.is_down(SELF) != case[2], "con metà della zavorra non cade" if case[2] else ("con meno di metà cade" if case[0] else "senza la passiva cade"), [case[1], _health.is_down(SELF)])
		if case[2]:
			_check(_held() < 0.01 and _scraps().spots().size() == 4 and absf(_health._life[SELF] / _health._max_life[SELF] - 0.05) < 0.01, "perde tutti i pezzi, e resta con un filo di vita", [_held(), _scraps().spots().size(), _health._life[SELF] / _health._max_life[SELF]])
			await _photo("duro_a_cadere")
			_health.on_monster_struck(SELF, 1.0e6, earth, true)
			await _frames(3)
			_check(_health.is_down(SELF), "il colpo dopo lo butta giù")
		_health._revive(SELF, false)
		_health.on_squad_healed()
		await _frames(20)
	_squad.set_stage(SELF, 0)
	await _calm()


func _test_attira() -> void:
	var ends: Array = []
	for case: Array in [[true, 4.0], [true, 3.0], [false, 4.0]]:
		_give(SELF, "attrazione" if case[0] else "")
		await _calm()
		_hold(case[1])
		await _frames(3)
		await _ready_again(JELLY_HERE)
		# La medusa spinge un nemico di lato, con lo scorpione poco lontano (dove si trova dipende da cosa ha fatto prima).
		_squad._offsets[SELF] = Vector2(0.0, 4.5)
		_squad._world_positions[SELF] = _center() + Vector2(0.0, 4.5)
		await _frames(2)
		var from: Vector2 = _at(JELLY_HERE)
		var way: Vector2 = (from - _at(SELF)).orthogonal().normalized()
		var i: int = _place(from + way * 2.0)
		_horde._pin_left[i] = 0.0
		var start: Vector2 = _horde._pos[i]
		var home: Vector2 = _at(SELF)
		await _launch(JELLY_HERE, SHOVE, from, from + way * 4.0)
		await _frames(50)
		ends.append(_horde._pos[i].distance_to(home) - start.distance_to(home))
		_check(_horde._pos[i].distance_to(start) > 0.5, "la spallata lo sposta", _horde._pos[i] - start)
		await _photo("attira_%d" % ends.size())
		await _clear()
	_check(ends[0] < -0.8, "a zavorra piena chi è spinto finisce verso di lui", ends)
	_check(ends[1] > 0.8 and ends[2] > 0.8, "non piena, o senza la passiva, va via", ends)


# --- La mira ---

func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	_hold(12.0)
	await _frames(4)
	await _open_focus()
	var at: Vector2 = _at(SELF) + Vector2(4.0, 0.0)
	_place(at)
	await _aim_at(SELF, DROP, at)
	await _frames(20)
	_check(_says("Adesso") and _says("x2.4"), "Ballast Drop dice quanto farebbe adesso", _aim.card_lines())
	await _photo("mira_ballast")
	await _aim_at(SELF, STONE_PULL, at)
	await _frames(20)
	await _photo("mira_lodestone")
	_check(_aim._chosen == _slot(SELF, STONE_PULL), "Lodestone si mira attorno a lui")
	_time._set_focus_active(false)
	await _frames(240)
	_squad.set_stage(SELF, 0)
	await _clear()
	await _calm()


func _test_elementi() -> void:
	for stage: int in 3:
		_squad.set_stage(SELF, stage)
		await _frames(10)
		_check(_line.elements(stage).size() == (1 if stage == 0 else 2), "stadio %d: %s" % [stage + 1, _line.element_words(stage)], _line.elements(stage).size())
		await _photo("stadio_%d" % (stage + 1))
	_squad.set_stage(SELF, 0)
	await _frames(10)


# --- Come evolve e come impara ---

func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	var moves: MovesSystem = _game.get_node("MovesSystem")
	await _calm()
	var before: int = evolution._progress[SELF]
	_scraps().fell([null, null, null] as Array[EnemyData], PackedVector2Array([_at(SELF), _at(SELF), _at(SELF)]))
	await _frames(3)
	_check(evolution._progress[SELF] == before + 1, "ogni pezzo raccolto conta per Magnetorpio", evolution._progress[SELF])
	_hold(3.9)
	var filled: int = moves.goal_count(SELF, MoveEntry.Goal.GAUGE_FILLED)
	_squad._gauges.rise(SELF, 1.0)
	await _frames(3)
	_check(moves.goal_count(SELF, MoveEntry.Goal.GAUGE_FILLED) == filled + 1, "e la zavorra piena per Caltrops", moves.goal_count(SELF, MoveEntry.Goal.GAUGE_FILLED))
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	await _calm()
	await _ready_again(SELF)
	before = evolution._progress[SELF]
	var from: Vector2 = _at(SELF)
	for k: int in 3:
		_horde._pin_left[_place(from + Vector2(2.0 + 0.5 * k, 0.0))] = 0.0
	await _launch(SELF, STONE_PULL, from, from)
	await _frames(60)
	_check(evolution._progress[SELF] == before + 3, "poi contano i nemici tirati con Lodestone, una volta l'uno", [before, evolution._progress[SELF]])
	evolution._stage[SELF] = 0
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(240)
	_squad.set_stage(SELF, 0)
	await _calm()
	await _clear()
