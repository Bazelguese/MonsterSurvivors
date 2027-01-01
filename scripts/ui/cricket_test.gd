class_name CricketTest
extends GroupEightLineTest
## Il grillo lottatore nella partita (docs/nuovo_sistema/gli_altri_mostri.md, l'ottavo gruppo, e firme.md): il
## rivale e la serie, Zuccata, Ringside, Face the Music, le tre passive e come evolve.
## Scena: scenes/tests/test_cricket.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, rivale, serie, elite, pubblico, canto, cambio, rissa, volo, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "rivale", "serie", "elite", "pubblico", "canto", "cambio", "rissa", "volo", "mira", "cresce"]
const MY_COUNT: int = 53
const FIRST: String = "signatures/ringside"
const LAST: String = "signatures/face_the_music"
const SLIP: String = "air/slipstream"


func _file_name() -> String:
	return "grillo"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT, SLIP]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _calm() -> void:
	await super._calm()
	_hold(0.0)


func _rival() -> int:
	var bout: HordeRivals.Bout = _horde._rivals.bouts.get(SELF)
	return bout.uid if bout != null else 0


func _test_rivale() -> void:
	await _calm()
	var small: int = _place(_at(SELF) + Vector2(1.5, 0.0))
	var big: int = _place(_at(SELF) + Vector2(3.5, 0.0))
	_horde._radius[big] += 0.3
	_horde._hp[big] = LIFE * 2.0
	var big_uid: int = _horde._uid[big]
	await _frames(4)
	_check(_rival() == big_uid, "sfida il più grosso, non il più vicino", [_rival(), big_uid, _horde._uid[small]])
	_check(_squad._streak.rival_of(SELF).distance_to(_horde._pos[big]) < 0.2, "e sa dov'è", _squad._streak.rival_of(SELF))
	_horde._pos[small] = _at(SELF).lerp(_horde._pos[big], 0.5)
	await _base()
	await _frames(14)
	_check(_horde._hp[big] < LIFE * 2.0 and _lost(small) == 0.0, "la Zuccata prende lui e basta", [_horde._hp[big], _lost(small)])
	_check(_marked_by(big, "fire"), "e lascia il segno di Fuoco")
	await _photo("rivale")
	_horde._pos[big] = _at(SELF) + Vector2(0.0, 30.0)
	await _frames(4)
	_check(_rival() == 0 and _held() == 0.0, "se si allontana troppo l'incontro finisce, senza perdere niente", [_rival(), _held()])
	await _clear()


func _test_serie() -> void:
	await _calm()
	var foe: int = _place(_at(SELF) + Vector2(2.5, 0.0))
	await _frames(3)
	_check(_rival() == _horde._uid[foe], "ha un rivale")
	_kill(foe)
	await _frames(3)
	_check(_held() == 1.0, "caduto lui è una vittoria, anche se il colpo è di un altro", _held())
	_check(_squad._streak.haste(SELF) > 1.05, "e attacca un po' più in fretta", _squad._streak.haste(SELF))
	var next: int = _place(_at(SELF) + Vector2(2.5, 0.0))
	await _frames(60)
	_check(_rival() == 0, "il prossimo non lo sfida subito", _rival())
	await _frames(260)
	_check(_rival() == _horde._uid[next], "ma dopo cinque secondi sì", _rival())
	_hold(4.0)
	_horde._rivals.bouts[SELF].left = 0.1
	await _frames(12)
	_check(_held() == 2.0 and _rival() == 0, "finito il tempo col rivale in piedi, la serie scende di due", _held())
	_hold(5.0)
	_check(_squad._streak.glow_of(SELF) == 1.0, "le fiamme sulle ginocchia sono alte quanto la serie", _squad._streak.glow_of(SELF))
	_squad.on_monster_knocked_out(SELF)
	_check(_held() == 0.0, "se va a terra lui si azzera", _held())
	_squad.on_monster_revived(SELF, false)
	await _frames(4)
	await _clear()


func _test_elite() -> void:
	await _calm()
	_place(_at(SELF) + Vector2(1.5, 0.0))
	var big: int = _elite(_at(SELF) + Vector2(4.0, 0.0))
	await _frames(3)
	var bout: HordeRivals.Bout = _horde._rivals.bouts[SELF]
	_check(bout.uid == _horde._uid[big] and bout.elite and bout.left > 29.0, "se c'è un élite sfida lui, per trenta secondi", [bout.elite, bout.left])
	_horde._rivals.died(big)
	_check(_held() == 2.0 and _done(&"ELITE_RIVALS") >= 0, "e vale due vittorie", _held())
	await _frames(2)
	_check(_done(&"ELITE_RIVALS") == 1, "conta per l'obiettivo", _deeds)
	await _clear()


