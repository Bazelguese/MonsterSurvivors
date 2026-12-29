class_name RigFigure
extends DuelFigure
## Un mostro del duello che può avere il corpo a ossa (RigBody). Il regista le chiede le stesse
## cose che chiede a ogni DuelFigure (scatta, salta, lancia, incassa, cade...) e lei risponde col
## corpo: morde, soffia, alza il muso, crolla. Il riquadro resta come misura e non si disegna, come
## fa il domatore: posti, camera e momento del colpo sono quelli di sempre.
## Senza ossa (wear(null)) è una DuelFigure e basta.
## Quale movimento per ogni momento lo dicono i dati del mostro (RigData.roles).

const RIG_SHADER: Shader = preload("res://shaders/rig_actor.gdshader")
const RIG_SHADOW: Shader = preload("res://shaders/rig_shadow.gdshader")
## In quanto si passa da un movimento all'altro, e alla posa ferma quando un gesto finisce.
const BLEND: float = 0.06
const REST_BLEND: float = 0.2
## Gli umori che durano valgono da fermo: in quanto si fanno da parte quando agisce, in quanto tornano.
const MOOD_LEAVES: float = 0.12
const MOOD_RETURNS: float = 0.3
## In quanto entra ed esce il movimento di un gesto (gioia, sussulto).
const GESTURE_IN: float = 0.06
const GESTURE_OUT: float = 0.14
## Quanto si vede ancora la stanchezza in chi ha anche paura, o è pronto.
const WEARY_SHOWS: float = 0.35
const STEP: float = 1.0 / 60.0

## Com'è colorata: quella del duello, o un'altra per un altro posto (il lago delle domande). Prima di wear.
var skin_shader: Shader = RIG_SHADER
## Il corpo (null = si vede il disegno intero).
var body: RigBody
var _faces_left: bool = true
var _skin: ShaderMaterial
var _shade: ShaderMaterial
## Dove la si afferra, nel disegno (da sinistra e dall'alto), e l'osso che porta quel punto.
var _grip_at: Vector2 = Vector2(0.5, 0.5)
var _grip_bone: int = 0
var _last_feet: Vector3 = Vector3.INF
## È a terra: resta nell'ultima posa della caduta.
var _down: bool = false
## Quanto è ferma (1) o sta agendo (0), e da quanto durano stanchezza, paura e tensione.
var _resting: float = 1.0
var _weary_time: float = 0.0
var _scared_time: float = 0.0
var _ready_time: float = 0.0
## I movimenti dei gesti in corso: quello di adesso e quelli che stanno finendo.
var _gestures: Array[Dictionary] = []


## Mette le ossa (null = le toglie). La figura deve avere già il suo disegno (setup, show_sprite).
func wear(rig: RigData, picture: Texture2D, mirrored: bool) -> void:
	if body != null:
		body.queue_free()
		body = null
	var hidden: bool = rig != null
	layers = 0 if hidden else 1
	_shadow.layers = layers
	if rig == null:
		pose()
		return
	_faces_left = mirrored == rig.flipped
	_skin = ShaderMaterial.new()
	_skin.shader = skin_shader
	for what: StringName in [&"tint", &"flash_color", &"flash", &"gone", &"lights", &"light_colors"]:
		if painted(what) != null:
			_skin.set_shader_parameter(what, painted(what))
	_skin.set_shader_parameter(&"sprite", rig.atlas)
	_skin.set_shader_parameter(&"picture", picture)
	_skin.set_shader_parameter(&"flip", mirrored)
	_shade = ShaderMaterial.new()
	_shade.shader = RIG_SHADOW
	_shade.render_priority = -1
	_shade.set_shader_parameter(&"sprite", rig.atlas)
	_shade.set_shader_parameter(&"shadow_reach", _config.shadow_reach)
	_shade.set_shader_parameter(&"shadow_color", _config.shadow_color)
	_shade.set_shader_parameter(&"gone", 1.0 - shown)
	TerrainData.teach(null, _shade)
	_pass_view()
	body = RigBody.new()
	body.name = "Bones"
	body.top_level = true
	add_child(body)
	body.build(rig, _skin, _shade)
	body.clip_ended.connect(_on_clip_ended)
	_grip_at = Vector2(0.5 + (-_hold_at.x if mirrored else _hold_at.x), 0.5 - _hold_at.y)
	_grip_bone = body.bone_near(_grip_at)
	_take_pose()
	_last_feet = Vector3.INF
	_gestures.clear()
	_resting = 0.0 if _down else 1.0
	pose()


# Ferma dov'è: in piedi o stesa.
func _take_pose() -> void:
	body.play(move_name("fall" if _down else "stand"), 0.0, INF if _down else 0.0)


## L'ombra parte da dove poggia, in piedi e stesa (Footing). Da chiamare appena vestita (wear): per sapere
## dove poggia da stesa ci si mette un attimo. Chi sta sospeso (floats) in piedi non poggia.
func root(picture: Texture2D, mirrored: bool, floats: bool) -> void:
	var standing: PackedFloat32Array = Footing.none() if floats else Footing.of_picture(picture, mirrored)
	var lying: PackedFloat32Array = Footing.none()
	if body != null:
		if not Footing.knows(body):
			body.play(move_name("fall"), 0.0, INF)
			body.move_on(STEP)
		lying = Footing.of_fallen(body, is_mirrored())
		_take_pose()
	stand_on(standing, lying)


