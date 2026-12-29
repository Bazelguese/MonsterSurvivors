class_name ChoirMovesChecks
extends RefCounted
## Le prove dei movimenti del Coro, un pezzo della sua vetrina (ChoirModelTest). Ogni movimento si gioca intero,
## contro ogni bersaglio se è un colpo, e a ogni fotogramma si guarda che niente scatti, si incastri o finisca
## sotto terra. Si lancia a pezzi: --moves=embrace,canon (vuoto = tutti).

const STRIKES: Array[StringName] = [&"embrace", &"canon", &"turn", &"stare", &"voice"]
const OTHERS: Array[StringName] = [&"twitch", &"hit", &"fall", &"rise", &"split", &"die"]
## Quelli della tana: lo si guarda dall'alto, e il bersaglio è più vicino e può stare ovunque (distanza, gradi).
const LAIR_STRIKES: Array[StringName] = [&"plunge", &"scythe", &"breath"]
const LAIR_OTHERS: Array[StringName] = [&"waits", &"glance", &"pressed", &"chorus", &"asleep", &"wake"]
const LAIR_SPOTS: Array[Vector2] = [Vector2(2.8, 0.0), Vector2(4.1, 8.0), Vector2(3.05, 72.0), Vector2(3.05, -72.0)]
const LAIR_VIEW: Vector4 = Vector4(30.0, 38.0, 0.0, 3.0)
## Quelli delle scene della tana (tools/choir_scene.py): dove sta la telecamera, nello spazio del corpo, e cosa c'è prima.
const SCENES: Dictionary[StringName, Vector3] = {&"one": Vector3(0.0, 1.8, 6.0), &"all": Vector3(0.0, 1.9, 6.6), &"unfolds": Vector3(-6.7, 2.1, 4.7), &"rings": Vector3(0.35, 0.35, 2.9), &"lies": Vector3(0.0, 1.7, 4.0), &"gets_up": Vector3(3.0, 2.5, 9.0)}
const BEFORE: Dictionary[StringName, StringName] = {&"one": &"asleep", &"all": &"one", &"unfolds": &"all", &"rings": &"waits"}
## In questa si stacca quando il movimento è già a questo secondo.
const CUT_IN: Dictionary[StringName, float] = {&"rings": 1.0}
const TAMER_FAR: float = 4.4
## Non colpisce nessuno della squadra: qui non si guarda chi investe.
const NOBODY: int = -2
const FRAME: float = 1.0 / 60.0
## Ogni quanti fotogrammi si cercano gli incastri: sono i conti lunghi.
const EVERY: int = 6
## Per quanti secondi due facce possono sfiorarsi mentre il corpo si butta avanti.
const BRUSH_SECONDS: float = 0.55
## Uno scatto: un passo grande così (misure del modello), e tante volte più grande di quelli vicini.
const JUMP: float = 0.16
const JUMP_TIMES: float = 2.6
## Quanto può andare sotto terra l'orlo di una maschera che sbatte.
const UNDER: float = -0.03
## Quanto è grosso un mostro, e quanto il corpo può entrare nel suo spazio se non è lui il bersaglio.
const MONSTER: float = 0.32
const LATE_BEAT: float = 0.03
## Quando l'Abbraccio arriva: quanto è vicina al bersaglio la faccia più vicina, e quante gli stanno attorno.
const HUG: float = 0.75
const HUG_WIDE: float = 1.5
const HUGGING: int = 5

var _test: Node
var _choir: ChoirModel
var _stage: DuelStage
var _beats: PackedFloat32Array = PackedFloat32Array()
var _clock: float = 0.0
var _closest: float = INF
var _around: int = 0
var _view: Vector4 = Vector4.ZERO


func _init(test: Node, choir: ChoirModel, stage: DuelStage) -> void:
	_test = test
	_choir = choir
	_stage = stage
	_choir.landed.connect(_on_landed)


