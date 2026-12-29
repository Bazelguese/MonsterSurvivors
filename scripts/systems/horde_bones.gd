class_name HordeBones
extends RefCounted
## Gli élite che hanno un corpo con le ossa (EliteBones): un pezzo dell'orda. A ogni fotogramma dice come sta
## ognuno, e nel suo riquadro lascia solo i segni (tondini, rombo, tessere): il disegno lo fa il corpo.
## L'orda resta padrona di posti, tempi e regole: qui si legge soltanto.

## Il riquadro coi segni sta un filo davanti al corpo, in lati del disegno: se no una zampa li coprirebbe.
const SIGNS_FRONT: float = 0.06
## Il verde della tinta che dice allo shader "solo i segni".
const SIGNS_ONLY: float = -1.0

var _horde: Horde
var _poses: Dictionary[int, ElitePose] = {}
# Quando ha dato l'ultimo colpo col corpo: quanto ne restava il fotogramma prima.
var _pops: Dictionary[int, float] = {}


func _init(horde: Horde) -> void:
	_horde = horde


## Chi ha un corpo, da adesso. Agli altri torna il disegno intero.
func wear(ids: PackedInt32Array) -> void:
	var before: Array[int] = _poses.keys()
	for id: int in before:
		if not ids.has(id):
			_poses.erase(id)
			_pops.erase(id)
	for id: int in ids:
		_poses.get_or_add(id, ElitePose.new())
	for i: int in _horde._count:
		if before.has(_horde._elite_id[i]) and not _poses.has(_horde._elite_id[i]):
			_horde._write_look(i)


func wears(id: int) -> bool:
	return _poses.has(id)


## A conti finiti, prima di mandare il disegno.
func tell(sim_delta: float) -> void:
	if _poses.is_empty():
		return
	var told: Dictionary[int, ElitePose] = {}
	for i: int in _horde._count:
		var id: int = _horde._elite_id[i]
		# Quando torna piccolo il disegno è già di un altro (EliteReturn).
		if id < 0 or not _poses.has(id) or _horde._return[i] >= Horde.Return.CHANGING:
			continue
		var pose: ElitePose = _poses[id]
		_read(i, id, pose)
		_leave_signs(i, pose)
		told[id] = pose
	_horde.elite_poses_told.emit(told, sim_delta)


func _read(i: int, id: int, pose: ElitePose) -> void:
	var b: int = i * Horde.STRIDE
	var half: float = _horde._kind_draw_half[_horde._type[i]] * _horde._grown(i)
	pose.side = half * 2.0
	pose.downed = _horde._state[i] == Horde.STATE_DOWNED
	if pose.downed or _horde._rise_left[i] > 0.0:
		pose.place = Vector3(_horde._pos[i].x, 0.0, _horde._pos[i].y) + _horde._slide(i)
	else:
		# In piedi: dov'è il riquadro, che sa già di balzi e contraccolpi.
		pose.place = Vector3(_horde._buffer[b + 3], _horde._buffer[b + 7], _horde._buffer[b + 11]) - _horde._quad_basis.y * half
	var lifted: float = -1.0 if _horde._prey == null else _horde._prey.lift_of(id)
	if lifted >= 0.0:
		pose.place = Vector3(_horde._pos[i].x, lifted, _horde._pos[i].y)
	pose.looks_right = _horde._facing_right[i] == 1
	pose.walks = _horde._vel[i] != Vector2.ZERO and _horde._knock[i] == Vector2.ZERO
	pose.light = _horde._buffer[b + 12] / Horde.SPRITE_TINT
	pose.stunned = _horde._status[i] & Horde.STATUS_STUN != 0
	pose.stone = pose.stunned and _horde._stone[i] == 1
	pose.down_left = _horde._down_left[i] if pose.downed else 0.0
	if lifted >= 0.0:
		# Finché è negli artigli del pipistrello non si rialza.
		pose.down_left = INF
	pose.defeated = _horde._is_defeated_elite(i)
	pose.center = _horde._lying_center(i) if pose.defeated else _horde._pos[i]
	pose.stagger = _horde._stagger[i]
	pose.struck = _horde._pop_left[i] > float(_pops.get(id, 0.0))
	_pops[id] = _horde._pop_left[i]
	pose.flight = Vector2.ZERO
	if _horde._elite_moves.has(id):
		var move: Array = _horde._elite_moves[id]
		pose.flight = Vector2(maxf(move[2], 0.0), (move[3] as float) - (move[4] as float))


# Il riquadro torna dritto coi piedi al loro posto, anche per chi è steso.
func _leave_signs(i: int, pose: ElitePose) -> void:
	var b: int = i * Horde.STRIDE
	var view: Basis = _horde._quad_basis
	var at: Vector3 = pose.place + view.y * pose.side * 0.5 + view.z * SIGNS_FRONT * pose.side
	for k: int in 3:
		_horde._buffer[b + k * 4] = view.x[k] * pose.side
		_horde._buffer[b + k * 4 + 1] = view.y[k] * pose.side
		_horde._buffer[b + k * 4 + 3] = at[k]
	_horde._buffer[b + 13] = SIGNS_ONLY
