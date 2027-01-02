class_name ZonesVisit
extends Node
## Il boss si fa vivo, una volta a partita, prima della tana (docs/superpowers/specs/2027-01-01-eventi-brughiera-design.md,
## sezione 4): le regole delle tre forme (BossVisitData). Quando comincia e quando finisce lo dice ZonesEvents;
## il disegno è di ZonesVisitView. Contano solo le mosse, mai gli attacchi base. Parla solo a segnali.

## Chi c'è adesso (vuoto = nessuno), a ogni fotogramma finché dura.
signal guests_moved(guests: Array[Guest])
## Quanto è buio (0-1).
signal darkened(amount: float)
## Per ZonesEvents: quante ne sono riuscite, quante ne servono, dov'è, quanti secondi restano, se c'è già
## qualcosa da guardare; com'è finita.
signal progressed(count: int, goal: int, at: Vector2, left: float, seen: bool)
signal visit_ended(won: bool)
## Un mostro è tenuto fermo qui, alto tanto da terra (INF = libero).
signal monster_seized(monster: int, at: Vector2, lift: float)
## Per l'orda: la mano che esce fa volare chi ha intorno; una maschera sbagliata chiama aiuto.
signal area_struck(from: Vector2, to: Vector2, radius: float, damage: float, way: Vector2, lift: float, pass_id: int)
signal crowd_called(at: Vector2, amount: int, from: float)
signal tamer_struck(damage: float)
signal tamer_shoved(way: Vector2)
signal marks_changed(marks: Array)
## Nel Focus: la mossa che si mira lo prende? E la scritta di un colpo a segno.
signal aim_told(at: Vector2, line: String)
signal struck_told(at: Vector2, line: String)
signal focus_granted(amount: float)
signal told(what: String, more: String, color: Color)
signal sound_wanted(sound: SoundData)
signal shaken(amount: float)
signal camera_widened(multiplier: float)
## Abbassati fino a tanti gradi e guarda da quella parte (zero = basta).
signal camera_led(tilt: float, way: Vector2)
## Nel Focus tieni dentro anche lui, se è vicino (INF = no): gli altri due numeri non servono.
signal camera_kept(at: Vector2, near: float, speed: float)

const WON_COLOR: Color = Color(0.45, 0.92, 0.55)
const BAD_COLOR: Color = Color(1.0, 0.36, 0.3)
## La mano fa il danno di un colpo di un luogo ai nemici, e li solleva.
const HAND_CRUSH: float = 30.0
const HAND_LIFT: float = 2.0
const FIRST_PASS: int = 900000
## Dove provare a metterlo, girando attorno al domatore (gradi), se lì c'è qualcosa.
const TURNS: Array[float] = [0.0, 18.0, -18.0, 36.0, -36.0, 60.0, -60.0, 90.0, -90.0, 130.0, -130.0, 180.0]
const PLACE_CLEAR: float = 2.5
const SIDES: int = 24
## Da quando compare a quando si vede tutto, e quanto ci mette ad andarsene.
const RISE_SECONDS: float = 1.1
const SINK_SECONDS: float = 0.45
## Nel Focus la telecamera tiene dentro anche lui, se è entro tanto dal domatore.
const KEEP_NEAR: float = 15.0
const HAND_RISE: float = 0.22


## Una cosa di lui che si vede: la figura, una maschera, una mano.
class Guest:
	var at: Vector2 = Vector2.ZERO
	## Verso dove guarda.
	var way: Vector2 = Vector2.DOWN
	## Quanto è fuori da terra (0-1), di quanto pende di lato (gradi).
	var up: float = 1.0
	var roll: float = 0.0
	## La figura: che posa, e da quando (ogni volta che cambia posto cresce).
	var pose: StringName = &""
	var moves: int = 0
	## La mano: chi tiene (-1 = nessuno), quanto è chiusa (0-1). Quanto è stata colpita, e da quanto.
	var holds: int = -1
	var closed: float = 0.0
	var hits: int = 0
	var struck: float = INF
	var is_late: bool = false
	var broken: bool = false
	# Cosa le succede, e fra quanto.
	var state: State = State.HIDDEN
	var left: float = 0.0
	# Dove si sta girando (maschere).
	var way_from: Vector2 = Vector2.DOWN
	var way_to: Vector2 = Vector2.DOWN
	var roll_from: float = 0.0
	var roll_to: float = 0.0
	var turned: float = INF
	var turns_in: float = INF


