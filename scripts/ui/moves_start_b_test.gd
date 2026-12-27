extends Node3D
## Scena di prova del passo M3 delle mosse, parte b: scenes/tests/test_moves_start_b.tscn.
## Sette mosse nuove dei gruppi d'inizio: Spore Burst e Puffball (Natura),
## Slipstream e Wind Shear (Aria), Static Pulse (Fulmine), Whiplash (coda) e
## Tangle (tentacoli e appendici).
## Sistemi veri: Orda, Combattimento, AttackEffects e VolumeEffects. Niente
## Squadra: la prova lancia ogni mossa da sola come farebbe la Squadra (dal
## punto del mostro, verso dove mira), su nemici messi da lei in posti precisi,
## tenuti fermi e con tanta vita; quelli della mossa di prima vengono portati
## via lontano. Per ogni mossa controlla:
## - la scheda: genere, gesto, elemento (del catalogo; per le mosse del corpo
##   quello della parte del corpo del mostro che la usa) e il nome della riga
##   nella scheda delle linee che la imparano;
## - le misure: chi sta dentro l'area dei dati è colpito, chi sta appena fuori no;
## - il danno di ognuno (Whiplash: doppio con la punta) e il segno dell'elemento;
## - lo stato (Tangle stordisce e basta, è una mossa di controllo; le altre
##   lasciano lo stato del loro elemento, dal passo M19);
## - l'effetto a schermo: al lancio parte qualcosa (Puffball: i tre funghi,
##   poi la nube quando uno scoppia).
## Puffball: tre funghi attorno al punto mirato; chi ne calpesta uno lo fa
## scoppiare e la nube colpisce tutti quelli attorno, senza afferrarli; al
## massimo max_active funghi a terra.
##
## Nel pannello Output: un "[ok]" o "[NO]" per controllo, poi la riga finale
## "Mosse d'inizio (b): tutto come previsto (N controlli)." oppure cosa non va.
## Opzioni (dopo "--"):
##   --quit-at-end   si chiude da sola alla fine
##   --pose=N        niente controlli: la mossa N (1 Spore Burst, 2 Puffball,
##                   3 Slipstream, 4 Wind Shear, 5 Static Pulse, 6 Whiplash,
##                   7 Tangle) lanciata di continuo sui suoi nemici, da guardare

## Whiplash del furetto brucia: quanti secondi di bruciatura al massimo fra
## il colpo e la misura del danno.
const BURN_DRIFT_SECONDS: float = 0.5
const MOVE_NAMES: PackedStringArray = ["Spore Burst", "Puffball", "Slipstream", "Wind Shear", "Static Pulse", "Whiplash", "Tangle"]
## Vita dei nemici di prova: non muoiono mai.
const ENEMY_HP: float = 1000.0
const DAMAGE_TOLERANCE: float = 0.001
const SIZE_TOLERANCE: float = 0.001
## Dove parte il mostro di ogni mossa (ognuna ha il suo posto, una fila
## dopo l'altra) e verso dove mira.
const STAGE_ORIGIN: Vector2 = Vector2(-5.0, -36.0)
const STAGE_STEP: Vector2 = Vector2(0.0, 12.0)
const AIM: Vector2 = Vector2.RIGHT
## Dove finiscono i nemici delle mosse già provate, e i funghi della prova del
## massimo di Puffball: lontano da tutto.
const PARKING: Vector2 = Vector2(-60.0, 70.0)
const FAR_TRAPS: Vector2 = Vector2(60.0, -70.0)
## Quanto fuori dall'area mettere chi non deve essere colpito (unità, oltre il
## raggio del nemico).
const OUTSIDE_MARGIN: float = 0.6
## Frame da aspettare dopo aver messo i nemici e dopo un lancio.
const SETTLE_FRAMES: int = 3
## Frame al massimo per vedere scoppiare un fungo.
const BURST_WAIT_FRAMES: int = 30
## Posa: secondi veri fra un lancio e l'altro.
const POSE_EVERY: float = 1.6

