class_name DuelCut
extends Control
## Quello che nel duello copre tutto lo schermo (docs/PIANO_REGIA_DUELLO.md,
## passo G5): il nero da cui comincia, il nome del boss che ruggisce, i lampi.
## Sta sopra la schermata e disegna soltanto: cosa mostrare e quando glielo dice
## la scena (DuelStage) con i suoi segnali. Misure in data/config/duel_hud.tres.

const INK: Color = Color(0.02, 0.015, 0.05)
const CREAM: Color = Color(1.0, 0.98, 0.93)

@export var config: DuelHudConfig

## Quanto corre (Invio tenuto = di più).
var _speed: float = 1.0
## Il nero che si apre: quanto manca, su quanto.
var _curtain: Vector2 = Vector2.ZERO
## Il titolo: {title, subtitle, color, age, seconds}.
var _title: Dictionary = {}
var _flash: Color = Color.TRANSPARENT
var _flash_left: float = 0.0


func _ready() -> void:
	if config == null:
		config = DuelHudConfig.new()
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if is_clear():
		return
	# Il lampo va col tempo vero: con Invio tenuto non diventa uno sfarfallio.
	_flash_left = maxf(_flash_left - delta, 0.0)
	delta *= _speed
	_curtain.x = maxf(_curtain.x - delta, 0.0)
	if not _title.is_empty():
		_title["age"] += delta
		if _title["age"] >= _title["seconds"]:
			_title = {}
	queue_redraw()


# --- Da collegare ai segnali ---

## Al segnale duel_started del duello: niente resta di quello di prima.
func on_duel_started(_setup: DuelSetup, _boss: BossData) -> void:
	_speed = 1.0
	_curtain = Vector2.ZERO
	_flash_left = 0.0
	on_cut_cleared()


## Al segnale pace_changed del duello.
func on_pace_changed(speed: float) -> void:
	_speed = speed


## Ai segnali della scena.
func on_curtain_opened(seconds: float) -> void:
	_curtain = Vector2(seconds, maxf(seconds, 0.01))
	queue_redraw()


func on_title_shown(title: String, subtitle: String, color: Color, seconds: float) -> void:
	_title = {"title": title, "subtitle": subtitle, "color": color, "age": 0.0, "seconds": seconds}
	queue_redraw()


func on_screen_flashed(color: Color) -> void:
	_flash = color
	_flash_left = config.flash_seconds
	queue_redraw()


## Via tutto (il nero però finisce di aprirsi).
func on_cut_cleared() -> void:
	_title = {}
	queue_redraw()


# --- Che cosa si vede (anche per le prove) ---

func is_clear() -> bool:
	return _curtain.x <= 0.0 and _title.is_empty() and _flash_left <= 0.0


## Quanto è nero lo schermo (0-1).
func darkness() -> float:
	return smoothstep(0.0, 1.0, _curtain.x / _curtain.y) if _curtain.y > 0.0 else 0.0


func shown_title() -> String:
	return _title.get("title", "")


## Lo spazio che prende il titolo sullo schermo (vuoto = non c'è).
func title_rect() -> Rect2:
	if _title.is_empty():
		return Rect2()
	return Rect2(config.title_at * size, Vector2(config.title_width * size.x, config.title_height))


# --- Il disegno ---

func _draw() -> void:
	if not _title.is_empty():
		_draw_title()
	if _flash_left > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(_flash, _flash.a * config.flash_alpha * _flash_left / config.flash_seconds))
	if _curtain.x > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, darkness()))


# Una lastra inclinata che entra da sinistra col nome, e in fondo se ne va.
func _draw_title() -> void:
	var age: float = _title["age"]
	var left: float = (_title["seconds"] as float) - age
	var enter: float = 1.0 - pow(1.0 - clampf(age / config.title_in_seconds, 0.0, 1.0), 3.0)
	var leave: float = clampf(left / config.title_in_seconds, 0.0, 1.0)
	var rect: Rect2 = title_rect()
	rect.position.x += -rect.end.x * 1.2 * (1.0 - enter) + age * config.title_drift
	var color: Color = ElectricUi.vivid(_title["color"])
	var skew: float = rect.size.y * 0.28
	draw_colored_polygon(ElectricUi.shape(Rect2(rect.position + Vector2(-26.0, 14.0), rect.size), skew), Color(color, 0.9 * leave))
	draw_colored_polygon(ElectricUi.shape(rect, skew), Color(INK, 0.95 * leave))
	var title: String = _title["title"]
	var subtitle: String = _title["subtitle"]
	var room: float = rect.size.x - 110.0
	var letters: int = ElectricUi.fit(ElectricUi.title_font(), title, config.title_size, room, 2.0)
	var base: Vector2 = rect.position + Vector2(66.0, rect.size.y * (0.5 if not subtitle.is_empty() else 0.62) + letters * 0.1)
	ElectricUi.say(self, base, title, letters, CREAM, color, 0.0, 3.0, leave)
	if not subtitle.is_empty():
		ElectricUi.write(self, base + Vector2(4.0, 46.0), subtitle, 34, Color(CREAM, leave), 0.0)
