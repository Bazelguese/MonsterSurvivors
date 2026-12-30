class_name BellView
extends MultiMeshInstance3D
## I segni del decimo gruppo di mostri nuovi: le punture e i fori della vespa, con la luce che esce dalla parte
## opposta a chi spara, e chi è menato per il naso; i pezzi della planaria (planarie vere, in piccolo) e i cordoni
## che legano i nemici; la gola piena della fregata, le braci che le cadono e i colpi rubati; la campana del ragno
## palombaro, i fili che lancia e l'onda quando si rompe.
## Un solo disegno per i segni, col tempo del gioco; qui non ci sono conti di gioco.
## Disegni: tools/sign_sprites.py. Lo riempie la Squadra.

const SHEET: Texture2D = preload("res://art/rig/bells.png")
const DOME_SHEET: Texture2D = preload("res://art/rig/bell_dome.png")
const SHADER: Shader = preload("res://shaders/bout_sign.gdshader")
enum Kind {
	PRICK, HOLE, HOLE_LIT, RAY, CHEVRON, RING, CORD, ROPE, ROPE_TIP, LUMP, SAC, GEM, GEM_NEXT, EMBER, EMBER_LATE, LOOT, LOOT_TRAIL,
	SILK, LASSO, CREST, SLOT, BEAD, BEAD_FULL, BAR, LIFE, SHADE, ARC, LEFT,
}
const KINDS: int = 28
const MOST: int = 1536
const GROUND_LIFT: float = 0.07
## Nell'ultima parte del suo tempo quello che finisce si assottiglia.
const LAST_SHARE: float = 0.2

## Il foro: quanto è grande su un nemico alto uno, quanto è lunga la luce che ne esce.
const HOLE_SIZE: float = 0.52
const PRICK_SIZE: float = 0.17
const RAY_LONG: float = 1.5
const CHEVRON_GAP: float = 1.1
const CHEVRON_SPEED: float = 4.5
const CORD_REACH: float = 4.0

## I pezzi: quanto sono piccoli, e la barretta della vita con sotto il tempo che resta.
const PIECE_SHARE: float = 0.7
const BAR_SIZE: Vector2 = Vector2(0.62, 0.17)
const FLASH_SECONDS: float = 0.16
const HURRY_SECONDS: float = 3.0

const ROPE_PIECES: int = 7
const ROPE_THICK: float = 0.34
const ROPE_HIGH: float = 0.5

const EMBER_SECONDS: float = 0.55
const LOOT_SECONDS: float = 0.5
const NET_SECONDS: float = 0.42
const WAVE_SECONDS: float = 0.5

## La campana: il disegno è largo 96 pixel e lei 88, alta 52, vista
## dall'alto come dalla partita; il centro del suo cerchio è a 58 dall'alto.
const DOME_KINDS: int = 12
const DOME_PIXELS: float = 96.0
const DOME_HALF: float = 44.0
const DOME_FOOT: float = 58.0
const DOME_TALL: float = 52.0
## Una campana più larga di così usa il disegno basso: alta in proporzione coprirebbe mezza battaglia.
const DOME_WIDE: float = 2.3
const DOME_LOW_TALL: float = 32.0
## Quanto sta avanti verso chi guarda, in raggi: se no l'orlo davanti finirebbe sotto terra.
const DOME_NEAR: float = 0.85
const DOMES_MOST: int = 12
const ARC_PIECES: int = 28
const BEAD_SIZE: float = 0.3

var terrain: TerrainData
## Da dove partirebbe adesso un colpo: dal mostro che si guarda nel Focus, se no dal domatore.
var shooter: Vector2 = Vector2.ZERO
## Per mostro: [dove, a che altezza ha il petto, quanto è alto]. Solo chi è in piedi.
var bodies: Dictionary[int, Array] = {}
## [dove, quanto è alto, quanto manca (1 = forato), di chi, quante mosse regge, menato per il naso, nella mira, quanto lontano esce il colpo]
var holes: Array[Array] = []
## [dove sono, quanto manca (1 = appena fatto), di chi]
var ties: Array[Array] = []
## [dov'è la gola nel mondo, quanto è alto lui, i colori dal più vecchio]
var throats: Array[Array] = []
## [di chi, dove, raggio, quanti dentro, quanti ne tiene, quanto manca]
var bells: Array[Array] = []

