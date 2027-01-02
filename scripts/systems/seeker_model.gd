class_name SeekerModel
extends Node3D
## Il Cercatore (tools/seeker_model.py lo sforna in art/seeker/): un domatore che ha mangiato la sua creatura
## per non perderla, e la cerca con la testa nella propria pancia. È un corpo solo: la testa c'è davvero, in
## fondo al buio, e dopo metà vita sta fuori.
## I movimenti li chiede chi lo usa (strike, hit, walk, fall, rise, split, seek, emerge, die) coi nomi di prima di
## metà vita: dopo, da solo, usa quelli che cominciano per out_. Finiti, tornano a fermo; la caduta resta a terra.
## Va col tempo di chi lo usa (on_sim_speed_changed). Numeri: data/config/seeker_model.tres.

## Ha cominciato un movimento.
signal started(movement: StringName)
## Un colpo arriva adesso: quale, e il quanto-esimo dello stesso movimento.
signal landed(movement: StringName, which: int)
## Cadendo ha toccato terra.
signal touched_down()
## La testa è uscita, o è tornata dentro.
signal turned_out(outside: bool)

enum Form { SEARCHING, FOUND }

@export var config: SeekerModelConfig
@export var shade_config: SpriteShadeConfig
@export var body_scene: PackedScene
@export var cloth: Texture2D
@export var body_shader: Shader
@export var shadow_shader: Shader

const CALM: StringName = &"calm"
const OUT: StringName = &"out"
const HIT: StringName = &"hit"
const FALL: StringName = &"fall"
const DOWNED: StringName = &"downed"
const RISE: StringName = &"rise"
const WALK: StringName = &"walk"
const SPLIT: StringName = &"split"
const BACK: StringName = &"back"
const EMERGE: StringName = &"emerge"
const DIE: StringName = &"die"
const AFTER: String = "out_"
const READY: String = "ready_"
const LIT: Array[StringName] = [&"light_from", &"tone_dark", &"tone_middle", &"tone_light", &"steps", &"rim_color", &"rim_strength", &"rim_from", &"eye_boost", &"gut_dark"]
## Ossa senza pelle: dov'è la pancia, e dove sta chi ha preso.
const GUT: String = "gut"
const PREY: String = "prey"
const UNWIND: String = "unwind"
const BEASTS: int = 10
## Il davanti della faccia, misurato sull'osso della testa (tools/seeker_body.py).
const FACE: Vector3 = Vector3(0.0, 0.777, 0.629)
## Chi gira quando si volta a guardare, e quanto ne fa ognuno.
const TURNING: Dictionary[String, float] = {"neck12": 0.15, "neck13": 0.2, "neck14": 0.25, "head": 1.0}
const LEASH: int = 13

## Prima o dopo metà vita.
var form: Form = Form.SEARCHING

var _player: AnimationPlayer
var _mesh: MeshInstance3D
var _bones: Skeleton3D
var _gut: int = -1
var _paint: ShaderMaterial
var _shadow: ShaderMaterial
var _water: SeekerWater
var _sim_speed: float = 1.0
var _movement: StringName = CALM
## Da quanto dura il movimento, e a che velocità va.
var _since: float = 0.0
var _rate: float = 1.0
## Dopo metà vita può rimettere la testa dentro per un po'.
var _inside: bool = true
## Chi guarda (INF = nessuno), e chi guardano gli occhi dentro quando la testa è fuori.
var _watched: Vector3 = Vector3.INF
var _watched_inside: Vector3 = Vector3.INF
var _watching: float = 0.0
## Quanto si è già voltata la testa: riparte da zero quando un movimento nuovo la prende da com'è (look_afresh).
var _faced: float = 1.0
## Quante volte la loro luce di sempre brillano gli occhi: lo dice il duello.
var eye_light: float = 1.0


func _ready() -> void:
	var body: Node3D = body_scene.instantiate() as Node3D
	add_child(body)
	_player = body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for movement: StringName in _player.get_animation_list():
		if loops(movement):
			_player.get_animation(movement).loop_mode = Animation.LOOP_LINEAR
		_hold_neck(_player.get_animation(movement))
	_bones = body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_gut = _bones.find_bone(GUT)
	_shadow = ShaderMaterial.new()
	_shadow.shader = shadow_shader
	_shadow.render_priority = -1
	_shadow.set_shader_parameter(&"shadow_reach", shade_config.shadow_reach)
	_shadow.set_shader_parameter(&"shadow_color", shade_config.shadow_color)
	_paint = ShaderMaterial.new()
	_paint.shader = body_shader
	_paint.next_pass = _shadow
	_paint.set_shader_parameter(&"cloth", cloth)
	for what: StringName in LIT:
		_paint.set_shader_parameter(what, config.get(what))
	_mesh = body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_mesh.material_override = _paint
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Ossa e ombra lo portano fuori da dov'è nato: senza margine sparirebbe ai bordi dello schermo.
	_mesh.extra_cull_margin = 10.0
	scale = Vector3.ONE * config.size
	_water = SeekerWater.new()
	_water.config = config
	add_child(_water)
	set_form(form)


