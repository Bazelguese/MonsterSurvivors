class_name OfferStage
extends HubFilm
## La scena di "Chi ti segue?": la conca della cabina di notte (HubBasin), col domatore di spalle e la sua
## lanterna. Dal buio escono tre creature (MeadowGuest) con gli occhi accesi; quella che si guarda fa un balzo
## nella luce e la telecamera le va incontro; presa, le altre se ne vanno e lei si mette davanti a lui. Chi è già
## in squadra gli sta accanto. Una ripresa sola, mai uno stacco. Non decide niente: chi c'è e chi si guarda glielo
## dice ZonesOfferScreen, che la crea quando serve e poi la butta. Tempo reale.

const CONFIG: OfferStageConfig = preload("res://data/config/offer_stage.tres")
const EYE_MAP: EyeMap = preload("res://data/config/eyes.tres")
## I suoi movimenti qui (tools/tamer_meadow.py): si china e tende la mano, e resta giù con lei.
const LESSON: PackedScene = preload("res://art/tamer/meadow_moves.glb")
const GREET: StringName = &"greet"
const CROUCH: StringName = &"crouch"
const SHADE_SECONDS: float = 0.5

var _basin: HubBasin
var _lantern: OmniLight3D = OmniLight3D.new()
var _guests: Dictionary[MonsterData, MeadowGuest] = {}
var _three: Array[MonsterData] = []
var _team: Array[MonsterData] = []
var _taken: MonsterData
var _looked: int = -1
var _light: float = 0.0
# Da quanto è chinato (negativo = in piedi), e quanto ci mette ad andare giù.
var _bent: float = -1.0
var _greet_seconds: float = 1.0
var _shade: float = 0.0
var _glow: float = 1.0
# La telecamera è già arrivata una volta, e le prime tre sono già state chiamate.
var _was_seen: bool = false
var _words_after: float = 0.0
var _moves: DuelStageConfig = DuelStageConfig.new()


func _ready() -> void:
	super()
	_moves.shadow_color = Color.TRANSPARENT
	_world.size = _sharp_size()
	_basin = HubBasin.new()
	var empty: HubConfig = HUB.duplicate() as HubConfig
	empty.creatures = []
	_world.add_child(_basin)
	_basin.build(empty, _mirror.get_texture())
	_basin.show_mood(CONFIG.mood)
	_lantern.light_color = CONFIG.lantern.color
	_lantern.light_energy = CONFIG.lantern.energy
	_lantern.omni_range = CONFIG.lantern.reach
	_lantern.shadow_enabled = true
	_lantern.position = _place() + CONFIG.lantern.at
	_world.add_child(_lantern)
	_tell_picture()


## Chi si porta la lanterna.
func dress(look: TamerLook, tamer_class: ClassData) -> void:
	if tamer_class != null:
		_tamer.wear_look(look, tamer_class)
	# Quello che impara lo perde a ogni cambio d'abito.
	var lesson: Node = LESSON.instantiate()
	var teacher: AnimationPlayer = lesson.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for one: StringName in [GREET, CROUCH]:
		var clip: Animation = teacher.get_animation(one).duplicate() as Animation
		clip.loop_mode = Animation.LOOP_LINEAR if one == CROUCH else Animation.LOOP_NONE
		_tamer.learn(one, clip)
	_greet_seconds = teacher.get_animation(GREET).length
	lesson.free()
	_light_tamer(CONFIG.mood.tamer, CONFIG.mood.tamer.rim, CONFIG.light_from)
	_tamer.face_now(_way(CONFIG.turn))


