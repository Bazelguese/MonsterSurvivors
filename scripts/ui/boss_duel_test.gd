extends Node3D
## Prova del duello col boss (docs/PIANO_BOSS.md, passo D1):
## scenes/tests/test_boss_duel.tscn.
## Senza opzioni si gioca: squadra fissa (data/duel/prova_classi.tres, 2, 3 o 4
## mostri secondo la classe) contro
## il boss di prova. Tasti: W/S + Invio oppure 1-5 per scegliere, Spazio para,
## D o Shift schiva, Tab cambia boss, F5 dà i frutti dell'attacco base, I dà tutti gli stati al boss, R ricomincia, Esc torna al titolo. Si apre anche dal gioco:
## dal titolo, in Modalità (tasto B).
## Opzioni (dopo "--"):
##   --check         niente partita: i controlli automatici. Nel pannello
##                   Output un "[ok]" o "[NO]" per controllo, poi la riga
##                   "Duello col boss: tutto come previsto (N controlli)."
##                   oppure l'elenco di cosa non va.
##   --quit-at-end   si chiude da sola alla fine (codice 1 se qualcosa non va)
##   --bot=parry|dodge|none   gioca da sola a velocità vera (per i video)

## Passo dell'orologio nei controlli, in secondi.
const PANEL: PackedScene = preload("res://scenes/fruit_panel.tscn")
const STEP: float = 0.01
## Attesa massima (secondi del duello) per un evento, nei controlli.
const WAIT_LIMIT: float = 60.0
## I bot: quanto manca al colpo quando premono.
const BOT_PARRY_AT: float = 0.05
const BOT_DODGE_AT: float = 0.20
## Quanti giri al massimo per il bot che schiva sempre e usa le mosse in fila,
## senza guardare quando servono (chi sceglie bene ne fa 6-8: lo misura
## scenes/tests/test_duel_balance.tscn).
const BLIND_BOT_ROUNDS: int = 14
## A velocità vera il bot aspetta un attimo prima di scegliere, così nei
## video si vede la lista.
const BOT_THINK_SECONDS: float = 1.1

## Dove sta il comando che cambia boss.
const NEXT_BOSS_AT: Vector2 = Vector2(46.0, 100.0)
const NEXT_SQUAD_AT: Vector2 = Vector2(46.0, 152.0)
const NEXT_PASSIVE_AT: Vector2 = Vector2(46.0, 204.0)
const STATES_AT: Vector2 = Vector2(46.0, 256.0)
const MARK_AT: Vector2 = Vector2(46.0, 308.0)
## In che ordine il tasto O dà i segni.
const MARKS: PackedStringArray = ["fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption"]
const PASSIVE_NAMES: PackedStringArray = ["prima", "seconda", "nascosta"]

@export var squad: DuelSetup
## La squadra con cui si gioca: mosse che si aprono fra loro, per le tre classi.
@export var class_squad: DuelSetup
## Le altre squadre fra cui si gira col tasto M: mosse comuni, mosse a due scheletri.
@export var other_squads: Array[DuelSetup] = []
@export var squad_titles: PackedStringArray = []
## I controlli usano "squad", che ha solo mosse da un colpo, così i loro numeri
## restano fermi, e questa, con tutte le famiglie di mosse.
@export var play_squad: DuelSetup
## I boss fra cui si gira con Tab, giocando.
@export var bosses: Array[BossData] = []
## La scena a cui si torna con Esc.
@export_file("*.tscn") var exit_scene: String = "res://scenes/title.tscn"

## Quale squadra (tasto M; 0 = quella di sempre): resta fra un duello e l'altro.
static var _which_squad: int = 0
## Quale delle tre passive hanno i mostri: resta anche ricominciando.
static var _which_mark: int = -1
var _mark_mini: ChoiceMini
var _keys_layer: CanvasLayer
var _panel: FruitPanel
static var _fruits_kept: Dictionary = {}
var _which_passive: int = 0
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
var _real_config: DuelConfig
## La vita piena del boss di prova.
var _full: int = 0
var _nature: TypeData = load("res://data/types/nature.tres")
var _vapore: ReactionData = load("res://data/reactions/vapore.tres")
var _ruggine: ReactionData = load("res://data/reactions/ruggine.tres")
var _incendio: ReactionData = load("res://data/reactions/incendio.tres")
var _nature_move: TechniqueData = load("res://data/moves/nature/thorn_volley.tres")
## L'orologio dei controlli e, per ogni anello comparso, quando colpisce.
var _clock: float = 0.0
var _impacts: PackedFloat32Array = PackedFloat32Array()
## Il bot: quante offerte e quanti anelli ha già visto, e quando deve premere.
var _bot_offers: int = 0
var _bot_rings: int = 0
var _bot_helps: int = 0
var _bot_help_at: float = -1.0
var _bot_presses: PackedFloat32Array = PackedFloat32Array()
var _bot_clock: float = 0.0
## Il bot usa una mossa diversa ogni volta (per provare tutte le famiglie).
var _bot_rotate: bool = false
## Quando il bot sceglierà la voce (meno di zero = niente da scegliere).
var _bot_choose_at: float = -1.0

var _water: TypeData = load("res://data/types/water.tres")
var _fire: TypeData = load("res://data/types/fire.tres")
var _metal: TypeData = load("res://data/types/metal.tres")


func _ready() -> void:
	_read_args()
	# I controlli provano la difesa di prima (parate e schivate); gli interventi li
	# provano test_duel_interventions e test_duel_help. Giocando ci sono sempre.
	(load("res://data/config/duel.tres") as DuelConfig).interventions = not _check_mode
	(load("res://data/config/duel.tres") as DuelConfig).orders = not _check_mode
	# Nei controlli niente entrata del boss: la guarda test_duel_moments.
	DuelStage.DEFAULT_CONFIG.set(&"entrance", not _check_mode)
	_duel = find_child("DuelSystem", true, false) as DuelSystem
	_hud = find_child("DuelHud", true, false) as DuelHud
	if not _check_mode and DuelGate.practice_boss != null:
		_duel.boss = DuelGate.practice_boss
	_boss = _duel.boss
	_full = roundi(_boss.max_hp)
	_listen()
	_hud.restart_requested.connect(_on_restart_requested)
	_hud.exit_requested.connect(_on_exit_requested)
	if _check_mode:
		_duel.set_process(false)
		_duel.waits_for_scene = false  # qui il tempo lo muove la prova, a passi
		await _run_checks()
		_finish()
		return
	_bot_reset()
	_show_next_boss()
	# Con la classe scelta nella schermata della squadra (null = quella di riserva), e
	# tanti mostri quanti ne porta in campo.
	var tamer: ClassData = LastPlayed.tamer_class if LastPlayed.tamer_class != null else _duel.config.default_class
	var chosen: DuelSetup = other_squads[_which_squad - 1] if _which_squad > 0 and _which_squad <= other_squads.size() else class_squad
	var played: DuelSetup = (chosen if chosen != null else squad).for_class(tamer).with_passives(_which_passive).grown(_duel.config.wide_stats)
	played.tamer_look = LastPlayed.look
	_serve_fruits(played)
	_duel.start(played)
	_tell_fruits()


func _process(delta: float) -> void:
	# I comandi di prova stanno dove va il foglietto della reazione: gli lasciano il posto.
	if _keys_layer != null:
		_keys_layer.visible = not _hud.shows_part("slip")
	if _check_mode or _bot == "":
		return
	_bot_tick(delta)
	if _quit_at_end and _count("duel_ended") > 0:
		_bot_quit_left -= delta
		if _bot_quit_left <= 0.0:
			get_tree().quit(0)


func _unhandled_input(event: InputEvent) -> void:
	if not _check_mode and event.is_action_pressed(&"hud_details"):
		get_viewport().set_input_as_handled()
		change_boss()
	elif not _check_mode and event.is_action_pressed(&"open_map_view") and not other_squads.is_empty():
		get_viewport().set_input_as_handled()
		change_squad()
	elif not _check_mode and event.is_action_pressed(&"open_trials"):
		get_viewport().set_input_as_handled()
		change_passives()
	elif not _check_mode and event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_I and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		give_states()
	elif not _check_mode and event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_O and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		give_mark()


## Il segno dell'elemento dopo sul boss, per provare le reazioni (tasto O).
func give_mark() -> void:
	_which_mark = (_which_mark + 1) % MARKS.size()
	_duel._set_mark(load("res://data/types/%s.tres" % MARKS[_which_mark]) as TypeData, 0)
	# Le carte del menu dicono subito cosa farebbero.
	if _duel._state == DuelSystem._State.CHOOSING:
		_duel._offer()
	elif _duel._state == DuelSystem._State.INTERVENING:
		_duel._offer_help()
	if _mark_mini != null:
		_mark_mini.setup("O", _mark_text())


func _mark_text() -> String:
	return "Un segno sul boss: %s" % (load("res://data/types/%s.tres" % MARKS[(_which_mark + 1) % MARKS.size()]) as TypeData).display_name


