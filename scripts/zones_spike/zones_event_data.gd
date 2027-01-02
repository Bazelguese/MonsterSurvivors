class_name ZonesEventData
extends Resource
## Un evento a sorpresa della brughiera (docs/PIANO_EVENTI.md, pezzi C6 e C9). I file sono in
## data/zones_spike/event_*.tres; ZonesDraw mescola quelli di ogni atto, le regole sono in ZonesEvents.

enum Kind { RALLY, HUNT, CHARGE, TRADER, GUSHER, THIEVES, ASSAULT, MOON, STORM, FOG, RARE, COLOSSUS, MUSTER, WAR, VISIT, WISPS, STAR, CHALLENGE, LAST_NIGHT, AWAKENING }

@export var kind: Kind = Kind.RALLY
## 0, 1 o 2: quando arriva (event_times di ZonesConfig). 3: in più rispetto agli altri (visit_window).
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
## Il raduno, la creatura rara e il Colosso: di che linea sono.
@export var line: EnemyData
## Il boss si fa vivo: come lo fa quello uscito.
@export var visit: BossVisitData
## La notte scorsa: dove si era caduti ("alla Fonte calda"), e se c'è davvero qualcuno che aspetta.
@export var where: String = ""
@export var is_haunted: bool = false


## Il boss si fa vivo a modo suo: nome, frasi e durata li mette lui.
func dressed(how: BossVisitData) -> ZonesEventData:
	var event: ZonesEventData = duplicate()
	event.visit = how
	event.display_name = how.display_name
	event.hint = how.task
	event.cost = how.price
	event.seconds = how.seconds
	event.goal = how.needs
	return event


## Se c'è un posto dove andare (gli altri vengono dal domatore, o sono dappertutto).
func has_place() -> bool:
	return not kind in [Kind.HUNT, Kind.ASSAULT, Kind.MOON, Kind.FOG, Kind.MUSTER, Kind.AWAKENING]


## Se è uno solo che va per la sua strada.
func walks() -> bool:
	return kind in [Kind.RARE, Kind.COLOSSUS]