@export var spore_burst: TechniqueData
@export var puffball: TechniqueData
@export var slipstream: TechniqueData
@export var wind_shear: TechniqueData
@export var static_pulse: TechniqueData
@export var whiplash: TechniqueData
@export var tangle: TechniqueData
## Le linee che imparano queste mosse (solo lette: nomi e parti del corpo).
@export var furetto: MonsterData
@export var medusa: MonsterData
@export var lumaca: MonsterData
@export var colibri: MonsterData
@export var lemure: MonsterData
@export var nature: TypeData
@export var air: TypeData
@export var lightning: TypeData
@export var skybolt: TechniqueData

@onready var _horde: Horde = $Horde
@onready var _combat: CombatSystem = $CombatSystem
@onready var _fx: AttackEffects = $AttackEffects
@onready var _vol: VolumeEffects = $VolumeEffects
@onready var _camera: CameraRig = $CameraRig
@onready var _label: Label = %Report

var _quit_at_end: bool = false
var _pose: int = 0
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _current: String = ""
# I nemici della mossa in prova (indici dell'orda) e la loro vita prima del lancio.
var _enemies: PackedInt32Array = PackedInt32Array()
var _hp_before: PackedFloat32Array = PackedFloat32Array()
var _parked: int = 0
# Quello che manda il combattimento.
var _traps_placed: Array = []  # [centro, raggio]
var _trap_count: int = 0
var _sprung: int = 0
var _shown: Array = []  # [forma, a, misura, variante, foglio]


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_combat.trap_placed.connect(func(center: Vector2, radius: float, _s: float, _c: Color) -> void: _traps_placed.append([center, radius]))
	_combat.traps_changed.connect(func(count: int) -> void: _trap_count = count)
	_combat.trap_sprung.connect(func(_p: Vector2) -> void: _sprung += 1)
	_combat.hit_area_shown.connect(func(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, _c: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet) -> void: _shown.append([shape, a, size, vfx, sheet]))
	# Il domatore lontano: i nemici fermi non lo raggiungono.
	_horde.on_tamer_position_changed(Vector3(PARKING.x, 0.0, -PARKING.y))
	print("Mosse d'inizio (b): prova%s" % ("" if _pose == 0 else " (posa %d)" % _pose))
	if _pose > 0:
		_play_pose.call_deferred(clampi(_pose, 1, MOVE_NAMES.size()) - 1)
	else:
		_play.call_deferred()


func _play() -> void:
	await _frames(2)
	_check_sheets()
	await _test_spore_burst()
	await _test_puffball()
	await _test_slipstream()
	await _test_wind_shear()
	await _test_static_pulse()
	await _test_whiplash()
	await _test_tangle()
	_report()
	if _quit_at_end:
		get_tree().quit()


# --- Le schede ------------------------------------------------------------------

# Genere, gesto, elemento e nome nelle schede delle linee.
func _check_sheets() -> void:
	_current = "Schede"
	_check_element_move(spore_burst, nature, TechniqueData.Gesture.CONE, TechniqueData.Shape.CONE, [lumaca])
	_check_element_move(puffball, nature, TechniqueData.Gesture.TRAP, TechniqueData.Shape.CIRCLE, [lumaca])
	_check_element_move(slipstream, air, TechniqueData.Gesture.DASH, TechniqueData.Shape.LINE, [colibri])
	_check_element_move(wind_shear, air, TechniqueData.Gesture.LONG_LINE, TechniqueData.Shape.LINE, [colibri])
	_check_element_move(static_pulse, lightning, TechniqueData.Gesture.RING, TechniqueData.Shape.NO_AIM, [lemure])
	_check_body_move(whiplash, TechniqueData.BodyPart.TAIL, TechniqueData.Gesture.LONG_LINE, TechniqueData.Shape.LINE, [furetto, lemure])
	_check_body_move(tangle, TechniqueData.BodyPart.TENTACLES, TechniqueData.Gesture.CONE, TechniqueData.Shape.CONE, [lumaca])
	# Medusa: ha i tentacoli (Tangle è fuori dalla sua lista, ma la parte c'è).
	_check("Tangle in mano alla medusa sarebbe d'Acqua", tangle.element_in(medusa, 0) == medusa.primary_type, tangle.element_in(medusa, 0).display_name)
	# Static Pulse: "con una ricarica breve", almeno come la Saetta (Skybolt).
	_check("Static Pulse si ricarica presto (non più di Skybolt)", static_pulse.cooldown <= skybolt.cooldown, "%.1f s, Skybolt %.1f s" % [static_pulse.cooldown, skybolt.cooldown])
	# Slipstream riusa lo scatto della Squadra (il mostro percorre la linea).
	_check("Slipstream è uno scatto che sposta il mostro", slipstream.effect == TechniqueData.Effect.DASH and Squad._moves_monster(slipstream) and slipstream.dash_speed > 0.0, "effetto %d" % slipstream.effect)
	# Gli effetti scelti dai dati stanno nella libreria (altrimenti non si vedono).
	for move: TechniqueData in [static_pulse, whiplash]:
		_check("%s: il suo effetto è nella libreria" % move.display_name, _fx.config.library.has(move.vfx_sheet), str(move.vfx_sheet))


