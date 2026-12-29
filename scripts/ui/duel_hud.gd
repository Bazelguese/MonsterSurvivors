class_name DuelHud
extends Control
## La schermata del duello col boss (docs/PIANO_REGIA_DUELLO.md, sezione 4).
## Ascolta i segnali del duello, tiene il conto in un DuelHudState e lo fa
## disegnare ai suoi pezzi (DuelHudPart): targa e foglietti del boss, ventaglio
## delle mosse, nomi per scegliere chi agisce, nome di chi agisce, squadra, misure
## e tasti, chi è di turno. Disegna da sé le bande da cinema, le scritte volanti e il
## risultato. Legge i tasti e li manda al duello con i segnali; non decide
## niente. Misure e tempi in DuelHudConfig (data/config/duel_hud.tres).

## La voce scelta per il mostro di turno (0 = attacco base).
## Un colpo del cuore dell'allarme (second = il secondo dei due vicini).
signal heart_beat(second: bool)
signal action_chosen(choice: int)
## Vita dei mostri (V10): il bersaglio scelto per una mossa di Difesa.
signal target_chosen(target: int)
## Passa a un altro mostro fra quelli che devono ancora agire (-1 o +1).
signal fighter_selected(step: int)
## Passa proprio a questo mostro, se può ancora agire.
signal fighter_picked(fighter: int)
## Si guardano tutti per scegliere chi agisce, o si è addosso a uno per
## scegliere cosa fa (docs/PIANO_ORDINI_DOMATORE.md, sezione 3).
signal overview_changed(on: bool)
## Il cursore è su un'altra voce: la camera va da chi le serve.
signal row_watched(row: int)
## Regia (G2): Invio premuto o lasciato: tenuto, le scene vanno più in fretta.
signal hurry_changed(held: bool)
## Invio mentre il boss entra in scena: l'entrata si salta.
signal skip_requested
signal parry_pressed
signal dodge_pressed
## Il giocatore vuole lanciare l'All-Out (Q).
signal all_out_pressed
signal restart_requested
## Il giocatore vuole lasciare il duello (Esc).
signal exit_requested

## Su chi sta una scritta volante: la segue quando la camera si sposta.
## NOBODY = resta dov'è.
enum On { BOSS, TAMER, TARGET, NOBODY }

## La regola del boss, sopra le altre scritte sul boss.
const RULE_POPUP_OFFSET: Vector2 = Vector2(0.0, -0.13)
## Tornata la luce: se si è coperto chi puntava davvero.
const GUESS_POPUP: Vector2 = Vector2(0.215, 0.3)
## Mentre guarda tutti, prima del buio.
const GAZE_POPUP: Vector2 = Vector2(0.17, 0.29)
const PICK_ACTIONS: PackedStringArray = ["pick_1", "pick_2", "pick_3", "pick_4", "pick_5", "pick_6"]
const WHITE: Color = Color(0.99, 0.98, 0.95)
const SHIELD_COLOR: Color = Color(0.45, 0.75, 1.0)
const ALL_OUT_COLOR: Color = Color(1.0, 0.78, 0.25)
const TAMER_HP_COLOR: Color = Color(0.35, 0.8, 0.45)
const MONSTER_HP_COLOR: Color = Color(0.45, 0.95, 0.5)
const WEAK_COLOR: Color = Color(1.0, 0.85, 0.3)
const RESIST_COLOR: Color = Color(0.6, 0.62, 0.7)
const PARRY_COLOR: Color = Color(1.0, 0.85, 0.3)
const TAKEN_COLOR: Color = Color(1.0, 0.35, 0.3)
const KO_COLOR: Color = Color(0.55, 0.55, 0.62)
## Dove compaiono le scritte: sul boss e sul domatore (frazioni dello schermo).
const BOSS_POPUP_START: Vector2 = Vector2(0.7, 0.27)
const TAMER_POPUP_START: Vector2 = Vector2(0.2, 0.36)
## Dove si legge l'ordine: ferma, perché la camera va dove l'ordine agisce.
const ORDER_POPUP: Vector2 = Vector2(0.4, 0.16)
## Quello che l'ordine ha dato, subito sotto.
const GIVEN_POPUP: Vector2 = Vector2(0.4, 0.25)
## Cosa ha cambiato un cimelio, sotto ancora e lontano dagli occhi del boss.
const RELIC_POPUP: Vector2 = Vector2(0.3, 0.34)
## Dove si legge che una passiva ha cambiato qualcosa: sotto ai cimeli.
const PASSIVE_POPUP: Vector2 = Vector2(0.3, 0.43)
## Un incastro fra uno stato del boss e una mossa: ancora sotto.
const INTERLOCK_POPUP: Vector2 = Vector2(0.3, 0.52)
## Un enigma della sfinge risolto.
const RIDDLE_POPUP: Vector2 = Vector2(0.3, 0.61)
const BOSS_POPUP_TOP: float = 0.26
## Quante caselle al massimo: quattro mostri e il domatore.
const CELLS: int = 5
const POPUP_SECONDS: float = 1.1
const POPUP_RISE: float = 70.0
## Due scritte nate da poco così vicine (frazioni dello schermo) si coprono:
## la nuova scende di un gradino finché trova posto.
const POPUP_NEAR: Vector2 = Vector2(0.1, 0.05)
const POPUP_STEP: float = 0.055
const POPUP_CROWD_SECONDS: float = 0.6
const POPUP_MAX_STEPS: int = 5
## Le scritte degli stati (V10) nascono un po' sotto quelle dei colpi.
const STATE_POPUP_OFFSET: Vector2 = Vector2(0.0, 0.07)

@export var config: DuelHudConfig
## Se scrive in grande com'è finita (dopo una partita vera lo racconta EndScreen).
var tells_end: bool = true

var state: DuelHudState = DuelHudState.new()

## I pezzi, per nome (vedi part_rects).
var _parts: Dictionary[String, DuelHudPart] = {}
## Sopra ai pezzi: scritte volanti e risultato.
var _top: Control
## Dove compaiono le scritte su boss, domatore e bersaglio: li aggiorna la
## scena, che sa dove sono sullo schermo con la camera che si muove.
var _boss_popup: Vector2 = BOSS_POPUP_START
## Il duello si apre dai suoi occhi, col boss già caduto.
var _fell_before: bool = false
## Quanto stanno a sinistra della sua testa, quando è troppo in alto.
var _beside: float = 0.0
## Come _beside, ma ci arriva insieme alle scritte che seguono la camera.
var _beside_now: float = 0.0
## Vero se l'ultima azione ha colpito il boss.
var _struck: bool = true
var _tamer_popup: Vector2 = TAMER_POPUP_START
## Cosa dà l'ordine del domatore alla mossa appena confermata ("" = niente).
var _paid: String = ""
## Il Focus che sta per tornare: si scrive quando arriva davvero.
var _focus_coming: String = ""
## Sta per rialzarsi un mostro per l'ordine Soccorri.
var _rescuing: bool = false
var _target_popup: Vector2 = TAMER_POPUP_START
## Sopra chi ha la parola, e dove stava l'ultimo che è intervenuto.
var _speaker_popup: Vector2 = TAMER_POPUP_START
var _helper_popup: Vector2 = TAMER_POPUP_START
var _helper: int = -1
## Le scritte che salgono e svaniscono: {text, color, at, age, size}.
var _popups: Array[Dictionary] = []
## Effetti che partono da soli: per quanto ancora i loro numeri nascono in fila.
var _lone_left: float = 0.0
var _lone_count: int = 0
## Le bande nere: chieste adesso, e quanto sono dentro (0-1).
var _cinema: bool = false
var _bands: float = 0.0
## La scritta dell'ultimo colpo, se è stato parato (dopo possono nascerne altre:
## chiodi e scariche fanno danno proprio allora).
var _last_parry: Dictionary = {}
## L'allarme: da quanti secondi c'è, e fra quanto cambia la spinta del battito.
var _alarm_age: float = 0.0
## Quanti colpi del cuore si sono già sentiti in questo allarme.
var _beats: int = 0
var _next_jolt: float = 0.0
## Quanto ogni pezzo deve ancora aspettare prima di uscire o rientrare.
var _leave_wait: PackedFloat32Array = PackedFloat32Array()
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
## Invio è premuto.
var _accept_held: bool = false


