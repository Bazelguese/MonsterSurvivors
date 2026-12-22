extends CanvasLayer
## PROVA DA BUTTARE: la spiegazione all'inizio della demo dei colpi legati. Il
## gioco è fermo finché non si preme Invio, Spazio o si fa clic.

signal closed

## Già letta: ricominciando con R non torna.
static var seen: bool = false

const GOLD: Color = Color(1.0, 0.86, 0.35)
const LINES: Array = [
	["1", "Aspetta che si avvicini un gruppo di nemici, poi premi SPAZIO per aprire il Focus."],
	["2", "Metti in coda una mossa LARGA sul gruppo: i nemici presi restano legati da fili gialli."],
	["3", "Metti in coda una mossa che tocchi anche solo UNO dei legati: arriva a tutti."],
	["4", "SPAZIO per lanciare. L'ordine conta: ogni mossa ha un carattere che vale se è la prima, l'ultima..."],
	["G", "Fuori dal Focus: cambia caratteri e gemme, o spegni i fili per confrontare col Focus di oggi."],
]


func _ready() -> void:
	seen = true
	layer = 119
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.88)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.theme = ElectricUi.theme()
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	center.add_child(column)
	column.add_child(_label("DEMO: I COLPI LEGATI", 64, Color.WHITE, true))
	for line: Array in LINES:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 24)
		var number: Label = _label(line[0], 40, GOLD, true)
		number.custom_minimum_size.x = 44.0
		row.add_child(number)
		row.add_child(_label(line[1], 27, Color.WHITE, false))
		column.add_child(row)
	column.add_child(_label("Qui il Focus si riempie da solo. INVIO per cominciare.", 30, GOLD, true))


func _label(text: String, size: int, color: Color, title: bool) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ElectricUi.dress_label(label, size, color, title)
	return label


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"focus") or event.is_action_pressed(&"focus_confirm") or event.is_action_pressed(&"ui_cancel"):
		closed.emit()
		queue_free()
