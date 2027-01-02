extends Node3D
## Prova del collo del Cercatore come lo comanda il duello (SeekerFighter): si danno gli ordini uno dopo l'altro, anche in
## fretta, e a ogni fotogramma si guarda dove sta la testa. Prima di metà vita non esce mai dalla pancia; il collo non
## vola, non fa pieghe a spigolo e non si avvita fra un osso e l'altro.
## Opzioni dopo "--": --quit-at-end; --tell scrive le misure; --shots=<cartella> --only=hit,... fotografa a fotogrammi
## (con xvfb-run); --tour lo stesso, da filmare con --write-movie.

const BODY: PackedScene = preload("res://scenes/duel_seeker_body.tscn")
## Fin dove può stare la testa dalla pancia, prima di metà vita (unità del modello).
const IN_GUT: float = 0.75
## Quanto può spostarsi la testa in un fotogramma (unità del modello), da sola, se viene colpito o cade, e quando colpisce.
const STEP: float = 0.16
const STEP_HIT: float = 0.3
const STEP_BLOW: float = 0.62
## Quanto può piegarsi il collo fra un osso e il prossimo, e quanto può avvitarsi (gradi).
const BEND: float = 56.0
const TWIST: float = 34.0
## Quanto può stare lontano il collare dai denti o dalla mano (passando dagli uni all'altra lo tira il guinzaglio), e il guinzaglio dal collare.
const LOOSE: float = 1.5
const UNTIED: float = 0.9

var _body: SeekerFighter
var _bones: Skeleton3D
var _checks: int = 0
var _failures: int = 0
var _tell: bool = false
var _shots: String = ""
var _only: PackedStringArray = []
var _only_form: int = -1
var _tour: bool = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--tell":
			_tell = true
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		if arg.begins_with("--form="):
			_only_form = arg.trim_prefix("--form=").to_int()
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
	_body = BODY.instantiate() as SeekerFighter
	add_child(_body)
	# Il duello prova prima tutti e due i corpi, e poi torna al primo.
	_body.wear_body(1)
	_body.wear_body(0)
	_bones = _body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_tour = OS.get_cmdline_user_args().has("--tour")
	if _tour or not _shots.is_empty():
		_light()
	for torn: bool in [false, true]:
		await _all(torn)
	print("Il collo: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _all(torn: bool) -> void:
	var near: Vector3 = Vector3(1.2, 0.0, 5.5)
	var far: Vector3 = Vector3(-2.0, 0.6, 8.0)
	var acts: Dictionary[String, Callable] = {
		"fermo": func() -> float: return 2.0,
		"colpito": func() -> float:
			_body.play(BossModel.HIT)
			return 1.8,
		"colpito due volte": func() -> float:
			_body.play(BossModel.HIT)
			await _run(0.3)
			_body.play(BossModel.HIT)
			return 1.8,
		"a terra": func() -> float:
			_body.fall()
			return 3.0,
		"si rialza": func() -> float:
			_body.fall()
			await _run(2.4)
			_body.rise()
			return 3.0,
	}
	for kind: String in ["slam", "sweep"]:
		acts["minaccia e colpisce " + kind] = func() -> float:
			_body.watch(near)
			_body.poise(StringName(kind + "L"), near)
			await _run(1.6)
			_body.strike(kind, near, 1.0, "L")
			await _run(1.5)
			_body.run(-1.0)
			await _run(1.4)
			_body.play(BossModel.IDLE)
			return 1.0
	acts["tre di fila"] = func() -> float:
		_body.poise(&"snapR", near)
		await _run(1.0)
		for k: int in 3:
			_body.strike("snap", near, 0.8, "L" if k % 2 == 0 else "R")
			await _run(0.85)
		_body.run(-1.0)
		await _run(1.4)
		_body.play(BossModel.IDLE)
		return 1.0
	acts["minaccia e rigetta"] = func() -> float:
		_body.poise(BossModel.CAST, far)
		await _run(1.2)
		_body.cast_at(far, 0.9)
		await _run(2.6)
		_body.play(BossModel.IDLE)
		return 1.0
	acts["rigetta di fretta"] = func() -> float:
		_body.cast_at(far, 0.6)
		await _run(2.6)
		_body.play(BossModel.IDLE)
		return 1.0
	for title: String in acts:
		if not _only.is_empty() and not _only.has(title.replace(" ", "_")):
			continue
		_body.reset()
		if torn:
			_body.wear_body(1)
		if (_tour or not _shots.is_empty()) and _only_form >= 0 and _only_form != int(torn):
			continue
		_body.watch(near)
		_start("%s%s" % [title, ", testa fuori" if torn else ""])
		await _run(0.5)
		await _run(await acts[title].call())
		if not _tour:       # filmando i fotogrammi sono la metà: le misure non valgono
			_report(torn)


# --- Le misure ---

var _title: String = ""
var _last: Vector3 = Vector3.INF
var _out: float = 0.0
var _fast: float = 0.0
var _fast_at: String = ""
var _bent: float = 0.0
var _bent_at: String = ""
var _spun: float = 0.0
var _loose: float = 0.0
var _loose_at: String = ""
var _untied: float = 0.0
var _spun_at: String = ""
var _frame: int = 0


func _start(title: String) -> void:
	_title = title
	_last = Vector3.INF
	_out = 0.0
	_fast = 0.0
	_bent = 0.0
	_spun = 0.0
	_loose = 0.0
	_untied = 0.0
	_frame = 0


func _run(seconds: float) -> void:
	for k: int in roundi(seconds * (30.0 if _tour else 60.0)):
		await get_tree().process_frame
		_measure()
		if not _shots.is_empty() and _frame % 5 == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [_shots, _title.replace(" ", "_").replace(",", ""), _frame])
		_frame += 1


