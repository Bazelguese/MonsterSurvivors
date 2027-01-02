class_name ZonesTricks
extends Node
## Le cose speciali degli otto luoghi della brughiera (docs/PIANO_LUOGHI.md, pezzo C2):
## i loro orologi, i segni a terra, chi viene colpito. Vanno in tutti e otto i luoghi; in
## una roccaforte libera colpiscono solo i nemici. I numeri sono in ZonesTrickData. Chi
## sposta e ferisce i nemici è ZonesHorde, chi fa arrivare rinforzi è ZonesWar, chi
## disegna è ZonesTrickView.

## I segni a terra di adesso (Mark), a ogni fotogramma finché ce n'è.
signal marks_changed(marks: Array)
## Per l'orda: chi sta entro radius dal segmento prende il colpo. way è il verso in cui
## spinge, lift quanto fa volare; un élite prende un colpo solo per ogni pass_id.
signal area_struck(from: Vector2, to: Vector2, radius: float, damage: float, way: Vector2, lift: float, pass_id: int)
signal tamer_struck(damage: float)
signal tamer_shoved(way: Vector2)
## Per ZonesWar: un colpo in un luogo che non è nemico: le colonne lontane pagano.
signal place_passed(place: StrongholdData, toll: int)
## Il colpo da vedere, nella forma di AttackEffects, e il suo suono.
signal strike_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet)
signal sound_wanted(sound: SoundData)
## Quanto è carico un luogo (0-1), per accendere i rami della Quercia.
signal charge_changed(place: StrongholdData, share: float)
## Una pozza: sotto zero bolle (-1 = sta per eruttare), 1 = fango, 2 = asciutta.
signal pool_changed(at: Vector2, state: float)
## Una tecnica è ripartita dalla pietra di fronte: la stessa area, da un altro punto.
signal echo_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo)
signal echo_shown(from: Vector2, to: Vector2, color: Color)
signal blade_turned(angle: float)
## La campana: si può suonare adesso (INF = no), è suonata, chi chiama.
signal bell_prompt_changed(at: Vector2)
signal bell_rung
signal crowd_called(index: int)
signal column_called(at: Vector2)
## Il fango: le pozze ancora bagnate attorno al domatore (x, z, raggio), quanto va veloce
## chi ci sta dentro; e i punti da cui l'orda di un luogo può ancora uscire.
signal mud_changed(pools: PackedVector3Array, pace: float)
signal tamer_slowed(pace: float)
signal gates_changed(index: int, gates: PackedVector2Array)
signal told(what: String, more: String, color: Color)

@export var config: ZonesConfig
## Il fulmine della brughiera sveglia si vede e si sente come quello della Quercia.
@export var bolt_sheet: VfxSheet
@export var bolt_sound: SoundData

enum Shape { CIRCLE, STRIP, SECTOR, SHADOW }

## Da quanto vicino al bordo un luogo si vede e si sente.
const NEAR: float = 45.0
const SOUND_NEAR: float = 6.0
const TAMER_RADIUS: float = 0.4
## La lancetta: da dove comincia, di quanti gradi si segna prima, e per quanti secondi
## non colpisce di nuovo il domatore.
const BLADE_FROM: float = 1.5
const BLADE_AGAIN: float = 1.0
## L'ombra parte e finisce così fuori dal luogo, e passa al massimo così lontana dal domatore.
const SHADOW_BEYOND: float = 9.0
const SHADOW_ASIDE: float = 7.0
## Quanto dista al massimo un'area da una pietra per toccarla, e per quanto la stessa
## tecnica non riparte un'altra volta.
const STONE_RADIUS: float = 0.8
const ECHO_AGAIN: float = 0.7
## Il fulmine della brughiera sveglia: quanto si segna prima, quanto è grande, fra quanti nemici si sceglie dove
## ce n'è di più.
const BOLT_WARNING: float = 2.0
const BOLT_SHEET: float = 4.2
const BOLT_TRIES: int = 10
const BOLT_COLOR: Color = Color(0.98, 0.85, 0.2)