# I frutti dell'attacco base (F5): quelli mangiati restano anche ricominciando.
func _serve_fruits(played: DuelSetup) -> void:
	for fighter: DuelFighter in played.fighters + played.reserve:
		var kept: Array = _fruits_kept.get(fighter.monster, [[], []])
		fighter.fruits.assign(kept[0])
		fighter.ripe.assign(kept[1])
	_panel = PANEL.instantiate() as FruitPanel
	_panel.in_duel = true
	add_child(_panel)
	_panel.eat_wanted.connect(_eat)
	# Il duello avvisa a metà dei suoi conti: il pannello guarda appena ha finito.
	_duel.fighter_swapped.connect(func(_slot: int, _comer: DuelFighter, _stage: int) -> void: _tell_fruits.call_deferred())
	_duel.fighter_stage_changed.connect(func(_fighter: int, _stage: int) -> void: _tell_fruits.call_deferred())
	_panel.empty_wanted.connect(_empty)


func _eat(who: int, fruit: FruitData) -> void:
	var fighter: DuelFighter = _duel._setup.fighters[who]
	if fighter.fruits.has(fruit):
		fighter.ripe.append(fruit)
	else:
		fighter.fruits.append(fruit)
	_tell_fruits()


func _empty(who: int) -> void:
	_duel._setup.fighters[who].fruits.clear()
	_duel._setup.fighters[who].ripe.clear()
	_tell_fruits()


# Il pannello e la carta dell'attacco base dicono subito quello che c'è.
func _tell_fruits() -> void:
	var eaten: Array = []
	var monsters: Array[MonsterData] = []
	var stages: PackedInt32Array = PackedInt32Array()
	for i: int in _duel._setup.fighters.size():
		var fighter: DuelFighter = _duel._setup.fighters[i]
		monsters.append(fighter.monster)
		stages.append(_duel._stage_now[i] - 1)
		_fruits_kept[fighter.monster] = [fighter.fruits.duplicate(), fighter.ripe.duplicate()]
		eaten.append(fighter.fruits.map(func(fruit: FruitData) -> FruitRecipe.Eaten: return FruitRecipe.Eaten.new(fruit, fighter.ripe.has(fruit))))
	_panel.show_fighters(monsters, stages)
	_panel.on_fruits_changed(eaten)
	if _duel._state == DuelSystem._State.CHOOSING:
		_duel._offer()


## Tutti gli stati al boss, per provare gli incastri fra stati e mosse (tasto I).
func give_states() -> void:
	if _duel._states == null:
		return
	for state: int in range(TypeData.ElementState.BURN, TypeData.ElementState.size()):
		_duel._states.apply(state)
	_duel._emit_states()


## Il duello ricomincia con la passiva dopo di ogni mostro: prima, seconda, nascosta.
func change_passives() -> void:
	_which_passive = (_which_passive + 1) % PASSIVE_NAMES.size()
	get_tree().reload_current_scene()


## Il duello ricomincia con l'altra squadra di prova.
func change_squad() -> void:
	_which_squad = (_which_squad + 1) % (other_squads.size() + 1)
	get_tree().reload_current_scene()


## Il duello ricomincia contro il boss dopo; lo ricorda anche chi torna qui dal gioco.
func change_boss() -> void:
	_pass_on()
	DuelGate.practice_boss = _boss
	get_tree().reload_current_scene()


func _pass_on() -> void:
	_boss = _next_boss()


func _next_boss() -> BossData:
	return bosses[(bosses.find(_boss) + 1) % bosses.size()]


# Chi ha lo stesso corpo si riconosce dagli elementi.
func _next_text() -> String:
	var next: BossData = _next_boss()
	return "Cambia elementi: %s" % next.elements_text() if next.title() == _boss.title() else "Cambia boss: %s" % next.title()


# Sotto il giro, in alto a sinistra: il tasto e chi viene dopo.
func _show_next_boss() -> void:
	if bosses.size() < 2:
		return
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 61
	add_child(layer)
	var next: ChoiceMini = ChoiceMini.new()
	next.name = "NextBoss"
	next.setup("Tab", _next_text())
	next.position = NEXT_BOSS_AT
	next.pressed.connect(change_boss)
	layer.add_child(next)
	if not other_squads.is_empty():
		var other: ChoiceMini = ChoiceMini.new()
		other.name = "NextSquad"
		other.setup("M", "Squadra: %s" % (squad_titles[_which_squad] if _which_squad < squad_titles.size() else "di sempre"))
		other.position = NEXT_SQUAD_AT
		other.pressed.connect(change_squad)
		layer.add_child(other)
	var passive: ChoiceMini = ChoiceMini.new()
	passive.name = "NextPassive"
	passive.setup("P", "Passiva: %s (poi %s)" % [PASSIVE_NAMES[_which_passive], PASSIVE_NAMES[(_which_passive + 1) % PASSIVE_NAMES.size()]])
	passive.position = NEXT_PASSIVE_AT
	passive.pressed.connect(change_passives)
	layer.add_child(passive)
	var states: ChoiceMini = ChoiceMini.new()
	states.name = "GiveStates"
	states.setup("I", "Tutti gli stati al boss")
	states.position = STATES_AT
	states.pressed.connect(give_states)
	layer.add_child(states)
	_mark_mini = ChoiceMini.new()
	_mark_mini.name = "GiveMark"
	_mark_mini.setup("O", _mark_text())
	_mark_mini.position = MARK_AT
	_mark_mini.pressed.connect(give_mark)
	layer.add_child(_mark_mini)
	_keys_layer = layer


func _on_exit_requested() -> void:
	_exits += 1
	if not _check_mode and not exit_scene.is_empty():
		LoadingScreen.travel(self, exit_scene)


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
		_duel.connect(signal_name, _record_any.bind(signal_name))


# Riceve qualunque segnale: gli argomenti del segnale e, in fondo, il suo nome.
func _record_any(...args: Array) -> void:
	var signal_name: String = args.pop_back()
	_record_args(signal_name, args)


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
func _setup(hp: int, focus: float, charge: float = -1.0) -> DuelSetup:
	var setup: DuelSetup = DuelSetup.new()
	setup.fighters = squad.fighters.duplicate()
	setup.tamer_hp = hp
	setup.tamer_max_hp = squad.tamer_max_hp
	setup.focus = focus
	setup.all_out_charge = charge if charge >= 0.0 else squad.all_out_charge
	return setup


# Come _setup, con questi mostri (indici nella squadra di prova, anche ripetuti).
func _setup_with(order: PackedInt32Array, focus: float = 100.0, charge: float = -1.0) -> DuelSetup:
	var setup: DuelSetup = _setup(100, focus, charge)
	var fighters: Array[DuelFighter] = []
	for index: int in order:
		fighters.append(squad.fighters[index])
	setup.fighters = fighters
	return setup


# Solo nei controlli: una copia dei numeri del duello con le mosse gratis.
func _free_moves(on: bool) -> void:
	if on:
		_real_config = _duel.config
		var free: DuelConfig = _real_config.duplicate() as DuelConfig
		free.move_focus_cost = 0.0
		_duel.config = free
	else:
		_duel.config = _real_config


func _boss_copy(hp: float, stagger_hits: int) -> BossData:
	var boss: BossData = _boss.duplicate() as BossData
	boss.max_hp = hp
	boss.stagger_hits = stagger_hits
	return boss


func _stagger() -> Array:
	return _last("stagger_changed")


func _status() -> Array:
	return _last("boss_status_changed")


func _focus() -> float:
	return _last("focus_changed")[0]


func _boss_hp() -> int:
	return _last("boss_hp_changed")[0]


func _tamer_hp() -> int:
	return _last("tamer_hp_changed")[0]


# Sceglie e aspetta che l'azione finisca.
func _act(choice: int) -> void:
	_duel.on_action_chosen(choice)
	_auto_target()
	_step(_duel.config.action_seconds + STEP)


# Vita dei mostri (V10): una Difesa aspetta il bersaglio. Come prima del passo
# V10 si sceglie il domatore; se lì non serve, il primo mostro dove serve; se
# non serve da nessuna parte, indietro e attacco base.
func _auto_target() -> void:
	if _duel._state != DuelSystem._State.TARGETING:
		return
	var count: int = _duel._setup.fighters.size()
	for target: int in count + 1:
		_duel.on_support_target_chosen(target)
		if _duel._state != DuelSystem._State.TARGETING:
			return
	_duel.on_support_target_chosen(count + 1)
	_duel.on_action_chosen(0)


# --- I controlli ---

# Il tasto I: tutti gli stati al boss.
func _check_states_key() -> void:
	give_states()
	var missing: PackedInt32Array = PackedInt32Array()
	for state: int in range(TypeData.ElementState.BURN, TypeData.ElementState.size()):
		if not _duel._states.has(state):
			missing.append(state)
	_check(missing.is_empty(), "I: il boss ha tutti gli stati (ne mancano %d)" % missing.size())
	# Il tasto O: gli otto segni, uno alla volta.
	var marks: Array[TypeData] = []
	for k: int in MARKS.size():
		give_mark()
		marks.append(_duel._mark)
	_check(marks.size() == 8 and range(8).all(func(k: int) -> bool: return marks.find(marks[k]) == k), "O: ogni segno una volta")
	_duel._set_mark(null, 0)


# Il giro di Tab: ognuno una volta, chi ha il corpo compreso, e poi da capo.
func _check_next() -> void:
	var first: BossData = _boss
	_boss = bosses[0]
	var seen: Array[BossData] = []
	var said: PackedStringArray = PackedStringArray()
	for k: int in bosses.size():
		if not seen.has(_boss):
			seen.append(_boss)
		said.append(_next_text())
		_pass_on()
	_check(seen.size() == bosses.size() and _boss == bosses[0], "Tab: ogni boss una volta, poi da capo (%d)" % seen.size())
	var clear: bool = true
	for k: int in said.size():
		clear = clear and not said.slice(k + 1).has(said[k])
	_check(clear, "Tab: la scritta dice cosa cambia (%s)" % ", ".join(said))
	_boss = first


