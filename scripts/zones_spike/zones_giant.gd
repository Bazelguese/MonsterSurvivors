class_name ZonesGiant
extends Node
## Il gigante nella tana (prova sulla brughiera, docs/PIANO_TANA.md): il boss dorme in
## mezzo alla sua ultima orda; entrati, si sveglia e attacca con tre colpi a turno, segnati
## a terra prima (Blow). Se manca il domatore la zampa resta piantata: ogni mossa che
## la colpisce fa una tacca di Squilibrio, due se è la sua debolezza. A metà barra si
## arrabbia: due colpi di fila, e la zampa resta piantata solo dopo il secondo. All'ultima
## tacca cade e si chiama il duello, che comincia con lui a terra. Se il tempo scade prima,
## sbuca lui dalla terra sotto il domatore: stessa battaglia. Non ha vita e non sta negli
## array dell'orda. Qui ci sono regole e orologi (in secondi di gioco); chi disegna è
## ZonesGiantView, la barra è ZonesGiantHud.

enum Phase { HIDDEN, ASLEEP, CALLED, RISING, DOZING, WAKING, CALM, WARNING, STUCK, LIFTING, RAGING, FALLING, DONE }
## I tre colpi: un cerchio dove sta il domatore; mezzo giro davanti a sé, tranne proprio sotto
## di lui; la mossa della sua linea (BossData.line_move), più grande.
enum Blow { STOMP, SWEEP, LINE }

signal phase_changed(phase: Phase)
## Subito prima: quanto durerà la fase, in secondi di gioco.
signal phase_timed(phase: Phase, seconds: float)
## Ogni fotogramma finché c'è: dov'è, dove mira o sta la zampa, a che punto è la fase (0-1).
signal posed(phase: Phase, share: float, at: Vector2, paw: Vector2)
## Sta per tirare questo colpo: la zampa va da from a to (la spazzata girandogli attorno). again:
## è il secondo di fila.
signal blow_chosen(blow: Blow, from: Vector2, to: Vector2, again: bool)
## È arrabbiato (metà barra).
signal enraged
## Il tempo è scaduto: sbuca dalla terra qui, e la battaglia è attorno a questo punto.
signal surfaced(center: Vector2)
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
## Un ventaglio, per l'orda: attorno ad a verso b, largo degrees, vuoto fin da hole da a.
signal fan_struck(a: Vector2, b: Vector2, hole: float, degrees: float, damage: float, lift: float, pass_id: int)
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
## Quanto è grande la mappa: dove sbuca ci deve stare tutta la battaglia.
@export var arena: ArenaConfig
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
## In che ordine prova i colpi: ne salta uno se da lì non prenderebbe il domatore.
const TURNS: Array[Blow] = [Blow.STOMP, Blow.SWEEP, Blow.LINE]
## Dove finisce la zampa: la spazzata a tanti gradi dal mezzo, la linea a questa parte.
const SWEEP_ENDS: float = 72.0
const LINE_ENDS: float = 0.7
## Quante crepe lascia la spazzata, e quanto larghe rispetto alla sua fascia.
const SWEEP_CRACKS: int = 5
const CRACK_SHARE: float = 0.34
## Mentre sta per sbucare la terra trema ogni tanto, piano.
const RUMBLE_EVERY: float = 0.45
const RUMBLE_SHARE: float = 0.5