func _ready() -> void:
	if config == null:
		config = DuelHudConfig.new()
	_add_part("veil", DuelAlarmVeil.new())
	_add_part("teeth", DuelAlarmTeeth.new())
	_add_part("boss", DuelBossPlate.new())
	_add_part("eye", DuelThreatEye.new())
	_add_part("chips", DuelBossChips.new())
	var tail: DuelMenuTail = DuelMenuTail.new()
	_add_part("tail", tail)
	_add_part("name", DuelNameTag.new())
	tail.fan = DuelFan.new()
	_add_part("fan", tail.fan)
	_add_part("roster", DuelRoster.new())
	_add_part("squad", DuelSquadStrip.new())
	_add_part("bench", DuelBenchStrip.new())
	_add_part("meters", DuelMeters.new())
	var banner: DuelBanner = DuelBanner.new()
	_add_part("banner", banner)
	_add_part("slip", DuelReactionSlip.new())
	var prey: DuelAlarmPrey = DuelAlarmPrey.new()
	prey.banner = banner
	_add_part("prey", prey)
	var call: DuelAlarmCall = DuelAlarmCall.new()
	call.fan = tail.fan
	_add_part("call", call)
	for title: String in ["fan", "tail"]:
		_parts[title].sway = config.alarm_menu_shake
	for title: String in ["banner", "prey", "call"]:
		_parts[title].sway = config.alarm_title_shake
	_set_leaving()
	_top = Control.new()
	_top.name = "Top"
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top)
	_top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_top.draw.connect(_draw_top)


func _add_part(title: String, part: DuelHudPart) -> void:
	part.name = title.capitalize()
	add_child(part)
	part.setup(state, config)
	_parts[title] = part


# In che ordine se ne vanno i pezzi durante un attacco, e da che parte. Dopo la squadra
# (una casella per volta) vengono la riserva e quello che sta in basso a destra.
func _set_leaving() -> void:
	var ways: Dictionary[String, Vector3] = {
		"banner": Vector3(0, -1.0, 0.07), "boss": Vector3(1, 1.0, -0.07), "chips": Vector3(2, 1.0, 0.0),
		"meters": Vector3(3, 1.0, 0.05), "squad": Vector3(4, -0.35, 1.0), "bench": Vector3(4 + CELLS, -1.0, 0.0),
	}
	for title: String in ways:
		var way: Vector2 = Vector2(ways[title].y, ways[title].z)
		_parts[title].leave_slot = int(ways[title].x)
		_parts[title].leave_way = way * (config.away_down if title == "squad" else config.away_side)


# C'è una scena da guardare (via) o qualcosa da scegliere (torna): i pezzi si danno il cambio.
# defending = ci si difende: a lame. stays = i pezzi che restano (leave_slot).
func _send_away(on: bool, defending: bool = false, stays: PackedInt32Array = PackedInt32Array(), focus_stays: bool = false) -> void:
	on = on and config.goes_away and not state.ended
	if state.away == on:
		return
	# Torna com'è andata via, o a lame se torna per difendersi; se riparte a metà strada non
	# cambia maniera.
	if on and is_home():
		state.blades = defending
		state.stays = stays
		state.focus_stays = focus_stays
	elif not on and defending and is_away():
		state.blades = true
	state.away = on
	if state.gone.is_empty():
		state.gone.resize(4 + CELLS + 1)
	_leave_wait.resize(state.gone.size())
	for slot: int in _leave_wait.size():
		_leave_wait[slot] = _away_times().z * slot + (0.0 if on else config.back_wait)
	_changed()


func _away_times() -> Vector3:
	return config.blade_times if state.blades else config.soft_times


func _move_away(delta: float) -> void:
	var times: Vector3 = _away_times()
	for slot: int in mini(state.gone.size(), _leave_wait.size()):
		var goal: float = 1.0 if state.away and not state.stays.has(slot) else 0.0
		if _leave_wait[slot] > 0.0:
			_leave_wait[slot] -= delta
		elif state.gone[slot] != goal:
			state.gone[slot] = move_toward(state.gone[slot], goal, delta / maxf(times.x if state.away else times.y, 0.01))


## Vero se la schermata è via del tutto, o del tutto al suo posto (anche per le prove).
func is_away() -> bool:
	return state.away and range(state.gone.size()).all(func(slot: int) -> bool: return state.gone[slot] == (0.0 if state.stays.has(slot) else 1.0))


func is_home() -> bool:
	return not state.away and Array(state.gone).all(func(share: float) -> bool: return share == 0.0)


func _process(delta: float) -> void:
	_watch_hurry()
	_beat(delta)
	_move_away(delta)
	var goal: float = 1.0 if _cinema or state.away and state.blades else 0.0
	if _bands != goal:
		_bands = move_toward(_bands, goal, delta / maxf(config.band_seconds, 0.01))
		queue_redraw()
	_lone_left = maxf(_lone_left - delta, 0.0)
	# Senza scritte in giro non c'è niente da accompagnare: ci va subito.
	_beside_now = _beside if _popups.is_empty() else lerpf(_beside_now, _beside, 1.0 - exp(-config.popup_follow * delta))
	if _popups.is_empty():
		return
	for popup: Dictionary in _popups:
		popup["age"] += delta
		# Chi l'ha fatta nascere si è spostato sullo schermo: gli va dietro.
		var gone: Vector2 = _anchor(popup["on"]) - (popup["from"] as Vector2)
		popup["shift"] = (popup["shift"] as Vector2).lerp(gone, 1.0 - exp(-config.popup_follow * delta))
	_popups = _popups.filter(func(popup: Dictionary) -> bool: return popup["age"] < POPUP_SECONDS)
	_top.queue_redraw()


# Il battito dell'allarme: una scossa quando comincia, poi un cuore, due colpi
# vicini e una pausa. Il ventaglio si muove appena, i titoli di più.
func _beat(delta: float) -> void:
	if not state.alarm or state.ring >= 0:
		if state.jolt != Vector2.ZERO or state.pulse != 0.0:
			state.pulse = 0.0
			state.jolt = Vector2.ZERO
			_push()
		return
	_alarm_age += delta
	_feel_heart()
	var pulse: float = (1.0 if state.alarm_strong else 0.6) * maxf(1.0 - _alarm_age / maxf(config.alarm_jolt_seconds, 0.01), 0.0)
	if pulse <= 0.0:
		var since: float = fposmod(_alarm_age - config.alarm_jolt_seconds, maxf(config.alarm_beat_seconds, 0.1))
		pulse = exp(-since * config.alarm_beat_fade)
		if since > config.alarm_beat_gap:
			pulse = maxf(pulse, 0.65 * exp(-(since - config.alarm_beat_gap) * config.alarm_beat_fade))
	state.pulse = pulse
	_next_jolt -= delta
	if _next_jolt <= 0.0:
		_next_jolt = 1.0 / maxf(config.alarm_tremble_fps, 1.0)
		state.jolt = Vector2.from_angle(_dice.randf() * TAU) * pulse * config.alarm_force
		_push()


# Il cuore si sente quando si vede: due colpi vicini a ogni battito.
func _feel_heart() -> void:
	var since: float = _alarm_age - config.alarm_jolt_seconds
	if since < 0.0:
		return
	var beat: float = maxf(config.alarm_beat_seconds, 0.1)
	var second: bool = fposmod(since, beat) > config.alarm_beat_gap
	var count: int = floori(since / beat) * 2 + (2 if second else 1)
	if count > _beats:
		_beats = count
		heart_beat.emit(second)


func _push() -> void:
	for part: DuelHudPart in _parts.values():
		if part.sway > 0.0:
			part.nudge = (state.jolt * part.sway).round()


## Da collegare al segnale alarm_changed della scena: la schermata cambia pelle
## finché si sceglie chi interviene (docs/PIANO_ALLARME.md).
func on_alarm_changed(on: bool, strong: bool) -> void:
	state.alarm = on
	state.alarm_strong = strong
	_alarm_age = 0.0
	_beats = 0
	_next_jolt = 0.0
	_changed()


## Da collegare al segnale prey_changed della scena: i musi di chi prenderà i colpi
## (quello del domatore lo sa la schermata).
func on_prey_changed(faces: Array[Dictionary]) -> void:
	for one: Dictionary in faces:
		if one["who"] == 0:
			one["face"] = state.tamer_face(config.tamer_face)
			one["eyes"] = state.worn_eyes if state.worn_face != null else config.prey_tamer_eyes
			one["mirrored"] = false
			one["color"] = DuelHudState.TAMER_COLOR
	state.prey = faces
	_changed()


