extends CanvasLayer
## Scena di prova del passo M16 del piano delle mosse: la lumaca, i rovi che
## crescono. Squadra: la lumaca da sola, con le sue firme (Unfurl, poi Frond
## Fan allo stadio 3) e con Bramble Patch e Spore Burst (set_start_moves).
## Controlla:
## 1. i dati: i numeri della crescita, Unfurl che strappa, Frond Fan che fa
##    crescere, Radici profonde e Fiori di spine (al posto di Corsa verde),
##    l'obiettivo "rovi al massimo" → Flytrap, le righe della lista del Focus;
## 2. un pezzo di scia che cresce: gradini nei tempi giusti, punture e
##    larghezza che crescono, i ciuffi disegnati che crescono, poi sparisce;
## 3. il Campo di rovi lanciato da lei cresce come la scia;
## 4. l'obiettivo: una volta per gruppo (un lancio, un tratto di scia),
##    contato dal sistema Mosse; raggiunto (soglia abbassata qui) Flytrap
##    (che dal passo M24 ha il suo file) va in attesa della pausa;
## 5. Unfurl: strappa solo i rovi attorno a lei, ed è tanto più forte quanto
##    più erano cresciuti (senza rovi, rovi appena nati, metà, al massimo);
## 6. Radici profonde: chi è sui suoi rovi resta inchiodato; chi è indebolito
##    da un suo colpo che non è un rovo (Spore Burst) vola via, e anche chi è
##    stato sui rovi ma non più da un po'; senza la passiva volano via tutti;
## 7. Fiori di spine: i rovi al massimo mettono un fiore; il primo nemico che
##    lo calpesta lo fa scoppiare sui vicini; se nessuno lo calpesta
##    appassisce; al massimo count fiori; senza la passiva niente fiori;
## 8. stadio 3, Frond Fan: i rovi che le foglie toccano vanno al massimo,
##    quelli lontani no; lungo ogni foglia nascono rovi già cresciuti; con
##    Radici profonde il Frond Fan non inchioda chi lei ha solo indebolito
##    (l'errore di prima), ma inchioda chi è sui suoi rovi;
## 9. il tempo: 300 nemici e tanti rovi e fiori, quanto costano rovi e disegno.
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Rovi della lumaca: tutto come previsto (N controlli)." oppure cosa non va.
## Con -- --quit-at-end si chiude da sola.
##
## Niente al caso: nessun nemico arriva da solo; la prova li mette dove
## servono (fermi), e la scia della lumaca non si posa da sola: i pezzi di
## scia li posa la prova (con il colpo vero della lumaca), dove e quando servono.
##
## -- --pose=1: la lumaca allo stadio 2 con Fiori di spine che gira e lascia
## la scia fra i nemici (si vedono i rovi crescere e i fiori); --pose=2:
## stadio 3, Frond Fan e Unfurl ripetuti fra i rovi.

const LUMACA: int = 0
const UNFURL: TechniqueData = preload("res://data/moves/signatures/unfurl.tres")
const FROND_FAN: TechniqueData = preload("res://data/moves/signatures/frond_fan.tres")
const BRAMBLE_PATCH: TechniqueData = preload("res://data/moves/nature/bramble_patch.tres")
const SPORE_BURST: TechniqueData = preload("res://data/moves/nature/spore_burst.tres")
const FLYTRAP: TechniqueData = preload("res://data/moves/nature/flytrap.tres")
## Tolleranza relativa sui numeri; tolleranza sui tempi (secondi di gioco).
const NUMBER_TOLERANCE: float = 0.01
const TIME_TOLERANCE: float = 0.12
## Un punto "è lì" se dista meno di tanto (unità).
const SAME_POINT: float = 0.05
## Per quanti secondi di gioco aspettare al massimo un evento.
const WAIT_LIMIT: float = 5.0
## Gli HP del domatore durante le prove.
const TAMER_HP: int = 100000
## Un colpo che uccide di sicuro (nessun autore).
const KILL_DAMAGE: float = 100000000.0
## La soglia dell'obiettivo "rovi al massimo", abbassata solo qui (nei dati è 20).
const GOAL_TEST: int = 3
## I pezzi di scia posati dalla prova: quanto lunghi e per quanti secondi.
const PIECE_LENGTH: float = 0.8
const PIECE_SECONDS: float = 6.0
## Unfurl: i rovi vicini a tanto da lei, quello lontano a tanto (fuori dal cerchio).
const NEAR_PIECE: float = 1.2
const FAR_PIECE: float = 9.0
## Radici profonde: i nemici a tanto da lei; quanto almeno si deve spostare
## chi vola via, e dopo quanto si guarda.
const ROOT_DISTANCE: float = 1.6
const FLY_MIN: float = 1.0
const PUSH_WAIT: float = 0.35
## Lo stordimento senza autore che tiene fermi i nemici.
const FREEZE_SECONDS: float = 6.0
## Frond Fan: i nemici sulle strade delle foglie a tanto da lei.
const FAN_DISTANCE: float = 4.2
## Il tempo: quanti nemici, pezzi di scia e fiori, quante volte si misura, e
## quanto può costare al massimo un giro di rovi e fiori e uno di disegno (ms).
const PERF_ENEMIES: int = 300
const PERF_PIECES: int = 80
const PERF_FLOWERS: int = 6
const PERF_ROUNDS: int = 60
const PERF_MAX_MS: float = 1.0

static var _quit_at_end: bool = false
static var _pose: int = 0

@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var tamer: Tamer
@export var evolution: EvolutionSystem
@export var moves: MovesSystem
@export var hud: Hud
@export var view: BrambleView

var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _data: MonsterData
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _time: float = 0.0
var _label: Label
var _current: String = ""
var _offered: bool = false
# La scia della lumaca non si posa da sola (la posa la prova).
var _trail_frozen: bool = true
var _goal_entry: MoveEntry

