class_name CanyonChecksSilhouette
extends RefCounted
## Controlli del passo K3b di docs/PIANO_CANYON.md, compito 6: nella partita vera domatore e
## mostri della squadra, dove terreno o rocce li coprono, si vedono come sagoma chiara, e solo
## lì. Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata.
## Tutto è fermo (i nodi della partita non vanno avanti): le pose le fanno le stesse funzioni
## del gioco, chiamate da qui, e la camera è quella del gioco messa a mano. Ogni caso si
## giudica su due foto dello schermo, con le sagome accese e spente (teach_view), nei tre
## colori. Le due foto si fanno senza il filtro HD-2D e senza interfaccia: ogni CanvasLayer
## della partita è nascosto finché durano questi controlli, e con loro effetti e oggetti.
## Vuole uno schermo.

## Quanti sono: li somma expected() di canyon_game_test.gd.
const CHECKS: int = 66
const LINES: String = "res://data/monsters/%s.tres"
const ELITE: EnemyData = preload("res://data/enemies/earth_elite.tres")
const MASK: Shader = preload("res://shaders/map_figure.gdshader")
const MASK_COLOR: Color = Color(1.0, 0.0, 1.0)
## Di quanto la sagoma delle ossa può differire da quella del disegno intero: la posa è un'altra.
const BONES_ROOM: float = 0.2
## La squadra della prova: il primo ha l'ardore, il secondo all'ultimo stadio è largo in alto.
const TEAM: Array[String] = ["furetto_mascherato", "lumaca_felce", "tartaruga_cyborg"]
## Chi si prova con le ossa, e a quale stadio: uno per linea, i corpi più diversi fra loro.
const BONES: Array[Array] = [["furetto_mascherato", 0], ["furetto_mascherato", 2], ["talpa_geode", 1], ["tartaruga_cyborg", 2], ["tasso_occhi", 2],
	["medusa_ciclope", 2], ["colibri_vortice", 1], ["lumaca_felce", 0], ["lemure", 1]]
const NEWCOMER: String = "colibri_vortice"
const DIGGER: String = "talpa_geode"

## Quanti pixel deve avere una sagoma, o due figure una sull'altra, perché la prova dica qualcosa.
const LEAST: int = 200
## Lo stesso per chi davanti è basso (la capsula, un mostro a terra): ne copre appena un pezzo.
const LOW_LEAST: int = 100
## Dove la figura è coperta, quanti pixel possono restare senza sagoma, in quota della figura.
const MAX_BARE_SHARE: float = 0.01
## Quanti pixel possono cambiare fuori dalla parte coperta, in quota della figura: uno, isolato,
## sull'orlo del disegno. E per un mostro a terra: la riga in cui entra nel terreno.
const MAX_ASTRAY_SHARE: float = 0.0001
## Sull'orlo della figura il taglio del disegno può cadere un pixel più in là fra la maschera e la
## sagoma, che è la stessa figura avvicinata alla camera: dove si chiede "niente fuori posto" se ne
## accettano al più tanti (o la quota qui sopra), e ognuno deve toccare un pixel coperto.
const EDGE_ASTRAY: int = 2
const MAX_BURIED_SHARE: float = 0.01
## Un élite davanti alla roccia non prende nemmeno un pixel della sagoma di chi è dietro, tranne
## dove il suo disegno, più largo del posto che il gioco gli chiede, entra con una punta nella
## pietra: lì non c'è più distanza che la distingua da lei. Per ogni vista il posto peggiore
## trovato (dietro, davanti), di quanto è girata la camera, e quanti pixel può prenderne una
## foto: il peggio misurato in un respiro intero, un passo ogni 1/192 di respiro (8 millesimi di
## secondo), più la metà. Misurati 19, 37, 39 e 72.
const SLIVER_SPOTS: Dictionary[String, Array] = {
	"classica": [Vector2(50.75861, 12.18248), Vector2(50.25861, 15.68248), 0.0],
	"Focus": [Vector2(52.0, 11.799), Vector2(49.8324, 14.66892), 337.5],
	"da vicino": [Vector2(53.1005, 12.09388), Vector2(49.56496, 13.9652), 315.0],
	"alzata": [Vector2(52.0, 11.799), Vector2(49.8324, 14.66892), 337.5],
}
const ELITE_SLIVERS: Dictionary[String, int] = {"classica": 29, "Focus": 56, "da vicino": 59, "alzata": 108}
## Oltre a quello, quanti altri posti dove entra nella pietra si guardano.
const SLIVER_MORE: int = 1
## Le pose in cui si fotografa: dal respiro più basso al più alto, dritto e specchiato. Meno
## dove non prende mai niente.
const BREATHS: int = 13
const FEW_BREATHS: int = 5
## E sempre anche questo respiro: da vicino e specchiato, in un posto solo (chi è dietro), la
## pietra sta a 0,18 dietro una punta del disegno, meno del salto che lo shader chiede (tip_jump),
## e due pixel prendono la sagoma. In un respiro intero succede in 4 pose su 194, uno o due pixel.
## In ogni altro posto, vista o verso il limite è zero anche a questo respiro.
const FAILED_BREATH: float = 43.0 / 64.0
const FAILED_VIEW: String = "da vicino"
const FAILED_SPOT: Vector2 = Vector2(-47.4, -19.3)
const FAILED_ROOM: float = 0.1
const FAILED_SPECKS: int = 2
const SEED: int = 6
## A che punto è il vento della mappa (secondi della sua acqua): piega le piante, che coprono
## qualche pixel. Andrebbe bene qualunque momento fisso: questo è quello che un giro intero
## aveva già, così le righe stampate restano quelle di prima.
const WIND_MOMENT: float = 44.2667
## Quanti pixel di un compagno piegato o steso davanti possono prendere la sagoma, in quota:
## punte del suo disegno più strette di tre pixel, dove lo shader non lo riconosce.
const MAX_STRAY_SHARE: float = 0.001
## Fra la figura che si vede e la sua sagoma, quanti pixel di pietra in colonna al massimo.
const MAX_GAP: int = 1
## Di quanto deve cambiare un pixel (somma dei tre colori su 255) perché ciò che è attaccato a
## un mostro conti come "visto lì", e quanti di quei pixel possono perdersi, in quota.
const SEEN_LEAST: int = 12
const MAX_LOST_SHARE: float = 0.02
## Una parete è un ostacolo di roccia lungo almeno così; gli altri sono massi.
const WALL_LEAST: float = 6.0
const RAY_STEP: float = 0.15
const THREAD: float = 0.1
## A che punto fra chi è coperto e la camera sta chi gli vola davanti: oltre la pietra.
const IN_FLIGHT: float = 0.62
const STONE_ROOM: float = 0.35
## Quanti posti si guardano attorno a ogni unità di roccia, e verso la camera: fin dove di
## fianco (unità), e quanti in profondità.
const RING: int = 24
const FRONTS_ASIDE: float = 1.0
const FRONTS_DEEP: int = 11
const TURNS: int = 16
## Di quanto deve alzarsi la camera, almeno, nei casi in cui si alza (unità).
const RISEN_LEAST: float = 0.3
const RISEN_BY_HAND: float = 1.2
## Il giro attorno a chi sta dietro la pietra, con la camera alzata: gradi a fotogramma, e quanti.
const ORBIT_STEP: float = 1.5
const ORBIT_FRAMES: int = 24
## I punti di una figura che si guardano per scegliere i posti (in larghezza, in alto).
const BODY_POINTS: Vector2i = Vector2i(7, 9)
const PLACES: int = 3
## Per chi, da basso, copre poco: se ne provano di più.
const LOW_PLACES: int = 8
## Un mostro a terra è troppo basso per arrivare davanti alla sagoma sulla pietra: nella prova
## sta su un rialzo alto così (unità), a ridosso della pietra.
const LYING_LIFT: float = 0.8
const APART: float = 0.8
const REGION_ROOM: int = 40
## L'orda in campo aperto: quanti, ed entro quanto dal domatore.
const CROWD: int = 60
const CROWD_AWAY: float = 3.5
## Un fotogramma, e quanti se ne fanno perché una posa sia piena.
const FRAME: float = 1.0 / 60.0
const POSE_FRAMES: int = 24
## Il mouse mosso di scatto: quanti pixel a fotogramma, e per quanti.
const MOUSE: Vector2 = Vector2(90.0, 25.0)
const LOOKS: int = 40
const GLOW: Vector3 = Vector3(0.9, 0.6, 0.2)


class View:
	var name: String
	var tilt: float
	var distance: float

	func _init(called: String, tilted: float, away: float) -> void:
		name = called
		tilt = tilted
		distance = away


## Il disegno di una figura per scegliere i posti: null = la capsula del domatore.
class Drawing:
	var texture: Texture2D = null
	var image: Image = null
	var tall: float = 1.6
	var lean: float = 0.0  # quanto è piegata attorno ai piedi (radianti)
	var flip: bool = false
	## Si cercano solo i posti in cui, più largo di quanto il gioco gli chiede, non entra nella pietra.
	var stays_out: bool = false

	## Vero se è piena in un punto, dai piedi: x a destra, y in alto (unità).
	func is_solid(at: Vector2) -> bool:
		if image == null:
			return absf(at.x) < 0.35 and at.y > 0.05 and at.y < 1.5
		var own: Vector2 = at.rotated(-lean) / tall
		if flip:
			own.x = -own.x
		var pixel := Vector2(own.x * image.get_height() + image.get_width() * 0.5, (1.0 - own.y) * image.get_height())
		return Rect2(Vector2.ZERO, image.get_size()).has_point(pixel) and image.get_pixelv(Vector2i(pixel)).a >= 0.5

	func use(drawn: Texture2D) -> void:
		texture = drawn
		image = drawn.get_image()


