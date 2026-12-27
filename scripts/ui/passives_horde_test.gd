class_name PassivesHordeTest
extends SignaturesTest
## Le 24 passive nella partita (docs/PIANO_PASSIVE.md), una per una, con la squadra vera:
## quello che promettono succede, e senza la passiva no.
## Scena: scenes/tests/test_passives_horde.tscn. Dopo "--":
##   --quit-at-end      fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --half=0|1         metà squadra: 0 furetto, talpa, colibrì e lemure; 1 gli altri
##   --only=<gruppi>    solo alcune passive (vedi PASSIVES)
##   --shots=<cartella> fotografa le mire (serve uno schermo, anche finto)
##   --film             scrive sotto quale passiva si sta provando (da filmare)
## Va lanciata con --fixed-fps 60.

const PASSIVES: Array = [
	["lama_rovente", "battistrada", "assolo", "tana_comune", "atterraggio_pesante", "imboscata", "in_formazione", "fuori_tiro", "puntiglio", "occhio_della_tempesta", "valigia_pronta", "dormiglione"],
	["angelo_custode", "niente_sprechi", "doppia_traccia", "radici_profonde", "custode", "terra_fertile", "pesca_a_strascico", "provocatore", "ne_vado_ghiotto", "mangia_tutto", "rimbalzo", "debito_di_sangue"]]
const COUNTS: PackedInt32Array = [28, 32]
const JELLYFISH: int = 0
const FIRE: TypeData = preload("res://data/types/fire.tres")
const EARTH: TypeData = preload("res://data/types/earth.tres")
const LIGHTNING: TypeData = preload("res://data/types/lightning.tres")
const EXTRA_MOVES: Array = [
	[["../body/flurry", 2], ["../earth/boulder_toss", 1], ["../fire/flare", 0], ["../lightning/skybolt", 3], ["../earth/ground_pound", 1]],
	[["../body/rend", 3], ["../water/hot_spring", 0], ["../nature/bramble_patch", 1]]]

