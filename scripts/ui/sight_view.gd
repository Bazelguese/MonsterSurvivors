class_name SightView
extends MultiMeshInstance3D
## I segni dell'undicesimo gruppo di mostri nuovi: la riva della marea della megattera e le sue bolle; il castello del
## granchio, a terra o in volo, le palline e la riga nella sabbia; i rimbalzi, lo schizzo e il tamburo del ratto canguro; la
## perla del serpente, chi ce l'ha, i suoi giri, i nemici che tiene sospesi e la pioggia.
## Un solo disegno per i segni, col tempo del gioco; qui non ci sono conti di gioco.
## Disegni: tools/sign_sprites.py. Lo riempie la Squadra.

const SHEET: Texture2D = preload("res://art/rig/sights.png")
const CASTLE_SHEET: Texture2D = preload("res://art/rig/castle.png")
const SHADER: Shader = preload("res://shaders/bout_sign.gdshader")
enum Kind {
	FOAM, SWELL, DRIP, BUBBLE, BRICK, BRICK_WET, BRICK_GLASS, PUFF, PORTRAIT, PELLET, FURROW, FURROW_END, SPLASH, SPLASH_LATE,
	STUMBLE, SPRING, SPRING_LATE, DRUM, PEARL, PEARL_FULL, MOTE, MOTE_OUT, BREEZE, RIPPLE, RAIN, RAIN_HIT, HALO, DIGIT,
}
const KINDS: int = 37
const MOST: int = 2048
const GROUND_LIFT: float = 0.07

## La riva: da che parte del raggio della marea parte, quanto è lungo un suo tratto, ogni quanto una goccia segna il limite.
const SHORE_LOW: float = 0.4
const SHORE_STEP: float = 0.95
const SHORE_DEEP: float = 0.62
const SWELL_DEEP: float = 1.5
const TURN_SECONDS: float = 0.6
const BUBBLE_SIZE: float = 0.5
const BUBBLES: int = 15

## Il castello: il disegno è largo 96 pixel e lui 88; ogni piano è alto così tanti pixel, e il suo piede è a 62 dall'alto.
const CASTLE_KINDS: int = 12
const CASTLE_PIXELS: float = 96.0
const CASTLE_HALF: float = 44.0
const CASTLE_FOOT: float = 62.0
const CASTLE_RADIUS: float = 1.08
const FLOOR_TALL: Array[float] = [23.0, 21.0, 20.0]
## Quanto sta avanti verso chi guarda: se no l'orlo davanti finirebbe sotto terra.
const CASTLE_NEAR: float = 0.5
const FLIGHT_HIGH: float = 3.2
const CASTLES_MOST: int = 32
const CRUMBLE_SECONDS: float = 0.6
const GAZE_SECONDS: float = 3.0
const PORTRAIT_HIGH: float = 3.3

const LINE_SECONDS: float = 0.3
const LINE_WIDE: float = 0.66
const TRIP_SECONDS: float = 0.45

const DIGIT_SIZE: float = 0.5
const HOP_SECONDS: float = 0.3
const SPRAY_SECONDS: float = 0.4
const DRUM_SECONDS: float = 0.75
const DRUM_REACH: float = 2.6

## La perla: quanto è grossa, quanto sta sopra la testa di chi ce l'ha, e quanto in alto passa quando vola.
const PEARL_SIZE: float = 0.52
const PEARL_ABOVE: float = 0.5
const PEARL_ARC: float = 1.5
const MOTE_SIZE: float = 0.17
const TRAIL_MOST: int = 12
## La perla in mezzo ai nemici: a che altezza sta, e quanti gradi al secondo le gira attorno l'aria.
const TOSS_HIGH: float = 1.9
const TOSS_TURN: float = 130.0
const GUST_SECONDS: float = 0.45
const RAIN_DROPS: int = 46
const RAIN_REACH: float = 11.0
const RAIN_HIGH: float = 6.0

var terrain: TerrainData
## Per mostro: [dove, a che altezza ha il petto, quanto è alto]. Solo chi è in piedi.
var bodies: Dictionary[int, Array] = {}
var tamer: Vector2 = Vector2.ZERO
## Le stesse cose di SquadSights.
var tides: Dictionary[int, Array] = {}
var castles: Dictionary[int, Array] = {}
var flying_castles: Dictionary[int, Array] = {}
var sand_lines: Array[SandLine] = []
var rows: Dictionary[int, int] = {}
var pearls: Dictionary[int, Array] = {}
var pearl_runs: Dictionary[int, Vector2] = {}
var is_raining: bool = false
## Le palline in volo: [dove nel mondo (x, altezza, z), quanto larghe].
var pellets: Array[Array] = []

