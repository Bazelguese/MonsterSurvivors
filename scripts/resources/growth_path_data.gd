class_name GrowthPathData
extends Resource
## Una strada della crescita (DESIGN.md, "Come cresce un mostro"): si sceglie a
## ogni evoluzione, fra poche pescate a caso, e fa salire due statistiche.
## Quali ci sono lo dice data/config/monster_stats.tres.

@export var display_name: String = ""
@export var stat_a: MonsterData.Stat = MonsterData.Stat.POWER
@export var stat_b: MonsterData.Stat = MonsterData.Stat.MOVE_SPEED
## Cosa vuol dire giocando, in una frase.
@export_multiline var sentence: String = ""


func has(stat: MonsterData.Stat) -> bool:
	return stat == stat_a or stat == stat_b


## "Potenza e Velocità di movimento".
func stats_text() -> String:
	return "%s e %s" % [MonsterData.STAT_NAMES[stat_a], MonsterData.STAT_NAMES[stat_b]]
