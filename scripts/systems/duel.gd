class_name DuelSystem
extends Node
## Il duello a turni col boss (docs/PIANO_BOSS.md): tiene le regole e
## l'orologio, non disegna niente. Le viste (DuelStage, DuelHud) lo ascoltano
## dai segnali e gli mandano le scelte del giocatore.
## Un giro: il turno del giocatore (i mostri agiscono uno alla volta: attacco
## base gratis oppure una mossa che costa Focus), poi il turno del boss (una
## serie di attacchi sul domatore, ogni colpo da schivare o parare a tempo).
## Regole degli elementi (passo D2): le mosse sulla debolezza riempiono lo
## Squilibrio e a barra piena il boss va a terra; ogni colpo lascia il segno
## del suo elemento e una mossa di un altro elemento fa scattare la reazione;
## chi para tutti i colpi di un attacco contrattacca; l'All-Out a carica piena.
## Vita dei mostri (passo V9): i mostri hanno vita e difese anche qui. Un
## attacco del boss su monster_target_every va sul mostro che gli ha fatto più
## danno (lo si schiva o para come per il domatore); il danno tiene conto di
## debolezze, resistenze e Difesa o Difesa magica. Un mostro KO resta KO e
## salta i suoi turni; tutti KO = sconfitta.
## Versioni delle mosse (docs/MOSSE_DUELLO.md): ogni mossa ha la sua versione
## da duello; i conti e gli effetti sono in DuelMoves, gli stati del boss in
## DuelStates, i contatori delle linee in DuelLines. Qui restano turni,
## orologio, attacchi del boss e vita di tutti.
## Interventi (docs/PIANO_INTERVENTI.md, config.interventions): nel suo turno il
## boss annuncia un attacco e aspetta; un mostro interviene con una sua mossa
## (DuelInterventions tiene i conti), senza niente da premere a tempo: neanche per
## l'attacco speciale e per il colpo mortale sul domatore (Davide, 2026-12-29).
## Ordini del domatore (docs/PIANO_ORDINI_DOMATORE.md, config.orders): nel turno
## del giocatore anche il domatore si può scegliere, e dà un ordine per giro
## (DuelOrders). Nei segnali il suo numero è quello dopo l'ultimo mostro.
## Azioni (docs/PIANO_CLASSI.md, sezione 2, config.actions_per_round): a round ce
## ne sono 3, una per ogni mostro che agisce e una per l'ordine. L'All-Out non
## ne costa e non chiude il turno. Il conto sta qui (_actions_left).
## L'orologio va col tempo vero: non usa il sistema Tempo della partita né
## Engine.time_scale.

enum Side { PLAYER, BOSS }
## Com'è andato un colpo del boss.
## BLOCKED: sarebbe andato a segno, ma lo scudo l'ha annullato.
## SELF (vita dei mostri, V10): il boss confuso ha colpito sé stesso.
## LOST: un intervento gli ha fatto perdere quel colpo.
enum Defense { PARRIED, DODGED, TAKEN, BLOCKED, SELF, LOST }

## TARGETING (V10): una mossa di Difesa aspetta il bersaglio (domatore o mostro).
## STARTING: inizio del turno del giocatore, scoppi in attesa e colpi che tornano.
## WAITING (regia, passo G2): si aspetta che la scena finisca, poi _after_scene.
## INTERVENING: il boss ha annunciato l'attacco e aspetta chi interviene.
## ORDERING: come CHOOSING, ma è scelto il domatore e le voci sono gli ordini.
enum _State { IDLE, CHOOSING, ACTING, BOSS_ATTACK, BOSS_GAP, ENDED, TARGETING, STARTING, WAITING, INTERVENING, ORDERING, COVERING }
## Lo stato di un colpo del boss: PENDING = si può ancora giocare; SPENT = il
## giocatore ha premuto fuori tempo, all'impatto fa danno; DONE = concluso.
enum _Hit { PENDING, SPENT, DONE }

## La nota di una mossa che riposa (l'interfaccia la riconosce).
## Nel mirino ci sono tutti: il prossimo attacco è una spazzata, o pugni a caso.
const THREAT_ALL: int = 100
## Non si sa: il prossimo attacco arriva al buio.
const THREAT_UNKNOWN: int = 101
const REST_NOTE: String = "riposa: torna al prossimo giro"
const BASE_ATTACK_NAME: String = "Attacco base"
## A chi serve una voce (choice_aims_offered), se non è un bersaglio solo.
const AIM_BOSS: int = -1
const AIM_SQUAD: int = -2
## In who_can_act_changed: non ha agito, ma le azioni del round sono finite.
const NO_ACTIONS: int = 2
## In who_can_act_changed: si è rialzato in questo giro, e agisce dal prossimo.
const RISEN: int = 3
## In who_can_act_changed: dorme (Dormiglione); un compagno si è preso tutto il giro (Assolo).
const ASLEEP: int = 4
const SHUT_OUT: int = 5
## In who_can_act_changed: riposa per tutto il giro (il prezzo di Ritorno).
const TIRED: int = 6

@export var config: DuelConfig
@export var chart: TypeChart
@export var boss: BossData
## I numeri dell'All-Out, gli stessi della partita.
@export var all_out: AllOutConfig
## Regia (passo G2): se la scena si dichiara occupata, il duello la aspetta.
## Le prove che fanno scorrere l'orologio a mano lo spengono.
@export var waits_for_scene: bool = true

## Il duello è partito (o ripartito).
signal duel_started(setup: DuelSetup, boss: BossData)
## Di chi è il turno; round parte da 1.
signal turn_changed(side: Side, round: int)
## Tocca al mostro fighter: le sue voci. La voce 0 è l'attacco base, le altre
## le sue mosse. matchups: più di zero = debolezza del boss, meno = resiste.
## affordable: 1 se la voce si può usare (il Focus basta e non sarebbe
## sprecata: uno scudo con lo scudo già attivo, una cura a vita piena). reactions: il nome della reazione che la
## voce farebbe scattare adesso, o vuoto. notes: cosa fa in più la voce per
## la sua famiglia ("3 colpi", "frastorna il boss"...), o vuoto.
signal choices_offered(fighter: int, names: PackedStringArray, elements: Array[TypeData], costs: PackedFloat32Array, damages: PackedInt32Array, matchups: PackedInt32Array, affordable: PackedByteArray, reactions: PackedStringArray, notes: PackedStringArray)
## Il mostro fighter ha colpito il boss con la voce choice.
signal action_resolved(fighter: int, choice: int, element: TypeData, damage: int, matchup: int)
## Su chi va lo scudo, la cura o la protezione che sta per partire (0 = il
## domatore, i+1 = il mostro i). Arriva subito prima di action_confirmed.
signal support_aimed(target: int)
## Regia (G2): il mostro fighter ha scelto la voce choice e l'ha pagata; il
## colpo parte appena la scena è libera (subito, se nessuno si dichiara occupato).
signal action_confirmed(fighter: int, choice: int, element: TypeData, hits_boss: bool)
## Subito prima di action_confirmed di un attacco base: com'è coi frutti mangiati (null = nessuno).
signal base_look_told(fighter: int, look: FruitRecipe)
## Regia (G4): parte da solo un gruppo di effetti (creature, bruciatura, mosse
## che restano; colpi che tornano e cure): si vedono insieme, poi si va avanti.
signal lone_moment_started
## Regia: sul boss sta per cadere il fulmine del Parafulmine; il danno arriva appena la
## scena è libera, con boss_state_damage.
signal bolt_incoming(element: TypeData)
## Regia (G4): sta per scoppiare la mossa lanciata un giro fa dal mostro
## fighter; il colpo arriva appena la scena è libera, con action_resolved.
signal burst_incoming(fighter: int, choice: int, element: TypeData)
## Regia: il boss si muove e sta per finire nelle trappole di queste mosse;
## scattano appena la scena è libera, con boss_state_damage.
signal traps_incoming(moves: Array[TechniqueData])
## Regia: queste mosse, lanciate prima, stanno per colpire di nuovo il boss
## (creature, mosse che restano, colpi che tornano); i numeri arrivano appena la
## scena è libera, con boss_state_damage e linger_ticked. growths dice di
## quanti gradi è cresciuta ognuna (0 = non cresce).
signal strikes_incoming(moves: Array[TechniqueData], growths: PackedInt32Array)
## Regia: la mossa appena confermata riapre le ferite (Rend): anche queste mosse,
## che restano sul boss, colpiscono insieme a lei. growths come sopra.
signal wounds_incoming(moves: Array[TechniqueData], growths: PackedInt32Array)
## Regia: una mossa già in campo tocca il boss fuori dal suo lancio (triboli,
## risposte, colpi che tornano senza danno); il danno, se c'è, arriva subito dopo.
signal move_struck(move: TechniqueData)
## Il colpo appena risolto era una Raffica: quanti colpi e quanto ognuno.
signal flurry_resolved(hits: int, damage_each: int)
## Il mostro fighter ha usato una mossa che non colpisce (Difesa o
## Potenziamento); family è la sua DuelConfig.Family.
signal support_resolved(fighter: int, choice: int, family: int)
## Il domatore è stato curato di amount.
signal tamer_healed(amount: int)
## Il domatore ha (o non ha più) lo scudo che annulla un colpo.
signal shield_changed(active: bool)
## La squadra è (o non è più) potenziata.
signal boost_changed(active: bool)
## Quante mosse "che restano" ha addosso il boss.
signal linger_changed(count: int)
## Una mossa che resta ha fatto danno all'inizio del turno del boss (move è
## vuota per la famiglia "Resta" di prima delle versioni da duello).
signal linger_ticked(damage: int, element: TypeData, move: TechniqueData)
## Sotto metà vita (low_hp_fraction), all'inizio del suo turno: da adesso fa
## attacks attacchi a turno. Una volta sola per duello.
signal boss_enraged(attacks: int)
## La vena del sonno spezzata (mappa delle zone): salta il primo turno in cui attaccherebbe.
signal boss_slept
## È in piedi con dei colpi di Squilibrio già presi (le roccaforti liberate).
signal boss_shaken(notches: int)
## La regola del boss (DuelBossRule): come sta, in una o due righe (element = l'enigma, o
## null); quando succede qualcosa; un mostro colpito dall'attacco che prende tutti.
signal boss_rule_changed(notes: PackedStringArray, element: TypeData)
signal boss_rule_worked(event: int, text: String, element: TypeData)
## Il buio: prima che si spenga la luna guarda ognuno di loro (0 = domatore, i+1 = mostro i), seconds.x
## secondi a testa e seconds.y chi sta per colpire: è l'unico indizio, e la schermata non deve scrivere chi è.
signal gaze_told(over: PackedInt32Array, prey: int, seconds: Vector2)
## È buio: il boss ha puntato qualcuno, e finché si sceglie non si sa chi. Arriva al posto di
## boss_target_changed, che viene quando la luce torna (false): allora guess dice se chi si è coperto era
## quello giusto (1), un altro (0), o se non si è coperto nessuno (-1).
signal darkness_changed(on: bool, guess: int)
## La seconda scelta al buio: con la mossa choice di fighter, chi si copre? La risposta arriva da on_action_chosen.
signal covers_offered(fighter: int, choice: int, rows: Array[DuelInterventions.Row])
signal fighter_swept(fighter: int, damage: int)
## Lo stesso colpo parte anche verso questi mostri, e arriva fra seconds secondi.
signal sweep_launched(fighters: PackedInt32Array, seconds: float)
signal boss_hp_changed(hp: int, max_hp: int)
signal tamer_hp_changed(hp: int, max_hp: int)
signal focus_changed(focus: float, maximum: float)
## Il boss comincia un attacco; index = quale attacco del turno, da 0.
signal boss_attack_started(attack: BossAttackData, index: int)
## Regia (G2): il boss si prepara. Arriva dopo boss_target_changed; l'attacco
## parte appena la scena è libera.
signal boss_preparing(attack: BossAttackData, index: int)
## Regia (G2): tutti i colpi dell'attacco sono conclusi.
signal boss_attack_finished
## Regia (G2): quanto corre il duello fuori dagli attacchi (1 = normale; più
## veloce con Invio tenuto). Durante un attacco del boss è sempre 1.
signal pace_changed(speed: float)
## L'anello del colpo hit dell'attacco in corso compare: al colpo mancano
## seconds secondi (veri).
signal hit_incoming(hit: int, seconds: float, color: Color)
## Il giocatore ha premuto fuori tempo sul colpo hit: quel colpo è sprecato e
## andrà a segno.
signal hit_wasted(hit: int)
## Com'è andato il colpo hit, e quanto danno ha fatto al domatore.
signal hit_resolved(hit: int, result: Defense, damage: int)
## La barra dello Squilibrio del boss: le tacche piene, e il pezzo riempito di quella dopo
## (0-1; arriva sempre prima di stagger_changed).
signal stagger_part_changed(part: float)
signal stagger_changed(hits: int, maximum: int)
## Il boss va a terra (true) o si rialza (false).
signal boss_downed(down: bool)
## Il segno che il boss ha addosso (null = nessuno).
signal mark_changed(element: TypeData)
## Quante reazioni fa ancora il segno che c'è (Ripple: 2).
signal mark_depth_changed(uses: int)
## Il segno che sta insieme all'altro (Doppia traccia; null = non c'è).
signal second_mark_changed(element: TypeData)
## È scattata una reazione: quanto danno ha fatto e che effetto lascia
## (DuelReactionRule.Effect).
signal reaction_triggered(reaction: ReactionData, damage: int, effect: int)
## Una reazione fa la sua cosa: text la dice in parole ("" = niente da dire). again = era già
## in campo, o aspettava, e adesso colpisce.
signal reaction_worked(data: DuelReactionData, text: String, again: bool)
## Gli stati del boss: vulnerabile, turni di bruciatura che restano, frastornato.
signal boss_status_changed(vulnerable: bool, burn_turns: int, dazed: bool)
## La bruciatura ha fatto danno all'inizio del turno del boss.
signal burn_ticked(damage: int)
## Parati tutti i colpi di un attacco: il mostro fighter contrattacca.
## Attacco parato tutto: il mostro fighter parte per il contrattacco (i numeri
## arrivano con counter_resolved, quando la scena l'ha mostrato).
signal counter_incoming(fighter: int, element: TypeData)
signal counter_resolved(fighter: int, element: TypeData, damage: int, matchup: int)
## La squadra parte per l'All-Out: i numeri arrivano con all_out_resolved, quando
## la scena l'ha mostrata.
signal all_out_incoming
signal all_out_changed(charge: float, maximum: float)
## La squadra ha lanciato l'All-Out.
signal all_out_resolved(damage: int)
## Il duello è deciso: parte la scena finale. Il risultato arriva con duel_ended,
## quando è finita.
signal duel_ending(won: bool)
signal duel_ended(won: bool)
## Vita dei mostri (V9): la vita del mostro fighter è cambiata.
signal fighter_life_changed(fighter: int, life: float, max_life: float)
## Il mostro fighter è KO: resta a terra e salta i suoi turni.
signal fighter_knocked_out(fighter: int)
## Il bersaglio dell'attacco che sta per partire: un mostro, o -1 = il domatore.
## Arriva prima di boss_attack_started.
signal boss_target_changed(fighter: int)
## Vita dei mostri (V10): una mossa di Difesa del mostro fighter aspetta il
## bersaglio. names: "Domatore", poi i mostri, poi "Indietro" (l'ultima voce
## annulla e torna alla lista delle mosse); usable: 1 se lì serve.
signal support_targets_offered(fighter: int, choice: int, names: PackedStringArray, usable: PackedByteArray)
## Una cura ha rialzato il mostro fighter, che era KO.
signal fighter_revived(fighter: int)
## Il mostro fighter ha (o non ha più) lo scudo che annulla un colpo.
signal fighter_shield_changed(fighter: int, active: bool)
## Gli stati degli elementi addosso al boss, in parole (per l'interfaccia).
signal boss_states_changed(names: PackedStringArray)
## Uno stato ha fatto danno al boss (kind: "bruciatura", "scarica", "si colpisce").
signal boss_state_damage(kind: String, damage: int)
## Il boss stordito o terrorizzato salta un attacco.
signal boss_attack_skipped
## La medusa pronta si è salvata (saved_tamer falso) o ha salvato il domatore:
## è tornata allo stadio 1 (fighter_stage_changed).
signal fighter_saved(fighter: int, saved_tamer: bool)
signal fighter_stage_changed(fighter: int, stage: int)
## Chi può ancora agire in questo turno (1 = sì, 0 = no, NO_ACTIONS = no perché
## le azioni sono finite) e chi è scelto adesso. Con gli ordini c'è una voce in
## più, l'ultima: il domatore, che contando le azioni si può sempre scegliere.
signal who_can_act_changed(can_act: PackedByteArray, current: int)
## Quante azioni restano in questo round, su quante (total 0 = non si contano).
signal actions_changed(left: int, total: int)
## Tocca al domatore: gli ordini che può dare, ognuno dice cosa succederà.
signal orders_offered(rows: Array[DuelOrders.Row])
## Il domatore dà un ordine (target: solo per Soccorri, i+1 = il mostro i).
## L'All-Out ha il suo segnale, all_out_incoming.
## Un cimelio ha appena cambiato qualcosa, e cosa (mappa delle zone).
signal relic_worked(relic: RelicData, text: String)
## L'attacco base di fighter ha lasciato uno stato per via di un frutto (DuelFruits). I danni dei
## frutti arrivano con boss_state_damage, col loro nome.
signal fruit_worked(fighter: int, fruit: FruitData, text: String)
## Quello che gli attacchi base coi frutti hanno lasciato sul campo, a ogni cambio.
signal fruits_left_changed(left: Array[DuelFruits.Mark])
## Queste stanno per colpire da sole (il colpo che torna, le pozze): i numeri arrivano quando la
## scena ha finito, come con strikes_incoming.
signal fruit_incoming(marks: Array[DuelFruits.Mark])
## Una di loro ha colpito: subito prima di boss_state_damage.
signal fruit_struck(mark: DuelFruits.Mark)
## La passiva del mostro fighter ha appena cambiato qualcosa, e cosa (DuelPassives).
signal passive_worked(fighter: int, passive: PassiveData, text: String)
## Per ogni voce, le reazioni che farebbe: [nome, cosa succede, prezzo], una dopo l'altra.
signal choice_reactions_offered(cards: Array[PackedStringArray])
## Un incastro fra uno stato del boss e il tipo di una mossa è appena scattato (DuelInterlocks).
signal interlock_worked(lock: InterlockData)
## Cosa chiede la sfinge in questo giro (vuoto = niente, o già risolto), e un enigma risolto
## coi suoi sigilli.
signal riddles_changed(fighter: int, asks: Array[RiddleAsk])
signal riddle_solved(fighter: int, seals: int)
## I cartellini delle passive: bersaglio (0 = il domatore, i+1 = il mostro i) -> parola.
signal passive_tags_changed(tags: Dictionary[int, String])
## La riserva del duello, com'è adesso (non arriva se è vuota).
signal bench_changed(seats: Array[DuelBench.Seat])
## Regia: per l'ordine che sta per arrivare (order_given) esce il mostro slot ed entra
## comer, allo stadio stage.
signal swap_incoming(slot: int, comer: DuelFighter, stage: int)
## Il cambio è fatto: al posto slot c'è comer. Subito dopo arrivano la sua vita e le sue tacche.
signal fighter_swapped(slot: int, comer: DuelFighter, stage: int)
## Regia: chi ha appena agito esce da solo, senza ordine (Hit and Run). Chi entra l'ha detto
## swap_incoming; fighter_swapped arriva quando la scena finisce.
signal swap_played
signal order_given(order: DuelOrderData, target: int, element: TypeData)
## La scritta dell'ordine che aspetta la sua mossa ("" = nessuno).
signal order_active_changed(text: String)
## Per ogni voce che sta per essere offerta (arriva prima di choices_offered):
## cosa le dà l'ordine attivo ("" = niente).
signal choice_boosts_offered(texts: PackedStringArray)
## Prima di choices_offered: per ogni voce lo stato comune che lascia (chi
## prepara) o che vuole (chi chiude); null = nessuno.
signal choice_openings_offered(openings: Array[DuelOpeningData])
## Come ogni mostro ha lasciato il boss in questo round (null = non ha preparato).
signal preparations_changed(openings: Array[DuelOpeningData])
## A chi serve ogni voce che sta per essere offerta, mosse o bersagli (arriva prima
## di choices_offered e di support_targets_offered): AIM_BOSS, AIM_SQUAD, o un
## bersaglio (0 = il domatore, i+1 = il mostro i). La scena ci porta la camera.
signal choice_aims_offered(aims: PackedInt32Array)
## Per ogni voce che sta per essere offerta (arriva prima di choices_offered):
## il ruolo (DuelMoveData.Role, -1 = nessuno) e 1 se la riga si accende.
signal choice_marks_offered(roles: PackedInt32Array, closes: PackedByteArray)
## Le tacche della meccanica del mostro fighter.
signal fighter_line_changed(fighter: int, line_name: String, value: int, maximum: int)
## Le cose in attesa sul boss e in campo, in parole.
signal waiting_changed(texts: PackedStringArray)
## La mossa choice ha chiuso (la sua condizione era vera); text dice cosa ha fatto.
signal move_closed(fighter: int, choice: int, text: String)
## Quanta vita hanno le barriere, in tutto (0 = nessuna).
signal barrier_changed(amount: int)
## Il mostro fighter è andato sottoterra (true) o ne è uscito.
signal fighter_dug(fighter: int, under: bool)
## Interventi: il boss aspetta. Le voci del mostro fighter: la prima è "incassa",
## poi una per mossa; ognuna dice già come finirà.
signal interventions_offered(fighter: int, rows: Array[DuelInterventions.Row])
## Chi può intervenire su questo attacco (1 = sì), chi l'ha già fatto in questo
## turno del boss, e chi è scelto adesso (-1 = nessuno).
signal interveners_changed(can: PackedByteArray, done: PackedByteArray, current: int)
## A che forza aiuta ogni mostro in questo turno del boss (1 = piena, meno = ha già
## agito nel round), prima della scelta. Non parte se la guardia è spenta.
signal help_strength_changed(factors: PackedFloat32Array)
## Chi rientra dopo un round fermo: il danno in più di ogni mostro (0 = niente).
signal returning_changed(bonuses: PackedFloat32Array)
## Quanto danno in più fanno i mostri col boss a terra, per la classe (0 = niente).
signal downed_bonus_changed(bonus: float)
## Deciso: interviene fighter con la mossa choice (-1 e 0 = si incassa), per il
## bersaglio target (0 = domatore, i+1 = mostro i). style: DuelIntervention.Style.
signal intervention_confirmed(fighter: int, choice: int, style: int, element: TypeData, target: int)
## Subito dopo boss_target_changed: chi prenderà i colpi (DuelBlows.Spread) e, se sono a caso, chi prende
## ognuno. Arriva di nuovo se qualcuno si mette in mezzo.
signal blows_told(spread: int, targets: PackedInt32Array)
## Il colpo che sta per arrivare è su target (solo se ognuno ha il suo).
signal hit_turned(target: int)
## I colpi vanno su un altro: chi si è messo in mezzo (0 = domatore, i+1).
signal hits_moved(target: int)
## Un colpo parte e arriva fra seconds secondi: niente da premere.
signal hit_launched(hit: int, seconds: float, color: Color)
## Finiti i colpi, sta per arrivare quello che fa l'intervento.
signal intervention_ending(fighter: int, choice: int, element: TypeData)
signal intervention_struck(fighter: int, choice: int, element: TypeData, damage: int, matchup: int)
## Lo scudo che assorbe del bersaglio (0 = domatore, i+1 = mostro i).
signal soak_changed(target: int, amount: int)
## Incoraggia: la prossima mossa che colpisce di fighter farà bonus in più (0 = niente).
signal cheer_changed(fighter: int, bonus: float)
## La prossima mossa del mostro non sentirà la resistenza del boss (Whetstone), o non più.
signal honed_changed(fighter: int, on: bool)
## Una trappola che non ferisce è scattata: cosa ha fatto, in parole.
signal trap_told(text: String)
## Un mostro ha perso vita senza che il colpo fosse su di lui (il prezzo di un
## intervento, o la sua parte del colpo).
signal fighter_paid(fighter: int, damage: int)
## Chi riceverà il primo attacco del prossimo turno del boss (0 = domatore, i+1
## = mostro i, -1 = nessuno: il boss non attaccherà, THREAT_ALL = tutti rischiano, THREAT_UNKNOWN = non si sa).
signal threat_changed(target: int)
## L'attacco speciale arriva in questo giro (true), o non più: è passato, o il
## boss l'ha perso andando a terra.
signal special_warned(attack: BossAttackData, active: bool)
## L'ultima salvezza: il colpo che lo ucciderebbe lascia il domatore in piedi con 1 di
## vita, una volta per duello, e il resto dell'attacco non gli fa niente.
signal tamer_stood

