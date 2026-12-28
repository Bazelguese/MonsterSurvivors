class_name FruitConfig
extends Resource
## I numeri comuni dei frutti dell'attacco base (data/config/fruits.tres, scritto da
## tools/fruits.py): l'elenco dei frutti, i colpi in volo, acini, chiodi e raggi.

@export var fruits: Array[FruitData] = []
## Quanti colpi possono essere in volo insieme.
@export var pool_size: int = 256
## Un colpo chiede all'orda chi tocca ogni tanta strada, mai più fitto di così.
@export var smallest_step: float = 0.35
## Quanto fanno agli élite i colpi in più (il colpo originale fa sempre tutto).
@export var copy_elite_share: float = 0.35
## Onde in più: ognuna parte dopo, ed è più larga.
@export var wave_gap_seconds: float = 0.18
@export var wave_growth: float = 1.35
@export_group("Acini")
## Apertura del ventaglio, in gradi, e quanta strada fanno rispetto al colpo intero.
@export var pip_fan: float = 100.0
@export var pip_reach: float = 0.6
## Le onde piccole: quanto lontano dal punto toccato nascono.
@export var pip_spread: float = 0.9
@export_group("Chiodi")
@export var nail_sheet: VfxSheet
@export var nail_radius: float = 0.45
@export var nail_seconds: float = 4.0
@export var nail_tick: float = 0.5
@export var nails_max: int = 60
@export_group("Raggi")
@export var beam_tick: float = 0.25
## Ogni quanto un raggio si divide, e ogni quanto lascia un chiodo in punta.
@export var beam_split_seconds: float = 0.5
@export var beam_nail_seconds: float = 1.0
@export_group("Disegno")
## Tutti i fogli dei colpi in volo.
@export var sheets: Array[VfxSheet] = []
@export var ramps: VfxRamps
@export var brightness: float = 1.0
## Altezza da terra dei colpi in piedi.
@export var flight_height: float = 0.6
