extends CanvasLayer
## Scena di prova del passo 26e: gli stadi 2 e 3 della linea del colibrì-vortice
## (Piumetea → Spillino → Tifoclo). Squadra: il colibrì, il furetto (i suoi
## scatti servono a In formazione) e la talpa (sta nel Perimetro come il
## colibrì: serve a Vento in poppa).
## Porta il colibrì allo stadio 2 (livello 5) col sistema Evoluzione vero;
## controlla nome, tecniche e movimento; lancia il Colpo al cuore e prova Vento
## in poppa e In formazione. Poi lo porta allo stadio 3 con l'impresa vera (15
## nemici sconfitti col Colpo al cuore), lancia la Tempesta di aghi e prova
## Turbine (dal passo M13 al posto di Occhio del ciclone) e Vento che resta,
## senza e con. Alla fine le 2 carte nuove. Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Colibrì stadi 2-3: tutto come previsto" oppure l'elenco di cosa non va.
## Con -- --quit-at-end si chiude da sola.
## Dal passo M4 (quattro posti) il colibrì parte con la firma Wing Frenzy e le
## prime 2 mosse del gruppo d'inizio che hanno un file; allo stadio 2 arriva la
## firma Heartpiercer, allo stadio 3 niente: la Tempesta di aghi si lancia
## perché il colibrì ce l'ha dall'inizio. Le mosse attese si calcolano dai dati
## (firme e gruppo d'inizio); la prova dà a inizio run (set_start_moves) le
## prime 2 del gruppo d'inizio, ma con dentro di sicuro le mosse che le servono
## (_start_moves_for): Needlestorm al colibrì, Blaze Trail al furetto e Boulder
## Toss alla talpa (per In formazione).
##
## Per avere situazioni sicure (non lasciate al caso) la prova:
## - usa nemici di prova robusti (300 HP), e nemici fragili (1 HP) quando
##   servono nemici che muoiono (impresa);
## - ferma i nemici con uno stordimento senza autore quando conta dove sono
##   (Colpo al cuore, In formazione, Tempesta);
## - per non aspettare le ricariche le azzera lei (le tecniche le lancia
##   comunque la squadra, dalla coda), e per la Tempesta tiene il colibrì
##   fermo nel suo punto (niente cambio di posto a metà).
##
## -- --pose=1 (Colpo al cuore), --pose=2 (Tempesta di aghi) o --pose=3 (In
## formazione: il furetto scatta, il colibrì lo segue): niente prove, solo
## quella cosa ripetuta, per guardarla.

## Tolleranza relativa sui numeri; tolleranza sui tempi (secondi di gioco).
const NUMBER_TOLERANCE: float = 0.01
const TIME_TOLERANCE: float = 0.15
## Per quanti secondi di gioco aspettare al massimo una ricarica o un evento.
const WAIT_LIMIT: float = 30.0
## I mostri della squadra.
const COLIBRI: int = 0
const FURETTO: int = 1
const TALPA: int = 2
## Le mosse che la prova usa (i file).
const WING_FRENZY: TechniqueData = preload("res://data/moves/signatures/wing_frenzy.tres")
const NEEDLESTORM: TechniqueData = preload("res://data/moves/air/needlestorm.tres")
const HEARTPIERCER: TechniqueData = preload("res://data/moves/signatures/heartpiercer.tres")
const BLAZE_TRAIL: TechniqueData = preload("res://data/moves/fire/blaze_trail.tres")
const RIPOSTE: TechniqueData = preload("res://data/moves/signatures/riposte.tres")
const BOULDER_TOSS: TechniqueData = preload("res://data/moves/earth/boulder_toss.tres")
## I tipi di nemico della scena: quello di prova e quello fragile.
const PLAIN_KIND: int = 0
const FRAGILE_KIND: int = 1
## Il raggio dei nemici di prova (nei dati della scena).
const ENEMY_RADIUS: float = 0.4
## Lo stordimento senza autore che ferma i nemici.
const FREEZE_SECONDS: float = 6.0
## Quanti nemici almeno a tiro della Tempesta prima di lanciarla; quanti
## nemici fragili per l'impresa.
const STORM_MIN_IN_RANGE: int = 8
const FRAGILE_COUNT: int = 60
## Un punto "è lì" se dista meno di tanto (unità).
const SAME_POINT: float = 0.1
## Un ago va verso un nemico se la sua direzione è quella del nemico entro
## tanto (radianti).
const AIM_SLACK: float = 0.0005
## Gli HP del domatore durante le prove.
const TAMER_HP: int = 100000
## Un colpo che uccide di sicuro (nessun autore).
const KILL_DAMAGE: float = 10000000.0
## Per tenere fermo il colibrì nel suo punto (secondi al prossimo cambio).
const STAY_PLANTED: float = 1000.0
## Turbine: per quanti secondi di gioco guardare le Raffiche, e quanti secondi
## di gioco al massimo fra due aghi della stessa Raffica.
const TURBINE_WATCH: float = 3.0
const BURST_GAP: float = 0.3

static var _quit_at_end: bool = false
static var _pose: int = 0

## Colibrì, furetto, talpa.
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
## Le mosse d'inizio date a ogni mostro (slot -> Array[TechniqueData]).
var _start: Array = [[], [], []]
var _techniques: Array[TechniqueData] = []  # quelle in campo, dalla squadra
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _names: PackedStringArray = PackedStringArray()
var _passives: Array[PassiveData] = []
var _tamer_pos: Vector2 = Vector2.ZERO
var _enemy_count: int = 0
var _time: float = 0.0
var _spawn_left: float = 0.0
var _spawning: bool = true
var _spawn_kind: int = PLAIN_KIND
var _label: Label
var _current: String = ""
var _offered: bool = false
var _offered_how: String = ""
# Battito tenuto fermo a questo valore dalla prova (-1 = libero).
var _held_beat: float = -1.0

