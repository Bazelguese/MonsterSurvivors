class_name MenuRounds
extends Node
## Il giro dei menu dentro la partita automatica (passo I7 dell'interfaccia, opzione --menus=S di
## test_autoplay, test_canyon_autoplay e test_zones_autoplay): ogni S secondi apre la pausa coi
## tasti veri, passa da ogni pagina e da ogni cosa che ci si può guardare, e torna a giocare.
## Controlla che il gioco sia fermo, che le pagine dicano quello che è vero in quel momento della
## partita, che tutto ci stia e niente si copra. Con --shots=<cartella> (serve uno schermo, anche
## finto) fotografa anche: la partita appena prima, e ogni pagina.

signal told(line: String)

## Fotogrammi perché una pagina si sistemi: dissolvenze, figure che arrivano al loro posto.
const SETTLE: int = 45

var every: float = 60.0
var shots: String = ""

var _main: Node
var _pause: PauseMenu
var _camp: CampMenu
var _map: ZonesMap
var _branch: ZonesBranch
var _time: TimeSystem
var _run: RunSystem
var _squad: Squad
var _health: MonsterHealth
var _tamer: Tamer
var _allowed: bool = false
var _next: float = 0.0
var _rounds: int = 0
var _looks: int = 0
var _wrong: int = 0
var _said: Dictionary[String, bool] = {}
var _errors: ScriptErrors = ScriptErrors.new()


func setup(main: Node, seconds: float) -> void:
	_main = main
	every = seconds
	_next = seconds * 0.5
	_pause = main.get_node("PauseMenu")
	_camp = main.get_node("CampMenu")
	_map = main.get_node_or_null("ZonesMap")
	_branch = main.get_node_or_null("ZonesBranch")
	_time = main.get_node("TimeSystem")
	_run = main.get_node("RunSystem")
	_squad = main.get_node("Squad")
	_health = main.get_node("MonsterHealth")
	_tamer = main.get_node("Tamer")
	_time.menu_allowed_changed.connect(func(allowed: bool) -> void: _allowed = allowed)
	OS.add_logger(_errors)
	if not shots.is_empty():
		DirAccess.make_dir_recursive_absolute(shots)
		# Si disegna solo quando si fotografa: serve --fixed-fps.
		RenderingServer.render_loop_enabled = false


## È ora di un giro, e la pausa si può aprire?
func is_due() -> bool:
	return _allowed and _run._elapsed >= _next and _time.sim_speed > 0.0


## Un giro intero. Chi gioca aspetta che finisca, coi tasti lasciati.
func go() -> void:
	_rounds += 1
	var clock: float = _run._elapsed
	_next = clock + every
	if not shots.is_empty():
		await _photo("0_partita_%d" % _tilt())
	if not _allowed:
		return  # proprio adesso è cominciata una scena: sarà per il prossimo giro
	# Un giro su due comincia dalla mappa, aperta giocando.
	if _map != null and _rounds % 2 == 0:
		await _key(KEY_M)
		if _expect(_map.is_open(), "M non apre la mappa"):
			await _look_at_map()
			await _key(KEY_M)
		_expect(_pause.page() == PauseMenu.Page.NONE, "M non richiude la mappa")
		await _frames(SETTLE)
		clock = _run._elapsed
		if not _allowed:
			return
	await _key(KEY_ESCAPE)
	if not _expect(_pause.page() == PauseMenu.Page.ROOT, "Esc non apre la pausa"):
		return
	clock = _run._elapsed
	var where: Vector3 = _tamer.global_position
	var life: float = _health.life_of(0)
	await _look_at_root()
	for row: StringName in [PauseMenu.MAP, PauseMenu.SQUAD, PauseMenu.RELICS, PauseMenu.OPTIONS]:
		if await _enter(row):
			match row:
				PauseMenu.MAP:
					await _look_at_map()
				PauseMenu.SQUAD:
					await _look_at_camp()
				PauseMenu.RELICS:
					await _look_at_branch()
				PauseMenu.OPTIONS:
					await _photo("5_opzioni")
			await _key(KEY_ESCAPE)
			_expect(_pause.page() == PauseMenu.Page.ROOT and _pause.chosen_row().id == row, "da %s Esc non torna alla pausa" % row)
	_expect(_run._elapsed == clock and _time.sim_speed == 0.0, "coi menu aperti il tempo va avanti (%.2f, %.2f)" % [clock, _run._elapsed])
	_expect(_tamer.global_position.is_equal_approx(where) and _health.life_of(0) == life, "coi menu aperti la partita si muove")
	await _key(KEY_ESCAPE)
	await _frames(SETTLE)
	_expect(_pause.page() == PauseMenu.Page.NONE and not _pause.visible, "la pausa non si chiude")
	_expect(_run._elapsed > clock or not _allowed, "chiusa la pausa la partita non riparte")


