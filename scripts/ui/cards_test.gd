extends Node
## Scena di prova del passo 22: le carte nuove del level-up (+1 livello,
## esperienza, statistica, tecnica). Scrive tutto nel pannello Output.
##
## 1. Offerte simulate: con i mostri ai livelli 1, 5 e 9 chiede alla
##    progressione molte offerte e controlla che i generi escano con le quote
##    dei dati, solo per mostri in squadra, senza doppioni, e che +1 livello ed
##    esperienza escano più spesso per chi è indietro; e che una rimescolata non
##    riproponga le carte appena buttate.
## 2. Carte scelte davvero: apre dei level-up (come il tasto L) e sceglie
##    a turno i generi ancora da provare; dopo ogni scelta controlla l'effetto:
##    +1 livello alza il livello di quel mostro, esperienza lo avvicina al
##    prossimo, statistica cambia solo i numeri di quella statistica di quel
##    mostro, tecnica cambia il suo numero come prima.
## 3. Le 6 statistiche: dà a ogni mostro una carta per ogni statistica e
##    controlla i numeri della squadra (danno, ricarica, area, portata delle
##    tecniche e danno base) e, sulla talpa, misura gli attacchi base (pausa fra
##    due attacchi) e la velocità di movimento prima e dopo.
## Alla fine lascia aperta una schermata delle carte con dentro carte nuove.
## Durante la prova i level-up che arrivano da soli si scelgono da soli.

## Per scegliere e rimescolare come farebbe la schermata delle carte.
signal card_picked(index: int)
signal reroll_requested
## Le carte statistica della parte 3, mandate direttamente alla squadra.
signal card_applied(card: CardData)
## Il domatore non deve morire: qui contano le carte.
signal heal_requested(fraction: float)

enum Phase { WAIT, PICKS, MEASURE_BEFORE, MEASURE_AFTER, SHOW, DONE }

## Offerte simulate nella parte 1.
const SIMULATED_OFFERS: int = 4000
## Scarto ammesso fra frequenza misurata e quota (in quota del totale).
const SHARE_TOLERANCE: float = 0.03
## Quante scelte vere, al massimo, nella parte 2, e quante volte provare ogni genere.
const MAX_PICKS: int = 60
const PICKS_PER_KIND: int = 3
## Secondi di gioco di misura prima e dopo le carte statistica della parte 3.
## La misura continua (fino a MEASURE_MAX_SECONDS) finché non ha almeno
## MIN_GAPS pause fra attacchi e MIN_MOVING_FRAMES frame in movimento: la talpa
## a volte resta ferma a lungo sul lato con più nemici.
const MEASURE_SECONDS: float = 15.0
const MEASURE_MAX_SECONDS: float = 60.0
const MIN_GAPS: int = 3
const MIN_MOVING_FRAMES: int = 20
## Scarto relativo ammesso sui numeri, e sulla velocità misurata.
const NUMBER_TOLERANCE: float = 0.0005
const SPEED_TOLERANCE: float = 0.03
## Sotto questa velocità il mostro è fermo (non si misura).
const STILL_SPEED: float = 0.5
## Lo slot della talpa nella squadra di prova (Scintillo, Gocciolo, Ciottolo).
const MEASURED_SLOT: int = 2
## Le carte generiche dei mostri (+1 livello, esperienza, statistica).
const MONSTER_KINDS: Array[CardData.Kind] = [CardData.Kind.TECHNIQUE, CardData.Kind.STAT, CardData.Kind.LEVEL, CardData.Kind.EXPERIENCE]
const KIND_NAMES: PackedStringArray = ["tecnica", "reazione", "domatore", "+1 livello", "esperienza", "statistica"]

@export var progression: ProgressionSystem
@export var monster_levels: MonsterLevels
@export var stats_config: MonsterStatsConfig
## La carta statistica da cui fare le copie della parte 3.
@export var stat_card: CardData

