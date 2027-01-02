class_name MoveTrialConfig
extends Resource
## I numeri della mossa da imparare provata dal mostro dove si sta giocando (MoveTrial): la telecamera, da che
## parte la lancia, i tempi della prova. Le distanze sono in unità, gli angoli in gradi, i tempi veri.

@export_group("Telecamera")
@export var lens: float = 38.0
@export var speed: float = 5.2
@export var sway: Vector2 = Vector2(1.3, 0.4)
## Fin dove arriva la mossa, dalla più corta alla più lunga; e per ognuna delle due: distanza, inclinazione, dove sta
## il mostro sullo schermo (0 = dal lato da cui lancia).
@export var wide: Vector2 = Vector2(2.4, 7.5)
@export var near_view: Vector3 = Vector3(4.6, 11.0, 0.3)
@export var far_view: Vector3 = Vector3(8.4, 19.0, 0.21)
## Dove sta il mostro se la mossa gli resta attorno, e se è per il domatore.
@export var self_x: float = 0.42
## Una mossa che gli resta attorno è un anello intero: si guarda da più lontano di quanto è larga.
@export var self_wide: float = 1.6
@export var tamer_x: float = 0.33
## Quanto è alto il punto guardato, e quanto lo si tiene sopra il centro (parte dello schermo: sotto c'è lo strappo).
@export var look_height: float = 0.55
@export var look_up: float = 0.075
## In salita lo sguardo segue questa parte del dislivello fin dove arriva il colpo, al più di tanto.
@export var slope_share: float = 0.4
@export var slope_most: float = 0.6
## Il posto libero dello schermo, da -1 a 1: in alto, in basso (sopra lo strappo), di lato.
@export var sight: Vector3 = Vector3(0.84, -0.4, 0.95)
## Un mostro alto: quanta parte dello schermo prende al massimo, e a che parte della sua altezza si guarda.
@export var tallest: float = 0.46
@export var look_share: float = 0.36

@export_group("Da che parte")
## La mossa va di lato e verso il fondo.
@export var aim_degrees: float = 34.0
@export var ways: int = 31
@export var way_step: float = 12.0
## Dove può cadere una mossa a cerchio, e quanto lontano si guarda al massimo.
@export var reaches: PackedFloat32Array = PackedFloat32Array([2.6, 3.4, 4.2, 5.0, 5.8])
@export var longest: float = 6.5
## Quanto vale ogni nemico preso (al più most_caught), e quanto pesano: ogni grado di giro, il mostro coperto dal
## terreno, le cose solide davanti, quelle fra lui e il bersaglio, ogni nemico davanti a lui.
@export var caught_weight: float = 0.42
## Prenderne almeno uno vale di più: una mossa provata a vuoto non dice niente. Più anche del domatore sulla strada
## del colpo (before, lane e cut_man_weight insieme).
@export var first_caught: float = 3.2
@export var most_caught: int = 8
@export var turn_weight: float = 0.007
@export var hidden_weight: float = 1.5
## Chi si sposta con la mossa e finirebbe fuori dall'inquadratura.
@export var away_weight: float = 4.0
@export var boxed_weight: float = 4.0
## Quanto schermo può riempire una cosa solida davanti al mostro (0-1), e quanto pesa oltre.
@export var filled_free: float = 0.12
@export var filled_weight: float = 10.0
@export var lane_weight: float = 2.0
@export var crowd_weight: float = 0.35
## Il domatore coperto, quando la mossa è per lui.
@export var tamer_weight: float = 0.8
## Il domatore non cambia posto da una mossa all'altra. Se è per lui, di quanto si prova a girare attorno a dove li si
## vede bene tutti e due, e quante volte.
@export var tamer_ways: int = 7
@export var tamer_step: float = 9.0
## Nelle altre quanto pesano: passare dall'altro lato rispetto a quella di prima, lui davanti al mostro o al colpo, lui
## sulla strada del colpo, lui addosso alla telecamera (da quanto vicino, e in quanta strada smette di pesare), lui
## tagliato dal bordo dello schermo.
@export var side_weight: float = 0.3
@export var before_man_weight: float = 2.1
@export var lane_man_weight: float = 1.0
@export var near_man_weight: float = 2.5
@export var near_man: Vector2 = Vector2(1.9, 1.5)
@export var cut_man_weight: float = 0.5
## Scegliendo il suo posto: quanto pesa averlo dalla parte dei nemici.
@export var crowd_side_weight: float = 1.5

@export_group("La prova")
## Quanto si aspetta la prima volta, e quando si guarda un'altra mossa; ogni quanto la rifà.
@export var first_wait: float = 0.55
@export var next_wait: float = 0.3
@export var loop_seconds: float = 2.7
## Il gesto: quando colpisce, quando finisce, il ritorno.
@export var act_seconds: Vector3 = Vector3(0.26, 0.45, 0.5)
## Il disegno della mossa va più piano che in partita.
@export_range(0.1, 1.0, 0.01) var effect_pace: float = 0.55
## Dopo quanto dal disegno i nemici presi lampeggiano, se il disegno non ha una sua rincorsa; quanto ci mette il lampo
## a correre (secondi per unità) e quanto dura su ognuno.
@export var hit_wait: float = 0.1
@export var flash_run: float = 0.055
@export var flash_seconds: float = 0.075
@export var shake: float = 0.07
@export var shake_seconds: float = 0.3
## Una mossa che lo sposta: quando parte, quando torna al suo posto e in quanto, e quanto si alza.
@export var go_at: float = 0.1
@export var home_at: float = 1.35
@export var home_seconds: float = 0.4
@export var leap: Vector2 = Vector2(0.9, 0.7)
## I disegni delle mosse coi loro tempi: gli stessi della partita.
@export var effects: AttackEffectsConfig

@export_group("Attorno")
@export_range(0.0, 1.0, 0.01) var darkness: float = 0.5
@export var dark_seconds: float = 0.4
@export var mates_tint: Color = Color(0.45, 0.45, 0.53)
@export var glow: float = 0.25
@export var glow_reach: float = 7.0
@export var hit_glow: float = 1.1
@export var hit_glow_seconds: float = 0.9
## Quanto si vede attorno al mostro e al bersaglio prima del buio (unità).
@export var pad: float = 2.2
## Dove si mette il domatore con la prima mossa (poi non si sposta): accanto e dietro al mostro, o davanti se la mossa
## è per lui (di lato, verso il fondo).
## Dei posti accanto e dietro prende il primo dove non ha pietre addosso o davanti.
@export var tamer_behind: PackedVector2Array = PackedVector2Array([Vector2(-1.7, -0.4), Vector2(-1.6, -1.2), Vector2(-2.3, -0.9), Vector2(-1.3, 0.7), Vector2(-0.9, -1.6), Vector2(-2.6, 0.2), Vector2(0.5, -1.9)])
@export var tamer_ahead: Vector2 = Vector2(2.2, -0.3)
@export var part_radius: float = 2.4
## E quanto in più per ogni unità di strada del colpo: il varco è attorno alla sua metà.
@export var part_share: float = 0.3
