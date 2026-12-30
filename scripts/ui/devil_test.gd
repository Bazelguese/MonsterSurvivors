class_name DevilTest
extends GroupEightLineTest
## Il diavolo spinoso nella partita (docs/nuovo_sistema/gli_altri_mostri.md, l'ottavo gruppo, e firme.md): la testa
## finta, le Spine, Thorn in the Side, Heads or Tails, le tre passive e come evolve.
## Scena: scenes/tests/test_devil.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, testa, elite, acqua, spine, spina, fiore, beve, lascia, polline, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "testa", "elite", "acqua", "spine", "spina", "fiore", "beve", "lascia", "polline", "mira", "cresce"]
const MY_COUNT: int = 50
const FIRST: String = "signatures/thorn_in_the_side"
const LAST: String = "signatures/heads_or_tails"
const JET: String = "water/water_jet"


func _file_name() -> String:
	return "diavolo"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT, JET]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _calm() -> void:
	await super._calm()
	_stand(SELF, _tamer_at() + Vector2(1.5, 0.0))
	_hold(_squad._gauges.usual(SELF))


## Un nemico addosso al domatore, che morde davvero.
func _biter(side: Vector2, hp: float = LIFE) -> int:
	var i: int = _place(_tamer_at() + side * (_horde.tamer_data.radius + 0.35), hp)
	_horde._attack_damage[i] = 4.0
	_horde._attack_timer[i] = 0.05
	_horde._attack_interval[i] = 0.5
	return i


func _hurt() -> int:
	return _tamer.data.max_hp - _tamer.hp


func _test_testa() -> void:
	for stage: int in 3:
		_squad.set_stage(SELF, stage)
		await _frames(2)
		_check(_squad._gauges.usual(SELF) == [6.0, 9.0, 12.0][stage], "quanti morsi prende allo stadio %d" % (stage + 1), _squad._gauges.usual(SELF))
	_squad.set_stage(SELF, 0)
	await _calm()
	var before: int = _hurt()
	var foe: int = _biter(Vector2.LEFT)
	await _frames(12)
	_check(_hurt() == before and _held() < 6.0, "il morso per il domatore lo prende la testa finta", [_hurt() - before, _held()])
	_check(_lost(foe) > 0.0 and _has(foe, Horde.STATUS_WEAKENED), "chi morde si punge, e resta indebolito", [_lost(foe), _horde._status[foe]])
	await _photo("testa")
	_hold(0.0)
	await _frames(40)
	_check(_hurt() > before, "quando è finita i morsi tornano su di lui", _hurt() - before)
	_horde._hp[foe] = 0.0
	await _clear()
	_hold(0.0)
	await _frames(186)
	_check(absf(_held() - 1.03) < 0.08, "ne ricresce uno ogni tre secondi", _held())
	await _calm()
	_stand(SELF, _tamer_at() + Vector2(6.0, 0.0))
	before = _hurt()
	_biter(Vector2.LEFT)
	await _frames(12)
	_check(_hurt() > before, "da lontano non protegge", _hurt() - before)
	await _clear()
	_weightless()


func _test_elite() -> void:
	var attacks: EliteAttacks = _game.get_node("EliteAttacks")
	await _calm()
	_stand(FERRET_HERE, _at(SELF) + Vector2(1.0, 0.0))
	var elite: int = _elite(_tamer_at() + Vector2(0.0, 6.0))
	await _frames(4)
	_hold(6.0)
	await _frames(1)
	var id: int = _horde._elite_id[elite]
	var hits: Array = [0, 0]
	var on_tamer: Callable = func(_damage: float) -> void: hits[0] += 1
	var on_monster: Callable = func(_m: int, _d: float, _t: TypeData, _p: bool) -> void: hits[1] += 1
	attacks.tamer_hit.connect(on_tamer)
	attacks.monster_struck.connect(on_monster)
	for left: float in [6.0, 0.0] as Array[float]:
		_hold(left)
		await _frames(1)
		hits[0] = 0
		hits[1] = 0
		var state: Dictionary = attacks._elites[id]
		state["attack"] = 77
		state["technique"] = _file("fire/flare")
		state["shape"] = TechniqueData.Shape.CIRCLE
		state["a"] = PackedVector2Array([_at(SELF)])
		state["b"] = state["a"]
		state["size"] = 2.6
		var kind: EnemyData = state["kind"]
		attacks._land(id, state)
		await _frames(1)
		if left > 0.0:
			_check(hits[0] == 0 and hits[1] == 1, "un colpo d'élite: domatore e compagno accanto salvi, lui no", hits)
			_check(absf(_held() - 3.0) < 0.1 and _done(&"HEAD_ELITE_BITES") == 1, "vale tre morsi, una volta sola", [_held(), _deeds])
			await _frames(3)
			_check(_lost(elite) > 0.0, "e l'élite si punge", _lost(elite))
		else:
			_check(hits[0] == 1 and hits[1] >= 2, "a testa finita prende tutti", [hits, kind.display_name])
	attacks.tamer_hit.disconnect(on_tamer)
	attacks.monster_struck.disconnect(on_monster)
	await _clear()


