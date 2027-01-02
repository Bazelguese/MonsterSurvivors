extends Node
## Scena di prova che gioca da sola una partita vera, per i video generali.
## Apre la scena di gioco (scenes/main.tscn) e preme i tasti e fa i clic come
## farebbe il giocatore (Input.parse_input_event e push_input, nessun numero
## del gioco cambiato):
## - sceglie squadra e classe nella schermata di scelta (tasti 1-8, Z X C, Invio)
##   e le 2 mosse d'inizio di ogni mostro (A / D il mostro, Q E R F le mosse);
## - ogni tanto apre il Focus (Spazio), per ogni mostro sceglie una tecnica
##   pronta (la più nuova) nella lista del Focus (tasto del mostro, poi clic
##   sulla riga) e la mira sui nemici, poi chiude il Focus e la coda parte;
## - lancia l'All-Out (Q) quando è pieno;
## - sceglie una carta del level-up (coi tasti 1-3) come dice --cards, e
##   scrive quale (anche il potenziamento o l'alterazione); evolvendo
##   sceglie una strada a caso; se la firma nuova arriva coi posti
##   pieni, toglie la mossa di catalogo con meno potenziamenti (a caso con
##   --learn=random); tutto dopo aver lasciato le schermate a schermo un attimo;
## - alle proposte delle mosse (a livello, da obiettivo, carta "mossa nuova")
##   sceglie coi tasti 1-3 (e 1-4 per la mossa da togliere), come dice --learn;
## - nel Focus mira ogni mossa dove serve: le evocazioni sul gruppo più fitto
##   (o verso di lui, fin dove arrivano), il muro di Rampart di traverso fra il
##   domatore e i nemici, Wither sul nemico più forte a schermo; non lancia le
##   mosse che costano vita al domatore o gli fanno prendere più danno
##   (Bloodlust, Shadow Brood, Wither con lo Scambio) quando ha poca vita, né
##   Ebb Tide se non ha preso danno da poco;
## - il domatore cammina un po' (WASD): va a prendere i frammenti a terra,
##   altrimenti gira piano attorno al centro;
## - con --pact fa il patto di reclutamento: quando c'è un élite sconfitto a
##   terra il domatore ci va vicino (WASD), preme E, sceglie un'offerta (tasti
##   1-3), il mostro da lasciare (tasti 1-3) e le 2 mosse d'inizio della
##   creatura che arriva (le prime 2 già scelte, Invio; a caso, coi tasti Q E R
##   F, se --start-moves dice "random" per quel posto della squadra),
##   lasciando le schermate a schermo un attimo. Mentre va verso l'élite non apre il Focus né l'All-Out (il
##   patto in Focus non si apre).
## - vita dei mostri (passo V11): scrive i colpi degli élite sui mostri, i
##   bersagli segnati, i KO e i rialzi; quando un mostro è a terra il domatore
##   ci va vicino per rialzarlo (prima dei frammenti, dopo il corpo
##   dell'élite del patto); nel Focus salta i mostri a terra.
## Solo in questa prova: il domatore non muore (quando scende sotto metà vita
## viene curato del tutto, con la stessa cura che usano le tecniche). Se però
## c'è una medusa pronta a salvarlo (medusa immortale, passo M18) non lo cura:
## la lascia fare, e scrive il salvataggio.
##
## Opzioni da riga di comando (dopo "--"):
##   --squad=scintillo,gocciolo,ciottolo   i 3 mostri: nome di uno stadio o del
##                                         file (furetto, medusa, talpa, ...)
##   --class=specialista                   specialista, stratega o cacciatore
##   --look=1                              cosa indossa il domatore (LookSamples: 1-3 un set, mix; senza, il vestito della classe)
##   --start-moves=flare+rend/random/-     le 2 mosse d'inizio di ogni mostro,
##                                         nell'ordine di --squad, separati da /:
##                                         nome della mossa o del file (con _ al
##                                         posto degli spazi) unite da +;
##                                         "random" = 2 a caso, "-" = le prime 2,
##                                         "smart" = 2 sensate (prima quelle che
##                                         fanno danno o evocano, di forme
##                                         diverse). --start-moves=random: a caso
##                                         per tutti. Senza: smart per tutti
##                                         Vale anche per il reclutato del patto:
##                                         "random" nel posto che lascia = 2 a
##                                         caso, altrimenti le prime 2
##   --fast-levels[=4]                     ogni tot secondi di gioco ogni mostro
##                                         prende l'esperienza di un livello
##                                         (come la carta "Lezione", ma intera),
##                                         così si vedono gli stadi 2 e 3
##   --focus-every=7                       secondi fra un Focus e l'altro
##   --crowd=150                           se i nemici vivi sono meno di così,
##                                         preme F2 (il tasto di debug che
##                                         aggiunge nemici): nel primo minuto di
##                                         una run vera i nemici sono pochi
##   --mortal                              il domatore può morire
##   --skip-evolution                      senza la scena dell'evoluzione
##   --no-interlocks                       senza gli incastri fra stati e mosse
##   --no-links                            coi colpi legati spenti (nel gioco sono
##                                         accesi), per confrontare
##   --burst=3                             nel Focus aspetta di poter pagare
##                                         almeno 3 mosse e ne mette in coda 3 (4
##                                         se c'è Quarta corda), anche dello
##                                         stesso mostro. Senza: una per mostro,
##                                         finché basta il Focus
##   --rest                                a ogni raffica lascia fermo un mostro,
##                                         a turno: come si gioca lo Specialista
##   --downed=0.5                          il danno in più del Cacciatore a chi è a
##                                         terra, per misurarlo
##   --fruits=furetto_mascherato:doppianana+uvalanga*   i frutti dell'attacco base
##                                         all'inizio (* = maturo; vedi FruitTally).
##                                         In fondo la riga FRUTTI, sempre
##   --pact                                fa il patto con ogni élite sconfitto
##   --pact-offer=2                        quale offerta (1-3); senza, a caso
##                                         (con un posto in riserva non si
##                                         lascia nessuno); con la riserva
##                                         si fanno anche i cambi nel Focus
##   --pact-slot=3                         quale carta lasciare (1-6); senza,
##                                         quello col livello più basso (a
##                                         parità il primo della squadra)
##   --learn=smart                         alle proposte delle mosse:
##                                         smart (senza l'opzione) = impara se
##                                         c'è posto; coi posti pieni sostituisce
##                                         la mossa di catalogo con meno
##                                         potenziamenti, ma rifiuta se tutte ne
##                                         hanno almeno 2 (non butta le carte
##                                         prese); learn = impara (coi posti
##                                         pieni sostituisce la prima mossa di
##                                         catalogo), replace = sostituisce
##                                         sempre se può, refuse = rifiuta,
##                                         space = impara se c'è posto,
##                                         altrimenti rifiuta (com'era prima del
##                                         passo M31), random = a caso fra le
##                                         scelte che si possono fare (anche la
##                                         mossa da togliere)
##   --cards=smart                         le carte del level-up: smart (senza
##                                         l'opzione) = prima alterazioni,
##                                         mosse nuove con un posto libero e
##                                         potenziamenti, poi livelli,
##                                         statistiche, reazioni e domatore,
##                                         l'esperienza per ultima, meglio al
##                                         mostro più indietro; first = sempre
##                                         la prima (com'era prima); random = a
##                                         caso
##   --duel                                a 10:00 (o con --boss-at) si va al
##                                         duello vero (scenes/boss_duel_run.tscn)
##                                         con la squadra della partita, e lo
##                                         gioca un bot coi tasti (para sempre:
##                                         scripts/ui/duel_autoplay_bot.gd). Senza,
##                                         come nel gioco dentro un'altra scena:
##                                         la partita finisce con la vittoria
##   --menus=60                            ogni 60 s apre i menu coi tasti e
##                                         controlla che dicano il vero e che
##                                         tutto ci stia (MenuRounds); con
##                                         --shots=<cartella> fotografa anche
##   --duel-miss=3                         nel duello il bot lascia passare un
##                                         attacco del boss ogni 3 (senza: interviene sempre)
##   --boss=padrone                        nel duello c'è lui (senza: quello di
##                                         sempre)
##   --boss-at=240                         a tanti secondi di run preme F7 (va
##                                         subito al boss): per i video
##   --seconds=90 --quit-at-end            si chiude da sola dopo tanti secondi
##                                         (o poco dopo la fine della run, se
##                                         arriva prima: vittoria o sconfitta)
## Nel pannello Output scrive cosa fa, col secondo: "[autoplay 23.4 s] ...".

## Numeri della sola prova (non del gioco).
const MOVE_KEYS: Array[Key] = [KEY_Q, KEY_E, KEY_R, KEY_F, KEY_T, KEY_Y]
const DEFAULT_SQUAD: PackedStringArray = ["furetto", "medusa", "talpa"]
const DEFAULT_CLASS: String = "specialista"
## Secondi di gioco fra un livello regalato e l'altro, con --fast-levels.
const FAST_LEVEL_SECONDS: float = 4.0
## Secondi fra un Focus e l'altro (se c'è Focus e una tecnica pronta).
const FOCUS_EVERY: float = 7.0
const DEFAULT_SECONDS: float = 90.0
## Con --quit-at-end, secondi reali fra la fine della run e la chiusura.
const AFTER_RUN_SECONDS: float = 5.0
## Quanto restano a schermo le schermate prima della scelta (secondi reali).
const CARD_SHOW_SECONDS: float = 0.9
const EVOLUTION_SHOW_SECONDS: float = 1.8
## Quanto resta a schermo la proposta di una mossa prima della scelta.
const LEARN_SHOW_SECONDS: float = 1.2
## Quanto resta a schermo ogni pagina del patto prima della scelta.
const PACT_SHOW_SECONDS: float = 1.5
## --cards=smart: quanto vale ogni genere di carta (più alto = prima). Una
## mossa nuova coi posti pieni vale meno (bisogna toglierne una); a parità,
## meglio la carta del mostro col livello più basso, poi a caso.
const CARD_SCORE_ALTERATION: float = 6.0
const CARD_SCORE_UPGRADE: float = 5.0
const CARD_SCORE_NEW_MOVE_FREE: float = 5.5
const CARD_SCORE_NEW_MOVE_FULL: float = 2.5
const CARD_SCORE_LEVEL: float = 4.0
const CARD_SCORE_OTHER: float = 3.0
const CARD_SCORE_EXPERIENCE: float = 2.0
const CARD_SCORE_LOWEST_LEVEL: float = 0.6
const CARD_SCORE_JITTER: float = 0.5
## --learn=smart: coi posti pieni non sostituisce una mossa che ha almeno
## tanti potenziamenti (rifiuta).
const LEARN_KEEP_UPGRADES: int = 2
## Sotto questa quota di vita non lancia le mosse che costano vita al
## domatore o gli fanno prendere più danno.
const RISKY_HP: float = 0.6
## Ebb Tide solo se il domatore ha preso danno negli ultimi tanti secondi.
const REWIND_WINDOW: float = 5.0
## Il muro di Rampart: a che distanza dal domatore, verso i nemici (al
## massimo a metà strada).
const WALL_DISTANCE: float = 3.5
## Pause fra un passo e l'altro dentro il Focus, perché nel video si veda.
const STEP_SECONDS: float = 0.3
## Con --burst, quante volte al massimo si ripassa dai mostri per riempire la coda.
const BURST_ROUNDS: int = 3
## Con --crowd, secondi fra un F2 e l'altro.
const CROWD_EVERY: float = 3.0
## Sotto questa quota di vita il domatore viene curato (solo in questa prova).
const HEAL_BELOW: float = 0.5
## Il domatore va a prendere i frammenti entro questa distanza.
const PICKUP_REACH: float = 14.0
## Giro lento attorno al centro quando non ci sono frammenti.
const WANDER_RADIUS: float = 4.0
## Cambio con la riserva: sotto questa parte di vita un mostro esce; e ogni
## tanti Focus si cambia comunque.
const SWAP_LIFE: float = 0.5
const SWAP_EVERY: int = 3
const WANDER_SPEED: float = 0.25  # radianti al secondo
## Dove si può cliccare per mirare (pixel di 1920x1080): a sinistra c'è il
## pannello di debug e in basso le caselle dell'HUD, che si prenderebbero il clic.
const AIM_SCREEN_MIN: Vector2 = Vector2(500.0, 120.0)
const AIM_SCREEN_MAX: Vector2 = Vector2(1840.0, 780.0)

