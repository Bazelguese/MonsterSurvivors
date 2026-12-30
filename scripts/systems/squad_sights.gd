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

## La fila di ogni ratto: chi → quanti rimbalzi ha fatto finora (il numero sopra di lui). Le teste su cui è appena
## rimbalzato: [chi, dove, quanto in alto]; le sventagliate di sabbia: [dove, quanto larghe]; Tamburo: [chi, dove].
var rows: Dictionary[int, int] = {}
var hops: Array[Array] = []
var sprays: Array[Array] = []
var drums: Array[Array] = []


## Le perle: di chi → [chi ce l'ha (-1 = è a terra), da dove vola, dove va, a che punto del volo è (0-1), quanto è carica,
## quanto al più]; manca finché è in mezzo ai nemici. Mentre fa il giro (Come Full Circle): di chi → dov'è. Per quanti
## secondi piove ancora, di chi.
var pearls: Dictionary[int, Array] = {}
var pearl_runs: Dictionary[int, Vector2] = {}
var rains: Dictionary[int, float] = {}
## Appena successo: la perla in mezzo ai nemici [dove, quanto larga, per quanto]; la figura che si chiude [i suoi punti, per
## quanto restano su]; la folata di chi l'ha presa al volo [dove, quanto larga].
var pearl_tosses: Array[Array] = []
var pearl_rings: Array[Array] = []
var gusts: Array[Array] = []


## Aggiunge a list una cosa appena successa.
static func note(list: Array[Array], what: Array) -> void:
	list.append(what)
	if list.size() > MOST:
		list.pop_front()
