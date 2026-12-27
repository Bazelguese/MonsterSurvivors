class_name PadroneModel
extends Node3D
## Il Padrone (tools/padrone_model.py lo sforna in art/padrone/): una bestia che porta addosso la faccia,
## il cappotto e la sciarpa del suo padrone. Sono due corpi con le stesse ossa, e se ne vede uno per
## volta: in piedi e incappucciato (UPRIGHT), a quattro zampe con la faccia che pende (CRAWLING).
## I movimenti li chiede chi lo usa (order, hit, walk, run, fall, rise, split, die): quelli che finiscono
## tornano da soli a fermo, tranne la caduta (resta a terra) e la fine. split() è metà vita: si strappa la
## faccia, cade in avanti, e mentre tocca terra cambia corpo sotto una nuvola di brandelli.
## Va col tempo di chi lo usa (on_sim_speed_changed). Numeri: data/config/padrone_model.tres.

## Ha cominciato un movimento.
signal started(movement: StringName)
## Ha cambiato corpo, a metà vita.
signal swapped()
## Cadendo ha toccato terra.
signal touched_down()

enum Form { UPRIGHT, CRAWLING }

@export var config: PadroneModelConfig
@export var shade_config: SpriteShadeConfig
@export var upright_scene: PackedScene
@export var upright_cloth: Texture2D
@export var crawling_scene: PackedScene
@export var crawling_cloth: Texture2D
@export var body_shader: Shader
@export var shadow_shader: Shader

const IDLE: StringName = &"idle"
const WALK: StringName = &"walk"
const RUN: StringName = &"run"
const ORDER: StringName = &"order"
const SMOOTH: StringName = &"smooth"
const HIT: StringName = &"hit"
const FALL: StringName = &"fall"
const DOWNED: StringName = &"downed"
const RISE: StringName = &"rise"
const TEAR: StringName = &"tear"
const LAND: StringName = &"land"
const DIE: StringName = &"die"
const LOOPING: Array[StringName] = [IDLE, WALK, RUN, DOWNED]
const LIT: Array[StringName] = [&"light_from", &"tone_dark", &"tone_middle", &"tone_light", &"steps", &"rim_color", &"rim_strength", &"rim_from", &"eye_boost"]

var form: Form = Form.UPRIGHT

var _bodies: Array[Node3D] = []
var _players: Array[AnimationPlayer] = []
var _meshes: Array[MeshInstance3D] = []
var _bones: Array[Skeleton3D] = []
var _paints: Array[ShaderMaterial] = []
var _shadows: Array[ShaderMaterial] = []
var _sim_speed: float = 1.0
var _movement: StringName = IDLE
## Da quanto dura il movimento in corso, e a che velocità va.
var _since: float = 0.0
var _rate: float = 1.0
var _shreds: PadroneShreds


func _ready() -> void:
	_dress(upright_scene, upright_cloth)
	_dress(crawling_scene, crawling_cloth)
	shade(&"shadow_reach", shade_config.shadow_reach)
	shade(&"shadow_color", shade_config.shadow_color)
	scale = Vector3.ONE * config.size
	_shreds = PadroneShreds.new()
	add_child(_shreds)
	set_form(form)