## Un segno a terra. CIRCLE: centro a, raggio size. STRIP: da a a b, mezza larghezza size.
## SECTOR: punta a, verso b, larga size gradi. SHADOW: in a, vola verso b, mezza apertura size.
class Mark:
	var shape: Shape = Shape.CIRCLE
	var a: Vector2 = Vector2.ZERO
	var b: Vector2 = Vector2.ZERO
	var size: float = 1.0
	## SECTOR: vuoto fin qui dalla punta; e da che parte si riempie (±1, 0 = non si riempie).
	var hole: float = 0.0
	var sweep: float = 0.0
	var share: float = 0.0
	var harms: bool = false
	## Un colpo del gigante, o la sua mano piantata: ha un aspetto suo.
	var is_boss: bool = false
	## Un aspetto tutto suo invece di quello del gigante (null = quello).
	var look: MarkLook
	## Da dove ripartirebbe la tecnica che si sta mirando: ha il colore del suo elemento.
	var is_echo: bool = false
	var color: Color = Color.WHITE


## Un luogo e a che punto è.
class Site:
	var place: StrongholdData
	var trick: ZonesTrickData
	var index: int = -1  # il numero della roccaforte (-1 = luogo senza esercito)
	var freed: bool = false
	var is_near: bool = false
	var left: float = 0.0
	var turn: int = 0
	var angle: float = 0.0
	var from: Vector2 = Vector2.INF
	var to: Vector2 = Vector2.INF
	var flown: float = -1.0
	var hit: bool = false
	var again: float = 0.0
	var kills: PackedInt32Array = PackedInt32Array()
	var dry: PackedByteArray = PackedByteArray()
	var entered: bool = false
	## La brughiera sveglia, dove non c'è un colpo: fra quanto cade il fulmine, e dove (INF = non si sa ancora).
	var bolt_left: float = 0.0
	var bolt_at: Vector2 = Vector2.INF

	func spot(k: int) -> Vector2:
		return place.center + trick.spots[k]

	func hostile() -> bool:
		return index >= 0 and not freed


var _sites: Array[Site] = []
var _started: bool = false
var _sim_speed: float = 1.0
var _clock: float = 0.0
var _tamer: Vector2 = Vector2.ZERO
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _pass: int = 0
var _drew: bool = false
var _pace: float = 1.0
var _bell: Site
var _prompt: bool = false
var _pact_near: bool = false
var _choosing: bool = false
var _scene: bool = false
var _aim: Mark
# I segni del gigante nella tana, che si disegnano insieme ai nostri.
var _guests: Array = []
# I fulmini del temporale, anche.
var _bolts: Array = []
var _echoed: Dictionary[TechniqueData, float] = {}
# La brughiera è sveglia; è dalla parte del domatore per sempre; i nemici attorno a lui (i puntini del radar).
var _awake: bool = false
var _tamed: bool = false
var _crowd: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	_rng.randomize()


func _process(delta: float) -> void:
	if not _started:
		return
	var sim_delta: float = delta * _sim_speed
	_clock += sim_delta
	var marks: Array[Mark] = []
	for site: Site in _sites:
		var depth: float = site.place.depth(_tamer)
		var was_near: bool = site.is_near
		site.is_near = depth < NEAR
		if depth <= 0.0 and not site.entered and not site.hostile():
			told.emit(site.place.display_name, site.trick.hint, site.trick.color)
		site.entered = depth <= 0.0
		match site.trick.kind:
			ZonesTrickData.Kind.STRIKE:
				_step_strike(site, sim_delta, marks)
			ZonesTrickData.Kind.SWOOP:
				_step_shadow(site, sim_delta, marks)
			ZonesTrickData.Kind.BLADE:
				_step_blade(site, sim_delta, marks)
			ZonesTrickData.Kind.BELL:
				site.left = maxf(site.left - sim_delta, 0.0)
			ZonesTrickData.Kind.MUD:
				if site.is_near != was_near:
					_tell_mud(site)
		if _awake and not _has_blow(site.trick.kind):
			_step_bolt(site, sim_delta, marks)
	_check_bell()
	_check_mud()
	if _aim != null:
		marks.append(_aim)
	for guest: Mark in _guests + _bolts:
		marks.append(guest)
	if not marks.is_empty() or _drew:
		marks_changed.emit(marks)
	_drew = not marks.is_empty()


