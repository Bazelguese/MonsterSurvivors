class_name DuelMoveEffect
extends Resource
## Un pezzo di una mossa nel duello, oltre al colpo (docs/MOSSE_DUELLO.md,
## "Le parole delle mosse"). Ogni tipo usa solo alcuni dei campi: quali è
## scritto accanto al tipo.

enum Kind {
	LINGER,  ## Resta: turns, damage, step, tick_state, turn_state, holds_burn, grows_with_element, ring_multiplier
	RETURN,  ## colpi all'inizio dei prossimi turni del giocatore: turns, damage, count (colpi), discharges, tick_state, line_gain
	TRAP,  ## Trappola: damage, step (per ogni colpo dell'attacco), count (quante volte), always, stops, tick_state, second_damage, hooks
	HIT_TOLL,  ## Trappola che punge a ogni colpo tirato: damage, tick_state (al primo colpo)
	CREATURES,  ## Creature: count, maximum, turns, damage, step (quante in più a ogni turno)
	CRYSTALS,  ## scoppiano la prima volta che il boss va a terra: count, damage
	BARRIER,  ## Barriera: amount (vita), damage e tick_state (a ogni colpo che assorbe)
	EXPOSED,  ## Scoperto: count (per quante mosse)
	TAUNT,  ## Provoca: amount (parte del danno che prende chi provoca), heal (cura di tutti se chi provoca resta in piedi); con on_mate provoca il compagno scelto; tick_state al boss se resta in piedi
	STUN,  ## salta un attacco (terror: per la scritta)
	STATE,  ## un altro stato: tick_state (NONE = quello dell'elemento della mossa), tick_amount, longer
	SHIELD,  ## scudo su chi si sceglie
	HEAL,  ## cura chi si sceglie: amount (parte della vita massima); rialza un KO solo con revives
	HEAL_LATER,  ## cura tutti (con one_target solo il bersaglio) all'inizio dei prossimi turni: turns, amount
	GUARD,  ## chi si sceglie prende amount del danno per turns turni del boss; con one_attack solo dal prossimo attacco che riceve, che lascia al boss tick_state
	REWIND,  ## ridà la vita persa nell'ultimo turno del boss
	BOOST,  ## squadra potenziata: amount (0.5 = +50%), turns (giri, questo compreso), price (il domatore prende di più)
	DISCOUNT,  ## le mosse costano amount in meno per turns giri, questo compreso
	CLEAR_REST,  ## chi riposa torna subito
	NEXT_DISCOUNT,  ## il prossimo mostro paga amount in meno
	SECOND_WIND,  ## per turns giri, dopo ogni mossa un attacco base gratis
	REPEAT,  ## la prossima mossa parte due volte
	DROP_HIT,  ## il prossimo attacco del boss perde l'ultimo colpo
	PARRY_FOCUS,  ## per turns turni del boss ogni intervento dà amount Focus in più
	PARRY_SHOCK,  ## per turns turni del boss ogni intervento gli fa damage
	TAMER_RIPOSTE,  ## la prima volta che qualcuno della squadra è colpito: damage (per turns turni del boss)
	TICK_NOW,  ## bruciatura e mosse che restano fanno subito un turno di danno
	EXTEND_STATES,  ## gli stati del boss durano un giro in più
	TAMER_PRICE,  ## il domatore perde amount della vita massima (non può morirne)
	UNHOOK,  ## il boss si sgancia
	SOAK,  ## uno scudo su chi si sceglie: assorbe amount della sua vita massima, fino a fine turno del boss; con damage poi quello che ha fermato torna al boss: damage a scudo finito, in proporzione se ne resta
	CHEER,  ## la prossima mossa che colpisce del compagno scelto fa amount in più (0.4 = +40%)
	SHOVE,  ## un colpo di Squilibrio anche senza debolezza, una volta per giro; fa cadere nelle trappole con falls_on_shove
	WEAKEN,  ## il prossimo attacco del boss fa amount in meno (0.5 = -50%); con turns, tutti quelli del suo prossimo turno
	KEEP_NOTCHES,  ## la prossima mossa di chi la lancia usa le tacche senza spenderle
	LATCH,  ## chi la lancia resta attaccato al boss nel suo turno: tutti i suoi attacchi fanno amount in meno, e lui non interviene
	FEED,  ## se il boss era a terra al lancio, amount di vita a chi sta peggio fra chi la lancia e il domatore
	PASS_STATE,  ## le prossime count mosse dei compagni che colpiscono lasciano anche tick_state (tick_amount)
	HONE,  ## la prossima mossa che colpisce del compagno scelto non sente la resistenza del boss
	GIVE_ACTION,  ## se il boss era a terra al lancio questa mossa non costa un'azione: una volta per caduta
	HEAL_THINGS,  ## amount di vita a chi sta peggio per ogni cosa diversa in campo, fino a maximum cose
	DRAIN,  ## se il boss è corrotto smette di esserlo, e il domatore recupera amount
	SPRING_TRAPS,  ## tutte le trappole in campo scattano subito
	SWAP_OUT,  ## finita l'azione chi la lancia va in riserva, ed entra chi si è scelto
	FLOOD,  ## per turns turni del boss il segno di questo elemento torna dopo ogni reazione, al più count volte
	NEXT_MATE,  ## la prossima mossa di un compagno che colpisce fa amount in più
	TAKE_CHARGES,  ## cura chi si sceglie: amount, più step per ogni carica che toglie al boss; con count cariche, chi si sceglie non riposa più
	KINDLE,  ## le tacche di chi la lancia diventano fuoco: preparata le spende tutte, ognuna uno strato di bruciatura; se no uno strato solo, e le tacche restano. Senza tacche la mossa non serve
	OVERFILL,  ## chi la lancia prende count tacche, e per turns giri (questo compreso) ne tiene fino a maximum oltre il massimo; la prossima mossa che le spende le spende tutte
	STEP_IN,  ## chi la lancia si mette davanti al domatore: il primo attacco diretto a lui lo prende questo mostro, con amount in meno
	CAST,  ## lascia lo stato dell'ultima mossa di un compagno con un elemento, in questo duello; se non ce n'è, tick_state (Clay Cast)
	RALLY,  ## fino a fine giro i colpi dei compagni fanno amount in più, e ognuno dà count tacche in più a chi la lancia (Follow the Leader)
	MIRRORS,  ## per turns giri (questo compreso) ogni mossa di un compagno che ferisce il boss lo colpisce ancora, con amount del danno (Hall of Mirrors)
	BONES,  ## le tacche di chi la lancia diventano ossa: una a chi si sceglie, le altre una a testa. Ognuna toglie amount al prossimo colpo che chi la porta riceve, mai all'attacco speciale; le tacche restano (Bare Bones)
	SNAG,  ## fino a fine giro la prima volta che ogni compagno ferisce il boss, lui prende anche una scossa di damage (Hook, Line and Sinker)
	LEAD,  ## il primo attacco normale del suo prossimo turno va sul mostro in piedi che ha più vita (Lead by the Nose)
	TIE,  ## fino alla fine del suo prossimo turno amount di quello che toglie ai mostri torna a lui (Joined at the Hip)
	REGAIN,  ## il boss riprende l'ultimo stato che ha perso, se non l'ha già (Cough It Up)
	TURN_TIDE,  ## la marea di chi la lancia si gira (Turn the Tide)
	HEAL_ALL,  ## cura subito domatore e mostri in piedi: amount (Swallow Whole)
}

