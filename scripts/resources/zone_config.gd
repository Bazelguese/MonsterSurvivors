class_name ZoneConfig
extends Resource
## Misure delle zone di combattimento. Il gioco usa quelle rotonde, in
## data/config/zones_round.tres; data/config/zones.tres ha la forma dello
## schermo, per le scene di prova con la camera ferma a nord.

## Raggio della zona Attorno, in unità, centrata sul domatore.
@export var around_radius: float = 0.0
## Spessore della zona Perimetro, come quota dello schermo su ogni lato (0.15 = 15%).
@export_range(0.0, 0.45, 0.01) var perimeter_fraction: float = 0.0

@export_group("Zone rotonde")
## Raggio del giro dei mostri di Perimetro attorno al domatore. Sopra lo zero
## le zone sono cerchi, uguali da qualunque parte si guardi, e la quota dello
## schermo qui sopra non conta (docs/PIANO_RILIEVO.md, passo C2).
@export var perimeter_radius: float = 0.0
## Raggio del Campo, cioè il bordo interno del Perimetro.
@export var field_radius: float = 0.0
