extends CanvasLayer
## Scena di prova del passo 16: i movimenti dello stadio 1 delle 8 linee.
## Mette in squadra tre mostri (Tab passa alla squadra successiva), fa
## camminare il domatore da solo (P accende e spegne) e scrive a sinistra
## quale movimento ha ogni mostro. E porta tutti allo stadio successivo.
## Ogni secondo scrive nel pannello Output quanto ogni mostro è lontano dal
## domatore; dopo report_after secondi controlla la spirale, il cammino verso
## l'orda e i balzi, e scrive "Movimenti: tutto come previsto" oppure cosa no.

const BEHAVIOR_NAMES: PackedStringArray = ["guardia", "zig-zag", "giro del Perimetro", "orbita", "si pianta e scatta", "scatti verso l'orda", "spirale", "cammina verso l'orda", "saltella accanto al domatore", "sottoterra (non ancora)", "seduto (non ancora)"]
const ZONE_NAMES: PackedStringArray = ["Attorno", "Campo", "Perimetro"]
## La passeggiata automatica: direzioni e secondi per ognuna (zero = fermo).
const WALK_STEPS: Array[Vector2] = [Vector2.RIGHT, Vector2.ZERO, Vector2.UP, Vector2.ZERO, Vector2.LEFT, Vector2.ZERO, Vector2.DOWN, Vector2.ZERO]
## Spirale: di quanto deve tornare indietro (0 = bordo dell'Attorno, 1 = bordo
## del Campo) per contare un cambio di verso.
const SPIRAL_SWING: float = 0.3
const WALK_STEP_SECONDS: PackedFloat32Array = [2.5, 1.5, 2.0, 1.5, 2.5, 1.5, 2.0, 1.5]

# La squadra scelta resta tra un ricaricamento della scena e l'altro.
static var _group: int = 0

## Le squadre da provare, tre mostri alla volta, una dopo l'altra.
@export var squads: Array[MonsterData] = []
@export var squad: Squad
@export var tamer: Tamer
@export var horde: Horde
@export var zones: CombatZones
## Se il domatore cammina da solo all'avvio.
@export var auto_walk: bool = true
## Ogni quanti secondi arrivano altri nemici, e quanti; solo se in tutto
## sono meno di max_enemies (qui nessuno li sconfigge).
@export var spawn_every: float = 5.0
@export var spawn_amount: int = 30
@export var max_enemies: int = 150
## Ogni quanti secondi passare da soli allo stadio successivo, come col
## tasto E (0 = mai).
@export var stage_every: float = 0.0
## Dopo quanti secondi scrivere il resoconto dei controlli (0 = mai).
@export var report_after: float = 40.0

var _monsters: Array[MonsterData] = []
var _stages: PackedInt32Array = PackedInt32Array([0, 0, 0])
var _label: Label
var _time: float = 0.0
var _spawn_left: float = 0.0
var _print_left: float = 1.0
var _walk_step: int = WALK_STEPS.size() - 1  # così il primo passo è il primo dell'elenco
var _walk_left: float = 0.0
var _reported: bool = false
var _enemy_count: int = 0
var _stage_left: float = 0.0

var _tamer_pos: Vector2 = Vector2.ZERO
var _positions: PackedVector2Array = PackedVector2Array()
var _around_radius: float = 0.0
var _field: PackedVector2Array = PackedVector2Array()
var _densest: Vector2 = Vector2(INF, INF)

