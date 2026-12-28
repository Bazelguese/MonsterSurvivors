class_name HudStrip
extends Control
## La squadra, in basso a sinistra (smalto; dal passo S2b lo schermo "respira"). A riposo di ogni mostro ci
## sono il muso su un rombo coi raggi del suo elemento e il filo della vita. Il rombo è acceso dal basso
## quanto è piena la sua meccanica (ardore, fame, batteria...). Una mossa in ricarica è una gemma sul bordo
## del rombo, che si riempie: nessuna gemma = tutto pronto. Chi è ferito grave o a terra cresce, e compare il
## numero. Con l'All-Out pronto i musi si caricano di luce (set_charged). L'ordine è quello dei tasti; tasti, nomi, livelli, secondi e numeri stanno nella scheda di Tab.
## Solo disegno: i dati glieli dà l'HUD con set_cards. Tempo reale.

const TURN: float = -0.05
## Quanto si rimpicciolisce mentre si sceglie (carte, patto, cimeli).
const SMALL: float = 0.55
const LEFT: float = 20.0
const GAP: float = 30.0
## Il centro del rombo, dal fondo dello schermo, e il suo raggio: a riposo e cresciuto.
const UP: Vector2 = Vector2(92.0, 104.0)
const RADIUS: Vector2 = Vector2(75.0, 94.0)
const RIM: float = 12.0
const FACE_WIDTH: Vector2 = Vector2(100.0, 144.0)
## Quanto può essere alto un muso, in parti della sua larghezza, e quanto il suo fondo sta sotto il centro.
const FACE_TALLEST: float = 1.2
## Di un disegno si vede anche quello che continua attorno al muso, finché riempie il rombo; fuori esce solo
## in alto e davanti, di questo tanto.
const FACE_AROUND: float = 1.6
const FACE_OUT: float = 24.0
const FACE_BOTTOM: Vector2 = Vector2(52.0, 56.0)
## Il filo della vita, sotto il rombo.
const THREAD: Vector2 = Vector2(90.0, 11.0)
const THREAD_DOWN: float = 67.0
const THREAD_RIM_END: float = 14.0
## La lama della vita di chi è cresciuto: dove comincia dal centro, quanto è grande, e il posto in più che vuole.
const BAR_AT: Vector2 = Vector2(80.0, 30.0)
const BAR: Vector2 = Vector2(152.0, 32.0)
const BAR_TIP: float = 25.0
const BAR_ROOM: float = 124.0
const NUMBER_AT: Vector2 = Vector2(222.0, 25.0)
const NUMBER_SIZE: int = 68
const DOWN_SIZE: int = 46
const TAG_SIZE: int = 26
## L'etichetta va a capo per non toccare quella del vicino.
const TAG_ROOM: float = 140.0
const TAG_STEP: float = 26.0
const PIP: float = 11.0
const PIP_SETTING: float = 5.0
const PIP_STEP: float = 33.0
## Sotto questa parte della vita massima un mostro cresce e il numero è rosso.
const LOW_LIFE_SHARE: float = 0.35
## La scia della vita persa.
const TRAIL_WAIT: float = 0.3
const TRAIL_SPEED: float = 0.9
## L'All-Out pronto: il bordo di luce attorno ai rombi, quanto batte, e le scintille che salgono da ognuno.
const CHARGE: Shader = preload("res://shaders/hud_charge.gdshader")
const HALO: float = 6.0
const HALO_BEAT: float = 3.0
const BEATS: float = 1.6
const SPARKS: int = 7
const SPARK_UP: float = 66.0
const FLASH_SECONDS: float = 0.45
const DOWN_TINT: Color = Color(0.34, 0.34, 0.38)

enum PipState { READY, COOLING, QUEUED, DOWN }


## Quello che la striscia mostra di un mostro.
class Card:
	var key: int = 1  # il tasto che lo sceglie nel Focus
	var element: TypeData = null
	var sprite: Texture2D = null
	var face: Rect2 = Rect2()  # il pezzo del disegno che si vede (zero = tutto)
	var life: float = -1.0  # < 0 = non si sa (niente vita dei mostri nella scena)
	var max_life: float = 1.0
	var is_down: bool = false
	var gauge: float = 1.0  # quanto è piena la sua meccanica, 0-1 (1 se non ne ha)
	var tag: String = ""  # un avviso sopra il numero ("rientra +40%", "livello 8!")
	var pip_states: PackedInt32Array = PackedInt32Array()
	var pip_shares: PackedFloat32Array = PackedFloat32Array()  # quanta ricarica è già passata, 0-1

	func life_share() -> float:
		return clampf(life / maxf(max_life, 1.0), 0.0, 1.0) if life >= 0.0 else 1.0


