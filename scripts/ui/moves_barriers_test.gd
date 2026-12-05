extends CanvasLayer
## Scena di prova del passo M23 delle mosse: le barriere, Rampart e Hedgehog
## (scenes/tests/test_moves_barriers.tscn). Niente squadra: la prova fa da
## squadra (il mostro che lancia sta al posto 0, fermo dove dice lei).
## Niente al caso: nemici messi a mano (che camminano verso il domatore, o
## fermi quando serve), gli altri tolti.
##
## 1. I dati: genere, gesto Barriera dell'elemento, stato, la riga della
##    lista (talpa a livello 12, tartaruga nel gruppo d'inizio), la
##    descrizione, le 3 alterazioni di ognuna nel gioco; Hedgehog senza più
##    terrore né area che resta.
## 2. Rampart: il muro di traverso alla mira; il colpo di lancio su chi è
##    sotto, che esce spinto dalla sua parte; i nemici si fermano davanti e
##    lo colpiscono (la vita cala dei loro colpi), chi non lo trova sulla
##    strada ci gira attorno; quando la vita finisce si rompe e passano.
##    Scade col tempo; disegno (BarrierView) ed effetti a schermo.
## 3. Spinte e risucchi si fermano contro il muro; un élite si ferma e lo
##    colpisce come gli altri, più forte.
## 4. Hedgehog: l'anello attorno al mostro resta dove nasce, chi è dentro
##    esce spinto, chi arriva si ferma e lo colpisce e prende danno e
##    armatura rotta a ogni colpo; niente terrore.
## 5. Le alterazioni, prima e dopo: cambiano quello che dicono e niente
##    altro (Forma di Rampart: anello; Scambio di Rampart: muro doppio, metà
##    vita; Finale: scoppia rompendosi, non scadendo; Scambio di Hedgehog:
##    spine doppie, metà vita; Stato più forte: armatura rotta doppia).
## 6. Il tempo a frame con 300 nemici contro 4 muri e 2 anelli.
## Alla fine: "Barriere: tutto come previsto (N controlli)." Con
## -- --quit-at-end si chiude da sola; -- --pose=N (1-4) per guardare:
## 1 Rampart, 2 Hedgehog, 3 Rampart ad anello, 4 il muro che scoppia.

const RAMPART: TechniqueData = preload("res://data/moves/earth/rampart.tres")
const HEDGEHOG: TechniqueData = preload("res://data/moves/metal/hedgehog.tres")
## Passo M21: l'onda che spinge (per provarla contro il muro).
const ROGUE_WAVE: TechniqueData = preload("res://data/moves/water/rogue_wave.tres")
const TALPA: MonsterData = preload("res://data/monsters/talpa_geode.tres")
const TARTARUGA: MonsterData = preload("res://data/monsters/tartaruga_cyborg.tres")
const ALTERATIONS: MoveAlterationsConfig = preload("res://data/config/move_alterations.tres")
## Le alterazioni nel gioco di ognuna (MOSSE.md, "Le alterazioni proprie").
const EXPECTED_ALTERATIONS: Dictionary = {
	"Rampart": ["barrier_shape", "barrier_finale", "rampart_trade"],
	"Hedgehog": ["barrier_finale", "hedgehog_trade", "hedgehog_stronger"],
}
## Il muro: il mostro mira verso destra, il muro nasce a WALL_AT dal domatore.
const WALL_CASTER: Vector2 = Vector2(-1.0, 0.0)
const WALL_AT: Vector2 = Vector2(4.0, 0.0)
## L'anello: il mostro sta qui rispetto al domatore.
const RING_CASTER: Vector2 = Vector2(-6.0, 0.0)
## Il raggio dei nemici di prova (nei dati della scena) e i loro colpi.
const ENEMY_RADIUS: float = 0.4
## La specie dell'élite di prova (nei dati della scena).
const ELITE_KIND: int = 1
const ENEMY_HP: float = 1000.0
const ENEMY_BLOW: float = 5.0
const TAMER_HP: int = 1000000
const NUMBER_TOLERANCE: float = 0.001
## Quanto un nemico fermo davanti alla barriera può stare lontano dal contatto.
const CONTACT_TOLERANCE: float = 0.08
const FIND_TOLERANCE: float = 0.05
## Vita corta per le prove che aspettano la rottura (le prove del Finale).
const SHORT_LIFE: float = 10.0
const SHORT_SECONDS: float = 1.0
const WAIT_LIMIT: float = 12.0
const KILL_DAMAGE: float = 1.0e9
const CLEAR_RADIUS: float = 200.0
## Il tempo a frame: nemici, misure, quanto possono costare in più le barriere.
const PERF_ENEMIES: int = 300
const PERF_GATHER: float = 2.5
const PERF_ROUNDS: int = 15
const PERF_BLOCKS: int = 6
const PERF_MAX_EXTRA_MS: float = 1.0
## Le pose: ogni quanto si rilancia.
const POSE_EVERY: float = 6.0

@export var horde: Horde
@export var combat: CombatSystem
@export var attack_effects: AttackEffects
@export var volume_effects: VolumeEffects
@export var barrier_view: BarrierView
@export var tamer: Tamer

var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _quit_at_end: bool = false
var _pose: int = 0
var _label: Label
var _marker: MeshInstance3D
var _game_time: float = 0.0
var _caster_at: Vector2 = Vector2.ZERO

var _capturing: bool = false
var _areas: Array = []  # [forma, a, b, misura, colpo]
var _shown: Array = []  # [forma, a, b, misura, variante]
var _volumes: Array[VfxVolume] = []
var _barriers: Array[BarrierInfo] = []  # l'ultimo elenco del combattimento
var _raised: Array[BarrierInfo] = []  # le barriere nate, in ordine
var _fallen: Array = []  # [id, rotta]
var _struck: Dictionary = {}  # id -> danno preso in tutto
var _terrified: int = 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = clampi(arg.trim_prefix("--pose=").to_int(), 0, 4)
	combat.area_damage_requested.connect(_on_area)
	combat.hit_area_shown.connect(_on_shown)
	combat.barriers_changed.connect(_on_barriers)
	combat.barrier_fallen.connect(func(id: int, broken: bool) -> void: _fallen.append([id, broken]))
	horde.barriers_struck.connect(_on_struck)
	horde.enemies_terrified.connect(func(count: int, _source: int) -> void: _terrified += count)
	attack_effects.volume_requested.connect(_on_volume)
	# Il domatore non deve morire: i nemici di prova lo colpiscono.
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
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
		_run_pose(_pose)
	else:
		_run()


