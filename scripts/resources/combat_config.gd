class_name CombatConfig
extends Resource
## Regole del combattimento. I valori veri sono in data/config/combat.tres.

@export_group("Knockdown")
## Per quanti secondi di gioco un nemico resta a terra.
@export var knockdown_seconds: float = 0.0
## Moltiplicatore del danno che prende un nemico mentre è a terra.
@export var downed_damage_taken: float = 1.0
## Se una tecnica sulla debolezza conta come knockdown (e ricarica il Focus)
## anche quando il colpo uccide il nemico invece di mandarlo a terra.
@export var knockdown_counts_on_kill: bool = false
