extends CanvasLayer
## Scena di prova del passo 26h: gli stadi 2 e 3 della linea del tasso degli
## occhi (Demonasso → Tessonasso → Rampasso). Squadra: il tasso da solo (la
## Corruzione non reagisce con niente e nessun altro mostro mette segni sui
## nemici: così si vede chi è corrotto e perché).
## Porta il tasso allo stadio 2 con l'impresa vera (terrorizzare 50 nemici con
## L'occhio si apre, lanciato dalla coda) e controlla nome, tecniche, movimento
## e HUD; lancia l'Artigliata (linea davanti a sé, danno e corrotto) e la
## lancia a fame piena (la sazia: danno più forte, fame a zero), prova Bava
## corrotta senza e con e Divorare senza e con (e il conto dei corrotti
## sconfitti verso lo stadio 3). Poi lo porta allo stadio 3 (riserva al livello
## 12), lancia il Raggio dal sottosuolo (colonna nel cerchio mirato; i corrotti
## che uccide passano la corruzione ai vicini), prova Morso mostruoso e Occhi
## sulle strisce senza e con. Alla fine l'anteprima della mira e le 2 carte.
## Dal passo M17 (la fame del tasso, provata tutta in test_tasso_hunger) la
## prova tiene la fame a zero, tranne dove serve (Bava corrotta a fame alta,
## Ravage che la sazia): così i danni restano quelli della mossa. In questa
## scena la caccia ai non corrotti non è collegata: il tasso resta nel Campo.
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Tasso stadi 2-3: tutto come previsto" oppure l'elenco di cosa non va.
## Con -- --quit-at-end si chiude da sola.
## Dal passo M4 (quattro posti) il tasso parte con la firma Third Eye e le
## prime 2 mosse del gruppo d'inizio che hanno un file; allo stadio 2 arriva la
## firma Ravage, allo stadio 3 niente (Grave Burst c'è dall'inizio). Le mosse
## attese si calcolano dai dati; la prova dà a inizio run (set_start_moves) le
## prime 2 del gruppo d'inizio ma con dentro di sicuro Grave Burst, che le
## serve allo stadio 3 (_start_moves_for).
##
## Per avere situazioni sicure (non lasciate al caso) la prova:
## - usa nemici di prova robusti (300 HP) e, per il Raggio dal sottosuolo,
##   anche nemici fragili (1 HP), e aspetta di averli nei posti giusti;
## - ferma i nemici con uno stordimento senza autore quando conta dove sono, e
##   toglie con un colpo senza autore quelli che darebbero fastidio;
## - mette lei il segno della Corruzione (un colpo senza danno né autore) sui
##   nemici che devono essere corrotti, e uccide lei, con un colpo del tasso,
##   quelli che servono a Divorare;
## - quando i graffi del tasso darebbero fastidio (mettono il segno della
##   Corruzione) gli sposta in là il prossimo attacco base;
## - segue i nemici uno per uno leggendo i dati dell'orda (solo la prova lo
##   fa: i sistemi no);
## - per non aspettare le ricariche le azzera lei (le tecniche le lancia
##   comunque la squadra, dalla coda).
##
## -- --pose=1 (Artigliata), --pose=2 (Raggio dal sottosuolo, con dei corrotti
## nel cerchio), --pose=3 (Morso mostruoso) o --pose=4 (Third Eye con Occhi
## sulle strisce): niente
## prove, solo quella cosa ripetuta, per guardarla.

## Tolleranza relativa sui numeri; tolleranza sui tempi (secondi di gioco).
const NUMBER_TOLERANCE: float = 0.01
const TIME_TOLERANCE: float = 0.15
## Per quanti secondi di gioco aspettare al massimo una ricarica o un evento.
const WAIT_LIMIT: float = 30.0
## Per quanti secondi al massimo si lancia L'occhio si apre per arrivare allo stadio 2.
const TERROR_LIMIT: float = 90.0
## Il mostro della squadra.
const TASSO: int = 0
## Le mosse che la prova usa (i file).
const THIRD_EYE: TechniqueData = preload("res://data/moves/signatures/third_eye.tres")
const GRAVE_BURST: TechniqueData = preload("res://data/moves/corruption/grave_burst.tres")
const RAVAGE: TechniqueData = preload("res://data/moves/signatures/ravage.tres")
## I tipi di nemico della scena: quello di prova e quello fragile.
const PLAIN_KIND: int = 0
const FRAGILE_KIND: int = 1
## Il raggio dei nemici di prova (nei dati della scena).
const ENEMY_RADIUS: float = 0.4
## Lo stordimento senza autore che ferma i nemici.
const FREEZE_SECONDS: float = 7.0
## Un punto "è lì" se dista meno di tanto (unità).
const SAME_POINT: float = 0.1
## Grave Burst: due nemici a distanze diverse meno di così da chi muore valgono
## uno l'altro (il combattimento salta chi è entro 0,001 dall'ultimo trovato).
const NEAR_TIE: float = 0.0015
## Gli HP del domatore durante le prove.
const TAMER_HP: int = 100000
## Un colpo che uccide di sicuro.
const KILL_DAMAGE: float = 10000000.0
## Per tenere fermi i graffi del tasso (secondi al prossimo attacco base).
const CLAWS_OFF: float = 1000.0
## Di quanto (secondi di gioco) il corrotto può durare più o meno di quanto
## dice la mossa (i frame lunghi della macchina carica).
const CORRUPT_TOLERANCE: float = 0.25
## Bava corrotta: un nemico è "quello graffiato" se è entro tanto dal centro del graffio.
const CLAW_SPOT: float = 0.5
## Occhi sulle strisce: a che distanza dal tasso la prova mette i nemici,
## davanti e dietro di lui.
const EYE_PLACE_DISTANCE: float = 2.5

static var _quit_at_end: bool = false
static var _pose: int = 0

## Il tasso.
@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var tamer: Tamer
@export var evolution: EvolutionSystem
@export var effects: AttackEffects
## Gli elementi dei segni messi dalla prova.
@export var corruption: TypeData
@export var water: TypeData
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