# Misure per i controlli, una voce per mostro.
var _min_distance: PackedFloat32Array = PackedFloat32Array([INF, INF, INF])
var _max_distance: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
var _spiral_swings: PackedInt32Array = PackedInt32Array([0, 0, 0])  # volte che passa da allargarsi a stringersi
var _spiral_extreme: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])  # il punto più lontano (o vicino) da quando ha cambiato verso
var _min_spread: PackedFloat32Array = PackedFloat32Array([INF, INF, INF])
var _max_spread: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
var _spiral_growing: PackedByteArray = PackedByteArray([1, 1, 1])
var _hops: PackedInt32Array = PackedInt32Array([0, 0, 0])  # balzi contati (da fermo a in movimento)
var _was_moving: PackedByteArray = PackedByteArray([0, 0, 0])
var _still_while_tamer_walks: PackedInt32Array = PackedInt32Array([0, 0, 0])
var _frames_tamer_walks: int = 0
var _walk_gap_sum: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])  # distanza dal gruppo, sommata
var _walk_gap_first: PackedFloat32Array = PackedFloat32Array([-1.0, -1.0, -1.0])
var _walk_samples: PackedInt32Array = PackedInt32Array([0, 0, 0])


func _ready() -> void:
	var groups: int = maxi(int(squads.size() / 3.0), 1)
	_group = _group % groups
	for k: int in 3:
		_monsters.append(squads[_group * 3 + k])
	_label = Label.new()
	# In basso a sinistra: in alto c'è il pannello di debug.
	_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label.position.x = 16.0
	_label.offset_bottom = -16.0
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	tamer.position_changed.connect(_on_tamer_position_changed)
	tamer.hp_changed.connect(_on_tamer_hp_changed)
	squad.monster_positions_changed.connect(_on_monster_positions_changed)
	horde.threat_updated.connect(_on_threat_updated)
	horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	zones.layout_changed.connect(_on_layout_changed)
	squad.on_squad_chosen(_monsters)
	_spawn_left = spawn_every
	_update_label()
	var names: PackedStringArray = PackedStringArray()
	for data: MonsterData in _monsters:
		names.append(data.display_name)
	print("Movimenti: squadra %d di %d (%s)." % [_group + 1, groups, ", ".join(names)])


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_TAB:
			_release_walk()
			_group += 1
			get_tree().reload_current_scene()
		KEY_P:
			auto_walk = not auto_walk
			if not auto_walk:
				_release_walk()
			_update_label()
		KEY_E:
			_next_stage()


func _process(delta: float) -> void:
	_time += delta
	if auto_walk:
		_update_walk(delta)
	_spawn_left -= delta
	if _spawn_left <= 0.0:
		_spawn_left = spawn_every
		if _enemy_count < max_enemies:
			horde.spawn(spawn_amount)
	if stage_every > 0.0:
		_stage_left += delta
		if _stage_left >= stage_every:
			_stage_left = 0.0
			_next_stage()
	_print_left -= delta
	if _print_left <= 0.0:
		_print_left = 1.0
		_print_distances()
	if report_after > 0.0 and not _reported and _time >= report_after:
		_reported = true
		_report()


# Tutti e tre allo stadio successivo (dopo il terzo si torna al primo).
func _next_stage() -> void:
	for k: int in 3:
		var count: int = _monsters[k].stages.size()
		if count > 0:
			_stages[k] = (_stages[k] + 1) % count
			squad.set_stage(k, _stages[k])
	_update_label()
	print("Movimenti: stadi %d, %d, %d." % [_stages[0] + 1, _stages[1] + 1, _stages[2] + 1])


# La passeggiata: preme e rilascia i tasti di movimento come farebbe il giocatore.
func _update_walk(delta: float) -> void:
	_walk_left -= delta
	if _walk_left > 0.0:
		return
	_release_walk()
	_walk_step = (_walk_step + 1) % WALK_STEPS.size()
	_walk_left = WALK_STEP_SECONDS[_walk_step]
	var direction: Vector2 = WALK_STEPS[_walk_step]
	if direction.x > 0.0:
		Input.action_press(&"move_right")
	elif direction.x < 0.0:
		Input.action_press(&"move_left")
	elif direction.y < 0.0:
		Input.action_press(&"move_up")
	elif direction.y > 0.0:
		Input.action_press(&"move_down")


func _release_walk() -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)


func _tamer_walking() -> bool:
	return auto_walk and WALK_STEPS[_walk_step] != Vector2.ZERO


func _on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)


