extends Node3D
## Prova del reclutamento vero (fase 3, passo P4 del patto):
## scenes/tests/test_pact_recruit.tscn. Sistemi veri come nella scena di
## gioco: Orda, Tempo, Squadra, Colpi che volano, Combattimento, Livelli dei
## mostri, Evoluzione, Oggetti a terra, Progressione, All-Out, barre degli
## élite, mira, lista del Focus, effetti, HUD, Patto e la sua schermata. Il patto si fa
## coi tasti veri (E, poi 1 per l'offerta, poi il tasto del mostro da lasciare,
## poi le mosse d'inizio della creatura con Q E R F e Invio, o il clic su
## "Stringi il patto");
## per avere l'offerta voluta, solo qui l'elenco da cui si pesca ha quella sola.
## Le schermate dell'evoluzione non ci sono: quando un'evoluzione si apre la
## prova sceglie la prima passiva (come farebbe il giocatore col tasto 1).
##
## Sette patti, uno dopo l'altro (la squadra cambia di volta in volta):
## 1. Patto del sangue: il colibrì (Liv. 12, stadio 2) lascia il posto alla
##    tartaruga, che entra al 12 ed evolve due volte (Elmuga, Fortezzuga);
##    HP massimi -20%;
## 2. Patto della rinuncia: il furetto (Liv. 1) lascia il posto alla medusa;
##    il prossimo level-up del giocatore non ha carte (avviso a schermo), quello
##    dopo sì;
## 3. Patto puro: la tartaruga (Liv. 12) lascia il posto alla lumaca, che entra
##    al livello 1 e non evolve;
## 4. Patto della mente: la talpa (Liv. 6, stadio 2) lascia il posto al lemure,
##    che entra al 6 ed evolve con la riserva (Ampero); Focus massimo -20;
## 5. Patto del compagno: la lumaca lascia il posto al colibrì; paga il lemure
##    (il più alto fra gli altri due): da 6 a 4, senza perdere lo stadio;
## 6. Patto della furia: la medusa lascia il posto al tasso; All-Out a zero;
## 7. doppione: il tasso lascia il posto a un altro colibrì (due colibrì).
## Per ognuno: linea, stadio, livello, passiva, tecniche, la lista del Focus
## aperta davvero (scheda, righe, contorno luminoso), HUD, carte,
## evoluzione, combattimento, mira, sprite, ombra e inclinazione; il mostro
## lasciato non c'è più da nessuna parte; il costo col numero dei dati (e gli
## altri costi no); l'élite si purifica in purify_seconds e sparisce una volta
## sola, con la luce e non con lo sbuffo; il nuovo mostro compare dove stava
## l'élite. Alla fine la partita continua: il nuovo mostro attacca, lancia la
## sua tecnica e prende esperienza.
##
## Dal passo M30 il reclutato arriva con le firme del suo stadio 1 e le 2
## mosse d'inizio scelte nella pagina delle mosse del patto (risposta 5 di
## Davide), più le firme degli stadi a cui evolve subito: la prova controlla
## proprio queste, nell'ordine dei posti (_expected_moves). Ogni patto sceglie
## mosse diverse (a volte le prime 2 già scelte, a volte altre, coi tasti), e
## controlla che la pagina parta dalle prime 2 e che recruit_moves_chosen
## porti proprio le mosse scelte.
##
## Nel pannello Output: un "[ok]" o "[NO]" per controllo, poi la riga finale
## "Reclutamento: tutto come previsto (N controlli)." oppure l'elenco di cosa non va.
## Opzioni (dopo "--"):
##   --quit-at-end   si chiude da sola alla fine
##   --pose=1        niente controlli: un patto (la tartaruga al posto del
##                   colibrì), per guardare la purificazione e il nuovo mostro
##   --pose=2        niente controlli: il patto per intero, lentamente, per il
##                   video (l'élite vivo, sconfitto e a terra, il domatore che
##                   ci va camminando coi tasti, "E · Patto", le 3 offerte vere
##                   pescate dai dati, chi lasciare, la purificazione e il
##                   nuovo mostro che combatte)
##   --pose=3        niente controlli: la tartaruga al posto del colibrì entra
##                   al 12 ed evolve due volte (4 tecniche), poi si apre il
##                   Focus sulla sua scheda nella lista

const FURETTO: int = 0
## La mossa che il colibrì reclutato lancia alla fine (un colpo che vola).
const FEATHER_DART: TechniqueData = preload("res://data/moves/body/feather_dart.tres")
const TALPA: int = 1
const COLIBRI: int = 2
## I tipi di nemico della scena (enemy_types dell'orda).
const COMMON: int = 0
const METAL_ELITE: int = 4
const WATER_ELITE: int = 5
const NATURE_ELITE: int = 6
const LIGHTNING_ELITE: int = 7
const AIR_ELITE: int = 8
const CORRUPTION_ELITE: int = 9
const KILL_DAMAGE: float = 10000000.0
const TOUGH_HP: float = 100000000.0
## Secondi (veri) di attesa massima per un evento.
const WAIT_LIMIT: float = 15.0
## Secondi veri per lasciar passare il ritardo della schermata del patto.
const SETTLE: float = 0.4
## Tolleranza sulla durata della purificazione (secondi di gioco).
const PURIFY_TOLERANCE: float = 0.25
const TAMER_MAX_HP: int = 1000

@export var squad_members: Array[MonsterData] = []

@onready var _horde: Horde = $Horde
@onready var _time_system: TimeSystem = $TimeSystem
@onready var _squad: Squad = $Squad
@onready var _levels: MonsterLevels = $MonsterLevels
@onready var _evolution: EvolutionSystem = $EvolutionSystem
@onready var _progression: ProgressionSystem = $ProgressionSystem
@onready var _all_out: AllOutSystem = $AllOutSystem
@onready var _combat: CombatSystem = $CombatSystem
@onready var _wheel: TechniqueWheel = $TechniqueWheel
@onready var _aim: AimPreview = $AimPreview
@onready var _hud: Hud = $Hud
@onready var _tamer: Tamer = $Tamer
@onready var _pact: PactSystem = $PactSystem
@onready var _screen: PactScreen = $PactScreen
@onready var _playtest: PlaytestLog = $PlaytestLog

var _quit_at_end: bool = false
var _pose: int = 0
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _config: PactConfig = load("res://data/config/pact.tres")
var _corruption: CorruptionConfig = load("res://data/config/corruption.tres")

