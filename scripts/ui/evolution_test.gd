extends CanvasLayer
## Scena di prova del passo 25: l'evoluzione.
## Gioca da sola (tasti e clic veri dove conta) e scrive ogni controllo nel
## pannello Output. Due gruppi, uno dopo l'altro (la scena si ricarica da sola):
## 1. mostri di prova con una tecnica finta negli stadi 2 e 3
##    (data/monsters/test/evo_*.tres): furetto (stadio 2 al livello 2, poi
##    impresa "sconfiggere 3 nemici con la Prova dello stadio 2"), tasso
##    (impresa terrore, poi corrotti con riserva), talpa (livello, poi 3
##    frammenti raccolti dal domatore). Prova anche che in Focus e con una
##    tecnica in coda l'evoluzione aspetta, e che un tasto premuto appena si
##    apre la schermata non sceglie per sbaglio.
## 2. lemure di prova (batteria piena 2 volte, poi All-Out dopo il livello 3),
##    medusa di prova (nemici risucchiati dalla sua tecnica), e il furetto vero
##    che arriva di colpo al livello 12 mentre si aprono anche le carte del
##    level-up: tutto deve arrivare uno dopo l'altro, senza perdere niente.
## Per ogni evoluzione controlla: la schermata si apre a gioco fermo su
## "Continua" (con queste statistiche non ci sono strade), si conferma col tasto
## o col clic, la passiva resta quella che il mostro ha, cambiano nome, sprite,
## grandezza e movimento, la firma nuova dello stadio entra nei posti del
## mostro (dal passo M4: niente più tecnica fissa per stadio; i mostri di prova
## hanno la tecnica finta come firma), nella ruota, nell'HUD e nelle carte, e
## le statistiche fanno il salto atteso.
## Il risultato: "Evoluzione: tutto come previsto".
## Da riga di comando: -- --group=2 fa solo il secondo gruppo, -- --quit-at-end
## chiude alla fine, -- --pose=1 non prova niente e lascia aperta la schermata
## dell'evoluzione del furetto (per guardarla); -- --pose=2 lascia dei
## frammenti a terra davanti al domatore.

static var _group: int = 0
static var _args_read: bool = false
static var _single: bool = false
static var _quit_at_end: bool = false
static var _pose: int = -1
static var _results: PackedStringArray = PackedStringArray()

@export var squads: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var tamer: Tamer
@export var time_system: TimeSystem
@export var evolution: EvolutionSystem
@export var pickups: Pickups
@export var monster_levels: MonsterLevels
@export var progression: ProgressionSystem
@export var screen: EvolutionScreen
@export var hud: Hud
@export var wheel: TechniqueWheel
@export var playtest_log: PlaytestLog
@export var level_up_screen: LevelUpScreen
@export var stats_config: MonsterStatsConfig
@export var corruption: TypeData
## La tecnica finta dello stadio 2 dei mostri di prova.
@export var test_technique: TechniqueData

var _monsters: Array[MonsterData] = []
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _names: PackedStringArray = PackedStringArray()
var _sprites: Array[Texture2D] = []
var _stages: PackedInt32Array = PackedInt32Array()
var _passives: Array[PassiveData] = []
var _first: Array[PassiveData] = []  # la passiva di ogni mostro, che non deve cambiare mai
var _base_damages: PackedFloat32Array = PackedFloat32Array()
var _levels: PackedInt32Array = PackedInt32Array([1, 1, 1])
var _texts: Dictionary = {}
var _texts_seen: PackedStringArray = PackedStringArray()
var _items: PackedVector2Array = PackedVector2Array()
var _items_max: int = 0
var _queue: PackedInt32Array = PackedInt32Array()
var _sim_speed: float = 1.0
var _focus_active: bool = false
var _tamer_pos: Vector2 = Vector2.ZERO
# Le pause, nell'ordine in cui si aprono: "evo:<mostro>:<stadio>" e "carte".
var _pauses: PackedStringArray = PackedStringArray()
var _evolution_open: bool = false
var _cards_open: bool = false
var _overlaps: int = 0
var _offers: Array = []  # [mostro, da, a, come, coda vuota?, Focus chiuso?, danno base]
var _evolved: Array = []  # [mostro, stadio, vecchio nome, nuovo nome, come]
var _terrified_by: Dictionary = {}
var _battery_fills: PackedInt32Array = PackedInt32Array([0, 0, 0])
var _kills_by: Dictionary = {}  # "mostro:tecnica:corrotto" -> quanti
var _problems: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _label: Label


