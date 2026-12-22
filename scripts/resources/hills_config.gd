class_name HillsConfig
extends Resource
## Numeri della scena di prova delle colline (docs/PIANO_MAPPA3D.md, passo T3).
## I valori veri sono in data/config/hills.tres.

@export_group("Terreno")
## Lato del campo quadrato e lato di un quadretto del rilievo (unità).
@export var size: float = 0.0
@export_range(0.1, 2.0, 0.05) var cell: float = 0.25
## Le colline: x, z del centro, raggio, altezza.
@export var hills: Array[Vector4] = []
## Gli altopiani: x, z del centro, raggio della cima, altezza.
@export var plateaus: Array[Vector4] = []
## Le due rampe di ogni altopiano, nello stesso ordine: verso dove scendono
## (gradi: 0 = est, 90 = sud).
@export var ramps: Array[Vector2] = []
@export var ramp_length: float = 0.0
@export var ramp_half_width: float = 0.0
## Quanto è larga la parete, dalla cima alla base (più è stretta, più è ripida).
@export var wall_width: float = 0.0
## Oltre questa pendenza non si passa.
@export_range(5.0, 85.0, 1.0, "degrees") var max_slope: float = 40.0

@export_group("Telecamera")
## Quanto in fretta segue la quota del domatore, e quanto sta sopra il terreno.
@export var height_follow: float = 0.0
@export var ground_margin: float = 0.0

@export_group("Nemici")
@export var enemy_count: int = 0
@export var enemy_step: int = 0

@export_group("Mostri")
@export var monsters: Array[MonsterData] = []
@export var monster_height: float = 0.0
@export var monster_speed: float = 0.0
## Distanza fra uno e l'altro lungo la strada fatta dal domatore.
@export var monster_gap: float = 0.0
