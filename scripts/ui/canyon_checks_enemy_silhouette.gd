class_name CanyonChecksEnemySilhouette
extends RefCounted
## Controlli del passo K4b, compito 9: un nemico coperto dalla mappa si vede come sagoma viola con
## gli occhi rossi, e solo lì. La scena la ferma, e i posti dietro le rocce li trova,
## CanyonChecksSilhouette, che controlla le sagome di domatore e mostri: qui ci sono solo i casi
## dell'orda. Le pose le mette il controllo, con l'orologio dell'orda fermo a zero.
## L'orda è un disegno solo per tutti: dove sta un nemico lo dice ciò che cambia nascondendola, senza
## mappa (tutta la figura) e con la mappa (la parte che si vede). Intanto niente ombre né icone.
## Vuole uno schermo. Con --shots, a fine controlli, le foto per Davide (file "viola_...").

const CHECKS: int = 30
const COMMON: EnemyData = preload("res://data/enemies/fire.tres")
const STAGE_TWO: EnemyData = preload("res://data/enemies/fire_2.tres")
const FLYER: EnemyData = preload("res://data/enemies/air.tres")
const ELITE: EnemyData = preload("res://data/enemies/earth_elite.tres")
## Le linee nuove: nella pila dei disegni stanno dopo le prime otto.
const NEW_LINES: Array[EnemyData] = [
	preload("res://data/enemies/falena_2.tres"), preload("res://data/enemies/scarabeo_2.tres"), preload("res://data/enemies/barracuda_2.tres"),
	preload("res://data/enemies/sfinge_2.tres"), preload("res://data/enemies/squalo_2.tres"), preload("res://data/enemies/lombrico_2.tres"),
	preload("res://data/enemies/coniglio_2.tres"), preload("res://data/enemies/leone_2.tres")]
const GAMES: Array[String] = ["res://scenes/main.tscn", "res://scenes/moor.tscn"]
const LEAST: int = CanyonChecksSilhouette.LEAST
## Della parte coperta, occhi a parte, quanta deve essere del viola giusto, in quota.
const LEAST_VIOLET: float = 0.99
## Degli occhi che ha lo stesso nemico in vista, quanti si devono vedere sulla sagoma, in quota.
const LEAST_EYES: float = 0.5
## Un pixel degli occhi in vista: di quanto il rosso supera verde e blu (su 255). Nel disegno
## dell'orda solo gli occhi sono rossi, e il loro centro è quasi rosa.
const RED_LEAD: int = 80
## Di quanto può scostarsi dal rosso dei dati un pixel d'occhio: i colori quasi a zero la scheda li
## arrotonda di più.
const EYE_NEAR: float = 5.0
## La fila in campo aperto: quanti, su quante file, e quanto distanti (di fianco, in profondità).
const ROWS: int = 10
const STEP: Vector2 = Vector2(0.75, 0.55)
## Quanto pieno è un cerchio nel suo riquadro (pi / 4), e di quanto può sbagliare il conto dei pixel.
const ROUND_SHARE: float = 0.785
const ROUND_ROOM: float = 0.02
## La folla delle foto dietro la parete.
const PHOTO_CROWD: int = 45
## Quanto davanti alla parete sta il domatore nelle foto, dal nemico dietro.
const PHOTO_NEAR: float = 4.5


## Un nemico guardato da solo: quanti pixel ha (whole), quanti se ne vedono (seen), e quelli coperti;
## della sagoma, i pixel del viola giusto, quelli rossi degli occhi, quelli di un altro colore, e
## quelli cambiati dove non è coperto;
## quanti sono i pixel degli occhi in vista, e quanti rossi della sagoma cadono fuori dalla maschera degli occhi.
class Found:
	var whole: int = 0
	var seen: int = 0
	var covered: int = 0
	var violet: int = 0
	var red: int = 0
	var off: int = 0
	var astray: int = 0
	var bare: int = 0
	var eyes: int = 0
	var red_elsewhere: int = 0
	## Quanto riempie il suo riquadro.
	var fullness: float = 0.0
	var region: Rect2i
	var is_covered: PackedByteArray = PackedByteArray()

	func is_clean(stray: float = CanyonChecksSilhouette.MAX_ASTRAY_SHARE) -> bool:
		return (violet >= LEAST and violet >= (covered - red) * LEAST_VIOLET and off == 0 and astray <= whole * stray)

	func has_eyes() -> bool:
		return eyes > 0 and red >= eyes * LEAST_EYES and red_elsewhere == 0

	func told() -> String:
		return "%d pixel, %d si vedono, %d coperti: %d viola, %d rossi, %d di un altro colore, %d senza niente (%.2f%%); fuori %d; occhi in vista %d" % [
				whole, seen, covered, violet, red, off, bare, 100.0 * bare / maxi(covered - red, 1), astray, eyes]