func _ready() -> void:
	if not _args_read:
		_args_read = true
		for arg: String in OS.get_cmdline_user_args():
			if arg.begins_with("--group="):
				_group = maxi(arg.trim_prefix("--group=").to_int() - 1, 0)
				_single = true
			elif arg == "--quit-at-end":
				_quit_at_end = true
			elif arg.begins_with("--pose="):
				_pose = arg.trim_prefix("--pose=").to_int()
	if _pose >= 0:
		_group = 0
	_group = _group % 2
	for k: int in 3:
		_monsters.append(squads[_group * 3 + k])
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.offset_right = -16.0
	_label.offset_top = 160.0
	_label.add_theme_font_size_override(&"font_size", 20)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	squad.techniques_ready.connect(_on_techniques)
	squad.techniques_changed.connect(_on_techniques)
	squad.monster_names_changed.connect(func(names: PackedStringArray) -> void: _names = names.duplicate())
	squad.monster_sprites_changed.connect(func(sprites: Array[Texture2D]) -> void: _sprites = sprites.duplicate())
	squad.monster_stages_changed.connect(func(stages: PackedInt32Array) -> void: _stages = stages.duplicate())
	squad.passives_changed.connect(func(passives: Array[PassiveData]) -> void: _passives = passives.duplicate())
	squad.base_damages_changed.connect(func(damages: PackedFloat32Array) -> void: _base_damages = damages.duplicate())
	squad.technique_queue_changed.connect(func(slots: PackedInt32Array) -> void: _queue = slots.duplicate())
	squad.battery_filled.connect(func(monster: int) -> void: _battery_fills[monster] += 1)
	monster_levels.level_changed.connect(func(monster: int, level: int, _xp: float, _needed: float) -> void:
		if monster < 3:
			_levels[monster] = level)
	evolution.progress_changed.connect(_on_progress)
	evolution.evolution_changed.connect(_on_evolution_changed)
	evolution.evolution_offered.connect(_on_offered)
	evolution.evolved.connect(func(monster: int, stage: int, old_name: String, new_name: String, how: String) -> void: _evolved.append([monster, stage, old_name, new_name, how]))
	progression.level_up_changed.connect(_on_level_up_changed)
	pickups.items_changed.connect(func(positions: PackedVector2Array, _owners: PackedInt32Array) -> void:
		_items = positions.duplicate()
		_items_max = maxi(_items_max, positions.size()))
	horde.enemies_terrified.connect(func(count: int, source: int) -> void: _terrified_by[source] = _terrified_by.get(source, 0) + count)
	horde.enemies_defeated_by.connect(_on_defeated)
	time_system.sim_speed_changed.connect(func(speed: float) -> void: _sim_speed = speed)
	time_system.focus_changed.connect(func(active: bool) -> void: _focus_active = active)
	tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	# La squadra entra in campo come dalla schermata di scelta: prima passive, poi mostri.
	# I mostri di prova non ne hanno: per loro una finta, una diversa per ognuno.
	for data: MonsterData in _monsters:
		var passive: PassiveData = data.passives[0] if not data.passives.is_empty() else PassiveData.new()
		if data.passives.is_empty():
			passive.display_name = "Prova di %s" % data.name_at(0)
		_first.append(passive)
	# I nemici sconfitti nelle prove non danno esperienza al giocatore: le
	# carte si aprono solo quando lo decide la prova (gruppo 2, tasto L).
	horde.enemies_defeated.disconnect(progression.on_enemies_defeated)
	squad.on_passives_chosen(_first)
	squad.on_squad_chosen(_monsters)
	playtest_log.on_squad_chosen(_monsters)
	print("--- Evoluzione, gruppo %d: %s ---" % [_group + 1, ", ".join(_monster_names())])
	_run.call_deferred()


func _process(_delta: float) -> void:
	# Due pause a schermo insieme (carte ed evoluzione): non deve mai succedere.
	if screen._screen.visible and level_up_screen._screen.visible:
		_overlaps += 1
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Prova dell'evoluzione, gruppo %d" % (_group + 1))
	for monster: int in 3:
		lines.append("%s: liv. %d, %s" % [_names[monster] if monster < _names.size() else "?", _levels[monster], _texts.get(monster, "")])
	lines.append("Oggetti a terra: %d   controlli: %d   problemi: %d" % [_items.size(), _checks, _problems.size()])
	_label.text = "\n".join(lines)