var phase: Phase = Phase.HIDDEN
var hits: int = 0
## Il centro della battaglia: la tana, o dove è sbucato.
var _home: Vector2 = Vector2.ZERO
var _at: Vector2 = Vector2.ZERO
var _paw: Vector2 = Vector2.ZERO
var _left: float = 0.0
var _length: float = 1.0
var _missed: bool = false
# Il colpo di adesso: quale, la sua area (come quelle degli élite) e il vuoto in mezzo; da che
# parte gira la spazzata; il prossimo da provare; se è il secondo di fila, o se sta per esserlo.
var _blow: Blow = Blow.STOMP
var _shape: TechniqueData.Shape = TechniqueData.Shape.CIRCLE
var _a: Vector2 = Vector2.ZERO
var _b: Vector2 = Vector2.ZERO
var _size: float = 1.0
var _hole: float = 0.0
var _turn: float = 1.0
var _next: int = 0
var _again: bool = false
var _angry: bool = false
var _rumble_left: float = 0.0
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
# Il tempo è scaduto ed è sbucato lui: non è nella tana.
var _surfaced: bool = false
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
			if _tamer.distance_to(_home) <= config.lair_radius - WAKES_INSIDE:
				_wake()
		Phase.RISING:
			_rumble_left -= sim_delta
			if _rumble_left <= 0.0:
				_rumble_left = RUMBLE_EVERY
				shaken.emit(config.giant_shake.x * RUMBLE_SHARE)
			if _left <= 0.0:
				_burst_out()
		Phase.DOZING:
			# Come a zampa piantata: aspetta che la raffica finisca.
			if _left <= 0.0 and not _scene:
				if _surfaced:
					_rest()
				else:
					_rouse()
		Phase.WAKING:
			if _left <= 0.0:
				if _sleepy:
					# Sbucato con la vena del sonno spezzata: è ancora intontito.
					_sleepy = false
					_paw = _at
					_begin(Phase.DOZING, config.giant_doze)
				else:
					_rest()
		Phase.RAGING:
			if _left <= 0.0:
				_begin(Phase.CALM, config.giant_calm)
		Phase.CALM:
			_walk(sim_delta)
			if _left <= 0.0:
				_aim()
		Phase.WARNING:
			if _left <= 0.0:
				_slam()
		Phase.STUCK:
			# Chi apre il Focus in tempo ha la sua raffica: la zampa aspetta che finisca.
			if _left <= 0.0 and not _scene:
				_begin(Phase.LIFTING, config.giant_lift)
		Phase.LIFTING:
			if _left <= 0.0:
				if _again:
					_aim()
				else:
					_rest()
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
	_home = config.lair
	_at = _home
	_paw = _at
	_army = config.giant_army


## Da ZonesLair: la tana è aperta, e lui dentro dorme; si è confermato di entrare.
func on_lair_opened() -> void:
	if phase == Phase.HIDDEN:
		_begin(Phase.ASLEEP, 1.0)


func on_descended() -> void:
	clock_held.emit(true)
	fence_changed.emit(_home, config.lair_radius + LEASH)
	_begin(Phase.CALLED, 1.0)


## Da RunSystem: il tempo è scaduto e nella tana non si è entrati. Sbuca lui, sotto il domatore.
func on_time_ran_out() -> void:
	if phase > Phase.ASLEEP:
		return
	_surfaced = true
	var most: float = maxf(arena.size * 0.5 - config.lair_radius - ARRIVES.y, 0.0)
	_home = _tamer.clamp(Vector2.ONE * -most, Vector2.ONE * most)
	_at = _home + (_tamer - _home).limit_length(config.lair_radius * 0.5)
	_paw = _at
	_shape = TechniqueData.Shape.CIRCLE
	_a = _paw
	_b = _paw
	_size = config.giant_rise_radius
	_hole = 0.0
	clock_held.emit(true)
	fence_changed.emit(_home, config.lair_radius - WALL)
	hostile_ground_changed.emit(true)
	arena_entered.emit(-1)
	surfaced.emit(_home)
	sound_wanted.emit(slam_sound)
	_begin(Phase.RISING, config.giant_rise)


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
	phase_timed.emit(next, _length)
	phase_changed.emit(next)
	rush_called.emit(_paw if is_open() else Vector2.INF, config.paw_near, config.paw_rush)


func _wake() -> void:
	fence_changed.emit(_home, config.lair_radius - WALL)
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


