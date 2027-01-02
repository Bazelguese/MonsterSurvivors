class_name KangarooRatTest
extends GroupElevenLineTest
## Il ratto canguro nella partita (l'undicesimo gruppo di docs/nuovo_sistema/): la fila di rimbalzi, la sventagliata e il
## fiato, Bite the Dust, By Leaps and Bounds, le tre passive e come evolve.
## Scena: scenes/tests/test_kangaroo_rat.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, fila, lontano, fiato, elite, coda, polvere, passi, tamburo, compagni, vuoto, mira, cresce, sella
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "fila", "lontano", "fiato", "elite", "coda", "polvere", "passi", "tamburo", "compagni", "vuoto", "mira", "cresce", "sella"]
const MY_COUNT: int = 64
const FIRST: String = "signatures/bite_the_dust"
const LAST: String = "signatures/by_leaps_and_bounds"

# Che cosa è successo nella fila: [quanti rimbalzi, dove, quanto in alto, il compagno], e gli atterraggi [dove, raggio].
var _hops_seen: Array[Array] = []
var _ends: Array[Array] = []


func _file_name() -> String:
	return "ratto_canguro"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _calm() -> void:
	if not _horde.row_hopped.is_connected(_saw_hop):
		_horde.row_hopped.connect(_saw_hop)
		_horde.row_ended.connect(func(monster: int, at: Vector2, radius: float) -> void: if monster == SELF: _ends.append([at, radius]))
	_hops_seen.clear()
	_ends.clear()
	await super._calm()
	_come_back()
	await _frames(2)


func _saw_hop(monster: int, hops: int, at: Vector2, lift: float, mate: int) -> void:
	if monster == SELF:
		_hops_seen.append([hops, at, lift, mate])


func _is_up() -> bool:
	return _squad._hopper.is_up(SELF)


# Di nuovo accanto al domatore: l'ultima fila può averlo portato lontano.
func _come_back() -> void:
	_squad._offsets[SELF] = Vector2(3.0, 0.0)
	_squad._world_positions[SELF] = _tamer_at() + Vector2(3.0, 0.0)


# Una fila di count nemici davanti al ratto, uno ogni gap; i loro numeri.
func _heads(count: int, gap: float = 2.5) -> PackedInt32Array:
	if _squad._ridden != SELF:
		_come_back()
	var uids: PackedInt32Array = PackedInt32Array()
	for n: int in count:
		uids.append(_horde._uid[_place(_at(SELF) + Vector2(2.0 + gap * n, 0.0))])
	return uids


func _leap() -> void:
	_lets_base = true
	_squad._attack_timer[SELF] = 0.0
	await _until(_is_up, 60)
	_lets_base = false


func _landed() -> bool:
	return not _ends.is_empty()


func _test_fila() -> void:
	await _stage(0)
	var uids: PackedInt32Array = _heads(4)
	var beyond: int = _horde._uid[_place(_at(SELF) + Vector2(2.0 + 2.5 * 3 + 6.0, 0.0))]
	await _frames(3)
	await _leap()
	await _until(func() -> bool: return _hops_seen.size() >= 2, 120)
	_check(_is_up() and _squad._leap_lift[SELF] > 0.3 and _squad.sights.rows.get(SELF, -1) == 2, "salta sulla testa di uno, e da lì su quella di un altro senza toccare terra", [_squad._leap_lift[SELF], _squad.sights.rows])
	_check(_held() == 2.0 and _at(SELF).distance_to(_hops_seen[-1][1]) < 1.0, "il mostro sta dov'è il salto, e la riserva conta i rimbalzi", [_held(), _at(SELF)])
	await _photo("fila")
	await _until(_landed, 300)
	_check(_hops_seen.size() == 4, "ognuno una volta sola, finché ne trova uno entro quattro passi", _hops_seen.size())
	_check(_horde._hp[_index(beyond)] == LIFE, "chi è più lontano no", _lost(_index(beyond)))
	var first: float = _lost(_index(uids[0]))
	var second: float = _lost(_index(uids[1]))
	_check(first > 0.0 and _near(second / first, 1.1, 0.02), "a ogni rimbalzo un decimo di danno in più del primo", [first, second])
	_check(_marked_by(_index(uids[0]), "earth"), "e lascia il segno di Terra")
	await _clear()
	_ends.clear()
	_hops_seen.clear()
	_heads(9, 1.2)
	await _frames(3)
	await _leap()
	await _until(_landed, 400)
	_check(_hops_seen.size() == 6 and _done(&"FULL_ROWS") == 1, "allo stadio 1 al più sei di fila, ed è una fila piena", [_hops_seen.size(), _done(&"FULL_ROWS")])
	await _clear()
	await _stage(2)
	_heads(15, 1.0)
	await _frames(3)
	await _leap()
	await _until(_landed, 700)
	_check(_hops_seen.size() == 12 and _done(&"LONG_ROWS") == 1, "allo stadio 3 dodici", [_hops_seen.size(), _done(&"LONG_ROWS")])
	await _clear()
	await _stage(0)