## Le cose che durano un attimo: per ultimo i secondi passati.
var _turns: Array[Array] = []
var _bubbles: Array[Array] = []
var _crumbles: Array[Array] = []
var _gazes: Array[Array] = []
var _trips: Array[Array] = []
var _hops: Array[Array] = []
var _sprays: Array[Array] = []
var _drums: Array[Array] = []
var _tosses: Array[Array] = []
var _rings: Array[Array] = []
var _gusts: Array[Array] = []
## Com'era la marea di ognuno, di cosa era l'ultimo castello, la scia di ogni perla che corre, i rimbalzi già scritti.
var _rose: Dictionary[int, bool] = {}
var _stuff: int = 0
var _trails: Dictionary[int, PackedVector2Array] = {}
var _counted: Dictionary[int, Vector2] = {}
var _castles: MultiMesh
var _facing: Basis = Basis.IDENTITY
var _time: float = 0.0
var _count: int = 0


func _init() -> void:
	name = "SightView"
	multimesh = _new_mesh(MOST)
	material_override = _new_look(SHEET, KINDS)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1000.0
	_castles = _new_mesh(CASTLES_MOST)
	var castle_view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	castle_view.name = "Castles"
	castle_view.multimesh = _castles
	castle_view.material_override = _new_look(CASTLE_SHEET, CASTLE_KINDS)
	castle_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	castle_view.extra_cull_margin = 1000.0
	add_child(castle_view)


func _new_mesh(most: int) -> MultiMesh:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	var mesh: MultiMesh = MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.use_custom_data = true
	mesh.mesh = quad
	mesh.instance_count = most
	mesh.visible_instance_count = 0
	return mesh


func _new_look(sheet: Texture2D, kinds: int) -> ShaderMaterial:
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter(&"sheet", sheet)
	look.set_shader_parameter(&"kinds", float(kinds))
	return look


## Quanti segni, quanti piani di castello e quante perle in mezzo ai nemici si vedono adesso (per le prove).
func shown() -> int:
	return multimesh.visible_instance_count


func floors_shown() -> int:
	return _castles.visible_instance_count


func tosses_shown() -> int:
	return _tosses.size()


## C'è qualcosa da disegnare in queste cose?
static func is_needed(sights: SquadSights) -> bool:
	if not (sights.tides.is_empty() and sights.castles.is_empty() and sights.flying_castles.is_empty() and sights.pearls.is_empty() and sights.pearl_runs.is_empty() and sights.rows.is_empty() and sights.rains.is_empty() and sights.sand_lines.is_empty()):
		return true
	return _fresh(sights).any(func(list: Array[Array]) -> bool: return not list.is_empty())


static func _fresh(sights: SquadSights) -> Array[Array]:
	return [sights.bubbles, sights.crumbles, sights.gazes, sights.trips, sights.hops, sights.sprays, sights.drums, sights.pearl_tosses, sights.pearl_rings, sights.gusts]


## Prende le cose da vedere: quelle appena successe le toglie da sights e da qui in poi le fa finire da sé.
func take(sights: SquadSights) -> void:
	tides = sights.tides
	castles = sights.castles
	flying_castles = sights.flying_castles
	sand_lines = sights.sand_lines
	rows = sights.rows
	pearls = sights.pearls
	pearl_runs = sights.pearl_runs
	is_raining = not sights.rains.is_empty()
	var mine: Array[Array] = [_bubbles, _crumbles, _gazes, _trips, _hops, _sprays, _drums, _tosses, _rings, _gusts]
	var fresh: Array[Array] = _fresh(sights)
	for k: int in mine.size():
		for what: Array in fresh[k]:
			mine[k].append(what + [0.0])
		fresh[k].clear()


