extends Node
## Prova della camera che gira a destra e sinistra (nel gioco solo nel Focus e
## nella raffica, deciso da Davide il 2026-12-04). La camera viene tenuta girata
## di vari angoli e si controlla che tutti quelli che disegnano sprite la
## seguano: squadra (sprite, ombre), orda, proiettili, numeri dei danni,
## effetti delle tecniche, effetti a volume, barre degli élite, segni del
## bersaglio degli élite (vita dei mostri, V4), creature
## evocate (passo M25: sprite e ombre). Poi, se non si
## chiude da sola, la camera continua a girare avanti e indietro per guardarla.
## Scena: scenes/tests/test_camera_turn.tscn. Con --quit alla fine si chiude.

const ANGLES: Array[float] = [-45.0, 30.0, 0.0]
const TOLERANCE: float = 0.02
## La camera che gira da sola dopo i controlli: ampiezza (gradi) e velocità.
const SWEEP_DEGREES: float = 40.0
const SWEEP_HZ: float = 0.12

@export var camera: CameraRig
@export var squad: Squad
@export var horde: Horde
@export var projectiles: Projectiles
@export var hit_effects: HitEffects
@export var attack_effects: AttackEffects
@export var volume_effects: VolumeEffects
@export var elite_bars: EliteBars
## Vita dei mostri (V4): il segno sopra il mostro mirato da un élite.
@export var target_marks: TargetMarks
## Vita dei mostri (V8): la barretta sotto i mostri feriti.
@export var monster_bars: MonsterBars
## Passo M25: le creature evocate (Sproutlings, Shadow Brood).
@export var summons: SummonSystem
## Se chiudere la scena dopo i controlli (per le prove automatiche).
@export var quit_when_done: bool = false

var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _sweeping: bool = false
var _time: float = 0.0


func _ready() -> void:
	quit_when_done = quit_when_done or OS.get_cmdline_user_args().has("--quit")
	_run()


func _process(delta: float) -> void:
	if not _sweeping:
		return
	_time += delta
	camera.force_turn(SWEEP_DEGREES * sin(_time * TAU * SWEEP_HZ))


func _run() -> void:
	await _frames(30)
	horde.spawn(120)
	await _frames(30)
	print("Prova della camera che gira")
	for angle: float in ANGLES:
		camera.force_turn(angle)
		await _frames(90)
		_check_all(angle)
	print("Controlli: %d, sbagliati: %d" % [_checks, _failures.size()])
	for failure: String in _failures:
		print("  NO: " + failure)
	print("CAMERA_TURN_TEST %s" % ("OK" if _failures.is_empty() else "FALLITA"))
	if quit_when_done:
		get_tree().quit(0 if _failures.is_empty() else 1)
		return
	_sweeping = true


func _check_all(angle: float) -> void:
	var group: String = "%+.0f°" % angle
	var view: Basis = camera.global_basis.orthonormalized()
	_check(group, "la camera è girata", absf(camera.rotation_degrees.y - angle) < 0.5, "%.2f°" % camera.rotation_degrees.y)
	var expected: Basis = CameraConfig.sprite_basis(-camera.rotation_degrees.x, camera.rotation_degrees.y)
	_check(group, "la direzione degli sprite è quella della camera", _same(expected.x, view.x) and _same(expected.y, view.y), "")
	# Squadra: sprite e ombre.
	var sprites_ok: bool = true
	var seen: int = 0
	for sprite: Sprite3D in squad._view_sprites:
		if sprite == null or not sprite.visible:
			continue
		seen += 1
		# Lo sprite può pendere nella sua posa (ruota nel suo piano): conta che
		# il suo piano sia quello della camera.
		var basis: Basis = sprite.global_basis.orthonormalized()
		if not _same(basis.z, view.z):
			sprites_ok = false
	_check(group, "squadra: gli sprite guardano la camera", sprites_ok and seen > 0, "%d sprite" % seen)
	var shadows_ok: bool = true
	for shadow: MeshInstance3D in squad._shadows:
		if shadow == null:
			continue
		var turn: Vector2 = (shadow.material_override as ShaderMaterial).get_shader_parameter(&"view_turn")
		if not _close(turn, Vector2(sin(deg_to_rad(angle)), cos(deg_to_rad(angle)))):
			shadows_ok = false
	_check(group, "squadra: le ombre sanno quanto è girata", shadows_ok, "")
	# Orda: i quad dei nemici in piedi.
	var standing: int = 0
	var horde_ok: bool = true
	for i: int in horde._count:
		if horde._state[i] != Horde.STATE_NORMAL or horde._rise_left[i] > 0.0:
			continue
		var b: int = i * Horde.STRIDE
		var x_axis: Vector3 = Vector3(horde._buffer[b], horde._buffer[b + 4], horde._buffer[b + 8]).normalized()
		var y_axis: Vector3 = Vector3(horde._buffer[b + 1], horde._buffer[b + 5], horde._buffer[b + 9]).normalized()
		standing += 1
		if not (_same(x_axis, view.x) and _same(y_axis, view.y)):
			horde_ok = false
	_check(group, "orda: i nemici guardano la camera", horde_ok and standing > 0, "%d nemici" % standing)
	var horde_turn: Vector2 = horde._shadow_material.get_shader_parameter(&"view_turn") if horde._shadow_material != null else Vector2(0.0, 1.0)
	_check(group, "orda: le ombre sanno quanto è girata", horde._shadow_material == null or _close(horde_turn, Vector2(sin(deg_to_rad(angle)), cos(deg_to_rad(angle)))), "")
	# Gli altri sistemi: la loro direzione degli sprite.
	_check(group, "proiettili", _same(projectiles._right, view.x) and _same(projectiles._up, view.y), "")
	_check(group, "numeri dei danni", _same(hit_effects._right, view.x) and _same(hit_effects._up, view.y), "")
	_check(group, "effetti delle tecniche", _same(attack_effects._right, view.x) and _same(attack_effects._up, view.y), "")
	_check(group, "effetti a volume", _same(volume_effects._view.x, view.x) and _same(volume_effects._view.y, view.y), "")
	_check(group, "barre degli élite", _same(elite_bars._basis.x, view.x) and _same(elite_bars._basis.y, view.y), "")
	if target_marks != null:
		_check(group, "segni del bersaglio degli élite", _same(target_marks._basis.x, view.x) and _same(target_marks._basis.y, view.y), "")
	if monster_bars != null:
		_check(group, "barrette della vita dei mostri", _same(monster_bars._basis.x, view.x) and _same(monster_bars._basis.y, view.y), "")
	if summons != null:
		var shadows_turn: bool = not summons._looks.is_empty()
		for look: Array in summons._looks.values():
			shadows_turn = shadows_turn and _close((look[2] as ShaderMaterial).get_shader_parameter(&"view_turn"), Vector2(sin(deg_to_rad(angle)), cos(deg_to_rad(angle))))
		_check(group, "creature evocate: guardano la camera, le ombre sanno quanto è girata", _same(summons._right, view.x) and _same(summons._up, view.y) and shadows_turn, "")


func _same(a: Vector3, b: Vector3) -> bool:
	return a.distance_to(b) <= TOLERANCE


func _close(a: Vector2, b: Vector2) -> bool:
	return a.distance_to(b) <= TOLERANCE


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame
