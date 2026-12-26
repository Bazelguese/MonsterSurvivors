extends CanvasLayer
## Scena di prova del passo M17 del piano delle mosse: il tasso, la fame.
## Squadra: il tasso, la medusa e il colibrì. Il tasso parte con la firma
## Third Eye più Chomp e Miasma (date dalla prova); allo stadio 2 arriva Ravage.
## Controlla:
## 1. inizio: i dati (gli altri due non hanno la fame), "Fame 0/10" nell'HUD e
##    "fame 0/10" nella lista del Focus, solo per il tasso; le descrizioni di
##    Third Eye, Chomp e Ravage; l'obiettivo di Wither nell'HUD;
## 2. la fame sale col tempo di gioco, frame per frame, fino al massimo e non
##    oltre; l'HUD la segue; Stomaco senza fondo la fa salire il doppio;
## 3. più fame, più danno: i graffi e Miasma a fame 0, metà e piena;
## 4. sbranare la cala: ogni nemico ucciso dai graffi la cala, nel frame in cui
##    muore; quelli uccisi da Miasma o dagli altri mostri no;
## 5. Chomp la cala un po' (solo se morde qualcuno); Third Eye la fa salire;
## 6. Ravage (stadio 2) la sazia: danno x1, x2, x3 a fame 0, metà e piena,
##    poi la fame è a zero; solo dal massimo conta per Wither (sistema Mosse,
##    HUD); obiettivo raggiunto, Wither (col suo file dal passo M28) va in
##    attesa della pausa, una volta;
## 7. Bava corrotta: molto affamato, i graffi corrompono per il doppio del
##    corrotto della Corruzione; sotto la soglia no;
## 8. la caccia: sotto la soglia resta nel Campo; dalla soglia esce e insegue
##    il nemico non corrotto più vicino (non quello corrotto, più vicino
##    ancora), più veloce del solito, e si ferma a tiro dei graffi fuori dal
##    Campo; se non c'è più nessuno non corrotto torna verso il Campo; smette
##    sotto la soglia di calma (non prima), e l'orda smette di rispondere;
## 9. come si vede: il bagliore sugli occhi (spento a zero, più grande e più
##    acceso con più fame, pulsa mentre insegue) agli stadi 1, 2 e 3.
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Fame del tasso: tutto come previsto (N controlli)." oppure cosa non va.
## Con -- --quit-at-end si chiude da sola.
##
## Niente al caso: nessun nemico arriva da solo; la prova li mette lei dove
## servono, inchiodati, e toglie gli altri; gli attacchi base dei tre mostri
## sono fermi tranne quando la prova lascia partire i graffi; per i colpi e le
## uccisioni il tasso è tenuto fermo dov'è; la fame la tiene la prova dove
## serve (a ogni frame, dopo la squadra) e la lascia libera dove si misura.
##
## -- --pose=1 (stadio 2: la fame che sale, il bagliore e la caccia a un nemico
## lontano) o --pose=2 (Ravage a fame piena, ripetuto): niente prove, per guardare.

const TASSO: int = 0
const MEDUSA: int = 1
const COLIBRI: int = 2
const THIRD_EYE: TechniqueData = preload("res://data/moves/signatures/third_eye.tres")
const RAVAGE: TechniqueData = preload("res://data/moves/signatures/ravage.tres")
const CHOMP: TechniqueData = preload("res://data/moves/body/chomp.tres")
const MIASMA: TechniqueData = preload("res://data/moves/corruption/miasma.tres")
## I tipi di nemico della scena.
const PLAIN_KIND: int = 0
const FRAGILE_KIND: int = 1
## Le quote di fame a cui si provano danno e Ravage.
const SHARES: Array[float] = [0.0, 0.5, 1.0]
## Tolleranze: relativa sui numeri, sulla fame (punti) e sui passi (unità).
const NUMBER_TOLERANCE: float = 0.01
const HUNGER_TOLERANCE: float = 0.002
const STEP_TOLERANCE: float = 0.02
## Un punto "è lì" se dista meno di tanto (unità).
const SAME_POINT: float = 0.05
## Per quanti secondi di gioco aspettare al massimo un evento.
const WAIT_LIMIT: float = 15.0
## Gli HP del domatore durante le prove.
const TAMER_HP: int = 100000
## Un colpo che uccide di sicuro (nessun autore).
const KILL_DAMAGE: float = 10000000.0
## A che distanza dal tasso si mettono i nemici da graffiare e da mordere.
const NEAR_DISTANCE: float = 1.0
## Obiettivo: solo in questa prova la soglia di Wither è più bassa.
const GOAL_IN_TEST: int = 2
## La caccia: il nemico lontano sta a tante volte il bordo del Campo.
const FAR_FACTOR: float = 1.6
## Per guardare (posa 1): il nemico da inseguire appena fuori dal Campo, a schermo.
const POSE_FAR_FACTOR: float = 1.15

static var _quit_at_end: bool = false
static var _pose: int = 0

## Tasso, medusa, colibrì.
@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var tamer: Tamer
@export var hud: Hud
@export var wheel: TechniqueWheel
@export var moves: MovesSystem
@export var corruption: TypeData

var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _data: MonsterData
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _time: float = 0.0
var _label: Label
var _current: String = ""
# Attacchi base fermi (la prova sposta in avanti il loro prossimo colpo).
var _frozen: Array[bool] = [true, true, true]
# La fame: la prova la tiene a questo valore a ogni frame (meno di zero = libera).
var _hold: float = 0.0
# Il tasso tenuto fermo dov'è (per i colpi e le uccisioni).
var _pinned: bool = false

# Quello che si registra (frame = Engine.get_process_frames()).
var _log: Array = []  # ogni frame: [frame, delta, fame, punto, insegue]
var _launches: Dictionary = {}  # slot -> [frame, origine, a, b, fame al lancio]
var _empowered: Array = []  # [frame, slot, danno x]
var _claws: Array = []  # graffi del tasso: [frame, forma, a, misura, colpo]
var _hits: Array = []  # colpi di lancio delle tecniche del tasso: [frame, forma, a, misura, colpo]
var _kills: Array = []  # [frame, autore, tecnica, causa]
var _sated: Array = []  # frame
var _goals: Array = []  # [mostro, riga]
var _hunters: Array = []  # [frame, chi]
var _targets: Array = []  # [frame, chi, dove]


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
	squad.technique_launched.connect(func(slot: int, _technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
		_launches[slot] = [Engine.get_process_frames(), origin, a, b, squad.hunger_of(TASSO)])
	squad.technique_empowered.connect(func(slot: int, damage_multiplier: float) -> void:
		_empowered.append([Engine.get_process_frames(), slot, damage_multiplier]))
	squad.base_area_attack_fired.connect(func(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, attack: AttackInfo) -> void:
		if attack.source == TASSO and attack.technique == null:
			_claws.append([Engine.get_process_frames(), shape, a, size, attack]))
	squad.hunger_sated_at_max.connect(func(monster: int) -> void:
		if monster == TASSO:
			_sated.append(Engine.get_process_frames()))
	squad.hunters_changed.connect(func(hunters: PackedInt32Array, _positions: PackedVector2Array) -> void:
		_hunters.append([Engine.get_process_frames(), hunters.duplicate()]))
	horde.hunt_targets_changed.connect(func(hunters: PackedInt32Array, targets: PackedVector2Array) -> void:
		for k: int in hunters.size():
			_targets.append([Engine.get_process_frames(), hunters[k], targets[k]]))
	horde.enemies_defeated_by.connect(func(sources: PackedInt32Array, techniques: Array[TechniqueData], _kinds: Array[EnemyData], _corrupted: PackedByteArray, causes: PackedByteArray, _positions: PackedVector2Array) -> void:
		for k: int in sources.size():
			_kills.append([Engine.get_process_frames(), sources[k], techniques[k], causes[k]]))
	combat.area_damage_requested.connect(func(shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, attack: AttackInfo) -> void:
		if attack.technique != null and attack.source == TASSO and attack.can_react:
			_hits.append([Engine.get_process_frames(), shape, a, size, attack]))
	moves.goal_reached.connect(func(monster: int, entry: MoveEntry) -> void: _goals.append([monster, entry]))
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	squad.set_start_moves(TASSO, [CHOMP, MIASMA] as Array[TechniqueData])
	squad.on_squad_chosen(squad_members)
	if _pose > 0:
		_show_pose.call_deferred()
	else:
		_run.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	if squad._attack_timer.size() == squad_members.size():
		for m: int in squad_members.size():
			if _frozen[m]:
				squad._attack_timer[m] = INF
				squad._hits_left[m] = 0
		if _pinned:
			squad._held[TASSO] = 1
		if _hold >= 0.0:
			squad._set_hunger(TASSO, _hold)
		# Questo nodo viene dopo la squadra: quello che ha fatto in questo frame.
		_log.append([Engine.get_process_frames(), delta, squad.hunger_of(TASSO), squad._world_positions[TASSO], squad.is_hunting(TASSO)])
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)
	_label.text = "Fame del tasso\n%s\nFame %.1f/%.0f%s" % [_current, squad.hunger_of(TASSO), _data.hunger_max, "  (caccia)" if squad.is_hunting(TASSO) else ""]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Fame del tasso: squadra %s, %s, %s." % [_data.name_at(0), squad_members[MEDUSA].name_at(0), squad_members[COLIBRI].name_at(0)])
	await _wait(0.5)
	_test_start()
	await _test_growth()
	await _test_stomach()
	await _test_damage()
	await _test_kills()
	await _test_chomp_and_eye()
	await _test_looks(0)
	await _evolve(1)
	await _test_ravage()
	await _test_drool()
	await _test_hunt()
	await _test_looks(1)
	await _evolve(2)
	await _test_looks(2)
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Fame del tasso: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Fame del tasso: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_current = "finito: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()


# --- 1. Inizio ------------------------------------------------------------------------

func _test_start() -> void:
	var group: String = "inizio"
	_current = group
	var start: Array[TechniqueData] = [THIRD_EYE, CHOMP, MIASMA]
	_check(group, "il tasso parte con %s" % _names_of(start), _has_moves(TASSO, start), _moves_text(TASSO))
	_check(group, "i dati: fame massima %.0f, +%.2f al secondo, -%.1f per nemico sbranato, +%.0f%% di danno a fame piena; gli altri due non ce l'hanno" % [_data.hunger_max, _data.hunger_per_second, _data.hunger_per_kill, _data.hunger_damage_bonus * 100.0], _data.hunger_max > 0.0 and _data.hunger_per_second > 0.0 and _data.hunger_per_kill > 0.0 and _data.hunger_damage_bonus > 0.0 and _data.hunger_calm_share < _data.hunger_hunt_share and squad_members[MEDUSA].hunger_max <= 0.0 and squad_members[COLIBRI].hunger_max <= 0.0, "")
	var max_text: String = "%d" % roundi(_data.hunger_max)
	_check(group, "\"Fame 0/%s\" nell'HUD e \"fame 0/%s\" nella lista del Focus, solo per il tasso" % [max_text, max_text], hud.shown_hunger(TASSO) == "Fame 0/" + max_text and wheel.tab_line(TASSO) == "fame 0/" + max_text and hud.shown_hunger(MEDUSA) == "" and hud.shown_hunger(COLIBRI) == "" and not wheel.tab_line(MEDUSA).begins_with("fame"), "HUD \"%s\", lista \"%s\"" % [hud.shown_hunger(TASSO), wheel.tab_line(TASSO)])
	var eye_text: String = TechniqueInfo.describe(THIRD_EYE)
	var ravage_text: String = TechniqueInfo.describe(RAVAGE)
	var chomp_text: String = TechniqueInfo.describe(CHOMP)
	_check(group, "la lista del Focus: \"%s\", \"%s\", \"%s\"" % [eye_text, ravage_text, chomp_text], eye_text.contains("fa salire la fame") and ravage_text.contains("sazia la fame: piena, danno x3") and chomp_text.contains("ogni morso cala la fame") and not TechniqueInfo.describe(MIASMA).contains("fame"), "")
	_check(group, "Third Eye la fa salire, Chomp la cala, Ravage la sazia; Miasma niente", THIRD_EYE.hunger_gain > 0.0 and CHOMP.hunger_relief_per_hit > 0.0 and RAVAGE.sates_hunger and RAVAGE.hunger_sate_damage_bonus > 0.0 and MIASMA.hunger_gain == 0.0 and MIASMA.hunger_relief_per_hit == 0.0 and not MIASMA.sates_hunger, "")
	var row: MoveEntry = _goal_row(MoveEntry.Goal.SATED_AT_MAX)
	var text: String = "%s 0/%d → %s" % [MovesSystem.GOAL_WORDS[MoveEntry.Goal.SATED_AT_MAX], row.goal_count if row != null else 0, row.planned_name if row != null else "?"]
	_check(group, "l'obiettivo \"saziare dal massimo\" → Wither si conta: l'HUD mostra \"%s\"" % text, row != null and row.planned_name == "Wither" and MovesSystem.COUNTED_GOALS.has(MoveEntry.Goal.SATED_AT_MAX) and hud.shown_goal(TASSO) == text, "HUD: \"%s\"" % hud.shown_goal(TASSO))


# --- 2. Sale col tempo ----------------------------------------------------------------

func _test_growth() -> void:
	var group: String = "sale col tempo"
	_current = group
	_put_hunger(0.0)
	_hold = -1.0
	var from: int = _log.size()
	await _wait(2.0)
	_check_rate(group, _log.slice(from + 1), _data.hunger_per_second)
	var max_text: String = "%d" % roundi(_data.hunger_max)
	var shown: String = "Fame %d/%s" % [floori(squad.hunger_of(TASSO) + 0.001), max_text]
	_check(group, "l'HUD la segue (\"%s\")" % shown, hud.shown_hunger(TASSO) == shown and wheel.tab_line(TASSO) == shown.to_lower(), "HUD \"%s\"" % hud.shown_hunger(TASSO))
	# Fino al massimo, non oltre.
	_put_hunger(_data.hunger_max - 0.1)
	await _wait(1.0)
	_check(group, "arriva al massimo e non va oltre", is_equal_approx(squad.hunger_of(TASSO), _data.hunger_max), "%.3f" % squad.hunger_of(TASSO))
	_check(group, "l'HUD: \"Fame %s/%s\"" % [max_text, max_text], hud.shown_hunger(TASSO) == "Fame %s/%s" % [max_text, max_text], hud.shown_hunger(TASSO))
	_put_hunger(0.0)
	_hold = 0.0
	await _wait(0.2)


# Ogni frame la fame sale di rate per il tempo di gioco del frame (fino al massimo).
func _check_rate(group: String, frames: Array, rate: float) -> void:
	var right: int = 0
	var steps: int = 0
	for k: int in range(1, frames.size()):
		var expected: float = minf(frames[k - 1][2] + rate * frames[k][1], _data.hunger_max)
		steps += 1
		if absf(frames[k][2] - expected) <= HUNGER_TOLERANCE:
			right += 1
	_check(group, "a ogni frame sale di %.2f per i secondi di gioco del frame" % rate, steps > 20 and right == steps, "%d frame su %d" % [right, steps])


# Stomaco senza fondo: sale il doppio.
func _test_stomach() -> void:
	var p: PassiveData = _data.stages[0].passives[0]
	var group: String = p.display_name
	_current = group
	_check(group, "la passiva: la fame sale x%.0f" % p.multiplier, p.effect == PassiveData.Effect.BOTTOMLESS_STOMACH and p.multiplier > 1.0, "")
	squad.set_passive(TASSO, p)
	_put_hunger(0.0)
	_hold = -1.0
	var from: int = _log.size()
	await _wait(1.5)
	_check_rate(group, _log.slice(from + 1), _data.hunger_per_second * p.multiplier)
	squad.set_passive(TASSO, null)
	_put_hunger(0.0)
	_hold = 0.0
	await _wait(0.1)


# --- 3. Più fame, più danno ------------------------------------------------------------

func _test_damage() -> void:
	var group: String = "più danno"
	_current = group
	var slot: int = _slot_of_move(TASSO, MIASMA)
	for share: float in SHARES:
		var expected: float = 1.0 + _data.hunger_damage_bonus * share
		_put_hunger(_data.hunger_max * share)
		# I graffi: uno solo, su un nemico vicino.
		_kill_all()
		await _pin_here()
		var at: Vector2 = squad._world_positions[TASSO]
		_place(PackedVector2Array([at + Vector2(NEAR_DISTANCE, 0.0)]))
		var claw: Array = await _one_claw()
		_check(group, "a fame %.0f%% un graffio fa x%.2f (%.2f)" % [share * 100.0, expected, squad._base_damage(TASSO) * expected], not claw.is_empty() and _near((claw[4] as AttackInfo).damage, squad._base_damage(TASSO) * expected), "%.3f" % ((claw[4] as AttackInfo).damage if not claw.is_empty() else -1.0))
		# Miasma sul nemico.
		var technique: TechniqueData = _techniques[slot]
		var launch: Array = await _cast(slot, at, at + Vector2(technique.attack_range, 0.0))
		var used: Array = _empowered.filter(func(u: Array) -> bool: return not launch.is_empty() and u[0] == launch[0] and u[1] == slot)
		var hit: Array = _hits.filter(func(h: Array) -> bool: return not launch.is_empty() and h[0] == launch[0] and (h[4] as AttackInfo).technique == technique)
		# A fame zero (sale appena nel frame) il moltiplicatore è 1 o non arriva.
		var used_ok: bool = (used.is_empty() and share == 0.0) or (used.size() == 1 and _near(used[0][2], expected))
		_check(group, "a fame %.0f%% Miasma fa x%.2f (%.2f)" % [share * 100.0, expected, technique.damage * expected], used_ok and hit.size() == 1 and _near((hit[0][4] as AttackInfo).damage, technique.damage * expected), "%d potenziati, %d colpi" % [used.size(), hit.size()])
	_put_hunger(0.0)
	_kill_all()
	await _wait(0.1)


# --- 4. Sbranare la cala --------------------------------------------------------------

