class_name CardData
extends Resource
## Una carta di level-up: dice che cosa cresce e come. Un file .tres per carta
## in data/cards/.
##
## Carte con un numero: TECHNIQUE, REACTION e TAMER cambiano un numero solo:
## il vecchio valore viene moltiplicato per "multiplier" e poi gli si somma "add".
##
## Carte generiche di un mostro: LEVEL, EXPERIENCE e STAT non nominano un
## mostro nel file: il mostro (e per STAT la statistica) lo sceglie la
## progressione quando propone la carta, su una copia del file (vedi
## make_offer). Così basta un file per genere, non uno per mostro.

## Che cosa potenzia.
## TECHNIQUE: una tecnica di un mostro (esce solo se quel mostro è in squadra).
## REACTION: una reazione (esce solo se la squadra ha i suoi due elementi).
## TAMER: il domatore o il suo Focus.
## LEVEL: un mostro della squadra sale di "levels" livelli.
## EXPERIENCE: un mostro della squadra prende esperienza ("level_fraction" di
## quella che gli serve per passare dal suo livello al prossimo).
## STAT: una statistica di un mostro della squadra cresce di "stat_bonus".
enum Kind { TECHNIQUE, REACTION, TAMER, LEVEL, EXPERIENCE, STAT }

@export var display_name: String = ""
## La frase che si legge sulla carta.
@export var description: String = ""
@export var kind: Kind = Kind.TECHNIQUE
## TECHNIQUE: la tecnica che cresce.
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


## Se è una carta di un mostro (tecnica, livello, esperienza, statistica).
func is_monster_card() -> bool:
	return kind == Kind.TECHNIQUE or kind == Kind.LEVEL or kind == Kind.EXPERIENCE or kind == Kind.STAT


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
	return "%s (%s)" % [display_name, monster_name]