## La riga per il resoconto, e quante cose non andavano.
func report() -> String:
	return "MENU  %d giri, %d cose guardate, errori di script %d: %s" % [_rounds, _looks, _errors.count, "tutto a posto" if _wrong == 0 and _errors.count == 0 else "[NO] %d sbagliate" % (_wrong + _errors.count)]


# --- Le pagine -----------------------------------------------------------------------------

func _enter(id: StringName) -> bool:
	if not _pause.rows().any(func(row: MenuRow) -> bool: return row.id == id):
		return false
	for n: int in _pause.rows().size():
		if _pause.chosen_row().id == id:
			break
		await _key(KEY_S)
	await _key(KEY_ENTER)
	return true


func _look_at_root() -> void:
	await _photo("1_pausa")
	for n: int in _pause.rows().size():
		await _frames(SETTLE)
		for k: int in _pause.rows().size():
			_expect(_pause.stage().name_covered(k) <= 0.12, "pausa: una striscia copre \"%s\"" % _pause.rows()[k].text)
		await _key(KEY_S)


func _look_at_map() -> void:
	await _frames(SETTLE)
	var war: ZonesWar = _main.get_node("ZonesWar")
	var known: ZonesMapState = _map.state()
	for k: int in known.armies.size():
		_expect(known.armies[k] == war.army(k), "mappa: %s ha %d nemici, qui %d" % [known.config.strongholds[k].display_name, war.army(k), known.armies[k]])
		_expect((known.freed[k] != 0) == war.is_free(k), "mappa: %s libera o no?" % known.config.strongholds[k].display_name)
	_expect(known.elapsed <= _run._elapsed + 0.01 and known.elapsed > _run._elapsed - 1.1, "mappa: l'orologio dice %.0f, sono %.0f" % [known.elapsed, _run._elapsed])
	var altars: Array[ZonesAltars.Altar] = (_main.get_node("ZonesAltars") as ZonesAltars).altars()
	_expect(known.altars.size() == altars.size(), "mappa: gli altari sono %d, qui %d" % [altars.size(), known.altars.size()])
	await _photo("2_mappa")
	var tags: Array[ZonesMapNames.Tag] = _map.board().tags()
	for a: int in tags.size():
		_expect(ZonesMapBoard.SHEET.encloses(tags[a].rect), "mappa: \"%s\" esce dal foglio" % tags[a].text)
		for b: int in a:
			_expect(not tags[a].rect.intersects(tags[b].rect), "mappa: \"%s\" e \"%s\" si coprono" % [tags[a].text, tags[b].text])
	for thing: ZonesMapThing in _map.things():
		_looks += 1
		_map.look_at_thing(thing)
		await _frames(1)
		var page: ZonesMapPage = _map.page()
		_expect(page.end() <= ZonesMapPage.CONFIG.page_bottom + 1.0 and page.smallest() >= ZonesMapPage.CONFIG.least_size, "mappa: \"%s\" non sta nella colonna (fino a %d, %d punti)" % [thing.title, page.end(), page.smallest()])
		_expect(not thing.title.is_empty() and thing.told().length() > thing.title.length(), "mappa: di \"%s\" non si legge niente" % thing.title)


