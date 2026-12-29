class_name FigureSilhouetteTest
extends Node3D
## Controlli della sagoma di chi è coperto dalla mappa (FigureSilhouette), sul canyon vero:
## scenes/tests/test_figure_silhouette.tscn. Le figure sono fatte come nel gioco: lo
## Sprite3D di scenes/monster.tscn senza un materiale suo, la capsula illuminata di
## scenes/tamer.tscn. Le figure davanti sono Sprite3D opachi: scartano i pixel vuoti, scrivono
## la profondità e non toccano lo stencil, come shaders/enemy_disc.gdshader. Che la sagoma stia
## solo sulla mappa lo dice il segno che la mappa lascia (shaders/map_terrain.gdshader).
## Ogni caso si giudica su due foto, con la sagoma accesa e spenta, dalla vista classica e
## da vicino (la carica della raffica). Vuole uno schermo: senza, restano i controlli dei
## dati. Opzioni: --quit-at-end, --shots=<cartella>, --only=alte (solo le figure alte
## davanti a una roccia), --only=giro (una misura, non un controllo: circa 7 minuti).

## Quanti pixel deve avere una sagoma, o due figure una sull'altra, perché la prova dica qualcosa.
const LEAST: int = 200
## Dove la figura è coperta, quanti pixel possono restare senza sagoma, in quota di tutta la
## figura: chi copre è più vicino del margine (silhouette_margin).
const MAX_BARE_SHARE: float = 0.01
## Fra la figura che si vede e la sua sagoma, quanti pixel di pietra in colonna al massimo.
const MAX_GAP: int = 1
## Fuori dalla parte coperta non deve cambiare nemmeno un pixel.
const MAX_ASTRAY: int = 0
## "Mezzo coperto": almeno questa quota si vede, e almeno altrettanta è coperta.
const HALF_SHARE: float = 0.25
## Le quote lette dallo shader e quelle di MapShape, tetto e terreno: lo scarto massimo (unità).
const ROOF_NEAR: float = 0.002
## Il punto rifatto dalla profondità: lo scarto sul terreno (un pixel guardato di sbieco) e
## in cima a una roccia, dove la tabella è più larga e più alta della pietra (unità).
const POINT_NEAR: float = 0.05
const TOP_NEAR: float = 0.25
const ROOF_POINTS: int = 256
## Di quanto ciò che si vede può stare sopra il tetto della tabella ed essere ancora la mappa
## (unità): lo scarto fra la tabella, letta a tratti, e i triangoli disegnati.
const MAP_SLACK: float = 0.06
## Una parete è un ostacolo di roccia lungo almeno così; gli altri sono massi.
const WALL_LEAST: float = 6.0
## Uno davanti all'altro, come si vede sullo schermo (x = a destra, y = verso la camera).
const ENEMY_BEFORE: Vector2 = Vector2(0.2, 1.0)
const OTHER_BESIDE: Vector2 = Vector2(0.35, -0.3)
## Di quanto i piedi stanno sotto il terreno, nella prova del pendio (unità): meno del margine
## anche dalla vista più bassa.
const SUNK: float = 0.2
## Il pendio dove i piedi affondano: si cerca il più ripido verso la camera, un punto ogni
## tanto e in otto versi, senza rocce per un po' in quella direzione (unità).
const SLOPE_EVERY: float = 3.0
const SLOPE_CLEAR: float = 6.0
## Il luccichio di prova: a che punto fra il mostro e la camera sta (davanti alla pietra), e
## quanto è largo, in quota della distanza dalla camera.
const SHINE_AT: float = 0.8
const SHINE_WIDTH: float = 0.03
const RAY_STEPS: int = 64
## Di quanto ci si sposta di fianco a un masso per spuntare a metà, e quante volte al massimo.
const SIDE_STEP: float = 0.2
const SIDE_STEPS: int = 20
## Quante prove con una figura alta davanti alla roccia, in quante almeno deve coprire la
## sagoma, e quanti punti del mostro si guardano per scegliere i posti (in larghezza, in alto).
const TALL_PLACES: int = 6
const TALL_LEAST: int = 3
const TALL_APART: float = 0.4
const BODY_POINTS: Vector2i = Vector2i(7, 9)
const ORBIT_STEP: int = 3
const FRONT_STEPS: int = 6
## Come la sagoma chiede il segno della mappa: tolta questa riga le resta solo la profondità.
const MARK_LINE: String = "stencil_mode read, write, compare_less, 1;"
const REGION_ROOM: int = 40
const MASK_COLOR: Color = Color(1.0, 0.0, 1.0)

@export var map: MapData
@export var camera_config: CameraConfig
@export var monster_scene: PackedScene
@export var tamer_scene: PackedScene
@export var monster_lines: Array[MonsterData] = []
@export var enemy: EnemyData
## Un nemico alto: davanti a una roccia ne spunta sopra.
@export var elite: EnemyData
## Un compagno all'ultimo stadio, dal disegno largo in alto: anche lui spunta sopra una roccia.
@export var mate: MonsterData
@export var mask_shader: Shader

var _checks: int = 0
var _failures: int = 0
var _shots: String = ""
var _only: String = ""
var _monsters: Array[Node3D] = []
var _tamer: Node3D
var _enemy: Node3D
var _elite: Node3D
# Un compagno all'ultimo stadio, qui senza sagoma sua.
var _mate: Node3D
# Per ogni figura: il corpo che si disegna, il suo disegno (null = la capsula) e la sagoma.
var _bodies: Dictionary[Node3D, GeometryInstance3D] = {}
var _textures: Dictionary[Node3D, Texture2D] = {}
var _materials: Dictionary[Node3D, ShaderMaterial] = {}
# Da dove si guarda adesso.
var _tilt: float = 0.0
var _turn: float = 0.0
# La stessa sagoma che non chiede il segno della mappa, solo la profondità.
var _depth_only := Shader.new()

