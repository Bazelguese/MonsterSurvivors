class_name EndScreen
extends CanvasLayer
## La fine della partita (progetto F1, docs/superpowers/specs/2026-12-27-schermate-mancanti-design.md):
## "La notte" se è persa, "L'alba" se è vinta, con la strada fatta, i numeri, la squadra e cosa fare
## adesso. Sta sia nella partita sia nella scena del duello col boss. Gira a tempo vero.

signal again_wanted
signal change_wanted
signal title_wanted
## Per i suoni.
signal moved(forward: bool)

const AGAIN: StringName = &"again"
const CHANGE: StringName = &"change"
const TITLE: StringName = &"title"

@export var config: EndScreenConfig

@onready var _root: Control = $Root
@onready var _sky: ColorRect = $Root/Sky
@onready var _road: EndRoad = $Root/Road
@onready var _page: EndPage = $Root/Page

var _rows: Array[MenuRow] = []
var _looked: int = 0
var _story: RunStory
var _age: float = -1.0
var _chosen: bool = false


func _ready() -> void:
	visible = false
	_root.modulate.a = 0.0
	_road.config = config
	_page.config = config
	_shade(&"sun", Vector2(config.end_x, config.horizon))
	set_process(false)


func _process(delta: float) -> void:
	_age += delta
	_root.modulate.a = minf(_age / config.fade_seconds, 1.0)
	# Coperto del tutto, il mondo di sotto non serve disegnarlo.
	get_viewport().disable_3d = _root.modulate.a >= 1.0
	_shade(&"rise", smoothstep(0.0, 1.0, _age / config.rise_seconds))
	if _root.modulate.a >= 1.0:
		_road.move_on(delta)
	_page.move_on(delta)


func _exit_tree() -> void:
	get_viewport().disable_3d = false


# Mentre è aperta tasti e clic non arrivano a nessun altro.
func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if event is InputEventMouseMotion:
		var pointed: int = _page.option_at((event as InputEventMouseMotion).position)
		if pointed >= 0:
			_look(pointed)
		return
	get_viewport().set_input_as_handled()
	if _age < config.key_wait or _chosen:
		return
	if event.is_action_pressed(&"restart_run"):
		_choose(AGAIN)
	elif event.is_action_pressed(&"change_squad"):
		_choose(CHANGE)
	elif event.is_action_pressed(&"pause_menu"):
		_choose(TITLE)
	elif event.is_action_pressed(&"move_up") or event.is_action_pressed(&"ui_up"):
		_look(posmod(_looked - 1, _rows.size()))
	elif event.is_action_pressed(&"move_down") or event.is_action_pressed(&"ui_down"):
		_look(posmod(_looked + 1, _rows.size()))
	elif event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"focus"):
		_choose(_rows[_looked].id)
	elif event is InputEventMouseButton:
		var click: InputEventMouseButton = event as InputEventMouseButton
		var under: int = _page.option_at(click.position)
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT and under >= 0:
			_look(under)
			_choose(_rows[under].id)


## Da collegare al segnale story_told di StoryKeeper.
func on_story_told(told: RunStory) -> void:
	_story = told
	_rows = [MenuRow.of(AGAIN, _story.again_text, "R"), MenuRow.of(CHANGE, "Cambia squadra", "C"), MenuRow.of(TITLE, "Torna al titolo", "ESC")]
	_looked = 0
	_age = 0.0
	_chosen = false
	_shade(&"dawn", 1.0 if _story.won else 0.0)
	_shade(&"rise", 0.0)
	_road.tell(_story)
	_page.tell(_story, _rows)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	set_process(true)


func is_open() -> bool:
	return _age >= 0.0


## Tutto già in mostra (per le prove e le foto).
func finish() -> void:
	_age = maxf(_age, config.rise_seconds)
	_road.finish()


func story() -> RunStory:
	return _story


func road() -> EndRoad:
	return _road


func page() -> EndPage:
	return _page


func looked() -> int:
	return _looked


func _look(which: int) -> void:
	if which == _looked:
		return
	_looked = which
	_page.look(which)
	moved.emit(false)


func _choose(id: StringName) -> void:
	_chosen = true
	moved.emit(true)
	if id == AGAIN:
		again_wanted.emit()
	elif id == CHANGE:
		change_wanted.emit()
	else:
		title_wanted.emit()


func _shade(what: StringName, value: Variant) -> void:
	(_sky.material as ShaderMaterial).set_shader_parameter(what, value)
