class_name BurstExitTest
extends LinkFocusTest
## Prova dell'uscita dalla raffica (scenes/tests/test_burst_exit.tscn), nella
## partita vera. La telecamera restava bloccata nella vista della raffica quando
## la squadra rifiutava in silenzio una mossa confermata (trovato il 2026-12-24):
## il mouse non la girava più e le carte del level-up non si aprivano più.
## Ogni caso gioca la sua situazione coi tasti e col mouse, poi controlla che la
## telecamera torni alla vista classica, che il mouse la giri e che le carte di un
## level-up si aprano.
## Controlla anche cosa resta a schermo di una mossa confermata (2026-12-24): la
## stella della costellazione e l'area a terra della mira si devono vedere solo
## per le mosse che la squadra ha davvero in coda, e cambiando le mosse subito
## dopo una conferma rifiutata non deve comparire nessun errore di script.
## E quando la squadra rinumera le mosse con qualcosa in coda (una mossa tolta
## a un mostro che viene prima nell'elenco), stella, area a terra e punti
## della telecamera devono restare quelli della mossa in coda, nel suo punto:
## nel Focus (renumber) e a raffica cominciata (renumber_burst).
## E il Focus riaperto subito dopo la raffica (reopen): finita la raffica la
## telecamera va sul mostro scelto, come in un Focus aperto con calma, anche se
## intanto è già entrata in coda una mossa nuova.
## Opzioni, dopo "--":
##   --quit-at-end      fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<caso>      un caso solo: normal, resurfacing, cooldown, tail, moves,
##                      renumber, renumber_burst, reopen, lost, down
##   --shots=<cartella> con --quit-at-end: per ogni caso una foto col Focus aperto
##                      dopo la conferma e una a telecamera tornata (serve uno
##                      schermo, anche finto: xvfb-run -a -s "-screen 0 1920x1080x24")
## Va lanciata con --fixed-fps 60. Senza opzioni si gioca come sempre.

## "lost" e "down" stanno in fondo: lasciano a terra il lemure e il furetto.
const CASES: PackedStringArray = ["normal", "resurfacing", "cooldown", "tail", "moves", "renumber", "renumber_burst", "reopen", "lost", "down"]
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
## Il Focus riaperto: dopo quanti secondi da quando si può riaprire, entro quanto la
## telecamera deve essere arrivata sul mostro, e quanto può sbagliare (parti di schermo).
const REOPENED: Array[float] = [0.1, 0.3, 0.5]
const FRAMED_SECONDS: float = 1.5
const FRAMED_NEAR: float = 0.001
## Quanto la telecamera può stare indietro sul mostro, che nel Focus cammina piano (unità).
const FRAMED_LAG: float = 0.1
## Quanto si aspetta, a squadra ferma, che la telecamera raggiunga il mostro del tutto.
const STILL_SECONDS: float = 1.0
## Quanti controlli fa ogni caso: la situazione, cosa si vede della coda, la
## telecamera, le carte. In più, alla fine, uno solo sugli errori di script.
const CHECKS_PER_CASE: int = 4
const CHECKS_OF: Dictionary[String, int] = {"reopen": 16}  # chi ne fa di più o di meno
const CHECKS_AT_END: int = 1


var _rig: CameraRig
var _progression: ProgressionSystem
var _constellation: FocusConstellation
var _errors: ScriptErrors = ScriptErrors.new()
var _case: String = ""  # il caso in corso (per il nome delle foto)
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
	_constellation = _game.get_node("FocusConstellation")
	OS.add_logger(_errors)
	_rig.view_mode_changed.connect(func(mode: int) -> void: _modes.append(mode))
	_progression.level_up_changed.connect(func(active: bool) -> void:
		if active:
			_cards = true)
	_time.focus_changed.connect(func(active: bool) -> void:
		if not active:
			_closed_at = _real)
	_time.config.focus_max = 1000.0
	# Le mosse si danno qui; le cambiano solo "moves", apposta (toglie alla talpa
	# Boulder Toss, che ai casi dopo non serve), e i due "renumber", che le
	# ridanno uguali per farle scalare di posto.
	_give(FERRET, [FLARE])
	_give(MOLE_PLACE, [UNDERMINE, BOULDER_TOSS])
	_give(LEMUR, [SKYBOLT])
	print("L'uscita dalla raffica")
	var only: String = _option("--only")
	var expected: int = CHECKS_AT_END
	for case: String in CASES:
		if only != "" and only != case:
			continue
		_case = case
		await call("_case_" + case)
		expected += CHECKS_OF.get(case, CHECKS_PER_CASE)
	OS.remove_logger(_errors)
	_check(_errors.count == 0, "nessun errore di script in tutta la prova", _errors.told())
	_finish("L'uscita dalla raffica", expected)


