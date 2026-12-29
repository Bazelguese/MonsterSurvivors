class_name TamerModel
extends Node3D
## Il corpo del domatore in 3D (tools/tamer_model.py lo sforna in art/tamer/): lo veste con i
## suoi shader, sceglie il movimento e lo gira verso dove cammina. Va col tempo del gioco: chi lo
## usa gli passa la velocità con on_moved e il tempo con on_sim_speed_changed.
## Numeri: data/config/tamer_model.tres.

## La mano destra è qui (il centro del palmo), a tanti secondi da prima: la lanterna (ZonesBard).
signal hand_moved(hand: Vector3, step: float)

## Quanto è più in là del polso il centro del palmo.
const PALM: float = 0.09

@export var config: TamerModelConfig
@export var shade_config: SpriteShadeConfig
@export var body_shader: Shader
@export var outline_shader: Shader
@export var shadow_shader: Shader
@export var light_shader: Shader
## I pezzi che può indossare (wear_look).
@export var wardrobe: GearWardrobeData
## Il foglio di tessuto che ha addosso adesso.
var cloth: Texture2D

const IDLE: StringName = &"idle"
const RUN: StringName = &"run"
const RIDE: StringName = &"ride"
const SADDLED: StringName = &"saddled"
const ORDER: StringName = &"order"
const HIT: StringName = &"hit"
const DOWN: StringName = &"down"
## La frenata dopo una corsa, e il gesto che fa ogni tanto da fermo.
const STOP: StringName = &"stop"
const GLANCE: StringName = &"glance"
## Nel duello: in guardia davanti al boss e il gesto che fa lì ogni tanto (config.resting, config.gesture); la
## vittoria e come resta dopo.
const GUARD: StringName = &"guard"
const READY: StringName = &"ready"
const WIN: StringName = &"win"
const AFTER: StringName = &"after"
## Solo nelle scene: cammina piano; si china verso la terra e si ritrae.
const WALK: StringName = &"walk"
const STOOP: StringName = &"stoop"
## Si butta di lato sotto il colpo del boss e finisce in guardia.
const DODGE: StringName = &"dodge"
## Si gira sul posto coi piedi, e finisce in guardia.
const PIVOT: StringName = &"pivot"
const LIGHT_CUTS: int = 8
## Lo sguardo: quanto della strada la fa il collo, fin dove gira la testa rispetto al petto (gradi: di lato,
## in su, in giù), quanto va svelta e in quanti secondi prende o lascia il bersaglio.
const NECK_SHARE: float = 0.45
const GAZE_SIDE: float = 72.0
const GAZE_UP: float = 62.0
const GAZE_DOWN: float = 48.0
const GAZE_SPEED: float = 7.0
const GAZE_SECONDS: float = 0.3
## Le ossa che si muovono quando il gesto lo fa solo la parte alta: il braccio destro continua la corsa.
const UPPER: Array[String] = ["spine", "chest", "neck", "head", "armL", "foreL", "handL"]

