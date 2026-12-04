extends CanvasLayer
## Scena di prova del passo 26b: gli stadi 2 e 3 della linea della medusa
## (Gocciolo → Efirella → Ciclomeda). Squadra: la medusa da sola, così nessun
## altro mostro cambia i segni sui nemici o le cure del domatore.
## La porta allo stadio 2 e poi al 3 con il sistema Evoluzione (livello 5, poi
## l'impresa dei nemici risucchiati col Gorgo), controlla nome, tecniche e
## movimento (guardia), lancia le due tecniche nuove (Gorgo, Diluvio) e prova
## le 4 passive nuove (Fare materno, Gemmazione, Acqua viva, Padrona
## dell'acqua), misurando senza e con. Ogni controllo nel pannello Output:
## "[ok]" oppure "[NO]". Alla fine: "Medusa stadi 2-3: tutto come previsto"
## oppure l'elenco di cosa non va. Con -- --quit-at-end si chiude da sola.
## Dal passo M4 (quattro posti) la medusa parte con la firma Transfix e Bubble
## Guard; allo stadio 2 arriva la firma Maelstrom, allo stadio 3 niente.
## Downpour la impara (lista da obiettivo): la prova gliela dà a inizio run
## (set_start_moves, con Bubble Guard).
##
## -- --pose=1 (Gorgo), --pose=2 (Diluvio sul domatore) o --pose=3 (sfere della
## Gemmazione): niente prove, solo quella cosa ripetuta, per guardarla.

## Soglia dell'impresa del Gorgo usata solo in questa prova (vedi _ready).
const FEAT_COUNT_IN_TEST: int = 100000
## Tolleranza relativa sui numeri; tolleranza sui tempi (secondi di gioco).
const NUMBER_TOLERANCE: float = 0.01
const TIME_TOLERANCE: float = 0.15
## Per quanti secondi di gioco aspettare al massimo una ricarica o un evento.
const WAIT_LIMIT: float = 30.0
## La medusa è l'unica della squadra.
const MEDUSA: int = 0
## Le mosse che la prova usa (i file).
const TRANSFIX: TechniqueData = preload("res://data/moves/signatures/transfix.tres")
const BUBBLE_GUARD: TechniqueData = preload("res://data/moves/water/bubble_guard.tres")
const DOWNPOUR: TechniqueData = preload("res://data/moves/water/downpour.tres")
const MAELSTROM: TechniqueData = preload("res://data/moves/signatures/maelstrom.tres")
## Gorgo: quanti nemici almeno nel cerchio per sceglierlo come centro.
const GORGO_MIN_INSIDE: int = 4
## Gorgo, preparazione della prova: nel cerchio restano solo pochi nemici
## sparsi (da 3 a 6, lontani almeno 2 dal centro e 1 fra loro: gli altri
## vengono tolti, fino a 1 oltre il bordo; i tenuti stanno almeno 0,3 dentro
## il bordo, così nessuno li tocca da fuori) e tutti quelli attorno restano fermi (storditi) per 2 s,
## così nessuno entra camminando e la folla non impedisce di stringersi. Il
## centro è lontano almeno 4,5 dal domatore (la folla attaccata a lui resta fuori).
const GORGO_KEEP_MIN: int = 3
const GORGO_KEEP_MAX: int = 6
const GORGO_KEEP_FROM_CENTER: float = 2.0
## Gorgo: dopo 1 s tutti i nemici rimasti nel cerchio devono stare entro
## tanto dal centro (il risucchio li ferma a 0,8: raggio del nemico più
## quello del domatore, come quando arrivano su di lui).
const GORGO_PULLED_WITHIN: float = 1.6
const GORGO_KEEP_SPACING: float = 1.0
const GORGO_FROM_TAMER: float = 4.5
const GORGO_KEEP_INSET: float = 0.3
const GORGO_CLEAR_MARGIN: float = 1.0
const GORGO_HOLD_MARGIN: float = 3.0
const GORGO_HOLD_SECONDS: float = 2.0
## Guardia: quante volte si guarda dov'è la medusa, quanto può scostarsi dalla
## direzione del nemico più vicino (gradi) e dalla sua distanza dal domatore.
const GUARD_SAMPLES: int = 20
const GUARD_ANGLE: float = 35.0
const GUARD_SLACK: float = 0.35
## Fare materno: quanto vicino al domatore finisce lo scatto (il nemico che
## lo tocca) e quanto vicino a quel punto arriva la medusa.
const RUSH_END_NEAR_TAMER: float = 1.6
const RUSH_ARRIVE: float = 0.3
const RUSH_TIME_SLACK: float = 1.0
## Padrona dell'acqua: i nemici di prova, lontani dal domatore e fra loro.
const MARK_PROBE_DISTANCE: float = 9.0
const MARK_PROBE_SPACING: float = 5.0
const PIN_SECONDS: float = 40.0
## Quando si prova il segno normale ancora attivo (secondi dopo averlo messo).
const MARK_EARLY: float = 1.0
## Gli HP del domatore durante le prove.
const TAMER_HP: int = 100000
## Guardia: si guarda solo quando il nemico più vicino (quello che l'orda dice
## alla squadra) resta dalla stessa parte
## (entro questi gradi) per qualche decimo di secondo: quando cambia, la medusa
## attraversa per andare dall'altra parte, ed è giusto così.
const GUARD_STABLE_ANGLE: float = 10.0
const GUARD_STABLE_STEPS: int = 3

static var _quit_at_end: bool = false
static var _pose: int = 0

## La medusa.
@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var tamer: Tamer
@export var evolution: EvolutionSystem
## Ogni quanti secondi arrivano altri nemici, e quanti; solo se in tutto sono
## meno di max_enemies.
@export var spawn_every: float = 2.0
@export var spawn_amount: int = 30
@export var max_enemies: int = 150

var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _data: MonsterData
var _techniques: Array[TechniqueData] = []  # quelle in campo, dalla squadra
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _positions: PackedVector2Array = PackedVector2Array()
var _names: PackedStringArray = PackedStringArray()
var _passives: Array[PassiveData] = []
var _tamer_pos: Vector2 = Vector2.ZERO
var _enemy_count: int = 0
var _time: float = 0.0
var _spawn_left: float = 0.0
var _label: Label
var _current: String = ""
var _fire: TypeData

