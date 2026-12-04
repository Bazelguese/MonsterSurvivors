class_name AimPreview
extends Node3D
## La mira di una tecnica scelta dalla ruota: disegna a terra la gittata
## (cerchio tratteggiato attorno al mostro) e l'area (piena, verso il cursore),
## e mostra cosa succederà. Gira a tempo reale.
##
## Anteprima chiara (chiesta da Davide il 2026-12-03):
## - l'area ha il colore dell'elemento, un bordo spesso che pulsa e, per i
##   cerchi, una linea dal mostro al punto mirato;
## - dentro l'area si ripete l'effetto vero della tecnica, mezzo trasparente
##   (lo disegna il nodo "fantasma" degli effetti, con aim_technique_changed);
## - i nemici dentro l'area lampeggiano (lo fa l'orda) e sopra quelli deboli
##   all'elemento brilla una stella dorata, sopra quelli che resistono un
##   segno grigio;
## - vicino al mostro, un riquadro con nome, elemento, danno e il conteggio;
## - un élite non va a terra con un colpo solo: per lui il riquadro dice a che
##   punto è lo Squilibrio e cosa farebbe questo colpo ("◆ Squilibrio 1/3 → 2/3"),
##   e sotto i suoi piedi c'è la fila di rombi, col rombo di questo colpo che
##   lampeggia; se la tecnica fa di più sugli élite (Colpo al cuore) lo dice.
##
## Regole del design:
## - CIRCLE: l'area segue il cursore; oltre la gittata si ferma sul bordo.
## - LINE: parte dal mostro, si orienta verso il cursore, è lunga quanto la gittata.
## - NO_AIM: niente da mirare.

## L'area mirata in questo momento, per chi deve sapere chi c'è dentro.
## CIRCLE: a = centro, size = raggio. LINE: a = inizio, b = fine, size = larghezza.
## I punti sono nel mondo (x = X, y = Z). active = false: nessuna area.
## attack_type è il tipo della tecnica: serve a segnare i nemici deboli.
signal aim_area_changed(active: bool, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack_type: TypeData)
## La tecnica che si sta mirando e dove colpirebbe (null = nessuna), per il
## fantasma dell'effetto. Stessi punti di technique_confirmed.
signal aim_technique_changed(technique: TechniqueData, a: Vector2, b: Vector2)
## Il giocatore ha confermato la tecnica mirata con il clic sinistro.
## Per i cerchi a = b = centro; per le linee a = inizio, b = fine; senza mira a = b = mostro.
## Le tecniche si lanciano solo così, dal Focus (il lancio diretto non c'è più).
signal technique_confirmed(slot: int, a: Vector2, b: Vector2)

## Il cerchio della gittata è fatto di tanti trattini quanti questi.
const RANGE_DASHES: int = 40
const RANGE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.75)
const FILL_ALPHA: float = 0.3
const OUTLINE_ALPHA: float = 0.95
## Le aree già in coda si vedono più tenui di quella che si sta mirando.
const QUEUED_FADE: float = 0.55
## Area mirata: il riempimento e il bordo pulsano tra questi valori, tante
## volte al secondo.
const AIM_FILL_LOW: float = 0.28
const AIM_FILL_HIGH: float = 0.45
const AIM_BORDER_LOW: float = 0.16
const AIM_BORDER_HIGH: float = 0.3
const AIM_PULSE_HZ: float = 0.9
## L'alone attorno al bordo dell'area mirata: quanti strati e quanto si vede il primo.
const GLOW_LAYERS: int = 3
const GLOW_ALPHA: float = 0.16
## Linea dal mostro al centro dell'area: spessore e trattini (in unità).
const LEAD_WIDTH: float = 0.1
const LEAD_DASH: float = 0.5
## Il bordo delle aree in coda.
const QUEUED_BORDER: float = 0.1
## Le icone sopra i nemici: a che altezza (unità) e quanto grandi (pixel).
const MARK_HEIGHT: float = 1.5
const MARK_SIZE: float = 16.0
const WEAK_COLOR: Color = Color(1.0, 0.86, 0.2)
const RESIST_COLOR: Color = Color(0.7, 0.7, 0.72)
const REACT_COLOR: Color = Color(1.0, 0.5, 0.85)
## I rombi dello Squilibrio sotto i piedi degli élite mirati: grandezza e
## distanza fra uno e l'altro (pixel), colori (tacche prese, quella di questo
## colpo, quelle che mancano).
const STAGGER_SIZE: float = 11.0
const STAGGER_GAP: float = 26.0
const STAGGER_BELOW: float = 22.0
const STAGGER_TAKEN: Color = Color(1.0, 0.86, 0.2)
const STAGGER_EMPTY: Color = Color(0.12, 0.12, 0.2, 0.85)
## Il riquadro dei dati: larghezza e distanza dal mostro, in pixel.
const CARD_WIDTH: float = 330.0
const CARD_GAP: float = 70.0
## Sotto questa distanza la mira non si considera spostata (per il fantasma).
const MOVE_EPSILON: float = 0.01

