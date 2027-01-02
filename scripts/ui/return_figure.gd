class_name ReturnFigure
extends Node3D
## Un élite battuto che torna piccolo: si strizza a battiti, sputa fumo e scende di stadio; il piccolo, ancora
## corrotto, aspetta, si libera col patto, corre dal domatore o scappa. La muove EliteReturn, col tempo del gioco.

signal sound_wanted(sound: SoundData)

enum Step { HOLD, CHANGE, WAIT, GREET, JOIN, FLEE, GONE }

const SKIN: Shader = preload("res://shaders/return_body.gdshader")
const SHRED: Shader = preload("res://shaders/return_shred.gdshader")
const SMOKE: Shader = preload("res://shaders/return_smoke.gdshader")
## Il cuore, dai piedi in su, in parti dell'altezza.
const HEART: float = 0.42
## Quando salta nel gesto "joy", in parti del gesto.
const HOP: Vector2 = Vector2(0.18, 0.75)
## Chi è svenuto con le sue ossa finisce di scivolare dov'è il corpo in tanti secondi.
const SETTLE_SECONDS: float = 0.24
## Un occhio più in mezzo di così (parte del disegno) non dice da che parte voltarsi.
const EYE_ASIDE: float = 0.03

var config: EliteReturnConfig
var shade_config: SpriteShadeConfig
var terrain: TerrainData
var map_shape: MapShape
var corruption: CorruptionConfig
var bones_config: FieldBonesConfig
## Per ogni stadio: il disegno intero e i suoi occhi (li prepara EliteReturn).
var looks: Array[Array] = []

var _step: Step = Step.HOLD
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
var _shred_view: MultiMeshInstance3D
var _smoke: ShaderMaterial
var _clouds: MultiMesh
# Quando batte (secondi), quanti colpi ha già dato e quanti ne ha già suonati.
var _beats: PackedFloat32Array = PackedFloat32Array()
var _beaten: int = 0
var _told: int = 0
var _clock: float = 0.0
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _feet: Vector2 = Vector2.ZERO
var _center: Vector2 = Vector2.ZERO
var _at: Vector2 = Vector2.ZERO
var _lying: float = 0.0
# Prima aveva un corpo con le ossa: è svenuto per davvero, non è un disegno steso sul fianco.
var _fainted: bool = false
var _right: bool = false
var _swaps: int = 0
var _tall: float = 1.0
# Da quanto si sta liberando dal viola (sotto zero = è ancora corrotto).
var _freeing: float = -1.0
var _tilt: float = 45.0
var _turn: float = 0.0
var _floats: bool = false
# Nel patto (PactFilm): la si guarda a gioco fermo. Dov'era, cosa guarda, da che parte sta meglio; il gesto che fa.
var _led: bool = false
var _stood: Vector2 = Vector2.ZERO
var _gaze: Vector2 = Vector2.INF
var _by_eye: bool = false
var _posed: bool = false
var _lift: float = 0.0
var _eye: Vector3 = Vector3.ZERO
var _eye_bone: int = -1
var _pact_done: bool = false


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
	_beats = config.beats(_stages.size() - 1)
	_add_smoke()
	_place()


## Un passo del gioco. tamer = dov'è il domatore.
func step(delta: float, tamer: Vector2) -> void:
	# Un corpo per fotogramma: farli tutti insieme si sentirebbe.
	if _bodies.size() < _stages.size():
		_build_next()
	if delta <= 0.0:
		return
	_time += delta
	_clock += delta
	_smoke.set_shader_parameter(&"clock", _clock)
	for skin: ShaderMaterial in _skins:
		skin.set_shader_parameter(&"anim_time", _clock)
	if _shreds != null:
		_shreds.set_shader_parameter(&"clock", (_shreds.get_shader_parameter(&"clock") as float) + delta)
	if _led:
		_turn_to_gaze()
	match _step:
		Step.CHANGE:
			_change()
		Step.WAIT when _led:
			if _body().clip != _clip("flinch"):
				_rest("ready")
		Step.WAIT:
			_look_at(tamer)
			if _body().clip != _clip("flinch"):
				_rest("ready" if _at.distance_to(tamer) < config.near else "tired")
		Step.GREET:
			if _time >= config.joy_after and _time - delta < config.joy_after:
				_body().play(_clip("joy"), 0.12)
				sound_wanted.emit(config.joy_sound)
		Step.JOIN:
			_run(tamer - _at, config.join_speed, delta)
			if _at.distance_to(tamer) < 0.7 or _time > config.join_seconds:
				_fade(1.0)
			else:
				_fade(1.0 - (_at.distance_to(tamer) - 0.7) / (config.join_speed * config.fade_seconds))
		Step.FLEE:
			_leave(tamer, delta)
	if _freeing >= 0.0:
		if _freeing < config.clean_seconds and _freeing + delta >= config.clean_seconds:
			# Non è più corrotto: gli occhi si possono chiudere.
			_body().keep_open(PackedVector3Array())
		_freeing += delta
		_skins[_swaps].set_shader_parameter(&"clean", clampf(_freeing / config.clean_seconds, 0.001, 1.0))
	if _step != Step.GONE:
		for body: RigBody in _bodies:
			if body.visible:
				body.move_on(delta)
	_place()


