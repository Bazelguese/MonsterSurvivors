extends CanvasLayer
## Scena di prova del passo M15 del piano delle mosse: la tartaruga, l'esca e
## "all'amo". Squadra: la tartaruga e il colibrì (fermo: i suoi attacchi base
## non partono). La tartaruga parte con le sue firme (Bear Trap, Clamp Down) e
## con Caltrops e Can Opener (set_start_moves).
## Controlla:
## 1. i dati: Bear Trap mette all'amo e scatta più forte su chi lo è, rompe
##    l'armatura (niente sanguinamento); Clamp Down fa danno enorme su chi è
##    all'amo e non più il doppio su chi è a terra; Caltrops (trappola di
##    catalogo) non mette all'amo; la passiva Esca nelle tagliole al posto di
##    Carica e tagliola; l'obiettivo "all'amo morsi da Clamp Down" si conta;
##    le righe della lista del Focus;
## 2. Bear Trap su un nemico: lo inchioda, gli rompe l'armatura e lo mette
##    all'amo (per i secondi della mossa, poi passa), e lo shader lo sa
##    (la tessera arancione sotto i piedi);
## 3. Bear Trap su chi è già all'amo: scatta più forte (e non conta per
##    l'obiettivo, che è di Clamp Down);
## 4. Clamp Down su due nemici nel suo cono, uno all'amo e uno no: enorme sul
##    primo, normale sul secondo; conta un morso per l'obiettivo e l'HUD lo dice;
## 5. Caltrops non mette all'amo;
## 6. stadio 3, la Luce esca: chi è tirato è all'amo (chi è fuori dal raggio
##    no), lo resta finché la luce lo tira e per lure_hook_seconds dopo; Clamp
##    Down su di lui è enorme e con questo morso l'obiettivo è raggiunto (soglia
##    abbassata solo qui): Coup de Grâce (che ha il suo file dal passo M27) va
##    in attesa della prossima pausa.
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Tartaruga all'amo: tutto come previsto (N controlli)." oppure cosa non va.
## Con -- --quit-at-end si chiude da sola.
##
## Niente al caso: nessun nemico arriva da solo; la prova li mette lei dove
## servono (inchiodati, tranne quello tirato dalla Luce esca), toglie gli
## altri, e tiene fermi gli attacchi base dei due mostri.
##
## -- --pose=1: niente prove, la tartaruga allo stadio 3 con la Luce esca
## accesa fra i nemici (la tessera arancione di chi è all'amo) e Clamp Down
## su di loro, ripetuti, per guardarla.

const TARTARUGA: int = 0
const COLIBRI: int = 1
const BEAR_TRAP: TechniqueData = preload("res://data/moves/signatures/bear_trap.tres")
const CLAMP_DOWN: TechniqueData = preload("res://data/moves/signatures/clamp_down.tres")
const CALTROPS: TechniqueData = preload("res://data/moves/metal/caltrops.tres")
const CAN_OPENER: TechniqueData = preload("res://data/moves/metal/can_opener.tres")
## Tolleranza relativa sui numeri; tolleranza sui tempi (secondi di gioco).
const NUMBER_TOLERANCE: float = 0.01
const TIME_TOLERANCE: float = 0.15
## Un punto "è lì" se dista meno di tanto (unità).
const SAME_POINT: float = 0.05
## Per quanti secondi di gioco aspettare al massimo un evento.
const WAIT_LIMIT: float = 5.0
## Gli HP del domatore durante le prove.
const TAMER_HP: int = 100000
## Un colpo che uccide di sicuro (nessun autore).
const KILL_DAMAGE: float = 100000000.0
## Per tenere spenta la Luce esca finché non la si prova (secondi di cammino).
const LURE_OFF: float = 1000.0
## La soglia dell'obiettivo "all'amo morsi da Clamp Down", abbassata solo in
## questa prova (nei dati è 50).
const GOAL_TEST: int = 2
## Dove si mettono i nemici: le tagliole a tanto dalla tartaruga, distanti
## fra loro tanto; nel cono di Clamp Down a questa quota della gittata, di
## tanti gradi a destra e a sinistra della mira.
const TRAP_DISTANCE: float = 2.0
const TRAP_GAP: float = 3.0
const CONE_SHARE: float = 0.6
const CONE_SPREAD_DEGREES: float = 22.0
## Luce esca: il nemico dentro il raggio a questa quota del raggio, quello
## fuori a tanto oltre il raggio.
const LURE_INSIDE: float = 0.5
const LURE_OUTSIDE_GAP: float = 2.0

static var _quit_at_end: bool = false
static var _pose: int = 0