enum State { HIDDEN, WARNING, RISING, OUT, SINKING, GONE }

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var map_shape: MapShape

var _visit: BossVisitData
var _guests: Array[Guest] = []
var _running: bool = false
var _over: bool = false
var _clock: float = 0.0
var _count: int = 0
var _step: int = 0
var _touching: float = -1.0
var _blink: float = INF
var _blinked: bool = false
var _turned_at: Vector2 = Vector2.ZERO
var _turn_wait: float = 0.0
var _drew: bool = false
var _kept_at: Vector2 = Vector2.INF
var _pass: int = FIRST_PASS
# Chi è tenuto fermo, e per quanto ancora (INF = finché la mano non molla).
var _kept: Dictionary[int, float] = {}
var _sim_speed: float = 1.0
var _scene: bool = false
var _tamer: Vector2 = Vector2.ZERO
# Dove guarda la telecamera.
var _ahead: Vector2 = Vector2.UP
var _monsters: PackedVector2Array = PackedVector2Array()
var _team: PackedInt32Array = PackedInt32Array()
var _down: Dictionary[int, bool] = {}
var _under: Dictionary[int, bool] = {}
var _techniques: Array[TechniqueData] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _process(delta: float) -> void:
	var sim: float = delta * _sim_speed
	if sim <= 0.0:
		return
	_free_kept(sim)
	_advance_blink(delta)
	if not _running and _guests.is_empty():
		return
	if _running and not _over:
		_clock += sim
		match _visit.form:
			BossVisitData.Form.STALKER:
				_stalk(sim)
			BossVisitData.Form.MASKS:
				_stare(sim)
			BossVisitData.Form.HANDS:
				_grope(sim)
	for guest: Guest in _guests:
		_move(guest, sim)
	if _over and _guests.all(func(guest: Guest) -> bool: return guest.state == State.GONE):
		_guests.clear()
	_tell_marks()
	guests_moved.emit(_guests)
	if _running and not _over:
		_tell_progress()
		_keep_in_sight()


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


## Da ZonesEvents: comincia.
func on_visit_began(visit: BossVisitData) -> void:
	_visit = visit
	_guests.clear()
	_running = true
	_over = false
	_clock = 0.0
	_count = 0
	_step = 0
	_touching = -1.0
	camera_widened.emit(visit.camera)
	# Una mano fa il suo rumore quando esce.
	if visit.form != BossVisitData.Form.HANDS:
		sound_wanted.emit(visit.appear_sound)
	match visit.form:
		BossVisitData.Form.STALKER:
			_guests.append(Guest.new())
			_guests[0].state = State.OUT
			_stand(_highest_side(), visit.steps[0])
		BossVisitData.Form.MASKS:
			_raise_masks()
		BossVisitData.Form.HANDS:
			for n: int in visit.hands:
				_guests.append(Guest.new())
				_guests[n].left = visit.apart * n
	# Lui sta un po' di lato, non proprio davanti.
	camera_led.emit(visit.tilt, _tamer.direction_to(_guests[0].at).rotated(deg_to_rad(-visit.sides[0])) if visit.form == BossVisitData.Form.STALKER else Vector2.ZERO)
	_tell_progress()
	guests_moved.emit(_guests)


## Da ZonesEvents: il tempo è finito; o si va nella tana, o la partita è finita (at_once): allora sparisce
## tutto e chi era tenuto è libero.
func on_visit_over(at_once: bool) -> void:
	if _running and not at_once:
		_leave()
	_running = false
	if not at_once:
		return
	for monster: int in _kept.keys():
		_release(monster)
	if _visit == null:
		return
	_over = true
	_blink = INF
	_guests.clear()
	_tell_marks()
	darkened.emit(0.0)
	_free_camera()
	guests_moved.emit(_guests)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Dal Tempo: Focus, raffica o un'altra scena. Lui intanto non cambia posto.