func _on_landed(_id: StringName, _beat: int, at: Vector3) -> void:
	_beats.append(_clock)
	var heart: Vector3 = _choir.to_local(at) + Vector3.UP * 0.4
	_closest = INF
	_around = 0
	for i: int in _choir.masks_shown():
		var away: float = _choir.mask_place(i).origin.distance_to(heart)
		_closest = minf(_closest, away)
		_around += int(away < HUG_WIDE)


func run(only: PackedStringArray) -> void:
	for face: bool in [false, true]:
		var tail: String = ChoirModel.OF_FACE if face else ""
		for id: StringName in STRIKES:
			if only.is_empty() or only.has(id + tail):
				for on: int in int(_test.call(&"_monsters")) + 1:
					_strike(id, face, on)
		if not face:
			for id: StringName in LAIR_STRIKES:
				if only.is_empty() or only.has(id):
					for spot: Vector2 in LAIR_SPOTS:
						_lair_strike(id, spot)
			for id: StringName in LAIR_OTHERS:
				if only.is_empty() or only.has(id):
					_lair_other(id)
			for id: StringName in SCENES:
				if only.is_empty() or only.has(id):
					_scene_move(id)
		for id: StringName in OTHERS:
			if (only.is_empty() or only.has(id + tail)) and not (face and id == &"split"):
				_other(id, face)


# Pronto in quella forma, a riposo, che guarda chi si dice (-1 = chi gioca).
func _ready_as(face: bool, on: int) -> void:
	_test.set(&"_on", on)
	# Da dove lo si guarda: le facce scivolano da quella parte. --from=giro,inclinazione ne prova altri.
	var from: PackedFloat64Array = (_test.call(&"_option", "--from=") as String).split_floats(",", false)
	if from.size() == 2:
		_test.set(&"_view", Vector4(19.0, from[1], from[0], 4.2))
	elif _view != Vector4.ZERO:
		_test.set(&"_view", _view)
	_test.call(&"_look")
	_choir.set_expression(ChoirModel.Look.OWN)
	_choir.set_form(ChoirModel.Form.FACE if face else ChoirModel.Form.BODY)
	_choir.reset()
	_run(0.5)


func _run(seconds: float) -> void:
	for k: int in roundi(seconds / FRAME):
		_choir.advance(FRAME)
		_clock += FRAME


func _strike(id: StringName, face: bool, on: int) -> void:
	var name: String = "%s%s su %s" % [id, " (volto)" if face else "", "il domatore" if on == _test.call(&"_monsters") else "il mostro %d" % (on + 1)]
	var target: Vector3 = _stage.figure_of(on).home
	_ready_as(face, on)
	# Prima l'agguato: tenuto a lungo, deve reggere senza incastri.
	_choir.poise(id, target)
	_watch(name + ", l'agguato", _choir.length_of(StringName(ChoirModel.READY + id)) + 1.4, on)
	# Poi il colpo, che parte da lì e arriva quando gli si dice.
	_beats.clear()
	_clock = 0.0
	var wanted: float = 0.8
	var first: float = _choir.strike(id, target, wanted)
	var move: ChoirMove = _choir._mover.move
	var long: float = first + move.seconds - move.hits[0]
	_watch(name, long + 0.8, on)
	_test.call(&"_expect", _beats.size() == move.hits.size() and absf(_beats[0] - first) <= LATE_BEAT and absf(first - wanted) < 0.25, "%s: arriva quando deve (detto %.2f, chiesto %.2f, arrivato %s)" % [name, first, wanted, _beats])
	if id == &"embrace":
		_test.call(&"_expect", _closest < HUG and _around >= HUGGING, "%s: gli arriva addosso (la faccia più vicina a %.2f, %d attorno)" % [name, _closest, _around])
	_test.call(&"_expect", _choir.current_movement() == &"", "%s: poi torna a riposo" % name)


# Come nella tana: guardano sempre chi gioca.
func _ready_in_lair() -> void:
	_view = LAIR_VIEW
	_ready_as(false, -1)
	_view = Vector4.ZERO
	_choir.watch_viewer()
	_choir.play(&"waits")
	_run(1.0)


