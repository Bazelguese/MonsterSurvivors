class_name DuelMoveBonus
extends Resource
## Una condizione di una mossa nel duello e cosa dà quando è vera
## (docs/MOSSE_DUELLO.md). Legge quello che c'è prima della mossa.

## Che cosa si conta. Con at_least decide se la condizione è vera; il numero
## serve anche a per_count e hits_per_count.
enum When {
	BURN,  ## strati di bruciatura
	SLOWED,
	UNBALANCED,
	WEAKENED,
	CONFUSED,
	CHARGED,  ## cariche
	ARMOR_BROKEN,
	CORRUPTED,
	CONFUSED_OR_STUNNED,
	OWN_STATE,  ## lo stato dell'elemento della mossa
	DISTINCT_STATES,  ## quanti stati diversi ha il boss
	THINGS,  ## cose che restano sul boss
	BURN_OR_LINGER,  ## strati di bruciatura più mosse che restano
	STAGGER,  ## colpi nella barra dello Squilibrio
	BOSS_DOWN,
	BOSS_LOW,  ## il boss ha meno di "share" della vita
	LIFE_HIGH,  ## chi la usa ha più di "share" della vita
	FIRST_ACTION,  ## prima azione del turno
	LAST_ACTION,  ## ultima azione del turno
	PARRIED,  ## interventi nell'ultimo turno del boss (coi tasti a tempo di prima: colpi parati)
	LIFE_LOST,  ## vita persa dalla squadra nell'ultimo turno del boss
	LINE,  ## tacche della meccanica di chi la usa
	HOOKED,  ## il boss è all'amo
	# Solo per gli interventi (DuelInterventionPart).
	SINGLE_HIT,  ## l'attacco ha un colpo solo
	MANY_HITS,  ## quanti colpi ha l'attacco, se sono più di uno
	FIRST_INTERVENTION,  ## nessuno è ancora intervenuto in questo turno del boss
	INTERVENED,  ## quanti interventi ci sono già stati in questo turno del boss
	LAST_ATTACK,  ## è l'ultimo attacco del turno
	CREATURES,  ## creature in campo
	LINE_MISSING,  ## tacche che mancano alla meccanica di chi la usa
}

@export var when: When = When.BURN
@export var at_least: int = 1
## Oltre questo il conto non cresce (0 = senza limite).
@export var maximum: int = 0
## Per BOSS_LOW e LIFE_HIGH: la parte della vita.
@export_range(0.0, 1.0, 0.01) var share: float = 0.0

## Per una mossa che chiude: vale comunque, anche se nessun compagno l'ha preparata.
@export var always: bool = false

@export_group("Cosa dà")
## Danno in più in proporzione (0.5 = +50%).
@export var multiply: float = 0.0
## Danno di partenza in più per ogni cosa contata.
@export var per_count: float = 0.0
## Colpi in più per ogni cosa contata, e colpi in più in tutto.
@export var hits_per_count: int = 0
@export var extra_hits: int = 0
## Colpi di Squilibrio in più.
@export var extra_push: int = 0
## Strati o cariche in più del suo stato.
@export var extra_state: int = 0
## Focus ridato.
@export var focus_back: float = 0.0
## Parte della vita massima del boss in più (per le mosse con boss_life_share).
@export var extra_life_share: float = 0.0
## Quello che ha contato finisce (stato, tacche, amo). Lo stato consumato la
## mossa non lo rimette.
@export var consumes: bool = false
## Se ha consumato qualcosa, tante tacche a chi la usa.
@export var line_gain: int = 0
## line_gain vale per ogni cosa contata (Heatseeker: una tacca per strato).
@export var gain_each: bool = false
## La riga si accende e dice "CHIUDE!" da questo conto in su (solo le mosse
## che chiudono; 0 = mai).
@export var closes_from: int = 1

@export_group("Testi della riga")
## Quando è vera; {n} = quante cose ha contato.
@export var text_on: String = ""
## Quando non lo è: che cosa serve.
@export var text_off: String = ""


## Vero se non dà niente di suo: racconta solo un effetto che la mossa ha già.
func only_tells() -> bool:
	return is_zero_approx(multiply) and is_zero_approx(per_count) and hits_per_count == 0 and extra_hits == 0 and extra_push == 0 \
			and extra_state == 0 and is_zero_approx(focus_back) and is_zero_approx(extra_life_share) and line_gain == 0 and not consumes
