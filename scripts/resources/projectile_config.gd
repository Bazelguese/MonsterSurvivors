class_name ProjectileConfig
extends Resource
## Il proiettile dell'attacco base, uguale per tutti i mostri nella fase 0.
## I valori veri sono in data/config/projectile.tres.

## Quanti proiettili esistono in tutto: si creano all'avvio e si riusano.
@export var pool_size: int = 0
## Velocità in unità al secondo.
@export var speed: float = 0.0
## Gittata in unità: distanza massima del bersaglio e strada massima del colpo.
@export var attack_range: float = 0.0
## Raggio in unità: vale sia per il disegno sia per le collisioni.
@export var radius: float = 0.0
## Altezza da terra a cui vola, in unità.
@export var flight_height: float = 0.0

@export_group("Aspetto")
## Il foglio di fotogrammi del proiettile (pixel art fatta dal forno).
@export var sheet: VfxSheet
## Le scale di colori degli elementi.
@export var ramps: VfxRamps
## Quanto è grande lo sprite (1 = come è disegnato). Non cambia le collisioni.
@export var sprite_scale: float = 1.0
## Quanto è forte la luce attorno al proiettile.
@export var brightness: float = 1.0
