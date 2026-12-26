class_name ZonesObstacleData
extends Resource
## Un tipo di ostacolo della corruzione (docs/PIANO_OSTACOLI.md): sta dentro una
## roccaforte, protegge l'orda, e lo rompe un mostro di uno dei suoi due elementi. I file
## sono in data/zones_spike/obstacle_*.tres; il posto lo dice il luogo (obstacle_spots).

enum Kind { BRAMBLES, CLIFF, MARSH, EYE }

@export var kind: Kind = Kind.BRAMBLES
@export var display_name: String = ""
## Con l'articolo, per le frasi: "i Rovi", "la Rupe".
@export var named: String = ""
## Quando cade, per elemento: "I Rovi bruciano!".
@export var fallen: PackedStringArray = PackedStringArray()
## Chi lo rompe, e nello stesso ordine cosa diventa l'arena.
@export var elements: Array[TypeData] = []
@export var grounds: Array[ZonesGroundData] = []
@export var color: Color = Color.WHITE
## Quanto è largo per chi lo colpisce, e la parte di vita che i nemici perdono.
@export var width: float = 3.0
@export_range(0.0, 1.0) var life_lost: float = 0.25


## Se questo mostro lo rompe.
func opens_to(monster: MonsterData) -> bool:
	return element_of(monster) >= 0


## Con quale dei due elementi (-1 = nessuno).
func element_of(monster: MonsterData) -> int:
	if monster == null:
		return -1
	for k: int in elements.size():
		if monster.elements().has(elements[k]):
			return k
	return -1


## "Fuoco o Natura".
func keys() -> String:
	return " o ".join(PackedStringArray(elements.map(func(element: TypeData) -> String: return element.display_name)))


## Cosa apre ogni elemento, contando gli ostacoli dell'elenco: "Rompe la Rupe: 2 sulla mappa".
static func notes(standing: Array[ZonesObstacleData]) -> Dictionary[TypeData, String]:
	var found: Dictionary[TypeData, String] = {}
	for obstacle: ZonesObstacleData in standing:
		for element: TypeData in obstacle.elements:
			found[element] = "Rompe %s: %d sulla mappa" % [obstacle.named, standing.count(obstacle)]
	return found


## La frase di un mostro ("" = non rompe niente di quello che c'è).
static func note_for(said: Dictionary[TypeData, String], monster: MonsterData) -> String:
	if monster != null:
		for element: TypeData in monster.elements():
			if said.has(element):
				return said[element]
	return ""


## Il simbolo (tre spine, una rupe inclinata, una pozza che bolle, un occhio). size: quanto è alto, in pixel.
func draw_symbol(canvas: CanvasItem, spot: Vector2, size: float, alpha: float = 1.0) -> void:
	var parts: Array[PackedVector2Array] = []
	if kind == Kind.BRAMBLES:
		for turn: float in [-0.75, 0.0, 0.75]:
			var part: PackedVector2Array = PackedVector2Array()
			for corner: Vector2 in [Vector2(-0.13, 0.45), Vector2(-0.1, 0.1), Vector2(-0.26, 0.02), Vector2(-0.07, -0.06), Vector2(0.0, -0.55), Vector2(0.07, -0.2), Vector2(0.26, -0.26), Vector2(0.1, 0.0), Vector2(0.13, 0.45)]:
				part.append((corner - Vector2(0.0, 0.45)).rotated(turn) + Vector2(0.0, 0.45))
			parts.append(part)
	elif kind == Kind.MARSH:
		parts = [_round(Vector2(0.0, 0.34), Vector2(0.54, 0.16)), _round(Vector2(-0.24, -0.06), Vector2(0.2, 0.2)), _round(Vector2(0.2, -0.3), Vector2(0.15, 0.15)), _round(Vector2(0.3, 0.05), Vector2(0.09, 0.09))]
	elif kind == Kind.EYE:
		# Due palpebre e la pupilla.
		for side: float in [-1.0, 1.0]:
			var lid: PackedVector2Array = PackedVector2Array()
			for n: int in 9:
				lid.append(Vector2(lerpf(-0.56, 0.56, n / 8.0), side * 0.42 * sin(PI * n / 8.0)))
			for n: int in range(7, 0, -1):
				lid.append(Vector2(lerpf(-0.56, 0.56, n / 8.0), side * (0.42 * sin(PI * n / 8.0) - 0.13 * sin(PI * n / 8.0) - 0.03)))
			parts.append(lid)
		parts.append(_round(Vector2.ZERO, Vector2(0.11, 0.2)))
	else:
		parts = [PackedVector2Array([Vector2(-0.5, 0.48), Vector2(-0.34, 0.0), Vector2(-0.12, -0.5), Vector2(0.42, -0.42), Vector2(0.2, -0.12), Vector2(0.24, 0.48)]),
				PackedVector2Array([Vector2(0.3, 0.48), Vector2(0.34, 0.24), Vector2(0.52, 0.28), Vector2(0.54, 0.48)])]
	ZonesErrandData.draw_parts(canvas, parts, color, spot, size, alpha)


static func _round(at: Vector2, half: Vector2) -> PackedVector2Array:
	var part: PackedVector2Array = PackedVector2Array()
	for n: int in 12:
		part.append(at + Vector2.from_angle(TAU * n / 12.0) * half)
	return part
