class_name EvolutionScene
extends Node
## Il regista della scena dell'evoluzione (docs/superpowers/specs/2026-12-28-scena-evoluzione-design.md).
## Sta fra EvolutionSystem ed EvolutionScreen: riceve le strade e l'evoluzione, gioca la scena sul campo e
## poi le passa alla schermata, tali e quali. Il gioco è già fermo (evolution_changed) e il mostro evolve
## solo alla conferma: qui si guarda e basta. Tempo vero.
## Se il mostro non è in campo e in piedi, se non ha lo scheletro o se plays è spento, passa subito tutto. Solo segnali e conti: i disegni sono di EvolutionView.

## Le strade e l'evoluzione, per la schermata.
signal paths_passed(paths: Array[GrowthPathData])
signal evolution_passed(monster: int, data: MonsterData, from_stage: int, to_stage: int, how: String)
## Come evolution_passed, ma solo quando non c'è stata scena: per il suono di sempre.
signal offered_plain(monster: int, data: MonsterData, from_stage: int, to_stage: int, how: String)
## La scena si guarda (interfaccia e cursore via), fino alla schermata.
signal playing_changed(active: bool)
## Chi disegna nel mondo si nasconde, fino alla conferma.
signal staged_changed(active: bool)
## Alla Squadra: chi serve, di che colore si fanno gli altri e quanto posto gli lasciano (unità); e la fine.
signal actor_wanted(monster: int, tint: Color, room: float)
signal actor_released
## Alla Squadra: la luce si è aperta, e i compagni tornano nei loro colori.
signal mates_tinted(tint: Color)
## E che esultino con lui.
signal mates_cheered
## Al domatore: cosa guarda (Vector3.INF = finita) e di quanto si vede farsi da parte.
signal watch_wanted(look: Vector3, aside: Vector2)
## Alla telecamera.
signal framed(look: Vector3, tilt: float, turn: float, distance: float, lens: float)
signal released(turn: float, at_once: bool)
signal shaken(amount: float)
## A orda e filtro: il protagonista (vuoto = finita), quanto è largo; quanto è buio il resto, e quanto poi si
## illumina tutto (0-1).
signal shot_framed(points: PackedVector2Array, pad: float)
signal darkened(amount: float, dawn: float)
## A chi disegna erba e cespugli: si aprono davanti al mostro, sulla strada dello sguardo (way), per quella
## larghezza; amount = quanto (0 = niente).
signal grass_parted(at: Vector2, way: Vector2, radius: float, amount: float)
## Ai suoni.
signal music_hushed(active: bool, seconds: float)
signal sound_wanted(sound: SoundData)
## A chi disegna: comincia; un passo (at = secondi dentro quel momento); si passa alla schermata, e resta il
## corpo nuovo in piedi; è finita.
signal scene_started(cast: EvolutionCast)
signal scene_moved(phase: EvolutionTiming.Phase, at: float, delta: float)
signal scene_handed
signal scene_closed

## Un fotogramma lento non salta un pezzo di scena.
const LONGEST_STEP: float = 0.1
## In quanti secondi l'erba si apre davanti al mostro.
const PARTING: float = 0.35
## Quanto è largo chi potrebbe stare in mezzo (metà, unità) e quanto pesa se entra solo da un lato.
const PERSON: float = 0.6
const AT_THE_EDGE: float = 0.6
## Quanto il domatore sta più indietro del mostro, quando si fa da parte (unità): così si vede intero.
const STEP_BACK: float = 3.6
const STEP_SIDE: float = 1.4

@export var config: EvolutionSceneConfig
@export var terrain: TerrainData
## La mappa con le rocce (il canyon); vuoto = solo il terreno.
@export var map_shape: MapShape
## Spento: come se la scena non ci fosse.
@export var plays: bool = true

