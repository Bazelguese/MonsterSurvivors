class_name ChoiceCard
extends Control
## La scheda di una scelta, uguale in tutte le schermate di scelta (regole
## decise da Davide il 2026-12-22: docs/DIARIO.md, "Piano: le schermate di
## scelta"): tasto in alto a sinistra, genere in alto a destra, faccina e
## titolo su una riga sola, foglietto bianco coi numeri "prima → dopo" e le
## tacche, una frase sotto. Il testo non esce mai dal bordo: si rimpicciolisce.
## Entra di lato dopo un ritardo, si alza e si accende sotto il mouse, e quando
## la scelta è fatta lampeggia (scelta) o cade (scartata) e poi si toglie da sé.
## Solo disegno e clic: cosa scrivere lo dice chi la usa, con un ChoiceFacts.
## Veste Elettrico (ElectricUi). Gira a tempo reale.

## Il giocatore ha fatto clic sulla scheda.
signal pressed

## Misure di una scheda (pixel) e di quanto lo spigolo alto va a destra.
const CARD_SIZE: Vector2 = Vector2(440.0, 330.0)
const SKEW: float = 9.0
## Dove comincia il testo a destra della faccina, e quanto spazio ha il genere.
const TEXT_LEFT: float = 124.0
const TAG_ROOM: float = 330.0
## Entrata: secondi, e da quanto lontano arriva (pixel). Mouse: secondi per
## alzarsi, e di quanto. Uscita: secondi della scheda scelta e di quelle scartate.
const ENTER_SECONDS: float = 0.24
const ENTER_FROM: float = 280.0
const HOVER_SECONDS: float = 0.1
const HOVER_LIFT: float = 12.0
const PICKED_SECONDS: float = 0.42
const DROPPED_SECONDS: float = 0.26
const DROP_DISTANCE: float = 150.0
## Colori delle scritte sul foglietto bianco.
const INK: Color = Color(0.08, 0.08, 0.1)
const GREY: Color = Color(0.32, 0.32, 0.37)
const OUTLINE: Color = Color(0.0, 0.0, 0.0, 0.85)
## La frase "Nel duello: ..." delle mosse, in fondo alla scheda.
const DUEL_COLOR: Color = Color(1.0, 0.86, 0.45)
## I riquadri della parte bassa: il foglietto, la frase sotto e, per le mosse
## che hanno la frase del duello, gli stessi un po' più stretti con quella in fondo.
const NOTE_RECT: Rect2 = Rect2(24.0, 178.0, 392.0, 104.0)
const SENTENCE_RECT: Rect2 = Rect2(26.0, 287.0, 388.0, 38.0)
const DUEL_NOTE_RECT: Rect2 = Rect2(24.0, 166.0, 392.0, 84.0)
const DUEL_SENTENCE_RECT: Rect2 = Rect2(26.0, 252.0, 388.0, 32.0)
const DUEL_RECT: Rect2 = Rect2(26.0, 286.0, 388.0, 40.0)

## Che fine fa la scheda quando la scelta è fatta.
enum Fate { NONE, PICKED, DROPPED }

## Il tasto che la sceglie ("1", "Q"...), il colore, la faccina, i fatti.
var key_text: String = ""
var accent: Color = Color.WHITE
var sprite: Texture2D = null
var facts: ChoiceFacts = null
## Falso: non si può scegliere (grigia, non si accende sotto il mouse).
var enabled: bool = true
## Vero: resta accesa anche senza il mouse sopra (la scelta che una schermata
## tiene in evidenza).
var lit: bool = false

var _delay: float = 0.0
var _appear: float = 0.0
var _hovering: bool = false
var _hover: float = 0.0
var _fate: Fate = Fate.NONE
var _fate_time: float = 0.0


func _init() -> void:
	custom_minimum_size = CARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	mouse_entered.connect(func() -> void: _hovering = true)
	mouse_exited.connect(func() -> void: _hovering = false)


## Riempie la scheda. delay: dopo quanti secondi entra (le schede di una
## schermata entrano una dopo l'altra).
func setup(key: String, color: Color, picture: Texture2D, what: ChoiceFacts, delay: float = 0.0) -> void:
	key_text = key
	accent = ElectricUi.vivid(color)
	sprite = picture
	facts = what
	_delay = delay
	_appear = 0.0
	modulate.a = 0.0
	queue_redraw()


## La scelta è fatta: la scheda lampeggia (picked) o cade, poi si toglie da sé.
func leave(picked: bool) -> void:
	_fate = Fate.PICKED if picked else Fate.DROPPED
	_fate_time = 0.0
	_appear = 1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Vero quando l'entrata è finita. Per le prove.
func is_settled() -> bool:
	return _appear >= 1.0 and _fate == Fate.NONE