## Chi è coperto, chi gli sta davanti (se c'è), e di quanto è girata la camera.
class Place:
	var behind: Vector2
	var front: Vector2
	var turn: float
	var hits: int

	func _init(back: Vector2, before: Vector2, turned: float, count: int) -> void:
		behind = back
		front = before
		turn = turned
		hits = count


## Un posto dietro una roccia dove lei copre un pezzo di una figura, visto da una camera.
class Hidden:
	var behind: Vector2
	var turn: float
	var eye: Vector3
	var basis: Basis  # degli sprite, da lì
	var points := PackedVector3Array()  # i punti coperti della figura
	var depths := PackedFloat32Array()  # quanto stanno dietro la pietra, verso la camera


var _test: CanyonGameTest
var _squad: Squad
var _tamer: Tamer
var _horde: Horde
var _rig: CameraRig
var _bars: MonsterBars
var _shape: MapShape
var _look: MapLook
var _views: Array[View] = []
var _loose: bool = false
# Si cercano i posti in cui la camera, vicino alle rocce, si alza; o quelli in cui non si muove.
var _risen: bool = false
# Di quanto si alza comunque la camera, dove la mappa non basta ad alzarla (unità).
var _forced_rise: float = 0.0
var _shadows: Node3D  # le ombre dell'orda
# I posti coperti già cercati (Array[Hidden]), per roccia, vista e disegno: dipendono solo da
# questi, dalla mappa e da come si alza la camera. E i posti attorno a ogni roccia.
var _known_hidden: Dictionary[Array, Array] = {}
var _known_around: Dictionary[int, PackedVector2Array] = {}


static func run(test: CanyonGameTest) -> void:
	var checks := CanyonChecksSilhouette.new()
	await checks._run(test)


func _run(test: CanyonGameTest) -> void:
	_test = test
	_squad = test._squad
	_tamer = test._tamer
	_horde = test._horde
	_rig = test._rig
	_bars = test.get_node(^"Main/MonsterBars")
	_shape = test._terrain.shape
	_look = _squad.map_look
	_shadows = _horde.get_node(^"Shadows")
	var camera: CameraConfig = _rig.config
	_views = [View.new("classica", camera.tilt_degrees, camera.distance),
			View.new("Focus", camera.focus_tilt_degrees, camera.focus_distance),
			View.new("da vicino", camera.windup_tilt_degrees, camera.windup_distance)]
	var looked := Vector2(_rig._look_turn, _rig._look_tilt)
	# Da solo il gruppo comincia mentre gli shader si preparano ancora: i loro puntini, fermati qui
	# sotto davanti alla camera, resterebbero nelle foto.
	while test.has_node(^"Main/ShaderWarmup") and test.get_node(^"Main/ShaderWarmup").is_processing():
		await test._frames(1)
	# Le stesse foto ogni volta: il caso (che nemici nascono) e gli orologi delle pose (il
	# respiro dell'orda, il battito del contorno, il vento) partono sempre uguali.
	var horde_clock: float = _horde._anim_time
	var wind: float = test._map.water_time()
	seed(SEED)
	_squad._glow_time = 0.0
	test._map.set_water_time(WIND_MOMENT)
	_still_tamer()
	# Fermi tutti, e in scena solo mappa, sole, domatore, squadra, orda e barrette.
	var modes: Dictionary[Node, Node.ProcessMode] = {}
	var seen: Dictionary[Node, bool] = {}
	var kept: Array[Node] = [test._map, test._arena, _rig, _tamer, _squad, _horde, _bars]
	for node: Node in test.get_node(^"Main").get_children():
		modes[node] = node.process_mode
		node.process_mode = Node.PROCESS_MODE_DISABLED
		if &"visible" in node and node not in kept:
			seen[node] = node.get(&"visible")
			node.set(&"visible", false)
	var before: Array[MonsterData] = _squad.monsters.slice(0, 3)
	_clear_horde()
	# Questi controlli misurano i disegni interi; chi ha le ossa ha i suoi, in fondo.
	_squad.on_bones_toggled()
	for i: int in TEAM.size():
		_put_line(i, TEAM[i], 0)
	await _settle()

	_data_checks()
	await _settle()
	for view: View in _views:
		await _covered_checks(view)
	for view: View in _views:
		await _crowd_check(view)
	await _front_checks()
	await _pose_checks()
	await _attached_checks()
	await _change_checks()
	await _absent_checks()
	await _light_check()
	_facing_check()
	await _switch_check()
	await _risen_checks()
	_squad.on_bones_toggled()
	await _bones_checks()

	_clear_horde()
	_horde._anim_time = horde_clock
	test._map.set_water_time(wind)
	randomize()
	for i: int in before.size():
		CanyonChecksSquad._put_line(_squad, i, before[i], 0)
	for i: int in _squad.monsters.size():
		_squad._views[i].visible = not _squad._is_out(i)
	_squad._level_label_left.fill(0.0)
	_bars.on_monster_life_changed(2, 1.0, 1.0)
	_tamer.visible = true
	_tamer._model.stand()
	_tamer._model.set_process(true)
	test._put_tamer(_shape.start)
	_rig._look_turn = looked.x
	_rig._look_tilt = looked.y
	_rig._offset = Vector2.ZERO
	_rig._snap = true
	for node: Node in seen:
		node.set(&"visible", seen[node])
	for node: Node in modes:
		node.process_mode = modes[node]
	await test._seconds(0.5)
	if not test._shots_folder.is_empty():
		await _player_shots()
		for i: int in before.size():
			CanyonChecksSquad._put_line(_squad, i, before[i], 0)
		test._put_tamer(_shape.start)
		_rig._snap = true
		await test._seconds(0.5)


# ---------------------------------------------------------------------------
# I controlli


func _data_checks() -> void:
	var bodies: Array[GeometryInstance3D] = [_tamer._body]
	var good: int = int(_silhouette(_tamer._body) != null and _silhouette(_tamer._body).get_shader_parameter(&"sprite") == null)
	for i: int in 3:
		var sprite: Sprite3D = _squad._view_sprites[i]
		var own: bool = bodies.all(func(other: GeometryInstance3D) -> bool: return _silhouette(other) != _silhouette(sprite))
		good += int(_silhouette(sprite) != null and own and _silhouette(sprite).get_shader_parameter(&"sprite") == sprite.texture)
		bodies.append(sprite)
	_test._check("domatore e mostri hanno ognuno la sua sagoma, col suo disegno", _look != null and good == 4, "%d su 4" % good)
	var plain: MonsterData = (load(LINES % TEAM[0]) as MonsterData).duplicate() as MonsterData
	plain.stages = []
	plain.sprite = null
	_squad.replace_monster(0, plain, 1, null)
	var ball: MeshInstance3D = _squad._views[0].get_node(^"Body")
	_test._check("un mostro senza disegno ha la sagoma della sua sfera", ball.visible and _silhouette(ball) != null
			and _silhouette(ball).get_shader_parameter(&"sprite") == null and _squad._view_sprites[0].material_overlay == null)
	# Senza l'aspetto della mappa (le colline, la brughiera) non c'è niente.
	_squad.map_look = null
	_put_line(0, TEAM[0], 0)
	var bare: bool = _squad._view_sprites[0].material_overlay == null
	_squad.map_look = _look
	_put_line(0, TEAM[0], 0)
	var other := (load("res://scenes/tamer.tscn") as PackedScene).instantiate() as Tamer
	other.map_shape = _shape
	_test.add_child(other)
	bare = bare and other._body.material_overlay == null
	other.free()
	var state: SceneState = (load(CanyonGameTest.GAME) as PackedScene).get_state()
	var given: int = 0
	for node: int in state.get_node_count():
		for property: int in state.get_node_property_count(node):
			given += int(state.get_node_property_name(node, property) == &"map_look")
	_test._check("senza l'aspetto della mappa nessuna sagoma, e la partita vera non ce l'ha", bare and given == 0, "%d" % given)


# Dietro la parete e dietro un masso, un mostro e il domatore.
func _covered_checks(view: View) -> void:
	for wall: bool in [true, false]:
		var rock: String = "la parete" if wall else "un masso"
		for body: GeometryInstance3D in [_squad._view_sprites[0], _tamer._body]:
			var who: String = "domatore" if body == _tamer._body else "mostro"
			var place: Place = _best(view, _drawing(body), int(wall))
			_stand(body, place.behind)
			_aim(view, place.behind, place.turn)
			var covered: MapChecksSilhouette.Covered = await _covered([body], "a_%s_%s_%s" % [who, rock, view.name])
			_test._check("%s: %s dietro %s è una sagoma nel pezzo coperto" % [view.name, who, rock], _is_clean(covered), _camera_told() + covered.told())


# I mostri con le ossa dietro la parete: la sagoma è la sua, girato da una parte e dall'altra,
# e copre quanto quella del disegno intero nello stesso posto.
func _bones_checks() -> void:
	for who: Array in BONES:
		var stage: int = who[1]
		_put_line(0, who[0], stage)
		await _settle()
		var sprite: Sprite3D = _squad._view_sprites[0]
		var place: Place = _best(_views[0], _drawing(sprite), 1)
		var own: bool = _squad._bones_of(0) != null and _silhouette(_squad._bones[0].body.mesh_view) != null
		var told := PackedStringArray()
		var good: bool = own
		for flip: bool in [false, true]:
			var counts := PackedInt32Array()
			for bones: bool in [true, false]:
				if not bones:
					_squad.on_bones_toggled()
				_stand(sprite, place.behind)
				sprite.flip_h = flip
				if bones and own:
					_squad._bones[0].follow(null)
				_aim(_views[0], place.behind, place.turn)
				if bones and own and _squad._bones[0].body.data.floats:
					# Nei movimenti sta già sospeso: per il confronto si rimette all'altezza del disegno.
					sprite.global_position -= sprite.global_basis.y.normalized() * _squad.bones_config.float_in_clips * _squad._sprite_size(0)
				_show([sprite])
				_silhouettes(false)
				var plain: Image = await _grab()
				_silhouettes(true)
				var with: Image = await _grab()
				_save(with, "z_ossa_%s_%d_%s_%s" % [who[0], stage + 1, "ossa" if bones else "disegno", "specchio" if flip else "dritto"])
				counts.append(_count_different(plain, with))
			_squad.on_bones_toggled()
			own = _squad._bones_of(0) != null
			told.append("%d pixel, %d col disegno intero" % [counts[0], counts[1]])
			good = good and counts[1] >= LEAST and absf(counts[0] - counts[1]) <= counts[1] * BONES_ROOM
		_test._check("%s con le ossa, stadio %d, ha la sua sagoma dietro la parete" % [who[0], stage + 1], good, "; ".join(told))


