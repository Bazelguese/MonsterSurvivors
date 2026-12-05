extends CanvasLayer
## Scena di prova del passo 26d: gli stadi 2 e 3 della linea della lumaca-felce
## (Germolo → Uncinella → Selvalla). Squadra: la lumaca da sola.
## La porta allo stadio 2 (livello 5) e al 3 (livello 12) col sistema
## Evoluzione vero; controlla nome, tecniche e movimento (spirale), lancia le
## due tecniche nuove (Campo di rovi, Ventaglio di foglie) e prova le 4
## passive nuove (Radici profonde, Fiori di spine, Linfa vitale, Semi), senza e
## con. Alla fine le 2 carte nuove. Ogni controllo nel pannello Output: "[ok]"
## oppure "[NO]". Alla fine: "Lumaca stadi 2-3: tutto come previsto" oppure
## l'elenco di cosa non va. Con -- --quit-at-end si chiude da sola.
## Dal passo M4 (quattro posti) la lumaca parte con la firma Unfurl e Bramble
## Patch (gruppo d'inizio); Second Wind non è più sua (è nella lista del
## colibrì), ma la prova gliela dà a inizio run (set_start_moves): dal passo
## M16 Corsa verde non c'è più (al posto suo Fiori di spine, provata in
## test_lumaca_brambles), e qui si controlla che con Fiori di spine Second
## Wind e la scia restino come senza. Allo stadio 2 non arriva niente, allo
## stadio 3 la firma Frond Fan. I rovi che crescono (scia, Campo di rovi,
## Unfurl, Frond Fan) li prova test_lumaca_brambles; qui il Campo di rovi
## controlla che le sue punture crescano coi gradini.
##
## Per avere situazioni sicure (non lasciate al caso) la prova:
## - usa nemici di prova robusti (300 HP), e nemici fragili (1 HP) quando
##   servono nemici che muoiono (Linfa vitale, Semi);
## - prima delle spinte ferma tutti i nemici con uno stordimento senza autore
##   (la spinta muove anche gli storditi), così nessuno entra o esce camminando;
## - per Radici profonde li indebolisce anche tutti, senza autore: solo quelli
##   che poi indebolisce il Campo di rovi sono "indeboliti da lei" (dal passo
##   M19 il Campo lascia l'indebolito, lo stato della Natura, al posto del
##   rallentato); e lì toglie tutti
##   i nemici e ne mette di nuovi a mano, pochi e distanziati: un gruppo dentro
##   il Campo e uno fuori, tutti sotto la Srotolata;
## - per il Ventaglio di foglie toglie tutti i nemici e ne mette di nuovi a
##   mano davanti alla lumaca, ognuno sulla strada di una foglia sola.
##
## -- --pose=1 (Campo di rovi), --pose=2 (Ventaglio di foglie) o --pose=3
## (Semi, coi nemici fragili): niente prove, solo quella cosa ripetuta, per
## guardarla.

## Tolleranza relativa sui numeri; tolleranza sui tempi (secondi di gioco).
const NUMBER_TOLERANCE: float = 0.01
const TIME_TOLERANCE: float = 0.15
## Per quanti secondi di gioco aspettare al massimo una ricarica o un evento.
const WAIT_LIMIT: float = 30.0
## La lumaca è l'unica della squadra.
const LUMACA: int = 0
## Le mosse che la prova usa (i file).
const UNFURL: TechniqueData = preload("res://data/moves/signatures/unfurl.tres")
const BRAMBLE_PATCH: TechniqueData = preload("res://data/moves/nature/bramble_patch.tres")
const SECOND_WIND: TechniqueData = preload("res://data/moves/air/second_wind.tres")
const FROND_FAN: TechniqueData = preload("res://data/moves/signatures/frond_fan.tres")
## I tipi di nemico della scena: quello di prova e quello fragile.
const PLAIN_KIND: int = 0
const FRAGILE_KIND: int = 1
## Il raggio dei nemici di prova (nei dati della scena).
const ENEMY_RADIUS: float = 0.4
## Radici profonde: i nemici a cavallo del bordo del Campo o della Srotolata
## (più o meno tanto) non si contano; un nemico "è ancora lì" se ce n'è uno
## entro tanto dal punto in cui era.
const BORDER_BAND: float = 0.25
const STAY_SLACK: float = 0.02
## Radici profonde, i nemici messi a mano: quanti per gruppo (dentro il Campo,
## fuori), quanti almeno perché la prova valga; distanti fra loro tanto (non
## si toccano); oltre la fascia del bordo, ancora tanto di margine; quelli
## dentro entro tanto dal centro del Campo; quanti secondi al massimo si
## aspetta che la lumaca si sposti per la Srotolata; dove atterra uno spinto
## resta lontano tanto dal posto di partenza di ogni altro; quelli fuori
## stanno ognuno tanto più vicino al centro della Srotolata del precedente.
const DEEP_ROOTS_SIDE: int = 5
const DEEP_ROOTS_MIN_SIDE: int = 4
const DEEP_ROOTS_SPACING: float = 1.2
const DEEP_ROOTS_MARGIN: float = 0.5
const DEEP_ROOTS_CORE: float = 1.6
const DEEP_ROOTS_MOVE_WAIT: float = 4.0
const DEEP_ROOTS_LAND_CLEAR: float = 0.6
const DEEP_ROOTS_RING_STEP: float = 0.07
## Lo stordimento (e il rallentamento) senza autore che ferma i nemici.
const FREEZE_SECONDS: float = 4.0
const FREEZE_SLOW: float = 0.4
## Ventaglio: quanti nemici almeno attorno al punto mirato (entro tanto); un
## nemico spinto "non è più lì" se non c'è nessuno entro tanto da dov'era; il
## domatore è un ostacolo: si guardano solo le spinte che gli passano lontano.
const FAN_MIN_INSIDE: int = 4
const FAN_CROWD_RADIUS: float = 1.5
## Ventaglio, i nemici messi a mano: quanti dietro al primo sulla strada della
## foglia di mezzo (da trapassare); quanto di margine oltre hit_radius dalla
## strada delle altre foglie; il più lontano entro questa parte della gittata.
const FAN_PIERCED: int = 2
const FAN_LANE_MARGIN: float = 0.5
const FAN_REACH: float = 0.9
const GONE_SLACK: float = 0.05
const TAMER_CLEARANCE: float = 1.5
## Linfa vitale e Semi: quanti nemici fragili, quanti almeno vicino alla
## lumaca per il Campo di rovi, per quanti secondi si guarda.
const FRAGILE_COUNT: int = 40
const FIELD_MIN_INSIDE: int = 2
## Tentativi della prova di Radici profonde se la lumaca non si sposta come
## serve fra il Campo di rovi e la Srotolata.
const DEEP_ROOTS_ATTEMPTS: int = 3
const KILL_WINDOW: float = 4.0
## Quante uccisioni almeno sui rovi (e fuori) per dire che la prova vale.
const MIN_THORN_KILLS: int = 3
## Gli HP del domatore durante le prove.
const TAMER_HP: int = 100000
## Un colpo che uccide di sicuro (nessun autore).
const KILL_DAMAGE: float = 10000000.0

static var _quit_at_end: bool = false
static var _pose: int = 0

## La lumaca.
@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var tamer: Tamer
@export var evolution: EvolutionSystem
## Ogni quanti secondi arrivano altri nemici di prova, e quanti; solo se in
## tutto sono meno di max_enemies.
@export var spawn_every: float = 2.0
@export var spawn_amount: int = 30
@export var max_enemies: int = 150

var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _data: MonsterData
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
var _label: Label
var _current: String = ""
var _offered: bool = false

