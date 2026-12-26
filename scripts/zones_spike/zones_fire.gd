class_name ZonesFire
extends RefCounted
## Le lingue di fuoco dell'incendio (ZonesQuarter): righe larghe quanto il quarto che vanno col
## vento, una dietro l'altra, con dei varchi. Gli stessi conti li fa shaders/moor.gdshaderinc
## (fire_row): se si cambia una formula qui, va cambiata anche lì.

const LINES: int = 3
## Oltre il quarto, prima di ricominciare da capo.
const BEYOND: float = 20.0
## Vicino al bordo del quarto non brucia.
const EDGE: float = 3.0
## Più è alto, più varchi ci sono.
const FUEL: float = -0.55

var quarter: ZonesQuarterData
var way: Vector2 = Vector2.RIGHT
## Da dove si conta la strada, lungo il vento; quanto è lunga; fin dove è arrivata ogni riga.
var from: float = 0.0
var length: float = 1.0
var lines: Vector3 = Vector3.ZERO
var depth: float = 4.0
var _gone: float = 0.0


func _init(place: ZonesQuarterData, deep: float) -> void:
	quarter = place
	depth = deep
	way = place.wind
	var corner: Vector2 = Vector2(place.area.position.x if way.x > 0.0 else place.area.end.x, place.area.position.y if way.y > 0.0 else place.area.end.y)
	from = corner.dot(way)
	length = absf(place.area.size.dot(way)) + BEYOND
	_gone = fposmod(place.chance * 7.0, length)
	go(0.0)


func go(step: float) -> void:
	_gone = fposmod(_gone + step, length)
	for k: int in LINES:
		lines[k] = fposmod(_gone + length * k / LINES, length)


## La strada fatta da un punto lungo il vento, e dove sta di traverso.
func along(at: Vector2) -> float:
	return at.dot(way) - from


func across(at: Vector2) -> float:
	return at.dot(Vector2(absf(way.y), absf(way.x)))


## Dov'è la riga k, di traverso in s: ondeggia.
func front(s: float, k: int) -> float:
	return lines[k] + 5.0 * sin(s * 0.045 + quarter.chance + k * 2.0) + 1.5 * sin(s * 0.21 + quarter.chance * 3.0)


## Se lì la riga k brucia, o c'è un varco.
func has_fuel(s: float, k: int) -> bool:
	return sin(s * 0.09 + quarter.chance + k * 2.1) + sin(s * 0.037 + quarter.chance * 1.7 + k * 4.0) > FUEL


## Un punto del terreno dalla sua strada lungo il vento e di traverso.
func point(u: float, s: float) -> Vector2:
	return way * (u + from) + Vector2(absf(way.y), absf(way.x)) * s


func burns(at: Vector2) -> bool:
	if quarter.depth(at) < EDGE:
		return false
	var u: float = along(at)
	var s: float = across(at)
	for k: int in LINES:
		var d: float = u - front(s, k)
		if d < 0.0 and d > -depth and has_fuel(s, k):
			return true
	return false


## Fra quanta strada arriva il fuoco, se un punto è sulla sua via (INF = no).
func distance_to(at: Vector2) -> float:
	var best: float = INF
	if quarter.depth(at) < EDGE:
		return best
	var u: float = along(at)
	var s: float = across(at)
	for k: int in LINES:
		var d: float = u - front(s, k)
		if d > -depth and has_fuel(s, k):
			best = minf(best, maxf(d, 0.0))
	return best
