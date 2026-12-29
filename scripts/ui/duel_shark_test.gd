extends "res://scripts/ui/duel_moth_test.gd"
## Prova dello squalo nel duello (docs/nuovo_sistema/gli_altri_mostri.md e firme.md):
## scenes/tests/test_duel_shark.tscn. Le tacche di pressione, Pile Driver e Full Throttle, le
## tre passive, e che la carta prometta quello che succede. Sistema vero, senza scena.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const SHARK: String = "squalo"
const DRIVER: String = "signatures/pile_driver"
const THROTTLE: String = "signatures/full_throttle"
const WAVE: String = "water/rogue_wave"
const OPENER: String = "metal/can_opener"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Pressione", _check_pressure)
	_group("Pile Driver", _check_driver)
	_group("Full Throttle", _check_throttle)
	_group("In difesa", _check_shielding)
	_group("Stesso tubo", _check_pipe)
	_group("Testardo", _check_stubborn)
	_group("Sull'incudine", _check_anvil)
	print("Lo squalo nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Lo squalo con Pile Driver (1), Full Throttle (2), Rogue Wave (3) e Can Opener (4); accanto il
# furetto con una mossa che logora (1) e la medusa con una d'Acqua (1). Senza incastri, classi,
# reazioni.
func _shark(effect: Effect = Effect.NONE, pressure: int = 0, types: Array[TypeData] = []) -> void:
	var moves: Array = [DRIVER, THROTTLE, WAVE, OPENER].map(func(name: String) -> TechniqueData: return load("res://data/moves/%s.tres" % name))
	_play([_with(SHARK, effect, moves), _plain(FURETTO, [_role(DuelMoveData.Role.PREPARE, "logorato")]), _plain("medusa_ciclope", [load("res://data/moves/water/ripple.tres")])], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = true
		config.class_rules = false
		config.interlocks = null, types)
	_duel.chart = _duel.chart.duplicate() as TypeChart
	_duel.chart.reactions = []
	_duel._moves.lines.gain(0, pressure)


func _pressure() -> int:
	return _duel._moves.lines.value(0)


func _promised(who: int, choice: int) -> int:
	_duel.on_fighter_picked(who)
	_duel._offer()
	return (_last("choices_offered") as Array)[4][choice]


func _check_pressure() -> void:
	_shark()
	_same(_pressure(), 0, "si comincia senza pressione")
	_pass_round()
	_same(_pressure(), 1, "una tacca a ogni giro")
	_check(_note(0, 3).contains("+2 pressione"), "la carta di una mossa d'Acqua lo dice (%s)" % _note(0, 3))
	_use(0, 3)
	_same(_pressure(), 3, "una sua mossa d'Acqua ne dà due")
	_shark()
	var plain: int = _use(0, 4)
	_shark(Effect.NONE, 4)
	_check(_note(0, 4).contains("spende 2 pressione: +30%"), "Can Opener ne spende metà, e la carta lo dice (%s)" % _note(0, 4))
	var told: int = _promised(0, 4)
	var pressed: int = _use(0, 4)
	_same([_pressure(), pressed], [2, told], "fa quello che promette, e ne restano due")
	_check(absf(pressed - plain * 1.3) <= 1.0, "il 15%% in più per tacca spesa (%d e %d)" % [plain, pressed])
	_shark(Effect.NONE, 4)
	_check(not _note(0, 0).contains("spende"), "la Testata non ne spende (%s)" % _note(0, 0))
	_use(0, 0)
	_same(_pressure(), 4, "e resta com'era")


func _check_driver() -> void:
	_shark(Effect.NONE, 5)
	_check(_note(0, 1).contains("preparata spende 5 pressione: +125%"), "non preparata dice cosa farebbe (%s)" % _note(0, 1))
	_use(0, 1)
	_same([_pressure(), _boss_states().has(S.ARMOR_BROKEN)], [5, true], "non preparata rompe l'armatura, e la pressione resta")
	var hits: PackedInt32Array = []
	for pressure: int in [0, 5]:
		_shark(Effect.NONE, pressure)
		_use(1, 1)
		var told: int = _promised(0, 1)
		hits.append(_use(0, 1))
		_same([hits[-1], _pressure()], [told, 0], "con %d tacche: quello che promette, e le spende tutte" % pressure)
	_check(absf(hits[1] / float(hits[0]) - 2.25) < 0.05, "a cinque tacche fa due volte e un quarto (%s)" % [hits])
	_pass_round()
	_check(not _duel.is_tired(0), "al giro dopo non si riposa")
	_one_attack(null, 1, 10)
	_wait_help(0, 1)
	var rows: Array[DuelInterventions.Row] = _duel._help.rows(0)
	_same(rows.filter(func(row: DuelInterventions.Row) -> bool: return row.title == "Pile Driver")[0].usable, false, "non si usa in difesa")


func _check_throttle() -> void:
	_shark(Effect.NONE, 5)
	var stagger: int = _duel._stagger
	_check(_note(0, 2).contains("+5 pressione"), "la carta lo dice (%s)" % _note(0, 2))
	_use(0, 2)
	_same([_pressure(), _duel._moves.lines.maximum(0), _boss_states().has(S.SLOW), _duel._stagger - stagger], [10, 10, true, 1], "dieci tacche, boss rallentato e un passo più vicino alla caduta")
	_pass_round()
	_same([_pressure(), _duel._moves.lines.maximum(0)], [10, 10], "al giro dopo sono ancora dieci")
	_use(1, 1)
	_check(_note(0, 1).contains("spende 10 pressione: +250%"), "Pile Driver le spende tutte (%s)" % _note(0, 1))
	var told: int = _promised(0, 1)
	var lost: int = _use(0, 1)
	_same([lost, _pressure(), _duel._moves.lines.maximum(0)], [told, 0, 5], "fa quello che promette, e il massimo torna cinque")
	# Anche una mossa di Metallo qualunque le spende tutte.
	_shark(Effect.NONE, 5)
	_use(0, 2)
	_pass_round()
	_check(_note(0, 4).contains("spende 10 pressione: +150%"), "anche Can Opener (%s)" % _note(0, 4))
	_use(0, 4)
	_same([_pressure(), _duel._moves.lines.maximum(0)], [0, 5], "e il massimo torna cinque")
	# Se non le usa entro il giro dopo, quelle in più si perdono.
	_shark(Effect.NONE, 5)
	_use(0, 2)
	_pass_round()
	_pass_round()
	_same([_pressure(), _duel._moves.lines.maximum(0)], [5, 5], "finito il giro dopo, quelle in più si perdono")


func _check_shielding() -> void:
	_shark(Effect.NONE, 1)
	_one_attack(null, 1, 40)
	_wait_help(0, 2)
	var text: Array[DuelInterventions.Row] = _duel._help.rows(0).filter(func(row: DuelInterventions.Row) -> bool: return row.title == "Full Throttle")
	_check(text[0].usable and text[0].text.contains("pressione"), "Full Throttle in difesa: la carta (%s)" % text[0].text)
	var life: float = _duel._life[1]
	var held: int = _pressure()
	_duel.on_action_chosen(0)
	_until_free()
	var whole: float = life - _duel._life[1]
	_shark(Effect.NONE, 1)
	_one_attack(null, 1, 40)
	_wait_help(0, 2)
	life = _duel._life[1]
	_step_in(2)
	var less: float = life - _duel._life[1]
	_check(absf(less / whole - 0.4) < 0.03, "porta via il bersaglio: prende meno della metà (%.0f invece di %.0f)" % [less, whole])
	_same(_pressure() - held, 2, "e la pressione sale di una, più quella del giro")


# Va avanti finché tocca di nuovo al giocatore.
func _until_free() -> void:
	for k: int in 6000:
		if _duel._state == State.CHOOSING:
			return
		_duel.advance(STEP)


func _check_pipe() -> void:
	for on: bool in [false, true]:
		_shark(Effect.SAME_PIPE if on else Effect.NONE)
		_use(2, 1)
		_same([_pressure(), _worked(Effect.SAME_PIPE)], [int(on), int(on)], "la mossa d'Acqua della medusa gli dà una tacca" if on else "senza la passiva no")


func _check_stubborn() -> void:
	for on: bool in [false, true]:
		_shark(Effect.HARD_HEADED if on else Effect.NONE, 0, [_resists(load("res://data/types/water.tres"))])
		var hits: PackedInt32Array = []
		var told: PackedInt32Array = []
		for k: int in 3:
			_duel._moves.lines.spend(0, _pressure())
			_check(_said(0, 3).contains("non resiste più") == (on and k == 1), "carta, mossa %d: %s" % [k + 1, _said(0, 3)])
			told.append(_promised(0, 3))
			hits.append(_use(0, 3))
			_pass_round()
		_same(hits, told, "fa sempre quello che promette")
		_check((hits[1] > hits[0] * 1.3) == on and hits[2] == hits[1], "dalla seconda il boss non resiste più, fino alla fine (%s)" % [hits] if on else "senza la passiva resiste sempre (%s)" % [hits])


# Un elemento che resiste a element.
func _resists(element: TypeData) -> TypeData:
	for name: String in ["fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption"]:
		var kind: TypeData = load("res://data/types/%s.tres" % name)
		if (load("res://data/types/chart.tres") as TypeChart).is_resisted(element, [kind] as Array[TypeData]):
			return kind
	return null


func _check_anvil() -> void:
	for case: Array in [[true, 5, true, 1], [true, 4, true, 0], [true, 5, false, 0], [false, 5, true, 0]]:
		_shark(Effect.ANVIL if case[0] else Effect.NONE, case[1])
		if case[2]:
			_boss_states().apply(S.SLOW, 2)
		var stagger: int = _duel._stagger
		_check(_said(0, 4).contains("avvicina alla caduta") == (case[3] == 1), "la carta: %s" % _said(0, 4))
		_use(0, 4)
		_same(_duel._stagger - stagger, case[3], "%s, pressione %d, boss %s" % ["Sull'incudine" if case[0] else "senza passiva", case[1], "rallentato" if case[2] else "libero"])
