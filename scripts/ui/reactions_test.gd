extends CanvasLayer
## Scena di prova delle reazioni (passo M32 delle mosse; prima si giocava col
## tasto T, senza controlli scritti). Le reazioni sono quelle di DESIGN.md,
## "Reazioni" (28 coppie): in questo passo quelle che si fanno con gli stati e
## le aree che ci sono già (Incendio, Detonazione, Ruggine, Corrente,
## Folgorite, Polline, Sabbie mobili); le altre arrivano coi passi M33-M34.
## Fa da squadra: chiede all'orda i colpi (il segno di un elemento, poi il
## colpo di lancio di una tecnica dell'altro) su nemici messi a mano e fermi,
## senza niente lasciato al caso. Le aree che restano le tiene il
## combattimento vero (collegato all'orda come nel gioco).
## Controlla: i dati (le coppie giuste, nessun'altra coppia reagisce ancora,
## le carte del level-up), le regole (solo il colpo di lancio di una tecnica,
## solo elementi diversi, il segno si consuma), poi ogni reazione nei due
## ordini: scatta una volta, su chi deve, fa quello che dice e niente altro
## (chi è lontano non prende niente), gli élite dove serve; infine le carte
## delle reazioni (quali escono con quale squadra, e cosa cambiano).
## Nel pannello Output un "[ok]" o "[NO]" per controllo, poi
## "Reazioni: tutto come previsto (N controlli)."
## Da riga di comando: -- --quit-at-end chiude alla fine; -- --pose=N
## (1-7, nell'ordine della tabella) fa scattare la reazione N ogni 3 secondi
## su un gruppo di nemici, per guardarla.

## Le specie di prova (stesso ordine di enemy_types dell'orda nella scena).
const STATIC: int = 0
const ELITE: int = 1
## Le reazioni di questo passo e le loro coppie (nomi degli elementi).
const EXPECTED: Dictionary = {
	"Incendio": ["Fuoco", "Natura"],
	"Detonazione": ["Fuoco", "Fulmine"],
	"Ruggine": ["Acqua", "Metallo"],
	"Corrente": ["Acqua", "Fulmine"],
	"Folgorite": ["Terra", "Fulmine"],
	"Polline": ["Natura", "Aria"],
	"Sabbie mobili": ["Acqua", "Terra"],
}
## Chi lancia le tecniche di prova (uno slot di mostro qualsiasi).
const SOURCE: int = 1
const TOLERANCE: float = 0.001
const KILL_DAMAGE: float = 10000000.0
## Un colpo "su un nemico solo": cerchio piccolo sul suo centro.
const ONE_RADIUS: float = 0.05
## Dove stanno i nemici, rispetto al domatore: chi reagisce, un vicino (dentro
## ogni raggio delle reazioni) e uno lontano (fuori da tutti).
const TARGET: Vector2 = Vector2(0.0, -6.0)
const NEAR: Vector2 = Vector2(1.5, -6.0)
const FAR: Vector2 = Vector2(5.5, -6.0)
const ELITE_SPOT: Vector2 = Vector2(-1.6, -6.0)
## Le pose: ogni quanto la reazione riparte.
const POSE_SECONDS: float = 3.0

@export var horde: Horde
@export var combat: CombatSystem
@export var progression: ProgressionSystem
@export var type_chart: TypeChart
## Tre mostri per la prova delle carte: lemure (Fulmine), medusa (Acqua),
## talpa (Terra).
@export var card_squad: Array[MonsterData] = []

static var _quit_at_end: bool = false
static var _pose: int = 0