var _base: CanyonChecksSilhouette
var _test: CanyonGameTest
var _horde: Horde
var _shape: MapShape
var _look: MapLook


static func run(test: CanyonGameTest) -> void:
	var checks := CanyonChecksEnemySilhouette.new()
	checks._base = CanyonChecksSilhouette.new()
	checks._test = test
	checks._horde = test._horde
	checks._shape = test._terrain.shape
	checks._look = test._map.map.look
	await checks._base._run(test, checks._all_checks, checks._photos)


func _all_checks() -> void:
	_bare_look(true)
	_data_check()
	var views: Array[CanyonChecksSilhouette.View] = _base._views.duplicate()
	views.append(CanyonChecksSilhouette.View.new("a 20 gradi", _base._rig.free_config.tilt_min, _base._rig.config.distance))
	views.append(CanyonChecksSilhouette.View.new("a 70 gradi", _base._rig.free_config.tilt_max, _base._rig.config.distance))
	for view: CanyonChecksSilhouette.View in views.slice(0, 3):
		await _covered_checks(view)
	await _elite_check(views[2])
	await _new_lines_check(views[2])
	await _pose_checks(views[2])
	await _lying_checks(views[2])
	await _disc_check(views[2])
	await _icon_check(views[2])
	for view: CanyonChecksSilhouette.View in views:
		await _open_check(view)
	await _ally_check(views[2])
	await _front_checks(views.slice(1, 3))
	await _switch_check(views[2])
	_no_look_checks()
	_bare_look(false)


# Niente ombre e niente segni sopra i nemici (o di nuovo come sempre): si misura la sola figura.
func _bare_look(on: bool) -> void:
	_base._shadows.visible = not on
	_horde._material.set_shader_parameter(&"icons_off", 1.0 if on else 0.0)
	_horde._material.set_shader_parameter(&"show_element_pips", not on)


func _node() -> MultiMeshInstance3D:
	return _base._horde_silhouettes()


# ---------------------------------------------------------------------------
# I controlli


func _data_check() -> void:
	var node: MultiMeshInstance3D = _node()
	var material: ShaderMaterial = node.material_override as ShaderMaterial if node != null else null
	var ally: ShaderMaterial = CanyonChecksSilhouette._silhouette(_test._tamer._body)
	_test._check("l'orda ha una sagoma sola per tutti, disegnata dopo quelle degli alleati e prima delle ombre",
			material != null and node.multimesh == _horde._multimesh and ally.render_priority < material.render_priority
			and material.render_priority < _horde._shadow_material.render_priority,
			"alleati %d, nemici %d, ombre %d" % [ally.render_priority, material.render_priority if material != null else 0, _horde._shadow_material.render_priority])


# Dietro la parete, dritto e specchiato: la sagoma è viola con gli occhi rossi.
func _covered_checks(view: CanyonChecksSilhouette.View) -> void:
	for mirrored: bool in [false, true]:
		if mirrored and view != _base._views[2]:
			continue
		_place_behind(view, COMMON, 1, mirrored)
		_pose(view)
		var found: Found = await _found("%s%s" % [view.name, "_specchio" if mirrored else ""])
		var who: String = "%s: un nemico%s dietro la parete" % [view.name, " specchiato" if mirrored else ""]
		_test._check("%s è una sagoma viola nel pezzo coperto" % who, found.is_clean(), _base._camera_told() + found.told())
		_test._check("%s ha gli occhi rossi" % who, found.has_eyes(), "%d rossi, in vista %d; fuori dalla maschera %d" % [found.red, found.eyes, found.red_elsewhere])
		_clear()


func _elite_check(view: CanyonChecksSilhouette.View) -> void:
	_place_behind(view, ELITE, 1)
	_pose(view)
	var found: Found = await _found("elite")
	_test._check("un élite dietro la parete è una sagoma viola con gli occhi rossi", found.is_clean() and found.has_eyes(), found.told())
	_clear()


