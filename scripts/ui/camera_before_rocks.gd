class_name CameraBeforeRocks
extends CameraRig
## La telecamera com'era prima di stare sopra le rocce (passo K3b di docs/PIANO_CANYON.md):
## copiati da camera_rig.gd di prima (046d406b), dove guarda, i passaggi e dove mette l'occhio.
## Serve solo a CanyonChecksView, per controllare che senza la mappa la telecamera del gioco
## faccia ancora proprio questi conti. Chi cambia apposta uno di questi conti in camera_rig.gd
## lo cambia anche qui, e fa capitare la cosa nuova in _happen di CanyonChecksView, se no il
## confronto non se ne accorge. Di nuovo rispetto ad allora ci sono, apposta, la fine della raffica
## (il Focus riaperto, stesso passo) e, dalla brughiera, quanto si allarga vicino al Colosso
## (_widen) e nell'aria pulita (_opened). Al passo K4 lascia il posto a un confronto fra due
## telecamere del gioco.
## Tutto il resto è ereditato, quindi un cambio lì il confronto NON lo vede: _frame,
## _frame_shot, _target_turn, _travel_share, _shot_monster_now, _aimed_points, _set_mode,
## _emit_ground_view e tutto ciò che ascolta i segnali (on_looked, on_spotlight_changed...).


func _process(delta: float) -> void:
	if _mode == Mode.BURST:
		_phase_time += delta
		_landing = maxf(_landing - delta, 0.0)
		# Dopo l'ultimo colpo: si resta sul finale, poi si torna classica. Vale
		# anche se la coda si è svuotata senza un lancio (il mostro dell'ultima
		# mossa è andato a terra prima di lanciarla): non c'è più niente da aspettare.
		if (_queue_size == 0 or _spotlight != -1) and _landing <= 0.0:
			if _finale_left > 0.0:
				_finale_left -= delta
			else:
				_hold_left -= delta
				if _hold_left <= 0.0:
					_set_mode(Mode.CLASSIC if _spotlight == -1 else Mode.FOCUS)
	var target: Array = _target()
	var target_offset: Vector2 = target[0]
	var target_tilt: float = target[1]
	var target_distance: float = target[2] * (_pull * _widen * _opened if _mode == Mode.CLASSIC else 1.0)
	_punch = move_toward(_punch, 0.0, delta * config.punch_recovery)
	_shake_time += delta
	if _shake_left > 0.0:
		_shake_left = maxf(_shake_left - delta, 0.0)
	var speed: float = config.return_speed if _returning else config.transition_speed
	if _mode == Mode.BURST and _travel_share() > 0.0 and config.burst_style == CameraConfig.BurstStyle.FOLLOW:
		speed = config.follow_speed
	var share: float = 1.0 - exp(-speed * delta)
	var cut: bool = _snap
	if _snap:
		share = 1.0
		_snap = false
	_offset = _offset.lerp(target_offset, share)
	_tilt = lerpf(_tilt, target_tilt, share)
	var target_turn: float = _target_turn()
	_turn = lerpf(_turn, target_turn, share)
	if absf(_turn - target_turn) < SNAP_DEGREES:
		_turn = target_turn
	_distance = lerpf(_distance, target_distance, share)
	if _offset.distance_to(target_offset) < SNAP_DISTANCE:
		_offset = target_offset
	if absf(_tilt - target_tilt) < SNAP_DEGREES:
		_tilt = target_tilt
	if absf(_distance - target_distance) < SNAP_DISTANCE:
		_distance = target_distance
	if terrain != null and free_config != null:
		_lift = lerpf(_lift, terrain.height_at(_tamer + _offset), 1.0 if cut else 1.0 - exp(-free_config.height_follow * delta))
	if _returning and _offset == target_offset and _distance == target_distance and _tilt == target_tilt and _turn == target_turn:
		_returning = false
	_apply()