## Tartaruga, colibrì.
@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var tamer: Tamer
@export var evolution: EvolutionSystem
@export var moves: MovesSystem
@export var hud: Hud

var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _data: MonsterData
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _time: float = 0.0
var _label: Label
var _current: String = ""
var _offered: bool = false
# Attacchi base fermi (la prova sposta in avanti il loro prossimo colpo).
var _attacks_frozen: bool = true
# La riga dell'obiettivo dei morsi all'amo (la soglia si abbassa qui).
var _goal_entry: MoveEntry

# Quello che si registra mentre si prova (frame = Engine.get_process_frames()).
var _launches: Dictionary = {}  # slot -> [tempo, origine, a, b, frame]
var _areas: Array = []  # dal combattimento: [frame, forma, a, b, misura, colpo]
var _traps_sprung: Array = []  # [frame, punto]
var _hooked: Array = []  # dall'orda: [frame, quanti, autore, tecnica]
var _trapped: Array = []  # dall'orda: [frame, quanti, autore]
var _lures: Array = []  # [frame, accesa, centro, raggio]
var _goals: Array = []  # [frame, mostro, riga]
var _reported: Array = []  # [frame, punto, danno]


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_data = squad_members[TARTARUGA]
	for entry: MoveEntry in _data.goal_moves:
		if entry.goal == MoveEntry.Goal.HOOKED_CLAMP_BITES:
			_goal_entry = entry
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
		_launches[slot] = [_time, origin, a, b, Engine.get_process_frames()])
	squad.lure_changed.connect(func(monster: int, active: bool, center: Vector2, radius: float, _speed: float, _seconds: float, _color: Color) -> void:
		if monster == TARTARUGA:
			_lures.append([Engine.get_process_frames(), active, center, radius]))
	combat.area_damage_requested.connect(func(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
		_areas.append([Engine.get_process_frames(), shape, a, b, size, attack]))
	combat.trap_sprung.connect(func(point: Vector2) -> void: _traps_sprung.append([Engine.get_process_frames(), point]))
	horde.hooked_struck.connect(func(count: int, source: int, technique: TechniqueData) -> void:
		_hooked.append([Engine.get_process_frames(), count, source, technique]))
	horde.enemies_trapped.connect(func(count: int, source: int) -> void: _trapped.append([Engine.get_process_frames(), count, source]))
	horde.enemies_hit.connect(_on_enemies_hit)
	moves.goal_reached.connect(func(monster: int, entry: MoveEntry) -> void: _goals.append([Engine.get_process_frames(), monster, entry]))
	evolution.evolution_offered.connect(func(_monster: int, _monster_data: MonsterData, _from: int, _to: int, _how: String) -> void: _offered = true)
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	squad.set_start_moves(TARTARUGA, [CALTROPS, CAN_OPENER] as Array[TechniqueData])
	squad.on_squad_chosen(squad_members)
	if _pose > 0:
		_show_pose.call_deferred()
	else:
		_run.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	if _attacks_frozen and squad._attack_timer.size() == squad_members.size():
		for m: int in squad_members.size():
			squad._attack_timer[m] = INF
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)
	_label.text = "Tartaruga: l'esca e \"all'amo\"\n%s\n%s" % [_current, moves.goal_text(TARTARUGA)]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Tartaruga all'amo: squadra %s, %s." % [_data.name_at(0), squad_members[COLIBRI].name_at(0)])
	await _wait(1.0)
	_test_data()
	if _goal_entry == null:
		_report()
		return
	_goal_entry.goal_count = GOAL_TEST
	await _test_bear_trap()
	await _test_bear_trap_on_hooked()
	await _test_clamp_down()
	await _test_caltrops()
	await _test_hook_ends()
	await _test_lure()
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Tartaruga all'amo: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Tartaruga all'amo: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_current = "finito: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()


# --- 1. I dati -------------------------------------------------------------------