var _phase: Phase = Phase.WAIT
var _clock: float = 0.0  # secondi di gioco
var _sim_speed: float = 1.0
var _longest_frame: float = 0.0
var _problems: PackedStringArray = PackedStringArray()

# La squadra e quello che si sa di lei dai segnali.
var _monsters: Array[MonsterData] = []
var _live: Array[TechniqueData] = []  # le tecniche in campo della squadra (si aggiornano da sole)
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _tech_base: Array[TechniqueData] = []  # copie dei file con le carte di tecnica applicate dalla prova
var _base_damages: PackedFloat32Array = PackedFloat32Array()
var _names: PackedStringArray = PackedStringArray()
var _sprites: Array[Texture2D] = []
var _levels: PackedInt32Array = PackedInt32Array()
var _xp: PackedFloat32Array = PackedFloat32Array()
var _needed: PackedFloat32Array = PackedFloat32Array()
var _card_growth: PackedFloat32Array = PackedFloat32Array()  # mostro * 6 + statistica

# Parte 2.
var _pending_offer: Array[CardData] = []
var _picks: int = 0
var _tested: Dictionary = {}  # genere -> volte provato
var _stats_seen: Dictionary = {}  # statistiche uscite su carte scelte
var _level_ups_requested: int = 0
# Parte 3: pause fra attacchi base (misurata - attesa) e rapporti di velocità.
var _last_attack_time: float = -1.0
var _expected_gap: float = 0.0
var _gap_slack: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var _speed_ratio: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var _last_positions: PackedVector2Array = PackedVector2Array()
var _measure_start: float = 0.0
# Fine: una schermata con carte nuove.
var _show_rerolls: int = 0


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_clock += sim_delta
	if _phase == Phase.MEASURE_BEFORE or _phase == Phase.MEASURE_AFTER:
		_longest_frame = maxf(_longest_frame, sim_delta)
	match _phase:
		Phase.WAIT:
			if _clock > 0.5 and not _levels.is_empty() and not _names.is_empty():
				_run_simulation()
				_phase = Phase.PICKS
		Phase.PICKS:
			if not _pending_offer.is_empty():
				_pick_for_test()
			elif _done_with_picks():
				_phase = Phase.MEASURE_BEFORE
				_measure_start = _clock
				print("Carte: parte 3, misura della talpa prima delle carte statistica (almeno %.0f s)." % MEASURE_SECONDS)
			elif _level_ups_requested <= _picks:
				_level_ups_requested += 1
				_press_level_up()
		Phase.MEASURE_BEFORE, Phase.MEASURE_AFTER:
			if not _pending_offer.is_empty():
				_pick_first()
			elif _window_done():
				if _phase == Phase.MEASURE_BEFORE:
					_apply_all_stats()
					_phase = Phase.MEASURE_AFTER
					_measure_start = _clock
					_last_attack_time = -1.0
				else:
					_check_measures()
					_report()
					_phase = Phase.SHOW
					_press_level_up()
		Phase.SHOW:
			if not _pending_offer.is_empty():
				_show_new_cards()


# --- Segnali ------------------------------------------------------------------

## Da collegare al segnale techniques_ready della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_live = techniques
	_owner_slots = owner_slots
	_monsters.clear()
	_tech_base.clear()
	for k: int in owners.size():
		var slot: int = owner_slots[k]
		while _monsters.size() <= slot:
			_monsters.append(null)
		_monsters[slot] = owners[k]
		# Il file della mossa nel posto k (dal passo M4 le mosse stanno nei
		# posti della squadra, non più negli stadi).
		_tech_base.append(techniques[k].source_file().duplicate() as TechniqueData)
	_card_growth.resize(_monsters.size() * MonsterData.STAT_NAMES.size())
	_card_growth.fill(0.0)


## Da collegare al segnale base_damages_changed della squadra.
func on_base_damages_changed(damages: PackedFloat32Array) -> void:
	_base_damages = damages


