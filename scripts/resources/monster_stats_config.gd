class_name MonsterStatsConfig
extends Resource
## Come le statistiche dei mostri diventano numeri. I valori veri sono in
## data/config/monster_stats.tres. Tutti segnaposto (vedi DESIGN.md, "I mostri").

## Moltiplicatore per ogni valore della scala da 1 a 5 (l'elemento 0 non si usa):
## 3 è la media e vale 1.
@export var scale_multipliers: PackedFloat32Array = PackedFloat32Array()
## Di quanto cresce, a ogni livello del mostro, una statistica del suo profilo
## (0.06 = +6%) e una delle altre. Le percentuali si sommano livello dopo
## livello: al livello 11, +60% e +20%.
@export var growth_main_per_level: float = 0.0
@export var growth_other_per_level: float = 0.0
## Il salto di tutte le statistiche quando il mostro evolve (0.2 = +20%).
@export var evolution_jump: float = 0.0

@export_group("Vita dei mostri")
## La vita massima per ogni valore della scala da 1 a 5 (l'elemento 0 non si
## usa). Crescita di livelli, carte ed evoluzione la moltiplica come le altre.
@export var life_by_value: PackedFloat32Array = PackedFloat32Array()
## Quanto danno toglie ogni punto di Difesa o Difesa magica (0.1 = 10%: a 1
## toglie il 10%, a 3 il 30%, a 5 il 50%). La crescita moltiplica anche questa.
@export var defense_per_point: float = 0.0
## Oltre questa parte del danno la difesa non va mai (0.75 = 75%).
@export var defense_cap: float = 0.0


## La vita massima di un mostro con Vita "value" (1-5) e crescita "growth"
## (la somma di livelli, carte ed evoluzione: 0.2 = +20%).
func max_life(value: int, growth: float = 0.0) -> float:
	if life_by_value.size() < 2:
		return 0.0
	return life_by_value[clampi(value, 1, life_by_value.size() - 1)] * (1.0 + growth)


## Che parte del danno toglie una Difesa (o Difesa magica) "value" con crescita
## "growth": mai oltre defense_cap.
func defense_share(value: int, growth: float = 0.0) -> float:
	return clampf(defense_per_point * value * (1.0 + growth), 0.0, defense_cap)


## Il danno che arriva a un mostro: prima debolezza o resistenza dei suoi
## elementi al colpo (gli stessi moltiplicatori dei nemici, dalla tabella),
## poi la difesa che vale per quel colpo (defense_cut, da defense_share).
static func damage_to_monster(damage: float, attack_type: TypeData, monster_types: Array[TypeData], defense_cut: float, chart: TypeChart) -> float:
	var result: float = damage
	if chart != null:
		var score: int = chart.matchup(attack_type, monster_types)
		if score > 0:
			result *= chart.weakness_multiplier
		elif score < 0:
			result *= chart.resistance_multiplier
	return result * (1.0 - defense_cut)
