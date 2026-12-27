extends CanvasLayer
## Scena di prova del passo 26g: gli stadi 2 e 3 della linea della tartaruga
## alligatore cyborg (Ferruga → Elmuga → Fortezzuga). Squadra: la tartaruga e
## il colibrì (serve la sua passiva In formazione, che reagisce agli scatti
## degli alleati; Aria e Metallo non reagiscono fra loro, così i numeri del
## danno restano esatti).
## Porta la tartaruga allo stadio 2 (livello 5) col sistema Evoluzione vero;
## controlla nome, tecniche e movimento; lancia la Carica d'acciaio, la prova
## con In formazione del colibrì, poi guarda che la Bear Trap afferri un nemico
## solo. Poi la porta allo stadio 3 (livello 12; evolvendo la passiva resta
## quella), lancia Hedgehog (dal passo M23 un anello di spuntoni che ferma i
## nemici e ferisce chi lo colpisce) e prova la Luce esca (si ferma, attira, i
## terrorizzati ne scappano, una mossa che la sposta la spegne). Alla fine
## l'anteprima della mira e le 2 carte.
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Tartaruga stadi 2-3: tutto come previsto" oppure l'elenco di cosa non va.
## Con -- --quit-at-end si chiude da sola.
## Dal passo M4 (quattro posti) la tartaruga parte coi posti pieni: le sue 2
## firme (Bear Trap, Clamp Down) e 2 mosse del gruppo d'inizio; evolvendo non
## arriva niente (i suoi stadi 2 e 3 non hanno firme). Le mosse attese si
## calcolano dai dati; la prova le dà a inizio run (set_start_moves) le prime 2
## del gruppo d'inizio ma con dentro di sicuro Battering Ram (stadio 2) e
## Hedgehog (stadio 3), che le servono (_start_moves_for): dal passo M3 il
## gruppo d'inizio ha Caltrops al secondo posto, prima di Hedgehog.
##
## Per avere situazioni sicure (non lasciate al caso) la prova:
## - usa nemici di prova robusti (300 HP) e, solo per Hedgehog, anche un
##   nemico fragile (1 HP), messo a mano appena fuori dall'anello;
## - ferma i nemici con uno stordimento senza autore quando conta dove sono;
## - segue i nemici uno per uno leggendo i dati dell'orda (solo la prova lo
##   fa: i sistemi no) per vedere chi viene tirato, chi scappa, chi è inchiodato
##   o stordito;
## - per non aspettare le ricariche le azzera lei (le tecniche le lancia
##   comunque la squadra, dalla coda), e decide lei quando si accende la Luce
##   esca (la prima: le altre arrivano da sole).
##
## -- --pose=1 (Carica d'acciaio), --pose=2 (Dominio minerale) o --pose=3 (Luce
## esca): niente prove, solo quella cosa ripetuta, per guardarla.

## Tolleranza relativa sui numeri; tolleranza sui tempi (secondi di gioco).
const NUMBER_TOLERANCE: float = 0.01
const TIME_TOLERANCE: float = 0.15
## Per quanti secondi di gioco aspettare al massimo una ricarica o un evento.
const WAIT_LIMIT: float = 30.0
## I mostri della squadra.
const TARTARUGA: int = 0
const COLIBRI: int = 1
## Le mosse che la prova usa (i file).
const BEAR_TRAP: TechniqueData = preload("res://data/moves/signatures/bear_trap.tres")
const CLAMP_DOWN: TechniqueData = preload("res://data/moves/signatures/clamp_down.tres")
const BATTERING_RAM: TechniqueData = preload("res://data/moves/body/battering_ram.tres")
const HEDGEHOG: TechniqueData = preload("res://data/moves/metal/hedgehog.tres")
## I tipi di nemico della scena: quello di prova e quello fragile.
const PLAIN_KIND: int = 0
const FRAGILE_KIND: int = 1
## Il raggio dei nemici di prova (nei dati della scena).
const ENEMY_RADIUS: float = 0.4
## Lo stordimento senza autore che ferma i nemici, e quello corto per la Bear
## Trap (deve finire prima della tagliola).
const FREEZE_SECONDS: float = 7.0
const SHORT_FREEZE: float = 0.8
## Un punto "è lì" se dista meno di tanto (unità).
const SAME_POINT: float = 0.1
## Gli HP del domatore durante le prove.
const TAMER_HP: int = 100000
## Un colpo che uccide di sicuro (nessun autore).
const KILL_DAMAGE: float = 10000000.0
## Per tenere spenta la Luce esca mentre si prova altro (secondi di cammino).
const LURE_OFF: float = 1000.0
## Luce esca: il terrore corto della seconda prova (finisce prima della luce).
const SHORT_TERROR: float = 0.8
## Cosa fa la prova quando la Luce esca si accende.
const LURE_ACTION_NONE: int = 0
const LURE_ACTION_FREEZE: int = 1
const LURE_ACTION_TERROR: int = 2
## Bear Trap: quanti nemici almeno, e quanto vicini fra loro, dove scatta.
const TRAP_CROWD: int = 3
const TRAP_CROWD_RADIUS: float = 2.0

static var _quit_at_end: bool = false
static var _pose: int = 0

## Tartaruga, colibrì.
@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var tamer: Tamer
@export var evolution: EvolutionSystem
@export var effects: AttackEffects
## Ogni quanti secondi arrivano altri nemici di prova, e quanti; solo se in
## tutto sono meno di max_enemies.
@export var spawn_every: float = 2.0
@export var spawn_amount: int = 30
@export var max_enemies: int = 150

var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _data: MonsterData
## Le mosse d'inizio date dalla prova al mostro della linea.
var _start: Array[TechniqueData] = []
var _techniques: Array[TechniqueData] = []  # quelle in campo, dalla squadra
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _names: PackedStringArray = PackedStringArray()
var _passives: Array[PassiveData] = []
var _tamer_pos: Vector2 = Vector2.ZERO
var _enemy_count: int = 0
var _time: float = 0.0
var _spawn_left: float = 0.0
var _spawning: bool = true
var _label: Label
var _current: String = ""
var _offered: bool = false
# Attacchi base fermi (Hedgehog: nessuno colpisce o sposta i nemici messi a
# mano).
var _attacks_frozen: bool = false