## Il simbolo: tre teste vicine, un occhio, tre punte in fila, un sacco sul bastone, uno
## zampillo, una mano che afferra, due frecce che si chiudono, una falce di luna, una saetta,
## tre banchi di nebbia, una stella cadente, un gigante dalle spalle larghe, tre stendardi in
## fila, due lame incrociate, due occhi stretti, una fiammella con le sue faville, un masso che cade, due
## corni uno contro l'altro in un cerchio, un viso nel cappuccio con gli occhi vuoti, una campana che suona.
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
		Kind.TRADER:
			parts.append(PackedVector2Array([Vector2(-0.5, 0.44), Vector2(0.36, -0.42), Vector2(0.46, -0.32), Vector2(-0.4, 0.54)]))
			parts.append(_disc(Vector2(0.2, 0.08), Vector2(0.27, 0.31)))
		Kind.GUSHER:
			parts.append(PackedVector2Array([Vector2(-0.1, 0.4), Vector2(-0.08, -0.5), Vector2(0.08, -0.5), Vector2(0.1, 0.4)]))
			for side: float in [-1.0, 1.0]:
				parts.append(PackedVector2Array([Vector2(side * 0.14, 0.4), Vector2(side * 0.2, -0.14), Vector2(side * 0.42, -0.3), Vector2(side * 0.32, 0.02), Vector2(side * 0.28, 0.4)]))
			parts.append(PackedVector2Array([Vector2(-0.48, 0.42), Vector2(0.48, 0.42), Vector2(0.4, 0.54), Vector2(-0.4, 0.54)]))
		Kind.THIEVES:
			for x: float in [-0.36, -0.12, 0.12, 0.36]:
				parts.append(PackedVector2Array([Vector2(x - 0.09, 0.02), Vector2(x * 1.12 - 0.05, -0.44), Vector2(x * 1.12 + 0.05, -0.44), Vector2(x + 0.09, 0.02)]))
			parts.append(PackedVector2Array([Vector2(-0.46, 0.08), Vector2(0.46, 0.08), Vector2(0.3, 0.5), Vector2(-0.3, 0.5)]))
		Kind.ASSAULT:
			for side: float in [-1.0, 1.0]:
				parts.append(PackedVector2Array([Vector2(side * 0.08, 0.0), Vector2(side * 0.36, -0.32), Vector2(side * 0.36, -0.13), Vector2(side * 0.56, -0.13), Vector2(side * 0.56, 0.13), Vector2(side * 0.36, 0.13), Vector2(side * 0.36, 0.32)]))
		Kind.MOON:
			var crescent: PackedVector2Array = PackedVector2Array()
			for n: int in 15:
				crescent.append(Vector2(0.1, 0.0) + Vector2.from_angle(deg_to_rad(55.0 + 250.0 * n / 14.0)) * 0.5)
			for n: int in 13:
				crescent.append(Vector2(0.26, 0.0) + Vector2.from_angle(deg_to_rad(285.0 - 210.0 * n / 12.0)) * 0.4)
			parts.append(crescent)
		Kind.STORM:
			for cloud: Vector3 in [Vector3(-0.24, -0.26, 0.2), Vector3(0.04, -0.36, 0.24), Vector3(0.3, -0.24, 0.18)]:
				parts.append(_disc(Vector2(cloud.x, cloud.y), Vector2(cloud.z, cloud.z * 0.85)))
			parts.append(PackedVector2Array([Vector2(0.02, -0.04), Vector2(-0.24, 0.24), Vector2(-0.04, 0.22), Vector2(-0.16, 0.56), Vector2(0.24, 0.12), Vector2(0.03, 0.14), Vector2(0.18, -0.04)]))
		Kind.FOG:
			for bank: Vector3 in [Vector3(-0.08, -0.32, 0.34), Vector3(0.08, 0.0, 0.44), Vector3(-0.06, 0.32, 0.36)]:
				parts.append(_disc(Vector2(bank.x, bank.y), Vector2(bank.z, 0.1)))
		Kind.RARE:
			var star: PackedVector2Array = PackedVector2Array()
			for n: int in 8:
				star.append(Vector2(0.18, -0.12) + Vector2.from_angle(TAU * n / 8.0) * (0.4 if n % 2 == 0 else 0.14))
			parts.append(star)
			for tail: Vector2 in [Vector2(-0.12, 0.04), Vector2(0.04, 0.24)]:
				parts.append(PackedVector2Array([tail + Vector2(0.05, -0.05), tail + Vector2(0.09, 0.03), tail + Vector2(-0.36, 0.3)]))
		Kind.COLOSSUS:
			parts.append(_disc(Vector2(0.0, -0.38), Vector2(0.15, 0.16)))
			parts.append(PackedVector2Array([Vector2(-0.5, -0.16), Vector2(-0.3, -0.24), Vector2(0.3, -0.24), Vector2(0.5, -0.16), Vector2(0.24, 0.18), Vector2(-0.24, 0.18)]))
			for side: float in [-1.0, 1.0]:
				parts.append(PackedVector2Array([Vector2(side * 0.36, -0.08), Vector2(side * 0.52, -0.1), Vector2(side * 0.56, 0.3), Vector2(side * 0.38, 0.3)]))
				parts.append(PackedVector2Array([Vector2(side * 0.05, 0.22), Vector2(side * 0.24, 0.22), Vector2(side * 0.3, 0.54), Vector2(side * 0.05, 0.54)]))
		Kind.MUSTER:
			for x: float in [-0.4, 0.0, 0.4]:
				var up: float = -0.52 if x == 0.0 else -0.4
				parts.append(PackedVector2Array([Vector2(x - 0.15, up), Vector2(x - 0.1, up), Vector2(x - 0.1, 0.5), Vector2(x - 0.15, 0.5)]))
				parts.append(PackedVector2Array([Vector2(x - 0.08, up + 0.02), Vector2(x + 0.2, up + 0.02), Vector2(x + 0.12, up + 0.2), Vector2(x + 0.2, up + 0.38), Vector2(x - 0.08, up + 0.38)]))
		Kind.WAR:
			for side: float in [-1.0, 1.0]:
				var blade: Vector2 = Vector2(side * 0.7, -0.7)
				var wide: Vector2 = blade.orthogonal() * 0.09
				var foot: Vector2 = -blade * 0.42
				parts.append(PackedVector2Array([foot - wide, blade * 0.62 - wide, blade * 0.82, blade * 0.62 + wide, foot + wide]))
				parts.append(PackedVector2Array([foot - wide * 3.2, foot + blade * 0.12 - wide * 3.2, foot + blade * 0.12 + wide * 3.2, foot + wide * 3.2]))
				parts.append(PackedVector2Array([-blade * 0.72 - wide * 0.8, foot - wide * 0.8, foot + wide * 0.8, -blade * 0.72 + wide * 0.8]))
		Kind.VISIT:
			for side: float in [-1.0, 1.0]:
				parts.append(PackedVector2Array([Vector2(side * 0.1, 0.1), Vector2(side * 0.24, -0.12), Vector2(side * 0.58, -0.26), Vector2(side * 0.5, 0.06), Vector2(side * 0.26, 0.2)]))
		Kind.WISPS:
			parts.append(PackedVector2Array([Vector2(0.02, -0.56), Vector2(0.2, -0.16), Vector2(0.28, 0.14), Vector2(0.18, 0.38), Vector2(0.0, 0.46), Vector2(-0.18, 0.38), Vector2(-0.28, 0.14), Vector2(-0.14, -0.1)]))
			for spark: Vector3 in [Vector3(-0.42, 0.34, 0.09), Vector3(0.44, 0.2, 0.07), Vector3(-0.36, -0.22, 0.06)]:
				parts.append(_disc(Vector2(spark.x, spark.y), Vector2(spark.z, spark.z * 1.5)))
		Kind.STAR:
			parts.append(_disc(Vector2(-0.18, 0.2), Vector2(0.28, 0.28)))
			for tail: Vector3 in [Vector3(-0.02, -0.08, 0.66), Vector3(0.1, 0.1, 0.5), Vector3(-0.2, -0.16, 0.44)]:
				var end: Vector2 = Vector2(tail.x, tail.y) + Vector2(0.62, -0.62).normalized() * tail.z
				parts.append(PackedVector2Array([Vector2(tail.x - 0.05, tail.y - 0.05), Vector2(tail.x + 0.05, tail.y + 0.05), end]))
		Kind.CHALLENGE:
			for n: int in 10:
				parts.append(_disc(Vector2.from_angle(TAU * n / 10.0) * 0.5, Vector2(0.065, 0.065)))
			for side: float in [-1.0, 1.0]:
				parts.append(PackedVector2Array([Vector2(side * 0.04, 0.0), Vector2(side * 0.3, -0.2), Vector2(side * 0.22, 0.0), Vector2(side * 0.3, 0.2)]))
		Kind.LAST_NIGHT:
			# Il cappuccio a metà, così gli occhi restano vuoti.
			for side: float in [-1.0, 1.0]:
				parts.append(PackedVector2Array([Vector2(0.0, -0.56), Vector2(side * 0.34, -0.3), Vector2(side * 0.46, 0.1), Vector2(side * 0.56, 0.54), Vector2(side * 0.3, 0.54), Vector2(side * 0.3, 0.02), Vector2(side * 0.22, -0.22), Vector2(0.0, -0.36)]))
				parts.append(PackedVector2Array([Vector2(side * 0.05, 0.1), Vector2(side * 0.22, -0.04), Vector2(side * 0.2, 0.12)]))
		Kind.AWAKENING:
			parts.append(PackedVector2Array([Vector2(-0.08, -0.5), Vector2(0.08, -0.5), Vector2(0.22, -0.34), Vector2(0.26, 0.06), Vector2(0.4, 0.26), Vector2(-0.4, 0.26), Vector2(-0.26, 0.06), Vector2(-0.22, -0.34)]))
			parts.append(_disc(Vector2(0.0, 0.4), Vector2(0.1, 0.1)))
			for side: float in [-1.0, 1.0]:
				parts.append(PackedVector2Array([Vector2(side * 0.42, -0.34), Vector2(side * 0.5, -0.38), Vector2(side * 0.58, -0.06), Vector2(side * 0.5, 0.1), Vector2(side * 0.44, 0.06), Vector2(side * 0.5, -0.08)]))
	return parts


func _disc(middle: Vector2, half: Vector2) -> PackedVector2Array:
	var shape: PackedVector2Array = PackedVector2Array()
	for n: int in 14:
		shape.append(middle + Vector2.from_angle(TAU * n / 14.0) * half)
	return shape
