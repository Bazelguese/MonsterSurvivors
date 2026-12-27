class_name CampStage
extends TextureRect
## Il bivacco della pagina Squadra: la radura di notte col falò, i mostri in campo attorno al fuoco,
## quelli in riserva fuori dalla luce, il domatore in piedi. Chi si guarda viene davanti con un
## balzo e chi c'era torna al suo posto. I mostri hanno le ossa (RigFigure), come nel duello. Un mondo a parte, che disegna e si muove solo mentre la
## pagina è aperta. Non sa niente della partita: riceve i CampMonster da CampMenu.

const FRAME: Vector2 = Vector2(1920.0, 1080.0)
const FILTER: PackedScene = preload("res://scenes/hd2d_filter.tscn")
## Quanto è girato chi sta a pancia all'aria.
const BELLY_UP: float = 172.0
## Quanto è largo un corpo nel suo disegno, e fin dove arriva in altezza.
const BODY: Vector2 = Vector2(0.72, 0.92)
## Di quanto ognuno comincia a respirare dopo quello prima, in secondi: insieme sembrerebbero uno solo.
const BREATH_APART: float = 0.77

@export var config: CampConfig

var _inks: Dictionary[Texture2D, Rect2i] = {}
var _world: SubViewport
var _camera: Camera3D
var _scenery: DuelScenery
var _fire: CampFire
var _tamer: DuelTamer
var _figures: Array[RigFigure] = []
## Lo scheletro che ognuno ha addosso, e quanto è alto chi è steso, in parti del suo disegno.
var _worn: Array[RigData] = []
var _lying: PackedFloat32Array = PackedFloat32Array()
## --no-bones: le foto si possono rifare anche col disegno intero.
var _bones: bool = not OS.get_cmdline_user_args().has("--no-bones")
var _monsters: Array[CampMonster] = []
var _seats: PackedVector3Array = PackedVector3Array()
var _looked: int = -1
var _running: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_world = SubViewport.new()
	_world.own_world_3d = true
	_world.size = Vector2i(FRAME)
	add_child(_world)
	_scenery = DuelScenery.new()
	_world.add_child(_scenery)
	_scenery.build(config.clearing)
	for material: ShaderMaterial in _scenery.lit_materials():
		if material.shader == DuelScenery.GROUND_SHADER:
			for spot: StringName in [&"boss", &"tamer"]:
				material.set_shader_parameter(spot, Vector2(config.clearing.field_center.x, config.clearing.field_center.z))
			material.set_shader_parameter(&"corruption", 0.0)
	_scenery.face(config.shot.turn)
	_fire = CampFire.new()
	_world.add_child(_fire)
	_fire.build(config)
	_fire.face(config.shot.turn)
	_tamer = DuelTamer.new()
	_world.add_child(_tamer)
	_tamer.dress(null, null, config.clearing.tamer_height, config.tamer_at, config.clearing)
	_tamer.face(maxf(config.shot.tilt, 0.0), config.shot.turn)
	# Al fuoco non sta in guardia: sta come nella partita quando si ferma.
	var model: TamerModel = _tamer.model()
	model.config = model.config.duplicate() as TamerModelConfig
	model.config.resting = TamerModel.IDLE
	model.config.gesture = TamerModel.GLANCE
	model.face_now(config.tamer_way)
	model.stand()
	_camera = Camera3D.new()
	_camera.fov = config.shot.fov
	_world.add_child(_camera)
	_camera.transform = Transform3D(config.shot.view(), config.shot.eye())
	_world.add_child(FILTER.instantiate())
	texture = _world.get_texture()
	_warm_light()
	_set_running(false)
	# Un fotogramma subito, mentre si sceglie la squadra: gli shader si preparano lì.
	_world.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(delta: float) -> void:
	_fire.advance(delta)
	_warm_light()


# --- Aprire e guardare --------------------------------------------------------------------

## Quello che ha scelto nel guardaroba, sopra gli abiti della classe.
func wear(look: TamerLook, tamer_class: ClassData) -> void:
	_tamer.model().wear_look(look, tamer_class)


## La squadra di adesso, ognuno al suo posto, e quello da guardare già davanti.
func open(monsters: Array[CampMonster], looked: int) -> void:
	_monsters = monsters
	_looked = looked
	_world.size = _sharp_size()
	_seats = _seats_of(monsters)
	while _figures.size() < monsters.size():
		var figure: RigFigure = RigFigure.new()
		_world.add_child(figure)
		figure.setup(null, 1.0, Vector3.ZERO, false, config.clearing)
		figure.face(maxf(config.shot.tilt, 0.0), config.shot.turn)
		_figures.append(figure)
		_worn.append(null)
		_lying.append(0.0)
	for k: int in _figures.size():
		_figures[k].visible = k < monsters.size()
		if k < monsters.size():
			_stand(k)
	_set_running(true)


