extends CanvasLayer
## Scena di prova del passo M20 delle mosse: Fuoco e morso
## (scenes/tests/test_moves_fire_bite.tscn). Le 5 mosse nuove di Fuoco (Hot
## Breath, Fan the Flames, Lava Flow coi dati; Powder Keg, Wildfire con un po'
## di codice) e le alterazioni di Forma, Finale e Scia accese in questo passo
## per le mosse di Fuoco e del morso (e Whiplash, nella lista del furetto).
## Niente squadra: la prova fa da squadra (il mostro che lancia è il furetto,
## al posto 0, fermo accanto al domatore o spostato a mano). Niente al caso:
## nemici messi a mano, fermi, gli altri tolti.
##
## 1. I dati: genere, gesto del Fuoco, stato (la bruciatura), la riga della
##    lista del furetto collegata al file, la descrizione, le 3 alterazioni
##    di ognuna nel gioco.
## 2. Le mosse nuove: ognuna fa quello che dice (misure, danno dentro e
##    niente fuori, bruciatura, Fan the Flames che la fa crescere di due
##    passi, Powder Keg che scoppia dopo la miccia, Wildfire che si allarga,
##    Lava Flow che resta a terra), con gli effetti a schermo della libreria.
## 3. Ogni alterazione di Forma, Finale e Scia (e gli Scambi che chiedono
##    codice: il soffio di Hot Breath), presa sulla copia della mossa come fa
##    la squadra (MoveAlterationData.apply_to): cambia quello che dice e niente
##    altro (stesso danno per colpo, stessa bruciatura).
## Chomp (Forma e Finale del colpo singolo forte, la sua Forma) si prova nella
## squadra, in test_alterations (parte 8).
## Alla fine: "Fuoco e morso: tutto come previsto (N controlli)." Con
## -- --quit-at-end si chiude da sola; -- --pose=N (1-12) lancia di continuo
## una mossa (vedi POSES) per guardarla.

const HOT_BREATH: TechniqueData = preload("res://data/moves/fire/hot_breath.tres")
const FAN_THE_FLAMES: TechniqueData = preload("res://data/moves/fire/fan_the_flames.tres")
const LAVA_FLOW: TechniqueData = preload("res://data/moves/fire/lava_flow.tres")
const POWDER_KEG: TechniqueData = preload("res://data/moves/fire/powder_keg.tres")
const WILDFIRE: TechniqueData = preload("res://data/moves/fire/wildfire.tres")
const FLARE: TechniqueData = preload("res://data/moves/fire/flare.tres")
const FLAME_LANCE: TechniqueData = preload("res://data/moves/fire/flame_lance.tres")
const BLAZE_TRAIL: TechniqueData = preload("res://data/moves/fire/blaze_trail.tres")
const WHIPLASH: TechniqueData = preload("res://data/moves/body/whiplash.tres")
const FURETTO: MonsterData = preload("res://data/monsters/furetto_mascherato.tres")
const ALTERATIONS: MoveAlterationsConfig = preload("res://data/config/move_alterations.tres")
## Le mosse nuove, il loro gesto e la riga della lista del furetto: [mossa,
## gesto, livello (0 = da obiettivo), obiettivo].
const NEW_MOVES: Array = [
	[HOT_BREATH, TechniqueData.Gesture.CONE, 3, MoveEntry.Goal.NONE],
	[FAN_THE_FLAMES, TechniqueData.Gesture.CONE, 0, MoveEntry.Goal.BURN_GROWN],
	[LAVA_FLOW, TechniqueData.Gesture.LONG_LINE, 9, MoveEntry.Goal.NONE],
	[POWDER_KEG, TechniqueData.Gesture.POINT_STRIKE, 0, MoveEntry.Goal.ARDOR_MAXED],
	[WILDFIRE, TechniqueData.Gesture.LINGERING_AREA, 0, MoveEntry.Goal.KILLS_WHILE_BURNING],
]
## Le pose: [mossa, alterazioni prese].
const POSES: Array = [
	[HOT_BREATH, []],
	[FAN_THE_FLAMES, []],
	[LAVA_FLOW, []],
	[POWDER_KEG, []],
	[WILDFIRE, []],
	[FLARE, [&"point_strike_shape"]],
	[FLAME_LANCE, [&"long_line_shape", &"flame_lance_finale"]],
	[LAVA_FLOW, [&"long_line_shape", &"lava_flow_shape"]],
	[HOT_BREATH, [&"cone_shape", &"hot_breath_trade"]],
	[WILDFIRE, [&"lingering_shape", &"wildfire_finale"]],
	[BLAZE_TRAIL, [&"blaze_trail_finale"]],
	[POWDER_KEG, [&"point_strike_shape", &"powder_keg_finale"]],
]
## Il mostro che lancia sta qui rispetto al domatore e mira verso destra.
const CASTER_OFFSET: Vector2 = Vector2(-3.0, 3.0)
const AIM: Vector2 = Vector2.RIGHT
## Il centro mirato dei colpi su un cerchio, rispetto al mostro.
const CIRCLE_AT: Vector2 = Vector2(7.0, 0.0)
const ENEMY_HP: float = 1000.0
const DAMAGE_TOLERANCE: float = 0.001
const SIZE_TOLERANCE: float = 0.001
const FIND_TOLERANCE: float = 0.05
## Quanto può pesare la bruciatura (che scorre col tempo) su un colpo
## guardato un attimo dopo (Powder Keg, il fuoco del Finale).
const BURN_SLACK: float = 3.0
## Secondi di gioco da aspettare.
const WAIT_SHORT: float = 0.15
const WAIT_TICKS: float = 1.0
const POSE_EVERY: float = 2.5
const CLEAR_RADIUS: float = 200.0
## Quanto si aspetta al massimo che finiscano le aree delle prove di prima.
const CLEAR_WAIT: float = 8.0
const KILL_DAMAGE: float = 1.0e9

@export var horde: Horde
@export var combat: CombatSystem
@export var attack_effects: AttackEffects
@export var volume_effects: VolumeEffects
@export var tamer: Tamer

var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _quit_at_end: bool = false
var _pose: int = 0
var _label: Label
var _marker: MeshInstance3D
var _game_time: float = 0.0
## Dov'è il mostro che lancia, rispetto al posto solito (le prove che lo spostano).
var _caster_shift: Vector2 = Vector2.ZERO

var _capturing: bool = false
var _areas: Array = []  # [forma, a, b, misura, colpo]
var _grounds: Array = []  # [forma, a, b, misura, secondi]
var _shown: Array = []  # [forma, a, b, misura, variante]
var _volumes: Array[VfxVolume] = []


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = clampi(arg.trim_prefix("--pose=").to_int(), 0, POSES.size())
	combat.area_damage_requested.connect(_on_area)
	combat.ground_area_started.connect(_on_ground)
	combat.hit_area_shown.connect(_on_shown)
	attack_effects.volume_requested.connect(_on_volume)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.offset_right = -16.0
	_label.offset_top = 16.0
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	_make_marker()
	if _pose > 0:
		_run_pose(_pose - 1)
	else:
		_run()


