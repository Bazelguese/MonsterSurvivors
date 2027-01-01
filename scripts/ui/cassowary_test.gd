class_name CassowaryTest
extends GroupEightLineTest
## Il casuario nella partita (docs/nuovo_sistema/gli_altri_mostri.md, l'ottavo gruppo, e firme.md): i sassi, la
## Pedata, Break New Ground, No Stone Unturned, le tre passive e come evolve.
## Scena: scenes/tests/test_cassowary.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, sassi, pedata, ferma, spinta, solco, tutti, assist, sponda, ossa, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "sassi", "pedata", "ferma", "spinta", "solco", "tutti", "assist", "sponda", "ossa", "mira", "cresce"]
const MY_COUNT: int = 46
const FIRST: String = "signatures/break_new_ground"
const LAST: String = "signatures/no_stone_unturned"
const FLAME: String = "fire/flare"


func _file_name() -> String:
	return "casuario"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT, FLAME]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _calm() -> void:
	await super._calm()
	_squad._stones._next[SELF] = 1000.0


func _stone(at: Vector2, most: int = 6) -> HordeStones.Stone:
	_horde._stones.dig(SELF, at, most)
	return _horde._stones.stones.back()


func _stones() -> Array:
	return _horde._stones.stones


func _test_sassi() -> void:
	for stage: int in 3:
		_squad.set_stage(SELF, stage)
		await _frames(2)
		_check(_squad._gauges.usual(SELF) == [2.0, 4.0, 6.0][stage], "quanti sassi tiene allo stadio %d" % (stage + 1), _squad._gauges.usual(SELF))
	_squad.set_stage(SELF, 0)
	await _calm()
	_squad._stones._next[SELF] = 0.1
	await _frames(12)
	_check(_stones().size() == 1 and _held() == 1.0, "ne tira fuori uno", [_stones().size(), _held()])
	_check(absf(_squad._stones._next[SELF] - 8.0) < 0.2, "il prossimo fra otto secondi", _squad._stones._next[SELF])
	var old: HordeStones.Stone = _stones()[0]
	_stone(_tamer_at() + Vector2(4.0, 0.0), 2)
	_stone(_tamer_at() + Vector2(-4.0, 0.0), 2)
	await _frames(2)
	_check(_stones().size() == 2 and not _stones().has(old), "se sono troppi sparisce il più vecchio", _stones().size())
	_check(_combat._still_stones == 2 and _combat._count_things() == 2, "fermi, sono cose della squadra sul campo", _combat._count_things())
	await _photo("sassi")
	await _clear()


func _test_pedata() -> void:
	await _calm()
	var stone: HordeStones.Stone = _stone(_at(SELF) + Vector2(0.8, 0.0))
	var line: Array[int] = []
	for k: int in 4:
		line.append(_place(_at(SELF) + Vector2(2.2 + k * 1.1, 0.0)))
	var beyond: int = _place(_at(SELF) + Vector2(11.0, 0.0))
	_squad._densest_group = _horde._pos[line[3]]
	await _frames(2)
	await _base()
	await _photo("pedata")
	await _until(func() -> bool: return not stone.rolls(), 90)
	_check(line.all(func(i: int) -> bool: return _lost(i) > 0.0), "il sasso prende tutti quelli sulla strada", line.map(func(i: int) -> float: return _lost(i)))
	_check(_lost(beyond) == 0.0 and absf(stone.at.distance_to(stone.from) - _squad._stones.road_of(SELF)) < 0.3, "e si ferma dopo la sua strada", [stone.at.distance_to(stone.from), _squad._stones.road_of(SELF)])
	_check(_marked_by(line[0], "earth") and _done(&"STONES_KICKED") == 1, "lascia il segno di Terra", _deeds)
	_check(_stones().has(stone), "e resta lì")
	var lost: float = _lost(line[3])
	_horde._stones.kick(stone, _horde._pos[line[0]], 6.0, _squad._stones._kick(SELF, _squad._stones.gauge_of(SELF)))
	await _until(func() -> bool: return not stone.rolls(), 90)
	_check(_lost(line[3]) > lost, "e si può calciare di nuovo", _lost(line[3]) - lost)
	await _clear()
	await _calm()
	var near: int = _place(_at(SELF) + Vector2(1.5, 0.0), LIFE, true)
	var was: Vector2 = _horde._pos[near]
	await _base()
	await _frames(20)
	_check(_lost(near) > 0.0 and _horde._pos[near].x > was.x + 0.5, "senza sassi dà un calcio al più vicino, e lo fa indietreggiare", [_lost(near), _horde._pos[near].x - was.x])
	await _clear()


