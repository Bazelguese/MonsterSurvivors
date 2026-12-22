extends Squad
## PROVA DA BUTTARE: la squadra di sempre, che al lancio dalla raffica chiede a
## LinkRules quanto è grande la mossa e quanto dura la sua ricarica.

const Rules := preload("res://scripts/linked_spike/link_rules.gd")
const LinkedHorde := preload("res://scripts/linked_spike/linked_horde.gd")

var links: Rules
var linked_horde: LinkedHorde


func _launch(slot: int, a: Vector2, b: Vector2) -> void:
	if links == null or not links.enabled:
		super(slot, a, b)
		return
	var moves: Array[TechniqueData] = []
	var owners: PackedInt32Array = PackedInt32Array()
	for queued: int in _burst_slots:
		moves.append(_techniques[queued])
		owners.append(_technique_owner[queued])
	var place: int = _burst_slots.find(slot)
	var move: TechniqueData = _techniques[slot]
	var scale: float = links.begin_shot(moves, owners, place, linked_horde.linked_count())
	if scale != 1.0:
		b = a + (b - a) * enlarge(move, scale)
	if links.gem_of(move) == Rules.Gem.RELAY:
		move.damage *= links.config.relay_damage
	super(slot, a, b)
	# Rimette i numeri di sempre (li ricalcola dalla base).
	_refresh_technique(slot)
	links.end_shot(place, moves.size(), move)


## Allarga la mossa in campo; risponde di quanto si allunga (linee e coni).
static func enlarge(move: TechniqueData, scale: float) -> float:
	var longer: float = 1.0 + (scale - 1.0) * 0.5
	move.radius *= scale
	move.width *= scale
	move.hit_radius *= scale
	move.burst_radius *= scale
	if move.shape == TechniqueData.Shape.CONE:
		move.angle_degrees = minf(move.angle_degrees * scale, 360.0)
	if move.shape == TechniqueData.Shape.LINE or move.shape == TechniqueData.Shape.CONE:
		move.attack_range *= longer
		return longer
	return 1.0


func _start_cooldown(slot: int, scale: float = 1.0) -> void:
	super(slot, scale * (links.cooldown_scale() if links != null and links.enabled else 1.0))