func _run_checks() -> void:
	# Vita dei mostri (V10): questi controlli misurano le regole dei passi D2 e
	# D3, senza gli stati degli elementi (li prova test_duel_monster_life).
	var no_states: DuelConfig = _duel.config.duplicate() as DuelConfig
	no_states.element_states = false
	no_states.move_versions = false
	no_states.reactions = null
	_duel.config = no_states
	_check_data()
	_check_next()
	_check_player_turn()
	_check_states_key()
	_check_boss_turn()
	_check_stagger()
	_check_marks_and_reactions()
	_check_counter()
	_check_all_out()
	_check_families()
	_check_whole_games()
	await _check_keys()
	await _check_downed_view()
	await _check_direction()
	await _check_polish()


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
	_check(_boss_hp() == _full and _tamer_hp() == 100 and is_equal_approx(_focus(), 100.0), "avvio: boss a vita piena, domatore 100, Focus 100")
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
	_check(_boss_hp() == _full - 46 and is_equal_approx(_focus(), 75.0), "mossa della medusa: 46 danni al boss, Focus a 75")
	# Durante l'attesa dell'azione non si può scegliere.
	_step(_duel.config.action_seconds * 0.5)
	_duel.on_action_chosen(1)
	_check(_count("action_resolved") == 1 and _boss_hp() == _full - 46, "scelta durante l'azione: ignorata")
	_step(_duel.config.action_seconds * 0.5 + STEP)

	offer = _last("choices_offered")
	_check(offer[0] == 1 and offer[4] == PackedInt32Array([12, 36, 36, 36]), "furetto: danni 12, 36, 36, 36 (ha: %s)" % [offer[4]])
	_check(offer[5] == PackedInt32Array([0, 0, 0, 0]), "furetto: né debolezza né resistenza")
	_duel.on_action_chosen(9)
	_check(_count("action_resolved") == 1, "voce che non esiste: ignorata")
	_act(2)
	_check(_last("action_resolved") == [1, 2, _fire, 36, 0] and _boss_hp() == _full - 46 - 36 - 20, "mossa del furetto: 36 di Fuoco più 20 della reazione, al boss (ha: %d)" % _boss_hp())

	offer = _last("choices_offered")
	_check(offer[0] == 2 and (offer[1] as PackedStringArray).size() == 3, "tartaruga: 3 voci (base + 2 mosse)")
	_check(offer[4] == PackedInt32Array([8, 25, 25]) and offer[5] == PackedInt32Array([-1, -1, -1]), "tartaruga: danni 8, 25, 25, il boss resiste (ha: %s)" % [offer[4]])
	_check(offer[6] == PackedByteArray([1, 1, 1]), "tartaruga: con Focus 25 esatto la mossa si può usare")
	_duel.on_action_chosen(1)
	_check(_last("action_resolved") == [2, 1, _metal, 25, -1] and _boss_hp() == _full - 46 - 36 - 20 - 25, "mossa della tartaruga: 25 di Metallo, al boss (ha: %d)" % _boss_hp())
	_check(is_equal_approx(_focus(), 25.0), "dopo tre mosse il Focus è a 25")

	# Giro 2: Focus +10.
	_check(_step_until_player_turn(2), "dopo il turno del boss torna il giocatore, giro 2")
	_check(is_equal_approx(_focus(), 35.0), "giro 2: il Focus sale di 10 (ha: %s)" % _focus())

	# Focus che non basta per una mossa.
	_start(_setup(100, 20.0))
	offer = _last("choices_offered")
	_check(offer[6] == PackedByteArray([1, 0, 0, 0]), "Focus 20: solo l'attacco base è disponibile")
	_duel.on_action_chosen(1)
	_check(_count("action_resolved") == 0 and _boss_hp() == _full and is_equal_approx(_focus(), 20.0), "mossa senza Focus: non cambia niente")
	_duel.on_action_chosen(0)
	_check(_last("action_resolved") == [0, 0, _water, 15, 1] and _boss_hp() == _full - 15, "attacco base della medusa: 15 d'Acqua")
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
	_start(squad, _boss_copy(40.0, 5))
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
	_check(attack[0] == _boss.attacks[0] and attack[1] == 0, "il boss parte dalla Manata")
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

	# Turno intero: Manata, poi Morsi a raffica parati tutti e tre.
	_check(_step_until_count("boss_attack_started", 2), "dopo la Manata parte il secondo attacco")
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
	_to_boss_turn(squad, _boss_copy(60.0, 5))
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


# --- Passo D2: Squilibrio, segni e reazioni, contrattacco, All-Out ---

func _check_stagger() -> void:
	var down: int = 1
	_start(squad)
	_check(_stagger() == [0, 5], "Squilibrio: all'avvio la barra è 0 su 5 (ha: %s)" % [_stagger()])
	_act(1)
	_check(_stagger() == [1, 5], "Squilibrio: una mossa sulla debolezza vale un colpo")
	_act(0)
	_duel.on_action_chosen(1)
	_check(_stagger() == [1, 5], "Squilibrio: attacco base e mossa resistita non contano")

	# Tre meduse con le mosse gratis: 3 colpi al primo giro, a terra al secondo.
	_free_moves(true)
	_start(_setup_with([0, 0, 0], 40.0))
	_act(1)
	_act(1)
	_act(1)
	_check(_stagger() == [3, 5] and _count("boss_downed") == 0, "Squilibrio: tre mosse sulla debolezza, 3 su 5")
	_step_until_player_turn(2)
	_act(1)
	_check(_stagger() == [4, 5], "Squilibrio: 4 su 5")
	var focus_before: float = _focus()
	_duel.on_action_chosen(1)
	_check(_last("boss_downed") == [true], "quinto colpo: il boss va a terra")
	_check(is_equal_approx(_focus(), focus_before + 25.0), "boss a terra: Focus +25 (ha: %s)" % (_focus() - focus_before))
	_step(_duel.config.action_seconds + STEP)
	var offer: Array = _last("choices_offered")
	_check(offer[0] == 2 and offer[4] == PackedInt32Array([23, 69, 69, 69]), "boss a terra: i danni salgono del 50%% (ha: %s)" % [offer[4]])
	var bar: Array = _stagger()
	_duel.on_action_chosen(1)
	_check(_last("action_resolved")[3] == 69 and _stagger() == bar, "boss a terra: 69 danni, e la barra non si muove")
	var attacks_before: int = _count("boss_attack_started")
	_check(_step_until_player_turn(3), "boss a terra: salta il turno e torna il giocatore")
	_check(_count("boss_attack_started") == attacks_before, "boss a terra: nessun attacco nel turno saltato")
	_check(_all("boss_downed") == [[true], [false]] and _stagger() == [0, 6], "si rialza all'inizio del giro dopo, con la barra da 6 (ha: %s)" % [_stagger()])
	offer = _last("choices_offered")
	_check(offer[4] == PackedInt32Array([15, 46, 46, 46]), "rialzato: i danni tornano normali")

	# Cade per l'azione del terzo mostro: salta un solo turno.
	_start(_setup_with([0, 0, 0]))
	_act(1)
	_act(1)
	_act(1)
	_step_until_player_turn(2)
	_act(0)
	_act(1)
	_duel.on_action_chosen(1)
	_check(_last("boss_downed") == [true], "il terzo mostro manda a terra il boss")
	attacks_before = _count("boss_attack_started")
	_step_until_player_turn(3)
	_check(_count("boss_attack_started") == attacks_before and _last("boss_downed") == [false], "caduto col terzo mostro: salta quel turno e si rialza")
	_act(0)
	_act(0)
	_act(0)
	_step_until_player_turn(4)
	_check(_count("boss_attack_started") > attacks_before and _count("boss_downed") == 2, "il turno dopo attacca di nuovo: è rimasto a terra un turno solo")
	_free_moves(false)