## hidden = figure in posa, o una scena: non si vede niente.
func advance(sim_delta: float, hidden: bool, tilt: float, turn: float) -> void:
	_time += sim_delta
	_count = 0
	_castles.visible_instance_count = 0
	_facing = CameraConfig.sprite_basis(tilt, turn)
	_mind_turns()
	_age(_turns, sim_delta, TURN_SECONDS)
	_age(_crumbles, sim_delta, CRUMBLE_SECONDS)
	_age(_gazes, sim_delta, GAZE_SECONDS)
	_age(_trips, sim_delta, TRIP_SECONDS)
	_age(_hops, sim_delta, HOP_SECONDS)
	_age(_sprays, sim_delta, SPRAY_SECONDS)
	_age(_drums, sim_delta, DRUM_SECONDS)
	_age(_gusts, sim_delta, GUST_SECONDS)
	# Queste durano quanto dicono loro.
	for list: Array[Array] in [_bubbles, _tosses, _rings] as Array[Array]:
		_age(list, sim_delta, -1.0)
	_mind_trails()
	if not hidden:
		# Prima le cose stese a terra, poi quelle in piedi.
		_draw_tides()
		_draw_lines()
		_draw_castles()
		_draw_bubbles()
		_draw_rubble()
		_draw_leaps(sim_delta)
		_draw_tosses()
		_draw_rings()
		_draw_pearls()
		_draw_rain()
	multimesh.visible_instance_count = _count


# Invecchia una lista; lasts sotto zero = la durata è il penultimo numero di ognuna.
func _age(list: Array[Array], sim_delta: float, lasts: float) -> void:
	for k: int in range(list.size() - 1, -1, -1):
		var one: Array = list[k]
		one[-1] += sim_delta
		if one[-1] >= (lasts if lasts >= 0.0 else maxf(one[-2], 0.05)):
			list.remove_at(k)


# --- La megattera -----------------------------------------------------------------------

func _mind_turns() -> void:
	for m: int in _rose.keys():
		if not tides.has(m):
			_rose.erase(m)
	for m: int in tides:
		if _rose.has(m) and _rose[m] != tides[m][2]:
			_turns.append([m, 0.0])
		_rose[m] = tides[m][2]


# La riva: un filo di schiuma che si allarga quando l'acqua sale e si stringe quando scende, con l'onda dalla parte in cui va;
# poche gocce dicono fin dove arriva. Quando si gira, un'onda più alta corre via o torna.
func _draw_tides() -> void:
	for m: int in tides:
		var at: Vector2 = tides[m][0]
		var reach: float = tides[m][1]
		var rising: bool = tides[m][2]
		var share: float = tides[m][3]
		var near: float = lerpf(SHORE_LOW, 0.97, share if rising else 1.0 - share) * reach
		var drips: int = roundi(TAU * reach / 1.5)
		for k: int in drips:
			var out: Vector2 = Vector2.from_angle(TAU * k / drips)
			_put_flat(at + out * reach, out.orthogonal(), Vector2(0.5, 0.42), Kind.DRIP)
		_shore(at, near, rising, SHORE_DEEP, Kind.FOAM, 0.01)
	for turn: Array in _turns:
		if not tides.has(turn[0]):
			continue
		var tide: Array = tides[turn[0]]
		var gone: float = (turn[1] as float) / TURN_SECONDS
		var go: float = 1.0 - (1.0 - gone) * (1.0 - gone)
		var deep: float = SWELL_DEEP * minf(minf(gone * 6.0 + 0.35, 1.0), clampf((1.0 - gone) / 0.3, 0.0, 1.0))
		var radius: float = (tide[1] as float) * (lerpf(0.12, 0.98, go) if tide[2] else lerpf(0.98, 0.14, go))
		_shore(tide[0], radius, tide[2], deep, Kind.SWELL, 0.03)
		var hops: int = roundi(TAU * radius / 1.6)
		for k: int in hops:
			var out: Vector2 = Vector2.from_angle(TAU * k / maxi(hops, 1) + 0.3)
			_put(tide[0] + out * radius, 0.15 + 0.6 * sin(PI * minf(gone * 1.2, 1.0)) * (0.7 + 0.3 * sin(k * 2.1)), 0.0, 0.26 * (1.0 - 0.5 * gone) * Vector2.ONE, 0.0, Kind.BUBBLE)


func _shore(at: Vector2, radius: float, outward: bool, deep: float, kind: int, more: float) -> void:
	var parts: int = clampi(roundi(TAU * radius / SHORE_STEP), 6, 90)
	for k: int in parts:
		var angle: float = TAU * k / parts
		var out: Vector2 = Vector2.from_angle(angle)
		var wave: float = radius + 0.1 * sin(angle * 5.0 + _time * 1.7)
		_put_flat(at + out * wave, out.rotated(-PI * 0.5 if outward else PI * 0.5), Vector2(TAU * radius / parts * 1.08, deep), kind, more)


