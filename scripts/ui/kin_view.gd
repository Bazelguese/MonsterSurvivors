class_name KinView
extends MultiMeshInstance3D
## I segni del nono gruppo di mostri nuovi: i figli del cactus, in volo, attaccati, trascinati, in spalla a un
## compagno o piantati; le scie di vento del calamaro volante, i suoi vortici e le nuvole nere; i fili elettrici
## della rana pescatrice; le piastre che si staccano dai nemici grattati e la conca che il chitone lascia a terra.
## Un solo disegno per tutti, col tempo del gioco; qui non ci sono conti di gioco.
## Disegni: tools/sign_sprites.py. Lo riempie la Squadra.

const SHEET: Texture2D = preload("res://art/rig/kin.png")
const SHADER: Shader = preload("res://shaders/bout_sign.gdshader")
enum Kind {
	KID, KID_SHUT, ROOTED, SHADE, STREAK, INK, INK_TIP, WHIRL, CLOUD = 10, WIRE = 12, BEAD, BULB, SPARK, SPARK_LATE,
	PLATE, PLATE_TURNED, BARE, HOLLOW, DUST,
}
const KINDS: int = 22
const MOST: int = 1024
const SHADE_COLOR: Color = Color(0.5, 0.5, 0.62)
## Nell'ultima parte del suo tempo quello che resta a terra si assottiglia.
const LAST_SHARE: float = 0.2

## Il figlio: la palla riempie poco più di metà del disegno, il resto sono spine.
const KID_SIZE: float = 0.86
const PERCHED_SIZE: float = 0.68
const ROOTED_SIZE: float = 0.98
enum Kid { FLYING, HOLDING, ROLLING, DRAGGING, ROOTED }

## Le righe di vento: quanto sono lunghe, ogni quanto passa la prossima, quanto corrono.
const STREAK_LONG: float = 1.7
const STREAK_GAP: float = 3.4
const STREAK_SPEED: float = 7.5
const LANES: int = 3
const INK_STEP: float = 1.0
const GROUND_LIFT: float = 0.07

const WHIRL_TURNS: float = 9.0
const PUFF_SIZE: float = 1.15

const WIRE_PIECES: int = 12
const WIRE_THICK: float = 0.34
const WIRE_SAG: float = 0.4
const BEAD_SPEED: float = 1.7
const BULB_SIZE: float = 0.42

const PLATE_SIZE: float = 0.3
const PLATES: int = 5

const ZAP_SECONDS: float = 0.2
const ZAP_SIZE: float = 1.05
const SCRAPE_SECONDS: float = 0.38
const HOLLOW_SIZE: float = 1.5

var terrain: TerrainData
## [dove, quota, quanto è girato, stato (gli stessi numeri di HordeKids.State)]
var kids: Array[Array] = []
## [dove, quota, di chi è]
var perched: Array[Array] = []
## [da dove, fin dove è arrivata, larghezza, parte del tempo che resta, scura]
var wakes: Array[Array] = []
## [dove, raggio, parte del tempo che resta, grande]
var whirls: Array[Array] = []
## [dove, raggio, parte del tempo che resta]
var clouds: Array[Array] = []
## [un capo, la sua quota, l'altro capo, la sua quota, forza 0-1, genere (0 = compagno, 1 = domatore, 2 = nemico all'amo)]
var wires: Array[Array] = []
## [dove, quanto è alto il nemico, quanto è grattato 0-1]
var nudes: Array[Array] = []
## [dove, parte del tempo che resta, quanto è girata]
var hollows: Array[Array] = []
## Le scosse: [dove, da quanto]
var _zaps: Array[Array] = []
## Le schegge: [dove, da che parte, da quanto]
var _scrapes: Array[Array] = []
var _facing: Basis = Basis.IDENTITY
var _time: float = 0.0
var _count: int = 0


func _init() -> void:
	name = "KinView"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter(&"sheet", SHEET)
	look.set_shader_parameter(&"kinds", float(KINDS))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1000.0


## Quanti segni si vedono adesso (per le prove).
func shown() -> int:
	return multimesh.visible_instance_count


## Una scossa addosso a qualcuno, solo da vedere.
func zap(at: Vector2) -> void:
	_zaps.append([at, 0.0])