func _process(delta: float) -> void:
	_game_time += delta
	var at: Vector2 = _caster()
	if _marker != null:
		_marker.global_position = Vector3(at.x, 0.3, at.y)
	# Il combattimento sa dov'è il mostro (le aree che lo seguono, i soffi).
	combat.on_monster_positions_changed(PackedVector2Array([at]))


# --- Le prove -------------------------------------------------------------------

func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	# Il mostro al posto 0 è il furetto (l'elemento delle mosse del corpo).
	var live: TechniqueData = _live(FLARE)
	combat.on_techniques_ready([live] as Array[TechniqueData], [FURETTO] as Array[MonsterData], PackedInt32Array([0]))
	_check_data()
	_label.text = "Mosse nuove"
	await _test_hot_breath()
	await _test_fan_the_flames()
	await _test_lava_flow()
	await _test_powder_keg()
	await _test_wildfire()
	_label.text = "Alterazioni"
	await _test_triangle()
	await _test_keg_triangle_and_finale()
	await _test_fan_lines()
	await _test_lance_finale()
	await _test_lava_grows()
	await _test_cone_ring()
	await _test_breath()
	await _test_fan_trade()
	await _test_wildfire_follows()
	await _test_embers()
	await _test_trail_flash()
	await _test_tip_pull()
	_finish()


# 1. I dati delle mosse nuove.
func _check_data() -> void:
	for row: Array in NEW_MOVES:
		var move: TechniqueData = row[0]
		var tag: String = move.display_name
		_check(tag, "catalogo del Fuoco, gesto giusto e del Fuoco", move.move_kind == TechniqueData.MoveKind.ELEMENT and move.gesture == row[1] and move.type.gestures.has(move.gesture) and move.resource_path.get_base_dir().ends_with("/fire"), "genere %d, gesto %d" % [move.move_kind, move.gesture])
		_check(tag, "lascia la bruciatura (lo stato del Fuoco)", move.element_state() == TypeData.ElementState.BURN, "")
		var entry: MoveEntry = _furetto_row(move.display_name)
		var where_ok: bool = entry != null and entry.move == move
		if entry != null and int(row[2]) > 0:
			where_ok = where_ok and entry.level == row[2]
		elif entry != null:
			where_ok = where_ok and entry.goal == row[3]
		_check(tag, "la riga della lista del furetto è collegata al file (%s)" % ("livello %d" % row[2] if int(row[2]) > 0 else "obiettivo %s" % MoveEntry.Goal.keys()[row[3]]), where_ok, "")
		_check(tag, "la descrizione si scrive: \"%s\"" % TechniqueInfo.describe(move), TechniqueInfo.describe(move) != "", "")
		var options: Array[MoveAlterationData] = _rules().alteration_options_for(move, {})
		var names: PackedStringArray = PackedStringArray()
		for alteration: MoveAlterationData in options:
			names.append(String(alteration.id))
		_check(tag, "le sue 3 alterazioni sono nel gioco (%s)" % ", ".join(names), options.size() == 3, "")


# Le regole dei potenziamenti, come le legge la squadra.
func _rules() -> MoveUpgradesConfig:
	return load("res://data/config/move_upgrades.tres") as MoveUpgradesConfig


# Hot Breath: un cono corto davanti, danno e bruciatura.
func _test_hot_breath() -> void:
	var live: TechniqueData = _live(HOT_BREATH)
	await _area_move(live, "Hot Breath")


# Fan the Flames: poco danno, la bruciatura di chi brucia già cresce di due
# passi; chi non brucia prende la bruciatura.
func _test_fan_the_flames() -> void:
	var tag: String = "Fan the Flames"
	var live: TechniqueData = _live(FAN_THE_FLAMES)
	await _clear_field()
	var origin: Vector2 = _caster()
	var burning: Vector2 = Vector2(live.attack_range * 0.5, 0.0)
	var fresh: Vector2 = Vector2(live.attack_range * 0.7, 0.6)
	var out: Vector2 = Vector2(live.attack_range + 1.5, 0.0)
	var b_i: int = _place(origin + burning, ENEMY_HP)
	_place(origin + fresh, ENEMY_HP)
	_place(origin + out, ENEMY_HP)
	horde._apply_burn(b_i, 3.0, 3.0, false)
	await get_tree().process_frame
	_begin_capture()
	var hp_before: float = horde._hp[b_i]
	_launch(live, origin)
	var b_after: int = _find(origin + burning)
	var f_after: int = _find(origin + fresh)
	_check(tag, "chi brucia già: la bruciatura cresce di due passi (%d)" % horde._burn_steps[b_after], horde._burn_steps[b_after] == 2, "")
	_check(tag, "chi non bruciava ora brucia (passo 0)", f_after != -1 and horde._status[f_after] & Horde.STATUS_BURN != 0 and horde._burn_steps[f_after] == 0, "")
	_check(tag, "quasi niente danno: %s a chi è dentro, niente fuori" % _num(live.damage), absf(hp_before - horde._hp[b_after] - live.damage) <= DAMAGE_TOLERANCE and absf(ENEMY_HP - horde._hp[f_after] - live.damage) <= DAMAGE_TOLERANCE and is_equal_approx(_hp_at(origin + out), ENEMY_HP), "")
	await _wait(WAIT_SHORT)
	_capturing = false
	_check_volumes(tag, [attack_effects.config.waves_volume])


# Lava Flow: una linea che colpisce e resta a terra in fiamme.
func _test_lava_flow() -> void:
	var tag: String = "Lava Flow"
	var live: TechniqueData = _live(LAVA_FLOW)
	await _area_move(live, tag)
	_check(tag, "resta a terra in fiamme %s s, lunga %s" % [_num(live.duration), _num(live.attack_range)], _grounds.size() == 1 and _grounds[0][0] == TechniqueData.Shape.LINE and is_equal_approx(_grounds[0][4], live.duration) and absf((_grounds[0][1] as Vector2).distance_to(_grounds[0][2]) - live.attack_range) <= SIZE_TOLERANCE, str(_grounds))
	_check_volumes(tag, [attack_effects.config.beam_volume, attack_effects.config.flames_volume])


