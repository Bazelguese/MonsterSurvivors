class_name ZonesHud
extends CanvasLayer
## Le scritte della brughiera (docs/PIANO_ZONE.md): nome e numero sopra ogni roccaforte,
## lo slancio come un arco attorno al domatore e i luoghi sul radar (la mappa è ZonesMap). Quello che va nelle zone dello schermo (la roccaforte vicina, la tana, gli
## annunci, i tasti, temporale e quarto) lo manda all'Hud con message_told. Riceve tutto dai
## segnali; gira a tempo reale.

## Per il radar: tana, roccaforti e colonne (dove, colore, grandezza).
signal landmarks_changed(positions: PackedVector2Array, colors: PackedColorArray, sizes: PackedFloat32Array)
## Per le zone dello schermo di gioco (Hud).
signal message_told(zone: HudMessage.Zone, source: StringName, message: HudMessage)

@export var config: ZonesConfig
@export var terrain: TerrainData
## Falso finché una mappa non ha il suo libro: il suggerimento del tasto M non compare.
@export var has_map: bool = true

const FREE_COLOR: Color = Color(0.45, 0.92, 0.55)
const LAIR_COLOR: Color = Color(0.86, 0.16, 0.5)
const QUIET_COLOR: Color = Color(0.62, 0.66, 0.66)
const LAIR_SHUT: Color = Color(0.5, 0.42, 0.48)
const COLUMN_COLOR: Color = Color(0.72, 0.42, 1.0)
const FUGITIVE_COLOR: Color = Color(1.0, 0.62, 0.22)
const MOMENTUM_COLOR: Color = Color(1.0, 0.82, 0.29)
const NEWS_SECONDS: float = 3.6
## Entrando in una roccaforte: quanto vale l'annuncio per le prove.
const ENTER_SECONDS: float = 6.0
## Il cartello di un luogo si vede da questa distanza (unità) e sta così in alto.
const SIGN_FAR: float = 78.0
const SIGN_HEIGHT: float = 7.5
const GAIT_SECONDS: float = 3.5
# Largo, così passa dietro la testa di chi è in sella e non sul petto.
const RING_RADIUS: float = 3.1
## Le frecce verso i fuggiaschi: a quanto dal domatore, e quanto sono grandi.
const ARROW_FAR: float = 3.4
const ARROW_SIZE: float = 0.7
const GROUP_HEIGHT: float = 3.4
## Il simbolo del premio: sopra la colonna accesa, e quanto è alto nei vari posti.
const PRIZE_HEIGHT: float = 3.0
const PRIZE_SIZE: float = 46.0
const SIGN_MARGIN: float = 200.0
## Il temporale: il colore, il bordo a sbuffi sulla mappa, da quanto vicino è sul radar, e la
## scritta sotto il radar mentre ci si sta sotto.
const STORM_COLOR: Color = Color(0.62, 0.74, 1.0)
const LAYER: int = 3
const STORM_RADAR: float = 90.0


class Sheet extends Control:
	var hud: ZonesHud

	func _draw() -> void:
		hud._draw_on(self)


## Da quanto fuori dal bordo la tana ha la sua fascia in alto.
const LAIR_BANNER: float = 12.0