## Da collegare al segnale monster_names_changed della squadra.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names


## Da collegare al segnale monster_sprites_changed della squadra.
func on_monster_sprites_changed(sprites: Array[Texture2D]) -> void:
	_sprites = sprites


## Da collegare al segnale level_changed dei Livelli dei mostri.
func on_monster_level_changed(monster: int, level: int, xp: float, needed: float) -> void:
	if _levels.size() <= monster:
		_levels.resize(monster + 1)
		_xp.resize(monster + 1)
		_needed.resize(monster + 1)
	_levels[monster] = level
	_xp[monster] = xp
	_needed[monster] = needed


## Da collegare al segnale hp_changed del domatore: sotto metà vita lo cura.
func on_tamer_hp_changed(hp: int, max_hp: int) -> void:
	if hp * 2 < max_hp:
		heal_requested.emit(1.0)


## Da collegare al segnale run_ended del sistema Run: la prova non deve finire prima.
func on_run_ended(survived: bool, elapsed: float) -> void:
	if _phase != Phase.DONE and _phase != Phase.SHOW:
		_expect(false, "la run è finita durante la prova (%s a %.0f s)" % ["vinta" if survived else "persa", elapsed])


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale cards_offered della progressione: la scelta si fa
## al frame dopo (la progressione sta ancora annunciando).
func on_cards_offered(_level: int, cards: Array[CardData], _targets: PackedStringArray, _rerolls_left: int) -> void:
	_pending_offer = cards.duplicate()


## Da collegare al segnale card_applied della progressione: la prova tiene il
## suo conto delle carte di tecnica e statistica, per sapere i numeri attesi.
func on_card_applied(card: CardData) -> void:
	_track_card(card)


## Da collegare al segnale base_area_attack_fired della squadra: le pause fra
## due attacchi base della talpa, confrontate con quella attesa.
func on_base_area_attack_fired(_shape: TechniqueData.Shape, _a: Vector2, _b: Vector2, _size: float, attack: AttackInfo) -> void:
	if attack.source != MEASURED_SLOT or (_phase != Phase.MEASURE_BEFORE and _phase != Phase.MEASURE_AFTER):
		return
	var window: int = 0 if _phase == Phase.MEASURE_BEFORE else 1
	if _last_attack_time >= 0.0:
		_gap_slack[window].append(_clock - _last_attack_time - _expected_gap)
	_last_attack_time = _clock
	_expected_gap = _monsters[MEASURED_SLOT].base_attack_interval / _mult(MEASURED_SLOT, MonsterData.Stat.ATTACK_SPEED)


## Da collegare al segnale monster_positions_changed della squadra: la
## velocità della talpa, confrontata con quella attesa.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	var sim_delta: float = get_process_delta_time() * _sim_speed
	if (_phase == Phase.MEASURE_BEFORE or _phase == Phase.MEASURE_AFTER) and _last_positions.size() == positions.size() and sim_delta > 0.0:
		var speed: float = positions[MEASURED_SLOT].distance_to(_last_positions[MEASURED_SLOT]) / sim_delta
		if speed > STILL_SPEED:
			var expected: float = _monsters[MEASURED_SLOT].move_speed * _mult(MEASURED_SLOT, MonsterData.Stat.MOVE_SPEED)
			_speed_ratio[0 if _phase == Phase.MEASURE_BEFORE else 1].append(speed / expected)
	_last_positions = positions.duplicate()


# --- Parte 1: offerte simulate ---------------------------------------------------