func _process(delta: float) -> void:
	_game_time += delta
	if _marker != null:
		_marker.global_position = Vector3(_caster_at.x, 0.3, _caster_at.y)
	combat.on_monster_positions_changed(PackedVector2Array([_caster_at]))
	if tamer.hp * 2 < TAMER_HP:
		tamer.on_heal_requested(1.0)


# --- Le prove -------------------------------------------------------------------

func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	combat.on_techniques_ready([_live(RAMPART)] as Array[TechniqueData], [TALPA] as Array[MonsterData], PackedInt32Array([0]))
	_check_data()
	_label.text = "Rampart"
	await _test_wall()
	await _test_wall_expires()
	await _test_push_and_pull()
	await _test_elite()
	_label.text = "Hedgehog"
	await _test_ring()
	_label.text = "Alterazioni"
	await _test_wall_becomes_ring()
	await _test_wall_trade()
	await _test_finale(RAMPART)
	await _test_finale(HEDGEHOG)
	await _test_hedgehog_trade()
	await _test_hedgehog_stronger()
	_label.text = "Tempo a frame"
	await _test_time()
	_finish()


# 1. I dati.
func _check_data() -> void:
	var rows: Array = [
		[RAMPART, TALPA, "earth", TypeData.ElementState.UNBALANCED],
		[HEDGEHOG, TARTARUGA, "metal", TypeData.ElementState.ARMOR_BROKEN],
	]
	for row: Array in rows:
		var move: TechniqueData = row[0]
		var tag: String = move.display_name
		_check(tag, "catalogo dell'elemento, gesto Barriera dell'elemento, file in %s/" % row[2], move.move_kind == TechniqueData.MoveKind.ELEMENT and move.gesture == TechniqueData.Gesture.BARRIER and move.type.gestures.has(move.gesture) and move.resource_path.get_base_dir().ends_with("/" + String(row[2])), "")
		_check(tag, "lascia lo stato del suo elemento", move.element_state() == row[3], "")
		_check(tag, "è una barriera: vita %s, dura %s s, spessa %s" % [_num(move.barrier_life), _num(move.duration), _num(move.barrier_thickness)], move.barrier_life > 0.0 and move.duration > 0.0 and move.barrier_thickness > 0.0, "")
		var entry: MoveEntry = _row_of(row[1], move.display_name)
		var where_ok: bool = entry != null and entry.move == move
		if move == RAMPART:
			where_ok = where_ok and entry.level == 12
		_check(tag, "la riga della lista di %s è collegata al file" % (row[1] as MonsterData).display_name, where_ok, "")
		var text: String = TechniqueInfo.describe(move)
		_check(tag, "la descrizione: \"%s\"" % text, text.contains("che ferma i nemici") and text.contains("vita %s" % _num(move.barrier_life)), "")
		var options: Array[MoveAlterationData] = _rules().alteration_options_for(move, {})
		var names: PackedStringArray = PackedStringArray()
		for alteration: MoveAlterationData in options:
			names.append(String(alteration.id))
		_check(tag, "le sue 3 alterazioni nel gioco: %s" % ", ".join(names), names == PackedStringArray(EXPECTED_ALTERATIONS[tag]), "")
	_check("Rampart", "un muro (non un anello), mirato su un cerchio", not RAMPART.barrier_ring and RAMPART.shape == TechniqueData.Shape.CIRCLE and RAMPART.attack_range > 0.0, "")
	_check("Hedgehog", "un anello senza mira attorno al mostro, che ferisce chi lo colpisce", HEDGEHOG.barrier_ring and HEDGEHOG.shape == TechniqueData.Shape.NO_AIM and HEDGEHOG.barrier_thorns > 0.0, "")
	_check("Hedgehog", "niente più terrore quando uccide né area che punge (Davide, 2026-12-03)", HEDGEHOG.kill_terror_seconds == 0.0 and HEDGEHOG.kill_terror_radius == 0.0 and HEDGEHOG.damage_per_second == 0.0 and HEDGEHOG.effect != TechniqueData.Effect.DAMAGE_AND_BURN, "")
	var duration: MoveUpgradeData = _rules().kind(&"duration")
	_check("Potenziamenti", "la carta Durata fa crescere anche la vita delle barriere", duration != null and duration.properties.has("barrier_life") and duration.applies_to(RAMPART) and duration.applies_to(HEDGEHOG), "")


