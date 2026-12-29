extends Node3D
## Prova del passo L3 dei colpi legati: i fili fra i nemici (HordeLinks), con
## l'orda vera. Le mosse le finge la prova: annuncia il colpo come farà la
## squadra e manda le aree come fa il combattimento. Il tempo lo fa scorrere la
## prova, un fotogramma alla volta.
## Opzioni dopo "--":
##   --quit-at-end   si chiude da sola dopo i controlli (codice 1 se qualcosa non va)

const HORDE_SCENE: PackedScene = preload("res://scenes/horde.tscn")
const COMBAT_SCENE: PackedScene = preload("res://scenes/combat.tscn")
const CRYSTALS: TechniqueData = preload("res://data/moves/earth/crystal_shower.tres")
const PLAIN_HORDE: GDScript = preload("res://scripts/systems/horde.gd")
const CONFIG: LinksConfig = preload("res://data/config/links.tres")
const FIRE: TypeData = preload("res://data/types/fire.tres")
const NATURE: TypeData = preload("res://data/types/nature.tres")
const AIR: TypeData = preload("res://data/types/air.tres")
const LIGHTNING: TypeData = preload("res://data/types/lightning.tres")
const HOOK := MoveCharacterData.Id.HOOK

const FRAME: float = 1.0 / 60.0
const HP: float = 100000.0
const NEAR: Vector2 = Vector2(3.0, 0.0)
const FAR: Vector2 = Vector2(9.0, 0.0)
## Quanti controlli deve fare: se uno script si rompe a metà gruppo, ne mancano.
const EXPECTED_CHECKS: int = 151
const NOWHERE: Vector2 = Vector2(-30.0, -30.0)
## Specie di prova: senza elemento, debole al Fuoco, élite debole al Fuoco.
const PLAIN: int = 0
const WEAK: int = 1
const ELITE: int = 2

@export var horde: HordeLinks

var _checks: int = 0
var _failed: int = 0
var _lines: PackedStringArray = []
var _got: Dictionary = {}  # segnale -> primo valore di ogni arrivo
var _reacted_now: int = 0


func _ready() -> void:
	horde.set_process(false)  # il tempo lo fa scorrere la prova
	for signal_name: String in ["links_changed", "links_burst", "link_positions_changed", "linked_knocked_down", "link_heal_requested", "link_focus_requested", "enemies_knocked_down", "links_hit", "links_broken", "reaction_area_echoed"]:
		_listen(signal_name)
	horde.reactions_triggered.connect(func(_r: ReactionData, at: PackedVector2Array, _l: PackedVector2Array, _s: int) -> void: _reacted_now += at.size())
	await get_tree().process_frame
	_check_chain()
	_check_pieces()
	_check_max()
	_check_late_hits()
	_check_characters()
	_check_gems()
	_check_elites()
	_check_knockdowns()
	_check_heirs()
	_check_all_dead()
	_check_time()
	_check_closer()
	_check_compaction()
	_check_nested()
	_check_echo()
	_check_off()
	var all_done: bool = _checks == EXPECTED_CHECKS
	if not all_done:
		print("[NO] controlli fatti: %d, attesi: %d (un gruppo si è fermato a metà?)" % [_checks, EXPECTED_CHECKS])
	var fine: bool = _failed == 0 and all_done
	var summary: String = "Colpi legati, fili: %s (%d controlli%s)" % ["tutto come previsto" if fine else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed]
	print(summary)
	_show(summary)
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if fine else 1)


func _listen(signal_name: String) -> void:
	_got[signal_name] = []
	var count: int = 0
	for item: Dictionary in horde.get_signal_list():
		if item.name == signal_name:
			count = (item.args as Array).size()
	var keep: Callable = func(value: Variant = null) -> void: (_got[signal_name] as Array).append(value)
	horde.connect(signal_name, keep.unbind(count - 1) if count > 1 else keep)


func _heard(signal_name: String) -> Array:
	return _got[signal_name]


func _forget() -> void:
	for signal_name: String in _got:
		(_got[signal_name] as Array).clear()
	_reacted_now = 0


func _check(ok: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	if not ok:
		_failed += 1
	var line: String = ("[ok] " if ok else "[NO] ") + what + ("" if str(detail) == "" else "  (%s)" % [detail])
	print(line)
	_lines.append(line)


# --- La scena: nemici fermi --------------------------------------------------------

# 12 nemici fermi e fortissimi: 0-5 attorno a NEAR, 6-11 in fila da FAR, a 3 passi.
func _stage(kind: int = PLAIN) -> void:
	_empty()
	_add(kind, 12)
	for i: int in 12:
		horde._pos[i] = NEAR + Vector2.from_angle(TAU * i / 6.0) * 0.8 if i < 6 else FAR + Vector2(3.0 * (i - 6), 0.0)
	_step()
	_forget()


func _empty() -> void:
	horde.on_sim_speed_changed(1.0)
	horde.on_focus_changed_links(false)
	horde._hp.fill(0.0)
	horde._defeat_left.fill(0.0)
	horde._dead_pending = horde._count
	horde._remove_dead()
	horde._lying_elites = 0
	horde._elites_alive = 0
	horde._shots.clear()
	horde._end_threads()
	horde._report_count()


func _add(kind: int, count: int) -> void:
	var from: int = horde._count
	if kind == ELITE:
		horde.on_elite_requested(horde.enemy_types[ELITE])
	else:
		horde.spawn(count, kind)
	for i: int in range(from, horde._count):
		horde._hp[i] = HP
		horde._speed[i] = 0.0


func _step(seconds: float = FRAME) -> void:
	for k: int in maxi(roundi(seconds / FRAME), 1):
		horde._process(FRAME)


# Lascia chiudere la mossa in corso.
func _settle() -> void:
	_step(CONFIG.settle_seconds + 2.0 * FRAME)


func _gem(id: MoveGemData.Id) -> MoveGemData:
	for gem: MoveGemData in CONFIG.gems:
		if gem.id == id:
			return gem
	return null


# Annuncia una mossa, senza colpire.
func _start(active: Array[MoveCharacterData.Id] = [], gem: MoveGemData.Id = MoveGemData.Id.NONE, landing: float = 0.0) -> LinkShot:
	var shot := LinkShot.new()
	shot.technique = TechniqueData.new()
	shot.active = active
	shot.gem = _gem(gem)
	shot.landing = landing
	horde.on_link_shot_started(shot)
	return shot


func _attack(shot: LinkShot, damage: float = 10.0, element: TypeData = FIRE) -> AttackInfo:
	var attack := AttackInfo.new(damage, element, true)
	attack.can_react = true
	attack.technique = shot.technique if shot != null else null
	attack.source = 0
	return attack


func _hit(attack: AttackInfo, at: Vector2, radius: float) -> void:
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, radius, attack)


# Una mossa intera con un cerchio, ancora aperta.
func _shoot(at: Vector2, radius: float, active: Array[MoveCharacterData.Id] = [], gem: MoveGemData.Id = MoveGemData.Id.NONE) -> LinkShot:
	var shot: LinkShot = _start(active, gem)
	_hit(_attack(shot), at, radius)
	return shot


