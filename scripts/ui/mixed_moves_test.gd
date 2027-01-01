class_name MixedMovesTest
extends CommonMovesTest
## Le otto mosse a due scheletri nella partita (docs/nuovo_sistema/mosse_a_due_scheletri.md),
## ognuna con la sua alterazione, lanciate dalla squadra vera nell'arena.
## Scena: scenes/tests/test_mixed_moves.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, fiaccola, lama, mandria, radice, salasso, filo, onda o fuga
##   --shots=<cartella> fotografa ogni mossa mentre agisce (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MIXED: Dictionary = {
	"fire/pass_the_torch": ["agnello", "falena", "fregata", "furetto_mascherato", "upupa"], "metal/whetstone": ["bruco", "chitone", "martin", "pipistrello", "tartaruga_cyborg", "vespa"], "body/stampede": ["agnello", "casuario", "cervo", "elefante", "leone", "ratto_canguro", "talpa_geode"],
	"nature/taproot": ["cactus", "cervo", "coniglio", "diavolo", "leone", "lumaca_felce"], "corruption/bloodletting": ["axolotl", "coniglio", "gipeto", "pipistrello", "planaria", "tasso_occhi"], "lightning/live_wire": ["barracuda", "geco", "ghepardo", "istrice", "lemure", "rana_pescatrice", "scoiattolo"],
	"water/flotsam": ["axolotl", "cavalluccio", "elefante", "medusa_ciclope", "megattera", "ragno", "rana"], "body/hit_and_run": ["calamaro", "colibri_vortice", "fregata", "furetto_mascherato", "geco", "ghepardo", "grillo", "lemure", "martin", "pipistrello", "ratto_canguro", "scoiattolo", "vespa"],
}
const MIXED_GROUPS: PackedStringArray = ["dati", "fiaccola", "lama", "mandria", "radice", "salasso", "filo", "onda", "fuga"]
const MIXED_EXPECTED: int = 69
const TORCH: String = "fire/pass_the_torch"
const STONE: String = "metal/whetstone"
const HERD: String = "body/stampede"
const ROOT: String = "nature/taproot"
const BLEED: String = "corruption/bloodletting"
const WIRE: String = "lightning/live_wire"
const WAVE: String = "water/flotsam"
const RUN: String = "body/hit_and_run"

var _reserve: ReserveSystem


func _enter_tree() -> void:
	# Coi colpi legati accesi: le note della mira arrivano da lì.
	_game = GAME.instantiate()
	add_child(_game)


