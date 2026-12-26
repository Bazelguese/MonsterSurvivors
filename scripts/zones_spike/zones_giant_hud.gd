class_name ZonesGiantHud
extends CanvasLayer
## La barra del gigante (docs/PIANO_TANA.md): al centro dello schermo manda il nome e le tacche
## di Squilibrio, fra gli avvisi cosa fare adesso (un pericolo, mentre sta per colpire). Le
## tacche restano anche nel Focus, perché è lì che serve sapere quante ne mancano: quelle, e i
## numeri sulla zampa, si disegnano qui. I conti sono di ZonesGiant.

## Per le zone dello schermo di gioco (Hud).
signal message_told(zone: HudMessage.Zone, source: StringName, message: HudMessage)

@export var config: ZonesConfig
@export var terrain: TerrainData

const NOTCH: Vector2 = Vector2(38.0, 22.0)
const NOTCH_GAP: float = 6.0
## Sopra le bande nere del Focus (45) e l'HUD (50), sotto la mira (55).
const LAYER: int = 52
const FOCUS_UP: float = 92.0
const STRUCK_SECONDS: float = 1.1
const STRUCK_HEIGHT: float = 4.0
const EMPTY: Color = Color(0.13, 0.1, 0.17, 0.92)
const FULL: Color = Color(1.0, 0.82, 0.29)
const DANGER: Color = Color(1.0, 0.55, 0.15)
const RAGE: Color = Color(1.0, 0.25, 0.25)
const OPEN: Color = Color(0.45, 0.95, 0.55)
const PULSE_SPEED: float = 3.0


class Sheet:
	extends Control
	var hud: ZonesGiantHud

	func _draw() -> void:
		hud._draw_on(self)


## Le tacche appena fatte, sopra la zampa: restano anche nella raffica, sono parte del colpo.
class Floats:
	extends Control
	var hud: ZonesGiantHud

	func _draw() -> void:
		hud._draw_struck(self)


var _sheet: Sheet
var _floats: Floats
var _camera_busy: bool = false
var _phase: ZonesGiant.Phase = ZonesGiant.Phase.HIDDEN
var _share: float = 0.0
var _hits: int = 0
var _most: int = 10
var _pulse: float = 0.0
var _choosing: bool = false
var _focus: bool = false
var _missed: bool = true
var _blow: ZonesGiant.Blow = ZonesGiant.Blow.STOMP
var _again: bool = false
var _angry: bool = false
var _surfaced: bool = false
var _aim: int = 0
var _aim_at: Vector3 = Vector3.ZERO
var _struck: String = ""
var _struck_at: Vector3 = Vector3.ZERO
var _struck_left: float = 0.0


func _ready() -> void:
	add_to_group(HudCurtain.IN_MENU)
	layer = LAYER
	_sheet = Sheet.new()
	_sheet.hud = self
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_sheet)
	_floats = Floats.new()
	_floats.hud = self
	_floats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floats.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_floats)


func _process(delta: float) -> void:
	_pulse = maxf(_pulse - delta * PULSE_SPEED, 0.0)
	_struck_left = maxf(_struck_left - delta, 0.0)
	_sheet.modulate.a = move_toward(_sheet.modulate.a, 0.0 if _camera_busy and not _focus else 1.0, delta / HudCurtain.FADE_SECONDS)
	_sheet.queue_redraw()
	_speak()
	_floats.queue_redraw()


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


func on_phase_changed(phase: ZonesGiant.Phase) -> void:
	_phase = phase


func on_posed(_what: ZonesGiant.Phase, share: float, _at: Vector2, _paw: Vector2) -> void:
	_share = share


func on_blow_chosen(blow: ZonesGiant.Blow, _from: Vector2, _to: Vector2, again: bool) -> void:
	_blow = blow
	_again = again


func on_enraged() -> void:
	_angry = true


func on_surfaced(_center: Vector2) -> void:
	_surfaced = true


func on_slammed(at: Vector2, hit_tamer: bool) -> void:
	_missed = not hit_tamer
	if _missed:
		_float("Schivata! +%d Focus" % roundi(config.giant_dodge_focus), at)


func on_stagger_changed(hits: int, maximum: int) -> void:
	if hits > _hits:
		_pulse = 1.0
	_hits = hits
	_most = maximum


