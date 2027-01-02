class_name DuelLineData
extends Resource
## La meccanica di una linea di mostri nel duello (docs/MOSSE_DUELLO.md,
## sezione 5): un contatore a tacche (ardore, battito, fame...). Sta nel campo
## "duel_line" di MonsterData; vuoto = la linea non ne ha uno.

## Il nome che si legge accanto al mostro ("ardore").
@export var display_name: String = ""
## Lo stesso per una tacca sola, se cambia ("anello" per "anelli").
@export var one_name: String = ""
## Quello che si legge su una mossa che le spende, quando non ce n'è nessuna (vuoto = "senza ...").
@export var none_text: String = ""
@export var maximum: int = 5
## Dallo stadio in cui la linea ce l'ha.
@export_range(1, 3) var from_stage: int = 1
## Si comincia col massimo, non da zero (axolotl).
@export var starts_full: bool = false

@export_group("Come si carica")
@export var gain_base_attack: int = 0
## Le mosse che la cambiano e di quanto (stesso ordine).
@export var moves: Array[TechniqueData] = []
@export var move_gains: PackedInt32Array = PackedInt32Array()
## All'inizio di ogni giro, dal secondo; con gain_needs_one solo se ne ha già.
@export var gain_per_round: int = 0
## gain_per_round vale un giro ogni tanti.
@export_range(1, 5) var gain_every: int = 1
@export var gain_needs_one: bool = false
## All'inizio di ogni giro, dal secondo, se il boss brucia (scarabeo).
@export var gain_burning: int = 0
## All'inizio di ogni giro, dal secondo, in più se nel giro prima è rimasto fermo (barracuda).
@export var gain_resting: int = 0
## A ogni attacco del boss (lombrico).
@export var gain_per_attack: int = 0
## All'inizio di ogni giro, in più se il boss ha colpito il domatore (coniglio).
@export var gain_tamer_struck: int = 0
## Tacche perse in un turno in cui non la si alimenta.
@export var fade: int = 0

