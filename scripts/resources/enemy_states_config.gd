class_name EnemyStatesConfig
extends Resource
## Numeri degli stati dei nemici che non dipendono dal colpo che li porta.
## I valori veri sono in data/config/enemy_states.tres.
## (Bruciatura, sanguinamento e terrore: danno, durata e secondi li porta il
## colpo, dai dati della tecnica o dell'attacco base.)

@export_group("Corruzione")
## L'elemento il cui segno rende un nemico "corrotto".
@export var corruption_element: TypeData
## Finché porta il segno della Corruzione, il nemico prende più danno da tutta
## la squadra (0.25 = +25%) ...
@export var corrupted_damage_taken_bonus: float = 0.0
## ... e fa più danno al domatore (0.25 = +25%).
@export var corrupted_damage_dealt_bonus: float = 0.0

@export_group("Terrore")
## Velocità con cui scappa un nemico terrorizzato, rispetto alla sua (1 = la stessa).
@export var terror_speed_multiplier: float = 1.0