# Quello che si registra mentre si prova.
var _launches: Dictionary = {}  # slot -> [tempo, origine, a, b, frame]
var _area_hits: Array = []  # dal combattimento: [tempo, forma, a, misura, colpo, frame, b]
var _base_areas: Array = []  # dalla squadra: [tempo, forma, a, misura, colpo, frame, b, dov'era il tasso]
var _kills: Array = []  # [tempo, frame, autore, tecnica, causa, punto, corrotto]
var _terrified: Array = []  # [tempo, frame, quanti, autore]
var _reported: Array = []  # [frame, punto, danno] dall'orda
# Raggio dal sottosuolo: [tempo, frame, punto, bersagli, autore, i bersagli
# che la prova si aspetta (i più vicini, calcolati da lei in quel momento)].
var _spreads: Array = []
# La fame: la prova la tiene a questo valore a ogni frame (meno di zero = libera).
var _hunger_hold: float = 0.0
var _empowered: Array = []  # [frame, slot, danno x]
var _sated: Array = []  # frame delle volte che Ravage ha saziato la fame al massimo


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_data = squad_members[TASSO]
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
	squad.base_area_attack_fired.connect(func(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
		_base_areas.append([_time, shape, a, size, attack, Engine.get_process_frames(), b, _tasso_world()])
		if _pose == 3 and shape == TechniqueData.Shape.CONE:
			print("posa: morso al frame %d" % Engine.get_process_frames()))
	squad.technique_empowered.connect(func(slot: int, damage_multiplier: float) -> void:
		_empowered.append([Engine.get_process_frames(), slot, damage_multiplier]))
	squad.hunger_sated_at_max.connect(func(monster: int) -> void:
		if monster == TASSO:
			_sated.append(Engine.get_process_frames()))
	combat.area_damage_requested.connect(func(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
		_area_hits.append([_time, shape, a, size, attack, Engine.get_process_frames(), b]))
	combat.kill_corruption_spread.connect(_on_corruption_spread)
	horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	horde.enemies_hit.connect(_on_enemies_hit)
	horde.enemies_defeated_by.connect(_on_defeated)
	horde.enemies_terrified.connect(func(count: int, source: int) -> void:
		_terrified.append([_time, Engine.get_process_frames(), count, source]))
	evolution.evolution_offered.connect(func(_monster: int, _monster_data: MonsterData, _from: int, _to: int, _how: String) -> void:
		_offered = true)
	tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	# Il domatore non deve morire durante le prove.
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	# Le mosse d'inizio: quelle dei dati, con dentro quelle che servono.
	_start = _start_moves_for(_data, [GRAVE_BURST] as Array[TechniqueData])
	squad.set_start_moves(TASSO, _start)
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
			horde.spawn(spawn_amount, PLAIN_KIND)
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)
	if _hunger_hold >= 0.0 and squad._hunger.size() > TASSO:
		squad._set_hunger(TASSO, _hunger_hold)
	var shown: String = _names[TASSO] if _names.size() > TASSO else ""
	_label.text = "Tasso, stadi 2 e 3: %s\n%s\n%s\nNemici: %d" % [shown, _current, evolution.progress_text(TASSO), _enemy_count]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Tasso stadi 2-3: squadra %s." % _data.name_at(0))
	await _wait(3.0)
	var stage_2: StageData = _data.stages[1]
	var stage_3: StageData = _data.stages[2]
	_check("stadio 1", "zig-zag nel Campo (ZIGZAG)", squad._behavior(TASSO) == MonsterData.Behavior.ZIGZAG, "movimento %d" % squad._behavior(TASSO))
	var start: Array[TechniqueData] = _expected_moves(_data, _start, 0)
	_check("stadio 1", "parte con %s" % _names_of(start), _has_moves(TASSO, start) and start.has(GRAVE_BURST) and start.size() < squad.config.move_slots, "mosse: %s" % _moves_text(TASSO))
	_check("stadio 1", "la firma è Third Eye", squad.signatures_of(TASSO) == ([THIRD_EYE] as Array[TechniqueData]), "firme: %d" % squad.signatures_of(TASSO).size())
	var hud_1: String = "Evolve: Terrore 0/%d  ·  o Liv. %d" % [stage_2.evolution_count, stage_2.fallback_level]
	_check("stadio 1", "l'HUD dice \"%s\"" % hud_1, evolution.progress_text(TASSO) == hud_1, evolution.progress_text(TASSO))

	_current = "stadio 2"
	print("Stadio 2: %s" % stage_2.display_name)
	await _reach_stage_2_by_terror(stage_2)
	await _evolve(1, 0)
	var claws_slot: int = _slot_of_move(TASSO, RAVAGE)
	var full: Array[TechniqueData] = _expected_moves(_data, _start, 1)
	_check("stadio 2", "arriva la firma Ravage, in fondo: %s" % _names_of(full), _has_moves(TASSO, full) and _data.stage_signature_moves(1) == ([RAVAGE] as Array[TechniqueData]), "mosse: %s" % _moves_text(TASSO))
	_check("stadio 2", "si chiama %s" % stage_2.display_name, _names.size() > TASSO and _names[TASSO] == stage_2.display_name, "nome: %s" % (_names[TASSO] if _names.size() > TASSO else "?"))
	_check("stadio 2", "zig-zag nel Campo (ZIGZAG)", squad._behavior(TASSO) == MonsterData.Behavior.ZIGZAG, "movimento %d" % squad._behavior(TASSO))
	var hud_2: String = "Evolve: Corrotti sconfitti 0/%d  ·  o Liv. %d" % [stage_3.evolution_count, stage_3.fallback_level]
	_check("stadio 2", "l'HUD dice \"%s\"" % hud_2, evolution.progress_text(TASSO) == hud_2, evolution.progress_text(TASSO))
	if claws_slot == -1:
		_report()
		return
	squad.set_passive(TASSO, null)
	await _test_artigliata(claws_slot)
	await _test_ravage_sates(claws_slot)
	await _test_drool(stage_2.passives[1], false)
	await _test_drool(stage_2.passives[1], true)
	await _test_devour(stage_2.passives[0], false)
	await _test_devour(stage_2.passives[0], true)

	_current = "stadio 3"
	print("Stadio 3: %s" % stage_3.display_name)
	squad.set_passive(TASSO, null)
	evolution.on_monster_level_changed(TASSO, stage_3.fallback_level, 0.0, 1.0)
	await _evolve(2, 0)
	var ray_slot: int = _slot_of_move(TASSO, GRAVE_BURST)
	_check("stadio 3", "nessuna mossa nuova (Grave Burst c'è dall'inizio): %s" % _names_of(full), _has_moves(TASSO, full) and _data.stage_signature_moves(2).is_empty() and full == _expected_moves(_data, _start, 2), "mosse: %s" % _moves_text(TASSO))
	_check("stadio 3", "si chiama %s" % stage_3.display_name, _names.size() > TASSO and _names[TASSO] == stage_3.display_name, "nome: %s" % (_names[TASSO] if _names.size() > TASSO else "?"))
	_check("stadio 3", "zig-zag nel Campo (ZIGZAG)", squad._behavior(TASSO) == MonsterData.Behavior.ZIGZAG, "movimento %d" % squad._behavior(TASSO))
	_check("stadio 3", "l'HUD non dice più niente (stadio finale)", evolution.progress_text(TASSO) == "", evolution.progress_text(TASSO))
	if ray_slot == -1:
		_report()
		return
	squad.set_passive(TASSO, null)
	await _test_ray(ray_slot)
	await _test_bite(stage_3.passives[0], false)
	await _test_bite(stage_3.passives[0], true)
	await _test_stripe_eyes(stage_3.passives[1], false)
	await _test_stripe_eyes(stage_3.passives[1], true)
	_test_preview(claws_slot, ray_slot)
	_test_cards(claws_slot, ray_slot)
	# Alla fine con la seconda passiva dello stadio 3, per vederla nell'HUD.
	squad.set_passive(TASSO, stage_3.passives[1])
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Tasso stadi 2-3: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Tasso stadi 2-3: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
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
	_check("stadio %d" % (stage + 1), "passiva attiva %s" % passive.display_name, _passives.size() > TASSO and _passives[TASSO] == passive, "attiva: %s" % (_passives[TASSO].display_name if _passives.size() > TASSO and _passives[TASSO] != null else "nessuna"))


func _wait_offered(limit: float = 3.0) -> void:
	var waited: float = 0.0
	while not _offered and waited < limit:
		await _wait(0.05)
		waited += 0.05


# --- Stadio 2 con l'impresa --------------------------------------------------------

# L'occhio si apre, lanciato dalla coda verso il nemico più vicino, finché il
# tasso non ha terrorizzato i nemici che servono: l'evoluzione parte con
# l'impresa (il tasso è ancora al livello 1, la riserva è al 6).
func _reach_stage_2_by_terror(stage_2: StageData) -> void:
	var group: String = "stadio 2 con l'impresa"
	_current = group
	var eye: int = _slot_of_move(TASSO, THIRD_EYE)
	var technique: TechniqueData = _techniques[eye]
	var casts: int = 0
	var total: int = 0
	var first_text: String = ""
	var first_expected: String = ""
	var started: float = _time
	while not _offered and _time - started < TERROR_LIMIT:
		_ready_now(eye)
		await _wait_free([TASSO])
		await _wait_crowd_near_tasso(technique.attack_range * 0.8, 3)
		var origin: Vector2 = _tasso_world()
		var target: Vector2 = horde.nearest_enemy_position(origin, technique.attack_range * 0.8)
		if not target.is_finite():
			continue
		var before: int = _terrified.size()
		_launches.erase(eye)
		squad.on_technique_confirmed(eye, origin, origin + (target - origin).normalized() * technique.attack_range)
		var launch: Array = await _wait_launch(eye)
		await _wait(0.1)
		if launch.is_empty():
			continue
		casts += 1
		for t: Array in _terrified.slice(before):
			if t[3] == TASSO:
				total += t[2]
		if first_text == "" and total > 0 and total < stage_2.evolution_count:
			first_text = evolution.progress_text(TASSO)
			first_expected = "Evolve: Terrore %d/%d  ·  o Liv. %d" % [total, stage_2.evolution_count, stage_2.fallback_level]
	print("  stadio 2: %d nemici terrorizzati con %d occhiate in %.1f s" % [total, casts, _time - started])
	_check(group, "l'HUD conta i terrorizzati (\"%s\")" % first_expected, first_text != "" and first_text == first_expected, first_text)
	_check(group, "evolve dopo %d terrorizzati con l'occhio" % stage_2.evolution_count, _offered and total >= stage_2.evolution_count, "%d terrorizzati" % total)
	_check(group, "con l'impresa, non con la riserva: il tasso è ancora al livello 1", squad._level[TASSO] == 1, "livello %d" % squad._level[TASSO])


# --- Artigliata ---------------------------------------------------------------------

# Si mira una direzione: gli artigli squarciano una striscia davanti a lui
# (linea fino alla gittata, larga width), con danno e il corrotto (lo stato
# della Corruzione; dal passo M19 al posto del sanguinamento): il nemico
# colpito è corrotto per i secondi della mossa.
func _test_artigliata(slot: int) -> void:
	var group: String = "Artigliata"
	_current = group
	var technique: TechniqueData = _techniques[slot]
	_ready_now(slot)
	await _wait_free([TASSO])
	await _wait_crowd_near_tasso(technique.attack_range * 0.8, 3)
	_freeze()
	await _wait(0.05)
	var origin: Vector2 = _tasso_world()
	var target: Vector2 = horde.nearest_enemy_position(origin, technique.attack_range * 0.8)
	if not target.is_finite():
		_check(group, "c'è un nemico a tiro", false, "")
		return
	var direction: Vector2 = (target - origin).normalized()
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, origin, origin + direction * technique.attack_range)
	var launch: Array = await _wait_launch(slot)
	if launch.is_empty():
		_check(group, "parte", false, "")
		return
	var a: Vector2 = launch[2]
	var b: Vector2 = launch[3]
	_check(group, "si mira una direzione: la striscia va dal tasso fino alla gittata (%.2f)" % technique.attack_range, a.distance_to(launch[1]) < 0.01 and _near(a.distance_to(b), technique.attack_range), "lunga %.2f" % a.distance_to(b))
	var hits: Array = _area_hits.filter(func(h: Array) -> bool: return h[5] == launch[4] and (h[4] as AttackInfo).technique == technique)
	var hit_ok: bool = hits.size() == 1
	if hit_ok:
		var attack: AttackInfo = hits[0][4]
		hit_ok = hits[0][1] == TechniqueData.Shape.LINE and (hits[0][2] as Vector2).distance_to(a) < 0.01 and (hits[0][6] as Vector2).distance_to(b) < 0.01 and _near(hits[0][3], technique.width) and _near(attack.damage, technique.damage) and _near(attack.corrupt_seconds, technique.corrupt_seconds) and technique.corrupt_seconds > 0.0 and attack.burn_seconds == 0.0 and attack.armor_break_seconds == 0.0 and attack.source == TASSO and attack.attack_type == corruption and attack.leaves_mark
	_check(group, "nel frame del lancio colpisce la striscia (larga %.2f, danno %.1f, corrotto per %.0f s, Corruzione)" % [technique.width, technique.damage, technique.corrupt_seconds], hit_ok, "%d colpi" % hits.size())
	_check(group, "si vede con il foglio ravage (tre solchi d'artiglio)", technique.vfx_sheet != null and technique.vfx_sheet.resource_path.ends_with("ravage.tres"), str(technique.vfx_sheet))
	await _wait(0.05)
	var corrupted_taken: float = horde.states_config.corrupted_damage_taken_bonus + 1.0 if horde.states_config != null else 1.0
	var on_target: Array = _reported.filter(func(r: Array) -> bool: return r[0] >= launch[4] and r[0] <= launch[4] + 2 and (r[1] as Vector2).distance_to(target) < SAME_POINT and (_near(r[2], technique.damage) or _near(r[2], technique.damage * corrupted_taken)))
	_check(group, "l'orda toglie il danno al nemico mirato", not on_target.is_empty(), "")
	var i: int = _index_at(target)
	var left: float = horde._corrupt_left[i] if i != -1 else 0.0
	_check(group, "il nemico mirato è corrotto (lo stato) per %.0f s e porta il segno della Corruzione" % technique.corrupt_seconds, i != -1 and _is_corrupted(i) and absf(left - technique.corrupt_seconds) <= CORRUPT_TOLERANCE and horde._mark[i] == horde._type_index.get(corruption, -1), "indice %d, restano %.2f s" % [i, left])


