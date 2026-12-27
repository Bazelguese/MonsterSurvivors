extends CanvasLayer
## Scena di prova del passo M3 delle mosse, parte a: le 9 mosse nuove dei
## gruppi d'inizio di Fuoco, Acqua, Terra e degli artigli (Flare, Flame Lance,
## Water Jet, Sea Spray, Ripple, Tremor, Sinkhole, Rend, Flurry).
## Niente squadra: la prova fa da squadra. Per ogni mossa toglie tutti i
## nemici, ne mette a mano alcuni fermi (dentro e fuori dall'area), lancia la
## mossa da un punto fisso verso destra (come farebbe la squadra: prima
## AttackEffects, poi il combattimento) e controlla:
## - i dati: genere, gesto dell'elemento, parte del corpo, nome di una riga
##   dei mostri, cartella;
## - le misure dell'area chiesta all'orda (raggio, lunghezza, larghezza, cono);
## - il danno: chi è dentro perde esattamente il danno della mossa, chi è
##   fuori niente (i nemici di prova non hanno elemento: niente debolezze);
## - lo stato lasciato, quello del suo elemento (dal passo M19 anche lo
##   sbilanciato della Terra, e per le mosse del corpo quello della parte);
## - l'elemento del colpo (per le mosse del corpo quello degli artigli del
##   mostro: Terra per la talpa, Corruzione per il tasso);
## - l'effetto a schermo: l'effetto a volume chiesto a VolumeEffects, e che
##   sia nell'elenco di data/config/volume_effects.tres.
## Flurry due volte: 6 graffi sul nemico più vicino davanti (non su quello
## dietro, anche se più vicino), e col primo che muore a metà i graffi che
## restano vanno al suo vicino.
## Nel pannello Output un "[ok]" o "[NO]" per controllo, poi
## "Mosse d'inizio (parte a): tutto come previsto (N controlli)."
## Da riga di comando: -- --quit-at-end chiude alla fine; -- --pose=N (1-9)
## lancia solo la mossa N, di continuo, per guardarla.

const MOVE_PATHS: PackedStringArray = [
	"res://data/moves/fire/flare.tres",
	"res://data/moves/fire/flame_lance.tres",
	"res://data/moves/water/water_jet.tres",
	"res://data/moves/water/sea_spray.tres",
	"res://data/moves/water/ripple.tres",
	"res://data/moves/earth/tremor.tres",
	"res://data/moves/body/rend.tres",
	"res://data/moves/body/flurry.tres",
	"res://data/moves/earth/sinkhole.tres",
]
## Il gesto che ogni mossa deve avere (MOSSE.md), stesso ordine.
const GESTURES: Array[TechniqueData.Gesture] = [
	TechniqueData.Gesture.POINT_STRIKE, TechniqueData.Gesture.LONG_LINE, TechniqueData.Gesture.LONG_LINE,
	TechniqueData.Gesture.CONE, TechniqueData.Gesture.RING, TechniqueData.Gesture.RING,
	TechniqueData.Gesture.CONE, TechniqueData.Gesture.SINGLE_STRIKE, TechniqueData.Gesture.LINGERING_AREA,
]
## Lo stato che ogni mossa lascia: quello del suo elemento (passo M19); Rend
## e Flurry qui sono in mano alla talpa, coi suoi artigli di Terra.
const STATES: Array[TypeData.ElementState] = [
	TypeData.ElementState.NONE, TypeData.ElementState.NONE, TypeData.ElementState.NONE,
	TypeData.ElementState.SLOW, TypeData.ElementState.NONE, TypeData.ElementState.UNBALANCED,
	TypeData.ElementState.UNBALANCED, TypeData.ElementState.UNBALANCED, TypeData.ElementState.UNBALANCED,
]
const TALPA_PATH: String = "res://data/monsters/talpa_geode.tres"
const TASSO_PATH: String = "res://data/monsters/tasso_occhi.tres"
const MONSTERS_DIR: String = "res://data/monsters/"
## Il mostro che lancia sta qui rispetto al domatore, e mira verso destra:
## nessun nemico di prova finisce addosso al domatore (lo spingerebbe via).
const CASTER_OFFSET: Vector2 = Vector2(-3.0, 3.0)
const AIM: Vector2 = Vector2.RIGHT
## Il centro mirato dei colpi su un cerchio, rispetto al mostro.
const CIRCLE_AT: Vector2 = Vector2(7.0, 0.0)
## Vita dei nemici di prova (non muoiono) e del primo nemico di Flurry nella
## seconda prova (muore al terzo graffio).
const ENEMY_HP: float = 1000.0
const FRAGILE_HP: float = 6.0
## Tolleranze: danno e misure.
const DAMAGE_TOLERANCE: float = 0.001
const SIZE_TOLERANCE: float = 0.001
## Per trovare un nemico messo a mano (sono fermi).
const FIND_TOLERANCE: float = 0.05
## Secondi di gioco da aspettare dopo il lancio: Flurry (i suoi graffi),
## Sinkhole (qualche scatto dell'area che resta), le altre (un attimo).
const WAIT_SHORT: float = 0.2
const WAIT_FLURRY: float = 0.9
const WAIT_SINKHOLE: float = 1.0
## Sinkhole: dopo WAIT_SINKHOLE secondi chi è dentro ha preso almeno tanti
## scatti dell'area a terra (uno ogni 0,25 s; si conta largo).
const SINKHOLE_MIN_TICKS: int = 2
## Pose: ogni quanti secondi si rilancia la mossa, e il primo lancio.
const POSE_EVERY: float = 1.2
const POSE_FIRST: float = 0.5
## Per togliere i nemici: un colpo senza autore e senza segno che uccide tutti.
const CLEAR_RADIUS: float = 200.0
const KILL_DAMAGE: float = 1.0e9

