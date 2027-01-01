class_name GlimpseView
extends MultiMeshInstance3D
## I segni del dodicesimo gruppo di mostri nuovi. Il geco elettrostatico: il più e il meno sopra chi è caricato (due
## forme, non solo due colori), chi viene tirato verso chi, gli scontri, chi resta attaccato, la mano che toccherà, la
## coda persa. La stella canestro: le braccia che tengono e quanto manca al morso, la fame di ogni bocca, la rete, i
## regali che volano a chi li riceve, il cerotto di chi è stato assaggiato.
## Un solo disegno per tutti, col tempo del gioco; qui non ci sono conti di gioco. Disegni: tools/sign_sprites.py.
## Lo riempie la Squadra con quello che dice SquadGlimpses.

const SHEET: Texture2D = preload("res://art/rig/glimpses.png")
const SHADER: Shader = preload("res://shaders/bout_sign.gdshader")
enum Kind {
	PLUS, MINUS, CHEVRON, ZAP, ZAP_LATE, BURST, TAIL, TAIL_BENT, TAIL_BACK, HAND_PLUS, HAND_MINUS, HAND_FIVE, DASH,
	ARM, ARM_THIN, CURL, COIL, MAW, MAW_OPEN, MAW_FULL, MAW_LICK, TEETH, HEART, DROP, CLOCK, TRAIL, THREAD, BEAD, BEAD_FULL, SLOT, PLASTER, SHADE,
}
const KINDS: int = 32
const MOST: int = 1792
const GROUND_LIFT: float = 0.07
## Nell'ultima parte del suo tempo quello che finisce lampeggia e si assottiglia.
const LAST_SHARE: float = 0.22
## Quante cose già mostrate si ricordano, per le prove.
const SEEN_MOST: int = 64

const BLUE: Color = Color(0.3, 0.82, 1.0)
const VIOLET: Color = Color(0.68, 0.4, 0.98)
const PINK: Color = Color(0.96, 0.42, 0.74)

## Il segno: quanto è grande sopra un nemico alto uno.
const SIGN_SIZE: float = 0.76
## Fin dove si disegna il filo fra un segno e quello che lo tira, quando ci va da solo.
const PULL_REACH: float = 3.2
const CHEVRON_GAP: float = 0.8

const CLASH_SECONDS: float = 0.34
const CLAP_SECONDS: float = 0.3
const SNAP_SECONDS: float = 0.3
## Un morso grosso: la bocca arriva già quasi chiusa, perché il danno è adesso.
const BIG_SECONDS: float = 0.42
const GIFT_SECONDS: float = 0.7
const NIBBLE_SECONDS: float = 1.7
const GULP_SECONDS: float = 0.8

const ARM_PIECES: int = 9
const ARM_THICK: float = 0.3
## Le bocche che non tengono nessuno si vedono solo da qui in su.
const HUNGRY_FROM: float = 0.5
## Nel suo quadretto la bocca è più piccola, per far posto alla criniera.
const MAW_ROOM: float = 1.28
const NET_ARMS: int = 6
const NET_RINGS: PackedFloat32Array = [0.4, 0.7, 1.0]
## La rete si stende in questa parte del suo tempo.
const NET_OPENS: float = 0.06
const BEAD_SIZE: float = 0.26

var terrain: TerrainData
## Per mostro: [dove, a che altezza ha il petto, quanto è alto]. Solo chi è in piedi.
var bodies: Dictionary[int, Array] = {}
## Il domatore: dove sta e a che altezza ha la testa.
var tamer: Vector2 = Vector2.ZERO
var tamer_tall: float = 1.7
var sights: SquadGlimpses
## Quello che è già stato mostrato, per genere, dal più vecchio (per le prove).
var seen: Dictionary[StringName, Array] = {}

## Le cose che durano un attimo: la voce com'è arrivata e, in fondo, da quanto.
var _clashes: Array[Array] = []
var _claps: Array[Array] = []
var _snaps: Array[Array] = []
var _bigs: Array[Array] = []
var _gifts: Array[Array] = []
var _nibbles: Array[Array] = []
var _gulps: Array[Array] = []
var _facing: Basis = Basis.IDENTITY
var _time: float = 0.0
var _count: int = 0
var _tilt: float = 0.0
var _turn: float = 0.0


func _init() -> void:
	name = "GlimpseView"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter(&"sheet", SHEET)
	look.set_shader_parameter(&"kinds", float(KINDS))
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1000.0