func _unhandled_input(event: InputEvent) -> void:
	if _prompt and event.is_action_pressed(&"pact"):
		get_viewport().set_input_as_handled()
		_ring()


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	for k: int in config.strongholds.size():
		_add(config.strongholds[k], k)
	for place: StrongholdData in config.quiet_places():
		_add(place, -1)


func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	_started = true


func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_started = false


func on_boss_requested(_elapsed: float) -> void:
	_started = false


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_stronghold_freed(index: int) -> void:
	for site: Site in _sites:
		if site.index == index:
			site.freed = true


func on_stronghold_retaken(index: int, _size: int) -> void:
	for site: Site in _sites:
		if site.index == index:
			site.freed = false


func on_pact_prompt_changed(elite_id: int) -> void:
	_pact_near = elite_id >= 0


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_scene_changed(active: bool) -> void:
	_scene = active


## Dall'orda: chi cade vicino a una pozza di fango la prosciuga.
func on_enemies_defeated_by(_sources: PackedInt32Array, _techniques: Array[TechniqueData], _kinds: Array[EnemyData], _corrupted: PackedByteArray, _causes: PackedByteArray, positions: PackedVector2Array) -> void:
	for site: Site in _sites:
		if site.trick.kind != ZonesTrickData.Kind.MUD or not site.hostile() or not site.is_near:
			continue
		for at: Vector2 in positions:
			for k: int in site.kills.size():
				if site.dry[k] == 0 and at.distance_to(site.spot(k)) <= site.trick.kill_reach:
					site.kills[k] += 1
		for k: int in site.kills.size():
			if site.dry[k] == 0 and site.kills[k] >= site.trick.kills_to_dry and _open_gates(site).size() > 1:
				_dry(site, k)


## Dal combattimento: il colpo di lancio di una tecnica (gli scatti a terra non ripartono).
func on_area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if attack.technique == null or not attack.can_react or attack.single_target or _echoed.get(attack.technique, -INF) > _clock - ECHO_AGAIN:
		return
	var echo: Array = _echo_of(shape, a, b, size)
	if echo.is_empty():
		return
	_echoed[attack.technique] = _clock
	var again: AttackInfo = attack.with_damage(attack.damage * echo[2])
	var color: Color = attack.attack_type.color if attack.attack_type != null else Color.WHITE
	echo_shown.emit(echo[3], echo[4], color)
	strike_shown.emit(shape, echo[0], echo[1], size, color, attack.technique.vfx, attack.technique.vfx_sheet)
	echo_requested.emit(shape, echo[0], echo[1], size, again)


## Dalla mira: se l'area tocca una pietra si vede già da dove riparte.
func on_aim_area_changed(active: bool, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, type: TypeData) -> void:
	_aim = null
	var echo: Array = _echo_of(shape, a, b, size) if active else []
	if echo.is_empty():
		return
	_aim = Mark.new()
	_aim.shape = Shape.CIRCLE if shape == TechniqueData.Shape.CIRCLE else (Shape.STRIP if shape == TechniqueData.Shape.LINE else Shape.SECTOR)
	_aim.a = echo[0]
	_aim.b = echo[1]
	_aim.size = size * 0.5 if shape == TechniqueData.Shape.LINE else size
	_aim.share = 1.0
	_aim.is_echo = true
	_aim.color = type.color if type != null else Color.WHITE


## Da ZonesGiant.
func on_giant_marks_changed(marks: Array) -> void:
	_guests = marks


## Da ZonesGiant: è sbucato qui in mezzo; le cose speciali dei luoghi si fermano.
func on_giant_surfaced(_center: Vector2) -> void:
	_sites.clear()
	_aim = null
	mud_changed.emit(PackedVector3Array(), 1.0)