var _cards: Array[Card] = []
var _signature: String = ""
# La scia di ogni posto: fin dove arriva, e quanto aspetta.
var _trails: PackedFloat32Array = PackedFloat32Array()
var _waits: PackedFloat32Array = PackedFloat32Array()
# Quanto è cresciuto ogni mostro, 0-1.
var _swells: PackedFloat32Array = PackedFloat32Array()
# L'All-Out è pronto; quanto sono carichi i musi, e il lampo di quando si è riempito.
var _charged: bool = false
var _lit: float = 0.0
var _flash: float = 0.0
var _halo: Control
var _low: EnamelSheet
var _faces: Control
var _keys: EnamelSheet
var _ink: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_halo = _paper(_draw_halo)
	_low = EnamelSheet.new()
	add_child(_low)
	_faces = _paper(_draw_faces)
	_faces.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var light: ShaderMaterial = ShaderMaterial.new()
	light.shader = CHARGE
	light.set_shader_parameter(&"grid", Enamel.CONFIG.grid)
	_faces.material = light
	_keys = EnamelSheet.new()
	add_child(_keys)
	_ink = _paper(_draw_ink)
	resized.connect(_carve)


func _paper(painter: Callable) -> Control:
	var paper: Control = Control.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.draw.connect(painter)
	add_child(paper)
	return paper


## I mostri da mostrare, nell'ordine della squadra. Ridisegna solo se cambia qualcosa di quello che si vede.
func set_cards(cards: Array[Card]) -> void:
	var is_same_squad: bool = cards.size() == _cards.size()
	for k: int in cards.size():
		is_same_squad = is_same_squad and cards[k].sprite == _cards[k].sprite
	_trails.resize(cards.size())
	_waits.resize(cards.size())
	_swells.resize(cards.size())
	for k: int in cards.size():
		if not is_same_squad:
			_trails[k] = 0.0
			_swells[k] = 1.0 if is_low(cards[k]) else 0.0
		elif cards[k].life < _cards[k].life:
			_trails[k] = maxf(_trails[k], _cards[k].life_share())
			_waits[k] = TRAIL_WAIT
	_cards = cards
	var signature: String = ""
	for card: Card in cards:
		signature += _signature_of(card)
	if signature != _signature:
		_signature = signature
		_carve()


## L'All-Out è pronto: i musi si caricano di luce finché non lo si lancia.
func set_charged(charged: bool) -> void:
	if charged and not _charged:
		_flash = 1.0
	_charged = charged


func is_charged() -> bool:
	return _charged


func _process(delta: float) -> void:
	_light_up(delta)
	var moved: bool = false
	for k: int in _cards.size():
		var wanted: float = 1.0 if is_low(_cards[k]) else 0.0
		if _swells[k] != wanted:
			_swells[k] = move_toward(_swells[k], wanted, delta / HudNews.CONFIG.swell_seconds)
			moved = true
		if _trails[k] <= 0.0:
			continue
		_waits[k] -= delta
		if _waits[k] <= 0.0:
			_trails[k] -= TRAIL_SPEED * delta
			moved = true
			if _trails[k] <= _cards[k].life_share():
				_trails[k] = 0.0
	if moved:
		_carve()


func _light_up(delta: float) -> void:
	if not _charged and _lit <= 0.0:
		return
	_lit = move_toward(_lit, 1.0 if _charged else 0.0, delta / HudNews.CONFIG.swell_seconds)
	_flash = maxf(_flash - delta / FLASH_SECONDS, 0.0)
	var light: ShaderMaterial = _faces.material as ShaderMaterial
	light.set_shader_parameter(&"lit", _lit)
	light.set_shader_parameter(&"flash", _flash)
	_halo.queue_redraw()


