class_name EliteBody
extends Node3D
## Il corpo con le ossa di un élite, ancora corrotto. Lo muove EliteBones, che gli dice come sta nell'orda
## (ElitePose) e cosa sta per fare: qui si sceglie il movimento. Non decide niente del gioco.

const SKIN: Shader = preload("res://shaders/elite_body.gdshader")
## Dopo che è di nuovo in piedi il tempo a terra può ripartire: se ne resta così tanto in più, torna giù.
const BACK_DOWN: float = 0.25

enum Doing { WALK, CHARGE, STRIKE, FLINCH, LIE, RISE }

var config: EliteBonesConfig
var terrain: TerrainData
var body: RigBody

var _skin: ShaderMaterial
var _shade: ShaderMaterial
# La sagoma dietro le rocce della mappa; null = niente.
var _outline: ShaderMaterial
# Dove poggia il disegno (Footing), com'è e girato; vuoto = sta sospeso. E quanto conta adesso (0 = steso).
var _footings: Array[PackedFloat32Array] = []
var _turned: int = -1
var _planted: float = 1.0
var _doing: Doing = Doing.WALK
# Secondi che mancano perché il gesto si possa interrompere.
var _busy: float = 0.0
var _gait: int = -1
var _gaits: Array[StringName] = []
# Quanto va ogni passo quando il disegno è grande 1.
var _gait_speeds: PackedFloat32Array = PackedFloat32Array()
var _speed: float = 0.0
var _last: Vector2 = Vector2.INF
var _clock: float = 0.0
var _stagger: int = 0
var _defeated_for: float = 0.0
var _slump: float = 0.0
# La mossa che deve ancora cominciare a caricare, e fra quanto colpisce.
var _due_move: TechniqueData
var _due_in: float = 0.0
var _tilt: float = 45.0
var _turn: float = 0.0


## look = il disegno intero e i suoi occhi (CorruptionConfig.look_of).
func build(rig: RigData, look: Array, corruption: CorruptionConfig, shade_config: SpriteShadeConfig, pose: ElitePose) -> void:
	_skin = ShaderMaterial.new()
	_skin.shader = SKIN
	corruption.apply(_skin)
	_skin.set_shader_parameter(&"sprite", rig.atlas)
	_skin.set_shader_parameter(&"whole", look[0])
	_skin.set_shader_parameter(&"eyes", look[1])
	_shade = EvolutionView.make_shade(rig, shade_config, terrain, _tilt, 0.0)
	body = EvolutionView.add_body(self, rig, _skin, _shade)
	body.keep_open(look[2])
	body.clip_ended.connect(_on_clip_ended)
	var found: Array = []
	for role: String in config.gaits:
		if rig.roles.has(role):
			found.append([body.ground_speed(_clip(role), 1.0), _clip(role)])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for one: Array in found:
		_gait_speeds.append(one[0])
		_gaits.append(one[1])
	if _outline != null:
		_outline.set_shader_parameter(&"whole", look[0])
		_outline.set_shader_parameter(&"eyes", look[1])
		_outline.set_shader_parameter(&"eye_color", corruption.eye_color)
		FigureSilhouette.dress(body.mesh_view, _outline, rig.atlas)
	if _shade != null and not rig.floats:
		# L'ombra parte da ogni zampa: quella lontana è disegnata più in alto, e in grande si vedrebbe staccata.
		_footings = [Footing.of_picture(look[0], false), Footing.of_picture(look[0], true)]
		_shade.set_shader_parameter(&"footings", _footings[0].size())
		_shade.set_shader_parameter(&"footing_mean", Footing.mean(_footings[0]))
	face(_tilt, _turn)
	appear(pose)


## Prima di build: come si vede quando la mappa lo copre (FigureSilhouette.make_elite).
func outline_with(outline: ShaderMaterial) -> void:
	_outline = outline


func show_outline(shown: bool) -> void:
	FigureSilhouette.teach_view(_outline, shown)


## Compare adesso, a cose cominciate (appena pronto, o riacceso): si mette com'è l'élite, senza rifare la strada.
func appear(pose: ElitePose) -> void:
	_due_move = null
	_stagger = pose.stagger
	_last = Vector2.INF
	_busy = 0.0
	body.pace = 1.0
	if pose.downed:
		_doing = Doing.LIE
		body.play(_clip("fall"), 0.0, INF)
		_defeated_for = config.defeat_slide_seconds
	else:
		_doing = Doing.WALK
		_gait = -1
		body.play(_clip("stand"), 0.0)


func face(tilt: float, turn: float) -> void:
	_tilt = tilt
	_turn = turn
	if not is_inside_tree():
		return
	global_basis = CameraConfig.sprite_basis(tilt, turn)
	if _shade != null:
		SpriteShadeConfig.set_tilt(_shade, tilt)
		SpriteShadeConfig.set_turn(_shade, turn)


## Un numero dell'aspetto dell'orda (luci, raffica, bordo).
func paint(named: StringName, value: Variant) -> void:
	_skin.set_shader_parameter(named, value)


# --- Cosa sta per fare ---

