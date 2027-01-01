extends Node
## La prova della pagina Squadra (passo I4 dell'interfaccia), nella brughiera vera e coi tasti veri.
## Scena: scenes/tests/test_camp_menu.tscn. Si lancia con --headless --fixed-fps 60; dopo "--":
##   --quit-at-end      fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --shots=<cartella> fotografa (serve uno schermo, anche finto); --only=shots soltanto le foto
##   --class=0|1|2      Specialista, Stratega, Cacciatore
##   --tour             il giro della pagina, da registrare con --write-movie <file>.avi --fixed-fps 30

const EXPECTED: int = 56
const CLASS_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C]
const LINKS: LinksConfig = preload("res://data/config/links.tres")
const ROSTER: RosterData = preload("res://data/config/roster.tres")

@onready var _tamer: Tamer = $Main/Tamer
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _pause: PauseMenu = $Main/PauseMenu
@onready var _camp: CampMenu = $Main/CampMenu
@onready var _squad: Squad = $Main/Squad

## Quanti punti per lato si guardano di un disegno, e quanto se ne deve vedere.
const GRAIN: int = 14
const LEAST_SEEN: float = 0.5

var _inks: Dictionary[Texture2D, Image] = {}
var _shots: String = ""
var _class: int = 1
var _checks: int = 0
var _failed: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _enter_tree() -> void:
	OS.add_logger(_errors)
	($Main/SquadSelect as ZonesSquadSelect).offers = false
	($Main/ZonesDraw as ZonesDraw).code = "MTQ7RA"


func _ready() -> void:
	var asked: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in asked:
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--class="):
			_class = int(arg.trim_prefix("--class="))
	if asked.has("--tour"):
		_tour.call_deferred()
	elif asked.has("--quit-at-end"):
		_run.call_deferred()


