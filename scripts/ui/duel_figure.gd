class_name DuelFigure
extends MeshInstance3D
## Una figura del duello col boss: un mostro, il boss o il domatore. È uno
## sprite in piedi sul terreno, rivolto alla camera, con la sua ombra. Tiene la
## posa (dove ha i piedi, quanto è sollevata, piegata, schiacciata) e la
## ricompone a ogni fotogramma, così resta coi piedi a terra anche mentre la
## camera gira. Chi la usa le chiede i movimenti; un movimento nuovo prende il
## posto di quello di prima, partendo da dov'è arrivata.

const ACTOR_SHADER: Shader = preload("res://shaders/duel_actor.gdshader")
const SHADOW_SHADER: Shader = preload("res://shaders/sprite_shadow.gdshader")
## Chi cade: quanto gira (gradi) e quanto scende, in parti della sua altezza.
const FALL_DEGREES: float = 80.0
const FALL_DROP: float = 0.3
const FALL_SECONDS: float = 0.35
const LAND_SQUASH: Vector2 = Vector2(1.14, 0.84)
const LAND_SECONDS: float = 0.14
const FLASH: Color = Color(2.2, 2.2, 2.2)
const JOLT_SECONDS: float = 0.2
const JOLT_BEATS: float = 2.5

## Dove sta a riposo (i piedi).
var home: Vector3 = Vector3.ZERO
## Quanto è alta (il lato del suo quadrato).
var side: float = 1.0
## Quanto corrono i suoi movimenti (1 = normale).
var speed: float = 1.0:
	set(value):
		speed = value
		for tween: Tween in _tweens:
			tween.set_speed_scale(speed)
## Quanto forti sono i lampi (DuelStageConfig.flash_strength).
var flash_strength: float = 1.0

## La posa: piedi, altezza da terra, piega in gradi (attorno ai piedi),
## schiacciamento, il gonfiarsi di una parata, spostamento di lato, quanto è caduta e quanto è sottoterra (0-1).
var feet: Vector3 = Vector3.ZERO
var lift: float = 0.0
var lean: float = 0.0
var squash: Vector2 = Vector2.ONE
var swell: Vector2 = Vector2.ONE
var jolt: float = 0.0
var fallen: float = 0.0
var depth: float = 0.0
## La forma a riposo: il boss a terra resta schiacciato.
var rest_squash: Vector2 = Vector2.ONE

var _view: Basis = Basis.IDENTITY
var _shadow: MeshInstance3D
var _tweens: Array[Tween] = []
var _motion: Tween
## Un movimento per ogni stato che cambia (steso, sottoterra).
var _states: Dictionary = {}
var _dimming: Tween
var _tint: Color = Color.WHITE


## Costruisce la figura coi piedi in ground. mirrored = specchiata.
func setup(texture: Texture2D, height: float, ground: Vector3, mirrored: bool, config: DuelStageConfig) -> void:
	home = ground
	feet = ground
	flash_strength = config.flash_strength
	mesh = QuadMesh.new()
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = ACTOR_SHADER
	material_override = material
	var shade: ShaderMaterial = ShaderMaterial.new()
	shade.shader = SHADOW_SHADER
	shade.render_priority = -1
	shade.set_shader_parameter(&"use_sprite", true)
	shade.set_shader_parameter(&"shadow_reach", config.shadow_reach)
	shade.set_shader_parameter(&"shadow_color", config.shadow_color)
	TerrainData.teach(null, shade)
	_shadow = MeshInstance3D.new()
	_shadow.name = "Shadow"
	_shadow.mesh = mesh
	_shadow.material_override = shade
	# L'ombra finisce lontano dalla forma da cui nasce: senza margine Godot la
	# toglierebbe quando la forma esce dallo schermo.
	_shadow.extra_cull_margin = 8.0
	add_child(_shadow)
	show_sprite(texture, height, mirrored)
	set_tint(Color.WHITE)


## Cambia disegno (e altezza): anche nell'ombra, che ha la stessa forma.
func show_sprite(texture: Texture2D, height: float, mirrored: bool) -> void:
	side = height
	(mesh as QuadMesh).size = Vector2(height, height)
	for part: MeshInstance3D in [self, _shadow]:
		var material: ShaderMaterial = part.material_override as ShaderMaterial
		material.set_shader_parameter(&"sprite", texture)
		material.set_shader_parameter(&"flip", mirrored)
	pose()


## Si gira verso la camera.
func face(tilt: float, turn: float) -> void:
	_view = CameraConfig.sprite_basis(tilt, turn)
	var shade: ShaderMaterial = _shadow.material_override as ShaderMaterial
	shade.set_shader_parameter(&"view_tilt", Vector2(sin(deg_to_rad(tilt)), cos(deg_to_rad(tilt))))
	shade.set_shader_parameter(&"view_turn", Vector2(sin(deg_to_rad(turn)), cos(deg_to_rad(turn))))
	pose()


