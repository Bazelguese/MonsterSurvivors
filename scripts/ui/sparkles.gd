class_name Sparkles
extends CanvasLayer
## Scintillii in stile Octopath, disegnati sopra il mondo e sotto
## l'interfaccia, con luce che si somma (più chiaro, mai più scuro):
## - in Focus, pulviscolo luminoso che sale attorno al mostro scelto;
## - quando parte una tecnica, un lampo con raggi dove colpisce.
## I punti stanno nel mondo e si proiettano sullo schermo a ogni frame, così
## seguono la camera. Gira a tempo reale. Solo disegno.
## Numeri in data/config/sparkles.tres.

@export var config: SparklesConfig

@onready var _canvas: Control = %Canvas

var _visible: float = 0.0  # 0-1: quanto si vede il pulviscolo
var _focus: bool = false
var _spotlight: int = -1
var _monster_positions: PackedVector2Array = PackedVector2Array()
var _center: Vector2 = Vector2.ZERO  # dove sta il pulviscolo (nel mondo)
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
	for k: int in config.mote_count:
		_respawn(k)
		# Partono a età diverse, così non nascono tutti insieme.
		_mote_age[k] = randf() * config.mote_lifetime


func _process(delta: float) -> void:
	var target: float = 1.0 if _focus and _spotlight >= 0 else 0.0
	_visible = move_toward(_visible, target, delta * config.fade_speed)
	if _spotlight >= 0 and _spotlight < _monster_positions.size():
		_center = _monster_positions[_spotlight]
	if _visible > 0.0:
		for k: int in _motes.size():
			_mote_age[k] += delta
			if _mote_age[k] >= config.mote_lifetime:
				_respawn(k)
			else:
				_motes[k].y += config.mote_rise * delta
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


## Da collegare al segnale spotlight_changed della ruota.
func on_spotlight_changed(monster: int, _reach: float) -> void:
	_spotlight = monster


## Da collegare al segnale monster_positions_changed della squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monster_positions = positions


## Da collegare al segnale technique_launched della squadra: un lampo dove colpisce.
func on_technique_launched(_slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2, _from_queue: bool) -> void:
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
	_motes[k] = Vector3(spot.x, randf() * config.mote_height * 0.6, spot.y)
	_mote_age[k] = 0.0


func _draw() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	if _visible > 0.0:
		for k: int in _motes.size():
			var mote: Vector3 = _motes[k]
			var world: Vector3 = Vector3(_center.x + mote.x, mote.y, _center.y + mote.z)
			if camera.is_position_behind(world):
				continue
			var life: float = _mote_age[k] / config.mote_lifetime
			# Si accende, brilla tremolando, si spegne.
			var glow: float = sin(PI * life) * (0.6 + 0.4 * sin(_mote_age[k] * 9.0 + k * 1.7)) * _visible
			_glint(camera.unproject_position(world), config.mote_size, Color(config.mote_color, glow), k % 5 == 0)
	for k: int in _flash_at.size():
		var t: float = _flash_age[k] / config.flash_seconds
		var center: Vector2 = camera.unproject_position(Vector3(_flash_at[k].x, 0.3, _flash_at[k].y))
		_flash(center, t, _flash_color[k])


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