func _test_data() -> void:
	var group: String = "dati"
	_current = group
	_check(group, "Bear Trap mette all'amo (%.0f s) e scatta più forte su chi lo è (x%.1f)" % [BEAR_TRAP.hook_seconds, BEAR_TRAP.hooked_damage_multiplier], BEAR_TRAP.hook_seconds > 0.0 and BEAR_TRAP.hooked_damage_multiplier > 1.0, "")
	_check(group, "Bear Trap rompe l'armatura (lo stato del Metallo), niente sanguinamento", BEAR_TRAP.element_state() == TypeData.ElementState.ARMOR_BROKEN and BEAR_TRAP.leaves_element_state and not "bleed_damage_per_second" in BEAR_TRAP, "stato %d" % BEAR_TRAP.element_state())
	_check(group, "Clamp Down: danno enorme su chi è all'amo (x%.1f, più di Bear Trap), non mette all'amo" % CLAMP_DOWN.hooked_damage_multiplier, CLAMP_DOWN.hooked_damage_multiplier > BEAR_TRAP.hooked_damage_multiplier and CLAMP_DOWN.hook_seconds == 0.0, "")
	_check(group, "Clamp Down non fa più il doppio su chi è a terra", is_equal_approx(CLAMP_DOWN.downed_damage_multiplier, 1.0), "x%.1f" % CLAMP_DOWN.downed_damage_multiplier)
	_check(group, "Caltrops (trappola di catalogo) e Can Opener non mettono all'amo", CALTROPS.hook_seconds == 0.0 and CAN_OPENER.hook_seconds == 0.0 and is_equal_approx(CALTROPS.hooked_damage_multiplier, 1.0), "")
	var lure: PassiveData = _data.stages[1].passives[0]
	_check(group, "stadio 2: Esca nelle tagliole al posto di Carica e tagliola (attira entro %.1f)" % lure.radius, lure.display_name == "Esca nelle tagliole" and lure.effect == PassiveData.Effect.TRAP_LURE and lure.radius > 0.0, lure.display_name)
	_check(group, "l'obiettivo \"%d %s\" → %s si conta, coi morsi di Clamp Down (Coup de Grâce ha il suo file dal passo M27)" % [_goal_entry.goal_count if _goal_entry != null else 0, _goal_entry.goal_text if _goal_entry != null else "?", _goal_entry.planned_name if _goal_entry != null else "?"], _goal_entry != null and MovesSystem.COUNTED_GOALS.has(MoveEntry.Goal.HOOKED_CLAMP_BITES) and _goal_entry.goal_techniques == ([CLAMP_DOWN] as Array[TechniqueData]) and _goal_entry.planned_name == "Coup de Grâce" and _goal_entry.exists(), "")
	_check(group, "la Luce esca mette all'amo per %.1f s dopo la luce" % horde.states_config.lure_hook_seconds, horde.states_config.lure_hook_seconds > 0.0, "")
	var trap_text: String = TechniqueInfo.describe(BEAR_TRAP)
	var clamp_text: String = TechniqueInfo.describe(CLAMP_DOWN)
	_check(group, "la lista del Focus le descrive: \"%s\" / \"%s\"" % [trap_text, clamp_text], trap_text.contains("mette all'amo") and trap_text.contains("su chi è all'amo") and clamp_text.contains("x%s su chi è all'amo" % TechniqueInfo._number(CLAMP_DOWN.hooked_damage_multiplier)) and not TechniqueInfo.describe(CALTROPS).contains("amo"), "")


# --- 2. Bear Trap su un nemico ---------------------------------------------------

# Un nemico fermo a tiro: la tagliola posata su di lui scatta subito.
func _test_bear_trap() -> void:
	var group: String = "Bear Trap"
	_current = group
	var slot: int = _slot_of_move(TARTARUGA, BEAR_TRAP)
	if slot == -1:
		_check(group, "la tartaruga ce l'ha", false, _moves_text(TARTARUGA))
		return
	await _clear()
	var spot: Vector2 = _turtle_world() + _away_from_tamer() * TRAP_DISTANCE
	var i: int = _place([spot])[0]
	var launch: Array = await _cast_at(slot, spot, spot)
	await _wait(0.2)
	var catches: Array = _areas.filter(func(h: Array) -> bool: return not launch.is_empty() and h[0] >= launch[4] and (h[5] as AttackInfo).technique == _techniques[slot] and (h[2] as Vector2).distance_to(spot) < SAME_POINT)
	if catches.size() != 1:
		_check(group, "la tagliola scatta sul nemico", false, "%d colpi" % catches.size())
		return
	var frame: int = catches[0][0]
	var attack: AttackInfo = catches[0][5]
	var technique: TechniqueData = _techniques[slot]
	_check(group, "scatta sul nemico: un colpo solo, che lo inchioda e lo mette all'amo per %.0f s" % technique.hook_seconds, attack.single_target and attack.pin_seconds > 0.0 and _near(attack.hook_seconds, technique.hook_seconds) and _near(attack.hooked_multiplier, technique.hooked_damage_multiplier) and attack.source == TARTARUGA, "")
	_check(group, "il danno è quello normale (non era all'amo): %.1f" % attack.damage, _was_hit(spot, frame, attack.damage), _hits_text(spot, frame))
	var status: int = horde.status_of(i)
	_check(group, "il nemico ha l'armatura rotta ed è all'amo", status & Horde.STATUS_ARMOR_BROKEN != 0 and status & Horde.STATUS_HOOKED != 0, "stati %d" % status)
	_check(group, "all'amo per %.0f s (meno quello che è passato)" % technique.hook_seconds, horde._hook_left[i] <= technique.hook_seconds and horde._hook_left[i] >= technique.hook_seconds - 0.4, "restano %.2f s" % horde._hook_left[i])
	var code: int = roundi(horde._buffer[i * Horde.STRIDE + 19] * Horde.LOOK_CODE_SCALE)
	_check(group, "lo shader lo sa: il bit di all'amo nel codice degli stati", code & Horde.STATUS_HOOKED != 0 and code & (Horde.LOOK_MARK_STEP - 1) == status, "codice %d" % code)
	var colors: Variant = horde._material.get_shader_parameter(&"state_colors")
	var color_ok: bool = colors is PackedColorArray and (colors as PackedColorArray).size() == Horde.STATUS_BITS and (colors as PackedColorArray)[Horde._bit_index(Horde.STATUS_HOOKED)].is_equal_approx(horde.states_config.hooked_color)
	_check(group, "la sua tessera è del colore di all'amo", color_ok, "")
	var trapped: Array = _trapped.filter(func(t: Array) -> bool: return t[0] == frame)
	_check(group, "conta fra i nemici presi dalle tagliole (Tripwire)", trapped.size() == 1 and trapped[0][1] == 1 and trapped[0][2] == TARTARUGA and moves.goal_count(TARTARUGA, MoveEntry.Goal.TRAP_CATCHES) == 1, "%d presi" % moves.goal_count(TARTARUGA, MoveEntry.Goal.TRAP_CATCHES))
	_check(group, "non conta un morso all'amo (non lo era prima del colpo)", _hooked.filter(func(h: Array) -> bool: return h[0] == frame).is_empty() and moves.goal_count(TARTARUGA, MoveEntry.Goal.HOOKED_CLAMP_BITES) == 0, "")


