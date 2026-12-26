class_name ZonesHud
extends CanvasLayer
## Le scritte della prova sulla brughiera (docs/PIANO_ZONE.md): nome e numero sopra
## ogni roccaforte e in alto quando ci si è vicini, annunci, lo slancio come un arco
## attorno al domatore, i luoghi sul radar e la mappa grande col tasto M. Riceve
## tutto dai segnali; gira a tempo reale.

## Per il radar: tana, roccaforti e colonne (dove, colore, grandezza).
signal landmarks_changed(positions: PackedVector2Array, colors: PackedColorArray, sizes: PackedFloat32Array)
## C'è un annuncio grande in alto (ZonesObstacleHud non ci scrive sopra).
signal news_changed(active: bool)
signal map_toggled(is_open: bool)

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var arena: ArenaConfig

const FREE_COLOR: Color = Color(0.45, 0.92, 0.55)
const LAIR_COLOR: Color = Color(0.86, 0.16, 0.5)
const QUIET_COLOR: Color = Color(0.62, 0.66, 0.66)
const LAIR_SHUT: Color = Color(0.5, 0.42, 0.48)
const COLUMN_COLOR: Color = Color(0.72, 0.42, 1.0)
const FUGITIVE_COLOR: Color = Color(1.0, 0.62, 0.22)
const MOMENTUM_COLOR: Color = Color(1.0, 0.82, 0.29)
## Sotto la barra dell'All-Out.
const BANNER_TOP: float = 150.0
const BANNER_SIZE: Vector2 = Vector2(560.0, 84.0)
const NEWS_TOP: float = 306.0
## Sotto il cartello: com'è cambiata l'arena.
const TAG_SIZE: Vector2 = Vector2(430.0, 38.0)
const NEWS_SECONDS: float = 3.6
const HINT_SECONDS: float = 12.0
## Entrando in una roccaforte c'è anche la frase del luogo: resta di più.
const ENTER_SECONDS: float = 6.0
const BELL_COLOR: Color = Color(1.0, 0.82, 0.29)
const BELL_HEIGHT: float = 1.0
## Il cartello di un luogo si vede da questa distanza (unità) e sta così in alto.
const SIGN_FAR: float = 78.0
const SIGN_HEIGHT: float = 7.5
const GAIT_SECONDS: float = 3.5
# Largo, così passa dietro la testa di chi è in sella e non sul petto.
const RING_RADIUS: float = 2.4
## Le frecce verso i fuggiaschi: a quanto dal domatore, e quanto sono grandi.
const ARROW_FAR: float = 3.4
const ARROW_SIZE: float = 0.7
const GROUP_HEIGHT: float = 3.4
## La mappa grande sta fra la barra dell'All-Out e le caselle dei mostri.
const MAP_SIDE: float = 710.0
## Quanto spazio prende un ostacolo di fianco alla sua roccaforte.
const OBSTACLE_ROOM: float = 92.0
const MAP_TOP: float = 182.0
## Il simbolo del premio: sopra la colonna accesa, e quanto è alto nei vari posti.
const PRIZE_HEIGHT: float = 3.0
const PRIZE_SIZE: float = 46.0
const SIGN_MARGIN: float = 200.0
## Il tasto di un altare, sopra il cimelio che arriverà; e il suo segno sulla mappa grande.
const ALTAR_HEIGHT: float = 2.3
const ALTAR_SIZE: float = 24.0
const ERRAND_SIZE: float = 27.0
const EVENT_SIZE: float = 38.0
const LEGEND_SIZE: Vector2 = Vector2(390.0, 408.0)
## I cimeli, dall'altro lato, sotto il radar: di quanto più in basso, larghezza, altezza di ognuno, lato del disegno.
const RELIC_DOWN: float = 120.0
const RELIC_WIDTH: float = 430.0
const RELIC_ROW: float = 101.0
const RELIC_ICON: float = 68.0
## Il temporale: il colore, il bordo a sbuffi sulla mappa, da quanto vicino è sul radar, e la
## scritta sotto il radar mentre ci si sta sotto.
const STORM_COLOR: Color = Color(0.62, 0.74, 1.0)
const LAYER: int = 3
const EVENT_ASIDE: float = 66.0
const STORM_PUFFS: int = 11
const STORM_RADAR: float = 90.0
const STORM_TAG: Rect2 = Rect2(26.0, 306.0, 300.0, 40.0)
## Quello che si sa del boss, sotto la legenda: altezza del riquadro, lato del ritratto.
const SIGHT_TALL: float = 312.0
const SIGHT_ICON: float = 104.0
const OFF_COLOR: Color = Color(0.36, 0.36, 0.4, 0.8)


class Sheet extends Control:
	var hud: ZonesHud

	func _draw() -> void:
		hud._draw_on(self)


## Da quanto fuori dal bordo la tana ha la sua fascia in alto.
const LAIR_BANNER: float = 12.0

