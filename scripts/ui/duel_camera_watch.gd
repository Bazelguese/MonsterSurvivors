class_name DuelCameraWatch
extends RefCounted
## Per le prove del duello: guarda la camera a ogni fotogramma e tiene il conto di
## quello che chiede docs/superpowers/specs/2026-12-28-camera-duello-design.md:
## quanto corre e quanto gira (stacchi e scosse esclusi), quanto resta ferma, se
## passa addosso a qualcuno, se il boss si vede bene e se chi agisce è in vista.

## Più piano di così è ferma (unità e gradi al secondo).
const STILL: float = 0.02
## Mezzo lato del disegno contato come corpo: largo e alto.
const BODY: Vector2 = Vector2(0.3, 0.42)
const THIN: Vector2 = Vector2(0.18, 0.42)
## Chi agisce si vede se nello schermo c'è almeno questa parte del suo corpo.
const IN_VIEW: float = 0.8
## La barra può sfiorare gli occhi del boss di questa parte (quelli alti, sul contraccolpo).
const GRAZE: float = 0.25

var fastest: float = 0.0
var fastest_turn: float = 0.0
## Il salto più brusco di velocità fra due fotogrammi (unità al secondo).
var jerk: float = 0.0
var frames: int = 0
var still: int = 0
var cuts: int = 0
## Quanto è passata vicino a una figura che si vede (dal mezzo del suo corpo).
var nearest: float = INF
var nearest_who: int = -2
var lowest: float = INF
## Fotogrammi in cui gli occhi del boss sono fuori dallo schermo o sotto la sua
## barra, coperti da un compagno, coperti da chi agisce.
var eyes_out: int = 0
var eyes_covered: int = 0
var eyes_by_actor: int = 0
## Fotogrammi in cui chi agisce non è nello schermo.
var actor_out: int = 0
## Dov'era l'ultima volta che è successo.
var where: Dictionary = {}

var _stage: DuelStage
var _camera: DuelCamera
var _plate: float = 0.0
var _last_eye: Vector3 = Vector3.INF
var _last_view: Basis = Basis.IDENTITY
var _last_rush: Vector3 = Vector3.INF
var _was_cut: bool = false
var _seen_from: Vector3 = Vector3.INF


## plate: fin dove arriva in giù la barra del boss (pixel).
func _init(stage: DuelStage, plate: float) -> void:
	_stage = stage
	_plate = plate
	_camera = stage.get("_camera") as DuelCamera
	_camera.cut.connect(func() -> void: _was_cut = true)


## actor: chi agisce (-2 = nessuno). eyes: se adesso il boss si deve vedere bene.
func step(delta: float, actor: int, eyes: bool) -> void:
	var place: DuelShot = _camera.place()
	var eye: Vector3 = place.eye()
	var view: Basis = place.view()
	if _was_cut:
		_was_cut = false
		cuts += 1
		_last_eye = Vector3.INF
	if _last_eye != Vector3.INF:
		var rush: Vector3 = (eye - _last_eye) / delta
		var turned: float = rad_to_deg(view.z.angle_to(_last_view.z)) / delta
		frames += 1
		still += int(_camera.transform.origin.distance_to(_seen_from) < STILL * delta and turned < STILL)
		_top(&"fastest", rush.length(), actor)
		_top(&"fastest_turn", turned, actor)
		if _last_rush != Vector3.INF:
			_top(&"jerk", rush.distance_to(_last_rush), actor)
		_last_rush = rush
	else:
		_last_rush = Vector3.INF
	_last_eye = eye
	_last_view = view
	_seen_from = _camera.transform.origin
	lowest = minf(lowest, eye.y)
	var count: int = (_stage.get("_fighters") as Array).size()
	for who: int in range(-1, count):
		if not _stage.is_seen(who):
			continue
		var away: float = _stage.figure_of(who).middle().distance_to(eye)
		if away < nearest:
			nearest = away
			nearest_who = who
	var screen: Rect2 = Rect2(Vector2.ZERO, _camera.get_viewport().get_visible_rect().size)
	if actor > -2 and body_of(actor).intersection(screen).get_area() < body_of(actor).get_area() * IN_VIEW:
		actor_out += 1
		where[&"actor_out"] = body_of(actor)
	if not eyes:
		return
	var out: bool = false
	var covered: bool = false
	var by_actor: bool = false
	for box: Rect2 in eyes_on_screen():
		out = out or not screen.encloses(box) or box.position.y + box.size.y * GRAZE < _plate
		for who: int in range(-1, count):
			if not _stage.is_seen(who) or _camera.is_position_behind(_stage.figure_of(who).middle()) or place.depth_of(_stage.figure_of(who).feet) > place.depth_of(_stage.boss_place()):
				continue
			if body_of(who).intersects(box):
				by_actor = by_actor or who == actor
				covered = covered or who != actor
	eyes_out += int(out)
	eyes_covered += int(covered)
	eyes_by_actor += int(by_actor)
	if out:
		where[&"eyes_out"] = eyes_on_screen()[0]


func body_of(who: int) -> Rect2:
	return _on_screen(_stage.figure_of(who), THIN if who < 0 else BODY)


## Gli occhi del boss sullo schermo, uno per uno.
func eyes_on_screen() -> Array[Rect2]:
	var square: Rect2 = _on_screen(_stage.get("_boss") as DuelFigure, Vector2(0.5, 0.5))
	var out: Array[Rect2] = []
	for box: Rect2 in _stage.eyes_boxes():
		out.append(Rect2(square.position + square.size * box.position, square.size * box.size))
	return out


func text() -> String:
	return "%.0f unità/s, %.0f gradi/s, scatto %.1f, ferma %d su %d, stacchi %d, vicina %.1f a %d, bassa %.1f, occhi fuori %d coperti %d da chi agisce %d, chi agisce fuori %d" % [fastest, fastest_turn, jerk, still, frames, cuts, nearest, nearest_who, lowest, eyes_out, eyes_covered, eyes_by_actor, actor_out]


func _top(what: StringName, value: float, actor: int) -> void:
	if value > (get(what) as float):
		set(what, value)
		where[what] = "%s con %d" % [_camera.place().eye(), actor]


func _on_screen(figure: DuelFigure, share: Vector2) -> Rect2:
	var a: Vector2 = _camera.unproject_position(figure.global_transform * Vector3(-figure.side * share.x, figure.side * share.y, 0.0))
	var b: Vector2 = _camera.unproject_position(figure.global_transform * Vector3(figure.side * share.x, -figure.side * share.y, 0.0))
	return Rect2(a, b - a).abs()
