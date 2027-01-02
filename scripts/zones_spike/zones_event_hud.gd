class_name ZonesEventHud
extends CanvasLayer
## Le scritte degli eventi (docs/PIANO_EVENTI.md). Un evento lontano sta fra gli avvisi, coi
## suoi secondi; quando ci si è dentro passa al centro; sulla mappa si legge tutto (event_told). Fra gli avvisi anche le roccaforti rimaste senza guardiano. Qui si
## disegnano solo la freccia e il simbolo sul posto. Le regole sono di ZonesEvents.

## Per le zone dello schermo di gioco (Hud).
signal message_told(zone: HudMessage.Zone, source: StringName, message: HudMessage)
## Per la mappa: cosa fare, cosa dà, cosa costa lasciarlo stare (vuoto = nessun evento).
signal event_told(lines: PackedStringArray)

@export var config: ZonesConfig
@export var terrain: TerrainData

## Sopra le bande nere del Focus (45) e l'HUD (50), sotto la mira (55).
const LAYER: int = 52
## Giocando i segni passano sotto le zone dello schermo (HUD, 50): mai sopra un cartello.
const SIGNS: int = 49
const SIGN_HEIGHT: float = 4.6
const SIGN_SIZE: float = 42.0
## I tre premi della luna rossa.
const MOON_PRIZES: PackedStringArray = ["Domatore e mostri tornano sani", "Il duello comincia con l'All-Out pieno", "Un livello a tutta la squadra"]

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
var _told_empties: Array[int] = []
var _trader_near: bool = false


func _ready() -> void:
	layer = SIGNS
	add_to_group(HudCurtain.IN_FOCUS)
	add_to_group(HudCurtain.IN_BURST)
	_sheet = Sheet.new()
	_sheet.hud = self
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_sheet)


func _process(_delta: float) -> void:
	_speak()
	_sheet.queue_redraw()


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


func on_event_shown(show: ZonesEvents.Show) -> void:
	_show = show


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
	layer = LAYER if active else SIGNS


# --- Per le prove -------------------------------------------------------------------------

## Le righe del riquadro: cosa fare, cosa dà, cosa costa lasciarlo stare.
func lines() -> PackedStringArray:
	if _show == null:
		return PackedStringArray()
	return PackedStringArray([_task(), "Premio: %s" % ZonesMapFacts.low(_reward()), "Se lo lasci: %s" % _price()])


## Se ci si è dentro: l'evento prende il centro. La caccia, la luna e gli eventi che portano a
## una roccaforte restano fra gli avvisi: al centro serve la roccaforte.
func is_here() -> bool:
	if _show == null or _show.phase != ZonesEvents.Phase.RUNNING:
		return false
	if _show.event.kind in [ZonesEventData.Kind.CHARGE, ZonesEventData.Kind.ASSAULT, ZonesEventData.Kind.VISIT]:
		return true
	return _show.event.has_place() and _show.event.kind != ZonesEventData.Kind.STORM and _tamer.distance_to(_show.spot()) < HudPiece.CONFIG.event_near


# --- Le zone dello schermo ---------------------------------------------------------------

func _speak() -> void:
	var here: bool = is_here()
	message_told.emit(HudMessage.Zone.NOTICE, &"event", _notice_message() if _show != null and not here else null)
	message_told.emit(HudMessage.Zone.CENTER, &"event", _center_message() if here else null)
	event_told.emit(lines())
	var talk: HudMessage = null
	if _show != null and _trader_near:
		talk = HudMessage.say("Parla col viandante")
		talk.key = "E"
	message_told.emit(HudMessage.Zone.PROMPT, &"trader", talk)
	for k: int in _told_empties:
		if not _empties.has(k):
			message_told.emit(HudMessage.Zone.NOTICE, StringName("empty_%d" % k), null)
	_told_empties.assign(_empties.keys())
	for k: int in _empties:
		message_told.emit(HudMessage.Zone.NOTICE, StringName("empty_%d" % k), _empty_message(k))


func _message(under: String) -> HudMessage:
	var message: HudMessage = HudMessage.say(_show.event.display_name, under, _show.event.color)
	message.symbol = _show.event.draw_symbol
	return message