@export var horde: Horde
@export var combat: CombatSystem
@export var attack_effects: AttackEffects
@export var volume_effects: VolumeEffects
@export var tamer: Tamer

var _moves: Array[TechniqueData] = []  # i file
var _live: Array[TechniqueData] = []  # le copie lanciate (come quelle della squadra)
var _talpa: MonsterData
var _tasso: MonsterData
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _quit_at_end: bool = false
var _pose: int = 0
var _label: Label
var _marker: MeshInstance3D
var _game_time: float = 0.0

# Quello che succede mentre una mossa è in prova.
var _capturing: bool = false
var _areas: Array = []  # [forma, a, b, misura, colpo]
var _grounds: Array = []  # [forma, a, b, misura, secondi]
var _shown: Array = []  # [forma, a, b, misura]
var _volumes: Array[VfxVolume] = []


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = clampi(arg.trim_prefix("--pose=").to_int(), 0, MOVE_PATHS.size())
	_talpa = load(TALPA_PATH) as MonsterData
	_tasso = load(TASSO_PATH) as MonsterData
	for path: String in MOVE_PATHS:
		var move: TechniqueData = load(path) as TechniqueData
		_moves.append(move)
		# La copia in campo, come la fa la squadra: per le mosse del corpo
		# l'elemento della parte del mostro (qui la talpa).
		var copy: TechniqueData = move.duplicate() as TechniqueData
		copy.type = move.element_in(_talpa, 0)
		copy.origin = move
		_live.append(copy)
	var owners: Array[MonsterData] = []
	var slots: PackedInt32Array = PackedInt32Array()
	for k: int in _live.size():
		owners.append(_talpa)
		slots.append(0)
	combat.on_techniques_ready(_live, owners, slots)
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
	if _marker != null:
		var at: Vector2 = _caster()
		_marker.global_position = Vector3(at.x, 0.3, at.y)


# --- Le prove -------------------------------------------------------------------

func _run() -> void:
	# Un fotogramma perché domatore, camera e orda siano pronti.
	await get_tree().process_frame
	await get_tree().process_frame
	_check_data()
	for k: int in _moves.size():
		_label.text = "%d. %s" % [k + 1, _moves[k].display_name]
		if _moves[k].effect == TechniqueData.Effect.FLURRY:
			await _test_flurry(k, false)
			await _test_flurry(k, true)
		else:
			await _test_area_move(k)
	_finish()


