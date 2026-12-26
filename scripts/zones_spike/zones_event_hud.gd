class_name ZonesEventHud
extends CanvasLayer
## Le scritte degli eventi (prova sulla brughiera, pezzi C6 e C9): a destra il riquadro con cosa fare,
## premio, prezzo e tempo; la freccia; nella grande carica il numero grande in alto; il tasto
## per parlare al viandante. Sotto,
## le roccaforti rimaste senza guardiano. Solo disegno: le regole sono di ZonesEvents.

@export var config: ZonesConfig
@export var terrain: TerrainData

## Sopra le bande nere del Focus (45) e l'HUD (50), sotto la mira (55).
const LAYER: int = 52
const PANEL: Vector2 = Vector2(520.0, 178.0)
const PANEL_AT: Vector2 = Vector2(34.0, 190.0)
const SMALL_PANEL: Vector2 = Vector2(520.0, 92.0)
const GAP: float = 14.0
const PAD: float = 30.0
const SIGN_HEIGHT: float = 4.6
const SIGN_SIZE: float = 42.0
const COUNT_AT: float = 236.0
const COUNT_SIZE: int = 104
const TIME_BAR: Vector2 = Vector2(460.0, 10.0)
const WON_COLOR: Color = Color(0.45, 0.92, 0.55)
const PULSE_SECONDS: float = 0.18
const TRADER_HEIGHT: float = 3.4
## Il riquadro è storto: ogni riga più sotto è più corta di tanto.
const LINE_SLANT: float = 17.0


class Sheet:
	extends Control
	var hud: ZonesEventHud

	func _draw() -> void:
		hud._draw_on(self)


var _sheet: Sheet
var _show: ZonesEvents.Show
var _empties: Dictionary[int, float] = {}
var _armies: PackedInt32Array = PackedInt32Array()
var _tamer: Vector2 = Vector2.ZERO
var _choosing: bool = false
var _focus: bool = false
var _map_open: bool = false
var _pulse: float = 0.0
var _count: int = 0
var _trader_near: bool = false


func _ready() -> void:
	layer = LAYER
	add_to_group(HudCurtain.IN_FOCUS)
	add_to_group(HudCurtain.IN_BURST)
	_sheet = Sheet.new()
	_sheet.hud = self
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_sheet)


func _process(delta: float) -> void:
	_pulse = maxf(_pulse - delta / PULSE_SECONDS, 0.0)
	_sheet.queue_redraw()


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


func on_event_shown(show: ZonesEvents.Show) -> void:
	_show = show
	var now: int = show.count if show != null else 0
	if now > _count:
		_pulse = 1.0
	_count = now


func on_trader_prompt_changed(active: bool) -> void:
	_trader_near = active


func on_empties_changed(left: Dictionary[int, float]) -> void:
	_empties = left.duplicate()


func on_armies_changed(armies: PackedInt32Array) -> void:
	_armies = armies


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_focus_changed(active: bool) -> void:
	_focus = active


func on_map_toggled(is_open: bool) -> void:
	_map_open = is_open


# --- Per le prove -------------------------------------------------------------------------

## Le righe del riquadro: cosa fare, cosa dà, cosa costa lasciarlo stare.
func lines() -> PackedStringArray:
	if _show == null:
		return PackedStringArray()
	return PackedStringArray([_task(), "Premio: %s" % _reward(), "Se lo lasci: %s" % _price()])


# --- Disegno ------------------------------------------------------------------------------