## Le cose che durano un attimo: ognuna finisce col suo tempo.
var _embers: Array[Array] = []
var _loot: Array[Array] = []
var _nets: Array[Array] = []
var _waves: Array[Array] = []
var _pieces: Dictionary[int, PieceBody] = {}
var _domes: MultiMesh
var _facing: Basis = Basis.IDENTITY
var _time: float = 0.0
var _count: int = 0
var _tilt: float = 0.0
var _turn: float = 0.0


## Un pezzo della planaria: il suo corpo vero, in piccolo.
class PieceBody:
	var sprite: Sprite3D
	var bones: FieldBones
	var at: Vector2 = Vector2.ZERO
	var tall: float = 1.0
	var life: float = 1.0
	var left: float = 1.0
	var seconds: float = 0.0
	var wait: float = 0.0
	var way: Vector2 = Vector2.RIGHT
	var moved: float = 0.0
	var flash: float = 0.0
	var is_fresh: bool = true
	var faces_right: bool = false


func _init() -> void:
	name = "BellView"
	multimesh = _new_mesh(MOST)
	material_override = _new_look(SHEET, KINDS)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1000.0
	_domes = _new_mesh(DOMES_MOST)
	var dome_view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	dome_view.name = "Domes"
	dome_view.multimesh = _domes
	dome_view.material_override = _new_look(DOME_SHEET, DOME_KINDS)
	dome_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome_view.extra_cull_margin = 1000.0
	add_child(dome_view)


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


## Quanti segni, quante campane e quanti pezzi si vedono adesso (per le prove).
func shown() -> int:
	return multimesh.visible_instance_count


func domes_shown() -> int:
	return _domes.visible_instance_count


func pieces_shown() -> int:
	return _pieces.size()


## Quanti colpi rubati stanno volando dalla fregata.
func loot_shown() -> int:
	return _loot.size()


## Una brace dell'elemento di quel colore cade dalla gola (from, nel mondo) in quel punto.
func drop_ember(from: Vector3, at: Vector2, color: Color) -> void:
	_embers.append([from, at, color, 0.0])


## Il colpo strappato a un élite vola dal suo posto a chi l'ha rubato.
func fly_loot(monster: int, from: Vector2) -> void:
	_loot.append([monster, from, 0.0])


## Il ragno lancia il filo su qualcuno e lo tira.
func throw_net(monster: int, at: Vector2) -> void:
	_nets.append([monster, at, 0.0])


## La campana si è rotta: l'onda corre fino a radius.
func break_wave(at: Vector2, radius: float) -> void:
	_waves.append([at, radius, 0.0])


## Dice quali pezzi ci sono: [numero, dove, verso dove guarda, vita 0-1, parte del tempo che resta, secondi che
## restano, fra quanto attacca, disegno, corpo a ossa (o null), quanto è alta lei, se è disegnata rivolta a destra].
func set_pieces(told: Array[Array], bones_config: FieldBonesConfig) -> void:
	var here: Dictionary[int, bool] = {}
	for one: Array in told:
		here[one[0]] = true
		var piece: PieceBody = _pieces.get(one[0])
		if piece == null:
			piece = _new_piece(one, bones_config)
			_pieces[one[0]] = piece
		piece.moved = piece.at.distance_to(one[1])
		piece.at = one[1]
		piece.way = one[2]
		if (one[3] as float) < piece.life - 0.001:
			piece.flash = FLASH_SECONDS
			if piece.bones != null:
				piece.bones.hurt()
		piece.life = one[3]
		piece.left = one[4]
		piece.seconds = one[5]
		# Ha appena attaccato: il conto è ripartito.
		if not piece.is_fresh and (one[6] as float) > piece.wait + 0.2 and piece.bones != null:
			piece.bones.act("hit", bones_config.strike_seconds)
		piece.wait = one[6]
		piece.is_fresh = false
	for id: int in _pieces.keys():
		if not here.has(id):
			_pieces[id].sprite.queue_free()
			_pieces.erase(id)


