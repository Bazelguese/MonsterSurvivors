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
@export_range(0.0, 1.0, 0.01) var line_share: float = 0.0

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
