extends Control
## Prova dei suoni (passo S1): scenes/tests/test_sounds.tscn.
## Sistema vero: Suoni. Gli altri sistemi non ci sono: la prova chiama le
## funzioni on_... come farebbero i loro segnali. Controlla:
## 1. ogni suono dei dati ha il suo file, e il file non è troppo lungo;
## 2. ci sono i canali Mondo, Interfaccia e Musica, i primi due col filtro;
## 3. all'avvio il Focus "chiuso" non fa suonare niente;
## 4. aprendo il Focus suona l'apertura e, dopo muffle_seconds, Mondo e
##    Musica sono ovattati e più bassi come dicono i dati;
## 5. ogni tecnica messa in coda suona il cristallo, più acuto di
##    queue_pitch_step a ogni tecnica già in coda; la coda che si svuota
##    (la raffica) non suona;
## 6. le copie di un suono insieme non superano max_voices;
## 7. una tecnica tolta suona; chiudendo il Focus suona la chiusura e il
##    mondo torna limpido;
## 8. un fendente per ogni cut-in, al ritmo dei cut-in;
## 9. All-Out: pronto una volta quando la barra si riempie (e di nuovo solo
##    dopo che si è svuotata), carica, colpo;
## 10. i lettori sono sempre quelli creati all'avvio;
## 11. nella scena di gioco il sistema Suoni c'è ed è collegato.
##
## Poi la scena resta aperta con un pulsante per ogni suono, per ascoltarli.
## Nel pannello Output: un "[ok]" o "[NO]" per controllo, poi la riga finale
## "Suoni: tutto come previsto (N controlli)." oppure l'elenco di cosa non va.
## Opzioni (dopo "--"):
##   --quit-at-end   si chiude da sola alla fine

## Il suono più lungo ammesso, in secondi.
const MAX_LENGTH: float = 3.0
## Margine sui tempi (secondi veri).
const TIME_SLACK: float = 0.15
const TOLERANCE: float = 0.01
## Quante tecniche in coda alla chiusura, nella prova dei cut-in.
const CUT_IN_QUEUE: int = 3

## I collegamenti che la scena di gioco deve avere: [da, segnale, funzione].
const MAIN_WIRES: Array = [
	["TimeSystem", "focus_changed", "on_focus_changed"],
	["TimeSystem", "cut_in_changed", "on_cut_in_changed"],
	["Squad", "technique_queue_changed", "on_technique_queue_changed"],
	["Squad", "technique_unqueued", "on_technique_unqueued"],
	["AllOutSystem", "charge_changed", "on_all_out_charge_changed"],
	["AllOutSystem", "gather_requested", "on_all_out_gather_requested"],
	["AllOutSystem", "all_out_hit", "on_all_out_hit"],
]

@onready var _sounds: SoundSystem = %SoundSystem
@onready var _buttons: VBoxContainer = %Buttons
@onready var _status: Label = %Status

var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _quit_at_end: bool = false
# Ogni suono partito: [suono, tono, secondi veri dall'avvio].
var _played: Array = []
var _clock: float = 0.0
# Per i pulsanti: Focus aperto e tecniche in coda.
var _listen_focus: bool = false
var _listen_queue: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
	_sounds.sound_played.connect(func(sound: SoundData, pitch: float) -> void: _played.append([sound, pitch, _clock]))
	print("Suoni: prova")
	await _run_checks()
	_finish()
	if not _quit_at_end:
		_build_buttons()


func _process(delta: float) -> void:
	_clock += delta


# --- Controlli ----------------------------------------------------------------

