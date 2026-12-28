class_name ReturnFigure
extends Node3D
## Un élite battuto che torna piccolo: brandelli di corruzione, la sagoma chiara che scende di stadio, il
## piccolo che aspetta, esulta, corre dal domatore o scappa libero. La muove EliteReturn, col tempo del gioco.

signal sound_wanted(sound: SoundData)

enum Step { SHED, CHANGE, WAIT, GREET, JOIN, FLEE, GONE }

const SHRED: Shader = preload("res://shaders/return_shred.gdshader")
## In quanti secondi una sagoma prende il posto dell'altra, e quanto si gonfia chi arriva.
const SWAP: float = 0.12
const PULSE: float = 0.08
## Quando salta nel gesto "joy", in parti del gesto.
const HOP: Vector2 = Vector2(0.18, 0.75)
## Quanto spazio c'è fra un corpo e l'altro mentre si danno il cambio.
const BEHIND: float = -0.02

var config: EliteReturnConfig
var shade_config: SpriteShadeConfig
var terrain: TerrainData
var map_shape: MapShape

var _step: Step = Step.SHED
var _time: float = 0.0
var _monster: MonsterData
var _stages: PackedInt32Array = PackedInt32Array()
var _bodies: Array[RigBody] = []
var _skins: Array[ShaderMaterial] = []
var _shades: Array[ShaderMaterial] = []
# Il lato del disegno e quanto è alta la figura, stadio per stadio.
var _sides: PackedFloat32Array = PackedFloat32Array()
var _talls: PackedFloat32Array = PackedFloat32Array()
var _turner: Node3D
var _shreds: ShaderMaterial
var _feet: Vector2 = Vector2.ZERO
var _center: Vector2 = Vector2.ZERO
var _at: Vector2 = Vector2.ZERO
var _lying: float = 0.0
var _right: bool = false
var _swaps: int = 0
var _since_swap: float = 9.0
var _awake: float = -1.0
var _tilt: float = 45.0
var _turn: float = 0.0
var _floats: bool = false


func begin(kind: EnemyData, to_stage: int, feet: Vector2, center: Vector2, side: float, looks_right: bool) -> void:
	_monster = kind.monster
	_feet = feet
	_center = center
	_at = feet
	_right = looks_right
	# Steso: i piedi restano dove sono e il corpo va dalla parte di center (come nell'orda).
	_lying = -PI * 0.5 * signf((center - feet).dot(_across()))
	for stage: int in range(kind.stage - 1, to_stage - 1, -1):
		_stages.append(stage)
		_sides.append(side if _stages.size() == 1 else _monster.stages[stage].sprite_size)
	_floats = _monster.stages[to_stage].floats
	_turner = Node3D.new()
	add_child(_turner)
	_add_shreds(_monster.rig_at(_stages[0]), side)
	_place()


## Un passo del gioco. tamer = dov'è il domatore.
func step(delta: float, tamer: Vector2) -> void:
	# Un corpo per fotogramma: farli tutti insieme si sentirebbe.
	if _bodies.size() < _stages.size():
		_build_next()
	if delta <= 0.0:
		return
	_time += delta
	_since_swap += delta
	_shreds.set_shader_parameter(&"clock", _shred_time() + delta)
	match _step:
		Step.CHANGE:
			_change()
		Step.WAIT:
			_look_at(tamer)
			if _body().clip != _clip("flinch"):
				_rest("stand" if _at.distance_to(tamer) < config.near else "tired")
		Step.JOIN:
			_run(tamer - _at, config.join_speed, delta)
			if _at.distance_to(tamer) < 0.7 or _time > config.join_seconds:
				_fade(1.0)
			else:
				_fade(1.0 - (_at.distance_to(tamer) - 0.7) / (config.join_speed * config.fade_seconds))
		Step.FLEE:
			_leave(tamer, delta)
	if _awake >= 0.0:
		_color(delta)
	if _step != Step.GONE:
		for body: RigBody in _bodies:
			if body.visible:
				body.move_on(delta)
	_place()


## L'orda non lo disegna più: da adesso è una sagoma chiara.
func change() -> void:
	while _bodies.size() < _stages.size():
		_build_next()
	_step = Step.CHANGE
	_time = 0.0
	_bodies[0].visible = true
	_change()
	_place()


## È piccolo: tornano i colori, si scuote, e aspetta.
func wake() -> void:
	_step = Step.WAIT
	_time = 0.0
	_awake = 0.0
	_at = _center
	_lying = 0.0
	_swaps = _stages.size() - 1
	for k: int in _bodies.size():
		_bodies[k].visible = k == _swaps
		_bodies[k].scale = _scale_of(k, 1.0)
		_bodies[k].position = Vector3.ZERO
	_body().play(_clip("flinch"), 0.1)
	sound_wanted.emit(config.wake_sound)
	_place()