# Quello che si registra mentre si prova.
var _launches: Dictionary = {}  # slot -> [tempo, origine, a, b, frame]
var _area_hits: Array = []  # [tempo, forma, a, misura, colpo, frame]
var _shots: Array = []  # colpi che volano del colibrì: [tempo, origine, direzione, colpo, frame, nemico mirato]
var _storm_events: Array = []  # [tempo, frame, secondi che restano]
var _kills: Array = []  # [tempo, autore, tecnica, causa, punto, frame]
var _reported: Array = []  # [frame, punto, danno] dall'orda
var _empowered: Array = []  # [frame, slot, danno x]: Heartpiercer spende il battito (passo M13)
# In formazione: cosa fa il colibrì nel frame in cui un alleato lancia una
# tecnica. slot -> [tempo, frame, scatta, è In formazione, verso dove, il
# nemico più vicino al punto d'arrivo dell'alleato, punto d'arrivo, dov'era
# il colibrì].
var _formation_probes: Dictionary = {}


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_data = squad_members[COLIBRI]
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
	squad.technique_cooldowns_changed.connect(func(remaining: PackedFloat32Array) -> void: _cooldowns = remaining.duplicate())
	squad.monster_names_changed.connect(func(names: PackedStringArray) -> void: _names = names)
	squad.passives_changed.connect(func(passives: Array[PassiveData]) -> void: _passives = passives.duplicate())
	squad.technique_launched.connect(_on_technique_launched)
	squad.technique_empowered.connect(func(slot: int, damage_multiplier: float) -> void:
		_empowered.append([Engine.get_process_frames(), slot, damage_multiplier]))
	squad.base_attack_fired.connect(_on_shot)
	squad.needle_storm_changed.connect(func(monster: int, seconds_left: float) -> void:
		if monster == COLIBRI:
			_storm_events.append([_time, Engine.get_process_frames(), seconds_left]))
	horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	horde.enemies_defeated_by.connect(_on_defeated)
	horde.enemies_hit.connect(_on_enemies_hit)
	combat.area_damage_requested.connect(_on_area_damage_requested)
	evolution.evolution_offered.connect(func(_monster: int, _monster_data: MonsterData, _from: int, _to: int, how: String) -> void:
		_offered = true
		_offered_how = how)
	tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	# Il domatore non deve morire durante le prove.
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	# Le mosse d'inizio: quelle dei dati, con dentro quelle che servono.
	_start[COLIBRI] = _start_moves_for(_data, [NEEDLESTORM] as Array[TechniqueData])
	_start[FURETTO] = _start_moves_for(squad_members[FURETTO], [BLAZE_TRAIL] as Array[TechniqueData])
	_start[TALPA] = _start_moves_for(squad_members[TALPA], [BOULDER_TOSS] as Array[TechniqueData])
	for m: int in _start.size():
		squad.set_start_moves(m, _start[m])
	# Nessuna passiva scelta all'inizio: le mette la prova, una alla volta.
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
			horde.spawn(spawn_amount, _spawn_kind)
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)
	if _held_beat >= 0.0:
		squad._set_heartbeat(COLIBRI, _held_beat)
		squad._heartbeat_idle[COLIBRI] = 0.0
	var shown: String = _names[COLIBRI] if _names.size() > COLIBRI else ""
	_label.text = "Colibrì, stadi 2 e 3: %s\n%s\n%s\nNemici: %d" % [shown, _current, evolution.progress_text(COLIBRI), _enemy_count]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Colibrì stadi 2-3: squadra %s, %s, %s." % [_data.name_at(0), squad_members[FURETTO].name_at(0), squad_members[TALPA].name_at(0)])
	await _wait(3.0)
	var stage_2: StageData = _data.stages[1]
	var stage_3: StageData = _data.stages[2]
	_check("stadio 1", "sta fermo e scatta (PLANT)", squad._behavior(COLIBRI) == MonsterData.Behavior.PLANT, "movimento %d" % squad._behavior(COLIBRI))
	var start: Array[TechniqueData] = _expected_moves(_data, _start[COLIBRI], 0)
	_check("stadio 1", "parte con %s" % _names_of(start), _has_moves(COLIBRI, start) and start.has(NEEDLESTORM) and start.size() < squad.config.move_slots, "mosse: %s" % _moves_text(COLIBRI))
	_check("stadio 1", "la firma è Wing Frenzy", squad.signatures_of(COLIBRI) == ([WING_FRENZY] as Array[TechniqueData]), "firme: %d" % squad.signatures_of(COLIBRI).size())
	_check("stadio 1", "il furetto ha Riposte e Blaze Trail, la talpa Boulder Toss (per In formazione)", _has_moves(FURETTO, _expected_moves(squad_members[FURETTO], _start[FURETTO], 0)) and _slot_of_move(FURETTO, RIPOSTE) != -1 and _slot_of_move(FURETTO, BLAZE_TRAIL) != -1 and _has_moves(TALPA, _expected_moves(squad_members[TALPA], _start[TALPA], 0)) and _slot_of_move(TALPA, BOULDER_TOSS) != -1, "furetto: %s; talpa: %s" % [_moves_text(FURETTO), _moves_text(TALPA)])
	_check("stadio 1", "l'HUD dice Evolve: Liv. %d" % stage_2.evolution_level, evolution.progress_text(COLIBRI) == "Evolve: Liv. %d" % stage_2.evolution_level, evolution.progress_text(COLIBRI))

	_current = "stadio 2"
	print("Stadio 2: %s" % stage_2.display_name)
	evolution.on_monster_level_changed(COLIBRI, stage_2.evolution_level, 0.0, 1.0)
	await _evolve(1, 0)
	var heart: int = _slot_of_move(COLIBRI, HEARTPIERCER)
	var full: Array[TechniqueData] = _expected_moves(_data, _start[COLIBRI], 1)
	_check("stadio 2", "arriva la firma Heartpiercer, in fondo: %s" % _names_of(full), _has_moves(COLIBRI, full) and _data.stage_signature_moves(1) == ([HEARTPIERCER] as Array[TechniqueData]), "mosse: %s" % _moves_text(COLIBRI))
	_check("stadio 2", "si chiama %s" % stage_2.display_name, _names.size() > COLIBRI and _names[COLIBRI] == stage_2.display_name, "nome: %s" % (_names[COLIBRI] if _names.size() > COLIBRI else "?"))
	_check("stadio 2", "sta ancora fermo e scatta (PLANT)", squad._behavior(COLIBRI) == MonsterData.Behavior.PLANT, "movimento %d" % squad._behavior(COLIBRI))
	var feat_text: String = "Evolve: Sconfitti con %s 0/%d  ·  o Liv. %d" % [HEARTPIERCER.display_name, stage_3.evolution_count, stage_3.fallback_level]
	_check("stadio 2", "l'HUD mostra l'impresa: %s" % feat_text, stage_3.feat_technique == HEARTPIERCER and evolution.progress_text(COLIBRI) == feat_text, evolution.progress_text(COLIBRI))
	if heart == -1:
		_report()
		return
	await _test_heart(heart)
	_test_tailwind(stage_2.passives[0])
	await _test_formation(stage_2.passives[1])

	_current = "stadio 3"
	print("Stadio 3: %s (con l'impresa)" % stage_3.display_name)
	squad.set_passive(COLIBRI, null)
	await _test_feat(heart, stage_3)
	await _evolve(2, 0)
	var storm: int = _slot_of_move(COLIBRI, NEEDLESTORM)
	_check("stadio 3", "nessuna mossa nuova (lo stadio 3 non ha firme): %s" % _names_of(full), _has_moves(COLIBRI, full) and _data.stage_signature_moves(2).is_empty() and full == _expected_moves(_data, _start[COLIBRI], 2), "mosse: %s" % _moves_text(COLIBRI))
	_check("stadio 3", "si chiama %s" % stage_3.display_name, _names.size() > COLIBRI and _names[COLIBRI] == stage_3.display_name, "nome: %s" % (_names[COLIBRI] if _names.size() > COLIBRI else "?"))
	_check("stadio 3", "sta ancora fermo e scatta (PLANT)", squad._behavior(COLIBRI) == MonsterData.Behavior.PLANT, "movimento %d" % squad._behavior(COLIBRI))
	_check("stadio 3", "l'HUD non dice più niente (stadio finale)", evolution.progress_text(COLIBRI) == "", evolution.progress_text(COLIBRI))
	if storm == -1:
		_report()
		return
	await _test_storm(storm)
	await _test_turbine(storm, stage_3.passives[0])
	await _test_lingering(storm, heart, stage_3.passives[1])
	_test_cards(heart, storm)
	# Alla fine con la seconda passiva dello stadio 3, per vederla nell'HUD.
	squad.set_passive(COLIBRI, stage_3.passives[1])
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Colibrì stadi 2-3: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Colibrì stadi 2-3: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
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
	_offered = false
	evolution.on_passive_picked(pick)
	await _wait(0.2)
	var passive: PassiveData = _data.stages[stage].passives[pick]
	_check("stadio %d" % (stage + 1), "passiva attiva %s" % passive.display_name, _passives.size() > COLIBRI and _passives[COLIBRI] == passive, "attiva: %s" % (_passives[COLIBRI].display_name if _passives.size() > COLIBRI and _passives[COLIBRI] != null else "nessuna"))


