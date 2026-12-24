class_name BurstExitTest
extends LinkFocusTest
## Prova dell'uscita dalla raffica (scenes/tests/test_burst_exit.tscn), nella
## partita vera. La telecamera restava bloccata nella vista della raffica quando
## la squadra rifiutava in silenzio una mossa confermata (trovato il 2026-12-24):
## il mouse non la girava più e le carte del level-up non si aprivano più.
## Ogni caso gioca la sua situazione coi tasti e col mouse, poi controlla che la
## telecamera torni alla vista classica, che il mouse la giri e che le carte di un
## level-up si aprano. Opzioni, dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<caso>   un caso solo: normal, resurfacing, cooldown, tail, lost, down
## Va lanciata con --fixed-fps 60. Senza opzioni si gioca come sempre.

const CASES: PackedStringArray = ["normal", "resurfacing", "cooldown", "tail", "lost", "down"]
const MOLE: MonsterData = preload("res://data/monsters/talpa_geode.tres")
const BOULDER_TOSS: TechniqueData = preload("res://data/moves/earth/boulder_toss.tres")
## I posti in squadra coi tasti FOUR_KEYS: furetto, medusa, talpa, lemure.
const FERRET: int = 0
const MOLE_PLACE: int = 2
const LEMUR: int = 3
## Un colpo che manda a terra chiunque.
const BIG_HIT: float = 1000000000.0
## Secondi (del gioco a passo fisso) entro cui la telecamera deve essere tornata
## e le carte aperte: la raffica più lunga di questa prova ne dura meno di 4.
const BACK_SECONDS: float = 8.0
const CARDS_SECONDS: float = 4.0
const WAIT_SECONDS: float = 6.0
## Quanti controlli fa ogni caso: la situazione, la telecamera, le carte.
const CHECKS_PER_CASE: int = 3

var _rig: CameraRig
var _progression: ProgressionSystem
var _real: float = 0.0
var _modes: Array[int] = []  # le inquadrature per cui è passata la telecamera
var _cards: bool = false  # le carte si sono aperte
var _closed_at: float = -1.0  # quando si è chiuso l'ultimo Focus


func _ready() -> void:
	process_priority = 200
	_game = GAME.instantiate()
	_listen_to(_game.get_node("Horde"))
	turn_on(_game, CONFIG)
	add_child(_game)
	if _option("--quit-at-end") != "":
		_run.call_deferred()


