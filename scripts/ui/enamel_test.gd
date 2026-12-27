extends Node
## Vetrina e prova dello smalto (scenes/tests/test_enamel.tscn): in alto ogni attrezzo, sotto i pezzi veri
## del passo S1 (domatore, squadra, All-Out) coi musi delle otto linee. Tasti: 1, 2, 3 lo stadio, Q e W i
## mostri (due, tre, quattro), spazio un colpo. Opzioni dopo "--": --quit-at-end (controlla e si chiude),
## --shots=<cartella> (con lo schermo finto).

const LINES: PackedStringArray = ["furetto_mascherato", "tasso_occhi", "medusa_ciclope", "lemure", "talpa_geode", "colibri_vortice", "lumaca_felce", "tartaruga_cyborg"]
const FACES: PackedStringArray = ["res://art/tamer/tamer_bare_face.png", "res://art/tamer/tamer_hat_face.png", "res://art/tamer/tamer_hood_face.png"]

var _data: Array[MonsterData] = []
var _stage: int = 2
var _from: int = 0
var _squad: int = 3
var _life: int = 91
var _tools: EnamelSheet
var _words: Control
var _medal: TamerMedal = TamerMedal.new()
var _strip: HudStrip = HudStrip.new()
var _badge: AllOutBadge = AllOutBadge.new()
var _checks: int = 0
var _failed: int = 0


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.16, 0.2, 0.17))
	for line: String in LINES:
		_data.append(load("res://data/monsters/%s.tres" % line) as MonsterData)
	_tools = EnamelSheet.new()
	_words = Control.new()
	_words.draw.connect(_draw_words)
	for part: Control in [_tools, _words, _strip, _medal, _badge]:
		add_child(part)
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_carve_tools()
	_show_all()
	var folder: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			folder = arg.trim_prefix("--shots=")
	if not folder.is_empty():
		await _photograph(folder)
	_check_all()
	print("Smalto: %s (%d controlli%s)." % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON TORNA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if not key.pressed:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3:
			_stage = key.keycode - KEY_1
		KEY_Q:
			_from = (_from + _squad) % _data.size()
		KEY_W:
			_squad = _squad + 1 if _squad < 4 else 2
		KEY_SPACE:
			_life = _life - 23 if _life > 23 else 100
	_show_all()


func _show_all() -> void:
	_medal.set_picture(load(FACES[_from % FACES.size()]), Enamel.cloth_of(load("res://art/tamer/wardrobe/scarf_ochre.png")))
	_medal.set_life(_life, 100)
	_medal.set_focus(45.0, 100.0)
	_medal.set_level(3, 49.0, 60.0)
	_badge.set_charge(float(_life), 100.0, 1.0)
	var cards: Array[HudStrip.Card] = []
	for k: int in _squad:
		var data: MonsterData = _data[(_from + k) % _data.size()]
		var card: HudStrip.Card = HudStrip.Card.new()
		card.key = k + 1
		card.element = data.primary_type
		card.sprite = data.sprite_at(_stage)
		card.face = data.face_of(card.sprite)
		card.max_life = 130.0
		card.life = maxf(130.0 - k * 30.0 - (100 - _life), 0.0)
		card.is_down = card.life <= 0.0
		card.gauge = [1.0, 0.4, 0.0, 0.8][k]
		card.tag = "rientra +40%" if k == 1 else ""
		for n: int in 4:
			card.pip_states.append(HudStrip.PipState.DOWN if card.is_down else HudStrip.PipState.COOLING if n == k else HudStrip.PipState.READY)
			card.pip_shares.append(0.5)
		cards.append(card)
	_strip.set_cards(cards)


# In mezzo allo schermo: lame di ogni elemento, gemme, raggi, stoffa.
func _carve_tools() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	_tools.begin()
	for k: int in colors.elements.size():
		var at: Vector2 = Vector2(80.0 + (k % 4) * 440.0, 330.0 + int(k / 4.0) * 90.0)
		_tools.plate(Enamel.blade(at, Vector2(300.0, 50.0), -0.04, 36.0), colors.elements[k], 12.0, at, at + Vector2(270.0, -11.0), 44.0, 0.35 + k * 0.09, 0.9 if k == 2 else 0.0)
		_tools.gem(at + Vector2(350.0, 14.0), 30.0, colors.elements[k], k / 7.0, 7.0, true)
	for k: int in 4:
		var at: Vector2 = Vector2(120.0 + k * 200.0, 540.0)
		_tools.rays(PackedVector2Array([at, at + Vector2(150.0, -12.0), at + Vector2(160.0, 130.0), at + Vector2(-14.0, 140.0)]), colors.elements[k * 2], at + Vector2(70.0, 80.0), k * 0.2)
	_tools.cloth(Vector2(960.0, 520.0), Vector2(60.0, 150.0), Enamel.cloth_of(load("res://art/tamer/wardrobe/scarf_petrol.png")), 1.0)
	_tools.cloth(Vector2(1060.0, 520.0), Vector2(60.0, 150.0), Enamel.cloth_of(load("res://art/tamer/wardrobe/scarf_rust.png")), 2.0)
	_tools.plate(PackedVector2Array([Vector2(1180, 520), Vector2(1560, 500), Vector2(1550, 650), Vector2(1170, 660)]), colors.charge, 16.0, Vector2(1180, 520), Vector2(1560, 500), 140.0, EnamelSheet.FULL, 0.0, colors.gold)
	_tools.commit()


func _draw_words() -> void:
	Enamel.write(_words, Vector2(1220.0, 610.0), "0123456789", 60, Enamel.CONFIG.dark_ink, 0.0, -0.05, false)
	Enamel.write(_words, Vector2(1600.0, 560.0), "è già così", 40, Enamel.CONFIG.bright)
	Enamel.write(_words, Vector2(1600.0, 610.0), "livello 21", Enamel.CONFIG.smallest, Enamel.CONFIG.paper)


func _photograph(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	for one: Vector3i in [Vector3i(2, 0, 3), Vector3i(2, 4, 4), Vector3i(1, 0, 4), Vector3i(1, 4, 4), Vector3i(0, 0, 4), Vector3i(0, 4, 4)]:
		_stage = one.x
		_from = one.y
		_squad = one.z
		_life = 91 if one.x == 2 else 55
		_show_all()
		for frame: int in 40:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/smalto_%d_%d.png" % [folder, one.x + 1, one.y])
	_life = 100
	_show_all()
	for frame: int in 30:
		await get_tree().process_frame
	_life = 20
	_show_all()
	for frame: int in 26:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(folder + "/smalto_colpo.png")


func _check(ok: bool, what: String, seen: Variant = "") -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("  %s %s%s" % ["ok" if ok else "NO", what, "" if ok else " (%s)" % str(seen)])


func _check_all() -> void:
	for file: String in DirAccess.get_files_at("res://data/types"):
		var type: TypeData = load("res://data/types/" + file.trim_suffix(".remap")) as TypeData
		if type != null:
			_check(Enamel.element(type).element == type and Enamel.element(type).tones.size() == Enamel.TONES, "%s ha la sua tavolozza" % type.display_name)
	for data: MonsterData in _data:
		for stage: StageData in data.stages:
			var region: Rect2 = data.face_of(stage.sprite)
			_check(region.has_area() and Rect2(Vector2.ZERO, stage.sprite.get_size()).encloses(region), "%s ha il suo muso, dentro il disegno" % stage.display_name, region)
	var turned: PackedVector2Array = Enamel.blade(Vector2(10.0, 20.0), Vector2(100.0, 30.0), 0.0, 20.0)
	_check(turned == PackedVector2Array([Vector2(10, 20), Vector2(90, 20), Vector2(110, 50), Vector2(10, 50)]), "una lama ha la punta tagliata", turned)
	var fire: EnamelTones = Enamel.CONFIG.elements[0]
	_check(Enamel.tinted(fire.element.color) == fire, "il colore di un elemento usa la sua tavolozza")
	var odd: EnamelTones = Enamel.tinted(Color(0.3, 0.7, 0.55))
	_check(odd.tones.size() == Enamel.TONES and odd.tones[4].v > odd.tones[2].v - 0.01 and odd.tones[2].v > odd.tones[0].v and Enamel.tinted(Color(0.3, 0.7, 0.55)) == odd, "un colore qualunque ne ha una fatta apposta, dal buio alla luce, sempre quella", odd.tones)
	_check(Enamel.wrapped("una riga che va a capo", 30, 120.0).size() > 1 and " ".join(Enamel.wrapped("una riga che va a capo", 30, 120.0)) == "una riga che va a capo", "a capo non si perde niente")
	_check(Enamel.fit("una scritta lunghissima che non ci sta", 60, 100.0) == Enamel.CONFIG.smallest, "una scritta non scende sotto il minimo")
	for letter: String in "àèéìòùÀÈ0123456789/+%!'’·":
		_check(Enamel.CONFIG.font.has_char(letter.unicode_at(0)), "il carattere ha \"%s\"" % letter)
