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
@export var gap: float = 0.30
## E quanto cambia da una all'altra (parte di gap).
@export var gap_wild: float = 0.35
## Quanto sono in luce quelle in fondo alla coda (in cima sempre 1).
@export var coil_light: float = 0.5
## Dove si coprono stanno una sull'altra come tegole: quanto dista chi sta davanti (parte della loro
## grandezza), quanto si possono scostare al massimo, e quanto in fretta.
@export var tile: float = 0.66
@export var most_lift: float = 0.6
@export var lift_speed: float = 9.0
## Quanto stanno storte (gradi, al massimo o quasi) e quanto in basso possono arrivare.
@export var crooked: float = 7.0
@export var lowest: float = 0.27

@export_group("Le braccia")
## Ogni maschera è retta da una mano: dove sta il polso (come WRIST in tools/choir_faces.py), quanto è lungo il
## braccio, quanto il gomito va di lato e all'indietro. In parti della grandezza di una maschera.
@export var arm_wrist: Vector3 = Vector3(0.05, -0.17, -0.2)
@export var arm_length: float = 1.7
@export var arm_bend: Vector2 = Vector2(0.5, -0.3)
## Sotto la prima altezza (nel mondo) il gomito sta in alto, sopra la seconda pende.
@export var arm_low: Vector2 = Vector2(1.0, 2.6)
## Quanto più giù lungo la strada esce dalla stoffa, e quanto in fuori (1 = a filo della stoffa).
@export var arm_back: float = 0.02
@export var arm_root: float = 0.8
## Ogni braccio gira il gomito per non passare nella faccia di un'altra maschera: quanto le sta lontano (parte
## della loro grandezza), quanti ne ripensano a ogni fotogramma, e quanto in fretta si sposta.
@export var arm_clear: float = 0.5
@export var arm_thinks: int = 2
@export var arm_speed: float = 5.0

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
## Dove sta il centro del volto e quanto è alto (dove stanno le maschere: data/config/choir_face.tres).
@export var face_center: Vector3 = Vector3(0.0, 2.15, 0.1)
@export var face_height: float = 3.7
## Quanto le maschere seguono la pelle del volto invece di guardare tutte dritto (0-1).
@export_range(0.0, 1.0, 0.05) var face_follow: float = 0.3
## Di che colore sono in ombra e in luce, e quanto brillano i loro occhi (i due grandi restano accesi).
@export var face_shadow: Color = Color(0.10, 0.07, 0.16)
@export var face_light: Color = Color(1.0, 0.97, 0.92)
@export var face_eyes: float = 0.35
## Quanto in fretta il volto si gira verso chi guarda, e in quanti secondi cambia espressione.
@export var face_turn: float = 1.6
@export var face_change: float = 0.4
## Le pupille: quanto sono più grandi delle altre, quanto si spostano (parte dell'altezza del volto) e
## quanto stanno in fuori.
@export var pupil_scale: float = 1.4
@export var pupil_reach: Vector2 = Vector2(0.045, 0.02)
@export var pupil_ahead: float = 0.035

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
## Le maschere che fanno la pupilla del volto: di che rosso; e quanto prende colore una maschera tinta.
@export var pupil_color: Color = Color(1.0, 0.1, 0.06)
@export_range(0.0, 1.0, 0.05) var tint: float = 0.9
## L'ombra: quanto si allunga per ogni unità di altezza, e di che colore.
@export var shadow_reach: Vector2 = Vector2(0.4, 0.7)
@export var shadow_color: Color = Color(0.0, 0.0, 0.02, 0.5)
@export var shadow_lift: float = 0.03
