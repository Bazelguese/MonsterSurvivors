class_name CardSceneConfig
extends Resource
## I numeri delle carte del level-up girate dove si sta giocando (CardScene): la telecamera, il buio, i tempi.

@export_group("Telecamera")
@export var lens: float = 36.0
## Quanto è svelta (molla smorzata: parte svelta e arriva morbida) e quanto ondeggia da ferma (gradi: giro, inclinazione).
@export var speed: float = 9.0
## Ma mai più di così (unità al secondo, gradi al secondo): se deve andare lontano ci mette di più.
@export var fastest: Vector2 = Vector2(50.0, 330.0)
@export var sway: Vector2 = Vector2(1.6, 0.5)
## Quanta parte dello schermo prende al massimo chi si guarda (larghezza, altezza); per due o per tutti, l'altezza.
@export var shares: Vector2 = Vector2(0.4, 0.52)
@export var group_share: float = 0.42
## Mai più vicino di così (unità).
@export var nearest: float = 3.3
## Dove sta sullo schermo chi si guarda (0 = a sinistra), da solo e in due; e quanto più in alto del centro.
@export var subject_x: Vector2 = Vector2(0.245, 0.235)
@export var subject_up: float = 0.045
## L'inclinazione: di uno, quanto cresce per ogni grado di scarto, di due o di tutti.
@export var tilt: float = 6.0
@export var tilt_per_degree: float = 0.3
@export var group_tilt: float = 11.0
## Ogni carta si guarda da un po' più di qua o di là (gradi, a turno).
@export var offsets: PackedFloat32Array = PackedFloat32Array([-9.0, 9.0, -4.0])

@export_group("Chi si guarda")
## Larghezza e altezza (unità): il domatore a piedi, in sella, tutta la squadra. Dei mostri le dà il disegno.
@export var tamer_size: Vector2 = Vector2(1.1, 1.9)
@export var ride_size: Vector2 = Vector2(2.9, 2.7)
@export var squad_size: Vector2 = Vector2(6.0, 3.6)
## Quanto stanno distanti i due di una reazione: almeno così, e se sono grossi questa parte delle loro larghezze.
@export var pair_gap: float = 1.55
@export var pair_room: float = 0.95

@export_group("Da che parte")
## Per trovare un lato libero: quanti versi prova, ogni quanti gradi, quanto pesa ogni grado; quanto pesa
## il domatore in sella che gli sta davanti.
@export var ways: int = 21
@export var way_step: float = 11.0
@export var turn_weight: float = 0.012
@export var person_weight: float = 1.2
## Se da nessuna parte è libero, di quanto si può salire (gradi), e quanto pesa ogni grado; quanto pesa una cosa
## solida in mezzo.
@export var rises: PackedFloat32Array = PackedFloat32Array([0.0, 12.0, 24.0, 36.0])
@export var rise_weight: float = 0.03
@export var solid_weight: float = 6.0

@export_group("Attorno")
## Quanto si scurisce il resto (0-1) e in quanti secondi.
@export_range(0.0, 1.0, 0.01) var darkness: float = 0.7
@export var dark_seconds: float = 0.4
@export var mates_tint: Color = Color(0.5, 0.5, 0.58)
## La luce del suo colore sui nemici vicini: quanto è forte e fin dove arriva.
@export var glow: float = 0.3
@export var glow_reach: float = 7.0
## In quanti secondi si apre l'erba davanti a chi si guarda.
@export var part_seconds: float = 0.2

@export_group("Quando si prende una carta")
## Quanto si guarda chi la riceve esultare. Chi sceglie subito aspetta di meno: al più la parte cheer_share di quanto
## la schermata è stata aperta.
@export var cheer_seconds: float = 0.5
@export var cheer_share: float = 0.6
@export var cheer_least: float = 0.15
## E quanto dopo, mentre la telecamera torna, riparte il gioco.
@export var back_seconds: float = 0.25
## Il lampo del suo colore: quanto dura.
@export var flash_seconds: float = 0.4
