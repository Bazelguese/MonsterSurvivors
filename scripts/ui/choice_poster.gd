class_name ChoicePoster
extends Control
## Il poster di una schermata di scelta nello stile "Manifesto" (scelto da
## Davide il 2026-12-22): metà schermo del colore della scelta in evidenza,
## tagliato in diagonale, con la creatura grande ritagliata come un adesivo
## (o l'emblema: i due elementi di una reazione, la stella del domatore), il
## suo nome, una riga di notizie e la frase intera di cosa fa la scelta.
## Cambia quando cambia la scelta in evidenza. Sfuma in basso: la striscia dei
## mostri resta accesa. Solo disegno: cosa mostrare lo dice la schermata.
## Gira a tempo reale.

## Entrata (secondi, e da quanto lontano) e cambio di contenuto.
const ENTER_SECONDS: float = 0.3
const ENTER_FROM: float = 420.0
const SWAP_SECONDS: float = 0.16
const SWAP_FROM: float = 56.0
## Lo spigolo destro: a quanti pixel dal centro dello schermo in alto, e di
## quanto va a destra per ogni pixel in giù. Il bordo bianco.
const EDGE_FROM_CENTER: float = -330.0
const EDGE_LEAN: float = 0.178
const EDGE_WIDTH: float = 10.0
## Dove finisce il colore pieno e dove sparisce (pixel dal fondo).
const FULL_ABOVE: float = 330.0
const ENDS_ABOVE: float = 190.0
## La creatura: lato (pixel) e posto (dal centro dello schermo, dall'alto).
const SPRITE_SIZE: float = 520.0
const SPRITE_AT: Vector2 = Vector2(-890.0, 128.0)
## Nome, notizie e frase: da dove partono (dal centro, dall'alto), quanto
## sono inclinati (gradi), quanto spazio hanno.
const NAME_AT: Vector2 = Vector2(-870.0, 716.0)
const NAME_TILT: float = -5.0
const NAME_ROOM: float = 590.0
const DETAIL_AT: Vector2 = Vector2(-870.0, 792.0)
const DETAIL_ROOM: Vector2 = Vector2(640.0, 78.0)
const DOT_STEP: int = 13
const DARK: Color = Color(0.04, 0.04, 0.08)
const OUTLINE_SHADER: Shader = preload("res://shaders/sticker_outline.gdshader")

static var _dots: ImageTexture = null

var _color: Color = Color.WHITE
var _name: String = ""
var _info: String = ""
var _detail: String = ""
var _emblem: PackedColorArray = PackedColorArray()
var _picture: TextureRect
var _enter: float = 1.0
var _swap: float = 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _ready() -> void:
	_picture = TextureRect.new()
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.size = Vector2(SPRITE_SIZE, SPRITE_SIZE)
	var material_now: ShaderMaterial = ShaderMaterial.new()
	material_now.shader = OUTLINE_SHADER
	_picture.material = material_now
	add_child(_picture)
	_place_picture()


## Cosa mostra: colore, creatura (o null), colori dell'emblema se non c'è la
## creatura, nome, riga di notizie, frase. restart: rientra da sinistra (la
## schermata si è appena aperta).
func show_choice(color: Color, picture: Texture2D, emblem: PackedColorArray, name_text: String, info: String, detail: String, restart: bool = false) -> void:
	var same: bool = _name == name_text and _info == info and _detail == detail and _picture != null and _picture.texture == picture
	_color = ElectricUi.vivid(color)
	_name = name_text
	_info = info
	_detail = detail
	_emblem = emblem
	if _picture != null:
		_picture.texture = picture
	if restart:
		_enter = 0.0
		_swap = 1.0
	elif not same:
		_swap = 0.0
	_place_picture()
	queue_redraw()


## Per le prove: nome, notizie e frase a schermo.
func shown_name() -> String:
	return _name


func shown_info() -> String:
	return _info


func shown_detail() -> String:
	return _detail


## Per le prove: la creatura a schermo (null = emblema).
func shown_picture() -> Texture2D:
	return _picture.texture if _picture != null else null


func _process(delta: float) -> void:
	if _enter >= 1.0 and _swap >= 1.0:
		return
	_enter = minf(_enter + delta / ENTER_SECONDS, 1.0)
	_swap = minf(_swap + delta / SWAP_SECONDS, 1.0)
	_place_picture()
	queue_redraw()


# Di quanto è spostato tutto il poster mentre entra, e il contenuto mentre cambia.
func _enter_shift() -> float:
	return -ENTER_FROM * pow(1.0 - _enter, 3.0)


func _swap_shift() -> float:
	return -SWAP_FROM * pow(1.0 - _swap, 2.0)


func _place_picture() -> void:
	if _picture == null:
		return
	_picture.position = Vector2(size.x * 0.5 + SPRITE_AT.x + _enter_shift() + _swap_shift(), SPRITE_AT.y)
	_picture.modulate.a = _swap * _enter


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place_picture()


func _edge_x(y: float) -> float:
	return size.x * 0.5 + EDGE_FROM_CENTER + y * EDGE_LEAN + _enter_shift()


