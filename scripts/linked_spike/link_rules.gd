extends Node
## PROVA DA BUTTARE: le regole dei colpi legati, dei caratteri e delle gemme.
## Sa che carattere e che gemma ha ogni mossa e, dato un ordine di mosse, quali
## caratteri valgono. Chi applica gli effetti: linked_horde.gd (sui nemici) e
## linked_squad.gd (sul lancio).

const Config := preload("res://scripts/linked_spike/linked_config.gd")

enum Trait { OPENER, HELPER, HOOK, CLOSER, SOLO, PIVOT, PASSER, HEIR, BLASTER, CHOIR, SAP, ANCHOR, DOMINO, HARVEST, LEASH, SNOWBALL, FUSE }
enum When { ALWAYS, FIRST, MIDDLE, LAST, ALONE, NOT_LAST, NOT_FIRST, OTHER_ELEMENT, SQUAD }
enum Gem { NONE, DOUBLE, RECALL, RELAY, LONG_THREAD, STUBBORN, MIRROR, DOUBLE_KNOT, LOAN, FOURTH }

## Carattere -> [nome, quando vale, quando (a parole), cosa fa].
const TRAITS: Array = [
	["Apripista", When.FIRST, "se è la prima", "è molto più grande: lega più nemici"],
	["Spalla", When.NOT_LAST, "se ne ha una dopo", "la mossa dopo è molto più grande"],
	["Gancio", When.ALWAYS, "sempre", "non spezza la catena: anche se manca i legati, li prende tutti"],
	["Chiusura", When.LAST, "se è l'ultima", "i fili restano fuori dal Focus: anche gli attacchi base arrivano a tutti i legati"],
	["Solista", When.ALONE, "se è da sola", "torna pronta in metà tempo"],
	["Perno", When.MIDDLE, "se è in mezzo", "trascina tutti i legati verso il suo centro"],
	["Passamano", When.OTHER_ELEMENT, "dopo un altro elemento", "porta anche lo stato della mossa prima"],
	["Eredità", When.ALWAYS, "sempre", "se un nemico muore, il suo filo passa al più vicino"],
	["Detonatore", When.LAST, "se è l'ultima", "ogni legato scoppia e ferisce chi ha attorno; i fili finiscono"],
	["Coro", When.SQUAD, "se lanciano tutti i mostri in campo (o tre)", "torna subito pronta"],
	["Linfa", When.NOT_FIRST, "se non è la prima", "ogni nemico preso cura il domatore"],
	["Ancora", When.FIRST, "se è la prima", "i nemici presi restano inchiodati per tutta la raffica"],
	["Domino", When.ALWAYS, "sempre", "se uno va a terra, vanno a terra tutti i legati"],
	["Raccolto", When.LAST, "se è l'ultima", "ogni nemico che muore ridà Focus"],
	["Guinzaglio", When.ALWAYS, "sempre", "i nemici presi non feriscono il domatore per un po'"],
	["Valanga", When.NOT_FIRST, "se non è la prima", "più legati ci sono, più è grande"],
	["Miccia", When.NOT_FIRST, "se non è la prima", "se fa reagire un nemico, reagiscono tutti i legati"],
]
## Gemma -> [nome, cosa dà, prezzo].
const GEMS: Array = [
	["nessuna", "", ""],
	["Doppia natura", "ha un secondo carattere", "costa 10 Focus in più"],
	["Richiamo", "se è l'ultima torna subito pronta", "solo se è l'ultima"],
	["Staffetta", "la mossa dopo non costa Focus", "questa fa metà danno"],
	["Filo lungo", "lega anche i vicini di chi colpisce", "ricarica più lunga"],
	["Testarda", "il suo carattere vale in qualunque posto", "nessuno (di prova)"],
	["Specchio", "usa anche il carattere della mossa prima", "costa 10 Focus in più"],
	["Nodo doppio", "i legati prendono il colpo dopo due volte", "ricarica più lunga"],
	["Prestito", "non costa Focus", "dopo di lei i fili si spezzano"],
	["Quarta corda", "con lei in coda ci stanno 4 mosse", "costa 15 Focus in più"],
]

