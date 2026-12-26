class_name MoveAlterationChange
extends Resource
## Un numero che un'alterazione di una mossa cambia (passo M10 del piano delle
## mosse): quale numero della mossa (TechniqueData) e come. Sta dentro
## un'alterazione (MoveAlterationData.changes).
##
## Le alterazioni di Raffica "per ogni altra tecnica della raffica" lo
## applicano n volte di fila nel senso di una somma: +25% per ognuna fa +50%
## con due altre, non +56%.

## Come cambia il numero.
## MULTIPLY: per amount (2 = il doppio, 0.5 = metà).
## ADD: più amount (1 = un salto della catena in più).
## BONUS: per i moltiplicatori dei potenziamenti (1 = niente): la parte in più
## cresce per amount (1.6 con amount 1.5 diventa 1.9).
## SET: diventa amount (per i numeri interi si arrotonda, per il sì e il no
## 0 = no, altro = sì).
## FROM: diventa amount volte un altro numero della mossa, from (passo M20:
## il cono che diventa un cerchio attorno al mostro, di raggio 0,6 volte la
## gittata).
enum Mode { MULTIPLY, ADD, BONUS, SET, FROM }

## Il nome del numero com'è scritto nei dati della mossa (TechniqueData).
@export var property: StringName = &""
@export var mode: Mode = Mode.MULTIPLY
@export var amount: float = 1.0
## Solo per FROM: il nome dell'altro numero della mossa.
@export var from: StringName = &""


## Cambia il numero sulla mossa move, come se l'alterazione valesse times
## volte (0 = non la cambia). Un numero che la mossa non ha non si tocca.
func apply_to(move: TechniqueData, times: int = 1) -> void:
	if move == null or times <= 0 or not property in move:
		return
	var value: Variant = move.get(property)
	var number: float = float(value)
	match mode:
		Mode.MULTIPLY:
			number *= 1.0 + (amount - 1.0) * times
		Mode.ADD:
			number += amount * times
		Mode.BONUS:
			number = 1.0 + (number - 1.0) * (1.0 + (amount - 1.0) * times)
		Mode.SET:
			number = amount
		Mode.FROM:
			if from in move:
				number = float(move.get(from)) * amount
	match typeof(value):
		TYPE_INT:
			move.set(property, roundi(number))
		TYPE_BOOL:
			move.set(property, not is_zero_approx(number))
		_:
			move.set(property, number)
