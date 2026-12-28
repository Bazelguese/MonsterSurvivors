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
		for what: String in _eaten[i] if i < _eaten.size() else PackedStringArray():
			var fruit: FruitData = load("res://data/fruits/%s.tres" % what.trim_suffix("*"))
			fighter.fruits.append(fruit)
			if what.ends_with("*"):
				fighter.ripe.append(fruit)
	return setup


# Un attacco base del primo mostro; risponde quanto è durato.
func _attack() -> float:
	_events.clear()
	_bright = false
	var from: float = _clock
	_duel.on_action_chosen(0)
	await _wait_for("action_resolved")
	return from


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