var _state: _State = _State.IDLE
var _setup: DuelSetup
var _round: int = 0
## Il mostro che deve agire (indice in DuelSetup.fighters).
var _actor: int = 0
var _boss_hp: int = 0
var _boss_max_hp: int = 0
var _tamer_hp: int = 0
var _tamer_max_hp: int = 0
var _focus: float = 0.0
var _focus_max: float = 0.0
## Secondi che restano all'azione in corso.
var _action_left: float = 0.0
## Quale attacco di boss.attacks tocca (a giro, da un turno all'altro).
var _attack_cursor: int = 0
## Attacchi che restano in questo turno del boss, e quanti ne ha già fatti.
var _attacks_left: int = 0
var _attacks_done: int = 0
var _attack: BossAttackData
## Secondi dall'inizio dell'attacco in corso.
var _attack_time: float = 0.0
## Per ogni colpo dell'attacco: quando colpisce, se l'anello è comparso, lo stato.
var _impacts: PackedFloat32Array = PackedFloat32Array()
var _ring_shown: PackedByteArray = PackedByteArray()
var _hits: PackedByteArray = PackedByteArray()
## Vero finché tutti i colpi conclusi dell'attacco in corso sono stati parati.
var _all_parried: bool = false
var _gap_left: float = 0.0
## Secondi in cui le pressioni non contano (dopo l'esito di un colpo).
var _lockout_left: float = 0.0
## Squilibrio: colpi presi e quanti ne servono.
var _stagger: int = 0
var _stagger_max: int = 0
## Il pezzo di tacca già riempito (con tanta Area una mossa ne fa una e un pezzo).
var _stagger_part: float = 0.0
# Colpi di Squilibrio già presi da dargli appena è in piedi.
var _notches: int = 0
# La sua regola (senza, non cambia niente).
var _rule: DuelBossRule
## Chi prende ogni colpo del boss.
var _blows: DuelBlows
var _down: bool = false
## La voragine in cui è caduto: conta finché non si rialza.
var _pit_bonus: float = 0.0
## Se è a terra: vero = caduto nel suo turno, si rialza quando tocca di nuovo
## a lui; falso = caduto nel turno del giocatore, salta il suo turno e si
## rialza all'inizio del turno del giocatore dopo.
var _rises_on_own_turn: bool = false
## Il segno addosso al boss e il giro alla fine del cui turno del giocatore scade.
var _mark: TypeData
var _mark_until_round: int = 0
## Doppia traccia: il segno che resta insieme all'altro, quanto vale e quando scade; e se
## quello solo l'ha lasciato chi ha la passiva.
var _second_mark: TypeData
var _second_power: float = 1.0
var _second_until_round: int = 0
var _mark_stays: bool = false
## L'Affinità di chi ha lasciato il segno; quella della coppia per vulnerabile e
## bruciatura delle reazioni, e i turni in più da frastornato.
var _mark_power: float = 1.0
## Quante reazioni fa ancora il segno (Ripple: 2) e quanto vale la prossima.
var _mark_uses: int = 1
var _mark_worth: float = 1.0
var _vulnerable_power: float = 1.0
var _burn_power: float = 1.0
var _dazed_more: int = 0
## Stati dalle reazioni: vulnerabile fino alla fine di questo giro (0 = no),
## turni di bruciatura che restano, frastornato nel prossimo turno in cui attacca.
var _vulnerable_until_round: int = 0
var _burn_turns: int = 0
var _dazed: bool = false
## Vero durante un turno del boss giocato da frastornato.
var _dazed_now: bool = false
var _charge: float = 0.0
var _shield: bool = false
## La squadra è potenziata fino alla fine di questo giro (0 = no).
var _boost_until_round: int = 0
## Le mosse che restano sul boss: {turns, power, element}.
var _lingers: Array[Dictionary] = []
## Vita dei mostri (V9), per mostro: vita, vita massima, difese, se è KO, quanto
## danno ha fatto al boss; quanti attacchi ha fatto il boss e il bersaglio
## dell'attacco in corso (-1 = il domatore).
var _life: PackedFloat32Array = PackedFloat32Array()
var _max_life: PackedFloat32Array = PackedFloat32Array()
var _defense_cut: PackedFloat32Array = PackedFloat32Array()
var _magic_cut: PackedFloat32Array = PackedFloat32Array()
var _fighter_down: PackedByteArray = PackedByteArray()
var _dealt_by: PackedFloat32Array = PackedFloat32Array()
var _boss_attack_count: int = 0
var _target: int = -1
## Vita dei mostri (V10): lo scudo di ogni mostro, lo stadio di adesso (la
## medusa che salva torna allo stadio 1), la mossa di Difesa che aspetta il
## bersaglio.
var _fighter_shield: PackedByteArray = PackedByteArray()
var _stage_now: PackedInt32Array = PackedInt32Array()
var _pending_choice: int = -1
## Confuso: metà dei colpi dell'attacco in corso li prende lui.
var _self_hits: PackedByteArray = PackedByteArray()
## Stati del boss, contatori delle linee, mosse e cose in campo.
var _states: DuelStates
var _lines: DuelLines
var _moves: DuelMoves
## Quanto vale il potenziamento della squadra (0.3 = +30%).
var _boost_bonus: float = 0.0
## Chi ha già agito in questo turno, chi è sottoterra.
var _acted: PackedByteArray = PackedByteArray()
## Chi è stato rialzato in questo giro: è in piedi ma non agisce (con Soccorri sì).
var _risen: PackedByteArray = PackedByteArray()
## Le azioni che restano in questo round (se si contano).
var _actions_left: int = 0
## Quante erano all'inizio del round (una in più se il giro prima ne era avanzata una).
var _actions_total: int = 0
var _under: PackedByteArray = PackedByteArray()
## L'azione in corso: voce, bersaglio, volte che deve ripartire, se può ancora
## avere un attacco base gratis, e se glielo dà Second Wind.
var _choice: int = 0
var _choice_target: int = -1
var _repeats: int = 0
# Quanto varrà la seconda volta che sta per partire, per il raddoppio (1 = non è doppia).
var _doubled_share: float = 1.0
var _free_attack_open: bool = false
var _wind: bool = false
## Mosse che riposano: Vector2i(mostro, voce) -> ultimo giro di riposo.
var _rest: Dictionary = {}
## Le cose da fare all'inizio del turno del giocatore, in ordine.
var _start_queue: Array[Callable] = []
## Attacchi persi dal boss: in questo turno e in quello prima (allora è in guardia).
var _lost_now: bool = false
var _lost_last_turn: bool = false
var _slowed_now: bool = false
## Quanto durano gli anelli in questo turno del boss (0.8 = più in fretta).
var _ring_rush: float = 1.0
## Colpi parati nell'ultimo turno del boss.
var _parries: int = 0
## La vita all'inizio dell'ultimo turno del boss (domatore, poi i mostri) e
## quanta se n'è persa; chi è andato KO in quel turno.
var _life_before: PackedFloat32Array = PackedFloat32Array()
var _life_lost: PackedFloat32Array = PackedFloat32Array()
## Chi provoca nell'attacco in corso (l'effetto della mossa, o null) e se un
## colpo dell'attacco è andato a segno.
var _taunt_now: DuelMoveEffect
## Lo stesso, finito l'attacco: cosa lascia al boss lo si vede dopo l'intervento.
var _bait_left: DuelMoveEffect
var _landed: bool = false
## Regia (G2): la scena è occupata, ancora per quanto al massimo, cosa fare
## dopo, il risultato che aspetta (0 = nessuno, 1 = vinto, -1 = perso).
var _scene_busy: bool = false
var _scene_left: float = 0.0
var _after_scene: Callable = Callable()
var _result_waiting: int = 0
## Ha già ruggito per la metà vita.
var _enraged: bool = false
var _sleepy: bool = false
## Invio tenuto, da quanti secondi, e la velocità di adesso.
var _hurried: bool = false
var _hurried_for: float = 0.0
var _pace: float = 1.0
## Interventi: i conti, chi sta scegliendo, che posto ha l'attacco nel turno.
var _help: DuelInterventions
## Ordini: i conti, se quello in corso è un ordine, e la voce di Soccorri che
## aspetta il bersaglio.
var _orders: DuelOrders
var _relics: DuelRelics
## Le passive dei mostri.
var _passives: DuelPassives
var _wiles: DuelWiles
var _quartet: DuelQuartet
var _bouts: DuelBouts
var _kin: DuelKin
## Il decimo gruppo di mostri nuovi: foro, pezzi, gola, campana.
var _troupe: DuelTroupe
## Marea, castello, rimbalzi e perla.
var _shore: DuelShore
## La carica fra i palmi, le bocche e i regali.
var _duet: DuelDuet
var _fruits: DuelFruits
var _interlocks: DuelInterlocks
var _riddles: DuelRiddles
## Cosa fanno le 28 reazioni.
var _reactions: DuelReactions
## Chi ha la parola mentre la calamita fa colpire i compagni (-1 = nessuno).
var _puller: int = -1
## Anch'io: chi aveva agito, mentre un altro rifà la sua mossa (-1 = nessuno).
var _mimicked: int = -1
## Entrata di scena: chi è appena entrato e fa la sua prima mossa (-1 = nessuno), e quante tacche aveva.
var _entering: int = -1
var _entry_notches: int = 0
## Chi ha appena agito, mentre un compagno lo segue con un attacco base (-1 = nessuno).
var _leader: int = -1
## La classe del domatore: chi rientra, e quanto valgono le sue regole.
var _class: DuelClass
## Cosa cambiano le dieci statistiche dei mostri.
var _stats: DuelStats
var _ordering: bool = false
var _pending_order: DuelOrders.Row
## La riserva; le voci di "chi entra?" (vuoto = non lo si sta chiedendo); chi sta entrando.
var _bench: DuelBench
var _entrants: Array[DuelOrders.Row] = []
var _entrant: int = -1
# Hit and Run: la voce che aspetta di sapere chi entra, e chi entrerà a fine azione (-1 = nessuno).
var _swap_choice: int = -1
var _follower: int = -1
# Stampede: l'azione di questa mossa torna.
var _action_back: bool = false
## In questo turno ha già agito uno che poi è uscito.
var _acted_and_left: bool = false
var _helper: int = -1
## Al buio: la mossa scelta, e le voci di chi si può coprire.
var _cover_choice: int = 0
var _cover_rows: Array[DuelInterventions.Row] = []
var _attack_index: int = 0
var _taunter: int = -1
var _threat: int = -2
## L'attacco speciale: in che giro arriva (0 = mai), se è avvisato, se è quello in corso.
var _special_round: int = 0
var _special_warned: bool = false
var _special_now: bool = false
## L'anello sul domatore: aperto, già premuto fuori tempo, secondi che mancano
## (ultima salvezza), il colpo fermo e quanto toglierebbe.
var _stand_used: bool = false
## Salvo per un soffio: il resto di questo attacco non gli fa niente.
var _spared: bool = false


func _process(delta: float) -> void:
	advance(delta)


## Fa partire il duello con questa squadra (anche da capo).
func start(setup: DuelSetup) -> void:
	_setup = setup
	# Il cambio sposta i mostri da un posto all'altro: la squadra data resta com'è.
	if not setup.reserve.is_empty():
		_setup = setup.duplicate() as DuelSetup
		_setup.fighters = setup.fighters.duplicate()
		_setup.opens_on_eyes = setup.opens_on_eyes
		_setup.last_frame = setup.last_frame
		setup = _setup
	if setup.boss != null:
		boss = setup.boss
	_round = 1
	_state = _State.IDLE
	_scene_busy = false
	_after_scene = Callable()
	_result_waiting = 0
	_enraged = false
	_sleepy = setup.boss_sleeps
	_attack_cursor = 0
	_lockout_left = 0.0
	_stats = DuelStats.new(self)
	_boss_max_hp = roundi(boss.max_hp * setup.boss_life_multiplier * _stats.boss_life())
	_boss_hp = _boss_max_hp
	_tamer_max_hp = setup.tamer_max_hp
	var entry_hp: int = ceili(_tamer_max_hp * config.entry_min_hp_fraction)
	_tamer_hp = clampi(maxi(setup.tamer_hp, entry_hp), 0, _tamer_max_hp)
	_focus_max = config.focus_max + setup.focus_bonus
	_focus = clampf(setup.focus, 0.0, _focus_max)
	_stagger = 0
	_stagger_part = 0.0
	_notches = setup.boss_notches
	_down = false
	_mark = null
	_second_mark = null
	_mark_stays = false
	_leader = -1
	_vulnerable_until_round = 0
	_burn_turns = 0
	_dazed = false
	_dazed_now = false
	_charge = clampf(setup.all_out_charge, 0.0, _charge_max())
	_shield = false
	_boost_until_round = 0
	_lingers.clear()
	_boost_bonus = 0.0
	_pending_choice = -1
	_states = DuelStates.new(config)
	_lines = DuelLines.new()
	_stagger_max = boss.stagger_hits + (_stats.stagger_more() if boss.stagger_hits > 0 else 0)
	_mark_power = 1.0
	_vulnerable_power = 1.0
	_burn_power = 1.0
	_dazed_more = 0
	_moves = DuelMoves.new(self, _states, _lines)
	_bench = DuelBench.new(self, setup.reserve)
	_entrants = []
	_entrant = -1
	_swap_choice = -1
	_follower = -1
	_action_back = false
	_acted_and_left = false
	_orders = DuelOrders.new(self, setup.tamer_class)
	_class = DuelClass.new(self, setup.tamer_class)
	_relics = DuelRelics.new(self, setup.relics)
	_relics.count_notches(setup)
	_passives = DuelPassives.new(self)
	_wiles = DuelWiles.new(self)
	_quartet = DuelQuartet.new(self)
	_bouts = DuelBouts.new(self)
	_kin = DuelKin.new(self)
	_troupe = DuelTroupe.new(self)
	_shore = DuelShore.new(self)
	_duet = DuelDuet.new(self)
	_fruits = DuelFruits.new(self)
	_interlocks = DuelInterlocks.new(self)
	_riddles = DuelRiddles.new(self)
	_reactions = DuelReactions.new(self)
	_mimicked = -1
	_entering = -1
	_puller = -1
	_rule = DuelBossRule.new(self, boss.rule if config.boss_rules else null)
	_blows = DuelBlows.new(self)
	_charge = maxf(_charge, _relics.least_charge(_charge_max()))
	_ordering = false
	_pending_order = null
	_lines.start(setup.fighters, config.move_versions)
	_lines.changed.connect(_emit_line)
	_lines.changed.connect(func(fighter: int) -> void: _passives.turn_face(fighter))
	_lines.changed.connect(func(fighter: int) -> void: _passives.shard_taken(fighter))
	_lines.changed.connect(func(fighter: int) -> void: _bouts.line_changed(fighter))
	_lines.changed.connect(func(fighter: int) -> void: _kin.line_changed(fighter))
	_lines.changed.connect(func(fighter: int) -> void: _troupe.line_changed(fighter))
	_lines.changed.connect(func(fighter: int) -> void: _shore.line_changed(fighter))
	_lines.changed.connect(func(fighter: int) -> void: _duet.line_changed(fighter))
	_lines.spilled.connect(func(fighter: int, amount: int) -> void: _troupe.spilled(fighter, amount))
	_lines.stays_full = func(fighter: int) -> bool: return _passives.stays_full(fighter)
	_lines.boss_has = func(state: int) -> bool: return _states.has(state)
	_lines.keeps_light = func(fighter: int) -> bool: return _wiles.keeps_light(fighter)
	_lines.keeps_calm = func(fighter: int) -> bool: return _quartet.keeps_calm(fighter)
	_lines.overflowed.connect(func(_fighter: int, amount: float) -> void: _add_focus(amount))
	_rest.clear()
	_repeats = 0
	_free_attack_open = false
	_lost_now = false
	_lost_last_turn = false
	_slowed_now = false
	_ring_rush = 1.0
	_parries = 0
	_life_before.clear()
	_life_lost.clear()
	_taunt_now = null
	_acted.resize(setup.fighters.size())
	_risen.resize(setup.fighters.size())
	_risen.fill(0)
	_under.resize(setup.fighters.size())
	_under.fill(0)
	_init_fighters(setup)
	_help = DuelInterventions.new(self, _moves, setup.fighters.size())
	_helper = -1
	_attack_index = 0
	_taunter = -1
	_threat = -2
	_special_round = 0
	_special_warned = false
	_special_now = false
	_stand_used = false
	_spared = false
	var first_mark: TypeData = _relics.first_mark(setup)
	if first_mark != null:
		_mark = first_mark
		_mark_until_round = _round + 1
	duel_started.emit(setup, boss)
	for i: int in _life.size():
		fighter_life_changed.emit(i, _life[i], _max_life[i])
	boss_hp_changed.emit(_boss_hp, _boss_max_hp)
	tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
	focus_changed.emit(_focus, _focus_max)
	stagger_part_changed.emit(0.0)
	stagger_changed.emit(_stagger, _stagger_max)
	mark_changed.emit(_mark)
	second_mark_changed.emit(null)
	_emit_status()
	all_out_changed.emit(_charge, _charge_max())
	shield_changed.emit(_shield)
	boost_changed.emit(false)
	linger_changed.emit(0)
	_emit_states()
	barrier_changed.emit(0)
	order_active_changed.emit("")
	_refill_actions()
	_moves.clear_preparations()
	_rule.emit()
	for i: int in _life.size():
		_emit_line(i)
	if not _bench.is_empty():
		bench_changed.emit(_bench.seats)
	_passives.start()
	_moves.emit_waiting()
	# Appena caduto nella tana: a terra per tutto il primo giro, poi si rialza.
	if setup.boss_starts_down:
		_down = true
		_rises_on_own_turn = false
		_stagger = _stagger_max
		stagger_changed.emit(_stagger, _stagger_max)
		boss_downed.emit(true)
	else:
		_give_notches()
	# La scena può voler mostrare prima l'entrata del boss.
	_wait_scene(_begin_player_turn)


## Fa scorrere l'orologio del duello di delta secondi (veri).
func advance(delta: float) -> void:
	if config.max_frame_seconds > 0.0:
		delta = minf(delta, config.max_frame_seconds)
	_hurried_for = _hurried_for + delta if _hurried else 0.0
	_update_pace()
	delta *= _pace
	_watch_scene(delta)
	_lockout_left = maxf(_lockout_left - delta, 0.0)
	match _state:
		_State.WAITING:
			if not _scene_busy:
				_after_scene.call()
		_State.ACTING:
			_action_left -= delta
			if _action_left <= 0.0 and not _scene_busy:
				_next_in_action()
		_State.STARTING:
			_action_left -= delta
			if _action_left <= 0.0 and not _scene_busy:
				_next_at_start()
		_State.BOSS_ATTACK:
			_attack_time += delta
			_advance_attack()
		_State.BOSS_GAP:
			_gap_left -= delta
			if _gap_left <= 0.0 and not _scene_busy:
				if _stand_in():
					pass
				elif _attacks_left > 0:
					_begin_attack()
				else:
					_end_boss_turn()


# --- La scena (regia, passo G2) ---

## Da collegare al segnale scene_busy_changed della scena: finché è occupata il
## duello aspetta. limit = la durata massima di quello che sta mostrando.
func on_scene_busy_changed(busy: bool, limit: float) -> void:
	if not waits_for_scene:
		return
	if busy:
		_scene_busy = true
		_scene_left = limit + config.scene_grace_seconds
	elif _scene_busy:
		_scene_busy = false
		# L'azione dura quanto la sua scena: niente altra attesa.
		if _state == _State.ACTING or _state == _State.STARTING:
			_action_left = 0.0