var _reserve: ReserveSystem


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
	_reserve = _game.get_node("Reserve")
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
		_teach(OWNERS[_half][k], MOVES[_half][k])
	for extra: Array in EXTRA_MOVES[_half]:
		_teach(extra[1], extra[0])
	_squad.techniques_changed.emit(_squad._techniques, _squad._technique_owners(), _squad._technique_owner)
	for monster: int in 4:
		_give(monster, "")
	await _clear()
	for group: String in PASSIVES[_half]:
		if _only.is_empty() or _only.split(",").has(group):
			print("— %s" % group)
			_caption(group)
			await call("_test_%s" % group)
			for monster: int in 4:
				_give(monster, "")
			await _clear()
	OS.remove_logger(_errors)
	_check(_errors.count == 0, "nessun errore di script", _errors.told())
	if _only.is_empty() and _checks != COUNTS[_half]:
		_failed += 1
		print("[NO] controlli fatti: %d, attesi: %d" % [_checks, COUNTS[_half]])
	print("Le passive nell'orda (metà %d): %s (%d controlli, %d sbagliati)" % [_half, "tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


# Da filmare: nome e frase della passiva, in alto (in basso ci sono le caselle).
func _caption(group: String) -> void:
	if not OS.get_cmdline_user_args().has("--film"):
		return
	var layer: CanvasLayer = get_node_or_null("Caption") as CanvasLayer
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = "Caption"
		layer.layer = 120
		var text: Label = Label.new()
		text.name = "Text"
		text.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		text.offset_top = 110.0
		text.offset_bottom = 200.0
		text.offset_left = 60.0
		text.offset_right = -60.0
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_theme_font_size_override("font_size", 30)
		text.add_theme_constant_override("outline_size", 10)
		text.add_theme_color_override("font_outline_color", Color.BLACK)
		layer.add_child(text)
		add_child(layer)
	var passive: PassiveData = load("res://data/passives/%s.tres" % group)
	(layer.get_node("Text") as Label).text = "%s: %s" % [passive.display_name, passive.description]


func _teach(monster: int, name: String) -> void:
	if not _squad._has_move(monster, _file(name)):
		_squad._add_technique(monster, _file(name))


# Dà al mostro quella passiva sola ("" = nessuna).
func _give(monster: int, name: String) -> PassiveData:
	var passive: PassiveData = load("res://data/passives/%s.tres" % name) if name != "" else null
	_squad._passives[monster] = passive
	_squad._inborn.refresh()
	return passive


# Un nemico con quell'elemento, fermo.
func _foe(at: Vector2, hp: float = LIFE) -> int:
	return _place(at, hp)


func _hit(i: int, damage: float, element: TypeData, source: int) -> AttackInfo:
	var blow: AttackInfo = AttackInfo.new(damage, element, false)
	blow.source = source
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.1, blow)
	return blow


# Mette in coda nel Focus la mossa mirata in quel punto, coi comandi veri.
func _queue(monster: int, name: String, at: Vector2) -> void:
	await _aim_at(monster, name, at)
	await _frames(4)
	await _confirm()


func _let_go() -> void:
	_time._set_focus_active(false)
	await _until(func() -> bool: return _squad._queue_slots.is_empty(), 900)
	await _until(func() -> bool: return not _time._burst_lock, 600)
	await _frames(60)


# --- Furetto -----------------------------------------------------------------

func _test_lama_rovente() -> void:
	var at: Vector2 = _at(FERRET) + Vector2(4.0, 0.0)
	var burns: Array[float] = []
	for case: Array in [["", 1.0], ["lama_rovente", 0.0], ["lama_rovente", 1.0]]:
		_give(FERRET, case[0])
		await _ready_again(FERRET)
		_squad._ardor[FERRET] = _squad.monsters[FERRET].ardor_max * case[1]
		_strikes.clear()
		await _launch(FERRET, "../fire/flare", at, at)
		await _until(func() -> bool: return _strike_of("Flare") != null)
		burns.append(_strike_of("Flare").burn_seconds)
		await _frames(90)
	_check(burns[2] > 0.0 and burns[0] == 0.0 and burns[1] == 0.0, "Lama rovente: Flare, che non brucia, brucia solo con la passiva e l'ardore pieno", burns)


func _test_battistrada() -> void:
	_give(FERRET, "battistrada")
	var goal: Vector2 = _at(FERRET) + Vector2(7.0, 0.0)
	await _ready_again(FERRET)
	await _ready_again(MOLE)
	await _open_focus()
	await _queue(FERRET, "fleche", goal)
	await _aim_at(MOLE, "../earth/ground_pound", goal)
	await _frames(20)
	var start: Vector2 = _aim._aimed_from(_slot(MOLE, "../earth/ground_pound"))
	var end: Vector2 = LaunchForecast.home_after(_live(FERRET, "fleche"), _at(FERRET), _squad._queue_a[0], _squad._queue_b[0])
	_check(start.distance_to(end) < 1.5 and start.distance_to(_at(MOLE)) > 2.0, "Battistrada: la talpa si mira da dove arriva il furetto", [start, end, _at(MOLE)])
	_check(_said().contains("Arriva con"), "e la mira lo dice", _said())
	await _photo("battistrada")
	_launched.clear()
	await _confirm()
	await _let_go()
	_check(_launched.size() == 2 and (_launched[1][2] as Vector2).distance_to(start) < 0.3, "e lancia proprio da lì", _launched.map(func(one: Array) -> Vector2: return one[2]))


func _test_assolo() -> void:
	var own: Array[TechniqueData] = [_live(FERRET, "fleche"), _live(FERRET, "../fire/flare"), _live(FERRET, "riposte")]
	var gems: Array[MoveGemData] = [null, null, null]
	var holds: Callable = func(moves: Array[TechniqueData]) -> int:
		return range(moves.size()).filter(func(k: int) -> bool: return not LinkRules.active_at(moves, gems, k).is_empty()).size()
	var plain: int = holds.call(own)
	_give(FERRET, "assolo")
	_check(plain < 3 and holds.call(own) == 3, "Assolo: tre mosse sue, tre caratteri che valgono", [plain, holds.call(own)])
	own[1] = _live(MOLE, "../earth/ground_pound")
	_check(holds.call(own) < 3, "con un compagno in mezzo no", holds.call(own))


# --- Talpa -------------------------------------------------------------------

func _test_tana_comune() -> void:
	var told: Dictionary = {}
	var hear: Callable = func(monster: int, under: bool, _at_point: Vector2) -> void: told[monster] = under
	_squad.burrow_changed.connect(hear)
	_squad._set_underground(MOLE, true, _at(MOLE))
	_check(told.size() == 1, "senza la passiva la talpa scende da sola", told)
	_squad._set_underground(MOLE, false, _at(MOLE))
	_give(MOLE, "tana_comune")
	told.clear()
	_squad._set_underground(MOLE, true, _at(MOLE))
	var mate: int = -1
	for m: int in told:
		if m != MOLE and told[m]:
			mate = m
	_check(mate != -1 and not _squad._views[mate].visible, "Tana comune: con lei va sotto il compagno più vicino, e non si può mirare", told)
	_squad._set_underground(MOLE, false, _at(MOLE))
	_check(mate != -1 and told[mate] == false and _squad._views[mate].visible, "e tornano fuori insieme", told)
	_squad.burrow_changed.disconnect(hear)


func _test_atterraggio_pesante() -> void:
	await _fill_reserve()
	var results: Array = []
	for name: String in ["", "atterraggio_pesante"]:
		_give(MOLE, name)
		var out: int = _reserve.reserve()[0]
		_reserve.swap(MOLE, out)
		await _frames(30)
		var i: int = _foe(_squad._world_positions[out] + Vector2(1.5, 0.0))
		_reserve.swap(out, MOLE)
		await _frames(5)
		results.append(_horde._unbalance_left[i])
		await _clear()
	_check(results[0] == 0.0 and results[1] > 0.0, "Atterraggio pesante: entrando sbilancia chi è vicino", results)


func _test_imboscata() -> void:
	_give(MOLE, "imboscata")
	var home: Vector2 = _at(MOLE)
	var hide: Vector2 = home + Vector2(6.0, 0.0)
	_combat._place_trap(hide, 1.0, _file("bear_trap"), AttackInfo.new(1.0, EARTH, false))
	await _frames(20)
	await _ready_again(MOLE)
	await _open_focus()
	await _aim_at(MOLE, "fault_line", hide + Vector2(3.0, 0.0))
	await _frames(20)
	_check(_aim._aimed_from(_slot(MOLE, "fault_line")).distance_to(hide) < 0.05, "Imboscata: mirando oltre la trappola la mossa parte da lì", [_aim._aimed_from(_slot(MOLE, "fault_line")), hide])
	_check(_said().contains("di nascosto"), "e la mira lo dice", _said())
	await _photo("imboscata")
	_launched.clear()
	await _confirm()
	await _let_go()
	_check(_launched.size() == 1 and (_launched[0][2] as Vector2).distance_to(hide) < 0.3, "e parte davvero da lì", _launched.map(func(one: Array) -> Vector2: return one[2]))
	await _clear()
	await _open_focus()
	await _aim_at(MOLE, "fault_line", _at(MOLE) + Vector2(5.0, 0.0))
	await _frames(12)
	_check(not _aim._start_of(_slot(MOLE, "fault_line")).is_finite(), "senza niente in campo parte da dov'è")
	await _shut()


# --- Colibrì -----------------------------------------------------------------

func _test_in_formazione() -> void:
	var hits: Array = []
	for name: String in ["", "in_formazione"]:
		_give(HUMMER, name)
		await _ready_again(FERRET)
		var at: Vector2 = _at(FERRET) + Vector2(4.0, 0.0)
		_foe(at)
		var ran: Array[bool] = [false]
		await _launch(FERRET, "fleche", at, at)
		for n: int in 60:
			ran[0] = ran[0] or _squad._dashing[HUMMER] == 1
			await _frames(1)
		hits.append(ran[0])
		await _clear()
	_check(hits == [false, true], "In formazione: il furetto scatta e il colibrì scatta con lui", hits)


func _test_fuori_tiro() -> void:
	await _fill_reserve()
	var gains: Array[float] = []
	for name: String in ["", "fuori_tiro"]:
		_give(HUMMER, name)
		var out: int = _reserve.reserve()[0]
		_reserve.swap(HUMMER, out)
		_health._set_life(HUMMER, _health.max_life_of(HUMMER) * 0.5)
		await _frames(180)
		gains.append(_health.life_of(HUMMER) / _health.max_life_of(HUMMER) - 0.5)
		_reserve.swap(out, HUMMER)
		await _frames(10)
	_health._set_life(HUMMER, _health.max_life_of(HUMMER))
	_check(is_zero_approx(gains[0]) and gains[1] > 0.03 and gains[1] < 0.09, "Fuori tiro: tre secondi in riserva ridanno circa il 6% della vita", gains)


func _test_puntiglio() -> void:
	var passive: PassiveData = _give(HUMMER, "puntiglio")
	var i: int = _foe(_at(HUMMER) + Vector2(3.0, 0.0))
	for n: int in passive.count - 1:
		_hit(i, 1.0, null, HUMMER)
	var before: float = _horde._armor_left[i]
	_hit(i, 1.0, null, HUMMER)
	_check(before == 0.0 and _horde._armor_left[i] > 0.0, "Puntiglio: al decimo colpo di fila l'armatura si rompe", [before, _horde._armor_left[i]])
	var other: int = _foe(_at(HUMMER) + Vector2(-3.0, 0.0))
	for n: int in passive.count:
		_hit(other, 1.0, null, FERRET)
	_check(_horde._armor_left[other] == 0.0, "i colpi degli altri non contano")


# --- Lemure ------------------------------------------------------------------

func _test_occhio_della_tempesta() -> void:
	var data: MonsterData = _squad.monsters[LEMUR]
	var paces: Array[float] = []
	for case: Array in [["", 0], ["occhio_della_tempesta", 0], ["occhio_della_tempesta", data.battery_sparks]]:
		_give(LEMUR, case[0])
		_squad._battery[LEMUR] = 0
		_squad._charge_battery(LEMUR, data, case[1])
		await _frames(3)
		paces.append(_squad._boost_multiplier(FERRET, MonsterData.Stat.ATTACK_SPEED))
	_check(_near(paces[0], paces[1], 0.001) and paces[2] > paces[1] * 1.2, "Occhio della tempesta: a batteria piena i compagni attaccano più in fretta", paces)
	await _frames(120)
	_check(_squad._battery[LEMUR] == data.battery_sparks, "e la batteria resta piena", _squad._battery[LEMUR])
	_give(LEMUR, "")
	_squad._battery[LEMUR] = 0


func _test_valigia_pronta() -> void:
	await _fill_reserve()
	var results: Array = []
	for name: String in ["", "valigia_pronta"]:
		_give(LEMUR, name)
		_squad._battery[LEMUR] = 0
		var slot: int = _slot(LEMUR, "../lightning/skybolt")
		var out: int = _reserve.reserve()[0]
		_reserve.swap(LEMUR, out)
		_squad._cooldown_left[slot] = 5.0
		await _frames(420)
		results.append([_squad._battery[LEMUR], _squad._cooldown_left[slot]])
		_reserve.swap(out, LEMUR)
		await _frames(10)
	_check(results[0] == [0, 5.0] and results[1][0] == 2 and results[1][1] == 0.0, "Valigia pronta: in riserva la batteria si carica e le mosse tornano pronte", results)
	_squad._battery[LEMUR] = 0


func _test_dormiglione() -> void:
	var passive: PassiveData = _give(LEMUR, "dormiglione")
	var at: Vector2 = _at(LEMUR) + Vector2(4.0, 0.0)
	await _launch(LEMUR, "../lightning/skybolt", at, at)
	await _frames(30)
	_check(_squad._inborn.is_asleep(LEMUR), "Dormiglione: dopo la mossa dorme")
	await _ready_again(LEMUR)
	await _open_focus()
	_check(not _wheel._is_available(_slot(LEMUR, "../lightning/skybolt")) and _wheel._monster_status(LEMUR)[0] == "dorme", "e nella lista non si può scegliere", _wheel._monster_status(LEMUR))
	await _photo("dormiglione")
	await _shut()
	await _launch(FERRET, "../fire/flare", at, at)
	await _frames(30)
	_check(not _squad._inborn.is_asleep(LEMUR), "finita la raffica dopo si sveglia")
	await _ready_again(LEMUR)
	_check((await _told(LEMUR, "../lightning/skybolt", at)).contains("parte due volte"), "la mira dice che parte due volte", _said())
	await _shut()
	_strikes.clear()
	await _launch(LEMUR, "../lightning/skybolt", at, at)
	await _until(func() -> bool: return _strikes.filter(func(strike: Array) -> bool: return (strike[0] as AttackInfo).technique != null).size() >= 2, 240)
	var blows: Array = _strikes.filter(func(strike: Array) -> bool: return (strike[0] as AttackInfo).technique != null).map(func(strike: Array) -> float: return (strike[0] as AttackInfo).damage)
	_check(blows.size() >= 2 and _near(blows[1], blows[0] * passive.bonus, 0.6), "e parte due volte, la seconda a metà", blows)
	await _until(func() -> bool: return _squad._inborn.is_asleep(LEMUR))
	_health.on_monster_struck(LEMUR, 1.0, null, true)
	await _frames(2)
	_check(not _squad._inborn.is_asleep(LEMUR), "se lo colpiscono si sveglia")


# --- Medusa ------------------------------------------------------------------

func _test_angelo_custode() -> void:
	await _open_focus()
	_wheel._current = JELLYFISH
	_check(_wheel._guard_rows() == 0, "senza la passiva non si sceglie chi protegge")
	_give(JELLYFISH, "angelo_custode")
	_check(_wheel._guard_rows() == 1 and _wheel._guard_status() == "te", "Angelo custode: nella lista compare chi protegge", _wheel._guard_status())
	while _wheel._guarded != BADGER:
		var before: int = _wheel._guarded
		_wheel._guard_next()
		if _wheel._guarded == before or _wheel._guarded < 0:
			break
	_check(_wheel._guarded == BADGER and _health._guarded == BADGER, "e si può passare a un compagno", [_wheel._guarded, _health._guarded])
	await _photo("angelo_custode")
	await _shut()
	_health.on_monster_struck(BADGER, 1.0e7, null, true)
	await _frames(3)
	_check(not _health.is_down(BADGER) and _health.life_of(BADGER) > 1.0 and _squad._stage[JELLYFISH] == 0, "il colpo che stenderebbe il tasso no: la medusa torna piccola al suo posto", [_health.life_of(BADGER), _squad._stage[JELLYFISH]])
	_squad.set_stage(JELLYFISH, 2)
	_health._set_life(BADGER, _health.max_life_of(BADGER))
	_health._set_life(JELLYFISH, _health.max_life_of(JELLYFISH))


func _test_niente_sprechi() -> void:
	for monster: int in 4:
		_health._set_life(monster, _health.max_life_of(monster))
	_combat._inborn.healed(JELLYFISH, BADGER, 0.2)
	_check(_health.shield_of(BADGER) == 0.0, "senza la passiva la cura di troppo si perde")
	var passive: PassiveData = _give(JELLYFISH, "niente_sprechi")
	_combat._inborn.healed(JELLYFISH, BADGER, 0.2)
	_check(_near(_health.shield_of(BADGER) / _health.max_life_of(BADGER), 0.2, 0.01), "Niente sprechi: quella che avanza diventa scudo", _health.shield_of(BADGER))
	for n: int in 3:
		_combat._inborn.healed(JELLYFISH, BADGER, 0.2)
	_check(_near(_health.shield_of(BADGER) / _health.max_life_of(BADGER), passive.bonus, 0.01), "e non passa il suo massimo", _health.shield_of(BADGER) / _health.max_life_of(BADGER))
	await _frames(3)
	_combat._tamer_life = 1.0
	await _launch(JELLYFISH, "../water/hot_spring", _tamer_at(), _tamer_at())
	await _frames(90)
	_check(_combat._guard != null and _combat._guard.technique == null and _combat._guard.absorbs > 0.0, "anche sul domatore, con una mossa vera", _combat._guard)
	_combat._springs.clear()
	_combat._guards.clear()
	_combat._choose_guard()
	_health._drop_shield(BADGER)


func _test_doppia_traccia() -> void:
	var water: TypeData = _squad.monsters[JELLYFISH].primary_type
	var results: Array = []
	for name: String in ["", "doppia_traccia"]:
		_give(JELLYFISH, name)
		var i: int = _foe(_at(BADGER) + Vector2(4.0, 0.0))
		for pair: Array in [[EARTH, BADGER], [water, JELLYFISH]]:
			var blow: AttackInfo = AttackInfo.new(1.0, pair[0], false)
			blow.source = pair[1]
			blow.can_react = false
			_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.1, blow)
		results.append([_horde._mark[i], _horde._second_mark[i]])
		if name != "":
			var seen: Array = []
			var hear: Callable = func(reaction: ReactionData, _spots: PackedVector2Array, _links: PackedVector2Array, _source: int) -> void: seen.append(reaction.display_name)
			_horde.reactions_triggered.connect(hear)
			var spark: AttackInfo = AttackInfo.new(1.0, LIGHTNING, false)
			spark.source = BADGER
			spark.can_react = true
			_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.1, spark)
			await _frames(3)
			_horde.reactions_triggered.disconnect(hear)
			_check(seen.size() == 2, "e una mossa sola fa reagire tutti e due", seen)
		await _clear()
	_check(results[0][1] == 0 and results[1][1] != 0 and results[1][0] != results[1][1], "Doppia traccia: il segno di prima resta accanto al suo", results)