# In campo aperto, tutti in mezzo all'orda vera.
func _crowd_check(view: View) -> void:
	var at: Vector2 = _shape.start
	var bodies: Array[GeometryInstance3D] = [_tamer._body]
	_stand(_tamer._body, at)
	for i: int in 3:
		var sprite: Sprite3D = _squad._view_sprites[i]
		_stand(sprite, at + Vector2.from_angle(TAU * i / 3.0 + 0.5) * 1.8)
		bodies.append(sprite)
	_horde._count = 0
	_horde._anim_time = 0.0
	_horde.spawn(CROWD)
	var random := RandomNumberGenerator.new()
	random.seed = 6
	for i: int in _horde._count:
		_horde._pos[i] = _shape.nearest_inside(at + Vector2.from_angle(random.randf() * TAU) * CROWD_AWAY * sqrt(random.randf()))
	_aim(view, at, 0.0)
	var region: Rect2i = _region(bodies)
	var whole: PackedByteArray = await _mask(bodies, false, region)
	_show(bodies)
	_silhouettes(false)
	_horde.visible = false
	var alone: PackedByteArray = (await _grab()).get_region(region).get_data()
	_horde.visible = true
	var plain: Image = await _grab()
	_silhouettes(true)
	var with: Image = await _grab()
	_save(with, "b_orda_%s" % view.name)
	var crossed: PackedByteArray = plain.get_region(region).get_data()
	var shared: int = 0
	for pixel: int in whole.size():
		shared += int(whole[pixel] == 1 and _differs(alone, crossed, pixel))
	var changed: int = _count_different(plain, with)
	_clear_horde()
	_test._check("%s: in campo aperto in mezzo all'orda nessun pixel diventa sagoma" % view.name, shared >= LEAST and changed == 0,
			"%d nemici, coprono %d pixel di domatore e mostri; cambiati %d" % [CROWD, shared, changed])


# Uno davanti a una roccia, un mostro dietro: la sagoma sta sulla pietra, non su di lui.
func _front_checks() -> void:
	_put_line(1, TEAM[1], 2)
	await _settle()
	await _elite_checks(_views[0])
	for view: View in _views.slice(1):
		await _elite_checks(view)
		await _front_check(view, "un compagno all'ultimo stadio", _squad._view_sprites[1])
		await _front_check(view, "il domatore", _tamer._body, LOW_LEAST)


# Un élite vero davanti a una roccia, un mostro dietro. Dove il suo disegno, più largo del posto
# che il gioco gli chiede, non entra nella pietra: nemmeno un pixel di sagoma su di lui (due in
# una posa nota, FAILED_BREATH). Dove
# ci entra una punta, compreso il posto peggiore trovato, pochi: ELITE_SLIVERS.
func _elite_checks(view: View) -> void:
	var hidden: Drawing = _drawing(_squad._view_sprites[2])
	var clear: Array[Place] = []
	var spot: Array = SLIVER_SPOTS[view.name]
	var entering: Array[Place] = [Place.new(spot[0], spot[1], spot[2], 1)]
	for stays_out: bool in [false, true]:
		var drawing: Drawing = _elite_drawing()
		drawing.stays_out = stays_out
		for place: Place in _places(view, hidden, drawing, -1):
			if clear.any(func(other: Place) -> bool: return other.front == place.front and other.behind == place.behind):
				continue
			if _enters_stone(view, place, drawing):
				if entering.size() <= SLIVER_MORE:
					entering.append(place)
			else:
				clear.append(place)
	if view != _views[0]:  # dalla vista classica i posti che contano sono tutti a ridosso della pietra
		await _front_check(view, "un élite", null, LEAST, 0.0, Callable(), 0.0, false, clear)
	await _front_check(view, "un élite con una punta nella pietra", null, LEAST, 0.0, Callable(), 0.0, false, entering, ELITE_SLIVERS[view.name])


# `least`: quanti pixel della sagoma deve coprire, in tutto. `stray`: quanti pixel suoi possono
# prenderla, in quota. Per un élite: `given`, i posti; `most`, quanti pixel può prenderne una foto.
func _front_check(view: View, who: String, front: GeometryInstance3D, least: int = LEAST, stray: float = 0.0,
		pose: Callable = Callable(), lean: float = 0.0, flip: bool = false, given: Array[Place] = [], most: int = 0) -> void:
	var hidden: Sprite3D = _squad._view_sprites[2 if front != _tamer._body else 1]
	var drawing: Drawing = _drawing(front) if front != null else _elite_drawing()
	drawing.lean = lean
	drawing.flip = flip
	var shared: int = 0  # dove copre il mostro, e il mostro è dietro la pietra
	var own: int = 0
	var tinted: int = 0
	var stone: int = 0
	var bare: int = 0
	var tried: int = 0
	var told := PackedStringArray()
	var places: Array[Place] = given if front == null else _places(view, _drawing(hidden), drawing, -1)
	var worst: int = 0  # nella foto peggiore
	var beyond: int = 0  # foto oltre il limite
	var where: String = ""
	var photos: int = 0
	var known_photos: int = 0
	for place: Place in places:
		_stand(hidden, place.behind)
		var shown: Array[GeometryInstance3D] = [hidden]
		if front != null:
			_stand(front, place.front)
			if pose.is_valid():
				pose.call()
			if absf(lean) > 1.0:
				_squad._views[1].global_position.y += LYING_LIFT
			shown.append(front)
		else:
			_put_elite(place.front)
		_aim(view, place.behind, place.turn)
		var region: Rect2i = _region([hidden])
		var whole: PackedByteArray = await _mask([hidden], false, region)
		var seen: PackedByteArray = await _mask([hidden], true, region)
		var past: PackedByteArray = await _mask([hidden], true, region, false, true)
		# Chi sta davanti dove si vede: la sua maschera, o, per l'élite, disegnato dall'orda, dove
		# l'immagine cambia togliendola.
		var mask := PackedByteArray()
		var without := PackedByteArray()
		if front != null:
			mask = await _mask([front], true, region)
		_show(shown)
		if front == null:
			_silhouettes(false)
			_horde.visible = false
			without = (await _grab()).get_region(region).get_data()
			_horde.visible = true
		var here := Vector2i.ZERO
		var breaths: int = BREATHS if view == _views[2] or most > 0 else FEW_BREATHS
		for n: int in 1 if front != null else 2 * (breaths + 1):
			if front == null:
				var step: int = n % (breaths + 1)
				_pose_elite(FAILED_BREATH if step == breaths else lerpf(-0.25, 0.25, float(step) / (breaths - 1)), n > breaths)
			_silhouettes(false)
			var plain: PackedByteArray = (await _grab()).get_region(region).get_data()
			_silhouettes(true)
			var image: Image = await _grab()
			var with: PackedByteArray = image.get_region(region).get_data()
			var specks: int = 0
			for pixel: int in whole.size():
				var differs: bool = _differs(plain, with, pixel)
				if (mask[pixel] == 1) if front != null else _differs(plain, without, pixel):
					own += 1
					specks += int(differs)
					here.x += int(whole[pixel] == 1 and seen[pixel] == 0)
				elif whole[pixel] == 1 and seen[pixel] == 0 and past[pixel] == 0:
					stone += 1
					bare += int(not differs)
			here.y += specks
			photos += 1
			var known: bool = front == null and view.name == FAILED_VIEW and n == 2 * breaths + 1 and place.behind.distance_to(FAILED_SPOT) < FAILED_ROOM
			known_photos += int(known)
			beyond += int(specks > (maxi(most, FAILED_SPECKS) if known else most))
			if n == 0 or specks > worst:
				_save(image, "c_davanti_%s_%d_%s%s" % [who, tried, view.name, "" if n == 0 else "_peggio"])
			if specks > worst:
				worst = specks
				where = ", la peggiore dietro (%.1f, %.1f) posa %d" % [place.behind.x, place.behind.y, n]
		told.append("(%.1f, %.1f) girata %.0f, alzata %.2f: %d di %d" % [place.behind.x, place.behind.y, place.turn, _rig._rise, here.y, here.x])
		tried += 1
		shared += here.x
		tinted += here.y
		if front == null:
			_clear_horde()
	var title: String = "non prende la sagoma di chi è dietro%s" % ("" if known_photos == 0 else " (al più %d pixel nella posa nota)" % FAILED_SPECKS) if most == 0 \
			else "prende della sagoma di chi è dietro al più %d pixel a foto" % most
	_test._check("%s: %s davanti a una roccia %s" % [view.name, who, title],
			shared >= least and (beyond == 0 if front == null else tinted <= own * stray)
			and stone >= mini(least, LEAST) and bare <= stone * MAX_BARE_SHARE,
			"%d posti, %d foto, %d nella peggiore%s; in tutto tinti %d dei suoi %d pixel; copre %d pixel della sagoma; di fianco, sulla pietra, se ne vedono %d e ne mancano %d (%.2f%%); %s" % [
			tried, photos, worst, where, tinted, own, shared, stone - bare, bare, 100.0 * bare / maxi(stone, 1), "; ".join(told)])


# Piegato, specchiato, a terra: dietro la roccia la sagoma ha quella forma, e davanti niente.
func _pose_checks() -> void:
	var view: View = _views[2]
	var sprite: Sprite3D = _squad._view_sprites[1]
	var fallen: float = deg_to_rad(_squad.config.knocked_out_lean_degrees)
	for pose: Array in [["piegato", _run_right, -0.2, false], ["specchiato", _mirror, 0.0, true], ["a terra", _knock_out, -fallen, false]]:
		var drawing: Drawing = _drawing(sprite)
		drawing.lean = pose[2]
		drawing.flip = pose[3]
		var place: Place = _best(view, drawing, -1)
		_stand(sprite, place.behind)
		(pose[1] as Callable).call()
		var turned: float = sprite.rotation.z
		_aim(view, place.behind, place.turn)
		var covered: MapChecksSilhouette.Covered = await _covered([sprite], "d_%s_%s" % [pose[0], view.name], pose[0] == "a terra")
		var kept: bool = sprite.flip_h == (pose[3] as bool)
		if pose[0] == "a terra":
			kept = sprite.modulate == _squad.config.knocked_out_tint and is_equal_approx(absf(turned), fallen)
		elif pose[0] == "piegato":
			kept = turned < -0.05
		_test._check("un mostro %s dietro la roccia ha la sagoma di quella forma" % pose[0],
				kept and _is_clean(covered, MAX_BURIED_SHARE if pose[0] == "a terra" else MAX_ASTRAY_SHARE),
				"girato di %.0f gradi, tinta %s; %s" % [rad_to_deg(turned), sprite.modulate, covered.told()])
		await _front_check(view, "un mostro %s" % pose[0], sprite, LOW_LEAST if pose[0] == "a terra" else LEAST, MAX_STRAY_SHARE, pose[1], pose[2], pose[3])
	# A terra è steso attorno ai piedi: metà del disegno sta sotto il terreno, e in campo
	# aperto non deve uscirne niente.
	var changed: int = 0
	var buried: int = 0
	for other: View in _views:
		_stand(sprite, _shape.start)
		_knock_out()
		_aim(other, _shape.start, 0.0)
		var region: Rect2i = _region([sprite])
		buried += (await _mask([sprite], false, region)).count(1) - (await _mask([sprite], true, region)).count(1)
		_show([sprite])
		changed += await _tinted()
		_save(await _grab(), "d_a_terra_aperto_%s" % other.name)
	_test._check("un mostro a terra in campo aperto non fa sagoma sotto il terreno", buried >= LEAST and changed == 0,
			"%d pixel sepolti, %d di sagoma" % [buried, changed])
	_get_up()


func _run_right() -> void:
	var data: MonsterData = _squad.monsters[1]
	var step: Vector2 = _squad._screen_right * _squad._move_speed(1) * FRAME
	for n: int in POSE_FRAMES:
		_squad._animate(1, data, step, FRAME)


func _mirror() -> void:
	_squad._view_sprites[1].flip_h = true


func _knock_out() -> void:
	_squad.on_monster_knocked_out(1)
	_squad._lay_down(1, 0.0, 0.0)


func _get_up() -> void:
	_squad.on_monster_revived(1, false)


# Ciò che è attaccato a un mostro: davanti alla pietra resta sopra la sagoma di un altro, e
# attorno a chi è coperto non diventa sagoma.
func _attached_checks() -> void:
	var view: View = _views[2]
	_put_line(0, TEAM[0], 2)
	await _settle()
	var front: Sprite3D = _squad._view_sprites[0]
	_put_line(1, TEAM[1], 2)
	await _settle()
	var hidden: Sprite3D = _squad._view_sprites[1]
	var ardor: MeshInstance3D = _squad._ardor_glows[0]
	var things: Dictionary[String, Node3D] = {
		"il contorno del Focus": _squad._glows[0], "il bagliore dell'ardore": ardor, "l'ombra": _squad._shadows[0]}
	var place: Place = _best(view, _drawing(hidden), -1)
	_stand(hidden, place.behind)
	_stand(front, place.behind)
	_aim(view, place.behind, place.turn)
	_light_up(0)
	# Quello davanti è in volo, oltre la pietra: il suo bagliore cade in mezzo alla sagoma.
	var body: Vector3 = hidden.global_position + _rig.global_basis.y * _drawing(hidden).tall * 0.5
	var before: Vector3 = body.lerp(_rig.global_position, IN_FLIGHT)
	_squad._views[0].global_position += before - ardor.global_position
	for what: String in things:
		if things[what] == _squad._shadows[0]:
			# L'ombra vera sta a terra, dove la sagoma sulla pietra non arriva mai: qui le si dà
			# un terreno piatto a mezz'aria, sotto i piedi di chi vola.
			var look: ShaderMaterial = _squad._shadows[0].material_override
			_squad._views[0].global_position = before
			TerrainData.teach(null, look)
			look.set_shader_parameter(&"feet_height", before.y)
			look.set_shader_parameter(&"ground_height", before.y)
		for other: String in things:
			things[other].visible = false
		var lost: Vector3i = await _under(things[what], [front, hidden], "e_%s" % what)
		_test._check("%s di un mostro davanti alla pietra resta sopra la sagoma di un altro" % what,
				lost.x >= LEAST and lost.z <= lost.y * MAX_LOST_SHARE and lost.y >= LEAST,
				"%d pixel, %d sopra la sagoma, persi %d" % [lost.x, lost.y, lost.z])
	_put_line(0, TEAM[0], 2)
	await _settle()
	front = _squad._view_sprites[0]
	# Il mostro coperto con tutto addosso: cambia solo dove il suo disegno è coperto.
	place = _best(view, _drawing(front), -1)
	_stand(front, place.behind)
	_aim(view, place.behind, place.turn)
	_light_up(0)
	(_squad._views[0].get_node(^"Ring") as Node3D).visible = true
	_squad._shadows[0].visible = true
	_squad.on_monster_leveled_up(0, 9)
	_squad._update_level_labels(0.0)
	_bars.on_monster_positions_changed(_squad._world_positions)
	_bars.on_monster_life_changed(0, 30.0, 100.0)
	await _settle()
	var covered: MapChecksSilhouette.Covered = await _covered([front], "f_tutto_addosso")
	_test._check("ombra, aloni, anello, barra e scritta di chi è coperto non diventano sagoma",
			covered.changed >= LEAST and covered.loose == 0
			and covered.astray <= maxf(EDGE_ASTRAY, covered.whole * MAX_ASTRAY_SHARE),
			"%s; staccati dalla parte coperta %d" % [covered.told(), covered.loose])
	for thing: Array in [["la scritta del livello", _squad._level_labels[0]], ["la barra della vita", _bars._bar_quads[0]]]:
		var node: Node3D = thing[1]
		_show([front])
		var counts := PackedInt32Array()
		for on: bool in [false, true]:
			_silhouettes(on)
			node.visible = true
			var there: Image = await _grab()
			node.visible = false
			counts.append(_count_different(there, await _grab()))
			node.visible = true
		_test._check("%s di chi è coperto si vede ancora" % thing[0],
				counts[0] >= LEAST and counts[1] >= counts[0] * (1.0 - MAX_LOST_SHARE), "%d pixel, %d con la sagoma" % [counts[0], counts[1]])
	_bars.on_monster_life_changed(0, 100.0, 100.0)
	(_squad._views[0].get_node(^"Ring") as Node3D).visible = false
	_squad._level_label_left[0] = 0.0
	_squad._update_level_labels(0.0)
	_put_line(0, TEAM[0], 0)
	await _settle()


# Accende contorno del Focus e ardore del mostro i.
func _light_up(i: int) -> void:
	_squad._glow_amount[i] = 1.0
	_squad._shot_glow_left[i] = 1.0
	_squad._update_glows(0.0)
	_squad._ardor[i] = _squad.monsters[i].ardor_max
	_squad._update_ardor_glows()


# Quanti pixel cambia una cosa accendendola (x), quanti di questi stanno dove c'è la sagoma
# (y), e in quanti di questi con la sagoma accesa non si vede più (z).
func _under(thing: Node3D, shown: Array[GeometryInstance3D], title: String) -> Vector3i:
	_show(shown)
	var pictures: Array[PackedByteArray] = []
	for on: bool in [false, true]:
		_silhouettes(on)
		for there: bool in [false, true]:
			thing.visible = there
			var image: Image = await _grab()
			pictures.append(image.get_data())
			if on and there:
				_save(image, title)
	var count := Vector3i.ZERO
	for pixel: int in pictures[0].size() / 3:
		if _distance(pictures[0], pictures[1], pixel) < SEEN_LEAST:
			continue
		count.x += 1
		if _differs(pictures[0], pictures[2], pixel):
			count.y += 1
			count.z += int(not _differs(pictures[2], pictures[3], pixel))
	return count


# Dopo l'evoluzione, il cambio dalla riserva e un patto la sagoma è quella del disegno nuovo.
func _change_checks() -> void:
	var view: View = _views[2]
	_squad.on_stage_change_requested(0, 1, null)
	await _changed_check(view, "dopo l'evoluzione", 0, _squad.monsters[0].stages[1].sprite)
	var reserve: ReserveSystem = _test.get_node(^"Main/Reserve")
	if reserve.reserve().is_empty():
		_squad.on_recruit_requested(load(LINES % NEWCOMER) as MonsterData)
	var newcomer: int = reserve.reserve()[0]
	_squad.replace_monster(newcomer, load(LINES % NEWCOMER) as MonsterData, 1, null)
	var swapped: bool = reserve.swap(0, newcomer)
	await _changed_check(view, "dopo il cambio dalla riserva", newcomer, _squad.monsters[newcomer].stages[0].sprite, swapped)
	reserve.swap(newcomer, 0)
	_squad.on_pact_accepted(-7, ELITE, null, 0)
	_squad.on_elite_purified(-7, _shape.start, 1.0)
	await _changed_check(view, "dopo un patto", 0, ELITE.monster.stages[0].sprite, _squad.monsters[0] == ELITE.monster)


