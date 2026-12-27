class_name SignaturesTest
extends CommonMovesTest
## Le firme riviste col passo N7 (docs/nuovo_sistema/firme.md), lanciate dalla squadra
## vera e mirate nel Focus: Riposte, Flèche, Fault Line, Undermine, Wing Frenzy,
## Heartpiercer, Blow a Fuse, Unfurl, Clamp Down, Third Eye e Ravage. In più Latch On,
## la presa del tasso, le mosse che arrivano con lo stadio, Backlash, Feast e il fuoco che
## Powder Keg si prende.
## Scena: scenes/tests/test_signatures.tscn. Dopo "--":
##   --quit-at-end      fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --half=0|1         metà squadra: 0 furetto, talpa, colibrì e lemure; 1 gli altri
##   --only=<gruppi>    solo alcuni gruppi (vedi HALVES)
##   --shots=<cartella> fotografa la mira (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const TEAMS: Array = [[KEY_X, KEY_1, KEY_3, KEY_5, KEY_6, KEY_ENTER, KEY_ENTER, KEY_ENTER], [KEY_X, KEY_4, KEY_7, KEY_8, KEY_2, KEY_ENTER, KEY_ENTER, KEY_ENTER]]
const HALVES: Array = [["riposte", "crepa", "battito", "adesso", "fuoco"], ["rovi", "amo", "fame", "balzo", "presa", "elenchi", "contraccolpo", "banchetto"]]
const HALF_CHECKS: PackedInt32Array = [28, 33]
const MOVES: Array = [["riposte", "fleche", "fault_line", "undermine", "wing_frenzy", "heartpiercer", "blow_a_fuse", "../fire/powder_keg"], ["unfurl", "clamp_down", "third_eye", "ravage", "../body/latch_on", "../body/backlash", "../body/feast"]]
const OWNERS: Array = [[0, 0, 1, 1, 2, 2, 3, 0], [1, 2, 3, 3, 3, 2, 3]]
const MOLE: int = 1
const HUMMER: int = 2
const LEMUR: int = 3
const SNAIL: int = 1
const TURTLE: int = 2
const BADGER: int = 3
const DAMAGE_ROOM: float = 0.6

var _half: int = 0
var _strikes: Array = []  # [colpo, a, b] dei lanci e delle crepe


func _enter_tree() -> void:
	_game = GAME.instantiate()
	add_child(_game)


