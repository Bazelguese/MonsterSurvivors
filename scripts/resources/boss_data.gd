class_name BossData
extends Resource
## Il boss del duello: una creatura di una linea, corrotta e più grande, con
## due elementi. Un file .tres per boss in data/bosses/.

@export var display_name: String = ""
## La creatura (per lo sprite).
@export var monster: MonsterData
## Lo stadio della creatura, da 1 a 3.
@export_range(1, 3) var stage: int = 3
## I suoi elementi (due): decidono debolezze e resistenze.
@export var types: Array[TypeData] = []
@export var max_hp: float = 0.0
## Altezza dello sprite, in unità.
@export var sprite_size: float = 0.0
## I suoi attacchi, nell'ordine in cui li usa (a giro).
@export var attacks: Array[BossAttackData] = []
