class_name DuelConfig
extends Resource
## I numeri del duello col boss (docs/PIANO_BOSS.md). I valori veri sono in
## data/config/duel.tres. Sono tutti segnaposto.

@export_group("Focus")
## Quanto Focus sta nella barra piena.
@export var focus_max: float = 0.0
## Focus speso per una mossa (l'attacco base è gratis).
@export var move_focus_cost: float = 0.0
## Focus ricaricato all'inizio di ogni turno del giocatore, dal secondo.
@export var focus_per_turn: float = 0.0
## Focus ricaricato da ogni parata riuscita.
@export var focus_per_parry: float = 0.0

@export_group("Danno della squadra")
## Danno di partenza dell'attacco base.
@export var base_attack_damage: float = 0.0
## Danno di partenza di una mossa (famiglia Colpo; nel passo D1 lo sono tutte).
@export var strike_damage: float = 0.0
## Secondi (veri) che dura un'azione della squadra prima che tocchi al prossimo.
@export var action_seconds: float = 0.0

@export_group("Domatore")
## Si entra nel duello con almeno questa parte della vita massima (0.5 = metà).
@export_range(0.0, 1.0, 0.05) var entry_min_hp_fraction: float = 0.0

@export_group("Tasto a tempo")
## Parata: riesce se si preme quando al colpo mancano al massimo questi secondi.
@export var parry_window_seconds: float = 0.0
## Schivata: come sopra, ma più larga.
@export var dodge_window_seconds: float = 0.0
## Una pressione in ritardo di così poco vale ancora.
@export var late_grace_seconds: float = 0.0
## Dopo l'esito di un colpo (parato, schivato o preso) le pressioni non
## contano per così tanti secondi: una doppia pressione o una pressione appena
## in ritardo non rovina il colpo dopo.
@export var press_lockout_seconds: float = 0.0
## Un fotogramma non fa mai avanzare l'orologio del duello più di così: se il
## gioco si blocca un attimo, un colpo non arriva senza che lo si sia visto.
@export var max_frame_seconds: float = 0.0

@export_group("Turno del boss")
## Quanti attacchi fa il boss in un turno.
@export var attacks_per_turn: int = 0
## Quanti ne fa quando ha poca vita.
@export var attacks_low_hp: int = 0
## "Poca vita": questa parte della vita massima, o meno.
@export_range(0.0, 1.0, 0.05) var low_hp_fraction: float = 0.0
## Pausa fra un attacco e l'altro, e prima che torni il giocatore (secondi veri).
@export var attack_gap_seconds: float = 0.0