# --- Le prove ----------------------------------------------------------------

func _run() -> void:
	await _wait(1.0)
	horde.spawn(25, 0)
	await _wait(0.5)
	if _pose == 1:
		monster_levels.add_levels(0, 1)
		return
	if _pose == 2:
		monster_levels.add_levels(2, 1)
		await _until(func() -> bool: return _evolution_open, 3.0)
		await _wait(0.5)
		await _key(KEY_1)
		# Frammenti a terra attorno al domatore, per guardarli.
		var color: Color = _monsters[2].stages[2].item_color
		for k: int in 4:
			pickups.on_item_drop_requested(_tamer_pos + Vector2.from_angle(TAU * k / 4.0 + 0.4) * (3.0 + k), 2, color)
		return
	if _group == 0:
		await _group_one()
	else:
		await _group_two()
	_finish()


func _group_one() -> void:
	_expect(_texts.get(0, "") == "Evolve: Liv. 2", "furetto all'inizio: '%s'" % _texts.get(0, ""))
	_expect(_texts.get(1, "") == "Evolve: Terrore 0/4", "tasso all'inizio: '%s'" % _texts.get(1, ""))
	_expect(_texts.get(2, "") == "Evolve: Liv. 2", "talpa all'inizio: '%s'" % _texts.get(2, ""))
	_expect(progression._owner_of(_card_of(test_technique)) == -1, "le carte vedono una tecnica dello stadio 2 prima dell'evoluzione")

	# A. Livello, con il Focus aperto e una tecnica in coda: l'evoluzione aspetta.
	print("A. Livello (furetto al livello 2), in Focus con una tecnica in coda")
	await _key(KEY_SPACE)
	_expect(_focus_active, "il Focus non si è aperto")
	squad.on_technique_confirmed(_slots_of(2)[0], _tamer_pos + Vector2(3, 0), _tamer_pos + Vector2(3, 0))
	await _frames(2)
	_expect(_queue.size() == 1, "la tecnica della talpa non è in coda")
	monster_levels.add_levels(0, 1)
	await _wait(0.6)
	_expect(_offers.is_empty(), "l'evoluzione è partita in Focus")
	_expect(_texts.get(0, "") == "Evolve: pronto!", "furetto in attesa: '%s'" % _texts.get(0, ""))
	await _key(KEY_SPACE)
	await _until(func() -> bool: return not _offers.is_empty(), 3.0)
	_expect(not _offers.is_empty(), "l'evoluzione non è partita a Focus chiuso")
	if not _offers.is_empty():
		_expect(_offers[0][4] and _offers[0][5], "evoluzione partita con la coda piena o il Focus aperto")
	await _frames(2)
	_expect(_sim_speed == 0.0, "il gioco non è fermo durante l'evoluzione (sim_speed %.2f)" % _sim_speed)
	_expect(screen._screen.visible, "la schermata dell'evoluzione non si vede")
	_expect(screen._old_name.text == "Scintillo" and screen._new_name.text == "Mascardo", "nomi sulla schermata: %s → %s" % [screen._old_name.text, screen._new_name.text])
	_expect("Prova dello stadio 2" in screen._lines.text, "la schermata non dice la tecnica nuova: %s" % screen._lines.text)
	_expect(screen.shown_page() == "continua", "pagina '%s' invece di 'continua'" % screen.shown_page())
	# Un tasto premuto appena si apre non sceglie.
	await _key(KEY_1)
	_expect(_evolved.is_empty(), "un tasto premuto subito ha confermato l'evoluzione")
	await _wait(0.5)
	await _key(KEY_1)
	await _frames(3)
	_check_evolved(0, 1, "livello 2", MonsterData.Behavior.ORBIT)
	_expect(_sim_speed > 0.0, "il gioco è rimasto fermo dopo l'evoluzione")
	_expect(_texts.get(0, "") == "Evolve: Sconfitti con Prova dello stadio 2 0/3  ·  o Liv. 9", "furetto dopo lo stadio 2: '%s'" % _texts.get(0, ""))

	# B. Impresa del terrore: contano solo i nemici terrorizzati dal tasso.
	print("B. Impresa del terrore (tasso), solo i suoi")
	horde.spawn(15, 0)
	await _wait(0.4)
	_terrify(0)
	await _frames(3)
	_expect(_texts.get(1, "") == "Evolve: Terrore 0/4", "il terrore del furetto conta per il tasso: '%s'" % _texts.get(1, ""))
	_terrify(1)
	var scared: int = _terrified_by.get(1, 0)
	_expect(scared >= 4, "il tasso ha terrorizzato solo %d nemici" % scared)
	await _until(func() -> bool: return _offers.size() >= 2, 3.0)
	await _wait(0.5)
	# Confermata col clic sulla fascia "Continua".
	await _click_card(0)
	await _frames(3)
	_check_evolved(1, 1, "impresa: terrore 4", MonsterData.Behavior.ZIGZAG)

	# C. Impresa "sconfiggere nemici con una tecnica" (furetto, stadio 3).
	print("C. Impresa con la tecnica (furetto, Prova dello stadio 2)")
	var own: TechniqueData = _live_of(0, test_technique)
	var other: TechniqueData = _live_of(0, squads[0].signature_moves_at(0)[0])
	_expect(own != null and other != null, "tecniche del furetto non trovate")
	await _kill_all(0, other)  # il furetto, ma con un'altra tecnica
	await _kill_all(2, own, 0, 3)  # la stessa tecnica, ma colpo finale della talpa
	_expect(_texts.get(0, "").contains(" 0/3"), "contano colpi non validi: '%s'" % _texts.get(0, ""))
	var killed: int = await _kill_all(0, own)
	_expect(killed >= 3, "la tecnica del furetto ha sconfitto solo %d nemici" % killed)
	await _until(func() -> bool: return _offers.size() >= 3, 3.0)
	await _wait(0.5)
	await _key(KEY_1)
	await _frames(3)
	_check_evolved(0, 2, "impresa: sconfitti con Prova dello stadio 2 3", MonsterData.Behavior.GUARD)

	# D. Oggetti da raccogliere (talpa): prima lo stadio 2 col livello.
	print("D. Oggetti: frammenti di cristallo lasciati dai nemici di Terra (talpa)")
	monster_levels.add_levels(2, 1)
	await _until(func() -> bool: return _offers.size() >= 4, 3.0)
	await _wait(0.5)
	await _key(KEY_1)
	await _frames(3)
	_check_evolved(2, 1, "livello 2", MonsterData.Behavior.PATROL_EDGE)
	_expect(_texts.get(2, "") == "Evolve: Frammenti 0/3  ·  o Liv. 20", "talpa dopo lo stadio 2: '%s'" % _texts.get(2, ""))
	await _kill_all(0, null)
	_expect(_items.is_empty(), "sono caduti oggetti da nemici che non sono di Terra")
	await _drop_items(4)
	_expect(_items.size() == 4, "a terra %d frammenti invece di 4" % _items.size())
	await _collect_items(3)
	await _until(func() -> bool: return _offers.size() >= 5, 3.0)
	_expect(_texts_seen.has("Evolve: Frammenti 2/3  ·  o Liv. 20"), "l'HUD non ha mai detto 'Frammenti 2/3'")
	await _wait(0.5)
	await _key(KEY_1)
	await _frames(3)
	_check_evolved(2, 2, "frammenti di cristallo raccolti: 3", MonsterData.Behavior.PATROL_EDGE)
	_expect(_items.is_empty(), "restano %d frammenti a terra dopo l'evoluzione" % _items.size())
	_expect(_texts.get(2, "") == "", "talpa allo stadio finale: '%s'" % _texts.get(2, ""))
	await _drop_items(3)
	_expect(_items.is_empty(), "cadono frammenti che non servono più")

	# E. Riserva: il tasso non compie l'impresa dei corrotti ma arriva al livello 6.
	print("E. Riserva (tasso: corrotti sconfitti, o livello 6)")
	await _kill_corrupted(0, 4)
	_expect(_texts.get(1, "").contains(" 0/3"), "contano i corrotti sconfitti da un altro: '%s'" % _texts.get(1, ""))
	await _kill_corrupted(1, 1)
	var own_corrupted: int = _kills_by.get("1:c", 0)
	_expect(own_corrupted >= 1 and _texts.get(1, "").contains(" %d/3" % own_corrupted), "corrotti del tasso %d, HUD '%s'" % [own_corrupted, _texts.get(1, "")])
	monster_levels.add_levels(1, 6 - _levels[1])
	await _until(func() -> bool: return _offers.size() >= 6, 3.0)
	await _wait(0.5)
	await _key(KEY_1)
	await _frames(3)
	_check_evolved(1, 2, "riserva: livello 6", MonsterData.Behavior.ZIGZAG)
	_expect(_overlaps == 0, "due pause aperte insieme")