func _test_lontano() -> void:
	await _stage(2)
	var uids: PackedInt32Array = PackedInt32Array()
	for n: int in 8:
		uids.append(_horde._uid[_place(_tamer_at() + Vector2(6.0 + 3.0 * n, 0.0))])
	await _frames(3)
	await _leap()
	await _until(_landed, 400)
	_check(_hops_seen.size() == 5 and _lost(_index(uids[7])) == 0.0, "ma non si allontana dal domatore più di diciotto passi", _hops_seen.size())
	await _clear()
	await _stage(0)


func _test_fiato() -> void:
	await _stage(0)
	var uids: PackedInt32Array = _heads(3)
	await _frames(3)
	await _leap()
	await _until(_landed, 300)
	var at: Vector2 = _ends[0][0]
	var wide: float = _ends[0][1]
	_check(_near(wide, (1.2 + 0.16 * 3.0) * _squad._stat_multiplier(SELF, MonsterData.Stat.AREA), 0.02), "atterra con una sventagliata, più larga a ogni rimbalzo", wide)
	_check(_near(_lost(_index(uids[2])) / _lost(_index(uids[0])), 1.2 + 1.3, 0.05), "che ferisce chi ha attorno, forte come i rimbalzi", [_lost(_index(uids[0])), _lost(_index(uids[1])), _lost(_index(uids[2])), _hops_seen])
	await _frames(3)
	_check(not _is_up() and _squad._leap_lift[SELF] == 0.0 and _held() == 0.0 and _at(SELF).distance_to(at) < 1.5, "è a terra, coi rimbalzi a zero", [_squad._leap_lift[SELF], _held()])
	_ends.clear()
	_lets_base = true
	_squad._attack_timer[SELF] = _squad.monsters[SELF].gauge.hold_seconds
	await _frames(110)
	_check(not _is_up(), "riprende fiato per due secondi")
	await _until(_is_up, 40)
	_check(_is_up(), "e poi riparte")
	_lets_base = false
	_squad._hopper.reset(SELF)
	await _frames(3)
	_check(not _is_up() and _horde._hopper.rows.is_empty(), "se cade o esce la fila finisce lì", _horde._hopper.rows.size())
	await _clear()


func _test_elite() -> void:
	await _stage(0)
	var elite: int = _elite(_at(SELF) + Vector2(3.0, 0.0))
	await _frames(3)
	await _leap()
	await _until(_landed, 200)
	_check(_hops_seen.size() == 1, "da solo un élite dà un rimbalzo: mai due volte di fila sulla stessa testa", _hops_seen.size())
	_hops_seen.clear()
	_ends.clear()
	var id: int = _horde._elite_id[elite]
	var one: int = _place(_horde._pos[elite] + Vector2(2.0, 0.0))
	var two: int = _place(_horde._pos[elite] + Vector2(2.0, 1.0))
	await _frames(3)
	await _leap()
	await _until(_landed, 300)
	var on_elite: int = _hops_seen.filter(func(hop: Array) -> bool: return (hop[1] as Vector2).distance_to(_horde._pos[_horde._elite_index(id)]) < 0.1).size()
	_check(on_elite == 2 and _hops_seen.size() >= 3, "ma con altri attorno ci torna sopra", [on_elite, _hops_seen.size(), one, two])
	await _clear()