# --- Ravage sazia la fame ---------------------------------------------------------

# Dal passo M17: a fame piena Ravage fa (1 + hunger_sate_damage_bonus) volte
# il suo danno (il moltiplicatore lo manda la squadra al combattimento,
# technique_empowered), poi la fame torna a zero; saziarla dal massimo conta
# per l'obiettivo di Wither (hunger_sated_at_max), una volta.
func _test_ravage_sates(slot: int) -> void:
	var group: String = "Ravage sazia la fame"
	_current = group
	var technique: TechniqueData = _techniques[slot]
	_check(group, "Ravage sazia la fame (danno x%.1f a fame piena)" % (1.0 + technique.hunger_sate_damage_bonus), technique.sates_hunger and technique.hunger_sate_damage_bonus > 0.0, "")
	_ready_now(slot)
	await _wait_free([TASSO])
	await _wait_crowd_near_tasso(technique.attack_range * 0.8, 3)
	_freeze()
	await _wait(0.05)
	var origin: Vector2 = _tasso_world()
	var target: Vector2 = horde.nearest_enemy_position(origin, technique.attack_range * 0.8)
	if not target.is_finite():
		_check(group, "c'è un nemico a tiro", false, "")
		return
	_hunger_hold = -1.0
	squad._set_hunger(TASSO, _data.hunger_max)
	var sated_from: int = _sated.size()
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, origin, origin + (target - origin).normalized() * technique.attack_range)
	var launch: Array = await _wait_launch(slot)
	var after: float = squad.hunger_of(TASSO)
	_hunger_hold = 0.0
	if launch.is_empty():
		_check(group, "parte", false, "")
		return
	var expected: float = 1.0 + technique.hunger_sate_damage_bonus
	var used: Array = _empowered.filter(func(u: Array) -> bool: return u[0] == launch[4] and u[1] == slot)
	_check(group, "a fame piena il danno di Ravage è x%.1f" % expected, used.size() == 1 and _near(used[0][2], expected), "%s" % str(used))
	var hits: Array = _area_hits.filter(func(h: Array) -> bool: return h[5] == launch[4] and (h[4] as AttackInfo).technique == technique)
	_check(group, "il colpo fa %.1f (%.1f x%.1f)" % [technique.damage * expected, technique.damage, expected], hits.size() == 1 and _near((hits[0][4] as AttackInfo).damage, technique.damage * expected), "%d colpi" % hits.size())
	_check(group, "poi la fame torna a zero", after < 0.1, "fame %.2f" % after)
	_check(group, "saziata dal massimo: conta una volta per Wither", _sated.size() - sated_from == 1 and _sated[sated_from] == launch[4], "%d volte" % (_sated.size() - sated_from))


# --- Bava corrotta --------------------------------------------------------------------