func _wait_offered(limit: float = 3.0) -> void:
	var waited: float = 0.0
	while not _offered and waited < limit:
		await _wait(0.05)
		waited += 0.05


# Per guardare: il Colpo al cuore, la Tempesta di aghi o In formazione,
# ripetuti. Anche qui il colibrì evolve col sistema Evoluzione (allo stadio 3
# con la riserva).
func _show_pose() -> void:
	evolution.on_monster_level_changed(COLIBRI, _data.stages[1].evolution_level, 0.0, 1.0)
	await _wait_offered()
	_offered = false
	evolution.on_passive_picked(1 if _pose == 3 else 0)
	await _wait(0.2)
	if _pose == 2:
		evolution.on_monster_level_changed(COLIBRI, _data.stages[2].fallback_level, 0.0, 1.0)
		await _wait_offered()
		evolution.on_passive_picked(0)
		await _wait(0.2)
	# Un po' di attesa: i nemici arrivano vicino al domatore (si vedono a schermo).
	await _wait(6.0)
	var slot: int = _slot_of_move(COLIBRI, HEARTPIERCER)
	if _pose == 2:
		slot = _slot_of_move(COLIBRI, NEEDLESTORM)
	elif _pose == 3:
		slot = _slot_of_move(FURETTO, BLAZE_TRAIL)
	_current = "posa: %s" % ("In formazione (scatta il furetto)" if _pose == 3 else _techniques[slot].display_name)
	while true:
		_ready_now(slot)
		await _wait_free([COLIBRI, FURETTO])
		match _pose:
			1:
				# Un nemico vicino al domatore, così il colpo si vede a schermo.
				var target: Vector2 = horde.nearest_enemy_position(_tamer_pos, _techniques[slot].attack_range)
				if not target.is_finite() or target.distance_to(_colibri_world()) > _techniques[slot].attack_range:
					target = horde.nearest_enemy_position(_colibri_world(), _techniques[slot].attack_range * 0.9)
				if target.is_finite():
					_cast_at(slot, target)
			2:
				_cast(slot)
			3:
				squad._passive_timer[COLIBRI] = 0.0
				_cast_dash_at(slot, _tamer_pos)
		print("posa: lancio al frame %d" % Engine.get_process_frames())
		await _wait(5.0 if _pose == 2 else 2.0)


# --- Colpo al cuore ------------------------------------------------------------

# Si mira un cerchio piccolo su un nemico che ne ha un altro vicino (dentro il
# cerchio). Il colpo prende un nemico solo, il più vicino al centro, col danno
# enorme della tecnica; si vede col foglio pierce.
func _test_heart(slot: int) -> void:
	var group: String = "Colpo al cuore"
	_current = group
	squad.set_passive(COLIBRI, null)
	var technique: TechniqueData = _techniques[slot]
	var source: TechniqueData = technique.source_file()
	await _wait_ready([slot])
	var reach: float = technique.radius + ENEMY_RADIUS
	var target: Vector2 = await _crowd_in_range(technique, 2, reach)
	_freeze()
	await _wait(0.05)
	var victim: Vector2 = horde.nearest_enemy_position(target, reach)
	var inside: int = _enemies_within(target, reach).size()
	var start: float = _time
	_cast_at(slot, target)
	await _wait(0.5)
	var launch: Array = _launches.get(slot, [])
	var hits: Array = _hits_of(technique, start)
	_check(group, "parte e colpisce", not launch.is_empty() and hits.size() == 1, "lancio: %s, colpi: %d" % [not launch.is_empty(), hits.size()])
	if launch.is_empty() or hits.size() != 1:
		return
	var area: float = squad._stat_multiplier(COLIBRI, MonsterData.Stat.AREA)
	var reach_stat: float = squad._stat_multiplier(COLIBRI, MonsterData.Stat.REACH)
	_check(group, "si mira un cerchio sul nemico (gittata %.2f, base %.1f per la Portata; raggio %.2f, base %.1f per l'Area)" % [technique.attack_range, source.attack_range, technique.radius, source.radius], (launch[2] as Vector2).distance_to(target) < 0.001 and _near(technique.attack_range, source.attack_range * reach_stat) and _near(technique.radius, source.radius * area), "")
	var hit: Array = hits[0]
	var attack: AttackInfo = hit[4]
	# Dal passo M13 spende il battito: il danno è quello della tecnica per
	# quanto batteva al lancio (lo dice la squadra con technique_empowered).
	var used: Array = _empowered.filter(func(u: Array) -> bool: return u[0] == launch[4] and u[1] == slot)
	var beat_x: float = used[0][2] if used.size() == 1 else 1.0
	var damage: float = technique.damage * beat_x
	_check(group, "spende il battito: x%.2f in proporzione a quanto batteva al lancio (fra x1 e x%.0f)" % [beat_x, 1.0 + source.heartbeat_damage_bonus], used.size() == 1 and beat_x >= 1.0 - 0.0001 and beat_x <= 1.0 + source.heartbeat_damage_bonus + 0.0001, "%d avvisi" % used.size())
	_check(group, "un colpo d'ago: %.2f di Aria su un nemico solo (il più vicino al centro), del colibrì, fa reagire" % damage, hit[5] == launch[4] and hit[1] == TechniqueData.Shape.CIRCLE and (hit[2] as Vector2).distance_to(target) < 0.001 and _near(hit[3], technique.radius) and attack.single_target and _near(attack.damage, damage) and attack.attack_type == source.type and attack.source == COLIBRI and attack.can_react and attack.can_knock_down, "danno %.2f, un solo nemico: %s" % [attack.damage, attack.single_target])
	_check(group, "danno enorme: almeno 10 volte un ago della Raffica (%.2f)" % squad._base_damage(COLIBRI), technique.damage >= 10.0 * squad._base_damage(COLIBRI), "%.2f" % technique.damage)
	# L'orda: nel cerchio c'erano almeno due nemici, ma il danno lo prende uno.
	var reported: Array = _reported.filter(func(r: Array) -> bool: return (r[0] == launch[4] or r[0] == launch[4] + 1) and _near(r[2], damage))
	_check(group, "l'orda toglie %.2f a un nemico solo (nel cerchio ce n'erano %d), quello più vicino al centro" % [damage, inside], inside >= 2 and reported.size() == 1 and (reported[0][1] as Vector2).distance_to(victim) < SAME_POINT, "%d nemici colpiti con quel danno" % reported.size())
	_check(group, "il doppio sugli élite è nei dati (x%.0f), per quando ci saranno gli élite" % source.elite_damage_multiplier, _near(source.elite_damage_multiplier, 2.0), "")
	_check(group, "si vede col foglio dell'ago (pierce), che AttackEffects ha nella libreria", source.vfx_sheet != null and source.vfx_sheet.resource_path.ends_with("pierce.tres") and effects.config.library.has(source.vfx_sheet), source.vfx_sheet.resource_path if source.vfx_sheet != null else "nessun foglio")


