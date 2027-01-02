extends Node
## Prova della notte scorsa (LastNight), con le scene vere: si perde nella brughiera, si riparte e qualcuno aspetta;
## dal duello lo stesso; vinta, si dimentica; l'arena, il Bosco e chi gioca da solo non lo toccano. Gli eventi in
## sé li prova test_zones_checks (--only=events_night). Sta alla radice: resta viva quando le scene cambiano.
## tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_last_night.tscn
## (si chiude da sola)

const MOOR: String = "res://scenes/moor.tscn"
const ARENA: String = "res://scenes/main.tscn"
const DUEL: String = "res://scenes/boss_duel_run.tscn"
const KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]
const LONGEST: int = 900

var _checks: int = 0
var _failures: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _ready() -> void:
	OS.add_logger(_errors)
	LastNightSandbox.enter()
	# Qui le scene sono quelle vere: deve bastare la regola di tutti.
	LastNight.on_trial = false
	_move_to_root.call_deferred()


func _move_to_root() -> void:
	var root: Window = get_tree().root
	get_parent().remove_child(self)
	root.add_child(self)
	get_tree().current_scene = null
	_run()


func _run() -> void:
	_file_checks()
	await _moor_checks()
	await _other_checks()
	OS.remove_logger(_errors)
	_check("nessun errore in tutta la prova", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	LastNightSandbox.leave()
	print("LA NOTTE SCORSA: %d controlli, %d sbagliati" % [_checks, _failures])
	get_tree().quit(0 if _failures == 0 else 1)


# --- Il file --------------------------------------------------------------------------------

func _file_checks() -> void:
	var guardians: Array[EnemyData] = (load("res://data/config/zones_spike.tres") as ZonesConfig).guardians
	_check("senza file non c'è nessuno", LastNight.read() == null and LastNight.kinds_of(null, guardians).is_empty())
	var look: TamerLook = TamerLook.new()
	look.families[2] = &"diver"
	LastNightSandbox.lose(PackedStringArray(["talpa_geode:2", "falena:1", "geco"]), "alla Fonte calda", load("res://data/classes/stratega.tres"), look)
	var night: LastNight.Night = LastNight.read()
	var wardrobe: GearWardrobeData = load("res://data/tamer/gear_wardrobe.tres")
	_check("si ricorda chi c'era, a che stadio e dove", night != null and night.members.size() == 3 and night.members[0].stage == 2 and night.members[2].stage == 0 and night.where == "alla Fonte calda", "")
	_check("e la classe", LastNight.class_of(night) == load("res://data/classes/stratega.tres"), "")
	var worn: TamerLook = LastNight.look_of(night, wardrobe)
	_check("e i vestiti, mescolati compresi", worn.families[2] == &"diver" and worn.families[0] == &"", str(worn.families))
	night.families = [&"bruciato", &"", &"", &"", &""]
	_check("un pezzo che non c'è più torna quello della classe", LastNight.look_of(night, wardrobe).families[0] == &"", "")
	_check("sono le creature del gioco, tutte e tre", LastNight.kinds_of(night, guardians).size() == 3, "")
	night.members[1].line = "drago"
	_check("se una non c'è più non aspetta nessuno", LastNight.kinds_of(night, guardians).is_empty(), "")
	for broken: String in ["", "{", "[]", "3", "{\"mostri\": 4}", "{\"mostri\": []}", "{\"mostri\": [5]}", "{\"mostri\": [{\"linea\": 5}]}", "{\"mostri\": [null]}"]:
		_write(broken)
		_check("un file rovinato non è nessuno: %s" % (broken if not broken.is_empty() else "vuoto"), LastNight.read() == null, "")
	_write("{\"mostri\": [{\"linea\": \"falena\", \"stadio\": 99}], \"vestiti\": [1, null], \"classe\": \"user://altro.tres\", \"dove\": 7}")
	night = LastNight.read()
	_check("con roba strana resta quello che si capisce", night != null and night.members[0].stage == 2 and night.where.is_empty() and LastNight.class_of(night) == null and LastNight.look_of(night, wardrobe).families[0] == &"", "")
	LastNight.forget()
	_check("dimenticata, non c'è più niente", LastNight.read() == null and not FileAccess.file_exists(LastNight.file), "")
	LastNight.forget()


func _write(what: String) -> void:
	var out: FileAccess = FileAccess.open(LastNight.file, FileAccess.WRITE)
	out.store_string(what)
	out.close()


# --- La brughiera vera ------------------------------------------------------------------------

func _moor_checks() -> void:
	await _play(MOOR)
	var events: Array[ZonesEventData] = _config().events
	_check("la prima volta non aspetta nessuno", not _event(events).is_haunted, "")
	var squad: Array[MonsterData] = _node("Squad").monsters.duplicate()
	_fall()
	await _frames(10)
	var night: LastNight.Night = LastNight.read()
	_check("persa nella brughiera si ricorda chi c'era in campo", night != null and night.members.size() == 3 and night.members[0].line == LastNight.name_of(squad[0]) and LastNight.class_of(night) != null, "")
	_check("e dove", night != null and not night.where.is_empty(), night.where if night != null else "")
	# La partita dopo: lui c'è, ed è il primo del suo atto.
	await _play(MOOR)
	var event: ZonesEventData = _event(_config().events)
	var first: ZonesEventData = _config().events.filter(func(one: ZonesEventData) -> bool: return one.act == event.act)[0]
	_check("nella partita dopo aspetta, primo del secondo atto", event.is_haunted and first == event and event.where == night.where, "")
	_check("e il domatore di allora è già vestito", (_node("ZonesHauntView") as ZonesHauntView).man() != null, "")
	# Il duello, come quando il gigante è caduto.
	(_node("RunSystem") as RunSystem).on_boss_called()
	_check("da qui si va al duello", await _arrive(DUEL), "")
	_check("andarci non è perdere: aspetta ancora quello di prima", LastNight.read() != null and LastNight.read().where == night.where, "")
	get_tree().current_scene.call(&"_on_duel_ending", false)
	_check("persa nel duello si ricorda la squadra di adesso", LastNight.read() != null and LastNight.read().members.size() == 3, LastNight.read().where)
	get_tree().current_scene.call(&"_on_duel_ending", true)
	_check("vinto il duello non aspetta più nessuno", LastNight.read() == null, "")


func _other_checks() -> void:
	# L'arena: non legge e non scrive.
	LastNightSandbox.lose(PackedStringArray(["geco:1"]), "alla Fonte calda")
	await _play(ARENA)
	_fall()
	await _frames(10)
	_check("perdere nell'arena non cambia niente", LastNight.read() != null and LastNight.read().members[0].line == "geco", "")
	# Il gioco dentro un'altra scena (le prove): come se il file non ci fosse.
	get_tree().current_scene.queue_free()
	await _frames(3)
	var box: Node = Node.new()
	get_tree().root.add_child(box)
	get_tree().current_scene = box
	var game: Node = (load(MOOR) as PackedScene).instantiate()
	(game.get_node("SquadSelect") as ZonesSquadSelect).offers = false
	box.add_child(game)
	await _frames(5)
	await SquadKeys.play(self, KEYS)
	await _frames(5)
	_check("una scena di prova che contiene il gioco non legge", not _event((game.get_node("ZonesWar") as ZonesWar).config.events).is_haunted, "")
	(game.get_node("Tamer") as Tamer).take_damage(100000.0)
	await _frames(10)
	_check("e non scrive", LastNight.read() != null and LastNight.read().members[0].line == "geco", "")
	for path: String in ["res://scenes/wood.tscn", "res://scenes/moor_solo.tscn"]:
		var other: Node = (load(path) as PackedScene).instantiate()
		_check("%s non ricorda" % path.get_file(), not (other.get_node("StoryKeeper") as StoryKeeper).comes_back, "")
		other.free()


# Apre questa scena e comincia la partita, con la squadra intera.
func _play(path: String) -> void:
	get_tree().change_scene_to_file(path)
	await _arrive(path)
	if _node("SquadSelect") is ZonesSquadSelect:
		(_node("SquadSelect") as ZonesSquadSelect).offers = false
	await SquadKeys.play(self, KEYS)
	await _frames(20)


func _fall() -> void:
	(_node("Tamer") as Tamer).take_damage(100000.0)


func _node(called: String) -> Node:
	return get_tree().current_scene.get_node(called)


func _config() -> ZonesConfig:
	return (_node("ZonesWar") as ZonesWar).config


func _event(events: Array[ZonesEventData]) -> ZonesEventData:
	for event: ZonesEventData in events:
		if event.kind == ZonesEventData.Kind.LAST_NIGHT:
			return event
	return ZonesEventData.new()


func _arrive(path: String) -> bool:
	for k: int in LONGEST:
		if get_tree().current_scene != null and get_tree().current_scene.scene_file_path == path and not LoadingScreen.is_traveling():
			await _frames(10)
			return true
		await get_tree().process_frame
	return false


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _check(what: String, right: bool, detail: String = "") -> void:
	_checks += 1
	_failures += 0 if right else 1
	print("%s %s%s" % ["[ok]" if right else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])