# La rete di bolle che si stringe prima del morso.
func _draw_bubbles() -> void:
	for ring: Array in _bubbles:
		var gone: float = clampf((ring[3] as float) / maxf(ring[2], 0.05), 0.0, 1.0)
		var radius: float = (ring[1] as float) * (1.0 - 0.45 * gone * gone)
		for k: int in BUBBLES:
			var out: Vector2 = Vector2.from_angle(TAU * k / BUBBLES + _time * 2.2)
			var size: float = BUBBLE_SIZE * (0.75 + 0.35 * absf(sin(k * 1.9))) * minf(gone * 6.0 + 0.3, 1.0)
			_put(ring[0] + out * radius, size * 0.4 + 0.35 * absf(sin(_time * 4.0 + k * 1.3)), 0.0, size * Vector2.ONE, 0.0, Kind.BUBBLE)


# --- Il granchio ------------------------------------------------------------------------

func _draw_castles() -> void:
	for m: int in castles:
		var castle: Array = castles[m]
		_stuff = castle[3]
		var where: Vector3 = _nearer(TerrainData.ground(terrain, castle[0], 0.05), CASTLE_NEAR)
		var floors: int = mini(castle[1], FLOOR_TALL.size())
		var up: float = 0.0
		for n: int in floors:
			_put_floor(where, up, 0.0, _stuff * 3 + n, 1.0, n)
			up += FLOOR_TALL[n]
		# Il piano che sta venendo su.
		if floors < mini(castle[2], FLOOR_TALL.size()) and (castle[5] as float) > 0.04:
			_put_floor(where, up, 0.0, _stuff * 3 + floors, clampf(castle[5], 0.0, 1.0), floors)
		elif castle[4]:
			_put_floor(where, up, 0.0, 9 + _stuff, 1.0, floors)
	for m: int in flying_castles:
		var flight: Array = flying_castles[m]
		var share: float = flight[2]
		var at: Vector2 = (flight[0] as Vector2).lerp(flight[1], share)
		var floors: int = clampi(flight[3], 0, FLOOR_TALL.size())
		var tall: float = 0.0
		for n: int in floors:
			tall += FLOOR_TALL[n]
		var pixel: float = CASTLE_RADIUS / CASTLE_HALF
		var side: float = -signf(_facing.x.dot(Vector3(flight[1].x - flight[0].x, 0.0, flight[1].y - flight[0].y)))
		# Gira su sé stesso una volta, attorno alla sua metà.
		var roll: float = (side if side != 0.0 else 1.0) * TAU * smoothstep(0.1, 1.0, share)
		var where: Vector3 = TerrainData.ground(terrain, at, FLIGHT_HIGH * sin(PI * share)) + _facing.y * tall * 0.5 * pixel
		var up: float = -tall * 0.5
		for n: int in floors:
			_put_floor(where, up, roll, _stuff * 3 + n, 1.0, n)
			up += FLOOR_TALL[n]
		if floors == 0:
			_place(where, 1.1 * Vector2.ONE, 0.0, Kind.PUFF)
	for pellet: Array in pellets:
		var place: Vector3 = pellet[0]
		_put(Vector2(place.x, place.z), place.y, 0.0, maxf(0.3, (pellet[1] as float) * 0.42) * Vector2.ONE, _time * 9.0, Kind.PELLET)


# Un piano: up = quanti pixel sta sopra il piede del castello, tall = quanto è già venuto su.
func _put_floor(where: Vector3, up: float, roll: float, tile: int, tall: float, order: int) -> void:
	var slot: int = _castles.visible_instance_count
	if slot >= CASTLES_MOST:
		return
	var pixel: float = CASTLE_RADIUS / CASTLE_HALF
	var side: float = CASTLE_PIXELS * pixel
	var turned: Basis = _facing * Basis(Vector3.BACK, roll)
	var middle: float = up * pixel + (CASTLE_FOOT / CASTLE_PIXELS - 0.5) * side * tall
	_castles.set_instance_transform(slot, Transform3D(turned * Basis.from_scale(Vector3(side, side * tall, 1.0)), where + turned.y * middle + _facing.z * 0.02 * order))
	_castles.set_instance_color(slot, Color.WHITE)
	_castles.set_instance_custom_data(slot, Color(tile, 0.0, 0.0, 0.0))
	_castles.visible_instance_count = slot + 1


