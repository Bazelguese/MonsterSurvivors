class_name Sparkles
extends CanvasLayer
## Scintillii in stile Octopath, disegnati sopra il mondo e sotto
## l'interfaccia, con luce che si somma (più chiaro, mai più scuro):
## - in Focus, attorno al mostro scelto salgono particelle del suo elemento
##   (braci, bolle, sassolini, foglie, refoli, scintille, lampi metallici, fumi:
##   MoteStyle in sparkles.tres); senza uno stile, pulviscolo dorato;
## - quando parte una tecnica, un lampo con raggi dove colpisce.
## I punti stanno nel mondo e si proiettano sullo schermo a ogni frame, così
## seguono la camera. Gira a tempo reale. Solo disegno.
## Numeri in data/config/sparkles.tres.

@export var config: SparklesConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData

@onready var _canvas: Control = %Canvas

var _visible: float = 0.0  # 0-1: quanto si vede il pulviscolo
var _focus: bool = false
var _spotlight: int = -1
var _monster_positions: PackedVector2Array = PackedVector2Array()
var _center: Vector2 = Vector2.ZERO  # dove sta il pulviscolo (nel mondo)
var _monster_types: Array[TypeData] = []  # elemento di ogni mostro della squadra
var _style: MoteStyle = null  # lo stile delle particelle adesso (null = pulviscolo)
var _phase: PackedFloat32Array = PackedFloat32Array()  # sfasamento di ogni particella
# Pulviscolo: posizione rispetto al mostro (x, altezza, z) ed età.
var _motes: PackedVector3Array = PackedVector3Array()
var _mote_age: PackedFloat32Array = PackedFloat32Array()
# Lampi: punto nel mondo, colore, età.
var _flash_at: PackedVector2Array = PackedVector2Array()
var _flash_color: PackedColorArray = PackedColorArray()
var _flash_age: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	_canvas.draw.connect(_draw)
	_motes.resize(config.mote_count)
	_mote_age.resize(config.mote_count)
	_phase.resize(config.mote_count)
	_restart_motes()


func _process(delta: float) -> void:
	var target: float = 1.0 if _focus and _spotlight >= 0 else 0.0
	_visible = move_toward(_visible, target, delta * config.fade_speed)
	if _spotlight >= 0 and _spotlight < _monster_positions.size():
		_center = _monster_positions[_spotlight]
	if _visible > 0.0:
		var lifetime: float = _lifetime()
		var rise: float = _style.rise if _style != null else config.mote_rise
		for k: int in _motes.size():
			_mote_age[k] += delta
			if _mote_age[k] >= lifetime:
				_respawn(k)
			else:
				_motes[k].y += rise * delta
	var k: int = 0
	while k < _flash_age.size():
		_flash_age[k] += delta
		if _flash_age[k] >= config.flash_seconds:
			_flash_at.remove_at(k)
			_flash_color.remove_at(k)
			_flash_age.remove_at(k)
		else:
			k += 1
	_canvas.queue_redraw()


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	_focus = active


## Da collegare al segnale spotlight_changed del menu del Focus.
func on_spotlight_changed(monster: int, _reach: float) -> void:
	_spotlight = monster
	var style: MoteStyle = _style_of(monster)
	if style != _style:
		_style = style
		_restart_motes()


## Da collegare ai segnali techniques_ready e techniques_changed della
## squadra: da qui si sa l'elemento di ogni mostro.
func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_monster_types.clear()
	for k: int in owners.size():
		while _monster_types.size() <= owner_slots[k]:
			_monster_types.append(null)
		_monster_types[owner_slots[k]] = owners[k].primary_type


## Da collegare al segnale monster_positions_changed della squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monster_positions = positions


