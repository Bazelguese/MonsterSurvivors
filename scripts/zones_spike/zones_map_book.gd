class_name ZonesMapBook
extends TextureRect
## Il libro della mappa in 3D, in un piccolo mondo suo: pagine dipinte, luoghi in piedi sul loro
## cartoncino, nemici, gettoni e nuvole di carta. Disegna lo stato che riceve (ZonesMapState) e le
## cose da guardare; nomi, numeri e mouse sono di ZonesMapBoard. Il gioco è fermo: va col tempo vero.
## Modello e misure li fa tools/book_model.py.

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")
const EYES: EyeMap = preload("res://data/config/eyes.tres")
const ROSTER: RosterData = preload("res://data/config/roster.tres")
const PAPER_SHADER: Shader = preload("res://shaders/book_paper.gdshader")
const PAGE_SHADER: Shader = preload("res://shaders/book_page.gdshader")
const CUTOUT_SHADER: Shader = preload("res://shaders/book_cutout.gdshader")
const FRAME: Vector2i = Vector2i(1920, 1080)
const OAK: int = StrongholdData.Landmark.OAK
const PROPS: PackedStringArray = ["bush", "flame", "wave", "thorn"]
const SPARE: PackedStringArray = ["spine", "bush", "flame", "wave", "thorn", "cloud", "bolt", "ring", "look", "hole_lair", "spur_0", "spur_1", "spur_2"]
const OCHRE: Color = Color(0.878, 0.541, 0.133)
const OCHRE_DARK: Color = Color(0.54, 0.27, 0.063)
const STORM: Color = Color(0.45, 0.56, 0.86)
const BONE: Color = Color(0.72, 0.67, 0.57)
const INK: Color = Color(0.11, 0.075, 0.06)
## Le figure di chi marcia: quanti nemici per ognuna, quante al massimo.
const MARCH_EACH: float = 25.0
const MARCH_MOST: int = 6
## Il foglio dei gettoni: quante caselle per lato e quanto è grande una casella.
const CELLS: int = 6
const CELL: int = 170
const PIN: float = 0.05
const TOKEN_EDGE: float = 0.08
## Di quanto il foglio di una figura è più grande del disegno (come SPARE in book_cutout).
const SPARE_EDGE: float = 0.05
const SHADOW_BIAS: float = 0.09


## Un luogo sul libro: il nodo che si alza, e quanto è alzato (0-1).
class Stand:
	var node: Node3D
	var base: Vector3 = Vector3.ZERO
	var size: float = 1.0
	var up: float = 0.0


## Chi sta su un cartoncino senza farne parte (gettoni, colonne, domatore): si alza con lui.
class Rider:
	var node: Node3D
	var stand: Stand
	var local: Vector3 = Vector3.ZERO


## Il libro di questa terra, da dare prima che entri in scena.
var data: ZonesMapBookData
## Il domatore ritagliato nella carta: la figura la fa qualcun altro (ZonesMap).
var tamer_picture: Texture2D

var _world: SubViewport
var _root: Node3D
var _camera: Camera3D
var _parts: Dictionary[String, Mesh] = {}
## Le due metà del libro (sinistra, destra), che girano attorno al dorso, e il dorso.
var _halves: Array[Node3D] = []
var _spine: MeshInstance3D
## Quanto sono in piedi i pop-up (0-1).
var _raised: float = 1.0
## Tutto quello che cambia: si rifà a ogni apertura.
var _loose: Node3D
var _flag: ZonesMapFlag
var _quarter: MultiMeshInstance3D
## Dove stanno i suoi pezzi, in unità della brughiera.
var _quarter_spots: PackedVector2Array = PackedVector2Array()
var _quarter_of: ZonesQuarterData
var _stands: Dictionary[ZonesMapThing, Stand] = {}
var _tokens: Dictionary[ZonesMapThing, MeshInstance3D] = {}
var _riders: Array[Rider] = []
var _cutouts: Dictionary[Texture2D, ShaderMaterial] = {}
var _living: Array[ShaderMaterial] = []
var _ring: MeshInstance3D
## Quanto è cresciuto il quarto (0-1): quando lo si guarda.
var _bloomed: float = 0.0
var _cloud: Node3D
var _hole: ShaderMaterial
var _pink: OmniLight3D
var _sheet: SubViewport
var _signs: Control
var _cells: Array[Callable] = []
var _s: ZonesMapState
var _looked: ZonesMapThing
var _clock: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_build_world()
	_build_book()
	_build_sheet()
	_flag = ZonesMapFlag.new()
	_root.add_child(_flag)
	_flag.setup(_parts["flag"])
	_loose = Node3D.new()
	_root.add_child(_loose)
	_try_everything()
	texture = _world.get_texture()