# --- Lumaca ------------------------------------------------------------------

func _bramble(at: Vector2, seconds: float = 60.0) -> void:
	var thorn: AttackInfo = AttackInfo.new(0.01, _squad.monsters[SNAIL].primary_type, false)
	thorn.source = SNAIL
	thorn.thorns = true
	thorn.leaves_mark = false
	_combat._add_bramble(TechniqueData.Shape.CIRCLE, at, at, 1.5, thorn, seconds, 0.25, SNAIL, 0, 100.0, TechniqueData.Vfx.SPIKES)


func _test_radici_profonde() -> void:
	var results: Array = []
	for name: String in ["", "radici_profonde"]:
		_give(SNAIL, name)
		var at: Vector2 = _at(BADGER) + Vector2(5.0, 0.0)
		_bramble(at)
		_horde.spawn(1, 0)
		var i: int = _horde._count - 1
		_horde._pos[i] = at
		_horde._hp[i] = LIFE
		_horde._speed[i] = 1.0
		await _frames(40)
		_horde._pos[i] = at
		await _frames(20)
		var push: AttackInfo = AttackInfo.new(1.0, null, false)
		push.source = BADGER
		push.knockback = 4.0
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.1, push)
		results.append(_horde._pin_left[i])
		await _clear()
		_combat._brambles.clear()
		_combat._burns.clear()
	_check(results[0] == 0.0 and results[1] > 1.0, "Radici profonde: chi è sui rovi e un compagno lo spinge resta impigliato", results)