## Una mossa lanciata dalla raffica, finché i suoi colpi possono ancora arrivare.
class Shot extends RefCounted:
	var active: Dictionary = {}
	var gem: int = 0
	var double_hit: bool = false
	var previous: AttackInfo = null
	var connected: bool = false
	var has_hit: bool = false

@export var config: Config

## Spento: il Focus è quello di sempre (per confrontare).
var enabled: bool = true
## Quanti mostri diversi servono al Coro: quelli in campo, al massimo tre.
var team_size: int = 3
var focus_open: bool = false
var burst_running: bool = false
## Secondi di gioco che restano ai fili, e se è stata una Chiusura.
var left: float = 0.0
var closing: bool = false
var last_attack: AttackInfo = null

# Restano anche ricominciando con R.
static var _traits: Dictionary = {}
static var _seconds: Dictionary = {}
static var _gems: Dictionary = {}
var _shots: Dictionary = {}
var _cooldown_scale: float = 1.0
var _knot: bool = false


# --- Che carattere e che gemma ha una mossa -----------------------------------

func key_of(technique: TechniqueData) -> String:
	return technique.origin.resource_path if technique.origin != null else technique.resource_path


func trait_of(technique: TechniqueData) -> int:
	var key: String = key_of(technique)
	if not _traits.has(key):
		_traits[key] = _proposed(technique, key)
	return _traits[key]


func second_of(technique: TechniqueData) -> int:
	var key: String = key_of(technique)
	if not _seconds.has(key):
		_seconds[key] = (trait_of(technique) + 5) % TRAITS.size()
	return _seconds[key]


func gem_of(technique: TechniqueData) -> int:
	return _gems.get(key_of(technique), Gem.NONE)


func set_trait(technique: TechniqueData, value: int) -> void:
	_traits[key_of(technique)] = posmod(value, TRAITS.size())


func set_second(technique: TechniqueData, value: int) -> void:
	_seconds[key_of(technique)] = posmod(value, TRAITS.size())


func set_gem(technique: TechniqueData, value: int) -> void:
	_gems[key_of(technique)] = posmod(value, GEMS.size())


func reset_choices() -> void:
	_traits.clear()
	_seconds.clear()
	_gems.clear()


func _proposed(technique: TechniqueData, key: String) -> int:
	var file: String = key.get_file().get_basename()
	if config.signature_traits.has(file):
		return config.signature_traits[file]
	var pool: Array = config.gesture_traits.get(int(technique.gesture), [Trait.HOOK])
	return pool[absi(file.hash()) % pool.size()]


# --- Cosa vale in un ordine di mosse --------------------------------------------

## I caratteri della mossa al posto place: [carattere, vale adesso].
func traits_at(moves: Array[TechniqueData], owners: PackedInt32Array, place: int) -> Array:
	var move: TechniqueData = moves[place]
	var gem: int = gem_of(move)
	var out: Array = [[trait_of(move), gem == Gem.STUBBORN or _holds(trait_of(move), moves, owners, place)]]
	if gem == Gem.DOUBLE:
		out.append([second_of(move), _holds(second_of(move), moves, owners, place)])
	if gem == Gem.MIRROR and place > 0:
		out.append([trait_of(moves[place - 1]), true])
	return out


func active_at(moves: Array[TechniqueData], owners: PackedInt32Array, place: int) -> Dictionary:
	var active: Dictionary = {}
	for item: Array in traits_at(moves, owners, place):
		if item[1]:
			active[item[0]] = true
	return active


