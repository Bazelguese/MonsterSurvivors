class_name HabitatGuest
extends RigFigure
## Chi vive in un habitat, con le sue ossa: dorme, mangia, si muove, gioca, secondo la giornata di quel posto
## (HabitatData.day), anche mentre non la si guarda. Scelta, corre a mettersi davanti e prova le mosse. Quando e
## quali glielo dice HabitatStage. Tempo reale.

const NIGHT: Shader = preload("res://shaders/lake_monster.gdshader")
const EYES: int = 6
const CRUMBS: int = 14
const CRUMB_SECONDS: float = 1.2
const BITE_SECONDS: float = 0.42
const GRAVITY: float = 9.0
## In un salto: quando si stacca e quando tocca terra, in parti della sua durata.
const HOP_FROM: float = 0.22
const HOP_TO: float = 0.8
## Quanto è lungo un balzo, correndo.
const HOP_LONG: float = 1.9

enum Mode { LIVES, COMES, TRIES }

## È arrivata dove prova le mosse.
signal came

var data: MonsterData
var home_place: HabitatData
var _numbers: HabitatConfig
var _mode: Mode = Mode.LIVES
var _step: int = 0
var _gone: float = 0.0
var _seconds: float = 1.0
var _clock: float = 0.0
# Dove poggia (il disegno sta un filo più in basso: _sunk), e da dove è partita.
var _spot: Vector3 = Vector3.ZERO
var _from: Vector3 = Vector3.ZERO
var _sunk: float = 0.0
var _wet: float = 0.0
# Di quanto è per aria in un balzo o in volo: la telecamera non ci va dietro.
var _arc: float = 0.0
var _bite: float = 0.0
var _crumbs: Array[MeshInstance3D] = []
var _crumb_way: PackedVector3Array = PackedVector3Array()
var _crumb_left: PackedFloat32Array = PackedFloat32Array()
# La mossa che sta provando: dove la porta (INF = resta lì), e da quanto.
var _goes_to: Vector3 = Vector3.INF
var _trying: float = INF


## Nel suo posto, a quel punto della giornata.
func born(monster: MonsterData, where: HabitatData, numbers: HabitatConfig, moves: DuelStageConfig, from_step: int) -> void:
	data = monster
	home_place = where
	_numbers = numbers
	skin_shader = NIGHT
	monster.prepare_rig(0)
	var picture: Texture2D = monster.sprite_at(0)
	var image: Image = picture.get_image()
	# Sotto le zampe il disegno ha un margine vuoto.
	_sunk = (1.0 - image.get_used_rect().end.y / float(image.get_height()) + numbers.sunk) * numbers.tall
	setup(picture, numbers.tall, Vector3.ZERO, false, moves)
	_make_crumbs()
	_step = from_step
	_spot = where.planted(where.day[posmod(from_step - 1, where.day.size())].to)
	_begin_step()


## A quale passo della giornata mangia per la volta-esima volta (0 = l'inizio, quando dorme).
static func step_of_meal(where: HabitatData, meal: int) -> int:
	var found: int = 0
	var last: int = 0
	for k: int in where.day.size():
		if where.day[k].does == HabitatStep.Does.EAT:
			found += 1
			last = k
			if found == meal:
				return k
	# Pasti finiti: subito dopo l'ultimo.
	return 0 if meal == 0 else (last + 1) % where.day.size()


## Smette quello che fa e corre dove proverà le mosse.
func come_to(at: Vector3) -> void:
	_mode = Mode.COMES
	_from = _spot
	home = at
	_gone = 0.0
	_seconds = clampf(_spot.distance_to(at) / _numbers.run_speed, 0.05, _numbers.run_most)
	_turn_to(at.x > _spot.x)


## Non è stata presa (si è tornati indietro): riprende la sua giornata, da dove si muove la prossima volta.
func go_on_living() -> void:
	if _mode == Mode.LIVES:
		return
	_mode = Mode.LIVES
	_goes_to = Vector3.INF
	var day: Array[HabitatStep] = home_place.day
	while [HabitatStep.Does.STAY, HabitatStep.Does.EAT].has(day[_step].does):
		_step = (_step + 1) % day.size()
	_begin_step()


## Prova una mossa: il movimento, da che parte, e dove la porta (INF = resta lì).
func try_out(role: String, looks_right: bool, goes_to: Vector3) -> void:
	_mode = Mode.TRIES
	_spot = home
	_trying = 0.0
	_goes_to = goes_to
	if body == null:
		return
	_turn_to(looks_right)
	body.pace = 1.0
	body.play(move_name(role), 0.08)


