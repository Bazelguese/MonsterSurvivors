class_name DuelHud
extends Control
## L'interfaccia del duello col boss (docs/PIANO_BOSS.md): barre, lista delle
## voci del mostro di turno, nome dell'attacco del boss, scritte degli esiti.
## Legge i tasti e li manda al duello con i segnali; non decide niente.
## Passo D1: grafica minima, con gli ornamenti di OrnateUi.

## La voce scelta per il mostro di turno (0 = attacco base).
signal action_chosen(choice: int)
signal parry_pressed
signal dodge_pressed
signal restart_requested

const PICK_ACTIONS: PackedStringArray = ["pick_1", "pick_2", "pick_3", "pick_4", "pick_5"]
const MARGIN: float = 40.0
const BOSS_PANEL: Rect2 = Rect2(460.0, 24.0, 1000.0, 104.0)
const LIST_WIDTH: float = 760.0
const ROW_HEIGHT: float = 50.0
const LIST_HEADER: float = 56.0
const STATUS_SIZE: Vector2 = Vector2(520.0, 150.0)
const BAR_HEIGHT: float = 22.0
## Dove compaiono le scritte: sul boss e sul domatore (frazioni dello schermo).
const BOSS_POPUP: Vector2 = Vector2(0.7, 0.27)
const TAMER_POPUP: Vector2 = Vector2(0.2, 0.36)
const POPUP_SECONDS: float = 1.1
const POPUP_RISE: float = 70.0
const HP_COLOR: Color = Color(0.85, 0.25, 0.25)
const TAMER_HP_COLOR: Color = Color(0.35, 0.8, 0.45)
const FOCUS_COLOR: Color = Color(0.4, 0.7, 1.0)
const WEAK_COLOR: Color = Color(1.0, 0.85, 0.3)
const RESIST_COLOR: Color = Color(0.6, 0.62, 0.7)
const PARRY_COLOR: Color = Color(1.0, 0.85, 0.3)
const TAKEN_COLOR: Color = Color(1.0, 0.35, 0.3)
const DISABLED: Color = Color(0.5, 0.5, 0.55)

var _boss: BossData
var _setup: DuelSetup
var _boss_hp: int = 0
var _boss_max_hp: int = 1
var _tamer_hp: int = 0
var _tamer_max_hp: int = 1
var _focus: float = 0.0
var _focus_max: float = 1.0
var _side: int = DuelSystem.Side.PLAYER
var _round: int = 1
## Le voci del mostro di turno (vuote mentre agisce o tocca al boss).
var _fighter: int = -1
var _names: PackedStringArray = PackedStringArray()
var _elements: Array[TypeData] = []
var _costs: PackedFloat32Array = PackedFloat32Array()
var _damages: PackedInt32Array = PackedInt32Array()
var _matchups: PackedInt32Array = PackedInt32Array()
var _affordable: PackedByteArray = PackedByteArray()
var _cursor: int = 0
var _attack_name: String = ""
var _ended: bool = false
var _won: bool = false
## Le scritte che salgono e svaniscono: {text, color, at, age, size}.
var _popups: Array[Dictionary] = []


func _process(delta: float) -> void:
	if _popups.is_empty():
		return
	for popup: Dictionary in _popups:
		popup["age"] += delta
	_popups = _popups.filter(func(popup: Dictionary) -> bool: return popup["age"] < POPUP_SECONDS)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"restart_run"):
		restart_requested.emit()
		return
	if _ended:
		return
	if event.is_action_pressed(&"duel_parry"):
		parry_pressed.emit()
		return
	if event.is_action_pressed(&"duel_dodge"):
		dodge_pressed.emit()
		return
	if _names.is_empty():
		return
	for pick: int in PICK_ACTIONS.size():
		if event.is_action_pressed(PICK_ACTIONS[pick]):
			if pick < _names.size():
				_cursor = pick
				action_chosen.emit(pick)
			return
	if event.is_action_pressed(&"move_up"):
		_cursor = posmod(_cursor - 1, _names.size())
		queue_redraw()
	elif event.is_action_pressed(&"move_down"):
		_cursor = posmod(_cursor + 1, _names.size())
		queue_redraw()
	elif event.is_action_pressed(&"focus_accept"):
		action_chosen.emit(_cursor)