func _check_element_move(move: TechniqueData, element: TypeData, gesture: TechniqueData.Gesture, shape: TechniqueData.Shape, lines: Array) -> void:
	var name: String = move.display_name
	_check("%s: catalogo dell'elemento (%s)" % [name, element.display_name], move.move_kind == TechniqueData.MoveKind.ELEMENT and move.type == element and move.body_part == TechniqueData.BodyPart.NONE, "genere %d, %s" % [move.move_kind, move.type.display_name])
	_check("%s: gesto %d, uno dei gesti di %s" % [name, gesture, element.display_name], move.gesture == gesture and element.gestures.has(gesture), "gesto %d" % move.gesture)
	_check("%s: forma %d" % [name, shape], move.shape == shape, "forma %d" % move.shape)
	for line: MonsterData in lines:
		_check("%s: nella scheda di %s" % [name, line.display_name], _listed(line, name), "")


func _check_body_move(move: TechniqueData, part: TechniqueData.BodyPart, gesture: TechniqueData.Gesture, shape: TechniqueData.Shape, lines: Array) -> void:
	var name: String = move.display_name
	_check("%s: catalogo del corpo, parte %d" % [name, part], move.move_kind == TechniqueData.MoveKind.BODY and move.body_part == part, "genere %d, parte %d" % [move.move_kind, move.body_part])
	_check("%s: gesto %d" % [name, gesture], move.gesture == gesture, "gesto %d" % move.gesture)
	_check("%s: forma %d" % [name, shape], move.shape == shape, "forma %d" % move.shape)
	for line: MonsterData in lines:
		_check("%s: nella scheda di %s" % [name, line.display_name], _listed(line, name), "")
		var has_part: bool = false
		for item: BodyPartData in line.body_parts_at(0):
			has_part = has_part or item.part == part
		_check("%s: %s ha la parte allo stadio 1" % [name, line.display_name], has_part, "")
		var element: TypeData = move.element_in(line, 0)
		_check("%s in mano a %s: elemento della parte (%s)" % [name, line.display_name, line.body_part_type(0, part).display_name], element == line.body_part_type(0, part), element.display_name)


# Se la linea ha una riga (gruppo d'inizio, a livello, da obiettivo) con quel nome.
func _listed(line: MonsterData, planned: String) -> bool:
	var entries: Array[MoveEntry] = []
	entries.append_array(line.start_moves)
	entries.append_array(line.level_moves)
	entries.append_array(line.goal_moves)
	for entry: MoveEntry in entries:
		if entry.planned_name == planned:
			return true
	return false


# --- Le mosse -------------------------------------------------------------------

func _test_spore_burst() -> void:
	var move: TechniqueData = spore_burst
	_current = move.display_name
	var o: Vector2 = _origin(0)
	var layout: Array = _cone_layout(move, o)
	await _place(layout[0] + layout[1])
	await _launch(move, o, o, o + AIM * move.attack_range)
	_check_hits(layout[0].size(), move.damage, move.type)
	_check_state(layout[0].size(), move)