func _group_two() -> void:
	# G. Batteria piena (lemure): conta le volte in cui la sua si riempie.
	print("G. Impresa della batteria (lemure, 2 volte)")
	_expect(_texts.get(0, "") == "Evolve: Batteria piena 0/2  ·  o Liv. 30", "lemure all'inizio: '%s'" % _texts.get(0, ""))
	await _until(func() -> bool: return not _offers.is_empty(), 30.0)
	_expect(_battery_fills[0] >= 2, "evoluto dopo %d batterie piene" % _battery_fills[0])
	await _wait(0.5)
	await _key(KEY_1)
	await _frames(3)
	_check_evolved(0, 1, "impresa: batteria piena 2", MonsterData.Behavior.ORBIT)

	# H. All-Out dopo il livello 3 (lemure, stadio 3).
	print("H. Il primo All-Out dopo il livello 3 (lemure)")
	_expect(_texts.get(0, "") == "Evolve: All-Out dal Liv. 3", "lemure dopo lo stadio 2: '%s'" % _texts.get(0, ""))
	await _all_out()
	await _wait(0.6)
	_expect(_offers.size() == 1, "evoluto con un All-Out prima del livello 3")
	monster_levels.add_levels(0, maxi(3 - _levels[0], 0))
	await _wait(0.6)
	_expect(_offers.size() == 1, "evoluto al livello 3 senza All-Out")
	_expect(_texts.get(0, "") == "Evolve: lancia un All-Out!", "lemure al livello 3: '%s'" % _texts.get(0, ""))
	await _all_out()
	await _until(func() -> bool: return _offers.size() >= 2, 3.0)
	await _wait(0.5)
	await _key(KEY_1)
	await _frames(3)
	_check_evolved(0, 2, "All-Out al livello 3", MonsterData.Behavior.ORBIT)

	# I. Nemici risucchiati da una tecnica (medusa, il conteggio pronto per il Gorgo).
	print("I. Impresa dei risucchiati (medusa, con la sua tecnica)")
	var own: TechniqueData = _live_of(1, squads[4].signature_moves_at(0)[0])
	var other: TechniqueData = _live_of(1, squads[4].signature_moves_at(0)[1])
	evolution.on_enemies_pulled(3, 1, other)
	evolution.on_enemies_pulled(3, 0, own)
	_expect(_texts.get(1, "").contains(" 0/5"), "contano risucchi non validi: '%s'" % _texts.get(1, ""))
	evolution.on_enemies_pulled(3, 1, own)
	_expect(_texts.get(1, "").contains(" 3/5"), "medusa dopo 3 risucchi: '%s'" % _texts.get(1, ""))
	evolution.on_enemies_pulled(2, 1, own)
	await _until(func() -> bool: return _offers.size() >= 3, 3.0)
	await _wait(0.5)
	await _key(KEY_1)
	await _frames(3)
	_check_evolved(1, 1, "impresa: risucchiati con Transfix 5", MonsterData.Behavior.GUARD)

	# J. Il furetto vero al livello 12 di colpo, mentre si aprono anche le carte.
	print("J. Furetto vero al livello 12 insieme al level-up: tutto uno dopo l'altro")
	_expect(_texts.get(2, "") == "Evolve: Liv. 5", "furetto vero all'inizio: '%s'" % _texts.get(2, ""))
	var pauses_before: int = _pauses.size()
	await _key(KEY_L)  # tasto di prova: un livello del giocatore subito
	await _frames(2)
	_expect(_cards_open, "le carte non si sono aperte")
	monster_levels.add_levels(2, 11)
	await _wait(0.6)
	_expect(_offers.size() == 3, "l'evoluzione si è aperta sopra le carte")
	await _key(KEY_1)  # sceglie la carta
	await _until(func() -> bool: return _offers.size() >= 4, 3.0)
	await _wait(0.2)
	# Un altro level-up mentre il mostro evolve: le carte aspettano.
	progression._gain(progression._needed() - progression.xp)
	await _frames(3)
	_expect(not _cards_open, "le carte si sono aperte sopra l'evoluzione")
	await _wait(0.3)
	await _key(KEY_1)
	await _frames(3)
	_check_evolved(2, 1, "livello 5", MonsterData.Behavior.LUNGE)
	_expect(_cards_open, "le carte rimaste da scegliere non si sono aperte dopo l'evoluzione")
	await _wait(0.4)
	await _key(KEY_1)  # sceglie la carta
	await _until(func() -> bool: return _offers.size() >= 5, 3.0)
	await _wait(0.5)
	await _key(KEY_1)
	await _frames(3)
	_check_evolved(2, 2, "riserva: livello 12", MonsterData.Behavior.LUNGE)
	var order: PackedStringArray = _pauses.slice(pauses_before)
	_expect(order == PackedStringArray(["carte", "evo:2:1", "carte", "evo:2:2"]), "ordine delle pause: %s" % ", ".join(order))
	_expect(_overlaps == 0, "due pause aperte insieme")
	_expect(_sim_speed > 0.0, "il gioco è rimasto fermo")
	# Il registro di playtest scrive le evoluzioni.
	var report: String = playtest_log._build_report(true, 60.0)
	_expect(report.contains("Evoluzioni: ") and report.contains("Fioretto") and report.contains("riserva: livello 12"), "il registro non scrive le evoluzioni")
	for line: String in report.split("\n"):
		if line.begins_with("Evoluzioni") or line.begins_with("Passive cambiate"):
			print("Registro: %s" % line)