func _look_at_camp() -> void:
	await _frames(SETTLE)
	var levels: MonsterLevels = _main.get_node("MonsterLevels")
	var shown: Array[CampMonster] = _camp.shown()
	_expect(shown.size() == _squad.monsters.size(), "squadra: sono %d, qui %d" % [_squad.monsters.size(), shown.size()])
	for k: int in shown.size():
		_looks += 1
		var one: CampMonster = shown[k]
		var who: String = one.display_name
		_camp.look_at_one(k)
		await _frames(SETTLE)
		_expect(one.data == _squad.monsters[one.index], "squadra: %s è un altro" % who)
		_expect(one.level == levels.level_of(one.index), "squadra: %s è al livello %d, qui %d" % [who, levels.level_of(one.index), one.level])
		_expect(absf(one.life - _health.life_of(one.index)) < 0.51 and absf(one.max_life - _health.max_life_of(one.index)) < 0.01, "squadra: %s ha vita %.1f su %.1f, qui %.1f su %.1f" % [who, _health.life_of(one.index), _health.max_life_of(one.index), one.life, one.max_life])
		_expect(one.is_down == _health.is_down(one.index), "squadra: %s a terra o no?" % who)
		_expect(_names(one.moves.map(func(move: CampMonster.Move) -> TechniqueData: return move.data)) == _names(_squad.moves_of(one.index)), "squadra: %s ha altre mosse" % who)
		_expect(_camp.page().told().contains(who), "squadra: il nome di %s non si legge" % who)
		_expect(_camp.page().end() <= _camp.config.page_bottom + 1.0 and _camp.page().smallest() >= _camp.config.least_size, "squadra: %s non sta nella colonna (fino a %d, %d punti)" % [who, _camp.page().end(), _camp.page().smallest()])
		var tags: Array[Rect2] = _camp.tag_rects()
		for a: int in tags.size():
			for b: int in a:
				_expect(not tags[a].has_area() or not tags[b].has_area() or not tags[a].intersects(tags[b]), "squadra: guardando %s, i nomi di %s e %s si coprono" % [who, shown[a].display_name, shown[b].display_name])
		if k == 0:
			await _photo("3_squadra")


func _look_at_branch() -> void:
	await _frames(SETTLE)
	var relics: ZonesRelics = _main.get_node("ZonesRelics")
	var shown: Array[RelicData] = _branch.shown()
	for relic: RelicData in relics.owned:
		_expect(shown.has(relic), "cimeli: manca %s" % relic.display_name)
	_expect(shown.size() == relics.owned.size() + relics._lost.size(), "cimeli: sono %d più %d rubati, qui %d" % [relics.owned.size(), relics._lost.size(), shown.size()])
	await _photo("4_cimeli")
	var right: float = _branch.view().config.page_left - 10.0
	for looked: int in maxi(shown.size(), 1):
		_looks += 1
		if not shown.is_empty():
			_branch.look_at_one(looked)
		_branch.view().settle()
		await _frames(1)
		_expect(_branch.page().end() <= _branch.view().config.page_bottom + 1.0, "cimeli: la colonna arriva a %d" % _branch.page().end())
		var tags: Array[Rect2] = _branch.tag_rects()
		for a: int in shown.size():
			if a == looked:
				continue
			_expect(tags[a].end.x <= right and tags[a].position.x >= 0.0, "cimeli: il nome di %s esce" % shown[a].display_name)
			for b: int in shown.size():
				_expect(b == a or not tags[a].intersects(_branch.view().rect_of(b)), "cimeli: il nome di %s sta su %s" % [shown[a].display_name, shown[b].display_name])
				_expect(b >= a or b == looked or not tags[a].intersects(tags[b]), "cimeli: i nomi di %s e %s si coprono" % [shown[a].display_name, shown[b].display_name])


# --- Attrezzi ------------------------------------------------------------------------------

# La telecamera a ogni foto più in su: bassa, media, alta, e da capo (l'inclinazione nel nome).
func _tilt() -> int:
	var rig: CameraRig = _main.get_node("CameraRig")
	var wanted: float = [rig.free_config.tilt_min, 45.0, rig.free_config.tilt_max][_rounds % 3]
	rig.on_looked(Vector2(0.0, (wanted - rig._look_tilt) / rig.free_config.tilt_per_pixel))
	return roundi(rig._look_tilt)


func _names(moves: Array) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for move: TechniqueData in moves:
		names.append(move.display_name)
	names.sort()
	return names


# Ogni sbaglio si scrive la prima volta, e si conta sempre.
func _expect(good: bool, what: String) -> bool:
	if not good:
		_wrong += 1
		if not _said.has(what):
			_said[what] = true
			told.emit("[NO] MENU a %.0f s: %s" % [_run._elapsed, what])
	return good


func _photo(called: String) -> void:
	if shots.is_empty():
		return
	await _frames(SETTLE if not called.begins_with("0_") else 1)
	RenderingServer.render_loop_enabled = true
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%04d_%s.jpg" % [shots, int(_run._elapsed), called], 0.88)
	RenderingServer.render_loop_enabled = false


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame
