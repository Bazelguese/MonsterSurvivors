class_name FlatwormTest
extends GroupTenLineTest
## La planaria nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il decimo gruppo, e firme.md): i pezzi e la vita
## divisa, Joined at the Hip, Off with Her Head, le tre passive e come evolve.
## Scena: scenes/tests/test_flatworm.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, testata, pezzi, vita, caduta, elite, legati, testa, ricordano, quale, innesto, mira, cresce, sella
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "testata", "pezzi", "vita", "caduta", "elite", "legati", "testa", "ricordano", "quale", "innesto", "mira", "cresce", "sella"]
const MY_COUNT: int = 58
const FIRST: String = "signatures/joined_at_the_hip"
const LAST: String = "signatures/off_with_her_head"


func _file_name() -> String:
	return "planaria"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _pieces() -> Array[SquadPieces.Piece]:
	return _squad._pieces.of(SELF)


func _well() -> void:
	_health.on_squad_healed()


func _stage(n: int) -> void:
	_squad.set_stage(SELF, n)
	await _calm()
	_well()
	await _frames(3)


func _test_testata() -> void:
	await _stage(0)
	var near: int = _place(_at(SELF) + Vector2(2.0, 0.0))
	var far: int = _elite(_at(SELF) + Vector2(-3.3, 0.0))
	await _base()
	_check(_lost(near) > 0.0 and _lost(far) == 0.0, "sbatte la testa sul più vicino", [_lost(near), _lost(far)])
	_check(_marked_by(near, "corruption"), "lascia il segno di Corruzione")
	await _clear()


func _test_pezzi() -> void:
	await _stage(0)
	_wound(SELF, 0.2)
	await _frames(3)
	_check(_pieces().size() == 1 and _held() == 1.0 and _done(&"PIECES_SPLIT") == 1, "ferita da un élite se ne stacca un pezzo", [_pieces().size(), _held()])
	_wound(SELF, 0.05)
	await _frames(3)
	_check(_pieces().size() == 1, "allo stadio 1 al massimo uno")
	await _frames(60)
	await _photo("pezzi")
	_check(_near(_pieces()[0].at.distance_to(_tamer_at()), 2.3, 0.4), "sta accanto al domatore", _pieces()[0].at.distance_to(_tamer_at()))
	var foe: int = _place(_pieces()[0].at + Vector2(1.6, 0.0))
	_squad._attack_timer[SELF] = 60.0
	await _frames(12)
	var piece_hit: float = _lost(foe)
	_check(piece_hit > 0.0 and _marked_by(foe, "corruption"), "attacca da solo", piece_hit)
	_horde._pos[foe] = _at(SELF) + Vector2(1.5, 0.0)
	_pieces()[0].wait = 60.0
	await _base()
	_check(_near((_lost(foe) - piece_hit) / piece_hit, 2.0, 0.05), "a metà forza", [_lost(foe) - piece_hit, piece_hit])
	await _clear()
	await _frames(700)
	_check(_pieces().is_empty() and _held() == 0.0, "dopo dodici secondi le torna addosso", _pieces().size())
	await _stage(2)
	for n: int in 3:
		_wound(SELF, 0.03)
		await _frames(3)
	_check(_pieces().size() == 1, "fra uno e l'altro passano cinque secondi", _pieces().size())
	for n: int in 3:
		await _frames(305)
		_wound(SELF, 0.03)
		await _frames(3)
	_check(_pieces().size() == 3, "allo stadio 3 ne ha fino a tre", _pieces().size())


