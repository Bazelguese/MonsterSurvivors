extends "res://scripts/ui/duel_moments_test.gd"
## La camera del duello in tutto quello che non è una mossa né un attacco del boss
## (docs/superpowers/specs/2026-12-28-camera-duello-design.md, passo K4): gli ordini del
## domatore, gli effetti che partono da soli, chi va a terra. Con 1, 2, 3 e 4 mostri.
## Opzioni dopo "--": --quit-at-end, --part=k/n (da lanciare insieme), --only=orders|lone|falls,
## --case=<inizio del nome> solo quelli, --tell scrive le misure, --old-camera la camera di prima,
## --film=<cartella> li fotografa, --reel li mette in fila da registrare (--write-movie).

const Effect = DuelMoveEffect.Kind
const Acts = preload("res://scripts/ui/duel_acts_test.gd")
const RUN_MAX: float = 30.0
const TURN_MAX: float = 150.0
const CLOSEST: float = 1.6
## Per quanti istanti gli occhi del boss possono uscire: il ruggito e la caduta li muovono.
const EYES_OUT: int = 6
## Al più quanto dura ognuno, dall'inizio alla scelta dopo.
const LONGEST: float = 2.4

var _tells: bool = false
var _reel: bool = false
var _moves: Dictionary = {}


func _ready() -> void:
	CONFIG_DUEL.set(&"interventions", true)
	CONFIG_DUEL.set(&"orders", false)
	_moves = Acts.all_moves()
	var part: Vector2i = Vector2i.ONE
	var wanted: String = ""
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--part="):
			part = Vector2i(option.trim_prefix("--part=").get_slice("/", 0).to_int(), option.get_slice("/", 1).to_int())
		elif option.begins_with("--only="):
			_only = option.trim_prefix("--only=")
		elif option.begins_with("--case="):
			wanted = option.trim_prefix("--case=")
		elif option.begins_with("--set="):
			# Per provare un altro numero della camera: --set=order_turn:-4.
			CONFIG.flow.set(option.get_slice("=", 1).get_slice(":", 0), option.get_slice(":", 1).to_float())
		elif option.begins_with("--film="):
			_film = option.trim_prefix("--film=")
	_tells = OS.get_cmdline_user_args().has("--tell")
	_reel = OS.get_cmdline_user_args().has("--reel")
	if not _film.is_empty():
		DirAccess.make_dir_recursive_absolute(_film)
		# Si disegna solo attorno alle foto, se no ci vogliono minuti (vuole --fixed-fps; niente particelle GPU).
		RenderingServer.render_loop_enabled = false
	var n: int = 0
	for case: Array in _cases():
		var title: String = "%s, %d" % [case[0], case[1]]
		if not wanted.is_empty() and not Array(wanted.split("|")).any(func(one: String) -> bool: return title.begins_with(one)):
			continue
		n += 1
		if n % part.y == part.x - 1:
			await _run(title, case)
	print("La camera negli altri momenti: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


# [nome, quanti mostri, come ci si arriva, da quale segnale si guarda, fino a quale, chi è il protagonista].
func _cases() -> Array[Array]:
	var out: Array[Array] = []
	for count: int in [1, 2, 3, 4]:
		if _part("orders"):
			for order: DuelOrderData in _all_orders():
				if _suits(order, count):
					out.append([order.display_name, count, _give.bind(order, count), "order_given", "choices_offered"])
		if _part("lone"):
			for case: Array in [["brucia", []], ["area che resta", [Effect.LINGER]], ["creature", [Effect.CREATURES]], ["tutto insieme", [Effect.CREATURES, Effect.LINGER, Effect.LINGER]], ["trappola", [Effect.TRAP]]]:
				out.append([case[0], count, _leave_on_field.bind(count, case[1]), "turn_changed", "interventions_offered"])
			out.append(["colpo che torna", count, _wait_return.bind(count), "strikes_incoming", "choices_offered"])
			out.append(["scoppio in ritardo", count, _light_keg.bind(count), "burst_incoming", "choices_offered"])
		if _part("falls"):
			for who: int in count:
				if count > 1:
					out.append(["cade il %d" % (who + 1), count, _knock.bind(count, who, 1), "boss_attack_finished", "_"])
			out.append(["si salva", count, _knock.bind(count, 0, 3), "boss_attack_finished", "_"])
			out.append(["salva il domatore", count, _knock.bind(count, -1, 3), "boss_attack_finished", "_"])
			out.append(["il boss cade", count, _floor_boss.bind(count), "boss_downed", "_"])
			out.append(["si infuria", count, _anger.bind(count), "turn_changed", "interventions_offered"])
			out.append(["dorme", count, _lull.bind(count), "turn_changed", "choices_offered"])
	return out


# --- Come ci si arriva ---

# Tutti usano l'attacco base, con queste cose lasciate sul campo; vuoto = il boss brucia.
func _leave_on_field(count: int, kinds: Array) -> void:
	await _open(count)
	var left: Array = kinds.duplicate()
	for title: String in _moves:
		for effect: DuelMoveEffect in (_moves[title] as TechniqueData).duel.effects:
			var duel: DuelMoveData = (_moves[title] as TechniqueData).duel
			var shown: bool = duel.trigger_sheet != null and effect.damage > 0.0 if effect.kind == Effect.TRAP else DuelStageConfig.again_sheet_of(_moves[title]) != null
			if left.has(effect.kind) and shown:
				left.erase(effect.kind)
				_put_down(_moves[title], effect)
	_check("ci sono le cose da lasciare sul campo", left.is_empty(), str(left))
	if kinds.is_empty() or kinds.size() > 1:
		(_duel.get("_states") as DuelStates).apply(TypeData.ElementState.BURN)
	await _end_turn(count)


func _put_down(move: TechniqueData, effect: DuelMoveEffect) -> void:
	var item: DuelMoves.Placed = DuelMoves.Placed.new()
	item.effect = effect
	item.kind = effect.kind
	item.move = move
	item.element = move.type
	item.owner = 0
	item.choice = 1
	item.turns = 3
	item.count = 1
	item.power = 1.0
	item.damage = effect.damage
	(_duel.get("_moves") as DuelMoves).placed.append(item)


# Fa agire tutti, e si ferma all'ultimo colpo: da lì si guarda.
func _end_turn(count: int) -> void:
	for k: int in count:
		_events.clear()
		_duel.on_action_chosen(0)
		if k < count - 1:
			await _wait_for("choices_offered")
	await _wait_for("action_resolved")


# Powder Keg si posa adesso e scoppia quando tocca di nuovo alla squadra.
func _light_keg(count: int) -> void:
	await _open(count)
	_teach(KEG)
	for k: int in count:
		_events.clear()
		_duel.on_action_chosen(1 if k == 0 else 0)
		if k < count - 1:
			await _wait_for("choices_offered")
	await _take_hits(0, 99)


func _wait_return(count: int) -> void:
	await _leave_on_field(count, [Effect.RETURN])
	await _take_hits(0, 99)


# Il boss colpisce who (-1 = il domatore) quando gli resta un punto di vita.
func _knock(count: int, who: int, stage: int) -> void:
	await _open(count)
	_duel._boss_attack_count = _duel.config.monster_target_every - 1 if who >= 0 else 0
	if who >= 0:
		_duel._stage_now[who] = stage
		_duel._dealt_by.fill(0)
		_duel._dealt_by[who] = 5000
		_duel._life[who] = 1.0
	else:
		# Di solito il boss punta i mostri: qui basta che la scena sia quella.
		_duel._dealt_by[0] = 5000
		_duel.boss_attack_started.connect(func(_attack: BossAttackData, _index: int) -> void: _stage.moments().saved(0, _name_of(0), true))
	_events.clear()
	_duel._end_player_turn()
	await _take_hits(who, 1)


# Incassa gli attacchi, fino alla fine dell'ultimo (o del turno del boss).
func _take_hits(who: int, attacks: int) -> void:
	var from: float = _clock
	while _clock - from < 30.0:
		await get_tree().process_frame
		if _duel.get("_ring_open") and who != -1:
			_press(&"focus_accept")
		if not _hud.state.help_rows.is_empty() and _hud.state.helping:
			_duel.on_action_chosen(0)
		var done: int = _count("boss_attack_finished")
		if attacks < 99 and done >= attacks:
			return
		if attacks == 99 and _count("burst_incoming") + _count("strikes_incoming") > 0:
			return


func _floor_boss(count: int) -> void:
	await _open(count)
	_duel._stagger = _duel._stagger_max - 1
	_duel._mark = null
	_events.clear()
	_duel.on_action_chosen(1)


func _anger(count: int) -> void:
	await _open(count)
	_duel._boss_hp = roundi(_duel._boss_max_hp * CONFIG_DUEL.low_hp_fraction) - 1
	await _end_turn(count)


func _lull(count: int) -> void:
	await _open(count)
	_duel.set("_sleepy", true)
	await _end_turn(count)


# --- Come si guarda ---

func _run(title: String, case: Array) -> void:
	var watch: Array = []
	var ends: String = case[4]
	await (case[2] as Callable).call()
	var from: float = _clock
	while _count(case[3]) == 0 and _clock - from < 12.0:
		await get_tree().process_frame
	_check("%s: succede" % title, _count(case[3]) > 0)
	watch.append(DuelCameraWatch.new(_stage, (_hud.part_rects()["boss"] as Rect2).end.y))
	var eye: DuelCameraWatch = watch[0]
	var plate: float = (_hud.part_rects()["boss"] as Rect2).end.y
	var began: float = _clock
	var heard: int = _count(ends)
	var aimed: int = _count("boss_target_changed")
	var before: Vector3 = _camera.place().eye()
	var strays: float = 0.0
	# Fotogrammi in cui la schermata c'è prima che ci sia da scegliere.
	var early: int = 0
	var kept: String = ""
	var shots: Array[float] = [0.1, 0.4, 0.7, 1.0, 1.3, 1.6, 2.0, 2.4]
	while _clock - began < 6.0:
		await get_tree().process_frame
		# Con la schermata via la barra del boss non c'è (se non è lei che resta).
		eye.set("_plate", plate if not _hud.state.away or _hud.state.stays.has(1) else 0.0)
		eye.step(get_process_delta_time(), -2, true)
		early += int(not _hud.state.away and _count("boss_target_changed") == aimed and _count(ends) == heard)
		if kept.is_empty() and _hud.is_away():
			kept = _kept()
		strays = maxf(strays, before.distance_to(_camera.place().eye()))
		if not _film.is_empty() and not shots.is_empty() and _clock - began >= shots[0] - 0.09:
			RenderingServer.render_loop_enabled = true
		if not _film.is_empty() and not shots.is_empty() and _clock - began >= shots[0]:
			await RenderingServer.frame_post_draw
			RenderingServer.render_loop_enabled = false
			get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [_film, title.replace(" ", "_").replace(",", ""), roundi(shots.pop_front() * 100.0)])
		if ends != "_" and _count(ends) > heard or ends == "_" and not _stage.busy_for() > 0.0 and _clock - began > 0.2:
			break
	var lasted: float = _clock - began
	if _reel:
		await _pause(0.8)
	if _tells:
		print("%s: %.2f s, strada %.1f | %s %s" % [title, lasted, strays, eye.text(), eye.where])
	_check("%s: la camera non corre" % title, eye.fastest <= RUN_MAX, "%.0f %s" % [eye.fastest, eye.where.get(&"fastest")])
	_check("%s: e non gira di scatto" % title, eye.fastest_turn <= TURN_MAX, "%.0f %s" % [eye.fastest_turn, eye.where.get(&"fastest_turn")])
	_check("%s: non è mai ferma" % title, eye.still == 0, "%d su %d" % [eye.still, eye.frames])
	_check("%s: al massimo uno stacco" % title, eye.cuts <= 1, str(eye.cuts))
	if not case[4] == "_":
		# Quando cade uno dei nostri si guarda lui: lì il boss può restare fuori.
		_check("%s: niente davanti agli occhi del boss" % title, eye.eyes_covered <= EYES_OUT, "%d fotogrammi" % eye.eyes_covered)
	if case[3] == "order_given":
		_check("%s: gli occhi del boss restano nello schermo" % title, eye.eyes_out <= EYES_OUT, "%d fotogrammi" % eye.eyes_out)
		_check("%s: non dura troppo" % title, lasted <= LONGEST, "%.2f" % lasted)
	_check("%s: la schermata torna solo quando c'è da scegliere" % title, early == 0, "%d fotogrammi" % early)
	if case[3] == "order_given":
		_check("%s: resta il pezzo che l'ordine tocca, e solo quello" % title, kept == _wanted(case[0], case[1]), "%s, non %s" % [kept, _wanted(case[0], case[1])])
	_check("%s: non passa addosso a nessuno" % title, eye.nearest > CLOSEST and eye.lowest > 0.25, "%.1f da %d, bassa %.1f" % [eye.nearest, eye.nearest_who, eye.lowest])


# Quello che si legge ancora mentre la schermata è via: le caselle (per numero), il resto per nome.
func _kept() -> String:
	var out: PackedStringArray = PackedStringArray()
	var parts: Dictionary = _hud.get("_parts")
	for title: String in ["banner", "boss", "chips", "meters", "bench"]:
		if not (parts[title] as DuelHudPart).shown_texts().is_empty():
			out.append(title)
	var strip: DuelSquadStrip = parts["squad"]
	for i: int in _hud.state.fighter_count() + 1:
		if strip.shown_texts().any(func(line: Dictionary) -> bool: return strip.cell_rect(i).grow(40.0).has_point((line["rect"] as Rect2).get_center())):
			out.append(str(i))
	return ", ".join(out)


func _wanted(order: String, count: int) -> String:
	match order:
		"Concentrati":
			return "meters"
		"Punta il debole":
			return "boss"
		"Cambia":
			return "bench, %d" % mini(1, count - 1)
		"Soccorri", "Angelo custode":
			return "1"
		"Stesso elemento":
			# Il primo l'ha appena usato.
			return ", ".join(range(1, count).map(func(i: int) -> String: return str(i)))
	return ", ".join(range(count).map(func(i: int) -> String: return str(i)))
