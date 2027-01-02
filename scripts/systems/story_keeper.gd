class_name StoryKeeper
extends Node
## Segna le tappe della partita ascoltando i segnali degli altri sistemi, e a partita finita dà il
## racconto a EndScreen. Se si va al duello col boss lo lascia in pending, come fa DuelGate con la
## squadra: la scena del duello lo prende, lo finisce e lo mostra lì.
## Quello che c'è solo nella brughiera arriva da ZonesStory.

## La partita è finita, e chi doveva cadere è caduto: ecco com'è andata.
signal story_told(story: RunStory)

## Un'evoluzione entro tanti secondi dal suo patto è chi arriva già cresciuto: fa parte del patto.
const SAME_MOMENT: float = 4.0

static var pending: RunStory

## Quanto si aspetta a raccontare: perché si veda cadere il domatore, o l'ultimo mostro.
@export var fall_seconds: float = 0.0
@export var squad_down_seconds: float = 0.0
## Se un élite battuto è una tappa (nella brughiera no: lì ci sono le roccaforti).
@export var tells_elites: bool = true
## Se ripartendo si tiene solo il primo mostro (la squadra della brughiera è offerta).
@export var keeps_first_only: bool = false
## Se chi perde qui torna nella partita dopo, corrotto (la brughiera: LastNight).
@export var comes_back: bool = false

var _story: RunStory = RunStory.new()
var _clock: float = 0.0
var _monsters: Array[MonsterData] = []
var _stages: PackedInt32Array = PackedInt32Array()
var _levels: PackedInt32Array = PackedInt32Array()
var _field: PackedInt32Array = PackedInt32Array()
var _reserve: PackedInt32Array = PackedInt32Array()
var _over: bool = false


## Da collegare al segnale squad_chosen della schermata di scelta.
func on_squad_chosen(monsters: Array[MonsterData]) -> void:
	var names: PackedStringArray = PackedStringArray()
	for data: MonsterData in monsters:
		names.append(data.name_at(0))
	if monsters.is_empty():
		return
	_monsters = monsters.duplicate()
	_story.add(RunStory.Step.of(RunStory.Genre.START, 0.0, "Parti con %s" % RunStory.listed(names), monsters[0].sprite_at(0)))
	if keeps_first_only:
		_story.again_text = "Riparti con %s" % names[0]


## Da collegare ai segnali della scelta con lo stesso nome.
func on_class_chosen(data: ClassData) -> void:
	_story.tamer_class = data


func on_look_chosen(look: TamerLook) -> void:
	_story.look = look


## Da collegare al segnale run_clock_changed della partita.
func on_run_clock_changed(elapsed: float, _duration: float) -> void:
	_clock = elapsed


## Da collegare ai segnali della Squadra con lo stesso nome.
func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages.duplicate()


func on_monster_replaced(monster: int, data: MonsterData, _level: int, _passive: PassiveData) -> void:
	if monster >= _monsters.size():
		_monsters.resize(monster + 1)
	_monsters[monster] = data


## Da collegare al segnale level_changed dei Livelli dei mostri.
func on_level_changed(monster: int, level: int, _xp: float, _needed: float) -> void:
	if monster < 0:
		return
	if _levels.size() <= monster:
		_levels.resize(monster + 1)
	_levels[monster] = level


