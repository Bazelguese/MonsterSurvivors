extends Node
## Le scelte nella partita vera (passi S4 e S5 dello smalto), nella brughiera: un giocatore finto
## sceglie la squadra, sale di livello coi tasti di prova, guarda le carte, ne prende una del domatore se
## c'è, fa imparare una mossa sostituendone un'altra, fa evolvere un mostro (con la sua scena di luce) e
## stringe due patti, il secondo a riserva piena. Scena: scenes/tests/test_choice_tour.tscn.
##   -- --quit-at-end          i controlli (--headless --fixed-fps 60)
##   -- --only=cards|moves|evolution|pact|prize|relic|lair|offers   una parte sola (offers, la squadra
##                             offerta, si vede solo così: viene prima della partita)
##   -- --tour                 da filmare (con --write-movie), poi chiude
##   -- --shots=<cartella>     le foto (con xvfb-run)

const START_KEYS: Array[Key] = [KEY_X, KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER, KEY_ENTER, KEY_ENTER]

@onready var _cards: LevelUpScreen = $Main/LevelUpScreen
@onready var _learn: LearnMoveScreen = $Main/LearnMoveScreen

var _checks: int = 0
var _failed: int = 0
var _shots: String = ""
var _errors: ScriptErrors = ScriptErrors.new()
# Una parte sola (--only=).
var _only: String = ""
# Quanto si aspetta fra un gesto e l'altro: da filmare si guarda con calma.
var _calm: float = 0.35


func _enter_tree() -> void:
	($Main/SquadSelect as ZonesSquadSelect).offers = OS.get_cmdline_user_args().has("--only=offers")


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
	OS.add_logger(_errors)
	await _wait(0.6)
	if _only == "offers":
		await _see_offers()
		await _finish()
		return
	await SquadKeys.play(self, START_KEYS)
	await _wait(2.5)
	if _only in ["", "cards"]:
		await _see_cards()
		await _clear_way("dopo le carte")
	if _only in ["", "moves"]:
		await _see_moves()
		await _clear_way("dopo le mosse")
	if _only in ["", "evolution"]:
		await _see_evolution()
		await _clear_way("dopo l'evoluzione")
	if _only in ["", "pact"]:
		await _see_pact()
		await _clear_way("dopo i patti")
	if _only in ["", "prize"]:
		await _see_prizes()
		await _clear_way("dopo i premi")
	if _only in ["", "relic"]:
		await _see_relic()
		await _clear_way("dopo i cimeli")
	if _only in ["", "lair"]:
		await _see_lair()
	_finish()