func _watch_hurry() -> void:
	if Input.is_action_pressed(&"focus_accept") != _accept_held:
		_accept_held = not _accept_held
		hurry_changed.emit(_accept_held)


# Qualcosa è cambiato: i pezzi si ridisegnano.
func _changed() -> void:
	for part: DuelHudPart in _parts.values():
		part.refresh()
	if _top != null:
		_top.queue_redraw()


# --- I tasti ---

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"restart_run"):
		restart_requested.emit()
		return
	if event.is_action_pressed(&"ui_cancel"):
		_step_back()
		return
	if state.entering:
		if event.is_action_pressed(&"focus_accept"):
			skip_requested.emit()
		return
	if state.ended:
		return
	# D schiva nel turno del boss; quando si sceglie, A e D cambiano mostro.
	if state.is_choosing() and not state.targeting:
		var step: int = int(event.is_action_pressed(&"move_right")) - int(event.is_action_pressed(&"move_left"))
		if step != 0:
			fighter_selected.emit(step)
			return
	if event.is_action_pressed(&"duel_parry"):
		parry_pressed.emit()
		return
	if event.is_action_pressed(&"duel_dodge"):
		dodge_pressed.emit()
		return
	if event.is_action_pressed(&"all_out"):
		all_out_pressed.emit()
		return
	if not state.is_choosing():
		return
	var down: int = int(event.is_action_pressed(&"move_down")) - int(event.is_action_pressed(&"move_up"))
	if state.picks_who():
		_pick_who(event, down)
		return
	for pick: int in PICK_ACTIONS.size():
		if event.is_action_pressed(PICK_ACTIONS[pick]):
			if pick < state.names.size():
				state.cursor = pick
				_changed()
				# Buttare via un giro vuole Invio: il numero ci porta solo il cursore.
				if state.wastes_round(pick):
					row_watched.emit(pick)
				else:
					_choose(pick)
			return
	if down != 0:
		state.cursor = posmod(state.cursor + down, state.names.size())
		_changed()
		row_watched.emit(state.cursor)
	elif event.is_action_pressed(&"focus_accept"):
		_choose(state.cursor)


# La vista generale: W e S scorrono i nomi come A e D; Invio (o il numero) va
# addosso a chi è scelto.
func _pick_who(event: InputEvent, down: int) -> void:
	if down != 0:
		fighter_selected.emit(down)
		return
	for pick: int in PICK_ACTIONS.size():
		if event.is_action_pressed(PICK_ACTIONS[pick]):
			fighter_picked.emit(pick)
			if state.fighter == pick:
				_set_overview(false)
			return
	if event.is_action_pressed(&"focus_accept"):
		_set_overview(false)


# Esc: dal bersaglio alle mosse, dalle mosse alla vista generale, da lì si esce.
# Mentre si interviene non fa niente: uscire per sbaglio perderebbe la partita.
func _step_back() -> void:
	if state.targeting and state.is_choosing():
		target_chosen.emit(state.names.size() - 1)
	elif state.picks_what():
		if state.asks_who_enters() or state.covering:
			action_chosen.emit(state.names.size() - 1)
		elif not state.helping:
			_set_overview(true)
	else:
		exit_requested.emit()


func _set_overview(on: bool) -> void:
	if state.overview == on:
		return
	state.overview = on
	overview_changed.emit(on)
	_changed()


# La voce scelta: una mossa, o (V10) il bersaglio di una Difesa.
func _choose(index: int) -> void:
	if state.targeting:
		target_chosen.emit(index)
	else:
		action_chosen.emit(index)


# --- Che cosa si legge (per le prove) ---

## Le scritte che si leggono adesso, in un pezzo o in tutti: {text, rect, size}.
func shown_texts(part: String = "") -> Array[Dictionary]:
	if not part.is_empty():
		return _parts[part].shown_texts()
	var out: Array[Dictionary] = []
	for one: DuelHudPart in _parts.values():
		out.append_array(one.shown_texts())
	return out


## Lo spazio di ogni pezzo sullo schermo (vuoto se adesso non si vede).
func part_rects() -> Dictionary[String, Rect2]:
	var out: Dictionary[String, Rect2] = {}
	for title: String in _parts:
		out[title] = _parts[title].area()
	return out


## Vero se quel pezzo adesso si vede.
func shows_part(title: String) -> bool:
	return _parts[title].wanted()


## Quanto sono dentro le bande nere (0 = non ci sono, 1 = del tutto).
func bands() -> float:
	return _bands


## Le caselle in basso a sinistra: i mostri, poi il domatore.
func cell_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i: int in state.fighter_count() + 1:
		out.append((_parts["squad"] as DuelSquadStrip).cell_rect(i))
	return out


# --- Il duello racconta: giri e scelta ---

func on_duel_started(setup: DuelSetup, boss: BossData) -> void:
	# Tutto da capo: lo stato è uno nuovo, e lo sanno anche i pezzi.
	state = DuelHudState.new()
	state.setup = setup
	_fell_before = setup.boss_starts_down and setup.opens_on_eyes
	state.sleepy = setup.boss_sleeps
	state.boss = boss
	state.entering = true
	_popups.clear()
	_lone_left = 0.0
	_cinema = true
	_bands = 1.0
	queue_redraw()
	for part: DuelHudPart in _parts.values():
		part.state = state
	_changed()
	_paint_tamer_face(setup)


# Vestito dal guardaroba, il ritratto si fa sul momento da quello che indossa; intanto (e senza schermo) c'è
# quello della classe.
func _paint_tamer_face(setup: DuelSetup) -> void:
	if setup.tamer_look == null or setup.tamer_look.is_plain():
		return
	var mine: DuelHudState = state
	var view: TamerView = TamerView.new()
	add_child(view)
	var face: Texture2D = await view.portrait(setup.tamer_look, setup.tamer_class)
	if face != null:
		mine.worn_face = face
		mine.worn_eyes = view.eyes
		_changed()
	view.queue_free()


func on_turn_changed(side: int, round: int) -> void:
	# Col turno partono gli effetti rimasti: la schermata torna quando c'è da scegliere.
	if not state.with_help:
		_send_away(false)
	elif side == DuelSystem.Side.BOSS:
		_send_away(true)
	state.entering = false
	state.in_scene = false
	_struck = true
	state.side = side
	state.round = round
	state.sleeping = false
	state.target = DuelHudState.NO_TARGET
	_cinema = false
	if side == DuelSystem.Side.PLAYER:
		state.order_done = false
		state.attack_name = ""
		state.can_act = PackedByteArray()
		state.fighter = -1
		state.attack_hits = 0
		_set_overview(true)
	else:
		state.clear_choice()
	state.helped = PackedByteArray()
	state.help_factors = PackedFloat32Array()
	_changed()


func on_choices_offered(fighter: int, names: PackedStringArray, elements: Array[TypeData], costs: PackedFloat32Array, damages: PackedInt32Array, matchups: PackedInt32Array, affordable: PackedByteArray, reactions: PackedStringArray, notes: PackedStringArray) -> void:
	_send_away(false)
	state.entering = false
	state.in_scene = false
	_cinema = false
	state.targeting = false
	state.helping = false
	state.ordering = false
	state.fighter = fighter
	state.names = names
	state.elements = elements
	state.costs = costs
	state.damages = damages
	state.matchups = matchups
	state.affordable = affordable
	state.reactions = reactions
	state.notes = notes
	# Il cursore parte dalla prima mossa che ci si può permettere.
	state.cursor = 1 if affordable.size() > 1 and affordable[1] == 1 else 0
	_changed()


## Da collegare al segnale choice_marks_offered del duello: ruolo di ogni voce e
## quali si accendono (arriva prima di choices_offered).
func on_choice_marks_offered(roles: PackedInt32Array, closes: PackedByteArray) -> void:
	state.roles = roles
	state.closes = closes


## Da collegare al segnale support_targets_offered del duello: il ventaglio
## diventa quello dei bersagli (domatore, mostri, indietro).
func on_support_targets_offered(_fighter_index: int, choice: int, names: PackedStringArray, usable: PackedByteArray) -> void:
	state.asking = state.names[choice] if choice < state.names.size() else ""
	state.asking_row = choice
	if state.ordering and choice < state.order_rows.size() and state.order_rows[choice].entrant >= 0:
		state.asking = state.bench[state.order_rows[choice].entrant].title()
	state.targeting = true
	state.names = names
	state.affordable = usable
	_blank_rows()
	state.cursor = maxi(usable.find(1), 0)
	_changed()
	row_watched.emit(state.cursor)