## Le schegge di chi viene grattato, solo da vedere: dir = da che parte saltano.
func scrape(at: Vector2, dir: Vector2) -> void:
	_scrapes.append([at, dir.normalized(), 0.0])


## hidden = figure in posa, o una scena: non si vede niente.
func advance(sim_delta: float, hidden: bool, tilt: float, turn: float) -> void:
	_time += sim_delta
	_count = 0
	_age(_zaps, 1, sim_delta, ZAP_SECONDS)
	_age(_scrapes, 2, sim_delta, SCRAPE_SECONDS)
	if hidden:
		_zaps.clear()
		_scrapes.clear()
	else:
		_facing = CameraConfig.sprite_basis(tilt, turn)
		# Prima le cose stese a terra, poi quelle in piedi, in fondo quelle addosso ai nemici.
		_draw_hollows()
		_draw_wakes()
		_draw_whirls()
		_draw_clouds()
		_draw_kids()
		_draw_wires()
		_draw_nudes()
		_draw_bursts()
	multimesh.visible_instance_count = _count


func _age(bursts: Array[Array], slot: int, sim_delta: float, seconds: float) -> void:
	for k: int in range(bursts.size() - 1, -1, -1):
		bursts[k][slot] = (bursts[k][slot] as float) + sim_delta
		if bursts[k][slot] >= seconds:
			bursts.remove_at(k)


# Quanto è ancora larga una cosa che sta finendo: intera, e nell'ultima parte del suo tempo sempre meno.
func _left(part: float) -> float:
	return clampf(part / LAST_SHARE, 0.0, 1.0)


func _draw_hollows() -> void:
	for hollow: Array in hollows:
		var left: float = _left(hollow[1])
		_put_flat(hollow[0], Vector2.from_angle(hollow[2]), HOLLOW_SIZE * Vector2(1.0, left), Kind.HOLLOW)


func _draw_wakes() -> void:
	for wake: Array in wakes:
		var from: Vector2 = wake[0]
		var road: Vector2 = (wake[1] as Vector2) - from
		var long: float = road.length()
		if long < 0.05:
			continue
		var way: Vector2 = road / long
		var wide: float = wake[2]
		var left: float = _left(wake[3])
		if wake[4]:
			_draw_ink(from, way, long, wide * left)
		_draw_streaks(from, way, long, wide, left, wake[4])


# La striscia d'inchiostro: tanti tratti in fila, il primo e l'ultimo a punta.
func _draw_ink(from: Vector2, way: Vector2, long: float, wide: float) -> void:
	var pieces: int = maxi(roundi(long / INK_STEP), 1)
	var step: float = long / pieces
	for k: int in pieces:
		var is_end: bool = k == 0 or k == pieces - 1
		_put_flat(from + way * step * (k + 0.5), way * (-1.0 if k == 0 else 1.0), Vector2(step * 1.02, wide * 1.15), Kind.INK_TIP if is_end else Kind.INK)


# Le righe di vento: corrono da dove la scia comincia a dove finisce, su corsie sfalsate. Nascono e muoiono
# corte, così non compaiono dal nulla.
func _draw_streaks(from: Vector2, way: Vector2, long: float, wide: float, left: float, dark: bool) -> void:
	var across: Vector2 = way.orthogonal()
	var gap: float = STREAK_GAP * (1.5 if dark else 1.0)
	for lane: int in LANES:
		var aside: float = wide * 0.38 * (lane - (LANES - 1) * 0.5) * 2.0 / (LANES - 1)
		var speed: float = STREAK_SPEED * (1.0 - 0.12 * absi(lane - 1))
		var head: float = fposmod(_time * speed + lane * gap * 0.37 + from.x * 0.7, gap)
		while head < long + STREAK_LONG:
			var front: float = minf(head, long)
			var back: float = maxf(head - STREAK_LONG, 0.0)
			if front - back > 0.25:
				var middle: float = (front + back) * 0.5
				var drift: float = 0.07 * wide * sin(middle * 1.3 + lane * 2.0)
				_put_flat(from + way * middle + across * (aside + drift), way, Vector2(front - back, 0.85 * left * (1.15 if lane == 1 else 0.9)), Kind.STREAK, 0.03)
			head += gap


