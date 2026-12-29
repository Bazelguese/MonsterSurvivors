extends Node3D
## Prova dei segni a terra (scenes/tests/test_ground_marks.tscn): visti dall'alto devono
## coprire l'area che il colpo prende, né più né meno, e il limite si deve leggere tutto
## attorno senza una riga piena. Le parti che guardano i pixel vogliono lo schermo finto.
## -- --quit-at-end si chiude da sola; --shots=<cartella> salva le immagini.

const LOOKS: Dictionary[String, MarkLook] = {
	"boss": preload("res://data/marks/boss.tres"),
	"elite": preload("res://data/marks/elite.tres"),
	"luoghi": preload("res://data/marks/place.tres"),
	"ombra": preload("res://data/marks/shadow.tres"),
}
const TELEGRAPHS: PackedScene = preload("res://scenes/elite_telegraphs.tscn")
const PIXELS: int = 480
const WIDE: float = 16.0  # unità inquadrate
const SOIL: Color = Color(0.2, 0.22, 0.2)
const SLACK: float = 0.1

## Nome, forma, a, b, grandezza, vuoto, verso.
const AREAS: Array = [
	["cerchio", TechniqueData.Shape.CIRCLE, Vector2(0.4, -0.3), Vector2.ZERO, 5.0, 0.0, 0.0],
	["cerchio piccolo", TechniqueData.Shape.CIRCLE, Vector2(-1.0, 1.0), Vector2.ZERO, 0.9, 0.0, 0.0],
	["striscia", TechniqueData.Shape.LINE, Vector2(-5.0, -3.0), Vector2(5.0, 2.0), 3.0, 0.0, 0.0],
	["spicchio", TechniqueData.Shape.CONE, Vector2(-4.0, 4.0), Vector2(3.0, -2.0), 60.0, 0.0, 0.0],
	["spazzata", TechniqueData.Shape.CONE, Vector2(0.0, -4.0), Vector2(0.0, 5.0), 160.0, 3.0, 1.0],
]

var _checks: int = 0
var _wrong: int = 0
var _view: SubViewport
var _bare: Image


func _ready() -> void:
	_check_elites()
	if DisplayServer.get_name() == "headless":
		print("  senza schermo i pixel non si guardano")
	else:
		await _build()
		for title: String in LOOKS:
			for area: Array in AREAS:
				await _check_area(title, area)
			await _check_charge(title)
	print("SEGNI A TERRA: %d controlli, %d sbagliati" % [_checks, _wrong])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(1 if _wrong > 0 else 0)


func _check(good: bool, what: String, detail: String = "") -> void:
	_checks += 1
	if not good:
		_wrong += 1
	print("%s  %s%s" % ["ok" if good else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])


# --- Élite: un segno per colpo, e via quando il colpo parte ------------------------------

func _check_elites() -> void:
	var view: EliteTelegraphs = TELEGRAPHS.instantiate()
	add_child(view)
	var spots: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2(3.0, 0.0), Vector2(0.0, 3.0)])
	view.on_attack_telegraphed(1, 0, null, TechniqueData.Shape.CIRCLE, spots, spots, 1.0, 2.0)
	view.on_attack_telegraphed(2, 1, null, TechniqueData.Shape.LINE, PackedVector2Array([Vector2(5.0, 0.0)]), PackedVector2Array([Vector2(9.0, 0.0)]), 2.0, 2.0)
	view._process(0.5)
	_check(view.shown() == 4, "élite: un segno per ogni punto colpito", "%d" % view.shown())
	_check(is_equal_approx(view.shown_areas()[0]["progress"], 0.25), "élite: si carica col tempo del gioco")
	view.on_sim_speed_changed(0.1)
	view._process(0.5)
	_check(is_equal_approx(view.shown_areas()[0]["progress"], 0.275), "élite: nel Focus si carica piano")
	view.on_attack_landed(1, 0, null, TechniqueData.Shape.CIRCLE, spots, spots, 1.0, Color.WHITE, false)
	view._process(0.0)
	_check(view.shown() == 1, "élite: partito il colpo i suoi segni spariscono", "%d" % view.shown())
	view.on_attack_cancelled(2, 1)
	view._process(0.0)
	_check(view.shown() == 0, "élite: perso il colpo anche", "%d" % view.shown())
	view.queue_free()


# --- Pixel ------------------------------------------------------------------------------

func _build() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(PIXELS, PIXELS)
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = WIDE
	_view.add_child(camera)
	camera.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 20.0, 0.0))
	var soil: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * WIDE * 2.0
	soil.mesh = plane
	var plain: StandardMaterial3D = StandardMaterial3D.new()
	plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plain.albedo_color = SOIL
	soil.material_override = plain
	_view.add_child(soil)
	_bare = await _photo()


func _photo() -> Image:
	for n: int in 2:
		await RenderingServer.frame_post_draw
	return _view.get_texture().get_image()


func _draw(title: String, area: Array, share: float, harms: bool = true) -> Image:
	var mark: GroundMark = GroundMark.make(LOOKS[title], null)
	_view.add_child(mark)
	mark.lay(area[1], area[2], area[3], area[4], share, harms, 1.3, area[5], area[6])
	var image: Image = await _photo()
	mark.free()
	return image