func _test_puffball() -> void:
	var move: TechniqueData = puffball
	_current = move.display_name
	var o: Vector2 = _origin(1)
	var a: Vector2 = o + AIM * move.attack_range * 0.6
	var spots: PackedVector2Array = CombatSystem.trap_spots(move, o, a)
	_traps_placed.clear()
	_shown.clear()
	_sprung = 0
	_trap_count = 0
	await _place([])
	var before: int = _active()
	await _launch(move, o, a, a)
	# Tre funghi, in cerchio attorno al punto mirato, nessun colpo al lancio.
	_check("tre funghi a terra", _traps_placed.size() == move.trap_count and _trap_count == move.trap_count, "%d posati, %d a terra" % [_traps_placed.size(), _trap_count])
	var placed_ok: bool = _traps_placed.size() == spots.size()
	for k: int in mini(_traps_placed.size(), spots.size()):
		var center: Vector2 = _traps_placed[k][0]
		placed_ok = placed_ok and center.distance_to(spots[k]) < SIZE_TOLERANCE and absf(center.distance_to(a) - move.trap_spread) < SIZE_TOLERANCE and absf(float(_traps_placed[k][1]) - move.radius) < SIZE_TOLERANCE
	_check("i funghi a %.1f dal punto mirato, il primo dalla parte opposta al mostro" % move.trap_spread, placed_ok and spots[0].distance_to(o) > a.distance_to(o), str(_traps_placed))
	_check("al lancio nessuno scoppio", _shown.is_empty(), "%d" % _shown.size())
	_check("effetto: i funghi si vedono", _active() >= before + move.trap_count, "%d effetti in più" % (_active() - before))
	# Chi calpesta il primo fungo lo fa scoppiare: la nube prende anche chi è
	# vicino, non chi è lontano; nessuno resta preso.
	var away: Vector2 = (spots[0] - a).normalized()
	var r: float = _enemy_radius()
	var stepper: Vector2 = spots[0]
	var nearby: Vector2 = spots[0] + away * move.burst_radius * 0.6
	var outside: Vector2 = spots[0] + away * (move.burst_radius + r + OUTSIDE_MARGIN)
	var safe: bool = true
	for k: int in range(1, spots.size()):
		for p: Vector2 in [nearby, outside]:
			safe = safe and p.distance_to(spots[k]) > move.radius + r
	_check("(posti di prova lontani dagli altri funghi)", safe, "")
	before = _active()
	await _place([stepper, nearby, outside])
	var waited: int = 0
	while _sprung == 0 and waited < BURST_WAIT_FRAMES:
		await _frames(1)
		waited += 1
	await _frames(SETTLE_FRAMES)
	_check("un fungo calpestato scoppia, gli altri restano", _sprung == 1 and _trap_count == move.trap_count - 1, "%d scoppiati, %d a terra" % [_sprung, _trap_count])
	_check_hits(2, move.damage, move.type)
	var burst_ok: bool = _shown.size() == 1 and (_shown[0][1] as Vector2).distance_to(spots[0]) < SIZE_TOLERANCE and absf(float(_shown[0][2]) - move.burst_radius) < SIZE_TOLERANCE and _shown[0][3] == move.vfx
	_check("la nube: cerchio di %.1f attorno al fungo, variante %d" % [move.burst_radius, move.vfx], burst_ok, str(_shown))
	_check("effetto: la nube si vede (e il fungo sparisce)", _active() > before - 1, "%d prima, %d dopo" % [before, _active()])
	var grabbed: int = 0
	for k: int in 2:
		if _horde._stun_left[_enemies[k]] > 0.0 or _horde._status[_enemies[k]] & Horde.STATUS_STUN != 0:
			grabbed += 1
	_check("la nube non afferra né stordisce nessuno", grabbed == 0, "%d" % grabbed)
	_check_state(2, move)
	# Il massimo: due lanci lontano, in tutto non più di max_active funghi.
	await _launch(move, FAR_TRAPS, FAR_TRAPS + AIM, FAR_TRAPS + AIM)
	await _launch(move, FAR_TRAPS, FAR_TRAPS + AIM * 4.0, FAR_TRAPS + AIM * 4.0)
	_check("al massimo %d funghi a terra" % move.max_active, _trap_count == move.max_active, "%d" % _trap_count)