func _notice_message() -> HudMessage:
	var texts: PackedStringArray = lines()
	var message: HudMessage = _message(texts[0])
	message.seconds = _show.left
	message.more = texts.slice(1)
	return message


# Il numero grande è quello che conta: quanti ne sono caduti, quanta vita resta, o i secondi.
func _center_message() -> HudMessage:
	var texts: PackedStringArray = lines()
	var message: HudMessage = _message(texts[0])
	message.rank = HudMessage.Rank.EVENT
	message.more.append(texts[1])
	message.share = _show.left / maxf(_show.total, 0.001)
	var counted: String = ": %d su %d" % [_show.count, _show.goal]
	var alive: String = " Vita %d%%" % ceili(_show.life * 100.0)
	# La lama dice la stessa cosa del numero grande; il tempo, allora, sta nella riga.
	if texts[0].ends_with(counted) or _show.event.kind == ZonesEventData.Kind.CHARGE:
		message.value = str(_show.count)
		message.label = "su %d" % _show.goal
		message.share = clampf(float(_show.count) / maxi(_show.goal, 1), 0.0, 1.0)
		message.line = "Travolgine %d" % _show.goal if _show.event.kind == ZonesEventData.Kind.CHARGE else texts[0].trim_suffix(counted)
	elif texts[0].ends_with(alive):
		message.value = "%d%%" % ceili(_show.life * 100.0)
		message.label = "vita"
		message.share = _show.life
		message.line = texts[0].trim_suffix(alive).trim_suffix(".")
	else:
		message.value = "%d s" % ceili(_show.left)
		return message
	if _show.event.kind != ZonesEventData.Kind.VISIT:
		message.line += " · un secondo" if _show.left <= 1.0 else " · %d secondi" % ceili(_show.left)
	return message


# Una roccaforte senza guardiano: quanto resta, e quanti ne vanno ancora battuti dentro.
func _empty_message(k: int) -> HudMessage:
	var place: StrongholdData = config.strongholds[k]
	var left: int = maxi(_armies[k] - floori(place.army * config.guardian_share), 0)
	var message: HudMessage = HudMessage.say(place.display_name, "Senza guardiano: battine ancora %d" % left if left > 0 else "Senza guardiano: entra, è libera", place.element.color)
	message.seconds = _empties[k]
	return message


# --- Disegno ------------------------------------------------------------------------------

