class_name BrambleViewConfig
extends Resource
## Come si vedono i rovi che crescono della lumaca e i fiori di Fiori di spine
## (sistema BrambleView). Solo da vedere: i numeri del gioco sono nei dati
## della lumaca e delle sue mosse. I valori veri sono in data/config/bramble_view.tres.

## Il foglio di un ciuffo di rovi e quello di un fiore (li scrive il forno).
@export var bramble_sheet: VfxSheet
@export var flower_sheet: VfxSheet
## Le scale di colori degli elementi e quanto si accende la luce dei fogli.
@export var ramps: VfxRamps
@export var brightness: float = 1.0
## Lungo una striscia (pezzo di scia, rovi del Frond Fan): un ciuffo ogni
## line_spacing unità, grande line_tuft_scale volte la larghezza.
@export var line_spacing: float = 1.0
@export var line_tuft_scale: float = 1.0
## Dentro un cerchio (Campo di rovi): ciuffi grandi field_tuft_radius, sparsi
## su tutto il cerchio, al massimo field_tuft_max.
@export var field_tuft_radius: float = 1.0
@export var field_tuft_max: int = 12
## Un ciuffo appena nato è small_scale volte quello al massimo (oltre a
## crescere con la misura del rovo); passa da un gradino all'altro in
## grow_seconds secondi di gioco.
@export var small_scale: float = 1.0
@export var grow_seconds: float = 0.2
## Quanto è grande un fiore (unità).
@export var flower_radius: float = 0.6
## Quanti ciuffi e fiori al massimo insieme (pool creato all'avvio).
@export var capacity: int = 512