@onready var _shapes: MeshInstance3D = %Shapes
@onready var _overlay: Control = %Overlay

var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _names: PackedStringArray = PackedStringArray()  # nome dello stadio di ogni mostro
var _monster_positions: PackedVector2Array = PackedVector2Array()
var _chosen: int = -1
var _mouse_position: Vector2 = Vector2.ZERO
var _area_active: bool = false
var _enemy_count: int = 0
var _weak_count: int = 0
var _resist_count: int = 0
var _reaction_count: int = 0
var _weak_marks: PackedVector2Array = PackedVector2Array()
var _resist_marks: PackedVector2Array = PackedVector2Array()
# Gli élite dentro l'area mirata (vedi on_aim_elites_changed).
var _elite_positions: PackedVector2Array = PackedVector2Array()
var _elite_staggers: PackedInt32Array = PackedInt32Array()
var _elite_maxes: PackedInt32Array = PackedInt32Array()
var _elite_weak: PackedByteArray = PackedByteArray()
var _mesh: ImmediateMesh = ImmediateMesh.new()
# L'ultima area calcolata per la tecnica scelta: è quella che il clic conferma.
var _aim_ready: bool = false
var _aim_a: Vector2 = Vector2.ZERO
var _aim_b: Vector2 = Vector2.ZERO
# Quella mandata al fantasma.
var _ghost_sent: bool = false
var _ghost_a: Vector2 = Vector2.ZERO
var _ghost_b: Vector2 = Vector2.ZERO
# Aree delle tecniche in coda (slot -> [a, b]).
var _queued: Dictionary = {}


func _ready() -> void:
	_shapes.mesh = _mesh
	_overlay.draw.connect(_draw_overlay)
	_mouse_position = get_viewport().get_mouse_position()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse_position = (event as InputEventMouse).position


func _unhandled_input(event: InputEvent) -> void:
	# Il clic che sceglie lo spicchio lo consuma la ruota: qui arriva solo quello
	# fatto dopo, a tecnica già scelta.
	if event.is_action_pressed(&"focus_confirm") and _chosen != -1 and _aim_ready:
		var slot: int = _chosen
		_queued[slot] = [_aim_a, _aim_b]
		_stop_aiming()
		technique_confirmed.emit(slot, _aim_a, _aim_b)
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	_mesh.clear_surfaces()
	_draw_queued()
	_overlay.queue_redraw()
	if _chosen == -1:
		return
	var technique: TechniqueData = _techniques[_chosen]
	var monster: Vector2 = _monster_positions[_owner_slots[_chosen]]
	var target: Array = _target_for(_chosen)
	var a: Vector2 = target[0]
	var b: Vector2 = target[1]
	var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * TAU * AIM_PULSE_HZ)
	var fill: float = lerpf(AIM_FILL_LOW, AIM_FILL_HIGH, pulse)
	var border: float = lerpf(AIM_BORDER_LOW, AIM_BORDER_HIGH, pulse)
	var color: Color = technique.type.color
	if technique.shape != TechniqueData.Shape.NO_AIM:
		GroundShapes.dashed_ring(_mesh, monster, technique.attack_range, RANGE_COLOR, RANGE_DASHES)
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			_dashed_lead(monster, a, technique.radius, color)
			_draw_area(technique, a, b, fill, border, 1.0)
			_set_area(true, technique.shape, a, b, technique.radius)
		TechniqueData.Shape.LINE:
			_draw_area(technique, a, b, fill, border, 1.0)
			_set_area(true, technique.shape, a, b, technique.width)
		TechniqueData.Shape.CONE:
			_draw_area(technique, a, b, fill, border, 1.0)
			_set_area(true, technique.shape, a, b, technique.angle_degrees)
		_:
			_set_area(false, technique.shape, a, b, 0.0)
	_aim_ready = true
	_send_ghost(technique, a, b)