# --- Vento in poppa ------------------------------------------------------------

# +bonus di velocità di movimento a lui e agli altri mostri della sua zona (la
# talpa, nel Perimetro), non al furetto (Campo); vale anche per gli scatti
# delle tecniche, che usano la stessa Velocità di movimento.
func _test_tailwind(p: PassiveData) -> void:
	var group: String = p.display_name
	_current = group
	var flame: int = _slot_of_move(FURETTO, BLAZE_TRAIL)
	var speeds: Array = []
	var dashes: Array = []
	for with: bool in [false, true]:
		squad.set_passive(COLIBRI, p if with else null)
		speeds.append([squad._move_speed(COLIBRI), squad._move_speed(FURETTO), squad._move_speed(TALPA)])
		dashes.append(_techniques[flame].dash_speed)
	var ratio: Array = []
	for k: int in 3:
		ratio.append(speeds[1][k] / speeds[0][k])
	var detail: String = "colibrì x%.3f, furetto x%.3f, talpa x%.3f" % [ratio[0], ratio[1], ratio[2]]
	_check(group, "colibrì e talpa stanno nel Perimetro, il furetto no", _data.zone == MonsterData.Zone.PERIMETER and squad_members[TALPA].zone == MonsterData.Zone.PERIMETER and squad_members[FURETTO].zone != MonsterData.Zone.PERIMETER, "")
	_check(group, "il colibrì si muove +%.0f%%" % (p.bonus * 100.0), _near(ratio[0], 1.0 + p.bonus), detail)
	_check(group, "anche la talpa (stessa zona) +%.0f%%" % (p.bonus * 100.0), _near(ratio[2], 1.0 + p.bonus), detail)
	_check(group, "il furetto (Campo) no, né i suoi scatti", _near(ratio[1], 1.0) and _near(dashes[1], dashes[0]), detail)
	squad.set_passive(COLIBRI, null)


# --- In formazione --------------------------------------------------------------

# Il furetto scatta (Scatto fiammante, poi Scatto in difesa): nello stesso
# frame il colibrì scatta sul nemico più vicino al punto d'arrivo; arrivato,
# parte la Raffica da lì; poi torna al suo posto sul bordo. Al massimo una
# volta ogni interval secondi; non per le tecniche che non spostano (il Sasso
# lanciato della talpa), né senza la passiva.
func _test_formation(p: PassiveData) -> void:
	var group: String = p.display_name
	_current = group
	var flame: int = _slot_of_move(FURETTO, BLAZE_TRAIL)
	var guard: int = _slot_of_move(FURETTO, RIPOSTE)
	var rock: int = _slot_of_move(TALPA, BOULDER_TOSS)
	squad.set_passive(COLIBRI, p)
	_ready_now(flame)
	await _wait_free([COLIBRI, FURETTO])
	# 1. Scatto fiammante, fino a un nemico: il colibrì lo segue.
	_freeze()
	await _wait(0.05)
	var first: float = _time
	var target: Vector2 = horde.nearest_enemy_position(_monster_world(FURETTO), _techniques[flame].attack_range)
	_cast_dash_at(flame, target)
	var probe: Array = await _wait_probe(flame)
	var speed: float = p.speed * squad._stat_multiplier(COLIBRI, MonsterData.Stat.MOVE_SPEED)
	if probe.is_empty():
		_check(group, "lo Scatto fiammante del furetto parte", false, "")
		return
	var from: Vector2 = probe[7]
	var aim: Vector2 = probe[4]
	_check(group, "Scatto fiammante del furetto: nello stesso frame il colibrì scatta sul nemico più vicino al punto d'arrivo (entro %.1f)" % p.radius, probe[2] and probe[3] and (probe[5] as Vector2).is_finite() and aim.distance_to(probe[5]) < 0.001, "scatta: %s, verso %s, il più vicino %s" % [probe[2], aim, probe[5]])
	var arrived: float = await _wait_arrival()
	await _wait(0.6)
	var near_aim: Array = _shots.filter(func(s: Array) -> bool: return s[0] >= probe[0] and (s[3] as AttackInfo).technique == null and (s[1] as Vector2).distance_to(aim) < SAME_POINT)
	var travel: float = from.distance_to(aim) / speed
	_check(group, "ci arriva alla velocità %.1f (%.2f s)" % [speed, travel], arrived >= 0.0 and absf(arrived - probe[0] - travel) <= TIME_TOLERANCE, "arrivato dopo %.2f s" % (arrived - probe[0]))
	_check(group, "arrivato, lo attacca con la Raffica: %d aghi da lì, il primo subito" % _data.base_attack_hits, near_aim.size() >= _data.base_attack_hits and absf(near_aim[0][0] - arrived) <= TIME_TOLERANCE, "%d aghi da lì" % near_aim.size())
	await _wait(1.0)
	var home: Vector2 = squad._point_on_loop(squad._loop_pos[COLIBRI])
	# Il suo posto può capitare vicino al nemico su cui era scattato: conta
	# che sia di nuovo lì (l'arrivo sul nemico l'ha già controllato sopra).
	_check(group, "poi torna al suo posto sul bordo", squad._offsets[COLIBRI].distance_to(home) < SAME_POINT, "a %.2f dal suo posto, a %.2f dal nemico (il suo posto a %.2f)" % [squad._offsets[COLIBRI].distance_to(home), _colibri_world().distance_to(aim), (_tamer_pos + home).distance_to(aim)])
	# 2. Scatto in difesa prima che passino interval secondi: niente.
	_ready_now(guard)
	await _wait_free([COLIBRI, FURETTO])
	var probe_soon: Array = []
	if _time - first < p.interval - 0.5:
		_cast(guard)
		probe_soon = await _wait_probe(guard)
	_check(group, "un altro scatto prima di %.0f s: il colibrì non si muove" % p.interval, not probe_soon.is_empty() and not probe_soon[2] and not probe_soon[3], "dopo %.2f s" % ((probe_soon[0] - first) if not probe_soon.is_empty() else -1.0))
	# 3. Passati interval secondi, lo Scatto in difesa (arriva vicino al domatore).
	# Si aspetta anche che la passiva sia davvero pronta: la squadra conta i
	# suoi secondi dal frame del lancio, che con la macchina carica può
	# arrivare un frame lungo dopo "first".
	var ready_waited: float = 0.0
	while (_time - first < p.interval + 0.3 or squad._passive_timer[COLIBRI] > 0.0) and ready_waited < WAIT_LIMIT:
		await _wait(0.1)
		ready_waited += 0.1
	var ready_after: float = _time - probe[0]
	_ready_now(guard)
	await _wait_free([COLIBRI, FURETTO])
	# Un nemico sicuro attorno al domatore, dove atterra il furetto: le
	# uccisioni della squadra non devono lasciare vuoto il raggio della passiva.
	_enemy_near(_tamer_pos, p.radius - _techniques[guard].dash_land_distance - 1.0)
	_freeze()
	await _wait(0.05)
	_cast(guard)
	var probe_late: Array = await _wait_probe(guard)
	var late_detail: String = "nessun lancio" if probe_late.is_empty() else "scatta: %s, in formazione: %s, verso %s, il più vicino %s, arrivo a %.2f dal domatore; passiva pronta %.2f s dopo il primo scatto" % [probe_late[2], probe_late[3], probe_late[4], probe_late[5], (probe_late[6] as Vector2).distance_to(_tamer_pos), ready_after]
	_check(group, "Scatto in difesa dopo %.0f s: il colibrì scatta sul nemico più vicino a dove atterra il furetto" % p.interval, not probe_late.is_empty() and probe_late[2] and probe_late[3] and (probe_late[5] as Vector2).is_finite() and (probe_late[4] as Vector2).distance_to(probe_late[5]) < 0.001 and (probe_late[6] as Vector2).distance_to(_tamer_pos) < _techniques[guard].dash_land_distance + 0.1 and ready_after <= p.interval + 1.0, late_detail)
	await _wait_arrival()
	await _wait(1.0)
	# 4. Una tecnica che non sposta (il Sasso lanciato della talpa): niente.
	squad._passive_timer[COLIBRI] = 0.0
	_ready_now(rock)
	await _wait_free([COLIBRI, TALPA])
	_cast_at(rock, _tamer_pos)
	var probe_rock: Array = await _wait_probe(rock)
	_check(group, "il Sasso lanciato della talpa non è uno scatto: il colibrì non si muove", not probe_rock.is_empty() and not probe_rock[2], "")
	# 5. Senza la passiva: niente.
	squad.set_passive(COLIBRI, null)
	_ready_now(flame)
	await _wait_free([COLIBRI, FURETTO])
	_cast_dash_at(flame, horde.nearest_enemy_position(_monster_world(FURETTO), _techniques[flame].attack_range))
	var probe_off: Array = await _wait_probe(flame)
	_check(group, "senza la passiva lo scatto del furetto non fa muovere il colibrì", not probe_off.is_empty() and not probe_off[2] and not probe_off[3], "")
	await _wait_free([FURETTO])


