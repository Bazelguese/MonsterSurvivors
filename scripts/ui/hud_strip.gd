class_name HudStrip
extends Control
## La striscia dell'HUD (decisa da Davide il 2026-12-21, esempio "A" coi
## numeri): una casella bassa per mostro, in fila in basso al centro, al posto
## delle caselle alte di prima (che restano come "scheda" sul tasto Tab).
## Ogni casella: faccina dello stadio, tasto e nome, "Liv. N · x%", la vita
## col suo numero, la meccanica della linea col suo numero, e un tassello per
## mossa (acceso = pronta; in ricarica i secondi e il riempimento; in coda il
## posto; a terra grigio). Solo disegno: i dati glieli dà l'HUD con set_cards.
## Veste Elettrico (ElectricUi). Gira a tempo reale.

## Misure di una casella e spazio fra due (pixel).
const CARD_SIZE: Vector2 = Vector2(336.0, 100.0)
const CARD_GAP: float = 16.0
## Di quanto lo spigolo alto della casella va a destra (pixel).
const CARD_SKEW: float = 5.0
## Dove comincia il testo, a destra della faccina, e il margine a destra.
const TEXT_LEFT: float = 84.0
const TEXT_RIGHT: float = 16.0
const FACE_RECT: Rect2 = Rect2(10.0, 6.0, 64.0, 64.0)
## Quanti tasselli stanno in una riga (i posti delle mosse) e lo spazio fra due.
const PIP_PLACES: int = 4
const PIP_GAP: float = 6.0
const PIP_HEIGHT: float = 20.0

## L'avviso sopra la casella: grandezza della scritta e altezza del foglietto.
const TAG_SIZE: int = 15
const TAG_HEIGHT: float = 22.0

const LIFE_COLOR: Color = Color(0.55, 1.0, 0.6)
const MID_LIFE_COLOR: Color = Color(0.91, 0.88, 0.44)
const LOW_LIFE_COLOR: Color = Color(1.0, 0.6, 0.35)
## Sotto queste parti della vita massima la barra diventa gialla, poi arancione.
const MID_LIFE_SHARE: float = 0.6
const LOW_LIFE_SHARE: float = 0.35
const DOWN_COLOR: Color = Color(0.72, 0.72, 0.8)
const LEVEL_UP_COLOR: Color = Color(1.0, 0.88, 0.35)
const BACK_COLOR: Color = Color(0.02, 0.02, 0.03, 0.7)
const OUTLINE_COLOR: Color = Color(0.0, 0.0, 0.0, 0.9)


## Lo stato di un tassello.
enum PipState { READY, COOLING, QUEUED, DOWN }


## Quello che la striscia mostra di un mostro.
class Card:
	var key: int = 1  # il tasto che lo sceglie nel Focus
	var title: String = ""
	var color: Color = Color.WHITE
	var sprite: Texture2D = null
	var level: int = 0  # 0 = non si sa (niente Livelli dei mostri nella scena)
	var xp_share: float = 0.0
	var level_flash: bool = false
	var life: float = -1.0  # < 0 = non si sa (niente vita dei mostri nella scena)
	var max_life: float = 1.0
	var down_seconds: float = -1.0  # >= 0: a terra, secondi al rialzo
	var down_total: float = 1.0
	var gauge_name: String = ""  # la meccanica della linea ("" = nessuna)
	var gauge: float = 0.0
	var gauge_max: float = 1.0
	var tag: String = ""  # un avviso sopra la casella ("RIENTRA +40%")
	var pip_states: PackedInt32Array = PackedInt32Array()
	var pip_colors: PackedColorArray = PackedColorArray()
	var pip_seconds: PackedFloat32Array = PackedFloat32Array()  # secondi di ricarica che restano
	var pip_shares: PackedFloat32Array = PackedFloat32Array()  # quanta ricarica è già passata, 0-1
	var pip_places: PackedInt32Array = PackedInt32Array()  # posto nella coda (da 1)


var _cards: Array[Card] = []
var _signature: String = ""


## Le caselle da mostrare, nell'ordine della squadra. Ridisegna solo se
## qualcosa di quello che si vede è cambiato.
func set_cards(cards: Array[Card]) -> void:
	_cards = cards
	var signature: String = ""
	for card: Card in cards:
		signature += _card_signature(card)
	if signature != _signature:
		_signature = signature
		queue_redraw()


## Quante caselle mostra.
func card_count() -> int:
	return _cards.size()


## Le scritte della casella numero index, come si leggono (per le prove):
## "title", "level", "life", "gauge", "pips" (una voce per tassello) e "tag".
func shown(index: int) -> Dictionary:
	if index < 0 or index >= _cards.size():
		return {}
	var card: Card = _cards[index]
	var pips: PackedStringArray = PackedStringArray()
	for k: int in card.pip_states.size():
		pips.append(pip_text(card, k))
	return {"title": title_text(card), "level": level_text(card), "life": life_text(card), "gauge": gauge_text(card), "pips": pips, "tag": card.tag}


static func title_text(card: Card) -> String:
	return "%d  %s" % [card.key, card.title.to_upper()]