# Quello che si registra mentre si prova.
var _launches: Dictionary = {}  # slot -> [tempo, origine, a, b, frame]
var _area_hits: Array = []  # [tempo, forma, a, misura, colpo, frame, foglie già volate, danno in quel momento]
var _ground: Array = []  # [tempo, forma, a, misura, secondi, variante]
var _leaves: Array = []  # [tempo, inizio, fine, nemici presi, frame]
var _leaf_count: int = 0
var _seeds: Array = []  # [tempo, centro, raggio, secondi, frame]
var _heals: Array = []  # [tempo, quota, frame]
var _kills: Array = []  # [tempo, autore, tecnica, causa, punto, frame]
var _kill_batches: Array = []  # [frame, uccisioni sui rovi della lumaca, cerchi di Semi dopo]
var _boosts: Array = []  # [tempo, mostro, statistica, moltiplicatore]
var _trail: Array = []  # [tempo, larghezza, inizio, fine, secondi a terra]
var _reported: Array = []  # [frame, punto, danno] dall'orda
# Radici profonde: la Srotolata da guardare, e cosa c'era sotto quando è partita.
var _watch_sweep: TechniqueData
var _sweep_probe: Array = []  # [centro, raggio, punti dei nemici]


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_data = squad_members[LUMACA]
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
	squad.boost_changed.connect(func(monster: int, stat: MonsterData.Stat, multiplier: float) -> void: _boosts.append([_time, monster, stat, multiplier]))
	squad.trail_dropped.connect(func(a: Vector2, b: Vector2, width: float, attack: AttackInfo, _sting: float, seconds: float) -> void:
		if attack.source == LUMACA:
			_trail.append([_time, width, a, b, seconds]))
	horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	horde.enemies_defeated_by.connect(_on_defeated)
	horde.enemies_hit.connect(_on_enemies_hit)
	combat.area_damage_requested.connect(_on_area_damage_requested)
	combat.ground_area_started.connect(func(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, seconds: float, _color: Color, vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void: _ground.append([_time, shape, a, size, seconds, vfx]))
	combat.leaf_flew.connect(_on_leaf)
	combat.seed_planted.connect(func(center: Vector2, radius: float, seconds: float) -> void: _seeds.append([_time, center, radius, seconds, Engine.get_process_frames()]))
	combat.tamer_heal_requested.connect(func(fraction: float) -> void: _heals.append([_time, fraction, Engine.get_process_frames()]))
	evolution.evolution_offered.connect(func(_monster: int, _monster_data: MonsterData, _from: int, _to: int, _how: String) -> void: _offered = true)
	tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	# Il domatore non deve morire durante le prove.
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	# Nessuna passiva scelta all'inizio: le mette la prova, una alla volta.
	# Le mosse d'inizio della lumaca: Bramble Patch e Second Wind (vedi sopra).
	squad.set_start_moves(LUMACA, [BRAMBLE_PATCH, SECOND_WIND] as Array[TechniqueData])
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
			horde.spawn(spawn_amount, FRAGILE_KIND if _pose == 3 else PLAIN_KIND)
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)
	var shown: String = _names[LUMACA] if _names.size() > LUMACA else ""
	_label.text = "Lumaca, stadi 2 e 3: %s\n%s\n%s\nNemici: %d" % [shown, _current, evolution.progress_text(LUMACA), _enemy_count]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Lumaca stadi 2-3: squadra %s." % _data.name_at(0))
	await _wait(3.0)
	var stage_2: StageData = _data.stages[1]
	var stage_3: StageData = _data.stages[2]
	_check("stadio 1", "si muove a spirale (SPIRAL)", squad._behavior(LUMACA) == MonsterData.Behavior.SPIRAL, "movimento %d" % squad._behavior(LUMACA))
	var start: Array[TechniqueData] = [UNFURL, BRAMBLE_PATCH, SECOND_WIND]
	_check("stadio 1", "parte con %s" % _names_of(start), _has_moves(LUMACA, start), "mosse: %s" % _moves_text(LUMACA))
	_check("stadio 1", "Second Wind non è più nel suo gruppo d'inizio (nemmeno nelle firme)", not _start_group_has(SECOND_WIND) and not _data.signature_moves_at(2).has(SECOND_WIND), "")
	_check("stadio 1", "l'HUD dice Evolve: Liv. %d" % stage_2.evolution_level, evolution.progress_text(LUMACA) == "Evolve: Liv. %d" % stage_2.evolution_level, evolution.progress_text(LUMACA))

	_current = "stadio 2"
	print("Stadio 2: %s" % stage_2.display_name)
	evolution.on_monster_level_changed(LUMACA, stage_2.evolution_level, 0.0, 1.0)
	await _evolve(1, 0)
	var field: int = _slot_of_move(LUMACA, BRAMBLE_PATCH)
	_check("stadio 2", "nessuna mossa nuova (Bramble Patch non arriva più con lo stadio): %s" % _names_of(start), _has_moves(LUMACA, start) and _data.stage_signature_moves(1).is_empty(), "mosse: %s" % _moves_text(LUMACA))
	_check("stadio 2", "si chiama %s" % stage_2.display_name, _names.size() > LUMACA and _names[LUMACA] == stage_2.display_name, "nome: %s" % (_names[LUMACA] if _names.size() > LUMACA else "?"))
	_check("stadio 2", "si muove ancora a spirale (SPIRAL)", squad._behavior(LUMACA) == MonsterData.Behavior.SPIRAL, "movimento %d" % squad._behavior(LUMACA))
	_check("stadio 2", "l'HUD dice Evolve: Liv. %d" % stage_3.evolution_level, evolution.progress_text(LUMACA) == "Evolve: Liv. %d" % stage_3.evolution_level, evolution.progress_text(LUMACA))
	if field == -1:
		_report()
		return
	squad.set_passive(LUMACA, null)
	await _test_field(field)
	# Se la lumaca non si sposta come serve fra il Campo e la Srotolata, la
	# prova si ripete (DEEP_ROOTS_ATTEMPTS).
	for with: bool in [false, true]:
		for attempt: int in DEEP_ROOTS_ATTEMPTS:
			if await _test_deep_roots(field, _slot_of_move(LUMACA, UNFURL), stage_2.passives[0], with, attempt == DEEP_ROOTS_ATTEMPTS - 1):
				break
	await _test_no_green_run(_slot_of_move(LUMACA, SECOND_WIND), stage_2.passives[1])

	_current = "stadio 3"
	print("Stadio 3: %s" % stage_3.display_name)
	squad.set_passive(LUMACA, null)
	evolution.on_monster_level_changed(LUMACA, stage_3.evolution_level, 0.0, 1.0)
	await _evolve(2, 0)
	var fan: int = _slot_of_move(LUMACA, FROND_FAN)
	var full: Array[TechniqueData] = [UNFURL, BRAMBLE_PATCH, SECOND_WIND, FROND_FAN]
	_check("stadio 3", "arriva la firma Frond Fan nel quarto posto: %s" % _names_of(full), _has_moves(LUMACA, full), "mosse: %s" % _moves_text(LUMACA))
	_check("stadio 3", "si chiama %s" % stage_3.display_name, _names.size() > LUMACA and _names[LUMACA] == stage_3.display_name, "nome: %s" % (_names[LUMACA] if _names.size() > LUMACA else "?"))
	_check("stadio 3", "si muove ancora a spirale (SPIRAL)", squad._behavior(LUMACA) == MonsterData.Behavior.SPIRAL, "movimento %d" % squad._behavior(LUMACA))
	_check("stadio 3", "l'HUD non dice più niente (stadio finale)", evolution.progress_text(LUMACA) == "", evolution.progress_text(LUMACA))
	if fan == -1:
		_report()
		return
	squad.set_passive(LUMACA, null)
	await _test_fan(fan, null)
	await _test_fan(fan, stage_2.passives[0])
	await _test_thorn_kills(field, fan, stage_3.passives[0], false)
	await _test_thorn_kills(field, fan, stage_3.passives[0], true)
	await _test_thorn_kills(field, fan, stage_3.passives[1], false)
	await _test_thorn_kills(field, fan, stage_3.passives[1], true)
	_test_cards(field, fan)
	# Alla fine con la seconda passiva dello stadio 3, per vederla nell'HUD.
	squad.set_passive(LUMACA, stage_3.passives[1])
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Lumaca stadi 2-3: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Lumaca stadi 2-3: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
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
	_check("stadio %d" % (stage + 1), "passiva attiva %s" % passive.display_name, _passives.size() > LUMACA and _passives[LUMACA] == passive, "attiva: %s" % (_passives[LUMACA].display_name if _passives.size() > LUMACA and _passives[LUMACA] != null else "nessuna"))