func _run() -> void:
	if not _shots.is_empty():
		RenderingServer.render_loop_enabled = false  # si disegna solo quando si fotografa
	await _start()
	if not OS.get_cmdline_user_args().has("--only=shots"):
		await _open_and_close()
		await _real()
		await _keys()
		await _mouse()
		await _bones()
		await _seats()
		_page_reads()
		_page_fits()
		_check(_checks == EXPECTED - 2, "i controlli sono tutti", "%d su %d" % [_checks + 2, EXPECTED])
	if not _shots.is_empty():
		await _photos()
	OS.remove_logger(_errors)
	_check(_errors.count == 0 and _errors.engine == 0, "nessun errore, di script o del motore", _errors.told_all())
	print("PROVA SQUADRA: %d controlli, %d sbagliati" % [_checks, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _start() -> void:
	await _frames(5)
	# Il Cacciatore si prova vestito dal guardaroba.
	if _class == 2:
		SquadSelect._look = LookSamples.named("mix", ($Main/SquadSelect as SquadSelect).wardrobe)
	var first: SunsetStage = ($Main/SquadSelect as SquadSelect).stage()
	await _key(KEY_F6)
	var off: bool = not first._has_bones and not _camp.stage()._bones
	await _key(KEY_F6)
	_check(off and first._has_bones and _camp.stage()._bones, "F6, nella prima schermata, spegne e riaccende le ossa in tutti i menu")
	for code: Key in [CLASS_KEYS[_class], KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		await _key(code)
	await _frames(40)
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	($Main/ProgressionSystem as ProgressionSystem).on_xp_scaled(0.0)


# --- Aprire, chiudere, guardare --------------------------------------------------------------

func _open_and_close() -> void:
	_check(not _camp.is_open() and not _camp.visible and not _camp.stage().is_running(), "all'inizio è chiusa, e il bivacco non disegna")
	# Un segnale con un argomento di troppo si scopre solo quando parte: qui si contano prima.
	var wrong: PackedStringArray = PackedStringArray()
	for link: Dictionary in _camp.get_incoming_connections():
		var told: Signal = link["signal"]
		for sent: Dictionary in told.get_object().get_signal_list():
			if sent["name"] == told.get_name() and (sent["args"] as Array).size() != (link["callable"] as Callable).get_argument_count():
				wrong.append("%s" % told.get_name())
	_check(wrong.is_empty() and _camp.get_incoming_connections().size() >= 18, "tutti i segnali che la riempiono combaciano", wrong)
	var worn: Array = [_tamer._model, _pause.stage()._tamer, _camp.stage()._tamer.model(), ($Main/ZonesMap as ZonesMap)._tamer].map(func(model: TamerModel) -> int: return model.triangles())
	_check(worn.min() == worn.max(), "il domatore di pausa, mappa e bivacco indossa quello che indossa giocando", worn)
	await _open()
	_check(_camp.is_open() and _camp.visible and _pause.page() == PauseMenu.Page.SQUAD and _time.sim_speed == 0.0, "dalla pausa, la terza voce la apre, col gioco fermo")
	await _frames(30)
	_check(not ($Main/Hud as CanvasLayer).visible and not _pause.stage().is_running() and _camp.stage().is_running(), "si vede solo lei")
	_check(get_viewport().disable_3d, "e il mondo della partita non si disegna più")
	var at: Vector3 = _tamer.global_position
	for code: Key in [KEY_SPACE, KEY_F, KEY_1, KEY_M, KEY_R]:
		await _key(code)
	await _frames(20)
	_check(_tamer.global_position == at and _camp.is_open() and _pause.page() == PauseMenu.Page.SQUAD and not _time.focus_active, "gli altri tasti non arrivano al gioco")
	await _key(KEY_ESCAPE)
	_check(not _camp.is_open() and _pause.page() == PauseMenu.Page.ROOT and _pause.chosen_row().id == PauseMenu.SQUAD, "Esc torna alla pausa, sulla voce di prima")
	await _frames(1)
	_check(not get_viewport().disable_3d, "e il mondo torna subito")
	await _frames(40)
	_check(not _camp.visible and not _camp.stage().is_running() and _pause.stage().is_running(), "svanita, il bivacco si ferma")
	await _key(KEY_ESCAPE)
	await _frames(20)
	_check(_time.sim_speed == 1.0, "e si torna a giocare")


# Quello che dice è quello che sa la partita.
func _real() -> void:
	await _open()
	var health: MonsterHealth = $Main/MonsterHealth
	var wrong: PackedStringArray = PackedStringArray()
	var techniques: int = 0
	for monster: CampMonster in _camp.shown():
		techniques += monster.moves.size()
		if monster.display_name.is_empty() or monster.picture == null or monster.passive == null or monster.level != 1 or monster.max_life <= 0.0 or monster.life != monster.max_life:
			wrong.append("%s %s %s %d %.0f/%.0f" % [monster.display_name, monster.picture, monster.passive, monster.level, monster.life, monster.max_life])
		if monster.goal_line().is_empty() or monster.growth_line().is_empty() or monster.moves.is_empty():
			wrong.append("%s: %s, %s" % [monster.display_name, monster.goal, monster.growth])
	_check(wrong.is_empty() and _camp.shown().size() == _class_field(), "ci sono tutti, con nome, vita, passiva, mosse e obiettivi", wrong)
	_check(techniques == _squad._techniques.size(), "e tutte le loro mosse", techniques)
	await _back()
	health.monster_knocked_out.emit(0)
	# Solo alla pagina: alla squadra vera un livello così farebbe partire un'evoluzione.
	_camp.on_monster_level_changed(1, 7, 0.0, 10.0)
	health.life_changed.emit(1, 31.0, 80.0)
	await _frames(4)
	await _open()
	_check(_camp.shown()[0].is_down and _camp.shown()[0].place_line() == "A terra.", "un mostro a terra lo si sa")
	_check(_camp.shown()[1].lead().contains("livello 7. Vita 31 su 80"), "livello e vita sono quelli di adesso", _camp.shown()[1].lead())
	health.monster_revived.emit(0, true)
	_check(not _camp.shown()[0].is_down, "e quando si rialza anche")
	await _back()


func _class_field() -> int:
	return [3, 4, 2][_class]


func _keys() -> void:
	_fake([0, 2, 1, 4, 5, 6], [2, 2, 2, 1, 2, 2], 4, 1)
	await _open()
	_check(_camp.shown().map(func(monster: CampMonster) -> int: return monster.where) == [0, 0, 0, 0, 1, 2], "prima chi è in campo, poi la riserva, poi chi è via")
	_check(_camp.looked().index == 0, "si parte dal primo")
	var seen: PackedInt32Array = PackedInt32Array()
	for k: int in 6:
		await _key(KEY_D)
		seen.append(_camp.looked().index)
	_check(seen == PackedInt32Array([1, 2, 3, 4, 5, 0]), "D gira fra tutti", seen)
	await _key(KEY_A)
	_check(_camp.looked().index == 5, "A torna indietro")
	await _key(KEY_LEFT)
	await _key(KEY_LEFT)
	_check(_camp.looked().index == 3, "anche le frecce")
	await _frames(40)
	var stage: CampStage = _camp.stage()
	_check(stage.figure(3).feet.distance_to(stage.config.front) < 0.01 and stage.figure(5).feet.distance_to(stage.config.front) > 2.0, "chi si guarda sta davanti, e chi c'era è tornato al suo posto")
	# Di fretta: niente resta a metà.
	for k: int in 9:
		await _key(KEY_D)
	await _frames(60)
	var astray: PackedInt32Array = PackedInt32Array()
	for k: int in 6:
		if stage.figure(k).feet.distance_to(stage.figure(k).home) > 0.01 or (k == _camp.looked().index) != (stage.figure(k).home == stage.config.front):
			astray.append(k)
	_check(astray.is_empty(), "anche scorrendo di fretta tutti finiscono al loro posto", astray)
	await _back()


func _mouse() -> void:
	await _open()
	await _frames(40)
	var tags: Array[Rect2] = _camp.tag_rects()
	_slide(tags[2].get_center())
	await _frames(4)
	_check(_camp.looked().index == 0, "passando col mouse non si cambia")
	_click(tags[2].get_center(), MOUSE_BUTTON_LEFT)
	await _frames(40)
	_check(_camp.looked().index == 2, "un clic sul nome lo porta davanti", _camp.looked().display_name)
	var missed: PackedStringArray = PackedStringArray()
	for k: int in 6:
		_camp.look_at_one((k + 1) % 6)
		await _frames(40)
		_click(_camp.tag_rects()[k].get_center(), MOUSE_BUTTON_LEFT)
		if _camp.looked().index != k:
			missed.append(_camp.shown()[k].display_name)
	_check(missed.is_empty(), "così ognuno", missed)
	_camp.look_at_one(1)
	await _frames(40)
	_click(_camp.stage().body_of(2).get_center(), MOUSE_BUTTON_LEFT)
	_check(_camp.looked().index == 2, "e anche un clic sul corpo", _camp.looked().display_name)
	_click(Vector2(1500.0, 700.0), MOUSE_BUTTON_LEFT)
	_check(_camp.looked().index == 2 and _camp.is_open(), "un clic sulla colonna non fa niente")
	await _frames(2)
	_click((_camp.buttons()[0][0] as Rect2).get_center(), MOUSE_BUTTON_LEFT)
	_check(_camp.looked().index == 3, "il comando A D si può premere")
	_click((_camp.buttons()[1][0] as Rect2).get_center(), MOUSE_BUTTON_LEFT)
	await _frames(2)
	_check(not _camp.is_open() and _pause.page() == PauseMenu.Page.ROOT, "e anche Esc")
	await _key(KEY_ENTER)
	_click(tags[2].get_center(), MOUSE_BUTTON_LEFT)
	_check(_camp.looked().index == 0, "appena aperta, il secondo di un doppio clic non conta")
	await _frames(30)
	_click(Vector2(700.0, 300.0), MOUSE_BUTTON_RIGHT)
	await _frames(2)
	_check(not _camp.is_open(), "il tasto destro torna indietro")
	await _frames(30)


# --- Le ossa --------------------------------------------------------------------------------------

func _bones() -> void:
	# Due a terra (uno galleggiava), uno con poca vita.
	_fake([0, 2, 1, 5, 7, 3], [2, 1, 1, 2, 0, 2], 4, 1, [1, 2])
	_camp.on_monster_life_changed(3, 20.0, 98.0)
	_pause._show_squad()
	await _frames(30)
	var stage: CampStage = _camp.stage()
	var wrong: PackedStringArray = PackedStringArray()
	var stiff: PackedStringArray = PackedStringArray()
	var before: Array[PackedVector2Array] = []
	for k: int in 6:
		var figure: RigFigure = stage.figure(k)
		var monster: CampMonster = _camp.shown()[k]
		if figure.body == null or figure.body.data != monster.rig() or figure.layers != 0:
			wrong.append(monster.display_name)
			before.append(PackedVector2Array())
			continue
		before.append(_joints(figure.body))
	await _frames(25)
	for k: int in 6:
		if stage.figure(k).body != null and (_stirred(before[k], _joints(stage.figure(k).body)) < 1.0) != _camp.shown()[k].is_down:
			stiff.append(_camp.shown()[k].display_name)
	_check(wrong.is_empty(), "ognuno ha le ossa del suo stadio, e il disegno intero non si vede", wrong)
	_check(stiff.is_empty(), "chi è in piedi respira, chi è a terra sta fermo", stiff)
	var high: PackedStringArray = PackedStringArray()
	for k: int in [1, 2]:
		var body: RigBody = stage.figure(k).body
		if body.clip != stage.figure(k).move_name("fall") or stage.body_of(k).size.y > stage._sheet_part(k, 0.92) or body.lowest_point() < -8.0:
			high.append("%s %s %s" % [_camp.shown()[k].display_name, body.clip, body.reach()])
	_check(high.is_empty(), "chi è a terra è crollato, e il suo nome scende con lui", high)
	_check(stage.figure(3).is_tired() and not stage.figure(0).is_tired() and not stage.figure(1).is_tired(), "chi ha poca vita sta curvo")
	var loose: PackedStringArray = PackedStringArray()
	for k: int in 6:
		var planted: int = stage.figure(k)._shades()[-1].get_shader_parameter(&"footings")
		if (planted > 1) == (_camp.shown()[k].floats() and not _camp.shown()[k].is_down):
			loose.append(_camp.shown()[k].display_name)
	_check(loose.is_empty(), "l'ombra parte dalle zampe di chi tocca terra, e resta staccata da chi sta sospeso", loose)
	_footings()
	_camp.look_at_one(3)
	await _frames(6)
	_check(stage.figure(3).body.clip == stage.figure(3).move_name("hop"), "chi viene davanti salta con le sue zampe", stage.figure(3).body.clip)
	await _frames(40)
	var shown: Array[bool] = []
	for turn: int in 2:
		# Le squadre finte non sentono i segnali: qui il tasto non arriva (quello vero si prova all'inizio).
		_camp.on_bones_toggled()
		await _frames(2)
		shown.append(range(6).all(func(k: int) -> bool: return (stage.figure(k).body == null) == (turn == 0) and stage.figure(k).layers == (1 if turn == 0 else 0)))
	_check(shown[0] and shown[1], "si può tornare ai disegni interi, e di nuovo alle ossa", shown)
	_pause.back()
	await _frames(30)


# Di quanti pixel si è mosso l'osso che si è mosso di più.
func _stirred(before: PackedVector2Array, now: PackedVector2Array) -> float:
	var most: float = 0.0
	for i: int in now.size():
		most = maxf(most, now[i].distance_to(before[i]))
	return most


# Di tutti i disegni: ogni punto in cui il disegno tocca terra ha il suo appoggio, mai più in alto dei piedi.
func _footings() -> void:
	var wrong: PackedStringArray = PackedStringArray()
	for data: MonsterData in (load("res://data/config/roster.tres") as RosterData).monsters:
		for stage: int in 3:
			var picture: Texture2D = data.stages[stage].sprite
			var image: Image = picture.get_image()
			var side: int = image.get_width()
			var footing: PackedFloat32Array = Footing.of_picture(picture, false)
			var turned: PackedFloat32Array = Footing.of_picture(picture, true)
			turned.reverse()
			var touches: int = 0
			var above: float = 0.0
			for x: int in side:
				var slice: float = float(x) / side * Footing.SLICES
				var low: float = lerpf(footing[int(slice)], footing[mini(int(slice) + 1, Footing.SLICES)], fposmod(slice, 1.0))
				for up: int in int(Footing.HIGHEST * side):
					if image.get_pixel(x, side - 1 - up).a > Footing.INK:
						above = maxf(above, low - float(up) / side)
						touches += int(absf(low - float(up) / side) < 0.015)
						break
			if above > 0.03 or touches < 8 or turned != footing:
				wrong.append("%s: sopra i piedi di %.3f, tocca in %d colonne" % [data.name_at(stage), above, touches])
	_check(wrong.is_empty(), "i 24 disegni trovano i loro appoggi, anche girati", wrong)


func _joints(body: RigBody) -> PackedVector2Array:
	var all: PackedVector2Array = PackedVector2Array()
	for i: int in body.get_bone_count():
		all.append(body.moved(i))
	return all


# --- Il bivacco -----------------------------------------------------------------------------------

# Tutte le linee, in tutti gli stadi e in ogni posto: i nomi non si coprono, i musi si vedono.
func _seats() -> void:
	var crossed: PackedStringArray = PackedStringArray()
	var hidden: PackedStringArray = PackedStringArray()
	var outside: PackedStringArray = PackedStringArray()
	var lost: PackedStringArray = PackedStringArray()
	var stage: CampStage = _camp.stage()
	for turn: int in 8:
		for grown: int in 3:
			var who: Array = range(6).map(func(k: int) -> int: return (k + turn) % 8)
			_fake(who, range(6).map(func(k: int) -> int: return mini(grown + k % 2, 2)), 4 - turn % 3, 2, [turn % 6] if grown == 0 else [])
			_camp.on_wanted(true)
			for looked: int in 6:
				_camp.look_at_one(looked)
				await _frames(24)
				var tags: Array[Rect2] = _camp.tag_rects()
				var case: String = "%d.%d.%d" % [turn, grown, looked]
				for a: int in 6:
					if _seen(a) < LEAST_SEEN:
						lost.append("%s %s (%d) al %d%%" % [case, _camp.shown()[a].display_name, a, roundi(_seen(a) * 100.0)])
					if tags[a].size == Vector2.ZERO:
						continue
					if not Rect2(0.0, 0.0, CampStage.FRAME.x, CampStage.FRAME.y).encloses(tags[a]) or tags[a].end.x > stage.config.page_left - 20.0:
						outside.append("%s %s" % [case, _camp.shown()[a].display_name])
					for b: int in a:
						if tags[b].size != Vector2.ZERO and tags[a].intersects(tags[b]):
							crossed.append("%s: %s e %s" % [case, _camp.shown()[a].display_name, _camp.shown()[b].display_name])
				if stage.body_of(looked).end.x > stage.config.page_left - 20.0 or stage.body_of(looked).end.y > CampStage.FRAME.y - 60.0 or stage.body_of(looked).position.x < 0.0:
					hidden.append("%s %s" % [case, stage.body_of(looked)])
			_camp.on_wanted(false)
	_check(crossed.is_empty(), "in 144 bivacchi nessun nome ne copre un altro", crossed.slice(0, 6))
	_check(outside.is_empty(), "e nessuno finisce sulla colonna o fuori", outside.slice(0, 6))
	_check(hidden.is_empty(), "chi si guarda si vede intero", hidden.slice(0, 6))
	_check(lost.is_empty(), "e di ogni altro si vede almeno metà", lost.slice(0, 30))
	var covered: PackedStringArray = PackedStringArray()
	for grown: Dictionary in stage.scenery().planted():
		var plant: Vector3 = grown["at"]
		var spot: Vector2 = stage._on_sheet(plant)
		if spot.x < stage.config.page_left and stage.config.shot.depth_of(plant) < stage.config.shot.depth_of(stage.config.field_seats[3]) and spot.y > 0.0 and spot.x > 0.0:
			covered.append(str(plant))
	_check(covered.is_empty(), "nessuna pianta davanti al fuoco", covered.slice(0, 6))


# Quanta parte del disegno di k si vede: il resto lo coprono i disegni di chi gli sta davanti.
func _seen(k: int) -> float:
	var stage: CampStage = _camp.stage()
	var shot: DuelShot = stage.config.shot
	var whole: Rect2 = _sheet_of(k)
	var before: Array[int] = []
	for other: int in _camp.shown().size():
		if other != k and shot.depth_of(stage.figure(other).feet) < shot.depth_of(stage.figure(k).feet) and _sheet_of(other).intersects(whole):
			before.append(other)
	var all: int = 0
	var free: int = 0
	for step: int in GRAIN * GRAIN:
		var point: Vector2 = whole.position + whole.size * (Vector2(step % GRAIN, step / GRAIN) + Vector2(0.5, 0.5)) / GRAIN
		if _is_ink(k, point):
			all += 1
			free += 0 if before.any(_is_ink.bind(point)) else 1
	return free / maxf(all, 1.0)


# Il foglio intero del disegno di k, e se in quel punto c'è disegno.
func _sheet_of(k: int) -> Rect2:
	var stage: CampStage = _camp.stage()
	var figure: DuelFigure = stage.figure(k)
	var view: Basis = stage.config.shot.view()
	var feet: Vector3 = figure.feet + Vector3.UP * (figure.lift + stage.hover_of(k))
	var low: Vector2 = stage._on_sheet(feet - view.x * figure.side * 0.5)
	return Rect2(low, stage._on_sheet(feet + view.x * figure.side * 0.5 + view.y * figure.side) - low).abs()


func _is_ink(k: int, point: Vector2) -> bool:
	var whole: Rect2 = _sheet_of(k)
	if not whole.has_point(point):
		return false
	var picture: Texture2D = _camp.shown()[k].picture
	if not _inks.has(picture):
		_inks[picture] = picture.get_image()
	var ink: Image = _inks[picture]
	var share: Vector2 = (point - whole.position) / whole.size
	if _camp.stage().figure(k).painted(&"flip"):
		share.x = 1.0 - share.x
	return ink.get_pixelv(Vector2i(share * Vector2(ink.get_size())).min(ink.get_size() - Vector2i.ONE)).a > 0.5


# --- Cosa si legge --------------------------------------------------------------------------------

func _page_reads() -> void:
	_fake([0, 2], [1, 1], 1, 1)
	_camp.on_wanted(true)
	var monster: CampMonster = _camp.looked()
	var told: String = _camp.page().told()
	_check(told.contains(monster.display_name) and told.contains("Fuoco, livello 3. Vita 98 su 98"), "nome, elemento, livello e vita", told)
	_check(monster.moves.all(func(move: CampMonster.Move) -> bool: return told.contains("%s: %s" % [move.data.display_name, CampMonster.numbers(move)]) and told.contains(monster.does(move)) and told.contains(move.data.character.display_name)), "ogni mossa coi suoi numeri, cosa fa e il carattere")
	_check(told.contains(monster.passive.display_name) and told.contains(monster.passive.description) and told.contains("Nel duello: " + monster.passive.duel_text), "la passiva e cosa fa, anche nel duello")
	_check(told.contains("Imparerà Wildfire: morti nel fuoco 21 su 30."), "la prossima mossa", monster.goal_line())
	_check(told.contains("Evolve: Terrore 23 su 50, o livello 12."), "e l'evoluzione", monster.growth_line())
	_check(_camp.looked().place_line().is_empty() and _camp.shown()[1].place_line() == "In riserva.", "chi è in riserva lo dice")
	# Carte e gemma.
	monster.moves[0].cards = {_card(): 2}
	monster.moves[0].gem = LINKS.gems[0]
	_camp.page().show_monster(monster)
	told = _camp.page().told()
	_check(told.contains("Carte.") and told.contains("per 2") and told.contains(LINKS.gems[0].display_name) and told.contains(LINKS.gems[0].price_text), "le carte prese e la gemma", told.substr(0, 400))
	_camp.on_wanted(false)


func _card() -> StringName:
	return CampMonster.UPGRADES.kinds[0].id


# Il testo più lungo che può capitare, per ogni mostro in ogni stadio, con le sue quattro mosse più
# lunghe, tutte con una gemma e tre carte.
func _page_fits() -> void:
	var tight: PackedStringArray = PackedStringArray()
	var least: int = 99
	var lowest: float = 0.0
	var longest_gem: MoveGemData = LINKS.gems[0]
	for gem: MoveGemData in LINKS.gems:
		if gem.text.length() + gem.price_text.length() > longest_gem.text.length() + longest_gem.price_text.length():
			longest_gem = gem
	for data: MonsterData in ROSTER.monsters:
		for stage: int in data.stages.size():
			for passive: PassiveData in data.all_passives():
				var monster: CampMonster = CampMonster.new()
				monster.data = data
				monster.stage = stage
				monster.display_name = data.name_at(stage)
				monster.passive = passive
				monster.level = 30
				monster.life = 288.0
				monster.max_life = 288.0
				monster.where = CampMonster.Where.AWAY
				monster.goal = "Nemici spinti contro un ostacolo 100/250 → Battering Ram"
				monster.growth = "" if stage == 2 else "Evolve: Terrore 23/50  ·  o Liv. 12"
				var all: Array[CampMonster.Move] = []
				for entry: MoveEntry in data.stages[0].signatures + data.stages[1].signatures + data.stages[2].signatures + data.start_moves + data.level_moves:
					var move: CampMonster.Move = CampMonster.Move.new()
					move.data = entry.move
					all.append(move)
				all.sort_custom(func(a: CampMonster.Move, b: CampMonster.Move) -> bool: return _long(monster, a) > _long(monster, b))
				monster.moves.assign(all.slice(0, 4))
				for full: bool in [false, true]:
					if full:
						for move: CampMonster.Move in monster.moves:
							move.gem = longest_gem
							for k: int in 3:
								move.cards[CampMonster.UPGRADES.kinds[k].id] = 3
					_camp.page().show_monster(monster)
					least = mini(least, _camp.page().smallest())
					lowest = maxf(lowest, _camp.page().end())
					if _camp.page().end() > _camp.config.page_bottom + 1.0 or _camp.page().smallest() < (_camp.config.least_size if full else 21):
						if OS.get_cmdline_user_args().has("--tell"):
							print("      ", monster.display_name, ": ", monster.moves.map(func(move: CampMonster.Move) -> String: return "%s %d" % [move.data.display_name, _long(monster, move)]))
						tight.append("%s, %s%s: fino a %d, %d punti" % [monster.display_name, passive.display_name, ", piena" if full else "", _camp.page().end(), _camp.page().smallest()])
	_check(tight.is_empty(), "il testo più lungo di ogni mostro sta nella colonna (fino a %d, %d punti)" % [lowest, least], tight)


func _long(monster: CampMonster, move: CampMonster.Move) -> int:
	return monster.does(move).length() + "".join(CampMonster.character(move)).length()


# --- Squadre finte -----------------------------------------------------------------------------

# Una squadra qualsiasi: who = numeri nel roster, i primi field in campo, poi reserve, gli altri via.
func _fake(who: Array, stages: Array, field: int, reserve: int, down: Array = []) -> void:
	for link: Dictionary in _camp.get_incoming_connections():
		if (link["signal"] as Signal).get_object() not in [_pause, _camp._sheet]:
			(link["signal"] as Signal).disconnect(link["callable"])
	var moves: Array[TechniqueData] = []
	var owners: Array[MonsterData] = []
	var slots: PackedInt32Array = PackedInt32Array()
	var names: PackedStringArray = PackedStringArray()
	var pictures: Array[Texture2D] = []
	var passives: Array[PassiveData] = []
	for k: int in who.size():
		var data: MonsterData = ROSTER.monsters[who[k]]
		names.append(data.name_at(stages[k]))
		pictures.append(data.sprite_at(stages[k]))
		passives.append(data.passives[0])
		var own: Array[TechniqueData] = []
		for entry: MoveEntry in data.stages[stages[k]].signatures + data.start_moves + data.level_moves:
			if entry.move != null and own.size() < 4:
				own.append(entry.move)
		for move: TechniqueData in own:
			moves.append(move)
			owners.append(data)
			slots.append(k)
		_camp.on_monster_level_changed(k, 3 + k * 2, 0.0, 1.0)
		_camp.on_monster_life_changed(k, 0.0 if down.has(k) else 98.0 - k * 7.0, 98.0)
		_camp.on_goal_progress_changed(k, "Morti nel fuoco %d/30 → Wildfire" % (21 + k))
		_camp.on_evolution_progress_changed(k, "" if stages[k] == 2 else "Evolve: Terrore 23/50  ·  o Liv. 12")
		if down.has(k):
			_camp.on_monster_knocked_out(k)
		else:
			_camp.on_monster_revived(k, false)
	_camp.on_techniques_changed(moves, owners, slots)
	_camp.on_monster_names_changed(names)
	_camp.on_monster_sprites_changed(pictures)
	_camp.on_monster_stages_changed(PackedInt32Array(stages))
	_camp.on_passives_changed(passives)
	_camp.on_field_changed(PackedInt32Array(range(field)), PackedInt32Array(range(field, field + reserve)))
	_camp.on_places_changed(maxi(field, 4), 3, false, false)


func _tour() -> void:
	await _start()
	await _frames(20)
	await _key(KEY_ESCAPE)
	await _frames(25)
	await _key(KEY_S)
	await _key(KEY_S)
	await _frames(20)
	await _key(KEY_ENTER)
	await _frames(50)
	for code: Key in [KEY_D, KEY_D]:
		await _key(code)
		await _frames(35)
	await _key(KEY_ESCAPE)
	await _frames(25)
	_fake([0, 2, 1, 4, 5, 6], [2, 2, 1, 1, 2, 2], 4, 2, [2])
	await _key(KEY_ENTER)
	await _frames(45)
	for code: Key in [KEY_D, KEY_D, KEY_D, KEY_D, KEY_D, KEY_A]:
		await _key(code)
		await _frames(35)
	await _key(KEY_ESCAPE)
	await _frames(20)
	await _key(KEY_ESCAPE)
	await _frames(20)
	get_tree().quit()


# --- Foto ----------------------------------------------------------------------------------------

func _photos() -> void:
	if _pause.page() == PauseMenu.Page.NONE:
		await _key(KEY_ESCAPE)
	await _photo("pausa")
	# Come nel bozzetto.
	for shot: Array in [["bozzetto", [0, 2, 1, 5], [2, 1, 1, 0], 3, 1, []], ["sei", [0, 2, 1, 4, 5, 6], [2, 2, 2, 1, 2, 2], 4, 2, []],
			["sei_b", [7, 6, 3, 1, 5, 4], [2, 2, 2, 2, 0, 1], 3, 3, []], ["uno", [3], [0], 1, 0, []], ["due", [6, 1], [1, 0], 2, 0, []],
			["guai", [0, 2, 1, 5, 7], [1, 2, 1, 1, 2], 3, 1, [0, 2, 3]]]:
		_fake(shot[1], shot[2], shot[3], shot[4], shot[5])
		_pause._show_squad()
		await _photo(shot[0])
		if shot[0] == "sei" or shot[0] == "guai":
			for k: int in range(1, (shot[1] as Array).size()):
				_camp.look_at_one(k)
				await _photo("%s_%d" % [shot[0], k])
		_pause.back()
		await _frames(20)


# --- Attrezzi ----------------------------------------------------------------------------------------

# Dal gioco: Esc, giù fino a Squadra, Invio.
func _open() -> void:
	await _key(KEY_ESCAPE)
	await _key(KEY_S)
	await _key(KEY_S)
	await _key(KEY_ENTER)
	await _frames(20)


func _back() -> void:
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	await _frames(30)


func _slide(at: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = at
	get_viewport().push_input(event, true)


func _click(at: Vector2, button: MouseButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.position = at
		event.button_index = button
		event.pressed = pressed
		get_viewport().push_input(event, true)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _photo(called: String) -> void:
	await _frames(50)
	RenderingServer.render_loop_enabled = true
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, called])
	RenderingServer.render_loop_enabled = false


func _check(good: bool, what: String, more: Variant = "") -> void:
	_checks += 1
	if not good:
		_failed += 1
	print("%s %s%s" % ["[ok]" if good else "[NO]", what, "" if (good and str(more).length() > 90) or str(more).is_empty() else ": " + str(more)])