func _test_custode() -> void:
	var lives: Array = []
	for name: String in ["", "custode"]:
		_give(SNAIL, name)
		var at: Vector2 = _at(SNAIL) + Vector2(2.0, 0.0)
		var move: TechniqueData = _file("bear_trap")
		_combat._place_trap(at, 1.0, move, AttackInfo.new(1.0, EARTH, false))
		_combat._traps[0][3] = 0.3
		await _frames(30)
		lives.append(_combat._traps.size())
		if name != "":
			_check(_combat._traps.size() == 1 and _combat._traps[0][3] > move.duration - 1.0, "e riparte con tutta la sua durata", _combat._traps[0][3] if not _combat._traps.is_empty() else -1.0)
			_combat._traps[0][3] = 0.3
			await _frames(30)
			_check(_combat._traps.is_empty(), "una volta sola")
			_combat._place_trap(_at(SNAIL) + Vector2(12.0, 0.0), 1.0, move, AttackInfo.new(1.0, EARTH, false))
			_combat._traps[0][3] = 0.3
			await _frames(30)
			_check(_combat._traps.is_empty(), "e solo se è vicina alla lumaca")
			_bramble(_at(SNAIL) + Vector2(1.5, 0.0), 1.0)
			await _frames(90)
			_check(_combat._brambles.any(func(bramble: CombatSystem.Bramble) -> bool: return bramble.burn[9] == 1.0 and bramble.burn[4] > 0.0), "vale anche per i rovi")
	_check(lives == [0, 1], "Custode: la trappola vicina ricomincia invece di sparire", lives)


