class_name FieldBones
extends Node3D
## Il corpo a ossa di un mostro nella partita (docs/PIANO_SCHELETRI.md, passi SK5 e SK6). Sta attaccato
## allo sprite del mostro, che resta come telaio (dove sta, verso dove guarda, tinta, bagliori) ma
## non si disegna. La Squadra gli dice quanta strada fa e cosa succede; lui sceglie il passo che ci
## sta dietro, attacca, incassa, cade e si rialza. Porta con sé ombra e contorno luminoso, che così
## seguono la posa.

const SKIN: Shader = preload("res://shaders/rig_field.gdshader")
const SHADOW: Shader = preload("res://shaders/rig_shadow.gdshader")
const GLOW: Shader = preload("res://shaders/rig_glow.gdshader")
const GLOW_COPIES: int = 8
## Il contorno sta appena dietro al corpo (in altezze del mostro).
const GLOW_BEHIND: float = -0.01
## Nella partita ci si passa addosso: il corpo deve essere quasi piatto, se no un nemico o un compagno
## finisce fra un pezzo e l'altro. Più sottile di così, da lontano i pezzi sfarfallerebbero.
const LAYER_GAP: float = 0.002
## Due compagni proprio sullo stesso piano: ognuno sta un filo più avanti di quello prima, più di quanto
## è spesso un corpo, così uno copre l'altro per intero.
const RANK_GAP: float = 0.03
const RANKS: int = 4
const SHADOW_NAMES: Array[StringName] = [&"view_tilt", &"view_turn", &"feet_height"]
## Dal più lento al più veloce; chi non ha il galoppo si ferma alla corsa.
const GAITS: PackedStringArray = ["go", "run", "gallop"]
## Il passo di chi va mezzo sepolto: non è fra quelli scelti dalla velocità.
const DIGGING: int = 99

var body: RigBody
var config: FieldBonesConfig

var _sprite: Sprite3D
var _skin: ShaderMaterial
var _shade: ShaderMaterial
var _glow: ShaderMaterial
var _glow_views: Array[MeshInstance3D] = []
var _faces_right: bool = false
## Alto quanto, in unità del mondo e nello spazio dello sprite.
var _tall: float = 1.0
var _side: float = 1.0
var _speed: float = 0.0
## Il passo di adesso (-1 = fermo) e i passi che ha, dal più lento, con la loro velocità.
var _gait: int = -1
var _gaits: Array[StringName] = []
var _gait_speeds: PackedFloat32Array = PackedFloat32Array()
## Sta facendo un gesto; dopo questi secondi, se si sposta, può smettere.
var _acting: bool = false
var _busy_left: float = 0.0
var _down: bool = false
var _tired: float = 0.0
var _panting: bool = false
var _poised: float = 0.0
var _mood_time: float = 0.0
var _hurt_rest: float = 0.0
## Quanto è sceso nella terra (0-1), per chi ha il movimento "dig". ridden = porta il domatore: resta fuori.
var buried: float = 0.0
var ridden: bool = false
var _digs: bool = false
## I punti del disegno che qualcuno segue (bagliori sulla maschera), con l'osso che li porta.
var _point_bones: Dictionary[Vector2, int] = {}
## Il punto della sella (StageData.saddle_point) e l'osso che lo porta.
var _seat_point: Vector2 = Vector2.INF
var _seat_bone: int = 0


## sprite = quello già messo a posto dalla Squadra; shadow = l'ombra del disegno intero, da cui
## prende verso e altezza (null = niente ombra); rank = quale mostro della squadra è.
func setup(rig: RigData, sprite: Sprite3D, faces_right: bool, tall: float, numbers: FieldBonesConfig, shadow: ShaderMaterial, rank: int = 0) -> void:
	config = numbers
	_sprite = sprite
	_faces_right = faces_right
	_tall = tall
	_side = sprite.texture.get_height() * sprite.pixel_size
	_skin = ShaderMaterial.new()
	_skin.shader = SKIN
	_skin.set_shader_parameter(&"sprite", rig.atlas)
	if shadow != null:
		_shade = ShaderMaterial.new()
		_shade.shader = SHADOW
		_shade.render_priority = -1
		for uniform: Dictionary in SHADOW.get_shader_uniform_list():
			var value: Variant = shadow.get_shader_parameter(uniform["name"])
			if value != null:
				_shade.set_shader_parameter(uniform["name"], value)
		_shade.set_shader_parameter(&"sprite", rig.atlas)
	name = "Bones"
	sprite.add_child(self)
	body = RigBody.new()
	body.layer_gap = LAYER_GAP
	add_child(body)
	body.build(rig, _skin, _shade)
	body.position.z = _side * RANK_GAP * (rank % RANKS)
	body.mesh_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _shade != null:
		body.shadow_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.clip_ended.connect(_on_clip_ended)
	for gait: String in GAITS:
		if rig.roles.has(gait):
			_gaits.append(_clip(gait))
			_gait_speeds.append(body.ground_speed(_clip(gait), tall))
	_digs = rig.roles.has("dig")
	body.play(_clip("stand"), 0.0)
	follow(shadow)


