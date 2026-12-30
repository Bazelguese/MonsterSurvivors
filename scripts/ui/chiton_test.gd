class_name ChitonTest
extends GroupNineLineTest
## Il chitone nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il nono gruppo, e firme.md): le scaglie, chi
## è nudo, la limatura, Scratch the Surface, Get the Ball Rolling, le tre passive e come evolve.
## Scena: scenes/tests/test_chiton.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, leccata, nudo, limatura, gratta, rotola, carta, conca, lima, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "leccata", "nudo", "limatura", "gratta", "rotola", "carta", "conca", "lima", "mira", "cresce"]
const MY_COUNT: int = 44
const FIRST: String = "signatures/scratch_the_surface"
const LAST: String = "signatures/get_the_ball_rolling"
const FLAME: String = "fire/flare"


func _file_name() -> String:
	return "chitone"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT, FLAME]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _naked(i: int) -> bool:
	return _horde._scrapes.naked[i] == 1


func _strip(i: int) -> void:
	_horde._scrapes.scrape(i, SELF, 20)


func _test_leccata() -> void:
	await _calm()
	var row: Array[int] = []
	for k: int in 4:
		row.append(_place(_at(SELF) + Vector2(1.0 + k * 0.8, 0.0)))
	await _base()
	await _photo("leccata")
	_check(row.slice(0, 3).all(func(i: int) -> bool: return _lost(i) > 0.0) and _lost(row[3]) == 0.0, "la lingua prende i primi tre in fila", row.map(func(i: int) -> float: return _lost(i)))
	_check(_marked_by(row[0], "metal"), "lascia il segno di Metallo")
	_check(_horde._scrapes._scraped[row[0]] == 1 and _horde._scrapes._scraped[row[3]] == 0, "e gratta via una scaglia", _horde._scrapes._scraped[row[0]])
	await _base()
	await _base()
	_check(_naked(row[0]) and not _naked(row[3]), "alla terza il nemico è nudo")
	_squad.set_stage(SELF, 2)
	await _clear()
	await _calm()
	await _frames(3)
	var foe: int = _place(_at(SELF) + Vector2(1.0, 0.0))
	await _base()
	await _base()
	_check(_naked(foe), "allo stadio 3 bastano due leccate", _horde._scrapes._scraped[foe])
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_nudo() -> void:
	await _calm()
	await _frames(3)
	var foe: int = _place(_at(SELF) + Vector2(6.0, 0.0))
	var other: int = _place(_at(SELF) + Vector2(-6.0, 0.0))
	for i: int in [foe, other] as Array[int]:
		_horde._type[i] = _horde._type[foe]
	_horde._kind_resist_bits[_horde._type[foe]] |= _horde._type_bit[_file(FLAME).type]
	_strip(foe)
	var weak: int = _horde._kind_weak_bits[_horde._type[foe]]
	_horde._kind_weak_bits[_horde._type[foe]] = 0
	_strike_with(foe, FERRET_HERE, FLAME)
	_strike_with(other, FERRET_HERE, FLAME)
	_check(absf(_lost(foe) / _lost(other) - 2.3) < 0.02, "chi è nudo non resiste più, e ogni colpo fa il 15% in più", [_lost(foe), _lost(other)])
	_horde._kind_weak_bits[_horde._type[foe]] = weak
	var elite: int = _elite(_at(SELF) + Vector2(0.0, 6.0))
	_horde._scrapes.scrape(elite, SELF, 9)
	_check(not _naked(elite), "un élite ne perde dieci")
	_horde._scrapes.scrape(elite, SELF, 1)
	_check(_naked(elite), "e poi è nudo anche lui")
	await _frames(3)
	_check(_squad._kin.scraped.size() == 2 and _squad._kin.scraped.all(func(mark: Array) -> bool: return mark[2] == 1.0), "chi disegna sa chi è nudo", _squad._kin.scraped)
	await _photo("nudo")
	await _clear()