# 2. Rampart: il muro.
func _test_wall() -> void:
	var tag: String = "Rampart"
	await _clear_field()
	var live: TechniqueData = _live(RAMPART)
	_caster_at = _tamer() + WALL_CASTER
	var t: Vector2 = _tamer()
	# Sotto il muro (esce spinto a destra), davanti (si fermano), di lato
	# (ci gira attorno), fuori dal colpo di lancio.
	var under: int = _place(t + Vector2(4.15, -1.0), false)
	var front_1: int = _place(t + Vector2(8.0, 0.0), false)
	var front_2: int = _place(t + Vector2(8.0, 1.2), false)
	var front_3: int = _place(t + Vector2(6.5, -1.5), false)
	var around: int = _place(t + Vector2(7.0, 7.0), false)
	_begin_capture()
	var info: BarrierInfo = _launch(live, _caster_at, t + WALL_AT)
	if info == null:
		_check(tag, "nasce", false, "")
		return
	var ends: PackedVector2Array = info.ends()
	_check(tag, "il muro nasce nel punto mirato, di traverso alla mira (come una T), lungo %s e spesso %s" % [_num(live.radius * 2.0), _num(live.barrier_thickness)], not info.ring and info.center.distance_to(t + WALL_AT) < NUMBER_TOLERANCE and absf(info.direction.dot(Vector2.RIGHT)) < NUMBER_TOLERANCE and absf(ends[0].distance_to(ends[1]) - live.radius * 2.0) < NUMBER_TOLERANCE and is_equal_approx(info.thickness, live.barrier_thickness), "")
	var launch: Array = _technique_areas(live)
	_check(tag, "il colpo di lancio è il muro stesso (una striscia lunga quanto il muro), della Terra, fa reagire", launch.size() == 1 and launch[0][0] == TechniqueData.Shape.LINE and (launch[0][1] as Vector2).distance_to(ends[0]) < NUMBER_TOLERANCE and (launch[0][2] as Vector2).distance_to(ends[1]) < NUMBER_TOLERANCE and (launch[0][4] as AttackInfo).can_react and (launch[0][4] as AttackInfo).attack_type == live.type, str(launch.size()))
	_check(tag, "chi è sotto prende %s e lo sbilanciato; gli altri niente" % _num(live.damage), absf(ENEMY_HP - horde._hp[under] - live.damage) < NUMBER_TOLERANCE and horde._status[under] & Horde.STATUS_UNBALANCED != 0 and is_equal_approx(horde._hp[front_1], ENEMY_HP) and is_equal_approx(horde._hp[front_3], ENEMY_HP) and horde._status[front_3] == 0, "")
	await get_tree().process_frame
	_check(tag, "a schermo: la polvere lungo il muro, nell'elenco degli effetti a volume", _volumes.has(attack_effects.config.mist_volume) and volume_effects.config.volumes.has(attack_effects.config.mist_volume), _volume_names())
	var pieces: int = ceili(live.radius * 2.0 / barrier_view.config.spacing)
	_check(tag, "BarrierView: %d pezzi in piedi lungo il muro" % pieces, barrier_view.standing_pieces_of(info.id) == pieces, "%d" % barrier_view.standing_pieces_of(info.id))
	_check(tag, "l'orda conosce la barriera", horde.barrier_ids() == PackedInt32Array([info.id]), str(horde.barrier_ids()))
	await _wait(0.3)
	var contact_x: float = t.x + WALL_AT.x + live.barrier_thickness * 0.5 + ENEMY_RADIUS
	_check(tag, "chi era sotto esce spinto dalla sua parte (fino a x %.2f)" % contact_x, horde._pos[under].x >= contact_x - CONTACT_TOLERANCE, "x %.2f" % horde._pos[under].x)
	# I nemici camminano verso il domatore: si fermano davanti e lo colpiscono.
	var blocked: Array[int] = [under, front_1, front_2, front_3]
	var leftmost: float = INF
	var around_blocked: bool = false
	var waited: float = 0.0
	var mid_ok: bool = false
	var mid_text: String = ""
	while waited < 3.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		for i: int in blocked:
			leftmost = minf(leftmost, horde._pos[i].x)
		around_blocked = around_blocked or horde._bar_blocked[around] != -1
		if not mid_ok and waited > 2.4:
			var life: float = combat.barrier_life(info.id)
			var taken: float = float(_struck.get(info.id, 0.0))
			mid_ok = taken > 0.0 and absf(live.barrier_life - taken - life) < NUMBER_TOLERANCE and is_equal_approx(fmod(taken, ENEMY_BLOW), 0.0)
			mid_text = "vita %.1f, colpi presi %.1f" % [life, taken]
	_check(tag, "i 4 nemici davanti al muro si fermano a contatto e non passano (x minima %.2f, contatto %.2f)" % [leftmost, contact_x], leftmost >= contact_x - CONTACT_TOLERANCE and leftmost <= contact_x + 0.5, "")
	var standing_ok: bool = true
	for i: int in blocked:
		standing_ok = standing_ok and absf(horde._pos[i].x - contact_x) <= CONTACT_TOLERANCE
	_check(tag, "fermi davanti al muro (velocità zero), non scivolano via di lato", standing_ok and horde._vel[front_1] == Vector2.ZERO, "x %.2f, %.2f, %.2f, %.2f" % [horde._pos[under].x, horde._pos[front_1].x, horde._pos[front_2].x, horde._pos[front_3].x])
	_check(tag, "lo colpiscono: la vita cala di %s a colpo (come farebbero al domatore)" % _num(ENEMY_BLOW), mid_ok, mid_text)
	_check(tag, "chi non lo trova sulla strada non si ferma e lo passa di lato", not around_blocked and horde._pos[around].x < t.x + WALL_AT.x, "x %.2f" % horde._pos[around].x)
	_check(tag, "colpi dal muro solo al lancio (non è un'area che punge)", _technique_areas(live).size() == 1, "")
	# Finché la vita non finisce; poi si rompe e passano.
	waited = 0.0
	while waited < WAIT_LIMIT and not _fell(info.id):
		await get_tree().process_frame
		waited += get_process_delta_time()
	_check(tag, "si rompe quando i colpi ne finiscono la vita (%s), prima di scadere" % _num(live.barrier_life), _fell(info.id) and _fell_broken(info.id) and float(_struck.get(info.id, 0.0)) >= live.barrier_life, "colpi presi %.1f" % float(_struck.get(info.id, 0.0)))
	_check(tag, "rotto senza il Finale: nessuno scoppio", _technique_areas(live).size() == 1, "")
	await get_tree().process_frame
	_check(tag, "l'orda non lo conosce più, e i pezzi si ritirano", horde.barrier_ids().is_empty() and barrier_view.standing_pieces_of(info.id) == 0, "")
	await _wait(0.6)
	_check(tag, "i nemici ripartono e passano", horde._pos[front_1].x < contact_x - 0.5, "x %.2f" % horde._pos[front_1].x)
	_check(tag, "spariti i pezzi a schermo", barrier_view.piece_count() == 0, "%d" % barrier_view.piece_count())
	_capturing = false