# --- I casi --------------------------------------------------------------------------

# Una mossa normale: raffica, poi la vista classica, come sempre.
func _case_normal() -> void:
	await _calm()
	await _press_focus()
	await _aim_at(FLARE, _at(4.0))
	_click()
	await _frames(2)
	var queued: bool = _squad._queue_slots.size() == 1
	var seen: bool = _only_queue_shown()
	var seen_state: String = _state()
	await _snap("focus")
	await _close()
	var launched: bool = await _within(func() -> bool: return _launches.size() == 1, WAIT_SECONDS)
	_check(queued and launched and _modes.has(CameraRig.Mode.BURST), "una mossa normale: entra in coda, parte, e la telecamera passa per la raffica", _state())
	_check(seen, "una mossa normale: finché è in coda si vedono la sua stella e la sua area a terra, e solo quelle", seen_state)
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
	await _seen("la talpa che riemerge")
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
	await _seen("una mossa in ricarica")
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
	await _seen("il Focus riaperto in coda alla raffica")
	await _close()
	var launched: bool = await _within(func() -> bool: return _launches.size() == 2, WAIT_SECONDS)
	await _outcome("il Focus riaperto in coda alla raffica", launched)


# Una conferma rifiutata (la mossa è in ricarica quando arriva il clic) e subito
# dopo l'elenco delle mosse si accorcia: la mossa rifiutata era l'ultima
# dell'elenco, e il suo posto non c'è più. La mira non deve andarla a cercare.
func _case_moves() -> void:
	await _calm()
	# In fondo all'elenco, anche se una carta dei casi prima ha insegnato una mossa.
	_skybolt_last()
	await _press_focus()
	await _aim_at(SKYBOLT, _at(-4.0))
	var slot: int = _slot(SKYBOLT)
	var before: int = _squad._techniques.size()
	_squad._cooldown_left[slot] = 5.0
	_click()
	_give(MOLE_PLACE, [UNDERMINE])
	await _frames(3)
	_check(slot == before - 1 and _time.focus_active and _squad._queue_slots.is_empty() and _squad._techniques.size() <= slot, "le mosse cambiate dopo una conferma rifiutata: la conferma non entra in coda e l'elenco è più corto del posto che aveva", "posto %d, mosse %d → %d, %s" % [slot, before, _squad._techniques.size(), _state()])
	await _seen("le mosse cambiate dopo una conferma rifiutata")
	await _close()
	await _outcome("le mosse cambiate dopo una conferma rifiutata")


# Nel Focus, con una mossa in coda, la squadra rinumera le mosse: la mossa resta in
# coda con un altro numero, e deve tenere la stella, l'area a terra e i punti della
# telecamera, nel punto mirato.
func _case_renumber() -> void:
	await _calm()
	_skybolt_last()
	await _press_focus()
	await _aim_at(SKYBOLT, _at(-4.0))
	_click()
	await _frames(2)
	var before: PackedInt32Array = _squad._queue_slots.duplicate()
	var aimed: Vector2 = _squad._queue_a[0] if _squad._queue_a.size() == 1 else Vector2.INF
	_renumber()
	await _frames(3)
	var after: PackedInt32Array = _squad._queue_slots
	var still: bool = after.size() == 1 and _squad._techniques[after[0]] == _live(SKYBOLT) and _squad._queue_a[0] == aimed
	_check(before.size() == 1 and still and after[0] != before[0] and _time.focus_active, "le mosse rinumerate nel Focus: la mossa resta in coda, con un altro numero e lo stesso punto", "coda %s → %s, %s" % [before, after, _state()])
	_check(_only_queue_shown() and _all_at(aimed), "le mosse rinumerate nel Focus: stella, area a terra e punti della telecamera restano i suoi, nel punto mirato", "punto %s, %s" % [aimed, _places()])
	await _snap("focus")
	await _close()
	var launched: bool = await _within(func() -> bool: return _launches.size() == 1, WAIT_SECONDS)
	await _outcome("le mosse rinumerate nel Focus", launched and _modes.has(CameraRig.Mode.BURST))


