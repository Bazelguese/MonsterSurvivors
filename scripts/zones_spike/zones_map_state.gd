class_name ZonesMapState
extends RefCounted
## Quello che la mappa sa della partita: lo riempie ZonesMap dai segnali, lo leggono chi compone le
## scritte (ZonesMapFacts) e chi disegna il libro (ZonesMapBook).

var config: ZonesConfig
var elapsed: float = 0.0
var duration: float = 0.0
var tamer: Vector2 = Vector2.ZERO
## Da che parte guarda la telecamera (x, z).
var way: Vector2 = Vector2.UP

var armies: PackedInt32Array = PackedInt32Array()
var freed: PackedByteArray = PackedByteArray()
var away: PackedInt32Array = PackedInt32Array()
var prizes: PackedByteArray = PackedByteArray()
var altars: Array[ZonesAltars.Altar] = []
var free_roads: Array[Vector4] = []
var obstacles: PackedByteArray = PackedByteArray()
var grounds: Dictionary[int, ZonesGroundData] = {}

var lair_open: bool = false
var boss_life: float = 0.0
var sight: ZonesReveal.Sight = ZonesReveal.Sight.new()

var errands_done: PackedByteArray = PackedByteArray()
var errand_spots: PackedVector2Array = PackedVector2Array()
var call: int = -1
var fits: PackedByteArray = PackedByteArray()

var event: ZonesEvents.Show
## Cosa fare, cosa dà, cosa costa lasciarlo: le scrive ZonesEventHud.
var event_lines: PackedStringArray = PackedStringArray()
## La brughiera è sveglia, o è rimasta dalla parte del domatore.
var moor_awake: bool = false
var moor_tamed: bool = false

var marcher_centers: PackedVector2Array = PackedVector2Array()
var marcher_sizes: PackedInt32Array = PackedInt32Array()
var marcher_kinds: PackedByteArray = PackedByteArray()

var storm_at: Vector2 = Vector2.INF
var storm_radius: float = 0.0
var storm_strength: float = 0.0


## Il segno messo sulla mappa, con dov'è adesso (null = nessuno), e la strada per arrivarci.
var mark: ZonesMapThing

## La squadra, per dire chi apre un ostacolo o entra in un passaggio.
var monsters: Dictionary[int, MonsterData] = {}
var stages: PackedInt32Array = PackedInt32Array()
var down: Dictionary[int, bool] = {}


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	armies.clear()
	for place: StrongholdData in config.strongholds:
		armies.append(place.army)
	freed.resize(armies.size())
	prizes.resize(armies.size())


## I nomi di chi, in piedi, ci riesce. fit: (mostro, stadio) -> bool.
func able(fit: Callable) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for monster: int in monsters:
		var stage: int = stages[monster] if monster < stages.size() else 0
		if not down.has(monster) and fit.call(monsters[monster], stage):
			names.append(monsters[monster].name_at(stage))
	return names


func has_storm() -> bool:
	return storm_strength > 0.0