# Dal passo M17, al posto di Sangue cattivo: quando è molto affamato (dalla
# soglia della caccia in su) i suoi graffi lasciano il corrotto per
# multiplier volte i secondi del corrotto della Corruzione. Con poca fame no;
# senza la passiva mai.
func _test_drool(p: PassiveData, with: bool) -> void:
	var group: String = p.display_name + (" (con la passiva)" if with else " (senza)")
	_current = group
	_check(group, "la passiva: molto affamato, i graffi corrompono per x%.1f" % p.multiplier, p.effect == PassiveData.Effect.CORRUPT_DROOL and p.multiplier > 1.0, "x%.2f" % p.multiplier)
	squad.set_passive(TASSO, p if with else null)
	var lasts: float = corruption.state_seconds * p.multiplier
	# Con poca fame (sotto la soglia): i graffi non corrompono.
	_hold_hunger(_data.hunger_max * _data.hunger_hunt_share * 0.5)
	_claws_on()
	await _wait_crowd_near_tasso(_data.base_attack_range, 3)
	_freeze()
	var from: int = _base_areas.size()
	await _wait(1.5)
	var calm: Array = _claws_since(from)
	_check(group, "con poca fame i graffi non lasciano il corrotto", calm.size() >= 2 and calm.all(func(h: Array) -> bool: return (h[4] as AttackInfo).corrupt_seconds == 0.0), "%d graffi" % calm.size())
	# Molto affamato: fame alla soglia della caccia, tenuta lì.
	_hold_hunger(_data.hunger_max * _data.hunger_hunt_share)
	await _wait_crowd_near_tasso(_data.base_attack_range, 3)
	_freeze()
	from = _base_areas.size()
	await _wait(1.5)
	var hungry: Array = _claws_since(from)
	var expected: float = lasts if with else 0.0
	var right: int = hungry.filter(func(h: Array) -> bool: return absf((h[4] as AttackInfo).corrupt_seconds - expected) < 0.001).size()
	_check(group, ("molto affamato i graffi lasciano il corrotto per %.1f s" % lasts) if with else "molto affamato, senza la passiva, i graffi non corrompono", hungry.size() >= 2 and right == hungry.size(), "%d graffi, %d giusti" % [hungry.size(), right])
	if with and not hungry.is_empty():
		var last: Array = hungry.back()
		var k: int = _index_near(last[2], CLAW_SPOT)
		var left: float = horde._corrupt_left[k] if k != -1 else 0.0
		_check(group, "il nemico graffiato è corrotto (restano %.1f s o poco meno)" % lasts, k != -1 and _is_corrupted(k) and left <= lasts + 0.01 and left >= lasts - 1.0, "indice %d, restano %.2f s" % [k, left])
	_hunger_hold = 0.0
	squad.set_passive(TASSO, null)


# La fame va subito a value (anche per i graffi di questo frame) e la prova
# la tiene lì.
func _hold_hunger(value: float) -> void:
	_hunger_hold = value
	squad._set_hunger(TASSO, value)


# I graffi del tasso registrati dopo i primi from (cerchi, senza terrore).
func _claws_since(from: int) -> Array:
	return _base_areas.slice(from).filter(func(h: Array) -> bool: return (h[4] as AttackInfo).source == TASSO and h[1] == TechniqueData.Shape.CIRCLE and (h[4] as AttackInfo).terror_seconds == 0.0)


# --- Divorare --------------------------------------------------------------------------

# Nemici uccisi dal tasso (un colpo suo della prova): i non corrotti non danno
# niente, i corrotti uccisi da altri neanche; ogni corrotto ucciso dal tasso
# gli dà +bonus di Velocità d'attacco per seconds secondi (graffi più veloci),
# che si somma fino a count volte. Tutti i corrotti sconfitti dal tasso
# contano per l'impresa dello stadio 3 (HUD).
func _test_devour(p: PassiveData, with: bool) -> void:
	var group: String = p.display_name + (" (con la passiva)" if with else " (senza)")
	_current = group
	squad.set_passive(TASSO, p if with else null)
	_claws_off()
	await _wait(0.6)
	_freeze()
	var bonus: float = 1.0 + p.bonus
	var base_speed: float = squad._stat_multiplier(TASSO, MonsterData.Stat.ATTACK_SPEED)
	var base_gap: float = squad._hit_gap(TASSO, _data)
	var progress_before: int = evolution._progress[TASSO]
	var kills_before: int = _kills.size()
	# Non corrotti, uccisi dal tasso: niente.
	var plain: Array = _pick_enemies(2)
	for point: Vector2 in plain:
		_kill_one(point, TASSO)
	await _wait(0.1)
	var plain_ok: bool = plain.size() == 2 and _kills_by(kills_before, TASSO, 0) == 2
	_check(group, "uccidere 2 nemici non corrotti non accelera i graffi", plain_ok and _near(squad._stat_multiplier(TASSO, MonsterData.Stat.ATTACK_SPEED), base_speed), "x%.3f" % (squad._stat_multiplier(TASSO, MonsterData.Stat.ATTACK_SPEED) / base_speed))
	# Corrotti uccisi da altri: niente.
	var others: Array = _pick_enemies(2)
	for point: Vector2 in others:
		_corrupt_one(point)
	await _wait(0.05)
	for point: Vector2 in others:
		_kill_one(point, AttackInfo.SOURCE_NONE)
	await _wait(0.1)
	_check(group, "i corrotti uccisi da altri non contano", others.size() == 2 and _near(squad._stat_multiplier(TASSO, MonsterData.Stat.ATTACK_SPEED), base_speed), "x%.3f" % (squad._stat_multiplier(TASSO, MonsterData.Stat.ATTACK_SPEED) / base_speed))
	# Corrotti uccisi dal tasso, uno alla volta.
	var wanted: int = p.count + 2
	var victims: Array = _pick_enemies(wanted)
	for point: Vector2 in victims:
		_corrupt_one(point)
	await _wait(0.05)
	var first_ok: bool = false
	var multipliers: PackedFloat32Array = PackedFloat32Array()
	for n: int in victims.size():
		_kill_one(victims[n], TASSO)
		await _wait(0.05)
		multipliers.append(squad._stat_multiplier(TASSO, MonsterData.Stat.ATTACK_SPEED) / base_speed)
		if n == 0:
			first_ok = _near(multipliers[0], bonus if with else 1.0)
	var corrupted_kills: int = _kills_by(kills_before, TASSO, 1)
	var expected_last: float = pow(bonus, mini(victims.size(), p.count)) if with else 1.0
	var stacks: int = squad._boosts.filter(func(boost: Array) -> bool: return boost[0] == TASSO and boost[1] == -1 and boost[2] == MonsterData.Stat.ATTACK_SPEED).size()
	if with:
		_check(group, "un corrotto ucciso dal tasso: Velocità d'attacco x%.2f" % bonus, victims.size() == wanted and first_ok, "x%.3f" % (multipliers[0] if not multipliers.is_empty() else 0.0))
		var growing: bool = true
		for n: int in multipliers.size():
			growing = growing and _near(multipliers[n], pow(bonus, mini(n + 1, p.count)))
		_check(group, "si somma a ogni corrotto ucciso, fino a %d volte (x%.3f)" % [p.count, pow(bonus, p.count)], growing and stacks == p.count, "x%s, %d potenziamenti" % [str(multipliers), stacks])
		_check(group, "graffi più veloci: fra due graffi %.3f s invece di %.3f" % [base_gap / expected_last, base_gap], _near(squad._hit_gap(TASSO, _data), base_gap / expected_last), "%.4f s" % squad._hit_gap(TASSO, _data))
		await _wait(p.seconds + 0.3)
		_check(group, "dopo %.0f s torna normale" % p.seconds, _near(squad._stat_multiplier(TASSO, MonsterData.Stat.ATTACK_SPEED), base_speed), "x%.3f" % (squad._stat_multiplier(TASSO, MonsterData.Stat.ATTACK_SPEED) / base_speed))
	else:
		_check(group, "i corrotti uccisi dal tasso non accelerano i graffi", victims.size() == wanted and _near(multipliers[multipliers.size() - 1], 1.0) and stacks == 0, "x%.3f" % multipliers[multipliers.size() - 1])
	# L'impresa dello stadio 3: tutti i corrotti sconfitti dal tasso (con o senza passiva).
	var stage_3: StageData = _data.stages[2]
	var progress: int = evolution._progress[TASSO]
	var text: String = "Evolve: Corrotti sconfitti %d/%d  ·  o Liv. %d" % [progress, stage_3.evolution_count, stage_3.fallback_level]
	_check(group, "l'HUD conta i corrotti sconfitti dal tasso (+%d: \"%s\")" % [corrupted_kills, text], progress == progress_before + corrupted_kills and corrupted_kills == wanted and evolution.progress_text(TASSO) == text, evolution.progress_text(TASSO))
	squad.set_passive(TASSO, null)
	_claws_on()