func _changed_check(view: View, when: String, i: int, wanted: Texture2D, ready: bool = true) -> void:
	await _settle()
	var sprite: Sprite3D = _squad._view_sprites[i]
	var place: Place = _best(view, _drawing(sprite), -1)
	_stand(sprite, place.behind)
	_aim(view, place.behind, place.turn)
	var covered: MapChecksSilhouette.Covered = await _covered([sprite], "g_%s" % when)
	_test._check("%s la sagoma ha la forma nuova" % when,
			ready and sprite.texture == wanted and _silhouette(sprite) != null
			and _silhouette(sprite).get_shader_parameter(&"sprite") == wanted and _is_clean(covered), _camera_told() + covered.told())


# Sotto terra, fuori dal campo e in aria sopra una roccia: niente sagoma.
func _absent_checks() -> void:
	var view: View = _views[2]
	_put_line(0, DIGGER, 1)
	await _settle()
	var sprite: Sprite3D = _squad._view_sprites[0]
	var place: Place = _best(view, _drawing(sprite), -1)
	_stand(sprite, place.behind)
	_aim(view, place.behind, place.turn)
	_show([sprite])
	var there: int = await _tinted()
	_squad._set_underground(0, true, place.behind, true)
	var under: int = await _tinted()
	_squad._set_underground(0, false, place.behind, true)
	var back: int = await _tinted()
	_test._check("sotto terra niente sagoma, e quando esce torna", there >= LEAST and under == 0 and back == there,
			"%d, %d, %d pixel" % [there, under, back])
	_squad._leave_field(0)
	var out: int = await _tinted()
	_squad._enter_field(0, place.behind)
	_squad._update_level_labels(0.0)
	_test._check("in riserva niente sagoma", out == 0, "%d pixel" % out)
	# Il salto vero oltre la roccia, dalla parte coperta verso la camera, visto dal Focus: da
	# più vicino uscirebbe dallo schermo.
	place = _best(_views[1], _drawing(sprite), -1)
	var across: Vector2 = CameraConfig.turn_ground(Vector2.DOWN, place.turn)
	var to: Vector2 = place.behind
	while _shape.is_free(to, false):
		to += across * _shape.cell
	while not _shape.is_free(to, false):
		to += across * _shape.cell
	_stand(sprite, place.behind)
	_aim(_views[1], place.behind, place.turn)
	_squad._start_obstacle_leap(0, place.behind, to)
	var looked: int = 0
	var least: int = 1 << 30  # quanto si vede di lui, al minimo
	var tinted: int = 0
	var last: Vector2 = place.behind
	while _squad._obstacle_leap[0] == 1:
		var at: Vector2 = _squad._advance_obstacle_leap(0, FRAME)
		_squad._place_view(0, at)
		_squad._animate(0, _squad.monsters[0], at - last, FRAME)
		last = at
		if CanyonChecksLeaps.on_rock(_shape, at) and _squad._leap_lift[0] >= _squad._arc_lift(0, 1.0, 2.0, _squad.config.obstacle_leap_height) * 0.99:
			least = mini(least, (await _mask([sprite], true, _region([sprite]))).count(1))
			_show([sprite])
			tinted += await _tinted()
			_save(await _grab(), "h_salto_%d" % looked)
			looked += 1
	_test._check("in salto sopra una roccia niente sagoma", looked > 0 and least >= LEAST and tinted == 0,
			"%d foto, di lui si vedono almeno %d pixel; %d di sagoma" % [looked, least, tinted])


# La luce degli effetti accende il mostro, non la sagoma.
func _light_check() -> void:
	var view: View = _views[2]
	_put_line(0, TEAM[0], 1)
	await _settle()
	var sprite: Sprite3D = _squad._view_sprites[0]
	var place: Place = _best(view, _drawing(sprite), -1)
	_stand(sprite, place.behind)
	_aim(view, place.behind, place.turn)
	_squad.on_effect_lights_changed(PackedVector3Array([Vector3(place.behind.x, place.behind.y, 4.0)]), PackedVector3Array([GLOW]))
	_squad._light_sprite(0)
	var lit: bool = sprite.modulate.r > 1.0
	var covered: MapChecksSilhouette.Covered = await _covered([sprite], "i_luce")
	_squad.on_effect_lights_changed(PackedVector3Array(), PackedVector3Array())
	_squad._light_sprite(0)
	_test._check("la luce degli effetti accende il mostro e non la sagoma", lit and sprite.modulate == Color.WHITE and _is_clean(covered), _camera_told() + covered.told())


# Mentre la camera gira di scatto ogni sprite resta parallelo allo schermo: lo shader delle
# sagome riconosce da questo ciò che non è mappa.
func _facing_check() -> void:
	var most: float = 0.0
	var turned: float = _rig._turn
	_knock_out()
	for n: int in LOOKS:
		_rig.on_looked(MOUSE * (1.0 if n % 8 < 4 else Vector2(1.0, -1.0)))
		_run_one(0)
		_squad._lay_down(1, 0.0, 0.0)
		for i: int in 3:
			most = maxf(most, _squad._view_sprites[i].global_basis.z.angle_to(_rig.global_basis.z))
		most = maxf(most, _horde._quad_basis.z.angle_to(_rig.global_basis.z))
	_get_up()
	turned = absf(_rig._turn - turned)
	_test._check("mentre la camera gira gli sprite restano rivolti a lei", turned > 90.0 and tan(most) < FigureSilhouette.FACING_SLACK * 0.5,
			"girata di %.0f gradi, scarto massimo %.2f, lo shader ne tollera %.2f" % [turned, rad_to_deg(most), rad_to_deg(atan(FigureSilhouette.FACING_SLACK))])


# Col tasto di debug le sagome si spengono e tornano uguali; chi cambia disegno, o entra in campo,
# mentre sono spente resta senza.
func _switch_check() -> void:
	var view: View = _views[2]
	_put_line(0, TEAM[0], 0)
	await _settle()
	var sprite: Sprite3D = _squad._view_sprites[0]
	var place: Place = _best(view, _drawing(sprite), 1)
	_stand(sprite, place.behind)
	_aim(view, place.behind, place.turn)
	_show([sprite])
	var there: int = await _tinted()
	var before: Image = await _grab()
	await _press_switch()
	var off: Image = await _grab()
	var bare: bool = _tamer._body.material_overlay == null and _squad._view_sprites.all(func(other: Sprite3D) -> bool: return other.material_overlay == null)
	var hidden: int = _count_different(before, off)
	var left: int = await _tinted()
	await _press_switch()
	var again: int = await _tinted()
	var same: int = _count_different(before, await _grab())
	_test._check("col tasto le sagome si spengono, e tornano uguali", there >= LEAST and bare and hidden == there and left == 0 and again == there and same == 0,
			"%d pixel; spente: ne cambiano %d, di sagoma ne restano %d; riaccese %d, diversi %d" % [there, hidden, left, again, same])
	await _press_switch()
	_squad.on_stage_change_requested(0, 1, null)
	await _settle()
	var kept: bool = _squad._view_sprites[0].texture == _squad.monsters[0].stages[1].sprite and _squad._view_sprites[0].material_overlay == null
	_put_line(1, NEWCOMER, 0)
	kept = kept and _squad._view_sprites[1].material_overlay == null
	_stand(sprite, place.behind)
	_aim(view, place.behind, place.turn)
	_show([sprite])
	left = await _tinted()
	await _press_switch()
	var back: int = await _tinted()
	_test._check("chi cambia disegno mentre sono spente resta senza, e la sagoma nuova arriva riaccendendole",
			kept and left == 0 and back >= LEAST and _silhouette(sprite) != null and _silhouette(sprite).get_shader_parameter(&"sprite") == sprite.texture,
			"%d pixel, poi %d" % [left, back])
	_put_line(0, TEAM[0], 1)
	await _settle()


# Il tasto vero (F11): il nodo che lo ascolta qui è fermo come tutti, e si risveglia per lui.
func _press_switch() -> void:
	var key: Node = _test.get_node(^"Main/SilhouetteKey")
	key.process_mode = Node.PROCESS_MODE_INHERIT
	await _test._key(KEY_F11)
	key.process_mode = Node.PROCESS_MODE_DISABLED
	await _settle()


# Accanto alle rocce, da vicino, la camera si alza e si inclina di più: chi è dietro si vede
# come sagoma, e chi è davanti non la prende, nemmeno girandogli attorno.
func _risen_checks() -> void:
	var view: View = _views[2]
	_put_line(1, TEAM[1], 2)
	await _settle()
	_risen = true
	for wall: bool in [true, false]:
		var sprite: Sprite3D = _squad._view_sprites[0]
		# Alla parete la camera si alza da sola; accanto ai massi, su questa mappa, mai quando
		# il masso copre chi si guarda: da qui in poi la si alza a mano, come farebbe lei.
		_forced_rise = 0.0 if wall else RISEN_BY_HAND
		var place: Place = _best(view, _drawing(sprite), int(wall))
		_stand(sprite, place.behind)
		_aim(view, place.behind, place.turn)
		var rock: String = "la parete" if wall else "un masso"
		var covered: MapChecksSilhouette.Covered = await _covered([sprite], "l_alzata_%s" % rock)
		_test._check("con la camera alzata: un mostro dietro %s è una sagoma nel pezzo coperto" % rock,
				_rig._rise >= RISEN_LEAST and _is_clean(covered), _camera_told() + covered.told())
	var alto := View.new("alzata", view.tilt, view.distance)
	await _elite_checks(alto)
	await _front_check(alto, "un compagno all'ultimo stadio", _squad._view_sprites[1])
	await _orbit_check(alto, "un élite", null)
	await _orbit_check(alto, "un compagno all'ultimo stadio", _squad._view_sprites[1])
	_forced_rise = 0.0
	_risen = false


