class_name LinkTally
extends RefCounted
## Il conto dei colpi legati in una partita, che la partita automatica scrive
## nel registro (scripts/ui/autoplay_test.gd). Ascolta i segnali e basta.

## Lunghezza della raffica (quante mosse) -> quante raffiche così.
var bursts: Dictionary[int, int] = {}
## Quanti nemici ha preso ogni mossa corsa lungo i fili.
var reached: PackedInt32Array = PackedInt32Array()
## Quante volte un attacco base è corso lungo i fili (dopo una Chiusura).
var base_runs: int = 0
var most_linked: int = 0
var broken: int = 0
## Quante volte ogni carattere è valso nel suo posto.
var characters: Dictionary[String, int] = {}
var gems: PackedStringArray = PackedStringArray()
## Il Focus entrato davvero nella barra: cadute lungo i fili e Raccolto.
var fall_focus: float = 0.0
var harvest_focus: float = 0.0

var _names: Dictionary[MoveCharacterData.Id, String] = {}
# Le mosse in volo che possono ancora correre lungo i fili.
var _flying: Array[LinkShot] = []
var _in_burst: int = 0
# Il Focus nella barra prima e dopo l'ultimo cambiamento.
var _focus_was: float = 0.0
var _focus: float = 0.0


func _init(squad: Squad, horde: HordeLinks, time: TimeSystem, progression: ProgressionSystem) -> void:
	if squad.links_config != null:
		for character: MoveCharacterData in squad.links_config.characters:
			_names[character.id] = character.display_name
	_focus = time.focus
	time.focus_amount_changed.connect(_on_focus_amount_changed)
	time.focus_changed.connect(_on_focus_changed)
	squad.link_shot_started.connect(_on_link_shot_started)
	horde.links_changed.connect(_on_links_changed)
	horde.links_hit.connect(_on_links_hit)
	horde.links_broken.connect(_on_links_broken)
	# Il Tempo li ascolta da prima: qui il Focus è già nella barra.
	horde.linked_knocked_down.connect(_on_linked_knocked_down)
	horde.link_focus_requested.connect(_on_link_focus_requested)
	progression.card_applied.connect(_on_card_applied)


## Le righe del resoconto.
func report() -> PackedStringArray:
	_close_burst()
	var lengths: PackedStringArray = PackedStringArray()
	var total: int = 0
	var sizes: Array = bursts.keys()
	sizes.sort()
	for size: int in sizes:
		total += bursts[size]
		lengths.append("%d da %d" % [bursts[size], size])
	var sum: int = 0
	var most: int = 0
	for count: int in reached:
		sum += count
		most = maxi(most, count)
	var active: PackedStringArray = PackedStringArray()
	for name: String in characters:
		active.append("%s %d" % [name, characters[name]])
	return PackedStringArray([
		"COLPI LEGATI: %d raffiche (%s); corsi lungo i fili %d colpi, %.1f nemici in media, %d al massimo; attacchi base lungo i fili %d; legati insieme al massimo %d; catene spezzate %d" % [
			total, ", ".join(lengths) if not lengths.is_empty() else "nessuna", reached.size(), float(sum) / maxi(reached.size(), 1), most, base_runs, most_linked, broken],
		"caratteri che sono valsi: %s" % (", ".join(active) if not active.is_empty() else "nessuno"),
		"gemme prese: %s" % ("; ".join(gems) if not gems.is_empty() else "nessuna"),
		"Focus tornato: %.0f dalle cadute lungo i fili, %.0f da Raccolto" % [fall_focus, harvest_focus],
	])


func _on_link_shot_started(shot: LinkShot) -> void:
	_flying = _flying.filter(func(before: LinkShot) -> bool: return not before.closed)
	_flying.append(shot)
	for id: MoveCharacterData.Id in shot.active:
		var name: String = _names.get(id, "?")
		characters[name] = characters.get(name, 0) + 1
	_in_burst += 1
	if shot.last:
		_close_burst()


# Una raffica può finire senza la sua ultima mossa (un mostro a terra): allora si
# chiude quando si riapre il Focus.
func _close_burst() -> void:
	if _in_burst > 0:
		bursts[_in_burst] = bursts.get(_in_burst, 0) + 1
	_in_burst = 0


func _on_focus_changed(active: bool) -> void:
	if active:
		_close_burst()


func _on_links_changed(count: int) -> void:
	most_linked = maxi(most_linked, count)


func _on_links_hit(count: int, _point: Vector2) -> void:
	for shot: LinkShot in _flying:
		if shot.ran:
			_flying.erase(shot)
			reached.append(count)
			return
	base_runs += 1


func _on_links_broken() -> void:
	broken += 1


func _on_focus_amount_changed(amount: float, _maximum: float) -> void:
	_focus_was = _focus
	_focus = amount


func _on_linked_knocked_down(_count: int) -> void:
	fall_focus += _focus - _focus_was
	_focus_was = _focus


func _on_link_focus_requested(_amount: float) -> void:
	harvest_focus += _focus - _focus_was
	_focus_was = _focus


func _on_card_applied(card: CardData) -> void:
	if card.kind == CardData.Kind.GEM:
		gems.append("%s (%s)" % [card.display_name, card.monster_name])
