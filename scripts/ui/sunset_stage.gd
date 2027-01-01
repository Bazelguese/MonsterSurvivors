class_name SunsetStage
extends Control
## La scena della prima schermata: il sole basso, le sagome, gli otto mostri in fila in ombra con
## uno in luce, e nel passo della classe i tre domatori. Va da sé verso quello che dice FirstState.
## I mostri hanno le ossa (BonesView): respirano per conto loro, e chi viene in luce dopo un attimo esulta.
## Gli scheletri si leggono in sottofondo: finché non sono pronti si vede il disegno intero, che è uguale.
## Gira a tempo reale; le misure sono in FirstScreenConfig.

const SKY: Shader = preload("res://shaders/dusk_sky.gdshader")
const FIGURE: Shader = preload("res://shaders/dusk_figure.gdshader")
## Il filo di luce, in parti dell'immagine: più lontano dal sole, più di lato.
const RIM: Vector2 = Vector2(0.016, 0.022)
## Dove finisce la figura del domatore nella sua immagine, in parti dell'altezza.
const TAMER_FEET: float = TamerView.FEET


## Una figura: dove sta e dove va.
class Actor:
	var picture: TextureRect
	var material: ShaderMaterial
	var x: float = 0.0
	var feet: float = 0.0
	var size: float = 0.0
	var light: float = 0.0
	var shown: float = 0.0
	var to_x: float = 0.0
	var to_feet: float = 0.0
	var to_size: float = 0.0
	var to_light: float = 0.0
	var to_shown: float = 0.0
	## Il bordo vuoto dell'immagine sotto i piedi, in parti dell'altezza.
	var under: float = 0.0
	## Le sue ossa (null = si vede il disegno intero), e quante volte il disegno è grande la loro immagine.
	var bones: BonesView
	var room: float = 1.0


@export var config: FirstScreenConfig

var _sky: ShaderMaterial = ShaderMaterial.new()
var _sun: Vector2
var _dark: float = 0.0
var _props: Array[Actor] = []
var _monsters: Array[Actor] = []
var _tamers: Array[Actor] = []
var _views: Array[TamerView] = []
## --no-bones: le foto si possono rifare anche col disegno intero.
var _has_bones: bool = not OS.get_cmdline_user_args().has("--no-bones")
## Chiusa, o coperta dal guardaroba: niente si disegna finché non si mostra di nuovo qualcosa.
var _resting: bool = false
## Di chi si è già chiesto lo scheletro.
var _asked: Dictionary[int, bool] = {}
## Chi è in luce, da quanto, e se ha già esultato.
var _lit_one: int = -1
var _lit_time: float = 0.0
var _greeted: bool = false
var _state: FirstState
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var back: ColorRect = ColorRect.new()
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	back.mouse_filter = MOUSE_FILTER_IGNORE
	_sky.shader = SKY
	_sky.set_shader_parameter(&"ground", config.ground)
	back.material = _sky
	add_child(back)
	for k: int in config.prop_kinds.size():
		var prop: Actor = _actor(config.props[config.prop_kinds[k]])
		prop.picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var place: Vector3 = config.prop_places[k]
		prop.x = place.x
		prop.feet = place.y
		prop.size = place.z
		prop.shown = 1.0
		_props.append(prop)


## Cosa mostrare adesso; at_once = senza andarci piano (appena aperta).
func show_state(state: FirstState, at_once: bool = false) -> void:
	_state = state
	_resting = false
	if _monsters.is_empty():
		for data: MonsterData in state.monsters:
			_monsters.append(_actor(data.sprite_at(0)))
	for k: int in _monsters.size():
		_monsters[k].material.set_shader_parameter(&"hidden", 1.0 if state.is_missing(k) else 0.0)
	if state.step == FirstState.Step.CLASS:
		_dress(state)
	for view: TamerView in _views:
		view.hold(state.step == FirstState.Step.CLASS)
	_place(at_once)
	if at_once:
		_sun = config.suns[state.step]
		_dark = config.side_dark[state.step]
		_move(0.0)


