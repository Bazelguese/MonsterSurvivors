extends "res://scripts/ui/duel_swap_test.gd"
## Prova delle otto mosse a due scheletri nel duello (docs/nuovo_sistema/mosse_a_due_scheletri.md):
## scenes/tests/test_duel_mixed.tscn. Sistema vero, senza scena, coi mostri che le imparano.
## Le regole generali di una mossa (peso, danno, note) le prova test_duel_moves.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const S := TypeData.ElementState
const TORCH: String = "fire/pass_the_torch"
const LAMA: String = "metal/whetstone"
const HERD: String = "body/stampede"
const ROOT: String = "nature/taproot"
const BLEED: String = "corruption/bloodletting"
const WIRE: String = "lightning/live_wire"
const WAVE: String = "water/flotsam"
const RUN: String = "body/hit_and_run"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_group("Pass the Torch", _check_torch)
	_group("Whetstone", _check_whetstone)
	_group("Stampede", _check_stampede)
	_group("Taproot", _check_taproot)
	_group("Bloodletting", _check_bloodletting)
	_group("Live Wire", _check_live_wire)
	_group("Flotsam", _check_flotsam)
	_group("Hit and Run", _check_hit_and_run)
	_group("In difesa", _check_attack_only)
	_group("Da solo", _check_alone)
	print("Mosse a due scheletri nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Senza preparazioni, classi e reazioni: qui contano solo le mosse.
func _plain(config: DuelConfig) -> void:
	config.preparations = false
	config.class_rules = false
	config.element_states = true


func _duel_of(squad: Array, outside: Array = [], types: Array[TypeData] = []) -> void:
	_outside.assign(outside)
	_new_duel(squad, "stratega", types, 0.0, _plain)
	_duel.chart = _duel.chart.duplicate() as TypeChart
	_duel.chart.reactions = []
	_duel._focus = 100.0


func _states() -> DuelStates:
	return _duel._states


# Usa la voce choice del mostro who; target è il numero di chi aiuta (0 = nessuno). Dice il danno.
func _use(who: int, choice: int, target: int = 0) -> int:
	var before: int = _duel._boss_hp
	_duel.on_fighter_picked(who)
	_duel.on_action_chosen(choice)
	if _duel._state == State.TARGETING:
		_duel.on_support_target_chosen(target)
	_settle()
	return before - _duel._boss_hp


# Chi non ha agito passa, il boss gioca il suo turno, e si torna a scegliere.
func _round() -> void:
	if _turn() == DuelSystem.Side.PLAYER:
		_duel._acted.fill(1)
		_duel._actions_left = 0
		_duel._offer_or_pass()
	_next_round()
	_duel._focus = 100.0


# La nota della voce choice del mostro who, e se si può usare.
func _note(who: int, choice: int) -> Array:
	_duel.on_fighter_picked(who)
	if _duel._actor != who or _duel._state != State.CHOOSING:
		_duel._offer()
	_duel._offer()
	var offered: Array = _last("choices_offered")
	return [offered[8][choice], offered[6][choice], offered[4][choice]]


func _left() -> int:
	return _last("actions_changed")[0]


# --- I controlli ---

func _check_torch() -> void:
	_duel_of([_fighter(FURETTO, [TORCH, _strike(_fire)]), _fighter(TALPA, [_strike(_water)]), _fighter(LEMURE, [_strike(_water)])])
	_use(0, 1)
	_check(not _states().has(S.BURN), "chi passa la fiamma non fa bruciare il boss")
	_use(1, 0)
	_check(not _states().has(S.BURN), "un attacco base non la usa")
	_use(2, 1)
	_check(_states().count(S.BURN) == 1 and _duel._moves.torch == null, "la prossima mossa di un compagno lo fa bruciare, e la fiamma è spesa")
	_duel_of([_fighter(FURETTO, [TORCH]), _fighter(TALPA, [_strike(_water)])])
	_use(0, 1)
	_round()
	_use(0, 1)
	_check(not _states().has(S.BURN), "chi l'ha passata non può usarla da sé, nemmeno il giro dopo")
	_use(1, 1)
	_same(_states().count(S.BURN), 1, "due fiamme non si sommano: una sola bruciatura")


func _check_whetstone() -> void:
	var tough: Array[TypeData] = []
	for file: String in ["fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption"]:
		var types: Array[TypeData] = [load("res://data/types/%s.tres" % file)]
		if (load("res://data/types/chart.tres") as TypeChart).matchup(_fire, types) < 0:
			tough = types
	_duel_of([_fighter(TALPA, [LAMA]), _fighter(LEMURE, [_strike(_fire)]), _fighter(MEDUSA, [_strike(_fire)])], [], tough)
	var weak: int = _use(2, 1)
	_check(weak < 100, "il boss resiste al Fuoco: %d" % weak)
	_duel.on_fighter_picked(0)
	_duel.on_action_chosen(1)
	var usable: PackedByteArray = _last("support_targets_offered")[3]
	_check(_duel._state == State.TARGETING and usable[0] == 0 and usable[1] == 0 and usable[2] == 1, "si sceglie un compagno: non il domatore, non chi la usa")
	_duel.on_support_target_chosen(2)
	_settle()
	_check(_last("honed_changed") == [1, true], "chi si affila viene detto alla schermata")
	_same(_note(1, 1)[2], 100, "la voce scrive già il danno senza resistenza")
	_same(_use(1, 1), 100, "e la mossa lo fa")
	_check(_last("honed_changed") == [1, false], "poi non è più affilato")
	_duel_of([_fighter(TALPA, [LAMA]), _fighter(LEMURE, [_strike(_fire)])], [], tough)
	_use(0, 1, 2)
	_use(1, 0)
	_check(_duel._moves.honed[1] == 1, "un attacco base non lo consuma")
	_round()
	_same(_use(1, 1), 100, "e resta per il giro dopo")


func _check_stampede() -> void:
	_duel_of([_fighter(TALPA, [HERD]), _fighter(LEMURE, [HERD]), _fighter(MEDUSA, [_strike(_water)])])
	_use(0, 1)
	_same(_left(), 2, "col boss in piedi costa un'azione")
	_duel_of([_fighter(TALPA, [HERD]), _fighter(LEMURE, [HERD]), _fighter(MEDUSA, [_strike(_water)])])
	_duel._down = true
	_check(String(_note(0, 1)[0]).contains("l'azione torna"), "la voce lo dice (%s)" % _note(0, 1)[0])
	_use(0, 1)
	_same(_left(), 3, "col boss a terra l'azione torna")
	_check(not _duel._can_act(0), "ma quel mostro ha agito lo stesso")
	_use(1, 1)
	_same(_left(), 2, "una volta sola per caduta: la seconda costa")


func _check_taproot() -> void:
	_duel_of([_fighter(TALPA, [ROOT]), _fighter(LEMURE, ["metal/tripwire", "nature/bramble_patch"]), _fighter(MEDUSA)])
	_duel._life[2] = 40.0
	_use(0, 1)
	_same(_duel._life[2], 40.0, "senza niente in campo non cura")
	_duel_of([_fighter(TALPA, [ROOT]), _fighter(LEMURE, ["metal/tripwire"]), _fighter(MEDUSA, ["nature/bramble_patch"])])
	_duel._life[1] = 40.0
	_use(1, 1)
	_same(_duel._moves.distinct_things(), 1, "un filo è una cosa")
	var one: String = _note(0, 1)[0]
	_use(2, 1)
	var two: String = _note(0, 1)[0]
	_check(one != two and one.contains("5%") and two.contains("10%"), "la voce dice quanto cura adesso (%s / %s)" % [one, two])
	_use(0, 1)
	_same(_duel._life[1], 50.0, "con due cose diverse cura il 10% a chi sta peggio")


func _check_bloodletting() -> void:
	_duel_of([_fighter(TALPA, [BLEED]), _fighter(LEMURE)])
	_duel._tamer_hp = 50
	_use(0, 1)
	_same(_duel._tamer_hp, 50, "se il boss non è corrotto non cura")
	_duel_of([_fighter(TALPA, [BLEED]), _fighter(LEMURE)])
	_duel._tamer_hp = 50
	_states().apply(S.CORRUPTED)
	_check(String(_note(0, 1)[0]).contains("15%"), "la voce dice quanto (%s)" % _note(0, 1)[0])
	_use(0, 1)
	_check(_duel._tamer_hp == 65 and not _states().has(S.CORRUPTED), "se è corrotto smette, e il domatore recupera il 15%% (%d)" % _duel._tamer_hp)


func _check_live_wire() -> void:
	_duel_of([_fighter(TALPA, [WIRE]), _fighter(LEMURE), _fighter(MEDUSA)])
	_use(0, 1)
	_check(not _states().has(S.CHARGED) and _duel._moves.placed.size() == 1, "al lancio non carica: tende il filo")
	var times: int = 0
	for k: int in 3:
		_states().consume(S.CHARGED)
		_events.erase("trap_told")
		_round()
		times += _count("trap_told")
		_same(_count("trap_told"), 1 if k < 2 else 0, "turno %d del boss: %s" % [k + 1, "tocca il filo una volta" if k < 2 else "il filo non c'è più"])
	_same(times, 2, "due giri, una volta per turno")


func _check_flotsam() -> void:
	# Uno di troppo, che non agisce: così dopo l'onda il turno resta della squadra.
	var squad: Array = [_fighter(TALPA, [WAVE]), _fighter(LEMURE, ["metal/tripwire"]), _fighter(MEDUSA, ["nature/puffball"]), _fighter(LUMACA)]
	_actions = 4
	_duel_of(squad)
	var plain: int = _use(0, 1)
	_duel_of(squad)
	_use(1, 1)
	_use(2, 1)
	_same(_duel._moves.placed.size(), 2, "due trappole in campo")
	var all: int = _use(0, 1)
	_same(all - plain, 38, "scattano subito tutte e due: 30 il filo, 8 un fungo")
	_check(_duel._moves.placed.size() == 1 and _duel._moves.placed[0].count == 2, "il filo è speso, e dei tre funghi ne restano due")
	_check(_duel._moves.next_cut > 0.0, "quello che il fungo toglie a un attacco lo toglie al prossimo")
	_actions = 3


func _check_hit_and_run() -> void:
	# Con uno solo in riserva entra lui, senza chiedere.
	_duel_of([_fighter(TALPA, [RUN]), _fighter(LEMURE), _fighter(MEDUSA)], [_fighter(FURETTO)])
	var dealt: int = _use(0, 1)
	_check(dealt == 15 and _name(0) == FURETTO and _out_name(0) == TALPA, "colpisce (%d), esce ed entra il compagno" % dealt)
	_same(_left(), 2, "tutto con una sola azione")
	_check(_duel._can_act(0), "chi entra può agire")
	_same(_count("swap_incoming"), 1, "la scena del cambio è quella di sempre")
	_check(_row(Kind.SWAP).usable, "e l'ordine del domatore resta da usare")
	# Con due si sceglie, e si può tornare indietro senza pagare.
	_duel_of([_fighter(TALPA, [RUN]), _fighter(LEMURE), _fighter(MEDUSA)], [_fighter(FURETTO), _fighter(COLIBRI)])
	var focus: float = _duel._focus
	_duel.on_fighter_picked(0)
	_duel.on_action_chosen(1)
	var rows: Array = _last("orders_offered")[0]
	_check(rows.size() == 3 and rows[2].goes_back, "con due in riserva chiede chi entra, e c'è \"Indietro\"")
	_duel.on_action_chosen(2)
	_check(_duel._state == State.CHOOSING and _duel._actor == 0 and _duel._focus == focus and _count("swap_incoming") == 0, "\"Indietro\" torna alle sue mosse, senza pagare")
	_duel.on_action_chosen(1)
	_duel.on_action_chosen(1)
	_settle()
	_check(_name(0) == COLIBRI and _left() == 2, "entra chi si è scelto")
	# Nessuno può entrare: colpisce e resta.
	var down: DuelFighter = _fighter(FURETTO)
	down.life = 0.0
	for outside: Array in [[], [down]]:
		_duel_of([_fighter(TALPA, [RUN]), _fighter(LEMURE)], outside)
		_same(_use(0, 1), 15, "%s: colpisce lo stesso" % ("senza riserva" if outside.is_empty() else "riserva a terra"))
		_check(_name(0) == TALPA and _count("fighter_swapped") == 0 and _left() == 2, "e resta dov'è")
	# Con l'ultima azione del giro chi entra non agisce, e tocca al boss.
	_duel_of([_fighter(TALPA, [RUN]), _fighter(LEMURE), _fighter(MEDUSA)], [_fighter(FURETTO)])
	_use(1, 0)
	_use(2, 0)
	_use(0, 1)
	_check(_name(0) == FURETTO and _turn() == DuelSystem.Side.BOSS, "con l'ultima azione: entra, e tocca al boss")
	_next_round()
	_check(_duel._state == State.CHOOSING, "e il duello va avanti")
	# Il Padrone: imita il colpo di chi è uscito, ma il rancore non lo trova più.
	for angry: bool in [false, true]:
		_duel_of([_fighter(TALPA, [RUN]), _fighter(LEMURE), _fighter(MEDUSA)], [_fighter(FURETTO)])
		_duel._rule.data = load("res://data/bosses/rules/padrone.tres")
		_duel._enraged = angry
		var told: String = _duel._rule.echo_text(_duel._setup.fighters[0], 1)
		_use(0, 1)
		if angry:
			_check(told == "esce: niente rancore" and _duel._rule.grudge() < 0, "contro il Padrone: chi esce non ha il suo rancore (%s)" % told)
		else:
			_check(_duel._rule.echo != null and _duel._rule.echo.display_name == "Imita Hit and Run", "contro il Padrone: imita il colpo, non chi è entrato (%s)" % told)


func _check_attack_only() -> void:
	for path: String in [TORCH, LAMA, HERD, ROOT, BLEED, WIRE, WAVE, RUN]:
		var move: TechniqueData = load("res://data/moves/%s.tres" % path)
		_check(move.duel.attack_only and move.duel.strikes(), "%s: colpisce, e in difesa non si usa" % move.display_name)


# Un mostro solo può avere qualunque mossa: anche senza un compagno da aiutare si usa e non rompe niente.
func _check_alone() -> void:
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	var used: int = 0
	for folder: String in DirAccess.get_directories_at("res://data/moves"):
		for file: String in DirAccess.get_files_at("res://data/moves/%s" % folder):
			var move: TechniqueData = load("res://data/moves/%s/%s" % [folder, file.trim_suffix(".remap")]) as TechniqueData
			if move == null or move.duel == null:
				continue
			var before: int = errors.count
			_duel_of([_fighter(TALPA, [move])])
			_duel._tamer_hp = 40
			_duel._life[0] *= 0.5
			_use(0, 1)
			if errors.count > before:
				_check(false, "%s da solo: %s" % [file, errors.first])
			used += 1
	OS.remove_logger(errors)
	_check(used >= 108 and errors.count == 0, "da solo si usano tutte le %d mosse senza errori (%d)" % [used, errors.count])
