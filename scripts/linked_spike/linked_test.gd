extends Node
## PROVA DA BUTTARE (2026-12-22): i colpi legati, i caratteri e le gemme dentro
## la partita vera. Apre scenes/main.tscn e, prima che parta, mette al posto
## dell'orda e della squadra le loro versioni di prova: i file del gioco non
## cambiano. Per toglierla: scripts/linked_spike/, data/config/linked_shots.tres
## e scenes/tests/test_linked_shots.tscn.
##
## Dal gioco: tasto G nella schermata della squadra (la demo), Esc per tornare.
## G: caratteri e gemme. F2: altri 100 nemici. L: carta del level-up. Il resto come nel gioco.
## "-- --check": controlli automatici; "-- --fuzz": raffiche a caso con tutte le mosse; "-- --shots=<cartella>": schermate.

const Rules := preload("res://scripts/linked_spike/link_rules.gd")
const LinkedHorde := preload("res://scripts/linked_spike/linked_horde.gd")
const LinkedSquad := preload("res://scripts/linked_spike/linked_squad.gd")
const View := preload("res://scripts/linked_spike/linked_view.gd")
const GemPanel := preload("res://scripts/linked_spike/linked_panel.gd")
const Check := preload("res://scripts/linked_spike/linked_check.gd")
const Guide := preload("res://scripts/linked_spike/linked_guide.gd")
const QUEUE_SIZE: int = 3
const GAME_SCENE: String = "res://scenes/main.tscn"

var main: Node
var links: Rules
var horde: LinkedHorde
var squad: LinkedSquad
var view: View
var panel: GemPanel
var time: TimeSystem

var _techniques: Array[TechniqueData] = []
var _queue: PackedInt32Array = PackedInt32Array()
var _adjusted: float = 0.0
var _squad_config: SquadConfig
var _testing: bool = false
# Il mouse stava girando la telecamera: il primo Esc libera il cursore, come nel gioco.
var _was_looking: bool = false


func _ready() -> void:
	links = Rules.new()
	links.name = "Links"
	links.config = load("res://data/config/linked_shots.tres")
	add_child(links)
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_swap(main.get_node("Horde"), LinkedHorde)
	_swap(main.get_node("Squad"), LinkedSquad)
	horde = main.get_node("Horde")
	squad = main.get_node("Squad")
	time = main.get_node("TimeSystem")
	horde.links = links
	squad.links = links
	squad.linked_horde = horde
	# La Quarta corda allunga la coda: una copia dei dati per questa prova.
	_squad_config = squad.config.duplicate() as SquadConfig
	squad.config = _squad_config
	var wheel: TechniqueWheel = main.get_node("TechniqueWheel")
	wheel.squad_config = _squad_config
	view = View.new()
	view.links = links
	view.horde = horde
	view.wheel = wheel
	panel = GemPanel.new()
	panel.links = links
	panel.closed.connect(func() -> void: time.on_learning_changed(false))
	for listener: Callable in [_on_techniques, view.on_techniques, panel.on_techniques]:
		squad.techniques_ready.connect(listener)
		squad.techniques_changed.connect(listener)
	squad.monster_names_changed.connect(panel.on_names)
	squad.monster_positions_changed.connect(view.on_positions)
	squad.technique_queue_changed.connect(view.on_queue)
	time.focus_changed.connect(links.on_focus_changed)
	time.focus_changed.connect(view.on_focus)
	var aim: Node = main.get_node("AimPreview")
	aim.technique_confirmed.connect(view.on_confirmed)
	aim.aim_area_changed.connect(view.on_aim)
	horde.links_hit.connect(view.on_hit)
	horde.links_broken.connect(view.on_broken)
	horde.links_burst.connect(view.on_burst)
	horde.heal_requested.connect(main.get_node("Tamer").on_heal_requested)
	horde.focus_requested.connect(time.on_focus_granted)
	# Dentro la demo i pulsanti delle altre prove non servono.
	var select: SquadSelect = main.get_node("SquadSelect")
	select.boss_duel_scene = ""
	select.linked_demo_scene = ""
	select.map_view_scene = ""
	select.canyon_game_scene = ""
	add_child(main)
	add_child(view)
	add_child(panel)
	# Dopo quelli del gioco: il costo della mossa è già stato tolto.
	squad.technique_queue_changed.connect(_on_queue)
	time.focus_changed.connect(_on_focus)
	select.squad_chosen.connect(_on_squad_chosen)
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--check" or arg == "--fuzz" or arg.begins_with("--shots="):
			_testing = true
			GemPanel.free_focus = false
			var check: Node = Check.new()
			check.test = self
			check.shots = "" if arg == "--check" else "fuzz" if arg == "--fuzz" else arg.trim_prefix("--shots=")
			add_child(check)


