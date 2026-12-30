class_name SquadSights
extends RefCounted
## Quello che c'è da vedere, a terra e sopra le teste, delle linee dell'undicesimo gruppo: la marea, il castello e la riga
## nella sabbia, la fila dei rimbalzi, la perla. Lo riempie la Squadra a ogni fotogramma; chi lo disegna legge soltanto, e
## dagli elenchi di ciò che è appena successo toglie quello che ha disegnato.

## Quante cose appena successe si ricordano, finché qualcuno non le disegna.
const MOST: int = 12

## La marea di ogni megattera: chi → [dove, fin dove arriva, sta salendo, a che punto è (0-1)].
var tides: Dictionary[int, Array] = {}
## Gli anelli di bolle appena partiti: [dove, quanto larghi, in quanti secondi si chiudono].
var bubbles: Array[Array] = []

## I castelli: di chi → [dove, quanti piani, quanti al più, di cosa è (SquadCastle.Stuff), ha la statua, a che punto è il
## piano dopo (0-1)]. Quelli in volo: di chi → [da dove, dove cade, a che punto è (0-1), quanti piani].
var castles: Dictionary[int, Array] = {}
var flying_castles: Dictionary[int, Array] = {}
## I piani appena crollati: [dove, quanti ne restano]. Gli élite che si guardano nella statua: [di chi è, dove].
var crumbles: Array[Array] = []
var gazes: Array[Array] = []
## Le righe nella sabbia, e chi ci è appena inciampato: [dove, ce l'hanno spinto].
var sand_lines: Array[SandLine] = []
var trips: Array[Array] = []


## Aggiunge a list una cosa appena successa.
static func note(list: Array[Array], what: Array) -> void:
	list.append(what)
	if list.size() > MOST:
		list.pop_front()