var _paths: Array[GrowthPathData] = []
var _has_paths: bool = false
var _how: String = ""
var _cast: EvolutionCast
# Si sta guardando; e la scena è passata alla schermata ma non è ancora confermata.
var _playing: bool = false
var _standing: bool = false
var _told: bool = false
# Una mossa da imparare a schermo, e la scena che aspetta; il boss ha chiamato.
var _learning: bool = false
var _waits: bool = false
var _boss_called: bool = false
var _rides: bool = false
var _clock: float = 0.0
var _phase: int = -1
var _begins: PackedFloat32Array = PackedFloat32Array()
var _beats_left: PackedFloat32Array = PackedFloat32Array()
var _solids: PackedVector3Array = PackedVector3Array()
var _tamer: Vector2 = Vector2.ZERO
var _positions: PackedVector2Array = PackedVector2Array()
var _field: PackedInt32Array = PackedInt32Array()
# Da dove parte la telecamera [punto guardato, inclinazione, giro, distanza, lente] e il verso scelto.
var _from: Array = []
var _turn: float = 0.0
# Dove guardava chi gioca, se si comincia dalla scena di un premio (INF = dove guarda la telecamera adesso).
var _base: float = INF
# L'erba aperta davanti: quanto, dove, verso dove e quanto è larga la strada.
var _parted: float = 0.0
var _parted_at: Vector2 = Vector2.ZERO
var _parted_way: Vector2 = Vector2.ZERO
var _parted_wide: float = 1.0


func _process(delta: float) -> void:
	if _playing:
		advance(minf(delta, LONGEST_STEP))
	# L'erba si apre in fretta, e si richiude quando è tutto finito.
	var wanted: float = 1.0 if _standing else 0.0
	if _parted != wanted:
		_parted = move_toward(_parted, wanted, delta / PARTING)
		grass_parted.emit(_parted_at, _parted_way, _parted_wide, smoothstep(0.0, 1.0, _parted))


## Invio e clic la saltano, da skip_from in poi. Finché si guarda nessun tasto arriva al gioco.
func _input(event: InputEvent) -> void:
	if not _playing or not (event is InputEventKey or event is InputEventMouseButton):
		return
	var skips: bool = event.is_action_pressed(&"ui_accept") and not event.is_echo()
	var click: InputEventMouseButton = event as InputEventMouseButton
	skips = skips or (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT)
	get_viewport().set_input_as_handled()
	if skips and _clock >= config.skip_from:
		_hand_over()


# --- Da EvolutionSystem ---

## Da collegare al segnale paths_offered, che arriva prima di evolution_offered.
func on_paths_offered(paths: Array[GrowthPathData]) -> void:
	_paths = paths
	_has_paths = true


## Da collegare al segnale evolution_offered.
func on_evolution_offered(monster: int, data: MonsterData, from_stage: int, to_stage: int, how: String) -> void:
	_how = how
	_cast = _make_cast(monster, data, from_stage, to_stage)
	# C'è una mossa da imparare, e la sua schermata sta sopra: prima quella, poi la scena.
	if _cast != null and _learning:
		_waits = true
		return
	_start(monster, data, from_stage, to_stage)


# Chiama il mostro in scena, se c'è; altrimenti passa subito tutto.
func _start(monster: int, data: MonsterData, from_stage: int, to_stage: int) -> void:
	_told = false
	if _cast != null:
		actor_wanted.emit(monster, config.mates_tint, _pad() + config.elbow_room)
	if not _told:
		_cast = null
		offered_plain.emit(monster, data, from_stage, to_stage, _how)
		_pass_on(monster, data, from_stage, to_stage)
		return
	_begin()


## Da collegare al segnale learning_changed di MovesSystem.
func on_learning_changed(active: bool) -> void:
	_learning = active
	if not active and _waits:
		_waits = false
		_start(_cast.monster, _cast.data, _cast.from_stage, _cast.to_stage)


## Da collegare al segnale boss_requested di RunSystem: il boss chiama, niente più scene.
func on_boss_requested(_elapsed: float = 0.0) -> void:
	_boss_called = true
	if _playing:
		_hand_over()


## Da collegare al segnale evolution_changed: confermato, torna tutto com'era.
func on_evolution_changed(active: bool) -> void:
	if active:
		return
	_waits = false
	if _playing:
		_stop_watching()
	if not _standing:
		return
	_standing = false
	_cast = null
	scene_closed.emit()
	actor_released.emit()
	watch_wanted.emit(Vector3.INF, Vector2.ZERO)
	staged_changed.emit(false)