@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _tamer: Tamer = $Main/Tamer
@onready var _horde: HordeLinks = $Main/Horde
@onready var _elite_attacks: EliteAttacks = $Main/EliteAttacks
var _gauge_seconds: Dictionary[int, Dictionary] = {}
@onready var _squad: Squad = $Main/Squad
@onready var _all_out: AllOutSystem = $Main/AllOutSystem
@onready var _progression: ProgressionSystem = $Main/ProgressionSystem
@onready var _levels: MonsterLevels = $Main/MonsterLevels
@onready var _evolution: EvolutionSystem = $Main/EvolutionSystem
@onready var _pickups: Pickups = $Main/Pickups
@onready var _wheel: TechniqueWheel = $Main/TechniqueWheel
@onready var _run: RunSystem = $Main/RunSystem
@onready var _select: SquadSelect = $Main/SquadSelect
@onready var _reserve_system: ReserveSystem = $Main/Reserve
@onready var _pact_system: PactSystem = $Main/PactSystem
@onready var _pact_screen: PactScreen = $Main/PactScreen
@onready var _moves: MovesSystem = $Main/MovesSystem
@onready var _learn_screen: LearnMoveScreen = $Main/LearnMoveScreen
@onready var _evolution_screen: EvolutionScreen = $Main/EvolutionScreen
@onready var _health: MonsterHealth = $Main/MonsterHealth
@onready var _gate: DuelGate = $Main/DuelGate

var _squad_names: PackedStringArray = DEFAULT_SQUAD
var _class_name: String = DEFAULT_CLASS
var _look: String = ""
var _start_moves: PackedStringArray = PackedStringArray()  # una voce per mostro di --squad
var _fast_levels: float = 0.0  # 0 = spento
var _focus_every: float = FOCUS_EVERY
var _mortal: bool = false
var _crowd: int = 0  # 0 = spento
var _seconds: float = DEFAULT_SECONDS
var _quit_at_end: bool = false
var _pact: bool = false
var _pact_offer: int = 0  # 1-3; 0 = a caso
var _pact_slot: int = 0  # 1-6; 0 = il livello più basso
# La riserva (R7): chi è in campo e chi in riserva, e i cambi fatti nel Focus.
var _field: PackedInt32Array = PackedInt32Array()
var _reserve: PackedInt32Array = PackedInt32Array()
var _swaps: PackedStringArray = PackedStringArray()
var _swap_refusals: int = 0
var _goals_reached: int = 0
var _learn_mode: String = "smart"  # smart, learn, replace, refuse, space, random
var _card_mode: String = "smart"  # smart, first, random
var _duel: bool = false
var _boss_at: float = -1.0  # secondi di run; meno di zero = spento
var _boss_pressed: bool = false
var _duel_miss: int = 0
var _burst: int = 0  # mosse per raffica; 0 = una per mostro
var _rest: bool = false
var _hunter_class: ClassData = null  # tenuta qui perché il numero provato non si perda
var _links: LinkTally
var _fruits: FruitTally
var _meals: Dictionary[String, Array] = {}
## Quante volte è scattato ogni incastro, e su quanti nemici.
var _locked: Dictionary[String, Array] = {}
var _gems: Array[MoveGemData] = []  # la gemma di ogni mossa (stesso ordine di _techniques)

var _elapsed: float = 0.0  # secondi reali dall'avvio
var _run_clock: float = 0.0
var _started: bool = false
var _sim_speed: float = 0.0
var _focus: float = 0.0
var _focus_active: bool = false
var _charge: float = 0.0
var _charge_max: float = 1.0
var _level_up_open: bool = false
var _evolution_open: bool = false
var _learning_open: bool = false
var _run_over: bool = false
## Secondi (reali) a cui è finita la run: con --quit-at-end si chiude poco dopo.
var _run_over_at: float = -1.0
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _queue: PackedInt32Array = PackedInt32Array()
var _positions: PackedVector2Array = PackedVector2Array()
var _names: PackedStringArray = PackedStringArray()
var _densest: Vector2 = Vector2.ZERO
var _strongest: Vector2 = Vector2.ZERO
var _has_enemies: bool = false
var _items: PackedVector2Array = PackedVector2Array()
var _tamer_pos: Vector2 = Vector2.ZERO
var _held: Dictionary = {}  # tasto -> premuto
var _menus: MenuRounds  # il giro dei menu (--menus)
var _elite_watch: EliteWatch  # gli élite con le ossa (passo EL3)
var _busy: bool = false  # dentro il Focus o una schermata
# Il primo Focus arriva poco dopo l'inizio.
var _since_focus: float = FOCUS_EVERY - 3.0
var _fast_clock: float = 0.0
var _crowd_clock: float = CROWD_EVERY
var _enemy_count: int = 0
var _crowd_presses: int = 0
var _wander_angle: float = 0.0
# Il resoconto finale.
var _focus_count: int = 0
var _queued_count: int = 0
## Quante mire non sono arrivate al gioco perché qualcosa copriva lo schermo (deve restare 0).
var _covered_clicks: int = 0
var _all_out_count: int = 0
var _cards_count: int = 0
var _heals: int = 0
var _evolutions: PackedStringArray = PackedStringArray()
var _learned_count: int = 0
var _replaced_count: int = 0
var _refused_count: int = 0
var _monster_level: Dictionary = {}
# Le carte proposte adesso (cards_offered della progressione) e cosa si è
# preso: quante carte per genere, potenziamenti, alterazioni, strade.
var _offer: Array[CardData] = []
var _expected_card: CardData = null  # la carta che _pick_card sta per scegliere
var _card_kinds: Dictionary = {}  # nome del genere -> quante
var _upgrades_taken: PackedStringArray = PackedStringArray()
var _alterations_taken: PackedStringArray = PackedStringArray()
var _paths_taken: PackedStringArray = PackedStringArray()
# I potenziamenti presi da ogni mossa in campo (technique_upgrades_changed,
# nello stesso ordine di _techniques): per --learn=smart.
var _upgrades: Array = []
# La proposta di una mossa aperta adesso: il mostro e le sue mosse, nell'ordine
# dei posti della pagina Sostituisci.
var _offered_monster: int = -1
var _offered_moves: Array[TechniqueData] = []
# Quando (secondi reali) ogni mostro ha imparato le sue mosse: "slot:file" ->
# secondi. Le mosse d'inizio non ci sono (valgono 0, le più vecchie).
var _learned_at: Dictionary = {}
var _evolving_monster: int = -1
# Il domatore: quota di vita, quando ha preso danno l'ultima volta (secondi
# reali), chi lo salva (medusa immortale, -1 = nessuno), i salvataggi.
var _hp_fraction: float = 1.0
var _last_damage: float = -1000.0
var _rescuer: int = -1
var _saves: PackedStringArray = PackedStringArray()
var _skipped_risky: int = 0
# Quando è stata messa in coda l'ultima volta ogni mossa (chiave _move_key,
# secondi reali), per lanciarle a turno; come è stata mirata l'ultima.
var _last_queued: Dictionary = {}
var _aim_note: String = ""
# Il patto.
var _defeated_bodies: Dictionary = {}  # élite sconfitto -> dove sta il corpo
var _defeated_names: Dictionary = {}  # élite sconfitto -> nome
var _pact_finished: Dictionary = {}  # élite -> true: patto fatto o tentato
var _pact_prompt: int = -1
var _pact_open: bool = false
var _pact_offer_names: PackedStringArray = PackedStringArray()
var _pact_replaced: Dictionary = {}  # l'ultimo monster_replaced
var _pacts: Array[Dictionary] = []  # un resoconto per patto
var _slot_pact: Dictionary = {}  # slot -> indice in _pacts del reclutato che c'è
var _pact_missed: PackedStringArray = PackedStringArray()
# Vita dei mostri (V11).
var _down: Dictionary = {}  # mostro -> secondi reali a cui è caduto
var _monster_hits: Dictionary = {}  # mostro -> colpi presi dagli élite
var _monster_damage: Dictionary = {}  # mostro -> danno preso
var _targeted_count: int = 0
var _knockouts: PackedStringArray = PackedStringArray()
var _revives_by_tamer: int = 0
var _revives_alone: int = 0
var _self_saves: PackedStringArray = PackedStringArray()
var _monster_life: Dictionary = {}  # mostro -> [vita, massimo]


# I colpi legati si spengono prima che la scena di gioco si prepari.
func _enter_tree() -> void:
	if OS.get_cmdline_user_args().has("--skip-evolution"):
		($Main/EvolutionScene as EvolutionScene).plays = false
	if OS.get_cmdline_user_args().has("--no-links"):
		LinksTest.turn_off($Main)
	if OS.get_cmdline_user_args().has("--no-interlocks"):
		for system: String in ["Horde", "Squad", "CombatSystem", "AimPreview", "FocusCinema", "AttackEffects"]:
			$Main.get_node(system).interlocks_config = null