func _finish() -> void:
	await _clear_way("alla fine")
	OS.remove_logger(_errors)
	_check("nessun errore di script", _errors.count == 0, _errors.told_all())
	print("Le scelte nella partita vera: %s (%d controlli, %d sbagliati)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON TORNA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


# Chiusa una schermata niente deve restare a coprire i clic: nel Focus non si confermerebbe più una mira.
func _clear_way(when: String) -> void:
	await _wait(1.2)
	var cover: PackedStringArray = ClickCover.over($Main, Vector2(960.0, 540.0))
	_check("%s i clic arrivano al gioco" % when, cover.is_empty(), ", ".join(cover))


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
				# Girate dove si gioca (CardScene) si guarda lui, non il suo ritratto.
				_check("la carta del domatore mostra il domatore", ($Main/CardScene as CardScene).shown_cast().kind == CardCast.Kind.TAMER if _cards.is_filmed() else _cards.hero().shown_picture() != null)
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
				_check("coi posti pieni si sceglie chi lascia", _learn.shown_page() == "sostituisci" and _learn._moves.size() == 4)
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
	for turn: int in 90:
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
				screen.board().settle()
				bad.append_array(SlabChecks.pact_wrong(screen))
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


# La squadra offerta: il primo mostro, poi tre volte "chi ti segue" con le sue mosse.
func _see_offers() -> void:
	var screen: ZonesOfferScreen = $Main/ZonesOfferScreen
	await SquadKeys.play(self, [KEY_X, KEY_1, KEY_ENTER, KEY_ENTER, KEY_ENTER])
	for turn: int in 3:
		if not await _until(func() -> bool: return screen.page() == ZonesOfferScreen.Page.OFFERS and screen.is_ready_to_pick()):
			break
		await _wait(_calm * 1.4)
		for k: int in 2:
			await _key(KEY_D)
			await _wait(_calm)
		_check("posto %d: chi ti segue, tutto si legge" % (turn + 2), _boards_wrong(screen.board()).is_empty(), "; ".join(_boards_wrong(screen.board())))
		await _shoot("offerte_%d" % turn)
		if turn == 0:
			await _key(KEY_4)
			await _until(screen.is_ready_to_pick)
			await _wait(_calm)
		await _key(KEY_ENTER)
		await _wait(_calm * 1.2)
		for k: int in 3:
			await _key(KEY_S)
			await _wait(_calm * 0.7)
		_check("le sue mosse, tutto si legge", _boards_wrong(screen.board()).is_empty(), "; ".join(_boards_wrong(screen.board())))
		await _shoot("offerte_mosse_%d" % turn)
		await _key(KEY_ENTER)
		await _wait(0.2)
	await _wait(1.0)
	_check("squadra fatta, si gioca", screen.page() == ZonesOfferScreen.Page.CLOSED and ($Main/Squad as Squad).monsters.size() == 4)


# Tre premi accesi, presi con E accanto alla loro colonna di luce.
func _see_prizes() -> void:
	var prizes: ZonesPrizes = $Main/ZonesPrizes
	var screen: ZonesPrizeScreen = $Main/ZonesPrizeScreen
	var kinds: PackedStringArray = ["evolution", "moves", "place"]
	for k: int in kinds.size():
		_place_of(k).prize = load("res://data/zones_spike/prize_%s.tres" % kinds[k]) as ZonesPrizeData
		($Main/ZonesObstacles as ZonesObstacles).on_stronghold_freed(k)
		prizes._states[k] = ZonesPrizes.State.DARK
		prizes.on_guardian_settled(k)
		await _stand(prizes.spot(k))
		for turn: int in 6:
			await _through_due()
			if prizes._prompt == k:
				break
		await _key(KEY_E)
		await _until(screen.is_ready_to_pick)
		await _wait(_calm * 1.4)
		_check("premio %s: E apre la scelta e il gioco è fermo" % kinds[k], screen.choice_count() > 1 and ($Main/TimeSystem as TimeSystem).sim_speed == 0.0, _who_waits())
		for page: int in 2:
			for n: int in screen.choice_count():
				await _key(KEY_S)
				await _wait(_calm * 0.8)
			_check("premio %s, pagina %d: tutto si legge" % [kinds[k], page + 1], _boards_wrong(screen.board()).is_empty(), "; ".join(_boards_wrong(screen.board())))
			await _shoot("premio_%s_%d" % [kinds[k], page])
			if k != 1:
				break
			await _key(KEY_1)
			await _wait(_calm)
		await _key(KEY_2 if k == 2 and screen.can_pick(1) else KEY_1)
		await _until(func() -> bool: return not screen.is_giving())
		await _wait(0.6)
		await _through_due()
		_check("preso, si torna a giocare", screen.choice_count() == 0 and ($Main/TimeSystem as TimeSystem).sim_speed > 0.0, _who_waits())


# Chi tiene fermo il gioco, se una scelta non si apre.
func _who_waits() -> String:
	var prizes: ZonesPrizes = $Main/ZonesPrizes
	return "suggerito %d, scelta %s, scena %s, patto %s, in corso %s; evoluzione \"%s\", mossa \"%s\", carte %d, fermo %s" % [prizes._prompt, prizes._choosing, prizes._scene, prizes._pact_near, prizes._teaching, ($Main/EvolutionScreen as EvolutionScreen).shown_page(), _learn.shown_page(), _cards.shown_cards().size(), ($Main/TimeSystem as TimeSystem).sim_speed]


# Le schermate dovute a chi è salito di livello (evoluzione, mossa da imparare, carte) si aprono da sole: si finiscono,
# se no il tasto E aspetta loro.
func _through_due() -> void:
	var evolution: EvolutionScreen = $Main/EvolutionScreen
	for step: int in 40:
		if ($Main/EvolutionScene as EvolutionScene).is_playing():
			await _wait(0.3)
		elif evolution.shown_page() != "":
			await _wait(0.5)
			await _key(KEY_1)
		elif _learn.shown_page() != "":
			await _wait(0.5)
			await _key(KEY_1 if _learn.shown_choices()[0] else KEY_3)
		elif not _cards.shown_cards().is_empty():
			await _wait(0.5)
			await _key(KEY_ENTER)
		else:
			await _wait(0.1)
			if step > 12:
				break


# L'altare di un guardiano.
func _see_relic() -> void:
	var altars: ZonesAltars = $Main/ZonesAltars
	var screen: ZonesRelicScreen = $Main/ZonesRelicScreen
	($Main/ZonesGuard as ZonesGuard).guardian_settled.emit(0)
	var is_up: bool = await _until(func() -> bool: return not altars.altars().is_empty() and altars.altars()[0].state == ZonesAltars.State.WAITING)
	_check("battuto il guardiano si alza l'altare", is_up)
	if not is_up:
		return
	await _stand(altars.altars()[0].at + Vector2(1.6, 0.0))
	await _until(func() -> bool: return altars._prompt == 0)
	await _key(KEY_E)
	await _wait(_calm * 1.6)
	_check("E davanti all'altare: tre cimeli", screen.choice_count() == 3)
	for n: int in 2:
		await _key(KEY_D)
		await _wait(_calm * 1.6)
	_check("i cimeli: tutto si legge", _boards_wrong(screen.board()).is_empty(), "; ".join(_boards_wrong(screen.board())))
	await _shoot("cimelio")
	await _key(KEY_ENTER)
	await _wait(0.8)
	_check("preso, si torna a giocare", not screen.is_open())


# La tana aperta: si guardano le due strade, poi non ancora.
func _see_lair() -> void:
	var war: ZonesWar = $Main/ZonesWar
	var screen: ZonesLairScreen = $Main/ZonesLairScreen
	for k: int in 3:
		war.stronghold_freed.emit(k)
	await _wait(0.4)
	await _stand(($Main/ZonesWar as ZonesWar).config.lair)
	await _key(KEY_E)
	_check("E nella tana chiede conferma", screen.is_open())
	for n: int in 60:
		if screen.is_ready_to_pick():
			break
		await _wait(0.1)
	await _wait(_calm * 0.6)
	_check("la tana: tutto si legge", _boards_wrong(screen.board()).is_empty(), "; ".join(_boards_wrong(screen.board())))
	await _shoot("tana_entra")
	await _key(KEY_D)
	await _wait(_calm * 1.6)
	await _shoot("tana_non_ancora")
	await _key(KEY_ENTER)
	await _wait(1.0)
	_check("non ancora: si torna a giocare", not screen.is_open() and ($Main/TimeSystem as TimeSystem).sim_speed > 0.0)


func _place_of(k: int) -> StrongholdData:
	return ($Main/ZonesWar as ZonesWar).config.strongholds[k]


func _stand(at: Vector2) -> void:
	var tamer: Tamer = $Main/Tamer
	tamer.global_position = Vector3(at.x, 0.0, at.y)
	tamer._stand_on_ground()
	tamer.position_changed.emit(tamer.global_position)
	await _wait(0.3)


# Scritte piccole, fuori dallo schermo o una sopra l'altra.
func _boards_wrong(board: EnamelBoard) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var texts: Array[Array] = board.texts()
	for k: int in texts.size():
		var rect: Rect2 = EnamelBoard.text_rect(texts[k])
		if texts[k][1] < Enamel.CONFIG.smallest or not Rect2(10.0, 0.0, 1900.0, 1080.0).encloses(rect):
			out.append("%s %s" % [texts[k][0], rect])
		for n: int in k:
			if EnamelBoard.text_rect(texts[n]).grow(-3.0).intersects(rect.grow(-3.0)):
				out.append("%s sopra %s" % [texts[k][0], texts[n][0]])
	return out


func _all_told() -> bool:
	return SlabChecks.board_wrong(_learn.board(), _learn.new_move_facts()).is_empty() and _learn.board().name_size() >= 70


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