func _wait_offered() -> void:
	var waited: float = 0.0
	while not _offered and waited < 3.0:
		await _wait(0.05)
		waited += 0.05


# Per guardare: il Campo di rovi, il Ventaglio di foglie o i Semi, ripetuti.
# Anche qui la lumaca evolve col sistema Evoluzione.
func _show_pose() -> void:
	evolution.on_monster_level_changed(LUMACA, _data.stages[1].evolution_level, 0.0, 1.0)
	await _wait_offered()
	_offered = false
	evolution.on_passive_picked(0)
	await _wait(0.2)
	if _pose >= 2:
		evolution.on_monster_level_changed(LUMACA, _data.stages[2].evolution_level, 0.0, 1.0)
		await _wait_offered()
		evolution.on_passive_picked(1)
		await _wait(0.2)
	if _pose != 3:
		squad.set_passive(LUMACA, null)
	await _wait(2.0)
	var slot: int = _slot_of_move(LUMACA, FROND_FAN if _pose == 2 else BRAMBLE_PATCH)
	_current = "posa: %s" % ("Semi" if _pose == 3 else _techniques[slot].display_name)
	while true:
		await _wait_ready([slot])
		if _pose == 2:
			_cast_toward(slot, await _crowd_in_range(_techniques[slot], FAN_MIN_INSIDE, FAN_CROWD_RADIUS))
		else:
			_cast(slot)
		await _wait(1.0)


# --- Campo di rovi -------------------------------------------------------------

# Senza mira: rovi attorno a lei per un raggio (che segue l'Area), un colpo al
# lancio, poi restano a terra duration secondi pungendo a scatti chi ci sta
# dentro; ogni colpo indebolisce (lo stato della Natura, coi suoi numeri).
# Si vedono come spuntoni a terra.
func _test_field(slot: int) -> void:
	var group: String = "Campo di rovi"
	_current = group
	var technique: TechniqueData = _techniques[slot]
	var source: TechniqueData = technique.source_file()
	await _wait_ready([slot])
	var start: float = _time
	_cast(slot)
	await _wait(technique.duration + 0.5)
	var launch: Array = _launches.get(slot, [])
	var hits: Array = _hits_of(technique, start)
	_check(group, "parte e colpisce", not launch.is_empty() and not hits.is_empty(), "lancio: %s, colpi: %d" % [not launch.is_empty(), hits.size()])
	if launch.is_empty() or hits.is_empty():
		return
	var center: Vector2 = launch[1]
	var area: float = squad._stat_multiplier(LUMACA, MonsterData.Stat.AREA)
	_check(group, "senza mira: il cerchio è attorno a lei, raggio %.2f (base %.1f per l'Area)" % [technique.radius, source.radius], (launch[2] as Vector2).distance_to(center) < 0.001 and _near(technique.radius, source.radius * area), "a %.3f da lei" % (launch[2] as Vector2).distance_to(center))
	var first: Array = hits[0]
	var attack: AttackInfo = first[4]
	var weaken: float = source.type.state_amount
	var weaken_for: float = source.type.state_seconds
	_check(group, "colpo al lancio: %.2f di Natura nel cerchio, della lumaca, fa reagire, indebolisce (-%.0f%% al domatore) per %.1f s, non rallenta" % [technique.damage, weaken * 100.0, weaken_for], first[5] == launch[4] and first[1] == TechniqueData.Shape.CIRCLE and (first[2] as Vector2).distance_to(center) < 0.001 and _near(first[3], technique.radius) and _near(attack.damage, technique.damage) and attack.attack_type == source.type and attack.source == LUMACA and attack.can_react and _near(attack.weaken_fraction, weaken) and _near(attack.weaken_seconds, weaken_for) and attack.slow_seconds == 0.0 and attack.knockback == 0.0, "danno %.2f, indebolisce %.2f per %.2f, rallenta per %.2f" % [attack.damage, attack.weaken_fraction, attack.weaken_seconds, attack.slow_seconds])
	var ticks: Array = hits.slice(1)
	var expected_ticks: int = roundi(technique.duration / CombatSystem.BURN_TICK)
	var tick_damage: float = technique.damage_per_second * CombatSystem.BURN_TICK
	var ticks_ok: bool = absi(ticks.size() - expected_ticks) <= 1
	# Dal passo M16 i rovi del Campo, quando lo lancia lei, crescono come la
	# scia (la scena non ascolta bramble_grown, così il combattimento li fa
	# vedere come prima): il gradino di ogni puntura si legge da quanto è
	# larga, e il danno deve essere quello di quel gradino.
	var steps: int = _data.bramble_growth_steps
	var seen: Dictionary = {}
	for tick: Array in ticks:
		var sting: AttackInfo = tick[4]
		var level: int = roundi((tick[3] / technique.radius - 1.0) / (_data.bramble_max_size_multiplier - 1.0) * steps)
		var share: float = float(level) / steps
		seen[level] = true
		ticks_ok = ticks_ok and tick[1] == TechniqueData.Shape.CIRCLE and (tick[2] as Vector2).distance_to(center) < 0.001 and _near(tick[3], technique.radius * lerpf(1.0, _data.bramble_max_size_multiplier, share)) and _near(tick[7], tick_damage * lerpf(1.0, _data.bramble_max_damage_multiplier, share)) and sting.source == LUMACA and not sting.can_react and _near(sting.weaken_fraction, weaken) and _near(sting.weaken_seconds, weaken_for)
	var span: float = (ticks[ticks.size() - 1][0] - launch[0]) if not ticks.is_empty() else 0.0
	_check(group, "poi resta %.1f s: %d punture da %.2f (%.2f al secondo), che crescono coi rovi fino a x%.1f e indeboliscono anche loro" % [technique.duration, expected_ticks, tick_damage, technique.damage_per_second, _data.bramble_max_damage_multiplier], ticks_ok and seen.size() == _data.bramble_growth_steps + 1 and absf(span - technique.duration) <= TIME_TOLERANCE, "%d punture in %.2f s, gradini %s" % [ticks.size(), span, seen.keys()])
	var ground: Array = _ground.filter(func(g: Array) -> bool: return g[0] >= start and (g[2] as Vector2).distance_to(center) < 0.001)
	_check(group, "a terra si vedono gli spuntoni (SPIKES) nel cerchio per %.1f s (la scena non ha BrambleView: si vedono fissi come prima)" % technique.duration, ground.size() == 1 and ground[0][1] == TechniqueData.Shape.CIRCLE and _near(ground[0][3], technique.radius) and _near(ground[0][4], technique.duration) and ground[0][5] == TechniqueData.Vfx.SPIKES, "%d aree" % ground.size())
	_check(group, "sono i suoi rovi (contano per Linfa vitale e Semi)", source.thorns and technique.thorns, "")


# --- Radici profonde -----------------------------------------------------------