# Quello che si registra mentre si prova.
var _launches: Dictionary = {}  # slot -> [tempo, origine, a, b]
var _launch_hits: Dictionary = {}  # slot -> [colpo di lancio, misura, forma, a, tempo]
var _area_hits: Array = []  # [tempo, forma, a, misura, colpo]
var _base_hits: Array = []  # attacchi base della medusa: [tempo, forma, a, b, misura, colpo]
var _vortices: Array = []  # [tempo, acceso, centro, raggio, velocità, autore, tecnica]
var _pulls: Array = []  # [tempo, quanti, autore, tecnica]
var _stuns: Array = []  # [tempo, quanti, autore]
var _heals: Array = []  # [tempo, quota]
var _damages: Array = []  # tempi in cui il domatore ha perso HP
var _spheres: Array = []  # [tempo, centro, raggio, pulsazione, secondi fra due, secondi, scoppio]
var _reactions: Array = []  # [tempo, reazione, posizioni]
var _position_log: Array = []  # [tempo, posizione della medusa]
var _threat_nearest: Vector2 = Vector2.INF  # il nemico più vicino al domatore, come lo dice l'orda alla squadra
var _offered: bool = false
var _evolved_how: String = ""


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_data = squad_members[MEDUSA]
	# Solo in questa prova: soglia dell'impresa altissima, così i risucchiati
	# veri del Gorgo non bastano mai da soli (a volte erano più di 100) e la
	# prova "con uno in meno non evolve" resta sensata.
	_data.stages[2].evolution_count = FEAT_COUNT_IN_TEST
	_fire = load("res://data/types/fire.tres") as TypeData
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
	squad.techniques_ready.connect(_on_techniques)
	squad.techniques_changed.connect(_on_techniques)
	squad.technique_cooldowns_changed.connect(func(remaining: PackedFloat32Array) -> void: _cooldowns = remaining)
	squad.monster_positions_changed.connect(_on_positions)
	squad.monster_names_changed.connect(func(names: PackedStringArray) -> void: _names = names)
	squad.passives_changed.connect(func(passives: Array[PassiveData]) -> void: _passives = passives.duplicate())
	squad.technique_launched.connect(_on_technique_launched)
	squad.base_area_attack_fired.connect(_on_base_area_attack_fired)
	squad.sphere_dropped.connect(_on_sphere_dropped)
	combat.area_damage_requested.connect(_on_area_damage_requested)
	combat.vortex_changed.connect(_on_vortex_changed)
	combat.tamer_heal_requested.connect(func(fraction: float) -> void: _heals.append([_time, fraction]))
	horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	horde.enemies_pulled.connect(func(count: int, source: int, technique: TechniqueData) -> void: _pulls.append([_time, count, source, technique]))
	horde.enemies_stunned.connect(func(count: int, source: int) -> void: _stuns.append([_time, count, source]))
	horde.reactions_triggered.connect(func(reaction: ReactionData, positions: PackedVector2Array, _links: PackedVector2Array, _source: int) -> void: _reactions.append([_time, reaction, positions]))
	horde.threat_updated.connect(func(has_enemies: bool, nearest: Vector2, _sides: PackedInt32Array, _strongest: Vector2, _densest: Vector2) -> void: _threat_nearest = nearest if has_enemies else Vector2.INF)
	tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	tamer.damaged.connect(func(_amount: int) -> void: _damages.append(_time))
	evolution.evolution_offered.connect(func(_monster: int, _monster_data: MonsterData, _from: int, _to: int, _how: String) -> void: _offered = true)
	evolution.evolved.connect(func(_monster: int, _stage: int, _old: String, _new: String, how: String) -> void: _evolved_how = how)
	# Il domatore non deve morire durante le prove (da morto non perde più HP,
	# e Fare materno non scatta): tanti HP, e torna pieno quando scende a metà
	# (vedi _process; fuori dai segnali del combattimento, che sono quelli misurati).
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	# Nessuna passiva scelta all'inizio: le mette la prova, una alla volta.
	# Le mosse d'inizio della medusa: Bubble Guard e Downpour (vedi sopra).
	squad.set_start_moves(MEDUSA, [BUBBLE_GUARD, DOWNPOUR] as Array[TechniqueData])
	squad.on_squad_chosen(squad_members)
	horde.spawn(spawn_amount * 2)
	_spawn_left = spawn_every
	if _pose > 0:
		_show_pose.call_deferred()
	else:
		_run.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	_spawn_left -= delta
	if _spawn_left <= 0.0:
		_spawn_left = spawn_every
		if _enemy_count < max_enemies:
			horde.spawn(spawn_amount)
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)
	var shown: String = _names[MEDUSA] if _names.size() > MEDUSA else ""
	_label.text = "Medusa, stadi 2 e 3: %s\n%s\nNemici: %d" % [shown, _current, _enemy_count]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Medusa stadi 2-3: squadra %s." % _data.name_at(0))
	await _wait(4.0)
	var stage_2: StageData = _data.stages[1]
	var stage_3: StageData = _data.stages[2]
	_check("stadio 1", "salta accanto al domatore (HOP_BESIDE)", squad._behavior(MEDUSA) == MonsterData.Behavior.HOP_BESIDE, "movimento %d" % squad._behavior(MEDUSA))
	var start: Array[TechniqueData] = [TRANSFIX, BUBBLE_GUARD, DOWNPOUR]
	_check("stadio 1", "parte con %s" % _names_of(start), _has_moves(MEDUSA, start), "mosse: %s" % _moves_text(MEDUSA))
	_check("stadio 1", "l'HUD dice Evolve: Liv. %d" % stage_2.evolution_level, evolution.progress_text(MEDUSA) == "Evolve: Liv. %d" % stage_2.evolution_level, evolution.progress_text(MEDUSA))

	_current = "stadio 2"
	print("Stadio 2: %s" % stage_2.display_name)
	evolution.on_monster_level_changed(MEDUSA, stage_2.evolution_level, 0.0, 1.0)
	await _evolve(1, 0)
	var gorgo: int = _slot_of_move(MEDUSA, MAELSTROM)
	var full: Array[TechniqueData] = [TRANSFIX, BUBBLE_GUARD, DOWNPOUR, MAELSTROM]
	_check("stadio 2", "arriva la firma Maelstrom nel quarto posto: %s" % _names_of(full), _has_moves(MEDUSA, full), "mosse: %s" % _moves_text(MEDUSA))
	_check("stadio 2", "si chiama %s" % stage_2.display_name, _names.size() > MEDUSA and _names[MEDUSA] == stage_2.display_name, "nome: %s" % (_names[MEDUSA] if _names.size() > MEDUSA else "?"))
	await _test_guard("stadio 2")
	var feat_word: String = "Risucchiati con %s" % stage_3.feat_technique.display_name
	_check("stadio 2", "l'HUD dice Evolve: %s 0/%d · o Liv. %d" % [feat_word, stage_3.evolution_count, stage_3.fallback_level], evolution.progress_text(MEDUSA).begins_with("Evolve: %s 0/%d" % [feat_word, stage_3.evolution_count]) and evolution.progress_text(MEDUSA).ends_with("Liv. %d" % stage_3.fallback_level), evolution.progress_text(MEDUSA))
	await _test_gorgo(gorgo)
	await _test_other_vortices()
	await _test_maternal_rush(stage_2.passives[0])
	await _test_budding(stage_2.passives[1])

	_current = "stadio 3"
	print("Stadio 3: %s" % stage_3.display_name)
	# L'impresa: i risucchiati che mancano, contati dal sistema Evoluzione come
	# se arrivassero dal Gorgo (quelli veri li ha già contati la prova del Gorgo).
	var missing: int = stage_3.evolution_count - _pulled_progress()
	_offered = false
	evolution.on_enemies_pulled(missing - 1, MEDUSA, _techniques[gorgo])
	await _wait(0.3)
	_check("stadio 3", "con un risucchiato in meno non evolve", not _offered and _names[MEDUSA] == stage_2.display_name, "HUD: %s" % evolution.progress_text(MEDUSA))
	evolution.on_enemies_pulled(1, MEDUSA, _techniques[gorgo])
	await _evolve(2, 0)
	_check("stadio 3", "ci arriva con l'impresa di Maelstrom", _evolved_how.begins_with("impresa") and _evolved_how.contains(stage_3.feat_technique.display_name), "come: %s" % _evolved_how)
	var rain: int = _slot_of_move(MEDUSA, DOWNPOUR)
	_check("stadio 3", "nessuna mossa nuova (Downpour non arriva più con lo stadio): %s" % _names_of(full), _has_moves(MEDUSA, full) and _data.stage_signature_moves(2).is_empty(), "mosse: %s" % _moves_text(MEDUSA))
	_check("stadio 3", "si chiama %s" % stage_3.display_name, _names.size() > MEDUSA and _names[MEDUSA] == stage_3.display_name, "nome: %s" % (_names[MEDUSA] if _names.size() > MEDUSA else "?"))
	_check("stadio 3", "l'HUD non dice più niente (stadio finale)", evolution.progress_text(MEDUSA) == "", evolution.progress_text(MEDUSA))
	await _test_guard("stadio 3")
	await _test_rain(rain)
	await _test_living_water(stage_3.passives[0])
	await _test_water_mistress(stage_3.passives[1])
	# Alla fine con la prima passiva dello stadio 3, per vederla nell'HUD.
	squad.set_passive(MEDUSA, stage_3.passives[0])
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Medusa stadi 2-3: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Medusa stadi 2-3: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_current = "finito: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()