## Chiusa: domatori e mostri non si disegnano più.
func rest() -> void:
	_resting = true
	for view: TamerView in _views:
		view.hold(false)
	for one: Actor in _monsters:
		if one.bones != null:
			one.bones.hold(false)


## Si comincia a giocare: le ossa si lasciano andare, perché non occupino memoria.
func close() -> void:
	rest()
	for k: int in _monsters.size():
		if _monsters[k].bones != null:
			_take_bones(k)


## Tutti con le ossa, o tutti col disegno intero.
func on_bones_toggled() -> void:
	_has_bones = not _has_bones
	for k: int in _monsters.size():
		if _monsters[k].bones != null:
			_take_bones(k)


## Le ossa del mostro k (null = si vede il disegno intero).
func bones_of(k: int) -> BonesView:
	return _monsters[k].bones


## Quale figura c'è in questo punto: il mostro, o la classe nel suo passo (-1 = nessuna).
func under(point: Vector2) -> int:
	if _state == null or _state.step == FirstState.Step.MOVES:
		return -1
	var row: Array[Actor] = _tamers if _state.step == FirstState.Step.CLASS else _monsters
	var found: int = -1
	for k: int in row.size():
		if body(row, k).has_point(point) and (found == -1 or k == _in_front()):
			found = k
	return found


## Per le prove e per i nomi: dove va a stare la figura k (il centro, i piedi) e quanto è grande.
func place_of(k: int) -> Vector3:
	var row: Array[Actor] = _tamers if _state.step == FirstState.Step.CLASS else _monsters
	return Vector3(row[k].to_x, row[k].to_feet, row[k].to_size)


func monsters_shown() -> int:
	return _monsters.filter(func(one: Actor) -> bool: return one.to_shown > 0.0).size()


func views() -> Array[TamerView]:
	return _views


func body(row: Array[Actor], k: int) -> Rect2:
	var one: Actor = row[k]
	var wide: float = one.to_size * (0.42 if row == _tamers else 0.86)
	return Rect2(one.to_x - wide * 0.5, one.to_feet - one.to_size * 0.86, wide, one.to_size * 0.86)


func _in_front() -> int:
	return _state.class_index if _state.step == FirstState.Step.CLASS else _state.looked


func _process(delta: float) -> void:
	if _state == null or not is_visible_in_tree():
		return
	_time += delta
	_give_bones()
	_move(delta)
	_live(delta)


func _actor(texture: Texture2D) -> Actor:
	var one: Actor = Actor.new()
	one.picture = TextureRect.new()
	one.picture.texture = texture
	one.picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	one.picture.mouse_filter = MOUSE_FILTER_IGNORE
	one.material = ShaderMaterial.new()
	one.material.shader = FIGURE
	one.material.set_shader_parameter(&"hidden_color", config.hidden_color)
	one.material.set_shader_parameter(&"hidden_rim", config.hidden_rim)
	one.picture.material = one.material
	add_child(one.picture)
	return one


# --- Le ossa -------------------------------------------------------------------------------

# Fa leggere gli scheletri di chi si vede, dal più vicino a chi è in luce, e poi dei primi fuori: pochi alla volta. Tutti
# insieme farebbero una coda lunga, e il primo élite della partita aspetterebbe il suo corpo.
func _ask_bones() -> void:
	var reading: int = 0
	var next: int = -1
	var nearest: int = Vector2i.MAX.x
	for k: int in _monsters.size():
		if _monsters[k].bones != null:
			continue
		if _asked.has(k):
			reading += 0 if _state.monsters[k].is_rig_ready(0) else 1
			continue
		var away: int = absi(posmod(k - _state.looked + _monsters.size() / 2, _monsters.size()) - _monsters.size() / 2)
		if away < nearest and (_monsters[k].to_shown > 0.0 or away <= _shown_away() + config.bones_ahead):
			nearest = away
			next = k
	if next >= 0 and reading < config.bones_reading:
		_asked[next] = true
		_state.monsters[next].prepare_rig(0)


