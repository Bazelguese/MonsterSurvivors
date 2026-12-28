class_name HubVisit
extends Node3D
## L'hub da visitare (scenes/hub.tscn), una prova fuori dalla partita: si apre dalla schermata della
## squadra col tasto H, ed Esc torna al gioco. Si arriva nella conca (HubBasin), si cammina col domatore
## vestito com'è, si entra nella cabina con E, e dentro (HubYard) si gira per il pozzo, la via e i bagni.
## WASD cammina, il mouse gira la telecamera (HubCamera), la rotella avvicina e allontana, V dentro cambia
## modo di guardare, N fa giorno o notte nella conca, F1 gli fps. Per ora non c'è nessuno (Davide,
## 2026-12-28: "non mettere ancora npc"). I numeri sono in data/config/hub.tres.

## Un suono da far partire, e uno da tenere a un livello (SoundSystem.play e hold).
signal sound_wanted(sound: SoundData)
signal level_wanted(sound: SoundData, level: float)
## Si è arrivati in un posto (dentro = nel cortile).
signal arrived(inside: bool)

const MODEL: PackedScene = preload("res://scenes/tamer_model.tscn")
## Lo strato di chi non si vede nel riflesso (l'acqua stessa).
const NOT_MIRRORED: int = 2
const FAR_AWAY: float = 260.0
const DOME: float = 200.0
const WORDS_SIZE: int = 30
const HINT_SIZE: int = 20
const BONE: Color = Color(0.93, 0.89, 0.80)
const KEY: Color = Color(0.86, 0.58, 0.22)
const INK: Color = Color(0.03, 0.03, 0.03)

## Chi si è scelto prima di aprire l'hub: classe (null = lo Stratega di sempre) e abiti.
static var tamer_class: ClassData
static var tamer_look: TamerLook

@export var config: HubConfig
## Dove si torna con Esc.
@export_file("*.tscn") var exit_scene: String = "res://scenes/moor.tscn"

@onready var _paper: Control = %Paper
@onready var _black: ColorRect = %Black

var _basin: HubBasin
var _yard: HubYard
var _camera: HubCamera
var _tamer: TamerModel
var _mirror: SubViewport
var _under: Camera3D
var _inside: bool = false
var _night: bool = false
var _doll: bool = true
var _place: Vector2 = Vector2.ZERO
var _velocity: Vector2 = Vector2.ZERO
# Quanto è nero lo schermo (0-1), e se si sta passando da una parte all'altra.
var _dark: float = 1.0
var _crossing: bool = false
var _hint_left: float = 0.0
var _drop_in: float = 0.0
var _old_msaa: Viewport.MSAA = Viewport.MSAA_DISABLED
var _old_atlas: int = 0


# --- Attrezzi comuni ai due posti ------------------------------------------------------------

static func dome(parent: Node3D, sky: ShaderMaterial) -> MeshInstance3D:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = DOME
	ball.height = DOME * 2.0
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = ball
	view.material_override = sky
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	return view


static func paint_sky(sky: ShaderMaterial, mood: HubMood) -> void:
	for pair: Array in [[&"low", mood.low], [&"mid", mood.middle], [&"high", mood.high], [&"cloud", mood.cloud], [&"cover", mood.cover], [&"stars", mood.stars], [&"moon_way", mood.moon]]:
		sky.set_shader_parameter(pair[0], pair[1])


static func fill_air(air: Environment, mood: HubMood) -> void:
	air.background_mode = Environment.BG_COLOR
	air.background_color = mood.fog
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = mood.ambient
	air.ambient_light_energy = mood.ambient_energy
	air.fog_enabled = mood.fog_density > 0.0
	air.fog_light_color = mood.fog
	air.fog_density = mood.fog_density
	air.fog_sky_affect = 0.0


# --- La scena --------------------------------------------------------------------------------

func _ready() -> void:
	var screen: Viewport = get_viewport()
	_old_msaa = screen.msaa_3d
	_old_atlas = screen.positional_shadow_atlas_size
	screen.msaa_3d = Viewport.MSAA_4X
	screen.positional_shadow_atlas_size = 4096
	_paper.draw.connect(_draw_words)
	for file: String in HubYard.files():
		ResourceLoader.load_threaded_request(file)
	_camera = HubCamera.new()
	_camera.config = config
	_camera.far = FAR_AWAY
	_camera.near = 0.06
	add_child(_camera)
	_camera.current = true
	_build_mirror()
	_tamer = MODEL.instantiate() as TamerModel
	add_child(_tamer)
	if tamer_class != null:
		_tamer.wear_look(tamer_look, tamer_class)
	_night = config.starts_at_night
	_hint_left = config.hint_seconds
	_go_out(config.basin_start, Vector2(0.0, -1.0))
	_cross.call_deferred(false)


