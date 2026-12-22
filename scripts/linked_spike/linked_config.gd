extends Resource
## PROVA DA BUTTARE (2026-12-22): i numeri dei "colpi legati" (data/config/linked_shots.tres).
## Tutti segnaposto.

## Quanti nemici possono stare legati insieme.
@export var max_links: int = 20
## Dopo la raffica i fili restano questi secondi di gioco (il tempo che i colpi
## in ritardo arrivino), oppure close_seconds con la Chiusura.
@export var grace_seconds: float = 2.0
@export var close_seconds: float = 8.0
## Quanto si allarga una mossa con Apripista e quella dopo una Spalla.
@export var opener_scale: float = 1.6
@export var helper_scale: float = 1.6
## Valanga: quanto cresce per ogni legato, e fin dove.
@export var snowball_per_link: float = 0.07
@export var snowball_max: float = 2.4
## Solista: quota della ricarica. Filo lungo e Nodo doppio: ricarica più lunga.
@export var solo_cooldown: float = 0.5
@export var heavy_cooldown: float = 1.5
## Perno: quanta strada fanno i legati verso il centro (quota, e massimo).
@export var pull_share: float = 0.9
@export var pull_max: float = 6.0
## Ancora e Guinzaglio: secondi di gioco.
@export var anchor_seconds: float = 3.0
@export var leash_seconds: float = 5.0
## Linfa: vita del domatore per ogni nemico preso, e massimo per colpo.
@export var sap_per_enemy: float = 0.01
@export var sap_max: float = 0.15
## Raccolto: Focus per ogni nemico che muore, e massimo per colpo.
@export var harvest_focus: float = 4.0
@export var harvest_max: float = 40.0
## Detonatore: raggio e danno (quota del colpo) di ogni scoppio.
@export var burst_radius: float = 2.2
@export var burst_damage: float = 0.6
## Eredità e Filo lungo: quanto lontano passa il filo.
@export var heir_radius: float = 6.0
@export var wide_radius: float = 2.5
## Staffetta: quota del danno. Quanto costano o rendono le gemme (Focus).
@export var relay_damage: float = 0.5
@export var double_cost: float = 10.0
@export var mirror_cost: float = 10.0
@export var fourth_cost: float = 15.0
## Nemici fatti nascere all'inizio della prova, e col tasto F2 come sempre.
@export var start_enemies: int = 60
## I caratteri di ogni gesto (numero del gesto -> caratteri fra cui scegliere:
## le mosse dello stesso gesto se li dividono) e quello di ogni firma.
@export var gesture_traits: Dictionary = {}
@export var signature_traits: Dictionary = {}