var _model: Node3D
var _player: AnimationPlayer
var _mesh: MeshInstance3D
var _body: ShaderMaterial
var _outline: ShaderMaterial
var _shadow: ShaderMaterial
var _light: ShaderMaterial
var _light_mesh: MeshInstance3D
var _sim_speed: float = 1.0
var _speed: float = 0.0
var _facing: float = 0.0
var _seated: bool = false
## Il punto che guarda (Vector3.INF = nessuno), quanto ci sta già, e da che parte guarda adesso (di lato e in su).
var _gaze_at: Vector3 = Vector3.INF
var _gaze_share: float = 0.0
var _gaze: Vector2 = Vector2.ZERO
# Il dorso su cui sta, da che parte guarda il mostro (nel mondo), quanto si inclina con lui, e di quanto
# è staccato o schiacciato adesso.
var _seat: Transform3D = Transform3D.IDENTITY
var _seat_side: Vector2 = Vector2.RIGHT
var _seat_lean: Quaternion = Quaternion.IDENTITY
var _seat_loose: float = 0.0
var _seat_speed: float = 0.0
# A che punto è il galoppo di chi lo porta (-1 = va da sé).
var _ride_beat: float = -1.0
# Quanto è grande in sella (0 = come dice la configurazione).
var _rides_as: float = 0.0
# Sceso dalla sella: quanto è ancora in alto, e quanto in fretta va giù.
var _landing: float = 0.0
var _landing_speed: float = 0.0
## Quanto pesa chi scende.
const LANDING_PULL: float = 42.0
var _flash: float = 0.0
var _hit_rest: float = 0.0
var _terrain: TerrainData
var _cloth: TamerCloth
var _velocity: Vector2 = Vector2.ZERO
## Quanto è piegato, in gradi verso (x, z) del mondo, e quanto in fretta sta cambiando.
var _lean: Vector2 = Vector2.ZERO
var _lean_speed: Vector2 = Vector2.ZERO
var _ran_for: float = 0.0
var _rested_for: float = 0.0
var _next_glance: float = INF
var _skeleton: Skeleton3D
var _won: bool = false
var _upper: PackedInt32Array = PackedInt32Array()
## Il gesto della parte alta mentre le gambe corrono o stringono la sella: quale (vuoto = nessuno), a che
## punto è, quanta forza ha adesso e quanta può averne, verso dove (zero = dove va).
var _over: StringName = &""
# Il movimento che gli dà una scena (vuoto = decide da sé), e a che velocità cammina.
var _acting: StringName = &""
var _act_speed: float = 0.0
## Il movimento della scena si ferma a questo secondo (INF = va fino in fondo).
var _act_until: float = INF
var _over_at: float = 0.0
var _over_share: float = 0.0
var _over_most: float = 1.0
var _worn: Array[GearPieceData] = []
var _over_way: Vector2 = Vector2.ZERO
var _over_turn: float = 0.0
var _over_leaned: float = 0.0


func _ready() -> void:
	_build_light()
	wear_look(null, null)


## Mette un modello intero (stesso scheletro, stessi movimenti): lo usa solo la vetrina del corpo base.
func wear(new_model: PackedScene, new_cloth: Texture2D) -> void:
	_put_on(new_model, new_cloth, [])


## Lo veste coi pezzi dei set non ancora divisi (testa, mani, vestito): solo nel loro camerino.
func wear_pieces(body_model: PackedScene, scarf: Texture2D, pieces: Array[TamerPieceData]) -> void:
	var cloths: Array[Texture2D] = [scarf]
	for piece: TamerPieceData in pieces:
		cloths.append(piece.cloth)
	_put_on(body_model, TamerOutfit.sew(cloths), pieces)


## Lo veste coi pezzi di equipaggiamento sopra il corpo base, uno per posto (null = niente).
func wear_gear(gear: GearWardrobeData, scarf: Texture2D, pieces: Array[GearPieceData]) -> void:
	_worn = GearOutfit.layers(gear, pieces)
	_put_on(gear.body.model, GearOutfit.sheet(_worn, scarf), [], _worn)


## Corpo, sciarpa e un pezzo per posto (GearOutfit.layers), come li ha addosso.
func worn() -> Array[GearPieceData]:
	return _worn


## Quello che ha scelto nel guardaroba, sopra gli abiti della classe: l'unica porta da cui si veste nel gioco.
## Senza scelta (look = null) porta quelli della classe; senza classe quelli del primo set.
func wear_look(look: TamerLook, tamer_class: ClassData) -> void:
	var worn: TamerLook = look if look != null else TamerLook.new()
	wear_gear(wardrobe, worn.scarf(tamer_class, wardrobe), worn.pieces(tamer_class, wardrobe))


func _put_on(new_model: PackedScene, new_cloth: Texture2D, pieces: Array[TamerPieceData], gear: Array[GearPieceData] = []) -> void:
	if _model != null:
		_model.queue_free()
		remove_child(_model)
	cloth = new_cloth
	_model = new_model.instantiate() as Node3D
	add_child(_model)
	_mesh = _model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	if not pieces.is_empty():
		TamerOutfit.dress(_mesh, pieces)
	if not gear.is_empty():
		_mesh.mesh = GearOutfit.figure(gear)
	_player = _model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	# Il tempo glielo diamo noi, così in Focus rallenta con tutto il resto.
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for id: StringName in config.looping:
		_player.get_animation(id).loop_mode = Animation.LOOP_LINEAR
	_dress()
	_won = false
	_player.play(resting())
	_player.advance(0.0)
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_upper.clear()
	for id: String in UPPER:
		_upper.append(_skeleton.find_bone(id))
	_over = &""
	_cloth = TamerCloth.new()
	_cloth.setup(_skeleton, config, _mesh, pieces.any(func(piece: TamerPieceData) -> bool: return piece.closed_back)
			or gear.any(func(piece: GearPieceData) -> bool: return piece != null and piece.closed_back))
	_cloth.seat(_seated)
	_wait_glance()