## Da collegare al segnale technique_launched della squadra: un lampo dove colpisce.
func on_technique_launched(_slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	var at: Vector2 = origin
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			at = a
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			at = a.lerp(b, 0.5)
	_flash_at.append(at)
	_flash_color.append(technique.type.color.lerp(Color.WHITE, config.flash_whiten))
	_flash_age.append(0.0)


func _respawn(k: int) -> void:
	var spot: Vector2 = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * config.mote_radius
	# Chi scende (rise negativo) parte dall'alto.
	var falls: bool = _style != null and _style.rise < 0.0
	var height: float = randf() * config.mote_height * 0.6 + (config.mote_height * 0.4 if falls else 0.0)
	_motes[k] = Vector3(spot.x, height, spot.y)
	_mote_age[k] = 0.0
	_phase[k] = randf() * TAU


# Tutte le particelle da capo, a età diverse così non nascono insieme.
func _restart_motes() -> void:
	for k: int in _motes.size():
		_respawn(k)
		_mote_age[k] = randf() * _lifetime()


func _lifetime() -> float:
	return _style.lifetime if _style != null else config.mote_lifetime


func _style_of(monster: int) -> MoteStyle:
	if monster < 0 or monster >= _monster_types.size() or _monster_types[monster] == null:
		return null
	for style: MoteStyle in config.element_styles:
		if style.type == _monster_types[monster]:
			return style
	return null


func _draw() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	# Solo quello che è sullo schermo o appena fuori: un punto lontanissimo dà
	# triangoli che Godot non sa disegnare ("triangulation failed").
	var screen: Rect2 = get_viewport().get_visible_rect().grow(config.flash_radius * 2.0)
	if _visible > 0.0:
		for k: int in _motes.size():
			var mote: Vector3 = _motes[k]
			var age: float = _mote_age[k]
			var sway: float = 0.0
			if _style != null:
				sway = sin(age * TAU * _style.sway_hz + _phase[k]) * _style.sway
			var world: Vector3 = TerrainData.ground(terrain, _center + Vector2(mote.x + sway, mote.z), mote.y)
			if camera.is_position_behind(world):
				continue
			var life: float = age / _lifetime()
			var at: Vector2 = camera.unproject_position(world)
			if not at.is_finite() or not screen.has_point(at):
				continue
			if _style == null:
				# Si accende, brilla tremolando, si spegne.
				var glow: float = sin(PI * life) * (0.6 + 0.4 * sin(age * 9.0 + k * 1.7)) * _visible
				_glint(at, config.mote_size, Color(config.mote_color, glow), k % 5 == 0)
			else:
				_draw_mote(at, k, age, life)
	for k: int in _flash_at.size():
		var t: float = _flash_age[k] / config.flash_seconds
		var flash_world: Vector3 = TerrainData.ground(terrain, _flash_at[k], 0.3)
		if camera.is_position_behind(flash_world):
			continue
		var center: Vector2 = camera.unproject_position(flash_world)
		if not center.is_finite() or not screen.has_point(center):
			continue
		_flash(center, t, _flash_color[k])


# Una particella dell'elemento, alla sua età (life da 0 a 1).
func _draw_mote(at: Vector2, k: int, age: float, life: float) -> void:
	var style: MoteStyle = _style
	var fade: float = sin(PI * life) * _visible
	var color: Color = Color(style.color, fade)
	var size: float = style.size
	var turn: float = age * style.spin * TAU + _phase[k]
	match style.shape:
		MoteStyle.Shape.EMBER:
			# Brace: punto caldo che tremola, con una codina sotto.
			var flicker: float = 0.6 + 0.4 * sin(age * 21.0 + _phase[k] * 3.0)
			_canvas.draw_line(at, at + Vector2(0.0, size * 3.0), Color(color, fade * 0.35), size * 0.6)
			_canvas.draw_circle(at, size * 2.2, Color(color, fade * 0.18 * flicker))
			_canvas.draw_circle(at, size * 0.8, Color(color.lerp(Color.WHITE, 0.5), fade * flicker))
		MoteStyle.Shape.BUBBLE:
			_canvas.draw_arc(at, size, 0.0, TAU, 16, Color(color, fade * 0.8), 1.5, true)
			_canvas.draw_circle(at + Vector2(-size, -size) * 0.35, size * 0.22, Color(Color.WHITE, fade * 0.8))
		MoteStyle.Shape.PEBBLE:
			var corners: PackedVector2Array = PackedVector2Array()
			for c: int in 5:
				corners.append(at + Vector2.from_angle(turn + TAU * c / 5.0) * size * (0.7 + 0.3 * ((c * 37 + k) % 3) / 2.0))
			_canvas.draw_colored_polygon(corners, Color(color, fade * 0.75))
		MoteStyle.Shape.LEAF:
			var along: Vector2 = Vector2.from_angle(turn) * size
			var across: Vector2 = along.orthogonal() * 0.4
			_canvas.draw_colored_polygon(PackedVector2Array([at - along, at + across, at + along, at - across]), Color(color, fade * 0.8))
			_canvas.draw_line(at - along, at + along, Color(color.lerp(Color.WHITE, 0.4), fade * 0.6), 1.0)
		MoteStyle.Shape.WISP:
			_canvas.draw_arc(at, size, turn, turn + PI * 0.8, 10, Color(color, fade * 0.6), 2.0, true)
		MoteStyle.Shape.SPARK:
			# Scintilla: un piccolo zig-zag che compare e sparisce a scatti.
			if fmod(age * 9.0 + _phase[k], 1.0) < 0.55:
				var step: Vector2 = Vector2.from_angle(turn + _phase[k]) * size * 0.5
				var side: Vector2 = step.orthogonal() * 0.6
				_canvas.draw_polyline(PackedVector2Array([at - step * 2.0, at - step + side, at + step - side, at + step * 2.0]), Color(color, fade), 2.0, true)
		MoteStyle.Shape.GLINT:
			var twinkle: float = maxf(sin(age * 7.0 + _phase[k]), 0.0)
			var long: float = size * (0.5 + twinkle)
			_canvas.draw_line(at - Vector2(long, 0.0), at + Vector2(long, 0.0), Color(color, fade * twinkle), 1.5)
			_canvas.draw_line(at - Vector2(0.0, long), at + Vector2(0.0, long), Color(color, fade * twinkle), 1.5)
			_canvas.draw_circle(at, 1.5, Color(Color.WHITE, fade * twinkle))
		MoteStyle.Shape.SMOKE:
			_canvas.draw_circle(at, size * (0.6 + life), Color(color, fade * 0.16))
			_canvas.draw_circle(at, size * (0.3 + life * 0.5), Color(color, fade * 0.2))
		_:
			_canvas.draw_circle(at, size * 0.6, color)


# Un granello di luce: alone morbido, punto chiaro e, a volte, una croce.
func _glint(at: Vector2, size: float, color: Color, cross: bool) -> void:
	_canvas.draw_circle(at, size * 3.0, Color(color, color.a * 0.12))
	_canvas.draw_circle(at, size * 1.6, Color(color, color.a * 0.3))
	_canvas.draw_circle(at, size * 0.7, Color(Color.WHITE, color.a))
	if cross:
		var long: float = size * 5.0 * color.a
		_canvas.draw_line(at - Vector2(long, 0.0), at + Vector2(long, 0.0), Color(color, color.a * 0.7), 1.5)
		_canvas.draw_line(at - Vector2(0.0, long), at + Vector2(0.0, long), Color(color, color.a * 0.7), 1.5)


# Lampo: un disco di luce che si allarga e svanisce, con raggi sottili.
func _flash(center: Vector2, t: float, color: Color) -> void:
	var fade: float = (1.0 - t) * (1.0 - t)
	var radius: float = config.flash_radius * (0.35 + 0.65 * sqrt(t))
	for ring: int in 4:
		var share: float = 1.0 - ring * 0.22
		_canvas.draw_circle(center, radius * share, Color(color, fade * 0.1 * (ring + 1)))
	_canvas.draw_circle(center, radius * 0.18, Color(Color.WHITE, fade * 0.8))
	for k: int in config.flash_rays:
		var angle: float = TAU * k / config.flash_rays + t * 0.6
		var long: float = radius * (1.1 if k % 2 == 0 else 0.7)
		var side: Vector2 = Vector2.from_angle(angle + PI * 0.5) * radius * 0.035
		var tip: Vector2 = center + Vector2.from_angle(angle) * long
		_canvas.draw_colored_polygon(PackedVector2Array([center + side, tip, center - side]), Color(color, fade * 0.55))