# Ogni disegno della pila, anche oltre i primi 32: la sagoma prende quello giusto, coi suoi occhi.
func _new_lines_check(view: CanyonChecksSilhouette.View) -> void:
	var good: int = 0
	var farthest: int = 0
	var worst := PackedStringArray()
	for kind: EnemyData in NEW_LINES:
		_place_behind(view, kind, 1)
		_pose(view)
		var layer: int = roundi(_horde._type_colors[_horde.enemy_types.find(kind)].a / Horde.SPRITE_LAYER_STEP)
		farthest = maxi(farthest, layer)
		var found: Found = await _found("linea_%s" % kind.resource_path.get_file().get_basename())
		var right: bool = _horde._kind_is_sprite[_horde.enemy_types.find(kind)] == 1 and found.is_clean() and found.has_eyes()
		good += int(right)
		if not right:
			worst.append("%s (disegno %d): %s" % [kind.resource_path.get_file(), layer, found.told()])
		_clear()
	_test._check("i nemici delle linee nuove dietro la parete sono sagome viola del loro disegno, con gli occhi rossi",
			good == NEW_LINES.size() and farthest > 32, "%d su %d, fino al disegno %d; %s" % [good, NEW_LINES.size(), farthest, "; ".join(worst)])


# In corsa e colpito, e sospeso: la sagoma ha la posa del disegno.
func _pose_checks(view: CanyonChecksSilhouette.View) -> void:
	_place_behind(view, COMMON, 1)
	_horde._move_blend[0] = 1.0
	_horde._flash_left[0] = _horde._flash_seconds * 0.5
	_horde._pop_left[0] = _horde._pop_seconds * 0.8
	_pose(view)
	var found: Found = await _found("in_corsa")
	_test._check("un nemico in corsa, colpito e che colpisce ha la sagoma di quella posa", found.is_clean() and found.has_eyes(), found.told())
	_clear()
	_place_behind(view, FLYER, 1)
	_pose(view)
	found = await _found("sospeso")
	_test._check("un nemico che fluttua ha la sagoma sospesa come lui", _horde._floats(0) and found.is_clean() and found.has_eyes(), found.told())
	_clear()


# Un élite battuto, steso. Finché si purifica niente occhi. Questa seconda posa la mette il controllo:
# nella partita, con return_config, chi ha lo scheletro torna piccolo e lo disegna EliteReturn, e qui
# non ci si arriva più. Resta perché l'orda la sa ancora fare (chi non ha lo scheletro, o senza
# return_config: _write_purify): del patto giocato non dice niente.
func _lying_checks(view: CanyonChecksSilhouette.View) -> void:
	var drawing: CanyonChecksSilhouette.Drawing = _drawing(ELITE)
	drawing.lean = -PI * 0.5
	var place: CanyonChecksSilhouette.Place = _base._best(view, drawing, 1)
	_put(ELITE, place.behind)
	_lay_down(0)
	_pose(view, place)
	var found: Found = await _found("a_terra", true)
	_test._check("un élite battuto dietro la parete ha la sua sagoma, stesa, con gli occhi rossi",
			found.is_clean() and found.has_eyes(), found.told())
	_horde._purifying[0] = 1
	_horde._defeat_left[0] = _horde.corruption.purify_seconds * 0.8
	_pose(view, place)
	found = await _found("purificato", true)
	_test._check("mentre si purifica la sagoma resta, senza occhi",
			found.is_clean() and found.red == 0 and _horde._buffer[19] < 0.0,
			"%s; corruzione svanita %.2f" % [found.told(), -_horde._buffer[19]])
	_stand_up(0)
	_clear()
	# In campo aperto ciò che sta sotto il terreno non deve uscire. Il corpo steso di un nemico poggia,
	# e le salite del canyon ne seppelliscono meno del margine: qui lo si affonda a mano, per metà.
	place = CanyonChecksSilhouette.Place.new(_shape.start, _shape.start, 0.0, 0)
	_put(ELITE, place.behind)
	_lay_down(0)
	_pose(view, place)
	_horde._buffer[7] -= ELITE.sprite_size * 0.5
	_horde._multimesh.buffer = _horde._buffer
	var region: Rect2i = _region(0)
	var buried: int = (await _mask(region, false)).count(1) - (await _mask(region, true)).count(1)
	var changed: int = await _base._tinted()
	_test._check("un élite steso e mezzo sepolto in campo aperto non fa sagoma sotto il terreno", _node() != null and buried >= LEAST and changed == 0,
			"%d pixel sepolti, %d di sagoma" % [buried, changed])
	_stand_up(0)
	_clear()


