extends Node
## Controlli del passo C6 di docs/PIANO_RILIEVO.md, sulla partita intera con le
## colline: scenes/tests/test_terrain_effects.tscn. Ogni effetto a volume del
## gioco si prova a metà pendio, sei alla volta tutto attorno a una collina
## (così si vedono in salita, in discesa e di traverso); poi un proiettile che
## la scavalca e i numeri dei danni.
## Con -- --quit-at-end si chiude da sola; --shots=<cartella> salva le schermate
## (con --from=N --to=M solo quelle dei gruppi da N a M).

const START_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]
const NEAR: float = 0.01
const AROUND: int = 6
## A che punto dell'effetto si guarda.
const MOMENT: float = 0.3

@onready var _tamer: Tamer = $Main/Tamer
@onready var _volumes: VolumeEffects = $Main/VolumeEffects
@onready var _flats: AttackEffects = $Main/AttackEffects
@onready var _shots: Projectiles = $Main/Projectiles
@onready var _numbers: HitEffects = $Main/HitEffects
@onready var _terrain: TerrainData = _tamer.terrain

var _checks: int = 0
var _failures: int = 0
var _hold: Vector2 = Vector2.INF


func _ready() -> void:
	process_priority = -200
	_run.call_deferred()


func _process(_delta: float) -> void:
	if _hold == Vector2.INF:
		return
	_tamer.global_position = TerrainData.ground(_terrain, _hold)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)