func _process(_delta: float) -> void:
	pose()


## Mette la figura nella posa di adesso.
func pose() -> void:
	var size: Vector2 = squash * swell * rest_squash
	var leaning: Basis = _view * Basis(Vector3.BACK, deg_to_rad(lean))
	var standing: Vector3 = leaning.y * (side * 0.5 * size.y)
	var lying: Vector3 = _view.y * (side * (0.5 - FALL_DROP))
	var turned: Basis = leaning * Basis(Vector3.BACK, deg_to_rad(FALL_DEGREES * fallen))
	transform = Transform3D(turned.scaled_local(Vector3(size.x, size.y, 1.0)),
			feet + standing.lerp(lying, fallen) + Vector3.UP * lift - _view.y * (side * depth) + _view.x * jolt)


## Il centro della figura quando è al suo posto: lì vanno anelli e scoppi.
func middle() -> Vector3:
	return home + _view.y * (side * 0.5 * rest_squash.y)


## In cima alla figura, al suo posto.
func top() -> Vector3:
	return home + _view.y * (side * rest_squash.y)


# --- Movimenti ---

## Subito al suo posto, ferma e dritta.
func snap_home() -> void:
	_start().kill()
	feet = home
	lift = 0.0
	pose()


## Un salto fino al suo posto (home), alto height.
func hop_home(height: float, seconds: float) -> void:
	var from: Vector3 = feet
	var from_lift: float = lift
	var motion: Tween = _start()
	motion.tween_method(func(share: float) -> void:
		feet = from.lerp(home, smoothstep(0.0, 1.0, share))
		lift = from_lift * (1.0 - share) + height * 4.0 * share * (1.0 - share)
		var stretch: float = sin(PI * share)
		squash = Vector2(1.0 - 0.08 * stretch, 1.0 + 0.1 * stretch), 0.0, 1.0, seconds)
	_land(motion)


