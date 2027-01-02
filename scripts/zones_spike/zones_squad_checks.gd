extends Node
## Le prove della squadra offerta e del posto in più nella brughiera, coi tasti, una classe
## per volta: tools/godot.sh --headless --fixed-fps 60 --path . scenes/tests/test_zones_squad.tscn -- --class=0
## (0 Specialista, 1 Stratega, 2 Cacciatore). --shots=<cartella> con
## xvfb-run fotografa le schermate.

const CLASS_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C]
const MOVE_KEYS: Array[Key] = [KEY_Q, KEY_E, KEY_R, KEY_F, KEY_T, KEY_Y]
const PAUSE: int = 24

@onready var _select: ZonesSquadSelect = $Main/SquadSelect
@onready var _offers: ZonesOffers = $Main/ZonesOffers
@onready var _screen: ZonesOfferScreen = $Main/ZonesOfferScreen
@onready var _squad: Squad = $Main/Squad
@onready var _reserve: ReserveSystem = $Main/Reserve
@onready var _draw: ZonesDraw = $Main/ZonesDraw
@onready var _war: ZonesWar = $Main/ZonesWar
@onready var _tamer: Tamer = $Main/Tamer
@onready var _prizes: ZonesPrizes = $Main/ZonesPrizes
@onready var _prize_screen: ZonesPrizeScreen = $Main/ZonesPrizeScreen
@onready var _hud: ZonesHud = $Main/ZonesHud

var _shots: String = ""
var _checks: int = 0
var _failures: int = 0
var _class: int = 0
var _starts: int = 0


func _enter_tree() -> void:
	# I premi girati accanto alla loro luce hanno la loro prova (test_prize_film.tscn).
	($Main/CardScene as CardScene).prize_config = null


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--class="):
			_class = int(arg.trim_prefix("--class="))
		elif arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	_draw.with_events = false
	_draw.with_storm = false
	($Main/ZonesDraw as ZonesDraw).with_quarter = false
	_draw.with_errands = false
	_select.squad_chosen.connect(func(_monsters: Array[MonsterData]) -> void: _starts += 1)
	_run.call_deferred()