## Da collegare al segnale actor_told della Squadra: il mostro c'è, e sta lì.
func on_actor_told(_monster: int, at: Vector2, looks_right: bool, rides: bool) -> void:
	if _cast == null:
		return
	_told = true
	_rides = rides
	_cast.at = at
	_cast.place = TerrainData.ground(terrain, at)
	_cast.looks_right = looks_right


# --- Cosa c'è attorno ---

func on_solids_built(solids: PackedVector3Array) -> void:
	_solids = solids


## Da collegare al segnale based di CardScene: si comincia da lì, e alla fine si torna a questo verso.
func on_based(turn: float) -> void:
	_base = turn


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_positions = positions


func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field


## Si sta guardando la scena (non ancora la schermata).
func is_playing() -> bool:
	return _playing


# --- La scena ---

# Gli attori, o null se per questo mostro non c'è scena.
func _make_cast(monster: int, data: MonsterData, from_stage: int, to_stage: int) -> EvolutionCast:
	if not plays or _boss_called or config == null or data == null or to_stage <= from_stage or to_stage >= data.stages.size():
		return null
	var cast: EvolutionCast = EvolutionCast.new()
	cast.old_rig = data.rig_at(from_stage)
	cast.new_rig = data.rig_at(to_stage)
	if cast.old_rig == null or cast.new_rig == null:
		return null
	cast.monster = monster
	cast.data = data
	cast.from_stage = from_stage
	cast.to_stage = to_stage
	cast.timing = config.timing_for(to_stage)
	cast.old_side = data.stages[from_stage].sprite_size
	cast.new_side = data.stages[to_stage].sprite_size
	cast.old_size = EvolutionCast.figure_size(cast.old_rig, cast.old_side)
	cast.new_size = EvolutionCast.figure_size(cast.new_rig, cast.new_side)
	return cast


func _begin() -> void:
	_playing = true
	_standing = true
	_clock = 0.0
	_phase = -1
	_begins.clear()
	for phase: int in EvolutionTiming.Phase.size():
		_begins.append(_cast.timing.begins(phase))
	_beats_left = _cast.timing.beats.duplicate()
	_from = _view_now()
	_turn = _clearest(_from[2])
	_parted_at = _cast.at
	_parted_way = CameraConfig.turn_ground(Vector2.DOWN, _turn + _cast.timing.drift * 0.5) * _distance_for(_cast.timing.shares.z) * 1.1
	_parted_wide = _pad() * 2.1
	playing_changed.emit(true)
	staged_changed.emit(true)
	music_hushed.emit(true, config.music_out)
	shot_framed.emit(PackedVector2Array([_cast.at]), _pad())
	scene_started.emit(_cast)
	watch_wanted.emit(_middle(), _step_aside())
	advance(0.0)


## Un passo della scena (le prove lo chiamano da sé).
func advance(delta: float) -> void:
	_clock += delta
	if _clock >= _cast.timing.total():
		_hand_over()
		return
	while _phase + 1 < _begins.size() and _clock >= _begins[_phase + 1]:
		_phase += 1
		_enter(_phase)
	var at: float = _clock - _begins[_phase]
	if _phase == EvolutionTiming.Phase.CHANGE:
		while not _beats_left.is_empty() and at >= _beats_left[0]:
			_beats_left.remove_at(0)
			_play_note(_cast.timing.beats.size() - _beats_left.size() - 1)
	var opened: float = smoothstep(_begins[EvolutionTiming.Phase.BLOOM], _begins[EvolutionTiming.Phase.SHOWN] + 0.4, _clock)
	darkened.emit(config.darkness * smoothstep(0.0, _cast.timing.descend, _clock) * (1.0 - opened), opened)
	if opened > 0.0:
		mates_tinted.emit(config.mates_tint.lerp(Color.WHITE, opened))
	_frame()
	scene_moved.emit(_phase, at, delta)


func _enter(phase: int) -> void:
	match phase:
		EvolutionTiming.Phase.GLOW:
			sound_wanted.emit(config.glow_sound)
		EvolutionTiming.Phase.BLOOM:
			sound_wanted.emit(config.bloom_sound)
			shaken.emit(_cast.timing.shake)
			music_hushed.emit(false, config.music_back)
		EvolutionTiming.Phase.SHOWN:
			mates_cheered.emit()
		EvolutionTiming.Phase.NAMED:
			sound_wanted.emit(config.name_sound)