# count nemici vivi non corrotti, lontani dal tasso e fra loro (dai dati
# dell'orda: solo la prova li legge).
func _pick_enemies(count: int) -> Array:
	var picked: Array = []
	var origin: Vector2 = _tasso_world()
	for k: int in horde._count:
		if picked.size() >= count:
			break
		if horde._hp[k] <= 0.0 or _is_corrupted(k) or horde._pos[k].distance_to(origin) < 4.0:
			continue
		var apart: bool = true
		for q: Vector2 in picked:
			apart = apart and q.distance_to(horde._pos[k]) > 1.2
		if apart:
			picked.append(horde._pos[k])
	return picked


# Quante uccisioni (dopo le prime from) sono di source, corrotte o no.
func _kills_by(from: int, source: int, corrupted: int) -> int:
	return _kills.slice(from).filter(func(k: Array) -> bool: return k[2] == source and k[6] == corrupted).size()


# --- Grave Burst -----------------------------------------------------------------

# Nel cerchio mirato solo nemici fragili, alcuni corrotti e altri no; attorno,
# fuori dal cerchio, nemici robusti. L'esplosione li uccide tutti: per ogni
# nemico ucciso, corrotto o no (dal passo M2, come nel catalogo: "se uccide,
# corrompe i nemici vicini"; prima solo per i corrotti), la corruzione passa
# ai nemici più vicini a lui (fino al numero dei dati, entro il raggio dei dati).
func _test_ray(slot: int) -> void:
	var group: String = "Grave Burst"
	_current = group
	var technique: TechniqueData = _techniques[slot]
	await _wait_free([TASSO])
	_claws_off()
	_spawning = false
	_kill_all()
	await _wait(0.3)
	horde.spawn(70, PLAIN_KIND)
	horde.spawn(70, FRAGILE_KIND)
	var center: Vector2 = Vector2(INF, INF)
	var waited: float = 0.0
	while waited < WAIT_LIMIT:
		center = _ray_spot(technique)
		if center.is_finite():
			break
		await _wait(0.1)
		waited += 0.1
	_check(group, "prima: c'è un posto a tiro con almeno 3 nemici fragili nel cerchio e un robusto fuori, vicino", center.is_finite(), "dopo %.1f s" % waited)
	if not center.is_finite():
		_spawning = true
		_claws_on()
		return
	_freeze()
	await _wait(0.05)
	# Nel cerchio restano solo i fragili: i robusti si tolgono.
	var reach: float = technique.radius + ENEMY_RADIUS + 0.2
	for k: int in horde._count:
		if horde._hp[k] > 0.0 and horde._type[k] == PLAIN_KIND and horde._pos[k].distance_to(center) <= reach:
			_kill_one(horde._pos[k], AttackInfo.SOURCE_NONE)
	# I fragili nel cerchio: uno sì e uno no prendono il segno della Corruzione.
	var inside: Array = []
	for k: int in horde._count:
		if horde._hp[k] > 0.0 and horde._type[k] == FRAGILE_KIND and horde._pos[k].distance_to(center) <= technique.radius - 0.3:
			inside.append(horde._pos[k])
	inside.sort_custom(func(x: Vector2, y: Vector2) -> bool: return x.distance_to(center) < y.distance_to(center))
	var tainted: Array = []
	for n: int in inside.size():
		if n % 2 == 0:
			_corrupt_one(inside[n])
			tainted.append(inside[n])
	await _wait(0.05)
	var corrupted_before: Dictionary = {}
	for k: int in horde._count:
		if horde._hp[k] > 0.0:
			corrupted_before[k] = _is_corrupted(k)
	var kills_before: int = _kills.size()
	var spreads_before: int = _spreads.size()
	var hits_before: int = _area_hits.size()
	_ready_now(slot)
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, center, center)
	var launch: Array = await _wait_launch(slot)
	if launch.is_empty():
		_check(group, "parte", false, "")
		_spawning = true
		_claws_on()
		return
	await _wait(0.3)
	var first: Array = _area_hits.filter(func(h: Array) -> bool: return h[5] == launch[4] and (h[4] as AttackInfo).technique == technique)
	var first_ok: bool = first.size() == 1 and (launch[2] as Vector2).distance_to(center) < 0.001
	if first_ok:
		var attack: AttackInfo = first[0][4]
		first_ok = first[0][1] == TechniqueData.Shape.CIRCLE and (first[0][2] as Vector2).distance_to(center) < 0.001 and _near(first[0][3], technique.radius) and _near(attack.damage, technique.damage) and attack.source == TASSO and attack.attack_type == corruption
	_check(group, "si mira un punto: nel frame del lancio la colonna colpisce il cerchio lì (raggio %.2f, danno %.1f, Corruzione)" % [technique.radius, technique.damage], first_ok, "%d colpi" % first.size())
	_check(group, "si vede con il foglio pillar (la colonna che sale)", technique.vfx_sheet != null and technique.vfx_sheet.resource_path.ends_with("pillar.tres"), str(technique.vfx_sheet))
	_check(group, "il tasso resta dov'è (sbuca solo la colonna: niente scatto)", not launch[5], "")
	var kills: Array = _kills.slice(kills_before).filter(func(k: Array) -> bool: return k[3] == technique)
	var corrupted_kills: Array = kills.filter(func(k: Array) -> bool: return k[6] == 1)
	_check(group, "la colonna uccide i fragili nel cerchio, corrotti e non", corrupted_kills.size() >= 1 and kills.size() > corrupted_kills.size() and kills.size() >= inside.size(), "%d uccisi, %d corrotti (nel cerchio %d, segnati %d)" % [kills.size(), corrupted_kills.size(), inside.size(), tainted.size()])
	var spreads: Array = _spreads.slice(spreads_before)
	var hit_kills: Array = kills.filter(func(k: Array) -> bool: return k[4] != Horde.KILL_REACTION)
	var matched: bool = spreads.size() == hit_kills.size() and hit_kills.size() > corrupted_kills.size()
	for k: Array in hit_kills:
		var found: bool = false
		for s: Array in spreads:
			found = found or (s[1] == k[1] and (s[2] as Vector2).distance_to(k[5]) < 0.001 and s[4] == TASSO)
		matched = matched and found
	_check(group, "per ogni nemico ucciso, corrotto o no, nello stesso frame e dove è morto, la corruzione passa ai vicini", matched, "%d uccisi (%d corrotti), %d passaggi" % [hit_kills.size(), corrupted_kills.size(), spreads.size()])
	var nearest_ok: bool = spreads.any(func(sp: Array) -> bool: return (sp[3] as PackedVector2Array).size() >= 1)
	var outside: int = 0
	var newly: int = 0
	var all_targets: PackedVector2Array = PackedVector2Array()
	var first_bad: String = ""
	for s: Array in spreads:
		var targets: PackedVector2Array = s[3]
		var expected: PackedVector2Array = s[5]
		var right: bool = targets.size() <= technique.kill_corrupt_count and _are_nearest(s[2], targets, s[6], technique.kill_corrupt_count)
		if not right and first_bad == "":
			var chosen: PackedStringArray = PackedStringArray()
			for t: Vector2 in targets:
				chosen.append("%.4f" % t.distance_to(s[2]))
			var all_near: PackedStringArray = PackedStringArray()
			for d: float in s[6]:
				all_near.append("%.4f" % d)
			first_bad = "; scelti a %s, vicini a %s" % [", ".join(chosen), ", ".join(all_near)]
		nearest_ok = nearest_ok and right
		for t: Vector2 in targets:
			all_targets.append(t)
			nearest_ok = nearest_ok and t.distance_to(s[2]) <= technique.kill_corrupt_radius + 0.001
			if t.distance_to(center) > technique.radius + ENEMY_RADIUS:
				outside += 1
	_check(group, "la corruzione passa ai %d nemici più vicini a chi muore, entro %.2f" % [technique.kill_corrupt_count, technique.kill_corrupt_radius], nearest_ok, "%d bersagli%s" % [all_targets.size(), first_bad])
	var taints: Array = _area_hits.slice(hits_before).filter(func(h: Array) -> bool:
		var attack: AttackInfo = h[4]
		return attack.source == TASSO and attack.technique == null and attack.damage == 0.0 and attack.leaves_mark and not attack.can_react and attack.single_target and attack.attack_type == corruption and attack.corrupt_seconds > 0.0)
	var taint_ok: bool = taints.size() == all_targets.size()
	for t: Vector2 in all_targets:
		taint_ok = taint_ok and taints.any(func(h: Array) -> bool: return (h[2] as Vector2).distance_to(t) < 0.001)
	_check(group, "su ognuno un colpo del tasso senza danno, che lascia segno e stato della Corruzione e non fa reagire", taint_ok, "%d colpi per %d bersagli" % [taints.size(), all_targets.size()])
	var now_ok: bool = not all_targets.is_empty()
	for t: Vector2 in all_targets:
		var k: int = _index_at(t)
		now_ok = now_ok and k != -1 and _is_corrupted(k)
		if k != -1 and not corrupted_before.get(k, true):
			newly += 1
	_check(group, "i vicini ora sono corrotti, anche fuori dal cerchio (%d fuori, %d che prima non lo erano)" % [outside, newly], now_ok and outside >= 1 and newly >= 1, "")
	_spawning = true
	_claws_on()