# Quello che si registra mentre si prova.
var _launches: Dictionary = {}  # slot -> [tempo, origine, a, b, frame]
var _area_hits: Array = []  # dal combattimento: [tempo, forma, a, misura, colpo, frame, b]
var _traps_placed: Array = []  # [tempo, frame, centro, raggio, secondi]
var _traps_removed: Array = []  # [tempo, frame, centro]
var _traps_sprung: Array = []  # [tempo, frame, punto]
var _trap_counts: Array = []  # [frame, quante]
var _spreads: Array = []  # Dominio minerale: [tempo, frame, punto, raggio, secondi, autore]
var _kills: Array = []  # [tempo, frame, autore, tecnica, causa, punto]
var _ground: Array = []  # aree a terra: [tempo, frame, forma, a, misura, secondi, variante]
var _lures: Array = []  # [tempo, frame, mostro, accesa, centro, raggio, velocità, secondi, dov'era la tartaruga]
var _pulled: Array = []  # [tempo, frame, quanti, autore, tecnica]
var _terrified: Array = []  # [tempo, frame, quanti, autore]
var _reported: Array = []  # [frame, punto, danno] dall'orda
# In formazione: cosa fa il colibrì nel frame in cui la tartaruga lancia una
# tecnica. slot -> [tempo, frame, scatta, è In formazione, verso dove, il
# nemico più vicino al punto d'arrivo, punto d'arrivo].
var _formation_probes: Dictionary = {}
# Luce esca: cosa fa la prova quando si accende, e i nemici (indice -> punto)
# fotografati in quel momento.
var _lure_action: int = LURE_ACTION_NONE
var _lure_snapshot: Dictionary = {}
# Dov'è la tartaruga frame per frame mentre la luce è accesa.
var _lure_track: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_data = squad_members[TARTARUGA]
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
	squad.monster_names_changed.connect(func(names: PackedStringArray) -> void: _names = names)
	squad.passives_changed.connect(func(passives: Array[PassiveData]) -> void: _passives = passives.duplicate())
	squad.technique_launched.connect(_on_technique_launched)
	squad.lure_changed.connect(_on_lure_changed)
	combat.area_damage_requested.connect(func(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
		_area_hits.append([_time, shape, a, size, attack, Engine.get_process_frames(), b]))
	combat.trap_placed.connect(func(center: Vector2, radius: float, seconds: float, _color: Color) -> void:
		_traps_placed.append([_time, Engine.get_process_frames(), center, radius, seconds]))
	combat.trap_removed.connect(func(center: Vector2) -> void: _traps_removed.append([_time, Engine.get_process_frames(), center]))
	combat.trap_sprung.connect(func(point: Vector2) -> void: _traps_sprung.append([_time, Engine.get_process_frames(), point]))
	combat.traps_changed.connect(func(count: int) -> void: _trap_counts.append([Engine.get_process_frames(), count]))
	combat.kill_terror_spread.connect(func(point: Vector2, radius: float, seconds: float, source: int) -> void:
		_spreads.append([_time, Engine.get_process_frames(), point, radius, seconds, source]))
	combat.ground_area_started.connect(func(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, seconds: float, _color: Color, vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void:
		_ground.append([_time, Engine.get_process_frames(), shape, a, size, seconds, vfx]))
	horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	horde.enemies_hit.connect(_on_enemies_hit)
	horde.enemies_defeated_by.connect(_on_defeated)
	horde.enemies_pulled.connect(func(count: int, source: int, technique: TechniqueData) -> void:
		_pulled.append([_time, Engine.get_process_frames(), count, source, technique]))
	horde.enemies_terrified.connect(func(count: int, source: int) -> void:
		_terrified.append([_time, Engine.get_process_frames(), count, source]))
	evolution.evolution_offered.connect(func(_monster: int, _monster_data: MonsterData, _from: int, _to: int, _how: String) -> void:
		_offered = true)
	tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	# Il domatore non deve morire durante le prove.
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	# Le mosse d'inizio: quelle dei dati, con dentro quelle che servono.
	_start = _start_moves_for(_data, [BATTERING_RAM, HEDGEHOG] as Array[TechniqueData])
	squad.set_start_moves(TARTARUGA, _start)
	# Nessuna passiva scelta all'inizio: la mette la prova quando serve.
	squad.on_squad_chosen(squad_members)
	horde.spawn(spawn_amount * 2, PLAIN_KIND)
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
		if _spawning and _enemy_count < max_enemies:
			horde.spawn(spawn_amount, PLAIN_KIND)
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)
	if _attacks_frozen and squad._attack_timer.size() == squad_members.size():
		for m: int in squad_members.size():
			squad._attack_timer[m] = INF
	if squad._lure_left.size() > TARTARUGA and squad._lure_left[TARTARUGA] > 0.0:
		_lure_track.append(_turtle_world())
	var shown: String = _names[TARTARUGA] if _names.size() > TARTARUGA else ""
	_label.text = "Tartaruga, stadi 2 e 3: %s\n%s\n%s\nNemici: %d" % [shown, _current, evolution.progress_text(TARTARUGA), _enemy_count]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Tartaruga stadi 2-3: squadra %s, %s." % [_data.name_at(0), squad_members[COLIBRI].name_at(0)])
	await _wait(3.0)
	var stage_2: StageData = _data.stages[1]
	var stage_3: StageData = _data.stages[2]
	_check("stadio 1", "cammina verso l'orda (WALK_TO_HORDE)", squad._behavior(TARTARUGA) == MonsterData.Behavior.WALK_TO_HORDE, "movimento %d" % squad._behavior(TARTARUGA))
	var full: Array[TechniqueData] = _expected_moves(_data, _start, 0)
	_check("stadio 1", "parte coi %d posti pieni: %s" % [squad.config.move_slots, _names_of(full)], _has_moves(TARTARUGA, full) and full.size() == squad.config.move_slots and full.has(BATTERING_RAM) and full.has(HEDGEHOG), "mosse: %s" % _moves_text(TARTARUGA))
	_check("stadio 1", "le firme sono Bear Trap e Clamp Down", squad.signatures_of(TARTARUGA) == ([BEAR_TRAP, CLAMP_DOWN] as Array[TechniqueData]), "firme: %d" % squad.signatures_of(TARTARUGA).size())
	_check("stadio 1", "l'HUD dice Evolve: Liv. %d" % stage_2.evolution_level, evolution.progress_text(TARTARUGA) == "Evolve: Liv. %d" % stage_2.evolution_level, evolution.progress_text(TARTARUGA))

	_current = "stadio 2"
	print("Stadio 2: %s" % stage_2.display_name)
	evolution.on_monster_level_changed(TARTARUGA, stage_2.evolution_level, 0.0, 1.0)
	await _evolve(1)
	var charge: int = _slot_of_move(TARTARUGA, BATTERING_RAM)
	_check("stadio 2", "nessuna mossa nuova (Battering Ram c'è dall'inizio): %s" % _names_of(full), _has_moves(TARTARUGA, full) and _data.stage_signature_moves(1).is_empty() and full == _expected_moves(_data, _start, 1), "mosse: %s" % _moves_text(TARTARUGA))
	_check("stadio 2", "si chiama %s" % stage_2.display_name, _names.size() > TARTARUGA and _names[TARTARUGA] == stage_2.display_name, "nome: %s" % (_names[TARTARUGA] if _names.size() > TARTARUGA else "?"))
	_check("stadio 2", "cammina ancora verso l'orda (WALK_TO_HORDE)", squad._behavior(TARTARUGA) == MonsterData.Behavior.WALK_TO_HORDE, "movimento %d" % squad._behavior(TARTARUGA))
	_check("stadio 2", "l'HUD dice Evolve: Liv. %d" % stage_3.evolution_level, evolution.progress_text(TARTARUGA) == "Evolve: Liv. %d" % stage_3.evolution_level, evolution.progress_text(TARTARUGA))
	if charge == -1:
		_report()
		return
	var trap: int = _slot_of_move(TARTARUGA, BEAR_TRAP)
	squad.set_passive(TARTARUGA, null)
	await _test_charge(charge)
	await _test_formation(charge)
	await _test_trap(trap)

	_current = "stadio 3"
	print("Stadio 3: %s" % stage_3.display_name)
	squad.set_passive(TARTARUGA, null)
	evolution.on_monster_level_changed(TARTARUGA, stage_3.evolution_level, 0.0, 1.0)
	await _evolve(2)
	var domain: int = _slot_of_move(TARTARUGA, HEDGEHOG)
	_check("stadio 3", "nessuna mossa nuova (Hedgehog c'è dall'inizio): %s" % _names_of(full), _has_moves(TARTARUGA, full) and _data.stage_signature_moves(2).is_empty() and full == _expected_moves(_data, _start, 2), "mosse: %s" % _moves_text(TARTARUGA))
	_check("stadio 3", "si chiama %s" % stage_3.display_name, _names.size() > TARTARUGA and _names[TARTARUGA] == stage_3.display_name, "nome: %s" % (_names[TARTARUGA] if _names.size() > TARTARUGA else "?"))
	_check("stadio 3", "si muove con la Luce esca (LURE_LIGHT)", squad._behavior(TARTARUGA) == MonsterData.Behavior.LURE_LIGHT, "movimento %d" % squad._behavior(TARTARUGA))
	_check("stadio 3", "l'HUD non dice più niente (stadio finale)", evolution.progress_text(TARTARUGA) == "", evolution.progress_text(TARTARUGA))
	_check("stadio 3", "la prima Luce esca arriva dopo %.0f s di cammino" % _data.lure_interval, _near(squad._check_timer[TARTARUGA], _data.lure_interval) or squad._check_timer[TARTARUGA] < _data.lure_interval, "mancano %.2f s" % squad._check_timer[TARTARUGA])
	if domain == -1:
		_report()
		return
	# La Luce esca resta spenta finché non la si prova.
	squad._check_timer[TARTARUGA] = LURE_OFF
	squad.set_passive(TARTARUGA, null)
	await _test_domain(domain)
	await _test_lure()
	await _test_lure_terror()
	_test_preview(charge, domain)
	_test_cards(charge, domain)
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Tartaruga stadi 2-3: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Tartaruga stadi 2-3: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_current = "finito: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()


# Come nel gioco: il sistema Evoluzione apre l'evoluzione (qui si aspetta che
# la offra) e si conferma; la Squadra cambia stadio, e la passiva che la
# tartaruga aveva resta quella.
func _evolve(stage: int) -> void:
	var passive: PassiveData = _data.passives[0]
	squad.set_passive(TARTARUGA, passive)
	await _wait_offered()
	_check("stadio %d" % (stage + 1), "l'evoluzione parte", _offered, "")
	_offered = false
	evolution.on_confirmed()
	await _wait(0.2)
	_check("stadio %d" % (stage + 1), "la passiva resta %s" % passive.display_name, _passives.size() > TARTARUGA and _passives[TARTARUGA] == passive, "attiva: %s" % (_passives[TARTARUGA].display_name if _passives.size() > TARTARUGA and _passives[TARTARUGA] != null else "nessuna"))


func _wait_offered(limit: float = 3.0) -> void:
	var waited: float = 0.0
	while not _offered and waited < limit:
		await _wait(0.05)
		waited += 0.05


# Per guardare: la Carica d'acciaio, Dominio minerale o la Luce esca, ripetuti.
# Anche qui la tartaruga evolve col sistema Evoluzione (livello 5, poi 12).
func _show_pose() -> void:
	evolution.on_monster_level_changed(TARTARUGA, _data.stages[1].evolution_level, 0.0, 1.0)
	await _wait_offered()
	_offered = false
	evolution.on_confirmed()
	await _wait(0.2)
	if _pose >= 2:
		evolution.on_monster_level_changed(TARTARUGA, _data.stages[2].evolution_level, 0.0, 1.0)
		await _wait_offered()
		_offered = false
		evolution.on_confirmed()
		await _wait(0.2)
	if _pose != 3:
		squad._check_timer[TARTARUGA] = LURE_OFF
	# Un po' di attesa: i nemici arrivano vicino al domatore (si vedono a schermo).
	await _wait(4.0)
	match _pose:
		1:
			_current = "posa: Carica d'acciaio"
		2:
			_current = "posa: Dominio minerale"
		_:
			_current = "posa: Luce esca"
			squad._check_timer[TARTARUGA] = 0.0
	while true:
		match _pose:
			1:
				var slot: int = _slot_of_move(TARTARUGA, BATTERING_RAM)
				_ready_now(slot)
				await _wait_free([TARTARUGA])
				var origin: Vector2 = _turtle_world()
				var enemy: Vector2 = horde.nearest_enemy_position(origin, 20.0)
				var direction: Vector2 = (enemy - origin).normalized() if enemy.is_finite() and enemy.distance_to(origin) > 0.01 else Vector2.RIGHT
				squad.on_technique_confirmed(slot, origin, origin + direction * _techniques[slot].attack_range)
				print("posa: Carica al frame %d" % Engine.get_process_frames())
				await _wait(2.5)
			2:
				var slot: int = _slot_of_move(TARTARUGA, HEDGEHOG)
				_ready_now(slot)
				await _wait_free([TARTARUGA])
				_cast(slot)
				print("posa: Dominio al frame %d" % Engine.get_process_frames())
				await _wait(5.0)
			_:
				await _wait(1.0)


# --- Carica d'acciaio -------------------------------------------------------------

# Si mira una direzione: la tartaruga percorre la linea fino alla gittata alla
# sua velocità di scatto e colpisce chi è sulla linea (il colpo arriva al
# lancio, come Scatto di volpe). Non lascia tagliole.
func _test_charge(slot: int) -> void:
	var group: String = "Carica d'acciaio"
	_current = group
	var technique: TechniqueData = _techniques[slot]
	_ready_now(slot)
	await _wait_free([TARTARUGA])
	await _wait_crowd_near_turtle(technique.attack_range * 0.8, 3)
	_freeze()
	await _wait(0.05)
	var origin: Vector2 = _turtle_world()
	var target: Vector2 = horde.nearest_enemy_position(origin, technique.attack_range * 0.8)
	if not target.is_finite():
		_check(group, "c'è un nemico a tiro", false, "")
		return
	var direction: Vector2 = (target - origin).normalized()
	var end: Vector2 = origin + direction * technique.attack_range
	var placed_before: int = _traps_placed.size()
	# Il nemico mirato: dov'è rispetto alla linea, per vedere se lo scatto lo
	# spinge da parte (Battering Ram, passo M2).
	var target_index: int = -1
	for k: int in horde._count:
		if horde._hp[k] > 0.0 and horde._pos[k].distance_to(target) < 0.001:
			target_index = k
	var side: Vector2 = direction.orthogonal()
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, origin, end)
	var launch: Array = await _wait_launch(slot)
	if launch.is_empty():
		_check(group, "parte", false, "")
		return
	var a: Vector2 = launch[2]
	var b: Vector2 = launch[3]
	_check(group, "si mira una direzione: la linea va dalla tartaruga fino alla gittata (%.1f)" % technique.attack_range, a.distance_to(origin) < 0.01 and _near(a.distance_to(b), technique.attack_range), "lunga %.2f" % a.distance_to(b))
	var hits: Array = _area_hits.filter(func(h: Array) -> bool: return h[5] == launch[4] and (h[4] as AttackInfo).technique == technique)
	var hit_ok: bool = hits.size() == 1
	if hit_ok:
		var attack: AttackInfo = hits[0][4]
		hit_ok = hits[0][1] == TechniqueData.Shape.LINE and (hits[0][2] as Vector2).distance_to(a) < 0.01 and (hits[0][6] as Vector2).distance_to(b) < 0.01 and _near(hits[0][3], technique.width) and _near(attack.damage, technique.damage) and attack.source == TARTARUGA
	_check(group, "nel frame del lancio travolge chi è sulla linea (larga %.2f, danno %.1f)" % [technique.width, technique.damage], hit_ok, "%d colpi" % hits.size())
	# Il nemico mirato (fermo) prende il danno della Carica.
	await _wait(0.05)
	var on_target: Array = _reported.filter(func(r: Array) -> bool: return r[0] >= launch[4] and r[0] <= launch[4] + 2 and (r[1] as Vector2).distance_to(target) < SAME_POINT and _whole_hit(r[2], technique))
	_check(group, "l'orda toglie il danno al nemico sulla linea", not on_target.is_empty(), "")
	# Corre fino in fondo alla velocità dello scatto.
	var arrived: float = -1.0
	var where: Vector2 = Vector2(INF, INF)
	var waited: float = 0.0
	while waited < 3.0:
		if squad._dashing[TARTARUGA] == 0:
			arrived = _time
			where = _turtle_world()
			break
		await get_tree().process_frame
		waited += get_process_delta_time()
	var travel: float = a.distance_to(b) / technique.dash_speed
	_check(group, "si lancia fino in fondo alla velocità %.1f (%.2f s)" % [technique.dash_speed, travel], arrived >= 0.0 and absf(arrived - launch[0] - travel) <= TIME_TOLERANCE and where.distance_to(b) < SAME_POINT, "arrivata dopo %.2f s, a %.2f dalla fine" % [arrived - launch[0], where.distance_to(b)])
	await _wait(0.3)
	_check(group, "non lascia tagliole", _traps_placed.size() == placed_before, "%d tagliole" % (_traps_placed.size() - placed_before))
	# Spinge da parte chi incontra: il colpo lo sa, e il nemico mirato (che
	# stava sulla linea) si sposta di lato, non lungo la linea.
	var pushes: bool = hit_ok and _near((hits[0][4] as AttackInfo).knockback, technique.knockback_distance) and (hits[0][4] as AttackInfo).knockback_sideways and technique.knockback_distance > 0.0
	var sideways: float = 0.0
	var along: float = INF
	var expected_push: float = 0.0
	if target_index != -1 and horde._hp[target_index] > 0.0:
		var moved: Vector2 = horde._pos[target_index] - target
		sideways = absf(moved.dot(side))
		along = absf(moved.dot(direction))
		expected_push = technique.knockback_distance * horde._kind_knockback[horde._type[target_index]]
	_check(group, "spinge da parte chi incontra: il nemico sulla linea va di lato di circa %.1f (più di lato che lungo la linea)" % expected_push, pushes and expected_push > 0.0 and sideways >= expected_push * 0.8 and along <= sideways * 0.5, "di lato %.2f, lungo la linea %.2f" % [sideways, along])