# Nemici nuovi messi a mano, fermi (storditi) e indeboliti senza autore; il
# Campo di rovi indebolisce quelli dentro (da lei); poi la Srotolata li spinge.
# Con la passiva, chi è dentro il Campo resta dov'è (inchiodato), chi è fuori
# (indebolito ma non da lei) vola via; senza, volano via tutti.
# Niente lasciato al caso: prima si tolgono tutti i nemici e si fermano i
# rinforzi (i nemici vecchi, consumati dalla scia e dalle prove di prima, a
# volte morivano sui rovi proprio durante la prova: il loro posto restava
# vuoto, come se si fossero mossi). Dopo il Campo nascono nemici nuovi: un
# gruppo vicino al centro del Campo; quando la lumaca si è spostata abbastanza
# (la Srotolata è attorno a lei), un gruppo fuori dal Campo ma sotto la
# Srotolata. Distanziati, lontani dal domatore, e nessuno spinto atterra dove
# stava un altro.
## Ritorna false (senza controlli) se la lumaca non si è spostata come serve e si può ripetere.
func _test_deep_roots(field: int, sweep: int, p: PassiveData, with: bool, last_attempt: bool) -> bool:
	var group: String = p.display_name + (" (con la passiva)" if with else " (senza)")
	_current = group
	squad.set_passive(LUMACA, p if with else null)
	await _wait_ready([field, sweep])
	var field_technique: TechniqueData = _techniques[field]
	var sweep_technique: TechniqueData = _techniques[sweep]
	_spawning = false
	_kill_all()
	await _wait(0.1)
	var start: float = _time
	_cast(field)
	var waited: float = 0.0
	while waited < 3.0 and (_launches.get(field, []) as Array).is_empty():
		await _wait(0.02)
		waited += 0.02
	var launch: Array = _launches.get(field, [])
	if launch.is_empty() or launch[0] < start:
		_check(group, "Campo di rovi e Srotolata partono", false, "il Campo non parte")
		_end_deep_roots()
		return true
	var field_center: Vector2 = launch[2]
	# Dentro la Srotolata: entro inner dal suo centro. Fuori dal Campo: oltre
	# outer dal suo centro. La lumaca deve essere fra far_min e far_max dal
	# centro del Campo: così fuori c'è posto, e quelli dentro restano sotto la
	# Srotolata. Si lancia quando è a metà fra le due (più posto per sbagliare).
	var inner: float = sweep_technique.radius + ENEMY_RADIUS - BORDER_BAND - DEEP_ROOTS_MARGIN
	var outer: float = field_technique.radius + ENEMY_RADIUS + BORDER_BAND + DEEP_ROOTS_MARGIN
	var far_min: float = outer - inner + DEEP_ROOTS_SPACING
	var far_max: float = inner - DEEP_ROOTS_CORE
	horde.spawn(DEEP_ROOTS_SIDE * 2, PLAIN_KIND)
	var spawned: int = horde._count
	var inside_spots: PackedVector2Array = _spots_near(field_center, DEEP_ROOTS_CORE)
	var inside_count: int = mini(inside_spots.size(), spawned)
	for k: int in inside_count:
		_place_enemy(k, inside_spots[k])
	# Tutti fermi e indeboliti senza autore (anche quelli che aspettano dove
	# sono nati di andare fuori dal Campo); poi il Campo indebolisce quelli dentro.
	_freeze(true)
	var frozen_frame: int = Engine.get_process_frames()
	var ticked: bool = false
	var far: float = 0.0
	waited = 0.0
	while waited < DEEP_ROOTS_MOVE_WAIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
		ticked = ticked or _area_hits.any(func(h: Array) -> bool: return h[5] > frozen_frame and (h[4] as AttackInfo).technique == field_technique)
		far = _lumaca_world().distance_to(field_center)
		if ticked and far >= (far_min + far_max) * 0.5:
			break
	var sweep_center: Vector2 = _lumaca_world()
	var knock: float = sweep_technique.knockback_distance
	var outside_spots: PackedVector2Array = _spots_outside(sweep_center, inner, field_center, outer, inside_spots, knock)
	var outside_count: int = mini(outside_spots.size(), spawned - inside_count)
	for k: int in outside_count:
		_place_enemy(inside_count + k, outside_spots[k])
	var setup: String = "messi a mano: %d nel Campo, %d fuori (su %d nati); la lumaca a %.2f dal centro del Campo (serve %.2f-%.2f); il Campo ha punto dopo: %s" % [inside_count, outside_count, spawned, far, far_min, far_max, ticked]
	var suitable: bool = spawned == DEEP_ROOTS_SIDE * 2 and ticked and far >= far_min and far <= far_max and inside_count >= DEEP_ROOTS_MIN_SIDE and outside_count >= DEEP_ROOTS_MIN_SIDE
	if not suitable and not last_attempt:
		print("  %s: preparazione non adatta (%s), ripeto" % [group, setup])
		_end_deep_roots()
		return false
	_check(group, "preparazione: almeno %d nemici nuovi dentro il Campo e %d fuori, tutti sotto la Srotolata" % [DEEP_ROOTS_MIN_SIDE, DEEP_ROOTS_MIN_SIDE], suitable, setup)
	if not suitable:
		_end_deep_roots()
		return true
	# Chi non ha un posto se ne va: nessun altro nemico in giro.
	for k: int in range(inside_count + outside_count, spawned):
		_kill_enemy(k)
	_sweep_probe = []
	_watch_sweep = sweep_technique
	_cast(sweep)
	waited = 0.0
	while _sweep_probe.is_empty() and waited < 3.0:
		await _wait(0.02)
		waited += 0.02
	_watch_sweep = null
	if _sweep_probe.is_empty():
		_check(group, "Campo di rovi e Srotolata partono", false, "la Srotolata non parte")
		_end_deep_roots()
		return true
	await _wait(0.4)
	var field_reach: float = field_technique.radius + ENEMY_RADIUS
	var probe_center: Vector2 = _sweep_probe[0]
	var sweep_reach: float = _sweep_probe[1] + ENEMY_RADIUS
	var inside: int = 0
	var inside_stayed: int = 0
	var outside: int = 0
	var outside_stayed: int = 0
	var others: int = 0
	for point: Vector2 in _sweep_probe[2]:
		if point.distance_to(probe_center) > sweep_reach - BORDER_BAND:
			others += 1
			continue
		var stayed: bool = horde.nearest_enemy_position(point, STAY_SLACK).is_finite()
		var gap: float = point.distance_to(field_center)
		if gap <= field_reach - BORDER_BAND:
			inside += 1
			inside_stayed += 1 if stayed else 0
		elif gap >= field_reach + BORDER_BAND:
			outside += 1
			outside_stayed += 1 if stayed else 0
		else:
			others += 1
	var detail: String = "nel Campo %d (restano %d), fuori %d (restano %d)" % [inside, inside_stayed, outside, outside_stayed]
	_check(group, "sotto la Srotolata ci sono proprio i nemici messi a mano, nessuno sui bordi", inside == inside_count and outside == outside_count and others == 0 and probe_center.distance_to(sweep_center) < 0.01, "%s, sui bordi %d; centro a %.3f da dove era la lumaca" % [detail, others, probe_center.distance_to(sweep_center)])
	if with:
		_check(group, "i nemici sui suoi rovi (punti dal Campo di rovi) che la Srotolata spinge restano fermi sul posto (inchiodati %.1f s)" % p.seconds, inside >= DEEP_ROOTS_MIN_SIDE and inside_stayed == inside, detail)
		_check(group, "quelli indeboliti da altri (non sui suoi rovi) volano via lo stesso", outside >= DEEP_ROOTS_MIN_SIDE and outside_stayed == 0, detail)
	else:
		_check(group, "senza la passiva la Srotolata spinge via tutti, anche quelli indeboliti dal Campo", inside >= DEEP_ROOTS_MIN_SIDE and outside >= DEEP_ROOTS_MIN_SIDE and inside_stayed + outside_stayed == 0, detail)
	_end_deep_roots()
	return true


# Dopo Radici profonde e il Ventaglio: via i nemici messi a mano, tornano i rinforzi.
func _end_deep_roots() -> void:
	_kill_all()
	_spawning = true
	horde.spawn(spawn_amount * 2, PLAIN_KIND)


# Fino a DEEP_ROOTS_SIDE posti entro radius da center, distanti
# DEEP_ROOTS_SPACING fra loro e TAMER_CLEARANCE dal domatore.
func _spots_near(center: Vector2, radius: float) -> PackedVector2Array:
	var spots: PackedVector2Array = PackedVector2Array()
	var ring: float = 0.0
	while ring <= radius + 0.001 and spots.size() < DEEP_ROOTS_SIDE:
		for step: int in 24:
			var spot: Vector2 = center + Vector2.from_angle(TAU * step / 24.0) * ring
			if spots.size() < DEEP_ROOTS_SIDE and spot.distance_to(_tamer_pos) >= TAMER_CLEARANCE and _apart(spot, spots):
				spots.append(spot)
		ring += 0.4
	return spots