func _test_vita() -> void:
	await _stage(2)
	_wound(SELF, 0.2)
	await _frames(3)
	var most: float = _health.max_life_of(SELF)
	_check(_near(_life(SELF), 0.8, 0.01), "la vita resta la stessa", _life(SELF))
	_check(_near(_health._pieces.life(SELF) / most, 0.4, 0.01) and _near(_pieces()[0].life, 0.4, 0.01), "divisa in parti uguali", [_health._pieces.life(SELF) / most, _pieces()[0].life])
	_health.on_monster_healed(SELF, 0.1)
	_check(_near(_health._pieces.life(SELF) / most, 0.45, 0.01), "le cure curano anche il pezzo", _health._pieces.life(SELF) / most)
	_health.on_piece_struck(SELF, _pieces()[0].id, most * 0.1, null, true)
	_check(_life(SELF) < 0.9 and _near(_health._own(SELF) / most, 0.45, 0.01), "un colpo sul pezzo toglie vita solo a lui", [_life(SELF), _health._own(SELF) / most])
	_health.on_piece_struck(SELF, _pieces()[0].id, most * 9.0, null, true)
	await _frames(3)
	_check(_pieces().is_empty() and _near(_life(SELF), 0.45, 0.01) and _done(&"PIECES_LOST") == 1, "abbattuto, quella vita è persa", [_pieces().size(), _life(SELF)])
	_check(not _health.is_down(SELF), "e lei resta in piedi")
	_well()
	_check(_near(_life(SELF), 1.0, 0.001), "finché qualcuno non la cura")
	await _stage(0)
	_wound(SELF, 0.2)
	await _frames(3)
	_pieces()[0].left = 0.0
	await _frames(90)
	_check(_pieces().is_empty() and _near(_health._own(SELF), _health.life_of(SELF), 0.1) and _near(_life(SELF), 0.8, 0.02), "tornando le riporta la vita che ha", _life(SELF))


func _test_caduta() -> void:
	await _stage(0)
	_wound(SELF, 0.2)
	await _frames(40)
	var at: Vector2 = _pieces()[0].at
	_wound(SELF, 5.0)
	_check(not _health.is_down(SELF) and _near(_life(SELF), 0.4, 0.01), "se cade lei, un pezzo prende il suo posto con la vita che ha", _life(SELF))
	_check(_at(SELF).distance_to(at) < 0.01 and _pieces().is_empty(), "dov'era il pezzo", _at(SELF).distance_to(at))
	_wound(SELF, 5.0)
	await _frames(3)
	_check(_health.is_down(SELF), "senza pezzi va a terra come tutti")
	_health._revive(SELF, false)
	_well()
	_wound(SELF, 0.1)
	await _frames(3)
	_swap(FERRET_HERE, SELF)
	await _frames(3)
	_check(_pieces().is_empty() and not _health._pieces.has(SELF) and _near(_life(SELF), 0.9, 0.02), "uscendo dal campo si riprende i pezzi", _life(SELF))
	await _all_in()


func _test_elite() -> void:
	await _stage(0)
	_wound(SELF, 0.2)
	await _frames(40)
	var attacks: EliteAttacks = _game.get_node(^"EliteAttacks")
	_check(attacks._pieces.size() == 1 and (attacks._pieces[0][2] as Vector2).distance_to(_pieces()[0].at) < 0.2, "gli élite sanno dove sono i pezzi", attacks._pieces)
	var before: float = _pieces()[0].life
	attacks.piece_struck.emit(SELF, _pieces()[0].id, 8.0, null, true)
	_check(_pieces()[0].life < before, "e li feriscono", [before, _pieces()[0].life])