func _ready() -> void:
	_read_args()
	_elite_watch = EliteWatch.new()
	add_child(_elite_watch)
	_elite_watch.setup($Main)
	# I sistemi della scena di gioco sono già pronti e hanno già mandato i
	# primi segnali: i valori di partenza si leggono una volta qui.
	_sim_speed = _time.sim_speed
	_focus = _time.focus
	_charge = _all_out.charge
	_charge_max = _all_out.config.charge_max
	_time.sim_speed_changed.connect(func(speed: float) -> void: _sim_speed = speed)
	_time.focus_changed.connect(func(active: bool) -> void: _focus_active = active)
	_time.focus_amount_changed.connect(func(amount: float, _maximum: float) -> void: _focus = amount)
	_all_out.charge_changed.connect(func(charge: float, maximum: float, _m: float) -> void:
		_charge = charge
		_charge_max = maximum)
	_all_out.all_out_hit.connect(_on_all_out_hit)
	_progression.level_up_changed.connect(func(active: bool) -> void: _level_up_open = active)
	_evolution.evolution_changed.connect(func(active: bool) -> void: _evolution_open = active)
	_evolution.evolved.connect(_on_evolved)
	_moves.learning_changed.connect(func(active: bool) -> void: _learning_open = active)
	_moves.move_learned.connect(_on_move_learned)
	_moves.goal_reached.connect(func(monster: int, entry: MoveEntry) -> void:
		_goals_reached += 1
		_log("%s: obiettivo raggiunto, %d %s -> %s%s" % [_name_of(monster), entry.goal_count, entry.goal_text, entry.planned_name, "" if entry.exists() else " (la mossa non c'è ancora)"]))
	_moves.move_refused.connect(func(monster: int, move: TechniqueData) -> void:
		_refused_count += 1
		_log("%s rifiuta %s" % [_name_of(monster), move.display_name]))
	_moves.move_offered.connect(func(monster: int, _d: MonsterData, _s: int, move: TechniqueData, owned: Array[TechniqueData], _sig: PackedByteArray, free_slots: int, left: int) -> void:
		_offered_monster = monster
		_offered_moves = owned.duplicate()
		_log("proposta: %s può imparare %s (%s, ancora %d dopo)" % [_name_of(monster), move.display_name, "posti pieni" if free_slots <= 0 else "%d posti liberi" % free_slots, left]))
	_progression.cards_offered.connect(func(_level: int, cards: Array[CardData], _targets: PackedStringArray, _rerolls: int) -> void: _offer = cards.duplicate())
	_progression.cards_resolved.connect(_on_cards_resolved)
	_evolution.evolution_offered.connect(func(monster: int, _d: MonsterData, _f: int, _t: int, _h: String) -> void: _evolving_monster = monster)
	_squad.technique_upgrades_changed.connect(func(upgrades: Array) -> void: _upgrades = upgrades)
	# Medusa immortale: chi salva il domatore, e il salvataggio.
	_squad.tamer_rescue_changed.connect(func(rescuer: int, _f: float) -> void: _rescuer = rescuer)
	_squad.tamer_saved.connect(_on_tamer_saved)
	_tamer.damaged.connect(func(_amount: int) -> void: _last_damage = _elapsed)
	_evolution_screen.signature_drop_picked.connect(func(monster: int, signature: TechniqueData, dropped: TechniqueData) -> void:
		_log("%s: la firma %s prende il posto di %s" % [_name_of(monster), signature.display_name, dropped.display_name] if dropped != signature else "%s: la firma %s non entra" % [_name_of(monster), signature.display_name]))
	_levels.level_changed.connect(_on_monster_level_changed)
	_squad.techniques_ready.connect(_on_techniques)
	_squad.techniques_changed.connect(_on_techniques)
	_squad.technique_cooldowns_changed.connect(func(left: PackedFloat32Array) -> void: _cooldowns = left)
	_squad.technique_gems_changed.connect(func(gems: Array[MoveGemData]) -> void: _gems = gems)
	_links = LinkTally.new(_squad, _horde, _time, _progression)
	_fruits = FruitTally.new(_squad, _horde)
	for system: Node in [_horde, _squad]:
		system.interlock_worked.connect(func(state: TypeData.ElementState, positions: PackedVector2Array) -> void:
			var title: String = _horde.interlocks_config.of(state).display_name
			var seen: Array = _locked.get_or_add(title, [0, 0])
			seen[0] += 1
			seen[1] += positions.size())
	_squad.technique_queue_changed.connect(func(slots: PackedInt32Array) -> void: _queue = slots)
	_squad.monster_positions_changed.connect(func(positions: PackedVector2Array) -> void: _positions = positions)
	_squad.monster_names_changed.connect(func(names: PackedStringArray) -> void: _names = names)
	_horde.threat_updated.connect(_on_threat_updated)
	_horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	_pickups.items_changed.connect(func(positions: PackedVector2Array, _m: PackedInt32Array) -> void: _items = positions)
	_tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	_tamer.hp_changed.connect(_on_hp_changed)
	_run.run_clock_changed.connect(func(elapsed: float, _d: float) -> void: _run_clock = elapsed)
	_run.run_ended.connect(_on_run_ended)
	# Élite: quando è annunciato, quando arriva e quando va a terra.
	_run.elite_announced.connect(func(kind: EnemyData, seconds: float) -> void: _log("élite annunciato: %s, tra %.1f s" % [kind.display_name, seconds]))
	_run.elite_requested.connect(func(kind: EnemyData) -> void: _log("élite arrivato: %s a %.1f s di run" % [kind.display_name, _run_clock]))
	_horde.elite_knocked_down.connect(func(id: int, _p: Vector2) -> void: _log("élite %d a terra (Squilibrio pieno)" % id))
	_horde.elite_defeated.connect(func(id: int, _p: Vector2, kind: EnemyData, source: int, seconds: float) -> void:
		_log("élite %d sconfitto (%s), colpo finale di %d, resta a terra %.0f s" % [id, kind.display_name, source, seconds]))
	_horde.elite_removed.connect(_on_elite_removed)
	_horde.defeated_elites_changed.connect(_on_defeated_elites_changed)
	_horde.elite_defeated.connect(func(id: int, _p: Vector2, kind: EnemyData, _s: int, _t: float) -> void:
		_defeated_names[id] = kind.display_name)
	_horde.elite_purified.connect(func(id: int, _p: Vector2, _h: float) -> void: _log("élite %d purificato (torna carino e sparisce nella luce)" % id))
	_horde.enemies_defeated_by.connect(_on_enemies_defeated_by)
	# Il patto: cartellino, schermate, mostro che entra in squadra.
	_pact_system.prompt_changed.connect(func(id: int) -> void: _pact_prompt = id)
	_pact_system.pact_changed.connect(func(active: bool) -> void: _pact_open = active)
	_pact_system.offers_shown.connect(_on_pact_offers_shown)
	_squad.monster_replaced.connect(_on_monster_replaced)
	_field = _reserve_system.field()
	_reserve_system.field_changed.connect(func(field: PackedInt32Array, reserve: PackedInt32Array) -> void:
		_field = field
		_reserve = reserve)
	_reserve_system.swap_made.connect(func(leaving: int, entering: int) -> void:
		var line: String = "%s esce, %s entra a %.1f s di run" % [_name_of(leaving), _name_of(entering), _run_clock]
		_swaps.append(line)
		_log("CAMBIO: " + line))
	_squad.monster_arrived.connect(func(monster: int, p: Vector2) -> void:
		_log("%s compare in campo (%.1f, %.1f) e corre al suo posto" % [_name_of(monster), p.x, p.y]))
	_squad.technique_launched.connect(_on_technique_launched)
	# Attacchi degli élite: l'area segnata, poi il colpo (preso o schivato).
	_elite_attacks.attack_telegraphed.connect(func(_attack: int, id: int, technique: TechniqueData, _s: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _z: float, seconds: float) -> void:
		_log("élite %d: %s segnato a terra per %.1f s" % [id, technique.display_name, seconds]))
	_elite_attacks.attack_landed.connect(func(_attack: int, id: int, technique: TechniqueData, _s: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _z: float, _c: Color, hit: bool) -> void:
		_log("élite %d: %s %s" % [id, technique.display_name, "ha preso il domatore" if hit else "a vuoto"]))
	# Vita dei mostri: colpi degli élite, bersagli, KO, rialzi.
	_elite_attacks.monster_targeted.connect(func(monster: int, _attack: int, active: bool) -> void:
		if active:
			_targeted_count += 1
			_log("élite: prende di mira %s (segno sopra la testa)" % _name_of(monster)))
	_health.monster_damaged.connect(_on_monster_damaged)
	_health.life_changed.connect(func(monster: int, life: float, max_life: float) -> void: _monster_life[monster] = [life, max_life])
	_health.monster_knocked_out.connect(_on_monster_knocked_out)
	_health.monster_revived.connect(_on_monster_revived)
	_health.monster_saved_itself.connect(func(monster: int) -> void:
		_self_saves.append("%s a %.1f s di run" % [_name_of(monster), _run_clock])
		_log("la medusa %s salva sé stessa e torna polipo" % _name_of(monster)))
	if _duel:
		_prepare_duel()
	_log("squadra %s, classe %s, livelli veloci %s, Focus ogni %.0f s, nemici %s, %s" % [
		", ".join(_squad_names), _class_name,
		("ogni %.1f s" % _fast_levels) if _fast_levels > 0.0 else "no", _focus_every,
		("almeno %d (F2)" % _crowd) if _crowd > 0 else "della run",
		"mortale" if _mortal else "immortale (solo in questa prova)"])
	_log("scelte: mosse d'inizio %s, carte %s, mosse proposte %s" % [
		"/".join(_start_moves) if not _start_moves.is_empty() else "smart", _card_mode, _learn_mode])
	if _pact:
		_log("patto acceso: offerta %s, lascia %s" % [
			str(_pact_offer) if _pact_offer > 0 else "a caso",
			("il mostro %d" % _pact_slot) if _pact_slot > 0 else "il livello più basso"])
	_play.call_deferred()


func _read_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--squad="):
			_squad_names = arg.trim_prefix("--squad=").to_lower().split(",", false)
		elif arg.begins_with("--class="):
			_class_name = arg.trim_prefix("--class=").to_lower()
		elif arg.begins_with("--look="):
			_look = arg.trim_prefix("--look=")
		elif arg.begins_with("--start-moves="):
			_start_moves = arg.trim_prefix("--start-moves=").to_lower().split("/", true)
		elif arg == "--fast-levels":
			_fast_levels = FAST_LEVEL_SECONDS
		elif arg.begins_with("--fast-levels="):
			_fast_levels = maxf(arg.trim_prefix("--fast-levels=").to_float(), 0.5)
		elif arg.begins_with("--focus-every="):
			_focus_every = maxf(arg.trim_prefix("--focus-every=").to_float(), 1.0)
		elif arg == "--rest":
			_rest = true
		elif arg.begins_with("--fruits="):
			var wrong: PackedStringArray = PackedStringArray()
			_meals = FruitTally.parse(arg.trim_prefix("--fruits=").to_lower(), wrong)
			if not wrong.is_empty():
				_refuse("; ".join(wrong))
		elif arg.begins_with("--downed="):
			_hunter_class = load("res://data/classes/cacciatore.tres")
			_hunter_class.downed_damage_bonus = arg.trim_prefix("--downed=").to_float()
		elif arg.begins_with("--burst="):
			_burst = maxi(arg.trim_prefix("--burst=").to_int(), 0)
		elif arg.begins_with("--crowd="):
			_crowd = maxi(arg.trim_prefix("--crowd=").to_int(), 0)
		elif arg == "--mortal":
			_mortal = true
		elif arg.begins_with("--seconds="):
			_seconds = maxf(arg.trim_prefix("--seconds=").to_float(), 1.0)
		elif arg == "--quit-at-end":
			_quit_at_end = true
		elif arg == "--pact":
			_pact = true
		elif arg.begins_with("--menus="):
			_menus = MenuRounds.new()
			for other: String in OS.get_cmdline_user_args():
				if other.begins_with("--shots="):
					_menus.shots = other.trim_prefix("--shots=")
			add_child(_menus)
			_menus.told.connect(_log)
			_menus.setup($Main, maxf(arg.trim_prefix("--menus=").to_float(), 5.0))
		elif arg == "--duel":
			_duel = true
		elif arg.begins_with("--duel-miss="):
			_duel_miss = maxi(arg.trim_prefix("--duel-miss=").to_int(), 0)
		elif arg.begins_with("--boss-at="):
			_boss_at = maxf(arg.trim_prefix("--boss-at=").to_float(), 1.0)
		elif arg.begins_with("--pact-offer="):
			_pact = true
			_pact_offer = clampi(arg.trim_prefix("--pact-offer=").to_int(), 0, 3)
		elif arg.begins_with("--learn="):
			_learn_mode = arg.trim_prefix("--learn=").to_lower()
		elif arg.begins_with("--cards="):
			_card_mode = arg.trim_prefix("--cards=").to_lower()
		elif arg.begins_with("--pact-slot="):
			_pact = true
			_pact_slot = clampi(arg.trim_prefix("--pact-slot=").to_int(), 0, 6)


