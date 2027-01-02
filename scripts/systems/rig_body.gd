class_name RigBody
extends Skeleton3D
## Il corpo di un mostro con le ossa. Legge un RigData, costruisce la maglia e a ogni passo mette le
## ossa in posa: prima il movimento in corso (sfumato con quello di prima), poi le zampe, che si
## piegano da sole perché il piede stia dove deve, poi le parti morbide (coda, orecchie, fiamma),
## che vanno dietro al resto con una molla. Alta 1: la grandezza gliela dà chi la usa.

signal clip_ended(clip: StringName)

# Quanto una zampa si puo' allungare al massimo, rispetto al disegno.
const LONGEST: float = 1.4
const LAYER_GAP: float = 0.004
# Come si chiamano le ossa che spostano solo l'iride.
const IRISES: PackedStringArray = ["eye", "iris", "pupil"]
## I canali di ogni osso in una posa.
const X: int = 0
const Y: int = 1
const TURN: int = 2
const LONG: int = 3
const WIDE: int = 4
const AWAY: int = 5
const CHANNELS: int = 6
const CHANNEL_NAMES: Dictionary = {"x": X, "y": Y, "giro": TURN, "lungo": LONG, "largo": WIDE, "via": AWAY}
const SHUT: float = 0.001
const LOOSE_MAX: float = 38.0
const STEP_MAX: float = 1.0 / 120.0
## Una palpebra è di un occhio se gli passa così vicino (pixel del disegno, oltre al raggio dell'occhio).
const LID_NEAR: float = 7.0

## Quanto sta davanti un pezzo all'altro, in altezze. Va cambiato prima di build.
var layer_gap: float = LAYER_GAP
var data: RigData
var mesh_view: MeshInstance3D
var shadow_view: MeshInstance3D
var clip: StringName = &""
var clip_time: float = 0.0
## Quanto corre il movimento (1 = come è scritto).
var pace: float = 1.0
## Quanto contano le parti morbide (0 = ferme).
var softness: float = 1.0
## Gli umori, sopra al movimento in corso: ognuno è [movimento, quanto conta (0-1), a che secondo è].
var moods: Array[Array] = []

## I passaggi del movimento in corso: quando arrivano davvero, e dove stanno nel movimento.
var _due: PackedFloat32Array
var _marks: PackedFloat32Array
var _since: float = 0.0
## Il movimento è finito, e resta sull'ultima posa.
var _still: bool = false
var _tracks: Dictionary = {}
var _pose: PackedFloat32Array
var _from_pose: PackedFloat32Array
## La posa del solo movimento, prima degli umori: è da lì che si passa al movimento dopo.
var _bare_pose: PackedFloat32Array
var _fade_left: float = 0.0
var _just_started: bool = false  # un movimento nuovo: i giri interi della posa di prima sono da togliere
var _fade_seconds: float = 0.0
var _pivots: PackedVector2Array
var _tips: PackedVector2Array
## Dove sta e come è girato ogni osso adesso (pixel, y in su; gradi, antiorari).
var _at: PackedVector2Array
var _angle: PackedFloat32Array
var _size: PackedVector2Array
var _is_leg: PackedByteArray
var _kept_open: PackedByteArray  # 1 = palpebra che non si chiude, 2 = iride che non si sposta (keep_open)
var _hanging: PackedInt32Array = []  # pendono da una zampa: si mettono dopo di lei
## Per ogni osso, il suo posto fra le parti morbide (-1 = non lo è).
var _soft_of: PackedInt32Array
var _loose_angle: PackedFloat32Array
var _loose_speed: PackedFloat32Array
var _last_turn: PackedFloat32Array
var _last_at: PackedVector2Array
var _last_velocity: PackedVector2Array
## Velocità di chi porta in giro il corpo, in pixel al secondo.
var _carried: Vector2 = Vector2.ZERO
var _fresh: bool = true


