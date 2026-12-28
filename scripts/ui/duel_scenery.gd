class_name DuelScenery
extends Node3D
## La radura del duello col boss (docs/PIANO_REGIA_DUELLO.md, passo G1): cielo
## con la luna, colline, terreno corrotto sotto il boss, pini, pietre, erba,
## nebbia e pulviscolo. È solo sfondo: non sa niente del duello.
## Numeri in DuelStageConfig (data/config/duel_stage.tres), disegni in
## art/duel/ (tools/duel_props.py). Le piante sono un MultiMesh per disegno.

## Quante luci degli effetti prende insieme (come VolumeEffects e gli shader).
const LIGHTS: int = 4

## Quante voci insieme (come GUSTS di duel_gust.gdshaderinc).
const GUSTS: int = 4
const GROUND_SHADER: Shader = preload("res://shaders/duel_ground.gdshader")
const SKY_SHADER: Shader = preload("res://shaders/duel_sky.gdshader")
const RIDGE_SHADER: Shader = preload("res://shaders/duel_ridge.gdshader")
const FOG_SHADER: Shader = preload("res://shaders/duel_fog.gdshader")
const PLANT_SHADER: Shader = preload("res://shaders/duel_plant.gdshader")
const MOTE_SHADER: Shader = preload("res://shaders/duel_mote.gdshader")

const PINES: Array[Texture2D] = [preload("res://art/duel/pine0.png"), preload("res://art/duel/pine1.png"), preload("res://art/duel/pine2.png")]
const DEAD_TREES: Array[Texture2D] = [preload("res://art/duel/dead0.png"), preload("res://art/duel/dead1.png")]
const TUFTS: Array[Texture2D] = [preload("res://art/duel/tuft0.png"), preload("res://art/duel/tuft1.png"), preload("res://art/duel/tuft2.png")]
const STONES: Array[Texture2D] = [preload("res://art/duel/stone0.png"), preload("res://art/duel/stone1.png"), preload("res://art/duel/stone2.png")]

const GROUND_SIZE: float = 160.0
const SKY_RADIUS: float = 120.0
const BACKGROUND: Color = Color(0.05, 0.04, 0.1)
## Le file di colline, dalla più lontana: raggio, altezza, colori in basso e
## in alto, quante gobbe, base, ampiezza, seme, denti (le cime degli alberi).
const RIDGES: Array[Array] = [
	[70.0, 16.0, Color(0.21, 0.12, 0.40), Color(0.33, 0.18, 0.52), 3.0, 0.3, 0.5, 1.0, 0.0],
	[48.0, 8.0, Color(0.12, 0.075, 0.26), Color(0.20, 0.115, 0.36), 4.0, 0.25, 0.5, 5.0, 0.06],
	[34.0, 5.0, Color(0.065, 0.045, 0.16), Color(0.11, 0.07, 0.23), 5.0, 0.2, 0.38, 9.0, 0.22],
]
## I banchi di nebbia: quanto stanno indietro (o avanti) rispetto al centro
## del campo, e quanto sono densi.
const FOG_BANKS: Array[Vector2] = [Vector2(-13.0, 0.55), Vector2(-9.5, 0.5), Vector2(-7.4, 0.42), Vector2(-5.8, 0.36)]
const FOG_SIZE: Vector2 = Vector2(30.0, 3.4)
const PINE_SHARE: float = 0.78
const TREE_SWAY: float = 0.035
const TUFT_SWAY: float = 0.07
## Gli ingombri delle figure (larghezza, altezza), per non piantarci niente davanti.
const FIGURE_ROOM: Vector2 = Vector2(2.6, 2.6)
const BOSS_ROOM: Vector2 = Vector2(6.0, 6.4)
const MOTE_SIZE: float = 0.04
## Più vicino di così alla camera una pianta diventa enorme: non si pianta.
const NEAREST: float = 7.5
## Il campo è un ovale: quanto pesano x e z nella distanza dal centro (come in
## duel_ground.gdshader).
const FIELD_OVAL: Vector2 = Vector2(0.86, 1.15)

