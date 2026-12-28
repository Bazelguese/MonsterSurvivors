class_name AimGhostTest
extends InterlocksTest
## L'anteprima della mira disegna le mosse come si vedono in partita (AimGhost, un AttackEffects
## con ghost acceso). Per ogni mossa: si mira nel Focus vero e si segna cosa disegna il fantasma,
## poi la si lancia davvero su dei nemici e si segna cosa disegna la partita; devono combaciare.
## Il fantasma nel gioco è spento (show_ghost di AimPreview): qui lo si accende apposta.
## Scena: scenes/tests/test_aim_ghost.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --shots=<cartella> fotografa mira e lancio vero (serve uno schermo, anche finto)
##   --only=<gruppi> solo spento, aree, catene, forme o cursore
## Va lanciata con --fixed-fps 60.

const GHOST_GROUPS: PackedStringArray = ["spento", "aree", "catene", "forme", "cursore"]
const GHOST_EXPECTED: int = 20
const CALTROPS: String = "metal/caltrops"
const BRAMBLES: String = "nature/bramble_patch"
const FORKED: String = "lightning/forked_lightning"
## Le aree che restano senza un disegno proprio: tutte passano dallo stesso ramo.
const AREAS: PackedStringArray = [BRAMBLES, CALTROPS, "fire/wildfire", "fire/lava_flow", "air/headwind"]
const CHAINS: PackedStringArray = [FORKED, "corruption/contagion"]
## Quello che parte da solo su chi è colpito o cade, non dalla mossa.
const NOT_THE_MOVE: PackedStringArray = ["hit", "dust", "thud", "poof"]

var _ghost: AttackEffects
var _real: AttackEffects
## Un disegno chiesto: [foglio, punto, misura, verso].
var _ghost_drawn: Array = []
var _real_drawn: Array = []
## Quello che il fantasma mostrava nel momento guardato.
var _shown: Array = []


