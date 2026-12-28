class_name DuelMeters
extends DuelHudPart
## In basso a destra: Focus, All-Out e i tasti che servono in questo momento.
## Mentre una mossa si gioca resta solo il tasto per andare più in fretta.


## Quanto manca al colpo della barra del Focus appena piena (1-0), e il battito
## dell'All-Out pronto.
var _kick: float = 0.0
var _beat: float = 0.0
var _was_full: bool = true


# L'anello da premere si legge anche quando il resto è via.
func gone() -> float:
	return 0.0 if state != null and state.ring >= 0 else super()


# Quando il domatore si concentra, della casella in basso a destra resta il Focus.
func _is_out() -> bool:
	return super() and not state.focus_stays


func refresh() -> void:
	super()
	var full: bool = state.focus >= state.focus_max
	if full and not _was_full:
		_kick = 1.0
	_was_full = full


func _live(delta: float) -> void:
	if state.ring >= 0 or state.is_playing():
		return
	if _kick > 0.0:
		_kick = maxf(_kick - delta / maxf(config.focus_kick_seconds, 0.01), 0.0)
		queue_redraw()
	if _is_calling() and config.all_out_beat > 0.0:
		_beat += delta * config.all_out_beat
		queue_redraw()


# L'All-Out si può lanciare proprio adesso.
func _is_calling() -> bool:
	return state.can_launch_all_out() and state.side == DuelSystem.Side.PLAYER and not state.ended


func _paint() -> void:
	if state.away and state.ring >= 0:
		_paint_guard()
		return
	# Durante l'allarme no: intervenire non costa niente, e l'All-Out lì non si usa.
	if not state.is_playing() and not state.alarm:
		if state.focus_stays:
			_lay(-position)
		_paint_focus()
		_lay(Vector2.ZERO)
		_paint_all_out()
	if state.side == DuelSystem.Side.BOSS and not state.ended and not state.in_scene and (state.ring >= 0 or not state.with_help):
		_paint_guard()
	# Durante l'allarme un po' più su: in fondo ci sono i denti.
	_paint_keys(config.help_corner - Vector2(0.0, config.alarm_keys_lift if state.alarm else 0.0), _keys(), 21)


## I tasti di adesso: [tasto, cosa fa].
func _keys() -> Array[Array]:
	if state.ended:
		return [["R", "ricomincia"], ["ESC", "esci"]]
	if state.is_playing():
		return [["INVIO", "tieni premuto: più veloce"], ["ESC", "esci"]]
	if state.side == DuelSystem.Side.BOSS and not state.helping:
		return [["ESC", "esci"]]
	var pick: String = "W / S + INVIO"
	var numbers: String = "1-%d" % maxi(state.names.size(), 1)
	if state.picks_who():
		return [["A / D", "chi agisce"], ["INVIO", "scegli l'ordine" if state.is_tamer_picked() else "scegli la mossa"], ["Q", "All-Out quando è carico"], ["ESC", "esci"]]
	if state.targeting:
		return [[pick, "oppure"], [numbers, "chi" if state.ordering else "su chi"], ["ESC", "indietro"]]
	if state.covering:
		return [[pick, "oppure"], ["1-%d" % (state.names.size() - 1), "chi coprire"], ["ESC", "indietro"]]
	if state.helping:
		var calls: Array[Array] = [["A / D", "chi interviene"], [pick, "oppure"], ["2-%d" % maxi(state.names.size(), 2), "con cosa"], ["1", "incassa"]]
		# Un mostro solo: non c'è nessun altro da chiamare.
		return calls.slice(1) if state.setup.fighters.size() == 1 else calls
	var keys: Array[Array] = [[pick, "oppure"], [numbers, ("chi entra" if state.asks_who_enters() else "che ordine") if state.ordering else "cosa fa"], ["Q", "All-Out quando è carico"], ["ESC", "indietro" if state.asks_who_enters() else "vedi tutti"]]
	keys.push_front(["A / D", "un altro"])
	return keys