# Dove colpirebbe adesso una tecnica, con il cursore dov'è: [a, b].
# CIRCLE: a = b = centro, dentro la gittata. LINE e CONE: a = mostro, b = punto
# alla gittata verso il cursore. Senza mira: a = b = mostro.
func _target_for(slot: int) -> Array:
	var technique: TechniqueData = _techniques[slot]
	var monster: Vector2 = _monster_positions[_owner_slots[slot]]
	var cursor: Vector2 = _cursor_on_ground()
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			var center: Vector2 = monster + (cursor - monster).limit_length(technique.attack_range)
			return [center, center]
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			var direction: Vector2 = cursor - monster
			direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.UP
			return [monster, monster + direction * technique.attack_range]
	return [monster, monster]


## Da collegare al segnale techniques_ready della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owners = owners
	_owner_slots = owner_slots


## Da collegare al segnale monster_names_changed della squadra: nel riquadro
## il nome del mostro è quello del suo stadio.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names


## Da collegare al segnale monster_positions_changed della squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monster_positions = positions


## Da collegare al segnale technique_chosen della ruota.
func on_technique_chosen(slot: int) -> void:
	_chosen = slot
	_aim_ready = false


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	for slot: int in _queued.keys():
		if not slots.has(slot):
			_queued.erase(slot)


## Da collegare al segnale choice_cancelled della ruota.
func on_choice_cancelled() -> void:
	_stop_aiming()


## Da collegare al segnale aim_preview_count_changed dell'orda.
func on_aim_preview_count_changed(count: int, weak_count: int, resist_count: int, reaction_count: int) -> void:
	_resist_count = resist_count
	_reaction_count = reaction_count
	_enemy_count = count
	_weak_count = weak_count


## Da collegare al segnale aim_marks_changed dell'orda: dove sono i nemici
## mirati deboli all'elemento e quelli che resistono.
func on_aim_marks_changed(weak: PackedVector2Array, resist: PackedVector2Array) -> void:
	_weak_marks = weak
	_resist_marks = resist


## Da collegare al segnale aim_elites_changed dell'orda: gli élite mirati e
## il loro Squilibrio.
func on_aim_elites_changed(positions: PackedVector2Array, _heights: PackedFloat32Array, staggers: PackedInt32Array, stagger_maxes: PackedInt32Array, weak: PackedByteArray) -> void:
	_elite_positions = positions
	_elite_staggers = staggers
	_elite_maxes = stagger_maxes
	_elite_weak = weak


## Per le prove: le righe del riquadro sugli élite mirati, a capo fra una e
## l'altra ("" se non ce ne sono).
func elite_preview_text() -> String:
	var texts: PackedStringArray = PackedStringArray()
	for line: Array in _elite_lines():
		texts.append(line[0])
	return "\n".join(texts)


func _stop_aiming() -> void:
	_chosen = -1
	_aim_ready = false
	_enemy_count = 0
	_weak_marks = PackedVector2Array()
	_resist_marks = PackedVector2Array()
	_elite_positions = PackedVector2Array()
	_elite_staggers = PackedInt32Array()
	_elite_maxes = PackedInt32Array()
	_elite_weak = PackedByteArray()
	if _area_active:
		_area_active = false
		aim_area_changed.emit(false, TechniqueData.Shape.NO_AIM, Vector2.ZERO, Vector2.ZERO, 0.0, null)
	if _ghost_sent:
		_ghost_sent = false
		aim_technique_changed.emit(null, Vector2.ZERO, Vector2.ZERO)


