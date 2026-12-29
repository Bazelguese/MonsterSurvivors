class_name ChoirVoices
extends Node3D
## Quello che il Coro manda addosso da lontano, fatto con le sue facce. Un pezzo di ChoirFighter, nel mondo e
## non nel suo spazio. L'eco: chi canta lascia andare la propria faccia, a bocca aperta, che ti passa
## attraverso. Gli sguardi: un filo per ogni faccia, uno alla volta, finché ti hanno tutti addosso. La
## ventata: l'aria risucchiata, poi buttata fuori. La strada e il tempo di un colpo sono quelli del duello
## (Shot.road e Shot.clock): se qualcuno lo devia, si vede qui. Numeri: ChoirVoicesConfig.

enum Kind { ECHO, GAZE, OWN }

const KINDS: int = 6
const ECHOES: int = 40
const THREADS: int = 48

## Un colpo in volo.
class Shot:
	var kind: Kind = Kind.ECHO
	## Dove passa, a una parte della strada (0-1); e a che parte del suo tempo è (meno di zero = è arrivato).
	var road: Callable
	var clock: Callable
	var share: float = 0.0
	## Da quando è arrivato o è stato fermato (meno di zero = è ancora in volo).
	var over: float = -1.0
	var halted: bool = false
	var color: Color = Color.WHITE
	## Le facce da cui parte (vuoto = dalla bocca grande), e come girano.
	var from: PackedInt32Array = PackedInt32Array()
	var many: int = 0
	var turn: float = 0.0
	var last: PackedVector3Array = PackedVector3Array()

var config: ChoirVoicesConfig
var fighter: ChoirFighter
var _choir: ChoirModel
var _shots: Array[Shot] = []
var _echoes: Array[MultiMesh] = []
var _used: PackedInt32Array = PackedInt32Array()
var _threads: MultiMesh
var _threads_used: int = 0
var _air: MultiMesh
## A che secondo della Voltata è l'aria: partita la ventata, finisce la sua corsa anche se lui fa già altro.
var _gust_at: float = -1.0
var _gust_to: Vector3 = Vector3.ZERO
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _lots: PackedVector4Array = PackedVector4Array()
var _leaders: PackedVector4Array = PackedVector4Array()


func setup(boss: ChoirFighter, choir: ChoirModel, numbers: ChoirVoicesConfig) -> void:
	fighter = boss
	_choir = choir
	config = numbers
	top_level = true
	global_transform = Transform3D.IDENTITY
	_dice.seed = 11
	var skin: ShaderMaterial = ShaderMaterial.new()
	skin.shader = config.echo_shader
	skin.set_shader_parameter(&"cloth", choir.mask_cloth)
	for kind: int in KINDS:
		_echoes.append(_many(choir.kind_mesh(kind), ECHOES, skin))
	_used.resize(KINDS)
	var breath: ShaderMaterial = ShaderMaterial.new()
	breath.shader = config.breath_shader
	var thread: CylinderMesh = CylinderMesh.new()
	thread.top_radius = 1.0
	thread.bottom_radius = 1.0
	thread.height = 1.0
	thread.radial_segments = 4
	thread.rings = 0
	_threads = _many(thread, THREADS, breath)
	# Una lama d'aria: due piramidi lunghe, attaccate per la base.
	var blade: SphereMesh = SphereMesh.new()
	blade.radius = 0.5
	blade.height = 1.0
	blade.radial_segments = 4
	blade.rings = 1
	_air = _many(blade, config.slivers, breath)
	for k: int in config.slivers:
		_lots.append(Vector4(_dice.randf_range(-1.0, 1.0), _dice.randf(), _dice.randf(), _dice.randf()))


func _many(mesh: Mesh, count: int, dress: ShaderMaterial) -> MultiMesh:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = count
	many.visible_instance_count = 0
	many.custom_aabb = AABB(Vector3(-40.0, -2.0, -40.0), Vector3(80.0, 24.0, 80.0))
	var crowd: MultiMeshInstance3D = MultiMeshInstance3D.new()
	crowd.multimesh = many
	crowd.material_override = dress
	crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crowd)
	return many