func _run_simulation() -> void:
	# I mostri a livelli diversi: Scintillo 1, Gocciolo 5, Ciottolo 9.
	monster_levels.add_levels(1, 4)
	monster_levels.add_levels(2, 8)
	_expect(_levels[0] == 1 and _levels[1] == 5 and _levels[2] == 9, "livelli di partenza %s invece di 1, 5, 9" % str(_levels))
	var kind_counts: PackedInt32Array = PackedInt32Array()
	kind_counts.resize(CardData.Kind.size())
	kind_counts.fill(0)
	var helped: Array[PackedInt32Array] = [PackedInt32Array([0, 0, 0]), PackedInt32Array([0, 0, 0])]  # livello, esperienza
	var stat_counts: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0])
	var total: int = 0
	var bad_size: int = 0
	var duplicates: int = 0
	var outsiders: int = 0
	for n: int in SIMULATED_OFFERS:
		var offer: Array[CardData] = progression._draw([])
		if offer.size() != 3:
			bad_size += 1
		for k: int in offer.size():
			var card: CardData = offer[k]
			total += 1
			kind_counts[card.kind] += 1
			for m: int in k:
				if offer[m].source() == card.source() and offer[m].monster == card.monster:
					duplicates += 1
			if card.is_monster_card() and not _is_right_monster(card):
				outsiders += 1
			if not card.is_monster_card() and card.monster != -1:
				outsiders += 1
			match card.kind:
				CardData.Kind.LEVEL:
					helped[0][card.monster] += 1
				CardData.Kind.EXPERIENCE:
					helped[1][card.monster] += 1
				CardData.Kind.STAT:
					stat_counts[card.stat] += 1
	_expect(bad_size == 0, "%d offerte senza 3 carte" % bad_size)
	_expect(duplicates == 0, "%d doppioni nella stessa offerta" % duplicates)
	_expect(outsiders == 0, "%d carte con il mostro sbagliato o fuori squadra" % outsiders)
	print("Carte: parte 1, %d offerte simulate (%d carte)." % [SIMULATED_OFFERS, total])
	var shares: PackedFloat32Array = progression._kind_shares()
	for kind: int in CardData.Kind.size():
		var measured: float = float(kind_counts[kind]) / total
		print("  %-11s quota %.3f, uscita %.3f" % [KIND_NAMES[kind], shares[kind], measured])
		_expect(absf(measured - shares[kind]) <= SHARE_TOLERANCE, "%s esce il %.3f invece del %.3f" % [KIND_NAMES[kind], measured, shares[kind]])
	var monster_total: float = float(kind_counts[0] + kind_counts[3] + kind_counts[4] + kind_counts[5]) / total
	print("  carte di un mostro in tutto: %.3f (quota %.2f)" % [monster_total, progression.config.monster_share])
	for which: int in 2:
		var counts: PackedInt32Array = helped[which]
		print("  %s per mostro (livelli 1, 5, 9): %d, %d, %d" % [["+1 livello", "esperienza"][which], counts[0], counts[1], counts[2]])
		_expect(counts[0] > counts[1] and counts[1] > counts[2], "%s non aiuta di più chi è indietro: %s" % [["+1 livello", "esperienza"][which], str(counts)])
	print("  statistiche uscite: %s" % str(stat_counts))
	for stat: int in stat_counts.size():
		_expect(stat_counts[stat] > 0, "la statistica %s non esce mai" % MonsterData.STAT_NAMES[stat])
	# Rimescolata: le carte buttate non tornano (ce ne sono abbastanza altre).
	var returned: int = 0
	for n: int in 300:
		var thrown: Array[CardData] = progression._draw([])
		for card: CardData in progression._draw(thrown):
			for old: CardData in thrown:
				if old.source() == card.source() and old.monster == card.monster:
					returned += 1
	_expect(returned == 0, "%d carte buttate riproposte subito dopo la rimescolata" % returned)
	print("  rimescolate simulate: %d carte buttate riproposte (atteso 0)." % returned)


# La carta di un mostro dice uno slot della squadra, col suo nome e sprite di
# adesso; la carta di tecnica va al mostro che ha la tecnica.
func _is_right_monster(card: CardData) -> bool:
	if card.monster < 0 or card.monster >= _monsters.size():
		return false
	if card.monster_name != _names[card.monster] or card.monster_sprite != _sprites[card.monster]:
		return false
	if card.kind == CardData.Kind.TECHNIQUE:
		return _moves_of(card.monster).has(card.technique)
	return card.monster_level == _levels[card.monster]


