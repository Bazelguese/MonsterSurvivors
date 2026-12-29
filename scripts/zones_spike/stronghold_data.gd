class_name StrongholdData
extends Resource
## Un luogo della mappa: gli otto della brughiera (docs/PIANO_LUOGHI.md), o quelli del Bosco di notte (data/wood/): dove sta, che forma ha
## e da dove arriva l'orda. I file sono in data/zones_spike/. Esercito, elemento, guardiano
## e premio li mette il sorteggio (ZonesDraw), solo nei luoghi che sono roccaforti.

## Che cosa c'è in mezzo, solo da vedere.
enum Landmark { STONES, OAK, SPRINGS, TOWER, RIDGE, MILL, BOG, NEST, FATHER }

@export var display_name: String = ""
## "il", "la" o "l'": per dire il luogo dentro a una frase.
@export var article: String = "il"
@export var landmark: Landmark = Landmark.STONES
## Il centro (x, z) e il raggio, in unità. Con half_width è un ovale: radius è metà della
## sua lunghezza, half_width metà della larghezza, turn da che parte è lungo (gradi).
@export var center: Vector2 = Vector2.ZERO
@export var radius: float = 29.0
@export var half_width: float = 0.0
@export var turn: float = 0.0
## I punti da cui arriva l'orda, rispetto al centro (vuoto = da ogni lato), e se la si
## può vedere uscire da lì (le pozze di fango) o deve arrivare da fuori dallo schermo.
@export var gates: PackedVector2Array = PackedVector2Array()
@export var gates_in_sight: bool = false
## Quanto si sparpaglia chi arriva da un punto (poco = in fila).
@export var gate_spread: float = 3.5
## La cosa che succede solo qui.
@export var trick: ZonesTrickData
## Quanti sono in tutto, e quanti al massimo stanno attorno al domatore.
@export var army: int = 0
@export var field: int = 0
@export var element: TypeData
## L'élite che esce quando l'esercito è quasi finito (fra le specie dell'orda).
@export var guardian: EnemyData
## Il premio, e dove si accende rispetto al centro.
@export var prize: ZonesPrizeData
@export var prize_spot: Vector2 = Vector2.ZERO
## L'ostacolo della corruzione (dal sorteggio), e dove può stare ogni tipo (nell'ordine di
## ZonesObstacleData.Kind), rispetto al centro: lontano dalla cosa speciale del luogo.
@export var obstacle: ZonesObstacleData
@export var obstacle_spots: PackedVector2Array = PackedVector2Array()


## "alla Torbiera", "al Mulino spezzato".
func named_at() -> String:
	return after("a")


## Il luogo dopo una preposizione: "" "la Torbiera", "a" "alla Torbiera", "di", "da", "su".
func after(word: String) -> String:
	if word.is_empty():
		return ("%s%s" if is_joined() else "%s %s") % [article, display_name]
	var stem: String = "de" if word == "di" else word
	if is_joined():
		return "%sll'%s" % [stem, display_name]
	return "%s%s %s" % [stem, "lla" if article == "la" else "l", display_name]


## L'articolo si attacca al nome: "l'Albero padre", "all'Albero padre" (per ora solo nomi maschili).
func is_joined() -> bool:
	return article == "l'"


## Come finisce una parola che parla di lui ("liberato", "liberata").
func ending() -> String:
	return "a" if article == "la" else "o"


## Quanto manca al bordo da questo punto (sotto zero = dentro).
func depth(at: Vector2) -> float:
	var from: Vector2 = at - center
	if half_width <= 0.0:
		return from.length() - radius
	var share: float = (from.rotated(-deg_to_rad(turn)) / Vector2(radius, half_width)).length()
	return from.length() * (1.0 - 1.0 / share) if share > 0.001 else -half_width


## Dove sta il suo ostacolo.
func obstacle_at() -> Vector2:
	return center + obstacle_spots[obstacle.kind % obstacle_spots.size()]


## Il punto del bordo da quella parte (radianti), rispetto al centro.
func rim(angle: float) -> Vector2:
	var way: Vector2 = Vector2.from_angle(angle)
	return way * (radius if half_width <= 0.0 else 1.0 / (way.rotated(-deg_to_rad(turn)) / Vector2(radius, half_width)).length())


## Un posto dentro, rispetto al centro: angle e share (0-1) presi a caso danno punti
## distribuiti in modo uguale.
func spread(angle: float, share: float) -> Vector2:
	var at: Vector2 = Vector2.from_angle(angle) * sqrt(share)
	return at * radius if half_width <= 0.0 else (at * Vector2(radius, half_width)).rotated(deg_to_rad(turn))


## Quanto è alto sulla mappa, dal centro in su.
func half_height() -> float:
	return radius if half_width <= 0.0 else Vector2(radius * sin(deg_to_rad(turn)), half_width * cos(deg_to_rad(turn))).length()


## Quanto è largo sulla mappa, dal centro verso est.
func half_length() -> float:
	return radius if half_width <= 0.0 else Vector2(radius * cos(deg_to_rad(turn)), half_width * sin(deg_to_rad(turn))).length()
