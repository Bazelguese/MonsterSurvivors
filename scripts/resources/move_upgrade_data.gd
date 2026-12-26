class_name MoveUpgradeData
extends Resource
## Un tipo di potenziamento di numeri di una mossa (MOSSE.md, sezione 5;
## passo M9 del piano delle mosse): danno, area, gittata, ricarica o durata.
## Sta dentro data/config/move_upgrades.tres. Ogni volta che si prende, i
## numeri della mossa elencati in "properties" valgono "step" in più rispetto
## al file (non a quanto valevano prima): +20%, +40%, +60%, non +20% del +20%.

## Il nome con cui lo conoscono le carte, la Squadra e i pallini (non cambiarlo
## dopo: è la chiave del conto dei potenziamenti di una mossa).
@export var id: StringName = &""
## Il nome che si legge: "Danno", "Area"...
@export var display_name: String = ""
## Come lo dice il titolo della carta, dopo il nome della mossa: "più danno".
@export var card_name: String = ""
## I numeri della mossa (TechniqueData) che cambia. Solo numeri con la virgola.
@export var properties: PackedStringArray = PackedStringArray()
## Quanto cambiano ogni volta, rispetto al file: 0.2 = +20%, -0.12 = -12%.
@export var step: float = 0.0
## Quante volte si può prendere sulla stessa mossa.
@export var max_times: int = 0
## Il colore dei suoi pallini (lista del Focus e HUD).
@export var color: Color = Color.WHITE
## Effetti (TechniqueData.Effect) per cui questo tipo non si propone anche se
## la mossa ha il numero: per esempio la durata di una raffica di colpi che
## si spartiscono quella durata (più durata = colpi più radi, non di più).
@export var skip_effects: PackedInt32Array = PackedInt32Array()


## Se una mossa può prendere questo tipo: ha almeno uno dei suoi numeri
## (diverso da zero) e il suo effetto non è fra quelli esclusi.
func applies_to(move: TechniqueData) -> bool:
	if move == null or skip_effects.has(move.effect):
		return false
	for property: String in properties:
		if property in move and absf(float(move.get(property))) > 0.0:
			return true
	return false


## Per quanto è moltiplicato il numero del file dopo times prese.
func factor(times: int) -> float:
	return 1.0 + step * times


## La variazione dopo times prese, in parole: "+40%", "-24%".
func percent_text(times: int) -> String:
	var percent: int = roundi(step * times * 100.0)
	return "%s%d%%" % ["+" if percent >= 0 else "", percent]
