class_name FoeHeadline
extends Node
## Manda al centro dello schermo l'élite (o il guardiano) più vicino al domatore: nome e vita.
## Solo segnali.

signal message_told(zone: HudMessage.Zone, source: StringName, message: HudMessage)

const SOURCE: StringName = &"foe"
const UNKNOWN: String = "???"

var _kinds: Dictionary[int, EnemyData] = {}
var _tamer: Vector2 = Vector2.ZERO
var _told: bool = false
var _veiled: Array[MonsterData] = []


## Dall'orda.
func on_elite_spawned(id: int, kind: EnemyData, _position: Vector2) -> void:
	_kinds[id] = kind


## Da ZonesFirst (solo partendo da soli): di queste linee, allo stadio 1, non si dice ancora il nome.
func on_names_veiled(monsters: Array[MonsterData]) -> void:
	_veiled = monsters


## Dal domatore.
func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


## Dall'orda, a ogni fotogramma con un élite vivo (e una volta vuoto).
func on_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, hps: PackedFloat32Array, max_hps: PackedFloat32Array,
		_staggers: PackedInt32Array, _stagger_maxes: PackedInt32Array, _downed: PackedByteArray, _heights: PackedFloat32Array, _held: PackedByteArray) -> void:
	var best: int = -1
	for k: int in ids.size():
		var far: float = _tamer.distance_to(positions[k])
		if _kinds.has(ids[k]) and far < HudPiece.CONFIG.foe_near and (best < 0 or far < _tamer.distance_to(positions[best])):
			best = k
	if best < 0:
		if _told:
			message_told.emit(HudMessage.Zone.CENTER, SOURCE, null)
		_told = false
		return
	var kind: EnemyData = _kinds[ids[best]]
	var stage: StageData = kind.stage_data()
	var called: String = stage.display_name if stage != null else kind.display_name
	if kind.stage == 1 and _veiled.has(kind.monster):
		called = UNKNOWN
	var message: HudMessage = HudMessage.say(called, "", kind.types[0].color if not kind.types.is_empty() else Color.WHITE)
	message.rank = HudMessage.Rank.FOE
	message.share = hps[best] / maxf(max_hps[best], 0.001)
	message.value = "%d%%" % clampi(ceili(message.share * 100.0), 0, 100)
	message.label = "vita"
	message_told.emit(HudMessage.Zone.CENTER, SOURCE, message)
	_told = true