func _lair_strike(id: StringName, spot: Vector2) -> void:
	var name: String = "%s nella tana, a %.1f e %.0f gradi" % [id, spot.x, spot.y]
	var target: Vector3 = _choir.to_global(Vector3(0.0, 0.0, spot.x).rotated(Vector3.UP, deg_to_rad(spot.y)))
	_ready_in_lair()
	_choir.poise(id, target)
	_watch(name + ", l'agguato", 1.6, NOBODY)
	_beats.clear()
	_clock = 0.0
	var first: float = _choir.strike(id, target, 0.6)
	_run(first + 0.05)
	var head: Vector3 = _choir.spine_at(0.96)
	var off: float = Vector2(head.x, head.z).distance_to(Vector2(_choir.to_local(target).x, _choir.to_local(target).z))
	_test.call(&"_expect", _beats.size() == 1 and absf(_beats[0] - first) <= LATE_BEAT, "%s: arriva quando deve (%.2f, %s)" % [name, first, _beats])
	_test.call(&"_expect", off < 0.3 and head.y < 0.6, "%s: la testa è a terra, lì (a %.2f, alta %.2f)" % [name, off, head.y])
	_choir.play(&"pressed")
	_watch(name + ", la testa a terra", 1.6, NOBODY)
	_choir.play(&"waits")
	_watch(name + ", si rialza", 1.6, NOBODY)


func _lair_other(id: StringName) -> void:
	_ready_in_lair()
	if id == &"wake":
		_choir.play(&"asleep")
		_run(2.0)
	_choir.reach_for(_choir.to_global(Vector3(0.0, 0.0, 3.0)))
	_choir.play(id)
	_watch("%s nella tana" % id, _choir.length_of(id) + 1.2, NOBODY)
	_test.call(&"_expect", _choir.current_movement() == (id if id in [&"pressed", &"asleep"] else &"waits"), "%s nella tana: finisce dove deve (%s)" % [id, _choir.current_movement()])


# Un movimento che si vede solo in una scena.
func _scene_move(id: StringName) -> void:
	_ready_as(false, -1)
	_choir.see_from(_choir.to_global(SCENES[id]))
	_choir.face_viewer()
	_choir.reach_for(_choir.to_global(Vector3(0.0, 0.0, TAMER_FAR)))
	if BEFORE.has(id):
		_choir.play(BEFORE[id])
		_run(_choir.length_of(BEFORE[id]) + 0.5)
		_choir.play(id)
		_run(CUT_IN.get(id, 0.0))
	else:
		_choir.lie()
		_choir.lie_awake()
		_choir.face_viewer()
		if id == &"gets_up":
			_run(0.5)
			_choir.rise()
	_watch("%s, nella scena" % id, _choir.length_of(id) + 1.2, NOBODY)
	_test.call(&"_expect", _choir.current_movement() == (&"" if id == &"gets_up" else id), "%s, nella scena: finisce dove deve (%s)" % [id, _choir.current_movement()])
	if id == &"lies":
		var up: int = 0
		for i: int in _choir.masks_shown():
			up += int(not _choir.is_loose(i) and not _choir.is_limp(i) and _choir.mask_place(i).basis.z.dot(_choir._eye - _choir.mask_place(i).origin) > 0.0)
		_test.call(&"_expect", up == _choir.masks_shown() and _choir.is_down(), "lies, nella scena: a terra, ma le facce sono tutte su e guardano di qua (%d di %d)" % [up, _choir.masks_shown()])


