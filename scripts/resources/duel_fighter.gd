class_name DuelFighter
extends Resource
## Un mostro della squadra come arriva al duello: fa parte della "fotografia"
## della squadra (DuelSetup).

@export var monster: MonsterData
## Lo stadio a cui è arrivato, da 1 a 3.
@export_range(1, 3) var stage: int = 1
## Quanto vale la sua Potenza (statistica, livello, stadio, carte): moltiplica
## il danno di attacco base e mosse.
@export var power_multiplier: float = 1.0
## Le mosse che conosce (fino a 4).
@export var moves: Array[TechniqueData] = []
