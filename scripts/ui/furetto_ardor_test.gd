extends CanvasLayer
## Scena di prova del passo M12 del piano delle mosse: il furetto e l'ardore.
## Squadra: il furetto, la medusa e la talpa. Il furetto parte con Blaze Trail
## e Flame Lance (set_start_moves) più la sua firma dello stadio 1, Riposte.
## Controlla:
## 1. all'inizio: l'ardore c'è, vuoto, e si vede nell'HUD e nella scheda del
##    furetto nella lista del Focus; le descrizioni delle mosse;
## 2. l'obiettivo "ardore al massimo 5 volte" (Powder Keg) contato dal sistema
##    Mosse col segnale dell'ardore, una volta per ogni arrivo al massimo, e
##    "bruciatura che cresce 5 volte" (Fan the Flames), contato dal passo M7;
## 3. la stoccata a segno accende l'ardore, una volta per stoccata anche se
##    trapassa più nemici;
## 4. da fermo si spegne piano: niente per i primi secondi, poi a velocità
##    costante fino a zero;
## 5. gli scatti delle tecniche (Riposte, Blaze Trail) lo accendono; Flame
##    Lance no; il danno di tutte le sue tecniche cresce con l'ardore;
## 6. Flèche (stadio 3) lo consuma tutto: danno e area crescono in proporzione
##    a quanto era acceso, poi l'ardore è a zero e il balzo non lo riaccende;
## 7. Brace viva: mai sotto metà, né spegnendosi né con Flèche;
## 8. Passo ardente: la scia di fuoco lungo lo scatto e il balzo, e il fuoco
##    delle tecniche dura come senza la passiva (non più il doppio);
## 9. come si vede: il bagliore sulla maschera dello sprite (spento a zero,
##    più forte con più ardore, al punto della maschera, specchiato con lo
##    sprite, e allo stadio 3 al punto del nuovo disegno).
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Ardore del furetto: tutto come previsto (N controlli)." oppure cosa non va.
## Con -- --quit-at-end si chiude da sola.
##
## Niente al caso: nessun nemico arriva da solo; la prova li mette lei dove
## servono, inchiodati, e toglie gli altri; gli attacchi base dei tre mostri
## sono fermi (la prova tiene lontano il loro prossimo colpo) tranne quando la
## prova lascia partire una stoccata sola.
##
## -- --pose=1 (il furetto fra i nemici, l'ardore che sale con le stoccate e
## il bagliore sulla maschera) o --pose=2 (Flèche a ardore pieno, ripetuto):
## niente prove, per guardare.

const FURETTO: int = 0
const MEDUSA: int = 1
const TALPA: int = 2
const RIPOSTE: TechniqueData = preload("res://data/moves/signatures/riposte.tres")
const FLECHE: TechniqueData = preload("res://data/moves/signatures/fleche.tres")
const BLAZE_TRAIL: TechniqueData = preload("res://data/moves/fire/blaze_trail.tres")
const FLAME_LANCE: TechniqueData = preload("res://data/moves/fire/flame_lance.tres")
## Le quote di ardore a cui si provano il danno e Flèche.
const SHARES: Array[float] = [0.0, 0.5, 1.0]
## Tolleranza relativa sui numeri; tolleranza sulle durate (secondi di gioco).
const NUMBER_TOLERANCE: float = 0.01
const TIME_TOLERANCE: float = 0.3
## Tolleranza sull'ardore mentre si spegne (punti), per i frame di differenza.
const FADE_TOLERANCE: float = 0.15
## Un punto "è lì" se dista meno di tanto (unità).
const SAME_POINT: float = 0.05
## Per quanti secondi di gioco aspettare al massimo un evento.
const WAIT_LIMIT: float = 10.0
## Gli HP del domatore durante le prove.
const TAMER_HP: int = 100000
## Un colpo che uccide di sicuro (nessun autore).
const KILL_DAMAGE: float = 10000000.0
## Stoccata: a che distanza dal furetto il primo nemico e quanto distano i
## nemici in fila (dentro la stoccata).
const THRUST_FIRST: float = 0.9
const THRUST_STEP: float = 0.6
## Flame Lance per l'obiettivo: i nemici in fila a tanto dal furetto e fra loro.
const LANCE_FIRST: float = 3.0
const LANCE_STEP: float = 1.5
## Flèche: il punto mirato, a tanto dal furetto.
const LEAP_DISTANCE: float = 5.0

static var _quit_at_end: bool = false
static var _pose: int = 0

## Furetto, medusa, talpa.
@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var tamer: Tamer
@export var hud: Hud
@export var wheel: TechniqueWheel
@export var moves: MovesSystem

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

