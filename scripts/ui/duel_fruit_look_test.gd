extends "res://scripts/ui/duel_acts_test.gd"
## Prova del colpo dell'attacco base nel duello e di come lo cambiano i frutti
## (docs/superpowers/plans/2026-12-28-frutti-duello-il-colpo-che-cambia-aspetto.md).
## -- --only=colpo|frutti|segnali|resta --quit-at-end   (--headless --fixed-fps 60)
## Con xvfb-run: --shots=<cartella> --takes=furetto_mascherato:doppianana+pomodorosso*,lemure  (* = maturo)

const LOOKS: PackedStringArray = ["furetto_mascherato", "medusa_ciclope", "colibri_vortice", "talpa_geode", "lumaca_felce", "lemure", "tartaruga_cyborg", "tasso_occhi"]
const LEAD_SLACK: float = 0.04

## Chi è in campo, dal primo posto; e cosa ha mangiato ("doppianana", maturo con "*").
var _crew: PackedStringArray = ["furetto_mascherato"]
var _eaten: Array[PackedStringArray] = []
var _bright: bool = false
## Di quanto erano alzati i colpi disegnati.
var _rises: Array[float] = []


func _ready() -> void:
	var played: DuelConfig = load("res://data/config/duel.tres")
	played.interventions = false
	played.orders = false
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--only="):
			_only = option.trim_prefix("--only=")
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--shots="):
			await _shoot(option.trim_prefix("--shots="))
			get_tree().quit()
			return
	if _part("colpo"):
		await _check_hit()
	if _part("frutti"):
		await _check_fruits()
		await _check_pairs()
	print("Il colpo dell'attacco base: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _process(delta: float) -> void:
	super(delta)
	if is_instance_valid(_stage) and _stage.boss_figure() != null:
		var flash: Variant = _stage.boss_figure().painted(&"flash")
		_bright = _bright or (flash != null and flash as float > 0.1)


func _squad(count: int, move: TechniqueData) -> DuelSetup:
	var setup: DuelSetup = super(count, move)
	for i: int in count:
		var fighter: DuelFighter = setup.fighters[i]
		fighter.monster = load("res://data/monsters/%s.tres" % _crew[i % _crew.size()])
		# Elenchi nuovi: quelli copiati sono ancora di SQUAD.
		fighter.fruits = [] as Array[FruitData]
		fighter.ripe = [] as Array[FruitData]
		for what: String in _eaten[i] if i < _eaten.size() else PackedStringArray():
			var fruit: FruitData = load("res://data/fruits/%s.tres" % what.trim_suffix("*"))
			fighter.fruits.append(fruit)
			if what.ends_with("*"):
				fighter.ripe.append(fruit)
	return setup


# Un attacco base del primo mostro; risponde quanto è durato.
func _attack() -> float:
	_events.clear()
	_rises.clear()
	if not _stage.hits_raised.is_connected(_note_rise):
		_stage.hits_raised.connect(_note_rise)
	_bright = false
	var from: float = _clock
	_duel.on_action_chosen(0)
	await _wait_for("action_resolved")
	return from


func _note_rise(height: float) -> void:
	if height != 0.0:
		_rises.append(height)


func _drawn(sheet: VfxSheet) -> Array[Array]:
	return _events.filter(func(event: Array) -> bool: return event[0] == "area_shown" and event[2][6] == sheet)


func _when(what: String) -> float:
	for event: Array in _events:
		if event[0] == what:
			return event[1]
	return INF


# --- Il colpo, senza frutti ---

func _check_hit() -> void:
	var sheets: Array[VfxSheet] = []
	for who: String in LOOKS:
		_crew = [who]
		var shot: BaseShotData = (load("res://data/monsters/%s.tres" % who) as MonsterData).base_shot
		_check("%s: ha il suo colpo e il suo raggio" % who, shot.duel_sheet != null and shot.duel_beam != null, "nessun disegno")
		if shot.duel_sheet == null:
			continue
		_check("%s: il colpo è solo suo" % who, not sheets.has(shot.duel_sheet))
		sheets.append(shot.duel_sheet)
		await _open(1, null)
		var stars: Array = []
		_stage.hits_shown.connect(func(...args: Array) -> void: stars.append(args))
		var from: float = await _attack()
		var drawn: Array[Array] = _drawn(shot.duel_sheet)
		_check("%s: il colpo parte una volta sola" % who, drawn.size() == 1, str(drawn.size()))
		if drawn.is_empty():
			continue
		var lead: float = DuelStage.DEFAULT_CONFIG.lead_of_sheet(shot.duel_sheet)
		_check("%s: batte all'impatto" % who, lead > 0.0 and absf(_when("action_resolved") - drawn[0][1] - lead) <= LEAD_SLACK, "%.2f prima, atteso %.2f" % [_when("action_resolved") - drawn[0][1], lead])
		_check("%s: ha il suo colore" % who, drawn[0][2][4] == _duel._setup.fighters[0].monster.primary_type.color)
		await _wait_for("turn_changed")
		_check("%s: niente stellina sopra, né boss bianco" % who, stars.is_empty() and not _bright, "%d stelle, bianco %s" % [stars.size(), _bright])
		_check("%s: la scena sta in %.1f s" % [who, BASE_MAX], _clock - from <= BASE_MAX + FRAME, "%.2f" % (_clock - from))
	# Spento, tutto è come prima.
	_crew = ["furetto_mascherato"]
	DuelStage.DEFAULT_CONFIG.set(&"base_hits", false)
	await _open(1, null)
	await _attack()
	await _pause(0.1)
	_check("spento: niente disegno e il lampo di prima", _count("area_shown") == 0 and _bright)
	DuelStage.DEFAULT_CONFIG.set(&"base_hits", true)


# --- I frutti lo cambiano ---

# Un attacco base di chi ha mangiato questi frutti; i disegni che si sono visti (nell'ordine) e il boss.
func _strike(who: String, eaten: String, wounded: bool = false) -> Array[Array]:
	_crew = [who]
	_eaten = [eaten.split("+", false)]
	await _open(1, null)
	if wounded:
		var life: PackedFloat32Array = _duel._life.duplicate()
		life[0] *= 0.5
		_duel._life = life
	var from: float = await _attack()
	await _wait_for("turn_changed")
	_check("%s con %s: la scena sta in %.1f s" % [who, eaten, BASE_MAX], _clock - from <= BASE_MAX + FRAME, "%.2f" % (_clock - from))
	var shot: BaseShotData = _duel._setup.fighters[0].monster.base_shot
	return _drawn(shot.duel_sheet) + _drawn(shot.duel_beam)


func _spots(drawn: Array[Array]) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for event: Array in drawn:
		spots.append(event[2][1])
	return spots


func _check_fruits() -> void:
	var config: DuelStageConfig = DuelStage.DEFAULT_CONFIG
	var who: String = "furetto_mascherato"
	var fire: Color = (load("res://data/types/fire.tres") as TypeData).color
	var plain: Array[Array] = await _strike(who, "")
	_check("senza frutti: un colpo", plain.size() == 1)
	var size: float = plain[0][2][3]
	for case: Array in [["doppianana", 2], ["doppianana*", 4]]:
		var drawn: Array[Array] = await _strike(who, case[0])
		_check("%s: %d colpi" % case, drawn.size() == case[1], str(drawn.size()))
		var spots: Array[Vector2] = _spots(drawn)
		var across: Array = spots.map(func(at: Vector2) -> float: return Vector3(at.x, 0.0, at.y).dot(_stage.get("_basis").x))
		across.sort()
		for k: int in range(1, across.size()):
			_check("%s: affiancati a un passo" % case[0], absf(across[k] - across[k - 1] - config.fruit_copy_step * _stage.boss_figure().side) < 0.05, str(across))
	var big: Array[Array] = await _strike(who, "cocomerone")
	var sunk: float = _rises[0] if _rises.size() == 1 else 0.0
	var chest: float = config.fruit_chest * _stage.boss_figure().side
	_check("Cocomerone: cresce attorno al petto, non dai piedi", absf(sunk + (big[0][2][3] / size - 1.0) * chest) < 0.05, str(sunk))
	var ripe: Array[Array] = await _strike(who, "cocomerone*")
	var hurt: Array[Array] = await _strike(who, "cocomerone", true)
	_check("Cocomerone: enorme, maturo ancora di più, normale da ferito", big[0][2][3] > size * 1.35 and ripe[0][2][3] > big[0][2][3] * 1.1 and ripe[0][2][3] <= size * config.fruit_size_max + 0.01 and is_equal_approx(hurt[0][2][3], size), "%s" % [[size, big[0][2][3], ripe[0][2][3], hurt[0][2][3]]])
	var red: Array[Array] = await _strike("medusa_ciclope", "pomodorosso")
	_check("Pomodorosso: la medusa colpisce col fuoco", red.size() == 1 and red[0][2][4] == fire)
	var ray: Array[Array] = await _strike(who, "susinferno")
	_check("Susinferno: è il raggio", ray.size() == 1 and ray[0][2][6] == _duel._setup.fighters[0].monster.base_shot.duel_beam)
	await _strike(who, "susinferno+doppianana")
	_check("due raggi: uno sopra l'altro", _rises.size() == 2 and _rises[0] * _rises[1] < 0.0, str(_rises))
	await _strike("talpa_geode", "cocomerone+doppianana")
	_check("gli spuntoni partono sempre da terra", _rises.is_empty(), str(_rises))
	var all: Array[Array] = await _strike("medusa_ciclope", "doppianana+cocomerone+pomodorosso")
	_check("tre frutti: due colpi enormi e di fuoco", all.size() == 2 and all.all(func(event: Array) -> bool: return event[2][3] > size * 1.35 and event[2][4] == fire), str(all.size()))
	# Quello oltre i posti dorme.
	var over: Array[Array] = await _strike(who, "pomodorosso+uvalanga+fichiodi+doppianana")
	_check("un frutto oltre i posti non conta", over.size() == 1)
	# L'attacco regalato ha i frutti, il contrattacco no.
	_eaten = [PackedStringArray(["doppianana"])]
	await _open(1, null)
	var sheet: VfxSheet = _duel._setup.fighters[0].monster.base_shot.duel_sheet
	_duel._confirm(0, _duel._base_attack.bind(true))
	await _wait_for("action_resolved")
	await _pause(0.3)
	_check("attacco base regalato: due colpi", _drawn(sheet).size() == 2)
	_events.clear()
	_duel.counter_incoming.emit(0, _duel._setup.fighters[0].monster.primary_type)
	_duel.counter_resolved.emit(0, _duel._setup.fighters[0].monster.primary_type, 5, 0)
	await _pause(0.3)
	_check("contrattacco: resta com'è", _drawn(sheet).is_empty())


# Ogni coppia di frutti, normali e maturi, su un colpo che vola e uno che esce da terra.
func _check_pairs() -> void:
	var fruits: Array = (load("res://data/config/fruits.tres") as FruitConfig).fruits.map(func(one: FruitData) -> String: return one.resource_path.get_file().get_basename())
	for who: String in ["furetto_mascherato", "talpa_geode"]:
		for a: int in fruits.size():
			for b: int in range(a, fruits.size()):
				var drawn: Array[Array] = await _strike(who, fruits[a] + "*" if a == b else "%s+%s" % [fruits[a], fruits[b]])
				_check("%s con %s e %s: si vede" % [who, fruits[a], fruits[b]], not drawn.is_empty())


# --- Le foto ---

func _option(what: String, normal: String) -> String:
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--%s=" % what):
			return option.trim_prefix("--%s=" % what)
	return normal


# Una striscia per presa: il colpo in quattro momenti. Fra una foto e l'altra non si disegna niente,
# se no ci vogliono minuti (vuole --fixed-fps).
func _shoot(folder: String) -> void:
	for take: String in _option("takes", ",".join(LOOKS)).split(","):
		var parts: PackedStringArray = take.split(":")
		_crew = [parts[0], "tartaruga_cyborg", "lumaca_felce"]
		_eaten = [parts[1].split("+") if parts.size() > 1 else PackedStringArray()]
		await _open(3, null)
		_stage.on_overview_changed(false)
		_camera.go(_camera.aim(), 0.0, 1.0)
		await _pause(0.1)
		var from: float = _clock
		var impact: float = _stage.numbers().numbers_of(DuelMoveData.Act.ASSAULT, true).impact()
		_play(0)
		var photos: Array[Image] = []
		for moment: float in [-0.03, 0.06, 0.2, 0.42]:
			while _clock - from < impact + moment:
				RenderingServer.render_loop_enabled = _clock - from > impact + moment - 0.06
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			photos.append(get_viewport().get_texture().get_image())
		_save(photos, "%s/%s.png" % [folder, take.replace(":", "-").replace("*", "X")])


# Le foto in fila, a metà grandezza.
func _save(photos: Array[Image], path: String) -> void:
	var size: Vector2i = photos[0].get_size() / 2
	var strip: Image = Image.create_empty(size.x * photos.size(), size.y, false, photos[0].get_format())
	for k: int in photos.size():
		photos[k].resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
		strip.blit_rect(photos[k], Rect2i(Vector2i.ZERO, size), Vector2i(size.x * k, 0))
	strip.save_png(path)