# I bersagli di un passaggio di corruzione sono i nemici più vicini a chi è
# morto (point), al massimo count. Si confrontano le distanze, non i nemici:
# a pari distanza (entro NEAR_TIE) uno vale l'altro, e chi cerca uno dopo
# l'altro salta chi è alla stessa distanza dell'ultimo trovato (come fa il
# combattimento con la funzione di domanda dell'orda). distances: le distanze
# di tutti i nemici vivi entro il raggio in quel momento, in ordine.
func _are_nearest(point: Vector2, targets: PackedVector2Array, distances: PackedFloat32Array, count: int) -> bool:
	var chosen: Array[float] = []
	for t: Vector2 in targets:
		chosen.append(t.distance_to(point))
	chosen.sort()
	var last: float = chosen.back() if not chosen.is_empty() else -1.0
	for d: float in distances:
		if d > last + NEAR_TIE:
			# Più lontano dell'ultimo scelto: va bene solo se i posti erano finiti.
			return chosen.size() == count
		var matched: bool = false
		for c: float in chosen:
			matched = matched or absf(d - c) <= NEAR_TIE
		if not matched:
			return false
	return true


# Un posto per la colonna: un nemico fragile a tiro del tasso, con almeno 3
# fragili dentro il cerchio attorno a lui e un robusto fuori dal cerchio ma
# entro il raggio della corruzione. Infinito se non c'è.
func _ray_spot(technique: TechniqueData) -> Vector2:
	var origin: Vector2 = _tasso_world()
	var fragile: PackedVector2Array = PackedVector2Array()
	var plain: PackedVector2Array = PackedVector2Array()
	for k: int in horde._count:
		if horde._hp[k] <= 0.0:
			continue
		if horde._type[k] == FRAGILE_KIND:
			fragile.append(horde._pos[k])
		else:
			plain.append(horde._pos[k])
	for f: Vector2 in fragile:
		if f.distance_to(origin) > technique.attack_range * 0.8:
			continue
		var inside: int = 0
		for g: Vector2 in fragile:
			if g.distance_to(f) <= technique.radius - 0.3:
				inside += 1
		if inside < 3:
			continue
		for q: Vector2 in plain:
			var d: float = q.distance_to(f)
			if d > technique.radius + ENEMY_RADIUS + 0.6 and d < technique.kill_corrupt_radius - 0.4:
				return f
	return Vector2(INF, INF)


# --- Morso mostruoso ---------------------------------------------------------------

# I graffi del tasso su nemici fermi: con la passiva, dopo ogni every graffi
# il colpo dopo è un morso (cono davanti a lui verso il nemico, lungo radius
# con l'Area, aperto angle_degrees, damage_fraction volte il danno di un
# graffio, foglio bite). Senza, solo graffi.
func _test_bite(p: PassiveData, with: bool) -> void:
	var group: String = p.display_name + (" (con la passiva)" if with else " (senza)")
	_current = group
	squad.set_passive(TASSO, null)
	_claws_on()
	await _wait_crowd_near_tasso(_data.base_attack_range, 4)
	_freeze()
	var from: int = _base_areas.size()
	squad.set_passive(TASSO, p if with else null)
	var waited: float = 0.0
	while waited < 15.0 and (_bites_since(from).size() < 2 if with else waited < 4.0):
		await _wait(0.1)
		waited += 0.1
	var mine: Array = _base_areas.slice(from).filter(func(h: Array) -> bool: return (h[4] as AttackInfo).source == TASSO and (h[4] as AttackInfo).terror_seconds == 0.0)
	var claws: Array = mine.filter(func(h: Array) -> bool: return h[1] == TechniqueData.Shape.CIRCLE)
	var bites: Array = mine.filter(func(h: Array) -> bool: return h[1] == TechniqueData.Shape.CONE)
	if not with:
		_check(group, "solo graffi, nessun morso", claws.size() >= 4 and bites.is_empty(), "%d graffi, %d morsi" % [claws.size(), bites.size()])
		return
	# L'ordine: every graffi, un morso, every graffi, un morso...
	var pattern_ok: bool = bites.size() >= 2
	var run: int = 0
	for h: Array in mine:
		if h[1] == TechniqueData.Shape.CONE:
			pattern_ok = pattern_ok and run == p.every
			run = 0
		else:
			run += 1
	_check(group, "dopo ogni %d graffi il colpo dopo è un morso" % p.every, pattern_ok, "%d graffi, %d morsi" % [claws.size(), bites.size()])
	var area: float = squad._stat_multiplier(TASSO, MonsterData.Stat.AREA)
	var shape_ok: bool = not bites.is_empty() and not claws.is_empty()
	var claw_damage: float = (claws[0][4] as AttackInfo).damage if not claws.is_empty() else 0.0
	for h: Array in bites:
		var attack: AttackInfo = h[4]
		var a: Vector2 = h[2]
		var b: Vector2 = h[6]
		shape_ok = shape_ok and a.distance_to(h[7]) < 0.01 and _near(a.distance_to(b), p.radius * area) and _near(h[3], p.angle_degrees) and _near(attack.damage, claw_damage * p.damage_fraction) and attack.vfx_sheet == p.vfx_sheet and attack.attack_type == corruption
	_check(group, "il morso è un cono davanti al tasso (lungo %.2f, aperto %.0f°), %.0f volte il danno di un graffio (%.1f), foglio bite" % [p.radius * area, p.angle_degrees, p.damage_fraction, claw_damage * p.damage_fraction], shape_ok, "")
	var toward_ok: bool = true
	for h: Array in bites:
		# Verso un nemico: c'è un nemico dentro il cono, vicino alla sua linea.
		var a: Vector2 = h[2]
		var b: Vector2 = h[6]
		var middle: Vector2 = a.lerp(b, 0.5)
		toward_ok = toward_ok and horde.nearest_enemy_position(middle, a.distance_to(b) * 0.5 + _data.base_attack_range).is_finite()
	_check(group, "il morso va verso i nemici", toward_ok, "")
	var bitten: bool = false
	for h: Array in bites:
		bitten = bitten or _reported.any(func(r: Array) -> bool: return r[0] >= h[5] and r[0] <= h[5] + 2 and r[2] >= claw_damage * p.damage_fraction * (1.0 - NUMBER_TOLERANCE))
	_check(group, "l'orda toglie il danno del morso", bitten, "")
	squad.set_passive(TASSO, null)


func _bites_since(from: int) -> Array:
	return _base_areas.slice(from).filter(func(h: Array) -> bool: return h[1] == TechniqueData.Shape.CONE and (h[4] as AttackInfo).source == TASSO)


# --- Occhi sulle strisce -----------------------------------------------------------

