class_name HabitatStage
extends HubFilm
## La scena di "Chi ti segue?" (Davide, 2026-12-28: "vorrei che fosse la telecamera ad andare dal mostro mentre è nel
## suo habitat a farsi i fatti suoi, un po' alla Persona"): le tre creature vivono ognuna nel posto del suo elemento
## (HabitatPlace, HabitatGuest); la telecamera va da una all'altra con una frustata e la segue mentre dorme, mangia,
## gioca. Scelta, la creatura corre davanti e prova le mosse che si guardano, con gli effetti veri del gioco in
## piccolo, e la telecamera cambia lato ogni volta. Non decide niente: glielo dice ZonesOfferScreen, che la crea
## quando serve e poi la butta. Tempo reale.

const CONFIG: HabitatConfig = preload("res://data/config/habitats.tres")
const ROLES: FieldBonesConfig = preload("res://data/config/field_bones.tres")
const EFFECTS: PackedScene = preload("res://scenes/attack_effects.tscn")
const VOLUMES: PackedScene = preload("res://scenes/volume_effects.tscn")
## Quanto si alza chi sta steso a terra negli effetti, perché da così in basso si veda (come nel duello).
const FLAT_RISE: float = 16.0
## Gli effetti stanno un filo sopra il terreno, che non è mai liscio.
const EFFECTS_UP: float = 0.07
## Più lontano di così una mossa non si prova: uscirebbe dal posto.
const FARTHEST: float = 7.0
## Quanta strada fa davvero chi scatta o salta, e quanto posto tiene lei prima del bersaglio.
const TRAVEL: float = 0.74
const BODY_ROOM: float = 1.0
## Dove saltano i lampi: quanta parte del posto davanti a lei, e di quanto di lato. Quanto resta un'area.
const CHAIN_AT: Array[Vector2] = [Vector2(0.42, 0.5), Vector2(0.7, -0.7), Vector2(0.98, 0.4)]
const AREA_STAYS: float = 1.8
const SMEAR: float = 0.55
const PACE_FOLLOWS: float = 7.0
## La telecamera respira sempre.
const BREATH: Vector2 = Vector2(0.03, 0.025)

enum Whip { NONE, OUT, IN }


## Una delle tre: chi è, dove vive, e il suo posto quando è costruito.
class Home:
	var monster: MonsterData
	var data: HabitatData
	var place: HabitatPlace
	var guest: HabitatGuest
	var meal: int = 0


var _homes: Dictionary[MonsterData, Home] = {}
var _three: Array[MonsterData] = []
var _taken: MonsterData
var _looked: int = -1
# Quello che si vede adesso (durante la frustata è ancora quello di prima).
var _shown: Home
var _whip: Whip = Whip.NONE
var _whip_time: float = 0.0
var _whip_way: float = 1.0
var _light: float = 0.0
var _shade: float = 0.0
var _clock: float = 0.0
var _was_seen: bool = false
var _words_after: float = 0.0
var _sky: Environment = Environment.new()
var _moves: DuelStageConfig = DuelStageConfig.new()
# La telecamera: una molla che insegue la vista voluta, senza scatti. Occhio, punto guardato, lente.
var _eye: Vector3 = Vector3.ZERO
var _look: Vector3 = Vector3.ZERO
var _lens: float = 50.0
var _eye_pace: Vector3 = Vector3.ZERO
var _look_pace: Vector3 = Vector3.ZERO
var _lens_pace: float = 0.0
var _arriving: float = 0.0
# Dove va chi si guarda, e quanto svelta: la telecamera guarda un po' più avanti, così non la perde.
var _pace: Vector3 = Vector3.ZERO
var _was_at: Vector3 = Vector3.INF
# Le prove: la mossa, da che lato, e gli effetti veri in piccolo.
var _show: Node3D = Node3D.new()
var _effects: AttackEffects
var _volumes: VolumeEffects
var _move: TechniqueData
var _tries: int = 0
var _wait: float = 0.0
var _starts_in: float = INF