# 2b. Senza nemici il muro scade col tempo: niente scoppio, anche col Finale.
func _test_wall_expires() -> void:
	var tag: String = "Rampart"
	await _clear_field()
	var live: TechniqueData = _live(RAMPART, [&"barrier_finale"])
	live.duration = SHORT_SECONDS
	_caster_at = _tamer() + WALL_CASTER
	_begin_capture()
	var info: BarrierInfo = _launch(live, _caster_at, _tamer() + WALL_AT)
	await _wait(SHORT_SECONDS * 0.5)
	_check(tag, "a metà durata c'è ancora", info != null and not _fell(info.id) and horde.barrier_ids().size() == 1, "")
	await _wait(SHORT_SECONDS * 0.5 + 0.2)
	_check(tag, "dopo %s s scade (non rotto)" % _num(SHORT_SECONDS), info != null and _fell(info.id) and not _fell_broken(info.id) and horde.barrier_ids().is_empty(), str(_fallen))
	_check(tag, "scaduto, anche col Finale non scoppia", _technique_areas(live).size() == 1, "%d colpi" % _technique_areas(live).size())
	_capturing = false


# 3. Spinte e risucchi si fermano contro il muro.
func _test_push_and_pull() -> void:
	var tag: String = "Spinte e risucchi"
	await _clear_field()
	var live: TechniqueData = _live(RAMPART)
	live.barrier_life = 100000.0
	_caster_at = _tamer() + WALL_CASTER
	var t: Vector2 = _tamer()
	var pushed: int = _place(t + Vector2(6.0, 0.0), false)
	var pulled: int = _place(t + Vector2(7.0, 3.5), false)
	# Storditi: non camminano da soli.
	horde._apply_statuses(pushed, 0.0, 0.0, 100.0)
	horde._apply_statuses(pulled, 0.0, 0.0, 100.0)
	var info: BarrierInfo = _launch(live, _caster_at, t + WALL_AT)
	var contact_x: float = t.x + WALL_AT.x + live.barrier_thickness * 0.5 + ENEMY_RADIUS
	await get_tree().process_frame
	var push: AttackInfo = AttackInfo.new(0.0, null, false)
	push.leaves_mark = false
	push.knockback = 5.0
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, t + Vector2(9.5, 0.0), t + Vector2(9.5, 0.0), 3.6, push)
	await _wait(0.6)
	_check(tag, "un nemico spinto contro il muro (di 5) si ferma lì e non lo attraversa", absf(horde._pos[pushed].x - contact_x) <= CONTACT_TOLERANCE and horde._knock[pushed] == Vector2.ZERO, "x %.2f, contatto %.2f" % [horde._pos[pushed].x, contact_x])
	horde.on_vortex_changed(true, t + Vector2(1.0, 0.0), 8.0, 4.0, 0, null)
	await _wait(1.5)
	_check(tag, "un nemico trascinato da un gorgo dall'altra parte si ferma contro il muro", absf(horde._pos[pulled].x - contact_x) <= CONTACT_TOLERANCE, "x %.2f" % horde._pos[pulled].x)
	_check(tag, "spinto e trascinato non lo colpiscono (non camminano)", float(_struck.get(info.id, 0.0)) == 0.0 if info != null else false, "")
	horde.on_vortex_changed(false, t, 0.0, 0.0, 0, null)
	# Rogue Wave (passo M21) dalla parte del domatore: l'onda passa il muro
	# (i colpi lo attraversano), il nemico spinto si ferma contro.
	var wave: TechniqueData = _live(ROGUE_WAVE)
	var near_side: int = _place(t + Vector2(2.5, 0.0), false)
	var beyond: int = _place(t + WALL_AT + Vector2(1.0, 1.5), true)
	horde._apply_statuses(near_side, 0.0, 0.0, 100.0)
	await get_tree().process_frame
	var hp_beyond: float = horde._hp[beyond]
	combat.on_technique_launched(0, wave, _caster_at, _caster_at, _caster_at + Vector2.RIGHT * wave.attack_range)
	await _wait(0.6)
	var near_x: float = t.x + WALL_AT.x - live.barrier_thickness * 0.5 - ENEMY_RADIUS
	_check(tag, "Rogue Wave: il nemico spinto verso il muro dall'altra parte si ferma contro (x %.2f, contatto %.2f)" % [horde._pos[near_side].x, near_x], absf(horde._pos[near_side].x - near_x) <= CONTACT_TOLERANCE, "")
	_check(tag, "Rogue Wave: l'onda passa il muro e colpisce chi c'è dietro", horde._hp[beyond] < hp_beyond, "%.1f → %.1f" % [hp_beyond, horde._hp[beyond]])


# 3b. Élite e boss come l'orda: si fermano e la colpiscono; colpendo più
# forte, la consumano prima.
func _test_elite() -> void:
	var tag: String = "Élite"
	await _clear_field()
	var live: TechniqueData = _live(RAMPART)
	live.barrier_life = 100000.0
	var t: Vector2 = _tamer()
	_caster_at = t + WALL_CASTER
	var info: BarrierInfo = _launch(live, _caster_at, t + WALL_AT)
	var kind: EnemyData = horde.enemy_types[ELITE_KIND]
	horde.on_elite_requested(kind)
	var i: int = horde._count - 1
	horde._pos[i] = t + Vector2(8.0, 0.0)
	horde._knock[i] = Vector2.ZERO
	await _wait(3.2)
	var contact_x: float = t.x + WALL_AT.x + live.barrier_thickness * 0.5 + kind.radius
	var taken: float = float(_struck.get(info.id, 0.0)) if info != null else 0.0
	_check(tag, "un élite si ferma davanti al muro (x %.2f, contatto %.2f)" % [horde._pos[i].x, contact_x], horde._elite_id[i] >= 0 and absf(horde._pos[i].x - contact_x) <= CONTACT_TOLERANCE, "")
	_check(tag, "e lo colpisce coi suoi colpi più forti (%s a colpo)" % _num(kind.attack_damage), taken >= kind.attack_damage and is_equal_approx(fmod(taken, kind.attack_damage), 0.0), "colpi presi %.1f" % taken)


