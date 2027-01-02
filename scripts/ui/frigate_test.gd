class_name FrigateTest
extends GroupTenLineTest
## La fregata nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il decimo gruppo, e firme.md): la picchiata, la
## sacca, Daylight Robbery, Cough It Up, le tre passive e come evolve.
## Scena: scenes/tests/test_frigate.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, picchiata, sacca, furto, elite, oggetti, soffio, volo, trabocca, passamano, mira, cresce, sella
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "picchiata", "sacca", "furto", "elite", "oggetti", "soffio", "volo", "trabocca", "passamano", "mira", "cresce", "sella"]
const MY_COUNT: int = 45
const FIRST: String = "signatures/daylight_robbery"
const LAST: String = "signatures/cough_it_up"
const WET: String = "water/sea_spray"


func _file_name() -> String:
	return "fregata"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT, WET]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


## I nomi di quello che ha in gola, dal più vecchio.
func _throat() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for type: TypeData in _squad._pouch.of(SELF):
		out.append(type.resource_path.get_file().get_basename())
	return out


func _gulp(names: PackedStringArray) -> void:
	for name: String in names:
		_horde._pouch.gulp(SELF, load("res://data/types/%s.tres" % name))


# Un nemico con quegli stati cade in at.
func _falls(at: Vector2, names: PackedStringArray) -> void:
	var i: int = _place(at)
	for name: String in names:
		_dose(i, name)
	_kill(i)
	await _frames(3)


func _test_picchiata() -> void:
	await _stage(0)
	var plain: int = _place(_tamer_at() + Vector2(2.0, 0.0))
	var wet: int = _place(_tamer_at() + Vector2(0.0, 5.0))
	_dose(wet, "water")
	await _base()
	await _frames(20)
	_check(_lost(wet) > 0.0 and _lost(plain) == 0.0, "scende su chi ha più stati", [_lost(wet), _lost(plain)])
	_check(_marked_by(wet, "fire"), "lascia il segno di Fuoco")
	_check(_at(SELF).distance_to(_horde._pos[wet]) > 1.0, "poi torna a girare", _at(SELF).distance_to(_horde._pos[wet]))
	await _clear()
	var row: PackedInt32Array = PackedInt32Array()
	for n: int in 4:
		row.append(_place(_tamer_at() + Vector2(4.0 + 0.15 * n, 0.15 * n)))
	await _base()
	await _frames(20)
	var hit: int = Array(row).filter(func(i: int) -> bool: return _lost(i) > 0.0).size()
	_check(hit == 2, "al più due alla volta", hit)
	await _clear()


func _test_sacca() -> void:
	await _stage(0)
	await _falls(_at(SELF) + Vector2(3.0, 0.0), ["water"])
	_check(_throat() == PackedStringArray(["water"]) and _held() == 1.0, "chi cade vicino le lascia il suo stato", _throat())
	await _falls(_at(SELF) + Vector2(3.0, 0.0), ["fire"])
	_check(_throat().size() == 1, "il Fuoco no: è suo", _throat())
	await _falls(_at(SELF) + Vector2(12.0, 0.0), ["earth"])
	_check(_throat().size() == 1, "da lontano no", _throat())
	await _falls(_at(SELF) + Vector2(3.0, 0.0), ["lightning"])
	await _falls(_at(SELF) + Vector2(3.0, 0.0), ["nature"])
	_check(_throat() == PackedStringArray(["water", "lightning"]), "allo stadio 1 ne tiene due, tutti diversi", _throat())
	_check(_done(&"STATES_STOLEN") == 2, "a gola piena non prende più niente", _deeds)
	await _falls(_at(SELF) + Vector2(3.0, 0.0), ["water"])
	_check(_throat() == PackedStringArray(["lightning", "water"]) and _done(&"STATES_STOLEN") == 3, "uno che ha già riparte da capo, ed è rubato lo stesso", _throat())
	await _stage(2)
	_gulp(["water", "earth", "metal", "air"])
	await _frames(2)
	_check(_throat().size() == 4 and _done(&"FULL_POUCH") == 1, "allo stadio 3 ne tiene quattro", _throat())
	_squad.set_stage(SELF, 0)
	await _frames(3)
	await _calm()