func _ready() -> void:
	super()
	_moves.shadow_color = Color.TRANSPARENT
	_world.size = _sharp_size()
	_sky.background_mode = Environment.BG_COLOR
	_sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_sky.fog_enabled = true
	var node: WorldEnvironment = WorldEnvironment.new()
	node.environment = _sky
	_world.add_child(node)
	_make_effects()
	_tell_picture()


func _has_tamer() -> bool:
	return false


## Queste tre: ognuna a un altro punto della sua giornata.
func offer(three: Array[MonsterData]) -> void:
	_words_after = CONFIG.words_after.y if _was_seen else CONFIG.words_after.x
	_three = three.duplicate()
	_taken = null
	_looked = -1
	_stop_trying()
	_forget_others(three)
	for k: int in three.size():
		_know(three[k], CONFIG.found_at[k % CONFIG.found_at.size()])
		if _homes[three[k]].guest != null:
			_homes[three[k]].guest.go_on_living()
	_was_seen = true
	_set_running(true)
	look_at_offer(0)


## Si va dalla k.
func look_at_offer(k: int) -> void:
	if k == _looked or _taken != null or k >= _three.size():
		return
	_whip_way = -1.0 if k < _looked else 1.0
	_looked = k
	_go_to(_homes[_three[k]])


## Presa: corre davanti, e da lì prova le mosse.
func take(monster: MonsterData) -> void:
	_was_seen = true
	_three = []
	_taken = monster
	_looked = -1
	_know(monster, 0)
	_forget_others([monster])
	_set_running(true)
	_go_to(_homes[monster])
	if _homes[monster].guest != null:
		_call_front(_homes[monster])


## La mossa guardata: la prova finché non se ne guarda un'altra.
func try_move(move: TechniqueData) -> void:
	if _taken == null:
		return
	_move = move.fitted_to(_taken, 0)
	_tries += 1
	_clear_effects()
	_wait = 0.0


## Quanto aspettano le scritte.
func words_after() -> float:
	return _words_after


## I suoni di sottofondo e quanto forte vanno adesso, per chi li fa suonare.
func loudness() -> Dictionary[SoundData, float]:
	var out: Dictionary[SoundData, float] = {}
	for one: HabitatData in CONFIG.places:
		if one.sound != null and not out.has(one.sound):
			out[one.sound] = 0.0
	if _shown != null and _shown.data.sound != null:
		out[_shown.data.sound] = _shown.data.sound_level
	return out


# --- Per le prove -------------------------------------------------------------------------------

func guest_of(monster: MonsterData) -> HabitatGuest:
	return _homes[monster].guest if _homes.has(monster) else null


func shown_place() -> HabitatPlace:
	return _shown.place if _shown != null else null


func shown_guest() -> HabitatGuest:
	return _shown.guest if _shown != null else null


func home_count() -> int:
	return _homes.size()


func is_whipping() -> bool:
	return _whip != Whip.NONE


func trying() -> TechniqueData:
	return _move


func effects_count() -> int:
	return _effects.active_count() + _volumes.active_count()


## Dove sta nello schermo (0-1) il mezzo di chi si guarda.
func guest_on_screen() -> Vector2:
	return _camera.unproject_position(_shown.guest.spot() + Vector3.UP * CONFIG.tall * 0.5) / Vector2(_world.size)


# --- Dentro -------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	delta = minf(delta, LONGEST_STEP)
	_clock += delta
	_build_next()
	_crack(delta)
	var is_there: bool = _shown != null and _shown.place != null
	_light = minf(_light + delta / CONFIG.fade_seconds, 1.0) if is_there else 0.0
	_shade = move_toward(_shade, CONFIG.shade, delta)
	_tell_picture()
	if not is_there:
		return
	_try(delta)
	_shown.place.live(delta, _shown.guest.swimming())
	_follow(delta)
	var turned: Vector3 = _camera.basis.get_euler()
	_shown.guest.face(rad_to_deg(-turned.x) * CONFIG.lean_back, rad_to_deg(turned.y))
	for one: Node in [_effects, _volumes]:
		one.call("on_camera_tilt_changed", rad_to_deg(-turned.x))
		one.call("on_camera_turn_changed", rad_to_deg(turned.y))
	if _shown.data.has_water:
		_mirror.follow(_camera, Vector2(_world.size), HUB.mirror_share)