func _task() -> String:
	var calling: bool = _show.phase == ZonesEvents.Phase.CALLING
	match _show.event.kind:
		ZonesEventData.Kind.RALLY:
			if _show.resting:
				return "Dormono: vacci a piedi. La prima mossa fa il doppio"
			return "Mandane a terra %d: %d su %d" % [_show.goal, _show.count, _show.goal]
		ZonesEventData.Kind.HUNT:
			if calling:
				return "Arriva il guardiano %s" % _show.home.after("di")
			return "Fermo: sei in casa sua" if _show.held else "Batti il guardiano %s" % _show.home.after("di")
		ZonesEventData.Kind.TRADER:
			return "Premi E per parlargli" if _trader_near else "Raggiungilo %s" % _show.side
		ZonesEventData.Kind.GUSHER:
			return "Raggiungilo %s" % _show.side if calling else "Battine %d: %d su %d" % [_show.goal, _show.count, _show.goal]
		ZonesEventData.Kind.THIEVES:
			if calling:
				return "Arrivano: sono %d, e corrono" % _show.size
			if _show.robbed:
				return "Ferma chi ha il cimelio: %d su %d" % [_show.passes, config.loot_passes]
			return "Fermali! Battine %d: %d su %d" % [_show.goal, _show.count, _show.goal]
		ZonesEventData.Kind.ASSAULT:
			return "Preparati: arrivano da due lati" if calling else "Resta nel cerchio: %d su %d" % [_show.count, _show.goal]
		ZonesEventData.Kind.MOON:
			if calling:
				return "Preparati: ne andranno battuti %d" % _show.goal
			return "Battine %d: %d su %d" % [_show.goal, _show.count, _show.goal] if _show.count < _show.goal else "Fatto! Esperienza ancora doppia"
		ZonesEventData.Kind.STORM:
			if calling and _show.home != null:
				return ("Resta qui: si fermano %s" if _show.close else "Porta le nuvole %s") % _show.home.after("su")
			return "Resta sotto le nuvole: esperienza doppia" if _show.count > 0 or _show.home == null else "Entra %s" % _show.home.after("a")
		ZonesEventData.Kind.FOG:
			if calling:
				return "Avvicinati %s" % _show.home.after("a")
			return "Batti il guardiano %s" % _show.home.after("di") if _show.count > 0 else "Arriva al centro: %s" % _show.home.display_name
		ZonesEventData.Kind.RARE:
			if calling:
				return "Passa %s: tagliale la strada" % _show.side
			if _show.seen:
				return "Mettila a terra! Vita %d%%" % ceili(_show.life * 100.0)
			return "Passerà di lì: aspettala" if not _show.passed else "Segui le sue impronte" if _show.guided else "È passata di lì: cerca le impronte"
		ZonesEventData.Kind.COLOSSUS:
			return "Va %s: raggiungilo %s" % [_show.home.after("a"), _show.side] if calling else "Mettilo a terra! Vita %d%%" % ceili(_show.life * 100.0)
		ZonesEventData.Kind.MUSTER:
			if calling:
				return "Avvicinati %s" % _show.home.after("a")
			return "Batti il guardiano %s" % _show.home.after("di") if _show.fighting else "Entra %s: è vuot%s" % [_show.home.after("a"), _show.home.ending()]
		ZonesEventData.Kind.WAR:
			if not calling and not _show.fighting:
				return "Colpisci chi resta: %d su %d" % [_show.count, _show.goal]
			if calling:
				return "Si scontrano %s: avvicinati" % _show.side
			if _show.picked >= 0:
				var foe: int = _show.rivals[_show.picked]
				return "Battili! %s: ne restano %d" % [config.strongholds[foe].display_name, _armies[foe]]
			return "Aiuta una parte, o aspetta: %d contro %d" % [_show.fielded.x, _show.fielded.y]
		ZonesEventData.Kind.VISIT:
			if calling:
				return _show.event.visit.call_line
			return _show.event.visit.task + (": %d su %d" % [_show.count, _show.goal] if _show.goal > 1 else "")
		ZonesEventData.Kind.WISPS:
			if calling:
				return "Sali in sella e vai alla prima luce"
			if _show.resting:
				return "Scegli chi viene con te: premi E"
			return "Ti sei perso: torna alle luci azzurre" if _show.close else "Segui le luci azzurre. A coppie sono occhi"
		ZonesEventData.Kind.STAR:
			if calling:
				return "Cadrà %s: portaci più corrotti che puoi" % _show.side
			return "Portali nell'ombra, poi esci: %d su %d" % [_show.count, _show.goal]
		ZonesEventData.Kind.CHALLENGE:
			return "Entra nel cerchio %s" % _show.side if calling else "Combatte solo %s. Vita %d%%" % [_show.who, ceili(_show.life * 100.0)]
		ZonesEventData.Kind.LAST_NIGHT:
			return "Qualcuno ti aspetta %s" % _show.side if calling else "Metti a terra i suoi mostri: %d su %d" % [_show.count, _show.goal]
		ZonesEventData.Kind.AWAKENING:
			if calling:
				return "Vai %s: lì sono tanti" % _show.home.after("a") if _show.home != null else "Vai dove i corrotti sono tanti"
			return "Falli colpire dai luoghi: %d su %d" % [_show.count, _show.goal]
	return "Raggiungi il campo %s" % _show.side