# Lega 0-5.
func _tie_near() -> void:
	_shoot(NEAR, 1.2)
	_settle()
	_forget()


func _linked() -> Array:
	return Array(horde._linked())


func _lost(i: int) -> float:
	return HP - horde._hp[i]


func _downed(from: int, to: int) -> int:
	var count: int = 0
	for i: int in range(from, to):
		count += 1 if horde._state[i] == Horde.STATE_DOWNED else 0
	return count


# --- La catena ----------------------------------------------------------------------

func _check_chain() -> void:
	_stage()
	_shoot(NEAR, 1.2)
	_check(_linked() == [0, 1, 2, 3, 4, 5], "6 presi = 6 legati", _linked())
	_check(_heard("links_changed") == [6], "links_changed(6), una volta", _heard("links_changed"))
	_step()
	_step()
	var shown: Array = _heard("link_positions_changed")
	_check(shown.size() == 2 and (shown[0] as PackedVector2Array).size() == 6, "le posizioni a ogni fotogramma")
	_settle()
	_check(_heard("links_broken").is_empty() and _linked().size() == 6, "la prima mossa non spezza niente")

	_forget()
	var before: PackedFloat32Array = horde._hp.duplicate()
	_shoot(horde._pos[3], 0.05)
	var each: bool = true
	for i: int in 6:
		each = each and is_equal_approx(before[i] - horde._hp[i], 10.0)
	_check(each, "un colpo su uno arriva a tutti e 6, danno intero, una volta")
	_check(_lost(6) == 0.0, "gli slegati non lo prendono")
	_check(_heard("links_hit") == [6], "links_hit(6)", _heard("links_hit"))
	_check(_heard("links_changed").is_empty(), "i legati non cambiano")

	_shoot(FAR, 0.5)
	_check(_heard("links_broken").is_empty(), "un colpo su uno slegato: finché la mossa è aperta non si decide")
	_check(is_equal_approx(before[0] - horde._hp[0], 10.0), "e non arriva ai legati")
	_settle()
	_check(_heard("links_broken").size() == 1 and _linked() == [6], "poi la catena si spezza e riparte da lui", _linked())

	_stage()
	_tie_near()
	_shoot(FAR, 0.5)
	_start()
	_check(_heard("links_broken").size() == 1 and _linked() == [6], "una mossa si chiude anche quando ne parte un'altra", _linked())

	_stage()
	_tie_near()
	_shoot(NOWHERE, 1.0)
	_settle()
	_check(_linked().size() == 6 and _heard("links_broken").is_empty() and _heard("links_hit").is_empty() and _lost(0) == 10.0, "un colpo a vuoto non cambia niente")

	_stage()
	_tie_near()
	var stranger := LinkShot.new()
	stranger.technique = TechniqueData.new()
	_hit(_attack(stranger), horde._pos[0], 0.05)
	_hit(_attack(null), FAR, 0.5)
	_settle()
	_check(_linked().size() == 6 and _lost(1) == 10.0 and _heard("links_broken").is_empty(), "mosse fuori dalla raffica e attacchi base: non corrono, non legano, non spezzano")

	# Il fulmine che cerca un carico: cade su di lui, che è un legato.
	_stage()
	_tie_near()
	horde._status[2] |= Horde.STATUS_CHARGED
	horde._charge_left[2] = 5.0
	horde._charge_damage = 0.0
	var seek: AttackInfo = _attack(_start())
	seek.seek_radius = 0.05
	_hit(seek, NEAR, 5.0)
	_check(_lost(2) == 20.0 and _lost(5) == 20.0 and _heard("links_hit") == [6], "un colpo che cerca il bersaglio corre una volta sola", [_lost(2), _lost(5)])

	# La linea: chi è lontano è spinto nel verso del colpo.
	_stage()
	_tie_near()
	var shot: LinkShot = _start()
	var push: AttackInfo = _attack(shot)
	push.knockback = 1.0
	push.max_hp_share = 0.5
	push.single_target = true
	horde.on_area_damage_requested(TechniqueData.Shape.LINE, Vector2.ZERO, Vector2(2.3, 0.0), 0.2, push)
	var share: float = horde.enemy_types[PLAIN].max_hp * 0.5
	_check(is_equal_approx(_lost(3), 20.0 + share) and is_equal_approx(_lost(0), 20.0 + share), "lungo i fili arriva anche il danno a quota di vita", _lost(0))
	_check(horde._knock[0].x > 0.9 and horde._knock[1].x > 0.0, "e la spinta, nel verso del colpo", horde._knock[0])


func _check_pieces() -> void:
	_stage()
	_tie_near()
	var shot: LinkShot = _start()
	var attack: AttackInfo = _attack(shot)
	_hit(attack, horde._pos[6], 0.1)
	_step()
	_hit(attack, horde._pos[7], 0.1)
	_step()
	_check(_lost(0) == 10.0, "mossa in tre pezzi: i primi due, su slegati, non corrono")
	_hit(attack, horde._pos[0], 0.05)
	_hit(attack, horde._pos[1], 0.05)
	var once: bool = _lost(0) == 20.0 and _lost(1) == 30.0
	for i: int in range(2, 6):
		once = once and _lost(i) == 20.0
	_check(once, "il terzo, su un legato, arriva a ognuno una volta; il quarto non corre più")
	_check(_lost(6) == 10.0 and _lost(7) == 10.0, "i legati freschi non lo riprendono")
	_settle()
	_check(_heard("links_broken").is_empty() and _linked().size() == 8, "la catena non si spezza e si allunga", _linked())

	# Un pezzo che riprende un fresco non corre.
	_stage()
	_tie_near()
	shot = _start()
	_hit(_attack(shot), FAR, 0.5)
	_hit(_attack(shot), FAR, 0.5)
	_settle()
	_check(_lost(0) == 10.0 and _linked() == [6], "due pezzi sullo stesso slegato: la catena si spezza lo stesso", _linked())