## Da ZonesEvents: la brughiera si sveglia, o si riaddormenta; e se è dalla parte del domatore fino alla fine.
func on_moor_awake_changed(active: bool) -> void:
	_awake = active
	for site: Site in _sites:
		site.bolt_left = _rng.randf_range(BOLT_WARNING, config.awake_bolt.x)
		site.bolt_at = Vector2.INF
		if active and _has_blow(site.trick.kind):
			site.left = minf(site.left, site.trick.every / config.awake_often)


func on_moor_tamed() -> void:
	_tamed = true


func on_radar_changed(_center: Vector2, positions: PackedVector2Array) -> void:
	_crowd = positions


## Da ZonesStorm.
func on_storm_marks_changed(marks: Array) -> void:
	_bolts = marks


## Per le prove e la partita automatica.
func site_of(landmark: StrongholdData.Landmark) -> Site:
	for site: Site in _sites:
		if site.place.landmark == landmark:
			return site
	return null


func can_ring() -> bool:
	return _prompt


# --- I luoghi ---------------------------------------------------------------------------

func _add(place: StrongholdData, index: int) -> void:
	var site: Site = Site.new()
	site.place = place
	site.trick = place.trick
	site.index = index
	site.left = site.trick.every
	if site.trick.kind == ZonesTrickData.Kind.BELL:
		site.left = 0.0
		_bell = site
	if site.trick.kind == ZonesTrickData.Kind.MUD:
		site.kills.resize(place.gates.size())
		site.dry.resize(place.gates.size())
	_sites.append(site)


func _mark(site: Site, shape: Shape, a: Vector2, b: Vector2, size: float, share: float) -> Mark:
	var mark: Mark = Mark.new()
	mark.shape = shape
	mark.a = a
	mark.b = b
	mark.size = size
	mark.share = share
	mark.harms = not _is_mild(site)
	return mark


func _sound(site: Site, sound: SoundData) -> void:
	if sound != null and site.place.depth(_tamer) < SOUND_NEAR:
		sound_wanted.emit(sound)


# Non tocca il domatore: il luogo è libero, o la brughiera è con lui.
func _is_mild(site: Site) -> bool:
	return site.freed or _awake or _tamed


# Quanto fa ai nemici: sveglia, di più.
func _harm(trick: ZonesTrickData) -> float:
	return trick.enemy_damage * (config.awake_harm if _awake else 1.0)


func _every(trick: ZonesTrickData) -> float:
	return trick.every / (config.awake_often if _awake and not _is_quick(trick) else 1.0)


# La Fonte è già svelta: sveglia, fa eruttare due pozze insieme, così l'avviso resta lungo uguale.
func _is_quick(trick: ZonesTrickData) -> bool:
	return trick.every / config.awake_often < trick.warning + 1.0


static func _has_blow(kind: ZonesTrickData.Kind) -> bool:
	return kind in [ZonesTrickData.Kind.STRIKE, ZonesTrickData.Kind.SWOOP, ZonesTrickData.Kind.BLADE]


# Sveglia, dove il luogo non ha un colpo suo: un fulmine ogni pochi secondi dove i nemici sono di più.
func _step_bolt(site: Site, sim_delta: float, marks: Array[Mark]) -> void:
	if not site.is_near:
		return
	site.bolt_left -= sim_delta
	if site.bolt_at == Vector2.INF:
		if site.bolt_left > BOLT_WARNING:
			return
		site.bolt_at = _thickest(site)
		if site.bolt_at == Vector2.INF:
			site.bolt_left = BOLT_WARNING + 0.5  # nessuno: si riprova fra poco
			return
	marks.append(_mark(site, Shape.CIRCLE, site.bolt_at, site.bolt_at, config.awake_bolt.y, clampf(1.0 - site.bolt_left / BOLT_WARNING, 0.0, 1.0)))
	if site.bolt_left > 0.0:
		return
	_pass += 1
	area_struck.emit(site.bolt_at, site.bolt_at, config.awake_bolt.y, config.awake_bolt.z, Vector2.ZERO, 0.0, _pass)
	strike_shown.emit(TechniqueData.Shape.CIRCLE, site.bolt_at, site.bolt_at, BOLT_SHEET, BOLT_COLOR, TechniqueData.Vfx.AUTO, bolt_sheet)
	_sound(site, bolt_sound)
	site.bolt_at = Vector2.INF
	site.bolt_left = config.awake_bolt.x