func _run() -> void:
	OS.add_logger(_errors)
	_squad = _game.get_node("Squad")
	_horde = _game.get_node("Horde")
	_combat = _game.get_node("CombatSystem")
	_tamer = _game.get_node("Tamer")
	_health = _game.get_node("MonsterHealth")
	_aim = _game.get_node("AimPreview")
	_wheel = _game.get_node("TechniqueWheel")
	_time = _game.get_node("TimeSystem")
	_ghost = _game.get_node("AimGhost")
	_real = _game.get_node("AttackEffects")
	_ghost.volume_requested.connect(_note.bind(_ghost_drawn))
	_real.volume_requested.connect(_note.bind(_real_drawn))
	# A ogni spostamento del cursore il fantasma ricomincia: conta solo l'ultimo disegno.
	_ghost.volumes_cleared.connect(_ghost_drawn.clear)
	_squad.technique_launched.connect(func(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void: _launched.append([slot, technique, origin, a, b]))
	await _frames(5)
	for code: Key in START_KEYS:
		await _key(code)
	await _frames(10)
	_game.get_node("RunSystem").process_mode = Node.PROCESS_MODE_DISABLED
	for name: String in ["MonsterLevels", "MovesSystem", "ProgressionSystem"]:
		_horde.enemies_defeated_by.disconnect(_game.get_node(name).on_enemies_defeated_by)
	_horde.enemies_defeated.disconnect(_game.get_node("ProgressionSystem").on_enemies_defeated)
	_health.set_process(false)
	for name: String in AREAS + CHAINS:
		if not _squad._has_move(FERRET, _file(name)):
			_squad._add_technique(FERRET, _file(name))
	_squad.techniques_changed.emit(_squad._techniques, _squad._technique_owners(), _squad._technique_owner)
	await _clear()
	for group: String in GHOST_GROUPS:
		if _only.is_empty() or _only.split(",").has(group):
			print("— %s" % group)
			await call("_test_%s" % group)
	OS.remove_logger(_errors)
	_check(_errors.count == 0, "nessun errore di script", _errors.told())
	if _only.is_empty() and _checks != GHOST_EXPECTED:
		_failed += 1
		print("[NO] controlli fatti: %d, attesi: %d" % [_checks, GHOST_EXPECTED])
	print("Anteprima della mira: %s (%d controlli, %d sbagliati)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


# --- Attrezzi ---

func _note(volume: VfxVolume, at: Vector2, size: float, _color: Color, _seconds: float, _follow: bool, _delay: float, direction: Vector2, _across: float, into: Array) -> void:
	var sheet: String = volume.resource_path.get_file().get_basename().trim_suffix("3d")
	if not NOT_THE_MOVE.has(sheet):
		into.append([sheet, at, size, direction])


# I fogli usati, ognuno una volta, in ordine.
func _sheets(drawn: Array) -> Array:
	var names: Dictionary = {}
	for item: Array in drawn:
		names[item[0]] = true
	var out: Array = names.keys()
	out.sort()
	return out


# Gli stessi disegni negli stessi punti (contati da dove si mirava) e della stessa misura?
func _same_spots(one: Array, from_one: Vector2, two: Array, from_two: Vector2) -> bool:
	var left: Array = two.duplicate()
	for item: Array in one:
		var twin: int = left.find_custom(func(other: Array) -> bool:
			return other[0] == item[0] and absf(other[2] - item[2]) < 0.05 and ((other[1] as Vector2) - from_two).distance_to((item[1] as Vector2) - from_one) < 0.05)
		if twin == -1:
			return false
		left.remove_at(twin)
	return left.is_empty()


# Un gruppetto di nemici attorno a chi lancia e dove si mira.
func _crowd() -> void:
	var center: Vector2 = _at(FERRET)
	for k: int in 7:
		_place(center + Vector2(2.2 + 1.5 * (k % 4), -1.6 + 1.3 * (k % 3)))


# Mira la mossa verso destra nel Focus e segna in _shown cosa disegna il fantasma.
# Risponde il punto da cui contare (dove si mira).
func _preview(name: String, wait: int = 30) -> Vector2:
	await _open_focus()
	await _aim_at(FERRET, name, _at(FERRET) + Vector2(4.0, 0.0))
	await _frames(30)  # la telecamera si ferma
	if _aim.show_ghost:
		# Da capo, così la foto e il conto cadono sempre nello stesso momento.
		_ghost.on_aim_technique_changed(null, Vector2.ZERO, Vector2.ZERO)
		_ghost.on_aim_technique_changed(_aim.drawn_move(_slot(FERRET, name)), _aim._aim_a, _aim._aim_b)
	await _frames(wait)
	_shown = _ghost_drawn.duplicate()
	var from: Vector2 = _ghost._ghost_a  # nello stesso istante: il mostro respira e si sposta
	await _photo("mira_%s%s" % [name.get_file(), "" if _aim.show_ghost else "_spento"])
	await _press(&"focus_cancel")
	await _frames(5)
	_time._set_focus_active(false)
	await _frames(60)
	return from


# Lancia davvero la mossa verso destra e segna in _real_drawn cosa disegna la partita.
func _play_it(name: String) -> Vector2:
	var move: TechniqueData = _live(FERRET, name)
	var from: Vector2 = _at(FERRET)
	var far: Vector2 = from + Vector2(minf(4.0, move.attack_range) if move.shape == TechniqueData.Shape.CIRCLE else move.attack_range, 0.0)
	var a: Vector2 = far if move.shape == TechniqueData.Shape.CIRCLE else from
	_real_drawn.clear()
	await _launch(FERRET, name, a, from if move.shape == TechniqueData.Shape.NO_AIM else far)
	await _frames(12)
	await _photo("lancio_%s" % name.get_file())
	await _frames(80)
	return _launched[0][3] if not _launched.is_empty() else a


# Anche i disegni della mossa di prima: nelle foto confonderebbero.
func _clear() -> void:
	await super._clear()
	(_game.get_node("VolumeEffects") as VolumeEffects).clear()
	_real.clear()


# --- I controlli ---

# Nel gioco di oggi il fantasma non si vede (deciso da Davide il 2026-12-19: solo il cerchio).
func _test_spento() -> void:
	_crowd()
	_check(not _aim.show_ghost, "nel gioco l'anteprima col disegno è spenta")
	await _preview(CALTROPS)
	_check(_shown.is_empty() and _ghost.active_count() == 0, "e mirando Caltrops il fantasma non disegna niente", _shown)
	await _clear()


func _test_aree() -> void:
	_aim.show_ghost = true
	for name: String in AREAS:
		_crowd()
		var aimed: Vector2 = await _preview(name)
		var ghost: Array = _shown
		var landed: Vector2 = await _play_it(name)
		var called: String = _live(FERRET, name).display_name
		print("  %s: mira %s, partita %s" % [called, _sheets(ghost), _sheets(_real_drawn)])
		_check(not ghost.is_empty() and _sheets(ghost) == _sheets(_real_drawn), "%s: in anteprima gli stessi disegni della partita" % called, [_sheets(ghost), _sheets(_real_drawn)])
		if name == BRAMBLES or name == CALTROPS:
			_check(_same_spots(ghost, aimed, _real_drawn, landed), "%s: negli stessi punti e della stessa misura" % called, [aimed, ghost, landed, _real_drawn])
			_check(ghost.any(func(item: Array) -> bool: return (item[0] as String).begins_with("spike")), "%s: si vedono gli spuntoni" % called, _sheets(ghost))
		await _clear()
	_aim.show_ghost = false


func _test_catene() -> void:
	_aim.show_ghost = true
	for name: String in CHAINS:
		_crowd()
		var from: Vector2 = await _preview(name, 8)  # un lampo dura un attimo
		var ghost: Array = _shown
		await _play_it(name)
		var move: TechniqueData = _live(FERRET, name)
		print("  %s: mira %s, partita %s" % [move.display_name, _sheets(ghost), _sheets(_real_drawn)])
		_check(not ghost.is_empty() and _sheets(ghost) == _sheets(_real_drawn), "%s: in anteprima il lampo della partita" % move.display_name, [_sheets(ghost), _sheets(_real_drawn)])
		_check(_is_chain(ghost, from, move, 1), "%s: parte dal mostro e poi salta, mai oltre la portata" % move.display_name, ghost)
		await _clear()
	_aim.show_ghost = false


# Le Forme che cambiano dove resta l'area o quanti salti fa la catena.
func _test_forme() -> void:
	var at: Vector2 = _at(FERRET)
	# Bramble Patch ad anello: i rovi stanno sull'anello, non in mezzo.
	var ring: TechniqueData = _file(BRAMBLES).duplicate() as TechniqueData
	ring.ring_hole = 0.5
	var drawn: Array = _ghost_of(ring, at, at)
	var spots: Array = CombatSystem.ground_spots(ring, TechniqueData.Shape.CIRCLE, at, at, ring.radius)
	_check(drawn.size() >= spots.size() and drawn.all(func(item: Array) -> bool:
		return (item[0] as String).begins_with("spike") and (item[1] as Vector2).distance_to(at) > ring.radius * ring.ring_hole * 0.9), "Bramble Patch ad anello: vuoto in mezzo anche in anteprima", drawn)
	# Caltrops in linea: gli spuntoni dal mostro al punto mirato.
	var strip: TechniqueData = _file(CALTROPS).duplicate() as TechniqueData
	strip.shape = TechniqueData.Shape.LINE
	strip.width = strip.radius * 0.8
	var end: Vector2 = at + Vector2(strip.attack_range, 0.0)
	drawn = _ghost_of(strip, at, end).filter(func(item: Array) -> bool: return (item[0] as String).begins_with("spike"))
	var along: Array = drawn.map(func(item: Array) -> float: return (item[1] as Vector2).x - at.x)
	_check(drawn.size() >= 4 and along.min() < 1.0 and along.max() > strip.attack_range - 1.0, "Caltrops in linea: spuntoni lungo tutta la linea", along)
	# La catena che si divide: due strade dal primo colpito.
	var split: TechniqueData = _file(FORKED).duplicate() as TechniqueData
	split.chain_split = true
	drawn = _ghost_of(split, at, at)
	_check(_is_chain(drawn, at, split, 2), "la catena divisa: due strade", drawn)
	_ghost.on_aim_technique_changed(null, Vector2.ZERO, Vector2.ZERO)


# Muovendo il cursore l'animazione va avanti nel posto nuovo, non ricomincia ogni volta (coi colpi
# legati la mira manda ogni volta una copia della mossa).
func _test_cursore() -> void:
	_aim.show_ghost = true
	_crowd()
	await _open_focus()
	await _aim_at(FERRET, CALTROPS, _at(FERRET) + Vector2(4.0, 0.0))
	await _frames(30)
	_ghost.on_aim_technique_changed(null, Vector2.ZERO, Vector2.ZERO)
	_ghost.on_aim_technique_changed(_aim.drawn_move(_slot(FERRET, CALTROPS)), _aim._aim_a, _aim._aim_b)
	var ages: Array = []
	for n: int in 5:
		await _point_at(_at(FERRET) + Vector2(4.0, 0.3 * n))
		await _frames(6)
		ages.append(snappedf(_ghost._ghost_age, 0.01))
	await _photo("cursore")
	var goes_on: bool = true
	for n: int in range(1, ages.size()):
		goes_on = goes_on and ages[n] > ages[n - 1]
	_check(goes_on and ages[-1] > 0.4, "col cursore che si muove l'animazione non ricomincia", ages)
	await _press(&"focus_cancel")
	_time._set_focus_active(false)
	await _frames(60)
	_aim.show_ghost = false
	await _clear()


# Quello che il fantasma disegna per una mossa, chiesta direttamente a lui.
func _ghost_of(move: TechniqueData, a: Vector2, b: Vector2) -> Array:
	_ghost.on_aim_technique_changed(null, Vector2.ZERO, Vector2.ZERO)
	_ghost.on_aim_technique_changed(move, a, b)
	return _ghost_drawn.duplicate()


# Lampi in fila: il primo parte dal mostro, gli altri da dove ne finisce uno di prima, tanti
# quanti i salti per ogni strada, e nessuno più lungo di quanto può saltare.
func _is_chain(drawn: Array, from: Vector2, move: TechniqueData, roads: int) -> bool:
	if drawn.size() != 1 + move.chain_jumps * roads or (drawn[0][1] as Vector2).distance_to(from) > 0.1:
		return false
	var ends: Array[Vector2] = [from]
	for item: Array in drawn:
		var start: Vector2 = item[1]
		if item[2] < 0.5 or item[2] > move.chain_range + 0.01 or not ends.any(func(end: Vector2) -> bool: return end.distance_to(start) < 0.1):
			return false
		ends.append(start + (item[3] as Vector2) * item[2])
	return true