# Quello che si registra (frame = Engine.get_process_frames()).
var _launches: Dictionary = {}  # slot -> [tempo, origine, a, b, frame]
var _areas: Array = []  # [frame, forma, a, b, misura, colpo, tempo, danno in quel momento]
var _grown: Array = []  # [frame, tempo, id, forma, a, b, misura, gradino, gradini]
var _removed: Array = []  # [frame, tempo, id, strappato]
var _maxed: Array = []  # [frame, tempo, mostro]
var _stripped: Array = []  # [frame, mostro, quanti, crescita]
var _blooms: Array = []  # [frame, tempo, id, centro]
var _gone: Array = []  # [frame, tempo, id, scoppiato]
var _goals: Array = []  # [frame, mostro, riga]
var _reported: Array = []  # [frame, punto, danno]


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_data = squad_members[LUMACA]
	for entry: MoveEntry in _data.goal_moves:
		if entry.goal == MoveEntry.Goal.BRAMBLES_MAXED:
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
	combat.area_damage_requested.connect(func(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
		_areas.append([Engine.get_process_frames(), shape, a, b, size, attack, _time, attack.damage]))
	combat.bramble_grown.connect(func(id: int, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, level: int, steps: int, _left: float, _color: Color) -> void:
		_grown.append([Engine.get_process_frames(), _time, id, shape, a, b, size, level, steps]))
	combat.bramble_removed.connect(func(id: int, stripped: bool) -> void: _removed.append([Engine.get_process_frames(), _time, id, stripped]))
	combat.brambles_maxed.connect(func(source: int) -> void: _maxed.append([Engine.get_process_frames(), _time, source]))
	combat.brambles_stripped.connect(func(source: int, count: int, growth: float) -> void: _stripped.append([Engine.get_process_frames(), source, count, growth]))
	combat.flower_bloomed.connect(func(id: int, center: Vector2, _seconds: float, _color: Color) -> void: _blooms.append([Engine.get_process_frames(), _time, id, center]))
	combat.flower_gone.connect(func(id: int, popped: bool) -> void: _gone.append([Engine.get_process_frames(), _time, id, popped]))
	horde.enemies_hit.connect(_on_enemies_hit)
	moves.goal_reached.connect(func(monster: int, entry: MoveEntry) -> void: _goals.append([Engine.get_process_frames(), monster, entry]))
	evolution.evolution_offered.connect(func(_monster: int, _monster_data: MonsterData, _from: int, _to: int, _how: String) -> void: _offered = true)
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	squad.set_start_moves(LUMACA, [BRAMBLE_PATCH, SPORE_BURST] as Array[TechniqueData])
	squad.on_squad_chosen(squad_members)
	if _pose > 0:
		_show_pose.call_deferred()
	else:
		_run.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	# La scia non si posa da sola: il punto da cui comincia il prossimo pezzo
	# segue la lumaca (in un frame non fa mai abbastanza strada).
	if _trail_frozen and squad._trail_anchor.size() > LUMACA:
		squad._trail_anchor[LUMACA] = squad._world_positions[LUMACA]
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)
	_label.text = "Lumaca: i rovi che crescono\n%s\n%s" % [_current, moves.goal_text(LUMACA)]


# --- Il giro delle prove ------------------------------------------------------

func _run() -> void:
	print("Rovi della lumaca: squadra %s." % _data.name_at(0))
	await _wait(1.0)
	# Ferma: così i rovi posati attorno a lei restano attorno a lei.
	_data.move_speed = 0.0
	_test_data()
	if _goal_entry == null:
		_report()
		return
	_goal_entry.goal_count = GOAL_TEST
	await _test_growth()
	await _test_patch()
	await _test_groups()
	await _test_unfurl()
	await _evolve_to(1)
	await _test_deep_roots(true)
	await _test_deep_roots(false)
	await _test_flowers()
	await _evolve_to(2)
	await _test_fan()
	await _test_fan_roots()
	await _test_time()
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Rovi della lumaca: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Rovi della lumaca: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_current = "finito: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()


# --- 1. I dati -------------------------------------------------------------------

func _test_data() -> void:
	var group: String = "dati"
	_check(group, "la lumaca: rovi al massimo in %.1f s, in %d gradini; al massimo punture x%.1f e larghi x%.1f" % [_data.bramble_grow_seconds, _data.bramble_growth_steps, _data.bramble_max_damage_multiplier, _data.bramble_max_size_multiplier], _data.bramble_grow_seconds > 0.0 and _data.bramble_growth_steps >= 1 and _data.bramble_max_damage_multiplier > 1.0 and _data.bramble_max_size_multiplier > 1.0, "")
	_check(group, "la scia (%.1f s a terra) arriva al massimo prima di sparire" % _data.base_trail_seconds, _data.base_trail_seconds > _data.bramble_grow_seconds, "")
	_check(group, "Unfurl strappa i rovi: danno fino a x%.1f e spinta fino a x%.1f" % [1.0 + UNFURL.strip_damage_bonus, 1.0 + UNFURL.strip_knockback_bonus], UNFURL.strips_brambles and UNFURL.strip_damage_bonus > 0.0 and UNFURL.strip_knockback_bonus > 0.0 and not UNFURL.grows_brambles, "")
	_check(group, "Frond Fan fa crescere i rovi dove passa e ne fa nascere di già cresciuti (a %.0f%%)" % (FROND_FAN.bramble_start_growth * 100.0), FROND_FAN.grows_brambles and not FROND_FAN.strips_brambles and FROND_FAN.bramble_seconds > 0.0 and FROND_FAN.bramble_width > 0.0 and FROND_FAN.bramble_damage_per_second > 0.0 and FROND_FAN.bramble_start_growth > 0.0, "")
	var stage_2: StageData = _data.stages[1]
	var roots: PassiveData = stage_2.passives[0]
	var flowers: PassiveData = stage_2.passives[1]
	_check(group, "stadio 2: Radici profonde (sui suoi rovi da meno di %.1f s) e Fiori di spine al posto di Corsa verde" % roots.interval, roots.effect == PassiveData.Effect.DEEP_ROOTS and roots.interval > 0.0 and flowers.display_name == "Fiori di spine" and flowers.effect == PassiveData.Effect.THORN_FLOWERS and flowers.count > 0 and flowers.seconds > 0.0 and flowers.width > 0.0 and flowers.radius > 0.0 and flowers.damage > 0.0, "%s, %s" % [roots.display_name, flowers.display_name])
	_check(group, "l'obiettivo \"rovi al massimo %d volte\" → Flytrap si conta (Flytrap ha il suo file dal passo M24)" % _goal_entry.goal_count if _goal_entry != null else "c'è l'obiettivo dei rovi al massimo", _goal_entry != null and _goal_entry.planned_name == "Flytrap" and _goal_entry.move == FLYTRAP and MovesSystem.COUNTED_GOALS.has(MoveEntry.Goal.BRAMBLES_MAXED), "")
	var unfurl_text: String = TechniqueInfo.describe(_techniques[_slot_of_move(LUMACA, UNFURL)]) if _slot_of_move(LUMACA, UNFURL) != -1 else ""
	var fan_text: String = TechniqueInfo.describe(FROND_FAN)
	_check(group, "nella lista del Focus: Unfurl \"strappa i rovi attorno\", Frond Fan \"fa crescere i rovi dove passa\"", unfurl_text.contains("strappa i rovi attorno") and fan_text.contains("fa crescere i rovi dove passa"), "%s | %s" % [unfurl_text, fan_text])
	_check(group, "l'HUD dice il prossimo obiettivo: %s" % moves.goal_text(LUMACA), moves.goal_text(LUMACA).begins_with("Rovi al massimo 0/"), moves.goal_text(LUMACA))