func _check_marks_and_reactions() -> void:
	var none: int = DuelReactionRule.Effect.NONE
	var vulnerable: int = DuelReactionRule.Effect.VULNERABLE
	var burn: int = DuelReactionRule.Effect.BURN
	var dazed: int = DuelReactionRule.Effect.DAZED
	_check(none == 0, "dati: il primo effetto delle reazioni è 'nessuno'")

	# Il segno.
	_start(squad)
	_check(_last("mark_changed") == [null] and _status() == [false, 0, false], "avvio: nessun segno, nessuno stato")
	_act(0)
	_check(_last("mark_changed") == [_water], "l'attacco base lascia il segno d'Acqua")
	_act(0)
	_check(_last("mark_changed") == [_fire] and _count("reaction_triggered") == 0, "attacco base su un segno diverso: lo sostituisce, niente reazione")

	# Vapore (Acqua poi Fuoco): 20 danni, segno consumato, boss frastornato.
	_start(squad)
	_act(1)
	var offer: Array = _last("choices_offered")
	_check(offer[7] == PackedStringArray(["", "Vapore", "Vapore", "Vapore"]), "anteprima: le mosse di Fuoco farebbero Vapore (ha: %s)" % [offer[7]])
	_act(1)
	_check(_last("reaction_triggered") == [_vapore, 20, dazed], "Acqua poi Fuoco: Vapore, 20 danni, frastornato (ha: %s)" % [_last("reaction_triggered")])
	_check(_boss_hp() == _full - 46 - 36 - 20 and _last("mark_changed") == [null], "Vapore: 102 danni in tutto e segno consumato")
	_check(_status() == [false, 0, true], "Vapore: il boss è frastornato")
	offer = _last("choices_offered")
	_check(offer[7] == PackedStringArray(["", "", ""]), "senza segno: nessuna reazione in anteprima")
	_duel.on_action_chosen(0)
	_step_until_count("hit_incoming", 1)
	_check(absf(_last("hit_incoming")[1] - 1.0) < 0.03, "frastornato: l'anello della Manata compare subito, a 1 s dal colpo (ha: %s)" % _last("hit_incoming")[1])
	_step_to_impact(0, 0.17)
	_duel.on_parry_pressed()
	_check(_hit(0) == [0, DuelSystem.Defense.PARRIED, 0], "frastornato: una parata a 0,17 s riesce (finestra più larga)")
	_step_until_player_turn(2)
	_check(_status() == [false, 0, false], "dopo il suo turno il boss non è più frastornato")

	# Ruggine (Acqua poi Metallo): vulnerabile fino alla fine del giro dopo.
	_start(_setup_with([0, 2, 1]))
	_act(1)
	_act(1)
	_check(_last("reaction_triggered") == [_ruggine, 20, vulnerable] and _status() == [true, 0, false], "Acqua poi Metallo: Ruggine, 20 danni, vulnerabile")
	offer = _last("choices_offered")
	_check(offer[4] == PackedInt32Array([16, 47, 47, 47]), "vulnerabile: i danni del furetto salgono del 30%% (ha: %s)" % [offer[4]])
	_act(0)
	_step_until_player_turn(2)
	_check(_status()[0] == true and _last("choices_offered")[4][0] == 20, "vulnerabile: vale ancora nel giro dopo (ha: %s)" % [_last("choices_offered")[4]])
	_act(0)
	_act(0)
	_act(0)
	_step_until_player_turn(3)
	_check(_status()[0] == false and _last("choices_offered")[4][0] == 15, "vulnerabile: finisce alla fine del giro dopo")

	# Incendio (Fuoco poi Natura): brucia all'inizio di due turni del boss.
	var burners: DuelSetup = _setup(100, 100.0)
	burners.fighters = [squad.fighters[1], _fighter(squad.fighters[0], [_nature_move]), squad.fighters[2]]
	_start(burners)
	_act(1)
	_act(1)
	_check(_last("reaction_triggered") == [_incendio, 20, burn] and _status() == [false, 2, false], "Fuoco poi Natura: Incendio, brucia per 2 turni (ha: %s)" % [_last("reaction_triggered")])
	var hp_before: int = _boss_hp()
	_act(0)
	hp_before -= 8
	_step_until_count("boss_attack_started", 1)
	_check(_last("burn_ticked") == [8] and _boss_hp() == hp_before - 8 and _status() == [false, 1, false], "bruciatura: 8 danni all'inizio del turno del boss")
	_step_until_player_turn(2)
	_act(0)
	_act(0)
	_act(0)
	_step_until_count("boss_attack_started", 3)
	_check(_count("burn_ticked") == 2 and _status() == [false, 0, false], "bruciatura: secondo e ultimo scatto")
	_step_until_player_turn(3)
	_act(0)
	_act(0)
	_act(0)
	_step_until_count("boss_attack_started", 5)
	_check(_count("burn_ticked") == 2, "bruciatura: al terzo turno non brucia più")

	# Stesso elemento del segno: niente reazione, il segno resta.
	_start(_setup_with([0, 0, 0]))
	_act(1)
	_check(_last("choices_offered")[7] == PackedStringArray(["", "", "", ""]), "stesso elemento del segno: nessuna reazione in anteprima")
	_act(1)
	_check(_count("reaction_triggered") == 0 and _last("mark_changed") == [_water], "mossa d'Acqua sul segno d'Acqua: niente reazione")
	# Il segno rinnovato al giro 2 c'è ancora all'inizio del giro 3.
	_start(_setup(100, 100.0, 100.0))
	_act(0)
	_act(0)
	_act(0)
	_step_until_player_turn(2)
	var marks: int = _count("mark_changed")
	_act(0)
	_check(_count("mark_changed") == marks + 1 and _last("mark_changed") == [_water], "un colpo rinnova il segno")
	_duel.on_all_out_chosen()
	_step_until_player_turn(3)
	_check(_last("mark_changed") == [_water], "segno rinnovato al giro 2: all'inizio del giro 3 c'è ancora")
	_act(0)
	_act(0)
	_act(0)
	_check(_last("mark_changed") == [_metal], "prova: l'ultimo colpo del giro 3 lascia il segno di Metallo")

	# La bruciatura che chiude il duello, all'inizio del turno del boss.
	var burners_kill: DuelSetup = _setup(100, 100.0)
	burners_kill.fighters = [squad.fighters[1], _fighter(squad.fighters[0], [_nature_move]), squad.fighters[2]]
	_start(burners_kill, _boss_copy(36.0 + 31.0 + 20.0 + 8.0 + 5.0, 5))
	_act(1)
	_act(1)
	_duel.on_action_chosen(0)
	_check(_boss_hp() == 5 and _count("duel_ended") == 0, "prova: al boss restano 5 di vita e brucia (ha: %d)" % _boss_hp())
	_step(_duel.config.action_seconds + 3.0)
	_check(_last("burn_ticked") == [8] and _boss_hp() == 0 and _last("duel_ended") == [true], "la bruciatura porta il boss a zero: vittoria")
	_check(_count("boss_attack_started") == 0 and _count("duel_ended") == 1, "morto di bruciatura: nessun attacco dopo")

	# La reazione che chiude il duello.
	_start(squad, _boss_copy(100.0, 5))
	_act(1)
	_duel.on_action_chosen(1)
	_check(_boss_hp() == 0 and _last("duel_ended") == [true] and _count("duel_ended") == 1, "la reazione porta il boss a zero: vittoria, una volta sola")
	_step(3.0)
	_check(_count("choices_offered") == 2 and _count("turn_changed") == 1, "dopo la vittoria per reazione non succede più niente")


func _check_counter() -> void:
	var parried: int = DuelSystem.Defense.PARRIED
	_to_boss_turn(_setup(100, 40.0))
	_step_to_impact(0, 0.05)
	_duel.on_parry_pressed()
	_check(_last("counter_resolved") == [0, _water, 31, 1], "Manata parata: contrattacca la medusa, 31 d'Acqua (ha: %s)" % [_last("counter_resolved")])
	_check(_boss_hp() == _full - 35 - 31 and _last("mark_changed") == [_water] and _stagger() == [1, 5], "contrattacco: 31 danni, segno d'Acqua, Squilibrio 1 su 5")
	_check(_count("reaction_triggered") == 0, "contrattacco: non fa reazioni")
	# Morsi: due parate e un colpo preso, niente contrattacco.
	_step_to_impact(1, 0.05)
	_duel.on_parry_pressed()
	_step_to_impact(2, 0.05)
	_duel.on_parry_pressed()
	_step_until_player_turn(2)
	_check(_count("counter_resolved") == 1, "un colpo preso su tre: niente contrattacco")
	_to_boss_turn(squad)
	_step_to_impact(0, 0.20)
	_duel.on_dodge_pressed()
	_step(0.3)
	_check(_count("counter_resolved") == 0, "schivata: niente contrattacco")

	# Il contrattacco manda a terra il boss a metà del suo turno.
	_start(squad, _boss_copy(_boss.max_hp, 2))
	_act(1)
	_act(0)
	_duel.on_action_chosen(0)
	_step_until_count("boss_attack_started", 1)
	_step_to_impact(0, 0.05)
	_duel.on_parry_pressed()
	_check(_last("boss_downed") == [true] and _hit(0)[1] == parried, "contrattacco con la barra quasi piena: il boss va a terra nel suo turno")
	_check(_step_until_player_turn(2), "a terra nel suo turno: tocca subito al giocatore")
	_check(_count("boss_attack_started") == 1 and _count("hit_incoming") == 1, "a terra nel suo turno: il secondo attacco non parte, nessun altro anello")
	_check(_count("boss_downed") == 1 and _last("choices_offered")[4][0] == 23, "resta a terra per tutto il turno del giocatore (danni +50%)")
	_act(0)
	_act(0)
	_duel.on_action_chosen(0)
	_step_until_count("boss_attack_started", 2)
	_check(_all("boss_downed") == [[true], [false]] and _stagger() == [0, 3], "si rialza quando tocca a lui, con la barra da 3")
	_check(_last("boss_attack_started")[0] == _boss.attacks[1], "rialzato, attacca: riparte da Morsi a raffica")

	# Il contrattacco che chiude il duello.
	_to_boss_turn(squad, _boss_copy(60.0, 5))
	_step_to_impact(0, 0.05)
	_duel.on_parry_pressed()
	_check(_boss_hp() == 0 and _last("duel_ended") == [true], "il contrattacco porta il boss a zero: vittoria")
	_step(4.0)
	_check(_count("boss_attack_started") == 1 and _count("turn_changed") == 2, "dopo la vittoria per contrattacco non succede più niente")


