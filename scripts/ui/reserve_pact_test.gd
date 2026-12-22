extends Node
## Scena di prova del patto con la riserva, passo R5 (docs/PIANO_RISERVA.md):
## scenes/tests/test_reserve_pact.tscn. Nella scena di gioco vera, tre patti di
## fila coi tasti: coi primi due il mostro nuovo va in riserva e non si lascia
## nessuno; col terzo la riserva è piena e si sceglie fra tutti e cinque. Poi un
## quarto, che lascia un mostro in campo. Gli élite sconfitti li annuncia la prova.
## Con -- --quit-at-end si chiude da sola. Per guardare: -- --pose=full (la
## scelta con la riserva piena; --class=specialista per i 6) e --shot=<file>.

const KINDS: Array[EnemyData] = [
	preload("res://data/enemies/lightning_elite.tres"), preload("res://data/enemies/metal_elite.tres"),
	preload("res://data/enemies/corruption_elite.tres"), preload("res://data/enemies/nature_elite.tres")]

@onready var _squad: Squad = $Main/Squad
@onready var _reserve: ReserveSystem = $Main/Reserve
@onready var _levels: MonsterLevels = $Main/MonsterLevels
@onready var _health: MonsterHealth = $Main/MonsterHealth
@onready var _pact: PactSystem = $Main/PactSystem
@onready var _screen: PactScreen = $Main/PactScreen
@onready var _log: Node = $Main/PlaytestLog

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await _frames(3)
	var six: bool = _option("--class=") == "specialista"
	await _key(KEY_Z if six else KEY_X)
	for code: Key in [KEY_1, KEY_2, KEY_3, KEY_4]:
		await _key(code)
	await _key(KEY_ENTER)
	await _frames(5)
	if _option("--pose=") != "":
		await _show_pose()
		return
	await _check_room()
	await _check_pure()
	await _check_full()
	await _check_field()
	print("Patto con la riserva: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


# 1. C'è posto: niente "chi lasci?", il nuovo va in riserva al livello più basso
# di chi è in campo, e il Patto del compagno costa al più alto in campo.
func _check_room() -> void:
	_levels.add_levels(0, 5)
	_levels.add_levels(1, 2)
	_levels.add_levels(2, 3)
	await _close_choices()
	var offer: PactOfferData = _offer(PactOfferData.Effect.OTHER_MONSTER_LEVELS)
	await _open(100, 0, offer)
	_check("la prima pagina dice che c'è posto in riserva", _texts().contains("riserva"), _texts())
	await _key(KEY_1)
	_check("si passa subito alle mosse", _screen.shown_page() == "mosse", _screen.shown_page())
	_check("che dicono dove va", _screen._moves_offer.text.contains("in riserva"), _screen._moves_offer.text)
	await _wait()
	await _key(KEY_ESCAPE)
	_check("Esc torna alle offerte", _screen.shown_page() == "offerte", _screen.shown_page())
	await _wait()
	await _key(KEY_1)
	await _wait()
	await _key(KEY_ENTER)
	_check("nessuno se n'è andato", _reserve.field() == PackedInt32Array([0, 1, 2]) and _reserve.reserve() == PackedInt32Array([3]) and not _pact.is_open(), "%s %s" % [_reserve.field(), _reserve.reserve()])
	_check("il nuovo è della linea dell'élite", _squad.monsters[3] == KINDS[0].monster)
	_check("al livello più basso di chi è in campo", _levels.level_of(3) == 3, "%d" % _levels.level_of(3))
	_check("paga il più alto in campo: 2 livelli", _levels.level_of(0) == 4 and _levels.level_of(1) == 3 and _levels.level_of(2) == 4)
	_check("con le mosse scelte e la vita piena", _squad.moves_of(3).size() >= 2 and is_equal_approx(_health.life_of(3), _health.max_life_of(3)))
	await _frames(5)
	_check("non compare in campo", not _squad._views[3].visible)
	_check("il registro dice che nessuno è uscito", _log._pacts.back()["out"] == "nessuno (in riserva)" and _log._pacts.back()["in"].begins_with(KINDS[0].monster.name_at(0)), str(_log._pacts.back()))


# 2. Ancora un posto, col Patto puro: livello 1.
func _check_pure() -> void:
	await _open(101, 1, _offer(PactOfferData.Effect.RECRUIT_LEVEL))
	await _key(KEY_1)
	await _wait()
	await _key(KEY_ENTER)
	_check("secondo patto: due in riserva", _reserve.reserve() == PackedInt32Array([3, 4]), str(_reserve.reserve()))
	_check("col Patto puro entra al livello 1", _levels.level_of(4) == 1)


# 3. Riserva piena: si sceglie fra tutti e cinque, e si lascia uno della riserva.
func _check_full() -> void:
	await _open(102, 2, _offer(PactOfferData.Effect.MAX_HP_SHARE))
	_check("riserva piena: la prima pagina non promette posti", not _texts().contains("c'è posto"), _texts())
	await _key(KEY_1)
	_check("si chiede chi lasciare", _screen.shown_page() == "mostri", _screen.shown_page())
	var cards: PackedStringArray = _screen.shown_card_texts()
	_check("fra tutti e cinque, e si vede chi è in riserva", cards.size() == 5 and not cards[2].contains("riserva") and cards[3].contains("In riserva") and cards[4].contains("In riserva"), str(cards))
	var first: Rect2 = _screen._card_buttons[0].get_global_rect()
	_check("le carte stanno nello schermo", first.position.x >= 0.0 and _screen._card_buttons[4].get_global_rect().end.x <= 1920.0)
	await _wait()
	await _key(KEY_4)
	_check("il 4 sceglie il quarto", _screen.shown_page() == "mosse" and _screen._moves_offer.text.contains(KINDS[0].monster.name_at(0)), _screen._moves_offer.text)
	await _wait()
	await _key(KEY_ENTER)
	_check("il nuovo prende il suo posto in riserva e il suo livello", _reserve.reserve() == PackedInt32Array([3, 4]) and _squad.monsters[3] == KINDS[2].monster and _levels.level_of(3) == 3 and _squad.monsters.size() == 5)
	await _frames(5)
	_check("e non compare in campo", not _squad._views[3].visible)


# 4. Riserva piena, si lascia uno in campo: il nuovo entra lì. Dopo un cambio
# le carte seguono i posti.
func _check_field() -> void:
	_reserve.swap(1, 4)
	await _open(103, 3, _offer(PactOfferData.Effect.MAX_HP_SHARE))
	await _key(KEY_1)
	await _wait()
	await _key(KEY_2)
	await _wait()
	await _key(KEY_ENTER)
	_check("lasciato chi era nel secondo posto", _reserve.field() == PackedInt32Array([0, 4, 2]) and _squad.monsters[4] == KINDS[3].monster and _levels.level_of(4) == 1)
	await get_tree().create_timer(3.5).timeout
	_check("e il nuovo arriva in campo", _squad._views[4].visible and _squad._arriving[4] == 0)


# --- Aiuti ------------------------------------------------------------------------

func _show_pose() -> void:
	await _key(KEY_F8)
	await _key(KEY_F8)
	await _open(100, 0, _offer(PactOfferData.Effect.MAX_HP_SHARE))
	await _key(KEY_1)
	var shot: String = _option("--shot=")
	if shot != "":
		await get_tree().create_timer(1.0).timeout
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


func _open(id: int, kind: int, offer: PactOfferData) -> void:
	_pact.config = _pact.config.duplicate()
	var offers: Array[PactOfferData] = [offer]
	_pact.config.offers = offers
	_pact.on_elite_defeated(id, Vector2.ZERO, KINDS[kind], 0, 8.0)
	_pact._open(id)
	await _wait()


func _offer(effect: PactOfferData.Effect) -> PactOfferData:
	for offer: PactOfferData in (load("res://data/config/pact.tres") as PactConfig).offers:
		if offer.effect == effect:
			return offer
	return null


# Evoluzioni e mosse da imparare aperte dai livelli: si chiudono.
func _close_choices() -> void:
	var evolution: EvolutionSystem = $Main/EvolutionSystem
	var moves: MovesSystem = $Main/MovesSystem
	for k: int in 20:
		await _frames(2)
		if evolution._current >= 0:
			evolution.on_passive_picked(0)
		if moves.is_open():
			moves.on_refuse_chosen()


func _wait() -> void:
	await get_tree().create_timer(PactScreen.ACCEPT_DELAY + 0.1).timeout


# Tutto quello che c'è scritto nella pagina aperta.
func _texts() -> String:
	var text: String = ""
	for label: Node in _screen._screen.find_children("*", "Label", true, false):
		if (label as Label).is_visible_in_tree():
			text += (label as Label).text.to_lower() + "\n"
	return text


func _option(prefix: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return ""


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail])


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(3)