var _relics: Array[RelicData] = []
var _dimmed: Array[RelicData] = []
var _sheet: Sheet
var _armies: PackedInt32Array = PackedInt32Array()
var _most: PackedInt32Array = PackedInt32Array()
# Quanti erano in tutto: a un quinto di questi esce il guardiano.
var _full: PackedInt32Array = PackedInt32Array()
var _pulse: PackedFloat32Array = PackedFloat32Array()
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
var _mounted: bool = false
var _gait: ZonesGaitData
var _gait_left: float = 0.0
var _free_roads: Array[Vector4] = []
var _team_size: int = 3
var _playing: bool = false
var _busy: bool = false
var _focus: bool = false
var _prizes: PackedByteArray = PackedByteArray()
var _prize_near: int = -1
var _altars: Array[ZonesAltars.Altar] = []
var _altar_near: int = -1
var _map_open: bool = false
# Le attività: quali sono finite, dove sono, quella che chiama.
var _errands_done: PackedByteArray = PackedByteArray()
var _fits: PackedByteArray = PackedByteArray()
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
var _sight: ZonesReveal.Sight = ZonesReveal.Sight.new()
var _news: String = ""
var _news_more: String = ""
var _news_color: Color = Color.WHITE
var _news_hint: String = ""
var _bell_at: Vector2 = Vector2.INF
var _storm_at: Vector2 = Vector2.INF
var _storm_radius: float = 0.0
var _storm_strength: float = 0.0
var _under_storm: bool = false
# Il quarto che cambia, finché ci si è dentro (null = fuori), e se il fuoco sta arrivando.
var _quarter: ZonesQuarterData
var _danger: bool = false
var _obstacles: PackedByteArray = PackedByteArray()
var _obstacle_keys: PackedByteArray = PackedByteArray()
var _grounds: Dictionary[int, ZonesGroundData] = {}
var _news_left: float = 0.0
var _hint_left: float = HINT_SECONDS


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
		if _news_left <= 0.0:
			news_changed.emit(false)
	if _playing and visible and not _busy:
		_hint_left = maxf(_hint_left - delta, 0.0)
	if not _busy:
		_gait_left = maxf(_gait_left - delta, 0.0)
	for k: int in _pulse.size():
		_pulse[k] = maxf(_pulse[k] - delta * 5.0, 0.0)
	_sheet.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _playing and event.is_action_pressed(&"open_map_view"):
		_map_open = not _map_open
		map_toggled.emit(_map_open)
		get_viewport().set_input_as_handled()


# --- Collegamenti -----------------------------------------------------------------------

func on_relics_changed(owned: Array[RelicData]) -> void:
	_relics = owned


## I cimeli presi dai ladri: ancora sulla mappa, ma grigi.
func on_relics_dimmed(lost: Array[RelicData]) -> void:
	_dimmed = lost


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	for place: StrongholdData in config.strongholds:
		_armies.append(place.army)
		_most.append(place.army)
		_full.append(place.army)
	_freed.resize(_armies.size())
	_pulse.resize(_armies.size())
	_prizes.resize(_armies.size())
	_tell_radar()


func on_squad_chosen(monsters: Array[MonsterData]) -> void:
	_team_size = monsters.size()
	_playing = true


func on_choosing_changed(active: bool) -> void:
	_busy = active


func on_focus_changed(active: bool) -> void:
	_focus = active


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer_at = at
	_tamer = Vector2(at.x, at.z)


func on_armies_changed(armies: PackedInt32Array) -> void:
	for k: int in armies.size():
		if armies[k] < _armies[k]:
			_pulse[k] = 1.0
		_most[k] = maxi(_most[k], armies[k])
	_armies = armies


func on_marchers_changed(centers: PackedVector2Array, sizes: PackedInt32Array, kinds: PackedByteArray) -> void:
	_centers = centers
	_sizes = sizes
	_kinds = kinds
	_tell_radar()


func on_stronghold_entered(index: int) -> void:
	var prize: String = "" if _prizes[index] != ZonesPrizes.State.DARK else " · Premio: %s" % config.strongholds[index].prize.display_name
	_tell(config.strongholds[index].display_name, "%s%s" % ["L'esercito è alla tana: c'è solo il guardiano" if _away.has(index) else "%d nemici" % _armies[index], prize], config.strongholds[index].element.color)
	_news_hint = config.strongholds[index].trick.hint
	_news_left = ENTER_SECONDS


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
	_tell("I superstiti scappano!", "Prendili in sella (1-%d), o portano +%d nemici: %s" % [_team_size, each, ", ".join(names)], FUGITIVE_COLOR)


func on_fugitives_stopped(target: int) -> void:
	_tell("Fuggiaschi fermati!", "%s non riceve l'allarme" % config.strongholds[target].display_name, FREE_COLOR)


func on_alarm_raised(target: int, amount: int) -> void:
	_tell("%s in allarme: +%d" % [config.strongholds[target].display_name, amount], "I fuggiaschi sono arrivati", FUGITIVE_COLOR)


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


## Da ZonesObstacles: come sta ogni ostacolo, e quali dei suoi elementi ha la squadra.
func on_obstacles_changed(states: PackedByteArray, keys: PackedByteArray) -> void:
	_obstacles = states
	_obstacle_keys = keys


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


## Il tempo è scaduto ed è sbucato lui.
func on_giant_surfaced(_center: Vector2) -> void:
	on_descended()


func on_lair_prompt_changed(active: bool) -> void:
	_lair_near = active


func on_boss_strength_changed(life: float, _damage: float) -> void:
	_boss_life = life


## Da ZonesReveal: quello che si sa del boss, e cosa ha svelato la roccaforte appena libera
## (sotto il suo annuncio).
func on_sight_changed(sight: ZonesReveal.Sight) -> void:
	_sight = sight


func on_revealed(line: String) -> void:
	_news_hint = line
	_news_left = ENTER_SECONDS


## Per le prove: la riga sotto l'annuncio.
func hint() -> String:
	return _news_hint if _news_left > 0.0 else ""


## Da ZonesPassages: i passaggi che la squadra sa fare.
func on_fits_changed(fits: PackedByteArray) -> void:
	_fits = fits


func on_told(what: String, more: String, color: Color) -> void:
	_tell(what, more, color)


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


## Come corre il mostro in sella: si legge per un attimo, appena si sale.
func on_gait_changed(gait: ZonesGaitData) -> void:
	_gait = gait
	_gait_left = GAIT_SECONDS if gait != null else 0.0


func on_roads_changed(roads: Array[Vector4]) -> void:
	_free_roads = roads


## Per le prove: cosa si legge appena saliti.
func gait_line() -> String:
	return "%s: %s" % [_gait.display_name, _gait.hint] if _gait != null and _gait_left > 0.0 else ""


func on_refused(reason: String) -> void:
	_tell(reason, "", Color(0.9, 0.9, 0.95))


## Per le prove: quello che si legge adesso.
func news() -> String:
	return _news if _news_left > 0.0 else ""


func is_map_open() -> bool:
	return _map_open


# --- Disegno --------------------------------------------------------------------------------

