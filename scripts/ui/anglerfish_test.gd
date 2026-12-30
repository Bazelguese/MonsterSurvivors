class_name AnglerfishTest
extends GroupNineLineTest
## La rana pescatrice nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il nono gruppo, e firme.md): i fili, la
## Scossa, Hook, Line and Sinker, Bigger Fish to Fry, le tre passive e come evolve.
## Scena: scenes/tests/test_anglerfish.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, fili, scossa, spezza, amo, morso, presa, corto, terra, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "fili", "scossa", "spezza", "amo", "morso", "presa", "corto", "terra", "mira", "cresce"]
const MY_COUNT: int = 50
const FIRST: String = "signatures/hook_line_and_sinker"
const LAST: String = "signatures/bigger_fish_to_fry"
const FLAME: String = "fire/flare"


func _file_name() -> String:
	return "rana_pescatrice"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT, FLAME]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _wire(mates: Array[int]) -> void:
	_squad._wires._mates[SELF] = PackedInt32Array(mates)


# I tre fermi al loro posto: lei a sinistra, il furetto a destra, la medusa in alto.
func _set_up() -> void:
	_stand(SELF, _tamer_at() + Vector2(-4.0, 0.0))
	_stand(FERRET_HERE, _tamer_at() + Vector2(4.0, 0.0))
	_stand(JELLY_HERE, _tamer_at() + Vector2(-4.0, 6.0))


func _test_fili() -> void:
	await _calm()
	_set_up()
	await _frames(2)
	_check(_squad._wires._pieces(SELF).size() == 1 and _squad._wires._pieces(SELF)[0][3] == 1 and _held() == 0.0, "se nessuno ha usato una mossa il filo va al domatore", _squad._wires._pieces(SELF))
	_squad._wires.used(FERRET_HERE)
	_squad._wires.used(JELLY_HERE)
	_set_up()
	await _frames(1)
	_check(_squad._wires.linked(SELF) == PackedInt32Array([JELLY_HERE]) and _held() == 1.0, "poi all'ultimo che ha usato una mossa", _squad._wires.linked(SELF))
	for stage: int in [1, 2] as Array[int]:
		_squad.set_stage(SELF, stage)
		_squad._wires.used(FERRET_HERE)
		_set_up()
		await _frames(1)
		_check(_squad._wires.linked(SELF).size() == 2 and _squad._gauges.usual(SELF) == [2.0, 4.0][stage - 1], "allo stadio %d ne tiene %d" % [stage + 1, [2, 4][stage - 1]], _squad._wires.linked(SELF))
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_scossa() -> void:
	await _calm()
	_wire([FERRET_HERE])
	_set_up()
	var row: Array[int] = []
	for k: int in 3:
		row.append(_place(_tamer_at() + Vector2(-2.0 + k * 2.4, 0.2)))
	var near: int = _place(_tamer_at() + Vector2(-4.5, -1.5))
	var aside: int = _place(_tamer_at() + Vector2(1.0, 4.0))
	await _frames(1)
	_set_up()
	_squad._wires.shock(SELF, _line, _at(SELF), 7.0)
	await _photo("scossa")
	_check(row.all(func(i: int) -> bool: return _lost(i) > 0.0) and _lost(aside) == 0.0, "la corrente prende chi sta fra lei e il compagno", row.map(func(i: int) -> float: return _lost(i)))
	_check(_lost(near) > 0.0, "più il nemico più vicino a lei", _lost(near))
	_check(_marked_by(row[1], "lightning"), "lascia il segno di Fulmine")
	await _frames(3)
	_check(_done(&"WIRE_HITS") == 4 and _done(&"WIRE_AT_ONCE") == 4, "e conta chi ha preso", _deeds)
	await _clear()


func _test_spezza() -> void:
	await _calm()
	_wire([FERRET_HERE])
	_stand(SELF, _tamer_at() + Vector2(-9.0, 0.0))
	_stand(FERRET_HERE, _tamer_at() + Vector2(6.0, 0.0))
	_check(_squad._wires.linked(SELF).is_empty(), "troppo lontani il filo si spezza", _at(SELF).distance_to(_at(FERRET_HERE)))
	_set_up()
	_check(_squad._wires.linked(SELF).size() == 1, "e si riattacca quando tornano vicini")
	await _clear()


