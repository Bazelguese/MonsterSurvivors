class_name CactusTest
extends GroupNineLineTest
## Il cactus nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il nono gruppo, e firme.md): i figli,
## Va' da papà, la codata, Family Ties, Chip off the Old Block, le tre passive e come evolve.
## Scena: scenes/tests/test_cactus.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, lancio, ritorno, elite, coda, casa, scoppi, sitter, radici, adottato, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "lancio", "ritorno", "elite", "coda", "casa", "scoppi", "sitter", "radici", "adottato", "mira", "cresce"]
const MY_COUNT: int = 49
const FIRST: String = "signatures/family_ties"
const LAST: String = "signatures/chip_off_the_old_block"
const FLAME: String = "fire/flare"


func _file_name() -> String:
	return "cactus"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT, FLAME]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _kids_out() -> Array:
	return _horde._kids.kids


func _test_lancio() -> void:
	for stage: int in 3:
		_squad.set_stage(SELF, stage)
		await _frames(3)
		_check(_held() == [1.0, 2.0, 4.0][stage], "quanti figli ha allo stadio %d, tutti sulla coda" % (stage + 1), _held())
	_squad.set_stage(SELF, 0)
	await _calm()
	await _frames(3)
	var small: int = _place(_at(SELF) + Vector2(3.0, 0.0))
	var big: int = _elite(_at(SELF) + Vector2(7.0, 0.0))
	var near: int = _place(_at(SELF) + Vector2(7.0, 1.0))
	await _base()
	await _frames(26)
	await _photo("figlio")
	_check(_lost(big) > 0.0 and _lost(small) == 0.0, "il figlio va sul più grosso", [_lost(big), _lost(small)])
	_check(_marked_by(big, "nature") and _done(&"CHILDREN_STUCK") == 1, "lascia il segno di Natura, e resta addosso", _deeds)
	_check(_held() == 0.0 and _kids_out().size() == 1, "sulla coda ne manca uno", [_held(), _kids_out().size()])
	var before: float = _lost(big)
	await _frames(70)
	_check(_lost(near) > 0.0 and _lost(big) > before, "punge chi lo porta e chi gli sta vicino", [_lost(near), _lost(big) - before])
	await _clear()


func _test_ritorno() -> void:
	await _calm()
	await _frames(3)
	var foe: int = _place(_at(SELF) + Vector2(8.0, 0.0))
	await _base()
	await _frames(26)
	_check(_has(foe, Horde.STATUS_SLOW), "chi lo porta va piano", _horde._status[foe])
	var kid: HordeKids.Kid = _kids_out()[0]
	kid.left = 0.05
	var by_way: int = _place(_at(SELF) + Vector2(4.0, 0.0))
	await _frames(6)
	_check(kid.state == HordeKids.State.ROLLING, "dopo un po' lo lascia e torna rotolando", kid.state)
	await _photo("ritorno")
	await _until(func() -> bool: return _kids_out().is_empty(), 120)
	_check(_lost(by_way) > 0.0 and _held() == 1.0, "punge chi trova, e torna sulla coda", [_lost(by_way), _held()])
	await _base()
	await _frames(26)
	_kill(_index(_kids_out()[0].prey))
	await _frames(3)
	_check(not _kids_out().is_empty() and _kids_out()[0].state == HordeKids.State.ROLLING, "se chi lo porta cade torna subito")
	await _clear()


func _test_elite() -> void:
	await _calm()
	await _frames(3)
	var elite: int = _elite(_at(SELF) + Vector2(6.0, 0.0))
	await _base()
	await _frames(26)
	_check(_lost(elite) > 0.0 and not _has(elite, Horde.STATUS_SLOW), "un élite non rallenta, ma il figlio gli resta addosso", _horde._status[elite])
	await _clear()


func _test_coda() -> void:
	await _calm()
	await _frames(3)
	var far: int = _place(_at(SELF) + Vector2(8.0, 0.0))
	await _base()
	await _frames(26)
	var near: int = _place(_at(SELF) + Vector2(1.6, 0.0))
	var blow: float = _lost(far)
	await _base()
	_check(_lost(near) > 0.0 and _lost(near) < blow, "coi figli tutti fuori mena con la coda, meno forte", [_lost(near), blow])
	_check(_kids_out().size() == 1, "e non ne lancia altri", _kids_out().size())
	await _clear()


