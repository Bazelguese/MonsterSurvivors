class_name ZonesGiant
extends Node
## Il gigante nella tana (prova sulla brughiera, docs/PIANO_TANA.md): il boss dorme in
## mezzo alla sua ultima orda; entrati, si sveglia e pesta il punto in cui sta il
## domatore, segnato a terra prima. Se lo manca la zampa resta piantata: ogni mossa che
## la colpisce fa una tacca di Squilibrio, due se è la sua debolezza. All'ultima tacca
## cade e si chiama il duello, che comincia con lui a terra. Non ha vita e non sta negli
## array dell'orda. Qui ci sono regole e orologi (in secondi di gioco); chi disegna è
## ZonesGiantView, la barra è ZonesGiantHud.

enum Phase { HIDDEN, ASLEEP, CALLED, DOZING, WAKING, CALM, WARNING, STUCK, LIFTING, FALLING, DONE }

signal phase_changed(phase: Phase)
## Ogni fotogramma finché c'è: dov'è, dove mira o sta la zampa, a che punto è la fase (0-1).
signal posed(phase: Phase, share: float, at: Vector2, paw: Vector2)
## Il colpo è arrivato: ha preso il domatore?
signal slammed(at: Vector2, hit_tamer: bool)
signal stagger_changed(hits: int, maximum: int)
## Mentre si mira: dove è la zampa e quante tacche farebbe la mossa (0 = non la prende).
signal aim_told(at: Vector2, notches: int, weak: bool)
## Una mossa ha preso la zampa: quante tacche, e se era la sua debolezza.
signal paw_struck(at: Vector2, notches: int, weak: bool)
## I segni a terra (ZonesTricks.Mark): l'area che sta per colpire, o la zampa da colpire.
signal marks_changed(marks: Array)

## Per gli altri sistemi: il colpo.
## La zampa è piantata: i mostri ci corrono (INF = basta).
signal rush_called(point: Vector2, near: float, speed: float)
signal focus_granted(amount: float)
signal tamer_struck(damage: float)
signal tamer_shoved(way: Vector2)
signal monster_struck(monster: int, damage: float, attack_type: TypeData, physical: bool)
signal area_struck(from: Vector2, to: Vector2, radius: float, damage: float, way: Vector2, lift: float, pass_id: int)
signal strike_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet)
signal sound_wanted(sound: SoundData)
signal shaken(amount: float)
## La tana: il domatore è entrato, non può uscire, la camera tiene dentro tutti e due,
## l'orologio delle 20:00 è fermo.
signal arena_entered(index: int)
signal hostile_ground_changed(hostile: bool)
signal fence_changed(center: Vector2, radius: float)
signal camera_shared(point: Vector2, view: Vector3)
signal clock_held(held: bool)
## L'ultima orda, come le bande di ZonesWar.
signal band_wanted(band: int, center: Vector2, posts: PackedVector2Array, element: TypeData, share: float, stage_two_share: float)
signal band_ordered(band: int, attacks: bool)
## È caduto: il duello comincia con lui a terra, e comincia adesso.
signal boss_floored
signal boss_called

@export var config: ZonesConfig
@export var chart: TypeChart
## Di che elemento sembra il colpo a terra: solo il colore.
@export var slam_type: TypeData
@export var slam_sound: SoundData
@export var roar_sound: SoundData
@export var hit_sound: SoundData

## Il numero della sua banda: dopo le pattuglie, prima delle colonne.
const BAND: int = 90
## Quanto dentro il bordo bisogna arrivare per svegliarlo; quanto fuori si può stare dopo
## la conferma, e quanto dentro si resta quando il varco è chiuso.
const WAKES_INSIDE: float = 4.0
const LEASH: float = 7.0
const WALL: float = 1.0
## Attorno a lui, mentre dorme, non c'è nessuno; i rimpiazzi arrivano da fuori.
const CLEAR: float = 6.0
const ARRIVES: Vector2 = Vector2(4.0, 8.0)
const TAMER_RADIUS: float = 0.4
const FALL_LOOK: float = 1.7
const IDLE: Array[TechniqueData.Effect] = [TechniqueData.Effect.SHIELD, TechniqueData.Effect.REWIND, TechniqueData.Effect.DECOY,
	TechniqueData.Effect.STAT_BOOST, TechniqueData.Effect.SQUAD_BOOST, TechniqueData.Effect.HEARTBEAT_RUSH]
## I colpi del gigante hanno un numero loro, lontano da quelli dei luoghi.
const FIRST_PASS: int = 1000000