# Riprende fiato; appena ha metà barra, prima si arrabbia.
func _rest() -> void:
	if _angry or hits < config.giant_stagger * config.giant_rage_at:
		_begin(Phase.CALM, config.giant_calm)
		return
	_angry = true
	enraged.emit()
	sound_wanted.emit(roar_sound)
	shaken.emit(config.giant_shake.y)
	strike_shown.emit(TechniqueData.Shape.CIRCLE, _at, _at, config.giant_radius, config.boss.types[0].color, TechniqueData.Vfx.SHOCKWAVE, null)
	_begin(Phase.RAGING, config.giant_rage)


# Esce: chi gli sta sopra viene sbalzato via. Non lascia aperture: la battaglia comincia adesso.
func _burst_out() -> void:
	_pass += 1
	var hit: bool = _inside(_tamer)
	_hurt_monsters(config.giant_damage * _damage)
	area_struck.emit(_at, _at, _size, config.giant_crush, Vector2.ZERO, config.giant_lift_height, _pass)
	strike_shown.emit(TechniqueData.Shape.CIRCLE, _at, _at, _size * 1.4, slam_type.color, TechniqueData.Vfx.SHOCKWAVE, null)
	_show_cracks(_shape, _at, _at, _size)
	sound_wanted.emit(slam_sound)
	sound_wanted.emit(roar_sound)
	shaken.emit(config.giant_shake.y)
	band_ordered.emit(BAND, true)
	stagger_changed.emit(hits, config.giant_stagger)
	_begin(Phase.WAKING, config.giant_wake)
	if hit:
		tamer_shoved.emit(_way_out(_at) * config.giant_shove)
		tamer_struck.emit(config.giant_damage * _damage)


# Piano verso il domatore, finché non è abbastanza vicino, senza uscire dalla tana.
func _walk(sim_delta: float) -> void:
	var far: float = _at.distance_to(_tamer)
	if far > config.giant_near:
		_at = _at.move_toward(_tamer, minf(config.giant_walk * sim_delta, far - config.giant_near))
		_at = _home + (_at - _home).limit_length(config.lair_radius * 0.5)
	_paw = _at


# Il prossimo colpo, a turno, fra quelli che da qui prenderebbero il domatore.
func _aim() -> void:
	for step: int in TURNS.size():
		_set_blow(TURNS[(_next + step) % TURNS.size()])
		if _inside(_tamer):
			_next += step + 1
			break
	if not _inside(_tamer):
		_set_blow(Blow.STOMP)
	var from: Vector2 = _paw
	var seconds: float = config.giant_warning
	if _blow == Blow.SWEEP:
		from = _at + (_b - _at).rotated(-_turn * deg_to_rad(SWEEP_ENDS)).normalized() * (config.giant_sweep.x + config.giant_sweep.y) * 0.5
		seconds = config.giant_sweep_warning
	elif _blow == Blow.LINE:
		from = _at.lerp(_paw, 0.3)
		seconds = config.giant_line_warning
	blow_chosen.emit(_blow, from, _paw, _again)
	_begin(Phase.WARNING, seconds * _ease * (config.giant_second_warning if _again else 1.0))


# L'area di un colpo verso il domatore, e dove finisce la zampa.
func _set_blow(blow: Blow) -> void:
	_blow = blow
	_hole = 0.0
	var way: Vector2 = _at.direction_to(_tamer) if _at != _tamer else Vector2.DOWN
	match blow:
		Blow.STOMP:
			_shape = TechniqueData.Shape.CIRCLE
			_a = _at + (_tamer - _at).limit_length(config.giant_reach)
			_b = _a
			_size = config.giant_radius
			_paw = _a
		Blow.SWEEP:
			_shape = TechniqueData.Shape.CONE
			_a = _at
			_b = _at + way * config.giant_sweep.y
			_size = config.giant_sweep_degrees
			_hole = config.giant_sweep.x
			# Finisce dalla parte dove c'è più posto per andarla a colpire.
			var middle: float = (config.giant_sweep.x + config.giant_sweep.y) * 0.5
			_turn = 1.0
			_paw = _at + way.rotated(deg_to_rad(SWEEP_ENDS)) * middle
			var other: Vector2 = _at + way.rotated(-deg_to_rad(SWEEP_ENDS)) * middle
			if other.distance_to(_home) < _paw.distance_to(_home):
				_turn = -1.0
				_paw = other
		Blow.LINE:
			_set_line_move(way)