var _time: float = 0.0
var _game_time: float = 0.0
var _tamer_pos: Vector2 = Vector2.ZERO
# Quello che manda la squadra.
var _names: PackedStringArray = PackedStringArray()
var _stages: PackedInt32Array = PackedInt32Array()
var _passives: Array[PassiveData] = []
var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _positions: PackedVector2Array = PackedVector2Array()
var _base_damages: PackedFloat32Array = PackedFloat32Array()
var _replaced: Array = []  # [slot, creatura, livello, passiva]
var _arrived: Array = []  # [frame, slot, posizione]
var _base_sources: Array = []  # [tempo, slot] di ogni attacco base
var _launched: Array = []  # [slot della tecnica, tecnica]
var _struck: Array = []  # [quanti, autore, tecnica]
# Livelli dei mostri: slot -> [livello, esperienza].
var _level_info: Dictionary = {}
# Evoluzione: [mostro, stadio d'arrivo] di ogni evoluzione aperta.
var _evolutions: Array = []
# Orda.
var _lying: Dictionary = {}  # numero -> {pos, left, total}
var _removals: Array = []  # [frame, numero]
var _purified: Array = []  # [frame, numero, posizione, tempo di gioco]
var _died_events: int = 0
# Patto.
var _accepted: Array = []  # [numero, creatura, offerta, slot, tempo di gioco]
var _recruit_moves: Array = []  # [numero, slot, mosse]
# Registro di playtest: per ogni patto [élite, offerta, chi esce, chi entra], come deve scriverlo.
var _expected_pacts: Array = []
# Progressione.
var _level_up_changes: Array = []  # [attivo]
var _skipped: Array = []  # [livello, perché]
var _fake_defeated: int = 0
# All-Out.
var _charge: float = 0.0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	_tamer.data.max_hp = TAMER_MAX_HP
	_tamer.on_heal_requested(1.0)
	_squad.monster_names_changed.connect(func(n: PackedStringArray) -> void: _names = n)
	_squad.monster_stages_changed.connect(func(s: PackedInt32Array) -> void: _stages = s.duplicate())
	_squad.passives_changed.connect(func(p: Array[PassiveData]) -> void: _passives = p.duplicate())
	_squad.techniques_ready.connect(_on_techniques)
	_squad.techniques_changed.connect(_on_techniques)
	_squad.monster_positions_changed.connect(func(p: PackedVector2Array) -> void: _positions = p)
	_squad.base_damages_changed.connect(func(d: PackedFloat32Array) -> void: _base_damages = d.duplicate())
	_squad.monster_replaced.connect(func(slot: int, data: MonsterData, level: int, passive: PassiveData) -> void: _replaced.append([slot, data, level, passive]))
	_squad.monster_arrived.connect(func(slot: int, at: Vector2) -> void: _arrived.append([Engine.get_process_frames(), slot, at]))
	_squad.base_attack_fired.connect(func(_o: Vector2, _d: Vector2, attack: AttackInfo, _h: bool, _r: float, _b: int, _br: float) -> void: _base_sources.append([_time, attack.source]))
	_squad.base_area_attack_fired.connect(func(_s: TechniqueData.Shape, _a: Vector2, _b: Vector2, _z: float, attack: AttackInfo) -> void: _base_sources.append([_time, attack.source]))
	_squad.trail_dropped.connect(func(_a: Vector2, _b: Vector2, _w: float, attack: AttackInfo, _st: float, _sec: float) -> void: _base_sources.append([_time, attack.source]))
	_squad.technique_launched.connect(func(slot: int, technique: TechniqueData, _o: Vector2, _a: Vector2, _b: Vector2) -> void: _launched.append([slot, technique]))
	_levels.level_changed.connect(func(m: int, level: int, xp: float, _n: float) -> void: _level_info[m] = [level, xp])
	_evolution.evolution_offered.connect(_on_evolution_offered)
	_horde.defeated_elites_changed.connect(_on_defeated_elites_changed)
	_horde.elite_removed.connect(func(id: int, _p: Vector2) -> void: _removals.append([Engine.get_process_frames(), id]))
	_horde.elite_purified.connect(func(id: int, p: Vector2, _h: float) -> void: _purified.append([Engine.get_process_frames(), id, p, _game_time]))
	_horde.enemies_died.connect(func(p: PackedVector2Array, _h: PackedFloat32Array, _c: PackedColorArray) -> void: _died_events += p.size())
	# Solo i colpi delle tecniche: dal passo M12 anche la stoccata del furetto
	# a segno manda enemies_struck (senza tecnica), per l'ardore.
	_horde.enemies_struck.connect(func(count: int, source: int, technique: TechniqueData) -> void:
		if technique != null:
			_struck.append([count, source, technique]))
	_pact.pact_accepted.connect(func(id: int, kind: EnemyData, offer: PactOfferData, slot: int) -> void: _accepted.append([id, kind, offer, slot, _game_time]))
	_pact.recruit_moves_chosen.connect(func(id: int, slot: int, moves: Array[TechniqueData]) -> void: _recruit_moves.append([id, slot, moves.duplicate()]))
	_progression.level_up_changed.connect(func(active: bool) -> void: _level_up_changes.append(active))
	_progression.level_up_skipped.connect(func(level: int, why: String) -> void: _skipped.append([level, why]))
	_all_out.charge_changed.connect(func(c: float, _m: float, _n: float) -> void: _charge = c)
	# Una passiva per mostro (la seconda del primo stadio), come dalla scelta della squadra.
	var passives: Array[PassiveData] = []
	for member: MonsterData in squad_members:
		var choices: Array[PassiveData] = member.passives_at(0)
		passives.append(choices[1] if choices.size() > 1 else null)
	_squad.on_passives_chosen(passives)
	_squad.on_squad_chosen(squad_members)
	print("Reclutamento: prova%s" % ("" if _pose == 0 else " (posa %d)" % _pose))
	if _pose > 0:
		_play_pose.call_deferred()
	else:
		_play.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	_game_time += delta * _time_system.sim_speed


func _on_techniques(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques.duplicate()
	_owners = owners.duplicate()
	_owner_slots = owner_slots.duplicate()


func _on_defeated_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, _heights: PackedFloat32Array, left: PackedFloat32Array, total: PackedFloat32Array) -> void:
	_lying.clear()
	for n: int in ids.size():
		_lying[ids[n]] = {"pos": positions[n], "left": left[n], "total": total[n]}


# Al posto della schermata dell'evoluzione: dopo un attimo, la prima passiva.
func _on_evolution_offered(monster: int, _data: MonsterData, _from: int, to_stage: int, _how: String) -> void:
	_evolutions.append([monster, to_stage])
	_pick_first_passive.call_deferred()


func _pick_first_passive() -> void:
	await _frames(3)
	_evolution.on_passive_picked(0)


# --- La prova -------------------------------------------------------------------

func _play() -> void:
	await _frames(3)
	var offers: Dictionary = _offers_by_effect()
	_check("Dati", "le 6 offerte sono nei dati, una per effetto", offers.size() == PactOfferData.Effect.size(), "%d" % offers.size())
	_check("Dati", "la purificazione dura %.2f s di gioco (dai dati)" % _corruption.purify_seconds, _corruption.purify_seconds > 0.0 and _horde.corruption != null and is_equal_approx(_horde.corruption.purify_seconds, _corruption.purify_seconds), "")
	await _case_blood(offers[PactOfferData.Effect.MAX_HP_SHARE])
	await _case_renounce(offers[PactOfferData.Effect.SKIP_LEVEL_UP])
	await _case_pure(offers[PactOfferData.Effect.RECRUIT_LEVEL])
	await _case_mind(offers[PactOfferData.Effect.FOCUS_MAX])
	await _case_companion(offers[PactOfferData.Effect.OTHER_MONSTER_LEVELS])
	await _case_fury(offers[PactOfferData.Effect.ALL_OUT_RESET])
	await _case_duplicate(offers[PactOfferData.Effect.RECRUIT_LEVEL])
	await _test_play_on()
	_test_playtest_log()
	_finish()