# --- Parte 2: carte scelte davvero ---------------------------------------------

func _done_with_picks() -> bool:
	if _picks >= MAX_PICKS:
		return true
	for kind: CardData.Kind in MONSTER_KINDS:
		if _tested.get(kind, 0) < PICKS_PER_KIND:
			return false
	return true


func _pick_for_test() -> void:
	var offer: Array[CardData] = _pending_offer
	_pending_offer = []
	# Prima il genere provato meno volte (fra quelli dei mostri), se c'è.
	var index: int = 0
	var best: int = 1000
	for k: int in offer.size():
		if offer[k].is_monster_card() and _tested.get(offer[k].kind, 0) < best:
			best = _tested.get(offer[k].kind, 0)
			index = k
	var card: CardData = offer[index]
	var before: Dictionary = _snapshot()
	if card.kind == CardData.Kind.TECHNIQUE:
		var live: TechniqueData = _live_of(card.technique, card.monster)
		before.technique_value = float(live.get(card.property)) if live != null else 0.0
	_picks += 1
	card_picked.emit(index)
	var after: Dictionary = _snapshot()
	_tested[card.kind] = _tested.get(card.kind, 0) + 1
	_check_pick(card, before, after)
	_check_consistency("dopo la carta %s" % card.log_name())


func _pick_first() -> void:
	_pending_offer = []
	card_picked.emit(0)


func _check_pick(card: CardData, before: Dictionary, after: Dictionary) -> void:
	var slot: int = card.monster
	var line: String = "  scelta %-34s" % card.log_name()
	match card.kind:
		CardData.Kind.LEVEL:
			var ok: bool = after.levels[slot] == before.levels[slot] + card.levels
			for other: int in _levels.size():
				if other != slot and after.levels[other] != before.levels[other]:
					ok = false
			_expect(ok, "+1 livello a %s: livelli %s -> %s" % [card.monster_name, str(before.levels), str(after.levels)])
			print("%s livello %d -> %d" % [line, before.levels[slot], after.levels[slot]])
		CardData.Kind.EXPERIENCE:
			var amount: float = before.needed[slot] * card.level_fraction
			var expected_xp: float = before.xp[slot] + amount
			var expected_level: int = before.levels[slot]
			if expected_xp >= before.needed[slot]:
				expected_xp -= before.needed[slot]
				expected_level += 1
			var ok: bool = after.levels[slot] == expected_level and absf(after.xp[slot] - expected_xp) < 0.01
			_expect(ok, "esperienza a %s: liv. %d esp. %.1f invece di liv. %d esp. %.1f" % [card.monster_name, after.levels[slot], after.xp[slot], expected_level, expected_xp])
			print("%s +%.1f esperienza: liv. %d esp. %.1f/%.0f -> liv. %d esp. %.1f" % [line, amount, before.levels[slot], before.xp[slot], before.needed[slot], after.levels[slot], after.xp[slot]])
		CardData.Kind.STAT:
			_stats_seen[card.stat] = true
			_check_stat_change(card.monster, card.stat, before, after, line)
		CardData.Kind.TECHNIQUE:
			var k: int = _live.find(_live_of(card.technique, slot))
			var old_value: float = before.technique_value
			var new_value: float = float(_live[k].get(card.property)) if k != -1 else 0.0
			var ok: bool = is_equal_approx(new_value, old_value * card.multiplier) if card.add == 0.0 else is_equal_approx(new_value, old_value + card.add)
			_expect(k != -1 and _owner_slots[k] == slot, "la carta %s non va al mostro della tecnica" % card.log_name())
			_expect(ok, "%s: %s %.3f -> %.3f" % [card.log_name(), card.property, old_value, new_value])
			print("%s %s %.2f -> %.2f" % [line, card.property, old_value, new_value])
		_:
			print("%s (reazione o domatore)" % line)