@onready var _map_view: MapTerrain = %Map
@onready var _camera: Camera3D = %Camera


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
		elif argument.begins_with("--only="):
			_only = argument.trim_prefix("--only=")
	_check_data()
	if DisplayServer.get_name() == "headless":
		print("Senza schermo: le foto non si guardano (rilancia con xvfb-run).")
	else:
		_map_view.on_sim_speed_changed(0.0)  # l'acqua e il vento fermi: le foto si confrontano
		_build()
		await _check_table("il tetto", map.shape.roof_image, Vector2(map.shape.roof_min, map.shape.roof_max), map.shape.roof_at)
		await _check_table("il terreno", map.shape.height_image, Vector2(map.shape.height_min, map.shape.height_max), map.shape.height_at)
		await _check_drawn()
		if _only.is_empty():
			await _check_view("classica", camera_config.tilt_degrees, camera_config.distance)
			await _check_view("da vicino", camera_config.windup_tilt_degrees, camera_config.windup_distance)
		if _only == "giro":
			await _measure_orbit()
			get_tree().quit()
			return
		await _check_tall("Focus", camera_config.focus_tilt_degrees, camera_config.focus_distance, _elite)
		await _check_tall("da vicino", camera_config.windup_tilt_degrees, camera_config.windup_distance, _elite)
		await _check_tall("da vicino", camera_config.windup_tilt_degrees, camera_config.windup_distance, _mate)
	if _failures == 0:
		print("Sagome delle figure: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Sagome delle figure: %d controlli, %d falliti." % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------------------
# I dati


func _check_data() -> void:
	var bare: MapShape = map.shape.duplicate() as MapShape
	bare.height_image = null
	_check("senza forma, senza terreno o senza aspetto non c'è sagoma",
			FigureSilhouette.make(null, map.look) == null and FigureSilhouette.make(bare, map.look) == null
			and FigureSilhouette.make(map.shape, null) == null)
	var material: ShaderMaterial = FigureSilhouette.make(map.shape, map.look)
	_check("col canyon la sagoma c'è", material != null)
	var body := Sprite3D.new()
	FigureSilhouette.dress(body, material, null)
	var worn: bool = material != null and body.material_overlay == material and body.material_override == null
	FigureSilhouette.dress(body, null, null)
	FigureSilhouette.teach_view(null, false)
	_check("la sagoma è una seconda passata, e si può togliere", worn and body.material_overlay == null)
	body.free()


# Una tabella di quote letta con le funzioni dello shader delle sagome: ogni pixel di una striscia
# è un punto della mappa, e il suo colore è la quota letta lì, in due byte. `limits`: fra quali
# quote va la tabella; `wanted`: la stessa domanda fatta a MapShape.
func _check_table(what: String, table: Texture2D, limits: Vector2, wanted: Callable) -> void:
	var shape: MapShape = map.shape
	var probe := ShaderMaterial.new()
	probe.shader = Shader.new()
	probe.shader.code = """shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/map_cover.gdshaderinc"
uniform vec2 spots[%d];
void fragment() {
	float share = (bare_ground_at(spots[int(FRAGCOORD.x)]) - ground_range.x) / (ground_range.y - ground_range.x);
	float whole = floor(share * 65535.0 + 0.5);
	COLOR = vec4(floor(whole / 256.0) / 255.0, mod(whole, 256.0) / 255.0, 0.0, 1.0);
}""" % ROOF_POINTS
	probe.set_shader_parameter(&"ground_map", table)
	probe.set_shader_parameter(&"ground_range", limits)
	probe.set_shader_parameter(&"table_origin", shape.rect.position)
	probe.set_shader_parameter(&"table_cell", shape.cell)
	# Metà sui punti del forno (sulle rocce), metà sparsi, anche oltre il bordo della mappa.
	var spots := PackedVector2Array()
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for i: int in ROOF_POINTS:
		if i % 2 == 0 and i / 2 < shape.roof_probe_points.size():
			spots.append(shape.roof_probe_points[i / 2])
		else:
			var wide: Rect2 = shape.rect.grow(10.0)
			spots.append(wide.position + wide.size * Vector2(random.randf(), random.randf()))
	probe.set_shader_parameter(&"spots", spots)
	var screen := SubViewport.new()
	screen.size = Vector2i(ROOF_POINTS, 2)
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var strip := ColorRect.new()
	strip.size = Vector2(screen.size)
	strip.material = probe
	screen.add_child(strip)
	add_child(screen)
	var image: Image = await MapViewMeasure.grab(screen)
	screen.queue_free()
	var worst: float = 0.0
	for i: int in ROOF_POINTS:
		var seen: Color = image.get_pixel(i, 0)
		var read: float = lerpf(limits.x, limits.y, (seen.r8 * 256 + seen.g8) / 65535.0)
		worst = maxf(worst, absf(read - (wanted.call(spots[i]) as float)))
	_check("lo shader legge %s come MapShape (%d punti, scarto massimo %.4f, al massimo %.4f)" % [
			what, ROOF_POINTS, worst, ROOF_NEAR], worst <= ROOF_NEAR)


# Il punto del mondo già disegnato in un pixel, rifatto dalla profondità, contro quello che dice la
# mappa: sul terreno aperto e in cima alle rocce, dalle tre viste. In più, nessun pixel della mappa
# sola deve stare sopra il tetto della tabella: è da lì che i controlli e la camera la conoscono.
func _check_drawn() -> void:
	var probe := ShaderMaterial.new()
	probe.shader = Shader.new()
	probe.shader.code = """shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_test_disabled, depth_draw_never;
#include "res://shaders/map_cover.gdshaderinc"
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D roof_map : filter_nearest, repeat_disable;
uniform vec2 roof_range;
uniform float map_slack;
uniform int axis;
float roof_at(vec2 p) {
	return mix(roof_range.x, roof_range.y, table_at(roof_map, p));
}
// In gl_compatibility la profondità della scena va da 0 a 1 e quella delle matrici da -1 a 1.
vec3 drawn_at(float depth, vec2 uv, mat4 inv_projection, mat4 inv_view) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, depth);
#endif
	vec4 seen = inv_projection * vec4(ndc, 1.0);
	return (inv_view * vec4(seen.xyz / seen.w, 1.0)).xyz;
}
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}
void fragment() {
	vec3 at = drawn_at(textureLod(depth_map, SCREEN_UV, 0.0).r, SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	float value = axis < 3 ? at[axis] : (axis == 3 ? (at.y - roof_at(at.xz)) * 50.0 : (at.y <= roof_at(at.xz) + map_slack ? 1.0 : 0.0));
	float whole = floor((clamp(value, -100.0, 100.0) + 100.0) / 200.0 * 65535.0 + 0.5);
	ALBEDO = vec3(floor(whole / 256.0), mod(whole, 256.0), 0.0) / 255.0;
}"""
	probe.set_shader_parameter(&"roof_map", map.shape.roof_image)
	probe.set_shader_parameter(&"roof_range", Vector2(map.shape.roof_min, map.shape.roof_max))
	probe.set_shader_parameter(&"table_origin", map.shape.rect.position)
	probe.set_shader_parameter(&"table_cell", map.shape.cell)
	probe.set_shader_parameter(&"map_slack", MAP_SLACK)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	quad.material = probe
	var glass := MeshInstance3D.new()
	glass.mesh = quad
	glass.extra_cull_margin = 10000.0
	add_child(glass)
	_show_only([])
	var props: Node3D = _map_view.get_node("Props") as Node3D
	props.visible = false
	var top: Vector2 = _level_top()
	var ground_far: float = 0.0  # il punto rifatto contro quello vero, sul terreno
	var ground_high: float = 0.0  # e la sola quota, contro height_at
	var top_far: float = 0.0  # la quota sulle rocce contro roof_at
	var grounds: int = 0
	var tops: int = 0
	var excess: float = -INF
	var strange: int = 0
	for view: Array in [[camera_config.tilt_degrees, camera_config.distance],
			[camera_config.focus_tilt_degrees, camera_config.focus_distance],
			[camera_config.windup_tilt_degrees, camera_config.windup_distance]]:
		for center: Vector2 in [map.shape.start, top]:
			_look(center, view[0], view[1], 0.0)
			var maps: Array[Image] = []
			for axis: int in 5:
				probe.set_shader_parameter(&"axis", axis)
				maps.append(await _grab())
			for row: int in range(-4, 5):
				for column: int in range(-4, 5):
					var p: Vector2 = center + Vector2(column, row) * (0.4 if center != top else 0.1)
					var on_rock: bool = map.shape.roof_at(p) - map.shape.height_at(p) > 1.0
					var on_ground: bool = _is_flat(p)
					var at := Vector3(p.x, map.shape.roof_at(p), p.y)
					var pixel := Vector2i(_camera.unproject_position(at))
					if not (on_rock or on_ground) or not Rect2i(Vector2i.ZERO, maps[0].get_size()).has_point(pixel):
						continue
					var rebuilt := Vector3(_read(maps[0], pixel), _read(maps[1], pixel), _read(maps[2], pixel))
					if on_ground and center == map.shape.start:
						grounds += 1
						ground_far = maxf(ground_far, rebuilt.distance_to(at))
						ground_high = maxf(ground_high, absf(rebuilt.y - map.shape.height_at(Vector2(rebuilt.x, rebuilt.z))))
					elif on_rock and _is_level(p):
						tops += 1
						top_far = maxf(top_far, absf(rebuilt.y - map.shape.roof_at(Vector2(rebuilt.x, rebuilt.z))))
			for y: int in range(0, maps[3].get_height(), 2):
				for x: int in range(0, maps[3].get_width(), 2):
					excess = maxf(excess, _read(maps[3], Vector2i(x, y)) / 50.0)
					strange += int(_read(maps[4], Vector2i(x, y)) < 0.5)
	_check("la profondità ridà il punto disegnato: %d punti di terreno, scarto massimo %.3f (al massimo %.2f), quota contro height_at %.3f; %d in cima al masso, quota contro roof_at %.3f (al massimo %.2f)" % [
			grounds, ground_far, POINT_NEAR, ground_high, tops, top_far, TOP_NEAR],
			grounds >= 100 and tops >= 10 and ground_far <= POINT_NEAR and ground_high <= POINT_NEAR and top_far <= TOP_NEAR)
	_check("la mappa da sola non sta mai sopra il tetto: %d pixel no; il punto più alto sopra il tetto della tabella %.3f (tolleranza %.3f)" % [
			strange, excess, MAP_SLACK], strange == 0)
	_show_only([])
	props.visible = true
	glass.free()


# Terreno senza rocce entro una cella.
func _is_flat(p: Vector2) -> bool:
	for side: Vector2 in [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var at: Vector2 = p + side * map.shape.cell
		if map.shape.roof_at(at) - map.shape.height_at(at) > ROOF_NEAR:
			return false
	return true


# Un punto dove il tetto attorno è quasi in piano: la cima di una pietra, non il suo orlo.
func _is_level(p: Vector2) -> bool:
	for side: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		if absf(map.shape.roof_at(p + side * map.shape.cell) - map.shape.roof_at(p)) > 0.15:
			return false
	return true


# Il punto più in piano in cima a una roccia: attorno a lui il tetto cambia meno.
func _level_top() -> Vector2:
	var best := Vector2.ZERO
	var least: float = INF
	for obstacle: MapObstacle in map.shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK:
			continue
		for point: Vector2 in obstacle.points:
			for step: int in 25:
				var p: Vector2 = point + Vector2(step % 5 - 2, step / 5 - 2) * map.shape.cell
				if map.shape.roof_at(p) - map.shape.height_at(p) < 1.0:
					continue
				var change: float = 0.0
				for turn: int in 8:
					change = maxf(change, absf(map.shape.roof_at(p + Vector2.from_angle(turn * TAU / 8.0) * 0.8) - map.shape.roof_at(p)))
				if change < least:
					least = change
					best = p
	return best


# Il numero scritto in un pixel dalla lente di _check_drawn.
static func _read(image: Image, at: Vector2i) -> float:
	var color: Color = image.get_pixelv(at)
	return (color.r8 * 256 + color.g8) / 65535.0 * 200.0 - 100.0


# ---------------------------------------------------------------------------
# I casi, da una vista


func _check_view(view: String, tilt: float, distance: float) -> void:
	var wall: MapObstacle = _rock(true)
	var boulder: MapObstacle = _rock(false)
	var middle: int = wall.points.size() / 2
	var across: Vector2 = (wall.points[middle + 1] - wall.points[middle - 1]).orthogonal().normalized()
	var beyond: Vector2 = across if across.y < 0.0 else -across
	var wall_turn: float = rad_to_deg(atan2(-beyond.x, -beyond.y))
	# Dietro la parete e dietro un masso: solo posti dove il gioco lascia stare, i più coperti.
	var behind_wall: Vector3 = _most_hidden(true, tilt, distance)
	var hidden := Vector2(behind_wall.x, behind_wall.y)
	var hidden_turn: float = behind_wall.z
	var behind_boulder: Vector3 = _most_hidden(false, tilt, distance)
	var start: Vector2 = map.shape.start
	var monster: Node3D = _monsters[0]

	# (a) Dietro la parete: il mostro, poi il domatore.
	_look(hidden, tilt, distance, hidden_turn)
	for figure: Node3D in [monster, _tamer]:
		_stand(figure, hidden)
		var covered: MapChecksSilhouette.Covered = await _covered([figure], "a_parete_%s_%s" % [figure.name, view])
		_check("%s: (a) %s dietro la parete: %s" % [view, figure.name, covered.told()],
				covered.right >= LEAST and _is_clean(covered))
		var lost: int = await _lost([figure])
		_check("%s: (a) %s, il segno della mappa non toglie niente a ciò che lei copre (%d pixel persi)" % [
				view, figure.name, lost], lost == 0)
	# Spenta è come se non ci fosse.
	_show_only([monster])
	_silhouettes(false)
	var off: Image = await _grab()
	_bodies[monster].material_overlay = null
	var without: Image = await _grab()
	_bodies[monster].material_overlay = _materials[monster]
	_check("%s: spenta è come non averla" % view, off.get_data() == without.get_data())

	# (b) In campo aperto.
	_look(start, tilt, distance, 0.0)
	for figure: Node3D in [monster, _tamer]:
		_stand(figure, start)
		var open: MapChecksSilhouette.Covered = await _covered([figure], "b_aperto_%s_%s" % [figure.name, view])
		_check("%s: (b) %s in campo aperto, nessun pixel cambia: %s" % [view, figure.name, open.told()],
				open.whole >= LEAST and open.changed == 0)

	# (c) Un nemico davanti, nessuna roccia.
	_stand(monster, start)
	_stand(_enemy, start + CameraConfig.turn_ground(ENEMY_BEFORE, 0.0))
	var shared: int = await _overlap(monster, _enemy, false)
	var before: MapChecksSilhouette.Covered = await _covered([monster], "c_nemico_%s" % view, [_enemy])
	_check("%s: (c) un nemico davanti al mostro (%d pixel uno sull'altro), nessun pixel cambia: %s" % [
			view, shared, before.told()], shared >= LEAST and before.changed == 0)
	# Lo stesso col nemico davanti e la roccia lì accanto, ma non in mezzo: la parete alle
	# spalle del mostro, poi un masso di fianco.
	var beside: Dictionary[String, Vector3] = {
		"la parete alle spalle": _at(map.shape.nearest_free(wall.points[middle] - beyond * wall.radius, false), wall_turn),
		"un masso di fianco": _at(map.shape.nearest_free(boulder.points[0] + Vector2.LEFT * boulder.radius, false), 0.0),
	}
	for where: String in beside:
		var by: Vector3 = beside[where]
		var spot := Vector2(by.x, by.y)
		_look(spot, tilt, distance, by.z)
		_stand(monster, spot)
		_stand(_enemy, spot + CameraConfig.turn_ground(ENEMY_BEFORE, by.z))
		var meet: int = await _overlap(monster, _enemy, false)
		var near_rock: MapChecksSilhouette.Covered = await _covered([monster], "c_%s_%s" % [where, view], [_enemy])
		_check("%s: (c) un nemico davanti al mostro e %s (%d pixel uno sull'altro), nessun pixel cambia: %s" % [view, where, meet, near_rock.told()],
				meet >= LEAST and near_rock.seen == near_rock.whole and near_rock.changed == 0)

	# (d) Mezzo coperto da un masso: da dove è più coperto, di fianco, finché spunta a metà.
	var half: MapChecksSilhouette.Covered = null
	for step: int in SIDE_STEPS:
		var aside: Vector2 = CameraConfig.turn_ground(Vector2.RIGHT, behind_boulder.z) * step * SIDE_STEP
		var spot: Vector2 = map.shape.nearest_free(Vector2(behind_boulder.x, behind_boulder.y) + aside, false)
		_look(spot, tilt, distance, behind_boulder.z)
		_stand(monster, spot)
		half = await _covered([monster], "d_masso_%s" % view)
		if _is_half(half):
			break
	_check("%s: (d) mostro mezzo coperto da un masso: %s" % [view, half.told()], _is_half(half) and _is_clean(half))
	var bitten: int = await _lost([monster])
	_check("%s: (d) il bordo è quello della pietra (%d pixel persi)" % [view, bitten], bitten == 0)

	# Con qualcosa di pieno davanti a tutta la figura non deve restare sagoma da nessuna parte:
	# lì la mappa non si vede.
	var strip: Vector2 = await _strip(monster)
	_check("%s: (d) oltre la pietra, con un nemico davanti, la sagoma sborda di %.0f pixel (%.2f unità)" % [
			view, strip.x, strip.y], strip.x == 0.0)

	# (e) Due mostri coperti, uno sull'altro.
	_look(hidden, tilt, distance, hidden_turn)
	_stand(monster, hidden)
	_stand(_monsters[1], hidden + CameraConfig.turn_ground(OTHER_BESIDE, hidden_turn))
	var both: int = await _overlap(monster, _monsters[1], true)
	var pair: MapChecksSilhouette.Covered = await _covered(_monsters, "e_due_%s" % view)
	_check("%s: (e) due mostri coperti, %d pixel uno sull'altro, il colore è quello di una sagoma sola: %s" % [
			view, both, pair.told()], both >= LEAST and _is_clean(pair))

	# Coi piedi sotto il terreno, in un pendio che sale verso la camera, senza roccia: solo
	# lui, e con un nemico davanti.
	var steep: Vector3 = _steepest()
	var slope := Vector2(steep.x, steep.y)
	_look(slope, tilt, distance, steep.z)
	_stand(_enemy, slope + CameraConfig.turn_ground(ENEMY_BEFORE, steep.z))
	for figure: Node3D in [monster, _tamer]:
		_stand(figure, slope)
		figure.global_position.y -= SUNK
		for before_it: Array[Node3D] in [[] as Array[Node3D], [_enemy] as Array[Node3D]]:
			var sunk: MapChecksSilhouette.Covered = await _covered([figure],
					"f_pendio_%s_%d_%s" % [figure.name, before_it.size(), view], before_it)
			_check("%s: %s coi piedi sotto il terreno di %.1f in un pendio, nemici davanti %d, nessun pixel cambia: %s" % [
					view, figure.name, SUNK, before_it.size(), sunk.told()], sunk.whole > sunk.seen and sunk.changed == 0)

	# Ciò che brilla davanti alla pietra resta sopra la sagoma.
	_look(hidden, tilt, distance, hidden_turn)
	_stand(monster, hidden)
	await _check_shine(view, monster)

	# Non è un controllo, è una misura: il mostro dietro la parete e un nemico davanti, dalla
	# parte della camera o con un pezzo dentro la pietra.
	_stand(_enemy, hidden + CameraConfig.turn_ground(ENEMY_BEFORE, hidden_turn))
	var both_behind: Vector2i = await _tinted(monster, _enemy, "g_nemico_dietro_%s" % view)
	print("     %s: tutti e due dietro la parete, il nemico davanti al mostro: la sagoma tinge %d dei suoi %d pixel" % [
			view, both_behind.x, both_behind.y])
	var front: Vector2 = _across(hidden, hidden_turn)
	for figure: Node3D in [_enemy, _elite]:
		for step: int in FRONT_STEPS:
			var back: float = step * map.shape.cell
			_stand(figure, front.move_toward(hidden, back))
			var tinted: Vector2i = await _tinted(monster, figure, "g_dentro_%.1f_%d_%s" % [_size_of(figure), step, view])
			print("     %s: figura alta %.1f, %.1f dentro la pietra: %s" % [view, _size_of(figure), back,
					"non si vede, non misurato" if tinted.y == 0 else "la sagoma tinge %d dei suoi %d pixel" % [tinted.x, tinted.y]])
	_show_only([])


# Una figura alta in un posto libero davanti a una roccia, il mostro in un posto libero
# dietro: la sagoma sta sulla pietra, mai sulla figura davanti. In più posti, quelli dove
# la figura davanti copre di più.
func _check_tall(view: String, tilt: float, distance: float, figure: Node3D) -> void:
	var monster: Node3D = _monsters[0]
	var tried: int = 0
	var shared: int = 0
	var tinted: int = 0
	var bare: int = 0
	var stone: int = 0
	for place: Array in _tall_places(tilt, distance, figure):
		_look(place[1], tilt, distance, place[3])
		_stand(monster, place[1])
		_stand(figure, place[2])
		var region: Rect2i = _region([monster])
		var whole: PackedByteArray = await _mask([monster], false, region)
		var seen: PackedByteArray = await _mask([monster], true, region)
		var front: PackedByteArray = await _mask([figure], true, region)
		_show_only([monster, figure])
		_silhouettes(false)
		var plain: PackedByteArray = (await _grab()).get_region(region).get_data()
		_silhouettes(true)
		var image: Image = await _grab()
		_save(image, "i_alta_%.1f_%d_%s" % [_size_of(figure), tried, view])
		var with: PackedByteArray = image.get_region(region).get_data()
		var here := Vector2i.ZERO  # in comune, tinti
		for pixel: int in whole.size():
			if whole[pixel] == 0 or seen[pixel] == 1:
				continue
			var differs: bool = _differs(plain, with, pixel)
			if front[pixel] == 1:
				here += Vector2i(1, int(differs))
			else:
				stone += 1
				bare += int(not differs)
		print("     %s: figura alta %.1f in (%.1f, %.1f), mostro in (%.1f, %.1f), camera girata di %.0f: copre %d pixel della sagoma, tinti %d" % [
				view, _size_of(figure), place[2].x, place[2].y, place[1].x, place[1].y, place[3], here.x, here.y])
		tried += int(here.x >= LEAST)
		shared += here.x
		tinted += here.y
	_check("%s: una figura alta %.1f davanti alla roccia, mostro dietro, in %d posti (almeno %d): la sagoma tinge %d dei %d pixel in cui lei gli sta davanti; sulla pietra ne mancano %d su %d" % [
			view, _size_of(figure), tried, TALL_LEAST, tinted, shared, bare, stone],
			tried >= TALL_LEAST and tinted == 0 and bare <= stone * MAX_BARE_SHARE)
	_show_only([])


# I posti dove `figure`, davanti a una roccia, copre di più la sagoma del mostro dietro:
# [quanto, dietro, davanti, camera girata di]. Tutti posti liberi. Si guarda ogni roccia, un
# punto ogni mezza unità, in sedici versi, con la figura davanti anche spostata di fianco;
# contano i pixel pieni dei due disegni.
func _tall_places(tilt: float, distance: float, figure: Node3D) -> Array[Array]:
	var shape: MapShape = map.shape
	var spots: Array[Vector3] = []  # x, z, metà spessore della roccia
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK:
			continue
		for i: int in obstacle.points.size() - 1:
			var pieces: int = ceili(obstacle.points[i].distance_to(obstacle.points[i + 1]) / shape.cell)
			for piece: int in pieces:
				var on: Vector2 = obstacle.points[i].lerp(obstacle.points[i + 1], float(piece) / pieces)
				spots.append(Vector3(on.x, on.y, obstacle.radius))
	var size: float = _size_of(figure)
	var own: float = _size_of(_monsters[0])
	var drawing: Image = _textures[figure].get_image()
	# I punti pieni del mostro, rispetto ai suoi piedi, coi suoi assi.
	var body := PackedVector2Array()
	for step: int in BODY_POINTS.x * BODY_POINTS.y:
		var at := Vector2((step % BODY_POINTS.x + 0.5) / BODY_POINTS.x - 0.5, (step / BODY_POINTS.x + 0.5) / BODY_POINTS.y)
		if _is_solid(_textures[_monsters[0]].get_image(), at):
			body.append(at * own)
	var found: Array[Array] = []
	for spot: Vector3 in spots:
		for sixteenth: int in 16:
			var turn: float = sixteenth * 22.5
			var on := Vector2(spot.x, spot.y)
			var away: Vector2 = CameraConfig.turn_ground(Vector2.UP, turn) * spot.z
			var behind: Vector2 = shape.nearest_free(on + away, false)
			_look(behind, tilt, distance, turn)
			var eye: Vector3 = _camera.global_position
			if shape.roof_at(Vector2(eye.x, eye.z)) >= eye.y:
				continue
			var to_view: Transform3D = _camera.global_transform.affine_inverse()
			for shift: int in range(-2, 3):
				var aside: Vector2 = CameraConfig.turn_ground(Vector2.RIGHT, turn) * shift * 0.5
				var front: Vector2 = shape.nearest_free(on - away + aside, false)
				if shape.is_free(front.lerp(behind, 0.5), false):
					continue  # la roccia non sta in mezzo
				var feet: Vector3 = to_view * Vector3(front.x, shape.height_at(front), front.y)
				var hits: int = 0
				for point: Vector2 in body:
					var at: Vector3 = (Vector3(behind.x, shape.height_at(behind), behind.y)
							+ _camera.global_basis * Vector3(point.x, point.y, 0.0))
					# Dove la linea verso l'occhio passa per il piano della figura davanti.
					var seen: Vector3 = to_view * at
					var there: Vector3 = (seen * (feet.z / seen.z) - feet) / size
					if feet.z > seen.z and _is_solid(drawing, Vector2(there.x, there.y)) and _over(at, eye) > 0.0:
						hits += 1
				if hits > 0:
					found.append([hits, behind, front, turn])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	# I primi, non due volte lo stesso posto.
	var chosen: Array[Array] = []
	for place: Array in found:
		var is_new: bool = chosen.all(func(other: Array) -> bool:
			return (other[1] as Vector2).distance_to(place[1]) > TALL_APART)
		if is_new and chosen.size() < TALL_PLACES:
			chosen.append(place)
	print("     posti in cui una figura alta %.1f copre la sagoma, su tutte le rocce: %d su %d" % [
			size, found.size(), spots.size() * 16 * 5])
	return chosen


# Vero se il disegno è pieno in un punto: x da -0,5 a 0,5 da sinistra, y da 0 (i piedi) a 1.
static func _is_solid(drawing: Image, at: Vector2) -> bool:
	var pixel: Vector2 = Vector2(at.x * drawing.get_height() + drawing.get_width() * 0.5, (1.0 - at.y) * drawing.get_height())
	return Rect2(Vector2.ZERO, drawing.get_size()).has_point(pixel) and drawing.get_pixelv(Vector2i(pixel)).a >= 0.5


# Una misura (--only=giro): girando la camera attorno a chi sta dietro la parete e il masso
# più alto, quanta sagoma manca rispetto a quella chiesta alla sola profondità.
func _measure_orbit() -> void:
	var monster: Node3D = _monsters[0]
	for view: Array in [["Focus", camera_config.focus_tilt_degrees, camera_config.focus_distance],
			["da vicino", camera_config.windup_tilt_degrees, camera_config.windup_distance]]:
		var looks: int = 0
		var holed: int = 0
		var whole: int = 0
		var lost: int = 0
		var worst := Vector3.ZERO  # persi, su quanti, camera girata di
		for obstacle: MapObstacle in map.shape.obstacles:
			if obstacle != _rock(true) and obstacle != _rock(false):
				continue
			for degrees: int in range(0, 360, ORBIT_STEP):
				var spot: Vector2 = map.shape.nearest_free(obstacle.points[obstacle.points.size() / 2]
						+ CameraConfig.turn_ground(Vector2.UP, snappedf(degrees, 45.0)) * obstacle.radius, false)
				_look(spot, view[1], view[2], degrees)
				_stand(monster, spot)
				if _over(monster.global_position, _camera.global_position) <= 0.0 and _over(monster.global_position + _camera.global_basis.y * 0.5, _camera.global_position) <= 0.0:
					continue
				_show_only([monster])
				var region: Rect2i = _region([monster])
				_silhouettes(false)
				var plain: PackedByteArray = (await _grab()).get_region(region).get_data()
				_silhouettes(true)
				var with: PackedByteArray = (await _grab()).get_region(region).get_data()
				_materials[monster].shader = _depth_only
				var full: PackedByteArray = (await _grab()).get_region(region).get_data()
				_materials[monster].shader = FigureSilhouette.SHADER
				var drawn: int = 0
				var gone: int = 0
				for pixel: int in full.size() / 3:
					if _differs(plain, full, pixel):
						drawn += 1
						gone += int(not _differs(plain, with, pixel))
				looks += 1
				whole += drawn
				lost += gone
				holed += int(gone > drawn * MAX_BARE_SHARE)
				if gone > worst.x:
					worst = Vector3(gone, drawn, degrees)
		print("     GIRO %s: %d sguardi, in %d manca più dell'1%% della sagoma; in tutto %d pixel su %d; il peggiore %s" % [
				view[0], looks, holed, lost, whole, worst])


func _size_of(figure: Node3D) -> float:
	var body: Sprite3D = _bodies[figure] as Sprite3D
	return body.pixel_size * body.texture.get_height()


func _is_clean(covered: MapChecksSilhouette.Covered) -> bool:
	return (covered.astray <= MAX_ASTRAY and covered.off == 0 and covered.gap <= MAX_GAP
			and covered.bare <= covered.whole * MAX_BARE_SHARE)


func _is_half(covered: MapChecksSilhouette.Covered) -> bool:
	return (covered.seen >= covered.whole * HALF_SHARE
			and covered.whole - covered.seen >= covered.whole * HALF_SHARE)


# Un riquadro pieno, trasparente per il motore e con la priorità degli aloni della squadra,
# fra la camera e la parete: con la sagoma dietro non deve cambiare.
func _check_shine(view: String, monster: Node3D) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * monster.global_position.distance_to(_camera.global_position) * SHINE_WIDTH * (1.0 - SHINE_AT)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = MASK_COLOR
	paint.render_priority = 1
	quad.material = paint
	var shine := MeshInstance3D.new()
	shine.mesh = quad
	add_child(shine)
	var body: Vector3 = monster.global_position + _camera.global_basis.y * 0.5
	shine.global_transform = Transform3D(_camera.global_basis,
			body.lerp(_camera.global_position, SHINE_AT))
	_show_only([monster])
	_silhouettes(false)
	var plain_image: Image = await _grab()
	var plain: PackedInt32Array = MapViewMeasure.void_pixels(plain_image)
	_silhouettes(true)
	var with: Image = await _grab()
	_save(with, "h_luccichio_%s" % view)
	# Attorno al riquadro la sagoma dev'esserci, e dietro di lui anche.
	var drawn: int = 0
	var before: PackedByteArray = plain_image.get_data()
	var after: PackedByteArray = with.get_data()
	for pixel: int in before.size() / 3:
		drawn += int(_differs(before, after, pixel))
	shine.visible = false
	var behind: PackedByteArray = (await _grab()).get_data()
	_silhouettes(false)
	var bare: PackedByteArray = (await _grab()).get_data()
	var hidden: int = 0
	for pixel: int in plain:
		hidden += int(_differs(behind, bare, pixel))
	_silhouettes(true)
	_check("%s: ciò che brilla davanti alla pietra resta sopra la sagoma (riquadro di %d pixel, %d con la sagoma dietro; attorno ne cambiano %d)" % [
			view, plain.size(), hidden, drawn],
			hidden >= LEAST and drawn >= LEAST and MapViewMeasure.void_pixels(with) == plain)
	shine.queue_free()


# ---------------------------------------------------------------------------
# Le figure


func _build() -> void:
	assert(MARK_LINE in FigureSilhouette.SHADER.code)
	_depth_only.code = FigureSilhouette.SHADER.code.replace(MARK_LINE, "")
	for data: MonsterData in monster_lines:
		var stage: StageData = data.stages[0]
		var view: Node3D = monster_scene.instantiate()
		for other: String in ["Halo", "Body", "Ring"]:
			(view.get_node(other) as Node3D).visible = false
		var sprite: Sprite3D = view.get_node("Sprite") as Sprite3D
		_draw(sprite, stage.sprite, stage.sprite_size)
		view.name = data.resource_path.get_file().get_basename()
		_add(view, sprite, stage.sprite)
		_monsters.append(view)
	# Il corpo vero del domatore, senza il suo sistema.
	var tamer: Node3D = tamer_scene.instantiate()
	var capsule: MeshInstance3D = tamer.get_node("Body") as MeshInstance3D
	capsule.owner = null
	tamer.remove_child(capsule)
	tamer.free()
	_tamer = Node3D.new()
	_tamer.name = "domatore"
	_tamer.add_child(capsule)
	_add(_tamer, capsule, null)
	_enemy = _plain(enemy.draw_sprite(), enemy.sprite_size)
	_elite = _plain(elite.draw_sprite(), elite.sprite_size)
	var grown: StageData = mate.stages[-1]
	_mate = _plain(grown.sprite, grown.sprite_size)
	_show_only([])


# Una figura opaca senza sagoma. Una per grandezza, mai ridisegnata: il riquadro di uno
# Sprite3D (get_aabb) cambia solo al fotogramma dopo.
func _plain(texture: Texture2D, size: float) -> Node3D:
	var figure := Node3D.new()
	var body := Sprite3D.new()
	body.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.modulate = Color(0.45, 0.3, 0.6)
	_draw(body, texture, size)
	figure.add_child(body)
	add_child(figure)
	_bodies[figure] = body
	_textures[figure] = texture
	return figure


func _draw(sprite: Sprite3D, texture: Texture2D, size: float) -> void:
	sprite.visible = true
	sprite.texture = texture
	sprite.offset = Vector2(0.0, texture.get_height() * 0.5)
	sprite.pixel_size = size / texture.get_height()


func _add(figure: Node3D, body: GeometryInstance3D, texture: Texture2D) -> void:
	add_child(figure)
	_bodies[figure] = body
	_textures[figure] = texture
	_materials[figure] = FigureSilhouette.make(map.shape, map.look)
	FigureSilhouette.dress(body, _materials[figure], texture)


# I piedi in un punto (x, z); gli sprite rivolti alla camera, la capsula dritta.
func _stand(figure: Node3D, spot: Vector2) -> void:
	figure.global_position = Vector3(spot.x, map.shape.height_at(spot), spot.y)
	if _bodies[figure] is Sprite3D:
		figure.global_basis = CameraConfig.sprite_basis(_tilt, _turn)


func _show_only(shown: Array[Node3D]) -> void:
	for figure: Node3D in _bodies:
		figure.visible = figure in shown


func _silhouettes(on: bool) -> void:
	for figure: Node3D in _materials:
		FigureSilhouette.teach_view(_materials[figure], on)


# ---------------------------------------------------------------------------
# La camera e le foto


# La camera del gioco, ferma: guarda i piedi di chi sta in `spot`.
func _look(spot: Vector2, tilt: float, distance: float, turn: float) -> void:
	_tilt = tilt
	_turn = turn
	_camera.fov = camera_config.fov_degrees
	var eye: Vector3 = Basis(Vector3.UP, deg_to_rad(turn)) * CameraConfig.eye_offset_for(tilt, distance)
	_camera.global_transform = Transform3D(CameraConfig.sprite_basis(tilt, turn),
			Vector3(spot.x, map.shape.height_at(spot), spot.y) + eye)


func _grab() -> Image:
	return await MapViewMeasure.grab(get_viewport())


func _save(image: Image, title: String) -> void:
	if not _shots.is_empty():
		image.save_png(_shots.path_join(title.replace(" ", "_") + ".png"))


# Il riquadro dello schermo che contiene le figure, con un po' di spazio attorno.
func _region(figures: Array[Node3D]) -> Rect2i:
	var box := Rect2()
	for figure: Node3D in figures:
		var body: GeometryInstance3D = _bodies[figure]
		var bounds: AABB = body.get_aabb()
		for corner: int in 8:
			var at: Vector2 = _camera.unproject_position(body.global_transform * bounds.get_endpoint(corner))
			box = box.expand(at) if box.has_area() or box.position != Vector2.ZERO else Rect2(at, Vector2.ZERO)
	return Rect2i(box.grow(REGION_ROOM)).intersection(Rect2i(Vector2i.ZERO, get_viewport().size))


# Dove stanno le figure nel riquadro: 1 per pixel. Senza la mappa è tutta la figura, con la
# mappa solo la parte che si vede.
func _mask(figures: Array[Node3D], with_map: bool, region: Rect2i) -> PackedByteArray:
	_show_only(figures)
	_silhouettes(false)
	for figure: Node3D in figures:
		var paint := ShaderMaterial.new()
		paint.shader = mask_shader
		paint.set_shader_parameter(&"sprite", _textures[figure])
		paint.set_shader_parameter(&"flat_color", MASK_COLOR)
		_bodies[figure].set_meta(&"own", _bodies[figure].material_override)
		_bodies[figure].material_override = paint
	_map_view.visible = with_map
	var image: Image = (await _grab()).get_region(region)
	_map_view.visible = true
	for figure: Node3D in figures:
		_bodies[figure].material_override = _bodies[figure].get_meta(&"own")
	var mask := PackedByteArray()
	mask.resize(region.size.x * region.size.y)
	for pixel: int in MapViewMeasure.void_pixels(image):
		mask[pixel] = 1
	return mask


# Quanti pixel hanno in comune due figure; `hidden`: solo dove la mappa le copre tutte e due.
func _overlap(one: Node3D, other: Node3D, hidden: bool) -> int:
	var region: Rect2i = _region([one, other])
	var masks: Array[PackedByteArray] = []
	for figure: Node3D in [one, other]:
		var whole: PackedByteArray = await _mask([figure], false, region)
		if hidden:
			var seen: PackedByteArray = await _mask([figure], true, region)
			for pixel: int in whole.size():
				whole[pixel] = whole[pixel] & (1 - seen[pixel])
		masks.append(whole)
	var count: int = 0
	for pixel: int in masks[0].size():
		count += masks[0][pixel] & masks[1][pixel]
	return count


# Confronta le due foto, con le sagome e senza (vedi MapChecksSilhouette.Covered). `before`
# sono altre figure che si vedono e basta. Un pixel che cambia lontano dalle figure conta
# come fuori posto.
func _covered(figures: Array[Node3D], title: String, before: Array[Node3D] = []) -> MapChecksSilhouette.Covered:
	var region: Rect2i = _region(figures)
	var whole: PackedByteArray = await _mask(figures, false, region)
	var seen: PackedByteArray = await _mask(figures, true, region)
	_show_only(figures + before)
	_silhouettes(false)
	var plain_image: Image = await _grab()
	_silhouettes(true)
	var with_image: Image = await _grab()
	_save(plain_image, title + "_senza")
	_save(with_image, title)
	var plain: PackedByteArray = plain_image.get_region(region).get_data()
	var with: PackedByteArray = with_image.get_region(region).get_data()
	var color: Color = map.look.silhouette_ally
	var tint := Vector3(color.r8, color.g8, color.b8)
	# 0 niente, 1 la figura si vede, 2 sagoma, 3 coperta e senza sagoma.
	var kinds := PackedByteArray()
	kinds.resize(whole.size())
	var result := MapChecksSilhouette.Covered.new()
	for pixel: int in whole.size():
		var at: int = pixel * 3
		var differs: bool = _differs(plain, with, pixel)
		var is_covered: bool = whole[pixel] == 1 and seen[pixel] == 0
		result.whole += whole[pixel]
		result.seen += seen[pixel]
		kinds[pixel] = 1 if seen[pixel] == 1 else (3 if is_covered else 0)
		if not differs:
			continue
		result.changed += 1
		if not is_covered:
			result.astray += 1
			continue
		kinds[pixel] = 2
		if MapChecksSilhouette._is_tinted(plain, with, at, tint, map.look.silhouette_alpha):
			result.right += 1
		else:
			result.off += 1
	result.bare = kinds.count(3)
	result.gap = MapChecksSilhouette._tallest_gap(kinds, region.size.x)
	# Il resto dell'immagine dev'essere identico.
	plain_image.fill_rect(region, Color.BLACK)
	with_image.fill_rect(region, Color.BLACK)
	if plain_image.get_data() != with_image.get_data():
		var far: PackedByteArray = with_image.get_data()
		var other: PackedByteArray = plain_image.get_data()
		for pixel: int in far.size() / 3:
			if _differs(far, other, pixel):
				result.changed += 1
				result.astray += 1
	return result


# Quanti pixel cambiano se alla sagoma si toglie il segno della mappa e resta solo la
# profondità: senza altre figure davanti, dev'essere la stessa immagine.
func _lost(figures: Array[Node3D]) -> int:
	_show_only(figures)
	_silhouettes(true)
	var with_mark: PackedByteArray = (await _grab()).get_data()
	for figure: Node3D in figures:
		_materials[figure].shader = _depth_only
	var depth_only: PackedByteArray = (await _grab()).get_data()
	for figure: Node3D in figures:
		_materials[figure].shader = FigureSilhouette.SHADER
	if with_mark == depth_only:
		return 0
	var count: int = 0
	for pixel: int in with_mark.size() / 3:
		count += int(_differs(with_mark, depth_only, pixel))
	return count


# Dietro quale parete (o masso) si è più coperti, e guardando da dove: x, z e di quanto è
# girata la camera. Conta di quanto il tetto supera la linea dai piedi all'occhio.
func _most_hidden(wall: bool, tilt: float, distance: float) -> Vector3:
	var shape: MapShape = map.shape
	var best := Vector3.ZERO
	var most: float = 0.0
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK or (_length(obstacle) >= WALL_LEAST) != wall:
			continue
		for point: Vector2 in obstacle.points:
			for eighth: int in 8:
				var turn: float = eighth * 45.0
				var spot: Vector2 = shape.nearest_free(point
						+ CameraConfig.turn_ground(Vector2.UP, turn) * obstacle.radius, false)
				var feet := Vector3(spot.x, shape.height_at(spot), spot.y)
				var eye: Vector3 = feet + Basis(Vector3.UP, deg_to_rad(turn)) * CameraConfig.eye_offset_for(tilt, distance)
				if shape.roof_at(Vector2(eye.x, eye.z)) >= eye.y:
					continue
				var over: float = _over(feet, eye)
				if over > most:
					most = over
					best = _at(spot, turn)
	return best


# Di quanto il tetto supera la linea da un punto all'occhio, al massimo.
func _over(from: Vector3, eye: Vector3) -> float:
	var over: float = -INF
	for step: int in RAY_STEPS:
		var at: Vector3 = from.lerp(eye, float(step) / RAY_STEPS)
		over = maxf(over, map.shape.roof_at(Vector2(at.x, at.z)) - at.y)
	return over


# Il primo posto libero dall'altra parte della roccia, andando da `spot` verso la camera.
func _across(spot: Vector2, turn: float) -> Vector2:
	var toward: Vector2 = CameraConfig.turn_ground(Vector2.DOWN, turn) * map.shape.cell
	var at: Vector2 = spot
	while map.shape.is_free(at, false):
		at += toward
	while not map.shape.is_free(at, false):
		at += toward
	return at


# Quanta sagoma resta con un riquadro nero davanti a tutta la figura: la fila più lunga in
# colonna, in pixel (x) e in unità alla distanza della figura (y).
func _strip(figure: Node3D) -> Vector2:
	var region: Rect2i = _region([figure])
	var seen: PackedByteArray = await _mask([figure], true, region)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.5
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color.BLACK
	quad.material = paint
	var wall := MeshInstance3D.new()
	wall.mesh = quad
	add_child(wall)
	var body: Vector3 = figure.global_position + _camera.global_basis.y * 0.5
	wall.global_transform = Transform3D(_camera.global_basis,
			_camera.global_position + _camera.global_position.direction_to(body) * 0.5)
	_show_only([figure])
	_silhouettes(true)
	var image: Image = (await _grab()).get_region(region)
	wall.queue_free()
	var longest: int = 0
	for x: int in region.size.x:
		var run: int = 0
		for y: int in region.size.y:
			var beyond: bool = seen[y * region.size.x + x] == 1 and image.get_pixel(x, y).r8 > 0
			run = run + 1 if beyond else 0
			longest = maxi(longest, run)
	var tall: float = 2.0 * _camera.global_position.distance_to(figure.global_position) * tan(deg_to_rad(_camera.fov) * 0.5)
	return Vector2(longest, longest * tall / get_viewport().size.y)


# Un posto (x, z) e di quanto è girata la camera.
func _at(spot: Vector2, turn: float) -> Vector3:
	return Vector3(spot.x, spot.y, turn)


# Quanti pixel di una figura davanti cambiano con la sagoma del mostro (x), e quanti se ne
# vedono (y; 0 = fuori dallo schermo o coperta).
func _tinted(monster: Node3D, figure: Node3D, title: String) -> Vector2i:
	var region: Rect2i = _region([figure])
	if not region.has_area():
		return Vector2i.ZERO
	var mask: PackedByteArray = await _mask([figure], true, region)
	_show_only([monster, figure])
	_silhouettes(false)
	var plain: PackedByteArray = (await _grab()).get_region(region).get_data()
	_silhouettes(true)
	var with_image: Image = await _grab()
	_save(with_image, title)
	var with: PackedByteArray = with_image.get_region(region).get_data()
	var tinted: int = 0
	for pixel: int in mask.size():
		tinted += int(mask[pixel] == 1 and _differs(plain, with, pixel))
	return Vector2i(tinted, mask.count(1))


# Vero se il pixel numero `pixel` è diverso nelle due immagini, in uno qualsiasi dei tre colori.
static func _differs(one: PackedByteArray, other: PackedByteArray, pixel: int) -> bool:
	var at: int = pixel * 3
	return one[at] != other[at] or one[at + 1] != other[at + 1] or one[at + 2] != other[at + 2]


# La roccia più lunga (la parete), o il masso più alto.
func _rock(wall: bool) -> MapObstacle:
	var best: MapObstacle = null
	var most: float = 0.0
	for obstacle: MapObstacle in map.shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK:
			continue
		var size: float = _length(obstacle) if wall else obstacle.height
		if (_length(obstacle) >= WALL_LEAST) == wall and size > most:
			best = obstacle
			most = size
	return best


func _length(obstacle: MapObstacle) -> float:
	var length: float = 0.0
	for i: int in obstacle.points.size() - 1:
		length += obstacle.points[i].distance_to(obstacle.points[i + 1])
	return length


# Dove il terreno sale di più verso la camera, in un posto dove si può stare: x, z e di quanto
# è girata la camera.
func _steepest() -> Vector3:
	var shape: MapShape = map.shape
	var area: Rect2 = shape.bounds()
	var best := Vector3.ZERO
	var most: float = 0.0
	for row: int in int(area.size.y / SLOPE_EVERY):
		for column: int in int(area.size.x / SLOPE_EVERY):
			var at: Vector2 = area.position + Vector2(column, row) * SLOPE_EVERY
			if not shape.is_free(at, false):
				continue
			for eighth: int in 8:
				var toward: Vector2 = CameraConfig.turn_ground(Vector2.DOWN, eighth * 45.0)
				var rise: float = shape.height_at(at + toward) - shape.height_at(at)
				if rise <= most:
					continue
				var clear: bool = true
				for step: int in int(SLOPE_CLEAR / shape.cell):
					var there: Vector2 = at + toward * step * shape.cell
					clear = clear and shape.roof_at(there) - shape.height_at(there) < ROOF_NEAR
				if clear:
					most = rise
					best = Vector3(at.x, at.y, eighth * 45.0)
	return best


func _check(what: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s" % ["ok" if ok else "NO", what])