## Da che parte guarda (vero = a destra).
func turn_round(right: bool) -> void:
	_faces_left = not right
	_skin.set_shader_parameter(&"flip", right != body.data.flipped)
	pose()


## Se quello che si vede è il disegno girato.
func is_mirrored() -> bool:
	return not _faces_left


func _shades() -> Array[ShaderMaterial]:
	var all: Array[ShaderMaterial] = super()
	if body != null:
		all.append(_shade)
	return all


func paint(what: StringName, value: Variant) -> void:
	super(what, value)
	if body != null:
		_skin.set_shader_parameter(what, value)
		if what == &"gone":
			_shade.set_shader_parameter(what, value)


func face(tilt: float, turn: float) -> void:
	super(tilt, turn)
	if body != null:
		_pass_view()
		pose()


# L'ombra delle ossa cade dalla stessa parte di quella del disegno.
func _pass_view() -> void:
	for named: StringName in [&"view_tilt", &"view_turn"]:
		_shade.set_shader_parameter(named, (_shadow.material_override as ShaderMaterial).get_shader_parameter(named))


func advance(delta: float) -> void:
	super(delta)
	if body == null:
		return
	# Le parti morbide sentono anche la corsa della figura nel mondo.
	if _last_feet.is_finite() and delta > 0.0:
		var moved: float = (feet - _last_feet).dot(_view.x) / side * body.data.picture_size / delta
		body.carry(Vector2(moved if _faces_left else -moved, 0.0))
	_last_feet = feet
	_feel_bones(delta)
	body.move_on(delta * speed * drag)


## Pieghe, schiacciamenti e respiro dell'immagine intera qui non servono: si muovono le ossa.
## Anche gli umori li fanno le ossa: dell'immagine intera restano il salto, il passo e il tremito.
func pose() -> void:
	super()
	if body == null:
		return
	var able: float = (1.0 - fallen) * (1.0 - depth)
	var way: float = 1.0 if _faces_left else -1.0
	var size: Vector2 = swell * squeezed * side
	var stands: Transform3D = Transform3D(_view.scaled_local(Vector3(way * size.x, size.y, side)),
			feet + rush + knock + _mood_step() * able + Vector3.UP * (lift + _mood().y * able * side) - _view.y * (side * depth) + _view.x * jolt)
	# La mano del boss la tiene dov'è il suo corpo adesso, non dov'era nel disegno.
	body.global_transform = in_hand(stands, stands * body.carried_point(_grip_bone, _grip_at)) if held_share > 0.0 else stands


## L'osso che porta quel punto del disegno (da sinistra e dall'alto, com'è disegnato).
func bone_at(point: Vector2) -> int:
	return body.bone_near(point) if body != null else 0


## Dov'è adesso quel punto del disegno, nel mondo, portato da quell'osso.
func point_on(bone: int, point: Vector2) -> Vector3:
	if body != null:
		return body.global_transform * body.carried_point(bone, point)
	var aside: float = (0.5 - point.x) if is_mirrored() else (point.x - 0.5)
	return feet + rush + _view.x * (aside * side) + _view.y * ((1.0 - point.y) * side + lift)


## Com'è girata verso chi guarda.
func facing_view() -> Basis:
	return _view


# --- Umori ---

## Un gesto: oltre a spostarla (DuelFigure), le ossa fanno il suo movimento (role), lungo quanto lui.
func play(gesture_asked: DuelGesture, way: Vector3, strength: float = 1.0) -> void:
	super(gesture_asked, way, strength)
	if _down or not _has(gesture_asked.role):
		return
	_gestures.append({"clip": move_name(gesture_asked.role), "time": 0.0, "seconds": gesture_asked.seconds(), "strength": minf(strength, 1.0), "left": 1.0, "leaves": 0.0})


func calm(seconds: float) -> void:
	super(seconds)
	_calm_bones(seconds)


# I movimenti dei gesti finiscono qui, sfumando in seconds secondi.
func _calm_bones(seconds: float) -> void:
	for playing: Dictionary in _gestures:
		playing["leaves"] = maxf(playing["leaves"], 1.0 / maxf(seconds, 0.01))


