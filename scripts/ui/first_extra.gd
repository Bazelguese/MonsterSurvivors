class_name FirstExtra
extends FirstPart
## Sopra la prima schermata, quando serve: i comandi di prova (P) e la domanda a cui rispondere sì o no.

const PANEL: PackedVector2Array = [Vector2(-20.0, 942.0), Vector2(760.0, 924.0), Vector2(716.0, 1100.0), Vector2(-20.0, 1100.0)]
const LEFT: float = 64.0
const ROOM: float = 620.0


func _init() -> void:
	super()
	enters_from = Vector2(-960.0, 0.0)


func _carve() -> void:
	_low.flat(Enamel.shifted(PANEL, Vector2(8.0, -10.0)), GOLD)
	_low.flat(PANEL, Enamel.CONFIG.ink)
	# Dietro non si clicca.
	if state.sure != "":
		_say(Vector2(LEFT, 980.0), [[state.sure, BONE]] as Array[Array], 27, ROOM)
		_keys(Vector2(LEFT, 1052.0), [["Invio", "sì", &"yes", 0], ["Esc", "no", &"no", 0]] as Array[Array], 30)
	else:
		_put(Vector2(LEFT, 980.0), "Comandi di prova", 30, GOLD)
		var rows: Array[Array] = []
		for k: int in state.trials.size():
			rows.append([state.trials[k][1], state.trials[k][2], &"trial", k])
		_keys(Vector2(LEFT, 1020.0), rows, 26)
		_keys(Vector2(LEFT, 1056.0), [["P", "chiudi", &"trials", 0]] as Array[Array], 26)
	_spot(Rect2(0.0, 930.0, 740.0, 150.0), &"", -1)