func _orbit_check(view: View, who: String, front: GeometryInstance3D) -> void:
	var hidden: Sprite3D = _squad._view_sprites[2]
	var drawing: Drawing = _drawing(front) if front != null else _elite_drawing()
	var place: Place = _best(view, _drawing(hidden), -1, drawing)
	_stand(hidden, place.behind)
	var shown: Array[GeometryInstance3D] = [hidden]
	if front != null:
		_stand(front, place.front)
		shown.append(front)
	else:
		_put_elite(place.front)
	_aim(view, place.behind, place.turn - ORBIT_STEP * ORBIT_FRAMES * 0.5)
	var lifted: int = 0
	var most: float = 0.0
	var tinted: int = 0
	var own: int = 0
	var drawn: int = 0
	var worst: String = ""
	for n: int in ORBIT_FRAMES:
		# Come fa la camera a ogni fotogramma: gira, e la salita la segue con dolcezza.
		_rig._turn += ORBIT_STEP
		_rig._follow_rise(_rig._eye_at(Vector2.ZERO, view.tilt, _rig._turn, view.distance), 1.0 - exp(-_rig.free_config.roof_follow * FRAME))
		_rig._rise = maxf(_rig._rise, _forced_rise)
		_rig._apply()
		for sprite: Sprite3D in _squad._view_sprites:
			most = maxf(most, sprite.global_basis.z.angle_to(_rig.global_basis.z))
		most = maxf(most, _horde._quad_basis.z.angle_to(_rig.global_basis.z))
		if front == null:
			# E intanto respira.
			_pose_elite(n * FRAME / _horde.anim_config.breath_seconds, false)
		lifted += int(_rig._rise >= RISEN_LEAST)
		# La sagoma non esce dal riquadro del mostro coperto.
		var region: Rect2i = _region([hidden])
		_show(shown)
		_silhouettes(false)
		var plain: PackedByteArray = (await _grab()).get_region(region).get_data()
		var before := PackedByteArray()
		if front != null:
			before = await _mask([front], true, region)
			_show(shown)
		else:
			_horde.visible = false
			var without: PackedByteArray = (await _grab()).get_region(region).get_data()
			_horde.visible = true
			before.resize(plain.size() / 3)
			for pixel: int in before.size():
				before[pixel] = int(_differs(plain, without, pixel))
		_silhouettes(true)
		var image: Image = await _grab()
		var with: PackedByteArray = image.get_region(region).get_data()
		var here: int = 0
		for pixel: int in before.size():
			own += before[pixel]
			if _differs(plain, with, pixel):
				drawn += 1
				here += before[pixel]
		tinted += here
		if here > 0:
			worst += " %d a %.0f gradi" % [here, _rig._turn]
		if n % 8 == 4:
			_save(image, "m_giro_%s_%d" % [who, n])
	if front == null:
		_clear_horde()
	_test._check("girando con la camera alzata nessun pixel di %s diventa sagoma, anche se non sempre la copre, e gli sprite restano rivolti a lei" % who,
			lifted >= ORBIT_FRAMES / 2 and drawn >= LEAST and tinted == 0 and tan(most) < FigureSilhouette.FACING_SLACK * 0.5,
			"%d fotogrammi, alzata in %d; %d pixel di sagoma, tinti %d dei suoi %d%s; scarto massimo %.2f gradi" % [
			ORBIT_FRAMES, lifted, drawn, tinted, own, worst, rad_to_deg(most)])


# Due foto come le vede il giocatore, col filtro e l'interfaccia (solo con --shots): un mostro
# dietro la parete nel Focus vero, e nella carica di una raffica vera.
func _player_shots() -> void:
	CanyonChecksMoves._give(_squad, 0, "lemure", [CanyonChecksMoves.RAILSHOT])
	await _settle()
	var aim: AimPreview = _test.get_node(^"Main/AimPreview")
	var slot: int = CanyonChecksMoves._slot(_squad, 0, CanyonChecksMoves.RAILSHOT)
	var turn: float = _rig._look_turn
	var charging: Array[bool] = [false]  # la carica vera, passata la presentazione
	var note: Callable = func(active: bool) -> void: charging[0] = active
	_test._time.windup_changed.connect(note)
	for title: String in ["Focus", "raffica"]:
		var place: Place = _best(_views[1 if title == "Focus" else 2], _drawing(_squad._view_sprites[0]), 1)
		var away: Vector2 = CameraConfig.turn_ground(Vector2.UP, place.turn)
		var beside: Vector2 = _shape.nearest_free(place.behind + away * 3.0 + away.orthogonal() * 2.0, false)
		await CanyonChecksAim._open_with(_test, PackedVector2Array([place.behind, beside, beside + away]))
		_rig._look_turn = place.turn
		_rig.on_spotlight_changed(0, 0.0)
		_rig._snap = true
		await _test._seconds(1.0)
		if title == "Focus":
			_save(await _grab(), "z_filtro_Focus")
			print("     foto col filtro, Focus: ", _camera_told())
		elif await CanyonChecksAim._aim_at(_test, aim, slot, place.behind + away * CanyonChecksAim.WITHIN):
			CanyonChecksAim._confirm(aim)
		_squad.set_process(true)
		await _test._key(KEY_SPACE)
		var limit: float = _test._clock + CanyonChecksAim.BURST_LIMIT
		var taken: bool = false
		while (_test._time._burst_lock or _rig.mode() != CameraRig.Mode.CLASSIC) and _test._clock < limit:
			await _test._frames(1)
			if title == "raffica" and not taken and charging[0] and _rig._phase_time > 0.3:
				taken = true
				_save(await _grab(), "z_filtro_raffica")
				print("     foto col filtro, raffica: ", _camera_told())
		await _test._seconds(1.0)
	_test._time.windup_changed.disconnect(note)
	_rig._look_turn = turn


func _run_one(i: int) -> void:
	_squad._animate(i, _squad.monsters[i], _squad._screen_right * _squad._move_speed(i) * FRAME, FRAME)


# ---------------------------------------------------------------------------
# Le figure


static func _silhouette(body: GeometryInstance3D) -> ShaderMaterial:
	return body.material_overlay as ShaderMaterial


func _put_line(i: int, line: String, stage: int) -> void:
	CanyonChecksSquad._put_line(_squad, i, load(LINES % line) as MonsterData, stage)


# Il domatore fermo in una posa sola, qualunque cosa stesse facendo: senza, resta un po' del
# movimento di prima (sfumato, piegato, girato, col cappotto mosso), e da solo o dopo altri gruppi la figura è un'altra.
func _still_tamer() -> void:
	var model: TamerModel = _tamer._model
	model._over = &""
	model._lean = Vector2.ZERO
	model._lean_speed = Vector2.ZERO
	model._model.basis = Basis.IDENTITY
	model._player.stop()
	model._skeleton.reset_bone_poses()
	model.face_now(Vector2.DOWN)
	# Il vento fra le falde del cappotto.
	model._cloth._clock = 0.0
	model.hold(TamerModel.IDLE, 0.0)


# Il riquadro di uno Sprite3D (get_aabb) cambia solo al fotogramma dopo.
func _settle() -> void:
	for n: int in 3:
		await RenderingServer.frame_post_draw


# I piedi in un punto, nella posa di riposo.
func _stand(body: GeometryInstance3D, at: Vector2) -> void:
	if body == _tamer._body:
		_test._put_tamer(at)
		return
	var i: int = _squad._view_sprites.find(body)
	if _squad._is_down(i):
		_squad.on_monster_revived(i, false)
	_squad._lean[i] = 0.0
	_squad._breath_time[i] = 0.0
	_squad._hop_phase[i] = 0.0
	_squad._move_blend[i] = 0.0
	_squad._world_positions[i] = at
	_squad._place_view(i, at)
	var sprite: Sprite3D = body as Sprite3D
	sprite.position = Vector3.ZERO
	sprite.scale = Vector3.ONE
	sprite.rotation.z = 0.0
	sprite.flip_h = false


# In scena solo queste; il resto di ciò che è attaccato a loro resta com'è.
func _show(shown: Array[GeometryInstance3D]) -> void:
	_tamer.visible = _tamer._body in shown
	for i: int in _squad._views.size():
		_squad._views[i].visible = _squad._view_sprites[i] in shown


func _silhouettes(on: bool) -> void:
	FigureSilhouette.teach_view(_silhouette(_tamer._body), on)
	for sprite: Sprite3D in _squad._view_sprites:
		FigureSilhouette.teach_view(_silhouette(sprite), on)
	for i: int in _squad._view_sprites.size():
		if _squad._bones_of(i) != null:
			FigureSilhouette.teach_view(_silhouette(_squad._bones[i].body.mesh_view), on)


# Un élite vero, chiesto all'orda come fa la partita, coi piedi in un punto.
func _put_elite(at: Vector2) -> void:
	# Il domatore, dov'era rimasto, lo scosterebbe: nessuno gli entra dentro.
	_test._put_tamer(_shape.start)
	_horde.on_elite_requested(ELITE)
	_horde._pos[_horde._count - 1] = at
	_shadows.visible = false


# La posa dell'élite: a che punto è il respiro (giri), e se è specchiato. Nel gioco il respiro
# va con l'orologio dell'orda e il verso con dove sta il domatore.
func _pose_elite(breath: float, mirrored: bool) -> void:
	_horde._anim_time = breath * _horde.anim_config.breath_seconds
	_horde._update_enemies(0.0)
	_horde._buffer[(_horde._count - 1) * Horde.STRIDE + 16] = float(mirrored)
	_horde._multimesh.buffer = _horde._buffer


func _clear_horde() -> void:
	_test._empty_horde()
	_horde._update_enemies(0.0)
	_shadows.visible = true


# ---------------------------------------------------------------------------
# I posti