var phase: Phase = Phase.HIDDEN
var hits: int = 0
var _at: Vector2 = Vector2.ZERO
var _paw: Vector2 = Vector2.ZERO
var _left: float = 0.0
var _length: float = 1.0
var _missed: bool = false
var _sim_speed: float = 1.0
var _tamer: Vector2 = Vector2.ZERO
var _monsters: PackedVector2Array = PackedVector2Array()
var _under: Dictionary[int, bool] = {}
var _team: PackedInt32Array = PackedInt32Array()
var _damage: float = 1.0
var _army: int = 0
var _alive: int = 0
var _refill_left: float = 0.0
var _scene: bool = false
var _techniques: Array[TechniqueData] = []
var _pass: int = FIRST_PASS
var _drew: bool = false
# Le vene spezzate: quanto di più resta segnata l'area (occhi), se dorme ancora (sonno).
var _ease: float = 1.0
var _sleepy: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _process(delta: float) -> void:
	if phase == Phase.HIDDEN or phase == Phase.DONE:
		return
	var sim_delta: float = delta * _sim_speed
	_left = maxf(_left - sim_delta, 0.0)
	_refill(sim_delta)
	match phase:
		Phase.CALLED:
			if _tamer.distance_to(config.lair) <= config.lair_radius - WAKES_INSIDE:
				_wake()
		Phase.DOZING:
			# Come a zampa piantata: aspetta che la raffica finisca.
			if _left <= 0.0 and not _scene:
				_rouse()
		Phase.WAKING:
			if _left <= 0.0:
				_begin(Phase.CALM, config.giant_calm)
		Phase.CALM:
			_walk(sim_delta)
			if _left <= 0.0:
				_paw = _at + (_tamer - _at).limit_length(config.giant_reach)
				_begin(Phase.WARNING, config.giant_warning * _ease)
		Phase.WARNING:
			if _left <= 0.0:
				_slam()
		Phase.STUCK:
			# Chi apre il Focus in tempo ha la sua raffica: la zampa aspetta che finisca.
			if _left <= 0.0 and not _scene:
				_begin(Phase.LIFTING, config.giant_lift)
		Phase.LIFTING:
			if _left <= 0.0:
				_begin(Phase.CALM, config.giant_calm)
		Phase.FALLING:
			# Il duello aspetta che la raffica finisca di vedersi.
			if _left <= 0.0 and not _scene:
				_end()
				boss_floored.emit()
				boss_called.emit()
				return
	if is_fighting():
		var view: Vector3 = config.giant_camera
		view.x += maxf(_at.distance_to(_tamer) - config.giant_near, 0.0) * config.giant_camera_back
		if phase == Phase.FALLING:
			# Caduto, si guarda lui: la camera sta a metà strada, quindi si punta oltre.
			camera_shared.emit(_tamer + (_at - _tamer) * FALL_LOOK, config.giant_fall_camera)
		else:
			camera_shared.emit(_at, view)
	_tell_marks()
	posed.emit(phase, 1.0 - _left / _length, _at, _paw)


## Dal risveglio alla caduta.
func is_fighting() -> bool:
	return phase >= Phase.DOZING and phase <= Phase.FALLING


## Le mosse gli fanno tacche: zampa piantata, o dorme ancora (vena del sonno).
func is_open() -> bool:
	return phase == Phase.STUCK or phase == Phase.DOZING


## Dov'è, e dove colpirlo (INF = non si può): per le prove e la partita automatica.
func spot() -> Vector2:
	return _at


func open_paw() -> Vector2:
	return _paw if is_open() else Vector2.INF


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_at = config.lair
	_paw = _at
	_army = config.giant_army


## Da ZonesLair: la tana è aperta, e lui dentro dorme; si è confermato di entrare.
func on_lair_opened() -> void:
	if phase == Phase.HIDDEN:
		_begin(Phase.ASLEEP, 1.0)


func on_descended() -> void:
	clock_held.emit(true)
	fence_changed.emit(config.lair, config.lair_radius + LEASH)
	_begin(Phase.CALLED, 1.0)


## Da collegare a eyes_broken e sleep_broken delle attività: le vene si sentono anche qui.
func on_eyes_broken(ease_more: float) -> void:
	_ease = ease_more


func on_sleep_broken() -> void:
	_sleepy = true


func on_boss_strength_changed(_life: float, damage: float) -> void:
	_damage = damage


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_scene_changed(active: bool) -> void:
	_scene = active


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monsters = positions


func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_team = field


func on_burrow_changed(monster: int, underground: bool, _position: Vector2) -> void:
	if underground:
		_under[monster] = true
	else:
		_under.erase(monster)


