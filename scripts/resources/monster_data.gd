class_name MonsterData
extends Resource
## Dati di un mostro della squadra. Un file .tres per mostro in data/monsters/.

enum Zone { AROUND, FIELD, PERIMETER }
## Come si muove nella sua zona.
## GUARD: resta vicino al domatore, verso il nemico più vicino (Golem).
## ZIGZAG: attraversa il Campo da un lato all'altro (Salamandra).
## PATROL_EDGE: corre lungo il Perimetro verso il lato con più nemici (Kitsune).
enum Behavior { GUARD, ZIGZAG, PATROL_EDGE }

@export var display_name: String = ""
## Il primo tipo è quello dell'attacco base e dà il colore del corpo.
@export var primary_type: TypeData
## Il secondo tipo dà il colore dell'anello.
@export var secondary_type: TypeData
@export var zone: Zone = Zone.AROUND
@export var behavior: Behavior = Behavior.GUARD
## Velocità in unità al secondo, rispetto al domatore (le zone lo seguono).
@export var move_speed: float = 0.0
## Raggio della sfera, in unità.
@export var radius: float = 0.0

## Le due tecniche manuali del mostro, una per tipo.
@export var techniques: Array[TechniqueData] = []

@export_group("Attacco base")
@export var base_damage: float = 0.0
## Secondi tra un attacco base e il successivo.
@export var base_attack_interval: float = 0.0

@export_group("Tratto firma")
## Salamandra: quanto Focus in più danno i knockdown delle sue tecniche
## (2 = il doppio; 1 = nessun tratto).
@export var knockdown_focus_multiplier: float = 1.0

@export_group("Comportamento")
## GUARD: distanza dal domatore a cui si piazza.
@export var guard_distance: float = 0.0
## PATROL_EDGE: ogni quanti secondi ricontrolla qual è il lato con più nemici.
@export var side_check_interval: float = 0.0