func on_duel_started(setup: DuelSetup, boss: BossData) -> void:
	_setup = setup
	_boss = boss
	_ended = false
	_fighter = -1
	_names = PackedStringArray()
	_attack_name = ""
	_popups.clear()
	queue_redraw()


func on_turn_changed(side: int, round: int) -> void:
	_side = side
	_round = round
	if side == DuelSystem.Side.PLAYER:
		_attack_name = ""
	queue_redraw()


func on_choices_offered(fighter: int, names: PackedStringArray, elements: Array[TypeData], costs: PackedFloat32Array, damages: PackedInt32Array, matchups: PackedInt32Array, affordable: PackedByteArray) -> void:
	_fighter = fighter
	_names = names
	_elements = elements
	_costs = costs
	_damages = damages
	_matchups = matchups
	_affordable = affordable
	# Il cursore parte dalla prima mossa che ci si può permettere.
	_cursor = 1 if affordable.size() > 1 and affordable[1] == 1 else 0
	queue_redraw()


func on_action_resolved(_fighter_index: int, _choice: int, element: TypeData, damage: int, matchup: int) -> void:
	# La lista sparisce finché l'azione non è finita.
	_names = PackedStringArray()
	var color: Color = element.color if element != null else OrnateUi.TEXT
	_add_popup(str(damage), color, BOSS_POPUP, 64)
	if matchup > 0:
		_add_popup("DEBOLE!", WEAK_COLOR, BOSS_POPUP + Vector2(0.0, -0.07), 40)
	elif matchup < 0:
		_add_popup("resiste", RESIST_COLOR, BOSS_POPUP + Vector2(0.0, -0.07), 34)
	queue_redraw()


func on_boss_hp_changed(hp: int, max_hp: int) -> void:
	_boss_hp = hp
	_boss_max_hp = maxi(max_hp, 1)
	queue_redraw()


func on_tamer_hp_changed(hp: int, max_hp: int) -> void:
	_tamer_hp = hp
	_tamer_max_hp = maxi(max_hp, 1)
	queue_redraw()


func on_focus_changed(focus: float, maximum: float) -> void:
	_focus = focus
	_focus_max = maxf(maximum, 1.0)
	queue_redraw()


func on_boss_attack_started(attack: BossAttackData, _index: int) -> void:
	_attack_name = attack.display_name
	queue_redraw()


func on_hit_wasted(_hit: int) -> void:
	_add_popup("fuori tempo", RESIST_COLOR, TAMER_POPUP, 32)


func on_hit_resolved(_hit: int, result: int, damage: int) -> void:
	match result:
		DuelSystem.Defense.PARRIED:
			_add_popup("PARATA!", PARRY_COLOR, TAMER_POPUP, 48)
		DuelSystem.Defense.DODGED:
			_add_popup("SCHIVATA", OrnateUi.TEXT, TAMER_POPUP, 40)
		_:
			_add_popup("-%d" % damage, TAKEN_COLOR, TAMER_POPUP, 56)


func on_duel_ended(won: bool) -> void:
	_ended = true
	_won = won
	_names = PackedStringArray()
	queue_redraw()


func _add_popup(value: String, color: Color, at: Vector2, font_size: int) -> void:
	_popups.append({"text": value, "color": color, "at": at, "age": 0.0, "size": font_size})
	queue_redraw()


func _draw() -> void:
	if _boss == null:
		return
	var font: Font = ThemeDB.fallback_font
	_draw_boss(font)
	_draw_status(font)
	_draw_banner(font)
	if not _names.is_empty():
		_draw_list(font)
	_draw_help(font)
	for popup: Dictionary in _popups:
		var share: float = popup["age"] / POPUP_SECONDS
		var at: Vector2 = (popup["at"] as Vector2) * size + Vector2(-300.0, -POPUP_RISE * share)
		var color: Color = Color(popup["color"] as Color, 1.0 - share * share)
		OrnateUi.text(self, font, at, popup["text"], HORIZONTAL_ALIGNMENT_CENTER, 600.0, popup["size"], color)
	if _ended:
		_draw_end(font)


func _draw_bar(rect: Rect2, share: float, color: Color) -> void:
	draw_rect(rect, Color(0.0, 0.0, 0.0, 0.6))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(share, 0.0, 1.0), rect.size.y)), color)
	draw_rect(rect, OrnateUi.GOLD_DIM, false, 1.0)