var _boards: Array[Rect2] = []
var _sheet: Sheet
var _armies: PackedInt32Array = PackedInt32Array()
var _most: PackedInt32Array = PackedInt32Array()
# Quanti erano in tutto: a un quinto di questi esce il guardiano.
var _full: PackedInt32Array = PackedInt32Array()
var _freed: PackedByteArray = PackedByteArray()
var _tamer: Vector2 = Vector2.ZERO
var _tamer_at: Vector3 = Vector3.ZERO
var _centers: PackedVector2Array = PackedVector2Array()
var _sizes: PackedInt32Array = PackedInt32Array()
var _kinds: PackedByteArray = PackedByteArray()
# Le roccaforti col guardiano in campo.
var _guarded: Dictionary[int, bool] = {}
var _escaping: bool = false  # i superstiti corrono già: le frecce si vedono
var _momentum: float = 0.0
var _rider_of: int = -1  # chi porta il domatore
var _mounted: bool = false
var _gait: ZonesGaitData
var _gait_left: float = 0.0
var _tracks: Array[ZonesFirst.Track] = []
var _team_size: int = 3
var _playing: bool = false
var _busy: bool = false
var _focus: bool = false
var _prizes: PackedByteArray = PackedByteArray()
var _prize_near: int = -1
var _altars: Array[ZonesAltars.Altar] = []
var _altar_near: int = -1
# Le attività: quali sono finite, dove sono, quella che chiama.
var _errands_done: PackedByteArray = PackedByteArray()
var _errand_spots: PackedVector2Array = PackedVector2Array()
var _call: int = -1
var _fog: bool = false
# Le roccaforti con l'esercito davanti alla tana.
var _away: PackedInt32Array = PackedInt32Array()
var _event: ZonesEvents.Show
var _lair_open: bool = false
var _lair_near: bool = false
var _descended: bool = false
var _boss_life: float = 0.0
var _news: String = ""
var _news_more: String = ""
var _news_hint: String = ""
var _bell_at: Vector2 = Vector2.INF
var _storm_at: Vector2 = Vector2.INF
var _storm_radius: float = 0.0
var _storm_strength: float = 0.0
var _under_storm: bool = false
# Il quarto che cambia, finché ci si è dentro (null = fuori), e se il fuoco sta arrivando.
var _quarter: ZonesQuarterData
var _danger: bool = false
var _grounds: Dictionary[int, ZonesGroundData] = {}
var _news_left: float = 0.0
var _hint_left: float = HudPiece.CONFIG.start_seconds
# Il suggerimento di ogni luogo: quante volte si è già letto, e per quanto si legge ancora.
var _hints_seen: PackedInt32Array = PackedInt32Array()
var _place_hint_left: float = 0.0


func _ready() -> void:
	# Sopra i veli del temporale e della luna rossa, che così non incupiscono le scritte.
	layer = LAYER
	add_to_group(HudCurtain.IN_FOCUS)
	add_to_group(HudCurtain.IN_BURST)
	_sheet = Sheet.new()
	_sheet.hud = self
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_sheet)


func _process(delta: float) -> void:
	# Un annuncio arrivato durante il Focus o la raffica, dove non si vede, aspetta.
	if _news_left > 0.0 and visible and not _focus:
		_news_left = maxf(_news_left - delta, 0.0)
	if _playing and visible and not _busy:
		_hint_left = maxf(_hint_left - delta, 0.0)
		_place_hint_left = maxf(_place_hint_left - delta, 0.0)
	if _playing:
		_speak()
	if not _busy:
		_gait_left = maxf(_gait_left - delta, 0.0)
	_sheet.queue_redraw()


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	for place: StrongholdData in config.strongholds:
		_armies.append(place.army)
		_most.append(place.army)
		_full.append(place.army)
	_freed.resize(_armies.size())
	_hints_seen.resize(_armies.size())
	_prizes.resize(_armies.size())
	_tell_radar()


func on_squad_chosen(monsters: Array[MonsterData]) -> void:
	_team_size = monsters.size()
	_playing = true


## Da soli i mostri arrivano uno alla volta: in sella ci si sale coi tasti di chi c'è.
func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	if not field.is_empty():
		_team_size = field.size()


func _seat_keys() -> String:
	return "1" if _team_size == 1 else "1-%d" % _team_size


## Partendo da soli: le creature da trovare sono punti sul radar, finché si possono prendere.
func on_tracks_changed(tracks: Array[ZonesFirst.Track], _chosen: int) -> void:
	_tracks = tracks
	_tell_radar()


func on_choosing_changed(active: bool) -> void:
	_busy = active


func on_focus_changed(active: bool) -> void:
	_focus = active


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer_at = at
	_tamer = Vector2(at.x, at.z)


func on_armies_changed(armies: PackedInt32Array) -> void:
	for k: int in armies.size():
		_most[k] = maxi(_most[k], armies[k])
	_armies = armies


func on_marchers_changed(centers: PackedVector2Array, sizes: PackedInt32Array, kinds: PackedByteArray) -> void:
	_centers = centers
	_sizes = sizes
	_kinds = kinds
	_tell_radar()


