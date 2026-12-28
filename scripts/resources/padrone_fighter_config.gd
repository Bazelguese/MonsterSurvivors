class_name PadroneFighterConfig
extends Resource
## Come combatte il Padrone (PadroneFighter): quello che ha solo lui, oltre ai numeri di BossModelConfig.
## Un file: data/config/padrone_fighter_own.tres. Dove ci sono due numeri: in piedi, a quattro zampe.

## In quanto si butta sul bersaglio (finisce quando arriva il colpo), e fin dove (a grandezza 1).
@export var leap_seconds: float = 0.3
@export var leap_most: float = 3.0
## Quanto si alza saltando (parti della strada che fa), e fra un colpo e l'altro di una raffica quanto resta vicino (0-1).
@export var leap_arc: float = 0.1
@export_range(0.0, 1.0, 0.05) var leap_keep: float = 0.6
## In quanto torna al suo posto, quanto si alza saltando indietro, e di quanti gradi si gira al massimo verso chi ha nel mirino.
@export var home_seconds: float = 0.6
## Nella tana, con la mano piantata: in quanto il palmo va proprio sul punto.
@export var held_seconds: float = 0.1
@export var home_arc: float = 0.1
@export var turn_degrees: float = 50.0
## A quante unità al secondo va il suo passo com'è scritto (a grandezza 1).
@export var run_speeds: Vector2 = Vector2(3.0, 4.5)
@export var walk_speeds: Vector2 = Vector2(0.55, 0.8125)
@export_group("Lo sguardo")
## Di quanti gradi al massimo collo e testa si girano di lato, e su o giù, per tenere gli occhi su chi guarda.
@export var gaze_turn: float = 60.0
@export var gaze_tilt: float = 48.0
## Come si dividono il giro collo basso, collo alto e testa (in tutto 1).
@export var gaze_shares: Vector3 = Vector3(0.24, 0.31, 0.45)
## In quanto gli occhi arrivano su chi guarda quando cambia, e in quanto riprende a guardare dopo un movimento che non guarda.
@export var gaze_seconds: float = 0.12
@export var gaze_back_seconds: float = 0.25
## Verso dove guarda la testa da ferma, in piedi e a quattro zampe, nel verso della testa.
@export var gaze_upright: Vector3 = Vector3(0.0, -0.12, 1.0)
@export var gaze_crawling: Vector3 = Vector3(0.0, -0.06, 1.0)
## I movimenti che non guardano nessuno, o solo per un pezzo: da che secondo a che secondo guarda (0, 0 = mai). Chi non c'è
## guarda sempre. Col numero della forma in fondo (run_1) vale solo per quella: 0 in piedi, 1 a quattro zampe. Nei colpi smette
## poco prima di arrivare: lì il bersaglio è sotto di lui, e la testa segue la mano.
@export var gaze_spans: Dictionary[StringName, Vector2] = {}
@export_group("")
## In piedi, con che mano dà certi colpi, se non è quella del nome.
@export var upright_hands: Dictionary[StringName, String] = {}
## Quante volte su una, aspettando, si liscia la faccia invece di dare un ordine (1: ordini non ne dà più, Davide 2026-12-28).
@export_range(0.0, 1.0, 0.05) var smooth_share: float = 0.6
## Quanto gli brucia in gola quello che sta per sputare, in agguato (0-1).
@export_range(0.0, 1.0, 0.05) var ready_glow: float = 0.7