func _process(delta: float) -> void:
	_elapsed += delta
	if _quit_at_end and (_elapsed >= _seconds \
			or (_run_over_at >= 0.0 and _elapsed >= _run_over_at + AFTER_RUN_SECONDS)):
		_finish()
		return
	if not _started or _run_over:
		return
	var running: bool = _sim_speed > 0.0 and not _focus_active
	if running:
		_watch_gauges(delta)
		_fruits.watch(delta, _enemy_count)
		_since_focus += delta
		if _fast_levels > 0.0:
			_fast_clock += delta
			if _fast_clock >= _fast_levels:
				_fast_clock -= _fast_levels
				_give_levels()
		if _boss_at > 0.0 and not _boss_pressed and not _busy and _run_clock >= _boss_at:
			_boss_pressed = true
			_log("F7: subito al boss a %.1f s di run" % _run_clock)
			_tap(KEY_F7)
		_crowd_clock += delta
		if _crowd > 0 and not _busy and _enemy_count < _crowd and _crowd_clock >= CROWD_EVERY:
			_crowd_clock = 0.0
			_crowd_presses += 1
			_tap(KEY_F2)
	_walk(delta, running and not _busy)


# --- La partita -----------------------------------------------------------------

func _play() -> void:
	await _wait(1.0)
	await _choose_squad()
	_started = true
	while not _run_over:
		await _wait(0.1)
		if _menus != null and not _busy and not _pact_open and _menus.is_due():
			_busy = true
			_release_moves()
			await _menus.go()
			_busy = false
		if _level_up_open or _evolution_open or _learning_open:
			await _handle_screens()
		elif _pact and _pact_prompt >= 0 and not _focus_active and _sim_speed > 0.0:
			await _make_pact()
		elif _pact_target() != -1:
			# Si va verso l'élite: niente Focus né All-Out (il patto in Focus
			# non si apre).
			continue
		elif _charge >= _charge_max and not _focus_active and _sim_speed > 0.0:
			_release_moves()
			await _key(KEY_Q)
		elif _since_focus >= _focus_every and _sim_speed > 0.0 and _can_queue_something():
			await _focus_round()


func _choose_squad() -> void:
	var roster: RosterData = _select.roster
	var picked: Array[int] = []
	for wanted: String in _squad_names:
		var index: int = _roster_index(roster, wanted.strip_edges())
		if index == -1:
			_refuse("il mostro '%s' non c'è nel roster (vuole il nome del file o quello che si legge)" % wanted)
			return
		elif not picked.has(index):
			picked.append(index)
	# Prima la classe: dice quanti mostri si scelgono.
	var class_index: int = 0 if _class_name.is_empty() else -1
	for c: int in roster.classes.size():
		var data: ClassData = roster.classes[c]
		if data.display_name.to_lower() == _class_name or data.resource_path.get_file().get_basename() == _class_name:
			class_index = c
	if class_index < 0:
		_refuse("la classe '%s' non c'è (cacciatore, specialista, stratega)" % _class_name)
		return
	if not _look.is_empty():
		_select._look = LookSamples.named(_look, _select.wardrobe)
	await _key([KEY_Z, KEY_X, KEY_C][class_index])
	var size: int = _select._field_size()
	picked = picked.slice(0, size)
	# Se ne mancano, i primi del roster.
	var k: int = 0
	while picked.size() < size and k < roster.monsters.size():
		if not picked.has(k):
			picked.append(k)
		k += 1
	for index: int in picked:
		_select.take(index)
		await _wait(0.35)
	await _wait(0.4)
	for m: int in picked.size():
		var spec: String = _start_moves[mini(m, _start_moves.size() - 1)] if not _start_moves.is_empty() else "smart"
		await _choose_start_moves(picked[m], spec.strip_edges())
	await _wait(0.8)
	var moves: PackedStringArray = PackedStringArray()
	for index: int in picked:
		var names: PackedStringArray = PackedStringArray()
		for move: TechniqueData in _select.moves_for(index):
			names.append(move.display_name)
		moves.append("%s: %s" % [roster.monsters[index].name_at(0), ", ".join(names)])
	await _key(KEY_ENTER)
	await _wait(0.4)
	await _key(KEY_ENTER)
	var chosen: PackedStringArray = PackedStringArray()
	for index: int in picked:
		chosen.append(roster.monsters[index].name_at(0))
	_log("scelti %s, classe %s" % [", ".join(chosen), roster.classes[class_index].display_name])
	_log("mosse d'inizio: %s" % "; ".join(moves))
	_serve_fruits()


# I frutti di --fruits, mangiati appena si comincia: quelli maturi due volte.
func _serve_fruits() -> void:
	for monster: int in _squad.monsters.size():
		var names: PackedStringArray = PackedStringArray()
		for eaten: FruitRecipe.Eaten in FruitTally.of(_meals, _squad.monsters[monster]):
			for time: int in 2 if eaten.ripe else 1:
				_squad.eat(monster, eaten.fruit)
			names.append(eaten.fruit.display_name + (" maturo" if eaten.ripe else ""))
		if not names.is_empty():
			_log("%s mangia %s" % [_name_of(monster), ", ".join(names)])


# Un nome sbagliato ferma tutto: ripiegando in silenzio si credeva di provare una squadra e se ne provava
# un'altra (successo il 2026-12-28).
func _refuse(why: String) -> void:
	printerr("[NO] AUTOPLAY FERMATO: %s" % why)
	get_tree().quit(1)


# Le mosse d'inizio del mostro index del roster, coi tasti della schermata:
# lo si guarda, poi Q E R F T Y per lasciare quelle che non servono e
# prendere quelle chieste. spec: "-" o vuoto = le prime (non tocca niente),
# "random" = a caso, "smart" = sensate (_smart_start_moves), altrimenti nomi
# uniti da "+".
func _choose_start_moves(index: int, spec: String) -> void:
	if spec == "" or spec == "-":
		return
	var choices: Array[TechniqueData] = _select.roster.monsters[index].start_move_choices()
	var wanted: Array[int] = []
	var count: int = _select.moves_for(index).size()
	if spec == "random":
		var order: Array[int] = []
		for c: int in choices.size():
			order.append(c)
		order.shuffle()
		for c: int in order:
			if wanted.size() < count:
				wanted.append(c)
	elif spec == "smart":
		wanted = _smart_start_moves(choices, count)
	else:
		for name: String in spec.split("+", false):
			var c: int = _move_index(choices, name.strip_edges())
			if c == -1:
				push_warning("Autoplay: mossa '%s' non trovata nel gruppo d'inizio di %s" % [name, _select.roster.monsters[index].name_at(0)])
			elif not wanted.has(c) and wanted.size() < count:
				wanted.append(c)
		if wanted.size() < count:
			push_warning("Autoplay: per %s servono %d mosse, restano le prime" % [_select.roster.monsters[index].name_at(0), count])
			return
	var keys: Array[Key] = MOVE_KEYS
	_select.look_at(index)
	await _wait(0.15)
	var now: Array[TechniqueData] = _select.moves_for(index)
	for c: int in mini(choices.size(), keys.size()):
		if now.has(choices[c]) and not wanted.has(c):
			await _key(keys[c])
			await _wait(0.15)
	for c: int in wanted:
		if c < keys.size() and not _select.moves_for(index).has(choices[c]):
			await _key(keys[c])
			await _wait(0.15)


# Le count mosse d'inizio sensate fra choices (indici): prima quelle che
# fanno danno o evocano, poi le altre; una forma di mira già presa vale meno
# (così non parte con due coni); a parità, a caso.
func _smart_start_moves(choices: Array[TechniqueData], count: int) -> Array[int]:
	var picked: Array[int] = []
	while picked.size() < count and picked.size() < choices.size():
		var best: int = -1
		var best_score: float = -INF
		for c: int in choices.size():
			if picked.has(c):
				continue
			var move: TechniqueData = choices[c]
			var score: float = randf() * 0.5
			if move.damage > 0.0 or move.damage_per_second > 0.0 or move.summon_count > 0:
				score += 2.0
			for other: int in picked:
				if choices[other].shape == move.shape:
					score -= 1.0
			if score > best_score:
				best_score = score
				best = c
		picked.append(best)
	return picked


# La mossa fra choices che si chiama name (nome scritto o nome del file).
func _move_index(choices: Array[TechniqueData], name: String) -> int:
	for c: int in choices.size():
		var move: TechniqueData = choices[c]
		if move.display_name.to_lower().replace(" ", "_") == name.replace(" ", "_") or move.resource_path.get_file().get_basename() == name:
			return c
	return -1


# Il mostro del roster che si chiama così (un suo stadio, o il nome del file).
func _roster_index(roster: RosterData, wanted: String) -> int:
	for k: int in roster.monsters.size():
		var data: MonsterData = roster.monsters[k]
		if data.resource_path.get_file().get_basename().begins_with(wanted):
			return k
		for stage: int in data.stages.size():
			if data.name_at(stage).to_lower() == wanted:
				return k
	return -1


# Carte del level-up ed evoluzione (strada, firma): un attimo a schermo, poi si
# sceglie. Prima, se c'è, la proposta delle mosse a livello (sta sopra).
func _handle_screens() -> void:
	_busy = true
	_release_moves()
	while _level_up_open or _evolution_open or _learning_open:
		if _learning_open:
			await _handle_learning()
		elif _evolution_open:
			await _wait(EVOLUTION_SHOW_SECONDS)
			if _evolution_open and not _learning_open and _evolution_screen.shown_page() in ["strada", "continua"]:
				await _pick_path()
				await _wait(0.4)
				# La firma coi posti pieni: quale mossa lascia il posto.
				while _evolution_open and _evolution_screen.shown_page() == "firma":
					var positions: PackedInt32Array = _evolution_screen.signature_choices()
					if positions.is_empty():
						break
					var pick: int = positions[randi() % positions.size()] if _learn_mode == "random" else _least_upgraded(_evolving_monster, _monster_moves(_evolving_monster), positions)
					await _wait(EVOLUTION_SHOW_SECONDS * 0.5)
					await _key(KEY_1 + pick)
					await _wait(0.4)
		elif _level_up_open:
			await _wait(CARD_SHOW_SECONDS)
			if _level_up_open and not _learning_open:
				await _pick_card()
		await _wait(0.2)
	_busy = false


# La carta del level-up, come dice --cards, e una riga nel pannello Output:
# quale carta, a chi, fra quali.
func _pick_card() -> void:
	var index: int = 0
	if not _offer.is_empty():
		match _card_mode:
			"random":
				index = randi() % _offer.size()
			"first":
				index = 0
			_:
				var best: float = -INF
				for k: int in _offer.size():
					var score: float = _card_score(_offer[k])
					if score > best:
						best = score
						index = k
	index = mini(index, maxi(_offer.size() - 1, 0))
	_expected_card = _offer[index] if index < _offer.size() else null
	await _key(KEY_1 + index)


