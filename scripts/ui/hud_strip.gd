class_name HudStrip
extends Control
## La squadra, in basso a sinistra (smalto, passo S1): di ogni mostro il muso su una scheggia coi raggi del
## suo elemento, la vita col suo numero, una gemma per mossa (piena = pronta, in ricarica si riempie dal
## basso) e la gemma col numero che lo sceglie nel Focus, che si riempie con la sua meccanica (ardore, fame,
## batteria...). Nomi, livelli, secondi di ricarica e numeri della meccanica stanno nella scheda di Tab.
## Solo disegno: i dati glieli dà l'HUD con set_cards. Tempo reale.

const TURN: float = -0.06
const LEFT: float = 30.0
## Quanto dista un mostro dal successivo: fino a tre, e in quattro.
const STEP: float = 372.0
const STEP_OF_FOUR: float = 330.0
## Quanto sopra il fondo dello schermo sta la riga dei musi, e di quanto ognuno è spostato.
const UP: float = 162.0
## Quanto si rimpicciolisce mentre si sceglie: con le orecchie più alte sta sotto le fasce (190 dal fondo).
const SMALL: float = 0.62
const DROPS: PackedFloat32Array = [2.0, 16.0, -8.0, 10.0]
const BAR_AT: Vector2 = Vector2(126.0, 30.0)
const BAR_TALL: float = 46.0
const BAR_TIP: float = 34.0
const NUMBER_SIZE: int = 80
const DOWN_SIZE: int = 48
## Con quattro mostri si stringono un po'.
const TIGHT: float = 0.86
const TAG_SIZE: int = 32
const FACE_WIDTH: float = 196.0
const FACE_CENTER: float = 70.0
## Il fondo del muso, sotto la riga: lì lo taglia la scheggia.
const FACE_BOTTOM: float = 100.0
const FACE_TALLEST: float = 214.0
const KEY_AT: Vector2 = Vector2(8.0, 88.0)
const KEY_RADIUS: float = 30.0
const KEY_SIZE: int = 50
## Sotto questa parte della vita massima il numero diventa rosso.
const LOW_LIFE_SHARE: float = 0.35
## La scia della vita persa.
const TRAIL_WAIT: float = 0.3
const TRAIL_SPEED: float = 0.9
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
var _low: EnamelSheet
var _faces: Control
var _keys: EnamelSheet
var _ink: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_low = EnamelSheet.new()
	add_child(_low)
	_faces = _paper(_draw_faces)
	_faces.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	for k: int in cards.size():
		if not is_same_squad:
			_trails[k] = 0.0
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


func _process(delta: float) -> void:
	var moved: bool = false
	for k: int in _cards.size():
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


func card_count() -> int:
	return _cards.size()


## Quello che si vede di un mostro (per le prove): "key", "life" (il numero, o "a terra"), "low", "gauge"
## (quanto è piena la gemma), "pips" (quanto è piena ogni gemma delle mosse), "tag", "face" e "rect".
func shown(index: int) -> Dictionary:
	if index < 0 or index >= _cards.size():
		return {}
	var card: Card = _cards[index]
	return {"key": card.key, "life": life_text(card), "low": _is_low(card), "gauge": card.gauge, "pips": _pips(card), "tag": card.tag,
			"face": card.sprite, "rect": rect_of(index)}


static func life_text(card: Card) -> String:
	if card.is_down:
		return "a terra"
	return str(roundi(card.life)) if card.life >= 0.0 else ""


static func _is_low(card: Card) -> bool:
	return card.is_down or card.life_share() < LOW_LIFE_SHARE


static func _pips(card: Card) -> PackedFloat32Array:
	var shares: PackedFloat32Array = PackedFloat32Array()
	for k: int in card.pip_states.size():
		shares.append(0.0 if card.pip_states[k] == PipState.DOWN else card.pip_shares[k] if card.pip_states[k] == PipState.COOLING else 1.0)
	return shares


## Il riquadro di un mostro sullo schermo, muso compreso.
func rect_of(index: int) -> Rect2:
	var at: Vector2 = _at(index)
	return Rect2(at + Vector2(-LEFT, -FACE_TALLEST + FACE_BOTTOM), Vector2(_step() + 14.0, FACE_TALLEST - FACE_BOTTOM + KEY_AT.y + KEY_RADIUS + 7.0))


## Il riquadro di tutta la squadra, com'è adesso (mentre si sceglie è più piccola).
func frame() -> Rect2:
	var whole: Rect2 = Rect2()
	for k: int in _cards.size():
		whole = rect_of(k) if k == 0 else whole.merge(rect_of(k))
	return Rect2(pivot_offset + (whole.position - pivot_offset) * scale, whole.size * scale)


func _step() -> float:
	return STEP_OF_FOUR if _cards.size() > 3 else STEP


func _at(index: int) -> Vector2:
	return Vector2(LEFT + index * _step(), size.y - UP + DROPS[index % DROPS.size()])


# Dove finiscono il numero della vita e, sopra, l'avviso.
func _number_at(index: int) -> Vector2:
	return _at(index) + Vector2(_step() - 58.0, 18.0 + TURN * (_step() - 190.0))


func _tag_at(index: int) -> Vector2:
	return _number_at(index) - Vector2(4.0, 76.0)