func _new_piece(one: Array, bones_config: FieldBonesConfig) -> PieceBody:
	var piece: PieceBody = PieceBody.new()
	var texture: Texture2D = one[7]
	piece.at = one[1]
	piece.tall = (one[9] as float) * PIECE_SHARE
	piece.faces_right = one[10]
	piece.sprite = Sprite3D.new()
	piece.sprite.name = "Piece%d" % (one[0] as int)
	piece.sprite.texture = texture
	piece.sprite.pixel_size = piece.tall / texture.get_height()
	piece.sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	piece.sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	piece.sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece.sprite)
	if one[8] != null and bones_config != null:
		piece.sprite.layers = 0
		piece.bones = FieldBones.new()
		piece.bones.setup(one[8], piece.sprite, piece.faces_right, piece.tall, bones_config, null, one[0])
	return piece


## hidden = figure in posa, o una scena: non si vede niente.
func advance(sim_delta: float, hidden: bool, tilt: float, turn: float) -> void:
	_time += sim_delta
	_tilt = tilt
	_turn = turn
	_count = 0
	_domes.visible_instance_count = 0
	_age(_embers, 3, sim_delta, EMBER_SECONDS)
	_age(_loot, 2, sim_delta, LOOT_SECONDS)
	_age(_nets, 2, sim_delta, NET_SECONDS)
	_age(_waves, 2, sim_delta, WAVE_SECONDS)
	_facing = CameraConfig.sprite_basis(tilt, turn)
	for id: int in _pieces:
		_pieces[id].sprite.visible = not hidden
	if hidden:
		for list: Array[Array] in [_embers, _loot, _nets, _waves] as Array[Array]:
			list.clear()
	else:
		# Prima le cose stese a terra, poi quelle in piedi, in fondo quelle addosso ai nemici.
		_draw_rays()
		_draw_bells()
		_draw_waves()
		_draw_pieces(sim_delta)
		_draw_ties()
		_draw_holes()
		_draw_throats()
		_draw_nets()
		_draw_flights()
	multimesh.visible_instance_count = _count


func _age(bursts: Array[Array], slot: int, sim_delta: float, seconds: float) -> void:
	for k: int in range(bursts.size() - 1, -1, -1):
		bursts[k][slot] = (bursts[k][slot] as float) + sim_delta
		if bursts[k][slot] >= seconds:
			bursts.remove_at(k)


func _left(part: float) -> float:
	return clampf(part / LAST_SHARE, 0.0, 1.0)


# --- La vespa ---------------------------------------------------------------------

# La luce che esce dal foro, stesa a terra dalla parte opposta a chi spara: è da lì che uscirebbe un colpo. Chi è
# nella mira ha tutta la strada, con le frecce che corrono.
func _draw_rays() -> void:
	for hole: Array in holes:
		if (hole[2] as float) < 1.0:
			continue
		var at: Vector2 = hole[0]
		var tall: float = hole[1]
		var way: Vector2 = shooter.direction_to(at) if shooter.distance_squared_to(at) > 0.0001 else Vector2.RIGHT
		if not hole[6]:
			var long: float = RAY_LONG * (0.8 + 0.3 * tall) * (1.0 + 0.06 * sin(_time * 5.0 + at.x))
			_put_flat(at + way * (long * 0.5 + tall * 0.16), way, Vector2(long, 0.95), Kind.RAY)
			continue
		var whole: float = (hole[7] as float) + tall * 0.3
		var pieces: int = maxi(ceili(whole / 1.6), 1)
		var step: float = whole / pieces
		for k: int in pieces:
			_put_flat(at + way * step * (k + 0.5), way, Vector2(step * 1.02, 0.55), Kind.SILK if k < pieces - 1 else Kind.RAY, 0.01)
		var head: float = fposmod(_time * CHEVRON_SPEED, CHEVRON_GAP)
		while head < whole:
			var near: float = minf(clampf(head / 0.6, 0.0, 1.0), clampf((whole - head) / 0.4, 0.0, 1.0))
			_put_flat(at + way * head, way, Vector2(0.62, 0.7) * near, Kind.CHEVRON, 0.04)
			head += CHEVRON_GAP


