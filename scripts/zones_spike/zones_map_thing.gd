class_name ZonesMapThing
extends RefCounted
## Una cosa che si può guardare sulla mappa: dov'è, com'è disegnata e tutto quello che se ne legge
## nella colonna a destra. Le compone ZonesMapFacts; chi disegna non aggiunge scritte sue.

## I gruppi di Tab.
enum Group { PLACES, ABROAD }
## POINT è un punto qualunque della pagina: ci si può mettere il segno, non si guarda.
enum Look { PLACE, QUIET, LAIR, ERRAND, MARCH, ALTAR, EVENT, STORM, QUARTER, POINT }
enum Tone { BODY, FAINT, OFF }


## Una riga della colonna. icon disegna un simbolo a sinistra (canvas, dove, grandezza); picture è
## un'immagine, con la sua altezza.
class Line:
	var text: String = ""
	## Il nome sopra alla frase, se ne ha uno (i cimeli).
	var head: String = ""
	var tone: Tone = Tone.BODY
	var icon: Callable = Callable()
	var picture: Texture2D
	## La lastra dietro l'immagine: una sagoma nera sul fondo scuro non si vedrebbe.
	var under: Color = Color.TRANSPARENT
	var tall: float = 0.0


var group: Group = Group.PLACES
var look: Look = Look.PLACE
## Il suo numero fra quelli del suo genere (roccaforte, attività, colonna, altare).
var index: int = -1
var at: Vector2 = Vector2.ZERO
var title: String = ""
## La riga grande sotto il nome.
var lead: String = ""
var lead_color: Color = Color(0.0, 0.0, 0.0, 0.0)
var lines: Array[Line] = []


static func of(found_group: Group, found_look: Look, found_at: Vector2, found_title: String, found_lead: String = "", found_index: int = -1) -> ZonesMapThing:
	var thing: ZonesMapThing = ZonesMapThing.new()
	thing.group = found_group
	thing.look = found_look
	thing.at = found_at
	thing.title = found_title
	thing.lead = found_lead
	thing.index = found_index
	return thing


## È la stessa cosa, anche se l'elenco intanto è stato rifatto?
func is_same(other: ZonesMapThing) -> bool:
	return other != null and look == other.look and index == other.index and (look != Look.POINT or at.distance_to(other.at) < 0.5)


## Aggiunge una riga, se c'è qualcosa da dire. Il punto in fondo lo mette da sé.
func say(text: String, tone: Tone = Tone.BODY) -> Line:
	var line: Line = Line.new()
	line.tone = tone
	line.text = text if text.is_empty() or text[-1] in [".", "?", "!"] else text + "."
	if not text.is_empty():
		lines.append(line)
	return line


## Tutto quello che si legge, per le prove.
func told() -> String:
	var all: PackedStringArray = PackedStringArray([title, lead])
	for line: Line in lines:
		all.append("%s %s" % [line.head, line.text])
	return "\n".join(all)