# Come nel gioco: il sistema Evoluzione apre l'evoluzione (qui si aspetta che
# la offra) e si sceglie la passiva numero pick; la Squadra cambia stadio.
func _evolve(stage: int, pick: int) -> void:
	await _wait_offered()
	_check("stadio %d" % (stage + 1), "l'evoluzione parte", _offered, "")
	evolution.on_passive_picked(pick)
	await _wait(0.2)
	var passive: PassiveData = _data.stages[stage].passives[pick]
	_check("stadio %d" % (stage + 1), "passiva attiva %s" % passive.display_name, _passives.size() > MEDUSA and _passives[MEDUSA] == passive, "attiva: %s" % (_passives[MEDUSA].display_name if _passives.size() > MEDUSA and _passives[MEDUSA] != null else "nessuna"))


# Per guardare: Gorgo, Diluvio o le sfere della Gemmazione, ripetuti. Anche
# qui la medusa evolve col sistema Evoluzione, così l'HUD dice il vero.
func _show_pose() -> void:
	_offered = false
	evolution.on_monster_level_changed(MEDUSA, _data.stages[1].evolution_level, 0.0, 1.0)
	await _wait_offered()
	evolution.on_passive_picked(1 if _pose == 3 else 0)
	if _pose == 2:
		await _wait(0.2)
		_offered = false
		evolution.on_enemies_pulled(_data.stages[2].evolution_count, MEDUSA, _techniques[_slot_of_move(MEDUSA, MAELSTROM)])
		await _wait_offered()
		evolution.on_passive_picked(0)
	await _wait(0.2)
	if _pose != 3:
		squad.set_passive(MEDUSA, null)
	await _wait(3.0)
	if _pose == 3:
		_current = "posa: Gemmazione"
		return
	var slot: int = _slot_of_move(MEDUSA, MAELSTROM if _pose == 1 else DOWNPOUR)
	_current = "posa: %s" % _techniques[slot].display_name
	while true:
		await _wait_ready([slot])
		if _pose == 1:
			var center: Vector2 = await _gorgo_center(_techniques[slot])
			_cast_at(slot, center)
		else:
			_cast_at(slot, _tamer_pos)
		await _wait(1.0)


func _wait_offered() -> void:
	var waited: float = 0.0
	while not _offered and waited < 3.0:
		await _wait(0.05)
		waited += 0.05


# --- Movimento ------------------------------------------------------------------

# Guardia: sta a guard_distance dal domatore, dalla parte del nemico più vicino.
func _test_guard(group: String) -> void:
	squad.set_passive(MEDUSA, null)
	_check(group, "fa la guardia (GUARD)", squad._behavior(MEDUSA) == MonsterData.Behavior.GUARD, "movimento %d" % squad._behavior(MEDUSA))
	await _wait(0.5)
	var aligned: int = 0
	var looked: int = 0
	var worst: String = ""
	var directions: Array[Vector2] = []
	var waited: float = 0.0
	while looked < GUARD_SAMPLES and waited < WAIT_LIMIT:
		await _wait(0.1)
		waited += 0.1
		# Quello che l'orda dice alla squadra: fra tanti nemici attaccati al
		# domatore, tutti alla stessa distanza, è uno qualsiasi di loro.
		var nearest: Vector2 = _threat_nearest
		if not nearest.is_finite():
			continue
		directions.append(nearest - _tamer_pos)
		if directions.size() <= GUARD_STABLE_STEPS:
			continue
		var stable: bool = true
		for k: int in range(directions.size() - GUARD_STABLE_STEPS - 1, directions.size() - 1):
			stable = stable and rad_to_deg(absf(directions[k].angle_to(directions[directions.size() - 1]))) <= GUARD_STABLE_ANGLE
		if not stable:
			continue
		looked += 1
		var offset: Vector2 = _positions[MEDUSA] - _tamer_pos
		var angle: float = rad_to_deg(absf(offset.angle_to(nearest - _tamer_pos)))
		if angle <= GUARD_ANGLE and absf(offset.length() - _data.guard_distance) <= GUARD_SLACK:
			aligned += 1
		else:
			worst = "%.0f gradi, a %.2f" % [angle, offset.length()]
	_check(group, "si mette fra il domatore e il nemico più vicino, a %.1f da lui (quando il nemico più vicino resta dalla stessa parte)" % _data.guard_distance, looked >= GUARD_SAMPLES / 2 and aligned >= looked * 4 / 5, "%d volte su %d%s" % [aligned, looked, ("; fuori: " + worst) if worst != "" else ""])


# --- Le tecniche nuove ---------------------------------------------------------