func _test_coda() -> void:
	await _stage(0)
	_heads(8, 2.0)
	await _frames(3)
	await _leap()
	await _until(func() -> bool: return _hops_seen.size() == 2, 120)
	await _frames(4)
	await _ready_again(SELF)
	_squad._focus_active = true
	_squad.on_technique_confirmed(_slot(SELF, FIRST), _at(SELF) + Vector2(3.0, 0.0), _at(SELF) + Vector2(3.0, 0.0))
	await _frames(3)
	var at: Vector2 = _at(SELF)
	var hops: int = _hops_seen.size()
	await _frames(60)
	_check(_is_up() and _at(SELF).distance_to(at) < 0.05 and _hops_seen.size() == hops, "con una mossa in coda resta sospeso dov'è", [_at(SELF).distance_to(at), _hops_seen.size() - hops])
	_squad._focus_active = false
	await _until(func() -> bool: return _hops_seen.size() > hops, 120)
	_check(_hops_seen.size() > hops and _is_up(), "lanciata Bite the Dust la fila va avanti", _hops_seen.size())
	await _until(_landed, 500)
	await _clear()
	_hops_seen.clear()
	_ends.clear()
	_heads(8, 2.0)
	await _frames(3)
	await _leap()
	await _until(func() -> bool: return _hops_seen.size() == 2, 120)
	_squad._hopper.lend(SELF, _file(HIT), _at(SELF))
	await _frames(3)
	_check(not _is_up() and _ends.size() == 1, "una mossa che non è sua lo fa atterrare", _ends)
	await _clear()


func _test_polvere() -> void:
	await _stage(0)
	await _ready_again(SELF)
	var at: Vector2 = _at(SELF) + Vector2(4.0, 0.0)
	var near: int = _place(at)
	var elite: int = _elite(at + Vector2(0.5, 1.0))
	var id: int = _horde._elite_id[elite]
	var attacks: EliteAttacks = _game.get_node(^"EliteAttacks")
	await _launch(SELF, FIRST, _at(SELF), at)
	await _frames(4)
	await _photo("polvere")
	_check(_horde._wiles.ways[near] == HordeWiles.Way.DAZZLED and _near(_horde._wiles._left[near], _live(SELF, FIRST).affinity_time * 3.0, 0.1), "chi la prende non ci vede per tre secondi", _horde._wiles._left[near])
	_check(attacks._blinded.has(id), "un élite sbaglierà il prossimo attacco", attacks._blinded)
	var hits: Array[float] = []
	var listen: Callable = func(damage: float) -> void: hits.append(damage)
	attacks.tamer_hit.connect(listen)
	_land_blow(id, _tamer_at(), 1.5)
	_check(hits.is_empty() and not attacks._blinded.has(id), "il primo va a vuoto", hits)
	_land_blow(id, _tamer_at(), 1.5)
	_check(hits.size() == 1, "il secondo no", hits)
	attacks.tamer_hit.disconnect(listen)
	_horde._wiles.clear()
	await _ready_again(SELF)
	await _launch(SELF, FIRST, _at(SELF), _horde._pos[_horde._elite_index(id)])
	await _frames(4)
	_check(not attacks._blinded.has(id), "una volta ogni quindici secondi", attacks._blinded)
	await _clear()
	_hops_seen.clear()
	_ends.clear()
	_heads(12, 1.2)
	await _frames(3)
	await _leap()
	await _until(func() -> bool: return _hops_seen.size() == 3, 160)
	await _ready_again(SELF)
	await _launch(SELF, FIRST, _at(SELF), _at(SELF) + Vector2(-4.0, 0.0))
	await _frames(2)
	_check(_is_up(), "se la usa mentre è in aria non atterra")
	await _until(_landed, 500)
	_check(_hops_seen.size() == 9, "e trova altre tre teste", _hops_seen.size())
	await _clear()


# Un colpo rotondo dell'élite id che si abbatte adesso in at.
func _land_blow(id: int, at: Vector2, size: float) -> void:
	var attacks: EliteAttacks = _game.get_node(^"EliteAttacks")
	var state: Dictionary = attacks._elites[id].duplicate()
	state["shape"] = TechniqueData.Shape.CIRCLE
	state["a"] = PackedVector2Array([at])
	state["b"] = PackedVector2Array([at])
	state["size"] = size
	state["technique"] = _file("earth/tremor")
	attacks._land(id, state)


