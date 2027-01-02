class_name ZonesRelics
extends Node
## I cimeli (docs/PIANO_ZONE.md, sezione 3): dopo ogni guardiano se ne sceglie uno fra tre, a un
## altare (ZonesAltars). Qui stanno il sorteggio delle offerte (dal codice della partita) e
## gli orologi delle regole che cambiano; chi conosce una regola la applica quando riceve
## il segnale. Quello che un cimelio fa nell'orda sta in ZonesHorde, nei branchi in
## ZonesPack, nel duello in DuelRelics.

## Mentre si sceglie il gioco è fermo.
signal choice_changed(active: bool)
signal relics_offered(offers: Array[RelicData], from: String)
## Il viandante: quale si dà fra quelli che si hanno; com'è finita; cosa hanno preso i ladri
## (null = niente); quelli spenti, che si hanno ma non valgono.
signal trade_offered(owned: Array[RelicData])
## Subito prima di trade_offered: cosa può dire invece ("" = si sa già tutto). E lo dice.
signal secret_offered(what: String)
signal secret_wanted
signal trade_ended(how: ZonesEvents.Trade)
signal relic_stolen(relic: RelicData)
signal relics_dimmed(lost: Array[RelicData])
## Il cimelio scelto a un altare: gli resta sopra.
signal relic_placed(altar: int, relic: RelicData)
## Quelli presi, in ordine.
signal relics_changed(owned: Array[RelicData])
signal told(what: String, more: String, color: Color)
## Clessidra crepata: per il Tempo e per la lista del Focus.
signal first_free_changed(active: bool)
signal regen_changed(share: float)
## Tre corde.
signal focus_granted(amount: float)
## Coda di cometa: l'area riparte, e il suo disegno.
signal echo_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo)
signal strike_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet)
## Vetro di fulmine: la prossima reazione scoppia due volte.
signal double_armed
## Per la squadra: quanto danno fa in più, quanto attacca più in fretta, tutte le mosse
## pronte, il mostro cavalcato attacca, una mossa gratis a chi è appena entrato.
signal power_changed(factor: float)
signal haste_changed(factor: float)
signal recharge_wanted
signal rider_fights_changed(active: bool)
signal free_launch_wanted(monster: int)
## Stivali del viandante.
signal charge_granted(amount: float)
## Stendardo rubato: tutti a terra attorno a questo punto.
signal wave_wanted(center: Vector2, radius: float)
## Seme testardo: gli elementi della squadra in campo, per scegliere il segno del boss.
signal seed_elements_changed(elements: Array[TypeData])

@export var config: ZonesConfig

## Sotto questa velocità il domatore è fermo; un passo più lungo di così è uno spostamento.
const STILL_SPEED: float = 0.4
const LONGEST_STEP: float = 3.0
## Ogni quanta carica dell'All-Out si avvisa.
const CHARGE_STEP: float = 0.5
const NO_ALTAR: int = -1
## Da dove viene un cimelio che non è di un guardiano.
const TRADER: String = "Dal viandante"
const THIEVES: String = "Dal sacco dei ladri"

var owned: Array[RelicData] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
# L'altare a cui si sta scegliendo (NO_ALTAR = nessuno: è il viandante).
var _altar: int = NO_ALTAR
# Lo scambio col viandante è aperto; quello appena dato, che non torna fra i tre; quelli presi
# dai ladri, spenti.
var _trading: bool = false
var _barred: RelicData
var _secret: String = ""
var _lost: Array[RelicData] = []
var _offers: Array[RelicData] = []
var _choosing: bool = false
var _over: bool = false
var _sim_speed: float = 1.0
# La squadra: tecniche, di chi sono, chi è in campo, chi in riserva, chi è a terra.
var _techniques: Array[TechniqueData] = []
var _owners: PackedInt32Array = PackedInt32Array()
var _field: PackedInt32Array = PackedInt32Array()
var _reserve: PackedInt32Array = PackedInt32Array()
var _places: int = 0
var _down: Dictionary[int, bool] = {}
var _pack: int = 0
var _errands_done: PackedByteArray = PackedByteArray()
# La raffica in corso: quante mosse, di che elementi, e quella che si ripeterà.
var _burst: int = 0
var _elements: Array[TypeData] = []
var _strung: bool = false
var _third: TechniqueData
var _areas: Array = []
var _echoes: Array = []
# Il domatore: dov'era, quanto ha corso, da quanto è fermo.
var _tamer: Vector2 = Vector2.INF
var _stepped: float = 0.0
var _still: float = 0.0
var _ridden: int = -1
var _charge: float = 0.0
var _hasty: bool = false
var _bold: bool = false
var _defeated: int = 0
var _wave_at: int = 0


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	if sim_delta <= 0.0 or owned.is_empty():
		return
	_repeat_third(sim_delta)
	_watch_steps(sim_delta)