func _tell(what: String, more: String, color: Color) -> void:
	_news = what
	_news_more = more
	_news_color = color
	_news_hint = ""
	_news_left = NEWS_SECONDS
	news_changed.emit(true)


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
		spots.append(_event.at)
		colors.append(_event.event.color)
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
	var middle: float = canvas.size.x * 0.5
	if _map_open:
		_draw_map(canvas)
		return
	var near: int = _nearest()
	for k: int in config.strongholds.size():
		if k != near:
			_draw_sign(canvas, camera, k)
	for place: StrongholdData in config.quiet_places():
		_draw_quiet(canvas, camera, place)
	if near >= 0:
		_draw_banner(canvas, near, middle)
	for k: int in _prizes.size():
		if _prizes[k] == ZonesPrizes.State.LIT:
			_draw_prize(canvas, camera, k)
	if _altar_near >= 0:
		_draw_altar(canvas, camera)
	if _bell_at != Vector2.INF:
		_draw_bell(canvas, camera)
	_draw_lair(canvas, camera, middle)
	for k: int in _centers.size():
		if _kinds[k] == ZonesWar.Kind.FUGITIVES:
			_draw_fugitives(canvas, camera, k)
	if _mounted:
		_draw_momentum(canvas, camera)
	if _under_storm:
		_draw_storm_tag(canvas)
	if _quarter != null:
		_draw_quarter_tag(canvas)
	if _news_left > 0.0:
		var alpha: float = minf(_news_left / 0.5, 1.0)
		var size: int = ElectricUi.fit(ElectricUi.title_font(), _news, 54, canvas.size.x - 200.0, 2.0)
		ElectricUi.say(canvas, Vector2(middle, NEWS_TOP), _news, size, ElectricUi.style().white, _news_color, 0.5, 2.0, alpha)
		small(canvas, Vector2(middle, NEWS_TOP + 42.0), _news_more, 26, Color(1.0, 1.0, 1.0, alpha))
		small(canvas, Vector2(middle, NEWS_TOP + 78.0), _news_hint, 26, Color(MOMENTUM_COLOR.lightened(0.3), alpha))
	elif not gait_line().is_empty():
		small(canvas, Vector2(middle, NEWS_TOP), gait_line(), 28, Color(_gait.element.color.lightened(0.45), minf(_gait_left / 0.5, 1.0)))
	elif _hint_left > 0.0:
		small(canvas, Vector2(middle, NEWS_TOP), "1-%d  Sali su un mostro      M  Mappa" % _team_size, 28, Color(1.0, 1.0, 1.0, minf(_hint_left, 1.0)))


## Una scritta piccola col bordo scuro.
static func small(canvas: Control, at: Vector2, text: String, size: int, color: Color, align: float = 0.5) -> void:
	if text.is_empty():
		return
	ElectricUi.letters(canvas, ElectricUi.small_font(), at, text, size, Color(0.0, 0.0, 0.0, 0.85 * color.a), 0.6, align, 7)
	ElectricUi.letters(canvas, ElectricUi.small_font(), at, text, size, color, 0.6, align)


# La roccaforte ancora nemica a cui si è vicini (-1 = nessuna).
func _nearest() -> int:
	for k: int in config.strongholds.size():
		var place: StrongholdData = config.strongholds[k]
		if _freed[k] == 0 and place.depth(_tamer) < config.wake_distance * 0.5:
			return k
	return -1


# In alto: il nome, quanti ne restano, e la barra dell'esercito.
func _draw_banner(canvas: Control, k: int, middle: float) -> void:
	var place: StrongholdData = config.strongholds[k]
	var rect: Rect2 = Rect2(Vector2(middle - BANNER_SIZE.x * 0.5, BANNER_TOP), BANNER_SIZE)
	var color: Color = _color_of(k)
	ElectricUi.panel(canvas, rect, ElectricUi.dim(color), true, 0.92)
	ElectricUi.letters(canvas, ElectricUi.body_font(), rect.position + Vector2(30.0, 48.0), place.display_name, 32, ElectricUi.style().white)
	if _prizes[k] == ZonesPrizes.State.DARK:
		place.prize.draw_symbol(canvas, Vector2(rect.end.x - (156.0 if not _away.has(k) else 190.0), rect.position.y + 36.0), 34.0)
	ElectricUi.say(canvas, Vector2(rect.end.x - 34.0, rect.position.y + 53.0), army_text(k), 50 + int(8.0 * _pulse[k]), ElectricUi.style().white, color, 1.0)
	var bar: Rect2 = Rect2(rect.position + Vector2(26.0, 64.0), Vector2(rect.size.x - 60.0, 9.0))
	canvas.draw_rect(bar, Color(0.0, 0.0, 0.0, 0.6))
	# La tacca: lì esce il guardiano.
	var mark: float = bar.position.x + bar.size.x * minf(_full[k] * config.guardian_share / maxf(_most[k], 1.0), 1.0)
	bar.size.x *= 0.0 if _away.has(k) else float(_armies[k]) / maxf(_most[k], 1.0)
	canvas.draw_rect(bar, ElectricUi.vivid(color))
	canvas.draw_rect(Rect2(mark - 2.0, bar.position.y - 4.0, 4.0, bar.size.y + 8.0), ElectricUi.style().white)
	if _news_left > 0.0:
		return
	var under: float = rect.end.y + 28.0
	if _grounds.has(k):
		var tag: Rect2 = Rect2(Vector2(middle - TAG_SIZE.x * 0.5, rect.end.y + 4.0), TAG_SIZE)
		ElectricUi.panel(canvas, tag, ElectricUi.dim(_grounds[k].glow.darkened(0.2)), false, 0.9)
		small(canvas, tag.get_center() + Vector2(0.0, 8.0), tag_line(k), ElectricUi.fit(ElectricUi.small_font(), tag_line(k), 24, tag.size.x - 40.0), ElectricUi.style().white)
		under = tag.end.y + 30.0
	if _guarded.has(k):
		small(canvas, Vector2(middle, under), "Batti il guardiano" if _full[k] == place.army else "Batti il Colosso", 26, ElectricUi.style().white)