# Controlla un'evoluzione appena finita del mostro monster allo stadio stage: la
# passiva è ancora quella con cui è entrato in campo.
func _check_evolved(monster: int, stage: int, how: String, behavior: MonsterData.Behavior) -> void:
	var data: MonsterData = _monsters[monster]
	var found: bool = false
	for entry: Array in _evolved:
		if entry[0] == monster and entry[1] == stage:
			found = true
			_expect(entry[4] == how, "%s: come '%s' invece di '%s'" % [data.name_at(stage), entry[4], how])
	_expect(found, "%s non è evoluto allo stadio %d" % [data.name_at(stage - 1), stage + 1])
	if not found:
		return
	_expect(_stages[monster] == stage, "stadio della squadra %d" % _stages[monster])
	_expect(_names[monster] == data.name_at(stage), "nome %s invece di %s" % [_names[monster], data.name_at(stage)])
	_expect(_sprites[monster] == data.sprite_at(stage), "sprite non cambiato")
	_expect(is_equal_approx(squad._sprite_size(monster), data.stages[stage].sprite_size), "grandezza %.2f" % squad._sprite_size(monster))
	_expect(squad._behavior(monster) == behavior, "movimento %d invece di %d" % [squad._behavior(monster), behavior])
	var passive: PassiveData = _first[monster]
	_expect(_passives[monster] == passive, "passiva attiva %s invece di %s" % [_passives[monster].display_name if _passives[monster] != null else "nessuna", passive.display_name])
	# Mosse: quelle di prima più le firme nuove dello stadio (nessun posto
	# pieno in questa prova), in ruota, HUD e carte.
	var expected_moves: Array[TechniqueData] = data.signature_moves_at(0)
	for move: TechniqueData in data.first_start_moves(squad.config.start_move_count):
		if not expected_moves.has(move):
			expected_moves.append(move)
	for k: int in range(1, stage + 1):
		expected_moves.append_array(data.stage_signature_moves(k))
	var expected: int = expected_moves.size()
	var owned: PackedInt32Array = _slots_of(monster)
	_expect(owned.size() == expected, "%d tecniche invece di %d" % [owned.size(), expected])
	_expect(squad.moves_of(monster) == expected_moves, "mosse nei posti diverse da firme e mosse d'inizio attese")
	_expect(wheel._techniques.size() == _techniques.size() and hud._cooldown_labels.size() == _techniques.size(), "ruota o HUD con un numero di tecniche diverso")
	for technique: TechniqueData in data.stage_signature_moves(stage):
		_expect(_live_of(monster, technique) != null, "firma nuova %s non arrivata" % technique.display_name)
		_expect(squad.signatures_of(monster).has(technique), "%s non è segnata come firma" % technique.display_name)
		var owner: int = progression._owner_of(_card_of(technique))
		_expect(owner != -1 and squad.moves_of(owner).has(technique), "le carte non vedono la firma nuova %s" % technique.display_name)
	# Il salto delle statistiche, misurato sul danno dell'attacco base (Potenza)
	# fra la schermata (gioco fermo) e dopo: si aggiunge evolution_jump alla
	# crescita, cioè il danno sale di base x scala della Potenza x evolution_jump.
	var before: float = 0.0
	for offer: Array in _offers:
		if offer[0] == monster and offer[2] == stage:
			before = offer[6]
	var scale: float = stats_config.scale_multipliers[data.power]
	var expected_gain: float = data.base_damage * scale * stats_config.evolution_jump
	var gain: float = _base_damages[monster] - before
	_expect(absf(gain - expected_gain) < 0.001, "salto delle statistiche +%.3f di danno invece di +%.3f" % [gain, expected_gain])
	print("  %s → %s (%s): passiva %s, %d tecniche, grandezza %.1f, movimento %s, danno base %.2f → %.2f (+%.2f = %d%% del danno di partenza, atteso +%d%%)" % [
		data.name_at(stage - 1), data.name_at(stage), how, passive.display_name, owned.size(), data.stages[stage].sprite_size,
		MonsterData.Behavior.keys()[behavior], before, _base_damages[monster], gain, roundi(100.0 * gain / (data.base_damage * scale)), roundi(stats_config.evolution_jump * 100.0)])


