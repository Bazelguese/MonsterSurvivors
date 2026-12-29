class_name ChoirCue
extends Resource
## Un suono del Coro: in quale movimento parte, e a che secondo del movimento. Li scrive tools/choir_bake.py.

## Il movimento (ChoirMove.id). Con _face in fondo vale solo per il volto; senza, per tutti e due i corpi
## (se il volto ne ha uno suo, conta quello).
@export var movement: StringName
@export var at: float = 0.0
@export var sound: SoundData
## Il secondo del suono in cui arriva il colpo (-1 = non è un colpo). Allora conta questo, non at: nel duello il
## colpo riparte dall'agguato e può metterci più o meno, e il suono comincia da dove serve per battere con lui.
@export var lands: float = -1.0
## Vero se batte quando il colpo arriva addosso, non quando parte (BossModel.flight).
@export var arrives: bool = false
## Di quanti dB è più piano che nei suoi dati.
@export var quieter: float = 0.0
