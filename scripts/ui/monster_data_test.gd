extends Control
## Scena di prova del passo 14: le 8 linee coi loro 3 stadi, statistiche,
## crescita, evoluzione e passive, lette dai file di data/monsters/.
## All'avvio controlla che ogni linea sia completa e scrive il risultato
## nel pannello Output ("Dati dei mostri: tutto a posto" oppure gli errori).

const ZONE_NAMES: PackedStringArray = ["Attorno", "Campo", "Perimetro"]
const STAT_NAMES: PackedStringArray = ["Potenza", "Vel. d'attacco", "Ricarica", "Area", "Portata", "Vel. di movimento"]
const FEAT_NAMES: PackedStringArray = ["", "colpo finale a un élite", "nemici sconfitti con una tecnica", "nemici risucchiati", "batterie piene", "nemici terrorizzati", "nemici corrotti sconfitti"]
const PORTRAIT: float = 72.0

## Le 8 linee da mostrare, nell'ordine degli elementi.
@export var monsters: Array[MonsterData] = []

@onready var _list: VBoxContainer = %List


func _ready() -> void:
	var problems: PackedStringArray = PackedStringArray()
	for data: MonsterData in monsters:
		problems.append_array(_check(data))
		_list.add_child(_row(data))
	if problems.is_empty():
		print("Dati dei mostri: tutto a posto (%d linee)." % monsters.size())
	else:
		for problem: String in problems:
			push_error(problem)


func _check(data: MonsterData) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var who: String = data.resource_path.get_file()
	if data.primary_type == null:
		out.append("%s: manca l'elemento." % who)
	if data.stages.size() != 3:
		out.append("%s: gli stadi sono %d invece di 3." % [who, data.stages.size()])
	for k in data.stages.size():
		var stage: StageData = data.stages[k]
		if stage.display_name.is_empty() or stage.sprite == null:
			out.append("%s, stadio %d: mancano nome o sprite." % [who, k + 1])
		if stage.passives.size() != 2:
			out.append("%s, stadio %d: le passive sono %d invece di 2." % [who, k + 1, stage.passives.size()])
		if (k == 0) != (stage.evolution == StageData.Evolution.NONE):
			out.append("%s, stadio %d: evoluzione mancante o di troppo." % [who, k + 1])
	return out


func _row(data: MonsterData) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var info: VBoxContainer = VBoxContainer.new()
	info.custom_minimum_size.x = 330.0
	var color: Color = data.primary_type.color if data.primary_type != null else Color.WHITE
	info.add_child(_label("%s  ·  %s" % [data.primary_type.display_name if data.primary_type != null else "?", data.role], 18, color))
	info.add_child(_label("Zona: %s" % ZONE_NAMES[data.zone], 14, Color(1, 1, 1, 0.8)))
	var stats: PackedStringArray = PackedStringArray()
	for s in STAT_NAMES.size():
		stats.append("%s %d" % [STAT_NAMES[s], data.stat_value(s as MonsterData.Stat)])
	info.add_child(_label(" · ".join(stats), 13, Color(1, 1, 1, 0.8)))
	info.add_child(_label("Cresce in: %s e %s" % [STAT_NAMES[data.growth_main_a], STAT_NAMES[data.growth_main_b]], 13, Color(1, 1, 1, 0.8)))
	row.add_child(info)
	for k in data.stages.size():
		row.add_child(_stage_box(data.stages[k], k))
	return row


func _stage_box(stage: StageData, index: int) -> Control:
	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size.x = 250.0
	if stage.sprite != null:
		var picture: TextureRect = TextureRect.new()
		picture.texture = stage.sprite
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		# Più grande a ogni stadio, in proporzione alla grandezza nel gioco.
		picture.custom_minimum_size = Vector2.ONE * PORTRAIT * stage.sprite_size / 1.6
		box.add_child(picture)
	box.add_child(_label("%d. %s" % [index + 1, stage.display_name], 18, Color.WHITE))
	box.add_child(_label(_evolution_text(stage), 12, Color(1, 0.9, 0.6)))
	for passive: PassiveData in stage.passives:
		box.add_child(_label("• " + passive.display_name, 12, Color(1, 1, 1, 0.75)))
	return box


func _evolution_text(stage: StageData) -> String:
	var fallback: String = "" if stage.fallback_level <= 0 else ", o al livello %d" % stage.fallback_level
	match stage.evolution:
		StageData.Evolution.LEVEL:
			return "Evolve al livello %d" % stage.evolution_level
		StageData.Evolution.FEAT:
			return "Evolve: %d %s%s" % [stage.evolution_count, FEAT_NAMES[stage.evolution_feat], fallback]
		StageData.Evolution.ITEMS:
			return "Evolve: %d %s%s" % [stage.evolution_count, stage.item_name, fallback]
		StageData.Evolution.ALL_OUT_AFTER_LEVEL:
			return "Evolve al primo All-Out dopo il livello %d" % stage.evolution_level
		_:
			return "Stadio di partenza"


func _label(text: String, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