# Il registro di playtest scrive la squadra finale vera e i patti fatti
# (élite, offerta, chi esce, chi entra), dai segnali del patto e della squadra.
func _test_playtest_log() -> void:
	var group: String = "Registro"
	var report: String = _playtest._build_report(true, 600.0)
	var members: PackedStringArray = PackedStringArray()
	for k: int in _names.size():
		members.append("%s Liv. %d" % [_names[k], _levels.level_of(k)])
	var final_line: String = "Squadra finale: %s" % ", ".join(members)
	_check(group, "scrive la squadra finale vera (%s)" % final_line, report.contains(final_line) and not report.contains("la stessa"), report.get_slice("Squadra finale", 1).get_slice("\n", 0))
	_check(group, "scrive quanti patti (%d)" % _expected_pacts.size(), _expected_pacts.size() == 7 and report.contains("Patti: %d" % _expected_pacts.size()), "")
	var all_found: bool = true
	var missing: String = ""
	for pact: Array in _expected_pacts:
		var line: String = "%s, %s; esce %s, entra %s" % pact
		if not report.contains(line):
			all_found = false
			missing = line
	_check(group, "per ogni patto: élite, offerta, chi esce (col livello) e chi entra (livello e passiva)", all_found, missing)
	var first: String = "%s, %s; esce %s, entra %s" % _expected_pacts[0] if not _expected_pacts.is_empty() else ""
	_check(group, "il primo patto, per esempio: %s" % first, first != "" and report.contains(first), "")
	# La passiva del nuovo arrivato (stadio 1) è nella riga del patto, non fra
	# le passive cambiate (lì ci sono solo quelle scelte evolvendo).
	var changes: String = report.get_slice("Passive cambiate: ", 1).get_slice("\n", 0) if report.contains("Passive cambiate: ") else ""
	var wrong: String = ""
	for entry: Array in _replaced:
		if entry[3] != null and changes.contains(": %s" % (entry[3] as PassiveData).display_name):
			wrong = (entry[3] as PassiveData).display_name
	_check(group, "la passiva del nuovo arrivato non finisce fra le passive cambiate", wrong == "", wrong)


# 1. Patto del sangue: tartaruga al posto del colibrì al Liv. 12; HP -20%.
func _case_blood(offer: PactOfferData) -> void:
	var group: String = "Sangue"
	_levels.add_levels(COLIBRI, 11)
	await _settle_evolutions()
	_check(group, "prima: il colibrì è al Liv. 12, stadio 2 (%s)" % _names[COLIBRI], _levels.level_of(COLIBRI) == 12 and _stages[COLIBRI] == 1, "")
	_tamer.on_heal_requested(1.0)
	var max_before: int = _tamer.data.max_hp
	var snapshot: Dictionary = _snapshot()
	var line: MonsterData = _line_of(METAL_ELITE)
	# Le mosse: lascia la prima, prende la terza.
	var result: Dictionary = await _do_pact(METAL_ELITE, offer, COLIBRI, [KEY_Q, KEY_R])
	await _check_recruit(group, result, line, 12, 2, squad_members[COLIBRI])
	var expected_max: int = roundi(max_before * (1.0 - offer.amount))
	_check(group, "HP massimi da %d a %d (-%d%%)" % [max_before, _tamer.data.max_hp, roundi(offer.amount * 100.0)], _tamer.data.max_hp == expected_max, "attesi %d" % expected_max)
	_check(group, "la vita non supera il nuovo massimo (%d/%d)" % [_tamer.hp, _tamer.data.max_hp], _tamer.hp <= _tamer.data.max_hp and _tamer.hp == expected_max, "")
	_check_other_costs(group, snapshot, PactOfferData.Effect.MAX_HP_SHARE, COLIBRI)


# 2. Patto della rinuncia: medusa al posto del furetto; niente carte al prossimo level-up.
func _case_renounce(offer: PactOfferData) -> void:
	var group: String = "Rinuncia"
	var snapshot: Dictionary = _snapshot()
	var line: MonsterData = _line_of(WATER_ELITE)
	var old: MonsterData = squad_members[FURETTO]
	# Le mosse: lascia la seconda, prende la quarta.
	var result: Dictionary = await _do_pact(WATER_ELITE, offer, FURETTO, [KEY_E, KEY_F])
	await _check_recruit(group, result, line, 1, 0, old)
	_check(group, "si salterà %d scelta di level-up" % roundi(offer.amount), _progression.skips_left() == roundi(offer.amount), "%d" % _progression.skips_left())
	_check_other_costs(group, snapshot, PactOfferData.Effect.SKIP_LEVEL_UP, FURETTO)
	# Il prossimo livello del giocatore: niente carte, un avviso, il gioco non si ferma.
	var changes_before: int = _level_up_changes.size()
	var level_before: int = _progression.level
	await _player_level_up()
	_check(group, "livello %d del giocatore: nessuna scelta di carte" % _progression.level, _progression.level == level_before + 1 and _level_up_changes.size() == changes_before and _skipped.size() == 1 and _skipped[0][0] == _progression.level, "%s" % [_skipped])
	_check(group, "il gioco non si ferma", _time_system.sim_speed > 0.0, "%.2f" % _time_system.sim_speed)
	_check(group, "l'avviso a schermo: \"%s\"" % _hud.notice(), _hud.notice().contains("saltata") and _hud.notice().contains(offer.display_name), "")
	_check(group, "fatto: non se ne salta più nessuna", _progression.skips_left() == 0, "")
	await _until(func() -> bool: return _hud.notice() == "")
	_check(group, "l'avviso sparisce da solo", _hud.notice() == "", "")
	# Il livello dopo ha le carte, e nessuna è del furetto lasciato.
	await _player_level_up()
	_check(group, "il livello dopo ha di nuovo le carte", _level_up_changes.size() == changes_before + 1 and _level_up_changes.back() == true, "%s" % [_level_up_changes])
	var cards_ok: bool = true
	for card: CardData in _progression._offer:
		if card.monster == FURETTO and card.monster_name != _names[FURETTO]:
			cards_ok = false
		if card.kind == CardData.Kind.TECHNIQUE and _line_has_technique(old, card.technique):
			cards_ok = false
	_check(group, "le carte proposte non parlano del furetto", cards_ok, " / ".join(_progression._offer.map(func(c: CardData) -> String: return "%s→%s" % [c.display_name, c.monster_name])))
	# Una carta che non cambia i livelli dei mostri (una carta "livello" o
	# "esperienza" a caso potrebbe alzare la tartaruga, che al patto dopo
	# deve essere ancora al Liv. 12).
	var pick: int = -1
	for k: int in _progression._offer.size():
		var card: CardData = _progression._offer[k]
		if pick == -1 and card.kind != CardData.Kind.LEVEL and card.kind != CardData.Kind.EXPERIENCE:
			pick = k
	for k: int in _progression._offer.size():
		if pick == -1 and (_progression._offer[k] as CardData).monster != COLIBRI:
			pick = k
	pick = maxi(pick, 0)
	_progression.on_card_picked(pick)
	await _frames(3)
	_check(group, "scelta la carta, il gioco riparte", _level_up_changes.back() == false and _time_system.sim_speed > 0.0, "")


# 3. Patto puro: lumaca al posto della tartaruga (Liv. 12), ma al livello 1.
func _case_pure(offer: PactOfferData) -> void:
	var group: String = "Puro"
	var snapshot: Dictionary = _snapshot()
	var line: MonsterData = _line_of(NATURE_ELITE)
	var old: MonsterData = _squad.monsters[COLIBRI]
	_check(group, "prima: nello slot 3 c'è la tartaruga al Liv. 12", _levels.level_of(COLIBRI) == 12 and old == _line_of(METAL_ELITE), "Liv. %d, %s" % [_levels.level_of(COLIBRI), old.name_at(0)])
	# Le mosse: le prime 2, col clic su "Stringi il patto".
	var result: Dictionary = await _do_pact(NATURE_ELITE, offer, COLIBRI, [], true)
	await _check_recruit(group, result, line, roundi(offer.amount), 0, old)
	_check(group, "entra al livello %d (non al 12 della tartaruga) e non evolve" % roundi(offer.amount), _levels.level_of(COLIBRI) == roundi(offer.amount) and result["evolutions"].is_empty(), "")
	_check_other_costs(group, snapshot, PactOfferData.Effect.RECRUIT_LEVEL, COLIBRI)