# La riga nella sabbia: parte dal centro e arriva ai due capi, e alla fine si richiude.
func _draw_lines() -> void:
	for line: SandLine in sand_lines:
		var along: Vector2 = line.b - line.a
		if along.length() < 0.1:
			continue
		var way: Vector2 = along.normalized()
		var grown: float = clampf((line.total - line.left) / LINE_SECONDS, 0.05, 1.0)
		var wide: float = LINE_WIDE * clampf(line.left / 0.5, 0.15, 1.0)
		var half: float = along.length() * 0.5 * grown
		var middle: Vector2 = (line.a + line.b) * 0.5
		var parts: int = maxi(roundi(half * 2.0 / 0.7), 1)
		var step: float = half * 2.0 / parts
		for k: int in parts:
			_put_flat(middle + way * (-half + (k + 0.5) * step), way, Vector2(step * 1.03, wide), Kind.FURROW)
		_put_flat(middle + way * (half + wide * 0.3), way, Vector2(wide, wide), Kind.FURROW_END, 0.005)
		_put_flat(middle - way * (half + wide * 0.3), -way, Vector2(wide, wide), Kind.FURROW_END, 0.005)
		if grown < 1.0:
			for side: float in [-1.0, 1.0] as Array[float]:
				_put(middle + way * half * side, 0.0, 0.36, Vector2(0.8, 0.8), 0.0, Kind.SPLASH)
	for trip: Array in _trips:
		var gone: float = (trip[2] as float) / TRIP_SECONDS
		var big: float = 1.25 if trip[1] else 0.8
		_put(trip[0], 0.0, big * 0.42, big * Vector2(0.8 + 0.5 * gone, 1.0 - 0.5 * gone), 0.0, Kind.SPLASH if gone < 0.5 else Kind.SPLASH_LATE)
		_put(trip[0], 0.9 + 0.5 * gone, 0.0, big * 0.55 * (1.0 - gone * 0.5) * Vector2.ONE, _time * 6.0, Kind.STUMBLE, Color.WHITE, false, 0.3)


# I piani che crollano, a pezzi; e chi si è fermato a guardarsi nella statua.
func _draw_rubble() -> void:
	for fall: Array in _crumbles:
		var at: Vector2 = fall[0]
		var gone: float = (fall[2] as float) / CRUMBLE_SECONDS
		var up: float = 0.0
		for n: int in mini(fall[1], FLOOR_TALL.size()):
			up += FLOOR_TALL[n] * CASTLE_RADIUS / CASTLE_HALF
		for k: int in 12:
			var out: Vector2 = Vector2.from_angle(TAU * k / 12.0 + 0.4 * sin(k * 2.3))
			var far: float = (0.5 + (1.1 + 0.6 * absf(sin(k * 1.7))) * gone)
			var high: float = maxf(up + 0.3 + (1.6 + absf(cos(k * 2.9))) * gone - (up + 3.4) * gone * gone, 0.1)
			_put(at + out * far, high, 0.0, (0.46 - 0.2 * gone) * Vector2.ONE, k + _time * (7.0 if k % 2 == 0 else -7.0), Kind.BRICK + _stuff)
		for k: int in 5:
			var out: Vector2 = Vector2.from_angle(TAU * k / 5.0 + 0.5)
			_put(at + out * (0.6 + 1.0 * gone), 0.25 + 0.3 * gone, 0.0, 0.95 * sin(PI * minf(gone + 0.15, 1.0)) * Vector2.ONE, 0.0, Kind.PUFF)
	for gaze: Array in _gazes:
		var age: float = gaze[2]
		var pop: float = minf(age / 0.14, 1.0) * clampf((GAZE_SECONDS - age) / 0.2, 0.0, 1.0)
		_put(gaze[1], 0.0, PORTRAIT_HIGH + 0.08 * sin(age * 4.0), 1.05 * pop * Vector2.ONE, 0.09 * sin(age * 3.0), Kind.PORTRAIT, Color.WHITE, false, 1.0)


# --- Il ratto canguro -------------------------------------------------------------------

