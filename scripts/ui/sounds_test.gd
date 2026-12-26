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
##    Il finale della raffica suona quando l'ultimo colpo si abbatte
##    (shot_landed del Tempo), non quando parte, e una volta sola;
## 9. All-Out: pronto una volta quando la barra si riempie (e di nuovo solo
##    dopo che si è svuotata), carica, colpo;
## 10. colpi e tecniche (passo S2): ognuno degli elementi di data/types ha
##     attacco base e tecnica; un attacco base (che vola o ad area) suona
##     quello del suo elemento, senza elemento quello neutro; una tecnica
##     lanciata suona la tecnica del suo elemento; i colpi a segno suonano,
##     più secchi se c'è un nemico debole; le reazioni suonano;
## 11. in Focus i suoni del Mondo vanno più lenti e gravi (focus_world_pitch),
##     anche quelli che stavano già suonando, e tornano normali alla chiusura;
## 12. interfaccia (passo S3): la schermata della squadra (quella vera)
##     manda scelta, tolto e rifiutato, e ognuno suona il suo; si parte;
##     level-up; carte distribuite, scelte, rimescolate (e le carte nuove
##     della rimescolata non suonano due volte); evoluzione che inizia e
##     finisce; oggetto raccolto; mostro che sale di livello; tutti
##     sull'Interfaccia (non si ovattano né rallentano in Focus);
## 13. partita (passo S5): nemici eliminati (un suono per fotogramma, non
##     uno per nemico), domatore colpito (non a raffica) e a terra, attacco
##     dell'élite (avviso e colpo), élite a terra; il volume generale dei
##     dati è sul canale Master;
## 14. i lettori sono sempre quelli creati all'avvio;
## 15. nella scena di gioco il sistema Suoni c'è ed è collegato.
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
## Una tecnica qualunque, per le prove della raffica.
const ANY_TECHNIQUE: String = "res://data/moves/signatures/ravage.tres"

## I collegamenti che la scena di gioco deve avere: [da, segnale, funzione].
const MAIN_WIRES: Array = [
	["TimeSystem", "focus_changed", "on_focus_changed"],
	["FocusCutIn", "announce_shown", "on_announce_shown"],
	["FocusCutIn", "cut_in_shown", "on_cut_in_shown"],
	["TechniqueWheel", "cursor_moved", "on_cursor_moved"],
	["TechniqueWheel", "monster_selected", "on_monster_selected"],
	["TechniqueWheel", "technique_chosen", "on_technique_chosen"],
	["TechniqueWheel", "choice_cancelled", "on_back"],
	["Horde", "enemies_knocked_down", "on_enemies_knocked_down"],
	["Squad", "technique_queue_changed", "on_technique_queue_changed"],
	["Squad", "technique_unqueued", "on_technique_unqueued"],
	["AllOutSystem", "charge_changed", "on_all_out_charge_changed"],
	["AllOutSystem", "gather_requested", "on_all_out_gather_requested"],
	["AllOutSystem", "all_out_hit", "on_all_out_hit"],
	["Squad", "base_attack_fired", "on_base_attack_fired"],
	["Squad", "base_area_attack_fired", "on_base_area_attack_fired"],
	["Squad", "technique_launched", "on_technique_launched"],
	["TimeSystem", "shot_landed", "on_shot_landed"],
	["Horde", "enemies_hit", "on_enemies_hit"],
	["Horde", "reactions_triggered", "on_reactions_triggered"],
	["SquadSelect", "choice_changed", "on_squad_choice_changed"],
	["SquadSelect", "choice_refused", "on_squad_choice_refused"],
	["SquadSelect", "squad_chosen", "on_squad_chosen"],
	["ProgressionSystem", "level_up_changed", "on_level_up_changed"],
	["ProgressionSystem", "cards_offered", "on_cards_offered"],
	["ProgressionSystem", "cards_resolved", "on_cards_resolved"],
	["EvolutionSystem", "evolution_offered", "on_evolution_offered"],
	["EvolutionSystem", "evolved", "on_evolved"],
	["Pickups", "item_collected", "on_item_collected"],
	["MonsterLevels", "leveled_up", "on_monster_leveled_up"],
	["RunSystem", "run_clock_changed", "on_run_clock_changed"],
	["RunSystem", "run_ended", "on_run_ended"],
	["RunSystem", "elite_announced", "on_elite_announced"],
	["Horde", "elite_spawned", "on_elite_spawned"],
	["Horde", "elite_defeated", "on_elite_defeated"],
	["Horde", "elite_removed", "on_elite_gone"],
	["Horde", "elite_purified", "on_elite_gone"],
	["Horde", "enemies_died", "on_enemies_died"],
	["Tamer", "damaged", "on_tamer_damaged"],
	["Tamer", "died", "on_tamer_died"],
	["EliteAttacks", "attack_telegraphed", "on_elite_attack_telegraphed"],
	["EliteAttacks", "attack_landed", "on_elite_attack_landed"],
	["Horde", "elite_knocked_down", "on_elite_knocked_down"],
]
const SQUAD_SELECT_SCENE: String = "res://scenes/squad_select.tscn"
## Il suono più lungo del Mondo (per vederlo rallentare mentre suona).
const LONG_WORLD_SOUND: String = "res://data/sounds/technique_corruption.tres"

