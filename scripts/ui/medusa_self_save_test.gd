extends CanvasLayer
## Prova del passo V6 della vita dei mostri: la medusa che salva sé stessa.
## Squadra: il colibrì (slot 0) e la medusa (slot 1), come nella prova della
## medusa immortale; in più MonsterHealth, collegato come in main.tscn. I colpi
## li dà la prova a MonsterHealth (al posto degli élite) e il tempo del KO lo
## fa passare lei (MonsterHealth.advance). Controlla:
## 1. prima dello stadio 3 la medusa va a terra come gli altri;
## 2. allo stadio 3, in piedi, è pronta: a 0 HP non va a terra, torna polipo
##    (stadio 1) con la vita piena, ricresce come quando salva il domatore,
##    non conta per l'obiettivo di Ebb Tide; il potere è consumato;
## 3. a terra non salva il domatore: il colpo che lo uccide lo uccide.
## Opzioni dopo "--":
##   --quit-at-end   si chiude dopo i controlli (codice 1 se qualcosa non va)

const MEDUSA: int = 1
const FIRE: TypeData = preload("res://data/types/fire.tres")
const BIG_HIT: float = 100000.0
const RIPPLE: TechniqueData = preload("res://data/moves/water/ripple.tres")
const WATER_JET: TechniqueData = preload("res://data/moves/water/water_jet.tres")

@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var tamer: Tamer
@export var evolution: EvolutionSystem
@export var moves: MovesSystem
@export var health: MonsterHealth

var _checks: int = 0
var _failed: int = 0
var _self_saved: Array = []
var _tamer_saved: Array = []
var _goals: int = 0
var _died: int = 0


func _ready() -> void:
	health.set_process(false)
	squad.self_saved.connect(func(monster: int, stage: int, regrowth: float) -> void: _self_saved.append([monster, stage, regrowth]))
	squad.tamer_saved.connect(func(monster: int, stage: int, regrowth: float) -> void: _tamer_saved.append([monster, stage, regrowth]))
	moves.goal_reached.connect(func(_monster: int, _entry: MoveEntry) -> void: _goals += 1)
	tamer.died.connect(func() -> void: _died += 1)
	squad.set_start_moves(MEDUSA, [RIPPLE, WATER_JET] as Array[TechniqueData])
	squad.on_squad_chosen(squad_members)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print(("[ok] " if ok else "[NO] ") + what)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _run() -> void:
	await _frames(5)
	# 1. Stadio 1: va a terra come gli altri.
	_check(squad.rescuing_monster() == -1, "allo stadio 1 la medusa non è pronta a salvare nessuno")
	health.on_monster_struck(MEDUSA, BIG_HIT, FIRE, true)
	_check(health.is_down(MEDUSA) and _self_saved.is_empty(), "allo stadio 1 un colpo enorme la manda a terra")
	health.advance(10.1)
	_check(not health.is_down(MEDUSA), "dopo 10 secondi si rialza")
	# 2. Stadio 3: salva sé stessa.
	squad.set_stage(MEDUSA, 2)
	await _frames(2)
	_check(squad.rescuing_monster() == MEDUSA, "allo stadio 3, in piedi, è pronta (Ciclomeda)")
	var max_stage_three: float = health.max_life_of(MEDUSA)
	health.on_monster_struck(MEDUSA, BIG_HIT, FIRE, true)
	await _frames(2)
	_check(not health.is_down(MEDUSA), "a 0 HP non va a terra")
	_check(_self_saved.size() == 1 and _self_saved[0][0] == MEDUSA and squad._stage[MEDUSA] == 0, "torna polipo: stadio 1")
	_check(is_equal_approx(health.life_of(MEDUSA), health.max_life_of(MEDUSA)) and health.max_life_of(MEDUSA) < max_stage_three, "con la vita piena del polipo (%.0f; da Ciclomeda era %.0f)" % [health.life_of(MEDUSA), max_stage_three])
	var data: MonsterData = squad_members[MEDUSA]
	_check(is_equal_approx(evolution._regrowth[MEDUSA], data.regrowth_factor), "ricresce come quando salva il domatore (condizioni x%.2f)" % evolution._regrowth[MEDUSA])
	_check(_tamer_saved.is_empty() and _goals == 0, "non conta come \"tornare polipo per salvare il domatore\" (Ebb Tide)")
	_check(squad.rescuing_monster() == -1, "il potere è consumato: non è più pronta")
	health.on_monster_struck(MEDUSA, BIG_HIT, FIRE, true)
	_check(health.is_down(MEDUSA), "il colpo dopo la manda a terra")
	# 3. A terra non salva il domatore.
	squad.set_stage(MEDUSA, 2)
	await _frames(2)
	_check(squad.rescuing_monster() == -1, "a terra, anche allo stadio 3, non è pronta")
	tamer.take_damage(BIG_HIT)
	await _frames(2)
	_check(_died == 1 and _tamer_saved.is_empty(), "il colpo che uccide il domatore lo uccide: lei è a terra")
	var summary: String = "Medusa che salva sé stessa: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed]
	print(summary)
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)
