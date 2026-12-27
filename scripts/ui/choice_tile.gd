class_name ChoiceTile
extends Control
## Una casella delle schermate di scelta nello stile "Manifesto": piccola,
## inclinata, col tasto grande, una faccina (se c'è), un nome e una riga sotto.
## Serve dove le scelte sono tante e stanno in griglia (gli otto mostri, le
## passive e le mosse d'inizio, le classi nella scelta della squadra). Scelta è
## accesa, col bordo bianco e un segno che sporge dallo spigolo in alto a destra
## ("1°", "✓"); sotto il mouse fa luce. Il clic manda pressed (anche da spenta: decide chi la usa). Il testo
## non esce mai: il nome si rimpicciolisce, poi i puntini; la riga sotto si
## rimpicciolisce e, se serve, va su due righe. Gira a tempo reale.

## Il giocatore ha fatto clic.
signal pressed

const HOVER_SECONDS: float = 0.1
const DARK: Color = Color(0.04, 0.04, 0.08)
const GREY: Color = Color(0.42, 0.43, 0.5)
## Di quanto lo spigolo alto va a destra, per una casella alta REFERENCE.
const SLANT: float = 24.0
const REFERENCE: float = 96.0
## La riga sotto il nome non scende sotto questa grandezza.
const NOTE_SMALLEST: int = 11
## L'etichetta accanto al nome: colore, grandezza, margine ai lati.
const TAG_COLOR: Color = Color(1.0, 0.86, 0.45)
const TAG_SIZE: int = 17
const TAG_PAD: float = 9.0
const TAG_BELOW_SIZE: int = 14

var key_text: String = ""
var title: String = ""
var subtitle: String = ""
var accent: Color = Color.WHITE
var picture: Texture2D = null
## Accesa: fa parte della scelta. mark: il segno a destra ("" = niente).
var chosen: bool = false
var mark: String = ""
## Una parola in evidenza accanto al nome, su un'etichetta d'oro (il carattere di
## una mossa nei colpi legati; "" = niente).
var tag: String = ""
## Vera: l'etichetta sta su una riga sua, sotto il nome (caselle strette e più alte,
## dove accanto al nome non ci starebbe).
var tag_below: bool = false
var enabled: bool = true
## Di quanto il segno sporge sopra la casella (pixel): di più dove il nome
## arriva fino allo spigolo (le caselle strette dei mostri).
var mark_lift: float = 11.0

var _hovering: bool = false
var _hover: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	mouse_entered.connect(func() -> void: _hovering = true)
	mouse_exited.connect(func() -> void: _hovering = false)


## Riempie la casella; tile_size è la sua grandezza (va data una volta sola).
func setup(tile_size: Vector2, key: String, name_text: String, note: String, color: Color, face: Texture2D = null) -> void:
	key_text = key
	title = name_text
	subtitle = note
	accent = ElectricUi.vivid(color)
	picture = face
	custom_minimum_size = tile_size
	size = tile_size
	queue_redraw()


## Accende o spegne la casella, col suo segno a destra.
func set_chosen(is_chosen: bool, sign_text: String = "") -> void:
	chosen = is_chosen
	mark = sign_text
	queue_redraw()


## Per le prove: tutto quello che c'è scritto, una cosa per riga.
func shown_text() -> String:
	return "\n".join(PackedStringArray([key_text, title, subtitle, mark, tag]))


## Per le prove: le scritte come vengono disegnate: [testo, grandezza, quanto
## occupa, quanto posto ha] (per il nome la larghezza, per la riga sotto, che
## può andare a capo, l'altezza).
func measured_texts() -> Array:
	var list: Array = []
	var fitted: Array = ChoiceCard.one_line(ElectricUi.title_font(), title, _title_size(), 15, _name_room(), 1.0)
	list.append([fitted[0], fitted[1], ElectricUi.text_width(ElectricUi.title_font(), fitted[0], fitted[1], 1.0), _title_room()])
	if tag != "":
		var used: float = ElectricUi.text_width(ElectricUi.title_font(), fitted[0], fitted[1], 1.0)
		list.append([tag, _tag_size(), _tag_width() + (0.0 if tag_below else used + 10.0), _title_room()])
	if subtitle != "":
		var rect: Rect2 = _note_rect()
		var note_size: int = ChoiceCard.block_size(ElectricUi.small_font(), subtitle, rect.size, _note_size(), NOTE_SMALLEST)
		list.append([subtitle, note_size, ElectricUi.small_font().get_multiline_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, note_size).y, rect.size.y])
	return list