func _set_running(on: bool) -> void:
	super(on)
	# Senza acqua il riflesso non serve.
	if on:
		_mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _shown != null and _shown.data.has_water else SubViewport.UPDATE_DISABLED


func _tell_picture() -> void:
	_picture.set_shader_parameter(&"lamp", _light)
	_picture.set_shader_parameter(&"shade", _shade)


# --- I posti ------------------------------------------------------------------------------------

func _know(monster: MonsterData, meal: int) -> void:
	if _homes.has(monster):
		return
	var home: Home = Home.new()
	home.monster = monster
	home.meal = meal
	home.data = CONFIG.place_of(monster.primary_type)
	if home.data == null:
		# Un elemento senza ancora il suo habitat: sta in quello della Terra, piuttosto che nel vuoto.
		push_warning("Nessun habitat per %s" % monster.primary_type.display_name)
		home.data = CONFIG.places[0]
	monster.prepare_rig(0)
	# Senza schermo (le prove) il modello si legge in _build: lì il motore non regge forme create mentre se
	# ne leggono altre in sottofondo, e ogni tanto ne perde una.
	if DisplayServer.get_name() != "headless" and not ResourceLoader.has_cached(home.data.model):
		ResourceLoader.load_threaded_request(home.data.model)
	_homes[monster] = home


# Letto un modello, si costruisce il suo posto: uno per fotogramma, prima quello che si aspetta.
func _build_next() -> void:
	var waited: Array[Home] = []
	for one: Home in _homes.values():
		if one.place == null:
			waited.append(one)
	if waited.is_empty():
		return
	var goal: Home = _goal()
	waited.sort_custom(func(a: Home, _b: Home) -> bool: return a == goal)
	for one: Home in waited:
		if ResourceLoader.has_cached(one.data.model) or ResourceLoader.load_threaded_get_status(one.data.model) != ResourceLoader.THREAD_LOAD_IN_PROGRESS or DisplayServer.get_name() == "headless":
			_build(one)
			if one == _shown:
				_enter(one)
			return


func _build(home: Home) -> void:
	var status: int = ResourceLoader.load_threaded_get_status(home.data.model)
	var scene: PackedScene = (ResourceLoader.load_threaded_get(home.data.model) if status == ResourceLoader.THREAD_LOAD_LOADED or status == ResourceLoader.THREAD_LOAD_IN_PROGRESS else load(home.data.model)) as PackedScene
	home.place = HabitatPlace.new()
	home.place.visible = false
	_world.add_child(home.place)
	home.place.build(home.data, scene.instantiate(), _mirror.get_texture())
	home.guest = HabitatGuest.new()
	home.place.add_child(home.guest)
	home.guest.born(home.monster, home.data, CONFIG, _moves, HabitatGuest.step_of_meal(home.data, home.meal))
	if home.monster == _taken:
		_call_front(home)


func _forget_others(kept: Array[MonsterData]) -> void:
	for one: MonsterData in _homes.keys():
		if kept.has(one):
			continue
		var home: Home = _homes[one]
		_homes.erase(one)
		if home == _shown and home.place != null:
			# Si vede ancora: lo toglie la frustata, quando si guarda altrove.
			continue
		_drop(home)


func _drop(home: Home) -> void:
	if home.place != null:
		home.place.queue_free()
		home.place = null
	elif not ResourceLoader.has_cached(home.data.model) and ResourceLoader.load_threaded_get_status(home.data.model) == ResourceLoader.THREAD_LOAD_LOADED:
		# Letto ma mai usato: finché non lo si chiede resta in memoria.
		ResourceLoader.load_threaded_get(home.data.model)


# Dove si vuole essere.
func _goal() -> Home:
	return _homes.get(_taken if _taken != null else _three[_looked] if _looked >= 0 and _looked < _three.size() else null)


func _go_to(home: Home) -> void:
	if home == _shown:
		return
	if _shown == null or _shown.place == null:
		_enter(home)
		return
	if _whip == Whip.NONE:
		_whip = Whip.OUT
		_whip_time = 0.0
	elif _whip == Whip.IN:
		_whip = Whip.OUT
		_whip_time = CONFIG.whip_out * 0.5