## A ogni attacco del boss che ferisce un compagno (montone).
@export var gain_mate_struck: int = 0
## A ogni mossa di un compagno che ferisce il boss (scorpione).
@export var gain_mate_hits: int = 0
## gain_mate_hits e gain_mate_bases valgono solo se il boss ha già questo stato (geco: carico).
@export var mate_hits_state: TypeData.ElementState = TypeData.ElementState.NONE
## Lo stesso per il suo attacco base (formica).
@export var gain_mate_bases: int = 0
## Ogni volta che interviene in difesa (pipistrello).
@export var gain_defending: int = 0
## A ogni azione che fa nel suo giro, tranne quelle che le spendono (scoiattolo).
@export var gain_acting: int = 0
## Quando il boss lo ferisce (clamidosauro).
@export var gain_struck: int = 0
## Le perde tutte alla fine di questo suo giro dopo quello in cui le ha prese (0 = le tiene; il
## collare del clamidosauro).
@export var shuts_after: int = 0
## A ogni mossa di un compagno con un elemento, che colpisca o no (elefante).
@export var gain_mate_moves: int = 0
## A ogni attacco del boss che ferisce qualcuno, domatore compreso (pesce palla).
@export var gain_anyone_struck: int = 0
## A ogni attacco del boss che ferisce almeno un mostro, lei compresa (stella canestro).
@export var gain_monster_struck: int = 0
## A ogni mossa di squad_element della squadra, sua compresa (upupa).
@export var squad_element: TypeData
@export var gain_element_moves: int = 0
## A ogni attacco del boss su qualcun altro (cuculo).
@export var gain_others_attacked: int = 0
## A ogni inizio di giro, dal secondo, passa da piena a vuota e al contrario (la luce della lucciola).
@export var flips: bool = false
## Per una cosa che c'è o non c'è: come si legge quando c'è ("accesa").
@export var full_text: String = ""
## Con quante si entra nel duello di prova, se non sono né zero né tutte (rana, gipeto). Dalla partita
## arrivano quelle vere.
@export var starts_with: int = 0
## All'inizio di ogni giro, dal secondo, se nel giro prima le sue mosse non ne hanno spese (ghepardo).
@export var gain_unspent: int = 0
## Dopo ogni turno del boss in cui il domatore non è stato ferito (rana). Se è stato ferito si dimezzano, a
## ogni attacco che lo ferisce, con halves_tamer_struck.
@export var gain_tamer_safe: int = 0
@export var halves_tamer_struck: bool = false
## Ogni volta che il boss va a terra (gipeto).
@export var gain_boss_down: int = 0
## A ogni attacco del boss che va su di lui, se alla fine è ancora in piedi (grillo). Con lost_down, se va a
## terra le perde tutte.
@export var gain_attacked: int = 0
@export var lost_down: bool = false
@export_group("Quello che resta sul boss")
## Le tacche sono cose addosso al boss, o attorno (i figli del cactus, le scie, le scaglie tolte): si comincia
## sempre da zero, qualunque cosa arrivi dalla partita, e restano anche se chi le ha messe esce o va a terra.
@export var starts_bare: bool = false
## Quante se ne vanno a fine giro, dopo il turno del boss (cactus, calamaro).
@export var leave_round: int = 0
## Quanto ognuna toglie a tutti gli attacchi del boss (0.03 = −3%; cactus).
@export var weigh_each: float = 0.0
## Quando due compagni senza elementi in comune agiscono uno subito dopo l'altro (calamaro).
@export var gain_two_elements: int = 0
## A ogni compagno che agisce dopo di lei nello stesso giro: da lì è collegato (rana pescatrice).
@export var gain_after_mates: int = 0
## A ogni attacco del boss che ferisce un compagno collegato (rana pescatrice).
@export var gain_linked_struck: int = 0
## Ogni quante il boss smette per sempre di resistere a un elemento della squadra (0 = mai; chitone).
@export var strips_every: int = 0
## Il foro (vespa): da queste tacche in su la prossima mossa di un compagno che ferisce il boss ci entra: una
## tacca di Squilibrio, e hole_cost in meno (0 = non c'è).
@export var hole_from: int = 0
@export var hole_cost: int = 0
## La campana (ragno): piena, il boss perde un attacco nel suo turno e lei si svuota. Se non può perderlo resta.
@export var full_loses_attack: bool = false
## Quando un compagno lascia il segno di mark_element (ragno).
@export var mark_element: TypeData
@export var gain_mate_mark: int = 0
## Uscendo dal campo si perdono tutte, se una passiva non le tiene (vespa, ragno).
@export var lost_leaving: bool = false
@export_group("Pezzi e stati")
## Ogni volta che paga vita (planaria).
@export var gain_paying: int = 0
## Se sta per cadere con almeno queste le perde tutte, e resta in piedi con questa parte di vita (0 = no).
@export var stands_from: int = 0
@export var stands_share: float = 0.0
## A ogni sua azione che non le spende, una per ogni stato del boss, al più tante (0 = no; fregata).
@export var gain_states_most: int = 0
## Ogni volta che uno stato del boss finisce (fregata).
@export var gain_state_ended: int = 0
@export_group("Marea, castello, rimbalzi, perla")
## Con flips. Piena: il primo attacco normale di ogni turno del boss fa tanto in meno. Vuota: la prima mossa
## pesante del giro che ferisce il boss gli toglie tante tacche di Squilibrio in più (megattera).
@export var full_cut: float = 0.0
@export var empty_topples: int = 0
## Finché ne ha, ogni attacco normale sul domatore fa tanto in meno, e gliene costa una (granchio).
@export var tamer_cut: float = 0.0
## Quando agisce subito dopo un compagno, tranne se le ha spese (ratto canguro).
@export var gain_after_mate: int = 0
## Se il boss lo ferisce le perde tutte.
@export var lost_struck: bool = false
## Quando agisce un mostro diverso da quello prima, anche da un giro all'altro; lui compreso, tranne se le ha
## spese (serpente).
@export var gain_new_actor: int = 0
## Se il boss ferisce chi ha agito per ultimo, o se quello esce.
@export var lost_last: int = 0
@export_group("Quando è piena parte da solo")
## Montone: se le tacche sono piene quando si passa al boss, il mostro usa da solo questa mossa,
## gratis e a outburst_share della forza, e in quel turno non interviene. Se quella sera è lui che
## il boss deve attaccare (TAUNT), resta fermo.
@export var outburst: TechniqueData
@export var outburst_share: float = 0.5
@export_group("Cosa dà")
## Danno in più delle sue mosse per tacca (0.06 = +6%).
@export var move_damage_per_notch: float = 0.0
## Danno in più dell'attacco base per tacca: le spende tutte, a meno di base_keeps.
@export var base_damage_per_notch: float = 0.0
@export var base_keeps: bool = false
## Finché ne ha, non interviene in difesa (clamidosauro).
@export var holds_help: bool = false
## Danno per tacca all'inizio di ogni turno del boss.
@export var tick_damage: float = 0.0
## Le tacche sono bolle attaccate al boss (canocchia): all'inizio di ogni suo turno la più vecchia scoppia e
## fa questo danno, con l'elemento che ha. Restano anche se chi le ha messe esce o va a terra.
@export var pop_damage: float = 0.0
## La testa finta (diavolo spinoso): il primo attacco normale di ogni turno del boss, su chiunque vada, fa
## head_cut in meno e costa head_cost tacche. Se ne ha meno non scatta.
@export var head_cut: float = 0.0
@export var head_cost: int = 0
## Da queste tacche in su, dopo una mossa fa un attacco base gratis (0 = mai).
@export var free_attack_from: int = 0
## A tacche piene si svuota e dà questo Focus (0 = non si svuota).
@export var full_focus: float = 0.0
## A tacche piene il domatore prende questa parte di danno in più.
@export var full_tamer_taken: float = 0.0
## A fine giro, dopo il turno del boss, spende una tacca e lascia un regalo, a turno: vita e scudo a chi sta peggio
## (parti della vita massima), Focus in mezzo. Se non ne ha, un compagno perde meal_bite di vita, mai l'ultimo punto
## (stella canestro).
@export var meal_heal: float = 0.0
@export var meal_focus: float = 0.0
@export var meal_shield: float = 0.0
@export var meal_bite: float = 0.0