func cheer() -> void:
	if body != null:
		play(_numbers.joy, Vector3.ZERO)


func mode() -> Mode:
	return _mode


func step() -> int:
	return _step


## Dove poggia adesso.
func spot() -> Vector3:
	return _spot


## A che quota è, senza contare il balzo.
func level() -> float:
	return _spot.y - _arc


## Per l'acqua: dov'è (x, z) e quanto è dentro.
func swimming() -> Vector3:
	return Vector3(_spot.x, _spot.z, _wet)


func advance(delta: float) -> void:
	super(delta)
	if _numbers == null:
		return
	if body == null and data.is_rig_ready(0):
		_put_on_bones()
	_clock += delta
	match _mode:
		Mode.LIVES:
			_live(delta)
		Mode.COMES:
			_come(delta)
		Mode.TRIES:
			_try(delta)
	_fly_crumbs(delta)
	feet = _spot - Vector3(0.0, _sunk, 0.0)


# --- La giornata --------------------------------------------------------------------------------

func _live(delta: float) -> void:
	var now: HabitatStep = home_place.day[_step]
	_gone += delta
	var share: float = clampf(_gone / now.seconds, 0.0, 1.0)
	var eased: float = share * share * (3.0 - 2.0 * share)
	var to: Vector3 = home_place.planted(now.to)
	_arc = 0.0
	match now.does:
		HabitatStep.Does.WALK:
			_walk(to, lerpf(share, eased, 0.35), delta)
		HabitatStep.Does.HOP:
			_hop(to, share, now.height)
		HabitatStep.Does.FLY:
			_arc = now.height * 4.0 * share * (1.0 - share) + 0.05 * sin(_clock * 3.0)
			_spot = _from.lerp(to, eased) + Vector3.UP * _arc
			_move_as("go", 1.0)
		HabitatStep.Does.SWIM:
			_spot = _from.lerp(to, eased) + Vector3.UP * 0.07 * sin(_clock * 2.4)
		HabitatStep.Does.EAT:
			_bite -= delta
			if _bite <= 0.0:
				_bite = BITE_SECONDS
				_drop_crumbs(now.looks_right)
	_wet = move_toward(_wet, 1.0 if now.does == HabitatStep.Does.SWIM else 0.0, delta * 1.5)
	if share >= 1.0:
		_step = (_step + 1) % home_place.day.size()
		_begin_step()


func _begin_step() -> void:
	_gone = 0.0
	_from = _spot
	var now: HabitatStep = home_place.day[_step]
	if body == null:
		return
	_turn_to(now.looks_right)
	match now.does:
		HabitatStep.Does.STAY, HabitatStep.Does.EAT:
			body.pace = 1.0
			body.play(move_name(now.role), 0.2)
		HabitatStep.Does.HOP:
			_start_hop(now.seconds)


func _walk(to: Vector3, share: float, delta: float) -> void:
	var next: Vector3 = _from.lerp(to, share)
	next.y = home_place.ground_at(next.x, next.z)
	if body != null and delta > 0.0:
		var pace: float = Vector2(next.x - _spot.x, next.z - _spot.z).length() / delta
		var role: String = "go"
		if body.data.roles.has("gallop") and pace > body.ground_speed(move_name("go"), side) * 1.7:
			role = "gallop"
		_move_as(role, clampf(pace / body.ground_speed(move_name(role), side), 0.4, 1.6))
	_spot = next


func _hop(to: Vector3, share: float, height: float) -> void:
	var gone: float = smoothstep(HOP_FROM, HOP_TO, share)
	_arc = 4.0 * gone * (1.0 - gone) * height
	_spot = _from.lerp(to, gone) + Vector3.UP * _arc


func _start_hop(seconds: float) -> void:
	body.play(move_name("hop"), 0.1)
	body.pace = body.clip_seconds(move_name("hop")) / seconds


func _move_as(role: String, pace: float) -> void:
	if body == null:
		return
	if body.clip != move_name(role):
		body.play(move_name(role), 0.2)
	body.pace = pace


# --- Davanti a chi guarda -----------------------------------------------------------------------