func _set_area(active: bool, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float) -> void:
	_area_active = active
	_aim_a = a
	_aim_b = b
	aim_area_changed.emit(active, shape, a, b, size, _techniques[_chosen].type if _chosen != -1 else null)


# Il fantasma si aggiorna solo quando la mira si sposta davvero.
func _send_ghost(technique: TechniqueData, a: Vector2, b: Vector2) -> void:
	if _ghost_sent and a.distance_to(_ghost_a) < MOVE_EPSILON and b.distance_to(_ghost_b) < MOVE_EPSILON:
		return
	_ghost_sent = true
	_ghost_a = a
	_ghost_b = b
	aim_technique_changed.emit(technique, a, b)


# Le aree in coda restano a terra, tenui. Quando partono, l'effetto lo
# disegna il sistema AttackEffects.
func _draw_queued() -> void:
	for slot: int in _queued:
		_draw_area(_techniques[slot], _queued[slot][0], _queued[slot][1], FILL_ALPHA * QUEUED_FADE, QUEUED_BORDER, QUEUED_FADE)


func _draw_area(technique: TechniqueData, a: Vector2, b: Vector2, fill: float, border: float, strength: float) -> void:
	var color: Color = technique.type.color
	var outline: Color = Color(color.lerp(Color.WHITE, 0.35), OUTLINE_ALPHA * strength)
	var edge: PackedVector2Array
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			GroundShapes.circle(_mesh, a, technique.radius, color, fill, 0.0)
			edge = GroundShapes.circle_points(a, technique.radius)
		TechniqueData.Shape.LINE:
			GroundShapes.strip(_mesh, a, b, technique.width, color, fill, 0.0)
			edge = GroundShapes.strip_points(a, b, technique.width)
		TechniqueData.Shape.CONE:
			var reach: float = a.distance_to(b)
			GroundShapes.sector(_mesh, a, (b - a).normalized(), reach, technique.angle_degrees, color, fill, 0.0)
			edge = GroundShapes.sector_points(a, (b - a).normalized(), reach, technique.angle_degrees)
		_:
			return
	# L'area mirata ha un alone morbido attorno al bordo, che respira col bordo.
	if strength >= 1.0:
		for glow: int in range(GLOW_LAYERS, 0, -1):
			GroundShapes.band(_mesh, edge, true, border * (1.0 + glow * 2.0), Color(color.lerp(Color.WHITE, 0.5), GLOW_ALPHA / glow))
	GroundShapes.band(_mesh, edge, true, border, outline)


# Linea tratteggiata dal mostro al bordo dell'area mirata.
func _dashed_lead(from: Vector2, center: Vector2, radius: float, color: Color) -> void:
	var span: Vector2 = center - from
	var length: float = span.length() - radius
	if length <= LEAD_DASH:
		return
	var direction: Vector2 = span / span.length()
	var lead: Color = Color(color.lerp(Color.WHITE, 0.4), 0.9)
	var at: float = 0.0
	while at < length:
		var end: float = minf(at + LEAD_DASH, length)
		GroundShapes.band(_mesh, PackedVector2Array([from + direction * at, from + direction * end]), false, LEAD_WIDTH, lead)
		at += LEAD_DASH * 2.0


# --- Sopra lo schermo: icone sui nemici e riquadro dei dati -----------------

func _draw_overlay() -> void:
	if _chosen == -1:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	# Solo i segni che stanno sullo schermo: per un nemico lontanissimo o
	# dietro la camera la stella verrebbe enorme e non si potrebbe disegnare.
	var view: Rect2 = Rect2(Vector2.ZERO, _overlay.size).grow(MARK_SIZE * 4.0)
	for p: Vector2 in _resist_marks:
		if _mark_visible(camera, p, view):
			_draw_resist_mark(_mark_on_screen(camera, p))
	for p: Vector2 in _weak_marks:
		if _mark_visible(camera, p, view):
			_draw_weak_mark(_mark_on_screen(camera, p))
	for k: int in _elite_positions.size():
		var feet: Vector3 = Vector3(_elite_positions[k].x, 0.0, _elite_positions[k].y)
		if not camera.is_position_behind(feet) and view.has_point(camera.unproject_position(feet)):
			_draw_stagger_row(camera.unproject_position(feet) + Vector2(0.0, STAGGER_BELOW), _elite_staggers[k], _elite_maxes[k], _elite_weak[k] == 1)
	_draw_card(camera)