# 4. Patto della mente: lemure al posto della talpa (Liv. 6, stadio 2); Focus massimo -20.
func _case_mind(offer: PactOfferData) -> void:
	var group: String = "Mente"
	_levels.add_levels(TALPA, 6 - _levels.level_of(TALPA))
	await _settle_evolutions()
	_check(group, "prima: la talpa è al Liv. 6, stadio 2 (%s)" % _names[TALPA], _levels.level_of(TALPA) == 6 and _stages[TALPA] == 1, "")
	_time_system.focus = _time_system.config.focus_max
	var max_before: float = _time_system.config.focus_max
	var snapshot: Dictionary = _snapshot()
	var line: MonsterData = _line_of(LIGHTNING_ELITE)
	# Le mosse: la terza e la quarta.
	var result: Dictionary = await _do_pact(LIGHTNING_ELITE, offer, TALPA, [KEY_Q, KEY_E, KEY_R, KEY_F])
	await _check_recruit(group, result, line, 6, 1, squad_members[TALPA])
	_check(group, "Focus massimo da %.0f a %.0f" % [max_before, _time_system.config.focus_max], is_equal_approx(_time_system.config.focus_max, max_before - offer.amount), "")
	_check(group, "il Focus non supera il nuovo massimo", _time_system.focus <= _time_system.config.focus_max + 0.001, "%.1f" % _time_system.focus)
	var battery: Variant = _hud._battery.get(TALPA, null)
	_check(group, "l'HUD mostra la batteria del lemure (%s)" % [battery], battery is Vector2i and (battery as Vector2i).y == line.battery_sparks, "")
	_check_other_costs(group, snapshot, PactOfferData.Effect.FOCUS_MAX, TALPA)


# 5. Patto del compagno: colibrì al posto della lumaca; il lemure (il più alto) perde 2 livelli.
func _case_companion(offer: PactOfferData) -> void:
	var group: String = "Compagno"
	var snapshot: Dictionary = _snapshot()
	var payer: int = _levels.other_to_pay(COLIBRI)
	_check(group, "paga il mostro col livello più alto fra gli altri due: il lemure", payer == TALPA and _levels.level_of(TALPA) == 6, "slot %d" % payer)
	var payer_name: String = _names[TALPA]
	var payer_stage: int = _stages[TALPA]
	var damage_before: float = _base_damages[TALPA]
	var evolutions_before: int = _evolutions.size()
	var line: MonsterData = _line_of(AIR_ELITE)
	# Le mosse: la prima e la terza.
	var result: Dictionary = await _do_pact(AIR_ELITE, offer, COLIBRI, [KEY_E, KEY_R])
	await _check_recruit(group, result, line, 1, 0, _line_of(NATURE_ELITE))
	var lost: int = roundi(offer.amount)
	_check(group, "il lemure perde %d livelli: da 6 a %d" % [lost, _levels.level_of(TALPA)], _levels.level_of(TALPA) == 6 - lost and _level_info[TALPA][0] == 6 - lost, "")
	_check(group, "e l'esperienza verso il prossimo", is_zero_approx(_level_info[TALPA][1]), "%.1f" % _level_info[TALPA][1])
	_check(group, "le sue statistiche tornano giù (attacco base %.1f → %.1f)" % [damage_before, _base_damages[TALPA]], _base_damages[TALPA] < damage_before, "")
	_check(group, "ma non perde lo stadio: resta %s" % payer_name, _stages[TALPA] == payer_stage and _names[TALPA] == payer_name and _evolution._stage[TALPA] == payer_stage, "%s" % _names[TALPA])
	_check(group, "e non si apre nessuna evoluzione per lui", not _evolutions.slice(evolutions_before).any(func(e: Array) -> bool: return e[0] == TALPA), "")
	_check_other_costs(group, snapshot, PactOfferData.Effect.OTHER_MONSTER_LEVELS, COLIBRI, TALPA)


# 6. Patto della furia: tasso al posto della medusa; la carica dell'All-Out a zero.
func _case_fury(offer: PactOfferData) -> void:
	var group: String = "Furia"
	_all_out._add_charge(60.0)
	await _frames(2)
	var before: float = _charge
	var snapshot: Dictionary = _snapshot()
	var line: MonsterData = _line_of(CORRUPTION_ELITE)
	# Le mosse: la seconda e la quarta.
	var result: Dictionary = await _do_pact(CORRUPTION_ELITE, offer, FURETTO, [KEY_Q, KEY_F])
	await _check_recruit(group, result, line, 1, 0, _line_of(WATER_ELITE))
	_check(group, "la carica dell'All-Out da %.0f a 0" % before, before > 0.0 and is_zero_approx(_charge) and is_zero_approx(_all_out.charge), "%.1f" % _charge)
	_check_other_costs(group, snapshot, PactOfferData.Effect.ALL_OUT_RESET, FURETTO)


# 7. Doppione: un altro colibrì al posto del tasso (la linea è già in squadra).
func _case_duplicate(offer: PactOfferData) -> void:
	var group: String = "Doppione"
	var line: MonsterData = _line_of(AIR_ELITE)
	_check(group, "prima: nello slot 3 c'è già il colibrì", _squad.monsters[COLIBRI] == line, "")
	# Le mosse: le prime 2, con Invio (l'altro colibrì ha la prima e la terza).
	var result: Dictionary = await _do_pact(AIR_ELITE, offer, FURETTO)
	await _check_recruit(group, result, line, 1, 0, _line_of(CORRUPTION_ELITE))
	_check(group, "due colibrì in squadra, slot 1 e 3", _squad.monsters[FURETTO] == line and _squad.monsters[COLIBRI] == line and _names[FURETTO] == _names[COLIBRI], "%s" % [_names])
	var first: PackedInt32Array = _technique_slots_of(FURETTO)
	var second: PackedInt32Array = _technique_slots_of(COLIBRI)
	var separate: bool = first.size() == _expected_moves(line, 0, result["moves"]).size() and second.size() == first.size()
	for k: int in first.size():
		separate = separate and not second.has(first[k]) and _techniques[first[k]] != _techniques[second[k]]
	_check(group, "ognuno ha le sue tecniche (copie diverse)", separate, "%s / %s" % [first, second])
	_check(group, "lista del Focus: tutti e due hanno le loro tecniche", _wheel._monster_techniques.size() > COLIBRI and _wheel._monster_techniques[FURETTO] == first and _wheel._monster_techniques[COLIBRI] == second, "")
	_check(group, "combattimento e All-Out contano 3 mostri", _combat._monster_count == 3 and _all_out._monster_count == 3, "%d e %d" % [_combat._monster_count, _all_out._monster_count])
	# Le carte di tecnica: una per ognuno dei due, e ognuna cambia solo la sua copia.
	var card: CardData = _technique_card_for(_expected_moves(line, 0, result["moves"]))
	if card == null:
		_check(group, "c'è una carta per una tecnica del colibrì", false, "")
		return
	var targets: PackedInt32Array = PackedInt32Array()
	for entry: Dictionary in _progression._candidates():
		if entry.card == card:
			targets.append(entry.monster)
	_check(group, "la carta \"%s\" si può proporre a tutti e due" % card.display_name, targets.has(FURETTO) and targets.has(COLIBRI), "%s" % targets)
	var mine: int = _slot_with(COLIBRI, card.technique)
	var other: int = _slot_with(FURETTO, card.technique)
	var before_mine: float = _squad._technique_bases[mine].get(card.property)
	var before_other: float = _squad._technique_bases[other].get(card.property)
	_squad.on_card_applied(card.make_offer(COLIBRI, _names[COLIBRI], null, _levels.level_of(COLIBRI)))
	var after_mine: float = _squad._technique_bases[mine].get(card.property)
	var after_other: float = _squad._technique_bases[other].get(card.property)
	_check(group, "data al secondo colibrì, cambia solo la sua copia (%.1f → %.1f; l'altro %.1f)" % [before_mine, after_mine, after_other], after_mine > before_mine and is_equal_approx(after_other, before_other), "")