func _test_terra_fertile() -> void:
	var passive: PassiveData
	var kinds: Array = []
	for name: String in ["", "terra_fertile"]:
		passive = _give(SNAIL, name)
		var at: Vector2 = _at(TURTLE) + Vector2(2.0, 0.0)
		_bramble(at)
		var field: CombatSystem.Bramble = _combat._brambles[-1]
		await _launch(TURTLE, "clamp_down", at, at)
		await _frames(3)
		kinds.append(field.burn[6].display_name)
		if name != "":
			var i: int = _foe(at)
			_horde._pin_left[i] = 0.0
			_horde._speed[i] = 1.0
			for n: int in 60:
				_horde._pos[i] = at + Vector2(sin(n * 0.5) * 0.4, 0.0)
				await _frames(1)
			_check(_horde._mark[i] == _horde._type_index[_squad.monsters[TURTLE].primary_type], "e chi ci cammina ne prende il segno", _horde._mark[i])
		await _clear()
		_combat._brambles.clear()
		_combat._burns.clear()
	_check(passive != null and kinds[0] == _squad.monsters[SNAIL].primary_type.display_name and kinds[1] == _squad.monsters[TURTLE].primary_type.display_name, "Terra fertile: i rovi prendono l'elemento di chi li colpisce", kinds)