func _test_pubblico() -> void:
	await _calm()
	await _ready_again(SELF)
	var spot: Vector2 = _at(SELF) + Vector2(7.0, 0.0)
	var star: int = _place(spot)
	_horde._radius[star] += 0.3
	_horde._hp[star] = LIFE * 2.0
	var crowd: Array[int] = []
	for k: int in 5:
		crowd.append(_place(spot + Vector2.from_angle(TAU * k / 5.0 + 0.3) * 1.4))
	var elite: int = _elite(spot + Vector2(0.0, 2.6))
	_horde._hp[elite] = 10.0
	_horde._radius[elite] = 0.1
	var uids: Array = crowd.map(func(i: int) -> int: return _horde._uid[i])
	await _launch(SELF, FIRST, spot, spot)
	await _frames(40)
	var star_now: int = _index(_horde._rivals.bouts[SELF].uid)
	var watching: Array = uids.filter(func(uid: int) -> bool: return _horde._wiles.ways[_index(uid)] == HordeWiles.Way.WATCHING)
	_check(star_now >= 0 and _burning(star_now), "dove salta, il più grosso è il rivale e brucia", star_now)
	_check(watching.size() == 5, "gli altri si mettono a guardare", watching.size())
	_check(_horde._wiles.ways[elite] != HordeWiles.Way.WATCHING, "un élite no")
	_strike_with(_index(uids[0]), FERRET_HERE, HIT)
	await _frames(40)
	_check(_horde._wiles.ways[_index(uids[0])] == HordeWiles.Way.WATCHING, "un colpo non li sveglia")
	await _photo("pubblico")
	await _frames(190)
	_check(uids.all(func(uid: int) -> bool: return _horde._wiles.ways[_index(uid)] != HordeWiles.Way.WATCHING), "dopo quattro secondi smettono")
	await _clear()


func _test_canto() -> void:
	_squad.set_stage(SELF, 2)
	var dealt: Array[float] = []
	for wins: float in [0.0, 4.0] as Array[float]:
		await _calm()
		await _ready_again(SELF)
		_hold(wins)
		var near: int = _place(_at(SELF) + Vector2(3.0, 0.0))
		var weak: int = _place(_at(SELF) + Vector2(4.0, 1.0), 40.0)
		_horde._hp[weak] = _horde._kind_max_hp[_horde._type[weak]] * 0.3 + 60.0
		var uid: int = _horde._uid[weak]
		await _launch(SELF, LAST, _at(SELF), _at(SELF) + Vector2(8.0, 0.0))
		await _frames(3)
		dealt.append(_lost(near))
		_check(_burning(near) and _horde._status[near] & Horde.STATUS_TERROR == 0, "ferisce e fa bruciare; chi sta bene non scappa", _horde._status[near])
		if wins == 0.0:
			_check(_index(uid) >= 0, "chi ha poca vita è ancora in piedi")
		await _photo("canto_%d" % int(wins))
		_check(_held() == wins, "e la serie resta", _held())
		await _clear()
	_check(absf(dealt[1] / dealt[0] - 2.0) < 0.05, "quattro vittorie: il doppio del danno", dealt)
	await _calm()
	await _ready_again(SELF)
	var low: int = _place(_at(SELF) + Vector2(3.0, 0.0))
	var most: float = _horde._kind_max_hp[_horde._type[low]]
	_horde._rivals.struck(low, _music(most))
	_check(_horde._status[low] & Horde.STATUS_TERROR == 0, "chi ha tanta vita resta")
	_horde._hp[low] = most * 0.3
	_horde._rivals.struck(low, _music(most))
	_check(_horde._status[low] & Horde.STATUS_TERROR != 0, "chi resta sotto un terzo scappa", _horde._status[low])
	await _clear()
	_squad.set_stage(SELF, 0)


func _music(_most: float) -> AttackInfo:
	var song: AttackInfo = AttackInfo.new(1.0, null, false)
	song.technique = _file(LAST)
	song.source = SELF
	return song