func _process(delta: float) -> void:
	var target: float = 1.0 if _hovering and enabled else 0.0
	if not is_equal_approx(_hover, target):
		_hover = move_toward(_hover, target, delta / HOVER_SECONDS)
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()


func _slant() -> float:
	return SLANT * size.y / REFERENCE


func _title_size() -> int:
	return int(minf(40.0, size.y * (0.62 if subtitle == "" else (0.3 if tag_below else 0.42))))


func _note_size() -> int:
	return int(clampf(size.y * (0.16 if tag_below else 0.21), 13.0, 18.0))


# Dove comincia il testo: dopo il tasto e la faccina.
func _text_left() -> float:
	var x: float = _slant() + 10.0
	if key_text != "":
		x += _key_room() + 4.0
	if picture != null:
		x += size.y * 0.72
	return x


# Quanto è largo al massimo il tasto: più stretto se c'è anche la faccina.
func _key_room() -> float:
	return size.y * (0.36 if picture != null or tag_below else 0.5)


# Quanto posto ha il nome e quanto la riga sotto: il lato destro è storto, e
# più si scende più rientra.
func _title_room() -> float:
	return size.x - _text_left() - _slant() * (0.7 if subtitle == "" else 0.5) - 8.0


# Il posto del nome: quello della riga, meno l'etichetta accanto.
func _name_room() -> float:
	return _title_room() - (_tag_width() + 10.0 if tag != "" and not tag_below else 0.0)


func _note_room() -> float:
	return size.x - _text_left() - _slant() * 0.9 - 6.0


# Quanto è larga l'etichetta accanto al nome.
func _tag_width() -> float:
	return ElectricUi.text_width(ElectricUi.small_font(), tag, _tag_size(), 0.5) + TAG_PAD * 2.0


func _tag_size() -> int:
	return TAG_BELOW_SIZE if tag_below else TAG_SIZE


# Il posto della riga sotto il nome.
func _note_rect() -> Rect2:
	var top: float = 0.6 if tag_below else 0.55
	return Rect2(_text_left() + 2.0, size.y * top, _note_room(), size.y * (0.97 - top))


func _mark_size() -> int:
	return int(clampf(size.y * 0.3, 18.0, 26.0))