# Senza disegno un nemico è un disco: sagoma tonda.
func _disc_check(view: CanyonChecksSilhouette.View) -> void:
	var kind: int = _horde.enemy_types.find(COMMON)
	var color: Color = _horde._type_colors[kind]
	var ring: Color = _horde._ring_colors[kind]
	_horde._type_colors[kind] = COMMON.color
	_horde._ring_colors[kind] = COMMON.ring_color
	_horde._kind_is_sprite[kind] = 0
	_place_behind(view, COMMON, 1)
	_pose(view)
	var found: Found = await _found("disco")
	_test._check("un nemico senza disegno ha una sagoma tonda, senza occhi",
			found.is_clean() and found.red == 0 and absf(found.fullness - ROUND_SHARE) <= ROUND_ROOM,
			"%s; riempie il %.0f%% del suo riquadro" % [found.told(), found.fullness * 100.0])
	_horde._type_colors[kind] = color
	_horde._ring_colors[kind] = ring
	_horde._kind_is_sprite[kind] = 1
	_clear()


# Tondini, rombo, tessere e punto esclamativo si disegnano nel riquadro del nemico: la sagoma no.
func _icon_check(view: CanyonChecksSilhouette.View) -> void:
	_place_behind(view, COMMON, 1)
	_pose(view)
	var region: Rect2i = _region(0)
	var figure: PackedByteArray = await _mask(region, false)
	var alone: int = await _base._tinted()
	# Stati e segno come li scrive _write_look, per tutte le foto.
	_horde._buffer[19] = ((Horde.STATUS_TERROR | Horde.STATUS_STUN | Horde.STATUS_CORRUPTED) + Horde.LOOK_MARK_STEP) / Horde.LOOK_CODE_SCALE
	_horde._multimesh.buffer = _horde._buffer
	_bare_look(false)
	_base._shadows.visible = false
	var with_icons: PackedByteArray = await _mask(region, false)
	var icons: int = 0
	for pixel: int in figure.size():
		icons += int(with_icons[pixel] == 1 and figure[pixel] == 0)
	var changed: int = await _base._tinted()
	_test._check("le icone sopra un nemico coperto non diventano sagoma", alone >= LEAST and icons >= LEAST and changed == alone,
			"%d pixel di icone fuori dalla figura; di sagoma %d, senza icone %d" % [icons, changed, alone])
	_bare_look(true)
	_clear()


# In campo aperto, uno dietro l'altro verso la camera: nessuno diventa sagoma.
func _open_check(view: CanyonChecksSilhouette.View) -> void:
	_test._put_tamer(_shape.start)
	# Davanti a tutti tre élite: anche dall'alto coprono chi hanno dietro.
	for k: int in 3:
		_horde.on_elite_requested(ELITE)
		_horde._pos[k] = _shape.start + Vector2((k - 1) * ELITE.sprite_size, (ROWS * 0.5 + 1.0) * STEP.y)
	seed(CanyonChecksSilhouette.SEED)
	_horde.spawn(CanyonChecksSilhouette.CROWD)
	var wide: int = CanyonChecksSilhouette.CROWD / ROWS
	for i: int in CanyonChecksSilhouette.CROWD:
		_horde._pos[i + 3] = _shape.start + Vector2((i % wide - (wide - 1) * 0.5) * STEP.x, (i / wide - ROWS * 0.5) * STEP.y)
	_base._show([])
	_base._aim(view, _shape.start, 0.0)
	var changed: int = await _base._tinted()
	_base._save(await _base._grab(), "viola_aperto_%s" % view.name)
	_test._check("%s: %d nemici in campo aperto, uno dietro l'altro, nessun pixel diventa sagoma" % [view.name, _horde._count],
			_node() != null and _node().visible and _horde._count == CanyonChecksSilhouette.CROWD + 3 and changed == 0, "cambiati %d" % changed)
	_clear()


