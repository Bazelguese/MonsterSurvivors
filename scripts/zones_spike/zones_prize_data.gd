class_name ZonesPrizeData
extends Resource
## Un premio delle roccaforti (prova sulla brughiera, docs/PIANO_ZONE.md). I file sono
## in data/zones_spike/prize_*.tres.

enum Kind { CURE, EVOLUTION, MOVES, LEVELS, FOCUS, PLACE }

@export var kind: Kind = Kind.CURE
@export var display_name: String = ""
@export var color: Color = Color.WHITE
@export_multiline var sentence: String = ""


## Il simbolo: croce, frecce in su, libro aperto, tre gradini, stella, testa e spalle. size: quanto è alto, in pixel.
func draw_symbol(canvas: CanvasItem, at: Vector2, size: float, alpha: float = 1.0) -> void:
	for ink: Array in [[Color(0.0, 0.0, 0.0, 0.85 * alpha), size * 0.09], [Color(color.lightened(0.25), alpha), 0.0]]:
		for part: PackedVector2Array in _parts():
			var shape: PackedVector2Array = PackedVector2Array()
			for corner: Vector2 in part:
				shape.append(at + corner * size)
			if ink[1] > 0.0:
				for wide: PackedVector2Array in Geometry2D.offset_polygon(shape, ink[1]):
					canvas.draw_colored_polygon(wide, ink[0])
			else:
				canvas.draw_colored_polygon(shape, ink[0])


# I pezzi del simbolo, in un quadrato di lato 1 attorno allo zero.
func _parts() -> Array[PackedVector2Array]:
	match kind:
		Kind.CURE:
			return [PackedVector2Array([Vector2(-0.16, -0.5), Vector2(0.16, -0.5), Vector2(0.16, -0.16), Vector2(0.5, -0.16), Vector2(0.5, 0.16), Vector2(0.16, 0.16),
					Vector2(0.16, 0.5), Vector2(-0.16, 0.5), Vector2(-0.16, 0.16), Vector2(-0.5, 0.16), Vector2(-0.5, -0.16), Vector2(-0.16, -0.16)])]
		Kind.EVOLUTION:
			var parts: Array[PackedVector2Array] = []
			for low: float in [0.0, 0.46]:
				parts.append(PackedVector2Array([Vector2(0.0, -0.5 + low), Vector2(0.46, -0.06 + low), Vector2(0.46, 0.16 + low), Vector2(0.0, -0.24 + low), Vector2(-0.46, 0.16 + low), Vector2(-0.46, -0.06 + low)]))
			return parts
		Kind.LEVELS:
			var steps: Array[PackedVector2Array] = []
			for n: int in 3:
				var x: float = -0.5 + n * 0.36
				var top: float = 0.5 - 0.36 * (n + 1)
				steps.append(PackedVector2Array([Vector2(x, top), Vector2(x + 0.28, top), Vector2(x + 0.28, 0.5), Vector2(x, 0.5)]))
			return steps
		Kind.FOCUS:
			var star: PackedVector2Array = PackedVector2Array()
			for n: int in 8:
				star.append(Vector2.from_angle(n * TAU / 8.0 - PI * 0.5) * (0.56 if n % 2 == 0 else 0.19))
			return [star]
		Kind.PLACE:
			var head: PackedVector2Array = PackedVector2Array()
			for n: int in 10:
				head.append(Vector2(0.0, -0.24) + Vector2.from_angle(n * TAU / 10.0) * 0.24)
			return [head, PackedVector2Array([Vector2(-0.2, 0.08), Vector2(0.2, 0.08), Vector2(0.44, 0.28), Vector2(0.5, 0.5), Vector2(-0.5, 0.5), Vector2(-0.44, 0.28)])]
	return [PackedVector2Array([Vector2(-0.05, -0.26), Vector2(-0.05, 0.42), Vector2(-0.54, 0.26), Vector2(-0.54, -0.42)]),
			PackedVector2Array([Vector2(0.05, -0.26), Vector2(0.54, -0.42), Vector2(0.54, 0.26), Vector2(0.05, 0.42)])]