func _test_amo() -> void:
	await _calm()
	await _ready_again(SELF)
	_set_up()
	await _frames(1)
	var foe: int = _place(_at(SELF) + Vector2(0.0, -5.0))
	var uid: int = _horde._uid[foe]
	await _launch(SELF, FIRST, _horde._pos[foe], _horde._pos[foe])
	await _frames(6)
	_check(_way(foe) == HordeWiles.Way.HOOKED and _has(foe, Horde.STATUS_CHARGED), "chi abbocca resta carico e guarda solo l'esca", [_way(foe), _horde._status[foe]])
	_check(_squad._wires._pieces(SELF).any(func(piece: Array) -> bool: return piece[3] == 2), "il filo va anche a lui", _squad._wires._pieces(SELF).size())
	await _photo("amo")
	var between: int = _place(_at(SELF).lerp(_horde._pos[foe], 0.5))
	_squad._wires.shock(SELF, _line, _at(SELF), 7.0)
	_check(_lost(between) > 0.0, "e la corrente passa anche di lì", _lost(between))
	_kill(_index(uid))
	var next: int = -1
	await _frames(4)
	next = _index(_horde._wires.hooked[0].prey) if not _horde._wires.hooked.is_empty() else -1
	_check(next >= 0 and _way(next) == HordeWiles.Way.HOOKED, "se cade il filo salta su un altro", next)
	await _clear()
	await _calm()
	await _ready_again(SELF)
	var elite: int = _elite(_at(SELF) + Vector2(0.0, -5.0))
	await _launch(SELF, FIRST, _horde._pos[elite], _horde._pos[elite])
	await _frames(6)
	_check(_way(elite) == HordeWiles.Way.HOOKED and _horde._wiles.stops(elite) and _done(&"ELITES_HOOKED") == 1, "abboccano anche gli élite", [_way(elite), _deeds])
	_check(absf(_horde._wiles._left[elite] - 3.0 * _squad._techniques[_slot(SELF, FIRST)].affinity_time) < 0.3, "ma per metà del tempo", _horde._wiles._left[elite])
	await _clear()


func _test_morso() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	var alone: int = _place(_at(SELF) + Vector2(0.0, -6.0))
	_squad._wires.reset()
	await _launch(SELF, LAST, _horde._pos[alone], _horde._pos[alone])
	await _frames(6)
	var bare: float = _lost(alone)
	await _clear()
	await _calm()
	await _ready_again(SELF)
	_wire([FERRET_HERE, JELLY_HERE])
	for k: int in 2:
		_set_up()
		await _frames(1)
	var prey: int = _place(_tamer_at() + Vector2(2.0, -6.0))
	var by_way: int = _place(_tamer_at() + Vector2(3.0, -3.0), LIFE, true)
	var was: float = _horde._pos[by_way].distance_to(_horde._pos[prey])
	await _launch(SELF, LAST, _horde._pos[prey], _horde._pos[prey])
	await _frames(4)
	await _photo("morso")
	await _frames(20)
	_check(absf(_lost(prey) / bare - 1.7) < 0.03, "il morso è più forte del 35% per ogni filo", [_lost(prey), bare])
	_check(_lost(by_way) > 0.0 and _horde._pos[by_way].distance_to(_horde._pos[prey]) < was - 1.0, "i fili frustano chi trovano e lo portano lì", [_lost(by_way), was, _horde._pos[by_way].distance_to(_horde._pos[prey])])
	_check(_squad._wires.linked(SELF).is_empty(), "e si staccano tutti", _squad._wires.linked(SELF))
	await _clear()
	await _calm()
	await _ready_again(SELF)
	var weak: int = _place(_at(SELF) + Vector2(0.0, -6.0), 1.0)
	var second: int = _place(_at(SELF) + Vector2(3.0, -6.0))
	var third: int = _place(_at(SELF) + Vector2(-5.0, -6.0))
	var uids: Array = [_horde._uid[second], _horde._uid[third]]
	await _launch(SELF, LAST, _horde._pos[weak], _horde._pos[weak])
	await _frames(8)
	_check(uids.filter(func(uid: int) -> bool: return _lost(_index(uid)) > 0.0).size() == 1, "se cade ne morde un altro, una volta sola", uids.map(func(uid: int) -> float: return _lost(_index(uid))))
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_presa() -> void:
	for on: bool in [true, false]:
		_give(SELF, "presa_di_corrente" if on else "")
		await _calm()
		_wire([FERRET_HERE])
		_set_up()
		await _frames(1)
		_squad._wires._since[[SELF, FERRET_HERE]] = 5.1
		var rider: HordeRiders.Rider = HordeRiders.Rider.new()
		_squad._wires.rides(FERRET_HERE, rider)
		_squad.rider_lent.emit(_file(FLAME), rider)
		var foe: int = _place(_tamer_at() + Vector2(0.0, -5.0))
		_strike_with(foe, FERRET_HERE, FLAME)
		_check(_has(foe, Horde.STATUS_CHARGED) == on, "la mossa di chi è al filo da cinque secondi lascia carico chi la prende" if on else "senza la passiva no", _horde._status[foe])
		if on:
			_check(_squad._wires._since[[SELF, FERRET_HERE]] == 0.0, "una volta, poi si ricomincia a contare")
		await _clear()
	_give(SELF, "")