# Un mostro e un nemico coperti sugli stessi pixel: resta la sagoma del mostro.
func _ally_check(view: CanyonChecksSilhouette.View) -> void:
	var ally: Sprite3D = _base._squad._view_sprites[0]
	var place: CanyonChecksSilhouette.Place = _place_behind(view, ELITE, 1)
	_base._stand(ally, place.behind)
	_pose(view)
	var found: Found = await _found("")
	var whole: PackedByteArray = await _base._mask([ally], false, found.region)
	var seen: PackedByteArray = await _base._mask([ally], true, found.region)
	_base._show([ally])
	_base._silhouettes(false)
	var plain: PackedByteArray = (await _base._grab()).get_region(found.region).get_data()
	_base._silhouettes(true)
	var image: Image = await _base._grab()
	_base._save(image, "viola_e_alleato")
	var with: PackedByteArray = image.get_region(found.region).get_data()
	var tint: Vector3 = _rgb(_look.silhouette_ally)
	var shared: int = 0
	var right: int = 0
	var alone: int = 0
	for pixel: int in whole.size():
		if found.is_covered[pixel] == 0 or seen[pixel] == 1:
			continue
		if whole[pixel] == 0:
			alone += int(MapChecksSilhouette._is_tinted(plain, with, pixel * 3, _rgb(_look.silhouette_enemy), _look.silhouette_alpha))
			continue
		shared += 1
		right += int(MapChecksSilhouette._is_tinted(plain, with, pixel * 3, tint, _look.silhouette_alpha))
	_test._check("dove sono coperti un mostro e un nemico la sagoma è quella del mostro",
			shared >= LEAST and right >= shared * LEAST_VIOLET and alone >= LEAST, "%d pixel in comune, chiari %d; attorno %d viola" % [shared, right, alone])
	_clear()


# Un mostro, o il domatore, davanti alla pietra e un nemico dietro: niente viola su di loro.
func _front_checks(views: Array[CanyonChecksSilhouette.View]) -> void:
	_base._put_line(1, CanyonChecksSilhouette.TEAM[1], 2)
	await _base._settle()
	for front: GeometryInstance3D in [_base._squad._view_sprites[1], _test._tamer._body]:
		# Il domatore è basso: dietro la pietra che copre lui sta un nemico grande.
		var hidden: EnemyData = STAGE_TWO if front is Sprite3D else ELITE
		var least: int = LEAST if front is Sprite3D else CanyonChecksSilhouette.LOW_LEAST
		var shared: int = 0
		var tinted: int = 0
		var drawn: int = 0
		for view: CanyonChecksSilhouette.View in views:
			for place: CanyonChecksSilhouette.Place in _base._places(view, _drawing(hidden), _base._drawing(front), -1):
				_put(hidden, place.behind)
				_base._stand(front, place.front)
				_base._aim(view, place.behind, place.turn)
				var region: Rect2i = _region(0)
				var whole: PackedByteArray = await _mask(region, false)
				var seen: PackedByteArray = await _mask(region, true)
				var mask: PackedByteArray = await _base._mask([front], true, region)
				_base._show([front])
				_base._silhouettes(false)
				var plain: PackedByteArray = (await _base._grab()).get_region(region).get_data()
				_base._silhouettes(true)
				var image: Image = await _base._grab()
				var with: PackedByteArray = image.get_region(region).get_data()
				for pixel: int in whole.size():
					var differs: bool = CanyonChecksSilhouette._differs(plain, with, pixel)
					drawn += int(differs)
					if mask[pixel] == 1:
						shared += int(whole[pixel] == 1 and seen[pixel] == 0)
						tinted += int(differs)
				_base._save(image, "viola_davanti_%s_%s" % ["mostro" if front is Sprite3D else "domatore", view.name])
				_clear()
		_test._check("%s davanti alla pietra non prende la sagoma del nemico dietro" % ("un mostro" if front is Sprite3D else "il domatore"),
				shared >= least and drawn >= least and tinted == 0, "copre %d pixel del nemico dietro la pietra; tinti %d; di sagoma attorno %d" % [shared, tinted, drawn])


