class_name ZonesStory
extends Node
## Le tappe che ci sono solo nella brughiera, per il racconto di fine partita (StoryKeeper):
## roccaforti, cimeli, eventi, e dove ci si trova. Solo segnali.

signal step_told(step: RunStory.Step)
## Dove si è adesso, da dire in una frase ("alla Torbiera").
signal place_changed(where: String)
signal strongholds_changed(freed: int, total: int)

const ART: ZonesMapArt = preload("res://data/zones_spike/map_art.tres")
const OUTSIDE: String = "nella brughiera"
const IN_LAIR: String = "nella tana"

var _config: ZonesConfig
var _free: PackedByteArray = PackedByteArray()
var _relics: Array[RelicData] = []
var _in_lair: bool = false


## Da collegare al segnale run_drawn del sorteggio.
func on_run_drawn(drawn: ZonesConfig) -> void:
	_config = drawn
	_free.resize(drawn.strongholds.size())
	_free.fill(0)
	place_changed.emit(OUTSIDE)
	_count()


## Da collegare ai segnali di ZonesWar con lo stesso nome.
func on_stronghold_freed(index: int) -> void:
	_free[index] = 1
	var place: StrongholdData = _config.strongholds[index]
	_tell_place(RunStory.Genre.STRONGHOLD, place, "%s liberat%s" % [place.display_name, place.ending()], ART.free)
	_count()


func on_stronghold_retaken(index: int, _size: int) -> void:
	_free[index] = 0
	_count()


func on_stronghold_entered(index: int) -> void:
	if not _in_lair:
		place_changed.emit(_config.strongholds[index].named_at())


func on_stronghold_left(_index: int) -> void:
	if not _in_lair:
		place_changed.emit(OUTSIDE)


## Da collegare al segnale descended della tana.
func on_descended() -> void:
	_in_lair = true
	place_changed.emit(IN_LAIR)


## Da collegare al segnale relics_changed dei cimeli: uno rubato e ripreso non si racconta due volte.
func on_relics_changed(owned: Array[RelicData]) -> void:
	for relic: RelicData in owned:
		if not _relics.has(relic):
			_relics.append(relic)
			var step: RunStory.Step = RunStory.Step.of(RunStory.Genre.RELIC, 0.0, relic.display_name, relic.picture)
			step_told.emit(step)


## Da collegare al segnale event_finished degli eventi: si raccontano solo quelli riusciti.
func on_event_finished(event: ZonesEventData, won: bool) -> void:
	if won:
		var step: RunStory.Step = RunStory.Step.of(RunStory.Genre.EVENT, 0.0, event.display_name)
		step.event = event
		step_told.emit(step)


func _tell_place(genre: RunStory.Genre, place: StrongholdData, text: String, pictures: Array[Texture2D]) -> void:
	var step: RunStory.Step = RunStory.Step.of(genre, 0.0, text, pictures[place.landmark])
	step.is_place = true
	step.foot = Vector2(ART.middles[place.landmark].x, ART.middles[place.landmark].y) / step.picture.get_size()
	step_told.emit(step)


func _count() -> void:
	strongholds_changed.emit(_free.count(1), _free.size())