var _planted: Array[Dictionary] = []
var _lit: Array[ShaderMaterial] = []
## Per ogni disegno: dove, quanto alto, tinta e dondolio di ogni copia.
var _copies: Dictionary = {}
## Le figure viste da ogni inquadratura: {eye, rects: [[rettangolo, distanza]]}.
var _views: Array[Dictionary] = []
## Quanto la luce degli effetti accende la radura (light_gain dei dati).
var _gain: float = 1.0
## Com'era girata la camera quando si è piantato tutto, e chi si gira con lei.
var _planted_turn: float = 0.0
var _plant_materials: Array[ShaderMaterial] = []
var _banks: Array[MeshInstance3D] = []
## Quanto è rosso il cielo (0-1), e chi si tinge con lui.
var _rage: float = 0.0
var _raging: Tween
## Quanto è buio (0-1): il boss prepara l'attacco speciale.
var _dark: float = 0.0
var _darkening: Tween
var _sky_materials: Array[ShaderMaterial] = []


## Quanto corre la radura (1 = normale): erba, pulviscolo e nebbia vanno con lei.
var speed: float = 1.0
var _clock: float = 0.0
## Le ultime voci passate di qui (duel_gust.gdshaderinc).
var _gust_from: PackedVector4Array = PackedVector4Array([Vector4(0, 0, 0, 1), Vector4(0, 0, 0, 1), Vector4(0, 0, 0, 1), Vector4(0, 0, 0, 1)])
var _gust_way: PackedVector4Array = PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
var _gust: int = 0
## I materiali che si muovono da soli.
var _living: Array[ShaderMaterial] = []


func _process(delta: float) -> void:
	_clock += delta * speed
	for material: ShaderMaterial in _living:
		material.set_shader_parameter(&"clock", _clock)


## Costruisce la radura (da capo, se c'era già).
func build(config: DuelStageConfig) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_planted.clear()
	_lit.clear()
	_copies.clear()
	_plant_materials.clear()
	_banks.clear()
	_sky_materials.clear()
	_living.clear()
	_rage = 0.0
	_dark = 0.0
	_planted_turn = config.choice_shot.turn
	_build_sky(config)
	_build_ground(config)
	_find_views(config)
	_plant_all(config)
	_build_plants(config)
	_build_fog(config)
	_build_motes(config)


## La luce degli effetti, come arriva da lights_changed di VolumeEffects:
## spots = x, z e raggio; glows = colore già moltiplicato per la forza.
func set_lights(spots: PackedVector3Array, glows: PackedVector3Array) -> void:
	for material: ShaderMaterial in _lit:
		teach_lights(material, spots, glows, _gain)


## Passa le luci a un materiale che usa duel_light.gdshaderinc (anche le figure).
static func teach_lights(material: ShaderMaterial, spots: PackedVector3Array, glows: PackedVector3Array, gain: float) -> void:
	pack_lights(spots, glows, gain, material.set_shader_parameter)


## Lo stesso per chi ha i suoi modi di dirlo al materiale: tell(nome, valore).
static func pack_lights(spots: PackedVector3Array, glows: PackedVector3Array, gain: float, tell: Callable) -> void:
	var lights: PackedVector4Array = PackedVector4Array()
	var colors: PackedVector3Array = PackedVector3Array()
	lights.resize(LIGHTS)
	colors.resize(LIGHTS)
	for i: int in mini(spots.size(), LIGHTS):
		lights[i] = Vector4(spots[i].x, spots[i].y, spots[i].z, 0.0)
		colors[i] = glows[i] * gain
	tell.call(&"lights", lights)
	tell.call(&"light_colors", colors)


