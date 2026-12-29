class_name WardrobeStageConfig
extends Resource
## La sartoria del guardaroba (WardrobeStage): dove sta il domatore nella via, le inquadrature, la luce.

## Il posto nella via delle botteghe (HubConfig), sul pavimento.
@export var place: Vector2 = Vector2(-15.0, 0.2)
## Da dove si arriva la prima volta e in quanto, e un'inquadratura per lama: tutto, testa, spalle, busto, braccia, gambe.
@export var arrival: WardrobeShot
@export var arrival_seconds: float = 3.2
@export var shots: Array[WardrobeShot] = []
## Quanto si aspetta prima che entrino le scritte, la prima volta e le altre.
@export var words_after: Vector2 = Vector2(1.6, 0.35)
## Lo spazio libero dalle scritte, dove sta il pezzo che si guarda, e in quanto ci si aggiusta quando si cambia.
@export var room: Rect2 = Rect2(70.0, 112.0, 1090.0, 818.0)
@export var refit_seconds: float = 0.6
@export_group("Il giro su sé stesso")
@export var spin_after: float = 6.0
@export var spin_speed: float = 70.0
@export_group("La luce")
## Le lampade vere della via, al posto di quelle della visita.
@export var lights: Array[HubLight] = []
@export var lantern: HubLight
@export var tones: HubTones
@export var light_from: Vector3 = Vector3(0.6, 0.55, 0.35)
## Quanto il filo di luce sul bordo prende il colore del set (0-1).
@export_range(0.0, 1.0, 0.01) var rim_of_set: float = 0.5
## Quando si cambia la lampadina manca un colpo: a quanto scende, in quanto torna, ogni quanto al massimo.
@export_range(0.0, 1.0, 0.01) var blink_low: float = 0.3
@export var blink_seconds: float = 0.4
@export var blink_rest: float = 0.8
## Quanto è scuro il lato delle scritte.
@export_range(0.0, 1.0, 0.01) var shade: float = 0.65
@export var fade_seconds: float = 0.5