var _label: Label
var _time: float = 0.0
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _elements: Dictionary = {}  # nome -> TypeData
# Quello che annunciano orda e combattimento.
var _fired: Array = []  # [reazione, posizioni, autore]
var _areas: Array = []  # [centro, raggio, secondi, colore, variante]
var _ticks: int = 0  # colpi chiesti dal combattimento all'orda (le aree)


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = clampi(arg.trim_prefix("--pose=").to_int(), 0, 99)
	_label = Label.new()
	_label.position = Vector2(16.0, 820.0)
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	for element: TypeData in type_chart.elements():
		_elements[element.display_name] = element
	horde.reactions_triggered.connect(func(reaction: ReactionData, positions: PackedVector2Array, _links: PackedVector2Array, source: int) -> void: _fired.append([reaction, positions, source]))
	combat.ground_area_started.connect(func(_shape: TechniqueData.Shape, a: Vector2, _b: Vector2, size: float, seconds: float, color: Color, vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void: _areas.append([a, size, seconds, color, vfx]))
	combat.area_damage_requested.connect(func(_shape: TechniqueData.Shape, _a: Vector2, _b: Vector2, _size: float, _attack: AttackInfo) -> void: _ticks += 1)
	print("Reazioni: prova%s" % ("" if _pose == 0 else " (posa %d)" % _pose))
	if _pose > 0:
		_play_pose.call_deferred()
	else:
		_play.call_deferred()


func _process(delta: float) -> void:
	_time += delta


func _play() -> void:
	await _wait_ready()
	_label.text = "Reazioni: prova in corso..."
	_test_data()
	await _test_rules()
	await _test_incendio()
	await _test_detonazione()
	await _test_ruggine()
	await _test_polline()
	await _test_corrente()
	await _test_folgorite()
	await _test_sabbie_mobili()
	await _test_cards()
	_finish()


# --- I dati ------------------------------------------------------------------

func _test_data() -> void:
	var group: String = "Dati"
	var names: PackedStringArray = PackedStringArray()
	for reaction: ReactionData in type_chart.reactions:
		names.append(reaction.display_name)
	_check(group, "nella tabella ci sono le %d reazioni di questo passo, una volta ciascuna" % _expected().size(), names.size() == _expected().size() and _expected().keys().all(func(n: String) -> bool: return names.count(n) == 1), ", ".join(names))
	for reaction: ReactionData in type_chart.reactions:
		var pair: Array = _expected().get(reaction.display_name, [])
		var a: String = reaction.element_a.display_name if reaction.element_a != null else "?"
		var b: String = reaction.element_b.display_name if reaction.element_b != null else "?"
		_check(group, "%s: coppia %s + %s, con la descrizione" % [reaction.display_name, a, b], pair.size() == 2 and ((pair[0] == a and pair[1] == b) or (pair[0] == b and pair[1] == a)) and not reaction.description.is_empty(), reaction.description)
	# Delle 28 coppie reagiscono solo queste 7 (le altre coi passi M33-M34).
	var all: Array[TypeData] = type_chart.elements()
	var wrong: PackedStringArray = PackedStringArray()
	var reacting: int = 0
	var pairs: int = 0
	for x: int in all.size():
		for y: int in range(x + 1, all.size()):
			pairs += 1
			var one: int = horde._type_index[all[x]]
			var other: int = horde._type_index[all[y]]
			var forward: int = horde._reaction_of[one * Horde.ELEMENT_SLOTS + other]
			var back: int = horde._reaction_of[other * Horde.ELEMENT_SLOTS + one]
			var expected: String = _expected_name(all[x].display_name, all[y].display_name)
			var got: String = horde._reactions[forward].display_name if forward != -1 else ""
			if forward != back or got != expected:
				wrong.append("%s + %s: %s invece di %s" % [all[x].display_name, all[y].display_name, got, expected])
			if forward != -1:
				reacting += 1
	_check(group, "delle %d coppie reagiscono solo le %d di questo passo, la stessa reazione nei due ordini" % [pairs, _expected().size()], wrong.is_empty() and reacting == _expected().size() and pairs == 28, "; ".join(wrong))
	# L'orda usa una copia per la run: il file resta com'è.
	_check(group, "l'orda lavora su copie delle reazioni (le carte non toccano i file)", horde._reactions.size() == type_chart.reactions.size() and not is_same(horde._reactions[0], type_chart.reactions[0]), "")


# --- Le regole -----------------------------------------------------------------

func _test_rules() -> void:
	var group: String = "Regole"
	await _clear()
	var fire: TypeData = _elements["Fuoco"]
	var nature: TypeData = _elements["Natura"]
	var water: TypeData = _elements["Acqua"]
	var ids: PackedInt32Array = _place(STATIC, [_at(TARGET), _at(NEAR + Vector2(0.0, -3.0)), _at(FAR)])
	# Un attacco base sul segno dell'altro elemento: niente reazione, il segno cambia.
	_mark(ids[0], fire)
	_fired.clear()
	_mark(ids[0], nature)
	_check(group, "un attacco base non fa reagire: il segno di Natura prende il posto di quello di Fuoco", _fired.is_empty() and horde._mark[ids[0]] == horde._type_index[nature], _mark_text(ids[0]))
	# Una tecnica dello stesso elemento: niente reazione.
	_trigger(ids[0], nature)
	_check(group, "una tecnica dello stesso elemento del segno non fa reagire", _fired.is_empty() and horde._mark[ids[0]] == horde._type_index[nature], _mark_text(ids[0]))
	# Una coppia che non reagisce ancora (Fuoco + Acqua, il Vapore del passo M33).
	_mark(ids[1], fire)
	_trigger(ids[1], water)
	_check(group, "Fuoco + Acqua non reagisce ancora (passo M33): resta il segno d'Acqua", _fired.is_empty() and horde._mark[ids[1]] == horde._type_index[water], _mark_text(ids[1]))
	# La tecnica sul segno giusto: reazione, e il segno si consuma.
	_trigger(ids[0], fire)
	_check(group, "una tecnica di Fuoco sul segno di Natura fa reagire (Incendio) una volta, dell'autore della tecnica, e il segno si consuma", _fired.size() == 1 and (_fired[0][0] as ReactionData).display_name == "Incendio" and _fired[0][2] == SOURCE and (_fired[0][1] as PackedVector2Array).size() == 1 and horde._mark[ids[0]] == 0, "%d reazioni, %s" % [_fired.size(), _mark_text(ids[0])])
	# Il nemico senza segno non reagisce.
	_fired.clear()
	_trigger(ids[2], fire)
	_check(group, "un nemico senza segno non reagisce, prende il segno della tecnica", _fired.is_empty() and horde._mark[ids[2]] == horde._type_index[fire], _mark_text(ids[2]))


# --- Le reazioni che fanno tutto subito ----------------------------------------

func _test_incendio() -> void:
	var reaction: ReactionData = _reaction("Incendio")
	for order: int in 2:
		var group: String = "Incendio%s" % _order_text(reaction, order)
		var ids: PackedInt32Array = await _setup()
		var before: PackedFloat32Array = _hps(ids)
		_react(ids[0], reaction, order)
		_check_fired(group, reaction, 1)
		_check(group, "lui e il vicino bruciano (%s al secondo per %s s), senza che la bruciatura cresca" % [_num(reaction.burn_damage_per_second), _num(reaction.burn_seconds)], _burns_like(ids[0], reaction) and _burns_like(ids[1], reaction), "%s / %s" % [_burn_text(ids[0]), _burn_text(ids[1])])
		_check(group, "niente altro: il lontano non brucia, nessuno perde vita subito, nessuno prende un segno", horde.status_of(ids[2]) == 0 and _lost(ids, before) == PackedFloat32Array([0.0, 0.0, 0.0]) and horde._mark[ids[0]] == 0 and horde._mark[ids[1]] == 0 and horde._mark[ids[2]] == 0, "lontano stati %d, persi %s" % [horde.status_of(ids[2]), str(_lost(ids, before))])
		_check(group, "nessun altro stato su chi brucia", horde.status_of(ids[0]) == Horde.STATUS_BURN and horde.status_of(ids[1]) == Horde.STATUS_BURN, "%d / %d" % [horde.status_of(ids[0]), horde.status_of(ids[1])])


func _test_detonazione() -> void:
	var reaction: ReactionData = _reaction("Detonazione")
	for order: int in 2:
		var group: String = "Detonazione%s" % _order_text(reaction, order)
		var ids: PackedInt32Array = await _setup()
		# Lui brucia (3 al secondo per 2 s), il vicino anche: esplode solo lui.
		_hit_one(ids[0], _burn(3.0, 2.0))
		_hit_one(ids[1], _burn(1.0, 2.0))
		var blast: float = reaction.detonation_damage + 3.0 * 2.0 * reaction.detonation_burn_share
		var before: PackedFloat32Array = _hps(ids)
		_react(ids[0], reaction, order)
		_check_fired(group, reaction, 1)
		var lost: PackedFloat32Array = _lost(ids, before)
		_check(group, "la bruciatura (3 al secondo, 2 s) esplode tutta: lui perde %s e non brucia più" % _num(blast), _near(lost[0], blast) and horde.status_of(ids[0]) & Horde.STATUS_BURN == 0, "perso %s, %s" % [_num(lost[0]), _burn_text(ids[0])])
		_check(group, "lo scoppio prende il vicino (%s) e non il lontano; la bruciatura del vicino resta" % _num(blast), _near(lost[1], blast) and is_zero_approx(lost[2]) and horde.status_of(ids[1]) & Horde.STATUS_BURN != 0 and _near(horde._burn_left[ids[1]], 2.0), "persi %s, vicino %s" % [str(lost), _burn_text(ids[1])])
	# Senza bruciatura: lo scoppio vale solo detonation_damage.
	var group_plain: String = "Detonazione senza bruciatura"
	var plain: PackedInt32Array = await _setup()
	var hp_plain: PackedFloat32Array = _hps(plain)
	_react(plain[0], reaction, 0)
	_check(group_plain, "chi non brucia esplode con %s (lui e il vicino)" % _num(reaction.detonation_damage), _lost(plain, hp_plain) == PackedFloat32Array([reaction.detonation_damage, reaction.detonation_damage, 0.0]), str(_lost(plain, hp_plain)))


func _test_ruggine() -> void:
	var reaction: ReactionData = _reaction("Ruggine")
	for order: int in 2:
		var group: String = "Ruggine%s" % _order_text(reaction, order)
		var ids: PackedInt32Array = await _setup()
		# Lui e il vicino con 9 stati (il carico no: il colpo che fa reagire lo scarica).
		for i: int in [ids[0], ids[1]]:
			_hit_one(i, _many_states())
		var times: PackedFloat32Array = _state_times(ids[0])
		var near_times: PackedFloat32Array = _state_times(ids[1])
		var amounts: PackedFloat32Array = _state_amounts(ids[0])
		_react(ids[0], reaction, order)
		_check_fired(group, reaction, 1)
		var after: PackedFloat32Array = _state_times(ids[0])
		var doubled: bool = true
		for k: int in times.size():
			doubled = doubled and _near(after[k], times[k] * reaction.state_time_multiplier)
		_check(group, "i 9 stati che ha addosso durano %s volte (%s -> %s)" % [_num(reaction.state_time_multiplier), str(times), str(after)], doubled and horde.status_of(ids[0]) == _many_states_bits(), "stati %d" % horde.status_of(ids[0]))
		_check(group, "niente altro: stessa forza degli stati, il vicino e il lontano come prima", _state_amounts(ids[0]) == amounts and _state_times(ids[1]) == near_times and horde.status_of(ids[2]) == 0, "")


func _test_polline() -> void:
	var reaction: ReactionData = _reaction("Polline")
	var nature: TypeData = _elements["Natura"]
	for order: int in 2:
		var group: String = "Polline%s" % _order_text(reaction, order)
		var ids: PackedInt32Array = await _setup()
		# Il vicino aveva il segno d'Acqua: diventa di Natura.
		_mark(ids[1], _elements["Acqua"])
		var before: PackedFloat32Array = _hps(ids)
		_react(ids[0], reaction, order)
		_check_fired(group, reaction, 1)
		var index: int = horde._type_index[nature]
		_check(group, "lui e il vicino (entro %s) hanno il segno di Natura, il lontano nessuno" % _num(reaction.radius), horde._mark[ids[0]] == index and horde._mark[ids[1]] == index and horde._mark[ids[2]] == 0, "%s / %s / %s" % [_mark_text(ids[0]), _mark_text(ids[1]), _mark_text(ids[2])])
		_check(group, "niente altro: nessuno stato, nessun danno", horde.status_of(ids[0]) == 0 and horde.status_of(ids[1]) == 0 and horde.status_of(ids[2]) == 0 and _lost(ids, before) == PackedFloat32Array([0.0, 0.0, 0.0]), "")
		# Prepara altre reazioni: una tecnica di Fuoco sul vicino fa Incendio.
		_fired.clear()
		_trigger(ids[1], _elements["Fuoco"])
		_check(group, "prepara altre reazioni: una tecnica di Fuoco sul vicino fa Incendio", _fired.size() == 1 and (_fired[0][0] as ReactionData).display_name == "Incendio", "%d reazioni" % _fired.size())


# --- Le reazioni che lasciano un'area (le tiene il combattimento) -------------

func _test_corrente() -> void:
	var reaction: ReactionData = _reaction("Corrente")
	var group: String = "Corrente%s" % _order_text(reaction, 0)
	var ids: PackedInt32Array = await _setup()
	var before: PackedFloat32Array = _hps(ids)
	_areas.clear()
	_ticks = 0
	_react(ids[0], reaction, 0)
	_check_fired(group, reaction, 1)
	_check_area(group, reaction, _at(TARGET))
	await _wait(reaction.area_tick_seconds * 1.6)
	_check(group, "dopo uno scatto lui e il vicino (dentro la pozza) sono carichi, il lontano no", _has(ids[0], Horde.STATUS_CHARGED) and _has(ids[1], Horde.STATUS_CHARGED) and horde.status_of(ids[2]) == 0, "%d / %d / %d (%d scatti)" % [horde.status_of(ids[0]), horde.status_of(ids[1]), horde.status_of(ids[2]), _ticks])
	_check(group, "niente altro: la pozza non fa danno e lascia solo il carico, coi secondi del Fulmine (%s s)" % _num(_elements["Fulmine"].state_seconds), _lost(ids, before) == PackedFloat32Array([0.0, 0.0, 0.0]) and horde.status_of(ids[0]) == Horde.STATUS_CHARGED and horde._charge_left[ids[0]] <= _elements["Fulmine"].state_seconds + TOLERANCE and horde._charge_left[ids[0]] > _elements["Fulmine"].state_seconds - reaction.area_tick_seconds * 1.6, "persi %s, carico %.2f s" % [str(_lost(ids, before)), horde._charge_left[ids[0]]])
	# Finché c'è la pozza, chi ci entra diventa carico; dopo, no.
	var late: PackedInt32Array = _place(STATIC, [_at(TARGET + Vector2(0.0, 1.2))])
	await _wait(reaction.area_tick_seconds * 1.6)
	_check(group, "chi arriva nella pozza dopo diventa carico anche lui", _has(late[0], Horde.STATUS_CHARGED), "%d" % horde.status_of(late[0]))
	await _wait(reaction.area_seconds)
	var ticks: int = _ticks
	var after: PackedInt32Array = _place(STATIC, [_at(TARGET + Vector2(-1.2, 0.0))])
	await _wait(reaction.area_tick_seconds * 2.0)
	_check(group, "dopo %s s la pozza non c'è più: chi arriva non diventa carico (%d scatti in tutto)" % [_num(reaction.area_seconds), ticks], horde.status_of(after[0]) == 0 and _ticks == ticks and _ticks >= int(reaction.area_seconds / reaction.area_tick_seconds) - 1 and _ticks <= int(reaction.area_seconds / reaction.area_tick_seconds), "%d scatti" % _ticks)
	# Nell'altro ordine: la stessa reazione, la stessa pozza.
	await _check_other_order(reaction)


func _test_folgorite() -> void:
	var reaction: ReactionData = _reaction("Folgorite")
	var group: String = "Folgorite%s" % _order_text(reaction, 0)
	var ids: PackedInt32Array = await _setup()
	var before: PackedFloat32Array = _hps(ids)
	_areas.clear()
	_ticks = 0
	_react(ids[0], reaction, 0)
	_check_fired(group, reaction, 1)
	_check_area(group, reaction, _at(TARGET))
	_check(group, "subito nessuno perde vita (il pilastro colpisce a scatti)", _lost(ids, before) == PackedFloat32Array([0.0, 0.0, 0.0]), str(_lost(ids, before)))
	await _wait(reaction.area_seconds + 0.5)
	var per_tick: float = reaction.area_damage_per_second * reaction.area_tick_seconds
	var lost: PackedFloat32Array = _lost(ids, before)
	var expected_ticks: int = int(reaction.area_seconds / reaction.area_tick_seconds)
	_check(group, "il pilastro colpisce da solo %d volte (%s a scatto): lui e il vicino perdono %s, il lontano niente" % [_ticks, _num(per_tick), _num(per_tick * _ticks)], _ticks >= expected_ticks - 1 and _ticks <= expected_ticks and _near(lost[0], per_tick * _ticks) and _near(lost[1], per_tick * _ticks) and is_zero_approx(lost[2]), "persi %s" % str(lost))
	_check(group, "niente altro: nessuno stato, nessun segno", horde.status_of(ids[0]) == 0 and horde.status_of(ids[1]) == 0 and horde.status_of(ids[2]) == 0 and horde._mark[ids[0]] == 0 and horde._mark[ids[1]] == 0, "")
	await _check_other_order(reaction)


func _test_sabbie_mobili() -> void:
	var reaction: ReactionData = _reaction("Sabbie mobili")
	var group: String = "Sabbie mobili%s" % _order_text(reaction, 0)
	var ids: PackedInt32Array = await _setup()
	var elite: int = _place_elite(_at(ELITE_SPOT))
	var all: PackedInt32Array = PackedInt32Array([ids[0], ids[1], ids[2], elite])
	var before: PackedFloat32Array = _hps(all)
	_areas.clear()
	_ticks = 0
	_react(ids[0], reaction, 0)
	_check_fired(group, reaction, 1)
	_check_area(group, reaction, _at(TARGET))
	await _wait(reaction.area_tick_seconds * 1.3)
	var water: TypeData = _elements["Acqua"]
	_check(group, "dopo uno scatto chi è dentro (lui, il vicino, l'élite) affonda: rallentato del %d%%, il lontano no" % roundi(water.state_amount * 100.0), _has(ids[0], Horde.STATUS_SLOW) and _has(ids[1], Horde.STATUS_SLOW) and _has(elite, Horde.STATUS_SLOW) and _near(horde._slow_factor[ids[0]], 1.0 - water.state_amount) and horde.status_of(ids[2]) == 0, "%d / %d / %d / élite %d" % [horde.status_of(ids[0]), horde.status_of(ids[1]), horde.status_of(ids[2]), horde.status_of(elite)])
	await _wait(reaction.area_seconds)
	var lost: PackedFloat32Array = _lost(all, before)
	var share: float = reaction.area_max_hp_share_per_second * reaction.area_tick_seconds
	var elite_share: float = reaction.area_elite_max_hp_share_per_second * reaction.area_tick_seconds
	var normal_hp: float = horde.enemy_types[STATIC].max_hp
	var elite_hp: float = horde.enemy_types[ELITE].max_hp
	var expected_ticks: int = int(reaction.area_seconds / reaction.area_tick_seconds)
	_check(group, "%d scatti: chi è rimasto dentro perde il %s%% della vita massima a scatto (%s%% in tutto), il lontano niente" % [_ticks, _num(share * 100.0), _num(share * 100.0 * _ticks)], _ticks >= expected_ticks - 1 and _ticks <= expected_ticks and _near(lost[0], normal_hp * share * _ticks) and _near(lost[1], normal_hp * share * _ticks) and is_zero_approx(lost[2]), "persi %s" % str(lost))
	_check(group, "l'élite perde meno: il %s%% della sua vita massima a scatto" % _num(elite_share * 100.0), elite_share < share and _near(lost[3], elite_hp * elite_share * _ticks), "perso %s su %s" % [_num(lost[3]), _num(elite_hp)])
	_check(group, "il 20%% al massimo, come dice il design (%s%%)" % _num(share * 100.0 * expected_ticks), share * expected_ticks <= 0.2 + TOLERANCE, "")
	await _check_other_order(reaction)


# Nell'altro ordine (segno del secondo elemento, tecnica del primo): la stessa
# reazione e la stessa area. Poi aspetta che l'area finisca.
func _check_other_order(reaction: ReactionData) -> void:
	var group: String = "%s%s" % [reaction.display_name, _order_text(reaction, 1)]
	var ids: PackedInt32Array = await _setup()
	_areas.clear()
	_react(ids[0], reaction, 1)
	_check_fired(group, reaction, 1)
	_check_area(group, reaction, _at(TARGET))
	await _wait(reaction.area_seconds + 0.5)


func _check_area(group: String, reaction: ReactionData, center: Vector2) -> void:
	var element: TypeData = reaction.area_color_element if reaction.area_color_element != null else reaction.element_a
	var ok: bool = _areas.size() == 1
	if ok:
		var area: Array = _areas[0]
		ok = (area[0] as Vector2).distance_to(center) <= TOLERANCE and _near(area[1], reaction.area_radius) and _near(area[2], reaction.area_seconds) and area[3] == element.color and area[4] == reaction.area_vfx
	_check(group, "un'area sola sotto di lui: raggio %s, %s s, del colore %s" % [_num(reaction.area_radius), _num(reaction.area_seconds), element.display_name], ok, str(_areas))


# --- Le carte del level-up -------------------------------------------------------

func _test_cards() -> void:
	var group: String = "Carte"
	await _clear()
	var cards: Array[CardData] = []
	for card: CardData in progression.config.cards:
		if card.kind == CardData.Kind.REACTION:
			cards.append(card)
	var covered: Array[ReactionData] = []
	var bad: PackedStringArray = PackedStringArray()
	for card: CardData in cards:
		if card.reaction == null or not type_chart.reactions.has(card.reaction) or not card.property in card.reaction:
			bad.append(card.display_name)
			continue
		var value: float = card.reaction.get(card.property)
		if value <= 0.0 or is_equal_approx(card.apply_to(value), value):
			bad.append("%s (%s = %s)" % [card.display_name, card.property, _num(value)])
		if not covered.has(card.reaction):
			covered.append(card.reaction)
	_check(group, "una carta per ognuna delle %d reazioni, ognuna cambia un numero che c'è" % type_chart.reactions.size(), bad.is_empty() and cards.size() == type_chart.reactions.size() and covered.size() == type_chart.reactions.size(), ", ".join(bad))
	# Quali escono: solo quelle coi due elementi in squadra.
	var owners: Array[MonsterData] = card_squad.duplicate()
	var techniques: Array[TechniqueData] = []
	progression.on_techniques_ready(techniques, owners, PackedInt32Array([0, 1, 2]))
	var offered: PackedStringArray = PackedStringArray()
	for entry: Dictionary in progression._candidates():
		var card: CardData = entry.card
		if card.kind == CardData.Kind.REACTION:
			offered.append(card.reaction.display_name)
	offered.sort()
	_check(group, "con lemure, medusa e talpa (Fulmine, Acqua, Terra) escono solo Corrente, Folgorite e Sabbie mobili", offered == PackedStringArray(["Corrente", "Folgorite", "Sabbie mobili"]), ", ".join(offered))
	# Ogni carta cambia la copia della run (il file no), e la reazione fa di più.
	for card: CardData in cards:
		var index: int = type_chart.reactions.find(card.reaction)
		var live: ReactionData = horde._reactions[index]
		var file_value: float = card.reaction.get(card.property)
		var before: float = live.get(card.property)
		horde.on_card_applied(card)
		_check(group, "%s: %s da %s a %s (il file resta %s)" % [card.display_name, card.property, _num(before), _num(live.get(card.property)), _num(file_value)], _near(live.get(card.property), card.apply_to(before)) and _near(card.reaction.get(card.property), file_value), card.description)
	# Con le carte, gli effetti seguono i numeri nuovi.
	var fire_card: ReactionData = horde._reactions[type_chart.reactions.find(_reaction("Incendio"))]
	var ids: PackedInt32Array = await _setup()
	var reach: PackedInt32Array = _place(STATIC, [_at(TARGET + Vector2(0.0, fire_card.radius - 0.2))])
	_react(ids[0], _reaction("Incendio"), 0)
	_check(group, "Incendio vasto: brucia anche chi è a %s (prima il raggio era %s)" % [_num(fire_card.radius - 0.2), _num(_reaction("Incendio").radius)], _burns_like(reach[0], fire_card) and fire_card.radius - 0.2 > _reaction("Incendio").radius + horde.enemy_types[STATIC].radius, _burn_text(reach[0]))
	var rust_card: ReactionData = horde._reactions[type_chart.reactions.find(_reaction("Ruggine"))]
	ids = await _setup()
	var slow: AttackInfo = AttackInfo.new(0.0, null, false)
	slow.leaves_mark = false
	slow.slow_fraction = 0.3
	slow.slow_seconds = 2.0
	_hit_one(ids[0], slow)
	_react(ids[0], _reaction("Ruggine"), 0)
	_check(group, "Ruggine profonda: il rallentato dura %s volte (%.2f s)" % [_num(rust_card.state_time_multiplier), horde._slow_left[ids[0]]], rust_card.state_time_multiplier > _reaction("Ruggine").state_time_multiplier and _near(horde._slow_left[ids[0]], 2.0 * rust_card.state_time_multiplier), "")
	var pool: ReactionData = horde._reactions[type_chart.reactions.find(_reaction("Corrente"))]
	ids = await _setup()
	_areas.clear()
	_react(ids[0], _reaction("Corrente"), 0)
	_check(group, "Corrente larga: la pozza ha raggio %s (prima %s)" % [_num(pool.area_radius), _num(_reaction("Corrente").area_radius)], _areas.size() == 1 and _near(_areas[0][1], pool.area_radius) and pool.area_radius > _reaction("Corrente").area_radius, str(_areas))


# --- Le pose ---------------------------------------------------------------------

func _play_pose() -> void:
	await _wait_ready()
	var reaction: ReactionData = type_chart.reactions[clampi(_pose - 1, 0, type_chart.reactions.size() - 1)]
	_label.text = "%s (%s + %s): %s" % [reaction.display_name, reaction.element_a.display_name, reaction.element_b.display_name, reaction.description]
	while true:
		await _clear(false)
		var center: Vector2 = _at(Vector2(0.0, -5.0))
		var points: Array[Vector2] = [center]
		for k: int in 6:
			points.append(center + Vector2.from_angle(TAU * k / 6.0) * 1.3)
		points.append(center + Vector2(4.5, 0.0))
		points.append(center + Vector2(-4.5, 0.0))
		var ids: PackedInt32Array = _place(STATIC, points)
		if reaction.detonation_burn_share > 0.0:
			for i: int in ids:
				_hit_one(i, _burn(3.0, 2.0))
		if reaction.state_time_multiplier > 1.0:
			for i: int in ids:
				_hit_one(i, _many_states())
		# Il segno sui sette del gruppo, poi la tecnica.
		var mark: AttackInfo = AttackInfo.new(0.0, reaction.element_a, false)
		horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, center, center, 1.6, mark)
		await _wait(0.4)
		var launch: AttackInfo = AttackInfo.new(0.0, reaction.element_b, false)
		launch.can_react = true
		launch.source = SOURCE
		horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, center, center, 1.6, launch)
		await _wait(POSE_SECONDS)