# Il domatore non deve morire: in questa scena i mostri non attaccano.
func _on_tamer_hp_changed(hp: int, max_hp: int) -> void:
	if hp * 2 < max_hp:
		tamer.on_heal_requested(1.0)


# Questo nodo sta prima delle zone nella scena: così è già in ascolto quando
# le zone mandano la loro forma all'avvio.
func _on_layout_changed(around_radius: float, field: PackedVector2Array, _screen: PackedVector2Array) -> void:
	_around_radius = around_radius
	_field = field


func _on_threat_updated(_has_enemies: bool, _nearest: Vector2, _sides: PackedInt32Array, _strongest: Vector2, densest: Vector2) -> void:
	_densest = densest


func _on_monster_positions_changed(positions: PackedVector2Array) -> void:
	var walking: bool = _tamer_walking()
	if walking:
		_frames_tamer_walks += 1
	for k: int in mini(positions.size(), 3):
		var distance: float = positions[k].distance_to(_tamer_pos)
		if _time > 2.0:
			_min_distance[k] = minf(_min_distance[k], distance)
			_max_distance[k] = maxf(_max_distance[k], distance)
		var behavior: MonsterData.Behavior = _behavior(k)
		if behavior == MonsterData.Behavior.SPIRAL:
			# Il Campo non è un cerchio: la distanza cambia anche lungo il giro.
			# Conta quanta strada ha fatto fra i due bordi, nella sua direzione.
			var spread: float = _spiral_spread(positions[k] - _tamer_pos, _monsters[k].radius)
			_min_spread[k] = minf(_min_spread[k], spread)
			_max_spread[k] = maxf(_max_spread[k], spread)
			if _spiral_growing[k] == 1:
				_spiral_extreme[k] = maxf(_spiral_extreme[k], spread)
				if spread < _spiral_extreme[k] - SPIRAL_SWING:
					_spiral_growing[k] = 0
					_spiral_swings[k] += 1
					_spiral_extreme[k] = spread
			else:
				_spiral_extreme[k] = minf(_spiral_extreme[k], spread)
				if spread > _spiral_extreme[k] + SPIRAL_SWING:
					_spiral_growing[k] = 1
					_spiral_swings[k] += 1
					_spiral_extreme[k] = spread
		elif behavior == MonsterData.Behavior.HOP_BESIDE and _positions.size() == positions.size():
			var moving: int = 1 if positions[k].distance_to(_positions[k]) > 0.0001 else 0
			if moving == 1 and _was_moving[k] == 0:
				_hops[k] += 1
			if walking and moving == 0:
				_still_while_tamer_walks[k] += 1
			_was_moving[k] = moving
		elif behavior == MonsterData.Behavior.WALK_TO_HORDE and _densest.is_finite() and _time > 1.0:
			var gap: float = positions[k].distance_to(_densest)
			if _walk_gap_first[k] < 0.0:
				_walk_gap_first[k] = gap
			_walk_gap_sum[k] += gap
			_walk_samples[k] += 1
	_positions = positions.duplicate()


# Dove sta il mostro fra il bordo dell'Attorno (0) e il bordo del Campo (1),
# nella direzione in cui si trova rispetto al domatore.
func _spiral_spread(offset: Vector2, inset: float) -> float:
	var inner: float = _around_radius + inset
	var far: float = INF
	var direction: Vector2 = offset.normalized()
	for k: int in _field.size():
		var hit: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, direction * 1000.0, _field[k], _field[(k + 1) % _field.size()])
		if hit != null:
			far = minf(far, (hit as Vector2).length())
	if not is_finite(far) or far - inset <= inner:
		return 0.0
	return (offset.length() - inner) / (far - inset - inner)


func _behavior(k: int) -> MonsterData.Behavior:
	var data: MonsterData = _monsters[k]
	return data.behavior if data.stages.is_empty() else data.stages[_stages[k]].behavior