func on_stronghold_entered(index: int) -> void:
	var prize: String = "" if _prizes[index] != ZonesPrizes.State.DARK else " · Premio: %s" % config.strongholds[index].prize.display_name
	# Il nome e i nemici li dice già il centro: qui niente avviso.
	_remember(config.strongholds[index].display_name, "%s%s" % ["L'esercito è alla tana: c'è solo il guardiano" if _away.has(index) else "%d nemici" % _armies[index], prize])
	_news_left = ENTER_SECONDS
	# Chi entra ed esce dal bordo mentre lo sta leggendo non ne consuma un altro.
	if _place_hint_left <= 0.0 and _hints_seen[index] < HudPiece.CONFIG.hint_times:
		_hints_seen[index] += 1
		_place_hint_left = HudPiece.CONFIG.hint_seconds
	if _place_hint_left > 0.0:
		_news_hint = config.strongholds[index].trick.hint


func on_stronghold_freed(index: int) -> void:
	_freed[index] = 1
	var left: int = _freed.count(0)
	_guarded.erase(index)
	_escaping = false
	var more: String = "Decidi il patto col guardiano: poi si accende il premio" if _prizes[index] == ZonesPrizes.State.DARK else "È di nuovo tua"
	if left == 0:
		more = "Sono tutte libere: ti resta la tana del boss"
	elif _freed.count(1) == config.lair_opens_at:
		more = "La tana del boss si è aperta: entra quando vuoi (M per la mappa)"
	_tell("%s: libera!" % config.strongholds[index].display_name, more, FREE_COLOR)
	_tell_radar()


## Da ZonesWar: il Colosso ci è arrivato.
func on_stronghold_retaken(index: int, size: int) -> void:
	_freed[index] = 0
	_full[index] = size
	_most[index] = size
	_tell("%s è ricaduta!" % config.strongholds[index].display_name, "%d nemici, e il Colosso dentro. Il suo premio resta tuo" % size, FUGITIVE_COLOR)
	_tell_radar()


func on_column_departed(target: int, size: int) -> void:
	_tell("Una colonna di %d è in marcia" % size, "Va a rinforzare: %s" % config.strongholds[target].display_name, COLUMN_COLOR)


func on_column_arrived(target: int, size: int) -> void:
	_tell("%s: +%d" % [config.strongholds[target].display_name, size], "La colonna è arrivata", COLUMN_COLOR)


## Da ZonesGuard: sta per uscire il guardiano.
func on_guardian_called(index: int) -> void:
	_guarded[index] = true
	var place: StrongholdData = config.strongholds[index]
	var stage: StageData = place.guardian.stage_data()
	_tell("Esce il guardiano!", "%s: battilo e la roccaforte è libera" % (stage.display_name if stage != null else place.guardian.display_name), place.element.color)


func on_fugitives_left(targets: PackedInt32Array, each: int) -> void:
	_escaping = true
	var names: PackedStringArray = PackedStringArray()
	for target: int in targets:
		names.append(config.strongholds[target].display_name)
	_tell("I superstiti scappano!", "Prendili in sella (%s), o portano +%d nemici: %s" % [_seat_keys(), each, ", ".join(names)], FUGITIVE_COLOR, false, true)


func on_fugitives_stopped(target: int) -> void:
	_tell("Fuggiaschi fermati!", "%s non riceve l'allarme" % config.strongholds[target].display_name, FREE_COLOR)


func on_alarm_raised(target: int, amount: int) -> void:
	var place: String = config.strongholds[target].display_name
	_remember("%s in allarme: +%d" % [place, amount], "I fuggiaschi sono arrivati")
	var message: HudMessage = HudMessage.say(_news, _news_more, FUGITIVE_COLOR)
	# Spesso arrivano in quattro posti nel giro di pochi secondi.
	message.many = "%d eserciti in allarme"
	message.many_line = "+%d nemici ognuno: %%s" % amount
	message.names = [place]
	message_told.emit(HudMessage.Zone.NOTICE, &"", message)


## Da ZonesPrizes: quali premi sono accesi o presi, quello a portata, e gli annunci.
func on_prize_states_changed(states: PackedByteArray) -> void:
	_prizes = states


func on_prize_prompt_changed(index: int) -> void:
	_prize_near = index


## Da ZonesAltars: gli altari alzati, e quello che si può usare adesso.
func on_altars_changed(altars: Array[ZonesAltars.Altar]) -> void:
	_altars = altars
	_tell_radar()