func _test_slipstream() -> void:
	var move: TechniqueData = slipstream
	_current = move.display_name
	var o: Vector2 = _origin(2)
	var layout: Array = _line_layout(move, o)
	await _place(layout[0] + layout[1])
	await _launch(move, o, o, o + AIM * move.attack_range)
	_check_hits(layout[0].size(), move.damage, move.type)
	_check_state(layout[0].size(), move)


func _test_wind_shear() -> void:
	var move: TechniqueData = wind_shear
	_current = move.display_name
	var o: Vector2 = _origin(3)
	var layout: Array = _line_layout(move, o)
	await _place(layout[0] + layout[1])
	await _launch(move, o, o, o + AIM * move.attack_range)
	_check_hits(layout[0].size(), move.damage, move.type)
	_check_state(layout[0].size(), move)


func _test_static_pulse() -> void:
	var move: TechniqueData = static_pulse
	_current = move.display_name
	var o: Vector2 = _origin(4)
	var r: float = _enemy_radius()
	var inside: Array = [o + AIM * move.radius * 0.5, o + AIM.rotated(2.0) * move.radius * 0.9, o + AIM.rotated(-2.2) * (move.radius + r * 0.5)]
	var outside: Array = [o + AIM * (move.radius + r + OUTSIDE_MARGIN), o + AIM.rotated(PI) * (move.radius + r + OUTSIDE_MARGIN)]
	await _place(inside + outside)
	# Senza mira: parte dal mostro (come fa la Squadra).
	await _launch(move, o, o, o)
	_check_hits(inside.size(), move.damage, move.type)
	_check_state(inside.size(), move)


# La frustata: più danno con la punta. Due volte: in mano al furetto (coda
# di Fuoco) e al lemure (coda di Fulmine).
func _test_whiplash() -> void:
	for line: MonsterData in [furetto, lemure]:
		var move: TechniqueData = _held_by(whiplash, line)
		_current = "%s (%s)" % [move.display_name, line.display_name]
		var o: Vector2 = _origin(5) + (Vector2(0.0, 4.0) if line == lemure else Vector2.ZERO)
		var r: float = _enemy_radius()
		var length: float = move.attack_range
		var tip_from: float = length * (1.0 - move.tip_fraction)
		var base: Vector2 = o + AIM * tip_from * 0.5
		var tip: Vector2 = o + AIM * (tip_from + length) * 0.5
		var side: Vector2 = o + AIM * length * 0.5 + AIM.orthogonal() * (move.width * 0.5 + r + OUTSIDE_MARGIN)
		var beyond: Vector2 = o + AIM * (length + r + OUTSIDE_MARGIN)
		await _place([base, tip, side, beyond])
		await _launch(move, o, o, o + AIM * length)
		var lost: PackedFloat32Array = _lost()
		# Con la coda di Fuoco brucia (lo stato del Fuoco, dal passo M19): nei
		# frame fra il colpo e la misura la bruciatura toglie ancora un poco.
		var burning: float = move.type.state_amount * BURN_DRIFT_SECONDS if move.element_state() == TypeData.ElementState.BURN else 0.0
		_check("col corpo della frusta: danno %.1f" % move.damage, lost[0] - move.damage > -DAMAGE_TOLERANCE and lost[0] - move.damage < burning + DAMAGE_TOLERANCE, "%.2f" % lost[0])
		_check("con la punta (ultimo %d%%): danno x%.1f" % [roundi(move.tip_fraction * 100.0), move.tip_damage_multiplier], lost[1] - move.damage * move.tip_damage_multiplier > -DAMAGE_TOLERANCE and lost[1] - move.damage * move.tip_damage_multiplier < burning + DAMAGE_TOLERANCE, "%.2f" % lost[1])
		_check("fuori dalla linea nessun danno", lost[2] == 0.0 and lost[3] == 0.0, "%.2f, %.2f" % [lost[2], lost[3]])
		_check_marks(2, move.type)
		_check_state(2, move)