func open(state: ZonesMapState, things: Array[ZonesMapThing]) -> void:
	_s = state
	_looked = null
	_clear()
	_lay_spur()
	_lay_roads()
	for thing: ZonesMapThing in things:
		match thing.look:
			ZonesMapThing.Look.PLACE, ZonesMapThing.Look.QUIET, ZonesMapThing.Look.LAIR:
				_stand_up(thing)
			ZonesMapThing.Look.ERRAND, ZonesMapThing.Look.ALTAR, ZonesMapThing.Look.EVENT:
				_stand_token(thing)
	_lay_done()
	_march()
	_stand_tamer()
	_seat_riders()
	_grow_quarter()
	if _s.has_storm():
		_hang_storm()
	if _s.event != null and _s.event.from != _s.event.to:
		_lay_way()
	_flag.show_mark(_s, true)
	_signs.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## Da chiamare a mappa svanita: da qui non disegna più.
func stop() -> void:
	_world.render_target_update_mode = SubViewport.UPDATE_DISABLED


func is_running() -> bool:
	return _world.render_target_update_mode != SubViewport.UPDATE_DISABLED


func look(thing: ZonesMapThing) -> void:
	_looked = thing


## Il segno è cambiato mentre si guarda.
func show_mark() -> void:
	_flag.show_mark(_s)


func flag() -> ZonesMapFlag:
	return _flag


## Per le prove: quanti luoghi, gettoni e pezzi del quarto ci sono, e quante figure ha un luogo.
func stands() -> int:
	return _stands.size()


func tokens() -> int:
	return _tokens.size()


func quarter_pieces() -> PackedVector2Array:
	return _quarter_spots


func figures_on(thing: ZonesMapThing) -> int:
	return _stands[thing].node.get_children().filter(func(child: MeshInstance3D) -> bool: return child.mesh is QuadMesh and (child.material_override as ShaderMaterial).get_shader_parameter(&"corrupted") != null).size()


func camera() -> Camera3D:
	return _camera


## Quanto è chiuso, in gradi per metà: 0 = aperto, 90 = chiuso.
func fold(degrees: float) -> void:
	var turn: float = deg_to_rad(degrees)
	for k: int in 2:
		_halves[k].transform = Transform3D(Basis(Vector3.BACK, turn * (k * 2 - 1)), Vector3.UP * data.fold)
	# Il dorso unisce i bordi interni delle copertine.
	var reach: float = data.fold + 0.055
	_spine.visible = degrees > 1.0
	_spine.position.y = data.fold - reach * cos(turn)
	_spine.scale.x = maxf(2.0 * reach * sin(turn), 0.01)


## Dov'è adesso la metà di sinistra.
func left_cover() -> Transform3D:
	return _halves[0].transform


## Quanto sono in piedi i pop-up, da 0 a 1: si alzano prima quelli lontani dal dorso.
func raise(share: float) -> void:
	_raised = share
	_loose.visible = share > 0.0
	_flag.visible = share > 0.0
	if _quarter != null:
		_quarter.visible = share > 0.0


# Quanto è in piedi una cosa a quella distanza dal dorso: passa un po' il segno e torna.
func _popped(x: float) -> float:
	if _raised >= 1.0:
		return 1.0
	var t: float = clampf(_raised * 1.6 - 0.6 * (1.0 - minf(absf(x) / 2.4, 1.0)), 0.0, 1.0) - 1.0
	return maxf(1.0 + (CONFIG.pop_back + 1.0) * t * t * t + CONFIG.pop_back * t * t, 0.002)


# Le cose senza un movimento loro si alzano dai piedi; quelle stese sulla pagina ci affondano.
func _pop_up() -> void:
	for child: Node in _loose.get_children():
		var node: Node3D = child as Node3D
		node.scale.y = node.scale.x * _popped(node.position.x)


## Per le prove: aperto del tutto, coi pop-up in piedi.
func is_flat() -> bool:
	return _raised >= 1.0 and _halves.all(func(half: Node3D) -> bool: return half.basis.is_equal_approx(Basis.IDENTITY)) and not _spine.visible


func stage() -> Node3D:
	return _root


