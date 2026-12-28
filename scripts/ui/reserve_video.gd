extends Node
## Video della riserva: scenes/tests/test_reserve_video.tscn. Nella scena di
## gioco vera, coi tasti veri e i tempi di un giocatore: un patto che manda il
## mostro nuovo in riserva, il cambio nel Focus, un patto a riserva piena. Gli
## élite arrivano e cadono quando serve al video, la medusa viene ferita apposta
## e il domatore non muore. In alto una riga dice cosa sta succedendo.
## Per registrarlo con l'audio:
##   xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --path . \
##     --write-movie video.avi --fixed-fps 30 res://scenes/tests/test_reserve_video.tscn

const LIGHTNING: EnemyData = preload("res://data/enemies/lightning_elite.tres")
const NATURE: EnemyData = preload("res://data/enemies/nature_elite.tres")
const FIRE: TypeData = preload("res://data/types/fire.tres")
const KILL_DAMAGE: float = 10000000.0
const WAIT_LIMIT: float = 12.0
const EFFECTS: Array[PactOfferData.Effect] = [PactOfferData.Effect.MAX_HP_SHARE, PactOfferData.Effect.FOCUS_MAX, PactOfferData.Effect.ALL_OUT_RESET]

@onready var _reserve: ReserveSystem = $Main/Reserve
@onready var _horde: Horde = $Main/Horde
@onready var _tamer: Node = $Main/Tamer
@onready var _time_system: TimeSystem = $Main/TimeSystem
@onready var _health: MonsterHealth = $Main/MonsterHealth
@onready var _pact: PactSystem = $Main/PactSystem
@onready var _progression: Node = $Main/ProgressionSystem
@onready var _wheel: TechniqueWheel = $Main/TechniqueWheel

var _tamer_pos: Vector2 = Vector2.ZERO
var _bodies: Dictionary = {}  # élite a terra -> posizione
var _caption: Label
var _clock: float = 0.0


func _ready() -> void:
	_build_caption()
	_tamer.position_changed.connect(func(at: Vector3) -> void: _tamer_pos = Vector2(at.x, at.z))
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	_horde.elite_defeated.connect(func(id: int, at: Vector2, _k: EnemyData, _s: int, _t: float) -> void: _bodies[id] = at)
	# Nel video niente esperienza: carte, evoluzioni e mosse nuove fermerebbero
	# il gioco, e qui si guarda la riserva.
	for system: Node in [_progression, $Main/MonsterLevels]:
		for link: Dictionary in system.get_incoming_connections():
			if (link["signal"] as Signal).get_name() in [&"enemies_defeated", &"enemies_defeated_by"]:
				(link["signal"] as Signal).disconnect(link["callable"])
	_run.call_deferred()


func _process(delta: float) -> void:
	_clock += delta


func _run() -> void:
	_pact.config = _pact.config.duplicate()
	var offers: Array[PactOfferData] = []
	for offer: PactOfferData in _pact.config.offers:
		if EFFECTS.has(offer.effect):
			offers.append(offer)
	_pact.config.offers = offers
	await _wait(0.6)
	for code: Key in [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER]:
		await _key(code)
		await _wait(0.3)
	await _key(KEY_ENTER)
	_say("Specialista: 3 mostri in campo, riserva vuota")
	await _wait(1.0)
	await _key(KEY_F2)
	await _wait(4.0)
	await _first_pact()
	await _swap()
	await _full_pact()
	print("Video della riserva: finito a %.1f s; in campo %s, in riserva %s, quarto numero: %s" % [_clock, _reserve.field(), _reserve.reserve(), ($Main/Squad as Squad).monsters[3].name_at(0)])
	get_tree().quit()


func _first_pact() -> void:
	await _elite_falls(LIGHTNING)
	_say("Élite sconfitto: E per il patto")
	await _wait(1.2)
	await _key(KEY_E)
	_say("C'è posto in riserva: non lasci nessuno")
	await _wait(4.0)
	await _key(KEY_1)
	_say("Le sue mosse, poi va in riserva")
	await _wait(3.5)
	await _key(KEY_ENTER)
	_say("Il mostro nuovo è in riserva, in basso a sinistra")
	await _wait(4.5)