# I dati delle 9 mosse, senza lanciarle.
func _check_data() -> void:
	var rows: Dictionary = _listed_rows()
	for k: int in _moves.size():
		var move: TechniqueData = _moves[k]
		var tag: String = move.display_name
		var body: bool = move.resource_path.get_base_dir().ends_with("/body")
		var kind_ok: bool = move.move_kind == (TechniqueData.MoveKind.BODY if body else TechniqueData.MoveKind.ELEMENT)
		_check(tag, "genere giusto per la cartella (%s)" % move.resource_path.get_base_dir().get_file(), kind_ok, "genere %d" % move.move_kind)
		_check(tag, "gesto giusto", move.gesture == GESTURES[k], "gesto %d" % move.gesture)
		if body:
			_check(tag, "parte del corpo: artigli e zampe", move.body_part == TechniqueData.BodyPart.CLAWS, "parte %d" % move.body_part)
			# In mano al tasso è di Corruzione (i suoi artigli), alla talpa di Terra.
			var talpa_type: TypeData = move.element_in(_talpa, 0)
			var tasso_type: TypeData = move.element_in(_tasso, 0)
			_check(tag, "in mano alla talpa è di Terra, al tasso di Corruzione", talpa_type == _talpa.primary_type and tasso_type == _tasso.primary_type, "%s, %s" % [talpa_type.display_name, tasso_type.display_name])
		else:
			_check(tag, "il gesto è uno di quelli del suo elemento (%s)" % move.type.display_name, move.type.gestures.has(move.gesture), str(move.type.gestures))
			# Lo stato del suo elemento.
			var own: TypeData.ElementState = move.element_state()
			_check(tag, "lascia lo stato del suo elemento (%s)" % _state_name(own), STATES[k] == own and (own != TypeData.ElementState.NONE) == move.leaves_element_state, "stato dell'elemento %d" % own)
		# Il nome è quello di una riga delle liste dei mostri (gruppo d'inizio,
		# livello o obiettivo), che non ha ancora un file o ha proprio questo.
		var row: Array = rows.get(move.display_name, [])
		var free: bool = not row.is_empty()
		for entry: MoveEntry in row:
			free = free and (entry.move == null or entry.move == move)
		_check(tag, "è una riga delle liste dei mostri (%d), libera o con questo file" % row.size(), free, "")
		_check(tag, "la descrizione si scrive", TechniqueInfo.describe(move) != "", TechniqueInfo.describe(move))
	# Ogni effetto a volume che queste mosse possono chiedere è nell'elenco.
	for volume: VfxVolume in _expected_volumes_all():
		_check("Effetti", "%s è nell'elenco di volume_effects.tres" % volume.resource_path.get_file(), volume_effects.config.volumes.has(volume), "")