func _run_checks() -> void:
	var config: SoundsConfig = _sounds.config
	var voices_at_start: int = _voices()
	await _frames(2)

	var group: String = "dati"
	for entry: Array in _all_sounds():
		var sound: SoundData = entry[1]
		var ok: bool = sound != null and sound.stream != null
		var length: float = sound.stream.get_length() if ok else 0.0
		_check(group, "%s ha il suo file" % entry[0], ok, sound.stream.resource_path if ok else "vuoto")
		_check(group, "%s dura meno di %.0f s" % [entry[0], MAX_LENGTH], ok and length > 0.0 and length < MAX_LENGTH, "%.2f s" % length)
	_check(group, "il cristallo della coda sale di tono (queue_pitch_step > 0)", config.queue_pitch_step > 0.0, "%.2f" % config.queue_pitch_step)
	_check(group, "in Focus il filtro taglia gli acuti", config.focus_cutoff_hz < config.normal_cutoff_hz, "%.0f Hz contro %.0f Hz" % [config.focus_cutoff_hz, config.normal_cutoff_hz])

	group = "canali"
	for bus: StringName in [SoundSystem.BUS_WORLD, SoundSystem.BUS_UI, SoundSystem.BUS_MUSIC]:
		_check(group, "c'è il canale %s" % bus, AudioServer.get_bus_index(bus) >= 0, "")
	_check(group, "Mondo e Musica hanno il filtro degli acuti", _has_filter(SoundSystem.BUS_WORLD) and _has_filter(SoundSystem.BUS_MUSIC), "")
	_check(group, "l'Interfaccia non ha filtri", AudioServer.get_bus_effect_count(AudioServer.get_bus_index(SoundSystem.BUS_UI)) == 0, "")
	_check(group, "i suoni del Focus suonano sull'Interfaccia (non si ovattano)", config.focus_open.channel == SoundData.Channel.UI and config.technique_queued.channel == SoundData.Channel.UI, "")

	group = "Focus"
	_sounds.on_focus_changed(false)
	_check(group, "all'avvio il Focus chiuso non suona", _played.is_empty(), "%d suoni" % _played.size())
	_check(group, "all'avvio il mondo è limpido (filtro spento)", not _sounds.world_filter_enabled() and _sounds.muffle_amount() == 0.0, "")
	_sounds.on_focus_changed(true)
	_check(group, "aprendo il Focus suona l'apertura", _count(config.focus_open) == 1, "%d" % _count(config.focus_open))
	await _wait(config.muffle_seconds + TIME_SLACK)
	var world_db: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(SoundSystem.BUS_WORLD))
	var music_db: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(SoundSystem.BUS_MUSIC))
	_check(group, "dopo %.2f s il mondo è ovattato del tutto" % config.muffle_seconds, _sounds.muffle_amount() == 1.0 and _sounds.world_filter_enabled(), "%.2f" % _sounds.muffle_amount())
	_check(group, "il filtro del Mondo è a %.0f Hz" % config.focus_cutoff_hz, absf(_sounds.world_cutoff_hz() - config.focus_cutoff_hz) < 1.0, "%.1f Hz" % _sounds.world_cutoff_hz())
	_check(group, "Mondo e Musica si abbassano di %.1f dB" % -config.focus_volume_db, absf(world_db - (config.world_volume_db + config.focus_volume_db)) < TOLERANCE and absf(music_db - (config.music_volume_db + config.focus_volume_db)) < TOLERANCE, "%.1f e %.1f dB" % [world_db, music_db])

	group = "coda"
	var queue: PackedInt32Array = PackedInt32Array()
	var pitches: PackedFloat32Array = PackedFloat32Array()
	for slot: int in 3:
		queue.append(slot)
		var before: int = _played.size()
		_sounds.on_technique_queue_changed(queue)
		var last: Array = _played.back() if _played.size() > before else []
		pitches.append(last[1] if not last.is_empty() and last[0] == config.technique_queued else -1.0)
	var pitch_ok: bool = true
	for i: int in pitches.size():
		pitch_ok = pitch_ok and absf(pitches[i] - (1.0 + config.queue_pitch_step * i)) < TOLERANCE
	_check(group, "tre tecniche in coda: tre cristalli, sempre più acuti", pitch_ok, "toni %s" % [pitches])
	var unqueued_before: int = _count(config.technique_unqueued)
	queue.remove_at(2)
	_sounds.on_technique_unqueued()
	_sounds.on_technique_queue_changed(queue)
	_check(group, "togliendo una tecnica suona il suono della tecnica tolta", _count(config.technique_unqueued) == unqueued_before + 1, "")
	queue.append(2)
	_sounds.stop_all()
	_sounds.on_technique_queue_changed(queue)
	var last_pitch: float = _played.back()[1]
	_check(group, "rimessa in coda, la terza è acuta come prima", absf(last_pitch - (1.0 + config.queue_pitch_step * 2)) < TOLERANCE, "%.3f" % last_pitch)

	group = "copie"
	var max_voices: int = config.technique_queued.max_voices
	var queued_sound: SoundData = config.technique_queued
	for extra: int in max_voices + 2:
		queue.append(10 + extra)
		_sounds.on_technique_queue_changed(queue)
	var together: int = _sounds.playing_count(queued_sound)
	_check(group, "i cristalli insieme non superano max_voices (%d)" % max_voices, together <= max_voices, "%d insieme" % together)

	group = "chiusura"
	_sounds.on_focus_changed(false)
	_check(group, "chiudendo il Focus suona la chiusura", _count(config.focus_close) == 1, "")
	# Come nel gioco: alla chiusura la coda ha al massimo queue_size tecniche.
	while queue.size() > CUT_IN_QUEUE:
		queue.remove_at(queue.size() - 1)
	_sounds.on_technique_queue_changed(queue)
	_sounds.stop_all()
	var cut_start: float = _clock
	var cut_before: int = _count(config.cut_in)
	_sounds.on_cut_in_changed(true)
	var expected_cuts: int = queue.size()
	var cut_seconds: float = _sounds.cut_in_config.seconds_each
	await _wait(cut_seconds * (expected_cuts - 1) + TIME_SLACK)
	var cut_times: Array = _played.filter(func(p: Array) -> bool: return p[0] == config.cut_in and p[2] >= cut_start)
	_check(group, "un fendente per ogni cut-in (%d)" % expected_cuts, _count(config.cut_in) - cut_before == expected_cuts, "%d" % (_count(config.cut_in) - cut_before))
	var rhythm_ok: bool = cut_times.size() >= 2
	for i: int in range(1, cut_times.size()):
		rhythm_ok = rhythm_ok and absf(cut_times[i][2] - cut_times[i - 1][2] - cut_seconds) < TIME_SLACK
	_check(group, "i fendenti arrivano ogni %.2f s, come i cut-in" % cut_seconds, rhythm_ok, "")
	_sounds.on_cut_in_changed(false)
	var drained: int = _played.size()
	while not queue.is_empty():
		queue.remove_at(0)
		_sounds.on_technique_queue_changed(queue)
	_check(group, "la raffica (la coda che si svuota) non suona", _played.size() == drained, "%d suoni" % (_played.size() - drained))
	await _wait(config.muffle_seconds + TIME_SLACK)
	_check(group, "dopo la chiusura il mondo torna limpido", _sounds.muffle_amount() == 0.0 and not _sounds.world_filter_enabled(), "%.2f" % _sounds.muffle_amount())
	var world_back: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(SoundSystem.BUS_WORLD))
	_check(group, "e torna al suo volume", absf(world_back - config.world_volume_db) < TOLERANCE, "%.1f dB" % world_back)
	var skipped_before: int = _count(config.cut_in)
	_sounds.on_cut_in_changed(true)
	_check(group, "a coda vuota i cut-in non suonano", _count(config.cut_in) == skipped_before, "")
	_sounds.on_cut_in_changed(false)

	group = "All-Out"
	_sounds.on_all_out_charge_changed(50.0, 100.0, 1.0)
	_check(group, "barra a metà: niente", _count(config.all_out_ready) == 0, "")
	_sounds.on_all_out_charge_changed(100.0, 100.0, 1.0)
	_sounds.on_all_out_charge_changed(100.0, 100.0, 1.0)
	_check(group, "barra piena: \"pronto\" suona una volta", _count(config.all_out_ready) == 1, "%d" % _count(config.all_out_ready))
	_sounds.on_all_out_gather_requested(0.4)
	_check(group, "la carica suona", _count(config.all_out_gather) == 1, "")
	_sounds.on_all_out_hit()
	_check(group, "il colpo suona", _count(config.all_out_hit) == 1, "")
	_sounds.on_all_out_charge_changed(0.0, 100.0, 1.0)
	_sounds.stop_all()  # il primo "pronto" potrebbe suonare ancora (max_voices 1)
	_sounds.on_all_out_charge_changed(100.0, 100.0, 1.0)
	_check(group, "svuotata e di nuovo piena: \"pronto\" suona di nuovo", _count(config.all_out_ready) == 2, "%d" % _count(config.all_out_ready))

	group = "lettori"
	_check(group, "i lettori sono sempre i %d creati all'avvio" % config.voices, voices_at_start == config.voices and _voices() == config.voices, "%d all'avvio, %d ora" % [voices_at_start, _voices()])

	group = "gioco"
	_check_main_scene(group)