## Un passo della partita. moved = strada fatta (unità), lifted = lo porta in aria una mossa,
## waiting = fermo in attesa di lanciare. Vero se ha appena finito un giro di passo (per la polvere).
func advance(moved: float, lifted: bool, waiting: bool, delta: float) -> bool:
	if delta <= 0.0:
		return false
	_speed = lerpf(_speed, moved / delta, 1.0 if config.speed_seconds <= 0.0 else minf(delta / config.speed_seconds, 1.0))
	_busy_left = maxf(_busy_left - delta, 0.0)
	_hurt_rest = maxf(_hurt_rest - delta, 0.0)
	if _acting and config.breaks_off and _busy_left <= 0.0 and _speed > config.move_min_speed and not _down:
		_acting = false
		_gait = -2
	if _digs:
		# Una volta sotto, per uscire deve rallentare un po' di più.
		var deep: bool = _speed > config.dig_min_speed * (1.0 - config.gait_room if buried > 0.0 else 1.0)
		buried = move_toward(buried, 1.0 if deep and not (ridden or lifted or _down) else 0.0, delta / config.dig_seconds)
	if not _acting and not _down and not lifted:
		_choose_gait()
	_poised = move_toward(_poised, 1.0 if waiting and not _acting else 0.0, delta / config.mood_seconds)
	_feel(delta)
	var before: float = body.clip_time
	body.move_on(delta)
	return _gait >= 0 and not _acting and body.clip_time < before


## Prende verso, tinta e ombra dal disegno intero. Va chiamata quando la Squadra l'ha mosso.
func follow(shadow: ShaderMaterial) -> void:
	# Le ossa sono scritte col muso a sinistra.
	var right: bool = _sprite.flip_h != _faces_right
	body.scale = Vector3(-_side if right else _side, _side, _side)
	_skin.set_shader_parameter(&"tint", _sprite.modulate)
	if _shade != null and shadow != null:
		for named: StringName in SHADOW_NAMES:
			_shade.set_shader_parameter(named, shadow.get_shader_parameter(named))


## Da così vicino che si vedono le zampe: l'ombra parte da ognuna (footing, da Footing; vuoto = come sempre). at =
## fra i piedi, a terra; wide = quanto è largo il disegno intero.
func stand_on(footing: PackedFloat32Array, at: Vector3, wide: float) -> void:
	if _shade == null:
		return
	_shade.set_shader_parameter(&"footings", footing.size())
	if footing.is_empty():
		return
	_shade.set_shader_parameter(&"footing", footing)
	_shade.set_shader_parameter(&"footing_mean", Footing.mean(footing))
	_shade.set_shader_parameter(&"footing_wide", wide)
	_shade.set_shader_parameter(&"footing_at", at)


# --- Passo ---

# Il passo più lento che ci sta dietro senza correre troppo: così i piedi non scivolano.
func _choose_gait() -> void:
	if _digs and buried > 0.5:
		if _gait != DIGGING:
			_gait = DIGGING
			body.play(_clip("dig"), config.blend_seconds)
		body.pace = clampf(_speed / body.ground_speed(_clip("dig"), _tall), config.pace_min, config.pace_max)
		return
	var wanted: int = -1
	if _speed > config.move_min_speed and not _gaits.is_empty():
		wanted = _gaits.size() - 1
		for k: int in _gaits.size():
			# Per tornare a un passo più lento la velocità deve scendere un po' di più.
			var room: float = 1.0 - config.gait_room if k < _gait else 1.0
			if _speed <= _gait_speeds[k] * config.pace_max * room:
				wanted = k
				break
	if wanted != _gait:
		# Da un passo all'altro si resta allo stesso punto del giro.
		var share: float = body.clip_time / body.clip_seconds(body.clip) if _gait >= 0 and wanted >= 0 else 0.0
		_gait = wanted
		var named: StringName = _clip("stand") if wanted < 0 else _gaits[wanted]
		body.play(named, config.blend_seconds, share * body.clip_seconds(named))
	body.pace = 1.0 if wanted < 0 else clampf(_speed / _gait_speeds[wanted], config.pace_min, config.pace_max)


# --- Gesti ---

## Attacca: seconds = quanto ci mette ad arrivare, a stare addosso, a tornare.
func act(role: String, seconds: Vector3) -> void:
	if _down:
		return
	var named: String = role if body.data.roles.has(role) else "hit"
	body.pace = 1.0
	_acting = true
	_gait = -1
	_busy_left = seconds.x + seconds.y
	# Il primo passaggio è la carica: in partita il colpo parte subito.
	body.play_to(_clip(named), PackedFloat32Array([0.0, seconds.x, seconds.y, seconds.z]), minf(config.blend_seconds, seconds.x))


## Un balzo da un posto all'altro: arriva dopo questi secondi, poi ammortizza. Quanto sale lo decide la Squadra.
func jump(seconds: float) -> void:
	if _down or (_acting and _busy_left > 0.0):
		return
	body.pace = 1.0
	_acting = true
	_gait = -1
	_busy_left = seconds
	body.play_to(_clip("hop"), PackedFloat32Array([seconds]), minf(config.blend_seconds, seconds * 0.4))