func _test_furto() -> void:
	await _stage(0)
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var wet: int = _place(from + Vector2(5.0, 0.0), LIFE, true)
	_dose(wet, "water")
	var off: int = _place(from + Vector2(5.0, 4.0), LIFE, true)
	_dose(off, "earth")
	await _launch(SELF, FIRST, from, from + Vector2(13.0, 0.0))
	await _frames(3)
	await _photo("furto")
	_check(_throat() == PackedStringArray(["water"]), "copia gli stati di chi tocca", _throat())
	_check(_has(wet, Horde.STATUS_SLOW), "senza toglierli")
	_check(_lost(wet) > 0.0 and _has(wet, Horde.STATUS_BURN), "e gli dà fuoco", _lost(wet))
	await _clear()


func _test_elite() -> void:
	await _stage(0)
	await _ready_again(SELF)
	for n: int in 2:
		var from: Vector2 = _at(SELF)
		var elite: int = _elite(from + Vector2(5.0, 0.0))
		_horde._in_charge[_horde._elite_id[elite]] = true
		await _launch(SELF, FIRST, from, from + Vector2(13.0, 0.0))
		await _frames(2)
		if n == 0:
			_check(_has(elite, Horde.STATUS_STUN) and _squad._bell_view != null and _squad._bell_view.loot_shown() == 1, "a un élite che carica ruba il colpo", _horde._status[elite])
		else:
			_check(not _has(elite, Horde.STATUS_STUN), "una volta ogni venti secondi", _horde._pouch._rob_rest)
		await _clear()
		await _ready_again(SELF)
	_horde._pouch.clear()
	var calm: int = _elite(_at(SELF) + Vector2(5.0, 0.0))
	await _launch(SELF, FIRST, _at(SELF), _at(SELF) + Vector2(13.0, 0.0))
	await _frames(2)
	_check(not _has(calm, Horde.STATUS_STUN) and _horde._pouch._rob_rest.is_empty(), "a chi non carica non ruba niente")
	await _clear()


func _test_oggetti() -> void:
	await _stage(0)
	await _ready_again(SELF)
	var pickups: Pickups = _game.get_node(^"Pickups")
	var from: Vector2 = _at(SELF)
	pickups.on_item_drop_requested(from + Vector2(8.0, 0.5), SELF, Color.WHITE)
	pickups.on_item_drop_requested(from + Vector2(8.0, 6.0), SELF, Color.WHITE)
	var before: int = pickups._positions.size()
	await _launch(SELF, FIRST, from, from + Vector2(13.0, 0.0))
	await _frames(5)
	_check(pickups._positions.size() == before - 1, "gli oggetti sulla strada arrivano a te, gli altri restano", pickups._positions.size())
	pickups.on_items_cleared(SELF)
	await _clear()


func _test_soffio() -> void:
	await _stage(2)
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var row: PackedInt32Array = PackedInt32Array()
	for n: int in 5:
		row.append(_place(from + Vector2(3.0 + 0.5 * n, -1.0 + 0.5 * n), LIFE, true))
	await _launch(SELF, LAST, from, from + Vector2(7.0, 0.0))
	await _frames(2)
	var plain: float = _lost(row[0])
	_check(plain > 0.0 and _has(row[0], Horde.STATUS_BURN), "un soffio che brucia", plain)
	await _clear()
	await _ready_again(SELF)
	_gulp(["water", "metal", "air"])
	row.clear()
	for n: int in 5:
		row.append(_place(from + Vector2(3.0 + 0.5 * n, -1.0 + 0.5 * n), LIFE, true))
	await _launch(SELF, LAST, from, from + Vector2(7.0, 0.0))
	await _frames(2)
	await _photo("soffio")
	_check(_has(row[0], Horde.STATUS_BURN) and _has(row[0], Horde.STATUS_SLOW) and _has(row[0], Horde.STATUS_ARMOR_BROKEN) and _has(row[0], Horde.STATUS_CONFUSED), "chi ci sta prende tutti gli stati che aveva in gola", _horde._status[row[0]])
	_check(_near(_lost(row[0]) / plain, 1.9, 0.03), "e ognuno lo rende più forte", _lost(row[0]) / plain)
	_check(_throat().is_empty() and _held() == 0.0, "poi la gola è vuota", _throat())
	_check(_done(&"RICH_BREATHS") == 1, "cinque nemici con tre stati: conta", _deeds)
	await _clear()