func _test_casa() -> void:
	_squad.set_stage(SELF, 1)
	await _calm()
	await _ready_again(SELF)
	await _frames(3)
	var from: Vector2 = _at(SELF)
	var carried: int = _place(from + Vector2(9.0, 0.0), LIFE, true)
	await _base()
	await _frames(26)
	var by_way: int = _place(from + Vector2(5.0, 0.3), LIFE, true)
	var chosen: int = _place(from + Vector2(7.0, 5.0), LIFE, true)
	await _launch(SELF, FIRST, _horde._pos[chosen], _horde._pos[chosen])
	await _frames(20)
	await _photo("casa")
	await _frames(40)
	var heap: Vector2 = from + from.direction_to(_horde._pos[chosen]) * 1.9
	# Il cactus intanto si sposta: chi torna sta vicino a dov'era, o a dov'è adesso.
	var left: Array = [carried, by_way, chosen].map(func(i: int) -> float: return minf(_horde._pos[i].distance_to(from), _horde._pos[i].distance_to(_at(SELF))))
	_check(left.all(func(far: float) -> bool: return far < 3.6), "ognuno torna col suo nemico, e con chi trova per strada", left)
	_check(_horde._pos[carried].distance_to(_horde._pos[chosen]) < 1.8, "finiscono tutti in un mucchio davanti a lui", [_horde._pos[carried] - heap, _horde._pos[chosen] - heap])
	_check([carried, by_way, chosen].all(func(i: int) -> bool: return _has(i, Horde.STATUS_WEAKENED) and _lost(i) > 0.0), "indeboliti", _horde._status[by_way])
	_check(_done(&"DRAGGED_HOME") == 3, "e contano come trascinati a casa", _deeds)
	await _until(func() -> bool: return _kids_out().is_empty(), 120)
	_check(_held() == 2.0, "i figli sono di nuovo sulla coda", _held())
	await _clear()
	await _calm()
	await _ready_again(SELF)
	await _frames(3)
	var elite: int = _elite(_at(SELF) + Vector2(8.0, 0.0))
	var stood: Vector2 = _horde._pos[elite]
	await _launch(SELF, FIRST, stood, stood)
	await _frames(20)
	_check(_horde._pos[elite].distance_to(stood) < 0.2 and _has(elite, Horde.STATUS_SLOW), "un élite non si sposta, ma resta rallentato", [_horde._pos[elite] - stood, _horde._status[elite]])
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_scoppi() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	await _frames(3)
	var far: int = _place(_at(SELF) + Vector2(9.0, 0.0))
	await _base()
	await _frames(26)
	var beside: int = _place(_horde._pos[far] + Vector2(1.2, 0.0))
	var near: int = _place(_at(SELF) + Vector2(-1.5, 0.0))
	var alone: int = _place(_at(SELF) + Vector2(-7.0, 0.0))
	var before: float = _lost(far)
	await _launch(SELF, LAST, _at(SELF), _at(SELF))
	await _frames(4)
	await _photo("scoppi")
	_check(_lost(far) > before + 5.0 and _lost(beside) > 5.0 and _lost(near) > 5.0 and _lost(alone) == 0.0, "scoppiano il figlio, dov'è, e il cactus", [_lost(far) - before, _lost(beside), _lost(near), _lost(alone)])
	_check(_kids_out().size() == 1 and _kids_out()[0].state == HordeKids.State.ROLLING, "poi il figlio torna a casa")
	await _until(func() -> bool: return _kids_out().is_empty(), 200)
	await _clear()
	await _calm()
	await _ready_again(SELF)
	await _frames(3)
	var both: int = _place(_at(SELF) + Vector2(1.4, 0.0))
	await _base()
	await _frames(26)
	var once: int = _place(_at(SELF) + Vector2(-2.0, 0.0))
	_kids_out()[0].sting_in = 5.0
	before = _lost(both)
	await _launch(SELF, LAST, _at(SELF), _at(SELF))
	await _frames(4)
	# Il figlio che torna, poi, punge ancora chi lo portava.
	var prick: float = _squad._base_damage(SELF) * 0.25
	_check(_lost(both) - before >= _lost(once) * 1.5 - 0.1 and _lost(both) - before <= _lost(once) * 1.5 + prick + 0.1, "chi è preso di nuovo prende la metà", [_lost(both) - before, _lost(once), prick])
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_sitter() -> void:
	for on: bool in [true, false]:
		_give(SELF, "babysitter" if on else "")
		await _calm()
		_health._life[JELLY_HERE] = _health._max_life[JELLY_HERE] * 0.5
		_squad.on_monster_life_changed(JELLY_HERE, _health._life[JELLY_HERE], _health._max_life[JELLY_HERE])
		await _frames(4)
		_check((_squad._kids.sitting.get(SELF, -1) == JELLY_HERE) == on and _held() == (0.0 if on else 1.0), "un figlio va dal compagno con meno vita" if on else "senza la passiva resta sulla coda", [_squad._kids.sitting, _held()])
		var elite: int = _elite(_at(JELLY_HERE) + Vector2(4.0, 0.0))
		await _frames(3)
		var life: float = _health._life[JELLY_HERE]
		_squad._last_striker = _horde._elite_id[elite]
		_health.on_monster_struck(JELLY_HERE, 5.0, _file(FLAME).type, true)
		await _frames(3)
		_check((_health._life[JELLY_HERE] == life) == on, "il primo colpo di un élite lo prende lui" if on else "e il colpo arriva", _health._life[JELLY_HERE] - life)
		if on:
			_check(_squad._kids._rest.get(SELF, 0.0) > 19.0 and _held() == 1.0, "e poi per venti secondi sta a casa", [_squad._kids._rest, _held()])
		_health._life[JELLY_HERE] = _health._max_life[JELLY_HERE]
		_squad.on_monster_life_changed(JELLY_HERE, 1.0, 1.0)
		_squad._kids._rest.clear()
		await _clear()
	_give(SELF, "")