# La stessa cosa a raffica cominciata: due mosse in coda, parte la prima, e prima
# che parta la seconda la squadra rinumera. La seconda tiene stella e area finché
# non parte, e la telecamera segue anche lei.
func _case_renumber_burst() -> void:
	await _calm()
	_skybolt_last()
	await _press_focus()
	await _aim_at(FLARE, _at(4.0))
	_click()
	await _frames(2)
	await _aim_at(SKYBOLT, _at(-4.0))
	_click()
	await _frames(2)
	var queued: bool = _squad._queue_slots.size() == 2
	await _close()
	var first: bool = await _within(func() -> bool: return _launches.size() == 1, WAIT_SECONDS)
	var followed: int = _rig._launched
	var before: PackedInt32Array = _squad._queue_slots.duplicate()
	var aimed: Vector2 = _squad._queue_a[0] if _squad._queue_a.size() == 1 else Vector2.INF
	_renumber()
	await _frames(2)
	var after: PackedInt32Array = _squad._queue_slots
	var still: bool = after.size() == 1 and _squad._techniques[after[0]] == _live(SKYBOLT) and _squad._queue_a[0] == aimed
	_check(queued and first and before.size() == 1 and still and after[0] != before[0], "le mosse rinumerate nella raffica: la seconda mossa resta in coda, con un altro numero e lo stesso punto", "coda %s → %s, %s" % [before, after, _state()])
	var stars: PackedInt32Array = _constellation.shown()
	var areas: Array = _aim.queued_areas().keys()
	_check(stars == after and areas == Array(after), "le mosse rinumerate nella raffica: la seconda tiene la stella e l'area a terra finché non parte", _state())
	var second: bool = await _within(func() -> bool: return _launches.size() == 2, WAIT_SECONDS)
	await _frames(2)
	var both: bool = followed == 1 and _rig._launched == 2
	print("  colpi seguiti dalla telecamera: %d dopo il primo, %d dopo il secondo" % [followed, _rig._launched])
	await _outcome("le mosse rinumerate nella raffica", second and both)


