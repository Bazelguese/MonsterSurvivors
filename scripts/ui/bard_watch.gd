class_name BardWatch
extends Node
## Il sorvegliante della Bardatura nelle partite automatiche della brughiera (passo BD5): a ogni fotogramma guarda che
## in sella e a piedi ci sia quello che ci deve essere, e niente di più. Guarda e basta: non tocca la partita.
## Quello che cambia ha un attimo per assestarsi (il tuffo, i pezzi che cadono): conta solo ciò che resta sbagliato più a
## lungo. Alla fine (told) dice quante volte si è saliti, e l'ultima riga è "SELLA  niente di troppo: 0 sbagliati", o
## "[NO] SELLA" coi casi peggiori.

## Quanti secondi di gioco può durare una cosa prima di essere sbagliata: il cambio (monta, smonta, tuffo) e i pezzi a terra.
const SETTLE: float = 1.0
const PIECES: float = 3.0

var _main: Node
var _tamer: Tamer
var _squad: Squad
var _ride: ZonesRide
var _place: ZonesBard

# Da quanto dura ogni cosa sbagliata, quante volte è successa, e il caso peggiore.
var _since: Dictionary[String, float] = {}
var _wrong: Dictionary[String, int] = {}
# Quali cose si sono guardate in questo fotogramma: le altre ricominciano da zero.
var _asked: Dictionary[String, bool] = {}
var _worst: Dictionary[String, String] = {}
var _longest: Dictionary[String, float] = {}
var _seen: int = 0
var _seconds: float = 0.0
var _mounted_for: float = 0.0
var _filled_for: float = 0.0
var _climbs: Dictionary[String, int] = {}
var _charges: int = 0
var _knocked: int = 0
# Un mostro sta provando la mossa da imparare: il gioco è fermo e domatore e compagni sono spostati apposta.
var _trying: bool = false
var _dealing: bool = false
var _was: int = -1
# Le ultime cose successe alla sella: quando qualcosa resta sbagliato si scrive come ci si è arrivati.
var _story: PackedStringArray = PackedStringArray()


func setup(main: Node) -> void:
	_main = main
	# Dopo tutti i sistemi della partita.
	process_priority = 200
	_tamer = main.get_node(^"Tamer")
	_squad = main.get_node(^"Squad")
	_ride = main.get_node(^"ZonesRide")
	_place = main.get_node(^"ZonesBard")
	_ride.charged.connect(func(_way: Vector2) -> void: _charges += 1)
	_ride.climb_changed.connect(func(monster: int, seconds: float) -> void: _note("sale %d in %.1f" % [monster, seconds]))
	_ride.mounted_changed.connect(func(monster: int) -> void: _note("cavalca %d" % monster))
	_ride.charged.connect(func(_way: Vector2) -> void: _note("carica"))
	_place.steed_changed.connect(func(here: bool) -> void: _note("bestia %s" % here))
	_squad.steed_entered.connect(func(monster: int, blocked: bool) -> void: _note("dentro %d %s" % [monster, blocked]))
	(main.get_node(^"CardScene") as CardScene).trial_changed.connect(_on_trial_changed)
	# Anche la scena del patto e quella di un premio: la squadra è via apposta, e la bestia si muove a gioco fermo.
	(main.get_node(^"CardScene") as CardScene).pact_filmed_changed.connect(_on_pact_filmed)
	(main.get_node(^"CardScene") as CardScene).prize_filmed_changed.connect(_on_prize_filmed)
	_place.alighted.connect(func() -> void: _note("a terra"))
	for signaler: Node in [main.get_node(^"ZonesEntrance"), main.get_node(^"EvolutionScene")]:
		signaler.connect(&"staged_changed", func(active: bool) -> void: _note("scena %s" % active))
	(main.get_node(^"ReserveSystem" if main.has_node(^"ReserveSystem") else ^"Reserve") as ReserveSystem).field_changed.connect(func(field: PackedInt32Array, _reserve: PackedInt32Array) -> void: _note("campo %s" % field))
	(main.get_node(^"MonsterHealth") as MonsterHealth).monster_knocked_out.connect(func(monster: int) -> void: _knocked += 1 if monster == _was else 0)


func _process(delta: float) -> void:
	_asked.clear()
	_watch(delta)
	for what: String in _since.keys():
		if not _asked.has(what):
			_since.erase(what)