# Quanto è lontano da chi è in luce l'ultimo che si vede.
func _shown_away() -> int:
	return monsters_shown() / 2


# Uno per fotogramma, appena il suo scheletro è letto.
func _give_bones() -> void:
	if not _has_bones or _resting:
		return
	_ask_bones()
	for k: int in _asked:
		if _monsters[k].bones == null and _state.monsters[k].is_rig_ready(0):
			var view: BonesView = BonesView.new()
			add_child(view)
			view.setup(_state.monsters[k].rig_at(0), k * config.breath_apart)
			_monsters[k].bones = view
			_monsters[k].picture.texture = view.get_texture()
			_monsters[k].room = BonesView.ROOM
			_monsters[k].under = BonesView.UNDER / BonesView.ROOM
			return


func _take_bones(k: int) -> void:
	_monsters[k].bones.queue_free()
	_monsters[k].bones = null
	_monsters[k].picture.texture = _state.monsters[k].sprite_at(0)
	_monsters[k].room = 1.0
	_monsters[k].under = 0.0


# Le ossa si muovono, e si disegna solo chi si vede, alla grandezza a cui si vede.
func _live(delta: float) -> void:
	if _resting:
		return
	if _lit_one != _state.looked:
		_lit_one = _state.looked
		_lit_time = 0.0
		_greeted = false
	_lit_time += delta
	for k: int in _monsters.size():
		var one: Actor = _monsters[k]
		if one.bones == null:
			continue
		one.bones.hold(one.shown > 0.0)
		if one.shown <= 0.0:
			continue
		# Mentre cambia grandezza vale la più grande delle due.
		one.bones.fit(maxf(one.to_size, one.size if one.size > one.to_size * 1.1 else 0.0))
		if k == _lit_one and not _greeted and not _state.is_missing(k) and _lit_time >= config.greet_after:
			_greeted = true
			one.bones.gesture("joy")
		one.bones.advance(delta)


# --- Dove va ognuno ------------------------------------------------------------------------

func _place(at_once: bool) -> void:
	var count: int = _monsters.size()
	for k: int in count:
		var one: Actor = _monsters[k]
		var away: int = posmod(k - _state.looked, count)
		var x: float
		if away == 0:
			x = config.front_x
			one.to_size = config.front_size
			one.to_feet = config.ground + config.front_drop
			one.to_light = 1.0
		else:
			# In giro: tanti a destra quanti ce ne stanno, gli altri a sinistra.
			# Quelli in più aspettano fuori, dopo l'ultimo a destra, e arrivano scorrendo.
			var room: bool = config.has_room(away, count)
			if not room:
				x = config.right_places[-1]
			else:
				x = config.right_places[away - 1] if away <= config.right_places.size() else config.left_places[count - away - 1]
			one.to_size = config.row_size
			one.to_feet = config.ground
			one.to_light = config.chosen_light if not _state.single and _state.team.has(k) else 0.0
			if k == _state.pointed:
				one.to_light = maxf(one.to_light, config.pointed_light)
		one.to_shown = 1.0 if away == 0 or config.has_room(away, count) else 0.0
		if _state.step != FirstState.Step.WHO:
			# Restano indietro quelli della fila; nel passo delle mosse si avvicina chi si guarda.
			one.to_shown = 0.0
			if away == 0 and _state.step == FirstState.Step.MOVES:
				x = config.alone_x
				one.to_size = config.alone_size
				one.to_shown = 1.0
		if away == 0:
			one.picture.move_to_front()
		# Chi fa il giro dall'altra parte non attraversa la fila: sparisce e ricompare.
		if absf(x - one.x) > 900.0 or one.shown <= 0.01 or at_once:
			one.x = x
			one.feet = one.to_feet
			one.size = one.to_size
			one.shown = one.to_shown if at_once else 0.0
			one.light = one.to_light if at_once else 0.0
		one.to_x = x
	for k: int in _tamers.size():
		var one: Actor = _tamers[k]
		var front: bool = k == _state.class_index
		var side: int = 1 if front else (2 if posmod(k - _state.class_index, _tamers.size()) == 1 else 0)
		one.to_x = config.tamer_places[side]
		one.to_size = config.tamer_size if front else config.tamer_row_size
		one.to_feet = config.ground + (config.front_drop if front else 0.0)
		one.to_light = 1.0 if front else (config.pointed_light if k == _state.pointed else 0.0)
		one.to_shown = 1.0 if _state.step == FirstState.Step.CLASS else 0.0
		if front:
			one.picture.move_to_front()
		if absf(one.to_x - one.x) > 700.0 or one.shown <= 0.01 or at_once:
			one.x = one.to_x
			one.feet = one.to_feet
			one.size = one.to_size
			one.shown = one.to_shown if at_once else 0.0
			one.light = one.to_light if at_once else 0.0
		_views[k].aim([config.tamer_side_turn, config.tamer_turn, -config.tamer_side_turn][side])


