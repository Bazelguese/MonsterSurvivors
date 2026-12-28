class_name HudMessage
extends RefCounted
## Una cosa da dire a una zona dello schermo di gioco. Chi ha qualcosa da dire riempie un
## messaggio e lo manda all'Hud con un segnale (zona, chi parla, messaggio; null = non più);
## dove e quando si legge lo decide la zona. Solo dati.

## In alto al centro, sotto il radar (o a sinistra, se è un pericolo), sopra la squadra, sotto l'orologio.
enum Zone { CENTER, NOTICE, PROMPT, CONDITION }
## Al centro vince il più alto.
enum Rank { LAIR, ERRAND, PLACE, FOE, EVENT, GIANT }

var rank: int = Rank.LAIR
var title: String = ""
## La riga sotto il titolo, e le altre.
var line: String = ""
var more: PackedStringArray = PackedStringArray()
var color: Color = Color.WHITE
var line_color: Color = Color.WHITE
## Il numero grande del centro, e cosa conta.
var value: String = ""
var label: String = ""
## Quanto è piena la barra (-1 = non c'è) e dove sta la sua tacca bianca (-1 = non c'è).
var share: float = -1.0
var mark: float = -1.0
## Tacche al posto della barra: quante, quante accese, prima di quale sta il segno (-1 = niente).
var notches: int = 0
var lit: int = 0
var half: int = -1
var half_color: Color = Color.WHITE
## Il conto alla rovescia scritto accanto al titolo (-1 = non c'è).
var seconds: float = -1.0
## Un pericolo ha la sua lastra gialla a sinistra; la risposta a un tasto passa davanti alla fila.
var danger: bool = false
var urgent: bool = false
## Il tasto da premere ("" = solo una scritta).
var key: String = ""
## Il simbolo: (canvas, dove, grandezza).
var symbol: Callable = Callable()
## Un annuncio che serve subito: passa davanti alla fila, senza togliere quello che si legge.
var first: bool = false
## Al centro: come si riassume in una riga se qualcos'altro prende il suo posto ("" = si perde).
var brief: String = ""
## Annunci uguali che arrivano insieme e parlano di cose diverse ("Torbiera in allarme") in fila
## diventano uno solo: many è il titolo di quando sono di più ("%d eserciti in allarme"), many_line
## la riga coi nomi ("+150 ognuno: %s"), names di chi si parla. many vuoto = resta da solo.
var many: String = ""
var many_line: String = "%s"
var names: PackedStringArray = PackedStringArray()
## Il mostro della squadra che parla (-1 = nessuno, o quello che si nomina nel titolo): il suo muso lo
## mette l'Hud.
var speaker: int = -1
var face: Texture2D
var face_rect: Rect2 = Rect2()


static func say(what: String, under: String = "", tint: Color = Color.WHITE) -> HudMessage:
	var message: HudMessage = HudMessage.new()
	message.title = what
	message.line = under
	message.color = tint
	message.line_color = tint.lerp(Color.WHITE, 0.6)
	return message


## Questo annuncio e un altro dello stesso genere, in uno. Falso se non vanno insieme.
func join(other: HudMessage) -> bool:
	if many.is_empty() or many != other.many or many_line != other.many_line:
		return false
	for one: String in other.names:
		if not names.has(one):
			names.append(one)
	if names.size() > 1:
		title = many % names.size()
		line = many_line % ", ".join(names)
	return true


## Le righe sotto il titolo, senza quelle vuote.
func rows() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	for text: String in [line] + Array(more):
		if not text.is_empty():
			all.append(text)
	return all
