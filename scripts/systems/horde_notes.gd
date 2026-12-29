class_name HordeNotes
extends RefCounted
## Quello che l'orda si ricorda di ogni nemico per le passive del secondo gruppo di mostri
## nuovi (Testardo, Sull'incudine, Collezionista) e i conti delle loro imprese. È un pezzo
## dell'orda: i segnali sono i suoi.

## Quanto vicino al domatore dev'essere chi cade, per l'obiettivo del coniglio.
const NEAR_TAMER: float = 6.0
## Collezionista: quanti stati diversi.
const COLLECTION: int = 3
## Chi è trattenuto (con l'inchiodato, che ha il suo orologio).
const HELD_BITS: int = Horde.STATUS_HOOKED | Horde.STATUS_STUN

var _horde: Horde
## Testardo: gli elementi a cui il nemico non resiste più, e la prima mossa che l'ha preso.
var stripped: PackedInt32Array = PackedInt32Array()
var _first: PackedInt64Array = PackedInt64Array()
## Collezionista: 1 = è già caduto per i tre stati.
var _collected: PackedByteArray = PackedByteArray()
## La barriera contro cui ha sbattuto per ultima (0 = nessuna, se no il suo numero più uno).
var _bumped: PackedInt32Array = PackedInt32Array()
var stubborn: Dictionary[int, PassiveData] = {}
var collectors: Dictionary[int, PassiveData] = {}
## Contagioso: chi cade con uno stato messo da loro lo passa al più vicino.
var contagious: Dictionary[int, PassiveData] = {}
## Fischio d'inizio: di chi conta chi fa cadere, e dove l'ha fatto in questo fotogramma.
var kickers: Dictionary[int, PassiveData] = {}
var _kicked: Dictionary[int, Vector2] = {}
## Se il nemico che si sta colpendo era trattenuto prima del colpo.
var _was_held: bool = false
## Le imprese di questo fotogramma: [cosa, chi] -> quante.
var _deeds: Dictionary[Array, int] = {}


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	stripped.resize(capacity)
	_first.resize(capacity)
	_collected.resize(capacity)
	_bumped.resize(capacity)


## Un nemico nuovo al posto i.
func born(i: int) -> void:
	stripped[i] = 0
	_first[i] = 0
	_collected[i] = 0
	_bumped[i] = 0


## L'ultimo nemico prende il posto di uno che non c'è più.
func copied(i: int, last: int) -> void:
	stripped[i] = stripped[last]
	_first[i] = _first[last]
	_collected[i] = _collected[last]
	_bumped[i] = _bumped[last]


## Il nemico i sbatte contro la barriera id: vero se è la prima volta.
func bumps(i: int, id: int) -> bool:
	if _bumped[i] == id + 1:
		return false
	_bumped[i] = id + 1
	return true


## Il colpo attack sta per prendere il nemico i.
func before(i: int, attack: AttackInfo, attack_bit: int) -> void:
	_was_held = attack.topples_held and (_horde._pin_left[i] > 0.0 or _horde._status[i] & HELD_BITS != 0)
	if attack.launch == 0 or not stubborn.has(attack.source):
		return
	if _first[i] == 0:
		_first[i] = attack.launch
	elif _first[i] != attack.launch:
		stripped[i] |= attack_bit


## Il colpo attack ha preso il nemico i, che è vivo e ha già gli stati nuovi.
func after(i: int, attack: AttackInfo) -> void:
	if _was_held and attack.damage > 0.0:
		_horde._topple(i)
	if not collectors.is_empty() and _collected[i] == 0 and _horde._states_on(i) >= COLLECTION:
		_collected[i] = 1
		_horde._topple(i)


## Il colpo attack di source sta per lasciare i suoi stati a qualcuno.
func infects(attack: AttackInfo, source: int) -> void:
	if contagious.has(source) and attack.pass_radius <= 0.0 and attack.carries_state():
		attack.pass_radius = contagious[source].radius


## Il nemico i è appena caduto.
func died(i: int) -> void:
	var source: int = _horde._hit_source
	if source < 0:
		return
	if _horde._status[i] & Horde.STATUS_ARMOR_BROKEN != 0:
		count(&"KILLS_ARMOR_BROKEN", source)
	if _horde._pos[i].distance_to(_horde._tamer_pos) <= NEAR_TAMER:
		count(&"KILLS_NEAR_TAMER", source)


## Il mostro source ha fatto una cosa che può contare per un'impresa o un obiettivo.
func count(deed: StringName, source: int, times: int = 1) -> void:
	if source >= 0 and times > 0:
		_deeds[[deed, source]] = _deeds.get([deed, source], 0) + times


## Il nemico i è caduto per mano di chi ha Fischio d'inizio.
func kicked_off(i: int) -> void:
	_kicked[_horde._hit_source] = _horde._pos[i]


## Una volta per fotogramma.
func tell() -> void:
	if not _kicked.is_empty():
		var kicked: Dictionary[int, Vector2] = _kicked
		_kicked = {}
		for source: int in kicked:
			_horde.felled_by.emit(source, kicked[source])
	if _deeds.is_empty():
		return
	var told: Dictionary[Array, int] = _deeds
	_deeds = {}
	for key: Array in told:
		_horde.deed_done.emit(key[0], told[key], key[1])
