class_name ZoneConfig
extends Resource
## Misure delle zone di combattimento. I valori veri sono in data/config/zones.tres.

## Raggio della zona Attorno, in unità, centrata sul domatore.
@export var around_radius: float = 0.0
## Spessore della zona Perimetro, come quota dello schermo su ogni lato (0.15 = 15%).
@export_range(0.0, 0.45, 0.01) var perimeter_fraction: float = 0.0