func _draw_holes() -> void:
	for hole: Array in holes:
		var at: Vector2 = hole[0]
		var tall: float = hole[1]
		var part: float = hole[2]
		var size: float = clampf(0.55 + 0.45 * tall, 0.85, 1.7)
		if hole[5]:
			_draw_led(at, tall, hole[3])
		if part < 1.0:
			# Le punture: una alla volta, attorno al punto dove si aprirà.
			var many: int = clampi(ceili(part * 6.0 - 0.01), 1, 5)
			for k: int in many:
				var angle: float = -PI * 0.5 + TAU * k / 5.0
				_put(at, 0.0, tall * 0.5 + sin(-angle) * 0.15 * size, PRICK_SIZE * size * Vector2.ONE, 0.0, Kind.PRICK, Color.WHITE, false, 0.26, cos(angle) * 0.17 * size)
			continue
		var glint: float = 0.5 + 0.5 * sin(_time * 7.0 + at.x * 1.3)
		var lit: bool = hole[6] or glint > 0.8
		_put(at, 0.0, tall * 0.5, HOLE_SIZE * size * (1.0 + (0.16 * glint if hole[6] else 0.0)) * Vector2.ONE, 0.0, Kind.HOLE_LIT if lit else Kind.HOLE, Color.WHITE, false, 0.28)
		# Quante mosse regge ancora, se è più d'una.
		var uses: int = hole[4]
		if uses > 1:
			for k: int in uses:
				_put(at, 0.0, tall * 0.5 - 0.34 * size, 0.15 * size * Vector2.ONE, 0.0, Kind.BEAD_FULL, Color.WHITE, false, 0.29, (k - (uses - 1) * 0.5) * 0.16 * size)


# Menato per il naso: l'anello d'acciaio in faccia e il filo teso verso chi lo mena.
func _draw_led(at: Vector2, tall: float, monster: int) -> void:
	var up: float = tall * 0.68
	var size: float = 0.42 * clampf(0.6 + 0.4 * tall, 0.9, 1.6)
	var nose: Vector3 = TerrainData.ground(terrain, at, 0.0) + _facing.y * (up - size * 0.35) + _facing.z * 0.24
	if bodies.has(monster):
		var hand: Vector3 = TerrainData.ground(terrain, bodies[monster][0], bodies[monster][1])
		var long: float = nose.distance_to(hand)
		var end: Vector3 = nose.lerp(hand, minf(CORD_REACH / maxf(long, 0.01), 1.0))
		_put_strand(nose, end, 6, 0.3, 0.12 + 0.08 * sin(_time * 6.0), Kind.CORD, long > CORD_REACH)
	_put(at, 0.0, up, size * Vector2.ONE, 0.16 * sin(_time * 8.0), Kind.RING, Color.WHITE, false, 0.27)


# --- La planaria --------------------------------------------------------------------

func _draw_pieces(sim_delta: float) -> void:
	for id: int in _pieces:
		var piece: PieceBody = _pieces[id]
		var ground: Vector3 = TerrainData.ground(terrain, piece.at, 0.0)
		piece.sprite.global_transform = Transform3D(_facing, ground + _facing.y * piece.tall * 0.5)
		var side: float = piece.way.dot(CameraConfig.turn_ground(Vector2.RIGHT, _turn))
		if absf(side) > 0.12:
			piece.sprite.flip_h = (side > 0.0) != piece.faces_right
		piece.flash = maxf(piece.flash - sim_delta, 0.0)
		# Sta per tornare da lei: lampeggia.
		var hurry: bool = piece.seconds < HURRY_SECONDS and piece.seconds > 0.0 and fposmod(piece.seconds * 3.0, 1.0) < 0.4
		piece.sprite.modulate = Color(2.2, 2.2, 2.2) if piece.flash > 0.0 or hurry else Color.WHITE
		if piece.bones != null:
			piece.bones.advance(piece.moved, false, false, sim_delta)
			piece.bones.follow(null)
		_put_flat(piece.at, Vector2.RIGHT, piece.tall * 0.62 * Vector2(1.0, 0.8), Kind.SHADE, -0.02)
		var up: float = piece.tall * 1.02 + 0.12
		_put(piece.at, 0.0, up, BAR_SIZE + Vector2(0.06, 0.05), 0.0, Kind.BAR, Color.WHITE, false, 0.2)
		_put_share(piece.at, up + 0.03, BAR_SIZE.x, BAR_SIZE.y * 0.62, piece.life, Kind.LIFE)
		_put_share(piece.at, up - BAR_SIZE.y * 0.42, BAR_SIZE.x, 0.05, clampf(piece.left, 0.0, 1.0), Kind.LEFT)


func _put_share(at: Vector2, up: float, wide: float, tall: float, share: float, kind: int) -> void:
	_put(at, 0.0, up, Vector2(wide * share, tall), 0.0, kind, Color.WHITE, false, 0.22, -wide * 0.5 * (1.0 - share))