func owns(kind: RelicData.Kind) -> bool:
	return RelicData.find(owned, kind) != null


## Quelli fra cui si sta scegliendo (vuoto = la scelta è chiusa).
func offers() -> Array[RelicData]:
	return _offers


# --- La scelta --------------------------------------------------------------------------

## Da ZonesAltars: si sceglie a questo altare. I tre nascono adesso, così servono adesso.
func on_altar_opened(altar: int, from: String) -> void:
	if _over or _choosing or _trading or not _offers.is_empty():
		return
	_altar = altar
	_offer(from)


func _offer(from: String) -> void:
	_offers = pick()
	if _offers.is_empty():
		told.emit("Nessun cimelio ti serve adesso", "Torna più tardi", Color.WHITE)
		return
	choice_changed.emit(true)
	relics_offered.emit(_offers, from)


## Le offerte di adesso: non prese, che possono servire, mai tutte della stessa famiglia.
func pick() -> Array[RelicData]:
	var bag: Array[RelicData] = []
	for relic: RelicData in config.relics:
		if not owned.has(relic) and not _lost.has(relic) and relic != _barred and can_serve(relic):
			bag.append(relic)
	for k: int in range(bag.size() - 1, 0, -1):
		var other: int = _rng.randi() % (k + 1)
		var kept: RelicData = bag[k]
		bag[k] = bag[other]
		bag[other] = kept
	var found: Array[RelicData] = []
	for relic: RelicData in bag:
		if found.size() < config.relic_choices \
				and found.filter(func(taken: RelicData) -> bool: return taken.family == relic.family).size() < config.relic_same_family:
			found.append(relic)
	return found


## Se alla squadra di adesso il cimelio può servire.
func can_serve(relic: RelicData) -> bool:
	match relic.kind:
		RelicData.Kind.WHISTLE:
			return not _reserve.is_empty()
		RelicData.Kind.HORN:
			return _pack > 0 or _packs_left()
		RelicData.Kind.STRINGS:
			return _field_elements(true).size() >= relic.count
		RelicData.Kind.COMET:
			return _techniques.filter(func(move: TechniqueData) -> bool: return move.strikes_at_launch()).size() >= relic.count
		RelicData.Kind.MORTAR, RelicData.Kind.GLASS, RelicData.Kind.SEED:
			return _field_elements(true).size() >= 2
	return true


func _packs_left() -> bool:
	for k: int in _errands_done.size():
		if _errands_done[k] == 0 and config.errands[k].kind == ZonesErrandData.Kind.PACK:
			return true
	return false


# Gli elementi delle mosse (o dei mostri) in campo.
func _field_elements(of_moves: bool) -> Array[TypeData]:
	var found: Array[TypeData] = []
	for k: int in _techniques.size():
		if ReserveSystem.is_out(_field, _owners[k]):
			continue
		var element: TypeData = _techniques[k].type if of_moves else _monster_elements.get(_owners[k])
		if element != null and not found.has(element):
			found.append(element)
	return found


var _monster_elements: Dictionary[int, TypeData] = {}


## Dalla schermata: il cimelio scelto.
func on_relic_picked(index: int) -> void:
	if index < 0 or index >= _offers.size():
		return
	var relic: RelicData = _offers[index]
	_offers = []
	_barred = null
	choice_changed.emit(false)
	take(relic)
	if _altar != NO_ALTAR:
		relic_placed.emit(_altar, relic)
	_altar = NO_ALTAR
	if _trading:
		_trading = false
		trade_ended.emit(ZonesEvents.Trade.DONE)


# --- Il viandante e i ladri ---------------------------------------------------------------

## Dagli eventi: si apre lo scambio. Se non ha niente che serva, non si perde niente.
func on_trade_wanted() -> void:
	if _over or _choosing or owned.is_empty() or not _offers.is_empty():
		return
	if pick().is_empty():
		trade_ended.emit(ZonesEvents.Trade.NOTHING)
		return
	_trading = true
	choice_changed.emit(true)
	secret_offered.emit(_secret)
	trade_offered.emit(owned.duplicate())


## Dalla schermata: quale si dà (-1 = ci si ripensa). Poi se ne sceglie un altro.
func on_relic_given(index: int) -> void:
	if not _trading:
		return
	if index < 0 or index >= owned.size():
		_trading = false
		choice_changed.emit(false)
		trade_ended.emit(ZonesEvents.Trade.LEFT)
		return
	_barred = owned[index]
	drop(_barred)
	_offer(TRADER)