# --- In formazione (colibrì) ------------------------------------------------------

# La Carica d'acciaio è uno scatto di una tecnica: il colibrì con In formazione
# scatta nello stesso frame sul nemico più vicino al punto d'arrivo.
func _test_formation(slot: int) -> void:
	var formation: PassiveData = squad_members[COLIBRI].passives[0]
	var group: String = "In formazione del colibrì"
	_current = group
	if formation.effect != PassiveData.Effect.FORMATION:
		_check(group, "il colibrì ha la passiva", false, formation.display_name)
		return
	squad.set_passive(COLIBRI, formation)
	squad._passive_timer[COLIBRI] = 0.0
	_ready_now(slot)
	await _wait_free([TARTARUGA, COLIBRI])
	# La Carica di prima l'ha portata lontano: qualche volta oltre tutti i nemici, che
	# nascono a caso. Si aspetta che sia di nuovo in mezzo a loro, come per la Carica.
	var technique: TechniqueData = _techniques[slot]
	await _wait_crowd_near_turtle(technique.attack_range * 0.8, 3)
	_freeze()
	await _wait(0.05)
	var origin: Vector2 = _turtle_world()
	var target: Vector2 = horde.nearest_enemy_position(origin, technique.attack_range * 0.8)
	if not target.is_finite():
		_check(group, "c'è un nemico a tiro", false, "")
		squad.set_passive(COLIBRI, null)
		return
	_formation_probes.erase(slot)
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, origin, target)
	await _wait_launch(slot)
	var probe: Array = _formation_probes.get(slot, [])
	_check(group, "la Carica d'acciaio conta come scatto: nello stesso frame il colibrì scatta sul nemico più vicino al punto d'arrivo", not probe.is_empty() and probe[2] and probe[3] and (probe[5] as Vector2).is_finite() and (probe[4] as Vector2).distance_to(probe[5]) < 0.001, "scatta: %s" % (str(probe[2]) if not probe.is_empty() else "?"))
	await _wait(1.5)
	squad.set_passive(COLIBRI, null)
	await _wait_free([TARTARUGA, COLIBRI])