# Gorgo: si mira un cerchio; per qualche secondo i nemici dentro vengono
# trascinati verso il centro. L'orda conta i risucchiati (una volta per gorgo)
# e il sistema Evoluzione li conta per l'impresa dello stadio 3.
func _test_gorgo(slot: int) -> void:
	_current = "Gorgo"
	squad.set_passive(MEDUSA, null)
	var technique: TechniqueData = _techniques[slot]
	var source: TechniqueData = technique.source_file()
	await _wait_ready([slot])
	var center: Vector2 = await _gorgo_center(technique, GORGO_FROM_TAMER, true)
	# Nel cerchio solo pochi nemici sparsi, e fermi tutti quelli attorno (vedi
	# GORGO_KEEP_MIN): si misura solo il risucchio, non quanto è fitta la folla.
	var kept: PackedVector2Array = _sparse_in_circle(center, technique.radius)
	_clear_circle_except(center, technique.radius + GORGO_CLEAR_MARGIN, kept)
	var hold: AttackInfo = AttackInfo.new(0.0, null, false)
	hold.leaves_mark = false
	hold.stun_seconds = GORGO_HOLD_SECONDS
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, center, center, technique.radius + GORGO_HOLD_MARGIN, hold)
	await get_tree().process_frame
	var inside: int = _count_near(center, technique.radius)
	_check("Gorgo", "preparazione: nel cerchio restano %d-%d nemici sparsi" % [GORGO_KEEP_MIN, GORGO_KEEP_MAX], kept.size() >= GORGO_KEEP_MIN and inside == kept.size(), "tenuti %d, nel cerchio %d" % [kept.size(), inside])
	var none_near_before: bool = not horde.nearest_enemy_position(center, GORGO_KEEP_FROM_CENTER - 0.01).is_finite()
	var progress_before: int = _pulled_progress()
	var start: float = _time
	_cast_at(slot, center)
	await _wait(0.05)
	var hit: Array = _launch_hits.get(slot, [])
	_check("Gorgo", "parte e colpisce il cerchio mirato (raggio %.2f, base %.2f per l'Area), Acqua" % [technique.radius, source.radius], not hit.is_empty() and (hit[3] as Vector2).distance_to(center) < 0.01 and _near(hit[1], technique.radius) and (hit[0] as AttackInfo).attack_type == source.type, "colpo: %s" % (not hit.is_empty()))
	var on: Array = _vortices.filter(func(v: Array) -> bool: return v[0] >= start and v[1])
	var vortex_ok: bool = on.size() == 1 and (on[0][2] as Vector2).distance_to(center) < 0.01 and _near(on[0][3], technique.radius) and _near(on[0][4], technique.pull_speed) and on[0][5] == MEDUSA and (on[0][6] as TechniqueData) == technique
	_check("Gorgo", "il gorgo si accende sul centro, raggio %.2f, velocità %.1f, della medusa e del suo Gorgo" % [technique.radius, technique.pull_speed], vortex_ok, "%d accesi" % on.size())
	await _wait(1.0)
	# Prima nessuno entro GORGO_KEEP_FROM_CENTER dal centro; dopo 1 s c'è
	# qualcuno entro GORGO_PULLED_WITHIN e più nessuno fra lì e il bordo: sono
	# stati trascinati tutti. (Non si misura con la distanza media dei più
	# vicini: il risucchio li ferma tutti alla stessa distanza dal centro, e la
	# domanda all'orda "il più vicino oltre X" ne trova uno solo per distanza.)
	var near_after: Vector2 = horde.nearest_enemy_position(center, GORGO_PULLED_WITHIN)
	# Si cerca solo fin dove stavano i nemici tenuti (raggio meno GORGO_KEEP_INSET):
	# sul bordo può essere appena entrato un nemico da fuori, non ancora tirato.
	var left_out: Vector2 = horde.nearest_enemy_position(center, technique.radius - GORGO_KEEP_INSET + 0.05, GORGO_PULLED_WITHIN)
	_check("Gorgo", "risucchia: prima nessuno entro %.1f dal centro, dopo 1 s i %d nemici del cerchio sono tutti entro %.1f" % [GORGO_KEEP_FROM_CENTER, inside, GORGO_PULLED_WITHIN], none_near_before and near_after.is_finite() and not left_out.is_finite(), "il più vicino dopo a %.2f, il più lontano rimasto nel cerchio a %s" % [center.distance_to(near_after) if near_after.is_finite() else INF, ("%.2f" % center.distance_to(left_out)) if left_out.is_finite() else "nessuno"])
	await _wait(technique.duration)
	var off: Array = _vortices.filter(func(v: Array) -> bool: return v[0] >= start and not v[1])
	var lasted: float = off[0][0] - on[0][0] if not off.is_empty() and not on.is_empty() else -1.0
	_check("Gorgo", "si spegne dopo %.1f s" % technique.duration, absf(lasted - technique.duration) <= TIME_TOLERANCE, "dopo %.2f s" % lasted)
	var mine: Array = _pulls.filter(func(p: Array) -> bool: return p[0] >= start)
	var total: int = 0
	var all_mine: bool = true
	var in_time: bool = true
	for pull: Array in mine:
		total += pull[1]
		all_mine = all_mine and pull[2] == MEDUSA and pull[3] != null and (pull[3] as TechniqueData).source_file() == source
		in_time = in_time and not off.is_empty() and pull[0] <= off[0][0] + 0.001
	_check("Gorgo", "l'orda conta i risucchiati (almeno i %d del cerchio), della medusa col Gorgo, solo finché il gorgo è acceso" % inside, total >= maxi(inside, 1) and all_mine and in_time, "%d risucchiati in %d avvisi" % [total, mine.size()])
	# Contati a ogni frame sarebbero migliaia: una volta per gorgo, non più
	# dei nemici che possono esserci in campo intanto.
	var most: int = max_enemies + spawn_amount * ceili(technique.duration / spawn_every)
	_check("Gorgo", "ognuno conta una volta per gorgo (al massimo i nemici in campo, %d)" % most, total <= most, "%d risucchiati" % total)
	var progress: int = _pulled_progress()
	_check("Gorgo", "l'evoluzione li conta tutti: %d → %d" % [progress_before, progress_before + total], progress == progress_before + total, "HUD: %s" % evolution.progress_text(MEDUSA))


# Gorghi di altri (nessun autore, o la medusa con un'altra tecnica): l'orda li
# conta, ma l'impresa no.
func _test_other_vortices() -> void:
	_current = "gorghi di altri"
	var before: int = _pulled_progress()
	var start: float = _time
	horde.on_vortex_changed(true, _tamer_pos, 4.0, 6.0, AttackInfo.SOURCE_NONE, null)
	await _wait(0.5)
	horde.on_vortex_changed(false, _tamer_pos, 4.0, 0.0, AttackInfo.SOURCE_NONE, null)
	var gaze: TechniqueData = _techniques[_slot_of_move(MEDUSA, TRANSFIX)]
	horde.on_vortex_changed(true, _tamer_pos, 4.0, 6.0, MEDUSA, gaze)
	await _wait(0.5)
	horde.on_vortex_changed(false, _tamer_pos, 4.0, 0.0, MEDUSA, gaze)
	await _wait(0.1)
	var counted: int = 0
	for pull: Array in _pulls.filter(func(p: Array) -> bool: return p[0] >= start):
		counted += pull[1]
	_check("gorghi di altri", "senza autore o con un'altra tecnica: l'orda li conta, l'impresa no", counted >= 1 and _pulled_progress() == before, "%d risucchiati, impresa %d → %d" % [counted, before, _pulled_progress()])