# --- Tartaruga ---------------------------------------------------------------

func _test_pesca_a_strascico() -> void:
	var goals: Array = []
	for name: String in ["", "pesca_a_strascico"]:
		_give(TURTLE, name)
		var i: int = _foe(_at(TURTLE) + Vector2(6.0, 0.0))
		var trap: Vector2 = _at(TURTLE) + Vector2(6.0, 3.0)
		_combat._place_trap(trap, 1.0, _file("bear_trap"), AttackInfo.new(1.0, EARTH, false))
		await _frames(20)
		goals.append(_horde._trawled_to(i, [_at(TURTLE), 0.0, 0.0, TURTLE, 0.0, 99]).distance_to(trap) < 0.1)
		await _clear()
	_check(goals == [false, true], "Pesca a strascico: chi è all'amo passa prima sulla trappola", goals)


func _test_provocatore() -> void:
	var elites: EliteAttacks = _game.get_node("EliteAttacks")
	await _launch(TURTLE, "clamp_down", _at(TURTLE) + Vector2(2.0, 0.0), _at(TURTLE) + Vector2(2.0, 0.0))
	await _frames(5)
	_check(elites._taunter(Vector2.ZERO) == -1, "senza la passiva non provoca nessuno")
	await _ready_again(TURTLE)
	var passive: PassiveData = _give(TURTLE, "provocatore")
	await _launch(TURTLE, "clamp_down", _at(TURTLE) + Vector2(2.0, 0.0), _at(TURTLE) + Vector2(2.0, 0.0))
	await _frames(5)
	_check(elites._taunter(Vector2.ZERO) == TURTLE, "Provocatore: dopo una mossa gli élite mirano lei", elites._taunts)
	var aimed: Array = []
	var hear: Callable = func(monster: int, _attack: int, active: bool) -> void:
		if active:
			aimed.append(monster)
	elites.monster_targeted.connect(hear)
	var kind: EnemyData = load("res://data/enemies/fire_elite.tres")
	elites.on_elite_spawned(9001, kind, _at(TURTLE) + Vector2(3.0, 0.0))
	elites._elites[9001]["cooldown"] = 0.0
	elites._try_attack(9001, elites._elites[9001], kind)
	_check(aimed == [TURTLE], "e l'attacco di un élite va davvero su di lei", aimed)
	elites._elites.erase(9001)
	elites.monster_targeted.disconnect(hear)
	await _frames(roundi(passive.seconds * 60.0) + 120)
	_check(elites._taunter(Vector2.ZERO) == -1, "e dopo un po' passa")


