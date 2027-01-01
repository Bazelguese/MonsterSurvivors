class_name FireflyTest
extends GroupSixLineTest
## La lucciola nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il sesto gruppo, e firme.md): il Lampo, il lampeggio, Spotlight, Lights Out, le tre passive e come evolve.
## Scena: scenes/tests/test_firefly.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, lampo, lampeggio, faro, buio, interruttore, amara, falsa, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "lampo", "lampeggio", "faro", "buio", "interruttore", "amara", "falsa", "mira", "cresce"]
const MY_COUNT: int = 43
const FIRST: String = "signatures/spotlight"
const LAST: String = "signatures/lights_out"


func _file_name() -> String:
	return "lucciola"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


## Accende o spegne la luce, col ritmo che riparte.
func _light(on: bool) -> void:
	if _squad._light.is_lit(SELF) != on:
		_squad._light.turn(SELF)
	_squad._light._left[SELF] = 4.0


func _calm() -> void:
	_squad._light._put_out_fake(SELF)
	await super._calm()
	_light(true)


func _test_lampo() -> void:
	for on: bool in [true, false]:
		await _calm()
		_light(on)
		var spot: Vector2 = _at(SELF) + Vector2(3.0, 0.0)
		var one: int = _place(spot)
		var two: int = _place(spot + Vector2(0.9, 0.3))
		await _base()
		_check(_horde._hp[one] < LIFE and _marked_by(one, "lightning"), "la scintilla prende il più vicino e lascia il segno di Fulmine", _horde._hp[one])
		_check((_horde._hp[two] < LIFE) == on, "a luce accesa anche chi gli è attaccato" if on else "a luce spenta uno solo", _horde._hp[two])
		if on:
			await _photo("lampo")
		await _clear()


func _test_lampeggio() -> void:
	await _calm()
	_check(_held() == 1.0 and _game.get_node("Hud").shown_gauge(SELF) == "Luce accesa", "comincia accesa, e si legge", _game.get_node("Hud").shown_gauge(SELF))
	await _frames(20)
	_check(_wheel.tab_line(SELF) == "luce accesa, ancora 4 s", "nella lista del Focus c'è anche quanto manca", _wheel.tab_line(SELF))
	_check(_squad._ardor_glows[SELF] != null and _squad._ardor_glows[SELF].visible, "la lanterna è accesa")
	await _photo("accesa")
	await _frames(225)
	_check(_held() == 0.0 and _wheel.tab_line(SELF).begins_with("luce spenta"), "dopo quattro secondi si spegne", [_held(), _wheel.tab_line(SELF)])
	await _frames(25)
	_check(not _squad._ardor_glows[SELF].visible, "e la lanterna con lei")
	await _photo("spenta")
	await _frames(220)
	_check(_held() == 1.0, "e poi si riaccende", _held())


func _test_faro() -> void:
	for on: bool in [true, false]:
		await _calm()
		await _ready_again(SELF)
		_light(on)
		var spot: Vector2 = _at(SELF) + Vector2(6.0, 0.0)
		var near: int = _place(spot, LIFE, true)
		var wide: int = _place(spot + Vector2(0.0, _live(SELF, FIRST).radius * 2.0))
		var elite: int = _elite(spot + Vector2(1.0, 0.0))
		await _launch(SELF, FIRST, spot, spot)
		await _frames(3)
		_check(_way(near) == HordeWiles.Way.DAZZLED and _way(elite) == HordeWiles.Way.DAZZLED and _has(near, Horde.STATUS_CHARGED) and _horde._hp[near] == LIFE, "abbaglia e carica, senza ferire", [_way(near), _way(elite), _horde._hp[near]])
		_check((_way(wide) == HordeWiles.Way.DAZZLED) == on, "a luce accesa il cerchio è più largo" if on else "a luce spenta no", _way(wide))
		_check(_signs() == (6 if on else 4), "due stelle girano sulla testa di ognuno", _signs())
		_check((_done(&"DAZZLED_LIT") > 0) == on and _done(&"DAZZLED") == (3 if on else 2), "e si conta con che luce", _deeds)
		if on:
			await _photo("faro")
			_horde._speed[near] = 3.0
			var from: Vector2 = _horde._pos[near]
			await _frames(170)
			_check(_way(elite) == 0 and _way(near) == HordeWiles.Way.DAZZLED, "un élite si riprende in metà tempo", [_way(elite), _way(near)])
			_check(_horde._pos[near].distance_to(from) > 0.1 and _horde._pos[near].distance_to(from) < 3.0, "vaga piano, a caso", _horde._pos[near].distance_to(from))
		await _clear()