## C'è qualcosa da disegnare?
static func has_any(told: SquadGlimpses) -> bool:
	return not (told.poles.is_empty() and told.stuck_pairs.is_empty() and told.tails.is_empty() and told.hands.is_empty() and told.fives.is_empty() and told.arms.is_empty() and told.mouths.is_empty()
			and told.nets.is_empty() and told.clashes.is_empty() and told.claps.is_empty() and told.bites.is_empty() and told.gifts.is_empty() and told.nibbles.is_empty() and told.fourth_bites.is_empty())


## Quanti segni si vedono adesso (per le prove).
func shown() -> int:
	return multimesh.visible_instance_count


## Quelli di un genere già mostrati (per le prove).
func seen_of(what: StringName) -> Array:
	return seen.get(what, [])


## hidden = figure in posa, o una scena: non si vede niente, e quello che succede intanto è perso.
func advance(sim_delta: float, hidden: bool, tilt: float, turn: float) -> void:
	_time += sim_delta
	_tilt = tilt
	_turn = turn
	_count = 0
	_facing = CameraConfig.sprite_basis(tilt, turn)
	# [l'elenco, quanto dura ognuna delle sue cose].
	var now: Array[Array] = [[_clashes, CLASH_SECONDS], [_claps, CLAP_SECONDS], [_snaps, SNAP_SECONDS], [_bigs, BIG_SECONDS], [_gifts, GIFT_SECONDS], [_nibbles, NIBBLE_SECONDS], [_gulps, GULP_SECONDS]]
	for entry: Array in now:
		var list: Array[Array] = entry[0]
		for k: int in range(list.size() - 1, -1, -1):
			list[k][-1] = (list[k][-1] as float) + sim_delta
			if (list[k][-1] as float) >= (entry[1] as float):
				list.remove_at(k)
	_take(&"clashes", sights.clashes, _clashes)
	_take(&"claps", sights.claps, _claps)
	_take(&"tail_drops", sights.tail_drops, [])
	_take(&"gifts", sights.gifts, _gifts)
	_take(&"nibbles", sights.nibbles, _nibbles)
	_take(&"fourth_bites", sights.fourth_bites, _gulps)
	for bite: Array in _take(&"bites", sights.bites, []):
		(_bigs if bite[3] else _snaps).append(bite)
	if hidden:
		for entry: Array in now:
			(entry[0] as Array).clear()
	else:
		# Prima le cose stese a terra, poi quelle in piedi, in fondo i segni sopra le teste.
		_draw_tamer()
		_draw_nets()
		_draw_tails()
		_draw_arms()
		_draw_pairs()
		_draw_poles()
		_draw_hands()
		_draw_mouths()
		_draw_clashes()
		_draw_bites()
		_draw_gulps()
		_draw_nibbles()
		_draw_gifts()
	multimesh.visible_instance_count = _count


# Toglie dall'elenco quello che è appena successo e lo mette fra le cose che si vedono.
func _take(what: StringName, told: Array[Array], into: Array) -> Array[Array]:
	var news: Array[Array] = []
	for one: Array in told:
		var mine: Array = one.duplicate()
		mine.append(0.0)
		news.append(mine)
		into.append(mine)
		var known: Array = seen.get_or_add(what, [])
		known.append(one)
		if known.size() > SEEN_MOST:
			known.pop_front()
	told.clear()
	return news


# Quello che sta per finire: si stringe, e lampeggia.
func _left(part: float) -> float:
	if part >= LAST_SHARE:
		return 1.0
	return (0.55 + 0.45 * clampf(part / LAST_SHARE, 0.0, 1.0)) * (0.72 if fposmod(_time * 6.0, 1.0) < 0.4 else 1.0)


# --- Il geco ------------------------------------------------------------------------

# Il più e il meno: dritti, grandi, sopra la testa. Chi è tirato ha le frecce verso chi lo tira; chi ci vola ha anche la
# scossa tesa fra i due.
func _draw_poles() -> void:
	for pole: Array in sights.poles:
		var at: Vector2 = pole[0]
		var tall: float = pole[1]
		var sign: int = pole[2]
		var flies: bool = pole[6]
		var size: float = SIGN_SIZE * clampf(0.72 + 0.34 * tall, 0.95, 1.7) * _left(pole[3])
		if flies:
			size *= 1.16 + 0.1 * sin(_time * 22.0)
		elif pole[7]:
			size *= 1.1
		var up: float = tall + 0.3 * size + 0.16 + 0.035 * sin(_time * 3.2 + at.x * 1.7)
		var way: Vector2 = pole[5]
		if way.is_finite():
			_draw_pull(at, way, tall, flies, sign)
		_put(at, 0.0, up, size * Vector2.ONE, 0.0, Kind.PLUS if sign > 0 else Kind.MINUS, Color.WHITE, false, 0.3)


