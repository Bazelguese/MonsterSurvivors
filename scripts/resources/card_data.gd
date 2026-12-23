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
## TECHNIQUE: un numero preciso ("property") di una mossa precisa
## ("technique"), che un mostro ha (esce solo se quel mostro è in squadra e
## ha la mossa). Le 32 carte di questo genere sono state tolte col passo M8
## del piano delle mosse: oggi lo usano solo le prove (technique_card). Esce
## nella stessa quota dei potenziamenti (UPGRADE).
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
## UPGRADE: il potenziamento di numeri di una mossa che il mostro ha (passo M9
## del piano delle mosse; MOSSE.md, sezione 5): uno dei tipi di
## data/config/move_upgrades.tres (danno, area, gittata, ricarica, durata),
## solo se la mossa ha quel numero, al massimo 3 tipi per mossa e ogni tipo
## al massimo 3 volte. È un file solo (data/cards/potenziamento.tres): mostro,
## mossa ("technique") e tipo ("upgrade") li sceglie la progressione sulla
## copia proposta. La Squadra lo applica alla copia base della mossa.
## GEM: una gemma dei colpi legati su una mossa che il mostro ha (un file solo,
## data/cards/gemma.tres: mostro, mossa e gemma li sceglie la progressione).
## Senza i colpi legati non esce mai.
enum Kind { TECHNIQUE, REACTION, TAMER, LEVEL, EXPERIENCE, STAT, NEW_MOVE, UPGRADE, GEM }

@export var display_name: String = ""
## La frase che si legge sulla carta.
@export var description: String = ""
@export var kind: Kind = Kind.TECHNIQUE
## TECHNIQUE: la tecnica che cresce. NEW_MOVE: la mossa da imparare (la
## sceglie la progressione sulla copia proposta). UPGRADE: la mossa (il file)
## che si potenzia (anche lei scelta sulla copia proposta).
@export var technique: TechniqueData
## UPGRADE: la chiave del tipo di potenziamento (MoveUpgradeData.id: damage,
## area, range, cooldown, duration) o dell'alterazione (MoveAlterationData.id,
## passo M10). Vuota nel file: la sceglie la progressione.
@export var upgrade: StringName = &""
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
## UPGRADE: quante volte la mossa avrà quel tipo dopo questa carta (1-3).
var upgrade_times: int = 0
## UPGRADE: l'alterazione (passo M10), se la carta ne propone una invece di un
## potenziamento di numeri; la sua chiave è anche in "upgrade".
var alteration: MoveAlterationData = null
## GEM: la gemma proposta (quella di Doppia natura è una copia col suo secondo
## carattere).
var gem: MoveGemData = null


## Carta proposta: genere, righe "prima → dopo" e tacche per la schermata
## delle carte (2026-12-22). Li riempie la progressione ogni volta che la
## propone, anche sulle carte che restano il file (reazioni, domatore).
var facts: ChoiceFacts = null

## Come si chiama e come si scrive il numero che una carta REACTION o TAMER
## cambia, dal nome che ha nei dati: [pezzo del nome, etichetta, genere del
## valore]. Vale la prima riga che combacia; nessuna = "VALORE", numero semplice.
const VALUE_NAMES: Array[Array] = [
	["focus_regen_per_second", "FOCUS AL SECONDO", "number"],
	["focus_max", "FOCUS MASSIMO", "number"],
	["flower_focus", "FOCUS PER FIORE", "number"],
	["move_speed", "VELOCITÀ", "number"],
	["seconds", "DURATA", "seconds"],
	["radius", "RAGGIO", "number"],
	["damage_share", "DANNO", "percent"],
	["damage", "DANNO", "number"],
	["share", "VITA TOLTA", "percent"],
	["max_hp", "VITA MASSIMA", "number"],
	["threshold", "SOGLIA", "percent"],
	["area_bonus", "AREA IN PIÙ", "percent"],
	["multiplier", "MOLTIPLICATORE", "times"],
]


## L'etichetta del numero che questa carta cambia ("DURATA", "RAGGIO"...).
func value_label() -> String:
	var row: Array = _value_row()
	return row[1] if not row.is_empty() else "VALORE"


## Quel numero scritto per chi gioca: "4.5 s", "7.5%", "x3".
func value_text(value: float) -> String:
	var row: Array = _value_row()
	match (row[2] as String) if not row.is_empty() else "number":
		"seconds":
			return "%s s" % ChoiceFacts.number(value)
		"percent":
			return "%s%%" % ChoiceFacts.number(value * 100.0)
		"times":
			return "x%s" % ChoiceFacts.number(value)
	return ChoiceFacts.number(value)


func _value_row() -> Array:
	var text: String = String(property)
	for row: Array in VALUE_NAMES:
		if text.contains(row[0]):
			return row
	return []


## Il valore nuovo di un numero che prima valeva "before".
func apply_to(before: float) -> float:
	return before * multiplier + add


## Se è una carta di un mostro (potenziamento, livello, esperienza,
## statistica, mossa nuova, gemma).
func is_monster_card() -> bool:
	return kind == Kind.TECHNIQUE or kind == Kind.LEVEL or kind == Kind.EXPERIENCE or kind == Kind.STAT or kind == Kind.NEW_MOVE or kind == Kind.UPGRADE or kind == Kind.GEM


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


## Una carta che cambia un numero preciso di una mossa (TECHNIQUE), fatta dal
## codice: per le prove.
static func technique_card(move: TechniqueData, number: StringName, times: float, plus: float, title: String) -> CardData:
	var card: CardData = CardData.new()
	card.kind = Kind.TECHNIQUE
	card.technique = move
	card.property = number
	card.multiplier = times
	card.add = plus
	card.display_name = title
	return card


## Una carta di potenziamento (UPGRADE) della mossa move col tipo id, fatta
## dal codice: per le prove. slot: il mostro (-1: il primo che ha la mossa).
static func upgrade_card(move: TechniqueData, id: StringName, slot: int = -1) -> CardData:
	var card: CardData = CardData.new()
	card.kind = Kind.UPGRADE
	card.technique = move
	card.upgrade = id
	card.monster = slot
	card.display_name = "%s: %s" % [move.display_name if move != null else "?", id]
	return card
