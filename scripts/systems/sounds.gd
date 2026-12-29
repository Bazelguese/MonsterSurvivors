class_name SoundSystem
extends Node
## Sistema Suoni: suona gli effetti sonori quando gli altri sistemi mandano
## i loro segnali. I suoni li fa il forno (tools/sfx_bake.py); quale suono per
## ogni momento, e come, sta nei dati (data/config/sounds.tres, data/sounds/).
##
## - Un gruppo fisso di lettori, creato all'avvio e riusato (come il pool dei
##   proiettili): nessun nodo nasce o muore a ogni suono.
## - Ogni suono ha un limite di copie insieme, così 300 nemici non fanno 300 suoni.
## - Tre canali: Mondo, Interfaccia, Musica. In Focus Mondo e Musica si
##   ovattano e si abbassano, e i suoni del Mondo vanno più lenti e più gravi;
##   l'Interfaccia resta limpida.
## - Tutto in tempo vero (regola 2: il suono, come la UI, non rallenta).
## - La musica ha un suo lettore, fuori dal gruppo: un brano che si ripete
##   senza fine; in Focus si ovatta e va più lenta e più grave.
## - La musica della partita (una a caso) ha un altro lettore: i suoi strati
##   suonano insieme a tempo e si accendono col tempo della partita, sempre
##   all'inizio di una battuta; con un élite in campo suona il suo strato al
##   posto della melodia.

## Un suono è partito davvero (per le prove e per l'overlay).
signal sound_played(sound: SoundData, pitch: float)

## I nomi dei canali (bus audio di Godot), creati qui se mancano.
const BUS_WORLD: StringName = &"World"
const BUS_UI: StringName = &"UI"
const BUS_MUSIC: StringName = &"Music"

@export var config: SoundsConfig
## Se vero la musica parte da sola all'avvio (la scena di prova dei suoni la
## spegne per provarla a comando).
@export var music_on_start: bool = true

var _players: Array[AudioStreamPlayer] = []
# Il suono che sta usando ogni lettore (null = libero) e il suo tono fuori
# dal Focus.
var _player_sound: Array[SoundData] = []
var _player_pitch: PackedFloat32Array = PackedFloat32Array()
# I suoni di ogni elemento (TypeData -> ElementSounds).
var _by_element: Dictionary = {}
# Quando è partito per l'ultima volta ogni suono (secondi veri).
var _last_start: Dictionary = {}
var _clock: float = 0.0
# I filtri degli acuti dei canali Mondo e Musica.
var _filters: Array[AudioEffectLowPassFilter] = []
var _filtered_buses: PackedInt32Array = PackedInt32Array()
# Quanto è ovattato ora (0 = limpido, 1 = Focus pieno) e dove deve andare.
var _muffle: float = 0.0
var _muffle_target: float = 0.0
var _focus_active: bool = false
var _queue_size: int = 0
var _all_out_full: bool = false
# L'allarme del duello: quando il tempo è rallentato (secondi veri).
var _slowed_at: float = 0.0
# Secondi veri dall'apertura del Focus e dall'ultimo colpo della raffica.
var _since_open: float = INF
var _since_launch: float = INF
# Dopo una rimescolata le carte nuove arrivano senza il loro suono.
var _skip_next_deal: bool = false
# I suoni tenuti accesi da qualcuno (hold), ognuno col suo lettore.
## Il corpo del boss nel duello.
var _boss_body: BossBodyData
var _held: Dictionary[SoundData, AudioStreamPlayer] = {}
var _music: AudioStreamPlayer
# Chi sta suonando la musica del menù: titolo, caricamento e prima schermata sono scene diverse, e la
# musica passa dall'una all'altra senza ricominciare (anche se fra le due passa un attimo di silenzio).
static var _singing: SoundSystem
static var _left_from: float = 0.0
static var _left_at: int = -HANDOVER_MSEC
const HANDOVER_MSEC: int = 1500
# Quanto si sente la musica del menù (0-1), dove deve andare e a che passo
# (per secondo vero).
var _music_fade: float = 1.0
var _music_fade_target: float = 1.0
var _music_fade_speed: float = 0.0
# La musica della partita: lettore, strati sincronizzati e quale brano.
var _run: AudioStreamPlayer
var _run_sync: AudioStreamSynchronized
var _run_track: MusicTrackData
var _run_fade: float = 0.0
var _run_fade_target: float = 0.0
var _run_fade_speed: float = 0.0
# Quanto si sente ogni strato (0-1; l'ultimo è quello dell'élite) e dove deve
# andare. Le mete cambiano solo all'inizio di una battuta.
var _layer_gain: PackedFloat32Array = PackedFloat32Array()
var _layer_target: PackedFloat32Array = PackedFloat32Array()
# Quanti strati vuole ora la partita, gli élite in campo, l'ultima battuta vista.
var _run_level: int = 0
var _rush: bool = false
# Opzioni: i decibel in più scelti dal giocatore.
var _music_extra: float = 0.0
var _effects_extra: float = 0.0
# Una scena vuole silenzio: quanto resta della musica (1 = tutta), dove deve andare e in quanto.
var _hush: float = 1.0
var _hush_target: float = 1.0
var _hush_seconds: float = 1.0
var _elites: Dictionary = {}
var _last_bar: int = -1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_setup_buses()
	for i: int in config.voices:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "Voice%d" % i
		player.finished.connect(_on_player_finished.bind(i))
		add_child(player)
		_players.append(player)
		_player_sound.append(null)
		_player_pitch.append(1.0)
	for element_set: ElementSounds in config.elements:
		if element_set != null and element_set.element != null:
			_by_element[element_set.element] = element_set
	_music = AudioStreamPlayer.new()
	_music.name = "Music"
	_music.bus = BUS_MUSIC
	add_child(_music)
	_run = AudioStreamPlayer.new()
	_run.name = "RunMusic"
	_run.bus = BUS_MUSIC
	add_child(_run)
	_rng.randomize()
	_apply_muffle()
	if music_on_start:
		play_music()