# --- 3. Bear Trap su chi è già all'amo ----------------------------------------------

# Un altro nemico preso da una tagliola (all'amo, armatura rotta), poi una
# seconda tagliola su di lui: scatta più forte (x hooked_damage_multiplier,
# più l'armatura rotta della prima). Non conta per l'obiettivo di Clamp Down.
func _test_bear_trap_on_hooked() -> void:
	var group: String = "Bear Trap su chi è all'amo"
	_current = group
	var slot: int = _slot_of_move(TARTARUGA, BEAR_TRAP)
	if slot == -1:
		return
	var spot: Vector2 = _turtle_world() + _away_from_tamer().rotated(PI * 0.5) * TRAP_DISTANCE
	var i: int = _place([spot])[0]
	await _cast_at(slot, spot, spot)
	await _wait(0.2)
	_check(group, "la prima tagliola lo mette all'amo", horde.status_of(i) & Horde.STATUS_HOOKED != 0, "stati %d" % horde.status_of(i))
	var armor: float = horde._armor_bonus[i] if horde.status_of(i) & Horde.STATUS_ARMOR_BROKEN != 0 else 0.0
	var trapped_before: int = moves.goal_count(TARTARUGA, MoveEntry.Goal.TRAP_CATCHES)
	var launch: Array = await _cast_at(slot, spot, spot)
	await _wait(0.2)
	var catches: Array = _areas.filter(func(h: Array) -> bool: return not launch.is_empty() and h[0] >= launch[4] and (h[5] as AttackInfo).technique == _techniques[slot] and (h[2] as Vector2).distance_to(spot) < SAME_POINT)
	if catches.size() != 1:
		_check(group, "la seconda tagliola scatta", false, "%d colpi" % catches.size())
		return
	var frame: int = catches[0][0]
	var attack: AttackInfo = catches[0][5]
	var expected: float = attack.damage * attack.hooked_multiplier * (1.0 + armor)
	_check(group, "scatta più forte: %.1f x%.1f (all'amo) x%.2f (armatura rotta) = %.1f" % [attack.damage, attack.hooked_multiplier, 1.0 + armor, expected], attack.hooked_multiplier > 1.0 and armor > 0.0 and _was_hit(spot, frame, expected), _hits_text(spot, frame))
	var struck: Array = _hooked.filter(func(h: Array) -> bool: return h[0] == frame)
	_check(group, "l'orda dice che ha preso un nemico all'amo, con Bear Trap", struck.size() == 1 and struck[0][1] == 1 and struck[0][2] == TARTARUGA and (struck[0][3] as TechniqueData).source_file() == BEAR_TRAP, str(struck))
	_check(group, "ma non conta per l'obiettivo dei morsi di Clamp Down", moves.goal_count(TARTARUGA, MoveEntry.Goal.HOOKED_CLAMP_BITES) == 0, "%d" % moves.goal_count(TARTARUGA, MoveEntry.Goal.HOOKED_CLAMP_BITES))
	_check(group, "conta ancora fra i presi dalle tagliole", moves.goal_count(TARTARUGA, MoveEntry.Goal.TRAP_CATCHES) == trapped_before + 1, "%d" % moves.goal_count(TARTARUGA, MoveEntry.Goal.TRAP_CATCHES))