func _draw_leaps(sim_delta: float) -> void:
	for spray: Array in _sprays:
		var gone: float = (spray[2] as float) / SPRAY_SECONDS
		var far: float = (spray[1] as float) * (0.3 + 0.7 * (1.0 - (1.0 - gone) * (1.0 - gone)))
		_circle(spray[0], far, 0.34 * (1.0 - gone), Kind.DRUM)
		for k: int in 9:
			var out: Vector2 = Vector2.from_angle(TAU * k / 9.0 + 0.35)
			_put(spray[0] + out * far * 0.92, 0.0, 0.3 * (1.0 - 0.5 * gone), (0.8 - 0.35 * gone) * Vector2.ONE, 0.0, Kind.SPLASH if gone < 0.45 else Kind.SPLASH_LATE)
	for drum: Array in _drums:
		for n: int in 3:
			var gone: float = ((drum[2] as float) - 0.13 * n) / (DRUM_SECONDS - 0.26)
			if gone > 0.0 and gone < 1.0:
				_circle(drum[1], DRUM_REACH * (0.2 + 0.8 * gone), 0.42 * (1.0 - gone), Kind.DRUM)
	for hop: Array in _hops:
		var gone: float = (hop[3] as float) / HOP_SECONDS
		_put(hop[1], hop[2], -0.1 + 0.2 * gone, Vector2(1.1, 0.95 * (1.0 - 0.3 * gone)), 0.0, Kind.SPRING if gone < 0.45 else Kind.SPRING_LATE, Color.WHITE, false, 0.35)
		_put(hop[1], hop[2], 0.1, (0.85 - 0.3 * gone) * Vector2(1.25, 0.8), 0.0, Kind.SPLASH if gone < 0.4 else Kind.SPLASH_LATE, Color.WHITE, false, 0.3)
	# Il conto dei rimbalzi sopra di lui: salta a ogni testa.
	for m: int in _counted.keys():
		if not rows.has(m):
			_counted.erase(m)
	for m: int in rows:
		if rows[m] <= 0 or not bodies.has(m):
			continue
		var counted: Vector2 = _counted.get(m, Vector2.ZERO)
		if roundi(counted.x) != rows[m]:
			counted = Vector2(rows[m], 0.2)
		counted.y = maxf(counted.y - sim_delta, 0.0)
		_counted[m] = counted
		_write_number(rows[m], bodies[m][0], bodies[m][1], bodies[m][2] * 0.5 + 0.35, DIGIT_SIZE * (1.0 + 2.6 * counted.y))


func _write_number(value: int, at: Vector2, chest: float, up: float, size: float) -> void:
	var text: String = str(value)
	for k: int in text.length():
		_put(at, chest, up, size * Vector2.ONE, 0.0, Kind.DIGIT + text.unicode_at(k) - 48, Color.WHITE, false, 0.5, (k - (text.length() - 1) * 0.5) * size * 0.62)


# --- Il serpente ------------------------------------------------------------------------

func _mind_trails() -> void:
	for s: int in _trails.keys():
		if not pearl_runs.has(s):
			_trails.erase(s)
	for s: int in pearl_runs:
		var trail: PackedVector2Array = _trails.get(s, PackedVector2Array())
		if trail.is_empty() or trail[-1].distance_to(pearl_runs[s]) > 0.35:
			trail.append(pearl_runs[s])
			if trail.size() > TRAIL_MOST:
				trail.remove_at(0)
			_trails[s] = trail


func _draw_pearls() -> void:
	for s: int in pearls:
		var pearl: Array = pearls[s]
		var holder: int = pearl[0]
		var share: float = pearl[3]
		var to: Vector2 = pearl[2]
		var full: bool = pearl[4] >= pearl[5] and pearl[5] > 0
		var size: float = PEARL_SIZE * (1.0 + 0.3 * (pearl[4] as float) / maxf(pearl[5], 1.0)) * (1.25 if full else 1.0)
		if holder < 0 and share >= 1.0:
			# A terra: aspetta che qualcuno la raccolga.
			_put_flat(to, Vector2.RIGHT, (1.15 + 0.25 * fposmod(_time * 1.2, 1.0)) * Vector2.ONE, Kind.HALO)
			_put(to, 0.34 + 0.07 * sin(_time * 3.0), 0.0, size * Vector2.ONE, 0.0, Kind.PEARL_FULL if full else Kind.PEARL)
			_put_charges(TerrainData.ground(terrain, to, 0.34) + _facing.z * 0.2, size, pearl[4], pearl[5])
			continue
		var chest: float = bodies[holder][1] if bodies.has(holder) else 0.5
		var above: float = (bodies[holder][2] as float) * 0.5 + PEARL_ABOVE if bodies.has(holder) else 0.0
		var where: Vector3 = TerrainData.ground(terrain, to, chest) + _facing.y * (above + 0.07 * sin(_time * 2.6)) + _facing.z * 0.3
		if share < 1.0:
			var from: Vector3 = TerrainData.ground(terrain, pearl[1], chest) + _facing.y * above
			for k: int in 9:
				var back: float = maxf(share - 0.05 * (9 - k), 0.0)
				var next: float = maxf(share - 0.05 * (8 - k), 0.0)
				_put_piece(_arced(from, where, back), _arced(from, where, next), 0.34 * (k + 1) / 9.0, Kind.BREEZE)
			where = _arced(from, where, share)
		_place(where, size * Vector2.ONE, 0.0, Kind.PEARL_FULL if full else Kind.PEARL)
		if share >= 1.0:
			_put_charges(where, size, pearl[4], pearl[5])
	for s: int in _trails:
		var trail: PackedVector2Array = _trails[s]
		for k: int in trail.size() - 1:
			_put_piece(TerrainData.ground(terrain, trail[k], 0.7), TerrainData.ground(terrain, trail[k + 1], 0.7), 0.6 * (k + 1) / trail.size(), Kind.BREEZE)
		_put(pearl_runs[s], 0.7, 0.0, PEARL_SIZE * 1.5 * Vector2.ONE, 0.0, Kind.PEARL_FULL, Color.WHITE, false, 0.3)
	for gust: Array in _gusts:
		var gone: float = (gust[2] as float) / GUST_SECONDS
		for late: float in [0.0, 0.25] as Array[float]:
			var part: float = clampf((gone - late) / 0.75, 0.0, 1.0)
			if part > 0.0 and part < 1.0:
				_circle(gust[0], (gust[1] as float) * (0.2 + 0.8 * (1.0 - (1.0 - part) * (1.0 - part))), 0.5 * (1.0 - part), Kind.RIPPLE)