# Tre nemici fragili attorno al tasso fermo: i graffi li uccidono uno a uno, e
# nel frame di ogni uccisione la fame scende di hunger_per_kill (più quello
# che sale nel frame). Poi Miasma uccide altri fragili: la fame non scende.
func _test_kills() -> void:
	var group: String = "sbranare"
	_current = group
	_kill_all()
	await _pin_here()
	var at: Vector2 = squad._world_positions[TASSO]
	_place(PackedVector2Array([at + Vector2(NEAR_DISTANCE, 0.0), at + Vector2(-NEAR_DISTANCE, 0.0), at + Vector2(0.0, NEAR_DISTANCE * 1.5)]), FRAGILE_KIND)
	_put_hunger(_data.hunger_max * 0.5)
	_hold = -1.0
	var from: int = _log.size()
	var kills_from: int = _kills.size()
	_frozen[TASSO] = false
	squad._attack_timer[TASSO] = 0.0
	var waited: float = 0.0
	while waited < 3.0 and _kills.slice(kills_from).filter(func(k: Array) -> bool: return k[1] == TASSO).size() < 3:
		await _wait(0.05)
		waited += 0.05
	_frozen[TASSO] = true
	await _wait(0.1)
	var kills: Array = _kills.slice(kills_from).filter(func(k: Array) -> bool: return k[1] == TASSO and k[2] == null and k[3] == Horde.KILL_HIT)
	_check(group, "i graffi uccidono i 3 nemici fragili", kills.size() == 3, "%d uccisi" % kills.size())
	_check_kill_frames(group, _log.slice(from), kills, _data.hunger_per_kill, "nel frame di ogni uccisione dei graffi la fame scende di %.1f" % _data.hunger_per_kill)
	# Miasma uccide altri fragili: niente.
	var slot: int = _slot_of_move(TASSO, MIASMA)
	var technique: TechniqueData = _techniques[slot]
	await _pin_here()
	at = squad._world_positions[TASSO]
	_place(PackedVector2Array([at + Vector2(technique.attack_range * 0.5, 0.3), at + Vector2(technique.attack_range * 0.5, -0.3)]), FRAGILE_KIND)
	from = _log.size() - 1
	kills_from = _kills.size()
	var launch: Array = await _cast(slot, at, at + Vector2(technique.attack_range, 0.0))
	await _wait(0.2)
	var by_move: Array = _kills.slice(kills_from).filter(func(k: Array) -> bool: return k[1] == TASSO and k[2] == technique)
	_check(group, "Miasma uccide i 2 fragili", not launch.is_empty() and by_move.size() == 2, "%d" % by_move.size())
	_check_kill_frames(group, _log.slice(from), by_move, 0.0, "le uccisioni di Miasma non la fanno scendere")
	# Uccisi da un altro mostro (un colpo della medusa): niente.
	await _pin_here()
	at = squad._world_positions[TASSO]
	var other: Vector2 = at + Vector2(3.0, 3.0)
	_place(PackedVector2Array([other]), FRAGILE_KIND)
	await _wait(0.05)
	from = _log.size() - 1
	kills_from = _kills.size()
	_kill_one(other, MEDUSA)
	await _wait(0.1)
	var by_other: Array = _kills.slice(kills_from).filter(func(k: Array) -> bool: return k[1] == MEDUSA)
	_check(group, "la medusa uccide il fragile", by_other.size() == 1, "%d" % by_other.size())
	_check_kill_frames(group, _log.slice(from), by_other, 0.0, "i nemici uccisi dagli altri mostri non la fanno scendere")
	_hold = 0.0
	_put_hunger(0.0)
	_unpin()


# Per ogni frame dove sono morti dei nemici di kills (e per gli altri frame):
# la fame cambia di quello che sale nel frame meno per_kill per uccisione.
func _check_kill_frames(group: String, frames: Array, kills: Array, per_kill: float, what: String) -> void:
	var right: int = 0
	var killed_frames: int = 0
	for k: int in range(1, frames.size()):
		var dead: int = kills.filter(func(e: Array) -> bool: return e[0] == frames[k][0]).size()
		if dead > 0:
			killed_frames += 1
		var expected: float = clampf(frames[k - 1][2] + _data.hunger_per_second * frames[k][1] - per_kill * dead, 0.0, _data.hunger_max)
		if absf(frames[k][2] - expected) <= HUNGER_TOLERANCE:
			right += 1
	_check(group, what, frames.size() > 2 and killed_frames >= 1 and right == frames.size() - 1, "%d frame giusti su %d, %d con uccisioni" % [right, frames.size() - 1, killed_frames])


# --- 5. Chomp e Third Eye ---------------------------------------------------------------

func _test_chomp_and_eye() -> void:
	var group: String = "Chomp e Third Eye"
	_current = group
	var slot: int = _slot_of_move(TASSO, CHOMP)
	var technique: TechniqueData = _techniques[slot]
	# Chomp morde un nemico: la fame cala di hunger_relief_per_hit.
	_kill_all()
	await _pin_here()
	var at: Vector2 = squad._world_positions[TASSO]
	_place(PackedVector2Array([at + Vector2(NEAR_DISTANCE, 0.0)]))
	_put_hunger(_data.hunger_max * 0.6)
	_hold = -1.0
	await _wait(0.1)
	var launch: Array = await _cast(slot, at, at + Vector2(technique.attack_range, 0.0))
	await _wait(0.1)
	var hit: Array = _hits.filter(func(h: Array) -> bool: return not launch.is_empty() and h[0] == launch[0] and (h[4] as AttackInfo).technique == technique)
	var change: float = _change_around(launch[0]) if not launch.is_empty() else 0.0
	_check(group, "Chomp morde un nemico e la fame cala di %.1f" % technique.hunger_relief_per_hit, hit.size() == 1 and absf(change + technique.hunger_relief_per_hit) <= HUNGER_TOLERANCE, "cambiata di %.3f" % change)
	# Chomp a vuoto: niente.
	_kill_all()
	await _wait(0.1)
	await _pin_here()
	at = squad._world_positions[TASSO]
	_put_hunger(_data.hunger_max * 0.6)
	await _wait(0.1)
	launch = await _cast(slot, at, at + Vector2(technique.attack_range, 0.0))
	await _wait(0.1)
	change = _change_around(launch[0]) if not launch.is_empty() else -1.0
	_check(group, "Chomp a vuoto non la cala", not launch.is_empty() and absf(change) <= HUNGER_TOLERANCE, "cambiata di %.3f" % change)
	# Third Eye: la fa salire di colpo.
	var eye: int = _slot_of_move(TASSO, THIRD_EYE)
	var eye_move: TechniqueData = _techniques[eye]
	_put_hunger(_data.hunger_max * 0.2)
	await _wait(0.1)
	launch = await _cast(eye, at, at + Vector2(eye_move.attack_range, 0.0))
	await _wait(0.1)
	change = _change_around(launch[0]) if not launch.is_empty() else 0.0
	_check(group, "Third Eye la fa salire di %.0f" % eye_move.hunger_gain, not launch.is_empty() and absf(change - eye_move.hunger_gain) <= HUNGER_TOLERANCE, "cambiata di %.3f" % change)
	_hold = 0.0
	_put_hunger(0.0)
	_unpin()