## Ha segnato un colpo a terra, che arriva fra tanti secondi.
func charge(move: TechniqueData, seconds: float) -> void:
	_due_move = move
	_due_in = seconds


## Il colpo è partito: da qui può tornare a camminare.
func strike() -> void:
	if _doing == Doing.CHARGE:
		_doing = Doing.STRIKE
		_busy = config.after_seconds.x


## Il colpo è andato perso.
func break_off() -> void:
	_due_move = null
	if _doing == Doing.CHARGE:
		_walk_again()


# --- Ogni fotogramma ---

func step(pose: ElitePose, delta: float) -> void:
	if delta > 0.0:
		_measure(pose, delta)
		_busy = maxf(_busy - delta, 0.0)
		_choose(pose)
		if not pose.stone:
			_clock += delta
			_feel(pose, delta)
			body.move_on(delta)
	_place(pose, delta)
	_stagger = pose.stagger


func _measure(pose: ElitePose, delta: float) -> void:
	var at: Vector2 = Vector2(pose.place.x, pose.place.z)
	var gone: float = at.distance_to(_last) / delta if _last != Vector2.INF else 0.0
	_last = at
	# Spinto da un colpo non cammina: tiene il passo che aveva.
	if pose.walks or gone < config.move_min_speed:
		_speed = lerpf(_speed, gone, minf(delta / maxf(config.speed_seconds, delta), 1.0))
	if pose.defeated:
		_defeated_for += delta


func _choose(pose: ElitePose) -> void:
	if pose.downed:
		_due_move = null
		_lie(pose)
		return
	if _doing == Doing.LIE:
		# Rimesso in piedi prima che cominciasse a rialzarsi.
		_rise(config.rise_late)
	if _due_move != null:
		_begin_charge(pose)
	if _doing == Doing.STRIKE and _busy <= 0.0 and _speed > config.move_min_speed:
		_walk_again()
	if _doing == Doing.WALK or _doing == Doing.FLINCH:
		if pose.stagger > _stagger:
			_doing = Doing.FLINCH
			body.pace = maxf(body.clip_seconds(_clip("hurt")) / config.flinch_seconds, 1.0)
			body.play(_clip("hurt"), 0.05)
		elif pose.struck and _doing == Doing.WALK:
			_act("hit", PackedFloat32Array([0.0, config.touch_seconds.x, config.touch_seconds.y, config.touch_seconds.z]), 0.05)
			_doing = Doing.STRIKE
			_busy = config.touch_seconds.x + config.touch_seconds.y
	if _doing == Doing.WALK:
		_walk(pose.side)


# Il gesto ha i suoi momenti nei dati: carico, colpisce, si ferma, è tornato. Il secondo cade col segno.
func _begin_charge(pose: ElitePose) -> void:
	var role: String = config.role_of(_due_move, body.data.roles)
	var hit: float = minf(config.strike_seconds, _due_in * 0.5)
	# Chi salta o carica stacca quando comincia a muoversi, e colpisce arrivando.
	if pose.flight.y > 0.0:
		hit = clampf(pose.flight.y, 0.02, maxf(_due_in - 0.05, 0.02))
	if config.held_roles.has(role):
		# Si mette in posa, e la tiene finché il segno non scatta.
		var up: float = minf(config.held_rise, _due_in * 0.5)
		_act(role, PackedFloat32Array([up, _due_in - up, config.after_seconds.x + config.after_seconds.y]), config.blend_seconds)
	else:
		_act(role, PackedFloat32Array([_due_in - hit, hit, config.after_seconds.x, config.after_seconds.y]), config.blend_seconds)
	_doing = Doing.CHARGE
	_due_move = null


func _act(role: String, seconds: PackedFloat32Array, fade: float) -> void:
	body.pace = 1.0
	_gait = -1
	body.play_to(_clip(role), seconds, fade)


func _lie(pose: ElitePose) -> void:
	if _doing == Doing.RISE:
		if pose.down_left > config.rise_early + BACK_DOWN:
			_doing = Doing.LIE
			body.pace = 1.0
			body.play(_clip("fall"), 0.2, INF)
	elif _doing != Doing.LIE:
		_doing = Doing.LIE
		body.pace = config.defeat_pace if pose.defeated else 1.0
		body.play(_clip("fall"), 0.06)
	elif pose.down_left <= config.rise_early:
		_rise(pose.down_left + config.rise_late)


# Si rialza, e finisce fra tanti secondi.
func _rise(seconds: float) -> void:
	_doing = Doing.RISE
	body.play(_clip("rise"), 0.05)
	body.pace = body.clip_seconds(_clip("rise")) / maxf(seconds, 0.1)


# Il passo più lento che ci sta dietro senza correre troppo: così i piedi non scivolano.
func _walk(side: float) -> void:
	var wanted: int = -1
	if _speed > config.move_min_speed and not _gaits.is_empty():
		wanted = _closest_gait(side) if _footless() else _planted_gait(side)
	if wanted != _gait:
		# Da un passo all'altro si resta allo stesso punto del giro.
		var share: float = body.clip_time / body.clip_seconds(body.clip) if _gait >= 0 and wanted >= 0 else 0.0
		var named: StringName = _clip("stand") if wanted < 0 else _gaits[wanted]
		_gait = wanted
		body.play(named, config.blend_seconds, share * body.clip_seconds(named))
	body.pace = 1.0 if wanted < 0 else clampf(_speed / (_gait_speeds[wanted] * side), config.pace_lazy if _footless() else config.pace_min, maxf(_quickest(side), config.pace_hurried if not _footless() and wanted < _gaits.size() - 1 else 0.0))