# Dietro ai rombi: un bordo d'oro che batte, e quadretti di luce che salgono.
func _draw_halo() -> void:
	if _lit <= 0.0:
		return
	var colors: EnamelConfig = Enamel.CONFIG
	var time: float = Time.get_ticks_msec() * 0.001
	for k: int in _cards.size():
		if _cards[k].is_down:
			continue
		var middle: Vector2 = _middle(k)
		# Ognuno batte un attimo dopo quello prima.
		var beat: float = 1.0 if fposmod(time * BEATS - k * 0.12, 1.0) < 0.35 else 0.0
		var reach: float = _grown(k, RADIUS) + (HALO + HALO_BEAT * beat) * _lit
		for ring: Array in [[reach + 5.0, colors.charge.tones[1]], [reach, colors.bright]]:
			_halo.draw_colored_polygon(_placed(middle, [Vector2(0.0, -ring[0]), Vector2(ring[0], 0.0), Vector2(0.0, ring[0]), Vector2(-ring[0], 0.0)]), ring[1])
		for n: int in SPARKS:
			var age: float = fposmod(time * (0.7 + 0.11 * (n % 3)) + n * 0.37 + k * 0.21, 1.0)
			var side: float = (fposmod(n * 0.618 + k * 0.3, 1.0) * 2.0 - 1.0) * 0.85
			var from: Vector2 = Vector2(side, absf(side) - 1.0) * reach
			var dot: float = colors.grid * (3.0 if age < 0.4 else 2.0 if age < 0.75 else 1.0)
			var spot: Vector2 = (middle + from - Vector2(0.0, SPARK_UP * age * _lit)).snapped(Vector2.ONE * colors.grid)
			_halo.draw_rect(Rect2(spot, Vector2(dot, dot)), colors.paper if n % 3 == 0 else colors.bright)


func card_count() -> int:
	return _cards.size()


## Quello che si sa di un mostro (per le prove): "key" (il suo posto, cioè il tasto), "life" (il numero, o
## "a terra"), "low" (cresciuto, col numero che si legge), "gauge" (quanto è acceso il rombo), "pips" (quanto
## è pronta ogni mossa), "cooling" (quante gemme si vedono), "tag", "face" e "rect".
func shown(index: int) -> Dictionary:
	if index < 0 or index >= _cards.size():
		return {}
	var card: Card = _cards[index]
	return {"key": card.key, "life": life_text(card), "low": is_low(card), "gauge": card.gauge, "pips": _pips(card), "cooling": _waiting(card).size(),
			"tag": card.tag, "face": card.sprite, "rect": rect_of(index)}


static func life_text(card: Card) -> String:
	if card.is_down:
		return "a terra"
	return str(roundi(card.life)) if card.life >= 0.0 else ""


static func is_low(card: Card) -> bool:
	return card.is_down or card.life_share() < LOW_LIFE_SHARE


static func _pips(card: Card) -> PackedFloat32Array:
	var shares: PackedFloat32Array = PackedFloat32Array()
	for k: int in card.pip_states.size():
		shares.append(0.0 if card.pip_states[k] == PipState.DOWN else card.pip_shares[k] if card.pip_states[k] == PipState.COOLING else 1.0)
	return shares


# Le mosse che hanno una gemma: quelle in ricarica o in coda. Chi è a terra lo dice già il muso.
static func _waiting(card: Card) -> PackedInt32Array:
	var all: PackedInt32Array = PackedInt32Array()
	for k: int in card.pip_states.size():
		if card.pip_states[k] == PipState.COOLING or card.pip_states[k] == PipState.QUEUED:
			all.append(k)
	return all


## Il riquadro di un mostro sullo schermo.
func rect_of(index: int) -> Rect2:
	var middle: Vector2 = _middle(index)
	var radius: float = _grown(index, RADIUS)
	var top: float = middle.y - radius - (4.0 + TAG_STEP * _tag_lines(_cards[index]).size() if _cards[index].tag != "" else 0.0)
	return Rect2(middle.x - radius, top, radius * 2.0 + BAR_ROOM * _swells[index] + 6.0, size.y - THREAD_RIM_END - top)


## Il riquadro di tutta la squadra, com'è adesso.
func frame() -> Rect2:
	var whole: Rect2 = Rect2()
	for k: int in _cards.size():
		whole = rect_of(k) if k == 0 else whole.merge(rect_of(k))
	# Mentre si sceglie è rimpicciolita (Hud), da un angolo dello schermo.
	return Rect2(position + pivot_offset + (whole.position - pivot_offset) * scale, whole.size * scale)


# Una misura che cresce col mostro: x a riposo, y cresciuto.
func _grown(index: int, sizes: Vector2) -> float:
	return lerpf(sizes.x, sizes.y, smoothstep(0.0, 1.0, _swells[index]))


