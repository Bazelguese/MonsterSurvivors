class_name RigFigure
extends DuelFigure
## PROVA: un mostro del duello col corpo a ossa. È una DuelFigure come le altre (posto, colpi,
## lampi, tinta): il suo riquadro resta come misura e non si disegna, come fa il domatore.
## Il respiro e gli schiacciamenti di tutta l'immagine qui non servono: si muovono le ossa.

const RIG_SHADER: Shader = preload("res://shaders/rig_actor.gdshader")
const RIG_SHADOW: Shader = preload("res://shaders/rig_shadow.gdshader")

var body: RigBody
var _faces_left: bool = true
var _skin: ShaderMaterial
var _shade: ShaderMaterial
var _last_feet: Vector3 = Vector3.INF


func dress(rig: RigData, picture: Texture2D, height: float, ground: Vector3, mirrored: bool, config: DuelStageConfig) -> void:
	setup(picture, height, ground, mirrored, config)
	layers = 0
	_shadow.layers = 0
	_faces_left = not mirrored
	_skin = ShaderMaterial.new()
	_skin.shader = RIG_SHADER
	_skin.set_shader_parameter(&"sprite", rig.atlas)
	_skin.set_shader_parameter(&"picture", picture)
	_skin.set_shader_parameter(&"flip", mirrored)
	_shade = ShaderMaterial.new()
	_shade.shader = RIG_SHADOW
	_shade.render_priority = -1
	_shade.set_shader_parameter(&"sprite", rig.atlas)
	_shade.set_shader_parameter(&"shadow_reach", config.shadow_reach)
	_shade.set_shader_parameter(&"shadow_color", config.shadow_color)
	TerrainData.teach(null, _shade)
	body = RigBody.new()
	body.name = "Bones"
	body.top_level = true
	add_child(body)
	body.build(rig, _skin, _shade)
	body.play(move_name("stand"), 0.0)
	pose()


## Da che parte guarda (vero = a destra).
func turn_round(right: bool) -> void:
	_faces_left = not right
	_skin.set_shader_parameter(&"flip", right)
	pose()


func paint(what: StringName, value: Variant) -> void:
	super(what, value)
	if _skin != null:
		_skin.set_shader_parameter(what, value)


func face(tilt: float, turn: float) -> void:
	super(tilt, turn)
	if _shade != null:
		for named: StringName in [&"view_tilt", &"view_turn"]:
			_shade.set_shader_parameter(named, (_shadow.material_override as ShaderMaterial).get_shader_parameter(named))
	pose()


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


func pose() -> void:
	super()
	if body == null:
		return
	var way: float = 1.0 if _faces_left else -1.0
	body.global_transform = Transform3D(_view.scaled_local(Vector3(way * side, side, side)), feet + rush + knock + Vector3.UP * (lift + hover * _afloat()) + _view.x * jolt)


## Il movimento di quel momento (stand, go, hit, hurt, run).
func move_name(role: String) -> StringName:
	return StringName(body.data.roles[role] as String)


## L'attacco: si prepara, scatta fino a reach, colpisce e torna, coi tempi scritti nei suoi dati.
## Torna dopo quanti secondi il colpo arriva.
func attack(reach: Vector3) -> float:
	var from: Vector3 = feet
	var clip: StringName = move_name("hit")
	var beats: PackedFloat32Array = (body.data.clips[String(clip)] as Dictionary)["beats"]
	body.pace = 1.0
	body.play(clip, 0.06)
	var motion: Tween = _start()
	motion.tween_interval(beats[0])
	motion.tween_method(func(share: float) -> void:
		feet = from.lerp(reach, share)
		lift = side * beats[4] * sin(PI * share), 0.0, 1.0, beats[1] - beats[0]).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	motion.tween_interval(beats[2] - beats[1])
	motion.tween_method(func(share: float) -> void:
		feet = reach.lerp(from, smoothstep(0.0, 1.0, share))
		lift = side * beats[5] * 4.0 * share * (1.0 - share), 0.0, 1.0, beats[3] - beats[2])
	return beats[1]


func hurt(push: Vector3) -> void:
	body.pace = 1.0
	body.play(move_name("hurt"), 0.02)
	recoil(push)