@onready var _sounds: SoundSystem = %SoundSystem
@onready var _buttons: GridContainer = %Buttons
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
var _listen_clock: float = 0.0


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
	var announce_before: int = _count(config.announce)
	_sounds.on_announce_shown()
	_check(group, "l'annuncio della raffica suona", _count(config.announce) == announce_before + 1, "")
	var cut_before: int = _count(config.cut_in)
	for index: int in queue.size():
		_sounds.on_cut_in_shown(index)
		await _wait(0.07)  # nel gruppo i cut-in entrano a 0,07 s l'uno dall'altro
	_check(group, "un fendente per ogni cut-in (%d)" % queue.size(), _count(config.cut_in) - cut_before == queue.size(), "%d" % (_count(config.cut_in) - cut_before))
	var drained: int = _played.size()
	while not queue.is_empty():
		queue.remove_at(0)
		_sounds.on_technique_queue_changed(queue)
	_check(group, "la raffica (la coda che si svuota) non suona", _played.size() == drained, "%d suoni" % (_played.size() - drained))
	await _wait(config.muffle_seconds + TIME_SLACK)
	_check(group, "dopo la chiusura il mondo torna limpido", _sounds.muffle_amount() == 0.0 and not _sounds.world_filter_enabled(), "%.2f" % _sounds.muffle_amount())
	var world_back: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(SoundSystem.BUS_WORLD))
	_check(group, "e torna al suo volume", absf(world_back - config.world_volume_db) < TOLERANCE, "%.1f dB" % world_back)
	await _check_focus_list(config)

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

	await _check_music(config)
	await _check_run_music(config)
	await _check_hits_and_techniques(config)
	await _check_focus_pitch(config)
	await _check_interface(config)
	await _check_run_events(config)

	group = "lettori"
	_check(group, "i lettori sono sempre i %d creati all'avvio" % config.voices, voices_at_start == config.voices and _voices() == config.voices, "%d all'avvio, %d ora" % [voices_at_start, _voices()])

	group = "gioco"
	_check_main_scene(group)


func _check_music(config: SoundsConfig) -> void:
	var group: String = "musica"
	var music: SoundData = config.music
	var wav: AudioStreamWAV = music.stream as AudioStreamWAV if music != null else null
	_check(group, "c'è un brano, sul canale Musica", wav != null and music.channel == SoundData.Channel.MUSIC, "")
	if wav == null:
		return
	var frames: int = int(round(wav.get_length() * wav.mix_rate))
	_check(group, "il brano si ripete da solo, dall'inizio alla fine", wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and wav.loop_begin == 0 and absi(wav.loop_end - frames) <= 2, "modo %d, da %d a %d su %d" % [wav.loop_mode, wav.loop_begin, wav.loop_end, frames])
	_check(group, "con music_on_start spento la musica non parte da sola", not _sounds.music_playing(), "")
	_sounds.play_music()
	_check(group, "a comando parte", _sounds.music_playing(), "")
	_check(group, "parte piano (sale in %.1f s)" % config.music_fade_in, _sounds.music_volume_db() < music.volume_db - 20.0, "%.1f dB" % _sounds.music_volume_db())
	await _wait(config.music_fade_in + TIME_SLACK)
	_check(group, "dopo %.1f s è al suo volume" % config.music_fade_in, absf(_sounds.music_volume_db() - music.volume_db) < TOLERANCE, "%.1f dB" % _sounds.music_volume_db())
	_sounds.seek_music(wav.get_length() - 0.2)
	await _wait(0.5)
	_check(group, "arrivata alla fine ricomincia (e non si ferma)", _sounds.music_playing() and _sounds.music_position() < 1.0, "a %.2f s" % _sounds.music_position())
	_sounds.on_focus_changed(true)
	await _wait(config.muffle_seconds + TIME_SLACK)
	_check(group, "in Focus va più lenta e grave (tono %.2f)" % config.focus_music_pitch, absf(_sounds.music_pitch() - config.focus_music_pitch) < TOLERANCE and config.focus_music_pitch < 1.0, "%.2f" % _sounds.music_pitch())
	_check(group, "e passa dal filtro che la ovatta", _has_filter(SoundSystem.BUS_MUSIC) and _sounds.world_filter_enabled(), "")
	_check(group, "senza fermarsi", _sounds.music_playing(), "")
	_sounds.on_focus_changed(false)
	await _wait(config.muffle_seconds + TIME_SLACK)
	_check(group, "chiuso il Focus torna al suo passo", absf(_sounds.music_pitch() - 1.0) < TOLERANCE, "%.2f" % _sounds.music_pitch())
	_sounds.stop_all()
	_check(group, "fermare i suoni non ferma la musica", _sounds.music_playing(), "")
	_sounds.stop_music()
	_check(group, "si ferma a comando", not _sounds.music_playing(), "")
	_sounds.stop_all()