func _test_ne_vado_ghiotto() -> void:
	var chart: TypeChart = _health.config.type_chart
	var types: Array[TypeData] = []
	types.assign(_health._elements[TURTLE])
	var weak: TypeData
	for element: TypeData in _horde._type_bit:
		if chart.matchup(element, types) < 0:
			weak = element
	_health._set_life(TURTLE, _health.max_life_of(TURTLE))
	_health.on_monster_struck(TURTLE, 100.0, weak, true)
	var hurt: float = _health.max_life_of(TURTLE) - _health.life_of(TURTLE)
	_health._set_life(TURTLE, _health.max_life_of(TURTLE))
	_give(TURTLE, "ne_vado_ghiotto")
	var slot: int = _slot(TURTLE, "clamp_down")
	_squad._cooldown_left[slot] = 6.0
	_health.on_monster_struck(TURTLE, 100.0, weak, true)
	_check(hurt > 0.0 and _health.life_of(TURTLE) == _health.max_life_of(TURTLE) and _squad._cooldown_left[slot] == 0.0, "Ne vado ghiotto: %s non le fa niente e una mossa è pronta" % weak.display_name, [hurt, _squad._cooldown_left[slot]])
	_health.on_monster_struck(TURTLE, 100.0, null, true)
	_check(_health.life_of(TURTLE) < _health.max_life_of(TURTLE), "gli altri colpi li sente")
	_health._set_life(TURTLE, _health.max_life_of(TURTLE))