# Fra alcuni nemici a caso dentro il luogo, quello con più vicini (INF = non ce n'è).
func _thickest(site: Site) -> Vector2:
	var best: Vector2 = Vector2.INF
	var most: int = 0
	for n: int in BOLT_TRIES if not _crowd.is_empty() else 0:
		var at: Vector2 = _crowd[_rng.randi() % _crowd.size()]
		if site.place.depth(at) > 0.0:
			continue
		var around: int = 0
		for other: Vector2 in _crowd:
			around += 1 if other.distance_squared_to(at) < config.awake_bolt.y * config.awake_bolt.y else 0
		if around > most:
			most = around
			best = at
	return best


# Colpisce i nemici e, se il luogo non è ancora tuo, il domatore. Vero se l'ha preso.
func _strike(site: Site, from: Vector2, to: Vector2, radius: float, way: Vector2) -> bool:
	var trick: ZonesTrickData = site.trick
	if site.is_near:
		area_struck.emit(from, to, radius, _harm(trick), way, trick.lift, _pass)
	var closest: Vector2 = Geometry2D.get_closest_point_to_segment(_tamer, from, to)
	if _is_mild(site) or closest.distance_to(_tamer) > radius + TAMER_RADIUS:
		return false
	tamer_struck.emit(trick.tamer_damage)
	if trick.shove > 0.0:
		tamer_shoved.emit((way if way != Vector2.ZERO else closest.direction_to(_tamer)) * trick.shove)
	return true


func _step_strike(site: Site, sim_delta: float, marks: Array[Mark]) -> void:
	var trick: ZonesTrickData = site.trick
	var before: float = site.left
	site.left -= sim_delta
	var at: Vector2 = site.spot(site.turn)
	var share: float = clampf(1.0 - site.left / trick.warning, 0.0, 1.0)
	if site.is_near and site.left < trick.warning:
		if before >= trick.warning:
			_sound(site, trick.warning_sound)
		marks.append(_mark(site, Shape.CIRCLE, at, at, trick.size_of(site.turn), share))
		charge_changed.emit(site.place, share)
		pool_changed.emit(at, -share)
	if _awake and _is_quick(trick) and trick.spots.size() > 1:
		_step_second(site, share, marks)
	if site.left > 0.0:
		return
	site.left += _every(trick)
	_pass += 1
	_strike(site, at, at, trick.size_of(site.turn), Vector2.ZERO)
	if site.is_near:
		charge_changed.emit(site.place, 0.0)
		pool_changed.emit(at, 0.0)
		strike_shown.emit(TechniqueData.Shape.CIRCLE, at, at, trick.sheet_size, trick.color, TechniqueData.Vfx.AUTO, trick.sheet)
		_sound(site, trick.strike_sound)
	if not site.hostile():
		place_passed.emit(site.place, trick.toll)
	site.turn = (site.turn + 1) % trick.spots.size()


# La Fonte sveglia: insieme a quella di turno erutta anche la prossima.
func _step_second(site: Site, share: float, marks: Array[Mark]) -> void:
	var trick: ZonesTrickData = site.trick
	var k: int = (site.turn + 1) % trick.spots.size()
	var at: Vector2 = site.spot(k)
	if not site.is_near:
		return
	if site.left < trick.warning:
		marks.append(_mark(site, Shape.CIRCLE, at, at, trick.size_of(k), share))
		pool_changed.emit(at, -share)
	if site.left <= 0.0:
		_pass += 1
		_strike(site, at, at, trick.size_of(k), Vector2.ZERO)
		pool_changed.emit(at, 0.0)
		strike_shown.emit(TechniqueData.Shape.CIRCLE, at, at, trick.sheet_size, trick.color, TechniqueData.Vfx.AUTO, trick.sheet)