# Le voci non sono mosse (bersagli, ordini): niente costi, elementi, reazioni.
func _blank_rows() -> void:
	var count: int = state.names.size()
	state.elements = []
	state.elements.resize(count)
	state.costs = PackedFloat32Array()
	state.costs.resize(count)
	state.damages = PackedInt32Array()
	state.damages.resize(count)
	state.matchups = PackedInt32Array()
	state.matchups.resize(count)
	state.reactions = PackedStringArray()
	state.reactions.resize(count)
	state.notes = PackedStringArray()
	state.notes.resize(count)


# --- Ordini del domatore (docs/PIANO_ORDINI_DOMATORE.md) ---

## Da collegare al segnale orders_offered del duello: il ventaglio è quello
## degli ordini. Il cursore parte dal primo che si può dare.
func on_orders_offered(rows: Array[DuelOrders.Row]) -> void:
	_send_away(false)
	_cinema = false
	state.entering = false
	state.in_scene = false
	state.targeting = false
	state.helping = false
	state.ordering = true
	state.order_rows = rows
	state.fighter = state.fighter_count()
	state.names = PackedStringArray()
	state.affordable = PackedByteArray()
	for row: DuelOrders.Row in rows:
		state.names.append(row.title)
		state.affordable.append(1 if row.usable else 0)
	_blank_rows()
	state.closes = PackedByteArray()
	state.cursor = maxi(state.affordable.find(1), 0)
	# Su "Passa al boss" non si parte finché un mostro può agire.
	if state.wastes_round(state.cursor):
		state.cursor = 0
	_changed()


## Da collegare al segnale order_given del duello: il domatore parla.
func on_order_given(order: DuelOrderData, target: int, _element: TypeData) -> void:
	_send_away(true, false, _touched_by(order, target), order.kind == DuelOrderData.Kind.FOCUS)
	_struck = false
	state.order_done = state.order_done or order.kind != DuelOrderData.Kind.PROTECT
	_add_popup("%s!" % order.display_name.to_upper(), ALL_OUT_COLOR, ORDER_POPUP, 58, On.NOBODY)
	_rescuing = order.kind == DuelOrderData.Kind.RESCUE
	for row: DuelOrders.Row in state.order_rows:
		if row.order == order and order.kind == DuelOrderData.Kind.FOCUS:
			_focus_coming = row.effect
	_set_overview(true)
	_hide_choice()