## Viene davanti lui, e chi c'era torna al suo posto.
func look(looked: int) -> void:
	var before: int = _looked
	_looked = looked
	for k: int in [before, looked]:
		_figures[k].home = _place_of(k)
		_dress(k, config.hop_seconds)
		_plant(k)
		if _monsters[k].is_down:
			_figures[k].slide_home(config.hop_seconds)
		else:
			_figures[k].hop_home(config.hop_height, config.hop_seconds)


## Tutti con le ossa, o tutti col disegno intero.
func on_bones_toggled() -> void:
	_bones = not _bones
	if _running:
		for k: int in _monsters.size():
			_stand(k)


## Da chiamare a pagina svanita: da qui non disegna più.
func stop() -> void:
	_set_running(false)


func is_running() -> bool:
	return _running


## Dove si vede il mostro k adesso, in pixel del foglio.
func body_of(k: int) -> Rect2:
	var figure: DuelFigure = _figures[k]
	var up: Vector3 = config.shot.view().y
	var aside: Vector3 = config.shot.view().x
	var feet: Vector3 = figure.feet + Vector3.UP * (figure.lift + hover_of(k))
	var tall: float = figure.side * (BODY.y if not _monsters[k].is_down else minf(_lying[k] + 0.04, BODY.y))
	var low: Vector2 = _on_sheet(feet - aside * figure.side * BODY.x * 0.5)
	var high: Vector2 = _on_sheet(feet + aside * figure.side * BODY.x * 0.5 + up * tall)
	return Rect2(low, high - low).abs()


## Quanto sta sospeso da terra: chi ha le ossa lo fa nei suoi movimenti.
func hover_of(k: int) -> float:
	return config.hover if _monsters[k].floats() and not _monsters[k].is_down else 0.0


## Se sta al suo posto, e non in mezzo a un balzo.
func is_settled(k: int) -> bool:
	return _figures[k].feet.distance_to(_figures[k].home) < 0.05


## Il mostro sotto un punto del foglio: fra due, quello davanti (-1 = nessuno).
func monster_at(point: Vector2) -> int:
	var best: int = -1
	for k: int in _monsters.size():
		if body_of(k).has_point(point) and (best < 0 or config.shot.depth_of(_figures[k].feet) < config.shot.depth_of(_figures[best].feet)):
			best = k
	return best


# --- Per le prove --------------------------------------------------------------------------

func figure(k: int) -> RigFigure:
	return _figures[k]


## Quanti pixel del foglio fa una parte del disegno di k, in altezza.
func _sheet_part(k: int, share: float) -> float:
	return absf(_on_sheet(_figures[k].feet + config.shot.view().y * _figures[k].side * share).y - _on_sheet(_figures[k].feet).y)


func scenery() -> DuelScenery:
	return _scenery


func tamer() -> DuelTamer:
	return _tamer


# --- Posti -----------------------------------------------------------------------------------

# Attorno al fuoco nell'ordine del campo, fuori dalla luce gli altri.
func _seats_of(monsters: Array[CampMonster]) -> PackedVector3Array:
	var seats: PackedVector3Array = PackedVector3Array()
	var near: int = 0
	var far: int = 0
	for monster: CampMonster in monsters:
		if monster.where == CampMonster.Where.FIELD:
			seats.append(config.field_seats[near % config.field_seats.size()])
			near += 1
		else:
			seats.append(config.reserve_seats[far % config.reserve_seats.size()])
			far += 1
	return seats


func _place_of(k: int) -> Vector3:
	return config.front if k == _looked else _seats[k]


# Subito al suo posto, senza balzi.
func _stand(k: int) -> void:
	var monster: CampMonster = _monsters[k]
	var figure: RigFigure = _figures[k]
	figure.home = _place_of(k)
	figure.snap_home()
	figure.shown = config.away_shown if monster.where == CampMonster.Where.AWAY else 1.0
	_dress(k, 0.0)
	figure.lie(monster.is_down, k * BREATH_APART)
	figure.hover = hover_of(k) if figure.body == null else 0.0
	_plant(k)
	if monster.is_down:
		_lying[k] = _lying_ink(monster.picture) if figure.body == null else figure.body.reach().end.y / figure.body.data.picture_size
	# Chi ha poca vita sta curvo, come quando combatte.
	var weary: float = config.clearing.tired_strength if monster.life_share() <= config.clearing.tired_life and not monster.is_down else 0.0
	figure.tire(weary)
	figure.tired = weary