func build(rig: RigData, material: Material, shadow: Material) -> void:
	data = rig
	var count: int = data.bone_names.size()
	_pose.resize(count * CHANNELS)
	_from_pose.resize(count * CHANNELS)
	_bare_pose.resize(count * CHANNELS)
	for list: PackedVector2Array in [_pivots, _tips]:
		list.clear()
	for i: int in count:
		_pivots.append(_flip(data.bone_pivots[i * 2]))
		_tips.append(_flip(data.bone_pivots[i * 2 + 1]))
		add_bone(data.bone_names[i])
		set_bone_rest(i, Transform3D(Basis.IDENTITY, _place(_pivots[i])))
	_at = _pivots.duplicate()
	_angle.resize(count)
	_size.resize(count)
	_is_leg.resize(count)
	for k: int in data.legs.size() / 4:
		for j: int in 3:
			_is_leg[data.legs[k * 4 + j]] = 1
	_hanging.clear()
	for i: int in count:
		var parent: int = data.bone_parents[i]
		if _is_leg[i] == 0 and parent >= 0 and (_is_leg[parent] == 1 or _hanging.has(parent)):
			_hanging.append(i)
	var soft: int = data.loose.size() / 4
	_soft_of.resize(count)
	_soft_of.fill(-1)
	for k: int in soft:
		_soft_of[int(data.loose[k * 4])] = k
	_loose_angle.resize(soft)
	_loose_speed.resize(soft)
	_last_turn.resize(soft)
	_last_at.resize(soft)
	_last_velocity.resize(soft)
	for named: String in data.clips:
		_tracks[StringName(named)] = _read_clip(data.clips[named])
	var mesh: ArrayMesh = _make_mesh()
	var skin: Skin = create_skin_from_rest_transforms()
	mesh_view = _view(mesh, skin, material, "Body")
	if shadow != null:
		shadow_view = _view(mesh, skin, shadow, "Shadow")
		shadow_view.extra_cull_margin = 8.0


## Comincia un movimento, passandoci piano in fade secondi. from = a che punto parte (INF = la fine).
func play(named: StringName, fade: float = 0.1, from: float = 0.0) -> void:
	_due = PackedFloat32Array()
	_from_pose = _bare_pose.duplicate()
	_fade_seconds = fade
	_fade_left = fade
	_just_started = true
	clip = named
	_still = false
	clip_time = minf(from, clip_seconds(named))
	if _fresh:
		_read_pose()
		_stand()
		_place_legs()
		_show()


## Comincia un movimento coi suoi passaggi (beats) nei secondi chiesti, uno per tratto; il resto
## va al passo con cui è scritto. Un primo tratto da 0 secondi = parte già dal primo passaggio.
func play_to(named: StringName, seconds: PackedFloat32Array, fade: float) -> void:
	play(named, fade)
	var beats: PackedFloat32Array = (data.clips[String(named)] as Dictionary).get("beats", PackedFloat32Array())
	_due = [0.0]
	_marks = [0.0]
	_since = 0.0
	for k: int in mini(seconds.size(), beats.size()):
		if k == 0 and seconds[0] <= 0.0:
			_marks[0] = beats[0]
			continue
		_due.append(_due[-1] + maxf(seconds[k], 0.001))
		_marks.append(beats[k])
	clip_time = _marks[0]


# A che punto del movimento si è, coi passaggi chiesti.
func _on_time() -> float:
	for k: int in range(1, _due.size()):
		if _since < _due[k]:
			return remap(_since, _due[k - 1], _due[k], _marks[k - 1], _marks[k])
	return _marks[-1] + _since - _due[-1]


## Riprende da dov'è un altro corpo uguale: stesso movimento, stesso punto, stesse parti morbide. Per chi ne
## prende il posto senza che si veda.
func take_over(other: RigBody) -> void:
	play(other.clip, 0.0, other.clip_time)
	pace = other.pace
	_loose_angle = other._loose_angle.duplicate()
	_loose_speed = other._loose_speed.duplicate()
	_last_turn = other._last_turn.duplicate()
	_last_at = other._last_at.duplicate()
	_last_velocity = other._last_velocity.duplicate()
	_fresh = false