# F11: spente l'immagine è quella senza il nodo, pixel per pixel; riaccese torna uguale.
func _switch_check(view: CanyonChecksSilhouette.View) -> void:
	_place_behind(view, ELITE, 1)
	_pose(view)
	_base._silhouettes(true)
	var before: Image = await _base._grab()
	await _base._press_switch()
	var off: Image = await _base._grab()
	var node: MultiMeshInstance3D = _node()
	if node != null:
		_horde.remove_child(node)
	var without: Image = await _base._grab()
	if node != null:
		_horde.add_child(node)
	await _base._press_switch()
	var again: Image = await _base._grab()
	var there: int = CanyonChecksSilhouette._count_different(before, off)
	_test._check("col tasto le sagome viola si spengono, e l'immagine è quella senza il nodo, pixel per pixel",
			there >= LEAST and off.get_data() == without.get_data(), "ne cambiano %d, diversi %d" % [there, CanyonChecksSilhouette._count_different(off, without)])
	_test._check("riaccese, le sagome viola tornano uguali", there >= LEAST and again.get_data() == before.get_data(),
			"diversi %d" % CanyonChecksSilhouette._count_different(before, again))
	_clear()


# L'orda della partita di sempre e quella dell'arena: senza l'aspetto della mappa niente in più.
func _no_look_checks() -> void:
	for path: String in GAMES:
		var game: Node = (load(path) as PackedScene).instantiate()
		var horde: Horde = game.get_node(^"Horde")
		var given: bool = horde.get(&"map_look") != null
		var sprites: MultiMeshInstance3D = horde.get_node(^"Sprites")
		# Il disegno è condiviso con l'orda viva: a questa se ne dà uno suo.
		sprites.multimesh = sprites.multimesh.duplicate(true) as MultiMesh
		game.remove_child(horde)
		horde.owner = null
		_test.add_child(horde)
		var drawings: int = horde.find_children("*", "GeometryInstance3D", true, false).size()
		_test._check("in %s l'orda non ha sagome: né nodo né materiale" % path.get_file(),
				not given and horde.get_node_or_null(^"Silhouettes") == null and horde.get(&"_silhouette_material") == null and drawings == 2,
				"%d disegni (nemici e ombre)" % drawings)
		horde.free()
		game.free()


# ---------------------------------------------------------------------------
# I nemici


var _place: CanyonChecksSilhouette.Place


func _drawing(kind: EnemyData) -> CanyonChecksSilhouette.Drawing:
	var drawing := CanyonChecksSilhouette.Drawing.new()
	drawing.use(kind.draw_sprite())
	drawing.tall = kind.sprite_size
	return drawing


# Un nemico solo, dove la roccia lo copre di più (`wall` come in CanyonChecksSilhouette._places).
func _place_behind(view: CanyonChecksSilhouette.View, kind: EnemyData, wall: int, mirrored: bool = false) -> CanyonChecksSilhouette.Place:
	var drawing: CanyonChecksSilhouette.Drawing = _drawing(kind)
	drawing.flip = mirrored
	_place = _base._best(view, drawing, wall)
	_put(kind, _place.behind, mirrored)
	return _place


# Un nemico coi piedi in un punto, nella posa di riposo. Il domatore lontano, se no lo scosta.
func _put(kind: EnemyData, at: Vector2, mirrored: bool = false) -> void:
	_test._put_tamer(_shape.start)
	_horde._anim_time = 0.0
	if kind.elite:
		_horde.on_elite_requested(kind)
	else:
		_horde.spawn(1, _horde.enemy_types.find(kind))
	var i: int = _horde._count - 1
	_horde._pos[i] = at
	_horde._facing_right[i] = _horde._kind_faces_right[_horde._type[i]] ^ int(mirrored)


# La camera sul posto scelto; l'orda si ridisegna da ferma.
func _pose(view: CanyonChecksSilhouette.View, place: CanyonChecksSilhouette.Place = _place) -> void:
	_base._show([])
	_base._aim(view, place.behind, place.turn)


# Battuto e steso sul fianco, come lo lascia l'orda finita la caduta.
func _lay_down(i: int) -> void:
	_horde._hp[i] = 0.0
	_horde._state[i] = Horde.STATE_DOWNED
	_horde._down_age[i] = _horde._fall_seconds * 2.0
	_horde._defeat_left[i] = 1.0
	_horde._fall_right[i] = 1
	_horde._write_look(i)


func _stand_up(i: int) -> void:
	_horde._hp[i] = 1.0
	_horde._state[i] = Horde.STATE_NORMAL
	_horde._defeat_left[i] = 0.0
	_horde._purifying[i] = 0


func _clear() -> void:
	_base._clear_horde()
	_base._shadows.visible = false


# ---------------------------------------------------------------------------
# Le foto


static func _rgb(color: Color) -> Vector3:
	return Vector3(color.r8, color.g8, color.b8)


