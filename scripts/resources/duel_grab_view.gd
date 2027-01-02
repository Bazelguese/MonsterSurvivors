class_name DuelGrabView
extends Resource
## Come si guarda un colpo in cui il boss prende qualcuno e se lo tiene (DuelGrab): il viaggio della camera, a tempo con il
## movimento del corpo. Le inquadrature sono contate da chi viene preso, col boss davanti (look_at: di lato, in alto,
## verso il boss; turn: 0 = di fianco). Stanno nei dati del corpo (BossBodyData.grab_views).

## Quale movimento del corpo.
@export var movement: StringName = &""
@export var shots: Array[DuelShot] = []
## A che secondo del movimento la camera è su ognuna.
@export var moments: PackedFloat32Array = PackedFloat32Array()
## Le inquadrature (dalla 0) a cui si arriva di colpo, in un istante di nero.
@export var cuts: PackedInt32Array = PackedInt32Array()