func _run() -> void:
	for link: Dictionary in $Main/Horde.get_incoming_connections():
		if (link["signal"] as Signal).get_name() == &"spawn_requested":
			(link["signal"] as Signal).disconnect(link["callable"])
	await _frames(5)
	for code: Key in START_KEYS:
		await _key(code)
	await _frames(10)
	# La collina più ripida.
	var hill: Vector4 = _terrain.hills[0]
	for other: Vector4 in _terrain.hills:
		if other.w / other.z > hill.w / hill.z:
			hill = other
	var top: Vector2 = Vector2(hill.x, hill.y)
	_hold = top
	await _frames(90)
	# I mostri non servono: coprirebbero gli effetti.
	$Main/Squad.visible = false
	$Main/Squad.process_mode = Node.PROCESS_MODE_DISABLED
	_volumes.process_mode = Node.PROCESS_MODE_DISABLED
	await _all_volumes(top, hill.z * 0.5)
	_volumes.process_mode = Node.PROCESS_MODE_INHERIT
	await _flat_sheets(top, hill.z * 0.5)
	await _shots_and_numbers(top, hill.z)
	print("%d controlli, %d falliti" % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(1 if _failures > 0 else 0)


func _all_volumes(top: Vector2, ring: float) -> void:
	var flat_least: float = INF
	var flat_most: float = -INF
	var stand_off: float = 0.0
	var fly_least: float = INF
	var worst: String = ""
	var worst_fly: String = ""
	var all: Array[VfxVolume] = _volumes.config.volumes
	for first: int in range(0, all.size(), AROUND):
		_volumes.clear()
		for k: int in AROUND:
			if first + k >= all.size():
				break
			var volume: VfxVolume = all[first + k]
			var way: Vector2 = Vector2.from_angle(TAU * (k + 0.5) / AROUND)
			# Metà vanno in discesa, metà di traverso.
			_volumes.play(volume, top + way * ring, minf(volume.radius, 4.0), _color(k), 0.0, false, 0.0, way if k % 2 == 0 else way.orthogonal())
			var title: String = volume.resource_path.get_file()
			for l: int in _volumes._layers:
				var sheet: VfxSheet = _volumes._sheets[_volumes._l_sheet[l]]
				if not sheet.flat:
					continue
				var over: Vector2 = _over_sheet(sheet, _volumes._l_pos[l], _volumes._l_dir[l], _volumes._l_scale[l], _volumes._l_across[l])
				if over.x < flat_least:
					flat_least = over.x
					worst = title
				flat_most = maxf(flat_most, over.y)
		# Avanti fino al momento da guardare, poi si leggono i riquadri scritti.
		_volumes.advance(MOMENT)
		_volumes._step(0.0)
		for l: int in _volumes._layers:
			if _volumes._l_age[l] < 0.0:
				continue
			var s: int = _volumes._l_sheet[l]
			var sheet: VfxSheet = _volumes._sheets[s]
			if sheet.flat:
				continue
			var slot: int = 0
			for before: int in l:
				if _volumes._l_sheet[before] == s and _volumes._l_age[before] >= 0.0:
					slot += 1
			var foot: Array[Vector3] = _foot(_volumes._sheet_buffers[s], slot * VolumeEffects.SHEET_STRIDE, sheet)
			var lift: float = _volumes._l_lift[l]
			if _volumes._l_flags[l] & VolumeEffects.LAYER_SPANS != 0:
				for n: int in 9:
					var spot: Vector3 = foot[0] + foot[1] * (sheet.radius * sheet.pixels_per_unit / sheet.frame_size.x * n / 8.0)
					var high: float = spot.y - _terrain.height_at(_flat(spot)) - minf(lift, 0.0)
					if high < fly_least:
						fly_least = high
						worst_fly = sheet.resource_path.get_file()
			else:
				stand_off = maxf(stand_off, absf(foot[0].y - GroundShapes.HEIGHT - lift - _terrain.height_at(_volumes._l_pos[l])))
		if _wanted(first / AROUND):
			await _frames(2)
			await _shot("gruppo_%02d" % (first / AROUND))
			var names: PackedStringArray = PackedStringArray()
			for k: int in range(first, mini(first + AROUND, all.size())):
				names.append(all[k].resource_path.get_file().get_basename())
			print("  gruppo %02d: %s" % [first / AROUND, ", ".join(names)])
	_volumes.clear()
	print("  %d effetti a volume" % all.size())
	_check("i disegni a terra non entrano nel pendio", flat_least > 0.0, "minimo %.3f, %s" % [flat_least, worst])
	_check("e ci restano appoggiati", flat_most < 0.25, "massimo %.3f" % flat_most)
	_check("quelli in piedi partono dal terreno", stand_off < NEAR, "%.3f" % stand_off)
	_check("i colpi lunghi passano sopra il terreno", fly_least > 0.0, "minimo %.3f, %s" % [fly_least, worst_fly])


# I fogli piatti rimasti nel gioco e quelli in piedi del sistema semplice.
func _flat_sheets(top: Vector2, ring: float) -> void:
	var off: float = 0.0
	var least: float = INF
	for k: int in _flats._sheets.size():
		_flats._active = 0
		var way: Vector2 = Vector2.from_angle(TAU * k / _flats._sheets.size())
		var at: Vector2 = top + way * ring
		var sheet: VfxSheet = _flats._sheets[k]
		_flats._active = 1
		_flats._sheet[0] = k
		_flats._pos[0] = at
		_flats._dir[0] = way
		_flats._scale[0] = Vector2.ONE
		_flats._age[0] = 0.0
		_flats._duration[0] = 1.0
		_flats._follow[0] = 0
		_flats._counts.fill(0)
		_flats._write(0)
		if sheet.flat:
			least = minf(least, _over_sheet(sheet, at, way, 1.0, 1.0).x)
			off = maxf(off, absf(_flats._buffers[k][7] - GroundShapes.HEIGHT - GroundShapes.HILL_LIFT))
		else:
			off = maxf(off, absf(_foot(_flats._buffers[k], 0, sheet)[0].y - GroundShapes.HEIGHT - _terrain.height_at(at)))
	_flats._active = 0
	_check("anche i fogli semplici (%d)" % _flats._sheets.size(), off < NEAR and least > 0.0, "%.3f, minimo %.3f" % [off, least])


func _shots_and_numbers(top: Vector2, radius: float) -> void:
	var attack: AttackInfo = AttackInfo.new()
	var way: Vector2 = Vector2.RIGHT
	_shots.on_base_attack_fired(top - way * radius, way, attack, false, radius * 2.0, 0, 0.0)
	var off: float = 0.0
	var highest: float = 0.0
	var sheet: VfxSheet = _shots.config.sheet
	await _frames(2)  # il primo riquadro va prima scritto
	while _shots._active > 0:
		await _frames(1)
		if _shots._active == 0:
			break
		var b: PackedFloat32Array = _shots._buffer
		var ahead: float = 0.5 - sheet.origin.x / sheet.frame_size.x
		var head: Vector3 = Vector3(b[3], b[7], b[11]) - Vector3(b[0], b[4], b[8]) * ahead
		var spot: Vector2 = _shots._pos[0]
		# La testa del proiettile sta sul suo punto, alta come in pianura.
		off = maxf(off, absf(head.y - _shots.config.flight_height - _terrain.height_at(spot)))
		highest = maxf(highest, head.y)
	_check("il proiettile scavalca la collina", highest > _terrain.height_at(top) and off < NEAR, "arriva a %.2f, sbaglia %.3f" % [highest, off])
	_numbers.on_enemies_hit([top], [12.0], [Color.RED], [0])
	var last: int = posmod(_numbers._next - 1, _numbers.config.number_pool_size)
	var number: float = _numbers._origin[last].y - _numbers.config.number_height
	_check("i numeri escono sopra chi è colpito", absf(number - _terrain.height_at(top)) < NEAR, "%.2f" % number)


# --- Conti -----------------------------------------------------------------------

# Di quanto sta sopra il terreno un foglio steso: il minimo e il massimo nei
# punti di mezzo dei suoi quadretti, dopo che lo shader ne ha alzato i nodi.
func _over_sheet(sheet: VfxSheet, at: Vector2, way: Vector2, long: float, across: float) -> Vector2:
	var side: Vector2 = Vector2(way.y, -way.x)
	var cuts: int = TerrainData.SHEET_CUTS + 1
	var out: Vector2 = Vector2(INF, -INF)
	for i: int in cuts:
		for j: int in cuts:
			var high: float = 0.0
			var middle: Vector2 = Vector2.ZERO
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 1)]:
				var pixel: Vector2 = Vector2(float(i + corner.x) / cuts * sheet.frame_size.x, float(j + corner.y) / cuts * sheet.frame_size.y)
				var node: Vector2 = at + way * ((pixel.x - sheet.origin.x) / sheet.pixels_per_unit * long) + side * ((sheet.origin.y - pixel.y) / sheet.pixels_per_unit * across)
				high += _terrain.height_at(node) * 0.5
				middle += node * 0.5
			var over: float = high + GroundShapes.HEIGHT + GroundShapes.HILL_LIFT - _terrain.height_at(middle)
			out = Vector2(minf(out.x, over), maxf(out.y, over))
	return out