# La frustata: la telecamera scappa di lato, a metà strada il posto è un altro, e ci arriva dall'altra parte.
func _crack(delta: float) -> void:
	if _whip == Whip.NONE:
		return
	_whip_time += delta
	if _whip == Whip.OUT and _whip_time >= CONFIG.whip_out:
		var goal: Home = _goal()
		if goal == null or goal.place == null and DisplayServer.get_name() != "headless":
			# Non è ancora pronto: si resta nella striscia.
			_whip_time = CONFIG.whip_out
			return
		_enter(goal)
		_whip = Whip.IN
		_whip_time = 0.0
	elif _whip == Whip.IN and _whip_time >= CONFIG.whip_in:
		_whip = Whip.NONE


# Quanto è girata adesso (gradi) e quanto striscia.
func _whipped() -> Vector2:
	match _whip:
		Whip.OUT:
			var share: float = clampf(_whip_time / CONFIG.whip_out, 0.0, 1.0)
			return Vector2(share * share * CONFIG.whip_degrees, share) * -_whip_way
		Whip.IN:
			var left: float = 1.0 - clampf(_whip_time / CONFIG.whip_in, 0.0, 1.0)
			return Vector2(-left * left * left * CONFIG.whip_degrees, left * left) * -_whip_way
	return Vector2.ZERO


# Da adesso si vede questo.
func _enter(home: Home) -> void:
	var old: Home = _shown
	var is_first: bool = old == null or old.place == null
	_shown = home
	if old != null and old != home:
		if old.place != null:
			old.place.visible = false
		if not _homes.values().has(old):
			_drop(old)
	_sky.background_color = home.data.sky
	_sky.ambient_light_color = home.data.ambient
	_sky.ambient_light_energy = home.data.ambient_energy
	_sky.fog_light_color = home.data.fog
	_sky.fog_density = home.data.fog_density
	_set_running(is_running())
	if home.place == null:
		return
	home.place.visible = true
	_arriving = CONFIG.arrive_seconds
	_eye_pace = Vector3.ZERO
	if is_first:
		# La prima volta si vede tutto il posto.
		_eye = home.data.arrive_eye
		_look = home.data.arrive_look
		_lens = home.data.arrive_fov
	else:
		# Dopo una frustata lei è già dove deve stare, a sinistra delle scritte: ci si avvicina e basta.
		_pace = Vector3.ZERO
		var near: Array = _wanted()
		_look = near[1]
		_eye = _look + (near[0] - _look) * CONFIG.whip_far
		_lens = near[2]
		_arriving = 0.0
	_look_pace = Vector3.ZERO
	_lens_pace = 0.0
	_pace = Vector3.ZERO
	_was_at = Vector3.INF
	_show.position = home.data.planted(home.data.stand) + Vector3.UP * EFFECTS_UP


# --- La telecamera ------------------------------------------------------------------------------

# La vista voluta: [occhio, punto guardato, lente]. La creatura sta dove dice la pagina, a sinistra delle scritte.
func _wanted() -> Array:
	var is_trying: bool = _taken != null
	var from_right: bool = is_trying and _tries % 2 == 1
	var at: Vector2 = CONFIG.living_at if not is_trying else CONFIG.trying_right if from_right else CONFIG.trying_left
	var fov: float = CONFIG.trying_fov if is_trying else CONFIG.living_fov
	var far: float = CONFIG.try_near if is_trying else _shown.data.near
	var turn: float = sin(_clock * TAU / CONFIG.drift_seconds) * CONFIG.drift_degrees
	if is_trying:
		turn = turn * 0.4 + CONFIG.side_degrees * (1.0 if from_right else -1.0)
	var way: Basis = Basis(Vector3.UP, deg_to_rad(turn))
	var tall: float = tan(deg_to_rad(fov) * 0.5) * far
	var wide: float = tall * FRAME.x / FRAME.y
	# Mentre prova sta fermo il posto, non lei: un balzo si vede perché attraversa lo schermo.
	var spot: Vector3 = _shown.data.planted(_shown.data.stand) if is_trying and _shown.guest.mode() == HabitatGuest.Mode.TRIES else Vector3(_shown.guest.spot().x, _shown.guest.level(), _shown.guest.spot().z) + _pace * CONFIG.look_ahead
	var middle: Vector3 = spot + Vector3.UP * CONFIG.tall * 0.5
	var look: Vector3 = middle + way.x * (0.5 - at.x) * 2.0 * wide - Vector3.UP * (0.5 - at.y) * 2.0 * tall
	var eye: Vector3 = look + way.z * far + Vector3.UP * (CONFIG.try_rise if is_trying else _shown.data.rise)
	eye += Vector3(BREATH.x * sin(_clock * 0.7), BREATH.y * sin(_clock * 0.9), 0.0)
	eye.y = maxf(eye.y, _shown.data.ground_at(eye.x, eye.z) + CONFIG.lowest)
	return [eye, look, fov]