## Il patto è fatto: esulta.
func greet() -> void:
	_step = Step.GREET
	_time = 0.0
	_body().play(_clip("joy"), 0.1)


## Va in riserva: corre dal domatore.
func join() -> void:
	_step = Step.JOIN
	_time = 0.0


## Nessuno l'ha preso: saluta e se ne va, libero.
func flee() -> void:
	if _step == Step.SHED or _step == Step.CHANGE:
		_step = Step.GONE
		return
	_step = Step.FLEE
	_time = 0.0
	_body().play(_clip("joy"), 0.1)


func is_gone() -> bool:
	return _step == Step.GONE


## Resta allo stadio con cui arriva in squadra.
func stays_grown() -> bool:
	return _stages[-1] > 0


func face(tilt: float, turn: float) -> void:
	_tilt = tilt
	_turn = turn
	global_basis = CameraConfig.sprite_basis(tilt, turn)
	for shade: ShaderMaterial in _shades:
		if shade != null:
			SpriteShadeConfig.set_tilt(shade, tilt)
			SpriteShadeConfig.set_turn(shade, turn)


# --- Per le prove ---

func step_now() -> Step:
	return _step


func shown_stage() -> int:
	return _stages[_swaps]


func place() -> Vector2:
	return _at


## Quanto è alta adesso la figura (unità).
func tall() -> float:
	return _talls[_swaps] * _body().scale.y / _sides[_swaps]


# --- La sagoma ---

func _change() -> void:
	var share: float = clampf(_time / config.change_seconds, 0.0, 1.0)
	var beats: PackedFloat32Array = config.beats(_stages.size() - 1)
	while _swaps < beats.size() and share >= beats[_swaps]:
		if _swaps < config.notes.size():
			sound_wanted.emit(config.notes[_swaps])
		_swaps += 1
		_since_swap = 0.0
	var shrunk: float = smoothstep(0.0, 0.92, share)
	var tall_now: float = lerpf(_talls[0], _final_tall(), shrunk)
	var swap: float = clampf(_since_swap / SWAP, 0.0, 1.0)
	for k: int in _bodies.size():
		var stays: bool = k == _swaps
		_bodies[k].visible = stays or (k == _swaps - 1 and swap < 1.0)
		if not _bodies[k].visible:
			continue
		_skins[k].set_shader_parameter(&"lit", 1.0)
		var size: float = tall_now / _talls[k] * (1.0 + PULSE * exp(-_since_swap * 10.0) if stays else 1.0 - 0.35 * swap)
		_bodies[k].scale = _scale_of(k, size)
		_bodies[k].position = Vector3(0.0, (tall_now - _talls[k] * size) * 0.5, 0.0 if stays else BEHIND)
	# Intanto si rimette in piedi, dov'era il corpo steso.
	var up: float = smoothstep(0.08, 0.85, share)
	_at = _feet.lerp(_center, up)
	_turner.rotation.z = _lying * (1.0 - up)
	_turner.position.y = _sides[0] * Horde.LYING_LIFT * absf(sin(_turner.rotation.z))


# Chi è l'ultimo ha già la misura che avrà in squadra; un élite che non scende di stadio, la prende qui.
func _final_tall() -> float:
	var last: int = _stages.size() - 1
	return _talls[last] * _monster.stages[_stages[last]].sprite_size / _sides[last]


func _scale_of(k: int, size: float) -> Vector3:
	var side: float = _sides[k] * size
	if _awake >= 0.0:
		side = _monster.stages[_stages[k]].sprite_size * size
	# Le ossa sono scritte col muso a sinistra.
	return Vector3(-side if _right else side, side, side)


# I colori tornano dal cuore.
func _color(delta: float) -> void:
	_awake += delta
	var share: float = _awake / config.wake_seconds
	var skin: ShaderMaterial = _skins[_swaps]
	skin.set_shader_parameter(&"back", clampf(share, 0.001, 1.0))
	if _shades[_swaps] != null and _step in [Step.WAIT, Step.GREET]:
		_shades[_swaps].set_shader_parameter(&"gone", 1.0 - clampf(share, 0.0, 1.0))
	if share >= 1.0:
		_awake = INF
		skin.set_shader_parameter(&"lit", 0.0)
		skin.set_shader_parameter(&"back", 0.0)


# --- Il piccolo ---

func _leave(tamer: Vector2, delta: float) -> void:
	var hello: float = _body().clip_seconds(_clip("joy"))
	if _time < hello and _body().clip == _clip("joy"):
		_look_at(tamer)
		return
	_run(_at - tamer, config.flee_speed, delta)
	var left: float = hello + config.flee_seconds - _time
	_fade(1.0 - left / config.fade_seconds)