# I pezzi della schermata che un ordine cambia: durante la sua scena restano (scelto da Davide).
func _touched_by(order: DuelOrderData, target: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	var cells: int = _parts["squad"].leave_slot
	match order.kind:
		DuelOrderData.Kind.RESCUE, DuelOrderData.Kind.PROTECT:
			out.append(cells + (target - 1 if target > 0 else state.fighter_count()))
		DuelOrderData.Kind.SWAP:
			out.append_array([cells + target - 1, _parts["bench"].leave_slot])
		DuelOrderData.Kind.WEAK_NOTCHES:
			out.append(_parts["boss"].leave_slot)
		DuelOrderData.Kind.LAST_BOOST, DuelOrderData.Kind.SAME_ELEMENT:
			for i: int in mini(state.can_act.size(), state.fighter_count()):
				if state.can_act[i] == 1:
					out.append(cells + i)
	return out


## Da collegare al segnale bench_changed del duello.
func on_bench_changed(seats: Array[DuelBench.Seat]) -> void:
	state.bench = seats
	_changed()


## Da collegare al segnale fighter_swapped del duello: la casella è di un altro. La sua
## vita e le sue tacche arrivano subito dopo.
func on_fighter_swapped(slot: int, comer: DuelFighter, stage: int) -> void:
	for about: Dictionary in [state.life, state.knocked, state.shielded, state.dug, state.lines, state.cheers, state.honed]:
		about.erase(slot)
	state.soaks.erase(slot + 1)
	state.stages[slot] = stage
	_add_popup("%s!" % comer.monster.name_at(stage - 1).to_upper(), state.fighter_color(slot), GIVEN_POPUP, 48, On.NOBODY)
	_changed()


## Da collegare al segnale relic_worked del duello: un cimelio ha cambiato qualcosa.
func on_relic_worked(relic: RelicData, text: String) -> void:
	_add_popup("%s: %s" % [relic.display_name, text], relic.color.lightened(0.2), RELIC_POPUP, 38, On.NOBODY)


## Da collegare al segnale fruit_worked del duello: un frutto ha lasciato uno stato.
func on_fruit_worked(fighter: int, fruit: FruitData, text: String) -> void:
	_add_popup("%s: %s" % [fruit.display_name, text], state.fighter_color(fighter).lightened(0.2), PASSIVE_POPUP, 34, On.NOBODY)


## Da collegare al segnale passive_worked del duello: una passiva ha cambiato qualcosa.
func on_passive_worked(fighter: int, passive: PassiveData, text: String) -> void:
	if passive != null:
		_add_popup("%s: %s" % [passive.display_name, text], state.fighter_color(fighter).lightened(0.2), PASSIVE_POPUP, 34, On.NOBODY)


## Da collegare al segnale interlock_worked del duello: uno stato e una mossa si sono incastrati.
func on_interlock_worked(lock: InterlockData) -> void:
	_add_popup("INCASTRO: %s" % lock.display_name, lock.element.color.lightened(0.25), INTERLOCK_POPUP, 38, On.NOBODY)


## Da collegare al segnale riddles_changed del duello: cosa chiede la sfinge.
func on_riddles_changed(fighter: int, asks: Array[RiddleAsk]) -> void:
	var next: Dictionary[int, Array] = state.asks.duplicate()
	if asks.is_empty():
		next.erase(fighter)
	else:
		next[fighter] = asks
	state.asks = next
	_changed()


## Da collegare al segnale riddle_solved del duello.
func on_riddle_solved(fighter: int, seals: int) -> void:
	_add_popup("ENIGMA RISOLTO: +%d %s" % [seals, "sigillo" if seals == 1 else "sigilli"], state.fighter_color(fighter).lightened(0.2), RIDDLE_POPUP, 42, On.NOBODY)


## Da collegare al segnale passive_tags_changed del duello.
func on_passive_tags_changed(tags: Dictionary[int, String]) -> void:
	state.passive_tags = tags
	_changed()


## Da collegare al segnale order_active_changed del duello.
func on_order_active_changed(text: String) -> void:
	state.order_text = text
	_changed()


## Da collegare al segnale choice_boosts_offered del duello.
func on_choice_boosts_offered(texts: PackedStringArray) -> void:
	state.boosts = texts
	_paid = ""


## Da collegare al segnale choice_reactions_offered del duello.
func on_choice_reactions_offered(cards: Array[PackedStringArray]) -> void:
	state.reaction_cards = cards


## Da collegare al segnale reaction_worked del duello: cosa ha appena fatto la reazione, sotto
## al suo nome. Quando colpisce ancora lo dice il suo numero.
func on_reaction_worked(data: DuelReactionData, text: String, _again: bool) -> void:
	if not text.is_empty():
		_add_popup(text, data.element.color.lightened(0.35), _boss_popup + Vector2(0.0, 0.23), 34)


## Da collegare al segnale choice_openings_offered del duello.
func on_choice_openings_offered(openings: Array[DuelOpeningData]) -> void:
	state.openings = openings


## Da collegare al segnale preparations_changed del duello.
func on_preparations_changed(openings: Array[DuelOpeningData]) -> void:
	# Quelle che arrivano nel turno del boss le ha lasciate chi difende.
	if state.side == DuelSystem.Side.BOSS or openings.is_empty():
		state.guarded = {}
		for i: int in openings.size():
			if openings[i] != null and state.side == DuelSystem.Side.BOSS:
				state.guarded[i] = true
	state.prepared = openings
	_changed()


## Da collegare al segnale returning_changed del duello.
func on_returning_changed(bonuses: PackedFloat32Array) -> void:
	state.returning = bonuses
	_changed()


## Da collegare al segnale downed_bonus_changed del duello.
func on_downed_bonus_changed(bonus: float) -> void:
	state.downed_bonus = bonus
	_changed()


# --- Interventi (docs/PIANO_INTERVENTI.md) ---

## Da collegare al segnale interventions_offered del duello: il ventaglio è
## quello dei modi di intervenire del mostro, con "incassa" per primo.
func on_interventions_offered(fighter: int, rows: Array[DuelInterventions.Row]) -> void:
	_send_away(false)
	_cinema = false
	state.in_scene = false
	state.targeting = false
	state.helping = true
	state.covering = false
	state.ordering = false
	state.help_rows = rows
	state.fighter = fighter
	var count: int = rows.size()
	state.names = PackedStringArray()
	state.elements = []
	state.affordable = PackedByteArray()
	for row: DuelInterventions.Row in rows:
		state.names.append(row.title)
		state.elements.append(row.element)
		state.affordable.append(1 if row.usable else 0)
	state.costs = PackedFloat32Array()
	state.costs.resize(count)
	state.damages = PackedInt32Array()
	state.damages.resize(count)
	state.matchups = PackedInt32Array()
	state.matchups.resize(count)
	state.reactions = PackedStringArray()
	state.reactions.resize(count)
	state.notes = PackedStringArray()
	state.notes.resize(count)
	state.closes = PackedByteArray()
	state.attack_hits = rows[0].outcome.hits
	state.cursor = maxi(state.affordable.find(1, 1), 0)
	_changed()


## Da collegare al segnale covers_offered del duello: al buio, scelta la mossa, chi si copre.
func on_covers_offered(fighter: int, choice: int, rows: Array[DuelInterventions.Row]) -> void:
	var move: String = state.names[choice] if choice < state.names.size() else ""
	on_interventions_offered(fighter, rows)
	state.covering = true
	state.asking = move
	state.cursor = 0
	_changed()


## Da collegare al segnale gaze_told del duello: guarda tutti, e si deve guardare lui.
func on_gaze_told(_over: PackedInt32Array, _prey: int, _seconds: Vector2) -> void:
	state.in_scene = true
	_cinema = true
	_add_popup("guarda su chi si ferma", WHITE, GAZE_POPUP + Vector2(0.0, 0.07), 38, On.NOBODY)
	_changed()


## Da collegare al segnale darkness_changed del duello.
func on_darkness_changed(on: bool, guess: int) -> void:
	state.dark = on
	# Mentre guarda, e quando ricompare addosso a qualcuno, è cinema; mentre si sceglie no.
	_cinema = not on
	if on:
		on_boss_target_changed(DuelHudState.NO_TARGET)
	elif guess >= 0:
		_add_popup("INDOVINATO!" if guess == 1 else "BERSAGLIO SBAGLIATO!", MONSTER_HP_COLOR if guess == 1 else TAKEN_COLOR, GUESS_POPUP, 72, On.NOBODY)
	_changed()


## Da collegare al segnale help_strength_changed del duello.
func on_help_strength_changed(factors: PackedFloat32Array) -> void:
	state.help_factors = factors
	_changed()


## Da collegare al segnale interveners_changed del duello.
func on_interveners_changed(can: PackedByteArray, done: PackedByteArray, _current: int) -> void:
	state.with_help = true
	state.can_act = can
	state.helped = done
	_changed()


## Da collegare al segnale intervention_confirmed del duello: chi e come.
func on_intervention_confirmed(fighter: int, _choice: int, style: int, _element: TypeData, _aimed: int) -> void:
	_send_away(true, true)
	_helper = fighter
	_helper_popup = _speaker_popup
	if style >= 0:
		_add_popup("%s!" % state.style_text(style).to_upper(), state.style_color(style), _helper_popup, 58, On.NOBODY)
	_hide_choice()


## Da collegare al segnale hits_moved del duello: i colpi li prende un altro.
func on_hits_moved(target: int) -> void:
	state.target = target - 1
	_changed()


## Da collegare al segnale intervention_struck del duello.
func on_intervention_struck(_fighter: int, _choice: int, element: TypeData, damage: int, matchup: int) -> void:
	on_action_resolved(0, 0, element, damage, matchup)


## Da collegare al segnale soak_changed del duello: lo scudo che assorbe.
func on_soak_changed(target: int, amount: int) -> void:
	# La scritta sta solo su chi si sa dov'è: il domatore o il bersaglio di adesso.
	if amount > (state.soaks.get(target, 0) as int) and (target == 0 or target == state.target + 1):
		_add_popup("SCUDO %d" % amount, SHIELD_COLOR, _tamer_popup if target == 0 else _target_popup, 44, On.TAMER if target == 0 else On.TARGET)
	state.soaks[target] = amount
	_changed()


## Da collegare al segnale cheer_changed del duello: la prossima mossa farà di più.
func on_cheer_changed(fighter: int, bonus: float) -> void:
	state.cheers[fighter] = bonus
	_changed()


## Da collegare al segnale honed_changed del duello: la resistenza del boss non conterà.
func on_honed_changed(fighter: int, on: bool) -> void:
	state.honed[fighter] = on
	_changed()


## Da collegare al segnale trap_told del duello: una trappola che non ferisce è scattata.
func on_trap_told(text: String) -> void:
	_add_lone_popup(text, WEAK_COLOR, _boss_popup + STATE_POPUP_OFFSET, 36)


## Da collegare al segnale fighter_paid del duello: il prezzo di chi interviene.
func on_fighter_paid(fighter: int, damage: int) -> void:
	if damage > 0 and fighter == _helper:
		_add_popup("-%d" % damage, TAKEN_COLOR, _helper_popup + Vector2(0.0, 0.07), 42, On.NOBODY)


## Da collegare al segnale threat_changed del duello: chi è nel mirino.
func on_threat_changed(target: int) -> void:
	state.with_help = true
	state.threat = target
	_changed()


## Da collegare al segnale threat_anchor_changed della scena.
func on_threat_anchor_changed(at: Vector2) -> void:
	var seen: bool = at.is_finite() and Rect2(0.0, 0.0, 1.0, 1.0).has_point(at)
	if seen != state.threat_in_view:
		state.threat_in_view = seen
		_changed()
	(_parts["eye"] as DuelThreatEye).look_at_head(at)


## Da collegare al segnale special_warned del duello.
func on_special_warned(attack: BossAttackData, active: bool) -> void:
	state.special_name = attack.display_name if active else ""
	if active:
		_add_popup("SI CARICA!", TAKEN_COLOR, _boss_popup + Vector2(0.0, 0.1), 84)
	elif state.down:
		_add_popup("%s: perso!" % attack.display_name, WEAK_COLOR, _boss_popup + STATE_POPUP_OFFSET * 2.6, 40)
	_changed()


## Da collegare al segnale tamer_ring_started del duello: il solo tasto a tempo.
func on_tamer_ring_started(ring: int, _seconds: float, _color: Color) -> void:
	state.ring = ring
	_changed()


## Da collegare al segnale tamer_ring_ended del duello.
func on_tamer_ring_ended(ring: int, on_time: bool) -> void:
	state.ring = -1
	if not on_time:
		_add_popup("fuori tempo", RESIST_COLOR, _tamer_popup, 38, On.TAMER)
	elif ring == DuelSystem.Ring.LAST_STAND:
		_add_popup("RESISTE!", PARRY_COLOR, _tamer_popup, config.last_parry_size, On.TAMER)
	else:
		_add_popup("PARATA!", PARRY_COLOR, _tamer_popup, config.last_parry_size, On.TAMER)
	_changed()


## Da collegare al segnale boss_preparing del duello: l'attacco si annuncia
## prima, così si sceglie sapendo cosa arriva.
func on_boss_preparing(attack: BossAttackData, _index: int) -> void:
	state.attack_name = attack.display_name
	state.attack_hits = attack.hit_delays.size()
	state.attack_special = attack.tamer_life_share > 0.0
	_changed()


## Da collegare al segnale who_can_act_changed del duello.
func on_who_can_act_changed(can_act: PackedByteArray, _current: int) -> void:
	state.can_act = can_act
	_changed()


## Da collegare al segnale actions_changed del duello.
func on_actions_changed(left: int, total: int) -> void:
	state.actions_left = left
	state.actions_total = total
	_changed()


## Da collegare al segnale action_confirmed del duello (regia, G2): scelta la
## voce, il ventaglio lascia vedere la scena. Se la mossa chiude, le bande.
func on_action_confirmed(fighter_index: int, choice: int, _element: TypeData, hits_boss: bool) -> void:
	_send_away(true)
	_struck = hits_boss
	if choice >= 0 and choice < state.boosts.size():
		_paid = state.boosts[choice]
	# Dopo l'azione si torna a scegliere chi agisce.
	_set_overview(true)
	var moves: Array[TechniqueData] = state.setup.fighters[fighter_index].moves
	var later: bool = choice > 0 and choice <= moves.size() and DuelMoveData.strikes_later(moves[choice - 1])
	_cinema = choice < state.closes.size() and state.closes[choice] == 1 and not later
	_hide_choice()


# Il ventaglio sparisce finché l'azione non è finita.
func _hide_choice() -> void:
	state.clear_choice()
	_changed()


func on_action_resolved(_fighter_index: int, _choice: int, element: TypeData, damage: int, matchup: int) -> void:
	_struck = true
	_add_popup(str(damage), _element_color(element), _boss_popup, 64)
	if matchup > 0:
		_add_popup("DEBOLE!", WEAK_COLOR, _boss_popup + Vector2(0.0, -0.07), 40)
	elif matchup < 0:
		_add_popup("resiste", RESIST_COLOR, _boss_popup + Vector2(0.0, -0.07), 34)
	# La mossa ha usato l'ordine del domatore: si dice una volta.
	if not _paid.is_empty():
		# Con tanti frutti è lunga: più piccola, se no passa davanti al boss.
		_add_popup(_paid, ALL_OUT_COLOR, _boss_popup + Vector2(0.0, 0.08), ElectricUi.fit(ElectricUi.title_font(), _paid, 40, config.popup_wide * size.x, 2.0, 24))
		_paid = ""
	_hide_choice()


# Una mossa senza colpo.
func on_support_resolved(_fighter_index: int, _choice: int, _family: int) -> void:
	_hide_choice()


## Da collegare al segnale fighter_dug del duello.
func on_fighter_dug(fighter: int, under: bool) -> void:
	state.dug[fighter] = under
	if under:
		state.clear_choice()
	_changed()


## Da collegare al segnale move_closed del duello: la mossa ha incassato.
func on_move_closed(_fighter_index: int, _choice: int, text: String) -> void:
	_cinema = true
	# Accanto al danno e a "DEBOLE!", non sopra: lì c'è la targa del boss.
	# Quando le scritte sono a sinistra del boss, ancora più a sinistra.
	var at: Vector2 = Vector2(minf(_boss_popup.x + 0.16, 0.86), _boss_popup.y - 0.04)
	if _is_beside():
		at = _boss_popup + Vector2(-0.16, -0.04)
	if not _struck:
		# Una cura o una protezione: sta su chi la riceve, non sul boss.
		at = _tamer_popup + Vector2(0.0, -0.1)
	var on: On = On.BOSS if _struck else On.TAMER
	_add_popup("CHIUDE!", WEAK_COLOR, at, 76, on)
	var what: String = text.trim_prefix("CHIUDE! ")
	if not what.is_empty() and what != "CHIUDE!":
		_add_popup(what, WHITE, _anchor(on) + Vector2(0.0, 0.11), 34, on)


func on_flurry_resolved(hits: int, _damage_each: int) -> void:
	_add_popup("x%d colpi" % hits, WHITE, _boss_popup + (Vector2(0.0, 0.06) if _is_beside() else Vector2(0.12, 0.0)), 40)


# Vero se le scritte sul boss stanno alla sua sinistra.
func _is_beside() -> bool:
	return _beside > 0.05


func on_counter_resolved(_fighter_index: int, element: TypeData, damage: int, _matchup: int) -> void:
	_cinema = true
	_add_popup("CONTRATTACCO!  %d" % damage, _element_color(element), _boss_popup, 54)


func on_all_out_changed(charge: float, maximum: float) -> void:
	state.charge = charge
	state.charge_max = maximum
	_changed()


## Da collegare al segnale all_out_incoming del duello: la scena è tutta loro.
func on_all_out_incoming() -> void:
	_send_away(true)
	_set_overview(true)
	_cinema = true
	_hide_choice()


func on_all_out_resolved(damage: int) -> void:
	_cinema = true
	_add_popup("ALL-OUT!  %d" % damage, ALL_OUT_COLOR, _boss_popup, 84)
	_hide_choice()


func on_focus_changed(focus: float, maximum: float) -> void:
	if not _focus_coming.is_empty():
		_add_popup(_focus_coming, DuelHudPart.FOCUS, GIVEN_POPUP, 50, On.NOBODY)
		_focus_coming = ""
	state.focus = focus
	state.focus_max = maxf(maximum, 1.0)
	_changed()


# --- Il boss ---

func on_boss_hp_changed(hp: int, max_hp: int) -> void:
	state.boss_hp = hp
	state.boss_max_hp = maxi(max_hp, 1)
	_changed()


func on_stagger_changed(hits: int, maximum: int) -> void:
	state.stagger = hits
	state.stagger_max = maximum
	_changed()


## Da collegare al segnale stagger_part_changed del duello.
func on_stagger_part_changed(part: float) -> void:
	state.stagger_part = part
	_changed()


func on_boss_downed(down: bool) -> void:
	state.down = down
	# Prima che cominci un attacco: il turno del boss lo salta. Dopo, no.
	state.skips_turn = down and state.attack_name.is_empty()
	# Appena caduto nella tana lo dice già il titolo.
	if down and not _fell_before:
		_add_popup("A TERRA!", WEAK_COLOR, _boss_popup + Vector2(0.0, 0.085), 96)
	_fell_before = false
	_changed()


func on_mark_changed(element: TypeData) -> void:
	state.mark = element
	_changed()


## Da collegare al segnale second_mark_changed del duello.
func on_second_mark_changed(element: TypeData) -> void:
	state.second_mark = element
	_changed()


## Da collegare al segnale mark_depth_changed del duello.
func on_mark_depth_changed(uses: int) -> void:
	state.mark_depth = uses
	_changed()


func on_reaction_triggered(reaction: ReactionData, damage: int, _effect: int) -> void:
	_add_popup("REAZIONE: %s  %d" % [reaction.display_name, damage], _element_color(reaction.element_a), _boss_popup + Vector2(0.0, 0.17), 46)


func on_boss_status_changed(vulnerable: bool, burn_turns: int, dazed: bool) -> void:
	state.vulnerable = vulnerable
	state.burn_turns = burn_turns
	state.dazed = dazed
	_changed()


## Da collegare al segnale boss_states_changed del duello.
func on_boss_states_changed(names: PackedStringArray) -> void:
	state.boss_states = names
	_changed()


## Da collegare al segnale waiting_changed del duello.
func on_waiting_changed(texts: PackedStringArray) -> void:
	state.waiting = texts
	_changed()


## Da collegare al segnale lone_moment_started del duello: da adesso, per un
## attimo, i numeri nascono uno dopo l'altro, come i loro lampi.
func on_lone_moment_started() -> void:
	_lone_left = config.lone_window
	_lone_count = 0


# Una scritta di un effetto che parte da solo.
func _add_lone_popup(value: String, color: Color, at: Vector2, font_size: int) -> void:
	_add_popup(value, color, at, font_size)
	if _lone_left > 0.0:
		_popups[-1]["age"] = -_lone_count * config.lone_step
		_lone_count += 1


func on_linger_changed(count: int) -> void:
	state.lingers = count
	_changed()


func on_linger_ticked(damage: int, element: TypeData, move: TechniqueData = null) -> void:
	_add_lone_popup("%s  %d" % [move.display_name if move != null else "resta", damage], _element_color(element), _boss_popup + Vector2(-0.1, 0.06), 40)


func on_burn_ticked(damage: int) -> void:
	_add_lone_popup("brucia  %d" % damage, TAKEN_COLOR, _boss_popup, 44)


## Da collegare al segnale boss_state_damage del duello.
func on_boss_state_damage(kind: String, damage: int) -> void:
	# Un po' più in basso delle altre scritte sul boss, per non sovrapporsi.
	_add_lone_popup("%s -%d" % [kind, damage], WEAK_COLOR, _boss_popup + STATE_POPUP_OFFSET, 36)


## Da collegare al segnale boss_attack_skipped del duello.
func on_boss_attack_skipped() -> void:
	state.target = DuelHudState.NO_TARGET
	_add_popup("attacco perso!", WEAK_COLOR, _boss_popup + STATE_POPUP_OFFSET * 2.0, 32)
	_changed()


## Da collegare al segnale boss_shaken del duello: le roccaforti liberate lo hanno scosso.
func on_boss_shaken(notches: int) -> void:
	_add_popup("GIÀ SCOSSO: Squilibrio +%d" % notches, WEAK_COLOR, _boss_popup + Vector2(0.0, 0.085), 50)


## Da collegare al segnale boss_rule_changed del duello: come sta la regola del boss.
func on_boss_rule_changed(notes: PackedStringArray, element: TypeData) -> void:
	state.rule_notes = notes
	state.riddle = element
	_changed()


## Da collegare al segnale boss_rule_worked del duello.
func on_boss_rule_worked(event: int, text: String, element: TypeData) -> void:
	if event == DuelBossRule.Event.SWEEPS:
		state.sweeping = true
		_changed()
	if text.is_empty():
		return
	var loud: bool = event in [DuelBossRule.Event.FULL, DuelBossRule.Event.SWEEPS, DuelBossRule.Event.STUCK, DuelBossRule.Event.DARKENS]
	if event == DuelBossRule.Event.DARKENS:
		_add_popup(text, WHITE, GAZE_POPUP, 64, On.NOBODY)
		return
	_add_popup(text, _element_color(element) if element != null else WHITE, _boss_popup + RULE_POPUP_OFFSET, 64 if loud else 42)


## Da collegare al segnale fighter_swept del duello: il colpo che prende tutti. I numeri
## stanno sulle caselle, perché la camera guarda il bersaglio.
func on_fighter_swept(fighter: int, damage: int) -> void:
	if state.away:
		return
	var cell: Rect2 = cell_rects()[fighter]
	var at: Vector2 = Vector2(cell.get_center().x, cell.position.y - 18.0) / size
	_add_popup("-%d" % damage if damage > 0 else "PARATO", TAKEN_COLOR if damage > 0 else SHIELD_COLOR, at, 42, On.NOBODY)


## Da collegare al segnale swept_shown della scena: con la schermata via le caselle non ci
## sono, il numero sta su di lui.
func on_swept_shown(damage: int, at: Vector2) -> void:
	if state.away:
		_add_popup("-%d" % damage if damage > 0 else "PARATO", TAKEN_COLOR if damage > 0 else SHIELD_COLOR, at.clamp(Vector2(0.06, 0.2), Vector2(0.94, 0.85)), 42, On.NOBODY)


## Da collegare al segnale boss_slept del duello: la vena del sonno era spezzata.
func on_boss_slept() -> void:
	state.sleepy = false
	state.sleeping = true
	state.in_scene = true
	_add_popup("DORME ANCORA!", WEAK_COLOR, _boss_popup + Vector2(0.0, 0.085), 80)
	_changed()


## Da collegare al segnale boss_enraged del duello: prima degli attacchi c'è da guardare lui.
func on_boss_enraged(_attacks: int) -> void:
	state.in_scene = true
	_changed()


## Da collegare al segnale boss_target_changed del duello: un mostro (o -1 =
## il domatore) è il bersaglio dell'attacco che parte.
func on_boss_target_changed(fighter: int) -> void:
	_send_away(false, true)
	state.sweeping = false
	state.spread = DuelBlows.Spread.ONE
	state.drawn = PackedInt32Array()
	state.guarded_target = DuelHudState.NO_TARGET
	state.target = fighter
	state.in_scene = false
	_cinema = false
	_changed()


## Da collegare al segnale blows_told del duello: chi prende i colpi, se non è uno solo.
func on_blows_told(spread: int, targets: PackedInt32Array) -> void:
	state.spread = spread
	state.drawn = targets.duplicate()
	if state.guarded_target == DuelHudState.NO_TARGET:
		state.guarded_target = state.target
	_changed()


## Da collegare al segnale hit_turned del duello: il colpo che arriva adesso è su target.
func on_hit_turned(target: int) -> void:
	state.target = target - 1
	_changed()


func on_boss_attack_started(attack: BossAttackData, _index: int) -> void:
	# Con le parate a tempo di prima i tasti servono: lì resta.
	_send_away(state.with_help, true)
	state.attack_name = attack.display_name
	_cinema = false
	_changed()


# --- Il domatore e la squadra ---

func on_tamer_hp_changed(hp: int, max_hp: int) -> void:
	state.tamer_hp = hp
	state.tamer_max_hp = maxi(max_hp, 1)
	_changed()


func on_tamer_healed(amount: int) -> void:
	_add_popup("CURA +%d" % amount if amount > 0 else "vita già piena", TAMER_HP_COLOR, _tamer_popup, 48, On.TAMER)


func on_shield_changed(active: bool) -> void:
	if active and not state.shield:
		_add_popup("SCUDO", SHIELD_COLOR, _tamer_popup, 44, On.TAMER)
	state.shield = active
	_changed()


## Da collegare al segnale barrier_changed del duello.
func on_barrier_changed(amount: int) -> void:
	if amount > state.barrier:
		_add_popup("BARRIERA", SHIELD_COLOR, _tamer_popup, 44, On.TAMER)
	state.barrier = amount
	_changed()


func on_boost_changed(active: bool) -> void:
	if active and not state.boost:
		_add_popup("SQUADRA POTENZIATA", ALL_OUT_COLOR, _tamer_popup + Vector2(0.12, 0.12), 44, On.TAMER)
	state.boost = active
	_changed()


## Da collegare al segnale fighter_line_changed del duello.
func on_fighter_line_changed(fighter: int, line_name: String, value: int, maximum: int) -> void:
	state.lines[fighter] = [line_name, value, maximum]
	_changed()


## Da collegare al segnale fighter_life_changed del duello.
func on_fighter_life_changed(fighter: int, life: float, max_life: float) -> void:
	state.life[fighter] = Vector2(life, max_life)
	_changed()


## Da collegare al segnale fighter_knocked_out del duello.
func on_fighter_knocked_out(fighter: int) -> void:
	state.knocked[fighter] = true
	_add_popup("KO!", KO_COLOR, _hit_popup(), 48, _hit_on())
	_changed()


## Da collegare al segnale fighter_revived del duello.
func on_fighter_revived(fighter: int) -> void:
	state.knocked.erase(fighter)
	if _rescuing:
		_rescuing = false
		_add_popup("IN PIEDI!", MONSTER_HP_COLOR, GIVEN_POPUP, 54, On.NOBODY)
		return
	_add_popup("IN PIEDI!", MONSTER_HP_COLOR, _tamer_popup, 44, On.TAMER)
	_changed()


## Da collegare al segnale fighter_shield_changed del duello.
func on_fighter_shield_changed(fighter: int, active: bool) -> void:
	if active:
		state.shielded[fighter] = true
	else:
		state.shielded.erase(fighter)
	_changed()


## Da collegare ai segnali fighter_saved e fighter_stage_changed del duello.
func on_fighter_saved(_fighter_index: int, saved_tamer: bool) -> void:
	_add_popup("SALVA IL DOMATORE!" if saved_tamer else "SI SALVA!", SHIELD_COLOR, _hit_popup(), 44, _hit_on())


func on_fighter_stage_changed(fighter: int, stage: int) -> void:
	state.stages[fighter] = stage
	_changed()


func on_hit_wasted(_hit: int) -> void:
	_add_popup("fuori tempo", RESIST_COLOR, _hit_popup(), 32, _hit_on())


func on_hit_resolved(_hit: int, result: int, damage: int) -> void:
	# A metà serie scritte corte e piccole: il colpo dopo può arrivare subito.
	_last_parry = {}
	match result:
		DuelSystem.Defense.PARRIED:
			_add_popup("PARATA!", PARRY_COLOR, _hit_popup(), 38, _hit_on())
			_last_parry = _popups[-1]
		DuelSystem.Defense.DODGED:
			_add_popup("SCHIVATA", WHITE, _hit_popup(), 36, _hit_on())
		DuelSystem.Defense.BLOCKED:
			_add_popup("SCUDO!", SHIELD_COLOR, _hit_popup(), 38, _hit_on())
		DuelSystem.Defense.SELF:
			_add_popup("SI COLPISCE! -%d" % damage, WEAK_COLOR, _boss_popup, 44)
		DuelSystem.Defense.LOST:
			_add_popup("A VUOTO", WHITE, _hit_popup(), 38, _hit_on())
		_:
			# Chi è già a terra non prende altro: niente "-0".
			if damage > 0:
				_add_popup("-%d" % damage, TAKEN_COLOR, _hit_popup(), 56, _hit_on())


## Da collegare al segnale boss_attack_finished del duello: se l'ultimo colpo è
## stato parato, la sua scritta è quella grande.
func on_boss_attack_finished() -> void:
	# Con gli interventi torna alla prossima scelta: prima può esserci chi va a terra da guardare.
	if not state.with_help:
		_send_away(false)
	if not _last_parry.is_empty():
		_last_parry["size"] = config.last_parry_size
	_last_parry = {}


## Da collegare al segnale counter_incoming del duello.
func on_counter_incoming(_fighter_index: int, _element: TypeData) -> void:
	_send_away(true)
	_show_scene()


## Da collegare al segnale title_shown della scena: un momento forte.
func on_title_shown(_title: String, _subtitle: String, _color: Color, _seconds: float) -> void:
	_show_scene()


# Le bande nere, e via quello che non serve finché dura la scena.
func _show_scene() -> void:
	_cinema = true
	state.in_scene = true
	_changed()


## Da collegare al segnale duel_ending del duello: la scena finale.
func on_duel_ending(_won: bool) -> void:
	_send_away(true)
	state.ring = -1
	_show_scene()
	_hide_choice()


func on_duel_ended(won: bool) -> void:
	_send_away(false)
	state.ended = true
	state.won = won
	_cinema = false
	_hide_choice()


# --- La scena dice dove sono le figure sullo schermo (da 0 a 1) ---

## Da collegare al segnale anchors_changed della scena: la testa del boss e
## quella del domatore. Le scritte nascono poco sopra.
func on_anchors_changed(boss: Vector2, tamer: Vector2) -> void:
	# Col boss vicino la testa è in alto, sotto la sua targa: le scritte gli
	# vanno a sinistra invece che sugli occhi (a destra c'è la luna).
	_beside = maxf(BOSS_POPUP_TOP - (boss.y - 0.03), 0.0) * config.popup_beside
	_boss_popup = Vector2(clampf(boss.x - _beside, 0.2, 0.85), clampf(boss.y - 0.03, BOSS_POPUP_TOP, 0.6))
	_tamer_popup = Vector2(clampf(tamer.x, 0.12, 0.6), clampf(tamer.y - 0.08, 0.26, 0.6))


## Da collegare al segnale target_anchor_changed della scena.
func on_target_anchor_changed(at: Vector2) -> void:
	_target_popup = Vector2(clampf(at.x, 0.12, 0.6), clampf(at.y - 0.06, 0.26, 0.6))


## Da collegare al segnale front_anchor_changed della scena: i piedi di chi si
## guarda. Le scritte su di lui nascono lì sopra.
func on_front_anchor_changed(at: Vector2) -> void:
	_speaker_popup = Vector2(clampf(at.x, 0.12, 0.6), clampf(at.y - 0.24, 0.28, 0.6))


## Da collegare al segnale menu_root_changed della scena: la terra davanti a chi
## si guarda. Il ventaglio nasce da lì.
func on_menu_root_changed(at: Vector2) -> void:
	state.menu_root = at


# --- Scritte volanti, bande, risultato ---

func _element_color(element: TypeData) -> Color:
	return ElectricUi.vivid(element.color) if element != null else WHITE


# Dove nascono le scritte di un colpo del boss: sul domatore o sul mostro mirato.
func _hit_popup() -> Vector2:
	return _target_popup if state.target >= 0 else _tamer_popup


func _hit_on() -> On:
	return On.TARGET if state.target >= 0 else On.TAMER


# Dove nascono adesso le scritte di boss, domatore o bersaglio.
func _anchor(on: On) -> Vector2:
	match on:
		On.TAMER:
			return _tamer_popup
		On.TARGET:
			return _target_popup
		On.NOBODY:
			return Vector2.ZERO
	return _boss_popup


func _add_popup(value: String, color: Color, at: Vector2, font_size: int, on: On = On.BOSS) -> void:
	# Se lì c'è già una scritta appena nata, questa scende di un gradino.
	var free_at: Vector2 = at
	for step: int in POPUP_MAX_STEPS:
		if not _popup_crowded(free_at):
			break
		free_at.y += POPUP_STEP
	_popups.append({"text": value, "color": color, "at": free_at, "age": 0.0, "size": font_size, "on": on, "from": _anchor(on), "shift": Vector2.ZERO})
	if _top != null:
		_top.queue_redraw()


func _popup_crowded(at: Vector2) -> bool:
	for popup: Dictionary in _popups:
		if popup["age"] >= POPUP_CROWD_SECONDS:
			continue
		var gap: Vector2 = (popup["at"] as Vector2) - at
		if absf(gap.x) < POPUP_NEAR.x and absf(gap.y) < POPUP_NEAR.y:
			return true
	return false


# Sotto ai pezzi: le due bande nere.
func _draw() -> void:
	if _bands <= 0.0:
		return
	var height: float = config.band_height * smoothstep(0.0, 1.0, _bands)
	draw_rect(Rect2(0.0, 0.0, size.x, height), Color.BLACK)
	draw_rect(Rect2(0.0, size.y - height, size.x, height), Color.BLACK)


## Dove sono adesso le scritte volanti, in pixel (anche per le prove).
func popup_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for popup: Dictionary in _popups:
		var at: Vector2 = _popup_at(popup)
		var width: float = ElectricUi.text_width(ElectricUi.title_font(), popup["text"], popup["size"], 2.0)
		out.append(Rect2(at.x - width * 0.5, at.y - (popup["size"] as int) * 0.74, width, (popup["size"] as int) * 0.8))
	return out


# Sale piano, e si ferma sotto la targa del boss.
func _popup_at(popup: Dictionary) -> Vector2:
	var at: Vector2 = ((popup["at"] as Vector2) + (popup["shift"] as Vector2)) * size + Vector2(0.0, -POPUP_RISE * (popup["age"] as float) / POPUP_SECONDS)
	if popup["on"] == On.BOSS and _beside_now > 0.0:
		# Una scritta larga si allunga verso sinistra, non sul muso del boss.
		var limit: float = ((popup["from"] as Vector2).x + (popup["shift"] as Vector2).x + config.popup_reach) * size.x
		var end: float = at.x + ElectricUi.text_width(ElectricUi.title_font(), popup["text"], popup["size"], 2.0) * 0.5
		at.x -= maxf(end - limit, 0.0) * clampf(_beside_now / 0.05, 0.0, 1.0)
	# Un nome lungo ("Corrente ascensionale") non esce dallo schermo.
	var half: float = ElectricUi.text_width(ElectricUi.title_font(), popup["text"], popup["size"], 2.0) * 0.5 + 14.0
	at.x = clampf(at.x, minf(half, size.x * 0.5), maxf(size.x - half, size.x * 0.5))
	at.y = maxf(at.y, _parts["boss"].area().end.y + (popup["size"] as int) * 0.76)
	return at


func _draw_top() -> void:
	for popup: Dictionary in _popups:
		if (popup["age"] as float) < 0.0:
			continue
		var share: float = popup["age"] / POPUP_SECONDS
		var at: Vector2 = _popup_at(popup)
		ElectricUi.say(_top, at, popup["text"], popup["size"], WHITE, popup["color"], 0.5, 2.0, 1.0 - share * share)
	if state.ring >= 0:
		ElectricUi.say(_top, Vector2(_tamer_popup.x, maxf(_tamer_popup.y - 0.03, 0.22)) * size, "SPAZIO!", 72, WHITE, PARRY_COLOR, 0.5, 3.0)
	if state.entering:
		ElectricUi.write(_top, Vector2(size.x - 60.0, size.y - config.band_height * 0.5 + 9.0), "INVIO  salta", 26, WHITE, 1.0)
	if state.ended and tells_end:
		_draw_end()


func _draw_end() -> void:
	_top.draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.5))
	var title: String = "VITTORIA" if state.won else "SCONFITTA"
	var color: Color = WEAK_COLOR if state.won else TAKEN_COLOR
	ElectricUi.say(_top, Vector2(size.x * 0.5, size.y * 0.5), title, 150, WHITE, color, 0.5, 6.0)
	ElectricUi.write(_top, Vector2(size.x * 0.5, size.y * 0.58), "R per ricominciare   ·   ESC per tornare al gioco", 32, WHITE, 0.5)
