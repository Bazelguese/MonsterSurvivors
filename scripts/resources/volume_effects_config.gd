class_name VolumeEffectsConfig
extends Resource
## Effetti a volume vero (prototipo): quanti possono esistere insieme e come
## si muovono le cose che volano. I valori veri sono in
## data/config/volume_effects.tres. Tempi in secondi di gioco.

## Gli effetti che il sistema sa riprodurre: i loro fogli si preparano all'avvio.
@export var volumes: Array[VfxVolume] = []
## Le scale di colori degli elementi (le stesse degli altri effetti).
@export var ramps: VfxRamps
## Quanto è forte la luce che i fogli sommano attorno a sé (1 = normale).
@export_range(0.0, 3.0, 0.05) var brightness: float = 1.0

@export_group("Memoria")
## Quante cose che volano possono esistere insieme, in tutto.
@export var particle_pool: int = 0
## Quanti effetti a volume possono essere in corso insieme: oltre, i nuovi si perdono.
@export var effect_pool: int = 0
## Quante parti a terra o in piedi dello stesso foglio possono esistere insieme.
@export var layer_pool: int = 0

@export_group("Volo")
## Di quanto accelera verso il basso ciò che cade, in unità al secondo ogni secondo.
@export var gravity: float = 0.0
## Scintille e sassi: quanta spinta in su conservano rimbalzando (0-1).
@export_range(0.0, 1.0, 0.01) var spark_bounce: float = 0.0
@export_range(0.0, 1.0, 0.01) var grit_bounce: float = 0.0
## Quanta spinta di lato conservano rimbalzando (0-1).
@export_range(0.0, 1.0, 0.01) var bounce_grip: float = 0.0
## Sotto questa velocità (unità al secondo) smettono di rimbalzare e restano a terra.
@export var rest_speed: float = 0.0
## Quanto sono lunghe le scie delle scintille: pixel per ogni unità al secondo, e il massimo in pixel.
@export var streak_per_speed: float = 0.0
@export var streak_max: float = 0.0
## Fino a che altezza (unità) una cosa che vola fa ancora ombra a terra.
@export var shadow_height: float = 1.0
## Altezza minima (unità) a cui si disegnano le cose che volano: un filo sopra il terreno.
@export var floor_height: float = 0.0
## Un colpo molto più largo che lungo (un cono aperto dalla statistica Area) non
## ingrandisce ciò che vola o sta in piedi oltre queste volte la sua lunghezza.
@export var tallest_per_length: float = 1.5
## Quanto si ingrandiscono al massimo i disegni in piedi di un'area che resta
## (le lingue di fuoco): se è più larga si spargono, non diventano giganti.
@export var lasting_body_max: float = 1.4

@export_group("Raffica")
## Durante la carica di un colpo della raffica il gioco è fermo e gli effetti
## già partiti restano congelati a metà: quelli entro tante unità dal mostro
## che sta per lanciare si nascondono, così il protagonista si vede (deciso da
## Davide il 2026-12-04). Finita la carica ricompaiono e finiscono. 0 = mai.
@export_range(0.0, 20.0, 0.1) var windup_clear_radius: float = 0.0