# --- 6. Ravage la sazia (stadio 2) -------------------------------------------------------

func _test_ravage() -> void:
	var group: String = "Ravage"
	_current = group
	var slot: int = _slot_of_move(TASSO, RAVAGE)
	_check(group, "allo stadio 2 il tasso ha Ravage", slot != -1, _moves_text(TASSO))
	if slot == -1:
		return
	var technique: TechniqueData = _techniques[slot]
	var row: MoveEntry = _goal_row(MoveEntry.Goal.SATED_AT_MAX)
	var real_count: int = row.goal_count
	var goal: MoveEntry.Goal = MoveEntry.Goal.SATED_AT_MAX
	var base: int = moves.goal_count(TASSO, goal)
	row.goal_count = base + GOAL_IN_TEST
	for share: float in SHARES:
		var expected: float = 1.0 + technique.hunger_sate_damage_bonus * share
		_kill_all()
		await _pin_here()
		var at: Vector2 = squad._world_positions[TASSO]
		_place(PackedVector2Array([at + Vector2(technique.attack_range * 0.5, 0.0)]))
		_put_hunger(_data.hunger_max * share)
		_hold = -1.0
		var sated_from: int = _sated.size()
		var launch: Array = await _cast(slot, at, at + Vector2(technique.attack_range, 0.0))
		await _wait(0.05)
		var used: Array = _empowered.filter(func(u: Array) -> bool: return not launch.is_empty() and u[0] == launch[0] and u[1] == slot)
		var hit: Array = _hits.filter(func(h: Array) -> bool: return not launch.is_empty() and h[0] == launch[0] and (h[4] as AttackInfo).technique == technique)
		_check(group, "a fame %.0f%%: danno x%.1f (%.1f)" % [share * 100.0, expected, technique.damage * expected], used.size() == 1 and _near(used[0][2], expected) and hit.size() == 1 and _near((hit[0][4] as AttackInfo).damage, technique.damage * expected), "%s, %d colpi" % [str(used), hit.size()])
		# Dopo il lancio, nello stesso frame, sale appena col tempo del frame.
		var after: float = _hunger_at(launch[0]) if not launch.is_empty() else -1.0
		_check(group, "a fame %.0f%%: poi la fame è a zero" % (share * 100.0), after >= 0.0 and after <= _data.hunger_per_second * 0.05, "%.4f" % after)
		var sated: int = _sated.size() - sated_from
		_check(group, "a fame %.0f%%: %s" % [share * 100.0, "saziata dal massimo, conta per Wither" if share >= 1.0 else "non conta per Wither"], sated == (1 if share >= 1.0 else 0) and moves.goal_count(TASSO, goal) == base + (1 if share >= 1.0 else 0), "segnali %d, conto %d" % [sated, moves.goal_count(TASSO, goal)])
	var text: String = "%s %d/%d → %s" % [MovesSystem.GOAL_WORDS[goal], base + 1, base + GOAL_IN_TEST, row.planned_name]
	_check(group, "l'HUD mostra \"%s\"" % text, hud.shown_goal(TASSO) == text, "HUD: \"%s\"" % hud.shown_goal(TASSO))
	# Ancora una volta dal massimo: obiettivo raggiunto (Wither ha il suo file
	# dal passo M28: va in attesa della pausa).
	var goals_from: int = _goals.size()
	await _pin_here()
	var spot: Vector2 = squad._world_positions[TASSO]
	_put_hunger(_data.hunger_max)
	await _cast(slot, spot, spot + Vector2(technique.attack_range, 0.0))
	await _wait(0.05)
	var reached: Array = _goals.slice(goals_from).filter(func(g: Array) -> bool: return g[0] == TASSO and g[1] == row)
	_check(group, "obiettivo raggiunto (%d), una volta; Wither (col suo file dal passo M28) va in attesa della pausa, una volta" % (base + GOAL_IN_TEST), reached.size() == 1 and moves.goal_count(TASSO, goal) == base + GOAL_IN_TEST and row.move != null and moves.pending_moves(TASSO).size() == 1 and moves.pending_moves(TASSO)[0] == row.move, "raggiunti %d, conto %d, in attesa %d" % [reached.size(), moves.goal_count(TASSO, goal), moves.pending_moves(TASSO).size()])
	_check(group, "gli altri due non lo contano", moves.goal_count(MEDUSA, goal) == 0 and moves.goal_count(COLIBRI, goal) == 0, "")
	row.goal_count = real_count
	_hold = 0.0
	_put_hunger(0.0)
	_kill_all()
	_unpin()
	await _wait(0.1)


# --- 7. Bava corrotta ------------------------------------------------------------------

