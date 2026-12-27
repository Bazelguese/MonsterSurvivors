class_name MenuPlace
extends CanvasLayer
## Una pagina della pausa che sta in un nodo suo (squadra, cimeli): compare e sparisce, tiene per
## sé tasti e mouse, e mentre copre tutto il mondo della partita non si disegna. Quando aprirla e
## chiuderla lo decide PauseMenu. Cosa si guarda, e come, lo mette chi la estende (le funzioni in
## fondo). Nella scena vuole Root e, dentro, Sheet: il foglio delle scritte sopra a tutto.

## Si vuole tornare indietro. Da collegare a PauseMenu.
signal back_wanted
## Per i suoni.
signal moved

## Sotto alla pausa (105), sopra a tutto il resto della partita.
const LAYER: int = 104
const EDGE: float = 64.0
const BOTTOM: float = 1046.0
const KEY_SIZE: int = 24
const KEY_OCHRE: Color = Color(0.941, 0.596, 0.173)
const FADE_SECONDS: float = 0.2
## Appena aperta un clic non conta: potrebbe essere il secondo di un doppio clic.
const CLICK_WAIT: float = 0.3

@onready var _root: Control = $Root
@onready var _sheet: Control = $Root/Sheet

var _is_open: bool = false
var _age: float = 0.0
var _mouse: Vector2 = Vector2.INF
# I comandi in fondo che si possono premere col mouse: dove, e cosa fanno.
var _buttons: Array[Array] = []


func _ready() -> void:
	layer = LAYER
	visible = false
	_root.modulate.a = 0.0
	_sheet.draw.connect(_draw_sheet)
	set_process(false)


func _exit_tree() -> void:
	get_viewport().disable_3d = false


func _process(delta: float) -> void:
	_age += delta
	_root.modulate.a = move_toward(_root.modulate.a, 1.0 if _is_open else 0.0, delta / FADE_SECONDS)
	# Coperto del tutto, il mondo della partita non serve disegnarlo.
	get_viewport().disable_3d = _is_open and _root.modulate.a >= 1.0
	_sheet.queue_redraw()
	if not _is_open and _root.modulate.a <= 0.0:
		visible = false
		_put_away()
		set_process(false)


# Mentre è aperta nessun tasto e nessun clic arriva al gioco o alla pausa.
func _input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouseButton:
		_on_click(event as InputEventMouseButton)
	elif event.is_action_pressed(&"pause_menu"):
		back_wanted.emit()
	else:
		for way: Array in [[&"move_left", &"ui_left", -1], [&"move_up", &"ui_up", -1], [&"move_right", &"ui_right", 1], [&"move_down", &"ui_down", 1]]:
			if event.is_action_pressed(way[0], true) or event.is_action_pressed(way[1], true):
				step(way[2])
				return


## Da collegare al segnale della pausa che chiede questa pagina.
func on_wanted(active: bool) -> void:
	_is_open = active
	if not active:
		return
	_age = 0.0
	_mouse = Vector2.INF
	_lay_out()
	visible = true
	set_process(true)


func is_open() -> bool:
	return _is_open


## Il prossimo da guardare, o quello prima.
func step(way: int) -> void:
	if _count() > 1:
		look_at_one(posmod(_looked_at() + way, _count()))


## Guarda questo.
func look_at_one(which: int) -> void:
	if which == _looked_at():
		return
	_look(which)
	moved.emit()


## Per le prove: i comandi in fondo.
func buttons() -> Array[Array]:
	return _buttons


# Il mouse non sceglie passando, perché chi si guarda si sposta davvero: ci vuole un clic.
func _on_click(click: InputEventMouseButton) -> void:
	if not click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT:
		back_wanted.emit()
	elif click.button_index == MOUSE_BUTTON_LEFT and _age >= CLICK_WAIT:
		for button: Array in _buttons:
			if (button[0] as Rect2).has_point(click.position):
				(button[1] as Callable).call()
				return
		var under: int = _under(click.position)
		if under >= 0:
			look_at_one(under)


# Chi c'è sotto al mouse adesso (-1 = nessuno).
func _pointed() -> int:
	return _under(_mouse) if _is_open and _mouse != Vector2.INF else -1


func _draw_sheet() -> void:
	_paint()
	_buttons.clear()
	var font: Font = ElectricUi.small_font()
	var at: Vector2 = Vector2(EDGE, BOTTOM)
	for word: Array in [["A D", _step_text(), step.bind(1)], ["ESC", "indietro", back_wanted.emit]]:
		if word[0] == "A D" and _count() < 2:
			continue
		var from: float = at.x
		_write(font, at, word[0], KEY_SIZE, KEY_OCHRE)
		at.x += _wide(font, word[0], KEY_SIZE) + 8.0
		_write(font, at, word[1], KEY_SIZE, MenuPage.FAINT)
		at.x += _wide(font, word[1], KEY_SIZE)
		_buttons.append([Rect2(from - 10.0, BOTTOM - 28.0, at.x - from + 20.0, 40.0), word[2]])
		at.x += 34.0


func _wide(font: Font, text: String, size: int) -> float:
	return ElectricUi.text_width(font, text, size)


func _write(font: Font, at: Vector2, text: String, size: int, color: Color) -> void:
	_sheet.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 8, Color(0.0, 0.0, 0.0, 0.75))
	_sheet.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


# --- Da riempire ----------------------------------------------------------------------------

# Si apre: raccogli cosa c'è, e guarda il primo.
func _lay_out() -> void:
	pass


# È svanita: da qui non si disegna più.
func _put_away() -> void:
	pass


# Quanti se ne possono guardare, e quale si guarda.
func _count() -> int:
	return 0


func _looked_at() -> int:
	return 0


func _look(_which: int) -> void:
	pass


# Quale c'è in questo punto (-1 = nessuno).
func _under(_at: Vector2) -> int:
	return -1


# Cosa fanno A e D.
func _step_text() -> String:
	return ""


# Le scritte sopra alla scena.
func _paint() -> void:
	pass