func _draw() -> void:
	var tint: Color = accent if enabled else GREY
	var white: Color = ElectricUi.style().white
	var full: Vector2 = size
	var slant: float = _slant()
	var points: PackedVector2Array = PackedVector2Array([Vector2(slant, 0.0), Vector2(full.x, 0.0), Vector2(full.x - slant, full.y), Vector2(0.0, full.y)])
	if _hover > 0.01 or chosen:
		ElectricUi.outline(self, points, Color(tint, 0.26 * maxf(_hover, 0.5 if chosen else 0.0)), 12.0)
	var lit: float = 1.0 if chosen else 0.0
	var left: Color = DARK.lerp(tint, lerpf(0.26, 0.6, lit) + 0.12 * _hover)
	var right: Color = tint.darkened(lerpf(0.5, 0.0, lit) - 0.1 * _hover)
	draw_polygon(points, PackedColorArray([left, right, right.darkened(0.12), left.darkened(0.1)]))
	if chosen:
		ElectricUi.outline(self, points, white, 3.0)
	elif _hover > 0.01:
		ElectricUi.outline(self, points, Color(white, 0.7 * _hover), 2.0)
	var font: Font = ElectricUi.title_font()
	var ink: Color = Color(white, 1.0 if enabled else 0.5)
	var x: float = slant + 8.0
	if key_text != "":
		var key_size: int = ElectricUi.fit(font, key_text, int(full.y * 0.86), _key_room(), 0.0, 18)
		var key_at: Vector2 = Vector2(x, full.y * 0.5 + key_size * 0.33)
		if chosen:
			ElectricUi.letters(self, font, key_at + Vector2(3.0, 3.0), key_text, key_size, Color(DARK, 0.9))
		ElectricUi.letters(self, font, key_at, key_text, key_size, Color(white, 1.0 if chosen else 0.3))
	if picture != null:
		var side: float = full.y * 0.78
		var at: Vector2 = Vector2(_text_left() - side - 2.0, (full.y - side) * 0.5)
		draw_texture_rect(picture, Rect2(at, Vector2(side, side)), false, Color(1.0, 1.0, 1.0, 1.0 if enabled else 0.5))
	var text_x: float = _text_left()
	var name_text: Array = ChoiceCard.one_line(font, title, _title_size(), 15, _name_room(), 1.0)
	var base: float = full.y * 0.5 + int(name_text[1]) * 0.34 if subtitle == "" else full.y * (0.08 if tag_below else 0.2) + int(name_text[1]) * 0.72
	ElectricUi.letters(self, font, Vector2(text_x + 3.0, base + 3.0), name_text[0], name_text[1], Color(DARK, 0.7), 1.0)
	ElectricUi.letters(self, font, Vector2(text_x, base), name_text[0], name_text[1], ink, 1.0)
	if tag != "":
		var after: float = text_x + ElectricUi.text_width(font, name_text[0], name_text[1], 1.0) + 10.0
		var tag_size: int = _tag_size()
		var chip: Rect2 = Rect2(after, base - tag_size - 1.0, _tag_width(), tag_size + 6.0)
		if tag_below:
			chip.position = Vector2(text_x - 4.0, full.y * 0.37)
		draw_colored_polygon(PackedVector2Array([chip.position + Vector2(6.0, 0.0), Vector2(chip.end.x, chip.position.y), chip.end - Vector2(6.0, 0.0), Vector2(chip.position.x, chip.end.y)]), Color(DARK, 0.92))
		ElectricUi.write(self, Vector2(chip.position.x + TAG_PAD, chip.end.y - 5.0), tag, tag_size, TAG_COLOR, 0.0, 0.5)
	if subtitle != "":
		var small: Font = ElectricUi.small_font()
		var rect: Rect2 = _note_rect()
		var note_size: int = ChoiceCard.block_size(small, subtitle, rect.size, _note_size(), NOTE_SMALLEST)
		var height: float = small.get_multiline_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, note_size).y
		var at: Vector2 = Vector2(rect.position.x, rect.position.y + maxf((rect.size.y - height) * 0.5, 0.0) + small.get_ascent(note_size))
		draw_multiline_string(small, at, subtitle, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, note_size, 2, Color(ink, ink.a * 0.92))
	if mark != "":
		var mark_size: int = _mark_size()
		var width: float = ElectricUi.text_width(font, mark, mark_size) + 18.0
		# Sporge dallo spigolo, così non toglie posto al nome.
		var chip: Rect2 = Rect2(full.x - width + 4.0, -mark_lift, width, mark_size + 6.0)
		draw_colored_polygon(PackedVector2Array([chip.position + Vector2(8.0, 3.0), Vector2(chip.end.x + 3.0, chip.position.y + 3.0), chip.end + Vector2(-2.0, 3.0), Vector2(chip.position.x + 3.0, chip.end.y + 3.0)]), Color(DARK, 0.8))
		draw_colored_polygon(PackedVector2Array([chip.position + Vector2(5.0, 0.0), Vector2(chip.end.x, chip.position.y), chip.end - Vector2(5.0, 0.0), Vector2(chip.position.x, chip.end.y)]), white)
		ElectricUi.letters(self, font, Vector2(chip.position.x + width * 0.5, chip.end.y - 5.0), mark, mark_size, DARK, 0.0, 0.5)