## Da collegare al segnale hurry_changed dell'interfaccia (Invio tenuto).
func on_hurry_changed(held: bool) -> void:
	_hurried = held


# Una scena che non finisce non blocca il duello.
func _watch_scene(delta: float) -> void:
	if _scene_busy:
		_scene_left -= delta
		if _scene_left <= 0.0:
			push_warning("Duello: la scena non ha finito in tempo, si va avanti.")
			on_scene_busy_changed(false, 0.0)
	if _result_waiting != 0 and not _scene_busy:
		var won: bool = _result_waiting > 0
		_result_waiting = 0
		duel_ended.emit(won)


# Fa partire then: subito se la scena è libera, altrimenti quando lo sarà.
func _wait_scene(then: Callable) -> void:
	if not _scene_busy:
		then.call()
		return
	_state = _State.WAITING
	_after_scene = then


# Si va più in fretta con Invio tenuto, mai mentre si sceglie e mai coi colpi
# del boss in arrivo.
func _update_pace() -> void:
	var rushes: bool = _state in [_State.WAITING, _State.ACTING, _State.STARTING, _State.BOSS_GAP] or _result_waiting != 0
	var pace: float = config.hurry_speed if rushes and _hurried_for > config.hurry_hold_seconds and config.hurry_speed > 0.0 else 1.0
	if pace != _pace:
		_pace = pace
		pace_changed.emit(_pace)


## Da collegare al segnale fighter_selected dell'interfaccia: passa a un altro
## mostro fra quelli che devono ancora agire (step: +1 il prossimo, -1 quello
## prima), o al domatore se può ancora dare un ordine.
func on_fighter_selected(step: int) -> void:
	if _state == _State.INTERVENING:
		_select_helper(step)
		return
	if not _is_picking() or step == 0:
		return
	var count: int = _setup.fighters.size() + (1 if _orders.can_speak() else 0)
	var now: int = _setup.fighters.size() if _state == _State.ORDERING else _actor
	for k: int in range(1, count):
		var other: int = posmod(now + k * signi(step), count)
		if _can_pick(other):
			_pick(other)
			return


## Da collegare al segnale fighter_picked dell'interfaccia: passa a questo mostro,
## se deve ancora agire.
func on_fighter_picked(fighter: int) -> void:
	var now: int = _setup.fighters.size() if _state == _State.ORDERING else _actor
	if _is_picking() and fighter != now and _can_pick(fighter):
		_pick(fighter)


# Vero mentre si sceglie chi agisce o cosa fa.
func _is_picking() -> bool:
	return _state == _State.CHOOSING or _state == _State.ORDERING


# Si può scegliere un mostro che deve agire, o il domatore (dopo l'ultimo mostro).
func _can_pick(who: int) -> bool:
	return _orders.can_speak() if who == _setup.fighters.size() else _can_act(who)


func _pick(who: int) -> void:
	_swap_choice = -1
	if who == _setup.fighters.size():
		_offer_orders()
		return
	_actor = who
	_offer()


## Da collegare al segnale action_chosen dell'interfaccia: la voce scelta per
## il mostro di turno (0 = attacco base, 1..N = le sue mosse, N+1 = Scava).
func on_action_chosen(choice: int) -> void:
	if _state == _State.INTERVENING:
		_choose_intervention(choice)
		return
	if _state == _State.COVERING:
		_choose_cover(choice)
		return
	if _state == _State.ORDERING:
		_choose_order(choice)
		return
	if _state != _State.CHOOSING:
		return
	var fighter: DuelFighter = _setup.fighters[_actor]
	if choice < 0 or choice >= _choice_count(_actor) or not _usable(fighter, choice):
		return
	# Scudi, cure e protezioni aspettano il bersaglio (si paga dopo).
	var data: DuelMoveData = _version(fighter, choice)
	var asks: bool = data.needs_target() if data != null else _passives.can_carry(_actor) if _is_dig(fighter, choice) else _choice_family(fighter, choice) == DuelConfig.Family.DEFENSE
	if asks and data != null and data.strikes():
		asks = _moves.has_target(data)
	asks = asks or _passives.picks_eye(_actor, choice)
	if _asks_entrant(data):
		_swap_choice = choice
		_entrants = _bench.rows(null)
		_show_orders(_entrants)
		return
	if asks:
		_pending_choice = choice
		_state = _State.TARGETING
		_offer_targets(fighter, choice)
		return
	_launch(choice, -1)


## Vero se chi usa la mossa poi esce dal campo (Hit and Run, con qualcuno che può entrare).
func leaves_after(data: DuelMoveData) -> bool:
	return data != null and data.effect_of(DuelMoveEffect.Kind.SWAP_OUT) != null and not _bench.ready().is_empty()


# Vero se la mossa manda in riserva chi la usa e può entrare più di un compagno.
func _asks_entrant(data: DuelMoveData) -> bool:
	return leaves_after(data) and _bench.ready().size() > 1


# La voce parte: si paga, si fa, e si prepara quello che le viene dietro (la
# seconda volta di una mossa doppia, l'attacco base gratis).
func _launch(choice: int, target: int) -> void:
	var fighter: DuelFighter = _setup.fighters[_actor]
	var is_move: bool = choice > 0 and choice <= fighter.moves.size()
	var cost: float = _choice_cost(fighter, choice)
	# Uno sconto non si consuma su una mossa pagata dall'ordine.
	var ordered: bool = _orders.pays_for(_version(fighter, choice))
	# Poi la batteria di un compagno, che così lascia intero il cimelio.
	var charged: bool = is_move and not ordered and _passives.pays(_actor)
	var gifted: bool = is_move and not ordered and not charged and not _relics.pays() and _passives.is_free(_actor, choice, _version(fighter, choice))
	if not ordered and not charged and not gifted and not _relics.pays():
		_moves.next_discount = 0.0
	var price: int = _passives.debt(_actor, cost) if cost > 0.0 else 0
	var picked: float = _reactions.pick_flower()
	if cost > 0.0 or picked > 0.0:
		_add_focus(picked - cost)
		if price > 0:
			_passives.pay_debt(_actor, price)
	if is_move:
		_passives.move_launched(_actor, charged)
		_passives.move_chosen(_actor, choice, gifted)
		if _passives.is_quick(_actor, choice):
			_action_back = true
			_passives.hurry(_actor)
		_add_charge(all_out.charge_per_technique if all_out != null else 0.0)
	var data: DuelMoveData = _version(fighter, choice)
	if data != null and (data.weight == DuelMoveData.Weight.HEAVY or data.rests):
		_stats.heavy_used(_actor, choice)
		_rest[Vector2i(_actor, choice)] = _round + _stats.rest_rounds(_actor)
	_choice = choice
	_choice_target = target
	_lines.act_begins(_actor)
	_troupe.act_begins(_actor, choice)
	_shore.act_begins(_actor, choice)
	_duet.act_begins()
	if leaves_after(data) and _follower < 0:
		_follower = _bench.ready()[0]
	_repeats = 1 if is_move and _moves.repeat_ready else 0
	_doubled_share = _moves.repeat_share if _repeats > 0 else 1.0
	if is_move and _passives.doubles(_actor):
		# Il raddoppio di Overclock, se c'è, resta per un altro.
		_repeats = 1
		_doubled_share = _stats.second_share(_actor)
	elif is_move:
		_moves.repeat_ready = false
	if is_move:
		_repeats += _relics.move_launched(_choice_element(fighter, choice), data, ordered or charged)
	_wind = _moves.second_wind_until >= _round
	_free_attack_open = is_move and config.move_versions
	if choice > fighter.moves.size():
		_act(_dig)
		return
	if _under[_actor] == 1:
		_under[_actor] = 0
		fighter_dug.emit(_actor, false)
	# Il secondo occhio non è una mossa di sostegno: la scena guarda il colpo.
	_confirm(choice, _perform.bind(choice, target), -1 if _passives.picks_eye(_actor, choice) else target)


# Il mostro si carica (se c'è una scena che lo mostra), poi il colpo parte.
func _confirm(choice: int, then: Callable, target: int = -1) -> void:
	_state = _State.WAITING
	var fighter: DuelFighter = _setup.fighters[_actor]
	var data: DuelMoveData = _version(fighter, choice)
	# Una mossa che scoppia il giro dopo per ora non colpisce.
	var hits_now: bool = _choice_hits_boss(fighter, choice) and not (data != null and data.delayed)
	if target >= 0:
		support_aimed.emit(target)
	elif data != null and data.is_for_tamer():
		support_aimed.emit(0)
	if choice == 0:
		base_look_told.emit(_actor, _fruits.look(_actor))
	action_confirmed.emit(_actor, choice, _choice_element(fighter, choice), hits_now)
	if hits_now and data != null and data.effect_of(DuelMoveEffect.Kind.TICK_NOW) != null:
		_announce_strikes(_moves.wounds(), wounds_incoming)
	if hits_now and data != null and data.effect_of(DuelMoveEffect.Kind.SPRING_TRAPS) != null:
		_announce_strikes(_moves.every_trap(), wounds_incoming)
	_wait_scene(_act.bind(then))


func _act(action: Callable) -> void:
	_state = _State.ACTING
	_action_left = config.action_seconds
	action.call()


# Un'azione, dal colpo agli effetti.
func _perform(choice: int, target: int) -> void:
	var fighter: DuelFighter = _setup.fighters[_actor]
	var combines: bool = choice > 0 and _riddles.combines(_actor, _version(fighter, choice))
	if choice == 0:
		_base_attack(false)
	elif _version(fighter, choice) != null:
		_moves.run(_actor, choice, target)
	else:
		_family_move(fighter, choice, target)
	if choice > 0 and not is_over():
		_rule.move_done(_choice_element(fighter, choice))
		if not _is_dig(fighter, choice):
			_riddles.move_done(fighter.moves[choice - 1], _choice_element(fighter, choice))
		if combines:
			_riddles.combined()


# Finita un'azione: la mossa doppia riparte, poi l'attacco base gratis (uno al
# massimo), poi tocca a un altro mostro.
func _next_in_action() -> void:
	if _ordering:
		_ordering = false
		if _entering >= 0 and _make_entrance():
			return
		_offer_or_pass(true)
		return
	if _repeats > 0:
		_repeats -= 1
		# Prima la seconda volta di Overclock, poi quella del cimelio, che ha la sua regola.
		_stats.begin_time(_doubled_share)
		_doubled_share = 1.0
		_relics.repeat_starts(_repeats == 0)
		_confirm(_choice, _perform.bind(_choice, _choice_target), -1 if _passives.picks_eye(_actor, _choice) else _choice_target)
		return
	_stats.begin_time(1.0)
	_relics.move_ended()
	if _entering >= 0:
		# Entrata di scena: è finita, e il mostro deve ancora agire. La criniera torna com'era.
		_lines.spend(_entering)
		_lines.gain(_entering, _entry_notches)
		_actor = _entering
		_entering = -1
		_passives.is_extra = false
		_passives.settle_states()
		_offer_or_pass(true)
		return
	# Ultimo colpo: finite le tacche parte ancora una mossa, gratis.
	_passives.is_extra = false
	var last: int = _passives.last_shot(_actor)
	if last > 0:
		_passives.is_extra = true
		_confirm(last, _perform.bind(last, -1))
		return
	if _free_attack_comes():
		_free_attack_open = false
		_confirm(0, _base_attack.bind(true))
		return
	_fruits.moved(_actor)
	# Calamita: chi ha già agito gli tira un attacco base, uno dopo l'altro.
	var pulled: int = _reactions.next_pulled()
	if pulled < 0:
		# Fischio d'inizio: chi ha mandato a terra il boss ha chiamato i compagni.
		pulled = _passives.next_called()
	if pulled >= 0:
		if _puller < 0:
			_puller = _actor
		_actor = pulled
		_free_attack_open = false
		_confirm(0, _base_attack.bind(true))
		return
	if _puller >= 0:
		_actor = _puller
		_puller = -1
	# Anch'io: chi ha la stessa mossa comune la rifà, gratis.
	_passives.settle_states()
	if _mimicked >= 0:
		_actor = _mimicked
		_mimicked = -1
		_passives.is_extra = false
	else:
		var copied: PackedInt32Array = _passives.mimic(_actor, _choice)
		if not copied.is_empty():
			_mimicked = _actor
			_actor = copied[0]
			_passives.is_extra = true
			_free_attack_open = false
			_confirm(copied[1], _perform.bind(copied[1], _choice_target), _choice_target)
			return
	# In formazione: un compagno aggiunge il suo attacco base, poi si torna a chi ha agito.
	if _leader >= 0:
		_actor = _leader
		_leader = -1
	elif _passives.follower(_actor, _choice) >= 0:
		_leader = _actor
		_actor = _passives.follower(_leader, _choice)
		_free_attack_open = false
		_passives.follows(_actor)
		_confirm(0, _base_attack.bind(true))
		return
	if _actor < _acted.size():
		_class.action_done(_actor)
		var spent: bool = _lines.has_spent(_actor)
		_lines.acted(_actor, _passives.rubs(_actor))
		_acted[_actor] = 1
		_fruits.acted(_actor)
		if _action_back:
			_action_back = false
			actions_changed.emit(_actions_left, _actions_total)
		else:
			spend_action()
		var fighter: DuelFighter = _setup.fighters[_actor]
		_orders.action_done(_choice_element(fighter, _choice), _version(fighter, _choice))
		_troupe.action_done(_actor, _choice, spent)
		_shore.action_done(_actor, _choice, spent)
		_duet.action_done()
		_passives.action_done(_actor, _choice, _choice_element(fighter, _choice))
	if _follower >= 0:
		_slip_out()
		return
	_offer_or_pass()


# Entrata di scena: chi è appena entrato fa la prima delle sue mosse, gratis e come a tacche
# piene. Falso = non può.
func _make_entrance() -> bool:
	var who: int = _entering
	var choice: int = _passives.entrance(who)
	_entry_notches = _lines.value(who)
	_lines.gain(who, _lines.maximum(who))
	var data: DuelMoveData = _version(_setup.fighters[who], choice) if choice > 0 else null
	if data == null or _moves.wasted_reason(who, data) != "":
		_lines.spend(who)
		_lines.gain(who, _entry_notches)
		_entering = -1
		return false
	_actor = who
	_choice = choice
	_choice_target = -1
	if data.needs_target():
		for target: int in _setup.fighters.size() + 1:
			if _moves.target_usable(data, target):
				_choice_target = target
				break
	_passives.is_extra = true
	_free_attack_open = false
	_confirm(choice, _perform.bind(choice, _choice_target), _choice_target)
	return true


# Hit and Run: chi ha agito esce, e al suo posto entra chi si era scelto.
func _slip_out() -> void:
	_state = _State.WAITING
	_ordering = true
	_entrant = _follower
	_follower = -1
	var seat: DuelBench.Seat = _bench.seats[_entrant]
	swap_incoming.emit(_actor, seat.fighter, seat.stage)
	swap_played.emit()
	_wait_scene(_act.bind(func() -> void:
		_action_left = config.order_pause
		swap_fighter(_actor)))


# Vero se dopo la mossa in corso il mostro fa anche un attacco base gratis.
func _free_attack_comes() -> bool:
	if not _free_attack_open:
		return false
	var line: DuelLineData = _lines.line(_actor)
	return _wind or (line != null and line.free_attack_from > 0 and _lines.value(_actor) >= line.free_attack_from)


# L'attacco base: danno, scarica, segno, Focus (se non è uno di quelli gratis)
# e la meccanica della linea.
func _base_attack(free: bool) -> void:
	var element: TypeData = _fruits.strike_element(_actor)
	var damage: int = base_strike(_actor, _fruits.luck(_actor)) + _fruits.added(_actor)
	var line: DuelLineData = _lines.line(_actor)
	var burns: bool = _passives.burns(_actor)
	_passives.base_starts(_actor)
	if line != null and line.base_damage_per_notch > 0.0 and not line.base_keeps:
		_lines.spend(_actor)
	hurt_boss(damage, _actor)
	action_resolved.emit(_actor, 0, element, damage, maxi(_matchup(element), 0) if _fruits.pierces(_actor) else _matchup(element))
	var hits: int = base_hits_of(_actor)
	if hits > 1:
		flurry_resolved.emit(hits, damage / hits)
	_passives.struck(_actor, hits)
	if damage > 0:
		_lines.mate_hit(_actor, standing(), _moves.rally_leader(), true)
	_passives.found_weak(_actor, _matchup(element))
	_wiles.smash(_actor, _matchup(element))
	_fruits.companion_struck(_actor)
	_moves.discharge(hits)
	_reactions.flayed(hits)
	_emit_states()
	var dirty: bool = _states.distinct() > 0
	var triggers: bool = _passives.triggers(_actor)
	if triggers:
		_reactions.casting(_actor, 0, null, false, false)
	_mark_or_react(_fruits.mark_element(_actor), triggers)
	_reactions.blow_over()
	emit_boss_hp()
	if is_over():
		return
	if burns:
		_passives.leave_burn(_actor, _stats.affinity(_actor))
	if dirty:
		_passives.raise_stakes(_actor)
	_fruits.struck(_actor, damage, free)
	if not is_over():
		_kin.struck(_actor, false, damage)
	if is_over():
		return
	if not free and config.move_versions:
		_add_focus(_stats.base_focus(_actor))
	if line != null:
		_lines.gain(_actor, line.gain_base_attack)


# La talpa va sottoterra: carica, e il boss non può prenderla di mira.
func _dig() -> void:
	_under[_actor] = 1
	_lines.gain(_actor, _lines.line(_actor).dig_gain)
	fighter_dug.emit(_actor, true)
	if _choice_target > 0 and _choice_target != _actor + 1:
		_passives.carry(_actor, _choice_target - 1)


# Una mossa senza versione da duello: vale la sua famiglia (passo D3).
func _family_move(fighter: DuelFighter, choice: int, target: int) -> void:
	var family: DuelConfig.Family = _choice_family(fighter, choice)
	var move: TechniqueData = fighter.moves[choice - 1]
	if family == DuelConfig.Family.DEFENSE:
		if _heals(move):
			heal_target(target, config.defense_heal_fraction, true)
		else:
			give_shield(target)
		support_resolved.emit(_actor, choice, family)
		return
	if family == DuelConfig.Family.BOOST:
		boost_team(config.boost_multiplier - 1.0, config.boost_rounds)
		support_resolved.emit(_actor, choice, family)
		return
	var element: TypeData = _choice_element(fighter, choice)
	var matchup: int = _matchup(element)
	var damage: int = _choice_damage(fighter, choice)
	var hits: int = _flurry_hits(move) if family == DuelConfig.Family.FLURRY else 1
	hurt_boss(damage, _actor)
	action_resolved.emit(_actor, choice, element, damage, matchup)
	_moves.discharge(hits)
	match family:
		DuelConfig.Family.FLURRY:
			flurry_resolved.emit(hits, damage / hits)
		DuelConfig.Family.LINGER:
			_lingers.append({"turns": config.linger_turns, "power": fighter.power_multiplier * _move_factor(fighter, choice), "element": element})
			linger_changed.emit(_lingers.size())
		DuelConfig.Family.CONTROL:
			_dazed = true
			_emit_status()
	_mark_or_react(element, true)
	emit_boss_hp()
	if is_over():
		return
	# Sbilanciato (V10): la mossa riempie lo Squilibrio anche senza debolezza.
	if matchup > 0 or _states.use_one(TypeData.ElementState.UNBALANCED):
		_add_stagger()
	if not is_over():
		_after_move(move, family)


## Da collegare al segnale all_out_pressed dell'interfaccia: a carica piena,
## nel turno del giocatore, tutta la squadra colpisce. Contando le azioni non ne
## costa e poi si continua a scegliere; se no è l'ordine del giro (già dato un
## altro, aspetta il giro dopo) e il turno finisce.
func on_all_out_chosen() -> void:
	var is_free: bool = config.counts_actions()
	if not _is_picking() or not is_all_out_full() or (_orders.given and not is_free):
		return
	var damage: int = all_out_damage()
	if is_free:
		_ordering = true
	else:
		_orders.spend(null)
	_charge = 0.0
	all_out_changed.emit(_charge, _charge_max())
	_state = _State.WAITING
	all_out_incoming.emit()
	_wait_scene(_act.bind(_land_all_out.bind(damage)))


func is_all_out_full() -> bool:
	return all_out != null and _charge >= _charge_max()


## Quanto farebbe l'All-Out adesso.
func all_out_damage() -> int:
	if all_out == null:
		return 0
	var sum: float = 0.0
	for i: int in _setup.fighters.size():
		if not is_fighter_down(i):  # chi è KO non partecipa
			sum += config.base_attack_damage * _setup.fighters[i].power_multiplier
	var multiplier: float = _reactions.passes() * all_out.damage_multiplier * (1.0 + _moves.open_bonus(false, true, false) if config.move_versions else _vulnerable_multiplier() * _boost_multiplier())
	if _down:
		multiplier *= all_out.downed_multiplier
	# Capobanda: è una mossa di un elemento.
	if _passives.leads() != null:
		multiplier *= _moves.type_multiplier(_passives.leads())
	return roundi(sum * multiplier)


# L'All-Out arriva sul boss.
func _land_all_out(damage: int) -> void:
	_boss_hp = maxi(_boss_hp - damage, 0)
	_reactions.blow_over()
	all_out_resolved.emit(damage)
	boss_hp_changed.emit(_boss_hp, _boss_max_hp)
	if _boss_hp <= 0:
		_end(true)
		return
	_passives.all_out_landed()
	if is_over():
		return
	if config.counts_actions():
		return
	# Gli altri mostri non agiscono: dopo l'azione tocca al boss.
	_acted.fill(1)
	_repeats = 0
	_free_attack_open = false


# --- Ordini del domatore ---

# Offre gli ordini di questo giro.
func _offer_orders() -> void:
	_entrants = []
	_show_orders(_orders.rows())


func _show_orders(rows: Array[DuelOrders.Row]) -> void:
	_state = _State.ORDERING
	var aims: PackedInt32Array = PackedInt32Array()
	for row: DuelOrders.Row in rows:
		aims.append(row.aim)
	_emit_who_can_act(_setup.fighters.size())
	_emit_threat()
	choice_aims_offered.emit(aims)
	orders_offered.emit(rows)