# --- Aiuti -----------------------------------------------------------------------

# Tre nemici fermi (chi reagisce, il vicino, il lontano), dopo aver tolto tutti
# e aspettato che le aree di prima finiscano.
func _setup() -> PackedInt32Array:
	await _clear()
	_fired.clear()
	return _place(STATIC, [_at(TARGET), _at(NEAR), _at(FAR)])


# Fa scattare la reazione sul nemico i: order 0 = segno del primo elemento e
# tecnica del secondo; 1 = il contrario.
func _react(i: int, reaction: ReactionData, order: int) -> void:
	_mark(i, reaction.element_a if order == 0 else reaction.element_b)
	_trigger(i, reaction.element_b if order == 0 else reaction.element_a)


# Un attacco base: lascia il segno, niente reazioni.
func _mark(i: int, element: TypeData) -> void:
	_hit_one(i, AttackInfo.new(0.0, element, false))


# Il colpo di lancio di una tecnica, senza danno né stati (così si vede solo
# la reazione), che non manda a terra.
func _trigger(i: int, element: TypeData) -> void:
	var attack: AttackInfo = AttackInfo.new(0.0, element, false)
	attack.can_react = true
	attack.source = SOURCE
	_hit_one(i, attack)


func _hit_one(i: int, attack: AttackInfo) -> void:
	attack.single_target = true
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, horde._pos[i], horde._pos[i], ONE_RADIUS, attack)