## Parte un colpo: beat = quale della fila. road e clock come in Shot.
func send(kind: Kind, beat: int, road: Callable, clock: Callable, color: Color) -> void:
	var shot: Shot = Shot.new()
	shot.kind = kind
	shot.road = road
	shot.clock = clock
	shot.color = config.echo_color.lerp(color, config.echo_tint)
	shot.turn = _dice.randf() * TAU
	var face: bool = _choir.form == ChoirModel.Form.FACE
	match kind:
		Kind.OWN:
			shot.from = PackedInt32Array([_choir.config.late])
		Kind.GAZE:
			shot.from = _choir.gazers(config.gazes_face)
		Kind.ECHO:
			var counts: PackedInt32Array = config.singers_face if face else config.singers
			shot.many = counts[clampi(beat, 0, counts.size() - 1)]
			if not face:
				shot.from = _choir.singers(beat, shot.many)
	if shot.kind != Kind.ECHO or not face:
		shot.many = shot.from.size()
	_shots.append(shot)


## Qualcosa li ha fermati: si disfano dove sono.
func halt() -> void:
	for shot: Shot in _shots:
		shot.halted = true


func clear() -> void:
	_shots.clear()
	_draw(0.0)
	_gust_at = -1.0
	_air.visible_instance_count = 0


## Quanti sono ancora in giro.
func flying() -> int:
	return _shots.size()


## Quante facce, quanti fili e quante lame d'aria si vedono adesso.
func shown() -> Vector3i:
	var faces: int = 0
	for many: MultiMesh in _echoes:
		faces += many.visible_instance_count
	return Vector3i(faces, _threads.visible_instance_count, _air.visible_instance_count)


## Dove stanno le facce in volo adesso (solo le prime, non le copie dietro), con quanto sono grandi.
func leaders() -> PackedVector4Array:
	return _leaders


func advance(seconds: float) -> void:
	for shot: Shot in _shots:
		if shot.over < 0.0:
			var share: float = shot.clock.call()
			if share < 0.0 or shot.halted:
				shot.over = 0.0
			else:
				shot.share = share
		else:
			shot.over += seconds
	_shots = _shots.filter(func(shot: Shot) -> bool:
		return shot.over < (config.thread_seconds if shot.kind == Kind.GAZE else config.past_seconds))
	_draw(seconds)


func _draw(_seconds: float) -> void:
	_used.fill(0)
	_threads_used = 0
	_leaders.clear()
	for shot: Shot in _shots:
		if shot.kind == Kind.GAZE:
			_draw_gazes(shot)
		else:
			_draw_echoes(shot)
	for kind: int in KINDS:
		_echoes[kind].visible_instance_count = _used[kind]
	_threads.visible_instance_count = _threads_used


# --- L'eco ---

