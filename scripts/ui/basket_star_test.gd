class_name BasketStarTest
extends GroupTwelveLineTest
## La stella canestro nella partita (il dodicesimo gruppo di docs/nuovo_sistema/): le bocche che afferrano, i regali, la
## fame, gli élite, With Open Arms, Bite Off More Than You Can Chew, le tre passive e come evolve.
## Scena: scenes/tests/test_basket_star.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, presa, regali, fame, elite, rete, boccone, buongustaia, morsetto, quarta, mira, cresce, sella
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "presa", "regali", "fame", "elite", "rete", "boccone", "buongustaia", "morsetto", "quarta", "mira", "cresce", "sella"]
const MY_COUNT: int = 74
const FIRST: String = "signatures/with_open_arms"
const LAST: String = "signatures/bite_off_more_than_you_can_chew"

var _focus: Array[float] = []
var _paid: Array[int] = []


func _file_name() -> String:
	return "stella_canestro"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _run() -> void:
	var squad: Squad = _game.get_node("Squad")
	squad.focus_granted.connect(func(amount: float) -> void: _focus.append(amount))
	squad.life_paid.connect(func(monster: int, _share: float, _of_now: bool) -> void: _paid.append(monster))
	await super._run()


func _stage(n: int) -> void:
	await super._stage(n)
	_focus.clear()
	_paid.clear()


func _gift(kind: int) -> Array:
	return _told(&"gifts").filter(func(gift: Array) -> bool: return gift[1] == kind)


func _held_uids() -> Array:
	return _horde._mouths.grips.map(func(grip: HordeMouths.Grip) -> int: return grip.uid)


func _still(i: int) -> bool:
	return _has(i, Horde.STATUS_STUN) and _has(i, Horde.STATUS_CORRUPTED)


func _test_presa() -> void:
	await _stage(0)
	var near: int = _place(_at(SELF) + Vector2(3.0, 0.0))
	var other: int = _place(_at(SELF) + Vector2(0.0, 4.0))
	var far: int = _place(_at(SELF) + Vector2(0.0, -14.0))
	await _base()
	_check(_held_uids() == [_horde._uid[near]] and _still(near), "una bocca sola: afferra il più vicino, che resta fermo e corrotto", _held_uids())
	_check(_lost(near) > 0.0 and _lost(other) == 0.0 and _lost(far) == 0.0 and _marked_by(near, "corruption"), "lo morde, e lascia il segno di Corruzione", [_lost(near), _lost(other)])
	_check(_squad.glimpses.arms.size() == 1 and _squad.glimpses.mouths[SELF][0][2] and _held() == 1.0, "si vede il braccio che tiene", _squad.glimpses.arms)
	await _photo("presa")
	var before: float = _lost(near)
	await _base()
	_check(_lost(near) > before and _held_uids().size() == 1 and _lost(other) == 0.0, "poi continua a mangiare lui", _held_uids())
	await _frames(370)
	_check(_held_uids().is_empty() and not _has(near, Horde.STATUS_STUN) and _done(&"GIFTS_LEFT") == 0, "dopo sei secondi lo lascia, e senza regalo", _held_uids())
	await _base()
	_check(_held_uids() == [_horde._uid[other]], "e ne prende un altro", _held_uids())
	await _stage(2)
	for n: int in 5:
		_place(_at(SELF) + Vector2.from_angle(TAU * n / 5.0) * 4.0)
	await _base()
	_check(_held_uids().size() == 3 and _held() == 3.0, "da grande tre bocche, ognuna per conto suo", _held_uids())
	await _photo("tre_bocche")
	_squad._world_positions[SELF] += Vector2(30.0, 0.0)
	_horde._mouths.eaters[SELF].at += Vector2(30.0, 0.0)
	_horde._mouths.advance(0.02)
	_check(_held_uids().is_empty(), "se si allontana li lascia", _held_uids())
	await _stage(0)
	_place(_at(SELF) + Vector2(3.0, 0.0))
	await _base()
	_wound(SELF, 5.0)
	await _frames(3)
	_check(_held_uids().is_empty() and not _squad.glimpses.mouths.has(SELF), "e se va a terra", _held_uids())
	_health._revive(SELF, false)
	await _stage(0)