func _paint_focus() -> void:
	var bar: Rect2 = config.focus_bar
	_title(bar.position + Vector2(4.0, -9.0), "Focus", 26, FOCUS, 0.0, INK)
	_small(Vector2(bar.end.x, bar.position.y - 9.0), "%d / %d" % [roundi(state.focus), roundi(state.focus_max)], 22, CREAM, 1.0, INK)
	# Appena piena dà un colpo: si gonfia, e un filo chiaro se ne va.
	var hit: float = _kick * _kick
	if hit > 0.0:
		_slab(bar.grow(3.0 + config.focus_kick * (1.0 - _kick) * 2.0), Color(FOCUS.lightened(0.5), 0.7 * _kick), 8.0)
	_bar(bar.grow_individual(0.0, config.focus_kick * hit * 0.6, 0.0, config.focus_kick * hit * 0.6), state.focus / state.focus_max, FOCUS.lerp(CREAM, hit))


func _paint_all_out() -> void:
	var rect: Rect2 = config.all_out_plate
	var ready: bool = state.can_launch_all_out()
	var share: float = clampf(state.charge / maxf(state.charge_max, 1.0), 0.0, 1.0)
	if ready:
		var pulse: float = pow(1.0 - fposmod(_beat, 1.0), 2.0) if _is_calling() else 0.0
		_slab(rect.grow(11.0 + config.all_out_swell * (1.0 - pulse)), Color(GOLD, 0.12 + 0.3 * pulse), 18.0)
		_slab(rect.grow(6.0 + 3.0 * pulse), Color(GOLD, 0.35 + 0.5 * pulse), 18.0)
	_slab(rect.grow(4.0), CREAM if ready else INK, 18.0)
	_slab(rect, Color(0.25, 0.2, 0.08), 18.0)
	_slab(Rect2(rect.position, Vector2(rect.size.x * share, rect.size.y)), Color(0.86, 0.64, 0.14), 18.0)
	if ready:
		_title(rect.get_center() + Vector2(0.0, -4.0), "Q: LANCIA", 26, CREAM, 0.5, INK)
		_title(rect.get_center() + Vector2(0.0, 22.0), "L'ALL-OUT", 26, CREAM, 0.5, INK)
	elif state.is_all_out_ready():
		# L'ordine di questo giro è già dato: l'All-Out aspetta.
		_title(rect.get_center() + Vector2(0.0, -4.0), "ALL-OUT PRONTO", 24, CREAM, 0.5, INK)
		_small(rect.get_center() + Vector2(0.0, 20.0), "al prossimo giro", 20, CREAM, 0.5, INK)
	else:
		_title(rect.position + Vector2(18.0, 38.0), "All-Out", 32, CREAM, 0.0, INK)
		_small(Vector2(rect.end.x - 14.0, rect.position.y + 37.0), "%d / %d" % [roundi(state.charge), roundi(state.charge_max)], 21, CREAM, 1.0, INK)


# I tasti della difesa, più grandi: con gli interventi solo quello dell'anello
# sul domatore, quando c'è.
func _paint_guard() -> void:
	var rows: Array[Array] = [["SPAZIO", "parata: stretta, ricarica il Focus", GOLD], ["D / SHIFT", "schivata: larga", SHIELD]]
	if state.ring >= 0:
		rows = [["SPAZIO", "quando l'anello si chiude", GOLD]]
	for k: int in rows.size():
		var y: float = config.guard_corner.y - 44.0 * (rows.size() - 1 - k)
		var words: float = ElectricUi.text_width(ElectricUi.small_font(), rows[k][1], 23, 0.5)
		var key: float = ElectricUi.text_width(ElectricUi.title_font(), rows[k][0], 32, 0.5)
		_slab(Rect2(config.guard_corner.x - words - key - 52.0, y - 31.0, words + key + 56.0, 40.0), Color(INK, 0.86), 12.0)
		_small(Vector2(config.guard_corner.x - 14.0, y - 2.0), rows[k][1], 23, CREAM, 1.0)
		_title(Vector2(config.guard_corner.x - words - 30.0, y), rows[k][0], 32, rows[k][2], 1.0)


# Una riga di tasti che finisce in corner: il tasto in giallo, cosa fa in bianco.
func _paint_keys(corner: Vector2, keys: Array[Array], text_size: int) -> void:
	var x: float = corner.x
	for k: int in range(keys.size() - 1, -1, -1):
		x -= _small(Vector2(x, corner.y), keys[k][1], text_size, CREAM, 1.0, INK) + 9.0
		x -= _title(Vector2(x, corner.y), keys[k][0], text_size + 3, GOLD, 1.0, INK) + 24.0


func area() -> Rect2:
	if state.alarm:
		return super()
	return config.focus_bar.merge(config.all_out_plate).grow_individual(4.0, 0.0, 4.0, 4.0)