func _mark_on_screen(camera: Camera3D, p: Vector2) -> Vector2:
	return camera.unproject_position(Vector3(p.x, MARK_HEIGHT, p.y))


func _mark_visible(camera: Camera3D, p: Vector2, view: Rect2) -> bool:
	var world: Vector3 = Vector3(p.x, MARK_HEIGHT, p.y)
	return not camera.is_position_behind(world) and view.has_point(camera.unproject_position(world))


# Debole: una stella dorata che brilla (questa tecnica lo manda a terra).
func _draw_weak_mark(at: Vector2) -> void:
	var s: float = MARK_SIZE
	# Ogni stella brilla col suo tempo, dato da dove sta.
	var twinkle: float = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008 + at.x * 0.05)
	_overlay.draw_circle(at, s * 1.5, Color(WEAK_COLOR, 0.18 * twinkle))
	_overlay.draw_circle(at, s * 0.8, Color(WEAK_COLOR, 0.35 * twinkle))
	var long: float = s * 1.25 * twinkle
	var thin: float = s * 0.22
	var star: PackedVector2Array = PackedVector2Array([
		at + Vector2(0.0, -long), at + Vector2(thin, -thin), at + Vector2(long, 0.0), at + Vector2(thin, thin),
		at + Vector2(0.0, long), at + Vector2(-thin, thin), at + Vector2(-long, 0.0), at + Vector2(-thin, -thin)])
	_overlay.draw_colored_polygon(star, WEAK_COLOR)
	_overlay.draw_circle(at, s * 0.22, Color.WHITE)


# Lo Squilibrio di un élite mirato: un rombo per colpo che serve, pieni quelli
# già presi; quello che questo colpo aggiungerebbe lampeggia.
func _draw_stagger_row(center: Vector2, taken: int, needed: int, adds: bool) -> void:
	if needed <= 0:
		return
	var blink: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
	var left: float = center.x - STAGGER_GAP * (needed - 1) * 0.5
	for n: int in needed:
		var at: Vector2 = Vector2(left + STAGGER_GAP * n, center.y)
		var fill: Color = STAGGER_EMPTY
		if n < taken:
			fill = STAGGER_TAKEN
		elif n == taken and adds:
			fill = STAGGER_EMPTY.lerp(Color.WHITE, blink)
		var s: float = STAGGER_SIZE
		var rhomb: PackedVector2Array = PackedVector2Array([at + Vector2(0.0, -s), at + Vector2(s, 0.0), at + Vector2(0.0, s), at + Vector2(-s, 0.0)])
		_overlay.draw_colored_polygon(rhomb, fill)
		rhomb.append(rhomb[0])
		_overlay.draw_polyline(rhomb, OrnateUi.GOLD, 2.0, true)


# Le righe del riquadro sugli élite dentro l'area: [testo, grandezza, colore].
func _elite_lines() -> Array:
	var lines: Array = []
	if _chosen == -1 or not _area_active:
		return lines
	var technique: TechniqueData = _techniques[_chosen]
	for k: int in _elite_positions.size():
		var taken: int = _elite_staggers[k]
		var needed: int = _elite_maxes[k]
		if _elite_weak[k] == 1 and taken + 1 >= needed:
			lines.append(["◆ Squilibrio %d/%d → a terra!" % [taken, needed], 24, WEAK_COLOR])
		elif _elite_weak[k] == 1:
			lines.append(["◆ Squilibrio %d/%d → %d/%d" % [taken, needed, taken + 1, needed], 24, WEAK_COLOR])
		else:
			lines.append(["◇ Squilibrio %d/%d: non debole" % [taken, needed], 22, Color(0.85, 0.85, 0.9)])
	if not _elite_positions.is_empty() and not is_equal_approx(technique.elite_damage_multiplier, 1.0):
		lines.append(["Danno x%s sull'élite" % _number(technique.elite_damage_multiplier), 22, WEAK_COLOR])
	return lines


