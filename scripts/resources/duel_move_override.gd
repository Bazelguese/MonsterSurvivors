class_name DuelMoveOverride
extends Resource
## Corregge a mano la famiglia di una singola mossa nel duello col boss
## (docs/PIANO_BOSS.md, sezione 6), quando gesto ed effetto non bastano.

@export var move: TechniqueData
@export var family: DuelConfig.Family = DuelConfig.Family.STRIKE