# Una carta di tecnica per la tecnica del file technique.
func _card_of(technique: TechniqueData) -> CardData:
	var card: CardData = CardData.new()
	card.kind = CardData.Kind.TECHNIQUE
	card.technique = technique
	return card


# --- Azioni ---------------------------------------------------------------------

# Terrorizza tutti i nemici: il colpo è del mostro source.
func _terrify(source: int) -> void:
	var attack: AttackInfo = AttackInfo.new(0.0, null, false)
	attack.leaves_mark = false
	attack.terror_seconds = 0.3
	attack.source = source
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 200.0, attack)


# Fa nascere nemici normali e li sconfigge tutti: colpo finale di source con
# technique. Dice quanti ne ha sconfitti.
func _kill_all(source: int, technique: TechniqueData, kind: int = 0, amount: int = 6, approach: float = 0.3) -> int:
	horde.spawn(amount, kind)
	await _wait(approach)
	var before: int = _kills_by.get("%d:all" % source, 0)
	var attack: AttackInfo = AttackInfo.new(2.0e6, null, false)
	attack.leaves_mark = false
	attack.source = source
	attack.technique = technique
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 200.0, attack)
	await _frames(3)
	return _kills_by.get("%d:all" % source, 0) - before


# Fa cadere frammenti: sconfigge nemici di Terra, dopo averli lasciati
# avvicinare un po' al domatore.
func _drop_items(amount: int) -> void:
	await _kill_all(AttackInfo.SOURCE_NONE, null, 1, amount, 4.0)


