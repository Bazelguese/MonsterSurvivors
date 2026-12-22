extends Control
## Prova del passo L2 dei colpi legati: le regole pure (LinkRules). Quale
## carattere vale in coda, quanto cresce una mossa, quanto costa, quali gemme e
## secondi caratteri può ricevere. Nel gioco non cambia ancora niente.
## Opzioni dopo "--":
##   --quit-at-end   si chiude da sola dopo i controlli (codice 1 se qualcosa non va)

const CONFIG: LinksConfig = preload("res://data/config/links.tres")
const TOLERANCE: float = 0.001
## Costo di una tecnica e sovrapprezzo per lo stesso mostro (design).
const BASE: float = 25.0
const REPEAT: float = 10.0

var _checks: int = 0
var _failed: int = 0
var _lines: PackedStringArray = []


func _ready() -> void:
	_check_holds()
	_check_active()
	_check_scale()
	_check_grow()
	_check_cost()
	_check_useful()
	var summary: String = "Colpi legati, regole: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed]
	print(summary)
	_show(summary)
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	var line: String = ("[ok] " if ok else "[NO] ") + what
	print(line)
	_lines.append(line)


func _near(a: float, b: float) -> bool:
	return absf(a - b) <= TOLERANCE


func _character(id: MoveCharacterData.Id) -> MoveCharacterData:
	for character: MoveCharacterData in CONFIG.characters:
		if character.id == id:
			return character
	return null


# La gemma del file; second serve solo a Doppia natura (copia).
func _gem(id: MoveGemData.Id, second: MoveCharacterData.Id = MoveCharacterData.Id.NONE) -> MoveGemData:
	for gem: MoveGemData in CONFIG.gems:
		if gem.id == id:
			if second == MoveCharacterData.Id.NONE:
				return gem
			var copy: MoveGemData = gem.duplicate()
			copy.second = _character(second)
			return copy
	return null


func _move(id: MoveCharacterData.Id) -> TechniqueData:
	var move := TechniqueData.new()
	move.character = _character(id)
	move.damage = 10.0
	return move


# Una coda: un carattere per mossa, nessuna gemma.
func _queue(ids: Array) -> Array[TechniqueData]:
	var moves: Array[TechniqueData] = []
	for id: MoveCharacterData.Id in ids:
		moves.append(_move(id))
	return moves


# Le gemme della coda: null dove non ce n'è.
func _gems(count: int, at: Dictionary = {}) -> Array[MoveGemData]:
	var gems: Array[MoveGemData] = []
	gems.resize(count)
	for place: int in at:
		gems[place] = at[place]
	return gems


func _check_holds() -> void:
	var when := MoveCharacterData.When
	# Quando -> per code da 1 a 4, i posti in cui vale.
	var expected: Dictionary = {
		when.ALWAYS: [[0], [0, 1], [0, 1, 2], [0, 1, 2, 3]],
		when.FIRST: [[0], [0], [0], [0]],
		when.NOT_LAST: [[], [0], [0, 1], [0, 1, 2]],
		when.MIDDLE: [[], [], [1], [1, 2]],
		when.NOT_FIRST: [[], [1], [1, 2], [1, 2, 3]],
		when.LAST: [[0], [1], [2], [3]],
	}
	for value: int in expected:
		var got: Array = []
		for total: int in range(1, 5):
			var places: Array = []
			for place: int in total:
				if LinkRules.holds(value, place, total):
					places.append(place)
			got.append(places)
		_check(got == expected[value], "%s, code da 1 a 4: %s" % [MoveCharacterData.When.keys()[value], got])