# La bocca mouth tiene un nemico, che cade.
func _meal(mouth: int, state: String = "") -> void:
	var i: int = _place(_at(SELF) + Vector2(3.0, 0.0))
	_horde._mouths._take(SELF, mouth, i, _horde._mouths.eaters[SELF], 6.0, null)
	if state != "":
		_dose(i, state)
	await _frames(1)
	_kill(i)
	await _frames(2)


func _test_regali() -> void:
	await _stage(2)
	_wound(JELLY_HERE, 0.4)
	_wound(FERRET_HERE, 0.1)
	await _frames(2)
	var before: float = _life(JELLY_HERE)
	await _meal(0)
	_check(_near(_life(JELLY_HERE) - before, 0.04, 0.005) and _gift(0).size() == 1 and _gift(0)[0][3] == JELLY_HERE, "la prima bocca cura chi ha meno vita", [_life(JELLY_HERE) - before, _told(&"gifts")])
	_check(_done(&"EATEN") == 1 and _done(&"GIFTS_LEFT") == 1, "conta chi ha mangiato, e il regalo", _deeds)
	await _meal(1)
	_check(_focus == [4.0], "la seconda dà Focus", _focus)
	var slot: int = _slot(FERRET_HERE, _mate_moves()[0]) if not _mate_moves().is_empty() else 0
	for k: int in _squad._cooldown_left.size():
		_squad._cooldown_left[k] = 0.0
	_squad._cooldown_left[slot] = 9.0
	var wait: float = _squad._cooldown_left[slot]
	await _meal(2)
	_check(_squad._cooldown_left[slot] < wait - 0.95 and _squad._cooldown_left[slot] > wait - 1.3 and _gift(2)[0][3] == FERRET_HERE, "la terza toglie un secondo alla mossa di un compagno", [_squad._cooldown_left[slot], _told(&"gifts")])
	_squad._cooldown_left[slot] = 0.0
	await _stage(0)


func _test_fame() -> void:
	await _stage(0)
	var where: Vector2 = _squad._world_positions[SELF]
	_check(_squad.glimpses.mouths[SELF][0][0] < 0.1, "comincia sazia", _squad.glimpses.mouths)
	await _frames(300)
	_check(_squad.glimpses.mouths[SELF][0][0] > 0.5 and _paid.is_empty(), "se non trova nessuno la fame sale", _squad.glimpses.mouths)
	await _frames(190)
	var nearest: int = FERRET_HERE if _at(FERRET_HERE).distance_to(where) < _at(JELLY_HERE).distance_to(where) else JELLY_HERE
	_check(_paid == [nearest], "a otto secondi morde il compagno più vicino", [_paid, nearest])
	_check(_life(nearest) > 0.9 and _life(nearest) < 1.0 and _told(&"nibbles").any(func(bite: Array) -> bool: return bite[2] == nearest), "è un graffio", _life(nearest))
	_squad._mouths.of(SELF)[0].hunger = 7.9
	_wound(nearest, _life(nearest) - 0.01)
	await _frames(12)
	_check(not _squad._is_down(nearest), "e non manda mai a terra", _life(nearest))
	_health.on_squad_healed()
	_paid.clear()
	_squad._mouths.of(SELF)[0].hunger = 7.9
	for mate: int in [FERRET_HERE, JELLY_HERE]:
		_squad._world_positions[mate] += Vector2(40.0, 0.0)
	_squad._mouths.advance(0.2)
	_check(_paid == [SELF], "se è sola morde sé stessa", _paid)
	await _frames(20)
	_paid.clear()
	_squad._mouths.of(SELF)[0].hunger = 7.5
	_place(_at(SELF) + Vector2(3.0, 0.0))
	await _base()
	await _frames(60)
	_check(_paid.is_empty() and _squad.glimpses.mouths[SELF][0][0] == 0.0, "finché tiene qualcuno non ha fame", _squad.glimpses.mouths)
	await _clear()
	await _stage(0)