# --- Bear Trap ----------------------------------------------------------------------

# Nemici fermi (per poco), almeno TRAP_CROWD vicini fra loro: la tagliola
# lanciata su uno di loro scatta subito e prende lui solo.
func _test_trap(trap: int) -> void:
	var group: String = "Bear Trap"
	_current = group
	var technique: TechniqueData = _techniques[trap]
	_ready_now(trap)
	await _wait_free([TARTARUGA])
	# Un nemico a tiro con almeno altri 2 vicini.
	var target: Vector2 = Vector2(INF, INF)
	var waited: float = 0.0
	while waited < WAIT_LIMIT and not target.is_finite():
		var origin: Vector2 = _turtle_world()
		var skip: float = 0.0
		while true:
			var enemy: Vector2 = horde.nearest_enemy_position(origin, technique.attack_range * 0.9, skip)
			if not enemy.is_finite():
				break
			skip = origin.distance_to(enemy) + 0.001
			if _enemies_within(enemy, TRAP_CROWD_RADIUS).size() >= TRAP_CROWD:
				target = enemy
				break
		if not target.is_finite():
			await _wait(0.1)
			waited += 0.1
	if not target.is_finite():
		_check(group, "c'è un gruppo di nemici a tiro", false, "")
		return
	_freeze(SHORT_FREEZE)
	_launches.erase(trap)
	squad.on_technique_confirmed(trap, target, target)
	var launch: Array = await _wait_launch(trap)
	var sprung_at: int = -1
	var waited_spring: float = 0.0
	while sprung_at == -1 and waited_spring < 1.0:
		var found: Array = _traps_removed.filter(func(r: Array) -> bool: return not launch.is_empty() and r[1] >= launch[4] and (r[2] as Vector2).distance_to(target) < 0.01)
		if not found.is_empty():
			sprung_at = found[0][1]
		await get_tree().process_frame
		waited_spring += get_process_delta_time()
	if sprung_at == -1:
		_check(group, "la tagliola scatta", false, "")
		return
	await _wait(0.1)
	# Chi ha preso il colpo nel frame dello scatto (il numero del danno della tagliola).
	var struck: Array = _reported.filter(func(r: Array) -> bool: return r[0] >= sprung_at and r[0] <= sprung_at + 2 and (r[1] as Vector2).distance_to(target) <= TRAP_CROWD_RADIUS + ENEMY_RADIUS + 0.2 and _whole_hit(r[2], technique))
	var grab: Array = _area_hits.filter(func(h: Array) -> bool: return h[5] == sprung_at and (h[4] as AttackInfo).technique == technique)
	_check(group, "afferra un nemico solo", struck.size() == 1 and grab.size() == 1 and (grab[0][4] as AttackInfo).single_target, "%d colpiti" % struck.size())
	await _wait(technique.stun_seconds)


# --- Hedgehog (Dominio minerale di prima) --------------------------------------------

