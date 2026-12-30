class_name GrubTest
extends GroupSevenLineTest
## Il bruco di ferro nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il settimo gruppo, e firme.md): il filo
## di seta, i bozzoli, All Wrapped Up, Cutting Edge con le farfalle, le tre passive e come evolve.
## Scena: scenes/tests/test_grub.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, filo, bozzolo, rotola, rete, farfalle, inciampo, doppio, diverso, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "filo", "bozzolo", "rotola", "rete", "farfalle", "inciampo", "doppio", "diverso", "mira", "cresce"]
const MY_COUNT: int = 54
const FIRST: String = "signatures/all_wrapped_up"
const LAST: String = "signatures/cutting_edge"


func _file_name() -> String:
	return "bruco"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _calm() -> void:
	_horde._cocoons.clear()
	_squad._cocoons.reset()
	await super._calm()


## Chiude il nemico i in un bozzolo del bruco.
func _wrap(i: int) -> void:
	var attack: AttackInfo = AttackInfo.new(0.0, null, false)
	attack.source = SELF
	attack.leaves_mark = false
	attack.silk = _squad._cocoons.gauge_of(SELF)
	attack.silk_needs = 1
	_horde._cocoons.silked(i, attack)


func _is_shut(i: int) -> bool:
	return _horde._cocoons.is_wrapped(i)


func _test_filo() -> void:
	for stage: int in [0, 1] as Array[int]:
		_squad.set_stage(SELF, stage)
		await _calm()
		var side: Vector2 = _tamer_at().direction_to(_at(SELF))
		var near: int = _place(_at(SELF) + side * 2.0)
		var far: int = _place(_at(SELF) + side * 4.0)
		await _base()
		_check(_horde._cocoons.threads[near] == 1 and _horde._cocoons.threads[far] == 0, "il filo si attacca al più vicino", [_horde._cocoons.threads[near], _horde._cocoons.threads[far]])
		_check(_lost(near) > 0.0, "e ferisce un po'", _lost(near))
		var need: int = 4 if stage == 0 else 3
		for k: int in need - 2:
			await _base()
		_check(not _is_shut(near), "con %d fili non è ancora chiuso" % (need - 1), _horde._cocoons.threads[near])
		await _base()
		_check(_is_shut(near), "con %d sì" % need, _horde._cocoons.threads[near])
		await _frames(2)
		# Da bozzolo si pianta altrove quando vuole: i due nemici stanno sempre a quella distanza.
		_horde._pos[near] = _at(SELF) + side * 2.0
		_horde._pos[far] = _at(SELF) + side * 4.0
		await _frames(2)
		await _base()
		_check(_horde._cocoons.threads[far] == 1, "e il filo dopo va su un altro", _horde._cocoons.threads[far])
		await _frames(320)
		_check(_horde._cocoons.threads[far] == 0, "dopo cinque secondi un filo si stacca", _horde._cocoons.threads[far])
		await _clear()
	_squad.set_stage(SELF, 0)


func _test_bozzolo() -> void:
	await _calm()
	var spot: Vector2 = _tamer_at() + Vector2(5.0, 0.0)
	var i: int = _place(spot)
	_horde._pin_left[i] = 0.0
	_wrap(i)
	await _frames(30)
	_check(_horde._pos[i].distance_to(spot) < 0.05, "chi è chiuso non si muove", _horde._pos[i].distance_to(spot))
	_check(_has(i, Horde.STATUS_WEAKENED), "ed è indebolito", _horde._status[i])
	_check(_held() == 1.0, "il bruco sa quanti ne ha chiusi", _held())
	await _photo("bozzolo")
	var hit: AttackInfo = AttackInfo.new(20.0, load("res://data/types/water.tres"), false)
	hit.source = JELLY_HERE
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, spot, spot, 0.5, hit)
	_check(_lost(i) > 5.0 and _is_shut(i), "i colpi lo feriscono e il bozzolo resta chiuso", [_lost(i), _is_shut(i)])
	var close: int = _place(_tamer_at() + Vector2(0.4, 0.0))
	_tamer.hp = _tamer.data.max_hp
	_tamer._shielded = false
	await _frames(60)
	var full: int = _tamer.hp
	_check(full < _tamer.data.max_hp, "chi è libero e vicino ferisce il domatore", full)
	_wrap(close)
	await _frames(2)
	_tamer.hp = _tamer.data.max_hp
	_tamer._shielded = false
	await _frames(60)
	_check(_tamer.hp == _tamer.data.max_hp, "chi è chiuso non attacca", [full, _tamer.hp])
	await _frames(290)
	_check(not _is_shut(i) and not _has(i, Horde.STATUS_STUN), "dopo sei secondi si apre", [_is_shut(i), _horde._status[i]])
	await _frames(60)
	_check(_held() == 0.0, "e il conto scende", _held())
	await _clear()
	var elite: int = _elite(spot)
	_wrap(elite)
	await _frames(3)
	_check(not _is_shut(elite) and _has(elite, Horde.STATUS_SLOW), "un élite rallenta e basta", _horde._status[elite])
	await _frames(190)
	_check(not _has(elite, Horde.STATUS_SLOW), "per tre secondi", _horde._status[elite])
	await _clear()
	for k: int in 30:
		_wrap(_place(_tamer_at() + Vector2(6.0 + (k % 6) * 1.1, (k / 6) * 1.1)))
	await _frames(3)
	_check(_horde._cocoons.wrapped().size() == 24 and _held() == 24.0, "al più ventiquattro insieme", [_horde._cocoons.wrapped().size(), _held()])
	await _clear()