func _burn(dps: float, seconds: float) -> AttackInfo:
	var attack: AttackInfo = AttackInfo.new(0.0, null, false)
	attack.leaves_mark = false
	attack.burn_damage_per_second = dps
	attack.burn_seconds = seconds
	return attack


# Nove stati insieme (tutti tranne il carico), coi tempi diversi.
func _many_states() -> AttackInfo:
	var attack: AttackInfo = AttackInfo.new(0.0, null, false)
	attack.leaves_mark = false
	attack.slow_fraction = 0.3
	attack.slow_seconds = 1.0
	attack.stun_seconds = 1.1
	attack.armor_break_bonus = 0.2
	attack.armor_break_seconds = 1.2
	attack.burn_damage_per_second = 1.0
	attack.burn_seconds = 1.3
	attack.terror_seconds = 1.4
	attack.unbalance_seconds = 1.5
	attack.weaken_fraction = 0.3
	attack.weaken_seconds = 1.6
	attack.confuse_seconds = 1.7
	attack.corrupt_seconds = 1.8
	return attack


func _many_states_bits() -> int:
	return Horde.STATUS_SLOW | Horde.STATUS_STUN | Horde.STATUS_ARMOR_BROKEN | Horde.STATUS_BURN | Horde.STATUS_TERROR | Horde.STATUS_UNBALANCED | Horde.STATUS_WEAKENED | Horde.STATUS_CONFUSED | Horde.STATUS_CORRUPTED