# Aspetta il lancio della tecnica slot (dell'alleato) e risponde cosa faceva il
# colibrì in quel frame (vuoto se non è partita).
func _wait_probe(slot: int) -> Array:
	_formation_probes.erase(slot)
	var waited: float = 0.0
	while not _formation_probes.has(slot) and waited < 3.0:
		await _wait(0.02)
		waited += 0.02
	return _formation_probes.get(slot, [])


# Aspetta che il colibrì finisca lo scatto: risponde quando (-1 se non arriva).
func _wait_arrival() -> float:
	var waited: float = 0.0
	while squad._dashing[COLIBRI] == 1 and waited < 3.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	return _time if squad._dashing[COLIBRI] == 0 else -1.0


# --- L'impresa dello stadio 3 -----------------------------------------------------

# Nemici fragili: il colibrì li colpisce col Colpo al cuore (la ricarica la
# azzera la prova) finché non ne ha sconfitti evolution_count. Le uccisioni
# degli altri (furetto, talpa) e del colibrì con la Raffica non contano.
func _test_feat(heart: int, stage_3: StageData) -> void:
	var group: String = "impresa dello stadio 3"
	_current = group
	_spawning = false
	_kill_all()
	await _wait(0.2)
	_spawn_kind = FRAGILE_KIND
	horde.spawn(FRAGILE_COUNT, FRAGILE_KIND)
	_spawning = true
	var start: float = _time
	var mid_checked: bool = false
	var waited: float = 0.0
	_offered = false
	while not _offered and waited < 120.0:
		if squad._held[COLIBRI] == 0:
			var target: Vector2 = horde.nearest_enemy_position(_colibri_world(), _techniques[heart].attack_range * 0.9)
			if target.is_finite():
				_ready_now(heart)
				_cast_at(heart, target)
		await _wait(0.25)
		waited += 0.25
		var heart_kills: int = _heart_kills(heart, start).size()
		if not mid_checked and heart_kills >= 3 and heart_kills < stage_3.evolution_count:
			mid_checked = true
			var others: int = _kills.filter(func(k: Array) -> bool: return k[0] >= start and not _is_heart_kill(k, heart)).size()
			var mine_other: int = _kills.filter(func(k: Array) -> bool: return k[0] >= start and k[1] == COLIBRI and not _is_heart_kill(k, heart)).size()
			var expected: String = "Evolve: Sconfitti con %s %d/%d  ·  o Liv. %d" % [stage_3.feat_technique.display_name, heart_kills, stage_3.evolution_count, stage_3.fallback_level]
			_check(group, "contano solo i nemici sconfitti col Colpo al cuore: %s" % expected, evolution.progress_text(COLIBRI) == expected and others >= 1, "%s; altre uccisioni %d (del colibrì con altro %d)" % [evolution.progress_text(COLIBRI), others, mine_other])
	var total: int = _heart_kills(heart, start).size()
	var expected_how: String = "impresa: sconfitti con %s %d" % [stage_3.feat_technique.display_name, stage_3.evolution_count]
	_check(group, "dopo %d nemici sconfitti col Colpo al cuore evolve (%s), senza la riserva del livello %d" % [stage_3.evolution_count, expected_how, stage_3.fallback_level], _offered and _offered_how == expected_how and total >= stage_3.evolution_count, "offerta: %s (%s), %d sconfitti col Colpo" % [_offered, _offered_how, total])
	_spawning = false
	_kill_all()
	_spawn_kind = PLAIN_KIND
	horde.spawn(spawn_amount * 2, PLAIN_KIND)
	_spawning = true


func _heart_kills(heart: int, start: float) -> Array:
	return _kills.filter(func(k: Array) -> bool: return k[0] >= start and _is_heart_kill(k, heart))


func _is_heart_kill(kill: Array, heart: int) -> bool:
	var technique: TechniqueData = kill[2]
	return kill[1] == COLIBRI and technique != null and technique.source_file() == _techniques[heart].source_file()


# --- Needlestorm ---------------------------------------------------------------