func _draw_whirls() -> void:
	for whirl: Array in whirls:
		var at: Vector2 = whirl[0]
		var radius: float = whirl[1]
		var left: float = _left(whirl[2])
		var big: bool = whirl[3]
		# Il bordo: poche righe di vento che gli girano attorno, e tirano verso il mezzo.
		var threads: int = 7 if big else 4
		for k: int in threads:
			var angle: float = _time * (2.6 if big else 3.4) + TAU * k / threads
			var spot: Vector2 = Vector2.from_angle(angle) * radius * 0.94
			var way: Vector2 = (spot.orthogonal() * -1.0 - spot * 0.35).normalized()
			_put_flat(at + spot, way, Vector2(1.3 if big else 0.95, 0.5 * left), Kind.STREAK)
		# L'imbuto: giri stretti in basso e larghi in cima.
		var rings: int = 6 if big else 4
		var tall: float = (2.3 if big else 1.15) * left
		var top: float = minf(radius * 0.62, 1.5 if big else 0.8)
		for k: int in rings:
			var high: float = float(k) / (rings - 1)
			var width: float = lerpf(0.3, 1.0, pow(high, 0.8)) * top * 2.0
			var sway: float = 0.1 * high * top * sin(_time * 3.0 + high * 2.0)
			var pose: int = posmod(floori(_time * WHIRL_TURNS * (1.25 - 0.4 * high)) + k * 2, 3)
			_put(at, 0.0, 0.16 + tall * high, Vector2(width, width * (0.95 if big else 1.05)), 0.0, Kind.WHIRL + pose, Color.WHITE, 0.05 + 0.02 * k, sway)


# La nuvola: bassa, coi fiocchi più grossi in mezzo.
func _draw_clouds() -> void:
	for cloud: Array in clouds:
		var at: Vector2 = cloud[0]
		var radius: float = cloud[1]
		var left: float = _left(cloud[2])
		_put_shade(at, radius * 1.6 * left)
		var puffs: int = clampi(roundi(radius * radius * 2.2), 4, 14)
		for k: int in puffs:
			var share: float = sqrt((k + 0.5) / puffs)
			var angle: float = 2.4 * k + _time * 0.35
			var spot: Vector2 = Vector2.from_angle(angle) * share * maxf(radius - PUFF_SIZE * 0.35, 0.2)
			var breath: float = 1.0 + 0.08 * sin(_time * 1.8 + k * 1.7)
			var size: float = PUFF_SIZE * (1.15 - 0.35 * share) * breath * left
			_put(at + spot, 0.0, 0.42 + 0.22 * (1.0 - share), size * Vector2(1.15, 0.9), 0.0, Kind.CLOUD + (k & 1))


func _draw_kids() -> void:
	for body: Array in kids:
		var at: Vector2 = body[0]
		var lift: float = body[1]
		var turned: float = body[2]
		match body[3] as int:
			Kid.ROOTED:
				var sway: float = 0.05 * sin(_time * 2.3 + at.x * 2.0)
				_put_shade(at, ROOTED_SIZE * 0.72)
				_put(at, lift, ROOTED_SIZE * 0.45, ROOTED_SIZE * Vector2(1.0 - sway * 0.6, 1.0 + sway * 0.6), sway, Kind.ROOTED)
			Kid.HOLDING:
				# Stretto addosso a chi ha preso: occhi strizzati, e uno strattone ogni tanto.
				var tug: float = maxf(sin(_time * 7.0 + at.y * 3.0), 0.0)
				_put(at, lift, KID_SIZE * 0.36, KID_SIZE * Vector2(1.0 + 0.07 * tug, 1.0 - 0.09 * tug), turned + 0.1 * sin(_time * 21.0) * tug, Kind.KID_SHUT, Color.WHITE, 0.24)
			Kid.DRAGGING:
				_put_shade(at, KID_SIZE * 0.72)
				_put(at, lift, KID_SIZE * 0.34, KID_SIZE * Vector2(1.08, 0.94), turned + 0.12 * sin(_time * 40.0), Kind.KID_SHUT, Color.WHITE, 0.2)
				_put(at, lift, 0.05, Vector2(0.62, 0.42) * (0.8 + 0.2 * sin(_time * 25.0)), 0.0, Kind.DUST, Color.WHITE, 0.26)
			Kid.ROLLING:
				_put_shade(at, KID_SIZE * 0.72)
				_put(at, lift, KID_SIZE * 0.34, KID_SIZE * Vector2.ONE, turned, Kind.KID)
			_:
				_put_shade(at, KID_SIZE * 0.72 / (1.0 + 0.5 * lift))
				_put(at, lift, KID_SIZE * 0.34, KID_SIZE * Vector2.ONE, turned, Kind.KID, Color.WHITE, 0.2)
	for body: Array in perched:
		var at: Vector2 = body[0]
		var beat: float = sin(_time * 5.0 + (body[2] as int) * 1.7)
		_put(at, body[1], PERCHED_SIZE * 0.3, PERCHED_SIZE * Vector2(1.0 + 0.04 * beat, 1.0 - 0.04 * beat), 0.09 * beat, Kind.KID, Color.WHITE, 0.24)