func clip_seconds(named: StringName) -> float:
	return (data.clips[String(named)] as Dictionary)["seconds"]


## Quanta strada fa in un secondo a passo normale, per una figura alta side.
func ground_speed(named: StringName, tall: float) -> float:
	var how: Dictionary = data.clips[String(named)]
	return (how["stride"] as float) / (how["seconds"] as float) / data.picture_size * tall


## La spinta che riceve da chi lo porta in giro (pixel al secondo, x + = a destra del disegno).
func carry(velocity: Vector2) -> void:
	_carried = velocity


func move_on(delta: float) -> void:
	if data == null or clip == &"" or delta <= 0.0:
		return
	var how: Dictionary = data.clips[String(clip)]
	var seconds: float = how["seconds"]
	var ended: bool = false
	if _due.is_empty():
		clip_time += delta * pace
	else:
		_since += delta * pace
		clip_time = _on_time()
	if how["loop"]:
		clip_time = fposmod(clip_time, seconds)
	elif clip_time >= seconds:
		clip_time = seconds
		ended = not _still
		_still = true
	_fade_left = maxf(_fade_left - delta, 0.0)
	_read_pose()
	for mood: Array in moods:
		_mix(mood[0], mood[1], mood[2])
	_mix_slow(delta)
	_stand_softly(delta)
	_place_legs()
	_show()
	if ended:
		clip_ended.emit(clip)


## Dove sta un osso adesso: dove gira e la sua punta, nello spazio di questo nodo.
func bone_line(i: int) -> PackedVector3Array:
	var tip: Vector2 = _at[i] + ((_tips[i] - _pivots[i]) * _size[i]).rotated(deg_to_rad(_angle[i]))
	return PackedVector3Array([_place(_at[i]), _place(tip)])


## Quale osso porta quel punto del disegno (quota da sinistra e dall'alto): quello che muove di più
## il punto della maglia più vicino.
func bone_near(point: Vector2) -> int:
	var at: Vector2 = Vector2(1.0 - point.x if data.flipped else point.x, point.y) * data.picture_size
	var best: int = 0
	var far: float = INF
	for n: int in data.points.size():
		var away: float = at.distance_squared_to(Vector2(data.points[n].x, data.points[n].y))
		if away < far:
			far = away
			best = n
	var strongest: int = best * 4
	for j: int in range(best * 4, best * 4 + 4):
		if data.point_weights[j] > data.point_weights[strongest]:
			strongest = j
	return data.point_bones[strongest]


## Dov'è adesso un punto del disegno portato da un osso (quota da sinistra e dall'alto), nello
## spazio di questo nodo.
func carried_point(bone: int, point: Vector2) -> Vector3:
	var rest: Vector2 = _flip(Vector2(1.0 - point.x if data.flipped else point.x, point.y) * data.picture_size)
	return _place(_at[bone] + ((rest - _pivots[bone]) * _size[bone]).rotated(deg_to_rad(_angle[bone])))


## Le ossa che pendono da una zampa senza farne parte.
func hanging_bones() -> PackedInt32Array:
	return _hanging


## I piedi: l'ultimo osso di ogni zampa e i piedini senza gamba (ossa che non dipendono da nessuno).
func feet_bones() -> PackedInt32Array:
	var feet: PackedInt32Array = PackedInt32Array()
	for k: int in data.legs.size() / 4:
		feet.append(data.legs[k * 4 + 2])
	for i: int in range(1, data.bone_parents.size()):
		if data.bone_parents[i] < 0:
			feet.append(i)
	return feet


## Quanto un osso si è spostato da dove sta nel disegno, in pixel.
func moved(i: int) -> Vector2:
	return _at[i] - _pivots[i]