func _print_distances() -> void:
	if _positions.size() < 3:
		return
	var parts: PackedStringArray = PackedStringArray()
	for k: int in 3:
		var text: String = "%s %.1f" % [_monsters[k].display_name, _positions[k].distance_to(_tamer_pos)]
		if _behavior(k) == MonsterData.Behavior.WALK_TO_HORDE and _densest.is_finite():
			text += " (dal gruppo %.1f)" % _positions[k].distance_to(_densest)
		if _behavior(k) == MonsterData.Behavior.HOP_BESIDE:
			text += " (balzi %d)" % _hops[k]
		parts.append(text)
	print("t=%2d s, distanza dal domatore: %s" % [int(_time), " | ".join(parts)])


# I controlli: la spirale va dal bordo dell'Attorno a quasi il bordo del Campo
# e cambia verso più volte; la tartaruga si avvicina al gruppo; la medusa
# resta nell'Attorno e si muove a balzi (ferma per una parte del tempo anche
# mentre il domatore cammina).
func _report() -> void:
	var problems: PackedStringArray = PackedStringArray()
	for k: int in 3:
		var who: String = _monsters[k].display_name
		match _behavior(k):
			MonsterData.Behavior.SPIRAL:
				print("Spirale di %s: da %.1f a %.1f dal domatore; fra i due bordi da %d%% a %d%%; cambi di verso %d." % [who, _min_distance[k], _max_distance[k], int(_min_spread[k] * 100.0), int(_max_spread[k] * 100.0), _spiral_swings[k]])
				if _min_spread[k] > 0.05:
					problems.append("%s non si stringe fino all'Attorno (%d%%)." % [who, int(_min_spread[k] * 100.0)])
				if _max_spread[k] < 0.95:
					problems.append("%s non si allarga fino al bordo del Campo (%d%%)." % [who, int(_max_spread[k] * 100.0)])
				if _spiral_swings[k] < 2:
					problems.append("%s non si allarga e stringe (cambi di verso: %d)." % [who, _spiral_swings[k]])
			MonsterData.Behavior.WALK_TO_HORDE:
				var average: float = _walk_gap_sum[k] / maxf(float(_walk_samples[k]), 1.0)
				print("Cammino di %s: dal gruppo più fitto all'inizio %.1f, in media %.1f." % [who, _walk_gap_first[k], average])
				if _walk_samples[k] == 0 or average >= _walk_gap_first[k]:
					problems.append("%s non si avvicina al gruppo di nemici." % who)
			MonsterData.Behavior.HOP_BESIDE:
				var still: float = float(_still_while_tamer_walks[k]) / maxf(float(_frames_tamer_walks), 1.0)
				print("Balzi di %s: %d balzi, massimo %.1f dal domatore (Attorno %.1f), ferma il %d%% del tempo mentre il domatore cammina." % [who, _hops[k], _max_distance[k], _around_radius, int(still * 100.0)])
				if _max_distance[k] > _around_radius:
					problems.append("%s esce dall'Attorno (%.1f)." % [who, _max_distance[k]])
				if _hops[k] < 5 or still < 0.2:
					problems.append("%s non si muove a balzi." % who)
	if problems.is_empty():
		print("Movimenti: tutto come previsto.")
	else:
		for problem: String in problems:
			push_error(problem)


func _update_label() -> void:
	var lines: PackedStringArray = PackedStringArray()
	for k: int in 3:
		var data: MonsterData = _monsters[k]
		var shown: String = data.display_name if data.stages.is_empty() else data.stages[_stages[k]].display_name
		lines.append("%s (stadio %d) - %s: %s" % [shown, _stages[k] + 1, ZONE_NAMES[data.zone], BEHAVIOR_NAMES[_behavior(k)]])
	lines.append("")
	lines.append("Tab: altra squadra   E: stadio successivo   P: passeggiata %s" % ("accesa" if auto_walk else "spenta"))
	lines.append("F3: zone   F2: altri nemici   WASD: muovi il domatore")
	_label.text = "\n".join(lines)