# Un filo: tratti in fila che pendono appena, e la corrente che ci corre dentro da un capo all'altro.
func _draw_wires() -> void:
	for wire: Array in wires:
		var from: Vector3 = TerrainData.ground(terrain, wire[0], wire[1])
		var to: Vector3 = TerrainData.ground(terrain, wire[2], wire[3])
		var force: float = clampf(wire[4], 0.0, 1.0)
		var long: float = from.distance_to(to)
		if long < 0.05:
			continue
		var thick: float = WIRE_THICK * (0.55 + 0.45 * force)
		var tone: Color = Color(0.72, 0.68, 0.62).lerp(Color.WHITE, force)
		var sag: float = WIRE_SAG * minf(long / 5.0, 1.0) * (0.45 if wire[5] == 2 else 1.0)
		var last: Vector3 = from
		for k: int in WIRE_PIECES:
			var part: float = (k + 1.0) / WIRE_PIECES
			# Più è forte più trema.
			var shake: float = 0.07 * force * sin(_time * 55.0 + k * 2.3) * sin(PI * part)
			var next: Vector3 = _on_wire(from, to, part, sag) + _facing.y * shake
			_put_piece(last, next, thick, Kind.WIRE, tone)
			last = next
		var beads: int = 1 + roundi(2.0 * force)
		for k: int in beads:
			var part: float = fposmod(_time * BEAD_SPEED * (0.6 + 0.6 * force) + float(k) / beads, 1.0)
			_place(_on_wire(from, to, part, sag) + _facing.z * 0.12, (0.26 + 0.18 * force) * Vector2.ONE, _time * 9.0, Kind.BEAD, tone)
		if wire[5] == 2:
			_place(to + _facing.z * 0.26 + _facing.y * 0.02 * sin(_time * 9.0), BULB_SIZE * (1.0 + 0.1 * sin(_time * 12.0)) * Vector2.ONE, 0.14 * sin(_time * 4.0), Kind.BULB)


func _on_wire(from: Vector3, to: Vector3, part: float, sag: float) -> Vector3:
	return from.lerp(to, part) + Vector3.DOWN * sag * 4.0 * part * (1.0 - part)


# Le piastre che si staccano: prima una, poi sempre di più, storte attorno al corpo. Nudo: sono tutte ai suoi
# piedi, e addosso gli restano le righe raschiate a vivo, che ogni tanto brillano.
func _draw_nudes() -> void:
	for body: Array in nudes:
		var at: Vector2 = body[0]
		var tall: float = body[1]
		var level: float = clampf(body[2], 0.0, 1.0)
		var size: float = PLATE_SIZE * clampf(0.6 + 0.4 * tall, 0.9, 1.9)
		var bare: bool = level >= 0.999
		var loose: int = PLATES if bare else ceili(level * PLATES)
		for k: int in loose:
			var side: float = -1.0 if k % 2 == 0 else 1.0
			var shake: float = sin(_time * 11.0 + k * 1.9 + at.x)
			if bare:
				var spot: Vector2 = Vector2.from_angle(TAU * (k + 0.3) / PLATES) * tall * 0.42
				_put(at + spot, 0.0, size * 0.3, size * Vector2(1.0, 0.8), 0.5 * side, Kind.PLATE_TURNED, Color.WHITE, 0.05)
			else:
				var up: float = tall * (0.3 + 0.14 * k)
				_put(at, 0.0, up + 0.02 * shake, size * Vector2.ONE, side * (0.5 + 0.12 * shake), Kind.PLATE, Color.WHITE, 0.2, side * tall * (0.27 + 0.03 * shake))
		if bare:
			var glint: float = 1.0 if fposmod(_time * 1.6 + at.x * 0.37, 1.0) < 0.2 else 0.0
			_put(at, 0.0, tall * 0.48, tall * (0.62 + 0.05 * glint) * Vector2.ONE, 0.0, Kind.BARE, Color(0.86, 0.9, 1.0).lerp(Color.WHITE, glint), 0.24)