# Powder Keg: niente al lancio (si vede la miccia), lo scoppio dopo fuse_seconds.
func _test_powder_keg() -> void:
	var tag: String = "Powder Keg"
	var live: TechniqueData = _live(POWDER_KEG)
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	_place(center + Vector2(live.radius * 0.6, 0.0), ENEMY_HP)
	_place(center + Vector2(0.0, live.radius + 1.0), ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_check(tag, "al lancio la miccia accesa (fiamme) e nessun colpo", _volumes.has(attack_effects.config.flames_volume) and _technique_areas(live).is_empty(), _volume_names())
	await _wait(live.fuse_seconds * 0.6)
	_check(tag, "prima della miccia nessuno è toccato", _technique_areas(live).is_empty() and is_equal_approx(_hp_at(center + Vector2(live.radius * 0.6, 0.0)), ENEMY_HP), "")
	await _wait(live.fuse_seconds * 0.6)
	_capturing = false
	var hits: Array = _technique_areas(live)
	var ok: bool = hits.size() == 1 and hits[0][0] == TechniqueData.Shape.CIRCLE and (hits[0][1] as Vector2).distance_to(center) <= SIZE_TOLERANCE and absf(hits[0][3] - live.radius) <= SIZE_TOLERANCE and is_equal_approx((hits[0][4] as AttackInfo).damage, live.damage)
	_check(tag, "dopo %s s lo scoppio: cerchio di raggio %s nel punto mirato, %s di danno" % [_num(live.fuse_seconds), _num(live.radius), _num(live.damage)], ok, str(hits.size()))
	var lost: float = ENEMY_HP - _hp_at(center + Vector2(live.radius * 0.6, 0.0))
	_check(tag, "chi è dentro perde il danno (%s) e brucia; chi è fuori niente" % _num(lost), lost >= live.damage - DAMAGE_TOLERANCE and lost <= live.damage + BURN_SLACK and horde._status[_find(center + Vector2(live.radius * 0.6, 0.0))] & Horde.STATUS_BURN != 0 and is_equal_approx(_hp_at(center + Vector2(0.0, live.radius + 1.0)), ENEMY_HP), "")
	_check_volumes(tag, [attack_effects.config.flames_volume, attack_effects.config.blast_volume])


# Wildfire: un cerchio che resta e si allarga piano mentre brucia.
func _test_wildfire() -> void:
	var tag: String = "Wildfire"
	var live: TechniqueData = _live(WILDFIRE)
	await _clear_field()
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var near: Vector2 = center + Vector2(live.radius * 0.5, 0.0)
	var later: Vector2 = center + Vector2(0.0, live.radius * 1.5)
	var never: Vector2 = center + Vector2(0.0, -live.radius * (1.0 + live.area_growth) - 1.5)
	_place(near, ENEMY_HP)
	_place(later, ENEMY_HP)
	_place(never, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	_check(tag, "il colpo di lancio prende chi è dentro (%s di danno)" % _num(live.damage), absf(ENEMY_HP - _hp_at(near) - live.damage) <= DAMAGE_TOLERANCE, "")
	await _wait(WAIT_TICKS * 0.5)
	_check(tag, "chi è appena fuori dal cerchio di partenza (a %s) per ora no" % _num(live.radius * 1.5), is_equal_approx(_hp_at(later), ENEMY_HP), "vita %s" % _num(_hp_at(later)))
	await _wait(live.duration - WAIT_TICKS * 0.5 + 0.2)
	_capturing = false
	_check(tag, "allargandosi lo prende (vita %s)" % _num(_hp_at(later)), _hp_at(later) < ENEMY_HP, "")
	_check(tag, "chi è fuori anche dal cerchio finale (%s) mai" % _num(live.radius * (1.0 + live.area_growth)), is_equal_approx(_hp_at(never), ENEMY_HP), "")
	var sizes: PackedFloat32Array = PackedFloat32Array()
	for ground: Array in _grounds:
		sizes.append(ground[3])
	_check(tag, "a terra si vede crescere (cerchi di raggio %s)" % str(sizes), sizes.size() >= 3 and absf(sizes[0] - live.radius) <= SIZE_TOLERANCE and sizes[sizes.size() - 1] > live.radius * 1.5, "")
	var last: Array = _technique_areas(live)
	var biggest: float = 0.0
	for area: Array in last:
		biggest = maxf(biggest, area[3])
	_check(tag, "gli scatti colpiscono il cerchio che cresce fino a %s (raggio massimo %s)" % [_num(live.radius * (1.0 + live.area_growth)), _num(biggest)], biggest > live.radius * (1.0 + live.area_growth) * 0.95 and biggest <= live.radius * (1.0 + live.area_growth) + SIZE_TOLERANCE, "")
	_check_volumes(tag, [attack_effects.config.blast_volume, attack_effects.config.flames_volume])


# --- 3. Le alterazioni ------------------------------------------------------

# Flare con la Forma del colpo su un punto: tre colpi più piccoli a
# triangolo. Senza: un nemico fra due punte (a 60 gradi, 0,9 raggi) è preso;
# con: le tre punte sì, lui no. Stesso danno per colpo, stessa bruciatura.
func _test_triangle() -> void:
	var tag: String = "Flare, tre colpi a triangolo"
	var plain: TechniqueData = _live(FLARE)
	var split: TechniqueData = _live(FLARE, [&"point_strike_shape"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var between: Vector2 = center + AIM.rotated(PI / 3.0) * plain.radius * 0.9
	await _clear_field()
	_place(between, ENEMY_HP)
	await get_tree().process_frame
	_launch(plain, origin)
	_check(tag, "senza: il nemico fra due punte è preso", _hp_at(between) < ENEMY_HP, "")
	await _clear_field()
	var points: PackedVector2Array = split.strike_points(origin, center, split.radius)
	for point: Vector2 in points:
		_place(point, ENEMY_HP)
	_place(between, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(split, origin)
	_capturing = false
	var hits: Array = _technique_areas(split)
	var shapes_ok: bool = hits.size() == 3
	for k: int in hits.size():
		shapes_ok = shapes_ok and hits[k][0] == TechniqueData.Shape.CIRCLE and absf(hits[k][3] - plain.radius * 0.6) <= SIZE_TOLERANCE and (hits[k][1] as Vector2).distance_to(points[k]) <= SIZE_TOLERANCE and absf((hits[k][1] as Vector2).distance_to(center) - split.radius * split.split_spread) <= SIZE_TOLERANCE
	_check(tag, "tre cerchi di raggio %s (0,6 volte) attorno al punto mirato, il primo dalla parte opposta al mostro" % _num(plain.radius * 0.6), shapes_ok and points[0].x > center.x, str(hits.size()))
	var each: bool = true
	for point: Vector2 in points:
		var i: int = _find(point)
		each = each and i != -1 and absf(ENEMY_HP - horde._hp[i] - plain.damage) <= DAMAGE_TOLERANCE and horde._status[i] & Horde.STATUS_BURN != 0
	_check(tag, "ogni punta prende lo stesso danno di prima (%s) e brucia" % _num(plain.damage), each, "")
	_check(tag, "il nemico fra due punte no", is_equal_approx(_hp_at(between), ENEMY_HP), "vita %s" % _num(_hp_at(between)))
	_check(tag, "fanno reagire e crescere la bruciatura tutti e tre i colpi", hits.size() == 3 and hits.all(func(h: Array) -> bool: return (h[4] as AttackInfo).can_react and (h[4] as AttackInfo).burn_grows), "")


# Powder Keg con la Forma (tre scoppi a triangolo, dopo la miccia) e col suo
# Finale (fuoco a terra dove scoppia).
func _test_keg_triangle_and_finale() -> void:
	var tag: String = "Powder Keg"
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var split: TechniqueData = _live(POWDER_KEG, [&"point_strike_shape"])
	await _clear_field()
	_begin_capture()
	_launch(split, origin)
	_check(tag + ", tre a triangolo", "al lancio tre micce e nessun colpo", _volumes.count(attack_effects.config.flames_volume) == 3 and _technique_areas(split).is_empty(), _volume_names())
	await _wait(split.fuse_seconds + 0.2)
	_capturing = false
	var hits: Array = _technique_areas(split)
	_check(tag + ", tre a triangolo", "dopo la miccia tre scoppi di raggio %s, %s di danno ognuno" % [_num(split.radius), _num(split.damage)], hits.size() == 3 and hits.all(func(h: Array) -> bool: return absf(h[3] - split.radius) <= SIZE_TOLERANCE and is_equal_approx((h[4] as AttackInfo).damage, POWDER_KEG.damage)), "%d" % hits.size())
	# Il Finale: fuoco a terra dove scoppia.
	tag = "Powder Keg, fuoco dopo lo scoppio"
	var plain: TechniqueData = _live(POWDER_KEG)
	var fire: TechniqueData = _live(POWDER_KEG, [&"powder_keg_finale"])
	await _clear_field()
	var inside: Vector2 = center + Vector2(plain.radius * 0.3, 0.0)
	_place(inside, ENEMY_HP)
	_begin_capture()
	_launch(plain, origin)
	await _wait(plain.fuse_seconds + 0.2)
	_capturing = false
	_check(tag, "senza: niente a terra dopo lo scoppio", _grounds.is_empty(), str(_grounds.size()))
	await _clear_field()
	_place(inside, ENEMY_HP)
	_begin_capture()
	_launch(fire, origin)
	await _wait(fire.fuse_seconds + 0.1)
	var after_blast: float = _hp_at(inside)
	await _wait(WAIT_TICKS)
	_capturing = false
	var ground_ok: bool = _grounds.size() == 1 and (_grounds[0][1] as Vector2).distance_to(center) <= SIZE_TOLERANCE and absf(_grounds[0][3] - fire.radius * fire.finale_fire) <= SIZE_TOLERANCE and is_equal_approx(_grounds[0][4], fire.duration)
	_check(tag, "con: dopo lo scoppio un cerchio di fuoco di raggio %s per %s s" % [_num(fire.radius * fire.finale_fire), _num(fire.duration)], ground_ok, str(_grounds))
	var ticks: Array = _technique_areas(fire).filter(func(h: Array) -> bool: return is_equal_approx((h[4] as AttackInfo).damage, fire.damage_per_second * CombatSystem.BURN_TICK))
	_check(tag, "chi è dentro continua a bruciare (%d scatti da %s)" % [ticks.size(), _num(fire.damage_per_second * CombatSystem.BURN_TICK)], ticks.size() >= 3 and _hp_at(inside) < after_blast, "")
	var blasts: Array = _technique_areas(fire).filter(func(h: Array) -> bool: return is_equal_approx((h[4] as AttackInfo).damage, POWDER_KEG.damage))
	_check(tag, "lo scoppio è lo stesso di prima (uno, %s di danno, raggio %s)" % [_num(POWDER_KEG.damage), _num(POWDER_KEG.radius)], blasts.size() == 1 and absf(blasts[0][3] - POWDER_KEG.radius) <= SIZE_TOLERANCE, "")


# La Forma della linea lunga (tre linee a ventaglio, più corte) su Flame
# Lance e Lava Flow.
func _test_fan_lines() -> void:
	var tag: String = "Flame Lance, tre linee a ventaglio"
	var plain: TechniqueData = _live(FLAME_LANCE)
	var fan: TechniqueData = _live(FLAME_LANCE, [&"long_line_shape"])
	var origin: Vector2 = _caster()
	var short_length: float = plain.attack_range * 0.7
	var on_side: Vector2 = Vector2.from_angle(deg_to_rad(fan.fan_degrees) * 0.5) * short_length * 0.8
	var far_middle: Vector2 = AIM * plain.attack_range * 0.9
	await _clear_field()
	_place(origin + far_middle, ENEMY_HP)
	_place(origin + on_side, ENEMY_HP)
	await get_tree().process_frame
	_launch(plain, origin)
	_check(tag, "senza: prende il lontano in mezzo, non quello di lato", _hp_at(origin + far_middle) < ENEMY_HP and is_equal_approx(_hp_at(origin + on_side), ENEMY_HP), "")
	await _clear_field()
	_place(origin + far_middle, ENEMY_HP)
	_place(origin + on_side, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(fan, origin)
	_capturing = false
	var hits: Array = _technique_areas(fan)
	var lines_ok: bool = hits.size() == 3
	var angles: PackedFloat32Array = PackedFloat32Array()
	for hit: Array in hits:
		var direction: Vector2 = (hit[2] as Vector2) - origin
		angles.append(roundf(rad_to_deg(direction.angle())))
		lines_ok = lines_ok and hit[0] == TechniqueData.Shape.LINE and absf(direction.length() - short_length) <= SIZE_TOLERANCE and absf(hit[3] - plain.width) <= SIZE_TOLERANCE and is_equal_approx((hit[4] as AttackInfo).damage, plain.damage)
	_check(tag, "tre linee lunghe %s (0,7 volte), larghe uguali, stesso danno, a %s gradi" % [_num(short_length), str(angles)], lines_ok and angles == PackedFloat32Array([-20.0, 0.0, 20.0]), "")
	_check(tag, "prende quello di lato, non più il lontano in mezzo", _hp_at(origin + on_side) < ENEMY_HP and is_equal_approx(_hp_at(origin + far_middle), ENEMY_HP), "")
	var side_start: float = (hits[0][1] as Vector2).distance_to(origin) if hits.size() == 3 else 0.0
	_check(tag, "le linee di lato partono dove si staccano da quella di mezzo (%s dal mostro)" % _num(side_start), hits.size() == 3 and (hits[1][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and absf(side_start - plain.width / sin(deg_to_rad(20.0))) <= SIZE_TOLERANCE, "")
	# Lava Flow: tre linee, ognuna col suo fuoco a terra.
	tag = "Lava Flow, tre linee a ventaglio"
	var lava: TechniqueData = _live(LAVA_FLOW, [&"long_line_shape"])
	await _clear_field()
	_begin_capture()
	_launch(lava, origin)
	_capturing = false
	var launches: Array = _technique_areas(lava).filter(func(h: Array) -> bool: return is_equal_approx((h[4] as AttackInfo).damage, LAVA_FLOW.damage))
	_check(tag, "tre colpi in linea e tre strisce di fuoco a terra lunghe %s" % _num(LAVA_FLOW.attack_range * 0.7), launches.size() == 3 and _grounds.size() == 3 and _grounds.all(func(g: Array) -> bool: return g[0] == TechniqueData.Shape.LINE and absf((g[2] as Vector2).distance_to(origin) - LAVA_FLOW.attack_range * 0.7) <= SIZE_TOLERANCE and is_equal_approx(g[4], LAVA_FLOW.duration)), "%d, %d" % [launches.size(), _grounds.size()])


# Flame Lance col suo Finale: in fondo alla linea si pianta e brucia.
func _test_lance_finale() -> void:
	var tag: String = "Flame Lance, si pianta in fondo"
	var plain: TechniqueData = _live(FLAME_LANCE)
	var fire: TechniqueData = _live(FLAME_LANCE, [&"flame_lance_finale"])
	var origin: Vector2 = _caster()
	var end: Vector2 = origin + AIM * plain.attack_range
	var beside: Vector2 = end + Vector2(0.0, plain.width * 1.5)
	await _clear_field()
	_place(beside, ENEMY_HP)
	_begin_capture()
	_launch(plain, origin)
	await _wait(WAIT_TICKS)
	_capturing = false
	_check(tag, "senza: niente a terra, chi è accanto al fondo non è toccato", _grounds.is_empty() and is_equal_approx(_hp_at(beside), ENEMY_HP), "")
	await _clear_field()
	_place(beside, ENEMY_HP)
	_begin_capture()
	_launch(fire, origin)
	await _wait(WAIT_TICKS)
	_capturing = false
	_check(tag, "con: un cerchio di fuoco in fondo, raggio %s (2 volte la larghezza), per %s s" % [_num(fire.width * fire.finale_fire), _num(fire.duration)], _grounds.size() == 1 and (_grounds[0][1] as Vector2).distance_to(end) <= SIZE_TOLERANCE and absf(_grounds[0][3] - fire.width * fire.finale_fire) <= SIZE_TOLERANCE and is_equal_approx(_grounds[0][4], fire.duration), str(_grounds))
	_check(tag, "chi è accanto al fondo brucia nel fuoco", _hp_at(beside) < ENEMY_HP, "vita %s" % _num(_hp_at(beside)))
	var lances: Array = _technique_areas(fire).filter(func(h: Array) -> bool: return h[0] == TechniqueData.Shape.LINE)
	_check(tag, "la lancia è la stessa (una linea lunga %s, %s di danno)" % [_num(plain.attack_range), _num(plain.damage)], lances.size() == 1 and is_equal_approx((lances[0][4] as AttackInfo).damage, plain.damage) and absf((lances[0][1] as Vector2).distance_to(lances[0][2]) - plain.attack_range) <= SIZE_TOLERANCE, "")


# Lava Flow con la sua Forma: la colata si allunga piano finché dura.
func _test_lava_grows() -> void:
	var tag: String = "Lava Flow, si allunga"
	var grow: TechniqueData = _live(LAVA_FLOW, [&"lava_flow_shape"])
	var origin: Vector2 = _caster()
	var ahead: Vector2 = origin + AIM * grow.attack_range * 1.5
	await _clear_field()
	_place(ahead, ENEMY_HP)
	_begin_capture()
	_launch(grow, origin)
	_check(tag, "al lancio la colata è lunga come prima (%s): chi è oltre non è preso" % _num(grow.attack_range), is_equal_approx(_hp_at(ahead), ENEMY_HP), "")
	await _wait(grow.duration * 0.25)
	_check(tag, "dopo un quarto del tempo ancora no", is_equal_approx(_hp_at(ahead), ENEMY_HP), "")
	await _wait(grow.duration * 0.75)
	_capturing = false
	_check(tag, "allungandosi lo prende (vita %s)" % _num(_hp_at(ahead)), _hp_at(ahead) < ENEMY_HP, "")
	var longest: float = 0.0
	for area: Array in _technique_areas(grow):
		longest = maxf(longest, (area[1] as Vector2).distance_to(area[2]))
	_check(tag, "alla fine lunga il doppio (%s)" % _num(longest), longest > grow.attack_range * 1.9 and longest <= grow.attack_range * 2.0 + SIZE_TOLERANCE, "")
	_check(tag, "a terra si vedono i pezzi nuovi in fondo", _grounds.size() >= 3 and (_grounds[_grounds.size() - 1][1] as Vector2).distance_to(origin) > grow.attack_range * 0.9, "%d" % _grounds.size())


# La Forma del cono: diventa un cerchio attorno al mostro, più corto.
func _test_cone_ring() -> void:
	for move: TechniqueData in [HOT_BREATH, FAN_THE_FLAMES]:
		var tag: String = "%s, cerchio attorno a sé" % move.display_name
		var ring: TechniqueData = _live(move, [&"cone_shape"])
		var origin: Vector2 = _caster()
		var behind: Vector2 = origin - AIM * move.attack_range * 0.5
		var front: Vector2 = origin + AIM * move.attack_range * 0.9
		await _clear_field()
		_place(behind, ENEMY_HP)
		_place(front, ENEMY_HP)
		await get_tree().process_frame
		_begin_capture()
		_launch(ring, origin)
		_capturing = false
		var hits: Array = _technique_areas(ring)
		_check(tag, "un cerchio attorno al mostro di raggio %s (0,6 volte la gittata)" % _num(move.attack_range * 0.6), hits.size() == 1 and hits[0][0] == TechniqueData.Shape.CIRCLE and (hits[0][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and absf(hits[0][3] - move.attack_range * 0.6) <= SIZE_TOLERANCE and is_equal_approx((hits[0][4] as AttackInfo).damage, move.damage), str(hits.size()))
		_check(tag, "prende chi è dietro, non più chi era in fondo al cono", _hp_at(behind) < ENEMY_HP and is_equal_approx(_hp_at(front), ENEMY_HP), "")


# Hot Breath col suo Scambio: soffia per 2 secondi, ogni colpo fa meno danno;
# i soffi partono dal mostro dov'è.
func _test_breath() -> void:
	var tag: String = "Hot Breath, soffio di 2 secondi"
	var breath: TechniqueData = _live(HOT_BREATH, [&"hot_breath_trade"])
	var origin: Vector2 = _caster()
	var inside: Vector2 = origin + AIM * HOT_BREATH.attack_range * 0.5
	await _clear_field()
	_place(inside, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(breath, origin)
	await _wait(breath.breath_seconds * 0.5)
	# Il mostro si sposta di lato: i soffi dopo partono da dove è adesso.
	_caster_shift = Vector2(0.0, 0.5)
	await _wait(breath.breath_seconds * 0.5 + 0.2)
	_capturing = false
	var hits: Array = _technique_areas(breath)
	var damage: float = HOT_BREATH.damage * 0.4
	_check(tag, "%d soffi in %s s, ognuno di %s (0,4 volte), stesso cono" % [breath.breath_hits, _num(breath.breath_seconds), _num(damage)], hits.size() == breath.breath_hits and hits.all(func(h: Array) -> bool: return h[0] == TechniqueData.Shape.CONE and is_equal_approx((h[4] as AttackInfo).damage, damage) and absf((h[1] as Vector2).distance_to(h[2]) - HOT_BREATH.attack_range) <= SIZE_TOLERANCE and absf(h[3] - HOT_BREATH.angle_degrees) <= SIZE_TOLERANCE), "%d" % hits.size())
	var reacting: int = hits.filter(func(h: Array) -> bool: return (h[4] as AttackInfo).can_react).size()
	_check(tag, "solo il primo fa reagire", reacting == 1, "%d" % reacting)
	var moved: bool = hits.size() == breath.breath_hits and (hits[0][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and (hits[hits.size() - 1][1] as Vector2).distance_to(origin + Vector2(0.0, 0.5)) <= SIZE_TOLERANCE
	_check(tag, "i soffi partono dal mostro dov'è, nella stessa direzione", moved and ((hits[hits.size() - 1][2] as Vector2) - (hits[hits.size() - 1][1] as Vector2)).normalized().is_equal_approx(AIM), "")
	_check(tag, "chi resta nel cono li prende tutti (%s)" % _num(damage * breath.breath_hits), ENEMY_HP - _hp_at(inside) >= damage * breath.breath_hits - DAMAGE_TOLERANCE, "vita %s" % _num(_hp_at(inside)))
	_caster_shift = Vector2.ZERO


# Fan the Flames col suo Scambio: niente danno, la bruciatura cresce di tre passi.
func _test_fan_trade() -> void:
	var tag: String = "Fan the Flames, niente danno"
	var trade: TechniqueData = _live(FAN_THE_FLAMES, [&"fan_the_flames_trade"])
	var origin: Vector2 = _caster()
	var burning: Vector2 = origin + AIM * FAN_THE_FLAMES.attack_range * 0.5
	await _clear_field()
	var i: int = _place(burning, ENEMY_HP)
	horde._apply_burn(i, 3.0, 3.0, false)
	await get_tree().process_frame
	var hp: float = horde._hp[i]
	_launch(trade, origin)
	_check(tag, "nessun danno, la bruciatura cresce di tre passi (%d)" % horde._burn_steps[i], is_equal_approx(horde._hp[i], hp) and horde._burn_steps[i] == 3, "vita %s" % _num(horde._hp[i]))


# Wildfire con la Forma dell'area che resta: segue il mostro.
func _test_wildfire_follows() -> void:
	var tag: String = "Wildfire, segue il mostro"
	var follow: TechniqueData = _live(WILDFIRE, [&"lingering_shape"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	var shift: Vector2 = Vector2(0.0, follow.radius * 4.0)
	await _clear_field()
	_place(center, ENEMY_HP)
	_place(center + shift, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(follow, origin)
	await _wait(WAIT_SHORT)
	# Il mostro si sposta: il fuoco va con lui, alla stessa distanza.
	_caster_shift = shift
	await _wait(WAIT_SHORT)
	var reached: float = _hp_at(center + shift)
	var mark: int = _areas.size()
	await _wait(WAIT_TICKS)
	_capturing = false
	# Gli scatti dopo lo spostamento: tutti nel posto nuovo, nessuno dov'era.
	var late: Array = _areas.slice(mark).filter(func(h: Array) -> bool: return (h[4] as AttackInfo).technique == follow)
	var all_moved: bool = late.size() >= 2 and late.all(func(h: Array) -> bool: return (h[1] as Vector2).distance_to(center + shift) <= SIZE_TOLERANCE)
	_check(tag, "spostato il mostro, il fuoco va con lui: gli scatti dopo (%d) sono tutti nel posto nuovo, nessuno al centro di prima" % late.size(), all_moved, "")
	_check(tag, "chi è dove il fuoco è arrivato brucia (%s → %s); chi era al centro di prima resta fuori (%s da lì)" % [_num(reached), _num(_hp_at(center + shift)), _num(shift.length())], _hp_at(center + shift) < reached and shift.length() > follow.radius * (1.0 + follow.area_growth) + 1.0, "")
	_check(tag, "a terra si rivede dov'è, ogni tanto", _grounds.size() >= 2 and (_grounds[_grounds.size() - 1][1] as Vector2).distance_to(center + shift) <= SIZE_TOLERANCE, "%d" % _grounds.size())
	_caster_shift = Vector2.ZERO


# Wildfire col suo Finale: quando si spegne lascia le braci.
func _test_embers() -> void:
	var tag: String = "Wildfire, braci"
	var plain: TechniqueData = _live(WILDFIRE)
	var ember: TechniqueData = _live(WILDFIRE, [&"wildfire_finale"])
	var origin: Vector2 = _caster()
	var center: Vector2 = origin + CIRCLE_AT
	await _clear_field()
	_begin_capture()
	_launch(plain, origin)
	await _wait(plain.duration + 0.3)
	var before: int = _grounds.size()
	await _wait(WAIT_SHORT)
	_capturing = false
	_check(tag, "senza: spenta, niente braci", _grounds.size() == before and _grounds.all(func(g: Array) -> bool: return (g[1] as Vector2).distance_to(center) <= SIZE_TOLERANCE), "")
	await _clear_field()
	var final_radius: float = ember.radius * (1.0 + ember.area_growth)
	var first: Vector2 = center + Vector2.from_angle(0.0) * final_radius * CombatSystem.EMBER_SPREAD * sqrt(0.5 / ember.embers)
	_begin_capture()
	_launch(ember, origin)
	await _wait(ember.duration - 0.3)
	_place(first, ENEMY_HP)
	var count: int = _grounds.size()
	await _wait(0.6)
	var embers: Array = _grounds.slice(count).filter(func(g: Array) -> bool: return absf(g[3] - final_radius * ember.ember_size) <= 0.01 and is_equal_approx(g[4], ember.ember_seconds))
	_check(tag, "con: spenta, %d braci di raggio %s per %s s, sparse dentro" % [embers.size(), _num(final_radius * ember.ember_size), _num(ember.ember_seconds)], embers.size() == ember.embers and embers.all(func(g: Array) -> bool: return (g[1] as Vector2).distance_to(center) < final_radius), "%d" % embers.size())
	var hp: float = _hp_at(first)
	await _wait(WAIT_TICKS)
	_capturing = false
	_check(tag, "chi è su una brace brucia ancora (%s → %s)" % [_num(hp), _num(_hp_at(first))], _hp_at(first) < hp, "")


# Blaze Trail col suo Finale: quando arriva, la scia si accende tutta insieme.
func _test_trail_flash() -> void:
	var tag: String = "Blaze Trail, la scia si accende"
	var plain: TechniqueData = _live(BLAZE_TRAIL)
	var flash: TechniqueData = _live(BLAZE_TRAIL, [&"blaze_trail_finale"])
	var origin: Vector2 = _caster()
	await _clear_field()
	_begin_capture()
	_launch(plain, origin)
	await _wait(WAIT_TICKS * 0.5)
	_capturing = false
	var big_plain: Array = _technique_areas(plain).filter(func(h: Array) -> bool: return is_equal_approx((h[4] as AttackInfo).damage, plain.damage))
	_check(tag, "senza: un colpo solo pieno (il lancio)", big_plain.size() == 1, "%d" % big_plain.size())
	await _clear_field()
	var on_trail: Vector2 = origin + AIM * plain.attack_range * 0.5
	_place(on_trail, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(flash, origin)
	var after_launch: float = _hp_at(on_trail)
	var travel: float = plain.attack_range / plain.dash_speed
	await _wait(travel + 0.1)
	_capturing = false
	var big: Array = _technique_areas(flash).filter(func(h: Array) -> bool: return is_equal_approx((h[4] as AttackInfo).damage, plain.damage * flash.trail_flash))
	var lit: bool = big.size() == 2 and big[1][0] == TechniqueData.Shape.LINE and (big[1][1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and absf((big[1][1] as Vector2).distance_to(big[1][2]) - plain.attack_range) <= SIZE_TOLERANCE and not (big[1][4] as AttackInfo).can_react
	_check(tag, "con: all'arrivo (%s s) tutta la scia colpisce ancora (%s di danno, senza reazioni)" % [_num(travel), _num(plain.damage * flash.trail_flash)], lit, "%d colpi pieni" % big.size())
	_check(tag, "chi è sulla scia lo prende (%s → %s)" % [_num(after_launch), _num(_hp_at(on_trail))], after_launch - _hp_at(on_trail) >= plain.damage * flash.trail_flash - DAMAGE_TOLERANCE, "")
	var beams: Array = _shown.filter(func(s: Array) -> bool: return s[0] == TechniqueData.Shape.LINE and s[4] == TechniqueData.Vfx.BEAM)
	_check(tag, "si vede la scia che si accende", beams.size() == 1, "%d" % beams.size())


# Whiplash col suo Finale: la punta tira verso il mostro chi prende.
func _test_tip_pull() -> void:
	var tag: String = "Whiplash, la punta tira"
	var pull: TechniqueData = _live(WHIPLASH, [&"whiplash_finale"])
	var origin: Vector2 = _caster()
	var tip: Vector2 = origin + AIM * pull.attack_range * 0.9
	var base: Vector2 = origin + AIM * pull.attack_range * 0.3
	await _clear_field()
	var t: int = _place(tip, ENEMY_HP)
	var n: int = _place(base, ENEMY_HP)
	horde._pin_left[t] = 0.0
	horde._pin_left[n] = 0.0
	await get_tree().process_frame
	horde._knock[t] = Vector2.ZERO
	horde._knock[n] = Vector2.ZERO
	var hp_tip: float = horde._hp[t]
	var hp_base: float = horde._hp[n]
	_launch(pull, origin)
	var knock_tip: Vector2 = horde._knock[t]
	var knock_base: Vector2 = horde._knock[n]
	_check(tag, "chi è sulla punta è tirato verso il mostro (spinta %s)" % str(knock_tip), knock_tip.dot(origin - tip) > 0.0 and knock_tip.length() > 0.0, "")
	_check(tag, "chi è vicino al mostro no", knock_base.is_zero_approx(), str(knock_base))
	_check(tag, "il colpo è lo stesso: la punta fa il doppio (%s), il resto il danno pieno (%s)" % [_num(hp_tip - horde._hp[t]), _num(hp_base - horde._hp[n])], absf(hp_tip - horde._hp[t] - pull.damage * pull.tip_damage_multiplier) <= DAMAGE_TOLERANCE and absf(hp_base - horde._hp[n] - pull.damage) <= DAMAGE_TOLERANCE, "")


# --- Le pose --------------------------------------------------------------------

func _run_pose(k: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var pose: Array = POSES[k]
	var ids: Array[StringName] = []
	for id: StringName in pose[1]:
		ids.append(id)
	var live: TechniqueData = _live(pose[0], ids)
	combat.on_techniques_ready([live] as Array[TechniqueData], [FURETTO] as Array[MonsterData], PackedInt32Array([0]))
	_label.text = "%d. %s %s\n%s" % [k + 1, live.display_name, str(pose[1]), TechniqueInfo.describe(live)]
	var origin: Vector2 = _caster()
	for p: Vector2 in [CIRCLE_AT, CIRCLE_AT + Vector2(1.5, 1.0), Vector2(2.0, 0.0), Vector2(4.0, -1.0), Vector2(-1.5, 0.5)]:
		_place(origin + p, KILL_DAMAGE)
	await _wait(0.5)
	var turn: float = 0.0
	while true:
		_launch(live, _caster())
		var end: float = _game_time + POSE_EVERY
		while _game_time < end:
			if live.follows_caster:
				turn += get_process_delta_time()
				_caster_shift = Vector2(sin(turn) * 3.0, 0.0)
			await get_tree().process_frame


# --- Aiuti ----------------------------------------------------------------------

func _caster() -> Vector2:
	var p: Vector3 = tamer.global_position
	return Vector2(p.x, p.z) + CASTER_OFFSET + _caster_shift


# La copia della mossa come quella in campo della squadra (in mano al
# furetto), con le alterazioni ids prese come le prende la squadra.
func _live(move: TechniqueData, ids: Array[StringName] = []) -> TechniqueData:
	var copy: TechniqueData = move.duplicate() as TechniqueData
	copy.type = move.element_in(FURETTO, 0)
	copy.origin = move
	for id: StringName in ids:
		var found: MoveAlterationData = null
		for alteration: MoveAlterationData in ALTERATIONS.alterations_for(move):
			if alteration.id == id:
				found = alteration
		if found == null or not ALTERATIONS.is_in_game(found, move):
			push_error("%s non ha l'alterazione %s nel gioco" % [move.display_name, id])
			continue
		found.apply_to(copy)
	return copy


# Lancia la copia live dal punto origin verso destra, come la squadra: prima
# l'effetto a schermo, poi il combattimento (slot 0 = il furetto).
func _launch(live: TechniqueData, origin: Vector2) -> void:
	var a: Vector2 = origin
	var b: Vector2 = origin
	match live.shape:
		TechniqueData.Shape.CIRCLE:
			a = origin + CIRCLE_AT
			b = a
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			b = origin + AIM * live.attack_range
	attack_effects.on_technique_launched(0, live, origin, a, b)
	combat.on_technique_launched(0, live, origin, a, b)


# Una mossa che colpisce un'area subito: nemici dentro e fuori, il lancio, i conti.
func _area_move(live: TechniqueData, tag: String) -> void:
	await _clear_field()
	var origin: Vector2 = _caster()
	var layout: Array = _layout(live)
	for p: Vector2 in layout[0]:
		_place(origin + p, ENEMY_HP)
	for p: Vector2 in layout[1]:
		_place(origin + p, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(live, origin)
	var inside_ok: bool = true
	for p: Vector2 in layout[0]:
		var i: int = _find(origin + p)
		inside_ok = inside_ok and i != -1 and absf(ENEMY_HP - horde._hp[i] - live.damage) <= DAMAGE_TOLERANCE and horde._status[i] == Horde.STATUS_BURN and is_equal_approx(horde._burn_dps[i], live.burn_damage_per_second) and is_equal_approx(horde._burn_left[i], live.burn_seconds)
	var outside_ok: bool = true
	for p: Vector2 in layout[1]:
		var i: int = _find(origin + p)
		outside_ok = outside_ok and i != -1 and is_equal_approx(horde._hp[i], ENEMY_HP) and horde._status[i] == 0
	await _wait(WAIT_SHORT)
	_capturing = false
	var hits: Array = _technique_areas(live)
	var launch: Array = hits[0] if not hits.is_empty() else []
	var shape_ok: bool = not launch.is_empty() and (launch[1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and (launch[4] as AttackInfo).can_react and (launch[4] as AttackInfo).attack_type == live.type
	match live.shape:
		TechniqueData.Shape.LINE:
			shape_ok = shape_ok and launch[0] == TechniqueData.Shape.LINE and absf((launch[1] as Vector2).distance_to(launch[2]) - live.attack_range) <= SIZE_TOLERANCE and absf(launch[3] - live.width) <= SIZE_TOLERANCE
		TechniqueData.Shape.CONE:
			shape_ok = shape_ok and launch[0] == TechniqueData.Shape.CONE and absf((launch[1] as Vector2).distance_to(launch[2]) - live.attack_range) <= SIZE_TOLERANCE and absf(launch[3] - live.angle_degrees) <= SIZE_TOLERANCE
	_check(tag, "il colpo di lancio: %s lungo %s, del Fuoco, fa reagire" % ["linea" if live.shape == TechniqueData.Shape.LINE else "cono", _num(live.attack_range)], shape_ok, "")
	_check(tag, "%d dentro: %s di danno e la bruciatura (%s/s per %s s)" % [layout[0].size(), _num(live.damage), _num(live.burn_damage_per_second), _num(live.burn_seconds)], inside_ok, "")
	_check(tag, "%d fuori: niente" % layout[1].size(), outside_ok, "")
	if live.shape == TechniqueData.Shape.CONE:
		# Col suo disegno (Hot Breath) se ce l'ha, altrimenti la ventata.
		_check_volumes(tag, [_library_volume(live.vfx_sheet) if live.vfx_sheet != null else attack_effects.config.sweep_volume])


# I nemici di prova per una mossa ad area, rispetto al mostro: [dentro, fuori].
func _layout(move: TechniqueData) -> Array:
	match move.shape:
		TechniqueData.Shape.LINE:
			var length: float = move.attack_range
			return [PackedVector2Array([Vector2(length * 0.25, 0.0), Vector2(length * 0.55, 0.0), Vector2(length * 0.9, move.width * 0.25)]),
					PackedVector2Array([Vector2(length + 1.5, 0.0), Vector2(length * 0.5, move.width * 0.5 + 1.2)])]
		TechniqueData.Shape.CONE:
			var reach: float = move.attack_range
			var half: float = deg_to_rad(move.angle_degrees) * 0.5
			return [PackedVector2Array([Vector2(reach * 0.4, 0.0), Vector2.from_angle(half * 0.6) * reach * 0.75, Vector2.from_angle(-half * 0.5) * reach * 0.5]),
					PackedVector2Array([Vector2(reach + 1.2, 0.0), Vector2.from_angle(half + 0.6) * reach * 0.6, Vector2(-1.5, 0.0)])]
	return [PackedVector2Array(), PackedVector2Array()]


# La riga della lista del furetto (inizio, livello, obiettivo) col nome dato.
func _furetto_row(name: String) -> MoveEntry:
	var entries: Array[MoveEntry] = []
	entries.append_array(FURETTO.start_moves)
	entries.append_array(FURETTO.level_moves)
	entries.append_array(FURETTO.goal_moves)
	for entry: MoveEntry in entries:
		if entry.planned_name == name:
			return entry
	return null


# I colpi chiesti all'orda dalla copia live.
func _technique_areas(live: TechniqueData) -> Array:
	return _areas.filter(func(area: Array) -> bool: return (area[4] as AttackInfo).technique == live)


# L'effetto a volume di un foglio della libreria (lo stesso posto in
# library e library_volumes di attack_effects.tres).
func _library_volume(sheet: VfxSheet) -> VfxVolume:
	var index: int = attack_effects.config.library.find(sheet)
	return attack_effects.config.library_volumes[index] if index >= 0 and index < attack_effects.config.library_volumes.size() else null


# Gli effetti a volume che il lancio deve aver chiesto, e che siano
# nell'elenco di data/config/volume_effects.tres.
func _check_volumes(tag: String, expected: Array) -> void:
	for volume: VfxVolume in expected:
		_check(tag, "effetto a schermo: %s, nell'elenco di volume_effects.tres" % (volume.resource_path.get_file() if volume != null else "-"), volume != null and _volumes.has(volume) and volume_effects.config.volumes.has(volume), _volume_names())


func _clear_field() -> void:
	# Prima finiscono le aree e i colpi lasciati dalle prove di prima.
	var waited: float = 0.0
	while waited < CLEAR_WAIT and not (combat._burns.is_empty() and combat._living.is_empty() and combat._leaps.is_empty() and combat._breaths.is_empty() and combat._flashes.is_empty()):
		await get_tree().process_frame
		waited += get_process_delta_time()
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	kill.can_react = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _caster(), _caster(), CLEAR_RADIUS, kill)
	await get_tree().process_frame
	await get_tree().process_frame


# Un nemico di prova fermo in at, con quella vita; risponde il suo indice.
func _place(at: Vector2, hp: float) -> int:
	horde.spawn(1, 0)
	var i: int = horde._count - 1
	horde._pos[i] = at
	horde._knock[i] = Vector2.ZERO
	horde._pin_left[i] = INF
	horde._hp[i] = hp
	return i


func _find(at: Vector2) -> int:
	for i: int in horde._count:
		if horde._hp[i] > 0.0 and horde._pos[i].distance_to(at) <= FIND_TOLERANCE:
			return i
	return -1


func _hp_at(at: Vector2) -> float:
	var i: int = _find(at)
	return horde._hp[i] if i != -1 else 0.0


func _begin_capture() -> void:
	_areas.clear()
	_grounds.clear()
	_shown.clear()
	_volumes.clear()
	_capturing = true


func _wait(seconds: float) -> void:
	var until: float = _game_time + seconds
	while _game_time < until:
		await get_tree().process_frame


func _make_marker() -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.35
	mesh.bottom_radius = 0.35
	mesh.height = 0.6
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.95, 0.55, 0.3)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	_marker = MeshInstance3D.new()
	_marker.mesh = mesh
	add_child(_marker)


func _finish() -> void:
	if _failures.is_empty():
		print("Fuoco e morso: tutto come previsto (%d controlli)." % _checks)
		_label.text = "Fuoco e morso: tutto come previsto (%d controlli)" % _checks
	else:
		print("Fuoco e morso: %d controlli su %d non vanno:" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - " + failure)
		_label.text = "Fuoco e morso: %d controlli non vanno" % _failures.size()
	if _quit_at_end:
		get_tree().quit()


func _check(tag: String, text: String, ok: bool, detail: String) -> void:
	_checks += 1
	var line: String = "%s: %s" % [tag, text]
	if detail != "":
		line += " (%s)" % detail
	print("[%s] %s" % ["ok" if ok else "NO", line])
	if not ok:
		_failures.append(line)


func _num(value: float) -> String:
	return str(int(value)) if is_equal_approx(value, roundf(value)) else "%.2f" % value


func _volume_names() -> String:
	var names: PackedStringArray = PackedStringArray()
	for volume: VfxVolume in _volumes:
		var name: String = volume.resource_path.get_file()
		if not names.has(name):
			names.append(name)
	return ", ".join(names)


# --- Segnali registrati --------------------------------------------------------

func _on_area(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if _capturing:
		_areas.append([shape, a, b, size, attack])


func _on_ground(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, seconds: float, _color: Color, _vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void:
	if _capturing:
		_grounds.append([shape, a, b, size, seconds])


func _on_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, _color: Color, vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void:
	if _capturing:
		_shown.append([shape, a, b, size, vfx])


func _on_volume(volume: VfxVolume, _at: Vector2, _size: float, _color: Color, _seconds: float, _follow: bool, _delay: float, _direction: Vector2, _across: float) -> void:
	if _capturing:
		_volumes.append(volume)