# Quello che si registra mentre si prova (frame = Engine.get_process_frames()).
var _launches: Dictionary = {}  # slot -> [tempo, origine, frame, a, b]
var _areas: Array = []  # dal combattimento, colpi di lancio: [frame, forma, a, misura, colpo, tempo]
var _ticks: Dictionary = {}  # id del colpo -> [primo, ultimo, forma, a, b, tecnica]
var _used: Array = []  # [frame, slot, danno x, area x]
var _ardor_events: Array = []  # [frame, ardore, massimo]
var _maxed: Array = []  # frame
var _thrusts: Array = []  # stoccate del furetto: [frame, a, b]
var _struck: Array = []  # [frame, quanti, autore, tecnica]
var _goals: Array = []  # [mostro, riga]


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_data = squad_members[FURETTO]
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
		_launches[slot] = [_time, origin, Engine.get_process_frames(), a, b])
	squad.technique_ardor_used.connect(func(slot: int, damage_multiplier: float, area_multiplier: float) -> void:
		_used.append([Engine.get_process_frames(), slot, damage_multiplier, area_multiplier]))
	squad.ardor_changed.connect(func(monster: int, ardor: float, maximum: float) -> void:
		if monster == FURETTO:
			_ardor_events.append([Engine.get_process_frames(), ardor, maximum]))
	squad.ardor_maxed.connect(func(monster: int) -> void:
		if monster == FURETTO:
			_maxed.append(Engine.get_process_frames()))
	squad.base_area_attack_fired.connect(func(shape: TechniqueData.Shape, a: Vector2, b: Vector2, _size: float, attack: AttackInfo) -> void:
		if attack.source == FURETTO and shape == TechniqueData.Shape.LINE:
			_thrusts.append([Engine.get_process_frames(), a, b]))
	combat.area_damage_requested.connect(_on_area_damage_requested)
	horde.enemies_struck.connect(func(count: int, source: int, technique: TechniqueData) -> void:
		_struck.append([Engine.get_process_frames(), count, source, technique]))
	moves.goal_reached.connect(func(monster: int, entry: MoveEntry) -> void: _goals.append([monster, entry]))
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	squad.set_start_moves(FURETTO, [BLAZE_TRAIL, FLAME_LANCE] as Array[TechniqueData])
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
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)
	_label.text = "Ardore del furetto\n%s\nArdore %.1f/%.0f" % [_current, squad.ardor_of(FURETTO), _data.ardor_max]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Ardore del furetto: squadra %s, %s, %s." % [_data.name_at(0), squad_members[MEDUSA].name_at(0), squad_members[TALPA].name_at(0)])
	await _wait(1.0)
	_test_start()
	await _test_goals()
	await _test_thrust()
	await _test_fade()
	await _test_dashes()
	await _test_glow(0)
	await _test_passo_ardente()
	await _evolve_to_three()
	await _test_fleche()
	await _test_live_ember()
	await _test_glow(2)
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Ardore del furetto: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Ardore del furetto: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_current = "finito: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()


# --- 1. All'inizio --------------------------------------------------------------

func _test_start() -> void:
	var group: String = "inizio"
	_current = group
	var start: Array[TechniqueData] = [RIPOSTE, BLAZE_TRAIL, FLAME_LANCE]
	_check(group, "il furetto parte con %s" % _names_of(start), _has_moves(FURETTO, start), _moves_text(FURETTO))
	_check(group, "il furetto ha l'ardore (massimo %.0f), gli altri due no" % _data.ardor_max, _data.ardor_max > 0.0 and squad_members[MEDUSA].ardor_max <= 0.0 and squad_members[TALPA].ardor_max <= 0.0, "")
	_check(group, "parte spento", is_zero_approx(squad.ardor_of(FURETTO)) and not _ardor_events.is_empty() and is_zero_approx(_ardor_events[0][1]) and is_equal_approx(_ardor_events[0][2], _data.ardor_max), str(_ardor_events.slice(0, 1)))
	var max_text: String = "%d" % roundi(_data.ardor_max)
	_check(group, "l'HUD lo mostra nella casella del furetto (\"%s\")" % hud.shown_ardor(FURETTO), hud.shown_ardor(FURETTO) == "Ardore 0/" + max_text and hud.shown_ardor(MEDUSA) == "", "")
	_check(group, "la scheda del furetto nella lista del Focus lo mostra (\"%s\")" % wheel.tab_line(FURETTO), wheel.tab_line(FURETTO) == "ardore 0/" + max_text, "")
	var fleche_text: String = TechniqueInfo.describe(FLECHE)
	_check(group, "la lista del Focus descrive Flèche: \"%s\"" % fleche_text, fleche_text.contains("consuma l'ardore") and FLECHE.spends_ardor and not RIPOSTE.spends_ardor, "")
	_check(group, "Riposte e Blaze Trail sono scatti (lo spostano), Flame Lance no", Squad._moves_monster(RIPOSTE) and Squad._moves_monster(BLAZE_TRAIL) and not Squad._moves_monster(FLAME_LANCE), "")


# --- 2. Gli obiettivi ------------------------------------------------------------

