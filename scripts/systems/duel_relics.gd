class_name DuelRelics
extends RefCounted
## I cimeli nel duello (docs/PIANO_ZONE.md, sezione 3): cosa cambia ognuno, e a che punto
## è. È un pezzo del sistema Duello, come DuelOrders: lo crea DuelSystem, che tiene turni
## e segnali, e gli chiede costi, bonus e ripetizioni mentre fa i conti; così la carta di
## una mossa mostra già quello che succederà. Senza cimeli non cambia niente.

const Kind = RelicData.Kind
## La mossa che si ripete e gli elementi di Tre corde: con meno mostri in piedi ne
## bastano di meno, ma mai meno di due.
const FEWEST: int = 2
## Come si chiama il fulmine del Parafulmine nelle scritte del danno.
const BOLT: String = "fulmine"

var duel: DuelSystem
var owned: Array[RelicData] = []
# Il giro: quante mosse, di che elementi, quante ne servono, cosa è già successo.
var _open: bool = false
var _moves_done: int = 0
var _elements: Array[TypeData] = []
var _wanted: int = 0
var _strung: bool = false
var _reacted: bool = false
# Gratis: Fischietto già usato, Campanella pronta.
var _whistled: bool = false
var _rung: bool = false
# Bastone: un mostro è intervenuto; la mossa di adesso è quella forte.
var _helped: bool = false
var _strong: bool = false
# Sella: il primo colpo di questo turno è già arrivato.
var _cushioned: bool = false
# Cometa: l'ultima ripetizione della mossa in corso è la sua; sta colpendo adesso.
var _comet: bool = false
var _echoing: bool = false
var _notches: int = 0


func _init(system: DuelSystem, relics: Array[RelicData]) -> void:
	duel = system
	owned = relics


func _find(kind: Kind) -> RelicData:
	return null if owned.is_empty() else RelicData.find(owned, kind)


func _tell(relic: RelicData, text: String) -> void:
	duel.relic_worked.emit(relic, text)


# --- Inizio e turni ---

## Il segno con cui comincia il boss (Seme testardo), o null.
func first_mark(setup: DuelSetup) -> TypeData:
	if _find(Kind.SEED) == null:
		return null
	return setup.relic_mark if setup.relic_mark != null else setup.fighters[0].monster.primary_type


## Quanta carica dell'All-Out c'è almeno (Stivali).
func least_charge(most: float) -> float:
	var boots: RelicData = _find(Kind.BOOTS)
	return boots.duel_amount * most if boots != null else 0.0


## Le tacche di Squilibrio che il boss ha appena è in piedi (Stendardo), una volta sola.
func count_notches(setup: DuelSetup) -> void:
	var banner: RelicData = _find(Kind.BANNER)
	_notches = floori(setup.relic_freed / banner.duel_amount) if banner != null else 0


func take_notches(most: int) -> int:
	var now: int = clampi(_notches, 0, maxi(most - 1, 0))
	_notches = 0
	if now > 0:
		_tell(_find(Kind.BANNER), "Squilibrio +%d" % now)
	return now


## Il Focus che arriva a inizio giro.
func turn_focus(usual: float) -> float:
	return 0.0 if _find(Kind.HOURGLASS) != null else usual


func begin_turn() -> void:
	_open = false
	_moves_done = 0
	_elements = []
	_strung = false
	_reacted = false
	_strong = _helped and _find(Kind.STAFF) != null
	_helped = false
	_cushioned = false
	var standing: int = 0
	for i: int in duel._setup.fighters.size():
		standing += 0 if duel.is_fighter_down(i) else 1
	_wanted = maxi(standing, FEWEST)


## Tocca davvero al giocatore: gli scoppi in ritardo sono passati.
func open_turn() -> void:
	_open = true


# --- Le mosse ---

## Il cimelio che paga la prossima mossa, o null.
func _payer() -> RelicData:
	if owned.is_empty():
		return null
	if _moves_done == 0 and _find(Kind.HOURGLASS) != null:
		return _find(Kind.HOURGLASS)
	if _rung:
		return _find(Kind.BELL)
	return _find(Kind.WHISTLE) if not _whistled else null


func pays() -> bool:
	return _payer() != null