# --- 4. Clamp Down -----------------------------------------------------------------

# Due nemici nel cono di Clamp Down: uno appena preso da una tagliola (all'amo),
# uno no. Sul primo danno enorme, sul secondo normale; un morso all'amo per
# l'obiettivo, e l'HUD lo dice.
func _test_clamp_down() -> void:
	var group: String = "Clamp Down"
	_current = group
	var trap: int = _slot_of_move(TARTARUGA, BEAR_TRAP)
	var slot: int = _slot_of_move(TARTARUGA, CLAMP_DOWN)
	if trap == -1 or slot == -1:
		_check(group, "la tartaruga ce l'ha", false, _moves_text(TARTARUGA))
		return
	await _clear()
	var technique: TechniqueData = _techniques[slot]
	var origin: Vector2 = _turtle_world()
	var aim: Vector2 = _away_from_tamer()
	var reach: float = technique.attack_range * CONE_SHARE
	var hooked_at: Vector2 = origin + aim.rotated(deg_to_rad(CONE_SPREAD_DEGREES)) * reach
	var plain_at: Vector2 = origin + aim.rotated(-deg_to_rad(CONE_SPREAD_DEGREES)) * reach
	var placed: PackedInt32Array = _place([hooked_at, plain_at])
	# Il primo all'amo: una tagliola su di lui (lo inchioda già la prova).
	await _cast_at(trap, hooked_at, hooked_at)
	await _wait(0.2)
	var h: int = placed[0]
	var n: int = placed[1]
	_check(group, "prima: uno all'amo, l'altro no", horde.status_of(h) & Horde.STATUS_HOOKED != 0 and horde.status_of(n) & Horde.STATUS_HOOKED == 0, "stati %d e %d" % [horde.status_of(h), horde.status_of(n)])
	var armor: float = horde._armor_bonus[h] if horde.status_of(h) & Horde.STATUS_ARMOR_BROKEN != 0 else 0.0
	# Il cono parte da dove era la tartaruga quando la prova ha messo i nemici.
	var launch: Array = await _cast_at(slot, origin, origin + aim * technique.attack_range)
	await _wait(0.2)
	var bites: Array = _areas.filter(func(a: Array) -> bool: return not launch.is_empty() and a[0] == launch[4] and (a[5] as AttackInfo).technique == technique)
	if bites.size() != 1:
		_check(group, "morde", false, "%d colpi" % bites.size())
		return
	var attack: AttackInfo = bites[0][5]
	var frame: int = bites[0][0]
	_check(group, "il morso sa che è enorme su chi è all'amo (x%.1f) e non più doppio su chi è a terra" % technique.hooked_damage_multiplier, _near(attack.hooked_multiplier, technique.hooked_damage_multiplier) and is_equal_approx(attack.downed_multiplier, 1.0) and bites[0][1] == TechniqueData.Shape.CONE, "")
	var expected: float = attack.damage * attack.hooked_multiplier * (1.0 + armor)
	_check(group, "sul nemico all'amo: %.1f x%.1f x%.2f (armatura rotta della tagliola) = %.1f" % [attack.damage, attack.hooked_multiplier, 1.0 + armor, expected], _was_hit(hooked_at, frame, expected), _hits_text(hooked_at, frame))
	_check(group, "sull'altro il danno normale: %.1f" % attack.damage, _was_hit(plain_at, frame, attack.damage), _hits_text(plain_at, frame))
	var struck: Array = _hooked.filter(func(e: Array) -> bool: return e[0] == frame)
	_check(group, "l'orda dice un nemico all'amo morso da Clamp Down", struck.size() == 1 and struck[0][1] == 1 and struck[0][2] == TARTARUGA and (struck[0][3] as TechniqueData).source_file() == CLAMP_DOWN, str(struck))
	_check(group, "conta 1 per l'obiettivo", moves.goal_count(TARTARUGA, MoveEntry.Goal.HOOKED_CLAMP_BITES) == 1, "%d" % moves.goal_count(TARTARUGA, MoveEntry.Goal.HOOKED_CLAMP_BITES))
	var shown: String = "Morsi all'amo 1/%d → Coup de Grâce" % GOAL_TEST
	_check(group, "l'HUD dice \"%s\"" % shown, hud.shown_goal(TARTARUGA) == shown and moves.goal_text(TARTARUGA) == shown, "HUD: \"%s\"" % hud.shown_goal(TARTARUGA))