## Le scritte su una riga sola della scheda (titolo, riga sotto, a chi va,
## genere), come vengono disegnate: [testo, grandezza, larghezza che occupa,
## larghezza che ha]. Per le prove: niente deve uscire dal bordo.
func measured_texts() -> Array:
	var list: Array = []
	if facts == null:
		return list
	var room: float = CARD_SIZE.x - _text_left() - 20.0
	for line: Array in [[ElectricUi.title_font(), facts.title.to_upper(), 52, 22, 1.0, room], [ElectricUi.small_font(), facts.subtitle, 22, 14, 0.5, room],
			[ElectricUi.small_font(), facts.who.to_upper(), 17, 12, 2.0, room], [ElectricUi.small_font(), facts.tag, 16, 11, 3.0, TAG_ROOM]]:
		if line[1] == "":
			continue
		var fitted: Array = one_line(line[0], line[1], line[2], line[3], line[5], line[4])
		list.append([fitted[0], fitted[1], ElectricUi.text_width(line[0], fitted[0], fitted[1], line[4]), line[5]])
	return list


## Una scritta che deve stare su una riga larga width: prima si rimpicciolisce
## (non sotto smallest), poi perde le ultime lettere e finisce coi puntini.
## Torna [testo, grandezza].
static func one_line(font: Font, text: String, biggest: int, smallest: int, width: float, tracking: float) -> Array:
	var text_size: int = ElectricUi.fit(font, text, biggest, width, tracking, smallest)
	var shown: String = text
	while shown.length() > 1 and ElectricUi.text_width(font, shown + "…" if shown != text else shown, text_size, tracking) > width:
		shown = shown.left(shown.length() - 1).strip_edges()
	return [shown + "…" if shown != text else shown, text_size]


# Dove comincia il testo: a destra della faccina, o da sinistra se non c'è
# né faccina né emblema.
func _text_left() -> float:
	return TEXT_LEFT if sprite != null or (facts != null and not facts.emblem.is_empty()) else 26.0


func _process(delta: float) -> void:
	var changed: bool = false
	if _delay > 0.0:
		_delay -= delta
	elif _appear < 1.0:
		_appear = minf(_appear + delta / ENTER_SECONDS, 1.0)
		changed = true
	var target: float = 1.0 if (_hovering or lit) and enabled and _fate == Fate.NONE else 0.0
	if not is_equal_approx(_hover, target):
		_hover = move_toward(_hover, target, delta / HOVER_SECONDS)
		changed = true
	if _fate != Fate.NONE:
		_fate_time += delta
		changed = true
		if _fate_time >= (PICKED_SECONDS if _fate == Fate.PICKED else DROPPED_SECONDS):
			queue_free()
	if changed:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	# Anche una scheda spenta dice il clic: chi la usa decide se rifiutarlo (col suo suono).
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _fate == Fate.NONE:
		accept_event()
		pressed.emit()


func _draw() -> void:
	if facts == null:
		return
	# Entrata, mouse e uscita: spostano, ingrandiscono e sfumano tutto il disegno.
	var enter: float = 1.0 - pow(1.0 - _appear, 3.0)
	var offset: Vector2 = Vector2((1.0 - enter) * ENTER_FROM, 0.0) + _hover_offset()
	var alpha: float = enter
	var zoom: float = 1.0
	var flash: float = 0.0
	if _fate == Fate.PICKED:
		var t: float = clampf(_fate_time / PICKED_SECONDS, 0.0, 1.0)
		zoom = 1.0 + 0.1 * sin(t * PI * 0.5)
		flash = maxf(1.0 - t * 2.2, 0.0)
		alpha = clampf((1.0 - t) * 2.5, 0.0, 1.0)
	elif _fate == Fate.DROPPED:
		var t: float = clampf(_fate_time / DROPPED_SECONDS, 0.0, 1.0)
		offset.y += DROP_DISTANCE * t * t
		alpha = 1.0 - t
	var center: Vector2 = size * 0.5
	draw_set_transform(center + offset - center * zoom, 0.0, Vector2(zoom, zoom))
	modulate.a = alpha
	_draw_card(flash)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Di quanto si sposta sotto il mouse: la scheda si alza.
func _hover_offset() -> Vector2:
	return Vector2(0.0, -HOVER_LIFT * _hover)