func _test_passi() -> void:
	await _stage(2)
	await _ready_again(SELF)
	var here: Vector2 = _at(SELF)
	var goal: Vector2 = here + Vector2(-9.0, 0.0)
	var alone: int = _place(goal)
	await _launch(SELF, LAST, goal, goal)
	await _until(func() -> bool: return _lost(alone) > 0.0)
	var weak: float = _lost(alone)
	_check(weak > 0.0, "un salto altissimo, che cade dove vuoi", weak)
	await _until(_landed, 200)
	await _clear()
	await _calm()
	await _ready_again(SELF)
	here = _at(SELF)
	goal = here + Vector2(-10.0, 0.0)
	_heads(6)
	var under: int = _horde._uid[_place(goal)]
	var after: int = _horde._uid[_place(goal + Vector2(-3.2, 0.0))]
	await _frames(3)
	await _leap()
	await _until(func() -> bool: return _hops_seen.size() == 3, 200)
	var from: Vector2 = _at(SELF)
	goal = from + (goal - from).limit_length(14.0)
	_horde._pos[_index(under)] = goal
	_horde._pos[_index(after)] = goal + Vector2(-3.2, 0.0)
	await _launch(SELF, LAST, goal, goal)
	await _frames(4)
	_check(not _is_up() and _held() == 3.0 and _squad._dashing[SELF] == 1, "mentre salta tiene i rimbalzi", [_held(), _squad._dashing[SELF]])
	await _photo("gran_salto")
	await _until(func() -> bool: return _lost(_index(under)) > 0.0)
	_check(_near(_lost(_index(under)) / weak, 1.0 + 2.0 * 3.0 / 12.0, 0.1), "il colpo è forte quanto i rimbalzi che aveva", _lost(_index(under)) / weak)
	await _until(func() -> bool: return _hops_seen.size() >= 5, 200)
	_check(_hops_seen.size() >= 5 and _hops_seen[3][0] == 4, "da lì la fila riparte, e i rimbalzi non si perdono", _hops_seen)
	_check(_ends.is_empty() or _hops_seen.size() >= 5, "senza sventagliata in mezzo", _ends)
	await _until(_landed, 300)
	await _frames(4)
	_check(not _is_up() and _squad._held[SELF] == 0 and _squad._hopper._leaping.is_empty(), "e alla fine è libero", [_squad._held[SELF], _squad._hopper._leaping])
	await _clear()
	await _stage(0)


func _test_tamburo() -> void:
	for on: bool in [true, false]:
		_give(SELF, "tamburo" if on else "")
		await _stage(0)
		var at: Vector2 = _at(JELLY_HERE)
		_squad.on_elite_attack_telegraphed(1, 0, null, TechniqueData.Shape.CIRCLE, PackedVector2Array([at]), PackedVector2Array([at]), 2.5, 1.0)
		await _frames(40)
		await _photo("tamburo")
		_check((_at(JELLY_HERE).distance_to(at) > 2.5) == on, "quando un élite prepara un attacco, chi è lì sotto salta fuori" if on else "senza la passiva no", _at(JELLY_HERE).distance_to(at))
		if on:
			_check(_squad.sights.drums.size() > 0 or _squad._hopper._drum_rest.has(SELF), "ed è lui che batte il piede", _squad.sights.drums)
			await _until(func() -> bool: return _squad._held[JELLY_HERE] == 0, 120)
			_check(_squad._held[JELLY_HERE] == 0, "passato il colpo tornano liberi", _squad._held[JELLY_HERE])
			await _frames(30)
			at = _at(JELLY_HERE)
			_squad.on_elite_attack_telegraphed(2, 0, null, TechniqueData.Shape.CIRCLE, PackedVector2Array([at]), PackedVector2Array([at]), 2.5, 1.0)
			await _frames(2)
			_check(_squad._dashing[JELLY_HERE] == 0, "una volta ogni dieci secondi", _squad._dashing[JELLY_HERE])
			_check(_near(_squad._hopper._drum_rest.get(SELF, 0.0), 7.5, 1.5), "e intanto riposa", _squad._hopper._drum_rest)
		await _clear()
	_give(SELF, "")
	await _stage(0)


func _test_compagni() -> void:
	for on: bool in [true, false]:
		_give(SELF, "anche_sulle_vostre" if on else "")
		await _stage(0)
		var i: int = _place(_at(SELF).lerp(_at(FERRET_HERE), 0.6))
		await _frames(3)
		await _leap()
		await _until(_landed, 300)
		var on_mates: Array[Array] = _hops_seen.filter(func(hop: Array) -> bool: return hop[3] >= 0)
		_check((on_mates.size() > 0) == on, "rimbalza anche sui compagni" if on else "senza la passiva no", [_hops_seen, i])
		if on:
			var mate: int = on_mates[0][3]
			var boost: Array = _squad._boosts.filter(func(one: Array) -> bool: return one[0] == mate and one[2] == MonsterData.Stat.ATTACK_SPEED)
			_check(boost.size() == 1 and _life(mate) == 1.0, "che attaccano più in fretta, e non si fanno male", [boost, _life(mate), i])
			_check(_hops_seen.size() <= 6, "e la fila ha sempre un limite", _hops_seen.size())
		await _clear()
	_give(SELF, "")
	await _stage(0)