func _holds(which: int, moves: Array[TechniqueData], owners: PackedInt32Array, place: int) -> bool:
	var total: int = moves.size()
	match TRAITS[which][1]:
		When.FIRST:
			return place == 0
		When.MIDDLE:
			return place > 0 and place < total - 1
		When.LAST:
			return place == total - 1
		When.ALONE:
			return total == 1
		When.NOT_LAST:
			return place < total - 1
		When.NOT_FIRST:
			return place > 0
		When.OTHER_ELEMENT:
			return place > 0 and moves[place - 1].type != moves[place].type
		When.SQUAD:
			var who: Dictionary = {}
			for owner_index: int in owners:
				who[owner_index] = true
			return who.size() >= team_size
	return true


## Quanto è più grande la mossa al posto place, con linked nemici già legati.
func scale_at(moves: Array[TechniqueData], owners: PackedInt32Array, place: int, linked: int) -> float:
	var active: Dictionary = active_at(moves, owners, place)
	var scale: float = config.opener_scale if active.has(Trait.OPENER) else 1.0
	if place > 0 and active_at(moves, owners, place - 1).has(Trait.HELPER):
		scale *= config.helper_scale
	if active.has(Trait.SNOWBALL):
		scale *= minf(1.0 + config.snowball_per_link * linked, config.snowball_max)
	return scale


## Quanto Focus tornano (o costano in più) le gemme delle mosse in coda.
## closing_now: si sta lanciando (una Staffetta in fondo non regala niente).
func focus_adjust(moves: Array[TechniqueData], cost: float, closing_now: bool) -> float:
	var total: float = 0.0
	for place: int in moves.size():
		match gem_of(moves[place]):
			Gem.RELAY:
				if not closing_now or place < moves.size() - 1:
					total += cost
			Gem.LOAN:
				total += cost
			Gem.DOUBLE:
				total -= config.double_cost
			Gem.MIRROR:
				total -= config.mirror_cost
			Gem.FOURTH:
				total -= config.fourth_cost
	return total


# --- La raffica -------------------------------------------------------------------

## Comincia la mossa al posto place: da qui i suoi colpi legano. Risponde la scala.
func begin_shot(moves: Array[TechniqueData], owners: PackedInt32Array, place: int, linked: int) -> float:
	var move: TechniqueData = moves[place]
	if place == 0:
		last_attack = null
		_knot = false
		closing = false
	burst_running = true
	var shot: Shot = Shot.new()
	shot.active = active_at(moves, owners, place)
	shot.gem = gem_of(move)
	shot.previous = last_attack
	shot.double_hit = _knot
	_knot = shot.gem == Gem.DOUBLE_KNOT
	_shots[move] = shot
	_cooldown_scale = config.heavy_cooldown if shot.gem == Gem.LONG_THREAD or shot.gem == Gem.DOUBLE_KNOT else 1.0
	if shot.active.has(Trait.SOLO):
		_cooldown_scale *= config.solo_cooldown
	if shot.active.has(Trait.CHOIR) or (shot.gem == Gem.RECALL and place == moves.size() - 1):
		_cooldown_scale = 0.0
	return scale_at(moves, owners, place, linked)


func end_shot(place: int, total: int, move: TechniqueData) -> void:
	_cooldown_scale = 1.0
	if place < total - 1:
		return
	burst_running = false
	closing = (_shots[move] as Shot).active.has(Trait.CLOSER)
	left = config.close_seconds if closing else config.grace_seconds


func cooldown_scale() -> float:
	return _cooldown_scale


## La mossa della raffica a cui appartiene il colpo (null: non è della raffica).
func shot_of(attack: AttackInfo) -> Shot:
	if not enabled or attack.technique == null:
		return null
	if not burst_running and left <= 0.0:
		return null
	return _shots.get(attack.technique)


func forget() -> void:
	left = 0.0
	closing = false
	_shots.clear()


## Un attacco base che corre lungo i fili lasciati da una Chiusura.
func base_runs(attack: AttackInfo) -> bool:
	return enabled and closing and left > 0.0 and attack.technique == null and attack.source >= 0


func on_focus_changed(active: bool) -> void:
	focus_open = active