# Mette script al posto di quello di node (una sua estensione), tenendo i
# valori scelti nella scena. I collegamenti dei segnali restano.
func _swap(node: Node, script: Script) -> void:
	var kept: Dictionary = {}
	for property: Dictionary in node.get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.usage & PROPERTY_USAGE_STORAGE:
			kept[property.name] = node.get(property.name)
	node.set_script(script)
	for property: String in kept:
		node.set(property, kept[property])


func _process(_delta: float) -> void:
	_was_looking = (main.get_node("CameraLook") as CameraLook).is_looking()
	if panel.free_focus and time.focus < time.config.focus_max and not time.focus_active:
		time.on_focus_granted(time.config.focus_max)


func _on_squad_chosen(monsters: Array[MonsterData]) -> void:
	links.team_size = mini(monsters.size(), 3)
	horde.spawn.call_deferred(links.config.start_enemies)
	view.hint = "DEMO: COLPI LEGATI\nG  caratteri e gemme\nF2  altri nemici\nC  cambia squadra\nEsc due volte  torna al gioco"
	if _testing or Guide.seen:
		return
	var guide: Guide = Guide.new()
	guide.closed.connect(func() -> void: time.on_learning_changed(false))
	time.on_learning_changed.call_deferred(true)
	add_child(guide)


# Esc: chiude il pannello, libera il cursore, o lascia la demo e torna alla schermata della squadra.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel") or time.focus_active:
		return
	get_viewport().set_input_as_handled()
	if panel.visible:
		panel.close()
		return
	if _was_looking:
		_was_looking = false
		return
	SquadSelect.ask_again()
	get_tree().change_scene_to_file(GAME_SCENE)


func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.physical_keycode != KEY_G or time.focus_active:
		return
	if panel.visible:
		panel.close()
	elif time.sim_speed > 0.0 and not time.focus_active and not time._burst_lock:
		time.on_learning_changed(true)
		panel.open()
	get_viewport().set_input_as_handled()


func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], _owner_slots: PackedInt32Array) -> void:
	_techniques = techniques


func _queued_moves() -> Array[TechniqueData]:
	var moves: Array[TechniqueData] = []
	for slot: int in _queue:
		moves.append(_techniques[slot])
	return moves


# Le gemme che cambiano il prezzo e quella che allunga la coda.
func _on_queue(slots: PackedInt32Array) -> void:
	_queue = slots.duplicate()
	if not time.focus_active or not links.enabled:
		return
	_adjust(false)
	var fourth: bool = false
	for move: TechniqueData in _queued_moves():
		fourth = fourth or links.gem_of(move) == Rules.Gem.FOURTH
	_squad_config.queue_size = QUEUE_SIZE + (1 if fourth else 0)


func _on_focus(active: bool) -> void:
	if active:
		_adjusted = 0.0
		_squad_config.queue_size = QUEUE_SIZE
	elif links.enabled and not _queue.is_empty():
		_adjust(true)


func _adjust(closing: bool) -> void:
	var wanted: float = links.focus_adjust(_queued_moves(), time.focus_cost(), closing)
	if not is_equal_approx(wanted, _adjusted):
		time.on_focus_granted(wanted - _adjusted)
		_adjusted = wanted