func _reward() -> String:
	if _show.event.kind == ZonesEventData.Kind.MOON:
		return MOON_PRIZES[mini(_show.step, MOON_PRIZES.size() - 1)]
	if _show.event.kind == ZonesEventData.Kind.GUSHER:
		var left: float = config.gusher_levels * (_show.left / _show.total if _show.phase == ZonesEvents.Phase.RUNNING else 1.0)
		var text: String = ZonesEvents.levels_text(left)
		return "%s a tutta la squadra" % (text.left(1).to_lower() + text.substr(1))
	if _show.event.kind == ZonesEventData.Kind.WAR and _show.picked >= 0:
		return "Resta con un quarto dell'esercito"
	if _show.event.kind == ZonesEventData.Kind.WAR and _show.phase == ZonesEvents.Phase.RUNNING and not _show.fighting:
		return "Hanno %d e %d nemici, guardiani feriti" % [_armies[_show.rivals.x], _armies[_show.rivals.y]]
	return _show.reward


func _price() -> String:
	if _show.event.kind == ZonesEventData.Kind.CHARGE and not Array(_armies).any(func(amount: int) -> bool: return amount > 0):
		return "niente"
	if _show.gift != null:
		return "resta spento finché liberi una roccaforte"
	if _show.event.kind == ZonesEventData.Kind.COLOSSUS:
		return "%s ricade, con %d nemici" % [_show.home.after(""), config.colossus_army]
	return _show.event.cost.left(1).to_lower() + _show.event.cost.substr(1)


func _draw_on(canvas: Control) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _choosing or _focus:
		return
	if _show != null and not (_show.phase == ZonesEvents.Phase.RUNNING and _show.event.kind == ZonesEventData.Kind.CHARGE):
		_draw_pointer(canvas, camera)
	for k: int in _empties:
		var place: StrongholdData = config.strongholds[k]
		if place.depth(_tamer) > 0.0:
			ZonesHud.arrow(canvas, camera, terrain, _tamer, place.center, place.element.color)


# La freccia verso il posto; da vicino il simbolo sopra. Il guardiano a caccia viene da sé;
# la nebbia e l'ultimo schieramento portano a una roccaforte.
func _draw_pointer(canvas: Control, camera: Camera3D) -> void:
	var stealing: bool = _show.event.kind == ZonesEventData.Kind.THIEVES
	var leads: bool = _show.event.kind == ZonesEventData.Kind.FOG and _show.count == 0
	leads = leads or (_show.event.kind == ZonesEventData.Kind.MUSTER and not _show.fighting)
	leads = leads or (_show.event.kind == ZonesEventData.Kind.AWAKENING and _show.home != null and _show.home.depth(_tamer) > 0.0)
	if not (_show.event.has_place() or leads) or (stealing and _show.phase == ZonesEvents.Phase.CALLING):
		return
	if _show.event.kind == ZonesEventData.Kind.WISPS and _show.phase == ZonesEvents.Phase.RUNNING and not _show.close:
		return  # le luci si vedono
	if (_show.event.kind == ZonesEventData.Kind.STORM and _show.home == null) or _show.guided or (_show.event.kind == ZonesEventData.Kind.VISIT and _show.phase == ZonesEvents.Phase.CALLING):
		return
	var there: Vector2 = _show.spot()
	if _tamer.distance_to(there) > ZonesHud.SIGN_FAR * 0.3:
		ZonesHud.arrow(canvas, camera, terrain, _tamer, there, _show.event.color)
	if _show.event.kind in [ZonesEventData.Kind.VISIT, ZonesEventData.Kind.WISPS] or (_show.phase == ZonesEvents.Phase.RUNNING and _show.event.kind in [ZonesEventData.Kind.STAR, ZonesEventData.Kind.CHALLENGE, ZonesEventData.Kind.LAST_NIGHT]) or (_show.event.kind == ZonesEventData.Kind.COLOSSUS and _tamer.distance_to(_show.at) < config.colossus_near):
		return  # gli coprirebbe la faccia
	var at: Vector3 = TerrainData.ground(terrain, there, SIGN_HEIGHT)
	if camera.is_position_behind(at) or _tamer.distance_to(there) > ZonesHud.SIGN_FAR:
		return
	var spot: Vector2 = camera.unproject_position(at)
	if canvas.get_rect().grow(SIGN_SIZE).has_point(spot):
		_show.event.draw_symbol(canvas, spot, SIGN_SIZE)
