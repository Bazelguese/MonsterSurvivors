extends "res://scripts/ui/duel_interlocks_test.gd"
## Prova nel duello della seconda serie di mosse a due scheletri e delle cinque sistemate
## (docs/nuovo_sistema/mosse_miste_seconda_serie.md): scenes/tests/test_duel_mixed_two.tscn.
## Sistema vero, senza scena. La nota sulla carta, l'effetto, e in difesa il promesso.
## Opzioni dopo "--": --quit-at-end, --only=<inizio di un gruppo>.

const DRAFT: String = "fire/backdraft"
const FLOOD: String = "water/flash_flood"
const MUD: String = "earth/mud_pack"
const NECTAR: String = "nature/nectar_theft"
const WINDS: String = "air/crosswind"
const JUMP: String = "lightning/jump_start"
const SHARDS: String = "metal/shrapnel"
const GOAT: String = "corruption/scapegoat"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_on = false
	_group("Backdraft", _check_draft)
	_group("Flash Flood", _check_flood)
	_group("Mud Pack", _check_mud)
	_group("Nectar Theft", _check_nectar)
	_group("Crosswind", _check_winds)
	_group("Jump Start", _check_jump)
	_group("Shrapnel", _check_shards)
	_group("Scapegoat", _check_goat)
	_group("Da solo", _check_alone)
	_group("Le cinque", _check_five)
	_group("In difesa", _check_helps)
	print("Seconda serie nel duello: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


# Usa la voce choice di who, scegliendo target se lo chiede. Dice quanto perde il boss.
func _use(who: int, choice: int, target: int = 0) -> int:
	var before: int = _duel._boss_hp
	_duel.on_fighter_picked(who)
	_duel.on_action_chosen(choice)
	if _duel._state == State.TARGETING:
		_duel.on_support_target_chosen(target)
	_settle()
	return before - _duel._boss_hp


# Il boss attacca il numero target (0 = domatore) e nessuno interviene. Dice quanta vita perde.
func _struck(target: int) -> float:
	_to_attack()
	_duel._target = target - 1
	_duel._help.begin_attack(target)
	var life: float = _life_of(target)
	_step_in(0)
	return life - _life_of(target)


func _life_of(target: int) -> float:
	return float(_duel._tamer_hp) if target == 0 else _duel._life[target - 1]


func _struck_moves() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for args: Array in _events.get("move_struck", []):
		out.append((args[0] as TechniqueData).display_name)
	return out


func _check_draft() -> void:
	_with_moves([DRAFT], [_strike(_water)])
	_one_attack()
	_same(_use(0, 1), 0, "non fa danno")
	_same([_boss_states().count(S.BURN), _duel._mark], [1, load("res://data/types/fire.tres")], "uno strato di bruciatura e il segno del Fuoco")
	_to_attack()
	_same(_duel._target, 0, "il prossimo attacco va su chi l'ha lanciata")
	_on = true
	_with_moves([DRAFT])
	_on = false
	_give(S.BURN)
	_use(0, 1)
	_same(_boss_states().count(S.BURN), 3, "se bruciava già ne prende due")


func _check_flood() -> void:
	_with_moves([FLOOD], [_strike(_fire), _strike(_fire)])
	_duel.chart = load("res://data/types/chart.tres")
	_same(_use(0, 1), 15, "un colpo leggero")
	_check(_duel._moves.pool() != null and _duel._mark == _water, "la pozza c'è, e il boss è segnato")
	_check(_duel._moves.waiting().size() > 0, "e si legge fra le cose in attesa")
	_use(1, 1)
	_same([_count("reaction_triggered"), _duel._mark], [1, _water], "una reazione usa il segno, e il segno torna")
	_check(_last("trap_told")[0].contains("il segno torna"), "la scena lo dice (%s)" % _last("trap_told"))
	_same(_duel._moves.pool().count, 2, "ne restano due")
	_use(2, 0)
	_pass_round()
	_duel.on_fighter_picked(0)
	_check((_last("choices_offered")[6] as PackedByteArray)[1] == 0 and _duel.is_tired(0), "la mossa riposa un giro")
	_use(1, 1)
	_same(_duel._mark, _water, "il giro dopo c'è ancora, e l'attacco base di fuoco non l'ha lavato via")
	_duel._moves.pool().count = 1
	_use(2, 0)
	_pass_round()
	_check(_duel._moves.pool() == null, "alla fine del giro dopo si asciuga")


func _check_mud() -> void:
	_with_moves([MUD])
	_one_attack()
	_duel._life[1] = 50.0
	_check(_note(0, 1).contains("+10%") and _note(0, 1).contains("−40%"), "la nota dice quanto cura e quanto toglie (%s)" % _note(0, 1))
	_use(0, 1, 2)
	_same(_duel._life[1], 50.0 + _duel._max_life[1] * 0.1, "cura chi si è scelto")
	_check(_duel._moves.waiting().size() > 0, "la crosta si legge fra le cose in attesa")
	var soft: float = _struck(2)
	_same([_boss_states().has(S.UNBALANCED), _struck_moves()], [true, PackedStringArray(["Mud Pack"])], "colpita, il boss resta sbilanciato e si vede")
	_with_moves([MUD])
	_one_attack()
	var full: float = _struck(2)
	_check(absf(soft / full - 0.6) < 0.02, "il colpo fa il 40%% in meno (%.1f su %.1f)" % [soft, full])
	_with_moves([MUD])
	_one_attack()
	_use(0, 1, 2)
	_struck(1)
	_check(not _boss_states().has(S.UNBALANCED) and _duel._moves.guard_share(1) < 1.0, "se il colpo va su un altro la crosta resta lì")
	_struck(2)
	_check(_duel._moves.guard_share(1) >= 1.0, "e si rompe quando serve")


func _check_nectar() -> void:
	_with_moves([NECTAR], [_strike(_fire)])
	_check(_note(0, 1).contains("se è indebolito"), "senza indebolito la nota dice cosa serve (%s)" % _note(0, 1))
	_same(_use(0, 1), 15, "un colpo leggero")
	_same(_duel._moves.nectar, null, "e nient'altro")
	_with_moves([NECTAR], [_strike(_fire)])
	_give(S.WEAKENED)
	_note(1, 1)
	_check(_note(0, 1).contains("+30%"), "da indebolito dice quanto (%s)" % _note(0, 1))
	_use(0, 1)
	_check(_boss_states().has(S.WEAKENED), "il boss resta indebolito")
	_same(_card(1), 130, "la carta del compagno lo conta già")
	_same(_use(1, 1), 130, "e il colpo lo fa")
	_same(_duel._moves.nectar, null, "una volta sola")


func _check_winds() -> void:
	_with_moves([WINDS])
	_one_attack()
	_use(0, 1, 0)
	var soft: float = _struck(0)
	_same([_boss_states().has(S.CONFUSED), _struck_moves()], [true, PackedStringArray(["Crosswind"])], "sul domatore: il boss resta confuso")
	_with_moves([WINDS])
	_one_attack()
	var full: float = _struck(0)
	_check(absf(soft / full - 0.5) < 0.04, "e il colpo fa la metà (%.1f su %.1f)" % [soft, full])


func _check_jump() -> void:
	for charges: int in [0, 2, 3]:
		_with_moves([JUMP], [_strike(_fire)])
		_duel._life[1] = 50.0
		if charges > 0:
			_give(S.CHARGED, charges)
		var want: int = 10 + 7 * charges
		_check(_note(0, 1).contains("+%d%%" % want), "con %d cariche la nota dice +%d%% (%s)" % [charges, want, _note(0, 1)])
		_use(0, 1, 2)
		_same([_duel._life[1], _boss_states().has(S.CHARGED)], [50.0 + _duel._max_life[1] * want / 100.0, false], "cura il %d%% e il boss resta scarico" % want)
		_same(_struck_moves().size(), 0 if charges == 0 else 1, "le cariche tolte si vedono" if charges > 0 else "senza cariche non si vede niente sul boss")
	_with_moves([FLOOD], [JUMP])
	_use(0, 1)
	_use(1, 0)
	_use(2, 0)
	_pass_round()
	_give(S.CHARGED, 3)
	_check(_duel.is_tired(0), "Flash Flood riposa")
	_duel._life[0] = 90.0
	_use(1, 1, 1)
	_check(not _duel.is_tired(0), "tre cariche: chi si cura non deve più riposare")


func _check_shards() -> void:
	_with_moves([SHARDS])
	_same([_use(0, 1), _duel._moves.placed.size()], [22, 0], "senza armatura rotta è solo un colpo")
	_with_moves([SHARDS])
	_duel.config.attacks_per_turn = 2
	_duel.config.attacks_low_hp = 2
	_give(S.ARMOR_BROKEN)
	_check(_note(0, 1).contains("10 a ogni suo attacco"), "la nota dice quanto pungono (%s)" % _note(0, 1))
	_use(0, 1)
	_same(_duel._moves.placed.size(), 1, "con l'armatura rotta le schegge restano")
	var before: int = _duel._boss_hp
	_pass_round()
	_same(before - _duel._boss_hp, 20, "due attacchi, due volte il piede nelle schegge: 8, e un quarto in più per l'armatura rotta")
	_same(_duel._moves.placed.size(), 1, "e ci sono ancora il giro dopo")
	_pass_round()
	_same(_duel._moves.placed.size(), 0, "poi finiscono")


func _check_goat() -> void:
	_with_moves([GOAT])
	_one_attack()
	_duel.on_fighter_picked(0)
	_duel.on_action_chosen(1)
	var usable: PackedByteArray = _last("support_targets_offered")[3]
	_same([_duel._state, usable[0], usable[1], usable[2]], [State.TARGETING, 0, 0, 1], "si sceglie un compagno: né il domatore né chi la usa")
	_duel.on_support_target_chosen(2)
	_settle()
	_to_attack()
	_same(_duel._target, 1, "il prossimo attacco va su di lui")
	var life: float = _duel._life[1]
	_step_in(0)
	_same([_boss_states().has(S.CORRUPTED), _struck_moves()], [true, PackedStringArray(["Scapegoat"])], "resta in piedi: il boss è corrotto")
	var soft: float = life - _duel._life[1]
	_with_moves([GOAT])
	_one_attack()
	_check(absf(soft / _struck(2) - 0.6) < 0.02, "e il colpo fa il 40% in meno")
	_with_moves([GOAT])
	_one_attack()
	_duel._life[1] = 1.0
	_use(0, 1, 2)
	_to_attack()
	_step_in(0)
	_check(_duel.is_fighter_down(1) and not _boss_states().has(S.CORRUPTED), "se cade, niente")


# Chi è rimasto solo, o duella da solo: Scapegoat non ha a chi darlo, le altre funzionano.
func _check_alone() -> void:
	_with_moves([GOAT, MUD, WINDS, JUMP])
	_one_attack()
	for who: int in [1, 2]:
		_duel._life[who] = 0.0
		_duel._fighter_down[who] = 1
	_duel._tamer_hp = 50
	_duel._offer()
	_same(Array(_last("choices_offered")[6]).slice(1, 5), [0, 1, 1, 1], "da solo: Scapegoat è spenta, le altre no")
	_use(0, 3, 0)
	_to_attack()
	_check(_duel._state != State.ENDED, "e il duello va avanti")
	_with_moves([NECTAR])
	for who: int in [1, 2]:
		_duel._life[who] = 0.0
		_duel._fighter_down[who] = 1
	_boss_states().apply(S.WEAKENED)
	_check(_use(0, 1) > 0, "Nectar Theft da soli è un colpo e basta")


func _check_five() -> void:
	# Chomp: mangia lo stato di chi morde.
	_with_moves(["body/chomp"], ["body/chomp"])
	var own: S = (_duel._setup.fighters[0].moves[0] as TechniqueData).type.element_state
	_same([_use(0, 1)], [26], "Chomp senza lo stato: un morso")
	_with_moves(["body/chomp"])
	_give(own)
	_same([_use(0, 1), _boss_states().has(own)], [42, false], "con lo stato fa il 60% in più e glielo toglie")
	# Boulder Toss: il masso resta.
	_with_moves(["earth/boulder_toss"])
	_one_attack()
	_use(0, 1)
	_same(_duel._moves.placed.size(), 0, "Boulder Toss: su chi sta dritto il masso non resta")
	_with_moves(["earth/boulder_toss"])
	_one_attack()
	_give(S.UNBALANCED)
	_use(0, 1)
	_same(_duel._moves.placed.size(), 1, "su uno sbilanciato resta")
	_boss_states().consume(S.UNBALANCED)
	_pass_round()
	_check(_boss_states().has(S.UNBALANCED) and _duel._moves.placed.is_empty(), "al prossimo attacco ci inciampa: torna sbilanciato")
	# Coup de Grâce: chiude da sola se è indebolito.
	_play([_plain(TALPA, ["metal/coup_de_grace"].map(func(path: String) -> TechniqueData: return load("res://data/moves/%s.tres" % path))), _plain(LEMURE), _plain(FURETTO)], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = true
		config.class_rules = false)
	_same(_use(0, 1), 45, "Coup de Grâce non preparata")
	_play([_plain(TALPA, ["metal/coup_de_grace"].map(func(path: String) -> TechniqueData: return load("res://data/moves/%s.tres" % path))), _plain(LEMURE), _plain(FURETTO)], "stratega", [], func(config: DuelConfig) -> void:
		config.preparations = true
		config.class_rules = false)
	_give(S.WEAKENED)
	var version: DuelMoveData = _duel._version(_duel._setup.fighters[0], 1)
	_check(_duel._moves.is_opened(0, version), "indebolito: è aperta senza un compagno")
	_same(_use(0, 1), roundi(45.0 * (1.0 + _duel.config.closing_bonus)), "e prende il suo aumento")
	# Battering Ram: se è lento perde l'ultimo colpo.
	for slow: bool in [false, true]:
		_with_moves(["body/battering_ram"])
		if slow:
			_give(S.SLOW)
		_check(_note(0, 1).contains("perde l'ultimo colpo") == slow, "Battering Ram, boss %s (%s)" % ["lento" if slow else "svelto", _note(0, 1)])
		_use(0, 1)
		_same(_duel._moves.drop_hit, slow, "e l'effetto c'è solo se è lento")
	# Eye Beam: con due stati li allunga.
	for two: bool in [false, true]:
		_with_moves(["body/eye_beam"])
		_give(S.SLOW)
		if two:
			_give(S.WEAKENED)
		_check(_note(0, 1).contains("durano un giro in più") == two, "Eye Beam con %d stati (%s)" % [2 if two else 1, _note(0, 1)])


# Ogni intervento: il promesso è quello che succede, e lascia quello che dice.
func _check_helps() -> void:
	for item: Array in [[DRAFT, S.NONE], [MUD, S.UNBALANCED], [WINDS, S.CONFUSED], [JUMP, S.NONE], [GOAT, S.CORRUPTED]]:
		for target: int in [0, 2]:
			_with_moves([item[0]])
			_one_attack()
			_duel._life[1] = 60.0
			_duel._tamer_hp = 60
			_give(S.CHARGED, 2)
			var rows: Array[DuelInterventions.Row] = _wait_help(0, target)
			_check(rows[1].usable and not rows[1].text.contains("{"), "%s: si usa in difesa (%s)" % [item[0], rows[1].text])
			var seen: DuelInterventions.Outcome = rows[1].outcome
			_step_in(1)
			_promised(item[0], target, seen)
			if item[1] != S.NONE:
				_check(_boss_states().has(item[1]), "%s: il boss resta con il suo stato" % item[0])
			if item[0] == JUMP:
				_check(not _boss_states().has(S.CHARGED), "Jump Start: le cariche sono tolte")
	for path: String in [FLOOD, NECTAR, SHARDS]:
		_check((load("res://data/moves/%s.tres" % path) as TechniqueData).duel.attack_only, "%s: in difesa non si usa" % path)


# Vita di chi era nel mirino e del boss: quelle scritte sulla carta.
func _promised(path: String, target: int, seen: DuelInterventions.Outcome) -> void:
	var wrong: PackedStringArray = PackedStringArray()
	for who: int in 4:
		var want: float = (60.0 if who in [0, 2] else _duel._max_life[who - 1]) - seen.losses.get(who, 0) + seen.heals.get(who, 0)
		if absf(_life_of(who) - want) > 0.6:
			wrong.append("%d: %s invece di %s" % [who, _life_of(who), want])
	_same(wrong, PackedStringArray(), "%s su %d: promesso è mantenuto" % [path, target])