# Il Focus si riapre appena si può, con la telecamera ancora sull'ultimo colpo, e si
# sceglie il lemure: finita la raffica la telecamera deve inquadrare lui.
func _case_reopen() -> void:
	# Come lo inquadra un Focus aperto con calma: è il termine di confronto.
	await _calm()
	await _press_focus()
	await _key(KEY_4)
	await _seconds_real(FRAMED_SECONDS)
	var usual: Vector2 = await _lemur_framed()
	await _press_focus()
	for after: float in REOPENED:
		await _reopen(after)
		var from: int = _rig.mode()
		await _key(KEY_4)
		await _seconds_real(FRAMED_SECONDS)
		# Prima col lemure che gira (la telecamera gli sta dietro), poi da fermo.
		var there_in_time: bool = _wheel._current == LEMUR and _in_focus_view(_rig.config.focus_tilt_degrees)
		var framed: Vector2 = await _lemur_framed()
		_check(there_in_time and framed.distance_to(usual) < FRAMED_NEAR,
				"il Focus riaperto dopo %.1f s: la telecamera inquadra il mostro scelto, come sempre" % after, "era %d; in tempo %s; da fermo in %s, di solito %s; %s; %s" % [from, there_in_time, framed, usual, _view_now(), _state()])
		# Una mossa da mirare lontano: la vista è quella della mira.
		await _aim_soon(SKYBOLT, _at(-4.0))
		await _seconds_real(FRAMED_SECONDS)
		_check(_in_focus_view(_rig.config.aim_tilt_degrees), "il Focus riaperto dopo %.1f s: e mirando si allarga sulla gittata" % after, _view_now())
		await _press_focus()
	# La mossa nuova entra in coda prima che la raffica di prima sia finita di guardare: la
	# telecamera va lo stesso sul mostro che adesso è scelto.
	await _reopen(REOPENED[0])
	await _aim_soon(SKYBOLT, _at(-4.0))
	_click()
	await _frames(2)
	var early: bool = _rig.mode() == CameraRig.Mode.BURST and _squad._queue_slots.size() == 1
	await _seconds_real(FRAMED_SECONDS)
	_check(early and _time.focus_active and _in_focus_view(_rig.config.focus_tilt_degrees), "il Focus riaperto con una mossa già in coda: la telecamera va sul mostro scelto lo stesso", "%s; %s" % [_view_now(), _state()])
	_modes.clear()
	await _close()
	var launched: bool = await _within(func() -> bool: return _launches.size() == 2, WAIT_SECONDS)
	await _outcome("la mossa confermata nel Focus riaperto", launched and _modes.has(CameraRig.Mode.BURST))
	# La stessa mossa, ma il Focus si richiude mentre la telecamera è ancora sull'ultimo colpo:
	# da una raffica si passa dritti all'altra.
	await _reopen(REOPENED[0])
	await _aim_soon(SKYBOLT, _at(-4.0))
	_click()
	await _frames(2)
	var still: bool = _rig.mode() == CameraRig.Mode.BURST and _squad._queue_slots.size() == 1
	_modes.clear()
	await _close()
	launched = await _within(func() -> bool: return _launches.size() == 2, WAIT_SECONDS)
	_check(still and launched and _modes.is_empty() and _rig.mode() == CameraRig.Mode.BURST and _rig._shots.size() == 1 and _rig._launched == 1,
			"il Focus riaperto e richiuso con una mossa in coda, dentro la raffica: la telecamera segue il colpo nuovo senza uscirne", "cambi %s; %s" % [_modes, _state()])
	await _outcome("la raffica attaccata alla raffica")
	# Riaperto e richiuso senza scegliere niente.
	await _reopen(REOPENED[0])
	await _frames(3)
	await _press_focus()
	await _outcome("il Focus riaperto e richiuso subito")
	# Riaperto, guardato con la telecamera sul mostro, e richiuso.
	await _reopen(REOPENED[1])
	await _seconds_real(FRAMED_SECONDS)
	var there: bool = _rig.mode() == CameraRig.Mode.FOCUS
	await _press_focus()
	await _outcome("il Focus riaperto e richiuso con calma", there)


# Una raffica di un colpo del furetto, e il Focus riaperto tanti secondi dopo che si può.
func _reopen(after: float) -> void:
	await _calm()
	await _press_focus()
	await _aim_at(FLARE, _at(4.0))
	_click()
	await _close()
	await _within(func() -> bool: return _launches.size() == 1, WAIT_SECONDS)
	await _within(func() -> bool: return not _time._burst_lock, WAIT_SECONDS)
	await _seconds_real(after)
	await _press_focus()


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
	await _seen("la mossa persa prima di partire")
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
	await _seen("il mostro a terra mentre si mira")
	await _close()
	await _outcome("il mostro a terra mentre si mira")


# --- Gli attrezzi ---------------------------------------------------------------------

var _back_at: float = -1.0


# La telecamera è nella vista del Focus con quell'inclinazione, arrivata dove deve.
func _in_focus_view(tilt: float) -> bool:
	var target: Array = _rig._target()
	return _time.focus_active and _rig.mode() == CameraRig.Mode.FOCUS and is_equal_approx(_rig._tilt, tilt) \
			and _rig._offset.distance_to(target[0]) < FRAMED_LAG and absf(_rig._distance - (target[2] as float)) < 0.01


func _lemur_on_screen() -> Vector2:
	return _rig.unproject_position(TerrainData.ground(_rig.terrain, _squad._world_positions[LEMUR])) / _rig.get_viewport().get_visible_rect().size