func _arced(from: Vector3, to: Vector3, share: float) -> Vector3:
	return from.lerp(to, share) + Vector3.UP * PEARL_ARC * sin(PI * share)


# Le cariche: ad arco sopra la perla, piene quelle che ha.
func _put_charges(where: Vector3, size: float, charges: int, most: int) -> void:
	var gap: float = minf(0.42, 2.6 / maxf(most, 1.0))
	for k: int in most:
		var angle: float = PI * 0.5 - (k - (most - 1) * 0.5) * gap
		_place(where + (_facing.x * cos(angle) + _facing.y * sin(angle)) * (size * 0.5 + 0.2), MOTE_SIZE * (1.0 if k < charges else 0.72) * Vector2.ONE, 0.0, Kind.MOTE if k < charges else Kind.MOTE_OUT)


# La perla in mezzo ai nemici: lei sta alta e ferma, l'aria le gira attorno coi nemici dentro.
func _draw_tosses() -> void:
	for toss: Array in _tosses:
		var at: Vector2 = toss[0]
		var radius: float = toss[1]
		var age: float = toss[3]
		var open: float = clampf((age - 0.14) / 0.2, 0.0, 1.0) * clampf(((toss[2] as float) - age) / 0.25, 0.0, 1.0)
		var spin: float = deg_to_rad(TOSS_TURN) * age
		var parts: int = 24
		for k: int in parts:
			if k % 4 != 3:
				var out: Vector2 = Vector2.from_angle(TAU * k / parts + spin)
				_put_flat(at + out * radius, out.orthogonal(), Vector2(TAU * radius / parts, 0.3 * open), Kind.RIPPLE)
		for n: int in 3:
			var wide: float = radius * (0.55 + 0.18 * n) * open
			var last: Vector3 = Vector3.INF
			for k: int in 13:
				var share: float = k / 12.0
				var spot: Vector3 = TerrainData.ground(terrain, at + Vector2.from_angle(TAU * n / 3.0 + spin * 1.6 + share * 1.9) * wide, 0.35 + 0.6 * n + 0.45 * share)
				if k > 0:
					_put_piece(last, spot, 0.34 * sin(PI * minf(share * 0.9 + 0.08, 1.0)) * open, Kind.BREEZE)
				last = spot
		_put(at, TOSS_HIGH + 0.1 * sin(age * 5.0), 0.0, PEARL_SIZE * 1.45 * open * Vector2.ONE, 0.0, Kind.PEARL_FULL, Color.WHITE, false, 0.4)


# La figura che la perla ha chiuso: si accende tutta, poi resta un filo.
func _draw_rings() -> void:
	for ring: Array in _rings:
		var points: PackedVector2Array = ring[0]
		var age: float = ring[2]
		var left: float = clampf(((ring[1] as float) - age) / 0.3, 0.0, 1.0)
		var thick: float = (0.3 + 0.5 * maxf(1.0 - age / 0.25, 0.0)) * left
		for k: int in points.size():
			var from: Vector2 = points[k]
			var to: Vector2 = points[(k + 1) % points.size()]
			if from.distance_to(to) > 0.05:
				_put_piece(TerrainData.ground(terrain, from, 0.45), TerrainData.ground(terrain, to, 0.45), thick, Kind.BREEZE)
			_put(from, 0.45, 0.0, (0.3 + thick * 0.5) * left * Vector2.ONE, 0.0, Kind.MOTE, Color.WHITE, false, 0.3)


