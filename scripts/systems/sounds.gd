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
# Secondi veri dall'apertura del Focus e dall'ultimo colpo della raffica.
var _since_open: float = INF
var _since_launch: float = INF
# Dopo una rimescolata le carte nuove arrivano senza il loro suono.
var _skip_next_deal: bool = false
var _music: AudioStreamPlayer
# Quanto è salita la musica appena partita (0-1).
var _music_fade: float = 1.0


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
	_apply_muffle()
	if music_on_start:
		play_music()


func _process(delta: float) -> void:
	_clock += delta
	if _muffle != _muffle_target:
		var step: float = 1.0 if config.muffle_seconds <= 0.0 else delta / config.muffle_seconds
		_muffle = move_toward(_muffle, _muffle_target, step)
		_apply_muffle()
	_since_open += delta
	_since_launch += delta
	if _music_fade < 1.0:
		_music_fade = minf(_music_fade + (1.0 if config.music_fade_in <= 0.0 else delta / config.music_fade_in), 1.0)
		_apply_music_volume()


## Suona un suono. pitch moltiplica il tono (1 = com'è nel file).
## Restituisce false se il suono è stato saltato (vuoto, troppe copie,
## troppo presto, nessun lettore libero).
func play(sound: SoundData, pitch: float = 1.0) -> bool:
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
	player.volume_db = sound.volume_db
	_player_pitch[free] = maxf(pitch * (1.0 + randf_range(-sound.pitch_random, sound.pitch_random)), 0.01)
	player.pitch_scale = _pitch_now(free, sound)
	player.play()
	_player_sound[free] = sound
	_last_start[sound] = _clock
	sound_played.emit(sound, player.pitch_scale)
	return true


## Ferma tutti i suoni.
func stop_all() -> void:
	for i: int in _players.size():
		_players[i].stop()
		_player_sound[i] = null


## Fa partire la musica (config.music) dall'inizio, salendo piano.
func play_music() -> void:
	var sound: SoundData = config.music
	if sound == null or sound.stream == null:
		return
	_music.stream = sound.stream
	_music_fade = 0.0 if config.music_fade_in > 0.0 else 1.0
	_apply_music_volume()
	_music.pitch_scale = music_pitch()
	_music.play()
	sound_played.emit(sound, _music.pitch_scale)


## Ferma la musica.
func stop_music() -> void:
	_music.stop()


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
	_play_attack(attack)


## Da collegare al segnale technique_launched della squadra.
func on_technique_launched(_slot: int, technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	_since_launch = 0.0
	# L'ultimo colpo della raffica (la coda è già vuota) ha in più il boato del finale.
	if _queue_size == 0:
		play(config.burst_finale)
	var element_set: ElementSounds = _by_element.get(technique.type) if technique != null else null
	play(element_set.technique if element_set != null and element_set.technique != null else config.neutral_attack)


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


## Da collegare al segnale squad_chosen della schermata della squadra.
func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	play(config.run_start)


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
	var volumes: PackedFloat32Array = PackedFloat32Array([config.world_volume_db, config.music_volume_db])
	for i: int in _filters.size():
		_filters[i].cutoff_hz = cutoff
		AudioServer.set_bus_effect_enabled(_filtered_buses[i], 0, _muffle > 0.0)
		AudioServer.set_bus_volume_db(_filtered_buses[i], volumes[i] + config.focus_volume_db * _muffle)
	if _music != null:
		_music.pitch_scale = music_pitch()
	# Anche i suoni del Mondo che stanno già suonando rallentano (o ripartono).
	for i: int in _players.size():
		if _player_sound[i] != null and _player_sound[i].channel == SoundData.Channel.WORLD:
			_players[i].pitch_scale = _pitch_now(i, _player_sound[i])


func _apply_music_volume() -> void:
	if config.music != null:
		_music.volume_db = config.music.volume_db + linear_to_db(maxf(_music_fade, 0.001))