func _test_elite() -> void:
	await _stage(0)
	var big: int = _elite(_at(SELF) + Vector2(3.0, 0.0))
	await _base()
	_check(_held_uids().is_empty() and _lost(big) > 0.0 and not _has(big, Horde.STATUS_STUN), "un élite non lo tiene: lo morde", _held_uids())
	_check(_squad.glimpses.mouths[SELF][0][3] > 0.0 and _squad.glimpses.mouths[SELF][0][0] < 0.1, "e intanto non ha fame", _squad.glimpses.mouths)
	for n: int in 4:
		await _base()
	_check(_done(&"GIFTS_LEFT") == 1, "ogni cinque morsi un regalo", _deeds)
	_place(_at(SELF) + Vector2(5.0, 0.0))
	await _base()
	_check(_held_uids().size() == 1, "ma se c'è un nemico normale prende lui", _held_uids())
	await _clear()
	await _stage(0)


func _test_rete() -> void:
	await _stage(1)
	await _ready_again(SELF)
	var at: Vector2 = _at(SELF)
	var inside: PackedInt32Array = PackedInt32Array()
	for n: int in 6:
		inside.append(_horde._uid[_place(at + Vector2.from_angle((n - 2.5) * 0.2) * 4.0)])
	var behind: int = _horde._uid[_place(at + Vector2(-3.0, 0.0))]
	await _launch(SELF, FIRST, at, at + Vector2(6.0, 0.0))
	await _frames(3)
	_check(Array(inside).all(func(uid: int) -> bool: return _still(_index(uid))) and not _still(_index(behind)), "chi è nella rete resta preso, fermo e corrotto", _held_uids())
	_check(_lost(_index(inside[0])) == 0.0 and _squad.glimpses.nets.size() == 1 and _combat._nets == 1, "ancora nessun morso; e la rete è una cosa sul campo", _squad.glimpses.nets)
	await _photo("rete")
	var late: PackedInt32Array = PackedInt32Array()
	for n: int in 3:
		late.append(_horde._uid[_place(at + Vector2.from_angle((n - 1) * 0.3) * 5.5)])
	var big: int = _horde._uid[_elite(at + Vector2(3.0, 1.0))]
	await _frames(3)
	_check(_held_uids().size() == 8, "chi ci entra dopo anche, fino a otto", _held_uids().size())
	_check(_has(_index(big), Horde.STATUS_SLOW) and not _has(_index(big), Horde.STATUS_STUN), "un élite rallenta e basta")
	await _frames(280)
	_check(_squad.glimpses.nets.size() == 1 and _still(_index(inside[0])), "per cinque secondi", _squad.glimpses.nets)
	await _frames(60)
	_check(_squad.glimpses.nets.is_empty() and _held_uids().is_empty(), "poi si chiude e li lascia", _held_uids())
	var bite: float = _lost(_index(inside[0]))
	_check(bite > 0.0 and _lost(_index(behind)) == 0.0 and _told(&"bites").filter(func(one: Array) -> bool: return one[2].distance_to(_horde._pos[_index(inside[0])]) < 0.1).size() == 2, "due bocche, due morsi a testa", [bite, _told(&"bites").size()])
	await _clear()
	await _ready_again(SELF)
	_place(at + Vector2(4.0, 0.0), 1.0)
	_deeds.clear()
	await _launch(SELF, FIRST, at, at + Vector2(6.0, 0.0))
	await _frames(330)
	_check(_done(&"EATEN") == 1 and _done(&"GIFTS_LEFT") == 1, "chi cade mentre si chiude è un pasto", _deeds)
	await _clear()
	await _stage(0)


