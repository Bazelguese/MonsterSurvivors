extends Node3D
## Il duello col boss alla fine della partita (docs/PIANO_BOSS.md, passo D5):
## scenes/boss_duel_run.tscn. Prende la "fotografia" della squadra lasciata da
## DuelGate, fa partire il duello e la musica, scrive l'esito nel registro di
## playtest. Finito il duello, il racconto della partita (StoryKeeper) si completa e lo mostra
## EndScreen; R (o Esc) riporta al gioco.

## La squadra usata se la scena viene aperta da sola, senza una partita prima.
@export var fallback_squad: DuelSetup
@export_file("*.tscn") var game_scene: String = "res://scenes/moor.tscn"
@export_file("*.tscn") var title_scene: String = "res://scenes/title.tscn"

@onready var _duel: DuelSystem = $BossDuel/DuelSystem
@onready var _hud: DuelHud = $BossDuel/Ui/DuelHud
@onready var _sounds: SoundSystem = $BossDuel/Sounds
@onready var _end: EndScreen = $EndScreen

## Un tempo di partita oltre l'ultimo strato della musica: li accende tutti.
const FINAL_SECONDS: float = 100000.0

var _round: int = 1
## Il duello è arrivato alla fine (vittoria o sconfitta).
var _over: bool = false
## Il racconto della partita (null = la scena è aperta da sola: si scrive solo com'è finita).
var _story: RunStory
var _setup: DuelSetup
var _stages: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	_hud.restart_requested.connect(_back_to_game)
	_hud.exit_requested.connect(_back_to_game)
	_duel.turn_changed.connect(_on_turn_changed)
	# Deciso è deciso: anche se esce durante la scena finale.
	_duel.duel_ending.connect(_on_duel_ending)
	var setup: DuelSetup = DuelGate.pending if DuelGate.pending != null else fallback_squad
	_follow(setup)
	DuelGate.pending = null
	StoryKeeper.pending = null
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
	if _story != null and _story.comes_back:
		_story.won = won
		LastNight.settle(_story)


func _back_to_game() -> void:
	# Lasciato a metà: il registro lo dice, altrimenti la partita resterebbe
	# ferma a "arrivato al boss" senza esito.
	if not _over:
		_over = true
		PlaytestLog.save_duel_result(false, _round, false)
	LoadingScreen.travel(self, game_scene)


# --- Il racconto della partita -------------------------------------------------------------

# Da qui il colpo più grosso può essere uno del duello.
func _follow(setup: DuelSetup) -> void:
	_story = StoryKeeper.pending
	_setup = setup
	_hud.tells_end = _story == null
	if _story == null:
		return
	for fighter: DuelFighter in setup.fighters:
		_stages.append(fighter.stage - 1)
	_duel.duel_started.connect(func(_told: DuelSetup, boss: BossData) -> void:
		_story.boss_name = boss.title()
		_story.boss_inside = boss.title_inside())
	_duel.fighter_stage_changed.connect(func(fighter: int, stage: int) -> void: _stages[fighter] = stage - 1)
	_duel.action_resolved.connect(func(fighter: int, _choice: int, _element: TypeData, damage: int, _matchup: int) -> void: _hit(fighter, damage))
	_duel.counter_resolved.connect(func(fighter: int, _element: TypeData, damage: int, _matchup: int) -> void: _hit(fighter, damage))
	_duel.intervention_struck.connect(func(fighter: int, _choice: int, _element: TypeData, damage: int, _matchup: int) -> void: _hit(fighter, damage))
	_duel.duel_ended.connect(_on_duel_ended)


func _hit(fighter: int, damage: int) -> void:
	if fighter >= 0 and fighter < _stages.size():
		_story.hit(damage, _setup.fighters[fighter].monster.name_at(_stages[fighter]))


# La scena del boss è finita: il cielo cambia.
func _on_duel_ended(won: bool) -> void:
	_story.won = won
	_story.duel_rounds = _round
	var lair: ZonesMapArt = _story.art
	var step: RunStory.Step = RunStory.Step.of(RunStory.Genre.BOSS, _story.seconds, "%s %s" % [_story.boss_name, "cade" if won else "ti ferma"], lair.lair)
	step.is_place = true
	step.foot = Vector2(lair.lair_middle.x, lair.lair_middle.y) / lair.lair.get_size()
	_story.add(step)
	await get_tree().create_timer(_end.config.duel_rest).timeout
	_end.on_story_told(_story)


## Da collegare ai segnali di EndScreen.
func on_again_wanted() -> void:
	_back_to_game()


func on_change_wanted() -> void:
	SquadSelect.ask_next()
	_back_to_game()


func on_title_wanted() -> void:
	SquadSelect.ask_next()
	ZonesSquadSelect.leave_trial()
	LoadingScreen.travel(self, title_scene)
