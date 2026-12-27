class_name DuelClass
extends RefCounted
## Cosa sa fare nel duello la classe del domatore (docs/PIANO_CLASSI.md, sezione
## 3): più danno col boss a terra, più danno di chi rientra dopo un round fermo,
## chiusure più forti per ogni compagno in più che ha preparato. Vale secondo i
## numeri della classe (ClassData, "Duello col boss"), mai secondo il suo nome.
## È un pezzo del sistema Duello, come DuelOrders: carta e colpo chiedono qui.

var duel: DuelSystem
## La classe (vuota = regole spente).
var data: ClassData
## Per mostro: era in piedi quando il round è cominciato, e chi rientra.
var _standing: PackedByteArray = PackedByteArray()
var _rested: PackedByteArray = PackedByteArray()
## Il premio di chi rientra è già andato a uno, in questo round.
var _taken: bool = false


func _init(system: DuelSystem, tamer_class: ClassData) -> void:
	duel = system
	if duel.config.class_rules:
		data = tamer_class if tamer_class != null else duel.config.default_class
	_standing.resize(duel._setup.fighters.size())
	_rested.resize(duel._setup.fighters.size())


# --- Turni ---

func begin_turn() -> void:
	duel.downed_bonus_changed.emit(data.duel_downed_bonus if data != null else 0.0)
	_taken = false
	for i: int in _standing.size():
		_standing[i] = 0 if duel.is_fighter_down(i) else 1
	_emit()


## Il turno del giocatore finisce: rientra chi è rimasto in piedi e fermo.
func end_turn() -> void:
	for i: int in _rested.size():
		_rested[i] = 1 if _is_resting(i) else 0
	# Il premio è per il round dopo: nel turno del boss gli interventi non lo hanno.
	_taken = true


## Quanto varrà il rientro di chi è fermo adesso, se si passa al boss (0 = niente).
func next_return() -> float:
	return data.duel_return_bonus if data != null and range(_rested.size()).any(_is_resting) else 0.0


# In piedi dall'inizio del round, e ancora fermo.
func _is_resting(fighter: int) -> bool:
	return _standing[fighter] == 1 and duel._acted[fighter] == 0 and not duel.is_fighter_down(fighter)


## Il mostro ha finito la sua azione: se rientrava, il premio è andato a lui.
func action_done(fighter: int) -> void:
	if return_bonus(fighter) > 0.0:
		_taken = true
		_emit()


## Un KO non è una pausa.
func fell(fighter: int) -> void:
	_rested[fighter] = 0


## È appena entrato dalla riserva: rientra adesso, se il premio del round c'è ancora. Se
## resta fermo, rientra nel prossimo.
func entered(fighter: int) -> void:
	_standing[fighter] = 1
	_rested[fighter] = 1
	_emit()


func _emit() -> void:
	duel.returning_changed.emit(returning())


# --- Quanto vale ---

## Il danno in più del mostro nella sua azione di adesso (0.4 = +40%).
func return_bonus(fighter: int) -> float:
	return data.duel_return_bonus if data != null and not _taken and _rested[fighter] == 1 else 0.0


## Chi rientra: il danno in più di ogni mostro che può ancora agire.
func returning() -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	for i: int in _rested.size():
		out.append(return_bonus(i) if duel._acted[i] == 0 and not duel.is_fighter_down(i) else 0.0)
	return out


## Per quanto si moltiplica adesso il danno dei mostri, a parte dal tetto dei
## bonus aperti a tutti.
func downed_multiplier() -> float:
	return 1.0 + data.duel_downed_bonus if data != null and duel._down else 1.0


## Quanti compagni hanno preparato oltre a quello che apre la chiusura.
func extra_preparations(fighter: int) -> int:
	return maxi(preparations(fighter) - 1, 0)


## Quanti compagni hanno preparato in questo round, in qualunque modo.
func preparations(fighter: int) -> int:
	var others: int = 0
	var prepared: Array[DuelOpeningData] = duel._moves.prepared
	for i: int in prepared.size():
		others += int(i != fighter and prepared[i] != null)
	return others + duel._moves.prepared_gone.size()


## Quanto vale ogni preparazione in più (0 = la classe non le conta).
func partner_step() -> float:
	return data.duel_partner_bonus if data != null and duel.config.preparations else 0.0


# --- Parole ---

## Perché la voce fa più danno, da scrivere in fondo alla nota. returns = chi
## rientra ci guadagna; now = colpisce adesso, quindi conta il boss a terra.
func why(fighter: int, returns: bool, now: bool) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if returns and return_bonus(fighter) > 0.0:
		out.append("rientra: %s" % ClassData.percent(return_bonus(fighter)))
	if now and downed_multiplier() > 1.0:
		out.append("a terra: %s" % ClassData.percent(data.duel_downed_bonus))
	return out