# Fino a DEEP_ROOTS_SIDE posti sotto la Srotolata (entro inner da
# sweep_center) e fuori dal Campo (oltre outer da field_center), a partire
# dalla parte più lontana dal Campo. Distanti DEEP_ROOTS_SPACING fra loro e da
# quelli in taken; la spinta (knock, via da sweep_center) passa lontano dal
# domatore; dove atterra ognuno (e ognuno di taken, se anche lui è spinto)
# resta lontano DEEP_ROOTS_LAND_CLEAR dal posto di partenza di ogni altro.
func _spots_outside(sweep_center: Vector2, inner: float, field_center: Vector2, outer: float, taken: PackedVector2Array, knock: float) -> PackedVector2Array:
	var spots: PackedVector2Array = PackedVector2Array()
	var away: Vector2 = sweep_center - field_center
	var axis: float = away.angle() if away.length_squared() > 0.0001 else 0.0
	for turn: int in 61:
		# 0, +6°, -6°, +12°, -12°... attorno alla direzione opposta al Campo.
		var angle: float = axis + deg_to_rad(6.0) * ceili(turn / 2.0) * (1.0 if turn % 2 == 1 else -1.0)
		# Ognuno a una distanza diversa dal centro: la ricerca dei vicini
		# (_enemies_within) di due alla stessa distanza ne troverebbe uno.
		var ring: float = inner - DEEP_ROOTS_RING_STEP * spots.size()
		while ring > 0.0 and spots.size() < DEEP_ROOTS_SIDE:
			var spot: Vector2 = sweep_center + Vector2.from_angle(angle) * ring
			ring -= 0.3
			if spot.distance_to(field_center) < outer or spot.distance_to(_tamer_pos) < TAMER_CLEARANCE or _on_trail(spot):
				continue
			var end: Vector2 = _landing(spot, sweep_center, knock)
			if Geometry2D.get_closest_point_to_segment(_tamer_pos, spot, end).distance_to(_tamer_pos) < TAMER_CLEARANCE:
				continue
			if not _apart(spot, spots) or not _apart(spot, taken):
				continue
			var clear: bool = true
			for other: Vector2 in spots + taken:
				clear = clear and end.distance_to(other) >= DEEP_ROOTS_LAND_CLEAR and _landing(other, sweep_center, knock).distance_to(spot) >= DEEP_ROOTS_LAND_CLEAR
			if clear:
				spots.append(spot)
	return spots


# Dal passo M16 Radici profonde guarda chi è sui suoi rovi (anche la scia,
# non solo il Campo): un posto fuori dal Campo non deve stare sulla scia
# ancora a terra (cresciuta al massimo, più il nemico e un margine).
func _on_trail(spot: Vector2) -> bool:
	for piece: Array in _trail:
		if _time - (piece[0] as float) > (piece[4] as float) + 0.5:
			continue
		var reach: float = (piece[1] as float) * _data.bramble_max_size_multiplier * 0.5 + ENEMY_RADIUS + DEEP_ROOTS_MARGIN
		if Geometry2D.get_closest_point_to_segment(spot, piece[2], piece[3]).distance_to(spot) <= reach:
			return true
	return false


# Dove arriva un nemico in spot spinto via da center di knock.
func _landing(spot: Vector2, center: Vector2, knock: float) -> Vector2:
	var away: Vector2 = spot - center
	return spot + away.normalized() * knock if away.length_squared() > 0.0001 else spot


func _apart(spot: Vector2, others: PackedVector2Array) -> bool:
	for other: Vector2 in others:
		if other.distance_to(spot) < DEEP_ROOTS_SPACING:
			return false
	return true


# Mette il nemico numero i nel punto at, fermo (come le prove degli élite).
func _place_enemy(i: int, at: Vector2) -> void:
	horde._pos[i] = at
	horde._knock[i] = Vector2.ZERO
	horde._vel[i] = Vector2.ZERO


# Toglie il nemico numero i (un colpo enorme senza autore, solo su di lui).
func _kill_enemy(i: int) -> void:
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	kill.single_target = true
	var at: Vector2 = horde._pos[i]
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.01, kill)


# --- Fiori di spine al posto di Corsa verde --------------------------------

# Dal passo M16 la seconda passiva dello stadio 2 è Fiori di spine, non più
# Corsa verde (che allungava lo Slancio e allargava la scia): con lei e senza,
# lo Slancio dura uguale e la scia è larga uguale.
func _test_no_green_run(slot: int, p: PassiveData) -> void:
	var technique: TechniqueData = _techniques[slot]
	var width: float = _data.base_attack_width * squad._stat_multiplier(LUMACA, MonsterData.Stat.AREA)
	for with: bool in [false, true]:
		var group: String = p.display_name + (" (con la passiva)" if with else " (senza)")
		_current = group
		squad.set_passive(LUMACA, p if with else null)
		await _wait_ready([slot])
		var start: float = _time
		_cast(slot)
		var waited: float = 0.0
		var on: Array = []
		var off: Array = []
		while waited < WAIT_LIMIT and off.is_empty():
			await _wait(0.05)
			waited += 0.05
			var mine: Array = _boosts.filter(func(b: Array) -> bool: return b[0] >= start and b[1] == LUMACA and b[2] == MonsterData.Stat.MOVE_SPEED)
			on = mine.filter(func(b: Array) -> bool: return b[3] > 1.0)
			off = mine.filter(func(b: Array) -> bool: return b[3] == 1.0)
		if on.is_empty() or off.is_empty():
			_check(group, "lo Slancio parte e finisce", false, "")
			continue
		var lasted: float = off[0][0] - on[0][0]
		var expected: float = technique.duration
		_check(group, "lo Slancio dura %.1f s" % expected, absf(lasted - expected) <= TIME_TOLERANCE, "%.2f s" % lasted)
		await _wait(1.0)
		var during: Array = _trail.filter(func(t: Array) -> bool: return t[0] > on[0][0] + 0.05 and t[0] < off[0][0] - 0.05)
		var after: Array = _trail.filter(func(t: Array) -> bool: return t[0] > off[0][0] + 0.05)
		var wide: float = width
		var during_ok: bool = during.size() >= 3 and during.all(func(t: Array) -> bool: return _near(t[1], wide))
		var after_ok: bool = after.size() >= 1 and after.all(func(t: Array) -> bool: return _near(t[1], width))
		_check(group, "mentre dura la scia è larga %.2f, dopo torna %.2f" % [wide, width], during_ok and after_ok, "%d pezzi durante (%s), %d dopo (%s)" % [during.size(), _widths(during), after.size(), _widths(after)])


func _widths(entries: Array) -> String:
	var seen: PackedStringArray = PackedStringArray()
	for entry: Array in entries:
		var text: String = "%.2f" % entry[1]
		if not seen.has(text):
			seen.append(text)
	return ", ".join(seen)


# --- Ventaglio di foglie -------------------------------------------------------

# Si mira un cono verso un gruppo di nemici fermi (storditi). Partono hits
# foglie sparse su tutta l'apertura, lunghe quanto la gittata. Ognuna prende
# il primo nemico che incontra (danno pieno, spinto indietro nel verso della
# foglia) e poi trapassa gli altri, sempre meno danno, senza spinta. Con
# Radici profonde (passive) il colpo che spinge porta l'inchiodo, ma questi
# nemici non sono indeboliti da lei: volano via lo stesso.
# Niente lasciato al caso: via tutti i nemici e niente rinforzi; nascono
# nemici nuovi, messi a mano davanti alla lumaca (vedi _place_fan_targets).
# Con la folla lasciata al caso due foglie vicine a volte prendevano come
# primo lo stesso nemico: la prima lo indeboliva (dal passo M19 il Ventaglio
# lascia l'indebolito, lo stato della Natura) e con Radici profonde la
# seconda lo trovava "indebolito da lei" e lo inchiodava sul posto.
func _test_fan(slot: int, passive: PassiveData) -> void:
	var group: String = "Ventaglio di foglie" + (" con %s" % passive.display_name if passive != null else "")
	_current = group
	squad.set_passive(LUMACA, passive)
	await _wait_ready([slot])
	_spawning = false
	_kill_all()
	await _wait(0.1)
	var technique: TechniqueData = _techniques[slot]
	var expected: int = maxi(technique.hits, 1) + FAN_PIERCED
	var target: Vector2 = _place_fan_targets(technique)
	if not target.is_finite():
		_check(group, "preparazione: %d nemici nuovi messi a mano sulle strade delle foglie" % expected, false, "nati %d, gittata %.2f" % [horde._count, technique.attack_range])
	else:
		# Fermi subito, e il lancio nello stesso frame: la lumaca non si sposta.
		_freeze(false)
		await _fan_checks(slot, passive, group, target)
	_end_deep_roots()