# Dal passo M17, al posto di Ruggito: con la passiva Third Eye si apre tutto
# attorno al tasso (un cerchio grande quanto la gittata del cono) e terrorizza
# anche chi gli sta dietro; senza, resta il cono davanti. Dopo il lancio la
# mossa torna un cono. La prova mette lei due nemici davanti e due dietro di
# lui, inchiodati, e mira verso quelli davanti.
func _test_stripe_eyes(p: PassiveData, with: bool) -> void:
	var group: String = p.display_name + (" (con la passiva)" if with else " (senza)")
	_current = group
	_check(group, "la passiva apre Third Eye tutto attorno", p.effect == PassiveData.Effect.STRIPE_EYES, "effetto %d" % p.effect)
	squad.set_passive(TASSO, p if with else null)
	var eye: int = _slot_of_move(TASSO, THIRD_EYE)
	var technique: TechniqueData = _techniques[eye]
	var angle: float = technique.angle_degrees
	_ready_now(eye)
	await _wait_free([TASSO])
	_claws_off()
	# Due nemici davanti e due dietro di lui, inchiodati; poi si mira verso
	# quelli davanti (il tasso parte al prossimo giro della squadra: si sposta
	# di pochissimo).
	var origin: Vector2 = _tasso_world()
	var direction: Vector2 = (_tamer_pos - origin).normalized() if _tamer_pos.distance_to(origin) > 0.1 else Vector2.RIGHT
	var side: Vector2 = Vector2(-direction.y, direction.x) * 0.6
	var front: PackedVector2Array = PackedVector2Array([origin + direction * EYE_PLACE_DISTANCE + side, origin + direction * EYE_PLACE_DISTANCE - side])
	var back: PackedVector2Array = PackedVector2Array([origin - direction * EYE_PLACE_DISTANCE + side, origin - direction * EYE_PLACE_DISTANCE - side])
	_place(front)
	_place(back)
	var terrified_from: int = _terrified.size()
	_launches.erase(eye)
	squad.on_technique_confirmed(eye, origin, origin + direction * technique.attack_range)
	var launch: Array = await _wait_launch(eye)
	await _wait(0.05)
	if launch.is_empty():
		_check(group, "parte", false, "")
		_claws_on()
		squad.set_passive(TASSO, null)
		return
	var hits: Array = _area_hits.filter(func(h: Array) -> bool: return h[5] == launch[4] and (h[4] as AttackInfo).technique == technique)
	var shape_ok: bool = hits.size() == 1
	if shape_ok and with:
		shape_ok = hits[0][1] == TechniqueData.Shape.CIRCLE and (hits[0][2] as Vector2).distance_to(launch[1]) < 0.01 and _near(hits[0][3], technique.attack_range)
	elif shape_ok:
		shape_ok = hits[0][1] == TechniqueData.Shape.CONE and _near(hits[0][3], angle)
	_check(group, ("un cerchio attorno al tasso, grande quanto la gittata (%.2f)" % technique.attack_range) if with else ("un cono davanti (%.0f°)" % angle), shape_ok, "%d colpi" % hits.size())
	_check(group, "dopo il lancio la mossa è di nuovo un cono (%.0f°)" % angle, technique.shape == TechniqueData.Shape.CONE and _near(technique.angle_degrees, angle), "forma %d" % technique.shape)
	var front_scared: int = 0
	for point: Vector2 in front:
		var k: int = _index_near(point, SAME_POINT)
		if k != -1 and horde.status_of(k) & Horde.STATUS_TERROR != 0:
			front_scared += 1
	var back_scared: int = 0
	for point: Vector2 in back:
		var k: int = _index_near(point, SAME_POINT)
		if k != -1 and horde.status_of(k) & Horde.STATUS_TERROR != 0:
			back_scared += 1
	_check(group, "terrorizza i due davanti" + (" e i due dietro" if with else ", non i due dietro"), front_scared == 2 and back_scared == (2 if with else 0), "davanti %d, dietro %d" % [front_scared, back_scared])
	var counted: int = 0
	for t: Array in _terrified.slice(terrified_from):
		if t[3] == TASSO:
			counted += t[2]
	_check(group, "l'orda li conta per il tasso (almeno %d)" % (4 if with else 2), counted >= (4 if with else 2), "%d" % counted)
	# Via i nemici messi dalla prova.
	for point: Vector2 in front + back:
		_kill_one(point, AttackInfo.SOURCE_NONE)
	_claws_on()
	squad.set_passive(TASSO, null)


# Mette nemici di prova nei punti dati, inchiodati (non si muovono): risponde
# i loro indici nell'orda.
func _place(points: PackedVector2Array) -> PackedInt32Array:
	var ids: PackedInt32Array = PackedInt32Array()
	var first: int = horde._count
	horde.spawn(points.size(), PLAIN_KIND)
	for k: int in points.size():
		var i: int = first + k
		horde._pos[i] = points[k]
		horde._knock[i] = Vector2.ZERO
		horde._pin_left[i] = INF
		ids.append(i)
	return ids


# --- Anteprima e carte --------------------------------------------------------------

func _test_preview(claws: int, ray: int) -> void:
	var group: String = "anteprima della mira"
	var preview: AimPreview = AimPreview.new()
	var claws_text: String = preview._detail_of(_techniques[claws])
	var ray_text: String = preview._detail_of(_techniques[ray])
	preview.free()
	_check(group, "Artigliata: \"%s\"" % claws_text, claws_text.contains("corrompe"), "")
	_check(group, "Raggio dal sottosuolo: \"%s\"" % ray_text, ray_text.contains("corrompe %d vicini" % _techniques[ray].kill_corrupt_count), "")


func _test_cards(claws: int, ray: int) -> void:
	var group: String = "carte"
	var progression: ProgressionConfig = load("res://data/config/progression.tres") as ProgressionConfig
	var deep: CardData = CardData.technique_card(load("res://data/moves/signatures/ravage.tres") as TechniqueData, &"corrupt_seconds", 1.5, 0.0, "Artigli profondi")
	var wide: CardData = CardData.technique_card(load("res://data/moves/corruption/grave_burst.tres") as TechniqueData, &"radius", 1.25, 0.0, "Colonna larga")
	# Le carte di tecnica sono state tolte col passo M8 (arrivano i potenziamenti, M9):
	# queste due sono fatte dal codice e passano per la stessa strada.
	_check(group, "nessuna carta di tecnica fra le carte del level-up (%s e %s sono di prova)" % [deep.display_name, wide.display_name], progression.cards.all(func(c: CardData) -> bool: return c.kind != CardData.Kind.TECHNIQUE), "")
	_check(group, "%s è dell'Artigliata, %s del Raggio dal sottosuolo" % [deep.display_name, wide.display_name], deep.technique == _techniques[claws].source_file() and wide.technique == _techniques[ray].source_file(), "")
	var corrupt_before: float = _techniques[claws].corrupt_seconds
	var radius_before: float = _techniques[ray].radius
	squad.on_card_applied(deep)
	squad.on_card_applied(wide)
	_check(group, "%s: il corrotto dell'Artigliata %.2f → %.2f s" % [deep.display_name, corrupt_before, corrupt_before * deep.multiplier], _near(_techniques[claws].corrupt_seconds, corrupt_before * deep.multiplier), "%.2f" % _techniques[claws].corrupt_seconds)
	_check(group, "%s: raggio della colonna %.2f → %.2f" % [wide.display_name, radius_before, radius_before * wide.multiplier], _near(_techniques[ray].radius, radius_before * wide.multiplier), "%.2f" % _techniques[ray].radius)


# --- Pose da guardare ---------------------------------------------------------------

