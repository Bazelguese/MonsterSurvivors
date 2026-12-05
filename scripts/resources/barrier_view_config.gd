class_name BarrierViewConfig
extends Resource
## Come si vedono le barriere (sistema BarrierView, passo M23: Rampart,
## Hedgehog). Solo da vedere: i numeri del gioco sono nei file delle mosse.
## I valori veri sono in data/config/barrier_view.tres.

## Il foglio di un pezzo di barriera (lo scrive il forno): nasce, resta
## finché la barriera dura (la parte che si ripete), poi si ritira.
@export var piece_sheet: VfxSheet
## Le scale di colori degli elementi e quanto si accende la luce dei fogli.
@export var ramps: VfxRamps
@export var brightness: float = 1.0
## Un pezzo ogni spacing unità lungo il muro o attorno all'anello, grande
## piece_scale volte lo spessore della barriera (almeno min_radius).
@export var spacing: float = 0.7
@export var piece_scale: float = 1.0
@export var min_radius: float = 0.3
## Di quanti secondi di gioco sono sfasati i pezzi che spuntano uno dopo l'altro.
@export var stagger_seconds: float = 0.02
## Quanti pezzi al massimo insieme (pool creato all'avvio).
@export var capacity: int = 256