func _test_volo() -> void:
	for on: bool in [true, false]:
		_give(SELF, "dorme_in_volo" if on else "")
		await _stage(0)
		_swap(FERRET_HERE, SELF)
		await _frames(3)
		await _falls(_tamer_at() + Vector2(3.0, 0.0), ["water"])
		_check((_throat().size() == 1) == on, "anche dalla riserva prende da chi cade vicino a te" if on else "senza la passiva no", _throat())
		await _all_in()
	_give(SELF, "")


func _test_trabocca() -> void:
	for on: bool in [true, false]:
		_give(SELF, "trabocca" if on else "")
		await _stage(0)
		_gulp(["water", "metal"])
		var foe: int = _place(_at(SELF) + Vector2(3.0, 0.0))
		var big: int = _elite(_at(SELF) + Vector2(4.0, 0.0))
		_gulp(["air"])
		await _frames(3)
		_check(_throat() == (PackedStringArray(["metal", "air"]) if on else PackedStringArray(["water", "metal"])), "a gola piena il più vecchio lascia il posto" if on else "senza la passiva il nuovo resta fuori", _throat())
		_check(_has(big, Horde.STATUS_SLOW) == on and not _has(foe, Horde.STATUS_SLOW), "e cade sul più grosso" if on else "e non cade niente", [_horde._status[big], _horde._status[foe]])
		await _clear()
	_give(SELF, "")


func _test_passamano() -> void:
	for on: bool in [true, false]:
		_give(SELF, "passamano" if on else "")
		await _stage(2)
		await _ready_again(SELF)
		await _ready_again(FERRET_HERE)
		var from: Vector2 = _at(SELF)
		var foe: int = _place(from + Vector2(4.0, 0.0), LIFE, true)
		# Due mosse in coda insieme: la seconda è la sua.
		_launched.clear()
		_squad.on_technique_confirmed(_slot(FERRET_HERE, WET), _at(FERRET_HERE), _at(FERRET_HERE))
		_squad.on_technique_confirmed(_slot(SELF, LAST), from, from + Vector2(7.0, 0.0))
		await _until(func() -> bool: return _launched.size() == 1)
		_horde._status[foe] = 0
		await _until(func() -> bool: return _launched.size() == 2)
		await _frames(2)
		_check(_has(foe, Horde.STATUS_SLOW) == on, "nella raffica prende lo stato della mossa prima, e lo sputa" if on else "senza la passiva no", _horde._status[foe])
		await _clear()
	_give(SELF, "")


func _test_mira() -> void:
	await _stage(2)
	await _ready_again(SELF)
	_gulp(["water", "metal"])
	var foe: int = _place(_at(SELF) + Vector2(4.0, 0.0))
	await _open_focus()
	await _settle_aim(SELF, LAST, _horde._pos[foe])
	_check(_says("in gola: Acqua, Metallo"), "la mira dice cosa ha in gola", _aim.card_lines())
	await _photo("mira_soffio")
	await _press(&"focus")
	await _frames(120)
	_horde._pouch.clear()
	await _frames(3)
	await _open_focus()
	await _settle_aim(SELF, LAST, _horde._pos[foe])
	_check(_says("la gola è vuota"), "e quando è vuota", _aim.card_lines())
	await _press(&"focus")
	await _frames(120)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _stage(0)
	_gulp(["water"])
	await _frames(3)
	_check(evolution._progress[SELF] == 1, "ogni stato rubato conta per crescere", evolution._progress[SELF])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	evolution._progress.fill(0)
	_horde._notes.count(&"RICH_BREATHS", SELF, 1)
	await _frames(3)
	_check(evolution._progress[SELF] == 1, "e poi i soffi ricchi", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_sella() -> void:
	await _stage(1)
	await _ride(SELF)
	var near: int = _place(_at(SELF) + Vector2(1.6, 0.0))
	await _base()
	await _frames(3)
	_check(_lost(near) > 0.0, "in sella colpisce chi ha addosso", _lost(near))
	_check(_at(SELF).distance_to(_tamer_at()) < 1.0, "senza portarsi via il domatore", _at(SELF).distance_to(_tamer_at()))
	await _ride(-1)
	await _stage(0)
	await _clear()