## Se è in sella.
func is_seated() -> bool:
	return _seated


## Il corpo da disegnare: serve alla sagoma di chi è coperto dalla mappa. Cambia con wear.
func body() -> MeshInstance3D:
	return _mesh


## In una scena fa questo movimento e basta, finché non si chiama con &"": speed = a che velocità cammina.
func act(movement: StringName, speed: float) -> void:
	_act_speed = speed
	_act_until = INF
	if movement == _acting:
		return
	_acting = movement
	_over = &""
	if movement != &"":
		_velocity = Vector2.ZERO
		_speed = 0.0
		_player.play(movement, config.settle_seconds)
		_player.seek(0.0)


## Come act, ma arriva a metà e resta lì: share = a che punto del movimento, in seconds secondi.
func act_until(movement: StringName, share: float, seconds: float) -> void:
	var stops: float = _player.get_animation(movement).length * share
	act(movement, stops / maxf(seconds, 0.01))
	_act_until = stops


## Da adesso guarda quel punto, qualunque cosa faccia (Vector3.INF = dove lo porta il movimento).
func look_to(at: Vector3, at_once: bool = false) -> void:
	_gaze_at = at
	if at_once:
		_gaze_share = 1.0 if at.is_finite() else 0.0
		_gaze = _gaze_wanted() if at.is_finite() else Vector2.ZERO


## Di quanti gradi manca il punto che dovrebbe guardare (0 = nessuno, o lo guarda; per le prove).
func gaze_off() -> float:
	if not _gaze_at.is_finite():
		return 0.0
	var head: int = _skeleton.find_bone("head")
	var way: Vector3 = _skeleton.global_transform.affine_inverse() * _gaze_at - _skeleton.get_bone_global_pose(head).origin
	return rad_to_deg(_faced(head).angle_to(way))


## Le colline su cui si piega l'ombra (null = piatto).
func set_terrain(terrain: TerrainData) -> void:
	_terrain = terrain
	_teach_ground()


func _process(delta: float) -> void:
	var step: float = delta * _sim_speed
	_hit_rest = maxf(_hit_rest - step, 0.0)
	_ran_for = _ran_for + step if _runs() else _ran_for
	var pace: float = 1.0
	if _acting != &"":
		if _acting == WALK:
			pace = _act_speed / config.walk_speed
		elif _act_until < INF:
			pace = _act_speed if _player.current_animation_position < _act_until and _player.is_playing() else 0.0
	else:
		if not _is_busy():
			_go_on()
		_glance_sometimes(step)
	if _player.current_animation == RUN:
		pace = maxf(_speed / config.run_speed, config.run_slowest)
	_player.advance(step * pace)
	if _ride_beat >= 0.0 and _player.current_animation == RIDE:
		_player.seek(_ride_beat * _player.current_animation_length, true)
	rotation.y = rotate_toward(rotation.y, _facing, deg_to_rad(config.turn_degrees_per_second) * step)
	if step > 0.0:
		if _landing > 0.0 and not _seated:
			_landing_speed += LANDING_PULL * step
			_landing = maxf(_landing - _landing_speed * step, 0.0)
			_sit(Vector3(position.x, _landing, position.z))
		if _seated:
			_seat_speed += (-_seat_loose * config.seated_spring - _seat_speed * config.seated_brake) * step
			_seat_loose = clampf(_seat_loose + _seat_speed * step, -config.seated_loose, config.seated_loose)
			_stay_seated()
		_lay_over(step)
		_bend(step)
		_turn_head(step)
		_cloth.follow(step, _speed)
	if _flash > 0.0:
		_flash = maxf(_flash - step / config.hit_flash_seconds, 0.0)
		_body.set_shader_parameter(&"hit_flash", _flash)
	hand_moved.emit(hand(), step)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## La velocità sul terreno (x, z): da lì il movimento e il verso.
