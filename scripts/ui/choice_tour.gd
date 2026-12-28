extends Node
## Le scelte nella partita vera (passi S4 e S5 dello smalto), nella brughiera: un giocatore finto
## sceglie la squadra, sale di livello coi tasti di prova, guarda le carte, ne prende una del domatore se
## c'è, fa imparare una mossa sostituendone un'altra, fa evolvere un mostro (con la sua scena di luce) e
## stringe due patti, il secondo a riserva piena. Scena: scenes/tests/test_choice_tour.tscn.
##   -- --quit-at-end          i controlli (--headless --fixed-fps 60)
##   -- --only=cards|moves|evolution|pact   una parte sola
##   -- --tour                 da filmare (con --write-movie), poi chiude
##   -- --shots=<cartella>     le foto (con xvfb-run)

const START_KEYS: Array[Key] = [KEY_X, KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER, KEY_ENTER, KEY_ENTER]

@onready var _cards: LevelUpScreen = $Main/LevelUpScreen
@onready var _learn: LearnMoveScreen = $Main/LearnMoveScreen

var _checks: int = 0
var _failed: int = 0
var _shots: String = ""
# Una parte sola (--only=).
var _only: String = ""
# Quanto si aspetta fra un gesto e l'altro: da filmare si guarda con calma.
var _calm: float = 0.35


func _enter_tree() -> void:
	($Main/SquadSelect as ZonesSquadSelect).offers = false


func _ready() -> void:
	seed(7)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	if args.has("--tour"):
		_calm = 1.1
	elif _shots.is_empty() and not args.has("--quit-at-end"):
		return
	if not _shots.is_empty():
		# Si disegna solo quando si fotografa (vuole --fixed-fps).
		RenderingServer.render_loop_enabled = false
	_run.call_deferred()