# Una carta statistica: cambiano solo i numeri di quella statistica e di quel
# mostro, del rapporto atteso (crescita di livello e carte si sommano).
func _check_stat_change(slot: int, stat: MonsterData.Stat, before: Dictionary, after: Dictionary, line: String) -> void:
	var old_mult: float = before.mult[slot * 6 + stat]
	var new_mult: float = _mult(slot, stat)
	var changed: PackedStringArray = PackedStringArray()
	var keys: PackedStringArray = before.numbers.keys()
	for key: String in keys:
		var a: float = before.numbers[key]
		var b: float = after.numbers[key]
		if absf(b - a) > absf(a) * NUMBER_TOLERANCE:
			changed.append(key)
	var expected: PackedStringArray = _numbers_of(slot, stat, before.numbers)
	changed.sort()
	expected.sort()
	_expect(changed == expected, "statistica %s a %s: cambiati %s invece di %s" % [MonsterData.STAT_NAMES[stat], _names[slot], str(changed), str(expected)])
	var shown: String = ""
	if not expected.is_empty():
		shown = "%s %.3f -> %.3f" % [expected[0], before.numbers[expected[0]], after.numbers[expected[0]]]
	print("%s moltiplicatore %.3f -> %.3f; numeri cambiati: %d (attesi %d) %s" % [line, old_mult, new_mult, changed.size(), expected.size(), shown])


# I numeri della squadra che dipendono dalla statistica stat del mostro slot.
func _numbers_of(slot: int, stat: MonsterData.Stat, numbers: Dictionary) -> PackedStringArray:
	var list: PackedStringArray = PackedStringArray()
	var props: PackedStringArray = []
	match stat:
		MonsterData.Stat.POWER:
			props = ["damage", "damage_per_second", "burn_damage_per_second", "bleed_damage_per_second"]
			list.append("base_damage/%d" % slot)
		MonsterData.Stat.COOLDOWN:
			props = ["cooldown"]
		MonsterData.Stat.AREA:
			props = ["radius", "width", "angle_degrees"]
		MonsterData.Stat.REACH:
			props = ["attack_range", "chain_range"]
		MonsterData.Stat.MOVE_SPEED:
			props = ["dash_speed"]
	for k: int in _live.size():
		if _owner_slots[k] != slot:
			continue
		for prop: String in props:
			var key: String = "%d/%s" % [k, prop]
			if numbers.has(key) and absf(numbers[key]) > 0.0:
				# Un cono già a 360 gradi non si allarga più.
				if prop == "angle_degrees" and numbers[key] >= 360.0:
					continue
				list.append(key)
	return list


func _snapshot() -> Dictionary:
	var numbers: Dictionary = {}
	for k: int in _live.size():
		for prop: String in ["damage", "damage_per_second", "burn_damage_per_second", "bleed_damage_per_second", "cooldown", "radius", "width", "angle_degrees", "attack_range", "chain_range", "dash_speed"]:
			numbers["%d/%s" % [k, prop]] = float(_live[k].get(prop))
	for i: int in _base_damages.size():
		numbers["base_damage/%d" % i] = _base_damages[i]
	var mult: PackedFloat32Array = PackedFloat32Array()
	for i: int in _monsters.size():
		for stat: int in 6:
			mult.append(_mult(i, stat as MonsterData.Stat))
	var snapshot: Dictionary = {numbers = numbers, levels = _levels.duplicate(), xp = _xp.duplicate(), needed = _needed.duplicate(), mult = mult}
	return snapshot


# La tecnica in campo che viene dal file technique, del mostro slot.
func _live_of(technique: TechniqueData, slot: int) -> TechniqueData:
	for k: int in _live.size():
		if _owner_slots[k] == slot and _live[k].source_file() == technique:
			return _live[k]
	return null