# Il riquadro dello schermo attorno al nemico i, con posto per ogni posa.
func _region(i: int) -> Rect2i:
	var side: float = _horde._kind_draw_half[_horde._type[i]] * 2.0
	var feet: Vector3 = TerrainData.ground(_horde.terrain, _horde._pos[i])
	var low := Vector2.INF
	var high := -Vector2.INF
	for corner: Vector2 in [Vector2(-1.2, -1.2), Vector2(1.2, -1.2), Vector2(-1.2, 1.6), Vector2(1.2, 1.6)]:
		var at: Vector2 = _base._rig.unproject_position(feet + (_horde._quad_basis.x * corner.x + _horde._quad_basis.y * corner.y) * side)
		low = low.min(at)
		high = high.max(at)
	return Rect2i(Rect2(low, high - low)).intersection(Rect2i(Vector2i.ZERO, _test.get_viewport().size))


# Dove sta l'orda nel riquadro, 1 per pixel: ciò che cambia nascondendola. Senza la mappa (o senza le
# sole rocce, `with_ground`) è tutta la figura; `picture` è la foto con l'orda.
func _mask(region: Rect2i, with_map: bool, with_ground: bool = false, picture: Array[PackedByteArray] = []) -> PackedByteArray:
	_base._silhouettes(false)
	_base._show([])
	var away: Array[Node] = []
	if not with_map:
		away.append_array(_test._map.find_children("Rocks_*", "", true, false) if with_ground else [_test._map])
	for node: Node in away:
		node.set(&"visible", false)
	var there: PackedByteArray = (await _base._grab()).get_region(region).get_data()
	_horde.visible = false
	var gone: PackedByteArray = (await _base._grab()).get_region(region).get_data()
	_horde.visible = true
	for node: Node in away:
		node.set(&"visible", true)
	picture.append(there)
	var mask := PackedByteArray()
	mask.resize(region.size.x * region.size.y)
	for pixel: int in mask.size():
		mask[pixel] = int(CanyonChecksSilhouette._differs(there, gone, pixel))
	return mask


# Guarda il nemico numero 0, da solo, da dove sta la camera adesso.
func _found(title: String, with_ground: bool = false) -> Found:
	var found := Found.new()
	found.region = _region(0)
	var size: Vector2i = found.region.size
	var pictures: Array[PackedByteArray] = []
	var whole: PackedByteArray = await _mask(found.region, false, with_ground, pictures)
	var seen: PackedByteArray = await _mask(found.region, true)
	_base._silhouettes(false)
	var plain_image: Image = await _base._grab()
	_base._silhouettes(true)
	var with_image: Image = await _base._grab()
	if not title.is_empty():
		_base._save(plain_image, "viola_%s_senza" % title)
		_base._save(with_image, "viola_%s" % title)
	var open: PackedByteArray = pictures[0]
	var plain: PackedByteArray = plain_image.get_region(found.region).get_data()
	var with: PackedByteArray = with_image.get_region(found.region).get_data()
	var tint: Vector3 = _rgb(_look.silhouette_enemy)
	var eye: Vector3 = _rgb(_horde.corruption.eye_color)
	# Dove la maschera degli occhi è accesa, bagliore compreso: ciò che cambia togliendola.
	var masks: Texture2DArray = _horde._material.get_shader_parameter(&"eye_masks")
	_horde._material.set_shader_parameter(&"eye_masks", null)
	var blind: Array[PackedByteArray] = []
	await _mask(found.region, false, with_ground, blind)
	_horde._material.set_shader_parameter(&"eye_masks", masks)
	var low: Vector2i = size
	var high: Vector2i = Vector2i.ZERO
	found.is_covered.resize(whole.size())
	for pixel: int in whole.size():
		if whole[pixel] == 1:
			var at := Vector2i(pixel % size.x, pixel / size.x)
			low = low.min(at)
			high = high.max(at + Vector2i.ONE)
			found.eyes += int(open[pixel * 3] - maxi(open[pixel * 3 + 1], open[pixel * 3 + 2]) >= RED_LEAD)
	for pixel: int in whole.size():
		var covered: bool = whole[pixel] == 1 and seen[pixel] == 0
		found.is_covered[pixel] = int(covered)
		found.whole += whole[pixel]
		found.seen += seen[pixel]
		found.covered += int(covered)
		if not CanyonChecksSilhouette._differs(plain, with, pixel):
			found.bare += int(covered)
			continue
		if not covered:
			found.astray += 1
		elif eye.distance_to(Vector3(with[pixel * 3], with[pixel * 3 + 1], with[pixel * 3 + 2])) <= EYE_NEAR:
			found.red += 1
			found.red_elsewhere += int(not CanyonChecksSilhouette._differs(open, blind[0], pixel))
		elif MapChecksSilhouette._is_tinted(plain, with, pixel * 3, tint, _look.silhouette_alpha):
			found.violet += 1
		else:
			found.off += 1
	found.fullness = float(found.whole) / maxi((high.x - low.x) * (high.y - low.y), 1)
	plain_image.fill_rect(found.region, Color.BLACK)
	with_image.fill_rect(found.region, Color.BLACK)
	found.astray += CanyonChecksSilhouette._count_different(plain_image, with_image)
	return found


