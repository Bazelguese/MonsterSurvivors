class_name FruitNumbers
extends Resource
## I numeri di un frutto: ogni FruitData ne ha due, da normale e da maturo. Quelli che un
## frutto non usa restano al valore di partenza, che non cambia niente. Li scrive tools/fruits.py.

@export_group("Nell'orda")
## Quanti colpi al posto di uno.
@export var copies: int = 1
## Larghezza, velocità, danno del colpo, e tempo fra un attacco e l'altro (1 = come sempre).
@export var size: float = 1.0
@export var pace: float = 1.0
@export var damage: float = 1.0
@export var interval: float = 1.0
## Giri dell'orbita, o andate e ritorni.
@export var rounds: int = 0
## In quanti acini si divide.
@export var pips: int = 0
## Quanto è forte lo stato che lascia (1 = quello del suo elemento).
@export var state_power: float = 0.0
## Danno di una puntura del chiodo, in parti del danno del colpo.
@export var nail_share: float = 0.0
## Raggio: danno nello stesso tempo, in parti dell'attacco di sempre, e quanto è più lungo.
@export var beam_share: float = 0.0
@export var beam_reach: float = 1.0
@export_group("Nel duello")
@export var duel_amount: float = 0.0
@export var duel_turns: int = 0
@export var duel_count: int = 0