# --- Tasso -------------------------------------------------------------------

func _test_mangia_tutto() -> void:
	var results: Array = []
	for name: String in ["", "mangia_tutto"]:
		_give(BADGER, name)
		var prey: int = _foe(_at(BADGER) + Vector2(1.0, 0.0), 5.0)
		var burn: AttackInfo = AttackInfo.new(0.5, FIRE, false)
		burn.source = JELLYFISH
		burn.burn_damage_per_second = 0.01
		burn.burn_seconds = 30.0
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[prey], _horde._pos[prey], 0.1, burn)
		_hit(prey, 100.0, null, BADGER)
		await _frames(2)
		var next: int = _foe(_at(BADGER) + Vector2(-3.0, 0.0))
		_hit(next, 1.0, null, BADGER)
		await _frames(2)
		results.append(_horde._burn_left[next] > 0.0)
		await _clear()
	_check(results == [false, true], "Mangia tutto: gli stati di chi ha sbranato passano al prossimo graffio", results)


func _test_rimbalzo() -> void:
	var waits: Array = []
	for name: String in ["", "rimbalzo", "rimbalzo"]:
		_give(BADGER, name)
		var down: bool = waits.size() < 2
		await _ready_again(BADGER)
		var at: Vector2 = _at(BADGER) + Vector2(2.0, 0.0)
		var i: int = _foe(at)
		if down:
			_horde._state[i] = Horde.STATE_DOWNED
			_horde._down_left[i] = 8.0
			await _frames(5)
		await _launch(BADGER, "ravage", _at(BADGER), at)
		await _frames(40)
		waits.append(_squad._cooldown_left[_slot(BADGER, "ravage")])
		await _clear()
	_check(waits[0] > 1.0 and waits[1] == 0.0 and waits[2] > 1.0, "Rimbalzo: se prende chi è a terra Ravage non va in ricarica", waits)


func _test_debito_di_sangue() -> void:
	var slot: int = _slot(BADGER, "ravage")
	await _ready_again(BADGER)
	await _open_focus()
	_time.focus = 5.0
	_time.focus_amount_changed.emit(_time.focus, _time.config.focus_max)
	await _frames(1)
	_check(not _wheel._is_available(slot), "senza la passiva col Focus finito non si sceglie")
	var passive: PassiveData = _give(BADGER, "debito_di_sangue")
	var at: Vector2 = _at(BADGER) + Vector2(2.0, 0.0)
	_check(_wheel._is_available(slot), "Debito di sangue: adesso sì", _wheel._technique_status(slot))
	var full: int = _tamer.hp
	await _aim_at(BADGER, "ravage", at)
	await _frames(12)
	await _photo("debito_di_sangue")
	var missing: float = _wheel._cost_of(slot) - _time.focus
	await _confirm()
	var paid: int = full - _tamer.hp
	_check(_squad._queue_slots.has(slot) and _near(paid, missing * passive.heal_fraction * _tamer.data.max_hp, 1.01) and paid > 0, "il Focus che manca lo paga in vita", [missing, paid])
	_squad.on_unqueue_requested()
	await _frames(3)
	_check(_near(_tamer.hp, full, 1.01), "e se la toglie dalla coda la vita torna", [full, _tamer.hp])
	await _shut()
	_time.focus = _time.config.focus_max


# --- Attrezzi ----------------------------------------------------------------

func _fill_reserve() -> void:
	if _reserve.reserve().is_empty():
		_reserve._debug_step()
		await _frames(20)