func _other(id: StringName, face: bool) -> void:
	var name: String = "%s%s" % [id, " (volto)" if face else ""]
	_ready_as(face, 1)
	if id == &"rise":
		_choir.fall()
		_run(3.6)
	_test.call(&"_start_move", String(id))
	var long: float = _choir.length_of(id) if not face else _choir.length_of(StringName(id + ChoirModel.OF_FACE))
	_watch(name, long + 1.0, 1)
	match id:
		&"fall":
			_test.call(&"_expect", _choir.is_down(), "%s: resta a terra" % name)
			_check_ground(name)
			if not face:
				_check_arms(name)
		&"rise", &"hit", &"twitch":
			var loose: int = 0
			for i: int in _choir.masks_shown():
				loose += int(_choir.is_loose(i))
			_test.call(&"_expect", _choir.current_movement() == &"" and loose == 0, "%s: torna a riposo, con ogni faccia al suo posto (%d in giro)" % [name, loose])
		&"split":
			_test.call(&"_expect", _choir.form == ChoirModel.Form.FACE and _choir.current_movement() == &"", "%s: resta il volto" % name)
		&"die":
			_test.call(&"_expect", _choir._mover.now[ChoirPose.EYES] <= 0.0 and _choir.is_dying(), "%s: gli occhi sono spenti, e resta lì" % name)
			_check_ground(name)


# A terra: nessuna faccia sopra un'altra, nessuna sulla stoffa.
func _check_ground(name: String) -> void:
	var size: float = _choir.mask_place(0).basis.x.length()
	var closest: float = INF
	for i: int in _choir.masks_shown():
		for j: int in i:
			closest = minf(closest, _choir.mask_place(i).origin.distance_to(_choir.mask_place(j).origin))
	_test.call(&"_expect", closest > size * 0.7, "%s: a terra stanno una accanto all'altra (le più vicine a %.2f, una è larga %.2f)" % [name, closest, size * 0.7])


# E le braccia sono cadute tutte: stese, non in piedi né sotto terra, e mai attraverso una maschera.
func _check_arms(name: String) -> void:
	var size: float = _choir.mask_place(0).basis.x.length()
	var low: float = INF
	var high: float = 0.0
	var through: int = 0
	var standing: int = 0
	for i: int in _choir.masks_shown():
		standing += int(not _choir.is_limp(i))
		var arm: PackedVector3Array = _choir.arm_of(i)
		for point: Vector3 in arm:
			low = minf(low, point.y)
			high = maxf(high, point.y)
		for j: int in _choir.masks_shown():
			var at: Vector3 = _choir.mask_place(j).origin
			for bone: int in 2:
				through += int(Geometry3D.get_closest_point_to_segment(at, arm[bone], arm[bone + 1]).distance_to(at) < size * 0.2)
	_test.call(&"_expect", standing == 0 and low > 0.0 and high < size * 0.75, "%s: le braccia sono a terra, stese (%d ancora su, da %.2f a %.2f)" % [name, standing, low, high])
	_test.call(&"_expect", through <= 2, "%s: e non attraversano le maschere (%d)" % [name, through])