# --- 2. Un pezzo di scia che cresce ---------------------------------------------

func _test_growth() -> void:
	var group: String = "scia che cresce"
	_current = group
	var steps: int = _data.bramble_growth_steps
	var step_seconds: float = _data.bramble_grow_seconds / steps
	var at: Vector2 = _lumaca_world() + _away_from_tamer() * 3.0
	var enemy: int = _place([at])[0]
	var start_frame: int = Engine.get_process_frames()
	var piece: Array = _drop_piece(at - Vector2(PIECE_LENGTH * 0.5, 0.0), at + Vector2(PIECE_LENGTH * 0.5, 0.0), _data.base_trail_seconds)
	var id: int = piece[0]
	var sting: float = piece[2]
	var width: float = piece[3]
	var born: float = piece[4]
	var scale_small: float = view.tuft_scale_of(id)
	await _wait(step_seconds * 0.5)
	var drawn_small: float = view.tuft_scale_of(id)
	await _wait(_data.bramble_grow_seconds + 0.2 - step_seconds * 0.5)
	var drawn_big: float = view.tuft_scale_of(id)
	await _wait(_data.base_trail_seconds - _data.bramble_grow_seconds + 0.2)
	var events: Array = _grown.filter(func(g: Array) -> bool: return g[2] == id)
	var levels_ok: bool = events.size() == steps + 1
	var detail: PackedStringArray = PackedStringArray()
	for k: int in events.size():
		var e: Array = events[k]
		var share: float = float(k) / steps
		detail.append("gradino %d a %.2f s, larga %.2f" % [e[7], e[1] - born, e[6]])
		levels_ok = levels_ok and e[7] == k and e[8] == steps and absf(e[1] - born - k * step_seconds) <= TIME_TOLERANCE and _near(e[6], width * lerpf(1.0, _data.bramble_max_size_multiplier, share)) and e[3] == TechniqueData.Shape.LINE
	_check(group, "nasce al gradino 0 e cresce di un gradino ogni %.1f s fino al %d, sempre più larga (fino a x%.1f)" % [step_seconds, steps, _data.bramble_max_size_multiplier], levels_ok, "; ".join(detail))
	# Le punture: ognuna col danno del gradino a cui era il rovo in quel frame.
	var stings: Array = _areas.filter(func(h: Array) -> bool: return h[0] > start_frame and (h[2] as Vector2).distance_to(piece[1]) < SAME_POINT and (h[5] as AttackInfo).thorns)
	var stings_ok: bool = stings.size() >= 4
	var by_level: Dictionary = {}
	for h: Array in stings:
		var level: int = _level_at(events, h[0])
		var attack: AttackInfo = h[5]
		var expected: float = sting * lerpf(1.0, _data.bramble_max_damage_multiplier, float(level) / steps)
		stings_ok = stings_ok and _near(h[7], expected) and attack.source == LUMACA and attack.technique == null and h[1] == TechniqueData.Shape.LINE and _near(h[4], events[level][6] if level < events.size() else -1.0)
		by_level[level] = "%.2f" % h[7]
	_check(group, "punge sempre più forte: %.2f al gradino 0, x%.1f al massimo; quanto è larga la puntura segue il gradino" % [sting, _data.bramble_max_damage_multiplier], stings_ok and by_level.size() == steps + 1, "%d punture, per gradino %s" % [stings.size(), by_level])
	var hit_big: bool = _reported.any(func(r: Array) -> bool: return r[0] > start_frame and (r[1] as Vector2).distance_to(horde._pos[enemy]) < SAME_POINT and _near(r[2], sting * _data.bramble_max_damage_multiplier))
	_check(group, "l'orda toglie al nemico sopra il danno del rovo al massimo", hit_big, "")
	var gone: Array = _removed.filter(func(r: Array) -> bool: return r[2] == id)
	_check(group, "dopo %.1f s sparisce (non strappato)" % _data.base_trail_seconds, gone.size() == 1 and not gone[0][3] and absf(gone[0][1] - born - _data.base_trail_seconds) <= TIME_TOLERANCE, "%s" % str(gone))
	_check(group, "a schermo i ciuffi crescono (%.2f appena nato, %.2f a metà del primo gradino, %.2f al massimo) e poi spariscono" % [scale_small, drawn_small, drawn_big], drawn_small > 0.0 and drawn_big > drawn_small * 1.5 and view.tuft_scale_of(id) == 0.0, "")
	await _wait(0.5)
	_check(group, "appassiti, non resta nessun ciuffo", view.tuft_count() == 0, "%d ciuffi" % view.tuft_count())
	var count: int = moves.goal_count(LUMACA, MoveEntry.Goal.BRAMBLES_MAXED)
	_check(group, "arrivato al massimo conta una volta per l'obiettivo (HUD: %s)" % moves.goal_text(LUMACA), count == 1 and moves.goal_text(LUMACA).begins_with("Rovi al massimo 1/%d → Flytrap" % GOAL_TEST), "contato %d" % count)
	await _clear()


# --- 3. Il Campo di rovi --------------------------------------------------------

func _test_patch() -> void:
	var group: String = "Campo di rovi"
	_current = group
	var slot: int = _slot_of_move(LUMACA, BRAMBLE_PATCH)
	var technique: TechniqueData = _techniques[slot]
	var maxed_before: int = _maxed.size()
	var start_frame: int = Engine.get_process_frames()
	var launch: Array = await _cast_at(slot, _lumaca_world(), _lumaca_world())
	if launch.is_empty():
		_check(group, "parte", false, "")
		return
	await _wait(technique.duration + 0.3)
	var events: Array = _grown.filter(func(g: Array) -> bool: return g[0] >= start_frame and g[3] != TechniqueData.Shape.LINE)
	var steps: int = _data.bramble_growth_steps
	var ok: bool = events.size() == steps + 1
	for k: int in events.size():
		ok = ok and events[k][7] == k and (events[k][4] as Vector2).distance_to(launch[2]) < SAME_POINT and _near(events[k][6], technique.radius * lerpf(1.0, _data.bramble_max_size_multiplier, float(k) / steps))
	_check(group, "il cerchio attorno a lei cresce come la scia (raggio %.2f fino a x%.1f)" % [technique.radius, _data.bramble_max_size_multiplier], ok, "%d gradini" % events.size())
	var tick: float = technique.damage_per_second * CombatSystem.BURN_TICK
	var stings: Array = _areas.filter(func(h: Array) -> bool: return h[0] > launch[4] and (h[2] as Vector2).distance_to(launch[2]) < SAME_POINT and (h[5] as AttackInfo).thorns and (h[5] as AttackInfo).technique == technique)
	var stings_ok: bool = stings.size() >= 10
	for h: Array in stings:
		var level: int = _level_at(events, h[0])
		stings_ok = stings_ok and _near(h[7], tick * lerpf(1.0, _data.bramble_max_damage_multiplier, float(level) / steps))
	_check(group, "punge sempre più forte (%.2f, poi fino a x%.1f), della lumaca" % [tick, _data.bramble_max_damage_multiplier], stings_ok, "%d punture" % stings.size())
	_check(group, "arrivato al massimo conta una volta (un gruppo per lancio)", _maxed.size() == maxed_before + 1, "%d volte" % (_maxed.size() - maxed_before))
	await _clear()