func _check_max() -> void:
	_empty()
	_add(PLAIN, 36)
	for i: int in 36:
		horde._pos[i] = Vector2(3.0 + 1.0 * i, 0.0) if i < 30 else Vector2(3.0 + i, 10.0)
	_step()
	_shoot(Vector2(3.0, 0.0), 40.0)
	_check(_linked() == range(20), "massimo 20, i più vicini al centro", _linked().size())
	_settle()
	_forget()
	# Con 20 legati, un colpo su 6 slegati: la catena riparte da tutti e 6.
	_shoot(Vector2(35.5, 10.0), 3.0)
	_check(_linked().size() == 20, "mai più di 20 anche mentre la mossa è aperta", _linked().size())
	_settle()
	_check(_linked() == range(30, 36) and _heard("links_broken").size() == 1, "con 20 legati, un colpo su 6 slegati riparte da quei 6", _linked())
	_check(_heard("links_changed") == [6], "il conto passa da 20 a 6", _heard("links_changed"))

	# Il fuoco a terra uccide un legato e tocca uno slegato: un posto solo.
	var shot: LinkShot = _full_chain(PLAIN)
	horde._hp[0] = 1.0
	_hit(_attack(shot).with_damage(1.0), horde._pos[0] + Vector2(-0.5, 0.0), 0.3)
	_check(horde._hp[0] <= 0.0 and _lost(20) == 1.0, "20 legati: il fuoco a terra ne uccide uno e tocca uno slegato")
	_check(_linked().size() == 20 and _told_most() <= 20, "e i legati non passano mai 20", _heard("links_changed"))
	_check(_linked().has(21) and not _linked().has(20), "il filo del morto va prima al suo vicino", _linked())
	# E a mossa aperta il fuoco non prenota posti per dopo.
	shot = _full_chain(PLAIN)
	horde.on_link_shot_started(_relaunch(shot))
	_hit(_attack(shot).with_damage(1.0), horde._pos[20], 0.05)
	_hit(_attack(shot), horde._pos[21], 0.05)
	_settle()
	_check(_linked() == [21], "con 20 legati il fuoco a terra non mette nessuno in attesa", _linked())
	# Lo stesso dentro un altro colpo, che ha ancora un filo da passare.
	shot = _full_chain(WEAK)
	horde._hp[0] = 1.0
	var tick: AttackInfo = _attack(shot).with_damage(1.0)
	var answer: Callable = func(_count: int) -> void: _hit(tick, horde._pos[20], 0.05)
	horde.linked_knocked_down.connect(answer, CONNECT_ONE_SHOT)
	_shoot(horde._pos[0], 0.05)
	_check(horde._hp[0] <= 0.0 and _lost(20) > 0.0 and not horde.linked_knocked_down.is_connected(answer), "20 legati: il fuoco a terra lega mentre un altro colpo ne uccide uno", [horde._hp[0], _lost(20), horde.linked_knocked_down.is_connected(answer)])
	_check(_linked().size() == 20 and _told_most() <= 20, "neanche così", _heard("links_changed"))


# 20 legati (0-19) da una mossa già chiusa, e due slegati lì vicino (20 e 21).
func _full_chain(kind: int) -> LinkShot:
	_crowd(kind, 20)
	var shot: LinkShot = _start()
	var soft: AttackInfo = _attack(shot)
	soft.can_knock_down = false
	_hit(soft, NEAR, 12.0)
	_settle()
	_add(kind, 2)
	horde._pos[20] = horde._pos[0] + Vector2(-1.0, 0.0)
	horde._pos[21] = horde._pos[0] + Vector2(-2.2, 0.0)
	_step()
	_forget()
	return shot


func _told_most() -> int:
	return (_heard("links_changed") + [0]).max()


func _check_late_hits() -> void:
	# Il fuoco a terra dopo che la mossa si è chiusa.
	_stage()
	var shot: LinkShot = _shoot(NEAR, 1.2)
	_settle()
	var tick: AttackInfo = _attack(shot).with_damage(1.0)
	horde._pos[6] = NEAR + Vector2(1.8, 0.0)
	_hit(tick, NEAR + Vector2(1.3, 0.0), 0.3)
	_check(_linked().size() == 7 and _lost(3) == 10.0 and _heard("links_hit").is_empty(), "la seconda ondata a terra lega ma non corre", _linked())
	_step(CONFIG.grace_seconds)
	_hit(tick, FAR + Vector2(3.0, 0.0), 0.5)
	_check(_linked().is_empty(), "a fili spenti non lega più")

	# Una mossa andata a vuoto, e qualcuno che entra nel fuoco molto dopo.
	_stage()
	shot = _start()
	_hit(_attack(shot), NOWHERE, 1.0)
	_step(5.0)
	_hit(_attack(shot).with_damage(1.0), NEAR, 1.2)
	_step()
	_check(_linked().is_empty() and _heard("links_changed").is_empty(), "una mossa a vuoto non accende fili molto dopo")

	# Un colpo lento che arriva dopo la mossa seguente.
	_stage()
	var slow: LinkShot = _start([], MoveGemData.Id.NONE, 1.5)
	_step(1.0)
	_shoot(NEAR, 1.2)
	_step(0.5)
	_hit(_attack(slow), horde._pos[0], 0.05)
	_check(_lost(3) == 20.0 and not slow.closed, "un colpo lento che arriva dopo la mossa seguente corre ancora")
	_settle()
	_check(slow.closed and _linked().size() == 6, "e poi si chiude")
	_stage()
	slow = _start([], MoveGemData.Id.NONE, 3.0)
	_step(1.0)
	_start()
	_step(2.2)
	_hit(_attack(slow), NEAR, 1.2)
	_step(1.8)
	_check(_linked().size() == 6, "arrivato a fili spenti li riaccende")
	_step(0.3)
	_check(_linked().is_empty(), "e dopo 2 s spariscono anche quelli")

	_check_same_move_twice()

	# Una mossa a vuoto si chiude; un suo pezzo che arriva dopo non corre.
	_stage()
	_tie_near()
	shot = _start()
	_hit(_attack(shot), NOWHERE, 1.0)
	_start()
	_hit(_attack(shot), horde._pos[0], 0.05)
	_check(_lost(0) == 20.0 and _lost(1) == 10.0 and _heard("links_hit").is_empty(), "a mossa chiusa non corre neanche un colpo che fa reagire", _lost(1))

	# Una mossa a vuoto, poi un'altra: il fuoco della prima non spezza la catena.
	_stage()
	shot = _start()
	_hit(_attack(shot), NOWHERE, 1.0)
	_shoot(NEAR, 1.2)
	_hit(_attack(shot).with_damage(1.0), FAR, 0.5)
	_settle()
	_check(_linked().size() == 7 and _heard("links_broken").is_empty(), "il fuoco di una mossa andata a vuoto poi lega soltanto", _linked())

	# Chi non colpisce non lega e non spezza nemmeno dopo.
	_stage()
	_tie_near()
	var trap := LinkShot.new()
	trap.technique = TechniqueData.new()
	trap.strikes = false
	horde.on_link_shot_started(trap)
	_hit(_attack(trap), FAR, 0.5)
	_hit(_attack(trap), horde._pos[0], 0.05)
	_settle()
	_check(_linked().size() == 6 and _lost(1) == 10.0 and _heard("links_broken").is_empty(), "una trappola che scatta non lega, non corre e non spezza")


# --- I caratteri ----------------------------------------------------------------------