func _draw_pull(at: Vector2, to: Vector2, tall: float, flies: bool, sign: int) -> void:
	var long: float = at.distance_to(to)
	if long < 0.5 or (long > PULL_REACH and not flies):
		return
	var way: Vector2 = at.direction_to(to)
	if flies:
		var from: Vector3 = TerrainData.ground(terrain, at, tall * 0.5)
		# Una volta sola per coppia: la disegna il più.
		if sign > 0:
			_put_zap(from, TerrainData.ground(terrain, to, 0.5), 0.34)
		var head: float = fposmod(_time * 9.0, CHEVRON_GAP)
		while head < minf(long * 0.5, 2.4):
			_put_flat(at + way * (head + 0.35), way, Vector2(0.5, 0.62), Kind.CHEVRON, 0.03)
			head += CHEVRON_GAP
		return
	for k: int in 2:
		var part: float = fposmod(_time * 1.1 + k * 0.5, 1.0)
		_put_flat(at + way * (0.3 + part * minf(long * 0.5 - 0.1, 0.9)), way, 0.34 * sin(PI * part) * Vector2(0.9, 1.1), Kind.CHEVRON, 0.02)


func _draw_pairs() -> void:
	for pair: Array in sights.stuck_pairs:
		var from: Vector3 = TerrainData.ground(terrain, pair[0], 0.0)
		var to: Vector3 = TerrainData.ground(terrain, pair[1], 0.0)
		for up: float in [0.28, 0.66] as Array[float]:
			_put_zap(from + _facing.y * up, to + _facing.y * up, 0.36 * _left(pair[2]))


# La coda persa: saltella sul posto e si gira da sola.
func _draw_tails() -> void:
	for tail: Array in sights.tails:
		var at: Vector2 = tail[0]
		var hop: float = absf(sin(_time * 7.0)) * 0.42
		var spin: float = cos(_time * 7.0)
		var size: float = 0.92 * (0.6 + 0.4 * clampf((tail[1] as float) / 0.15, 0.0, 1.0))
		_put_flat(at, Vector2.RIGHT, Vector2(0.72, 0.5) * (1.0 - 0.5 * hop), Kind.SHADE, -0.02)
		var kind: int = [Kind.TAIL, Kind.TAIL_BENT, Kind.TAIL, Kind.TAIL_BACK][posmod(floori(_time * 11.0), 4)]
		_place(TerrainData.ground(terrain, at, hop) + _facing.y * size * 0.48 + _facing.z * 0.12, Vector2(size * (spin if absf(spin) > 0.35 else 0.35 * signf(spin + 0.001)), size), 0.1 * sin(_time * 13.0), kind)
		if posmod(floori(_time * 7.0), 3) == 0:
			_place(TerrainData.ground(terrain, at, hop) + _facing.y * 0.08 + _facing.z * 0.16, 0.34 * Vector2.ONE, _time * 5.0, Kind.BURST)


# La mano che toccherà, accanto alla sua testa; e quella carica di chi ha battuto il cinque.
func _draw_hands() -> void:
	for m: int in sights.hands:
		if bodies.has(m):
			_put(bodies[m][0], 0.0, (bodies[m][2] as float) + 0.16 + 0.03 * sin(_time * 2.6), 0.56 * Vector2.ONE, 0.07 * sin(_time * 2.0), Kind.HAND_PLUS if sights.hands[m] > 0 else Kind.HAND_MINUS, Color.WHITE, false, 0.3)
	for m: int in sights.fives:
		if not bodies.has(m):
			continue
		var tall: float = bodies[m][2]
		var size: float = 0.66 * _left(sights.fives[m][1]) * (1.0 + 0.06 * sin(_time * 9.0))
		var aside: float = -0.5 if sights.hands.has(m) else 0.0
		_put(bodies[m][0], 0.0, tall + 0.24, size * Vector2.ONE, 0.16 * sin(_time * 5.0), Kind.HAND_FIVE, Color.WHITE, false, 0.3, aside)
		var beat: int = posmod(floori(_time * 8.0), 4)
		_put(bodies[m][0], 0.0, tall + 0.3 + 0.16 * (beat % 2), 0.26 * size * Vector2.ONE, _time * 4.0, Kind.BURST, Color.WHITE, false, 0.32, aside + 0.36 * (1.0 if beat < 2 else -1.0))