# Nemici fermi, il colibrì resta nel suo punto. Si mira un nemico (passo M2:
# prima la Tempesta di aghi colpiva a caso attorno al colibrì): per duration
# secondi spara hits aghi, uno ogni duration / hits, il primo subito, tutti
# sullo stesso nemico, quello più vicino al punto mirato; a metà la prova lo
# uccide, e gli aghi passano al nemico più vicino a lui, entro il raggio.
# Mirata dove non c'è nessuno, non spara. Ogni ago è un colpo che vola.
func _test_storm(slot: int) -> void:
	var group: String = "Needlestorm"
	_current = group
	squad.set_passive(COLIBRI, null)
	var technique: TechniqueData = _techniques[slot]
	var source: TechniqueData = technique.source_file()
	_check(group, "si mira un cerchio entro %.2f, di raggio %.2f (base %.1f e %.1f)" % [technique.attack_range, technique.radius, source.attack_range, source.radius], technique.shape == TechniqueData.Shape.CIRCLE and technique.radius > 0.0 and _near(technique.attack_range, source.attack_range * squad._stat_multiplier(COLIBRI, MonsterData.Stat.REACH)), "forma %d" % technique.shape)
	await _wait_crowd(technique, STORM_MIN_IN_RANGE)
	_spawning = false
	_freeze()
	squad._check_timer[COLIBRI] = STAY_PLANTED
	await _wait_free([COLIBRI])
	await _wait(0.3)
	# Mirata dove non c'è nessuno (i nemici lì attorno tolti): aghi al più vicino al domatore.
	var empty: Vector2 = _colibri_world() + (_colibri_world() - _tamer_pos).normalized().rotated(PI * 0.5) * technique.attack_range * 0.6
	_kill_around(empty, technique.radius + 1.0)
	_ready_now(slot)
	var empty_start: float = _time
	_cast_at(slot, empty)
	await _wait(technique.duration + 0.3)
	var wasted: Array = _shots.filter(func(s: Array) -> bool: return s[0] >= empty_start and (s[3] as AttackInfo).technique == technique)
	_check(group, "mirata dove entro %.2f non c'è nessuno: gli aghi vanno al più vicino al domatore" % technique.radius, _launches.has(slot) and not wasted.is_empty() and wasted.all(func(s: Array) -> bool: return absf((s[2] as Vector2).angle_to(horde.nearest_enemy_position(_tamer_pos, technique.attack_range) - (s[1] as Vector2))) < 0.2), "%d aghi" % wasted.size())
	await _wait(1.6)  # gli ultimi aghi arrivano
	# Il nemico da mirare: uno a tiro con almeno un vicino entro il raggio.
	_freeze()
	var prey: Vector2 = await _crowd_in_range(technique, 2, technique.radius * 0.8)
	_ready_now(slot)
	var start: float = _time
	_cast_at(slot, prey)
	# A metà la prova uccide il nemico mirato (un colpo senza autore solo su di lui).
	await _wait(technique.duration * 0.5)
	var killed_at: int = Engine.get_process_frames()
	var killed_time: float = _time
	_kill_one(prey)
	# Fino a che anche l'ultimo ago è arrivato.
	await _wait(technique.duration * 0.5 + 1.6)
	var launch: Array = _launches.get(slot, [])
	var needles: Array = _shots.filter(func(s: Array) -> bool: return s[0] >= start and (s[3] as AttackInfo).technique == technique)
	_check(group, "parte mirata sul nemico, dal colibrì", not launch.is_empty() and (launch[2] as Vector2).distance_to(prey) < 0.001, "")
	if launch.is_empty() or needles.is_empty():
		_check(group, "spara aghi", false, "%d aghi" % needles.size())
		_end_storm_test()
		return
	var interval: float = technique.duration / technique.hits
	var span: float = needles[needles.size() - 1][0] - needles[0][0]
	_check(group, "spara %d aghi in %.1f s (uno ogni %.2f s), il primo subito" % [technique.hits, technique.duration, interval], needles.size() == technique.hits and needles[0][4] == launch[4] and absf(span - interval * (technique.hits - 1)) <= TIME_TOLERANCE, "%d aghi in %.2f s, il primo %d frame dopo il lancio" % [needles.size(), span, needles[0][4] - launch[4]])
	var from_ok: bool = true
	var attack_ok: bool = true
	var reacting: int = 0
	for needle: Array in needles:
		var attack: AttackInfo = needle[3]
		from_ok = from_ok and (needle[1] as Vector2).distance_to(squad._world_positions[COLIBRI]) < SAME_POINT
		if attack.can_react:
			reacting += 1
		attack_ok = attack_ok and _near(attack.damage, technique.damage) and attack.attack_type == source.type and attack.source == COLIBRI and attack.can_knock_down and _near(attack.mark_seconds_multiplier, 1.0)
	_check(group, "ogni ago parte dal colibrì", from_ok, "")
	# Prima della morsa: tutti sul nemico mirato. Dopo: tutti su un solo altro
	# nemico, il suo vicino entro il raggio.
	var before: Array = needles.filter(func(n: Array) -> bool: return n[4] <= killed_at)
	var after: Array = needles.filter(func(n: Array) -> bool: return n[4] > killed_at + 1)
	var on_prey: bool = not before.is_empty()
	for needle: Array in before:
		on_prey = on_prey and (needle[5] as Vector2).distance_to(prey) < SAME_POINT
	_check(group, "i primi %d aghi vanno tutti sul nemico mirato" % before.size(), on_prey, "")
	var next: Vector2 = after[0][5] if not after.is_empty() else Vector2(INF, INF)
	var passed: bool = not after.is_empty() and next.is_finite() and next.distance_to(prey) > SAME_POINT and next.distance_to(prey) <= technique.radius + 0.01
	for needle: Array in after:
		passed = passed and (needle[5] as Vector2).distance_to(next) < SAME_POINT
	_check(group, "ucciso il nemico, gli altri %d passano tutti al suo vicino (entro %.2f)" % [after.size(), technique.radius], passed, "a %.2f dal primo" % (next.distance_to(prey) if next.is_finite() else INF))
	_check(group, "ogni ago: %.2f di Aria, del colibrì con Needlestorm, può mandare a terra; solo il primo fa reagire" % technique.damage, attack_ok and reacting == 1 and (needles[0][3] as AttackInfo).can_react, "%d aghi che fanno reagire" % reacting)
	# Gli aghi ancora in volo quando la prova ha tolto il nemico mirato possono
	# non trovare nessuno: tutti gli altri colpiscono.
	var flight: float = _colibri_world().distance_to(prey) / maxf(squad.projectile_config.speed, 0.01) + 0.1
	var in_flight: int = before.filter(func(n: Array) -> bool: return n[0] > killed_time - flight).size()
	var hits: Array = _reported.filter(func(r: Array) -> bool: return r[0] >= launch[4] and _near(r[2], technique.damage))
	_check(group, "gli aghi volano e colpiscono: l'orda toglie %.2f almeno %d volte (%d aghi, %d in volo quando il primo nemico è morto)" % [technique.damage, needles.size() - in_flight, needles.size(), in_flight], hits.size() >= needles.size() - in_flight and hits.size() <= needles.size(), "%d colpi da %.2f" % [hits.size(), technique.damage])
	var events: Array = _storm_events.filter(func(e: Array) -> bool: return e[0] >= start)
	var lasted: float = (events[events.size() - 1][0] - events[0][0]) if events.size() >= 2 else -1.0
	_check(group, "dura %.1f s (inizio e fine avvisati)" % technique.duration, events.size() == 2 and _near(events[0][2], technique.duration) and events[1][2] == 0.0 and absf(lasted - technique.duration) <= TIME_TOLERANCE, "%d avvisi, %.2f s" % [events.size(), lasted])
	_end_storm_test()


func _end_storm_test() -> void:
	squad._check_timer[COLIBRI] = 0.0
	_spawning = true


# --- Turbine -----------------------------------------------------------------------