# Attorcigliato troppo, il collo si rimette dritto di un giro in un fotogramma (lo dice l'osso unwind): le due pose
# sono la stessa cosa, ma a metà fra l'una e l'altra la testa finirebbe altrove. Lì si passa di colpo.
static func _hold_neck(animation: Animation) -> void:
	if animation.has_meta(&"held"):
		return
	animation.set_meta(&"held", true)
	var times: PackedFloat32Array = []
	for track: int in animation.get_track_count():
		if animation.track_get_type(track) != Animation.TYPE_POSITION_3D or animation.track_get_path(track).get_concatenated_subnames() != UNWIND:
			continue
		for key: int in animation.track_get_key_count(track):
			if (animation.track_get_key_value(track, key) as Vector3).x > 0.5:
				times.append(animation.track_get_key_time(track, key))
	for track: int in animation.get_track_count():
		var bone: String = animation.track_get_path(track).get_concatenated_subnames()
		if not (bone.begins_with("neck") or bone.begins_with("tag")):
			continue
		for time: float in times:
			var key: int = animation.track_find_key(track, time, Animation.FIND_MODE_APPROX)
			if key > 0:
				animation.track_insert_key(track, time - 0.001, animation.track_get_key_value(track, key - 1))


func _process(delta: float) -> void:
	advance(delta * _sim_speed)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Avanti di tanti secondi: lo chiama lui a ogni fotogramma, o una prova che lo muove a passi.
func advance(seconds: float) -> void:
	if _water.visible:
		_water.source = _water.to_local(mouth())
	_water.advance(seconds)
	var left: float = seconds
	while left > 0.0:
		var rest: float = INF if loops(_movement) else maxf(length_of(_movement) - _since, 0.0)
		var step: float = minf(left, rest / _rate if rest < INF else INF)
		var was: float = _since
		_player.advance(step)
		_since += step * _rate
		left -= step
		_pass_by(was, _since)
		if left <= 0.0 or not _move_on():
			break
	_watching = move_toward(_watching, 1.0 if _can_watch() else 0.0, seconds / config.watch_seconds)
	_look_around()
	_light_up()
	_follow_gut()


## Lo muove un altro (SeekerFighter), che ha il suo orologio e sceglie lui i movimenti: è al secondo at di movement, e ne
## sono passati seconds. Qui si aggiunge quello che il movimento non sa: lo sguardo, le luci, il buio della pancia, l'acqua.
func follow(movement: StringName, at: float, seconds: float) -> void:
	_movement = movement
	_since = at
	if _water.visible:
		_water.source = _water.to_local(mouth())
	_water.advance(seconds)
	_watching = move_toward(_watching, 1.0 if _can_watch() else 0.0, seconds / config.watch_seconds)
	_faced = move_toward(_faced, 1.0, seconds / config.watch_seconds)
	_look_around()
	_light_up()
	_follow_gut()


## Il collo riparte da com'è, voltata compresa: girarla anche qui la volterebbe due volte.
func look_afresh() -> void:
	_faced = 0.0


## La testa sta dentro o fuori, per chi lo muove da fuori.
func head_out(outside: bool) -> void:
	form = Form.FOUND if outside else Form.SEARCHING
	_inside = not outside


# Quello che succede mentre un movimento passa da un istante all'altro.
func _pass_by(from: float, to: float) -> void:
	var blows: PackedFloat32Array = config.strike_at.get(_movement, PackedFloat32Array())
	for k: int in blows.size():
		if from < blows[k] and to >= blows[k]:
			landed.emit(_movement, k)
	if _movement.ends_with(FALL) and from < fall_seconds() and to >= fall_seconds():
		touched_down.emit()
	var spits: PackedFloat32Array = config.water_at.get(_movement, PackedFloat32Array())
	for k: int in spits.size():
		if from < spits[k] and to >= spits[k]:
			_spit()