## L'orda non lo disegna più: da adesso batte.
func change() -> void:
	while _bodies.size() < _stages.size():
		_build_next()
	_step = Step.CHANGE
	_time = 0.0
	_change()
	_place()


## L'élite aveva già le ossa: from è il suo corpo, che è svenuto (o sta ancora cadendo) in at. Il primo corpo
## riprende da lì, chi viene dopo nasce svenuto allo stesso modo, e l'ultimo si rialza.
func lie(from: RigBody, at: Vector2) -> void:
	while _bodies.size() < _stages.size():
		_build_next()
	_fainted = true
	_lying = 0.0
	_feet = at
	for k: int in _bodies.size():
		_bodies[k].play(StringName(_bodies[k].data.roles["fall"] as String), 0.0, INF)
	if from.clip == _bodies[0].clip:
		_bodies[0].take_over(from)
	if _step == Step.CHANGE:
		_change()
		_place()


## È piccolo e in piedi, ancora corrotto: ringhia e aspetta.
func wake() -> void:
	_step = Step.WAIT
	_time = 0.0
	_at = _center
	_lying = 0.0
	_swaps = _stages.size() - 1
	for k: int in _bodies.size():
		_bodies[k].visible = k == _swaps
		_bodies[k].position = Vector3.ZERO
		_squeeze(k, 0.0, 0.0)
	_tall = _tall_of(_beats.size())
	_turner.position = Vector3.ZERO
	_body().scale = _scale_of(_swaps, _tall)
	_body().play(_clip("flinch"), 0.1)
	sound_wanted.emit(config.growl_sound)
	_place()


## Il patto è fatto: il viola si stacca, tornano i suoi colori, ed esulta.
func greet() -> void:
	_pact_done = true
	if is_free():
		# Si è già liberata, sotto gli occhi di chi ha stretto il patto: esulta soltanto.
		_step = Step.GREET
		_time = 0.0
		return
	_loosen()


func _loosen() -> void:
	_step = Step.GREET
	_time = 0.0
	_freeing = 0.0
	_add_shreds()
	_body().play(_clip("flinch"), 0.1)
	sound_wanted.emit(config.shed_sound)


## Va in riserva: corre dal domatore.
func join() -> void:
	_step = Step.JOIN
	_time = 0.0


## Nessuno l'ha preso: scappa, ancora corrotto.
func flee() -> void:
	if _step == Step.HOLD or _step == Step.CHANGE:
		_step = Step.GONE
		return
	_step = Step.FLEE
	_time = 0.0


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


# --- Nel patto ---

## Comincia o finisce la scena. Finita senza patto è ancora corrotta, dov'era.
func lead(on: bool) -> void:
	_led = on
	if on:
		_stood = _at
		_pact_done = false
		_find_eye()
		return
	_gaze = Vector2.INF
	_by_eye = false
	_posed = false
	_lift = 0.0
	_at = _stood
	visible = true
	tear(PackedVector2Array(), 0.0)
	if not _pact_done and _freeing >= 0.0:
		corrupt()
	_place()


## Per il regista: dove sta, quanto è grande, se vola, a che stadio è.
func cast() -> CardCast:
	var told: CardCast = CardCast.new()
	told.kind = CardCast.Kind.MONSTER
	told.at = _at
	told.size = EvolutionCast.figure_size(_monster.rig_at(_stages[_swaps]), absf(_body().scale.y))
	told.floats = _floats
	told.stage = _stages[_swaps]
	return told


## Guarda là. by_eye: o dall'altra parte, se così il suo occhio più grande sta a sinistra.
func look_from_now(at: Vector2, by_eye: bool) -> void:
	_gaze = at
	_by_eye = by_eye


func is_free() -> bool:
	return _freeing >= 0.0


## Il viola si stacca e tornano i suoi colori; at_once = è già successo.
func set_free(at_once: bool) -> void:
	if not is_free():
		_loosen()
	if at_once:
		_freeing = config.clean_seconds
		_skins[_swaps].set_shader_parameter(&"clean", 1.0)
		_body().keep_open(PackedVector3Array())
		_drop_shreds()


