class_name ZonesTrip
extends Node
## Il viaggio intero della prova sulla brughiera, coi tasti: si apre la brughiera vera,
## si liberano due roccaforti, si entra nella tana, si fa cadere il gigante, si apre il duello col boss alla
## forza di partenza, si esce e ci si ritrova nella brughiera con lo stesso primo mostro. Sta alla
## radice, così resta viva quando le scene cambiano: lo lancia ZonesChecks (--only=trip).
## Con uno schermo e --film=S guarda soltanto: la caduta e l'inizio del duello, S secondi dopo che si apre (da
## registrare con --write-movie; la riga TAGLIO dice i fotogrammi buoni). Con --shots=<cartella> li fotografa,
## uno ogni --every= fotogrammi; --skip salta la caduta con Invio.

const MOOR: String = "res://scenes/moor.tscn"
const START_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_ENTER, KEY_ENTER, KEY_ENTER]
## Chi segue, per ogni posto: la prima delle tre, con le mosse già segnate.
const OFFER_KEYS: Array[Key] = [KEY_1, KEY_ENTER]
## Più della scena più lunga (la caduta del Coro, 16 secondi).
const LONGEST: int = 1300

var _checks: int = 0
var _failures: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _ready() -> void:
	OS.add_logger(_errors)
	_go.call_deferred()


func _go() -> void:
	# Fino alla caduta non si disegna: serve --fixed-fps.
	RenderingServer.render_loop_enabled = _option("--film=", "").is_empty()
	get_tree().change_scene_to_file(MOOR)
	await _until(func() -> bool: return _now(MOOR))
	await _frames(5)
	await SquadKeys.play(self, START_KEYS.map(func(code: Key) -> Key: return {"0": KEY_X, "2": KEY_C}.get(_option("--class=", ""), code) if code == KEY_Z else code))
	await _take_offers()
	var game: Node = get_tree().current_scene
	var config: ZonesConfig = (game.get_node("ZonesWar") as ZonesWar).config
	var squad: Array = (game.get_node("DuelGate") as DuelGate).snapshot().fighters.map(func(who: DuelFighter) -> MonsterData: return who.monster)
	(game.get_node("ZonesLair") as ZonesLair).on_stronghold_freed(0)
	(game.get_node("ZonesLair") as ZonesLair).on_stronghold_freed(1)
	var tamer: Tamer = game.get_node("Tamer")
	tamer.global_position = Vector3(config.lair.x, 0.0, config.lair.y)
	tamer.position_changed.emit(tamer.global_position)
	await _frames(5)
	await _key(KEY_E)
	# Prima si guarda la soglia; poi ci si butta dentro.
	var screen: ZonesLairScreen = game.get_node("ZonesLairScreen")
	await _until(func() -> bool: return screen.is_ready_to_pick())
	await _key(KEY_1)
	await _until(func() -> bool: return not (game.get_node("ZonesThreshold") as ZonesThreshold).is_playing())
	var giant: ZonesGiant = game.get_node("ZonesGiant")
	# La scena in cui esce si salta con Invio.
	await _frames(60)
	await _key(KEY_ENTER)
	await _until(func() -> bool: return giant.is_fighting())
	_check("nella tana si affronta il gigante", giant.is_fighting())
	var film: float = float(_option("--film=", "0"))
	if film > 0.0:
		await _film(giant, film)
		return
	giant._begin(ZonesGiant.Phase.STUCK, 3.0)
	giant._begin(ZonesGiant.Phase.SPENT, giant.config.giant_spent)
	await _until(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.has_node("BossDuel"))
	var setup: DuelSetup = null
	if get_tree().current_scene.has_node("BossDuel/DuelSystem"):
		setup = (get_tree().current_scene.get_node("BossDuel/DuelSystem") as DuelSystem)._setup
	await _frames(10)
	var opened: bool = get_tree().current_scene.has_node("BossDuel")
	_check("dalla tana si apre il duello", opened)
	if opened:
		var duel: DuelSystem = get_tree().current_scene.get_node("BossDuel/DuelSystem")
		_check("il boss ha la vita di chi entra presto", duel._boss_max_hp == roundi(duel.boss.max_hp * config.boss_life.x * duel._stats.boss_life()), "%d" % duel._boss_max_hp)
		_check("e comincia a terra", duel._down and duel._setup.boss_starts_down)
		_check("e il duello riparte dai suoi occhi", setup != null and setup.opens_on_eyes)
		_check("con la squadra della brughiera", duel._setup.fighters.map(func(who: DuelFighter) -> MonsterData: return who.monster) == squad)
		# Il volto si riabbassa, ma non si rialza da solo.
		await _frames(60 * 7)
		var stage: DuelStage = get_tree().current_scene.get_node("BossDuel/DuelStage")
		_check("e resta a terra finché tocca a te", duel._down and (stage._boss as DuelBoss)._model.current_movement() == BossModel.DOWNED, str((stage._boss as DuelBoss)._model.current_movement()))
		(get_tree().current_scene.get_node("BossDuel/Ui/DuelHud") as DuelHud).exit_requested.emit()
		await _until(func() -> bool: return _now(MOOR))
		await _frames(20)
		await _take_offers()
		_check("finito il duello si torna nella brughiera", _now(MOOR))
		var again: Node = get_tree().current_scene
		var new_squad: Array = (again.get_node("DuelGate") as DuelGate).snapshot().fighters.map(func(who: DuelFighter) -> MonsterData: return who.monster)
		var select: ZonesSquadSelect = again.get_node("SquadSelect")
		var places: int = select.roster.classes[select._picked_class].field_monsters
		_check("e si riparte con lo stesso primo mostro, e gli altri offerti", new_squad.size() == places and new_squad[0] == squad[0], "%d di %d" % [new_squad.size(), places])
		_check("con la tana di nuovo chiusa", not (again.get_node("ZonesLair") as ZonesLair).is_open())
	OS.remove_logger(_errors)
	_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	print("PROVA BRUGHIERA: %d controlli, %d sbagliati" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 or _checks != 11 else 0)


