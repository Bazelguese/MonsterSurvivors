class_name ChoiceFacts
extends RefCounted
## Quello che una scheda di scelta (ChoiceCard) dice di una scelta: genere,
## a chi va, titolo, le righe coi numeri "prima → dopo", una frase e le
## tacche ("1 di 3"). Lo prepara il sistema che conosce la scelta (per le
## carte del level-up, la progressione); la scheda lo disegna soltanto.
## Regole comuni delle schermate di scelta, decise da Davide il 2026-12-22
## (docs/DIARIO.md, "Piano: le schermate di scelta").

## Il genere, in alto a destra ("POTENZIAMENTO", "REAZIONE"...).
var tag: String = ""
## A chi va, sopra il titolo ("CIOTTOLO · LIV. 3", "DOMATORE").
var who: String = ""
var title: String = ""
## La riga sotto il titolo ("Ricarica più corta"); può mancare.
var subtitle: String = ""
## Le righe coi numeri: [etichetta, prima, dopo, nota]. "prima" vuoto = un
## numero solo (dopo); "nota" è piccola, dopo il numero ("-12%").
var rows: Array[PackedStringArray] = []
## Una frase: dentro il foglietto se non ci sono righe, altrimenti sotto.
var sentence: String = ""
## Per una mossa, la frase "Nel duello: ..." (TechniqueInfo.duel_line): in
## fondo alla scheda, in oro. Vuota = niente.
var duel: String = ""
## Le tacche: etichetta, quante ce n'erano già, quante ne aggiunge questa
## scelta, quante al massimo (0 = niente tacche).
var pips_label: String = ""
var pips_have: int = 0
var pips_gain: int = 0
var pips_max: int = 0
## Senza la faccina di un mostro: i colori dell'emblema al suo posto (i due
## elementi di una reazione, il bianco del domatore).
var emblem: PackedColorArray = PackedColorArray()
## L'elemento di chi la riceve (null = non è di un mostro): il colore della scelta.
var element: TypeData = null
## Vero: nelle righe ci sono nomi invece di numeri, e la frase è lunga (la carta
## gemma): la fascia le dà più posto.
var wordy: bool = false


func add_row(label: String, before: String, after: String, note: String = "") -> void:
	rows.append(PackedStringArray([label, before, after, note]))


func set_pips(label: String, have: int, gain: int, maximum: int) -> void:
	pips_label = label
	pips_have = have
	pips_gain = gain
	pips_max = maximum


## Tutto in una riga, per le prove e per il registro.
func summary() -> String:
	var parts: PackedStringArray = PackedStringArray([tag, who, title])
	if subtitle != "":
		parts.append(subtitle)
	for row: PackedStringArray in rows:
		parts.append("%s %s%s%s" % [row[0], row[1] + " → " if row[1] != "" else "", row[2], " (%s)" % row[3] if row[3] != "" else ""])
	if pips_max > 0:
		parts.append("%s %d+%d di %d" % [pips_label, pips_have, pips_gain, pips_max])
	if duel != "":
		parts.append(duel)
	return " | ".join(parts)


## La frase di una mossa senza i pezzi "Danno 12" e "ricarica 7 s" (separati da " · "): sulla
## scheda quei numeri stanno già nelle righe del foglietto. "4 al secondo" va via solo se la mossa
## non fa anche un danno subito: allora nella riga c'è quello, e il secondo lo dice la frase.
static func without_numbers(sentence: String) -> String:
	var kept: PackedStringArray = PackedStringArray()
	var hits: bool = false
	for piece: String in sentence.split(" · "):
		var words: PackedStringArray = piece.strip_edges().split(" ")
		if words.size() == 2 and words[0] == "Danno" and words[1].is_valid_float():
			hits = true
			continue
		if words.size() == 3 and words[0] == "ricarica" and words[1].is_valid_float() and words[2] == "s":
			continue
		if words.size() == 3 and words[1] == "al" and words[2] == "secondo" and words[0].is_valid_float() and not hits:
			continue
		kept.append(piece.strip_edges())
	# Tolto il primo pezzo, la frase ricomincia con la maiuscola.
	var joined: String = " · ".join(kept)
	return joined.left(1).to_upper() + joined.substr(1)


## Un numero come lo scrive il gioco: intero se lo è, altrimenti un decimale.
static func number(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(int(roundf(value)))
	return "%.1f" % value
