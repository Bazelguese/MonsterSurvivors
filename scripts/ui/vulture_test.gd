class_name VultureTest
extends GroupSevenLineTest
## Il gipeto nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il settimo gruppo, e firme.md): Osso in testa, i
## trofei, Bone to Pick, Bare Bones, le tre passive e come evolve.
## Scena: scenes/tests/test_vulture.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, osso, trofei, becco, prestito, panchina, tavola, souvenir, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "osso", "trofei", "becco", "prestito", "panchina", "tavola", "souvenir", "mira", "cresce"]
const MY_COUNT: int = 50
const FIRST: String = "signatures/bone_to_pick"
const LAST: String = "signatures/bare_bones"


func _file_name() -> String:
	return "gipeto"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _calm() -> void:
	_squad._trophies.reset()
	await super._calm()
	_trophies(1)
	await _frames(2)


func _trophies(count: int) -> void:
	_squad._trophies._elements.erase(SELF)
	_hold(count)


func _elite_dies(i: int) -> void:
	_kill(i)
	await _frames(3)


func _whole(monster: int) -> void:
	_health._life[monster] = _health._max_life[monster]


## Un colpo di un élite sul mostro monster: quanta vita gli toglie.
func _blow(monster: int, damage: float = 20.0) -> float:
	_whole(monster)
	_health.on_monster_struck(monster, damage, null, true)
	return _health._max_life[monster] - _health._life[monster]


func _test_osso() -> void:
	await _calm()
	var tamer: Vector2 = _tamer_at()
	var side: Vector2 = tamer.direction_to(_at(SELF))
	var near: int = _place(tamer + side * 1.6)
	var stuck: int = _place(tamer + side * 2.4)
	var closer: int = _place(_at(SELF) + side * 1.5)
	await _base()
	await _frames(40)
	_check(_lost(near) > 0.0 and _lost(closer) == 0.0, "l'osso cade sul nemico più vicino al domatore", [_lost(near), _lost(closer)])
	_check(_lost(stuck) > 0.0, "e prende chi gli è attaccato", _lost(stuck))
	_check(_marked_by(near, "corruption"), "lascia il segno di Corruzione", _horde._mark[near])
	var elite: int = _elite(_at(SELF) + side.orthogonal() * 7.0)
	await _frames(3)
	var before: float = _lost(near)
	await _base()
	await _frames(40)
	_check(_lost(elite) > 0.0 and _lost(near) == before, "se c'è un élite a portata mira lui", [_lost(elite), _lost(near) - before])
	await _photo("osso")
	await _clear()


func _test_trofei() -> void:
	_squad._gauges.reset(SELF)
	_check(_held() == 1.0, "comincia con un osso addosso", _held())
	await _calm()
	var plain: float = _blow(SELF)
	_trophies(0)
	await _frames(2)
	var bare: float = _blow(SELF)
	_check(absf(plain / bare - 0.95) < 0.005, "ogni osso toglie il 5% ai colpi degli élite su di lui", [plain, bare])
	_trophies(1)
	await _elite_dies(_elite(_at(SELF) + Vector2(5.0, 0.0)))
	_check(_held() == 2.0, "un élite che cade gli lascia un osso", _held())
	var elite: int = _elite(_at(SELF) + Vector2(5.0, 0.0))
	_horde._apply_corruption(elite, 10.0) if _horde.has_method("_apply_corruption") else _corrupt(elite)
	_horde._trophies._marks[_horde._elite_id[elite]] = SELF
	await _elite_dies(elite)
	_check(_held() == 4.0, "due se l'aveva corrotto lui", _held())
	for k: int in 2:
		await _elite_dies(_elite(_at(SELF) + Vector2(5.0, 0.0)))
	_check(_held() == 5.0, "al più cinque", _held())
	_check(_squad._trophies.elements_of(SELF).size() == 5, "e di ognuno ricorda l'elemento", _squad._trophies.elements_of(SELF).size())
	_check(_wheel.tab_line(SELF).contains("trofei 5/5"), "si legge nella lista del Focus", _wheel.tab_line(SELF))
	await _clear()
	_trophies(1)
	_bench(true)
	await _elite_dies(_elite(_tamer_at() + Vector2(5.0, 0.0)))
	_check(_held() == 1.0, "dalla riserva non ne prende", _held())
	_bench(false)
	await _clear()