# Una carta scelta (cards_resolved della progressione: quella vera, anche se
# il tasto non è stato premuto da _pick_card ma, per esempio, dal tasto di un
# mostro nel Focus proprio mentre si apriva il level-up): una riga e i conti.
func _on_cards_resolved(card: CardData, discarded: Array[CardData]) -> void:
	if card == null:
		return
	var how: String = _card_mode if card == _expected_card else "per sbaglio: un tasto del Focus mentre si apriva il level-up"
	_expected_card = null
	_cards_count += 1
	var others: PackedStringArray = PackedStringArray()
	for other: CardData in discarded:
		others.append(other.log_name())
	var kind: String = _card_kind_name(card)
	_card_kinds[kind] = int(_card_kinds.get(kind, 0)) + 1
	_log("carta (%s): %s [%s] (scartate: %s)" % [how, card.log_name(), kind, ", ".join(others)])
	if card.kind == CardData.Kind.UPGRADE:
		var who: String = card.monster_name
		if card.alteration != null:
			_alterations_taken.append("%s (%s)" % [card.display_name, who])
		else:
			_upgrades_taken.append("%s volta %d (%s)" % [card.display_name, card.upgrade_times, who])


# Quanto vale una carta con --cards=smart (più alto = prima).
func _card_score(card: CardData) -> float:
	var score: float = CARD_SCORE_OTHER
	match card.kind:
		CardData.Kind.UPGRADE:
			score = CARD_SCORE_ALTERATION if card.alteration != null else CARD_SCORE_UPGRADE
		CardData.Kind.NEW_MOVE:
			score = CARD_SCORE_NEW_MOVE_FREE if _free_slots(card.monster) > 0 else CARD_SCORE_NEW_MOVE_FULL
		CardData.Kind.LEVEL, CardData.Kind.TECHNIQUE:
			score = CARD_SCORE_LEVEL
		CardData.Kind.EXPERIENCE:
			score = CARD_SCORE_EXPERIENCE
		CardData.Kind.GEM:
			score = CARD_SCORE_UPGRADE
	if card.monster >= 0 and card.monster == _lowest_level_monster():
		score += CARD_SCORE_LOWEST_LEVEL
	return score + randf() * CARD_SCORE_JITTER


# Il genere della carta, in parole, per il pannello Output e il resoconto.
func _card_kind_name(card: CardData) -> String:
	match card.kind:
		CardData.Kind.UPGRADE:
			return "alterazione" if card.alteration != null else "potenziamento"
		CardData.Kind.NEW_MOVE:
			return "mossa nuova"
		CardData.Kind.LEVEL:
			return "livello"
		CardData.Kind.EXPERIENCE:
			return "esperienza"
		CardData.Kind.STAT:
			return "statistica"
		CardData.Kind.REACTION:
			return "reazione"
		CardData.Kind.TAMER:
			return "domatore"
		CardData.Kind.GEM:
			return "gemma"
	return "numero di una mossa"


# La strada dell'evoluzione, a caso (senza strade c'è solo "Continua"), e una riga.
func _pick_path() -> void:
	var cards: PackedStringArray = _evolution_screen.shown_cards()
	var index: int = randi() % maxi(cards.size() - 1, 1)
	# Il nome della strada: la prima riga della fascia che non è il tasto "[1]".
	var title: String = "?"
	if index + 1 < cards.size():
		for line: String in cards[index + 1].split(" | "):
			if not line.begins_with("["):
				title = line
				break
	_paths_taken.append("%s: %s" % [_name_of(_evolving_monster), title])
	_log("strada per %s: %s" % [_name_of(_evolving_monster), title])
	await _key(KEY_1 + index)


# Le proposte delle mosse a livello, una dopo l'altra: un attimo a schermo,
# poi la scelta di --learn coi tasti 1-3 (e 1-4 per la mossa da togliere).
func _handle_learning() -> void:
	while _learning_open:
		await _wait(LEARN_SHOW_SECONDS)
		if not _learning_open:
			break
		var choices: Array[bool] = _learn_screen.shown_choices()
		var positions: PackedInt32Array = _learn_screen.replaceable_positions()
		# La carta "mossa nuova" coi posti pieni apre subito la pagina
		# Sostituisci: si sceglie chi lascia il posto (con refuse si torna
		# indietro e si rifiuta).
		if _learn_screen.shown_page() == "sostituisci":
			if _learn_mode == "refuse" or _learn_mode == "space" or positions.is_empty():
				await _key(KEY_ESCAPE)
			else:
				await _key(KEY_1 + _replace_pick(positions))
			await _wait(0.4)
			continue
		var action: int = _learn_action(choices, positions)
		await _key(KEY_1 + action)
		await _wait(0.4)
		if action == 1 and _learning_open and _learn_screen.shown_page() == "sostituisci" and not positions.is_empty():
			await _key(KEY_1 + _replace_pick(positions))
			await _wait(0.4)


# Quale mossa lascia il posto (posizione nella pagina Sostituisci): a caso con
# --learn=random, la prima con learn e replace, se no quella con meno
# potenziamenti.
func _replace_pick(positions: PackedInt32Array) -> int:
	if _learn_mode == "random":
		return positions[randi() % positions.size()]
	if _learn_mode == "learn" or _learn_mode == "replace":
		return positions[0]
	return _least_upgraded(_offered_monster, _offered_moves, positions)


# Fra le posizioni positions delle mosse moves del mostro monster, quella con
# meno potenziamenti e alterazioni; a parità quella imparata prima (prima
# toglieva sempre la prima posizione: una mossa appena imparata lì, senza
# potenziamenti, veniva tolta alla proposta dopo nella stessa pausa).
func _least_upgraded(monster: int, moves: Array[TechniqueData], positions: PackedInt32Array) -> int:
	var best: int = positions[0]
	var fewest: int = 1 << 30
	var oldest: float = INF
	for position: int in positions:
		var taken: int = _upgrades_of_move(monster, moves[position]) if position < moves.size() else 0
		var since: float = _learned_at.get("%d:%s" % [monster, moves[position].resource_path], 0.0) if position < moves.size() and moves[position] != null else 0.0
		if taken < fewest or (taken == fewest and since < oldest):
			fewest = taken
			oldest = since
			best = position
	return best


# Quanti potenziamenti e alterazioni ha la mossa move del mostro monster.
func _upgrades_of_move(monster: int, move: TechniqueData) -> int:
	if move == null:
		return 0
	for slot: int in _techniques.size():
		if slot < _owner_slots.size() and _owner_slots[slot] == monster and _techniques[slot] != null \
				and _techniques[slot].source_file() == move.source_file() and slot < _upgrades.size():
			var total: int = 0
			for times: Variant in (_upgrades[slot] as Dictionary).values():
				total += int(times)
			return total
	return 0


# Le mosse di ogni mostro adesso, coi potenziamenti, per il resoconto.
func _moves_now() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for monster: int in _monster_count():
		var names: PackedStringArray = PackedStringArray()
		for slot: int in _slots_of(monster):
			var taken: int = _upgrades_of_move(monster, _techniques[slot])
			names.append(_techniques[slot].display_name + (" +%d" % taken if taken > 0 else ""))
		parts.append("%s: %s" % [_name_of(monster), ", ".join(names)])
	return "; ".join(parts)


# La chiave di una mossa di un mostro (il file, non la copia in campo).
func _move_key(monster: int, technique: TechniqueData) -> String:
	return "%d:%s" % [monster, technique.source_file().resource_path]


# Le mosse (i file) del mostro monster, nell'ordine dei suoi posti.
func _monster_moves(monster: int) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for slot: int in _slots_of(monster):
		list.append(_techniques[slot].source_file())
	return list


# Quante mosse può ancora imparare il mostro monster senza toglierne una.
func _free_slots(monster: int) -> int:
	if monster < 0 or _squad.config == null or _squad.config.move_slots <= 0:
		return 1
	return _squad.config.move_slots - _slots_of(monster).size()


# Il mostro col livello più basso (a parità il primo).
func _lowest_level_monster() -> int:
	var pick: int = 0
	for monster: int in _monster_count():
		if _monster_level.get(monster, 1) < _monster_level.get(pick, 1):
			pick = monster
	return pick


# Quale scelta fare (0 Impara, 1 Sostituisci, 2 Rifiuta) fra quelle possibili
# (choices: Impara e Sostituisci si possono fare?), secondo --learn.
func _learn_action(choices: Array[bool], positions: PackedInt32Array) -> int:
	var can_learn: bool = choices.size() > 0 and choices[0]
	var can_replace: bool = choices.size() > 1 and choices[1]
	match _learn_mode:
		"learn":
			return 0 if can_learn else (1 if can_replace else 2)
		"replace":
			return 1 if can_replace else (0 if can_learn else 2)
		"refuse":
			return 2
		"random":
			var options: Array[int] = [2]
			if can_learn:
				options.append(0)
			if can_replace:
				options.append(1)
			return options.pick_random()
		"space":
			return 0 if can_learn else 2
	# smart: impara se c'è posto; se no sostituisce la mossa con meno
	# potenziamenti, a meno che ne abbia già LEARN_KEEP_UPGRADES.
	if can_learn:
		return 0
	if can_replace and not positions.is_empty():
		var least: int = _least_upgraded(_offered_monster, _offered_moves, positions)
		if least >= _offered_moves.size() or _upgrades_of_move(_offered_monster, _offered_moves[least]) < LEARN_KEEP_UPGRADES:
			return 1
	return 2