# Una mossa che colpisce un'area: nemici dentro e fuori, il lancio, i conti.
func _test_area_move(k: int) -> void:
	var move: TechniqueData = _moves[k]
	var live: TechniqueData = _live[k]
	var tag: String = move.display_name
	await _clear_field()
	var layout: Array = _layout(move)
	var inside: PackedVector2Array = layout[0]
	var outside: PackedVector2Array = layout[1]
	var origin: Vector2 = _caster()
	for p: Vector2 in inside:
		_place(origin + p, ENEMY_HP)
	for p: Vector2 in outside:
		_place(origin + p, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(k, origin)
	# Subito dopo il lancio: il danno del colpo, senza gli scatti che vengono dopo.
	var inside_hp: PackedFloat32Array = _hps(origin, inside)
	var outside_hp: PackedFloat32Array = _hps(origin, outside)
	var states_ok: bool = true
	var state_detail: PackedStringArray = PackedStringArray()
	for p: Vector2 in inside:
		var i: int = _find(origin + p)
		var got: String = _state_of(i, live)
		state_detail.append(got)
		states_ok = states_ok and got == "ok"
	await _wait(WAIT_SINKHOLE if move.effect == TechniqueData.Effect.DAMAGE_AND_BURN else WAIT_SHORT)
	_capturing = false
	# Misure dell'area chiesta all'orda (il primo colpo è quello di lancio).
	var launch: Array = _areas[0] if not _areas.is_empty() else []
	_check(tag, "un colpo di lancio all'orda", not launch.is_empty(), "%d colpi" % _areas.size())
	if launch.is_empty():
		return
	_check_shape(tag, live, origin, launch)
	var attack: AttackInfo = launch[4]
	_check(tag, "elemento del colpo: %s" % live.type.display_name, attack.attack_type == live.type and attack.attack_type == _expected_type(move), attack.attack_type.display_name if attack.attack_type != null else "-")
	_check(tag, "il colpo è della mossa e lascia il segno", attack.technique == live and attack.leaves_mark == move.leaves_mark and attack.can_react == move.leaves_mark, "")
	# Danno: dentro esattamente quello della mossa, fuori niente.
	var damage_ok: bool = true
	for n: int in inside_hp.size():
		# Flame Lance: più danno per ogni nemico già attraversato (sono messi in fila).
		var due: float = move.damage * (1.0 + minf(move.pierce_growth * n, move.pierce_growth_max))
		# Water Jet: più danno a chi è fermo (questi sono inchiodati).
		if move.strong_against == TechniqueData.Strong.HELD:
			due *= 1.0 + move.strong_bonus
		damage_ok = damage_ok and absf(ENEMY_HP - inside_hp[n] - due) <= DAMAGE_TOLERANCE
	_check(tag, "%d dentro: %s di danno ognuno" % [inside.size(), _num(move.damage)], damage_ok, _hp_list(inside_hp))
	var untouched: bool = true
	for hp: float in outside_hp:
		untouched = untouched and is_equal_approx(hp, ENEMY_HP)
	_check(tag, "%d fuori: nessun danno" % outside.size(), untouched, _hp_list(outside_hp))
	_check(tag, "stato lasciato: %s" % _state_name(STATES[k]), states_ok, ", ".join(state_detail))
	var outside_clean: bool = true
	for p: Vector2 in outside:
		var i: int = _find(origin + p)
		outside_clean = outside_clean and i != -1 and horde._status[i] == 0
	_check(tag, "fuori nessuno stato", outside_clean, "")
	# Sinkhole: l'area resta a terra e continua a colpire chi è dentro.
	if move.effect == TechniqueData.Effect.DAMAGE_AND_BURN:
		var ground: Array = _grounds[0] if not _grounds.is_empty() else []
		_check(tag, "l'area resta a terra %s s con raggio %s" % [_num(move.duration), _num(move.radius)], not ground.is_empty() and is_equal_approx(ground[4], move.duration) and absf((ground[3] as float) - move.radius) <= SIZE_TOLERANCE and (ground[1] as Vector2).distance_to(origin + CIRCLE_AT) <= SIZE_TOLERANCE, str(ground))
		var later_in: PackedFloat32Array = _hps(origin, inside)
		var later_out: PackedFloat32Array = _hps(origin, outside)
		var tick: float = move.damage_per_second * CombatSystem.BURN_TICK
		var burned: bool = true
		for hp: float in later_in:
			burned = burned and ENEMY_HP - move.damage - hp >= tick * SINKHOLE_MIN_TICKS - DAMAGE_TOLERANCE
		_check(tag, "chi resta dentro prende ancora danno (almeno %d scatti da %s)" % [SINKHOLE_MIN_TICKS, _num(tick)], burned, _hp_list(later_in))
		var still: bool = true
		for hp: float in later_out:
			still = still and is_equal_approx(hp, ENEMY_HP)
		_check(tag, "chi è fuori no", still, _hp_list(later_out))
	# Effetto a schermo: l'effetto a volume giusto, del colore dell'elemento.
	for volume: VfxVolume in _expected_volumes(move):
		_check(tag, "effetto a schermo: %s" % volume.resource_path.get_file(), _volumes.has(volume), _volume_names())


# Flurry: graffi a raffica sul nemico più vicino davanti. fragile = il primo
# muore a metà e i graffi che restano vanno al vicino.
func _test_flurry(k: int, fragile: bool) -> void:
	var move: TechniqueData = _moves[k]
	var live: TechniqueData = _live[k]
	var tag: String = "%s%s" % [move.display_name, " (il primo muore)" if fragile else ""]
	await _clear_field()
	var origin: Vector2 = _caster()
	# Il primo davanti, il secondo davanti più in là, uno fuori dalla gittata,
	# uno dietro più vicino del primo (non va preso: è fuori dal cono).
	var first: Vector2 = Vector2(1.2, 0.0)
	var second: Vector2 = Vector2(2.0, 0.5)
	var far: Vector2 = Vector2(move.attack_range + 1.0, 0.0)
	var behind: Vector2 = Vector2(-1.0, 0.0)
	_place(origin + first, FRAGILE_HP if fragile else ENEMY_HP)
	_place(origin + second, ENEMY_HP)
	_place(origin + far, ENEMY_HP)
	_place(origin + behind, ENEMY_HP)
	await get_tree().process_frame
	_begin_capture()
	_launch(k, origin)
	await _wait(WAIT_FLURRY)
	_capturing = false
	var scratches: int = move.hits
	var cones: int = 0
	var sizes_ok: bool = true
	var reacting: int = 0
	for area: Array in _areas:
		var attack: AttackInfo = area[4]
		if attack.technique != live:
			continue
		cones += 1
		sizes_ok = sizes_ok and area[0] == TechniqueData.Shape.CONE and (area[1] as Vector2).distance_to(origin) <= SIZE_TOLERANCE and absf((area[1] as Vector2).distance_to(area[2]) - move.attack_range) <= SIZE_TOLERANCE and is_equal_approx(area[3], move.angle_degrees) and attack.single_target and is_equal_approx(attack.damage, move.damage) and attack.attack_type == live.type
		if attack.can_react:
			reacting += 1
	_check(tag, "%d graffi in %s s" % [scratches, _num(move.duration)], cones == scratches, "%d" % cones)
	_check(tag, "ogni graffio: cono di %s, %s gradi, dal mostro, un nemico solo, %s di danno, di %s" % [_num(move.attack_range), _num(move.angle_degrees), _num(move.damage), live.type.display_name], sizes_ok, "")
	_check(tag, "solo il primo graffio fa reagire", reacting == 1, "%d" % reacting)
	var hp_first: float = _hp_at(origin + first)
	var hp_second: float = _hp_at(origin + second)
	if fragile:
		# Muore al graffio che porta la vita a 0; quelli dopo vanno al vicino.
		var to_kill: int = ceili(FRAGILE_HP / move.damage - DAMAGE_TOLERANCE)
		var left: int = scratches - to_kill
		_check(tag, "il primo è morto", hp_first <= 0.0, "vita %s" % _num(hp_first))
		_check(tag, "i %d graffi che restano vanno al vicino" % left, absf(ENEMY_HP - hp_second - left * move.damage) <= DAMAGE_TOLERANCE, "vita %s" % _num(hp_second))
	else:
		_check(tag, "tutti sul più vicino davanti: %s di danno" % _num(scratches * move.damage), absf(ENEMY_HP - hp_first - scratches * move.damage) <= DAMAGE_TOLERANCE, "vita %s" % _num(hp_first))
		_check(tag, "il secondo davanti non è toccato", is_equal_approx(hp_second, ENEMY_HP), "vita %s" % _num(hp_second))
	_check(tag, "quello fuori dalla gittata e quello dietro no", is_equal_approx(_hp_at(origin + far), ENEMY_HP) and is_equal_approx(_hp_at(origin + behind), ENEMY_HP), "%s, %s" % [_num(_hp_at(origin + far)), _num(_hp_at(origin + behind))])
	# Dove si vedono i graffi: sul nemico che prendono.
	var on_target: int = 0
	for shown: Array in _shown:
		var at: Vector2 = shown[1]
		var target: Vector2 = origin + first
		if fragile and on_target >= ceili(FRAGILE_HP / move.damage - DAMAGE_TOLERANCE):
			target = origin + second
		if at.distance_to(target) <= FIND_TOLERANCE and absf((shown[3] as float) - move.hit_radius) <= SIZE_TOLERANCE:
			on_target += 1
	_check(tag, "i graffi si vedono sul nemico preso, uno per graffio", on_target == scratches and _shown.size() == scratches, "%d su %d" % [on_target, _shown.size()])
	var claws: VfxVolume = _library_volume(move.vfx_sheet)
	_check(tag, "effetto a schermo: %s, uno per graffio" % (claws.resource_path.get_file() if claws != null else "-"), claws != null and _volumes.count(claws) == scratches, _volume_names())
	# Lo stato degli artigli di Terra (lo sbilanciato): il primo graffio lo
	# lascia, e i graffi dopo non lo fanno scattare (solo il colpo di lancio
	# di una tecnica manda a terra chi è sbilanciato).
	var hit_one: int = _find(origin + (second if fragile else first))
	_check(tag, "stato: lo sbilanciato degli artigli di Terra, che i graffi dopo il primo non fanno scattare", hit_one != -1 and _state_of(hit_one, live) == "ok" and horde._state[hit_one] != Horde.STATE_DOWNED, _state_of(hit_one, live) if hit_one != -1 else "non trovato")


# --- Le pose --------------------------------------------------------------------

# Lancia di continuo la mossa k, coi nemici messi come nella prova.
func _run_pose(k: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var move: TechniqueData = _moves[k]
	_label.text = "%d. %s (%s)\n%s" % [k + 1, move.display_name, _live[k].type.display_name, TechniqueInfo.describe(move)]
	var origin: Vector2 = _caster()
	var places: PackedVector2Array = PackedVector2Array()
	if move.effect == TechniqueData.Effect.FLURRY:
		places = PackedVector2Array([Vector2(1.2, 0.0), Vector2(2.0, 0.5), Vector2(-1.0, 0.0)])
	else:
		var layout: Array = _layout(move)
		places.append_array(layout[0])
		places.append_array(layout[1])
	for p: Vector2 in places:
		_place(origin + p, KILL_DAMAGE)
	await _wait(POSE_FIRST)
	while true:
		_launch(k, origin)
		await _wait(POSE_EVERY)


# --- Aiuti ----------------------------------------------------------------------

# Dove sta il mostro che lancia: accanto al domatore.
func _caster() -> Vector2:
	var p: Vector3 = tamer.global_position
	return Vector2(p.x, p.z) + CASTER_OFFSET


# I nemici di prova per una mossa ad area, rispetto al mostro: [dentro, fuori].
func _layout(move: TechniqueData) -> Array:
	match move.shape:
		TechniqueData.Shape.CIRCLE:
			var c: Vector2 = CIRCLE_AT
			return [PackedVector2Array([c, c + Vector2(move.radius * 0.7, 0.0), c + Vector2(0.0, -move.radius * 0.6)]),
					PackedVector2Array([c + Vector2(move.radius + 1.0, 0.0), c + Vector2(0.0, move.radius + 1.0)])]
		TechniqueData.Shape.LINE:
			var length: float = move.attack_range
			return [PackedVector2Array([Vector2(length * 0.25, 0.0), Vector2(length * 0.55, 0.0), Vector2(length * 0.9, move.width * 0.25)]),
					PackedVector2Array([Vector2(length + 1.5, 0.0), Vector2(length * 0.5, move.width * 0.5 + 1.2)])]
		TechniqueData.Shape.CONE:
			var reach: float = move.attack_range
			var half: float = deg_to_rad(move.angle_degrees) * 0.5
			return [PackedVector2Array([Vector2(reach * 0.4, 0.0), Vector2.from_angle(half * 0.6) * reach * 0.75, Vector2.from_angle(-half * 0.5) * reach * 0.5]),
					PackedVector2Array([Vector2(reach + 1.2, 0.0), Vector2.from_angle(half + 0.6) * reach * 0.6, Vector2(-1.5, 0.0)])]
	# Senza mira: un cerchio attorno al mostro.
	var r: float = move.radius
	return [PackedVector2Array([Vector2(r * 0.5, 0.0), Vector2(0.0, -r * 0.8), Vector2(-r * 0.6, r * 0.3)]),
			PackedVector2Array([Vector2(r + 1.0, 0.0), Vector2(0.0, r + 1.0)])]


# Lancia la copia k dal punto origin verso destra, come la squadra: prima
# l'effetto a schermo, poi il combattimento.
func _launch(k: int, origin: Vector2) -> void:
	var live: TechniqueData = _live[k]
	var a: Vector2 = origin
	var b: Vector2 = origin
	match live.shape:
		TechniqueData.Shape.CIRCLE:
			a = origin + CIRCLE_AT
			b = a
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			b = origin + AIM * live.attack_range
	attack_effects.on_technique_launched(k, live, origin, a, b)
	combat.on_technique_launched(k, live, origin, a, b)


# Le misure del colpo di lancio contro i dati.
func _check_shape(tag: String, live: TechniqueData, origin: Vector2, launch: Array) -> void:
	var shape: TechniqueData.Shape = launch[0]
	var a: Vector2 = launch[1]
	var b: Vector2 = launch[2]
	var size: float = launch[3]
	match live.shape:
		TechniqueData.Shape.CIRCLE:
			_check(tag, "cerchio di raggio %s a %s dal mostro (gittata %s)" % [_num(live.radius), _num(CIRCLE_AT.length()), _num(live.attack_range)], shape == TechniqueData.Shape.CIRCLE and absf(size - live.radius) <= SIZE_TOLERANCE and a.distance_to(origin + CIRCLE_AT) <= SIZE_TOLERANCE and CIRCLE_AT.length() <= live.attack_range, "%d, %s" % [shape, _num(size)])
		TechniqueData.Shape.LINE:
			_check(tag, "linea lunga %s e larga %s dal mostro" % [_num(live.attack_range), _num(live.width)], shape == TechniqueData.Shape.LINE and a.distance_to(origin) <= SIZE_TOLERANCE and absf(a.distance_to(b) - live.attack_range) <= SIZE_TOLERANCE and absf(size - live.width) <= SIZE_TOLERANCE, "%d, %s, %s" % [shape, _num(a.distance_to(b)), _num(size)])
		TechniqueData.Shape.CONE:
			_check(tag, "cono lungo %s, aperto %s gradi, dal mostro" % [_num(live.attack_range), _num(live.angle_degrees)], shape == TechniqueData.Shape.CONE and a.distance_to(origin) <= SIZE_TOLERANCE and absf(a.distance_to(b) - live.attack_range) <= SIZE_TOLERANCE and absf(size - live.angle_degrees) <= SIZE_TOLERANCE, "%d, %s, %s" % [shape, _num(a.distance_to(b)), _num(size)])
		_:
			_check(tag, "senza mira: cerchio di raggio %s attorno al mostro" % _num(live.radius), shape == TechniqueData.Shape.CIRCLE and a.distance_to(origin) <= SIZE_TOLERANCE and absf(size - live.radius) <= SIZE_TOLERANCE, "%d, %s" % [shape, _num(size)])


# Se il nemico i ha lo stato atteso dalla copia live (e nient'altro): "ok" o
# cosa ha.
func _state_of(i: int, live: TechniqueData) -> String:
	if i == -1:
		return "non trovato"
	var status: int = horde._status[i]
	var k: int = _live.find(live)
	match STATES[k]:
		TypeData.ElementState.BURN:
			var ok: bool = status == Horde.STATUS_BURN and is_equal_approx(horde._burn_dps[i], live.burn_damage_per_second) and is_equal_approx(horde._burn_left[i], live.burn_seconds)
			return "ok" if ok else "stati %d, brucia %s/s per %s s" % [status, _num(horde._burn_dps[i]), _num(horde._burn_left[i])]
		TypeData.ElementState.SLOW:
			var ok: bool = status == Horde.STATUS_SLOW and is_equal_approx(horde._slow_factor[i], 1.0 - live.slow_fraction) and is_equal_approx(horde._slow_left[i], live.slow_seconds)
			return "ok" if ok else "stati %d, velocità x%s per %s s" % [status, _num(horde._slow_factor[i]), _num(horde._slow_left[i])]
		TypeData.ElementState.UNBALANCED:
			# I numeri della Terra (la mossa non ne ha di suoi); entro un frame lungo.
			var seconds: float = live.unbalance_seconds if live.unbalance_seconds > 0.0 else live.type.state_seconds
			var ok: bool = status == Horde.STATUS_UNBALANCED and horde._unbalance_left[i] <= seconds + 0.0001 and horde._unbalance_left[i] >= seconds - 1.0
			return "ok" if ok else "stati %d, sbilanciato per %s s" % [status, _num(horde._unbalance_left[i])]
	return "ok" if status == 0 else "stati %d" % status


func _state_name(state: TypeData.ElementState) -> String:
	match state:
		TypeData.ElementState.BURN:
			return "bruciatura"
		TypeData.ElementState.SLOW:
			return "rallentato"
		TypeData.ElementState.UNBALANCED:
			return "sbilanciato"
	return "nessuno"


# L'elemento che il colpo deve avere: per le mosse del corpo quello degli
# artigli della talpa, per le altre quello del file.
func _expected_type(move: TechniqueData) -> TypeData:
	if move.move_kind == TechniqueData.MoveKind.BODY:
		return _talpa.body_part_type(0, move.body_part)
	return move.type


# Gli effetti a volume che il lancio di una mossa deve chiedere.
func _expected_volumes(move: TechniqueData) -> Array[VfxVolume]:
	var config: AttackEffectsConfig = attack_effects.config
	if move.vfx_sheet != null:
		return [_library_volume(move.vfx_sheet)]
	match move.shape:
		TechniqueData.Shape.LINE:
			return [config.beam_volume]
		TechniqueData.Shape.CONE:
			return [config.waves_volume if move.vfx == TechniqueData.Vfx.WAVES else config.sweep_volume]
	var list: Array[VfxVolume] = []
	# Il colpo di lancio sul cerchio (l'area che resta parte con uno scoppio).
	var launch: TechniqueData.Vfx = move.vfx
	if move.effect == TechniqueData.Effect.DAMAGE_AND_BURN:
		launch = TechniqueData.Vfx.BURST
	match launch:
		TechniqueData.Vfx.BURST:
			list.append(config.blast_volume)
		TechniqueData.Vfx.CRACKS:
			list.append(config.mist_volume)
		_:
			list.append(config.slam_volume)
	# L'area che resta a terra: polvere (CRACKS).
	if move.effect == TechniqueData.Effect.DAMAGE_AND_BURN and move.vfx == TechniqueData.Vfx.CRACKS:
		list.append(config.mist_volume)
	return list


func _expected_volumes_all() -> Array[VfxVolume]:
	var all: Array[VfxVolume] = []
	for move: TechniqueData in _moves:
		for volume: VfxVolume in _expected_volumes(move):
			if volume != null and not all.has(volume):
				all.append(volume)
	return all


# L'effetto a volume di un foglio della libreria (null se non ce l'ha).
func _library_volume(sheet: VfxSheet) -> VfxVolume:
	var config: AttackEffectsConfig = attack_effects.config
	var k: int = config.library.find(sheet)
	return config.library_volumes[k] if k >= 0 and k < config.library_volumes.size() else null


# Le righe delle liste dei mostri (gruppo d'inizio, livello, obiettivo), per nome.
func _listed_rows() -> Dictionary:
	var rows: Dictionary = {}
	for file: String in DirAccess.get_files_at(MONSTERS_DIR):
		if not file.ends_with(".tres"):
			continue
		var data: MonsterData = load(MONSTERS_DIR + file) as MonsterData
		if data == null:
			continue
		var entries: Array[MoveEntry] = []
		entries.append_array(data.start_moves)
		entries.append_array(data.level_moves)
		entries.append_array(data.goal_moves)
		for entry: MoveEntry in entries:
			var list: Array = rows.get(entry.planned_name, [])
			list.append(entry)
			rows[entry.planned_name] = list
	return rows


# Toglie tutti i nemici e aspetta che l'orda li porti via; si aspetta anche
# che finiscano le aree a terra delle prove prima.
func _clear_field() -> void:
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	kill.can_react = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _caster(), _caster(), CLEAR_RADIUS, kill)
	await get_tree().process_frame
	await get_tree().process_frame


# Un nemico di prova fermo in at, con quella vita.
func _place(at: Vector2, hp: float) -> void:
	horde.spawn(1, 0)
	var i: int = horde._count - 1
	horde._pos[i] = at
	horde._knock[i] = Vector2.ZERO
	horde._pin_left[i] = INF
	horde._hp[i] = hp


# Il nemico vivo messo in at (-1 se non c'è).
func _find(at: Vector2) -> int:
	for i: int in horde._count:
		if horde._hp[i] > 0.0 and horde._pos[i].distance_to(at) <= FIND_TOLERANCE:
			return i
	return -1


# La vita del nemico messo in at (0 se è morto o non c'è).
func _hp_at(at: Vector2) -> float:
	var i: int = _find(at)
	return horde._hp[i] if i != -1 else 0.0


func _hps(origin: Vector2, points: PackedVector2Array) -> PackedFloat32Array:
	var list: PackedFloat32Array = PackedFloat32Array()
	for p: Vector2 in points:
		list.append(_hp_at(origin + p))
	return list


func _begin_capture() -> void:
	_areas.clear()
	_grounds.clear()
	_shown.clear()
	_volumes.clear()
	_capturing = true


# Aspetta seconds secondi di gioco (il tempo del gioco qui è quello vero).
func _wait(seconds: float) -> void:
	var until: float = _game_time + seconds
	while _game_time < until:
		await get_tree().process_frame


func _make_marker() -> void:
	# Un segno dove sta il mostro che lancia (la prova non ha la squadra).
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.35
	mesh.bottom_radius = 0.35
	mesh.height = 0.6
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.95, 0.85, 0.4)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	_marker = MeshInstance3D.new()
	_marker.mesh = mesh
	add_child(_marker)


func _finish() -> void:
	if _failures.is_empty():
		print("Mosse d'inizio (parte a): tutto come previsto (%d controlli)." % _checks)
		_label.text = "Mosse d'inizio (parte a): tutto come previsto (%d controlli)" % _checks
	else:
		print("Mosse d'inizio (parte a): %d controlli su %d non vanno:" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - " + failure)
		_label.text = "Mosse d'inizio (parte a): %d controlli non vanno" % _failures.size()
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


func _hp_list(hps: PackedFloat32Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for hp: float in hps:
		parts.append(_num(hp))
	return "vita " + ", ".join(parts)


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


func _on_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, _color: Color, _vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void:
	if _capturing:
		_shown.append([shape, a, b, size])


func _on_volume(volume: VfxVolume, _at: Vector2, _size: float, _color: Color, _seconds: float, _follow: bool, _delay: float, _direction: Vector2, _across: float) -> void:
	if _capturing:
		_volumes.append(volume)