func on_moved(velocity: Vector2) -> void:
	if not _seated:
		# Chi rallenta si inclina molto meno di chi parte: se no sembra colpito.
		var slows: bool = velocity.length() < _velocity.length() - config.still_speed
		_lean_speed += (velocity - _velocity) * config.lean_push * (config.lean_brake_share if slows else 1.0)
	_velocity = velocity
	_speed = velocity.length()
	if _seated:
		_look_ahead()
	elif _speed > config.still_speed:
		face(velocity)


func face(way: Vector2) -> void:
	_facing = atan2(way.x, way.y)


## Subito, senza girarsi.
func face_now(way: Vector2) -> void:
	face(way)
	rotation.y = _facing
	_cloth.reset()


## In sella: seat = il dorso, contato da terra, e com'è girato il disegno del mostro; side = da che
## parte guarda sullo schermo (0 = a piedi).
func on_seat_changed(seat: Transform3D, side: float) -> void:
	var was: bool = _seated
	_seated = side != 0.0
	if not _seated:
		_seat_lean = Quaternion.IDENTITY
		if was:
			_model.basis = Basis.IDENTITY
			_cloth.down = Vector3.DOWN
			_cloth.seat(false)
			_sit(Vector3.UP * _landing)
		return
	_landing = 0.0
	if not was:
		_seat_loose = 0.0
		_seat_speed = 0.0
		# Sale in un attimo: posa e stoffa vanno con lui.
		_player.play(RIDE if _speed > config.still_speed else SADDLED, 0.0)
		_player.advance(0.0)
		_cloth.seat(true)
		_cloth.reset()
	else:
		# Il dorso si è mosso: lui è ancora dov'era.
		_seat_loose = clampf(_seat_loose - (seat.origin.y - _seat.origin.y), -config.seated_loose, config.seated_loose)
	_seat = seat
	_seat_side = Vector2(seat.basis.x.x, seat.basis.x.z).normalized() * side
	_seat_lean = Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, seat.basis.y), config.seated_tilt)
	_look_ahead()
	_stay_seated()


## In sella galoppa a tempo con chi lo porta: a che punto è il giro (0-1), o -1 = va da sé.
func ride_along(beat: float) -> void:
	_ride_beat = beat


## In sella è grande così, invece che seated_size (0 = quello): sulla Bardatura ci sta intero.
func ride_as(size: float) -> void:
	_rides_as = size


## Appena sceso, da quell'altezza: tocca terra in un attimo, e intanto si muove già.
func land_from(height: float) -> void:
	_landing = height
	_landing_speed = 0.0


## Quanto è grande in sella.
func seated_size() -> float:
	return _rides_as if _rides_as > 0.0 else config.seated_size


# In sella guarda dove guarda il mostro, e verso dove va solo quanto il disegno di fianco lo regge.
func _look_ahead() -> void:
	var ahead: float = atan2(_seat_side.x, _seat_side.y)
	var most: float = deg_to_rad(config.seated_turn)
	var way: float = atan2(_velocity.x, _velocity.y) if _speed > config.still_speed else ahead
	_facing = ahead + clampf(angle_difference(ahead, way), -most, most)


# Il punto con cui poggia sta sul dorso, col corpo inclinato come il disegno.
func _stay_seated() -> void:
	var up: Vector3 = _seat_lean * Vector3.UP
	_cloth.down = -up * (config.seated_weight if _speed > config.still_speed else config.seated_weight_still)
	_sit(_seat.origin + up * (_seat_loose - config.seated_hips * seated_size()))


# Il corpo si sposta, ombra e luce restano a terra. La luce resta anche grande uguale e sotto di lui.
func _sit(at: Vector3) -> void:
	position = at
	scale = Vector3.ONE * (seated_size() if _seated else 1.0)
	_shadow.set_shader_parameter(&"raised", at.y)
	_light_mesh.scale = Vector3.ONE / scale.x
	_light_mesh.position = (-at).rotated(Vector3.UP, -rotation.y) / scale.x


## Il braccio verso way (nel mondo; zero = dove guarda). Chi corre o è in sella lo fa con la sola parte
## alta, girandosi quanto può; le gambe continuano.
func give_order(way: Vector2 = Vector2.ZERO) -> void:
	if can_gesture():
		if way != Vector2.ZERO:
			face(way)
		_play(ORDER, config.blend_seconds)
	elif current_movement() != DOWN:
		_start_over(ORDER, 1.0, way)