# Il movimento è finito: comincia quello dopo. Falso se deve restare lì.
func _move_on() -> bool:
	match _movement:
		DIE:
			return false
		FALL, &"out_fall":
			_start(_own(DOWNED))
		SPLIT, EMERGE:
			_inside = false
			turned_out.emit(true)
			_start(idle())
		BACK:
			_inside = true
			turned_out.emit(false)
			_start(idle())
		_:
			_start(idle())
	return true


static func loops(movement: StringName) -> bool:
	return movement in [CALM, OUT] or movement.begins_with(READY) or movement.ends_with(DOWNED) or movement.ends_with(WALK)


## Com'è fermo adesso.
func idle() -> StringName:
	return CALM if _inside else OUT


## Vero se la testa sta nella pancia.
func is_inside() -> bool:
	return _inside


# Il nome di un movimento secondo dove sta la testa.
func _own(movement: StringName) -> StringName:
	if _inside:
		return movement
	if movement.begins_with(READY):
		return StringName(READY + AFTER + movement.trim_prefix(READY))
	return StringName(AFTER + movement)


## Prima o dopo metà vita, di colpo.
func set_form(which: Form) -> void:
	form = which
	_inside = which == Form.SEARCHING
	_water.clear()
	paint(&"eyes_out", 0.0)
	play(idle())


## Comincia un movimento di colpo, da quel secondo.
func play(movement: StringName, at: float = 0.0) -> void:
	_start(movement, 0.0)
	_since = at
	_player.seek(at, true)
	_watching = 0.0
	_look_around()
	_light_up()
	_follow_gut()


func _start(movement: StringName, blend: float = -1.0, rate: float = 1.0) -> void:
	_movement = movement
	_since = 0.0
	_rate = rate
	if blend < 0.0:
		blend = config.blends.get(movement, config.blend_seconds)
	if _player.current_animation == movement:
		_player.seek(0.0)
	_player.play(movement, blend, rate)
	started.emit(movement)


## Un colpo: grope (Tastoni), spew (Acqua nera), rummage (Rovista), swallow (Dentro), clasp (Sei tu?).
func strike(which: StringName) -> void:
	_start(_own(which))


## Sta per fare quel colpo, e aspetta.
func poise(which: StringName) -> void:
	_start(_own(StringName(READY + which)))


## Un colpo preso. Non interrompe la caduta, la metà vita e la fine, e due colpi vicini fanno un sobbalzo solo.
func hit() -> void:
	if is_down() or _movement in [SPLIT, BACK, EMERGE, DIE] or (_movement == _own(HIT) and _since < config.hit_rest_seconds):
		return
	_start(_own(HIT))


## Cammina a tante unità al secondo del gioco: i piedi non pattinano. Zero = si ferma.
func walk(speed: float) -> void:
	var movement: StringName = _own(WALK)
	if speed <= 0.0:
		if _movement == movement:
			_start(idle())
		return
	var rate: float = speed / walk_speed()
	if _movement == movement:
		_rate = rate
		_player.speed_scale = 1.0
		_player.play(movement, -1.0, rate)
	else:
		_start(movement, -1.0, rate)


## A quante unità al secondo del gioco va il passo com'è stato scritto.
func walk_speed() -> float:
	return config.walk_way * config.size / length_of(WALK)


## Cade e resta a terra, finché non gli si dice rise().
func fall() -> void:
	_start(_own(FALL))


func fall_seconds() -> float:
	return config.fall_at.x if _movement == FALL else config.fall_at.y


func rise() -> void:
	_start(_own(RISE))


## Metà vita: la testa esce. Se è già fuori non fa niente.
func split() -> void:
	if form == Form.SEARCHING:
		form = Form.FOUND
		_start(SPLIT)


## Dopo metà vita torna a cercare: rimette la testa nella pancia, e ci resta finché non gli si dice emerge().
func seek() -> void:
	if form == Form.FOUND and not _inside:
		_start(BACK)


func emerge() -> void:
	if form == Form.FOUND and _inside:
		_start(EMERGE)


## La fine: resta in ginocchio, con gli occhi spenti.
func die() -> void:
	form = Form.FOUND
	_inside = false
	_start(DIE)


## Da capo: la testa nella pancia, fermo.
func reset() -> void:
	set_form(Form.SEARCHING)


func current_movement() -> StringName:
	return _movement


## A che punto è del movimento.
func moment() -> float:
	return fposmod(_since, length_of(_movement)) if loops(_movement) else _since