func _test_cambio() -> void:
	for on: bool in [true, false]:
		_give(SELF, "cambio" if on else "")
		_swap(SELF, FERRET_HERE)
		await _calm()
		var foe: int = _place(_at(SELF) + Vector2(6.0, 0.0))
		await _frames(3)
		_swap(FERRET_HERE, SELF)
		await _frames(2)
		var far: float = _at(FERRET_HERE).distance_to(_horde._pos[foe])
		_check((far < 2.2) == on, "chi entra gli piomba accanto" if on else "senza la passiva entra al solito posto", far)
		_horde._breached = false
		_strike_with(foe, FERRET_HERE, HIT)
		var first: float = _lost(foe)
		_strike_with(foe, FERRET_HERE, HIT)
		var second: float = _lost(foe) - first
		_check((first > second * 1.2) == on, "e la sua prima mossa su di lui vale di più" if on else "e la sua mossa vale come sempre", [first, second])
		await _all_in()
		await _clear()
	_give(SELF, "")


func _test_rissa() -> void:
	for on: bool in [true, false]:
		_give(SELF, "rissa" if on else "")
		await _calm()
		await _ready_again(SELF)
		var spot: Vector2 = _at(SELF) + Vector2(6.0, 0.0)
		var star: int = _place(spot)
		_horde._radius[star] += 0.3
		_horde._hp[star] = LIFE * 2.0
		var uids: Array[int] = []
		for k: int in 3:
			uids.append(_horde._uid[_place(spot + Vector2.from_angle(TAU * k / 3.0) * 1.4)])
		await _launch(SELF, FIRST, spot, spot)
		await _frames(30)
		_kill(_index(_horde._rivals.bouts[SELF].uid))
		await _frames(4)
		var mad: int = uids.filter(func(uid: int) -> bool: return _index(uid) >= 0 and _has(_index(uid), Horde.STATUS_CONFUSED)).size()
		_check(mad == (3 if on else 0), "caduto il rivale, chi guardava se la prende coi vicini" if on else "senza la passiva se ne vanno e basta", mad)
		_check(uids.all(func(uid: int) -> bool: return _index(uid) < 0 or _horde._wiles.ways[_index(uid)] != HordeWiles.Way.WATCHING), "e comunque lo spettacolo è finito")
		await _clear()
	_give(SELF, "")


func _test_volo() -> void:
	for on: bool in [true, false]:
		_give(SELF, "un_volo_e_via" if on else "")
		await _calm()
		_hold(4.0)
		_squad._streak.lost(SELF)
		_check(_held() == 2.0, "ha perso due vittorie", _held())
		_swap(FERRET_HERE, SELF)
		await _frames(2)
		_swap(SELF, FERRET_HERE)
		await _frames(2)
		_check(_held() == (4.0 if on else 2.0), "rientrando dalla riserva le ritrova" if on else "senza la passiva restano perse", _held())
		await _all_in()
	_give(SELF, "un_volo_e_via")
	await _calm()
	await _ready_again(FERRET_HERE)
	_hold(3.0)
	_squad._streak.lost(SELF)
	_stand(SELF, _tamer_at() + Vector2(0.8, 0.0))
	_stand(FERRET_HERE, _tamer_at() + Vector2(-2.0, 0.0))
	await _launch(FERRET_HERE, SLIP, _at(FERRET_HERE), _at(FERRET_HERE) + Vector2(8.0, 0.0))
	await _frames(3)
	_check(_held() == 3.0, "e anche se un compagno porta via tutti con Slipstream", _held())
	_give(SELF, "")
	await _clear()


func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	_hold(3.0)
	var foe: int = _place(_at(SELF) + Vector2(3.0, 0.0))
	await _open_focus()
	await _aim_at(SELF, LAST, _horde._pos[foe])
	await _frames(20)
	_check(_says("3 vittorie di fila"), "la mira dice quante vittorie ha", _aim.card_lines())
	_check(_says("x1.8"), "e quanto vale adesso", _aim.card_lines())
	await _photo("mira_canto")
	await _press(&"focus")
	await _frames(120)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	var foe: int = _place(_at(SELF) + Vector2(2.0, 0.0))
	await _frames(3)
	_kill(foe)
	await _frames(3)
	_check(evolution._progress[SELF] == 1, "ogni incontro vinto conta per crescere", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