# Downpour: si mira un cerchio grande; poco danno e il segno d'Acqua su chi c'è
# dentro, per qualche secondo. Dal passo M2 non cura più il domatore, neanche
# quando lui è sotto (un effetto principale per mossa, MOSSE.md).
func _test_rain(slot: int) -> void:
	_current = "Downpour"
	squad.set_passive(MEDUSA, null)
	var technique: TechniqueData = _techniques[slot]
	var source: TechniqueData = technique.source_file()
	for over_tamer: bool in [true, false]:
		await _wait_ready([slot])
		var tag: String = "sul domatore" if over_tamer else "lontano dal domatore"
		var center: Vector2 = _tamer_pos
		if not over_tamer:
			var away: Vector2 = (_positions[MEDUSA] - _tamer_pos).normalized()
			center = _positions[MEDUSA] + away * technique.attack_range * 0.99
		var start: float = _time
		_cast_at(slot, center)
		await _wait(0.05)
		var hit: Array = _launch_hits.get(slot, [])
		if hit.is_empty():
			_check("Downpour", "%s: parte e colpisce" % tag, false, "nessun colpo")
			continue
		var attack: AttackInfo = hit[0]
		_check("Downpour", "%s: cerchio di raggio %.2f (base %.2f), danno %.2f, Acqua, lascia il segno e fa reagire" % [tag, technique.radius, source.radius, technique.damage], (hit[3] as Vector2).distance_to(center) < 0.01 and _near(hit[1], technique.radius) and _near(attack.damage, technique.damage) and attack.attack_type == source.type and attack.leaves_mark and attack.can_react, "raggio %.2f, danno %.2f" % [hit[1], attack.damage])
		await _wait(technique.duration + 0.5)
		# La pioggia a terra: scatti col segno d'Acqua (le copie del colpo).
		var ticks: Array = _area_hits.filter(func(h: Array) -> bool: return h[0] >= start and (h[4] as AttackInfo).technique == technique and not (h[4] as AttackInfo).can_react)
		var marks: bool = not ticks.is_empty()
		for tick: Array in ticks:
			marks = marks and (tick[4] as AttackInfo).leaves_mark and (tick[4] as AttackInfo).attack_type == source.type and (tick[2] as Vector2).distance_to(center) < 0.01
		var span: float = ticks[ticks.size() - 1][0] - start if not ticks.is_empty() else -1.0
		_check("Downpour", "%s: la pioggia resta %.1f s e a ogni scatto lascia il segno d'Acqua" % [tag, technique.duration], marks and absf(span - technique.duration) <= CombatSystem.BURN_TICK + TIME_TOLERANCE, "%d scatti, l'ultimo dopo %.2f s" % [ticks.size(), span])
		var heals: Array = _heals.filter(func(h: Array) -> bool: return h[0] >= start)
		if over_tamer:
			var inside: float = _tamer_pos.distance_to(center)
			_check("Downpour", "%s (domatore a %.2f, raggio %.2f): non cura più (la mossa non ha cura)" % [tag, inside, technique.radius], inside <= technique.radius and is_zero_approx(source.heal_fraction) and heals.is_empty(), "%d cure" % heals.size())
		else:
			var outside: float = _tamer_pos.distance_to(center)
			_check("Downpour", "%s (domatore a %.2f, raggio %.2f): nessuna cura" % [tag, outside, technique.radius], outside > technique.radius and heals.is_empty(), "%d cure" % heals.size())


# --- Le passive dello stadio 2 ------------------------------------------------

# Fare materno: quando il domatore perde HP, la medusa scatta verso il nemico
# più vicino a lui e ferisce chi incontra; poi aspetta prima di rifarlo.
func _test_maternal_rush(p: PassiveData) -> void:
	_current = p.display_name
	squad.set_passive(MEDUSA, p)
	var start: float = _time
	var rushes: Array = []
	var waited: float = 0.0
	while waited < WAIT_LIMIT and rushes.is_empty():
		await _wait(0.1)
		waited += 0.1
		rushes = _rushes_since(start)
	if rushes.is_empty():
		_check(p.display_name, "con la passiva: scatta quando il domatore perde HP", false, "nessuno scatto in %.0f s (%d colpi al domatore)" % [WAIT_LIMIT, _damages.filter(func(t: float) -> bool: return t >= start).size()])
		return
	var rush: Array = rushes[0]
	var attack: AttackInfo = rush[5]
	var same_frame: bool = _damages.any(func(t: float) -> bool: return is_equal_approx(t, rush[0]))
	_check(p.display_name, "con la passiva: scatta nello stesso momento in cui il domatore perde HP", same_frame, "")
	var power: float = squad._stat_multiplier(MEDUSA, MonsterData.Stat.POWER)
	var area: float = squad._stat_multiplier(MEDUSA, MonsterData.Stat.AREA)
	_check(p.display_name, "con la passiva: una linea larga %.2f che fa %.2f d'Acqua, della medusa" % [p.width * area, p.damage * power], _near(rush[4], p.width * area) and _near(attack.damage, p.damage * power) and attack.attack_type == _data.primary_type and attack.source == MEDUSA and not attack.can_knock_down, "larga %.2f, danno %.2f" % [rush[4], attack.damage])
	var end: Vector2 = rush[3]
	_check(p.display_name, "con la passiva: dalla medusa verso il nemico che tocca il domatore", (rush[2] as Vector2).distance_to(_position_at(rush[0])) < 0.5 and end.distance_to(_tamer_pos) <= RUSH_END_NEAR_TAMER, "parte a %.2f dalla medusa, finisce a %.2f dal domatore" % [(rush[2] as Vector2).distance_to(_position_at(rush[0])), end.distance_to(_tamer_pos)])
	var travel: float = (rush[2] as Vector2).distance_to(end) / (p.speed * squad._stat_multiplier(MEDUSA, MonsterData.Stat.MOVE_SPEED)) if p.speed > 0.0 else 0.0
	# Quanto si avvicina al fondo dello scatto nel tempo del viaggio (con un
	# po' di margine per i frame lenti). Lo scatto è stato visto appena partito
	# (la prova guarda ogni 0,1 s): prima si aspetta che il viaggio finisca.
	await _wait(maxf(rush[0] + travel + RUSH_TIME_SLACK - _time, 0.0))
	var closest: float = INF
	var closest_at: float = -1.0
	var trace: PackedStringArray = PackedStringArray()
	for entry: Array in _position_log:
		if entry[0] >= rush[0] and entry[0] <= rush[0] + travel + RUSH_TIME_SLACK:
			var gap: float = (entry[1] as Vector2).distance_to(end)
			if trace.size() < 6:
				trace.append("%.3f s: %.2f" % [entry[0] - rush[0], gap])
			if gap < closest:
				closest = gap
				closest_at = entry[0] - rush[0]
	_check(p.display_name, "con la passiva: la medusa arriva in fondo allo scatto (viaggio di %.2f s)" % travel, closest <= RUSH_ARRIVE, "al più vicino a %.2f, dopo %.2f s; distanze dal fondo: %s" % [closest, closest_at, ", ".join(trace)])
	# Al massimo una volta ogni interval secondi, anche se il domatore viene colpito.
	await _wait(p.interval + 3.0)
	rushes = _rushes_since(start)
	var hits_between: int = _damages.filter(func(t: float) -> bool: return t > rushes[0][0] and t < rushes[0][0] + p.interval - TIME_TOLERANCE).size()
	var gap: float = rushes[1][0] - rushes[0][0] if rushes.size() > 1 else -1.0
	_check(p.display_name, "con la passiva: il secondo scatto non prima di %.1f s" % p.interval, rushes.size() >= 2 and gap >= p.interval - TIME_TOLERANCE and hits_between >= 1, "secondo dopo %.2f s; nel frattempo %d colpi al domatore" % [gap, hits_between])
	squad.set_passive(MEDUSA, null)
	var plain_start: float = _time
	await _wait(p.interval + 2.0)
	var plain_hits: int = _damages.filter(func(t: float) -> bool: return t >= plain_start).size()
	_check(p.display_name, "senza: il domatore perde HP e la medusa non scatta", plain_hits >= 1 and _rushes_since(plain_start).is_empty(), "%d colpi al domatore, %d scatti" % [plain_hits, _rushes_since(plain_start).size()])