func _test_buio() -> void:
	_squad.set_stage(SELF, 2)
	for on: bool in [false, true]:
		await _calm()
		await _ready_again(SELF)
		_light(on)
		var from: Vector2 = _at(SELF)
		for k: int in 20:
			_place(from + Vector2.from_angle(TAU * k / 20.0) * (2.0 + 0.15 * k))
		var far: int = _place(from + Vector2(14.0, 0.0))
		_horde._wiles._dazzle(far, SELF, 4.0, false)
		await _frames(2)
		await _launch(SELF, LAST, from, from)
		await _frames(4)
		await _photo("buio_%s" % ("accesa" if on else "spenta"))
		await _frames(6)
		var hurt: int = range(_horde._count).filter(func(i: int) -> bool: return _horde._hp[i] > 0.0 and _horde._hp[i] < LIFE).size()
		_check(hurt == (8 if on else 16), "otto colpi a luce accesa" if on else "sedici colpi a luce spenta", hurt)
		_check(_horde._hp[far] < LIFE and _has(far, Horde.STATUS_CORRUPTED), "gli abbagliati prima di tutti, anche lontani; e restano corrotti", _horde._hp[far])
		await _clear()
	_squad.set_stage(SELF, 0)


func _test_interruttore() -> void:
	for on: bool in [true, false]:
		_give(SELF, "interruttore" if on else "")
		await _calm()
		await _ready_again(SELF)
		_light(true)
		_squad._light._left[SELF] = 2.0
		var spot: Vector2 = _at(SELF) + Vector2(4.0, 0.0)
		await _launch(SELF, FIRST, spot, spot)
		_check((_held() == 0.0) == on, "ogni sua mossa rovescia la luce" if on else "senza la passiva no", _held())
		if on:
			_check(_squad._light.left_of(SELF) > 3.8, "e il ritmo riparte", _squad._light.left_of(SELF))
		await _clear()
	_give(SELF, "")


func _test_amara() -> void:
	_give(SELF, "luce_amara")
	var attacks: EliteAttacks = _game.get_node("EliteAttacks")
	await _calm()
	attacks._elites[77] = {"pos": Vector2.ZERO}
	_squad._last_striker = 77
	_squad.on_monster_struck(SELF, 1.0, null, true)
	attacks._monster_pos = PackedVector2Array([Vector2(5.0, 0.0), Vector2(6.0, 0.0), Vector2(20.0, 0.0)])
	_check(attacks._shuns(77, SELF) and attacks._shuns(77, FERRET_HERE) and not attacks._shuns(77, JELLY_HERE), "un élite che la colpisce accesa non mira più lei né chi le sta accanto", [attacks._bitter])
	_check(attacks._nearest_outside(77, Vector2.ZERO) == JELLY_HERE, "e cerca chi è fuori dalla luce")
	attacks._elites.erase(77)
	attacks._bitter.clear()
	_light(false)
	attacks._elites[77] = {"pos": Vector2.ZERO}
	_squad.on_monster_struck(SELF, 1.0, null, true)
	_check(not attacks._shuns(77, SELF), "a luce spenta no")
	attacks._elites.erase(77)
	_give(SELF, "")
	await _clear()


func _test_falsa() -> void:
	_give(SELF, "falsa_luce")
	await _calm()
	var near: int = _place(_at(SELF) + Vector2(3.0, 0.0))
	_light(false)
	await _frames(4)
	_check(_has_bait(HordeWiles.Bait.LIGHT) and _way(near) == HordeWiles.Way.BAITED, "spegnendosi lascia una luce finta, e i vicini ci vanno", [_horde._wiles.lures.size(), _way(near)])
	await _photo("falsa")
	_light(true)
	await _frames(4)
	_check(not _has_bait(HordeWiles.Bait.LIGHT) and _way(near) == 0, "finché non si riaccende", _horde._wiles.lures.size())
	_give(SELF, "")
	await _clear()


func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	_give(SELF, "interruttore")
	await _calm()
	await _ready_again(SELF)
	for k: int in 18:
		_place(_at(SELF) + Vector2.from_angle(TAU * k / 18.0) * 3.0)
	await _frames(4)
	await _open_focus()
	_squad._light._left[SELF] = 50.0
	await _aim_at(SELF, LAST, _at(SELF))
	await _frames(10)
	_check(_aim._enemy_count == 8 and _says("a luce accesa: 8 colpi"), "a luce accesa la mira ne segna otto", [_aim._enemy_count, _aim.card_lines()])
	await _aim_at(SELF, FIRST, _at(SELF) + Vector2(3.0, 0.0))
	await _frames(6)
	await _confirm()
	await _frames(6)
	await _aim_at(SELF, LAST, _at(SELF))
	await _frames(10)
	_check(_aim._enemy_count == 16 and _says("a luce spenta: 16 colpi"), "con Interruttore, dopo un'altra sua mossa, sedici", [_aim._enemy_count, _aim.card_lines()])
	await _press(&"focus")
	await _frames(240)
	_give(SELF, "")
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	await _ready_again(SELF)
	var before: int = evolution._progress[SELF]
	var spot: Vector2 = _at(SELF) + Vector2(5.0, 0.0)
	_place(spot)
	_place(spot + Vector2(1.0, 0.0))
	await _launch(SELF, FIRST, spot, spot)
	await _frames(4)
	_check(evolution._progress[SELF] == before + 2, "chi abbaglia a luce accesa conta per crescere", evolution._progress[SELF] - before)
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