static func level_text(card: Card) -> String:
	if card.level <= 0:
		return ""
	if card.level_flash:
		return "Liv. %d!" % card.level
	return "Liv. %d · %d%%" % [card.level, floori(clampf(card.xp_share, 0.0, 1.0) * 100.0)]


static func life_text(card: Card) -> String:
	if card.down_seconds >= 0.0:
		return "A TERRA · %d s" % ceili(card.down_seconds)
	if card.life < 0.0:
		return ""
	return "%d/%d" % [roundi(card.life), roundi(card.max_life)]


static func gauge_text(card: Card) -> String:
	if card.gauge_name == "":
		return ""
	return "%s %d/%d" % [card.gauge_name.to_upper(), floori(card.gauge + 0.001), roundi(card.gauge_max)]


static func pip_text(card: Card, k: int) -> String:
	match card.pip_states[k]:
		PipState.COOLING:
			return "%.1f" % card.pip_seconds[k]
		PipState.QUEUED:
			return "coda %d" % card.pip_places[k]
		PipState.DOWN:
			return "a terra"
	return "pronta"


## Il colore della vita secondo quanta ne resta.
static func life_color(card: Card) -> Color:
	var share: float = card.life / maxf(card.max_life, 0.001)
	if share < LOW_LIFE_SHARE:
		return LOW_LIFE_COLOR
	return MID_LIFE_COLOR if share < MID_LIFE_SHARE else LIFE_COLOR


# Tutto quello che cambia il disegno di una casella, in una riga: le barre
# contano al pixel, così un numero che scorre non ridisegna a ogni frame.
func _card_signature(card: Card) -> String:
	var text: String = "%s|%s|%s|%s|%d|%d|%d|%s|" % [title_text(card), level_text(card), life_text(card), gauge_text(card),
			roundi(card.life / maxf(card.max_life, 0.001) * 240.0), roundi(card.gauge / maxf(card.gauge_max, 0.001) * 120.0),
			roundi(card.down_seconds / maxf(card.down_total, 0.001) * 240.0), card.color.to_html()]
	text += str(card.sprite.get_instance_id()) if card.sprite != null else "-"
	for k: int in card.pip_states.size():
		text += "|%s:%d:%s" % [pip_text(card, k), roundi(card.pip_shares[k] * 60.0), card.pip_colors[k].to_html()]
	return text + "|" + card.tag + "\n"


func _draw() -> void:
	if _cards.is_empty():
		return
	var total: float = _cards.size() * CARD_SIZE.x + (_cards.size() - 1) * CARD_GAP
	var x: float = (size.x - total) * 0.5
	for card: Card in _cards:
		_draw_card(card, Vector2(x, 0.0))
		x += CARD_SIZE.x + CARD_GAP