func _follow(delta: float) -> void:
	_arriving = maxf(_arriving - delta, 0.0)
	# I balzi si guardano da ferma: su e giù non contano, se no la scena ballerebbe con loro.
	var spot: Vector3 = _shown.guest.spot()
	spot.y = _shown.guest.level()
	if _was_at.is_finite() and delta > 0.0:
		_pace = _pace.lerp((spot - _was_at) / delta, 1.0 - exp(-delta * PACE_FOLLOWS))
	_was_at = spot
	var goal: Array = _wanted()
	var pace: float = CONFIG.side_pace if _taken != null else lerpf(CONFIG.follow_pace, CONFIG.arrive_pace, _arriving / CONFIG.arrive_seconds)
	# Molla smorzata giusta: arriva senza superare e senza scatti, anche se la si manda altrove a metà.
	var left: float = delta
	while left > 0.0:
		var step: float = minf(left, 1.0 / 120.0)
		left -= step
		_eye_pace += ((goal[0] - _eye) * pace * pace - _eye_pace * 2.0 * pace) * step
		_look_pace += ((goal[1] - _look) * pace * pace - _look_pace * 2.0 * pace) * step
		_lens_pace += ((goal[2] - _lens) * pace * pace - _lens_pace * 2.0 * pace) * step
		_eye += _eye_pace * step
		_look += _look_pace * step
		_lens += _lens_pace * step
	var whipped: Vector2 = _whipped()
	_camera.position = _eye
	_camera.basis = Basis(Vector3.UP, deg_to_rad(whipped.x)) * Basis.looking_at(_look - _eye)
	_camera.fov = _lens
	_picture.set_shader_parameter(&"smear", absf(whipped.y) * SMEAR)


# --- Le prove -----------------------------------------------------------------------------------

func _make_effects() -> void:
	_world.add_child(_show)
	_effects = EFFECTS.instantiate() as AttackEffects
	_volumes = VOLUMES.instantiate() as VolumeEffects
	# Come nell'anteprima della mira (AimGhost), ma a forza piena, e ripartono quando lo dice questa scena.
	var numbers: AttackEffectsConfig = _effects.config.duplicate() as AttackEffectsConfig
	numbers.ghost_visibility = 1.0
	numbers.ghost_pause_seconds = 60.0
	numbers.ghost_max_seconds = CONFIG.try_seconds
	_effects.config = numbers
	_effects.ghost = true
	for one: Node3D in [_effects, _volumes]:
		one.set("terrain", null)
		one.set("flat_rise", FLAT_RISE)
	_effects.volume_requested.connect(_volumes.play)
	_effects.volume_strength_changed.connect(_volumes.on_strength_changed)
	_effects.volumes_cleared.connect(_volumes.clear)
	_effects.volumes_advanced.connect(_volumes.advance)
	_volumes.finished.connect(_effects.on_volumes_finished)
	_show.add_child(_volumes)
	_show.add_child(_effects)


func _call_front(home: Home) -> void:
	home.guest.come_to(home.data.planted(home.data.stand))
	if not home.guest.came.is_connected(home.guest.cheer):
		home.guest.came.connect(home.guest.cheer, CONNECT_ONE_SHOT)
	_wait = 0.9