func _option(named: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg == named:
			return "sì"
		if arg.begins_with(named + "="):
			return arg.trim_prefix(named + "=")
	return ""


func _process(delta: float) -> void:
	super(delta)
	_real += delta


func _run() -> void:
	await _prepare(FOUR_KEYS)
	_meet()
	_no_evolution()
	_rig = _game.get_node("CameraRig")
	_progression = _game.get_node("ProgressionSystem")
	_rig.view_mode_changed.connect(func(mode: int) -> void: _modes.append(mode))
	_progression.level_up_changed.connect(func(active: bool) -> void:
		if active:
			_cards = true)
	_time.focus_changed.connect(func(active: bool) -> void:
		if not active:
			_closed_at = _real)
	_time.config.focus_max = 1000.0
	# Le mosse si danno una volta sola. Cambiarle fra un caso e l'altro farebbe
	# inciampare la mira: di una conferma rifiutata le resta l'area disegnata a
	# terra (e alla costellazione la stella) fino al prossimo cambio della coda.
	# È un difetto a parte, trovato il 2026-12-24 e non corretto qui.
	_give(FERRET, [FLARE])
	_give(MOLE_PLACE, [UNDERMINE, BOULDER_TOSS])
	_give(LEMUR, [SKYBOLT])
	print("L'uscita dalla raffica")
	var only: String = _option("--only")
	var done: int = 0
	for case: String in CASES:
		if only != "" and only != case:
			continue
		await call("_case_" + case)
		done += 1
	_finish("L'uscita dalla raffica", done * CHECKS_PER_CASE)


# --- I casi --------------------------------------------------------------------------

# Una mossa normale: raffica, poi la vista classica, come sempre.
func _case_normal() -> void:
	await _calm()
	await _press_focus()
	await _aim_at(FLARE, _at(4.0))
	_click()
	await _frames(2)
	var queued: bool = _squad._queue_slots.size() == 1
	await _close()
	var launched: bool = await _within(func() -> bool: return _launches.size() == 1, WAIT_SECONDS)
	_check(queued and launched and _modes.has(CameraRig.Mode.BURST), "una mossa normale: entra in coda, parte, e la telecamera passa per la raffica", _state())
	await _outcome("una mossa normale")
	print("  dalla chiusura del Focus alla vista classica: %.3f s" % (_back_at - _closed_at))


# La talpa sta ancora riemergendo da Undermine: si riapre subito il Focus e si
# conferma un'altra sua mossa, che la squadra rifiuta.
func _case_resurfacing() -> void:
	var mole: bool = _squad.monsters[MOLE_PLACE] == MOLE
	await _calm()
	await _press_focus()
	await _aim_at(UNDERMINE, _at(3.0))
	_click()
	await _close()
	await _within(func() -> bool: return _launches.size() == 1, WAIT_SECONDS)
	await _within(func() -> bool: return not _time._burst_lock, WAIT_SECONDS)
	await _press_focus()
	await _aim_soon(BOULDER_TOSS, _at(-3.0))
	var busy: bool = _squad._held[MOLE_PLACE] == 1
	_click()
	await _frames(2)
	_check(mole and _time.focus_active and busy and _squad._queue_slots.is_empty(), "la talpa che riemerge: la mossa confermata non entra in coda", _state())
	await _close()
	await _outcome("la talpa che riemerge")


# Una conferma che la lista del Focus non lascerebbe fare: la mossa è in ricarica
# (i controlli del canyon confermano saltando la lista).
func _case_cooldown() -> void:
	await _calm()
	await _press_focus()
	var slot: int = _slot(FLARE)
	_squad._cooldown_left[slot] = 5.0
	_aim.technique_confirmed.emit(slot, _at(4.0), _at(4.0))
	await _frames(2)
	_check(_time.focus_active and _squad._queue_slots.is_empty(), "una mossa in ricarica: la conferma non entra in coda", _state())
	await _close()
	await _outcome("una mossa in ricarica")


# La coda della raffica di prima: il Focus si riapre prima che la telecamera sia
# tornata, e si conferma una mossa buona di un altro mostro.
func _case_tail() -> void:
	await _calm()
	await _press_focus()
	await _aim_at(FLARE, _at(4.0))
	_click()
	await _close()
	await _within(func() -> bool: return _launches.size() == 1, WAIT_SECONDS)
	await _within(func() -> bool: return not _time._burst_lock, WAIT_SECONDS)
	await _press_focus()
	await _aim_soon(SKYBOLT, _at(-4.0))
	var in_burst: bool = _rig.mode() == CameraRig.Mode.BURST
	_click()
	await _frames(2)
	_check(_time.focus_active and in_burst and _squad._queue_slots.size() == 1, "il Focus riaperto in coda alla raffica: la mossa entra in coda con la telecamera ancora nella raffica", _state())
	await _close()
	var launched: bool = await _within(func() -> bool: return _launches.size() == 2, WAIT_SECONDS)
	await _outcome("il Focus riaperto in coda alla raffica", launched)


# L'unica mossa in coda si perde prima di partire: il suo mostro va a terra.
func _case_lost() -> void:
	await _calm()
	await _press_focus()
	await _aim_at(SKYBOLT, _at(4.0))
	_click()
	await _close()
	var charging: bool = await _within(func() -> bool: return _time._windup_left > 0.0, WAIT_SECONDS)
	_strike(LEMUR)
	_check(charging and _launches.is_empty() and _squad._queue_slots.is_empty() and _modes.has(CameraRig.Mode.BURST), "la mossa in coda si perde prima di partire: la coda si svuota senza nessun lancio", _state())
	await _outcome("la mossa persa prima di partire")


# Il mostro va a terra mentre si mira: la lista tiene la mira aperta, il clic
# conferma e la squadra rifiuta.
func _case_down() -> void:
	await _calm()
	await _press_focus()
	await _aim_at(FLARE, _at(4.0))
	_strike(FERRET)
	await _frames(3)
	var aiming: bool = _wheel._state == TechniqueWheel.State.CHOSEN
	_click()
	await _frames(2)
	_check(_time.focus_active and aiming and _squad._is_down(FERRET) and _squad._queue_slots.is_empty(), "il mostro a terra mentre si mira: la mira resta aperta e la conferma non entra in coda", _state())
	await _close()
	await _outcome("il mostro a terra mentre si mira")


# --- Gli attrezzi ---------------------------------------------------------------------

var _back_at: float = -1.0


# Dopo la chiusura del Focus: la telecamera torna, il mouse la gira, e le carte
# di un level-up si aprono. Poi sceglie quello che c'è da scegliere.
func _outcome(title: String, also: bool = true) -> void:
	var back: bool = await _within(func() -> bool: return _rig.mode() == CameraRig.Mode.CLASSIC, BACK_SECONDS)
	_back_at = _real
	var state: String = _state()
	var before: float = _rig.rotation_degrees.y
	_rig.on_looked(Vector2(60.0, 0.0))
	var turned: bool = not is_equal_approx(_rig.rotation_degrees.y, before)
	_rig.on_looked(Vector2(-60.0, 0.0))
	_check(back and turned and also, "%s: la telecamera torna alla vista classica e il mouse la gira" % title, state)
	_cards = false
	_progression._gain(_progression._needed())
	var came: bool = await _within(func() -> bool: return _cards, CARDS_SECONDS)
	_check(came, "%s: le carte del level-up si aprono" % title, _state())
	var moves: MovesSystem = _game.get_node("MovesSystem")
	await _frames(5)
	if _progression._choosing:
		_progression.on_card_picked(0)
	await _frames(5)
	while _time._learning:
		moves.on_refuse_chosen()
		await _frames(5)


# Lo stato di chi c'entra, da scrivere accanto a un controllo.
func _state() -> String:
	return "camera %d, punti ricordati %s, coda %s, burst_lock %s, scena %s, stelle %s, aree della mira %s" % [_rig.mode(), _rig._queued.keys(), _squad._queue_slots, _time._burst_lock, _time._scene, (_game.get_node("FocusConstellation") as FocusConstellation).shown(), _aim._queued.keys()]


# Aspetta che il gioco sia fermo e pronto per un caso nuovo: niente raffica, niente
# coda, mostri liberi, telecamera tornata. Poi nemici fermi e tutto ricaricato.
func _calm() -> void:
	await _within(func() -> bool: return not _time._burst_lock and not _time.focus_active and _squad._queue_slots.is_empty() and _rig.mode() == CameraRig.Mode.CLASSIC and not _time._scene and not _progression._choosing and Array(_squad._held).all(func(held: int) -> bool: return held == 0), BACK_SECONDS)
	_forget()
	_modes.clear()
	_squad._cooldown_left.fill(0.0)
	_time.focus = _time.config.focus_max
	_enemies(_ring(_at(4.0), 4) + _ring(_at(-4.0), 4) + _ring(_at(3.0), 3))


# Spazio: apre o chiude il Focus, come il giocatore.
func _press_focus() -> void:
	await _key(KEY_SPACE)


# Chiude il Focus con Spazio; se parte la presentazione, un altro Spazio la salta.
func _close() -> void:
	await _press_focus()
	if _time._cut_in_left > 0.0:
		await _press_focus()


# Sceglie la mossa e ci porta il mouse senza aspettare l'anteprima dei fili: come
# un giocatore svelto, in pochi fotogrammi.
func _aim_soon(move: TechniqueData, at: Vector2) -> void:
	var slot: int = _slot(move)
	_wheel._current = _squad._technique_owner[slot]
	_wheel._choose_row(Array(_wheel._monster_techniques[_wheel._current]).find(slot))
	await _frames(2)
	_point_at(at)
	await _frames(2)


# Un colpo di un élite che manda a terra il mostro.
func _strike(monster: int) -> void:
	(_game.get_node("EliteAttacks") as EliteAttacks).monster_struck.emit(monster, BIG_HIT, FLARE.type, true)


# Aspetta che succeda, al massimo tanti secondi del gioco a passo fisso.
func _within(what: Callable, seconds: float) -> bool:
	var until: float = _real + seconds
	while not what.call():
		if _real >= until:
			return false
		await get_tree().process_frame
	return true