func on_scene_changed(active: bool) -> void:
	_scene = active


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_turn_changed(turn_degrees: float) -> void:
	_ahead = CameraConfig.turn_ground(Vector2.UP, turn_degrees)


func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monsters = positions


## Chi va in riserva è libero.
func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_team = field
	for monster: int in _kept.keys():
		if not field.has(monster):
			_release(monster)


func on_burrow_changed(monster: int, underground: bool, _position: Vector2) -> void:
	if underground:
		_under[monster] = true
	else:
		_under.erase(monster)


func on_monster_knocked_out(monster: int) -> void:
	_down[monster] = true
	if _kept.has(monster):
		_release(monster)


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_down.erase(monster)


func on_techniques_changed(techniques: Array[TechniqueData], _owners: Array[MonsterData], _slots: PackedInt32Array) -> void:
	_techniques = techniques


## Mentre si mira: la mossa così com'è lo prende?
func on_aim_moved(slot: int, a: Vector2, b: Vector2) -> void:
	var technique: TechniqueData = _techniques[slot] if slot >= 0 and slot < _techniques.size() else null
	var guest: Guest = _touched(technique, a, a, b) if technique != null and _is_open() else null
	aim_told.emit(guest.at if guest != null else Vector2.ZERO, _aim_line(guest))


