extends Node
## Il sorvegliante della partita automatica nel canyon (passo K3a, compito 8): a ogni
## fotogramma guarda che nessuno stia dove non può stare. Domatore, mostri in campo (anche a
## terra; non quelli in volo), creature evocate, trappole, esche, oggetti e fiori, e dal
## passo K4a nemici ed élite, ognuno secondo il suo genere (non chi è per aria; di un élite
## battuto si guarda il corpo steso, che il domatore deve poter raggiungere).
## Guarda e basta: non tocca la partita. Alla chiusura scrive, per ogni genere, quante volte
## ha guardato, quante volte era sbagliato e il caso peggiore. Zero volte guardato = non si
## è visto niente, quindi non dice niente.
## Scrive anche i salti dei mostri e quanto il domatore resta fermo coi tasti premuti.

const KINDS: PackedStringArray = ["domatore", "mostri", "mostri a terra", "creature evocate", "trappole", "esche", "oggetti", "fiori", "nemici", "élite"]
## Sotto questo passo (unità al fotogramma) il domatore che spinge è fermo.
const STILL: float = 0.001
## Da quanti secondi fermo coi tasti premuti si scrive.
const STUCK_SECONDS: float = 1.0

@onready var _tamer: Tamer = $"../Main/Tamer"
@onready var _squad: Squad = $"../Main/Squad"
@onready var _combat: CombatSystem = $"../Main/CombatSystem"
@onready var _horde: Horde = $"../Main/Horde"
@onready var _summons: SummonSystem = $"../Main/Summons"
@onready var _pickups: Pickups = $"../Main/Pickups"
@onready var _time: TimeSystem = $"../Main/TimeSystem"
@onready var _shape: MapShape = _squad.map_shape

var _seen := PackedInt32Array()
var _wrong := PackedInt32Array()
var _deepest := PackedFloat32Array()
var _worst := PackedStringArray()
var _frames: int = 0
var _seconds: float = 0.0  # di gioco che scorre
var _flying: int = 0
var _enemies_flying: int = 0
var _held_off: int = 0  # volte in cui il posto voluto da un mostro non era libero
var _leaping := PackedByteArray()
var _leaps: int = 0
var _last: Vector2
var _stuck: float = 0.0
var _stuck_total: float = 0.0
var _stuck_longest: float = 0.0
var _stuck_at: Vector2


func _ready() -> void:
	# Dopo tutti i sistemi della partita.
	process_priority = 200
	_seen.resize(KINDS.size())
	_wrong.resize(KINDS.size())
	_deepest.resize(KINDS.size())
	_worst.resize(KINDS.size())
	_last = _flat(_tamer.global_position)


func _process(delta: float) -> void:
	_frames += 1
	var tamer: Vector2 = _flat(_tamer.global_position)
	_look(0, tamer, false, "")
	_leaping.resize(_squad.monsters.size())
	# Finché si sceglie la squadra i mostri non ci sono ancora.
	for i: int in mini(_squad.monsters.size(), _squad._obstacle_leap.size()):
		if _squad._is_out(i):
			continue
		var leaping: int = _squad._obstacle_leap[i]
		_leaps += int(leaping == 1 and _leaping[i] == 0)
		_leaping[i] = leaping
		if leaping == 1 or _squad._is_carried(i):
			_flying += 1
			continue
		var down: bool = _squad._is_down(i)
		# A terra deve poterlo raggiungere il domatore: vale la regola di chi cammina.
		var floats: bool = _squad._floats(i) and not down
		_held_off += int(not down and not _shape.is_free(tamer + _squad._offsets[i], floats))
		_look(2 if down else 1, _squad._world_positions[i], floats, _squad.monsters[i].display_name)
	for at: Vector2 in _summons._pos:
		_look(3, at, false, "")
	for trap: Array in _combat._traps:
		_look(4, trap[0], false, (trap[4] as TechniqueData).display_name)
	for lure: Array in _combat._lures:
		_look(5, lure[0], false, "")
	for at: Vector2 in _pickups._positions:
		_look(6, at, false, "")
	for flower: Array in _pickups._flowers:
		_look(7, flower[1], false, "")
	_look_horde()
	_look_stuck(tamer, delta)


func _look(kind: int, at: Vector2, floats: bool, who: String) -> void:
	_seen[kind] += 1
	if _shape.is_free(at, floats):
		return
	_wrong[kind] += 1
	var depth: float = at.distance_to(_shape.nearest_free(at, floats))
	if depth >= _deepest[kind]:
		_deepest[kind] = depth
		_worst[kind] = "%s %s, dentro di %.3f, al fotogramma %d" % [who, at, depth, _frames]


# I nemici, con la domanda esatta, a ogni fotogramma.
func _look_horde() -> void:
	for i: int in _horde._count:
		if _horde._is_defeated_elite(i):
			if _horde._defeat_left[i] > 0.0:
				_look(9, _horde._lying_center(i), false, "%s, battuto" % _horde.enemy_types[_horde._type[i]].display_name)
			continue
		if _horde._hp[i] <= 0.0:
			continue
		if _horde._is_airborne(i):
			_enemies_flying += 1
			continue
		_look(9 if _horde._elite_id[i] >= 0 else 8, _horde._pos[i], _horde._floats(i), _horde.enemy_types[_horde._type[i]].display_name)


# La partita automatica cammina dritta: contro un ostacolo resta a spingere.
func _look_stuck(tamer: Vector2, delta: float) -> void:
	var running: bool = _time.sim_speed > 0.0 and not _time.focus_active
	if running:
		_seconds += delta
	var pushing: bool = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down") != Vector2.ZERO
	if running and pushing and tamer.distance_to(_last) < STILL:
		_stuck += delta
		if _stuck >= STUCK_SECONDS and _stuck > _stuck_longest:
			_stuck_longest = _stuck
			_stuck_at = tamer
	elif running:
		if _stuck >= STUCK_SECONDS:
			_stuck_total += _stuck
		_stuck = 0.0
	_last = tamer


func _exit_tree() -> void:
	if _stuck >= STUCK_SECONDS:
		_stuck_total += _stuck
	print("Sorvegliante del canyon: %d fotogrammi, %.1f secondi di gioco" % [_frames, _seconds])
	for kind: int in KINDS.size():
		var mark: String = "NO" if _wrong[kind] > 0 else ("ok" if _seen[kind] > 0 else "--")
		print("[%s] %s: guardati %d, su un punto non libero %d %s" % [mark, KINDS[kind], _seen[kind], _wrong[kind], _worst[kind]])
	print("  mostri in volo %d volte; posto occupato da un ostacolo %d volte; salti oltre un ostacolo %d" % [_flying, _held_off, _leaps])
	print("  nemici per aria %d volte" % _enemies_flying)
	print("  domatore fermo contro un ostacolo coi tasti premuti: %.1f secondi in tutto, il più lungo %.1f in %s" % [_stuck_total, _stuck_longest, _stuck_at])
	# L'ultima riga dice tutto: se comincia con [NO] qualcuno stava dove non può.
	print("Nessuno dentro: 0 sbagliati" if _total() == 0 else "[NO] QUALCUNO DENTRO: %d sbagliati" % _total())


func _total() -> int:
	var total: int = 0
	for count: int in _wrong:
		total += count
	return total


func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)