func _check_main_scene(group: String) -> void:
	var state: SceneState = (load("res://scenes/main.tscn") as PackedScene).get_state()
	var has_node: bool = false
	for i: int in state.get_node_count():
		if state.get_node_name(i) == &"Sounds":
			has_node = true
	_check(group, "nella scena di gioco c'è il nodo Sounds", has_node, "")
	for wire: Array in MAIN_WIRES:
		var found: bool = false
		for i: int in state.get_connection_count():
			if str(state.get_connection_source(i)).ends_with(wire[0]) and state.get_connection_signal(i) == StringName(wire[1]) \
					and str(state.get_connection_target(i)).ends_with("Sounds") and state.get_connection_method(i) == StringName(wire[2]):
				found = true
		_check(group, "%s.%s → Sounds.%s" % wire, found, "")


# --- Pulsanti per ascoltare ---------------------------------------------------

func _build_buttons() -> void:
	_status.text = "Clicca per ascoltare. Il Focus ovatta i suoni del Mondo (All-Out: carica e colpo)."
	for entry: Array in _all_sounds():
		var button: Button = Button.new()
		button.text = "%s  (%s)" % [entry[0], ["Mondo", "Interfaccia", "Musica"][(entry[1] as SoundData).channel]]
		button.pressed.connect(func() -> void: _sounds.play(entry[1]))
		_buttons.add_child(button)
	var focus_button: Button = Button.new()
	focus_button.text = "Apri / chiudi il Focus"
	focus_button.pressed.connect(func() -> void:
		_listen_focus = not _listen_focus
		if not _listen_focus:
			_listen_queue.clear()
			_sounds.on_technique_queue_changed(_listen_queue)
		_sounds.on_focus_changed(_listen_focus))
	_buttons.add_child(focus_button)
	var queue_button: Button = Button.new()
	queue_button.text = "Metti una tecnica in coda (a Focus aperto)"
	queue_button.pressed.connect(func() -> void:
		_listen_queue.append(_listen_queue.size())
		_sounds.on_technique_queue_changed(_listen_queue))
	_buttons.add_child(queue_button)


# --- Aiuti --------------------------------------------------------------------

func _all_sounds() -> Array:
	var c: SoundsConfig = _sounds.config
	return [
		["focus_open", c.focus_open], ["focus_close", c.focus_close],
		["technique_queued", c.technique_queued], ["technique_unqueued", c.technique_unqueued],
		["cut_in", c.cut_in], ["all_out_ready", c.all_out_ready],
		["all_out_gather", c.all_out_gather], ["all_out_hit", c.all_out_hit],
	]


func _count(sound: SoundData) -> int:
	return _played.filter(func(p: Array) -> bool: return p[0] == sound).size()


func _voices() -> int:
	return _sounds.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer).size()


func _has_filter(bus: StringName) -> bool:
	var index: int = AudioServer.get_bus_index(bus)
	return index >= 0 and AudioServer.get_bus_effect_count(index) > 0 and AudioServer.get_bus_effect(index, 0) is AudioEffectLowPassFilter


func _wait(seconds: float) -> void:
	var end: float = _clock + seconds
	while _clock < end:
		await get_tree().process_frame


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _finish() -> void:
	if _failures.is_empty():
		print("Suoni: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Suoni: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	if _quit_at_end:
		get_tree().quit()