func _test_vuoto() -> void:
	var attacks: EliteAttacks = _game.get_node(^"EliteAttacks")
	for on: bool in [true, false]:
		_give(SELF, "mai_dove_pensi" if on else "")
		await _stage(0)
		_heads(4, 2.5)
		var id: int = _horde._elite_id[_elite(_at(SELF) + Vector2(4.0, 6.0))]
		await _frames(3)
		if on:
			_check(attacks._dodgers.is_empty(), "a terra lo colpiscono come tutti", attacks._dodgers)
		await _leap()
		await _until(func() -> bool: return _hops_seen.size() == 1, 100)
		await _frames(3)
		_land_blow(id, _at(SELF), 1.0)
		await _frames(2)
		_check((_life(SELF) == 1.0) == on, "per aria l'attacco di un élite contro di lui va a vuoto" if on else "senza la passiva lo prende", _life(SELF))
		if on:
			await _until(func() -> bool: return _hops_seen.size() == 2, 100)
			_check(_hops_seen.size() >= 2 and (_hops_seen[1][1] as Vector2).distance_to(_horde._pos[_horde._elite_index(id)]) < 0.3, "e lui gli va in testa", _hops_seen)
		await _until(_landed, 300)
		await _clear()
	_give(SELF, "")
	await _stage(0)


func _test_mira() -> void:
	await _stage(2)
	await _ready_again(SELF)
	_hold(6.0)
	var at: Vector2 = _at(SELF) + Vector2(6.0, 0.0)
	_check(_promise(LAST, at).note.contains("6 rimbalzi: colpo +100%") and _near(_promise(LAST, at).power, 2.0, 0.01), "la mira dice quanto vale coi rimbalzi che ha", [_promise(LAST, at).note, _promise(LAST, at).power])
	_check(_promise(FIRST, at).note.contains("resta per aria"), "e che con Bite the Dust resta su", _promise(FIRST, at).note)
	_hold(0.0)
	_check(_near(_promise(LAST, at).power, 1.0, 0.01), "senza rimbalzi è il colpo di sempre", _promise(LAST, at).power)
	_hold(6.0)
	await _open_focus()
	await _settle_aim(SELF, LAST, at)
	_check(_says("6 rimbalzi"), "la scheda lo scrive", _aim.card_lines())
	await _photo("mira")
	await _press(&"focus")
	_hold(0.0)
	await _frames(120)
	await _clear()
	await _stage(0)


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _stage(0)
	_heads(4)
	await _frames(3)
	await _leap()
	await _until(_landed, 300)
	_check(evolution._progress[SELF] == 4, "ogni testa conta per crescere", evolution._progress[SELF])
	await _clear()
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	evolution._progress.fill(0)
	_ends.clear()
	_heads(12, 1.2)
	await _frames(3)
	await _leap()
	await _until(_landed, 500)
	_check(evolution._progress[SELF] == 1, "e poi le file intere", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_sella() -> void:
	await _stage(2)
	await _ride(SELF)
	var uids: PackedInt32Array = _heads(4, 2.0)
	await _frames(3)
	var here: Vector2 = _at(SELF)
	await _base()
	await _until(_landed, 300)
	_check(_hops_seen.size() == 4 and _lost(_index(uids[3])) > 0.0, "in sella rimbalza il colpo", _hops_seen.size())
	_check(_at(SELF).distance_to(here) < 0.5 and not _is_up(), "e lui resta sotto il domatore", _at(SELF).distance_to(here))
	await _ride(-1)
	await _clear()
	_heads(6, 2.0)
	await _frames(3)
	await _leap()
	await _until(func() -> bool: return _is_up() and _hops_seen.size() > 0, 100)
	_swap(FERRET_HERE, SELF)
	await _frames(5)
	_check(_horde._hopper.rows.is_empty() and not _is_up(), "se va in riserva la fila finisce")
	await _all_in()
	await _stage(0)
	await _clear()
