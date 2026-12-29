class_name EliteWatch
extends Node
## Il sorvegliante degli élite con le ossa nelle partite automatiche (passo EL3): ogni volta che l'orda racconta come
## stanno, guarda che ognuno si veda una volta sola e dove dice lei. Guarda e basta. Alla fine told() dà la riga
## "ÉLITE", che deve finire con "0 sbagliati"; scrive anche quanti insieme al massimo e quanto costano i loro corpi.

## Oltre tante unità dal posto che dice l'orda è fuori posto.
const PLACE_ROOM: float = 0.06

var _horde: Horde
var _bones: EliteBones
var _returns: EliteReturn

var _seen: Dictionary[int, bool] = {}
var _with_bones: Dictionary[int, bool] = {}
var _lines: Dictionary[String, bool] = {}
var _most: int = 0
var _wrong: int = 0
var _worst: PackedStringArray = PackedStringArray()
var _cost: float = 0.0
var _bodies: int = 0


func setup(main: Node) -> void:
	_horde = main.get_node(^"Horde")
	_bones = main.get_node(^"EliteBones")
	_returns = main.get_node(^"EliteReturn")
	# Prima dei corpi e dopo di loro: in mezzo c'è quanto costano.
	var began: Array[int] = [0]
	var mine: Array = _horde.get_signal_connection_list(&"elite_poses_told")
	for link: Dictionary in mine:
		_horde.disconnect(&"elite_poses_told", link["callable"])
	_horde.elite_poses_told.connect(func(_poses: Dictionary[int, ElitePose], _seconds: float) -> void: began[0] = Time.get_ticks_usec())
	for link: Dictionary in mine:
		_horde.connect(&"elite_poses_told", link["callable"])
	_horde.elite_poses_told.connect(func(poses: Dictionary[int, ElitePose], _seconds: float) -> void:
		_cost += Time.get_ticks_usec() - began[0]
		_bodies += poses.size()
		_look(poses))


func _look(poses: Dictionary[int, ElitePose]) -> void:
	var many: int = 0
	for i: int in _horde._count:
		var id: int = _horde._elite_id[i]
		if id < 0:
			continue
		many += 1
		_seen[id] = true
		var figure: EliteBody = _bones.body_of(id)
		var shown: bool = figure != null and figure.body != null and figure.visible
		var whole: bool = _horde._buffer[i * Horde.STRIDE] != 0.0 and _horde._buffer[i * Horde.STRIDE + 13] >= 0.0
		var small: ReturnFigure = _returns.figure_of(id)
		var times: int = int(shown) + int(whole) + int(small != null and small.step_now() != ReturnFigure.Step.HOLD)
		if times != 1:
			_note("%s si vede %d volte (corpo %s, disegno %s, piccolo %s, ritorno %d)" % [_horde.enemy_types[_horde._type[i]].display_name, times, shown, whole, small != null, _horde._return[i]])
		if shown:
			_with_bones[id] = true
			_lines[_horde.enemy_types[_horde._type[i]].monster.name_at(2)] = true
			if poses.has(id) and not poses[id].defeated:
				var off: float = figure.global_position.distance_to(poses[id].place)
				# Sui pendii la quota la dà il terreno: conta solo di quanto è fuori in piano.
				off = Vector2(figure.global_position.x - poses[id].place.x, figure.global_position.z - poses[id].place.z).length() if off > PLACE_ROOM else 0.0
				if off > PLACE_ROOM:
					_note("%s fuori posto di %.2f" % [_horde.enemy_types[_horde._type[i]].display_name, off])
	_most = maxi(_most, many)


func _note(what: String) -> void:
	_wrong += 1
	if _worst.size() < 6:
		_worst.append(what)


func told() -> String:
	var line: String = "ÉLITE  %d passati, %d con le ossa (%d linee), al massimo %d insieme, %.3f ms a corpo: %d sbagliati" % [_seen.size(), _with_bones.size(), _lines.size(), _most, _cost / 1000.0 / maxi(_bodies, 1), _wrong]
	return line if _wrong == 0 else "[NO] %s\n[NO]   %s" % [line, "\n[NO]   ".join(_worst)]