@export_group("Con le mosse di un elemento")
## Come GaugeData: una mossa di feeding_element ne dà; una di spending_element che ferisce ne
## spende una parte (arrotondata in su) e fa più danno per ognuna; quelle di rising_element
## crescono con le tacche, quelle di falling_element calano.
@export var feeding_element: TypeData
@export var feeding_gain: int = 0
@export var spending_element: TypeData
@export var spending_share: float = 0.0
@export var spending_damage: float = 0.0
@export var rising_element: TypeData
@export var rising_damage: float = 0.0
@export var falling_element: TypeData
@export var falling_damage: float = 0.0

## I semi (leone): una mossa di sowing_element che tocca il boss spende una tacca e ne pianta uno.
## Al giro dopo germoglia: seed_effect è il colpo (un RETURN), seed_move il suo disegno e il suo
## nome, e resta un fiore, al più flowers_max.
@export var sowing_element: TypeData
@export var seed_move: TechniqueData
@export var seed_effect: DuelMoveEffect
@export var flowers_max: int = 0

@export_group("Scava")
## La voce in più della lista: va sottoterra e prende queste tacche (0 = non c'è).
@export var dig_gain: int = 0
@export var dig_name: String = ""


## "3 calore", "1 anello", "3 anelli".
func counted(number: int) -> String:
	if not full_text.is_empty():
		return shown_name(number)
	return "%d %s" % [number, one_name if number == 1 and not one_name.is_empty() else display_name]


## Come si chiama sullo schermo con number tacche: "luce accesa" per una cosa che c'è o non c'è.
func shown_name(number: int) -> String:
	return "%s %s" % [display_name, full_text if number > 0 else none_text] if not full_text.is_empty() else display_name


## Quanto cambia le tacche questa mossa. Quelle dell'elenco hanno il loro numero.
func gain_of(move: TechniqueData) -> int:
	var at: int = moves.find(move.source_file())
	if at < 0 and feeding_element != null and move.type == feeding_element:
		return feeding_gain
	return move_gains[at] if at >= 0 and at < move_gains.size() else 0


## Quante volte vale il danno di una mossa di element con number tacche.
func element_multiplier(element: TypeData, number: int) -> float:
	if rising_element != null and element == rising_element:
		return 1.0 + rising_damage * number
	if falling_element != null and element == falling_element:
		return maxf(1.0 - falling_damage * number, 0.1)
	return 1.0