func _draw() -> void:
	var white: Color = ElectricUi.style().white
	var full: float = maxf(size.y - FULL_ABOVE, 0.0)
	var ends: float = maxf(size.y - ENDS_ABOVE, full)
	var top: Color = _color
	var low: Color = _color.darkened(0.42)
	var gone: Color = Color(_color.darkened(0.6), 0.0)
	var left: float = minf(_enter_shift(), 0.0)
	# La lastra di colore: piena fin sopra la striscia dei mostri, poi sfuma.
	var slab: PackedVector2Array = PackedVector2Array([Vector2(left, 0.0), Vector2(_edge_x(0.0), 0.0), Vector2(_edge_x(full), full), Vector2(left, full)])
	var fade: PackedVector2Array = PackedVector2Array([Vector2(left, full), Vector2(_edge_x(full), full), Vector2(_edge_x(ends), ends), Vector2(left, ends)])
	draw_polygon(slab, PackedColorArray([top, top, low, low]))
	draw_polygon(fade, PackedColorArray([low, low, gone, gone]))
	# Il retino di puntini, più fitto verso l'angolo in alto a sinistra.
	var dots: Texture2D = _dot_texture()
	var uvs: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in slab:
		uvs.append(point / float(DOT_STEP * 4))
	draw_polygon(slab, PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.25), Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 0.45)]), uvs, dots)
	# Il bordo bianco lungo il taglio.
	draw_polygon(PackedVector2Array([Vector2(_edge_x(0.0), 0.0), Vector2(_edge_x(0.0) + EDGE_WIDTH, 0.0), Vector2(_edge_x(full) + EDGE_WIDTH, full), Vector2(_edge_x(full), full)]), PackedColorArray([white, white, white, white]))
	draw_polygon(PackedVector2Array([Vector2(_edge_x(full), full), Vector2(_edge_x(full) + EDGE_WIDTH, full), Vector2(_edge_x(ends) + EDGE_WIDTH, ends), Vector2(_edge_x(ends), ends)]), PackedColorArray([white, white, Color(white, 0.0), Color(white, 0.0)]))
	var shift: float = _enter_shift() + _swap_shift()
	var alpha: float = _swap * _enter
	var center_x: float = size.x * 0.5
	# Senza creatura: l'emblema (i due elementi di una reazione, la stella).
	if _picture.texture == null and not _emblem.is_empty():
		var middle: Vector2 = Vector2(center_x + SPRITE_AT.x + SPRITE_SIZE * 0.5 + shift, SPRITE_AT.y + SPRITE_SIZE * 0.52)
		if _emblem.size() >= 2:
			for k: int in 2:
				var at: Vector2 = middle + Vector2(-78.0 + 156.0 * k, -26.0 + 52.0 * k)
				draw_circle(at, 142.0, Color(DARK, 0.5 * alpha))
				draw_circle(at, 132.0, Color(white, alpha))
				draw_circle(at, 122.0, Color(ElectricUi.vivid(_emblem[k]), alpha))
		else:
			ElectricUi.star(self, middle, 96.0, _emblem[0], alpha)
	# Nome, notizie e frase.
	var font: Font = ElectricUi.title_font()
	var fitted: Array = ChoiceCard.one_line(font, _name.to_upper(), 132, 56, NAME_ROOM, 2.0)
	var name_text: String = fitted[0]
	var name_size: int = fitted[1]
	draw_set_transform(Vector2(center_x + NAME_AT.x + shift, NAME_AT.y), deg_to_rad(NAME_TILT), Vector2.ONE)
	ElectricUi.letters(self, font, Vector2(7.0, 7.0), name_text, name_size, Color(DARK, 0.85 * alpha), 2.0)
	ElectricUi.letters(self, font, Vector2.ZERO, name_text, name_size, Color(white, alpha), 2.0)
	if _info != "":
		var info: Array = ChoiceCard.one_line(ElectricUi.small_font(), _info, 22, 13, NAME_ROOM - 30.0, 0.5)
		var info_width: float = ElectricUi.text_width(ElectricUi.small_font(), info[0], info[1], 0.5)
		var chip: Rect2 = Rect2(4.0, 16.0, info_width + 44.0, 34.0)
		draw_colored_polygon(PackedVector2Array([chip.position + Vector2(10.0, 0.0), Vector2(chip.end.x, chip.position.y), chip.end - Vector2(10.0, 0.0), Vector2(chip.position.x, chip.end.y)]), Color(DARK, 0.94 * alpha))
		ElectricUi.write(self, Vector2(chip.position.x + 22.0, chip.position.y + 25.0), info[0], info[1], Color(white, alpha), 0.0, 0.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _detail != "":
		var small: Font = ElectricUi.small_font()
		var text_size: int = ChoiceCard.block_size(small, _detail, DETAIL_ROOM, 21, 12)
		var at: Vector2 = Vector2(center_x + DETAIL_AT.x + shift, DETAIL_AT.y + small.get_ascent(text_size))
		draw_multiline_string_outline(small, at, _detail, HORIZONTAL_ALIGNMENT_LEFT, DETAIL_ROOM.x, text_size, 3, 5, Color(0.0, 0.0, 0.0, 0.8 * alpha))
		draw_multiline_string(small, at, _detail, HORIZONTAL_ALIGNMENT_LEFT, DETAIL_ROOM.x, text_size, 3, Color(white, alpha))


# Il puntino del retino, fatto una volta sola.
static func _dot_texture() -> Texture2D:
	if _dots == null:
		var image: Image = Image.create(DOT_STEP * 4, DOT_STEP * 4, false, Image.FORMAT_RGBA8)
		image.fill(Color(0.0, 0.0, 0.0, 0.0))
		for cell_y: int in 4:
			for cell_x: int in 4:
				var middle: Vector2 = Vector2(cell_x * DOT_STEP + DOT_STEP * 0.5, cell_y * DOT_STEP + DOT_STEP * 0.5)
				for y: int in range(cell_y * DOT_STEP, (cell_y + 1) * DOT_STEP):
					for x: int in range(cell_x * DOT_STEP, (cell_x + 1) * DOT_STEP):
						var far: float = Vector2(x + 0.5, y + 0.5).distance_to(middle)
						image.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.22 * clampf(2.6 - far, 0.0, 1.0)))
		_dots = ImageTexture.create_from_image(image)
	return _dots