# Il simbolo sopra un premio acceso, e il tasto se è a portata.
func _draw_prize(canvas: Control, camera: Camera3D, k: int) -> void:
	var place: StrongholdData = config.strongholds[k]
	var at: Vector3 = TerrainData.ground(terrain, place.center + place.prize_spot, PRIZE_HEIGHT)
	if _tamer.distance_to(place.center) > SIGN_FAR or camera.is_position_behind(at):
		return
	var spot: Vector2 = camera.unproject_position(at)
	if not canvas.get_rect().grow(SIGN_MARGIN).has_point(spot):
		return  # come per i cartelli: lontanissimo fuori dallo schermo il simbolo non si riesce a disegnare
	place.prize.draw_symbol(canvas, spot, PRIZE_SIZE)
	if _prize_near == k:
		ElectricUi.key(canvas, spot + Vector2(-place.prize.display_name.length() * 8.0 - 26.0, -54.0), "E", place.prize.color, 36.0)
		small(canvas, spot + Vector2(0.0, -44.0), place.prize.display_name, 30, ElectricUi.style().white)


# L'altare a portata: il tasto e cosa fa.
func _draw_altar(canvas: Control, camera: Camera3D) -> void:
	var at: Vector3 = TerrainData.ground(terrain, _altars[_altar_near].at, ALTAR_HEIGHT)
	if camera.is_position_behind(at):
		return
	var spot: Vector2 = camera.unproject_position(at)
	spot.y = maxf(spot.y, NEWS_TOP + 140.0)
	ElectricUi.key(canvas, spot + Vector2(-140.0, -10.0), "E", ZonesAltars.COLOR.darkened(0.5), 36.0)
	small(canvas, spot + Vector2(14.0, 0.0), "Scegli un cimelio", 28, ElectricUi.style().white)


# Il segno di un altare: la pietra spaccata, e la luce sopra.
static func draw_altar_mark(canvas: CanvasItem, at: Vector2, size: float) -> void:
	for ink: Array in [[Color(0.0, 0.0, 0.0, 0.85), size * 0.16], [ZonesAltars.COLOR, 0.0]]:
		for part: PackedVector2Array in [
				PackedVector2Array([Vector2(-0.8, 0.8), Vector2(-0.66, -0.05), Vector2(0.02, -0.05), Vector2(0.24, 0.8)]),
				PackedVector2Array([Vector2(0.46, 0.8), Vector2(0.24, 0.05), Vector2(0.7, 0.05), Vector2(0.86, 0.8)]),
				PackedVector2Array([Vector2(0.0, -1.0), Vector2(0.3, -0.62), Vector2(0.0, -0.24), Vector2(-0.3, -0.62)])]:
			var shape: PackedVector2Array = PackedVector2Array()
			for corner: Vector2 in part:
				shape.append(at + corner * size)
			canvas.draw_colored_polygon(shape, ink[0])
			if ink[1] > 0.0:
				shape.append(shape[0])
				canvas.draw_polyline(shape, ink[0], ink[1] * 2.0)


# La campana a portata: il tasto e cosa fa.
func _draw_bell(canvas: Control, camera: Camera3D) -> void:
	var at: Vector3 = TerrainData.ground(terrain, _bell_at, BELL_HEIGHT)
	if camera.is_position_behind(at):
		return
	var spot: Vector2 = camera.unproject_position(at)
	# Mai sotto il cartello e gli annunci in alto.
	spot.y = maxf(spot.y, NEWS_TOP + 140.0)
	ElectricUi.key(canvas, spot + Vector2(-140.0, -10.0), "E", BELL_COLOR, 36.0)
	small(canvas, spot + Vector2(14.0, 0.0), "Suona la campana", 28, ElectricUi.style().white)


# La tana: da lontano un cartello, da vicino la fascia in alto col tasto per entrare.
func _draw_lair(canvas: Control, camera: Camera3D, middle: float) -> void:
	if _descended:
		return
	var far: float = _tamer.distance_to(config.lair)
	if far < config.lair_radius + LAIR_BANNER:
		var rect: Rect2 = Rect2(Vector2(middle - BANNER_SIZE.x * 0.5, BANNER_TOP), BANNER_SIZE)
		ElectricUi.panel(canvas, rect, ElectricUi.dim(_lair_color()), true, 0.92)
		ElectricUi.letters(canvas, ElectricUi.body_font(), rect.position + Vector2(34.0, 38.0), "Tana del boss", 30, ElectricUi.style().white)
		small(canvas, rect.position + Vector2(28.0, 68.0), _lair_state(), 24, ElectricUi.style().white, 0.0)
		if _lair_near:
			ElectricUi.key(canvas, Vector2(rect.end.x - 152.0, rect.position.y + 42.0), "E", LAIR_COLOR, 38.0)
			small(canvas, Vector2(rect.end.x - 40.0, rect.position.y + 53.0), "Entra", 32, ElectricUi.style().white, 1.0)
		return
	var at: Vector3 = TerrainData.ground(terrain, config.lair, PRIZE_HEIGHT)
	if far > SIGN_FAR or camera.is_position_behind(at):
		return
	var spot: Vector2 = camera.unproject_position(at)
	small(canvas, spot, "Tana del boss", 28, _lair_color().lightened(0.45))
	small(canvas, spot + Vector2(0.0, 34.0), _lair_state(), 26, ElectricUi.style().white)


# I fuggiaschi: quanti ne mancano per fermarli, sopra di loro, e una freccia attorno
# al domatore che dice dove sono.
func _draw_fugitives(canvas: Control, camera: Camera3D, k: int) -> void:
	var far: float = _tamer.distance_to(_centers[k])
	var above: Vector3 = TerrainData.ground(terrain, _centers[k], GROUP_HEIGHT)
	if far < SIGN_FAR and not camera.is_position_behind(above):
		small(canvas, camera.unproject_position(above), "Fuggiaschi: ancora %d" % _sizes[k], 28, FUGITIVE_COLOR.lightened(0.3))
	if far < ARROW_FAR * 2.0 or not _escaping:
		return
	arrow(canvas, camera, terrain, _tamer, _centers[k], FUGITIVE_COLOR)