# --- 5. Caltrops ---------------------------------------------------------------------

# La trappola di catalogo rompe l'armatura ma non mette all'amo (Davide,
# 2026-12-04: all'amo mettono solo Bear Trap e la Luce esca).
func _test_caltrops() -> void:
	var group: String = "Caltrops"
	_current = group
	var slot: int = _slot_of_move(TARTARUGA, CALTROPS)
	if slot == -1:
		_check(group, "la tartaruga ce l'ha", false, _moves_text(TARTARUGA))
		return
	await _clear()
	var spot: Vector2 = _turtle_world() + _away_from_tamer() * TRAP_DISTANCE
	var i: int = _place([spot])[0]
	var launch: Array = await _cast_at(slot, spot, spot)
	await _wait(0.3)
	var hits: Array = _areas.filter(func(a: Array) -> bool: return not launch.is_empty() and a[0] >= launch[4] and (a[5] as AttackInfo).technique == _techniques[slot])
	_check(group, "colpisce e rompe l'armatura, ma non mette all'amo", not hits.is_empty() and horde.status_of(i) & Horde.STATUS_ARMOR_BROKEN != 0 and horde.status_of(i) & Horde.STATUS_HOOKED == 0 and (hits[0][5] as AttackInfo).hook_seconds == 0.0, "stati %d, %d colpi" % [horde.status_of(i), hits.size()])


# --- Amo che passa -------------------------------------------------------------------

# Un nemico preso dalla tagliola torna normale dopo i secondi dell'amo di
# Bear Trap: il bit sparisce anche dal codice dello shader.
func _test_hook_ends() -> void:
	var group: String = "all'amo passa"
	_current = group
	var slot: int = _slot_of_move(TARTARUGA, BEAR_TRAP)
	if slot == -1:
		return
	await _clear()
	var spot: Vector2 = _turtle_world() + _away_from_tamer() * TRAP_DISTANCE
	var i: int = _place([spot])[0]
	var launch: Array = await _cast_at(slot, spot, spot)
	var waited: float = 0.0
	while horde.status_of(i) & Horde.STATUS_HOOKED == 0 and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	var caught_at: float = _time
	var seconds: float = _techniques[slot].hook_seconds
	_check(group, "preso dalla tagliola, all'amo", not launch.is_empty() and horde.status_of(i) & Horde.STATUS_HOOKED != 0, "")
	await _wait(seconds - TIME_TOLERANCE)
	_check(group, "ancora all'amo poco prima dei %.0f s" % seconds, horde.status_of(i) & Horde.STATUS_HOOKED != 0, "dopo %.2f s" % (_time - caught_at))
	await _wait(TIME_TOLERANCE * 2.0)
	var code: int = roundi(horde._buffer[i * Horde.STRIDE + 19] * Horde.LOOK_CODE_SCALE)
	_check(group, "non più all'amo poco dopo (nemmeno per lo shader)", horde.status_of(i) & Horde.STATUS_HOOKED == 0 and code & Horde.STATUS_HOOKED == 0, "dopo %.2f s, stati %d" % [_time - caught_at, horde.status_of(i)])


# --- 6. Stadio 3: la Luce esca -------------------------------------------------------