# Sconfigge amount nemici corrotti (dal passo M19 lo stato, non più il solo
# segno della Corruzione): colpo finale di source.
func _kill_corrupted(source: int, amount: int) -> void:
	horde.spawn(amount, 0)
	await _wait(0.3)
	var mark: AttackInfo = AttackInfo.new(0.001, corruption, false)
	mark.source = AttackInfo.SOURCE_NONE
	mark.corrupt_seconds = corruption.state_seconds
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 200.0, mark)
	await _frames(1)
	var attack: AttackInfo = AttackInfo.new(2.0e6, null, false)
	attack.leaves_mark = false
	attack.source = source
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _tamer_pos, _tamer_pos, 200.0, attack)
	await _frames(3)


# Il domatore cammina (coi tasti di movimento) fino a raccogliere amount oggetti.
func _collect_items(amount: int) -> void:
	var start: int = _items.size()
	var deadline: float = Time.get_ticks_msec() / 1000.0 + 40.0
	while start - _items.size() < amount and not _items.is_empty() and Time.get_ticks_msec() / 1000.0 < deadline and not _evolution_open:
		var target: Vector2 = _items[0]
		var best: float = INF
		for p: Vector2 in _items:
			if p.distance_to(_tamer_pos) < best:
				best = p.distance_to(_tamer_pos)
				target = p
		var step: Vector2 = target - _tamer_pos
		_steer(step)
		await _frames(1)
	_steer(Vector2.ZERO)
	_expect(start - _items.size() >= amount or _evolution_open, "raccolti %d frammenti su %d" % [start - _items.size(), amount])