func _draw_card(flash: float) -> void:
	var tint: Color = accent if enabled else Color(0.55, 0.55, 0.6)
	var deep: Color = tint.darkened(0.5)
	var white: Color = ElectricUi.style().white
	var rect: Rect2 = Rect2(Vector2.ZERO, CARD_SIZE)
	var points: PackedVector2Array = ElectricUi.shape(rect, SKEW)
	# La scheda: luce attorno (più forte sotto il mouse), fondo colorato, bordo.
	var glow: Color = tint.lerp(white, _hover * 0.6)
	ElectricUi.outline(self, points, Color(glow, 0.12 + 0.12 * _hover), 20.0)
	ElectricUi.outline(self, points, Color(glow, 0.28 + 0.2 * _hover), 9.0)
	var top: Color = Color(tint.darkened(0.26 - 0.08 * _hover), 0.97)
	var bottom: Color = Color(tint.darkened(0.42 - 0.08 * _hover), 0.97)
	draw_polygon(points, PackedColorArray([top, top, bottom, bottom]))
	ElectricUi.outline(self, points, tint.lerp(white, _hover), 3.0)
	# Tasto e genere.
	if key_text != "":
		ElectricUi.key(self, Vector2(40.0, 36.0), key_text, tint, 42.0)
	if facts.tag != "":
		var tag: Array = one_line(ElectricUi.small_font(), facts.tag, 16, 11, TAG_ROOM, 3.0)
		var tag_width: float = ElectricUi.text_width(ElectricUi.small_font(), tag[0], tag[1], 3.0) + 28.0
		var strip: Rect2 = Rect2(CARD_SIZE.x - 18.0 - tag_width, 20.0, tag_width, 30.0)
		draw_colored_polygon(ElectricUi.shape(strip, 4.0), Color(0.03, 0.03, 0.05, 0.55))
		ElectricUi.write(self, Vector2(strip.end.x - 14.0, strip.position.y + 21.0), tag[0], tag[1], white, 1.0, 3.0)
	# Faccina (o emblema), a chi va, titolo e riga sotto.
	var face: Rect2 = Rect2(18.0, 68.0, 96.0, 96.0)
	if sprite != null:
		draw_texture_rect(sprite, face, false)
	else:
		for k: int in facts.emblem.size():
			var spot: Vector2 = face.get_center() + Vector2((k - (facts.emblem.size() - 1) * 0.5) * 36.0 - 4.0, (k % 2) * 12.0 - 2.0)
			ElectricUi.star(self, spot, 10.0, ElectricUi.vivid(facts.emblem[k]))
	var left: float = _text_left()
	var width: float = CARD_SIZE.x - left - 20.0
	if facts.who != "":
		var who: Array = one_line(ElectricUi.small_font(), facts.who.to_upper(), 17, 12, width, 2.0)
		_ink(ElectricUi.small_font(), Vector2(left + 2.0, 82.0), who[0], who[1], Color(white, 0.92), 0.0, 2.0)
	var title: Array = one_line(ElectricUi.title_font(), facts.title.to_upper(), 52, 22, width, 1.0)
	_ink(ElectricUi.title_font(), Vector2(left, 106.0 + int(title[1]) * 0.42), title[0], title[1], white, 0.0, 1.0)
	if facts.subtitle != "":
		var subtitle: Array = one_line(ElectricUi.small_font(), facts.subtitle, 22, 14, width, 0.5)
		_ink(ElectricUi.small_font(), Vector2(left + 2.0, 160.0), subtitle[0], subtitle[1], white, 0.0, 0.5)
	var has_duel: bool = facts.duel != ""
	_draw_note(DUEL_NOTE_RECT if has_duel else NOTE_RECT, tint, deep)
	# La frase sotto il foglietto, se il foglietto ha già le righe; in fondo,
	# in oro, cosa fa la mossa nel duello.
	if facts.sentence != "" and not facts.rows.is_empty():
		_block(ElectricUi.small_font(), DUEL_SENTENCE_RECT if has_duel else SENTENCE_RECT, facts.sentence, 17, 11, Color(white, 0.95), true)
	if has_duel:
		_block(ElectricUi.small_font(), DUEL_RECT, facts.duel, 16, 11, DUEL_COLOR if enabled else Color(white, 0.8), true)
	if flash > 0.0:
		draw_colored_polygon(points, Color(1.0, 1.0, 1.0, flash))