func _test_boccone() -> void:
	await _stage(2)
	await _ready_again(SELF)
	var at: Vector2 = _at(SELF)
	_place(at + Vector2(0.0, 3.0))
	await _base()
	_check(not _held_uids().is_empty(), "prima ha qualcuno", _held_uids())
	var big: int = _horde._uid[_elite(at + Vector2(5.0, 0.0))]
	await _launch(SELF, LAST, at + Vector2(5.0, 0.0), at + Vector2(5.0, 0.0))
	await _frames(2)
	var first: float = _lost(_index(big))
	_check(_held_uids().is_empty() and first > 0.0, "lasciano tutto e si buttano su uno", [_held_uids(), first])
	await _frames(17)
	var second: float = _lost(_index(big)) - first
	await _photo("boccone")
	await _frames(20)
	var third: float = _lost(_index(big)) - first - second
	_check(second > first * 1.2 and third > second, "tre morsi, sempre più forti", [first, second, third])
	_check(_squad.glimpses.mouths[SELF].all(func(mouth: Array) -> bool: return mouth[1] > 0.9), "se non cade hanno la bocca piena", _squad.glimpses.mouths)
	await _base()
	_check(_held_uids().is_empty(), "e non prendono nessuno", _held_uids())
	await _frames(200)
	_check(_squad.glimpses.mouths[SELF][0][0] > 0.35, "mentre la fame corre", _squad.glimpses.mouths)
	await _frames(170)
	await _base()
	_check(not _held_uids().is_empty() and _squad.glimpses.mouths[SELF][0][1] == 0.0, "dopo sei secondi tornano a mangiare", _squad.glimpses.mouths)
	await _clear()
	await _stage(2)
	await _ready_again(SELF)
	_place(at + Vector2(5.0, 0.0), 30.0)
	_wound(JELLY_HERE, 0.4)
	await _frames(2)
	var before: float = _life(JELLY_HERE)
	_focus.clear()
	_deeds.clear()
	_forget(&"gifts")
	await _launch(SELF, LAST, at + Vector2(5.0, 0.0), at + Vector2(5.0, 0.0))
	await _frames(40)
	_check(_done(&"GIFTS_LEFT") == 3 and _done(&"EATEN") == 1, "se cade arrivano tutti e tre i regali", _deeds)
	_check(_focus == [8.0] and _near(_life(JELLY_HERE) - before, 0.08, 0.01), "doppi", [_focus, _life(JELLY_HERE) - before])
	_check(_squad.glimpses.mouths[SELF].all(func(mouth: Array) -> bool: return mouth[1] == 0.0), "e le bocche sono libere", _squad.glimpses.mouths)
	await _clear()
	await _stage(0)


func _test_buongustaia() -> void:
	for on: bool in [true, false]:
		_give(SELF, "buongustaia" if on else "")
		await _stage(2)
		await _meal(1, "fire")
		_check(_focus == ([8.0] if on else [4.0]), "chi aveva addosso uno stato vale il doppio" if on else "senza la passiva no", _focus)
		if on:
			_focus.clear()
			await _meal(1)
			_check(_focus == [4.0], "la corruzione delle bocche non conta", _focus)
	_give(SELF, "")
	await _stage(0)


func _test_morsetto() -> void:
	for on: bool in [true, false]:
		_give(SELF, "solo_un_morsetto" if on else "")
		await _stage(0)
		_squad._mouths.of(SELF)[0].hunger = 7.95
		await _frames(8)
		var who: int = _paid[0] if not _paid.is_empty() else -1
		_check(who >= 0 and _near(_squad._boost_multiplier(who, MonsterData.Stat.POWER), 1.3 if on else 1.0, 0.01), "chi viene morso si arrabbia: +30% di danno" if on else "senza la passiva no", [_paid, _squad._boost_multiplier(maxi(who, 0), MonsterData.Stat.POWER)])
		if on:
			await _frames(370)
			_check(_near(_squad._boost_multiplier(who, MonsterData.Stat.POWER), 1.0, 0.01), "per sei secondi", _squad._boost_multiplier(who, MonsterData.Stat.POWER))
	_give(SELF, "")
	await _stage(0)