func _run(way: Vector2, speed: float, delta: float) -> void:
	var to: Vector2 = _at + (way.normalized() if way.length() > 0.01 else Vector2.RIGHT) * speed * delta
	_at = map_shape.stepped(_at, to, _floats) if map_shape != null else to
	_look_at(_at + way)
	var gait: StringName = _clip("gallop")
	_rest("gallop")
	_body().pace = clampf(speed / _body().ground_speed(gait, _talls[_swaps]), 0.5, 2.0)


# share: da 0 (si vede) a 1 (sparito).
func _fade(share: float) -> void:
	_skins[_swaps].set_shader_parameter(&"gone", clampf(share, 0.0, 1.0))
	if _shades[_swaps] != null:
		_shades[_swaps].set_shader_parameter(&"gone", clampf(share, 0.0, 1.0))
	if share >= 1.0:
		_step = Step.GONE


func _rest(role: String) -> void:
	if _body().clip != _clip(role):
		_body().pace = 1.0
		_body().play(_clip(role), 0.18)


func _look_at(where: Vector2) -> void:
	var side: float = (where - _at).dot(_across())
	if absf(side) > 0.15 and (side > 0.0) != _right:
		_right = side > 0.0
		_body().scale.x = -_body().scale.x


func _across() -> Vector2:
	return Vector2(global_basis.x.x, global_basis.x.z).normalized()


# --- I pezzi ---

func _body() -> RigBody:
	return _bodies[_swaps]


func _clip(role: String) -> StringName:
	var roles: Dictionary = _body().data.roles
	return StringName(roles.get(role, roles["stand"]) as String)


func _build_next() -> void:
	var k: int = _bodies.size()
	var rig: RigData = _monster.rig_at(_stages[k])
	var skin: ShaderMaterial = EvolutionView.make_skin(rig, config.cream, config.gold)
	var shade: ShaderMaterial = EvolutionView.make_shade(rig, shade_config, terrain, _tilt, TerrainData.ground(terrain, _center).y)
	if shade != null:
		SpriteShadeConfig.set_turn(shade, _turn)
		shade.set_shader_parameter(&"gone", 1.0)
	_skins.append(skin)
	_shades.append(shade)
	_talls.append(EvolutionCast.figure_size(rig, _sides[k]).y)
	var body: RigBody = EvolutionView.add_body(_turner, rig, skin, shade)
	_bodies.append(body)
	body.scale = _scale_of(k, 1.0)
	body.visible = false
	body.clip_ended.connect(_on_clip_ended.bind(k))
	body.play(StringName(rig.roles["stand"] as String), 0.0)


func _on_clip_ended(_named: StringName, k: int) -> void:
	if k == _swaps and _step in [Step.WAIT, Step.GREET]:
		_rest("stand")


func _place() -> void:
	global_position = TerrainData.ground(terrain, _at)
	if _step == Step.GONE or _bodies.size() <= _swaps:
		return
	if _shades[_swaps] != null:
		_shades[_swaps].set_shader_parameter(&"feet_height", global_position.y)
	if _step != Step.CHANGE and _step != Step.SHED:
		var lift: float = 0.0
		if _body().clip == _clip("joy") and _clip("joy") != _clip("stand"):
			var share: float = inverse_lerp(HOP.x, HOP.y, _body().clip_time / _body().clip_seconds(_clip("joy")))
			if share > 0.0 and share < 1.0:
				lift = 4.0 * share * (1.0 - share) * config.jump * _talls[_swaps]
		_turner.rotation.z = 0.0
		_turner.position.y = 0.0
		_body().position.y = lift


func _shred_time() -> float:
	return _shreds.get_shader_parameter(&"clock")


# I brandelli nascono sul corpo steso, sparsi, e salgono via.
func _add_shreds(rig: RigData, side: float) -> void:
	_shreds = ShaderMaterial.new()
	_shreds.shader = SHRED
	_shreds.set_shader_parameter(&"clock", 0.0)
	_shreds.set_shader_parameter(&"seconds", config.shed_seconds)
	_shreds.set_shader_parameter(&"tall", side)
	_shreds.set_shader_parameter(&"color", config.shred_color)
	_shreds.set_shader_parameter(&"edge", config.shred_edge)
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	many.mesh = quad
	many.instance_count = config.shred_count
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	var lying: Transform3D = Transform3D(Basis(Vector3.BACK, _lying), Vector3(0.0, side * Horde.LYING_LIFT, 0.0))
	for k: int in config.shred_count:
		var point: Vector3 = rig.points[dice.randi() % rig.points.size()] / rig.picture_size
		var x: float = (point.x - 0.5) * (-1.0 if _right != rig.flipped else 1.0)
		var from: Vector3 = lying * (Vector3(x, 1.0 - point.y, 0.0) * side) + Vector3(0.0, 0.0, 0.05)
		many.set_instance_transform(k, Transform3D(Basis.IDENTITY, from))
		many.set_instance_custom_data(k, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.multimesh = many
	view.material_override = _shreds
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.extra_cull_margin = 4.0
	add_child(view)