## La camera gira: piante e nebbia restano rivolte a lei. turn in gradi.
func face(turn: float) -> void:
	var turned: float = deg_to_rad(turn - _planted_turn)
	for material: ShaderMaterial in _plant_materials:
		material.set_shader_parameter(&"turned", turned)
	for bank: MeshInstance3D in _banks:
		bank.basis = CameraConfig.sprite_basis(0.0, turn)


## La voce del boss passa da from a to in seconds secondi, e arriva fino a reach (parte della strada):
## erba, rami e pulviscolo si coricano quando gli arriva addosso.
func gust(from: Vector3, to: Vector3, seconds: float, reach: float, force: float) -> void:
	var way: Vector2 = Vector2(to.x - from.x, to.z - from.z)
	_gust_from[_gust] = Vector4(from.x, from.z, _clock, way.length() / maxf(seconds, 0.01))
	var ahead: Vector2 = way.normalized()
	_gust_way[_gust] = Vector4(ahead.x, ahead.y, force, way.length() * reach)
	_gust = (_gust + 1) % GUSTS
	for material: ShaderMaterial in _living:
		material.set_shader_parameter(&"gust_from", _gust_from)
		material.set_shader_parameter(&"gust_way", _gust_way)


## Il cielo, la luna e le colline diventano rossi (1 = del tutto) in seconds secondi.
func set_rage(amount: float, seconds: float) -> void:
	if _raging != null and _raging.is_valid():
		_raging.kill()
	if seconds <= 0.0 or not is_inside_tree():
		_show_rage(amount)
		return
	_raging = create_tween()
	_raging.tween_method(_show_rage, _rage, amount, seconds)


## Il cielo e le colline si scuriscono (1 = quasi neri) in seconds secondi.
func set_dark(amount: float, seconds: float) -> void:
	if _darkening != null and _darkening.is_valid():
		_darkening.kill()
	if seconds <= 0.0 or not is_inside_tree():
		_show_dark(amount)
		return
	_darkening = create_tween()
	_darkening.tween_method(_show_dark, _dark, amount, seconds)


func dark() -> float:
	return _dark


func _show_dark(amount: float) -> void:
	_dark = amount
	for material: ShaderMaterial in _sky_materials:
		material.set_shader_parameter(&"dark", amount)


func rage() -> float:
	return _rage


func _show_rage(amount: float) -> void:
	_rage = amount
	for material: ShaderMaterial in _sky_materials:
		material.set_shader_parameter(&"rage", amount)


## Per le prove: cosa è stato piantato ({at, height, kind}) e chi prende luce.
func planted() -> Array[Dictionary]:
	return _planted.duplicate(true)


func lit_materials() -> Array[ShaderMaterial]:
	return _lit



# --- Cielo e terreno ---

func _build_sky(config: DuelStageConfig) -> void:
	_gain = config.light_gain
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BACKGROUND
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = SKY_RADIUS
	ball.height = SKY_RADIUS * 2.0
	_sky_materials.append(_material(SKY_SHADER, {"moon": config.moon_direction, "rage": 0.0, "dark": 0.0}))
	_add(ball, _sky_materials[0], config.middle())
	for ridge: Array in RIDGES:
		var wall: CylinderMesh = CylinderMesh.new()
		wall.top_radius = ridge[0]
		wall.bottom_radius = ridge[0]
		wall.height = ridge[1]
		wall.cap_top = false
		wall.cap_bottom = false
		wall.radial_segments = 96
		var painted: ShaderMaterial = _material(RIDGE_SHADER, {"rage": 0.0, "dark": 0.0, "low": ridge[2], "high": ridge[3], "hills": ridge[4], "base": ridge[5], "swell": ridge[6], "row_seed": ridge[7], "teeth": ridge[8]})
		_sky_materials.append(painted)
		_add(wall, painted, Vector3(0.0, (ridge[1] as float) * 0.5 - 0.4, 0.0))