## Tiene aperti questi occhi (com'è scritto in eyes.tres: quota da sinistra e dall'alto, raggio), qualunque cosa
## faccia: a un corpo corrotto non si spengono mai. Con un elenco vuoto le palpebre tornano a chiudersi. Anche l'iride
## resta al suo posto: spostandosi si lascerebbe dietro metà del bagliore.
func keep_open(eyes: PackedVector3Array) -> void:
	_kept_open.resize(_at.size())
	_kept_open.fill(0)
	for i: int in data.bone_names.size():
		if not eyes.is_empty() and IRISES.has(data.bone_names[i]):
			_kept_open[i] = 2
		if not data.bone_names[i].begins_with("lid"):
			continue
		for eye: Vector3 in eyes:
			var at: Vector2 = Vector2(1.0 - eye.x if data.flipped else eye.x, eye.y) * data.picture_size
			var line: Vector2 = Geometry2D.get_closest_point_to_segment(at, data.bone_pivots[i * 2], data.bone_pivots[i * 2 + 1])
			if line.distance_to(at) < eye.z * data.picture_size + LID_NEAR:
				_kept_open[i] = 1


## L'osso i si vede: non è spento né rimpicciolito a un punto.
func is_shown(i: int) -> bool:
	return _size[i].x > SHUT * 2.0 and _size[i].y > SHUT * 2.0


## Il punto più basso della figura adesso, in pixel da terra (y + = in su). Lento: solo per le prove.
func lowest_point() -> float:
	return reach().position.y


## Dove arriva la figura adesso, in pixel dal punto fra i suoi piedi (y + = in su). Lento: non a ogni fotogramma.
func reach() -> Rect2:
	var low: Vector2 = Vector2(INF, INF)
	var high: Vector2 = -low
	var all: PackedVector2Array = places()
	for n: int in all.size():
		# Un pezzo nascosto è ridotto a un punto, e può stare dovunque.
		if _size[data.point_bones[n * 4]].x > SHUT * 1.5:
			low = low.min(all[n])
			high = high.max(all[n])
	return Rect2(low, high - low)


## Dove sta adesso ogni punto della figura, in pixel dal punto fra i suoi piedi (y + = in su). Lento.
func places() -> PackedVector2Array:
	var all: PackedVector2Array = PackedVector2Array()
	for n: int in data.points.size():
		var rest: Vector2 = _flip(Vector2(data.points[n].x, data.points[n].y))
		var at: Vector2 = Vector2.ZERO
		for j: int in range(n * 4, n * 4 + 4):
			var i: int = data.point_bones[j]
			if data.point_weights[j] > 0.0:
				at += data.point_weights[j] * (_at[i] + ((rest - _pivots[i]) * _size[i]).rotated(deg_to_rad(_angle[i])))
		all.append(at)
	return all


# --- Costruzione ---

func _flip(p: Vector2) -> Vector2:
	return Vector2(p.x - data.picture_size * 0.5, data.picture_size - p.y)


func _place(p: Vector2, layer: float = 0.0) -> Vector3:
	return Vector3(p.x / data.picture_size, p.y / data.picture_size, layer * layer_gap)


func _make_mesh() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	var places: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var whole: PackedVector2Array = PackedVector2Array()
	for point: Vector3 in data.points:
		places.append(_place(_flip(Vector2(point.x, point.y)), point.z))
		normals.append(Vector3.BACK)
		var at: Vector2 = Vector2(point.x, point.y) / data.picture_size
		whole.append(Vector2(1.0 - at.x, at.y) if data.flipped else at)
	arrays[Mesh.ARRAY_VERTEX] = places
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = data.uvs
	arrays[Mesh.ARRAY_TEX_UV2] = whole
	arrays[Mesh.ARRAY_BONES] = data.point_bones
	arrays[Mesh.ARRAY_WEIGHTS] = data.point_weights
	arrays[Mesh.ARRAY_INDEX] = data.triangles
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _view(mesh: Mesh, skin: Skin, material: Material, named: String) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.name = named
	view.mesh = mesh
	view.skin = skin
	view.material_override = material
	add_child(view)
	view.skeleton = ^".."
	return view