## Una freccia a terra attorno al domatore, verso target.
static func arrow(canvas: Control, camera: Camera3D, land: TerrainData, tamer: Vector2, target: Vector2, color: Color) -> void:
	var way: Vector2 = tamer.direction_to(target)
	var tip: Vector2 = tamer + way * ARROW_FAR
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
	canvas.draw_polyline(shape, Color(0.0, 0.0, 0.0, 0.7), 3.0, true)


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
	small(canvas, spot, place.display_name, 26, _color_of(k).lightened(0.35))
	small(canvas, spot + Vector2(0.0, 32.0), army_text(k), 30, ElectricUi.style().white)
	if _prizes[k] == ZonesPrizes.State.DARK:
		_draw_tag(canvas, spot + Vector2(0.0, 62.0), k, 22)


# Un luogo senza esercito: solo il nome.
func _draw_quiet(canvas: Control, camera: Camera3D, place: StrongholdData) -> void:
	var far: float = _tamer.distance_to(place.center)
	var at: Vector3 = TerrainData.ground(terrain, place.center, SIGN_HEIGHT)
	if far > SIGN_FAR or far < place.radius * 0.5 or camera.is_position_behind(at):
		return
	small(canvas, camera.unproject_position(at), place.display_name, 26, QUIET_COLOR)


# Il premio di una roccaforte: simbolo e nome, in fila e centrati.
func _draw_tag(canvas: Control, at: Vector2, k: int, size: int, taken: bool = false) -> void:
	var prize: ZonesPrizeData = config.strongholds[k].prize
	var text: String = "%s%s" % [prize.display_name, " (preso)" if taken else ""]
	var wide: float = ElectricUi.text_width(ElectricUi.small_font(), text, size, 0.6)
	var alpha: float = 0.6 if taken else 1.0
	prize.draw_symbol(canvas, at + Vector2(-wide * 0.5 - 6.0, -size * 0.32), size, alpha)
	small(canvas, at + Vector2(size * 0.5 + 6.0, 0.0), text, size, Color(prize.color.lightened(0.4), alpha))


# Lo slancio: un arco attorno al domatore che si chiude; pieno, si accende.
func _draw_momentum(canvas: Control, camera: Camera3D) -> void:
	var full: bool = _momentum >= config.full_momentum
	var ring: PackedVector2Array = ElectricUi.ground_arc(camera, _tamer, RING_RADIUS, -PI * 0.5, 1.0, terrain)
	canvas.draw_polyline(ring, Color(0.0, 0.0, 0.0, 0.45), 7.0, true)
	if _momentum > 0.01:
		var arc: PackedVector2Array = ElectricUi.ground_arc(camera, _tamer, RING_RADIUS, -PI * 0.5, _momentum, terrain)
		ElectricUi.trace(canvas, arc, (_gait.element.color.lightened(0.25) if _gait != null else MOMENTUM_COLOR) if full else ElectricUi.style().white, 6.0 if full else 4.0)


# La mappa grande: tutta la brughiera, coi numeri. Il gioco non si ferma.
func _draw_map(canvas: Control) -> void:
	var white: Color = ElectricUi.style().white
	var rect: Rect2 = Rect2(Vector2((canvas.size.x - MAP_SIDE) * 0.5, MAP_TOP), Vector2.ONE * MAP_SIDE)
	var zoom: float = MAP_SIDE / arena.size
	var middle: Vector2 = rect.get_center()
	canvas.draw_rect(rect, Color(0.05, 0.07, 0.08, 0.86))
	canvas.draw_rect(rect, Color(white, 0.7), false, 3.0)
	for hill: Vector4 in terrain.hills:
		canvas.draw_circle(middle + Vector2(hill.x, hill.y) * zoom, hill.z * zoom, Color(0.55, 0.65, 0.6, 0.1))
	if config.quarter != null:
		_draw_quarter(canvas, rect, zoom)
	for road: Vector4 in config.paths:
		canvas.draw_line(middle + Vector2(road.x, road.y) * zoom, middle + Vector2(road.z, road.w) * zoom, Color(FREE_COLOR, 0.8) if _free_roads.has(road) else Color(0.6, 0.6, 0.55, 0.4), 5.0, true)
	for place: StrongholdData in config.quiet_places():
		_draw_shape(canvas, middle + place.center * zoom, zoom, place, Color(QUIET_COLOR, 0.45))
		small(canvas, middle + place.center * zoom + Vector2(0.0, 8.0), place.display_name, 20, QUIET_COLOR)
	for k: int in config.strongholds.size():
		var place: StrongholdData = config.strongholds[k]
		var at: Vector2 = middle + place.center * zoom
		var color: Color = _color_of(k)
		_draw_shape(canvas, at, zoom, place, color)
		var tall: float = place.half_height() * zoom
		small(canvas, at + Vector2(0.0, 6.0), army_text(k), 34, white)
		if _freed[k] == 0:
			small(canvas, at + Vector2(0.0, 27.0), place.element.display_name, 18, color.lightened(0.5))
		# Il nome sopra e il premio sotto, senza uscire dalla mappa.
		small(canvas, _kept_in(rect, at + Vector2(0.0, -tall - 12.0), place.display_name, 24), place.display_name, 24, color.lightened(0.4))
		_draw_tag(canvas, _kept_in(rect, at + Vector2(0.0, tall + 28.0), place.prize.display_name + "   (preso)", 22), k, 22, _prizes[k] == ZonesPrizes.State.TAKEN)
		_draw_obstacle(canvas, rect, at + Vector2(place.half_length() * zoom + 8.0, 0.0), k)
	_draw_storm(canvas, rect, zoom)
	var lair: Vector2 = middle + config.lair * zoom
	canvas.draw_circle(lair, 15.0, _lair_color())
	small(canvas, lair + Vector2(0.0, 44.0), "Tana: %s" % _sight.display_name, 24, _lair_color().lightened(0.5))
	small(canvas, lair + Vector2(0.0, 72.0), _lair_state(), 22, white)
	for altar: ZonesAltars.Altar in _altars:
		if ZonesAltars.is_unused(altar):
			draw_altar_mark(canvas, middle + altar.at * zoom, ALTAR_SIZE)
	for k: int in _errand_spots.size():
		_draw_errand(canvas, rect, middle + _errand_spots[k] * zoom, k)
	for k: int in _centers.size():
		var at: Vector2 = middle + _centers[k] * zoom
		canvas.draw_circle(at, 6.0 if _kinds[k] == ZonesWar.Kind.PATROL else 11.0, _marcher_color(k))
		if _kinds[k] != ZonesWar.Kind.PATROL:
			small(canvas, at + Vector2(18.0, 9.0), str(_sizes[k]), 24, white, 0.0)
	if _event != null:
		var at: Vector2 = middle + _event.at * zoom
		# Sopra una roccaforte il segno sta di lato e senza nome, per non coprire i suoi.
		var aside: bool = _event.event.kind in [ZonesEventData.Kind.STORM, ZonesEventData.Kind.FOG, ZonesEventData.Kind.MUSTER]
		if aside:
			at = (at + Vector2(-EVENT_ASIDE, 0.0)).clamp(rect.position + Vector2(EVENT_SIZE, EVENT_SIZE), rect.end)
		if _event.from != _event.to:
			_draw_road(canvas, middle, zoom)
		canvas.draw_arc(at, EVENT_SIZE, 0.0, TAU, 40, _event.event.color, 4.0, true)
		_event.event.draw_symbol(canvas, at, EVENT_SIZE)
		if not aside:
			small(canvas, _kept_in(rect, at + Vector2(0.0, EVENT_SIZE + 26.0), _event.event.display_name, 24), _event.event.display_name, 24, _event.event.color.lightened(0.4))
	# Chi sei: una freccia nel verso in cui guarda la camera.
	var look: Vector3 = -get_viewport().get_camera_3d().global_basis.z
	var way: Vector2 = Vector2(look.x, look.z).normalized()
	var me: Vector2 = middle + _tamer * zoom
	canvas.draw_colored_polygon(PackedVector2Array([me + way * 17.0, me - way * 10.0 + way.orthogonal() * 10.0, me - way * 10.0 - way.orthogonal() * 10.0]), white)
	_draw_legend(canvas, rect.position + Vector2(MAP_SIDE + 14.0, 0.0))
	_draw_sight(canvas, rect.position + Vector2(MAP_SIDE + 14.0, LEGEND_SIZE.y + 14.0))
	_draw_relics(canvas, rect.position + Vector2(-RELIC_WIDTH - 14.0, RELIC_DOWN))
	small(canvas, rect.position + Vector2(MAP_SIDE - 16.0, 34.0), "M  Chiudi", 24, white, 1.0)
	small(canvas, rect.position + Vector2(16.0, 34.0), "Codice  %s" % config.code, 24, white, 0.0)