func _draw_boss(font: Font) -> void:
	var accent: Color = _boss.types[0].color if not _boss.types.is_empty() else OrnateUi.GOLD
	OrnateUi.panel(self, BOSS_PANEL, accent)
	var at: Vector2 = BOSS_PANEL.position + Vector2(24.0, 40.0)
	OrnateUi.text(self, font, at, _boss.display_name, HORIZONTAL_ALIGNMENT_LEFT, 460.0, 30, OrnateUi.TEXT)
	# Gli elementi del boss, a destra del nome.
	var chip: Vector2 = BOSS_PANEL.position + Vector2(520.0, 30.0)
	for type: TypeData in _boss.types:
		OrnateUi.diamond(self, chip, 9.0, type.color)
		OrnateUi.text(self, font, chip + Vector2(18.0, 8.0), type.display_name, HORIZONTAL_ALIGNMENT_LEFT, 200.0, 22, type.color)
		chip.x += 210.0
	var bar: Rect2 = Rect2(BOSS_PANEL.position + Vector2(24.0, 60.0), Vector2(BOSS_PANEL.size.x - 48.0, BAR_HEIGHT))
	_draw_bar(bar, float(_boss_hp) / _boss_max_hp, HP_COLOR)
	OrnateUi.text(self, font, bar.position + Vector2(0.0, 18.0), "%d / %d" % [_boss_hp, _boss_max_hp], HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 18, OrnateUi.TEXT)


func _draw_status(font: Font) -> void:
	var rect: Rect2 = Rect2(size - STATUS_SIZE - Vector2(MARGIN, MARGIN + 50.0), STATUS_SIZE)
	OrnateUi.panel(self, rect, FOCUS_COLOR)
	var left: float = rect.position.x + 24.0
	var bar_left: float = left + 130.0
	var bar_width: float = rect.size.x - 24.0 - 130.0 - 24.0
	OrnateUi.text(self, font, Vector2(left, rect.position.y + 52.0), "Domatore", HORIZONTAL_ALIGNMENT_LEFT, 130.0, 22, OrnateUi.TEXT)
	var hp_bar: Rect2 = Rect2(Vector2(bar_left, rect.position.y + 34.0), Vector2(bar_width, BAR_HEIGHT))
	_draw_bar(hp_bar, float(_tamer_hp) / _tamer_max_hp, TAMER_HP_COLOR)
	OrnateUi.text(self, font, hp_bar.position + Vector2(0.0, 18.0), "%d / %d" % [_tamer_hp, _tamer_max_hp], HORIZONTAL_ALIGNMENT_CENTER, bar_width, 18, OrnateUi.TEXT)
	OrnateUi.text(self, font, Vector2(left, rect.position.y + 106.0), "Focus", HORIZONTAL_ALIGNMENT_LEFT, 130.0, 22, OrnateUi.TEXT)
	var focus_bar: Rect2 = Rect2(Vector2(bar_left, rect.position.y + 88.0), Vector2(bar_width, BAR_HEIGHT))
	_draw_bar(focus_bar, _focus / _focus_max, FOCUS_COLOR)
	OrnateUi.text(self, font, focus_bar.position + Vector2(0.0, 18.0), "%d / %d" % [roundi(_focus), roundi(_focus_max)], HORIZONTAL_ALIGNMENT_CENTER, bar_width, 18, OrnateUi.TEXT)


# Sotto la barra del boss: di chi è il turno, o il nome dell'attacco.
func _draw_banner(font: Font) -> void:
	if _ended:
		return
	var at: Vector2 = Vector2(0.0, BOSS_PANEL.end.y + 56.0)
	if _side == DuelSystem.Side.BOSS:
		OrnateUi.text(self, font, at, _attack_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 44, TAKEN_COLOR)
	else:
		OrnateUi.text(self, font, at, "Giro %d — tocca a te" % _round, HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, OrnateUi.GOLD)
	OrnateUi.rule(self, Vector2(size.x * 0.5, at.y + 16.0), 260.0, OrnateUi.GOLD_DIM)