## Da collegare al segnale shot_landed del Tempo: il colpo di una mossa, una volta sola per lancio.
func on_shot_landed(_slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	if not _is_open():
		return
	var guest: Guest = _touched(technique, origin, a, b)
	if guest == null:
		return
	guest.struck = 0.0
	match _visit.form:
		BossVisitData.Form.STALKER:
			_count += 1
			sound_wanted.emit(_visit.hit_sound)
			if _count >= _visit.needs:
				struck_told.emit(guest.at, "%d su %d" % [_count, _visit.needs])
				_end(true)
				return
			focus_granted.emit(_visit.focus_back)
			struck_told.emit(guest.at, "%d su %d, Focus +%d" % [_count, _visit.needs, roundi(_visit.focus_back)])
		BossVisitData.Form.MASKS:
			if guest.is_late:
				_count = 1
				guest.broken = true
				sound_wanted.emit(_visit.hit_sound)
				struck_told.emit(guest.at, "È lei!")
				_end(true)
			else:
				_scream(guest)
		BossVisitData.Form.HANDS:
			guest.hits += 1
			focus_granted.emit(_visit.focus_back)
			sound_wanted.emit(_visit.hit_sound)
			if guest.hits < _visit.hits:
				struck_told.emit(guest.at, "Ancora una! Focus +%d" % roundi(_visit.focus_back))
				return
			struck_told.emit(guest.at, "Spezzata! Focus +%d" % roundi(_visit.focus_back))
			guest.broken = true
			_sink(guest)
			_count += 1
			if _count >= _visit.needs:
				_end(true)


## Per le prove e la partita automatica.
func guests() -> Array[Guest]:
	return _guests


func is_running() -> bool:
	return _running and not _over


func kept() -> Dictionary[int, float]:
	return _kept


## Quale conviene colpire adesso (null = nessuna): per la partita automatica.
func best_target() -> Guest:
	if not _is_open():
		return null
	var best: Guest = null
	for guest: Guest in _guests:
		if guest.state != State.OUT or (_visit.form == BossVisitData.Form.MASKS and not guest.is_late):
			continue
		if best == null or _tamer.distance_to(guest.at) < _tamer.distance_to(best.at):
			best = guest
	return best


# --- Chi si avvicina al buio --------------------------------------------------------------

func _stalk(sim: float) -> void:
	if _touching >= 0.0:
		_touching -= sim
		if _touching < 0.0:
			_end(false)
		return
	# Nel Focus e nella raffica resta dov'è: chi lo sta mirando non lo perde.
	if _clock >= _visit.every * (_step + 1) and _blink == INF and not _scene:
		_start_blink()


# La luna si spegne un attimo: col tempo vero, se no nel Focus durerebbe un'eternità.
func _start_blink() -> void:
	_blink = 0.0
	_blinked = false
	sound_wanted.emit(_visit.act_sound)


func _advance_blink(delta: float) -> void:
	if _blink == INF:
		return
	_blink += delta
	var shut: Vector3 = _visit.blink
	if _blink >= shut.x and not _blinked:
		_blinked = true
		_in_the_dark()
	var dark: float = clampf(_blink / maxf(shut.x, 0.001), 0.0, 1.0) * (1.0 - clampf((_blink - shut.x - shut.y) / maxf(shut.z, 0.001), 0.0, 1.0))
	if _blink >= shut.x + shut.y + shut.z:
		_blink = INF
		dark = 0.0
	darkened.emit(dark)


# Nessuno vede: adesso cambia posto, o se ne va.
func _in_the_dark() -> void:
	if _over or not _running:
		for guest: Guest in _guests:
			guest.state = State.GONE
		return
	_step += 1
	if _step < _visit.steps.size():
		var him: Guest = _guests[0]
		# Chi gli è andato incontro se lo trova ancora più vicino.
		_stand(_ahead.angle() + deg_to_rad(_visit.sides[_step]), minf(_visit.steps[_step], maxf(_tamer.distance_to(him.at) * 0.7, _visit.steps[-1] * 0.6)))
		return
	_arrive()


func _stand(side: float, far: float) -> void:
	var him: Guest = _guests[0]
	him.at = _open_spot(side, far)
	him.way = him.at.direction_to(_tamer)
	him.pose = StringName(_visit.poses[mini(_step, _visit.poses.size() - 1)])
	him.moves += 1


# È arrivato: posa la mano su un mostro. Se ne resterebbe senza nessuno, guarda e basta.
func _arrive() -> void:
	var him: Guest = _guests[0]
	var free: PackedInt32Array = _standing()
	_touching = _visit.touch_seconds
	if free.size() < 2:
		_stand(_ahead.angle() + deg_to_rad(_visit.sides[-1]), _visit.steps[-1] * 0.6)
		return
	var who: int = free[0]
	for monster: int in free:
		if _monsters[monster].distance_to(him.at) < _monsters[who].distance_to(him.at):
			who = monster
	var at: Vector2 = _monsters[who]
	him.way = (at - him.at).normalized() if at != him.at else Vector2.DOWN
	him.at = at
	him.holds = who
	him.moves += 1
	_seize(who, at, 0.0, _visit.keeps_seconds + _visit.touch_seconds)


# Da che parte, attorno al domatore, il terreno è più alto e lo si vede.
func _highest_side() -> float:
	var best: float = 0.0
	var most: float = -INF
	var from: float = _rng.randf() * TAU
	for n: int in SIDES:
		var side: float = from + TAU * n / SIDES
		var spot: Vector2 = _tamer + Vector2.from_angle(side) * _visit.steps[0]
		if not _is_clear(spot):
			continue
		var worth: float = TerrainData.height(terrain, spot)
		# Un dosso in mezzo lo nasconderebbe.
		for k: int in range(1, 5):
			worth -= maxf(TerrainData.height(terrain, _tamer.lerp(spot, k / 5.0)) - TerrainData.height(terrain, spot) - 1.0, 0.0) * 2.0
		if worth > most:
			most = worth
			best = side
	return best


func _open_spot(side: float, far: float) -> Vector2:
	for turn: float in TURNS:
		var spot: Vector2 = _tamer + Vector2.from_angle(side + deg_to_rad(turn)) * far
		if _is_clear(spot):
			return spot
	return _tamer + Vector2.from_angle(side) * far


func _is_clear(spot: Vector2) -> bool:
	if map_shape != null and not map_shape.is_free(spot, false):
		return false
	for place: StrongholdData in config.places:
		if place.depth(spot) < PLACE_CLEAR:
			return false
	return config.roam_area().has_point(spot) and spot.distance_to(config.lair) > config.lair_radius + PLACE_CLEAR


# --- Le maschere ---------------------------------------------------------------------------

func _raise_masks() -> void:
	_guests.clear()
	var from: float = _rng.randf() * TAU
	var late: int = _rng.randi() % _visit.count
	for n: int in _visit.count:
		var mask: Guest = Guest.new()
		mask.at = _tamer + Vector2.from_angle(from + TAU * n / _visit.count) * _visit.ring
		mask.way = mask.at.direction_to(_tamer)
		mask.way_to = mask.way
		mask.is_late = n == late
		mask.state = State.RISING
		mask.left = RISE_SECONDS
		mask.up = 0.0
		_guests.append(mask)
	_turned_at = _tamer
	_turn_wait = _visit.turn_every


# Si girano tutte insieme, di scatto, quando il domatore si è spostato. Una dopo.
func _stare(sim: float) -> void:
	if _clock >= _visit.seconds:
		_end(false)
		return
	_turn_wait -= sim
	if _guests.all(func(mask: Guest) -> bool: return mask.state == State.GONE):
		_raise_masks()
		return
	if not _is_open() or _turn_wait > 0.0 or _tamer.distance_to(_turned_at) < _visit.turn_step:
		return
	_turned_at = _tamer
	_turn_wait = _visit.turn_every
	sound_wanted.emit(_visit.act_sound)
	for mask: Guest in _guests:
		mask.turns_in = _visit.late if mask.is_late else 0.0


func _turn_mask(mask: Guest, sim: float) -> void:
	if mask.turns_in != INF:
		mask.turns_in -= sim
		if mask.turns_in <= 0.0:
			mask.turns_in = INF
			mask.turned = 0.0
			mask.way_from = mask.way
			mask.way_to = mask.at.direction_to(_tamer) if mask.at != _tamer else mask.way
			mask.roll_from = mask.roll
			mask.roll_to = _visit.lean * (-1.0 if mask.roll > 0.0 else 1.0)
	if mask.turned != INF:
		mask.turned += sim
		var share: float = smoothstep(0.0, 1.0, mask.turned / _visit.turn_seconds)
		mask.way = Vector2.from_angle(lerp_angle(mask.way_from.angle(), mask.way_to.angle(), share))
		mask.roll = lerpf(mask.roll_from, mask.roll_to, share)


# Non era lei: urlano, arrivano in tanti, e rispuntano attorno al domatore.
func _scream(mask: Guest) -> void:
	sound_wanted.emit(_visit.wrong_sound)
	shaken.emit(config.giant_shake.x)
	struck_told.emit(mask.at, "Non era lei!")
	told.emit("Urlano!", "Arrivano in %d. Guarda quale si gira in ritardo" % _visit.crowd, BAD_COLOR)
	crowd_called.emit(_tamer, _visit.crowd, _visit.crowd_from)
	for one: Guest in _guests:
		_sink(one, _visit.sunk_seconds)


# --- Le mani -------------------------------------------------------------------------------

func _grope(sim: float) -> void:
	for hand: Guest in _guests:
		if hand.state == State.HIDDEN:
			hand.left -= sim
			if hand.left <= 0.0:
				hand.state = State.WARNING
				hand.left = _visit.warning
				hand.at = _hand_spot(_guests.find(hand))
				sound_wanted.emit(_visit.act_sound)
	if _guests.all(func(hand: Guest) -> bool: return hand.state == State.GONE):
		_end(false)


# La prima cerca il domatore, le altre i suoi mostri.
func _hand_spot(n: int) -> Vector2:
	var free: PackedInt32Array = _standing()
	var spot: Vector2 = _tamer if n == 0 or free.is_empty() else _monsters[free[_rng.randi() % free.size()]]
	return map_shape.nearest_free(spot, false) if map_shape != null else spot


func _burst(hand: Guest) -> void:
	hand.state = State.RISING
	hand.left = HAND_RISE
	hand.way = Vector2.DOWN
	_pass += 1
	area_struck.emit(hand.at, hand.at, _visit.radius, HAND_CRUSH, Vector2.ZERO, HAND_LIFT, _pass)
	sound_wanted.emit(_visit.appear_sound)
	shaken.emit(config.giant_shake.x)
	var free: PackedInt32Array = _standing()
	var who: int = -1
	for monster: int in free:
		if _monsters[monster].distance_to(hand.at) <= _visit.radius and (who < 0 or _monsters[monster].distance_to(hand.at) < _monsters[who].distance_to(hand.at)):
			who = monster
	# Ne resta sempre libero almeno uno.
	if who >= 0 and free.size() >= 2:
		hand.holds = who
		_seize(who, hand.at, _visit.lift, INF)
	if _tamer.distance_to(hand.at) <= _visit.radius:
		tamer_shoved.emit((_tamer - hand.at).normalized() * _visit.shove if _tamer != hand.at else Vector2.DOWN * _visit.shove)
		tamer_struck.emit(_visit.damage)


# --- Comune ----------------------------------------------------------------------------------

func _move(guest: Guest, sim: float) -> void:
	guest.struck += sim
	if _visit.form == BossVisitData.Form.MASKS:
		_turn_mask(guest, sim)
	guest.closed = move_toward(guest.closed, 1.0 if guest.holds >= 0 or guest.broken else 0.0, sim / 0.15)
	if guest.state in [State.HIDDEN, State.GONE] or (_visit.form == BossVisitData.Form.STALKER and guest.state == State.OUT):
		return
	guest.left -= sim
	match guest.state:
		State.WARNING:
			guest.up = 0.0
			if guest.left <= 0.0:
				_burst(guest)
		State.RISING:
			var rises: float = HAND_RISE if _visit.form == BossVisitData.Form.HANDS else RISE_SECONDS
			guest.up = clampf(1.0 - guest.left / rises, 0.0, 1.0)
			if guest.left <= 0.0:
				guest.state = State.OUT
				guest.left = _visit.out_seconds if _visit.form == BossVisitData.Form.HANDS else INF
		State.OUT:
			guest.up = 1.0
			if guest.left <= 0.0:
				_sink(guest)
		State.SINKING:
			guest.up = maxf(guest.up - sim / SINK_SECONDS, 0.0)
			if guest.left <= 0.0:
				guest.up = 0.0
				guest.state = State.GONE


func _sink(guest: Guest, seconds: float = SINK_SECONDS) -> void:
	if guest.state in [State.SINKING, State.GONE]:
		return
	if guest.holds >= 0 and _kept.get(guest.holds, 0.0) == INF:
		_release(guest.holds)
	guest.holds = -1
	# Una mano che non è ancora uscita non esce più.
	if guest.state in [State.HIDDEN, State.WARNING]:
		guest.state = State.GONE
		return
	guest.state = State.SINKING
	guest.left = seconds


# Riuscito o no, da qui non conta più niente: resta solo da andarsene.
func _end(won: bool) -> void:
	_leave()
	_running = false
	visit_ended.emit(won)


func _leave() -> void:
	_over = true
	_free_camera()
	sound_wanted.emit(_visit.leave_sound)
	if _visit.form == BossVisitData.Form.STALKER:
		_start_blink()
		return
	for guest: Guest in _guests:
		_sink(guest)


func _free_camera() -> void:
	camera_widened.emit(1.0)
	camera_led.emit(0.0, Vector2.ZERO)
	camera_kept.emit(Vector2.INF, 0.0, 0.0)
	_kept_at = Vector2.INF
	aim_told.emit(Vector2.ZERO, "")


func _keep_in_sight() -> void:
	var at: Vector2 = Vector2.INF
	if _visit.form != BossVisitData.Form.MASKS:
		for guest: Guest in _guests:
			if guest.state == State.OUT and _tamer.distance_to(guest.at) < KEEP_NEAR and (at == Vector2.INF or _tamer.distance_to(guest.at) < _tamer.distance_to(at)):
				at = guest.at
	if at != _kept_at:
		_kept_at = at
		camera_kept.emit(at, 0.0, 0.0)


# Si può colpire qualcosa adesso?
func _is_open() -> bool:
	if not _running or _over or (_blink != INF and _blink < _visit.blink.x + _visit.blink.y):
		return false
	return _touching < 0.0 and _guests.any(func(guest: Guest) -> bool: return guest.state == State.OUT)


# Chi prende questa mossa: se sono due, la più vicina al suo centro.
func _touched(technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> Guest:
	var best: Guest = null
	var least: float = INF
	for guest: Guest in _guests:
		if guest.state != State.OUT or not ZonesGiant.reaches(technique, origin, a, b, guest.at, _visit.width):
			continue
		var far: float = guest.at.distance_to(a)
		if technique.shape in [TechniqueData.Shape.LINE, TechniqueData.Shape.CONE]:
			far = guest.at.distance_to(Geometry2D.get_closest_point_to_segment(guest.at, a, b))
		if far < least:
			least = far
			best = guest
	return best


func _aim_line(guest: Guest) -> String:
	if guest == null:
		return ""
	match _visit.form:
		BossVisitData.Form.STALKER:
			return "Lo prende: %d su %d" % [_count + 1, _visit.needs]
		BossVisitData.Form.MASKS:
			return "Prende questa: se non è lei, urlano"
	return "Prende la mano: %s" % ("la spezza" if guest.hits + 1 >= _visit.hits else "ne serve un'altra")


# Chi è in campo, in piedi, fuori da terra e libero.
func _standing() -> PackedInt32Array:
	var free: PackedInt32Array = PackedInt32Array()
	for monster: int in _monsters.size():
		if not ReserveSystem.is_out(_team, monster) and not _down.has(monster) and not _under.has(monster) and not _kept.has(monster):
			free.append(monster)
	return free


func _seize(monster: int, at: Vector2, lift: float, seconds: float) -> void:
	_kept[monster] = seconds
	monster_seized.emit(monster, at, lift)


func _release(monster: int) -> void:
	_kept.erase(monster)
	for guest: Guest in _guests:
		if guest.holds == monster:
			guest.holds = -1
	monster_seized.emit(monster, Vector2.INF, 0.0)


func _free_kept(sim: float) -> void:
	for monster: int in _kept.keys():
		_kept[monster] -= sim
		if _kept[monster] <= 0.0:
			_release(monster)


func _tell_progress() -> void:
	var at: Vector2 = _tamer
	var left: float = _visit.seconds - _clock
	match _visit.form:
		BossVisitData.Form.STALKER:
			at = _guests[0].at
			left = maxf(_visit.arrives_after() - _clock, 0.0)
		BossVisitData.Form.HANDS:
			left = maxf(_visit.apart * (_visit.hands - 1) + _visit.warning + _visit.out_seconds - _clock, 0.0)
			for hand: Guest in _guests:
				if hand.state in [State.WARNING, State.RISING, State.OUT]:
					at = hand.at
	var seen: bool = _guests.any(func(guest: Guest) -> bool: return guest.state in [State.RISING, State.OUT])
	progressed.emit(_count, 1 if _visit.form == BossVisitData.Form.MASKS else _visit.needs, at, left, seen)


# I cerchi da cui escono le mani.
func _tell_marks() -> void:
	var marks: Array[ZonesTricks.Mark] = []
	for guest: Guest in _guests:
		if guest.state == State.WARNING:
			var mark: ZonesTricks.Mark = ZonesTricks.Mark.new()
			mark.a = guest.at
			mark.b = guest.at
			mark.size = _visit.radius
			mark.harms = true
			mark.is_boss = true
			mark.share = 1.0 - guest.left / _visit.warning
			marks.append(mark)
	if not marks.is_empty() or _drew:
		marks_changed.emit(marks)
	_drew = not marks.is_empty()