# Gioca per tanti secondi e guarda tutto; on = chi è il bersaglio.
func _watch(name: String, seconds: float, on: int) -> void:
	var before: PackedVector3Array = PackedVector3Array()
	var steps: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
	var masks: Array[PackedFloat32Array] = []
	var contact: Dictionary[Vector2i, float] = {}
	var longest: Dictionary[Vector2i, float] = {}
	var kinds: Dictionary[Vector2i, String] = {}
	var soaked: Dictionary[int, float] = {}
	var wettest: float = 0.0
	var lasted: Dictionary[Vector2i, String] = {}
	var lowest: float = INF
	var used: float = 0.0
	var tight: float = INF
	var near: float = INF
	var body: bool = _choir.form == ChoirModel.Form.BODY
	var count: int = _choir.masks_shown()
	var spine: PackedVector3Array = PackedVector3Array()
	var worn: PackedInt32Array = PackedInt32Array()
	var shown: PackedFloat32Array = PackedFloat32Array()
	for k: int in roundi(seconds / FRAME):
		_choir.advance(FRAME)
		_clock += FRAME
		# Quando cambia corpo si ricomincia a contare.
		if _choir.masks_shown() != count:
			count = _choir.masks_shown()
			before.clear()
			masks.clear()
			spine.clear()
			contact.clear()
			body = _choir.form == ChoirModel.Form.BODY
		var now: PackedVector3Array = PackedVector3Array()
		for i: int in count:
			now.append(_choir.mask_place(i).origin)
		if not before.is_empty():
			var row: PackedFloat32Array = PackedFloat32Array()
			for i: int in count:
				# Chi cambia posto passando a un altro volto lo fa di schiena, nel buio: non si vede, non è uno scatto.
				var swaps: bool = worn.size() == count and worn[i] != _choir._worn[i] and (shown[i] < 0.1 or _choir.turned_of(i) > 0.85)
				row.append(0.0 if swaps else now[i].distance_to(before[i]))
			masks.append(row)
		before = now
		worn = _choir._worn.duplicate() if not body else PackedInt32Array()
		shown = _choir._shown.duplicate()
		if body:
			used = maxf(used, _choir._path.used(_choir._mover.neck))
			var here: PackedVector3Array = PackedVector3Array()
			for q: int in 29:
				here.append(_choir.spine_at(q / 28.0))
			if not spine.is_empty():
				var most: float = 0.0
				for q: int in here.size():
					most = maxf(most, here[q].distance_to(spine[q]))
				steps[0].append(most)
			spine = here
		if k % EVERY == 0:
			for i: int in count:
				for point: Vector3 in _test.call(&"_rim_of", i) as PackedVector3Array:
					lowest = minf(lowest, (_choir.mask_place(i) * point).y)
			if body:
				tight = minf(tight, _tight(spine))
				near = minf(near, _near(spine, on))
			var touching: Dictionary[Vector2i, int] = {}
			kinds.clear()
			if body and _choir._mover.now[ChoirPose.EMPTY] < 0.1:
				for i: int in count:
					# Chi se la tira dentro ci entra apposta.
					if _choir.is_loose(i) or _choir.is_limp(i) or not _in_cloth(i, spine):
						soaked.erase(i)
						continue
					soaked[i] = soaked.get(i, 0.0) + EVERY * FRAME
					wettest = maxf(wettest, soaked[i])
			_test.call(&"_touching", touching)
			for pair: Vector2i in touching:
				kinds[pair] = "facce"
			if body and _choir._mover.now[ChoirPose.EMPTY] < 0.1:
				_test.call(&"_arms_through", touching)
				for pair: Vector2i in touching:
					if not kinds.has(pair):
						kinds[pair] = "braccio"
				_test.call(&"_hands_through", touching)
				for pair: Vector2i in touching:
					if not kinds.has(pair):
						kinds[pair] = "mano"
			for pair: Vector2i in contact.keys():
				if not touching.has(pair):
					contact.erase(pair)
			for pair: Vector2i in touching:
				# Chi cade o torna volando si scontra: è giusto così.
				if _choir.is_loose(pair.x) or _choir.is_loose(pair.y):
					continue
				contact[pair] = contact.get(pair, 0.0) + EVERY * FRAME
				if contact[pair] > BRUSH_SECONDS and "--pairs" in OS.get_cmdline_user_args():
					var to: Transform3D = _choir.mask_place(pair.x).affine_inverse() * _choir.mask_place(pair.y)
					print("%s %s %s a %.2f: l'altra sta a %s, girata di %.0f; scostate %s %s" % [name, kinds[pair], pair, _choir.position_in_movement(), to.origin.snappedf(0.01), rad_to_deg(to.basis.z.angle_to(Vector3.BACK)), _choir._offs[pair.x] if body else Vector3.ZERO, _choir._offs[pair.y] if body else Vector3.ZERO])
				lasted[pair] = kinds[pair]
				longest[pair] = maxf(longest.get(pair, 0.0), contact[pair])
	var stuck: Dictionary[Vector2i, String] = {}
	for pair: Vector2i in longest:
		if longest[pair] > BRUSH_SECONDS:
			stuck[pair] = "%s %.1f" % [lasted.get(pair, ""), longest[pair]]
	var jump: Vector3 = _jump(masks)
	_test.call(&"_expect", jump.x <= 0.0, "%s: nessuna faccia scatta (%.2f, la %d, al fotogramma %d)" % [name, jump.x, int(jump.y), int(jump.z)])
	_test.call(&"_expect", stuck.is_empty(), "%s: niente resta incastrato (%d sfiorate; %s)" % [name, longest.size() - stuck.size(), str(stuck).left(200)])
	_test.call(&"_expect", lowest > UNDER, "%s: nessuna sotto terra (%.2f)" % [name, lowest])
	if not steps[0].is_empty():
		_test.call(&"_expect", wettest <= BRUSH_SECONDS, "%s: nessuna faccia resta nella stoffa (al più per %.1f secondi)" % [name, wettest])
		var cloth: Vector3 = _jump_of(steps[0])
		_test.call(&"_expect", cloth.x <= 0.0, "%s: la stoffa non scatta (%.2f al fotogramma %d)" % [name, cloth.x, int(cloth.y)])
		_test.call(&"_expect", used < 1.0, "%s: la coda resta sulle spire (usato %.2f)" % [name, used])
		_test.call(&"_expect", tight > 0.0, "%s: il collo non attraversa le spire (aria %.2f)" % [name, tight])
		_test.call(&"_expect", near > 0.0, "%s: non investe chi non è il bersaglio (aria %.2f)" % [name, near])