## Torna corrotta, e aspetta.
func corrupt() -> void:
	_step = Step.WAIT
	_time = 0.0
	_freeing = -1.0
	_skins[_swaps].set_shader_parameter(&"clean", 0.0)
	_body().keep_open(looks[_stages[_swaps]][2])
	_drop_shreds()
	_body().pace = 1.0
	_body().play(_clip("ready"), 0.15)


## Oltre questi punti ha già i suoi colori.
func tear(points: PackedVector2Array, tip: float) -> void:
	var skin: ShaderMaterial = _skins[_swaps]
	if not points.is_empty():
		skin.set_shader_parameter(&"torn", points)
	skin.set_shader_parameter(&"torn_tip", tip)


## Il suo occhio più grande adesso, e il suo bordo.
func biggest_eye() -> PackedVector3Array:
	var body: RigBody = _body()
	var at: Vector3 = body.global_transform * body.carried_point(_eye_bone, Vector2(_eye.x, _eye.y))
	return PackedVector3Array([at, at + global_basis.x.normalized() * _eye.z * absf(body.scale.y)])


## Fa il gesto della mossa.
func act(move: TechniqueData, _seconds: Vector3) -> void:
	_body().pace = 1.0
	_body().play(_clip(bones_config.role_of(move) if bones_config != null else "joy"), 0.1)


func pose(at: Vector2, lift: float, looks_right: bool) -> void:
	_posed = true
	_at = at
	_lift = lift
	_face_side(looks_right)
	_place()


func stop_acting() -> void:
	if _posed:
		_posed = false
		_at = _stood
		_lift = 0.0
		_rest("stand")


func _find_eye() -> void:
	_eye = Vector3(0.5, 0.4, 0.06)
	for eye: Vector3 in looks[_stages[_swaps]][2] as PackedVector3Array:
		if eye.z > _eye.z or _eye_bone == -1:
			_eye = eye
			_eye_bone = 0
	if _body().data.flipped:
		_eye.x = 1.0 - _eye.x
	_eye_bone = _body().bone_near(Vector2(_eye.x, _eye.y))


func _turn_to_gaze() -> void:
	if _posed or not _gaze.is_finite():
		return
	if _by_eye and absf(_eye.x - 0.5) > EYE_ASIDE:
		_face_side(_eye.x > 0.5)
	else:
		_look_at(_gaze)


func _drop_shreds() -> void:
	if _shred_view != null:
		_shred_view.queue_free()
		_shred_view = null
		_shreds = null


# --- Per le prove ---

func step_now() -> Step:
	return _step


func shown_stage() -> int:
	return _stages[_swaps]


func place() -> Vector2:
	return _at


## Quanto è alta adesso la figura (unità).
func tall() -> float:
	return _tall


## Quanto del viola se n'è andato (0-1).
func freed() -> float:
	return clampf(_freeing / config.clean_seconds, 0.0, 1.0)


# --- I battiti ---

# Prima di ogni battito si gonfia e si strizza; al battito sputa fumo e cambia corpo; poi si riapre, più piccolo.
func _change() -> void:
	while _told < _beats.size() and _time >= _beats[_told] - config.squeeze_seconds:
		sound_wanted.emit(config.beat_sounds[mini(_told, config.beat_sounds.size() - 1)])
		_told += 1
	while _beaten < _beats.size() and _time >= _beats[_beaten]:
		_puff(_beaten)
		_beaten += 1
		_swaps = mini(_beaten, _stages.size() - 1)
		if _fainted and _beaten == _beats.size():
			_get_up()
	var crush: float = 0.0
	var dark: float = 0.0
	var trembling: float = 0.0
	var up: float = 0.0
	_tall = _tall_of(0)
	for k: int in _beats.size():
		var since: float = _time - _beats[k]
		var from: float = _tall_of(k)
		var to: float = _tall_of(k + 1)
		var middle: float = sqrt(from * to)
		if since < 0.0:
			var share: float = clampf(1.0 + since / config.squeeze_seconds, 0.0, 1.0)
			var before: float = clampf(1.0 + (since + config.squeeze_seconds) / config.squeeze_seconds, 0.0, 1.0)
			crush = maxf(crush, share * share) - config.swell * sin(PI * 0.5 * before) * (1.0 - share)
			dark = maxf(dark, smoothstep(0.0, 0.8, share))
			trembling = maxf(trembling, maxf(before * 0.5, share))
			if since > -config.squeeze_seconds:
				_tall = lerpf(from, middle, share * share)
			break
		var opened: float = clampf(since / config.open_seconds, 0.0, 1.0)
		_tall = lerpf(middle, to, 1.0 - (1.0 - opened) * (1.0 - opened))
		# Si riapre di scatto, passa oltre e si ferma tremando.
		crush = exp(-since / config.ring_seconds * 3.0) * cos(minf(since / config.open_seconds, 6.0) * PI * 0.5)
		dark = 1.0 - smoothstep(config.open_seconds, config.open_seconds + config.ring_seconds, since)
		up = lerpf(float(k), float(k + 1), smoothstep(-0.2, 1.0, opened)) / _beats.size()
	# Si raddrizza a strappi, uno per battito, dov'era il corpo steso.
	_at = _feet.lerp(_center, smoothstep(0.0, SETTLE_SECONDS, _time) if _fainted else up)
	_turner.rotation.z = _lying * (1.0 - up)
	_turner.position.y = _sides[0] * Horde.LYING_LIFT * absf(sin(_turner.rotation.z))
	_turner.position.x = sin(_time * 83.0) * config.shake * _tall * trembling
	for k: int in _bodies.size():
		_bodies[k].visible = k == _swaps
	_body().scale = _scale_of(_swaps, _tall)
	# Strizzandosi va verso il cuore: resta coi piedi vicino a terra.
	_body().position.y = -HEART * _tall * maxf(crush, 0.0) * config.crush * 0.45 * up
	_squeeze(_swaps, crush * config.crush, clampf(dark, 0.0, 1.0))