# Le note salgono; se sono meno dei cambi, le ultime sono sempre le più alte.
func _play_note(index: int) -> void:
	var note: int = config.notes.size() - _cast.timing.beats.size() + index
	if note >= 0 and note < config.notes.size():
		sound_wanted.emit(config.notes[note])


# Finita o saltata: si apre la schermata. Il corpo nuovo resta in piedi al suo posto fino alla conferma,
# e la telecamera torna al suo dietro al velo.
func _hand_over() -> void:
	var cast: EvolutionCast = _cast
	_stop_watching()
	scene_handed.emit()
	_pass_on(cast.monster, cast.data, cast.from_stage, cast.to_stage)


func _stop_watching() -> void:
	_playing = false
	released.emit(_from[2] if _base == INF else _base, false)
	_base = INF
	shot_framed.emit(PackedVector2Array(), 0.0)
	darkened.emit(0.0, 0.0)
	music_hushed.emit(false, config.music_back)
	playing_changed.emit(false)


func _pass_on(monster: int, data: MonsterData, from_stage: int, to_stage: int) -> void:
	if _has_paths:
		_has_paths = false
		paths_passed.emit(_paths)
	evolution_passed.emit(monster, data, from_stage, to_stage, _how)


# --- La telecamera ---

# Com'è adesso: da lì si parte. Il punto guardato è quello sul suo sguardo alla distanza del mostro.
func _view_now() -> Array:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return [_middle(), 45.0, 0.0, 20.0, config.lens]
	var distance: float = camera.global_position.distance_to(_middle())
	return [camera.global_position - camera.global_basis.z * distance, -camera.rotation_degrees.x, camera.rotation_degrees.y, distance, camera.fov]


func _middle() -> Vector3:
	return _cast.place + Vector3.UP * _cast.new_size.y * config.look_height


# A che distanza il mostro nuovo prende quella parte dello schermo.
func _distance_for(share: float, size: Vector2 = Vector2.ZERO) -> float:
	var half: float = tan(deg_to_rad(config.lens * 0.5))
	var view: Vector2 = get_viewport().get_visible_rect().size
	if size == Vector2.ZERO:
		size = _cast.new_size
	var wide: float = size.x / (2.0 * half * config.widest * view.x / maxf(view.y, 1.0))
	# Un mostro lungo e basso lo ferma la larghezza: da più lontano, nelle stesse proporzioni.
	return maxf(size.y / (2.0 * half * share), wide * _cast.timing.shares.y / share)


func _frame() -> void:
	var timing: EvolutionTiming = _cast.timing
	var down: float = smoothstep(0.0, timing.descend, _clock)
	var hushed: float = smoothstep(timing.descend, _begins[EvolutionTiming.Phase.BLOOM], _clock)
	# Da vicino a quello di prima, e indietreggia mentre cresce.
	var grown: float = smoothstep(_begins[EvolutionTiming.Phase.CHANGE], _begins[EvolutionTiming.Phase.BLOOM], _clock)
	var size: Vector2 = _cast.old_size.max(_cast.new_size * 0.55).lerp(_cast.new_size, grown)
	var look: Vector3 = _cast.place + Vector3.UP * size.y * config.look_height
	var broken: float = 1.0 - pow(1.0 - clampf((_clock - _begins[EvolutionTiming.Phase.BLOOM]) / (timing.bloom * 1.6), 0.0, 1.0), 3.0)
	var last: float = smoothstep(_begins[EvolutionTiming.Phase.BLOOM], timing.total(), _clock)
	var tilt: float = lerpf(lerpf(timing.tilts.x, timing.tilts.y, hushed), lerpf(timing.tilts.z, timing.tilts.w, last), broken)
	var near: float = lerpf(_distance_for(timing.shares.x, size), _distance_for(timing.shares.y, size), hushed)
	var far: float = lerpf(_distance_for(timing.shares.z), _distance_for(timing.shares.w), last)
	var distance: float = lerpf(near, far, broken)
	var turn: float = _turn + timing.drift * last
	var start_turn: float = _turn + rad_to_deg(angle_difference(deg_to_rad(_turn), deg_to_rad(_from[2])))
	framed.emit((_from[0] as Vector3).lerp(look, down), lerpf(_from[1], tilt, down), lerpf(start_turn, turn, down), lerpf(_from[3], distance, down), lerpf(_from[4], config.lens, down))


