class_name Hud
extends CanvasLayer
## HUD di gioco: la barra del Focus, un velo sullo schermo mentre il Focus è
## aperto e una casella per ogni tecnica della squadra, con la sua ricarica.
## Gira a tempo reale.

@onready var _bar: ProgressBar = %FocusBar
@onready var _value: Label = %FocusValue
@onready var _veil: ColorRect = %FocusVeil
@onready var _slots: HBoxContainer = %TechniqueSlots
@onready var _clock: Label = %RunClock

# I segnali possono arrivare prima che l'HUD sia pronto: i valori si tengono
# qui e si mostrano appena possibile.
var _amount: float = 0.0
var _maximum: float = 1.0
var _active: bool = false
var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _queue: PackedInt32Array = PackedInt32Array()
var _run_elapsed: float = -1.0
var _run_duration: float = 0.0
var _cooldown_labels: Array[Label] = []


func _ready() -> void:
	_build_slots()
	_refresh()


## Da collegare al segnale focus_amount_changed del sistema Tempo.
func on_focus_amount_changed(amount: float, maximum: float) -> void:
	_amount = amount
	_maximum = maximum
	_refresh()


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	_active = active
	_refresh()


## Da collegare al segnale techniques_ready della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], _owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owners = owners
	if is_node_ready():
		_build_slots()
		_refresh()


## Da collegare al segnale technique_cooldowns_changed della squadra.
func on_technique_cooldowns_changed(remaining: PackedFloat32Array) -> void:
	_cooldowns = remaining
	_refresh()


## Da collegare al segnale run_clock_changed del sistema Run.
func on_run_clock_changed(elapsed: float, duration: float) -> void:
	_run_elapsed = elapsed
	_run_duration = duration
	_refresh()


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue = slots
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	_bar.max_value = _maximum
	_bar.value = _amount
	_value.text = "FOCUS  %d" % int(_amount)
	_veil.visible = _active
	_clock.visible = _run_elapsed >= 0.0
	if _run_elapsed >= 0.0:
		_clock.text = "%d:%02d / %d:%02d" % [int(_run_elapsed) / 60, int(_run_elapsed) % 60, int(_run_duration) / 60, int(_run_duration) % 60]
	for k: int in _cooldown_labels.size():
		var left: float = _cooldowns[k] if k < _cooldowns.size() else 0.0
		var label: Label = _cooldown_labels[k]
		var place: int = _queue.find(k)
		if place != -1:
			label.text = "in coda (%d)" % (place + 1)
			label.modulate = Color(0.6, 0.9, 1.0)
		else:
			label.text = "pronta" if left <= 0.0 else "%.1f s" % left
			label.modulate = Color(0.6, 1.0, 0.6) if left <= 0.0 else Color(1.0, 0.75, 0.4)


# Una casella per tecnica: nome del mostro, nome della tecnica, ricarica.
# Il bordo in alto ha il colore del tipo della tecnica.
func _build_slots() -> void:
	for child: Node in _slots.get_children():
		child.queue_free()
	_cooldown_labels.clear()
	for k: int in _techniques.size():
		var technique: TechniqueData = _techniques[k]
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.0, 0.0, 0.0, 0.6)
		style.border_color = technique.type.color
		style.border_width_top = 6
		style.set_content_margin_all(10.0)
		var panel: PanelContainer = PanelContainer.new()
		panel.add_theme_stylebox_override(&"panel", style)
		panel.custom_minimum_size = Vector2(170.0, 0.0)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box: VBoxContainer = VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(box)
		box.add_child(_make_label("[%d]  %s" % [k + 1, _owners[k].display_name], 16, Color(1.0, 1.0, 1.0, 0.65)))
		box.add_child(_make_label(technique.display_name, 22, Color.WHITE))
		var cooldown: Label = _make_label("pronta", 18, Color.WHITE)
		box.add_child(cooldown)
		_cooldown_labels.append(cooldown)
		_slots.add_child(panel)


func _make_label(text: String, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