# Resiste: cerchietto grigio con una barra.
func _draw_resist_mark(at: Vector2) -> void:
	var s: float = MARK_SIZE * 0.7
	_overlay.draw_circle(at, s, RESIST_COLOR)
	_overlay.draw_arc(at, s, 0.0, TAU, 20, Color.BLACK, 2.0, true)
	_overlay.draw_line(at + Vector2(-s * 0.55, 0.0), at + Vector2(s * 0.55, 0.0), Color.BLACK, 3.0)


# Il riquadro dei dati, accanto al mostro (dal lato opposto all'area).
func _draw_card(camera: Camera3D) -> void:
	var technique: TechniqueData = _techniques[_chosen]
	var owner: MonsterData = _owners[_chosen]
	var monster: Vector2 = _monster_positions[_owner_slots[_chosen]]
	var font: Font = ThemeDB.fallback_font
	var lines: Array = []  # [testo, grandezza, colore]
	lines.append([technique.display_name, 34, OrnateUi.TEXT])
	var owner_name: String = _names[_owner_slots[_chosen]] if _owner_slots[_chosen] < _names.size() else owner.display_name
	lines.append(["%s · %s" % [owner_name, technique.type.display_name], 20, OrnateUi.GOLD])
	# La riga dei dati va a capo tra un dato e l'altro se non ci sta.
	var row: String = ""
	for part: String in _detail_of(technique).split(" · ", false):
		var longer: String = part if row == "" else row + " · " + part
		if row != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x > CARD_WIDTH - 30.0:
			lines.append([row, 20, Color(0.9, 0.9, 0.9)])
			row = part
		else:
			row = longer
	if row != "":
		lines.append([row, 20, Color(0.9, 0.9, 0.9)])
	if _area_active:
		lines.append(["%d colpiti" % _enemy_count, 26, Color.WHITE])
		if _weak_count > 0:
			lines.append(["✦ %d a terra (deboli)" % _weak_count, 24, WEAK_COLOR])
		lines.append_array(_elite_lines())
		if _reaction_count > 0:
			lines.append(["%d %s" % [_reaction_count, "reazione" if _reaction_count == 1 else "reazioni"], 24, REACT_COLOR])
		if _resist_count > 0:
			lines.append(["%d %s" % [_resist_count, "resiste" if _resist_count == 1 else "resistono"], 22, RESIST_COLOR])
	var height: float = 30.0
	# Le righe troppo lunghe per il riquadro (il nome della tecnica, lo
	# Squilibrio) rimpiccioliscono.
	for line: Array in lines:
		line[1] = OrnateUi.fit_size(font, line[0], line[1], CARD_WIDTH - 30.0)
	for line: Array in lines:
		height += (line[1] as int) + 10.0
	var on_screen: Vector2 = camera.unproject_position(Vector3(monster.x, 0.0, monster.y))
	var aim_screen: Vector2 = camera.unproject_position(Vector3(_aim_a.x, 0.0, _aim_a.y))
	# Dal lato opposto a dove si mira, così non copre l'area.
	var left: bool = aim_screen.x >= on_screen.x
	var x: float = on_screen.x - CARD_GAP - CARD_WIDTH if left else on_screen.x + CARD_GAP
	var y: float = on_screen.y - height * 0.5
	var view: Vector2 = _overlay.size
	x = clampf(x, 16.0, view.x - CARD_WIDTH - 16.0)
	y = clampf(y, 80.0, view.y - height - 140.0)
	var rect: Rect2 = Rect2(x, y, CARD_WIDTH, height)
	OrnateUi.panel(_overlay, rect, technique.type.color)
	var line_y: float = y + 14.0
	for k: int in lines.size():
		var line: Array = lines[k]
		var size: int = line[1]
		line_y += size
		OrnateUi.text(_overlay, font, Vector2(x + 22.0, line_y), line[0], HORIZONTAL_ALIGNMENT_LEFT, CARD_WIDTH - 30.0, size, line[2])
		line_y += 10.0
		# Un filo dorato sotto la riga di mostro ed elemento.
		if k == 1:
			OrnateUi.rule(_overlay, Vector2(x + CARD_WIDTH * 0.5, line_y), CARD_WIDTH * 0.42, OrnateUi.GOLD)
			line_y += 8.0