# 4. Hedgehog: l'anello attorno al mostro.
func _test_ring() -> void:
	var tag: String = "Hedgehog"
	await _clear_field()
	var live: TechniqueData = _live(HEDGEHOG)
	live.barrier_life = 100000.0
	var t: Vector2 = _tamer()
	var m: Vector2 = t + RING_CASTER
	_caster_at = m
	var inside_1: int = _place(m + Vector2(0.8, 0.3), false)
	var inside_2: int = _place(m + Vector2(0.8, -0.3), false)
	var arriving: int = _place(m + Vector2(-6.0, 0.0), false)
	var far: int = _place(m + Vector2(0.0, 8.0), false)
	_terrified = 0
	_begin_capture()
	var info: BarrierInfo = _launch(live, m, m)
	if info == null:
		_check(tag, "nasce", false, "")
		return
	var outer: float = live.radius + live.barrier_thickness * 0.5 + ENEMY_RADIUS
	_check(tag, "l'anello nasce attorno al mostro (raggio %s, spesso %s)" % [_num(live.radius), _num(live.barrier_thickness)], info.ring and info.center.distance_to(m) < NUMBER_TOLERANCE and is_equal_approx(info.radius, live.radius) and info.thorns != null, "")
	var launch: Array = _technique_areas(live)
	_check(tag, "il colpo di lancio: il cerchio dentro l'anello, del Metallo, fa reagire", launch.size() == 1 and launch[0][0] == TechniqueData.Shape.CIRCLE and is_equal_approx(launch[0][3], live.radius + live.barrier_thickness * 0.5) and (launch[0][4] as AttackInfo).can_react, "")
	var armor_ok: bool = horde._status[inside_1] & Horde.STATUS_ARMOR_BROKEN != 0 and is_equal_approx(horde._armor_bonus[inside_1], live.type.state_amount)
	_check(tag, "chi è dentro prende %s e l'armatura rotta; chi è lontano niente" % _num(live.damage), absf(ENEMY_HP - horde._hp[inside_1] - live.damage) < NUMBER_TOLERANCE and absf(ENEMY_HP - horde._hp[inside_2] - live.damage) < NUMBER_TOLERANCE and armor_ok and is_equal_approx(horde._hp[far], ENEMY_HP), "")
	await get_tree().process_frame
	_check(tag, "a schermo: gli spuntoni nell'anello, nell'elenco degli effetti a volume", _volumes.has(attack_effects.config.spikes_volume) and volume_effects.config.volumes.has(attack_effects.config.spikes_volume), _volume_names())
	var pieces: int = maxi(ceili(TAU * live.radius / barrier_view.config.spacing), 3)
	_check(tag, "BarrierView: %d pezzi in piedi attorno all'anello" % pieces, barrier_view.standing_pieces_of(info.id) == pieces, "%d" % barrier_view.standing_pieces_of(info.id))
	await _wait(0.4)
	_check(tag, "chi era dentro esce spinto fuori (oltre %.2f dal centro)" % outer, horde._pos[inside_1].distance_to(m) >= outer - CONTACT_TOLERANCE and horde._pos[inside_2].distance_to(m) >= outer - CONTACT_TOLERANCE, "%.2f, %.2f" % [horde._pos[inside_1].distance_to(m), horde._pos[inside_2].distance_to(m)])
	# Resta dove nasce, anche se il mostro va via.
	_caster_at = m + Vector2(-2.0, 6.0)
	var nearest: float = INF
	var waited: float = 0.0
	while waited < 4.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		for i: int in horde._count:
			if horde._hp[i] > 0.0:
				nearest = minf(nearest, horde._pos[i].distance_to(m))
	_check(tag, "resta dove è nato, anche se il mostro va via: nessuno ci entra (il più vicino a %.2f, contatto %.2f)" % [nearest, outer], nearest >= outer - CONTACT_TOLERANCE and horde.barrier_ids() == PackedInt32Array([info.id]), "")
	_check(tag, "chi arriva si ferma contro l'anello", absf(horde._pos[arriving].distance_to(m) - outer) <= CONTACT_TOLERANCE, "%.2f" % horde._pos[arriving].distance_to(m))
	var taken: float = float(_struck.get(info.id, 0.0))
	var blows: int = roundi(taken / ENEMY_BLOW)
	var lost: float = ENEMY_HP - horde._hp[arriving]
	# Il primo colpo di spine senza armatura, gli altri con l'armatura rotta.
	var expected: float = live.damage + live.damage * (1.0 + live.type.state_amount) * (blows - 1)
	_check(tag, "lo colpisce (%d colpi): a ogni colpo prende %s e l'armatura rotta (perso %.1f, atteso %.1f)" % [blows, _num(live.damage), lost, expected], blows >= 2 and absf(lost - expected) < 0.01 and horde._status[arriving] & Horde.STATUS_ARMOR_BROKEN != 0, "")
	_check(tag, "niente terrore", _terrified == 0, "%d terrorizzati" % _terrified)
	_capturing = false


# 5a. Forma di Rampart: il muro diventa un anello, nel punto mirato.
func _test_wall_becomes_ring() -> void:
	var tag: String = "Rampart, Forma"
	await _clear_field()
	var base: TechniqueData = _live(RAMPART)
	var live: TechniqueData = _live(RAMPART, [&"barrier_shape"])
	var t: Vector2 = _tamer()
	_caster_at = t + WALL_CASTER
	var center: Vector2 = t + WALL_AT + Vector2(3.0, 0.0)
	# Dentro (esce dalla parte del domatore e se ne va), e chi arriva da fuori.
	var inside: int = _place(center + Vector2(-0.5, 0.0), false)
	var arriving: int = _place(center + Vector2(7.0, 0.0), false)
	_begin_capture()
	var info: BarrierInfo = _launch(live, _caster_at, center)
	if info == null:
		_check(tag, "nasce", false, "")
		return
	_check(tag, "un anello nel punto mirato, di raggio %s (metà del muro); vita, durata e spessore come prima" % _num(live.radius), info.ring and info.center.distance_to(center) < NUMBER_TOLERANCE and is_equal_approx(info.radius, base.radius) and is_equal_approx(info.life, base.barrier_life) and is_equal_approx(info.seconds, base.duration) and is_equal_approx(info.thickness, base.barrier_thickness) and info.thorns == null, "")
	_check(tag, "cambia solo barrier_ring", _changed(base, live) == PackedStringArray(["barrier_ring"]), ", ".join(_changed(base, live)))
	var outer: float = live.radius + live.barrier_thickness * 0.5 + ENEMY_RADIUS
	await _wait(3.5)
	_check(tag, "chi era dentro esce spinto, chi arriva si ferma contro", horde._pos[inside].distance_to(center) >= outer - CONTACT_TOLERANCE and absf(horde._pos[arriving].distance_to(center) - outer) <= CONTACT_TOLERANCE, "%.2f, %.2f" % [horde._pos[inside].distance_to(center), horde._pos[arriving].distance_to(center)])
	_capturing = false


