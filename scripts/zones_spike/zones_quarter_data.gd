class_name ZonesQuarterData
extends Resource
## Il quarto di brughiera che cambia (docs/PIANO_EVENTI.md, sezione 5): la stessa terra con un
## altro colore, altre piante e una regola. I file sono in data/zones_spike/quarter_*.tres;
## ZonesDraw ne sceglie uno e ne fa la copia della partita, coi campi in fondo.

enum Kind { BLOOM, FIRE, FLOOD, INFESTED }

@export var kind: Kind = Kind.BLOOM
@export var display_name: String = ""
@export var color: Color = Color.WHITE
## La regola: cosa dà, e cosa costa.
@export var hint: String = ""
@export var cost: String = ""

@export_group("Colori")
## La terra (fondo, erba bassa, erba alta), quello che spicca, e le foglie (scure, chiare).
@export var soil: Color = Color.BLACK
@export var low: Color = Color.BLACK
@export var high: Color = Color.WHITE
@export var glow: Color = Color.WHITE
@export var leaf_low: Color = Color.BLACK
@export var leaf_high: Color = Color.WHITE

@export_group("Dal sorteggio")
## Che pezzo di mappa è (x, z), e da che parte soffia il vento (uno dei quattro lati).
@export var area: Rect2 = Rect2()
@export var wind: Vector2 = Vector2.RIGHT
## Per l'incendio: un numero a caso, da cui vengono i varchi fra le fiamme.
@export var chance: float = 0.0

## Il bordo della mappa: di là non c'è altro, quindi lì il quarto non finisce.
const EDGE: float = 239.0


## Quanto dentro al quarto è un punto (sotto zero = fuori).
func depth(at: Vector2) -> float:
	var found: float = INF
	if area.position.x > -EDGE:
		found = minf(found, at.x - area.position.x)
	if area.position.y > -EDGE:
		found = minf(found, at.y - area.position.y)
	if area.end.x < EDGE:
		found = minf(found, area.end.x - at.x)
	if area.end.y < EDGE:
		found = minf(found, area.end.y - at.y)
	return found


func has(at: Vector2) -> bool:
	return depth(at) >= 0.0


## "a nord-est", dal centro della mappa.
func side() -> String:
	return ZonesErrands.side_of(Vector2.ZERO, Vector2(signf(area.get_center().x), signf(area.get_center().y)))