# I tre domatori, uno per classe, con addosso quello che si è scelto.
func _dress(state: FirstState) -> void:
	for k: int in state.classes.size():
		if k == _views.size():
			var view: TamerView = TamerView.new()
			view.pixels = config.tamer_pixels
			add_child(view)
			_views.append(view)
			var one: Actor = _actor(view.get_texture())
			one.under = 1.0 - TAMER_FEET
			_tamers.append(one)
		_views[k].stand(state.look, state.classes[k])


# --- Movimento -----------------------------------------------------------------------------

func _move(delta: float) -> void:
	var pull: float = 1.0 - exp(-config.follow * delta)
	var glow: float = 1.0 - exp(-config.light_follow * delta)
	var drift: float = 1.0 - exp(-config.sky_follow * delta)
	_sun = _sun.lerp(config.suns[_state.step], drift)
	_dark = lerpf(_dark, config.side_dark[_state.step], drift)
	_sky.set_shader_parameter(&"sun", _sun)
	_sky.set_shader_parameter(&"side_dark", _dark)
	_sky.set_shader_parameter(&"dark_from", config.dark_from[_state.step])
	for one: Actor in _monsters + _tamers:
		one.x = lerpf(one.x, one.to_x, pull)
		one.feet = lerpf(one.feet, one.to_feet, pull)
		one.size = lerpf(one.size, one.to_size, pull)
		one.light = lerpf(one.light, one.to_light, glow)
		one.shown = move_toward(one.shown, one.to_shown, delta * config.light_follow * 0.6)
	var night: Vector2 = config.dark_from[_state.step]
	for one: Actor in _props:
		# Dove si scrive è buio: le sagome lì non si vedono.
		one.shown = 1.0 - minf(_dark * 1.15, 1.0) * smoothstep(night.x, night.y, one.x + one.size * 0.2)
		_show(one, 0.0)
	for k: int in _monsters.size():
		_show(_monsters[k], 0.0 if _monsters[k].bones != null else sin(_time * TAU / config.breath_seconds + k * 1.7) * config.breath)
	for one: Actor in _tamers:
		_show(one, 0.0)


func _show(one: Actor, breath: float) -> void:
	one.picture.visible = one.shown > 0.0
	if not one.picture.visible:
		return
	var share: Vector2 = one.picture.texture.get_size()
	var tall: float = one.size * one.room * (1.0 + breath)
	one.picture.size = Vector2(one.size * one.room * share.x / share.y * (1.0 - breath * 0.6), tall)
	one.picture.position = Vector2(one.x - one.picture.size.x * 0.5, one.feet - tall * (1.0 - one.under))
	one.picture.modulate.a = one.shown
	one.material.set_shader_parameter(&"lit", one.light)
	# La luce arriva da dov'è il sole.
	var side: float = clampf((_sun.x - one.x) / 420.0, -1.0, 1.0)
	var thin: float = clampf(240.0 / maxf(one.size, 1.0), 0.4, 1.0)
	one.material.set_shader_parameter(&"rim", Vector2(side * RIM.x, -RIM.y * (1.0 - 0.35 * absf(side))) * thin / one.room)