func _check_active() -> void:
	var id := MoveCharacterData.Id
	var two: Array[TechniqueData] = _queue([id.PIVOT, id.PIVOT])
	_check(LinkRules.active_at(two, _gems(2), 0).is_empty() and LinkRules.active_at(two, _gems(2), 1).is_empty(), "Perno mai attivo con 2 mosse")
	var three: Array[TechniqueData] = _queue([id.PIVOT, id.PIVOT, id.PIVOT])
	_check(LinkRules.active_at(three, _gems(3), 1) == [id.PIVOT], "Perno attivo in mezzo a 3")

	var stubborn: MoveGemData = _gem(MoveGemData.Id.STUBBORN)
	var everywhere: bool = true
	for character: MoveCharacterData in CONFIG.characters:
		for total: int in range(1, 5):
			var moves: Array[TechniqueData] = _queue(range(total).map(func(_i: int) -> int: return character.id))
			for place: int in total:
				everywhere = everywhere and LinkRules.active_at(moves, _gems(total, {place: stubborn}), place) == [character.id]
	_check(everywhere, "Testarda attiva ovunque")

	var double: MoveGemData = _gem(MoveGemData.Id.DOUBLE, id.CLOSER)
	var pair: Array[TechniqueData] = _queue([id.HOOK, id.DOMINO])
	_check(LinkRules.active_at(pair, _gems(2, {1: double}), 1) == [id.DOMINO, id.CLOSER], "Doppia natura aggiunge il secondo, se vale")
	_check(LinkRules.active_at(pair, _gems(2, {0: double}), 0) == [id.HOOK], "il secondo non vale fuori posto")

	var mirror: MoveGemData = _gem(MoveGemData.Id.MIRROR)
	_check(LinkRules.active_at(pair, _gems(2, {0: mirror}), 0) == [id.HOOK], "Specchio al primo posto non aggiunge niente")
	_check(LinkRules.active_at(pair, _gems(2, {0: double, 1: mirror}), 1) == [id.DOMINO, id.HOOK], "Specchio copia solo il carattere fisso di una Doppia natura")
	var last: Array[TechniqueData] = _queue([id.CLOSER, id.DOMINO, id.HOOK])
	_check(LinkRules.active_at(last, _gems(3, {1: mirror}), 1) == [id.DOMINO, id.CLOSER], "una Chiusura copiata vale anche se non è l'ultima")
	var first: Array[TechniqueData] = _queue([id.OPENER, id.DOMINO])
	_check(LinkRules.active_at(first, _gems(2, {1: mirror}), 1) == [id.DOMINO, id.OPENER], "un Apripista copiato in seconda vale")
	var same: Array[TechniqueData] = _queue([id.HOOK, id.HOOK])
	_check(LinkRules.active_at(same, _gems(2, {1: mirror}), 1) == [id.HOOK], "nessun carattere doppio")
	var bare: Array[TechniqueData] = [TechniqueData.new(), _move(id.HOOK)]
	_check(LinkRules.active_at(bare, _gems(2), 0).is_empty() and LinkRules.active_at(bare, _gems(2, {1: mirror}), 1) == [id.HOOK], "mossa senza carattere: ignorata")


func _check_scale() -> void:
	var id := MoveCharacterData.Id
	var opener: Array[TechniqueData] = _queue([id.OPENER, id.SNOWBALL])
	_check(_near(LinkRules.scale_at(opener, _gems(2), 0, 0, CONFIG), 1.6), "Apripista: 1,6")
	_check(_near(LinkRules.scale_at(opener, _gems(2), 1, 10, CONFIG), 1.7), "Valanga con 10 legati: 1,7")
	_check(_near(LinkRules.scale_at(opener, _gems(2), 1, 20, CONFIG), 2.2), "Valanga con 20 legati: 2,2, non 2,4")
	var helped: Array[TechniqueData] = _queue([id.HELPER, id.HOOK, id.HOOK])
	_check(_near(LinkRules.scale_at(helped, _gems(3), 0, 0, CONFIG), 1.0), "la Spalla non ingrandisce sé stessa")
	_check(_near(LinkRules.scale_at(helped, _gems(3), 1, 0, CONFIG), 1.6), "la mossa dopo una Spalla: 1,6")
	_check(_near(LinkRules.scale_at(helped, _gems(3), 2, 0, CONFIG), 1.0), "la seconda dopo: 1")
	var both: Array[TechniqueData] = _queue([id.HELPER, id.SNOWBALL])
	_check(_near(LinkRules.scale_at(both, _gems(2), 1, 20, CONFIG), 2.2), "Spalla e Valanga con 20 legati: 2,2")
	var stubborn: Array[TechniqueData] = _queue([id.HELPER, id.OPENER])
	var gems: Array[MoveGemData] = _gems(2, {1: _gem(MoveGemData.Id.STUBBORN)})
	_check(_near(LinkRules.scale_at(stubborn, gems, 1, 20, CONFIG), 2.2), "Spalla e Apripista Testardo: 2,2, non 2,56")
	var mirrored: Array[TechniqueData] = _queue([id.OPENER, id.SNOWBALL])
	var mirror: Array[MoveGemData] = _gems(2, {1: _gem(MoveGemData.Id.MIRROR)})
	_check(_near(LinkRules.scale_at(mirrored, mirror, 1, 20, CONFIG), 2.2), "Apripista, poi Valanga con Specchio e 20 legati: 2,2")
	_check(_near(LinkRules.scale_at(mirrored, mirror, 1, 0, CONFIG), 1.6), "la stessa senza legati: 1,6 dell'Apripista copiato")