# Gemmazione: ogni tanto una sfera a terra che pulsa e rallenta; alla fine
# scoppia e stordisce chi c'è attorno, una volta sola.
func _test_budding(p: PassiveData) -> void:
	_current = p.display_name
	var start: float = _time
	squad.set_passive(MEDUSA, p)
	await _wait(p.interval + p.seconds + 1.0)
	var dropped: Array = _spheres.filter(func(s: Array) -> bool: return s[0] >= start)
	var area: float = squad._stat_multiplier(MEDUSA, MonsterData.Stat.AREA)
	if dropped.size() < 2:
		_check(p.display_name, "con la passiva: una sfera subito e una dopo %.1f s" % p.interval, false, "%d sfere" % dropped.size())
		return
	var gap: float = dropped[1][0] - dropped[0][0]
	_check(p.display_name, "con la passiva: una sfera subito e una dopo %.1f s" % p.interval, dropped[0][0] - start <= 0.1 and absf(gap - p.interval) <= TIME_TOLERANCE, "la prima dopo %.2f s, la seconda %.2f s dopo" % [dropped[0][0] - start, gap])
	var first: Array = dropped[0]
	_check(p.display_name, "con la passiva: dove è la medusa, raggio %.2f (base %.2f per l'Area), dura %.1f s" % [p.radius * area, p.radius, p.seconds], (first[1] as Vector2).distance_to(_position_at(first[0])) < 0.5 and _near(first[2], p.radius * area) and _near(first[5], p.seconds), "a %.2f dalla medusa, raggio %.2f" % [(first[1] as Vector2).distance_to(_position_at(first[0])), first[2]])
	var stunned_any: int = 0
	for sphere: Array in dropped:
		var pulse: AttackInfo = sphere[3]
		var burst: AttackInfo = sphere[6]
		var pulses: Array = _area_hits.filter(func(h: Array) -> bool: return h[4] == pulse)
		var bursts: Array = _area_hits.filter(func(h: Array) -> bool: return h[4] == burst)
		var pulses_ok: bool = not pulses.is_empty()
		for hit: Array in pulses:
			pulses_ok = pulses_ok and (hit[2] as Vector2).distance_to(sphere[1]) < 0.01 and _near(hit[3], sphere[2]) and hit[0] <= sphere[0] + p.seconds + 0.05
		var expected: int = roundi(p.seconds / p.pulse_interval)
		var tag: String = "sfera a %.1f s" % (sphere[0] - start)
		_check(p.display_name, "%s: pulsa ogni %.1f s (%d volte) e rallenta del %.0f%% per %.1f s, senza danno né segno" % [tag, p.pulse_interval, expected, p.slow_fraction * 100.0, p.slow_seconds], pulses_ok and absi(pulses.size() - expected) <= 1 and _near(pulse.slow_fraction, p.slow_fraction) and _near(pulse.slow_seconds, p.slow_seconds) and pulse.damage == 0.0 and not pulse.leaves_mark and pulse.source == MEDUSA, "%d pulsazioni" % pulses.size())
		if sphere[0] + p.seconds > _time:
			continue  # non è ancora scoppiata
		var burst_ok: bool = bursts.size() == 1 and absf(bursts[0][0] - sphere[0] - p.seconds) <= TIME_TOLERANCE and (bursts[0][2] as Vector2).distance_to(sphere[1]) < 0.01 and _near(bursts[0][3], sphere[2])
		_check(p.display_name, "%s: scoppia una volta sola dopo %.1f s e stordisce per %.1f s, della medusa" % [tag, p.seconds, p.stun_seconds], burst_ok and _near(burst.stun_seconds, p.stun_seconds) and burst.source == MEDUSA and burst.damage == 0.0, "%d scoppi%s" % [bursts.size(), (", dopo %.2f s" % (bursts[0][0] - sphere[0])) if not bursts.is_empty() else ""])
		if not bursts.is_empty():
			for stun: Array in _stuns:
				if is_equal_approx(stun[0], bursts[0][0]) and stun[2] == MEDUSA:
					stunned_any += stun[1]
	_check(p.display_name, "con la passiva: lo scoppio paralizza i nemici attorno (l'orda lo dice, della medusa)", stunned_any >= 1, "%d storditi dagli scoppi" % stunned_any)
	squad.set_passive(MEDUSA, null)
	var plain_start: float = _time
	await _wait(p.interval + 1.0)
	_check(p.display_name, "senza: nessuna sfera", _spheres.filter(func(s: Array) -> bool: return s[0] >= plain_start).is_empty(), "")


# --- Le passive dello stadio 3 ------------------------------------------------

# Acqua viva: per ogni nemico che la medusa stordisce, il domatore recupera un
# po' di HP. Gli storditi da altri non contano.
func _test_living_water(p: PassiveData) -> void:
	_current = p.display_name
	var gaze: int = _slot_of_move(MEDUSA, TRANSFIX)
	for with: bool in [true, false]:
		squad.set_passive(MEDUSA, p if with else null)
		var tag: String = "con la passiva" if with else "senza"
		await _wait_ready([gaze])
		var start: float = _time
		_cast(gaze)
		await _wait(0.2)
		var stunned: int = 0
		var stun_times: Dictionary = {}
		for stun: Array in _stuns:
			if stun[0] >= start and stun[2] == MEDUSA:
				stunned += stun[1]
				stun_times[stun[0]] = true
		var healed: float = 0.0
		var heals: Array = _heals.filter(func(h: Array) -> bool: return h[0] >= start)
		var same_frames: bool = true
		for heal: Array in heals:
			healed += heal[1]
			same_frames = same_frames and stun_times.has(heal[0])
		if with:
			_check(p.display_name, "%s: Sguardo paralizzante stordisce %d nemici e il domatore recupera %.0f%% per ognuno" % [tag, stunned, p.heal_fraction * 100.0], stunned >= 1 and same_frames and _near(healed, p.heal_fraction * stunned), "storditi %d, cura %.3f" % [stunned, healed])
		else:
			_check(p.display_name, "%s: stordisce ma nessuna cura" % tag, stunned >= 1 and heals.is_empty(), "storditi %d, %d cure" % [stunned, heals.size()])
	# Con la passiva, gli storditi da un colpo che non è della medusa: niente cura.
	squad.set_passive(MEDUSA, p)
	await _wait(0.2)
	var other_start: float = _time
	var stun: AttackInfo = AttackInfo.new(0.0, null, false)
	stun.leaves_mark = false
	stun.stun_seconds = 1.0
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 4.0, stun)
	await _wait(0.1)
	var others: int = 0
	for entry: Array in _stuns:
		if entry[0] >= other_start and entry[2] == AttackInfo.SOURCE_NONE:
			others += entry[1]
	var other_heals: int = _heals.filter(func(h: Array) -> bool: return h[0] >= other_start).size()
	_check(p.display_name, "con la passiva: gli storditi da altri non curano", others >= 1 and other_heals == 0, "storditi da altri %d, %d cure" % [others, other_heals])