func _check_all_out() -> void:
	_start(squad)
	_check(_last("all_out_changed") == [60.0, 100.0], "All-Out: si arriva con la carica della squadra (60 su 100)")
	_duel.on_all_out_chosen()
	_check(_count("all_out_resolved") == 0 and _count("choices_offered") == 1, "All-Out non carico: ignorato")
	_act(1)
	_check(_last("all_out_changed") == [70.0, 100.0], "All-Out: ogni mossa +10")
	_act(0)
	_check(_last("all_out_changed") == [70.0, 100.0], "All-Out: l'attacco base non carica")

	_start(_setup(100, 100.0, 95.0))
	_act(1)
	_check(_last("all_out_changed") == [100.0, 100.0], "All-Out: la carica non supera il massimo")
	_duel.on_all_out_chosen()
	_check(_last("all_out_resolved") == [117], "All-Out: 117 danni (ha: %s)" % [_last("all_out_resolved")])
	_check(_boss_hp() == _full - 46 - 117 and _last("all_out_changed") == [0.0, 100.0], "All-Out: 117 danni al boss, carica a zero")
	_check(_last("mark_changed") == [_water] and _stagger() == [1, 5], "All-Out: non lascia segni e non riempie lo Squilibrio")
	var offers: int = _count("choices_offered")
	_step_until_count("boss_attack_started", 1)
	_check(_count("choices_offered") == offers and _last("turn_changed") == [DuelSystem.Side.BOSS, 1], "All-Out: gli altri mostri non agiscono, tocca al boss")
	_duel.on_all_out_chosen()
	_check(_count("all_out_resolved") == 1, "All-Out nel turno del boss: ignorato")

	# Carico, ma non è il momento: durante un'azione e nel turno del boss.
	_start(_setup(100, 100.0, 100.0))
	_duel.on_action_chosen(0)
	_duel.on_all_out_chosen()
	_check(_count("all_out_resolved") == 0, "All-Out carico durante l'azione di un mostro: ignorato")
	_step(_duel.config.action_seconds + STEP)
	_act(0)
	_duel.on_action_chosen(0)
	_step_until_count("hit_incoming", 1)
	_duel.on_all_out_chosen()
	_check(_count("all_out_resolved") == 0 and _last("all_out_changed") == [100.0, 100.0], "All-Out carico nel turno del boss: ignorato, la carica resta")

	# Sul boss a terra vale il doppio.
	_start(_setup(100, 100.0, 100.0), _boss_copy(_boss.max_hp, 1))
	_act(1)
	_check(_last("boss_downed") == [true], "prova: il boss è a terra")
	_duel.on_all_out_chosen()
	_check(_last("all_out_resolved") == [234], "All-Out sul boss a terra: 234 danni (ha: %s)" % [_last("all_out_resolved")])

	# Il segno scade alla fine del turno del giro dopo, se nessuno lo rinnova.
	_start(_setup(100, 100.0, 100.0))
	_act(0)
	_act(0)
	_act(0)
	_step_until_player_turn(2)
	_check(_last("mark_changed") == [_metal], "giro 2: il segno di Metallo del giro prima c'è ancora")
	_duel.on_all_out_chosen()
	_step_until_count("turn_changed", 4)
	_check(_last("mark_changed") == [null], "fine del turno del giro dopo: il segno scade")


# --- Passo D3: le famiglie delle mosse ---

func _move(path: String) -> TechniqueData:
	return load("res://data/moves/%s.tres" % path) as TechniqueData