# Quali umori porta il corpo, e quanto: prima quelli che durano, poi i gesti.
func _feel_bones(delta: float) -> void:
	var pace: float = delta * speed * drag
	var idle: bool = body.clip == move_name("stand") and not _down
	_resting = move_toward(_resting, 1.0 if idle else 0.0, pace / (MOOD_RETURNS if idle else MOOD_LEAVES))
	_weary_time += pace
	_scared_time += pace
	# Chi è pronto si tende col tempo vero, anche se il mondo rallenta.
	_ready_time += delta * speed
	var able: float = (1.0 - fallen) * (1.0 - depth) * _resting
	var awake: float = 1.0 - WEARY_SHOWS * clampf(tired, 0.0, 1.0)
	var moods: Array[Array] = []
	for lasting: Array in [["tired", tired, _weary_time], ["scared", _fear() * awake, _scared_time], ["ready", poised * awake, _ready_time]]:
		var much: float = clampf(lasting[1], 0.0, 1.0) * able
		if much > 0.001 and _has(lasting[0]):
			moods.append([move_name(lasting[0]), much, lasting[2]])
	for playing: Dictionary in _gestures:
		playing["time"] += pace
		playing["left"] -= pace * (playing["leaves"] as float)
		var share: float = (playing["time"] as float) / maxf(playing["seconds"], 0.01)
		var enters: float = smoothstep(0.0, GESTURE_IN, playing["time"])
		var ends: float = smoothstep(0.0, GESTURE_OUT, (playing["seconds"] as float) - (playing["time"] as float))
		var much: float = (playing["strength"] as float) * enters * ends * clampf(playing["left"], 0.0, 1.0)
		if much > 0.001:
			moods.append([playing["clip"], much, minf(share, 1.0) * body.clip_seconds(playing["clip"])])
	_gestures = _gestures.filter(func(playing: Dictionary) -> bool: return playing["left"] > 0.0 and playing["time"] < playing["seconds"])
	body.moods = moods


# --- I momenti ---

## Il movimento di quel momento, o quello fermo se il mostro non ce l'ha.
func move_name(role: String) -> StringName:
	return StringName(body.data.roles.get(role, body.data.roles["stand"]) as String)


# Fa il movimento di quel momento, coi suoi passaggi (beats) nei secondi chiesti: il primo è quanto
# ci mette ad arrivare al primo passaggio, e così via. Con 0 parte già da lì.
func _act(role: String, seconds: PackedFloat32Array) -> void:
	if body == null or _down or not body.data.roles.has(role):
		return
	body.pace = 1.0
	# Chi agisce smette di esultare o di trasalire.
	_calm_bones(GESTURE_OUT)
	body.play_to(move_name(role), seconds, BLEND)


func _on_clip_ended(_clip: StringName) -> void:
	if not _down:
		body.play(move_name("stand"), REST_BLEND)


func strike(reach: Vector3, charge: float, dash: float, back: float) -> void:
	super(reach, charge, dash, back)
	_act("hit", [charge, dash, _contact(), back])


func leap(reach: Vector3, charge: float, flight: float, height: float, back: float) -> void:
	super(reach, charge, flight, height, back)
	_act("leap" if _has("leap") else "hit", [charge, flight, _contact(), back])


func cast(toward: Vector3, charge: float, back: float) -> void:
	super(toward, charge, back)
	_act("cast" if _has("cast") else "hit", [charge, _config.cast_seconds, _contact(), back])


func place(toward: Vector3, charge: float, back: float) -> void:
	super(toward, charge, back)
	if _has("place"):
		_act("place", [charge, _config.cast_seconds, _contact(), back])


func look_up(charge: float, hold: float) -> void:
	super(charge, hold)
	_act("call", [charge, hold])


func gather(seconds: float, hold: float) -> void:
	super(seconds, hold)
	_act("help", [seconds, hold])


func lunge(offset: Vector3, out: float, back: float) -> void:
	super(offset, out, back)
	_act("dodge", [out, back])


func hop_home(height: float, seconds: float) -> void:
	super(height, seconds)
	_act("hop", [seconds])


func snap_home() -> void:
	super()
	if body != null and not _down:
		body.play(move_name("stand"), 0.0)


func recoil(push: Vector3, delay: float = 0.0) -> void:
	super(push, delay)
	if body != null:
		_run().tween_callback(_act.bind("hurt", PackedFloat32Array())).set_delay(delay)


## Nella mano che la tiene: si dibatte.
func struggle() -> void:
	super()
	_act("hurt", [])


func fall() -> void:
	super()
	_act("fall", [fall_seconds])
	_down = true


func rise() -> void:
	super()
	_down = false
	_act("rise", [])


## Subito stesa, o subito in piedi, senza la caduta (il bivacco). start = a che punto del respiro.
func lie(down: bool, start: float = 0.0) -> void:
	_down = down
	fallen = 1.0 if down else 0.0
	_resting = 0.0 if down else 1.0
	if body != null:
		_gestures.clear()
		body.play(move_name("fall" if down else "stand"), 0.0, INF if down else fposmod(start, body.clip_seconds(move_name("stand"))))
		body.move_on(STEP)


## Un altro prende il suo corpo (il cambio con la riserva): in piedi, riposato, senza niente
## di chi c'era prima.
func stand_again() -> void:
	for state: Tween in _states.values():
		if state.is_valid():
			state.kill()
	_states.clear()
	_down = false
	fallen = 0.0
	depth = 0.0
	visible = true
	tire(0.0)
	cower(0.0)
	brace(0.0)
	tired = 0.0
	wary = 0.0
	poised = 0.0


func _has(role: String) -> bool:
	return body != null and body.data.roles.has(role)


# Chi morde resta attaccato un po' di più di un'immagine che sbatte e torna.
func _contact() -> float:
	return _config.contact_seconds if body == null else _config.rig_contact_seconds