func _check_run_music(config: SoundsConfig) -> void:
	var group: String = "musica della partita"
	_check(group, "ci sono le due musiche (una a caso per partita)", config.run_tracks.size() == 2, "%d" % config.run_tracks.size())
	for track: MusicTrackData in config.run_tracks:
		var streams: Array[AudioStream] = track.layers.duplicate()
		streams.append(track.elite_layer)
		var bar: float = 60.0 / track.bpm * track.beats_per_bar
		var same: bool = true
		var looping: bool = true
		for stream: AudioStream in streams:
			same = same and stream != null and absf(stream.get_length() - streams[0].get_length()) < 0.01
			looping = looping and stream is AudioStreamOggVorbis and (stream as AudioStreamOggVorbis).loop
		var length: float = streams[0].get_length() if streams[0] != null else 0.0
		_check(group, "%s: 5 strati più l'élite, lunghi uguali, che si ripetono" % track.caption, track.layers.size() == 5 and same and looping, "%.2f s" % length)
		_check(group, "%s: il giro è fatto di battute intere" % track.caption, absf(fposmod(length + bar * 0.5, bar) - bar * 0.5) < 0.01, "%.3f battute" % (length / bar))
		_check(group, "%s: colpi dell'élite sul canale Musica" % track.caption, track.elite_announce != null and track.elite_victory != null and track.elite_announce.channel == SoundData.Channel.MUSIC and track.elite_victory.channel == SoundData.Channel.MUSIC, "")
	_check(group, "un tempo per ogni strato, in ordine", config.layer_times.size() == 5 and config.layer_times[0] == 0.0, "%s" % config.layer_times)
	var picked: Dictionary = {}
	for k: int in 40:
		_sounds.start_run_music()
		picked[_sounds.run_track()] = true
	_check(group, "a caso escono tutte e due", picked.size() == config.run_tracks.size(), "%d diverse su 40" % picked.size())
	_sounds.stop_run_music()

	_sounds.play_music()
	_sounds.start_run_music(0)
	var track: MusicTrackData = _sounds.run_track()
	var elite_index: int = track.layers.size()
	_check(group, "parte col primo strato soltanto", _sounds.run_layer_gain(0) == 1.0 and _sounds.run_layer_gain(1) == 0.0 and _sounds.run_layer_gain(elite_index) == 0.0, "")
	await _wait(config.run_crossfade_seconds + TIME_SLACK)
	_check(group, "la musica del menù tace", not _sounds.music_playing(), "")
	var bar: float = _sounds.run_bar_seconds()
	# Si chiede lo strato nuovo appena cominciata una battuta: deve aspettare la prossima.
	var waited: float = 0.0
	# (un attimo dopo l'inizio: nello stesso fotogramma il sistema la vede ancora come nuova)
	while not (fposmod(_sounds.run_music_position(), bar) > 0.08 and fposmod(_sounds.run_music_position(), bar) < 0.3) and waited < bar * 3.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	_sounds.on_run_clock_changed(config.layer_times[2] + 1.0, 600.0)
	_check(group, "a %.0f s la partita vuole 3 strati" % config.layer_times[2], _sounds.run_level() == 3, "%d" % _sounds.run_level())
	await _wait(bar * 0.5)
	_check(group, "gli strati nuovi aspettano l'inizio della battuta", _sounds.run_layer_gain(1) == 0.0, "a %.2f s nella battuta" % fposmod(_sounds.run_music_position(), bar))
	var bar_left: float = bar - fposmod(_sounds.run_music_position(), bar)
	await _wait(bar_left + config.layer_fade_seconds + TIME_SLACK)
	_check(group, "a inizio battuta entrano", _sounds.run_layer_gain(1) == 1.0 and _sounds.run_layer_gain(2) == 1.0 and _sounds.run_layer_gain(3) == 0.0, "")

	_sounds.on_run_clock_changed(config.layer_times[4] + 1.0, 600.0)
	await _wait(bar + config.layer_fade_seconds + TIME_SLACK)
	_check(group, "a %.0f s ci sono tutti e cinque" % config.layer_times[4], _sounds.run_layer_gain(4) == 1.0, "")
	var announce_before: int = _count(track.elite_announce)
	_sounds.on_elite_announced(null, 3.0)
	_check(group, "élite annunciato: il suo colpo", _count(track.elite_announce) == announce_before + 1, "")
	_sounds.on_elite_spawned(7, null, Vector2.ZERO)
	await _wait(bar + config.layer_fade_seconds + TIME_SLACK)
	var replaced: int = track.elite_replaces
	_check(group, "élite in campo: suona il suo strato", _sounds.run_layer_gain(elite_index) == 1.0 and _sounds.elite_music_on(), "")
	_check(group, "e la melodia tace (il tema dell'élite al suo posto)", replaced >= 0 and _sounds.run_layer_gain(replaced) == 0.0, "")
	_check(group, "gli altri strati restano com'erano", _sounds.run_layer_gain(0) == 1.0 and _sounds.run_layer_gain(3) == 1.0, "")
	_sounds.on_elite_spawned(8, null, Vector2.ZERO)
	var victory_before: int = _count(track.elite_victory)
	_sounds.on_elite_defeated(7, Vector2.ZERO, null, 0, 5.0)
	_check(group, "élite sconfitto: l'accordo di vittoria", _count(track.elite_victory) == victory_before + 1, "")
	await _wait(bar + config.layer_fade_seconds + TIME_SLACK)
	_check(group, "con un altro élite ancora in campo il suo strato resta", _sounds.run_layer_gain(elite_index) == 1.0, "")
	_sounds.on_elite_gone(8, Vector2.ZERO)
	_check(group, "un élite che se ne va senza sconfitta: niente vittoria", _count(track.elite_victory) == victory_before + 1, "")
	await _wait(bar + config.layer_fade_seconds + TIME_SLACK)
	_check(group, "nessun élite: torna la melodia", _sounds.run_layer_gain(elite_index) == 0.0 and _sounds.run_layer_gain(replaced) == 1.0, "")

	_sounds.on_focus_changed(true)
	await _wait(config.muffle_seconds + TIME_SLACK)
	_check(group, "in Focus va più lenta e grave, come la musica del menù", absf(_sounds.run_music_pitch() - config.focus_music_pitch) < TOLERANCE, "%.2f" % _sounds.run_music_pitch())
	_sounds.on_focus_changed(false)
	await _wait(config.muffle_seconds + TIME_SLACK)
	_check(group, "fuori dal Focus torna al suo passo", absf(_sounds.run_music_pitch() - 1.0) < TOLERANCE, "%.2f" % _sounds.run_music_pitch())
	_sounds.on_run_ended(true, 600.0)
	_check(group, "a fine partita non si ferma di colpo", _sounds.run_music_playing(), "")
	await _wait(config.run_end_fade_seconds + TIME_SLACK)
	_check(group, "ma tace in %.1f s" % config.run_end_fade_seconds, not _sounds.run_music_playing(), "")
	_sounds.stop_all()


