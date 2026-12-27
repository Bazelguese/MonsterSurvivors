extends Node
## Controlli del passo C5 di docs/PIANO_RILIEVO.md, sulla partita intera con le
## colline: scenes/tests/test_terrain_marks.tscn. A metà pendio e poi in cima
## si mettono barre, segni, aree degli élite, oggetti, creature evocate, rovi e
## barriere: ognuno deve stare alla quota del terreno, e niente di steso a
## terra deve entrarci dentro.
## Con -- --quit-at-end si chiude da sola; --shots=<cartella> salva le schermate.

const START_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]
const NEAR: float = 0.01
const COLOR: Color = Color(0.35, 0.75, 0.35)

@onready var _tamer: Tamer = $Main/Tamer
@onready var _horde: Horde = $Main/Horde
@onready var _squad: Squad = $Main/Squad
@onready var _elite_bars: EliteBars = $Main/EliteBars
@onready var _marks: TargetMarks = $Main/TargetMarks
@onready var _bars: MonsterBars = $Main/MonsterBars
@onready var _health: MonsterHealth = $Main/MonsterHealth
@onready var _telegraphs: EliteTelegraphs = $Main/EliteTelegraphs
@onready var _pickups: Pickups = $Main/Pickups
@onready var _summons: SummonSystem = $Main/Summons
@onready var _brambles: BrambleView = $Main/BrambleView
@onready var _barriers: BarrierView = $Main/BarrierView
@onready var _terrain: TerrainData = _tamer.terrain

var _checks: int = 0
var _failures: int = 0
var _elite_kind: EnemyData = load("res://data/enemies/nature_elite.tres")
# Dove tenere fermi il domatore e l'élite.
var _hold: Vector2 = Vector2.INF
var _elite_at: Vector2 = Vector2.ZERO


func _ready() -> void:
	process_priority = -200
	_run.call_deferred()


func _process(_delta: float) -> void:
	if _hold == Vector2.INF:
		return
	_tamer.global_position = TerrainData.ground(_terrain, _hold)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)
	for i: int in _horde._count:
		if _horde._elite_id[i] >= 0:
			_horde._pos[i] = _elite_at