func _state_times(i: int) -> PackedFloat32Array:
	return PackedFloat32Array([horde._slow_left[i], horde._stun_left[i], horde._armor_left[i], horde._burn_left[i], horde._terror_left[i], horde._unbalance_left[i], horde._weaken_left[i], horde._confuse_left[i], horde._corrupt_left[i]])


func _state_amounts(i: int) -> PackedFloat32Array:
	return PackedFloat32Array([horde._slow_factor[i], horde._armor_bonus[i], horde._burn_dps[i], horde._weaken_factor[i], float(horde._burn_steps[i])])


func _burns_like(i: int, reaction: ReactionData) -> bool:
	return _has(i, Horde.STATUS_BURN) and horde._burn_steps[i] == 0 and _near(horde._burn_dps[i], reaction.burn_damage_per_second) and _near(horde._burn_left[i], reaction.burn_seconds)


func _check_fired(group: String, reaction: ReactionData, count: int) -> void:
	var ok: bool = _fired.size() == 1 and (_fired[0][0] as ReactionData).display_name == reaction.display_name and (_fired[0][1] as PackedVector2Array).size() == count and _fired[0][2] == SOURCE
	_check(group, "scatta %s, una volta, su %d nemico, dell'autore della tecnica" % [reaction.display_name, count], ok, str(_fired.map(func(f: Array) -> String: return "%s x%d" % [(f[0] as ReactionData).display_name, (f[1] as PackedVector2Array).size()])))


