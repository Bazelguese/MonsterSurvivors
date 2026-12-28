class_name ChoiceList
extends Control
## Le lastre di una scelta (ChoiceSlab), in colonna o in riga (across). Una sola è guardata e si apre: quella
## sotto il mouse, o quella a cui si arriva con W/S e le frecce (A/D in riga); clic o Invio la prendono.
## Il posto aperto è alto uguale per tutte, così passando da una all'altra il mouse resta sopra a quella
## giusta. I tasti coi numeri li legge la schermata. Tempo reale.

## Presa: clic o Invio.
signal picked(index: int)
## Ora si guarda questa.
signal pointed(index: int)

## In riga invece che in colonna.
var across: bool = false
## In riga: quante per riga (0 = tutte), e lo spazio fra una riga e l'altra.
var columns: int = 0
var row_gap: float = 30.0
var gap: float = 34.0
## Di quanto è storta ogni lastra, a turno.
var turns: PackedFloat32Array = PackedFloat32Array([0.0])
## Di quanto ogni lastra comincia più a destra di quella sopra.
var step_x: float = 0.0
## Dove vanno quelle che escono, perché si vedano anche a schermata chiusa.
var ghosts: Control = null

var _slabs: Array[ChoiceSlab] = []
var _cursor: int = -1
var _from: Vector2 = Vector2.ZERO
var _open: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Mette in fila le lastre da from; stagger = ogni quanto entra la prossima.
func fill(slabs: Array[ChoiceSlab], from: Vector2, start: int, stagger: float) -> void:
	clear()
	_slabs = slabs.duplicate()
	_from = from
	_open = 0.0
	for k: int in _slabs.size():
		_slabs[k].delay = stagger * k
		_slabs[k].turn = turns[k % turns.size()]
		_open = maxf(_open, _slabs[k].open_tall())
		add_child(_slabs[k])
	_cursor = -1
	point(start)


func clear() -> void:
	for slab: ChoiceSlab in _slabs:
		if is_instance_valid(slab):
			slab.queue_free()
			if slab.get_parent() != null:
				slab.get_parent().remove_child(slab)
	_slabs = []
	_cursor = -1


## Le lastre escono: quella presa lampeggia, le altre cadono.
func dismiss(index: int) -> void:
	for k: int in _slabs.size():
		var at: Vector2 = _slabs[k].global_position
		remove_child(_slabs[k])
		if ghosts != null:
			ghosts.add_child(_slabs[k])
			_slabs[k].global_position = at
			_slabs[k].leave(k == index)
		else:
			_slabs[k].queue_free()
	_slabs = []
	_cursor = -1


func slabs() -> Array[ChoiceSlab]:
	return _slabs


func cursor() -> int:
	return _cursor


func point(index: int) -> void:
	if index == _cursor or index < 0 or index >= _slabs.size():
		return
	_cursor = index
	for k: int in _slabs.size():
		var is_lit: bool = k == _cursor
		var tall: float = (_slabs[k].short_tall if across or not is_lit else _open)
		_slabs[k].settle(place_of(k), tall, is_lit)
	pointed.emit(_cursor)


## Fin dove arriva la fila.
func bottom() -> float:
	return _slabs[-1].get_rect().end.y if not _slabs.is_empty() else _from.y


## La lastra sotto quel punto (-1 = nessuna).
func slab_at(spot: Vector2) -> int:
	for k: int in _slabs.size():
		if Rect2(place_of(k), _slabs[k].size).grow_individual(20.0, gap * 0.5, 20.0, gap * 0.5).has_point(spot):
			return k
	return -1


## Dove sta la lastra k, senza i suoi movimenti.
func place_of(k: int) -> Vector2:
	if across:
		@warning_ignore("integer_division")
		return _from + Vector2((_slabs[k].wide + gap) * (k % _per_row()), (_slabs[k].short_tall + row_gap) * (k / _per_row()))
	var at: Vector2 = _from
	for n: int in k:
		at += Vector2(step_x, _slabs[n].size.y + gap)
	return at


func _per_row() -> int:
	return maxi(columns if columns > 0 else _slabs.size(), 1)


## I tasti che guardano e prendono. Vero se il tasto era suo.
func press(event: InputEvent) -> bool:
	if _slabs.is_empty():
		return false
	var back: Array[StringName] = [&"move_up", &"ui_up"]
	var on: Array[StringName] = [&"move_down", &"ui_down"]
	if across:
		back = [&"move_left", &"ui_left"]
		on = [&"move_right", &"ui_right"]
	for k: int in 2:
		if event.is_action_pressed(back[k]):
			point(posmod(_cursor - 1, _slabs.size()))
			return true
		if event.is_action_pressed(on[k]):
			point((_cursor + 1) % _slabs.size())
			return true
	if across and _per_row() < _slabs.size():
		for k: int in 2:
			if event.is_action_pressed([&"move_up", &"move_down"][k]) or event.is_action_pressed([&"ui_up", &"ui_down"][k]):
				var next: int = _cursor + _per_row() * (k * 2 - 1)
				point(next if next >= 0 and next < _slabs.size() else _cursor)
				return true
	if event.is_action_pressed(&"focus_accept"):
		picked.emit(_cursor)
		return true
	return false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		point(slab_at((event as InputEventMouseMotion).position))
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var index: int = slab_at(click.position)
		if index >= 0:
			accept_event()
			picked.emit(index)