# L'ultima tacca, la caduta, il duello che si apre.
func _film(giant: ZonesGiant, seconds: float) -> void:
	var folder: String = _option("--shots=", "")
	var every: int = int(_option("--every=", "4"))
	# Niente carte sopra la scena da guardare.
	var levels: ProgressionSystem = get_tree().current_scene.get_node("ProgressionSystem")
	levels.on_xp_scaled(0.0)
	# E nessuno si fa male mentre si aspetta.
	for told: Signal in [giant.tamer_struck, giant.monster_struck, (get_tree().current_scene.get_node("Horde") as Horde).tamer_hit]:
		for link: Dictionary in told.get_connections():
			told.disconnect(link["callable"])
	giant.hits = giant.config.giant_stagger - 3
	giant.stagger_changed.emit(giant.hits, giant.config.giant_stagger)
	await _until(func() -> bool: return giant.phase == ZonesGiant.Phase.STUCK)
	RenderingServer.render_loop_enabled = true
	var from: int = Engine.get_process_frames()
	# Le ultime tre tacche.
	for n: int in 3:
		await get_tree().create_timer(0.45).timeout
		giant.hits += 1
		giant.stagger_changed.emit(giant.hits, giant.config.giant_stagger)
		giant.paw_struck.emit(giant._paw, 1, false)
		giant.sound_wanted.emit(giant.hit_sound)
	giant._begin(ZonesGiant.Phase.SPENT, giant.config.giant_spent)
	var left: float = seconds
	var count: int = 0
	while left > 0.0:
		await get_tree().process_frame
		var opened: bool = get_tree().current_scene != null and get_tree().current_scene.has_node("BossDuel")
		left -= get_process_delta_time() if opened else 0.0
		count += 1
		if count == 30 and "--skip" in OS.get_cmdline_user_args():
			await _key(KEY_ENTER)
		# Quello che nessuno salva non si disegna (vale con --fixed-fps): bastano i tre fotogrammi prima della foto.
		RenderingServer.render_loop_enabled = folder.is_empty() or count % every == 0 or count % every > every - 4
		if not folder.is_empty() and count % every == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/caduta_%03d%s.jpg" % [folder, count, "_duello" if opened else ""], 0.85)
	print("TAGLIO 9 %d %d" % [from, Engine.get_process_frames()])
	get_tree().quit()


func _option(called: String, otherwise: String) -> String:
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with(called):
			return option.trim_prefix(called)
	return otherwise


# Il primo mostro è scelto: si prendono gli altri fra quelli offerti, quanti ne vuole la classe. Mentre la telecamera arriva
# nell'habitat un tasto fa solo comparire le scritte: si aspetta che la schermata accetti la scelta.
func _take_offers() -> void:
	var screen: ZonesOfferScreen = get_tree().current_scene.get_node("ZonesOfferScreen")
	await _until(screen.is_ready_to_pick)
	while screen.page() != ZonesOfferScreen.Page.CLOSED:
		for code: Key in OFFER_KEYS:
			await _until(screen.is_ready_to_pick)
			await _key(code)
	await _frames(5)


func _now(scene: String) -> bool:
	return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == scene


func _until(done: Callable) -> void:
	for n: int in LONGEST:
		if done.call():
			return
		await get_tree().process_frame


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	_failures += 0 if good else 1
	print("%s %s%s" % ["ok  " if good else "NO  ", what, "" if detail.is_empty() else " (%s)" % detail])
