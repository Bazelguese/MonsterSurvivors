class_name PrizeFilmConfig
extends Resource
## I numeri dei premi girati accanto alla loro luce (PrizeFilm). I posti sono contati dalla colonna di luce: x verso la
## destra dello schermo, y verso la telecamera. Distanze in unità, angoli in gradi, tempi veri.

@export_group("Telecamera")
@export var lens: float = 36.0
@export var speed: float = 4.6
@export var near_speed: float = 3.0
@export var sway: Vector2 = Vector2(1.4, 0.4)
@export var tilt: float = 7.0
@export var distance: float = 5.3
## Quanto è alto chi si guarda a quella distanza, al più; quanto è largo, al più, per contarlo intero (chi è più lungo
## esce a destra); quanto lontano si va comunque.
@export var fits: float = 1.58
@export var widest: float = 3.4
@export var farthest: float = 11.6
## Il punto guardato: di lato e in alto; e quanto sopra il centro dello schermo (sotto ci sono le scritte).
@export var look: Vector2 = Vector2(0.12, 0.95)
@export var look_up: float = 0.175
## Fra la prima e l'ultima scelta la telecamera gira di tanto.
@export var lean: Vector2 = Vector2(-7.0, 8.0)
## Quanto si guarda prima che arrivino le scritte.
@export var arrive_seconds: float = 0.9
## Per trovare il lato libero: quanti versi, ogni quanti gradi, e quanto pesa ogni cosa che dà fastidio.
@export var ways: int = 31
@export var way_step: float = 12.0
@export var turn_weight: float = 0.01
@export var solid_weight: float = 6.0
@export var hidden_weight: float = 3.0
@export var blocked_weight: float = 4.0
@export var seat_weight: float = 0.35
@export var steep_weight: float = 2.0
## Ogni unità che il domatore deve farsi da parte.
@export var walk_weight: float = 0.12

@export_group("I posti")
@export var man: Vector2 = Vector2(-1.75, 0.35)
## Chi si guarda: quanto lontano dalla luce comincia il suo corpo, e quanto verso la telecamera.
@export var beside: float = 1.1
@export var nearest: float = 1.7
@export var front: float = 0.1
## Chi aspetta, dal primo posto in poi; gli ultimi sono di chi è in riserva.
@export var seats: PackedVector2Array = PackedVector2Array([Vector2(-1.35, -2.6), Vector2(3.5, -2.6), Vector2(-4.1, -2.7), Vector2(5.2, -3.3), Vector2(-2.8, -4.3), Vector2(1.5, -4.5)])
## Con mostri più larghi di così i posti si allargano.
@export var seat_fits: float = 1.7
@export var step_speed: float = 8.5
## Chi cambia lato passa dietro alla luce, a questa profondità.
@export var behind: float = -2.4
@export var mates_tint: Color = Color(0.3, 0.29, 0.38)
## Chi è davanti e non si può scegliere.
@export var barred_tint: Color = Color(0.5, 0.5, 0.58)
## Il cerchio del posto in più quando è in riserva.
@export var ring_behind: Vector2 = Vector2(2.35, -2.5)

@export_group("La luce")
@export var thin: float = 0.45
@export var wide: float = 0.9
## Mentre si prova una mossa.
@export var trial_wide: float = 0.34
@export var trial_power: float = 0.55
@export var figure_place: Vector2 = Vector2(0.05, -0.35)
## Quanto è grande al più chi si vede nella luce (largo, alto).
@export var figure_most: Vector2 = Vector2(3.0, 2.5)
@export var figure_seconds: float = 0.45
@export var dark: float = 0.72
@export var glow: float = 0.5
@export var glow_reach: float = 6.0
@export var tamer_light: float = 0.9

@export_group("Il premio è suo")
## La luce gli corre addosso, per un attimo è tutto di luce, poi torna lui ed esulta.
## Chi è stato appena chiamato ci mette questo ad arrivare.
@export var walk_seconds: float = 0.7
@export var enter_seconds: float = 0.4
@export var filled_seconds: float = 0.6
@export var give_seconds: float = 1.7
## Chi evolve non aspetta: comincia subito la sua scena.
@export var evolve_at: float = 0.5
@export var dawn: float = 0.8
@export var shake: float = 0.05
@export var shake_seconds: float = 0.5
@export var give_sound: SoundData

@export_group("Attorno")
@export var clear: float = 2.3
@export var front_gap: float = -2.6
@export var part_radius: float = 2.2