func _draw_echoes(shot: Shot) -> void:
	var own: bool = shot.kind == Kind.OWN
	var mouth: bool = shot.from.is_empty()
	var sizes: Vector2 = config.own_size if own else (config.echo_size_face if mouth else config.echo_size)
	var tall: float = _choir.mask_tall()
	var copies: int = config.own_trail if own else config.trail
	var end: Vector3 = shot.road.call(1.0) if shot.over < 0.0 else shot.last[1]
	var before: Vector3 = shot.road.call(0.85) if shot.over < 0.0 else shot.last[0]
	shot.last = PackedVector3Array([before, end])
	var ahead: Vector3 = (end - before).normalized()
	# Una dritta sul bersaglio e le altre in cerchio, larghe abbastanza da non toccarsi.
	var room: float = sizes.y * tall * config.echo_room
	var ring: float = maxf(room, room * 0.5 / sin(PI / maxi(shot.many - 1, 3)))
	var side: Vector3 = ahead.cross(Vector3.UP).normalized()
	var up: Vector3 = side.cross(ahead)
	for k: int in shot.many:
		var source: Transform3D = _mouth_place(ahead) if mouth else _choir.mask_in_world(shot.from[k])
		var angle: float = shot.turn + TAU * k / maxi(shot.many - 1, 1)
		var off: Vector3 = (side * cos(angle) + up * sin(angle)) * ring if k > 0 else Vector3.ZERO
		var kind: int = (k + int(shot.turn * 7.0)) % KINDS if mouth else _choir.kind_of(shot.from[k])
		var first: Vector3 = Vector3.INF
		for c: int in copies + 1:
			var share: float = clampf(shot.share - c * config.trail_gap, 0.0, 1.0)
			var along: float = share * share * share
			var there: float = smoothstep(0.0, 0.5, along)
			var road: Vector3 = shot.road.call(along) if shot.over < 0.0 else before.lerp(end, (along - 0.85) / 0.15) if along > 0.85 else end
			# Prima si stacca in avanti, poi cresce: se no taglierebbe le facce lì attorno.
			var grown: float = there * there if own else there
			var size: float = lerpf(sizes.x, sizes.y, grown) * tall
			var free: Vector3 = source.origin + source.basis.z.normalized() * (size * (config.own_free if own else config.echo_free) * smoothstep(config.echo_opens.x, config.echo_opens.y, share))
			var at: Vector3 = free.lerp(road + off, there)
			var dense: float = config.echo_dense * smoothstep(config.echo_opens.x, config.echo_opens.y, share) * pow(config.trail_fade, c)
			if shot.over >= 0.0:
				var gone: float = clampf(shot.over / config.past_seconds, 0.0, 1.0)
				dense *= 1.0 - gone
				at += ahead * (config.past_reach * gone * (0.15 if shot.halted else 1.0))
				size *= lerpf(1.0, config.past_grows if own or shot.halted else 1.1, gone)
			if c == 0:
				first = at
				if dense > 0.02:
					_leaders.append(Vector4(at.x, at.y, at.z, size))
			else:
				# Finché è addosso a quella davanti non si vede.
				dense *= smoothstep(0.35, 0.9, at.distance_to(first) / (size * c))
			if dense <= 0.02:
				continue
			var way: Vector3 = source.basis.z.normalized().slerp(ahead, there) if source.basis.z.normalized().dot(ahead) > -0.98 else ahead
			var eye: Camera3D = get_viewport().get_camera_3d()
			if eye != null:
				way = way.slerp((eye.global_position - at).normalized(), (config.own_shows if own else config.echo_shows) * there)
			_put_echo(kind, Transform3D(Basis.looking_at(-way, Vector3.UP).scaled_local(Vector3.ONE * size), at), Color(shot.color, dense), config.smear * there * (0.4 if own else 1.0), smoothstep(0.1, 0.4, share))


func _mouth_place(ahead: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(-ahead, Vector3.UP), fighter.throat())


func _put_echo(kind: int, place: Transform3D, color: Color, smear: float, mouth: float) -> void:
	var rank: int = _used[kind]
	if rank >= ECHOES:
		return
	_used[kind] = rank + 1
	_echoes[kind].set_instance_transform(rank, place)
	_echoes[kind].set_instance_color(rank, color)
	_echoes[kind].set_instance_custom_data(rank, Color(smear, mouth, 0.0, 0.0))


# --- Lo sguardo ---