func on_altar_prompt_changed(index: int) -> void:
	_altar_near = index


## Da ZonesErrands.
func on_errand_states_changed(done: PackedByteArray) -> void:
	_errands_done = done
	_tell_radar()


func on_ground_changed(index: int, ground: ZonesGroundData, _life_lost: float) -> void:
	_grounds[index] = ground


func on_ground_healed(index: int) -> void:
	_grounds.erase(index)


## Per le prove: la targhetta sotto il cartello di una roccaforte ("" = niente).
func tag_line(k: int) -> String:
	return "" if not _grounds.has(k) else "%s · nemici -%d%% di vita" % [_grounds[k].display_name, roundi(config.strongholds[k].obstacle.life_lost * 100.0)]


func on_errand_spots_changed(spots: PackedVector2Array) -> void:
	_errand_spots = spots
	_tell_radar()


func on_call_changed(errand: int) -> void:
	_call = errand
	_tell_radar()


## Da ZonesEvents: dov'è l'evento, per radar e mappa.
func on_event_shown(show: ZonesEvents.Show) -> void:
	var changed: bool = (show == null) != (_event == null)
	_event = show
	if changed:
		_tell_radar()


## Da ZonesWar: chi ha l'esercito davanti alla tana, o in viaggio.
func on_aways_changed(indexes: PackedInt32Array) -> void:
	_away = indexes
	_tell_radar()


## Quanti nemici ci sono in una roccaforte, come si scrive.
func army_text(k: int) -> String:
	return "libera" if _freed[k] == 1 else "vuota" if _away.has(k) else str(_armies[k])


## Nella nebbia il radar mostra solo tana e roccaforti.
func on_fog_changed(active: bool) -> void:
	_fog = active
	_tell_radar()


## Da ZonesTricks: la campana è a portata (INF = no).
func on_bell_prompt_changed(at: Vector2) -> void:
	_bell_at = at


## Da ZonesLair: la tana si è aperta, si può entrare adesso, quanta vita ha il boss.
func on_lair_opened() -> void:
	_lair_open = true
	_tell_radar()


## Scesi dal gigante: in alto c'è la sua barra (ZonesGiantHud).
func on_descended() -> void:
	_descended = true
	_hint_left = 0.0
	_news_left = 0.0
	message_told.emit(HudMessage.Zone.NOTICE, &"", null)


## Il tempo è scaduto ed è sbucato lui.
func on_giant_surfaced(_center: Vector2) -> void:
	on_descended()


func on_lair_prompt_changed(active: bool) -> void:
	_lair_near = active


func on_boss_strength_changed(life: float, _damage: float) -> void:
	_boss_life = life


func on_revealed(line: String) -> void:
	_news_hint = line
	_news_left = ENTER_SECONDS
	message_told.emit(HudMessage.Zone.NOTICE, &"", HudMessage.say("Notizie dalla tana", line, LAIR_COLOR))


## Per le prove: la riga sotto l'annuncio.
func hint() -> String:
	return _news_hint if _news_left > 0.0 else ""


func on_told(what: String, more: String, color: Color) -> void:
	_tell(what, more, color)


## Un evento ha i secondi contati (la stella cade in venti): il suo annuncio passa davanti agli altri in fila.
func on_event_told(what: String, more: String, color: Color) -> void:
	_tell(what, more, color, false, true)


func on_storm_moved(center: Vector2, radius: float, strength: float) -> void:
	_storm_at = center
	_storm_radius = radius
	_storm_strength = strength


func on_under_changed(active: bool) -> void:
	_under_storm = active


func on_quarter_inside_changed(quarter: ZonesQuarterData) -> void:
	_quarter = quarter


func on_danger_changed(active: bool) -> void:
	_danger = active


func on_momentum_changed(share: float) -> void:
	_momentum = share


func on_mounted_changed(monster: int) -> void:
	_mounted = monster >= 0
	_rider_of = monster


## Come corre il mostro in sella: si legge per un attimo, appena si sale.
func on_gait_changed(gait: ZonesGaitData) -> void:
	_gait = gait
	_gait_left = GAIT_SECONDS if gait != null else 0.0


## Per le prove: cosa si legge appena saliti.
func gait_line() -> String:
	return "%s: %s" % [_gait.display_name, _gait.hint] if _gait != null and _gait_left > 0.0 else ""