func _check_families() -> void:
	var family: Dictionary = DuelConfig.Family
	var config: DuelConfig = _duel.config
	var water_jet: TechniqueData = _move("water/water_jet")
	var downpour: TechniqueData = _move("water/downpour")
	var maelstrom: TechniqueData = _move("signatures/maelstrom")
	var bubble: TechniqueData = _move("water/bubble_guard")
	var hot_spring: TechniqueData = _move("water/hot_spring")
	var fleche: TechniqueData = _move("signatures/fleche")
	var second_wind: TechniqueData = _move("air/second_wind")
	var bear_trap: TechniqueData = _move("signatures/bear_trap")

	# La tabella.
	_check(config.family_of(water_jet) == family.STRIKE, "famiglie: Water Jet (linea lunga) è un Colpo")
	_check(config.family_of(downpour) == family.FLURRY and config.family_of(_move("signatures/stormcatcher")) == family.FLURRY, "famiglie: Downpour (pioggia) e Stormcatcher (fulmini) sono Raffiche")
	_check(config.family_of(fleche) == family.LINGER and config.family_of(bear_trap) == family.LINGER and config.family_of(_move("nature/bramble_patch")) == family.LINGER, "famiglie: Flèche, Bear Trap e Bramble Patch restano")
	_check(config.family_of(maelstrom) == family.CONTROL and config.family_of(_move("signatures/transfix")) == family.CONTROL, "famiglie: Maelstrom e Transfix sono di Controllo")
	_check(config.family_of(bubble) == family.DEFENSE and config.family_of(hot_spring) == family.DEFENSE, "famiglie: Bubble Guard e Hot Spring sono di Difesa")
	_check(config.family_of(second_wind) == family.BOOST and config.family_of(_move("signatures/wing_frenzy")) == family.BOOST, "famiglie: Second Wind e Wing Frenzy sono Potenziamenti")
	var odd: TechniqueData = TechniqueData.new()
	odd.gesture = 99 as TechniqueData.Gesture
	odd.effect = 99 as TechniqueData.Effect
	_check(config.family_of(odd) == family.STRIKE, "famiglie: gesto fuori tabella vale Colpo")
	var odd_signature: TechniqueData = TechniqueData.new()
	odd_signature.effect = 99 as TechniqueData.Effect
	_check(odd_signature.gesture == TechniqueData.Gesture.NONE and config.family_of(odd_signature) == family.STRIKE, "famiglie: senza gesto e con un effetto fuori tabella vale Colpo")
	var corrected: DuelConfig = config.duplicate() as DuelConfig
	var override: DuelMoveOverride = DuelMoveOverride.new()
	override.move = water_jet
	override.family = family.BOOST
	corrected.move_overrides = [override]
	_check(corrected.family_of(water_jet) == family.BOOST and corrected.family_of(downpour) == family.FLURRY, "famiglie: una mossa si può correggere a mano")
	# In partita le mosse sono copie del file: la correzione vale anche per loro.
	var run_copy: TechniqueData = water_jet.duplicate() as TechniqueData
	run_copy.origin = water_jet
	_check(run_copy.source_file() == water_jet and corrected.family_of(run_copy) == family.BOOST, "famiglie: la correzione a mano vale anche per la copia della mossa usata in partita")

	# Le offerte: danni e note.
	var team: DuelSetup = _setup(60, 100.0)
	team.fighters = [_fighter(squad.fighters[0], [downpour, maelstrom, bubble, hot_spring]), _fighter(squad.fighters[1], [fleche, second_wind]), _fighter(squad.fighters[2], [bear_trap])]
	_start(team)
	var offer: Array = _last("choices_offered")
	_check(offer[4] == PackedInt32Array([15, 45, 15, 0, 0]), "medusa: Raffica 45 (3 colpi da 15), Controllo 15, Difesa 0 (ha: %s)" % [offer[4]])
	_check(offer[5] == PackedInt32Array([1, 1, 1, 0, 0]), "medusa: le mosse di Difesa non hanno debolezza né resistenza")
	_check(offer[8] == PackedStringArray(["", "3 colpi", "frastorna il boss", "scudo su chi scegli: annulla un colpo", "cura (scegli chi; rialza un KO)"]), "medusa: le note delle famiglie (ha: %s)" % [offer[8]])

	# Raffica: un segno, un colpo di Squilibrio.
	_duel.on_action_chosen(1)
	_check(_last("action_resolved") == [0, 1, _water, 45, 1] and _last("flurry_resolved") == [3, 15], "Raffica: 45 danni in 3 colpi da 15 (ha: %s)" % [_last("flurry_resolved")])
	_check(_stagger() == [1, 5] and _last("mark_changed") == [_water], "Raffica: conta una volta sola per lo Squilibrio, lascia il segno")
	_step(config.action_seconds + STEP)

	# Resta: colpo al lancio, poi a ogni turno del boss.
	offer = _last("choices_offered")
	_check(offer[4] == PackedInt32Array([12, 18, 0]) and offer[8] == PackedStringArray(["", "poi 12 per 2 turni", "squadra +30% per 2 giri"]), "furetto: Resta 18 poi 12 per 2 turni, Potenziamento (ha: %s %s)" % [offer[4], offer[8]])
	_duel.on_action_chosen(1)
	_check(_last("action_resolved") == [1, 1, _fire, 18, 0] and _last("linger_changed") == [1], "Resta: 18 danni al lancio e una mossa che resta")
	_check(_count("reaction_triggered") == 1, "Resta: è un colpo, sul segno d'Acqua fa la reazione")
	var hp_before: int = _boss_hp()
	_step(config.action_seconds + STEP)
	_duel.on_action_chosen(0)
	_step_until_count("boss_attack_started", 1)
	_check(_last("linger_ticked") == [12, _fire, null] and _boss_hp() == hp_before - 8 - 12, "Resta: 12 danni all'inizio del turno del boss (ha: %s)" % [_last("linger_ticked")])
	_step_until_player_turn(2)
	_act(0)
	_act(0)
	_duel.on_action_chosen(0)
	_step_until_count("boss_attack_started", 3)
	_check(_count("linger_ticked") == 2 and _last("linger_changed") == [0], "Resta: secondo e ultimo scatto, poi finisce")

	# Controllo: poco danno e boss frastornato.
	_start(team)
	_duel.on_action_chosen(2)
	_check(_last("action_resolved") == [0, 2, _water, 15, 1] and _status() == [false, 0, true], "Controllo: 15 danni e boss frastornato")

	# Difesa, scudo: nessun colpo, il segno resta, il prossimo colpo preso non fa danno.
	var marks: int = 0
	_start(team)
	_duel.on_action_chosen(3)
	_check(_duel._state == DuelSystem._State.TARGETING and _count("support_resolved") == 0 and is_equal_approx(_focus(), 100.0), "Difesa: aspetta il bersaglio, e intanto non costa niente (vita dei mostri, V10)")
	_auto_target()
	_check(_count("action_resolved") == 0 and _last("support_resolved") == [0, 3, family.DEFENSE] and _last("shield_changed") == [true], "Difesa: nessun colpo sul boss, scudo al domatore")
	_check(is_equal_approx(_focus(), 75.0) and _last("all_out_changed")[0] == 70.0, "Difesa: costa Focus e carica l'All-Out come le altre mosse")
	_check(_stagger() == [0, 5] and _last("mark_changed") == [null] and _boss_hp() == _full, "Difesa: niente segno, niente Squilibrio, niente danno")
	_step(config.action_seconds + STEP)
	_act(0)
	_duel.on_action_chosen(0)
	_step_until_count("hit_resolved", 1)
	_check(_hit(0) == [0, DuelSystem.Defense.BLOCKED, 0] and _tamer_hp() == 60 and _last("shield_changed") == [false], "scudo: il colpo non fa danno e lo scudo si consuma (ha: %s)" % [_hit(0)])
	_step_until_count("hit_resolved", 2)
	_check(_hit(1)[1] == DuelSystem.Defense.TAKEN and _tamer_hp() == 55, "scudo consumato: il colpo dopo fa danno")
	# Lo scudo resta se il colpo viene parato; due scudi non si sommano.
	_free_moves(true)
	_start(team)
	_act(3)
	_act(0)
	_duel.on_action_chosen(0)
	_step_until_count("boss_attack_started", 1)
	_step_to_impact(0, 0.05)
	_duel.on_parry_pressed()
	_check(_hit(0)[1] == DuelSystem.Defense.PARRIED and _last("shield_changed") == [true], "colpo parato: lo scudo resta")
	var doubled: DuelSetup = _setup(60, 100.0)
	doubled.fighters = [team.fighters[0], team.fighters[0], team.fighters[2]]
	_start(doubled)
	_act(0)
	var marks_before: int = _count("mark_changed")
	_act(3)
	_check(_count("mark_changed") == marks_before and _last("mark_changed") == [_water] and _count("reaction_triggered") == 0, "Difesa con un segno sul boss: il segno resta, nessuna reazione")
	_start(doubled)
	_act(3)
	offer = _last("choices_offered")
	# Vita dei mostri (V10): un secondo scudo serve ancora sui mostri, non sul domatore.
	_check(offer[6][3] == 1, "scudo già attivo sul domatore: un secondo scudo si può dare a un mostro (ha: %s)" % [offer[8]])
	var focus_now: float = _focus()
	_duel.on_action_chosen(3)
	_duel.on_support_target_chosen(0)
	_check(_count("support_resolved") == 1 and is_equal_approx(_focus(), focus_now), "secondo scudo sul domatore: rifiutato, il Focus non si spende")
	_duel.on_support_target_chosen(_duel._setup.fighters.size() + 1)
	_act(0)
	_duel.on_action_chosen(0)
	var hits_before: int = _count("hit_resolved")
	_step_until_count("hit_resolved", hits_before + 2)
	var after: Array[Array] = _all("hit_resolved").slice(hits_before)
	_check(after[0][1] == DuelSystem.Defense.BLOCKED and after[1][1] == DuelSystem.Defense.TAKEN, "due scudi di fila: annullano un colpo solo")
	_free_moves(false)

	# Difesa, cura.
	_start(team)
	_duel.on_action_chosen(4)
	_auto_target()
	_check(_last("tamer_healed") == [20] and _tamer_hp() == 80 and _last("support_resolved") == [0, 4, family.DEFENSE], "cura: 20 di vita (da 60 a 80)")
	var full_team: DuelSetup = _setup(95, 100.0)
	full_team.fighters = team.fighters
	_start(full_team)
	_duel.on_action_chosen(4)
	_auto_target()
	_check(_tamer_hp() == 100 and _last("tamer_healed") == [5], "cura a vita quasi piena: non supera il massimo")

	var healthy: DuelSetup = _setup(100, 100.0)
	healthy.fighters = team.fighters
	_start(healthy)
	offer = _last("choices_offered")
	_check(offer[6][4] == 0 and offer[8][4] == "nessuno da curare", "cura con domatore e mostri a vita piena: non si può usare")
	_duel.on_action_chosen(4)
	_check(_count("support_resolved") == 0 and _count("tamer_healed") == 0 and is_equal_approx(_focus(), 100.0), "cura a vita piena: rifiutata, il Focus non si spende")

	# I potenziamenti sul danno presi in partita valgono in proporzione.
	var upgraded: DuelFighter = _fighter(squad.fighters[0], squad.fighters[0].moves)
	upgraded.move_damage_factors = PackedFloat32Array([1.2, 1.0, 1.0])
	var upgraded_team: DuelSetup = _setup(100, 100.0)
	upgraded_team.fighters = [upgraded, squad.fighters[1], squad.fighters[2]]
	_start(upgraded_team)
	_check(_last("choices_offered")[4] == PackedInt32Array([15, 55, 46, 46]), "mossa col danno potenziato del 20%%: 55 invece di 46 (ha: %s)" % [_last("choices_offered")[4]])
	_duel.on_action_chosen(1)
	_check(_last("action_resolved")[3] == 55, "mossa col danno potenziato: 55 danni davvero")

	# Il potenziamento vale anche per l'All-Out.
	var boosted: DuelSetup = _setup(100, 100.0, 100.0)
	boosted.fighters = team.fighters
	_start(boosted)
	_act(0)
	_act(2)
	_check(_last("boost_changed") == [true], "prova: squadra potenziata con l'All-Out carico")
	_duel.on_all_out_chosen()
	_check(_last("all_out_resolved") == [152], "All-Out con la squadra potenziata: 152 danni, il 30%% in più (ha: %s)" % [_last("all_out_resolved")])

	# Potenziamento: la squadra fa più danno fino alla fine del giro dopo.
	_start(team)
	_act(0)
	marks = _count("mark_changed")
	_duel.on_action_chosen(2)
	_check(_last("support_resolved") == [1, 2, family.BOOST] and _last("boost_changed") == [true], "Potenziamento: la squadra è potenziata")
	_check(_count("mark_changed") == marks and _count("reaction_triggered") == 0, "Potenziamento con un segno sul boss: il segno resta, nessuna reazione")
	_step(config.action_seconds + STEP)
	offer = _last("choices_offered")
	_check(offer[4] == PackedInt32Array([11, 16]), "potenziata: i danni della tartaruga salgono del 30%% (ha: %s)" % [offer[4]])
	_act(0)
	_step_until_player_turn(2)
	_check(_last("choices_offered")[4][0] == 20, "potenziata: vale ancora nel giro dopo (ha: %s)" % [_last("choices_offered")[4]])
	_act(0)
	_act(0)
	_act(0)
	_step_until_player_turn(3)
	_check(_last("boost_changed") == [false] and _last("choices_offered")[4][0] == 15, "potenziamento: finisce alla fine del giro dopo")

	# Una mossa che resta, e il boss muore prima dello scatto: niente dopo.
	_start(team, _boss_copy(18.0 + 8.0 - 1.0, 5))
	_act(3)
	_act(1)
	_check(_last("linger_changed") == [1] and _count("duel_ended") == 0, "prova: una mossa che resta, boss ancora vivo")
	_duel.on_action_chosen(0)
	_check(_last("duel_ended") == [true], "prova: il boss muore col terzo colpo")
	_step(4.0)
	_check(_count("linger_ticked") == 0 and _count("turn_changed") == 1, "boss morto con una mossa che resta: nessuno scatto dopo")


# Gioca una partita intera con un bot; restituisce {won, rounds}.
func _play(bot: String, team: DuelSetup = null, rotate: bool = false) -> Dictionary:
	_bot = bot
	_bot_rotate = rotate
	_start(team if team != null else squad)
	_bot_reset()
	var waited: float = 0.0
	while _count("duel_ended") == 0 and waited < 900.0:
		_bot_tick(STEP)
		_tick()
		waited += STEP
	_bot = ""
	_bot_rotate = false
	var ended: Array = _last("duel_ended")
	return {"won": not ended.is_empty() and ended[0], "rounds": _last("turn_changed")[1], "ended": not ended.is_empty()}


