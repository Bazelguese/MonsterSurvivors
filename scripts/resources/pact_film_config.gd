class_name PactFilmConfig
extends Resource
## I numeri del patto girato dove si gioca (PactFilm): telecamera, strappo, tempi. Distanze in unità, angoli in gradi,
## tempi veri; i pixel sono quelli di uno schermo di 1920 x 1080.

@export_group("Telecamera")
@export var lens: float = 36.0
@export var speed: float = 4.6
@export var near_speed: float = 3.2
@export var sway: Vector2 = Vector2(1.6, 0.4)
## Per trovare un lato libero: quanti versi prova, ogni quanti gradi, quanto pesa ogni grado, una cosa solida davanti,
## il terreno davanti, un posto dove non si può stare, una cosa solida subito dietro (coprirebbe il fondale).
@export var ways: int = 31
@export var way_step: float = 12.0
## Il domatore dalla parte dei nemici vicini (entro crowd_near): poi, provando le mosse, i colpi gli passerebbero
## addosso, perché non si sposta più.
@export var crowd_side_weight: float = 1.0
@export var crowd_near: float = 7.0
@export var turn_weight: float = 0.012
@export var solid_weight: float = 6.0
@export var hidden_weight: float = 3.0
@export var blocked_weight: float = 4.0
@export var backed_weight: float = 1.6
## Quanto pesa che fra lei e lui il terreno salga o scenda.
@export var steep_weight: float = 3.0

@export_group("Il prezzo")
## La creatura a sinistra, il domatore a destra, un po' più avanti: quanto lontano (al meno, e oltre alla metà di lei) e
## di quanti gradi è girata la loro linea.
@export var apart: float = 1.55
@export var elbow: float = 0.95
@export var lean: float = 18.0
## Distanza con una creatura piccola, e quanto alte e larghe stanno insieme a quella distanza.
@export var price_distance: float = 4.3
@export var price_fits: Vector2 = Vector2(2.9, 1.45)
@export var price_tilt: float = 7.5
@export var price_look: Vector2 = Vector2(0.72, 0.66)
## Su un pendio, di quanto lo sguardo segue lui (1) invece di lei (0).
@export var price_rise: float = 0.75
## Quanto sopra il centro (parte dello schermo: sotto ci sono le scritte).
@export var look_up: float = 0.125
## Ogni prezzo si guarda da un po' più di qua e più da vicino.
@export var price_turns: PackedFloat32Array = PackedFloat32Array([0.0, -11.0, 9.0])
@export var price_closer: PackedFloat32Array = PackedFloat32Array([0.0, 0.35, 0.2])
@export var price_light: float = 0.85
@export var price_dark: float = 0.3

@export_group("Lo strappo")
## Quanto si guarda prima che si strappi.
@export var arrive_seconds: float = 0.85
@export var tear_seconds: float = 0.2
## Quanto oltre l'occhio più grande passa, quanto lo segue, e in che parte dello schermo resta comunque.
@export var eye_room: float = 30.0
@export var follow: float = 10.0
@export var cut_least: float = 420.0
@export var cut_most: float = 1180.0
## In quanto sparisce, e quanto ci mettono le tinte.
@export var gone_seconds: float = 0.8
@export var force_seconds: float = 0.18
@export var jolt_seconds: float = 0.3
@export var shake: float = 0.06
@export var shake_seconds: float = 0.4
@export var tear_sound: SoundData

@export_group("È libera")
@export var free_distance: float = 3.1
## Quanto è alta a quella distanza: se lo è di più si sta più lontani. E dove sta sullo schermo (0 = a sinistra).
@export var free_fits: float = 1.2
@export var free_x: float = 0.4
@export var free_tilt: float = 7.0
## Dopo quanto compare il nome, e quando si passa oltre.
@export var name_after: float = 0.85
@export var free_seconds: float = 2.1
@export var dawn_seconds: float = 0.6

@export_group("La passiva")
@export var passive_x: float = 0.5
@export var passive_turns: PackedFloat32Array = PackedFloat32Array([0.0, -14.0, 12.0])
@export var page_dark: float = 0.5

@export_group("Chi lasci")
## La fila sta dietro al domatore: quanto lontano da lei, quanto posto fra uno e l'altro, di quanto si fa avanti quello
## guardato.
@export var row_away: float = 2.9
@export var row_gap: float = 0.45
@export var row_step: float = 0.75
@export var row_step_seconds: float = 0.28
@export var row_distance: float = 5.0
## Quanto sono alti a quella distanza, al più; quanto può stare di lato quello guardato.
@export var row_fits: float = 1.7
@export var row_off: float = 1.25
@export var row_tilt: float = 8.0
@export var row_turn: float = 2.2
@export var row_tint: Color = Color(0.3, 0.3, 0.38)
@export var row_light: float = 0.35
## Chi se ne va: quando si volta, quanto si guarda, a che velocità cammina.
@export var leave_turns_at: float = 0.3
@export var leave_seconds: float = 1.25
@export var leave_speed: float = 2.9

@export_group("Attorno")
@export var glow: float = 0.3
@export var glow_reach: float = 5.0
@export var part_radius: float = 2.0