func _test_rotola() -> void:
	var gone: Array[float] = []
	for shut: bool in [false, true]:
		await _calm()
		var spot: Vector2 = _tamer_at() + Vector2(6.0, 0.0)
		var i: int = _place(spot)
		if shut:
			_wrap(i)
		await _frames(2)
		_horde._pin_left[i] = 0.0
		var push: AttackInfo = AttackInfo.new(1.0, null, false)
		push.source = JELLY_HERE
		push.knockback = 2.0
		var from: Vector2 = _horde._pos[i]
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, from - Vector2(0.4, 0.0), from, 1.0, push)
		await _frames(30)
		gone.append(_horde._pos[i].x - from.x)
		if shut:
			_check(_horde._cocoons.turned[i] > 1.0, "e gira su sé stesso", _horde._cocoons.turned[i])
		await _clear()
	_check(gone[1] > gone[0] * 1.8 and gone[1] > 2.5, "un bozzolo spinto va lontano il doppio", gone)


func _test_rete() -> void:
	await _calm()
	await _ready_again(SELF)
	var spot: Vector2 = _at(SELF) + Vector2(5.0, 0.0)
	var inside: Array[int] = []
	for k: int in 5:
		inside.append(_place(spot + Vector2.from_angle(k * TAU / 5.0) * 1.5))
	var outside: int = _place(spot + Vector2(4.5, 0.0))
	await _launch(SELF, FIRST, spot, spot)
	await _frames(20)
	await _photo("rete")
	_check(inside.all(func(i: int) -> bool: return _is_shut(i)) and not _is_shut(outside), "All Wrapped Up chiude tutti quelli nel cerchio", inside.map(func(i: int) -> bool: return _is_shut(i)))
	_check(inside.all(func(i: int) -> bool: return _lost(i) == 0.0), "senza ferirli", inside.map(func(i: int) -> float: return _lost(i)))
	await _clear()


func _test_farfalle() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	_check(_squad._gauges.refusal(SELF, _live(SELF, LAST), 0.0) != "", "senza bozzoli Cutting Edge non parte", _squad._gauges.refusal(SELF, _live(SELF, LAST), 0.0))
	var away: Vector2 = _tamer_at() + Vector2(0.0, 13.0)
	var weak: Array[int] = []
	for k: int in 3:
		weak.append(_place(away + Vector2(k * 1.2, 0.0)))
	var tough: int = _place(away + Vector2(4.0, 0.0))
	var free: int = _place(away + Vector2(1.2, 3.0))
	for i: int in weak:
		_wrap(i)
		_horde._hp[i] = 3.0
	_wrap(tough)
	await _frames(3)
	var before: Dictionary = _count_goal("BUTTERFLIES")
	await _launch(SELF, LAST, _at(SELF), _at(SELF))
	await _until(func() -> bool: return not _horde._cocoons.wings.is_empty(), 60)
	_check(_horde._cocoons.wings.size() == 3, "da ogni nemico che cade esce una farfalla, dovunque siano", _horde._cocoons.wings.size())
	_check(_horde._cocoons.wrapped().is_empty(), "e apre anche gli altri", _horde._cocoons.wrapped())
	await _frames(40)
	await _photo("farfalle")
	await _frames(120)
	var hurt: int = 0
	for i: int in _horde._count:
		hurt += int(_horde._hp[i] < LIFE - 0.5)
	_check(hurt >= 2, "le farfalle tagliano chi hanno vicino", hurt)
	await _frames(240)
	_check(_horde._cocoons.wings.is_empty(), "e dopo sei secondi se ne vanno", _horde._cocoons.wings.size())
	_check(before.get("told", 0) >= 3, "ognuna conta per l'obiettivo", before)
	_squad.set_stage(SELF, 0)
	await _clear()