# Un Focus: per ogni mostro la tecnica pronta più nuova, mirata sui nemici.
func _focus_round() -> void:
	_busy = true
	_release_moves()
	await _wait(0.1)
	await _key(KEY_SPACE)
	await _wait(STEP_SECONDS)
	if not _focus_active:
		_busy = false
		return
	_focus_count += 1
	_since_focus = 0.0
	_log("Focus n. %d aperto" % _focus_count)
	var queued: PackedStringArray = PackedStringArray()
	# Si parte ogni volta da un mostro diverso: col Focus che basta per una o
	# due tecniche, così tocca a tutti.
	await _maybe_swap()
	var count: int = _field.size()
	for step: int in count * (BURST_ROUNDS if _burst > 0 else 1):
		var place: int = (_focus_count - 1 + step) % count
		var monster: int = _field[place]
		if _level_up_open or _evolution_open or _learning_open:
			await _handle_screens()
			_busy = true
		if not _focus_active or (_burst == 0 and _focus < _time.config.focus_cost_per_technique):
			break
		if _burst > 0 and _queue.size() >= _burst_goal(_queue):
			break
		if _down.has(monster):
			if step < count:
				queued.append("%s: niente (a terra)" % _name_of(monster))
			continue
		if _rest and count > 2 and place == _focus_count % count:
			continue
		await _key(KEY_1 + place)
		await _wait(STEP_SECONDS)
		var shown: Dictionary = _wheel.shown()
		if shown["level"] != "techniques":
			continue
		var available: Array = shown["available"]
		var slots: PackedInt32Array = _slots_of(monster)
		var pick: int = -1
		var waiting: PackedStringArray = PackedStringArray()
		# Fra le pronte, quella messa in coda meno di recente (mai = prima; a
		# parità la più nuova): così col tempo si lanciano tutte, anche quella
		# nel primo posto.
		var oldest: float = INF
		for j: int in range(available.size() - 1, -1, -1):
			if not available[j] or j >= slots.size():
				continue
			var why: String = _not_now(_techniques[slots[j]])
			if why != "":
				waiting.append("%s %s" % [_techniques[slots[j]].display_name, why])
				continue
			var last: float = _last_queued.get(_move_key(monster, _techniques[slots[j]]), -1.0)
			if last < oldest:
				oldest = last
				pick = j
		if not waiting.is_empty():
			_skipped_risky += waiting.size()
		if pick == -1:
			# Ripassando per riempire la coda non si riscrive.
			if step < count:
				queued.append("%s: niente (%s)" % [_name_of(monster), ", ".join(shown["status"]) if waiting.is_empty() else "aspetta: " + ", ".join(waiting)])
			continue
		var slot: int = slots[pick]
		var technique: TechniqueData = _techniques[slot]
		var before: int = _queue.size()
		await _click(_wheel.sector_center(pick))
		await _wait(STEP_SECONDS)
		if _wheel.shown()["level"] != "aiming":
			# Le mosse senza mira vanno in coda col clic sulla riga.
			if _queue.size() > before:
				_queued_count += 1
				_last_queued[_move_key(monster, technique)] = _elapsed
				queued.append("%s: %s" % [_name_of(monster), technique.display_name])
			continue
		_aim_note = ""
		var aim: Vector2 = _aim_screen_point(slot)
		await _move_mouse(aim)
		await _wait(STEP_SECONDS)
		await _click(aim)
		await _wait(STEP_SECONDS)
		var preview: AimPreview = $Main/AimPreview
		if _queue.size() == before and preview.is_on_second():
			# Una mossa che vuole due punti (Hoist, chi è menato per il naso, il secondo occhio): il secondo poco più in là.
			aim += Vector2(150.0, 0.0) * (1.0 if aim.x < get_viewport().get_visible_rect().size.x * 0.5 else -1.0)
			await _move_mouse(aim)
			await _wait(STEP_SECONDS)
			await _click(aim)
			await _wait(STEP_SECONDS)
		if _queue.size() > before:
			_queued_count += 1
			_last_queued[_move_key(monster, technique)] = _elapsed
			queued.append("%s: %s%s" % [_name_of(monster), technique.display_name, " (%s)" % _aim_note if _aim_note != "" else ""])
		elif _wheel.shown()["level"] == "aiming":
			# Il clic non è arrivato alla mira: si torna indietro.
			queued.append("%s: %s, mira non confermata in %s%s" % [_name_of(monster), technique.display_name, aim, " (rifiutata: niente da prendere, o manca la riserva)" if preview._aims_at_nobody() else ""])
			var cover: PackedStringArray = ClickCover.over($Main, aim)
			if not cover.is_empty():
				_covered_clicks += 1
				if _covered_clicks == 1:
					_log("[NO] IL CLIC DELLA MIRA NON ARRIVA: lo copre %s" % ", ".join(cover))
			await _click(aim, MOUSE_BUTTON_RIGHT)
	if _focus_active:
		await _key(KEY_SPACE)
	_log("Focus n. %d chiuso: %s" % [_focus_count, ", ".join(queued) if not queued.is_empty() else "niente in coda"])
	_busy = false


# Il cambio con la riserva (tasto G), se si può: esce chi è a terra o ha meno
# vita, ed entra il più in forma della riserva. Se stanno tutti bene, un Focus
# ogni SWAP_EVERY si cambia lo stesso, a turno, così giocano tutti.
func _maybe_swap() -> void:
	var status: String = _wheel.shown()["swap"]
	if status == "" or not status.ends_with("Focus") or status.begins_with("serve"):
		return
	var out_place: int = 0
	for place: int in _field.size():
		if _fitness(_field[place]) < _fitness(_field[out_place]):
			out_place = place
	var in_row: int = 0
	for row: int in _reserve.size():
		if _fitness(_reserve[row]) > _fitness(_reserve[in_row]):
			in_row = row
	if _down.has(_reserve[in_row]):
		return
	if _fitness(_field[out_place]) > SWAP_LIFE or _fitness(_field[out_place]) >= _fitness(_reserve[in_row]):
		if _focus_count % SWAP_EVERY != 0:
			return
		out_place = _focus_count / SWAP_EVERY % _field.size()
	var entering: int = _reserve[in_row]
	await _key(KEY_1 + out_place)
	await _wait(STEP_SECONDS)
	await _key(KEY_G)
	await _wait(STEP_SECONDS)
	await _key(([KEY_Q, KEY_E, KEY_R, KEY_F] as Array[Key])[in_row])
	await _wait(STEP_SECONDS)
	if _field[out_place] != entering:
		_swap_refusals += 1
		_log("cambio provato ma %s non è entrato (%s)" % [_name_of(entering), _wheel.shown()["level"]])


# Quanto è in forma un mostro: 0 a terra, 1 vita piena.
func _fitness(monster: int) -> float:
	var life: Array = _monster_life.get(monster, [1.0, 1.0])
	return 0.0 if _down.has(monster) else float(life[0]) / maxf(float(life[1]), 1.0)


# Perché non lanciare adesso la mossa technique (vuoto = si può): le mosse
# che costano vita al domatore o gli fanno prendere più danno aspettano che
# abbia abbastanza vita; Ebb Tide (riavvolge il danno preso) aspetta che ne
# abbia preso da poco.
func _not_now(technique: TechniqueData) -> String:
	if (technique.tamer_damage_taken > 0.0 or technique.tamer_life_cost > 0.0) and _hp_fraction < RISKY_HP:
		return "(vita del domatore al %d%%)" % roundi(_hp_fraction * 100.0)
	if technique.effect == TechniqueData.Effect.REWIND and _elapsed - _last_damage > REWIND_WINDOW:
		return "(il domatore non ha preso danno da poco)"
	return ""


# C'è almeno una tecnica pronta e abbastanza Focus per pagarla?
func _can_queue_something() -> bool:
	var needed: float = _time.config.focus_cost_per_technique
	if _burst > 0:
		var goal: int = _burst_goal(PackedInt32Array(range(_techniques.size())))
		needed = needed * goal + _time.config.focus_cost_repeat * maxi(goal - _field.size(), 0)
		for slot: int in _gems.size():
			if _gems[slot] != null and _field.has(_owner_slots[slot]):
				needed += _gems[slot].focus_cost
		needed = minf(needed, _time.config.focus_max)
	if _focus < needed:
		return false
	for slot: int in _techniques.size():
		if slot >= _cooldowns.size() or _cooldowns[slot] <= 0.0:
			return true
	return false


# Con --burst, quante mosse mettere in coda: una in più se fra slots (mosse di
# chi è in campo) c'è Quarta corda.
func _burst_goal(slots: PackedInt32Array) -> int:
	for slot: int in slots:
		if slot < _gems.size() and _gems[slot] != null and _gems[slot].id == MoveGemData.Id.FOURTH and _field.has(_owner_slots[slot]):
			return _burst + 1
	return _burst


# Il punto dello schermo dove mirare la tecnica slot: il gruppo più fitto se
# è a tiro, altrimenti il nemico più vicino al mostro.
func _aim_screen_point(slot: int) -> Vector2:
	var technique: TechniqueData = _techniques[slot]
	var monster: int = _owner_slots[slot]
	var from: Vector2 = _positions[monster] if monster < _positions.size() else _tamer_pos
	# Il gruppo più fitto a schermo (può non esserci: NO_ENEMY, infinito).
	var target: Vector2 = _densest if _has_enemies and is_finite(_densest.x) else from + Vector2(3.0, 0.0)
	var reach: float = technique.attack_range + technique.radius
	var has_group: bool = _has_enemies and is_finite(_densest.x)
	if technique.shape == TechniqueData.Shape.NO_AIM:
		target = from
	elif technique.barrier_life > 0.0 and not technique.barrier_ring:
		# Rampart: il muro nasce di traverso alla mira, quindi si mira fra il
		# domatore e i nemici, un po' davanti a lui.
		target = _wall_point(technique, from)
		_aim_note = "muro fra il domatore e i nemici"
	elif technique.single_target and technique.max_hp_damage > 0.0 and _has_enemies and is_finite(_strongest.x) \
			and from.distance_to(_strongest) <= reach:
		# Wither toglie una parte della vita massima: sul più forte a schermo.
		target = _strongest
		_aim_note = "sul più forte a schermo"
	elif technique.summon_count > 0 and has_group and from.distance_to(_densest) > technique.attack_range \
			and from.distance_to(_densest) <= technique.attack_range + 2.0 * technique.radius:
		# Le evocazioni cacciano dentro il cerchio: verso il gruppo più fitto,
		# fin dove arriva la mira, così il cerchio lo prende almeno in parte.
		target = from + (_densest - from).normalized() * technique.attack_range
		_aim_note = "verso il gruppo più fitto, fin dove arriva"
	elif technique.summon_count > 0 and has_group and from.distance_to(_densest) <= technique.attack_range:
		_aim_note = "sul gruppo più fitto"
	elif from.distance_to(target) > reach:
		var nearest: Vector2 = _horde.nearest_enemy_position(from, maxf(reach, 6.0))
		if is_finite(nearest.x):
			target = nearest
	var camera: Camera3D = get_viewport().get_camera_3d()
	var on_screen: Vector2 = camera.unproject_position(Vector3(target.x, 0.0, target.y))
	if not on_screen.is_finite():
		on_screen = (AIM_SCREEN_MIN + AIM_SCREEN_MAX) * 0.5
	return on_screen.clamp(AIM_SCREEN_MIN, AIM_SCREEN_MAX)


# Dove mirare il muro di Rampart: sulla strada fra il domatore e i nemici (il
# gruppo più fitto, o il più vicino), a WALL_DISTANCE da lui (al massimo a
# metà strada), dentro la gittata del mostro.
func _wall_point(technique: TechniqueData, from: Vector2) -> Vector2:
	var threat: Vector2 = _densest if _has_enemies and is_finite(_densest.x) else Vector2(INF, INF)
	if not is_finite(threat.x):
		threat = _horde.nearest_enemy_position(_tamer_pos, maxf(technique.attack_range * 2.0, 12.0))
	if not is_finite(threat.x) or threat.distance_to(_tamer_pos) < 0.5:
		return from + Vector2(3.0, 0.0)
	var to_threat: Vector2 = threat - _tamer_pos
	var point: Vector2 = _tamer_pos + to_threat.normalized() * minf(WALL_DISTANCE, to_threat.length() * 0.5)
	if technique.attack_range > 0.0 and from.distance_to(point) > technique.attack_range:
		point = from + (point - from).normalized() * technique.attack_range
	return point


# --- Il patto ----------------------------------------------------------------------

# L'élite sconfitto verso cui andare (il più vicino senza patto), -1 = nessuno.
func _pact_target() -> int:
	if not _pact:
		return -1
	var best: int = -1
	var best_distance: float = INF
	for id: int in _defeated_bodies:
		if _pact_finished.has(id):
			continue
		var distance: float = (_defeated_bodies[id] as Vector2).distance_to(_tamer_pos)
		if distance < best_distance:
			best_distance = distance
			best = id
	return best