func _run() -> void:
	OS.add_logger(_errors)
	_squad = _game.get_node("Squad")
	_horde = _game.get_node("Horde")
	_combat = _game.get_node("CombatSystem")
	_tamer = _game.get_node("Tamer")
	_health = _game.get_node("MonsterHealth")
	_aim = _game.get_node("AimPreview")
	_wheel = _game.get_node("TechniqueWheel")
	_time = _game.get_node("TimeSystem")
	_reserve = _game.get_node("Reserve")
	_squad.technique_launched.connect(func(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void: _launched.append([slot, technique, origin, a, b]))
	await _frames(5)
	for code: Key in START_KEYS:
		await _key(code)
	await _frames(10)
	_game.get_node("RunSystem").process_mode = Node.PROCESS_MODE_DISABLED
	for name: String in ["MonsterLevels", "MovesSystem", "ProgressionSystem"]:
		_horde.enemies_defeated_by.disconnect(_game.get_node(name).on_enemies_defeated_by)
	_horde.enemies_defeated.disconnect(_game.get_node("ProgressionSystem").on_enemies_defeated)
	_health.set_process(false)
	for monster: int in 3:
		for name: String in _known():
			if not _squad._has_move(monster, _file(name)):
				_squad._add_technique(monster, _file(name))
	_squad._add_technique(BIRD, _file("air/needlestorm"))
	_squad.techniques_changed.emit(_squad._techniques, _squad._technique_owners(), _squad._technique_owner)
	await _clear()
	for group: String in _groups():
		if _only.is_empty() or _only.split(",").has(group):
			print("— %s" % group)
			await call("_test_%s" % group)
	OS.remove_logger(_errors)
	_check(_errors.count == 0, "nessun errore di script", _errors.told())
	if _only.is_empty() and _checks != _expected():
		_failed += 1
		print("[NO] controlli fatti: %d, attesi: %d" % [_checks, _expected()])
	print("Mosse a due scheletri: %s (%d controlli, %d sbagliati)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


# Quello che cambia nella prova della seconda serie (MixedMovesTwoTest).
func _moves() -> Dictionary:
	return MIXED


func _groups() -> PackedStringArray:
	return MIXED_GROUPS


func _expected() -> int:
	return MIXED_EXPECTED


func _known() -> Array:
	return MIXED.keys() + ["common/assalto", "common/buca", "fire/wildfire", "nature/bramble_patch"]


# --- I dati ---

func _test_dati() -> void:
	for name: String in _moves():
		var move: TechniqueData = _file(name)
		var options: Array[MoveAlterationData] = UPGRADES.alteration_options_for(move, {})
		var learners: Array = ROSTER.monsters.filter(func(monster: MonsterData) -> bool: return (monster.start_moves + monster.level_moves + monster.stage_moves + monster.goal_moves).any(func(entry: MoveEntry) -> bool: return entry.move == move)).map(func(monster: MonsterData) -> String: return monster.resource_path.get_file().get_basename())
		learners.sort()
		_check(move.duel != null and move.duel.attack_only == (move.duel.intervention == null) and move.character != null and move.trains >= 0 and move.vfx_sheet != null and options.size() == 1 and learners == _moves()[name], "%s: duello, carattere, statistica, disegno, la sua alterazione e chi la impara" % move.display_name, [move.duel, move.character, move.trains, move.vfx_sheet, options.size(), learners])
		print("      %s" % TechniqueInfo.describe(move))
		print("      %s" % options[0].text)


# --- Pass the Torch ---

func _test_fiaccola() -> void:
	var at: Vector2 = _at(FERRET) + Vector2(3.0, 0.0)
	var i: int = _place(at)
	await _launch(FERRET, TORCH, at, at)
	await _until(func() -> bool: return _horde._hp[i] < LIFE)
	await _photo("fiaccola")
	_check(_horde._hp[i] < LIFE and _horde._status[i] & Horde.STATUS_BURN == 0, "ferisce, e chi colpisce lei non brucia", [_horde._hp[i], _horde._status[i]])
	_check(_wheel.tab_note(JELLY) == "HA LA FIAMMA" and _wheel.tab_note(FERRET) == "", "nella lista del Focus la fiamma è dei compagni", [_wheel.tab_note(JELLY), _wheel.tab_note(FERRET)])
	_check(_marked("flame") == [JELLY, BIRD], "e un segno sotto di loro", _marked("flame"))
	await _launch(FERRET, "common/assalto", at, at)
	await _frames(30)
	_check(_horde._status[i] & Horde.STATUS_BURN == 0 and _squad._mixed.flame != null, "una sua mossa non la prende")
	await _launch(JELLY, "common/riparo" if _slot(JELLY, "common/riparo") >= 0 else "common/buca", at + Vector2(0.0, 3.0), at + Vector2(0.0, 3.0))
	await _frames(10)
	_check(_squad._mixed.flame != null, "una mossa che non ferisce la lascia lì")
	await _launch(JELLY, "common/assalto", at, at)
	await _until(func() -> bool: return _horde._status[i] & Horde.STATUS_BURN != 0)
	await _photo("fiaccola_passata")
	var full: float = _horde._burn_dps[i]
	_check(_horde._status[i] & Horde.STATUS_BURN != 0 and _squad._mixed.flame == null, "la medusa colpisce e lascia anche la bruciatura; poi la fiamma è finita", [_horde._status[i], _squad._mixed.flame])
	_check(_marked("flame").is_empty() and _wheel.tab_note(BIRD) == "", "e i segni spariscono", _marked("flame"))
	await _clear()
	# Gli aghi partono dopo il lancio: portano la fiamma lo stesso.
	at = _at(BIRD) + Vector2(4.0, 0.0)
	i = _place(at)
	_squad._mixed.flame = SquadMixed.lit_by(FERRET, _live(FERRET, TORCH))
	await _launch(BIRD, "air/needlestorm", at, at)
	await _until(func() -> bool: return _horde._status[i] & Horde.STATUS_BURN != 0)
	_check(_horde._status[i] & Horde.STATUS_BURN != 0, "anche gli aghi di Needlestorm bruciano", _horde._status[i])
	await _frames(300)
	await _clear()
	_alter(FERRET, TORCH)
	at = _at(FERRET) + Vector2(3.0, 0.0)
	i = _place(at)
	await _launch(FERRET, TORCH, at, at)
	await _until(func() -> bool: return _horde._hp[i] < LIFE)
	await _launch(JELLY, "common/assalto", at, at)
	await _until(func() -> bool: return _horde._status[i] & Horde.STATUS_BURN != 0)
	_check(_near(_horde._burn_dps[i], full * 0.5, 0.05) and _squad._mixed.flame != null and _squad._mixed.flame.uses == 1, "alterazione: brucia la metà e ne resta per un altro compagno", [full, _horde._burn_dps[i], _squad._mixed.flame])
	_squad._mixed.flame = null
	await _clear()


# --- Whetstone ---

func _test_lama() -> void:
	var live: TechniqueData = _live(JELLY, STONE)
	var at: Vector2 = _at(FERRET) + Vector2(3.0, 0.0)
	var tough: int = _resisting(_live(FERRET, "common/assalto").type)
	var i: int = _place_kind(at, tough)
	await _launch(FERRET, "common/assalto", at, at)
	# Il colibrì può averci messo un ago: si guarda solo il colpo grosso.
	var usual: float = await _big_hit(i)
	await _clear()
	var from: Vector2 = _at(JELLY)
	i = _place(from + Vector2(1.5, 0.0))
	await _launch(JELLY, STONE, from, from)
	await _until(func() -> bool: return _horde._hp[i] < LIFE)
	await _photo("lama")
	var nearest: int = FERRET if _at(FERRET).distance_to(from) < _at(BIRD).distance_to(from) else BIRD
	_check(_horde._hp[i] < LIFE and _horde._status[i] == 0, "colpisce attorno, senza rompere l'armatura", [_horde._hp[i], _horde._status[i]])
	_check(_marked("blade") == [nearest] and _wheel.tab_note(nearest) == "AFFILATO", "affila il compagno più vicino, e si vede", [_marked("blade"), _wheel.tab_note(nearest)])
	_check(_squad._base_attack(nearest, _squad.monsters[nearest]).ignores_resistance and not _squad._base_attack(JELLY, _squad.monsters[JELLY]).ignores_resistance, "anche i suoi attacchi base, e non quelli di chi l'ha affilato")
	await _frames(int(live.duration * 60.0) + 20)
	_check(_marked("blade").is_empty(), "dopo %.0f secondi finisce" % live.duration, _marked("blade"))
	await _clear()
	# Il colibrì ci vola sopra anche lui: qui si misura solo Assalto, e i suoi aghi non pesano.
	var needle: float = _squad.monsters[BIRD].base_damage
	_squad.monsters[BIRD].base_damage = 0.0
	at = _at(FERRET) + Vector2(3.0, 0.0)
	i = _place_kind(at, tough)
	_squad._mixed._sharp[FERRET] = 5.0
	_squad._mixed._tell_sharp()
	await _launch(FERRET, "common/assalto", at, at)
	var full: float = await _big_hit(i)
	_check(_near(full / usual, 2.0, 0.05), "affilato, chi resiste prende danno pieno", [usual, full])
	_squad.monsters[BIRD].base_damage = needle
	await _clear()
	at = _at(BIRD) + Vector2(4.0, 0.0)
	_check(_squad._mixed.note_for(FERRET, _live(FERRET, "common/assalto"), at, null, {FERRET: true}).contains("Affilato"), "la mira lo dice prima")
	_alter(JELLY, STONE)
	await _launch(JELLY, STONE, from, from)
	await _frames(5)
	_check(_marked("blade").has(JELLY), "alterazione: affila sé stessa", _marked("blade"))
	await _clear()


# --- Stampede ---

func _test_mandria() -> void:
	var live: TechniqueData = _live(FERRET, HERD).duplicate()
	var from: Vector2 = _at(FERRET)
	var speed: float = _squad._stat_multiplier(JELLY, MonsterData.Stat.MOVE_SPEED)
	var ids: PackedInt32Array = []
	for k: int in 6:
		ids.append(_place(from + Vector2(1.6 + k * 0.9, 0.0)))
	for k: int in 4:
		_fell(ids[k])
	await _launch(FERRET, HERD, from, from + Vector2(8.0, 0.0))
	await _until(func() -> bool: return _horde._hp[ids[5]] < LIFE)
	await _photo("mandria")
	await _frames(20)
	var gain: float = _squad._stat_multiplier(JELLY, MonsterData.Stat.MOVE_SPEED) / speed - 1.0
	_check(_near(gain, live.reap_each * 4.0, 0.005), "quattro stesi calpestati: la squadra corre il %d%% in più" % roundi(live.reap_each * 400.0), gain)
	_check(_near(_tamer._haste, live.reap_each * 4.0, 0.005), "e il domatore uguale", _tamer._haste)
	_check(_horde._state[ids[5]] == 0 and _horde._knock[ids[5]] == Vector2.ZERO, "non fa cadere e non sposta")
	await _until(func() -> bool: return _at(FERRET).distance_to(from) < 1.0)
	_check(_at(FERRET).distance_to(from) < 1.0, "e torna al suo posto", _at(FERRET).distance_to(from))
	await _frames(int(live.duration * 60.0) + 20)
	_check(_near(_squad._stat_multiplier(JELLY, MonsterData.Stat.MOVE_SPEED), speed, 0.001) and _tamer._haste_left <= 0.0, "finiti i secondi tornano come prima")
	await _clear()
	for k: int in 14:
		_fell(_place(from + Vector2(1.6 + (k % 7) * 0.8, -0.4 if k < 7 else 0.4)))
	await _launch(FERRET, HERD, from, from + Vector2(8.0, 0.0))
	await _frames(40)
	_check(_near(_squad._stat_multiplier(JELLY, MonsterData.Stat.MOVE_SPEED) / speed - 1.0, live.reap_max, 0.005), "al massimo il %d%%" % roundi(live.reap_max * 100.0), _squad._stat_multiplier(JELLY, MonsterData.Stat.MOVE_SPEED) / speed)
	await _clear()
	_tamer.on_hurried(0.0, 0.0)
	_alter(FERRET, HERD)
	_fell(_place(from + Vector2(2.0, 0.0)))
	await _launch(FERRET, HERD, from, from + Vector2(8.0, 0.0))
	await _frames(40)
	_check(_near(_squad._stat_multiplier(JELLY, MonsterData.Stat.MOVE_SPEED) / speed - 1.0, live.reap_each * 2.0, 0.005) and _tamer._haste_left <= 0.0, "alterazione: solo i mostri, il doppio", [_squad._stat_multiplier(JELLY, MonsterData.Stat.MOVE_SPEED) / speed, _tamer._haste])
	await _clear()


# --- Taproot ---

func _test_radice() -> void:
	var live: TechniqueData = _live(JELLY, ROOT).duplicate()
	var at: Vector2 = _at(JELLY) + Vector2(5.0, 0.0)
	_health._set_life(FERRET, _health.max_life_of(FERRET) * 0.3)
	for k: int in 3:
		_place(at + Vector2(0.0, 0.5 * k - 0.5))
	await _launch(JELLY, ROOT, at, at)
	await _frames(5)
	_check(_near(_share(FERRET), 0.3, 0.001), "a campo vuoto è un colpo e basta", _share(FERRET))
	await _ready_again(JELLY)
	await _launch(BIRD, "fire/wildfire", at, at)
	await _frames(20)
	await _launch(JELLY, ROOT, at, at)
	await _photo("radice")
	await _frames(5)
	var healed: float = _share(FERRET) - 0.3
	_check(healed > live.reap_each * 0.9 and healed <= live.reap_each * 3.0 + 0.001, "da chi sta sopra una cosa della squadra torna vita a chi sta peggio", healed)
	await _clear()
	_health._set_life(FERRET, _health.max_life_of(FERRET) * 0.3)
	_combat._traps.clear()
	var i: int = 0
	await _launch(FERRET, "fire/wildfire", at, at)
	await _frames(20)
	for k: int in 14:
		i = _place(at + Vector2(0.3 * (k % 4) - 0.4, 0.3 * (k / 4) - 0.4))
	await _launch(JELLY, ROOT, at, at)
	await _frames(5)
	_check(_near(_share(FERRET) - 0.3, live.reap_max, 0.01), "al massimo l'%d%%" % roundi(live.reap_max * 100.0), _share(FERRET) - 0.3)
	_check(_combat._count_things() > 0, "le cose a terra restano dove sono", _combat._count_things())
	_knock_out(FERRET)
	_health._set_life(BIRD, _health.max_life_of(BIRD) * 0.5)
	await _ready_again(JELLY)
	await _launch(JELLY, ROOT, at, at)
	await _frames(5)
	_check(_health.is_down(FERRET) and _share(BIRD) > 0.5, "chi è a terra non lo rialza: va al peggiore in piedi", [_health.is_down(FERRET), _share(BIRD)])
	_health._revive(FERRET, false, 1.0)
	_health.on_squad_healed()
	_alter(JELLY, ROOT)
	_health._set_life(BIRD, _health.max_life_of(BIRD) * 0.5)
	_tamer.take_damage(_tamer.data.max_hp * 0.4)
	await _ready_again(JELLY)
	await _frames(5)
	var hp: int = _tamer.hp
	await _launch(JELLY, ROOT, at, at)
	await _frames(5)
	_check(_near(float(_tamer.hp - hp) / _tamer.data.max_hp, live.reap_max * 1.5, 0.02) and _near(_share(BIRD), 0.5, 0.001), "alterazione: solo il domatore, una volta e mezza", [hp, _tamer.hp, _share(BIRD)])
	_tamer.on_heal_requested(1.0)
	_health.on_squad_healed()
	await _clear()


# --- Bloodletting ---

func _test_salasso() -> void:
	var live: TechniqueData = _live(FERRET, BLEED)
	var from: Vector2 = _at(FERRET)
	_tamer.take_damage(_tamer.data.max_hp * 0.5)
	var ids: PackedInt32Array = []
	for k: int in 4:
		ids.append(_place(from + Vector2(1.6, 0.7 * k - 1.0)))
	for k: int in 3:
		_corrupt(ids[k])
	await _frames(3)
	var hp: int = _tamer.hp
	await _launch(FERRET, BLEED, from, from + Vector2(3.0, 0.0))
	await _photo("salasso")
	await _frames(5)
	_check(_near(float(_tamer.hp - hp) / _tamer.data.max_hp, live.reap_each * 3.0, 0.012), "tre corrotti: torna il %.1f%% della vita al domatore" % (live.reap_each * 300.0), [hp, _tamer.hp])
	_check(range(4).all(func(k: int) -> bool: return _horde._status[ids[k]] & Horde.STATUS_CORRUPTED == 0), "e nessuno è più corrotto")
	hp = _tamer.hp
	await _ready_again(FERRET)
	await _launch(FERRET, BLEED, from, from + Vector2(3.0, 0.0))
	await _frames(5)
	_check(_tamer.hp == hp, "la seconda volta non torna niente", [hp, _tamer.hp])
	await _clear()
	_alter(FERRET, BLEED)
	_health._set_life(BIRD, _health.max_life_of(BIRD) * 0.4)
	_corrupt(_place(from + Vector2(1.6, 0.0)))
	await _frames(3)
	hp = _tamer.hp
	await _launch(FERRET, BLEED, from, from + Vector2(3.0, 0.0))
	await _frames(5)
	_check(_near(_share(BIRD), 0.4 + live.reap_each, 0.003) and _tamer.hp == hp, "alterazione: cura il mostro ferito peggio", [_share(BIRD), hp, _tamer.hp])
	_tamer.on_heal_requested(1.0)
	_health.on_squad_healed()
	await _clear()


# --- Live Wire ---

func _test_filo() -> void:
	var live: TechniqueData = _live(BIRD, WIRE)
	var from: Vector2 = _at(BIRD)
	var i: int = _place(from + Vector2(4.0, 0.0))
	await _launch(BIRD, WIRE, from, from + Vector2(8.0, 0.0))
	await _frames(5)
	await _photo("filo")
	_check(_horde._hp[i] < LIFE and _horde._status[i] & Horde.STATUS_CHARGED != 0, "chi è in fila si ferisce e si carica", [_horde._hp[i], _horde._status[i]])
	var hp: float = _horde._hp[i]
	var j: int = _place(from + Vector2(5.0, 0.2))
	await _frames(15)
	_check(_horde._status[j] & Horde.STATUS_CHARGED != 0 and _horde._hp[j] == LIFE and _horde._mark[j] == 0, "chi attraversa dopo si carica e basta", [_horde._status[j], _horde._hp[j], _horde._mark[j]])
	_check(_horde._hp[i] == hp, "e il filo non ferisce di nuovo", [hp, _horde._hp[i]])
	_horde._status[j] &= ~Horde.STATUS_CHARGED
	await _frames(20)
	_check(_horde._status[j] & Horde.STATUS_CHARGED == 0, "una volta sola a testa", _horde._status[j])
	_check(_combat._count_things() == 1, "il filo conta fra le cose della squadra", _combat._count_things())
	await _frames(int(live.duration * 60.0))
	var k: int = _place(from + Vector2(5.0, 0.2))
	await _frames(20)
	_check(_horde._status[k] == 0, "dopo %.0f secondi si spegne" % live.duration, _horde._status[k])
	await _clear()
	_alter(BIRD, WIRE)
	from = _at(BIRD)
	i = _place(from + Vector2(-1.5, 0.0))
	await _launch(BIRD, WIRE, from, from + Vector2(8.0, 0.0))
	await _frames(8)
	await _photo("filo_cerchio")
	_check(_horde._status[i] & Horde.STATUS_CHARGED != 0, "alterazione: un cerchio attorno al mostro", _horde._status[i])
	await _frames(int(live.duration * 60.0))
	await _clear()


# --- Flotsam ---

func _test_onda() -> void:
	var from: Vector2 = _at(JELLY)
	var on_way: Vector2 = from + Vector2(3.0, 0.0)
	await _launch(BIRD, "common/buca", on_way, on_way)
	await _launch(FERRET, "common/buca", on_way + Vector2(0.0, 1.0), on_way + Vector2(0.0, 1.0))
	await _launch(FERRET, "fire/wildfire", on_way + Vector2(1.0, 0.0), on_way + Vector2(1.0, 0.0))
	var aside: Vector2 = from + Vector2(3.0, 9.0)
	await _launch(JELLY, "common/buca", aside, aside)
	await _frames(20)
	var things: int = _combat._count_things()
	var i: int = _place(from + Vector2(1.5, -1.0))
	var left: float = _combat._traps[0][3]
	await _launch(JELLY, WAVE, from, from + Vector2(8.0, 0.0))
	await _frames(8)
	await _photo("onda")
	_check(_combat._traps[0][0].x > on_way.x + 0.5 and _combat._traps[0][0].x < from.x + 7.8, "le cose viaggiano con l'onda", _combat._traps[0][0])
	await _frames(50)
	await _photo("onda_in_fondo")
	var spots: PackedVector2Array = [_combat._traps[0][0], _combat._traps[1][0], _area_center()]
	_check(range(3).all(func(k: int) -> bool: return spots[k].x > from.x + 4.0), "e si fermano in fondo", spots)
	_check(spots[0].distance_to(spots[1]) > 1.0 and spots[0].distance_to(spots[2]) > 1.0, "una accanto all'altra", spots)
	_check(_combat._traps[2][0].is_equal_approx(aside), "quella che l'onda non tocca resta dov'è", _combat._traps[2][0])
	_check(_combat._count_things() == things and _combat._traps[0][3] < left, "niente si perde e niente dura di più", [things, _combat._count_things()])
	_check(_horde._hp[i] < LIFE and _horde._knock[i] == Vector2.ZERO, "i nemici si feriscono, ma non li sposta", _horde._hp[i])
	var there: Vector2 = _combat._traps[0][0]
	i = _place(there)
	await _until(func() -> bool: return _horde._status[i] & Horde.STATUS_STUN != 0)
	_check(_horde._status[i] & Horde.STATUS_STUN != 0, "e la trappola scatta nel posto nuovo", _horde._status[i])
	await _clear()
	_alter(JELLY, WAVE)
	on_way = from + Vector2(5.0, 0.0)
	await _launch(BIRD, "common/buca", on_way, on_way)
	await _launch(JELLY, WAVE, from, from + Vector2(8.0, 0.0))
	await _frames(60)
	_check(_combat._traps[0][0].distance_to(_tamer_at()) < 3.0, "alterazione: le porta vicino al domatore", _combat._traps[0][0].distance_to(_tamer_at()))
	await _clear()


# --- Hit and Run ---

func _test_fuga() -> void:
	# Senza nessuno in riserva torna al suo posto.
	var from: Vector2 = _at(FERRET)
	var at: Vector2 = from + Vector2(4.0, 0.0)
	var i: int = _place(at)
	await _launch(FERRET, RUN, at, at)
	# Il colibrì può pungerlo un attimo prima: si aspetta che ci sia arrivato il furetto.
	await _until(func() -> bool: return _horde._hp[i] < LIFE and _at(FERRET).distance_to(at) < 1.6)
	await _photo("fuga")
	_check(_horde._hp[i] < LIFE and _at(FERRET).distance_to(at) < 1.6, "gli corre addosso e lo colpisce", _at(FERRET).distance_to(at))
	await _clear()
	_check(_reserve.field().has(FERRET) and _at(FERRET).distance_to(from) < 1.0, "riserva vuota: torna al suo posto", [_reserve.field(), _at(FERRET)])
	await _clear()
	await _key(KEY_F8)
	await _key(KEY_F8)
	await _frames(30)
	var bench: PackedInt32Array = _reserve.reserve()
	_check(bench.size() == 2, "ora in riserva ce ne sono due", bench)
	# La mira: chi entra, e G per un altro. Senza nemici non parte.
	await _open_focus()
	i = _place(at)
	await _aim_at(FERRET, RUN, at)
	await _frames(5)
	_check(_aim.card_lines().any(func(line: Array) -> bool: return str(line[0]).contains("Poi entra %s" % _called(bench[0]))), "la mira dice chi entrerà", _aim.card_lines())
	await _press(&"focus_swap")
	await _frames(5)
	_check(_wheel._state == TechniqueWheel.State.CHOSEN and _aim.card_lines().any(func(line: Array) -> bool: return str(line[0]).contains("Poi entra %s" % _called(bench[1]))), "G passa all'altro", _aim.card_lines())
	await _photo("fuga_mira")
	await _point_at(from + Vector2(-5.0, 2.0))
	await _confirm()
	_check(_squad._queue_slots.is_empty(), "senza un nemico sotto la mira non parte", _squad._queue_slots)
	await _point_at(at)
	await _confirm()
	_check(_squad._queue_slots.size() == 1, "col nemico sì", _squad._queue_slots)
	var focus: float = _time.focus
	_launched.clear()
	_time._set_focus_active(false)
	await _until(func() -> bool: return _reserve.reserve().has(FERRET), 900)
	_check(_reserve.field().has(bench[1]) and _reserve.reserve().has(FERRET), "colpisce, esce, ed entra chi si è scelto", [_reserve.field(), _reserve.reserve()])
	_check(_at(bench[1]).distance_to(at) < 2.5, "nel punto del colpo", _at(bench[1]).distance_to(at))
	_check(_time.focus >= focus - 0.01 and _near(_reserve.swap_left(), _reserve.config.swap_recharge_seconds, 1.0), "niente Focus per il cambio, ma la ricarica riparte", [focus, _time.focus, _reserve.swap_left()])
	await _photo("fuga_entrato")
	await _frames(300)
	await _clear()
	# Alterazione, col furetto rimesso in campo.
	_reserve.swap(bench[1], FERRET)
	await _frames(120)
	_alter(FERRET, RUN)
	from = _at(FERRET)
	at = from + Vector2(4.0, 0.0)
	await _ready_again(FERRET)
	i = _place(at)
	await _launch(FERRET, RUN, at, at)
	await _until(func() -> bool: return _reserve.reserve().has(FERRET), 300)
	var entered: int = bench[1] if _reserve.field().has(bench[1]) else bench[0]
	_check(_near(_squad._mixed.fresh_bonus(entered), 0.4, 0.001) and _reserve.swap_left() > _reserve.config.swap_recharge_seconds * 1.4, "alterazione: la prima mossa di chi entra vale +40%, e il cambio si ricarica più piano", [_squad._mixed.fresh_bonus(entered), _reserve.swap_left()])
	await _clear()
	_check(true, "fine")


# --- Aiuti ---

func _file(name: String) -> TechniqueData:
	return load("res://data/moves/%s.tres" % name)


# Quanto toglie al nemico i il primo colpo da più di 8.
func _big_hit(i: int) -> float:
	for n: int in 240:
		var before: float = _horde._hp[i]
		await _frames(1)
		if before - _horde._hp[i] > 8.0:
			return before - _horde._hp[i]
	return 0.0


func _share(monster: int) -> float:
	return _health.life_of(monster) / _health.max_life_of(monster)


func _called(monster: int) -> String:
	return _squad.monsters[monster].name_at(_squad._stage[monster])


# Chi ha il segno (flame o blade) sotto i piedi.
func _marked(sign: String) -> Array:
	return (_game.get_node("MonsterBars") as MonsterBars).shown().filter(func(item: Dictionary) -> bool: return item[sign]).map(func(item: Dictionary) -> int: return item.monster)


# Una specie che resiste all'elemento.
func _resisting(element: TypeData) -> int:
	for k: int in _horde.enemy_types.size():
		if _horde._kind_resist_bits[k] & _horde._type_bit[element] != 0:
			return k
	return 0


func _place_kind(at: Vector2, kind: int) -> int:
	var i: int = _place(at)
	_horde._type[i] = kind
	return i


func _fell(i: int) -> void:
	_horde._state[i] = Horde.STATE_DOWNED
	_horde._down_left[i] = 30.0


func _corrupt(i: int) -> void:
	_horde._status[i] |= Horde.STATUS_CORRUPTED
	_horde._corrupt_left[i] = 20.0


# Il centro dell'incendio.
func _area_center() -> Vector2:
	if not _combat._living.is_empty():
		return _combat._living[0].a
	return _combat._burns[0][0] if not _combat._burns.is_empty() else Vector2.ZERO


func _clear() -> void:
	_combat._burns.clear()
	_combat._living.clear()
	_combat._wires.clear()
	_combat._brambles.clear()
	_combat._mixed._drifts.clear()
	_squad._mixed._sharp.clear()
	_squad._mixed._tell_sharp()
	await super._clear()