func _draw_list(font: Font) -> void:
	var height: float = LIST_HEADER + ROW_HEIGHT * _names.size() + 16.0
	var rect: Rect2 = Rect2(Vector2(MARGIN, size.y - MARGIN - 50.0 - height), Vector2(LIST_WIDTH, height))
	var accent: Color = _elements[0].color if not _elements.is_empty() and _elements[0] != null else OrnateUi.GOLD
	OrnateUi.panel(self, rect, accent)
	OrnateUi.text(self, font, rect.position + Vector2(24.0, 38.0), _fighter_name(), HORIZONTAL_ALIGNMENT_LEFT, LIST_WIDTH - 48.0, 28, OrnateUi.GOLD)
	for row: int in _names.size():
		var top: float = rect.position.y + LIST_HEADER + ROW_HEIGHT * row
		var usable: bool = _affordable[row] == 1
		if row == _cursor:
			draw_rect(Rect2(rect.position.x + 8.0, top, LIST_WIDTH - 16.0, ROW_HEIGHT - 4.0), Color(OrnateUi.GOLD, 0.18))
			OrnateUi.diamond(self, Vector2(rect.position.x + 22.0, top + ROW_HEIGHT * 0.5 - 2.0), 6.0, OrnateUi.GOLD)
		var text_color: Color = OrnateUi.TEXT if usable else DISABLED
		var element: TypeData = _elements[row]
		var element_color: Color = element.color if element != null and usable else DISABLED
		var baseline: float = top + 32.0
		var x: float = rect.position.x + 40.0
		OrnateUi.text(self, font, Vector2(x, baseline), str(row + 1), HORIZONTAL_ALIGNMENT_LEFT, 30.0, 22, OrnateUi.GOLD_DIM)
		OrnateUi.text(self, font, Vector2(x + 34.0, baseline), _names[row], HORIZONTAL_ALIGNMENT_LEFT, 230.0, OrnateUi.fit_size(font, _names[row], 24, 230.0), text_color)
		OrnateUi.text(self, font, Vector2(x + 274.0, baseline), element.display_name if element != null else "", HORIZONTAL_ALIGNMENT_LEFT, 130.0, 20, element_color)
		OrnateUi.text(self, font, Vector2(x + 404.0, baseline), "danno %d" % _damages[row], HORIZONTAL_ALIGNMENT_LEFT, 120.0, 20, text_color)
		var cost: String = "gratis" if _costs[row] <= 0.0 else "%d Focus" % roundi(_costs[row])
		OrnateUi.text(self, font, Vector2(x + 520.0, baseline), cost, HORIZONTAL_ALIGNMENT_LEFT, 100.0, 20, FOCUS_COLOR if usable else DISABLED)
		if _matchups[row] > 0:
			OrnateUi.text(self, font, Vector2(x + 620.0, baseline), "DEBOLE!", HORIZONTAL_ALIGNMENT_LEFT, 100.0, 20, WEAK_COLOR)
		elif _matchups[row] < 0:
			OrnateUi.text(self, font, Vector2(x + 620.0, baseline), "resiste", HORIZONTAL_ALIGNMENT_LEFT, 100.0, 20, RESIST_COLOR)


func _fighter_name() -> String:
	if _setup == null or _fighter < 0 or _fighter >= _setup.fighters.size():
		return ""
	var fighter: DuelFighter = _setup.fighters[_fighter]
	return fighter.monster.name_at(fighter.stage - 1)


func _draw_help(font: Font) -> void:
	var help: String = "R: ricomincia"
	if not _ended:
		if _side == DuelSystem.Side.BOSS:
			help = "SPAZIO: parata (stretta, ricarica il Focus)   ·   D o SHIFT: schivata (larga)"
		else:
			help = "W / S + INVIO oppure 1-5: scegli cosa fa il mostro"
	OrnateUi.text(self, font, Vector2(0.0, size.y - 34.0), help, HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, OrnateUi.TEXT)


func _draw_end(font: Font) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.45))
	var title: String = "VITTORIA" if _won else "SCONFITTA"
	var color: Color = OrnateUi.GOLD if _won else TAKEN_COLOR
	OrnateUi.text(self, font, Vector2(0.0, size.y * 0.48), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 110, color)
	OrnateUi.rule(self, Vector2(size.x * 0.5, size.y * 0.52), 320.0, color)
	OrnateUi.text(self, font, Vector2(0.0, size.y * 0.58), "R per ricominciare", HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, OrnateUi.TEXT)
