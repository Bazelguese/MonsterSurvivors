class_name ZonesMapFlag
extends Node3D
## Il segno sul libro (passo L3): una bandierina piantata dove si vuole andare e un filo di stoffa steso
## lungo la strada, dai piedi del domatore. Messo adesso, il filo si stende e la bandierina cade al suo
## posto quando ci arriva. Un pezzo di ZonesMapBook, che gli dà il modello.

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")
const PAPER_SHADER: Shader = preload("res://shaders/book_paper.gdshader")
## I due capi di cui è ritorto il filo.
const LIGHT: Color = Color(1.0, 0.84, 0.55)
const DARK: Color = Color(0.95, 0.47, 0.08)
const TWIST: float = 0.045

var _flag: MeshInstance3D = MeshInstance3D.new()
var _thread: MeshInstance3D = MeshInstance3D.new()
## La strada sulla pagina, a passi corti e uguali.
var _line: PackedVector3Array = PackedVector3Array()
var _laid: float = 1.0
var _clock: float = 0.0
var _foot: Vector3 = Vector3.ZERO


func setup(flag: Mesh) -> void:
	for view: MeshInstance3D in [_flag, _thread]:
		var paper: ShaderMaterial = ShaderMaterial.new()
		paper.shader = PAPER_SHADER
		view.material_override = paper
		add_child(view)
		view.visible = false
	_flag.mesh = flag
	# Così basso si farebbe ombra da solo, e sembrerebbe marrone.
	_thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flag.scale = Vector3.ONE * CONFIG.flag_tall


## Il segno di adesso, o niente. now: c'era già, sta fermo al suo posto.
func show_mark(s: ZonesMapState, now: bool = false) -> void:
	_flag.visible = s.mark != null
	_thread.visible = s.mark != null
	if s.mark == null:
		return
	_foot = foot(s)
	_line = _dense(ZonesRoute.find(s.config, s.freed, s.tamer.clamp(-Vector2.ONE * ZonesMapBook.EDGE, Vector2.ONE * ZonesMapBook.EDGE), s.mark.at.clamp(-Vector2.ONE * ZonesMapBook.EDGE, Vector2.ONE * ZonesMapBook.EDGE)))
	_laid = 1.0 + CONFIG.flag_seconds if now else 0.0
	_lay()


## I piedi della bandierina.
static func foot(s: ZonesMapState) -> Vector3:
	var at: Vector2 = s.mark.at.clamp(-Vector2.ONE * ZonesMapBook.EDGE, Vector2.ONE * ZonesMapBook.EDGE)
	var spot: Vector3 = ZonesMapBook.BOOK.ground(at)
	spot.y = maxf(spot.y, ZonesMapBook.floor_at(at, s))
	return spot


## Per le prove: c'è, e il filo intero.
func is_up() -> bool:
	return _flag.visible


func line() -> PackedVector3Array:
	return _line


func advance(delta: float) -> void:
	if not _flag.visible:
		return
	_clock += delta
	if _laid < 1.0 + CONFIG.flag_seconds:
		# Prima il filo (0-1), poi la bandierina (il resto, in secondi).
		_laid = minf(_laid + delta / CONFIG.thread_seconds, 1.0) if _laid < 1.0 else _laid + delta
		_lay()
	_flag.rotation.y = 0.16 * sin(_clock * 1.7) - 0.12


func _lay() -> void:
	_thread.mesh = _cord(smoothstep(0.0, 1.0, minf(_laid, 1.0)))
	# Cade, passa un filo il segno e si ferma.
	var down: float = clampf((_laid - 1.0) / CONFIG.flag_seconds, 0.0, 1.0)
	_flag.position = _foot + Vector3.UP * CONFIG.flag_drop * pow(1.0 - down, 2.0)
	_flag.scale = Vector3.ONE * CONFIG.flag_tall * (0.002 if _laid < 1.0 else minf(down * 4.0, 1.0)) * Vector3(1.0, 1.0 - 0.18 * sin(clampf(down * 2.0 - 1.0, 0.0, 1.0) * PI), 1.0)


# La strada in unità del libro, un punto ogni TWIST, posata sulla pagina.
func _dense(route: PackedVector2Array) -> PackedVector3Array:
	var book: ZonesMapBookData = ZonesMapBook.BOOK
	var line_on: PackedVector3Array = PackedVector3Array()
	var steps: int = maxi(ceili(ZonesRoute.length(route) / book.unit / TWIST), 2)
	var step: float = ZonesRoute.length(route) / steps
	var k: int = 0
	var passed: float = 0.0
	for n: int in steps + 1:
		while k < route.size() - 2 and n * step - passed > route[k].distance_to(route[k + 1]):
			passed += route[k].distance_to(route[k + 1])
			k += 1
		line_on.append(book.ground(route[k].move_toward(route[k + 1], n * step - passed), CONFIG.thread_lift))
	return line_on


# Il filo fino a quella parte della strada: a tre facce, di due colori ritorti.
func _cord(share: float) -> ArrayMesh:
	var count: int = clampi(ceili((_line.size() - 1) * share), 1, _line.size() - 1)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n: int in count:
		var before: Vector3 = _aside(n)
		var after: Vector3 = _aside(n + 1)
		var top: Vector3 = Vector3.UP * CONFIG.thread_half * 1.3
		var color: Color = LIGHT if n % 2 == 0 else DARK
		for side: float in [-1.0, 1.0]:
			var a: Vector3 = _line[n] + before * side
			var b: Vector3 = _line[n + 1] + after * side
			var normal: Vector3 = (Vector3.UP + before.normalized() * side).normalized()
			# Da che parte si gira la faccia conta: vista da dietro la luce sarebbe quella di sotto.
			var corners: PackedVector3Array = PackedVector3Array([a, _line[n] + top, _line[n + 1] + top, a, _line[n + 1] + top, b])
			if side < 0.0:
				corners.reverse()
			for corner: Vector3 in corners:
				tool.set_color(color)
				tool.set_uv(Vector2(0.3, 1.0))
				tool.set_normal(normal)
				tool.add_vertex(corner)
	return tool.commit()


func _aside(n: int) -> Vector3:
	var a: Vector3 = _line[maxi(n - 1, 0)]
	var b: Vector3 = _line[mini(n + 1, _line.size() - 1)]
	return Vector3(a.z - b.z, 0.0, b.x - a.x).normalized() * CONFIG.thread_half