# Fa nascere i nemici del Ventaglio e li mette davanti alla lumaca, dalla
# parte opposta al domatore (così nessuna spinta gli passa vicino): uno sulla
# strada di ogni foglia e, su quella di mezzo, altri FAN_PIERCED dietro al
# primo (da trapassare), distanti DEEP_ROOTS_SPACING. Ognuno sta sulla strada
# di una foglia sola (dalle strade delle altre dista almeno hit_radius +
# FAN_LANE_MARGIN), quindi ogni primo nemico è preso da una foglia sola e
# nessuno lo indebolisce prima del suo colpo. Risponde il punto da mirare
# (INF se i nemici non sono nati tutti o non stanno nella gittata).
func _place_fan_targets(technique: TechniqueData) -> Vector2:
	var count: int = maxi(technique.hits, 1)
	horde.spawn(count + FAN_PIERCED, PLAIN_KIND)
	var origin: Vector2 = _lumaca_world()
	var away: Vector2 = origin - _tamer_pos
	var aim: Vector2 = away.normalized() if away.length_squared() > 0.0001 else Vector2.RIGHT
	var half: float = deg_to_rad(technique.angle_degrees) * 0.5
	var gap: float = minf(2.0 * half / (count - 1), PI * 0.5) if count > 1 else PI * 0.5
	var near: float = (technique.hit_radius + FAN_LANE_MARGIN) / sin(gap)
	if horde._count != count + FAN_PIERCED or near + FAN_PIERCED * DEEP_ROOTS_SPACING > technique.attack_range * FAN_REACH:
		return Vector2.INF
	var n: int = 0
	var middle: int = count / 2
	for k: int in count:
		var turn: float = lerpf(-half, half, float(k) / (count - 1)) if count > 1 else 0.0
		var direction: Vector2 = aim.rotated(turn)
		for row: int in 1 + (FAN_PIERCED if k == middle else 0):
			_place_enemy(n, origin + direction * (near + DEEP_ROOTS_SPACING * row))
			n += 1
	return origin + aim * technique.attack_range


# I controlli del Ventaglio, coi nemici già messi a mano e fermi.
func _fan_checks(slot: int, passive: PassiveData, group: String, target: Vector2) -> void:
	var technique: TechniqueData = _techniques[slot]
	var source: TechniqueData = technique.source_file()
	var start: float = _time
	_cast_toward(slot, target)
	var waited: float = 0.0
	while waited < 3.0 and _leaves.filter(func(l: Array) -> bool: return l[0] >= start).size() < technique.hits:
		await _wait(0.02)
		waited += 0.02
	var launch: Array = _launches.get(slot, [])
	var leaves: Array = _leaves.filter(func(l: Array) -> bool: return l[0] >= start)
	_check(group, "partono %d foglie, tutte nel frame del lancio, dalla lumaca" % technique.hits, not launch.is_empty() and leaves.size() == technique.hits and leaves.all(func(l: Array) -> bool: return l[4] == launch[4] and (l[1] as Vector2).distance_to(launch[1]) < 0.001), "%d foglie" % leaves.size())
	if launch.is_empty() or leaves.size() != technique.hits:
		return
	var origin: Vector2 = launch[1]
	var aim: Vector2 = ((launch[3] as Vector2) - (launch[2] as Vector2)).normalized()
	var half: float = deg_to_rad(technique.angle_degrees) * 0.5
	var spread_ok: bool = true
	var angles: PackedStringArray = PackedStringArray()
	for k: int in leaves.size():
		var span: Vector2 = (leaves[k][2] as Vector2) - (leaves[k][1] as Vector2)
		var expected: float = lerpf(-half, half, float(k) / maxf(leaves.size() - 1, 1))
		var angle: float = aim.angle_to(span)
		angles.append("%.1f°" % rad_to_deg(angle))
		spread_ok = spread_ok and absf(angle - expected) <= deg_to_rad(0.5) and _near(span.length(), technique.attack_range)
	_check(group, "sparse su tutta l'apertura (%.0f°, base %.0f per l'Area), lunghe %.2f (la gittata)" % [technique.angle_degrees, source.angle_degrees, technique.attack_range], spread_ok, ", ".join(angles))
	# Foglia per foglia: i nemici presi e i colpi mandati all'orda.
	var path_ok: bool = true
	var first_ok: bool = true
	var pierce_ok: bool = true
	var most_pierced: int = 0
	var reacting: int = 0
	var all_hits: Array = _hits_of(technique, start)
	var expected_hits: Array = []  # [punto, danno]
	for k: int in leaves.size():
		var leaf: Array = leaves[k]
		var points: PackedVector2Array = leaf[3]
		var direction: Vector2 = ((leaf[2] as Vector2) - (leaf[1] as Vector2)).normalized()
		var length: float = (leaf[2] as Vector2).distance_to(leaf[1])
		path_ok = path_ok and points.size() <= technique.pierce_max + 1
		var last_along: float = -INF
		for point: Vector2 in points:
			var rel: Vector2 = point - origin
			var along: float = rel.dot(direction)
			path_ok = path_ok and absf(rel.cross(direction)) <= technique.hit_radius + 0.001 and along >= -0.001 and along <= length + 0.001 and along >= last_along - 2.0 * technique.hit_radius
			last_along = maxf(last_along, along)
		most_pierced = maxi(most_pierced, points.size() - 1)
		# I colpi di questa foglia: mandati prima che lei avvisasse di essere volata.
		var strikes: Array = all_hits.filter(func(h: Array) -> bool: return h[6] == leaf[5])
		if strikes.size() != points.size():
			first_ok = false
			continue
		for j: int in strikes.size():
			var attack: AttackInfo = strikes[j][4]
			if attack.can_react:
				reacting += 1
			var common: bool = attack.single_target and attack.source == LUMACA and attack.attack_type == source.type and strikes[j][1] == TechniqueData.Shape.CIRCLE
			if j == 0:
				var behind: Vector2 = points[0] - direction * CombatSystem.LEAF_PUSH_OFFSET
				var root: float = passive.seconds if passive != null else 0.0
				first_ok = first_ok and common and (strikes[0][2] as Vector2).distance_to(behind) < 0.001 and _near(strikes[0][3], CombatSystem.LEAF_PUSH_OFFSET + CombatSystem.TRAP_GRAB_RADIUS) and _near(attack.damage, technique.damage) and _near(attack.knockback, technique.knockback_distance) and _near(attack.root_slowed_seconds, root)
				expected_hits.append([points[0], technique.damage])
			else:
				var damage: float = technique.damage * pow(source.pierce_falloff, j)
				pierce_ok = pierce_ok and common and (strikes[j][2] as Vector2).distance_to(points[j]) < 0.001 and _near(attack.damage, damage) and attack.knockback == 0.0 and attack.root_slowed_seconds == 0.0 and not attack.can_react
				expected_hits.append([points[j], damage])
	_check(group, "ogni foglia prende al massimo %d nemici, tutti sulla sua strada (entro %.2f), in ordine" % [technique.pierce_max + 1, technique.hit_radius], path_ok, "")
	var root_text: String = ", inchiodo %.1f s se rallentato da lei" % passive.seconds if passive != null else ""
	_check(group, "il primo nemico di ogni foglia: %.2f di Natura e spinto indietro di %.1f nel verso della foglia%s" % [technique.damage, technique.knockback_distance, root_text], first_ok and expected_hits.size() == all_hits.size(), "%d colpi per %d nemici presi" % [all_hits.size(), expected_hits.size()])
	_check(group, "gli altri li trapassa: %.2f, %.2f, %.2f... (x%.2f ognuno), senza spinta" % [technique.damage * source.pierce_falloff, technique.damage * pow(source.pierce_falloff, 2), technique.damage * pow(source.pierce_falloff, 3), source.pierce_falloff], pierce_ok, "")
	_check(group, "almeno una foglia trapassa 2 nemici o più", most_pierced >= 2, "al massimo %d trapassati" % most_pierced)
	var first_hit: bool = not (leaves[0][3] as PackedVector2Array).is_empty()
	_check(group, "solo il primo colpo della prima foglia può far reagire", reacting == (1 if first_hit else 0), "%d colpi che fanno reagire" % reacting)
	# L'orda applica davvero quei danni: i numeri che riporta (li manda col suo
	# giro del frame, quindi nel frame del lancio o in quello dopo).
	var reported: Array = _reported.filter(func(r: Array) -> bool: return r[0] == launch[4] or r[0] == launch[4] + 1)
	var missing: int = 0
	for hit: Array in expected_hits:
		var found: int = -1
		for r: int in reported.size():
			if (reported[r][1] as Vector2).distance_to(hit[0]) < 0.001 and _near(reported[r][2], hit[1]):
				found = r
				break
		if found == -1:
			missing += 1
		else:
			reported.remove_at(found)
	_check(group, "l'orda toglie proprio quei danni ai nemici presi", missing == 0 and not expected_hits.is_empty(), "%d colpi non trovati su %d" % [missing, expected_hits.size()])
	# La spinta: i primi nemici non sono più dove erano (si guardano quelli
	# che non vengono spinti contro il domatore, che nessuno attraversa).
	await _wait(0.3)
	var pushed: int = 0
	var gone: int = 0
	for leaf: Array in leaves:
		var points: PackedVector2Array = leaf[3]
		if points.is_empty():
			continue
		var direction: Vector2 = ((leaf[2] as Vector2) - (leaf[1] as Vector2)).normalized()
		var end: Vector2 = points[0] + direction * technique.knockback_distance
		if Geometry2D.get_closest_point_to_segment(_tamer_pos, points[0], end).distance_to(_tamer_pos) < TAMER_CLEARANCE:
			continue
		pushed += 1
		if not horde.nearest_enemy_position(points[0], GONE_SLACK).is_finite():
			gone += 1
	_check(group, "i primi nemici volano via (%s)" % ("non sono rallentati da lei" if passive != null else "spinti"), pushed >= 1 and gone == pushed, "%d spinti lontano dal domatore, %d non più lì" % [pushed, gone])