func _read_clip(how: Dictionary) -> Array:
	var tracks: Array = []
	for track: String in how["tracks"]:
		var parts: PackedStringArray = track.split(".")
		# Una zampa si comanda dal piede, il suo terzo osso: "fn" vuol dire "fn3".
		var bone: int = data.bone_names.find(parts[0])
		if bone < 0:
			bone = data.bone_names.find(parts[0] + "3")
		assert(bone >= 0 and CHANNEL_NAMES.has(parts[1]), "Traccia sconosciuta: " + track)
		tracks.append([bone * CHANNELS + (CHANNEL_NAMES[parts[1]] as int), how["tracks"][track]])
	return tracks


# --- Posa ---

func _read_pose() -> void:
	_pose.fill(0.0)
	var share: float = clip_time / clip_seconds(clip)
	for track: Array in _tracks[clip]:
		var values: PackedFloat32Array = track[1]
		var at: float = share * (values.size() - 1)
		var low: int = mini(int(at), values.size() - 2)
		_pose[track[0]] = lerpf(values[low], values[low + 1], at - low)
	if _just_started:
		_just_started = false
		_drop_whole_turns()
	if _fade_left > 0.0:
		var old: float = smoothstep(0.0, 1.0, _fade_left / _fade_seconds)
		for i: int in _pose.size():
			_pose[i] = lerpf(_pose[i], _from_pose[i], old)
	_bare_pose = _pose.duplicate()


# Dopo una capriola la posa di prima è a 360 gradi e quella nuova a 0: è lo stesso posto, e senza
# togliere il giro intero il corpo si srotolerebbe all'indietro.
func _drop_whole_turns() -> void:
	for c: int in range(TURN, _pose.size(), CHANNELS):
		_from_pose[c] -= 360.0 * roundf((_from_pose[c] - _pose[c]) / 360.0)


# Porta la posa verso quella di un altro movimento, di tanto (1 = del tutto).
func _mix(named: StringName, much: float, second: float) -> void:
	var slow: PackedByteArray = _slow_bones(named)
	if not slow.is_empty():
		_slow[named] = Vector4(_slow.get(named, Vector4.ZERO).x, _slow.get(named, Vector4.ZERO).y, second, much)
	_blend(named, much, second, slow, 0)


# Le ossa lunghe che in quel movimento arrivano più piano ("slow" nei dati: secondi e nomi), come una coda che
# si avvolge: per ogni movimento quanto ci sono arrivate, a che velocità, a che secondo è e dove devono arrivare.
var _slow: Dictionary[StringName, Vector4] = {}
var _slow_of: Dictionary[StringName, PackedByteArray] = {}


func _slow_bones(named: StringName) -> PackedByteArray:
	if not _slow_of.has(named):
		var out: PackedByteArray = PackedByteArray()
		var names: Array = (data.clips[String(named)] as Dictionary).get("slow", [0.0, []])[1]
		if not names.is_empty():
			out.resize(data.bone_names.size())
			for i: int in out.size():
				out[i] = 1 if names.has(data.bone_names[i]) else 0
		_slow_of[named] = out
	return _slow_of[named]


# Partono e si fermano piano, e tornano anche dopo che l'umore è passato.
func _mix_slow(delta: float) -> void:
	for named: StringName in _slow.keys():
		var now: Vector4 = _slow[named]
		var omega: float = 2.0 / maxf((data.clips[String(named)] as Dictionary)["slow"][0], 0.01)
		var off: float = now.x - now.w
		var push: float = (now.y + omega * off) * delta
		var calm: float = exp(-omega * delta)
		var share: float = now.w + (off + push) * calm
		if now.w == 0.0 and share < 0.002:
			_slow.erase(named)
			continue
		_slow[named] = Vector4(share, (now.y - omega * push) * calm, now.z + delta, 0.0)
		_blend(named, clampf(share, 0.0, 1.0), now.z, _slow_bones(named), 1)