# Il colpo di lancio va a vuoto: il primo a segno è uno di quelli dopo, anche se
# non fa reagire.
func _check_missed_launch() -> void:
	for silent: bool in [false, true]:
		var how: String = "il primo cristallo non trova nessuno e non parte" if silent else "il lancio va a vuoto"
		# Una mossa lenta manda il colpo anche a vuoto; una che colpisce subito può non dirlo.
		var landing: float = 0.0 if silent else 1.0
		_stage()
		_tie_near()
		var shot: LinkShot = _start([MoveCharacterData.Id.ANCHOR], MoveGemData.Id.NONE, landing)
		var later: AttackInfo = _attack(shot).with_damage(3.0)
		if not silent:
			_hit(_attack(shot), NOWHERE, 1.0)
		_hit(later, horde._pos[0], 0.05)
		_hit(later, horde._pos[1], 0.05)
		_check(shot.hit and _lost(0) == 13.0 and _lost(1) == 16.0 and _lost(5) == 13.0 and _heard("links_hit") == [6], how + ": corre il secondo colpo, una volta sola", [_lost(0), _lost(1), _lost(5)])
		_check(horde._pin_left[5] > 0.0, how + ": e i caratteri agiscono")
		_stage()
		_tie_near()
		shot = _start([], MoveGemData.Id.NONE, landing)
		later = _attack(shot).with_damage(3.0)
		if not silent:
			_hit(_attack(shot), NOWHERE, 1.0)
		_hit(later, horde._pos[8], 0.05)
		_hit(later, horde._pos[0], 0.05)
		_settle()
		_check(_linked() == [8] and _lost(1) == 10.0 and _heard("links_broken").size() == 1, how + ": il secondo colpo, su uno slegato, spezza la catena, e il terzo non corre", _linked())
		_stage()
		_tie_near()
		shot = _start([], MoveGemData.Id.NONE, landing)
		later = _attack(shot).with_damage(3.0)
		if not silent:
			_hit(_attack(shot), NOWHERE, 1.0)
		_start()
		_hit(later, horde._pos[0], 0.05)
		_check(shot.closed and _lost(1) == 10.0 and _heard("links_hit").is_empty(), how + ": dopo la mossa seguente è chiusa e non corre", _lost(1))

	# Crystal Shower vera: nessuno sotto il primo cristallo, un legato sotto il secondo.
	_stage()
	_tie_near()
	var combat: CombatSystem = COMBAT_SCENE.instantiate()
	combat.horde = horde
	add_child(combat)
	combat.set_process(false)
	combat.area_damage_requested.connect(horde.on_area_damage_requested)
	var rain := LinkShot.new()
	rain.technique = CRYSTALS.duplicate()
	rain.active = [MoveCharacterData.Id.ANCHOR]
	rain.point = Vector2(-12.0, 10.0)
	horde._pos[0] = rain.point + Vector2.from_angle(CombatSystem.GOLDEN_ANGLE) * CRYSTALS.radius * sqrt(1.5 / CRYSTALS.hits)
	_step()
	horde.on_link_shot_started(rain)
	combat.on_technique_launched(0, rain.technique, Vector2.ZERO, rain.point, rain.point)
	_check(not rain.hit and _lost(0) == 10.0, "Crystal Shower: il primo cristallo non prende nessuno")
	for k: int in 6:
		combat._process(FRAME)
		_step()
	_check(rain.hit and _lost(1) == 10.0 + CRYSTALS.damage and _heard("links_hit") == [6] and horde._pin_left[1] > 0.0, "il secondo prende un legato: corre una volta e Ancora agisce", _lost(1))
	combat.queue_free()


# La stessa mossa due volte (Richiamo): il fuoco a terra della prima arriva
# prima del colpo lento della seconda.
func _check_same_move_twice() -> void:
	_check_missed_launch()
	_stage()
	var shot: LinkShot = _shoot(NEAR, 1.2)
	_settle()
	_forget()
	var again: LinkShot = _relaunch(shot)
	horde.on_link_shot_started(again)
	var tick: AttackInfo = _attack(shot).with_damage(1.0)
	_hit(tick, FAR, 0.5)
	_check(_linked() == [0, 1, 2, 3, 4, 5, 6], "il fuoco del lancio prima lega", _linked())
	_hit(tick, horde._pos[0], 0.05)
	_check(_lost(0) == 11.0 and _lost(1) == 10.0 and _heard("links_hit").is_empty(), "ma non corre")
	_step(1.0)
	_check(not again.closed and not again.hit and _heard("links_broken").is_empty(), "e non chiude il lancio nuovo")
	_hit(_attack(again), horde._pos[0], 0.05)
	_check(_lost(1) == 20.0 and _lost(6) == 11.0 and _heard("links_hit") == [7], "poi il colpo vero corre su tutti", [_lost(1), _lost(6)])
	_settle()
	_check(again.closed and _linked().size() == 7, "e il lancio si chiude", _linked())

	# Lo stesso, ma il colpo vero prende uno slegato: la catena si spezza.
	horde.on_link_shot_started(_relaunch(shot))
	_hit(tick, horde._pos[0], 0.05)
	_hit(_attack(shot), horde._pos[8], 0.05)
	_settle()
	_check(_linked() == [8] and _heard("links_broken").size() == 1, "se il colpo vero prende uno slegato la catena si spezza, anche se il fuoco tocca un legato", _linked())

	# Chi muore per il fuoco del lancio prima non conta per il nuovo.
	_stage()
	shot = _shoot(NEAR, 1.2)
	_settle()
	_forget()
	again = _relaunch(shot)
	again.active = [MoveCharacterData.Id.HARVEST]
	horde.on_link_shot_started(again)
	horde._hp[7] = 1.0
	_hit(_attack(shot).with_damage(1.0), horde._pos[7], 0.05)
	var killed: bool = horde._hp[7] <= 0.0
	_hit(_attack(again), horde._pos[0], 0.05)
	_settle()
	_check(killed and again.hit and _heard("link_focus_requested").is_empty(), "Raccolto non conta i morti del lancio prima", _heard("link_focus_requested"))

	# Le mosse che al lancio colpiscono senza far reagire restano come prima.
	for quiet: bool in [true, false]:
		_stage()
		_tie_near()
		shot = _start()
		if quiet:
			shot.technique.leaves_mark = false
		else:
			shot.technique.effect = TechniqueData.Effect.LEAF_FAN
		_hit(_attack(shot).with_damage(10.0), horde._pos[0], 0.05)
		_check(_lost(3) == 20.0 and _heard("links_hit") == [6], "%s: corre anche il colpo che non fa reagire" % ("mossa che non lascia il segno" if quiet else "ventaglio di foglie"), _lost(3))


# La stessa mossa un'altra volta, col colpo che arriva dopo un secondo.
func _relaunch(shot: LinkShot) -> LinkShot:
	var again := LinkShot.new()
	again.technique = shot.technique
	again.landing = 1.0
	return again