# Dal passo M23 Hedgehog è una barriera: un anello di spuntoni attorno a lei
# che resta dove nasce. Nemici fermi attorno a lei: il colpo di lancio
# (danno, armatura rotta) sul cerchio dentro l'anello, e chi è dentro esce
# spinto. Poi due nemici messi a mano appena fuori (uno robusto, uno
# fragile), dalla parte opposta al domatore: camminando verso di lui si
# fermano contro l'anello e lo colpiscono; le spine li feriscono (il fragile
# muore, ucciso da lei con Hedgehog) e nessuno resta terrorizzato.
func _test_domain(slot: int) -> void:
	var group: String = "Hedgehog"
	_current = group
	var technique: TechniqueData = _techniques[slot]
	await _wait_free([TARTARUGA])
	_spawning = false
	_kill_all()
	await _wait(0.3)
	horde.spawn(60, PLAIN_KIND)
	var waited: float = 0.0
	while waited < WAIT_LIMIT and not _domain_crowd_ready(technique):
		await _wait(0.1)
		waited += 0.1
	_check(group, "prima: dentro l'anello che nascerà ci sono almeno 3 nemici", _domain_crowd_ready(technique), "dopo %.1f s" % waited)
	_freeze()
	await _wait(0.05)
	var origin: Vector2 = _turtle_world()
	var kills_before: int = _kills.size()
	var spreads_before: int = _spreads.size()
	var terrified_before: int = _terrified.size()
	_ready_now(slot)
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, origin, origin)
	var launch: Array = await _wait_launch(slot)
	if launch.is_empty():
		_check(group, "parte", false, "")
		return
	var center: Vector2 = launch[2]
	var reach: float = technique.radius + technique.barrier_thickness * 0.5
	var first: Array = _area_hits.filter(func(h: Array) -> bool: return h[5] == launch[4] and (h[4] as AttackInfo).technique == technique)
	var first_ok: bool = first.size() == 1 and center.distance_to(launch[1]) < 0.001
	if first_ok:
		var attack: AttackInfo = first[0][4]
		first_ok = first[0][1] == TechniqueData.Shape.CIRCLE and (first[0][2] as Vector2).distance_to(center) < 0.001 and _near(first[0][3], reach) and _near(attack.damage, technique.damage) and is_zero_approx(attack.armor_break_seconds) and attack.source == TARTARUGA
	_check(group, "senza mira: l'anello nasce attorno a lei, e chi è dentro (raggio %.2f) prende %.1f, senza armatura rotta" % [reach, technique.damage], first_ok, "%d colpi" % first.size())
	var ids: PackedInt32Array = horde.barrier_ids()
	_check(group, "l'orda ha l'anello come ostacolo", ids.size() == 1, str(ids))
	if ids.size() != 1:
		_spawning = true
		return
	var id: int = ids[0]
	await _wait(0.4)
	var outer: float = reach + ENEMY_RADIUS
	var inside: int = 0
	for i: int in horde._count:
		if horde._hp[i] > 0.0 and horde._pos[i].distance_to(center) < outer - 0.08:
			inside += 1
	_check(group, "chi era dentro esce spinto fuori (anche se stordito)", inside == 0, "%d ancora dentro" % inside)
	# Due nemici messi a mano appena fuori, dalla parte opposta al domatore.
	# Gli attacchi base della squadra si fermano: sono gli unici nemici, e un
	# ago della Raffica del colibrì o un morso della tartaruga ucciderebbe il
	# fragile (1 HP) prima che arrivi alle spine (succedeva con la macchina
	# carica, quando il fragile ci mette più frame ad arrivare).
	_attacks_frozen = true
	_kill_all()
	await _wait(0.1)
	var away: Vector2 = center - _tamer_pos
	away = away.normalized() if away.length_squared() > 0.0001 else Vector2.RIGHT
	var plain: int = _place_enemy(PLAIN_KIND, center + away * (outer + 0.05))
	_place_enemy(FRAGILE_KIND, center + away.rotated(0.35) * (outer + 0.05))
	var plain_hp: float = horde._hp[plain]
	var life_before: float = combat.barrier_life(id)
	await _wait(2.0)
	var blocked: bool = horde._pos[plain].distance_to(center) >= outer - 0.08 and horde._pos[plain].distance_to(center) <= outer + 0.3
	_check(group, "chi arriva si ferma contro l'anello e lo colpisce (la vita cala)", blocked and combat.barrier_life(id) < life_before and combat.barrier_life(id) >= 0.0, "a %.2f dal centro, vita %.1f → %.1f" % [horde._pos[plain].distance_to(center), life_before, combat.barrier_life(id)])
	_check(group, "le spine feriscono chi lo colpisce, senza rompergli l'armatura", horde._hp[plain] <= plain_hp - technique.damage + 0.01 and horde._status[plain] & Horde.STATUS_ARMOR_BROKEN == 0, "vita %.1f" % horde._hp[plain])
	var kills: Array = _kills.slice(kills_before)
	var thorn_kills: Array = kills.filter(func(k: Array) -> bool: return k[3] == technique and k[2] == TARTARUGA)
	var killers: PackedStringArray = PackedStringArray()
	for k: Array in kills:
		killers.append("%s con %s" % [_names[k[2]] if k[2] >= 0 and k[2] < _names.size() else "nessuno", (k[3] as TechniqueData).display_name if k[3] != null else "attacco base"])
	_check(group, "il fragile muore sulle spine: ucciso da lei con Hedgehog", thorn_kills.size() >= 1, "%d uccisi dalle spine; uccisi: %s" % [thorn_kills.size(), ", ".join(killers)])
	_check(group, "niente terrore quando uccide (Davide, 2026-12-03)", _spreads.size() == spreads_before and _terrified.slice(terrified_before).filter(func(t: Array) -> bool: return t[3] == TARTARUGA).is_empty(), "")
	_attacks_frozen = false
	for m: int in squad_members.size():
		squad._attack_timer[m] = 0.5
	_spawning = true


# Dentro l'anello che nascerà attorno alla tartaruga ci sono almeno 3
# nemici. Legge i dati dell'orda (solo la prova).
func _domain_crowd_ready(technique: TechniqueData) -> bool:
	var origin: Vector2 = _turtle_world()
	var count: int = 0
	for i: int in horde._count:
		if horde._hp[i] > 0.0 and horde._pos[i].distance_to(origin) <= technique.radius - 0.5:
			count += 1
	return count >= 3


# Un nemico di prova della specie kind in at (solo la prova).
func _place_enemy(kind: int, at: Vector2) -> int:
	horde.spawn(1, kind)
	var i: int = horde._count - 1
	horde._pos[i] = at
	horde._knock[i] = Vector2.ZERO
	return i


# Il danno intero della tecnica: quello dei dati o, su chi ha già l'armatura
# rotta lasciata da un colpo di Metallo di prima (passo M19), quello per
# l'armatura rotta del Metallo.
# Anche chi era già all'amo (da un controllo di prima) prende il colpo intero,
# per il moltiplicatore dell'amo (M15).
func _whole_hit(amount: float, technique: TechniqueData) -> bool:
	for hooked: float in [1.0, maxf(technique.hooked_damage_multiplier, 1.0)]:
		var whole: float = technique.damage * hooked
		if _near(amount, whole) or _near(amount, whole * (1.0 + technique.type.state_amount)):
			return true
	return false


# --- Luce esca ---------------------------------------------------------------------------

