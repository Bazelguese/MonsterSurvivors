class_name SceneCutWatch
extends Node
## Per le prove delle scene nella tana: a ogni stacco guarda se chi recita si mette in posa già per la telecamera
## nuova. Un fotogramma in ritardo si vede: l'orda coricata, le maschere girate da un'altra parte (visto da
## Davide nel video del Coro, 2026-12-29).

## Passa prima di chi recita (tutti a zero) e dopo chi dirige.
const EARLY: int = -1
## Per quanti fotogrammi dopo uno stacco si guardano le maschere.
const AFTER: int = 6

var _entrance: ZonesEntrance
var _rig: CameraRig
var _choir: ChoirModel
var _shot: int = -1
var _since: int = 0
var _seen: Vector3 = Vector3.INF
var _before: Array[Transform3D] = []

## Quanti stacchi, e in quante la telecamera si è mossa dopo che gli altri l'avevano già guardata.
var cuts: int = 0
var late: int = 0
## Di quanto si sposta (e gira, in gradi) la maschera che si muove di più in un fotogramma, subito dopo uno stacco.
var moved: float = 0.0
var turned: float = 0.0
var where: String = ""
## Di quanto si sposta la telecamera nel fotogramma dopo uno stacco.
var jumped: float = 0.0
var _eye: Vector3 = Vector3.ZERO


func _init(entrance: ZonesEntrance, rig: CameraRig, choir: ChoirModel) -> void:
	_entrance = entrance
	_rig = rig
	_choir = choir
	process_priority = EARLY


func _process(_delta: float) -> void:
	_seen = _rig.global_position


## A fine fotogramma, finché si gioca la scena.
func look(tells: bool = false) -> void:
	# Senza la scossa: la terra può tremare proprio dopo uno stacco, e non è un salto.
	var here: Vector3 = _rig.global_position - _rig._scene_shaken
	if cuts > 1 and _entrance.shot_index() == _shot and _since == 0:
		jumped = maxf(jumped, here.distance_to(_eye))
	_eye = here
	var now: Array[Transform3D] = []
	if _choir != null and _choir.is_visible_in_tree():
		for i: int in _choir._seats.size():
			now.append(_choir.mask_in_world(i))
	if _entrance.shot_index() != _shot:
		_shot = _entrance.shot_index()
		_since = 0
		cuts += 1
		# La prima si apre dal buio, e comincia quando qualcun altro la chiede.
		late += 1 if cuts > 1 and _seen.distance_to(_rig.global_position) > 0.01 else 0
	else:
		_since += 1
		if cuts > 1 and _since <= AFTER and now.size() == _before.size():
			for i: int in now.size():
				var step: float = now[i].origin.distance_to(_before[i].origin)
				var spin: float = rad_to_deg(now[i].basis.orthonormalized().get_rotation_quaternion().angle_to(_before[i].basis.orthonormalized().get_rotation_quaternion()))
				if step > moved or spin > turned:
					where = "inquadratura %d, dopo %d" % [_shot + 1, _since]
				moved = maxf(moved, step)
				turned = maxf(turned, spin)
				if tells and (step > 0.1 or spin > 8.0):
					print("MASCHERA %d, inquadratura %d dopo %d: %.2f, %.0f gradi (%s)" % [i, _shot + 1, _since, step, spin, _choir.current_movement()])
	_before = now