func advance(delta: float) -> void:
	_clock += delta
	for material: ShaderMaterial in _living:
		material.set_shader_parameter(&"clock", _clock)
	var share: float = 1.0 - exp(-CONFIG.follow * delta)
	for thing: ZonesMapThing in _stands:
		var stand: Stand = _stands[thing]
		stand.up = lerpf(stand.up, 1.0 if thing == _looked else 0.0, share)
		stand.node.position = stand.base + Vector3.UP * CONFIG.looked_rise * stand.up
		stand.node.scale = Vector3.ONE * stand.size * lerpf(1.0, CONFIG.looked_size, stand.up)
	for rider: Rider in _riders:
		rider.node.position = rider.stand.node.position + rider.local * lerpf(1.0, CONFIG.looked_size, rider.stand.up)
	for thing: ZonesMapThing in _tokens:
		var token: MeshInstance3D = _tokens[thing]
		var most: float = CONFIG.event_looked if thing.look == ZonesMapThing.Look.EVENT else CONFIG.token_looked
		var size: float = lerpf(token.scale.x, most if thing == _looked else 1.0, share)
		token.scale = Vector3.ONE * size
		# Il bordo di stoffa ocra attorno al gettone guardato.
		(token.material_override as ShaderMaterial).set_shader_parameter(&"edge", TOKEN_EDGE * inverse_lerp(1.0, most, size))
		# Chi chiama, e l'evento in corso, saltellano.
		var calls: bool = thing.look == ZonesMapThing.Look.EVENT or (thing.look == ZonesMapThing.Look.ERRAND and thing.index == _s.call)
		if calls:
			token.position.y = _spot_of(thing).y + absf(sin(_clock * 3.2)) * 0.05
	_pop_up()
	_flag.scale.y = _popped(0.0)
	_flag.advance(delta)
	_follow_ring()
	if _quarter != null:
		_bloomed = lerpf(_bloomed, 1.0 if _looked != null and _looked.look == ZonesMapThing.Look.QUARTER else 0.0, share)
		var props: ShaderMaterial = _quarter.material_override
		props.set_shader_parameter(&"grow", lerpf(1.0, CONFIG.quarter_grown + 0.08 * sin(_clock * 3.0), _bloomed) * clampf(_raised * 1.6 - 0.6, 0.002, 1.0))
		props.set_shader_parameter(&"shade", lerpf(1.0, 1.15, _bloomed))
	if _cloud != null:
		_cloud.position.y = cloud_spot(_s.storm_at, _s).y + sin(_clock * 0.9) * 0.02
		for k: int in _cloud.get_child_count():
			var bolt: MeshInstance3D = _cloud.get_child(k) as MeshInstance3D
			bolt.visible = k == 0 or fposmod(_clock * 0.8 + k * 0.37, 1.0) < 0.55
	if _hole != null:
		var beat: float = CONFIG.lair_open * (1.0 + 0.22 * sin(_clock * 1.7)) if _s.lair_open else CONFIG.lair_shut
		_hole.set_shader_parameter(&"glow", beat)
		_pink.light_energy = CONFIG.lair_energy * beat / CONFIG.lair_open


# --- Dove sta ogni cosa (lo chiede anche ZonesMapBoard) ---------------------------------------------

## I piedi di una cosa sul libro.
static func spot(thing: ZonesMapThing, s: ZonesMapState) -> Vector3:
	var book: ZonesMapBookData = s.config.map_book
	var at: Vector2 = book.kept_in_sky(thing.at) if thing.look == ZonesMapThing.Look.STORM else book.kept(thing.at)
	var foot: Vector3 = book.ground(at)
	match thing.look:
		ZonesMapThing.Look.PLACE, ZonesMapThing.Look.QUIET:
			foot.y = book.tops[landmark(thing, s)]
		ZonesMapThing.Look.LAIR:
			foot.y = _lair_top(s)
		ZonesMapThing.Look.ERRAND, ZonesMapThing.Look.ALTAR, ZonesMapThing.Look.EVENT, ZonesMapThing.Look.MARCH:
			foot.y = maxf(foot.y, floor_at(at, s))
	return foot


## Il cartoncino di un luogo: raggio e quanto è alto quello che ci sta sopra.
static func stand_size(thing: ZonesMapThing, s: ZonesMapState) -> Vector2:
	var book: ZonesMapBookData = s.config.map_book
	var k: int = book.lair() if thing.look == ZonesMapThing.Look.LAIR else landmark(thing, s)
	return Vector2(book.radii[k], book.talls[k]) * (CONFIG.quiet_size if thing.look == ZonesMapThing.Look.QUIET else 1.0)


static func landmark(thing: ZonesMapThing, s: ZonesMapState) -> int:
	return thing.index if thing.look == ZonesMapThing.Look.QUIET else int(s.config.strongholds[thing.index].landmark)


## La quota di chi ci sta sopra: del cartoncino, se lì c'è un luogo, se no della pagina.
static func floor_at(at: Vector2, s: ZonesMapState) -> float:
	var book: ZonesMapBookData = s.config.map_book
	for place: StrongholdData in s.config.places:
		var size: float = 1.0 if s.config.strongholds.any(func(taken: StrongholdData) -> bool: return taken.landmark == place.landmark) else CONFIG.quiet_size
		if at.distance_to(place.center) < book.radii[place.landmark] * book.unit * size:
			return book.tops[place.landmark]
	if at.distance_to(s.config.lair) < book.lair_radius() * book.unit:
		return _lair_top(s)
	return book.ground(at).y


static func _lair_top(s: ZonesMapState) -> float:
	for k: int in s.config.lairs.size():
		if s.config.lairs[k].distance_to(s.config.lair) < 1.0:
			return s.config.map_book.lair_tops[k]
	return s.config.map_book.ground(s.config.lair).y


## Quanto è grande il gettone di un segno (0 = non ne ha).
static func token_size(thing: ZonesMapThing) -> float:
	match thing.look:
		ZonesMapThing.Look.ERRAND, ZonesMapThing.Look.ALTAR:
			return CONFIG.token_size
		ZonesMapThing.Look.EVENT:
			return CONFIG.event_size
	return 0.0


## Un punto alto così, di una cosa in piedi piegata indietro.
static func above(foot: Vector3, tall: float) -> Vector3:
	return foot + Vector3(0.0, cos(deg_to_rad(CONFIG.lean)), -sin(deg_to_rad(CONFIG.lean))) * tall