func _process(delta: float) -> void:
	_clock += delta
	if _muffle != _muffle_target:
		var step: float = 1.0 if config.muffle_seconds <= 0.0 else delta / config.muffle_seconds
		_muffle = move_toward(_muffle, _muffle_target, step)
		_apply_muffle()
	if _hush != _hush_target:
		_hush = move_toward(_hush, _hush_target, delta / maxf(_hush_seconds, 0.01))
		_apply_run_volume()
	_since_open += delta
	_since_launch += delta
	if _music_fade != _music_fade_target:
		_music_fade = _approach(_music_fade, _music_fade_target, delta, _music_fade_speed)
		_apply_music_volume()
	if _music.playing and _music_fade <= 0.0 and _music_fade_target <= 0.0:
		_music.stop()
	if _run.playing:
		_update_run_music(delta)


## Suona un suono. pitch moltiplica il tono (1 = com'è nel file).
## Restituisce false se il suono è stato saltato (vuoto, troppe copie,
## troppo presto, nessun lettore libero). quieter = di quanti dB cambia il volume; from = da che secondo del suono.
func play(sound: SoundData, pitch: float = 1.0, quieter: float = 0.0, from: float = 0.0) -> bool:
	if sound == null or sound.stream == null:
		return false
	if sound.min_interval > 0.0 and _last_start.has(sound) and _clock - float(_last_start[sound]) < sound.min_interval:
		return false
	var free: int = -1
	var copies: int = 0
	for i: int in _players.size():
		if _player_sound[i] == sound:
			copies += 1
		elif _player_sound[i] == null and free < 0:
			free = i
	if copies >= sound.max_voices or free < 0:
		return false
	var player: AudioStreamPlayer = _players[free]
	player.stream = sound.stream
	player.bus = _bus_name(sound.channel)
	player.volume_db = sound.volume_db + quieter
	_player_pitch[free] = maxf(pitch * (1.0 + _rng.randf_range(-sound.pitch_random, sound.pitch_random)), 0.01)
	player.pitch_scale = _pitch_now(free, sound)
	player.play(from)
	_player_sound[free] = sound
	_last_start[sound] = _clock
	sound_played.emit(sound, player.pitch_scale)
	return true


## Tiene acceso un suono che si ripete (un vento, un letto di musica), forte tanto: 1 = com'è nei suoi dati,
## 0 = si ferma, e la prossima volta riparte dall'inizio. Chi lo chiede lo fa salire e scendere piano.
func hold(sound: SoundData, level: float) -> void:
	if sound == null or sound.stream == null:
		return
	if not _held.has(sound):
		if level <= 0.0:
			return
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = sound.stream
		player.bus = _bus_name(sound.channel)
		add_child(player)
		_held[sound] = player
	var own: AudioStreamPlayer = _held[sound]
	if level <= 0.0:
		own.stop()
		return
	own.volume_db = sound.volume_db + linear_to_db(level)
	if not own.playing:
		own.play()
		sound_played.emit(sound, 1.0)


## Quanto è forte adesso un suono tenuto, in dB (-80 = fermo), per le prove.
func held_db(sound: SoundData) -> float:
	return _held[sound].volume_db if _held.has(sound) and _held[sound].playing else -80.0


## Ferma tutti i suoni.
func stop_all() -> void:
	for own: AudioStreamPlayer in _held.values():
		own.stop()
	for i: int in _players.size():
		_players[i].stop()
		_player_sound[i] = null


## Fa partire la musica (config.music) dall'inizio, salendo piano; se un'altra scena la sta suonando, o
## l'ha appena lasciata, continua da lì.
func play_music() -> void:
	var sound: SoundData = config.music
	if sound == null or sound.stream == null:
		return
	var from: float = -1.0
	if _is_other_singing():
		from = _singing.music_position()
		# Col gioco in pausa (si sta caricando) questa ancora tace: continua l'altra, fino a pass_music.
		if can_process():
			_singing._music.stop()
	elif Time.get_ticks_msec() - _left_at < HANDOVER_MSEC:
		from = _left_from
	_singing = self
	_music.stream = sound.stream
	_music_fade = 0.0 if config.music_fade_in > 0.0 else 1.0
	_music_fade_target = 1.0
	_music_fade_speed = INF if config.music_fade_in <= 0.0 else 1.0 / config.music_fade_in
	_apply_music_volume()
	_music.pitch_scale = music_pitch()
	_music.play(maxf(from, 0.0))
	if from >= 0.0:
		_music_fade = 1.0
		_apply_music_volume()
	sound_played.emit(sound, _music.pitch_scale)