func _run() -> void:
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	# Niente esperienza né ondate né attacchi veri: solo quello che serve guardare.
	for path: NodePath in [^"Main/ProgressionSystem", ^"Main/MonsterLevels", ^"Main/Horde", ^"Main/EliteAttacks"]:
		for link: Dictionary in get_node(path).get_incoming_connections():
			if (link["signal"] as Signal).get_name() in [&"enemies_defeated", &"enemies_defeated_by", &"spawn_requested", &"elites_changed"]:
				(link["signal"] as Signal).disconnect(link["callable"])
	await _frames(5)
	for code: Key in START_KEYS:
		await _key(code)
	await _frames(20)
	var hill: Vector4 = _terrain.hills[0]
	for other: Vector4 in _terrain.hills:
		if other.w / other.z > hill.w / hill.z:
			hill = other
	var top: Vector2 = Vector2(hill.x, hill.y)
	_horde.on_elite_requested(_elite_kind)
	await _place("mezza costa", top + Vector2(0.0, hill.z * 0.5), 10)
	await _place("cima", top, 20)
	print("%d controlli, %d falliti" % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(1 if _failures > 0 else 0)


# Mette tutto attorno al punto e controlla. "id" tiene separati i due giri.
func _place(where: String, at: Vector2, id: int) -> void:
	print("--- %s: quota %.2f, pendenza %.0f°" % [where, _terrain.height_at(at), rad_to_deg(atan(_terrain.slope_at(at).length()))])
	_hold = at
	_elite_at = at + Vector2(0.5, -3.5)
	await _frames(150)
	# Mostri: il primo ferito e preso di mira, il secondo a terra.
	_health.on_monster_struck(0, 45.0, null, true)
	_health.on_monster_struck(1, 99999.0, null, true)
	_marks.on_monster_targeted(0, id, true)
	# Aree degli élite: una per forma.
	_telegraphs.on_attack_telegraphed(id, -1, null, TechniqueData.Shape.CIRCLE, [at + Vector2(-5.0, -1.5)], [Vector2.ZERO], 2.6, 4.0)
	_telegraphs.on_attack_telegraphed(id + 1, -1, null, TechniqueData.Shape.LINE, [at + Vector2(1.5, -5.0)], [at + Vector2(8.0, -1.5)], 1.6, 4.0)
	_telegraphs.on_attack_telegraphed(id + 2, -1, null, TechniqueData.Shape.CONE, [at + Vector2(2.5, 1.0)], [at + Vector2(6.5, 3.0)], 60.0, 4.0)
	# Oggetti e fiori.
	_pickups.on_item_drop_requested(at + Vector2(-1.8, 2.2), 0, COLOR)
	_pickups.on_reactions_triggered(load("res://data/reactions/fioritura.tres") as ReactionData, [at + Vector2(0.5, 3.5)], [], -1)
	# Rovi in cerchio e in fila, un fiore di spine, un muro e un anello.
	_brambles.on_bramble_grown(id, TechniqueData.Shape.CIRCLE, at + Vector2(-5.0, 3.0), Vector2.ZERO, 1.6, 2, 2, 9.0, COLOR)
	_brambles.on_bramble_grown(id + 1, TechniqueData.Shape.LINE, at + Vector2(-7.0, -4.5), at + Vector2(-2.0, -5.5), 1.0, 2, 2, 9.0, COLOR)
	_brambles.on_flower_bloomed(id, at + Vector2(-2.5, 4.0), 9.0, COLOR)
	var wall: BarrierInfo = BarrierInfo.new()
	wall.id = id
	wall.center = at + Vector2(4.5, 5.0)
	wall.half_length = 2.5
	wall.thickness = 0.6
	wall.color = Color(0.7, 0.5, 0.25)
	_barriers.on_barriers_changed([wall])
	var brood: TechniqueData = load("res://data/moves/nature/sproutlings.tres")
	_summons.on_summon_requested(brood, AttackInfo.new(), 0, at, at + Vector2(-3.0, 0.5), 2.0)
	await _frames(45)
	_check_all(where)
	await _shot(where.replace(" ", "_"))
	# Pulito per il giro dopo.
	for k: int in 3:
		_telegraphs.on_attack_cancelled(id + k, -1)
	_marks.on_monster_targeted(0, id, false)
	_brambles.on_bramble_removed(id, false)
	_brambles.on_bramble_removed(id + 1, false)
	_brambles.on_flower_gone(id, false)
	_barriers.on_barriers_changed([])
	_summons.clear()


func _check_all(where: String) -> void:
	# In piedi: si toglie quanto stanno sopra i piedi, lungo il loro "su".
	var shown: Array[Dictionary] = _elite_bars.shown_bars()
	var off: float = INF
	if not shown.is_empty():
		var stand: Array = _elite_bars._stands[_elite_bars._quads[0]]
		off = _off(stand[0])
	_check(where, "la barra dell'élite parte dai suoi piedi", off < NEAR, off)
	off = INF
	for mark: Dictionary in _marks.shown_marks():
		var feet: Vector3 = _squad._views[mark["monster"]].global_position
		off = absf(((mark["position"] as Vector3) - feet).dot(mark["normal"]))
		off = maxf(off, absf(((mark["position"] as Vector3) - feet).dot(mark["up"]) - TargetMarks.HEIGHT) - TargetMarks.BOB)
	_check(where, "il segno sta sopra la testa del mostro", off < NEAR, off)
	off = -INF
	var life_bars: int = 0
	for k: int in 2:
		if _bars._bar_quads[k].visible:
			life_bars += 1
			var tall: float = (_bars._bar_quads[k].mesh as QuadMesh).size.y
			off = maxf(off, _off(_bars._bar_quads[k].global_position + _bars._basis.y * (MonsterBars.BAR_BELOW_FEET + tall * 0.5)))
	_check(where, "le barrette stanno sotto i piedi dei mostri", life_bars == 2 and off < NEAR, off)
	var ring: MeshInstance3D = _bars._ring_quads[1]
	_check(where, "il cerchio del rialzo non entra nel pendio", ring.visible and _sinks_decal(ring) > 0.0, _sinks_decal(ring))
	var points: PackedVector3Array = PackedVector3Array()
	var areas: ImmediateMesh = _telegraphs._mesh
	for surface: int in areas.get_surface_count():
		points.append_array(areas.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var least: float = INF
	var most: float = -INF
	for k: int in range(0, points.size(), 3):
		for spot: Vector3 in [points[k], (points[k] + points[k + 1]) * 0.5, (points[k + 1] + points[k + 2]) * 0.5, (points[k] + points[k + 1] + points[k + 2]) / 3.0]:
			var over: float = spot.y - _terrain.height_at(_flat(spot))
			least = minf(least, over)
			most = maxf(most, over)
	var began: int = Time.get_ticks_usec()
	for n: int in 20:
		_telegraphs._process(0.0)
	print("  disegnare tre aree costa %.2f ms" % ((Time.get_ticks_usec() - began) / 20000.0))
	_check(where, "le aree degli élite seguono il pendio (%d punti)" % points.size(), points.size() > 0 and least > 0.0 and most < 0.2, least)
	off = -INF
	for node: Node3D in _pickups._nodes:
		off = maxf(off, _off(node.global_position))
	for flower: Array in _pickups._flowers:
		off = maxf(off, _off((flower[0] as Node3D).global_position))
	_check(where, "oggetti e fiori sono posati a terra", off > -INF and off < NEAR, off)
	least = INF
	for flower: Array in _pickups._flowers:
		var petals: MeshInstance3D = (flower[0] as Node3D).get_child(0)
		for v: Vector3 in petals.mesh.get_faces():
			var spot: Vector3 = petals.global_transform * v
			least = minf(least, spot.y - _terrain.height_at(_flat(spot)))
	_check(where, "i petali non entrano nel pendio", least > 0.0, least)
	_check(where, "i rovi crescono dal terreno", _quads_off(_brambles._tuft_mesh, _brambles.config.bramble_sheet) < NEAR, _quads_off(_brambles._tuft_mesh, _brambles.config.bramble_sheet))
	_check(where, "i fiori di spine anche", _quads_off(_brambles._flower_mesh, _brambles.config.flower_sheet) < NEAR, _quads_off(_brambles._flower_mesh, _brambles.config.flower_sheet))
	_check(where, "le barriere anche", _quads_off(_barriers._mesh, _barriers.config.piece_sheet) < NEAR, _quads_off(_barriers._mesh, _barriers.config.piece_sheet))
	# Le creature saltellano: da terra in su, mai sotto.
	least = INF
	most = -INF
	for look: Array in _summons._looks.values():
		for n: int in int(look[5]):
			var buffer: PackedFloat32Array = look[3]
			var b: int = n * SummonSystem.BODY_STRIDE
			var over: float = buffer[b + 7] - _terrain.height_at(Vector2(buffer[b + 3], buffer[b + 11]))
			least = minf(least, over)
			most = maxf(most, over)
	_check(where, "le creature evocate corrono sul terreno", least > -NEAR and most < 1.0, least)


# Di quanto si alza sul terreno il punto più basso di un disegno steso (stesso
# conto dello shader ground_decal, sui quadretti del suo riquadro).
func _sinks_decal(quad: MeshInstance3D) -> float:
	var center: float = _terrain.height_at(_flat(quad.global_position))
	var faces: PackedVector3Array = quad.mesh.get_faces()
	var least: float = INF
	for k: int in range(0, faces.size(), 3):
		var middle: Vector3 = Vector3.ZERO
		for c: int in 3:
			var spot: Vector3 = quad.global_transform * faces[k + c]
			spot.y += _terrain.height_at(_flat(spot)) - center
			middle += spot / 3.0
		least = minf(least, middle.y - _terrain.height_at(_flat(middle)))
	return least


# Di quanto sbaglia la quota la base dei riquadri in piedi di un foglio.
func _quads_off(mesh: MultiMesh, sheet: VfxSheet) -> float:
	var worst: float = INF if mesh.visible_instance_count == 0 else 0.0
	var buffer: PackedFloat32Array = mesh.buffer
	for n: int in mesh.visible_instance_count:
		var b: int = n * 16
		var center: Vector3 = Vector3(buffer[b + 3], buffer[b + 7], buffer[b + 11])
		var wide: Vector3 = Vector3(buffer[b], buffer[b + 4], buffer[b + 8])
		var tall: Vector3 = Vector3(buffer[b + 1], buffer[b + 5], buffer[b + 9])
		var foot: Vector3 = center - wide * (0.5 - sheet.origin.x / sheet.frame_size.x) - tall * (sheet.origin.y / sheet.frame_size.y - 0.5)
		worst = maxf(worst, absf(foot.y - GroundShapes.HEIGHT - _terrain.height_at(_flat(foot))))
	return worst


# --- Aiuti ----------------------------------------------------------------------

func _off(p: Vector3) -> float:
	return absf(p.y - _terrain.height_at(_flat(p)))


func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _check(where: String, what: String, ok: bool, value: float) -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s: %s (%.3f)" % ["ok" if ok else "NO", where, what, value])


func _shot(title: String) -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--shots=").path_join(title + ".png"))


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