## Conta quello che la squadra riceve per un obiettivo.
func _count_goal(goal: String) -> Dictionary:
	var out: Dictionary = {"told": 0}
	_horde.deed_done.connect(func(deed: StringName, count: int, source: int) -> void:
		if deed == StringName(goal) and source == SELF:
			out["told"] += count)
	return out


func _test_inciampo() -> void:
	for on: bool in [true, false]:
		_give(SELF, "inciampo" if on else "")
		await _calm()
		var spot: Vector2 = _tamer_at() + Vector2(5.0, 0.0)
		var shut: int = _place(spot)
		_wrap(shut)
		var walker: int = _place(spot + Vector2(_horde._radius[shut] + 0.35, 0.0))
		await _frames(20)
		_check(_has(walker, Horde.STATUS_UNBALANCED) == on, "chi sbatte su un bozzolo resta sbilanciato" if on else "senza la passiva no", _horde._status[walker])
		if on:
			_horde._status[walker] &= ~Horde.STATUS_UNBALANCED
			await _frames(20)
			_check(not _has(walker, Horde.STATUS_UNBALANCED), "una volta sola", _horde._status[walker])
		await _clear()
	_give(SELF, "")


func _test_doppio() -> void:
	for on: bool in [true, false]:
		_give(SELF, "a_doppio_filo" if on else "")
		await _calm()
		var spot: Vector2 = _tamer_at() + Vector2(6.0, 0.0)
		var first: int = _place(spot)
		var beside: int = _place(spot + Vector2(1.6, 0.0))
		var open: int = _place(spot + Vector2(0.0, 1.6))
		var far: int = _place(spot + Vector2(5.0, 0.0))
		for i: int in [first, beside, far]:
			_wrap(i)
		await _frames(2)
		var burn: AttackInfo = AttackInfo.new(5.0, load("res://data/types/fire.tres"), false)
		burn.source = FERRET_HERE
		burn.burn_damage_per_second = 4.0
		burn.burn_seconds = 5.0
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, spot, spot, 0.1, burn)
		_check(_has(first, Horde.STATUS_BURN) and _has(beside, Horde.STATUS_BURN) == on, "uno stato su un bozzolo passa a quello accanto" if on else "senza la passiva no", [_horde._status[first], _horde._status[beside]])
		if on:
			_check(not _has(open, Horde.STATUS_BURN) and not _has(far, Horde.STATUS_BURN), "non a chi è libero, né a chi è lontano", [_horde._status[open], _horde._status[far]])
			_horde._status[beside] &= ~Horde.STATUS_BURN
			_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, spot, spot, 0.1, burn)
			_check(not _has(beside, Horde.STATUS_BURN), "una volta per stato", _horde._status[beside])
		await _clear()
	_give(SELF, "")


func _test_diverso() -> void:
	for on: bool in [true, false]:
		_give(SELF, "esce_diverso" if on else "")
		await _calm()
		_squad._cocoons.entered(FERRET_HERE)
		await _ready_again(FERRET_HERE)
		var spot: Vector2 = _at(FERRET_HERE) + Vector2(1.2, 0.0)
		var i: int = _place(spot)
		await _launch(FERRET_HERE, HIT, spot, spot)
		await _frames(10)
		_check(_has(i, Horde.STATUS_ARMOR_BROKEN) == on, "la prima mossa di chi entra rompe l'armatura" if on else "senza la passiva no", _horde._status[i])
		if on:
			_check(not _live(FERRET_HERE, HIT).ignores_resistance, "poi la mossa torna com'era", _live(FERRET_HERE, HIT).ignores_resistance)
			_horde._status[i] &= ~Horde.STATUS_ARMOR_BROKEN
			await _ready_again(FERRET_HERE)
			await _launch(FERRET_HERE, HIT, spot, spot)
			await _frames(10)
			_check(not _has(i, Horde.STATUS_ARMOR_BROKEN), "vale una volta sola", _horde._status[i])
		await _clear()
	_give(SELF, "")


func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	for k: int in 6:
		_wrap(_place(_tamer_at() + Vector2(-3.0 + k * 1.2, -4.0)))
	await _frames(3)
	await _open_focus()
	await _aim_at(SELF, LAST, _at(SELF) + Vector2(1.0, 0.0))
	await _frames(10)
	_check(_says("6"), "la mira conta i bozzoli", _aim.card_lines())
	await _photo("mira_lama")
	await _press(&"focus")
	await _frames(60)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	evolution._progress[SELF] = 0
	var i: int = _place(_at(SELF) + _tamer_at().direction_to(_at(SELF)) * 2.0)
	for k: int in 4:
		await _base()
	await _frames(5)
	_check(_is_shut(i) and evolution._progress[SELF] == 1, "un bozzolo fatto coi fili conta per evolvere", [_is_shut(i), evolution._progress[SELF]])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