# La mossa della sua linea, con le regole degli élite (EliteAttacks) e più grande.
func _set_line_move(way: Vector2) -> void:
	var move: TechniqueData = config.boss.line_move
	if move == null:
		_set_blow(Blow.STOMP)
		return
	var reach: float = move.attack_range * config.giant_line_scale
	_shape = move.shape
	_a = _at
	match move.shape:
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			_b = _at + way * reach
			_size = move.angle_degrees if move.shape == TechniqueData.Shape.CONE else move.width * config.giant_line_scale
			_paw = _at.lerp(_b, LINE_ENDS)
		_:
			_shape = TechniqueData.Shape.CIRCLE
			_a = _at + (_tamer - _at).limit_length(reach if move.shape == TechniqueData.Shape.CIRCLE else 0.0)
			_b = _a
			_size = move.radius * config.giant_line_scale
			_paw = _a


## Questo punto è dentro l'area che sta per colpire?
func _inside(point: Vector2) -> bool:
	if _shape == TechniqueData.Shape.CIRCLE:
		return point.distance_to(_a) <= _size + TAMER_RADIUS
	return point.distance_to(_a) >= _hole and EliteAttacks.inside(_shape, PackedVector2Array([_a]), PackedVector2Array([_b]), _size, point)


## L'area che sta per colpire prende questo punto? (per la partita automatica)
func threatens(point: Vector2) -> bool:
	return (phase == Phase.WARNING or phase == Phase.RISING) and _inside(point)


## Che colpo è (per le prove e la partita automatica).
func blow() -> Blow:
	return _blow


func is_angry() -> bool:
	return _angry


func _way_out(from: Vector2) -> Vector2:
	return from.direction_to(_tamer) if from != _tamer else Vector2.DOWN


func _hurt_monsters(damage: float) -> void:
	var element: TypeData = config.boss.types[0] if not config.boss.types.is_empty() else null
	var physical: bool = _blow != Blow.LINE or config.boss.line_move.is_physical()
	for m: int in _monsters.size():
		if not ReserveSystem.is_out(_team, m) and not _under.has(m) and _hits_monster(_monsters[m]):
			monster_struck.emit(m, damage, element, physical)


func _hits_monster(point: Vector2) -> bool:
	return point.distance_to(_a) <= _size if _shape == TechniqueData.Shape.CIRCLE else _inside(point)


func _slam() -> void:
	_pass += 1
	var damage: float = [config.giant_damage, config.giant_sweep_damage, config.giant_line_damage][_blow] * _damage
	var hit: bool = _inside(_tamer)
	_missed = not hit
	# Prima i mostri: se il domatore cade, la partita finisce lì.
	_hurt_monsters(damage)
	_strike()
	sound_wanted.emit(slam_sound)
	shaken.emit(config.giant_shake.x)
	slammed.emit(_paw, hit)
	if _missed:
		focus_granted.emit(config.giant_dodge_focus)
	# Arrabbiato: dopo il primo ne parte subito un altro, e solo quello lascia la zampa a terra.
	_again = _angry and not _again
	if _again:
		_begin(Phase.LIFTING, config.giant_second_lift)
	elif _missed:
		_begin(Phase.STUCK, config.giant_open)
	else:
		_begin(Phase.LIFTING, config.giant_lift)
	if hit:
		tamer_shoved.emit(_way_out(_paw if _blow == Blow.STOMP else _at) * config.giant_shove)
		tamer_struck.emit(damage)