func _choose_order(index: int) -> void:
	var rows: Array[DuelOrders.Row] = _orders.rows() if _entrants.is_empty() else _entrants
	if index < 0 or index >= rows.size() or not rows[index].usable:
		return
	var row: DuelOrders.Row = rows[index]
	if _swap_choice >= 0:
		var choice: int = _swap_choice
		_swap_choice = -1
		_entrants = []
		if row.goes_back:
			_offer()
			return
		_follower = row.entrant
		_launch(choice, -1)
		return
	if row.order == null:
		_end_player_turn()
	elif row.order.kind == DuelOrderData.Kind.ALL_OUT:
		on_all_out_chosen()
	elif row.goes_back:
		_offer_orders()
	elif row.order.kind == DuelOrderData.Kind.SWAP and row.entrant < 0:
		_entrants = _bench.rows(row.order)
		_show_orders(_entrants)
	elif row.order.kind == DuelOrderData.Kind.SWAP or row.order.kind == DuelOrderData.Kind.PROTECT or row.lives.size() > 1:
		_pending_order = row
		_state = _State.TARGETING
		_offer_rescues(index)
	else:
		_give_order(row.order, row.lives.keys()[0] if row.lives.size() == 1 else -1)


# Chi rialzare, se a terra ce n'è più d'uno, o chi esce: lo stesso elenco delle cure.
func _offer_rescues(index: int) -> void:
	var usable: PackedByteArray = PackedByteArray([1 if _pending_order.lives.has(0) else 0])
	for i: int in _setup.fighters.size():
		usable.append(1 if _pending_order.lives.has(i + 1) else 0)
	_emit_targets(_setup.fighters.size(), index, usable)


func _give_order(order: DuelOrderData, target: int) -> void:
	_state = _State.WAITING
	_ordering = true
	if _entrant >= 0:
		var seat: DuelBench.Seat = _bench.seats[_entrant]
		swap_incoming.emit(target - 1, seat.fighter, seat.stage)
	order_given.emit(order, target, _orders.last_element)
	_wait_scene(_act.bind(func() -> void:
		_action_left = config.order_pause
		_orders.give(order, target)))


## Quanta vita avrebbe il mostro rialzato adesso.
func revived_life(fighter: int) -> int:
	return roundi(_max_life[fighter] * config.revive_life_share)


## Soccorri: il mostro torna in piedi e può agire subito.
func rescue_fighter(fighter: int) -> void:
	heal_target(fighter + 1, 0.0, true)
	_acted[fighter] = 0
	_risen[fighter] = 0
	_actor = fighter
	_passives.rescued(fighter)


## Cambia: chi entra può agire subito, chi esce torna in riserva com'è.
func swap_fighter(fighter: int, by_order: bool = false) -> void:
	_quartet.leaving(fighter, by_order)
	_bouts.leaving(fighter)
	_kin.leaving(fighter)
	_troupe.leaving(fighter)
	_shore.leaving(fighter)
	_acted_and_left = _acted_and_left or _acted[fighter] == 1
	if _fighter_shield[fighter] == 1:
		_fighter_shield[fighter] = 0
		fighter_shield_changed.emit(fighter, false)
	if _under[fighter] == 1:
		_under[fighter] = 0
		fighter_dug.emit(fighter, false)
	_bench.swap(fighter, _entrant)
	_entrant = -1
	_acted[fighter] = 0
	_risen[fighter] = 0
	# La vita persa nell'ultimo turno del boss era di chi è uscito.
	if fighter + 1 < _life_lost.size():
		_life_lost[fighter + 1] = 0.0
	_actor = fighter
	fighter_swapped.emit(fighter, _setup.fighters[fighter], _stage_now[fighter])
	_fruits.tell()
	fighter_life_changed.emit(fighter, _life[fighter], _max_life[fighter])
	_emit_line(fighter)
	bench_changed.emit(_bench.seats)
	_class.entered(fighter)
	_passives.entered(fighter)
	_quartet.entered(fighter)
	_bouts.entered(fighter)
	_kin.entered(fighter)
	_troupe.entered(fighter)
	_shore.entered(fighter)
	_duet.entered()
	_entering = fighter if _passives.entrance(fighter) > 0 else -1


# Panchinaro: chi è in riserva entra al posto di chi è appena andato a terra, e poi il turno del boss va
# avanti. Falso = nessuno.
func _stand_in() -> bool:
	var who: PackedInt32Array = _quartet.take_substitute()
	if who.is_empty():
		return false
	var slot: int = who[0]
	_entrant = who[1]
	var seat: DuelBench.Seat = _bench.seats[_entrant]
	swap_incoming.emit(slot, seat.fighter, seat.stage)
	swap_played.emit()
	_wait_scene(func() -> void:
		_state = _State.BOSS_GAP
		_gap_left = config.attack_gap_seconds
		var speaking: int = _actor
		swap_fighter(slot)
		_actor = speaking
		_entering = -1
		_passives._tell(slot, "entra al suo posto"))
	return true


## Da collegare al segnale parry_pressed dell'interfaccia.
func on_parry_pressed() -> void:
	if config.interventions:
		return
	_defend(Defense.PARRIED, config.parry_window_seconds)


## Da collegare al segnale dodge_pressed dell'interfaccia.
func on_dodge_pressed() -> void:
	if config.interventions:
		return
	_defend(Defense.DODGED, config.dodge_window_seconds)


# --- Turni ---

func _begin_player_turn() -> void:
	_acted.fill(0)
	_acted_and_left = false
	_risen.fill(0)
	_refill_actions()
	_start_queue.clear()
	_kin.turn_over(_round <= 1)
	_troupe.turn_over()
	_shore.turn_over()
	_duet.turn_over()
	# Caduto nel turno del giocatore prima: ha saltato il suo, ora si rialza.
	# Prima però arrivano gli scoppi in attesa, che lo prendono ancora a terra.
	# Al primo giro no: se è già a terra (la tana della brughiera) ci resta.
	var rises: bool = _down and not _rises_on_own_turn and _round > 1
	if rises and _moves.bursts.is_empty():
		_rise()
		rises = false
	_orders.begin_turn()
	_relics.begin_turn()
	_class.begin_turn()
	_stats.begin_player_turn()
	_states.note_round()
	turn_changed.emit(Side.PLAYER, _round)
	_fruits.turn_began()
	_passives.begin_turn()
	_start_queue.append(_play_warning)
	for burst: DuelMoves.Placed in _moves.bursts:
		_start_queue.append(_play_burst.bind(burst))
	if rises:
		_start_queue.append(_play_rise)
	if not _moves.returns().is_empty() or not _moves.heals().is_empty():
		_start_queue.append(_play_returns)
	if _fruits.has_returns():
		_start_queue.append(_play_fruit_returns)
	_state = _State.STARTING
	_next_at_start()


# La prossima cosa dell'inizio del turno. Quelle che si vedono si prendono un
# attimo (event_seconds); finite tutte, tocca al giocatore.
func _next_at_start() -> void:
	while not _start_queue.is_empty():
		var shown: bool = (_start_queue.pop_front() as Callable).call()
		if is_over():
			return
		if shown:
			_moves.emit_waiting()
			_action_left = config.event_seconds
			return
	_moves.renew_states()
	if _round > 1:
		_lines.begin_round(_states.has(TypeData.ElementState.BURN), _passives.tamer_was_struck, _round)
		_passives.gather_ash()
	_wiles.begin_round()
	_quartet.begin_round()
	_bouts.begin_round()
	_kin.begin_round()
	_shore.begin_round()
	_emit_states()
	_moves.emit_waiting()
	_rule.begin_turn()
	_riddles.begin_round()
	_offer_or_pass()


# Il boss si carica per l'attacco speciale: si sceglie quando la scena è finita.
func _play_warning() -> bool:
	_warn_special()
	if not _special_warned or is_over():
		return false
	_wait_scene(func() -> void: _state = _State.STARTING)
	return true


func _play_burst(burst: DuelMoves.Placed) -> bool:
	_moves.bursts.erase(burst)
	_moves.as_author(burst, func(owner: int) -> void: burst_incoming.emit(owner, burst.choice, burst.move.type))
	_wait_scene(_land_burst.bind(burst))
	return true


# Lo scoppio è arrivato sul boss.
func _land_burst(burst: DuelMoves.Placed) -> void:
	_state = _State.STARTING
	_action_left = config.event_seconds
	_moves.burst(burst)
	if not is_over():
		_moves.emit_waiting()


func _play_rise() -> bool:
	# Uno scoppio può averlo appena finito: allora non c'è niente da rialzare.
	if _down:
		_rise()
	return false


# I colpi che tornano sono annunciati e aspettano la scena, come uno scoppio.
func _play_returns() -> bool:
	var strikes: Array[DuelMoves.Placed] = _moves.player_turn_strikes()
	if strikes.is_empty():
		return _land_returns()
	_announce_strikes(strikes)
	_wait_scene(_land_announced_returns)
	return true


# I colpi di Boomerancia tornano sul boss: prima si vedono arrivare.
func _play_fruit_returns() -> bool:
	_fruits.announce(DuelFruits.AT_ROUND)
	_wait_scene(_land_fruit_returns)
	return true


func _land_fruit_returns() -> void:
	_state = _State.STARTING
	_action_left = config.event_seconds
	lone_moment_started.emit()
	_fruits.begin_round()


func _land_announced_returns() -> void:
	_state = _State.STARTING
	_action_left = config.event_seconds
	_land_returns()
	if not is_over():
		_moves.emit_waiting()


# I colpi che tornano e le cure in ritardo, tutti insieme. Vero se si è visto
# qualcosa.
func _land_returns() -> bool:
	lone_moment_started.emit()
	var shown: bool = not _moves.heals().is_empty()
	for item: DuelMoves.Placed in _moves.returns():
		shown = _moves.play_return(item) or shown
		if is_over():
			return true
	for item: DuelMoves.Placed in _moves.heals():
		_moves.play_heal(item)
	return shown


## Vero se il mostro può ancora agire in questo turno.
func _can_act(fighter: int) -> bool:
	return _is_waiting(fighter) and has_actions()


# Vero se il mostro è in piedi e non ha agito in questo turno.
func _is_waiting(fighter: int) -> bool:
	if fighter < 0 or fighter >= _acted.size() or _risen[fighter] == 1 or is_fighter_down(fighter) or _passives.is_stuck(fighter) or _reactions.rests(fighter) or _passives.is_worn_out(fighter):
		return false
	return _acted[fighter] == 0 or _passives.acts_again(fighter)


## Vero se resta almeno un'azione (o se non si contano).
func has_actions(count: int = 1) -> bool:
	return _actions_left >= count or not config.counts_actions()


## Un mostro ha agito, o il domatore ha dato un ordine.
func spend_action() -> void:
	if config.counts_actions():
		_actions_left = maxi(_actions_left - 1, 0)
		actions_changed.emit(_actions_left, _actions_total)


## Testimone: l'azione appena spesa torna.
func gift_action() -> void:
	if config.counts_actions():
		_actions_left = mini(_actions_left + 1, _actions_total)
		actions_changed.emit(_actions_left, _actions_total)


## Stampede: l'azione di chi sta agendo non si spende.
func return_action() -> void:
	_action_back = true


func _refill_actions() -> void:
	_actions_left = config.actions_per_round + _passives.saved_action() if config.counts_actions() else 0
	_actions_total = _actions_left
	actions_changed.emit(_actions_left, _actions_left)


## Vero se nessuno ha ancora agito in questo turno.
func is_first_action() -> bool:
	return not _acted.has(1) and not _acted_and_left


## Vero se dopo questo mostro non può agire nessun altro.
func is_last_action(fighter: int) -> bool:
	if config.counts_actions() and _actions_left <= 1:
		return true
	for i: int in _acted.size():
		if i != fighter and _can_act(i):
			return false
	return true


# Tocca al primo mostro che può ancora agire (il giocatore può passare a un
# altro), o a quello di prima se deve ancora agire (dopo un ordine). Se non ce ne
# sono tocca al domatore, che può ancora dare un ordine, e poi al boss.
func _offer_or_pass(same: bool = false) -> void:
	if same and _can_act(_actor):
		_offer()
		return
	# Prima chi non ha ancora agito: chi può farlo due volte viene dopo.
	for again: bool in [false, true]:
		for i: int in _acted.size():
			if _can_act(i) and (_acted[i] == 1) == again:
				_actor = i
				_offer()
				return
	if _orders.has_usable():
		_offer_orders()
		return
	_end_player_turn()


# Offre le voci del mostro scelto.
func _offer() -> void:
	_state = _State.CHOOSING
	_relics.open_turn()
	var fighter: DuelFighter = _setup.fighters[_actor]
	var names: PackedStringArray = PackedStringArray()
	var elements: Array[TypeData] = []
	var costs: PackedFloat32Array = PackedFloat32Array()
	var damages: PackedInt32Array = PackedInt32Array()
	var matchups: PackedInt32Array = PackedInt32Array()
	var affordable: PackedByteArray = PackedByteArray()
	var reactions: PackedStringArray = PackedStringArray()
	var notes: PackedStringArray = PackedStringArray()
	var roles: PackedInt32Array = PackedInt32Array()
	var closes: PackedByteArray = PackedByteArray()
	var aims: PackedInt32Array = PackedInt32Array()
	var boosts: PackedStringArray = PackedStringArray()
	var cards: Array[PackedStringArray] = []
	var openings: Array[DuelOpeningData] = []
	for choice: int in _choice_count(_actor):
		var element: TypeData = _choice_element(fighter, choice)
		var data: DuelMoveData = _version(fighter, choice)
		var hits_boss: bool = _choice_hits_boss(fighter, choice) or (data != null and data.leaves_mark)
		var cast: DuelMoves.Cast = _moves.forecast(_actor, choice, data) if data != null else null
		var usable: bool = _usable(fighter, choice)
		names.append(_choice_name(fighter, choice))
		elements.append(element)
		costs.append(_choice_cost(fighter, choice))
		damages.append(0 if data != null and data.delayed else (cast.damage if cast != null else _choice_damage(fighter, choice)))
		var matchup: int = _matchup(element) if hits_boss else 0
		if cast != null and not cast.elements.is_empty():
			matchup = _bouts.best_matchup(cast.elements)
		if hits_boss and data != null and _passives.breaches(_actor, data):
			matchup = 1
		matchups.append(maxi(matchup, 0) if (data != null and _moves.pierces_now(_actor, data)) or (choice == 0 and _fruits.pierces(_actor)) else matchup)
		affordable.append(1 if usable else 0)
		var reacts: bool = choice > 0 or _passives.triggers(_actor)
		var reaction: ReactionData = _reaction_with_mark(element) if reacts and hits_boss and not _orders.changes_element(data) else null
		var other: ReactionData = _reaction_with(_second_mark, element) if reacts and hits_boss and not _orders.changes_element(data) else null
		reactions.append(" e ".join([reaction, other].filter(func(one: ReactionData) -> bool: return one != null).map(func(one: ReactionData) -> String: return one.display_name)))
		cards.append(reaction_cards(element, _actor) if reaction != null or other != null else PackedStringArray())
		notes.append(_row_note(fighter, choice, cast))
		roles.append(data.role if data != null else -1)
		var texts: PackedStringArray = PackedStringArray()
		if data != null:
			texts.append(_orders.boost_text(_actor, fighter.moves[choice - 1], data))
			texts.append(_relics.boost_text(data, _orders.pays_for(data) or _passives.pays(_actor)))
		texts.append(_passives.boost_text(_actor, choice, data, _choice_cost(fighter, choice)))
		if choice > 0:
			texts.append(_rule.boost_text(element))
			texts.append(_fruits.boost_text(_actor) if data != null and _moves.takes_boosts(data) else "")
			if not _is_dig(fighter, choice):
				texts.append(_riddles.boost_text(_actor, choice, data, element, reaction != null or other != null))
		else:
			texts.append(_fruits.note(_actor))
		boosts.append(" · ".join(Array(texts).filter(func(text: String) -> bool: return not text.is_empty())))
		aims.append(_aim_of(fighter, choice))
		openings.append(data.opening if data != null and config.preparations else null)
		closes.append(1 if usable and cast != null and cast.closes else 0)
	_emit_who_can_act(_actor)
	_emit_threat()
	choice_aims_offered.emit(aims)
	choice_marks_offered.emit(roles, closes)
	choice_boosts_offered.emit(boosts)
	choice_reactions_offered.emit(cards)
	choice_openings_offered.emit(openings)
	choices_offered.emit(_actor, names, elements, costs, damages, matchups, affordable, reactions, notes)


func _emit_who_can_act(current: int) -> void:
	var can: PackedByteArray = PackedByteArray()
	for i: int in _acted.size():
		can.append(1 if _can_act(i) else (NO_ACTIONS if _is_waiting(i) and _acted[i] == 0 else (RISEN if _risen[i] == 1 and not is_fighter_down(i) else (ASLEEP if _passives.sleeps(i) else (SHUT_OUT if _passives.is_shut_out(i) else (TIRED if (_reactions.rests(i) or _passives.is_worn_out(i)) and not is_fighter_down(i) else 0))))))
	if config.orders:
		can.append(1 if _orders.can_speak() else 0)
	who_can_act_changed.emit(can, current)


func _end_player_turn() -> void:
	_orders.end_turn()
	_class.end_turn()
	_passives.end_turn()
	_wiles.end_turn()
	_quartet.end_turn()
	# Prima della pelle che beve: può cominciare a piovere.
	_shore.end_turn()
	_bouts.end_turn()
	_kin.end_turn()
	_troupe.end_turn()
	_moves.clear_preparations()
	_reactions.end_player_turn()
	# Il segno dura fino alla fine del turno del giocatore del giro dopo.
	if _second_mark != null and _round >= _second_until_round:
		_second_mark = null
		second_mark_changed.emit(null)
	if _mark != null and _round >= _mark_until_round:
		_drop_mark()
		refill_mark(false)
	_moves.ready_outbursts()
	_lines.end_player_turn(_acted)
	_riddles.end_player_turn(_acted)
	_states.expire_marks()
	# L'ultima azione può aver spostato la rabbia del boss su un altro.
	_emit_threat()
	_begin_boss_turn()


func _begin_boss_turn() -> void:
	_state = _State.WAITING
	_help.begin_boss_turn()
	_stats.begin_boss_turn()
	turn_changed.emit(Side.BOSS, _round)
	_wait_scene(_open_boss_turn)


# La scena è passata al boss: se ci sono creature, prima si vedono arrivare.
func _open_boss_turn() -> void:
	_announce_strikes(_moves.boss_turn_strikes())
	if _relics.bolt() != null:
		bolt_incoming.emit(_relics.bolt().element)
	_fruits.announce([DuelFruits.Duel.POOL])
	_wait_scene(_play_lone_effects)


# Dice alla scena quali mosse, lanciate prima, stanno per colpire di nuovo: da
# sole (strikes_incoming) o insieme a un'altra (wounds_incoming).
func _announce_strikes(items: Array[DuelMoves.Placed], how: Signal = strikes_incoming) -> void:
	if items.is_empty():
		return
	var moves: Array[TechniqueData] = []
	var growths: PackedInt32Array = PackedInt32Array()
	for item: DuelMoves.Placed in items:
		moves.append(item.move)
		growths.append(item.growth())
	how.emit(moves, growths)


# Il fulmine del Parafulmine: danno, e il suo segno se il boss non ne ha già uno. Falso = il
# duello è finito qui.
func _fall_bolt(rod: RelicData) -> bool:
	var bolt: int = roundi(rod.duel_amount * _reactions.passes())
	hurt_boss(bolt)
	boss_state_damage.emit(DuelRelics.BOLT, bolt)
	emit_boss_hp()
	if is_over():
		return false
	if _mark == null:
		_set_mark(rod.element)
	return true


# Gli effetti che partono da soli, tutti insieme.
func _play_lone_effects() -> void:
	var bite: int = roundi(_relics.pack_damage() * _reactions.passes())
	var rod: RelicData = _relics.bolt()
	if _states.has(TypeData.ElementState.BURN) or _burn_turns > 0 or not _lingers.is_empty() or _moves.has_lone_effects() or bite > 0 or rod != null or _reactions.has_lone_effects() or _fruits.has_pool():
		lone_moment_started.emit()
	if bite > 0:
		hurt_boss(bite)
		boss_state_damage.emit("il branco", bite)
		emit_boss_hp()
		if is_over():
			return
	if rod != null and not _fall_bolt(rod):
		return
	_moves.play_creatures()
	if is_over():
		return
	_moves.play_outbursts()
	if is_over():
		return
	_reactions.play_lone_effects()
	if is_over():
		return
	_fruits.boss_turn_began()
	if is_over():
		return
	_parries = 0
	_life_before = _all_life()
	_ring_rush = _moves.ring_multiplier()
	# Vita dei mostri (V10): la bruciatura dello stato del Fuoco.
	if _states.has(TypeData.ElementState.BURN):
		scorch()
		if is_over():
			return
		_states.burn_passed(_moves.holds_burn())
		_emit_states()
	if _burn_turns > 0:
		_burn_turns -= 1
		var burn: int = roundi(config.burn_damage * _burn_power * _side_multiplier())
		hurt_boss(burn)
		burn_ticked.emit(burn)
		emit_boss_hp()
		_emit_status()
		if is_over():
			return
	if not _tick_lingers():
		return
	_moves.tick_lingers()
	if is_over():
		return
	_moves.emit_waiting()
	_wait_scene(_open_attacks)


# Turni persi, poi il primo attacco.
func _open_attacks() -> void:
	_attacks_done = 0
	if _down and not _rises_on_own_turn:
		# A terra: salta il turno.
		_attacks_left = 0
		_state = _State.BOSS_GAP
		_gap_left = config.attack_gap_seconds
		_lose_special()
		return
	if _down:
		_rise()
	if _sleepy:
		_sleepy = false
		_attacks_left = 0
		_lose_special()
		boss_slept.emit()
		_wait_scene(_end_boss_turn)
		return
	if not _enraged and _is_low():
		_enraged = true
		boss_enraged.emit(_low_attacks())
		if config.interventions and boss.special != null and config.special_every > 0:
			_special_round = _round + 1
	_wait_scene(_launch_attacks)