# --- 4. L'obiettivo: una volta per gruppo --------------------------------------

# Tre pezzi di scia: il primo e il secondo (posato prima che il primo arrivi
# al massimo) sono lo stesso tratto; il terzo, posato dopo, è un tratto nuovo.
func _test_groups() -> void:
	var group: String = "rovi al massimo"
	_current = group
	var origin: Vector2 = _lumaca_world() + _away_from_tamer() * 4.0
	var side: Vector2 = _away_from_tamer().orthogonal()
	var before: int = _maxed.size()
	var goals_before: int = _goals.size()
	var count_before: int = moves.goal_count(LUMACA, MoveEntry.Goal.BRAMBLES_MAXED)
	var t0: float = _time
	_drop_piece(origin, origin + side * PIECE_LENGTH, PIECE_SECONDS)
	await _wait(1.0)
	_drop_piece(origin + side * 2.0, origin + side * (2.0 + PIECE_LENGTH), PIECE_SECONDS)
	await _wait(_data.bramble_grow_seconds - 1.0 + 0.15)
	var after_first: int = _maxed.size() - before
	await _wait(0.1)
	_drop_piece(origin + side * 4.0, origin + side * (4.0 + PIECE_LENGTH), PIECE_SECONDS)
	await _wait(1.0 + 0.15)
	var after_second: int = _maxed.size() - before
	await _wait(_data.bramble_grow_seconds - 1.0)
	var after_third: int = _maxed.size() - before
	var times: PackedStringArray = PackedStringArray()
	for m: Array in _maxed.slice(before):
		times.append("%.2f s" % (m[1] - t0))
	_check(group, "il primo pezzo al massimo conta", after_first == 1, "dopo il primo: %d" % after_first)
	_check(group, "il secondo, posato prima, è lo stesso tratto: al massimo non conta", after_second == 1, "dopo il secondo: %d (%s)" % [after_second, ", ".join(times)])
	_check(group, "il terzo, posato dopo, è un tratto nuovo: conta", after_third == 2, "dopo il terzo: %d (%s)" % [after_third, ", ".join(times)])
	var count: int = moves.goal_count(LUMACA, MoveEntry.Goal.BRAMBLES_MAXED)
	var reached: Array = _goals.slice(goals_before).filter(func(g: Array) -> bool: return g[1] == LUMACA and (g[2] as MoveEntry) == _goal_entry)
	_check(group, "il sistema Mosse li conta (%d → %d) e l'obiettivo (abbassato a %d) è raggiunto una volta" % [count_before, count, GOAL_TEST], count == GOAL_TEST and reached.size() == 1, "contati %d, raggiunto %d volte" % [count, reached.size()])
	# Dal passo M24 Flytrap ha il suo file: raggiunto l'obiettivo, va in attesa.
	_check(group, "Flytrap va in attesa della pausa (una volta)", moves.pending_moves(LUMACA).size() == 1 and moves.pending_moves(LUMACA)[0] == FLYTRAP, "%d in attesa" % moves.pending_moves(LUMACA).size())
	await _clear()


# --- 5. Unfurl -------------------------------------------------------------------

func _test_unfurl() -> void:
	var slot: int = _slot_of_move(LUMACA, UNFURL)
	var technique: TechniqueData = _techniques[slot]
	await _unfurl_case("Unfurl senza rovi", slot, technique, 0, 0, 0.0)
	await _unfurl_case("Unfurl con rovi appena nati", slot, technique, 2, 0, 0.0)
	await _unfurl_case("Unfurl con rovi a metà", slot, technique, 1, 1, 0.5)
	await _unfurl_case("Unfurl con rovi al massimo", slot, technique, 0, 2, 1.0)


# fresh pezzi appena nati e grown pezzi al massimo attorno a lei, uno lontano;
# growth = quanto erano cresciuti in media.
func _unfurl_case(group: String, slot: int, technique: TechniqueData, fresh: int, grown: int, growth: float) -> void:
	_current = group
	var center: Vector2 = _lumaca_world()
	var ids: PackedInt32Array = PackedInt32Array()
	var far: Array = _drop_piece(center + Vector2(FAR_PIECE, 0.0), center + Vector2(FAR_PIECE + PIECE_LENGTH, 0.0), PIECE_SECONDS)
	for k: int in grown:
		var dir: Vector2 = Vector2.from_angle(TAU * k / 3.0)
		ids.append(_drop_piece(center + dir * NEAR_PIECE, center + dir * (NEAR_PIECE + PIECE_LENGTH), PIECE_SECONDS, true)[0])
	for k: int in fresh:
		var dir: Vector2 = Vector2.from_angle(TAU * (k + 0.5) / 3.0)
		ids.append(_drop_piece(center + dir * NEAR_PIECE, center + dir * (NEAR_PIECE + PIECE_LENGTH), PIECE_SECONDS)[0])
	var stripped_before: int = _stripped.size()
	var launch: Array = await _cast_at(slot, _lumaca_world(), _lumaca_world())
	if launch.is_empty():
		_check(group, "parte", false, "")
		return
	var hits: Array = _areas.filter(func(h: Array) -> bool: return h[0] == launch[4] and (h[5] as AttackInfo).technique == technique and (h[5] as AttackInfo).can_react)
	var strip: Array = _stripped.slice(stripped_before)
	var expected_count: int = fresh + grown
	_check(group, "strappa i %d rovi attorno a lei, cresciuti in media %.0f%%" % [expected_count, growth * 100.0], strip.size() == 1 and strip[0][2] == expected_count and absf(strip[0][3] - growth) < 0.01, "%s" % str(strip))
	var removed: Array = _removed.filter(func(r: Array) -> bool: return r[0] == launch[4] and r[3])
	var removed_ids: PackedInt32Array = PackedInt32Array()
	for r: Array in removed:
		removed_ids.append(r[2])
	var all_gone: bool = removed.size() == expected_count
	for id: int in ids:
		all_gone = all_gone and removed_ids.has(id)
	_check(group, "spariscono strappati (anche a schermo), quello lontano resta", all_gone and not removed_ids.has(far[0]) and combat._brambles.any(func(b: CombatSystem.Bramble) -> bool: return b.id == far[0]), "strappati %s" % str(removed_ids))
	var damage: float = technique.damage * (1.0 + technique.strip_damage_bonus * growth)
	var knock: float = technique.knockback_distance * (1.0 + technique.strip_knockback_bonus * growth)
	var ok: bool = hits.size() == 1 and _near((hits[0][5] as AttackInfo).damage, damage) and _near((hits[0][5] as AttackInfo).knockback, knock) and _near(hits[0][4], technique.radius)
	_check(group, "l'onda fa %.2f di danno (x%.1f) e spinge di %.2f (x%.2f), raggio %.2f" % [damage, damage / technique.damage, knock, knock / technique.knockback_distance, technique.radius], ok, "colpi %d: %s" % [hits.size(), ", ".join(hits.map(func(h: Array) -> String: return "danno %.2f spinta %.2f" % [(h[5] as AttackInfo).damage, (h[5] as AttackInfo).knockback]))])
	await _clear()