## Il gesto di quando sta fermo da un po'.
func glance() -> void:
	if can_gesture():
		_play(config.gesture, config.blend_seconds)
		_wait_glance()


func on_hit() -> void:
	_flash = 1.0
	_body.set_shader_parameter(&"hit_flash", _flash)
	if _hit_rest > 0.0 or current_movement() == DOWN:
		return
	if can_gesture():
		_hit_rest = config.hit_rest_seconds
		_play(HIT, config.hit_blend_seconds)
	elif _over != ORDER:
		_hit_rest = config.hit_rest_seconds
		_start_over(HIT, config.over_hit, Vector2.ZERO)


## Un numero dello shader del corpo o della sua ombra: per chi lo usa con luci sue (il duello).
## Dopo wear vanno ridati.
func paint(what: StringName, value: Variant) -> void:
	_body.set_shader_parameter(what, value)


func painted(what: StringName) -> Variant:
	return _body.get_shader_parameter(what)


## Più vicino di così alla camera si dissolve (la mappa); 0 = mai.
func fade_near(distance: float) -> void:
	_body.set_shader_parameter(&"near_fade", distance)


func shade(what: StringName, value: Variant) -> void:
	_shadow.set_shader_parameter(what, value)


func fall() -> void:
	_over = &""
	_play(DOWN, config.blend_seconds)


## Di nuovo in piedi, da qualunque movimento.
func stand() -> void:
	_over = &""
	_won = false
	_player.play(resting(), maxf(config.blend_seconds, config.settle_seconds))


## Ha vinto: il suo gesto, poi resta così finché qualcuno non chiama stand.
func win() -> void:
	_over = &""
	_won = true
	_play(WIN, config.blend_seconds)


## Come sta da fermo: in guardia nella partita, davanti al boss nel duello, o dopo aver vinto.
func resting() -> StringName:
	return AFTER if _won else config.resting


## Impara un movimento che non è del suo modello (il lago delle domande): si perde a ogni cambio d'abito.
func learn(movement: StringName, clip: Animation) -> void:
	_player.get_animation_library(&"").add_animation(movement, clip)


## Fa un movimento qualunque, entrandoci in tanti secondi; poi torna fermo (se è fra quelli di passaggio).
func perform(movement: StringName, blend: float) -> void:
	_over = &""
	_play(movement, blend)


## Lo stesso vestito con un altro foglio: cambia la sciarpa senza fermare quello che sta facendo.
func dye(sheet: Texture2D) -> void:
	cloth = sheet
	_body.set_shader_parameter(&"cloth", sheet)


## Il palmo della destra, nel mondo.
func hand() -> Vector3:
	var wrist: Vector3 = _skeleton.get_bone_global_pose(_skeleton.find_bone("handR")).origin
	var elbow: Vector3 = _skeleton.get_bone_global_pose(_skeleton.find_bone("foreR")).origin
	return _skeleton.global_transform * (wrist + (wrist - elbow).normalized() * PALM)


## La luce ai piedi prende un po' di questo colore (0 = la sua di sempre).
func tint_light(color: Color, share: float) -> void:
	var tone: Color = config.feet_light.lerp(color, share)
	tone.a = config.feet_light.a
	_light.set_shader_parameter(&"light_color", tone)


func skeleton() -> Skeleton3D:
	return _skeleton