func _build_ground(config: DuelStageConfig) -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(GROUND_SIZE, GROUND_SIZE)
	var material: ShaderMaterial = _material(GROUND_SHADER, {
		"boss": Vector2(config.boss_at.x, config.boss_at.z),
		"tamer": Vector2(config.tamer_at.x, config.tamer_at.z),
		"corruption_reach": config.corruption_reach,
	})
	_lit.append(material)
	_living.append(material)
	_add(plane, material, Vector3.ZERO)


# --- Piante ---

func _plant_all(config: DuelStageConfig) -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = config.scenery_seed
	var middle: Vector3 = config.middle()
	for k: int in config.trees:
		var angle: float = dice.randf() * TAU
		var away: float = dice.randf_range(config.trees_from, config.trees_to)
		var pine: bool = dice.randf() < PINE_SHARE
		var kinds: Array[Texture2D] = PINES if pine else DEAD_TREES
		var texture: Texture2D = kinds[dice.randi_range(0, kinds.size() - 1)]
		var height: float = dice.randf_range(5.0, 8.5)
		# Più sono lontani, più sbiadiscono nel viola della nebbia.
		var tint: Color = Color(1.1, 1.0, 1.35).lerp(Color(1.9, 1.5, 2.8), clampf((away - config.trees_from) / maxf(config.trees_to - config.trees_from, 0.1), 0.0, 1.0))
		_plant("tree", texture, middle + Vector3(cos(angle) * away * 1.1, 0.0, sin(angle) * away), height, tint, TREE_SWAY)
	for k: int in config.tufts:
		var at: Vector3 = middle + Vector3(dice.randf_range(-15.0, 15.0), 0.0, dice.randf_range(-11.0, 9.0))
		var texture: Texture2D = TUFTS[dice.randi_range(0, TUFTS.size() - 1)]
		var height: float = dice.randf_range(0.5, 0.95)
		var lone: bool = dice.randf() < 0.06
		var from_middle: Vector2 = Vector2(at.x - middle.x, at.z - middle.z) * FIELD_OVAL
		# Nel campo solo qualche ciuffo sperso.
		if from_middle.length() < config.field_radius and not lone:
			continue
		_plant("tuft", texture, at, height, Color(1.15, 1.1, 1.4), TUFT_SWAY)
	# Le pietre incise: un cerchio rotto attorno al campo.
	for k: int in config.stones:
		var angle: float = k * TAU / config.stones + 0.22
		var at: Vector3 = middle + Vector3(cos(angle) * config.stone_circle.x, 0.0, sin(angle) * config.stone_circle.y)
		_plant("stone", STONES[k % STONES.size()], at, dice.randf_range(1.9, 3.4), Color(1.15, 1.1, 1.35), 0.0)


# Pianta una copia, se non copre nessuno e (se è alta) sta fuori dal campo.
func _plant(kind: String, texture: Texture2D, at: Vector3, height: float, tint: Color, sway: float) -> void:
	var width: float = height * texture.get_width() / texture.get_height()
	if _covers_someone(at, Vector2(width, height)):
		return
	_planted.append({"at": at, "height": height, "kind": kind})
	if not _copies.has(texture):
		_copies[texture] = []
	(_copies[texture] as Array).append([at, height, Color(tint, sway)])


func _build_plants(config: DuelStageConfig) -> void:
	for texture: Texture2D in _copies:
		var copies: Array = _copies[texture]
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(float(texture.get_width()) / texture.get_height(), 1.0)
		quad.center_offset = Vector3(0.0, 0.49, 0.0)
		quad.subdivide_depth = 5
		var material: ShaderMaterial = _material(PLANT_SHADER, {"sprite": texture})
		_lit.append(material)
		_plant_materials.append(material)
		_scatter(quad, material, config.view_basis(), copies)


# --- Aria ---