func _test_ferma() -> void:
	await _calm()
	var stone: HordeStones.Stone = _stone(_at(SELF) + Vector2(1.0, 0.0))
	var elite: int = _elite(stone.at + Vector2(3.0, 0.0))
	var after: int = _place(stone.at + Vector2(5.0, 0.0))
	_horde._stones.kick(stone, _horde._pos[elite], 6.0, _squad._stones._kick(SELF, _squad._stones.gauge_of(SELF)))
	await _until(func() -> bool: return not stone.rolls(), 90)
	_check(_lost(elite) > 0.0 and _lost(after) == 0.0 and stone.at.x < _horde._pos[elite].x, "contro un élite si ferma", [_lost(elite), _lost(after), stone.at])
	await _clear()


func _test_spinta() -> void:
	await _calm()
	var stone: HordeStones.Stone = _stone(_at(SELF) + Vector2(4.0, 0.0))
	var foe: int = _place(stone.at + Vector2(-0.6, 0.0))
	var hurt: int = _place(stone.at + Vector2(3.5, 0.0))
	await _frames(40)
	var move: TechniqueData = _file(HIT)
	var push: AttackInfo = AttackInfo.new(1.0, move.type, false)
	push.source = FERRET_HERE
	push.technique = move
	push.can_react = true
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[foe], _horde._pos[foe], 1.2, push)
	_check(not stone.rolls(), "una mossa che non spinge lo lascia lì")
	push.knockback = 2.0
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[foe], _horde._pos[foe], 1.2, push)
	_check(stone.rolls(), "una mossa di un compagno che spinge lo manda via")
	await _until(func() -> bool: return not stone.rolls(), 90)
	_check(_lost(hurt) > 0.0, "e ferisce chi trova", _lost(hurt))
	await _clear()


func _test_solco() -> void:
	_squad.set_stage(SELF, 1)
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var on_it: int = _place(from + Vector2(4.0, 0.3), LIFE, true)
	var was: Vector2 = _horde._pos[on_it]
	await _launch(SELF, FIRST, from, from + Vector2(9.0, 0.0))
	await _frames(40)
	_check(_stones().size() == 3, "dietro restano tre sassi", _stones().size())
	_check(_stones().all(func(stone: HordeStones.Stone) -> bool: return absf(stone.at.y - from.y) < 0.6) and _stones()[2].at.x > _stones()[0].at.x + 4.0, "in fila", _stones().map(func(stone: HordeStones.Stone) -> Vector2: return stone.at - from))
	_check(absf(_horde._pos[on_it].y - was.y) > 0.6, "chi è sul solco viene buttato di lato", _horde._pos[on_it] - was)
	_check(_has(on_it, Horde.STATUS_UNBALANCED), "e resta sbilanciato", _horde._status[on_it])
	await _photo("solco")
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_tutti() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	_check(_squad._gauges.refusal(SELF, _squad._techniques[_slot(SELF, LAST)], _held()) != "", "senza sassi non parte")
	var spot: Vector2 = _at(SELF) + Vector2(7.0, 0.0)
	var foe: int = _place(spot)
	for way: Vector2 in [Vector2(5.0, 0.0), Vector2(-5.0, 0.0), Vector2(0.0, 5.0)] as Array[Vector2]:
		_stone(spot + way)
	var by_way: int = _place(spot + Vector2(-3.0, 0.0))
	await _frames(3)
	await _launch(SELF, LAST, spot, spot)
	await _frames(6)
	await _photo("tutti")
	await _until(func() -> bool: return _stones().all(func(stone: HordeStones.Stone) -> bool: return not stone.rolls()), 90)
	_check(_lost(by_way) > 0.0, "ferisce chi trova sulla strada", _lost(by_way))
	_check(absf(_lost(foe) / _lost(by_way) - 2.25) < 0.05, "sullo stesso nemico dal secondo in poi vale metà (e un quarto in più perché il primo l'ha sbilanciato)", [_lost(foe), _lost(by_way)])
	_check(_stones().size() == 3 and _stones().all(func(stone: HordeStones.Stone) -> bool: return stone.at.distance_to(spot) < 1.4), "e restano lì in un mucchio", _stones().map(func(stone: HordeStones.Stone) -> float: return stone.at.distance_to(spot)))
	await _frames(3)
	_check(_done(&"STONES_RESTING") >= 3, "i sassi fermi contano per l'obiettivo", _deeds)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_assist() -> void:
	for on: bool in [true, false]:
		_give(SELF, "assist" if on else "")
		await _calm()
		await _ready_again(FERRET_HERE)
		_stand(FERRET_HERE, _tamer_at() + Vector2(0.0, 3.0))
		var stone: HordeStones.Stone = _stone(_at(FERRET_HERE) + Vector2(0.0, 1.2))
		var foe: int = _place(_at(FERRET_HERE) + Vector2(6.0, 0.6))
		await _frames(4)
		await _launch(FERRET_HERE, FLAME, _horde._pos[foe], _horde._pos[foe])
		_check(stone.rolls() == on, "il sasso vicino al compagno parte con la sua mossa" if on else "senza la passiva resta lì", stone.rolls())
		if on:
			_check(stone.attack.attack_type == _file(FLAME).type and stone.way.dot(stone.at.direction_to(_horde._pos[foe])) > 0.95, "verso lo stesso bersaglio, col suo elemento", stone.way)
		await _frames(50)
		await _clear()
	_give(SELF, "")