func _test_drool() -> void:
	var p: PassiveData = _data.stages[1].passives[1]
	var group: String = p.display_name
	_current = group
	_check(group, "la passiva: molto affamato, i graffi corrompono x%.0f" % p.multiplier, p.effect == PassiveData.Effect.CORRUPT_DROOL and p.multiplier > 1.0, "")
	squad.set_passive(TASSO, p)
	var lasts: float = corruption.state_seconds * p.multiplier
	var threshold: float = _data.hunger_max * _data.hunger_hunt_share
	for hungry: bool in [false, true]:
		_kill_all()
		await _pin_here()
		var at: Vector2 = squad._world_positions[TASSO]
		var point: Vector2 = at + Vector2(NEAR_DISTANCE, 0.0)
		_place(PackedVector2Array([point]))
		_put_hunger(threshold if hungry else threshold - 0.1)
		var claw: Array = await _one_claw()
		await _wait(0.05)
		var k: int = _index_at(point)
		var corrupted: bool = k != -1 and horde.status_of(k) & Horde.STATUS_CORRUPTED != 0
		if hungry:
			var left: float = horde._corrupt_left[k] if k != -1 else 0.0
			_check(group, "alla soglia (%.0f) il graffio corrompe per %.0f s" % [threshold, lasts], not claw.is_empty() and is_equal_approx((claw[4] as AttackInfo).corrupt_seconds, lasts) and corrupted and left <= lasts and left >= lasts - 0.3, "restano %.2f s" % left)
		else:
			_check(group, "appena sotto la soglia il graffio non corrompe", not claw.is_empty() and (claw[4] as AttackInfo).corrupt_seconds == 0.0 and not corrupted and k != -1, "")
	# Senza la passiva: alla soglia niente.
	squad.set_passive(TASSO, null)
	_kill_all()
	await _pin_here()
	var spot: Vector2 = squad._world_positions[TASSO] + Vector2(NEAR_DISTANCE, 0.0)
	_place(PackedVector2Array([spot]))
	_put_hunger(_data.hunger_max)
	var plain: Array = await _one_claw()
	_check(group, "senza la passiva, a fame piena il graffio non corrompe", not plain.is_empty() and (plain[4] as AttackInfo).corrupt_seconds == 0.0, "")
	_put_hunger(0.0)
	_kill_all()
	_unpin()
	await _wait(0.1)


# --- 8. La caccia ---------------------------------------------------------------------

func _test_hunt() -> void:
	var group: String = "caccia"
	_current = group
	_kill_all()
	_unpin()
	await _wait(0.2)
	# Il bordo del Campo (dal domatore) e il nemico lontano, fuori dal Campo.
	var reach: float = 0.0
	for corner: Vector2 in squad._field:
		reach = maxf(reach, absf(corner.x))
	var tamer_at: Vector2 = _tamer_pos()
	var far: Vector2 = tamer_at + Vector2(reach * FAR_FACTOR, 0.0)
	var near: Vector2 = squad._world_positions[TASSO] + Vector2(0.0, 2.0)
	_place(PackedVector2Array([far, near]))
	_corrupt(near)
	await _wait(0.05)
	var near_index: int = _index_at(near)
	_check(group, "prima: il nemico vicino è corrotto, quello lontano no", near_index != -1 and horde.status_of(near_index) & Horde.STATUS_CORRUPTED != 0 and _index_at(far) != -1 and horde.status_of(_index_at(far)) & Horde.STATUS_CORRUPTED == 0, "")
	# Appena sotto la soglia: resta nel Campo, non insegue.
	var threshold: float = _data.hunger_max * _data.hunger_hunt_share
	_put_hunger(threshold - 0.1)
	var hunters_from: int = _hunters.size()
	var from: int = _log.size()
	await _wait(1.5)
	var calm: Array = _log.slice(from)
	var widest: float = 0.0
	for e: Array in calm:
		widest = maxf(widest, absf((e[3] as Vector2).x - tamer_at.x))
	_check(group, "appena sotto la soglia non insegue e resta nel Campo", not calm.any(func(e: Array) -> bool: return e[4]) and _hunters.size() == hunters_from and widest <= reach + 0.1, "il più lontano a %.2f (bordo %.2f)" % [widest, reach])
	# Alla soglia: insegue il non corrotto (quello lontano), non il corrotto vicino.
	_put_hunger(threshold)
	var targets_from: int = _targets.size()
	from = _log.size()
	var stop: float = _data.base_attack_range * squad._stat_multiplier(TASSO, MonsterData.Stat.REACH) * Squad.HUNT_STOP_SHARE
	var waited: float = 0.0
	while waited < WAIT_LIMIT and squad._world_positions[TASSO].distance_to(far) > stop + SAME_POINT:
		await _wait(0.05)
		waited += 0.05
	await _wait(0.5)
	var hunt: Array = _log.slice(from)
	var targets: Array = _targets.slice(targets_from).filter(func(t: Array) -> bool: return t[1] == TASSO)
	_check(group, "alla soglia (%.0f) insegue: la squadra lo dice all'orda" % threshold, squad.is_hunting(TASSO) and _hunters.size() > hunters_from and (_hunters[hunters_from][1] as PackedInt32Array) == PackedInt32Array([TASSO]), "%d messaggi" % (_hunters.size() - hunters_from))
	_check(group, "l'orda gli indica il nemico non corrotto lontano, non quello corrotto vicino", targets.size() > 5 and targets.all(func(t: Array) -> bool: return (t[2] as Vector2).distance_to(far) < SAME_POINT), "%d risposte" % targets.size())
	var speed: float = squad._move_speed(TASSO) * (1.0 + _data.hunger_hunt_speed_bonus)
	var right: int = 0
	var steps: int = 0
	for k: int in range(2, hunt.size()):
		var step: float = (hunt[k][3] as Vector2).distance_to(hunt[k - 1][3])
		var left: float = (hunt[k - 1][3] as Vector2).distance_to(far) - stop
		if left > speed * hunt[k][1] * 1.5:
			steps += 1
			if absf(step - speed * hunt[k][1]) <= STEP_TOLERANCE * speed * hunt[k][1] + 0.001:
				right += 1
	_check(group, "corre verso di lui a %.1f al secondo (x%.1f della sua velocità)" % [speed, 1.0 + _data.hunger_hunt_speed_bonus], steps > 10 and right == steps, "%d passi giusti su %d" % [right, steps])
	var final: Vector2 = squad._world_positions[TASSO]
	_check(group, "si ferma a tiro dei graffi (%.2f), fuori dal Campo" % stop, absf(final.distance_to(far) - stop) <= SAME_POINT and absf(final.x - tamer_at.x) > reach, "a %.2f dal bersaglio, %.2f dal domatore" % [final.distance_to(far), absf(final.x - tamer_at.x)])
	# Il bagliore pulsa mentre insegue.
	var glow: MeshInstance3D = squad._hunger_glows[TASSO]
	var sizes: Array[float] = []
	for n: int in 8:
		await _wait(0.05)
		sizes.append(glow.scale.x if glow != null else 0.0)
	_check(group, "il bagliore sugli occhi pulsa mentre insegue", glow != null and glow.visible and sizes.max() - sizes.min() > 0.02, "da %.3f a %.3f" % [sizes.min(), sizes.max()])
	# Nessun non corrotto: torna verso il Campo.
	_corrupt(far)
	from = _log.size()
	await _wait(1.0)
	var back: Array = _log.slice(from)
	var last_targets: Array = _targets.filter(func(t: Array) -> bool: return t[1] == TASSO and t[0] >= back[1][0])
	var closer: float = absf((back[0][3] as Vector2).x - tamer_at.x) - absf((back.back()[3] as Vector2).x - tamer_at.x)
	_check(group, "se sono tutti corrotti l'orda non indica nessuno e il tasso torna verso il Campo", not last_targets.is_empty() and last_targets.all(func(t: Array) -> bool: return not (t[2] as Vector2).is_finite()) and closer > 1.0 and squad.is_hunting(TASSO), "%.2f più vicino" % closer)
	# Sopra la calma resta a caccia; sotto smette, e l'orda smette di rispondere.
	_put_hunger(_data.hunger_max * _data.hunger_calm_share + 0.1)
	await _wait(0.2)
	_check(group, "sopra la soglia di calma (%.0f) continua" % (_data.hunger_max * _data.hunger_calm_share), squad.is_hunting(TASSO), "")
	hunters_from = _hunters.size()
	_put_hunger(_data.hunger_max * _data.hunger_calm_share - 0.1)
	await _wait(0.3)
	targets_from = _targets.size()
	await _wait(0.3)
	var after: Array = _hunters.slice(hunters_from)
	_check(group, "sotto la soglia di calma smette: un ultimo messaggio vuoto all'orda, poi più niente", not squad.is_hunting(TASSO) and after.size() == 1 and (after[0][1] as PackedInt32Array).is_empty() and _targets.size() == targets_from, "%d messaggi, %d risposte" % [after.size(), _targets.size() - targets_from])
	_put_hunger(0.0)
	_kill_all()
	await _wait(0.1)


