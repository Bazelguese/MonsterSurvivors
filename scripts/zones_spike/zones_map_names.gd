class_name ZonesMapNames
extends RefCounted
## Dove stanno i nomi sul libro della mappa: ognuno accanto alla sua cosa, senza coprirne un altro né uscire
## dal foglio, e se si può senza finire su miniature e segni. Stesse cose, stessi posti.


## Un nome da mettere: quanto è grande, e il rettangolo della cosa a cui sta accanto.
class Tag:
	var text: String = ""
	## Quanto sono grandi le lettere.
	var letters: int = 0
	var size: Vector2 = Vector2.ZERO
	var body: Rect2 = Rect2()
	var rect: Rect2 = Rect2()


const PASSES: int = 5
const PAIR_PASSES: int = 4
## Quanto pesa coprire un altro nome (o uscire), un segno, una miniatura; e un posto più lontano.
const OVER_NAME: float = 1000.0
const OVER_SIGN: float = 12.0
const OVER_BODY: float = 3.0
const NEXT_BEST: float = 60.0


## Mette a posto rect di ogni nome. solid sono i segni da non coprire.
static func place(tags: Array[Tag], solid: Array[Rect2], frame: Rect2, gap: float) -> void:
	for tag: Tag in tags:
		tag.rect = Rect2(Vector2.INF, Vector2.ZERO)
	for turn: int in PASSES:
		var moved: bool = false
		for tag: Tag in tags:
			var best: Rect2 = tag.rect
			var least: float = INF
			var spots: PackedVector2Array = _spots(tag, gap)
			for n: int in spots.size():
				var rect: Rect2 = Rect2(spots[n], tag.size)
				var cost: float = n * NEXT_BEST + _cost(tag, rect, tags, solid, frame)
				if cost < least:
					least = cost
					best = rect
			moved = moved or best != tag.rect
			tag.rect = best
		if not moved:
			break
	_untangle(tags, solid, frame, gap)


# Uno alla volta ci si può incastrare: chi copre ancora un nome o una miniatura si sposta insieme all'altro.
static func _untangle(tags: Array[Tag], solid: Array[Rect2], frame: Rect2, gap: float) -> void:
	for turn: int in PAIR_PASSES:
		var moved: bool = false
		for one: Tag in tags:
			for two: Tag in tags:
				if one == two or not (one.rect.intersects(two.rect) or one.rect.intersects(two.body)):
					continue
				var here: PackedVector2Array = _spots(one, gap)
				var there: PackedVector2Array = _spots(two, gap)
				var was_one: Rect2 = one.rect
				var was_two: Rect2 = two.rect
				var best_one: Rect2 = was_one
				var best_two: Rect2 = was_two
				var least: float = INF
				for n: int in here.size():
					one.rect = Rect2(here[n], one.size)
					for k: int in there.size():
						two.rect = Rect2(there[k], two.size)
						var cost: float = (n + k) * NEXT_BEST + _cost(one, one.rect, tags, solid, frame) + _cost(two, two.rect, tags, solid, frame)
						if cost < least:
							least = cost
							best_one = one.rect
							best_two = two.rect
				moved = moved or best_one != was_one or best_two != was_two
				one.rect = best_one
				two.rect = best_two
		if not moved:
			return


# I posti possibili, dal preferito: sotto, sopra, sotto di lato, di fianco, e un po' più in là.
static func _spots(tag: Tag, gap: float) -> PackedVector2Array:
	var body: Rect2 = tag.body
	var size: Vector2 = tag.size
	var left: float = body.get_center().x - size.x * 0.5
	var under: float = body.end.y + gap
	var over: float = body.position.y - gap - size.y
	var level: float = body.get_center().y - size.y * 0.5
	var aside: float = size.x * 0.35
	return PackedVector2Array([Vector2(left, under), Vector2(left, over), Vector2(left + aside, under), Vector2(left - aside, under),
		Vector2(left + aside, over), Vector2(left - aside, over), Vector2(body.end.x + gap, level), Vector2(body.position.x - gap - size.x, level),
		Vector2(left, under + size.y), Vector2(left, over - size.y), Vector2(left + aside, under + size.y), Vector2(left - aside, under + size.y),
		Vector2(left + aside, over - size.y), Vector2(left - aside, over - size.y),
		Vector2(left + size.x * 0.7, under), Vector2(left - size.x * 0.7, under), Vector2(left + size.x * 0.7, over), Vector2(left - size.x * 0.7, over),
		Vector2(body.end.x + gap, body.end.y - size.y), Vector2(body.position.x - gap - size.x, body.end.y - size.y),
		Vector2(body.end.x + gap, body.position.y), Vector2(body.position.x - gap - size.x, body.position.y)])


static func _cost(tag: Tag, rect: Rect2, tags: Array[Tag], solid: Array[Rect2], frame: Rect2) -> float:
	var cost: float = (rect.get_area() - rect.intersection(frame).get_area()) * OVER_NAME
	for other: Tag in tags:
		if other == tag:
			continue
		if other.rect.size != Vector2.ZERO:
			cost += rect.intersection(other.rect).get_area() * OVER_NAME
		cost += rect.intersection(other.body).get_area() * OVER_BODY
	for sign: Rect2 in solid:
		cost += rect.intersection(sign).get_area() * OVER_SIGN
	return cost
