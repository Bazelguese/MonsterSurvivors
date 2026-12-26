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

## Il corpo (null = si vede il disegno intero).
var body: RigBody
var _faces_left: bool = true
var _skin: ShaderMaterial
var _shade: ShaderMaterial
var _last_feet: Vector3 = Vector3.INF
## È a terra: resta nell'ultima posa della caduta.
var _down: bool = false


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
	_skin.shader = RIG_SHADER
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
	body.play(move_name("fall" if _down else "stand"), 0.0, INF if _down else 0.0)
	_last_feet = Vector3.INF
	pose()


## Da che parte guarda (vero = a destra).
func turn_round(right: bool) -> void:
	_faces_left = not right
	_skin.set_shader_parameter(&"flip", right != body.data.flipped)
	pose()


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
	body.move_on(delta * speed * drag)


## Pieghe, schiacciamenti e respiro dell'immagine intera qui non servono: si muovono le ossa.
## Restano gli umori, che per ora valgono per tutto il corpo.
func pose() -> void:
	super()
	if body == null:
		return
	var able: float = (1.0 - fallen) * (1.0 - depth)
	var mood: Vector4 = _mood() * able
	var size: Vector2 = swell * _mood_shape(able)
	var way: float = 1.0 if _faces_left else -1.0
	var bent: Basis = _view * Basis(Vector3.BACK, deg_to_rad(mood.z))
	body.global_transform = Transform3D(bent.scaled_local(Vector3(way * side * size.x, side * size.y, side)),
			feet + knock + _mood_step() * able + Vector3.UP * (lift + hover * _afloat() + mood.y * side) - _view.y * (side * depth) + _view.x * jolt)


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


func fall() -> void:
	super()
	_act("fall", [fall_seconds])
	_down = true


func rise() -> void:
	super()
	_down = false
	_act("rise", [])


func _has(role: String) -> bool:
	return body != null and body.data.roles.has(role)


# Chi morde resta attaccato un po' di più di un'immagine che sbatte e torna.
func _contact() -> float:
	return _config.contact_seconds if body == null else _config.rig_contact_seconds
