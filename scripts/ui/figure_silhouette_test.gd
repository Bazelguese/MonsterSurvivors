class_name FigureSilhouetteTest
extends Node3D
## Controlli della sagoma di chi è coperto dalla mappa (FigureSilhouette), sul canyon vero:
## scenes/tests/test_figure_silhouette.tscn. Le figure sono fatte come nel gioco: lo
## Sprite3D di scenes/monster.tscn senza un materiale suo, la capsula illuminata di
## scenes/tamer.tscn. Il nemico davanti è uno Sprite3D opaco: scarta i pixel vuoti, scrive
## la profondità e non tocca lo stencil, come shaders/enemy_disc.gdshader.
## Ogni caso si giudica su due foto, con la sagoma accesa e spenta, dalla vista classica e
## da vicino (la carica della raffica). Vuole uno schermo: senza, restano i controlli dei
## dati. Opzioni: --quit-at-end, --shots=<cartella>.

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
## Il tetto letto dallo shader e quello di MapShape: lo scarto massimo (unità).
const ROOF_NEAR: float = 0.002
const ROOF_POINTS: int = 256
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
const FRONT_STEPS: int = 6
const SKY_ROOF: float = 10000.0
const REGION_ROOM: int = 40
const MASK_COLOR: Color = Color(1.0, 0.0, 1.0)

@export var map: MapData
@export var camera_config: CameraConfig
@export var monster_scene: PackedScene
@export var tamer_scene: PackedScene
@export var monster_lines: Array[MonsterData] = []
@export var enemy: EnemyData
## Un nemico alto, solo per la misura della sagoma sopra chi sta davanti alla parete.
@export var elite: EnemyData
@export var mask_shader: Shader

var _checks: int = 0
var _failures: int = 0
var _shots: String = ""
var _monsters: Array[Node3D] = []
var _tamer: Node3D
var _enemy: Node3D
# Per ogni figura: il corpo che si disegna, il suo disegno (null = la capsula) e la sagoma.
var _bodies: Dictionary[Node3D, GeometryInstance3D] = {}
var _textures: Dictionary[Node3D, Texture2D] = {}
var _materials: Dictionary[Node3D, ShaderMaterial] = {}
# Da dove si guarda adesso.
var _tilt: float = 0.0
var _turn: float = 0.0