# Il segno del domatore, e fin dove tiene lontani quelli uguali.
func _draw_tamer() -> void:
	if sights.tamer_sign == 0:
		return
	var color: Color = BLUE if sights.tamer_sign > 0 else VIOLET
	var radius: float = sights.tamer_room * (1.0 + 0.02 * sin(_time * 4.0))
	if radius > 0.1:
		var parts: int = clampi(roundi(TAU * radius / 0.62), 8, 48)
		for k: int in parts:
			var out: Vector2 = Vector2.from_angle(TAU * k / parts + _time * 0.35)
			_put_flat(tamer + out * radius, out.orthogonal(), Vector2(0.34, 0.17), Kind.DASH, 0.0, color, true)
	_put(tamer, 0.0, tamer_tall + 0.24, 0.44 * Vector2.ONE, 0.0, Kind.PLUS if sights.tamer_sign > 0 else Kind.MINUS, Color.WHITE, false, 0.3)


func _draw_clashes() -> void:
	for clash: Array in _clashes:
		var gone: float = (clash[-1] as float) / CLASH_SECONDS
		var radius: float = clash[1]
		var size: float = (1.5 if clash[2] else 1.05) * (1.0 - (1.0 - minf(gone * 3.0, 1.0)) * 0.5) * clampf((1.0 - gone) / 0.5, 0.0, 1.0)
		_put(clash[0], 0.0, 0.62, size * Vector2.ONE, 0.5 * gone, Kind.BURST, Color.WHITE, false, 0.4)
		# I due segni schizzano via uno per parte: si sono annullati.
		for side: int in [-1, 1] as Array[int]:
			_put(clash[0], 0.0, 0.7 + 0.5 * sin(PI * gone), 0.46 * (1.0 - gone) * Vector2.ONE, side * gone * 5.0, Kind.PLUS if side < 0 else Kind.MINUS, Color.WHITE, false, 0.42, side * (0.15 + 0.75 * gone))
		_put_ring(clash[0], radius * (0.3 + 0.7 * (1.0 - (1.0 - gone) * (1.0 - gone))), 0.13 * (1.0 - gone) + 0.03, Color(1.0, 0.9, 0.45))
	for clap: Array in _claps:
		if bodies.has(clap[0]) and bodies.has(clap[1]):
			var thick: float = 0.44 * (1.0 - (clap[-1] as float) / CLAP_SECONDS)
			_put_zap(_chest(clap[0]), _chest(clap[1]), thick)


# --- La stella canestro ------------------------------------------------------------------

func _chest(m: int) -> Vector3:
	return TerrainData.ground(terrain, bodies[m][0], 0.0) + _facing.y * (bodies[m][1] as float)


# Le braccia che tengono: dal suo petto a chi è stretto, con due giri attorno a lui. In cima la bocca, che si apre
# sempre più man mano che il morso si avvicina. Di un élite si vede correre il boccone lungo il braccio, verso di lei.
func _draw_arms() -> void:
	for arm: Array in sights.arms:
		var at: Vector2 = arm[2]
		var tall: float = arm[3]
		var wait: float = clampf(arm[4], 0.0, 1.0)
		var near: float = 1.0 - wait
		var tight: float = 1.0 - 0.1 * near + 0.05 * sin(_time * (5.0 + 14.0 * near))
		var wide: float = clampf(tall * 0.74, 0.62, 1.7) * tight
		var base: Vector3 = TerrainData.ground(terrain, at, 0.0)
		var in_net: bool = arm[5]
		if not in_net and bodies.has(arm[0]):
			var from: Vector3 = _chest(arm[0])
			var to: Vector3 = base + _facing.y * tall * 0.3
			var side: float = signf((to - from).dot(_facing.x) + 0.001)
			_put_arm(from, to - _facing.x * side * wide * 0.4, ARM_THICK, 0.42 + 0.1 * sin(_time * 3.0 + (arm[1] as int) * 2.0))
			var share: float = _gift_share(arm[0], arm[1])
			if share > 0.0:
				_place(from.lerp(to, 1.0 - share) + Vector3.UP * 1.7 * share * (1.0 - share) + _facing.z * 0.26, ARM_THICK * 1.5 * Vector2.ONE, 0.0, Kind.BEAD)
			# La bocca sta sopra la sua testa e guarda giù verso di lui.
			var head: float = 0.62 * clampf(0.7 + 0.3 * tall, 0.85, 1.5) * (1.0 + 0.12 * near)
			_put_maw(base + _facing.y * (tall * 0.98 + 0.1 - 0.12 * near) - _facing.x * side * wide * 0.34 + _facing.z * 0.34, Vector2(side * 0.8, -0.6), head, Kind.MAW_OPEN if near > 0.45 and fposmod(_time * (2.0 + 4.0 * near), 1.0) < 0.3 + 0.6 * near else Kind.MAW)
		for k: int in (1 if in_net else 2):
			_place(base + _facing.y * tall * (0.3 + 0.24 * k) + _facing.z * (0.26 + 0.02 * k), wide * Vector2(1.0 - 0.08 * k, 0.52), 0.1 * (1 - 2 * k), Kind.COIL)