# La pioggia attorno al domatore: ogni goccia cade, batte, e ricomincia altrove.
func _draw_rain() -> void:
	if not is_raining:
		return
	for k: int in RAIN_DROPS:
		var beat: float = _time * 1.9 + k * 0.618
		var turn: float = floorf(beat)
		var share: float = beat - turn
		var far: float = RAIN_REACH * sqrt(fposmod(sin(turn * 12.9 + k * 78.2) * 437.5, 1.0))
		var at: Vector2 = tamer + Vector2.from_angle(TAU * fposmod(sin(turn * 39.3 + k * 11.1) * 437.5, 1.0)) * far
		if share < 0.72:
			_put(at, RAIN_HIGH * (1.0 - share / 0.72), 0.45, Vector2(0.75, 0.95), 0.0, Kind.RAIN)
		else:
			_put(at, 0.0, 0.1, (0.5 - 0.5 * (share - 0.72)) * Vector2.ONE, 0.0, Kind.RAIN_HIT)


# --- Come si posano ------------------------------------------------------------------------

# Un cerchio steso a terra fatto di tratti.
func _circle(at: Vector2, radius: float, thick: float, kind: int) -> void:
	var parts: int = clampi(roundi(TAU * radius / 0.6), 8, 48)
	for k: int in parts:
		var out: Vector2 = Vector2.from_angle(TAU * k / parts)
		_put_flat(at + out * radius, out.orthogonal(), Vector2(TAU * radius / parts * 1.08, thick), kind)


# Avvicina un punto a chi guarda, lungo lo sguardo.
func _nearer(where: Vector3, near: float) -> Vector3:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	return where.move_toward(camera.global_position, near) if camera != null else where + _facing.z * near


# Un disegno steso sul terreno, col suo lungo nel verso way: segue il pendio da un capo all'altro.
func _put_flat(at: Vector2, way: Vector2, size: Vector2, kind: int, more: float = 0.0, color: Color = Color.WHITE, dyed: bool = false) -> void:
	if _count >= MOST or size.x <= 0.01 or size.y <= 0.01:
		return
	var half: Vector2 = way * size.x * 0.5
	var side: Vector2 = way.orthogonal() * size.y * 0.5
	var lift: float = GROUND_LIFT + more
	var along: Vector3 = TerrainData.ground(terrain, at + half, lift) - TerrainData.ground(terrain, at - half, lift)
	var across: Vector3 = TerrainData.ground(terrain, at + side, lift) - TerrainData.ground(terrain, at - side, lift)
	_write(Transform3D(Basis(along, across, across.cross(along).normalized() * -1.0), TerrainData.ground(terrain, at, lift)), kind, color, dyed)


# Un tratto fra due punti del mondo, sempre di faccia a chi guarda.
func _put_piece(from: Vector3, to: Vector3, thick: float, kind: int) -> void:
	var along: Vector3 = to - from
	var up: Vector3 = _facing.z.cross(along)
	if _count >= MOST or thick <= 0.01 or up.length_squared() < 0.000001:
		return
	_write(Transform3D(Basis(along * 1.06, up.normalized() * thick, _facing.z), (from + to) * 0.5 + _facing.z * 0.1), kind, Color.WHITE, false)


# Un segno rivolto alla telecamera: lift = quanto è staccato da terra, up = quanto in alto e aside = quanto di
# lato lungo il disegno, near = quanto più vicino a chi guarda.
func _put(at: Vector2, lift: float, up: float, size: Vector2, roll: float, kind: int, color: Color = Color.WHITE, dyed: bool = false, near: float = 0.14, aside: float = 0.0) -> void:
	_place(TerrainData.ground(terrain, at, lift) + _facing.y * up + _facing.x * aside + _facing.z * near, size, roll, kind, color, dyed)


func _place(where: Vector3, size: Vector2, roll: float, kind: int, color: Color = Color.WHITE, dyed: bool = false) -> void:
	if _count >= MOST or size.x <= 0.01 or size.y <= 0.01:
		return
	_write(Transform3D(_facing * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3(size.x, size.y, 1.0)), where), kind, color, dyed)


func _write(where: Transform3D, kind: int, color: Color, dyed: bool) -> void:
	multimesh.set_instance_transform(_count, where)
	multimesh.set_instance_color(_count, color)
	multimesh.set_instance_custom_data(_count, Color(kind, 1.0 if dyed else 0.0, 0.0, 0.0))
	_count += 1
