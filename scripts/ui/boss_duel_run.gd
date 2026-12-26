extends Node3D
## Il duello col boss alla fine della partita (docs/PIANO_BOSS.md, passo D5):
## scenes/boss_duel_run.tscn. Prende la "fotografia" della squadra lasciata da
## DuelGate, fa partire il duello e la musica, scrive l'esito nel registro di
## playtest. Finito il duello, R (o Esc) riporta al gioco.

## La squadra usata se la scena viene aperta da sola, senza una partita prima.
@export var fallback_squad: DuelSetup
@export_file("*.tscn") var game_scene: String = "res://scenes/moor.tscn"

@onready var _duel: DuelSystem = $BossDuel/DuelSystem
@onready var _hud: DuelHud = $BossDuel/Ui/DuelHud
@onready var _sounds: SoundSystem = $BossDuel/Sounds

## Un tempo di partita oltre l'ultimo strato della musica: li accende tutti.
const FINAL_SECONDS: float = 100000.0

var _round: int = 1
## Il duello è arrivato alla fine (vittoria o sconfitta).
var _over: bool = false


func _ready() -> void:
	_hud.restart_requested.connect(_back_to_game)
	_hud.exit_requested.connect(_back_to_game)
	_duel.turn_changed.connect(_on_turn_changed)
	# Deciso è deciso: anche se esce durante la scena finale.
	_duel.duel_ending.connect(_on_duel_ending)
	var setup: DuelSetup = DuelGate.pending if DuelGate.pending != null else fallback_squad
	DuelGate.pending = null
	if not setup.back_scene.is_empty():
		game_scene = setup.back_scene
	# La musica della partita, con lo strato dell'élite acceso.
	_sounds.start_run_music()
	# Tutti gli strati, come alla fine della partita.
	_sounds.on_run_clock_changed(FINAL_SECONDS, FINAL_SECONDS)
	_sounds.on_elite_spawned(0, null, Vector2.ZERO)
	_duel.start(setup)


func _on_turn_changed(_side: int, round_number: int) -> void:
	_round = round_number


func _on_duel_ending(won: bool) -> void:
	_over = true
	PlaytestLog.save_duel_result(won, _round)


func _back_to_game() -> void:
	# Lasciato a metà: il registro lo dice, altrimenti la partita resterebbe
	# ferma a "arrivato al boss" senza esito.
	if not _over:
		_over = true
		PlaytestLog.save_duel_result(false, _round, false)
	get_tree().change_scene_to_file(game_scene)
