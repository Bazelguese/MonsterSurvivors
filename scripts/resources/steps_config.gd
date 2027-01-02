class_name StepsConfig
extends Resource
## Come fa i passi un boss che si sposta mentre fa altro (BossSteps). Misure a grandezza 1.

## Di quanto un piede può restare indietro prima di fare un passo, quanto lo può fare lungo, e quanto lo alza.
@export var reach: float = 0.4
@export var longest: float = 1.2
@export var lift: float = 0.35
## Quanto dura un passo da fermo e quando corre, e a che velocità corre.
@export var seconds: Vector2 = Vector2(0.26, 0.15)
@export var fast: float = 5.0
## Quanto appoggia il piede più avanti di dove sarà il corpo (parti di un passo).
@export var ahead: float = 0.5
## Fin dove può scendere il bacino perché le gambe arrivino, e in quanto.
@export var drop: float = 0.45
@export var drop_seconds: float = 0.05
## Di quanti gradi pende in avanti quando va addosso a qualcuno, e in quanto.
@export var lean: float = 9.0
@export var lean_seconds: float = 0.09
## In quanto un piede torna a fare quello che dice il movimento, quando è il movimento ad alzarlo.
@export var free_seconds: float = 0.07