func _test_acqua() -> void:
	await _calm()
	await _ready_again(JELLY_HERE)
	_hold(1.0)
	var foe: int = _place(_at(JELLY_HERE) + Vector2(4.0, 0.0))
	await _launch(JELLY_HERE, JET, _at(JELLY_HERE), _horde._pos[foe])
	await _frames(2)
	_check(_held() == 6.0, "una mossa d'Acqua di un compagno la rimette intera", _held())
	await _clear()


func _test_spine() -> void:
	await _calm()
	var near: Array[int] = []
	for k: int in 3:
		near.append(_place(_tamer_at() + Vector2.from_angle(2.0 + k) * (3.0 + k * 0.5)))
	var far: int = _place(_tamer_at() + Vector2(0.0, -6.5))
	await _base()
	await _photo("spine")
	_check(near.all(func(i: int) -> bool: return _lost(i) > 0.0) and _lost(far) == 0.0, "tre aculei, sui tre più vicini al domatore", near.map(func(i: int) -> float: return _lost(i)))
	_check(_marked_by(near[0], "nature"), "col segno di Natura")
	await _clear()


func _test_spina() -> void:
	await _calm()
	await _ready_again(SELF)
	var foe: int = _biter(Vector2.LEFT)
	_horde._attack_timer[foe] = 1000.0
	var uid: int = _horde._uid[foe]
	var heir: int = _place(_horde._pos[foe] + Vector2(-3.0, 0.0))
	_horde._radius[heir] += 0.3
	_horde._hp[heir] = LIFE * 2.0
	var heir_uid: int = _horde._uid[heir]
	await _launch(SELF, FIRST, _horde._pos[foe], _horde._pos[foe])
	await _frames(3)
	_check(_horde._heads.thorns.has(uid) and _lost(foe) == 0.0 and _has(foe, Horde.STATUS_WEAKENED), "pianta la spina senza ferirlo, e lo indebolisce", [_lost(foe), _horde._status[foe]])
	_hold(0.0)
	await _frames(1)
	var before: int = _hurt()
	_horde._attack_timer[foe] = 0.01
	await _frames(4)
	_check(_lost(foe) > 4.0 and _hurt() > before, "quando attacca si fa male da solo", [_lost(foe), _hurt() - before])
	await _photo("spina")
	_kill(foe)
	await _frames(3)
	_check(_horde._heads.thorns.has(heir_uid), "se cade la spina passa al più grosso vicino", _horde._heads.thorns.keys())
	await _frames(620)
	_check(_horde._heads.thorns.is_empty(), "e dopo dieci secondi finisce")
	var elite: int = _elite(_tamer_at() + Vector2(0.0, 5.0))
	_horde._heads.struck(elite, _pin())
	_horde.on_elite_attack_landed(1, _horde._elite_id[elite], _file("fire/flare"), TechniqueData.Shape.CIRCLE, PackedVector2Array([Vector2.ZERO]), PackedVector2Array([Vector2.ZERO]), 1.0, Color.RED, false)
	await _frames(3)
	_check(_lost(elite) > 0.0, "vale anche per gli élite", _lost(elite))
	await _clear()


func _pin() -> AttackInfo:
	var pin: AttackInfo = AttackInfo.new(0.0, null, false)
	pin.technique = _file(FIRST)
	pin.source = SELF
	return pin