func on_paw_struck(at: Vector2, notches: int, weak: bool) -> void:
	_float("+%d debolezza!" % notches if weak else "+%d" % notches, at)


## Mentre si mira nel Focus: quante tacche farebbe la mossa (0 = la zampa resta fuori).
func on_aim_told(at: Vector2, notches: int, _weak: bool) -> void:
	_aim = notches
	_aim_at = TerrainData.ground(terrain, at, STRUCK_HEIGHT * 0.5)


## Cosa dice la scritta sulla zampa mentre si mira (per le prove).
func aim_line() -> String:
	if not _focus or _aim <= 0:
		return ""
	return "Prende %s: +%d %s" % ["il gigante" if _phase == ZonesGiant.Phase.DOZING else config.boss.lair_part(), _aim, "tacca" if _aim == 1 else "tacche"]


func _float(what: String, at: Vector2) -> void:
	_struck = what
	_struck_at = TerrainData.ground(terrain, at, STRUCK_HEIGHT)
	_struck_left = STRUCK_SECONDS


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_focus_changed(active: bool) -> void:
	_focus = active
	if not active and _camera_busy:
		_sheet.modulate.a = 0.0  # se no la barra si rivede per un attimo prima della raffica


## Da collegare al segnale view_mode_changed della camera: nella raffica la barra svanisce.
func on_view_mode_changed(mode: int) -> void:
	_camera_busy = mode != CameraRig.Mode.CLASSIC


## Quello che si legge adesso (per le prove): vuoto = la barra non c'è.
func shown() -> String:
	return "" if not _is_shown() else "%d/%d %s" % [_hits, _most, line()]


## Cosa fare in questo momento.
func line() -> String:
	match _phase:
		ZonesGiant.Phase.CALLED:
			return "Entra nella tana: dorme ancora"
		ZonesGiant.Phase.RISING:
			return "La terra trema: esci dal cerchio!"
		ZonesGiant.Phase.DOZING:
			return "È intontito: colpiscilo con le mosse!" if _surfaced else "Dorme ancora: colpiscilo con le mosse!"
		ZonesGiant.Phase.WAKING:
			return "%s Fallo cadere: %d tacche" % ["È uscito lui!" if _surfaced else "Si sveglia!", _most]
		ZonesGiant.Phase.RAGING:
			return "Si arrabbia: due colpi di fila!"
		ZonesGiant.Phase.WARNING:
			return ("Ancora! " if _again else "") + _dodge()
		ZonesGiant.Phase.STUCK:
			return "%s: colpiscila con le mosse!" % _planted()
		ZonesGiant.Phase.LIFTING:
			if _angry and not _again:
				return "Ne arriva subito un altro!"
			return "Mancata: %s si libera" % config.boss.lair_part() if _missed else "Ti ha preso: niente apertura"
		ZonesGiant.Phase.FALLING:
			return "Cade!"
	return "Fagli mancare i due colpi" if _angry else "Fagli mancare il colpo"


# Come si evita il colpo che sta per arrivare.
func _dodge() -> String:
	if _blow == ZonesGiant.Blow.SWEEP:
		return "Spazzata: vagli sotto, o alle spalle!"
	if _blow == ZonesGiant.Blow.LINE:
		var round: bool = not config.boss.line_move.shape in [TechniqueData.Shape.LINE, TechniqueData.Shape.CONE]
		return "%s: %s!" % [config.boss.line_move.display_name, "esci dal cerchio" if round else "spostati di lato"]
	return "%s: esci dal cerchio!" % (config.boss.lair.blow if config.boss.lair != null else "Zampata")


# "Zampa piantata", "Testa piantata": la parte senza articolo.
func _planted() -> String:
	var part: String = config.boss.lair_part()
	part = part.trim_prefix("la ").trim_prefix("l'")
	return "%s piantata" % (part.left(1).to_upper() + part.substr(1))


# --- Le zone dello schermo ---------------------------------------------------------------

func _speak() -> void:
	var bar: HudMessage = null
	var task: HudMessage = null
	if _is_shown():
		bar = HudMessage.say(config.boss.display_name, "", ZonesLair.COLOR)
		bar.rank = HudMessage.Rank.GIANT
		bar.notches = _most
		bar.lit = _hits
		# Il segno di metà barra: da lì in poi si arrabbia.
		bar.half = ceili(_most * config.giant_rage_at)
		bar.half_color = RAGE if _angry else ElectricUi.style().white
		task = _task_message()
	message_told.emit(HudMessage.Zone.CENTER, &"giant", bar)
	message_told.emit(HudMessage.Zone.NOTICE, &"giant", task)


