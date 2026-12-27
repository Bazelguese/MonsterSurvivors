extends Node
## Controlli delle zone rotonde (passo C2 di docs/PIANO_RILIEVO.md) sulla
## partita vera: scenes/tests/test_round_zones.tscn. Quattro mostri: talpa e
## colibrì (Perimetro), lumaca e tasso (Campo). A ogni angolo della telecamera
## il giro del Perimetro si vede per almeno tre quarti; girandola nessun mostro
## salta di posto e ognuno resta nella sua zona.
## Con -- --quit-at-end si chiude da sola; --shots=<cartella> salva le
## schermate con le zone disegnate (serve uno schermo, anche finto: xvfb-run).

const WANTED: Array[String] = ["talpa_geode", "lumaca_felce", "colibri_vortice", "tasso_occhi"]
## Stratega (4 mostri), i quattro mostri (in campo vanno nell'ordine del
## roster), si parte.
const START_KEYS: Array[Key] = [KEY_X, KEY_3, KEY_4, KEY_5, KEY_8, KEY_ENTER, KEY_ENTER, KEY_ENTER]
const TASSO: int = 3  # il suo posto in WANTED
const ANGLES: int = 12
const TILTS: Array[float] = [20.0, 35.0, 45.0, 50.0]
## Più dall'alto si vede meno campo: quanto giro resta a schermo si scrive e basta.
const HIGH_TILTS: Array[float] = [60.0, 70.0]
const MIN_SHARE: float = 0.75
## Quanto può spostarsi un mostro in un fotogramma oltre al suo passo, in unità.
const JUMP_SLACK: float = 0.05
const WATCH_FRAMES: int = 1500

@onready var _rig: CameraRig = $Main/CameraRig
@onready var _tamer: Tamer = $Main/Tamer
@onready var _horde: Horde = $Main/Horde
@onready var _squad: Squad = $Main/Squad
@onready var _zones: CombatZones = $Main/CombatZones

