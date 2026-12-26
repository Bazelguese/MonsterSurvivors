class_name MonsterValues
extends Resource
## Le dieci statistiche di partenza di un mostro nel sistema nuovo (DESIGN.md,
## "Mosse, statistiche e crescita: il sistema nuovo"): da 10 a 100, 50 è la
## media, 500 in tutto. E la sua indole, la statistica che cresce sempre.
## I file di data/values/ li scrive tools/monster_values.py: si cambiano lì.

## L'indole: a ogni livello prende punti qualunque mossa porti il mostro.
@export var nature: MonsterData.Stat = MonsterData.Stat.POWER
@export_range(10, 100) var power: int = 50
@export_range(10, 100) var affinity: int = 50
@export_range(10, 100) var attack_speed: int = 50
@export_range(10, 100) var cooldown: int = 50
@export_range(10, 100) var area: int = 50
@export_range(10, 100) var reach: int = 50
@export_range(10, 100) var movement: int = 50
@export_range(10, 100) var life: int = 50
@export_range(10, 100) var defense: int = 50
@export_range(10, 100) var magic_defense: int = 50


func value(stat: MonsterData.Stat) -> int:
	match stat:
		MonsterData.Stat.POWER:
			return power
		MonsterData.Stat.AFFINITY:
			return affinity
		MonsterData.Stat.ATTACK_SPEED:
			return attack_speed
		MonsterData.Stat.COOLDOWN:
			return cooldown
		MonsterData.Stat.AREA:
			return area
		MonsterData.Stat.REACH:
			return reach
		MonsterData.Stat.MOVE_SPEED:
			return movement
		MonsterData.Stat.LIFE:
			return life
		MonsterData.Stat.DEFENSE:
			return defense
		_:
			return magic_defense


func total() -> int:
	var sum: int = 0
	for stat: int in MonsterData.STAT_NAMES.size():
		sum += value(stat as MonsterData.Stat)
	return sum