func _test_legati() -> void:
	await _stage(0)
	await _ready_again(SELF)
	var middle: Vector2 = _at(SELF) + Vector2(5.0, 0.0)
	var row: PackedInt32Array = [_place(middle, LIFE, true), _place(middle + Vector2(1.0, 0.0), LIFE, true), _place(middle + Vector2(0.0, 1.6), LIFE, true)]
	var elite: int = _elite(middle + Vector2(-2.0, 0.0))
	await _launch(SELF, FIRST, middle, middle)
	await _frames(2)
	await _photo("legati")
	var tied: Array = Array(row).map(func(i: int) -> bool: return _horde._ties.is_tied(i))
	_check(_horde._ties.is_tied(elite) and tied == [true, true, false], "ne lega tre: l'élite, poi i più vicini", tied)
	_check(_near(_life(SELF), 0.92, 0.01) and _pieces().size() == 1, "costa un po' di vita, e si stacca un pezzo", [_life(SELF), _pieces().size()])
	var first: float = _lost(row[0])
	var other: float = _lost(row[1])
	var far: float = _lost(row[2])
	var big: float = _lost(elite)
	_mate_hits(row[0], FERRET_HERE, HIT, _at(FERRET_HERE), 0.1)
	await _frames(3)
	_check(_near(_lost(row[1]) - other, (_lost(row[0]) - first) * 0.5, 6.0) and _lost(elite) > big, "metà del danno arriva agli altri", [_lost(row[0]) - first, _lost(row[1]) - other, _lost(elite) - big])
	_check(_near(_lost(row[2]), far, 0.1), "ma non a chi non è legato")
	first = _lost(row[0])
	await _frames(6)
	_check(_near(_lost(row[0]), first, 0.1), "e non rimbalza")
	_horde._apply_statuses(row[1], 0.3, 4.0, 0.0)
	await _frames(3)
	_check(_has(row[0], Horde.STATUS_SLOW) and _has(elite, Horde.STATUS_SLOW) and not _has(row[2], Horde.STATUS_SLOW), "gli stati passano a tutti")
	await _frames(256)
	_check(not _horde._ties.is_tied(elite) and _horde._ties.is_tied(row[0]), "un élite resta legato la metà del tempo", _horde._ties.knots[0].left if not _horde._ties.knots.is_empty() else {})
	_horde._hp[row[1]] = 1.0
	_mate_hits(row[1], FERRET_HERE, HIT, _at(FERRET_HERE), 0.1)
	await _frames(2)
	_check(_done(&"TIED_FALLEN") == 1, "chi cade legato conta", _deeds)
	_check(_horde._ties.knots.is_empty(), "rimasto solo, è libero")
	await _clear()


func _test_testa() -> void:
	await _stage(2)
	await _ready_again(SELF)
	var foes: PackedInt32Array = PackedInt32Array()
	for n: int in 3:
		foes.append(_place(_tamer_at() + Vector2.from_angle(TAU / 3.0 * n) * 5.0))
	var beside: int = _place(_horde._pos[foes[0]] + Vector2(0.9, 0.0))
	await _launch(SELF, LAST, _at(SELF), _at(SELF))
	await _frames(2)
	await _photo("testa")
	var hits: Array = Array(foes).map(func(i: int) -> float: return _lost(i))
	_check(hits.min() > 0.0 and _near(hits.min(), hits.max(), 1.0), "tre morsi, uno a testa", hits)
	_check(_lost(beside) > 0.0, "e chi sta attorno", _lost(beside))
	_check(_near(_life(SELF), 0.66, 0.02), "paga un terzo della vita che ha", _life(SELF))
	_check(_pieces().size() == 3 and _pieces().all(func(piece: SquadPieces.Piece) -> bool: return Array(foes).any(func(i: int) -> bool: return _horde._pos[i].distance_to(piece.at) < 0.8)), "dove cade ogni testa nasce un pezzo", _pieces().size())
	var full: float = hits[0]
	await _clear()
	_squad._pieces.reset()
	_health._set_life(SELF, _health.max_life_of(SELF) * 0.4)
	await _ready_again(SELF)
	var foe: int = _place(_tamer_at() + Vector2(4.0, 0.0))
	await _launch(SELF, LAST, _at(SELF), _at(SELF))
	await _frames(2)
	_check(_near(_lost(foe) / full, (1.0 + 2.0 * 0.34 * 0.4) / (1.0 + 2.0 * 0.34), 0.02), "con meno vita da pagare è più debole", _lost(foe) / full)
	_check(_pieces().size() == 3, "le teste senza nessuno cadono accanto a te", _pieces().size())
	await _ready_again(SELF)
	await _launch(SELF, LAST, _at(SELF), _at(SELF))
	await _frames(2)
	_check(_pieces().size() == 6 and _held() == 6.0, "i pezzi vanno anche oltre il massimo", [_pieces().size(), _held()])
	await _clear()