## Dove è appesa la nuvola del temporale, e quanto è larga a metà.
static func cloud_spot(at: Vector2, s: ZonesMapState) -> Vector3:
	var foot: Vector3 = s.config.map_book.ground(s.config.map_book.kept_in_sky(at))
	return Vector3(foot.x, CONFIG.cloud_lift, foot.z)


static func cloud_size(s: ZonesMapState) -> float:
	return s.storm_radius / s.config.map_book.unit * CONFIG.cloud_size


func _spot_of(thing: ZonesMapThing) -> Vector3:
	return spot(thing, _s)


# --- Il mondo ----------------------------------------------------------------------------------------

func _build_world() -> void:
	_world = SubViewport.new()
	_world.size = FRAME
	_world.own_world_3d = true
	_world.transparent_bg = true
	_world.msaa_3d = Viewport.MSAA_4X
	# Un fotogramma subito, mentre si sceglie la squadra: gli shader si preparano lì.
	_world.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_world)
	_root = Node3D.new()
	_world.add_child(_root)
	var air: WorldEnvironment = WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = CONFIG.night_color
	air.environment.ambient_light_energy = CONFIG.night_energy
	air.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_root.add_child(air)
	var lamp: SpotLight3D = SpotLight3D.new()
	_root.add_child(lamp)
	lamp.look_at_from_position(CONFIG.lamp_at, CONFIG.lamp_to)
	lamp.light_color = CONFIG.lamp_color
	lamp.light_energy = CONFIG.lamp_energy
	lamp.spot_range = 20.0
	lamp.spot_angle = CONFIG.lamp_angle
	lamp.spot_attenuation = 0.9
	lamp.spot_angle_attenuation = 1.2
	lamp.shadow_enabled = true
	lamp.shadow_blur = 1.2
	lamp.shadow_bias = SHADOW_BIAS
	lamp.shadow_normal_bias = 1.6
	_pink = OmniLight3D.new()
	_pink.light_color = CONFIG.lair_color
	_pink.omni_range = 1.2
	_root.add_child(_pink)
	_camera = Camera3D.new()
	_camera.fov = CONFIG.fov
	_camera.transform = CONFIG.view()
	_root.add_child(_camera)


func _build_book() -> void:
	var model: Node = data.model.instantiate()
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		_parts[String(node.name)] = (node as MeshInstance3D).mesh
	model.free()
	var paper: ShaderMaterial = _paper()
	for side: String in ["l", "r"]:
		var half: Node3D = Node3D.new()
		_root.add_child(half)
		_halves.append(half)
		var page: ShaderMaterial = ShaderMaterial.new()
		page.shader = PAGE_SHADER
		page.set_shader_parameter(&"page", data.page)
		for view: MeshInstance3D in [_put(half, "cover_" + side, paper), _put(half, "wild_" + side, paper), _put(half, "land_" + side, page)]:
			view.position.y = -data.fold
	_spine = _put(_root, "spine", paper)
	fold(0.0)
	_ring = _put(_root, "ring", _paper())


# Il foglio dei gettoni: un disegno per casella, rifatto a ogni apertura.
func _build_sheet() -> void:
	_sheet = SubViewport.new()
	_sheet.size = Vector2i.ONE * CELLS * CELL
	_sheet.transparent_bg = true
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sheet)
	_signs = Control.new()
	_signs.size = Vector2.ONE * CELLS * CELL
	_sheet.add_child(_signs)
	_signs.draw.connect(func() -> void:
		for k: int in _cells.size():
			_cells[k].call(_corner_of(k) + Vector2.ONE * CELL * 0.5))


# Una cosa per genere, per il fotogramma di preparazione.
func _try_everything() -> void:
	for part: String in SPARE:
		if _parts.has(part):
			_put(_loose, part, _paper())
	_scatter("bush", [Transform3D.IDENTITY])
	_cut(data.oak, 0.5, _loose)
	_loose.add_child(_ribbon(PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.RIGHT * 2.0]), 0.02, [OCHRE], 0.0))


func _clear() -> void:
	_root.remove_child(_loose)
	_loose.free()
	_loose = Node3D.new()
	_root.add_child(_loose)
	_stands.clear()
	_tokens.clear()
	_riders.clear()
	_cells.clear()
	_living = _living.filter(func(material: ShaderMaterial) -> bool: return _cutouts.values().has(material))
	_cloud = null


# --- I luoghi ----------------------------------------------------------------------------------------