func _check_focus_list(config: SoundsConfig) -> void:
	var group: String = "lista del Focus"
	_sounds.stop_all()
	_sounds.on_focus_changed(true)
	_sounds.on_monster_selected(0)
	_check(group, "all'apertura la lista sceglie il primo mostro in silenzio", _count(config.menu_switch) == 0, "")
	await _wait(config.open_quiet_seconds + 0.05)
	_sounds.on_monster_selected(1)
	_check(group, "passando a un altro mostro suona il cambio", _count(config.menu_switch) == 1, "")
	_sounds.on_monster_selected(-1)
	_check(group, "chiudendo la lista (mostro -1) il cambio non suona", _count(config.menu_switch) == 1, "")
	var move_before: int = _count(config.menu_move)
	_sounds.on_cursor_moved()
	_check(group, "il cursore che si sposta suona", _count(config.menu_move) == move_before + 1, "")
	_sounds.on_technique_chosen(0)
	_check(group, "tecnica scelta: suona la conferma", _count(config.menu_select) == 1, "")
	_sounds.on_back()
	_check(group, "annullata: suona l'indietro", _count(config.menu_back) == 1, "")
	_sounds.on_focus_changed(false)
	await _wait(config.muffle_seconds + TIME_SLACK)

	group = "raffica"
	_sounds.stop_all()
	var technique: TechniqueData = load(ANY_TECHNIQUE)
	var queue: PackedInt32Array = PackedInt32Array([1, 2])
	_sounds.on_technique_queue_changed(queue)
	queue.remove_at(0)
	_sounds.on_technique_queue_changed(queue)
	_sounds.on_technique_launched(0, technique, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	_sounds.on_shot_landed(0, technique, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	_check(group, "un colpo con altri in coda: niente finale", _count(config.burst_finale) == 0, "")
	_sounds.on_enemies_knocked_down(4)
	_sounds.on_enemies_knocked_down(2)
	_check(group, "nemici a terra subito dopo il colpo: un tonfo (non due)", _count(config.knockdown) == 1, "%d" % _count(config.knockdown))
	queue.remove_at(0)
	_sounds.on_technique_queue_changed(queue)
	_sounds.on_technique_launched(1, technique, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	# Il finale è dell'impatto (shot_landed del Tempo), non del lancio: un salto,
	# uno scavo o una miccia arrivano dopo.
	_check(group, "l'ultimo colpo partito ma non ancora arrivato: niente finale", _count(config.burst_finale) == 0, "")
	_sounds.on_shot_landed(1, technique, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	_check(group, "l'ultimo colpo (coda vuota) ha il finale", _count(config.burst_finale) == 1, "")
	await _wait(config.burst_window_seconds + TIME_SLACK)
	_sounds.on_enemies_knocked_down(3)
	_check(group, "nemici a terra lontano da un colpo della raffica: niente", _count(config.knockdown) == 1, "%d" % _count(config.knockdown))
	_sounds.stop_all()


func _check_hits_and_techniques(config: SoundsConfig) -> void:
	var group: String = "elementi"
	_sounds.stop_all()
	var types: Array[TypeData] = []
	for file: String in DirAccess.get_files_at("res://data/types"):
		var res: Resource = load("res://data/types/" + file.trim_suffix(".remap"))
		if res is TypeData:
			types.append(res)
	var covered: PackedStringArray = PackedStringArray()
	var missing: PackedStringArray = PackedStringArray()
	for type: TypeData in types:
		var found: ElementSounds = null
		for element_set: ElementSounds in config.elements:
			if element_set.element == type:
				found = element_set
		if found != null and found.attack != null and found.attack.stream != null and found.technique != null and found.technique.stream != null:
			covered.append(type.display_name)
		else:
			missing.append(type.display_name)
	_check(group, "ognuno degli %d elementi ha attacco base e tecnica" % types.size(), missing.is_empty() and types.size() >= 8, "mancano: %s" % ", ".join(missing))
	for element_set: ElementSounds in config.elements:
		_sounds.stop_all()
		var before: int = _count(element_set.attack)
		_sounds.on_base_attack_fired(Vector2.ZERO, Vector2.RIGHT, AttackInfo.new(1.0, element_set.element), false, 5.0, 0, 0.0)
		var shot_ok: bool = _count(element_set.attack) == before + 1
		_sounds.stop_all()
		await _wait(element_set.attack.min_interval + 0.02)
		_sounds.on_base_area_attack_fired(TechniqueData.Shape.CIRCLE, Vector2.ZERO, Vector2.ZERO, 1.0, AttackInfo.new(1.0, element_set.element))
		var area_ok: bool = _count(element_set.attack) == before + 2
		var technique: TechniqueData = TechniqueData.new()
		technique.type = element_set.element
		var tech_before: int = _count(element_set.technique)
		_sounds.on_technique_launched(0, technique, Vector2.ZERO, Vector2.ZERO, Vector2.RIGHT)
		_check(group, "%s: attacco che vola, attacco ad area e tecnica suonano i suoi" % element_set.element.display_name, shot_ok and area_ok and _count(element_set.technique) == tech_before + 1, "")
	_sounds.stop_all()
	var neutral_before: int = _count(config.neutral_attack)
	_sounds.on_base_attack_fired(Vector2.ZERO, Vector2.RIGHT, AttackInfo.new(1.0, null), false, 5.0, 0, 0.0)
	_check(group, "un attacco senza elemento suona quello neutro", _count(config.neutral_attack) == neutral_before + 1, "")

	group = "colpi"
	var hit_before: int = _count(config.hit)
	var weak_before: int = _count(config.hit_weak)
	_sounds.on_enemies_hit(PackedVector2Array(), PackedFloat32Array(), PackedColorArray(), PackedByteArray())
	_check(group, "nessun nemico colpito: niente", _count(config.hit) == hit_before and _count(config.hit_weak) == weak_before, "")
	var two: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ONE])
	var amounts: PackedFloat32Array = PackedFloat32Array([1.0, 1.0])
	var colors: PackedColorArray = PackedColorArray([Color.WHITE, Color.WHITE])
	_sounds.on_enemies_hit(two, amounts, colors, PackedByteArray([0, 0]))
	_check(group, "due nemici colpiti nello stesso fotogramma: un colpo solo", _count(config.hit) == hit_before + 1, "%d" % (_count(config.hit) - hit_before))
	_sounds.on_enemies_hit(two, amounts, colors, PackedByteArray([0, 1]))
	_check(group, "uno dei due è debole: suona il colpo secco", _count(config.hit_weak) == weak_before + 1, "")
	_sounds.stop_all()
	await _wait(config.hit.min_interval + 0.02)
	var burst_before: int = _count(config.hit)
	for i: int in 10:
		_sounds.on_enemies_hit(two, amounts, colors, PackedByteArray([0, 0]))
	_check(group, "dieci colpi di fila: suonano solo quelli che il limite lascia passare", _count(config.hit) - burst_before <= config.hit.max_voices, "%d" % (_count(config.hit) - burst_before))
	var reaction_before: int = _count(config.reaction)
	_sounds.on_reactions_triggered(null, PackedVector2Array([Vector2.ZERO]), PackedVector2Array(), 0)
	_check(group, "una reazione suona", _count(config.reaction) == reaction_before + 1, "")
	var channels_ok: bool = config.hit.channel == SoundData.Channel.WORLD and config.reaction.channel == SoundData.Channel.WORLD
	for element_set: ElementSounds in config.elements:
		channels_ok = channels_ok and element_set.attack.channel == SoundData.Channel.WORLD and element_set.technique.channel == SoundData.Channel.WORLD
	_check(group, "colpi, tecniche e reazioni suonano sul Mondo (in Focus si ovattano e rallentano)", channels_ok, "")


func _check_focus_pitch(config: SoundsConfig) -> void:
	var group: String = "Focus lento"
	_sounds.stop_all()
	var long_sound: SoundData = load(LONG_WORLD_SOUND)
	_check(group, "in Focus il Mondo va più lento e grave (focus_world_pitch < 1)", config.focus_world_pitch < 1.0, "%.2f" % config.focus_world_pitch)
	_sounds.play(long_sound)
	var pitch_before: float = _sounds.voice_pitch(long_sound)
	_sounds.on_focus_changed(true)
	await _wait(config.muffle_seconds + TIME_SLACK)
	var pitch_during: float = _sounds.voice_pitch(long_sound)
	_check(group, "un suono del Mondo che stava suonando rallenta", pitch_during > 0.0 and absf(pitch_during - pitch_before * config.focus_world_pitch) < TOLERANCE, "da %.3f a %.3f" % [pitch_before, pitch_during])
	_sounds.stop_all()
	var technique: SoundData = config.elements[0].technique
	_sounds.play(technique)
	var fresh: float = _sounds.voice_pitch(technique)
	var spread: float = technique.pitch_random
	_check(group, "un suono del Mondo che parte in Focus è già lento", fresh >= config.focus_world_pitch * (1.0 - spread) - TOLERANCE and fresh <= config.focus_world_pitch * (1.0 + spread) + TOLERANCE, "%.3f" % fresh)
	_sounds.stop_all()
	_sounds.play(config.technique_unqueued)
	_check(group, "i suoni dell'Interfaccia non rallentano", absf(_sounds.voice_pitch(config.technique_unqueued) - 1.0) < TOLERANCE, "%.3f" % _sounds.voice_pitch(config.technique_unqueued))
	_sounds.stop_all()
	_sounds.play(long_sound)
	var started_in_focus: float = _sounds.voice_pitch(long_sound)
	_sounds.on_focus_changed(false)
	await _wait(config.muffle_seconds + TIME_SLACK)
	var pitch_after: float = _sounds.voice_pitch(long_sound)
	_check(group, "chiuso il Focus, anche un suono partito in Focus torna alla velocità normale", absf(_sounds.world_pitch() - 1.0) < TOLERANCE and absf(pitch_after - started_in_focus / config.focus_world_pitch) < TOLERANCE, "da %.3f a %.3f" % [started_in_focus, pitch_after])
	_sounds.stop_all()


func _check_interface(config: SoundsConfig) -> void:
	var group: String = "squadra"
	_sounds.stop_all()
	var screen: Node = (load(SQUAD_SELECT_SCENE) as PackedScene).instantiate()
	add_child(screen)
	screen.choice_changed.connect(_sounds.on_squad_choice_changed)
	screen.choice_refused.connect(_sounds.on_squad_choice_refused)
	await _frames(2)
	var size: int = screen.roster.squad_size
	var select_before: int = _count(config.ui_select)
	screen._toggle(0)
	_check(group, "scegliendo un mostro suona la scelta", _count(config.ui_select) == select_before + 1, "")
	var deselect_before: int = _count(config.ui_deselect)
	screen._toggle(0)
	_check(group, "togliendolo suona il tolto", _count(config.ui_deselect) == deselect_before + 1, "")
	for k: int in size:
		screen._toggle(k)
	_sounds.stop_all()
	var refuse_before: int = _count(config.ui_refuse)
	screen._toggle(size)
	_check(group, "con la squadra piena un mostro in più suona il rifiuto", _count(config.ui_refuse) == refuse_before + 1 and screen._selected().size() == size, "")
	_sounds.stop_all()
	var class_before: int = _count(config.ui_select)
	screen._pick_class(0)
	_check(group, "scegliendo una classe suona la scelta", _count(config.ui_select) == class_before + 1, "")
	screen.queue_free()
	var start_before: int = _count(config.run_start)
	var empty_squad: Array[MonsterData] = []
	_sounds.on_squad_chosen(empty_squad)
	_check(group, "squadra scelta: si parte", _count(config.run_start) == start_before + 1, "")
	_check(group, "e parte la musica della partita", _sounds.run_music_playing(), "")
	_sounds.stop_run_music()

	group = "carte"
	_sounds.stop_all()
	var level_before: int = _count(config.level_up)
	_sounds.on_level_up_changed(false)
	_check(group, "la scelta delle carte che si chiude non suona", _count(config.level_up) == level_before, "")
	_sounds.on_level_up_changed(true)
	_check(group, "level-up: suona la fanfara", _count(config.level_up) == level_before + 1, "")
	var no_cards: Array[CardData] = []
	var deal_before: int = _count(config.cards_dealt)
	_sounds.on_cards_offered(2, no_cards, PackedStringArray(), 2)
	_check(group, "arrivano le carte: suonano", _count(config.cards_dealt) == deal_before + 1, "")
	var reroll_before: int = _count(config.reroll)
	_sounds.stop_all()
	_sounds.on_cards_resolved(null, no_cards)
	_sounds.on_cards_offered(2, no_cards, PackedStringArray(), 1)
	_check(group, "rimescolata: suona il mazzo, e le carte nuove non suonano di nuovo", _count(config.reroll) == reroll_before + 1 and _count(config.cards_dealt) == deal_before + 1, "")
	var chosen_before: int = _count(config.card_chosen)
	_sounds.on_cards_resolved(CardData.new(), no_cards)
	_check(group, "carta scelta: suona", _count(config.card_chosen) == chosen_before + 1, "")
	_sounds.stop_all()
	_sounds.on_cards_offered(3, no_cards, PackedStringArray(), 1)
	_check(group, "le carte del livello dopo suonano di nuovo", _count(config.cards_dealt) == deal_before + 2, "")

	group = "progressi"
	_sounds.stop_all()
	var evo_before: int = _count(config.evolution_start)
	var done_before: int = _count(config.evolution_done)
	_sounds.on_evolution_offered(0, null, 1, 2, "")
	_sounds.on_evolved(0, 2, "a", "b", "")
	_check(group, "evoluzione: suonano l'inizio e la fine", _count(config.evolution_start) == evo_before + 1 and _count(config.evolution_done) == done_before + 1, "")
	var item_before: int = _count(config.item_pickup)
	_sounds.on_item_collected(0)
	_check(group, "oggetto raccolto: suona", _count(config.item_pickup) == item_before + 1, "")
	var mlv_before: int = _count(config.monster_level_up)
	_sounds.on_monster_leveled_up(1, 3)
	_check(group, "un mostro sale di livello: suona", _count(config.monster_level_up) == mlv_before + 1, "")
	var all_ui: bool = true
	for sound: SoundData in [config.ui_select, config.ui_deselect, config.ui_refuse, config.run_start, config.level_up, config.cards_dealt,
			config.card_chosen, config.reroll, config.evolution_start, config.evolution_done, config.item_pickup, config.monster_level_up]:
		all_ui = all_ui and sound != null and sound.channel == SoundData.Channel.UI
	_check(group, "i suoni dell'interfaccia stanno sull'Interfaccia", all_ui, "")
	_sounds.stop_all()


func _check_run_events(config: SoundsConfig) -> void:
	var group: String = "volume"
	var master_db: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Master"))
	_check(group, "il volume generale dei dati è sul canale Master", absf(master_db - config.master_volume_db) < TOLERANCE, "%.1f dB" % master_db)
	_check(group, "il volume generale è abbassato", config.master_volume_db < 0.0, "%.1f dB" % config.master_volume_db)

	group = "partita"
	_sounds.stop_all()
	await _wait(0.5)
	var many: PackedVector2Array = PackedVector2Array()
	for k: int in 40:
		many.append(Vector2(k, 0.0))
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(many.size())
	var colors: PackedColorArray = PackedColorArray()
	colors.resize(many.size())
	var die_before: int = _count(config.enemy_die)
	_sounds.on_enemies_died(PackedVector2Array(), PackedFloat32Array(), PackedColorArray())
	_check(group, "nessun nemico eliminato: niente suono", _count(config.enemy_die) == die_before, "")
	_sounds.on_enemies_died(many, heights, colors)
	_check(group, "40 nemici eliminati insieme: un suono solo", _count(config.enemy_die) == die_before + 1, "%d" % (_count(config.enemy_die) - die_before))
	_sounds.on_enemies_died(many, heights, colors)
	_check(group, "subito dopo non suona di nuovo (min_interval)", _count(config.enemy_die) == die_before + 1, "")
	await _wait(config.enemy_die.min_interval + 0.05)
	_sounds.on_enemies_died(many, heights, colors)
	_check(group, "poco dopo sì", _count(config.enemy_die) == die_before + 2, "")
	_check(group, "il nemico eliminato è leggero (sotto i colpi delle tecniche)", config.enemy_die.volume_db <= -12.0, "%.1f dB" % config.enemy_die.volume_db)

	var hurt_before: int = _count(config.tamer_hurt)
	_sounds.on_tamer_damaged(0)
	_check(group, "danno zero al domatore: niente suono", _count(config.tamer_hurt) == hurt_before, "")
	for k: int in 10:
		_sounds.on_tamer_damaged(1)
	_check(group, "domatore colpito 10 volte di fila: un suono solo", _count(config.tamer_hurt) == hurt_before + 1, "%d" % (_count(config.tamer_hurt) - hurt_before))
	var down_before: int = _count(config.tamer_down)
	_sounds.on_tamer_died()
	_check(group, "domatore a terra: suona", _count(config.tamer_down) == down_before + 1, "")
	_check(group, "il domatore a terra è sull'Interfaccia (non si ovatta)", config.tamer_down.channel == SoundData.Channel.UI, "")

	_sounds.stop_all()
	var none: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	var warn_before: int = _count(config.elite_warning)
	_sounds.on_elite_attack_telegraphed(0, 1, null, TechniqueData.Shape.CIRCLE, none, none, 3.0, 1.2)
	_check(group, "un élite carica l'attacco: suona l'avviso", _count(config.elite_warning) == warn_before + 1, "")
	_check(group, "l'avviso finisce prima che l'attacco arrivi", config.elite_warning.stream.get_length() <= 1.2, "%.2f s" % config.elite_warning.stream.get_length())
	var impact_before: int = _count(config.elite_impact)
	_sounds.on_elite_attack_landed(0, 1, null, TechniqueData.Shape.CIRCLE, none, none, 3.0, Color.WHITE, false)
	_check(group, "l'attacco dell'élite si abbatte: suona il colpo", _count(config.elite_impact) == impact_before + 1, "")
	var kd_before: int = _count(config.elite_knockdown)
	_sounds.on_elite_knocked_down(1, Vector2.ZERO)
	_check(group, "un élite a terra: suona", _count(config.elite_knockdown) == kd_before + 1, "")
	var all_world: bool = true
	for sound: SoundData in [config.enemy_die, config.tamer_hurt, config.elite_warning, config.elite_impact, config.elite_knockdown]:
		all_world = all_world and sound.channel == SoundData.Channel.WORLD
	_check(group, "gli altri suoni della partita stanno sul Mondo (si ovattano in Focus)", all_world, "")
	_sounds.stop_all()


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
		var sound: SoundData = entry[1]
		button.text = "%s  (%s)" % [sound.caption if sound.caption != "" else entry[0], ["Mondo", "Interfaccia", "Musica"][sound.channel]]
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
	var music_button: Button = Button.new()
	music_button.text = "Musica: parti / fermati"
	music_button.pressed.connect(func() -> void:
		if _sounds.music_playing():
			_sounds.stop_music()
		else:
			_sounds.play_music())
	_buttons.add_child(music_button)
	for k: int in _sounds.config.run_tracks.size():
		var run_button: Button = Button.new()
		run_button.text = "Partita: %s (strato 1)" % _sounds.config.run_tracks[k].caption
		run_button.pressed.connect(func() -> void:
			_listen_clock = 0.0
			_sounds.start_run_music(k))
		_buttons.add_child(run_button)
	var grow_button: Button = Button.new()
	grow_button.text = "Partita: uno strato in più"
	grow_button.pressed.connect(func() -> void:
		var level: int = mini(_sounds.run_level(), _sounds.config.layer_times.size() - 1)
		_sounds.on_run_clock_changed(_sounds.config.layer_times[level] + 0.5, 600.0))
	_buttons.add_child(grow_button)
	var elite_button: Button = Button.new()
	elite_button.text = "Partita: arriva un élite / élite sconfitto"
	elite_button.pressed.connect(func() -> void:
		if _sounds.elite_music_on():
			_sounds.on_elite_defeated(1, Vector2.ZERO, null, 0, 5.0)
		else:
			_sounds.on_elite_announced(null, 3.0)
			_sounds.on_elite_spawned(1, null, Vector2.ZERO))
	_buttons.add_child(elite_button)


# --- Aiuti --------------------------------------------------------------------

# Tutti i suoni dei dati: [nome, suono].
func _all_sounds() -> Array:
	var c: SoundsConfig = _sounds.config
	var list: Array = [
		["focus_open", c.focus_open], ["focus_close", c.focus_close],
		["technique_queued", c.technique_queued], ["technique_unqueued", c.technique_unqueued],
		["cut_in", c.cut_in], ["all_out_ready", c.all_out_ready],
		["menu_move", c.menu_move], ["menu_switch", c.menu_switch], ["menu_select", c.menu_select],
		["menu_back", c.menu_back], ["announce", c.announce], ["burst_finale", c.burst_finale],
		["knockdown", c.knockdown],
		["all_out_gather", c.all_out_gather], ["all_out_hit", c.all_out_hit],
	]
	for element_set: ElementSounds in c.elements:
		list.append(["attack " + element_set.element.display_name, element_set.attack])
		list.append(["technique " + element_set.element.display_name, element_set.technique])
	list.append_array([["neutral_attack", c.neutral_attack], ["hit", c.hit], ["hit_weak", c.hit_weak], ["reaction", c.reaction]])
	list.append_array([["ui_select", c.ui_select], ["ui_deselect", c.ui_deselect], ["ui_refuse", c.ui_refuse],
		["run_start", c.run_start], ["level_up", c.level_up], ["cards_dealt", c.cards_dealt],
		["card_chosen", c.card_chosen], ["reroll", c.reroll], ["evolution_start", c.evolution_start],
		["evolution_done", c.evolution_done], ["item_pickup", c.item_pickup], ["monster_level_up", c.monster_level_up]])
	list.append_array([["enemy_die", c.enemy_die], ["tamer_hurt", c.tamer_hurt], ["tamer_down", c.tamer_down],
		["elite_warning", c.elite_warning], ["elite_impact", c.elite_impact], ["elite_knockdown", c.elite_knockdown]])
	return list


func _count(sound: SoundData) -> int:
	return _played.filter(func(p: Array) -> bool: return p[0] == sound).size()


func _voices() -> int:
	# Il lettore della musica è a parte: si contano solo quelli degli effetti.
	return _sounds.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer and n.name.begins_with("Voice")).size()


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