func on_refused(reason: String) -> void:
	_tell(reason, "", Color(0.9, 0.9, 0.95), true)


## Per le prove: l'ultimo annuncio mandato, finché vale (quando si legge lo decide HudNotices).
func news() -> String:
	return _news if _news_left > 0.0 else ""


# --- Disegno --------------------------------------------------------------------------------

func _tell(what: String, more: String, color: Color, urgent: bool = false, first: bool = false) -> void:
	_remember(what, more)
	var message: HudMessage = HudMessage.say(what, more, color)
	message.urgent = urgent
	message.first = first
	message_told.emit(HudMessage.Zone.NOTICE, &"", message)


func _remember(what: String, more: String) -> void:
	_news = what
	_news_more = more
	_news_hint = ""
	_news_left = NEWS_SECONDS


# --- Le zone dello schermo ---------------------------------------------------------------

func _speak() -> void:
	message_told.emit(HudMessage.Zone.CENTER, &"place", _place_message())
	message_told.emit(HudMessage.Zone.CENTER, &"lair", _lair_message())
	message_told.emit(HudMessage.Zone.PROMPT, &"zones", _prompt_message())
	var gait: HudMessage = null
	if not gait_line().is_empty():
		gait = HudMessage.say(_gait.display_name, _gait.hint.left(1).to_upper() + _gait.hint.substr(1), _gait.element.color)
		gait.speaker = _rider_of
	message_told.emit(HudMessage.Zone.NOTICE, &"gait", gait)
	message_told.emit(HudMessage.Zone.PROMPT, &"start", _start_message())
	message_told.emit(HudMessage.Zone.CONDITION, &"storm", HudMessage.say("Temporale: esperienza x2", "", STORM_COLOR) if _under_storm else null)
	var quarter: HudMessage = null
	if _quarter != null:
		quarter = HudMessage.say(_quarter.display_name, "", _quarter.color)
	message_told.emit(HudMessage.Zone.CONDITION, &"quarter", quarter)
	var fire: HudMessage = null
	if _quarter != null and _danger:
		fire = HudMessage.say("%s!" % _quarter.display_name, "Il fuoco arriva!", _quarter.color)
		fire.danger = true
	message_told.emit(HudMessage.Zone.NOTICE, &"fire", fire)


# La roccaforte a cui si è vicini: nome, quanti ne restano, e la barra dell'esercito.
func _place_message() -> HudMessage:
	var k: int = -1 if _descended else _nearest()
	if k < 0:
		return null
	var place: StrongholdData = config.strongholds[k]
	var message: HudMessage = HudMessage.say(place.display_name, "", _color_of(k))
	message.rank = HudMessage.Rank.PLACE
	message.value = army_text(k)
	message.label = "nemici" if message.value.is_valid_int() else ""
	message.share = 0.0 if _away.has(k) else float(_armies[k]) / maxf(_most[k], 1.0)
	# La tacca: lì esce il guardiano.
	message.mark = _full[k] * config.guardian_share / maxf(_most[k], 1.0)
	if _prizes[k] == ZonesPrizes.State.DARK:
		message.symbol = place.prize.draw_symbol
	if _guarded.has(k):
		message.line = "Batti il guardiano" if _full[k] == place.army else "Batti il Colosso"
	elif _away.has(k):
		message.line = "L'esercito è alla tana: c'è solo il guardiano"
	elif _place_hint_left > 0.0 and place.depth(_tamer) <= 0.0:
		message.line = place.trick.hint
	elif _prizes[k] == ZonesPrizes.State.DARK:
		message.line = "Premio: %s" % place.prize.display_name
	if place.depth(_tamer) <= 0.0:
		message.brief = "%s: %s%s" % [message.title, message.value, " nemici" if not message.label.is_empty() else ""]
	message.line_color = MOMENTUM_COLOR.lightened(0.35)
	if _grounds.has(k):
		message.more.append(tag_line(k))
	return message


func _lair_message() -> HudMessage:
	if _descended or _tamer.distance_to(config.lair) >= config.lair_radius + LAIR_BANNER:
		return null
	var message: HudMessage = HudMessage.say("Tana del boss", _lair_state(), _lair_color())
	message.rank = HudMessage.Rank.LAIR
	return message