## Dalla schermata: niente scambio, un segreto.
func on_secret_picked() -> void:
	if not _trading or _secret.is_empty():
		return
	_trading = false
	choice_changed.emit(false)
	secret_wanted.emit()
	trade_ended.emit(ZonesEvents.Trade.DONE)


## Da ZonesReveal: cosa non si sa ancora della tana.
func on_sight_changed(sight: ZonesReveal.Sight) -> void:
	_secret = "chi c'è nella tana" if sight.is_shadow else "la sua regola e i suoi attacchi" if sight.attacks.is_empty() else ""


## Dagli eventi: il viandante riporta quello che avevano preso i ladri.
func on_relic_brought() -> void:
	_find_lost()


## Dagli eventi: i ladri ne prendono uno a caso.
func on_theft_wanted() -> void:
	if owned.is_empty():
		relic_stolen.emit(null)
		return
	var relic: RelicData = owned[_rng.randi() % owned.size()]
	_lost.append(relic)
	drop(relic)
	relics_dimmed.emit(_lost.duplicate())
	relic_stolen.emit(relic)


## Dagli eventi: ladri battuti. Il cimelio torna; per sceglierne un altro si alza un altare.
func on_loot_won() -> void:
	_find_lost()


## Una roccaforte è libera: chi era spento torna a valere.
func on_stronghold_freed(_index: int) -> void:
	_find_lost()


func _find_lost() -> void:
	var back: Array[RelicData] = _lost
	_lost = []
	if back.is_empty():
		return
	relics_dimmed.emit(_lost.duplicate())
	for relic: RelicData in back:
		take(relic)


## Un cimelio non c'è più: quello che cambiava torna com'era.
func drop(relic: RelicData) -> void:
	owned.erase(relic)
	relics_changed.emit(owned.duplicate())
	match relic.kind:
		RelicData.Kind.HOURGLASS:
			first_free_changed.emit(false)
			regen_changed.emit(1.0)
		RelicData.Kind.SADDLE:
			rider_fights_changed.emit(false)
		RelicData.Kind.STAFF:
			_hasty = false
			haste_changed.emit(1.0)
		RelicData.Kind.CHAIR:
			_bold = false
			power_changed.emit(1.0)


## Il cimelio è preso: comincia a valere.
func take(relic: RelicData) -> void:
	owned.append(relic)
	relics_changed.emit(owned.duplicate())
	told.emit(relic.display_name, relic.sentence, relic.color)
	match relic.kind:
		RelicData.Kind.HOURGLASS:
			first_free_changed.emit(true)
			regen_changed.emit(relic.amount)
		RelicData.Kind.GLASS:
			double_armed.emit()
		RelicData.Kind.SADDLE:
			rider_fights_changed.emit(true)
		RelicData.Kind.BANNER:
			_wave_at = _defeated + relic.count
		RelicData.Kind.CHAIR:
			_weigh_chair()
		RelicData.Kind.SEED:
			_tell_elements()


# --- Le regole --------------------------------------------------------------------------

# Coda di cometa: la terza mossa ha colpito in questo fotogramma; fra poco si ripete.
func _repeat_third(sim_delta: float) -> void:
	if _third != null:
		for area: Array in _areas:
			if (area[4] as AttackInfo).technique == _third:
				_echoes.append(area)
		if not _echoes.is_empty() and (_echoes[-1][4] as AttackInfo).technique == _third:
			_third = null
	_areas.clear()
	for k: int in range(_echoes.size() - 1, -1, -1):
		var area: Array = _echoes[k]
		area[5] -= sim_delta
		if area[5] > 0.0:
			continue
		_echoes.remove_at(k)
		var attack: AttackInfo = area[4]
		echo_requested.emit(area[0], area[1], area[2], area[3], attack)
		strike_shown.emit(area[0], area[1], area[2], area[3], attack.attack_type.color if attack.attack_type != null else Color.WHITE, attack.technique.vfx, attack.technique.vfx_sheet)


# Fermo o in corsa: Bastone del pastore e Stivali del viandante.
func _watch_steps(sim_delta: float) -> void:
	var staff: RelicData = RelicData.find(owned, RelicData.Kind.STAFF)
	if staff != null:
		_still = _still + sim_delta if _stepped < STILL_SPEED * sim_delta and _ridden < 0 else 0.0
		var hasty: bool = _still >= staff.seconds
		if hasty != _hasty:
			_hasty = hasty
			haste_changed.emit(1.0 + staff.amount if hasty else 1.0)
	var boots: RelicData = RelicData.find(owned, RelicData.Kind.BOOTS)
	if boots != null:
		_charge += _stepped * boots.amount
		if _charge >= CHARGE_STEP:
			charge_granted.emit(_charge)
			_charge = 0.0
	_stepped = 0.0