func _check_grow() -> void:
	var line := TechniqueData.new()
	line.shape = TechniqueData.Shape.LINE
	line.width = 2.0
	line.attack_range = 10.0
	var old: Dictionary = LinkRules.grow(line, {"width": 2.0, "attack_range": 10.0}, 2.0, CONFIG)
	_check(_near(line.width, 4.0) and _near(line.attack_range, 15.0), "linea ×2: larga il doppio, lunga 1,5 (%.2f, %.2f)" % [line.width, line.attack_range])
	_check(old == {"width": 2.0, "attack_range": 10.0}, "restituisce i valori di prima, solo di ciò che cambia: %s" % old)

	var circle := TechniqueData.new()
	circle.shape = TechniqueData.Shape.CIRCLE
	circle.radius = 3.0
	circle.hit_radius = 1.0
	circle.burst_radius = 2.0
	circle.attack_range = 8.0
	old = LinkRules.grow(circle, {}, 1.6, CONFIG)
	_check(_near(circle.radius, 4.8) and _near(circle.hit_radius, 1.6) and _near(circle.burst_radius, 3.2), "cerchio ×1,6: raggi")
	_check(_near(circle.attack_range, 8.0) and not old.has("attack_range"), "cerchio: la gittata non cambia")
	_check(circle.width == 0.0 and circle.angle_degrees == 0.0 and old.size() == 3, "ciò che non ha resta a zero")
	for key: String in old:
		circle.set(key, old[key])
	_check(_near(circle.radius, 3.0) and _near(circle.hit_radius, 1.0) and _near(circle.burst_radius, 2.0), "rimessi a posto")

	var cone := TechniqueData.new()
	cone.shape = TechniqueData.Shape.CONE
	cone.angle_degrees = 200.0
	cone.attack_range = 8.0
	# Fuori dalla raffica era lungo 4: un'alterazione l'ha raddoppiato.
	LinkRules.grow(cone, {"angle_degrees": 200.0, "attack_range": 4.0}, 1.6, CONFIG)
	_check(_near(cone.attack_range, 8.0), "cono raddoppiato da un'alterazione, con Apripista: resta ×2 (%.2f)" % cone.attack_range)
	_check(_near(cone.angle_degrees, 320.0), "cono: angolo ×1,6")
	LinkRules.grow(cone, {"angle_degrees": 200.0, "attack_range": 4.0}, 1.6, CONFIG)
	_check(_near(cone.angle_degrees, 360.0), "angolo al massimo 360")

	var wide := TechniqueData.new()
	wide.radius = 4.0
	# Fuori dalla raffica 2: il tetto è 4,4.
	LinkRules.grow(wide, {"radius": 2.0}, 1.6, CONFIG)
	_check(_near(wide.radius, 4.4), "mai oltre 2,2 volte la misura fuori dalla raffica (%.2f)" % wide.radius)
	var long := TechniqueData.new()
	long.shape = TechniqueData.Shape.LINE
	long.attack_range = 10.0
	LinkRules.grow(long, {"attack_range": 10.0}, 2.2, CONFIG)
	LinkRules.grow(long, {"attack_range": 10.0}, 2.2, CONFIG)
	_check(_near(long.attack_range, 16.0), "lunghezza al massimo 1,6 volte (%.2f)" % long.attack_range)


func _cost(gems: Array[MoveGemData], place: int, repeat: int, share: float = 1.0) -> float:
	return LinkRules.cost(BASE, REPEAT, share, repeat, gems, place)


func _total(gems: Array[MoveGemData], repeats: Array) -> float:
	var total: float = 0.0
	for place: int in repeats.size():
		total += _cost(gems, place, repeats[place])
	return total


