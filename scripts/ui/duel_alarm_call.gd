class_name DuelAlarmCall
extends DuelHudPart
## Sopra il menu, quando il boss attacca: la domanda a cui si risponde
## (docs/PIANO_ALLARME.md).

const CALL: String = "CHI LO FERMA?"
## Al buio, scelta la mossa.
const COVER: String = "CHI COPRI?"

## Il ventaglio su cui sta.
var fan: DuelFan


func wanted() -> bool:
	return state.alarm and state.helping and not state.ended


func _open_time() -> float:
	return config.alarm_in_seconds


func _paint() -> void:
	# Entra da destra; resta dov'è quando si cambia mostro.
	_lay(Vector2(config.fan_room.position.x + 12.0 + (1.0 - _open) * 160.0, fan.top() - config.alarm_call_gap), config.alarm_turn * 0.6)
	var wide: float = _title(Vector2.ZERO, COVER if state.covering else CALL, config.alarm_call_size, GOLD, 0.0, INK)
	# Quando i colpi vanno su più d'uno: per chi vale l'aiuto.
	if not state.help_reach().is_empty():
		_small(Vector2(wide + 14.0, 0.0), state.help_reach(), 22, CREAM, 0.0, INK)
