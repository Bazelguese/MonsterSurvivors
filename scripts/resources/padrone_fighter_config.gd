class_name PadroneFighterConfig
extends Resource
## Come combatte il Padrone (PadroneFighter): quello che ha solo lui, oltre ai numeri di BossModelConfig.
## Un file: data/config/padrone_fighter_own.tres. Dove ci sono due numeri: in piedi, a quattro zampe.

## Va addosso al bersaglio a passi: in quanto al massimo, quanto prima del colpo è già piantato, e fin dove (a grandezza 1).
@export var leap_seconds: float = 1.1
@export var plant_seconds: float = 0.1
@export var leap_most: float = 10.0
## Dopo il colpo torna al suo posto a passi, senza voltarsi: in quanto.
@export var home_seconds: float = 1.0
## In agguato e quando non attacca: in quanto si gira e si rimette a posto.
@export var settle_seconds: float = 0.62
## Nella tana, con la mano piantata: in quanto il palmo va proprio sul punto.
@export var held_seconds: float = 0.1
## Di quanti gradi si gira al massimo verso chi ha nel mirino.
@export var turn_degrees: float = 50.0
## La spazzata che prende tutti: si pianta davanti alla squadra, almeno a tanto da ognuno, e gira il braccio. Da che
## secondo a che secondo del gesto la mano può toccare qualcuno.
@export var row_room: float = 2.6
@export var row_span: Vector2 = Vector2(0.76, 1.1)
## In quella spazzata di quanti gradi gira anche il bacino, da una parte e dall'altra, sui piedi piantati (in piedi, a quattro zampe).
@export var row_twist: Vector2 = Vector2(8.0, 18.0)
## Dove sta, rispetto a lui e a grandezza 1, chi tiene sotto la zampa: per ogni movimento (tools/padrone_caress.py, UNDER_PAW), e
## per la bocca aperta che lo aspetta.
@export var captive_places: Dictionary[StringName, Vector3] = {}
## A che punto stringe la sciarpa di chi tiene al guinzaglio: fra polso e punta delle dita, e fra testa e punta del muso.
@export_range(0.0, 1.0, 0.01) var leash_fist: float = 0.55
@export_range(0.0, 1.0, 0.01) var leash_teeth: float = 0.72
@export_group("I passi")
## Di quanto un piede può restare indietro prima di fare un passo, quanto lo può fare lungo, e quanto lo alza (a grandezza 1).
@export var step_reach: float = 0.45
@export var step_longest: float = 1.7
@export var step_lift: float = 0.5
## Quanto dura un passo da fermo e quando corre, e a che velocità corre.
@export var step_seconds: Vector2 = Vector2(0.26, 0.17)
@export var step_fast: float = 8.0
## Quanto appoggia il piede più avanti di dove sarà il corpo (parti di un passo).
@export var step_ahead: float = 0.5
## Fin dove può scendere il bacino perché le gambe arrivino, e in quanto.
@export var step_drop: float = 0.7
@export var step_drop_seconds: float = 0.05
## Di quanti gradi pende in avanti quando va addosso a qualcuno, e in quanto.
@export var step_lean: float = 11.0
@export var step_lean_seconds: float = 0.09
## In quanto un piede torna a fare quello che dice il movimento, quando è il movimento ad alzarlo.
@export var step_free_seconds: float = 0.07
## Quanto ogni falda del cappotto segue la gamba (0-1).
@export var step_flaps: Dictionary[String, float] = {"flapF": 0.75, "flapS": 0.5, "flapB": 0.3}
@export_group("")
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