# --- Linfa vitale e Semi -------------------------------------------------------

# Nemici fragili che muoiono sulla scia, sul Campo di rovi (i suoi rovi) e
# sotto il Ventaglio di foglie (no). Linfa vitale: per ogni nemico morto sui
# rovi il domatore recupera heal_fraction, nello stesso frame; per gli altri
# niente. Semi: dove muore sui rovi nasce un cerchio di rovi (al massimo count
# insieme) che punge a scatti per seconds secondi. Senza la passiva, niente.
func _test_thorn_kills(field: int, fan: int, p: PassiveData, with: bool) -> void:
	var group: String = p.display_name + (" (con la passiva)" if with else " (senza)")
	_current = group
	squad.set_passive(LUMACA, p if with else null)
	await _wait_ready([field, fan])
	_spawning = false
	_kill_all()
	await _wait(0.2)
	horde.spawn(FRAGILE_COUNT, FRAGILE_KIND)
	var start: float = _time
	# Il Ventaglio sui nemici fragili appena sono a tiro (non sono rovi).
	_cast_toward(fan, await _crowd_in_range(_techniques[fan], 1, FAN_CROWD_RADIUS))
	# Il Campo di rovi quando ce n'è qualcuno vicino a lei (sono rovi).
	var waited: float = 0.0
	while waited < WAIT_LIMIT and _enemies_within(_lumaca_world(), _techniques[field].radius - 0.5).size() < FIELD_MIN_INSIDE:
		await _wait(0.02)
		waited += 0.02
	await _wait_free()
	_cast(field)
	await _wait(KILL_WINDOW)
	var kills: Array = _kills.filter(func(k: Array) -> bool: return k[0] >= start)
	var thorn_kills: Array = kills.filter(func(k: Array) -> bool: return _is_thorn_kill(k))
	var field_kills: int = thorn_kills.filter(func(k: Array) -> bool: return k[2] != null).size()
	var fan_kills: Array = kills.filter(func(k: Array) -> bool: return k[1] == LUMACA and k[2] != null and (k[2] as TechniqueData).source_file() == _techniques[fan].source_file())
	var counts: String = "%d sui rovi (%d sul Campo), %d col Ventaglio" % [thorn_kills.size(), field_kills, fan_kills.size()]
	_check(group, "muoiono nemici sui suoi rovi (scia e Campo di rovi) e col Ventaglio", thorn_kills.size() >= MIN_THORN_KILLS and field_kills >= 1 and fan_kills.size() >= 1, counts)
	var heals: Array = _heals.filter(func(h: Array) -> bool: return h[0] >= start)
	var seeds: Array = _seeds.filter(func(s: Array) -> bool: return s[0] >= start)
	if p.effect == PassiveData.Effect.LIFE_SAP:
		var total: float = 0.0
		for heal: Array in heals:
			total += heal[1]
		if not with:
			_check(group, "nessuna cura", heals.is_empty(), "%d cure" % heals.size())
		else:
			# Frame per frame: la cura è heal_fraction per ogni morto sui rovi.
			var frames_ok: bool = true
			for heal: Array in heals:
				var in_frame: int = thorn_kills.filter(func(k: Array) -> bool: return k[5] == heal[2]).size()
				frames_ok = frames_ok and in_frame > 0 and _near(heal[1], p.heal_fraction * in_frame)
			_check(group, "il domatore recupera il %.1f%% degli HP per ogni nemico morto sui rovi, nello stesso frame, e niente per quelli del Ventaglio" % (p.heal_fraction * 100.0), frames_ok and _near(total, p.heal_fraction * thorn_kills.size()), "%d cure, in tutto %.4f per %s" % [heals.size(), total, counts])
	else:
		if not with:
			_check(group, "nessun cerchio di rovi", seeds.is_empty(), "%d cerchi" % seeds.size())
		else:
			_check_seeds(group, p, start, thorn_kills, fan_kills, seeds)
	_kill_all()
	_spawning = true
	horde.spawn(spawn_amount * 2, PLAIN_KIND)
	await _wait(3.0)


func _check_seeds(group: String, p: PassiveData, start: float, thorn_kills: Array, fan_kills: Array, seeds: Array) -> void:
	# Ogni cerchio nasce dove è morto un nemico sui rovi, nello stesso frame.
	var placed_ok: bool = seeds.size() >= MIN_THORN_KILLS
	for seed: Array in seeds:
		var match_kill: bool = thorn_kills.any(func(k: Array) -> bool: return k[5] == seed[4] and (k[4] as Vector2).distance_to(seed[1]) < 0.001)
		var on_fan: bool = fan_kills.any(func(k: Array) -> bool: return (k[4] as Vector2).distance_to(seed[1]) < 0.001)
		placed_ok = placed_ok and match_kill and not on_fan and _near(seed[2], p.radius) and _near(seed[3], p.seconds)
	_check(group, "dove un nemico muore sui rovi nasce un cerchio di rovi (raggio %.1f, %.1f s), nello stesso frame; dove muore per il Ventaglio no" % [p.radius, p.seconds], placed_ok, "%d cerchi per %d morti sui rovi" % [seeds.size(), thorn_kills.size()])
	# Uno per ogni morto sui rovi, finché ce ne sono meno di count.
	var batches: Array = _kill_batches.filter(func(b: Array) -> bool: return b[3] >= start)
	var cap_ok: bool = true
	var most: int = 0
	for batch: Array in batches:
		var planted: int = seeds.filter(func(s: Array) -> bool: return s[4] == batch[0]).size()
		most = maxi(most, batch[2])
		cap_ok = cap_ok and batch[2] <= p.count and (planted == batch[1] or batch[2] == p.count)
	_check(group, "un cerchio per ogni morto sui rovi, al massimo %d insieme" % p.count, cap_ok, "al massimo %d insieme" % most)
	# Le punture del primo cerchio: ogni interval secondi, per seconds secondi.
	if seeds.is_empty():
		return
	var first: Array = seeds[0]
	var stings: Array = _area_hits.filter(func(h: Array) -> bool: return h[0] >= first[0] and (h[2] as Vector2).distance_to(first[1]) < 0.001 and _near(h[3], p.radius))
	var stings_ok: bool = absi(stings.size() - roundi(p.seconds / p.interval)) <= 1 and not stings.is_empty() and absf(stings[0][0] - first[0] - p.interval) <= TIME_TOLERANCE
	for sting: Array in stings:
		var attack: AttackInfo = sting[4]
		stings_ok = stings_ok and sting[1] == TechniqueData.Shape.CIRCLE and _near(attack.damage, p.damage) and attack.source == LUMACA and attack.technique == null and attack.attack_type == _data.primary_type
	_check(group, "il cerchio punge con %.1f di Natura ogni %.1f s per %.1f s, della lumaca" % [p.damage, p.interval, p.seconds], stings_ok, "%d punture, la prima dopo %.2f s" % [stings.size(), (stings[0][0] - first[0]) if not stings.is_empty() else -1.0])
	var ground: Array = _ground.filter(func(g: Array) -> bool: return g[0] >= start and g[1] == TechniqueData.Shape.CIRCLE and _near(g[3], p.radius) and g[5] == TechniqueData.Vfx.SPIKES)
	_check(group, "ogni cerchio si vede (spuntoni a terra)", ground.size() == seeds.size(), "%d disegnati per %d cerchi" % [ground.size(), seeds.size()])