func is_down() -> bool:
	return _movement.ends_with(FALL) or _movement.ends_with(DOWNED)


func movements() -> PackedStringArray:
	return _player.get_animation_list()


func length_of(movement: StringName) -> float:
	return _player.get_animation(movement).length


# --- Dove guarda --------------------------------------------------------------------------------
## Guarda quel punto: gli occhi nella pancia, o la testa se è fuori. INF = nessuno. Con la testa fuori gli occhi
## dentro guardano un altro punto, inside.
func watch(place: Vector3, inside: Vector3 = Vector3.INF) -> void:
	_watched = place
	_watched_inside = inside


func _can_watch() -> bool:
	return _watched != Vector3.INF and (_movement in config.watches or _movement.begins_with(READY))


# Sopra al movimento: gli occhi dentro si voltano verso chi guarda; la testa anche, se è fuori, e il collo le va dietro.
func _look_around() -> void:
	if _watching <= 0.0 or _watched == Vector3.INF:
		return
	var inside: Vector3 = _watched if _inside or _watched_inside == Vector3.INF else _watched_inside
	var share: float = smoothstep(0.0, 1.0, _watching)
	for k: int in range(1, BEASTS + 1):
		_turn_to(_bones.find_bone("beast%d" % k), Vector3.BACK, inside, config.watch_beasts, share)
	if _inside:
		return
	var hers: int = _bones.find_bone("hers")
	var place: Transform3D = _bones.get_bone_global_pose(hers)
	var tied: Vector3 = place.affine_inverse() * _bones.get_bone_global_pose(_bones.find_bone("leash%d" % LEASH)).origin
	var bitten: bool = place.origin.distance_to(_bones.get_bone_global_pose(_bones.find_bone("head")).origin) < NeckFlow.BITTEN
	share *= smoothstep(0.0, 1.0, _faced)
	for bone: String in TURNING:
		_turn_to(_bones.find_bone(bone), FACE, _watched, config.watch_head, share * TURNING[bone], _bones.find_bone("head"))
	if bitten:
		tie_leash(_bones.get_bone_global_pose(hers) * tied)
	else:
		# Ce l'ha in mano: la testa che si volta non se lo porta via.
		_bones.set_bone_global_pose(hers, place)


## Il guinzaglio è legato al collare: la sua fine va lì, e il resto le va dietro sempre meno verso la mano.
func tie_leash(end: Vector3) -> void:
	var links: Array[Transform3D] = []
	for k: int in LEASH:
		links.append(_bones.get_bone_global_pose(_bones.find_bone("leash%d" % (k + 1))))
	var gone: Vector3 = end - links[LEASH - 1].origin
	for k: int in LEASH:
		links[k].origin += gone * smoothstep(0.0, 1.0, float(k) / (LEASH - 1))
		_bones.set_bone_global_pose(_bones.find_bone("leash%d" % (k + 1)), links[k])


# Gira un osso perché quello che conta (facing, suo o di un altro osso) guardi un punto del mondo, al più di most gradi.
func _turn_to(bone: int, facing: Vector3, place: Vector3, most: float, share: float, other: int = -1) -> void:
	var eye: Transform3D = _bones.get_bone_global_pose(bone if other < 0 else other)
	var now: Vector3 = (eye.basis * facing).normalized()
	var want: Vector3 = (_bones.to_local(place) - eye.origin).normalized()
	var angle: float = now.angle_to(want)
	if angle < 0.001:
		return
	var turned: Basis = Basis(now.cross(want).normalized(), minf(angle, deg_to_rad(most)) * share)
	var pose: Transform3D = _bones.get_bone_global_pose(bone)
	pose.basis = turned * pose.basis
	_bones.set_bone_global_pose(bone, pose)


# --- Luci, pancia, acqua ------------------------------------------------------------------------
# La mano che sta per colpire si accende; quando ti vede gli occhi divampano; nella fine si spengono uno a uno.
func _light_up() -> void:
	var blow: StringName = StringName(_movement.trim_prefix(READY))
	var load_up: Vector2 = config.menace.get(blow, Vector2.ZERO)
	var lit: float = 0.0
	if load_up.y > 0.0:
		lit = 1.0 if _movement.begins_with(READY) else smoothstep(load_up.x, load_up.x + 0.25, _since) * (1.0 - smoothstep(load_up.y, load_up.y + 0.3, _since))
	var spot: Vector3 = bone_place(config.menace_on.get(blow, "middleL"))
	_paint.set_shader_parameter(&"menace_a", Vector4(spot.x, spot.y, spot.z, lit * config.menace_most))
	_paint.set_shader_parameter(&"menace_reach", config.menace_reach)
	var seen: float = exp(-maxf(_since - config.sees_at, 0.0) * 1.6) * float(_since >= config.sees_at) if _movement == SPLIT else 0.0
	_paint.set_shader_parameter(&"eye_glow", eye_light * (1.0 + config.sees_glow * seen))
	if _movement == DIE:
		_paint.set_shader_parameter(&"eyes_out", _eyes_out(_since))