# Il punto d'appoggio di un riquadro scritto in un buffer, e il suo lato lungo.
func _foot(buffer: PackedFloat32Array, b: int, sheet: VfxSheet) -> Array[Vector3]:
	var center: Vector3 = Vector3(buffer[b + 3], buffer[b + 7], buffer[b + 11])
	var wide: Vector3 = Vector3(buffer[b], buffer[b + 4], buffer[b + 8])
	var tall: Vector3 = Vector3(buffer[b + 1], buffer[b + 5], buffer[b + 9])
	return [center - wide * (0.5 - sheet.origin.x / sheet.frame_size.x) - tall * (sheet.origin.y / sheet.frame_size.y - 0.5), wide]


func _color(k: int) -> Color:
	return (load("res://data/types/%s.tres" % ["fire", "water", "nature", "lightning", "earth", "air"][k % 6]) as TypeData).color


# --- Aiuti ----------------------------------------------------------------------

func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s (%s)" % ["ok" if ok else "NO", what, detail])


func _option(title: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % title):
			return arg.get_slice("=", 1)
	return ""


func _wanted(group: int) -> bool:
	if _option("shots").is_empty():
		return false
	return group >= int(_option("from")) and (_option("to").is_empty() or group <= int(_option("to")))


func _shot(title: String) -> void:
	if not _option("shots").is_empty():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_option("shots").path_join(title + ".png"))


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)