# Dove la telecamera tiene il lemure sullo schermo, a squadra ferma. Nel Focus lui continua a
# girare attorno al domatore e la telecamera lo segue restando sempre indietro di 0,07 unità, dalla
# parte da cui arriva: in due punti opposti del giro fa un centesimo di schermo, che non è un errore.
func _lemur_framed() -> Vector2:
	_squad.set_process(false)
	await _seconds_real(STILL_SECONDS)
	var at: Vector2 = _lemur_on_screen()
	_squad.set_process(true)
	return at


func _view_now() -> String:
	return "vista %d, inclinata %.1f, lontana %.1f, il lemure in %s" % [_rig.mode(), _rig._tilt, _rig._distance, _lemur_on_screen()]


func _seconds_real(seconds: float) -> void:
	var until: float = _real + seconds
	while _real < until:
		await get_tree().process_frame


# Dopo la chiusura del Focus: la telecamera torna, il mouse la gira, e le carte
# di un level-up si aprono. Poi sceglie quello che c'è da scegliere.
func _outcome(title: String, also: bool = true) -> void:
	var back: bool = await _within(func() -> bool: return _rig.mode() == CameraRig.Mode.CLASSIC, BACK_SECONDS)
	_back_at = _real
	await _snap("dopo")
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


# Di una mossa confermata la stella della costellazione e l'area a terra della
# mira si vedono se la squadra l'ha in coda, e solo allora: né di più né di meno.
func _only_queue_shown() -> bool:
	var queue: Array = Array(_squad._queue_slots)
	var areas: Array = _aim.queued_areas().keys()
	queue.sort()
	areas.sort()
	return _constellation.shown() == _squad._queue_slots and areas == queue


# Mette Skybolt in fondo all'elenco delle mosse (la squadra toglie le mosse che si
# ridanno a un mostro e le rimette in fondo): così la talpa viene prima di lei.
func _skybolt_last() -> void:
	_give(LEMUR, [SKYBOLT])


# Fa scalare di posto le mosse che vengono dopo quelle della talpa: gliele ridà uguali.
func _renumber() -> void:
	var again: Array[TechniqueData] = []
	for move: TechniqueData in [UNDERMINE, BOULDER_TOSS]:
		if _slot(move) != -1:
			again.append(move)
	_give(MOLE_PLACE, again)


# La stella, l'area a terra e i punti della telecamera della prima mossa in coda
# sono nel punto mirato.
func _all_at(aimed: Vector2) -> bool:
	if _squad._queue_slots.is_empty() or _constellation._stars.is_empty():
		return false
	var slot: int = _squad._queue_slots[0]
	var area: Array = _aim.queued_areas().get(slot, [])
	var points: PackedVector2Array = _rig.queued_points().get(slot, PackedVector2Array())
	return _constellation._stars[0].at == aimed and area.size() == 2 and area[0] == aimed and points.size() > 0 and points[0] == aimed


# Dove stanno stella, area e punti, da scrivere accanto al controllo.
func _places() -> String:
	return "stelle %s, aree %s, punti della telecamera %s, %s" % [_constellation._stars.map(func(star: Dictionary) -> Vector2: return star.at), _aim.queued_areas(), _rig.queued_points(), _state()]


# Il controllo di cosa si vede, col Focus ancora aperto; poi la foto, se chiesta.
func _seen(title: String) -> void:
	_check(_only_queue_shown(), "%s: si vedono la stella e l'area a terra delle mosse in coda, e solo quelle" % title, _state())
	await _snap("focus")


# Una foto del momento, se sono state chieste (--shots).
func _snap(moment: String) -> void:
	if _shots_folder() != "":
		await _photo("%s_%s" % [_case, moment])


# Lo stato di chi c'entra, da scrivere accanto a un controllo.
func _state() -> String:
	return "camera %d, punti ricordati %s, coda %s, burst_lock %s, scena %s, stelle %s, aree della mira %s" % [_rig.mode(), _rig.queued_points().keys(), _squad._queue_slots, _time._burst_lock, _time._scene, _constellation.shown(), _aim.queued_areas().keys()]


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
