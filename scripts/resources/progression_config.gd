class_name ProgressionConfig
extends Resource
## Regole di esperienza e level-up. I valori veri sono in data/config/progression.tres.

## Esperienza data da ogni nemico sconfitto.
@export var xp_per_enemy: float = 0.0
## Esperienza che serve per il primo livello, e quanta in più per ogni livello dopo.
@export var first_level_xp: float = 0.0
@export var xp_growth_per_level: float = 0.0
## Quante carte vengono proposte a ogni livello.
@export var cards_offered: int = 0
## Quante volte per run si possono rimescolare le carte proposte.
@export var rerolls_per_run: int = 0
## Quanto spesso esce ogni genere di carta (le tre quote fanno 1).
@export var technique_share: float = 0.0
@export var reaction_share: float = 0.0
@export var tamer_share: float = 0.0
## Quante carte può ricevere al massimo un mostro.
@export var max_cards_per_monster: int = 0
## Tutte le carte del gioco.
@export var cards: Array[CardData] = []