# Il disegno girato verso il fuoco, e la luce del posto in cui sta.
func _dress(k: int, seconds: float) -> void:
	var monster: CampMonster = _monsters[k]
	var figure: RigFigure = _figures[k]
	var right: bool = (config.fire_at - figure.home).dot(config.shot.view().x) > 0.0
	figure.show_sprite(monster.picture, config.heights[mini(monster.stage, config.heights.size() - 1)], right != monster.faces_right())
	var rig: RigData = monster.rig() if _bones else null
	if rig != _worn[k]:
		_worn[k] = rig
		figure.wear(rig, monster.picture, right != monster.faces_right())
	elif rig != null:
		figure.turn_round(right)
	if monster.is_down:
		_lay(figure, monster.picture, right != monster.faces_right())
	var dark: bool = monster.where != CampMonster.Where.FIELD and k != _looked
	figure.paint(&"night", config.night if dark else config.night_lit)
	figure.set_tint(config.down_tint if monster.is_down else config.dark_tint if dark else Color.WHITE, seconds)


# Dove poggia, perché l'ombra parta da ogni zampa. Chi sta sospeso ce l'ha staccata davvero.
func _plant(k: int) -> void:
	var figure: RigFigure = _figures[k]
	var monster: CampMonster = _monsters[k]
	if monster.is_down:
		figure.stand_on(Footing.of_fallen(figure.body, figure.is_mirrored()) if figure.body != null else PackedFloat32Array())
	elif monster.floats():
		figure.stand_on(PackedFloat32Array())
	else:
		figure.stand_on(Footing.of_picture(monster.picture, figure.painted(&"flip")))


# Quanto è alto da steso, in parti del suo disegno.
func _lying_ink(picture: Texture2D) -> float:
	var ink: Vector2i = _ink_of(picture).size
	return mini(ink.x, ink.y) / float(picture.get_width())


# Dove c'è disegno in uno sprite. Lo si chiede a ogni fotogramma: si ricorda.
func _ink_of(picture: Texture2D) -> Rect2i:
	if not _inks.has(picture):
		_inks[picture] = picture.get_image().get_used_rect()
	return _inks[picture]


# Come sta chi è a terra. Qui lo si guarda da vicino: poggia su quello che c'è di disegnato, senza
# affondare (si vedrebbe tagliato), e chi è più lungo che alto sta a pancia all'aria, perché
# su un fianco sembrerebbe in piedi sulla coda.
func _lay(figure: DuelFigure, picture: Texture2D, mirrored: bool) -> void:
	var ink: Rect2i = _ink_of(picture)
	var wide: float = picture.get_width()
	if ink.size.x > ink.size.y:
		figure.fall_degrees = BELLY_UP
		figure.fall_drop = ink.position.y / wide
	else:
		figure.fall_degrees = DuelFigure.FALL_DEGREES
		figure.fall_drop = (wide - ink.end.x if mirrored else float(ink.position.x)) / wide


func _warm_light() -> void:
	var glow: float = _fire.glow()
	var spot: PackedVector3Array = PackedVector3Array([Vector3(config.fire_at.x, config.fire_at.z, config.fire_reach)])
	var ground: Color = config.fire_ground
	var skin: Color = config.fire_figure
	_scenery.set_lights(spot, PackedVector3Array([Vector3(ground.r, ground.g, ground.b) * config.fire_strength * glow]))
	var warm: PackedVector3Array = PackedVector3Array([Vector3(skin.r, skin.g, skin.b) * config.fire_strength * glow])
	for figure: DuelFigure in _figures:
		figure.take_lights(spot, warm)
	_tamer.take_lights(spot, warm)


func _on_sheet(place: Vector3) -> Vector2:
	return _camera.unproject_position(place) * FRAME / Vector2(_world.size)


# Quanti punti ha davvero lo schermo, senza passare la misura del foglio: qui è tutto disegno.
func _sharp_size() -> Vector2i:
	var window: Vector2 = Vector2(get_window().size)
	return Vector2i(FRAME * clampf(minf(window.x / FRAME.x, window.y / FRAME.y), 0.5, 1.0))


func _set_running(active: bool) -> void:
	_running = active
	set_process(active)
	_world.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