func _check_characters() -> void:
	var id := MoveCharacterData.Id
	_stage()
	_tie_near()
	_shoot(FAR, 0.5, [HOOK])
	_check(_lost(0) == 20.0 and _lost(6) == 10.0 and _linked().size() == 7, "Gancio: manca i legati ma li prende, e allunga la catena", _linked())
	_settle()
	_check(_heard("links_broken").is_empty() and _linked().size() == 7, "Gancio: non spezza")
	_forget()
	_shoot(NOWHERE, 1.0, [HOOK])
	_check(_lost(0) == 30.0 and _lost(6) == 20.0 and _heard("links_hit") == [7], "Gancio a vuoto: prende tutti i legati", _heard("links_hit"))
	_stage()
	_shoot(NOWHERE, 1.0, [HOOK])
	_check(_heard("links_hit").is_empty(), "Gancio a vuoto senza legati: niente")

	_stage()
	_shoot(NEAR, 1.2)
	_settle()
	_shoot(FAR, 0.5, [HOOK, id.ANCHOR])
	_check(horde._pin_left[6] == CONFIG.anchor_seconds and horde._pin_left[0] == CONFIG.anchor_seconds and horde._pin_left[7] == 0.0, "Ancora: inchiodati i presi, anche lungo i fili", horde._pin_left[0])

	_stage()
	_tie_near()
	_shoot(FAR, 0.5, [HOOK])
	_settle()
	horde._pos[6] = NEAR + Vector2(0.0, 8.0)
	var shot: LinkShot = _start([id.PIVOT])
	_hit(_attack(shot), NEAR, 1.2)
	_check(horde._knock[6] == Vector2.ZERO, "Perno: agisce alla chiusura")
	_settle()
	_step(0.6)
	_check(absf(horde._pos[6].x - NEAR.x) < 0.5 and is_equal_approx(horde._pos[6].y, 8.0 - CONFIG.pull_max), "Perno: trascina il legato lontano", horde._pos[6])
	_check(horde._pos[7] == FAR + Vector2(3.0, 0.0), "Perno: gli slegati restano dove sono")

	_stage()
	_tie_near()
	_shoot(NEAR, 1.2, [id.SAP])
	_check(_heard("link_heal_requested").is_empty(), "Linfa: agisce alla chiusura")
	_settle()
	_check(_heard("link_heal_requested").size() == 1 and is_equal_approx(_heard("link_heal_requested")[0], 0.06), "Linfa: 1% per ognuno dei 6 legati", _heard("link_heal_requested"))
	_crowd(PLAIN, 20)
	_shoot(NEAR, 12.0, [id.SAP])
	_settle()
	_check(is_equal_approx(_heard("link_heal_requested")[0], 0.15), "Linfa con 20 legati: 15%, non 20%", _heard("link_heal_requested"))

	_stage()
	_tie_near()
	_mark(FIRE, [0])
	_forget()
	shot = _start([id.FUSE])
	_hit(_attack(shot, 1.0, NATURE), horde._pos[0], 0.05)
	_check(_reacted() == 6, "Miccia: reagisce uno, reagiscono tutti i legati", _reacted())
	_stage()
	_tie_near()
	_mark(FIRE, [0])
	_forget()
	shot = _start()
	_hit(_attack(shot, 1.0, NATURE), horde._pos[0], 0.05)
	_check(_reacted() == 1, "senza Miccia reagisce solo chi aveva il segno", _reacted())
	_stage()
	_tie_near()
	_mark(FIRE, [4])
	_forget()
	shot = _start([id.FUSE])
	_hit(_attack(shot, 1.0, NATURE), horde._pos[0], 0.05)
	_check(_reacted() == 5, "Miccia: vale anche se il primo a reagire è un legato lontano", _reacted())

	_stage()
	_tie_near()
	horde._pos[7] = NEAR + Vector2(2.2, 0.0)
	_shoot(NEAR, 1.2, [id.BLASTER])
	_check(_lost(7) == 0.0, "Detonatore: agisce alla chiusura")
	_settle()
	_check(_lost(7) > 0.0 and is_equal_approx(fmod(_lost(7), 6.0), 0.0) and _lost(6) == 0.0, "Detonatore: gli scoppi feriscono chi sta attorno col 60% del colpo", _lost(7))
	_check(_linked().is_empty() and _heard("links_changed") == [0] and _heard("links_burst").size() == 1 and (_heard("links_burst")[0] as PackedVector2Array).size() == 6, "Detonatore: 6 scoppi, non legano, i fili finiscono")
	_step()
	_check((_heard("link_positions_changed").back() as PackedVector2Array).is_empty(), "le posizioni finiscono con un elenco vuoto")

	_stage()
	_tie_near()
	horde._hp[0] = 1.0
	horde._hp[3] = 1.0
	_shoot(horde._pos[0], 0.05, [id.HARVEST])
	_settle()
	_check(_heard("link_focus_requested") == [8.0], "Raccolto: 4 Focus per ogni morto, anche lungo i fili", _heard("link_focus_requested"))
	_stage()
	for i: int in 6:
		horde._hp[i] = 1.0
	horde._hp[7] = 1.0
	horde._pos[7] = NEAR + Vector2(2.2, 0.0)
	horde._hp[0] = HP
	_shoot(NEAR, 1.2, [id.HARVEST, id.BLASTER])
	_settle()
	_check(_heard("link_focus_requested") == [24.0], "Raccolto: contano anche i morti degli scoppi", _heard("link_focus_requested"))
	_crowd(PLAIN, 20)
	horde._hp.fill(1.0)
	_shoot(NEAR, 12.0, [id.HARVEST])
	_settle()
	_check(_heard("link_focus_requested") == [40.0], "Raccolto: al massimo 40", _heard("link_focus_requested"))

	# Un colpo a vuoto non fa agire nessun carattere.
	_stage()
	_tie_near()
	_shoot(NOWHERE, 1.0, [id.PIVOT, id.SAP, id.BLASTER, id.HARVEST], MoveGemData.Id.LOAN)
	_settle()
	_check(_linked().size() == 6 and _heard("link_heal_requested").is_empty() and _heard("links_burst").is_empty() and _lost(0) == 10.0, "una mossa a vuoto non fa agire i caratteri")

	# Chi non colpisce: sui legati che ci sono, attorno al punto mirato.
	_stage()
	_tie_near()
	shot = LinkShot.new()
	shot.technique = TechniqueData.new()
	shot.strikes = false
	shot.point = NEAR + Vector2(0.0, 5.0)
	shot.active = [id.PIVOT, id.SAP, id.CLOSER, id.BLASTER]
	horde.on_link_shot_started(shot)
	_check(_heard("link_heal_requested").size() == 1 and horde._knock[0].y > 3.0, "chi non colpisce: Linfa e Perno subito, verso il punto mirato", horde._knock[0])
	_check(_linked().size() == 6 and horde._closer_on and horde._links_left == CONFIG.close_seconds, "e Chiusura; il Detonatore no")
	_stage()
	_tie_near()
	shot = LinkShot.new()
	shot.technique = TechniqueData.new()
	shot.strikes = false
	shot.point = NEAR
	shot.active = [id.SAP]
	shot.gem = _gem(MoveGemData.Id.LOAN)
	horde.on_link_shot_started(shot)
	_check(_heard("link_heal_requested").size() == 1 and _linked().is_empty() and _heard("links_changed") == [0], "Prestito su chi non colpisce: il carattere agisce, poi i fili finiscono", _linked())


# Una folla di count nemici in fila da NEAR, ancora slegati.
func _crowd(kind: int, count: int) -> void:
	_empty()
	_add(kind, count)
	for i: int in count:
		horde._pos[i] = NEAR + Vector2(1.0 * (i % 5), 1.0 * (i / 5))
	_step()
	_forget()


func _mark(element: TypeData, who: Array) -> void:
	for i: int in horde._count:
		horde._mark[i] = 0
	for i: int in who:
		horde._set_mark(i, horde._type_index[element])


# Quanti nemici hanno reagito.
func _reacted() -> int:
	return _reacted_now