# Il domatore è vicino a un élite a terra: E, un'offerta, il mostro da lasciare.
func _make_pact() -> void:
	_busy = true
	_release_moves()
	var id: int = _pact_prompt
	var elite_name: String = _defeated_names.get(id, "élite %d" % id)
	_pact_offer_names = PackedStringArray()
	await _key(KEY_E)
	await _wait(STEP_SECONDS)
	if not _pact_open or _pact_offer_names.is_empty():
		_log("patto: E premuto vicino a %s ma la schermata non si è aperta" % elite_name)
		_busy = false
		return
	_pact_finished[id] = true
	# Con la pausa del patto possono arrivare prima le proposte delle mosse.
	if _learning_open:
		await _handle_learning()
	await _until_deal()
	await _wait(PACT_SHOW_SECONDS)
	var offer_index: int = _pact_offer - 1 if _pact_offer > 0 else randi() % _pact_offer_names.size()
	offer_index = clampi(offer_index, 0, _pact_offer_names.size() - 1)
	var offer_name: String = _pact_offer_names[offer_index]
	var shown: String = ", ".join(_pact_offer_names)
	await _key(KEY_1 + offer_index)
	await _until_deal()
	await _wait(PACT_SHOW_SECONDS)
	# Una creatura rara (brughiera): una passiva a caso fra tutte.
	if _pact_screen.shown_page() == "passive":
		await _key(KEY_1 + randi() % _pact_screen.choice_count())
		await _until_deal()
		await _wait(PACT_SHOW_SECONDS)
	# Con un posto in riserva si passa subito alle mosse: nessuno se ne va.
	var room: bool = _pact_screen.shown_page() == "mosse"
	var card: int = _pact_slot_choice()
	var slot: int = _monster_count() if room else (_field + _reserve)[card]
	var left_name: String = "nessuno" if room else _name_of(slot)
	var left_level: int = 0 if room else _monster_level.get(slot, 1)
	_pact_replaced = {}
	if not room:
		await _key(KEY_1 + card)
		await _wait(STEP_SECONDS)
	var recruit_moves: String = ""
	if _pact_screen.shown_page() == "mosse":
		recruit_moves = await _choose_recruit_moves(slot)
	if _pact_replaced.is_empty():
		_log("patto con %s: scelta fatta ma la squadra non è cambiata (schermata ancora aperta: %s)" % [elite_name, _pact_open])
		_busy = false
		return
	var arrived: MonsterData = _pact_replaced["data"]
	var passive: PassiveData = _pact_replaced["passive"]
	var record: Dictionary = {
		"run": _run_clock, "elite": elite_name, "offers": shown, "offer": offer_name,
		"slot": slot, "left": "%s liv. %d" % [left_name, left_level],
		"arrived": arrived.name_at(0), "level": _pact_replaced["level"],
		"passive": passive.display_name if passive != null else "nessuna",
		"kills": 0, "launched": 0, "xp_gained": false, "evolutions": PackedStringArray(),
		"replaced_later": false,
	}
	_pacts.append(record)
	_slot_pact[slot] = _pacts.size() - 1
	record["moves"] = recruit_moves
	_log("patto: offerta %s (fra %s), lasciato %s liv. %d, arriva %s liv. %d (passiva %s, mosse %s) da %s" % [
		offer_name, shown, left_name, left_level, record["arrived"], record["level"], record["passive"], recruit_moves if recruit_moves != "" else "-", elite_name])
	_busy = false


# La scena del patto: finché le scritte non ci sono un tasto la farebbe solo finire.
func _until_deal() -> void:
	for n: int in 600:
		if _pact_screen.is_ready_to_pick() or _pact_screen.shown_page() == "":
			return
		await get_tree().process_frame


# La pagina delle mosse del patto (M30): le 2 mosse d'inizio della creatura
# che arriva al posto del mostro dello slot. Le prime 2 (già scelte), o a caso
# coi tasti Q E R F se --start-moves dice "random" per quel posto; poi Invio.
# Restituisce i nomi delle mosse scelte.
func _choose_recruit_moves(slot: int) -> String:
	await _until_deal()
	await _wait(PACT_SHOW_SECONDS)
	var spec: String = _start_moves[mini(slot, _start_moves.size() - 1)].strip_edges() if not _start_moves.is_empty() else "-"
	if spec == "random":
		var choices: Array[TechniqueData] = _pact_screen.move_choices()
		var order: Array[int] = []
		for c: int in choices.size():
			order.append(c)
		order.shuffle()
		var wanted: Array[int] = order.slice(0, _pact_screen.move_pick_count())
		var keys: Array[Key] = MOVE_KEYS
		for c: int in mini(choices.size(), keys.size()):
			if _pact_screen.picked_moves().has(choices[c]) and not wanted.has(c):
				await _key(keys[c])
				await _wait(0.15)
		for c: int in wanted:
			if c < keys.size() and not _pact_screen.picked_moves().has(choices[c]):
				await _key(keys[c])
				await _wait(0.15)
		await _wait(STEP_SECONDS)
	var names: PackedStringArray = PackedStringArray()
	for move: TechniqueData in _pact_screen.picked_moves():
		names.append(move.display_name)
	await _key(KEY_ENTER)
	await _wait(STEP_SECONDS)
	return ", ".join(names)


# La carta del mostro da lasciare (prima il campo, poi la riserva): quella
# dell'opzione, o quella col livello più basso.
func _pact_slot_choice() -> int:
	var all: PackedInt32Array = _field + _reserve
	if _pact_slot > 0:
		return mini(_pact_slot - 1, all.size() - 1)
	var pick: int = 0
	for card: int in all.size():
		if _monster_level.get(all[card], 1) < _monster_level.get(all[pick], 1):
			pick = card
	return pick


func _on_pact_offers_shown(_elite_id: int, _kind: EnemyData, offers: Array[PactOfferData]) -> void:
	_pact_offer_names = PackedStringArray()
	for offer: PactOfferData in offers:
		_pact_offer_names.append(offer.display_name)


func _on_monster_replaced(monster: int, data: MonsterData, level: int, passive: PassiveData) -> void:
	_pact_replaced = {"monster": monster, "data": data, "level": level, "passive": passive}
	_monster_level[monster] = level
	# Se lo slot aveva già un reclutato, quello se n'è andato.
	if _slot_pact.has(monster):
		_pacts[_slot_pact[monster]]["replaced_later"] = true
		_slot_pact.erase(monster)


func _on_defeated_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, _h: PackedFloat32Array, _left: PackedFloat32Array, _total: PackedFloat32Array) -> void:
	_defeated_bodies.clear()
	for n: int in ids.size():
		_defeated_bodies[ids[n]] = positions[n]


func _on_elite_removed(id: int, _p: Vector2) -> void:
	_log("élite %d sparito" % id)
	if _pact and not _pact_finished.has(id):
		var line: String = "%s a %.1f s di run" % [_defeated_names.get(id, "élite %d" % id), _run_clock]
		_pact_missed.append(line)
		_log("patto mancato: %s è sparito prima che il domatore arrivasse" % line)
	_defeated_bodies.erase(id)
	_defeated_names.erase(id)
	_pact_finished.erase(id)


func _on_enemies_defeated_by(sources: PackedInt32Array, _t: Array[TechniqueData], _k: Array[EnemyData], _c: PackedByteArray, _causes: PackedByteArray, _p: PackedVector2Array) -> void:
	for source: int in sources:
		if _slot_pact.has(source):
			_pacts[_slot_pact[source]]["kills"] += 1


func _on_technique_launched(slot: int, _technique: TechniqueData, _o: Vector2, _a: Vector2, _b: Vector2) -> void:
	if slot < _owner_slots.size() and _slot_pact.has(_owner_slots[slot]):
		_pacts[_slot_pact[_owner_slots[slot]]]["launched"] += 1


# --- Il domatore ------------------------------------------------------------------

# Va verso il frammento più vicino, altrimenti gira piano attorno al centro.
func _walk(delta: float, can_move: bool) -> void:
	if not can_move:
		_release_moves()
		return
	var goal: Vector2 = Vector2.ZERO
	var best: float = PICKUP_REACH
	var found: bool = false
	var elite: int = _pact_target()
	if elite != -1:
		goal = _defeated_bodies[elite]
		best = 0.0
		found = true
	elif not _fallen_in_field().is_empty():
		# Un mostro a terra: il domatore gli va vicino e resta lì (rialzo).
		var fallen: int = _fallen_in_field()[0]
		if fallen < _positions.size():
			goal = _positions[fallen]
			best = 0.0
			found = true
	for item: Vector2 in _items:
		var d: float = item.distance_to(_tamer_pos)
		if d < best:
			best = d
			goal = item
			found = true
	if not found:
		_wander_angle += WANDER_SPEED * delta
		goal = Vector2(cos(_wander_angle), sin(_wander_angle)) * WANDER_RADIUS
	var to_goal: Vector2 = goal - _tamer_pos
	_hold_key(KEY_D, to_goal.x > 0.3)
	_hold_key(KEY_A, to_goal.x < -0.3)
	_hold_key(KEY_S, to_goal.y > 0.3)
	_hold_key(KEY_W, to_goal.y < -0.3)


# Chi è a terra in campo (in riserva non si può rialzare).
func _fallen_in_field() -> Array:
	return _down.keys().filter(func(monster: int) -> bool: return _field.has(monster))


func _hold_key(code: Key, pressed: bool) -> void:
	if _held.get(code, false) == pressed:
		return
	_held[code] = pressed
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _release_moves() -> void:
	for code: Key in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_hold_key(code, false)


# --- Segnali ------------------------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _on_threat_updated(has_enemies: bool, _nearest: Vector2, _sides: PackedInt32Array, strongest: Vector2, densest: Vector2) -> void:
	_has_enemies = has_enemies
	_densest = densest
	_strongest = strongest


# Solo in questa prova: sotto metà vita il domatore torna pieno, a meno che
# una medusa sia pronta a salvarlo (allora la si lascia fare).
func _on_hp_changed(hp: int, max_hp: int) -> void:
	_hp_fraction = float(hp) / float(maxi(max_hp, 1))
	if _mortal or not _started or hp <= 0 or _rescuer >= 0:
		return
	if float(hp) < float(max_hp) * HEAL_BELOW:
		_heals += 1
		_tamer.on_heal_requested.call_deferred(1.0)


func _on_monster_level_changed(monster: int, level: int, xp: float, _needed: float) -> void:
	if _monster_level.get(monster, 1) != level and _started:
		_log("%s al livello %d" % [_name_of(monster), level])
	# Il reclutato prende esperienza (o sale di livello)?
	if _slot_pact.has(monster):
		var record: Dictionary = _pacts[_slot_pact[monster]]
		if xp > 0.0 or level > int(record["level"]):
			record["xp_gained"] = true
	_monster_level[monster] = level


func _on_evolved(monster: int, stage: int, old_name: String, new_name: String, how: String) -> void:
	var line: String = "%s -> %s (stadio %d, %s)" % [old_name, new_name, stage + 1, how]
	_evolutions.append("%s a %.1f s" % [line, _elapsed])
	if _slot_pact.has(monster):
		var record: Dictionary = _pacts[_slot_pact[monster]]
		var done: PackedStringArray = record["evolutions"]
		done.append("%s -> %s" % [old_name, new_name])
		record["evolutions"] = done
	_log("EVOLUZIONE " + line)