@onready var _map_view: MapTerrain = %Map
@onready var _camera: Camera3D = %Camera


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
	_check_data()
	if DisplayServer.get_name() == "headless":
		print("Senza schermo: le foto non si guardano (rilancia con xvfb-run).")
	else:
		_map_view.on_sim_speed_changed(0.0)  # l'acqua e il vento fermi: le foto si confrontano
		_build()
		await _check_roof()
		await _check_view("classica", camera_config.tilt_degrees, camera_config.distance)
		await _check_view("da vicino", camera_config.windup_tilt_degrees, camera_config.windup_distance)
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
	bare.roof_image = null
	_check("senza forma, senza tetto o senza aspetto non c'è sagoma",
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


# Il tetto letto dallo shader delle sagome: ogni pixel di una striscia è un punto della mappa,
# e il suo colore è la quota letta lì, in due byte.
func _check_roof() -> void:
	var material: ShaderMaterial = FigureSilhouette.make(map.shape, map.look)
	if material == null:
		_check("lo shader legge il tetto come MapShape", false)
		return
	var shape: MapShape = map.shape
	var probe := ShaderMaterial.new()
	probe.shader = Shader.new()
	probe.shader.code = """shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/map_cover.gdshaderinc"
uniform vec2 spots[%d];
void fragment() {
	float share = (roof_at(spots[int(FRAGCOORD.x)]) - roof_range.x) / (roof_range.y - roof_range.x);
	float whole = floor(share * 65535.0 + 0.5);
	COLOR = vec4(floor(whole / 256.0) / 255.0, mod(whole, 256.0) / 255.0, 0.0, 1.0);
}""" % ROOF_POINTS
	for uniform: Dictionary in material.shader.get_shader_uniform_list():
		probe.set_shader_parameter(uniform["name"], material.get_shader_parameter(uniform["name"]))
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
		var read: float = shape.roof_min + (seen.r8 * 256 + seen.g8) / 65535.0 * (shape.roof_max - shape.roof_min)
		worst = maxf(worst, absf(read - shape.roof_at(spots[i])))
	_check("lo shader legge il tetto come MapShape (%d punti, scarto massimo %.4f, al massimo %.4f)" % [
			ROOF_POINTS, worst, ROOF_NEAR], worst <= ROOF_NEAR)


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
		_check("%s: (a) %s, la tabella del tetto non toglie niente a ciò che la mappa copre (%d pixel persi)" % [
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
		var near_rock: MapChecksSilhouette.Covered = await _covered([monster], "c_%s_%s" % [where, view], [_enemy])
		_check("%s: (c) un nemico davanti al mostro e %s, nessun pixel cambia: %s" % [view, where, near_rock.told()],
				near_rock.seen == near_rock.whole and near_rock.changed == 0)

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
	_check("%s: (d) il bordo è quello della pietra, non della tabella (%d pixel persi)" % [view, bitten], bitten == 0)

	# La tabella del tetto è più larga della pietra. Da sola non si vede (il bordo lo fa la
	# profondità), ma se lì davanti c'è anche un nemico la sagoma lo tinge in una striscia oltre
	# la pietra. Il caso peggiore: qualcosa di pieno davanti a tutta la figura.
	var strip: Vector2 = await _strip(monster)
	_check("%s: (d) oltre la pietra, con un nemico davanti, la sagoma sborda di %.0f pixel (%.2f unità, al massimo una cella, %.2f)" % [
			view, strip.x, strip.y, map.shape.cell], strip.y <= map.shape.cell)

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
	# parte della camera o dentro la pietra (l'orda oggi la attraversa: passo K4). Lì la mappa
	# copre davvero il mostro, e la sagoma passa anche sopra il nemico: il caso peggiore.
	_stand(_enemy, hidden + CameraConfig.turn_ground(ENEMY_BEFORE, hidden_turn))
	print("     %s: tutti e due dietro la parete, il nemico davanti al mostro: la sagoma tinge %d dei suoi %d pixel" % (
			[view] + await _tinted_enemy(monster, "g_nemico_dietro_%s" % view)))
	var front: Vector2 = _across(hidden, hidden_turn)
	for kind: EnemyData in [enemy, elite]:
		_draw(_bodies[_enemy] as Sprite3D, kind.draw_sprite(), kind.sprite_size)
		_textures[_enemy] = kind.draw_sprite()
		var worst: Array = [0, 0]
		for step: int in FRONT_STEPS:
			var back: float = step * map.shape.cell
			_stand(_enemy, front.move_toward(hidden, back))
			var tinted: Array = await _tinted_enemy(monster, "g_nemico_%.1f_%d_%s" % [kind.sprite_size, step, view])
			if tinted[0] > worst[0] or step == 0:
				print("     %s: mostro dietro la parete, nemico alto %.1f davanti, %.1f dentro la pietra: la sagoma tinge %d dei suoi %d pixel" % [
						view, kind.sprite_size, back, tinted[0], tinted[1]])
				worst = tinted
	_draw(_bodies[_enemy] as Sprite3D, enemy.draw_sprite(), enemy.sprite_size)
	_textures[_enemy] = enemy.draw_sprite()
	_show_only([])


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
	var plain: PackedInt32Array = MapViewMeasure.void_pixels(await _grab())
	_silhouettes(true)
	var with: Image = await _grab()
	_save(with, "h_luccichio_%s" % view)
	_check("%s: ciò che brilla davanti alla pietra resta sopra la sagoma (%d pixel)" % [view, plain.size()],
			plain.size() >= LEAST and MapViewMeasure.void_pixels(with) == plain)
	shine.queue_free()


# ---------------------------------------------------------------------------
# Le figure


func _build() -> void:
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
	_enemy = Node3D.new()
	var foe := Sprite3D.new()
	foe.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	foe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foe.modulate = Color(0.45, 0.3, 0.6)
	_draw(foe, enemy.draw_sprite(), enemy.sprite_size)
	_enemy.add_child(foe)
	add_child(_enemy)
	_bodies[_enemy] = foe
	_textures[_enemy] = foe.texture
	_show_only([])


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
		var differs: bool = (plain[at] != with[at] or plain[at + 1] != with[at + 1]
				or plain[at + 2] != with[at + 2])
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
			if far[pixel * 3] != other[pixel * 3]:
				result.changed += 1
				result.astray += 1
	return result


# Quanti pixel cambiano se alla sagoma si toglie la domanda alla mappa e resta solo la
# profondità: senza altre figure davanti, dev'essere la stessa immagine. Un tetto altissimo
# risponde sempre "la mappa copre".
func _lost(figures: Array[Node3D]) -> int:
	_show_only(figures)
	_silhouettes(true)
	var with_table: PackedByteArray = (await _grab()).get_data()
	for figure: Node3D in figures:
		_materials[figure].set_shader_parameter(&"roof_range", Vector2.ONE * SKY_ROOF)
	var depth_only: PackedByteArray = (await _grab()).get_data()
	for figure: Node3D in figures:
		_materials[figure].set_shader_parameter(&"roof_range", Vector2(map.shape.roof_min, map.shape.roof_max))
	if with_table == depth_only:
		return 0
	var count: int = 0
	for pixel: int in with_table.size() / 3:
		count += 1 if with_table[pixel * 3] != depth_only[pixel * 3] else 0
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
				var over: float = 0.0
				for step: int in RAY_STEPS:
					var at: Vector3 = feet.lerp(eye, float(step) / RAY_STEPS)
					over = maxf(over, shape.roof_at(Vector2(at.x, at.z)) - at.y)
				if over > most:
					most = over
					best = _at(spot, turn)
	return best


# Il primo posto libero dall'altra parte della roccia, andando da `spot` verso la camera.
func _across(spot: Vector2, turn: float) -> Vector2:
	var toward: Vector2 = CameraConfig.turn_ground(Vector2.DOWN, turn) * map.shape.cell
	var at: Vector2 = spot
	while map.shape.is_free(at, false):
		at += toward
	while not map.shape.is_free(at, false):
		at += toward
	return at


# Quanto la tabella, da sola, dice "coperto" oltre la pietra vera: la fila più lunga in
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


# Quanti pixel del nemico che si vedono cambiano con la sagoma del mostro, e quanti ne ha.
func _tinted_enemy(monster: Node3D, title: String) -> Array:
	var region: Rect2i = _region([_enemy])
	if not region.has_area():
		return [0, 0]  # fuori dallo schermo
	var mask: PackedByteArray = await _mask([_enemy], true, region)
	_show_only([monster, _enemy])
	_silhouettes(false)
	var plain: PackedByteArray = (await _grab()).get_region(region).get_data()
	_silhouettes(true)
	var with_image: Image = await _grab()
	_save(with_image, title)
	var with: PackedByteArray = with_image.get_region(region).get_data()
	var tinted: int = 0
	for pixel: int in mask.size():
		if mask[pixel] == 1 and plain.slice(pixel * 3, pixel * 3 + 3) != with.slice(pixel * 3, pixel * 3 + 3):
			tinted += 1
	return [tinted, mask.count(1)]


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
