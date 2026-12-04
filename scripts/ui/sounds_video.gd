extends Node
## Video dei suoni: scenes/tests/test_sounds_video.tscn.
## Fa giocare una partita al computer (scenes/tests/test_autoplay.tscn, con le
## sue stesse opzioni dopo "--") e scrive in basso a sinistra il nome di ogni
## suono nel momento in cui parte, così nel video si vede cosa si sta sentendo.
## Sotto, una riga fissa dice com'è la musica (normale, o in Focus ovattata e lenta).
## Per registrarlo con l'audio si usa la modalità "Movie Maker" di Godot:
##   tools/godot.sh --path . --write-movie video.avi --fixed-fps 30 \
##     res://scenes/tests/test_sounds_video.tscn -- --seconds=60 --quit-at-end
## (senza --write-movie si gioca e si sente dal vivo).

## Per quanti secondi veri resta una scritta.
const SHOW_SECONDS: float = 1.6
## Quante scritte al massimo, una sotto l'altra.
const MAX_LINES: int = 7
const FONT_SIZE: int = 30

@onready var _sounds: SoundSystem = $AutoplayTest/Main/Sounds
@onready var _lines: VBoxContainer = %Lines
@onready var _music_line: Label = %MusicLine

# Ogni scritta: [didascalia, quante volte di fila, secondi che restano, Label].
var _shown: Array = []


func _ready() -> void:
	_sounds.sound_played.connect(_on_sound_played)


func _process(delta: float) -> void:
	_update_music_line()
	for entry: Array in _shown:
		entry[2] -= delta
		var label: Label = entry[3]
		label.modulate.a = clampf(entry[2] / 0.4, 0.0, 1.0)
	for entry: Array in _shown.filter(func(e: Array) -> bool: return e[2] <= 0.0):
		(entry[3] as Label).queue_free()
		_shown.erase(entry)


func _on_sound_played(sound: SoundData, pitch: float) -> void:
	var caption: String = sound.caption if sound.caption != "" else sound.resource_path.get_file()
	for entry: Array in _shown:
		if entry[0] == caption:
			entry[1] += 1
			entry[2] = SHOW_SECONDS
			_set_text(entry, pitch)
			return
	if _shown.size() >= MAX_LINES:
		(_shown[0][3] as Label).queue_free()
		_shown.remove_at(0)
	var label: Label = Label.new()
	label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 8)
	_lines.add_child(label)
	var entry: Array = [caption, 1, SHOW_SECONDS, label]
	_shown.append(entry)
	_set_text(entry, pitch)


func _set_text(entry: Array, pitch: float) -> void:
	var text: String = "♪ " + entry[0]
	if entry[1] > 1:
		text += "  ×%d" % entry[1]
	if pitch < 0.9:
		text += "  (lento, Focus)"
	(entry[3] as Label).text = text


func _update_music_line() -> void:
	var music: SoundData = _sounds.config.music
	if music == null or not _sounds.music_playing():
		_music_line.text = "♫ musica ferma"
		return
	var pitch: float = _sounds.music_pitch()
	var how: String = "normale" if pitch > 0.99 else "in Focus: ovattata e lenta (velocità ×%.2f)" % pitch
	_music_line.text = "♫ %s — %s" % [music.caption, how]