# Sedia vuota: qualcuno a terra, o un posto libero in campo.
func _weigh_chair() -> void:
	var chair: RelicData = RelicData.find(owned, RelicData.Kind.CHAIR)
	if chair == null:
		return
	var bold: bool = _field.size() < _places
	for monster: int in _field:
		bold = bold or _down.has(monster)
	if bold != _bold:
		_bold = bold
		power_changed.emit(1.0 + chair.amount if bold else 1.0)
		if bold:
			told.emit(chair.display_name, "Gli altri fanno il %d%% di danno in più" % roundi(chair.amount * 100.0), chair.color)


func _tell_elements() -> void:
	if owns(RelicData.Kind.SEED):
		seed_elements_changed.emit(_field_elements(false))


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_rng.seed = (config.code + " cimeli").hash()


func on_class_chosen(tamer_class: ClassData) -> void:
	_places = tamer_class.field_monsters


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_sim_speed_changed(speed: float) -> void:
	_sim_speed = speed


## Si scende dal gigante, arriva il boss, o la partita è finita: niente più scelte.
func on_descended() -> void:
	_over = true


## Da ZonesGiant: è sbucato lui, non si sceglie più niente.
func on_giant_surfaced(_center: Vector2) -> void:
	_over = true


func on_boss_requested(_at: float) -> void:
	_over = true


func on_run_ended(_survived: bool, _at: float) -> void:
	_over = true


func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owners = owner_slots
	_monster_elements = {}
	for k: int in owner_slots.size():
		_monster_elements[owner_slots[k]] = owners[k].primary_type
	_tell_elements()


func on_places_changed(field_places: int, _reserve_places: int, _more_field: bool, _more_reserve: bool) -> void:
	_places = field_places
	_weigh_chair()


func on_field_changed(field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_field = field
	_reserve = reserve
	_weigh_chair()
	_tell_elements()


## Fischietto d'osso: chi è appena entrato con un cambio.
func on_swap_made(_leaving: int, entering: int) -> void:
	if owns(RelicData.Kind.WHISTLE):
		free_launch_wanted.emit(entering)


func on_monster_knocked_out(monster: int) -> void:
	_down[monster] = true
	_weigh_chair()
	var bell: RelicData = RelicData.find(owned, RelicData.Kind.BELL)
	if bell != null:
		recharge_wanted.emit()
		told.emit(bell.display_name, "Le mosse degli altri sono tutte pronte", bell.color)


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_down.erase(monster)
	_weigh_chair()


func on_focus_changed(active: bool) -> void:
	if not active:
		return
	_burst = 0
	_elements = []
	_strung = false
	_third = null
	if owns(RelicData.Kind.GLASS):
		double_armed.emit()


func on_technique_launched(_slot: int, technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	_burst += 1
	var comet: RelicData = RelicData.find(owned, RelicData.Kind.COMET)
	if comet != null and _burst == comet.count:
		_third = technique
	if technique.type != null and not _elements.has(technique.type):
		_elements.append(technique.type)
	var strings: RelicData = RelicData.find(owned, RelicData.Kind.STRINGS)
	if strings != null and not _strung and _elements.size() >= strings.count:
		_strung = true
		focus_granted.emit(strings.amount)
		told.emit(strings.display_name, "Tre elementi: +%d Focus" % roundi(strings.amount), strings.color)


## Dal combattimento, prima o dopo l'annuncio del lancio: chi è lo dice _repeat_third.
func on_area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	var comet: RelicData = RelicData.find(owned, RelicData.Kind.COMET)
	if comet != null and attack.technique != null and attack.can_react and attack.damage > 0.0:
		_areas.append([shape, a, b, size, attack.with_damage(attack.damage * comet.amount), comet.seconds])


func on_tamer_position_changed(at: Vector3) -> void:
	var now: Vector2 = Vector2(at.x, at.z)
	if _tamer != Vector2.INF:
		var step: float = _tamer.distance_to(now)
		_stepped += step if step < LONGEST_STEP else 0.0
	_tamer = now


func on_mounted_changed(monster: int) -> void:
	_ridden = monster


func on_enemies_defeated(total: int) -> void:
	_defeated = total
	var banner: RelicData = RelicData.find(owned, RelicData.Kind.BANNER)
	if banner != null and total >= _wave_at and not _over:
		_wave_at = total + banner.count
		wave_wanted.emit(_tamer, banner.radius)
		strike_shown.emit(TechniqueData.Shape.CIRCLE, _tamer, _tamer, banner.radius, banner.color, TechniqueData.Vfx.SHOCKWAVE, null)


func on_pack_changed(count: int) -> void:
	_pack = count


func on_errand_states_changed(done: PackedByteArray) -> void:
	_errands_done = done