# Powder Keg: ogni arrivo al massimo conta 1 (restarci no); dopo 5 l'obiettivo
# è raggiunto e Powder Keg (dal passo M20 ha il suo file) va in attesa. Fan the
# Flames: le bruciature che crescono coi colpi di Flame Lance.
func _test_goals() -> void:
	var group: String = "obiettivi"
	_current = group
	var keg: MoveEntry = _goal_row(MoveEntry.Goal.ARDOR_MAXED)
	var fan: MoveEntry = _goal_row(MoveEntry.Goal.BURN_GROWN)
	_check(group, "le righe della lista: %s %d → %s, %s %d → %s" % [keg.goal_text if keg != null else "?", keg.goal_count if keg != null else 0, keg.planned_name if keg != null else "?", fan.goal_text if fan != null else "?", fan.goal_count if fan != null else 0, fan.planned_name if fan != null else "?"], keg != null and fan != null and keg.planned_name == "Powder Keg" and fan.planned_name == "Fan the Flames" and MovesSystem.COUNTED_GOALS.has(MoveEntry.Goal.ARDOR_MAXED) and MovesSystem.COUNTED_GOALS.has(MoveEntry.Goal.BURN_GROWN), "")
	if keg == null or fan == null:
		return
	var maxed_from: int = _maxed.size()
	for k: int in keg.goal_count - 1:
		squad._set_ardor(FURETTO, 0.0)
		squad._gain_ardor(FURETTO, _data.ardor_max)
	# Già al massimo: crescere ancora non conta.
	squad._gain_ardor(FURETTO, _data.ardor_per_dash)
	var counted: int = moves.goal_count(FURETTO, MoveEntry.Goal.ARDOR_MAXED)
	_check(group, "%d arrivi al massimo: il segnale parte %d volte e il sistema Mosse ne conta %d (restare al massimo non conta)" % [keg.goal_count - 1, keg.goal_count - 1, keg.goal_count - 1], _maxed.size() - maxed_from == keg.goal_count - 1 and counted == keg.goal_count - 1, "segnali %d, contati %d" % [_maxed.size() - maxed_from, counted])
	var expected_text: String = "%s %d/%d → %s" % [MovesSystem.GOAL_WORDS[MoveEntry.Goal.ARDOR_MAXED], keg.goal_count - 1, keg.goal_count, keg.planned_name]
	_check(group, "l'HUD mostra \"%s\"" % expected_text, hud.shown_goal(FURETTO) == expected_text, "HUD: \"%s\"" % hud.shown_goal(FURETTO))
	# I conti degli altri mostri non cambiano.
	_check(group, "la medusa e la talpa non contano l'ardore", moves.goal_count(MEDUSA, MoveEntry.Goal.ARDOR_MAXED) == 0 and moves.goal_count(TALPA, MoveEntry.Goal.ARDOR_MAXED) == 0, "")
	var reached_from: int = _goals.size()
	squad._set_ardor(FURETTO, 0.0)
	squad._gain_ardor(FURETTO, _data.ardor_max)
	var reached: Array = _goals.slice(reached_from).filter(func(g: Array) -> bool: return g[0] == FURETTO and g[1] == keg)
	# Dal passo M20 Powder Keg ha il suo file: raggiunto l'obiettivo va in attesa.
	_check(group, "al %d° arrivo l'obiettivo è raggiunto: Powder Keg in attesa per la pausa dopo" % keg.goal_count, reached.size() == 1 and moves.goal_count(FURETTO, MoveEntry.Goal.ARDOR_MAXED) == keg.goal_count and keg.move != null and moves.pending_moves(FURETTO).size() == 1 and moves.pending_moves(FURETTO)[0] == keg.move, "raggiunti %d, conto %d, in attesa %d" % [reached.size(), moves.goal_count(FURETTO, MoveEntry.Goal.ARDOR_MAXED), moves.pending_moves(FURETTO).size()])
	squad._set_ardor(FURETTO, 0.0)
	squad._gain_ardor(FURETTO, _data.ardor_max)
	_check(group, "un altro arrivo al massimo non lo raggiunge di nuovo", _goals.slice(reached_from).size() == 1, "")
	squad._set_ardor(FURETTO, 0.0)
	# Fan the Flames: tre nemici in fila, Flame Lance li trapassa tre volte.
	# La prima mette la bruciatura, le altre due la fanno crescere: 6 ≥ 5 (il
	# conto si ferma a 5). Il furetto sta fermo per tutte e tre: da libero
	# scatterebbe in mezzo alla fila (il gruppo più fitto), lasciandosi alle
	# spalle il primo nemico.
	var lance: int = _slot_of_move(FURETTO, FLAME_LANCE)
	_kill_all()
	await _wait(0.3)
	await _wait_free([FURETTO])
	var origin: Vector2 = squad._world_positions[FURETTO]
	var row: PackedVector2Array = PackedVector2Array()
	for k: int in 3:
		row.append(origin + Vector2(LANCE_FIRST + LANCE_STEP * k, 0.0))
	_place(row)
	_stand_still(FURETTO, true)
	var struck_from: int = _struck.size()
	var grown: Array = []
	for cast: int in 3:
		await _wait_free([FURETTO])
		var at: Vector2 = squad._world_positions[FURETTO]
		_cast(lance, at, at + Vector2(FLAME_LANCE.attack_range, 0.0))
		await _wait_launch(lance)
		await _wait(0.2)
		grown.append(moves.goal_count(FURETTO, MoveEntry.Goal.BURN_GROWN))
	_stand_still(FURETTO, false)
	var pierced: Array = _struck.slice(struck_from).filter(func(s: Array) -> bool: return s[2] == FURETTO and s[3] != null and s[3].source_file() == FLAME_LANCE).map(func(s: Array) -> int: return s[1])
	_check(group, "Fan the Flames: ognuna delle tre lance trapassa tutti e 3 i nemici in fila", pierced == [3, 3, 3], "presi %s" % str(pierced))
	var fan_reached: Array = _goals.slice(reached_from).filter(func(g: Array) -> bool: return g[0] == FURETTO and g[1] == fan)
	_check(group, "Fan the Flames: la prima lancia accende 3 bruciature (0 cresciute), la seconda le fa crescere (3), la terza raggiunge %d (contato dal passo M7)" % fan.goal_count, grown == [0, 3, fan.goal_count] and fan_reached.size() == 1, "conti %s, raggiunto %d volte" % [str(grown), fan_reached.size()])
	_kill_all()
	await _wait(0.3)