func _test_becco() -> void:
	var dealt: Array[float] = []
	for count: int in [1, 5] as Array[int]:
		await _calm()
		_trophies(count)
		await _ready_again(SELF)
		_trophies(count)
		var elite: int = _elite(_at(SELF) + Vector2(6.0, 0.0))
		var other: int = _place(_at(SELF) + Vector2(6.0, 1.6))
		var at: Vector2 = _horde._pos[elite]
		await _launch(SELF, FIRST, at, at)
		await _until(func() -> bool: return _lost(elite) > 0.0, 200)
		await _frames(4)
		if count == 5:
			await _photo("becco")
		dealt.append(_lost(elite))
		_check(_lost(other) == 0.0 and _has(elite, Horde.STATUS_CORRUPTED), "colpisce solo lui, e lo corrompe", [_lost(other), _horde._status[elite]])
		_check(_horde._corrupt_left[elite] > 8.5, "per dieci secondi", _horde._corrupt_left[elite])
		_check(_held() == float(count), "e le ossa restano", _held())
		if count == 1:
			await _elite_dies(elite)
			_check(_held() == 3.0, "se poi cade ne lascia due", _held())
		await _clear()
	_check(absf(dealt[1] / dealt[0] - 2.5 / 1.3) < 0.02, "+30% di danno per ogni osso", dealt)


func _test_prestito() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	_trophies(4)
	for monster: int in 3:
		_whole(monster)
	_squad._life_shares = PackedFloat32Array([1.0, 0.9, 0.4])
	_tamer.hp = _tamer.data.max_hp
	_tamer._shielded = false
	await _frames(2)
	await _launch(SELF, LAST, _at(SELF), _at(SELF))
	_check(_held() == 0.0 and _tamer._bones == 2, "due ossa al domatore, le altre ai compagni: a lui non resta niente", [_held(), _tamer._bones])
	await _photo("prestito")
	var full: int = _tamer.hp
	_tamer.take_damage(30.0)
	_tamer.take_damage(30.0)
	_check(_tamer.hp == full, "ognuna ferma un colpo intero", _tamer.hp)
	_tamer.take_damage(5.0)
	_check(_tamer.hp < full, "il terzo passa", _tamer.hp)
	_check(_blow(JELLY_HERE) == 0.0 and _blow(FERRET_HERE) == 0.0, "anche sui mostri", [_health._life[JELLY_HERE], _health._life[FERRET_HERE]])
	_check(_blow(JELLY_HERE) > 0.0, "una volta sola", _health._life[JELLY_HERE])
	await _frames(2)
	_check(_wheel.tab_line(SELF).contains("in prestito"), "e si legge quanto manca", _wheel.tab_line(SELF))
	await _frames(740)
	_check(_held() == 4.0 and _tamer._bones == 0, "dopo dodici secondi tornano tutte da lui", [_held(), _tamer._bones])
	await _calm()
	await _ready_again(SELF)
	_trophies(3)
	_squad._life_shares = PackedFloat32Array([1.0, 0.9, 0.4])
	await _frames(2)
	await _launch(SELF, LAST, _at(SELF), _at(SELF))
	_check(_health._bones.has(JELLY_HERE) and not _health._bones.has(FERRET_HERE), "con una sola in più la prende il più ferito", _health._bones)
	_health._bones.clear()
	_tamer._bones = 0
	await _calm()
	_trophies(0)
	await _frames(2)
	_check(_squad._gauges.refusal(SELF, _live(SELF, LAST), 0.0) == "Serve almeno un trofeo", "senza ossa non parte", _squad._gauges.refusal(SELF, _live(SELF, LAST), 0.0))
	_squad.set_stage(SELF, 0)
	_tamer.hp = _tamer.data.max_hp


func _test_panchina() -> void:
	var reserve: ReserveSystem = _game.get_node("Reserve")
	for on: bool in [true, false]:
		await _calm()
		_give(SELF, "panchinaro" if on else "")
		reserve._places = 2
		reserve._field = PackedInt32Array([1, 2])
		reserve._reserve = PackedInt32Array([0])
		reserve._announce()
		await _frames(3)
		_whole(FERRET_HERE)
		_health._down[FERRET_HERE] = 0
		_health._set_life(FERRET_HERE, 0.0)
		_health._knock_out(FERRET_HERE)
		await _frames(3)
		_check((reserve.field().has(SELF) and not reserve.field().has(FERRET_HERE)) == on, "un compagno cade: dalla riserva entra lui" if on else "senza la passiva no", [reserve.field(), reserve.reserve()])
		if on:
			reserve.swap(SELF, FERRET_HERE)
			_health._down[FERRET_HERE] = 0
			_squad._down[FERRET_HERE] = 0
			_whole(FERRET_HERE)
			_health._knock_out(JELLY_HERE)
			await _frames(3)
			_check(not reserve.field().has(SELF), "una volta al minuto", reserve.field())
		for monster: int in 3:
			_health._down[monster] = 0
			_squad._down[monster] = 0
			_whole(monster)
		_health._all_down_sent = false
		reserve._field = PackedInt32Array([0, 1, 2])
		reserve._reserve = PackedInt32Array()
		reserve._announce()
		await _frames(3)
	_give(SELF, "")


