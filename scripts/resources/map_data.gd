class_name MapData
extends Resource
## La mappa come dati: il pacco che tiene insieme i suoi tre pezzi. Chi usa un dato lo
## chiede al suo pezzo (map.shape.height_at(p)). I valori veri sono in data/maps/,
## scritti dal forno delle mappe (tools/map_bake.py): non si ritoccano a mano.

@export var label: String = ""
## Dove si sta e dove non si passa.
@export var shape: MapShape
## Come si disegna.
@export var look: MapLook
## I numeri che usano solo i controlli.
@export var limits: MapLimits