func _reaction(display_name: String) -> ReactionData:
	for reaction: ReactionData in type_chart.reactions:
		if reaction.display_name == display_name:
			return reaction
	push_error("Reazione %s non trovata nella tabella." % display_name)
	return null


func _expected_name(a: String, b: String) -> String:
	for reaction_name: String in _expected():
		var pair: Array = _expected()[reaction_name]
		if (pair[0] == a and pair[1] == b) or (pair[0] == b and pair[1] == a):
			return reaction_name
	return ""


func _order_text(reaction: ReactionData, order: int) -> String:
	var first: TypeData = reaction.element_a if order == 0 else reaction.element_b
	var second: TypeData = reaction.element_b if order == 0 else reaction.element_a
	return " (segno di %s, tecnica di %s)" % [first.display_name, second.display_name]


func _mark_text(i: int) -> String:
	var mark: int = horde._mark[i]
	for element: TypeData in type_chart.elements():
		if horde._type_index[element] == mark:
			return "segno di %s" % element.display_name
	return "nessun segno"


func _burn_text(i: int) -> String:
	return "%.2f al secondo, %.2f s, %d passi" % [horde._burn_dps[i], horde._burn_left[i], horde._burn_steps[i]]


func _has(i: int, bit: int) -> bool:
	return horde.status_of(i) & bit != 0


