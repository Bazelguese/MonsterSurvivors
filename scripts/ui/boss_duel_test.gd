extends Node3D
## Prova del duello col boss (docs/PIANO_BOSS.md, passo D1):
## scenes/tests/test_boss_duel.tscn.
## Senza opzioni si gioca: squadra fissa (data/duel/prova_squadra.tres) contro
## il boss di prova. Tasti: W/S + Invio oppure 1-5 per scegliere, Spazio para,
## D o Shift schiva, R ricomincia, Esc torna al gioco. Si apre anche dal gioco:
## nella schermata della squadra, pulsante o tasto B.
## Opzioni (dopo "--"):
##   --check         niente partita: i controlli automatici. Nel pannello
##                   Output un "[ok]" o "[NO]" per controllo, poi la riga
##                   "Duello col boss: tutto come previsto (N controlli)."
##                   oppure l'elenco di cosa non va.
##   --quit-at-end   si chiude da sola alla fine (codice 1 se qualcosa non va)
##   --bot=parry|dodge|none   gioca da sola a velocità vera (per i video)

## Passo dell'orologio nei controlli, in secondi.
const STEP: float = 0.01
## Attesa massima (secondi del duello) per un evento, nei controlli.
const WAIT_LIMIT: float = 60.0
## I bot: quanto manca al colpo quando premono.
const BOT_PARRY_AT: float = 0.05
const BOT_DODGE_AT: float = 0.20
## A velocità vera il bot aspetta un attimo prima di scegliere, così nei
## video si vede la lista.
const BOT_THINK_SECONDS: float = 1.1

@export var squad: DuelSetup
## La scena a cui si torna con Esc.
@export_file("*.tscn") var exit_scene: String = "res://scenes/main.tscn"

var _duel: DuelSystem
var _hud: DuelHud
## Quante volte l'interfaccia ha chiesto di ricominciare.
var _restarts: int = 0
var _exits: int = 0
## Con --bot e --quit-at-end: secondi di attesa dopo la fine, poi si chiude.
var _bot_quit_left: float = 2.5
var _check_mode: bool = false
var _quit_at_end: bool = false
var _bot: String = ""
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
## Tutti i segnali del duello, in ordine: {name, args}.
var _events: Array[Dictionary] = []
var _boss: BossData
## L'orologio dei controlli e, per ogni anello comparso, quando colpisce.
var _clock: float = 0.0
var _impacts: PackedFloat32Array = PackedFloat32Array()
## Il bot: quante offerte e quanti anelli ha già visto, e quando deve premere.
var _bot_offers: int = 0
var _bot_rings: int = 0
var _bot_presses: PackedFloat32Array = PackedFloat32Array()
var _bot_clock: float = 0.0
## Quando il bot sceglierà la voce (meno di zero = niente da scegliere).
var _bot_choose_at: float = -1.0

var _water: TypeData = load("res://data/types/water.tres")
var _fire: TypeData = load("res://data/types/fire.tres")
var _metal: TypeData = load("res://data/types/metal.tres")


func _ready() -> void:
	_read_args()
	_duel = find_child("DuelSystem", true, false) as DuelSystem
	_hud = find_child("DuelHud", true, false) as DuelHud
	_boss = _duel.boss
	_listen()
	_hud.restart_requested.connect(_on_restart_requested)
	_hud.exit_requested.connect(_on_exit_requested)
	if _check_mode:
		_duel.set_process(false)
		await _run_checks()
		_finish()
		return
	_bot_reset()
	_duel.start(squad)


func _process(delta: float) -> void:
	if _check_mode or _bot == "":
		return
	_bot_tick(delta)
	if _quit_at_end and _count("duel_ended") > 0:
		_bot_quit_left -= delta
		if _bot_quit_left <= 0.0:
			get_tree().quit(0)


func _on_exit_requested() -> void:
	_exits += 1
	if not _check_mode and not exit_scene.is_empty():
		get_tree().change_scene_to_file(exit_scene)


func _on_restart_requested() -> void:
	_restarts += 1
	if not _check_mode:
		get_tree().reload_current_scene()


func _read_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--check":
			_check_mode = true
		elif arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--bot="):
			_bot = arg.trim_prefix("--bot=")


