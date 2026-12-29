class_name RiddleHud
extends Node
## Dice all'Hud cosa chiede la sfinge (docs/DESIGN.md, "La sfinge"): un avviso col suo muso e
## il tempo che resta; risolto, quanti sigilli ha preso. Solo segnali.

signal message_told(zone: HudMessage.Zone, source: StringName, message: HudMessage)

const SOURCE: StringName = &"riddle"
const COLOR: Color = Color(0.94, 0.72, 0.36)

var _names: PackedStringArray = PackedStringArray()
var _asking: Dictionary[int, bool] = {}


## Dalla squadra.
func on_names_changed(names: PackedStringArray) -> void:
	_names = names


## Dalla squadra: asks vuoto = non chiede più niente.
func on_riddles_changed(monster: int, asks: Array[RiddleAsk], left: float, total: float) -> void:
	var source: StringName = StringName("%s%d" % [SOURCE, monster])
	if asks.is_empty():
		if _asking.erase(monster):
			message_told.emit(HudMessage.Zone.NOTICE, source, null)
		return
	_asking[monster] = true
	message_told.emit(HudMessage.Zone.NOTICE, source, message_of(monster, asks, left, total))


func message_of(monster: int, asks: Array[RiddleAsk], left: float, total: float) -> HudMessage:
	var first: RiddleAsk = asks[0]
	var message: HudMessage = HudMessage.say(first.text(), "%s: %s" % [_name_of(monster), first.prize()], COLOR)
	if first.progress() != "":
		message.line += " · " + first.progress()
	for other: RiddleAsk in asks.slice(1):
		message.more.append("oppure: %s, %s%s" % [other.short_text(), other.prize(), " · " + other.progress() if other.progress() != "" else ""])
	message.speaker = monster
	message.share = left / maxf(total, 0.1)
	message.seconds = ceilf(left)
	return message


func on_riddle_solved(monster: int, seals: int) -> void:
	var message: HudMessage = HudMessage.say("Risposta giusta", "%s: +%d %s" % [_name_of(monster), seals, "sigillo" if seals == 1 else "sigilli"], COLOR)
	message.speaker = monster
	message.first = true
	message_told.emit(HudMessage.Zone.NOTICE, &"", message)


func _name_of(monster: int) -> String:
	return _names[monster] if monster < _names.size() else "La sfinge"