func _at(offset: Vector2) -> Vector2:
	return horde._tamer_pos + offset


func _place(kind: int, points: Array[Vector2]) -> PackedInt32Array:
	var first: int = horde._count
	horde.spawn(points.size(), kind)
	var ids: PackedInt32Array = PackedInt32Array()
	for k: int in points.size():
		horde._pos[first + k] = points[k]
		ids.append(first + k)
	return ids


func _place_elite(point: Vector2) -> int:
	horde.on_elite_requested(horde.enemy_types[ELITE])
	var i: int = horde._count - 1
	horde._pos[i] = point
	return i


# Toglie tutti i nemici (anche gli élite: spariscono subito) e aspetta che le
# aree del combattimento siano finite.
func _clear(checked: bool = true) -> void:
	var waited: int = 0
	while not combat._burns.is_empty() and waited < 600:
		await _frames(1)
		waited += 1
	var tamer: Vector2 = horde._tamer_pos
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, tamer, tamer, 1000.0, kill)
	await _frames(3)
	if checked:
		_check("Pulizia", "nessun nemico rimasto, nessuna area a terra", horde._count == 0 and combat._burns.is_empty(), "%d nemici, %d aree" % [horde._count, combat._burns.size()])


func _hps(ids: PackedInt32Array) -> PackedFloat32Array:
	var hp: PackedFloat32Array = PackedFloat32Array()
	for i: int in ids:
		hp.append(horde._hp[i])
	return hp