# L'ombra della madre: prima la striscia dove passerà, poi passa.
func _step_shadow(site: Site, sim_delta: float, marks: Array[Mark]) -> void:
	var trick: ZonesTrickData = site.trick
	var half: float = trick.size_of(0)
	if site.flown < 0.0:
		site.left -= sim_delta
		if site.left < trick.warning and site.from == Vector2.INF:
			_choose_flight(site)
			_sound(site, trick.warning_sound)
		if site.is_near and site.left < trick.warning:
			marks.append(_mark(site, Shape.STRIP, site.from, site.to, half, clampf(1.0 - site.left / trick.warning, 0.0, 1.0)))
		if site.left <= 0.0:
			site.flown = 0.0
			site.hit = false
			_pass += 1
			_sound(site, trick.strike_sound)
			if not site.hostile():
				place_passed.emit(site.place, trick.toll)
		return
	var way: Vector2 = site.from.direction_to(site.to)
	var before: Vector2 = site.from + way * site.flown
	site.flown += trick.speed * sim_delta
	var now: Vector2 = site.from + way * site.flown
	if site.is_near:
		marks.append(_mark(site, Shape.STRIP, site.from, site.to, half, 0.0))
		marks.append(_mark(site, Shape.SHADOW, now, now + way, half, 1.0))
	if not site.hit:
		site.hit = _strike(site, before, now, half, way)
	elif site.is_near:
		area_struck.emit(before, now, half, _harm(trick), way, trick.lift, _pass)
	if site.flown >= site.from.distance_to(site.to):
		site.flown = -1.0
		site.from = Vector2.INF
		site.left = _every(trick)


# Da una parte a caso all'altra; se il domatore è dentro, gli passa vicino.
func _choose_flight(site: Site) -> void:
	var way: Vector2 = Vector2.from_angle(_rng.randf() * TAU)
	var middle: Vector2 = site.place.center
	if site.place.depth(_tamer) < 0.0:
		middle += way.orthogonal() * ((_tamer - middle).dot(way.orthogonal()) + _rng.randf_range(-SHADOW_ASIDE, SHADOW_ASIDE))
	site.from = middle - way * (site.place.radius + SHADOW_BEYOND)
	site.to = middle + way * (site.place.radius + SHADOW_BEYOND)


func _step_blade(site: Site, sim_delta: float, marks: Array[Mark]) -> void:
	var trick: ZonesTrickData = site.trick
	var before: float = site.angle
	var speed: float = trick.speed * (config.awake_often if _awake else 1.0)
	site.angle = fposmod(site.angle + deg_to_rad(speed) * sim_delta, TAU)
	site.again = maxf(site.again - sim_delta, 0.0)
	if site.angle < before:
		_pass += 1
		if not site.hostile():
			place_passed.emit(site.place, trick.toll)
	if not site.is_near:
		return
	blade_turned.emit(site.angle)
	var pivot: Vector2 = site.spot(0)
	var out: Vector2 = Vector2.from_angle(site.angle)
	var way: Vector2 = Vector2.from_angle(site.angle + PI * 0.5)
	var ahead: float = speed * trick.warning
	var length: float = trick.sizes[1]
	marks.append(_mark(site, Shape.SECTOR, pivot, pivot + Vector2.from_angle(site.angle + deg_to_rad(ahead * 0.5)) * length, ahead, 1.0))
	if site.again > 0.0:
		area_struck.emit(pivot + out * BLADE_FROM, pivot + out * length, trick.sizes[0], _harm(trick), way, trick.lift, _pass)
	elif _strike(site, pivot + out * BLADE_FROM, pivot + out * length, trick.sizes[0], way):
		site.again = BLADE_AGAIN