# Quanti attacchi fa sotto metà vita: con la vena della collera spezzata, quelli di prima.
func _low_attacks() -> int:
	return config.attacks_per_turn if _setup.boss_stays_calm else config.attacks_low_hp


func _is_low() -> bool:
	return _boss_hp <= _boss_max_hp * config.low_hp_fraction


# Quanti attacchi fa, poi il primo.
func _launch_attacks() -> void:
	var low: bool = _is_low()
	_attacks_left = _low_attacks() if low else config.attacks_per_turn
	# Contro la valanga: con un mostro a terra il boss fa un attacco in meno.
	if config.interventions and _fighter_down.has(1):
		_attacks_left = maxi(_attacks_left - config.attacks_lost_with_ko, 1)
	if _rule.fewer_attacks() > 0:
		_attacks_left = maxi(_attacks_left - _rule.fewer_attacks(), 1)
	# Stordito o terrorizzato: salta un attacco (uno per turno, mai due turni di fila).
	if _states.is_waiting(DuelStates.STUNNED):
		var loses: bool = lose_attack()
		if loses:
			# L'attacco speciale non si perde per lo stordimento.
			_attacks_left = maxi(_attacks_left - 1, 1 if _special_due() else 0)
			boss_attack_skipped.emit()
		# Uno stordimento che dura di più aspetta il turno in cui può valere.
		if loses or not on_guard() or _states.power_of(DuelStates.STUNNED) <= 1.0:
			_states.act(DuelStates.STUNNED)
		_emit_states()
	# L'attacco speciale non cade nel tranello.
	if _attacks_left > int(_special_due()) and (_wiles.loses_first() or _quartet.loses_first() or _troupe.loses_first() or _shore.loses_first()):
		_attacks_left -= 1
		boss_attack_skipped.emit()
		_moves.emit_waiting()
	_attacks_left = _reactions.trim_attacks(_attacks_left)
	if _attacks_left <= 0 or boss.attack_list().is_empty():
		_end_boss_turn()
		return
	_dazed_now = _dazed
	_slowed_now = _states.act(TypeData.ElementState.SLOW)
	_emit_states()
	_begin_attack()


func _end_boss_turn() -> void:
	if _dazed_now:
		_dazed_now = false
		_dazed = _dazed_more > 0
		_dazed_more = maxi(_dazed_more - 1, 0)
		_emit_status()
	_slowed_now = false
	_ring_rush = 1.0
	_help.end_boss_turn()
	_rule.boss_turn_over()
	if _vulnerable_until_round > 0 and _round >= _vulnerable_until_round:
		_vulnerable_until_round = 0
		_emit_status()
	if _boost_until_round > 0 and _round >= _boost_until_round:
		_boost_until_round = 0
		boost_changed.emit(false)
	_moves.end_boss_turn(_attacks_done > 0)
	_reactions.end_boss_turn(_attacks_done > 0)
	_count_life_lost()
	_troupe.end_boss_turn(_attacks_done > 0)
	_shore.end_boss_turn()
	_duet.end_boss_turn()
	_lost_last_turn = _lost_now
	_lost_now = false
	_states.expire()
	_round += 1
	_states.round = _round
	_emit_states()
	_add_focus(_relics.turn_focus(config.focus_per_turn))
	_begin_player_turn()


## La bruciatura fa il danno di un turno, senza accorciarsi.
func scorch() -> void:
	var stacks: int = _states.count(TypeData.ElementState.BURN)
	if stacks <= 0:
		return
	var damage: int = roundi(config.burn_state_damage * _states.power_of(TypeData.ElementState.BURN) * stacks * _side_multiplier())
	hurt_boss(damage)
	boss_state_damage.emit("bruciatura", damage)
	emit_boss_hp()


# --- Attacchi persi ---

## Vero se il boss ha perso un attacco nel turno prima: adesso è "in guardia"
## e non ne perde altri.
func on_guard() -> bool:
	return config.move_versions and _lost_last_turn


## Il boss perde un attacco, se può: uno per turno e mai in due turni di fila.
func lose_attack() -> bool:
	if config.move_versions and (_lost_last_turn or _lost_now):
		return false
	_lost_now = true
	return true


# --- Vita persa nell'ultimo turno del boss (la riprende la marea) ---

func _all_life() -> PackedFloat32Array:
	var all: PackedFloat32Array = PackedFloat32Array([float(_tamer_hp)])
	all.append_array(_life)
	return all


func _count_life_lost() -> void:
	var now: PackedFloat32Array = _all_life()
	_life_lost.resize(now.size())
	for i: int in now.size():
		_life_lost[i] = maxf(_life_before[i] - now[i], 0.0) if i < _life_before.size() else 0.0


## Quanta vita ha perso la squadra nell'ultimo turno del boss, in tutto.
func life_lost_total() -> float:
	var total: float = 0.0
	for lost: float in _life_lost:
		total += lost
	return total


## Domatore e mostri riprendono la vita persa nell'ultimo turno del boss; chi è caduto in
## quel turno si rialza, chi era già a terra no.
## times = quante volte la ridà (1.5 = la metà in più).
func rewind_life(times: float = 1.0) -> void:
	if _life_lost.is_empty():
		return
	var before: int = _tamer_hp
	_tamer_hp = mini(_tamer_hp + roundi(_life_lost[0] * times), _tamer_max_hp)
	tamer_healed.emit(_tamer_hp - before)
	tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
	for i: int in _life.size():
		if _life_lost[i + 1] <= 0.0:
			continue
		if is_fighter_down(i):
			_stand_up(i)
			continue
		_life[i] = minf(_life[i] + _life_lost[i + 1] * times, _max_life[i])
		fighter_life_changed.emit(i, _life[i], _max_life[i])
	_life_lost.fill(0.0)


# --- Quello che fanno le mosse a boss e squadra (lo usa anche DuelMoves) ---

func is_over() -> bool:
	return _state == _State.ENDED


## Toglie vita al boss; owner = il mostro a cui va il merito (-1 = nessuno).
## Dopo va chiamata emit_boss_hp, che chiude il duello se il boss è finito.
func hurt_boss(damage: int, owner: int = -1) -> void:
	if is_over() or damage <= 0 or _reactions.passes() <= 0.0:
		return
	_boss_hp = maxi(_boss_hp - damage, 0)
	if owner >= 0 and owner < _dealt_by.size():
		_dealt_by[owner] += damage


func emit_boss_hp() -> void:
	if is_over():
		return
	boss_hp_changed.emit(_boss_hp, _boss_max_hp)
	if _boss_hp <= 0:
		_end(true)


# Un mostro torna in piedi, debole, e in questo giro non agisce.
func _stand_up(i: int) -> void:
	_fighter_down[i] = 0
	_risen[i] = 1
	_life[i] = _max_life[i] * config.revive_life_share
	fighter_revived.emit(i)
	fighter_life_changed.emit(i, _life[i], _max_life[i])


## Cura il bersaglio (0 = domatore, i+1 = mostro i) di una parte della sua
## vita massima. revives: un mostro KO si rialza.
## healer = il mostro che cura (-1 = nessuno).
func heal_target(target: int, fraction: float, revives: bool, healer: int = -1) -> void:
	if target <= 0:
		var before: int = _tamer_hp
		_passives.overflowed(healer, 0, fraction - float(_tamer_max_hp - _tamer_hp) / _tamer_max_hp)
		_tamer_hp = mini(_tamer_hp + roundi(_tamer_max_hp * fraction), _tamer_max_hp)
		tamer_healed.emit(_tamer_hp - before)
		tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
		return
	var i: int = target - 1
	if is_fighter_down(i):
		if revives:
			_stand_up(i)
		return
	_passives.overflowed(healer, target, fraction - (1.0 - _life[i] / _max_life[i]))
	_life[i] = minf(_life[i] + _max_life[i] * fraction, _max_life[i])
	fighter_life_changed.emit(i, _life[i], _max_life[i])


func heal_all(fraction: float, healer: int = -1) -> void:
	for target: int in _setup.fighters.size() + 1:
		heal_target(target, fraction, false, healer)


## Lo scudo che annulla un colpo, su domatore (0) o mostro (i+1). extra = la parte della
## vita massima che assorbe in più (l'Affinità di chi lo dà).
func give_shield(target: int, extra: float = 0.0) -> void:
	if extra > 0.0 and config.interventions:
		_help.give_soak(target, extra)
	if target <= 0:
		if not _shield:
			_shield = true
			shield_changed.emit(true)
		return
	_fighter_shield[target - 1] = 1
	fighter_shield_changed.emit(target - 1, true)


## La squadra fa bonus in più (0.3 = +30%) per rounds giri, questo compreso.
func boost_team(bonus: float, rounds: int) -> void:
	# Uno più debole non toglie quello che c'è.
	var on: bool = _boost_bonus > 0.0 and _boost_until_round >= _round
	_boost_bonus = maxf(bonus, _boost_bonus) if on else bonus
	_boost_until_round = maxi(_boost_until_round if on else 0, _round + maxi(rounds, 1) - 1)
	boost_changed.emit(true)


## Il prezzo di una mossa: il domatore perde questa parte della vita massima
## (almeno 1 gliene resta).
func pay_tamer_life(fraction: float) -> void:
	_tamer_hp = maxi(_tamer_hp - roundi(_tamer_max_hp * fraction), 1)
	tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)


## Chi riposa torna subito.
func clear_rest() -> void:
	_stats.clear_rest()
	_rest.clear()


## Lo stesso, per un mostro solo.
func clear_rest_of(fighter: int) -> void:
	_stats.clear_rest_of(fighter)
	for key: Vector2i in _rest.keys():
		if key.x == fighter:
			_rest.erase(key)


## Vero se una mossa del mostro riposa, adesso o nel prossimo giro.
func is_tired(fighter: int) -> bool:
	return _rest.keys().any(func(key: Vector2i) -> bool: return key.x == fighter and _rest[key] >= _round)


func _emit_line(fighter: int) -> void:
	var line: DuelLineData = _lines.line(fighter)
	if line != null:
		fighter_line_changed.emit(fighter, line.shown_name(_lines.value(fighter)), _lines.value(fighter), _lines.maximum(fighter))
		if line.holds_help:
			_passives.tell_tags()


func _end(won: bool) -> void:
	if _state == _State.ENDED:
		return
	_state = _State.ENDED
	duel_ending.emit(won)
	# Il risultato aspetta la fine della scena (il colpo che l'ha deciso).
	if _scene_busy:
		_result_waiting = 1 if won else -1
	else:
		duel_ended.emit(won)


# --- Attacchi del boss ---

func _begin_attack() -> void:
	_moves.attack_cut = 1.0 - (1.0 - _moves.next_cut) * (1.0 - _moves.latch_cut()) * (1.0 - _wiles.turn_cut)
	if _moves.next_cut > 0.0:
		_moves.next_cut = 0.0
		_moves.emit_waiting()
	# L'attacco speciale prende il posto del primo del turno.
	_special_now = _special_due()
	_attack = boss.special if _special_now else _rule.coming(_attack_cursor)
	_attack_index = _attacks_done
	_attacks_left -= 1
	# Il prossimo attacco può aver perso l'ultimo colpo (mai l'unico).
	var delays: PackedFloat32Array = _attack.hit_delays.duplicate()
	# (I frutti possono toglierne di più; a chi ne ha uno solo ne tolgono metà.)
	var lost: int = maxi(1 if _moves.drop_hit else 0, _fruits.lost_hits())
	if _fruits.lost_hits() > 0 and delays.size() == 1:
		_moves.attack_cut = 1.0 - (1.0 - _moves.attack_cut) * 0.5
	delays.resize(maxi(delays.size() - lost, mini(delays.size(), 1)))
	# Le trappole scattano quando si muove: prima la scena mostra il morso.
	var ready: Array[TechniqueData] = _moves.traps_ready()
	if ready.is_empty():
		_announce_attack(delays)
		return
	_passives.trawled(ready.size())
	traps_incoming.emit(ready)
	_wait_scene(_spring_traps.bind(delays))


# Le trappole mordono; una può fermare l'attacco. Un attacco fermato non esce
# dal ciclo, come quando è stordito.
func _spring_traps(delays: PackedFloat32Array) -> void:
	var stopped: bool = _moves.spring_traps(delays.size(), not _special_now)
	if is_over():
		return
	if stopped:
		boss_attack_skipped.emit()
		_state = _State.BOSS_GAP
		_gap_left = config.attack_gap_seconds
		return
	_wait_scene(_announce_attack.bind(delays))


# La sua regola può volere un momento prima: guarda tutti, e si spegne la luna.
func _announce_attack(delays: PackedFloat32Array) -> void:
	if not _special_now and _rule.announce():
		_wait_scene(_prepare_attack.bind(delays))
	else:
		_prepare_attack(delays)


# Sceglie il bersaglio e prepara i colpi.
func _prepare_attack(delays: PackedFloat32Array) -> void:
	_moves.drop_hit = false
	_fruits.hits_lost()
	if _special_now:
		_special_round = _round + config.special_every
		_special_warned = false
		special_warned.emit(boss.special, false)
	else:
		_attack_cursor += 1
	_reactions.attack_begins(_special_now, delays.size())
	var hidden: bool = _rule.prey != DuelBossRule.NOBODY and not _special_now
	if hidden:
		_target = _rule.prey - 1
		_taunt_now = null
		_taunter = -1
		_blows.hide(_rule.prey, delays.size())
	else:
		_target = _choose_target()
		_target = _blows.aim(_attack, _target, _taunter >= 0 or _moves.is_hooked() or (_attack_index == 0 and _target >= 0 and _target in [_passives.provoker(), _troupe.led()]), delays.size())
	_passives.attack_begins()
	_fruits.attack_begins()
	_bouts.attack_begins()
	_kin.attack_begins()
	_troupe.attack_begins()
	_shore.attack_begins()
	_duet.attack_begins()
	_spared = false
	_landed = false
	if hidden:
		darkness_changed.emit(true, -1)
	else:
		boss_target_changed.emit(_target)
	_rule.attack_begins(_special_now)
	if not _blows.spread in [DuelBlows.Spread.ONE, DuelBlows.Spread.HIDDEN]:
		blows_told.emit(_blows.spread, _blows.drawn)
	# Confuso (V10): metà dei colpi di questo attacco, arrotondata per eccesso
	# (il primo, il terzo...), colpisce lui: anche un attacco da un colpo solo.
	var confused: bool = not _special_now and _states.act(TypeData.ElementState.CONFUSED)
	# Uno di noi: il primo attacco del turno se lo dà tutto da solo.
	var bitten: bool = not _special_now and _attack_index == 0 and _passives.turns_on_itself()
	_self_hits.clear()
	for k: int in delays.size():
		_self_hits.append(1 if bitten or confused and k % 2 == 0 else 0)
	if confused:
		_emit_states()
	_attack_time = 0.0
	_impacts.clear()
	_ring_shown.clear()
	_hits.clear()
	_all_parried = true
	var at: float = 0.0
	for delay: float in delays:
		at += delay
		_impacts.append(at)
		_ring_shown.append(0)
		_hits.append(_Hit.PENDING)
	_state = _State.WAITING
	if config.interventions:
		_help.begin_attack(_target + 1)
		_stats.begin_attack(_target + 1)
	boss_preparing.emit(_attack, _attacks_done)
	_wait_scene(_ask_help if config.interventions else _start_hits)


# Finita la preparazione, partono i colpi.
func _start_hits() -> void:
	if not _reactions.shock():
		return
	_state = _State.BOSS_ATTACK
	_update_pace()
	boss_attack_started.emit(_attack, _attacks_done)
	_attacks_done += 1
	_advance_attack()


# Fa comparire gli anelli e fa arrivare i colpi fino al momento di adesso.
func _advance_attack() -> void:
	if config.interventions:
		_advance_hits()
		return
	var ring_seconds: float = _attack.ring_seconds * _ease() * _ring_rush
	for hit: int in _impacts.size():
		if _state != _State.BOSS_ATTACK:
			return
		var left: float = _impacts[hit] - _attack_time
		# Confuso (V10): questo colpo lo prende lui, senza anello né difesa.
		if hit < _self_hits.size() and _self_hits[hit] == 1:
			if _hits[hit] != _Hit.DONE and left <= 0.0:
				_hit_self(hit)
			continue
		if _ring_shown[hit] == 0 and left <= ring_seconds:
			_ring_shown[hit] = 1
			hit_incoming.emit(hit, maxf(left, 0.0), _attack.type.color if _attack.type != null else Color.WHITE)
		if _hits[hit] == _Hit.SPENT and left <= 0.0:
			_take(hit)
		elif _hits[hit] == _Hit.PENDING and left <= -config.late_grace_seconds:
			_take(hit)
	if _state == _State.BOSS_ATTACK and not _hits.has(_Hit.PENDING) and not _hits.has(_Hit.SPENT):
		_finish_attack()


# Tutti i colpi dell'attacco sono conclusi: contrattacco se sono stati parati
# tutti, poi la pausa.
func _finish_attack() -> void:
	_state = _State.BOSS_GAP
	_gap_left = config.attack_gap_seconds
	boss_attack_finished.emit()
	_reactions.attack_over(_special_now)
	if is_over():
		return
	_fruits.boss_attacked(_attack_index == 0)
	if is_over():
		return
	_bait_left = _taunt_now
	if not _help.has_ending():
		_attack_leaves()
	if config.interventions:
		_finish_with_help()
		return
	# L'esca col miele: nessun colpo a segno, cura tutti.
	if _taunt_now != null and _taunt_now.heal > 0.0 and not _landed:
		heal_all(_moves.taunt_heal())
	_taunt_now = null
	if _all_parried and not _hits.is_empty():
		_counter()


# Quanto è più facile difendersi adesso: più di 1 se il boss è frastornato o rallentato
# (anelli che compaiono prima e finestre più larghe). Solo senza interventi.
func _ease() -> float:
	return config.dazed_multiplier if (_dazed_now or _slowed_now) and config.dazed_multiplier > 0.0 else 1.0


# Una pressione vale solo per il primo colpo non ancora concluso, e solo se
# il suo anello è a schermo: riesce dentro la sua finestra, altrimenti quel
# colpo è sprecato. Non passa mai al colpo dopo: finché il primo non è
# concluso (e per un attimo dopo) le altre pressioni non contano.
func _defend(result: Defense, window: float) -> void:
	if _state != _State.BOSS_ATTACK or _lockout_left > 0.0:
		return
	var hit: int = -1
	for k: int in _hits.size():
		if _hits[k] != _Hit.DONE and not (k < _self_hits.size() and _self_hits[k] == 1):
			hit = k
			break
	if hit < 0 or _ring_shown[hit] == 0 or _hits[hit] == _Hit.SPENT:
		return
	var left: float = _impacts[hit] - _attack_time
	if left > window * _ease() or left < -config.late_grace_seconds:
		_hits[hit] = _Hit.SPENT
		hit_wasted.emit(hit)
		return
	_hits[hit] = _Hit.DONE
	_lockout_left = config.press_lockout_seconds
	if result == Defense.PARRIED:
		_parries += 1
		_add_focus(config.focus_per_parry)
	else:
		_all_parried = false
	hit_resolved.emit(hit, result, 0)
	if result == Defense.PARRIED:
		_moves.parried()
	_moves.toll_hit()
	_advance_attack()


# Il colpo hit va a segno: sul domatore o sul mostro mirato. Poi il boss paga
# le cose che lo pungono a ogni colpo tirato.
func _take(hit: int) -> void:
	if config.interventions:
		_take_with_help(hit)
		return
	_hits[hit] = _Hit.DONE
	_all_parried = false
	_lockout_left = config.press_lockout_seconds
	if _target >= 0:
		_take_on_fighter(hit)
	else:
		_take_on_tamer(hit)
	_moves.toll_hit()


func _take_on_tamer(hit: int) -> void:
	if _shield:
		# Lo scudo annulla questo colpo e si consuma.
		_shield = false
		shield_changed.emit(false)
		hit_resolved.emit(hit, Defense.BLOCKED, 0)
		return
	var full: int = roundi(_attack.damage_per_hit * _boss_dealt_multiplier() * _moves.tamer_taken_multiplier() * _moves.guard_share(-1))
	_moves.guard_struck(0)
	var damage: int = _moves.absorb(full)
	if is_over():
		return
	if damage <= 0:
		hit_resolved.emit(hit, Defense.BLOCKED, 0)
		return
	_landed = true
	# La medusa pronta (V10) salva il domatore dal colpo che lo ucciderebbe.
	var rescuer: int = _rescuer()
	if _tamer_hp - damage <= 0 and rescuer >= 0:
		_tamer_hp = maxi(ceili(_tamer_max_hp * _setup.fighters[rescuer].monster.rescue_hp_fraction), 1)
		hit_resolved.emit(hit, Defense.TAKEN, damage)
		tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
		_revert_to_first_stage(rescuer, true)
	else:
		_tamer_hp = maxi(_tamer_hp - damage, 0)
		hit_resolved.emit(hit, Defense.TAKEN, damage)
		tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
		if _tamer_hp <= 0:
			_end(false)
			return
	_moves.tamer_was_hit()


# Il contrattacco: il primo mostro il cui elemento prende la debolezza del
# boss, altrimenti il primo. Vale un colpo di Squilibrio e lascia il segno.
func _counter() -> void:
	if _setup.fighters.is_empty():
		return
	# Vita dei mostri (V9): contrattacca solo chi è in piedi (e non sottoterra).
	var who: int = -1
	for i: int in _setup.fighters.size():
		if not _targetable(i):
			continue
		if who < 0:
			who = i
		if _matchup(_setup.fighters[i].monster.primary_type) > 0:
			who = i
			break
	if who < 0:
		return
	counter_incoming.emit(who, _setup.fighters[who].monster.primary_type)
	_wait_scene(_land_counter.bind(who))


# Il contrattacco arriva sul boss, poi la pausa fra un attacco e l'altro.
func _land_counter(who: int) -> void:
	_state = _State.BOSS_GAP
	_gap_left = config.attack_gap_seconds
	var fighter: DuelFighter = _setup.fighters[who]
	var element: TypeData = fighter.monster.primary_type
	var damage: int = _damage(config.base_attack_damage * config.counter_damage_multiplier, fighter.power_multiplier, element)
	hurt_boss(damage, who)
	counter_resolved.emit(who, element, damage, _matchup(element))
	_set_mark(element)
	emit_boss_hp()
	if is_over():
		return
	_add_stagger()