# Il centro del rombo di un mostro: ognuno comincia dove finisce quello prima.
func _middle(index: int) -> Vector2:
	var from: float = LEFT
	for k: int in index:
		from += _grown(k, RADIUS) * 2.0 + GAP + BAR_ROOM * _swells[k]
	return Vector2(from + _grown(index, RADIUS), size.y - _grown(index, UP))


func _number_at(index: int) -> Vector2:
	return _middle(index) + NUMBER_AT


func _tag_at(index: int) -> Vector2:
	return _middle(index) - Vector2(0.0, _grown(index, RADIUS) + 2.0)


static func _tag_lines(card: Card) -> PackedStringArray:
	return Enamel.wrapped(card.tag, TAG_SIZE, TAG_ROOM)


# Quello che cambia il disegno, coi numeri arrotondati a quello che si vede.
static func _signature_of(card: Card) -> String:
	var text: String = "%d %s %s %d %d %s %d|" % [card.key, card.sprite.get_instance_id() if card.sprite != null else 0, life_text(card) if is_low(card) else "",
			int(card.life_share() * 80.0), int(is_low(card)), card.tag, int(card.gauge * 30.0)]
	for k: int in _waiting(card):
		text += "%d %d " % [card.pip_states[k], int(card.pip_shares[k] * 10.0)]
	return text


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	_low.begin()
	_keys.begin()
	for k: int in _cards.size():
		var card: Card = _cards[k]
		var middle: Vector2 = _middle(k)
		var radius: float = _grown(k, RADIUS)
		var tones: EnamelTones = colors.off if card.is_down else Enamel.element(card.element)
		var share: float = 0.0 if card.is_down else card.life_share()
		var bar: Vector2 = BAR * Vector2(clampf(_swells[k] * 2.0 - 1.0, 0.0, 1.0), 1.0)
		if bar.x > BAR_TIP * 2.0:
			var at: Vector2 = middle + BAR_AT
			_low.plate(Enamel.blade(at, bar, TURN, BAR_TIP), colors.life, 7.0, at + Vector2(6.0, 0.0), at + Vector2(bar.x - 14.0, 0.0).rotated(TURN), BAR.y - 4.0, EnamelSheet.FULL if share >= 1.0 else share, _trails[k])
		rhombus(_low, middle, radius, tones, card.gauge, k)
		if _swells[k] < 0.5:
			_low.thread(middle + Vector2(-THREAD.x * 0.5, THREAD_DOWN), THREAD, tones, share, _trails[k], -0.02)
		var waiting: PackedInt32Array = _waiting(card)
		for n: int in waiting.size():
			var state: int = card.pip_states[waiting[n]]
			_keys.gem(_pip_at(middle, radius, n), PIP, colors.charge if state == PipState.QUEUED else colors.move,
					1.0 if state == PipState.QUEUED else card.pip_shares[waiting[n]], PIP_SETTING, true)
		if card.tag != "":
			# L'avviso è un'etichetta gialla incollata sopra il muso.
			var tag: Vector2 = _tag_at(k)
			var lines: PackedStringArray = _tag_lines(card)
			var up: float = TAG_STEP * (lines.size() - 1)
			var half: float = Array(lines).map(func(line: String) -> float: return Enamel.wide(line, TAG_SIZE)).max() * 0.5
			_keys.flat(_placed(tag, [Vector2(-half - 5.0, -19.0 - up), Vector2(half + 11.0, -22.0 - up), Vector2(half + 7.0, 11.0), Vector2(-half - 9.0, 13.0)]), colors.shadow)
			_keys.flat(_placed(tag, [Vector2(-half - 9.0, -23.0 - up), Vector2(half + 7.0, -26.0 - up), Vector2(half + 3.0, 7.0), Vector2(-half - 13.0, 9.0)]), colors.bright)
	_low.commit()
	_keys.commit()
	_faces.queue_redraw()
	_ink.queue_redraw()


