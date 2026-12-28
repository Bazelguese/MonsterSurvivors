class_name LoadingConfig
extends Resource
## La schermata di caricamento (LoadingScreen): chi corre, tempi, misure e consigli, in pixel dello
## schermo 1920x1080. I valori veri sono in data/config/loading.tres.

## I mostri che possono correre (gli scheletri, come file), se non se n'è ancora scelto uno.
@export var runners: PackedStringArray = PackedStringArray()
@export var tips: PackedStringArray = PackedStringArray()

@export_group("Tempi")
@export var cover_seconds: float = 0.3
@export var leave_seconds: float = 0.45
## Se la scena era già letta: dopo quanto compaiono lo stesso il mostro e le scritte.
@export var late_seconds: float = 1.2
## Quanto restano almeno, una volta comparse: se no è un lampo.
@export var least_seconds: float = 1.0
@export var words_in: float = 0.35
## Quanto in fretta il mostro raggiunge il punto a cui è arrivata la lettura (parti di strada al secondo).
@export var pace: float = 1.6
## Quanta strada è la lettura; il resto è il montaggio e i disegni da preparare.
@export var read_share: float = 0.7
@export var build_share: float = 0.78
## Il numero che Godot dà a lettura finita: conta anche i pezzi dei pezzi, e non arriva a uno.
@export var read_top: float = 0.55
## Disegni da preparare insieme a ogni fotogramma, e dopo quanti secondi si apre comunque.
@export var warm_each: int = 3
@export var longest_warm: float = 25.0

@export_group("Corsa")
@export var from_x: float = 170.0
@export var to_x: float = 1190.0
@export var feet: float = 0.0
@export var tall: float = 230.0
## Quanto si vedono i suoi colori (0 = solo la sagoma).
@export var runner_light: float = 0.4
## Quanto corrono via le sagome (pixel al secondo), vicino e lontano.
@export var scroll: float = 420.0

@export_group("Scritte")
@export var left: float = 90.0
@export var line_y: float = 0.0
@export var place_y: float = 0.0
@export var place_size: int = 84
@export var tip_y: float = 0.0
@export var tip_size: int = 30
@export var tip_wide: float = 1100.0