func _steer(direction: Vector2) -> void:
	var actions: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
	for action: StringName in actions:
		Input.action_release(action)
	if direction.length() < 0.05:
		return
	if direction.x < -0.05:
		Input.action_press(&"move_left", clampf(-direction.x, 0.2, 1.0))
	elif direction.x > 0.05:
		Input.action_press(&"move_right", clampf(direction.x, 0.2, 1.0))
	if direction.y < -0.05:
		Input.action_press(&"move_up", clampf(-direction.y, 0.2, 1.0))
	elif direction.y > 0.05:
		Input.action_press(&"move_down", clampf(direction.y, 0.2, 1.0))


# Riempie l'All-Out (tasto di prova) e lo lancia col tasto Q; aspetta il colpo.
func _all_out() -> void:
	await _key(KEY_F4)
	await _key(KEY_Q)
	await _wait(1.0)


func _click_card(index: int) -> void:
	var cards: Array[Node] = screen._cards.get_children()
	if index >= cards.size():
		_expect(false, "fascia %d non trovata" % index)
		return
	var button: Control = cards[index] as Control
	await _click(button.get_global_rect().get_center())


# --- Segnali ----------------------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques.duplicate()
	_owner_slots = owner_slots.duplicate()


func _on_progress(monster: int, text: String) -> void:
	_texts[monster] = text
	_texts_seen.append(text)


func _on_evolution_changed(active: bool) -> void:
	_evolution_open = active


func _on_level_up_changed(active: bool) -> void:
	_cards_open = active
	if active:
		_pauses.append("carte")


func _on_offered(monster: int, _data: MonsterData, from_stage: int, to_stage: int, how: String) -> void:
	var damage: float = _base_damages[monster] if monster < _base_damages.size() else 0.0
	_offers.append([monster, from_stage, to_stage, how, _queue.is_empty(), not _focus_active, damage])
	_pauses.append("evo:%d:%d" % [monster, to_stage])


func _on_defeated(sources: PackedInt32Array, _techniques_used: Array[TechniqueData], _kinds: Array[EnemyData], corrupted: PackedByteArray, _causes: PackedByteArray, _positions: PackedVector2Array) -> void:
	for k: int in sources.size():
		var key: String = "%d:all" % sources[k]
		_kills_by[key] = _kills_by.get(key, 0) + 1
		if corrupted[k] == 1:
			var ckey: String = "%d:c" % sources[k]
			_kills_by[ckey] = _kills_by.get(ckey, 0) + 1


# --- Fine -------------------------------------------------------------------------

func _finish() -> void:
	var verdict: String = "gruppo %d: %s (%d controlli)" % [_group + 1, "tutto come previsto" if _problems.is_empty() else "%d problemi" % _problems.size(), _checks]
	for problem: String in _problems:
		print("  PROBLEMA: %s" % problem)
	print("Evoluzione, %s" % verdict)
	_results.append(verdict)
	if not _single and _group == 0:
		_group = 1
		get_tree().reload_current_scene()
		return
	var all_ok: bool = true
	for result: String in _results:
		if not result.contains("tutto come previsto"):
			all_ok = false
	print("Evoluzione: %s" % ("tutto come previsto" if all_ok else "ci sono problemi"))
	for result: String in _results:
		print("  %s" % result)
	if _quit_at_end:
		get_tree().quit()


func _expect(condition: bool, problem: String) -> void:
	_checks += 1
	if not condition:
		_problems.append(problem)
		print("  PROBLEMA: %s" % problem)


# --- Aiuti ----------------------------------------------------------------------

func _slots_of(monster: int) -> PackedInt32Array:
	var slots: PackedInt32Array = PackedInt32Array()
	for slot: int in _owner_slots.size():
		if _owner_slots[slot] == monster:
			slots.append(slot)
	return slots


# La copia in campo della tecnica del file technique del mostro monster.
func _live_of(monster: int, technique: TechniqueData) -> TechniqueData:
	for slot: int in _slots_of(monster):
		if _techniques[slot].source_file() == technique:
			return _techniques[slot]
	return null


func _monster_names() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for data: MonsterData in _monsters:
		names.append(data.display_name)
	return names


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _click(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	await _frames(1)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)
		await _frames(2)


func _until(condition: Callable, seconds: float) -> void:
	var deadline: float = Time.get_ticks_msec() / 1000.0 + seconds
	while not condition.call() and Time.get_ticks_msec() / 1000.0 < deadline:
		await _frames(1)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
