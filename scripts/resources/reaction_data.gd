class_name ReactionData
extends Resource
## Una reazione tra due elementi: scatta quando una tecnica colpisce un nemico
## che porta il segno dell'altro elemento (l'ordine non conta). Un file .tres
## per reazione in data/reactions/. Ogni effetto è un numero: a 0 non c'è.

@export var display_name: String = ""
@export var element_a: TypeData
@export var element_b: TypeData

@export_group("Sul nemico che reagisce")
## Se è più di 0, gli effetti di questo gruppo prendono anche i nemici entro
## questo raggio da lui.
@export var radius: float = 0.0
## Danno, senza elemento.
@export var damage: float = 0.0
## Secondi di gioco in cui resta fermo.
@export var stun_seconds: float = 0.0
## Quanta velocità perde (0.4 = il 40%) e per quanti secondi di gioco.
@export var slow_fraction: float = 0.0
@export var slow_seconds: float = 0.0
## Armatura rotta: quanto danno in più prende (0.25 = +25%) e per quanti
## secondi di gioco (Ruggine).
@export var armor_break_bonus: float = 0.0
@export var armor_break_seconds: float = 0.0
## Danno al secondo che continua a prendere, e per quanti secondi di gioco.
@export var burn_damage_per_second: float = 0.0
@export var burn_seconds: float = 0.0

@export_group("Catena")
## Quante volte la scossa salta da un nemico al più vicino, entro che
## distanza, e quanto danno fa a ogni salto.
@export var chain_jumps: int = 0
@export var chain_range: float = 0.0
@export var chain_damage: float = 0.0

@export_group("Altro")
## Quota degli HP massimi restituita al domatore per ogni nemico che reagisce.
@export var heal_fraction: float = 0.0
## Area che resta a terra dove i nemici hanno reagito: durata, danno al
## secondo e raggio.
@export var storm_seconds: float = 0.0
@export var storm_damage_per_second: float = 0.0
@export var storm_radius: float = 0.0