func _target() -> Array:
	match _mode:
		Mode.FOCUS:
			if _spotlight >= 0 and _spotlight < _monster_positions.size():
				var subject: Vector2 = _monster_positions[_spotlight]
				if _reach > 0.0:
					var pad: float = _reach + config.aim_margin
					var framed: Array = _frame(_aimed_points(subject), pad, config.aim_tilt_degrees, config.focus_distance, config.aim_max_distance)
					return [framed[0] - _tamer, config.aim_tilt_degrees, framed[1]]
				# Il mostro a sinistra, la ruota a destra: si guarda un po' più a destra.
				var width: float = 2.0 * config.focus_distance * tan(deg_to_rad(config.fov_degrees) * 0.5) * _aspect()
				var look: Vector2 = subject + CameraConfig.turn_ground(Vector2.RIGHT, _target_turn()) * width * (0.5 - config.focus_subject_screen_x)
				return [look - _tamer, config.focus_tilt_degrees, config.focus_distance]
		Mode.BURST:
			if _shot_index < _shots.size():
				return _burst_target()
	if _shared != Vector2.INF:
		return [(_shared - _tamer) * 0.5 + CameraConfig.turn_ground(Vector2.UP, _turn) * _shared_view.z, _shared_view.y, _shared_view.x]
	return [Vector2.ZERO, _look_tilt, config.distance]


func _burst_target() -> Array:
	var push: float = 1.0 if _strike else smoothstep(0.0, 1.0, _phase_time / maxf(config.windup_push_seconds, 0.01))
	var close_distance: float = config.windup_distance * (1.0 - config.windup_push * push)
	# La camera guarda proprio il mostro (un po' dietro i piedi, così al centro
	# dello schermo c'è il corpo): da vicino e da basso, centrare l'area nel
	# terreno visto lo spingerebbe in cima allo schermo.
	var subject: Vector2 = _shot_monster_now() + CameraConfig.turn_ground(Vector2(0.0, -WINDUP_LIFT), _look_turn)
	var close_view: Array = [subject - _tamer, config.windup_tilt_degrees, close_distance]
	var travel: float = _travel_share()
	if travel <= 0.0:
		return close_view
	var wide: Array = _frame(_shot_areas[_shot_index], _shot_pads[_shot_index] + config.burst_margin, config.burst_tilt_degrees, config.focus_distance, config.burst_max_distance)
	var wide_view: Array = [wide[0] - _tamer, config.burst_tilt_degrees, wide[1]]
	if config.burst_style == CameraConfig.BurstStyle.CUT:
		return wide_view
	var share: float = smoothstep(0.0, 1.0, travel)
	return [(close_view[0] as Vector2).lerp(wide_view[0], share), lerpf(close_view[1], wide_view[1], share), lerpf(close_view[2], wide_view[2], share)]


func _apply() -> void:
	var look: Vector3 = Vector3(_tamer.x + _offset.x, _lift, _tamer.y + _offset.y)
	# La scossa: un tremolio che si spegne, in due direzioni a velocità diverse.
	if _shake_left > 0.0:
		var fade: float = _shake_left / maxf(config.shake_seconds, 0.001)
		var amount: float = _shake * minf(fade, 1.0) * _shake_share
		look += Vector3(sin(_shake_time * 61.0), 0.0, cos(_shake_time * 47.0)) * amount
	global_position = look + Basis(Vector3.UP, deg_to_rad(_turn)) * CameraConfig.eye_offset_for(_tilt, _distance * (1.0 - _punch))
	if terrain != null and free_config != null:
		global_position.y = maxf(global_position.y, terrain.height_at(Vector2(global_position.x, global_position.z)) + free_config.ground_margin)
	rotation_degrees = Vector3(-_tilt, _turn, 0.0)
	if absf(_tilt - _sent_tilt) >= SNAP_DEGREES * 0.5:
		_sent_tilt = _tilt
		tilt_changed.emit(_tilt)
	if absf(_turn - _sent_turn) >= SNAP_DEGREES * 0.5:
		_sent_turn = _turn
		turn_changed.emit(_turn)