# Il colpo sull'orda, e da vedere.
func _strike() -> void:
	var move: TechniqueData = config.boss.line_move if _blow == Blow.LINE else null
	match _shape:
		TechniqueData.Shape.CONE:
			fan_struck.emit(_a, _b, _hole, _size, config.giant_crush, config.giant_lift_height, _pass)
		TechniqueData.Shape.LINE:
			area_struck.emit(_a, _b, _size * 0.5, config.giant_crush, Vector2.ZERO, config.giant_lift_height, _pass)
		_:
			area_struck.emit(_a, _a, _size, config.giant_crush, Vector2.ZERO, config.giant_lift_height, _pass)
	if move != null:
		# Un colpo dato con la mano, col corpo in 3D, lo fa il modello e basta (deciso da Davide).
		if config.boss.shown_body() == null or not move.is_physical():
			strike_shown.emit(_shape, _a, _b, _size, move.type.color, move.vfx, config.boss.line_sheet())
		_show_cracks(TechniqueData.Shape.CIRCLE, _paw, _paw, config.paw_radius)
	elif _blow == Blow.SWEEP:
		var middle: Vector2 = (_b - _a).normalized() * (_hole + _a.distance_to(_b)) * 0.5
		for n: int in SWEEP_CRACKS:
			var at: Vector2 = _a + middle.rotated(deg_to_rad(_size) * ((n + 0.5) / SWEEP_CRACKS - 0.5))
			_show_cracks(TechniqueData.Shape.CIRCLE, at, at, _a.distance_to(_b) * CRACK_SHARE)
	else:
		_show_cracks(_shape, _a, _b, _size)


# Le crepe disegnate. Chi ha il corpo in 3D la terra la spacca davvero (ZonesGiantCrater).
func _show_cracks(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float) -> void:
	if config.boss.shown_body() == null:
		strike_shown.emit(shape, a, b, size, slam_type.color, TechniqueData.Vfx.CRACKS, null)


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
	if _refill_left > 0.0 or phase == Phase.RISING or phase == Phase.FALLING or _tamer.distance_to(_home) > config.giant_seen_from:
		return
	_refill_left = config.giant_refill_every
	var missing: int = mini(config.giant_field, _army) - _alive
	var posts: PackedVector2Array = PackedVector2Array()
	if is_fighting():
		# Sbucato, i suoi arrivano in tanti insieme: attorno non c'era nessuno.
		var first: bool = _surfaced and _alive == 0 and phase == Phase.WAKING
		for n: int in mini(missing, config.giant_field / 2 if first else config.giant_refill):
			posts.append(Vector2.from_angle(_rng.randf() * TAU) * (config.lair_radius + _rng.randf_range(ARRIVES.x, ARRIVES.y)))
	elif _alive == 0:
		for n: int in missing:
			posts.append(Vector2.from_angle(_rng.randf() * TAU) * sqrt(lerpf(CLEAR * CLEAR, pow(config.lair_radius - WAKES_INSIDE, 2.0), _rng.randf())))
	if posts.is_empty():
		return
	var element: TypeData = config.boss.types[0] if not config.boss.types.is_empty() else null
	band_wanted.emit(BAND, _home, posts, element, config.element_share, config.giant_stage_two)


# L'area che sta per colpire (arancio), o la zampa da colpire (verde), che si svuota.
func _tell_marks() -> void:
	var marks: Array[ZonesTricks.Mark] = []
	if phase == Phase.WARNING or phase == Phase.RISING:
		var mark: ZonesTricks.Mark = ZonesTricks.Mark.new()
		mark.a = _a
		mark.b = _b
		mark.harms = true
		mark.share = 1.0 - _left / _length
		mark.size = _size
		if _shape == TechniqueData.Shape.LINE:
			mark.shape = ZonesTricks.Shape.STRIP
			mark.size = _size * 0.5
		elif _shape == TechniqueData.Shape.CONE:
			mark.shape = ZonesTricks.Shape.SECTOR
			mark.hole = _hole
			mark.sweep = _turn if _blow == Blow.SWEEP else 0.0
		marks.append(mark)
	elif is_open():
		var mark: ZonesTricks.Mark = ZonesTricks.Mark.new()
		mark.a = _paw
		mark.b = _paw
		mark.size = config.paw_radius
		mark.share = _left / _length
		marks.append(mark)
	if not marks.is_empty() or _drew:
		marks_changed.emit(marks)
	_drew = not marks.is_empty()