# 5b. Scambio di Rampart: muro lungo il doppio, metà vita.
func _test_wall_trade() -> void:
	var tag: String = "Rampart, Scambio"
	await _clear_field()
	var base: TechniqueData = _live(RAMPART)
	var live: TechniqueData = _live(RAMPART, [&"rampart_trade"])
	var t: Vector2 = _tamer()
	_caster_at = t + WALL_CASTER
	# Oltre la fine del muro di prima, dentro quella del muro nuovo.
	var beyond: int = _place(t + WALL_AT + Vector2(0.1, base.radius + 1.5), true)
	_begin_capture()
	var info: BarrierInfo = _launch(live, _caster_at, t + WALL_AT)
	if info == null:
		_check(tag, "nasce", false, "")
		return
	_check(tag, "lungo %s invece di %s, con vita %s invece di %s; spessore e durata come prima" % [_num(info.half_length * 2.0), _num(base.radius * 2.0), _num(combat.barrier_life(info.id)), _num(base.barrier_life)], is_equal_approx(info.half_length, base.radius * 2.0) and is_equal_approx(combat.barrier_life(info.id), base.barrier_life * 0.5) and is_equal_approx(info.thickness, base.barrier_thickness) and is_equal_approx(info.seconds, base.duration), "")
	_check(tag, "cambiano solo il raggio e la vita", _changed(base, live) == PackedStringArray(["radius", "barrier_life"]), ", ".join(_changed(base, live)))
	_check(tag, "il colpo di lancio prende anche chi è oltre la fine del muro di prima", absf(ENEMY_HP - horde._hp[beyond] - live.damage) < NUMBER_TOLERANCE, "")
	_capturing = false


# 5c. Finale del gesto: quando i nemici la rompono scoppia su chi la colpiva.
# Senza il Finale niente scoppio. Vita corta per non aspettare.
func _test_finale(move: TechniqueData) -> void:
	for with: bool in [false, true]:
		var tag: String = "%s, Finale (%s)" % [move.display_name, "con" if with else "senza"]
		await _clear_field()
		var base: TechniqueData = _live(move)
		var live: TechniqueData = _live(move, [&"barrier_finale"] if with else [])
		if with:
			_check(tag, "cambiano solo i numeri dello scoppio", _changed(base, live) == PackedStringArray(["barrier_burst", "barrier_burst_reach"]), ", ".join(_changed(base, live)))
		live.barrier_life = SHORT_LIFE
		var t: Vector2 = _tamer()
		var ring: bool = move.barrier_ring
		var center: Vector2 = t + (RING_CASTER if ring else WALL_AT)
		_caster_at = center if ring else t + WALL_CASTER
		var hitter: int = _place(center + Vector2(-5.0 if ring else 2.5, 0.0), false)
		var far: int = _place(center + Vector2(0.0, 7.0), true)
		_begin_capture()
		var info: BarrierInfo = _launch(live, _caster_at, center)
		if info == null:
			_check(tag, "nasce", false, "")
			continue
		var hp_before: float = horde._hp[hitter]
		var waited: float = 0.0
		while waited < WAIT_LIMIT and not _fell(info.id):
			hp_before = horde._hp[hitter]
			await get_tree().process_frame
			waited += get_process_delta_time()
		var bursts: Array = _technique_areas(live).slice(1)
		if not with:
			_check(tag, "rotta dai nemici: nessuno scoppio", _fell_broken(info.id) and bursts.is_empty(), "%d colpi dopo il lancio" % bursts.size())
			continue
		var burst_ok: bool = _fell_broken(info.id) and bursts.size() == 1
		if burst_ok:
			var attack: AttackInfo = bursts[0][4]
			burst_ok = absf(attack.damage - live.damage * live.barrier_burst) < NUMBER_TOLERANCE and not attack.can_react and attack.technique == live
			if ring:
				burst_ok = burst_ok and bursts[0][0] == TechniqueData.Shape.CIRCLE and is_equal_approx(bursts[0][3], live.radius + live.barrier_thickness * 0.5 + live.barrier_burst_reach)
			else:
				burst_ok = burst_ok and bursts[0][0] == TechniqueData.Shape.LINE and is_equal_approx(bursts[0][3], live.barrier_thickness + live.barrier_burst_reach * 2.0)
		_check(tag, "rotta dai nemici scoppia: %s di danno (x%s), fino a %s dal bordo, senza reazioni" % [_num(live.damage * live.barrier_burst), _num(live.barrier_burst), _num(live.barrier_burst_reach)], burst_ok, "%d colpi dopo il lancio" % bursts.size())
		var lost: float = hp_before - horde._hp[hitter]
		_check(tag, "chi la colpiva prende lo scoppio (%.1f), chi era lontano niente" % lost, lost >= live.damage * live.barrier_burst - NUMBER_TOLERANCE and is_equal_approx(horde._hp[far], ENEMY_HP), "")
		_check(tag, "a schermo lo scoppio", _shown.size() == 1, "%d" % _shown.size())
		_capturing = false