func _run() -> void:
	# Nessuno prende esperienza: niente carte in mezzo.
	for system: Node in [$Main/ProgressionSystem, $Main/MonsterLevels]:
		for link: Dictionary in system.get_incoming_connections():
			if (link["signal"] as Signal).get_name() in [&"enemies_defeated", &"enemies_defeated_by"]:
				(link["signal"] as Signal).disconnect(link["callable"])
	# Con lo schermo finto disegnare è lento: si disegna solo quando si fotografa.
	RenderingServer.render_loop_enabled = _shots.is_empty()
	await _frames(PAUSE)
	_rules()
	await _choose()
	await _places()
	print("PROVA SQUADRA OFFERTA, classe %d: %d controlli, %d sbagliati" % [_class, _checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# --- Le regole ---------------------------------------------------------------------------

func _rules() -> void:
	var roster: Array[MonsterData] = _offers.roster.monsters
	var wrong: int = 0
	var unhelped: int = 0
	var changing: int = 0
	var same: int = 0
	var passives: Dictionary = {}
	for first: MonsterData in roster:
		for n: int in 40:
			var code: String = "S%d" % n
			var team: Array[MonsterData] = [first]
			for place: int in 3:
				var three: Array[MonsterData] = _offers.offers_for(code, team, [])
				var other: Array[MonsterData] = _offers.offers_for(code, team, three)
				for trio: Array[MonsterData] in [three, other]:
					wrong += 1 if trio.size() != 3 or trio.any(func(one: MonsterData) -> bool: return team.has(one) or trio.count(one) > 1) else 0
					unhelped += 1 if not trio.any(func(one: MonsterData) -> bool: return _offers.helps(first, one)) and roster.any(func(one: MonsterData) -> bool: return not team.has(one) and _offers.helps(first, one)) else 0
				same += 1 if three != _offers.offers_for(code, team, []) else 0
				changing += 1 if other.filter(func(one: MonsterData) -> bool: return three.has(one)).size() > maxi(6 - (roster.size() - team.size()), 0) + 1 else 0
				passives[_offers.passive_for(code, three[0])] = true
				team.append(three[n % 3])
	_check("sempre tre creature diverse, mai una che c'è già", wrong == 0, "%d sbagliate" % wrong)
	_check("almeno una batte un elemento a cui il primo è debole", unhelped == 0, "%d senza" % unhelped)
	_check("stesso codice e stessa squadra, stesse tre", same == 0)
	_check("cambiandole ne arrivano di nuove, finché ce ne sono", changing == 0, "%d" % changing)
	_check("le passive cambiano", passives.size() > 8, "%d diverse" % passives.size())


# Mostro e classe già scelti: due Invio.
func _go() -> void:
	for n: int in 2:
		await _key(KEY_ENTER)


# --- La scelta -----------------------------------------------------------------------------

func _choose() -> void:
	var tamer_class: ClassData = _select.roster.classes[_class]
	_check("si parte dal primo mostro", _select.page().told().begins_with("Con chi parti?"), _select.page().told().left(40))
	var note: String = ZonesObstacleData.note_for(_select._keys, _select.roster.monsters[_select.current_monster()])
	_check("si legge quale ostacolo rompe, e quanti ce ne sono", _select._keys.size() == 8 and note.begins_with("Rompe") and _select.page().told().contains(note), note)
	await _shot("primo")
	await _key(CLASS_KEYS[_class])
	_select.take(0)
	_select.take(1)
	_check("se ne sceglie uno solo, l'ultimo guardato", _select._selected() == PackedInt32Array([1]) and _select.can_start(), _select.status_text())
	_select.take(0)
	await _go()
	await _pause()
	var first: Array[MonsterData] = _screen.monsters().duplicate()
	_check("poi arrivano tre offerte, e la partita aspetta", _screen.page() == ZonesOfferScreen.Page.OFFERS and first.size() == 3 and _starts == 0 and _screen.board().seats().size() == tamer_class.field_monsters)
	_check("le scritte stanno nelle fasce", _texts_fit(), _misfits())
	var lines: int = 0
	for k: int in 3:
		_screen.look_at_choice(k)
		var told: String = ZonesObstacleData.note_for(_select._keys, first[k])
		lines += 1 if (told == "" or told in _screen.board().shown_info()) and ("Rompe" in _screen.board().shown_info()) == (told != "") else 0
	_screen.look_at_choice(0)
	_check("anche per ogni offerta", lines == 3, str(lines))
	await _shot("offerte")
	await _key(KEY_ESCAPE)
	await _frames(3)
	var reopened: bool = _screen.page() == ZonesOfferScreen.Page.CLOSED and _select._open and _select._selected() == PackedInt32Array([0])
	await _go()
	await _pause()
	_check("Esc torna al primo mostro; ripreso lui, le stesse tre", reopened and _screen.monsters() == first)
	await _key(KEY_4)
	await _pause()
	var second: Array[MonsterData] = _screen.monsters().duplicate()
	_check("4 le cambia tutte e tre", second.size() == 3 and not second.any(func(one: MonsterData) -> bool: return first.has(one)))
	await _key(KEY_4)
	await _pause()
	await _key(KEY_ESCAPE)
	await _go()
	await _pause()
	_check("una volta sola, e tornando indietro restano le nuove", _screen.monsters() == second)
	var team: Array[MonsterData] = [_select.roster.monsters[0]]
	var wanted: Array = []
	for place: int in range(1, tamer_class.field_monsters):
		if place > 1:
			_check("poi un'altra offerta, senza Esc per tornare al primo", _screen.page() == ZonesOfferScreen.Page.OFFERS and not _screen._back.visible and not _screen._can_reroll and not _screen.monsters().any(func(one: MonsterData) -> bool: return team.has(one)))
		var taken: MonsterData = _screen.monsters()[1]
		await _key(KEY_2)
		await _pause()
		if place == 1:
			_check("poi le sue mosse", _screen.page() == ZonesOfferScreen.Page.MOVES and _screen.picked_moves().size() == 2)
			_check("le scritte delle mosse stanno nelle fasce", _texts_fit(), _misfits())
			_check("e dietro c'è solo lei, nel suo habitat", _screen.stage() != null and _screen.stage().home_count() == 1 and _screen.stage().trying() != null)
			await _shot("mosse")
			await _key(KEY_ESCAPE)
			await _pause()
			_check("Esc torna alle stesse tre", _screen.page() == ZonesOfferScreen.Page.OFFERS and _screen.monsters() == second)
			await _key(KEY_2)
			await _pause()
			await _key(KEY_Q)
			await _key(KEY_ENTER)
			_check("con una mossa in meno non si va avanti", _screen.page() == ZonesOfferScreen.Page.MOVES and _screen.picked_moves().size() == 1)
			await _key(MOVE_KEYS[_screen._choices.size() - 1])
		team.append(taken)
		wanted.append(_screen.picked_moves())
		if place == 2:
			await _shot("mosse_2")
		await _key(KEY_ENTER)
		await _pause()
	_check("alla fine la partita parte, una volta sola", _starts == 1 and _screen.page() == ZonesOfferScreen.Page.CLOSED and _squad.monsters == team, "%d" % _squad.monsters.size())
	var moves_right: bool = true
	for k: int in wanted.size():
		for move: TechniqueData in wanted[k]:
			moves_right = moves_right and range(_squad._techniques.size()).any(func(slot: int) -> bool: return _squad._technique_owner[slot] == k + 1 and _squad._technique_sources[slot] == move)
	_check("ognuno con le mosse scelte", moves_right and not wanted.is_empty())
	_check("i posti sono quelli della classe", _reserve._field_places == tamer_class.field_monsters and _reserve._places == mini(tamer_class.reserve_monsters, 5 - tamer_class.field_monsters), "%d + %d" % [_reserve._field_places, _reserve._places])
	var kinds: Array = _war.config.strongholds.map(func(place: StrongholdData) -> int: return place.prize.kind)
	_check("fra i premi: la Cura e i posti che mancano a sei", kinds.count(ZonesPrizeData.Kind.CURE) == 1 and kinds.count(ZonesPrizeData.Kind.PLACE) == 6 - _reserve._field_places - _reserve._places, "%s" % [kinds])


# Un attimo, e poi finché non sono comparse le scritte: mentre la telecamera arriva i tasti non scelgono.
func _pause() -> void:
	await _frames(PAUSE)
	while _screen.page() != ZonesOfferScreen.Page.CLOSED and not _screen.board().is_out():
		await get_tree().process_frame


# --- I posti -------------------------------------------------------------------------------

func _places() -> void:
	var config: ZonesConfig = _war.config
	var seat: ZonesPrizeData = config.prizes.filter(func(prize: ZonesPrizeData) -> bool: return prize.kind == ZonesPrizeData.Kind.PLACE)[0]
	for place: StrongholdData in config.strongholds:
		place.prize = seat
	var field: int = _reserve._field_places
	var had: int = _squad.monsters.size()
	if field == 4:
		await _open_prize(0)
		_check("con quattro in campo si può solo in riserva", not _prize_screen.can_pick(0) and _prize_screen.can_pick(1))
		await _shot("posto_solo_riserva")
		await _key(KEY_1)
		_check("il tasto spento non fa niente", _prize_screen.page() == ZonesPrizeScreen.Page.PLACE)
		await _key(KEY_2)
		await _frames(5)
		_check("un posto in più in riserva", _reserve._places == 2 and _hud.news() == "Un posto in più in riserva", _hud.news())
		await _key(KEY_F8)
		await _key(KEY_F8)
		_check("e ci stanno in due", _reserve._reserve.size() == 2 and _squad.monsters.size() == 6)
	elif field == 3:
		await _key(KEY_F8)
		await _frames(5)
		await _open_prize(0)
		_check("si può scegliere: campo o riserva", _prize_screen.can_pick(0) and _prize_screen.can_pick(1) and _prize_screen.facts()[0].sentence.contains(_squad.monsters[had].name_at(0)), _prize_screen.facts()[0].sentence)
		await _shot("posto_campo")
		await _key(KEY_ESCAPE)
		await _frames(5)
		_check("Esc: il premio resta", _prizes.state_of(0) == ZonesPrizes.State.LIT and _reserve._field_places == 3)
		await _open_prize(0)
		await _key(KEY_1)
		await _frames(10)
		_check("in campo entra subito il primo della riserva", _reserve._field.size() == 4 and _reserve._reserve.is_empty() and _squad._views[had].visible and _squad._arriving[had] == 0)
		await _frames(120)
		await _shot("posto_entrato")
		_check("sta con gli altri", _squad._world_positions[had].distance_to(_squad._tamer_pos) < 25.0, "a %.1f" % _squad._world_positions[had].distance_to(_squad._tamer_pos))
		await _key(KEY_F8)
		await _key(KEY_F8)
		_check("la riserva ha ancora i suoi due posti", _reserve._reserve.size() == 2 and _squad.monsters.size() == 6)
		_check("e nel duello entrano in quattro", ($Main/DuelGate as DuelGate).snapshot().fighters.size() == 4)
	else:
		await _open_prize(0)
		await _key(KEY_1)
		await _frames(5)
		_check("con la riserva vuota il posto in campo aspetta", _reserve._field_places == 3 and _reserve._field.size() == 2 and _hud.news() == "Un posto in più in campo", _hud.news())
		var rooms: Array = []
		_reserve.room_changed.connect(func(free: int, _next: int) -> void: rooms.append(free))
		await _key(KEY_F8)
		_check("il prossimo che arriva lo riempie", _reserve._field == PackedInt32Array([0, 1, 2]) and _reserve._reserve.is_empty() and rooms.back() == 2, "%s" % [rooms])
		await _frames(700)
		_check("e compare in campo", _squad._views[2].visible and _squad._arriving[2] == 0)
		await _open_prize(1)
		await _key(KEY_2)
		await _frames(5)
		_check("il secondo posto, in riserva", _reserve._places == 3 and _reserve._field_places == 3)
		for n: int in 3:
			await _key(KEY_F8)
		_check("tre e tre", _reserve._field.size() == 3 and _reserve._reserve.size() == 3)
		await _frames(30)
		await _shot("tre_e_tre")
	($Main/ZonesObstacles as ZonesObstacles).on_stronghold_freed(2)
	_prizes.on_guardian_settled(2)
	await _stand(_prizes.spot(2))
	await _key(KEY_E)
	_check("a sei il premio non serve più, e resta", _prize_screen.page() == ZonesPrizeScreen.Page.CLOSED and _prizes.state_of(2) == ZonesPrizes.State.LIT and _hud.news() == "La squadra è già al completo", _hud.news())
	await _frames(120)
	_check("il gioco va avanti", $Main/TimeSystem.sim_speed == 1.0 and _reserve._field_places + _reserve._places == 6)


# Come in partita: libera la roccaforte, l'ostacolo sparisce (se no E sarebbe per lui).
func _open_prize(index: int) -> void:
	($Main/ZonesObstacles as ZonesObstacles).on_stronghold_freed(index)
	_prizes.on_guardian_settled(index)
	await _stand(_prizes.spot(index))
	await _key(KEY_E)
	await _frames(PAUSE)


func _stand(at: Vector2) -> void:
	_tamer.hp = _tamer.data.max_hp
	_tamer.global_position = Vector3(at.x, 0.0, at.y)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)
	await _frames(6)


# --- Attrezzi -------------------------------------------------------------------------------

func _texts_fit() -> bool:
	return _misfits().is_empty()


func _misfits() -> String:
	var found: PackedStringArray = PackedStringArray()
	for slab: ChoiceSlab in _screen.slabs():
		found.append_array(SlabChecks.wrong(slab))
	for text: Array in _screen.board().texts():
		if not Rect2(20.0, 10.0, 1880.0, 1060.0).encloses(EnamelBoard.text_rect(text)):
			found.append("%s fuori: %s" % [text[0], EnamelBoard.text_rect(text)])
	return "; ".join(found)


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


func _shot(called: String) -> void:
	if _shots.is_empty():
		return
	await _frames(30)
	RenderingServer.render_loop_enabled = true
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/squadra_%d_%s.jpg" % [_shots, _class, called], 0.85)
	RenderingServer.render_loop_enabled = false


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	_failures += 0 if good else 1
	print("%s %s%s" % ["ok  " if good else "NO  ", what, "" if detail.is_empty() else " (%s)" % detail])
