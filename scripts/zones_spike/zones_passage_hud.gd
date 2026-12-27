class_name ZonesPassageHud
extends Node
## Le scritte dei passaggi "Vai tu!": alla zona del tasto manda chi va, o perché non va
## nessuno; sotto il radar, fra quanto torna chi è via. Simbolo, nome e premio li dice
## ZonesErrandHud. Non disegna niente.

## Per le zone dello schermo di gioco (Hud).
signal message_told(zone: HudMessage.Zone, source: StringName, message: HudMessage)

@export var config: ZonesConfig

var _errand: ZonesErrandData
var _prompt: String = ""
var _can: bool = false
var _called: String = ""
var _left: float = 0.0
var _charging: bool = false


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


func on_prompt_changed(errand: int, text: String, can: bool) -> void:
	_errand = config.errands[errand] if errand >= 0 else null
	_prompt = text
	_can = can
	_tell_prompt()


func on_trip_left(called: String, seconds: float) -> void:
	_called = called
	_left = seconds
	var message: HudMessage = null
	if _left > 0.0:
		message = HudMessage.say(back_line(), "", HudPiece.GOLD)
		message.share = _left / config.passage_seconds
	message_told.emit(HudMessage.Zone.CONDITION, &"trip", message)


## Da ZonesEvents: durante la grande carica non si manda nessuno.
func on_charge_changed(active: bool) -> void:
	_charging = active
	_tell_prompt()


## Per le prove.
func prompt_line() -> String:
	return _prompt


func more_line() -> String:
	return "" if _prompt.is_empty() else _more()


func back_line() -> String:
	return "%s torna fra %d s" % [_called, ceili(_left)] if _left > 0.0 else ""


func _tell_prompt() -> void:
	var message: HudMessage = null
	if not _prompt.is_empty() and not _charging:
		message = HudMessage.say(_prompt, _more(), _errand.shade())
		message.key = "E" if _can else ""
	message_told.emit(HudMessage.Zone.PROMPT, &"passage", message)


# Sotto: cosa c'è dentro; se non può andare nessuno, chi servirebbe.
func _more() -> String:
	return "%s: %s" % [_errand.title(), _errand.gift().to_lower()] if _can else _errand.passage.who