# 5d. Scambio di Hedgehog: ferisce il doppio chi lo tocca, ma ha metà vita.
func _test_hedgehog_trade() -> void:
	var tag: String = "Hedgehog, Scambio"
	await _clear_field()
	var base: TechniqueData = _live(HEDGEHOG)
	var live: TechniqueData = _live(HEDGEHOG, [&"hedgehog_trade"])
	_check(tag, "cambiano solo le spine e la vita", _changed(base, live) == PackedStringArray(["barrier_life", "barrier_thorns"]), ", ".join(_changed(base, live)))
	var m: Vector2 = _tamer() + RING_CASTER
	_caster_at = m
	var arriving: int = _place(m + Vector2(-5.0, 0.0), false)
	var info: BarrierInfo = _launch(live, m, m)
	if info == null:
		_check(tag, "nasce", false, "")
		return
	_check(tag, "vita %s invece di %s; il colpo di lancio come prima" % [_num(combat.barrier_life(info.id)), _num(base.barrier_life)], is_equal_approx(combat.barrier_life(info.id), base.barrier_life * 0.5) and is_equal_approx(live.damage, base.damage), "")
	var waited: float = 0.0
	while waited < WAIT_LIMIT and float(_struck.get(info.id, 0.0)) <= 0.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	var lost: float = ENEMY_HP - horde._hp[arriving]
	_check(tag, "al primo colpo chi lo tocca prende %s invece di %s" % [_num(base.damage * 2.0), _num(base.damage)], absf(lost - base.damage * 2.0) < NUMBER_TOLERANCE, "perso %.2f" % lost)


# 5e. Stato più forte di Hedgehog: l'armatura rotta di chi lo tocca dura il doppio.
func _test_hedgehog_stronger() -> void:
	for with: bool in [false, true]:
		var tag: String = "Hedgehog, Stato più forte (%s)" % ("con" if with else "senza")
		await _clear_field()
		var base: TechniqueData = _live(HEDGEHOG)
		var live: TechniqueData = _live(HEDGEHOG, [&"hedgehog_stronger"] if with else [])
		var m: Vector2 = _tamer() + RING_CASTER
		_caster_at = m
		var arriving: int = _place(m + Vector2(-5.0, 0.0), false)
		var info: BarrierInfo = _launch(live, m, m)
		if info == null:
			_check(tag, "nasce", false, "")
			continue
		var seconds: float = base.type.state_seconds * (2.0 if with else 1.0)
		_check(tag, "le spine lasciano l'armatura rotta per %s s, forte come prima (+%d%%)" % [_num(seconds), roundi(base.type.state_amount * 100.0)], is_equal_approx(info.thorns.armor_break_seconds, seconds) and is_equal_approx(info.thorns.armor_break_bonus, base.type.state_amount) and is_equal_approx(info.thorns.damage, base.damage), "")
		var waited: float = 0.0
		while waited < WAIT_LIMIT and float(_struck.get(info.id, 0.0)) <= 0.0:
			await get_tree().process_frame
			waited += get_process_delta_time()
		_check(tag, "chi lo colpisce ha l'armatura rotta per %s s" % _num(seconds), absf(horde._armor_left[arriving] - seconds) < 0.1, "%.2f s" % horde._armor_left[arriving])
		if with:
			_check(tag, "cambia solo quanto dura lo stato", _changed(base, live) == PackedStringArray(["state_seconds_multiplier"]), ", ".join(_changed(base, live)))


# 6. Il tempo a frame: 300 nemici contro 4 muri attorno al domatore e 2 anelli.
func _test_time() -> void:
	var group: String = "tempo a frame"
	await _clear_field()
	var t: Vector2 = _tamer()
	for k: int in PERF_ENEMIES:
		var angle: float = k * 2.39996323
		_place(t + Vector2.from_angle(angle) * (7.0 + 7.0 * float(k) / PERF_ENEMIES), false)
	var wall: TechniqueData = _live(RAMPART)
	wall.barrier_life = 1.0e9
	wall.duration = 100.0
	var ring: TechniqueData = _live(HEDGEHOG)
	ring.barrier_life = 1.0e9
	ring.duration = 100.0
	for side: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		_launch(wall, t, t + side * 4.0)
	_launch(ring, t + Vector2(9.0, 9.0), t + Vector2(9.0, 9.0))
	_launch(ring, t + Vector2(-9.0, -9.0), t + Vector2(-9.0, -9.0))
	await _wait(PERF_GATHER)
	var near: int = 0
	for i: int in horde._count:
		near += horde._bar_near[i] if i < horde._bar_near.size() else 0
	# A blocchi alternati con e senza barriere (stessa folla, il tempo di gioco
	# non scorre): vale il blocco migliore di ognuno, così un momento di
	# macchina carica non pesa su uno solo dei due.
	var saved: Array[BarrierInfo] = _barriers.duplicate()
	var with_ms: float = INF
	var without_ms: float = INF
	for block: int in PERF_BLOCKS:
		horde.on_barriers_changed(saved)
		var start: int = Time.get_ticks_usec()
		for k: int in PERF_ROUNDS:
			horde._update_enemies(0.0)
		with_ms = minf(with_ms, (Time.get_ticks_usec() - start) / 1000.0 / PERF_ROUNDS)
		horde.on_barriers_changed([] as Array[BarrierInfo])
		start = Time.get_ticks_usec()
		for k: int in PERF_ROUNDS:
			horde._update_enemies(0.0)
		without_ms = minf(without_ms, (Time.get_ticks_usec() - start) / 1000.0 / PERF_ROUNDS)
	horde.on_barriers_changed(saved)
	print("  tempo a frame dell'orda: %.3f ms con 6 barriere (%d nemici vicini), %.3f ms senza" % [with_ms, near, without_ms])
	_check(group, "con %d nemici (%d vicini alle barriere) le 6 barriere costano meno di %.1f ms a frame in più" % [horde._count, near, PERF_MAX_EXTRA_MS], horde._count >= PERF_ENEMIES and near >= 50 and with_ms - without_ms < PERF_MAX_EXTRA_MS, "%.3f ms con, %.3f senza" % [with_ms, without_ms])
	combat._barriers.clear()
	combat._emit_barriers()