func _gift_share(m: int, mouth: int) -> float:
	var mine: Array = sights.mouths.get(m, [])
	return clampf(mine[mouth][3], 0.0, 0.94) if mouth < mine.size() else 0.0


# Un braccio: rosa con gli anelli, più sottile verso la punta, che fa un arco verso l'alto.
func _put_arm(from: Vector3, to: Vector3, thick: float, bow: float, tip_from: float = 0.66) -> void:
	var last: Vector3 = from
	for k: int in ARM_PIECES:
		var part: float = (k + 1.0) / ARM_PIECES
		var next: Vector3 = from.lerp(to, part) + _facing.y * bow * 4.0 * part * (1.0 - part) * 0.7
		_put_piece(last, next, thick * (1.12 - 0.5 * part), Kind.ARM if part <= tip_from else Kind.ARM_THIN)
		last = next


# Una bocca rivolta da quella parte dello schermo, sempre con la luce in alto.
func _put_maw(where: Vector3, way: Vector2, big: float, kind: int) -> void:
	var size: float = big * MAW_ROOM
	var angle: float = way.angle()
	var flip: float = 1.0
	if way.x < 0.0:
		flip = -1.0
		angle = PI + angle
	_place(where, Vector2(size * flip, size), angle, kind)


# La fame: una bocca che non trova nessuno fa capolino sopra la stella, sempre più grande; in fondo sbadiglia e si volta
# verso il compagno più vicino. Chi ha la bocca piena mastica. La quarta bocca, pronta, sta in mezzo e sorride.
func _draw_mouths() -> void:
	for m: int in sights.mouths:
		if not bodies.has(m):
			continue
		var mine: Array = sights.mouths[m]
		var tall: float = bodies[m][2]
		var gap: float = 0.5
		for k: int in mine.size():
			var hunger: float = mine[k][0]
			var full: float = mine[k][1]
			if mine[k][2] or (hunger < HUNGRY_FROM and full <= 0.0):
				continue
			var aside: float = (k - (mine.size() - 1) * 0.5) * gap
			var up: float = tall + 0.14 - absf(aside) * 0.16
			var base: Vector3 = TerrainData.ground(terrain, bodies[m][0], 0.0) + _facing.y * up + _facing.x * aside + _facing.z * 0.3
			if full > 0.0:
				_put_maw(base + _facing.y * 0.03 * sin(_time * 12.0 + k), Vector2(1.0 if aside >= 0.0 else -1.0, 0.0), 0.46, Kind.MAW_FULL)
				continue
			var ask: float = (hunger - HUNGRY_FROM) / (1.0 - HUNGRY_FROM)
			var way: Vector2 = Vector2(1.0 if aside >= 0.0 else -1.0, 0.25)
			var kind: int = Kind.MAW_OPEN if fposmod(_time * (0.5 + 1.4 * ask) + k * 0.37, 1.0) < 0.22 + 0.3 * ask else Kind.MAW
			if ask > 0.7:
				way = _toward_mate(m, way)
				if kind == Kind.MAW:
					kind = Kind.MAW_LICK
			_put_maw(base + _facing.y * 0.1 * ask, way, 0.34 + 0.24 * ask, kind)
		if sights.fourth_ready.get(m, false) and not sights.nets.any(func(net: Array) -> bool: return net[0] == m):
			_put(bodies[m][0], 0.0, tall + 0.62 + 0.04 * sin(_time * 2.0), Vector2(0.5, 0.42), 0.0, Kind.TEETH, Color.WHITE, false, 0.28)