# La strada della creatura rara: tratteggiata, con la punta dove esce.
func _draw_road(canvas: Control, middle: Vector2, zoom: float) -> void:
	var from: Vector2 = middle + _event.from * zoom
	var to: Vector2 = middle + _event.to * zoom
	var way: Vector2 = from.direction_to(to)
	var color: Color = _event.event.color
	canvas.draw_dashed_line(from, to, Color(color, 0.85), 4.0, 14.0, true, true)
	canvas.draw_colored_polygon(PackedVector2Array([to + way * 6.0, to - way * 18.0 + way.orthogonal() * 11.0, to - way * 18.0 - way.orthogonal() * 11.0]), color)


# Le nuvole: una macchia a sbuffi, la strada che fanno e da che parte vanno.
func _draw_storm(canvas: Control, rect: Rect2, zoom: float) -> void:
	if _storm_strength <= 0.0:
		return
	var middle: Vector2 = rect.get_center()
	var at: Vector2 = middle + _storm_at * zoom
	var from: Vector2 = middle + Vector2(config.storm_path.x, config.storm_path.y) * zoom
	var to: Vector2 = middle + Vector2(config.storm_path.z, config.storm_path.w) * zoom
	canvas.draw_dashed_line(from, to, Color(STORM_COLOR, 0.35), 3.0, 12.0)
	var cloud: PackedVector2Array = PackedVector2Array()
	for n: int in STORM_PUFFS * 6:
		var turn: float = TAU * n / (STORM_PUFFS * 6.0)
		var spot: Vector2 = at + Vector2.from_angle(turn) * _storm_radius * zoom * (0.9 + 0.1 * absf(sin(turn * STORM_PUFFS * 0.5)))
		cloud.append(spot.clamp(rect.position, rect.end))
	canvas.draw_colored_polygon(cloud, Color(0.2, 0.26, 0.42, 0.5))
	cloud.append(cloud[0])
	canvas.draw_polyline(cloud, Color(STORM_COLOR, 0.8), 2.5, true)
	var label: Vector2 = Vector2(at.x, clampf(at.y + _storm_radius * zoom * 0.62, rect.position.y + 60.0, rect.end.y - 14.0))
	small(canvas, _kept_in(rect, label, "Temporale", 22), "Temporale", 22, STORM_COLOR.lightened(0.3))


# Sotto il radar, finché si sta sotto le nuvole.
func _draw_storm_tag(canvas: Control) -> void:
	ElectricUi.panel(canvas, STORM_TAG, ElectricUi.dim(STORM_COLOR.darkened(0.35)), true, 0.9)
	small(canvas, STORM_TAG.get_center() + Vector2(0.0, 9.0), "Temporale: esperienza x2", 23, ElectricUi.style().white)