# I cordoni di carne: da un nemico al più vicino, molli in mezzo, con un grumo che ci corre dentro.
func _draw_ties() -> void:
	for tie: Array in ties:
		var spots: PackedVector2Array = tie[0]
		var left: float = _left(tie[1])
		for link: Vector2i in _links(spots):
			var from: Vector3 = TerrainData.ground(terrain, spots[link.x], ROPE_HIGH)
			var to: Vector3 = TerrainData.ground(terrain, spots[link.y], ROPE_HIGH)
			var beat: float = maxf(sin(_time * 4.5 + link.x), 0.0)
			var thick: float = ROPE_THICK * (0.35 + 0.65 * left) * (1.0 + 0.14 * beat)
			_put_strand(from, to, ROPE_PIECES, thick, 0.16 + 0.05 * sin(_time * 3.0 + link.y), Kind.ROPE)
			var run: float = fposmod(_time * 0.9 + link.x * 0.37, 1.0)
			_place(from.lerp(to, run) + Vector3.DOWN * 0.64 * run * (1.0 - run) + _facing.z * 0.14, thick * 1.35 * Vector2.ONE, 0.0, Kind.LUMP)
			for end: Vector3 in [from, to] as Array[Vector3]:
				_place(end + _facing.z * 0.2, thick * 1.5 * Vector2.ONE, 0.0, Kind.LUMP)


# Chi si lega a chi: ognuno al più vicino di quelli già presi; con tre o più si chiude il giro.
func _links(spots: PackedVector2Array) -> Array[Vector2i]:
	var links: Array[Vector2i] = []
	var last: int = 0
	var open: PackedInt32Array = PackedInt32Array(range(1, spots.size()))
	while not open.is_empty():
		var best: int = 0
		for k: int in open.size():
			if spots[open[k]].distance_squared_to(spots[last]) < spots[open[best]].distance_squared_to(spots[last]):
				best = k
		links.append(Vector2i(last, open[best]))
		last = open[best]
		open.remove_at(best)
	return links


# --- La fregata -----------------------------------------------------------------------

# La gola: più ne tiene più è gonfia, del colore del più vecchio; sopra, una gemma per elemento, il più vecchio per
# primo con l'orlo bianco.
func _draw_throats() -> void:
	for throat: Array in throats:
		var colors: PackedColorArray = throat[2]
		if colors.is_empty():
			continue
		var where: Vector3 = throat[0]
		var tall: float = throat[1]
		var beat: float = 1.0 + 0.05 * sin(_time * 6.0)
		var size: float = tall * (0.15 + 0.045 * colors.size()) * beat
		_place(where + _facing.z * 0.1, size * Vector2(1.0, 1.0 + 0.05 * sin(_time * 6.0 + 1.0)), 0.0, Kind.SAC, colors[0], true)
		var gem: float = 0.48
		for k: int in colors.size():
			var aside: float = (k - (colors.size() - 1) * 0.5) * gem * 0.98
			var lift: float = tall * 0.62 + 0.22 - absf(aside) * 0.18 + 0.03 * sin(_time * 3.4 + k)
			_place(where + _facing.y * lift + _facing.x * aside + _facing.z * 0.3, gem * (1.12 if k == 0 else 0.94) * Vector2.ONE, 0.0, Kind.GEM_NEXT if k == 0 else Kind.GEM, colors[k], true)


func _draw_flights() -> void:
	for ember: Array in _embers:
		var from: Vector3 = ember[0]
		var to: Vector3 = TerrainData.ground(terrain, ember[1], 0.12)
		var gone: float = (ember[3] as float) / EMBER_SECONDS
		var part: float = minf(gone / 0.6, 1.0)
		if part < 1.0:
			var at: Vector3 = from.lerp(to, part) + Vector3.UP * 2.0 * part * (1.0 - part)
			_place(at + _facing.z * 0.2, Vector2(0.46, 0.6), 0.0, Kind.EMBER, ember[2], true)
			_place(at.lerp(from, 0.16) + _facing.z * 0.18, Vector2(0.28, 0.36), 0.0, Kind.EMBER, ember[2], true)
		else:
			_put_flat(ember[1], Vector2.RIGHT, (0.7 + 1.6 * (gone - 0.6)) * Vector2.ONE, Kind.EMBER_LATE, 0.0, ember[2], true)
	for loot: Array in _loot:
		if not bodies.has(loot[0]):
			continue
		var from: Vector3 = TerrainData.ground(terrain, loot[1], 1.1)
		var to: Vector3 = TerrainData.ground(terrain, bodies[loot[0]][0], bodies[loot[0]][1])
		var gone: float = (loot[2] as float) / LOOT_SECONDS
		var part: float = smoothstep(0.12, 1.0, gone)
		var at: Vector3 = _over(from, to, part)
		var back: Vector3 = _over(from, to, maxf(part - 0.2, 0.0))
		if back.distance_to(at) > 0.05:
			_put_piece(back, at, 0.42, Kind.LOOT_TRAIL, Color.WHITE)
		_place(at + _facing.z * 0.3, (0.95 - 0.35 * part) * Vector2.ONE, _time * 11.0, Kind.LOOT)