func _draw_bursts() -> void:
	for spark: Array in _zaps:
		var gone: float = (spark[1] as float) / ZAP_SECONDS
		_put(spark[0], 0.0, 0.62, ZAP_SIZE * (0.8 + 0.45 * gone) * Vector2.ONE, 1.3 * floorf(gone * 4.0), Kind.SPARK if gone < 0.55 else Kind.SPARK_LATE, Color.WHITE, 0.32)
	for flake: Array in _scrapes:
		var seconds: float = flake[2]
		var way: Vector2 = flake[1]
		for k: int in 4:
			var push: Vector2 = way.rotated((k - 1.5) * 0.4) * (2.2 + 0.5 * (k % 3))
			var lift: float = 0.6 + (2.6 + 0.5 * (k % 2)) * seconds - 9.0 * seconds * seconds
			var size: float = (0.3 - 0.03 * k) * (1.0 - 0.5 * seconds / SCRAPE_SECONDS)
			_put((flake[0] as Vector2) + push * seconds, maxf(lift, 0.05), 0.0, size * Vector2.ONE, seconds * 16.0 + k, Kind.PLATE if k % 2 == 0 else Kind.PLATE_TURNED, Color.WHITE, 0.3)


func _put_shade(at: Vector2, size: float) -> void:
	_put_flat(at, Vector2.RIGHT, size * Vector2.ONE, Kind.SHADE, -0.01, SHADE_COLOR)


# Un disegno steso sul terreno, col suo lungo nel verso way: segue il pendio da un capo all'altro.
func _put_flat(at: Vector2, way: Vector2, size: Vector2, kind: int, more: float = 0.0, color: Color = Color.WHITE) -> void:
	if _count >= MOST or size.x <= 0.01 or size.y <= 0.01:
		return
	var half: Vector2 = way * size.x * 0.5
	var side: Vector2 = way.orthogonal() * size.y * 0.5
	var lift: float = GROUND_LIFT + more
	var along: Vector3 = TerrainData.ground(terrain, at + half, lift) - TerrainData.ground(terrain, at - half, lift)
	# orthogonal() gira verso il meno: così il disegno non è specchiato visto da sopra.
	var across: Vector3 = TerrainData.ground(terrain, at + side, lift) - TerrainData.ground(terrain, at - side, lift)
	_write(Transform3D(Basis(along, across, across.cross(along).normalized() * -1.0), TerrainData.ground(terrain, at, lift)), kind, color)


# Un tratto fra due punti del mondo, sempre di faccia a chi guarda.
func _put_piece(from: Vector3, to: Vector3, thick: float, kind: int, color: Color) -> void:
	var along: Vector3 = to - from
	var up: Vector3 = _facing.z.cross(along)
	if _count >= MOST or up.length_squared() < 0.000001:
		return
	_write(Transform3D(Basis(along * 1.04, up.normalized() * thick, _facing.z), (from + to) * 0.5 + _facing.z * 0.08), kind, color)


# Un segno rivolto alla telecamera: lift = quanto è staccato da terra, up = quanto in alto e aside = quanto di
# lato lungo il disegno, near = quanto più vicino a chi guarda.
func _put(at: Vector2, lift: float, up: float, size: Vector2, roll: float, kind: int, color: Color = Color.WHITE, near: float = 0.14, aside: float = 0.0) -> void:
	_place(TerrainData.ground(terrain, at, lift) + _facing.y * up + _facing.x * aside + _facing.z * near, size, roll, kind, color)


func _place(where: Vector3, size: Vector2, roll: float, kind: int, color: Color = Color.WHITE) -> void:
	if _count >= MOST or size.x <= 0.01 or size.y <= 0.01:
		return
	_write(Transform3D(_facing * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3(size.x, size.y, 1.0)), where), kind, color)


func _write(where: Transform3D, kind: int, color: Color) -> void:
	multimesh.set_instance_transform(_count, where)
	multimesh.set_instance_color(_count, color)
	multimesh.set_instance_custom_data(_count, Color(kind, 0.0, 0.0, 0.0))
	_count += 1