# --- La campana -------------------------------------------------------------------------

func _check_bell() -> void:
	var now: bool = _bell != null and _bell.left <= 0.0 and not _choosing and not _scene and not _pact_near \
			and _tamer.distance_to(_bell.spot(0)) <= _bell.trick.reach
	if now != _prompt:
		_prompt = now
		bell_prompt_changed.emit(_bell.spot(0) if now else Vector2.INF)


func _ring() -> void:
	_bell.left = _bell.trick.calm
	bell_rung.emit()
	sound_wanted.emit(_bell.trick.strike_sound)
	if _bell.hostile():
		crowd_called.emit(_bell.index)
	else:
		column_called.emit(_bell.place.center)


# --- Il fango ---------------------------------------------------------------------------

func _open_gates(site: Site) -> PackedVector2Array:
	var gates: PackedVector2Array = PackedVector2Array()
	for k: int in site.place.gates.size():
		if site.dry[k] == 0:
			gates.append(site.place.gates[k])
	return gates


# Le pozze ancora bagnate: prima quelle da cui esce l'orda, poi le altre.
func _wet(site: Site) -> PackedVector3Array:
	var pools: PackedVector3Array = PackedVector3Array()
	for k: int in site.trick.spots.size():
		if k >= site.dry.size() or site.dry[k] == 0:
			pools.append(Vector3(site.spot(k).x, site.spot(k).y, site.trick.size_of(k)))
	return pools


func _tell_mud(site: Site) -> void:
	mud_changed.emit(_wet(site) if site.is_near else PackedVector3Array(), site.trick.mud_pace)


func _dry(site: Site, k: int) -> void:
	site.dry[k] = 1
	pool_changed.emit(site.spot(k), 2.0)
	_sound(site, site.trick.strike_sound)
	gates_changed.emit(site.index, _open_gates(site))
	_tell_mud(site)
	var left: int = _open_gates(site).size()
	told.emit("Una pozza si è chiusa", "Ne restano %d" % left if left > 1 else "Escono tutti dall'ultima", site.trick.color)


func _check_mud() -> void:
	var pace: float = 1.0
	for site: Site in _sites:
		if site.trick.kind == ZonesTrickData.Kind.MUD and site.is_near:
			for pool: Vector3 in _wet(site):
				if _tamer.distance_to(Vector2(pool.x, pool.y)) < pool.z:
					pace = site.trick.mud_pace
	if pace != _pace:
		_pace = pace
		tamer_slowed.emit(pace)


# --- Il Cerchio di pietre ----------------------------------------------------------------

# La stessa area dalla pietra di fronte alla prima che tocca: [a, b, quanta parte del
# danno, la pietra toccata, quella di fronte]; vuoto se non ne tocca nessuna.
func _echo_of(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float) -> Array:
	for site: Site in _sites:
		if site.trick.kind != ZonesTrickData.Kind.ECHO or not site.is_near:
			continue
		var best: int = -1
		var best_far: float = INF
		for k: int in site.trick.spots.size():
			var stone: Vector2 = site.spot(k)
			if _touches(shape, a, b, size, stone) and a.distance_to(stone) < best_far:
				best_far = a.distance_to(stone)
				best = k
		if best < 0:
			return []
		var count: int = site.trick.spots.size()
		var other: Vector2 = site.spot((best + count / 2) % count)
		return [other, other + b - a, site.trick.echo_share, site.spot(best), other]
	return []


func _touches(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, stone: Vector2) -> bool:
	match shape:
		TechniqueData.Shape.CIRCLE:
			return a.distance_to(stone) <= size + STONE_RADIUS
		TechniqueData.Shape.LINE:
			return Geometry2D.get_closest_point_to_segment(stone, a, b).distance_to(stone) <= size * 0.5 + STONE_RADIUS
		TechniqueData.Shape.CONE:
			return a.distance_to(stone) <= a.distance_to(b) + STONE_RADIUS and absf((b - a).angle_to(stone - a)) <= deg_to_rad(size) * 0.5
	return false