func _check_gems() -> void:
	_stage()
	_tie_near()
	var shot: LinkShot = _start()
	shot.double_hit = true
	_hit(_attack(shot), Vector2(3.8, 0.0), 0.05)
	_hit(_attack(shot), FAR, 0.5)
	_check(_lost(0) == 30.0 and _lost(3) == 30.0 and _lost(6) == 10.0, "Nodo doppio: due colpi a chi era già legato, uno ai nuovi", [_lost(0), _lost(3), _lost(6)])
	_stage()
	shot = _start()
	shot.double_hit = true
	_hit(_attack(shot), NEAR, 1.2)
	_check(_lost(0) == 10.0, "Nodo doppio senza legati: un colpo solo")

	_stage()
	_tie_near()
	_shoot(NEAR, 1.2, [], MoveGemData.Id.LOAN)
	_check(_linked().size() == 6, "Prestito: agisce alla chiusura")
	_settle()
	_check(_linked().is_empty() and _heard("links_changed") == [0], "Prestito: zero fili dopo")

	_stage()
	horde._pos[7] = NEAR + Vector2(3.0, 0.0)
	horde._pos[8] = NEAR + Vector2(4.5, 0.0)
	_shoot(NEAR, 1.2, [], MoveGemData.Id.LONG_THREAD)
	_check(_linked() == [0, 1, 2, 3, 4, 5, 7] and _lost(7) == 0.0, "Filo lungo: lega anche il vicino, senza ferirlo", _linked())
	_shoot(FAR + Vector2(9.0, 0.0), 0.5)
	_settle()
	_check(_heard("links_broken").size() == 1, "il vicino legato è un legato come gli altri")


func _check_elites() -> void:
	var id := MoveCharacterData.Id
	_stage()
	_add(ELITE, 1)
	var elite: int = horde._count - 1
	horde._pos[elite] = FAR + Vector2(0.0, 5.0)
	_step()
	_shoot(horde._pos[elite], 0.5)
	_check(_linked() == [elite] and horde._stagger[elite] == 1, "élite colpito davvero: legato, una tacca", horde._stagger[elite])
	_settle()
	horde._stagger[elite] = 0
	_shoot(NEAR, 1.2, [HOOK, id.ANCHOR, id.PIVOT, id.DOMINO])
	_check(_lost(elite) > 20.0 and horde._stagger[elite] == 0, "élite lungo i fili: danno sì, tacche no", _lost(elite))
	_check(horde._pin_left[elite] == 0.0, "Ancora non inchioda l'élite")
	_settle()
	_check(horde._knock[elite] == Vector2.ZERO and horde._pos[elite] == FAR + Vector2(0.0, 5.0), "Perno non lo muove")
	var shot: LinkShot = _start()
	shot.double_hit = true
	_hit(_attack(shot), horde._pos[elite], 0.5)
	_check(horde._stagger[elite] == 1, "Nodo doppio sull'élite: una tacca sola", horde._stagger[elite])
	horde._hp[elite] = 1.0
	_forget()
	_settle()
	_shoot(horde._pos[elite], 0.5)
	_check(not _linked().has(elite) and _linked().size() == 6, "un élite sconfitto non passa il filo", _linked())


func _check_knockdowns() -> void:
	var id := MoveCharacterData.Id
	_crowd(WEAK, 20)
	_shoot_soft(NEAR, 12.0)
	_settle()
	_forget()
	_shoot(horde._pos[0], 0.05)
	_check(_linked().size() == 20 and _heard("linked_knocked_down") == [19] and _heard("enemies_knocked_down") == [1], "20 deboli a terra: 19 lungo i fili, 1 colpito davvero", [_heard("linked_knocked_down"), _heard("enemies_knocked_down")])
	_check(_downed(0, 20) == 20, "tutti e 20 a terra")

	_stage()
	_tie_near()
	horde._status[0] |= Horde.STATUS_UNBALANCED
	horde._unbalance_left[0] = 5.0
	_shoot(horde._pos[0], 0.05, [id.DOMINO])
	_check(_downed(0, 6) == 6 and _downed(6, 12) == 0, "Domino: cade uno, cadono tutti i legati", _downed(0, 12))
	_check(_heard("enemies_knocked_down") == [1] and _heard("linked_knocked_down").is_empty(), "Domino non annuncia niente")
	_stage()
	_tie_near()
	_shoot(horde._pos[0], 0.05, [id.DOMINO])
	_check(_downed(0, 12) == 0, "Domino: se nessuno cade, nessuno cade")
	horde._status[6] |= Horde.STATUS_UNBALANCED
	horde._unbalance_left[6] = 5.0
	_shoot(FAR, 0.5, [id.DOMINO])
	_check(_downed(0, 6) == 0 and _downed(6, 7) == 1, "Domino su slegati: non cade la catena che si sta spezzando")
	_hit(_attack(horde._shots.values().back()), horde._pos[0], 0.05)
	_check(_downed(0, 7) == 7, "e se un altro pezzo tocca la catena, cade anche lei", _downed(0, 7))

	# Corrente ascensionale: sollevati lungo i fili, ricadono dopo.
	_stage()
	_add(ELITE, 1)
	_step()
	horde._pos[12] = FAR + Vector2(0.0, 5.0)
	for i: int in 6:
		horde._pos[i] = NEAR + Vector2(-4.0 * i, 0.0)  # lontani: la reazione non li prende da sola
	_shoot_soft(NEAR + Vector2(-10.0, 0.0), 10.5)
	_hit(_attack_soft(horde._shots.values()[0]), horde._pos[12], 0.5)
	_settle()
	_mark(LIGHTNING, [0, 1, 2, 3, 4, 5, 12])
	horde._stagger[12] = 0
	_forget()
	var shot: LinkShot = _start()
	_hit(_attack(shot, 1.0, AIR), horde._pos[0], 0.05)
	_step(3.0)
	_check(_heard("linked_knocked_down") == [5] and _heard("enemies_knocked_down") == [1], "sollevati da una reazione lungo i fili: anche ricadere conta lungo i fili", [_heard("linked_knocked_down"), _heard("enemies_knocked_down")])
	_check(horde._stagger[12] == 0, "e l'élite sollevato non prende la tacca", horde._stagger[12])


# Un colpo che lega senza mandare a terra.
func _attack_soft(shot: LinkShot) -> AttackInfo:
	var attack: AttackInfo = _attack(shot, 1.0)
	attack.can_knock_down = false
	return attack


func _shoot_soft(at: Vector2, radius: float) -> void:
	_hit(_attack_soft(_start()), at, radius)