# --- Vita dei mostri (passo V9) ---

## Vero se il mostro fighter è KO (anche per le viste e le prove).
func is_fighter_down(fighter: int) -> bool:
	return fighter >= 0 and fighter < _fighter_down.size() and _fighter_down[fighter] == 1


func fighter_count() -> int:
	return _setup.fighters.size() if _setup != null else 0


## Vita del mostro fighter (per le viste e le prove).
func fighter_life(fighter: int) -> float:
	return _life[fighter] if fighter >= 0 and fighter < _life.size() else 0.0


func fighter_max_life(fighter: int) -> float:
	return _max_life[fighter] if fighter >= 0 and fighter < _max_life.size() else 0.0


# Vita e difese dei mostri all'inizio del duello: quelle della partita (la
# fotografia), o, se la squadra è scritta a mano, quelle delle sue statistiche
# al suo stadio. Chi era KO entra con knocked_out_entry_share della vita.
func _init_fighters(setup: DuelSetup) -> void:
	var count: int = setup.fighters.size()
	_life.resize(count)
	_max_life.resize(count)
	_defense_cut.resize(count)
	_magic_cut.resize(count)
	_fighter_down.resize(count)
	_fighter_down.fill(0)
	_fighter_shield.resize(count)
	_fighter_shield.fill(0)
	_stage_now.resize(count)
	_dealt_by.resize(count)
	_dealt_by.fill(0.0)
	_boss_attack_count = 0
	_target = -1
	for i: int in count:
		var fighter: DuelFighter = setup.fighters[i]
		_stage_now[i] = fighter.stage
		var entry: PackedFloat32Array = entry_life(fighter)
		_max_life[i] = entry[0]
		_defense_cut[i] = entry[1]
		_magic_cut[i] = entry[2]
		if fighter.life < 0.0:
			_life[i] = _max_life[i]
		elif fighter.life <= 0.0:
			_life[i] = _max_life[i] * config.knocked_out_entry_share
		else:
			_life[i] = minf(fighter.life, _max_life[i])


## Vita massima, e che parte del danno tolgono le due difese, di un mostro che entra.
func entry_life(fighter: DuelFighter) -> PackedFloat32Array:
	var max_life: float = fighter.max_life
	var defense_cut: float = fighter.defense_cut
	var magic_cut: float = fighter.magic_cut
	if max_life <= 0.0 and not _stats.values_of(fighter).is_empty():
		var wide: MonsterStatsConfig = config.wide_stats
		max_life = wide.wide_life(wide.multiplier_at(fighter.values[MonsterData.Stat.LIFE]))
		defense_cut = wide.wide_defense_share(wide.multiplier_at(fighter.values[MonsterData.Stat.DEFENSE]))
		magic_cut = wide.wide_defense_share(wide.multiplier_at(fighter.values[MonsterData.Stat.MAGIC_DEFENSE]))
	elif max_life <= 0.0 and config.monster_stats != null and fighter.monster != null:
		var stats: MonsterStatsConfig = config.monster_stats
		var growth: float = stats.evolution_jump * (fighter.stage - 1)
		max_life = stats.max_life(fighter.monster.life, growth)
		defense_cut = stats.defense_share(fighter.monster.defense, growth)
		magic_cut = stats.defense_share(fighter.monster.magic_defense, growth)
	return PackedFloat32Array([maxf(max_life, 1.0), defense_cut, magic_cut])


## Vero se nel suo turno il boss attaccherà (a terra o addormentato lo salta).
func boss_will_attack() -> bool:
	return (not _down or _rises_on_own_turn) and not _sleepy


# Vero se il boss può mirare il mostro: in piedi e non sottoterra.
func _targetable(fighter: int) -> bool:
	return fighter >= 0 and fighter < _under.size() and not is_fighter_down(fighter) and _under[fighter] == 0


# Il bersaglio del prossimo attacco: chi provoca, poi chi tiene il boss
# all'amo, poi la regola di sempre: un attacco su monster_target_every è il
# mostro in piedi che ha fatto più danno al boss; se nessuno gliene ha fatto,
# il domatore, e il turno del mostro passa all'attacco dopo.
func _choose_target() -> int:
	_taunt_now = null
	_taunter = -1
	if config.interventions:
		return -1 if _special_now else _next_target(false)
	if _moves.taunt_by >= 0:
		var taunter: int = _moves.taunt_by
		_moves.taunt_by = -1
		if _targetable(taunter):
			_taunt_now = _moves.taunt
			_taunter = taunter
			return taunter
	if _moves.is_hooked() and _targetable(_moves.hooked_by):
		return _moves.hooked_by
	var every: int = config.monster_target_every
	var target: int = -1
	if every > 0 and _boss_attack_count % every == every - 1:
		var best: float = 0.0
		for i: int in _dealt_by.size():
			if _targetable(i) and _dealt_by[i] > best:
				best = _dealt_by[i]
				target = i
		if target < 0:
			_boss_attack_count -= 1
	_boss_attack_count += 1
	return target


# Il colpo hit va a segno sul mostro mirato: debolezze e resistenze dei suoi
# elementi, poi Difesa o Difesa magica (secondo l'attacco). A zero è KO; se
# sono KO tutti, il duello è perso. Su un mostro già KO il colpo non fa niente.
func _take_on_fighter(hit: int) -> void:
	var i: int = _target
	if is_fighter_down(i):
		hit_resolved.emit(hit, Defense.TAKEN, 0)
		return
	if _fighter_shield[i] == 1:
		# Lo scudo del mostro (V10) annulla questo colpo e si consuma.
		_fighter_shield[i] = 0
		fighter_shield_changed.emit(i, false)
		hit_resolved.emit(hit, Defense.BLOCKED, 0)
		return
	var fighter: DuelFighter = _setup.fighters[i]
	var cut: float = _defense_cut[i] if _attack.physical else _magic_cut[i]
	var share: float = _moves.guard_share(i)
	if _taunt_now != null and _taunt_now.amount > 0.0:
		share *= _moves.taunt_share()
	_moves.guard_struck(i + 1)
	var full: int = roundi(MonsterStatsConfig.damage_to_monster(_attack.damage_per_hit * _boss_dealt_multiplier() * share, _attack.type, fighter.elements(), cut, chart))
	var damage: int = _moves.absorb(full)
	if is_over():
		return
	if damage <= 0 and full > 0:
		hit_resolved.emit(hit, Defense.BLOCKED, 0)
		return
	_landed = true
	# La medusa pronta (V10) a zero non va KO: salva sé stessa.
	if _life[i] - damage <= 0.0 and i == _rescuer():
		hit_resolved.emit(hit, Defense.TAKEN, damage)
		_revert_to_first_stage(i, false)
		return
	_life[i] = maxf(_life[i] - damage, 0.0)
	hit_resolved.emit(hit, Defense.TAKEN, damage)
	fighter_life_changed.emit(i, _life[i], _max_life[i])
	_fall_if_empty(i)


# A zero è KO; tutti KO = sconfitta.
func _fall_if_empty(i: int) -> void:
	if _life[i] > 0.0:
		return
	_fighter_down[i] = 1
	_help.drop_soak(i + 1)
	_moves.set_cheer(i, 0.0)
	_moves.set_honed(i, false)
	_class.fell(i)
	_riddles.drop(i)
	fighter_knocked_out.emit(i)
	_passives.mate_fell(i)
	_quartet.mate_fell(i)
	_bouts.fell(i)
	_troupe.fell(i)
	if not _fighter_down.has(0) and not _quartet.has_substitute():
		_end(false)
		return
	_relics.monster_fell()


# --- Interventi (docs/PIANO_INTERVENTI.md) ---

## Il boss ha annunciato l'attacco: se qualcuno può intervenire si aspetta il
## giocatore, senza limite di tempo; altrimenti l'attacco parte.
func _ask_help() -> void:
	_helper = -1
	for i: int in _setup.fighters.size():
		if _help.can(i):
			_helper = i
			break
	if _helper < 0:
		_emit_interveners()
		_commit_help(DuelInterventions.Plan.new())
		return
	_state = _State.INTERVENING
	_offer_help()


func _offer_help() -> void:
	_emit_interveners()
	interventions_offered.emit(_helper, _help.rows(_helper))


## Quanto vale l'intervento del mostro: di meno se nel round ha già agito.
func help_factor(fighter: int) -> float:
	return _fruits.help_share(fighter, _stats.help_share(fighter) if config.guard_on() and _acted[fighter] == 1 and not _passives.guards_whole(fighter) else 1.0)


func _emit_interveners() -> void:
	var can: PackedByteArray = PackedByteArray()
	var done: PackedByteArray = PackedByteArray()
	for i: int in _setup.fighters.size():
		can.append(1 if _help.can(i) else 0)
		done.append(1 if _help.done.has(i) else 0)
	if config.guard_on():
		help_strength_changed.emit(PackedFloat32Array(range(_setup.fighters.size()).map(help_factor)))
	interveners_changed.emit(can, done, _helper)


func _select_helper(step: int) -> void:
	var count: int = _setup.fighters.size()
	for k: int in range(1, count) if step != 0 else []:
		var other: int = posmod(_helper + k * signi(step), count)
		if _help.can(other):
			_helper = other
			_offer_help()
			return


func _choose_intervention(choice: int) -> void:
	if choice < 0 or choice > _setup.fighters[_helper].moves.size():
		return
	if choice == 0:
		_commit_help(DuelInterventions.Plan.new())
		return
	var plan: DuelInterventions.Plan = _help.plan_of(_helper, choice)
	if not _help.blocked(plan).is_empty():
		return
	if _blows.spread == DuelBlows.Spread.HIDDEN and _help.needs_cover(plan):
		_state = _State.COVERING
		_cover_choice = choice
		_cover_rows = _help.covers(_helper, choice)
		covers_offered.emit(_helper, choice, _cover_rows)
		return
	_commit_help(plan)


# Al buio: chi si copre, o indietro.
func _choose_cover(index: int) -> void:
	if index < 0 or index >= _cover_rows.size():
		return
	var who: int = _cover_rows[index].cover
	if who == DuelInterventions.Row.GO_BACK:
		_state = _State.INTERVENING
		_offer_help()
		return
	_help.aimed = who
	# Coi numeri di chi si copre: sul domatore qualcuno vale diverso.
	_commit_help(_help.plan_of(_helper, _cover_choice), int(_blows.is_guessed()))


# guess = al buio, se chi si copre è quello giusto (-1 = non si copre nessuno).
func _commit_help(plan: DuelInterventions.Plan, guess: int = -1) -> void:
	_state = _State.WAITING
	_helper = -1
	var hidden: bool = _blows.spread == DuelBlows.Spread.HIDDEN
	if hidden:
		darkness_changed.emit(false, guess)
		boss_target_changed.emit(_target)
	if plan.fighter >= 0:
		_relics.intervened()
	_help.commit(plan)
	_emit_interveners()
	intervention_confirmed.emit(plan.fighter, plan.choice, plan.data.style if plan.data != null else -1, plan.element, _help.aimed)
	# Chi si mette in mezzo prende i colpi al posto del bersaglio.
	var who: int = _blows.victims(0, _help.hit_by(plan))[-1] if hidden else _help.hit_by(plan)
	if who != _target + 1:
		_target = who - 1
		hits_moved.emit(who)
		if _blows.spread == DuelBlows.Spread.SCATTERED:
			var moved: PackedInt32Array = PackedInt32Array()
			for hit: int in _impacts.size():
				moved.append(_blows.victims(hit, who)[-1])
			blows_told.emit(_blows.spread, moved)
	_wait_scene(_start_hits)


# I colpi arrivano uno per uno, senza niente da premere.
func _advance_hits() -> void:
	for hit: int in _impacts.size():
		if _state != _State.BOSS_ATTACK:
			return
		if _hits[hit] == _Hit.DONE:
			continue
		var left: float = _impacts[hit] - _attack_time
		if hits_itself(hit):
			if left <= 0.0:
				_hit_self(hit)
				_help.hit_thrown()
			continue
		if _ring_shown[hit] == 0 and left <= _attack.ring_seconds:
			_ring_shown[hit] = 1
			var color: Color = _attack.type.color if _attack.type != null else Color.WHITE
			hit_launched.emit(hit, maxf(left, 0.0), color)
			if (_rule.sweeping or _blows.shields_all()) and not _help.is_lost(hit):
				var others: PackedInt32Array = PackedInt32Array()
				for other: int in _rule.swept(_target + 1) if not _blows.shields_all() else _swept_too(hit):
					others.append(other - 1)
				sweep_launched.emit(others, maxf(left, 0.0))
		if left <= 0.0:
			_take(hit)
	if _state == _State.BOSS_ATTACK and not _hits.has(_Hit.PENDING):
		_finish_attack()


## Vero se quel colpo il boss confuso lo dà a sé stesso.
func hits_itself(hit: int) -> bool:
	return hit < _self_hits.size() and _self_hits[hit] == 1


## Vero se l'attacco in corso è quello speciale.
func is_special() -> bool:
	return _special_now


## Quanto toglie al primo attacco del turno un boss impacciato (rallentato da chi ha tanta
## Affinità, di più).
func slow_cut() -> float:
	return DuelStats.firm(config.slowed_cut, _states.power_of(TypeData.ElementState.SLOW)) if _slowed_now else config.slowed_cut


## Vero se il boss è impacciato: il suo primo attacco del turno fa meno male.
func boss_is_slow() -> bool:
	return _dazed_now or _slowed_now


## Che posto ha l'attacco in corso nel turno del boss, da 0.
func attack_index() -> int:
	return _attack_index


func has_shield(target: int) -> bool:
	return _shield if target == 0 else _fighter_shield[target - 1] == 1


## Quanto toglie un colpo dell'attacco in corso al bersaglio (0 = domatore, i+1
## = mostro i), prima di scudi e barriere. share: la parte che passa dopo gli
## interventi.
func hit_size(target: int, share: float) -> int:
	share *= _blows.share() * _bouts.head_share() * _kin.cloud_share() * _shore.tide_share() * _duet.muzzle_share()
	var damage: float = _boss_dealt_multiplier() * (1.0 + config.rushed_damage_bonus if _ring_rush < 1.0 else 1.0)
	if target == 0:
		damage *= _moves.tamer_taken_multiplier() * _moves.guard_share(-1)
		if _attack.tamer_life_share > 0.0:
			# L'attacco speciale non passa mai la sua parte, neanche potenziato. Con gli occhi
			# spezzati è più debole.
			return roundi(_tamer_max_hp * _attack.tamer_life_share * minf(damage, 1.0) * share / maxf(_setup.special_ease, 1.0))
		return roundi(_attack.damage_per_hit * damage * share * _troupe.air_share() * _shore.castle_share() * _duet.sign_share())
	var i: int = target - 1
	if _misses_flesh(i):
		return 0
	damage *= _fruits.lure_share(i)
	damage *= _attack.damage_per_hit * config.monster_hit(_setup.fighters.size(), _bench.at_start) * _stats.monster_hit() * _moves.guard_share(i) * _passives.crust_share(i) * _wiles.parents_share(i) * _kin.sitter_share(i) * _shore.drum_share(i)
	if _taunt_now != null and i == _taunter and _taunt_now.amount > 0.0:
		damage *= _moves.taunt_share()
	var cut: float = _defense_cut[i] if _attack.physical else _magic_cut[i]
	return roundi(MonsterStatsConfig.damage_to_monster(damage * share, _attack.type, _setup.fighters[i].elements(), cut, chart))


# Un colpo arriva (o non arriva), poi il boss paga quello che gli costa tirarlo.
func _take_with_help(hit: int) -> void:
	_hits[hit] = _Hit.DONE
	if _blows.spread == DuelBlows.Spread.SCATTERED:
		_target = _blows.victims(hit, _help.hit_by(_help.plan))[-1] - 1
		hit_turned.emit(_target + 1)
	if _help.is_lost(hit) or (_spared and _target < 0):
		hit_resolved.emit(hit, Defense.LOST, 0)
		if not _help.is_lost(hit):
			_after_hit()
		return
	if not (_sweep_all(hit) if _blows.shields_all() else _sweep()):
		return
	var target: int = _target + 1
	if _target >= 0 and is_fighter_down(_target):
		hit_resolved.emit(hit, Defense.TAKEN, 0)
		_after_hit()
		return
	if _target >= 0 and _misses_flesh(_target):
		hit_resolved.emit(hit, Defense.BLOCKED, 0)
		_swallow(_target)
		_after_hit()
		return
	# Nel vapore il domatore non lo trova: gli altri di una spazzata l'hanno già presa.
	if target == 0 and _reactions.hides_tamer():
		hit_resolved.emit(hit, Defense.LOST, 0)
		_after_hit()
		return
	var full: int = hit_size(target, _help.share_of(_help.plan, target))
	_land_hit(hit, full)


# Il colpo sul mostro i non gli toglie niente: è della sua resistenza (Mangia tutto), va su un pezzo di lui, o a vuoto.
func _misses_flesh(i: int) -> bool:
	return _passives.eats(i) or _troupe.swaps(i) or _shore.dodges(i)


func _swallow(i: int) -> void:
	_passives.ate(i)
	_troupe.swapped(i)
	_shore.dodged(i)


# L'attacco che prende tutti: lo stesso colpo, più piccolo, su chi non è il bersaglio.
# Falso = il duello è finito qui.
func _sweep() -> bool:
	for other: int in _rule.swept(_target + 1):
		if _misses_flesh(other - 1):
			fighter_swept.emit(other - 1, 0)
			_swallow(other - 1)
			continue
		_passives.was_touched(other)
		_passives.cover_touched(other)
		if has_shield(other):
			_break_shield(other)
			fighter_swept.emit(other - 1, 0)
			continue
		var damage: int = _passives.shared_pain(other - 1, _help.absorb(other, _rule.swept_damage(other)), false)
		fighter_swept.emit(other - 1, damage)
		_drain(other - 1, damage, false)
		if is_over():
			return false
	return true


# Chi prende una spazzata oltre al domatore.
func _swept_too(hit: int) -> PackedInt32Array:
	var others: PackedInt32Array = _blows.victims(hit, 0)
	others.remove_at(others.size() - 1)
	return others


# La spazzata: ogni mostro in piedi la prende come il domatore, che è l'ultimo. L'intervento li protegge
# tutti. Falso = il duello è finito qui.
func _sweep_all(hit: int) -> bool:
	for other: int in _swept_too(hit):
		if _misses_flesh(other - 1):
			fighter_swept.emit(other - 1, 0)
			_swallow(other - 1)
			continue
		var full: int = hit_size(other, _help.share_of(_help.plan, other))
		_told_guard(other, full)
		var damage: int = _moves.absorb(full)
		if is_over():
			return false
		if damage > 0 and has_shield(other):
			_break_shield(other)
			fighter_swept.emit(other - 1, 0)
			continue
		damage = _passives.shared_pain(other - 1, _help.absorb(other, damage), _help.plan.holds)
		_landed = true
		fighter_swept.emit(other - 1, damage)
		_drain(other - 1, damage, _help.plan.holds)
		if is_over():
			return false
		_help.hit_taken(other, full)
		if is_over():
			return false
	return true


# Chi ha una protezione che toglie una parte del danno (Ironclad): anche lei ferma il colpo.
func _told_guard(target: int, full: int) -> void:
	_passives.cover_touched(target)
	if full <= 0:
		return
	_passives.was_touched(target)
	var braced: bool = _taunt_now != null and target - 1 == _taunter and _taunt_now.amount > 0.0 and _taunt_now.amount < 1.0
	if _moves.guard_share(target - 1) < 1.0 or braced:
		_interlocks.stopped()
		_moves.guard_struck(target)


func _break_shield(target: int) -> void:
	_interlocks.stopped()
	if target == 0:
		_shield = false
		shield_changed.emit(false)
	else:
		_fighter_shield[target - 1] = 0
		fighter_shield_changed.emit(target - 1, false)


# full: quanto farebbe il colpo; lo fermano prima le barriere, poi gli scudi (deciso con
# Davide: si consuma prima il muro).
func _land_hit(hit: int, full: int) -> void:
	var target: int = _target + 1
	var shielded: bool = has_shield(target)
	_told_guard(target, full)
	if target == 0 and full > 0:
		_troupe.air_used()
		_shore.castle_hit()
		_duet.sign_hit()
	if target == 0 and full > 0 and not shielded:
		full = roundi(full * _relics.cushion())
		_relics.cushion_used()
		var guards: PackedFloat32Array = _fruits.cushions()
		if not guards.is_empty():
			full = roundi(full * guards[0])
			_fruits.cushion_used()
	var damage: int = _moves.absorb(full)
	if is_over():
		return
	if shielded and damage > 0:
		_break_shield(target)
		hit_resolved.emit(hit, Defense.BLOCKED, 0)
		_after_hit()
		return
	damage = _help.absorb(target, damage)
	if damage <= 0 and full > 0:
		hit_resolved.emit(hit, Defense.BLOCKED, 0)
	elif target == 0 and damage > 0 and _quartet.passer() >= 0:
		var passer: int = _quartet.passer()
		damage = roundi(damage * _quartet.passes_share(passer))
		_quartet.let_pass(passer)
		if damage > 0:
			_hurt_tamer(hit, damage)
		else:
			hit_resolved.emit(hit, Defense.BLOCKED, 0)
	elif target == 0:
		_hurt_tamer(hit, damage)
	else:
		_hurt_target(hit, _target, damage)
	if is_over():
		return
	_help.hit_taken(target, full)
	if is_over():
		return
	var part: int = _help.split_now()
	if part > 0:
		hurt_fighter(_help.plan.fighter, part)
	elif _help.plan.split > 0.0 and _target != _help.plan.fighter:
		_troupe.swapped(_help.plan.fighter)
		_shore.dodged(_help.plan.fighter)
	if damage > 0 and not is_over():
		_moves.tamer_was_hit()
	_after_hit()


func _after_hit() -> void:
	if is_over():
		return
	_moves.toll_hit()
	_help.hit_thrown()


## Vero se il prossimo colpo mortale lascerebbe il domatore in piedi con 1 di vita.
func can_stand() -> bool:
	return config.last_stand and not _stand_used