# Il tasto E: cosa fa qui.
func _prompt_message() -> HudMessage:
	var text: String = ""
	if _altar_near >= 0:
		text = "Scegli un cimelio"
	elif _prize_near >= 0:
		text = "Prendi il premio: %s" % config.strongholds[_prize_near].prize.display_name
	elif _bell_at != Vector2.INF:
		text = "Suona la campana"
	elif _lair_near and not _descended:
		text = "Entra nella tana"
	if text.is_empty():
		return null
	var message: HudMessage = HudMessage.say(text)
	message.key = "E"
	return message


# All'inizio della partita: prima come si sale, poi la mappa.
func _start_message() -> HudMessage:
	if _hint_left <= 0.0:
		return null
	var riding: bool = _hint_left > HudPiece.CONFIG.start_seconds * 0.5
	if not riding and not has_map:
		return null
	var message: HudMessage = HudMessage.say("Sali su un mostro per correre" if riding else "Mappa")
	message.key = _seat_keys() if riding else "M"
	return message


func _tell_radar() -> void:
	if config.code.is_empty():
		return  # ancora da sorteggiare
	var spots: PackedVector2Array = PackedVector2Array([config.lair])
	var colors: PackedColorArray = PackedColorArray([_lair_color()])
	var sizes: PackedFloat32Array = PackedFloat32Array([0.8])
	for k: int in config.strongholds.size():
		spots.append(config.strongholds[k].center)
		colors.append(_color_of(k))
		sizes.append(0.8)
	if _fog:
		landmarks_changed.emit(spots, colors, sizes)
		return
	for k: int in _centers.size():
		if _kinds[k] != ZonesWar.Kind.PATROL:
			spots.append(_centers[k])
			colors.append(_marcher_color(k))
			sizes.append(0.5)
	# Gli altari dove non si è ancora scelto, anche lontani: non vanno dimenticati.
	for altar: ZonesAltars.Altar in _altars:
		if ZonesAltars.is_unused(altar):
			spots.append(altar.at)
			colors.append(ZonesAltars.COLOR)
			sizes.append(0.6)
	# Le attività solo se vicine; quella che chiama anche sul bordo.
	for k: int in mini(_errand_spots.size(), _errands_done.size()):
		if _errands_done[k] == 0 and (k == _call or _tamer.distance_to(_errand_spots[k]) < SIGN_FAR * 0.5):
			spots.append(_errand_spots[k])
			colors.append(config.errands[k].shade())
			sizes.append(0.7 if k == _call else 0.45)
	if _event != null:
		spots.append(_event.spot())
		colors.append(_event.event.color)
		sizes.append(0.95)
	for one: ZonesFirst.Track in _tracks:
		if one.is_there():
			spots.append(one.at)
			colors.append(one.kind.types[0].color)
			sizes.append(0.95)
	if _storm_strength > 0.0 and not _under_storm and _tamer.distance_to(_storm_at) < _storm_radius + STORM_RADAR:
		spots.append(_storm_at)
		colors.append(STORM_COLOR)
		sizes.append(0.7)
	landmarks_changed.emit(spots, colors, sizes)


func _color_of(k: int) -> Color:
	return FREE_COLOR if _freed[k] == 1 else config.strongholds[k].element.color


func _lair_color() -> Color:
	return LAIR_COLOR if _lair_open else LAIR_SHUT


# Chiusa: quante ne mancano. Aperta: quanta vita ha il boss adesso.
func _lair_state() -> String:
	if _lair_open:
		return "Boss: %d di vita" % roundi(config.boss.max_hp * _boss_life)
	var more: int = config.lair_opens_at - _freed.count(1)
	return "Chiusa: libera %s" % ("una roccaforte" if more == 1 else "%d roccaforti" % more)


func _marcher_color(k: int) -> Color:
	return FUGITIVE_COLOR if _kinds[k] == ZonesWar.Kind.FUGITIVES else COLUMN_COLOR