# --- 6. Radici profonde ------------------------------------------------------------

# Tre nemici fermi attorno a lei: A su un suo rovo (punto da poco), B
# indebolito da Spore Burst (un suo colpo che non è un rovo), C stato su un
# suo rovo che è sparito da più di interval secondi. Poi Unfurl li spinge.
func _test_deep_roots(with: bool) -> void:
	var roots: PassiveData = _data.stages[1].passives[0]
	var group: String = roots.display_name + (" (con la passiva)" if with else " (senza)")
	_current = group
	squad.set_passive(LUMACA, roots if with else null)
	var spore: int = _slot_of_move(LUMACA, SPORE_BURST)
	var unfurl: int = _slot_of_move(LUMACA, UNFURL)
	var center: Vector2 = _lumaca_world()
	var away: Vector2 = _away_from_tamer()
	var spot_a: Vector2 = center + away.rotated(deg_to_rad(100.0)) * ROOT_DISTANCE
	var spot_b: Vector2 = center + away * ROOT_DISTANCE
	var spot_c: Vector2 = center + away.rotated(deg_to_rad(-100.0)) * ROOT_DISTANCE
	var placed: PackedInt32Array = _place([spot_a, spot_b, spot_c], false)
	_freeze()
	# C: un rovo sotto di lui che dura poco e sparisce prima della spinta.
	_drop_piece(spot_c - away.orthogonal() * 0.4, spot_c + away.orthogonal() * 0.4, 0.6)
	await _wait(0.6 + roots.interval + 0.3)
	# B: Spore Burst verso di lui (lo indebolisce, il colpo è suo).
	var launch: Array = await _cast_at(spore, center, center + away * SPORE_BURST.attack_range)
	var b_weak: bool = horde.status_of(placed[1]) & Horde.STATUS_WEAKENED != 0 and horde._thorn_source[placed[1]] != LUMACA
	# A: un rovo sotto di lui, che lo punge prima della spinta.
	_drop_piece(spot_a - away.rotated(deg_to_rad(100.0)).orthogonal() * 0.4, spot_a + away.rotated(deg_to_rad(100.0)).orthogonal() * 0.4, PIECE_SECONDS)
	await _wait(0.6)
	var a_on: bool = horde._thorn_source[placed[0]] == LUMACA
	_check(group, "preparazione: A punto dal suo rovo, B indebolito da Spore Burst (non dai rovi), C stato sui rovi da più di %.1f s" % roots.interval, not launch.is_empty() and a_on and b_weak and horde._thorn_source[placed[2]] == LUMACA, "A sui rovi %s, B indebolito %s" % [a_on, b_weak])
	var starts: PackedVector2Array = PackedVector2Array([horde._pos[placed[0]], horde._pos[placed[1]], horde._pos[placed[2]]])
	await _cast_at(unfurl, _lumaca_world(), _lumaca_world())
	await _wait(PUSH_WAIT)
	var moved: PackedFloat32Array = PackedFloat32Array()
	for k: int in 3:
		moved.append(horde._pos[placed[k]].distance_to(starts[k]))
	var detail: String = "spostati: A %.2f, B %.2f, C %.2f" % [moved[0], moved[1], moved[2]]
	if with:
		_check(group, "A, sui suoi rovi, resta inchiodato sul posto (%.1f s)" % roots.seconds, moved[0] < SAME_POINT and horde._pin_left[placed[0]] > 0.0, detail)
		_check(group, "B, indebolito da lei ma non sui rovi, vola via", moved[1] >= FLY_MIN, detail)
		_check(group, "C, sui rovi ma da più di %.1f s, vola via" % roots.interval, moved[2] >= FLY_MIN, detail)
	else:
		_check(group, "senza la passiva volano via tutti e tre", moved[0] >= FLY_MIN and moved[1] >= FLY_MIN and moved[2] >= FLY_MIN, detail)
	squad.set_passive(LUMACA, null)
	await _clear()


# --- 7. Fiori di spine -------------------------------------------------------------