func _test_limatura() -> void:
	await _calm()
	await _frames(3)
	_check(_held() == 0.0, "parte senza limatura", _held())
	_strip(_place(_at(SELF) + Vector2(5.0, 0.0)))
	await _frames(3)
	_check(_held() == 1.0 and _done(&"STRIPPED") == 1, "un nemico messo a nudo copre una piastra", [_held(), _deeds])
	_strip(_elite(_at(SELF) + Vector2(0.0, 5.0)))
	await _frames(3)
	_check(_held() == 4.0, "un élite tre", _held())
	_check(absf(_health._guards.get(SELF, 0.0) - 0.12) < 0.001, "ogni piastra toglie il 3% dei colpi", _health._guards.get(SELF, 0.0))
	for k: int in 12:
		_strip(_place(_at(SELF) + Vector2(-5.0, k - 6.0)))
	await _frames(3)
	_check(_held() == 8.0, "ne tiene otto", _held())
	_health.on_monster_struck(SELF, 1.0e6, _file(FLAME).type, true)
	await _frames(4)
	_check(_held() == 0.0, "se va a terra la perde tutta", _held())
	await _stand_up(SELF)
	await _clear()


# Rialza il mostro, se è a terra.
func _stand_up(monster: int) -> void:
	_health._down[monster] = 0
	_health._life[monster] = _health._max_life[monster]
	_health.monster_revived.emit(monster, false)
	await _frames(20)


func _test_gratta() -> void:
	await _calm()
	await _ready_again(SELF)
	var near: int = _place(_at(SELF) + Vector2(2.0, 0.5))
	var far: int = _place(_at(SELF) + Vector2(4.0, -1.0))
	var behind: int = _place(_at(SELF) + Vector2(-3.0, 0.0))
	await _launch(SELF, FIRST, _at(SELF), _at(SELF) + Vector2(5.0, 0.0))
	await _frames(6)
	await _photo("gratta")
	_check(_horde._scrapes._scraped[near] == 2 and _horde._scrapes._scraped[far] == 2 and _horde._scrapes._scraped[behind] == 0, "la leccata lunga gratta due scaglie a tutti quelli davanti", _horde._scrapes._scraped[near])
	_check(_has(near, Horde.STATUS_ARMOR_BROKEN), "e rompe l'armatura", _horde._status[near])
	await _clear()


func _test_rotola() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var by_way: int = _place(from + Vector2(4.0, 0.0))
	var first: int = _place(from + Vector2(9.0, 5.0))
	var second: int = _place(from + Vector2(5.0, 8.0))
	var third: int = _place(from + Vector2(-1.0, 8.0))
	var dressed: int = _place(from + Vector2(9.0, -4.0))
	for i: int in [first, second, third] as Array[int]:
		_strip(i)
	_horde._scrapes._bared.clear()
	_hold(1.0)
	await _launch(SELF, LAST, from, from + Vector2(9.0, 0.0))
	await _frames(12)
	_check(_squad._plates.is_rolling(SELF) and _at(SELF).x > from.x + 1.5, "rotola", _at(SELF) - from)
	await _photo("rotola")
	await _until(func() -> bool: return not _squad._plates.is_rolling(SELF), 240)
	_check(_lost(by_way) > 0.0 and _lost(first) > 0.0 and _lost(second) > 0.0, "ferisce chi trova, poi rimbalza sui nudi", [_lost(by_way), _lost(first), _lost(second)])
	_check(_lost(third) == 0.0 and _lost(dressed) == 0.0, "con una piastra coperta i rimbalzi sono due, e solo sui nudi", [_lost(third), _lost(dressed)])
	_check(_horde._state[first] == Horde.STATE_DOWNED and _horde._state[by_way] != Horde.STATE_DOWNED, "chi è nudo va a terra")
	_check(_held() == 0.0, "la limatura è caduta tutta", _held())
	_check(_at(SELF).distance_to(_horde._pos[second]) < 1.5, "e si ferma dove è arrivato", _at(SELF).distance_to(_horde._pos[second]))
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_carta() -> void:
	for on: bool in [true, false]:
		_give(SELF, "carta_vetrata" if on else "")
		await _calm()
		_stand(SELF, _tamer_at() + Vector2(1.5, 0.0))
		var touching: int = _place(_at(SELF) + Vector2(0.8, 0.0))
		var on_tamer: int = _place(_tamer_at() + Vector2(-0.8, 0.0))
		await _frames(10)
		_check((_horde._scrapes._scraped[touching] == 1) == on and (_horde._scrapes._scraped[on_tamer] == 1) == on, "chi tocca lui o il domatore perde una scaglia" if on else "senza la passiva no", [_horde._scrapes._scraped[touching], _horde._scrapes._scraped[on_tamer]])
		if on:
			for k: int in 13:
				_stand(SELF, _tamer_at() + Vector2(1.5, 0.0))
				await _frames(10)
			_check(_horde._scrapes._scraped[touching] == 2, "una ogni due secondi", _horde._scrapes._scraped[touching])
		await _clear()
	_give(SELF, "")