# Quanti occhi sono già spenti: prima quelli dentro, i suoi due dopo un'attesa.
func _eyes_out(at: float) -> float:
	var span: Vector3 = config.eyes_off
	return floorf(lerpf(0.0, config.eyes - 2.0, clampf((at - span.x) / (span.y - span.x), 0.0, 1.0))) + (2.0 if at >= span.z else 0.0)


# Il buio sta nella pancia, dovunque la porti la posa.
func _follow_gut() -> void:
	_paint.set_shader_parameter(&"gut", Projection(_gut_frame().affine_inverse()))


func _gut_frame() -> Transform3D:
	var place: Transform3D = _bones.get_bone_global_pose(_gut)
	place.basis = place.basis * Basis(Vector3.RIGHT, deg_to_rad(config.gut_tilt)) * Basis.from_scale(Vector3(config.gut_size.x, config.gut_size.y, 1.0))
	return place


## Quanta parte degli occhi è già spenta, a quel secondo della fine (0-1).
func eyes_shut(at: float) -> float:
	return _eyes_out(at) / config.eyes


# Un getto d'acqua nera verso chi guarda, o dritto avanti.
func _spit() -> void:
	spit(_watched if _watched != Vector3.INF else to_global(Vector3(0.0, 0.0, config.water_far)), config.water_seconds)


## Un getto d'acqua nera che arriva in goal (nel mondo) fra tanti secondi.
func spit(goal: Vector3, seconds: float) -> void:
	_water.burst(_water.to_local(mouth()), _water.to_local(goal) * Vector3(1.0, 0.0, 1.0), seconds)


## Da dove rigetta, nel mondo: la pancia, o la bocca se la testa è fuori.
func mouth() -> Vector3:
	if _inside:
		var from: Transform3D = _gut_frame()
		return _bones.global_transform * (from.origin + from.basis.z.normalized() * 0.1)
	return bone_place("jaw") + face(0.3) - face(0.0)


## Un punto davanti alla faccia, nel mondo: tanto più avanti dell'osso della testa.
func face(ahead: float) -> Vector3:
	var head: Transform3D = _bones.get_bone_global_pose(_bones.find_bone("head"))
	return _bones.global_transform * (head.origin + head.basis * FACE * ahead)


## Dove sta chi ha preso, in Dentro e in Sei tu?: la posa dell'osso nel mondo. È piccolo quanto lui si vede: nel collo
## non si vede, e per passare dalla bocca si strizza.
func prey() -> Transform3D:
	return _bones.global_transform * _bones.get_bone_global_pose(_bones.find_bone(PREY))


## Quanto è già dentro la pancia un punto del mondo (0 fuori, 1 nel buio).
func swallowed(place: Vector3) -> float:
	var at: Vector3 = _gut_frame().affine_inverse() * _bones.to_local(place)
	return (1.0 - smoothstep(-0.1, 0.35, at.z)) * (1.0 - smoothstep(0.9, 1.6, Vector2(at.x, at.y).length()))


## Un numero dello shader.
func paint(what: StringName, value: Variant) -> void:
	_paint.set_shader_parameter(what, value)


func shade(what: StringName, value: Variant) -> void:
	_shadow.set_shader_parameter(what, value)


func player() -> AnimationPlayer:
	return _player


func mesh_view() -> MeshInstance3D:
	return _mesh


func water() -> SeekerWater:
	return _water


func bones() -> Skeleton3D:
	return _bones


## Dove sta un osso adesso, nel mondo.
func bone_place(bone: String) -> Vector3:
	return (_bones.global_transform * _bones.get_bone_global_pose(_bones.find_bone(bone))).origin


func body_mesh() -> Mesh:
	return _mesh.mesh


## Il rilievo su cui sta: l'ombra ci si posa sopra.
func teach(terrain: TerrainData) -> void:
	TerrainData.teach(terrain, _shadow)
