extends Node3D
## Prova del duello col boss (docs/PIANO_BOSS.md, passo D1):
## scenes/tests/test_boss_duel.tscn.
## Senza opzioni si gioca: squadra fissa (data/duel/prova_squadra.tres) contro
## il boss di prova. Tasti: W/S + Invio oppure 1-5 per scegliere, Spazio para,
## Shift schiva, R ricomincia.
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

@export var squad: DuelSetup

var _duel: DuelSystem
var _check_mode: bool = false
var _quit_at_end: bool = false
var _bot: String = ""
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
## Tutti i segnali del duello, in ordine: {name, args}.
var _events: Array[Dictionary] = []
var _boss: BossData

var _water: TypeData = load("res://data/types/water.tres")
var _fire: TypeData = load("res://data/types/fire.tres")
var _metal: TypeData = load("res://data/types/metal.tres")


func _ready() -> void:
	_read_args()
	_duel = find_child("DuelSystem", true, false) as DuelSystem
	_boss = _duel.boss
	_listen()
	if _check_mode:
		_duel.set_process(false)
		_run_checks()
		_finish()
		return
	_duel.start(squad)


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


func _step(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_duel.advance(STEP)


# Avanza finché tocca al giocatore nel giro "round" (o scade l'attesa).
func _step_until_player_turn(round: int) -> bool:
	var waited: float = 0.0
	while _last("turn_changed") != [DuelSystem.Side.PLAYER, round] and waited < WAIT_LIMIT:
		_duel.advance(STEP)
		waited += STEP
	return _last("turn_changed") == [DuelSystem.Side.PLAYER, round]


func _start(setup: DuelSetup, boss: BossData = null) -> void:
	_events.clear()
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


func _finish() -> void:
	if _failures.is_empty():
		print("Duello col boss: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Duello col boss: %d cose non vanno su %d controlli:" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - ", failure)
	if _quit_at_end:
		get_tree().quit(0 if _failures.is_empty() else 1)