# only = quali ossa: quelle segnate così in slow (vuoto = tutte).
func _blend(named: StringName, much: float, second: float, slow: PackedByteArray, only: int) -> void:
	var share: float = second / clip_seconds(named)
	share = fposmod(share, 1.0) if (data.clips[String(named)] as Dictionary)["loop"] else clampf(share, 0.0, 1.0)
	for i: int in _pose.size():
		if slow.is_empty() or slow[i / CHANNELS] == only:
			_pose[i] *= 1.0 - much
	for track: Array in _tracks[named]:
		if not slow.is_empty() and slow[(track[0] as int) / CHANNELS] != only:
			continue
		var values: PackedFloat32Array = track[1]
		var at: float = share * (values.size() - 1)
		var low: int = mini(int(at), values.size() - 2)
		_pose[track[0]] += much * lerpf(values[low], values[low + 1], at - low)


# Tutto tranne le zampe: ogni osso sta dove lo porta quello da cui dipende.
func _stand() -> void:
	for i: int in _at.size():
		if _is_leg[i] == 1:
			continue
		_stand_bone(i, 0.0)


func _stand_bone(i: int, extra: float) -> void:
	var c: int = i * CHANNELS
	var parent: int = data.bone_parents[i]
	var moved: Vector2 = Vector2(-_pose[c + X], _pose[c + Y])
	if not _kept_open.is_empty() and _kept_open[i] == 2:
		moved = Vector2.ZERO
	if parent < 0:
		_at[i] = _pivots[i] + moved
		_angle[i] = _pose[c + TURN] + extra
	else:
		_at[i] = _at[parent] + ((_pivots[i] - _pivots[parent]) * _size[parent]).rotated(deg_to_rad(_angle[parent])) + moved
		_angle[i] = _angle[parent] + _pose[c + TURN] + extra
	var longer: float = _pose[c + LONG]
	if _pose[c + AWAY] > 0.5 or (not _kept_open.is_empty() and _kept_open[i] == 1) or (data.bone_names[i].begins_with("show") and longer < 0.5):
		_size[i] = Vector2(SHUT, SHUT)
	elif data.bone_names[i].begins_with("show"):
		_size[i] = Vector2.ONE
	elif data.bone_names[i].begins_with("lid"):
		_size[i] = Vector2(1.0 + _pose[c + WIDE], clampf(longer, SHUT, 1.0))
	elif data.bone_names[i] == "flame":
		_size[i] = Vector2(1.0 + longer, 1.0)
	else:
		_size[i] = Vector2(1.0 - longer * 0.4 + _pose[c + WIDE], 1.0 + longer)


# Le parti morbide: quando chi le porta gira o accelera, restano indietro e poi tornano.
# Si va in ordine, dal busto alle punte: chi dipende da una parte morbida la segue.
func _stand_softly(delta: float) -> void:
	for bone: int in _at.size():
		var k: int = _soft_of[bone]
		if k < 0:
			if _is_leg[bone] == 0:
				_stand_bone(bone, 0.0)
			continue
		_stand_bone(bone, _loose_angle[k] * softness)
		var parent: int = data.bone_parents[bone]
		var velocity: Vector2 = (_at[bone] - _last_at[k]) / delta + _carried
		var push: Vector2 = velocity - _last_velocity[k]
		var turned: float = wrapf(_angle[parent] - _last_turn[k], -180.0, 180.0)
		_last_at[k] = _at[bone]
		_last_velocity[k] = velocity
		_last_turn[k] = _angle[parent]
		if _fresh:
			continue
		var along: Vector2 = (_tips[bone] - _pivots[bone]).rotated(deg_to_rad(_angle[bone]))
		var kick: float = -rad_to_deg(along.cross(push.limit_length(400.0)) / maxf(along.length_squared(), 1.0)) * 0.35
		var amount: float = data.loose[k * 4 + 1]
		_loose_speed[k] += amount * (kick - turned / delta * minf(delta * 14.0, 1.0))
		var left: float = delta
		while left > 0.0:
			var piece: float = minf(left, STEP_MAX)
			_loose_speed[k] += (-data.loose[k * 4 + 2] * _loose_angle[k] - data.loose[k * 4 + 3] * _loose_speed[k]) * piece
			_loose_angle[k] = clampf(_loose_angle[k] + _loose_speed[k] * piece, -LOOSE_MAX, LOOSE_MAX)
			left -= piece
	_fresh = false