func _check_whole_games() -> void:
	# Con la squadra che si gioca, forte come una vera a fine partita: la vita del
	# boss è misurata su quella (quella dei controlli è di metà partita). Qui si
	# gioca con la difesa di prima (parate, niente ordini): anche la vita del boss
	# è quella di allora. Quella di oggi si misura con test_duel_balance.
	var today: BossData = _boss
	_boss = today.duplicate() as BossData
	_boss.max_hp = 1500.0
	var with_parry: Dictionary = _play("parry", play_squad, true)
	var with_dodge: Dictionary = _play("dodge", play_squad, true)
	var without: Dictionary = _play("none", play_squad, true)
	print("Partite intere: parata %s, schivata %s, senza premere %s" % [with_parry, with_dodge, without])
	_boss = today
	_check(with_parry["won"], "chi para sempre vince")
	_check(with_dodge["won"] and with_dodge["rounds"] <= BLIND_BOT_ROUNDS, "chi schiva sempre vince senza che il duello si trascini (giri: %d)" % with_dodge["rounds"])
	_check(with_dodge["rounds"] > with_parry["rounds"], "chi para vince in meno giri di chi schiva")
	_check(without["ended"] and not without["won"], "chi non preme mai perde")
	var weaker: Dictionary = _play("parry")
	print("Squadra di metà partita, sempre la stessa mossa: ", weaker)
	_check(weaker["ended"] and weaker["won"], "anche una squadra di metà partita, se para sempre, vince")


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
	await _press(KEY_ENTER)
	_check(_count("action_resolved") == 0, "tasti: nella vista generale Invio va addosso, non lancia niente")
	await _press(KEY_2)
	_check(_last("action_resolved") == [0, 1, _water, 46, 1], "tasti: 2 sceglie la prima mossa (ha: %s)" % [_last("action_resolved")])
	_step(_duel.config.action_seconds + STEP)
	await _press(KEY_ENTER)
	await _press(KEY_S)
	await _press(KEY_S)
	await _press(KEY_W)
	await _press(KEY_ENTER)
	_check(_last("action_resolved") == [1, 2, _fire, 36, 0], "tasti: il cursore parte dalla prima mossa; S, S, W e Invio scelgono la voce 2 (ha: %s)" % [_last("action_resolved")])
	_step(_duel.config.action_seconds + STEP)
	await _press(KEY_ENTER)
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
	_start(_setup(100, 100.0, 100.0))
	await _press(KEY_Q)
	_check(_last("all_out_resolved") == [117], "tasti: Q lancia l'All-Out carico (ha: %s)" % [_last("all_out_resolved")])


# La vista: il boss a terra sta davvero a terra, non sospeso (i piccoli
# movimenti del colpo non devono rimetterlo in piedi).
func _check_downed_view() -> void:
	var stage: Node3D = find_child("DuelStage", true, false) as Node3D
	_start(squad, _boss_copy(_boss.max_hp, 1))
	await get_tree().create_timer(0.1).timeout
	var boss_sprite: MeshInstance3D = stage.get("_boss") as MeshInstance3D
	var standing: float = boss_sprite.position.y
	_duel.on_action_chosen(1)
	_check(_last("boss_downed") == [true], "vista: prova, il boss è a terra")
	await get_tree().create_timer(0.8).timeout
	_check(boss_sprite.position.y < standing - 0.4, "vista: il boss a terra è sceso a terra (era a %.2f, ora a %.2f)" % [standing, boss_sprite.position.y])
	_check(boss_sprite.scale.y < 0.6, "vista: il boss a terra è schiacciato")
	# Si rialza e attacca nello stesso istante: deve tornare in piedi.
	_start(squad, _boss_copy(_boss.max_hp, 2))
	await get_tree().create_timer(0.1).timeout
	boss_sprite = stage.get("_boss") as MeshInstance3D
	_act(1)
	_act(0)
	_duel.on_action_chosen(0)
	_step_until_count("boss_attack_started", 1)
	_step_to_impact(0, 0.05)
	_duel.on_parry_pressed()
	# Il tempo vero di finire la caduta, prima di andare avanti.
	await get_tree().create_timer(0.6).timeout
	_check(boss_sprite.scale.y < 0.6, "vista: prova, il boss è sdraiato dopo il contrattacco")
	_step_until_player_turn(2)
	_act(0)
	_act(0)
	_duel.on_action_chosen(0)
	_step_until_count("boss_attack_started", 2)
	_check(_last("boss_downed") == [false], "vista: prova, il boss si è rialzato e attacca")
	await get_tree().create_timer(0.8).timeout
	_check(boss_sprite.scale.y > 0.9 and absf(boss_sprite.position.y - standing) < 0.2, "vista: rialzato mentre attacca, il boss è di nuovo in piedi (scala %.2f, altezza %.2f)" % [boss_sprite.scale.y, boss_sprite.position.y])