func on_band_born(band: int, amount: int) -> void:
	if band == BAND:
		_alive += amount


func on_band_lost(band: int, amount: int) -> void:
	if band == BAND:
		_alive -= amount
		_army -= amount


func on_band_returned(band: int, amount: int) -> void:
	if band == BAND:
		_alive -= amount


## La partita è finita, o il duello è partito da solo.
func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_end()


func on_boss_requested(_elapsed: float) -> void:
	_end()


## Da collegare al segnale shot_landed del Tempo: il colpo di lancio di una mossa, una
## volta sola per lancio, coi suoi punti e le sue misure di adesso.
func on_techniques_changed(techniques: Array[TechniqueData], _owners: Array[MonsterData], _slots: PackedInt32Array) -> void:
	_techniques = techniques


## Mentre si mira: quante tacche farebbe la mossa così com'è mirata (0 = non la prende).
func on_aim_moved(slot: int, a: Vector2, b: Vector2) -> void:
	var technique: TechniqueData = _techniques[slot] if slot >= 0 and slot < _techniques.size() else null
	var takes: bool = technique != null and is_open() and reaches(technique, a, a, b, _paw, config.paw_radius)
	var weak: bool = takes and chart.hits_weakness(technique.type, config.boss.types)
	aim_told.emit(_paw, (2 if weak else 1) if takes else 0, weak)