# La luce si accende dove è lei; i nemici (fermi) dentro il raggio vengono
# tirati verso di lei, quelli fuori no; lei resta ferma nel mondo anche se il
# domatore cammina; dura lure_seconds; poi riparte e la luce dopo arriva dopo
# lure_interval di cammino.
func _test_lure() -> void:
	var group: String = "Luce esca"
	_current = group
	await _gather_for_lure()
	var lures_before: int = _lures.size()
	_lure_action = LURE_ACTION_FREEZE
	squad._check_timer[TARTARUGA] = 0.0
	var on: Array = await _wait_lure(lures_before, true, 2.0)
	_lure_action = LURE_ACTION_NONE
	if on.is_empty():
		_check(group, "la luce si accende", false, "")
		_spawning = true
		return
	var center: Vector2 = on[4]
	print("    (luce accesa: tartaruga %s, domatore %s, %d nemici entro %.1f)" % [on[8], _tamer_pos, _enemies_within(center, _data.lure_radius).size(), _data.lure_radius])
	_check(group, "si accende dove è lei (raggio %.1f, tira a %.1f, per %.0f s)" % [_data.lure_radius, _data.lure_pull_speed, _data.lure_seconds], center.distance_to(on[8]) < SAME_POINT and _near(on[5], _data.lure_radius) and _near(on[6], _data.lure_pull_speed) and _near(on[7], _data.lure_seconds), "a %.3f da lei" % center.distance_to(on[8]))
	_check(group, "l'orda la prende come un'area che tira e come un punto da cui scappare", horde._pulls.size() == 1 and horde._pulls[0][3] == TARTARUGA and horde._pulls[0][4] == null and horde._flee_active and horde._flee_center.distance_to(center) < 0.001, "%d aree" % horde._pulls.size())
	_check(group, "si vede l'esca attorno a lei", _effect_at(AttackEffects.Sheet.LURE, center), "")
	_lure_track.clear()
	await _wait(0.8)
	var inside: int = 0
	var inside_ok: bool = true
	var outside: int = 0
	var outside_ok: bool = true
	var worst: String = ""
	# Il domatore è un ostacolo per l'orda: chi viene tirato in linea
	# dritta e lo ha sulla strada resta appoggiato a lui (e ci scivola
	# attorno piano). Succede quando la luce è vicina al domatore. Va bene
	# anche così, ma solo se è proprio lì, a contatto (o dietro uno che lo
	# è), col domatore fra lui e la luce.
	var leaning: int = 0
	var tamer_contact: float = tamer.data.radius + ENEMY_RADIUS
	for i: int in _lure_snapshot:
		if i >= horde._count or horde._hp[i] <= 0.0:
			continue
		var before: float = (_lure_snapshot[i] as Vector2).distance_to(center)
		var after: float = horde._pos[i].distance_to(center)
		if before <= _data.lure_radius - 0.3:
			inside += 1
			if after > maxf(before - 1.0, 3.0):
				var at: Vector2 = horde._pos[i]
				if at.distance_to(_tamer_pos) <= tamer_contact + ENEMY_RADIUS * 2.0 + 0.2 and _tamer_in_the_way(at, center, tamer_contact + ENEMY_RADIUS * 2.0):
					leaning += 1
				else:
					inside_ok = false
					worst = "da %.2f a %.2f, a %.2f dal domatore" % [before, after, at.distance_to(_tamer_pos)]
		elif before >= _data.lure_radius + 1.0:
			outside += 1
			if after < before - 0.3:
				outside_ok = false
	if leaning > 0:
		worst = "%d fermati dal domatore in mezzo" % leaning + ("; " + worst if not worst.is_empty() else "")
	_check(group, "i %d nemici fermi dentro il raggio vengono tirati verso di lei" % inside, inside - leaning >= 3 and inside_ok, worst)
	_check(group, "i %d nemici fermi fuori dal raggio no" % outside, outside_ok, "")
	var pulled: int = 0
	for e: Array in _pulled:
		if e[0] >= on[0] and e[3] == TARTARUGA and e[4] == null:
			pulled += e[2]
	_check(group, "l'orda conta i tirati (una volta ciascuno, della tartaruga, senza tecnica)", pulled >= 3 and pulled <= inside + 10, "%d tirati" % pulled)
	# Il domatore cammina: lei resta ferma nel mondo.
	Input.action_press(&"move_right")
	await _wait(0.8)
	Input.action_release(&"move_right")
	var off: Array = await _wait_lure(lures_before, false, _data.lure_seconds + 1.0)
	# Il domatore torna dov'era.
	Input.action_press(&"move_left")
	await _wait(0.8)
	Input.action_release(&"move_left")
	var drift: float = 0.0
	for point: Vector2 in _lure_track:
		drift = maxf(drift, point.distance_to(center))
	_check(group, "mentre è accesa lei sta ferma, anche col domatore che cammina", _lure_track.size() > 10 and drift < 0.001, "si è spostata di %.4f" % drift)
	_check(group, "dura %.0f s" % _data.lure_seconds, not off.is_empty() and absf(off[0] - on[0] - _data.lure_seconds) <= TIME_TOLERANCE, "%.2f s" % ((off[0] - on[0]) if not off.is_empty() else -1.0))
	await _wait(0.05)
	_check(group, "spenta: l'orda non tira più e non c'è più il punto da cui scappare", horde._pulls.is_empty() and not horde._flee_active, "")
	_check(group, "spenta: l'esca non si vede più", not _effect_at(AttackEffects.Sheet.LURE, center), "")
	# La luce dopo, da sola, dopo lure_interval di cammino.
	var again: Array = await _wait_lure(lures_before, true, _data.lure_interval + 2.0, 1)
	_check(group, "riparte e si riaccende da sola dopo %.0f s di cammino" % _data.lure_interval, not again.is_empty() and not off.is_empty() and absf(again[0] - off[0] - _data.lure_interval) <= TIME_TOLERANCE, "dopo %.2f s" % ((again[0] - off[0]) if not again.is_empty() and not off.is_empty() else -1.0))
	await _wait_lure(lures_before, false, _data.lure_seconds + 1.0, 1)
	_spawning = true


