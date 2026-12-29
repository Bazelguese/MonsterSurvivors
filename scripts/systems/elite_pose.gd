class_name ElitePose
extends RefCounted
## Come sta un élite in questo fotogramma, per chi ne disegna il corpo (EliteBones). La riempie HordeBones, e
## la riusa: chi la riceve la legge subito e non la tiene.

## Dove poggia: x e z sul terreno, y quanto è sollevato (balzi, contraccolpi). Senza la quota delle colline.
var place: Vector3 = Vector3.ZERO
## Il lato del suo disegno.
var side: float = 1.0
var looks_right: bool = false
## Cammina con le sue zampe (non lo sta spingendo un colpo).
var walks: bool = false
## Di quanto è chiaro (1 = com'è): lampo, mira, a terra.
var light: float = 1.0
var stone: bool = false
var stunned: bool = false
var downed: bool = false
## Quanto resta a terra (INF = è stato battuto).
var down_left: float = 0.0
var defeated: bool = false
## Battuto: dove finisce il corpo, cioè dove si fa il patto.
var center: Vector2 = Vector2.ZERO
## Quante tacche di Squilibrio ha.
var stagger: int = 0
## Ha appena dato un colpo col corpo.
var struck: bool = false
## Il balzo o la carica che ha davanti: fra quanto stacca e quanto ci mette (zero = nessuno).
var flight: Vector2 = Vector2.ZERO