# --- Per guardare -------------------------------------------------------------------

func _run_pose(pose: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	combat.on_techniques_ready([_live(RAMPART)] as Array[TechniqueData], [TALPA] as Array[MonsterData], PackedInt32Array([0]))
	var titles: PackedStringArray = ["Rampart", "Hedgehog", "Rampart ad anello (Forma)", "Rampart che scoppia (Finale)"]
	_label.text = "posa %d: %s" % [pose, titles[pose - 1]]
	while true:
		await _clear_field()
		var t: Vector2 = _tamer()
		var live: TechniqueData
		match pose:
			1:
				live = _live(RAMPART)
			2:
				live = _live(HEDGEHOG)
			3:
				live = _live(RAMPART, [&"barrier_shape"])
			_:
				live = _live(RAMPART, [&"barrier_finale"])
				live.barrier_life = 30.0
		var center: Vector2 = t + (RING_CASTER if pose == 2 else WALL_AT)
		_caster_at = center if pose == 2 else t + WALL_CASTER
		for k: int in 24:
			_place(center + Vector2(4.0 + (k % 6) * 0.9, -2.5 + floorf(k / 6.0) * 1.6) if pose != 2 else center + Vector2.from_angle(k * TAU / 24.0) * (4.5 + (k % 3)), false)
		_launch(live, _caster_at, center)
		await _wait(POSE_EVERY)


# --- Aiuti ---------------------------------------------------------------------------

# Le regole dei potenziamenti, come le legge la squadra.
func _rules() -> MoveUpgradesConfig:
	return load("res://data/config/move_upgrades.tres") as MoveUpgradesConfig


# La riga della lista del mostro col nome dato.
func _row_of(monster: MonsterData, name: String) -> MoveEntry:
	var entries: Array[MoveEntry] = []
	entries.append_array(monster.start_moves)
	entries.append_array(monster.level_moves)
	entries.append_array(monster.goal_moves)
	for entry: MoveEntry in entries:
		if entry.planned_name == name:
			return entry
	return null


# La copia in campo della mossa, con le alterazioni ids prese (come fa la squadra).
func _live(move: TechniqueData, ids: Array = []) -> TechniqueData:
	var copy: TechniqueData = move.duplicate() as TechniqueData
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


# I numeri (proprietà salvate) diversi fra due copie della stessa mossa.
func _changed(before: TechniqueData, after: TechniqueData) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for property: Dictionary in before.get_property_list():
		if property["usage"] & PROPERTY_USAGE_STORAGE == 0:
			continue
		var name: String = property["name"]
		if before.get(name) != after.get(name):
			names.append(name)
	return names


# Lancia la copia live dal mostro in origin mirando in a, come la squadra:
# prima l'effetto a schermo, poi il combattimento (slot 0). Le senza mira
# partono dal mostro. Risponde la barriera nata (null se nessuna).
func _launch(live: TechniqueData, origin: Vector2, a: Vector2) -> BarrierInfo:
	if live.shape == TechniqueData.Shape.NO_AIM:
		a = origin
	var before: int = _raised.size()
	attack_effects.on_technique_launched(0, live, origin, a, a)
	combat.on_technique_launched(0, live, origin, a, a)
	return _raised[before] if _raised.size() > before else null


# Toglie barriere e nemici delle prove di prima.
func _clear_field() -> void:
	combat._barriers.clear()
	combat._emit_barriers()
	horde.on_vortex_changed(false, Vector2.ZERO, 0.0, 0.0, 0, null)
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	kill.can_react = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer(), _tamer(), CLEAR_RADIUS, kill)
	await get_tree().process_frame
	await get_tree().process_frame
	_struck.clear()
	_fallen.clear()


# Un nemico di prova in at; pinned = fermo (non cammina e niente lo sposta).
func _place(at: Vector2, pinned: bool) -> int:
	horde.spawn(1, 0)
	var i: int = horde._count - 1
	horde._pos[i] = at
	horde._knock[i] = Vector2.ZERO
	horde._pin_left[i] = INF if pinned else 0.0
	horde._hp[i] = ENEMY_HP
	return i


func _tamer() -> Vector2:
	return Vector2(tamer.global_position.x, tamer.global_position.z)


func _fell(id: int) -> bool:
	return _fallen.any(func(f: Array) -> bool: return f[0] == id)


func _fell_broken(id: int) -> bool:
	return _fallen.any(func(f: Array) -> bool: return f[0] == id and f[1])


func _technique_areas(live: TechniqueData) -> Array:
	return _areas.filter(func(area: Array) -> bool: return (area[4] as AttackInfo).technique == live)


func _begin_capture() -> void:
	_areas.clear()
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
	material.albedo_color = Color(0.7, 0.72, 0.78)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	_marker = MeshInstance3D.new()
	_marker.mesh = mesh
	add_child(_marker)


func _finish() -> void:
	if _failures.is_empty():
		print("Barriere: tutto come previsto (%d controlli)." % _checks)
		_label.text = "Barriere: tutto come previsto (%d controlli)" % _checks
	else:
		print("Barriere: %d controlli su %d non vanno:" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - " + failure)
		_label.text = "Barriere: %d controlli non vanno" % _failures.size()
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


func _on_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, _color: Color, vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void:
	if _capturing:
		_shown.append([shape, a, b, size, vfx])


func _on_barriers(barriers: Array[BarrierInfo]) -> void:
	for info: BarrierInfo in barriers:
		if not _barriers.has(info):
			_raised.append(info)
	_barriers = barriers.duplicate()


func _on_struck(ids: PackedInt32Array, damages: PackedFloat32Array) -> void:
	for k: int in ids.size():
		_struck[ids[k]] = float(_struck.get(ids[k], 0.0)) + damages[k]


func _on_volume(volume: VfxVolume, _at: Vector2, _size: float, _color: Color, _seconds: float, _follow: bool, _delay: float, _direction: Vector2, _across: float) -> void:
	if _capturing:
		_volumes.append(volume)