# Quello che cambia il disegno, coi numeri arrotondati a quello che si vede.
static func _signature_of(card: Card) -> String:
	var text: String = "%d %s %s %d %d %s %d|" % [card.key, card.sprite.get_instance_id() if card.sprite != null else 0, life_text(card),
			int(card.life_share() * 80.0), int(_is_low(card)), card.tag, int(card.gauge * 20.0)]
	for share: float in _pips(card):
		text += str(int(share * 10.0)) + " "
	return text


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	var step: float = _step()
	var is_tight: bool = _cards.size() > 3
	_low.begin()
	_keys.begin()
	for k: int in _cards.size():
		var card: Card = _cards[k]
		var at: Vector2 = _at(k)
		var tones: EnamelTones = colors.off if card.is_down else Enamel.element(card.element)
		var long: float = step - 146.0
		_low.flat(_placed(at, [Vector2(100, -34), Vector2(step - 40.0, -46), Vector2(step - 60.0, 8), Vector2(step - 8.0, 16), Vector2(step - 46.0, 76), Vector2(230, 92), Vector2(196, 120), Vector2(60, 116)]), colors.ink)
		_low.rays(_placed(at, [Vector2(-22, -40), Vector2(44, -78), Vector2(150, -88), Vector2(140, 10), Vector2(156, 94), Vector2(30, 116), Vector2(-32, 104)]), tones, at + Vector2(66.0, 30.0), k * 0.3)
		var bar: Vector2 = at + BAR_AT
		var share: float = 0.0 if card.is_down else card.life_share()
		_low.plate(Enamel.blade(bar, Vector2(long, BAR_TALL), TURN, BAR_TIP), tones, 12.0, bar + Vector2(28.0, 1.0).rotated(TURN), bar + Vector2(long - 24.0, 1.0).rotated(TURN),
				BAR_TALL - 6.0, EnamelSheet.FULL if share >= 1.0 else share, _trails[k])
		var shares: PackedFloat32Array = _pips(card)
		for n: int in shares.size():
			var apart: float = n * (33.0 if is_tight else 39.0)
			_low.gem(at + Vector2((172.0 if is_tight else 178.0) + apart, 94.0 + TURN * apart), 12.0 if is_tight else 14.0,
					colors.charge if card.pip_states[n] == PipState.QUEUED else colors.move, shares[n], 5.0 if is_tight else 6.0)
		if card.tag != "":
			# L'avviso è un'etichetta gialla incollata sopra il numero.
			var tag: Vector2 = _tag_at(k)
			var wide: float = Enamel.wide(card.tag, TAG_SIZE)
			_keys.flat(Enamel.turned(_placed(tag, [Vector2(-wide - 10.0, -23.0), Vector2(20.0, -27.0), Vector2(14.0, 16.0), Vector2(-wide - 16.0, 19.0)]), tag, TURN), colors.shadow)
			_keys.flat(Enamel.turned(_placed(tag, [Vector2(-wide - 14.0, -28.0), Vector2(14.0, -31.0), Vector2(9.0, 10.0), Vector2(-wide - 20.0, 13.0)]), tag, TURN), colors.bright)
		_keys.gem(at + KEY_AT, KEY_RADIUS, tones, 0.0 if card.is_down else card.gauge, 7.0, true)
	_low.commit()
	_keys.commit()
	_faces.queue_redraw()
	_ink.queue_redraw()


static func _placed(at: Vector2, points: PackedVector2Array) -> PackedVector2Array:
	return Enamel.shifted(points, at)


func _draw_faces() -> void:
	for k: int in _cards.size():
		var card: Card = _cards[k]
		if card.sprite == null:
			continue
		var at: Vector2 = _at(k)
		var region: Vector2 = card.face.size if card.face.has_area() else card.sprite.get_size()
		var wide: float = minf(FACE_WIDTH, FACE_TALLEST * region.x / region.y)
		# Fuori dal riquadro in alto e verso la barra, tagliato in basso dove finisce la carta.
		var clip: PackedVector2Array = _placed(at, [Vector2(-60, -260), Vector2(210, -260), Vector2(176, 10), Vector2(148, 92), Vector2(30, 108), Vector2(-60, 100)])
		Enamel.face(_faces, card.sprite, card.face, at + Vector2(FACE_CENTER, FACE_BOTTOM - wide * region.y / region.x * 0.5), wide, clip, TURN * 0.5,
				DOWN_TINT if card.is_down else Color.WHITE)


func _draw_ink() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	for k: int in _cards.size():
		var card: Card = _cards[k]
		var at: Vector2 = _at(k)
		var number: Vector2 = _number_at(k)
		Enamel.write(_ink, number, life_text(card), int((DOWN_SIZE if card.is_down else NUMBER_SIZE) * (TIGHT if _cards.size() > 3 else 1.0)), colors.danger if _is_low(card) else colors.paper, 1.0, TURN)
		Enamel.write(_ink, _tag_at(k), card.tag, TAG_SIZE, colors.dark_ink, 1.0, TURN, false)
		Enamel.write(_ink, at + KEY_AT + Vector2(-1.0, 18.0), str(card.key), KEY_SIZE, colors.paper, 0.5)