func _is_other_singing() -> bool:
	return is_instance_valid(_singing) and _singing != self and _singing._music.playing


## Finito di caricare: la musica del menù passa alla scena nuova; se quella non ce l'ha, qui si spegne
## in tanti secondi.
func pass_music(seconds: float) -> void:
	if not _music.playing:
		return
	if _is_other_singing():
		_singing._music.play(music_position())
		_singing._music_fade = maxf(_music_fade, 0.01)
		_singing._apply_music_volume()
		_music.stop()
	else:
		_music_fade_target = 0.0
		_music_fade_speed = 1.0 / maxf(seconds, 0.01)


func _exit_tree() -> void:
	if _singing == self and _music.playing and _music_fade_target > 0.0:
		_left_from = music_position()
		_left_at = Time.get_ticks_msec()


## Ferma la musica.
func stop_music() -> void:
	_music.stop()
	_music_fade_target = _music_fade


## Fa partire una musica della partita (index in config.run_tracks; -1 = una
## a caso) con i suoi primi strati, e fa tacere piano quella del menù.
func start_run_music(index: int = -1) -> void:
	if config.run_tracks.is_empty():
		return
	if index < 0 or index >= config.run_tracks.size():
		index = _rng.randi_range(0, config.run_tracks.size() - 1)
	_run_track = config.run_tracks[index]
	_run_sync = AudioStreamSynchronized.new()
	_run_sync.stream_count = _run_track.layers.size() + 1
	for i: int in _run_track.layers.size():
		_run_sync.set_sync_stream(i, _run_track.layers[i])
	_run_sync.set_sync_stream(_run_track.layers.size(), _run_track.elite_layer)
	_elites.clear()
	_run_level = _level_at(0.0)
	_layer_target = _wanted_layers()
	_layer_gain = _layer_target.duplicate()
	for i: int in _layer_gain.size():
		_apply_layer_volume(i)
	_last_bar = 0
	_run.stream = _run_sync
	var fade: float = config.run_crossfade_seconds
	_run_fade = 0.0 if fade > 0.0 else 1.0
	_run_fade_target = 1.0
	_run_fade_speed = INF if fade <= 0.0 else 1.0 / fade
	_apply_run_volume()
	_run.pitch_scale = music_pitch()
	_run.play()
	_music_fade_target = 0.0
	_music_fade_speed = INF if fade <= 0.0 else 1.0 / fade


## Fa tacere la musica della partita in tanti secondi veri (0 = subito).
func stop_run_music(fade_seconds: float = 0.0) -> void:
	if fade_seconds <= 0.0:
		_run.stop()
		_run_fade = 0.0
	_run_fade_target = 0.0
	_run_fade_speed = INF if fade_seconds <= 0.0 else 1.0 / fade_seconds


## Se la musica della partita sta suonando, e quale (per le prove e il video).
func run_music_playing() -> bool:
	return _run.playing


func run_track() -> MusicTrackData:
	return _run_track


## Quanti strati vuole ora la partita.
func run_level() -> int:
	return _run_level


## Quanto si sente ora uno strato (0-1); l'indice dopo l'ultimo è l'élite.
func run_layer_gain(index: int) -> float:
	return _layer_gain[index] if index >= 0 and index < _layer_gain.size() else 0.0


## Se suona (o sta per suonare) lo strato dell'élite.
func elite_music_on() -> bool:
	return not _layer_target.is_empty() and _layer_target[_layer_target.size() - 1] > 0.0


## Quanto è lunga una battuta della musica della partita (secondi del brano).
func run_bar_seconds() -> float:
	return 0.0 if _run_track == null else 60.0 / _run_track.bpm * _run_track.beats_per_bar


## Dove è arrivata la musica della partita (secondi del brano).
func run_music_position() -> float:
	return _run.get_playback_position()


## Il tono della musica della partita ora (per le prove).
func run_music_pitch() -> float:
	return _run.pitch_scale


## Se la musica sta suonando.
func music_playing() -> bool:
	return _music.playing


## Il tono (e la velocità) a cui va ora la musica: 1 fuori dal Focus.
func music_pitch() -> float:
	return lerpf(1.0, config.focus_music_pitch, _muffle)


## Dove è arrivata la musica, in secondi del brano (per le prove).
func music_position() -> float:
	return _music.get_playback_position()


## Sposta la musica a un punto del brano (per le prove).
func seek_music(position: float) -> void:
	_music.seek(position)


## Il volume della musica ora, in dB (per le prove).
func music_volume_db() -> float:
	return _music.volume_db


## Quante copie di un suono stanno suonando (per le prove).
func playing_count(sound: SoundData) -> int:
	var count: int = 0
	for s: SoundData in _player_sound:
		if s == sound:
			count += 1
	return count


## Quanto sono ovattati ora i canali Mondo e Musica (0-1, per le prove).
func muffle_amount() -> float:
	return _muffle