# --- 3. La stoccata a segno --------------------------------------------------------

func _test_thrust() -> void:
	var group: String = "stoccata"
	_current = group
	_kill_all()
	await _wait(0.3)
	await _wait_free([FURETTO])
	squad._set_ardor(FURETTO, 0.0)
	# Tre nemici in fila davanti al furetto: la stoccata li trapassa tutti.
	var at: Vector2 = squad._world_positions[FURETTO]
	var row: PackedVector2Array = PackedVector2Array()
	for k: int in 3:
		row.append(at + Vector2(THRUST_FIRST + THRUST_STEP * k, 0.0))
	_place(row)
	var thrust: Array = await _one_thrust()
	if thrust.is_empty():
		_check(group, "parte una stoccata", false, "")
		return
	var struck: Array = _struck.filter(func(s: Array) -> bool: return s[0] == thrust[0] and s[2] == FURETTO and s[3] == null)
	_check(group, "l'orda dice che è andata a segno (enemies_struck senza tecnica), 3 nemici presi", struck.size() == 1 and struck[0][1] == 3, str(struck.map(func(s: Array) -> int: return s[1])))
	_check(group, "l'ardore sale di %.1f una volta sola (non una per nemico)" % _data.ardor_per_thrust, _near(squad.ardor_of(FURETTO), _data.ardor_per_thrust), "ardore %.2f" % squad.ardor_of(FURETTO))
	_check(group, "l'HUD e la lista del Focus lo seguono", hud._ardor.get(FURETTO, Vector2.ZERO).is_equal_approx(Vector2(_data.ardor_per_thrust, _data.ardor_max)) and wheel._ardor[FURETTO].is_equal_approx(Vector2(_data.ardor_per_thrust, _data.ardor_max)), "HUD %s, lista %s" % [hud._ardor.get(FURETTO), wheel._ardor[FURETTO]])
	# La medusa colpisce gli stessi nemici col suo attacco base: l'ardore del
	# furetto non cambia (e la medusa non ne ha).
	var before: float = squad.ardor_of(FURETTO)
	_frozen[MEDUSA] = false
	squad._attack_timer[MEDUSA] = 0.0
	await _wait(0.3)
	_frozen[MEDUSA] = true
	_check(group, "gli attacchi base degli altri non lo accendono", is_equal_approx(squad.ardor_of(FURETTO), before), "ardore %.2f" % squad.ardor_of(FURETTO))
	_kill_all()
	await _wait(0.3)


# --- 4. Da fermo si spegne piano ----------------------------------------------------

func _test_fade() -> void:
	var group: String = "da fermo"
	_current = group
	var start: float = _data.ardor_max * 0.6
	squad._set_ardor(FURETTO, 0.0)
	squad._gain_ardor(FURETTO, start)
	var from: float = _time
	await _wait(_data.ardor_idle_seconds - 0.4)
	_check(group, "per i primi %.1f s resta acceso (%.1f)" % [_data.ardor_idle_seconds, start], is_equal_approx(squad.ardor_of(FURETTO), start), "ardore %.2f" % squad.ardor_of(FURETTO))
	await _wait(2.4)
	var expected: float = start - (_time - from - _data.ardor_idle_seconds) * _data.ardor_fade_per_second
	_check(group, "poi si spegne di %.1f al secondo (adesso circa %.2f)" % [_data.ardor_fade_per_second, expected], absf(squad.ardor_of(FURETTO) - expected) <= FADE_TOLERANCE, "ardore %.2f" % squad.ardor_of(FURETTO))
	var events_from: int = _ardor_events.size()
	var shown: float = hud._ardor.get(FURETTO, Vector2.ZERO).x
	_check(group, "l'HUD segue lo spegnersi a piccoli passi", absf(shown - squad.ardor_of(FURETTO)) <= _data.ardor_max * Squad.ARDOR_SIGNAL_STEP + 0.001, "HUD %.2f, ardore %.2f" % [shown, squad.ardor_of(FURETTO)])
	await _wait(start / _data.ardor_fade_per_second + 0.5)
	var steps: int = _ardor_events.size() - events_from
	_check(group, "fino a zero (HUD %s); i segnali sono a passi, non uno per frame (%d)" % [hud.shown_ardor(FURETTO), steps], is_zero_approx(squad.ardor_of(FURETTO)) and hud.shown_ardor(FURETTO) == "Ardore 0/%d" % roundi(_data.ardor_max) and steps > 3 and steps < 60, "ardore %.2f" % squad.ardor_of(FURETTO))


# --- 5. Gli scatti e il danno ---------------------------------------------------------