# Padrona dell'acqua: il segno d'Acqua dei colpi della medusa dura il doppio.
# Prima i colpi (attacco base e tecnica) portano il moltiplicatore; poi l'orda
# lo rispetta: un segno normale è finito quando arriva il fuoco, uno doppio no.
func _test_water_mistress(p: PassiveData) -> void:
	_current = p.display_name
	var gaze: int = _slot_of_move(MEDUSA, TRANSFIX)
	for with: bool in [true, false]:
		squad.set_passive(MEDUSA, p if with else null)
		var tag: String = "con la passiva" if with else "senza"
		var expected: float = p.multiplier if with else 1.0
		await _wait_ready([gaze])
		var start: float = _time
		_cast(gaze)
		await _wait(2.0)
		var hit: Array = _launch_hits.get(gaze, [])
		var pulses: Array = _base_hits.filter(func(h: Array) -> bool: return h[0] >= start)
		var pulse_ok: bool = not pulses.is_empty()
		for pulse: Array in pulses:
			pulse_ok = pulse_ok and _near((pulse[5] as AttackInfo).mark_seconds_multiplier, expected)
		_check(p.display_name, "%s: Pulsazione e Sguardo paralizzante lasciano un segno che dura x%.0f" % [tag, expected], pulse_ok and not hit.is_empty() and _near((hit[0] as AttackInfo).mark_seconds_multiplier, expected), "%d pulsazioni; Sguardo: %s" % [pulses.size(), str((hit[0] as AttackInfo).mark_seconds_multiplier) if not hit.is_empty() else "nessun colpo"])
	# L'orda: tre nemici lontani, inchiodati (fermi, niente li sposta), segnati
	# d'Acqua: uno col segno doppio, due normali. Il fuoco fa la reazione solo
	# dove il segno c'è ancora.
	squad.set_passive(MEDUSA, null)
	var mark_seconds: float = horde.type_chart.mark_seconds
	var probes: PackedVector2Array = await _spread_enemies(MARK_PROBE_DISTANCE, MARK_PROBE_SPACING, 3)
	if probes.size() < 3:
		_check(p.display_name, "l'orda: tre nemici lontani da segnare", false, "trovati %d" % probes.size())
		return
	for k: int in 3:
		var pin: AttackInfo = AttackInfo.new(0.0, null, false)
		pin.leaves_mark = false
		pin.single_target = true
		pin.pin_seconds = PIN_SECONDS
		horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, probes[k], probes[k], 0.05, pin)
		var water: AttackInfo = AttackInfo.new(0.0, _data.primary_type, false)
		water.single_target = true
		water.mark_seconds_multiplier = p.multiplier if k == 0 else 1.0
		horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, probes[k], probes[k], 0.05, water)
	# Il segno normale, subito: c'è (la prova funziona).
	await _wait(MARK_EARLY)
	var early: bool = await _fire_reacts(probes[2])
	# Dopo una volta e mezza la durata normale: il normale è finito, il doppio no.
	await _wait(mark_seconds * 1.5 - MARK_EARLY)
	var plain: bool = await _fire_reacts(probes[1])
	var doubled: bool = await _fire_reacts(probes[0])
	_check(p.display_name, "l'orda: segno normale, fuoco dopo %.1f s: reazione" % MARK_EARLY, early, "")
	_check(p.display_name, "l'orda: segno normale, fuoco dopo %.1f s: niente reazione (dura %.1f s)" % [mark_seconds * 1.5, mark_seconds], not plain, "")
	_check(p.display_name, "l'orda: segno x%.0f, fuoco dopo %.1f s: reazione (dura %.1f s)" % [p.multiplier, mark_seconds * 1.5, mark_seconds * p.multiplier], doubled, "")


# Un colpo di Fuoco solo sul nemico in point: risponde se ha fatto una reazione lì.
func _fire_reacts(point: Vector2) -> bool:
	var start: float = _time
	var fire: AttackInfo = AttackInfo.new(0.0, _fire, false)
	fire.single_target = true
	fire.can_react = true
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, point, point, 0.05, fire)
	await _wait(0.05)
	for reaction: Array in _reactions:
		if reaction[0] < start:
			continue
		for where: Vector2 in reaction[2]:
			if where.distance_to(point) < 0.1:
				return true
	return false


# --- Segnali registrati --------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_positions(positions: PackedVector2Array) -> void:
	_positions = positions
	if positions.size() > MEDUSA:
		_position_log.append([_time, positions[MEDUSA]])