## Il tono a cui suonano ora i suoni del Mondo (1 fuori dal Focus).
func world_pitch() -> float:
	return lerpf(1.0, config.focus_world_pitch, _muffle)


## Il tono di un lettore, ora (per le prove; 0 se è libero).
func voice_pitch(sound: SoundData) -> float:
	for i: int in _players.size():
		if _player_sound[i] == sound:
			return _players[i].pitch_scale
	return 0.0


## Il filtro degli acuti del canale Mondo, ora (Hz), e se è acceso (per le prove).
func world_cutoff_hz() -> float:
	return _filters[0].cutoff_hz


func world_filter_enabled() -> bool:
	return AudioServer.is_bus_effect_enabled(_filtered_buses[0], 0)


# --- Segnali degli altri sistemi ------------------------------------------


## Da collegare al segnale music_hushed dell'ingresso nella tana: la musica tace (o torna) in tanti secondi.
func on_music_hushed(active: bool, seconds: float) -> void:
	_hush_target = 0.0 if active else 1.0
	_hush_seconds = seconds


## Da collegare al segnale volumes_changed delle Opzioni.
func on_volumes_changed(music_db: float, effects_db: float) -> void:
	_music_extra = music_db
	_effects_extra = effects_db
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_UI), config.ui_volume_db + effects_db)
	_apply_muffle()


## Da collegare ai segnali moved, opened e refused della pausa.
func on_menu_moved() -> void:
	play(config.menu_move)


func on_menu_chosen() -> void:
	play(config.menu_select)


## Da collegare al segnale focus_changed del Tempo.
func on_focus_changed(active: bool) -> void:
	if active == _focus_active:
		return  # all'avvio il Tempo dice "chiuso": nessun suono
	_focus_active = active
	if active:
		_since_open = 0.0
	_muffle_target = 1.0 if active else 0.0
	play(config.focus_open if active else config.focus_close)


## Da collegare al segnale technique_queue_changed della squadra: se la coda
## è cresciuta (in Focus) suona il cristallo, più acuto a ogni tecnica in coda.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	var grew: bool = slots.size() > _queue_size
	_queue_size = slots.size()
	if grew and _focus_active:
		play(config.technique_queued, 1.0 + config.queue_pitch_step * (_queue_size - 1))


## Da collegare al segnale technique_unqueued della squadra.
func on_technique_unqueued() -> void:
	play(config.technique_unqueued)


## Da collegare al segnale cursor_moved della lista del Focus.
func on_cursor_moved() -> void:
	play(config.menu_move)


## Da collegare al segnale monster_selected della lista del Focus. All'apertura
## la lista sceglie da sola il primo mostro: lì suona già l'apertura.
func on_monster_selected(monster: int) -> void:
	if monster >= 0 and _since_open > config.open_quiet_seconds:
		play(config.menu_switch)


## Da collegare al segnale technique_chosen della lista del Focus (si passa a mirare).
func on_technique_chosen(_slot: int) -> void:
	play(config.menu_select)


## Da collegare al segnale choice_cancelled della lista del Focus.
func on_back() -> void:
	play(config.menu_back)


## Da collegare al segnale announce_shown dei cut-in (l'annuncio della raffica).
func on_announce_shown() -> void:
	play(config.announce)


## Da collegare al segnale cut_in_shown dei cut-in: uno per ogni cut-in.
func on_cut_in_shown(_index: int) -> void:
	play(config.cut_in)


## Da collegare al segnale enemies_knocked_down dell'orda: suona solo subito
## dopo un colpo della raffica (burst_window_seconds), una volta per colpo.
func on_enemies_knocked_down(count: int) -> void:
	if count > 0 and _since_launch <= config.burst_window_seconds:
		_since_launch = INF
		play(config.knockdown)


## Da collegare al segnale charge_changed dell'All-Out: suona quando la
## barra si riempie.
func on_all_out_charge_changed(charge: float, maximum: float, _next_multiplier: float) -> void:
	var full: bool = maximum > 0.0 and charge >= maximum
	if full and not _all_out_full:
		play(config.all_out_ready)
	_all_out_full = full


## Da collegare al segnale gather_requested dell'All-Out.
func on_all_out_gather_requested(_seconds: float) -> void:
	play(config.all_out_gather)


## Da collegare al segnale all_out_hit dell'All-Out.
func on_all_out_hit() -> void:
	play(config.all_out_hit)


## Da collegare al segnale base_attack_fired della squadra (colpi che volano).
func on_base_attack_fired(_origin: Vector2, _direction: Vector2, attack: AttackInfo, _homing: bool, _max_range: float, _bounces: int, _bounce_range: float) -> void:
	_play_attack(attack)


## Da collegare al segnale base_area_attack_fired della squadra (colpi ad area).
func on_base_area_attack_fired(_shape: TechniqueData.Shape, _a: Vector2, _b: Vector2, _size: float, attack: AttackInfo) -> void:
	if attack.trace == null:
		_play_attack(attack)


