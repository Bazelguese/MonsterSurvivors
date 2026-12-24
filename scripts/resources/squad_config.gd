class_name SquadConfig
extends Resource
## Regole della coda delle tecniche e dei posti delle mosse. I valori veri
## sono in data/config/squad.tres.

## Quante tecniche possono stare in coda (una per mostro).
@export var queue_size: int = 0
## Secondi di gioco tra il lancio di una tecnica in coda e la successiva.
@export var launch_interval: float = 0.0

@export_group("Posti delle mosse")
## Quante mosse può tenere un mostro insieme (firme comprese; MOSSE.md, sezione 5).
@export var move_slots: int = 0
## Quante mosse del gruppo d'inizio ha un mostro a inizio run (e il reclutato
## del patto), oltre alle firme del suo stadio 1.
@export var start_move_count: int = 0

@export_group("Potenziamenti delle mosse")
## I tipi di potenziamento di numeri e quanti per mossa (passo M9 del piano
## delle mosse): lo stesso file lo usano la Squadra (che li applica) e la
## progressione (che propone le carte). Vuoto: niente potenziamenti.
@export var move_upgrades: MoveUpgradesConfig

@export_group("Patto di reclutamento")
## Il mostro reclutato compare quando l'élite finisce di purificarsi (segnale
## elite_purified dell'orda), dove stava il suo corpo. Se il segnale non
## arriva entro tanti secondi di gioco, compare nella sua zona.
@export var recruit_arrival_max_seconds: float = 0.0

@export_group("Vita dei mostri")
## Un mostro a terra (KO, passo V5): quanto è piegato lo sprite (gradi, 90 =
## steso su un fianco) e di che colore si tinge (più scuro e spento).
@export var knocked_out_lean_degrees: float = 0.0
@export var knocked_out_tint: Color = Color.WHITE

@export_group("Ostacoli della mappa")
## Un mostro che resta a più di obstacle_leap_gap dal suo posto (unità) per
## obstacle_leap_wait_seconds di gioco, perché un ostacolo lo tiene lontano, lo
## raggiunge con un salto ad arco: a che velocità e quanto in alto. Salta anche
## chi si trova dove non può più stare (ha smesso di fluttuare sopra l'acqua).
## Per spegnere il salto di chi è rimasto indietro si mette un'attesa lunghissima. Con la
## velocità a 0 il mostro non salta: ricompare subito dall'altra parte.
@export var obstacle_leap_wait_seconds: float = 0.0
@export var obstacle_leap_gap: float = 0.0
@export var obstacle_leap_speed: float = 0.0
@export var obstacle_leap_height: float = 0.0
## Di quanto ogni balzo passa sopra la cima di una roccia che ha sulla strada (unità).
@export var obstacle_leap_clearance: float = 0.0
## In quanta strada un balzo sopra una roccia sale fin lassù, e in quanta ne riscende (unità).
@export var obstacle_leap_rise: float = 0.0