# La luce si accende coi nemici terrorizzati (tutti, per SHORT_TERROR): scappano
# anche da lei e non vengono tirati. Poi, a luce accesa, una tecnica che non
# sposta la tartaruga la lascia accesa, una che la sposta la spegne subito.
func _test_lure_terror() -> void:
	var group: String = "Luce esca coi terrorizzati"
	_current = group
	await _gather_for_lure()
	var lures_before: int = _lures.size()
	_lure_action = LURE_ACTION_TERROR
	squad._check_timer[TARTARUGA] = 0.0
	var on: Array = await _wait_lure(lures_before, true, 2.0)
	_lure_action = LURE_ACTION_NONE
	if on.is_empty():
		_check(group, "la luce si accende", false, "")
		_spawning = true
		return
	var center: Vector2 = on[4]
	await _wait(0.5)
	var fleeing: int = 0
	var flee_ok: bool = true
	var worst_flee: String = ""
	for i: int in _lure_snapshot:
		if i >= horde._count or horde._hp[i] <= 0.0:
			continue
		var before: float = (_lure_snapshot[i] as Vector2).distance_to(center)
		if before > _data.lure_radius:
			continue
		fleeing += 1
		var after: float = horde._pos[i].distance_to(center)
		if after < before + 0.3:
			flee_ok = false
			worst_flee = "da %.2f a %.2f" % [before, after]
	_check(group, "i %d terrorizzati vicini scappano anche dall'esca" % fleeing, fleeing >= 3 and flee_ok, worst_flee)
	var pulled_scared: int = 0
	for e: Array in _pulled:
		if e[0] >= on[0] and e[0] < on[0] + SHORT_TERROR - 0.1 and e[3] == TARTARUGA:
			pulled_scared += e[2]
	_check(group, "finché sono terrorizzati l'esca non tira nessuno", pulled_scared == 0, "%d tirati" % pulled_scared)
	var off_end: Array = await _wait_lure(lures_before, false, _data.lure_seconds + 1.0)
	if off_end.is_empty():
		_check(group, "la luce si spegne", false, "")
		_spawning = true
		return
	# Una tecnica che non la sposta (Azzannata) non spegne la luce; la Carica
	# d'acciaio sì, subito.
	await _wait(0.5)
	var lures_mid: int = _lures.size()
	squad._check_timer[TARTARUGA] = 0.0
	var on_again: Array = await _wait_lure(lures_mid, true, 2.0)
	await _wait(0.3)
	var bite: int = _slot_of_move(TARTARUGA, CLAMP_DOWN)
	_ready_now(bite)
	var origin: Vector2 = _turtle_world()
	_launches.erase(bite)
	squad.on_technique_confirmed(bite, origin, origin + Vector2.RIGHT * _techniques[bite].attack_range)
	var bitten: Array = await _wait_launch(bite)
	await _wait(0.2)
	var still_on: bool = squad._lure_left[TARTARUGA] > 0.0 and _lures.size() == lures_mid + 1
	_check(group, "l'Azzannata (non la sposta) parte e la luce resta accesa", not on_again.is_empty() and not bitten.is_empty() and still_on, "")
	var charge: int = _slot_of_move(TARTARUGA, BATTERING_RAM)
	_ready_now(charge)
	await _wait_free([TARTARUGA])
	origin = _turtle_world()
	var asked: float = _time
	_launches.erase(charge)
	squad.on_technique_confirmed(charge, origin, origin + Vector2.LEFT * _techniques[charge].attack_range)
	var off_early: Array = await _wait_lure(lures_mid, false, 1.0)
	_check(group, "la Carica d'acciaio (la sposta) la spegne subito", not on_again.is_empty() and not off_early.is_empty() and off_early[0] - asked <= 0.1 and off_early[0] - on_again[0] < _data.lure_seconds - 0.5, "dopo %.2f s" % ((off_early[0] - asked) if not off_early.is_empty() else -1.0))
	await _wait_free([TARTARUGA])
	squad._check_timer[TARTARUGA] = LURE_OFF
	_spawning = true


# Prepara la Luce esca. La luce la accende la prova, non il cammino: mentre si
# preparano i nemici (anche più di lure_interval di gioco) resta spenta. Nemici
# nuovi, attorno alla tartaruga (nessuno muore mentre si seguono uno per uno).
func _gather_for_lure() -> void:
	squad.set_passive(TARTARUGA, null)
	await _wait_free([TARTARUGA])
	squad._check_timer[TARTARUGA] = LURE_OFF
	await _wait_lure_off()
	_spawning = false
	_kill_all()
	await _wait(0.2)
	horde.spawn(80, PLAIN_KIND)
	await _wait_crowd_near_turtle(_data.lure_radius - 0.5, 8)


# Aspetta il lure_changed numero skip (dopo i primi from) che accende
# (active) o spegne la luce; risponde l'evento (vuoto se non arriva).
func _wait_lure(from: int, active: bool, limit: float, skip: int = 0) -> Array:
	var waited: float = 0.0
	while waited < limit:
		var seen: int = 0
		for k: int in range(from, _lures.size()):
			if _lures[k][3] == active:
				if seen == skip:
					return _lures[k]
				seen += 1
		await get_tree().process_frame
		waited += get_process_delta_time()
	return []


# Se il domatore è sulla strada dritta da from a to: il segmento gli passa a
# meno di reach dal centro.
func _tamer_in_the_way(from: Vector2, to: Vector2, reach: float) -> bool:
	var length: float = from.distance_to(to)
	if length < 0.001:
		return false
	var direction: Vector2 = (to - from) / length
	var rel: Vector2 = _tamer_pos - from
	var along: float = rel.dot(direction)
	return along > 0.0 and along < length and absf(rel.cross(direction)) < reach


# Aspetta che la Luce esca della tartaruga sia spenta (al massimo WAIT_LIMIT s).
func _wait_lure_off() -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT and squad._lure_left[TARTARUGA] > 0.0:
		await get_tree().process_frame
		waited += get_process_delta_time()


# Se adesso si vede un effetto del foglio sheet in point: tra i fogli piatti
# di AttackEffects oppure, se quell'effetto è stato rifatto a volume vero, tra
# quelli del sistema VolumeEffects che gli sta accanto nella scena.
func _effect_at(sheet: int, point: Vector2) -> bool:
	for k: int in effects._active:
		if effects._sheet[k] == sheet and effects._pos[k].distance_to(point) < 0.001 and effects._age[k] < effects._duration[k]:
			return true
	var volumes: VolumeEffects = effects.get_parent().get_node_or_null(^"VolumeEffects") as VolumeEffects
	var volume: VfxVolume = effects._volumes[sheet] if sheet < effects._volumes.size() else null
	if volumes == null or volume == null:
		return false
	for k: int in volumes._effects:
		if volumes._e_volume[k] == volume and volumes._e_pos[k].distance_to(point) < 0.001 and volumes._e_age[k] < volumes._e_duration[k]:
			return true
	return false


# --- Anteprima e carte --------------------------------------------------------------

func _test_preview(charge: int, domain: int) -> void:
	var group: String = "anteprima della mira"
	var preview: AimPreview = AimPreview.new()
	var charge_text: String = preview._detail_of(_techniques[charge])
	var domain_text: String = preview._detail_of(_techniques[domain])
	preview.free()
	_check(group, "Carica d'acciaio: \"%s\"" % charge_text, charge_text.contains("scatto"), "")
	_check(group, "Hedgehog: \"%s\"" % domain_text, not domain_text.contains("rompe l'armatura") and domain_text.contains("anello che ferma i nemici") and domain_text.contains("punge chi lo colpisce") and not domain_text.contains("terrorizza"), "")


func _test_cards(charge: int, domain: int) -> void:
	var group: String = "carte"
	var progression: ProgressionConfig = load("res://data/config/progression.tres") as ProgressionConfig
	var strong: CardData = CardData.technique_card(load("res://data/moves/body/battering_ram.tres") as TechniqueData, &"damage", 1.3, 0.0, "Carica possente")
	var wide: CardData = CardData.technique_card(load("res://data/moves/metal/hedgehog.tres") as TechniqueData, &"radius", 1.25, 0.0, "Dominio esteso")
	# Le carte di tecnica sono state tolte col passo M8 (arrivano i potenziamenti, M9):
	# queste due sono fatte dal codice e passano per la stessa strada.
	_check(group, "nessuna carta di tecnica fra le carte del level-up (%s e %s sono di prova)" % [strong.display_name, wide.display_name], progression.cards.all(func(c: CardData) -> bool: return c.kind != CardData.Kind.TECHNIQUE), "")
	_check(group, "%s è della Carica d'acciaio, %s di Dominio minerale" % [strong.display_name, wide.display_name], strong.technique == _techniques[charge].source_file() and wide.technique == _techniques[domain].source_file(), "")
	var damage_before: float = _techniques[charge].damage
	var radius_before: float = _techniques[domain].radius
	squad.on_card_applied(strong)
	squad.on_card_applied(wide)
	_check(group, "%s: danno della Carica %.1f → %.1f" % [strong.display_name, damage_before, damage_before * strong.multiplier], _near(_techniques[charge].damage, damage_before * strong.multiplier), "%.2f" % _techniques[charge].damage)
	_check(group, "%s: raggio del Dominio %.2f → %.2f" % [wide.display_name, radius_before, radius_before * wide.multiplier], _near(_techniques[domain].radius, radius_before * wide.multiplier), "%.2f" % _techniques[domain].radius)