func on_shot_landed(_slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	if not is_open() or not reaches(technique, origin, a, b, _paw, config.paw_radius):
		return
	var weak: bool = chart.hits_weakness(technique.type, config.boss.types)
	var notches: int = 2 if weak else 1
	hits = mini(hits + notches, config.giant_stagger)
	stagger_changed.emit(hits, config.giant_stagger)
	paw_struck.emit(_paw, notches, weak)
	sound_wanted.emit(hit_sound)
	if hits >= config.giant_stagger:
		_fall()


## Da ZonesEvents: la grande carica l'ha già ferito.
func on_wounded(notches: int) -> void:
	hits = mini(hits + notches, config.giant_stagger - 1)
	stagger_changed.emit(hits, config.giant_stagger)


## Questa mossa prende un cerchio largo width attorno a point? Conta la sua area, anche se
## colpisce un attimo dopo (aghi, creature, trappole). Chi non fa male a nessuno (scudi,
## barriere, potenziamenti, esche) no.
static func reaches(technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2, point: Vector2, width: float) -> bool:
	if technique.effect in IDLE or technique.barrier_life > 0.0:
		return false
	if not technique.strikes_at_launch() and technique.damage <= 0.0:
		return false
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			for center: Vector2 in technique.strike_points(origin, a, technique.radius):
				if center.distance_to(point) <= technique.radius + width:
					return true
			return false
		TechniqueData.Shape.LINE:
			var pieces: PackedVector2Array = technique.line_pieces(a, b, technique.width)
			for k: int in range(0, pieces.size() - 1, 2):
				if Geometry2D.get_closest_point_to_segment(point, pieces[k], pieces[k + 1]).distance_to(point) <= technique.width * 0.5 + width:
					return true
			return false
		TechniqueData.Shape.CONE:
			var far: float = a.distance_to(point)
			if far <= width:
				return true
			return far <= a.distance_to(b) + width and absf((b - a).angle_to(point - a)) <= deg_to_rad(technique.angle_degrees) * 0.5 + asin(clampf(width / far, 0.0, 1.0))
	# Senza mira: attorno a chi lancia (la catena, fin dove salta il primo lampo).
	return origin.distance_to(point) <= maxf(maxf(technique.radius, technique.attack_range), technique.chain_range) + width


# --- Il gigante -------------------------------------------------------------------------

func _begin(next: Phase, seconds: float) -> void:
	phase = next
	_length = maxf(seconds, 0.01)
	_left = _length
	phase_changed.emit(next)
	rush_called.emit(_paw if is_open() else Vector2.INF, config.paw_near, config.paw_rush)


func _wake() -> void:
	fence_changed.emit(config.lair, config.lair_radius - WALL)
	hostile_ground_changed.emit(true)
	arena_entered.emit(-1)
	band_ordered.emit(BAND, true)
	stagger_changed.emit(hits, config.giant_stagger)
	if _sleepy:
		_sleepy = false
		_begin(Phase.DOZING, config.giant_doze)
	else:
		_rouse()


func _rouse() -> void:
	sound_wanted.emit(roar_sound)
	shaken.emit(config.giant_shake.x)
	_begin(Phase.WAKING, config.giant_wake)


# Piano verso il domatore, finché non è abbastanza vicino, senza uscire dalla tana.
func _walk(sim_delta: float) -> void:
	var far: float = _at.distance_to(_tamer)
	if far > config.giant_near:
		_at = _at.move_toward(_tamer, minf(config.giant_walk * sim_delta, far - config.giant_near))
		_at = config.lair + (_at - config.lair).limit_length(config.lair_radius * 0.5)
	_paw = _at


func _slam() -> void:
	_pass += 1
	var radius: float = config.giant_radius
	var damage: float = config.giant_damage * _damage
	var hit: bool = _tamer.distance_to(_paw) <= radius + TAMER_RADIUS
	_missed = not hit
	# Prima i mostri: se il domatore cade, la partita finisce lì.
	var element: TypeData = config.boss.types[0] if not config.boss.types.is_empty() else null
	for m: int in _monsters.size():
		if not ReserveSystem.is_out(_team, m) and not _under.has(m) and _monsters[m].distance_to(_paw) <= radius:
			monster_struck.emit(m, damage, element, true)
	area_struck.emit(_paw, _paw, radius, config.giant_crush, Vector2.ZERO, config.giant_lift_height, _pass)
	strike_shown.emit(TechniqueData.Shape.CIRCLE, _paw, _paw, radius, slam_type.color, TechniqueData.Vfx.CRACKS, null)
	sound_wanted.emit(slam_sound)
	shaken.emit(config.giant_shake.x)
	slammed.emit(_paw, hit)
	if _missed:
		focus_granted.emit(config.giant_dodge_focus)
		_begin(Phase.STUCK, config.giant_open)
	else:
		_begin(Phase.LIFTING, config.giant_lift)
		tamer_shoved.emit(_paw.direction_to(_tamer) * config.giant_shove)
		tamer_struck.emit(damage)


# Cade: l'onda stende chi resta della sua orda.
func _fall() -> void:
	_pass += 1
	_army = 0
	area_struck.emit(_at, _at, config.lair_radius * 2.0, 1.0, Vector2.ZERO, config.giant_lift_height, _pass)
	strike_shown.emit(TechniqueData.Shape.CIRCLE, _at, _at, config.giant_radius * 1.5, slam_type.color, TechniqueData.Vfx.SHOCKWAVE, null)
	sound_wanted.emit(slam_sound)
	shaken.emit(config.giant_shake.y)
	_begin(Phase.FALLING, config.giant_fall)


func _end() -> void:
	if phase == Phase.DONE:
		return
	phase = Phase.DONE
	phase_changed.emit(phase)
	_tell_marks()


# I posti vuoti si riempiono: tutti insieme finché dorme (e nessuno lo vede), da fuori
# della conca quando è sveglio.
func _refill(sim_delta: float) -> void:
	_refill_left -= sim_delta
	if _refill_left > 0.0 or phase == Phase.FALLING or _tamer.distance_to(config.lair) > config.giant_seen_from:
		return
	_refill_left = config.giant_refill_every
	var missing: int = mini(config.giant_field, _army) - _alive
	var posts: PackedVector2Array = PackedVector2Array()
	if is_fighting():
		for n: int in mini(missing, config.giant_refill):
			posts.append(Vector2.from_angle(_rng.randf() * TAU) * (config.lair_radius + _rng.randf_range(ARRIVES.x, ARRIVES.y)))
	elif _alive == 0:
		for n: int in missing:
			posts.append(Vector2.from_angle(_rng.randf() * TAU) * sqrt(lerpf(CLEAR * CLEAR, pow(config.lair_radius - WAKES_INSIDE, 2.0), _rng.randf())))
	if posts.is_empty():
		return
	var element: TypeData = config.boss.types[0] if not config.boss.types.is_empty() else null
	band_wanted.emit(BAND, config.lair, posts, element, config.element_share, config.giant_stage_two)


# L'area che sta per colpire (arancio), o la zampa da colpire (verde), che si svuota.
func _tell_marks() -> void:
	var marks: Array[ZonesTricks.Mark] = []
	if phase == Phase.WARNING or is_open():
		var mark: ZonesTricks.Mark = ZonesTricks.Mark.new()
		mark.a = _paw
		mark.b = _paw
		mark.harms = phase == Phase.WARNING
		mark.size = config.giant_radius if mark.harms else config.paw_radius
		mark.share = 1.0 - _left / _length if mark.harms else _left / _length
		marks.append(mark)
	if not marks.is_empty() or _drew:
		marks_changed.emit(marks)
	_drew = not marks.is_empty()