# La riga di adesso su due: prima cosa succede, poi cosa fare.
func _task_message() -> HudMessage:
	var parts: PackedStringArray = PackedStringArray([line()])
	for cut: String in ["! ", ": "]:
		if line().contains(cut):
			parts = PackedStringArray([line().get_slice(cut, 0) + ("!" if cut == "! " else ""), line().substr(line().find(cut) + 2)])
			break
	var under: String = parts[1].left(1).to_upper() + parts[1].substr(1) if parts.size() > 1 else ""
	var message: HudMessage = HudMessage.say(parts[0], under, ZonesLair.COLOR)
	if _phase in [ZonesGiant.Phase.WARNING, ZonesGiant.Phase.RISING, ZonesGiant.Phase.RAGING]:
		message.color = DANGER
		message.danger = true
	elif _phase == ZonesGiant.Phase.STUCK or _phase == ZonesGiant.Phase.DOZING:
		message.color = OPEN
		message.share = 1.0 - _share  # quanto resta dell'apertura
	message.line_color = message.color.lerp(Color.WHITE, 0.6)
	return message


# --- Disegno ----------------------------------------------------------------------------

func _is_shown() -> bool:
	return _phase >= ZonesGiant.Phase.CALLED and _phase <= ZonesGiant.Phase.FALLING and (not _choosing or _focus)


func _draw_on(canvas: Control) -> void:
	if _is_shown() and _focus:
		_draw_focus(canvas)


# Nel Focus in alto a destra c'è la costellazione: le tacche vanno nella banda nera in basso, in mezzo
# (negli angoli ci sono gli spicchi, sotto l'esperienza).
func _draw_focus(canvas: Control) -> void:
	var from: Vector2 = Vector2((canvas.size.x - _most * (NOTCH.x + NOTCH_GAP)) * 0.5, canvas.size.y - FOCUS_UP)
	_draw_notches(canvas, from)
	ElectricUi.letters(canvas, ElectricUi.small_font(), from + Vector2(0.0, 44.0), "%s: %d tacche su %d" % [config.boss.display_name, _hits, _most], 21, ElectricUi.style().white)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if aim_line() == "" or camera == null or camera.is_position_behind(_aim_at):
		return
	var at: Vector2 = camera.unproject_position(_aim_at).clamp(Vector2(300.0, 190.0), canvas.size - Vector2(300.0, 160.0))
	ElectricUi.say(canvas, at, aim_line(), 34, FULL, ElectricUi.dim(ZonesLair.COLOR), 0.5, 2.0, 1.0)


func _draw_notches(canvas: Control, from: Vector2) -> void:
	# Il segno di metà barra: da lì in poi si arrabbia.
	var half: float = from.x + ceilf(_most * config.giant_rage_at) * (NOTCH.x + NOTCH_GAP) - NOTCH_GAP * 0.5
	canvas.draw_rect(Rect2(half - 1.5, from.y - 5.0, 3.0, NOTCH.y + 10.0), RAGE if _angry else ElectricUi.style().white)
	for k: int in _most:
		var box: Rect2 = Rect2(from + Vector2(k * (NOTCH.x + NOTCH_GAP), 0.0), NOTCH)
		var lit: bool = k < _hits
		if lit and k >= _hits - 2:
			box = box.grow(5.0 * _pulse)
		canvas.draw_colored_polygon(ElectricUi.shape(box, 6.0), FULL.lerp(Color.WHITE, _pulse) if lit else EMPTY)


# Quante tacche ha fatto l'ultima mossa, sopra la zampa.
func _draw_struck(canvas: Control) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if _struck_left <= 0.0 or _focus or not _is_shown() or camera == null or camera.is_position_behind(_struck_at):
		return
	var gone: float = 1.0 - _struck_left / STRUCK_SECONDS
	var at: Vector2 = camera.unproject_position(_struck_at) - Vector2(0.0, 40.0 * ease(gone, 0.4))
	ElectricUi.say(canvas, at, _struck, 44, FULL, ElectricUi.dim(ZonesLair.COLOR), 0.5, 2.0, minf(_struck_left * 3.0, 1.0))