func _test_flowers() -> void:
	var flowers: PassiveData = _data.stages[1].passives[1]
	var group: String = flowers.display_name
	_current = group
	squad.set_passive(LUMACA, flowers)
	var origin: Vector2 = _lumaca_world() + _away_from_tamer() * 4.0
	var side: Vector2 = _away_from_tamer().orthogonal()
	var blooms_before: int = _blooms.size()
	var piece: Array = _drop_piece(origin - side * PIECE_LENGTH * 0.5, origin + side * PIECE_LENGTH * 0.5, PIECE_SECONDS)
	await _wait(_data.bramble_grow_seconds + 0.15)
	var blooms: Array = _blooms.slice(blooms_before)
	var maxed_at: Array = _grown.filter(func(g: Array) -> bool: return g[2] == piece[0] and g[7] == _data.bramble_growth_steps)
	_check(group, "arrivato al massimo, il rovo mette un fiore nel suo mezzo, nello stesso frame", blooms.size() == 1 and not maxed_at.is_empty() and blooms[0][0] == maxed_at[0][0] and (blooms[0][3] as Vector2).distance_to(origin) < SAME_POINT, "%d fiori" % blooms.size())
	_check(group, "il fiore si vede", view.flower_count() == 1, "%d fiori a schermo" % view.flower_count())
	if blooms.size() != 1:
		squad.set_passive(LUMACA, null)
		await _clear()
		return
	var id: int = blooms[0][2]
	# Due nemici fermi: uno vicino (dentro lo scoppio, fuori da dove scatta),
	# uno lontano; nessuno lo calpesta.
	var near_at: Vector2 = origin + _away_from_tamer() * (flowers.width + 0.9)
	var far_at: Vector2 = origin + _away_from_tamer() * (flowers.radius + 1.5)
	var placed: PackedInt32Array = _place([near_at, far_at])
	await _wait(0.5)
	_check(group, "finché nessuno lo calpesta resta", _gone.filter(func(g: Array) -> bool: return g[2] == id).is_empty(), "")
	var frame: int = Engine.get_process_frames()
	_place([origin + _away_from_tamer() * 0.2])
	await _wait(0.2)
	var gone: Array = _gone.filter(func(g: Array) -> bool: return g[2] == id)
	var burst: Array = _areas.filter(func(h: Array) -> bool: return h[0] >= frame and h[1] == TechniqueData.Shape.CIRCLE and (h[2] as Vector2).distance_to(origin) < SAME_POINT and _near(h[4], flowers.radius))
	var attack: AttackInfo = burst[0][5] if burst.size() == 1 else null
	_check(group, "il primo nemico che lo calpesta lo fa scoppiare: %.0f di Natura entro %.1f, della lumaca" % [flowers.damage, flowers.radius], gone.size() == 1 and gone[0][3] and attack != null and _near(attack.damage, flowers.damage) and attack.source == LUMACA and attack.attack_type == _data.primary_type, "%d scoppi" % burst.size())
	var hit_near: bool = burst.size() == 1 and _was_hit(horde._pos[placed[0]], burst[0][0], flowers.damage)
	var hit_far: bool = burst.size() == 1 and _was_hit(horde._pos[placed[1]], burst[0][0], flowers.damage)
	_check(group, "la pioggia di spine prende il vicino, non il lontano", hit_near and not hit_far, "vicino %s, lontano %s" % [hit_near, hit_far])
	await _wait(0.5)
	_check(group, "scoppiato, a schermo non c'è più", view.flower_count() == 0, "%d fiori" % view.flower_count())
	await _clear()
	# Un fiore che nessuno calpesta appassisce dopo seconds.
	blooms_before = _blooms.size()
	_drop_piece(origin - side * PIECE_LENGTH * 0.5, origin + side * PIECE_LENGTH * 0.5, flowers.seconds + _data.bramble_grow_seconds + 1.0)
	await _wait(_data.bramble_grow_seconds + 0.15)
	blooms = _blooms.slice(blooms_before)
	if blooms.size() == 1:
		var born: float = blooms[0][1]
		await _wait(flowers.seconds + 0.2)
		var wilted: Array = _gone.filter(func(g: Array) -> bool: return g[2] == blooms[0][2])
		_check(group, "se nessuno lo calpesta appassisce dopo %.0f s" % flowers.seconds, wilted.size() == 1 and not wilted[0][3] and absf(wilted[0][1] - born - flowers.seconds) <= TIME_TOLERANCE, "%s" % str(wilted))
	else:
		_check(group, "un altro tratto al massimo, un altro fiore", false, "%d fiori" % blooms.size())
	await _clear()
	# Al massimo count fiori insieme: il più vecchio sparisce.
	var gone_before: int = _gone.size()
	blooms_before = _blooms.size()
	for k: int in flowers.count + 1:
		combat._bloom(origin + side * k, LUMACA, flowers)
	var made: Array = _blooms.slice(blooms_before)
	var dropped: Array = _gone.slice(gone_before)
	_check(group, "al massimo %d fiori insieme: con uno in più sparisce il più vecchio" % flowers.count, made.size() == flowers.count + 1 and dropped.size() == 1 and dropped[0][2] == made[0][2] and not dropped[0][3] and combat._flowers.size() == flowers.count, "%d nati, %d spariti" % [made.size(), dropped.size()])
	await _clear()
	# Senza la passiva niente fiori.
	squad.set_passive(LUMACA, null)
	blooms_before = _blooms.size()
	_drop_piece(origin, origin + side * PIECE_LENGTH, PIECE_SECONDS)
	await _wait(_data.bramble_grow_seconds + 0.2)
	_check(group + " (senza)", "i rovi al massimo non mettono fiori", _blooms.size() == blooms_before, "%d fiori" % (_blooms.size() - blooms_before))
	await _clear()


# --- 8. Frond Fan ------------------------------------------------------------------