# Evoluzione vera fino allo stadio 3; la prova accende la Luce esca. Un nemico
# libero dentro il raggio (tirato: all'amo), uno inchiodato fuori (no). Finita
# la luce resta all'amo per lure_hook_seconds; Clamp Down su di lui è enorme
# e raggiunge l'obiettivo (soglia abbassata): Coup de Grâce va in attesa.
func _test_lure() -> void:
	var group: String = "Luce esca"
	_current = group
	await _evolve_to(1)
	await _evolve_to(2)
	squad._check_timer[TARTARUGA] = LURE_OFF
	_check(group, "allo stadio 3 si muove con la Luce esca", squad._behavior(TARTARUGA) == MonsterData.Behavior.LURE_LIGHT, "movimento %d" % squad._behavior(TARTARUGA))
	await _clear()
	await _wait_free([TARTARUGA])
	var lures_before: int = _lures.size()
	squad._check_timer[TARTARUGA] = 0.0
	var waited: float = 0.0
	while _lures.size() == lures_before and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	if _lures.size() == lures_before or not _lures[lures_before][1]:
		_check(group, "la luce si accende", false, "")
		return
	var center: Vector2 = _lures[lures_before][2]
	var radius: float = _lures[lures_before][3]
	var aim: Vector2 = _away_from_tamer()
	var inside_at: Vector2 = center + aim * radius * LURE_INSIDE
	var outside_at: Vector2 = center + aim.rotated(PI * 0.5) * (radius + LURE_OUTSIDE_GAP)
	var inside: int = _place([inside_at], false)[0]
	var outside: int = _place([outside_at])[0]
	await _wait(0.2)
	_check(group, "il nemico dentro il raggio (%.1f) è tirato ed è all'amo" % radius, horde.status_of(inside) & Horde.STATUS_HOOKED != 0 and horde._pos[inside].distance_to(center) < inside_at.distance_to(center) - 0.1, "stati %d, a %.2f dalla luce" % [horde.status_of(inside), horde._pos[inside].distance_to(center)])
	_check(group, "il nemico fuori dal raggio no", horde.status_of(outside) & Horde.STATUS_HOOKED == 0, "stati %d" % horde.status_of(outside))
	# Finché la luce lo tira resta all'amo, poi lure_hook_seconds.
	waited = 0.0
	while not _lure_off_since(lures_before) and waited < _data.lure_seconds + WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	var after: float = horde.states_config.lure_hook_seconds
	_check(group, "a luce spenta è ancora all'amo, per %.1f s" % after, _lure_off_since(lures_before) and horde.status_of(inside) & Horde.STATUS_HOOKED != 0 and absf(horde._hook_left[inside] - after) <= TIME_TOLERANCE, "restano %.2f s" % horde._hook_left[inside])
	# Fermo dov'è (inchiodato dalla prova), e Clamp Down su di lui.
	horde._pin_left[inside] = INF
	horde._knock[inside] = Vector2.ZERO
	var slot: int = _slot_of_move(TARTARUGA, CLAMP_DOWN)
	var at: Vector2 = horde._pos[inside]
	var origin: Vector2 = _turtle_world()
	var goals_before: int = _goals.size()
	var launch: Array = await _cast_at(slot, origin, origin + (at - origin).normalized() * _techniques[slot].attack_range)
	await _wait(0.2)
	var bites: Array = _areas.filter(func(a: Array) -> bool: return not launch.is_empty() and a[0] == launch[4] and (a[5] as AttackInfo).technique == _techniques[slot])
	if bites.size() != 1:
		_check(group, "Clamp Down morde", false, "%d colpi" % bites.size())
		return
	var attack: AttackInfo = bites[0][5]
	var expected: float = attack.damage * attack.hooked_multiplier
	_check(group, "Clamp Down su chi è all'amo per la luce: %.1f x%.1f = %.1f" % [attack.damage, attack.hooked_multiplier, expected], _was_hit(at, bites[0][0], expected), _hits_text(at, bites[0][0]))
	var reached: Array = _goals.slice(goals_before)
	_check(group, "l'obiettivo è raggiunto (%d morsi all'amo) → Coup de Grâce" % GOAL_TEST, moves.goal_count(TARTARUGA, MoveEntry.Goal.HOOKED_CLAMP_BITES) == GOAL_TEST and reached.size() == 1 and reached[0][1] == TARTARUGA and reached[0][2] == _goal_entry, "%d morsi" % moves.goal_count(TARTARUGA, MoveEntry.Goal.HOOKED_CLAMP_BITES))
	# Dal passo M27 Coup de Grâce ha il suo file: va in attesa della pausa, una volta.
	_check(group, "Coup de Grâce va in attesa della prossima pausa, una volta", moves.pending_moves(TARTARUGA).size() == 1 and moves.pending_moves(TARTARUGA)[0] == _goal_entry.move, "%d in attesa" % moves.pending_moves(TARTARUGA).size())
	_check(group, "l'HUD non dice più i morsi all'amo", not hud.shown_goal(TARTARUGA).contains("amo"), "HUD: \"%s\"" % hud.shown_goal(TARTARUGA))


# true se dopo la luce numero index (accesa) è arrivata quella spenta.
func _lure_off_since(index: int) -> bool:
	for k: int in range(index + 1, _lures.size()):
		if not _lures[k][1]:
			return true
	return false


# --- Per guardare ---------------------------------------------------------------

func _show_pose() -> void:
	await _evolve_to(1)
	await _evolve_to(2)
	_attacks_frozen = false
	_current = "posa: Luce esca e Clamp Down"
	while true:
		await _clear()
		squad._check_timer[TARTARUGA] = LURE_OFF
		var center: Vector2 = _turtle_world()
		var points: PackedVector2Array = PackedVector2Array()
		for k: int in 18:
			points.append(center + Vector2.from_angle(TAU * k / 18.0) * (3.0 + 2.0 * float(k % 3) / 2.0))
		_place(points, false)
		squad._check_timer[TARTARUGA] = 0.0
		await _wait(_data.lure_seconds + 0.5)
		var slot: int = _slot_of_move(TARTARUGA, CLAMP_DOWN)
		var target: Vector2 = horde.nearest_enemy_position(_turtle_world(), 6.0)
		if slot != -1 and target.is_finite():
			var from: Vector2 = _turtle_world()
			await _cast_at(slot, from, from + (target - from).normalized() * _techniques[slot].attack_range)
		print("posa: Clamp Down al frame %d" % Engine.get_process_frames())
		await _wait(2.5)