## La mossa parte. already_paid = la paga già l'ordine del domatore. Restituisce quante
## volte in più colpisce (Coda di cometa).
func move_launched(element: TypeData, data: DuelMoveData, already_paid: bool) -> int:
	if owned.is_empty():
		return 0
	var payer: RelicData = null if already_paid else _payer()
	if payer != null:
		_rung = _rung and payer.kind != Kind.BELL
		_whistled = _whistled or payer.kind == Kind.WHISTLE
	_moves_done += 1
	if element != null and not _elements.has(element):
		_elements.append(element)
	var strings: RelicData = _find(Kind.STRINGS)
	if strings != null and not _strung and _elements.size() >= mini(_wanted, strings.count):
		_strung = true
		duel._add_focus(strings.duel_amount)
		_tell(strings, "+%d Focus" % roundi(strings.duel_amount))
	_echoing = false
	_comet = _is_comet(data, _moves_done)
	return 1 if _comet else 0


func _is_comet(data: DuelMoveData, place: int) -> bool:
	var comet: RelicData = _find(Kind.COMET)
	return comet != null and data != null and data.strikes() and not data.delayed and place == mini(_wanted, comet.count)


## Una ripetizione comincia; last = è l'ultima.
func repeat_starts(last: bool) -> void:
	_echoing = _comet and last
	if _echoing:
		_comet = false
		_tell(_find(Kind.COMET), "ancora, a metà danno")


## La mossa è finita.
func move_ended() -> void:
	_echoing = false


## Quanta parte del danno fa la mossa che sta colpendo (Cometa).
func share() -> float:
	return _find(Kind.COMET).duel_amount if _echoing else 1.0


## Il danno in più della mossa di adesso (Bastone).
func bonus_for(data: DuelMoveData) -> float:
	return _find(Kind.STAFF).duel_amount if _strong and _open and _suits(data) else 0.0


## Il danno in più di tutta la squadra (Sedia vuota).
func squad_bonus() -> float:
	var chair: RelicData = _find(Kind.CHAIR)
	if chair == null:
		return 0.0
	for i: int in duel._setup.fighters.size():
		if duel.is_fighter_down(i):
			return chair.duel_amount
	return 0.0


## La mossa ha colpito: il Bastone è usato.
func struck(data: DuelMoveData) -> void:
	if _open and _suits(data):
		_strong = false


func _suits(data: DuelMoveData) -> bool:
	return data != null and data.damage > 0.0 and not data.delayed and data.boss_life_share <= 0.0


## Cosa scrive la carta della mossa.
func boost_text(data: DuelMoveData, already_paid: bool) -> String:
	if owned.is_empty():
		return ""
	var texts: PackedStringArray = PackedStringArray()
	if pays() and not already_paid:
		texts.append("gratis")
	if bonus_for(data) > 0.0:
		texts.append("+%d%%" % roundi(bonus_for(data) * 100.0))
	if _is_comet(data, _moves_done + 1):
		texts.append("si ripete")
	return "" if texts.is_empty() else "cimelio: %s" % ", ".join(texts)


# --- Reazioni ---

## Quante volte scoppia questa reazione (Vetro di fulmine).
func reaction_times() -> float:
	var glass: RelicData = _find(Kind.GLASS)
	if glass == null or _reacted:
		return 1.0
	_reacted = true
	_tell(glass, "scoppia due volte")
	return glass.duel_amount


## Dopo una reazione il boss tiene il segno del secondo elemento (Mortaio).
func keeps_mark() -> bool:
	return _find(Kind.MORTAR) != null


# --- La squadra e il turno del boss ---

func monster_fell() -> void:
	var bell: RelicData = _find(Kind.BELL)
	if bell != null:
		_rung = true
		_tell(bell, "la prossima mossa è gratis")
	var chair: RelicData = _find(Kind.CHAIR)
	if chair != null:
		_tell(chair, "+%d%% di danno" % roundi(chair.duel_amount * 100.0))


func intervened() -> void:
	_helped = true


## La parte del prossimo colpo che il domatore prende (Sella): se il colpo arriva,
## cushion_used lo dice.
func cushion() -> float:
	var saddle: RelicData = _find(Kind.SADDLE)
	return saddle.duel_amount if saddle != null and not _cushioned else 1.0


func cushion_used() -> void:
	if cushion() < 1.0:
		_tell(_find(Kind.SADDLE), "colpo dimezzato")
	_cushioned = true


## Il fulmine sul boss (Parafulmine), ogni due giri: il cimelio, o null se non tocca a questo.
func bolt() -> RelicData:
	var rod: RelicData = _find(Kind.ROD)
	return rod if rod != null and duel._round % maxi(rod.count, 1) == 0 else null


## Il danno del branco a ogni giro (Corno d'ambra).
func pack_damage() -> int:
	var horn: RelicData = _find(Kind.HORN)
	return roundi(horn.duel_amount * duel._setup.relic_pack) if horn != null else 0