func _drawing(body: GeometryInstance3D) -> Drawing:
	var drawing := Drawing.new()
	if body is Sprite3D:
		var i: int = _squad._view_sprites.find(body)
		drawing.use((body as Sprite3D).texture)
		drawing.tall = _squad._sprite_size(i)
	return drawing


func _elite_drawing() -> Drawing:
	var drawing := Drawing.new()
	drawing.use(ELITE.draw_sprite())
	drawing.tall = ELITE.sprite_size
	return drawing


func _best(view: View, own: Drawing, wall: int, other: Drawing = null) -> Place:
	var found: Array[Place] = _places(view, own, other, wall)
	if found.is_empty():
		return Place.new(_shape.start, _shape.start, 0.0, 0)
	return found[0]


# I posti dietro una roccia dove `own` è più coperto; con `other`, dove `other`, davanti alla
# roccia, ne copre di più la sagoma lasciandone vedere un pezzo di fianco. Tutti posti dove nel
# gioco si può stare, con la camera ferma alla sua quota o, se _risen, alzata. `wall`: 1 solo le pareti, 0 solo i massi, -1 tutte le rocce.
func _places(view: View, own: Drawing, other: Drawing, wall: int) -> Array[Place]:
	var low: bool = other != null and (other.image == null or absf(other.lean) > 1.0)
	var lying: bool = low and other.image != null
	var found: Array[Place] = []
	for k: int in _shape.obstacles.size():
		var rock: MapObstacle = _shape.obstacles[k]
		if rock.kind != MapObstacle.Kind.ROCK or (wall >= 0 and int(_length(rock) >= WALL_LEAST) != wall):
			continue
		for spot: Hidden in _hidden_behind(k, view, own):
			if other == null:
				found.append(Place.new(spot.behind, spot.behind, spot.turn, spot.points.size()))
				continue
			for front: Vector2 in _fronts(spot.behind, spot.turn, 0.25 if low else 0.5, lying):
				var stands := Vector3(front.x, _shape.height_at(front) + (LYING_LIFT if lying else 0.0), front.y)
				var hits: int = 0
				for n: int in spot.points.size():
					if (stands - spot.points[n]).dot(spot.basis.z) > spot.depths[n] and _crosses(spot.points[n], spot.eye, stands, spot.basis, other):
						hits += 1
				if hits > 0:
					# Chi arriva in alto coprirebbe tutto: ne deve restare fuori un pezzo.
					found.append(Place.new(spot.behind, front, spot.turn, hits if low else mini(hits, spot.points.size() - hits)))
	found.sort_custom(func(a: Place, b: Place) -> bool: return a.hits > b.hits)
	if low and not lying and not _loose and not _risen:
		# Dove copre la pietra vera sono pochissimi: si guarda dove lo dice la tabella.
		_loose = true
		var others: Array[Place] = _places(view, own, other, wall)
		_loose = false
		return others
	var chosen: Array[Place] = []
	for place: Place in found:
		if other != null and other.stays_out and chosen.size() < PLACES and _enters_stone(view, place, other):
			continue
		if chosen.size() < (LOW_PLACES if low and not lying else PLACES) and chosen.all(func(near: Place) -> bool: return near.behind.distance_to(place.behind) > APART):
			chosen.append(place)
	return chosen


# I posti dietro la roccia numero `k` dove copre un pezzo di `own`, cercati una volta sola.
func _hidden_behind(k: int, view: View, own: Drawing) -> Array[Hidden]:
	var key: Array = [k, view.tilt, view.distance, own.texture, own.tall, own.lean, own.flip, _loose, _risen, _forced_rise]
	if _known_hidden.has(key):
		return _known_hidden[key]
	# I punti pieni di chi sta dietro, rispetto ai piedi.
	var body := PackedVector2Array()
	for step: int in BODY_POINTS.x * BODY_POINTS.y:
		var share := Vector2((step % BODY_POINTS.x + 0.5) / BODY_POINTS.x - 0.5, (step / BODY_POINTS.x + 0.5) / BODY_POINTS.y)
		var at: Vector2 = (share * own.tall).rotated(own.lean)
		if at.y > 0.0 and own.is_solid(at):
			body.append(at)
	if not _known_around.has(k):
		_known_around[k] = _around(_shape.obstacles[k])
	var spots: Array[Hidden] = []
	for behind: Vector2 in _known_around[k]:
		for n: int in TURNS:
			var turn: float = 360.0 * n / TURNS
			var feet := Vector3(behind.x, _shape.height_at(behind), behind.y)
			var seen_from: Vector4 = _eye_of(view, feet, turn)
			if (seen_from.w < RISEN_LEAST) if _risen else (seen_from.w > 0.0):
				continue
			var spot := Hidden.new()
			spot.behind = behind
			spot.turn = turn
			spot.eye = Vector3(seen_from.x, seen_from.y, seen_from.z)
			var back: Vector3 = spot.eye - feet
			spot.basis = CameraConfig.sprite_basis(rad_to_deg(atan2(back.y, Vector2(back.x, back.z).length())), turn)
			for point: Vector2 in body:
				var at: Vector3 = feet + spot.basis.x * point.x + (Vector3.UP if own.image == null else spot.basis.y) * point.y
				var depth: float = _stone_depth(at, spot.eye)
				if depth < INF:
					spot.points.append(at)
					spot.depths.append(depth * spot.basis.z.dot(at.direction_to(spot.eye)))
			if not spot.points.is_empty():
				spots.append(spot)
	_known_hidden[key] = spots
	return spots


# Se il disegno di chi sta davanti entra nella pietra: una sua punta, dove la tocca, non si
# distingue più da lei, e può prendere qualche pixel di sagoma.
func _enters_stone(view: View, place: Place, other: Drawing) -> bool:
	var feet := Vector3(place.behind.x, _shape.height_at(place.behind), place.behind.y)
	var seen_from: Vector4 = _eye_of(view, feet, place.turn)
	var back: Vector3 = Vector3(seen_from.x, seen_from.y, seen_from.z) - feet
	var basis: Basis = CameraConfig.sprite_basis(rad_to_deg(atan2(back.y, Vector2(back.x, back.z).length())), place.turn)
	var stands := Vector3(place.front.x, _shape.height_at(place.front), place.front.y)
	for n: int in 400:
		var point := Vector2((n % 20 + 0.5) / 20.0 - 0.5, (n / 20 + 0.5) / 20.0) * other.tall
		var at: Vector3 = stands + basis.x * point.x + basis.y * point.y
		if other.is_solid(point) and _is_stone(Vector2(at.x, at.z), at.y):
			return true
	return false


# Se la linea da un punto all'occhio passa per il disegno di chi sta coi piedi in `stands`.
static func _crosses(at: Vector3, eye: Vector3, stands: Vector3, basis: Basis, other: Drawing) -> bool:
	var normal: Vector3 = basis.z
	var way: Vector3 = eye - at
	var share: float = (stands - at).dot(normal) / way.dot(normal)
	if share <= 0.0 or share >= 1.0:
		return false
	var there: Vector3 = at + way * share - stands
	var point := Vector2(there.dot(basis.x), there.dot(basis.y))
	return point.y > 0.0 and other.is_solid(point)


# A che distanza da un punto, andando verso l'occhio, comincia la pietra che lo copre (INF =
# non è coperto). Più vicino del margine non conta, e nemmeno un filo.
func _stone_depth(at: Vector3, eye: Vector3) -> float:
	var length: float = at.distance_to(eye)
	var depth: float = _look.silhouette_margin
	while depth < length:
		var p: Vector3 = at.move_toward(eye, depth)
		if p.y > _shape.roof_max:
			return INF
		if _is_stone(Vector2(p.x, p.z), p.y + THREAD):
			return depth
		depth += RAY_STEP
	return INF


# Vero se la pietra arriva a quella quota anche lì attorno: la tabella è più larga di lei.
func _is_stone(p: Vector2, height: float) -> bool:
	if _shape.roof_at(p) <= height:
		return false
	if _loose:
		return true
	for side: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		if _shape.roof_at(p + side * STONE_ROOM) <= height:
			return false
	return true


# I posti liberi contro una roccia, tutto attorno.
func _around(rock: MapObstacle) -> PackedVector2Array:
	var out := PackedVector2Array()
	var known: Dictionary[Vector2, bool] = {}
	for on: Vector2 in _along(rock):
		for n: int in RING:
			var at: Vector2 = _shape.nearest_free(on + Vector2.from_angle(TAU * n / RING) * rock.radius, false)
			var near: Vector2 = at.snappedf(0.25)
			if not known.has(near):
				known[near] = true
				out.append(at)
	return out