# Il quarto che cambia: il suo pezzo di mappa colorato; nell'angolo di fuori il nome e la regola.
func _draw_quarter(canvas: Control, rect: Rect2, zoom: float) -> void:
	var quarter: ZonesQuarterData = config.quarter
	var area: Rect2 = Rect2(rect.get_center() + quarter.area.position * zoom, quarter.area.size * zoom).intersection(rect)
	canvas.draw_rect(area, Color(quarter.color, 0.17))
	canvas.draw_rect(area.grow(-1.5), Color(quarter.color, 0.65), false, 2.5)
	var is_left: bool = area.get_center().x < rect.get_center().x
	var at: Vector2 = Vector2(area.position.x + 16.0 if is_left else area.end.x - 16.0, area.position.y + 64.0 if area.get_center().y < rect.get_center().y else area.end.y - 38.0)
	var side: float = 0.0 if is_left else 1.0
	small(canvas, at, quarter.display_name, 26, quarter.color.lightened(0.35), side)
	small(canvas, at + Vector2(0.0, 23.0), quarter.hint, ElectricUi.fit(ElectricUi.small_font(), quarter.hint, 18, area.size.x - 40.0), Color.WHITE, side)


# Sotto il radar (e sotto il temporale), finché ci si è dentro; col fuoco vicino lampeggia.
func _draw_quarter_tag(canvas: Control) -> void:
	var rect: Rect2 = Rect2(STORM_TAG.position + Vector2(0.0, STORM_TAG.size.y + 8.0 if _under_storm else 0.0), STORM_TAG.size)
	var text: String = "%s: il fuoco arriva!" % _quarter.display_name if _danger else _quarter.display_name
	var ink: Color = ElectricUi.dim(_quarter.color.darkened(0.35))
	if _danger:
		ink = ink.lerp(Color(0.9, 0.2, 0.08), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012))
	ElectricUi.panel(canvas, rect, ink, true, 0.9)
	small(canvas, rect.get_center() + Vector2(0.0, 9.0), text, 23, ElectricUi.style().white)


# Dall'altro lato: i cimeli presi, con quello che fanno.
func _draw_relics(canvas: Control, from: Vector2) -> void:
	var all: Array[RelicData] = _relics + _dimmed
	var waiting: int = ZonesAltars.left(_altars)
	if all.is_empty() and waiting == 0:
		return
	canvas.draw_rect(Rect2(from, Vector2(RELIC_WIDTH, 56.0 + all.size() * RELIC_ROW)), Color(0.05, 0.07, 0.08, 0.86))
	small(canvas, from + Vector2(20.0, 36.0), "Cimeli", 26, ElectricUi.style().white, 0.0)
	if waiting > 0:
		draw_altar_mark(canvas, from + Vector2(136.0, 28.0), 15.0)
		small(canvas, from + Vector2(162.0, 36.0), altar_line(waiting), 21, ZonesAltars.COLOR, 0.0)
	for n: int in all.size():
		var at: Vector2 = from + Vector2(14.0, 52.0 + n * RELIC_ROW)
		var is_off: bool = n >= _relics.size()
		canvas.draw_texture_rect(all[n].picture, Rect2(at + Vector2(0.0, 8.0), Vector2.ONE * RELIC_ICON), false, OFF_COLOR if is_off else Color.WHITE)
		small(canvas, at + Vector2(RELIC_ICON + 12.0, 26.0), all[n].display_name, 23, Color(0.6, 0.6, 0.62) if is_off else all[n].color.lightened(0.35), 0.0)
		canvas.draw_multiline_string(ElectricUi.small_font(), at + Vector2(RELIC_ICON + 12.0, 49.0), "Rubato: torna alla prossima roccaforte libera" if is_off else all[n].sentence, HORIZONTAL_ALIGNMENT_LEFT, RELIC_WIDTH - RELIC_ICON - 40.0, 17, 4, ElectricUi.style().white)


## Quanti altari aspettano, sulla mappa grande.
static func altar_line(waiting: int) -> String:
	return "un altare ti aspetta" if waiting == 1 else "%d altari ti aspettano" % waiting


# Accanto alla mappa: che cos'è ogni simbolo, cosa dà, quante ne restano.
func _draw_legend(canvas: Control, from: Vector2) -> void:
	if _errands_done.is_empty():
		return
	canvas.draw_rect(Rect2(from, LEGEND_SIZE), Color(0.05, 0.07, 0.08, 0.86))
	small(canvas, from + Vector2(20.0, 36.0), "Attività", 26, ElectricUi.style().white, 0.0)
	for n: int in config.errand_kinds.size():
		var kind: ZonesErrandData = config.errand_kinds[n]
		var left: int = 0
		for k: int in _errands_done.size():
			left += 1 if config.errands[k].kind == kind.kind and _errands_done[k] == 0 else 0
		var at: Vector2 = from + Vector2(36.0, 78.0 + n * 72.0)
		var alpha: float = 1.0 if left > 0 else 0.4
		kind.draw_symbol(canvas, at, ERRAND_SIZE * 1.2, alpha)
		small(canvas, at + Vector2(30.0, 2.0), "%s: %d" % [kind.display_name, left], 23, Color(kind.color.lightened(0.4), alpha), 0.0)
		small(canvas, at + Vector2(27.0, 27.0), kind.reward, ElectricUi.fit(ElectricUi.small_font(), kind.reward, 19, LEGEND_SIZE.x - 100.0), Color(1.0, 1.0, 1.0, alpha), 0.0)