func _stand_up(thing: ZonesMapThing) -> void:
	var is_lair: bool = thing.look == ZonesMapThing.Look.LAIR
	var is_quiet: bool = thing.look == ZonesMapThing.Look.QUIET
	var is_free: bool = thing.look == ZonesMapThing.Look.PLACE and _s.freed[thing.index] == 1
	var which: int = data.lair() if is_lair else landmark(thing, _s)
	var stand: Stand = Stand.new()
	stand.node = Node3D.new()
	stand.base = _spot_of(thing)
	stand.size = CONFIG.quiet_size if is_quiet else 1.0
	stand.node.position = stand.base
	stand.node.scale = Vector3.ONE * stand.size
	_loose.add_child(stand.node)
	_stands[thing] = stand
	var color: Color = CONFIG.lair_card if is_lair else CONFIG.quiet_card if is_quiet else CONFIG.free_card if is_free else CONFIG.held_card
	_put(stand.node, "card_" + data.names[which], _paper(Color(color, 1.0)))
	if _parts.has("place_" + data.names[which]):
		_put(stand.node, "place_" + data.names[which], _paper(CONFIG.free_tint if is_free else Color(1.0, 1.0, 1.0, 0.0)))
	if which == OAK:
		var tree: MeshInstance3D = _cut(data.oak, CONFIG.oak_tall, stand.node)
		tree.position = Vector3(0.0, 0.0, -0.04)
	if is_lair:
		_hole = _paper()
		_put(stand.node, "hole_lair", _hole)
		_pink.position = stand.base + Vector3.UP * 0.35
		# Il ferro di cavallo si apre verso il centro della mappa: nel modello è quello della prima tana.
		var way: Vector2 = _s.config.lairs[0].direction_to(_s.config.middle)
		stand.node.rotation.y = -way.angle_to(_s.config.lair.direction_to(_s.config.middle))
	elif thing.look == ZonesMapThing.Look.PLACE and not is_free:
		_garrison(thing.index, stand.node, data.radii[which])


# Chi ci sta: il guardiano in fondo, e attorno tante figure quanti sono i nemici.
func _garrison(k: int, node: Node3D, radius: float) -> void:
	var place: StrongholdData = _s.config.strongholds[k]
	if place.guardian != null and place.guardian.monster != null:
		var chief: MeshInstance3D = _foe(place.guardian.monster, mini(2, place.guardian.monster.stages.size() - 1), CONFIG.guardian_tall, node)
		chief.position = Vector3(0.0, 0.0, radius * 0.12)
	if _s.away.has(k):
		return
	var kinds: Array[MonsterData] = _folk_of(place.element)
	var count: int = clampi(ceili(_s.armies[k] / CONFIG.enemies_each), 1 if _s.armies[k] > 0 else 0, CONFIG.enemies_most)
	for n: int in count:
		var turn: float = (n + 0.35 + k * 0.21) * TAU / count
		var foe: MeshInstance3D = _foe(kinds[n % kinds.size()], n % 3 / 2, CONFIG.enemy_tall, node)
		foe.position = Vector3(cos(turn), 0.0, sin(turn)) * radius * (0.8 if n % 2 == 0 else 0.6)


## Le creature di quell'elemento: sono loro l'esercito.
func _folk_of(element: TypeData) -> Array[MonsterData]:
	var folk: Array[MonsterData] = ROSTER.monsters.filter(func(monster: MonsterData) -> bool: return monster.primary_type == element)
	return folk if not folk.is_empty() else ROSTER.monsters


# Chi sta su quale cartoncino. L'ordine conta: luoghi, gettoni e figure devono esserci già.
func _seat_riders() -> void:
	for child: Node in _loose.get_children():
		var node: MeshInstance3D = child as MeshInstance3D
		if node == null or node.position == Vector3.ZERO:
			continue
		for thing: ZonesMapThing in _stands:
			var stand: Stand = _stands[thing]
			if Vector2(node.position.x, node.position.z).distance_to(Vector2(stand.base.x, stand.base.z)) < stand_size(thing, _s).x:
				var rider: Rider = Rider.new()
				rider.node = node
				rider.stand = stand
				rider.local = node.position - stand.base
				_riders.append(rider)


# --- Figure ritagliate ---------------------------------------------------------------------------------

func _foe(monster: MonsterData, stage: int, tall: float, parent: Node3D) -> MeshInstance3D:
	var picture: Texture2D = monster.stages[stage].sprite
	var foe: MeshInstance3D = _cut(picture, tall, parent)
	var material: ShaderMaterial = foe.material_override
	if material.get_shader_parameter(&"corrupted") == null:
		var eyes: PackedVector4Array = PackedVector4Array()
		for eye: Vector3 in EYES.eyes_for(picture):
			if eyes.size() < 4:
				eyes.append(Vector4(eye.x, eye.y, eye.z, 0.0))
		material.set_shader_parameter(&"corrupted", 1.0)
		material.set_shader_parameter(&"paper", Color(0.36, 0.25, 0.38))
		material.set_shader_parameter(&"eye_count", eyes.size())
		eyes.resize(4)
		material.set_shader_parameter(&"eyes", eyes)
	return foe


# Un disegno in piedi, alto così; i piedi sono l'origine.
func _cut(picture: Texture2D, tall: float, parent: Node3D) -> MeshInstance3D:
	if not _cutouts.has(picture):
		_cutouts[picture] = _cutout_material(picture)
	return _upright(_cutouts[picture], Vector2(tall * picture.get_width() / picture.get_height(), tall), parent)