func _toward_mate(m: int, else_way: Vector2) -> Vector2:
	var best: float = INF
	var way: Vector2 = else_way
	for mate: int in bodies:
		var apart: Vector2 = bodies[mate][0] - bodies[m][0]
		if mate != m and apart.length_squared() < best and apart.length_squared() > 0.01:
			best = apart.length_squared()
			way = Vector2(Vector3(apart.x, 0.0, apart.y).dot(_facing.x), 0.15 * apart.length()).normalized()
	return way


# La rete: le braccia stese a terra a ventaglio, tre fili che le legano, e sopra di lei quanti ne tiene su quanti.
func _draw_nets() -> void:
	for net: Array in sights.nets:
		var from: Vector2 = net[1]
		var way: Vector2 = net[2]
		var half: float = net[3]
		var left: float = clampf(net[5], 0.0, 1.0)
		var out: float = clampf((1.0 - left) / NET_OPENS, 0.0, 1.0)
		out = 1.0 - (1.0 - out) * (1.0 - out)
		var reach: float = (net[4] as float) * maxf(out, 0.1)
		var beat: float = 1.0 + 0.1 * sin(_time * 4.0)
		for n: int in NET_ARMS:
			var angle: float = lerpf(-half, half, n / (NET_ARMS - 1.0))
			var pieces: int = maxi(roundi(reach / 0.62), 3)
			var last: Vector2 = from
			for k: int in pieces:
				var part: float = (k + 1.0) / pieces
				var spot: Vector2 = from + way.rotated(angle + 0.05 * sin(_time * 3.0 + n * 1.7 + part * 5.0)) * reach * part
				var thick: float = 0.35 * (1.1 - 0.5 * part)
				_put_flat((last + spot) * 0.5, last.direction_to(spot), Vector2(last.distance_to(spot) * 1.1, thick), Kind.ARM if part < 0.66 else Kind.ARM_THIN, 0.03 + 0.002 * n)
				last = spot
			_put_flat(last, way.rotated(angle), 0.62 * Vector2.ONE, Kind.CURL, 0.05)
		for ring: float in NET_RINGS:
			var radius: float = reach * ring
			var parts: int = maxi(ceili(half * 2.0 * radius / 0.5), 10)
			var last: Vector2 = from + way.rotated(-half) * radius
			for k: int in parts:
				var share: float = (k + 1.0) / parts
				# Fra un braccio e l'altro il filo rientra, teso come in una ragnatela.
				var bay: float = absf(sin(PI * share * (NET_ARMS - 1.0)))
				var spot: Vector2 = from + way.rotated(lerpf(-half, half, share)) * radius * (1.0 - 0.07 * bay)
				_put_flat((last + spot) * 0.5, last.direction_to(spot), Vector2(last.distance_to(spot) * 1.12, (0.19 if ring >= 1.0 else 0.11) * beat), Kind.THREAD, 0.01, PINK * _dim(left), true)
				last = spot
		_put_count(net[0], net[1], net[6], net[7])


func _dim(left: float) -> Color:
	return Color(0.55, 0.55, 0.55) if left < LAST_SHARE and fposmod(_time * 4.0, 1.0) < 0.35 else Color.WHITE


func _put_count(m: int, at: Vector2, held: int, most: int) -> void:
	var tall: float = bodies[m][2] if bodies.has(m) else 1.4
	var size: float = BEAD_SIZE if most <= 10 else BEAD_SIZE * 0.8
	var rows: int = ceili(most / 10.0)
	var each: int = ceili(most / float(maxi(rows, 1)))
	for k: int in most:
		var row: int = k / each
		var many: int = mini(each, most - row * each)
		var aside: float = (k - row * each - (many - 1) * 0.5) * size * 1.02
		_put(at, 0.0, tall + 0.5 + (rows - 1 - row) * size * 1.05, size * (1.0 if k < held else 0.8) * Vector2.ONE, 0.0, (Kind.BEAD_FULL if held >= most else Kind.BEAD) if k < held else Kind.SLOT, Color.WHITE, false, 0.3, aside)