# Sotto la legenda: chi c'è nella tana, per quello che se ne sa, e cosa svela la prossima
# roccaforte.
func _draw_sight(canvas: Control, from: Vector2) -> void:
	var white: Color = ElectricUi.style().white
	var wide: float = LEGEND_SIZE.x
	canvas.draw_rect(Rect2(from, Vector2(wide, SIGHT_TALL)), Color(0.05, 0.07, 0.08, 0.86))
	small(canvas, from + Vector2(20.0, 34.0), "Il boss", 26, LAIR_COLOR.lightened(0.45), 0.0)
	var icon: Rect2 = Rect2(from + Vector2(14.0, 46.0), Vector2.ONE * SIGHT_ICON)
	if _sight.portrait != null:
		# Un corpo scuro sul riquadro scuro non si vedrebbe.
		if _sight.has_body:
			canvas.draw_rect(icon.grow(-2.0), Color(LAIR_COLOR, 0.5))
		canvas.draw_texture_rect(_sight.portrait, icon, false)
	else:
		canvas.draw_rect(icon.grow(-8.0), Color(LAIR_COLOR, 0.18))
		small(canvas, icon.get_center() + Vector2(0.0, 20.0), "?", 58, LAIR_COLOR.lightened(0.3))
	var left: float = icon.end.x + 12.0
	var room: float = from.x + wide - left - 14.0
	small(canvas, Vector2(left, from.y + 72.0), _sight.display_name, ElectricUi.fit(ElectricUi.small_font(), _sight.display_name, 25, room), white, 0.0)
	var x: float = left
	for element: TypeData in _sight.elements:
		small(canvas, Vector2(x, from.y + 99.0), element.display_name, 21, element.color.lightened(0.4), 0.0)
		x += ElectricUi.text_width(ElectricUi.small_font(), element.display_name, 21, 0.6) + 16.0
	if not _sight.weak_to.is_empty():
		var weak: String = "Debole a %s" % _sight.weak_names()
		small(canvas, Vector2(left, from.y + 126.0), weak, ElectricUi.fit(ElectricUi.small_font(), weak, 20, room), MOMENTUM_COLOR.lightened(0.3), 0.0)
	if _sight.notches > 0:
		var shaken: String = "Squilibrio già preso: %d" % _sight.notches
		small(canvas, Vector2(left, from.y + 150.0), shaken, ElectricUi.fit(ElectricUi.small_font(), shaken, 20, room), FREE_COLOR.lightened(0.3), 0.0)
	if not _sight.attacks.is_empty():
		if not _sight.rule.is_empty():
			canvas.draw_multiline_string(ElectricUi.small_font(), from + Vector2(18.0, 180.0), "%s: %s" % [_sight.rule, _sight.rule_text], HORIZONTAL_ALIGNMENT_LEFT, wide - 34.0, 18, 2, LAIR_COLOR.lightened(0.45))
		canvas.draw_multiline_string(ElectricUi.small_font(), from + Vector2(18.0, 180.0 if _sight.rule.is_empty() else 228.0), "Attacchi: %s. Speciale: %s" % [", ".join(_sight.attacks), _sight.special], HORIZONTAL_ALIGNMENT_LEFT, wide - 34.0, 18, 3, white)
	if not _sight.next.is_empty():
		var next: String = "Prossima roccaforte: %s" % _sight.next
		small(canvas, from + Vector2(18.0, SIGHT_TALL - 16.0), next, ElectricUi.fit(ElectricUi.small_font(), next, 19, wide - 36.0), QUIET_COLOR.lightened(0.3), 0.0)


# L'ostacolo di una roccaforte sulla mappa, di fianco: simbolo e i due elementi che lo
# rompono (accesi quelli che la squadra ha); rotto, resta spento.
func _draw_obstacle(canvas: Control, rect: Rect2, at: Vector2, k: int) -> void:
	if k >= _obstacles.size() or _obstacles[k] == ZonesObstacles.State.GONE:
		return
	var obstacle: ZonesObstacleData = config.strongholds[k].obstacle
	if at.x + OBSTACLE_ROOM > rect.end.x:
		at.x = 2.0 * (rect.get_center().x + config.strongholds[k].center.x * MAP_SIDE / arena.size) - at.x - OBSTACLE_ROOM
	var is_up: bool = _obstacles[k] <= ZonesObstacles.State.CALLED
	obstacle.draw_symbol(canvas, at + Vector2(12.0, 0.0), 24.0, 1.0 if is_up else 0.35)
	if not is_up:
		return
	for n: int in 2:
		var ink: Color = obstacle.elements[n].color.lightened(0.35) if _obstacle_keys[k] & (1 << n) != 0 else Color(0.62, 0.64, 0.68)
		small(canvas, at + Vector2(28.0, -4.0 + n * 20.0), obstacle.elements[n].display_name, 19, ink, 0.0)


# Un'attività sulla mappa: il simbolo; finita, resta spenta. Quella che chiama ha un cerchio.
func _draw_errand(canvas: Control, rect: Rect2, at: Vector2, k: int) -> void:
	var errand: ZonesErrandData = config.errands[k]
	var is_done: bool = _errands_done[k] == 1
	errand.draw_symbol(canvas, at, ERRAND_SIZE * (0.7 if is_done else 1.0), 0.3 if is_done else 1.0)
	if is_done:
		return
	if errand.is_double:
		small(canvas, at + Vector2(ERRAND_SIZE - 6.0, -ERRAND_SIZE * 0.5), "x2", 22, config.quarter.color.lightened(0.5), 0.0)
	if errand.kind == ZonesErrandData.Kind.VEIN:
		small(canvas, at + Vector2(0.0, ERRAND_SIZE + 6.0), errand.vein_name(), 18, errand.color.lightened(0.45))
	elif errand.passage != null:
		# Chi serve (acceso se c'è), e cosa c'è dentro.
		var can: bool = k < _fits.size() and _fits[k] == 1
		var line: String = "%s: %s" % [errand.passage.short_who, ZonesErrandData.GIFT_SHORT[errand.hidden]]
		small(canvas, _kept_in(rect, at + Vector2(0.0, ERRAND_SIZE + 6.0), line, 18), line, 18, errand.color.lightened(0.45) if can else QUIET_COLOR)
	if k == _call:
		canvas.draw_arc(at, ERRAND_SIZE, 0.0, TAU, 32, ElectricUi.style().white, 3.0, true)


func _kept_in(rect: Rect2, at: Vector2, text: String, size: int) -> Vector2:
	var half: float = ElectricUi.text_width(ElectricUi.small_font(), text, size, 0.6) * 0.5 + 12.0
	return Vector2(clampf(at.x, rect.position.x + half, rect.end.x - half), at.y)


func _draw_shape(canvas: Control, at: Vector2, zoom: float, place: StrongholdData, color: Color) -> void:
	var line: PackedVector2Array = PackedVector2Array()
	for n: int in 49:
		line.append(at + place.rim(n * TAU / 48.0) * zoom)
	canvas.draw_colored_polygon(line.slice(0, 48), Color(color, color.a * 0.28))
	canvas.draw_polyline(line, color, 3.0, true)