## Queste tre, con questa squadra già attorno a lui.
func offer(three: Array[MonsterData], team: Array[MonsterData]) -> void:
	_words_after = CONFIG.words_after.x if not _was_seen else CONFIG.words_after.z if three.all(_is_here) else CONFIG.words_after.y
	_three = three.duplicate()
	_team = team.duplicate()
	_taken = null
	_looked = -1
	var is_first: bool = not _was_seen
	if is_first:
		_path.cut_to(CONFIG.arrival)
		_was_seen = true
	_send_away()
	_gather_team()
	for k: int in three.size():
		var after: float = (CONFIG.come_after if is_first else CONFIG.next_after) + CONFIG.come_gap * k
		if not _is_here(three[k]):
			_call_in(three[k], CONFIG.doors[k])
		_guests[three[k]].walk_to(CONFIG.spots[k], after, CONFIG.come_seconds, _looks_right(k))
	_set_running(true)
	_travel_to(CONFIG.shots[0], CONFIG.arrival_seconds if is_first else CONFIG.shots[0].travel)
	look_at_offer(0)


## Si guarda la k.
func look_at_offer(k: int) -> void:
	if k == _looked or _taken != null or k >= _three.size():
		return
	var is_opening: bool = _looked < 0
	_looked = k
	for n: int in _three.size():
		var guest: MeadowGuest = _guests[_three[n]]
		guest.light_up(1.0 if n == k else 0.0)
		guest.hop_to(CONFIG.fronts[n] if n == k else CONFIG.spots[n])
	if not is_opening:
		_path.go(CONFIG.shots[k])


## Presa: lei viene davanti a lui, le altre tornano nel buio.
func take(monster: MonsterData, team: Array[MonsterData]) -> void:
	_team = team.duplicate()
	_team.erase(monster)
	_three = []
	_taken = monster
	_looked = -1
	if not _was_seen:
		_path.cut_to(CONFIG.taken_shot)
		_was_seen = true
	_send_away()
	_gather_team()
	if not _is_here(monster):
		_call_in(monster, CONFIG.doors[1])
	var guest: MeadowGuest = _guests[monster]
	guest.walk_to(CONFIG.taken, 0.0, CONFIG.join_seconds, false)
	guest.light_up(1.0)
	guest.cheer()
	_set_running(true)
	_path.go(CONFIG.taken_shot)


## Quanto aspettano le scritte: se le tre erano già qui, quasi niente.
func words_after() -> float:
	return _words_after


## Dove sta adesso sullo schermo la k, da sinistra a destra.
func across(k: int) -> float:
	var guest: MeadowGuest = _guests.get(_three[k]) if k < _three.size() else null
	return _camera.unproject_position(guest.home).x * FRAME.x / _world.size.x if guest != null else 0.0


func across_all() -> PackedFloat32Array:
	return PackedFloat32Array(range(_three.size()).map(across))


## E dove starà quando la telecamera si ferma guardando la watched.
static func rest_across(k: int, watched: int) -> float:
	var at: Vector2 = CONFIG.fronts[k] if k == watched else CONFIG.spots[k]
	return on_screen(CONFIG.shots[watched], Vector3(at.x, HubGround.floor_at(at.x, at.y), at.y)).x


## Un punto del mondo visto da un'inquadratura ferma.
static func on_screen(shot: LakeShot, point: Vector3) -> Vector2:
	var eye: Vector3 = _stand() + shot.eye_to
	var seen_from: Transform3D = Transform3D(Basis.looking_at(shot.look_to - shot.eye_to), eye)
	var near: Vector3 = seen_from.affine_inverse() * point
	var scale_now: float = FRAME.y * 0.5 / tan(deg_to_rad(shot.fov_to) * 0.5) / maxf(-near.z, 0.01)
	return FRAME * 0.5 + Vector2(near.x, -near.y) * scale_now


# --- Per le prove -------------------------------------------------------------------------------

func guest_of(monster: MonsterData) -> MeadowGuest:
	return _guests.get(monster)


func guests() -> Array[MeadowGuest]:
	return _guests.values()


func basin() -> HubBasin:
	return _basin