func _task() -> String:
	var calling: bool = _show.phase == ZonesEvents.Phase.CALLING
	match _show.event.kind:
		ZonesEventData.Kind.RALLY:
			return "Mandane a terra %d: %d su %d" % [_show.goal, _show.count, _show.goal]
		ZonesEventData.Kind.HUNT:
			if calling:
				return "Arriva il guardiano di %s" % _show.place
			return "Fermo: sei in casa sua" if _show.held else "Batti il guardiano di %s" % _show.place
		ZonesEventData.Kind.TRADER:
			return "Premi E per parlargli" if _trader_near else "Raggiungilo %s" % _show.side
		ZonesEventData.Kind.GUSHER:
			return "Raggiungilo %s" % _show.side if calling else "Battine %d: %d su %d" % [_show.goal, _show.count, _show.goal]
		ZonesEventData.Kind.THIEVES:
			if calling:
				return "Arrivano: sono %d, e corrono" % _show.size
			return ("Inseguili! Battine %d: %d su %d" if _show.robbed else "Fermali! Battine %d: %d su %d") % [_show.goal, _show.count, _show.goal]
		ZonesEventData.Kind.ASSAULT:
			return "Preparati: arrivano da due lati" if calling else "Resta nel cerchio: %d su %d" % [_show.count, _show.goal]
		ZonesEventData.Kind.MOON:
			if calling:
				return "Preparati: ne andranno battuti %d" % _show.goal
			return "Battine %d: %d su %d" % [_show.goal, _show.count, _show.goal] if _show.count < _show.goal else "Fatto! Esperienza ancora doppia"
		ZonesEventData.Kind.STORM:
			if calling:
				return "Le nuvole corrono su %s" % _show.place
			return "Resta sotto le nuvole: esperienza doppia" if _show.count > 0 else "Entra a %s" % _show.place
		ZonesEventData.Kind.FOG:
			if calling:
				return "Avvicinati a %s" % _show.place
			return "Batti il guardiano di %s" % _show.place if _show.count > 0 else "Arriva al centro: %s" % _show.place
		ZonesEventData.Kind.RARE:
			return "Passa %s: tagliale la strada" % _show.side if calling else "Mettila a terra! Vita %d%%" % ceili(_show.life * 100.0)
		ZonesEventData.Kind.COLOSSUS:
			return "Va a %s: raggiungilo %s" % [_show.place, _show.side] if calling else "Mettilo a terra! Vita %d%%" % ceili(_show.life * 100.0)
		ZonesEventData.Kind.MUSTER:
			if calling:
				return "Avvicinati a %s" % _show.place
			return ("Batti il guardiano di %s" if _show.fighting else "Entra a %s: è vuota") % _show.place
		ZonesEventData.Kind.WAR:
			if not calling and not _show.fighting:
				return "Colpisci chi resta: %d su %d" % [_show.count, _show.goal]
			if _show.close:
				return "Allontanati, o ti vedono"
			return "Avvicinati %s, senza farti vedere" % _show.side if calling else "Aspetta: ne restano %d contro %d" % [_show.fielded.x, _show.fielded.y]
	return "Raggiungi il campo %s" % _show.side


func _reward() -> String:
	if _show.event.kind == ZonesEventData.Kind.GUSHER:
		var left: float = config.gusher_levels * (_show.left / _show.total if _show.phase == ZonesEvents.Phase.RUNNING else 1.0)
		var text: String = ZonesEvents.levels_text(left)
		return "%s a tutta la squadra" % (text.left(1).to_lower() + text.substr(1))
	if _show.event.kind == ZonesEventData.Kind.WAR and _show.phase == ZonesEvents.Phase.RUNNING and not _show.fighting:
		return "Hanno %d e %d nemici, guardiani feriti" % [_armies[_show.rivals.x], _armies[_show.rivals.y]]
	return _show.reward


func _price() -> String:
	if _show.event.kind == ZonesEventData.Kind.CHARGE and not Array(_armies).any(func(amount: int) -> bool: return amount > 0):
		return "niente"
	if _show.event.kind == ZonesEventData.Kind.COLOSSUS:
		return "%s ricade, con %d nemici" % [_show.place, config.colossus_army]
	return _show.event.cost.left(1).to_lower() + _show.event.cost.substr(1)


func _draw_on(canvas: Control) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _choosing or _focus:
		return
	if _map_open:
		return
	var top: float = PANEL_AT.y
	if _show != null:
		if _show.phase == ZonesEvents.Phase.RUNNING and _show.event.kind == ZonesEventData.Kind.CHARGE:
			_draw_charge(canvas)
		else:
			_draw_panel(canvas, top)
			top += PANEL.y + GAP
			_draw_pointer(canvas, camera)
	for k: int in _empties:
		_draw_empty(canvas, camera, k, top)
		top += SMALL_PANEL.y + GAP


func _draw_panel(canvas: Control, top: float) -> void:
	var event: ZonesEventData = _show.event
	var white: Color = ElectricUi.style().white
	var rect: Rect2 = Rect2(Vector2(canvas.size.x - PANEL_AT.x - PANEL.x, top), PANEL)
	ElectricUi.panel(canvas, rect, ElectricUi.dim(event.color.darkened(0.45)), true, 0.95)
	event.draw_symbol(canvas, rect.position + Vector2(54.0, 40.0), 40.0)
	ElectricUi.letters(canvas, ElectricUi.body_font(), rect.position + Vector2(90.0, 50.0), event.display_name, 32, white)
	ElectricUi.say(canvas, Vector2(rect.end.x - 34.0, rect.position.y + 54.0), "%d s" % ceili(_show.left), 40, white, event.color, 1.0)
	_bar(canvas, Rect2(rect.position + Vector2(26.0, 66.0), Vector2(rect.size.x - 56.0, 8.0)), _show.left / _show.total, event.color)
	var texts: PackedStringArray = lines()
	for n: int in texts.size():
		var size: int = ElectricUi.fit(ElectricUi.small_font(), texts[n], 25 if n == 0 else 21, rect.size.x - PAD * 2.0 - 14.0 - n * LINE_SLANT)
		ZonesHud.small(canvas, rect.position + Vector2(PAD - n * 3.0, 102.0 + n * 30.0), texts[n], size, [white, event.color.lightened(0.6), Color(1.0, 0.75, 0.6)][n], 0.0)