## Striscia fino al suo posto (chi è steso non salta).
func slide_home(seconds: float) -> void:
	var from: Vector3 = feet
	_start().tween_method(func(share: float) -> void: feet = from.lerp(home, share), 0.0, 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


## Carica, scatta fino a reach, colpisce e torna al suo posto.
func strike(reach: Vector3, charge: float, dash: float, back: float) -> void:
	var from: Vector3 = feet
	var from_lift: float = lift
	var away: Vector3 = (from - reach).normalized() * 0.35
	var motion: Tween = _start()
	if charge > 0.0:
		motion.tween_method(func(share: float) -> void:
			feet = from + away * share
			lift = from_lift * (1.0 - share)
			lean = 7.0 * share
			squash = Vector2(1.0 + 0.12 * share, 1.0 - 0.18 * share), 0.0, 1.0, charge).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		away = Vector3.ZERO
	motion.tween_method(func(share: float) -> void:
		feet = (from + away).lerp(reach, share)
		lift = 0.0
		var rush: float = sin(PI * share)
		lean = lerpf(7.0 if charge > 0.0 else 0.0, -9.0, share)
		squash = Vector2(1.0 + 0.22 * rush, 1.0 - 0.12 * rush), 0.0, 1.0, dash).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	motion.tween_interval(0.08)
	motion.tween_method(func(share: float) -> void:
		feet = reach.lerp(home, smoothstep(0.0, 1.0, share))
		lift = 0.5 * 4.0 * share * (1.0 - share)
		lean = -9.0 * (1.0 - share)
		squash = Vector2.ONE, 0.0, 1.0, back)
	_land(motion)


## Un passo di lato e ritorno (una schivata, il boss che si fa avanti).
func lunge(offset: Vector3, out: float, back: float) -> void:
	var from: Vector3 = feet
	var motion: Tween = _start()
	motion.tween_method(func(share: float) -> void: feet = from.lerp(home + offset, share), 0.0, 1.0, out).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_method(func(share: float) -> void: feet = (home + offset).lerp(home, share), 0.0, 1.0, back).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


## Si raccoglie prima di una mossa di sostegno.
func gather(seconds: float) -> void:
	var motion: Tween = _start()
	motion.tween_method(func(share: float) -> void: squash = Vector2(1.0 + 0.12 * share, 1.0 - 0.16 * share), 0.0, 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_come_back(motion, seconds)


## Si alza in tutta la sua altezza e resta così (il boss che si prepara), poi
## lunge o hop_home lo riportano alla sua forma.
func rear_up(seconds: float) -> void:
	var motion: Tween = _start()
	motion.tween_method(func(share: float) -> void:
		squash = Vector2(1.0 - 0.07 * share, 1.0 + 0.12 * share)
		lean = -3.0 * share, 0.0, 1.0, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_come_back(motion, seconds)


## Si gonfia per un attimo (la parata), senza fermare quello che stava facendo.
func bounce() -> void:
	var motion: Tween = _run()
	motion.tween_property(self, ^"swell", Vector2(1.25, 0.85), 0.05)
	motion.tween_property(self, ^"swell", Vector2.ONE, 0.15)


## Cambia la forma a riposo: il boss che va a terra, si rialza o svanisce.
func settle(shape: Vector2, seconds: float) -> void:
	_run().tween_property(self, ^"rest_squash", shape, seconds).set_trans(Tween.TRANS_BACK if shape.y > 0.2 else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if shape.y > 0.2 else Tween.EASE_IN)


func fall() -> void:
	var from: Vector3 = feet
	var from_lift: float = lift
	_start().tween_method(func(share: float) -> void:
		feet = from.lerp(home, share)
		lift = from_lift * (1.0 - share), 0.0, 1.0, FALL_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_change_state(^"fallen", 1.0, FALL_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func rise() -> void:
	_come_back(_start(), 0.3)
	_change_state(^"fallen", 0.0, 0.3)


## Va sottoterra (e sparisce) o ne esce.
func dig(under: bool) -> void:
	if not under:
		visible = true
	_come_back(_start(), 0.25)
	_change_state(^"depth", 1.0 if under else 0.0, 0.25)
	if under:
		(_states[^"depth"] as Tween).tween_property(self, ^"visible", false, 0.0)


## Un sobbalzo di lato (colpo preso), senza fermare quello che stava facendo.
func shake(amount: float, delay: float) -> void:
	var motion: Tween = _run()
	motion.tween_interval(delay)
	motion.tween_method(func(share: float) -> void: jolt = amount * (1.0 - share) * sin(share * JOLT_BEATS * TAU), 0.0, 1.0, JOLT_SECONDS)


## Un lampo di colore, poi torna com'era.
func flash(delay: float, color: Color = FLASH) -> void:
	var material: ShaderMaterial = material_override as ShaderMaterial
	material.set_shader_parameter(&"flash_color", Vector3(color.r, color.g, color.b))
	var light_up: Callable = func(amount: float) -> void: material.set_shader_parameter(&"flash", amount)
	var motion: Tween = _run()
	motion.tween_interval(delay)
	motion.tween_method(light_up, 0.0, 0.85 * flash_strength, 0.03)
	motion.tween_method(light_up, 0.85 * flash_strength, 0.0, 0.2)


## La tinta della figura, subito o in seconds secondi.
func set_tint(tint: Color, seconds: float = 0.0) -> void:
	if _dimming != null and _dimming.is_valid():
		_dimming.kill()
	if seconds <= 0.0 or not is_inside_tree():
		_show_tint(tint)
		return
	_dimming = _run()
	_dimming.tween_method(_show_tint, _tint, tint, seconds)


func _show_tint(tint: Color) -> void:
	_tint = tint
	(material_override as ShaderMaterial).set_shader_parameter(&"tint", tint)


# Un movimento nuovo al posto di quello in corso.
func _start() -> Tween:
	if _motion != null and _motion.is_valid():
		_motion.kill()
	lean = 0.0
	squash = Vector2.ONE
	_motion = _run()
	return _motion


# In piedi o stesa, sopra o sotto terra: va fino in fondo anche se intanto
# comincia un altro movimento (la talpa esce e colpisce nello stesso istante).
func _change_state(what: NodePath, value: float, seconds: float) -> PropertyTweener:
	if _states.has(what) and (_states[what] as Tween).is_valid():
		(_states[what] as Tween).kill()
	_states[what] = _run()
	return (_states[what] as Tween).tween_property(self, what, value, seconds)


# Intanto torna al suo posto, se il movimento di prima l'aveva lasciata lontana.
func _come_back(motion: Tween, seconds: float) -> void:
	motion.parallel().tween_property(self, ^"feet", home, seconds)
	motion.parallel().tween_property(self, ^"lift", 0.0, seconds)


func _run() -> Tween:
	_tweens = _tweens.filter(func(old: Tween) -> bool: return old.is_valid())
	var tween: Tween = create_tween()
	tween.set_speed_scale(speed)
	_tweens.append(tween)
	return tween


func _land(motion: Tween) -> void:
	motion.tween_method(func(share: float) -> void: squash = LAND_SQUASH.lerp(Vector2.ONE, share), 0.0, 1.0, LAND_SECONDS)