# La partita continua: il colibrì nuovo (slot 1) attacca, lancia la sua tecnica, prende esperienza.
func _test_play_on() -> void:
	var group: String = "Partita"
	var slot: int = FURETTO
	_check(group, "il gioco scorre a velocità normale", _time_system.sim_speed == 1.0 and not _pact.is_open(), "%.2f" % _time_system.sim_speed)
	# Nemici robusti attorno al domatore: tutta la squadra attacca.
	var tough: Array[int] = []
	for k: int in 6:
		var at: Vector2 = _tamer_pos + Vector2.from_angle(TAU * k / 6.0) * 4.0
		tough.append(_spawn_common(at, TOUGH_HP))
	var start: float = _time
	await _until(func() -> bool: return _base_sources.any(func(b: Array) -> bool: return b[0] >= start and b[1] == slot))
	_check(group, "il colibrì nuovo fa il suo attacco base", _base_sources.any(func(b: Array) -> bool: return b[0] >= start and b[1] == slot), "")
	# La sua tecnica, mirata a un nemico: Feather Dart, un colpo che vola. Dal
	# passo M3 non è più fra le prime mosse del gruppo d'inizio del colibrì:
	# la prova gliela dà (set_start_moves, in corsa: le firme restano).
	var piuma: TechniqueData = FEATHER_DART
	_squad.set_start_moves(slot, [piuma] as Array[TechniqueData])
	await _frames(2)
	var tech_slot: int = _slot_with(slot, piuma)
	var expected: Array[TechniqueData] = _line_of(AIR_ELITE).signature_moves_at(0)
	expected.append(piuma)
	var moves: Array[TechniqueData] = []
	for k: int in _technique_slots_of(slot):
		moves.append(_techniques[k].source_file())
	_check(group, "ha le firme e %s (set_start_moves)" % piuma.display_name, tech_slot != -1 and moves == expected and _technique_slots_of(COLIBRI).size() == _expected_moves(_line_of(AIR_ELITE), 0).size(), "%s" % [moves.map(func(t: TechniqueData) -> String: return t.display_name)])
	if tech_slot == -1:
		return
	var target: Vector2 = _positions[slot] + Vector2(2.5, 0.0)
	_spawn_common(target, TOUGH_HP)
	await _frames(2)
	var launched_before: int = _launched.size()
	_struck.clear()
	_squad.on_technique_confirmed(tech_slot, _positions[slot], target)
	await _until(func() -> bool: return _launched.size() > launched_before and not _struck.is_empty())
	var launched_ok: bool = _launched.size() > launched_before and _launched[launched_before][0] == tech_slot
	_check(group, "lancia la sua tecnica (%s)" % piuma.display_name, launched_ok, "")
	_check(group, "la tecnica colpisce, col suo autore", _struck.any(func(s: Array) -> bool: return s[1] == slot and s[2] != null and (s[2] as TechniqueData).source_file() == piuma), "%s" % [_struck.map(func(s: Array) -> int: return s[1])])
	# Esperienza: un nemico sconfitto da lui.
	var xp_before: float = _level_info[slot][1]
	var level_before: int = _level_info[slot][0]
	var prey: Vector2 = _tamer_pos + Vector2(0.0, 6.0)
	_spawn_common(prey, 1.0)
	await _frames(2)
	_kill_at(prey, slot)
	await _frames(3)
	_check(group, "prende esperienza (%.1f → %.1f)" % [xp_before, _level_info[slot][1]], _level_info[slot][1] > xp_before or _level_info[slot][0] > level_before, "")