# Il piccolo è uscito dall'ultimo battito svenuto: si rialza, e finisce quando l'orda lo dà in piedi.
func _get_up() -> void:
	var left: float = config.change_seconds - _beats[-1]
	_body().play(_clip("rise"), 0.0)
	_body().pace = _body().clip_seconds(_clip("rise")) / maxf(left, 0.1)


func _squeeze(k: int, crush: float, dark: float) -> void:
	_skins[k].set_shader_parameter(&"crush", crush)
	_skins[k].set_shader_parameter(&"fold", float(k) * 2.1 + 0.6)
	_skins[k].set_shader_parameter(&"dark", dark)
	if _shades[k] != null:
		_shades[k].set_shader_parameter(&"gone", clampf(crush, 0.0, 0.7))


# Quanto è alta la figura dopo tanti battiti: prima è l'élite com'era, poi ha le misure della squadra.
func _tall_of(beaten: int) -> float:
	if beaten == 0:
		return _talls[0]
	var k: int = mini(beaten, _stages.size() - 1)
	return _talls[k] * _monster.stages[_stages[k]].sprite_size / _sides[k]


func _scale_of(k: int, tall_now: float) -> Vector3:
	var side: float = _sides[k] * tall_now / _talls[k]
	# Le ossa sono scritte col muso a sinistra.
	return Vector3(-side if _right else side, side, side)


# Fumo tutto attorno, dal cuore. Resta dov'è nato: il corpo intanto si sposta.
func _puff(beat: int) -> void:
	var heart: Vector3 = global_transform * (_turner.transform * (_body().position + Vector3(0.0, HEART * _tall, 0.0)))
	var size: float = _tall_of(beat) * 0.9
	for n: int in config.smoke_count:
		var around: float = TAU * (n + _dice.randf()) / config.smoke_count
		var deep: float = 0.06 if n % 4 == 0 else -0.06
		_clouds.set_instance_transform(beat * config.smoke_count + n, Transform3D(global_basis.scaled_local(Vector3(size, size, 1.0)), heart + global_basis.z * deep))
		_clouds.set_instance_custom_data(beat * config.smoke_count + n, Color(_clock, around, _dice.randf(), _dice.randf()))


# --- Il piccolo ---

func _leave(tamer: Vector2, delta: float) -> void:
	_run(_at - tamer, config.flee_speed, delta)
	_fade(1.0 - (config.flee_seconds - _time) / config.fade_seconds)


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
	if absf(side) > 0.15:
		_face_side(side > 0.0)


func _face_side(right: bool) -> void:
	if right != _right:
		_right = right
		_body().scale.x = -_body().scale.x
		_skins[_swaps].set_shader_parameter(&"mirror", _mirror(_swaps))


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
	var skin: ShaderMaterial = _make_skin(rig, k)
	var shade: ShaderMaterial = EvolutionView.make_shade(rig, shade_config, terrain, _tilt, TerrainData.ground(terrain, _center).y)
	if shade != null:
		SpriteShadeConfig.set_turn(shade, _turn)
	_skins.append(skin)
	_shades.append(shade)
	_talls.append(EvolutionCast.figure_size(rig, _sides[k]).y)
	skin.set_shader_parameter(&"heart", Vector2(0.0, HEART * _talls[k] / _sides[k]))
	var body: RigBody = EvolutionView.add_body(_turner, rig, skin, shade)
	_bodies.append(body)
	body.keep_open(looks[_stages[k]][2])
	body.scale = _scale_of(k, _talls[k])
	body.visible = false
	body.clip_ended.connect(_on_clip_ended.bind(k))
	body.play(StringName(rig.roles["stand"] as String), 0.0)