# La grande carica: quanti ne sono caduti, enorme, e il minuto che passa.
func _draw_charge(canvas: Control) -> void:
	var middle: float = canvas.size.x * 0.5
	var won: bool = _show.count >= _show.goal
	var color: Color = WON_COLOR if won else _show.event.color
	ElectricUi.say(canvas, Vector2(middle, COUNT_AT), str(_show.count), COUNT_SIZE + roundi(16.0 * _pulse), ElectricUi.style().white, color, 0.5, 2.0, 1.0)
	ZonesHud.small(canvas, Vector2(middle + 150.0, COUNT_AT), "su %d" % _show.goal, 34, color.lightened(0.4), 0.0)
	_bar(canvas, Rect2(Vector2(middle - TIME_BAR.x * 0.5, COUNT_AT + 18.0), TIME_BAR), _show.left / _show.total, color)


func _bar(canvas: Control, rect: Rect2, share: float, color: Color) -> void:
	canvas.draw_rect(rect, Color(0.0, 0.0, 0.0, 0.6))
	rect.size.x *= clampf(share, 0.0, 1.0)
	canvas.draw_rect(rect, ElectricUi.vivid(color))


# La freccia verso il posto; da vicino il simbolo sopra. Il guardiano a caccia viene da sé;
# la nebbia e l'ultimo schieramento portano a una roccaforte.
func _draw_pointer(canvas: Control, camera: Camera3D) -> void:
	var stealing: bool = _show.event.kind == ZonesEventData.Kind.THIEVES
	var leads: bool = _show.event.kind == ZonesEventData.Kind.FOG and _show.count == 0
	leads = leads or (_show.event.kind == ZonesEventData.Kind.MUSTER and not _show.fighting)
	if not (_show.event.has_place() or leads) or (stealing and _show.phase == ZonesEvents.Phase.CALLING):
		return
	if _tamer.distance_to(_show.at) > ZonesHud.SIGN_FAR * 0.3:
		ZonesHud.arrow(canvas, camera, terrain, _tamer, _show.at, _show.event.color)
	if _trader_near:
		_draw_trader(canvas, camera)
		return
	if _show.event.kind == ZonesEventData.Kind.COLOSSUS and _tamer.distance_to(_show.at) < config.colossus_near:
		return  # gli coprirebbe la faccia
	var at: Vector3 = TerrainData.ground(terrain, _show.at, SIGN_HEIGHT)
	if camera.is_position_behind(at) or _tamer.distance_to(_show.at) > ZonesHud.SIGN_FAR:
		return
	var spot: Vector2 = camera.unproject_position(at)
	if canvas.get_rect().grow(SIGN_SIZE).has_point(spot):
		_show.event.draw_symbol(canvas, spot, SIGN_SIZE)


# Il viandante a portata: il tasto.
func _draw_trader(canvas: Control, camera: Camera3D) -> void:
	var spot: Vector2 = camera.unproject_position(TerrainData.ground(terrain, _show.at, TRADER_HEIGHT))
	ElectricUi.key(canvas, spot + Vector2(-52.0, -10.0), "E", _show.event.color, 36.0)
	ZonesHud.small(canvas, spot + Vector2(22.0, 0.0), "Parla", 30, ElectricUi.style().white)


# Una roccaforte senza guardiano: quanto resta, e quanti ne vanno ancora battuti dentro.
func _draw_empty(canvas: Control, camera: Camera3D, k: int, top: float) -> void:
	var place: StrongholdData = config.strongholds[k]
	var white: Color = ElectricUi.style().white
	var rect: Rect2 = Rect2(Vector2(canvas.size.x - PANEL_AT.x - SMALL_PANEL.x, top), SMALL_PANEL)
	ElectricUi.panel(canvas, rect, ElectricUi.dim(place.element.color.darkened(0.3)), true, 0.95)
	var what: String = "%s senza guardiano" % place.display_name
	ElectricUi.letters(canvas, ElectricUi.body_font(), rect.position + Vector2(32.0, 40.0), what, ElectricUi.fit(ElectricUi.body_font(), what, 27, rect.size.x - 150.0), white)
	ElectricUi.say(canvas, Vector2(rect.end.x - 32.0, rect.position.y + 46.0), "%d s" % ceili(_empties[k]), 38, white, place.element.color, 1.0)
	var left: int = maxi(_armies[k] - floori(place.army * config.guardian_share), 0)
	ZonesHud.small(canvas, rect.position + Vector2(28.0, 74.0), "Entra e battine ancora %d: è libera" % left if left > 0 else "Entra: è libera", 23, white, 0.0)
	if place.depth(_tamer) > 0.0:
		ZonesHud.arrow(canvas, camera, terrain, _tamer, place.center, place.element.color)