# Chi poggia i piedi: il passo più lento che ci sta dietro, perché non pattinino.
func _planted_gait(side: float) -> int:
	# Un po' di margine perché non cambi di continuo, ma non se intanto quello che fa va già al rallentatore.
	var steady: bool = _gait >= 0 and _speed > _gait_speeds[_gait] * side * config.pace_lazy
	for k: int in _gaits.size():
		var room: float = 1.0 - config.gait_room if steady and k < _gait else 1.0
		if _speed <= _gait_speeds[k] * side * _quickest(side) * room:
			# Meglio quello prima un po' di fretta che questo al rallentatore.
			if k > 0 and _speed < _gait_speeds[k] * side * config.pace_lazy and _speed <= _gait_speeds[k - 1] * side * config.pace_hurried * (1.0 if _gait != k else 1.0 - config.gait_room):
				return k - 1
			return k
	return _gaits.size() - 1


# Chi vola, nuota o striscia: il passo che va stirato di meno. Se non torna preciso non si vede.
func _closest_gait(side: float) -> int:
	var best: int = _gait
	var least: float = absf(log(_speed / (_gait_speeds[_gait] * side))) - config.gait_room if _gait >= 0 else INF
	for k: int in _gaits.size():
		var off: float = absf(log(_speed / (_gait_speeds[k] * side)))
		if off < least:
			least = off
			best = k
	return best


func _footless() -> bool:
	return body.data.floats or body.data.legs.is_empty()


# Chi è piccolo può andare a passettini più svelti; un Colosso no.
func _quickest(side: float) -> float:
	return config.pace_max * maxf(sqrt(config.common_side / side), 1.0)


func _walk_again() -> void:
	_doing = Doing.WALK
	_gait = -2


func _on_clip_ended(_named: StringName) -> void:
	if _doing != Doing.LIE:
		_walk_again()


# Stordito sta in piedi ma si affloscia.
func _feel(pose: ElitePose, delta: float) -> void:
	_slump = move_toward(_slump, 1.0 if pose.stunned and body.clip == _clip("stand") else 0.0, delta / config.mood_seconds)
	var moods: Array[Array] = []
	if _slump > 0.0 and body.data.roles.has("tired"):
		moods.append([_clip("tired"), _slump, _clock])
	body.moods = moods


func _place(pose: ElitePose, delta: float) -> void:
	var at: Vector2 = Vector2(pose.place.x, pose.place.z)
	if pose.defeated:
		var share: float = clampf(_defeated_for / config.defeat_slide_seconds, 0.0, 1.0)
		at = at.lerp(pose.center, 1.0 - (1.0 - share) * (1.0 - share))
	var ground: Vector3 = TerrainData.ground(terrain, at)
	global_position = ground + Vector3.UP * pose.place.y
	# Le ossa sono scritte col muso a sinistra.
	body.scale = Vector3(-pose.side if pose.looks_right else pose.side, pose.side, pose.side)
	_skin.set_shader_parameter(&"mirror", -1.0 if pose.looks_right != body.data.flipped else 1.0)
	_skin.set_shader_parameter(&"anim_time", _clock)
	_skin.set_shader_parameter(&"feet", global_position)
	_skin.set_shader_parameter(&"side", pose.side)
	_skin.set_shader_parameter(&"light", pose.light)
	_skin.set_shader_parameter(&"petrified", 1.0 if pose.stone else 0.0)
	if _shade != null:
		_shade.set_shader_parameter(&"feet_height", ground.y)
		_plant(pose, ground, delta)


# Steso, il terreno è uno solo: le zampe non contano più.
func _plant(pose: ElitePose, ground: Vector3, delta: float) -> void:
	if _footings.is_empty():
		return
	var turned: int = int(pose.looks_right != body.data.flipped)
	if turned != _turned:
		_turned = turned
		_shade.set_shader_parameter(&"footing", _footings[turned])
	_planted = move_toward(_planted, 0.0 if pose.downed else 1.0, delta / config.plant_seconds)
	_shade.set_shader_parameter(&"footing_share", _planted)
	_shade.set_shader_parameter(&"footing_at", ground)
	_shade.set_shader_parameter(&"footing_wide", pose.side)


func _clip(role: String) -> StringName:
	return StringName(body.data.roles.get(role, body.data.roles["stand"]) as String)


# --- Per le prove ---

func doing() -> Doing:
	return _doing


func gait() -> StringName:
	return _gaits[_gait] if _gait >= 0 else &""


## Quanto scivolano i piedi: strada vera meno strada del passo, in unità al secondo.
func slip(side: float) -> float:
	return absf(_speed - _gait_speeds[_gait] * side * body.pace) if _gait >= 0 else 0.0
