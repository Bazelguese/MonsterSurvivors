class_name CardData
extends Resource
## Una carta di level-up: dice che cosa cresce e come. Un file .tres per carta
## in data/cards/.
##
## Carte con un numero: TECHNIQUE, REACTION e TAMER cambiano un numero solo:
## il vecchio valore viene moltiplicato per "multiplier" e poi gli si somma "add".
##
## Carte generiche di un mostro: LEVEL, EXPERIENCE, STAT e NEW_MOVE non
## nominano un mostro nel file: il mostro (per STAT la statistica, per
## NEW_MOVE la mossa) lo sceglie la progressione quando propone la carta, su
## una copia del file (vedi make_offer). Così basta un file per genere, non
## uno per mostro.

## Che cosa potenzia.
## TECHNIQUE: un numero di una mossa che un mostro ha (esce solo se quel
## mostro è in squadra e ha la mossa). È la quota "potenziamento" delle carte
## di un mostro: le 32 carte di tecnica di prima sono state tolte col passo M8
## del piano delle mosse; i potenziamenti veri arrivano con M9 e useranno
## questa strada (la Squadra cambia la copia base della mossa).
## REACTION: una reazione (esce solo se la squadra ha i suoi due elementi).
## TAMER: il domatore o il suo Focus.
## LEVEL: un mostro della squadra sale di "levels" livelli.
## EXPERIENCE: un mostro della squadra prende esperienza ("level_fraction" di
## quella che gli serve per passare dal suo livello al prossimo).
## STAT: una statistica di un mostro della squadra cresce di "stat_bonus".
## NEW_MOVE: un mostro della squadra impara una mossa nuova della sua lista
## (gruppo d'inizio non scelto e lista a livello, mai quelle da obiettivo:
## risposta 2 di Davide), anche coi posti pieni: allora si sceglie quale mossa
## lascia il posto (mai una firma). La mossa sta in "technique" della copia.
enum Kind { TECHNIQUE, REACTION, TAMER, LEVEL, EXPERIENCE, STAT, NEW_MOVE }

@export var display_name: String = ""
## La frase che si legge sulla carta.
@export var description: String = ""
@export var kind: Kind = Kind.TECHNIQUE
## TECHNIQUE: la tecnica che cresce. NEW_MOVE: la mossa da imparare (la
## sceglie la progressione sulla copia proposta).
@export var technique: TechniqueData
## REACTION: la reazione che cresce.
@export var reaction: ReactionData
## Il nome del numero che cambia, com'è scritto nei dati della tecnica, della
## reazione, del domatore (TamerData) o del Focus (TimeConfig).
@export var property: StringName = &""
@export var multiplier: float = 1.0
@export var add: float = 0.0
## LEVEL: quanti livelli dà.
@export var levels: int = 1
## EXPERIENCE: quanta esperienza dà, come parte di quella che serve per
## passare dal livello del mostro al prossimo (0.5 = metà livello).
@export var level_fraction: float = 0.0
## STAT: di quanto cresce la statistica (0.1 = +10%). Si somma alla crescita
## per livello nel calcolo unico delle statistiche della squadra.
@export var stat_bonus: float = 0.0

# --- Carta proposta -----------------------------------------------------------
# Questi campi non stanno nel file: li riempie la progressione sulla copia
# della carta che propone (make_offer).

## Il file da cui viene questa carta proposta (vuoto: è il file stesso).
var template: CardData = null
## Lo slot del mostro della squadra a cui va la carta (-1: nessun mostro).
var monster: int = -1
## Nome e sprite del mostro nello stadio in cui è, e il suo livello, quando
## la carta è stata proposta: servono alla schermata e al registro.
var monster_name: String = ""
var monster_sprite: Texture2D = null
var monster_level: int = 1
## STAT: la statistica che cresce, scelta quando la carta è stata proposta.
var stat: MonsterData.Stat = MonsterData.Stat.POWER


## Il valore nuovo di un numero che prima valeva "before".
func apply_to(before: float) -> float:
	return before * multiplier + add


## Se è una carta di un mostro (potenziamento, livello, esperienza,
## statistica, mossa nuova).
func is_monster_card() -> bool:
	return kind == Kind.TECHNIQUE or kind == Kind.LEVEL or kind == Kind.EXPERIENCE or kind == Kind.STAT or kind == Kind.NEW_MOVE


## Il file da cui viene la carta (lei stessa se non è una copia proposta).
func source() -> CardData:
	return template if template != null else self


## Una copia di questa carta rivolta al mostro nello slot slot.
func make_offer(slot: int, name: String, sprite: Texture2D, level: int) -> CardData:
	var offer: CardData = duplicate() as CardData
	offer.template = source()
	offer.monster = slot
	offer.monster_name = name
	offer.monster_sprite = sprite
	offer.monster_level = level
	return offer


## Il nome con cui la carta finisce nel registro di playtest: col mostro, se
## è la carta di un mostro.
func log_name() -> String:
	if monster_name.is_empty():
		return display_name
	if kind == Kind.NEW_MOVE:
		return "Mossa nuova %s (%s)" % [display_name, monster_name]
	return "%s (%s)" % [display_name, monster_name]


## Una carta che cambia un numero di una mossa (TECHNIQUE), fatta dal codice:
## per le prove, finché i potenziamenti (M9) non hanno i loro file.
static func technique_card(move: TechniqueData, number: StringName, times: float, plus: float, title: String) -> CardData:
	var card: CardData = CardData.new()
	card.kind = Kind.TECHNIQUE
	card.technique = move
	card.property = number
	card.multiplier = times
	card.add = plus
	card.display_name = title
	return card
