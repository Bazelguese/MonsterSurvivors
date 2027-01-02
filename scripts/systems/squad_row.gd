class_name SquadRow
extends RefCounted
## I mostri in fila nel patto (PactFilm), la parte della Squadra: chi si può lasciare, campo e riserva. Quello guardato
## fa un passo avanti in luce; chi è stato scelto si volta e se ne va nel buio. È solo da vedere: finita la scena
## SquadCards rimette ognuno com'era. Senza nessuno in fila la squadra non si vede.

const HOP: float = 0.22
const GONE: Color = Color(0.05, 0.05, 0.08)

## Di quanto ognuno sta di lato (da sinistra a destra), e quanto è alto il più alto.
var sides: PackedFloat32Array = PackedFloat32Array()
var tallest: float = 1.0
var config: PactFilmConfig
var _squad: Squad
var _who: PackedInt32Array
var _spots: PackedVector2Array = PackedVector2Array()
var _toward: Vector2 = Vector2.ZERO
var _turn: float = 0.0
var _lit: int = 0
var _steps: PackedFloat32Array = PackedFloat32Array()
var _leaver: int = -1
var _gone: float = 0.0


func _init(squad: Squad, who: PackedInt32Array, film: PactFilmConfig) -> void:
	_squad = squad
	config = film
	_who = who
	_steps.resize(who.size())
	# Spalla a spalla: chi è grosso prende più posto.
	var x: float = 0.0
	for k: int in who.size():
		var size: Vector2 = squad._cards._size(who[k])
		tallest = maxf(tallest, size.y)
		x += size.x * 0.5 + (config.row_gap if k > 0 else 0.0)
		sides.append(x)
		x += size.x * 0.5
	for k: int in who.size():
		sides[k] -= x * 0.5
	for i: int in squad._views.size():
		squad._views[i].visible = false


## Dove stanno, verso chi guardano, e da che parte li si guarda.
func place(spots: PackedVector2Array, toward: Vector2, turn: float) -> void:
	_spots = spots
	_toward = toward
	_turn = turn


func light(index: int) -> void:
	_lit = index


func send_off(index: int) -> void:
	_leaver = index
	_gone = 0.0


## Per le prove.
func spots() -> PackedVector2Array:
	return _spots


func lit() -> int:
	return _lit


func advance(delta: float) -> void:
	if _leaver >= 0:
		_gone += delta
	for k: int in _who.size():
		if k < _spots.size():
			_stand(k, delta)


func _stand(k: int, delta: float) -> void:
	var i: int = _who[k]
	_steps[k] = move_toward(_steps[k], 1.0 if k == _lit else 0.0, delta / config.row_step_seconds)
	var share: float = smoothstep(0.0, 1.0, _steps[k])
	var way: Vector2 = _spots[k].direction_to(_toward)
	var at: Vector2 = _spots[k] + way * share * config.row_step
	var lift: float = sin(PI * _steps[k]) * HOP
	var tint: Color = config.row_tint.lerp(Color.WHITE, share)
	# Guardano verso il mezzo.
	var looks_right: bool = sides[k] < 0.01
	var walked: Vector2 = Vector2.ZERO
	if k == _leaver and _gone > config.leave_turns_at:
		var off: Vector2 = (-way + CameraConfig.turn_ground(Vector2(-0.35 if looks_right else 0.35, 0.0), _turn)).normalized()
		walked = off * config.leave_speed * delta
		at += off * config.leave_speed * (_gone - config.leave_turns_at)
		tint = Color.WHITE.lerp(GONE, clampf((_gone - config.leave_turns_at) / (config.leave_seconds - config.leave_turns_at), 0.0, 1.0))
		lift = 0.0
		looks_right = not looks_right
	_squad._views[i].visible = true
	(_squad._views[i].get_node("Halo") as Node3D).visible = false
	(_squad._views[i].get_node("Ring") as Node3D).visible = false
	_squad._place_view(i, at)
	var sprite: Sprite3D = _squad._view_sprites[i]
	sprite.flip_h = looks_right != _squad._faces_right(i)
	if _squad._is_down(i):
		_squad._lay_down(i, 0.0, delta)
	else:
		_squad._animate(i, _squad.monsters[i], walked, delta)
		sprite.position.y += lift
	sprite.modulate = tint
	if _squad._bones_of(i) != null:
		_squad._bones[i].follow(_squad._shadow_look(i))
		_squad._bones[i].stand_on(_squad._cards._footing(i), _squad._views[i].global_position, _squad._sprite_size(i))