func _draw_on(canvas: Control) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or not _playing or _busy:
		return
	var near: int = _nearest()
	for k: int in config.strongholds.size():
		if k != near:
			_draw_sign(canvas, camera, k)
	for place: StrongholdData in config.quiet_places():
		_draw_quiet(canvas, camera, place)
	for k: int in _prizes.size():
		if _prizes[k] == ZonesPrizes.State.LIT:
			_draw_prize(canvas, camera, k)
	_draw_lair(canvas, camera)
	for k: int in _centers.size():
		if _kinds[k] == ZonesWar.Kind.FUGITIVES:
			_draw_fugitives(canvas, camera, k)
	if _mounted:
		_draw_momentum(canvas, camera)


## Da collegare al segnale boards_changed dell'Hud: dove le scritte sul mondo non si leggerebbero.
func on_boards_changed(boards: Array[Rect2]) -> void:
	_boards = boards


## Una scritta sul mondo: di smalto, su una striscia nera. Mai sotto la grandezza che si legge.
static func small(canvas: Control, at: Vector2, text: String, size: int, color: Color, align: float = 0.5) -> void:
	HudPiece.strip(canvas, at, text, maxi(size, HudPiece.SMALLEST), color, align)


# Una scritta larga come text, con altre righe sotto fino a more: dove si legge.
func _under_boards(spot: Vector2, text: String, size: int, more: float = 0.0) -> Vector2:
	return HudPiece.below(_boards, spot, Enamel.wide(text, size), size, more + size * 0.3)


# La roccaforte ancora nemica a cui si è vicini (-1 = nessuna).
func _nearest() -> int:
	for k: int in config.strongholds.size():
		var place: StrongholdData = config.strongholds[k]
		if _freed[k] == 0 and place.depth(_tamer) < config.wake_distance * 0.5:
			return k
	return -1


# Il simbolo sopra un premio acceso.
func _draw_prize(canvas: Control, camera: Camera3D, k: int) -> void:
	var place: StrongholdData = config.strongholds[k]
	var at: Vector3 = TerrainData.ground(terrain, place.center + place.prize_spot, PRIZE_HEIGHT)
	if _tamer.distance_to(place.center) > SIGN_FAR or camera.is_position_behind(at):
		return
	var spot: Vector2 = camera.unproject_position(at)
	if not canvas.get_rect().grow(SIGN_MARGIN).has_point(spot):
		return  # come per i cartelli: lontanissimo fuori dallo schermo il simbolo non si riesce a disegnare
	place.prize.draw_symbol(canvas, spot, PRIZE_SIZE)


# La tana, da lontano: da vicino la dice il centro.
func _draw_lair(canvas: Control, camera: Camera3D) -> void:
	var far: float = _tamer.distance_to(config.lair)
	if _descended or far < config.lair_radius + LAIR_BANNER:
		return
	var at: Vector3 = TerrainData.ground(terrain, config.lair, PRIZE_HEIGHT)
	if far > SIGN_FAR or camera.is_position_behind(at):
		return
	var spot: Vector2 = camera.unproject_position(at)
	spot = _under_boards(spot, "Tana del boss", 34, 36.0)
	small(canvas, spot, "Tana del boss", 34, _lair_color().lightened(0.45))
	small(canvas, spot + Vector2(0.0, 34.0), _lair_state(), 28, Enamel.CONFIG.paper)


# I fuggiaschi: quanti ne mancano per fermarli, sopra di loro, e una freccia attorno
# al domatore che dice dove sono.
func _draw_fugitives(canvas: Control, camera: Camera3D, k: int) -> void:
	var far: float = _tamer.distance_to(_centers[k])
	var above: Vector3 = TerrainData.ground(terrain, _centers[k], GROUP_HEIGHT)
	if far < SIGN_FAR and not camera.is_position_behind(above):
		var text: String = "Fuggiaschi: ancora %d" % _sizes[k]
		small(canvas, _under_boards(camera.unproject_position(above), text, 34), text, 34, FUGITIVE_COLOR.lightened(0.3))
	if far < ARROW_FAR * 2.0 or not _escaping:
		return
	arrow(canvas, camera, terrain, _tamer, _centers[k], FUGITIVE_COLOR)