func _over(from: Vector3, to: Vector3, part: float) -> Vector3:
	return from.lerp(to, part) + Vector3.UP * 5.0 * part * (1.0 - part)


# --- Il ragno palombaro ------------------------------------------------------------------

# La campana piantata: il cerchio a terra dice quanto tempo le resta, le perle sull'arco quanti ne ha dentro e quanti
# ne tiene. Piena, è più chiara e batte.
func _draw_bells() -> void:
	for bell: Array in bells:
		var at: Vector2 = bell[1]
		var radius: float = bell[2]
		var inside: int = bell[3]
		var most: int = maxi(bell[4], 1)
		var left: float = clampf(bell[5], 0.0, 1.0)
		var full: bool = inside >= most
		var arcs: int = ARC_PIECES
		var lit: int = ceili(left * arcs - 0.001)
		var step: float = TAU * radius / arcs
		for k: int in arcs:
			var angle: float = -PI * 0.5 + TAU * (k + 0.5) / arcs + _turn_radians()
			var spot: Vector2 = Vector2.from_angle(angle) * radius
			var on: bool = k < lit
			if on and left < 0.3 and fposmod(_time * 3.0, 1.0) < 0.35:
				on = false
			_put_flat(at + spot, spot.orthogonal().normalized(), Vector2(step * 0.92, 0.26 if on else 0.13), Kind.ARC, 0.0, Color.WHITE if on else Color(0.3, 0.42, 0.62))
		var swell: float = 1.0 + (0.035 * sin(_time * 9.0) if full else 0.012 * sin(_time * 2.4))
		_put_dome(at, radius * swell, full, radius > DOME_WIDE, 1.0 - 0.02 * sin(_time * 2.4))
		var top: float = (DOME_LOW_TALL if radius > DOME_WIDE else DOME_TALL) / DOME_HALF * radius
		for k: int in most:
			var share: float = 0.0 if most == 1 else (k / float(most - 1) - 0.5)
			var aside: float = share * minf(most * BEAD_SIZE * 1.02, radius * 1.9)
			var up: float = top + 0.34 - 0.5 * share * share * minf(most * 0.12, 1.4)
			var held: bool = k < inside
			var size: float = BEAD_SIZE * (1.0 if held else 0.86) * (1.0 + (0.16 * maxf(sin(_time * 9.0), 0.0) if full else 0.0))
			_put(at, 0.0, up, size * Vector2.ONE, 0.0, (Kind.BEAD_FULL if full else Kind.BEAD) if held else Kind.SLOT, Color.WHITE, false, 0.3, aside)


func _turn_radians() -> float:
	return -deg_to_rad(_turn)


# Da dove si guarda (senza telecamera, da lontano nel verso dei disegni).
func _eye(where: Vector3) -> Vector3:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	return camera.global_position if camera != null else where + _facing.z * 20.0


func _put_dome(at: Vector2, radius: float, full: bool, low: bool, tall: float) -> void:
	var slot: int = _domes.visible_instance_count
	if slot >= DOMES_MOST:
		return
	var side: float = radius * DOME_PIXELS / DOME_HALF
	var middle: float = (DOME_FOOT / DOME_PIXELS - 0.5) * side * tall
	var pose: int = posmod(floori(_time * 5.0), 3) + (3 if full else 0) + (6 if low else 0)
	# Si avvicina lungo lo sguardo e si stringe di altrettanto: sullo schermo resta sul suo cerchio.
	var where: Vector3 = TerrainData.ground(terrain, at, 0.06) + _facing.y * middle
	var eye: Vector3 = _eye(where)
	var share: float = 1.0 - radius * DOME_NEAR / maxf(eye.distance_to(where), radius * 2.0)
	_domes.set_instance_transform(slot, Transform3D(_facing * Basis.from_scale(Vector3(side * share, side * tall * share, 1.0)), eye.lerp(where, share)))
	_domes.set_instance_color(slot, Color.WHITE)
	_domes.set_instance_custom_data(slot, Color(pose, 0.0, 0.0, 0.0))
	_domes.visible_instance_count = slot + 1