## Dove porta ogni osso un movimento a quel punto (share, 0-1), contato dai suoi piedi e senza voltarsi: per misurare
## una posa prima che ci arrivi (&"" = com'è adesso). In ordine di mesh (Skin), già da moltiplicare per i punti del modello.
func posed(movement: StringName, share: float = 0.0) -> Array[Transform3D]:
	var clip: Animation = _player.get_animation(movement) if movement != &"" else null
	var root: String = "%s:" % _player.get_node(_player.root_node).get_path_to(_skeleton)
	var whole: Array[Transform3D] = []
	for bone: int in _skeleton.get_bone_count():
		if clip == null:
			whole.append(_skeleton.get_bone_global_pose(bone))
			continue
		var here: Transform3D = _skeleton.get_bone_rest(bone)
		var path: NodePath = NodePath(root + _skeleton.get_bone_name(bone))
		var turned: int = clip.find_track(path, Animation.TYPE_ROTATION_3D)
		if turned >= 0:
			here.basis = Basis(clip.rotation_track_interpolate(turned, clip.length * share))
		var moved: int = clip.find_track(path, Animation.TYPE_POSITION_3D)
		if moved >= 0:
			here.origin = clip.position_track_interpolate(moved, clip.length * share)
		var above: int = _skeleton.get_bone_parent(bone)
		whole.append(whole[above] * here if above >= 0 else here)
	var stand: Transform3D = global_transform.affine_inverse() * _skeleton.global_transform
	var out: Array[Transform3D] = []
	var skin: Skin = _mesh.skin
	for k: int in skin.get_bind_count():
		var bone: int = skin.get_bind_bone(k) if skin.get_bind_bone(k) >= 0 else _skeleton.find_bone(skin.get_bind_name(k))
		out.append(stand * whole[bone] * skin.get_bind_pose(k))
	return out


func movements() -> PackedStringArray:
	return _player.get_animation_list()


func current_movement() -> StringName:
	return _player.current_animation if _player.is_playing() else _player.assigned_animation


## Il gesto che sta facendo la sola parte alta (vuoto = nessuno).
func upper_movement() -> StringName:
	return _over