# --- 9. Come si vede ------------------------------------------------------------------

func _test_looks(stage: int) -> void:
	var group: String = "come si vede (stadio %d)" % (stage + 1)
	_current = group
	var point: Vector2 = _data.stages[stage].hunger_glow_point
	# Fermo: lo sprite non si gira mentre si guarda dove sta il bagliore.
	await _pin_here()
	_put_hunger(0.0)
	await _wait(0.1)
	var glow: MeshInstance3D = squad._hunger_glows[TASSO]
	_check(group, "il punto degli occhi c'è; a fame zero (sotto il %.0f%%) il bagliore è spento" % (Squad.HUNGER_GLOW_MIN_SHARE * 100.0), point != Vector2.ZERO and glow != null and not glow.visible, "")
	_put_hunger(_data.hunger_max * 0.5)
	await _wait(0.1)
	var half_scale: float = glow.scale.x if glow != null else 0.0
	var half_alpha: float = (glow.material_override as StandardMaterial3D).albedo_color.a if glow != null else 0.0
	_put_hunger(_data.hunger_max)
	await _wait(0.1)
	var full_scale: float = glow.scale.x if glow != null else 0.0
	var full_alpha: float = (glow.material_override as StandardMaterial3D).albedo_color.a if glow != null else 0.0
	var color: Color = (glow.material_override as StandardMaterial3D).albedo_color if glow != null else Color.BLACK
	_check(group, "con più fame è più grande e più acceso, del colore della Corruzione", glow != null and glow.visible and full_scale > half_scale and full_alpha > half_alpha and is_equal_approx(color.r, corruption.color.r) and is_equal_approx(color.b, corruption.color.b), "x%.2f → x%.2f, %.2f → %.2f" % [half_scale, full_scale, half_alpha, full_alpha])
	var sprite: Sprite3D = squad._view_sprites[TASSO]
	var texture: Texture2D = sprite.texture
	var side: Vector2 = Vector2(texture.get_width(), texture.get_height()) * sprite.pixel_size
	var x: float = (point.x - 0.5) * side.x * (-1.0 if sprite.flip_h else 1.0)
	_check(group, "sta sugli occhi del disegno di questo stadio", glow != null and glow.get_parent() == sprite and absf(glow.position.x - x) < 0.01 and absf(glow.position.y - (1.0 - point.y) * side.y) < 0.01, "x %.3f (atteso %.3f), y %.3f" % [glow.position.x if glow != null else 0.0, x, glow.position.y if glow != null else 0.0])
	_put_hunger(0.0)
	await _wait(0.1)
	_unpin()


# --- Evoluzione ---------------------------------------------------------------------

func _evolve(stage: int) -> void:
	_current = "evoluzione"
	_unpin()
	await _wait_free()
	squad.on_stage_change_requested(TASSO, stage, null)
	await _wait(0.3)
	if stage == 1:
		var full: Array[TechniqueData] = [THIRD_EYE, CHOMP, MIASMA, RAVAGE]
		_check("evoluzione", "allo stadio 2 arriva Ravage nel quarto posto (%s)" % _names_of(full), _has_moves(TASSO, full), _moves_text(TASSO))


# --- Per guardare ----------------------------------------------------------------------

func _show_pose() -> void:
	await _wait(0.5)
	await _evolve(1)
	var slot: int = _slot_of_move(TASSO, RAVAGE)
	if _pose == 1:
		_current = "posa: la fame sale, poi la caccia"
		_frozen[TASSO] = false
		while true:
			_kill_all()
			_put_hunger(0.0)
			_hold = -1.0
			var reach: float = 0.0
			for corner: Vector2 in squad._field:
				reach = maxf(reach, absf(corner.x))
			var side: float = 1.0 if randf() < 0.5 else -1.0
			# Appena fuori dal Campo, ancora a schermo.
			_place(PackedVector2Array([_tamer_pos() + Vector2(side * reach * POSE_FAR_FACTOR, 1.0), _tamer_pos() + Vector2(side * reach * POSE_FAR_FACTOR, -1.0)]))
			# Più in fretta, per guardare: la fame va alla soglia in pochi secondi.
			_put_hunger(_data.hunger_max * _data.hunger_hunt_share - 1.5)
			await _wait(8.0)
	else:
		_current = "posa: Ravage a fame piena"
		while true:
			_kill_all()
			await _pin_here()
			var at: Vector2 = squad._world_positions[TASSO]
			_place(PackedVector2Array([at + Vector2(2.0, 0.6), at + Vector2(2.5, -0.5), at + Vector2(3.2, 0.1)]))
			_put_hunger(_data.hunger_max)
			await _wait(0.6)
			await _cast(slot, at, at + Vector2(_techniques[slot].attack_range, 0.0))
			await _wait(2.0)