func _test_fiore() -> void:
	_squad.set_stage(SELF, 2)
	var dealt: Array[float] = []
	for left: float in [12.0, 0.0] as Array[float]:
		await _calm()
		await _ready_again(SELF)
		var at: Vector2 = _at(SELF)
		var walker: int = _place(at + Vector2(5.0, 0.0), LIFE, true)
		_horde._speed[walker] = 3.0
		var near: int = _place(at + Vector2(1.5, 0.0))
		var uid: int = _horde._uid[near]
		_hold(left)
		await _launch(SELF, LAST, at, at)
		_check(_held() == 12.0, "la testa torna subito intera", _held())
		await _frames(60)
		if left > 0.0:
			_check(_horde._pos[walker].distance_to(at) < 4.4 and _lost(near) == 0.0, "chi è attorno corre dal fiore, e il colpo non è ancora arrivato", [_horde._pos[walker].distance_to(at), _lost(near)])
			await _photo("fiore")
		_check(_at(SELF).distance_to(at) < 0.1, "e lui aspetta lì", _at(SELF).distance_to(at))
		await _frames(70)
		await _photo("coda_%d" % int(left))
		dealt.append(_lost(_index(uid)))
		await _frames(20)
		await _clear()
	_check(dealt[0] > 0.0 and absf(dealt[1] / dealt[0] - 2.0) < 0.05, "a testa finita la coda fa il doppio", dealt)
	_squad.set_stage(SELF, 0)


func _test_beve() -> void:
	for on: bool in [true, false]:
		_give(SELF, "beve_con_la_pelle" if on else "")
		await _calm()
		_hold(2.0)
		var wet: int = _place(_at(SELF) + Vector2(1.5, 0.0))
		_leave_mark(wet, "water")
		_leave_mark(_place(_at(SELF) + Vector2(1.5, 1.0)), "fire")
		await _frames(40)
		_check((_horde._mark[wet] == 0) == on, "beve il segno d'Acqua di chi ha vicino" if on else "senza la passiva il segno resta", _horde._mark[wet])
		_check((_held() > 2.9) == on, "e ricresce un morso" if on else "e non ricresce niente in più", _held())
		await _clear()
	_give(SELF, "")


func _test_lascia() -> void:
	for on: bool in [true, false]:
		_give(SELF, "te_la_lascio_qui" if on else "")
		_swap(SELF, FERRET_HERE)
		await _calm()
		_stand(SELF, _tamer_at() + Vector2(3.0, 0.0))
		_hold(4.0)
		await _frames(2)
		var at: Vector2 = _at(SELF)
		_swap(FERRET_HERE, SELF)
		await _frames(2)
		var left: Array = _horde._heads.plants
		_check((left.size() == 1) == on, "uscendo lascia lì la testa" if on else "senza la passiva la porta via", left.size())
		if on:
			_check(left[0].bites == 4 and left[0].at.distance_to(at) < 0.3 and _combat._planted == 1, "coi morsi che le restavano", [left[0].bites, _combat._planted])
			var foe: int = _place(at + Vector2(0.4, 0.0))
			await _photo("lascia")
			await _frames(70)
			_check(left.size() == 1 and left[0].bites < 4 and _lost(foe) > 0.0, "chi la morde si punge", [left[0].bites if not left.is_empty() else 0, _lost(foe)])
		await _all_in()
		await _clear()
	_give(SELF, "")


func _test_polline() -> void:
	for on: bool in [true, false]:
		_give(SELF, "polline" if on else "")
		await _calm()
		var foe: int = _biter(Vector2.LEFT)
		await _frames(8)
		var at: Vector2 = _horde._pos[foe]
		_kill(foe)
		await _frames(4)
		var grown: Array = _horde._heads.plants
		_check((grown.size() == 1) == on, "dove cade chi ha morso la testa spunta un cactus" if on else "senza la passiva no", grown.size())
		if on:
			_check(grown[0].at.distance_to(at) < 0.4 and grown[0].kind == 1, "proprio lì", grown[0].at.distance_to(at))
			var passer: int = _place(at + Vector2(0.3, 0.0))
			await _frames(40)
			await _photo("polline")
			_check(_lost(passer) > 0.0, "e punge chi ci passa", _lost(passer))
		await _clear()
	_give(SELF, "")


func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	_place(_at(SELF) + Vector2(1.5, 0.0))
	_hold(3.0)
	await _frames(3)
	await _open_focus()
	await _aim_at(SELF, LAST, _at(SELF))
	await _frames(12)
	_check(_says("ha preso 9 morsi"), "la mira dice quanti morsi ha già preso", _aim.card_lines())
	_check(_says("x1.7"), "e quanto vale adesso", _aim.card_lines())
	await _photo("mira_fiore")
	await _press(&"focus")
	await _frames(300)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	_biter(Vector2.LEFT)
	await _frames(8)
	_check(evolution._progress[SELF] == 1, "ogni morso preso dalla testa finta conta per crescere", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