# Per ogni tecnica e ogni quota di ardore: il combattimento riceve danno x(1 +
# bonus · quota) e area uguale; il colpo di lancio ha quel danno; gli scatti
# accendono l'ardore di ardor_per_dash, Flame Lance no.
func _test_dashes() -> void:
	var group: String = "scatti e danno"
	_current = group
	_kill_all()
	await _wait(0.3)
	var damages: Array = []
	for move: TechniqueData in [RIPOSTE, BLAZE_TRAIL, FLAME_LANCE]:
		var slot: int = _slot_of_move(FURETTO, move)
		var technique: TechniqueData = _techniques[slot]
		for share: float in SHARES:
			var tag: String = "%s con l'ardore a %.0f%%" % [move.display_name, share * 100.0]
			await _wait_free([FURETTO])
			var level: float = _data.ardor_max * share
			squad._ardor[FURETTO] = level
			squad._ardor_idle[FURETTO] = 0.0
			var at: Vector2 = squad._world_positions[FURETTO]
			_cast(slot, at, at + Vector2(technique.attack_range, 0.0))
			var launch: Array = await _wait_launch(slot)
			if launch.is_empty():
				_check(group, "%s: parte" % tag, false, "")
				continue
			await _wait(0.05)
			var multiplier: float = 1.0 + _data.ardor_damage_bonus * share
			var used: Array = _used.filter(func(u: Array) -> bool: return u[0] == launch[2] and u[1] == slot)
			_check(group, "%s: danno x%.2f, area uguale" % [tag, multiplier], used.size() == 1 and _near(used[0][2], multiplier) and is_equal_approx(used[0][3], 1.0), str(used.map(func(u: Array) -> String: return "x%.3f, x%.3f" % [u[2], u[3]])))
			var hits: Array = _areas.filter(func(h: Array) -> bool: return h[0] >= launch[2] and (h[4] as AttackInfo).technique == technique)
			var size: float = technique.radius if technique.shape != TechniqueData.Shape.LINE else technique.width
			_check(group, "%s: il colpo fa %.2f (base %.2f), misura %.2f" % [tag, technique.damage * multiplier, technique.damage, size], hits.size() == 1 and _near((hits[0][4] as AttackInfo).damage, technique.damage * multiplier) and _near(hits[0][3], size), str(hits.map(func(h: Array) -> String: return "%.2f, %.2f" % [(h[4] as AttackInfo).damage, h[3]])))
			if not hits.is_empty():
				damages.append((hits[0][4] as AttackInfo).damage)
			var gain: float = _data.ardor_per_dash if Squad._moves_monster(move) else 0.0
			var after: float = minf(level + gain, _data.ardor_max)
			_check(group, "%s: %s" % [tag, "lo scatto lo accende di %.1f (→ %.1f)" % [gain, after] if gain > 0.0 else "non è uno scatto: resta %.1f" % after], _near(squad.ardor_of(FURETTO), after), "ardore %.2f" % squad.ardor_of(FURETTO))
			# Le fiamme a terra degli scatti non vanno lasciate in giro.
			await _wait(0.3)
	_check(group, "per ogni tecnica il danno cresce con l'ardore", damages.size() == 9 and damages[0] < damages[1] and damages[1] < damages[2] and damages[3] < damages[4] and damages[4] < damages[5] and damages[6] < damages[7] and damages[7] < damages[8], str(damages))
	squad._set_ardor(FURETTO, 0.0)


# --- 6. Flèche -----------------------------------------------------------------------