func _draw_card(card: Card, at: Vector2) -> void:
	var down: bool = card.down_seconds >= 0.0
	var tint: Color = DOWN_COLOR.darkened(0.2) if down else card.color
	var rect: Rect2 = Rect2(at, CARD_SIZE)
	var points: PackedVector2Array = ElectricUi.shape(rect, CARD_SKEW)
	# La casella: luce attorno, fondo del colore del mostro (spento e un po'
	# trasparente, per vedere il gioco sotto), bordo acceso.
	ElectricUi.outline(self, points, Color(tint, 0.12), 12.0)
	ElectricUi.outline(self, points, Color(tint, 0.22), 6.0)
	draw_colored_polygon(points, Color(ElectricUi.dim(tint).darkened(0.35), 0.88))
	ElectricUi.outline(self, points, tint, 2.0)
	# La faccina: lo sprite dello stadio (a terra, spento).
	var face: Rect2 = Rect2(at + FACE_RECT.position, FACE_RECT.size)
	if card.sprite != null:
		draw_texture_rect(card.sprite, face, false, Color(0.55, 0.55, 0.62, 0.85) if down else Color.WHITE)
	else:
		draw_circle(face.get_center(), face.size.x * 0.32, tint)
	var white: Color = ElectricUi.style().white
	var left: float = at.x + TEXT_LEFT
	var right: float = at.x + CARD_SIZE.x - TEXT_RIGHT
	# Tasto e nome.
	var title: String = title_text(card)
	var title_font: Font = ElectricUi.title_font()
	var title_size: int = ElectricUi.fit(title_font, title, 30, right - left, 0.5, 16)
	_ink(title_font, Vector2(left, at.y + 27.0), title, title_size, DOWN_COLOR if down else white, 0.0, 0.5)
	# Il livello, sotto la faccina.
	var level: String = level_text(card)
	if level != "":
		_ink(ElectricUi.small_font(), Vector2(at.x + FACE_RECT.get_center().x - 2.0, at.y + 89.0), level, 14,
				LEVEL_UP_COLOR if card.level_flash else white, 0.5, 0.0)
	# La vita: barra e numero; a terra il conto alla rovescia e il rialzo che avanza.
	var life: String = life_text(card)
	if life != "":
		var life_tint: Color = DOWN_COLOR if down else life_color(card)
		var number_width: float = 0.0
		if down:
			_ink(ElectricUi.small_font(), Vector2(left, at.y + 45.0), life, 16, life_tint, 0.0, 0.5)
			number_width = ElectricUi.text_width(ElectricUi.small_font(), life, 16, 0.5)
			var bar_left: float = left + number_width + 12.0
			_bar(Rect2(bar_left, at.y + 35.0, maxf(right - bar_left, 0.0), 9.0), 1.0 - card.down_seconds / maxf(card.down_total, 0.001), life_tint)
		else:
			number_width = _ink(ElectricUi.small_font(), Vector2(right, at.y + 45.0), life, 16, life_tint, 1.0, 0.5)
			_bar(Rect2(left + 2.0, at.y + 34.0, maxf(right - left - number_width - 14.0, 0.0), 10.0), card.life / maxf(card.max_life, 0.001), life_tint)
	# La meccanica della linea: nome, barretta, numero.
	if card.gauge_name != "":
		var gauge_tint: Color = (DOWN_COLOR if down else card.color).lightened(0.25)
		var parts: PackedStringArray = gauge_text(card).rsplit(" ", true, 1)
		var name_width: float = _ink(ElectricUi.small_font(), Vector2(left, at.y + 63.0), parts[0], 14, gauge_tint, 0.0, 0.8)
		var value_width: float = _ink(ElectricUi.small_font(), Vector2(right, at.y + 63.0), parts[1], 15, gauge_tint, 1.0, 0.5)
		var gauge_left: float = left + name_width + 12.0
		_bar(Rect2(gauge_left, at.y + 54.0, maxf(right - value_width - 12.0 - gauge_left, 0.0), 7.0), card.gauge / maxf(card.gauge_max, 0.001), gauge_tint)
	# Un tassello per mossa.
	var pip_width: float = (right - left - (PIP_PLACES - 1) * PIP_GAP) / PIP_PLACES
	for k: int in card.pip_states.size():
		_draw_pip(card, k, Rect2(left + k * (pip_width + PIP_GAP), at.y + 71.0, pip_width, PIP_HEIGHT))
	# L'avviso: un foglietto bianco che sporge dal bordo alto, a destra.
	if card.tag != "":
		var font: Font = ElectricUi.small_font()
		var width: float = ElectricUi.text_width(font, card.tag, TAG_SIZE, 0.5) + 22.0
		var note: Rect2 = Rect2(at.x + CARD_SIZE.x - width - 6.0, at.y - TAG_HEIGHT + 4.0, width, TAG_HEIGHT)
		ElectricUi.note(self, note, tint)
		ElectricUi.letters(self, font, note.position + Vector2(11.0, 16.0), card.tag, TAG_SIZE, ElectricUi.style().black, 0.5)


func _draw_pip(card: Card, k: int, rect: Rect2) -> void:
	var color: Color = ElectricUi.vivid(card.pip_colors[k])
	var points: PackedVector2Array = ElectricUi.shape(rect, 2.0)
	var state: int = card.pip_states[k]
	if state == PipState.READY:
		ElectricUi.outline(self, points, Color(color, 0.3), 6.0)
		draw_colored_polygon(points, color)
		ElectricUi.outline(self, points, color.lightened(0.5), 1.5)
		return
	draw_colored_polygon(points, BACK_COLOR)
	var edge: Color = color
	if state == PipState.COOLING:
		var share: float = clampf(card.pip_shares[k], 0.0, 1.0)
		if share > 0.02:
			draw_colored_polygon(ElectricUi.shape(Rect2(rect.position, Vector2(rect.size.x * share, rect.size.y)), 2.0), Color(ElectricUi.dim(color).darkened(0.25), 0.95))
	elif state == PipState.QUEUED:
		edge = ElectricUi.style().white
	else:
		edge = DOWN_COLOR.darkened(0.3)
	ElectricUi.outline(self, points, edge, 2.0)
	if state != PipState.DOWN:
		_ink(ElectricUi.small_font(), Vector2(rect.get_center().x, rect.position.y + 15.5), pip_text(card, k), 15, ElectricUi.style().white, 0.5, 0.0)


# Una barretta inclinata: fondo scuro e riempimento.
func _bar(rect: Rect2, share: float, color: Color) -> void:
	if rect.size.x < 4.0:
		return
	var skew: float = rect.size.y * 0.5
	draw_colored_polygon(ElectricUi.shape(rect, skew), BACK_COLOR)
	var filled: float = rect.size.x * clampf(share, 0.0, 1.0)
	if filled >= 1.0:
		draw_colored_polygon(ElectricUi.shape(Rect2(rect.position, Vector2(filled, rect.size.y)), skew), color)


# Una scritta col bordo scuro, per leggerla sopra il gioco. Torna la larghezza.
func _ink(font: Font, at: Vector2, value: String, text_size: int, color: Color, align: float, tracking: float) -> float:
	ElectricUi.letters(self, font, at, value, text_size, OUTLINE_COLOR, tracking, align, maxi(int(text_size / 5.0), 4))
	return ElectricUi.letters(self, font, at, value, text_size, color, tracking, align)
