class_name ChoirModelConfig
extends Resource
## Il Coro, il boss fatto di maschere (ChoirModel): com'è messo il corpo, dove stanno le maschere, come
## seguono chi le guarda, il volto grande, colori e luce. Misure a grandezza 1, da moltiplicare per size.

@export var size: float = 2.7

@export_group("La stoffa")
## La strada del corpo, dalla coda alla cima del collo.
@export var spine: PackedVector3Array = PackedVector3Array()
## Quando è caduto vuoto, sotto il volto grande.
@export var fallen: PackedVector3Array = PackedVector3Array()
## Quanto è schiacciata quando è vuota (parte dell'altezza).
@export var fallen_flat: float = 0.24
## Quanto è grossa lungo la strada: parte (0-1) e raggio. Come GIRTH di tools/choir_model.py.
@export var girth: PackedVector2Array = PackedVector2Array()
## Quanto striscia sul posto, e quanto ondeggia la cima.
@export var crawl: float = 0.07
@export var sway: float = 0.30
## Il respiro: di quanto si gonfia e quanto in fretta (radianti al secondo).
@export var breath: float = 0.05
@export var breath_speed: float = 2.4

@export_group("Le maschere sul corpo")
@export var mask_size: float = 0.5
## Sul collo: quante, dove comincia la prima (parte della strada), ogni quanto, e a che gradi dal davanti.
@export var neck_count: int = 14
@export var neck_from: float = 0.985
@export var neck_step: float = 0.026
@export var neck_degrees: PackedFloat32Array = PackedFloat32Array()
## Sulle spire: le stesse cose.
@export var coil_count: int = 24
@export var coil_from: float = 0.6
@export var coil_step: float = 0.0225
@export var coil_degrees: PackedFloat32Array = PackedFloat32Array()
## Quanto stanno staccate dalla stoffa.
@export var gap: float = 0.15
## Dove si coprono stanno una sull'altra come tegole: quanto dista chi sta davanti (parte della loro
## grandezza), quanto si possono scostare al massimo, e quanto in fretta.
@export var tile: float = 0.48
@export var most_lift: float = 0.6
@export var lift_speed: float = 9.0
## Quanto stanno storte (gradi, al massimo o quasi) e quanto in basso possono arrivare.
@export var crooked: float = 7.0
@export var lowest: float = 0.27

@export_group("Dove guardano")
## Quanto in fretta scivolano sulla stoffa per restare dalla parte di chi guarda: in cima e in coda.
@export var slide_top: float = 3.2
@export var slide_tail: float = 1.4
## In quanto si voltano verso qualcun altro, e quanto dopo si volta quella in ritardo.
@export var turn_seconds: float = 0.13
@export var late_seconds: float = 0.85
## Quale è in ritardo (0 = quella in cima).
@export var late: int = 5

@export_group("Il volto grande")
@export var face_center: Vector3 = Vector3(0.0, 2.05, 0.25)
## Mezza larghezza e mezza altezza, e quanto è larga la mascella (parte).
@export var face_half: Vector2 = Vector2(1.48, 1.9)
@export var jaw: float = 0.84
## Ogni quanto sta una maschera (di lato, in alto), quanto è grande, e quanto il volto è curvo.
@export var face_step: Vector2 = Vector2(0.27, 0.285)
@export var face_mask_size: float = 0.36
## Stanno su tre strati, a scacchi, perché si coprano senza bucarsi: quanto dista uno dall'altro.
@export var face_layer: float = 0.1
## Di quanto viene avanti chi mostra la schiena.
@export var face_back_ahead: float = 0.08
@export var face_bend: float = 0.16
## Quanto in fretta il volto si gira verso chi guarda.
@export var face_turn: float = 1.6
## Gli occhi: dove stanno (di lato, in alto), quanto sono grandi, la pupilla e quanto si sposta.
@export var socket_at: Vector2 = Vector2(0.62, 0.46)
@export var socket_half: Vector2 = Vector2(0.43, 0.4)
@export var pupil_radius: float = 0.165
@export var pupil_reach: Vector2 = Vector2(0.17, 0.12)
## La bocca: dove sta, quanto è larga, quanto è alta chiusa e spalancata.
@export var mouth_down: float = 0.95
@export var mouth_half: float = 0.56
@export var mouth_tall: Vector2 = Vector2(0.15, 0.58)
## Il sorriso: mezza larghezza, in basso, quanto sale ai lati, mezzo spessore.
@export var smile: Vector4 = Vector4(0.88, 1.06, 0.72, 0.16)

@export_group("Colori e luce")
@export var light_from: Vector3 = Vector3(-0.6, 0.75, 0.45)
@export var tone_dark: Vector3 = Vector3(0.30, 0.27, 0.42)
@export var tone_middle: Vector3 = Vector3(0.72, 0.66, 0.80)
@export var tone_light: Vector3 = Vector3(1.22, 1.12, 1.08)
## Da dove a dove si passa dallo scuro al medio (x, y) e dal medio al chiaro (z, w).
@export var steps: Vector4 = Vector4(0.25, 0.60, 0.55, 0.92)
@export var moon_direction: Vector3 = Vector3(0.7, 0.2, -0.7)
@export var rim_color: Vector3 = Vector3(0.62, 0.52, 1.0)
@export var rim_strength: float = 2.0
@export var rim_from: float = 0.35
@export var eye_boost: Vector3 = Vector3(1.6, 1.0, 1.0)
## Le maschere che fanno la pupilla del volto: di che rosso, e quanto.
@export var pupil_color: Color = Color(1.0, 0.1, 0.06)
@export_range(0.0, 1.0, 0.05) var pupil_tint: float = 0.85
## L'ombra: quanto si allunga per ogni unità di altezza, e di che colore.
@export var shadow_reach: Vector2 = Vector2(0.4, 0.7)
@export var shadow_color: Color = Color(0.0, 0.0, 0.02, 0.5)
@export var shadow_lift: float = 0.03
