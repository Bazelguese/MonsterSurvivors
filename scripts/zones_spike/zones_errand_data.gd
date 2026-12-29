class_name ZonesErrandData
extends Resource
## Un'attività sparsa per la brughiera (docs/PIANO_ZONE.md, pezzo C4). I file sono in
## data/zones_spike/errand_*.tres; ZonesDraw ne fa le copie della partita, coi campi in fondo.

enum Kind { PACK, ELITE, VEIN, STONE, PASSAGE }
enum Vein { HEART, EYES, SHELL, RAGE, SLEEP }

## Come si chiama ogni vena, e cosa perde il boss (docs/PIANO_EVENTI.md, sezione 4).
const VEIN_NAMES: PackedStringArray = ["cuore", "occhi", "guscio", "collera", "sonno"]
const VEIN_TITLES: PackedStringArray = ["Vena del cuore", "Vena degli occhi", "Vena del guscio", "Vena della collera", "Vena del sonno"]
const VEIN_GIFTS: PackedStringArray = ["Il boss perde vita", "Zampate più lente e attacco speciale più debole", "Il boss non resiste più %s",
		"Sotto metà vita il boss non attacca di più", "Il boss dorme di più: nella tana e nel duello"]
## Cosa si aggiunge al premio quando vale doppio.
const DOUBLE_GIFTS: PackedStringArray = ["Il doppio delle creature", "e un livello a tutta la squadra", "e perde anche vita", "due volte", "e un livello a tutta la squadra"]
## Cosa riporta chi va in un passaggio.
enum Gift { CURE, CARD, MOVE }
const GIFT_NAMES: PackedStringArray = ["Una cura per tutti", "Una carta a scelta", "Una mossa scordata, o una carta"]
const GIFT_SHORT: PackedStringArray = ["cura", "carta", "mossa"]

@export var kind: Kind = Kind.PACK
@export var display_name: String = ""
@export var color: Color = Color.WHITE
## Cosa fare, e cosa dà.
@export var hint: String = ""
@export var reward: String = ""
## La chiamata: "Un branco è circondato" + da che parte.
@export var call: String = ""
## Quante ce ne sono in una partita.
@export var copies: int = 3
## Le guardie: quante in tutto, quante al massimo in campo, quanto larghe attorno al posto,
## e da quanto vicino si accorgono del domatore.
@export var guards: int = 40
@export var field: int = 40
@export var spread: float = 7.0
@export var notice: float = 15.0

@export_group("Dal sorteggio")
@export var at: Vector2 = Vector2.ZERO
@export var element: TypeData
## Le creature del branco.
@export var monster: MonsterData
## L'élite che vaga, e i posti fra cui cammina avanti e indietro.
@export var elite: EnemyData
@export var stops: PackedVector2Array = PackedVector2Array()
@export var vein: Vein = Vein.HEART
## Vena del guscio: l'elemento a cui il boss smette di resistere.
@export var shell: TypeData
## Un passaggio: quale, e cosa c'è dentro.
@export var passage: ZonesPassageData
@export var hidden: Gift = Gift.CURE
## È nel quarto infestato: il premio vale doppio.
@export var is_double: bool = false


func title() -> String:
	match kind:
		Kind.VEIN:
			return VEIN_TITLES[vein]
		Kind.STONE:
			return "%s: %s" % [display_name, element.display_name]
	return display_name


## Cosa dà, detto per esteso.
func gift() -> String:
	if not is_double:
		return _gift()
	if kind == Kind.VEIN and vein == Vein.HEART:
		return "Il boss perde il doppio della vita"
	if kind == Kind.PACK:
		return "%s, e combatte con te" % DOUBLE_GIFTS[kind]
	return "%s, %s" % [_gift(), DOUBLE_GIFTS[kind]]


func _gift() -> String:
	if kind == Kind.VEIN:
		return VEIN_GIFTS[vein] % shell.to_name() if vein == Vein.SHELL else VEIN_GIFTS[vein]
	return reward if passage == null else GIFT_NAMES[hidden]


## Il nome corto di una vena: "cuore", "guscio (Metallo)".
func vein_name() -> String:
	return "%s (%s)" % [VEIN_NAMES[vein], shell.display_name] if vein == Vein.SHELL else VEIN_NAMES[vein]


## Il colore del segno: una pietra ha quello del suo elemento.
func shade() -> Color:
	return element.color if kind == Kind.STONE and element != null else color


## Il simbolo: tre punte in corsa, corona, radice, pietra in piedi. size: quanto è alto, in pixel.
func draw_symbol(canvas: CanvasItem, spot: Vector2, size: float, alpha: float = 1.0) -> void:
	draw_parts(canvas, _parts(), shade(), spot, size, alpha)


## Lo stesso simbolo di un altro colore (la mappa li fa tutti d'osso).
func draw_symbol_in(ink: Color, canvas: CanvasItem, spot: Vector2, size: float, alpha: float = 1.0) -> void:
	draw_parts(canvas, _parts(), ink, spot, size, alpha)


## Un simbolo fatto di questi pezzi, col bordo scuro (anche per ZonesEventData).
static func draw_parts(canvas: CanvasItem, parts: Array[PackedVector2Array], ink_color: Color, spot: Vector2, size: float, alpha: float) -> void:
	for ink: Array in [[Color(0.0, 0.0, 0.0, 0.85 * alpha), size * 0.1], [Color(ink_color.lightened(0.2), alpha), 0.0]]:
		for part: PackedVector2Array in parts:
			var shape: PackedVector2Array = PackedVector2Array()
			for corner: Vector2 in part:
				shape.append(spot + corner * size)
			if ink[1] > 0.0:
				for wide: PackedVector2Array in Geometry2D.offset_polygon(shape, ink[1]):
					canvas.draw_colored_polygon(wide, ink[0])
			else:
				canvas.draw_colored_polygon(shape, ink[0])


# I pezzi del simbolo, in un quadrato di lato 1 attorno allo zero.
func _parts() -> Array[PackedVector2Array]:
	match kind:
		Kind.PACK:
			var parts: Array[PackedVector2Array] = []
			for spot: Vector2 in [Vector2(-0.28, -0.24), Vector2(0.2, 0.0), Vector2(-0.28, 0.26)]:
				parts.append(PackedVector2Array([spot + Vector2(0.3, 0.0), spot + Vector2(-0.2, 0.22), spot + Vector2(-0.08, 0.0), spot + Vector2(-0.2, -0.22)]))
			return parts
		Kind.ELITE:
			return [PackedVector2Array([Vector2(-0.5, -0.36), Vector2(-0.22, -0.04), Vector2(0.0, -0.5), Vector2(0.22, -0.04), Vector2(0.5, -0.36), Vector2(0.38, 0.4), Vector2(-0.38, 0.4)])]
		Kind.VEIN:
			return [PackedVector2Array([Vector2(-0.12, -0.5), Vector2(0.14, -0.5), Vector2(0.02, -0.12), Vector2(0.44, 0.1), Vector2(0.4, 0.3), Vector2(0.08, 0.14), Vector2(0.14, 0.5),
					Vector2(-0.12, 0.5), Vector2(-0.12, 0.12), Vector2(-0.44, 0.34), Vector2(-0.46, 0.12), Vector2(-0.18, -0.12)])]
	if kind == Kind.PASSAGE:
		return (passage if passage != null else ZonesPassageData.new()).parts()
	return [PackedVector2Array([Vector2(-0.1, -0.52), Vector2(0.2, -0.36), Vector2(0.3, 0.46), Vector2(-0.32, 0.46), Vector2(-0.26, -0.3)])]