# Una riga con quello che fa la tecnica, dai suoi dati.
func _detail_of(technique: TechniqueData) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if technique.damage > 0.0:
		parts.append("Danno %s" % _number(technique.damage))
	if technique.damage_per_second > 0.0:
		parts.append("%s al secondo" % _number(technique.damage_per_second))
	match technique.effect:
		TechniqueData.Effect.STUN:
			parts.append("stordisce %s s" % _number(technique.stun_seconds))
		TechniqueData.Effect.KNOCKBACK:
			parts.append("respinge")
		TechniqueData.Effect.PULL:
			parts.append("attira")
		TechniqueData.Effect.DECOY:
			parts.append("esca per %s s" % _number(technique.duration))
		TechniqueData.Effect.SHIELD:
			parts.append("scudo per %s s" % _number(technique.duration))
		TechniqueData.Effect.HEAL_AND_SCALD:
			parts.append("cura il %d%%" % roundi(technique.heal_fraction * 100.0))
		TechniqueData.Effect.DASH, TechniqueData.Effect.DASH_AND_BURN, TechniqueData.Effect.DASH_TO_TAMER:
			parts.append("scatto")
		TechniqueData.Effect.LEAP_AND_BURN:
			parts.append("balzo")
		TechniqueData.Effect.BURROW:
			parts.append("sotto terra")
		TechniqueData.Effect.CHAIN:
			parts.append("salta %d volte" % technique.chain_jumps)
		TechniqueData.Effect.TRAP:
			parts.append("tagliola")
		TechniqueData.Effect.STAT_BOOST:
			parts.append("potenzia per %s s" % _number(technique.duration))
		TechniqueData.Effect.NEEDLE_STORM:
			parts.append("aghi per %s s" % _number(technique.duration))
		TechniqueData.Effect.SQUAD_BOOST:
			parts.append("squadra x%s %s per %s s" % [_number(technique.boost_multiplier), MonsterData.STAT_NAMES[technique.boost_stat].to_lower(), _number(technique.duration)])
			if technique.recharge_speed > 1.0:
				parts.append("ricariche +%d%%" % roundi((technique.recharge_speed - 1.0) * 100.0))
		TechniqueData.Effect.BOLT_RAIN:
			parts.append("%d fulmini in %s s attorno al domatore" % [technique.hits, _number(technique.duration)])
	if technique.burn_damage_per_second > 0.0:
		parts.append("brucia")
	if technique.bleed_damage_per_second > 0.0:
		parts.append("sanguina")
	if technique.terror_seconds > 0.0:
		parts.append("terrore")
	if technique.kill_terror_seconds > 0.0:
		parts.append("chi muore terrorizza i vicini")
	if technique.kill_corrupt_count > 0:
		parts.append("se uccide un corrotto, corrompe %d vicini" % technique.kill_corrupt_count)
	if technique.slow_fraction > 0.0:
		parts.append("rallenta")
	if not is_equal_approx(technique.elite_damage_multiplier, 1.0):
		parts.append("x%s sugli élite" % _number(technique.elite_damage_multiplier))
	parts.append("ricarica %s s" % _number(technique.cooldown))
	return " · ".join(parts)


func _number(value: float) -> String:
	return str(int(value)) if is_equal_approx(value, roundf(value)) else "%.1f" % value


# Il punto del terreno sotto il cursore del mouse.
func _cursor_on_ground() -> Vector2:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return Vector2.ZERO
	var origin: Vector3 = camera.project_ray_origin(_mouse_position)
	var direction: Vector3 = camera.project_ray_normal(_mouse_position)
	if direction.y > -0.001:
		return Vector2(origin.x, origin.z)
	var hit: Vector3 = origin + direction * (origin.y / -direction.y)
	return Vector2(hit.x, hit.z)