func _test_sponda() -> void:
	for on: bool in [true, false]:
		_give(SELF, "di_sponda" if on else "")
		await _calm()
		var stone: HordeStones.Stone = _stone(_at(SELF) + Vector2(1.0, 0.0))
		var elite: int = _elite(stone.at + Vector2(3.0, 0.0))
		var aside: int = _place(stone.at + Vector2(2.0, 3.0))
		_horde._stones.kick(stone, _horde._pos[elite], 6.0, _squad._stones._kick(SELF, _squad._stones.gauge_of(SELF)))
		await _until(func() -> bool: return not stone.rolls(), 120)
		_check((_lost(aside) > 0.0) == on, "contro un élite rimbalza sul più vicino" if on else "senza la passiva si ferma", _lost(aside))
		if on:
			_check(stone.bounced and _lost(elite) > 0.0, "una volta per calcio")
		await _clear()
	_give(SELF, "")


func _test_ossa() -> void:
	for on: bool in [true, false]:
		_give(SELF, "lo_senti_nelle_ossa" if on else "")
		await _calm()
		var stone: HordeStones.Stone = _stone(_at(SELF) + Vector2(5.0, 0.0))
		var near: int = _place(stone.at + Vector2(1.2, 0.0))
		var elite: int = _elite(stone.at + Vector2(-1.4, 0.0))
		var far: int = _place(stone.at + Vector2(6.0, 0.0))
		await _frames(3)
		_horde.on_elite_attack_telegraphed(1, _horde._elite_id[elite], _file(FLAME), TechniqueData.Shape.CIRCLE, PackedVector2Array([Vector2.ZERO]), PackedVector2Array([Vector2.ZERO]), 1.0, 1.0)
		await _frames(2)
		_check(_has(near, Horde.STATUS_UNBALANCED) == on, "quando un élite sta per attaccare i sassi sbilanciano chi hanno attorno" if on else "senza la passiva no", _horde._status[near])
		_check(_has(elite, Horde.STATUS_UNBALANCED) == on and not _has(far, Horde.STATUS_UNBALANCED), "élite compreso, e non chi è lontano" if on else "né l'élite", _horde._status[elite])
		await _clear()
	_give(SELF, "")


func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	var foe: int = _place(_at(SELF) + Vector2(5.0, 0.0))
	_stone(_at(SELF) + Vector2(1.0, 2.0))
	_stone(_at(SELF) + Vector2(2.0, -3.0))
	await _frames(3)
	await _open_focus()
	await _aim_at(SELF, LAST, _horde._pos[foe])
	await _frames(40)
	await _point_at(_horde._pos[foe])
	await _frames(10)
	_check(_says("2 sassi in campo") and _aim._enemy_count == 1, "la mira dice quanti sassi arrivano", _aim.card_lines())
	await _photo("mira_tutti")
	await _press(&"focus")
	await _frames(120)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	var stone: HordeStones.Stone = _stone(_at(SELF) + Vector2(1.0, 0.0))
	_horde._stones.kick(stone, stone.at + Vector2(3.0, 0.0), 3.0, _squad._stones._kick(SELF, _squad._stones.gauge_of(SELF)))
	await _frames(3)
	_check(evolution._progress[SELF] == 1, "ogni sasso calciato conta per crescere", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
