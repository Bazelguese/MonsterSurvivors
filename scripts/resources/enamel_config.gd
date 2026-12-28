class_name EnamelConfig
extends Resource
## I colori e le misure dello smalto, la veste dell'interfaccia mentre si gioca (approvata da Davide il
## 2026-12-27, docs/superpowers/specs/2026-12-27-interfaccia-smalto-design.md). I valori veri sono in
## data/config/enamel.tres; li usano Enamel ed EnamelSheet.

## Quanto è grande un pixel dei pezzi, in pixel dello schermo.
@export var grid: float = 3.0
@export var font: Font
## Sotto questa grandezza una scritta non si legge al volo.
@export var smallest: int = 24

@export_group("Tavolozze")
## Una per elemento: un elemento nuovo deve avere la sua.
@export var elements: Array[EnamelTones] = []
## Le cornici: ferro (sempre), oro (qualcosa è pronto), e il fondo dei pezzi vuoti.
@export var iron: EnamelTones
@export var gold: EnamelTones
@export var empty: EnamelTones
@export var off: EnamelTones
@export var life: EnamelTones
@export var focus: EnamelTones
@export var charge: EnamelTones
## Le gemme delle mosse.
@export var move: EnamelTones
## Quanto si scurisce chi non conta adesso.
@export var dim: float = 0.42

@export_group("Colori piatti")
@export var ink: Color = Color.BLACK
@export var paper: Color = Color.WHITE
## L'ombra netta dei pezzi e delle scritte.
@export var shadow: Color = Color.BLACK
## Ciò che conta, e il pericolo.
@export var bright: Color = Color.YELLOW
@export var danger: Color = Color.RED
## Le scritte sopra lo smalto acceso.
@export var dark_ink: Color = Color.BLACK