func _run() -> void:
	OS.add_logger(_errors)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--half="):
			_half = arg.trim_prefix("--half=").to_int()
	_squad = _game.get_node("Squad")
	_horde = _game.get_node("Horde")
	_combat = _game.get_node("CombatSystem")
	_tamer = _game.get_node("Tamer")
	_health = _game.get_node("MonsterHealth")
	_aim = _game.get_node("AimPreview")
	_wheel = _game.get_node("TechniqueWheel")
	_time = _game.get_node("TimeSystem")
	_squad.technique_launched.connect(func(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void: _launched.append([slot, technique, origin, a, b]))
	_combat.area_damage_requested.connect(func(_shape: TechniqueData.Shape, a: Vector2, b: Vector2, _size: float, attack: AttackInfo) -> void: _strikes.append([attack, a, b]))
	await _frames(5)
	for code: Key in TEAMS[_half]:
		await _key(code)
	await _frames(10)
	_game.get_node("RunSystem").process_mode = Node.PROCESS_MODE_DISABLED
	for name: String in ["MonsterLevels", "MovesSystem", "ProgressionSystem"]:
		_horde.enemies_defeated_by.disconnect(_game.get_node(name).on_enemies_defeated_by)
	_horde.enemies_defeated.disconnect(_game.get_node("ProgressionSystem").on_enemies_defeated)
	_health.set_process(false)
	for monster: int in 4:
		_squad.set_stage(monster, 2)
	for k: int in MOVES[_half].size():
		if not _squad._has_move(OWNERS[_half][k], _file(MOVES[_half][k])):
			_squad._add_technique(OWNERS[_half][k], _file(MOVES[_half][k]))
	_squad.techniques_changed.emit(_squad._techniques, _squad._technique_owners(), _squad._technique_owner)
	await _clear()
	for group: String in HALVES[_half]:
		if _only.is_empty() or _only.split(",").has(group):
			print("— %s" % group)
			await call("_test_%s" % group)
	OS.remove_logger(_errors)
	_check(_errors.count == 0, "nessun errore di script", _errors.told())
	if _only.is_empty() and _checks != HALF_CHECKS[_half]:
		_failed += 1
		print("[NO] controlli fatti: %d, attesi: %d" % [_checks, HALF_CHECKS[_half]])
	print("Le firme (metà %d): %s (%d controlli, %d sbagliati)" % [_half, "tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


# --- Riposte ---

func _test_riposte() -> void:
	var move: TechniqueData = _live(FERRET, "riposte")
	_squad._since_tamer_hit = INF
	await _power_of(FERRET, "riposte", _tamer_at())  # la prima della raffica vale di più (Duellista)
	var plain: float = await _power_of(FERRET, "riposte", _tamer_at())
	_squad.on_tamer_damaged(1)
	var fresh: float = await _power_of(FERRET, "riposte", _tamer_at())
	_check(_near(fresh, plain * (1.0 + move.avenge_bonus), DAMAGE_ROOM), "Riposte: col domatore appena colpito fa x%s" % (1.0 + move.avenge_bonus), [plain, fresh])
	_squad.on_tamer_damaged(1)
	await _frames(roundi(move.avenge_seconds * 60.0) + 20)
	var late: float = await _power_of(FERRET, "riposte", _tamer_at())
	_check(_near(late, plain, DAMAGE_ROOM), "passati %s secondi torna quello di sempre" % move.avenge_seconds, [plain, late])
	_squad.on_tamer_damaged(1)
	_check((await _told(FERRET, "riposte", _tamer_at())).contains("Domatore colpito: x2.5"), "e la mira lo dice", _said())
	await _shut()


# --- Fault Line e Undermine ---

func _test_crepa() -> void:
	var line: TechniqueData = _live(MOLE, "fault_line")
	_squad._set_burrow_charge(MOLE, 0.0)
	await _frames(1)
	var home: Vector2 = _at(MOLE)
	var foe: int = _place(home + Vector2(3.0, 0.0))
	_strikes.clear()
	await _launch(MOLE, "fault_line", home, home + Vector2(line.attack_range, 0.0))
	await _frames(3)
	var first: float = LIFE - _horde._hp[foe]
	var struck: AttackInfo = _strike_of("Fault Line")
	await _photo("fault_line")
	_check(first > 0.0 and _combat._cracks.size() == 1, "Fault Line ferisce e la crepa resta a terra", [first, _combat._cracks.size()])
	await _frames(60)
	_check(_near(LIFE - _horde._hp[foe], first, 0.01), "da sola la crepa non fa altro")
	_strikes.clear()
	await _ready_again(MOLE)
	var far: Vector2 = home + Vector2(0.0, 7.0)
	await _launch(MOLE, "undermine", far, far)
	await _until(func() -> bool: return _combat._cracks.is_empty())
	await _frames(3)
	var again: AttackInfo = _strike_of("Fault Line", false)
	_check(again != null and struck != null and _near(again.damage, struck.damage * line.crack_share, 0.05) and not again.can_react, "quando la talpa riemerge la crepa si riapre, a metà", [struck.damage if struck != null else -1.0, again.damage if again != null else -1.0])
	await _photo("fault_line_again")
	_check(LIFE - _horde._hp[foe] > first, "e riprende chi c'è sopra", [first, LIFE - _horde._hp[foe]])
	await _clear()
	await _launch(MOLE, "fault_line", _at(MOLE), _at(MOLE) + Vector2(line.attack_range, 0.0))
	await _frames(roundi(line.crack_seconds * 60.0) + 10)
	_check(_combat._cracks.is_empty(), "senza Undermine dopo %s secondi si chiude" % line.crack_seconds)
	await _clear()


# --- Wing Frenzy e Heartpiercer ---

func _test_battito() -> void:
	var most: float = _squad.monsters[HUMMER].heartbeat_max
	var move: TechniqueData = _live(HUMMER, "wing_frenzy")
	_squad._set_heartbeat(HUMMER, 0.0)
	await _launch(HUMMER, "wing_frenzy", _at(HUMMER), _at(HUMMER))
	await _frames(roundi((move.duration - 1.2) * 60.0))
	_check(_near(_squad.heartbeat_of(HUMMER), most, 0.001), "Wing Frenzy: il battito resta al massimo", _squad.heartbeat_of(HUMMER))
	var foe: Vector2 = _at(HUMMER) + Vector2(3.0, 0.0)
	_place(foe)
	await _launch(HUMMER, "heartpiercer", foe, foe)
	_check(_near(_squad.heartbeat_of(HUMMER), most, 0.001), "Heartpiercer lo usa e non lo spende", _squad.heartbeat_of(HUMMER))
	await _frames(100)
	await _ready_again(HUMMER)
	_squad._set_heartbeat(HUMMER, most)
	await _launch(HUMMER, "heartpiercer", foe, foe)
	_check(_near(_squad.heartbeat_of(HUMMER), 0.0, 0.001), "finito il tempo lo spende come sempre", _squad.heartbeat_of(HUMMER))
	await _clear()


# --- Quanto farebbe adesso ---

func _test_adesso() -> void:
	for case: Array in [[FERRET, "fleche", "_ardor", 6.0], [MOLE, "fault_line", "_burrow_charge", 8.0], [HUMMER, "heartpiercer", "_heartbeat", 7.0], [LEMUR, "blow_a_fuse", "_battery", 5]]:
		var full: float = await _promised(case[0], case[1], case[2], case[3])
		var empty: float = await _promised(case[0], case[1], case[2], 0)
		_check(full > empty and empty > 0.0, "%s: con la riserva promette di più" % _file(case[1]).display_name, [empty, full])
	# Le aree vere: l'Ardore e la batteria allargano il disegno della mira.
	_squad._ardor[FERRET] = 10.0
	await _told(FERRET, "fleche", _at(FERRET) + Vector2(4.0, 0.0))
	_check(_aim.drawn_move(_slot(FERRET, "fleche")).radius > _live(FERRET, "fleche").radius * 1.5, "Flèche: la mira mostra l'area con l'Ardore di adesso", _aim.drawn_move(_slot(FERRET, "fleche")).radius)
	await _photo("fleche")
	await _shut()
	_squad._ardor[FERRET] = 0.0
	_squad._battery[LEMUR] = 10
	await _told(LEMUR, "blow_a_fuse", _at(LEMUR))
	_check(_aim.drawn_move(_slot(LEMUR, "blow_a_fuse")).radius > _live(LEMUR, "blow_a_fuse").radius * 1.8, "Blow a Fuse: la mira mostra l'area con la batteria di adesso", _aim.drawn_move(_slot(LEMUR, "blow_a_fuse")).radius)
	await _photo("blow_a_fuse")
	await _shut()
	_squad._battery[LEMUR] = 0


# Mira la mossa con quella riserva, legge quanto promette, poi la lancia davvero e
# controlla che il colpo sia quello.
func _promised(monster: int, name: String, store: String, value: Variant) -> float:
	await _ready_again(monster)
	_squad.get(store)[monster] = value
	var at: Vector2 = _at(monster) + Vector2(4.0, 0.0)
	_place(at)
	await _told(monster, name, at)
	var said: String = _said()
	var number: float = said.get_slice("Adesso: ", 1).to_float() if said.contains("Adesso: ") else -1.0
	_squad.get(store)[monster] = value
	await _frames(2)
	_strikes.clear()
	_launched.clear()
	await _confirm()
	_time._set_focus_active(false)
	await _until(func() -> bool: return _strike_of(_file(name).display_name) != null, 900)
	var attack: AttackInfo = _strike_of(_file(name).display_name)
	_check(attack != null and absf(attack.damage - number) <= maxf(1.0, number * 0.03), "%s (%s): la mira promette %d e il colpo ne fa altrettanti" % [_file(name).display_name, value, roundi(number)], attack.damage if attack != null else said)
	await _until(func() -> bool: return not _time._burst_lock, 600)
	await _frames(60)
	await _clear()
	return number


# --- Unfurl ---

func _test_rovi() -> void:
	var move: TechniqueData = _live(SNAIL, "unfurl")
	for k: int in 3:
		var at: Vector2 = _at(SNAIL) + Vector2.from_angle(TAU * k / 3.0) * 2.0
		var thorn: AttackInfo = AttackInfo.new(0.01, _squad.monsters[SNAIL].primary_type, false)
		thorn.source = SNAIL
		_combat._add_bramble(TechniqueData.Shape.CIRCLE, at, at, 0.8, thorn, 60.0, 0.25, SNAIL, 0, 100.0, TechniqueData.Vfx.SPIKES)
	await _told(SNAIL, "unfurl", _at(SNAIL))
	# Coi tre della prova anche quelli che la lumaca lascia camminando.
	var near: int = _combat._brambles.filter(func(bramble: CombatSystem.Bramble) -> bool: return _combat._bramble_touches(bramble, _at(SNAIL), _at(SNAIL), move.radius)).size()
	_check(near >= 3 and _aim._strip_spots.size() == near and _said().contains("Strappa %d rovi" % near), "Unfurl: accende i rovi che strapperebbe e dice quanti sono", [near, _said()])
	await _photo("unfurl")
	var number: float = _said().get_slice("Adesso: ", 1).to_float()
	_strikes.clear()
	await _confirm()
	_time._set_focus_active(false)
	await _until(func() -> bool: return _strike_of("Unfurl") != null, 900)
	var attack: AttackInfo = _strike_of("Unfurl")
	_check(attack != null and absf(attack.damage - number) <= 1.0 and number > move.damage * 1.2, "e il colpo fa quello che la mira ha promesso (%d)" % roundi(number), attack.damage if attack != null else -1.0)
	await _until(func() -> bool: return not _time._burst_lock, 600)
	await _frames(60)
	await _clear()


# --- Clamp Down ---

func _test_amo() -> void:
	var at: Vector2 = _at(TURTLE) + Vector2(1.6, 0.0)
	var caught: int = _place(at)
	_place(at + Vector2(0.0, 0.5))
	await _told(TURTLE, "clamp_down", at)
	_check(_aim._hooked.is_empty(), "Clamp Down: senza nessuno all'amo non accende niente", _aim._hooked)
	_horde._status[caught] |= Horde.STATUS_HOOKED
	_horde._hook_left[caught] = 50.0
	await _point_at(at + Vector2(0.2, 0.0))
	_check(_aim._hooked.size() == 1 and _aim._hooked[0].distance_to(_horde._pos[caught]) < 0.1, "accende solo chi è all'amo", _aim._hooked)
	await _photo("clamp_down")
	await _shut()
	await _frames(3)
	_check(_aim._hooked.is_empty(), "chiusa la mira si spegne", _aim._hooked)
	await _clear()


# --- Third Eye ---

func _test_fame() -> void:
	var at: Vector2 = _at(BADGER) + Vector2(3.0, 0.0)
	_squad._set_hunger(BADGER, 0.0)
	await _told(BADGER, "third_eye", at)
	_check(not _said().contains("uscire dalla sua zona"), "Third Eye con poca fame: nessun avviso", _said())
	await _shut()
	_squad._set_hunger(BADGER, 6.0)
	await _told(BADGER, "third_eye", at)
	_check(_said().contains("uscire dalla sua zona"), "con la fame che lo farebbe uscire, la mira avvisa", _said())
	await _shut()
	_squad._set_hunger(BADGER, 0.0)
	await _frames(5)


# --- Ravage ---

func _test_balzo() -> void:
	var move: TechniqueData = _live(BADGER, "ravage")
	var far: float = move.pounce_range * 0.8
	for case: Array in [["davanti e lontano", Vector2(far, 0.8), true], ["alle spalle", Vector2(-4.0, 0.0), false], ["troppo lontano", Vector2(move.pounce_range + 1.5, 0.0), false], ["davanti ma non terrorizzato", Vector2(far, 0.8), false]]:
		await _ready_again(BADGER)
		_squad._set_hunger(BADGER, 0.0)
		var home: Vector2 = _at(BADGER)
		var foe: int = _place(home + case[1])
		if case[0] != "davanti ma non terrorizzato":
			_horde._status[foe] |= Horde.STATUS_TERROR
			_horde._terror_left[foe] = 50.0
		await _frames(4)
		home = _at(BADGER)
		var to: Vector2 = home + Vector2(move.attack_range, 0.0)
		await _launch(BADGER, "ravage", home, to)
		await _frames(30)
		var start: Vector2 = _launched[0][3] if not _launched.is_empty() else Vector2.INF
		var leapt: bool = start.distance_to(home) > 1.0
		var ferito: bool = _horde._hp[foe] < LIFE
		_check(leapt == case[2] and (ferito or not case[2]), "Ravage, preda %s: %s" % [case[0], "le salta addosso e la colpisce" if case[2] else "colpisce davanti a sé"], [home, start, LIFE - _horde._hp[foe]])
		if case[2]:
			_check(start.distance_to(_horde._pos[foe]) < 3.0 and start.distance_to(home) <= move.pounce_range, "atterra vicino alla preda, mai oltre la portata", [start, _horde._pos[foe]])
		await _frames(30)
		await _clear()
	# Nel Focus la mira mostra già il colpo dove salterà, e quanto farebbe con la fame.
	var prey: int = _place(_at(BADGER) + Vector2(far, 0.0))
	_horde._status[prey] |= Horde.STATUS_TERROR
	_horde._terror_left[prey] = 500.0
	_squad._set_hunger(BADGER, 7.0)
	await _told(BADGER, "ravage", _at(BADGER) + Vector2(3.0, 0.0))
	# Il mostro si è mosso intanto: la preda torna davanti a lui, e la mira pure.
	_horde._pos[prey] = _at(BADGER) + Vector2(far, 0.0)
	await _point_at(_at(BADGER) + Vector2(3.0, 0.0))
	await _frames(10)
	var drawn: PackedVector2Array = _aim._drawn_points(_slot(BADGER, "ravage"), _aim._aim_a, _aim._aim_b)
	_check(drawn[0].distance_to(_at(BADGER)) > 1.0, "nel Focus la mira mostra il colpo dove salterà", [drawn, _at(BADGER)])
	await _photo("ravage")
	var number: float = _said().get_slice("Adesso: ", 1).to_float()
	_strikes.clear()
	await _confirm()
	_time._set_focus_active(false)
	await _until(func() -> bool: return _strike_of("Ravage") != null, 900)
	var attack: AttackInfo = _strike_of("Ravage")
	_check(attack != null and absf(attack.damage - number) <= 1.5, "e il colpo fa quello che ha promesso (%d)" % roundi(number), attack.damage if attack != null else -1.0)
	await _until(func() -> bool: return not _time._burst_lock, 600)
	await _frames(60)
	await _clear()


# --- Latch On ---

func _test_presa() -> void:
	var name: String = "../body/latch_on"
	var move: TechniqueData = _live(BADGER, name)
	await _ready_again(BADGER)
	_squad._set_hunger(BADGER, 0.0)
	var foe: int = _place(_at(BADGER) + Vector2(3.5, 0.0))
	_place(_at(BADGER) + Vector2(3.5, 1.2))
	_strikes.clear()
	await _launch(BADGER, name, _horde._pos[foe], _horde._pos[foe])
	await _frames(20)
	_check(_horde._status[foe] & Horde.STATUS_STUN != 0 and _horde._status[foe + 1] == 0, "Latch On ferma un nemico solo", [_horde._status[foe], _horde._status[foe + 1]])
	var near: float = _at(BADGER).distance_to(_horde._pos[foe])
	# Conta solo la presa: un attacco base dei compagni può capitare lo stesso.
	var bites: Array = _strikes.filter(func(strike: Array) -> bool: return (strike[0] as AttackInfo).technique == move and (strike[0] as AttackInfo).damage > 0.0)
	_check(near < 1.6 and bites.is_empty(), "il mostro gli è addosso, senza ferirlo", [near, bites.size()])
	await _photo("latch_on")
	var where: Vector2 = _at(BADGER)
	await _frames(roundi(move.stun_seconds * 60.0) - 60)
	_check(_at(BADGER).distance_to(where) < 0.05 and _squad._held[BADGER] == 1, "restano fermi tutti e due finché lo tiene", [_at(BADGER), where])
	await _frames(60)
	_check(_squad._held[BADGER] == 0 and _horde._status[foe] & Horde.STATUS_STUN == 0, "poi molla, e il mostro torna libero", [_squad._held[BADGER], _horde._status[foe]])
	# Se il nemico cade il mostro non resta lì ad aspettare.
	await _clear()
	await _ready_again(BADGER)
	_squad._set_hunger(BADGER, 0.0)
	foe = _place(_at(BADGER) + Vector2(3.0, 0.0), 10.0)
	await _launch(BADGER, name, _horde._pos[foe], _horde._pos[foe])
	await _frames(30)
	var kill: AttackInfo = AttackInfo.new(1.0e6, null, false)
	kill.leaves_mark = false
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[foe], _horde._pos[foe], 2.0, kill)
	await _frames(5)
	_check(_squad._held[BADGER] == 0, "se il nemico cade il mostro è subito libero", _squad._surface_left[BADGER])
	# L'alterazione: chi tiene prende di più dagli altri.
	await _clear()
	_alter(BADGER, name)
	await _ready_again(BADGER)
	_squad._set_hunger(BADGER, 0.0)
	foe = _place(_at(BADGER) + Vector2(3.0, 0.0))
	await _launch(BADGER, name, _horde._pos[foe], _horde._pos[foe])
	await _frames(20)
	_check(_near(_horde._armor_bonus[foe], 0.3, 0.01), "con l'alterazione chi tiene prende il 30% in più", _horde._armor_bonus[foe])
	await _frames(roundi(move.stun_seconds * 60.0))
	await _clear()


# --- Powder Keg si prende il fuoco ---

func _test_fuoco() -> void:
	var name: String = "../fire/powder_keg"
	var move: TechniqueData = _live(FERRET, name)
	await _ready_again(FERRET)
	var at: Vector2 = _at(FERRET) + Vector2(4.0, 0.0)
	var cold: int = _place(at)
	var hot: int = _place(at + Vector2(0.0, 1.0))
	await _launch(FERRET, name, at, at)
	await _frames(roundi(move.fuse_seconds * 60.0) - 6)
	_horde._status[hot] |= Horde.STATUS_BURN
	_horde._burn_left[hot] = 5.0
	_horde._burn_dps[hot] = 20.0
	_horde._burn_steps[hot] = 1
	var left: float = 0.0
	for k: int in 40:
		if _horde._status[hot] & Horde.STATUS_BURN == 0:
			break
		left = _horde._burn_left[hot]
		await _frames(1)
	var plain: float = LIFE - _horde._hp[cold]
	var burned: float = 20.0 * (5.0 - left)
	var more: float = LIFE - _horde._hp[hot] - plain - burned
	_check(plain > 0.0 and _near(more, 20.0 * left * move.eats_burn, 2.0), "Powder Keg: chi brucia prende subito il fuoco che gli restava, x%s" % move.eats_burn, [plain, more, 20.0 * left])
	_check(_horde._status[hot] & Horde.STATUS_BURN == 0, "e si spegne")
	await _clear()


# --- Backlash ---

func _test_contraccolpo() -> void:
	var name: String = "../body/backlash"
	var move: TechniqueData = _live(TURTLE, name)
	await _ready_again(TURTLE)
	_health.on_squad_healed()
	_tamer.on_heal_requested(1.0)
	_tamer._vulnerability = 1.0
	var foe: int = _place(_tamer_at() + Vector2(2.0, 0.0))
	var far: int = _place(_tamer_at() + Vector2(move.payback_radius + 3.0, 0.0))
	await _launch(TURTLE, name, _tamer_at(), _tamer_at())
	await _frames(3)
	await _photo("backlash")
	_check(_horde._hp[foe] == LIFE, "Backlash: al lancio non colpisce")
	var hp: int = _tamer.hp
	var whole: float = _tamer.data.max_hp * move.shield_share
	_tamer.take_damage(whole * 0.5)
	_check(_tamer.hp == hp and _horde._hp[foe] == LIFE, "lo scudo ferma il colpo, e aspetta", [hp, _tamer.hp])
	_strikes.clear()
	_tamer.take_damage(whole * 0.5 + 0.1)
	await _frames(2)
	await _photo("backlash_torna")
	var struck: AttackInfo = _strike_of("Backlash")
	_check(struck != null and _near(struck.damage, move.damage, move.damage * 0.35) and _horde._hp[foe] < LIFE and _horde._hp[far] == LIFE, "rotto, restituisce tutto a chi è vicino", [struck.damage if struck != null else -1.0, move.damage])
	var full: float = struck.damage if struck != null else 0.0
	# A scudo mezzo pieno, quando scade.
	await _ready_again(TURTLE)
	await _launch(TURTLE, name, _tamer_at(), _tamer_at())
	await _frames(3)
	_tamer.take_damage(whole * 0.5)
	_strikes.clear()
	await _until(func() -> bool: return _strike_of("Backlash") != null, roundi(move.duration * 60.0) + 60)
	struck = _strike_of("Backlash")
	_check(struck != null and _near(struck.damage, full * 0.5, 1.5), "se scade restituisce solo quello che ha fermato", [struck.damage if struck != null else -1.0, full * 0.5])
	# Su un mostro, e senza colpi.
	await _ready_again(TURTLE)
	await _launch(TURTLE, name, _at(BADGER), _at(BADGER))
	await _frames(3)
	_strikes.clear()
	_health.on_monster_struck(BADGER, LIFE * 0.01, null, true)
	await _frames(2)
	_check(_strike_of("Backlash") != null, "sul mostro: rotto dal colpo di un élite, restituisce")
	_health.on_squad_healed()
	await _ready_again(TURTLE)
	await _launch(TURTLE, name, _tamer_at(), _tamer_at())
	_strikes.clear()
	await _frames(roundi(move.duration * 60.0) + 60)
	_check(_strike_of("Backlash") == null, "se non ferma niente non succede niente")
	_tamer.on_heal_requested(1.0)
	await _clear()


# --- Feast ---

func _test_banchetto() -> void:
	var name: String = "../body/feast"
	var move: TechniqueData = _live(BADGER, name)
	_health.on_squad_healed()
	_tamer.on_heal_requested(1.0)
	await _ready_again(BADGER)
	var home: Vector2 = _at(BADGER)
	var up: int = _place(home + Vector2(1.6, 0.4))
	var down: int = _place(home + Vector2(1.6, -0.4))
	_horde._state[down] = Horde.STATE_DOWNED
	_horde._down_left[down] = 5.0
	_tamer.take_damage(_tamer.data.max_hp * 0.5)
	var hp: int = _tamer.hp
	_strikes.clear()
	# Gli attacchi base degli altri, che possono partire nello stesso momento, non c'entrano.
	_horde._hp[up] = LIFE
	_horde._hp[down] = LIFE
	await _launch(BADGER, name, home, home + Vector2(2.0, 0.0))
	var plain: float = LIFE - _horde._hp[up]
	var fallen: float = LIFE - _horde._hp[down]
	await _frames(3)
	await _photo("feast")
	_check(plain > 0.0 and _near(fallen / plain, move.downed_damage_multiplier * _horde.combat_config.downed_damage_taken * (1.0 + _horde._downed_bonus), 0.05), "Feast: chi è a terra prende il doppio", [plain, fallen])
	_check(_tamer.hp - hp == roundi(_tamer.data.max_hp * move.fallen_heal) or absi(_tamer.hp - hp - roundi(_tamer.data.max_hp * move.fallen_heal)) <= 1, "e il domatore, che sta peggio, recupera", [hp, _tamer.hp])
	# Tanti a terra: c'è un massimo; e stavolta sta peggio il tasso.
	await _clear()
	_tamer.on_heal_requested(1.0)
	_health.on_monster_struck(BADGER, _health.max_life_of(BADGER) * 0.3, null, true)
	home = _at(BADGER)
	for k: int in 14:
		var i: int = _place(home + Vector2(1.7, 0.0).rotated((k - 6.5) * 0.08))
		_horde._state[i] = Horde.STATE_DOWNED
		_horde._down_left[i] = 5.0
	await _ready_again(BADGER)
	var life: float = _health.life_of(BADGER)
	await _launch(BADGER, name, home, home + Vector2(2.0, 0.0))
	await _frames(3)
	var back: float = (_health.life_of(BADGER) - life) / _health.max_life_of(BADGER)
	_check(_near(back, move.fallen_heal_max, 0.01), "con tanti nemici non passa il massimo, e se sta peggio lui la vita è sua", [back, move.fallen_heal_max])
	_health.on_squad_healed()
	await _clear()


# --- Le mosse che arrivano con lo stadio ---

func _test_elenchi() -> void:
	var badger: MonsterData = _squad.monsters[BADGER]
	_check(badger.stage_move_entries(1).is_empty() and badger.stage_move_entries(2).size() == 1 and badger.stage_move_entries(3).size() == 2, "il tasso: Eye Beam allo stadio 2, Latch On al 3", badger.stage_move_entries(3).size())
	var moves: MovesSystem = _game.get_node("MovesSystem")
	moves._pending.clear()
	for monster: int in moves._seen.size():
		(moves._seen[monster] as Dictionary).clear()
		(moves._moves[monster] as Array).clear()
	moves.on_monster_stages_changed(PackedInt32Array([1, 1, 1, 2]))
	_check(moves._pending.size() == 1 and moves._pending[0][1].display_name == "Eye Beam", "arrivato allo stadio la mossa si propone", moves._pending.size())
	moves.on_monster_stages_changed(PackedInt32Array([1, 1, 2, 2]))
	_check(moves._pending.size() == 2 and moves._pending[1][1].display_name == "Tail Sweep", "una volta sola, e solo a chi la può imparare", moves._pending.size())
	moves._pending.clear()


# --- Aiuti ---

func _file(name: String) -> TechniqueData:
	return load("res://data/moves/signatures/%s.tres" % name)


# Il danno del colpo di lancio della mossa.
func _power_of(monster: int, name: String, at: Vector2) -> float:
	await _ready_again(monster)
	if _squad.monsters[monster].ardor_max > 0.0:
		_squad._ardor[monster] = 0.0
	_strikes.clear()
	await _launch(monster, name, at, at)
	await _until(func() -> bool: return _strike_of(_file(name).display_name) != null, 60)
	var attack: AttackInfo = _strike_of(_file(name).display_name)
	await _until(func() -> bool: return _squad._held[monster] == 0, 60)
	return attack.damage if attack != null else -1.0


# Il colpo di lancio della mossa (o, con launch falso, uno di quelli dopo).
func _strike_of(title: String, launch: bool = true) -> AttackInfo:
	for strike: Array in _strikes:
		var attack: AttackInfo = strike[0]
		if attack.technique != null and attack.technique.display_name == title and attack.can_react == launch:
			return attack
	return null


# Apre il Focus, mira la mossa in at e risponde cosa dice il foglietto.
func _told(monster: int, name: String, at: Vector2) -> String:
	await _ready_again(monster)
	await _open_focus()
	await _aim_at(monster, name, at)
	await _frames(20)
	return _said()


func _said() -> String:
	if _aim._chosen < 0:
		return "(nessuna mira)"
	return " / ".join(PackedStringArray(_aim.card_lines().map(func(line: Array) -> String: return line[0])))


# Lascia la mira e chiude il Focus senza lanciare.
func _shut() -> void:
	await _press(&"focus")
	await _press(&"focus")
	_time._set_focus_active(false)
	await _frames(40)
