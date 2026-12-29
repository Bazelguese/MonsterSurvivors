class_name DuelBossChips
extends DuelHudPart
## I foglietti accanto al boss: l'attacco speciale in arrivo, come
## l'hanno lasciato i mostri che hanno preparato, il suo segno e i suoi stati, poi quello che lo
## aspetta in campo (trappole, mosse che restano, creature). Se sono tanti si
## rimpiccioliscono, non spariscono.

const LARGEST: int = 21
const SMALLEST: int = 15
const PAD: float = 24.0
const GAP: float = 8.0


func wanted() -> bool:
	return not state.is_playing() and not state.ended


func _paint() -> void:
	var chips: Array[Dictionary] = []
	if not state.special_name.is_empty():
		chips.append({"text": "TIENE IL DOMATORE" if state.special_captures else "SI CARICA: %s" % state.special_name, "color": WARM})
		chips.append({"text": "poi morde · atterralo e lo lascia" if state.special_captures else "sul domatore · atterralo e lo perde", "color": WARM})
	for text: String in state.rule_notes:
		chips.append({"text": text, "color": ElectricUi.vivid(state.riddle.color if state.riddle != null else state.boss.types[0].color), "alone": true})
	# L'enigma della sfinge: con due risposte, la seconda comincia con "oppure".
	for who: int in state.asks:
		for k: int in state.asks[who].size():
			var ask: RiddleAsk = state.asks[who][k]
			chips.append({"text": "%s: %s · +%d" % ["oppure" if k > 0 else "Domanda", ask.short_text(), ask.seals], "color": ElectricUi.vivid(ask.element.color if ask.element != null else state.fighter_color(who)), "alone": true})
	# Come l'hanno lasciato i mostri che hanno preparato: serve a chi chiude.
	for opening: DuelOpeningData in state.boss_openings():
		chips.append({"text": "%s, per %s" % [opening.display_name, "il tuo turno" if state.side == DuelSystem.Side.BOSS else "questo giro"], "color": opening.color})
	for text: String in state.boss_notes():
		var marked: bool = state.mark != null and text.begins_with("segno")
		chips.append({"text": text, "color": ElectricUi.vivid(state.mark.color) if marked else GOLD})
	if not state.waiting.is_empty():
		chips.append({"text": "in campo", "color": Color.TRANSPARENT})
		for text: String in state.waiting:
			chips.append({"text": text, "color": SHIELD})
	if chips.is_empty():
		return
	var text_size: int = LARGEST
	while text_size > SMALLEST and _arrange(chips, text_size) > config.chips_bottom:
		text_size -= 1
	_arrange(chips, text_size)
	var font: Font = ElectricUi.small_font()
	for chip: Dictionary in chips:
		var rect: Rect2 = chip["rect"]
		var color: Color = chip["color"]
		var fitted: int = ElectricUi.fit(font, chip["text"], text_size, rect.size.x - PAD, 0.5, SMALLEST)
		if color.a > 0.0:
			_slab(rect, Color(INK, 0.86), 8.0)
			_slab(Rect2(rect.position, Vector2(6.0, rect.size.y)), color, 8.0)
			_small(rect.position + Vector2(PAD * 0.66, rect.size.y * 0.5 + fitted * 0.36), chip["text"], fitted, CREAM)
		else:
			_small(Vector2(rect.end.x - 6.0, rect.end.y - 5.0), chip["text"], fitted, SHIELD, 1.0, INK)


# Mette i foglietti in righe allineate a destra, più d'uno per riga se ci
# stanno. Torna fin dove arriva.
func _arrange(chips: Array[Dictionary], text_size: int) -> float:
	var height: float = text_size + 11.0
	var y: float = config.chips_corner.y
	var x: float = config.chips_corner.x
	var left: float = config.chips_corner.x - config.chips_width
	for chip: Dictionary in chips:
		var title: bool = (chip["color"] as Color).a <= 0.0
		var width: float = minf(ElectricUi.text_width(ElectricUi.small_font(), chip["text"], text_size, 0.5) + PAD, config.chips_width)
		# "in campo" e la regola del boss stanno ognuno su una riga sua.
		var alone: bool = title or chip.get("alone", false)
		if x < config.chips_corner.x and (alone or x - width < left):
			x = config.chips_corner.x
			y += height + 5.0
		chip["rect"] = Rect2(x - width, y, width, height)
		x -= width + GAP
		if alone:
			x = config.chips_corner.x
			y += height + 5.0
	return y + (height if x < config.chips_corner.x else 0.0)