func _test_fan() -> void:
	var group: String = "Frond Fan"
	_current = group
	var slot: int = _slot_of_move(LUMACA, FROND_FAN)
	_check(group, "allo stadio 3 arriva la firma Frond Fan", slot != -1, _moves_text(LUMACA))
	if slot == -1:
		return
	var technique: TechniqueData = _techniques[slot]
	var center: Vector2 = _lumaca_world()
	var aim: Vector2 = _away_from_tamer()
	# Un pezzo di scia appena nato di traverso sulla strada della foglia di
	# mezzo, e uno dietro di lei (nessuna foglia lo tocca).
	var crossed: Array = _drop_piece(center + aim * 5.0 - aim.orthogonal() * 0.4, center + aim * 5.0 + aim.orthogonal() * 0.4, PIECE_SECONDS)
	var behind: Array = _drop_piece(center - aim * 3.0 - aim.orthogonal() * 0.4, center - aim * 3.0 + aim.orthogonal() * 0.4, PIECE_SECONDS)
	var maxed_before: int = _maxed.size()
	var grown_before: int = _grown.size()
	var launch: Array = await _cast_at(slot, center, center + aim * technique.attack_range)
	if launch.is_empty():
		_check(group, "parte", false, "")
		return
	var now: Array = _grown.slice(grown_before)
	var crossed_up: Array = now.filter(func(g: Array) -> bool: return g[2] == crossed[0])
	var behind_up: Array = now.filter(func(g: Array) -> bool: return g[2] == behind[0])
	_check(group, "il rovo che una foglia tocca va subito al massimo, nel frame del lancio", crossed_up.size() == 1 and crossed_up[0][7] == _data.bramble_growth_steps and crossed_up[0][0] == launch[4], "%s" % str(crossed_up))
	_check(group, "quello che nessuna foglia tocca non cresce", behind_up.is_empty(), "%s" % str(behind_up))
	# I rovi nuovi lungo le foglie.
	var planted: Array = now.filter(func(g: Array) -> bool: return g[2] != crossed[0] and g[2] != behind[0] and g[0] == launch[4])
	var tip: Vector2 = launch[2]
	var steps: int = _data.bramble_growth_steps
	var start_level: int = floori(technique.bramble_start_growth * steps + 0.0001)
	var planted_ok: bool = planted.size() == technique.hits
	for g: Array in planted:
		var from: Vector2 = g[4]
		var to: Vector2 = g[5]
		planted_ok = planted_ok and g[3] == TechniqueData.Shape.LINE and g[7] == start_level and _near(from.distance_to(tip), technique.attack_range * technique.bramble_from) and _near(to.distance_to(tip), technique.attack_range) and _near(g[6], technique.bramble_width * lerpf(1.0, _data.bramble_max_size_multiplier, float(start_level) / steps))
	_check(group, "lungo ognuna delle %d foglie nascono rovi (da %.0f%% della gittata alla fine, larghi %.2f), già al gradino %d" % [technique.hits, technique.bramble_from * 100.0, technique.bramble_width, start_level], planted_ok, "%d rovi nuovi" % planted.size())
	await _wait(_data.bramble_grow_seconds / steps + 0.15)
	# La prima puntura di ogni rovo nuovo (prima che cresca ancora).
	var first_ticks: Array = _areas.filter(func(h: Array) -> bool: return h[0] > launch[4] and h[1] == TechniqueData.Shape.LINE and (h[5] as AttackInfo).technique == technique and (h[5] as AttackInfo).thorns and planted.any(func(g: Array) -> bool: return (g[4] as Vector2).distance_to(h[2]) < SAME_POINT)).slice(0, technique.hits)
	var tick: float = technique.bramble_damage_per_second * CombatSystem.BURN_TICK * lerpf(1.0, _data.bramble_max_damage_multiplier, float(start_level) / steps)
	_check(group, "pungono come rovi (%.2f a scatto al gradino %d), della lumaca, senza spinta" % [tick, start_level], first_ticks.size() == technique.hits and first_ticks.all(func(h: Array) -> bool: return _near(h[7], tick) and (h[5] as AttackInfo).knockback == 0.0 and (h[5] as AttackInfo).source == LUMACA and _near(h[4], planted[0][6])), "%d punture: %s" % [first_ticks.size(), ", ".join(first_ticks.map(func(h: Array) -> String: return "%.2f" % h[7]))])
	var counted: int = _maxed.size() - maxed_before
	_check(group, "per l'obiettivo: il tratto toccato conta subito, i rovi nuovi una volta quando arrivano al massimo", counted == 2, "%d volte" % counted)
	await _clear()


# Radici profonde (forzata allo stadio 3): il Frond Fan non inchioda E1, che
# lei ha solo indebolito con Spore Burst (prima sì: era l'errore), e inchioda
# E2, che è sui suoi rovi. Ognuno sulla strada di una foglia sola.
func _test_fan_roots() -> void:
	var roots: PassiveData = _data.stages[1].passives[0]
	var group: String = "Frond Fan con %s" % roots.display_name
	_current = group
	squad.set_passive(LUMACA, roots)
	var fan: int = _slot_of_move(LUMACA, FROND_FAN)
	var spore: int = _slot_of_move(LUMACA, SPORE_BURST)
	if fan == -1 or spore == -1:
		_check(group, "ha Frond Fan e Spore Burst", false, _moves_text(LUMACA))
		return
	var technique: TechniqueData = _techniques[fan]
	var center: Vector2 = _lumaca_world()
	var aim: Vector2 = _away_from_tamer()
	var half: float = deg_to_rad(technique.angle_degrees) * 0.5
	var spot_1: Vector2 = center + aim * FAN_DISTANCE
	var edge: Vector2 = aim.rotated(-half)
	var spot_2: Vector2 = center + edge * FAN_DISTANCE
	var placed: PackedInt32Array = _place([spot_1, spot_2], false)
	_freeze()
	await _cast_at(spore, center, center + aim * SPORE_BURST.attack_range)
	_drop_piece(spot_2 - edge.orthogonal() * 0.4, spot_2 + edge.orthogonal() * 0.4, PIECE_SECONDS)
	await _wait(0.6)
	var e1_weak: bool = horde.status_of(placed[0]) & Horde.STATUS_WEAKENED != 0 and horde._thorn_source[placed[0]] != LUMACA
	var e2_on: bool = horde._thorn_source[placed[1]] == LUMACA
	_check(group, "preparazione: E1 indebolito da Spore Burst (non dai rovi), E2 punto dai suoi rovi", e1_weak and e2_on, "E1 indebolito %s, E2 sui rovi %s" % [e1_weak, e2_on])
	var starts: PackedVector2Array = PackedVector2Array([horde._pos[placed[0]], horde._pos[placed[1]]])
	await _cast_at(fan, _lumaca_world(), _lumaca_world() + aim * technique.attack_range)
	await _wait(PUSH_WAIT)
	var moved_1: float = horde._pos[placed[0]].distance_to(starts[0])
	var moved_2: float = horde._pos[placed[1]].distance_to(starts[1])
	var detail: String = "spostati: E1 %.2f, E2 %.2f" % [moved_1, moved_2]
	_check(group, "E1, indebolito da lei ma non sui rovi, vola via (prima restava inchiodato)", moved_1 >= FLY_MIN, detail)
	_check(group, "E2, sui suoi rovi, resta inchiodato", moved_2 < SAME_POINT and horde._pin_left[placed[1]] > 0.0, detail)
	squad.set_passive(LUMACA, null)
	await _clear()


# --- 9. Il tempo -------------------------------------------------------------------

func _test_time() -> void:
	var group: String = "tempo a frame"
	_current = group
	var flowers: PassiveData = _data.stages[1].passives[1]
	squad.set_passive(LUMACA, flowers)
	horde.spawn(PERF_ENEMIES, 0)
	var origin: Vector2 = _lumaca_world()
	for k: int in PERF_PIECES:
		var at: Vector2 = origin + Vector2.from_angle(k * 0.4) * (2.0 + k * 0.1)
		_drop_piece(at, at + Vector2(PIECE_LENGTH, 0.0), PIECE_SECONDS)
	for k: int in PERF_FLOWERS:
		combat._bloom(origin + Vector2(30.0 + k, 30.0), LUMACA, flowers)
	await _wait(0.3)
	var start: int = Time.get_ticks_usec()
	for k: int in PERF_ROUNDS:
		combat._update_brambles(0.0)
		combat._update_flowers(0.0)
	var logic_ms: float = (Time.get_ticks_usec() - start) / 1000.0 / PERF_ROUNDS
	start = Time.get_ticks_usec()
	for k: int in PERF_ROUNDS:
		view._process(0.0)
	var draw_ms: float = (Time.get_ticks_usec() - start) / 1000.0 / PERF_ROUNDS
	_check(group, "con %d nemici, %d pezzi di scia e %d fiori: rovi e fiori costano meno di %.1f ms a frame, il disegno anche" % [horde._count, combat._brambles.size(), combat._flowers.size(), PERF_MAX_MS], logic_ms < PERF_MAX_MS and draw_ms < PERF_MAX_MS and combat._brambles.size() >= PERF_PIECES, "rovi e fiori %.3f ms, disegno %.3f ms (%d ciuffi)" % [logic_ms, draw_ms, view.tuft_count()])
	squad.set_passive(LUMACA, null)
	await _clear()