func _test_corto() -> void:
	for on: bool in [true, false]:
		_give(SELF, "corto_circuito" if on else "")
		await _calm()
		_wire([FERRET_HERE])
		_set_up()
		await _frames(1)
		var by_ferret: int = _place(_at(FERRET_HERE) + Vector2(1.2, 0.0))
		var by_her: int = _place(_at(SELF) + Vector2(-1.2, 0.0))
		_set_up()
		_squad._wires.struck(FERRET_HERE, _at(FERRET_HERE) + Vector2(3.0, 0.0))
		_check((_lost(by_ferret) > 0.0 and _lost(by_her) > 0.0) == on, "se un élite colpisce chi è al filo la scossa parte da tutti i capi" if on else "senza la passiva no", [_lost(by_ferret), _lost(by_her)])
		await _clear()
	_give(SELF, "")


func _test_terra() -> void:
	for on: bool in [true, false]:
		_give(SELF, "messa_a_terra" if on else "")
		await _calm()
		_wire([FERRET_HERE])
		for k: int in 3:
			_set_up()
			await _frames(1)
		for m: int in 3:
			_health._life[m] = _health._max_life[m]
		_health.on_monster_struck(FERRET_HERE, 10.0, _file(FLAME).type, true)
		var hers: float = _health._max_life[SELF] - _health._life[SELF]
		var his: float = _health._max_life[FERRET_HERE] - _health._life[FERRET_HERE]
		_check((hers > 0.0) == on and his > 0.0, "il colpo di un élite si divide fra chi è al filo" if on else "senza la passiva lo prende tutto lui", [hers, his])
		if on:
			_check(absf(hers - his) < 0.05 and _health._life[JELLY_HERE] == _health._max_life[JELLY_HERE], "in parti uguali, e chi non è collegato non prende niente", [hers, his])
		for m: int in 3:
			_health._life[m] = _health._max_life[m]
		await _clear()
	_give(SELF, "")


func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	_wire([FERRET_HERE, JELLY_HERE])
	_set_up()
	var foe: int = _place(_at(SELF) + Vector2(5.0, -3.0))
	await _frames(3)
	await _open_focus()
	await _aim_at(SELF, LAST, _horde._pos[foe])
	await _frames(40)
	await _point_at(_horde._pos[foe])
	await _frames(10)
	_check(_says("2 fili: morso +70%"), "la mira dice quanti fili ha e quanto vale il morso", _aim.card_lines())
	await _photo("mira_morso")
	await _press(&"focus")
	await _frames(120)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	_place(_at(SELF) + Vector2(3.0, 0.0))
	await _base()
	await _frames(3)
	_check(evolution._progress[SELF] == 1, "ogni nemico preso dal filo conta per crescere", evolution._progress[SELF])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	evolution._progress.fill(0)
	_horde._notes.count(&"ELITES_HOOKED", SELF, 1)
	await _frames(3)
	_check(evolution._progress[SELF] == 1, "e poi ogni élite agganciato", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()