func _stop_trying() -> void:
	_move = null
	_starts_in = INF
	_clear_effects()


func _clear_effects() -> void:
	if _effects != null:
		_effects.on_aim_technique_changed(null, Vector2.ZERO, Vector2.ZERO)


func _try(delta: float) -> void:
	if _taken == null or _move == null or _shown != _homes.get(_taken) or _shown.guest.mode() != HabitatGuest.Mode.TRIES:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = CONFIG.try_seconds
		_starts_in = CONFIG.try_after
		var aim: PackedVector2Array = _aim()
		var goes: Vector2 = LaunchForecast.home_after(_move, Vector2.ZERO, aim[0], aim[1])
		# Arriva un po' prima del bersaglio: se no finirebbe dietro le scritte.
		var to: Vector3 = Vector3.INF if goes.length() < 0.3 else _show.position + Vector3(goes.x, 0.0, goes.y) * _show.scale.x * TRAVEL
		_shown.guest.try_out(ROLES.role_of(_move), _throw_way().x > 0.0, to)
	_starts_in -= delta
	if _starts_in <= 0.0:
		_starts_in = INF
		var aim: PackedVector2Array = _aim()
		_clear_effects()
		_draw_move(aim[0], aim[1])


# Il suo disegno, come si vede in partita. L'anteprima della mira non sa mostrare le aree che restano senza un
# disegno proprio (rovi, triboli) né i lampi che saltano: quelli si chiedono come fa il combattimento.
func _draw_move(a: Vector2, b: Vector2) -> void:
	if _move.effect == TechniqueData.Effect.CHAIN:
		var links: PackedVector2Array = PackedVector2Array()
		var from: Vector2 = Vector2.ZERO
		for k: int in CHAIN_AT.size():
			var to: Vector2 = _throw_way() * _room() / _show.scale.x * CHAIN_AT[k].x + Vector2(0.0, CHAIN_AT[k].y)
			links.append_array([from, to])
			from = to
		_effects.on_chain_struck(links, _move.type)
	elif _move.effect == TechniqueData.Effect.DAMAGE_AND_BURN and _move.vfx_sheet == null:
		var wide: float = _move.radius
		if _move.shape == TechniqueData.Shape.LINE:
			wide = _move.width
		elif _move.shape == TechniqueData.Shape.CONE:
			wide = _move.angle_degrees
		_effects.on_ground_area_started(_move.shape, a, b, wide, minf(_move.duration, AREA_STAYS), _move.type.color, _move.vfx)
	else:
		_effects.on_aim_technique_changed(_move, a, b)


# Quanto posto ha davanti, in unità.
func _room() -> float:
	return CONFIG.try_room * 2.0 * tan(deg_to_rad(CONFIG.trying_fov) * 0.5) * CONFIG.try_near * FRAME.x / FRAME.y


# Da che parte la lancia: verso il mezzo dello schermo libero, un po' verso il fondo.
func _throw_way() -> Vector2:
	return Vector2(-1.0 if _tries % 2 == 1 else 1.0, -0.12).normalized()


# I due punti della mossa, contati da lei nelle misure del gioco, e quanto rimpicciolirla: il bersaglio si avvicina e
# il disegno si stringe perché tutto resti fra lei e il bordo libero dello schermo.
func _aim() -> PackedVector2Array:
	var is_circle: bool = _move.shape == TechniqueData.Shape.CIRCLE or _move.shape == TechniqueData.Shape.NO_AIM
	var stays: bool = _move.helps_ally() or _move.shape == TechniqueData.Shape.NO_AIM
	var room: float = _room()
	var across: float = _move.radius * 2.0 + BODY_ROOM if is_circle else minf(_move.attack_range, FARTHEST)
	var small: float = clampf(room / maxf(across, 0.1), CONFIG.try_scale.x, CONFIG.try_scale.y)
	_show.scale = Vector3.ONE * small
	var reach: float = 0.0 if stays else clampf(room / small - (_move.radius if is_circle else 0.0), 0.0, _move.attack_range)
	var far: Vector2 = _throw_way() * reach
	return PackedVector2Array([far, far]) if is_circle else PackedVector2Array([Vector2.ZERO, far])