# Il foglietto bianco: le righe "prima → dopo" (o la frase) e sotto le tacche.
func _draw_note(rect: Rect2, tint: Color, deep: Color) -> void:
	var points: PackedVector2Array = ElectricUi.shape(rect, 5.0)
	draw_colored_polygon(points, Color(ElectricUi.style().white, 0.96))
	draw_line(points[3], points[0], tint, 6.0, true)
	var left: float = rect.position.x + 22.0
	var right: float = rect.end.x - 18.0
	var font: Font = ElectricUi.small_font()
	var has_pips: bool = facts.pips_max > 0
	var body: float = rect.size.y - (30.0 if has_pips else 6.0) - 6.0
	if facts.rows.is_empty():
		_block(font, Rect2(left, rect.position.y + 8.0, right - left, body), facts.sentence, 21, 12, INK, false)
	else:
		var step: float = minf(body / facts.rows.size(), 34.0)
		var y: float = rect.position.y + 8.0 + (body - step * facts.rows.size()) * 0.5
		for row: PackedStringArray in facts.rows:
			_draw_row(row, left, right, y + step * 0.5 + 8.0, deep)
			y += step
	if has_pips:
		var base: float = rect.end.y - 12.0
		ElectricUi.write(self, Vector2(left, base), facts.pips_label, 14, GREY, 0.0, 2.0)
		var count: String = "%d di %d" % [facts.pips_have + facts.pips_gain, facts.pips_max]
		var count_width: float = ElectricUi.write(self, Vector2(right, base), count, 15, GREY, 1.0, 1.0)
		var x: float = right - count_width - 12.0
		for k: int in range(facts.pips_max - 1, -1, -1):
			var pip: Rect2 = Rect2(x - 24.0, base - 12.0, 24.0, 12.0)
			var shape: PackedVector2Array = ElectricUi.shape(pip, 2.5)
			if k < facts.pips_have:
				draw_colored_polygon(shape, deep)
			elif k < facts.pips_have + facts.pips_gain:
				ElectricUi.outline(self, shape, Color(tint, 0.5), 5.0)
				draw_colored_polygon(shape, tint)
			ElectricUi.outline(self, shape, deep, 2.0)
			x -= 30.0


# Una riga di numeri: etichetta a sinistra; a destra prima (grigio), freccia,
# dopo (forte) e la nota piccola. Se non ci sta, i numeri si rimpiccioliscono.
func _draw_row(row: PackedStringArray, left: float, right: float, base: float, deep: Color, biggest: int = 25) -> void:
	var font: Font = ElectricUi.small_font()
	var label_width: float = ElectricUi.write(self, Vector2(left, base - 1.0), row[0], 15, GREY, 0.0, 2.0)
	var room: float = right - left - label_width - 16.0
	var number_size: int = mini(biggest, 25)
	while number_size > 13 and _row_width(row, number_size) > room:
		number_size -= 1
	var x: float = right
	if row[3] != "":
		x -= ElectricUi.write(self, Vector2(x, base - 1.0), row[3], maxi(number_size - 9, 11), GREY, 1.0, 0.5) + 8.0
	x -= ElectricUi.letters(self, font, Vector2(x, base), row[2], number_size, deep, 0.5, 1.0) + 8.0
	if row[1] != "":
		x -= ElectricUi.letters(self, font, Vector2(x, base), "→", number_size - 4, GREY, 0.0, 1.0) + 8.0
		ElectricUi.letters(self, font, Vector2(x, base), row[1], number_size - 4, GREY, 0.5, 1.0)


func _row_width(row: PackedStringArray, number_size: int) -> float:
	var font: Font = ElectricUi.small_font()
	var width: float = ElectricUi.text_width(font, row[2], number_size, 0.5)
	if row[1] != "":
		width += ElectricUi.text_width(font, row[1], number_size - 4, 0.5) + ElectricUi.text_width(font, "→", number_size - 4) + 16.0
	if row[3] != "":
		width += ElectricUi.text_width(font, row[3], maxi(number_size - 9, 11), 0.5) + 8.0
	return width


## La grandezza con cui una frase sta in un riquadro andando a capo (non sotto
## smallest). Per le prove e per il disegno.
static func block_size(font: Font, text: String, room: Vector2, biggest: int, smallest: int) -> int:
	var s: int = biggest
	while s > smallest and font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, room.x, s).y > room.y:
		s -= 1
	return s


# Una frase che va a capo dentro un riquadro, rimpicciolita finché ci sta.
func _block(font: Font, rect: Rect2, text: String, biggest: int, smallest: int, color: Color, outlined: bool) -> void:
	if text == "":
		return
	var s: int = block_size(font, text, rect.size, biggest, smallest)
	var height: float = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, s).y
	var at: Vector2 = Vector2(rect.position.x, rect.position.y + maxf((rect.size.y - height) * 0.5, 0.0) + font.get_ascent(s))
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER if outlined else HORIZONTAL_ALIGNMENT_LEFT
	if outlined:
		draw_multiline_string_outline(font, at, text, align, rect.size.x, s, -1, 4, OUTLINE)
	draw_multiline_string(font, at, text, align, rect.size.x, s, -1, color)


# Una scritta col bordo scuro, per leggerla sul fondo colorato.
func _ink(font: Font, at: Vector2, value: String, text_size: int, color: Color, align: float, tracking: float) -> void:
	ElectricUi.letters(self, font, at, value, text_size, OUTLINE, tracking, align, maxi(int(text_size / 6.0), 4))
	ElectricUi.letters(self, font, at, value, text_size, color, tracking, align)