func _exit_tree() -> void:
	var screen: Viewport = get_viewport()
	screen.msaa_3d = _old_msaa
	screen.positional_shadow_atlas_size = _old_atlas
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Il posto in cui non si sta è staccato dalla scena: va liberato a mano.
	for away: Node3D in [_basin, _yard]:
		if away != null and away.get_parent() == null:
			away.free()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_camera.look((event as InputEventMouseMotion).relative)
	elif event is InputEventMouseButton and event.is_pressed():
		var button: MouseButton = (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP:
			_camera.zoom(-1.0)
		elif button == MOUSE_BUTTON_WHEEL_DOWN:
			_camera.zoom(1.0)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed(&"pause_menu"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file(exit_scene)
		return
	match (event as InputEventKey).physical_keycode:
		KEY_E:
			if not _crossing and is_near_door():
				_pass_door()
		KEY_V:
			if _inside and not _crossing:
				_doll = not _doll
				_settle_camera(_camera.turn())
		KEY_N:
			if not _inside and not _crossing:
				_night = not _night
				_show_hour()


func _process(delta: float) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_hint_left = maxf(_hint_left - delta, 0.0)
	_walk(delta)
	_camera.follow(_tamer.global_position, delta)
	_tamer.fade_near(0.0 if _camera.doll else config.tamer_fades)
	if _inside:
		_yard.live(delta, _tamer.position)
	else:
		_basin.live(delta, _camera.global_position)
	_look_up_from_water()
	_sound(delta)
	_black.color.a = _dark
	_paper.queue_redraw()


# --- Camminare -------------------------------------------------------------------------------

func _walk(delta: float) -> void:
	var keys: Vector2 = Vector2.ZERO if _crossing else Input.get_vector(&"move_left", &"move_right", &"move_down", &"move_up")
	var ahead: Vector2 = _camera.forward()
	var wanted: Vector2 = (ahead * keys.y + Vector2(-ahead.y, ahead.x) * keys.x) * config.speed
	_velocity = _velocity.move_toward(wanted, config.push * delta)
	var goal: Vector2 = _place + _velocity * delta
	var reached: Vector2 = _yard.kept(_place, goal) if _inside else _basin.kept(_place, goal)
	if delta > 0.0:
		# Contro un muro si ferma davvero, invece di correre sul posto.
		_velocity = (reached - _place) / delta if reached.distance_to(goal) > 0.001 else _velocity
	_place = reached
	_tamer.on_moved(_velocity)
	_stand(delta)


func _stand(delta: float) -> void:
	var y: float = 0.0 if _inside else HubGround.floor_at(_place.x, _place.y)
	var old: float = _tamer.position.y
	_tamer.position = Vector3(_place.x, y if delta <= 0.0 else lerpf(old, y, 1.0 - exp(-18.0 * delta)), _place.y)
	_tamer.shade(&"ground_height", y + 0.03)


## Se si è davanti alla porta del posto in cui si sta.
func is_near_door() -> bool:
	return _place.distance_to(config.yard_door if _inside else config.cabin_door) < config.door_reach


# --- Da fuori a dentro -----------------------------------------------------------------------

func _pass_door() -> void:
	sound_wanted.emit(config.step_in)
	_cross(true)


# Va al nero, cambia posto se serve, e torna.
func _cross(change: bool) -> void:
	_crossing = true
	if change:
		await _fade(1.0)
		if _inside:
			_go_out(config.cabin_exit, Vector2(0.0, 1.0))
		else:
			await _go_in()
		# Un attimo al buio, perché la scena nuova sia tutta pronta.
		for k: int in 3:
			await get_tree().process_frame
	arrived.emit(_inside)
	_crossing = false
	await _fade(0.0)


func _fade(to: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(self, "_dark", to, config.fade_seconds)
	await tween.finished


func _go_out(at: Vector2, way: Vector2) -> void:
	if _yard != null:
		_leave(_yard)
	if _basin == null:
		_basin = HubBasin.new()
		add_child(_basin)
		_basin.build(config, _mirror.get_texture())
	elif _basin.get_parent() == null:
		add_child(_basin)
	_inside = false
	_show_hour()
	_arrive(at, way)


func _go_in() -> void:
	while not is_yard_ready():
		await get_tree().process_frame
	_leave(_basin)
	if _yard == null:
		_yard = HubYard.new()
		_yard.build(config, _mirror.get_texture())
	add_child(_yard)
	_inside = true
	_tone(config.yard_tones)
	_arrive(config.yard_start, Vector2(0.0, 1.0))


## Se i pezzi di dentro sono stati letti (si leggono in sottofondo da quando si arriva).
func is_yard_ready() -> bool:
	for file: String in HubYard.files():
		if ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return true


func _leave(place: Node3D) -> void:
	if place.get_parent() != null:
		remove_child(place)


func _arrive(at: Vector2, way: Vector2) -> void:
	_place = at
	_velocity = Vector2.ZERO
	_tamer.on_moved(Vector2.ZERO)
	_stand(0.0)
	_tamer.face_now(way)
	# Alle sue spalle: guarda dove guarda lui.
	_settle_camera(rad_to_deg(atan2(-way.x, -way.y)))


func _settle_camera(turn: float) -> void:
	if not _inside:
		_camera.is_open = _basin.is_open
		_camera.settle(false, turn, config.basin_start_tilt, config.basin_far, config.basin_tilt, config.basin_lens)
	else:
		_camera.is_open = _yard.is_open
		_yard.open_front(_doll)
		if _doll:
			_camera.settle(true, 0.0, config.doll_start, config.doll_far, config.doll_tilt, config.doll_lens)
		else:
			_camera.settle(false, turn, config.near_start, config.near_far, config.near_tilt, config.near_lens)
	_camera.follow(_tamer.global_position, 0.0, true)


func _show_hour() -> void:
	var mood: HubMood = config.night if _night else config.day
	_basin.show_mood(mood)
	_tone(mood.tamer)


func _tone(tones: HubTones) -> void:
	for pair: Array in [[&"tone_dark", tones.dark], [&"tone_middle", tones.middle], [&"tone_light", tones.light], [&"rim_color", tones.rim], [&"rim_strength", tones.rim_strength]]:
		_tamer.paint(pair[0], pair[1])
	# Il cerchio ai piedi della partita qui non serve: dentro c'è una lanterna vera (HubYard).
	_tamer.set_feet_light(Color.TRANSPARENT, 0.0, 0.0)


# --- Il riflesso -----------------------------------------------------------------------------

func _build_mirror() -> void:
	_mirror = SubViewport.new()
	_mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_mirror)
	_mirror.world_3d = get_world_3d()
	_under = Camera3D.new()
	_mirror.add_child(_under)
	_under.current = true
	_under.cull_mask = 1
	_under.far = FAR_AWAY


# La seconda telecamera, capovolta sotto l'acqua.
func _look_up_from_water() -> void:
	var wanted: Vector2i = Vector2i(Vector2(get_viewport().get_visible_rect().size) * config.mirror_share)
	if _mirror.size != wanted:
		_mirror.size = wanted
	var o: Transform3D = _camera.global_transform
	var flip: Vector3 = Vector3(1.0, -1.0, 1.0)
	_under.fov = _camera.fov
	_under.transform = Transform3D(Basis(o.basis.x * flip, -(o.basis.y * flip), o.basis.z * flip), o.origin * flip)


# --- Suono -----------------------------------------------------------------------------------

func _sound(delta: float) -> void:
	var up: float = 1.0 - _dark
	level_wanted.emit(config.wind, (config.yard_wind if _inside else config.basin_wind) * up)
	var near: float = 0.0 if _inside else clampf(1.0 - _place.distance_to(config.fall_at) / config.fall_reach, 0.05, 1.0)
	level_wanted.emit(config.water, near * near * config.fall_loud * up)
	if _inside:
		_drop_in -= delta
		if _drop_in <= 0.0:
			_drop_in = randf_range(config.drop_every.x, config.drop_every.y)
			sound_wanted.emit(config.drop)


# --- Scritte ---------------------------------------------------------------------------------

func _draw_words() -> void:
	if _dark > 0.6:
		return
	var size_now: Vector2 = _paper.size
	if is_near_door() and not _crossing:
		_line([["E", "esci nella conca" if _inside else "entra nella cabina"]], Vector2(size_now.x * 0.5, size_now.y - 150.0), WORDS_SIZE, 1.0)
	var seen: float = clampf(_hint_left, 0.0, 1.0)
	if seen > 0.0:
		var rows: Array = [["WASD", "cammina"], ["MOUSE", "guarda"], ["ROTELLA", "vicino o lontano"], ["V", "cambia vista"] if _inside else ["N", "giorno o notte"], ["ESC", "torna al gioco"]]
		_line(rows, Vector2(size_now.x * 0.5, size_now.y - 56.0), HINT_SIZE, seen)


## Le scritte che si leggono adesso, per le prove.
func told() -> PackedStringArray:
	var words: PackedStringArray = PackedStringArray()
	if is_near_door() and not _crossing:
		words.append("esci nella conca" if _inside else "entra nella cabina")
	return words


func _line(rows: Array, at: Vector2, big: int, seen: float) -> void:
	var font: Font = ElectricUi.small_font()
	var wide: float = -28.0
	for row: Array in rows:
		wide += ElectricUi.text_width(font, row[0], big) + 9.0 + ElectricUi.text_width(font, row[1], big) + 28.0
	var x: float = at.x - wide * 0.5
	for row: Array in rows:
		for k: int in 2:
			_paper.draw_string_outline(font, Vector2(x, at.y), row[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, big, 7, Color(INK, 0.85 * seen))
			_paper.draw_string(font, Vector2(x, at.y), row[k], HORIZONTAL_ALIGNMENT_LEFT, -1.0, big, Color(KEY if k == 0 else BONE, seen))
			x += ElectricUi.text_width(font, row[k], big) + (9.0 if k == 0 else 28.0)


# --- Per le prove ----------------------------------------------------------------------------

func is_inside() -> bool:
	return _inside


func is_crossing() -> bool:
	return _crossing


func place() -> Vector2:
	return _place


## Porta il domatore in un punto, subito.
func put(at: Vector2, turn: float) -> void:
	_place = at
	_velocity = Vector2.ZERO
	_stand(0.0)
	_settle_camera(turn)