func _test_tavola() -> void:
	for on: bool in [true, false]:
		_give(SELF, "ultimo_a_tavola" if on else "")
		await _calm()
		await _ready_again(SELF)
		await _ready_again(FERRET_HERE)
		var spot: Vector2 = _at(SELF) + Vector2(4.0, 0.0)
		var target: int = _place(spot)
		var lying: int = _place(_tamer_at() + Vector2(0.0, 9.0))
		var up: int = _place(_tamer_at() + Vector2(3.0, 9.0))
		_horde._lay_down(lying)
		_horde._down_left[lying] = 60.0
		_launched.clear()
		_squad._open_burst()
		_squad.on_technique_confirmed(_slot(FERRET_HERE, HIT), _at(FERRET_HERE) + Vector2(1.0, 0.0), _at(FERRET_HERE) + Vector2(1.0, 0.0))
		_squad.on_technique_confirmed(_slot(SELF, FIRST), spot, spot)
		_squad._open_burst()
		await _until(func() -> bool: return _launched.size() >= 2, 300)
		await _frames(20)
		_check((_lost(lying) > 0.0) == on and _lost(up) == 0.0, "è l'ultima della raffica: un osso su chi è a terra, dovunque sia" if on else "senza la passiva no", [_lost(lying), _lost(up), _launched.size()])
		if on:
			await _ready_again(SELF)
			var before: float = _lost(lying)
			await _launch(SELF, FIRST, spot, spot)
			await _frames(20)
			_check(_lost(lying) == before, "da sola non vale: qualcuno deve aver mangiato prima", [before, _lost(lying)])
		await _clear()
	_give(SELF, "")


func _test_souvenir() -> void:
	var chart: TypeChart = _horde.type_chart
	for on: bool in [true, false]:
		_give(SELF, "souvenir" if on else "")
		await _calm()
		await _ready_again(SELF)
		_trophies(2)
		var spot: Vector2 = _at(SELF) + Vector2(5.0, 0.0)
		var i: int = _place(spot)
		var kinds: Array = _horde.enemy_types
		var kind: EnemyData = kinds[_horde._type[i]]
		var weak: Array = chart.elements().filter(func(element: TypeData) -> bool: return chart.matchup(element, kind.monster.elements(kind.stage)) > 0)
		_squad._trophies._elements[SELF] = [weak[0]]
		var types: Array = []
		var seen: Callable = func(_positions: PackedVector2Array, _amounts: PackedFloat32Array, _colors: PackedColorArray, was_weak: PackedByteArray) -> void: types.append_array(Array(was_weak))
		_horde.enemies_hit.connect(seen)
		await _launch(SELF, FIRST, spot, spot)
		await _frames(30)
		_horde.enemies_hit.disconnect(seen)
		_check((_horde._mark[i] == _horde._type_index[weak[0]]) == on, "usa l'osso a cui il bersaglio è più debole" if on else "senza la passiva resta di Corruzione", [_horde._mark[i], weak[0].display_name, types])
		_check(_has(i, Horde.STATUS_CORRUPTED), "e lo corrompe lo stesso", _horde._status[i])
		await _clear()
	_give(SELF, "")


func _test_mira() -> void:
	_give(SELF, "souvenir")
	await _calm()
	await _ready_again(SELF)
	_trophies(3)
	_squad._trophies._elements[SELF] = [load("res://data/types/fire.tres")]
	var elite: int = _elite(_tamer_at() + Vector2(5.0, 0.0))
	await _frames(3)
	await _open_focus()
	await _aim_at(SELF, FIRST, _horde._pos[elite])
	await _frames(10)
	_check(_says("x1.9"), "la mira dice quanto vale con tre ossa", _aim.card_lines())
	_check(_says("Fuoco"), "e fra quali elementi sceglie", _aim.card_lines())
	await _photo("mira_becco")
	await _press(&"focus")
	await _frames(60)
	_give(SELF, "")
	await _clear()


func _test_cresce() -> void:
	_trophies(1)  # i trofei di prima lo farebbero evolvere subito
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 1)
	await _calm()
	_trophies(2)
	# A questo stadio ne vuole quattro: tre non bastano per evolvere.
	var was: int = evolution._stage[SELF]
	evolution._stage[SELF] = 1
	evolution._progress[SELF] = 0
	await _elite_dies(_elite(_at(SELF) + Vector2(5.0, 0.0)))
	_check(evolution._progress[SELF] == 3, "contano le ossa che ha, compresa la prima", evolution._progress[SELF])
	evolution._stage[SELF] = was
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()