# Il filo: parte, il cappio si chiude attorno a chi prende, poi si accorcia tirandolo.
func _draw_nets() -> void:
	for net: Array in _nets:
		if not bodies.has(net[0]):
			continue
		var gone: float = (net[2] as float) / NET_SECONDS
		var from: Vector3 = TerrainData.ground(terrain, bodies[net[0]][0], bodies[net[0]][1])
		var to: Vector3 = TerrainData.ground(terrain, net[1], 0.5)
		var reach: float = clampf(gone / 0.28, 0.0, 1.0)
		var tip: Vector3 = from.lerp(to, reach)
		_put_strand(from, tip, 8, 0.42, 0.5 * (1.0 - clampf((gone - 0.28) / 0.2, 0.0, 1.0)), Kind.SILK)
		var shut: float = clampf((gone - 0.2) / 0.25, 0.0, 1.0)
		var wide: float = lerpf(1.5, 0.72, shut)
		_place(tip + _facing.z * 0.25, wide * Vector2(1.0, 1.15), 0.0, Kind.LASSO)
		if shut >= 1.0:
			_place(tip + _facing.z * 0.26 + _facing.y * 0.2, wide * Vector2(0.94, 1.1), 0.0, Kind.LASSO)
			_place(tip + _facing.z * 0.26 - _facing.y * 0.18, wide * Vector2(0.94, 1.1), 0.0, Kind.LASSO)


# L'onda: un anello d'acqua che corre in fuori con la schiuma davanti, e gli spruzzi che gli saltano sopra.
func _draw_waves() -> void:
	for wave: Array in _waves:
		var at: Vector2 = wave[0]
		var gone: float = (wave[2] as float) / WAVE_SECONDS
		var radius: float = (wave[1] as float) * (0.25 + 0.75 * (1.0 - (1.0 - gone) * (1.0 - gone)))
		var deep: float = 1.5 * minf(minf(gone * 5.0 + 0.3, 1.0), clampf((1.0 - gone) / 0.35, 0.0, 1.0))
		var parts: int = clampi(roundi(TAU * radius / 0.9), 8, 40)
		for k: int in parts:
			var out: Vector2 = Vector2.from_angle(TAU * k / parts)
			_put_flat(at + out * (radius - deep * 0.3), out.rotated(-PI * 0.5), Vector2(TAU * radius / parts * 1.06, deep), Kind.CREST, 0.02)
			if k % 2 == 0:
				var hop: float = 0.15 + 0.7 * sin(PI * minf(gone * 1.15, 1.0)) * (0.7 + 0.3 * sin(k * 2.1))
				_put(at + out * radius, hop, 0.0, (0.3 - 0.16 * gone) * Vector2.ONE, 0.0, Kind.BEAD)


# --- Come si posano ------------------------------------------------------------------------

# Tratti in fila fra due punti del mondo, che pendono in mezzo; ends = l'ultimo tratto si assottiglia.
func _put_strand(from: Vector3, to: Vector3, pieces: int, thick: float, sag: float, kind: int, ends: bool = false) -> void:
	var last: Vector3 = from
	for k: int in pieces:
		var part: float = (k + 1.0) / pieces
		var next: Vector3 = from.lerp(to, part) + Vector3.DOWN * sag * 4.0 * part * (1.0 - part)
		_put_piece(last, next, thick * ((1.0 - part * 0.8) if ends else 1.0), kind, Color.WHITE)
		last = next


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
func _put_piece(from: Vector3, to: Vector3, thick: float, kind: int, color: Color) -> void:
	var along: Vector3 = to - from
	var up: Vector3 = _facing.z.cross(along)
	if _count >= MOST or thick <= 0.01 or up.length_squared() < 0.000001:
		return
	_write(Transform3D(Basis(along * 1.06, up.normalized() * thick, _facing.z), (from + to) * 0.5 + _facing.z * 0.1), kind, color, false)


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