func _check_area(title: String, area: Array) -> void:
	var image: Image = await _draw(title, area, 0.5)
	_save(image, "%s_%s" % [title, area[0]])
	var name_of: String = "%s, %s" % [title, area[0]]
	var spilled: int = 0
	var empty: int = 0
	var within: int = 0
	for y: int in PIXELS:
		for x: int in PIXELS:
			var at: Vector2 = _world(x, y)
			var drawn: bool = _differs(image.get_pixel(x, y), _bare.get_pixel(x, y))
			if drawn and not _near(area, at, SLACK):
				spilled += 1
			elif _deep(area, at):
				within += 1
				empty += 0 if drawn else 1
	_check(spilled == 0, "%s: niente fuori dall'area" % name_of, "%d pixel" % spilled)
	_check(within > 0 and empty < within * 0.01, "%s: dentro è tutta segnata" % name_of, "%d vuoti su %d" % [empty, within])
	# Il limite: andando dal bordo in dentro si trova presto il rosso.
	var read: int = 0
	var rim: PackedVector2Array = _outline(area)
	for k: int in rim.size():
		var inward: Vector2 = _inward(area, rim[k])
		var red: float = 0.0
		for step: int in 9:
			var pixel: Color = _pixel(image, rim[k] + inward * (0.02 + step * 0.05))
			red = maxf(red, pixel.r - maxf(pixel.g, pixel.b))
		if red > 0.07:
			read += 1
	_check(read >= rim.size() * 0.97, "%s: il limite si legge tutto attorno" % name_of, "%d punti su %d" % [read, rim.size()])


# Più è carico più è acceso; e se non colpisce il domatore è verde.
func _check_charge(title: String) -> void:
	var circle: Array = AREAS[0]
	var light: PackedFloat32Array = PackedFloat32Array()
	for share: float in [0.0, 0.5, 1.0]:
		light.append(_glow(await _draw(title, circle, share), 0))
	_check(light[0] < light[1] and light[1] < light[2], "%s: si accende mentre si carica" % title, "%.3f %.3f %.3f" % [light[0], light[1], light[2]])
	var safe: Image = await _draw(title, circle, 0.5, false)
	_check(_glow(safe, 1) > 0.0 and _glow(safe, 0) <= 0.0, "%s: verde se colpisce solo i nemici" % title)
	var small: Image = await _draw(title, AREAS[1], 0.1)
	var middle: Color = _pixel(small, (AREAS[1][2] as Vector2) + Vector2(0.3, 0.05))
	var side: float = 0.0
	for k: int in 24:
		var pixel: Color = _pixel(small, (AREAS[1][2] as Vector2) + Vector2.from_angle(TAU * k / 24.0) * 0.8)
		side = maxf(side, pixel.r)
	_check(side > middle.r, "%s: nei cerchi piccoli il bordo si stacca dal centro" % title, "%.2f contro %.2f" % [side, middle.r])


func _glow(image: Image, channel: int) -> float:
	var total: float = 0.0
	for y: int in range(0, PIXELS, 4):
		for x: int in range(0, PIXELS, 4):
			var pixel: Color = image.get_pixel(x, y)
			total += pixel.r - pixel.g if channel == 0 else pixel.g - pixel.r
	return total / pow(PIXELS / 4.0, 2.0) - (SOIL.r - SOIL.g if channel == 0 else SOIL.g - SOIL.r)


func _differs(one: Color, two: Color) -> bool:
	return absf(one.r - two.r) + absf(one.g - two.g) + absf(one.b - two.b) > 0.03


func _world(x: int, y: int) -> Vector2:
	return (Vector2(x, y) + Vector2(0.5, 0.5) - Vector2.ONE * PIXELS * 0.5) * WIDE / PIXELS


func _pixel(image: Image, at: Vector2) -> Color:
	var spot: Vector2i = Vector2i((at * PIXELS / WIDE + Vector2.ONE * PIXELS * 0.5).floor())
	return image.get_pixelv(spot.clampi(0, PIXELS - 1))


# La regola vera del colpo, più il vuoto della spazzata.
func _inside(area: Array, at: Vector2) -> bool:
	return EliteAttacks.inside(area[1], PackedVector2Array([area[2]]), PackedVector2Array([area[3]]), area[4], at) and at.distance_to(area[2]) >= area[5]


func _near(area: Array, at: Vector2, far: float) -> bool:
	if _inside(area, at):
		return true
	for k: int in 12:
		if _inside(area, at + Vector2.from_angle(TAU * k / 12.0) * far):
			return true
	return false


func _deep(area: Array, at: Vector2) -> bool:
	if not _inside(area, at):
		return false
	for k: int in 8:
		if not _inside(area, at + Vector2.from_angle(TAU * k / 8.0) * SLACK):
			return false
	return true


# I punti del limite: da una griglia fitta, quelli dentro con accanto uno fuori.
func _outline(area: Array) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for y: int in range(4, PIXELS - 4, 3):
		for x: int in range(4, PIXELS - 4, 3):
			var at: Vector2 = _world(x, y)
			if _inside(area, at) and not _deep(area, at):
				out.append(at)
	return out


func _inward(area: Array, at: Vector2) -> Vector2:
	var way: Vector2 = Vector2.ZERO
	for k: int in 16:
		var side: Vector2 = Vector2.from_angle(TAU * k / 16.0)
		if _inside(area, at + side * SLACK * 1.5):
			way += side
	return way.normalized()


func _save(image: Image, title: String) -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			image.save_png(arg.trim_prefix("--shots=").path_join(title.replace(" ", "_") + ".png"))