# Un'uccisione della lumaca sui suoi rovi: un colpo (non reazione né danno nel
# tempo) della scia o dei cerchi di Semi (nessuna tecnica) o del Campo di rovi.
func _is_thorn_kill(kill: Array) -> bool:
	if kill[1] != LUMACA or kill[3] != Horde.KILL_HIT:
		return false
	var technique: TechniqueData = kill[2]
	return technique == null or technique.thorns


# --- Le carte nuove --------------------------------------------------------------

func _test_cards(field: int, fan: int) -> void:
	var group: String = "carte"
	var progression: ProgressionConfig = load("res://data/config/progression.tres") as ProgressionConfig
	var wide: CardData = CardData.technique_card(load("res://data/moves/nature/bramble_patch.tres") as TechniqueData, &"radius", 1.25, 0.0, "Rovi invadenti")
	var sharp: CardData = CardData.technique_card(load("res://data/moves/signatures/frond_fan.tres") as TechniqueData, &"damage", 1.3, 0.0, "Foglie affilate")
	# Le carte di tecnica sono state tolte col passo M8 (arrivano i potenziamenti, M9):
	# queste due sono fatte dal codice e passano per la stessa strada.
	_check(group, "nessuna carta di tecnica fra le carte del level-up (%s e %s sono di prova)" % [wide.display_name, sharp.display_name], progression.cards.all(func(c: CardData) -> bool: return c.kind != CardData.Kind.TECHNIQUE), "")
	_check(group, "%s è del Campo di rovi, %s del Ventaglio di foglie" % [wide.display_name, sharp.display_name], wide.technique == _techniques[field].source_file() and sharp.technique == _techniques[fan].source_file(), "")
	var radius_before: float = _techniques[field].radius
	var damage_before: float = _techniques[fan].damage
	squad.on_card_applied(wide)
	squad.on_card_applied(sharp)
	_check(group, "%s: raggio del Campo %.2f → %.2f (x%.2f)" % [wide.display_name, radius_before, radius_before * wide.multiplier, wide.multiplier], _near(_techniques[field].radius, radius_before * wide.multiplier), "%.2f" % _techniques[field].radius)
	_check(group, "%s: danno delle foglie %.2f → %.2f (x%.2f)" % [sharp.display_name, damage_before, damage_before * sharp.multiplier, sharp.multiplier], _near(_techniques[fan].damage, damage_before * sharp.multiplier), "%.2f" % _techniques[fan].damage)


# --- Segnali registrati --------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_technique_launched(slot: int, _technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	_launches[slot] = [_time, origin, a, b, Engine.get_process_frames()]


func _on_area_damage_requested(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, attack: AttackInfo) -> void:
	_area_hits.append([_time, shape, a, size, attack, Engine.get_process_frames(), _leaf_count, attack.damage])
	# Radici profonde: dove sono i nemici sotto la Srotolata quando parte (la
	# spinta li muove dal frame dopo).
	if _watch_sweep != null and attack.technique == _watch_sweep and attack.can_react:
		_watch_sweep = null
		_sweep_probe = [a, size, _enemies_within(a, size + ENEMY_RADIUS)]


func _on_leaf(start: Vector2, end: Vector2, hits: PackedVector2Array) -> void:
	_leaves.append([_time, start, end, hits, Engine.get_process_frames(), _leaf_count])
	_leaf_count += 1


# Arriva dopo il combattimento (collegato prima nella scena): i cerchi di Semi
# di questo avviso sono già nati.
func _on_defeated(sources: PackedInt32Array, techniques: Array[TechniqueData], _kinds: Array[EnemyData], _corrupted: PackedByteArray, causes: PackedByteArray, positions: PackedVector2Array) -> void:
	var frame: int = Engine.get_process_frames()
	var thorns: int = 0
	for k: int in sources.size():
		var kill: Array = [_time, sources[k], techniques[k], causes[k], positions[k], frame]
		_kills.append(kill)
		if _is_thorn_kill(kill):
			thorns += 1
	_kill_batches.append([frame, thorns, combat._seeds_left.size(), _time])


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


func _lumaca_world() -> Vector2:
	return squad._world_positions[LUMACA]


# Ferma tutti i nemici: uno stordimento senza autore (e, se slow, anche un
# rallentamento senza autore), senza danno né segno.
func _freeze(slow: bool) -> void:
	var hold: AttackInfo = AttackInfo.new(0.0, null, false)
	hold.leaves_mark = false
	hold.stun_seconds = FREEZE_SECONDS
	if slow:
		# Indeboliti senza autore (Radici profonde guarda chi li ha indeboliti).
		hold.weaken_fraction = FREEZE_SLOW
		hold.weaken_seconds = FREEZE_SECONDS
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 1000.0, hold)


# Un punto su un nemico a tiro della tecnica che ne ha attorno almeno
# min_inside entro radius (aspetta al massimo WAIT_LIMIT); se non lo trova,
# verso il domatore.
func _crowd_in_range(technique: TechniqueData, min_inside: int, radius: float) -> Vector2:
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		var origin: Vector2 = _lumaca_world()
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
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 1000.0, kill)


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= NUMBER_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


# Aspetta che le tecniche siano pronte e che la lumaca sia libera.
func _wait_ready(slots: Array) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		var ready_now: bool = true
		for slot: int in slots:
			if slot >= 0 and slot < _cooldowns.size() and _cooldowns[slot] > 0.0:
				ready_now = false
		if ready_now and squad._held[LUMACA] == 0:
			break
		await get_tree().process_frame
		waited += get_process_delta_time()
	await _wait(0.4)


# Aspetta che la lumaca non abbia tecniche in coda.
func _wait_free() -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT and squad._held[LUMACA] == 1:
		await get_tree().process_frame
		waited += get_process_delta_time()


# Lancio senza mira: in coda a Focus chiuso, così parte subito.
func _cast(slot: int) -> void:
	var origin: Vector2 = _lumaca_world()
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, origin, origin)


# Un cono (o una linea) mirato verso il punto toward, lungo la gittata.
func _cast_toward(slot: int, toward: Vector2) -> void:
	var origin: Vector2 = _lumaca_world()
	var direction: Vector2 = toward - origin
	direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.UP
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, origin, origin + direction * _techniques[slot].attack_range)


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


# Se il gruppo d'inizio della lumaca ha la mossa move.
func _start_group_has(move: TechniqueData) -> bool:
	for entry: MoveEntry in _data.start_moves:
		if entry.move == move:
			return true
	return false