# Il domatore prende il colpo. Se è mortale lo salva la medusa pronta, poi l'ultima
# salvezza; se no è finita.
func _hurt_tamer(hit: int, damage: int) -> void:
	_landed = true
	_passives.tamer_struck()
	if _tamer_hp - damage > 0:
		_tamer_hp -= damage
		hit_resolved.emit(hit, Defense.TAKEN, damage)
		tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
		return
	# La medusa pronta viene prima.
	var rescuer: int = _rescuer() if _passives.guarded() == 0 else -1
	if rescuer >= 0:
		_tamer_hp = maxi(ceili(_tamer_max_hp * _setup.fighters[rescuer].monster.rescue_hp_fraction), 1)
		hit_resolved.emit(hit, Defense.TAKEN, damage)
		tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
		_revert_to_first_stage(rescuer, true)
		return
	if can_stand():
		_stand_used = true
		_spared = true
		var lost: int = _tamer_hp - 1
		_tamer_hp = 1
		hit_resolved.emit(hit, Defense.TAKEN, lost)
		tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
		tamer_stood.emit()
		return
	_tamer_hp = 0
	hit_resolved.emit(hit, Defense.TAKEN, damage)
	tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
	_end(false)


# Il colpo va a segno sul mostro mirato.
func _hurt_target(hit: int, i: int, damage: int) -> void:
	_landed = true
	var stands: bool = _help.plan.holds and (i + 1 == _help.aimed or _blows.shields_all())
	# Messa a terra: ne prende una parte uguale ognuno.
	var others: PackedInt32Array = _kin.splits(i) if damage > 0 else PackedInt32Array()
	var part: int = roundi(damage / float(others.size() + 1))
	if not others.is_empty():
		_kin.tell_split()
	damage = _passives.shared_pain(i, part, stands)
	hit_resolved.emit(hit, Defense.TAKEN, damage)
	_drain(i, damage, stands)
	for other: int in others:
		if not is_over():
			hurt_fighter(other, part)


## Un mostro perde vita fuori dal colpo mirato.
func hurt_fighter(i: int, damage: int) -> void:
	if damage <= 0 or is_fighter_down(i):
		return
	damage = _passives.shared_pain(i, damage, false)
	fighter_paid.emit(i, damage)
	_drain(i, damage, false)


# stands: non può andare KO (gli resta 1).
func _drain(i: int, damage: int, stands: bool) -> void:
	var left: float = _life[i] - damage
	if stands:
		left = maxf(left, minf(_life[i], 1.0))
	# La medusa pronta a zero non va KO: salva sé stessa.
	if left <= 0.0 and i == _rescuer():
		_troupe.wounded(_life[i])
		_revert_to_first_stage(i, false)
		return
	# O salva il compagno che le hanno detto di proteggere.
	if left <= 0.0 and i + 1 == _passives.guarded():
		var angel: int = _passives.angel()
		_troupe.wounded(_life[i])
		_life[i] = maxf(ceilf(_max_life[i] * _setup.fighters[angel].monster.rescue_hp_fraction), 1.0)
		fighter_life_changed.emit(i, _life[i], _max_life[i])
		passive_worked.emit(angel, _passives.of(angel), "salva %s" % _setup.fighters[i].monster.name_at(_stage_now[i] - 1))
		_revert_to_first_stage(angel, false)
		return
	# Duro a cadere: la corazza si rompe al posto suo.
	var before: float = _life[i]
	if left <= 0.0 and _life[i] > 0.0 and _passives.is_tough(i):
		left = _passives.scrap_life(i)
		_passives.shed(i)
	elif left <= 0.0 and _life[i] > 0.0 and _troupe.stands_up(i):
		# La planaria: i pezzi pronti prendono il suo posto.
		left = _troupe.piece_life(i)
		_troupe.use_pieces(i)
	elif left <= 0.0 and _life[i] > 0.0 and _duet.drops_tail(i):
		# Il geco: il colpo prende la coda, e lui non si fa niente.
		left = before
		damage = 0
		_duet.tail_dropped(i)
	_life[i] = maxf(left, 0.0)
	_troupe.wounded(before - _life[i])
	fighter_life_changed.emit(i, _life[i], _max_life[i])
	if damage > 0:
		_passives.was_hurt(i)
		_fruits.was_hurt(i)
		_bouts.was_hurt(i)
	_fall_if_empty(i)


## Il prezzo di un intervento: il mostro perde vita, ma non cade per questo.
func pay_fighter_life(i: int, amount: float) -> void:
	var before: float = _life[i]
	_life[i] = maxf(_life[i] - amount, minf(_life[i], 1.0))
	fighter_paid.emit(i, roundi(before - _life[i]))
	fighter_life_changed.emit(i, _life[i], _max_life[i])
	_troupe.paid(i, before - _life[i])


## La marea: il bersaglio riprende amount di vita; se era caduto con questo
## attacco si rialza.
func turn_back(target: int, amount: float) -> void:
	# Chi è caduto si rialza sempre, almeno con un punto.
	if target > 0 and is_fighter_down(target - 1):
		amount = maxf(amount, 1.0)
	if amount < 1.0:
		return
	if target == 0:
		var before: int = _tamer_hp
		_tamer_hp = mini(_tamer_hp + roundi(amount), _tamer_max_hp)
		tamer_healed.emit(_tamer_hp - before)
		tamer_hp_changed.emit(_tamer_hp, _tamer_max_hp)
		return
	var i: int = target - 1
	if is_fighter_down(i):
		_fighter_down[i] = 0
		fighter_revived.emit(i)
	_life[i] = minf(_life[i] + roundf(amount), _max_life[i])
	fighter_life_changed.emit(i, _life[i], _max_life[i])


# Quello che le mosse lasciano al boss quando un attacco è finito: dopo l'intervento, che
# deve valere quanto la sua carta aveva promesso.
func _attack_leaves() -> void:
	_moves.attack_over()
	_bait_over()
	var tamer: bool = _passives.is_tamer_struck()
	_passives.attack_over()
	_lines.attacked(standing(), _passives.hurt_now(), tamer, _blows.attacked())
	_passives.settled(tamer or not _passives.hurt_now().is_empty())
	_quartet.attack_over()
	_bouts.attack_over()
	_kin.attack_over()
	if not is_over():
		_troupe.attack_over()
	if not is_over():
		_shore.attack_over()
		_duet.attack_over()


## Chi è in piedi (1 = sì).
func standing() -> PackedByteArray:
	return PackedByteArray(range(_setup.fighters.size()).map(func(i: int) -> int: return 0 if is_fighter_down(i) else 1))


# Chi si era preso l'attacco al posto degli altri è ancora in piedi: il boss resta com'è
# scritto nella mossa (Scapegoat).
func _bait_over() -> void:
	var bait: DuelMoveEffect = _bait_left
	_bait_left = null
	if bait != null and bait.tick_state != TypeData.ElementState.NONE and _taunter >= 0 and not is_fighter_down(_taunter) and not is_over():
		move_struck.emit(_moves.taunt_move)
		_states.apply(bait.tick_state, bait.tick_amount, false, 0, 0.0, _moves.taunt_power)
		_emit_states()


# Finiti i colpi: il miele, poi quello che fa l'intervento, poi la pausa.
func _finish_with_help() -> void:
	if _taunt_now != null and _taunt_now.heal > 0.0 and _taunter >= 0 and not is_fighter_down(_taunter):
		heal_all(_moves.taunt_heal())
	_taunt_now = null
	_rule.attack_over(_special_now)
	_special_now = false
	if _help.has_ending():
		intervention_ending.emit(_help.plan.fighter, _help.plan.choice, _help.plan.element)
		_wait_scene(_settle_help)


func _settle_help() -> void:
	_state = _State.BOSS_GAP
	_gap_left = config.attack_gap_seconds
	_help.settle()
	_attack_leaves()


# --- Attacco speciale e "nel mirino" ---

func _special_due() -> bool:
	return _special_warned and _special_round == _round and _attacks_done == 0


# All'inizio del turno del giocatore: il boss si carica, e arriva in questo giro.
func _warn_special() -> void:
	if _special_round != _round or _special_round <= 0:
		return
	# A terra dal suo stesso turno: si carica appena si rialza.
	if _down:
		_special_round += 1
		return
	_special_warned = true
	special_warned.emit(boss.special, true)
	_bouts.boss_charged()
	_duet.boss_charged()


# È andato a terra: l'attacco speciale è perso, e il conto riparte da qui.
func _lose_special() -> void:
	if not _special_warned:
		return
	_special_warned = false
	_special_round = _round + config.special_every
	special_warned.emit(boss.special, false)


func _emit_threat() -> void:
	if not config.interventions:
		return
	var target: int = -1
	if boss_will_attack():
		target = 0 if _special_warned else _next_target(true) + 1
		var next: BossAttackData = _rule.coming(_attack_cursor)
		var spread: DuelBlows.Spread = DuelBlows.spread_of(boss, next)
		var all_on_one: bool = target > 0 and (target == _reactions.rooted() + 1 or (spread == DuelBlows.Spread.SCATTERED and target == _fruits.lured() + 1))
		if not _special_warned and not all_on_one and spread != DuelBlows.Spread.ONE:
			target = THREAT_ALL
		if not _special_warned and _rule.darkens():
			target = THREAT_UNKNOWN
	if target != _threat:
		_threat = target
		threat_changed.emit(target)


# Chi si tira addosso il prossimo attacco: provoca, lo tiene d'occhio (Radici), è all'amo (-1 = nessuno).
func _lure() -> int:
	if _moves.taunt_by >= 0 and _targetable(_moves.taunt_by):
		return _moves.taunt_by
	if _reactions.rooted() >= 0:
		return _reactions.rooted()
	if _passives.provoker() >= 0 and (not _help.is_boss_turn() or _attack_index == 0):
		return _passives.provoker()
	if _troupe.led() >= 0:
		return _troupe.led()
	return _moves.hooked_by if _moves.is_hooked() and _targetable(_moves.hooked_by) else -1


# Chi colpisce (-1 = il domatore), con gli interventi: chi provoca, chi lo tiene
# all'amo, poi un attacco ogni tamer_target_every sul domatore. Sui mostri: il
# primo del turno su chi gli ha fatto più danno, gli altri su chi sta peggio.
# only_look: senza consumare niente (per "nel mirino").
func _next_target(only_look: bool) -> int:
	# Le stesse precedenze di _lure.
	if _moves.taunt_by >= 0:
		var taunter: int = _moves.taunt_by
		if not only_look:
			_moves.taunt_by = -1
		if _targetable(taunter):
			if not only_look:
				_taunt_now = _moves.taunt
				_taunter = taunter
			return taunter
	if _reactions.rooted() >= 0:
		return _reactions.rooted()
	if _fruits.lured() >= 0:
		return _fruits.lured()
	if (only_look or _attack_index == 0) and _passives.provoker() >= 0:
		return _passives.provoker()
	# Lead by the Nose: il primo attacco del turno va dove dice la vespa.
	if _troupe.led() >= 0:
		return _troupe.led()
	if _moves.is_hooked() and _targetable(_moves.hooked_by):
		return _moves.hooked_by
	var every: int = config.tamer_target_every
	var on_tamer: bool = every > 0 and _boss_attack_count % every == every - 1
	if not only_look:
		_boss_attack_count += 1
	if on_tamer and not _reactions.hides_tamer(only_look):
		# Una spazzata e i pugni prendono anche lui: nessuno può mettersi davanti.
		var next: BossAttackData = _rule.coming(_attack_cursor) if only_look else _attack
		return _moves.stands_before(only_look) if DuelBlows.spread_of(boss, next) == DuelBlows.Spread.ONE else -1
	var best: int = -1
	# Salta su!: chi è in volo il boss non lo raggiunge.
	var flown: int = _passives.in_flight()
	if only_look or _attack_index == 0:
		for i: int in _dealt_by.size():
			# Chi sta lontano il boss lo nota di meno.
			if _targetable(i) and i != flown and not _wiles.shuns(i) and not _bouts.shuns(i) and _dealt_by[i] * _stats.notice(i) * _fruits.notice(i) > (_dealt_by[best] * _stats.notice(best) * _fruits.notice(best) if best >= 0 else 0.0):
				best = i
	if best >= 0:
		return _passives.steps_in(best, only_look)
	for i: int in _life.size():
		if _targetable(i) and i != flown and not _wiles.shuns(i) and not _bouts.shuns(i) and (best < 0 or _life[i] / _max_life[i] < _life[best] / _max_life[best]):
			best = i
	return _passives.steps_in(best, only_look)


# --- Famiglie delle mosse ---

# Le mosse che restano fanno danno all'inizio del turno del boss. Falso se
# il boss è morto così (il duello è finito).
func _tick_lingers() -> bool:
	if _lingers.is_empty():
		return true
	for linger: Dictionary in _lingers:
		linger["turns"] -= 1
		var damage: int = _damage(config.linger_tick_damage, linger["power"], linger["element"])
		hurt_boss(damage)
		linger_ticked.emit(damage, linger["element"], null)
	_lingers = _lingers.filter(func(linger: Dictionary) -> bool: return linger["turns"] > 0)
	linger_changed.emit(_lingers.size())
	emit_boss_hp()
	return not is_over()


# --- Vita dei mostri: stati, bersagli della Difesa, medusa (passo V10) ---

## Da collegare al segnale target_chosen dell'interfaccia: il bersaglio della
## mossa di Difesa che aspetta (0 = domatore, 1..N = i mostri, l'ultima voce =
## indietro, torna alla lista delle mosse).
func on_support_target_chosen(target: int) -> void:
	if _state != _State.TARGETING:
		return
	if _pending_order != null:
		_choose_rescue(target)
		return
	var fighter: DuelFighter = _setup.fighters[_actor]
	var choice: int = _pending_choice
	var count: int = _setup.fighters.size()
	if target == count + 1:
		_pending_choice = -1
		_offer()
		return
	if target < 0 or target > count or not _target_usable(fighter, choice, target):
		return
	_pending_choice = -1
	_launch(choice, target)


func _choose_rescue(target: int) -> void:
	var row: DuelOrders.Row = _pending_order
	if target == _setup.fighters.size() + 1:
		_pending_order = null
		# "Indietro" torna alla domanda di prima.
		if _entrants.is_empty():
			_offer_orders()
		else:
			_show_orders(_entrants)
	elif row.lives.has(target):
		_pending_order = null
		_entrant = row.entrant
		_give_order(row.order, target)


# Le voci del bersaglio di una Difesa: dove serve.
func _offer_targets(fighter: DuelFighter, choice: int) -> void:
	var usable: PackedByteArray = PackedByteArray()
	for target: int in _setup.fighters.size() + 1:
		usable.append(1 if _target_usable(fighter, choice, target) else 0)
	_emit_targets(_actor, choice, usable, _passives.picks_eye(_actor, choice))


# "Su chi?": il domatore, i mostri, indietro. who = chi sta scegliendo.
# eye = il secondo occhio: il posto di chi sceglie è il boss.
func _emit_targets(who: int, choice: int, usable: PackedByteArray, eye: bool = false) -> void:
	var names: PackedStringArray = PackedStringArray(["Domatore"])
	for i: int in _setup.fighters.size():
		var other: DuelFighter = _setup.fighters[i]
		var label: String = other.monster.name_at(_stage_now[i] - 1)
		if is_fighter_down(i):
			label += " (KO)"
		names.append("Il boss" if eye and i == who else label)
	names.append("Indietro")
	usable.append(1)
	var aims: PackedInt32Array = PackedInt32Array(range(_setup.fighters.size() + 1))
	if eye:
		aims[who + 1] = AIM_BOSS
	aims.append(AIM_BOSS)
	choice_aims_offered.emit(aims)
	support_targets_offered.emit(who, choice, names, usable)


# Se la voce choice (una Difesa) serve sul bersaglio target (0 = domatore, i+1 = mostro i):
# una cura su chi non ha la vita piena (o è KO), uno scudo su chi non ce l'ha
# (e non è KO).
func _target_usable(fighter: DuelFighter, choice: int, target: int) -> bool:
	if _is_dig(fighter, choice):
		# Da sola, o con chi deve ancora agire.
		return target == _actor + 1 or (target > 0 and _passives.is_carriable(target - 1))
	if _passives.picks_eye(_actor, choice):
		return target == 0 or not is_fighter_down(target - 1)
	var data: DuelMoveData = _version(fighter, choice)
	if data != null:
		return _moves.target_usable(data, target)
	var move: TechniqueData = fighter.moves[choice - 1]
	if target == 0:
		return _tamer_hp < _tamer_max_hp if _heals(move) else not _shield
	var i: int = target - 1
	if i < 0 or i >= _life.size():
		return false
	if _heals(move):
		return is_fighter_down(i) or _life[i] < _max_life[i]
	return not is_fighter_down(i) and _fighter_shield[i] == 0


# Dopo una mossa che colpisce: lo stato del suo elemento (Colpo, Raffica,
# Resta), lo stordito o il terrore delle mosse di controllo, la provocazione
# delle mosse esca.
func _after_move(move: TechniqueData, family: DuelConfig.Family) -> void:
	if not config.element_states:
		return
	if family == DuelConfig.Family.STRIKE or family == DuelConfig.Family.FLURRY or family == DuelConfig.Family.LINGER:
		_states.apply(move.element_state())
	if move.stun_seconds > 0.0 or move.terror_seconds > 0.0 or move.effect == TechniqueData.Effect.STUN:
		_states.apply(TypeData.ElementState.SLOW if on_guard() else DuelStates.STUNNED)
	if move.gesture == TechniqueData.Gesture.LURE:
		_moves.taunt = null
		_moves.taunt_by = _actor
	_emit_states()


func _emit_states() -> void:
	_troupe.look_at_states()
	# Il carico dice anche quanto farà la prossima scarica: nel giro ognuna cresce.
	var names: PackedStringArray = _states.names({TypeData.ElementState.CHARGED: ": scarica da %d" % _moves.next_discharge()})
	if on_guard():
		names.append("in guardia")
	boss_states_changed.emit(names)


# Confuso: il colpo hit dell'attacco lo prende lui.
func _hit_self(hit: int) -> void:
	_hits[hit] = _Hit.DONE
	var damage: int = roundi(_attack.damage_per_hit * config.confused_self_multiplier * _side_multiplier())
	hurt_boss(damage)
	hit_resolved.emit(hit, Defense.SELF, damage)
	boss_state_damage.emit("si colpisce", damage)
	emit_boss_hp()
	_moves.toll_hit()


# Quanto danno in più prende il boss dalle cose che non sono colpi della
# squadra (bruciatura, scariche, i colpi che si dà da solo).
func _side_multiplier() -> float:
	if config.move_versions:
		return (1.0 + _moves.open_bonus(false, false)) * _reactions.passes()
	return _downed_multiplier() * _vulnerable_multiplier() * _reactions.passes()


# Quanto danno fa il boss (indebolito: meno; corrotto: di più).
func _boss_dealt_multiplier() -> float:
	var multiplier: float = _setup.boss_damage_multiplier
	if _states.has(TypeData.ElementState.WEAKENED):
		multiplier *= _states.weakened_share
	if _states.has(TypeData.ElementState.CORRUPTED):
		multiplier *= config.corrupted_dealt_multiplier
	return multiplier * (1.0 - _moves.attack_cut) * _reactions.dealt_times() * _kin.weight_share()


# Chi può salvare (sé stesso o il domatore) adesso: un mostro in piedi
# arrivato allo stadio da cui lo fa (la medusa allo stadio 3); -1 = nessuno.
func _rescuer() -> int:
	for i: int in _stage_now.size():
		var from_stage: int = _setup.fighters[i].monster.rescue_from_stage
		if from_stage > 0 and _stage_now[i] >= from_stage and not is_fighter_down(i):
			return i
	return -1


# La medusa torna allo stadio 1 (come nella partita): la vita massima perde il
# salto dell'evoluzione e torna piena. Il potere è consumato: nel duello non
# ricresce. Mosse e Potenza restano quelle di prima (semplificazione).
func _revert_to_first_stage(i: int, saved_tamer: bool) -> void:
	var fighter: DuelFighter = _setup.fighters[i]
	if _stats.knows(i):
		# I punti degli stadi (non quelli della strada: qui non si sa più quale era).
		var wide: MonsterStatsConfig = config.wide_stats
		_max_life[i] = maxf(_max_life[i] - wide.wide_life(wide.stage_points * (_stage_now[i] - 1) * wide.point_share), 1.0)
	elif config.monster_stats != null:
		var stats: MonsterStatsConfig = config.monster_stats
		var base: float = stats.max_life(fighter.monster.life, 0.0)
		_max_life[i] = maxf(_max_life[i] - base * stats.evolution_jump * (_stage_now[i] - 1), 1.0)
	_stage_now[i] = 1
	_life[i] = _max_life[i]
	fighter_stage_changed.emit(i, 1)
	fighter_life_changed.emit(i, _life[i], _max_life[i])
	fighter_saved.emit(i, saved_tamer)
	_passives.tell_tags()


## Lo stadio di adesso del mostro fighter (per le viste e le prove).
func fighter_stage(fighter: int) -> int:
	return _stage_now[fighter] if fighter >= 0 and fighter < _stage_now.size() else 1


# --- Voci della lista ---

# La versione da duello della voce, o null (attacco base, Scava, famiglie).
func _version(fighter: DuelFighter, choice: int) -> DuelMoveData:
	return _moves.version_of(fighter.moves[choice - 1]) if choice > 0 and choice <= fighter.moves.size() else null


# Quante voci ha il mostro: attacco base, mosse, e Scava per chi ce l'ha.
func _choice_count(fighter: int) -> int:
	var line: DuelLineData = _lines.line(fighter)
	return _setup.fighters[fighter].moves.size() + (2 if line != null and line.dig_gain > 0 else 1)


func _is_dig(fighter: DuelFighter, choice: int) -> bool:
	return choice > fighter.moves.size()


func _choice_name(fighter: DuelFighter, choice: int) -> String:
	if choice == 0:
		return BASE_ATTACK_NAME
	return _lines.line(_actor).dig_name if _is_dig(fighter, choice) else fighter.moves[choice - 1].display_name