# Quanta aria resta fra due pezzi lontani del corpo; sotto zero si attraversano. A terra le spire si poggiano.
func _tight(spine: PackedVector3Array) -> float:
	if _choir._mover.now[ChoirPose.EMPTY] > 0.0:
		return INF
	var out: float = INF
	for a: int in spine.size():
		for b: int in range(a + 9, spine.size()):
			out = minf(out, spine[a].distance_to(spine[b]) - (_choir.girth_at(a / 28.0) + _choir.girth_at(b / 28.0)) * 0.8)
	return out


# L'orlo di questa maschera è dentro la stoffa?
func _in_cloth(i: int, spine: PackedVector3Array) -> bool:
	var place: Transform3D = _choir.mask_place(i)
	for point: Vector3 in _test.call(&"_rim_of", i) as PackedVector3Array:
		var at: Vector3 = place * point
		for q: int in spine.size():
			if at.distance_to(spine[q]) < _choir.girth_at(q / 28.0) * 0.88:
				return true
	return false


# Quanta aria resta fra la stoffa e chi non è il bersaglio.
func _near(spine: PackedVector3Array, on: int) -> float:
	var out: float = INF
	if on == NOBODY:
		return out
	for who: int in int(_test.call(&"_monsters")) + 1:
		if who == on:
			continue
		var foot: Vector3 = _choir._flat(_stage.figure_of(who).home)
		for q: int in spine.size():
			var close: Vector3 = Geometry3D.get_closest_point_to_segment(spine[q], foot + Vector3.UP * MONSTER, foot + Vector3.UP * (0.8 - MONSTER))
			out = minf(out, close.distance_to(spine[q]) - _choir.girth_at(q / 28.0) - MONSTER)
	return out


# Lo scatto più brutto fra tutte le facce: quanto, quale, quando (0 = nessuno).
func _jump(rows: Array[PackedFloat32Array]) -> Vector3:
	var out: Vector3 = Vector3.ZERO
	if rows.is_empty():
		return out
	for i: int in rows[0].size():
		var line: PackedFloat32Array = PackedFloat32Array()
		for row: PackedFloat32Array in rows:
			line.append(row[i])
		var worst: Vector3 = _jump_of(line)
		if worst.x > out.x:
			out = Vector3(worst.x, i, worst.y)
	return out


func _jump_of(line: PackedFloat32Array) -> Vector3:
	var out: Vector3 = Vector3.ZERO
	for k: int in range(1, line.size() - 1):
		if line[k] > JUMP and line[k] > JUMP_TIMES * maxf(line[k - 1], line[k + 1]) and line[k] > out.x:
			out = Vector3(line[k], k, 0.0)
	return out
