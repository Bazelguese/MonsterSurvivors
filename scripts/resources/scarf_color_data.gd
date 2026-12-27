class_name ScarfColorData
extends Resource
## Un colore della sciarpa: quella che il domatore porta, e come si vede la stoffa nelle domande.

@export var title: String = ""
## Il foglio del corpo del domatore con la sciarpa di questo colore (tools/tamer_wardrobe.py).
@export var cloth: Texture2D
## La stoffa appesa: quattro toni, dal più scuro.
@export var shades: PackedColorArray = PackedColorArray()