func _test_conca() -> void:
	for on: bool in [true, false]:
		_give(SELF, "il_suo_posto" if on else "")
		await _calm()
		_stand(SELF, _tamer_at() + Vector2(2.0, 0.0))
		await _frames(2)
		var home: Vector2 = _at(SELF)
		_swap(FERRET_HERE, SELF)
		await _frames(4)
		_check((_squad._plates.hollows.size() == 1) == on, "uscendo scava la conca" if on else "senza la passiva no", _squad._plates.hollows.size())
		if on:
			_stand(FERRET_HERE, home + Vector2(0.3, 0.0))
			await _frames(3)
			_check(_health._sheltered.has(FERRET_HERE) and _health._shelter == 0.5, "chi ci sta dentro prende metà del danno", _health._sheltered)
			await _photo("conca")
			var foe: int = _place(home + Vector2(-2.0, 0.0))
			_stand(FERRET_HERE, home + Vector2(-5.0, 0.0))
			await _frames(3)
			_swap(SELF, FERRET_HERE)
			await _frames(4)
			_check(_squad._plates.is_rolling(SELF) and _squad._plates.hollows.is_empty(), "rientrando ci torna rotolando")
			await _until(func() -> bool: return not _squad._plates.is_rolling(SELF), 120)
			_check(_lost(foe) > 0.0 and _at(SELF).distance_to(home) < 0.6, "travolge chi c'è in mezzo e arriva lì", [_lost(foe), _at(SELF).distance_to(home)])
		await _all_in()
		await _clear()
	_give(SELF, "")


func _test_lima() -> void:
	for on: bool in [true, false]:
		_give(SELF, "mano_di_lima" if on else "")
		await _calm()
		await _ready_again(SELF)
		await _ready_again(FERRET_HERE)
		var foe: int = _place(_at(FERRET_HERE) + Vector2(6.0, 0.0))
		_squad._plates._last = SELF
		_squad._burst_launched = 1
		var rider: HordeRiders.Rider = HordeRiders.Rider.new()
		_squad._plates.rides(FERRET_HERE, rider, false)
		_squad.rider_lent.emit(_file(FLAME), rider)
		_strike_with(foe, FERRET_HERE, FLAME)
		_strike_with(foe, FERRET_HERE, FLAME)
		_check((_horde._scrapes._scraped[foe] == 1) == on, "la mossa subito dopo la sua gratta una scaglia, una volta a testa" if on else "senza la passiva no", _horde._scrapes._scraped[foe])
		await _clear()
	_give(SELF, "")


func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	var foe: int = _place(_at(SELF) + Vector2(5.0, 0.0))
	_hold(3.0)
	await _frames(3)
	await _open_focus()
	await _aim_at(SELF, LAST, _horde._pos[foe])
	await _frames(40)
	await _point_at(_horde._pos[foe])
	await _frames(10)
	_check(_says("Fino a 4 rimbalzi") and _aim._enemy_count == 1, "la mira dice quanti rimbalzi farà", _aim.card_lines())
	await _photo("mira_rotola")
	await _press(&"focus")
	await _frames(120)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	_strip(_place(_at(SELF) + Vector2(5.0, 0.0)))
	await _frames(4)
	_check(evolution._progress[SELF] == 1, "ogni nemico messo a nudo conta per crescere", evolution._progress[SELF])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	evolution._progress.fill(0)
	_hold(0.0)
	_hold(8.0)
	await _frames(4)
	_check(evolution._progress[SELF] == 1, "e poi ogni volta che riempie tutte le piastre", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()