func _test_quarta() -> void:
	for on: bool in [true, false]:
		_give(SELF, "la_quarta_bocca" if on else "")
		await _stage(0)
		_check(_squad.glimpses.fourth_ready[SELF] == on, "è pronta" if on else "senza la passiva no")
		var at: Vector2 = _at(SELF)
		var near: int = _place(at + Vector2(0.0, 3.0), LIFE, true)
		var big: int = _elite(at + Vector2(6.0, 0.0))
		await _frames(4)
		_check(_lost(big) == 0.0, "da lontano niente", _lost(big))
		_horde._pos[big] = at + Vector2(1.2, 0.0)
		await _frames(4)
		_check((_lost(big) > 40.0) == on, "un élite che le arriva addosso prende un morso enorme" if on else "e niente morso", _lost(big))
		_check(_has(near, Horde.STATUS_TERROR) == on, "e i nemici attorno scappano" if on else "e nessuno scappa")
		if on:
			await _photo("quarta")
			_check(not _told(&"fourth_bites").is_empty() and not _squad.glimpses.fourth_ready[SELF], "una volta al minuto", _squad._mouths._rest)
			var before: float = _lost(big)
			await _frames(20)
			_check(_lost(big) == before, "la seconda no", _lost(big))
		await _clear()
	_give(SELF, "")
	await _stage(0)


func _test_mira() -> void:
	await _stage(2)
	await _ready_again(SELF)
	await _frames(2)
	var at: Vector2 = _at(SELF)
	_check(_promise(LAST, at).note.contains("3 morsi: in tutto"), "la mira dice quanti morsi e quanto danno fa", _promise(LAST, at).note)
	_check(_promise(FIRST, at).note.contains("ne tiene 8"), "e quanti ne tiene la rete", _promise(FIRST, at).note)
	for n: int in 3:
		_place(at + Vector2.from_angle((n - 1) * 0.4) * 4.0)
	_place(at + Vector2(-4.0, 0.0))
	await _open_focus()
	await _settle_aim(SELF, FIRST, at + Vector2(5.0, 0.0))
	_check(_aim._enemy_count == 3, "conta chi sta nella rete", _aim._enemy_count)
	await _photo("mira")
	await _press(&"focus")
	await _frames(120)
	await _clear()
	await _stage(0)


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _stage(0)
	await _meal(0)
	_check(evolution._progress[SELF] == 1, "ogni pasto conta per crescere", evolution._progress[SELF])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	evolution._progress.fill(0)
	await _frames(2)
	await _meal(1)
	_check(evolution._progress[SELF] == 1, "e poi i regali", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_sella() -> void:
	await _stage(2)
	await _ride(SELF)
	_place(_at(SELF) + Vector2(3.0, 0.0))
	await _frames(4)
	await _base()
	_check(_held_uids().size() == 1, "in sella le bocche mangiano lo stesso", _held_uids())
	await _ride(-1)
	_swap(FERRET_HERE, SELF)
	await _frames(5)
	_check(_held_uids().is_empty() and not _squad.glimpses.mouths.has(SELF), "in riserva lascia tutti", _held_uids())
	_paid.clear()
	await _frames(520)
	_check(_paid.is_empty(), "e di là non morde nessuno", _paid)
	await _all_in()
	await _stage(0)
	await _clear()


# Quello che è appena successo: chi lo disegna lo toglie dall'elenco, ma ricorda cosa ha mostrato.
func _told(what: StringName) -> Array:
	var shown: Array = _squad._glimpse_view.seen_of(what) if _squad._glimpse_view != null else []
	return shown + (_squad.glimpses.get(what) as Array)


func _forget(what: StringName) -> void:
	(_squad.glimpses.get(what) as Array).clear()
	if _squad._glimpse_view != null:
		_squad._glimpse_view.seen.erase(what)