func triangles() -> int:
	var count: int = 0
	for surface: int in _mesh.mesh.get_surface_count():
		count += (_mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return count


## Mette il movimento a un punto preciso (0-1): serve alle foto.
func hold(movement: StringName, share: float) -> void:
	_player.play(movement)
	_player.seek(_player.get_animation(movement).length * share, true)
	set_process(false)
	# La stoffa si posa in quella posa.
	_cloth.reset()
	for k: int in 60:
		_cloth.follow(1.0 / 60.0, 0.0)


func set_outline(color: Color, pixels: float) -> void:
	_outline.set_shader_parameter(&"outline_color", color)
	_outline.set_shader_parameter(&"outline_pixels", pixels)
	_body.next_pass = _outline if pixels > 0.0 else _shadow


## Fermo e in piedi: può fare un gesto.
func can_gesture() -> bool:
	return not _seated and _speed <= config.still_speed and current_movement() != DOWN


# Un ordine o un colpo si finiscono, se non riparte; a terra si resta finché qualcuno non lo rialza.
func _is_busy() -> bool:
	var now: StringName = current_movement()
	if now == DOWN:
		return true
	if not (now in config.passing and _player.is_playing() and can_gesture()):
		return false
	# Un gesto finisce nella posa della partita: chi sta fermo in un altro modo ci torna un po' prima della fine.
	return now == WIN or _player.current_animation_length - _player.current_animation_position > config.settle_seconds


func _go_on() -> void:
	var wanted: StringName = resting()
	if _seated:
		wanted = RIDE if _speed > config.still_speed else SADDLED
	elif _speed > config.still_speed:
		wanted = RUN
	var now: StringName = current_movement()
	if now == wanted:
		return
	if now in [ORDER, HIT] and _player.is_playing() and wanted != resting():
		# Riparte a metà di un gesto: lo finisce con la parte alta.
		var at: float = _player.current_animation_position
		_start_over(now, 1.0 if now == ORDER else config.over_hit, Vector2.from_angle(PI * 0.5 - _facing) if now == ORDER else Vector2.ZERO)
		_over_at = at
		_over_share = _over_most
	if wanted == resting() and now == RUN and _ran_for >= config.brake_after_seconds:
		_player.play(STOP, config.brake_blend_seconds)
	else:
		_player.play(wanted, maxf(config.blend_seconds, config.settle_seconds) if wanted == resting() else config.blend_seconds)
	_ran_for = 0.0
	if wanted == RUN:
		_player.seek(_player.get_animation(RUN).length * config.run_start)


func _runs() -> bool:
	return not _seated and _speed > config.still_speed


func _start_over(movement: StringName, most: float, way: Vector2) -> void:
	if _over == &"":
		_over_share = 0.0
		_over_turn = _turn_to(way)
		_over_leaned = 0.0
	_over = movement
	_over_at = 0.0
	_over_most = most
	_over_way = way


# Quanto deve girarsi il busto per guardare da quella parte (radianti, da dove guarda il corpo).
func _turn_to(way: Vector2) -> float:
	if way == Vector2.ZERO:
		return 0.0
	var most: float = deg_to_rad(config.over_turn_degrees)
	return clampf(angle_difference(rotation.y, atan2(way.x, way.y)), -most, most)


# Il gesto sopra la corsa o la sella: il busto prende il verso che ha nel gesto, qualunque cosa faccia il
# bacino, e testa e braccio seguono il busto.
func _lay_over(step: float) -> void:
	if _over == &"":
		return
	var gesture: Animation = _player.get_animation(_over)
	_over_at += step
	var left: float = gesture.length - _over_at
	if left <= 0.0:
		_over = &""
		return
	_over_share = move_toward(_over_share, _over_most, step / config.over_in_seconds)
	var share: float = smoothstep(0.0, 1.0, _over_share * minf(left / config.over_out_seconds, 1.0) / _over_most) * _over_most
	# Il bersaglio può passargli dietro: gira col suo passo, mai di scatto.
	_over_turn = move_toward(_over_turn, _turn_to(_over_way), deg_to_rad(config.over_turn_speed) * step)
	_over_leaned = move_toward(_over_leaned, config.over_lean, config.over_lean * step / config.over_in_seconds)
	var hips: int = _skeleton.get_bone_parent(_upper[0])
	var trunk: Quaternion = _asked(gesture, hips) * _asked(gesture, _upper[0])
	trunk = Quaternion(Vector3.UP, _over_turn) * Quaternion(Vector3.RIGHT, deg_to_rad(_over_leaned)) * trunk
	for bone: int in _upper:
		var goal: Quaternion = _asked(gesture, bone)
		if bone == _upper[0]:
			goal = _skeleton.get_bone_pose_rotation(hips).inverse() * trunk
		_skeleton.set_bone_pose_rotation(bone, _skeleton.get_bone_pose_rotation(bone).slerp(goal, share))


# Come il gesto vuole quell'osso, adesso.
func _asked(gesture: Animation, bone: int) -> Quaternion:
	var path: NodePath = NodePath("%s:%s" % [_player.get_node(_player.root_node).get_path_to(_skeleton), _skeleton.get_bone_name(bone)])
	return gesture.rotation_track_interpolate(gesture.find_track(path, Animation.TYPE_ROTATION_3D), _over_at)


# Il peso: chi parte si butta avanti, chi frena resta indietro, chi gira si piega in dentro.
func _bend(step: float) -> void:
	_lean_speed += (-_lean * config.lean_stiffness - _lean_speed * config.lean_damping) * step
	_lean = (_lean + _lean_speed * step).limit_length(config.lean_limit)
	var way: Vector3 = Vector3(_lean.x, 0.0, _lean.y).rotated(Vector3.UP, -rotation.y)
	var axis: Vector3 = Vector3.UP.cross(way)
	_model.basis = Basis(axis.normalized(), deg_to_rad(way.length())) if way.length() > 0.01 else Basis.IDENTITY
	if _seated:
		var turn := Quaternion(Vector3.UP, rotation.y)
		_model.basis = Basis(turn.inverse() * _seat_lean * turn) * _model.basis


# Da che parte guarda un osso, visto dal modello.
func _faced(bone: int) -> Vector3:
	return _skeleton.get_bone_global_pose(bone).basis * _skeleton.get_bone_global_rest(bone).basis.inverse() * Vector3.BACK


# Dove dovrebbe guardare: di lato e in su (radianti), rispetto a dove punta il petto, e mai oltre quello che può.
func _gaze_wanted() -> Vector2:
	var head: Vector3 = _skeleton.get_bone_global_pose(_skeleton.find_bone("head")).origin
	var way: Vector3 = _skeleton.global_transform.affine_inverse() * _gaze_at - head
	var chest: Vector3 = _faced(_skeleton.find_bone("chest"))
	var side: float = angle_difference(atan2(chest.x, chest.z), atan2(way.x, way.z))
	return Vector2(clampf(side, -deg_to_rad(GAZE_SIDE), deg_to_rad(GAZE_SIDE)),
			clampf(atan2(way.y, Vector2(way.x, way.z).length()), -deg_to_rad(GAZE_DOWN), deg_to_rad(GAZE_UP)))


# La testa va sul punto che guarda: un po' col collo, il resto da sola. Gira morbida e il corpo la segue.
func _turn_head(step: float) -> void:
	_gaze_share = move_toward(_gaze_share, 1.0 if _gaze_at.is_finite() else 0.0, step / GAZE_SECONDS)
	if _gaze_share <= 0.0:
		return
	if _gaze_at.is_finite():
		_gaze = _gaze.lerp(_gaze_wanted(), 1.0 - exp(-GAZE_SPEED * step))
	var chest: Vector3 = _faced(_skeleton.find_bone("chest"))
	var yaw: float = atan2(chest.x, chest.z) + _gaze.x
	var way: Vector3 = Vector3(sin(yaw) * cos(_gaze.y), sin(_gaze.y), cos(yaw) * cos(_gaze.y))
	for part: Array in [["neck", NECK_SHARE], ["head", 1.0]]:
		var bone: int = _skeleton.find_bone(part[0])
		var from: Vector3 = _faced(_skeleton.find_bone("head"))
		var turn: Quaternion = Quaternion.IDENTITY.slerp(Quaternion(from, way), float(part[1]) * smoothstep(0.0, 1.0, _gaze_share))
		var above: Quaternion = _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis.get_rotation_quaternion()
		_skeleton.set_bone_pose_rotation(bone, above.inverse() * turn * _skeleton.get_bone_global_pose(bone).basis.get_rotation_quaternion())


# Il gesto comincia quando il movimento da fermo ricomincia il giro: lì la posa è la stessa.
func _glance_sometimes(step: float) -> void:
	if _won or current_movement() != config.resting:
		if current_movement() != config.gesture:
			_rested_for = 0.0
		return
	_rested_for += step
	if _rested_for >= _next_glance and _player.current_animation_position < step * 2.0:
		glance()


func _wait_glance() -> void:
	_rested_for = 0.0
	_next_glance = randf_range(config.glance_after.x, config.glance_after.y) if config.glance_after.y > 0.0 else INF


func _play(movement: StringName, blend: float) -> void:
	# Lo stesso movimento da capo: senza fermarlo continuerebbe da dov'era.
	if current_movement() == movement:
		_player.stop(true)
	_player.play(movement, blend)


func _dress() -> void:
	_shadow = ShaderMaterial.new()
	_shadow.shader = shadow_shader
	_shadow.render_priority = -1
	_shadow.set_shader_parameter(&"shadow_reach", shade_config.shadow_reach)
	_shadow.set_shader_parameter(&"shadow_color", shade_config.shadow_color)
	_teach_ground()
	_outline = ShaderMaterial.new()
	_outline.shader = outline_shader
	_outline.next_pass = _shadow
	_body = ShaderMaterial.new()
	_body.shader = body_shader
	_body.set_shader_parameter(&"cloth", cloth)
	config.light_up(_body)
	_body.set_shader_parameter(&"hit_color", config.hit_color)
	set_outline(config.outline_color, config.outline_pixels)
	_mesh.material_override = _body
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Un riquadro steso ai suoi piedi, a quadretti perché si pieghi sulle colline.
func _build_light() -> void:
	_light = ShaderMaterial.new()
	_light.shader = light_shader
	# Sotto l'ombra, che la scurisce.
	_light.render_priority = -2
	_light_mesh = MeshInstance3D.new()
	_light_mesh.name = "FeetLight"
	_light_mesh.material_override = _light
	_light_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_light_mesh)
	set_feet_light(config.feet_light, config.feet_light_radius, config.feet_light_softness)


## La luce a terra (per le prove, che la tolgono quando contano i pixel del corpo).
func feet_light() -> MeshInstance3D:
	return _light_mesh


func set_feet_light(color: Color, radius: float, softness: float) -> void:
	_light_mesh.visible = radius > 0.0
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * radius * 2.0
	quad.subdivide_width = LIGHT_CUTS
	quad.subdivide_depth = LIGHT_CUTS
	_light_mesh.mesh = quad
	_light.set_shader_parameter(&"light_color", color)
	_light.set_shader_parameter(&"softness", softness)


func _teach_ground() -> void:
	for flat: ShaderMaterial in [_shadow, _light]:
		TerrainData.teach(_terrain, flat)
		flat.set_shader_parameter(&"ground_height", shade_config.ground_height + (shade_config.hill_lift if _terrain != null else 0.0))