func _finish() -> void:
	if _failures.is_empty():
		print("Reclutamento: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Reclutamento: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	if _quit_at_end:
		get_tree().quit()


# --- Il patto e i controlli comuni ----------------------------------------------

# Un élite di quel tipo, sconfitto senza autore; il domatore gli va vicino e fa
# il patto coi tasti veri: E, 1 (l'unica offerta), il tasto del mostro da
# lasciare, poi nella pagina delle mosse i tasti toggles (Q E R F) e Invio, o
# il clic su "Stringi il patto" (click_confirm).
func _do_pact(kind: int, offer: PactOfferData, slot: int, toggles: Array[Key] = [], click_confirm: bool = false) -> Dictionary:
	var empty: Array[TechniqueData] = []
	var result: Dictionary = {"id": -1, "slot": slot, "body": Vector2.INF, "evolutions": [], "moves": empty}
	await _move_tamer(Vector2.ZERO)
	await _spawn_elite(kind, _tamer_pos + Vector2(3.0, -1.0))
	var id: int = _horde._elite_serial - 1
	_kill_at(_feet(id), AttackInfo.SOURCE_NONE)
	await _until(func() -> bool: return _lying.has(id))
	if not _lying.has(id):
		_check("Patto", "l'élite %d è a terra" % id, false, "")
		return result
	var body: Vector2 = _lying[id]["pos"]
	result["id"] = id
	result["body"] = body
	_use_only(offer)
	await _move_tamer(body + Vector2(_config.radius - 0.3, 0.0))
	await _until(func() -> bool: return _pact.prompt_id() == id)
	var evolutions_before: int = _evolutions.size()
	var died_before: int = _died_events
	var accepted_before: int = _accepted.size()
	var out_text: String = "%s Liv. %d" % [_names[slot], _levels.level_of(slot)]
	var replaced_before: int = _replaced.size()
	await _key(KEY_E)
	await _wait(SETTLE)
	await _key(KEY_1)
	await _key((KEY_1 + slot) as Key)
	await _frames(2)
	# La pagina delle mosse della creatura: già scelte le prime 2.
	var line: MonsterData = _line_of(kind)
	var count: int = line.start_move_pick_count(_squad.config.move_slots, _squad.config.start_move_count)
	result["moves_page"] = _screen.shown_page() == "mosse" and _accepted.size() == accepted_before
	result["first_picked"] = _screen.picked_moves() == line.first_start_moves(count)
	for code: Key in toggles:
		await _key(code)
	var chosen: Array[TechniqueData] = _screen.picked_moves()
	result["moves"] = chosen
	var moves_before: int = _recruit_moves.size()
	if click_confirm:
		await _click(_screen.click_point(-2))
	else:
		await _key(KEY_ENTER)
	await _frames(2)
	result["moves_sent"] = _recruit_moves.size() == moves_before + 1 and _recruit_moves.back()[0] == id and _recruit_moves.back()[1] == slot and _recruit_moves.back()[2] == chosen
	var accepted: bool = _accepted.size() == accepted_before + 1 and _accepted.back()[0] == id and _accepted.back()[2] == offer and _accepted.back()[3] == slot
	result["accepted"] = accepted
	if accepted and _replaced.size() > replaced_before:
		var entry: Array = _replaced.back()
		var in_text: String = "%s Liv. %d" % [(entry[1] as MonsterData).name_at(0), entry[2]]
		if entry[3] != null:
			in_text += ", passiva %s" % (entry[3] as PassiveData).display_name
		_expected_pacts.append([_horde.enemy_types[kind].stage_data().display_name, offer.display_name, out_text, in_text])
	result["accept_time"] = _accepted.back()[4] if accepted else 0.0
	# Subito dopo: il segno "SCONFITTO" non c'è più, il nuovo aspetta invisibile.
	result["sign_gone"] = not _lying.has(id)
	result["hidden_now"] = not _squad._views[slot].visible and _squad._arriving[slot] == 1
	# A metà purificazione: lo shader riceve quanto è svanita la corruzione.
	var halfway: float = result["accept_time"] + _corruption.purify_seconds * 0.5
	await _until(func() -> bool: return _game_time >= halfway or _purified_count(id) > 0)
	result["shader_value"] = _purify_value(id)
	result["hidden_mid"] = not _squad._views[slot].visible
	await _until(func() -> bool: return _removal_count(id) > 0 and _arrived_for(slot) != [])
	await _settle_evolutions()
	await _frames(10)
	result["evolutions"] = _evolutions.slice(evolutions_before).filter(func(e: Array) -> bool: return e[0] == slot)
	result["died"] = _died_events - died_before
	return result


func _check_recruit(group: String, result: Dictionary, line: MonsterData, level: int, stage: int, old: MonsterData) -> void:
	var slot: int = result["slot"]
	var id: int = result["id"]
	var chosen: Array[TechniqueData] = result["moves"]
	_check(group, "dopo il mostro, la pagina delle mosse di %s, già scelte le prime 2" % line.name_at(0), result.get("moves_page", false) and result.get("first_picked", false), "")
	_check(group, "scelte %s: recruit_moves_chosen le porta" % ", ".join(chosen.map(func(t: TechniqueData) -> String: return t.display_name)), chosen.size() == 2 and result.get("moves_sent", false), "")
	_check(group, "il patto è fatto (élite %d, slot %d)" % [id, slot + 1], result.get("accepted", false), "")
	# Il mostro nuovo.
	var name_ok: bool = slot < _names.size() and _names[slot] == line.name_at(stage)
	_check(group, "nello slot %d c'è %s (linea %s), stadio %d" % [slot + 1, _names[slot] if slot < _names.size() else "?", line.display_name, stage + 1], _squad.monsters[slot] == line and name_ok and _stages[slot] == stage, "%s" % [_stages])
	_check(group, "al livello %d, senza esperienza" % level, _levels.level_of(slot) == level and _level_info.has(slot) and _level_info[slot][0] == level and is_zero_approx(_level_info[slot][1]) and _squad._level[slot] == level, "%s" % [_level_info.get(slot)])
	var evolved_to: Array = (result["evolutions"] as Array).map(func(e: Array) -> int: return e[1])
	var wanted: Array = range(1, stage + 1)
	_check(group, "evoluzioni subito, una dopo l'altra: %s" % [evolved_to], evolved_to == wanted, "attese %s" % [wanted])
	var passive: PassiveData = _passives[slot] if slot < _passives.size() else null
	var passive_ok: bool = passive != null and line.passives_at(stage).has(passive)
	if stage == 0:
		passive_ok = passive_ok and _replaced.back()[3] == passive
	_check(group, "passiva %s, del suo stadio %d" % [passive.display_name if passive != null else "nessuna", stage + 1], passive_ok, "")
	var sources: Array[TechniqueData] = []
	for k: int in _owner_slots.size():
		if _owner_slots[k] == slot:
			sources.append(_techniques[k].source_file())
	var wanted_techniques: Array[TechniqueData] = _expected_moves(line, stage, chosen)
	var techniques_ok: bool = sources == wanted_techniques
	_check(group, "le sue tecniche: %s" % ", ".join(sources.map(func(t: TechniqueData) -> String: return t.display_name)), techniques_ok, "")
	_check(group, "lista del Focus: il mostro nuovo con le sue %d tecniche" % wanted_techniques.size(), _wheel._monsters.size() > slot and _wheel._monsters[slot] == line and _wheel._monster_techniques[slot].size() == wanted_techniques.size() and _wheel._names[slot] == line.name_at(stage), "")
	await _check_focus_list(group, slot, line, stage, wanted_techniques)
	_check(group, "HUD: nome e passiva", _hud._names.size() > slot and _hud._names[slot] == line.name_at(stage) and passive != null and _hud._passive_names[slot] == passive.display_name and _hud._levels.has(slot) and (_hud._levels[slot] as Vector3).x == level, "")
	_check(group, "evoluzione, combattimento, mira e patto lo conoscono", _evolution._squad[slot] == line and _evolution._stage[slot] == stage and _combat._monster_data[slot] == line and _aim._owners == _owners and _screen._monsters[slot] == line, "")
	var sprite: Sprite3D = _squad._view_sprites[slot]
	var tilt: float = _squad._current_tilt()
	_check(group, "lo sprite del suo stadio, inclinato come la camera, con l'ombra", sprite.texture == line.sprite_at(stage) and is_equal_approx(sprite.rotation_degrees.x, -tilt) and _squad._shadows[slot] != null and _squad._shadows[slot].get_parent() == sprite and _squad._views[slot].visible, "")
	# Il mostro lasciato non c'è più (se la sua linea non è ancora in squadra).
	if not _squad.monsters.has(old):
		var hud_names: bool = true
		for k: int in old.stages.size():
			hud_names = hud_names and not _hud._names.has(old.name_at(k)) and not _wheel._names.has(old.name_at(k))
		var cards_ok: bool = true
		for entry: Dictionary in _progression._candidates():
			if entry.card.kind == CardData.Kind.TECHNIQUE and _line_has_technique(old, entry.card.technique):
				cards_ok = false
		var gone: bool = not _owners.has(old) and not _wheel._monsters.has(old) and not _evolution._squad.has(old) and not _combat._monster_data.has(old) and not _aim._owners.has(old) and not _screen._monsters.has(old)
		_check(group, "%s non c'è più da nessuna parte (squadra, lista del Focus, HUD, evoluzione, combattimento, mira)" % old.display_name, gone and hud_names, "")
		_check(group, "nessuna carta per le tecniche di %s" % old.display_name, cards_ok, "")
	# L'élite.
	_check(group, "il segno \"SCONFITTO\" sparisce subito", result.get("sign_gone", false), "")
	_check(group, "il nuovo aspetta invisibile mentre l'élite si purifica", result.get("hidden_now", false) and result.get("hidden_mid", false), "")
	var value: float = result.get("shader_value", 0.0)
	_check(group, "a metà purificazione lo shader sa quanto è svanita la corruzione (%.2f)" % -value, value < 0.0 and value >= -1.0, "")
	var purified: Array = _purified.filter(func(p: Array) -> bool: return p[1] == id)
	var removed: Array = _removals.filter(func(r: Array) -> bool: return r[1] == id)
	_check(group, "l'élite si purifica e sparisce una volta sola", purified.size() == 1 and removed.size() == 1, "%d e %d" % [purified.size(), removed.size()])
	if purified.size() == 1:
		var took: float = purified[0][3] - result["accept_time"]
		_check(group, "la purificazione dura %.2f s di gioco (%.2f nei dati)" % [took, _corruption.purify_seconds], absf(took - _corruption.purify_seconds) <= PURIFY_TOLERANCE, "")
		_check(group, "sparisce con la luce, non con lo sbuffo", result.get("died", -1) == 0 and removed.size() == 1 and removed[0][0] >= purified[0][0], "sbuffi %d" % result.get("died", -1))
		var arrival: Array = _arrived_for(slot)
		_check(group, "il nuovo compare lì dove stava l'élite, insieme alla luce", not arrival.is_empty() and arrival[0] == purified[0][0] and (arrival[2] as Vector2).distance_to(purified[0][2]) < 0.01 and (purified[0][2] as Vector2).distance_to(result["body"]) < 0.01, "%s" % [arrival])
	_check(group, "\"E · Patto\" non c'è più", _pact.prompt_id() == -1, "")
	# Inclinazione della camera: il nuovo sprite la segue.
	var real_tilt: float = _squad._camera_tilt
	_squad.on_camera_tilt_changed(20.0)
	var follows: bool = is_equal_approx(_squad._view_sprites[slot].rotation_degrees.x, -20.0)
	_squad.on_camera_tilt_changed(real_tilt if real_tilt >= 0.0 else _squad.camera_config.tilt_degrees)
	_check(group, "il nuovo sprite segue tilt_changed", follows, "")
	await _frames(1)


# Quello che i costi delle altre offerte non devono toccare.
func _snapshot() -> Dictionary:
	var levels: PackedInt32Array = PackedInt32Array()
	for slot: int in 3:
		levels.append(_levels.level_of(slot))
	return {"max_hp": _tamer.data.max_hp, "focus_max": _time_system.config.focus_max, "charge": _charge, "skips": _progression.skips_left(), "levels": levels}


func _check_other_costs(group: String, before: Dictionary, effect: PactOfferData.Effect, slot: int, payer: int = -1) -> void:
	var problems: PackedStringArray = PackedStringArray()
	if effect != PactOfferData.Effect.MAX_HP_SHARE and _tamer.data.max_hp != before["max_hp"]:
		problems.append("HP massimi")
	if effect != PactOfferData.Effect.FOCUS_MAX and not is_equal_approx(_time_system.config.focus_max, before["focus_max"]):
		problems.append("Focus massimo")
	if effect != PactOfferData.Effect.ALL_OUT_RESET and not is_equal_approx(_charge, before["charge"]):
		problems.append("carica All-Out")
	if effect != PactOfferData.Effect.SKIP_LEVEL_UP and _progression.skips_left() != before["skips"]:
		problems.append("level-up saltati")
	for other: int in 3:
		if other != slot and other != payer and _levels.level_of(other) != (before["levels"] as PackedInt32Array)[other]:
			problems.append("livello dello slot %d" % (other + 1))
	_check(group, "gli altri costi non si applicano", problems.is_empty(), ", ".join(problems))


# La lista del Focus vera (Spazio, poi il tasto del mostro): la scheda del
# mostro nuovo col nome del suo stadio, le sue tecniche nelle righe, e il
# contorno luminoso sul suo sprite nuovo. Poi si richiude il Focus (coda vuota).
func _check_focus_list(group: String, slot: int, line: MonsterData, stage: int, wanted: Array[TechniqueData]) -> void:
	await _until(func() -> bool: return not _time_system.focus_active and _time_system.sim_speed > 0.0)
	await _key(KEY_SPACE)
	await _until(func() -> bool: return _wheel.shown()["level"] == "techniques")
	await _key((KEY_1 + slot) as Key)
	await _until(func() -> bool: return _wheel.shown()["current"] == slot)
	await _frames(20)
	var shown: Dictionary = _wheel.shown()
	var names: PackedStringArray = PackedStringArray()
	for technique: TechniqueData in wanted:
		names.append(technique.display_name)
	var rows: PackedStringArray = shown["sectors"]
	var rows_ok: bool = rows.size() == names.size()
	for name: String in names:
		rows_ok = rows_ok and rows.has(name)
	var tab: String = (shown["tabs"] as PackedStringArray)[slot] if slot < (shown["tabs"] as PackedStringArray).size() else ""
	_check(group, "lista del Focus: la scheda %d è \"%s\"" % [slot + 1, tab], shown["level"] == "techniques" and shown["current"] == slot and tab.begins_with(line.name_at(stage)), "")
	_check(group, "lista del Focus: le sue %d righe %s" % [rows.size(), ", ".join(rows)], rows_ok, "attese %s" % ", ".join(names))
	var glows: Array[MeshInstance3D] = _squad._glows
	var glow: MeshInstance3D = glows[slot] if slot < glows.size() else null
	_check(group, "lista del Focus: il contorno luminoso è sullo sprite nuovo, acceso", glow != null and is_instance_valid(glow) and glow.get_parent() == _squad._view_sprites[slot] and glow.visible, "")
	await _key(KEY_SPACE)
	await _until(func() -> bool: return not _time_system.focus_active and _time_system.sim_speed > 0.0)


# --- Posa -----------------------------------------------------------------------

func _play_pose() -> void:
	await _frames(3)
	for k: int in 8:
		_spawn_common(Vector2.from_angle(TAU * k / 8.0) * 7.0, TOUGH_HP)
	if _pose == 2:
		await _slow_pact()
		return
	var offers: Dictionary = _offers_by_effect()
	if _pose == 3:
		# La tartaruga entra al 12 ed evolve due volte: stadio 3, 4 tecniche.
		_levels.add_levels(COLIBRI, 11)
		await _settle_evolutions()
		await _do_pact(METAL_ELITE, offers[PactOfferData.Effect.MAX_HP_SHARE], COLIBRI)
		await _wait(1.0)
		await _key(KEY_SPACE)
		await _wait(0.6)
		await _key((KEY_1 + COLIBRI) as Key)
		await _wait(1.0)
		print("Posa 3: lista del Focus su %s: %s" % [_names[COLIBRI] if COLIBRI < _names.size() else "?", _wheel.shown()])
		await _wait(1.5)
		if _quit_at_end:
			get_tree().quit()
		return
	await _do_pact(METAL_ELITE, offers[PactOfferData.Effect.RECRUIT_LEVEL], COLIBRI)


# Posa 2: il patto per intero, coi tempi di un giocatore (secondi veri).
func _slow_pact() -> void:
	await _wait(2.0)
	# L'élite vivo, fermo poco lontano, in mezzo alla squadra che combatte.
	var at: Vector2 = Vector2(6.0, -1.5)
	await _spawn_elite(METAL_ELITE, at)
	var id: int = _horde._elite_serial - 1
	await _wait(4.0)
	# Il colpo finale (del furetto): cade e resta a terra con "SCONFITTO".
	_kill_at(_feet(id), FURETTO)
	await _until(func() -> bool: return _lying.has(id))
	await _wait(2.5)
	# Il domatore ci va camminando (WASD veri) finché compare "E · Patto".
	# Si ferma dietro il corpo, di lato (non davanti), così nel video si vede bene.
	var body: Vector2 = _lying[id]["pos"]
	await _walk_to(body + Vector2(-1.0, -1.0).normalized() * (_config.radius - 0.2), 0.2)
	await _until(func() -> bool: return _pact.prompt_id() == id)
	await _wait(2.5)
	await _key(KEY_E)
	await _wait(4.0)
	await _key(KEY_1)
	await _wait(4.5)
	await _key((KEY_1 + COLIBRI) as Key)
	# Le mosse della tartaruga: si lascia la prima e si prende la terza.
	await _wait(3.0)
	await _key(KEY_Q)
	await _wait(0.8)
	await _key(KEY_R)
	await _wait(2.5)
	await _key(KEY_ENTER)
	# Purificazione, il nuovo mostro che arriva e combatte.
	await _until(func() -> bool: return _removal_count(id) > 0 and _arrived_for(COLIBRI) != [])
	print("Posa 2: nello slot %d ora c'è %s" % [COLIBRI + 1, _names[COLIBRI] if COLIBRI < _names.size() else "?"])


# Tiene premuti i tasti WASD verso goal finché il domatore ci arriva (entro near).
func _walk_to(goal: Vector2, near: float) -> void:
	var end: float = _time + WAIT_LIMIT
	var held: Dictionary = {}
	while _tamer_pos.distance_to(goal) > near and _time < end:
		var to_goal: Vector2 = goal - _tamer_pos
		var wanted: Dictionary = {
			KEY_D: to_goal.x > 0.2, KEY_A: to_goal.x < -0.2,
			KEY_S: to_goal.y > 0.2, KEY_W: to_goal.y < -0.2,
		}
		for code: Key in wanted:
			if held.get(code, false) != wanted[code]:
				held[code] = wanted[code]
				_send_key(code, wanted[code])
		await get_tree().process_frame
	for code: Key in held:
		if held[code]:
			_send_key(code, false)


func _send_key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


# --- Aiuti ----------------------------------------------------------------------

func _offers_by_effect() -> Dictionary:
	var offers: Dictionary = {}
	for offer: PactOfferData in _config.offers:
		offers[offer.effect] = offer
	return offers


# Solo qui: l'elenco del patto ha quella sola offerta (così esce quella).
func _use_only(offer: PactOfferData) -> void:
	var only: PactConfig = PactConfig.new()
	only.radius = _config.radius
	only.offer_count = 1
	only.offers.assign([offer])
	_pact.config = only


func _line_of(kind: int) -> MonsterData:
	return _horde.enemy_types[kind].monster


# Una mossa che un mostro della linea può avere arrivando col patto: le sue
# firme e tutto il suo gruppo d'inizio.
func _line_has_technique(line: MonsterData, technique: TechniqueData) -> bool:
	return line.signature_moves_at(line.stages.size() - 1).has(technique) or line.start_move_choices().has(technique)


# Le mosse che un mostro della linea line ha allo stadio stage, arrivato in
# squadra col patto: le firme del suo stadio 1, le mosse d'inizio scelte nella
# pagina delle mosse (start; vuoto = le prime del gruppo d'inizio), poi le
# firme degli stadi a cui è evoluto (nell'ordine dei posti; in questa prova i
# posti non si riempiono mai).
func _expected_moves(line: MonsterData, stage: int, start: Array[TechniqueData] = []) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = line.signature_moves_at(0)
	var first: Array[TechniqueData] = start if not start.is_empty() else line.first_start_moves(_squad.config.start_move_count)
	for move: TechniqueData in first:
		if not list.has(move):
			list.append(move)
	for k: int in range(1, stage + 1):
		list.append_array(line.stage_signature_moves(k))
	return list


func _technique_slots_of(monster: int) -> PackedInt32Array:
	var slots: PackedInt32Array = PackedInt32Array()
	for k: int in _owner_slots.size():
		if _owner_slots[k] == monster:
			slots.append(k)
	return slots


func _slot_with(monster: int, technique: TechniqueData) -> int:
	for k: int in _owner_slots.size():
		if _owner_slots[k] == monster and _techniques[k].source_file() == technique:
			return k
	return -1


# Una carta di potenziamento (TECHNIQUE, la strada dei potenziamenti di M9)
# per la prima delle mosse, fatta dal codice e messa fra le carte della
# progressione di questa prova: le carte di tecnica di prima sono state tolte
# col passo M8.
func _technique_card_for(techniques: Array[TechniqueData]) -> CardData:
	if techniques.is_empty():
		return null
	var card: CardData = CardData.technique_card(techniques[0], &"cooldown", 1.5, 0.0, "Prova: %s" % techniques[0].display_name)
	var config: ProgressionConfig = _progression.config.duplicate() as ProgressionConfig
	var cards: Array[CardData] = config.cards.duplicate()
	cards.append(card)
	config.cards = cards
	_progression.config = config
	return card


func _purified_count(id: int) -> int:
	return _purified.filter(func(p: Array) -> bool: return p[1] == id).size()


func _removal_count(id: int) -> int:
	return _removals.filter(func(r: Array) -> bool: return r[1] == id).size()


func _arrived_for(slot: int) -> Array:
	for k: int in range(_arrived.size() - 1, -1, -1):
		if _arrived[k][1] == slot:
			return _arrived[k]
	return []


# Il quarto numero del dato extra dell'élite che si purifica (negativo = quanto è svanita la corruzione).
func _purify_value(id: int) -> float:
	for i: int in _horde._count:
		if _horde._elite_id[i] == id:
			return _horde._buffer[i * Horde.STRIDE + 19]
	return 0.0


# Aspetta che le evoluzioni aperte (e in attesa) siano finite.
func _settle_evolutions() -> void:
	await _frames(3)
	await _until(func() -> bool: return _evolution._current < 0 and _evolution._pending.is_empty() and not _time_system._evolving)
	await _frames(3)


# Un livello del giocatore, con l'esperienza dei nemici sconfitti (finti: solo
# qui l'orda non è collegata alla progressione).
func _player_level_up() -> void:
	var missing: float = _progression._needed() - _progression.xp
	_fake_defeated += ceili(missing / _progression.config.xp_per_enemy)
	_progression.on_enemies_defeated(_fake_defeated)
	await _frames(3)


func _move_tamer(at: Vector2) -> void:
	_tamer.global_position = Vector3(at.x, _tamer.global_position.y, at.y)
	_tamer.position_changed.emit(_tamer.global_position)
	await _frames(2)


func _spawn_elite(kind: int, at: Vector2) -> void:
	_horde.on_elite_requested(_horde.enemy_types[kind])
	var i: int = _horde._count - 1
	_horde._pos[i] = at
	_horde._knock[i] = Vector2.ZERO
	_horde._pin_left[i] = INF
	await _frames(2)


# Un nemico comune fermo in quel punto, con tanti HP. Restituisce il suo posto negli array.
func _spawn_common(at: Vector2, hp: float) -> int:
	_horde.spawn(1, COMMON)
	var i: int = _horde._count - 1
	_horde._pos[i] = at
	_horde._knock[i] = Vector2.ZERO
	_horde._pin_left[i] = INF
	_horde._hp[i] = hp
	_horde._attack_damage[i] = 0.0
	return i


func _feet(id: int) -> Vector2:
	for i: int in _horde._count:
		if _horde._elite_id[i] == id:
			return _horde._pos[i]
	return Vector2.INF


func _kill_at(at: Vector2, source: int) -> void:
	var attack: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	attack.leaves_mark = false
	attack.single_target = true
	attack.source = source
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.3, attack)


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


# Un clic vero col tasto sinistro in quel punto dello schermo.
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


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(done: Callable, limit: float = WAIT_LIMIT) -> void:
	var end: float = _time + limit
	while not done.call() and _time < end:
		await get_tree().process_frame