func _on_clip_ended(_named: StringName, k: int) -> void:
	if k == _swaps and _step in [Step.WAIT, Step.GREET]:
		_rest("stand" if _freeing >= 0.0 else "tired")


func _place() -> void:
	global_position = TerrainData.ground(terrain, _at)
	if _step == Step.GONE or _bodies.size() <= _swaps:
		return
	if _shades[_swaps] != null:
		_shades[_swaps].set_shader_parameter(&"feet_height", global_position.y)
	if _step != Step.CHANGE and _step != Step.HOLD:
		var lift: float = 0.0
		if _body().clip == _clip("joy") and _clip("joy") != _clip("stand"):
			var share: float = inverse_lerp(HOP.x, HOP.y, _body().clip_time / _body().clip_seconds(_clip("joy")))
			if share > 0.0 and share < 1.0:
				lift = 4.0 * share * (1.0 - share) * config.jump * _talls[_swaps]
		_turner.rotation.z = 0.0
		_turner.position.y = 0.0
		_body().position.y = lift + _lift


# Da che parte guarda il disegno nel file, rispetto allo schermo (per la luce della corruzione).
func _mirror(k: int) -> float:
	return -1.0 if _right != _monster.rig_at(_stages[k]).flipped else 1.0


# La stessa corruzione dell'orda, sulle ossa.
func _make_skin(rig: RigData, k: int) -> ShaderMaterial:
	var skin: ShaderMaterial = ShaderMaterial.new()
	skin.shader = SKIN
	corruption.apply(skin)
	skin.set_shader_parameter(&"sprite", rig.atlas)
	skin.set_shader_parameter(&"whole", looks[_stages[k]][0])
	skin.set_shader_parameter(&"eyes", looks[_stages[k]][1])
	skin.set_shader_parameter(&"mirror", _mirror(k))
	skin.set_shader_parameter(&"anchor", _feet)
	return skin


func _add_smoke() -> void:
	_smoke = ShaderMaterial.new()
	_smoke.shader = SMOKE
	_smoke.set_shader_parameter(&"color", config.smoke_color)
	_smoke.set_shader_parameter(&"light", config.smoke_light)
	_smoke.set_shader_parameter(&"edge", config.smoke_edge)
	_clouds = _many(config.smoke_count * _beats.size(), _smoke, true)
	for n: int in _clouds.instance_count:
		_clouds.set_instance_custom_data(n, Color(1.0e6, 0.0, 0.0, 0.0))


# I brandelli nascono sul piccolo, sparsi, e salgono via.
func _add_shreds() -> void:
	var rig: RigData = _monster.rig_at(_stages[_swaps])
	var side: float = absf(_body().scale.y)
	_shreds = ShaderMaterial.new()
	_shreds.shader = SHRED
	_shreds.set_shader_parameter(&"clock", 0.0)
	_shreds.set_shader_parameter(&"seconds", config.clean_seconds)
	_shreds.set_shader_parameter(&"tall", side)
	_shreds.set_shader_parameter(&"color", config.shred_color)
	_shreds.set_shader_parameter(&"edge", config.shred_edge)
	var many: MultiMesh = _many(config.shred_count, _shreds)
	_shred_view = get_child(get_child_count() - 1) as MultiMeshInstance3D
	for k: int in config.shred_count:
		var point: Vector3 = rig.points[_dice.randi() % rig.points.size()] / rig.picture_size
		var from: Vector3 = Vector3((point.x - 0.5) * (-1.0 if _right else 1.0), 1.0 - point.y, 0.0) * side + Vector3(0.0, 0.0, 0.05)
		many.set_instance_transform(k, Transform3D(Basis.IDENTITY, from))
		many.set_instance_custom_data(k, Color(_dice.randf(), _dice.randf(), _dice.randf(), _dice.randf()))


func _many(count: int, material: ShaderMaterial, stays: bool = false) -> MultiMesh:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	many.mesh = quad
	many.instance_count = count
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.multimesh = many
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.extra_cull_margin = 6.0
	view.top_level = stays
	add_child(view)
	return many