## Il rombo dietro a un muso: scuro, e acceso dal basso fino a gauge. Anche la riserva. rim = il bordo bianco.
static func rhombus(sheet: EnamelSheet, middle: Vector2, radius: float, tones: EnamelTones, gauge: float, k: int, rim: float = RIM) -> void:
	var shape: PackedVector2Array = _placed(middle, [Vector2(0.0, -radius), Vector2(radius, 0.0), Vector2(0.0, radius), Vector2(-radius, 0.0)])
	sheet.flat(Enamel.shifted(shape, Vector2(5.0, 7.0)), Enamel.CONFIG.shadow)
	sheet.rays(shape, Enamel.dimmed(tones) if gauge < 1.0 else tones, middle, k * 0.3, radius, rim)
	if gauge <= 0.04 or gauge >= 1.0:
		return
	# La parte accesa sta dentro al bordo.
	var inner: float = radius - rim * 1.4
	var level: float = middle.y + inner - inner * 2.0 * gauge
	var full: PackedVector2Array = _placed(middle, [Vector2(0.0, -inner), Vector2(inner, 0.0), Vector2(0.0, inner), Vector2(-inner, 0.0)])
	for part: PackedVector2Array in Geometry2D.intersect_polygons(full, PackedVector2Array([Vector2(middle.x - radius, level), Vector2(middle.x + radius, level), middle + Vector2(radius, radius), middle + Vector2(-radius, radius)])):
		sheet.rays(part, tones, middle, k * 0.3, radius, 0.0)


## Un muso nel suo rombo: in basso lo taglia il bordo; in alto esce, dietro solo di out: lì il corpo continua.
## wide = quanto è largo il muso; bottom = quanto il suo fondo sta sotto il centro.
static func portrait(canvas: CanvasItem, picture: Texture2D, face: Rect2, middle: Vector2, radius: float, wide: float, bottom: float, out: float, rim: float, tint: Color) -> void:
	var region: Rect2 = face if face.has_area() else Rect2(Vector2.ZERO, picture.get_size())
	var inner: float = radius - rim + 2.0
	var reach: float = radius + out
	var clip: PackedVector2Array = _placed(middle, [Vector2(-reach, -inner * 1.3), Vector2(-inner * 0.7, -reach * 1.2), Vector2(0.0, -reach), Vector2(reach - out * 0.5, -out * 0.5), Vector2(inner, 0.0), Vector2(6.0, inner - 6.0), Vector2(-6.0, inner - 6.0), Vector2(-inner, 0.0)])
	var share: float = wide / region.size.x
	var center: Vector2 = middle + Vector2(0.0, bottom - region.size.y * share * 0.5)
	# Attorno al muso, alla stessa misura: solo dentro il disegno.
	var around: Rect2 = Rect2(region.get_center() - region.size * FACE_AROUND * 0.5, region.size * FACE_AROUND).intersection(Rect2(Vector2.ZERO, picture.get_size()))
	Enamel.face(canvas, picture, around, center + (around.get_center() - region.get_center()) * share, around.size.x * share, clip, TURN * 0.5, tint)


## Quanto è largo un muso in uno spazio: uno alto si stringe.
static func face_wide(picture: Texture2D, face: Rect2, room: float) -> float:
	var region: Vector2 = face.size if face.has_area() else picture.get_size()
	return minf(room, room * FACE_TALLEST * region.x / region.y)


# Le gemme delle mosse scendono lungo il bordo destro del rombo, dalla punta in alto.
static func _pip_at(middle: Vector2, radius: float, n: int) -> Vector2:
	var side: float = radius * sqrt(2.0)
	var along: float = 22.0 + n * PIP_STEP
	if along < side:
		return middle + Vector2(0.0, -radius) + Vector2(1.0, 1.0) * along / sqrt(2.0)
	return middle + Vector2(radius, 0.0) + Vector2(-1.0, 1.0) * (along - side) / sqrt(2.0)


static func _placed(at: Vector2, points: PackedVector2Array) -> PackedVector2Array:
	return Enamel.shifted(points, at)


func _draw_faces() -> void:
	for k: int in _cards.size():
		var card: Card = _cards[k]
		if card.sprite != null:
			portrait(_faces, card.sprite, card.face, _middle(k), _grown(k, RADIUS), face_wide(card.sprite, card.face, _grown(k, FACE_WIDTH)), _grown(k, FACE_BOTTOM), FACE_OUT, RIM,
					DOWN_TINT if card.is_down else Color.WHITE)


func _draw_ink() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	for k: int in _cards.size():
		var card: Card = _cards[k]
		if _swells[k] >= 1.0:
			Enamel.write(_ink, _number_at(k) - Vector2(0.0, 10.0 if card.is_down else 0.0), life_text(card), DOWN_SIZE if card.is_down else NUMBER_SIZE, colors.danger, 1.0, TURN)
		var lines: PackedStringArray = _tag_lines(card)
		for n: int in lines.size():
			Enamel.write(_ink, _tag_at(k) - Vector2(0.0, TAG_STEP * (lines.size() - 1 - n)), lines[n], TAG_SIZE, colors.dark_ink, 0.5, -0.03, false)
