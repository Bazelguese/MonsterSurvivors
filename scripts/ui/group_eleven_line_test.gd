class_name GroupElevenLineTest
extends GroupTenLineTest
## Quello che hanno in comune le quattro prove dell'undicesimo gruppo (megattera, granchio scultore, ratto canguro,
## serpente delle correnti): rimettere tutto fermo fra una parte e l'altra.


func _calm() -> void:
	_horde._tides.clear()
	_horde._castles.clear()
	_horde._pearls.clear()
	_horde._hopper.clear()
	_squad._hopper.reset()
	_squad._pearl.reset()
	_squad._castle.reset()
	_combat._sand_lines.clear()
	_combat.sand_lines_changed.emit([] as Array[SandLine])
	await super._calm()


## La frase della mossa name del mostro monster, nella mira, com'è adesso.
func _promise(name: String, at: Vector2, monster: int = SELF) -> LaunchForecast:
	var found: Array[LaunchForecast] = []
	var listen: Callable = func(moves: Array[TechniqueData], _gems: Array[MoveGemData], _aims: PackedVector2Array) -> void: found.append(moves[-1].forecast)
	_squad.link_forecast_changed.connect(listen)
	_squad.on_link_forecast_requested(_slot(monster, name), at, at)
	_squad.link_forecast_changed.disconnect(listen)
	return found[-1] if not found.is_empty() else null