func _test_fleche() -> void:
	var group: String = "Flèche"
	_current = group
	squad.set_passive(FURETTO, null)
	var slot: int = _slot_of_move(FURETTO, FLECHE)
	if slot == -1:
		_check(group, "il furetto ce l'ha allo stadio 3", false, _moves_text(FURETTO))
		return
	var technique: TechniqueData = _techniques[slot]
	_kill_all()
	await _wait(0.3)
	var damages: Array = []
	var radii: Array = []
	for share: float in SHARES:
		var tag: String = "ardore a %.0f%%" % (share * 100.0)
		await _wait_free([FURETTO])
		await _wait(technique.duration + 0.3)
		squad._ardor[FURETTO] = _data.ardor_max * share
		squad._ardor_idle[FURETTO] = 0.0
		var at: Vector2 = squad._world_positions[FURETTO]
		var target: Vector2 = at + Vector2(LEAP_DISTANCE, 0.0)
		# Un nemico sul punto mirato e uno appena fuori dal cerchio di base,
		# dentro quello grande: lo prende solo il balzo a ardore pieno.
		var edge: Vector2 = target + Vector2(0.0, technique.radius * (1.0 + technique.ardor_area_bonus * 0.75))
		_place([target, edge])
		var edge_index: int = horde._count - 1
		var edge_hp: float = horde._hp[edge_index]
		_cast(slot, target, target)
		var launch: Array = await _wait_launch(slot)
		if launch.is_empty():
			_check(group, "%s: parte" % tag, false, "")
			continue
		var damage_x: float = 1.0 + technique.ardor_damage_bonus * share
		var area_x: float = 1.0 + technique.ardor_area_bonus * share
		var used: Array = _used.filter(func(u: Array) -> bool: return u[0] == launch[2] and u[1] == slot)
		_check(group, "%s: lo consuma per un colpo x%.2f di danno e x%.2f di area" % [tag, damage_x, area_x], used.size() == 1 and _near(used[0][2], damage_x) and _near(used[0][3], area_x), str(used.map(func(u: Array) -> String: return "x%.3f, x%.3f" % [u[2], u[3]])))
		_check(group, "%s: subito dopo il lancio l'ardore è a zero (il balzo non lo riaccende)" % tag, is_zero_approx(squad.ardor_of(FURETTO)), "ardore %.2f" % squad.ardor_of(FURETTO))
		var flight: float = at.distance_to(target) / technique.dash_speed
		await _wait(flight + 0.3)
		var hits: Array = _areas.filter(func(h: Array) -> bool: return h[0] >= launch[2] and (h[4] as AttackInfo).technique == technique)
		var expected_damage: float = technique.damage * damage_x
		var expected_radius: float = technique.radius * area_x
		_check(group, "%s: all'atterraggio un cerchio di raggio %.2f (base %.2f), danno %.2f (base %.2f)" % [tag, expected_radius, technique.radius, expected_damage, technique.damage], hits.size() == 1 and (hits[0][2] as Vector2).distance_to(target) < SAME_POINT and _near(hits[0][3], expected_radius) and _near((hits[0][4] as AttackInfo).damage, expected_damage), str(hits.map(func(h: Array) -> String: return "raggio %.2f, danno %.2f" % [h[3], (h[4] as AttackInfo).damage])))
		if not hits.is_empty():
			damages.append((hits[0][4] as AttackInfo).damage)
			radii.append(hits[0][3])
		var edge_hit: bool = horde._hp[edge_index] < edge_hp
		_check(group, "%s: chi è appena fuori dal cerchio di base è preso %s" % [tag, "(cerchio grande)" if share >= 1.0 else "no"], edge_hit == (share >= 1.0), "colpito: %s" % edge_hit)
		_check(group, "%s: dopo l'atterraggio l'ardore è ancora a zero" % tag, is_zero_approx(squad.ardor_of(FURETTO)), "ardore %.2f" % squad.ardor_of(FURETTO))
		_kill_all()
		await _wait(0.3)
	# In proporzione: a metà ardore il colpo cresce la metà di quanto cresce a pieno.
	var ok: bool = damages.size() == 3 and radii.size() == 3
	if ok:
		ok = _near(damages[1] - damages[0], (damages[2] - damages[0]) * 0.5) and _near(radii[1] - radii[0], (radii[2] - radii[0]) * 0.5) and damages[2] > damages[0] * 3.0
	_check(group, "il colpo cresce in proporzione all'ardore (pieno: più di 3 volte il danno di base)", ok, "danni %s, raggi %s" % [str(damages), str(radii)])


# --- 7. Brace viva --------------------------------------------------------------------

func _test_live_ember() -> void:
	var p: PassiveData = _data.stages[1].passives[0]
	var group: String = p.display_name
	_current = group
	var half: float = _data.ardor_max * p.floor_fraction
	_check(group, "è la passiva dello stadio 2 al posto di Impeto ardente", p.effect == PassiveData.Effect.LIVE_EMBER and p.floor_fraction > 0.0 and p.display_name == "Brace viva", "")
	squad.set_passive(FURETTO, null)
	squad._set_ardor(FURETTO, 0.0)
	squad.set_passive(FURETTO, p)
	_check(group, "scelta, l'ardore sale subito a metà (%.1f)" % half, is_equal_approx(squad.ardor_of(FURETTO), half) and hud._ardor.get(FURETTO, Vector2.ZERO).is_equal_approx(Vector2(half, _data.ardor_max)), "ardore %.2f" % squad.ardor_of(FURETTO))
	squad._gain_ardor(FURETTO, _data.ardor_max)
	await _wait(_data.ardor_idle_seconds + (_data.ardor_max - half) / _data.ardor_fade_per_second + 1.0)
	_check(group, "da fermo si spegne fino a metà e lì si ferma", is_equal_approx(squad.ardor_of(FURETTO), half), "ardore %.2f" % squad.ardor_of(FURETTO))
	# Flèche a ardore pieno: il colpo pieno, poi resta a metà.
	var slot: int = _slot_of_move(FURETTO, FLECHE)
	var technique: TechniqueData = _techniques[slot]
	await _wait_free([FURETTO])
	squad._cooldown_left[slot] = 0.0
	squad._gain_ardor(FURETTO, _data.ardor_max)
	var at: Vector2 = squad._world_positions[FURETTO]
	_cast(slot, at + Vector2(LEAP_DISTANCE, 0.0), at + Vector2(LEAP_DISTANCE, 0.0))
	var launch: Array = await _wait_launch(slot)
	var used: Array = _used.filter(func(u: Array) -> bool: return not launch.is_empty() and u[0] == launch[2] and u[1] == slot)
	_check(group, "Flèche a ardore pieno fa il colpo pieno (x%.1f) e l'ardore resta a metà" % (1.0 + technique.ardor_damage_bonus), used.size() == 1 and _near(used[0][2], 1.0 + technique.ardor_damage_bonus) and is_equal_approx(squad.ardor_of(FURETTO), half), "ardore %.2f" % squad.ardor_of(FURETTO))
	await _wait(1.0)
	squad.set_passive(FURETTO, null)
	await _wait(_data.ardor_idle_seconds + half / _data.ardor_fade_per_second + 1.0)
	_check(group, "tolta la passiva, si spegne del tutto", is_zero_approx(squad.ardor_of(FURETTO)), "ardore %.2f" % squad.ardor_of(FURETTO))


# --- 8. Passo ardente -------------------------------------------------------------------