# --- Dentro -------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	delta = minf(delta, LONGEST_STEP)
	_light = minf(_light + delta / CONFIG.fade_seconds, 1.0)
	_shade = move_toward(_shade, CONFIG.shade if _taken != null else 0.0, delta / SHADE_SECONDS)
	_glow = lerpf(_glow, CONFIG.taken_glow if _taken != null else 1.0, 1.0 - exp(-delta * CONFIG.light_pace * 0.4))
	_lantern.light_energy = CONFIG.lantern.energy * _glow
	_tamer.paint(&"rim_strength", CONFIG.mood.tamer.rim_strength * _glow)
	_tell_picture()
	_path.advance(delta)
	var look: Basis = _path.basis()
	_camera.fov = _path.fov()
	_camera.basis = look
	_camera.position = _place() + _path.eye()
	_camera.position.y = maxf(_camera.position.y, HubGround.floor_at(_camera.position.x, _camera.position.z) + 0.25)
	_tamer.face(_way(CONFIG.turn if _taken == null else CONFIG.taken_turn))
	var watched: MonsterData = _taken if _taken != null else _three[_looked] if _looked >= 0 and _looked < _three.size() else null
	_bend_down(delta)
	_tamer.look_to(_guests[watched].middle() if watched != null and _guests.has(watched) else Vector3.INF)
	var turned: Vector3 = look.get_euler()
	for one: MonsterData in _guests.keys():
		var guest: MeadowGuest = _guests[one]
		guest.face(rad_to_deg(-turned.x) * CONFIG.lean_back, rad_to_deg(turned.y))
		if guest.going() == MeadowGuest.Going.GONE:
			guest.queue_free()
			_guests.erase(one)
	_basin.live(delta, _camera.global_position)
	_mirror.follow(_camera, Vector2(_world.size), HUB.mirror_share)


# Scelta una, si china verso di lei; poi resta giù finché non si passa ad altro.
func _bend_down(delta: float) -> void:
	_bent = -1.0 if _taken == null else maxf(_bent, 0.0) + delta
	_tamer.act(&"" if _bent < 0.0 else GREET if _bent < _greet_seconds else CROUCH, 0.0)


func _place() -> Vector3:
	return _stand()


static func _stand() -> Vector3:
	return Vector3(CONFIG.place.x, HubGround.floor_at(CONFIG.place.x, CONFIG.place.y), CONFIG.place.y)


func _tell_picture() -> void:
	_picture.set_shader_parameter(&"lamp", _light)
	_picture.set_shader_parameter(&"shade", _shade)


func _travel_to(shot: LakeShot, seconds: float) -> void:
	var own: LakeShot = shot.duplicate() as LakeShot
	own.travel = seconds
	_path.go(own)


# Chi è a sinistra guarda verso il mezzo, e così chi è a destra.
func _looks_right(k: int) -> bool:
	return k == 0


func _is_here(monster: MonsterData) -> bool:
	return _guests.has(monster)


func _call_in(monster: MonsterData, from: Vector2) -> void:
	var guest: MeadowGuest = MeadowGuest.new()
	_world.add_child(guest)
	guest.born(monster, from, CONFIG, EYE_MAP, _moves)
	_guests[monster] = guest


# Chi non c'entra più torna da dove è venuto.
func _send_away() -> void:
	for one: MonsterData in _guests:
		if _three.has(one) or _team.has(one) or one == _taken or _guests[one].going() == MeadowGuest.Going.LEAVES:
			continue
		var guest: MeadowGuest = _guests[one]
		var best: int = 0
		for k: int in CONFIG.doors.size():
			if CONFIG.doors[k].distance_to(Vector2(guest.feet.x, guest.feet.z)) < CONFIG.doors[best].distance_to(Vector2(guest.feet.x, guest.feet.z)):
				best = k
		guest.leave_to(CONFIG.doors[best], 0.0, CONFIG.leave_seconds)


# La squadra: chi c'è già resta, chi è appena stato scelto lo raggiunge.
func _gather_team() -> void:
	for k: int in _team.size():
		var spot: Vector2 = CONFIG.team[k % CONFIG.team.size()]
		if not _is_here(_team[k]):
			_call_in(_team[k], spot)
			_guests[_team[k]].stand_at(spot, true)
		else:
			_guests[_team[k]].walk_to(spot, 0.0, CONFIG.join_seconds, true)
		_guests[_team[k]].light_up(CONFIG.team_light)