# A chi serve una voce: tutta la squadra, o (anche per chi la usa) il boss. Le
# mosse per uno solo chiedono il bersaglio dopo.
func _aim_of(fighter: DuelFighter, choice: int) -> int:
	if choice == 0 or _is_dig(fighter, choice):
		return AIM_BOSS
	var data: DuelMoveData = _version(fighter, choice)
	var squad: bool = data.serves_squad() if data != null else _choice_family(fighter, choice) == DuelConfig.Family.BOOST
	return AIM_SQUAD if squad else AIM_BOSS


func _choice_hits_boss(fighter: DuelFighter, choice: int) -> bool:
	if _is_dig(fighter, choice):
		return false
	var data: DuelMoveData = _version(fighter, choice)
	return data.strikes() if data != null else _hits_boss(_choice_family(fighter, choice))


## Vero se la voce riposa in questo giro (le mosse pesanti, dopo l'uso).
func is_resting(fighter: int, choice: int) -> bool:
	return (_rest.get(Vector2i(fighter, choice), 0) as int) >= _round


# Vero se la voce si può usare adesso: il Focus basta, non riposa e non
# sarebbe sprecata (uno scudo con lo scudo già attivo, una cura a vita piena).
func _usable(fighter: DuelFighter, choice: int) -> bool:
	var cost: float = _choice_cost(fighter, choice)
	if (cost > purse() and _passives.debt(_actor, cost) <= 0) or is_resting(_actor, choice):
		return false
	return _wasted_reason(fighter, choice).is_empty()


# Perché la voce sarebbe sprecata adesso (vuoto = non lo è).
func _wasted_reason(fighter: DuelFighter, choice: int) -> String:
	if choice == 0:
		return ""
	if _is_dig(fighter, choice):
		return "è già sottoterra" if _under[_actor] == 1 else ""
	var stuck: String = _passives.blocks(_actor, choice)
	if not stuck.is_empty():
		return stuck
	var data: DuelMoveData = _version(fighter, choice)
	if data != null:
		return _moves.wasted_reason(_actor, data)
	if _choice_family(fighter, choice) != DuelConfig.Family.DEFENSE:
		return ""
	# Vita dei mostri (V10): serve se serve su almeno un bersaglio.
	for target: int in _setup.fighters.size() + 1:
		if _target_usable(fighter, choice, target):
			return ""
	return "nessuno da curare" if _heals(fighter.moves[choice - 1]) else "scudi già attivi"


func _choice_family(fighter: DuelFighter, choice: int) -> DuelConfig.Family:
	return DuelConfig.Family.STRIKE if choice == 0 else config.family_of(fighter.moves[choice - 1])


func _hits_boss(family: DuelConfig.Family) -> bool:
	return family != DuelConfig.Family.DEFENSE and family != DuelConfig.Family.BOOST


func _heals(move: TechniqueData) -> bool:
	return move.heal_fraction > 0.0 or move.effect == TechniqueData.Effect.REWIND


# In quanti colpi si divide una Raffica.
func _flurry_hits(move: TechniqueData) -> int:
	var hits: int = config.flurry_default_hits
	if move.hits > 1:
		hits = move.hits
	elif move.chain_jumps > 0:
		hits = move.chain_jumps + 1
	return clampi(hits, 1, maxi(config.flurry_max_hits, 1))


# La nota della riga; se manca il Focus dice prima quanto, e non promette di chiudere.
func _row_note(fighter: DuelFighter, choice: int, cast: DuelMoves.Cast) -> String:
	var note: String = _choice_note(fighter, choice, cast)
	if is_resting(_actor, choice) or not _wasted_reason(fighter, choice).is_empty():
		return note
	if choice == 0 or (cast != null and cast.gains):
		var parts: PackedStringArray = _class.why(_actor, true, choice == 0 or cast.each > 0 and not _version(fighter, choice).delayed)
		parts.append_array(_stats.why(_actor, choice))
		if not note.is_empty():
			parts.insert(0, note)
		note = " · ".join(parts)
	elif cast != null and cast.lifts:
		note = " · ".join(PackedStringArray([note] if not note.is_empty() else []) + _stats.why(_actor, choice))
	var missing: int = ceili(_choice_cost(fighter, choice) - purse())
	if missing <= 0 or _passives.debt(_actor, _choice_cost(fighter, choice)) > 0:
		return note
	var text: String = "manca 1 Focus" if missing == 1 else "mancano %d Focus" % missing
	note = note.trim_prefix("CHIUDE! ")
	return text if note.is_empty() else "%s · %s" % [text, note]


# Cosa farebbe la voce adesso, in due parole.
func _choice_note(fighter: DuelFighter, choice: int, cast: DuelMoves.Cast) -> String:
	if choice == 0:
		return _base_note()
	if is_resting(_actor, choice):
		return REST_NOTE
	if _is_dig(fighter, choice) or cast != null:
		var reason: String = _wasted_reason(fighter, choice)
		if not reason.is_empty():
			return reason
		return cast.note if cast != null else "+%d %s · il boss non può mirarla" % [_lines.line(_actor).dig_gain, _lines.line(_actor).display_name]
	var move: TechniqueData = fighter.moves[choice - 1]
	match config.family_of(move):
		DuelConfig.Family.FLURRY:
			return "%d colpi" % _flurry_hits(move)
		DuelConfig.Family.LINGER:
			return "poi %d per %d turni" % [_damage(config.linger_tick_damage, fighter.power_multiplier * _move_factor(fighter, choice), move.type), config.linger_turns]
		DuelConfig.Family.CONTROL:
			return "frastorna il boss"
		DuelConfig.Family.DEFENSE:
			var wasted: String = _wasted_reason(fighter, choice)
			if not wasted.is_empty():
				return wasted
			if _heals(move):
				return "cura (scegli chi; rialza un KO)"
			return "scudo su chi scegli: annulla un colpo"
		DuelConfig.Family.BOOST:
			return "squadra +%d%% per %d giri" % [roundi((config.boost_multiplier - 1.0) * 100.0), config.boost_rounds]
	return ""


# L'attacco base: il Focus che ridà e la meccanica che alimenta (o spende).
func _base_note() -> String:
	if not config.move_versions:
		return ""
	var hits: int = _stats.base_hits(_actor)
	var note: String = ("%d colpi · " % hits if hits > 1 else "") + "+%d Focus" % roundi(_stats.base_focus(_actor))
	var line: DuelLineData = _lines.line(_actor)
	if line == null:
		return note
	if line.base_damage_per_notch > 0.0 and _lines.value(_actor) > 0:
		note += " · %s: %s" % [line.counted(_lines.value(_actor)), ClassData.percent(_lines.base_multiplier(_actor) - 1.0)] if line.base_keeps else " · spende %s" % line.counted(_lines.value(_actor))
	elif line.gain_base_attack > 0:
		note += " · +%d %s" % [line.gain_base_attack, line.display_name]
	return note


# --- Squilibrio e a terra ---

# amount = quante tacche: con tanta Area una e un pezzo, e il pezzo resta per la prossima.
func _add_stagger(amount: float = 1.0) -> void:
	if _down or _stagger_max <= 0 or is_over():
		return
	if amount > 0.0:
		_riddles.staggered()
	var filled: float = _stagger_part + amount
	var whole: int = floori(filled + 0.001)
	_stagger += whole
	if amount > 0.0 and whole > 0:
		_passives.trembled(whole)
	_set_stagger_part(filled - whole if _stagger < _stagger_max else 0.0)
	if _stagger < _stagger_max:
		stagger_changed.emit(_stagger, _stagger_max)
		return
	_stagger = _stagger_max
	stagger_changed.emit(_stagger, _stagger_max)
	_down = true
	_lines.boss_fell()
	_pit_bonus = _moves.pit_bonus()
	# Caduto nel suo turno: perde gli attacchi che restano e si rialza quando
	# tocca di nuovo a lui.
	_rises_on_own_turn = _state == _State.BOSS_ATTACK or _state == _State.BOSS_GAP
	if _rises_on_own_turn:
		_attacks_left = 0
	_rule.fell()
	boss_downed.emit(true)
	_passives.trembled(_stagger_max, true)
	_lose_special()
	_add_focus(config.focus_per_knockdown)
	_moves.boss_fell()
	_shore.boss_fell()
	_reactions.boss_fell()
	_passives.felled(_feller())


# Chi l'ha appena mandato a terra: chi sta agendo, o chi è intervenuto (-1 = nessuno di loro).
func _feller() -> int:
	if _help.settler >= 0:
		return _help.settler
	return _actor if _state == _State.ACTING and not _ordering else -1


func _set_stagger_part(part: float) -> void:
	part = maxf(part, 0.0) if part > 0.001 else 0.0
	if part != _stagger_part:
		_stagger_part = part
		stagger_part_changed.emit(part)


func _rise() -> void:
	_down = false
	_moves.action_given = false
	_pit_bonus = 0.0
	_stagger = 0
	_set_stagger_part(0.0)
	_stagger_max += boss.stagger_growth
	boss_downed.emit(false)
	stagger_changed.emit(_stagger, _stagger_max)
	_passives.rose()
	_give_notches()


# Qualche colpo di Squilibrio già fatto: lo Stendardo rubato e le roccaforti liberate.
func _give_notches() -> void:
	var notches: int = _relics.take_notches(_stagger_max)
	var more: int = clampi(_notches, 0, maxi(_stagger_max - 1 - notches, 0))
	_notches = 0
	if more > 0:
		boss_shaken.emit(more)
	notches += more
	var tripped: int = _quartet.trips(notches, _stagger_max)
	if tripped > 0:
		notches += tripped
		boss_shaken.emit(tripped)
	if notches > 0:
		_stagger = notches
		stagger_changed.emit(_stagger, _stagger_max)


# --- Segni e reazioni ---

# Il colpo di elemento element: se è una mossa e il boss ha il segno di un
# altro elemento scatta la reazione (e il segno si consuma), altrimenti lascia
# il suo segno.
# who = chi colpisce (-1 = chi ha la parola).
func _mark_or_react(element: TypeData, is_move: bool, uses: int = 1, who: int = -1) -> void:
	who = _actor if who < 0 else who
	var reaction: ReactionData = _reaction_with_mark(element) if is_move else null
	# Doppia traccia: con due segni la mossa li fa reagire tutti e due.
	var other: ReactionData = _reaction_with(_second_mark, element) if is_move else null
	if reaction == null and other == null:
		if not is_move and _mark != null and _moves.pool() != null and _mark == _moves.pool().element:
			# Allagato: un attacco base non lava via il segno dell'Acqua.
			return
		_set_mark(element, who, uses)
		return
	if other != null:
		var worth: float = _stats.pair(_second_power, who)
		_second_mark = null
		second_mark_changed.emit(null)
		_react(other, worth, who)
	if reaction == null:
		refill_mark(true)
		return
	# Conta la coppia: chi ha lasciato il segno e chi la fa scattare.
	var power: float = _stats.pair(_mark_power, who) * _mark_worth
	if _quartet.keeps_water(_mark):
		_react(reaction, power, who)
		refill_mark(true)
		return
	_mark_uses -= 1
	if _mark_uses > 0:
		# Bagnato a fondo: il segno resta per un'altra reazione, che vale metà.
		_mark_worth *= config.second_time_share
		mark_depth_changed.emit(_mark_uses)
	elif _relics.keeps_mark() or _passives.keeps_mark(who):
		_set_mark(element, who)
	else:
		_drop_mark()
	_react(reaction, power, who)
	refill_mark(true)


## Il boss è allagato e non ha più nessun segno: torna quello della pozza. spends = una
## reazione se l'è appena preso (la prima volta, quando si allaga, è gratis).
func refill_mark(spends: bool) -> void:
	var pool: DuelMoves.Placed = _moves.pool()
	if pool == null or _mark != null or is_over():
		return
	if spends:
		pool.count -= 1
		trap_told.emit("%s: il segno torna" % pool.move.display_name)
	_set_mark(pool.element, pool.owner)
	_mark_power = pool.affinity


## Le reazioni che un colpo di elemento element di who farebbe adesso, nell'ordine:
## [reazione, forza della coppia].
func reactions_with(element: TypeData, who: int) -> Array[Array]:
	var out: Array[Array] = []
	var other: ReactionData = _reaction_with(_second_mark, element)
	if other != null:
		out.append([other, _stats.pair(_second_power, who)])
	var reaction: ReactionData = _reaction_with_mark(element)
	if reaction != null:
		out.append([reaction, _stats.pair(_mark_power, who) * _mark_worth])
	return out


## Le stesse, per la carta: [nome, cosa succede, prezzo] una dopo l'altra.
func reaction_cards(element: TypeData, who: int) -> PackedStringArray:
	var told: PackedStringArray = PackedStringArray()
	for each: Array in reactions_with(element, who):
		told.append_array(_reactions.card(each[0], each[1], who))
	return told


## Come si chiama il mostro i allo stadio di adesso.
func fighter_title(i: int) -> String:
	return _setup.fighters[i].monster.name_at(fighter_stage(i) - 1)


## Il danno dello scoppio, per la forza della coppia.
func reaction_damage(power: float) -> int:
	return roundi(config.reaction_damage * power * _side_multiplier() * _relics.reaction_times())


# La reazione scatta: danno ed effetto.
func _react(reaction: ReactionData, power: float, who: int) -> void:
	_passives.reacted(reaction)
	_riddles.reacted()
	var damage: int = reaction_damage(power)
	hurt_boss(damage)
	if _reactions.is_on():
		reaction_triggered.emit(reaction, damage, DuelReactionRule.Effect.NONE)
		_reactions.work(reaction, power, who)
		return
	var effect: DuelReactionRule.Effect = _reaction_effect(reaction)
	match effect:
		DuelReactionRule.Effect.VULNERABLE:
			_vulnerable_power = power
			_vulnerable_until_round = _round + 1
		DuelReactionRule.Effect.BURN:
			_burn_power = power
			_burn_turns = config.burn_turns
		DuelReactionRule.Effect.DAZED:
			_dazed = true
			_dazed_more = maxi(_dazed_more, DuelStats.lasting(1, power, config.wide_stats.affinity_time_max if config.wide_stats != null else 1.0) - 1)
	reaction_triggered.emit(reaction, damage, effect)
	if effect != DuelReactionRule.Effect.NONE:
		_emit_status()


# who = il mostro che lo lascia (-1 = nessuno di loro: vale come uno nella media).
func _set_mark(element: TypeData, who: int = -1, uses: int = 1) -> void:
	if element == null:
		return
	_troupe.marked(element, who)
	var stays: bool = _passives.has(who, PassiveData.Effect.DOUBLE_MARK)
	if stays and _mark != null and _mark != element and not _mark_stays:
		_put_second(element, _stats.affinity(who), _round + 1)
		return
	if not stays and _mark_stays and _mark != null and _mark != element:
		# Il segno di prima si fa da parte, e resta.
		_put_second(_mark, _mark_power, _mark_until_round)
		_mark_uses = 1
	if element == _second_mark:
		_second_mark = null
		second_mark_changed.emit(null)
	if _mark != element or uses >= _mark_uses:
		_mark_uses = uses
		_mark_worth = 1.0
	_mark_stays = stays
	_mark = element
	_mark_power = _stats.affinity(who)
	_mark_until_round = _round + 1
	mark_changed.emit(_mark)
	mark_depth_changed.emit(_mark_uses)


func _put_second(element: TypeData, power: float, until: int) -> void:
	_second_mark = element
	_second_power = power
	_second_until_round = until
	second_mark_changed.emit(element)


# Il segno finisce; se ce n'era un altro insieme, adesso è lui.
func _drop_mark() -> void:
	_mark = _second_mark
	_mark_stays = _mark != null
	if _mark != null:
		_mark_power = _second_power
		_mark_until_round = _second_until_round
		_mark_uses = 1
		_mark_worth = 1.0
		_second_mark = null
		second_mark_changed.emit(null)
	mark_changed.emit(_mark)
	if _mark != null:
		mark_depth_changed.emit(1)


# La reazione che un colpo di elemento element farebbe col segno di adesso.
func _reaction_with_mark(element: TypeData) -> ReactionData:
	return _reaction_with(_mark, element)


func _reaction_with(mark: TypeData, element: TypeData) -> ReactionData:
	if mark == null or element == null or element == mark:
		return null
	for reaction: ReactionData in chart.reactions:
		if (reaction.element_a == mark and reaction.element_b == element) or (reaction.element_a == element and reaction.element_b == mark):
			return reaction
	return null


func _reaction_effect(reaction: ReactionData) -> DuelReactionRule.Effect:
	for rule: DuelReactionRule in config.reaction_rules:
		if rule.reaction == reaction:
			return rule.effect
	return DuelReactionRule.Effect.NONE


func _emit_status() -> void:
	boss_status_changed.emit(_vulnerable_until_round > 0, _burn_turns, _dazed)


# --- Numeri ---

## Il Focus che può spendere chi agisce adesso: anche quello del fiore che raccoglierà.
func purse() -> float:
	return minf(_focus + _reactions.flower(), _focus_max)


func _add_focus(amount: float) -> void:
	_focus = clampf(_focus + amount, 0.0, _focus_max)
	focus_changed.emit(_focus, _focus_max)


func _charge_max() -> float:
	return all_out.charge_max if all_out != null else 0.0


func _add_charge(amount: float) -> void:
	if all_out == null or amount <= 0.0:
		return
	_charge = minf(_charge + amount, _charge_max())
	all_out_changed.emit(_charge, _charge_max())


func _choice_cost(fighter: DuelFighter, choice: int) -> float:
	if choice == 0 or _is_dig(fighter, choice):
		return 0.0
	var data: DuelMoveData = _version(fighter, choice)
	if _orders.pays_for(data) or _passives.pays(_actor) or _relics.pays() or _passives.is_free(_actor, choice, data):
		return 0.0
	return cost_with(_actor, data, _moves.discount_now())


## Quanto costa la mossa senza sconti.
func full_cost(data: DuelMoveData) -> float:
	return config.weight_costs[data.weight] if data != null and data.weight < config.weight_costs.size() else config.move_focus_cost


## Quanto costa la mossa data al mostro who con questo sconto, se non la paga nessuno.
func cost_with(who: int, data: DuelMoveData, discount: float) -> float:
	return maxf(full_cost(data) - _help.cheaper[who] - _shore.gift_of(who) - discount, 0.0)


func _choice_element(fighter: DuelFighter, choice: int) -> TypeData:
	if choice == 0 and _setup.fighters.has(fighter):
		return _fruits.strike_element(_setup.fighters.find(fighter))
	if choice == 0 or _is_dig(fighter, choice):
		return fighter.monster.primary_type
	return _orders.element_of(fighter.moves[choice - 1], _version(fighter, choice))


## Quanti colpi dà un suo attacco base, frutti compresi.
func base_hits_of(i: int) -> int:
	return mini(_stats.base_hits(i) * _fruits.hits(i), maxi(config.hits_max, _stats.base_hits(i)))


## Il danno dell'attacco base del mostro i adesso. luck: vedi DuelFruits.bonus.
func base_strike(i: int, luck: float = 0.0) -> int:
	var fighter: DuelFighter = _setup.fighters[i]
	var power: float = fighter.power_multiplier * _lines.base_multiplier(i) * _help.turn_multiplier(i)
	return _damage(config.base_attack_damage * _stats.base_damage(i) + _fruits.bonus(i, luck), power * (1.0 + _class.return_bonus(i)) * _stats.times(i, 0) * _moves.rally_bonus(i) * _class.downed_multiplier() * _fruits.times(i), _fruits.strike_element(i), _stats.reach(i), _fruits.pierces(i))


# Il danno che la voce fa subito al boss (zero per Difesa e Potenziamento).
func _choice_damage(fighter: DuelFighter, choice: int) -> int:
	var element: TypeData = _choice_element(fighter, choice)
	if _is_dig(fighter, choice):
		return 0
	if choice == 0:
		return base_strike(_actor) + _fruits.added(_actor)
	# I potenziamenti sul danno presi in partita valgono in proporzione.
	var power: float = fighter.power_multiplier * _move_factor(fighter, choice)
	match _choice_family(fighter, choice):
		DuelConfig.Family.FLURRY:
			var hits: int = _flurry_hits(fighter.moves[choice - 1])
			return _damage(config.strike_damage / hits, power, element) * hits
		DuelConfig.Family.LINGER:
			return _damage(config.linger_damage, power, element)
		DuelConfig.Family.CONTROL:
			return _damage(config.control_damage, power, element)
		DuelConfig.Family.DEFENSE, DuelConfig.Family.BOOST:
			return 0
	return _damage(config.strike_damage, power, element)


# Di quanto i potenziamenti presi in partita alzano il danno della voce.
func _move_factor(fighter: DuelFighter, choice: int) -> float:
	if choice <= 0 or choice > fighter.move_damage_factors.size():
		return 1.0
	return maxf(fighter.move_damage_factors[choice - 1], 0.0)


# Il danno di un colpo sul boss com'è adesso (debolezza, a terra, vulnerabile).
# reach = quanto sfrutta le aperture chi colpisce (DuelStats.reach).
func _damage(base: float, power: float, element: TypeData, reach: float = 1.0, pierces: bool = false) -> int:
	var score: int = _matchup(element)
	var multiplier: float = 1.0
	if score > 0:
		multiplier = chart.weakness_multiplier
	elif score < 0 and not pierces:
		multiplier = chart.resistance_multiplier
	var open: float = 1.0 + _moves.open_bonus() + _moves.reach_bonus(reach) if config.move_versions else _boost_multiplier() * _downed_multiplier() * _vulnerable_multiplier()
	return roundi(base * power * multiplier * open * _reactions.passes())


func _boost_multiplier() -> float:
	return 1.0 + _boost_bonus if _boost_until_round > 0 else 1.0


func _downed_multiplier() -> float:
	return config.downed_damage_multiplier + maxf(_pit_bonus, _moves.pit_bonus()) if _down else 1.0


func _vulnerable_multiplier() -> float:
	return 1.0 + (config.vulnerable_multiplier - 1.0) * _vulnerable_power if _vulnerable_until_round > 0 else 1.0


func _matchup(element: TypeData) -> int:
	var score: int = chart.matchup(element, boss.types, element != null and element == _setup.boss_bare_to)
	# Testardo: a furia di battere non resiste più.
	return maxi(score, 0) if _passives.stripped.has(element) or _kin.is_bare(element) else score