func _upright(material: ShaderMaterial, size: Vector2, parent: Node3D, foot: float = 0.04) -> MeshInstance3D:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size * (1.0 + 2.0 * SPARE_EDGE)
	quad.center_offset = Vector3(0.0, size.y * (0.5 - foot), 0.0)
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = quad
	view.material_override = material
	view.rotation_degrees.x = -CONFIG.lean
	parent.add_child(view)
	return view


func _cutout_material(picture: Texture2D) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = CUTOUT_SHADER
	material.set_shader_parameter(&"art", picture)
	_living.append(material)
	return material


func _stand_tamer() -> void:
	if tamer_picture == null:
		return
	var at: Vector2 = data.kept(_s.tamer)
	var foot: Vector3 = data.ground(at)
	foot.y = maxf(foot.y, floor_at(at, _s)) + 0.01
	var me: MeshInstance3D = _cut(tamer_picture, CONFIG.tamer_tall, _loose)
	me.position = foot
	var material: ShaderMaterial = me.material_override
	material.set_shader_parameter(&"paper", OCHRE.darkened(0.15))
	material.set_shader_parameter(&"edge", 0.018)
	material.set_shader_parameter(&"shade", 1.5)
	# Da che parte guarda.
	var arrow: MeshInstance3D = _put(_loose, "look", _paper())
	arrow.position = foot + Vector3.UP * 0.02
	arrow.rotation.y = -Vector2.UP.angle_to(_s.way)


# --- Gettoni ------------------------------------------------------------------------------------------

func _stand_token(thing: ZonesMapThing) -> void:
	var paper: Color = BONE
	var sign: Callable
	match thing.look:
		ZonesMapThing.Look.ERRAND:
			var errand: ZonesErrandData = _s.config.errands[thing.index]
			sign = _draw_errand.bind(errand)
			if errand.is_double:
				paper = BONE.lerp(_s.config.quarter.color, 0.45)
		ZonesMapThing.Look.ALTAR:
			sign = _draw_altar
			paper = ZonesAltars.COLOR.lerp(BONE, 0.4)
		_:
			sign = _draw_event.bind(_s.event.event)
			paper = _s.event.event.color.lerp(BONE, 0.25)
	var token: MeshInstance3D = _token(sign, paper, token_size(thing))
	token.position = _spot_of(thing)
	_tokens[thing] = token


# Le attività finite: il gettone resta, spento e steso.
func _lay_done() -> void:
	for k: int in mini(_s.errand_spots.size(), _s.errands_done.size()):
		if _s.errands_done[k] == 1:
			var token: MeshInstance3D = _token(_draw_errand.bind(_s.config.errands[k]), BONE.darkened(0.45), CONFIG.token_size * 0.8)
			token.position = data.ground(_s.errand_spots[k], 0.03) + Vector3(0.0, 0.0, CONFIG.token_size * 0.4)
			token.rotation_degrees.x = -84.0


func _token(sign: Callable, paper: Color, size: float) -> MeshInstance3D:
	var cell: int = _cells.size()
	_cells.append(func(middle: Vector2) -> void:
		_signs.draw_circle(middle + Vector2(0.0, CELL * 0.4), CELL * PIN, paper.darkened(0.3), true, -1.0, true)
		_signs.draw_circle(middle, CELL * 0.40, paper.darkened(0.35), true, -1.0, true)
		_signs.draw_circle(middle, CELL * 0.365, paper, true, -1.0, true)
		sign.call(middle))
	var material: ShaderMaterial = _cutout_material(_sheet.get_texture())
	material.set_shader_parameter(&"cell", Vector4(cell % CELLS, cell / CELLS, 1.0, 1.0) / CELLS)
	material.set_shader_parameter(&"edge", 0.0)
	material.set_shader_parameter(&"paper", OCHRE)
	material.set_shader_parameter(&"shade", 0.85)
	return _upright(material, Vector2.ONE * size, _loose, 0.02)


func _corner_of(cell: int) -> Vector2:
	return Vector2(cell % CELLS, cell / CELLS) * CELL


func _draw_errand(middle: Vector2, errand: ZonesErrandData) -> void:
	errand.draw_symbol_in(INK, _signs, middle - Vector2(0.0, CELL * 0.05 if errand.is_double else 0.0), CELL * 0.4)
	if errand.is_double:
		_signs.draw_string(ElectricUi.small_font(), middle + Vector2(-CELL * 0.13, CELL * 0.33), "x2", HORIZONTAL_ALIGNMENT_LEFT, -1.0, CELL / 4, INK)


func _draw_event(middle: Vector2, event: ZonesEventData) -> void:
	event.draw_symbol(_signs, middle, CELL * 0.46)