# Passo D4, la regia: il boss è corrotto con gli occhi rossi, le mosse
# mandano il loro disegno sul boss, la camera dice all'interfaccia dove sono
# boss e domatore, i suoni del duello ci sono.
func _check_direction() -> void:
	var stage: Node3D = find_child("DuelStage", true, false) as Node3D
	var shown: Array[Array] = []
	var drawn: Array[VfxSheet] = []
	var hits: Array[Array] = []
	var anchors: Array[Array] = []
	stage.connect("technique_shown", func(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void: shown.append([slot, technique, origin, a, b]))
	stage.connect("area_shown", func(...args: Array) -> void: drawn.append(args[6]))
	stage.connect("hits_shown", func(positions: PackedVector2Array, amounts: PackedFloat32Array, _colors: PackedColorArray, weak: PackedByteArray) -> void: hits.append([positions, amounts, weak]))
	var landed: Array[Array] = []
	_duel.action_resolved.connect(func(_fighter: int, _choice: int, _element: TypeData, damage: int, matchup: int) -> void: landed.append([damage, matchup]))
	stage.connect("anchors_changed", func(boss_at: Vector2, tamer_at: Vector2) -> void: anchors.append([boss_at, tamer_at]))
	_check(find_child("AttackEffects", true, false) != null and find_child("VolumeEffects", true, false) != null, "regia: la scena ha gli effetti degli attacchi e quelli a volume")
	_start(play_squad)
	await get_tree().create_timer(0.2).timeout
	var boss_sprite: MeshInstance3D = stage.get("_boss") as MeshInstance3D
	_check((boss_sprite as DuelBoss).model().is_visible_in_tree(), "regia: il boss ha il suo corpo in 3D")
	_check(not anchors.is_empty() and anchors[-1][0].x > 0.5 and anchors[-1][1].x < 0.5 and anchors[-1][0].y > 0.0 and anchors[-1][0].y < 1.0, "regia: la scena dice all'interfaccia dove sono boss (a destra) e domatore (a sinistra): %s" % [anchors[-1] if not anchors.is_empty() else []])
	# Una mossa col suo colpo per il duello lo mostra addosso al boss; il
	# disegno della partita non parte.
	_duel.on_action_chosen(1)
	var water_jet: TechniqueData = play_squad.fighters[0].moves[0]
	# Il colpo parte quando il mostro ha finito di caricarsi.
	for k: int in 40:
		if not drawn.has(water_jet.duel.hit_sheet):
			await get_tree().create_timer(0.02).timeout
	_check(water_jet.duel.hit_sheet != null and drawn.count(water_jet.duel.hit_sheet) == 1 and shown.is_empty(), "regia: la mossa usata manda il suo colpo sul boss, una volta")
	_check(hits.is_empty() and landed.size() == 1 and landed[0] == [81, 1], "regia: il danno e la debolezza ci sono, senza la stellina della partita sotto il disegno (ha: %s, %s)" % [landed, hits])
	_step(_duel.config.action_seconds + STEP)
	_duel.on_action_chosen(0)
	var boss_ground: Vector2 = hits[0][0][0] if not hits.is_empty() else Vector2.ZERO
	_check(shown.is_empty() and drawn.count(water_jet.duel.hit_sheet) == 1, "regia: l'attacco base non ha un disegno suo")
	_check(hits.size() == 1 and landed.size() == 2 and boss_ground.x > 2.0 and is_equal_approx(hits[0][1][0], landed[1][0]) and hits[0][2][0] == (1 if landed[1][1] > 0 else 0), "regia: ma il suo colpo sul boss si vede, col suo danno (ha: %s, %s)" % [landed, hits])
	var sounds_config: SoundsConfig = load("res://data/config/sounds.tres") as SoundsConfig
	_check(sounds_config.duel_ring != null and sounds_config.duel_parry != null and sounds_config.duel_dodge != null, "regia: i suoni propri del duello (anello, parata, schivata) ci sono")
	_check(find_child("Hd2dFilter", true, false) != null, "regia: la scena ha il filtro dell'atmosfera")
	var eyes: PackedVector3Array = (boss_sprite as DuelBoss).model().eyes()
	_check(eyes.size() == 2, "regia: gli occhi del boss si sa dove sono")
	# Ogni mossa della squadra giocabile fa partire davvero un disegno.
	var effects: AttackEffects = find_child("AttackEffects", true, false) as AttackEffects
	var volumes: VolumeEffects = find_child("VolumeEffects", true, false) as VolumeEffects
	var silent: PackedStringArray = PackedStringArray()
	for f: int in play_squad.fighters.size():
		for c: int in range(1, play_squad.fighters[f].moves.size() + 1):
			var move: TechniqueData = play_squad.fighters[f].moves[c - 1]
			var before: int = effects.active_count() + volumes.active_count()
			stage.call("show_move", f, c)
			await get_tree().process_frame
			# Downpour parte dal suo colpo sul boss: la nuvola della partita la mostra il combattimento.
			if effects.active_count() + volumes.active_count() <= before and move.duel.hit_sheet == null:
				silent.append(move.display_name)
			await get_tree().create_timer(0.05).timeout
	_check(silent.is_empty(), "regia: ogni mossa della squadra fa partire un disegno (senza: %s)" % [silent])
	# Lo scoppio in ritardo di chi è KO non lo fa rialzare a vista.
	stage.call("on_fighter_knocked_out", 1)
	await get_tree().create_timer(0.5).timeout
	var fallen: MeshInstance3D = (stage.get("_fighters") as Array)[1]
	var lying_at: Vector3 = fallen.position
	stage.call("on_action_resolved", 1, 1, _fire, 30, 0)
	var moved: float = 0.0
	for k: int in 10:
		await get_tree().create_timer(0.06).timeout
		moved = maxf(moved, fallen.position.distance_to(lying_at))
	_check(moved < 0.001, "regia: chi è KO resta steso quando scoppia la sua mossa (si è spostato di %.2f)" % moved)
	# Le scritte nascono dove la camera sta andando, non dov'è adesso.
	_start(play_squad)
	await get_tree().create_timer(0.6).timeout
	boss_sprite = stage.get("_boss") as MeshInstance3D
	anchors.clear()
	_duel.on_action_chosen(1)
	var born_at: Vector2 = anchors[-1][0] if not anchors.is_empty() else Vector2(-1.0, -1.0)
	await get_tree().create_timer(0.6).timeout
	var camera: Camera3D = stage.get("_camera") as Camera3D
	var view: Vector2 = get_viewport().get_visible_rect().size
	var boss_top: Vector3 = (stage.get("_boss") as DuelFigure).top()
	var seen_at: Vector2 = camera.unproject_position(boss_top) / view
	# La camera sempre in movimento non si ferma sul bersaglio: gli scivola attorno, di poco.
	var flows: bool = (stage as DuelStage).numbers().flow != null
	_check(born_at.distance_to(seen_at) < (0.1 if flows else 0.02), "regia: la scritta nasce dove sarà il boss a camera ferma (nata %s, boss %s)" % [born_at, seen_at])
	# L'impatto fa vibrare la camera a ogni botta della mossa: si guarda a scossa finita.
	await get_tree().create_timer(1.6).timeout
	var off: float = camera.position.distance_to((camera as DuelCamera).aim().eye())
	_check(off < (1.0 if flows else 0.001), "regia: finito il movimento, la camera è sul suo bersaglio (a %.2f)" % off)


# Rifiniture: le scritte che nascono insieme nello stesso punto non si coprono.
func _popups_apart() -> bool:
	var popups: Array = _hud.get("_popups")
	for a: int in popups.size():
		for b: int in range(a + 1, popups.size()):
			var gap: Vector2 = (popups[a]["at"] as Vector2) - (popups[b]["at"] as Vector2)
			if absf(gap.x) < 0.1 and absf(gap.y) < 0.045:
				return false
	return true


# Lascia alla schermata il tempo di aprirsi e disegnare.
func _settle_hud() -> void:
	for k: int in 30:
		await get_tree().process_frame


# Tutti gli elementi del gioco (i file di data/types che sono un elemento).
func chart_types() -> Array[TypeData]:
	var found: Array[TypeData] = []
	for file: String in DirAccess.get_files_at("res://data/types"):
		var type: TypeData = load("res://data/types/%s" % file.trim_suffix(".remap")) as TypeData
		if type != null:
			found.append(type)
	return found


func _check_polish() -> void:
	_start(squad)
	# Due mosse che restano scattano insieme, e con loro la bruciatura.
	_hud.on_linger_ticked(10, null)
	_hud.on_linger_ticked(12, null)
	_hud.on_burn_ticked(8)
	_check((_hud.get("_popups") as Array).size() == 3 and _popups_apart(), "rifiniture: due mosse che restano e la bruciatura scattano insieme, le tre scritte non si coprono")
	_start(squad)
	# Due schivate una dopo l'altra, nello stesso punto.
	_hud.on_hit_resolved(0, DuelSystem.Defense.DODGED, 0)
	_hud.on_hit_resolved(1, DuelSystem.Defense.DODGED, 0)
	_check((_hud.get("_popups") as Array).size() == 2 and _popups_apart(), "rifiniture: due schivate di fila non scrivono una sopra l'altra")
	# Il numero del danno e "DEBOLE!" restano dove sono: non sono vicini.
	_start(squad)
	_hud.on_action_resolved(0, 1, null, 30, 1)
	var pair: Array = _hud.get("_popups")
	_check(pair.size() == 2 and is_equal_approx((pair[0]["at"] as Vector2).y - (pair[1]["at"] as Vector2).y, 0.07), "rifiniture: danno e \"DEBOLE!\" restano al loro posto")
	# La terza riga del boss col segno dal nome più lungo e tutti e quattro gli stati.
	_start(squad)
	var longest: TypeData = _boss.types[0]
	for type: TypeData in chart_types():
		if type.display_name.length() > longest.display_name.length():
			longest = type
	_hud.on_mark_changed(longest)
	_hud.on_boss_status_changed(true, 2, true)
	_hud.on_linger_changed(2)
	await _settle_hud()
	var column: float = _hud.config.chips_corner.x - _hud.config.chips_width
	var held: bool = true
	var read: String = ""
	for line: Dictionary in _hud.shown_texts("chips"):
		read += "%s|" % line["text"]
		held = held and (line["rect"] as Rect2).position.x >= column and (line["rect"] as Rect2).end.x <= _hud.config.chips_corner.x and (line["size"] as float) >= DuelBossChips.SMALLEST
	for what: String in ["segno: %s" % longest.display_name, "vulnerabile", "brucia (2)", "frastornato", "resta (2)"]:
		held = held and read.contains(what)
	_check(held, "rifiniture: segno (%s) e quattro stati stanno accanto al boss (%s)" % [longest.display_name, read])
	_hud.on_mark_changed(null)
	_hud.on_boss_status_changed(true, 0, false)
	_hud.on_linger_changed(0)
	await _settle_hud()
	var single: Array[Dictionary] = _hud.shown_texts("chips")
	_check(single.size() == 1 and roundi(single[0]["size"]) == DuelBossChips.LARGEST, "rifiniture: con uno stato solo le lettere restano grandi")
	# Ogni riga della lista dice di che elemento è.
	_start(squad)
	var offered: Array = _last("choices_offered")
	var elements: Array = offered[2]
	var named: bool = not elements.is_empty()
	for row: int in elements.size():
		named = named and _hud.state.element_label(row) == (elements[row] as TypeData).display_name and not _hud.state.element_label(row).is_empty()
	_check(named and _hud.state.element_label(99).is_empty(), "rifiniture: ogni riga della lista ha il nome del suo elemento (%s...)" % _hud.state.element_label(0))


# --- Il bot (nei controlli e, con --bot, a velocità vera) ---

func _bot_reset() -> void:
	_bot_offers = 0
	_bot_rings = 0
	_bot_helps = 0
	_bot_help_at = -1.0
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
		var charge: Array = _last("all_out_changed")
		if not charge.is_empty() and charge[0] >= charge[1]:
			_duel.on_all_out_chosen()
		else:
			var pick: int = 1
			# A velocità vera (video): una mossa diversa ogni volta, per far vedere tutte le famiglie.
			if (not _check_mode or _bot_rotate) and affordable.size() > 1:
				pick = 1 + (_bot_offers % (affordable.size() - 1))
				# Se una mossa chiude ed è pagabile, quella.
				if not _check_mode:
					var closes: PackedByteArray = _last("choice_marks_offered")[1]
					for choice: int in range(1, closes.size()):
						if closes[choice] == 1 and affordable[choice] == 1:
							pick = choice
			_duel.on_action_chosen(pick if affordable.size() > pick and affordable[pick] == 1 else 0)
			_auto_target()
	_bot_help()
	var rings: Array[Array] = _all("hit_incoming") + _all("tamer_ring_started")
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


# Nel turno del boss: interviene con la voce che costa meno vita a tutti.
func _bot_help() -> void:
	var offers: Array[Array] = _all("interventions_offered")
	if offers.size() > _bot_helps:
		_bot_helps = offers.size()
		_bot_help_at = _bot_clock + BOT_THINK_SECONDS * 1.6
	if _bot_help_at < 0.0 or _bot_clock < _bot_help_at:
		return
	_bot_help_at = -1.0
	var rows: Array[DuelInterventions.Row] = offers[offers.size() - 1][1]
	var best: int = 0
	var least: float = INF
	for k: int in range(1, rows.size()) if _bot != "none" else []:
		var lost: float = -rows[k].outcome.boss_damage * 0.5 + rows[k].outcome.falls.size() * 100.0
		for who: int in rows[k].outcome.losses:
			lost += rows[k].outcome.losses[who]
		if rows[k].usable and lost < least:
			least = lost
			best = k
	_duel.on_action_chosen(best)


func _finish() -> void:
	if _failures.is_empty():
		print("Duello col boss: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Duello col boss: %d cose non vanno su %d controlli:" % [_failures.size(), _checks])
		for failure: String in _failures:
			print("  - ", failure)
	if _quit_at_end:
		get_tree().quit(0 if _failures.is_empty() else 1)