func _listen() -> void:
	# Solo i segnali del duello, non quelli di ogni nodo (ready, renamed...).
	for info: Dictionary in (_duel.get_script() as Script).get_script_signal_list():
		var signal_name: String = info["name"]
		_duel.connect(signal_name, _recorder(signal_name, (info["args"] as Array).size()))


# Un ricevitore con tanti argomenti quanti ne ha il segnale.
func _recorder(signal_name: String, count: int) -> Callable:
	match count:
		1: return func(a: Variant) -> void: _record_args(signal_name, [a])
		2: return func(a: Variant, b: Variant) -> void: _record_args(signal_name, [a, b])
		3: return func(a: Variant, b: Variant, c: Variant) -> void: _record_args(signal_name, [a, b, c])
		5: return func(a: Variant, b: Variant, c: Variant, d: Variant, e: Variant) -> void: _record_args(signal_name, [a, b, c, d, e])
		7: return func(a: Variant, b: Variant, c: Variant, d: Variant, e: Variant, f: Variant, g: Variant) -> void: _record_args(signal_name, [a, b, c, d, e, f, g])
	push_error("Prova del duello: segnale %s con %d argomenti non previsto" % [signal_name, count])
	return func() -> void: pass


func _record_args(signal_name: String, args: Array) -> void:
	_events.append({"name": signal_name, "args": args})
	if signal_name == "hit_incoming":
		_impacts.append(_clock + (args[1] as float))


# --- Strumenti dei controlli ---

func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("[ok] " if ok else "[NO] ", what)
	if not ok:
		_failures.append(what)


func _all(signal_name: String) -> Array[Array]:
	var found: Array[Array] = []
	for event: Dictionary in _events:
		if event["name"] == signal_name:
			found.append(event["args"])
	return found


func _last(signal_name: String) -> Array:
	var found: Array[Array] = _all(signal_name)
	return found[found.size() - 1] if not found.is_empty() else []


func _count(signal_name: String) -> int:
	return _all(signal_name).size()


func _tick() -> void:
	_clock += STEP
	_duel.advance(STEP)