# I posti liberi verso la camera, da vicino a più lontano, anche di fianco. Chi è steso (`lying`)
# anche più vicino alla pietra di quanto il gioco permetta.
func _fronts(behind: Vector2, turn: float, aside: float, lying: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var wide: int = 2 * roundi(FRONTS_ASIDE / aside) + 1
	for n: int in wide * FRONTS_DEEP:
		var step := Vector2((n % wide - wide / 2) * aside, 1.5 + (n / wide) * 0.25)
		var at: Vector2 = behind + CameraConfig.turn_ground(step, turn)
		if _shape.is_free(at, false) or (lying and _shape.roof_at(at) - _shape.height_at(at) < THREAD):
			out.append(at)
	return out


# Dove sta davvero l'occhio di una vista che guarda un punto, e di quanto si è alzato.
func _eye_of(view: View, feet: Vector3, turn: float) -> Vector4:
	var eye: Vector3 = feet + CameraConfig.sprite_basis(view.tilt, turn).z * view.distance
	var rise: float = maxf(_shape.eye_floor_at(Vector2(eye.x, eye.z)) + _rig.free_config.ground_margin - eye.y, 0.0)
	rise = maxf(rise, _forced_rise)
	return Vector4(eye.x, eye.y + rise, eye.z, rise)


static func _length(rock: MapObstacle) -> float:
	var length: float = 0.0
	for i: int in rock.points.size() - 1:
		length += rock.points[i].distance_to(rock.points[i + 1])
	return length


# Un punto ogni unità lungo la roccia.
static func _along(rock: MapObstacle) -> PackedVector2Array:
	var out := PackedVector2Array([rock.points[0]])
	for i: int in rock.points.size() - 1:
		var pieces: int = ceili(rock.points[i].distance_to(rock.points[i + 1]))
		for piece: int in pieces:
			out.append(rock.points[i].lerp(rock.points[i + 1], float(piece + 1) / pieces))
	return out


# ---------------------------------------------------------------------------
# La camera e le foto


# La camera del gioco, con l'inclinazione e la distanza di una vista, puntata sui piedi di chi
# sta in un punto. Manda i suoi segnali: sprite, orda, barrette e oggetti si girano da soli.
func _aim(view: View, at: Vector2, turn: float) -> void:
	_rig._tamer = at
	_rig._offset = Vector2.ZERO
	_rig._tilt = view.tilt
	_rig._distance = view.distance
	_rig._turn = turn
	_rig._look_turn = turn
	_rig._punch = 0.0
	_rig._shake_left = 0.0
	_rig._lift = _shape.height_at(at)
	# La salita sopra le rocce scende solo in _process, che qui è fermo: si riparte da zero.
	_rig._rise = _forced_rise
	_rig._apply()
	_horde._update_enemies(0.0)


# Da dove guarda adesso: di quanto si è alzata, e l'inclinazione vera.
func _camera_told() -> String:
	return "[camera alzata di %.2f, inclinata di %.1f] " % [_rig._rise, _rig.eye_tilt()]


func _grab() -> Image:
	return await MapViewMeasure.grab(_test.get_viewport())


func _save(image: Image, title: String) -> void:
	if not _test._shots_folder.is_empty():
		image.save_png(_test._shots_folder.path_join("sagoma_%s.png" % title.replace(" ", "_").replace("'", "_")))


# Il riquadro dello schermo che contiene dei corpi, con un po' di spazio attorno.
func _region(bodies: Array[GeometryInstance3D]) -> Rect2i:
	var low := Vector2.INF
	var high := -Vector2.INF
	for body: GeometryInstance3D in bodies:
		var bounds: AABB = body.get_aabb()
		for corner: int in 8:
			var at: Vector2 = _rig.unproject_position(body.global_transform * bounds.get_endpoint(corner))
			low = low.min(at)
			high = high.max(at)
	return Rect2i(Rect2(low, high - low).grow(REGION_ROOM)).intersection(Rect2i(Vector2i.ZERO, _test.get_viewport().size))


# Dove stanno i corpi nel riquadro: 1 per pixel. Senza la mappa è tutta la figura, con la
# mappa solo la parte che si vede; `with_ground` toglie le rocce e lascia il terreno. Senza
# ciò che hanno attaccato. `by_margin`: la figura avvicinata all'occhio del margine delle sagome, e la mappa
# senza piante; ciò che ne manca lo copre una pietra, da più lontano del margine.
func _mask(bodies: Array[GeometryInstance3D], with_map: bool, region: Rect2i, with_ground: bool = false, by_margin: bool = false) -> PackedByteArray:
	_show(bodies)
	_silhouettes(false)
	var away: Array[Node3D] = [_horde, _bars]
	var own: Array[Material] = []
	var places: Array[Transform3D] = []
	for body: GeometryInstance3D in bodies:
		var paint := ShaderMaterial.new()
		paint.shader = MASK
		# Il domatore ha un davanti e un rovescio, e il gioco il rovescio non lo disegna (cull_back
		# in tamer_model.gdshader): le falde del cappotto viste da dentro non sono figura.
		if body == _tamer._body:
			paint.shader = Shader.new()
			paint.shader.code = MASK.code.replace("cull_disabled", "cull_back")
		paint.set_shader_parameter(&"flat_color", MASK_COLOR)
		if body is Sprite3D:
			paint.set_shader_parameter(&"sprite", (body as Sprite3D).texture)
		own.append(body.material_override)
		places.append(body.global_transform)
		if by_margin:
			var eye: Vector3 = _rig.global_position
			var nearer: float = 1.0 - _look.silhouette_margin / (eye - body.global_position).dot(_rig.global_basis.z)
			body.global_transform = Transform3D(body.global_basis.scaled(Vector3.ONE * nearer), eye + (body.global_position - eye) * nearer)
		body.material_override = paint
		for part: Node in body.get_children() + body.get_parent().get_children():
			if part is Node3D and part != body:
				away.append(part)
	for label: Label3D in _squad._level_labels:
		away.append(label)
	# La luce ai piedi del domatore passa sopra le suole.
	away.append(_tamer._model.feet_light())
	if by_margin:
		away.append(_test._props)
	if with_ground:
		for rocks: Node in _test._map.find_children("Rocks_*", "", true, false):
			away.append(rocks)
	elif not with_map:
		away.append(_test._map)
	away = away.filter(func(node: Node3D) -> bool: return node.visible)
	for node: Node3D in away:
		node.visible = false
	var image: Image = (await _grab()).get_region(region)
	for node: Node3D in away:
		node.visible = true
	for k: int in bodies.size():
		bodies[k].material_override = own[k]
		if by_margin:
			bodies[k].global_transform = places[k]
	var mask := PackedByteArray()
	mask.resize(region.size.x * region.size.y)
	for pixel: int in MapViewMeasure.void_pixels(image):
		mask[pixel] = 1
	return mask


# Confronta le due foto, con le sagome e senza (vedi MapChecksSilhouette.Covered). Un pixel che
# cambia fuori dalla parte coperta conta come fuori posto, in tutta l'immagine. `with_ground`:
# ciò che il terreno nasconde non è coperto ma sepolto.
func _covered(bodies: Array[GeometryInstance3D], title: String, with_ground: bool = false) -> MapChecksSilhouette.Covered:
	var region: Rect2i = _region(bodies)
	var whole: PackedByteArray = await _mask(bodies, false, region, with_ground)
	var seen: PackedByteArray = await _mask(bodies, true, region)
	_show(bodies)
	_silhouettes(false)
	var plain_image: Image = await _grab()
	_silhouettes(true)
	var with_image: Image = await _grab()
	_save(plain_image, title + "_senza")
	_save(with_image, title)
	var plain: PackedByteArray = plain_image.get_region(region).get_data()
	var with: PackedByteArray = with_image.get_region(region).get_data()
	var tint := Vector3(_look.silhouette_ally.r8, _look.silhouette_ally.g8, _look.silhouette_ally.b8)
	# 0 niente, 1 la figura si vede, 2 sagoma, 3 coperta e senza sagoma.
	var kinds := PackedByteArray()
	kinds.resize(whole.size())
	var result := MapChecksSilhouette.Covered.new()
	for pixel: int in whole.size():
		var is_covered: bool = whole[pixel] == 1 and seen[pixel] == 0
		result.whole += whole[pixel]
		result.seen += seen[pixel]
		kinds[pixel] = 1 if seen[pixel] == 1 else (3 if is_covered else 0)
		if not _differs(plain, with, pixel):
			continue
		result.changed += 1
		if not is_covered:
			result.astray += 1
			result.loose += int(not _touches_covered(whole, seen, pixel, region.size))
			continue
		kinds[pixel] = 2
		if MapChecksSilhouette._is_tinted(plain, with, pixel * 3, tint, _look.silhouette_alpha):
			result.right += 1
		else:
			result.off += 1
	result.bare = kinds.count(3)
	result.gap = MapChecksSilhouette._tallest_gap(kinds, region.size.x)
	plain_image.fill_rect(region, Color.BLACK)
	with_image.fill_rect(region, Color.BLACK)
	var far: int = _count_different(plain_image, with_image)
	result.changed += far
	result.astray += far
	result.loose += far
	return result


# Vero se uno degli otto pixel attorno è una parte coperta della figura.
static func _touches_covered(whole: PackedByteArray, seen: PackedByteArray, pixel: int, size: Vector2i) -> bool:
	var at := Vector2i(pixel % size.x, pixel / size.x)
	for y: int in range(maxi(at.y - 1, 0), mini(at.y + 2, size.y)):
		for x: int in range(maxi(at.x - 1, 0), mini(at.x + 2, size.x)):
			if whole[y * size.x + x] == 1 and seen[y * size.x + x] == 0:
				return true
	return false


static func _is_clean(covered: MapChecksSilhouette.Covered, stray: float = MAX_ASTRAY_SHARE) -> bool:
	return (covered.right >= LEAST and covered.astray <= covered.whole * stray and covered.off == 0 and covered.gap <= MAX_GAP
			and covered.bare <= covered.whole * MAX_BARE_SHARE)


# Quanti pixel dello schermo cambiano accendendo le sagome, in scena com'è.
func _tinted() -> int:
	_silhouettes(false)
	var plain: Image = await _grab()
	_silhouettes(true)
	return _count_different(plain, await _grab())


static func _count_different(one: Image, other: Image) -> int:
	var first: PackedByteArray = one.get_data()
	var second: PackedByteArray = other.get_data()
	if first == second:
		return 0
	var count: int = 0
	for pixel: int in first.size() / 3:
		count += int(_differs(first, second, pixel))
	return count


# Vero se il pixel numero `pixel` è diverso nelle due immagini, in uno qualsiasi dei tre colori.
static func _differs(one: PackedByteArray, other: PackedByteArray, pixel: int) -> bool:
	return _distance(one, other, pixel) > 0


static func _distance(one: PackedByteArray, other: PackedByteArray, pixel: int) -> int:
	var at: int = pixel * 3
	return absi(one[at] - other[at]) + absi(one[at + 1] - other[at + 1]) + absi(one[at + 2] - other[at + 2])