func _swap() -> void:
	_health.on_monster_struck(1, 38.0, FIRE, true)
	_say("La medusa è ferita: la cambio")
	await _wait(2.5)
	_time_system.on_focus_granted(1000.0)
	await _key(KEY_SPACE)
	await _wait(1.5)
	await _key(KEY_2)
	_say("Nel Focus: 2 per la medusa, poi G per \"Cambia\"")
	await _wait(3.0)
	await _key(KEY_G)
	_say("Chi entra al suo posto?")
	await _wait(3.5)
	await _key(KEY_Q)
	_say("Entrato: si usano subito le sue mosse")
	await _wait(2.5)
	await _key(KEY_Q)
	await _wait(0.8)
	if _wheel.shown()["level"] == "aiming":
		await _aim()
	await _wait(0.8)
	await _key(KEY_SPACE)
	await _wait(6.0)
	_say("La medusa è in riserva con la vita che aveva; cambio fra 20 s")
	await _wait(4.0)


func _full_pact() -> void:
	await _key(KEY_F8)
	_say("Riserva piena (il secondo l'ho messo col tasto di prova F8)")
	await _wait(3.0)
	await _elite_falls(NATURE)
	_say("Un altro patto, a riserva piena")
	await _wait(1.0)
	await _key(KEY_E)
	await _wait(2.5)
	await _key(KEY_1)
	_say("Si sceglie chi lasciare fra tutti, campo e riserva")
	await _wait(5.0)
	await _key(KEY_4)
	await _wait(2.5)
	await _key(KEY_ENTER)
	_say("Il nuovo prende il suo posto in riserva")
	await _wait(5.0)


# Un élite arriva vicino al domatore, combatte un attimo e cade; il domatore
# gli va accanto camminando.
func _elite_falls(kind: EnemyData) -> void:
	_say("Arriva un élite")
	_horde.on_elite_requested(kind)
	var i: int = _horde._count - 1
	var id: int = _horde._elite_id[i]
	_horde._pos[i] = _tamer_pos + Vector2(5.5, -1.5)
	_horde._pin_left[i] = INF
	await _wait(3.0)
	var attack: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	attack.leaves_mark = false
	attack.single_target = true
	attack.source = 0
	for k: int in _horde._count:
		if _horde._elite_id[k] == id:
			_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[k], _horde._pos[k], 0.3, attack)
			break
	await _until(func() -> bool: return _bodies.has(id))
	await _until(func() -> bool: return _pact._bodies.has(id))
	# Il colpo fa scivolare il corpo: si va dove si è fermato.
	await _walk_to((_pact._bodies[id] as Vector2) + Vector2(-1.2, -0.6))
	await _until(func() -> bool: return _pact.prompt_id() == id)
	if _pact.prompt_id() != id:
		push_error("Video della riserva: il patto non si può aprire")


# La mira sul nemico più vicino al domatore, e il clic.
func _aim() -> void:
	var best: Vector2 = _tamer_pos + Vector2(4.0, 0.0)
	var distance: float = INF
	for i: int in _horde._count:
		var d: float = (_horde._pos[i] as Vector2).distance_to(_tamer_pos)
		if d > 2.0 and d < distance:
			distance = d
			best = _horde._pos[i]
	var at: Vector2 = get_viewport().get_camera_3d().unproject_position(Vector3(best.x, 0.0, best.y))
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	await _wait(1.6)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)
		await _frames(2)


func _walk_to(goal: Vector2) -> void:
	var end: float = _clock + WAIT_LIMIT
	var held: Dictionary = {}
	while _tamer_pos.distance_to(goal) > 0.3 and _clock < end:
		var way: Vector2 = goal - _tamer_pos
		var wanted: Dictionary = {KEY_D: way.x > 0.2, KEY_A: way.x < -0.2, KEY_S: way.y > 0.2, KEY_W: way.y < -0.2}
		for code: Key in wanted:
			if held.get(code, false) != wanted[code]:
				held[code] = wanted[code]
				_send_key(code, wanted[code])
		await get_tree().process_frame
	for code: Key in held:
		if held[code]:
			_send_key(code, false)


func _build_caption() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 128
	add_child(layer)
	_caption = Label.new()
	_caption.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_caption.offset_top = 122.0
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override(&"font_size", 32)
	_caption.add_theme_color_override(&"font_color", Color(1.0, 0.95, 0.6))
	_caption.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_caption.add_theme_constant_override(&"outline_size", 12)
	layer.add_child(_caption)


func _say(text: String) -> void:
	_caption.text = text
	print("%.1f s: %s  [campo %s, riserva %s]" % [_clock, text, _reserve.field(), _reserve.reserve()])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(done: Callable) -> void:
	var end: float = _clock + WAIT_LIMIT
	while not done.call() and _clock < end:
		await get_tree().process_frame


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _send_key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		_send_key(code, pressed)
		await _frames(2)