# Riposte, senza e con: la zona in fiamme dove atterra dura come la tecnica
# (non più il doppio); con la passiva c'è la scia di fuoco lungo lo scatto.
func _test_passo_ardente() -> void:
	var p: PassiveData = _data.stages[0].passives[1]
	var slot: int = _slot_of_move(FURETTO, RIPOSTE)
	var technique: TechniqueData = _techniques[slot]
	_check(p.display_name, "non allunga più il fuoco (nessun moltiplicatore nei dati)", p.effect == PassiveData.Effect.FIRE_STEPS and is_equal_approx(p.multiplier, 1.0) and p.width > 0.0, "moltiplicatore %.2f" % p.multiplier)
	_kill_all()
	for with: bool in [false, true]:
		var tag: String = "%s, %s" % [technique.display_name, "con la passiva" if with else "senza"]
		_current = p.display_name
		squad.set_passive(FURETTO, p if with else null)
		await _wait_free([FURETTO])
		# Il furetto lontano dal domatore, così lo scatto è lungo.
		var at: Vector2 = squad._world_positions[FURETTO]
		var start: float = _time
		_cast(slot, at, at)
		var launch: Array = await _wait_launch(slot)
		if launch.is_empty():
			_check(p.display_name, "%s: parte" % tag, false, "")
			continue
		await _wait(technique.duration + 1.0)
		var circles: Array = _tick_spans(RIPOSTE, start, TechniqueData.Shape.CIRCLE)
		var lines: Array = _tick_spans(RIPOSTE, start, TechniqueData.Shape.LINE)
		_check(p.display_name, "%s: zona in fiamme per %.1f s (come la tecnica)" % [tag, technique.duration], circles.size() == 1 and absf(circles[0][0] - technique.duration) <= TIME_TOLERANCE, _spans_text(circles))
		if with:
			var from: Vector2 = launch[1]
			_check(p.display_name, "%s: la scia di fuoco dal punto di partenza, per %.1f s" % [tag, technique.duration], lines.size() == 1 and absf(lines[0][0] - technique.duration) <= TIME_TOLERANCE and (lines[0][1] as Vector2).distance_to(from) < 0.5, _spans_text(lines))
		else:
			_check(p.display_name, "%s: nessuna scia lungo lo scatto" % tag, lines.is_empty(), _spans_text(lines))
	squad.set_passive(FURETTO, null)
	squad._set_ardor(FURETTO, 0.0)


# --- 9. Il bagliore sulla maschera -----------------------------------------------------

func _test_glow(stage: int) -> void:
	var group: String = "bagliore (stadio %d)" % (stage + 1)
	_current = group
	var glow: MeshInstance3D = squad._ardor_glows[FURETTO] if FURETTO < squad._ardor_glows.size() else null
	_check(group, "c'è un bagliore attaccato allo sprite del furetto, e solo a lui", glow != null and is_instance_valid(glow) and glow.get_parent() == squad._view_sprites[FURETTO] and squad._ardor_glows[MEDUSA] == null and squad._ardor_glows[TALPA] == null, "")
	if glow == null:
		return
	squad.set_passive(FURETTO, null)
	squad._set_ardor(FURETTO, 0.0)
	await _wait(0.1)
	_check(group, "spento a ardore zero", not glow.visible, "")
	var alphas: Array = []
	var scales: Array = []
	for share: float in [0.5, 1.0]:
		squad._ardor[FURETTO] = _data.ardor_max * share
		squad._ardor_idle[FURETTO] = 0.0
		await _wait(0.05)
		alphas.append((glow.material_override as StandardMaterial3D).albedo_color.a)
		scales.append(glow.scale.x)
	_check(group, "acceso, più forte e più grande con più ardore", glow.visible and alphas[0] > 0.0 and alphas[0] < alphas[1] and scales[0] < scales[1], "alfa %s, scala %s" % [str(alphas), str(scales)])
	var color: Color = (glow.material_override as StandardMaterial3D).albedo_color
	var fire: Color = _data.primary_type.color
	_check(group, "del colore del Fuoco", is_equal_approx(color.r, fire.r) and is_equal_approx(color.g, fire.g) and is_equal_approx(color.b, fire.b), "")
	# Al punto della maschera del disegno di questo stadio.
	var sprite: Sprite3D = squad._view_sprites[FURETTO]
	var point: Vector2 = _data.stages[stage].ardor_glow_point
	var side: Vector2 = Vector2(sprite.texture.get_width(), sprite.texture.get_height()) * sprite.pixel_size
	var expected: Vector3 = Vector3((point.x - 0.5) * side.x * (-1.0 if sprite.flip_h else 1.0), (1.0 - point.y) * side.y, glow.position.z)
	_check(group, "sulla maschera del disegno (%.2f, %.2f), specchiato con lo sprite" % [point.x, point.y], point != Vector2.ZERO and glow.position.is_equal_approx(expected), "posizione %s, attesa %s" % [glow.position, expected])
	sprite.flip_h = not sprite.flip_h
	await get_tree().process_frame
	await get_tree().process_frame
	var mirrored: bool = is_equal_approx(glow.position.x, -expected.x) and not is_zero_approx(expected.x)
	_check(group, "se lo sprite si gira, il bagliore passa dall'altra parte", mirrored, "x %.3f, prima %.3f" % [glow.position.x, expected.x])
	squad._set_ardor(FURETTO, 0.0)