func _dress(scene: PackedScene, cloth: Texture2D) -> void:
	var body: Node3D = scene.instantiate() as Node3D
	add_child(body)
	var player: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for movement: StringName in LOOPING:
		if player.has_animation(movement):
			player.get_animation(movement).loop_mode = Animation.LOOP_LINEAR
	var shadow: ShaderMaterial = ShaderMaterial.new()
	shadow.shader = shadow_shader
	shadow.render_priority = -1
	var paint_on: ShaderMaterial = ShaderMaterial.new()
	paint_on.shader = body_shader
	paint_on.next_pass = shadow
	paint_on.set_shader_parameter(&"cloth", cloth)
	for what: StringName in LIT:
		paint_on.set_shader_parameter(what, config.get(what))
	var mesh: MeshInstance3D = body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	mesh.material_override = paint_on
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Ossa e ombra lo portano fuori da dov'è nato: senza margine sparirebbe ai bordi dello schermo.
	mesh.extra_cull_margin = 10.0
	_bodies.append(body)
	_players.append(player)
	_meshes.append(mesh)
	_bones.append(body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	_paints.append(paint_on)
	_shadows.append(shadow)


func _process(delta: float) -> void:
	advance(delta * _sim_speed)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Avanti di tanti secondi: lo chiama lui a ogni fotogramma, o una prova che lo muove a passi.
func advance(seconds: float) -> void:
	_shreds.advance(seconds)
	var left: float = seconds
	while left > 0.0:
		var rest: float = INF if _movement in LOOPING else maxf(length_of(_movement) - _since, 0.0)
		var step: float = minf(left, rest)
		var bursts: float = length_of(_movement) - config.shreds_lead
		var tears: bool = _movement == TEAR and _since < bursts and _since + step >= bursts
		var fell: bool = _movement == FALL and _since < fall_seconds() and _since + step >= fall_seconds()
		_players[form].advance(step * _rate)
		_since += step
		left -= step
		if tears:
			burst()
		if fell:
			touched_down.emit()
		if _movement == DIE:
			dim(smoothstep(config.eyes_from, config.eyes_from + config.eyes_fade, _since))
		if left <= 0.0 or not _move_on():
			return


# Il movimento è finito: comincia quello dopo. Falso se deve restare lì.
func _move_on() -> bool:
	match _movement:
		DIE:
			return false
		FALL:
			_start(DOWNED)
		TEAR:
			_swap()
		_:
			_start(IDLE)
	return true


## Cambia corpo di colpo.
func set_form(which: Form) -> void:
	form = which
	for k: int in _bodies.size():
		_bodies[k].visible = k == which
	dim(0.0)
	play(IDLE)


## Comincia un movimento di colpo, da quel secondo.
func play(movement: StringName, at: float = 0.0) -> void:
	_start(movement, 0.0)
	_since = at
	_players[form].seek(at, true)


func _start(movement: StringName, blend: float = -1.0, rate: float = 1.0) -> void:
	_movement = movement
	_since = 0.0
	_rate = rate
	var player: AnimationPlayer = _players[form]
	if blend < 0.0:
		blend = config.blends.get(movement, config.blend_seconds)
	if player.current_animation == movement:
		player.seek(0.0)
	player.play(movement, blend)
	started.emit(movement)


## Dà l'ordine, e nessuno arriva. Solo in piedi.
func order() -> void:
	if form == Form.UPRIGHT:
		_start(ORDER)


## Si liscia la faccia di lui. Solo in piedi.
func smooth() -> void:
	if form == Form.UPRIGHT:
		_start(SMOOTH)


## Un colpo preso. Non interrompe la caduta, la metà vita e la fine, e due colpi vicini fanno un sobbalzo solo.
func hit() -> void:
	if _movement in [FALL, DOWNED, TEAR, LAND, DIE] or (_movement == HIT and _since < config.hit_rest_seconds):
		return
	_start(HIT)


## Cammina, o corre, a tante unità al secondo del gioco: i piedi non pattinano. Zero = si ferma.
func walk(speed: float) -> void:
	_stride(WALK, speed, config.walk_way.y if form == Form.CRAWLING else config.walk_way.x)


## Corre solo a quattro zampe.
func run(speed: float) -> void:
	if form == Form.UPRIGHT:
		return
	_stride(RUN, speed, config.run_way)


func _stride(movement: StringName, speed: float, way: float) -> void:
	if speed <= 0.0:
		if _movement == movement:
			_start(IDLE)
		return
	var rate: float = speed / own_speed(movement, way)
	if _movement == movement:
		_rate = rate
	else:
		_start(movement, -1.0, rate)


## A quante unità al secondo del gioco va il passo com'è stato scritto.
func own_speed(movement: StringName, way: float) -> float:
	return way * config.size / length_of(movement)


func walk_speed() -> float:
	return own_speed(WALK, config.walk_way.y if form == Form.CRAWLING else config.walk_way.x)


func run_speed() -> float:
	return own_speed(RUN, config.run_way)


## Cade e resta a terra, finché non gli si dice rise().
func fall() -> void:
	_start(FALL)


func fall_seconds() -> float:
	return config.fall_at.y if form == Form.CRAWLING else config.fall_at.x


func rise() -> void:
	_start(RISE)


## Metà vita. Se è già a quattro zampe non fa niente.
func split() -> void:
	if form == Form.UPRIGHT:
		_start(TEAR)


## La fine, a quattro zampe: resta accucciato ad aspettare un ordine, con gli occhi spenti.
func die() -> void:
	if form == Form.UPRIGHT:
		_swap()
	_start(DIE)


## Da capo: in piedi, intero, fermo.
func reset() -> void:
	set_form(Form.UPRIGHT)


func current_movement() -> StringName:
	return _movement


func is_down() -> bool:
	return _movement in [FALL, DOWNED]


func movements() -> PackedStringArray:
	return _players[form].get_animation_list()


func length_of(movement: StringName) -> float:
	return _players[form].get_animation(movement).length


# Il corpo di prima sparisce e compare l'altro, nello stesso punto e quasi nella stessa posa.
func _swap() -> void:
	set_form(Form.CRAWLING)
	_start(LAND, 0.0)
	swapped.emit()


## Quanto sono spenti gli occhi (0-1).
func dim(share: float) -> void:
	paint(&"eye_boost", config.eye_boost * (1.0 - share))


## Un numero dello shader, per tutti e due i corpi.
func paint(what: StringName, value: Variant) -> void:
	for one: ShaderMaterial in _paints:
		one.set_shader_parameter(what, value)


func shade(what: StringName, value: Variant) -> void:
	for one: ShaderMaterial in _shadows:
		one.set_shader_parameter(what, value)


## Le ossa del corpo che si vede.
func bones() -> Skeleton3D:
	return _bones[form]


## Dove sta un osso adesso, nel mondo.
func bone_place(bone: String) -> Vector3:
	return (bones().global_transform * bones().get_bone_global_pose(bones().find_bone(bone))).origin


func body_mesh() -> Mesh:
	return _meshes[form].mesh


## Il corpo che si vede, chi ne muove le ossa, e il suo colore: servono a chi lo comanda da fuori (PadroneFighter).
func mesh_view() -> MeshInstance3D:
	return _meshes[form]


func player() -> AnimationPlayer:
	return _players[form]


## I brandelli del cappotto che volano via.
func burst() -> void:
	_shreds.burst(to_local(bone_place("chest")), config.shreds, config.shred_color, config.scarf_color)


## Solo loro vanno avanti: i movimenti li muove chi lo comanda.
func advance_shreds(seconds: float) -> void:
	_shreds.advance(seconds)


## Il rilievo su cui sta: l'ombra ci si posa sopra.
func teach(terrain: TerrainData) -> void:
	for one: ShaderMaterial in _shadows:
		TerrainData.teach(terrain, one)