func _come(delta: float) -> void:
	_gone += delta
	_wet = move_toward(_wet, 0.0, delta * 2.0)
	var share: float = minf(_gone / _seconds, 1.0)
	# Da un ramo, da un nido o fra i sassi dell'acqua ci arriva a balzi, se no di corsa.
	if home_place.has_water or absf(_from.y - home.y) > 0.35 or _seconds < 0.3:
		var hops: int = maxi(ceili(_from.distance_to(home) / HOP_LONG), 1)
		var one: float = fposmod(share * hops, 1.0)
		_spot = _from.lerp(home, share) + Vector3.UP * 4.0 * one * (1.0 - one) * _numbers.jump_height
		_move_as("hop", 1.0 if body == null else body.clip_seconds(move_name("hop")) * hops / _seconds)
	else:
		_walk(home, share, delta)
	if share >= 1.0:
		_mode = Mode.TRIES
		_spot = home
		if body != null:
			body.pace = 1.0
			body.play(move_name("stand"), REST_BLEND)
		came.emit()


func _try(delta: float) -> void:
	if _goes_to == Vector3.INF:
		return
	_trying += delta
	# Va dove la porta la mossa, resta un attimo, e torna con un balzo.
	var out: float = clampf((_trying - _numbers.try_after) / _numbers.jump_seconds, 0.0, 1.0)
	var back: float = clampf((_trying - _numbers.try_after - _numbers.jump_seconds - 0.45) / 0.4, 0.0, 1.0)
	var gone: float = out * out * (3.0 - 2.0 * out) * (1.0 - back * back * (3.0 - 2.0 * back))
	_spot = home.lerp(_goes_to, gone)
	_spot.y = lerpf(home.y, home_place.ground_at(_spot.x, _spot.z), minf(gone * 4.0, 1.0)) + 4.0 * _numbers.jump_height * (out * (1.0 - out) * 0.4 + back * (1.0 - back))
	if back > 0.0 and back < 1.0:
		_move_as("hop", 1.0)
	elif back >= 1.0:
		_goes_to = Vector3.INF
		_spot = home
		_move_as("stand", 1.0)


func _turn_to(right: bool) -> void:
	if body != null and is_mirrored() != right:
		turn_round(right)


# --- Le briciole --------------------------------------------------------------------------------

func _make_crumbs() -> void:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = home_place.crumbs
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k: int in CRUMBS:
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3.ONE * (0.04 + 0.016 * (k % 3))
		var one: MeshInstance3D = MeshInstance3D.new()
		one.mesh = box
		one.material_override = paint
		one.top_level = true
		one.visible = false
		add_child(one)
		_crumbs.append(one)
	_crumb_way.resize(CRUMBS)
	_crumb_left.resize(CRUMBS)


func _drop_crumbs(right: bool) -> void:
	var way: float = 1.0 if right else -1.0
	for n: int in 4:
		var k: int = randi() % CRUMBS
		_crumbs[k].global_position = _spot + Vector3(0.45 * way, 0.2, 0.12)
		_crumbs[k].visible = is_visible_in_tree()
		_crumb_way[k] = Vector3(randf_range(-2.2, -0.4) * way, randf_range(1.4, 2.8), randf_range(-0.2, 1.0))
		_crumb_left[k] = CRUMB_SECONDS


func _fly_crumbs(delta: float) -> void:
	for k: int in CRUMBS:
		if _crumb_left[k] <= 0.0:
			continue
		_crumb_left[k] -= delta
		_crumb_way[k].y -= GRAVITY * delta
		var next: Vector3 = _crumbs[k].global_position + _crumb_way[k] * delta
		var low: float = home_place.ground_at(next.x, next.z) + 0.03
		if next.y < low:
			next.y = low
			_crumb_way[k] = Vector3.ZERO
		_crumbs[k].global_position = next
		_crumbs[k].visible = _crumb_left[k] > 0.0


func _put_on_bones() -> void:
	wear(data.rig_at(0), data.sprite_at(0), data.sprite_faces_right != home_place.day[_step].looks_right)
	paint(&"night", _numbers.night)
	paint(&"rim_color", _numbers.rim)
	paint(&"lit", 1.0)
	paint(&"eyes", _no_eyes())
	body.mesh_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if _mode == Mode.LIVES:
		_begin_step()


# Qui è sempre nei suoi colori: gli occhi non brillano nel buio.
static func _no_eyes() -> PackedVector4Array:
	var out: PackedVector4Array = PackedVector4Array()
	out.resize(EYES)
	return out