# --- Segnali registrati --------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_enemies_hit(positions: PackedVector2Array, amounts: PackedFloat32Array, _colors: PackedColorArray, _weak: PackedByteArray) -> void:
	var frame: int = Engine.get_process_frames()
	for k: int in positions.size():
		_reported.append([frame, positions[k], amounts[k]])
	if _reported.size() > 20000:
		_reported = _reported.slice(10000)


# --- Aiuti -----------------------------------------------------------------------

func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


# Come nel gioco: il sistema Evoluzione apre l'evoluzione allo stadio stage
# (1 = il secondo) e si sceglie la prima passiva; poi la prova la toglie.
func _evolve_to(stage: int) -> void:
	_offered = false
	evolution.on_monster_level_changed(TARTARUGA, _data.stages[stage].evolution_level, 0.0, 1.0)
	var waited: float = 0.0
	while not _offered and waited < 3.0:
		await _wait(0.05)
		waited += 0.05
	_check("evoluzione", "l'evoluzione allo stadio %d parte" % (stage + 1), _offered, "")
	evolution.on_passive_picked(0)
	await _wait(0.3)
	squad.set_passive(TARTARUGA, null)
	if stage == 2:
		squad._check_timer[TARTARUGA] = LURE_OFF


# Se il nemico in point ha preso un colpo nel frame frame (o in quello dopo)
# con quel danno.
func _was_hit(point: Vector2, frame: int, damage: float) -> bool:
	for r: Array in _reported:
		if (r[0] == frame or r[0] == frame + 1) and (r[1] as Vector2).distance_to(point) < SAME_POINT and _near(r[2], damage):
			return true
	return false


# I danni presi dal nemico in point nel frame frame (o in quello dopo), per i
# controlli che non vanno.
func _hits_text(point: Vector2, frame: int) -> String:
	var amounts: PackedStringArray = PackedStringArray()
	for r: Array in _reported:
		if (r[0] == frame or r[0] == frame + 1) and (r[1] as Vector2).distance_to(point) < SAME_POINT:
			amounts.append("%.2f" % r[2])
	return "presi: %s" % (", ".join(amounts) if not amounts.is_empty() else "nessuno")


# Toglie tutti i nemici e le tagliole a terra, e aspetta che l'orda li tolga
# dagli array (così gli indici dei nemici messi dopo restano quelli).
func _clear() -> void:
	var at: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 1000.0, kill)
	combat._update_traps(INF)
	await _wait(0.3)


# Mette nemici di prova nei punti dati, inchiodati (pinned) o liberi;
# risponde i loro indici.
func _place(points: PackedVector2Array, pinned: bool = true) -> PackedInt32Array:
	var first: int = horde._count
	horde.spawn(points.size(), 0)
	var indices: PackedInt32Array = PackedInt32Array()
	for k: int in points.size():
		var i: int = first + k
		horde._pos[i] = points[k]
		horde._knock[i] = Vector2.ZERO
		horde._pin_left[i] = INF if pinned else 0.0
		indices.append(i)
	return indices


func _turtle_world() -> Vector2:
	return squad._world_positions[TARTARUGA]


# La direzione dal domatore alla tartaruga (dove mettere i nemici, lontano da lui).
func _away_from_tamer() -> Vector2:
	var tamer_at: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	var away: Vector2 = _turtle_world() - tamer_at
	return away.normalized() if away.length() > 0.1 else Vector2.RIGHT


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= NUMBER_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


# Mette in coda la tecnica slot, pronta subito, mirata da a a b, e aspetta che
# parta: risponde [tempo, origine, a, b, frame] (vuoto se non parte).
func _cast_at(slot: int, a: Vector2, b: Vector2) -> Array:
	await _wait_free([TARTARUGA])
	squad._cooldown_left[slot] = 0.0
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, a, b)
	var waited: float = 0.0
	while not _launches.has(slot) and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	return _launches.get(slot, [])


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


func _slot_of_move(m: int, move: TechniqueData) -> int:
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m and _techniques[slot].source_file() == move:
			return slot
	return -1


func _moves_text(m: int) -> String:
	var names: PackedStringArray = PackedStringArray()
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m:
			names.append(_techniques[slot].display_name)
	return ", ".join(names) if not names.is_empty() else "nessuna"
