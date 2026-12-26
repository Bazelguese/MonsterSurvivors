class_name ClassBurst
extends RefCounted
## I conti di classe della raffica (docs/PIANO_CLASSI.md, sezione 3): chi ha
## già lanciato, chi è rimasto fuori dalla raffica prima, e di quanto cresce
## ogni mossa. Quello che si legge (forecast) e quello che colpisce (launch)
## passano dallo stesso conto. Lo tiene il combattimento; niente nodi, niente
## segnali. Vale secondo i numeri della classe, non secondo il suo nome.


## Una raffica in corso, o provata.
class Volley:
	var launched: PackedInt32Array = PackedInt32Array()  # il mostro di ogni mossa partita
	var rested: Dictionary[int, bool] = {}  # chi rientra
	var rewarded: bool = false  # il premio del rientro è già stato dato


var _class: ClassData
var _volley: Volley = Volley.new()
var _queue: PackedInt32Array = PackedInt32Array()  # di chi sono le mosse ancora in coda
var _crew: PackedInt32Array = PackedInt32Array()
var _field: PackedInt32Array = PackedInt32Array()  # vuoto = tutti in campo
var _seen: Dictionary[int, bool] = {}  # chi c'era già, in campo o in riserva
var _down: Dictionary[int, bool] = {}


func choose(tamer_class: ClassData) -> void:
	_class = tamer_class


## I mostri della squadra (anche ripetuti: il padrone di ogni mossa).
func crew(owners: PackedInt32Array) -> void:
	_crew = owners


## Di chi sono le mosse che restano in coda.
func queue(owners: PackedInt32Array) -> void:
	_queue = owners


## Il Focus si apre o si chiude: la raffica in corso, se c'è, è finita qui.
func open() -> void:
	if _class != null and _volley.launched.size() >= maxi(_class.return_min_moves, 1):
		for monster: int in _standing():
			# Chi ha ancora una mossa in coda non ha saltato niente.
			if not _volley.launched.has(monster) and not _queue.has(monster):
				_volley.rested[monster] = true
	_volley.launched = PackedInt32Array()
	_volley.rewarded = false


## Parte una mossa di monster (già tolta dalla coda): per quanto si moltiplica.
func launch(monster: int) -> float:
	var factor: float = _advance(_volley, monster, _queue.is_empty())
	if _queue.is_empty():
		open()
	return factor


## Quanto varrebbe ogni mossa della coda, se partisse adesso così.
func forecast(owners: PackedInt32Array) -> PackedFloat32Array:
	var tried: Volley = Volley.new()
	tried.launched = _volley.launched.duplicate()
	tried.rested = _volley.rested.duplicate()
	tried.rewarded = _volley.rewarded
	var factors: PackedFloat32Array = PackedFloat32Array()
	for k: int in owners.size():
		factors.append(_advance(tried, owners[k], k == owners.size() - 1))
	return factors


## Chi, lanciando dopo quello che è già in coda, prende il premio del rientro.
## Il premio è uno per raffica: se in coda c'è già chi lo prende, è solo suo.
func returning() -> PackedInt32Array:
	var monsters: PackedInt32Array = PackedInt32Array()
	if _class == null or _class.return_damage_bonus <= 0.0:
		return monsters
	if not _volley.rewarded:
		for monster: int in _queue:
			if _volley.rested.has(monster):
				return PackedInt32Array([monster])
	for monster: int in _volley.rested.keys():
		# Premio già preso: vale per la raffica dopo, se in questa non lancia.
		if not _queue.has(monster):
			monsters.append(monster)
	monsters.sort()
	return monsters


## La riserva: chi entra da lì rientra, chi esce no.
func field(now: PackedInt32Array, reserve: PackedInt32Array) -> void:
	for monster: int in now:
		if not _field.is_empty() and not _field.has(monster) and _seen.has(monster) and not _down.has(monster):
			_volley.rested[monster] = true
	for monster: int in _volley.rested.keys():
		if not now.has(monster):
			_volley.rested.erase(monster)
	for monster: int in now + reserve:
		_seen[monster] = true
	_field = now.duplicate()


## A terra: non è una pausa. Se la sua era l'ultima mossa in coda (la squadra
## l'ha già tolta), la raffica è finita qui, senza colpo finale.
func knocked_out(monster: int) -> void:
	_down[monster] = true
	_volley.rested.erase(monster)
	if _queue.is_empty():
		open()


func revived(monster: int) -> void:
	_down.erase(monster)


## Al posto di monster arriva una creatura nuova.
func replaced(monster: int) -> void:
	_down.erase(monster)
	_volley.rested.erase(monster)


func _standing() -> PackedInt32Array:
	var monsters: PackedInt32Array = PackedInt32Array()
	for monster: int in (_crew if _field.is_empty() else _field):
		if not monsters.has(monster) and not _down.has(monster):
			monsters.append(monster)
	return monsters


# Una mossa di monster dentro volley: quanto vale, e come cambia la raffica.
func _advance(volley: Volley, monster: int, last: bool) -> float:
	var factor: float = 1.0
	if _class != null:
		if _class.return_damage_bonus > 0.0 and volley.rested.has(monster) and not volley.rewarded:
			volley.rewarded = true
			factor += _class.return_damage_bonus
		if last and _class.burst_partner_bonus > 0.0:
			var partners: Dictionary[int, bool] = {}
			for other: int in volley.launched:
				if other != monster:
					partners[other] = true
			factor += _class.burst_partner_bonus * partners.size()
	volley.rested.erase(monster)
	volley.launched.append(monster)
	return factor