# --- L'evoluzione --------------------------------------------------------------------

func _evolve_to_three() -> void:
	_current = "evoluzione"
	squad.on_stage_change_requested(FURETTO, 1, null)
	await _wait(0.2)
	squad.on_stage_change_requested(FURETTO, 2, null)
	await _wait(0.3)
	var full: Array[TechniqueData] = [RIPOSTE, BLAZE_TRAIL, FLAME_LANCE, FLECHE]
	_check("evoluzione", "allo stadio 3 arriva Flèche nel quarto posto (%s)" % _names_of(full), _has_moves(FURETTO, full), _moves_text(FURETTO))


# --- Per guardare ----------------------------------------------------------------------

func _show_pose() -> void:
	await _wait(0.5)
	if _pose == 2:
		await _evolve_to_three()
	_current = "posa %d" % _pose
	while true:
		_kill_all()
		await _wait(0.3)
		await _wait_free([FURETTO])
		var at: Vector2 = squad._world_positions[FURETTO]
		var points: PackedVector2Array = PackedVector2Array()
		for k: int in 14:
			points.append(at + Vector2.from_angle(TAU * k / 14.0) * (1.6 + 1.2 * float(k % 3)))
		if _pose == 1:
			_place(points)
			squad._set_ardor(FURETTO, 0.0)
			_frozen[FURETTO] = false
			squad._attack_timer[FURETTO] = 0.0
			await _wait(12.0)
			_frozen[FURETTO] = true
		else:
			var target: Vector2 = at + Vector2(LEAP_DISTANCE, 0.0)
			for k: int in points.size():
				points[k] = target + (points[k] - at)
			_place(points)
			var slot: int = _slot_of_move(FURETTO, FLECHE)
			squad._set_ardor(FURETTO, _data.ardor_max)
			_cast(slot, target, target)
			print("posa: lancio al frame %d" % Engine.get_process_frames())
			await _wait(4.0)


# --- Segnali registrati --------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if attack.technique == null:
		return
	if attack.can_react:
		_areas.append([Engine.get_process_frames(), shape, a, size, attack, _time])
	else:
		# Uno scatto di un'area che resta a terra (fuoco del furetto).
		var id: int = attack.get_instance_id()
		if not _ticks.has(id):
			_ticks[id] = [_time, _time, shape, a, b, attack.technique.source_file()]
		_ticks[id][1] = _time


# --- Aiuti -----------------------------------------------------------------------

func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


# La riga della lista da obiettivo del furetto per goal.
func _goal_row(goal: MoveEntry.Goal) -> MoveEntry:
	for entry: MoveEntry in _data.goal_moves:
		if entry.goal == goal:
			return entry
	return null


# Lascia partire una sola stoccata del furetto: risponde [frame, a, b] (vuoto
# se non parte).
func _one_thrust() -> Array:
	var from: int = _thrusts.size()
	_frozen[FURETTO] = false
	squad._attack_timer[FURETTO] = 0.0
	var waited: float = 0.0
	while _thrusts.size() == from and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	_frozen[FURETTO] = true
	squad._attack_timer[FURETTO] = INF
	await _wait(0.1)
	return _thrusts[from] if _thrusts.size() > from else []


# Mette nemici di prova nei punti dati, inchiodati (non si muovono).
func _place(points: PackedVector2Array) -> void:
	var first: int = horde._count
	horde.spawn(points.size(), 0)
	for k: int in points.size():
		var i: int = first + k
		horde._pos[i] = points[k]
		horde._knock[i] = Vector2.ZERO
		horde._pin_left[i] = INF


# Toglie tutti i nemici (un colpo enorme senza autore attorno al domatore).
func _kill_all() -> void:
	var at: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 1000.0, kill)


# Le aree che restano a terra di una tecnica lanciata da start: per ognuna
# [quanto è durata dal lancio, punto].
func _tick_spans(source: TechniqueData, start: float, shape: TechniqueData.Shape) -> Array:
	var spans: Array = []
	for id: int in _ticks:
		var tick: Array = _ticks[id]
		if tick[5] == source and tick[2] == shape and tick[0] >= start:
			spans.append([tick[1] - start, tick[3]])
	return spans


func _spans_text(spans: Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for span: Array in spans:
		parts.append("%.2f s" % span[0])
	return "%d (%s)" % [spans.size(), ", ".join(parts)]


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= NUMBER_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


# Aspetta che la tecnica slot parta: risponde [tempo, origine, frame, a, b]
# (vuoto se non parte).
func _wait_launch(slot: int) -> Array:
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


# Tiene fermo dov'è un mostro che si muove a scatti (LUNGE), o lo lascia di
# nuovo libero: la sua meta è dove sta già e la pausa prima del prossimo
# scatto non finisce mai.
func _stand_still(monster: int, still: bool) -> void:
	squad._waypoints[monster] = squad._offsets[monster]
	squad._check_timer[monster] = INF if still else 0.0


# Lancio pronto subito: in coda a Focus chiuso, così parte al prossimo giro
# della squadra. a e b come li darebbe la mira.
func _cast(slot: int, a: Vector2, b: Vector2) -> void:
	squad._cooldown_left[slot] = 0.0
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, a, b)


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