func _check_heirs() -> void:
	_stage()
	_tie_near()
	horde._hp[0] = 1.0
	_shoot(horde._pos[1], 0.05)
	_check(_linked() == [1, 2, 3, 4, 5, 6], "chi muore lungo i fili passa il filo al più vicino", _linked())
	_check(_lost(6) == 0.0, "e l'erede non prende il colpo")
	_stage()
	_tie_near()
	horde._hp[0] = 1.0
	horde._pos[6] = NEAR + Vector2(2.5, 0.0)
	horde._pos[7] = NEAR + Vector2(5.0, 0.0)
	_shoot(NEAR + Vector2(1.6, 0.0), 0.6)
	_check(_linked() == [1, 2, 3, 4, 5, 6, 7], "il filo passa oltre chi è stato preso dallo stesso colpo", _linked())
	_stage()
	horde._hp[0] = 1.0
	horde._hp[5] = 1.0
	_shoot(NEAR, 1.2)
	_check(_linked() == [1, 2, 3, 4, 6], "chi muore del colpo che lo legava passa il filo; il più vicino libero è uno solo", _linked())
	_stage()
	_tie_near()
	horde._hp[0] = 1.0
	horde._pos[6] = Vector2(3.8 + CONFIG.heir_radius + 0.1, 0.0)
	_shoot(horde._pos[1], 0.05)
	_check(_linked() == [1, 2, 3, 4, 5], "mai oltre 6 passi", _linked())
	_stage()
	_tie_near()
	horde._hp[0] = 0.5
	horde._apply_burn(0, 100.0, 5.0, false)
	_step(0.1)
	_check(_linked().size() == 6 and _has_at(FAR), "chi muore bruciato passa il filo", _linked().size())
	_stage()
	_tie_near()
	horde._hp[0] = 1.0
	_hit(_attack(null), NEAR + Vector2(4.0, 0.0), 3.3)
	_check(_linked() == [1, 2, 3, 4, 5], "l'erede non è uno che lo stesso colpo ha preso", _linked())
	_stage()
	_tie_near()
	horde._hp[0] = 1.0
	horde._pos[6] = Vector2(3.0, -30.0)
	horde._pos[0] = Vector2(3.0, -26.0)
	horde.on_screen_damage_requested(_attack(null))
	_check(horde._hp[0] == 1.0 and _lost(1) == 20.0, "l'All-Out prende solo chi è inquadrato")
	horde._pos[0] = NEAR
	horde._pos[6] = NEAR + Vector2(3.0, 0.0)
	horde.on_screen_damage_requested(_attack(null))
	_check(_linked() == [1, 2, 3, 4, 5] and _heard("links_broken").is_empty(), "All-Out: non spezza, e l'erede non è uno che ha preso lui", _linked())
	_stage()
	_tie_near()
	horde._hp[0] = 0.5
	_shoot(FAR, 0.5, [MoveCharacterData.Id.BLASTER])
	_settle()
	_check(_linked().is_empty(), "col Detonatore il filo non passa a nessuno", _linked())


# Se uno dei legati è in at.
func _has_at(at: Vector2) -> bool:
	for i: int in horde._linked():
		if horde._pos[i].distance_to(at) < 0.5:
			return true
	return false


func _check_all_dead() -> void:
	_empty()
	_add(PLAIN, 6)
	for i: int in 6:
		horde._pos[i] = NEAR + Vector2.from_angle(TAU * i / 6.0) * 0.8
		horde._hp[i] = 1.0
	_step()
	_shoot(NEAR, 1.2)
	_check(_linked().is_empty(), "tutti morti e nessuno vicino: 0 legati")
	_settle()
	_check(horde._count == 0, "l'orda è vuota")
	_add(PLAIN, 3)
	for i: int in 3:
		horde._pos[i] = NEAR + Vector2(i, 0.0)
	_step()
	_shoot(NEAR, 5.0)
	_settle()
	_check(_linked().size() == 3 and _lost(0) == 10.0, "il colpo dopo funziona", _linked())


# --- Il tempo ----------------------------------------------------------------------

func _check_time() -> void:
	_stage()
	_shoot(NEAR, 1.2)
	horde.on_sim_speed_changed(0.0)
	_step(5.0)
	_check(_linked().size() == 6, "a gioco fermo per 5 s i fili restano")
	horde.on_sim_speed_changed(1.0)
	_step(1.9)
	_check(_linked().size() == 6, "a gioco normale dopo 1,9 s ci sono ancora")
	_forget()
	_step(0.2)
	_check(_linked().is_empty() and _heard("links_changed") == [0], "dopo 2 s spariscono", _heard("links_changed"))
	_step(1.0)
	var empties: Array = _heard("link_positions_changed").filter(func(at: PackedVector2Array) -> bool: return at.is_empty())
	_check(empties.size() == 1, "un solo elenco vuoto alla fine", empties.size())

	_stage()
	_start([], MoveGemData.Id.NONE, 1.0)
	_check(is_equal_approx(horde._links_left, 1.0 + CONFIG.grace_seconds), "il tempo comincia dopo l'arrivo del colpo", horde._links_left)

	_stage()
	_shoot(NEAR, 1.2, [MoveCharacterData.Id.CLOSER])
	_settle()
	_step(7.8)
	_check(_linked().size() == 6, "con Chiusura dopo 7,8 s ci sono ancora")
	_step(0.3)
	_check(_linked().is_empty() and not horde._closer_on, "e dopo 8 spariscono")

	_stage()
	_tie_near()
	horde.on_focus_changed_links(true)
	horde.on_sim_speed_changed(0.1)
	_step(40.0)
	_check(_linked().size() == 6, "nel Focus i fili aspettano")
	horde.on_focus_changed_links(false)
	horde.on_sim_speed_changed(1.0)
	_shoot(horde._pos[0], 0.05)
	_check(_lost(3) == 20.0 and _linked().size() == 6, "una nuova raffica su un legato continua la catena")


func _check_closer() -> void:
	_stage()
	_shoot(NEAR, 1.2, [MoveCharacterData.Id.CLOSER])
	_settle()
	_forget()
	var base := AttackInfo.new(7.0, FIRE, false)
	base.source = 0
	_check(horde.hit_first_enemy(horde._pos[0], 0.05, base) and _lost(0) == 17.0 and _lost(3) == 17.0, "Chiusura: un attacco base che vola su un legato arriva a tutti", _lost(3))
	_check(_heard("links_hit") == [6], "links_hit anche per l'attacco base", _heard("links_hit"))
	_hit(base, horde._pos[0], 0.05)
	_check(_lost(0) == 24.0 and _lost(3) == 24.0, "anche un attacco base ad area", _lost(3))
	_check(horde.hit_first_enemy(FAR, 0.05, base), "un attacco base su uno slegato")
	_step(0.5)
	_check(_lost(3) == 24.0 and _linked().size() == 6 and _heard("links_broken").is_empty(), "non corre, non lega, non spezza")
	# I colpi dei frutti, che volano e passano sopra a tutti.
	_forget()
	var before: float = _lost(0)
	var flying := AttackInfo.new(3.0, FIRE, false)
	flying.source = 0
	flying.trace = AttackInfo.Trace.new()
	horde.on_shot_moved(horde._pos[0], 0.05, 0.0, flying)
	_check(_lost(0) == before + 3.0 and _lost(3) == before + 3.0, "e un colpo che vola coi frutti", [before, _lost(0), _lost(3)])
	horde.on_shot_moved(horde._pos[3], 0.05, 0.0, flying)
	_check(_lost(0) == before + 3.0 and _lost(3) == before + 3.0, "ma lo stesso colpo prende ognuno una volta sola", [_lost(0), _lost(3)])
	var nail := AttackInfo.new(1.0, FIRE, false)
	nail.source = 0
	nail.trace = AttackInfo.Trace.new()
	nail.trace.runs = false
	horde.on_shot_moved(horde._pos[0], 0.05, 0.0, nail)
	_check(_lost(0) == before + 4.0 and _lost(3) == before + 3.0, "un chiodo a terra punge solo chi ci sta sopra", [_lost(0), _lost(3)])
	var nobody := AttackInfo.new(7.0, FIRE, false)
	_hit(nobody, horde._pos[0], 0.05)
	_check(_lost(3) == 27.0, "un colpo senza autore non corre")
	_shoot(FAR, 0.5)
	_hit(base, horde._pos[0], 0.05)
	_check(_lost(3) == 27.0, "una mossa nuova chiude la Chiusura")

	# Un colpo che non è di una mossa riconta i legati solo se ne muore uno.
	_stage()
	_tie_near()
	# Nessuno abbastanza vicino da ereditare il filo.
	for i: int in range(6, horde._count):
		horde._pos[i] += Vector2(100.0, 0.0)
	_forget()
	_hit(nobody, horde._pos[0], 0.05)
	_check(_heard("links_changed").is_empty(), "un colpo qualsiasi non cambia i legati")
	horde._hp[0] = 1.0
	_hit(nobody, horde._pos[0], 0.05)
	_check(_heard("links_changed") == [5], "se uccide un legato il conto cambia subito", _heard("links_changed"))


