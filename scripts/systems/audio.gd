class_name AudioSystem
extends Node
## Sistema Audio: fa suonare gli effetti sonori del Focus e della raffica
## (chiesti da Davide il 2026-12-04 per dare pathos alla scena). Ascolta i
## segnali degli altri sistemi e suona la voce giusta di SfxConfig; non legge
## niente degli altri. Un gruppo di lettori creato all'avvio e riusato.
## Quali file, e a che volume: data/config/sfx.tres (o sfx_baked.tres).

## Quanti suoni possono sovrapporsi.
const VOICES: int = 12
## Subito dopo l'apertura del Focus il cambio di mostro non suona.
const OPEN_QUIET_SECONDS: float = 0.15

@export var config: SfxConfig

var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _queue_size: int = 0
var _since_launch: float = INF  # secondi veri dall'ultimo colpo della raffica
var _focus_active: bool = false
var _since_open: float = INF  # secondi veri dall'apertura del Focus


func _ready() -> void:
	for k: int in VOICES:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func _process(delta: float) -> void:
	_since_launch += delta
	_since_open += delta


## Suona una voce (vuota o senza file: niente).
func play(entry: SfxEntry) -> void:
	if entry == null or entry.streams.is_empty() or config == null or _players.is_empty():
		return
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = entry.streams[randi() % entry.streams.size()]
	player.volume_db = entry.volume_db + config.master_db
	player.pitch_scale = 1.0 + randf_range(-entry.pitch_random, entry.pitch_random)
	player.play()


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	if active == _focus_active:
		return  # all'avvio il Tempo dice "Focus chiuso": non è un cambio
	_focus_active = active
	if active:
		_since_open = 0.0
	play(config.focus_open if active else config.focus_close)


## Da collegare al segnale cursor_moved del menu del Focus.
func on_cursor_moved() -> void:
	play(config.menu_move)


## Da collegare al segnale monster_selected del menu del Focus.
func on_monster_selected(monster: int) -> void:
	# All'apertura il menu sceglie da solo il primo mostro: suona già l'apertura.
	if monster >= 0 and _since_open > OPEN_QUIET_SECONDS:
		play(config.menu_switch)


## Da collegare al segnale technique_chosen del menu del Focus.
func on_technique_chosen(_slot: int) -> void:
	play(config.menu_select)


## Da collegare ai segnali choice_cancelled e unqueue_requested del menu del Focus.
func on_back() -> void:
	play(config.menu_back)


## Da collegare al segnale technique_queued della squadra.
func on_technique_queued() -> void:
	play(config.queue_confirm)


## Da collegare al segnale announce_shown dei cut-in.
func on_announce_shown() -> void:
	play(config.announce)


## Da collegare al segnale cut_in_shown dei cut-in.
func on_cut_in_shown(_index: int) -> void:
	play(config.cut_in)


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue_size = slots.size()


## Da collegare al segnale technique_launched della squadra: il colpo; l'ultimo
## della raffica (coda già vuota) ha il boato del finale.
func on_technique_launched(_slot: int, _technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	_since_launch = 0.0
	play(config.impact)
	if _queue_size == 0:
		play(config.finale)


## Da collegare al segnale enemies_knocked_down dell'orda: suona solo subito
## dopo un colpo della raffica.
func on_enemies_knocked_down(count: int) -> void:
	if count > 0 and _since_launch <= config.burst_window:
		_since_launch = config.burst_window  # una volta per colpo
		play(config.knockdown)


## Da collegare al segnale reactions_triggered dell'orda: come sopra.
func on_reactions_triggered(_reaction: ReactionData, _positions: PackedVector2Array, _links: PackedVector2Array, _source: int) -> void:
	if _since_launch <= config.burst_window:
		play(config.reaction)