# Dal passo M13 al posto di Occhio del ciclone. La prova tiene fermo il
# battito (al massimo o a metà) e guarda le Raffiche per qualche secondo: con
# la passiva e il battito al massimo la Raffica più lunga ha count aghi in più;
# senza la passiva, o sotto il massimo, no. (Una Raffica può finire prima se
# non c'è più nessuno a tiro: conta la più lunga.) I dettagli del battito sono
# nella prova test_colibri_beat.
func _test_turbine(storm: int, p: PassiveData) -> void:
	_check(p.display_name, "Turbine è la passiva dello stadio 3 al posto di Occhio del ciclone (+%d ago al battito massimo)" % p.count, p.effect == PassiveData.Effect.TURBINE and p.count >= 1 and _data.heartbeat_max > 0.0, "effetto %d" % p.effect)
	for case: Array in [[false, 1.0], [true, 1.0], [true, 0.5]]:
		var with: bool = case[0]
		var share: float = case[1]
		var group: String = "%s (%s, battito a %.0f%%)" % [p.display_name, "con la passiva" if with else "senza", share * 100.0]
		_current = group
		squad.set_passive(COLIBRI, p if with else null)
		await _wait_crowd(_techniques[storm], STORM_MIN_IN_RANGE)
		_held_beat = _data.heartbeat_max * share
		await _wait(0.2)
		var start: float = _time
		await _wait(TURBINE_WATCH)
		_held_beat = -1.0
		var raffica: Array = _shots.filter(func(s: Array) -> bool: return s[0] >= start and (s[3] as AttackInfo).technique == null)
		# Le Raffiche: aghi a meno di BURST_GAP secondi l'uno dall'altro.
		var bursts: Array = []
		var last: float = -INF
		for shot: Array in raffica:
			if shot[0] - last > BURST_GAP or bursts.is_empty():
				bursts.append(0)
			bursts[bursts.size() - 1] += 1
			last = shot[0]
		# La prima e l'ultima possono essere tagliate dalla finestra.
		var whole: Array = bursts.slice(1, bursts.size() - 1)
		var longest: int = whole.max() if not whole.is_empty() else 0
		var expected: int = _data.base_attack_hits + (p.count if with and share >= 1.0 else 0)
		_check(group, "la Raffica più lunga ha %d aghi" % expected, whole.size() >= 2 and longest == expected, "Raffiche %s" % str(bursts))
	squad.set_passive(COLIBRI, null)


# --- Vento che resta ---------------------------------------------------------------

# Il segno d'Aria dei suoi colpi (Raffica, Colpo al cuore, aghi della Tempesta)
# dura multiplier volte tanto: i colpi portano il moltiplicatore e l'orda lo
# usa (subito dopo, qualche nemico ha un segno più lungo del normale).
func _test_lingering(storm: int, heart: int, p: PassiveData) -> void:
	var mark_seconds: float = horde.type_chart.mark_seconds
	for with: bool in [false, true]:
		var group: String = p.display_name + (" (con la passiva)" if with else " (senza)")
		_current = group
		squad.set_passive(COLIBRI, p if with else null)
		var expected: float = p.multiplier if with else 1.0
		await _wait_crowd(_techniques[storm], STORM_MIN_IN_RANGE)
		await _wait_free([COLIBRI])
		var start: float = _time
		_ready_now(storm)
		_cast_at(storm, await _crowd_in_range(_techniques[storm], 2, _techniques[storm].radius))
		await _wait(0.3)
		var target: Vector2 = horde.nearest_enemy_position(_colibri_world(), _techniques[heart].attack_range * 0.9)
		_ready_now(heart)
		await _wait_free([COLIBRI])
		_cast_at(heart, target)
		await _wait(1.0)
		var raffica: Array = _shots.filter(func(s: Array) -> bool: return s[0] >= start and (s[3] as AttackInfo).technique == null)
		var needles: Array = _shots.filter(func(s: Array) -> bool: return s[0] >= start and (s[3] as AttackInfo).technique == _techniques[storm])
		var hearts: Array = _hits_of(_techniques[heart], start)
		var all_ok: bool = not raffica.is_empty() and not needles.is_empty() and not hearts.is_empty()
		for shot: Array in raffica + needles:
			all_ok = all_ok and _near((shot[3] as AttackInfo).mark_seconds_multiplier, expected)
		for hit: Array in hearts:
			all_ok = all_ok and _near((hit[4] as AttackInfo).mark_seconds_multiplier, expected)
		_check(group, "Raffica, Colpo al cuore e aghi della Tempesta lasciano un segno che dura x%.0f" % expected, all_ok, "%d aghi della Raffica, %d della Tempesta, %d Colpi al cuore" % [raffica.size(), needles.size(), hearts.size()])
		# L'orda: il segno più lungo che c'è adesso.
		var longest: float = 0.0
		for i: int in horde._count:
			if horde._hp[i] > 0.0 and horde._mark[i] != 0:
				longest = maxf(longest, horde._mark_left[i])
		if with:
			_check(group, "l'orda: qualche nemico ha il segno per più di %.1f s (normale %.1f s)" % [mark_seconds * 1.5, mark_seconds], longest > mark_seconds * 1.5, "il più lungo %.2f s" % longest)
		else:
			_check(group, "l'orda: nessun segno dura più di %.1f s" % mark_seconds, longest <= mark_seconds + 0.001, "il più lungo %.2f s" % longest)
		await _wait(_techniques[storm].duration)


# --- Le carte nuove --------------------------------------------------------------

func _test_cards(heart: int, storm: int) -> void:
	var group: String = "carte"
	var progression: ProgressionConfig = load("res://data/config/progression.tres") as ProgressionConfig
	var sharp: CardData = CardData.technique_card(load("res://data/moves/signatures/heartpiercer.tres") as TechniqueData, &"damage", 1.3, 0.0, "Ago nel cuore")
	var thick: CardData = CardData.technique_card(load("res://data/moves/air/needlestorm.tres") as TechniqueData, &"hits", 1.0, 4.0, "Tempesta fitta")
	# Le carte di tecnica sono state tolte col passo M8 (arrivano i potenziamenti, M9):
	# queste due sono fatte dal codice e passano per la stessa strada.
	_check(group, "nessuna carta di tecnica fra le carte del level-up (%s e %s sono di prova)" % [sharp.display_name, thick.display_name], progression.cards.all(func(c: CardData) -> bool: return c.kind != CardData.Kind.TECHNIQUE), "")
	_check(group, "%s è del Colpo al cuore, %s della Tempesta di aghi" % [sharp.display_name, thick.display_name], sharp.technique == _techniques[heart].source_file() and thick.technique == _techniques[storm].source_file(), "")
	var damage_before: float = _techniques[heart].damage
	var hits_before: int = _techniques[storm].hits
	squad.on_card_applied(sharp)
	squad.on_card_applied(thick)
	_check(group, "%s: danno del Colpo al cuore %.2f → %.2f (x%.2f)" % [sharp.display_name, damage_before, damage_before * sharp.multiplier, sharp.multiplier], _near(_techniques[heart].damage, damage_before * sharp.multiplier), "%.2f" % _techniques[heart].damage)
	_check(group, "%s: aghi della Tempesta %d → %d" % [thick.display_name, hits_before, hits_before + int(thick.add)], _techniques[storm].hits == hits_before + int(thick.add), "%d" % _techniques[storm].hits)