func _build_fog(config: DuelStageConfig) -> void:
	var toward: Vector3 = config.view_basis().z
	toward = Vector3(toward.x, 0.0, toward.z).normalized()
	for k: int in FOG_BANKS.size():
		var quad: QuadMesh = QuadMesh.new()
		quad.size = FOG_SIZE
		var tint: Color = Color(0.42, 0.26, 0.72).lerp(Color(0.28, 0.26, 0.58), float(k) / FOG_BANKS.size())
		var bank: MeshInstance3D = _add(quad, _material(FOG_SHADER, {"color": tint, "amount": FOG_BANKS[k].y, "bank_seed": k * 3.7}), config.middle() + toward * FOG_BANKS[k].x + Vector3(0.0, 1.25, 0.0))
		_banks.append(bank)
	face(_planted_turn)


func _build_motes(config: DuelStageConfig) -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = config.scenery_seed + 1
	var copies: Array = []
	for k: int in config.motes:
		var at: Vector3 = config.middle() + Vector3(dice.randf_range(-11.0, 11.0), 0.0, dice.randf_range(-8.0, 6.0))
		copies.append([at, 1.0, Color(dice.randf(), dice.randf(), 0.0, 0.0)])
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(MOTE_SIZE, MOTE_SIZE)
	_scatter(quad, _material(MOTE_SHADER, {}), config.view_basis(), copies)


# --- Chi sta davanti a chi ---

# Dove si vedono le figure da ogni inquadratura, per tutte le squadre.
func _find_views(config: DuelStageConfig) -> void:
	_views.clear()
	var figures: Array[Array] = [[config.tamer_at, FIGURE_ROOM], [config.boss_at, BOSS_ROOM]]
	for count: int in [2, 3, 4]:
		for place: Vector3 in config.places(count):
			figures.append([place, FIGURE_ROOM])
	for shot: DuelShot in config.views():
		var view: Basis = shot.view()
		var eye: Vector3 = shot.eye()
		var seen: Array[Array] = []
		for figure: Array in figures:
			seen.append([_seen(view, eye, figure[0], figure[1]), -((figure[0] as Vector3) - eye).dot(view.z)])
		_views.append({"eye": eye, "view": view, "seen": seen})


# Davanti a una figura, o troppo vicina alla camera, in qualche inquadratura.
func _covers_someone(at: Vector3, room: Vector2) -> bool:
	for from: Dictionary in _views:
		var view: Basis = from["view"]
		var eye: Vector3 = from["eye"]
		var away: float = -(at - eye).dot(view.z)
		if away <= 0.0:
			continue
		if away < NEAREST:
			return true
		var rect: Rect2 = _seen(view, eye, at, room)
		for figure: Array in from["seen"]:
			if away < (figure[1] as float) and rect.intersects(figure[0]):
				return true
	return false


# Il rettangolo che una figura coi piedi in at occupa nella vista (prospettiva,
# senza unità: basta per confrontare).
static func _seen(view: Basis, eye: Vector3, at: Vector3, room: Vector2) -> Rect2:
	var from: Vector3 = at - eye
	var away: float = maxf(-from.dot(view.z), 0.01)
	var feet: Vector2 = Vector2(from.dot(view.x), from.dot(view.y)) / away
	return Rect2(feet - Vector2(room.x * 0.5 / away, 0.0), room / away)


# --- Pezzi ---

func _material(shader: Shader, values: Dictionary) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	for key: String in values:
		material.set_shader_parameter(key, values[key])
	if shader in [PLANT_SHADER, FOG_SHADER, MOTE_SHADER]:
		_living.append(material)
	return material


func _add(mesh: Mesh, material: ShaderMaterial, at: Vector3) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


# Tante copie di una forma: ognuna [dove, quanto grande, dati per lo shader].
func _scatter(mesh: Mesh, material: ShaderMaterial, view: Basis, copies: Array) -> void:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = copies.size()
	for i: int in copies.size():
		many.set_instance_transform(i, Transform3D(view.scaled_local(Vector3.ONE * (copies[i][1] as float)), copies[i][0]))
		many.set_instance_custom_data(i, copies[i][2])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Dondolio e pulviscolo escono dal riquadro calcolato da Godot.
	node.extra_cull_margin = 6.0
	add_child(node)