func _test_radici() -> void:
	_give(SELF, "mette_radici")
	await _calm()
	await _frames(3)
	var foe: int = _place(_at(SELF) + Vector2(8.0, 0.0))
	var place: Vector2 = _horde._pos[foe]
	await _base()
	await _frames(26)
	_kill(foe)
	await _frames(2)
	var passer: int = _place(place + Vector2(2.0, 0.0))
	await _frames(60)
	_check(_kids_out().size() == 1 and _kids_out()[0].state == HordeKids.State.ROOTED and _kids_out()[0].at.distance_to(place) < 0.5, "se chi lo porta cade mette radici lì", _kids_out()[0].state if not _kids_out().is_empty() else -1)
	_check(_lost(passer) > 0.0, "e spara spine a chi passa", _lost(passer))
	_check(_combat._rooted_kids == 1 and _combat._count_things() == 1, "è una cosa sul campo", _combat._count_things())
	await _photo("radici")
	await _ready_again(SELF)
	await _launch(SELF, FIRST, _at(SELF) + Vector2(0.0, 5.0), _at(SELF) + Vector2(0.0, 5.0))
	await _frames(3)
	_check(_kids_out().is_empty() or _kids_out()[0].state == HordeKids.State.ROLLING, "Family Ties lo sradica")
	_give(SELF, "")
	await _clear()


func _test_adottato() -> void:
	for on: bool in [true, false]:
		_give(SELF, "adottato" if on else "")
		_swap(SELF, FERRET_HERE)
		await _calm()
		await _frames(4)
		_swap(FERRET_HERE, SELF)
		await _frames(4)
		_check((_squad._kids.adopted.get(FERRET_HERE, -1) == SELF) == on, "uscendo lascia un figlio a chi entra" if on else "senza la passiva no", _squad._kids.adopted)
		var foe: int = _place(_at(FERRET_HERE) + Vector2(5.0, 0.0))
		_squad._kids.attacked(FERRET_HERE, _at(FERRET_HERE))
		await _frames(2)
		_check((_lost(foe) > 0.0) == on, "a ogni suo attacco tira una spina anche lui" if on else "e nessuna spina", _lost(foe))
		_swap(SELF, FERRET_HERE)
		await _frames(4)
		_check(_squad._kids.adopted.is_empty(), "finché il cactus non rientra")
		await _all_in()
		await _clear()
	_give(SELF, "")


func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	await _frames(3)
	var foe: int = _place(_at(SELF) + Vector2(5.0, 0.0))
	await _base()
	await _frames(26)
	await _open_focus()
	await _aim_at(SELF, LAST, _horde._pos[foe])
	await _frames(40)
	_check(_says("2 scoppi") and _aim._enemy_count == 1, "la mira dice quanti scoppi farà e chi prende", _aim.card_lines())
	await _photo("mira_scoppi")
	await _press(&"focus")
	await _frames(120)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	await _frames(3)
	_place(_at(SELF) + Vector2(5.0, 0.0))
	await _base()
	await _frames(26)
	_check(evolution._progress[SELF] == 1, "ogni figlio attaccato conta per crescere", evolution._progress[SELF])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	evolution._progress.fill(0)
	_horde._notes.count(&"DRAGGED_HOME", SELF, 4)
	await _frames(3)
	_check(evolution._progress[SELF] == 4, "e poi ogni nemico trascinato a casa", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()