# --- Segnali registrati --------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_technique_launched(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	var frame: int = Engine.get_process_frames()
	_launches[slot] = [_time, origin, a, b, frame]
	if slot >= _owner_slots.size() or _owner_slots[slot] == COLIBRI:
		return
	# In formazione: cosa fa il colibrì in questo stesso frame, e qual è il
	# nemico più vicino al punto d'arrivo dell'alleato (l'orda non si è mossa).
	var passive: PassiveData = _passives[COLIBRI] if _passives.size() > COLIBRI else null
	var radius: float = passive.radius if passive != null and passive.effect == PassiveData.Effect.FORMATION else _data.stages[1].passives[1].radius
	var arrival: Vector2 = b if technique.effect == TechniqueData.Effect.DASH or technique.effect == TechniqueData.Effect.DASH_AND_BURN else a
	_formation_probes[slot] = [_time, frame, squad._dashing[COLIBRI] == 1, squad._formation[COLIBRI] == 1, squad._dash_target[COLIBRI], horde.nearest_enemy_position(arrival, radius), arrival, squad._world_positions[COLIBRI]]


func _on_shot(origin: Vector2, direction: Vector2, attack: AttackInfo, _homing: bool, _max_range: float, _bounces: int, _bounce_range: float) -> void:
	if attack.source != COLIBRI:
		return
	var aimed: Vector2 = Vector2(INF, INF)
	# Un ago di Needlestorm: il nemico (entro la gittata più il raggio, dove
	# può stare quello mirato) che sta proprio nella sua direzione.
	if attack.technique != null and attack.technique.effect == TechniqueData.Effect.NEEDLE_STORM:
		var best: float = AIM_SLACK
		for enemy: Vector2 in _enemies_within(origin, attack.technique.attack_range + attack.technique.radius * 2.0 + 0.001):
			var offset: Vector2 = enemy - origin
			if offset.length_squared() < 0.000001:
				continue
			var angle: float = absf(direction.angle_to(offset))
			if angle < best:
				best = angle
				aimed = enemy
	_shots.append([_time, origin, direction, attack, Engine.get_process_frames(), aimed])


func _on_area_damage_requested(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, attack: AttackInfo) -> void:
	_area_hits.append([_time, shape, a, size, attack, Engine.get_process_frames()])


func _on_defeated(sources: PackedInt32Array, techniques: Array[TechniqueData], _kinds: Array[EnemyData], _corrupted: PackedByteArray, causes: PackedByteArray, positions: PackedVector2Array) -> void:
	var frame: int = Engine.get_process_frames()
	for k: int in sources.size():
		_kills.append([_time, sources[k], techniques[k], causes[k], positions[k], frame])


func _on_enemies_hit(positions: PackedVector2Array, amounts: PackedFloat32Array, _colors: PackedColorArray, _weak: PackedByteArray) -> void:
	var frame: int = Engine.get_process_frames()
	for k: int in positions.size():
		_reported.append([frame, positions[k], amounts[k]])
	# Si tengono solo i numeri recenti.
	if _reported.size() > 20000:
		_reported = _reported.slice(10000)


# --- Aiuti -----------------------------------------------------------------------

func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


# I colpi ad area della tecnica (quella in campo) da from.
func _hits_of(technique: TechniqueData, from: float) -> Array:
	return _area_hits.filter(func(h: Array) -> bool: return h[0] >= from and (h[4] as AttackInfo).technique == technique)


func _colibri_world() -> Vector2:
	return squad._world_positions[COLIBRI]


func _monster_world(monster: int) -> Vector2:
	return squad._world_positions[monster]


# Ferma tutti i nemici: uno stordimento senza autore, senza danno né segno.
# Se attorno al punto, entro distance, non c'è nessun nemico vivo, ci porta il
# nemico vivo più vicino (lo mette a metà di quella distanza).
func _enemy_near(point: Vector2, distance: float) -> void:
	if horde.nearest_enemy_position(point, distance).is_finite():
		return
	var best: int = -1
	var best_sq: float = INF
	for i: int in horde._count:
		if horde._hp[i] > 0.0 and horde._pos[i].distance_squared_to(point) < best_sq:
			best_sq = horde._pos[i].distance_squared_to(point)
			best = i
	if best != -1:
		horde._pos[best] = point + Vector2(distance * 0.5, 0.0)
		horde._knock[best] = Vector2.ZERO


func _freeze() -> void:
	var hold: AttackInfo = AttackInfo.new(0.0, null, false)
	hold.leaves_mark = false
	hold.stun_seconds = FREEZE_SECONDS
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 1000.0, hold)


# Un punto su un nemico a tiro della tecnica che ne ha attorno almeno
# min_inside entro radius (aspetta al massimo WAIT_LIMIT); se non lo trova,
# verso il domatore.
func _crowd_in_range(technique: TechniqueData, min_inside: int, radius: float) -> Vector2:
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		var origin: Vector2 = _colibri_world()
		var skip: float = 0.0
		while true:
			var enemy: Vector2 = horde.nearest_enemy_position(origin, technique.attack_range * 0.8, skip)
			if not enemy.is_finite():
				break
			skip = origin.distance_to(enemy) + 0.001
			if _enemies_within(enemy, radius).size() >= min_inside:
				return enemy
		await _wait(0.05)
		waited += 0.05
	return _tamer_pos


# Aspetta che a tiro della tecnica del colibrì (dal colibrì) ci siano almeno
# count nemici.
func _wait_crowd(technique: TechniqueData, count: int) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT and _enemies_within(_colibri_world(), technique.attack_range).size() < count:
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


# Toglie il nemico che sta in point (un colpo enorme senza autore, su lui solo).
func _kill_one(point: Vector2) -> void:
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	kill.single_target = true
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, point, point, SAME_POINT, kill)


# Toglie i nemici entro radius da point (un colpo enorme senza autore).
func _kill_around(point: Vector2, radius: float) -> void:
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, point, point, radius, kill)


# Toglie tutti i nemici (un colpo enorme senza autore attorno al domatore).
func _kill_all() -> void:
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 1000.0, kill)


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= NUMBER_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


# Aspetta che le tecniche siano pronte e che il colibrì sia libero.
func _wait_ready(slots: Array) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		var ready_now: bool = true
		for slot: int in slots:
			if slot >= 0 and slot < _cooldowns.size() and _cooldowns[slot] > 0.0:
				ready_now = false
		if ready_now and squad._held[COLIBRI] == 0:
			break
		await get_tree().process_frame
		waited += get_process_delta_time()
	await _wait(0.4)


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
	var origin: Vector2 = _monster_world(_owner_slots[slot])
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, origin, origin)


# Un cerchio mirato sul punto point.
func _cast_at(slot: int, point: Vector2) -> void:
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, point, point)


# Uno scatto (linea) dal mostro fino al punto point, al massimo lungo la gittata.
func _cast_dash_at(slot: int, point: Vector2) -> void:
	var origin: Vector2 = _monster_world(_owner_slots[slot])
	if not point.is_finite():
		point = _tamer_pos
	var direction: Vector2 = point - origin
	var length: float = minf(direction.length(), _techniques[slot].attack_range)
	direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.UP
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, origin, origin + direction * length)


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