func _lost(ids: PackedInt32Array, before: PackedFloat32Array) -> PackedFloat32Array:
	var lost: PackedFloat32Array = PackedFloat32Array()
	for k: int in ids.size():
		lost.append(snappedf(before[k] - horde._hp[ids[k]], 0.0001))
	return lost


func _num(value: float) -> String:
	return str(snappedf(value, 0.01))


func _wait_ready() -> void:
	var waited: int = 0
	while horde._spawn_outline.is_empty() and waited < 300:
		await _frames(1)
		waited += 1


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= TOLERANCE * maxf(absf(expected), 1.0)


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _finish() -> void:
	var title: String = "Reazioni"
	if _failures.is_empty():
		print("%s: tutto come previsto (%d controlli)." % [title, _checks])
		_label.text = "%s: tutto come previsto (%d controlli)." % [title, _checks]
	else:
		print("%s: qualcosa non va (%d controlli su %d):" % [title, _failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
		_label.text = "%s: %d controlli non vanno (vedi Output)" % [title, _failures.size()]
	if _quit_at_end:
		get_tree().quit()


# --- Passo M33b ------------------------------------------------------------------
# Le 7 reazioni che passano da combattimento, Focus, oggetti, livelli,
# evocazioni e proiettili. Qui contano solo nei dati (coppie, carte) e nelle
# pose; quello che fanno lo controlla la loro prova,
# scenes/tests/test_reactions_systems.tscn, che ha tutti quei sistemi.
const EXPECTED_M33B: Dictionary = {
	"Vampata": ["Fuoco", "Aria"],
	"Fioritura": ["Acqua", "Natura"],
	"Risacca": ["Acqua", "Aria"],
	"Filone": ["Terra", "Metallo"],
	"Rigoglio": ["Natura", "Fulmine"],
	"Affilatura": ["Aria", "Metallo"],
	"Calamita": ["Fulmine", "Metallo"],
}


# Le reazioni che devono esserci: quelle del passo M32 più quelle dei passi dopo.
func _expected() -> Dictionary:
	var all: Dictionary = EXPECTED.duplicate()
	all.merge(EXPECTED_M33B)
	return all
