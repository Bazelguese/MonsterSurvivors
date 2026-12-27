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
## Difesa "alla League of Legends" (deciso da Davide il 2026-12-21): ogni
## valore della scala (1-5) vale tanti punti di difesa, moltiplicati dalla
## crescita come le altre statistiche; la difesa toglie la parte
## punti / (punti + defense_half_points) del danno. Ogni punto rende un po'
## meno del precedente, ma vale sempre la stessa vita in più; non arriva mai al
## 100% e non serve un tetto. Con 20 e 100: a 1 toglie il 17%, a 3 il 38%, a
## 5 il 50%.
@export var defense_points_per_value: float = 0.0
## I punti di difesa a cui si toglie metà del danno.
@export var defense_half_points: float = 0.0

@export_group("Il sistema nuovo: dieci statistiche da 10 a 100")
## L'interruttore (DESIGN.md, "Mosse, statistiche e crescita: il sistema nuovo").
## Acceso: contano i valori di MonsterData.values, l'Affinità e la crescita a
## punti qui sotto, e i numeri sopra (scala 1-5, percentuali per livello) non si
## usano più, tranne defense_half_points. Spento: il gioco di prima.
@export var wide_scale: bool = false
## La media: un mostro con questo valore fa quello che è scritto sulla mossa.
@export var mean_value: float = 50.0
## Quanto vale un punto sopra o sotto la media (0.01 = l'1%).
@export var point_share: float = 0.01
## Sotto questo non si scende mai, nemmeno con un valore bassissimo.
@export var lowest_multiplier: float = 0.1
## Vita massima e punti di difesa di chi ha il valore medio.
@export var life_at_mean: float = 70.0
@export var defense_at_mean: float = 60.0
## I punti di ogni livello: a tutte e dieci, all'indole, e alla statistica che
## allena ognuna delle mosse portate.
@export var level_points: float = 1.0
@export var nature_points: float = 3.0
@export var training_points: float = 3.0
## Quanti posti contano al massimo sulla stessa statistica (un posto vuoto
## allena l'indole, e conta anche lui); quelli in più non danno niente.
@export var training_same_max: int = 2
## I punti di ogni evoluzione: a tutte e dieci, e alle due della strada scelta.
@export var stage_points: float = 10.0
@export var path_points: float = 25.0
## Le strade che esistono, e quante se ne offrono a ogni evoluzione.
@export var paths: Array[GrowthPathData] = []
@export var paths_offered: int = 3
## Quello che dura (stordito, confuso, scudi) e quanto lontano si spinge
## crescono con l'Affinità al massimo fino a tante volte.
@export var affinity_time_max: float = 2.0


## Il valore di partenza di una statistica nel sistema nuovo. Un mostro senza
## valori suoi (quelli delle prove) li prende dalla scala da 1 a 5, in modo che
## faccia esattamente quello che faceva.
func start_value(data: MonsterData, stat: MonsterData.Stat) -> float:
	if data.values != null:
		return float(data.values.value(stat))
	if stat == MonsterData.Stat.AFFINITY or scale_multipliers.size() < 2:
		return mean_value
	var old: float = scale_multipliers[clampi(data.stat_value(stat), 1, scale_multipliers.size() - 1)]
	return mean_value + (old - 1.0) / maxf(point_share, 0.0001)


## Per quanto si moltiplica un numero, con questo valore (50 = 1, 75 = 1,25).
func multiplier_at(value: float) -> float:
	return maxf(1.0 + (value - mean_value) * point_share, lowest_multiplier)


## Il moltiplicatore di partenza di una statistica (livello 1, stadio 1, senza
## carte), con l'interruttore che c'è: lo usano anche le prove.
func start_multiplier(data: MonsterData, stat: MonsterData.Stat) -> float:
	if wide_scale:
		return multiplier_at(start_value(data, stat))
	if stat == MonsterData.Stat.AFFINITY:
		return 1.0
	return scale_multipliers[clampi(data.stat_value(stat), 1, scale_multipliers.size() - 1)]


## L'indole del mostro; chi non ha valori suoi usa la prima statistica del suo
## profilo di prima.
func nature_of(data: MonsterData) -> MonsterData.Stat:
	return data.values.nature if data.values != null else data.growth_main_a


## I punti di un livello, uno per statistica: trained sono le statistiche
## allenate dalle mosse portate, slots quanti posti ha il mostro.
func points_of_level(data: MonsterData, trained: PackedInt32Array, slots: int) -> PackedFloat32Array:
	var points: PackedFloat32Array = PackedFloat32Array()
	points.resize(MonsterData.STAT_NAMES.size())
	points.fill(level_points)
	var nature: int = nature_of(data)
	points[nature] += nature_points
	var counted: PackedInt32Array = PackedInt32Array()
	counted.resize(points.size())
	for k: int in maxi(slots, trained.size()):
		var stat: int = trained[k] if k < trained.size() else nature
		if counted[stat] < training_same_max:
			counted[stat] += 1
			points[stat] += training_points
	return points


## La strada che contiene l'indole: quella di chi arriva già cresciuto.
func path_of_nature(data: MonsterData) -> GrowthPathData:
	for path: GrowthPathData in paths:
		if path.has(nature_of(data)):
			return path
	return null


## La forza di una cosa che toglie una parte (rallentato, indebolito): cresce
## con l'Affinità senza mai arrivare a togliere tutto.
static func stronger_share(share: float, affinity: float) -> float:
	return 1.0 - pow(1.0 - clampf(share, 0.0, 1.0), maxf(affinity, 0.0))


## Di quanto salgono tutte le statistiche con questi stadi in più ("" = niente).
func evolution_text(stages: int) -> String:
	if wide_scale:
		return "+%d a tutte" % roundi(stage_points * stages)
	return "+%d%%" % roundi(evolution_jump * stages * 100.0) if evolution_jump > 0.0 else ""


## Quanto dura di più quello che non può essere più forte (vedi affinity_time_max).
func time_factor(affinity: float) -> float:
	return minf(affinity, maxf(affinity_time_max, 1.0))


## Vita massima e parte di danno tolta, con un moltiplicatore già fatto.
func wide_life(multiplier: float) -> float:
	return life_at_mean * multiplier


func wide_defense_share(multiplier: float) -> float:
	var points: float = maxf(defense_at_mean * multiplier, 0.0)
	return points / maxf(points + defense_half_points, 0.0001)


## La vita massima di un mostro con Vita "value" (1-5) e crescita "growth"
## (la somma di livelli, carte ed evoluzione: 0.2 = +20%).
func max_life(value: int, growth: float = 0.0) -> float:
	if life_by_value.size() < 2:
		return 0.0
	return life_by_value[clampi(value, 1, life_by_value.size() - 1)] * (1.0 + growth)


## Che parte del danno toglie una Difesa (o Difesa magica) "value" con crescita
## "growth": punti / (punti + defense_half_points).
func defense_share(value: int, growth: float = 0.0) -> float:
	var points: float = maxf(defense_points_per_value * value * (1.0 + growth), 0.0)
	if points + defense_half_points <= 0.0:
		return 0.0
	return points / (points + defense_half_points)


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