func _check_cost() -> void:
	var relay: MoveGemData = _gem(MoveGemData.Id.RELAY)
	var mirror: MoveGemData = _gem(MoveGemData.Id.MIRROR)
	var fourth: MoveGemData = _gem(MoveGemData.Id.FOURTH)
	_check(_near(_cost(_gems(1), 0, 0), 25.0), "una mossa: 25")
	_check(_near(_cost(_gems(2), 1, 1), 35.0), "la seconda dello stesso mostro: 35")
	var after: Array[MoveGemData] = _gems(2, {0: relay, 1: mirror})
	_check(_near(_cost(after, 1, 1), 0.0) and LinkRules.is_free(after, 1), "dopo Staffetta 0, anche seconda dello stesso mostro con Specchio")
	_check(_near(_cost(after, 0, 0), 25.0) and not LinkRules.is_free(after, 0), "la Staffetta si paga")
	var third: Array[MoveGemData] = _gems(3, {0: relay})
	_check(not LinkRules.is_free(third, 2) and _near(_cost(third, 2, 0), 25.0), "Staffetta vale solo per la mossa subito dopo")
	var loan: Array[MoveGemData] = _gems(1, {0: _gem(MoveGemData.Id.LOAN)})
	_check(LinkRules.is_free(loan, 0) and _near(_cost(loan, 0, 1), 0.0), "Prestito: 0")

	var four: Array[MoveGemData] = _gems(4, {0: fourth})
	_check(_near(_total(four, [0, 0, 1, 1]), 100.0), "Quarta corda per prima, 2 mostri, 4 mosse: 100")
	var late: Array[MoveGemData] = _gems(3, {2: fourth})
	_check(_near(_cost(late, 1, 1), 35.0) and _near(_cost(late, 2, 2), 45.0), "Quarta corda non sconta sé stessa né quelle prima")
	_check(_near(_cost(_gems(1, {0: mirror}), 0, 0), 35.0), "Specchio: 10 in più")
	_check(_near(_cost(_gems(1), 0, 0, 0.8), 20.0) and _near(_cost(_gems(1, {0: mirror}), 0, 0, 0.8), 30.0), "con lo sconto di Affilatura il supplemento resta 10")
	_check(_near(_cost(_gems(2), 1, 1, 0.8), 28.0), "lo sconto vale anche sul costo dello stesso mostro")

	_check(LinkRules.capacity(_gems(3), 3) == 3, "coda da 3")
	_check(LinkRules.capacity(four, 3) == 4, "con Quarta corda 4")
	_check(LinkRules.capacity(_gems(4, {0: fourth, 1: fourth}), 3) == 4, "due Quarta corda non fanno 5")


func _gem_names(gems: Array[MoveGemData]) -> Array:
	return gems.map(func(gem: MoveGemData) -> int: return gem.id)


func _character_ids(characters: Array[MoveCharacterData]) -> Array:
	return characters.map(func(character: MoveCharacterData) -> int: return character.id)


func _check_useful() -> void:
	var gem := MoveGemData.Id
	var id := MoveCharacterData.Id
	var all: Array = [gem.DOUBLE, gem.MIRROR, gem.FOURTH, gem.RECALL, gem.STUBBORN, gem.RELAY, gem.LONG_THREAD, gem.DOUBLE_KNOT, gem.LOAN]
	var strikes: TechniqueData = _move(id.PIVOT)
	_check(_gem_names(LinkRules.useful_gems(strikes, CONFIG)) == all, "una mossa che colpisce e fa danno: tutte le 9")
	var shield: TechniqueData = _move(id.PIVOT)
	shield.effect = TechniqueData.Effect.SHIELD
	shield.damage = 0.0
	_check(_gem_names(LinkRules.useful_gems(shield, CONFIG)) == [gem.DOUBLE, gem.MIRROR, gem.FOURTH, gem.RECALL, gem.DOUBLE_KNOT, gem.LOAN], "uno scudo: né Filo lungo, né Staffetta, né Testarda")
	var burning: TechniqueData = _move(id.PIVOT)
	burning.damage = 0.0
	burning.damage_per_second = 3.0
	_check(_gem_names(LinkRules.useful_gems(burning, CONFIG)) == all, "il danno al secondo è danno")
	var stun: TechniqueData = _move(id.PIVOT)
	stun.damage = 0.0
	_check(_gem_names(LinkRules.useful_gems(stun, CONFIG)) == [gem.DOUBLE, gem.MIRROR, gem.FOURTH, gem.RECALL, gem.LONG_THREAD, gem.DOUBLE_KNOT, gem.LOAN], "colpisce senza danno: Filo lungo sì, Staffetta e Testarda no")
	for which: int in [id.HOOK, id.DOMINO, id.HELPER, id.NONE]:
		var got: Array = _gem_names(LinkRules.useful_gems(_move(which), CONFIG))
		_check(not got.has(gem.STUBBORN) and got.size() == 8, "%s: niente Testarda" % MoveCharacterData.Id.keys()[which])

	var second: Array = _character_ids(LinkRules.second_characters(strikes, CONFIG))
	_check(second.size() == 11 and not second.has(id.PIVOT), "secondo carattere: gli altri 11, mai il suo")
	_check(_character_ids(LinkRules.second_characters(shield, CONFIG)) == [id.HELPER, id.SAP, id.CLOSER], "chi non colpisce: solo Spalla, Chiusura, Linfa (ha già Perno)")


func _show(summary: String) -> void:
	var label := Label.new()
	label.text = summary + "\n\n" + "\n".join(_lines)
	label.position = Vector2(24, 24)
	label.add_theme_font_size_override("font_size", 14)
	add_child(label)