# Da che parte guardarlo: da dove si stava guardando, o dal lato libero più vicino.
func _clearest(wanted: float) -> float:
	var best: float = wanted
	var least: float = INF
	var distance: float = maxf(_distance_for(_cast.timing.shares.x), _distance_for(_cast.timing.shares.z))
	var solids: PackedVector3Array = SightLine.around(_cast.at, distance, _solids, terrain, map_shape)
	for n: int in config.ways:
		# Uno di qua e uno di là, sempre più lontano: a pari merito vince il più vicino.
		var turned: float = 360.0 / config.ways * ceili(n * 0.5) * (1.0 if n % 2 == 0 else -1.0)
		var way: Basis = Basis(Vector3.UP, deg_to_rad(wanted + turned))
		var hidden: float = config.turn_weight * absf(turned) / 180.0
		for tilt: float in [_cast.timing.tilts.x, _cast.timing.tilts.z] as Array[float]:
			hidden += SightLine.hidden(_middle() + way * CameraConfig.eye_offset_for(tilt, distance), _middle(), terrain, map_shape, solids)
		hidden += config.people_weight * _people_between(way, distance)
		if hidden < least - 0.001:
			least = hidden
			best = wanted + turned
	return best


# Quanti fra domatore e compagni starebbero davanti: uno intero chi lo copre, un po' meno chi entra da un lato.
func _people_between(way: Basis, distance: float) -> float:
	var toward: Vector2 = Vector2(way.z.x, way.z.z)
	var people: PackedVector2Array = PackedVector2Array()
	if not _steps_aside():
		people.append(_tamer)
	for i: int in _positions.size():
		if i != _cast.monster and not ReserveSystem.is_out(_field, i):
			people.append(_positions[i])
	var view: Vector2 = get_viewport().get_visible_rect().size
	var opening: float = tan(deg_to_rad(config.lens * 0.5)) * view.x / maxf(view.y, 1.0)
	var sum: float = 0.0
	for at: Vector2 in people:
		var off: Vector2 = at - _cast.at
		var ahead: float = off.dot(toward)
		if ahead < _pad() * 0.3 or ahead > distance:
			continue
		var beside: float = absf(off.cross(toward)) - PERSON
		if beside < _pad() * (1.0 - ahead / distance):
			sum += 1.0
		elif beside < opening * (distance - ahead):
			sum += AT_THE_EDGE
	return sum


func _pad() -> float:
	return maxf(_cast.new_size.x, _cast.new_size.y) * 0.5


# --- Il domatore ---

# È in sella a chi evolve, o gli sta così addosso che finirebbe nella luce.
func _steps_aside() -> bool:
	return _rides or _tamer.distance_to(_cast.at) < _pad() + config.elbow_room


# Di fianco sullo schermo, due passi più indietro, dalla parte libera; prima dietro alla coda.
func _step_aside() -> Vector2:
	if not _steps_aside():
		return Vector2.ZERO
	var right: Vector2 = CameraConfig.turn_ground(Vector2.RIGHT, _turn)
	var back: Vector2 = CameraConfig.turn_ground(Vector2.UP, _turn)
	var tail: float = -1.0 if _cast.looks_right else 1.0
	for side: float in [tail, -tail] as Array[float]:
		var spot: Vector2 = _cast.at + right * side * (_pad() + config.elbow_room) * STEP_SIDE + back * STEP_BACK
		if _is_open(spot):
			return spot - _tamer
	return _cast.at + right * tail * (_pad() + config.elbow_room) * STEP_SIDE + back * STEP_BACK - _tamer


func _is_open(at: Vector2) -> bool:
	if map_shape != null and map_shape.has_marks() and not map_shape.is_free(at, false):
		return false
	for solid: Vector3 in _solids:
		if at.distance_to(Vector2(solid.x, solid.y)) < solid.z + 0.4:
			return false
	return true
