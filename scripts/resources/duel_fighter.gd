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
## Per ogni mossa, di quanto i potenziamenti presi in partita ne alzano il
## danno (1.2 = +20%). Vuoto o più corto delle mosse = nessun potenziamento.
@export var move_damage_factors: PackedFloat32Array = PackedFloat32Array()
## La meccanica della sua linea a fine partita, da 0 (vuota) a 1 (piena): nel
## duello diventa tacche in proporzione.
@export_range(-1.0, 1.0, 0.01) var line_share: float = -1.0
## Gli elementi delle ossa che porta addosso, uno per élite battuto (gipeto: con Souvenir).
@export var trophies: Array[TypeData] = []
## La sua passiva, una per tutta la partita (DuelPassives).
@export var passive: PassiveData
## I frutti dell'attacco base, nell'ordine in cui li ha mangiati, e quali di questi due volte (DuelFruits).
@export var fruits: Array[FruitData] = []
@export var ripe: Array[FruitData] = []

@export_group("Vita dei mostri")
## Vita dei mostri (passo V9): la vita massima e quella che aveva a 10:00
## (-1 = piena; 0 = era a terra: entra con knocked_out_entry_share della
## configurazione). Con max_life a 0 (squadre scritte a mano) vita e difese si
## ricavano dalle statistiche del mostro e dal suo stadio.
@export var max_life: float = 0.0
@export var life: float = -1.0
## Che parte del danno tolgono Difesa e Difesa magica (MonsterStatsConfig.defense_share).
@export var defense_cut: float = 0.0
@export var magic_cut: float = 0.0

@export_group("Le dieci statistiche")
## Quanto vale adesso ogni statistica (50 = la media), in ordine di
## MonsterData.Stat: le manda la partita. Vuoto (squadre scritte a mano, scala
## vecchia) = nel duello contano solo Potenza, vita e difese.
@export var values: PackedFloat32Array = PackedFloat32Array()


## Gli elementi che ha allo stadio in cui arriva.
func elements() -> Array[TypeData]:
	return monster.elements(stage - 1)


## Lo stesso mostro come sarebbe in partita a questo livello, allenato dalle mosse che
## ha e con la strada della sua indole a ogni evoluzione: per le squadre scritte a mano.
func grown(stats: MonsterStatsConfig, level: int, slots: int = 4) -> DuelFighter:
	var out: DuelFighter = duplicate() as DuelFighter
	var trained: PackedInt32Array = PackedInt32Array()
	var fitted: Array[TechniqueData] = []
	for move: TechniqueData in moves:
		trained.append(move.trains)
		# Come in partita: Assalto e le mosse del corpo hanno l'elemento di chi le usa.
		fitted.append(move.fitted_to(monster, stage - 1))
	out.moves = fitted
	var gained: PackedFloat32Array = stats.points_of_level(monster, trained, slots)
	var path: GrowthPathData = stats.path_of_nature(monster)
	var now: PackedFloat32Array = PackedFloat32Array()
	for stat: int in gained.size():
		var value: float = stats.start_value(monster, stat as MonsterData.Stat) + gained[stat] * maxi(level - 1, 0) + stats.stage_points * (stage - 1)
		if path != null and path.has(stat):
			value += stats.path_points * (stage - 1)
		now.append(value)
	out.values = now
	out.power_multiplier = stats.multiplier_at(now[MonsterData.Stat.POWER])
	out.max_life = stats.wide_life(stats.multiplier_at(now[MonsterData.Stat.LIFE]))
	out.defense_cut = stats.wide_defense_share(stats.multiplier_at(now[MonsterData.Stat.DEFENSE]))
	out.magic_cut = stats.wide_defense_share(stats.multiplier_at(now[MonsterData.Stat.MAGIC_DEFENSE]))
	return out