func _run() -> void:
	await _wait(0.6)
	for key: Key in START_KEYS:
		await _key(key)
		await _wait(0.1)
	await _wait(2.5)
	if _only in ["", "cards"]:
		await _see_cards()
	if _only in ["", "moves"]:
		await _see_moves()
	if _only in ["", "evolution"]:
		await _see_evolution()
	if _only in ["", "pact"]:
		await _see_pact()
	print("Le scelte nella partita vera: %s (%d controlli, %d sbagliati)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON TORNA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _see_cards() -> void:
	var seen_tamer: bool = false
	for turn: int in 8:
		await _key(KEY_L)
		if not await _until(func() -> bool: return not _cards.shown_cards().is_empty()):
			_check("salendo di livello si aprono le carte", false)
			return
		await _wait(_calm)
		var bad: PackedStringArray = PackedStringArray()
		var tamer: int = -1
		for k: int in _cards.shown_cards().size():
			for slab: ChoiceSlab in _cards.shown_cards():
				bad.append_array(SlabChecks.wrong(slab))
			if _cards.shown_cards()[k].sprite == null and _cards.shown_cards()[k].facts.emblem.size() == 1:
				tamer = k
				_check("la carta del domatore mostra il suo volto", _cards.hero().shown_picture() != null)
				await _shoot("domatore")
			elif k == 0 and turn < 3:
				await _shoot("carte_%d" % turn)
			if k < _cards.shown_cards().size() - 1:
				await _key(KEY_S)
				await _wait(_calm * 0.7)
		_check("le carte del livello %d: tutto si legge" % (turn + 1), bad.is_empty(), "; ".join(bad))
		seen_tamer = seen_tamer or tamer >= 0
		await _key(KEY_ENTER)
		await _wait(0.6)
		await _close_all()
		_check("presa una carta il gioco riparte", _cards.shown_cards().is_empty() and not _cards.get_node("Screen").visible)
		if seen_tamer and turn >= 2 or turn >= 2 and _calm > 1.0:
			break
		await _wait(0.4)


# Si danno livelli ai mostri finché uno ha i posti pieni e una mossa da imparare.
func _see_moves() -> void:
	var seen: Dictionary[String, bool] = {}
	for turn: int in 14:
		await _key(KEY_L, true)
		await _wait(0.9)
		var evolution: EvolutionScreen = $Main/EvolutionScreen
		for step: int in 12:
			if _learn.shown_page() == "":
				if evolution.shown_page() == "":
					break
				await _wait(0.5)
				await _key(KEY_1)
				await _wait(0.3)
				continue
			await _wait(_calm * 1.4)
			var can_learn: bool = _learn.shown_choices()[0]
			_check("%s: si legge tutto" % _learn.shown_title(), _all_told())
			if not seen.has("offer%s" % can_learn):
				seen["offer%s" % can_learn] = true
				await _shoot("proposta_%s" % ("posto" if can_learn else "pieni"))
			if can_learn:
				await _key(KEY_1)
			else:
				await _key(KEY_2)
				await _wait(_calm)
				_check("coi posti pieni si sceglie chi lascia", _learn.shown_page() == "sostituisci" and _learn.slabs().size() == 4)
				for k: int in 3:
					await _key(KEY_S)
					await _wait(_calm)
				await _shoot("sostituisci")
				# L'ultima firma si guarda, ma non si prende.
				if not _learn.replaceable_positions().has(_learn.look()):
					await _key(KEY_ENTER)
					_check("l'ultima firma resta: Invio non la prende", _learn.shown_page() == "sostituisci")
					await _key(KEY_S)
					await _wait(_calm)
				seen["done"] = true
				await _key(KEY_ENTER)
				if _calm > 1.0:
					await _wait(0.8)
					return
			await _wait(0.6)
		if seen.has("done"):
			break
	_check("visto come si lascia una mossa per un'altra", seen.has("done"))


# Si danno livelli ai mostri finché uno evolve: la scena di luce, la strada e, coi posti pieni, la firma.
func _see_evolution() -> void:
	var evolution: EvolutionScreen = $Main/EvolutionScreen
	var seen: Dictionary[String, bool] = {}
	for turn: int in 40:
		if evolution.shown_page() == "" and _learn.shown_page() == "" and not ($Main/EvolutionScene as EvolutionScene).is_playing():
			await _key(KEY_L, true)
		await _wait(0.4)
		if _learn.shown_page() != "":
			await _wait(0.4)
			await _key(KEY_1 if _learn.shown_choices()[0] else KEY_3)
			continue
		if evolution.shown_page() == "":
			continue
		await _wait(_calm * 1.6)
		var page: String = evolution.shown_page()
		var bad: PackedStringArray = PackedStringArray()
		for k: int in evolution.slabs().size():
			for slab: ChoiceSlab in evolution.slabs():
				bad.append_array(SlabChecks.wrong(slab))
			if k < evolution.slabs().size() - 1:
				await _key(KEY_S)
				await _wait(_calm * 0.8)
		_check("%s, pagina \"%s\": tutto si legge" % [evolution.board().shown_name(), page], bad.is_empty(), "; ".join(bad))
		if not seen.has(page):
			await _shoot("evoluzione_%s" % page)
		seen[page] = true
		await _key(KEY_ENTER)
		await _wait(0.5)
		if seen.has("firma"):
			break
	_check("viste la strada e la firma coi posti pieni", seen.has("strada") and seen.has("firma"), str(seen.keys()))
	_check("finita l'evoluzione la schermata si chiude", evolution.shown_page() == "")


# Tre patti di fila: con posto in riserva finché ce n'è, poi si lascia un mostro.
func _see_pact() -> void:
	var pact: PactSystem = $Main/PactSystem
	var screen: PactScreen = $Main/PactScreen
	var seen: Dictionary[String, bool] = {}
	for turn: int in 4:
		var kind: EnemyData = load("res://data/enemies/%s_elite.tres" % ["air", "metal", "corruption", "water"][turn]) as EnemyData
		pact.on_elite_defeated(9000 + turn, Vector2.ZERO, kind, -1, 12.0)
		pact._open(9000 + turn)
		for step: int in 8:
			await _wait(_calm * 1.6)
			var page: String = screen.shown_page()
			if page == "":
				break
			var bad: PackedStringArray = PackedStringArray()
			for k: int in screen.choice_count():
				for slab: ChoiceSlab in screen.slabs():
					bad.append_array(SlabChecks.wrong(slab))
				if k < screen.choice_count() - 1:
					await _key(KEY_D)
					await _wait(_calm * 0.8)
			_check("%s, pagina \"%s\": tutto si legge" % [screen.shown_creature(), page], bad.is_empty(), "; ".join(bad))
			if not seen.has(page):
				await _shoot("patto_%s" % page)
			seen[page] = true
			await _key(KEY_ENTER)
			await _wait(0.5)
		_check("il patto è stretto e il gioco riparte", screen.shown_page() == "" and not pact.is_open())
		await _wait(0.8)
		if seen.has("mostri"):
			break
	_check("visto anche chi si lascia, a riserva piena", seen.has("mostri") and seen.has("mosse"), str(seen.keys()))


func _all_told() -> bool:
	for slab: ChoiceSlab in _learn.slabs():
		if not SlabChecks.wrong(slab).is_empty():
			return false
	return _learn.board().name_size() >= 70


# Dopo una carta può aprirsi una mossa da imparare: si impara, o si rifiuta.
func _close_all() -> void:
	for step: int in 6:
		if _learn.shown_page() == "":
			return
		await _wait(_calm)
		await _key(KEY_1 if _learn.shown_choices()[0] else KEY_3)
		await _wait(0.6)


func _shoot(file: String) -> void:
	if _shots.is_empty():
		return
	await _wait(0.5)
	RenderingServer.render_loop_enabled = true
	for k: int in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, file])
	RenderingServer.render_loop_enabled = false


func _key(code: Key, shift: bool = false) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.shift_pressed = shift
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame


func _until(done: Callable) -> bool:
	for k: int in 400:
		if done.call():
			return true
		await get_tree().process_frame
	return false


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _check(what: String, ok: bool, more: String = "") -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("  %s %s%s" % ["ok" if ok else "NO", what, "" if ok else "  (%s)" % more])