# La pietra spaccata, e la luce sopra.
func _draw_altar(middle: Vector2) -> void:
	for part: PackedVector2Array in [
			PackedVector2Array([Vector2(-0.8, 0.8), Vector2(-0.66, -0.05), Vector2(0.02, -0.05), Vector2(0.24, 0.8)]),
			PackedVector2Array([Vector2(0.46, 0.8), Vector2(0.24, 0.05), Vector2(0.7, 0.05), Vector2(0.86, 0.8)]),
			PackedVector2Array([Vector2(0.0, -1.0), Vector2(0.3, -0.62), Vector2(0.0, -0.24), Vector2(-0.3, -0.62)])]:
		var shape: PackedVector2Array = PackedVector2Array()
		for corner: Vector2 in part:
			shape.append(middle + corner * CELL * 0.24)
		_signs.draw_colored_polygon(shape, INK)


# --- Chi marcia -----------------------------------------------------------------------------------------

func _march() -> void:
	for k: int in _s.marcher_centers.size():
		var at: Vector2 = data.kept(_s.marcher_centers[k])
		var count: int = 1 if _s.marcher_kinds[k] == ZonesWar.Kind.PATROL else clampi(ceili(_s.marcher_sizes[k] / MARCH_EACH), 2, MARCH_MOST)
		for n: int in count:
			var foe: MeshInstance3D = _foe(ROSTER.monsters[(k * 3 + n) % ROSTER.monsters.size()], 0, CONFIG.enemy_tall * (0.8 if count == 1 else 0.95), _loose)
			var spread: Vector2 = Vector2.from_angle(n * 2.4) * 5.0 * sqrt(n)
			foe.position = data.ground(at + spread)
			foe.position.y = maxf(foe.position.y, floor_at(at + spread, _s))


# --- Fili e strade ----------------------------------------------------------------------------------------

func _lay_spur() -> void:
	for k: int in _s.config.lairs.size():
		if _s.config.lairs[k].distance_to(_s.config.lair) < 1.0 and _parts.has("spur_%d" % k):
			_put(_loose, "spur_%d" % k, _paper())
		# Il bosco dove potrebbe esserci una tana, e stanotte non c'è.
		elif _s.config.lairs[k].distance_to(_s.config.lair) >= 1.0 and _parts.has("grove_%d" % k):
			_put(_loose, "grove_%d" % k, _paper())


# Le strade libere: una striscia di stoffa cucita sul sentiero.
func _lay_roads() -> void:
	for k: int in mini(_s.config.paths.size(), data.roads.size()):
		if _s.free_roads.has(_s.config.paths[k]):
			_loose.add_child(_ribbon(_on_page(data.roads[k], 0.03), 0.024, [OCHRE, OCHRE, OCHRE_DARK], 0.0))


# La strada di chi cammina (creatura rara, Colosso): tratteggiata, con la punta dove arriva.
func _lay_way() -> void:
	var color: Color = _s.event.event.color
	var way: Vector2 = _s.event.from.direction_to(_s.event.to)
	_loose.add_child(_ribbon(_on_page(_line(_s.event.from, _s.event.to - way * 8.0), 0.05), 0.016, [color], 0.5))
	var tip: PackedVector3Array = PackedVector3Array()
	for corner: Vector2 in [way * 4.0, way * -10.0 + way.orthogonal() * 7.0, way * -10.0 - way.orthogonal() * 7.0]:
		tip.append(data.ground(_s.event.to + corner, 0.06))
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_flat(tool, tip[0], tip[1], tip[2], color)
	_loose.add_child(_view(tool.commit(), _paper()))


func _hang_storm() -> void:
	var road: Vector4 = _s.config.storm_path
	_loose.add_child(_ribbon(_on_page(_line(Vector2(road.x, road.y), Vector2(road.z, road.w)), 0.03), 0.010, [STORM], 0.5))
	var around: PackedVector2Array = PackedVector2Array()
	for n: int in 65:
		around.append(data.kept_in_sky(_s.storm_at + Vector2.from_angle(TAU * n / 64.0) * _s.storm_radius))
	_loose.add_child(_ribbon(_on_page(around, 0.035), 0.014, [STORM], 0.4))
	_cloud = Node3D.new()
	_loose.add_child(_cloud)
	_cloud.position = cloud_spot(_s.storm_at, _s)
	var size: float = cloud_size(_s)
	var puffs: MeshInstance3D = _put(_cloud, "cloud", _paper())
	puffs.scale = Vector3.ONE * size
	puffs.rotation_degrees.x = -CONFIG.lean
	for x: float in [-0.5, 0.1, 0.6]:
		var bolt: MeshInstance3D = _put(_cloud, "bolt", _paper())
		bolt.position = Vector3(x * size, -0.05, 0.06)
		bolt.rotation_degrees.x = -CONFIG.lean


func _line(from: Vector2, to: Vector2) -> PackedVector2Array:
	var line: PackedVector2Array = PackedVector2Array()
	var steps: int = maxi(ceili(from.distance_to(to) / 4.0), 2)
	for n: int in steps + 1:
		line.append(data.kept_in_sky(from.lerp(to, n / float(steps))))
	return line


func _on_page(line: PackedVector2Array, lift: float) -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	for at: Vector2 in line:
		out.append(data.ground(at, lift))
	return out