# Coscia e gamba si piegano perché la caviglia arrivi dove dice il movimento; se è troppo
# lontana si allungano un po', e oltre LONGEST il piede si stacca da dove dovrebbe stare.
func _place_legs() -> void:
	for k: int in data.legs.size() / 4:
		var upper: int = data.legs[k * 4]
		var lower: int = data.legs[k * 4 + 1]
		var paw: int = data.legs[k * 4 + 2]
		var parent: int = data.bone_parents[upper]
		var hip: Vector2 = _at[parent] + ((_pivots[upper] - _pivots[parent]) * _size[parent]).rotated(deg_to_rad(_angle[parent]))
		var c: int = paw * CHANNELS
		var goal: Vector2 = _pivots[paw] + Vector2(-_pose[c + X], _pose[c + Y])
		var thigh: Vector2 = _pivots[lower] - _pivots[upper]
		var shin: Vector2 = _pivots[paw] - _pivots[lower]
		var far: float = maxf(hip.distance_to(goal), 1.0)
		var reach: float = (thigh.length() + shin.length()) * 0.9995
		if far > reach * LONGEST:
			goal = hip + (goal - hip) * (reach * LONGEST / far)
			far = reach * LONGEST
		var longer: float = maxf(far / reach, 1.0)
		var a: float = thigh.length() * longer
		var b: float = shin.length() * longer
		far = maxf(far, absf(a - b) + 0.5)
		var bend: float = acos(clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0))
		var way: Vector2 = (goal - hip).normalized()
		var knee: Vector2 = hip + way.rotated(-bend * data.legs[k * 4 + 3]) * a
		_lay(upper, hip, knee, thigh)
		_lay(lower, knee, goal, shin)
		_at[paw] = goal
		_angle[paw] = _pose[c + TURN]
		_size[paw] = Vector2.ONE
	for i: int in _hanging:
		var soft: int = _soft_of[i]
		_stand_bone(i, _loose_angle[soft] * softness if soft >= 0 else 0.0)


# Un osso da un punto a un altro: si gira e, se serve, si allunga.
func _lay(bone: int, from: Vector2, to: Vector2, rest: Vector2) -> void:
	var line: Vector2 = to - from
	_at[bone] = from
	# Si allunga nel verso in cui e' disegnato: in piedi, o steso.
	if absf(rest.y) >= absf(rest.x):
		_size[bone] = Vector2(1.0, sqrt(maxf(line.length_squared() - rest.x * rest.x, 1.0)) / absf(rest.y))
	else:
		_size[bone] = Vector2(sqrt(maxf(line.length_squared() - rest.y * rest.y, 1.0)) / absf(rest.x), 1.0)
	_angle[bone] = rad_to_deg((rest * _size[bone]).angle_to(line))


func _show() -> void:
	for i: int in _at.size():
		set_bone_pose_position(i, _place(_at[i]))
		set_bone_pose_rotation(i, Quaternion(Vector3.BACK, deg_to_rad(_angle[i])))
		set_bone_pose_scale(i, Vector3(_size[i].x, _size[i].y, 1.0))
