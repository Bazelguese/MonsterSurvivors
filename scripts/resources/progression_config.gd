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
## Quanto spesso esce ogni genere di carta (le tre quote fanno 1): carte di un
## mostro, reazioni, domatore.
@export var monster_share: float = 0.0
@export var reaction_share: float = 0.0
@export var tamer_share: float = 0.0
## Dentro la quota delle carte di un mostro, quanto spesso esce ogni genere
## (le cinque quote fanno 1; MOSSE.md, sezione 5): mossa nuova, potenziamento
## di una mossa, statistica, +1 livello, esperienza. Un genere che non ha
## carte possibili (per esempio il potenziamento quando tutte le mosse della
## squadra hanno già tutti i loro potenziamenti) non esce, e gli altri escono
## di più in proporzione.
@export var monster_new_move_share: float = 0.0
@export var monster_upgrade_share: float = 0.0
@export var monster_stat_share: float = 0.0
## Se la carta statistica può far crescere anche Vita, Difesa e Difesa magica.
## Spento finché la vita dei mostri non è nel gioco (piano della vita dei
## mostri, passo V5): prima quelle carte non farebbero niente.
@export var life_stats_in_cards: bool = false
@export var monster_level_share: float = 0.0
@export var monster_xp_share: float = 0.0
## Carte +1 livello ed esperienza: il mostro più indietro esce più spesso.
## Ogni livello di distacco dal più alto della squadra aggiunge questo al suo
## peso (che parte da 1): con 0.25, 4 livelli indietro = il doppio.
@export var behind_weight_per_level: float = 0.0
## Tutte le carte del gioco.
@export var cards: Array[CardData] = []

## Le stesse quote dentro le carte di un mostro quando i colpi legati sono
## accesi e c'è anche la carta gemma (le sei fanno 1): al posto di quelle sopra.
@export_group("Con le gemme")
@export var gem_new_move_share: float = 0.0
@export var gem_upgrade_share: float = 0.0
@export var gem_stat_share: float = 0.0
@export var gem_level_share: float = 0.0
@export var gem_xp_share: float = 0.0
@export var monster_gem_share: float = 0.0