# Un morso: due file di denti che si chiudono. Quelli grossi hanno tutta la bocca, in fondo al suo braccio, ogni volta da
# un'altra parte e più grande.
func _draw_bites() -> void:
	for snap: Array in _snaps:
		var gone: float = (snap[-1] as float) / SNAP_SECONDS
		_put_bite(snap[2], 0.55, 0.62, gone)
	for big: Array in _bigs:
		var gone: float = (big[-1] as float) / BIG_SECONDS
		var mouth: int = big[1]
		var size: float = [1.15, 1.45, 1.9][clampi(mouth, 0, 2)]
		var side: float = -1.0 if mouth % 2 == 0 else 1.0
		var back: float = smoothstep(0.45, 1.0, gone)
		var where: Vector3 = TerrainData.ground(terrain, big[2], 0.0) + _facing.y * (0.75 + 0.9 * back) + _facing.x * side * (0.28 * size + 1.1 * back) + _facing.z * 0.5
		if bodies.has(big[0]):
			_put_arm(_chest(big[0]), where + _facing.x * side * size * 0.3 + _facing.y * size * 0.1, ARM_THICK * 1.2, 1.1, 0.7)
		_put_maw(where, Vector2(-side, -0.25 - 0.3 * (1.0 - back)), size * clampf((1.0 - gone) / 0.25, 0.0, 1.0), Kind.MAW_OPEN if gone < 0.12 else Kind.MAW)
		_put_ring(big[2], size * (0.5 + 0.6 * gone), 0.12 * (1.0 - gone), PINK)


func _put_bite(at: Vector2, up: float, size: float, gone: float) -> void:
	if gone >= 1.0:
		return
	var open: float = size * (0.62 - 0.44 * minf(gone / 0.3, 1.0)) + 0.2 * size * smoothstep(0.55, 1.0, gone)
	var big: float = size * clampf((1.0 - gone) / 0.35, 0.0, 1.0)
	_put(at, 0.0, up + open, big * Vector2.ONE, 0.0, Kind.TEETH, Color.WHITE, false, 0.56)
	_put(at, 0.0, up - open, Vector2(big, -big), 0.0, Kind.TEETH, Color.WHITE, false, 0.57)


# La quarta bocca: un sorriso enorme che si apre attorno a lei e si chiude; chi lo vede scappa, fin lì.
func _draw_gulps() -> void:
	for gulp: Array in _gulps:
		var gone: float = (gulp[-1] as float) / GULP_SECONDS
		_put_bite(gulp[1], 0.9, 2.3, gone)
		_put_ring(gulp[1], (gulp[2] as float) * (1.0 - (1.0 - gone) * (1.0 - gone)), 0.2 * (1.0 - gone) + 0.03, PINK)


# Il morsetto a un compagno: una bocca fa capolino, gnam, si lecca i baffi e sparisce; gli resta un cerotto.
func _draw_nibbles() -> void:
	for nibble: Array in _nibbles:
		if not bodies.has(nibble[2]):
			continue
		var age: float = nibble[-1]
		var at: Vector2 = bodies[nibble[2]][0]
		var tall: float = bodies[nibble[2]][2]
		var side: float = 1.0
		if bodies.has(nibble[0]):
			side = signf(Vector3(bodies[nibble[0]][0].x - at.x, 0.0, bodies[nibble[0]][0].y - at.y).dot(_facing.x) + 0.001)
		var base: Vector3 = TerrainData.ground(terrain, at, 0.0) + _facing.y * tall * 0.72 + _facing.z * 0.36
		if age < 0.95:
			var far: float = 0.62 - 0.3 * sin(PI * clampf(age / 0.24, 0.0, 1.0)) + 0.5 * smoothstep(0.75, 0.95, age)
			var kind: int = Kind.MAW_OPEN if age < 0.12 else (Kind.MAW if age < 0.34 else (Kind.MAW_LICK if fposmod(age * 7.0, 1.0) < 0.6 else Kind.MAW))
			_put_maw(base + _facing.x * side * tall * far + _facing.y * 0.05 * sin(age * 30.0), Vector2(-side, -0.1), 0.56 * clampf((0.95 - age) / 0.12, 0.0, 1.0), kind)
		if age > 0.16:
			var pop: float = 1.0 + 0.5 * maxf(1.0 - (age - 0.16) / 0.12, 0.0)
			_place(base + _facing.x * side * tall * 0.16 + _facing.y * tall * 0.1, 0.4 * pop * clampf((NIBBLE_SECONDS - age) / 0.2, 0.0, 1.0) * Vector2.ONE, 0.0, Kind.PLASTER)