## Sta scivolando (il movimento "slide"): allora lascia la bava.
func is_sliding() -> bool:
	return not _acting and _gait >= 0 and body.data.roles.has("slide") and body.clip == _clip("slide")


## Esulta sul posto (un compagno è evoluto).
func cheer() -> void:
	if _down:
		return
	_acting = true
	_gait = -1
	_busy_left = 0.0
	body.pace = 1.0
	body.play(_clip("joy"), config.blend_seconds)


## Un colpo preso: trasale, se non sta già facendo altro.
func hurt() -> void:
	if _down or _acting or _hurt_rest > 0.0:
		return
	_hurt_rest = config.hurt_rest_seconds
	_acting = true
	_gait = -1
	body.pace = 1.0
	body.play(_clip("hurt"), 0.05)


## Ansima (il ghepardo senza fiato): sta curvo come chi ha poca vita.
func set_panting(panting: bool) -> void:
	_panting = panting


func set_life(share: float) -> void:
	_tired = 1.0 if share > 0.0 and share <= config.tired_life else 0.0


func fall() -> void:
	if _down:
		return
	_down = true
	_acting = false
	body.pace = 1.0
	body.play(_clip("fall"), 0.05)


func rise() -> void:
	if not _down:
		return
	_down = false
	_acting = true
	_gait = -1
	_busy_left = 0.0
	body.play(_clip("rise"), 0.05)


func is_down() -> bool:
	return _down


func _on_clip_ended(_named: StringName) -> void:
	if _down:
		return
	_acting = false
	# Il prossimo passo si sceglie da capo, partendo da qui.
	_gait = -2


func _clip(role: String) -> StringName:
	return StringName(body.data.roles.get(role, body.data.roles["stand"]) as String)


# Stanco e pronto a lanciare: solo da fermo, sopra il respiro.
func _feel(delta: float) -> void:
	_mood_time += delta
	var idle: bool = body.clip == _clip("stand") and not _down
	var moods: Array[Array] = []
	if idle:
		var worn: float = 1.0 if _panting else _tired
		if worn > 0.0 and body.data.roles.has("tired"):
			moods.append([_clip("tired"), worn * (1.0 - _poised), _mood_time])
		if _poised > 0.0 and body.data.roles.has("ready"):
			moods.append([_clip("ready"), _poised, _mood_time])
	body.moods = moods


# --- Contorno e bagliori ---

## Il contorno luminoso (strength 0 = spento). width = quanto sporge, in altezze del disegno.
func glow(strength: float, color: Color, width: float) -> void:
	if strength <= 0.0:
		for view: MeshInstance3D in _glow_views:
			view.visible = false
		return
	if _glow == null:
		_make_glow()
	_glow.set_shader_parameter(&"strength", strength)
	_glow.set_shader_parameter(&"glow_color", color)
	for k: int in _glow_views.size():
		var way: Vector2 = Vector2.from_angle(TAU * k / _glow_views.size()) * width
		_glow_views[k].position = Vector3(way.x, way.y, GLOW_BEHIND)
		_glow_views[k].visible = true


# Si fa la prima volta che serve.
func _make_glow() -> void:
	_glow = ShaderMaterial.new()
	_glow.shader = GLOW
	_glow.render_priority = -1
	_glow.set_shader_parameter(&"sprite", body.data.atlas)
	for k: int in GLOW_COPIES:
		var view: MeshInstance3D = MeshInstance3D.new()
		view.name = "Glow%d" % k
		view.mesh = body.mesh_view.mesh
		view.skin = body.mesh_view.skin
		view.material_override = _glow
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(view)
		view.skeleton = ^".."
		_glow_views.append(view)


## Dov'è adesso un punto del disegno (quota da sinistra e dall'alto), nello spazio dello sprite:
## lo porta l'osso che muove quel pezzo.
func place_of(point: Vector2) -> Vector3:
	if not _point_bones.has(point):
		_point_bones[point] = body.bone_near(point)
	return body.transform * body.carried_point(_point_bones[point], point)



## La schiena in quel punto del disegno, nello spazio dello sprite: dov'è e quanto è piegata (w, radianti). La
## porta l'osso da cui parte tutto il corpo: mai un mantello, un'ala o un ciuffo, che ci svolazzano sopra.
func seat_at(point: Vector2) -> Vector4:
	if point != _seat_point:
		_seat_point = point
		_seat_bone = body.bone_near(point)
		while body.data.bone_parents[_seat_bone] >= 0:
			_seat_bone = body.data.bone_parents[_seat_bone]
	var here: Vector3 = body.transform * body.carried_point(_seat_bone, point)
	var along: Vector3 = body.transform * body.carried_point(_seat_bone, point + Vector2(0.1, 0.0)) - here
	var slope: float = atan2(along.y, along.x) if along.x >= 0.0 else -atan2(along.y, -along.x)
	return Vector4(here.x, here.y, here.z, slope * config.saddle_lean)
