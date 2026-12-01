class_name Hud
extends CanvasLayer
## HUD di gioco. Nella fase 1 mostra la barra del Focus e vela leggermente lo
## schermo mentre il Focus è attivo. Gira a tempo reale.

@onready var _bar: ProgressBar = %FocusBar
@onready var _value: Label = %FocusValue
@onready var _veil: ColorRect = %FocusVeil

# I segnali possono arrivare prima che l'HUD sia pronto: i valori si tengono
# qui e si mostrano appena possibile.
var _amount: float = 0.0
var _maximum: float = 1.0
var _active: bool = false


func _ready() -> void:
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


func _refresh() -> void:
	if not is_node_ready():
		return
	_bar.max_value = _maximum
	_bar.value = _amount
	_value.text = "FOCUS  %d" % int(_amount)
	_veil.visible = _active