# Le mosse (i file) che il mostro slot ha nei suoi posti.
func _moves_of(slot: int) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for k: int in _live.size():
		if _owner_slots[k] == slot:
			list.append(_live[k].source_file())
	return list


func _track_card(card: CardData) -> void:
	match card.kind:
		CardData.Kind.STAT:
			_card_growth[card.monster * 6 + card.stat] += card.stat_bonus
		CardData.Kind.TECHNIQUE:
			var live: TechniqueData = _live_of(card.technique, card.monster)
			var k: int = _live.find(live)
			if k != -1:
				_tech_base[k].set(card.property, card.apply_to(_tech_base[k].get(card.property)))


# Tutti i numeri in campo tornano con quelli attesi: file + carte di tecnica,
# per il moltiplicatore della statistica (scala, livello e carte statistica).
func _check_consistency(when: String) -> void:
	for k: int in _live.size():
		var slot: int = _owner_slots[k]
		var tb: TechniqueData = _tech_base[k]
		var live: TechniqueData = _live[k]
		var power: float = _mult(slot, MonsterData.Stat.POWER)
		var area: float = _mult(slot, MonsterData.Stat.AREA)
		_expect_close(live.damage, tb.damage * power, "%s: danno di %s" % [when, live.display_name])
		_expect_close(live.cooldown, tb.cooldown / _mult(slot, MonsterData.Stat.COOLDOWN), "%s: ricarica di %s" % [when, live.display_name])
		_expect_close(live.attack_range, tb.attack_range * _mult(slot, MonsterData.Stat.REACH), "%s: gittata di %s" % [when, live.display_name])
		_expect_close(live.radius, tb.radius * area, "%s: raggio di %s" % [when, live.display_name])
		_expect_close(live.width, tb.width * area, "%s: larghezza di %s" % [when, live.display_name])
		_expect_close(live.dash_speed, tb.dash_speed * _mult(slot, MonsterData.Stat.MOVE_SPEED), "%s: velocità dello scatto di %s" % [when, live.display_name])
	for i: int in _base_damages.size():
		_expect_close(_base_damages[i], _monsters[i].base_damage * _mult(i, MonsterData.Stat.POWER), "%s: danno base di %s" % [when, _names[i]])


# --- Parte 3: le 6 statistiche ---------------------------------------------------

func _apply_all_stats() -> void:
	print("Carte: parte 3, una carta per ogni statistica a ogni mostro.")
	for slot: int in _monsters.size():
		for stat: int in 6:
			var card: CardData = stat_card.make_offer(slot, _names[slot], _sprites[slot], _levels[slot])
			card.stat = stat as MonsterData.Stat
			var before: Dictionary = _snapshot()
			_track_card(card)
			card_applied.emit(card)
			var after: Dictionary = _snapshot()
			_check_stat_change(slot, card.stat, before, after, "  %s %s +%d%%" % [_names[slot], MonsterData.STAT_NAMES[stat], roundi(card.stat_bonus * 100.0)])
	_check_consistency("dopo le carte statistica")


func _window_done() -> bool:
	var elapsed: float = _clock - _measure_start
	var window: int = 0 if _phase == Phase.MEASURE_BEFORE else 1
	var enough: bool = _gap_slack[window].size() >= MIN_GAPS and _speed_ratio[window].size() >= MIN_MOVING_FRAMES
	return elapsed >= MEASURE_MAX_SECONDS or (elapsed >= MEASURE_SECONDS and enough)


