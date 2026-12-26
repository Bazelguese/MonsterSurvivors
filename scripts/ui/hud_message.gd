class_name HudMessage
extends RefCounted
## Una cosa da dire a una zona dello schermo di gioco. Chi ha qualcosa da dire riempie un
## messaggio e lo manda all'Hud con un segnale (zona, chi parla, messaggio; null = non più);
## dove e quando si legge lo decide la zona. Solo dati.

## In alto al centro, sotto l'orologio, sopra le caselle dei mostri, sotto il radar.
enum Zone { CENTER, NOTICE, PROMPT, CONDITION }
## Al centro vince il più alto. MAP: quello che si vuole leggere con la mappa grande aperta.
enum Rank { LAIR, ERRAND, PLACE, FOE, EVENT, GIANT, MAP }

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
## Un pericolo passa davanti a tutti; la risposta a un tasto passa davanti alla fila.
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
## Le righe già mandate a capo: le riempie HudNotices, una volta sola.
var broken: PackedStringArray = PackedStringArray()


static func say(what: String, under: String = "", tint: Color = Color.WHITE) -> HudMessage:
	var message: HudMessage = HudMessage.new()
	message.title = what
	message.line = under
	message.color = tint
	message.line_color = tint.lerp(Color.WHITE, 0.6)
	return message


## Le righe sotto il titolo, senza quelle vuote.
func rows() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	for text: String in [line] + Array(more):
		if not text.is_empty():
			all.append(text)
	return all