# I regali: un cuore, una goccia di Focus o un orologio che vola da chi è stato morso a chi lo riceve.
func _draw_gifts() -> void:
	for gift: Array in _gifts:
		var whom: int = gift[3]
		var to: Vector3
		if whom == TechniqueData.ALLY_TAMER:
			to = TerrainData.ground(terrain, tamer, tamer_tall * 0.6)
		elif bodies.has(whom):
			to = _chest(whom)
		else:
			continue
		var from: Vector3 = TerrainData.ground(terrain, gift[2], 0.7)
		var gone: float = (gift[-1] as float) / GIFT_SECONDS
		var part: float = smoothstep(0.0, 0.82, gone)
		var which: int = clampi(gift[1], 0, 2)
		var kind: int = [Kind.HEART, Kind.DROP, Kind.CLOCK][which]
		var color: Color = [Color(1.0, 0.4, 0.46), Color(0.4, 0.74, 1.0), Color(0.6, 0.86, 0.36)][which]
		var size: float = 0.52 + 0.1 * minf((gift[4] as float) - 1.0, 4.0)
		var at: Vector3 = _over(from, to, part)
		var back: Vector3 = _over(from, to, maxf(part - 0.2, 0.0))
		if back.distance_to(at) > 0.05:
			_put_piece(back, at, size * 0.6, Kind.TRAIL, color, true)
		var swell: float = 1.0 + 0.7 * smoothstep(0.82, 0.9, gone)
		_place(at + _facing.z * 0.4, size * swell * clampf((1.0 - gone) / 0.1, 0.0, 1.0) * Vector2.ONE, 0.0, kind)


func _over(from: Vector3, to: Vector3, part: float) -> Vector3:
	return from.lerp(to, part) + Vector3.UP * 4.4 * part * (1.0 - part)


# --- Come si posano --------------------------------------------------------------------------

func _put_ring(at: Vector2, radius: float, thick: float, color: Color) -> void:
	if radius < 0.15:
		return
	var parts: int = clampi(roundi(TAU * radius / 0.5), 8, 48)
	for k: int in parts:
		var out: Vector2 = Vector2.from_angle(TAU * k / parts)
		_put_flat(at + out * radius, out.orthogonal(), Vector2(TAU * radius / parts * 1.06, thick), Kind.THREAD, 0.02, color, true)


# Una scossa fra due punti: due pose che si alternano in fretta.
func _put_zap(from: Vector3, to: Vector3, thick: float) -> void:
	var pieces: int = clampi(roundi(from.distance_to(to) / 0.7), 1, 14)
	var beat: int = floori(_time * 20.0)
	for k: int in pieces:
		_put_piece(from.lerp(to, k / float(pieces)), from.lerp(to, (k + 1.0) / pieces), thick, Kind.ZAP if (beat + k) % 2 == 0 else Kind.ZAP_LATE)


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
func _put_piece(from: Vector3, to: Vector3, thick: float, kind: int, color: Color = Color.WHITE, dyed: bool = false) -> void:
	var along: Vector3 = to - from
	var up: Vector3 = _facing.z.cross(along)
	if _count >= MOST or thick <= 0.01 or up.length_squared() < 0.000001:
		return
	_write(Transform3D(Basis(along * 1.08, up.normalized() * thick, _facing.z), (from + to) * 0.5 + _facing.z * 0.1), kind, color, dyed)


# Un segno rivolto alla telecamera: lift = quanto è staccato da terra, up = quanto in alto e aside = quanto di lato
# lungo il disegno, near = quanto più vicino a chi guarda.
func _put(at: Vector2, lift: float, up: float, size: Vector2, roll: float, kind: int, color: Color = Color.WHITE, dyed: bool = false, near: float = 0.14, aside: float = 0.0) -> void:
	_place(TerrainData.ground(terrain, at, lift) + _facing.y * up + _facing.x * aside + _facing.z * near, size, roll, kind, color, dyed)


# Una misura sotto zero specchia il disegno.
func _place(where: Vector3, size: Vector2, roll: float, kind: int, color: Color = Color.WHITE, dyed: bool = false) -> void:
	if _count >= MOST or absf(size.x) <= 0.01 or absf(size.y) <= 0.01:
		return
	_write(Transform3D(_facing * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3(size.x, size.y, 1.0)), where), kind, color, dyed)


func _write(where: Transform3D, kind: int, color: Color, dyed: bool) -> void:
	multimesh.set_instance_transform(_count, where)
	multimesh.set_instance_color(_count, color)
	multimesh.set_instance_custom_data(_count, Color(kind, 1.0 if dyed else 0.0, 0.0, 0.0))
	_count += 1
