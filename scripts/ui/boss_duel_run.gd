extends Node3D
## Il duello col boss alla fine della partita (docs/PIANO_BOSS.md, passo D5):
## scenes/boss_duel_run.tscn. Prende la "fotografia" della squadra lasciata da
## DuelGate, fa partire il duello e la musica, scrive l'esito nel registro di
## playtest. Finito il duello, R (o Esc) riporta al gioco.

## La squadra usata se la scena viene aperta da sola, senza una partita prima.
@export var fallback_squad: DuelSetup
@export_file("*.tscn") var game_scene: String = "res://scenes/main.tscn"

@onready var _duel: DuelSystem = $BossDuel/DuelSystem
@onready var _hud: DuelHud = $BossDuel/Ui/DuelHud
@onready var _sounds: SoundSystem = $BossDuel/Sounds

var _round: int = 1


func _ready() -> void:
	_hud.restart_requested.connect(_back_to_game)
	_hud.exit_requested.connect(_back_to_game)
	_duel.turn_changed.connect(_on_turn_changed)
	_duel.duel_ended.connect(_on_duel_ended)
	var setup: DuelSetup = DuelGate.pending if DuelGate.pending != null else fallback_squad
	DuelGate.pending = null
	# La musica della partita, con lo strato dell'élite acceso.
	_sounds.start_run_music()
	_sounds.on_elite_spawned(0, null, Vector2.ZERO)
	_duel.start(setup)


func _on_turn_changed(_side: int, round_number: int) -> void:
	_round = round_number


func _on_duel_ended(won: bool) -> void:
	PlaytestLog.save_duel_result(won, _round)


func _back_to_game() -> void:
	get_tree().change_scene_to_file(game_scene)