func _check_measures() -> void:
	print("Carte: misure della talpa (%s), prima e dopo le carte Velocità d'attacco e Velocità di movimento:" % _names[MEASURED_SLOT])
	for window: int in 2:
		var slack: PackedFloat32Array = _gap_slack[window]
		var ratios: PackedFloat32Array = _speed_ratio[window]
		var when: String = ["prima", "dopo"][window]
		_expect(slack.size() >= MIN_GAPS, "%s: troppo pochi attacchi base misurati (%d)" % [when, slack.size()])
		_expect(ratios.size() >= MIN_MOVING_FRAMES, "%s: troppo poco movimento misurato (%d frame)" % [when, ratios.size()])
		if slack.size() < MIN_GAPS or ratios.size() < MIN_MOVING_FRAMES:
			continue
		var smallest: float = INF
		for value: float in slack:
			smallest = minf(smallest, value)
		var sorted_ratios: PackedFloat32Array = ratios.duplicate()
		sorted_ratios.sort()
		var median: float = sorted_ratios[sorted_ratios.size() / 2]
		print("  %s: %d pause fra attacchi, la più corta supera l'attesa di %.3f s (un frame è %.3f s); velocità misurata / attesa %.3f su %d frame" % [when, slack.size(), smallest, _longest_frame, median, ratios.size()])
		_expect(smallest >= -0.001 and smallest <= _longest_frame + 0.001, "%s: pausa fra attacchi diversa dall'attesa di %.3f s" % [when, smallest])
		_expect(absf(median - 1.0) <= SPEED_TOLERANCE, "%s: velocità %.3f di quella attesa" % [when, median])


# --- Fine: la schermata con le carte nuove ----------------------------------------

func _show_new_cards() -> void:
	var offer: Array[CardData] = _pending_offer
	_pending_offer = []
	var new_kinds: Dictionary = {}
	for card: CardData in offer:
		if card.kind == CardData.Kind.LEVEL or card.kind == CardData.Kind.EXPERIENCE or card.kind == CardData.Kind.STAT:
			new_kinds[card.kind] = true
	if new_kinds.size() < 2 and _show_rerolls < 2:
		_show_rerolls += 1
		reroll_requested.emit()
		return
	var names: PackedStringArray = PackedStringArray()
	for card: CardData in offer:
		names.append(card.log_name())
	print("Carte: schermata lasciata aperta con %s." % ", ".join(names))
	_phase = Phase.DONE


# --- Aiuti ------------------------------------------------------------------------

# Il moltiplicatore atteso della statistica stat del mostro slot: scala da 1 a
# 5, crescita per livello e carte statistica, sommate.
func _mult(slot: int, stat: MonsterData.Stat) -> float:
	var data: MonsterData = _monsters[slot]
	var value: float = stats_config.scale_multipliers[data.stat_value(stat)]
	var growth: float = 0.0
	var level: int = _levels[slot] if slot < _levels.size() else 1
	if level > 1:
		var main: bool = stat == data.growth_main_a or stat == data.growth_main_b
		growth = (stats_config.growth_main_per_level if main else stats_config.growth_other_per_level) * (level - 1)
	return value * (1.0 + growth + _card_growth[slot * 6 + stat])


func _press_level_up() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = &"debug_level_up"
	event.pressed = true
	Input.parse_input_event(event)


func _expect_close(value: float, expected: float, what: String) -> void:
	_expect(absf(value - expected) <= maxf(absf(expected) * NUMBER_TOLERANCE, 0.0001), "%s %.4f invece di %.4f" % [what, value, expected])


func _expect(ok: bool, failure: String) -> void:
	if not ok:
		_problems.append(failure)
		push_error("Carte: " + failure)


func _report() -> void:
	var tried: PackedStringArray = PackedStringArray()
	for kind: int in CardData.Kind.size():
		tried.append("%s %d" % [KIND_NAMES[kind], _tested.get(kind, 0)])
	print("Carte: parte 2, %d carte scelte davvero (%s); statistiche uscite su carte scelte: %d di 6." % [_picks, ", ".join(tried), _stats_seen.size()])
	for kind: CardData.Kind in MONSTER_KINDS:
		_expect(_tested.get(kind, 0) > 0, "nessuna carta %s scelta" % KIND_NAMES[kind])
	if _problems.is_empty():
		print("Carte nuove: tutto come previsto.")
	else:
		push_error("Carte nuove: %d problemi." % _problems.size())