## Una freccia a terra attorno al domatore, lontana così, verso target.
static func arrow(canvas: Control, camera: Camera3D, land: TerrainData, tamer: Vector2, target: Vector2, color: Color, far: float = ARROW_FAR) -> void:
	var way: Vector2 = tamer.direction_to(target)
	var tip: Vector2 = tamer + way * far
	var shape: PackedVector2Array = PackedVector2Array()
	for spot: Vector2 in [tip + way * ARROW_SIZE, tip - way * ARROW_SIZE + way.orthogonal() * ARROW_SIZE, tip - way * ARROW_SIZE * 0.4, tip - way * ARROW_SIZE - way.orthogonal() * ARROW_SIZE]:
		var at: Vector3 = TerrainData.ground(land, spot, 0.05)
		if camera.is_position_behind(at):
			return
		shape.append(camera.unproject_position(at))
	# Due triangoli: vista di taglio la freccia si schiaccia, e come poligono non si disegnerebbe.
	for half: PackedVector2Array in [PackedVector2Array([shape[0], shape[1], shape[2]]), PackedVector2Array([shape[0], shape[2], shape[3]])]:
		canvas.draw_primitive(half, PackedColorArray([color, color, color]), PackedVector2Array())
	shape.append(shape[0])
	canvas.draw_polyline(shape, Color(0.0, 0.0, 0.0, 0.7 * color.a), 3.0, true)


# Il cartello sopra un luogo lontano che si vede.
func _draw_sign(canvas: Control, camera: Camera3D, k: int) -> void:
	var place: StrongholdData = config.strongholds[k]
	var far: float = _tamer.distance_to(place.center)
	if far > SIGN_FAR or far < place.radius * 0.5:
		return
	var at: Vector3 = TerrainData.ground(terrain, place.center, SIGN_HEIGHT)
	if camera.is_position_behind(at):
		return
	var spot: Vector2 = camera.unproject_position(at)
	if not canvas.get_rect().grow(SIGN_MARGIN).has_point(spot):
		return  # lontanissimo fuori dallo schermo i simboli non si riescono a disegnare
	spot = _under_boards(spot, place.display_name, 34, 68.0 if _prizes[k] == ZonesPrizes.State.DARK else 38.0)
	small(canvas, spot, place.display_name, 34, _color_of(k).lightened(0.35))
	small(canvas, spot + Vector2(0.0, 36.0), army_text(k), 38, Enamel.CONFIG.paper)
	if _prizes[k] == ZonesPrizes.State.DARK:
		_draw_tag(canvas, spot + Vector2(0.0, 68.0), k, 28)


# Un luogo senza esercito: solo il nome.
func _draw_quiet(canvas: Control, camera: Camera3D, place: StrongholdData) -> void:
	var far: float = _tamer.distance_to(place.center)
	var at: Vector3 = TerrainData.ground(terrain, place.center, SIGN_HEIGHT)
	if far > SIGN_FAR or far < place.radius * 0.5 or camera.is_position_behind(at):
		return
	small(canvas, _under_boards(camera.unproject_position(at), place.display_name, 30), place.display_name, 30, QUIET_COLOR)


# Il premio di una roccaforte: simbolo e nome, in fila e centrati.
func _draw_tag(canvas: Control, at: Vector2, k: int, size: int) -> void:
	var prize: ZonesPrizeData = config.strongholds[k].prize
	var text: String = prize.display_name
	var wide: float = Enamel.wide(text, size)
	prize.draw_symbol(canvas, at + Vector2(-wide * 0.5 - 6.0, -size * 0.32), size)
	small(canvas, at + Vector2(size * 0.5 + 6.0, 0.0), text, size, prize.color.lightened(0.4))


# Lo slancio: un arco attorno al domatore che si chiude; pieno, si accende.
func _draw_momentum(canvas: Control, camera: Camera3D) -> void:
	var full: bool = _momentum >= config.full_momentum
	var ring: PackedVector2Array = ElectricUi.ground_arc(camera, _tamer, RING_RADIUS, -PI * 0.5, 1.0, terrain)
	canvas.draw_polyline(ring, Color(0.0, 0.0, 0.0, 0.45), 7.0, true)
	if _momentum > 0.01:
		var arc: PackedVector2Array = ElectricUi.ground_arc(camera, _tamer, RING_RADIUS, -PI * 0.5, _momentum, terrain)
		ElectricUi.trace(canvas, arc, (_gait.element.color.lightened(0.25) if _gait != null else MOMENTUM_COLOR) if full else Enamel.CONFIG.paper, 6.0 if full else 4.0)