func _at(bone: String) -> Transform3D:
	return _bones.get_bone_global_pose(_bones.find_bone(bone))


func _measure() -> void:
	var where: String = "%s %.2f" % [_body.current_movement(), _body.position_in_movement()]
	var head: Vector3 = _at("head").origin
	_out = maxf(_out, head.distance_to(_at("gut").origin))
	if _last != Vector3.INF and head.distance_to(_last) > _fast:
		_fast = head.distance_to(_last)
		_fast_at = where
	_last = head
	# Il collare di lei sta fra i denti, in mano o a terra: mai per aria. E il guinzaglio gli resta legato.
	if _body.worn_body() == 1:
		var hers: Vector3 = _at("hers").origin
		var loose: float = minf(hers.distance_to(head), hers.distance_to(_at("handR").origin))
		if hers.y > 0.5 and loose > _loose:
			_loose = loose
			_loose_at = where
		_untied = maxf(_untied, _at("leash13").origin.distance_to(hers))
	for k: int in range(2, 15):
		var a: Transform3D = _at("neck%d" % (k - 1))
		var b: Transform3D = _at("neck%d" % k)
		var way: Vector3 = (_at("neck%d" % (k + 1) if k < 14 else "head").origin - b.origin).normalized()
		var before: Vector3 = (b.origin - a.origin).normalized()
		var bend: float = rad_to_deg(before.angle_to(way))
		if bend > _bent:
			_bent = bend
			_bent_at = "%s, osso %d" % [where, k]
		# Quanto è girato attorno a sé stesso, tolta la piega.
		var turn: Basis = b.basis.orthonormalized() * (Basis(Quaternion(before, way)) * a.basis.orthonormalized()).inverse()
		var spin: float = rad_to_deg(turn.get_rotation_quaternion().get_angle())
		spin = minf(spin, 360.0 - spin)
		if spin > _spun:
			_spun = spin
			_spun_at = "%s, osso %d" % [where, k]


func _report(torn: bool) -> void:
	if _tell:
		print("%s: testa %.2f dalla pancia, al più %.2f a fotogramma (%s), piega %.0f (%s), avvitato %.0f (%s)" % [_title, _out, _fast, _fast_at, _bent, _bent_at, _spun, _spun_at])
	if not torn:
		_check("%s: la testa resta nella pancia" % _title, _out < IN_GUT, "%.2f" % _out)
	_check("%s: la testa non vola" % _title, _fast < (STEP_BLOW if ("colpisce" in _title or "fila" in _title or "rigetta" in _title) else STEP_HIT if torn and not "fermo" in _title else STEP), "%.2f a %s" % [_fast, _fast_at])
	_check("%s: il collo non fa spigoli" % _title, _bent < BEND, "%.0f a %s" % [_bent, _bent_at])
	if torn:
		_check("%s: il collare di lei non vola" % _title, _loose < LOOSE, "%.2f a %s" % [_loose, _loose_at])
		_check("%s: il guinzaglio resta legato" % _title, _untied < UNTIED, "%.2f" % _untied)
	_check("%s: il collo non si avvita" % _title, _spun < TWIST, "%.0f a %s" % [_spun, _spun_at])


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if detail.is_empty() else " — " + detail])


func _light() -> void:
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	camera.fov = 42.0
	camera.look_at_from_position(Vector3(-10.0, 2.8, 11.2), Vector3(0.2, 4.9, 1.8))
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.16, 0.12, 0.26) if _tour else Color(0.32, 0.34, 0.42)
	add_child(world)