func _test_tangle() -> void:
	var move: TechniqueData = _held_by(tangle, lumaca)
	_current = "%s (%s)" % [move.display_name, lumaca.display_name]
	var o: Vector2 = _origin(6)
	var layout: Array = _cone_layout(move, o)
	await _place(layout[0] + layout[1])
	await _launch(move, o, o, o + AIM * move.attack_range)
	_check_hits(layout[0].size(), 0.0, null)
	_check("né danno né segno", move.damage == 0.0 and not move.leaves_mark and layout[0].size() > 0 and _horde._mark[_enemies[0]] == 0, "")
	var stunned: int = 0
	var free: int = 0
	for k: int in _enemies.size():
		var i: int = _enemies[k]
		var held: bool = _horde._status[i] & Horde.STATUS_STUN != 0 and _horde._stun_left[i] > move.stun_seconds * 0.5 and _horde._stun_left[i] <= move.stun_seconds
		if k < layout[0].size():
			stunned += 1 if held else 0
		elif _horde._status[i] & Horde.STATUS_STUN == 0:
			free += 1
	_check("stordisce tutti quelli nel cono per %.1f s" % move.stun_seconds, stunned == layout[0].size(), "%d su %d" % [stunned, layout[0].size()])
	var only_stun: int = 0
	for k: int in layout[0].size():
		if _horde._status[_enemies[k]] == Horde.STATUS_STUN:
			only_stun += 1
	_check("mossa di controllo: niente stato dell'elemento, solo lo stordito", not move.leaves_element_state and only_stun == layout[0].size(), "%d su %d" % [only_stun, layout[0].size()])
	_check("fuori dal cono nessuno stordito", free == layout[1].size(), "%d su %d" % [free, layout[1].size()])


# --- Aiuti ----------------------------------------------------------------------

# Il posto del mostro della mossa k.
func _origin(k: int) -> Vector2:
	return STAGE_ORIGIN + STAGE_STEP * k


# La copia in campo di una mossa in mano a un mostro allo stadio 1: per le
# mosse del corpo l'elemento della sua parte, come fa la Squadra.
func _held_by(move: TechniqueData, line: MonsterData) -> TechniqueData:
	var copy: TechniqueData = move.duplicate() as TechniqueData
	copy.origin = move
	copy.type = move.element_in(line, 0)
	return copy


# Nemici dentro e fuori un cono dei dati: [dentro, fuori].
func _cone_layout(move: TechniqueData, o: Vector2) -> Array:
	var r: float = _enemy_radius()
	var half: float = deg_to_rad(move.angle_degrees) * 0.5
	var length: float = move.attack_range
	var inside: Array = [o + AIM * length * 0.5, o + AIM.rotated(half * 0.7) * length * 0.8, o + AIM.rotated(-half * 0.7) * length * 0.6]
	var wide: float = half + deg_to_rad(30.0)
	var outside: Array = [o + AIM * (length + r + OUTSIDE_MARGIN), o + AIM.rotated(wide) * length * 0.6, o + AIM.rotated(-wide) * length * 0.6]
	return [inside, outside]


# Nemici dentro e fuori una linea dei dati: [dentro, fuori]. Dentro: in fila
# per tutta la lunghezza (la linea trapassa tutti).
func _line_layout(move: TechniqueData, o: Vector2) -> Array:
	var r: float = _enemy_radius()
	var length: float = move.attack_range
	var across: Vector2 = AIM.orthogonal()
	var inside: Array = [o + AIM * length * 0.15, o + AIM * length * 0.5 + across * move.width * 0.3, o + AIM * length * 0.9 - across * move.width * 0.3]
	var outside: Array = [o + AIM * length * 0.5 + across * (move.width * 0.5 + r + OUTSIDE_MARGIN), o + AIM * (length + r + OUTSIDE_MARGIN), o - AIM * (r + OUTSIDE_MARGIN)]
	return [inside, outside]


func _enemy_radius() -> float:
	return _horde.enemy_types[0].radius