# --- Gli array che si compattano, i colpi dentro i colpi -------------------------------

# Muore uno in mezzo mentre la mossa è aperta: l'ultimo prende il suo posto.
func _check_compaction() -> void:
	for connected: bool in [false, true]:
		_stage()
		_tie_near()
		for i: int in 12:
			horde._hp[i] = HP + 100.0 * i  # per riconoscerli
		var shot: LinkShot = _start()
		_hit(_attack(shot), horde._pos[11], 0.5)
		_hit(_attack(shot), horde._pos[10], 0.5)
		horde._hp[1] = 0.0
		horde._count_kill(1)
		horde._hp[8] = 0.0
		horde._count_kill(8)
		_step()
		_check(horde._count == 10 and horde._hp[1] > HP + 1000.0, "un morto in mezzo: l'ultimo prende il suo posto")
		if connected:
			_hit(_attack(shot), horde._pos[0], 0.05)
		_settle()
		var who: Array = _linked().map(func(i: int) -> int: return roundi((horde._hp[i] - HP + 20.0) / 100.0))
		who.sort()
		# Il filo dell'1 è passato al 6, il più vicino.
		_check(who == ([0, 2, 3, 4, 5, 6, 10, 11] if connected else [10, 11]), "i fili seguono i nemici giusti%s" % (", catena continuata" if connected else ", catena spezzata"), who)


# Un colpo di un altro parte mentre il primo sta correndo lungo i fili.
func _check_nested() -> void:
	_stage(WEAK)
	_shoot_soft(NEAR, 1.2)
	_settle()
	_forget()
	var other: AttackInfo = _attack(null, 5.0)
	var answer: Callable = func(_count: int) -> void: _hit(other, FAR, 0.5)
	horde.linked_knocked_down.connect(answer, CONNECT_ONE_SHOT)
	_shoot(horde._pos[0], 0.05)
	_check(_lost(6) > 0.0 and _linked().size() == 6, "un colpo partito nel mezzo non si confonde con quello che corre", _linked())
	_check(_heard("links_hit") == [6] and _heard("enemies_knocked_down") == [1, 1] and _heard("linked_knocked_down") == [5], "e ognuno ha il suo conto", [_heard("links_hit"), _heard("enemies_knocked_down"), _heard("linked_knocked_down")])


# Vampata rifà l'area del colpo una volta sola, e la Miccia non si perde.
func _check_echo() -> void:
	_stage()
	_tie_near()
	_mark(FIRE, [0])
	_forget()
	var shot: LinkShot = _start([MoveCharacterData.Id.FUSE])
	var again: AttackInfo = _attack(shot, 1.0, AIR).with_damage(1.0)
	var at: Vector2 = horde._pos[0]
	var answer: Callable = func(_r: ReactionData, _s: TechniqueData.Shape, _a: Vector2, _b: Vector2, _size: float, _attack: AttackInfo) -> void: _hit(again, at, 1.0)
	horde.reaction_area_echoed.connect(answer)
	_hit(_attack(shot, 1.0, AIR), at, 0.05)
	horde.reaction_area_echoed.disconnect(answer)
	_check(_reacted() == 6, "Miccia con Vampata: reagiscono tutti", _reacted())
	_check(_heard("reaction_area_echoed").size() == 1, "l'area rifatta è una sola", _heard("reaction_area_echoed").size())


# --- Spento -------------------------------------------------------------------------------

# Senza links_config: zero fili, e tutto uguale all'orda di prima.
func _check_off() -> void:
	var results: Array = []
	for plain: bool in [true, false]:
		var other: Horde = _make_horde(plain)
		results.append(_play(other))
		if not plain:
			_check((other as HordeLinks)._linked().is_empty(), "senza links_config: zero fili")
		other.queue_free()
	_check(results[0].size() > 100 and results[0] == results[1], "senza links_config: stessi danni, posti e cadute di Horde", results[0].size())


func _make_horde(plain: bool) -> Horde:
	var other: Node = HORDE_SCENE.instantiate()
	if plain:
		var kept: Dictionary = {}
		for item: Dictionary in other.get_property_list():
			if item.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and item.usage & PROPERTY_USAGE_STORAGE:
				kept[item.name] = other.get(item.name)
		other.set_script(PLAIN_HORDE)
		for key: String in kept:
			if key in other:
				other.set(key, kept[key])
	other.config = horde.config
	other.enemy_types = horde.enemy_types
	other.spawn_initial = false
	add_child(other)
	other.set_process(false)
	other._spawn_outline = horde._spawn_outline
	other._spawn_center = horde._spawn_center
	return other as Horde


func _play(other: Horde) -> Array:
	var told: Array = []
	other.enemies_knocked_down.connect(func(count: int) -> void: told.append(count))
	other.enemies_defeated.connect(func(total: int) -> void: told.append(total))
	other.reactions_triggered.connect(func(_r: ReactionData, at: PackedVector2Array, _l: PackedVector2Array, _s: int) -> void: told.append(at.size()))
	seed(7)
	other.spawn(40, WEAK)
	other.spawn(20, PLAIN)
	other.on_elite_requested(other.enemy_types[ELITE])
	for i: int in other._count:
		other._pos[i] = Vector2(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0))
	for k: int in 40:
		var shot := LinkShot.new()
		shot.technique = TechniqueData.new()
		shot.active = [HOOK, MoveCharacterData.Id.BLASTER, MoveCharacterData.Id.PIVOT]
		if other is HordeLinks:
			(other as HordeLinks).on_link_shot_started(shot)
		var attack: AttackInfo = _attack(shot, 4.0, [FIRE, NATURE, AIR, LIGHTNING][k % 4])
		attack.knockback = 0.5
		attack.chain_jumps = 2 if k % 5 == 0 else 0
		attack.chain_range = 4.0
		var at := Vector2(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0))
		other.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 2.0, attack)
		other.hit_first_enemy(-at, 1.0, _attack(null, 3.0))
		for f: int in 6:
			other._process(FRAME)
	for i: int in other._count:
		told.append_array([other._hp[i], other._pos[i], other._state[i], other._mark[i], other._stagger[i]])
	return told


func _show(summary: String) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	label.text = summary + "\n\n" + "\n".join(_lines)
	label.position = Vector2(24, 24)
	label.add_theme_font_size_override("font_size", 12)
	layer.add_child(label)
