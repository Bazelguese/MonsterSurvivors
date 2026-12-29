extends "res://scripts/ui/duel_moth_test.gd"
## Prova del coniglio nel duello (docs/nuovo_sistema/gli_altri_mostri.md e firme.md):
## scenes/tests/test_duel_rabbit.tscn. I denti, Peekaboo, Last Laugh, le tre passive, e che la
## carta prometta quello che succede. Sistema vero, senza scena.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const RABBIT: String = "coniglio"
const NAMES: PackedStringArray = ["signatures/peekaboo", "signatures/last_laugh", "nature/spore_burst", "corruption/miasma", "common/assalto", "common/riparo"]
const PEEK: int = 1
const LAUGH: int = 2
const SPORES: int = 3
const FUMES: int = 4
const RUSH: int = 5
const COVER: int = 6


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Denti", _check_teeth)
	_group("Peekaboo", _check_peek)
	_group("Last Laugh", _check_laugh)
	_group("Una faccia sola", _check_face)
	_group("Contagioso", _check_spread)
	_group("Anch'io", _check_mimic)
	print("Il coniglio nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Il coniglio con le sue mosse; accanto il furetto e la medusa con Assalto (1) e Riparo (2). Senza
# incastri, classi, reazioni.
func _rabbit(effect: Effect = Effect.NONE, teeth: int = 0) -> void:
	var moves: Array = Array(NAMES).map(_file)
	var mates: Array = ["common/assalto", "common/riparo"].map(_file)
	_play([_with(RABBIT, effect, moves), _plain(FURETTO, mates), _plain("medusa_ciclope", mates)], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = true
		config.class_rules = false
		config.interlocks = null)
	_duel.chart = _duel.chart.duplicate() as TypeChart
	_duel.chart.reactions = []
	_duel._moves.lines.gain(0, teeth)


func _file(name: String) -> TechniqueData:
	return load("res://data/moves/%s.tres" % name)


func _teeth() -> int:
	return _duel._moves.lines.value(0)


func _promised(who: int, choice: int) -> int:
	_duel.on_fighter_picked(who)
	_duel._offer()
	return (_last("choices_offered") as Array)[4][choice]


func _until_free() -> void:
	for k: int in 6000:
		if _duel._state == State.CHOOSING:
			return
		_duel.advance(STEP)


func _check_teeth() -> void:
	_rabbit()
	_same(_teeth(), 0, "si comincia a bocca chiusa")
	_one_attack(null, 1, 10)
	_wait_help(0, 1)
	_duel.on_action_chosen(0)
	_until_free()
	_same(_teeth(), 1, "un dente a ogni giro")
	_wait_help(0, 0)
	_duel.on_action_chosen(0)
	_until_free()
	_same(_teeth(), 3, "due se il boss ha colpito il domatore")
	for pair: Array in [[SPORES, 0.7], [FUMES, 1.5]]:
		var hits: PackedInt32Array = []
		for teeth: int in [0, 5]:
			_rabbit(Effect.NONE, teeth)
			var told: int = _promised(0, pair[0])
			hits.append(_use(0, pair[0]))
			_same(hits[-1], told, "%s con %d denti: quello che promette" % [_file(NAMES[pair[0] - 1]).display_name, teeth])
		_check(absf(hits[1] / float(hits[0]) - pair[1]) < 0.07, "a sorriso pieno: x%.1f (%s)" % [pair[1], hits])


func _check_peek() -> void:
	for teeth: int in [0, 3]:
		_rabbit(Effect.NONE, teeth)
		var lasts: int = 2 + teeth
		_check(_note(0, PEEK).contains("turni del boss: %d" % lasts), "la carta dice quanto dura (%s)" % _note(0, PEEK))
		var lost: int = _use(0, PEEK)
		_same([lost, _teeth(), _boss_states().has(S.WEAKENED)], [0, 0, true], "niente danno, il sorriso si chiude, il boss è indebolito")
		var rounds: int = 0
		while _boss_states().has(S.WEAKENED) and rounds < 9:
			rounds += 1
			_pass_round()
		_same(rounds, lasts, "con %d denti dura %d turni del boss" % [teeth, lasts])
	# In difesa: un terzo in meno, e meno ancora per ogni dente.
	var takes: PackedFloat32Array = []
	for teeth: int in [-1, 0, 5]:
		_rabbit(Effect.NONE, maxi(teeth, 0))
		_one_attack(null, 1, 60)
		_wait_help(0, 2)
		var life: float = _duel._life[1]
		if teeth < 0:
			_duel.on_action_chosen(0)
			_until_free()
		else:
			_step_in(PEEK)
			_check(_teeth() <= 1, "in difesa il sorriso si chiude (%d)" % _teeth())
		takes.append(life - _duel._life[1])
	_check(absf(takes[1] / takes[0] - 0.67) < 0.03 and absf(takes[2] / takes[0] - 0.17) < 0.04, "in difesa: −33%%, e −10%% per dente (%s)" % [takes])


func _check_laugh() -> void:
	_rabbit(Effect.NONE, 1)
	_same(_use(0, LAUGH), 0, "al lancio non ferisce")
	_same(_teeth(), 5, "il sorriso si apre del tutto")
	_one_attack(null, 2, 10)
	var pricks: Array = []
	_duel.boss_state_damage.connect(func(title: String, damage: int) -> void:
		if title == "Last Laugh":
			pricks.append(damage))
	for round: int in 3:
		_wait_help(0, 1)
		_duel.on_action_chosen(0)
		_until_free()
		_same(pricks.size(), mini(round + 1, 2), "turno %d del boss: %s" % [round + 1, "lo punge una volta" if round < 2 else "ha finito"])
		if round < 2:
			_check(pricks[round] > 0 and _boss_states().has(S.CORRUPTED), "e lo lascia corrotto (%s)" % [pricks])
	_rabbit()
	_use(0, LAUGH)
	_same((_duel._rest.get(Vector2i(0, LAUGH), 0) as int) > _duel._round, true, "poi riposa un giro")
	_one_attack(null, 1, 10)
	_wait_help(0, 1)
	_same(_duel._help.rows(0).filter(func(row: DuelInterventions.Row) -> bool: return row.title == "Last Laugh")[0].usable, false, "non si usa in difesa")


func _faces(who: int = 0) -> Array:
	return [SPORES, FUMES, RUSH].map(func(choice: int) -> String: return _duel._choice_element(_duel._setup.fighters[who], choice).display_name)


func _check_face() -> void:
	_rabbit(Effect.NONE, 5)
	_same([_faces()[0], _faces()[1]], ["Natura", "Corruzione"], "senza la passiva ognuna ha il suo elemento")
	_rabbit(Effect.ONE_FACE, 2)
	_same(_faces(), ["Natura", "Natura", "Natura"], "fino a due denti tutte di Natura")
	_duel._moves.lines.gain(0, 1)
	_same(_faces(), ["Corruzione", "Corruzione", "Corruzione"], "da tre tutte di Corruzione")
	_same([_duel._choice_element(_duel._setup.fighters[0], PEEK).display_name, _duel._choice_element(_duel._setup.fighters[0], LAUGH).display_name], ["Natura", "Corruzione"], "le firme no")
	var told: int = _promised(0, SPORES)
	_same([_use(0, SPORES), _boss_states().has(S.CORRUPTED), _boss_states().has(S.WEAKENED)], [told, true, false], "le spore fanno quello che promettono, e corrompono")
	_same(_duel._mark.display_name, "Corruzione", "e lasciano quel segno")
	_pass_round()
	_use(0, PEEK)
	_same(_faces(), ["Natura", "Natura", "Natura"], "chiuso il sorriso si torna alla Natura")


func _check_spread() -> void:
	for on: bool in [false, true]:
		_rabbit(Effect.CONTAGIOUS if on else Effect.NONE)
		_use(0, SPORES)
		_duel._mark = null
		_check(_boss_states().has(S.WEAKENED), "il boss è indebolito, senza segni")
		_pass_round()
		_pass_round()
		_same([_boss_states().has(S.WEAKENED), _duel._mark.display_name if _duel._mark != null else ""], [false, "Natura" if on else ""], "finito lo stato resta il segno" if on else "senza la passiva non resta niente")
	_rabbit(Effect.CONTAGIOUS)
	_boss_states().apply(S.BURN, 1)
	_boss_states().consume(S.BURN)
	_pass_round()
	_same(_duel._mark, null, "lo stato di un altro no")


func _check_mimic() -> void:
	for on: bool in [false, true]:
		_rabbit(Effect.ME_TOO if on else Effect.NONE)
		var alone: int = _promised(0, RUSH)
		var told: int = _promised(1, 1)
		var actions: int = _duel._actions_left
		_same(_use(1, 1), told + (alone if on else 0), "il furetto fa Assalto, e il coniglio anche" if on else "senza la passiva uno solo")
		_same([actions - _duel._actions_left, _duel._can_act(0), _duel._can_act(1)], [1, true, false], "costa un'azione sola, e il coniglio può ancora agire")
		if on:
			told = _promised(2, 1)
			_same(_use(2, 1), told, "una volta per giro")
	_rabbit(Effect.ME_TOO)
	var before: float = _duel._help.soak[3]
	_duel.on_fighter_picked(1)
	_duel._offer()
	_duel.on_action_chosen(2)
	_duel.on_support_target_chosen(3)
	for k: int in 2000:
		if _duel._state == State.CHOOSING and _duel._acted[1] == 1:
			break
		_duel.advance(STEP)
	_check(_duel._help.soak[3] > before and _worked(Effect.ME_TOO) == 1, "vale anche per Riparo, sullo stesso compagno (%s)" % [_duel._help.soak])