# Porta via i nemici della mossa di prima e mette quelli nuovi nei punti
# dati, fermi e con tanta vita.
func _place(points: Array) -> void:
	for i: int in _enemies:
		_horde._pos[i] = PARKING + Vector2(1.5 * (_parked % 60), 1.5 * (_parked / 60))
		_parked += 1
	_enemies = PackedInt32Array()
	for p: Vector2 in points:
		_horde.spawn(1, 0)
		var i: int = _horde._count - 1
		_horde._pos[i] = p
		_horde._knock[i] = Vector2.ZERO
		_horde._pin_left[i] = INF
		_horde._hp[i] = ENEMY_HP
		_enemies.append(i)
	_hp_before = PackedFloat32Array()
	for i: int in _enemies:
		_hp_before.append(_horde._hp[i])
	await _frames(SETTLE_FRAMES)


# Lancia la mossa come la Squadra: al combattimento e agli effetti. Controlla
# che a schermo parta qualcosa (le trappole si vedono quando il combattimento
# le posa).
func _launch(move: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	var before: int = _active()
	_combat.on_technique_launched(0, move, origin, a, b)
	_fx.on_technique_launched(0, move, origin, a, b)
	if _pose == 0 and move.effect != TechniqueData.Effect.TRAP:
		_check("effetto a schermo al lancio", _active() > before, "%d effetti prima e dopo" % before)
	await _frames(SETTLE_FRAMES)


# Quanta vita ha perso ognuno dei nemici della mossa.
func _lost() -> PackedFloat32Array:
	var lost: PackedFloat32Array = PackedFloat32Array()
	for k: int in _enemies.size():
		lost.append(_hp_before[k] - _horde._hp[_enemies[k]])
	return lost


# I primi inside nemici presi col danno giusto, gli altri niente, e il segno
# dell'elemento su chi è preso.
func _check_hits(inside: int, damage: float, element: TypeData) -> void:
	var lost: PackedFloat32Array = _lost()
	var right: int = 0
	var spared: int = 0
	for k: int in lost.size():
		if k < inside and absf(lost[k] - damage) < DAMAGE_TOLERANCE:
			right += 1
		elif k >= inside and lost[k] == 0.0:
			spared += 1
	_check("misure: presi i %d dentro l'area, danno %.1f a testa" % [inside, damage], right == inside, str(lost))
	_check("misure: nessun danno ai %d appena fuori" % (lost.size() - inside), spared == lost.size() - inside, str(lost))
	if element != null:
		_check_marks(inside, element)


# Il segno dell'elemento sui primi count nemici.
func _check_marks(count: int, element: TypeData) -> void:
	var mark: int = _horde._type_index.get(element, -1)
	var marked: int = 0
	for k: int in count:
		if _horde._mark[_enemies[k]] == mark:
			marked += 1
	_check("elemento: il segno è di %s" % element.display_name, marked == count, "%d su %d" % [marked, count])


# Lo stato dell'elemento della mossa (e nient'altro) sui primi count nemici,
# coi numeri dell'elemento (le mosse di questa prova non ne hanno di suoi),
# entro un frame lungo dal colpo.
func _check_state(count: int, move: TechniqueData) -> void:
	var state: TypeData.ElementState = move.element_state()
	var bit: int = Horde._state_bit(state)
	var seconds: float = move.type.state_seconds
	var right: int = 0
	if state == TypeData.ElementState.NONE:
		for k: int in count:
			right += 1 if _horde._status[_enemies[k]] == 0 else 0
		_check("stato: nessuno, lascia il segno e basta", right == count, "%d su %d" % [right, count])
		return
	var detail: PackedStringArray = PackedStringArray()
	for k: int in count:
		var i: int = _enemies[k]
		var left: float = _state_left(i, state)
		var ok: bool = bit != 0 and _horde._status[i] == bit and left <= seconds + 0.0001 and left >= seconds - 1.0
		if state == TypeData.ElementState.WEAKENED:
			ok = ok and is_equal_approx(_horde._weaken_factor[i], 1.0 - (move.weaken_fraction if move.weaken_fraction > 0.0 else move.type.state_amount))
		if ok:
			right += 1
		else:
			detail.append("stati %d, %.2f s" % [_horde._status[i], left])
	_check("stato: %s per %.1f s (quello di %s)" % [TechniqueInfo.STATE_WORDS.get(state, "?"), seconds, move.type.display_name], right == count, "%d su %d %s" % [right, count, ", ".join(detail)])


# Quanti secondi restano dello stato state sul nemico i.
func _state_left(i: int, state: TypeData.ElementState) -> float:
	match state:
		TypeData.ElementState.BURN:
			return _horde._burn_left[i]
		TypeData.ElementState.SLOW:
			return _horde._slow_left[i]
		TypeData.ElementState.UNBALANCED:
			return _horde._unbalance_left[i]
		TypeData.ElementState.WEAKENED:
			return _horde._weaken_left[i]
		TypeData.ElementState.CONFUSED:
			return _horde._confuse_left[i]
		TypeData.ElementState.CHARGED:
			return _horde._charge_left[i]
		TypeData.ElementState.ARMOR_BROKEN:
			return _horde._armor_left[i]
		TypeData.ElementState.CORRUPTED:
			return _horde._corrupt_left[i]
	return 0.0


func _active() -> int:
	return _fx.active_count() + _vol.active_count()


func _check(what: String, ok: bool, detail: String) -> void:
	_checks += 1
	var line: String = "%s: %s" % [_current, what]
	print("  [%s] %s%s" % ["ok" if ok else "NO", line, "" if ok or detail == "" else " (%s)" % detail])
	if not ok:
		_failures.append(line + ("" if detail == "" else " (%s)" % detail))


func _report() -> void:
	var text: String
	if _failures.is_empty():
		text = "Mosse d'inizio (b): tutto come previsto (%d controlli)." % _checks
	else:
		text = "Mosse d'inizio (b): %d controlli su %d non vanno:\n%s" % [_failures.size(), _checks, "\n".join(_failures)]
	print(text)
	_label.text = text


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


# --- Posa -----------------------------------------------------------------------

# La mossa k lanciata di continuo sui suoi nemici, con la camera sopra.
func _play_pose(k: int) -> void:
	await _frames(2)
	var moves: Array[TechniqueData] = [spore_burst, puffball, slipstream, wind_shear, static_pulse, _held_by(whiplash, furetto), _held_by(tangle, lumaca)]
	var move: TechniqueData = moves[k]
	var o: Vector2 = _origin(k)
	_label.text = "Posa %d: %s" % [k + 1, MOVE_NAMES[k]]
	var reach: float = move.radius if move.shape == TechniqueData.Shape.NO_AIM else move.attack_range * 0.5
	_camera.follow_target(Vector3(o.x + (0.0 if move.shape == TechniqueData.Shape.NO_AIM else reach), 0.0, o.y))
	while true:
		var points: Array = []
		var a: Vector2 = o
		var b: Vector2 = o + AIM * move.attack_range
		match move.shape:
			TechniqueData.Shape.CONE:
				var cone: Array = _cone_layout(move, o)
				points = cone[0] + cone[1]
			TechniqueData.Shape.LINE:
				var line: Array = _line_layout(move, o)
				points = line[0] + line[1]
			TechniqueData.Shape.NO_AIM:
				b = o
				points = [o + AIM * move.radius * 0.6, o + AIM.rotated(2.0) * move.radius * 0.8, o + AIM.rotated(-2.0) * (move.radius + 1.2)]
			TechniqueData.Shape.CIRCLE:
				a = o + AIM * move.attack_range * 0.6
				b = a
		await _place(points)
		await _launch(move, o, a, b)
		if move.effect == TechniqueData.Effect.TRAP:
			# Qualcuno calpesta il primo fungo dopo un attimo.
			await get_tree().create_timer(POSE_EVERY * 0.5).timeout
			var spots: PackedVector2Array = CombatSystem.trap_spots(move, o, a)
			await _place([spots[0], spots[0] + (spots[0] - a).normalized() * move.burst_radius * 0.6])
		await get_tree().create_timer(POSE_EVERY).timeout
