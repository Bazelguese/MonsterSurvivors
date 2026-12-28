class_name MinimapConfig
extends Resource
## Numeri della minimappa a radar (decisa da Davide il 2026-12-21): il
## domatore al centro, l'orda a puntini, gli élite e i corpi del patto.
## I valori veri sono in data/config/minimap.tres. Lo stesso file lo riceve
## anche l'orda (campo radar), per sapere fin dove e ogni quanto dire dove
## sono i nemici.

## Raggio del radar, in unità di campo: quello che sta più lontano dal
## domatore non si vede (gli élite restano come freccia sul bordo).
@export var radius: float = 0.0
## Ogni quanti secondi veri l'orda manda le posizioni dei nemici vicini.
@export var interval: float = 0.0
## Quanti puntini al massimo: se i nemici nel raggio sono di più, se ne
## disegna uno ogni tanti (0 = tutti).
@export var max_points: int = 0

@export_group("Disegno")
## Diametro del cerchio, in pixel.
@export var diameter: float = 0.0
## Distanza del cerchio dall'angolo in alto a sinistra dello schermo, in pixel.
@export var margin: Vector2 = Vector2.ZERO
## Lato di un puntino dell'orda, in pixel.
@export var dot_size: float = 0.0
## Grandezza dei segni di élite e corpi del patto, in pixel.
@export var mark_size: float = 0.0
## Grandezza della scritta del conteggio sotto il cerchio.
@export var count_text_size: int = 0

## Quanto è alta la bandierina del segno messo sulla mappa.
@export var flag_size: float = 0.0

@export_group("Colori")
@export var back_color: Color = Color.BLACK
@export var rim_color: Color = Color.WHITE
@export var horde_color: Color = Color.WHITE
@export var elite_color: Color = Color.WHITE
@export var pact_color: Color = Color.WHITE
@export var flag_color: Color = Color.WHITE
@export var tamer_color: Color = Color.WHITE
## Gli ostacoli della mappa, sotto i puntini: il torrente (coi guadi come varchi) e le rocce.
@export var water_color: Color = Color.WHITE
@export var rock_color: Color = Color.WHITE