## Da collegare al segnale fruit_attack_fired della squadra: un attacco cambiato dai frutti suona
## una volta sola, quante che siano le copie.
func on_fruit_attack_fired(attack: AttackInfo) -> void:
	_play_attack(attack)


## Da collegare al segnale technique_launched della squadra.
func on_technique_launched(_slot: int, technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	_since_launch = 0.0
	var element_set: ElementSounds = _by_element.get(technique.type) if technique != null else null
	play(element_set.technique if element_set != null and element_set.technique != null else config.neutral_attack)


## Da collegare al segnale shot_landed del sistema Tempo: l'ultimo colpo della
## raffica (la coda è già vuota), quando si abbatte, ha in più il boato del finale.
func on_shot_landed(_slot: int, _technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	if _queue_size == 0:
		play(config.burst_finale)


## Da collegare al segnale enemies_hit dell'orda: un suono per fotogramma,
## più secco se almeno un nemico colpito era debole.
func on_enemies_hit(positions: PackedVector2Array, _amounts: PackedFloat32Array, _colors: PackedColorArray, weak: PackedByteArray) -> void:
	if positions.is_empty():
		return
	play(config.hit_weak if weak.has(1) else config.hit)


## Da collegare al segnale reactions_triggered dell'orda.
func on_reactions_triggered(_reaction: ReactionData, positions: PackedVector2Array, _links: PackedVector2Array, _source: int) -> void:
	if not positions.is_empty():
		play(config.reaction)


## Da collegare al segnale choice_changed della schermata della squadra.
func on_squad_choice_changed(added: bool) -> void:
	play(config.ui_select if added else config.ui_deselect)


## Da collegare al segnale choice_refused della schermata della squadra.
func on_squad_choice_refused() -> void:
	play(config.ui_refuse)


## Da collegare al segnale enemies_died dell'orda: un suono per fotogramma,
## anche se ne cadono tanti insieme (il suono ha copie e distanza limitate).
func on_enemies_died(positions: PackedVector2Array, _heights: PackedFloat32Array, _colors: PackedColorArray) -> void:
	if not positions.is_empty():
		play(config.enemy_die)


## Da collegare al segnale damaged del domatore.
func on_tamer_damaged(amount: int) -> void:
	if amount > 0:
		play(config.tamer_hurt)


## Da collegare al segnale died del domatore: la partita è persa.
func on_tamer_died() -> void:
	play(config.tamer_down)


## Vita dei mostri (V8): da collegare ai segnali monster_damaged,
## monster_knocked_out e monster_revived di MonsterHealth.
func on_monster_damaged(_monster: int, amount: float, _matchup: int) -> void:
	if amount > 0.0:
		play(config.monster_hurt)


func on_monster_knocked_out(_monster: int) -> void:
	play(config.monster_down)


func on_monster_revived(_monster: int, _by_tamer: bool) -> void:
	play(config.monster_revived)


## Da collegare al segnale swap_made della riserva.
func on_swap_made(_leaving: int, _entering: int) -> void:
	play(config.monster_swap)


## Da collegare ai segnali swap_refused e aim_refused della lista del Focus: la
## voce "Cambia" non si può usare adesso, o la mira si è chiusa da sola.
func on_swap_refused() -> void:
	play(config.ui_refuse)


## Da collegare al segnale attack_telegraphed degli attacchi degli élite.
func on_elite_attack_telegraphed(_attack: int, _elite: int, _technique: TechniqueData, _shape: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, _seconds: float) -> void:
	play(config.elite_warning)


## Da collegare al segnale attack_landed degli attacchi degli élite.
func on_elite_attack_landed(_attack: int, _elite: int, _technique: TechniqueData, _shape: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, _color: Color, _hit_tamer: bool) -> void:
	play(config.elite_impact)


## Da collegare al segnale elite_knocked_down dell'orda.
func on_elite_knocked_down(_id: int, _position: Vector2) -> void:
	play(config.elite_knockdown)


## Da collegare al segnale squad_chosen della schermata della squadra.
## Da collegare al segnale run_clock_changed della partita: col tempo si
## accendono gli strati (config.layer_times).
func on_run_clock_changed(elapsed: float, _duration: float) -> void:
	_run_level = _level_at(elapsed)


## Da collegare al segnale run_ended della partita: la musica tace piano.
func on_run_ended(_survived: bool, _elapsed: float) -> void:
	if _run.playing:
		stop_run_music(config.run_end_fade_seconds)


## Da collegare al segnale elite_announced della partita: il colpo dell'annuncio.
func on_elite_announced(_kind: EnemyData, _seconds: float) -> void:
	if _run.playing and _run_track != null:
		play(_run_track.elite_announce)


## Da collegare al segnale elite_spawned dell'orda.
func on_elite_spawned(id: int, _kind: EnemyData, _position: Vector2) -> void:
	_elites[id] = true


## Da collegare al segnale elite_defeated dell'orda: l'accordo di vittoria.
func on_elite_defeated(id: int, _position: Vector2, _kind: EnemyData, _source: int, _seconds: float) -> void:
	if _elites.erase(id) and _run.playing and _run_track != null:
		play(_run_track.elite_victory)


## Da collegare ai segnali elite_removed ed elite_purified dell'orda (un
## élite che se ne va senza essere sconfitto: niente vittoria).
func on_elite_gone(id: int, _position: Vector2, _height: float = 0.0) -> void:
	_elites.erase(id)


func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	play(config.run_start)
	start_run_music()


## Da collegare al segnale level_up_changed della progressione.
func on_level_up_changed(active: bool) -> void:
	if active:
		play(config.level_up)


## Da collegare al segnale cards_offered della progressione.
func on_cards_offered(_level: int, _cards: Array[CardData], _targets: PackedStringArray, _rerolls_left: int) -> void:
	if _skip_next_deal:
		_skip_next_deal = false
		return
	play(config.cards_dealt)


## Da collegare al segnale cards_resolved della progressione: carta scelta,
## oppure (chosen vuoto) rimescolata.
func on_cards_resolved(chosen: CardData, _discarded: Array[CardData]) -> void:
	if chosen != null:
		play(config.card_chosen)
	else:
		play(config.reroll)
		_skip_next_deal = true


## Da collegare al segnale evolution_offered dell'evoluzione.
func on_evolution_offered(_monster: int, _data: MonsterData, _from_stage: int, _to_stage: int, _how: String) -> void:
	play(config.evolution_start)


## Da collegare al segnale evolved dell'evoluzione.
func on_evolved(_monster: int, _stage: int, _old_name: String, _new_name: String, _how: String) -> void:
	play(config.evolution_done)


## Da collegare al segnale item_collected degli oggetti a terra.
func on_item_collected(_monster: int) -> void:
	play(config.item_pickup)


## Da collegare al segnale leveled_up dei livelli dei mostri.
func on_monster_leveled_up(_monster: int, _level: int) -> void:
	play(config.monster_level_up)


# --- Interno --------------------------------------------------------------


func _play_attack(attack: AttackInfo) -> void:
	var element_set: ElementSounds = _by_element.get(attack.attack_type) if attack != null else null
	play(element_set.attack if element_set != null and element_set.attack != null else config.neutral_attack)


# Il tono di un lettore: quello scelto alla partenza, e in Focus più grave
# se il suono è del Mondo.
func _pitch_now(index: int, sound: SoundData) -> float:
	if sound.channel == SoundData.Channel.WORLD:
		return _player_pitch[index] * world_pitch()
	return _player_pitch[index]



func _on_player_finished(index: int) -> void:
	_player_sound[index] = null


func _bus_name(channel: SoundData.Channel) -> StringName:
	match channel:
		SoundData.Channel.WORLD:
			return BUS_WORLD
		SoundData.Channel.MUSIC:
			return BUS_MUSIC
	return BUS_UI


# Crea i canali se mancano (restano finché il gioco è aperto: una nuova
# partita li ritrova) e ci mette i volumi dei dati.
func _setup_buses() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Master"), config.master_volume_db)
	_set_bus(BUS_WORLD, config.world_volume_db, true)
	_set_bus(BUS_UI, config.ui_volume_db, false)
	_set_bus(BUS_MUSIC, config.music_volume_db, true)


func _set_bus(bus_name: StringName, volume_db: float, filtered: bool) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, &"Master")
		if filtered:
			AudioServer.add_bus_effect(index, AudioEffectLowPassFilter.new(), 0)
	AudioServer.set_bus_volume_db(index, volume_db)
	if filtered:
		_filters.append(AudioServer.get_bus_effect(index, 0) as AudioEffectLowPassFilter)
		_filtered_buses.append(index)


# Mette filtro e volume di Mondo e Musica a metà strada fra limpido e Focus.
# Il filtro va in scala logaritmica (all'orecchio un'ottava vale ovunque uguale).
func _apply_muffle() -> void:
	var cutoff: float = exp(lerpf(log(config.normal_cutoff_hz), log(config.focus_cutoff_hz), _muffle))
	var volumes: PackedFloat32Array = PackedFloat32Array([config.world_volume_db + _effects_extra, config.music_volume_db + _music_extra])
	for i: int in _filters.size():
		_filters[i].cutoff_hz = cutoff
		AudioServer.set_bus_effect_enabled(_filtered_buses[i], 0, _muffle > 0.0)
		AudioServer.set_bus_volume_db(_filtered_buses[i], volumes[i] + config.focus_volume_db * _muffle)
	if _music != null:
		_music.pitch_scale = music_pitch()
		_run.pitch_scale = music_pitch()
	# Anche i suoni del Mondo che stanno già suonando rallentano (o ripartono).
	for i: int in _players.size():
		if _player_sound[i] != null and _player_sound[i].channel == SoundData.Channel.WORLD:
			_players[i].pitch_scale = _pitch_now(i, _player_sound[i])


func _apply_music_volume() -> void:
	if config.music != null:
		_music.volume_db = config.music.volume_db + linear_to_db(maxf(_music_fade, 0.001))


func _apply_run_volume() -> void:
	if _run_track != null:
		_run.volume_db = _run_track.volume_db + linear_to_db(maxf(_run_fade * _hush, 0.001))


func _apply_layer_volume(index: int) -> void:
	_run_sync.set_sync_stream_volume(index, linear_to_db(maxf(_layer_gain[index], 0.0001)))


# Quanti strati a quel punto della partita (almeno uno).
func _level_at(elapsed: float) -> int:
	var level: int = 0
	for at: float in config.layer_times:
		if elapsed >= at:
			level += 1
	return clampi(maxi(level, 1), 1, _run_track.layers.size() if _run_track != null else 1)


## La grande carica (mappa delle zone): la musica della partita suona tutta.
func on_rush_changed(active: bool) -> void:
	_rush = active


# Le mete degli strati: i primi _run_level accesi; con un élite il suo strato
# acceso e quello che sostituisce spento.
func _wanted_layers() -> PackedFloat32Array:
	var count: int = _run_track.layers.size()
	var wanted: PackedFloat32Array = PackedFloat32Array()
	wanted.resize(count + 1)
	for i: int in count:
		wanted[i] = 1.0 if i < _run_level or _rush else 0.0
	var elite: bool = not _elites.is_empty()
	wanted[count] = 1.0 if elite else 0.0
	if elite and _run_track.elite_replaces >= 0 and _run_track.elite_replaces < count:
		wanted[_run_track.elite_replaces] = 0.0
	return wanted


func _update_run_music(delta: float) -> void:
	if _run_fade != _run_fade_target:
		_run_fade = _approach(_run_fade, _run_fade_target, delta, _run_fade_speed)
		_apply_run_volume()
		if _run_fade <= 0.0 and _run_fade_target <= 0.0:
			_run.stop()
			return
	# Le mete cambiano solo quando comincia una battuta nuova.
	var bar: int = int(_run.get_playback_position() / run_bar_seconds())
	if bar != _last_bar:
		_last_bar = bar
		_layer_target = _wanted_layers()
	var speed: float = INF if config.layer_fade_seconds <= 0.0 else 1.0 / config.layer_fade_seconds
	for i: int in _layer_gain.size():
		if _layer_gain[i] != _layer_target[i]:
			_layer_gain[i] = _approach(_layer_gain[i], _layer_target[i], delta, speed)
			_apply_layer_volume(i)


# Va verso la meta a speed unità per secondo vero (INF = subito).
func _approach(value: float, target: float, delta: float, speed: float) -> float:
	if is_inf(speed):
		return target
	return move_toward(value, target, delta * speed)


# --- Duello col boss (docs/PIANO_BOSS.md, passo D1): suoni riusati ---

## Da collegare al segnale action_resolved del duello: il suono dell'elemento
## di chi colpisce e quello del colpo sul boss (più secco sulla debolezza).
func on_duel_action_resolved(_fighter: int, _choice: int, element: TypeData, _damage: int, matchup: int) -> void:
	var element_set: ElementSounds = _by_element.get(element) if element != null else null
	play(element_set.technique if element_set != null and element_set.technique != null else config.neutral_attack)
	play(config.hit_weak if matchup > 0 else config.hit)


## Da collegare al segnale hit_incoming del duello: l'anello compare.
func on_duel_hit_incoming(_hit: int, _seconds: float, _color: Color) -> void:
	play(config.duel_ring if config.duel_ring != null else config.menu_move)


## Da collegare al segnale hit_wasted del duello: pressione fuori tempo.
func on_duel_hit_wasted(_hit: int) -> void:
	play(config.ui_refuse)


## Da collegare al segnale hit_resolved del duello: parata, schivata o colpo preso.
func on_duel_hit_resolved(_hit: int, result: int, _damage: int) -> void:
	match result:
		DuelSystem.Defense.PARRIED:
			play(config.duel_parry if config.duel_parry != null else config.technique_queued)
		DuelSystem.Defense.DODGED:
			play(config.duel_dodge if config.duel_dodge != null else config.menu_switch)
		DuelSystem.Defense.BLOCKED:
			play(config.menu_select)
		DuelSystem.Defense.LOST:
			play(config.duel_dodge if config.duel_dodge != null else config.menu_switch)
		_:
			play(config.tamer_hurt)


## Da collegare al segnale intervention_confirmed del duello: il suono
## dell'elemento di chi interviene.
func on_duel_intervention_confirmed(fighter: int, _choice: int, _style: int, element: TypeData, _aimed: int) -> void:
	if fighter < 0:
		play(config.menu_select)
		return
	var element_set: ElementSounds = _by_element.get(element) if element != null else null
	play(element_set.technique if element_set != null and element_set.technique != null else config.technique_queued)


## Da collegare al segnale hit_launched del duello: il colpo parte.
func on_duel_hit_launched(_hit: int, _seconds: float, _color: Color) -> void:
	play(config.menu_move)


## Da collegare al segnale intervention_struck del duello.
func on_duel_intervention_struck(fighter: int, choice: int, element: TypeData, damage: int, matchup: int) -> void:
	on_duel_action_resolved(fighter, choice, element, damage, matchup)


## Da collegare al segnale special_warned del duello: il boss si carica.
func on_duel_special_warned(_attack: BossAttackData, active: bool) -> void:
	if active:
		on_duel_boss_roared()


## Da collegare al segnale tamer_ring_started del duello.
func on_duel_tamer_ring_started(_ring: int, seconds: float, color: Color) -> void:
	on_duel_hit_incoming(0, seconds, color)


## Da collegare al segnale tamer_ring_ended del duello.
func on_duel_tamer_ring_ended(_ring: int, on_time: bool) -> void:
	if on_time:
		play(config.duel_parry if config.duel_parry != null else config.technique_queued)
	else:
		play(config.ui_refuse)


## Da collegare al segnale boss_downed del duello.
func on_duel_boss_downed(down: bool) -> void:
	if down:
		play(config.elite_knockdown)


## Da collegare al segnale reaction_triggered del duello.
func on_duel_reaction_triggered(_reaction: ReactionData, _damage: int, _effect: int) -> void:
	play(config.reaction)


## Da collegare al segnale counter_resolved del duello.
func on_duel_counter_resolved(_fighter: int, _element: TypeData, _damage: int, _matchup: int) -> void:
	play(config.hit_weak)


## Da collegare al segnale all_out_resolved del duello.
func on_duel_all_out_resolved(_damage: int) -> void:
	play(config.all_out_hit)


## Da collegare al segnale support_resolved del duello: una mossa di Difesa o
## di Potenziamento.
func on_duel_support_resolved(_fighter: int, _choice: int, _family: int) -> void:
	play(config.technique_queued)


## Da collegare al segnale tamer_healed del duello.
func on_duel_tamer_healed(_amount: int) -> void:
	play(config.item_pickup)


## Da collegare al segnale linger_ticked del duello.
func on_duel_linger_ticked(_damage: int, _element: TypeData, _move: TechniqueData = null) -> void:
	play(config.hit)


## Da collegare al segnale boss_state_damage del duello: scariche, trappole,
## creature e colpi che tornano suonano come le mosse che restano.
func on_duel_state_damage(_kind: String, damage: int) -> void:
	on_duel_linger_ticked(damage, null)


## Da collegare al segnale duel_announced del passaggio al duello: un colpo
## breve, che finisce prima che la scena cambi. Se cambia subito (nella brughiera il boss è già caduto,
## e il duello riparte dalla sua scena) non c'è tempo di sentirlo.
func on_duel_announced(seconds: float) -> void:
	if seconds >= DuelGate.AT_ONCE:
		play(config.cut_in)


## Da collegare al segnale boss_roared della scena del duello.
func on_duel_boss_roared() -> void:
	play(_boss_body.roar_sound if _boss_body != null and _boss_body.roar_sound != null else config.duel_roar if config.duel_roar != null else config.announce)


## Da collegare al segnale boss_dressed della scena del duello: chi ha i suoi suoni usa quelli.
func on_duel_boss_dressed(body: BossBodyData) -> void:
	_boss_body = body


## Da collegare ai segnali boss_growled e boss_stomped della scena del duello.
func on_duel_boss_growled() -> void:
	play(_boss_body.growl_sound if _boss_body != null and _boss_body.growl_sound != null else config.duel_growl)


func on_duel_boss_stomped() -> void:
	play(_boss_body.stomp_sound if _boss_body != null and _boss_body.stomp_sound != null else config.duel_stomp)


## Da collegare al segnale time_slowed della scena del duello
## (docs/PIANO_ALLARME.md): una botta, e il mondo si ovatta come nel Focus.
## Quando il giocatore ha scelto i suoni tornano di colpo.
func on_duel_time_slowed(slow: bool) -> void:
	_muffle_target = 1.0 if slow else 0.0
	if slow:
		_slowed_at = _clock
		play(config.duel_alarm)
	else:
		_muffle = 0.0
		_apply_muffle()


## Da collegare al segnale heart_beat della schermata del duello: un colpo del
## cuore (second = il secondo della coppia). Chi ci pensa a lungo lo sente meno.
func on_duel_heart_beat(second: bool) -> void:
	var calm: float = clampf((_clock - _slowed_at) / maxf(config.duel_heart_calm_after, 0.01) - 1.0, 0.0, 1.0)
	play(config.duel_heart, config.duel_heart_second_pitch if second else 1.0, calm * config.duel_heart_calm_db + (config.duel_heart_second_db if second else 0.0))


## Da collegare al segnale order_given del duello: il domatore parla.
func on_duel_order_given(order: DuelOrderData, _target: int, _element: TypeData) -> void:
	play(order.sound if order.sound != null else config.announce)


## Da collegare al segnale all_out_incoming del duello: la squadra si raccoglie.
func on_duel_all_out_incoming() -> void:
	play(config.all_out_gather)


## Da collegare al segnale cut_shown della scena del duello: il fendente dei tagli.
func on_duel_cut_shown(_faces: Array[Dictionary], _title: String, _color: Color, _seconds: float) -> void:
	play(config.cut_in)


# --- Colpi legati (passo L6) ---

## Da collegare al segnale links_hit dell'orda: il colpo corre lungo i fili. Con
## Chiusura arriva a ogni attacco base: lo rende rado min_interval nei dati.
func on_links_hit(_count: int, _point: Vector2) -> void:
	play(config.link_run)


## Da collegare al segnale links_broken dell'orda.
func on_links_broken() -> void:
	play(config.link_snap)