func _on_tamer_saved(monster: int, stage: int, regrowth: float) -> void:
	var line: String = "%s salva il domatore e torna allo stadio %d (ricresce con il %d%% delle condizioni) a %.1f s di run" % [_name_of(monster), stage + 1, roundi(regrowth * 100.0), _run_clock]
	_saves.append(line)
	_log("SALVATAGGIO della medusa: " + line)


func _on_monster_damaged(monster: int, amount: float, matchup: int) -> void:
	_monster_hits[monster] = _monster_hits.get(monster, 0) + 1
	_monster_damage[monster] = _monster_damage.get(monster, 0.0) + amount
	var life: Array = _monster_life.get(monster, [0.0, 0.0])
	var how: String = " (debole)" if matchup > 0 else (" (resiste)" if matchup < 0 else "")
	_log("%s colpito da un élite: -%.0f%s, vita %.0f/%.0f" % [_name_of(monster), amount, how, life[0], life[1]])


func _on_monster_knocked_out(monster: int) -> void:
	_down[monster] = _elapsed
	_knockouts.append("%s a %.1f s di run" % [_name_of(monster), _run_clock])
	_log("%s A TERRA (KO); il domatore va a rialzarlo" % _name_of(monster))


func _on_monster_revived(monster: int, by_tamer: bool) -> void:
	var since: float = _elapsed - (_down.get(monster, _elapsed) as float)
	_down.erase(monster)
	if by_tamer:
		_revives_by_tamer += 1
	else:
		_revives_alone += 1
	_log("%s di nuovo in piedi (%s, dopo %.1f s reali)" % [_name_of(monster), "rialzato dal domatore" if by_tamer else "da solo", since])


func _on_move_learned(monster: int, move: TechniqueData, replaced: TechniqueData) -> void:
	_learned_at["%d:%s" % [monster, move.resource_path]] = _elapsed
	if replaced == null:
		_learned_count += 1
		_log("%s impara %s" % [_name_of(monster), move.display_name])
	else:
		_replaced_count += 1
		_log("%s impara %s al posto di %s" % [_name_of(monster), move.display_name, replaced.display_name])


func _on_all_out_hit() -> void:
	_all_out_count += 1
	_log("All-Out n. %d" % _all_out_count)


func _on_run_ended(survived: bool, elapsed: float) -> void:
	_run_over = true
	_run_over_at = _elapsed
	_release_moves()
	_log("run finita: %s a %.1f s di run" % ["sopravvissuto" if survived else "sconfitto", elapsed])


# Con --fast-levels: ogni mostro prende l'esperienza di un livello intero.
func _give_levels() -> void:
	for monster: int in _monster_count():
		_levels.add_xp(monster, _levels.needed_for(_levels.level_of(monster)))


# --- Aiuti --------------------------------------------------------------------------

func _monster_count() -> int:
	var count: int = 0
	for who: int in _owner_slots:
		count = maxi(count, who + 1)
	return count


func _slots_of(monster: int) -> PackedInt32Array:
	var slots: PackedInt32Array = PackedInt32Array()
	for slot: int in _owner_slots.size():
		if _owner_slots[slot] == monster:
			slots.append(slot)
	return slots


func _name_of(monster: int) -> String:
	return _names[monster] if monster < _names.size() else "mostro %d" % (monster + 1)


func _names_of(monsters: PackedInt32Array) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for monster: int in monsters:
		names.append("%s liv. %d" % [_name_of(monster), _monster_level.get(monster, 1)])
	return names


# --duel: il passaggio al duello crede che la partita sia la scena aperta (di
# norma, dentro questa prova, non parte); il bot del duello va alla radice,
# così resta vivo quando la scena cambia.
func _prepare_duel() -> void:
	_gate.owner = self
	if DuelGate.asked_boss() != null:
		_gate.on_boss_drawn(DuelGate.asked_boss())
	var bot: DuelAutoplayBot = DuelAutoplayBot.new()
	bot.name = "DuelAutoplayBot"
	bot.quit_at_end = _quit_at_end
	bot.miss_every = _duel_miss
	get_tree().root.add_child.call_deferred(bot)
	_gate.duel_announced.connect(func(seconds: float) -> void:
		_run_over = true
		_release_moves()
		_log("IL BOSS: annuncio di %.1f s, poi il duello (lo gioca il bot)" % seconds)
		_report())


func _finish() -> void:
	set_process(false)
	_report()
	get_tree().quit()


# Il resoconto della partita, nel pannello Output.
func _report() -> void:
	var levels: PackedStringArray = PackedStringArray()
	for monster: int in _monster_count():
		levels.append("%s liv. %d" % [_name_of(monster), _monster_level.get(monster, 1)])
	_log("FINE dopo %.1f s (run %.1f s): Focus %d, tecniche in coda %d, All-Out %d, carte %d, cure del domatore %d, F2 %d" % [
		_elapsed, _run_clock, _focus_count, _queued_count, _all_out_count, _cards_count, _heals, _crowd_presses])
	_log("MIRA  clic coperti da una schermata: %d sbagliati" % _covered_clicks)
	if _menus != null:
		_log(_menus.report())
	_log(_elite_watch.told())
	_log("mostri: %s" % ", ".join(levels))
	_log("evoluzioni: %s" % ("; ".join(_evolutions) if not _evolutions.is_empty() else "nessuna"))
	_log("mosse proposte: %d imparate, %d al posto di un'altra, %d rifiutate (--learn=%s)" % [_learned_count, _replaced_count, _refused_count, _learn_mode])
	var kinds: PackedStringArray = PackedStringArray()
	for kind: String in _card_kinds:
		kinds.append("%s %d" % [kind, _card_kinds[kind]])
	_log("carte (--cards=%s): %s" % [_card_mode, ", ".join(kinds) if not kinds.is_empty() else "nessuna"])
	_log("potenziamenti presi: %s" % ("; ".join(_upgrades_taken) if not _upgrades_taken.is_empty() else "nessuno"))
	_log("alterazioni prese: %s" % ("; ".join(_alterations_taken) if not _alterations_taken.is_empty() else "nessuna"))
	_log("strade dell'evoluzione: %s" % ("; ".join(_paths_taken) if not _paths_taken.is_empty() else "nessuna"))
	_log("mosse in campo: %s" % _moves_now())
	print("[autoplay] INCASTRI (nome: [volte, nemici presi]): %s" % _locked)
	_log(_fruits.report())
	for line: String in _links.report():
		_log(line)
	_log("RISERVE DELLE LINEE (secondi a ogni livello, da vuota a piena): %s" % _gauges_told())
	_log("salvataggi della medusa: %s" % ("; ".join(_saves) if not _saves.is_empty() else "nessuno"))
	var hits: PackedStringArray = PackedStringArray()
	for monster: int in _monster_count():
		var life: Array = _monster_life.get(monster, [0.0, 0.0])
		hits.append("%s %d colpi, %.0f di danno, vita ora %.0f/%.0f%s" % [_name_of(monster), _monster_hits.get(monster, 0),
				_monster_damage.get(monster, 0.0), life[0], life[1], " (A TERRA)" if _down.has(monster) else ""])
	_log("VITA DEI MOSTRI: %s; bersagli segnati %d" % ["; ".join(hits), _targeted_count])
	_log("KO: %s; rialzi: %d dal domatore, %d da soli; la medusa si salva da sola: %s" % [
		"; ".join(_knockouts) if not _knockouts.is_empty() else "nessuno", _revives_by_tamer, _revives_alone,
		"; ".join(_self_saves) if not _self_saves.is_empty() else "mai"])
	_log("RISERVA: in campo %s; in riserva %s; cambi %d%s%s" % [", ".join(_names_of(_field)), ", ".join(_names_of(_reserve)) if not _reserve.is_empty() else "nessuno",
		_swaps.size(), ", non riusciti %d" % _swap_refusals if _swap_refusals > 0 else "", ": " + "; ".join(_swaps) if not _swaps.is_empty() else ""])
	if _skipped_risky > 0:
		_log("mosse rimandate nel Focus (vita bassa o niente danno da riavvolgere): %d volte" % _skipped_risky)
	var goals: PackedStringArray = PackedStringArray()
	for monster: int in _monster_count():
		var text: String = _moves.goal_text(monster)
		goals.append("%s: %s" % [_name_of(monster), text if text != "" else "-"])
	_log("obiettivi delle mosse: %d raggiunti; prossimi: %s" % [_goals_reached, "; ".join(goals)])
	if _pact:
		_log("PATTI: %d fatti, %d mancati" % [_pacts.size(), _pact_missed.size()])
		for k: int in _pacts.size():
			var record: Dictionary = _pacts[k]
			var slot: int = record["slot"]
			var now: String = "poi sostituito da un altro patto" if record["replaced_later"] \
					else "ora %s liv. %d" % [_name_of(slot), _monster_level.get(slot, 1)]
			var evolutions: PackedStringArray = record["evolutions"]
			_log("patto %d a %.1f s di run, %s: offerte %s; scelta %s; lasciato %s; arriva %s liv. %d (passiva %s); dopo: %d nemici sconfitti, %d tecniche lanciate, esperienza %s, evoluzioni %s; %s" % [
				k + 1, record["run"], record["elite"], record["offers"], record["offer"], record["left"],
				record["arrived"], record["level"], record["passive"], record["kills"], record["launched"],
				"sì" if record["xp_gained"] else "no",
				", ".join(evolutions) if not evolutions.is_empty() else "nessuna", now])
		for line: String in _pact_missed:
			_log("patto mancato: %s" % line)
	# Il registro di playtest fin qui (la run non è finita: non si salva). Se
	# la run è finita, il registro ha già scritto il suo riepilogo.
	var playtest: PlaytestLog = get_node_or_null("Main/PlaytestLog") as PlaytestLog
	if playtest != null and not _run_over:
		print("[autoplay] REGISTRO DI PLAYTEST (fin qui):\n" + playtest.report_so_far())


# Quanto tempo la riserva di ogni mostro in piedi (calma, fiato, trofei...) passa a ogni livello.
func _watch_gauges(delta: float) -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = _squad._gauges.of(m)
		if gauge == null or not _squad._stands(m):
			continue
		var step: float = maxf(_squad._gauges.maximum(m) / 5.0, 1.0)
		var spent: Dictionary = _gauge_seconds.get_or_add(m, {})
		var level: int = floori(_squad._gauges.value(m) / step + 0.001)
		spent[level] = (spent.get(level, 0.0) as float) + delta


func _gauges_told() -> String:
	var lines: PackedStringArray = PackedStringArray()
	for m: int in _gauge_seconds:
		var parts: PackedStringArray = PackedStringArray()
		for level: int in 6:
			parts.append("%.0f" % ((_gauge_seconds[m] as Dictionary).get(level, 0.0) as float))
		lines.append("%s %s" % [_name_of(m), " ".join(parts)])
	return "; ".join(lines) if not lines.is_empty() else "nessuna"


func _log(text: String) -> void:
	print("[autoplay %.1f s] %s" % [_elapsed, text])


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


# Un tasto premuto e lasciato subito, senza aspettare (si può usare in _process).
func _tap(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)


func _move_mouse(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	await _frames(1)


func _click(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await _move_mouse(at)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)
		await _frames(2)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