var _checks: int = 0
var _failures: int = 0
var _layouts: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	# Niente esperienza: una schermata di livello aperta a caso fermerebbe la prova.
	for system: Node in [$Main/ProgressionSystem, $Main/MonsterLevels]:
		for link: Dictionary in system.get_incoming_connections():
			if (link["signal"] as Signal).get_name() in [&"enemies_defeated", &"enemies_defeated_by"]:
				(link["signal"] as Signal).disconnect(link["callable"])
	await _frames(5)
	for code: Key in START_KEYS:
		await _key(code)
	await _frames(10)
	_check("in campo talpa, colibrì, lumaca e tasso", _names() == PackedStringArray(WANTED), str(_names()))
	_zones.layout_changed.connect(func(_r: float, _f: PackedVector2Array, _o: PackedVector2Array) -> void: _layouts += 1)
	_shape_checks()
	await _share_checks()
	await _watch()
	await _shots()
	print("%d controlli, %d falliti" % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(1 if _failures > 0 else 0)


func _shape_checks() -> void:
	var config: ZoneConfig = _zones.config
	var off: float = 0.0
	for p: Vector2 in _squad._loop:
		off = maxf(off, absf(p.length() - config.perimeter_radius))
	_check("il giro del Perimetro è un cerchio", off < 0.01 and _squad._loop.size() > 4, "raggio %.1f" % config.perimeter_radius)
	_check("Attorno, Campo e Perimetro uno dentro l'altro", config.around_radius < config.field_radius and config.field_radius < config.perimeter_radius)
	var sides: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
	for k: int in 4:
		var middle: Vector2 = _squad._point_on_loop(_squad._side_start(k) + _squad._side_length(k) * 0.5)
		_check("il lato %d dell'anello è quello su cui l'orda conta i nemici" % k, middle.normalized().dot(sides[k]) > 0.999, str(middle))
	_check("l'orda conta sui lati delle zone", is_equal_approx(_horde._zone_half.x, _horde._zone_half.y), str(_horde._zone_half))


# Quanta parte del giro si vede, con la telecamera vera, a ogni angolo.
func _share_checks() -> void:
	for tilt: float in TILTS + HIGH_TILTS:
		var worst: float = 1.0
		var best: float = 0.0
		for n: int in ANGLES:
			await _turn_to(360.0 * n / ANGLES, tilt)
			var seen: int = 0
			for k: int in 180:
				var at: float = _squad._loop_length * k / 180.0
				if _on_screen(_squad._tamer_pos + _squad._point_on_loop(at)):
					seen += 1
			worst = minf(worst, seen / 180.0)
			best = maxf(best, seen / 180.0)
		if tilt in HIGH_TILTS:
			print("  a %d° del giro si vede il %.0f-%.0f%%" % [roundi(tilt), worst * 100.0, best * 100.0])
			continue
		_check("a %d° il giro si vede per tre quarti da ogni parte" % roundi(tilt), worst >= MIN_SHARE, "%.0f-%.0f%%" % [worst * 100.0, best * 100.0])


# La telecamera gira di continuo, a scatti e piano, mentre i mostri lavorano.
func _watch() -> void:
	var before: int = _layouts
	var was: PackedVector2Array = _squad._offsets.duplicate()
	var longest: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var jumps: int = 0
	var outside: int = 0
	var in_view: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
	var frames: int = 0
	for n: int in WATCH_FRAMES:
		_rig.on_looked(Vector2(300.0 if n % 50 == 0 else 3.0, 0.0))
		# Sazio: da affamato il tasso esce apposta dalla sua zona (MOSTRI.md, la fame).
		_squad._hunger[TASSO] = 0.0
		await get_tree().process_frame
		await _late()
		var step_time: float = get_process_delta_time()
		frames += 1
		for i: int in was.size():
			var moved: float = _squad._offsets[i].distance_to(was[i])
			longest[i] = maxf(longest[i], moved)
			if moved > _squad._move_speed(i) * step_time * 3.0 + JUMP_SLACK:
				jumps += 1
			was[i] = _squad._offsets[i]
			if _on_screen(_squad._world_positions[i]):
				in_view[i] += 1
			# Fuori dalla sua zona: il Campo ha un bordo, il Perimetro è una fascia.
			var far: float = _squad._offsets[i].length()
			var limit: float = _zones.config.perimeter_radius if _squad.monsters[i].zone == MonsterData.Zone.PERIMETER else _zones.config.field_radius
			if n > 120 and far > limit + 0.05:
				outside += 1
	_check("girando la camera nessun mostro salta di posto", jumps == 0, "%d salti; passo più lungo %s" % [jumps, str(longest)])
	_check("ognuno resta nella sua zona", outside == 0, str(outside))
	_check("le zone non si rifanno girando", _layouts == before)
	print("  a schermo durante la prova: ", _shares(in_view, frames))


func _shares(in_view: PackedInt32Array, frames: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for i: int in in_view.size():
		parts.append("%s %.0f%%" % [_squad.monsters[i].display_name, 100.0 * in_view[i] / frames])
	return ", ".join(parts)


func _shots() -> void:
	for angle: int in [0, 90, 210]:
		await _turn_to(angle, 45.0)
		_zones._debug.visible = true
		await _frames(30)
		for arg: String in OS.get_cmdline_user_args():
			if arg.begins_with("--shots="):
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--shots=").path_join("zone_%d.png" % angle))
	_zones._debug.visible = false


# --- Aiuti ----------------------------------------------------------------------

func _names() -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for data: MonsterData in _squad.monsters:
		found.append(data.resource_path.get_file().get_basename())
	return found


func _turn_to(turn: float, tilt: float) -> void:
	_rig.on_looked(Vector2((_rig._look_turn - turn) / _rig.free_config.turn_per_pixel, (tilt - _rig._look_tilt) / _rig.free_config.tilt_per_pixel))
	await _frames(3)


func _on_screen(p: Vector2) -> bool:
	var at: Vector3 = Vector3(p.x, 0.0, p.y)
	return not _rig.is_position_behind(at) and Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).has_point(_rig.unproject_position(at))


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s %s" % ["ok" if ok else "NO", what, detail])


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


# Dopo tutti i _process di questo fotogramma.
func _late() -> void:
	await get_tree().create_timer(0.0).timeout


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)