# --- Per guardare -------------------------------------------------------------------

func _show_pose() -> void:
	_trail_frozen = false
	await _wait(0.5)
	if _pose == 1:
		await _evolve_to(1)
		squad.set_passive(LUMACA, _data.stages[1].passives[1])
		_current = "posa: la scia cresce, Fiori di spine"
		while true:
			if horde._count < 60:
				var spots: PackedVector2Array = PackedVector2Array()
				for k: int in 20:
					spots.append(_lumaca_world() + Vector2.from_angle(randf() * TAU) * randf_range(2.0, 7.0))
				_place(spots, false)
			await _wait(1.0)
	else:
		await _evolve_to(1)
		await _evolve_to(2)
		_current = "posa: Frond Fan e Unfurl fra i rovi"
		var fan: int = _slot_of_move(LUMACA, FROND_FAN)
		var unfurl: int = _slot_of_move(LUMACA, UNFURL)
		while true:
			var spots: PackedVector2Array = PackedVector2Array()
			for k: int in 12:
				spots.append(_lumaca_world() + Vector2.from_angle(randf() * TAU) * randf_range(2.0, 6.0))
			_place(spots, false)
			await _cast_at(fan, _lumaca_world(), _lumaca_world() + _away_from_tamer() * FROND_FAN.attack_range)
			await _wait(_data.bramble_grow_seconds)
			await _cast_at(unfurl, _lumaca_world(), _lumaca_world())
			await _wait(1.5)


# --- Segnali registrati ---------------------------------------------------------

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


# Posa un pezzo di scia della lumaca da a a b (il colpo vero della sua scia,
# come lo prepara la squadra) che resta seconds secondi; grown: già al
# massimo (come se fosse a terra da bramble_grow_seconds). Risponde [id del
# rovo, a, danno di una puntura, larghezza, tempo].
func _drop_piece(a: Vector2, b: Vector2, seconds: float, grown: bool = false) -> Array:
	var attack: AttackInfo = squad._base_attack(LUMACA, _data)
	var width: float = _data.base_attack_width * squad._stat_multiplier(LUMACA, MonsterData.Stat.AREA)
	var sting: float = _data.base_attack_interval / squad._stat_multiplier(LUMACA, MonsterData.Stat.ATTACK_SPEED)
	var before: int = _grown.size()
	var damage: float = attack.damage
	combat.on_trail_dropped(a, b, width, attack, sting, seconds)
	var id: int = _grown[before][2] if _grown.size() > before else -1
	if grown:
		for bramble: CombatSystem.Bramble in combat._brambles:
			if bramble.id == id:
				bramble.age = _data.bramble_grow_seconds
				combat._set_bramble_level(bramble, combat._bramble_level(bramble))
	return [id, a, damage, width, _time]


# Il gradino del rovo (eventi in ordine) prima del frame frame: le punture di
# un frame vengono prima della crescita di quel frame.
func _level_at(events: Array, frame: int) -> int:
	var level: int = 0
	for e: Array in events:
		if e[0] < frame:
			level = e[7]
	return level


# Se il nemico in point ha preso un colpo nel frame frame (o in quello dopo) con quel danno.
func _was_hit(point: Vector2, frame: int, damage: float) -> bool:
	for r: Array in _reported:
		if (r[0] == frame or r[0] == frame + 1) and (r[1] as Vector2).distance_to(point) < SAME_POINT and _near(r[2], damage):
			return true
	return false


# Come nel gioco: il sistema Evoluzione apre l'evoluzione allo stadio stage
# (1 = il secondo) e si sceglie la prima passiva; poi la prova la toglie.
func _evolve_to(stage: int) -> void:
	_offered = false
	evolution.on_monster_level_changed(LUMACA, _data.stages[stage].evolution_level, 0.0, 1.0)
	var waited: float = 0.0
	while not _offered and waited < 3.0:
		await _wait(0.05)
		waited += 0.05
	_check("evoluzione", "l'evoluzione allo stadio %d parte" % (stage + 1), _offered, "")
	evolution.on_passive_picked(0)
	await _wait(0.3)
	squad.set_passive(LUMACA, null)


# Ferma tutti i nemici: uno stordimento senza autore, senza danno né segno.
func _freeze() -> void:
	var hold: AttackInfo = AttackInfo.new(0.0, null, false)
	hold.leaves_mark = false
	hold.stun_seconds = FREEZE_SECONDS
	var at: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 1000.0, hold)


# Toglie tutti i nemici, i rovi e i fiori, e aspetta che l'orda li tolga
# dagli array (così gli indici dei nemici messi dopo restano quelli).
func _clear() -> void:
	var at: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 1000.0, kill)
	for bramble: CombatSystem.Bramble in combat._brambles:
		bramble.burn[4] = 0.0
	for flower: Array in combat._flowers:
		flower[2] = 0.0
	await _wait(0.6)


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
		horde._vel[i] = Vector2.ZERO
		horde._pin_left[i] = INF if pinned else 0.0
		indices.append(i)
	return indices


func _lumaca_world() -> Vector2:
	return squad._world_positions[LUMACA]


# La direzione dal domatore alla lumaca (dove mettere le cose, lontano da lui).
func _away_from_tamer() -> Vector2:
	var tamer_at: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	var away: Vector2 = _lumaca_world() - tamer_at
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
	await _wait_free()
	squad._cooldown_left[slot] = 0.0
	_launches.erase(slot)
	squad.on_technique_confirmed(slot, a, b)
	var waited: float = 0.0
	while not _launches.has(slot) and waited < WAIT_LIMIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	return _launches.get(slot, [])


func _wait_free() -> void:
	var waited: float = 0.0
	while waited < WAIT_LIMIT and squad._held[LUMACA] == 1:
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