func _step(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_tick()


# Avanza finché all'anello numero "ring" (contati dall'avvio) mancano "left"
# secondi al colpo. Se l'anello non è ancora comparso, lo aspetta.
func _step_to_impact(ring: int, left: float) -> void:
	var waited: float = 0.0
	while _impacts.size() <= ring and waited < WAIT_LIMIT:
		_tick()
		waited += STEP
	while _clock < _impacts[ring] - left - STEP * 0.5:
		_tick()


# Avanza finché il segnale è partito "count" volte (o scade l'attesa).
func _step_until_count(signal_name: String, count: int) -> bool:
	var waited: float = 0.0
	while _count(signal_name) < count and waited < WAIT_LIMIT:
		_tick()
		waited += STEP
	return _count(signal_name) >= count


# Avanza finché tocca al giocatore nel giro "round" (o scade l'attesa).
func _step_until_player_turn(round: int) -> bool:
	var waited: float = 0.0
	while _last("turn_changed") != [DuelSystem.Side.PLAYER, round] and waited < WAIT_LIMIT:
		_tick()
		waited += STEP
	return _last("turn_changed") == [DuelSystem.Side.PLAYER, round]


func _start(setup: DuelSetup, boss: BossData = null) -> void:
	_events.clear()
	_clock = 0.0
	_impacts.clear()
	_duel.boss = boss if boss != null else _boss
	_duel.start(setup)


func _fighter(source: DuelFighter, moves: Array[TechniqueData]) -> DuelFighter:
	var fighter: DuelFighter = DuelFighter.new()
	fighter.monster = source.monster
	fighter.stage = source.stage
	fighter.power_multiplier = source.power_multiplier
	fighter.moves = moves
	return fighter


# Una copia della squadra di prova con vita e Focus diversi.
func _setup(hp: int, focus: float) -> DuelSetup:
	var setup: DuelSetup = DuelSetup.new()
	setup.fighters = squad.fighters.duplicate()
	setup.tamer_hp = hp
	setup.tamer_max_hp = squad.tamer_max_hp
	setup.focus = focus
	return setup


func _boss_with_hp(hp: float) -> BossData:
	var boss: BossData = _boss.duplicate() as BossData
	boss.max_hp = hp
	return boss


func _focus() -> float:
	return _last("focus_changed")[0]


func _boss_hp() -> int:
	return _last("boss_hp_changed")[0]


func _tamer_hp() -> int:
	return _last("tamer_hp_changed")[0]


# Sceglie e aspetta che l'azione finisca.
func _act(choice: int) -> void:
	_duel.on_action_chosen(choice)
	_step(_duel.config.action_seconds + STEP)


# --- I controlli ---

func _run_checks() -> void:
	_check_data()
	_check_player_turn()
	_check_boss_turn()
	_check_whole_games()
	await _check_keys()


func _check_data() -> void:
	_check(_boss != null and _boss.attacks.size() == 4, "dati: il boss ha 4 attacchi")
	_check(_boss.types.size() == 2, "dati: il boss ha due elementi")
	var rhythms_ok: bool = true
	for attack: BossAttackData in _boss.attacks:
		var total: float = 0.0
		for delay: float in attack.hit_delays:
			total += delay
		rhythms_ok = rhythms_ok and total > 0.0 and attack.ring_seconds > 0.0 and attack.damage_per_hit > 0.0
	_check(rhythms_ok, "dati: ogni attacco ha ritmo, anello e danno")
	_check(squad != null and squad.fighters.size() == 3, "dati: la squadra di prova ha 3 mostri")
	_check(is_equal_approx(_duel.config.move_focus_cost, 25.0), "dati: una mossa costa 25 Focus")


func _check_player_turn() -> void:
	_start(squad)
	var turn: Array = _last("turn_changed")
	_check(_count("turn_changed") == 1 and turn[0] == DuelSystem.Side.PLAYER and turn[1] == 1, "avvio: turno del giocatore, giro 1")
	_check(_count("duel_started") == 1, "avvio: duel_started parte una volta")
	_check(_boss_hp() == 450 and _tamer_hp() == 100 and is_equal_approx(_focus(), 100.0), "avvio: boss 450, domatore 100, Focus 100")
	var offer: Array = _last("choices_offered")
	_check(offer[0] == 0 and (offer[1] as PackedStringArray).size() == 4, "medusa: 4 voci (base + 3 mosse)")
	_check(offer[1][0] == "Attacco base" and offer[1][1] == "Water Jet", "medusa: i nomi delle voci")
	_check(offer[3] == PackedFloat32Array([0.0, 25.0, 25.0, 25.0]), "medusa: costi 0, 25, 25, 25")
	_check(offer[4] == PackedInt32Array([15, 46, 46, 46]), "medusa: danni 15, 46, 46, 46 (ha: %s)" % [offer[4]])
	_check(offer[5] == PackedInt32Array([1, 1, 1, 1]), "medusa: tutte sulla debolezza")
	_check(offer[6] == PackedByteArray([1, 1, 1, 1]), "medusa: tutte disponibili")

	_duel.on_action_chosen(1)
	var action: Array = _last("action_resolved")
	_check(action == [0, 1, _water, 46, 1], "mossa della medusa: 46 d'Acqua sulla debolezza (ha: %s)" % [action])
	_check(_boss_hp() == 404 and is_equal_approx(_focus(), 75.0), "mossa della medusa: boss a 404, Focus a 75")
	# Durante l'attesa dell'azione non si può scegliere.
	_step(_duel.config.action_seconds * 0.5)
	_duel.on_action_chosen(1)
	_check(_count("action_resolved") == 1 and _boss_hp() == 404, "scelta durante l'azione: ignorata")
	_step(_duel.config.action_seconds * 0.5 + STEP)

	offer = _last("choices_offered")
	_check(offer[0] == 1 and offer[4] == PackedInt32Array([12, 36, 36, 36]), "furetto: danni 12, 36, 36, 36 (ha: %s)" % [offer[4]])
	_check(offer[5] == PackedInt32Array([0, 0, 0, 0]), "furetto: né debolezza né resistenza")
	_duel.on_action_chosen(9)
	_check(_count("action_resolved") == 1, "voce che non esiste: ignorata")
	_act(2)
	_check(_last("action_resolved") == [1, 2, _fire, 36, 0] and _boss_hp() == 368, "mossa del furetto: 36 di Fuoco, boss a 368")

	offer = _last("choices_offered")
	_check(offer[0] == 2 and (offer[1] as PackedStringArray).size() == 3, "tartaruga: 3 voci (base + 2 mosse)")
	_check(offer[4] == PackedInt32Array([8, 25, 25]) and offer[5] == PackedInt32Array([-1, -1, -1]), "tartaruga: danni 8, 25, 25, il boss resiste (ha: %s)" % [offer[4]])
	_check(offer[6] == PackedByteArray([1, 1, 1]), "tartaruga: con Focus 25 esatto la mossa si può usare")
	_duel.on_action_chosen(1)
	_check(_last("action_resolved") == [2, 1, _metal, 25, -1] and _boss_hp() == 343, "mossa della tartaruga: 25 di Metallo, boss a 343")
	_check(is_equal_approx(_focus(), 25.0), "dopo tre mosse il Focus è a 25")

	# Giro 2: Focus +10.
	_check(_step_until_player_turn(2), "dopo il turno del boss torna il giocatore, giro 2")
	_check(is_equal_approx(_focus(), 35.0), "giro 2: il Focus sale di 10 (ha: %s)" % _focus())

	# Focus che non basta per una mossa.
	_start(_setup(100, 20.0))
	offer = _last("choices_offered")
	_check(offer[6] == PackedByteArray([1, 0, 0, 0]), "Focus 20: solo l'attacco base è disponibile")
	_duel.on_action_chosen(1)
	_check(_count("action_resolved") == 0 and _boss_hp() == 450 and is_equal_approx(_focus(), 20.0), "mossa senza Focus: non cambia niente")
	_duel.on_action_chosen(0)
	_check(_last("action_resolved") == [0, 0, _water, 15, 1] and _boss_hp() == 435, "attacco base della medusa: 15 d'Acqua")
	_check(is_equal_approx(_focus(), 20.0), "attacco base: gratis, il Focus non cambia")

	# Entrata con poca vita: almeno metà.
	_start(_setup(30, 100.0))
	_check(_tamer_hp() == 50, "entrata con 30 di vita: si parte da 50 (ha: %d)" % _tamer_hp())
	_start(_setup(80, 100.0))
	_check(_tamer_hp() == 80, "entrata con 80 di vita: resta 80")

	# Focus che non supera il massimo.
	_start(_setup(100, 100.0))
	_act(0)
	_act(0)
	_act(0)
	_step_until_player_turn(2)
	_check(is_equal_approx(_focus(), 100.0), "il Focus non supera il massimo")

	# Un mostro senza mosse.
	var lonely: DuelSetup = _setup(100, 100.0)
	lonely.fighters = [_fighter(squad.fighters[0], []), squad.fighters[1], squad.fighters[2]]
	_start(lonely)
	offer = _last("choices_offered")
	_check((offer[1] as PackedStringArray).size() == 1 and offer[4] == PackedInt32Array([15]), "mostro senza mosse: solo l'attacco base")
	_duel.on_action_chosen(1)
	_check(_count("action_resolved") == 0, "mostro senza mosse: la voce 1 non esiste")

	# Il boss cade al primo colpo: gli altri non agiscono.
	_start(squad, _boss_with_hp(40.0))
	_duel.on_action_chosen(1)
	_check(_boss_hp() == 0, "boss da 40: a zero dopo la mossa della medusa (mai sotto zero)")
	_check(_last("duel_ended") == [true], "boss a zero: vittoria")
	_step(5.0)
	_duel.on_action_chosen(0)
	_check(_count("choices_offered") == 1 and _count("action_resolved") == 1 and _count("turn_changed") == 1, "dopo la vittoria non succede più niente")


# Porta il duello all'inizio del turno del boss: tre attacchi base.
func _to_boss_turn(setup: DuelSetup, boss: BossData = null) -> void:
	_start(setup, boss)
	_act(0)
	_act(0)
	_duel.on_action_chosen(0)
	_step_until_count("boss_attack_started", 1)


func _hit(index: int) -> Array:
	var hits: Array[Array] = _all("hit_resolved")
	return hits[index] if index < hits.size() else []


func _check_boss_turn() -> void:
	var parried: int = DuelSystem.Defense.PARRIED
	var dodged: int = DuelSystem.Defense.DODGED
	var taken: int = DuelSystem.Defense.TAKEN

	_to_boss_turn(squad)
	_check(_last("turn_changed") == [DuelSystem.Side.BOSS, 1], "dopo tre azioni: turno del boss, giro 1")
	var attack: Array = _last("boss_attack_started")
	_check(attack[0] == _boss.attacks[0] and attack[1] == 0, "il boss parte da Zampata")
	# Prima che l'anello compaia una pressione non conta.
	_duel.on_parry_pressed()
	var started_at: float = _clock
	_step_until_count("hit_incoming", 1)
	var ring: Array = _last("hit_incoming")
	_check(ring[0] == 0 and absf(ring[1] - 0.9) < 0.02 and absf(_clock - started_at - 0.1) < 0.03, "l'anello compare a 0,1 s e mancano 0,9 s (ha: %s dopo %s s)" % [ring[1], _clock - started_at])
	_step_to_impact(0, 0.10)
	_check(_count("hit_resolved") == 0, "pressione prima dell'anello: ignorata")
	_duel.on_parry_pressed()
	_check(_hit(0) == [0, parried, 0], "parata a 0,10 s dal colpo: riesce, nessun danno (ha: %s)" % [_hit(0)])
	_check(_tamer_hp() == 100 and is_equal_approx(_focus(), 100.0), "parata con Focus pieno: il Focus resta al massimo")
	# Una seconda pressione sullo stesso colpo non fa niente (l'anello dopo non c'è).
	_duel.on_parry_pressed()
	_duel.on_dodge_pressed()
	_step(0.3)
	_check(_count("hit_resolved") == 1 and _tamer_hp() == 100, "pressioni in più sullo stesso colpo: ignorate")

	# Parata che ricarica il Focus.
	_to_boss_turn(_setup(100, 40.0))
	_step_to_impact(0, 0.10)
	_duel.on_parry_pressed()
	_check(is_equal_approx(_focus(), 48.0), "parata: Focus +8 (ha: %s)" % _focus())

	# Parata troppo presto: dentro la finestra della schivata, ma è una parata.
	_to_boss_turn(squad)
	_step_to_impact(0, 0.30)
	_duel.on_parry_pressed()
	_check(_count("hit_resolved") == 0, "parata a 0,30 s: nessun esito subito")
	_duel.on_dodge_pressed()
	_step_to_impact(0, -0.02)
	_check(_hit(0) == [0, taken, 14] and _tamer_hp() == 86, "parata a 0,30 s: colpo preso, 14 danni, e la schivata dopo non lo salva (ha: %s)" % [_hit(0)])

	# Schivata.
	_to_boss_turn(_setup(100, 40.0))
	_step_to_impact(0, 0.30)
	_duel.on_dodge_pressed()
	_check(_hit(0) == [0, dodged, 0] and _tamer_hp() == 100, "schivata a 0,30 s: riesce")
	_check(is_equal_approx(_focus(), 40.0), "schivata: il Focus non cambia")
	_to_boss_turn(squad)
	_step_to_impact(0, 0.50)
	_duel.on_dodge_pressed()
	_step_to_impact(0, -0.02)
	_check(_hit(0) == [0, taken, 14], "schivata a 0,50 s: troppo presto, colpo preso")

	# In ritardo di poco vale ancora; nessuna pressione: colpo preso dopo la tolleranza.
	_to_boss_turn(squad)
	_step_to_impact(0, -0.03)
	_check(_count("hit_resolved") == 0, "senza pressione: a 0,03 s dopo il colpo non c'è ancora l'esito")
	_duel.on_parry_pressed()
	_check(_hit(0) == [0, parried, 0], "parata in ritardo di 0,03 s: vale ancora")
	_to_boss_turn(squad)
	_step_to_impact(0, -0.07)
	_check(_hit(0) == [0, taken, 14] and _tamer_hp() == 86, "nessuna pressione: 14 danni dopo la tolleranza")
	_duel.on_parry_pressed()
	_check(_count("hit_resolved") == 1 and _tamer_hp() == 86, "pressione dopo il colpo preso: non cambia niente")

	# Turno intero: Zampata, poi Morsi a raffica parati tutti e tre.
	_check(_step_until_count("boss_attack_started", 2), "dopo Zampata parte il secondo attacco")
	attack = _last("boss_attack_started")
	_check(attack[0] == _boss.attacks[1] and attack[1] == 1, "il secondo attacco è Morsi a raffica")
	var focus_before: float = 40.0
	_to_boss_turn(_setup(100, focus_before))
	_step_to_impact(0, 0.05)
	_duel.on_parry_pressed()
	for ring_index: int in [1, 2, 3]:
		_step_to_impact(ring_index, 0.05)
		_duel.on_parry_pressed()
	_check(_count("hit_resolved") == 4 and _hit(1) == [0, parried, 0] and _hit(2) == [1, parried, 0] and _hit(3) == [2, parried, 0], "Morsi a raffica: tre parate")
	_check(is_equal_approx(_focus(), focus_before + 32.0), "quattro parate: Focus +32 (ha: %s)" % _focus())
	# Scelte durante il turno del boss: ignorate.
	_duel.on_action_chosen(0)
	_check(_count("action_resolved") == 3, "scelta durante il turno del boss: ignorata")
	_check(_step_until_player_turn(2), "finiti i due attacchi torna il giocatore, giro 2")
	_check(_count("boss_attack_started") == 2, "turno normale: due attacchi")
	_check(is_equal_approx(_focus(), focus_before + 42.0), "inizio del giro 2: Focus +10")
	# Difesa durante il turno del giocatore: ignorata.
	_duel.on_parry_pressed()
	_duel.on_dodge_pressed()
	_check(_count("hit_resolved") == 4 and is_equal_approx(_focus(), focus_before + 42.0), "difesa durante il proprio turno: ignorata")
	# Il turno dopo riparte dall'attacco seguente.
	_act(0)
	_act(0)
	_duel.on_action_chosen(0)
	_step_until_count("boss_attack_started", 3)
	_check(_last("boss_attack_started")[0] == _boss.attacks[2], "il turno dopo parte da Finta")

	# Pressione sbagliata: brucia solo il suo colpo, e si viene avvisati.
	_to_boss_turn(squad)
	_step_until_count("boss_attack_started", 2)
	var first_morso: int = _impacts.size()
	_step_to_impact(first_morso, 0.30)
	_duel.on_parry_pressed()
	_check(_all("hit_wasted") == [[0]], "parata troppo presto: il duello avvisa che il colpo è sprecato (ha: %s)" % [_all("hit_wasted")])
	_duel.on_dodge_pressed()
	_duel.on_parry_pressed()
	_check(_count("hit_wasted") == 1, "altre pressioni sul colpo sprecato: non toccano il colpo dopo")
	_step_to_impact(first_morso + 1, 0.05)
	_duel.on_parry_pressed()
	_step_to_impact(first_morso + 2, 0.05)
	_duel.on_parry_pressed()
	var morsi: Array[Array] = _all("hit_resolved").slice(-3)
	_check(morsi == [[0, taken, 5], [1, parried, 0], [2, parried, 0]], "un errore sul primo morso non rovina gli altri due (ha: %s)" % [morsi])

	# Pressione appena in ritardo, a colpo già preso: non conta per il colpo dopo.
	_to_boss_turn(squad)
	_step_until_count("boss_attack_started", 2)
	first_morso = _impacts.size()
	_step_to_impact(first_morso, -0.07)
	_duel.on_parry_pressed()
	_check(_count("hit_wasted") == 0, "pressione 0,07 s dopo un colpo preso: ignorata")
	_step_to_impact(first_morso + 1, 0.05)
	_duel.on_parry_pressed()
	_step_to_impact(first_morso + 2, 0.05)
	_duel.on_parry_pressed()
	morsi = _all("hit_resolved").slice(-3)
	_check(morsi == [[0, taken, 5], [1, parried, 0], [2, parried, 0]], "dopo una pressione in ritardo gli altri morsi si parano (ha: %s)" % [morsi])

	# Doppia pressione su una parata riuscita: non brucia il colpo dopo.
	_to_boss_turn(squad)
	_step_until_count("boss_attack_started", 2)
	first_morso = _impacts.size()
	_step_to_impact(first_morso, 0.05)
	_duel.on_parry_pressed()
	_duel.on_parry_pressed()
	_duel.on_dodge_pressed()
	_step_to_impact(first_morso + 1, 0.05)
	_duel.on_parry_pressed()
	morsi = _all("hit_resolved").slice(-2)
	_check(morsi == [[0, parried, 0], [1, parried, 0]] and _count("hit_wasted") == 0, "doppia pressione dopo una parata: il morso dopo si para lo stesso (ha: %s)" % [morsi])

	# Un fotogramma lunghissimo non fa arrivare un colpo senza averlo visto.
	_to_boss_turn(squad)
	_step_to_impact(0, 0.50)
	_duel.advance(0.7)
	_clock += _duel.config.max_frame_seconds
	_check(_count("hit_resolved") == 0, "fotogramma da 0,7 s: il colpo non arriva di colpo")
	_step_to_impact(0, 0.05)
	_duel.on_parry_pressed()
	_check(_hit(0) == [0, parried, 0], "dopo il fotogramma lungo la parata riesce ancora (ha: %s)" % [_hit(0)])

	# Poca vita: tre attacchi.
	_to_boss_turn(squad, _boss_with_hp(60.0))
	_step_until_player_turn(2)
	_check(_count("boss_attack_started") == 3, "boss a metà vita o meno: tre attacchi nel turno (ha: %d)" % _count("boss_attack_started"))

	# Il domatore cade a metà di una serie: i colpi che restano saltano.
	var config: DuelConfig = _duel.config
	var no_entry: DuelConfig = config.duplicate() as DuelConfig
	no_entry.entry_min_hp_fraction = 0.0
	_duel.config = no_entry
	_to_boss_turn(_setup(19, 100.0))
	_check(_tamer_hp() == 19, "prova: si entra con 19 di vita")
	_step_until_count("duel_ended", 1)
	_check(_last("duel_ended") == [false], "domatore a zero: sconfitta")
	_check(_count("hit_resolved") == 2 and _tamer_hp() == 0, "sconfitta al primo morso: la vita non va sotto zero")
	_step(5.0)
	_duel.on_parry_pressed()
	_check(_count("hit_resolved") == 2 and _count("turn_changed") == 2 and _count("duel_ended") == 1, "dopo la sconfitta non succede più niente")
	_duel.config = config


# Gioca una partita intera con un bot; restituisce {won, rounds}.
func _play(bot: String) -> Dictionary:
	_bot = bot
	_start(squad)
	_bot_reset()
	var waited: float = 0.0
	while _count("duel_ended") == 0 and waited < 900.0:
		_bot_tick(STEP)
		_tick()
		waited += STEP
	_bot = ""
	var ended: Array = _last("duel_ended")
	return {"won": not ended.is_empty() and ended[0], "rounds": _last("turn_changed")[1], "ended": not ended.is_empty()}


func _check_whole_games() -> void:
	var with_parry: Dictionary = _play("parry")
	var with_dodge: Dictionary = _play("dodge")
	var without: Dictionary = _play("none")
	print("Partite intere: parata %s, schivata %s, senza premere %s" % [with_parry, with_dodge, without])
	_check(with_parry["won"], "chi para sempre vince")
	_check(with_dodge["won"] and with_dodge["rounds"] <= 10, "chi schiva sempre vince in non più di 10 giri (giri: %d)" % with_dodge["rounds"])
	_check(with_dodge["rounds"] > with_parry["rounds"], "chi para vince in meno giri di chi schiva")
	_check(without["ended"] and not without["won"], "chi non preme mai perde")


# Un tasto premuto, come lo manderebbe la tastiera.
func _press(key: Key, echo: bool = false) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	event.echo = echo
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame
	var release: InputEventKey = InputEventKey.new()
	release.keycode = key
	release.physical_keycode = key
	release.pressed = false
	Input.parse_input_event(release)
	await get_tree().process_frame


# I tasti passano dall'interfaccia al duello (la scena intera, coi collegamenti).
func _check_keys() -> void:
	_start(squad)
	await _press(KEY_2, true)
	_check(_count("action_resolved") == 0, "tasti: la ripetizione di un tasto tenuto premuto non conta")
	await _press(KEY_2)
	_check(_last("action_resolved") == [0, 1, _water, 46, 1], "tasti: 2 sceglie la prima mossa (ha: %s)" % [_last("action_resolved")])
	_step(_duel.config.action_seconds + STEP)
	await _press(KEY_S)
	await _press(KEY_S)
	await _press(KEY_W)
	await _press(KEY_ENTER)
	_check(_last("action_resolved") == [1, 2, _fire, 36, 0], "tasti: il cursore parte dalla prima mossa; S, S, W e Invio scelgono la voce 2 (ha: %s)" % [_last("action_resolved")])
	_step(_duel.config.action_seconds + STEP)
	await _press(KEY_1)
	_check(_last("action_resolved") == [2, 0, _metal, 8, -1], "tasti: 1 sceglie l'attacco base")
	await _press(KEY_SPACE)
	_check(_count("hit_resolved") == 0, "tasti: Spazio durante l'azione della squadra non fa niente")
	_step_until_count("boss_attack_started", 1)
	_step_to_impact(0, 0.10)
	await _press(KEY_SPACE, true)
	_check(_count("hit_resolved") == 0, "tasti: Spazio tenuto premuto non para")
	await _press(KEY_SPACE)
	_check(_hit(0) == [0, DuelSystem.Defense.PARRIED, 0], "tasti: Spazio para (ha: %s)" % [_hit(0)])
	_step_until_count("boss_attack_started", 2)
	_step_to_impact(1, 0.25)
	await _press(KEY_SHIFT)
	_check(_hit(1) == [0, DuelSystem.Defense.DODGED, 0], "tasti: Shift schiva (ha: %s)" % [_hit(1)])
	_step_to_impact(2, 0.25)
	await _press(KEY_D)
	_check(_hit(2) == [1, DuelSystem.Defense.DODGED, 0], "tasti: anche D schiva (ha: %s)" % [_hit(2)])
	_check(_restarts == 0, "tasti: nessuno ha ancora chiesto di ricominciare")
	await _press(KEY_R)
	_check(_restarts == 1, "tasti: R chiede di ricominciare")
	_check(_exits == 0, "tasti: nessuno ha ancora chiesto di uscire")
	await _press(KEY_ESCAPE)
	_check(_exits == 1, "tasti: Esc chiede di tornare al gioco")


# --- Il bot (nei controlli e, con --bot, a velocità vera) ---

func _bot_reset() -> void:
	_bot_offers = 0
	_bot_rings = 0
	_bot_presses.clear()
	_bot_clock = 0.0
	_bot_choose_at = -1.0


# Sceglie "mossa se il Focus basta, altrimenti attacco base" e preme quando
# al colpo manca il tempo del suo stile.
func _bot_tick(delta: float) -> void:
	_bot_clock += delta
	var offers: Array[Array] = _all("choices_offered")
	if offers.size() > _bot_offers:
		_bot_offers = offers.size()
		_bot_choose_at = _bot_clock + (0.0 if _check_mode else BOT_THINK_SECONDS)
	if _bot_choose_at >= 0.0 and _bot_clock >= _bot_choose_at:
		_bot_choose_at = -1.0
		var affordable: PackedByteArray = offers[offers.size() - 1][6]
		_duel.on_action_chosen(1 if affordable.size() > 1 and affordable[1] == 1 else 0)
	var rings: Array[Array] = _all("hit_incoming")
	while _bot_rings < rings.size():
		var seconds: float = rings[_bot_rings][1]
		_bot_rings += 1
		if _bot == "parry":
			_bot_presses.append(_bot_clock + seconds - BOT_PARRY_AT)
		elif _bot == "dodge":
			_bot_presses.append(_bot_clock + seconds - BOT_DODGE_AT)
	while not _bot_presses.is_empty() and _bot_presses[0] <= _bot_clock:
		_bot_presses.remove_at(0)
		if _bot == "parry":
			_duel.on_parry_pressed()
		else:
			_duel.on_dodge_pressed()


func _finish() -> void:
	if _failures.is_empty():
		print("Duello col boss: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Duello col boss: %d cose non vanno su %d controlli:" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - ", failure)
	if _quit_at_end:
		get_tree().quit(0 if _failures.is_empty() else 1)