# Per guardare: Artigliata, Raggio dal sottosuolo (con dei corrotti nel
# cerchio, così la corruzione passa ai vicini), Morso mostruoso o Third Eye con Occhi sulle strisce,
# ripetuti. Il tasso evolve col sistema Evoluzione (riserve: livello 6, poi 12).
func _show_pose() -> void:
	evolution.on_monster_level_changed(TASSO, _data.stages[1].fallback_level, 0.0, 1.0)
	await _wait_offered()
	_offered = false
	evolution.on_passive_picked(0)
	await _wait(0.2)
	if _pose >= 2:
		evolution.on_monster_level_changed(TASSO, _data.stages[2].fallback_level, 0.0, 1.0)
		await _wait_offered()
		_offered = false
		evolution.on_passive_picked(1 if _pose == 4 else 0)
		await _wait(0.2)
	if _pose == 2:
		horde.spawn(80, FRAGILE_KIND)
	# Un po' di attesa: i nemici arrivano vicino al domatore (si vedono a schermo).
	await _wait(4.0)
	match _pose:
		1:
			_current = "posa: Artigliata"
		2:
			_current = "posa: Raggio dal sottosuolo"
			squad.set_passive(TASSO, null)
		3:
			_current = "posa: Morso mostruoso"
		_:
			_current = "posa: Occhi sulle strisce"
	while true:
		match _pose:
			1:
				var slot: int = _slot_of_move(TASSO, RAVAGE)
				_ready_now(slot)
				await _wait_free([TASSO])
				var origin: Vector2 = _tasso_world()
				var enemy: Vector2 = horde.nearest_enemy_position(origin, 20.0)
				var direction: Vector2 = (enemy - origin).normalized() if enemy.is_finite() and enemy.distance_to(origin) > 0.01 else Vector2.RIGHT
				squad.on_technique_confirmed(slot, origin, origin + direction * _techniques[slot].attack_range)
				print("posa: Artigliata al frame %d" % Engine.get_process_frames())
				await _wait(2.5)
			2:
				var slot: int = _slot_of_move(TASSO, GRAVE_BURST)
				_ready_now(slot)
				await _wait_free([TASSO])
				var origin: Vector2 = _tasso_world()
				var technique: TechniqueData = _techniques[slot]
				var enemy: Vector2 = horde.nearest_enemy_position(origin + (_tamer_pos - origin) * 0.5, 20.0)
				var center: Vector2 = origin + ((enemy if enemy.is_finite() else _tamer_pos) - origin).limit_length(technique.attack_range)
				# I nemici nel cerchio prendono il segno della Corruzione.
				var taint: AttackInfo = AttackInfo.new(0.0, corruption, false)
				taint.can_react = false
				horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, center, center, technique.radius, taint)
				horde.spawn(10, FRAGILE_KIND)
				squad.on_technique_confirmed(slot, center, center)
				print("posa: Raggio al frame %d" % Engine.get_process_frames())
				await _wait(3.0)
			4:
				var eye: int = _slot_of_move(TASSO, THIRD_EYE)
				_ready_now(eye)
				await _wait_free([TASSO])
				var origin: Vector2 = _tasso_world()
				var direction: Vector2 = (_tamer_pos - origin).normalized() if _tamer_pos.distance_to(origin) > 0.1 else Vector2.RIGHT
				squad.on_technique_confirmed(eye, origin, origin + direction * _techniques[eye].attack_range)
				print("posa: Third Eye al frame %d" % Engine.get_process_frames())
				await _wait(3.5)
			_:
				await _wait(1.0)


# --- Segnali registrati --------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_technique_launched(slot: int, _technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	# In fondo: se nel frame del lancio il mostro scatta (si sposta).
	var moving: bool = slot < _owner_slots.size() and squad._dashing[_owner_slots[slot]] == 1
	_launches[slot] = [_time, origin, a, b, Engine.get_process_frames(), moving]


# Raggio dal sottosuolo: la prova calcola da sé, in questo momento, i nemici
# vivi più vicini a chi è morto (entro il raggio), per confrontarli.
func _on_corruption_spread(point: Vector2, targets: PackedVector2Array, source: int) -> void:
	var technique: TechniqueData = _techniques[_slot_of_move(TASSO, GRAVE_BURST)] if _slot_of_move(TASSO, GRAVE_BURST) != -1 else null
	var near: Array = []
	if technique != null:
		for k: int in horde._count:
			if horde._hp[k] > 0.0 and horde._pos[k].distance_to(point) <= technique.kill_corrupt_radius:
				near.append(horde._pos[k])
		near.sort_custom(func(x: Vector2, y: Vector2) -> bool: return x.distance_to(point) < y.distance_to(point))
	var expected: PackedVector2Array = PackedVector2Array()
	for n: int in mini(near.size(), technique.kill_corrupt_count if technique != null else 0):
		expected.append(near[n])
	var distances: PackedFloat32Array = PackedFloat32Array()
	for q: Vector2 in near:
		distances.append(q.distance_to(point))
	_spreads.append([_time, Engine.get_process_frames(), point, targets, source, expected, distances])


func _on_enemies_hit(positions: PackedVector2Array, amounts: PackedFloat32Array, _colors: PackedColorArray, _weak: PackedByteArray) -> void:
	var frame: int = Engine.get_process_frames()
	for k: int in positions.size():
		_reported.append([frame, positions[k], amounts[k]])
	# Si tengono solo i numeri recenti.
	if _reported.size() > 20000:
		_reported = _reported.slice(10000)


func _on_defeated(sources: PackedInt32Array, techniques: Array[TechniqueData], _kinds: Array[EnemyData], corrupted: PackedByteArray, causes: PackedByteArray, positions: PackedVector2Array) -> void:
	var frame: int = Engine.get_process_frames()
	for k: int in sources.size():
		_kills.append([_time, frame, sources[k], techniques[k], causes[k], positions[k], corrupted[k]])


# --- Aiuti -----------------------------------------------------------------------

func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _tasso_world() -> Vector2:
	return squad._world_positions[TASSO] if squad._world_positions.size() > TASSO else Vector2.ZERO


# Il nemico vivo più vicino a point entro reach (-1 se non c'è; dai dati
# dell'orda: solo la prova).
func _index_near(point: Vector2, reach: float) -> int:
	var best: int = -1
	var best_distance: float = reach
	for k: int in horde._count:
		if horde._hp[k] > 0.0 and horde._pos[k].distance_to(point) < best_distance:
			best_distance = horde._pos[k].distance_to(point)
			best = k
	return best


# Il nemico vivo in point (-1 se non c'è; dai dati dell'orda: solo la prova).
func _index_at(point: Vector2) -> int:
	var best: int = -1
	var best_distance: float = SAME_POINT
	for k: int in horde._count:
		if horde._hp[k] > 0.0 and horde._pos[k].distance_to(point) < best_distance:
			best_distance = horde._pos[k].distance_to(point)
			best = k
	return best


# Se il nemico k è adesso corrotto (lo stato della Corruzione).
func _is_corrupted(k: int) -> bool:
	return horde.status_of(k) & Horde.STATUS_CORRUPTED != 0


func _all_corrupted(list: PackedInt32Array) -> bool:
	for k: int in list:
		if not _is_corrupted(k):
			return false
	return true


func _none_corrupted(list: PackedInt32Array) -> bool:
	for k: int in list:
		if _is_corrupted(k):
			return false
	return true


# Il segno dell'elemento element su tutti i nemici (un colpo senza danno né
# autore, che non fa reagire).
func _mark_all(element: TypeData) -> void:
	var mark: AttackInfo = AttackInfo.new(0.0, element, false)
	mark.can_react = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 1000.0, mark)


# Il corrotto (stato e segno) sul nemico in point (uno solo, senza danno né autore).
func _corrupt_one(point: Vector2) -> void:
	var mark: AttackInfo = AttackInfo.new(0.0, corruption, false)
	mark.can_react = false
	mark.single_target = true
	mark.corrupt_seconds = corruption.state_seconds
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, point, point, 0.05, mark)


# Uccide il nemico in point (uno solo), con un colpo di source che non lascia segni.
func _kill_one(point: Vector2, source: int) -> void:
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	kill.single_target = true
	kill.source = source
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, point, point, 0.05, kill)


# Niente graffi: il prossimo attacco base del tasso si sposta molto in là.
func _claws_off() -> void:
	squad._attack_timer[TASSO] = CLAWS_OFF
	squad._hits_left[TASSO] = 0


func _claws_on() -> void:
	squad._attack_timer[TASSO] = 0.0


# Ferma tutti i nemici: uno stordimento senza autore, senza danno né segno.
func _freeze(seconds: float = FREEZE_SECONDS) -> void:
	var hold: AttackInfo = AttackInfo.new(0.0, null, false)
	hold.leaves_mark = false
	hold.stun_seconds = seconds
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 1000.0, hold)


# Aspetta che entro radius dal tasso (dov'è a ogni momento: cammina) ci
# siano almeno count nemici.
func _wait_crowd_near_tasso(radius: float, count: int) -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT and _enemies_within(_tasso_world(), radius).size() < count:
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
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 1000.0, kill)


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