func _watch(delta: float) -> void:
	if _squad.monsters.is_empty() or _place.bard() == null:
		return
	var mounted: int = _ride.mounted()
	if mounted != _was and mounted >= 0:
		var element: String = _squad.monsters[mounted].primary_type.display_name
		_climbs[element] = _climbs.get(element, 0) + 1
	_was = mounted
	var step: float = delta * _place._sim_speed
	var bard: BardModel = _place.bard()
	if _place._staged:
		_look("durante una scena resta qualcosa in giro", _place.piles_in(BardPieces.State.IDLE) < 3 or _place.sparks().alive() > 0, delta, 0.1)
		return
	if step <= 0.0 or _trying or _dealing:
		# A gioco fermo i conti aspettano.
		for what: String in _since:
			_asked[what] = true
		return
	_seen += 1
	_seconds += step
	var hidden: Array[int] = _hidden()
	if mounted < 0 and _ride._wanted >= 0:
		pass  # sta salendo: l'armatura lo raccoglie, e aspetta finché lui non ha deciso su chi
	elif mounted < 0:
		_look("a piedi, ma la bestia c'è", bard.visible, step)
		_look("a piedi, ma sta seduto", _tamer._model.is_seated(), step)
		_look("a piedi, ma è per aria", _tamer._model.position.length() > 0.01 or _tamer.seat_height() != 0.0, step)
		_look("a piedi, senza lanterna", not _place.lantern().is_lit(), step, SETTLE * 2.0)
		_look("a piedi, e un mostro non si vede", not hidden.is_empty(), step)
	else:
		_mounted_for += step
		_filled_for += step if _squad._in_steed == mounted else 0.0
		_look("in sella, ma la bestia non c'è", not bard.visible or not _place.is_here(), step)
		_look("in sella, ma non sta seduto", not _tamer._model.is_seated() and not _place._aside, step)
		_look("in sella, con la lanterna in mano", _place.lantern().visible, step)
		_look("in sella, e non si vede un mostro che non è quello", hidden.any(func(i: int) -> bool: return i != mounted), step)
		_look("lo spirito c'è ma il mostro anche, o nessuno dei due", (_squad._in_steed == mounted) != (hidden.has(mounted)), step)
		_look("è dentro, ma la bestia è vuota", _squad._in_steed == mounted and not bard.has_spirit, step)
		_look("ha il segno di un altro", _squad._in_steed == mounted and bard.sign.element != _squad.monsters[mounted].primary_type, step)
		_look("la bestia non è dove sta lui", Vector2(bard.global_position.x - _tamer.global_position.x, bard.global_position.z - _tamer.global_position.z).length() > 0.3, step, 0.1)
	# Ogni mucchio per conto suo: chi sale e scende di continuo ne fa cadere sempre di nuovi.
	_look("dei pezzi non se ne vanno", _place._piles.any(func(pile: BardPieces) -> bool: return pile.state == BardPieces.State.FALL and pile.age() > PIECES), step, 0.1)
	_look("l'armatura resta a metà", _place.piles_in(BardPieces.State.BUILD) > 0, step, PIECES)
	_look("un tuffo non finisce", _squad._diving >= 0, step)
	_look("un balzo non finisce", not _squad._springing.is_empty(), step)
	_look("uno resta fatto di luce", not _squad._melt.is_empty() and _squad._diving < 0 and _squad._springing.is_empty(), step)


# Chi è in campo, in piedi e non sottoterra (nemmeno con la talpa: Tana comune), eppure non si vede.
func _hidden() -> Array[int]:
	var out: Array[int] = []
	for i: int in _squad.monsters.size():
		if not _squad._inborn._mates.values().has(i) and not _squad._views[i].visible and not _squad._is_out(i) and not _squad._is_down(i) and _squad._underground[i] == 0 and _squad._arriving[i] == 0 and i != _squad._actor:
			out.append(i)
	return out


func _on_prize_filmed(active: bool) -> void:
	if active != _dealing:
		_note("premio %s" % active)
	_dealing = active


func _on_pact_filmed(active: bool) -> void:
	if active != _dealing:
		_note("patto %s" % active)
	_dealing = active


# Finita la prova si torna a guardare: quello che resta fuori posto conta come sempre.
func _on_trial_changed(active: bool, _lasting: float, _pace: float) -> void:
	if active != _trying:
		_note("prova %s" % active)
	_trying = active


func _note(what: String) -> void:
	_story.append("%.2f %s" % [_seconds, what])
	if _story.size() > 14:
		_story.remove_at(0)


func _look(what: String, is_wrong: bool, step: float, most: float = SETTLE) -> void:
	_asked[what] = true
	if not is_wrong:
		_since.erase(what)
		return
	var before: float = _since.get(what, 0.0)
	_since[what] = before + step
	if before <= most and _since[what] > most:
		_wrong[what] = _wrong.get(what, 0) + 1
		print("SELLA  a %.2f: %s <- %s" % [_seconds, what, " | ".join(_story)])
	if _since[what] > most and _since[what] > _longest.get(what, 0.0):
		_longest[what] = _since[what]
		_worst[what] = "%.1f s, cavalca %d, dentro %d, si tuffa %d, nascosti %s, per primo %d, mucchi fermi %d" % [
			_since[what], _ride.mounted(), _squad._in_steed, _squad._diving, _hidden(), _squad._actor, _place.piles_in(BardPieces.State.IDLE)]


## Quello che ha visto, una riga per cosa.
func told() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	out.append("SELLA  salito %d volte %s, in sella %.0f s su %.0f, col mostro dentro %.0f; cariche d'ingresso %d, portatori a terra %d" % [
		_climbs.values().reduce(func(sum: int, one: int) -> int: return sum + one, 0), _climbs, _mounted_for, _seconds, _filled_for, _charges, _knocked])
	var wrong: int = 0
	for what: String in _wrong:
		wrong += _wrong[what]
		out.append("[NO] SELLA  %s: %d volte, la peggiore %s" % [what, _wrong[what], _worst[what]])
	out.append("SELLA  niente di troppo: 0 sbagliati (%d fotogrammi guardati)" % _seen if wrong == 0 else "[NO] SELLA  %d sbagliati su %d fotogrammi" % [wrong, _seen])
	return out