func _on_technique_launched(slot: int, _technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	_launches[slot] = [_time, origin, a, b]


func _on_area_damage_requested(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, attack: AttackInfo) -> void:
	_area_hits.append([_time, shape, a, size, attack])
	if attack.technique != null and attack.can_react:
		var slot: int = _techniques.find(attack.technique)
		if slot != -1:
			_launch_hits[slot] = [attack, size, shape, a, _time]


func _on_base_area_attack_fired(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if attack.source == MEDUSA:
		_base_hits.append([_time, shape, a, b, size, attack])


func _on_vortex_changed(active: bool, center: Vector2, radius: float, pull_speed: float, source: int, technique: TechniqueData) -> void:
	_vortices.append([_time, active, center, radius, pull_speed, source, technique])


func _on_sphere_dropped(center: Vector2, radius: float, pulse: AttackInfo, pulse_seconds: float, seconds: float, burst: AttackInfo) -> void:
	_spheres.append([_time, center, radius, pulse, pulse_seconds, seconds, burst])


# --- Aiuti -----------------------------------------------------------------------

func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


# A che punto è l'impresa dei risucchiati (il numero prima della barra nell'HUD).
func _pulled_progress() -> int:
	var text: String = evolution.progress_text(MEDUSA)
	var slash: int = text.find("/")
	if slash == -1:
		return -1
	var space: int = text.rfind(" ", slash)
	return text.substr(space + 1, slash - space - 1).to_int()


# Gli scatti di Fare materno (linee dell'attacco base della medusa) da from.
func _rushes_since(from: float) -> Array:
	return _base_hits.filter(func(h: Array) -> bool: return h[0] >= from and h[1] == TechniqueData.Shape.LINE)


# Dov'era la medusa al tempo time (l'ultima posizione registrata prima).
func _position_at(time: float) -> Vector2:
	var found: Vector2 = _positions[MEDUSA]
	for entry: Array in _position_log:
		if entry[0] >= time:
			break
		found = entry[1]
	return found


# Un centro per il Gorgo a tiro della medusa, su un nemico lontano almeno
# from_tamer dal domatore che ne ha attorno almeno GORGO_MIN_INSIDE dentro il
# raggio (con sparse: e almeno GORGO_KEEP_MIN da tenere, vedi _sparse_in_circle).
func _gorgo_center(technique: TechniqueData, from_tamer: float = 3.0, sparse: bool = false) -> Vector2:
	var waited: float = 0.0
	var best: Vector2 = Vector2.INF
	while waited < WAIT_LIMIT:
		var origin: Vector2 = _positions[MEDUSA]
		var skip: float = from_tamer
		while true:
			var enemy: Vector2 = horde.nearest_enemy_position(_tamer_pos, 1000.0, skip)
			if not enemy.is_finite() or _tamer_pos.distance_to(enemy) > origin.distance_to(_tamer_pos) + technique.attack_range:
				break
			skip = _tamer_pos.distance_to(enemy) + 0.001
			if origin.distance_to(enemy) > technique.attack_range:
				continue
			if _count_near(enemy, technique.radius) >= GORGO_MIN_INSIDE and (not sparse or _sparse_in_circle(enemy, technique.radius).size() >= GORGO_KEEP_MIN):
				best = enemy
				break
		if best.is_finite():
			return best
		await _wait(0.1)
		waited += 0.1
	return _tamer_pos + Vector2.UP * 3.0


# Fino a count nemici lontani almeno min_distance dal domatore e almeno
# spacing fra loro (aspetta al massimo WAIT_LIMIT che ce ne siano abbastanza).
func _spread_enemies(min_distance: float, spacing: float, count: int) -> PackedVector2Array:
	var found: PackedVector2Array = PackedVector2Array()
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		found.clear()
		var skip: float = min_distance
		while found.size() < count:
			var enemy: Vector2 = horde.nearest_enemy_position(_tamer_pos, 1000.0, skip)
			if not enemy.is_finite():
				break
			skip = _tamer_pos.distance_to(enemy) + 0.001
			var apart: bool = true
			for other: Vector2 in found:
				apart = apart and other.distance_to(enemy) >= spacing
			if apart:
				found.append(enemy)
		if found.size() >= count:
			break
		await _wait(0.1)
		waited += 0.1
	return found


# Fino a GORGO_KEEP_MAX nemici dentro il cerchio, lontani almeno
# GORGO_KEEP_FROM_CENTER dal centro e GORGO_KEEP_SPACING fra loro.
func _sparse_in_circle(center: Vector2, radius: float) -> PackedVector2Array:
	var kept: PackedVector2Array = PackedVector2Array()
	var skip: float = GORGO_KEEP_FROM_CENTER
	while kept.size() < GORGO_KEEP_MAX:
		var enemy: Vector2 = horde.nearest_enemy_position(center, radius - GORGO_KEEP_INSET, skip)
		if not enemy.is_finite():
			break
		skip = center.distance_to(enemy) + 0.001
		var apart: bool = true
		for other: Vector2 in kept:
			apart = apart and other.distance_to(enemy) >= GORGO_KEEP_SPACING
		if apart:
			kept.append(enemy)
	return kept


# Toglie (un colpo enorme senza autore, uno per nemico) tutti i nemici entro
# radius da center, tranne quelli nei punti di keep. Tutto nello stesso frame:
# nessuno si muove nel frattempo.
func _clear_circle_except(center: Vector2, radius: float, keep: PackedVector2Array) -> void:
	# Più passate: due nemici alla stessa distanza dal centro, la prima volta,
	# ne lascerebbero uno (l'orda risponde con uno solo); i tolti non contano più.
	for pass_number: int in 5:
		var doomed: PackedVector2Array = PackedVector2Array()
		var skip: float = 0.0
		while doomed.size() < 2000:
			var enemy: Vector2 = horde.nearest_enemy_position(center, radius, skip)
			if not enemy.is_finite():
				break
			skip = center.distance_to(enemy) + 0.0001
			if not keep.has(enemy):
				doomed.append(enemy)
		if doomed.is_empty():
			return
		for point: Vector2 in doomed:
			var kill: AttackInfo = AttackInfo.new(1000000.0, null, false)
			kill.leaves_mark = false
			kill.single_target = true
			horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, point, point, 0.01, kill)


# Quanti nemici entro radius da point (come li conta la squadra).
func _count_near(point: Vector2, radius: float) -> int:
	var found: int = 0
	var skip: float = 0.0
	while found < 300:
		var enemy: Vector2 = horde.nearest_enemy_position(point, radius, skip)
		if not enemy.is_finite():
			break
		found += 1
		skip = point.distance_to(enemy) + 0.001
	return found


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= NUMBER_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


# Aspetta che le tecniche siano pronte e che i loro mostri siano liberi.
func _wait_ready(slots: Array) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		var ready_now: bool = true
		for slot: int in slots:
			if slot >= 0 and slot < _cooldowns.size() and _cooldowns[slot] > 0.0:
				ready_now = false
		if ready_now and squad._held[MEDUSA] == 0:
			break
		await get_tree().process_frame
		waited += get_process_delta_time()
	await _wait(0.4)


# Lancio verso il nemico più vicino: in coda a Focus chiuso, così parte subito.
func _cast(slot: int) -> void:
	var technique: TechniqueData = _techniques[slot]
	var origin: Vector2 = _positions[_owner_slots[slot]]
	var nearest: Vector2 = horde.nearest_enemy_position(origin, 1000.0)
	var toward: Vector2 = nearest if nearest.is_finite() else origin + Vector2.UP
	var direction: Vector2 = toward - origin
	direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.UP
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			_cast_at(slot, origin + (toward - origin).limit_length(technique.attack_range))
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			_launch_hits.erase(slot)
			_launches.erase(slot)
			squad.on_technique_confirmed(slot, origin, origin + direction * technique.attack_range)
		_:
			_cast_at(slot, origin)


# Un cerchio mirato nel punto center.
func _cast_at(slot: int, center: Vector2) -> void:
	_launch_hits.erase(slot)
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, center, center)


# Lo slot della mossa move (il file) del mostro m (-1 se non ce l'ha).
func _slot_of_move(m: int, move: TechniqueData) -> int:
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m and _techniques[slot].source_file() == move:
			return slot
	return -1


# Se il mostro m ha nei suoi posti proprio le mosse expected (i file), in
# quest'ordine e nessun'altra.
func _has_moves(m: int, expected: Array[TechniqueData]) -> bool:
	var moves: Array[TechniqueData] = []
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m:
			moves.append(_techniques[slot].source_file())
	return moves == expected


# Le mosse del mostro m, in parole (per i controlli).
func _moves_text(m: int) -> String:
	var names: PackedStringArray = PackedStringArray()
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m:
			names.append(_techniques[slot].display_name)
	return ", ".join(names) if not names.is_empty() else "nessuna"


# I nomi delle mosse expected, per la frase del controllo.
func _names_of(expected: Array[TechniqueData]) -> String:
	var names: PackedStringArray = PackedStringArray()
	for move: TechniqueData in expected:
		names.append(move.display_name)
	return ", ".join(names)