# --- Segnali registrati --------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


# --- Aiuti -----------------------------------------------------------------------

func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _goal_row(goal: MoveEntry.Goal) -> MoveEntry:
	for entry: MoveEntry in _data.goal_moves:
		if entry.goal == goal:
			return entry
	return null


func _tamer_pos() -> Vector2:
	return Vector2(tamer.global_position.x, tamer.global_position.z)


# La fame va subito a value (anche per quello che succede in questo frame) e
# la prova la tiene lì, se la teneva.
func _put_hunger(value: float) -> void:
	if _hold >= 0.0:
		_hold = value
	squad._set_hunger(TASSO, value)


# La fame registrata alla fine del frame frame (-1 se non c'è).
func _hunger_at(frame: int) -> float:
	for e: Array in _log:
		if e[0] == frame:
			return e[2]
	return -1.0


# Di quanto è cambiata la fame attorno al frame frame (dalla fine del frame
# prima a tre frame dopo), tolto quello che è salita col tempo: quello che
# hanno fatto il lancio e i suoi colpi.
func _change_around(frame: int) -> float:
	var before: float = _hunger_at(frame - 1)
	var after: float = _hunger_at(frame + 3)
	if before < 0.0 or after < 0.0:
		return INF
	var grown: float = 0.0
	for e: Array in _log:
		if e[0] >= frame and e[0] <= frame + 3:
			grown += _data.hunger_per_second * e[1]
	return after - before - grown


# Il tasso fermo dov'è adesso (dopo che ha finito di lanciare).
func _pin_here() -> void:
	await _wait_free()
	_pinned = true
	squad._held[TASSO] = 1
	squad._hold_position[TASSO] = squad._world_positions[TASSO]
	await _wait(0.05)


func _unpin() -> void:
	if _pinned:
		_pinned = false
		squad._held[TASSO] = 0


# Lascia partire un solo graffio del tasso: risponde [frame, forma, a,
# misura, colpo] (vuoto se non parte).
func _one_claw() -> Array:
	var from: int = _claws.size()
	_frozen[TASSO] = false
	squad._attack_timer[TASSO] = 0.0
	var waited: float = 0.0
	while _claws.size() == from and waited < 2.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	_frozen[TASSO] = true
	squad._attack_timer[TASSO] = INF
	squad._hits_left[TASSO] = 0
	return _claws[from] if _claws.size() > from else []


# Lancio pronto subito: in coda a Focus chiuso, parte al prossimo giro della
# squadra. Risponde [frame, origine, a, b, fame al lancio] (vuoto se non parte).
func _cast(slot: int, a: Vector2, b: Vector2) -> Array:
	var pinned: bool = _pinned
	_pinned = false
	squad._held[TASSO] = 0
	squad._cooldown_left[slot] = 0.0
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, a, b)
	var waited: float = 0.0
	while not _launches.has(slot) and waited < 3.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	await get_tree().process_frame
	if pinned:
		await _pin_here()
	return _launches.get(slot, [])


# Mette nemici di prova nei punti dati, inchiodati (non si muovono).
func _place(points: PackedVector2Array, kind: int = PLAIN_KIND) -> void:
	var first: int = horde._count
	horde.spawn(points.size(), kind)
	for k: int in points.size():
		var i: int = first + k
		horde._pos[i] = points[k]
		horde._knock[i] = Vector2.ZERO
		horde._pin_left[i] = INF


# Il corrotto (lo stato, a lungo) sul nemico in point: un colpo senza danno né autore.
func _corrupt(point: Vector2) -> void:
	var taint: AttackInfo = AttackInfo.new(0.0, null, false)
	taint.leaves_mark = false
	taint.single_target = true
	taint.corrupt_seconds = 1000.0
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, point, point, 0.05, taint)


# Il nemico vivo in point (-1 se non c'è; dai dati dell'orda: solo la prova).
func _index_at(point: Vector2) -> int:
	for k: int in horde._count:
		if horde._hp[k] > 0.0 and horde._pos[k].distance_to(point) < SAME_POINT:
			return k
	return -1


# Uccide il nemico in point (uno solo), con un colpo di source che non lascia segni.
func _kill_one(point: Vector2, source: int) -> void:
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	kill.single_target = true
	kill.source = source
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, point, point, 0.05, kill)


# Toglie tutti i nemici (un colpo enorme senza autore attorno al domatore).
func _kill_all() -> void:
	var at: Vector2 = _tamer_pos()
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 1000.0, kill)


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= NUMBER_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


# Aspetta che il tasso non abbia tecniche in coda (non conta il fermo della prova).
func _wait_free() -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT and squad._queue_slots.size() > 0:
		await get_tree().process_frame
		waited += get_process_delta_time()


func _slot_of_move(m: int, move: TechniqueData) -> int:
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m and _techniques[slot].source_file() == move:
			return slot
	return -1


func _has_moves(m: int, expected: Array[TechniqueData]) -> bool:
	var list: Array[TechniqueData] = []
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m:
			list.append(_techniques[slot].source_file())
	return list == expected


func _moves_text(m: int) -> String:
	var names: PackedStringArray = PackedStringArray()
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m:
			names.append(_techniques[slot].display_name)
	return ", ".join(names) if not names.is_empty() else "nessuna"


func _names_of(expected: Array[TechniqueData]) -> String:
	var names: PackedStringArray = PackedStringArray()
	for move: TechniqueData in expected:
		names.append(move.display_name)
	return ", ".join(names)
