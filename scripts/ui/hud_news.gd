class_name HudNews
extends RefCounted
## Quanto è nuova una frase dell'interfaccia: appena arriva si legge intera, poi si ritira. Una frase in cui
## cambiano solo i numeri (un conto alla rovescia) resta aperta finché cambiano. Tab apre tutto.
## Chi disegna chiama tell a ogni fotogramma per ogni frase che ha, e riceve quanto è aperta (0-1).

const CONFIG: HudZonesConfig = preload("res://data/config/hud_zones.tres")

static var _digits: RegEx


class Track:
	var text: String = ""
	var words: String = ""
	var left: float = 0.0
	var open: float = 0.0
	var told: bool = true


var _tracks: Dictionary[StringName, Track] = {}


## Quanto è aperta adesso la frase who. rows = quante righe ha; delta = 0 mentre l'interfaccia è nascosta.
func tell(who: StringName, text: String, delta: float, held: bool = false, rows: int = 1) -> float:
	if not _tracks.has(who):
		_tracks[who] = Track.new()
	var track: Track = _tracks[who]
	track.told = true
	if text != track.text:
		var said: String = words(text)
		if said != track.words:
			track.left = CONFIG.open_seconds + maxi(rows - 1, 0) * CONFIG.open_more_seconds
		else:
			track.left = maxf(track.left, CONFIG.live_seconds)
		track.text = text
		track.words = said
	track.left = maxf(track.left - delta, 0.0)
	var wanted: float = 1.0 if held or track.left > 0.0 else 0.0
	track.open = move_toward(track.open, wanted, delta / maxf(CONFIG.swell_seconds, 0.001))
	return track.open


## Le righe di uno stesso cartello: quanto è aperta ognuna. Arrivano insieme e si ritirano insieme; una in cui
## cambiano i numeri resta.
func tell_rows(who: StringName, texts: PackedStringArray, delta: float, held: bool = false) -> PackedFloat32Array:
	var all: PackedFloat32Array = PackedFloat32Array()
	for k: int in texts.size():
		all.append(tell(StringName("%s/%d" % [who, k]), texts[k], delta, held, texts.size()))
	return all


## A fine fotogramma: chi non ha più parlato si dimentica, così se torna è di nuovo una novità.
func forget() -> void:
	for who: StringName in _tracks.keys():
		if not _tracks[who].told:
			_tracks.erase(who)
		else:
			_tracks[who].told = false


## La frase senza numeri né punti cardinali: se cambiano solo quelli non è una novità.
static func words(text: String) -> String:
	if _digits == null:
		_digits = RegEx.create_from_string("[0-9]+|\\b(nord|sud)(-(est|ovest))?\\b|\\b(est|ovest)\\b")
	return _digits.sub(text, "", true)