func _draw_gazes(shot: Shot) -> void:
	var end: Vector3 = shot.last[0] if shot.over >= 0.0 else fighter.aimed_at(shot.road.call(1.0))
	shot.last = PackedVector3Array([end])
	var share: float = 1.0 if shot.over >= 0.0 else shot.share
	var hot: float = smoothstep(config.thread_strikes, 1.0, share)
	var fade: float = 1.0 - clampf(shot.over / config.thread_seconds, 0.0, 1.0)
	for k: int in shot.many:
		var lit: float = float(k) / maxi(shot.many - 1, 1) * config.thread_all
		if share < lit or _threads_used >= THREADS:
			continue
		var from: Vector3 = _choir.eye_of(shot.from[k])
		var lot: Vector4 = _lots[k]
		var to: Vector3 = end + Vector3(lot.x, (lot.y - 0.5) * 2.0, lot.z * 2.0 - 1.0) * config.thread_spread
		var line: Vector3 = to - from
		var big: float = config.thread_big if _choir.is_pupil(shot.from[k]) else 1.0
		# Appena si accende guizza, poi resta sottile.
		var wide: float = lerpf(config.thread.x * (1.0 + 2.5 * (1.0 - smoothstep(0.0, 0.08, share - lit))), config.thread.y, hot) * big * fade
		var y: Vector3 = line.normalized()
		var x: Vector3 = y.cross(Vector3.UP).normalized()
		var color: Color = config.thread_color.lerp(config.thread_hot, hot)
		_threads.set_instance_transform(_threads_used, Transform3D(Basis(x * wide, line, y.cross(x) * wide), from + line * 0.5))
		_threads.set_instance_color(_threads_used, Color(color, fade))
		_threads_used += 1


# --- La ventata ---

## La Voltata è a at secondi del suo movimento, e colpisce target (meno di zero = sta facendo altro).
func blow(at: float, target: Vector3, seconds: float) -> void:
	if at >= 0.0:
		_gust_at = at
		_gust_to = target
	elif _gust_at >= config.gust.x:
		_gust_at += seconds
	else:
		_gust_at = -1.0
	if _gust_at > config.gust.y:
		_gust_at = -1.0
	_draw_air(_gust_at, _gust_to)


func _draw_air(at: float, target: Vector3) -> void:
	var drawn: int = 0
	if at >= config.inhale.x and at <= config.gust.y:
		var from: Vector3 = fighter.global_position
		var way: Vector3 = (target - from) * Vector3(1.0, 0.0, 1.0)
		var far: float = way.length()
		way /= maxf(far, 0.01)
		var side: Vector3 = way.cross(Vector3.UP)
		for k: int in config.slivers:
			var lot: Vector4 = _lots[k]
			var out: bool = at >= config.gust.x
			var span: Vector2 = config.gust if out else config.inhale
			var each: float = config.gust_each if out else config.inhale_each
			# La ventata parte tutta insieme e poi si dirada; il risucchio cresce.
			var starts: float = span.x + (lot.w * lot.w if out else sqrt(lot.w)) * (span.y - span.x - each)
			var gone: float = (at - starts) / each
			if gone <= 0.0 or gone >= 1.0:
				continue
			var dust: bool = k % 3 == 0
			var spread: Vector3 = side * lot.x * config.gust_wide + Vector3.UP * (0.12 + (lot.y * lot.y * 0.5 if dust else lot.y) * config.gust_tall)
			var there: Vector3 = from + way * (far + config.gust_beyond * (lot.z if out else lot.z * 0.4 - 0.2)) + spread
			# Entra ed esce dalle maschere, che di dietro sono cave.
			var near: Vector3 = _choir.mask_in_world((k * 7) % _choir.masks_shown()).origin
			var place: Vector3
			var run: Vector3
			if out:
				place = near.lerp(there, gone)
				run = there - near
			else:
				place = there.lerp(near, gone * gone)
				run = near - there
			var swell: float = sin(gone * PI)
			var long: float = config.sliver.x * (0.6 + 0.8 * lot.z) * (1.0 if out else 0.6) * swell
			var thick: float = config.sliver.y * (2.4 if dust else 1.0) * swell
			var y: Vector3 = run.normalized()
			var x: Vector3 = y.cross(Vector3.UP).normalized()
			_air.set_instance_transform(drawn, Transform3D(Basis(x * thick, y * long * (0.35 if dust else 1.0), y.cross(x) * thick), place))
			_air.set_instance_color(drawn, Color(config.dust_color if dust else config.air_color, 0.95 if dust else 0.7))
			drawn += 1
	_air.visible_instance_count = drawn
