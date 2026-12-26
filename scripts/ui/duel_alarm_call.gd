class_name DuelAlarmCall
extends DuelHudPart
## Sopra il menu, quando il boss attacca: la domanda a cui si risponde
## (docs/PIANO_ALLARME.md).

const CALL: String = "CHI LO FERMA?"

## Il ventaglio su cui sta.
var fan: DuelFan


func wanted() -> bool:
	return state.alarm and state.helping and not state.ended


func _open_time() -> float:
	return config.alarm_in_seconds


func _paint() -> void:
	# Entra da destra; resta dov'è quando si cambia mostro.
	_lay(Vector2(config.fan_room.position.x + 12.0 + (1.0 - _open) * 160.0, fan.top() - config.alarm_call_gap), config.alarm_turn * 0.6)
	_title(Vector2.ZERO, CALL, config.alarm_call_size, GOLD, 0.0, INK)