# Una striscia stesa: i colori si danno il cambio lungo la strada; gap = quanta parte è vuota (0 = piena).
func _ribbon(line: PackedVector3Array, half: float, colors: Array[Color], gap: float) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far: float = 0.0
	for n: int in line.size() - 1:
		var a: Vector3 = line[n]
		var b: Vector3 = line[n + 1]
		var length: float = a.distance_to(b)
		if length < 0.0001:
			continue
		far += length
		if gap > 0.0 and fposmod(far, 0.09) < 0.09 * gap:
			continue
		var before: Vector3 = _aside(line[maxi(n - 1, 0)], b) * half
		var after: Vector3 = _aside(a, line[mini(n + 2, line.size() - 1)]) * half
		var color: Color = colors[n % colors.size()]
		_flat(tool, a - before, b - after, b + after, color)
		_flat(tool, a - before, b + after, a + before, color)
	return _view(tool.commit(), _paper())


func _aside(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(a.z - b.z, 0.0, b.x - a.x).normalized()


func _flat(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	for corner: Vector3 in [a, b, c]:
		tool.set_color(color)
		tool.set_uv(Vector2(0.18, 1.0))
		tool.set_normal(Vector3.UP)
		tool.add_vertex(corner)


# --- Il quarto che cambia -------------------------------------------------------------------------------

# Ginestra, fuoco, acqua o rovi, sparsi su quel pezzo di pagina: si semina una volta per partita.
func _grow_quarter() -> void:
	var quarter: ZonesQuarterData = _s.config.quarter
	if quarter == null:
		return
	if _quarter_of != quarter or _quarter == null:
		if _quarter != null:
			_quarter.queue_free()
		_quarter = _seed(quarter)
		_quarter_of = quarter
		_root.add_child(_quarter)


func _seed(quarter: ZonesQuarterData) -> MultiMeshInstance3D:
	var chance: RandomNumberGenerator = RandomNumberGenerator.new()
	chance.seed = 41
	var patches: FastNoiseLite = FastNoiseLite.new()
	patches.frequency = 0.02
	var poses: Array[Transform3D] = []
	_quarter_spots.clear()
	var size: float = CONFIG.quarter_sizes[quarter.kind]
	for at: Vector2 in data.spots:
		if poses.size() >= CONFIG.quarter_counts[quarter.kind]:
			break
		# A macchie, e col bordo che non è una riga.
		if patches.get_noise_2dv(at) < -0.12 or quarter.depth(at) < 6.0 + 60.0 * maxf(patches.get_noise_2dv(at + Vector2.ONE * 500.0), 0.0) or not _is_open(at):
			continue
		var turned: Basis = Basis(Vector3.UP, chance.randf() * TAU if quarter.kind == ZonesQuarterData.Kind.BLOOM else chance.randf_range(-0.5, 0.5))
		_quarter_spots.append(at)
		poses.append(Transform3D(turned.scaled(Vector3.ONE * size * chance.randf_range(0.7, 1.35)), data.ground(at, 0.004)))
	return _scatter(PROPS[quarter.kind], poses, false)


# Fuori dalla tana e dal suo sentiero: gli altri posti li ha già scartati il forno.
func _is_open(at: Vector2) -> bool:
	if at.distance_to(_s.config.lair) < data.lair_radius() * data.unit + 7.0:
		return false
	for k: int in data.roads.size():
		if data.spurs[k] >= 0 and _s.config.lairs[data.spurs[k]].distance_to(_s.config.lair) < 1.0:
			for along: Vector2 in data.roads[k]:
				if at.distance_to(along) < 7.5:
					return false
	return true


func _scatter(part: String, poses: Array[Transform3D], is_loose: bool = true) -> MultiMeshInstance3D:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _parts[part]
	many.instance_count = poses.size()
	for k: int in poses.size():
		many.set_instance_transform(k, poses[k])
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.multimesh = many
	view.material_override = _paper()
	if is_loose:
		_loose.add_child(view)
	return view


# --- Attrezzi ---------------------------------------------------------------------------------------------

# L'anello di stoffa va sotto a ciò che si guarda.
func _follow_ring() -> void:
	if _looked == null:
		return
	_ring.visible = _raised >= 1.0 and (_stands.has(_looked) or _looked.look == ZonesMapThing.Look.MARCH)
	if _stands.has(_looked):
		var stand: Stand = _stands[_looked]
		_ring.position = stand.base + Vector3.UP * 0.002
		_ring.scale = Vector3.ONE * stand_size(_looked, _s).x * lerpf(1.0, CONFIG.looked_size * 1.03, stand.up)
	else:
		_ring.position = _spot_of(_looked) + Vector3.UP * 0.025
		_ring.scale = Vector3.ONE * 0.15


func _put(parent: Node3D, part: String, material: ShaderMaterial) -> MeshInstance3D:
	var view: MeshInstance3D = _view(_parts[part], material)
	parent.add_child(view)
	return view


func _view(mesh: Mesh, material: ShaderMaterial) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	return view


func _paper(tint: Color = Color(1.0, 1.0, 1.0, 0.0)) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = PAPER_SHADER
	material.set_shader_parameter(&"tint", tint)
	return material