# --- Segnali registrati --------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_technique_launched(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	var frame: int = Engine.get_process_frames()
	_launches[slot] = [_time, origin, a, b, frame]
	if slot >= _owner_slots.size() or _owner_slots[slot] != TARTARUGA:
		return
	# In formazione: cosa fa il colibrì in questo stesso frame, e qual è il
	# nemico più vicino al punto d'arrivo della tartaruga (l'orda non si è mossa).
	var passive: PassiveData = _passives[COLIBRI] if _passives.size() > COLIBRI else null
	var radius: float = passive.radius if passive != null and passive.effect == PassiveData.Effect.FORMATION else 0.0
	var arrival: Vector2 = b if technique.effect == TechniqueData.Effect.DASH or technique.effect == TechniqueData.Effect.DASH_AND_BURN else a
	_formation_probes[slot] = [_time, frame, squad._dashing[COLIBRI] == 1, squad._formation[COLIBRI] == 1, squad._dash_target[COLIBRI], horde.nearest_enemy_position(arrival, radius), arrival]


func _on_lure_changed(monster: int, active: bool, center: Vector2, radius: float, pull_speed: float, seconds: float, _color: Color) -> void:
	_lures.append([_time, Engine.get_process_frames(), monster, active, center, radius, pull_speed, seconds, _turtle_world()])
	if active:
		match _lure_action:
			LURE_ACTION_FREEZE:
				_freeze()
			LURE_ACTION_TERROR:
				var fear: AttackInfo = AttackInfo.new(0.0, null, false)
				fear.leaves_mark = false
				fear.terror_seconds = SHORT_TERROR
				horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, center, center, 1000.0, fear)
		_lure_snapshot = _alive_positions()


func _on_enemies_hit(positions: PackedVector2Array, amounts: PackedFloat32Array, _colors: PackedColorArray, _weak: PackedByteArray) -> void:
	var frame: int = Engine.get_process_frames()
	for k: int in positions.size():
		_reported.append([frame, positions[k], amounts[k]])
	# Si tengono solo i numeri recenti.
	if _reported.size() > 20000:
		_reported = _reported.slice(10000)


func _on_defeated(sources: PackedInt32Array, techniques: Array[TechniqueData], _kinds: Array[EnemyData], _corrupted: PackedByteArray, causes: PackedByteArray, positions: PackedVector2Array) -> void:
	var frame: int = Engine.get_process_frames()
	for k: int in sources.size():
		_kills.append([_time, frame, sources[k], techniques[k], causes[k], positions[k]])


# --- Aiuti -----------------------------------------------------------------------

func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _turtle_world() -> Vector2:
	return squad._world_positions[TARTARUGA]


# I nemici vivi, indice -> punto (dai dati dell'orda: solo la prova li legge).
func _alive_positions() -> Dictionary:
	var positions: Dictionary = {}
	for i: int in horde._count:
		if horde._hp[i] > 0.0:
			positions[i] = horde._pos[i]
	return positions


# Ferma tutti i nemici: uno stordimento senza autore, senza danno né segno.
func _freeze(seconds: float = FREEZE_SECONDS) -> void:
	var hold: AttackInfo = AttackInfo.new(0.0, null, false)
	hold.leaves_mark = false
	hold.stun_seconds = seconds
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 1000.0, hold)


# Aspetta che entro radius da point ci siano almeno count nemici.
func _wait_crowd_around(point: Vector2, radius: float, count: int) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT and _enemies_within(point, radius).size() < count:
		await _wait(0.1)
		waited += 0.1


# Aspetta che entro radius dalla tartaruga (dov'è a ogni momento: cammina) ci
# siano almeno count nemici.
func _wait_crowd_near_turtle(radius: float, count: int) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT and _enemies_within(_turtle_world(), radius).size() < count:
		await _wait(0.1)
		waited += 0.1


# I punti dei nemici entro radius da point (come li cerca la squadra).
func _enemies_within(point: Vector2, radius: float) -> PackedVector2Array:
	var found: PackedVector2Array = PackedVector2Array()
	var skip: float = 0.0
	while found.size() < 500:
		var enemy: Vector2 = horde.nearest_enemy_position(point, radius, skip)
		if not enemy.is_finite():
			break
		found.append(enemy)
		skip = point.distance_to(enemy) + 0.0001
	return found


# Toglie tutti i nemici (un colpo enorme senza autore attorno al domatore).
func _kill_all() -> void:
	_kill_around(_tamer_pos, 1000.0)


# Toglie i nemici entro radius da point (un colpo senza autore).
func _kill_around(point: Vector2, radius: float) -> void:
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, point, point, radius, kill)


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= NUMBER_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


# Aspetta che la tecnica slot parta (al massimo 3 s): risponde il lancio.
func _wait_launch(slot: int) -> Array:
	var waited: float = 0.0
	while not _launches.has(slot) and waited < 3.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	return _launches.get(slot, [])


# Per non aspettare la ricarica: la tecnica torna pronta subito (la lancia
# comunque la squadra, dalla coda).
func _ready_now(slot: int) -> void:
	if slot >= 0 and slot < squad._cooldown_left.size():
		squad._cooldown_left[slot] = 0.0


# Aspetta che i mostri dati non abbiano tecniche in coda e non stiano scattando.
func _wait_free(members: Array) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		var free: bool = true
		for m: int in members:
			if squad._held[m] == 1:
				free = false
		if free:
			return
		await get_tree().process_frame
		waited += get_process_delta_time()


# Lancio senza mira: in coda a Focus chiuso, così parte subito.
func _cast(slot: int) -> void:
	var origin: Vector2 = squad._world_positions[_owner_slots[slot]]
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, origin, origin)


# Le mosse d'inizio che la prova dà al mostro data: le prime start_move_count
# del suo gruppo d'inizio che hanno un file (come a inizio run), ma con dentro
# di sicuro le mosse needed che servono alle prove: quella che manca prende il
# posto dell'ultima che non serve.
func _start_moves_for(data: MonsterData, needed: Array[TechniqueData]) -> Array[TechniqueData]:
	var count: int = squad.config.start_move_count
	var list: Array[TechniqueData] = data.first_start_moves(count)
	for move: TechniqueData in needed:
		if list.has(move) or data.signature_moves_at(0).has(move):
			continue
		if list.size() >= count:
			for k: int in range(list.size() - 1, -1, -1):
				if not needed.has(list[k]):
					list.remove_at(k)
					break
		list.append(move)
	return list


# Le mosse che il mostro data deve avere allo stadio stage (0 = il primo), dai
# dati: le firme dello stadio 1, le mosse d'inizio start (finché c'è posto),
# poi le firme degli stadi raggiunti, in fondo (qui i posti non si riempiono).
func _expected_moves(data: MonsterData, start: Array[TechniqueData], stage: int) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = data.signature_moves_at(0)
	for move: TechniqueData in start:
		if not list.has(move) and list.size() < squad.config.move_slots:
			list.append(move)
	for k: int in range(1, stage + 1):
		list.append_array(data.stage_signature_moves(k))
	return list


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