@export var kind: Kind = Kind.LINGER
## Solo da questo stadio in su di chi la usa.
@export_range(1, 3) var from_stage: int = 1
## L'effetto c'è solo se questa condizione è vera quando la mossa parte: usa when, at_least
## e share, e text_off per dire cosa serve.
@export var needs: DuelMoveBonus
## In più nella riga della lista, da quello stadio in su.
@export var note: String = ""
@export var turns: int = 0
@export var damage: float = 0.0
@export var step: float = 0.0
@export var count: int = 1
@export var maximum: int = 0
@export var amount: float = 0.0
@export var price: float = 0.0
@export var heal: float = 0.0
## Lo stato che lascia quando agisce, e quanto (tick_amount).
@export var tick_state: TypeData.ElementState = TypeData.ElementState.NONE
@export var tick_amount: int = 1
## Per ogni tacca spesa dalla mossa: tanti turni in più (STATE: tanto tick_amount in più).
@export var per_notch: int = 0
## CLEAR_REST: ne sveglia uno solo, quello che si è fermato per primo; da tante tacche in su, tutti (0 = tutti).
@export var all_from: int = 0
## STATE: dura un giro in più (bruciatura e carico: uno strato o una carica in più).
@export var longer: bool = false
## Resta: lo stato che rimette all'inizio di ogni turno del giocatore.
@export var turn_state: TypeData.ElementState = TypeData.ElementState.NONE
## Finché c'è la bruciatura non si spegne.
@export var holds_burn: bool = false
## Ogni altra mossa dello stesso elemento la allunga di un turno, fino a maximum.
@export var grows_with_element: bool = false
## Finché c'è il boss colpisce più forte (sotto a 1: rushed_damage_bonus di
## duel.tres). Coi tasti a tempo di prima: quanto durano gli anelli.
@export var ring_multiplier: float = 1.0
## Ogni colpo può far scattare una scarica del carico.
@export var discharges: bool = false
## Tacche che dà alla meccanica di chi l'ha lanciata, ogni volta che agisce.
@export var line_gain: int = 0
## HEAL_LATER: cura solo il bersaglio.
@export var one_target: bool = false
## LINGER: se il boss cade finché c'è, a terra prende tanto danno in più (0.25 = +25%).
@export var pit_bonus: float = 0.0
## HEAL_LATER: cura anche subito, al lancio.
@export var at_once: bool = false
## GUARD: vale per un attacco solo, quando arriva.
@export var one_attack: bool = false
## GUARD: sempre sul domatore, senza scegliere.
@export var on_tamer: bool = false
## TAUNT: il boss se la prende col compagno scelto, non con chi la lancia.
@export var on_mate: bool = false
## HEAL: di quanto cresce amount per ogni tacca che manca a chi la usa.
@export var per_missing: float = 0.0
## HEAL: quanto cresce amount per ogni tacca spesa dalla mossa (Full Bloom).
@export var amount_per_notch: float = 0.0
## HEAL: rialza anche chi è a terra (solo le cure date a uno solo: DESIGN.md).
@export var revives: bool = false
@export_group("Trappole")
## Con turns scatta a ogni attacco (con always) e finisce dopo tanti turni del boss.
## Agisce sempre, anche se un'altra trappola è già scattata.
@export var always: bool = false
## Scatta una volta per turno del boss, al suo primo attacco; count = per quanti turni.
@export var each_turn: bool = false
## Ferma l'attacco (se il boss non è in guardia).
@export var stops: bool = false
## Dopo lo scatto si riapre per il turno dopo con questo danno, senza fermare.
@export var second_damage: float = 0.0
## Aggancia il boss all'amo.
@export var hooks: bool = false
## Se il boss era già all'amo il danno si moltiplica per questo.
@export var hooked_multiplier: float = 1.0
@export var terror: bool = false
## L'attacco in cui scatta fa questa parte di danno in meno.
@export var weakens: float = 0.0
## Quante tacche di Squilibrio perde il boss scattandola, a fine attacco (A Line in the Sand).
@export var staggers: int = 0
## Ogni mostro ne tiene armata una: la nuova toglie la vecchia.
@export var one_each: bool = false
## Una spinta (SHOVE) la fa scattare subito: un colpo di Squilibrio al posto del resto.
@export var falls_on_shove: bool = false


## Vero se è per tutta la squadra: né per uno solo, né contro il boss.
func for_squad() -> bool:
	return kind in [Kind.BARRIER, Kind.REWIND, Kind.BOOST, Kind.DISCOUNT, Kind.CLEAR_REST, Kind.NEXT_DISCOUNT, Kind.SECOND_WIND, Kind.REPEAT, Kind.PARRY_FOCUS, Kind.PARRY_SHOCK] or (kind == Kind.HEAL_LATER and not one_target)


func needs_target() -> bool:
	return kind in [Kind.SHIELD, Kind.HEAL, Kind.GUARD, Kind.SOAK, Kind.CHEER, Kind.HONE, Kind.TAKE_CHARGES, Kind.BONES] and not on_tamer or (kind == Kind.TAUNT and on_mate)