# Le foto per Davide, come le vede chi gioca, col filtro e l'interfaccia: pochi nemici e una folla
# dietro la parete, anche a 20 e a 70 gradi, le sagome accese e spente, e il Focus vero.
func _photos() -> void:
	var rig: CameraRig = _base._rig
	var looked := Vector2(rig._look_turn, rig._look_tilt)
	_place = _base._best(_base._views[0], _drawing(COMMON), 1)
	var near: Vector2 = CameraConfig.turn_ground(Vector2.DOWN, _place.turn)
	_test._put_tamer(_shape.nearest_free(_place.behind + near * PHOTO_NEAR, false))
	rig._look_turn = _place.turn
	_horde.process_mode = Node.PROCESS_MODE_DISABLED
	for photo: Array in [["pochi", 6, 45.0], ["folla", PHOTO_CROWD, 45.0], ["folla_20_gradi", PHOTO_CROWD, rig.free_config.tilt_min],
			["folla_70_gradi", PHOTO_CROWD, rig.free_config.tilt_max]]:
		_fill_behind(photo[1])
		rig._look_tilt = photo[2]
		rig._snap = true
		await _test._seconds(1.5)
		# L'orda è ferma: si gira verso la camera arrivata adesso.
		_horde._update_enemies(0.0)
		_test.get_tree().paused = true
		_base._save(await _base._grab(), "viola_foto_%s" % photo[0])
		if photo[0] == "folla":
			_base._silhouettes(false)
			_base._save(await _base._grab(), "viola_foto_folla_spente")
			_base._silhouettes(true)
		_test.get_tree().paused = false
		print("     foto %s: %s" % [photo[0], _base._camera_told()])
	var beside: Vector2 = near.orthogonal()
	var front: Vector2 = _shape.nearest_free(_place.behind + near * PHOTO_NEAR, false)
	await CanyonChecksAim._open_with(_test, PackedVector2Array([front, front + near + beside, front + near - beside]))
	_fill_behind(PHOTO_CROWD)
	rig._look_turn = _place.turn
	rig.on_spotlight_changed(0, 0.0)
	rig._snap = true
	await _test._seconds(1.5)
	_horde._update_enemies(0.0)
	_base._save(await _base._grab(), "viola_foto_Focus")
	print("     foto Focus: %s" % _base._camera_told())
	_base._squad.set_process(true)
	await _test._key(KEY_SPACE)
	await _test._seconds(1.5)
	_horde.process_mode = Node.PROCESS_MODE_INHERIT
	_test._empty_horde()
	rig._look_turn = looked.x
	rig._look_tilt = looked.y


# Tanti nemici diversi dall'altra parte della parete, i più vicini alla pietra per primi.
func _fill_behind(count: int) -> void:
	_test._empty_horde()
	seed(CanyonChecksSilhouette.SEED)
	var free: Array[Vector2] = []
	for n: int in 400:
		var step := Vector2((n % 20 - 9.5) * 0.7, -(n / 20) * 0.6)
		var at: Vector2 = _place.behind + CameraConfig.turn_ground(step, _place.turn) + Vector2.from_angle(randf() * TAU) * 0.2
		if _shape.is_free(at, false):
			free.append(at)
	# Pochi stanno sparsi lungo la parete, tanti la riempiono.
	var apart: int = 3 if count * 3 <= 20 else 1
	_horde.spawn(mini(count, free.size() / apart))
	for i: int in _horde._count:
		_horde._pos[i] = free[i * apart]
	_horde._anim_time = 0.0
	_horde._update_enemies(0.0)