## Da collegare al segnale field_changed della riserva.
func on_field_changed(field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_field = field.duplicate()
	_reserve = reserve.duplicate()


## Da collegare al segnale pact_accepted del patto, dopo la Squadra (che allora sa già chi è arrivato).
func on_pact_accepted(_elite_id: int, kind: EnemyData, _offer: PactOfferData, slot: int) -> void:
	if _over or kind == null or kind.monster == null:
		return
	var step: RunStory.Step = RunStory.Step.of(RunStory.Genre.PACT, _clock, "Patto con %s" % kind.monster.name_at(0), kind.monster.sprite_at(0))
	step.monster = slot
	_story.add(step)


## Da collegare al segnale line_kept della collezione: una linea nuova, che resta anche se poi si perde.
func on_line_kept(monster: MonsterData) -> void:
	if not _over:
		_story.kept.append(monster)


## Da collegare al segnale evolved dell'evoluzione.
func on_evolved(monster: int, stage: int, old_name: String, new_name: String, _how: String) -> void:
	if _over:
		return
	for step: RunStory.Step in _story.steps:
		if step.genre == RunStory.Genre.PACT and step.monster == monster and _clock - step.seconds < SAME_MOMENT:
			step.text = "Patto con %s" % new_name
			step.picture = _sprite_of(monster)
			return
	var grown: RunStory.Step = RunStory.Step.of(RunStory.Genre.EVOLUTION, _clock, "%s diventa %s" % [old_name, new_name], _sprite_of(monster))
	grown.monster = monster
	grown.bonus = 0.3 * (stage - 1)
	_story.add(grown)


## Da collegare al segnale elite_defeated dell'orda.
func on_elite_defeated(_id: int, _position: Vector2, kind: EnemyData, _source: int, _seconds: float) -> void:
	if _over:
		return
	_story.elites += 1
	if tells_elites and kind != null:
		var stage: StageData = kind.stage_data()
		_story.add(RunStory.Step.of(RunStory.Genre.ELITE, _clock, "Élite battuto: %s" % (stage.display_name if stage != null else kind.display_name), stage.sprite if stage != null else null))


## Da collegare ai segnali enemies_defeated e best_hit_changed dell'orda.
func on_enemies_defeated(total: int) -> void:
	_story.defeated = total


func on_best_hit_changed(amount: float, source: int) -> void:
	_story.hit(amount, _name_of(source))


## Da collegare al segnale all_knocked_out di MonsterHealth.
func on_all_monsters_knocked_out() -> void:
	_story.squad_down = true


## Le tappe della brughiera, dove si è adesso ("alla Torbiera") e le roccaforti. Da collegare ai
## segnali di ZonesStory.
func on_step_told(step: RunStory.Step) -> void:
	if not _over:
		step.seconds = _clock
		_story.add(step)


func on_place_changed(where: String) -> void:
	if not _over:
		_story.fell_at = where


func on_art_told(art: ZonesMapArt) -> void:
	_story.art = art


func on_strongholds_changed(freed: int, total: int) -> void:
	_story.freed = freed
	_story.strongholds = total


## Da collegare al segnale boss_requested della partita: il racconto continua nel duello.
func on_boss_requested(elapsed: float) -> void:
	_close(elapsed)
	pending = _story


## Da collegare al segnale run_ended della partita.
func on_run_ended(survived: bool, elapsed: float) -> void:
	pending = null
	_close(elapsed)
	_story.won = survived
	if _story.comes_back:
		LastNight.settle(_story)
	var wait: float = 0.0 if survived else squad_down_seconds if _story.squad_down else fall_seconds
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
	story_told.emit(_story)


## Il racconto fin qui.
func story() -> RunStory:
	return _story


func _close(elapsed: float) -> void:
	_over = true
	_story.seconds = elapsed
	_story.squad.clear()
	_story.fielded = 0
	_story.comes_back = comes_back and LastNight.counts(self)
	var team: PackedInt32Array = _field + _reserve
	for monster: int in team if not team.is_empty() else PackedInt32Array(range(_monsters.size())):
		if monster < 0 or monster >= _monsters.size() or _monsters[monster] == null:
			continue
		var member: RunStory.Member = RunStory.Member.new()
		member.monster = _monsters[monster]
		member.stage = _stage_of(monster)
		member.level = _levels[monster] if monster < _levels.size() else 1
		_story.squad.append(member)
		_story.fielded += 1 if _field.is_empty() or _field.has(monster) else 0


func _stage_of(monster: int) -> int:
	return _stages[monster] if monster >= 0 and monster < _stages.size() else 0


func _name_of(monster: int) -> String:
	return _monsters[monster].name_at(_stage_of(monster)) if monster >= 0 and monster < _monsters.size() and _monsters[monster] != null else ""


func _sprite_of(monster: int) -> Texture2D:
	return _monsters[monster].sprite_at(_stage_of(monster)) if monster >= 0 and monster < _monsters.size() and _monsters[monster] != null else null