func _test_ricordano() -> void:
	for on: bool in [true, false]:
		_give(SELF, "si_ricordano_tutto" if on else "")
		await _stage(0)
		_wound(SELF, 0.2)
		await _frames(30)
		_health.on_monster_shielded(SELF, 0.3, 6.0)
		var life: float = _life(SELF)
		_health.on_piece_struck(SELF, _pieces()[0].id, 5.0, null, true)
		_check((_life(SELF) == life) == on, "lo scudo dato a lei vale anche per i pezzi" if on else "senza la passiva no", [life, _life(SELF)])
		var foe: int = _place(_pieces()[0].at + Vector2(1.5, 0.0))
		_squad._attack_timer[SELF] = 60.0
		_squad._add_boost(SELF, -1, MonsterData.Stat.POWER, 2.0, 5.0, 1.0, FERRET_HERE)
		_pieces()[0].wait = 0.0
		await _frames(3)
		var hit: float = _lost(foe)
		var whole: float = _squad._base_damage(SELF) * 0.5
		_check(_near(hit / (whole if on else whole * 0.5), 1.0, 0.1), "e così i potenziamenti" if on else "e nemmeno i potenziamenti", [hit, whole])
		_health._drop_shield(SELF)
		await _frames(310)
		await _clear()
	_give(SELF, "")


func _test_quale() -> void:
	for on: bool in [true, false]:
		_give(SELF, "quale_sono_io" if on else "")
		await _stage(0)
		_wound(SELF, 0.2)
		await _frames(30)
		var attacks: EliteAttacks = _game.get_node(^"EliteAttacks")
		_check(attacks._tempting(_tamer_at()).is_finite() == on, "gli élite mirano prima i pezzi" if on else "senza la passiva no")
	_give(SELF, "")


func _test_innesto() -> void:
	for on: bool in [true, false]:
		_give(SELF, "innesto" if on else "")
		await _stage(0)
		_wound(SELF, 0.2)
		await _frames(30)
		_health._set_life(FERRET_HERE, 1.0)
		_wound(FERRET_HERE, 3.0)
		_check(_health.is_down(FERRET_HERE), "il compagno va a terra")
		await _frames(120)
		_check(not _health.is_down(FERRET_HERE) == on, "un pezzo corre da lui e lo rialza" if on else "senza la passiva resta giù")
		if on:
			var given: float = _health.max_life_of(SELF) * 0.4 / _health.max_life_of(FERRET_HERE)
			_check(_near(_life(FERRET_HERE), minf(given, 1.0), 0.1), "con la vita di quel pezzo", [_life(FERRET_HERE), given])
			_check(_near(_life(SELF), 0.4, 0.05) and _pieces().is_empty(), "e lei quella vita non la riprende", _life(SELF))
			_check(_squad._pieces._graft_rest.get(SELF, 0.0) > 50.0, "una volta al minuto")
		else:
			_health._revive(FERRET_HERE, false)
	_give(SELF, "")


func _test_mira() -> void:
	await _stage(2)
	await _ready_again(SELF)
	var middle: Vector2 = _at(SELF) + Vector2(4.0, 0.0)
	for n: int in 5:
		_place(middle + Vector2.from_angle(TAU / 5.0 * n) * 1.2)
	await _open_focus()
	await _settle_aim(SELF, FIRST, middle)
	_check(_aim._enemy_count == 3, "la mira ne conta tre", _aim._enemy_count)
	_check(_says("costa 8 vita su 100"), "e dice quanto costa", _aim.card_lines())
	await _photo("mira_legati")
	await _press(&"focus")
	await _frames(120)
	await _open_focus()
	await _settle_aim(SELF, LAST, middle)
	_check(_says("nascono 3 pezzi"), "Off with Her Head dice quanta vita paga", _aim.card_lines())
	await _press(&"focus")
	await _frames(120)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _stage(0)
	_wound(SELF, 0.1)
	await _frames(3)
	_check(evolution._progress[SELF] == 1, "ogni pezzo staccato conta per crescere", evolution._progress[SELF])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	evolution._progress.fill(0)
	_horde._notes.count(&"TIED_FALLEN", SELF, 4)
	await _frames(3)
	_check(evolution._progress[SELF] == 4, "e poi chi cade legato", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_sella() -> void:
	await _stage(1)
	await _ride(SELF)
	var near: int = _place(_at(SELF) + Vector2(1.8, 0.0))
	await _base()
	_check(_lost(near) > 0.0, "in sella attacca chi ha addosso", _lost(near))
	_wound(SELF, 0.2)
	await _frames(40)
	_check(_pieces().size() == 1 and _pieces()[0].at.distance_to(_tamer_at()) > 1.5, "e i pezzi si staccano lo stesso", _pieces().size())
	await _ride(-1)
	await _stage(0)
	await _clear()
