class_name ZonesEventData
extends Resource
## Un evento a sorpresa della brughiera (docs/PIANO_EVENTI.md, pezzo C6). I file sono in
## data/zones_spike/event_*.tres; ZonesDraw ne sceglie uno per atto, le regole sono in ZonesEvents.

enum Kind { RALLY, HUNT, CHARGE }

@export var kind: Kind = Kind.RALLY
## 0, 1 o 2: quando arriva (event_times di ZonesConfig).
@export var act: int = 0
@export var display_name: String = ""
@export var color: Color = Color.WHITE
## Cosa fare, cosa dà, cosa succede a lasciarlo stare.
@export var hint: String = ""
@export var reward: String = ""
@export var cost: String = ""
## Quanto dura la chiamata (secondi di gioco), e quanto l'evento.
@export var call_seconds: float = 20.0
@export var seconds: float = 60.0
## I corrotti: quanti in tutto, quanti al massimo in campo, quanto larghi attorno al posto,
## quanta parte allo stadio 2; e quanti ne servono.
@export var size: int = 0
@export var field: int = 0
@export var spread: float = 8.0
@export_range(0.0, 1.0) var stage_two: float = 0.3
@export var goal: int = 0

@export_group("Dal sorteggio")
## Il raduno: di che linea sono.
@export var line: EnemyData


## Il simbolo: tre teste vicine, un occhio, tre punte in fila.
func draw_symbol(canvas: CanvasItem, spot: Vector2, size_px: float, alpha: float = 1.0) -> void:
	ZonesErrandData.draw_parts(canvas, _parts(), color, spot, size_px, alpha)


func _parts() -> Array[PackedVector2Array]:
	var parts: Array[PackedVector2Array] = []
	match kind:
		Kind.RALLY:
			for middle: Vector2 in [Vector2(0.0, -0.26), Vector2(-0.3, 0.24), Vector2(0.3, 0.24)]:
				parts.append(_disc(middle, Vector2(0.23, 0.23)))
		Kind.HUNT:
			parts.append(PackedVector2Array([Vector2(-0.52, 0.0), Vector2(-0.2, -0.3), Vector2(0.2, -0.3), Vector2(0.52, 0.0), Vector2(0.14, 0.05), Vector2(-0.14, 0.05)]))
			parts.append(PackedVector2Array([Vector2(-0.3, 0.2), Vector2(0.3, 0.2), Vector2(0.0, 0.5)]))
		Kind.CHARGE:
			for x: float in [-0.36, 0.0, 0.36]:
				parts.append(PackedVector2Array([Vector2(x + 0.18, 0.0), Vector2(x - 0.14, -0.42), Vector2(x - 0.24, -0.42), Vector2(x - 0.04, 0.0), Vector2(x - 0.24, 0.42), Vector2(x - 0.14, 0.42)]))
	return parts


func _disc(middle: Vector2, half: Vector2) -> PackedVector2Array:
	var shape: PackedVector2Array = PackedVector2Array()
	for n: int in 14:
		shape.append(middle + Vector2.from_angle(TAU * n / 14.0) * half)
	return shape
