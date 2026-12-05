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
## (nell'ordine della tabella: 1-7 passo M32, 8-14 M33a, 15-21 M33b) fa scattare la reazione N ogni 3 secondi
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
## Passo M33a: le reazioni che cambiano come i nemici si muovono o agiscono.
const EXPECTED_M33A: Dictionary = {
	"Vapore": ["Fuoco", "Acqua"],
	"Fusione": ["Fuoco", "Metallo"],
	"Vetrificato": ["Fuoco", "Terra"],
	"Radici": ["Terra", "Natura"],
	"Tempesta di sabbia": ["Terra", "Aria"],
	"Innesto": ["Natura", "Metallo"],
	"Corrente ascensionale": ["Fulmine", "Aria"],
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
	await _test_m33a()  # Passo M33a
	await _test_cards()
	await _test_m33a_cards()  # Passo M33a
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
	# Delle 28 coppie reagiscono solo quelle dei passi fatti (le altre dopo).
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
	var ids: PackedInt32Array = _place(STATIC, [_at(TARGET), _at(NEAR + Vector2(0.0, -3.0)), _at(FAR)])
	# Un attacco base sul segno dell'altro elemento: niente reazione, il segno cambia.
	_mark(ids[0], fire)
	_fired.clear()
	_mark(ids[0], nature)
	_check(group, "un attacco base non fa reagire: il segno di Natura prende il posto di quello di Fuoco", _fired.is_empty() and horde._mark[ids[0]] == horde._type_index[nature], _mark_text(ids[0]))
	# Una tecnica dello stesso elemento: niente reazione.
	_trigger(ids[0], nature)
	_check(group, "una tecnica dello stesso elemento del segno non fa reagire", _fired.is_empty() and horde._mark[ids[0]] == horde._type_index[nature], _mark_text(ids[0]))
	# Una coppia che non reagisce ancora (la prima che si trova; quando
	# reagiscono tutte e 28 il controllo non serve più).
	var free_pair: Array = _free_pair()
	if not free_pair.is_empty():
		_mark(ids[1], free_pair[0])
		_trigger(ids[1], free_pair[1])
		_check(group, "%s + %s non reagisce ancora: resta il segno di %s" % [(free_pair[0] as TypeData).display_name, (free_pair[1] as TypeData).display_name, (free_pair[1] as TypeData).display_name], _fired.is_empty() and horde._mark[ids[1]] == horde._type_index[free_pair[1]], _mark_text(ids[1]))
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
		_m33a_pose_extras(reaction, ids)  # Passo M33a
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


# La prima coppia di elementi diversi che non reagisce ancora ([] se
# reagiscono tutte).
func _free_pair() -> Array:
	var all: Array[TypeData] = type_chart.elements()
	for x: int in all.size():
		for y: int in range(x + 1, all.size()):
			if _expected_name(all[x].display_name, all[y].display_name).is_empty():
				return [all[x], all[y]]
	return []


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


# --- Passo M33a: le reazioni che cambiano come i nemici si muovono o agiscono ---
# Vapore, Fusione, Vetrificato, Radici, Tempesta di sabbia, Innesto, Corrente
# ascensionale. I nemici di prova sono fermi (velocità 0): a chi deve
# camminare o colpire la prova dà a mano velocità e danno (_walk).

## Velocità e danno dati a mano a chi cammina o colpisce.
const M33A_WALK: float = 2.0
const M33A_STRIKE: float = 10.0
## A contatto col domatore (raggio del nemico 0,4 più quello del domatore 0,4).
const M33A_TOUCH: Vector2 = Vector2(0.0, -0.82)
## Quanto si sbaglia al massimo su una strada fatta in un tempo misurato.
const M33A_STEP_TOLERANCE: float = 0.08
## Il tempo a frame: nemici, misure, quanto possono costare in più le reazioni.
const M33A_PERF_ENEMIES: int = 300
const M33A_PERF_ROUNDS: int = 15
const M33A_PERF_BLOCKS: int = 6
const M33A_PERF_MAX_EXTRA_MS: float = 1.0
const M33A_PERF_RING: float = 9.0
const M33A_PERF_AREA: float = 3.0

var _m33a_ready: bool = false
var _tamer_damage: float = 0.0
var _knocked: int = 0
var _kills: Array = []  # [autore, causa]
var _held: Dictionary = {}  # numero dell'élite -> 1 se è tenuto fermo


func _test_m33a() -> void:
	if not _m33a_ready:
		_m33a_ready = true
		horde.tamer_hit.connect(func(damage: float) -> void: _tamer_damage += damage)
		horde.enemies_knocked_down.connect(func(count: int) -> void: _knocked += count)
		horde.enemies_defeated_by.connect(_on_m33a_defeated)
		horde.elites_changed.connect(_on_m33a_elites)
	await _test_vapore()
	await _test_fusione()
	await _test_vetrificato()
	await _test_radici()
	await _test_tempesta()
	await _test_innesto()
	await _test_corrente_ascensionale()
	await _test_m33a_renew()
	await _test_m33a_time()
	_m33a_clear_field()


func _on_m33a_defeated(sources: PackedInt32Array, _techniques: Array[TechniqueData], _kinds: Array[EnemyData], _corrupted: PackedByteArray, causes: PackedByteArray, _positions: PackedVector2Array) -> void:
	for k: int in sources.size():
		_kills.append([sources[k], causes[k]])


func _on_m33a_elites(ids: PackedInt32Array, _positions: PackedVector2Array, _hps: PackedFloat32Array, _max_hps: PackedFloat32Array, _staggers: PackedInt32Array, _stagger_maxes: PackedInt32Array, _downed: PackedByteArray, _heights: PackedFloat32Array, held: PackedByteArray) -> void:
	_held.clear()
	for k: int in ids.size():
		_held[ids[k]] = held[k]


func _test_vapore() -> void:
	var reaction: ReactionData = _reaction("Vapore")
	var group: String = "Vapore%s" % _order_text(reaction, 0)
	var ids: PackedInt32Array = await _m33a_setup()
	# Lui è a contatto col domatore e lo colpisce; nella nube smette.
	horde._pos[ids[0]] = _at(M33A_TOUCH)
	_walk(ids[0], 0.0, M33A_STRIKE)
	await _wait(1.5)
	var before_fog: float = _tamer_damage
	_areas.clear()
	_react(ids[0], reaction, 0)
	_check_fired(group, reaction, 1)
	var water: TypeData = _elements["Acqua"]
	var ok: bool = _areas.size() == 1 and combat.m33a_cloud_count() == 1 and horde._fog_centers.size() == 1
	if ok:
		var area: Array = _areas[0]
		ok = (area[0] as Vector2).distance_to(_at(M33A_TOUCH)) <= TOLERANCE and _near(area[1], reaction.fog_radius) and _near(area[2], reaction.fog_seconds) and area[3] == water.color and area[4] == TechniqueData.Vfx.CRACKS
	_check(group, "una nube sola sotto di lui (raggio %s, %s s, sbuffi del colore dell'Acqua), e l'orda la conosce" % [_num(reaction.fog_radius), _num(reaction.fog_seconds)], ok, str(_areas))
	_tamer_damage = 0.0
	await _wait(2.0)
	_check(group, "prima colpiva il domatore (%s); dentro la nube lo perde di vista e non lo colpisce più" % _num(before_fog), before_fog > 0.0 and is_zero_approx(_tamer_damage), "%s nella nube" % _num(_tamer_damage))
	# Chi cammina dentro la nube vaga piano girando; chi è fuori va dritto.
	var wanderer: int = _place(STATIC, [_at(M33A_TOUCH + Vector2(0.0, -1.5))])[0]
	var walker: int = ids[2]
	_walk(wanderer, M33A_WALK)
	_walk(walker, M33A_WALK)
	await _frames(2)
	var first: Vector2 = horde._vel[wanderer]
	var started: float = horde._anim_time
	await _wait(0.5)
	var second: Vector2 = horde._vel[wanderer]
	var turned: float = rad_to_deg(absf(first.angle_to(second)))
	var expected_turn: float = reaction.fog_wander_turn_degrees * (horde._anim_time - started)
	var wander_speed: float = M33A_WALK * reaction.fog_wander_speed
	_check(group, "dentro la nube vaga: va piano (%s invece di %s) e gira (%.0f gradi in mezzo secondo, attesi %.0f)" % [_num(wander_speed), _num(M33A_WALK), turned, expected_turn], _near_by(first.length(), wander_speed, 0.01) and _near_by(second.length(), wander_speed, 0.01) and absf(turned - expected_turn) <= 5.0, "%s / %s" % [str(first), str(second)])
	var to_tamer: Vector2 = (horde._tamer_pos - horde._pos[walker]).normalized()
	_check(group, "fuori dalla nube si cammina dritti verso il domatore, a piena velocità", _near_by(horde._vel[walker].length(), M33A_WALK, 0.01) and horde._vel[walker].normalized().dot(to_tamer) > 0.999, str(horde._vel[walker]))
	# Finita la nube, si torna a inseguire e a colpire il domatore.
	await _m33a_wait_until(func() -> bool: return combat.m33a_cloud_count() == 0, reaction.fog_seconds)
	await _frames(2)
	var back: Vector2 = (horde._tamer_pos - horde._pos[wanderer]).normalized()
	var touching: bool = horde._pos[wanderer].distance_to(horde._tamer_pos) <= horde._radius[wanderer] + horde.tamer_data.radius + 0.06
	_check(group, "dopo %s s la nube non c'è più: chi vagava torna verso il domatore" % _num(reaction.fog_seconds), horde._fog_centers.is_empty() and (horde._vel[wanderer].normalized().dot(back) > 0.999 or touching), str(horde._vel[wanderer]))
	_tamer_damage = 0.0
	await _wait(1.5)
	_check(group, "e chi gli sta a contatto torna a colpirlo", _tamer_damage > 0.0, _num(_tamer_damage))
	await _m33a_other_order(reaction, func() -> bool: return combat.m33a_cloud_count() == 1)


func _test_fusione() -> void:
	var reaction: ReactionData = _reaction("Fusione")
	var group: String = "Fusione%s" % _order_text(reaction, 0)
	var ids: PackedInt32Array = await _m33a_setup()
	var elite: int = _place_elite(_at(ELITE_SPOT))
	# Lui e il vicino camminano (il vicino a metà velocità), il lontano anche.
	_walk(ids[0], M33A_WALK)
	_walk(ids[1], M33A_WALK * 0.5)
	_walk(ids[2], M33A_WALK)
	var offset: Vector2 = horde._pos[ids[1]] - horde._pos[ids[0]]
	_react(ids[0], reaction, 0)
	_check_fired(group, reaction, 1)
	await _frames(2)
	var block: int = horde._fuse_group[ids[0]]
	_check(group, "lui e il vicino (entro %s) sono saldati nello stesso blocco; il lontano e l'élite no" % _num(reaction.radius), block != -1 and horde._fuse_group[ids[1]] == block and horde._fuse_group[ids[2]] == -1 and horde._fuse_group[elite] == -1, "%d / %d / %d / élite %d" % [block, horde._fuse_group[ids[1]], horde._fuse_group[ids[2]], horde._fuse_group[elite]])
	var start: Vector2 = horde._pos[ids[0]]
	var far_start: Vector2 = horde._pos[ids[2]]
	var started: float = horde._anim_time
	await _wait(1.0)
	var elapsed: float = horde._anim_time - started
	var block_speed: float = M33A_WALK * 0.5 * reaction.fuse_speed_multiplier
	var moved: Vector2 = horde._pos[ids[0]] - start
	var center: Vector2 = start + offset * 0.5
	var heading: Vector2 = (horde._tamer_pos - center).normalized()
	_check(group, "il blocco si muove insieme: le distanze fra i due restano quelle", (horde._pos[ids[1]] - horde._pos[ids[0]]).distance_to(offset) <= TOLERANCE, "%s invece di %s" % [str(horde._pos[ids[1]] - horde._pos[ids[0]]), str(offset)])
	_check(group, "lento: verso il domatore a %s (il più lento per %s), invece di %s" % [_num(block_speed), _num(reaction.fuse_speed_multiplier), _num(M33A_WALK)], _near_by(moved.length(), block_speed * elapsed, M33A_STEP_TOLERANCE * block_speed) and moved.normalized().dot(heading) > 0.999, "fatti %s in %.2f s" % [_num(moved.length()), elapsed])
	_check(group, "il lontano cammina libero, a piena velocità", _near_by((horde._pos[ids[2]] - far_start).length(), M33A_WALK * elapsed, M33A_STEP_TOLERANCE * M33A_WALK), _num((horde._pos[ids[2]] - far_start).length()))
	await _m33a_wait_until(func() -> bool: return horde._fuse_groups.is_empty(), reaction.fuse_seconds)
	await _frames(2)
	_check(group, "dopo %s s il blocco si scioglie: ognuno torna alla sua velocità" % _num(reaction.fuse_seconds), horde._fuse_group[ids[0]] == -1 and horde._fuse_group[ids[1]] == -1 and _near_by(horde._vel[ids[0]].length(), M33A_WALK, 0.01), "velocità %s" % _num(horde._vel[ids[0]].length()))
	await _m33a_other_order(reaction, func() -> bool: return not horde._fuse_groups.is_empty())


func _test_vetrificato() -> void:
	var reaction: ReactionData = _reaction("Vetrificato")
	var group: String = "Vetrificato%s" % _order_text(reaction, 0)
	var ids: PackedInt32Array = await _m33a_setup()
	var max_hp: float = horde.enemy_types[STATIC].max_hp
	_react(ids[0], reaction, 0)
	_check_fired(group, reaction, 1)
	_check(group, "lui è di vetro per %s s (soglia %s%%), il vicino e il lontano no" % [_num(reaction.glass_seconds), _num(reaction.glass_threshold * 100.0)], _near(horde._glass_left[ids[0]], reaction.glass_seconds) and _near(horde._glass_threshold[ids[0]], reaction.glass_threshold) and horde._glass_left[ids[1]] <= 0.0 and horde._glass_left[ids[2]] <= 0.0, "")
	_strike_plain(ids[0], max_hp * (1.0 - reaction.glass_threshold * 1.5))
	_check(group, "un colpo che lo lascia sopra la soglia non lo rompe", horde._hp[ids[0]] > 0.0, _num(horde._hp[ids[0]]))
	_kills.clear()
	_strike_plain(ids[0], max_hp * reaction.glass_threshold)
	await _frames(2)
	_check(group, "il colpo che lo porta sotto il %s%% lo manda in frantumi (eliminato da chi l'ha colpito)" % _num(reaction.glass_threshold * 100.0), horde._count == 2 and _kills.size() == 1 and _kills[0][0] == SOURCE and _kills[0][1] == Horde.KILL_HIT, "%d nemici, %s" % [horde._count, str(_kills)])
	# Chi non è di vetro resta vivo anche con meno vita (ids sono cambiati: il
	# primo è uscito, l'ultimo ha preso il suo posto).
	var near: int = _index_at(_at(NEAR))
	_strike_plain(near, max_hp * (1.0 - reaction.glass_threshold * 0.5))
	_check(group, "chi non è di vetro resta vivo anche sotto la soglia", near != -1 and horde._hp[near] > 0.0, _num(horde._hp[near] if near != -1 else 0.0))
	# L'élite: soglia più bassa.
	var elite: int = _place_elite(_at(ELITE_SPOT))
	var elite_hp: float = horde.enemy_types[ELITE].max_hp
	_react(elite, reaction, 0)
	_strike_plain(elite, elite_hp * (1.0 - reaction.glass_threshold * 0.5))
	_check(group, "l'élite ha la soglia più bassa (%s%%): sotto il %s%% resta vivo" % [_num(reaction.glass_elite_threshold * 100.0), _num(reaction.glass_threshold * 50.0)], reaction.glass_elite_threshold < reaction.glass_threshold and _near(horde._glass_threshold[elite], reaction.glass_elite_threshold) and horde._hp[elite] > 0.0, _num(horde._hp[elite]))
	_strike_plain(elite, horde._hp[elite] - elite_hp * reaction.glass_elite_threshold * 0.5)
	_check(group, "e va in frantumi sotto la sua soglia", horde._hp[elite] <= 0.0, _num(horde._hp[elite]))
	# Finito il tempo, non è più di vetro.
	var late: int = _place(STATIC, [_at(TARGET + Vector2(0.0, 1.5))])[0]
	_react(late, reaction, 0)
	await _m33a_wait_until(func() -> bool: return horde._glass_left[late] <= 0.0, reaction.glass_seconds + 1.0)
	await _frames(2)
	_strike_plain(late, max_hp * (1.0 - reaction.glass_threshold * 0.5))
	_check(group, "dopo %s s non è più di vetro: sotto la soglia resta vivo" % _num(reaction.glass_seconds), horde._hp[late] > 0.0, _num(horde._hp[late]))
	await _m33a_other_order(reaction, func() -> bool: return horde._glass_left[_index_at(_at(TARGET))] > 0.0)


func _test_radici() -> void:
	var reaction: ReactionData = _reaction("Radici")
	var group: String = "Radici%s" % _order_text(reaction, 0)
	var ids: PackedInt32Array = await _m33a_setup()
	var max_hp: float = horde.enemy_types[STATIC].max_hp
	_areas.clear()
	_react(ids[0], reaction, 0)
	_check_fired(group, reaction, 1)
	var nature: TypeData = _elements["Natura"]
	_check(group, "lui diventa un albero per %s s, il vicino e il lontano no" % _num(reaction.tree_seconds), _near(horde._tree_left[ids[0]], reaction.tree_seconds) and horde._tree_left[ids[1]] <= 0.0 and horde._tree_left[ids[2]] <= 0.0, "")
	var ok: bool = _areas.size() == 1
	if ok:
		var area: Array = _areas[0]
		ok = (area[0] as Vector2).distance_to(_at(TARGET)) <= TOLERANCE and _near(area[1], reaction.tree_view_radius) and _near(area[2], reaction.tree_seconds) and area[3] == nature.color and area[4] == TechniqueData.Vfx.SPIKES
	_check(group, "si vede l'albero a terra sotto di lui (spuntoni verdi, %s s)" % _num(reaction.tree_seconds), ok, str(_areas))
	# Uno che cammina verso il domatore, proprio dietro l'albero.
	var walker: int = _place(STATIC, [_at(TARGET + Vector2(0.0, -2.0))])[0]
	_walk(walker, M33A_WALK)
	# L'albero potrebbe camminare, e prende un colpo che spinge: resta lì.
	_walk(ids[0], M33A_WALK, M33A_STRIKE)
	var push: AttackInfo = AttackInfo.new(0.0, null, false)
	push.leaves_mark = false
	push.knockback = 3.0
	_hit_one(ids[0], push)
	var tree_at: Vector2 = horde._pos[ids[0]]
	await _wait(2.0)
	var gap: float = horde._pos[walker].distance_to(horde._pos[ids[0]])
	_check(group, "l'albero non si muove: né camminando né spinto da un colpo", horde._pos[ids[0]].distance_to(tree_at) <= TOLERANCE, str(horde._pos[ids[0]] - tree_at))
	_check(group, "blocca il passaggio: chi gli cammina contro resta dietro, senza attraversarlo", horde._pos[walker].y < tree_at.y and gap >= (horde._radius[walker] + horde._radius[ids[0]]) * 0.75, "dietro di %s, distanza %s" % [_num(tree_at.y - horde._pos[walker].y), _num(gap)])
	var before: float = horde._hp[ids[0]]
	await _m33a_wait_until(func() -> bool: return horde._tree_left[ids[0]] <= 0.0, reaction.tree_seconds)
	await _frames(1)
	_check(group, "quando torna libero perde il %s%% della vita massima (%s)" % [_num(reaction.tree_max_hp_share * 100.0), _num(max_hp * reaction.tree_max_hp_share)], _near(before - horde._hp[ids[0]], max_hp * reaction.tree_max_hp_share), _num(before - horde._hp[ids[0]]))
	var freed: Vector2 = horde._pos[ids[0]]
	await _wait(0.3)
	_check(group, "e torna a camminare", horde._pos[ids[0]].distance_to(freed) > 0.2, _num(horde._pos[ids[0]].distance_to(freed)))
	# L'élite: albero più corto, perde di meno, e non lancia i suoi colpi.
	var elite_group: String = "Radici sull'élite"
	await _m33a_setup()
	var elite: int = _place_elite(_at(ELITE_SPOT))
	var elite_hp: float = horde.enemy_types[ELITE].max_hp
	_react(elite, reaction, 0)
	await _frames(2)
	var elite_seconds: float = reaction.tree_seconds * reaction.tree_elite_multiplier
	_check(elite_group, "l'élite resta albero meno (%s s) e intanto è tenuto fermo (non lancia i suoi colpi)" % _num(elite_seconds), elite_seconds < reaction.tree_seconds and horde._tree_left[elite] <= elite_seconds and horde._tree_left[elite] > elite_seconds - 0.2 and _held.get(horde._elite_id[elite], 0) == 1, "%.2f s, tenuto %s" % [horde._tree_left[elite], str(_held)])
	await _m33a_wait_until(func() -> bool: return horde._tree_left[elite] <= 0.0, elite_seconds + 0.5)
	await _frames(2)
	_check(elite_group, "poi perde il %s%% della vita massima (meno dei comuni) e non è più fermo" % _num(reaction.tree_elite_max_hp_share * 100.0), reaction.tree_elite_max_hp_share < reaction.tree_max_hp_share and _near(elite_hp - horde._hp[elite], elite_hp * reaction.tree_elite_max_hp_share) and _held.get(horde._elite_id[elite], 1) == 0, _num(elite_hp - horde._hp[elite]))
	await _m33a_other_order(reaction, func() -> bool: return horde._tree_left[_index_at(_at(TARGET))] > 0.0)


func _test_tempesta() -> void:
	var reaction: ReactionData = _reaction("Tempesta di sabbia")
	var group: String = "Tempesta di sabbia%s" % _order_text(reaction, 0)
	var ids: PackedInt32Array = await _m33a_setup()
	# Uno sulla strada della tempesta (che parte lontano dal domatore).
	var ahead: int = _place(STATIC, [_at(TARGET + Vector2(0.0, -3.5))])[0]
	_react(ids[0], reaction, 0)
	_check_fired(group, reaction, 1)
	var centers: PackedVector2Array = combat.m33a_storm_centers()
	_check(group, "nasce una tempesta sola, su di lui", centers.size() == 1 and centers[0].distance_to(_at(TARGET)) <= TOLERANCE, str(centers))
	var near_start: Vector2 = horde._pos[ids[1]]
	var far_start: Vector2 = horde._pos[ids[2]]
	var ahead_start: Vector2 = horde._pos[ahead]
	var started: float = horde._anim_time
	await _wait(1.0)
	var elapsed: float = horde._anim_time - started
	var now: Vector2 = combat.m33a_storm_centers()[0]
	_check(group, "si sposta da sola, lontano dal domatore (%s al secondo)" % _num(reaction.storm_move_speed), _near_by(now.distance_to(_at(TARGET)), reaction.storm_move_speed * elapsed, M33A_STEP_TOLERANCE * reaction.storm_move_speed) and now.distance_to(horde._tamer_pos) > _at(TARGET).distance_to(horde._tamer_pos), "%s in %.2f s" % [_num(now.distance_to(_at(TARGET))), elapsed])
	_check(group, "trascina il vicino verso il suo centro; il lontano resta dov'è", horde._pos[ids[1]].distance_to(near_start) > 0.3 and horde._pos[ids[1]].distance_to(now) < near_start.distance_to(_at(TARGET)) and horde._pos[ids[2]] == far_start, "vicino %s, lontano %s" % [_num(horde._pos[ids[1]].distance_to(near_start)), _num(horde._pos[ids[2]].distance_to(far_start))])
	await _wait(1.0)
	_check(group, "e chi incontra sulla sua strada", horde._pos[ahead].distance_to(ahead_start) > 0.3, _num(horde._pos[ahead].distance_to(ahead_start)))
	await _m33a_wait_until(func() -> bool: return combat.m33a_storm_centers().is_empty(), reaction.storm_seconds)
	await _frames(2)
	_check(group, "dopo %s s la tempesta finisce: l'orda non la vede più" % _num(reaction.storm_seconds), horde._storm_centers.is_empty(), str(horde._storm_centers))
	await _m33a_other_order(reaction, func() -> bool: return combat.m33a_storm_centers().size() == 1)


func _test_innesto() -> void:
	var reaction: ReactionData = _reaction("Innesto")
	var group: String = "Innesto%s" % _order_text(reaction, 0)
	var ids: PackedInt32Array = await _m33a_setup()
	# Lui è a contatto col domatore e lo colpisce; un altro nemico gli è vicino.
	horde._pos[ids[0]] = _at(M33A_TOUCH)
	horde._pos[ids[1]] = _at(M33A_TOUCH + Vector2(1.6, 0.0))
	_walk(ids[0], M33A_WALK, M33A_STRIKE)
	await _wait(1.5)
	var before: float = _tamer_damage
	var hit: float = M33A_STRIKE * reaction.graft_damage_multiplier
	horde._hp[ids[1]] = hit * 1.5
	_tamer_damage = 0.0
	_kills.clear()
	var far_hp: float = horde._hp[ids[2]]
	_react(ids[0], reaction, 0)
	_check_fired(group, reaction, 1)
	_check(group, "lui è innestato per %s s; i mostri non lo prendono più di mira (il vicino sì)" % _num(reaction.graft_seconds), _near(horde._graft_left[ids[0]], reaction.graft_seconds) and horde._graft_left[ids[1]] <= 0.0 and not is_finite(horde.nearest_enemy_position(horde._pos[ids[0]], 0.3).x) and is_finite(horde.nearest_enemy_position(horde._pos[ids[1]], 0.3).x), "")
	await _wait(2.5)
	_check(group, "prima colpiva il domatore (%s); innestato non lo colpisce più" % _num(before), before > 0.0 and is_zero_approx(_tamer_damage), _num(_tamer_damage))
	_check(group, "va a colpire il nemico vicino (%s a colpo, %s volte il suo danno) e lo elimina: è del mostro della tecnica" % [_num(hit), _num(reaction.graft_damage_multiplier)], _kills.size() == 1 and _kills[0][0] == SOURCE and _kills[0][1] == Horde.KILL_STATE and horde._count == 2, str(_kills))
	var grafted: int = -1
	for i: int in horde._count:
		if horde._graft_left[i] > 0.0:
			grafted = i
	var far: int = _far_of(grafted)
	_check(group, "il lontano (fuori portata) non lo tocca", grafted != -1 and far != -1 and _near(horde._hp[far], far_hp), "")
	await _m33a_wait_until(func() -> bool: return horde._graft_left[grafted] <= 0.0, reaction.graft_seconds)
	_tamer_damage = 0.0
	await _wait(2.0)
	_check(group, "dopo %s s torna nemico: i mostri lo mirano e lui torna a colpire il domatore" % _num(reaction.graft_seconds), is_finite(horde.nearest_enemy_position(horde._pos[grafted], 0.3).x) and _tamer_damage > 0.0, _num(_tamer_damage))
	# L'élite: innestato per meno tempo, e intanto non lancia i suoi colpi.
	var elite_group: String = "Innesto sull'élite"
	await _m33a_setup()
	var elite: int = _place_elite(_at(ELITE_SPOT))
	_react(elite, reaction, 0)
	await _frames(2)
	var elite_seconds: float = reaction.graft_seconds * reaction.graft_elite_multiplier
	_check(elite_group, "l'élite è innestato meno (%s s) e intanto non lancia i suoi colpi" % _num(elite_seconds), elite_seconds < reaction.graft_seconds and horde._graft_left[elite] <= elite_seconds and horde._graft_left[elite] > elite_seconds - 0.2 and _held.get(horde._elite_id[elite], 0) == 1, "%.2f s" % horde._graft_left[elite])
	await _m33a_other_order(reaction, func() -> bool: return horde._graft_left[_index_at(_at(TARGET))] > 0.0)


func _test_corrente_ascensionale() -> void:
	var reaction: ReactionData = _reaction("Corrente ascensionale")
	var group: String = "Corrente ascensionale%s" % _order_text(reaction, 0)
	var ids: PackedInt32Array = await _m33a_setup()
	# Lui a contatto col domatore (lo colpisce), il vicino che cammina, un élite.
	horde._pos[ids[0]] = _at(M33A_TOUCH)
	horde._pos[ids[1]] = _at(M33A_TOUCH + Vector2(1.2, -0.6))
	var elite: int = _place_elite(_at(M33A_TOUCH + Vector2(-1.5, -0.6)))
	_walk(ids[0], 0.0, M33A_STRIKE)
	await _wait(1.5)
	var before: float = _tamer_damage
	_walk(ids[1], M33A_WALK)
	_tamer_damage = 0.0
	_knocked = 0
	var near_at: Vector2 = horde._pos[ids[1]]
	var elite_stagger: int = horde._stagger[elite]
	_react(ids[0], reaction, 0)
	_check_fired(group, reaction, 1)
	var elite_seconds: float = reaction.lift_seconds * reaction.lift_elite_multiplier
	_check(group, "lui e il vicino (entro %s) sono sollevati per %s s, l'élite per %s s, il lontano no" % [_num(reaction.radius), _num(reaction.lift_seconds), _num(elite_seconds)], _near(horde._lift_left[ids[0]], reaction.lift_seconds) and _near(horde._lift_left[ids[1]], reaction.lift_seconds) and _near(horde._lift_left[elite], elite_seconds) and horde._lift_left[ids[2]] <= 0.0, "")
	await _wait(reaction.lift_rise_seconds + 0.3)
	var drawn: float = horde._buffer[ids[0] * Horde.STRIDE + 7]
	var standing: float = horde._quad_basis.y.y * horde._kind_draw_half[STATIC]
	_check(group, "sono in aria (%s) e disegnati più in alto (anche l'ombra segue)" % _num(reaction.lift_height), _near(horde.lift_of(ids[0]), reaction.lift_height) and _near(horde.lift_of(ids[1]), reaction.lift_height) and drawn >= standing + horde._quad_basis.y.y * reaction.lift_height * 0.9 and horde.lift_of(ids[2]) == 0.0, "alto %s, disegnato a %s (in piedi %s)" % [_num(horde.lift_of(ids[0])), _num(drawn), _num(standing)])
	_check(group, "sospesi non si muovono (il vicino cammina, ma resta lì) e l'élite non lancia i suoi colpi", horde._pos[ids[1]].distance_to(near_at) <= TOLERANCE and _held.get(horde._elite_id[elite], 0) == 1, _num(horde._pos[ids[1]].distance_to(near_at)))
	await _m33a_wait_until(func() -> bool: return horde._lift_left[ids[0]] <= 0.0, reaction.lift_seconds)
	await _frames(2)
	_check(group, "prima colpiva il domatore (%s); sospeso non l'ha colpito" % _num(before), before > 0.0 and is_zero_approx(_tamer_damage), _num(_tamer_damage))
	_check(group, "poi ricadono a terra: lui e il vicino in knockdown (2 knockdown contati), il lontano in piedi", horde._state[ids[0]] == Horde.STATE_DOWNED and horde._state[ids[1]] == Horde.STATE_DOWNED and horde._state[ids[2]] != Horde.STATE_DOWNED and _knocked == 2 and horde.lift_of(ids[0]) == 0.0, "%d knockdown" % _knocked)
	_check(group, "l'élite ricade prima e prende una tacca di Squilibrio (non va a terra)", horde._state[elite] != Horde.STATE_DOWNED and horde._stagger[elite] == elite_stagger + 1, "tacche %d (prima %d)" % [horde._stagger[elite], elite_stagger])
	await _m33a_other_order(reaction, func() -> bool: return horde._lift_left[_index_at(_at(TARGET))] > 0.0)


# Rigoglio (passo M33b) fa ricominciare anche la nube di Vapore e la
# tempesta di sabbia che gli sono vicine.
func _test_m33a_renew() -> void:
	var group: String = "Rigoglio su nube e tempesta"
	var ids: PackedInt32Array = await _m33a_setup()
	_react(ids[0], _reaction("Vapore"), 0)
	_react(ids[1], _reaction("Tempesta di sabbia"), 0)
	await _wait(1.0)
	var cloud_before: float = combat._clouds[0][0]
	var storm_before: float = combat._storms[0][0]
	var renew: ReactionData = _reaction("Rigoglio")
	_fired.clear()
	_react(ids[0], renew, 0)
	_check(group, "dopo 1 s la nube e la tempesta tornano alla durata piena (%s s e %s s)" % [_num(_reaction("Vapore").fog_seconds), _num(_reaction("Tempesta di sabbia").storm_seconds)], _fired.size() == 1 and cloud_before < _reaction("Vapore").fog_seconds - 0.5 and _near(combat._clouds[0][0], _reaction("Vapore").fog_seconds) and _near(combat._storms[0][0], _reaction("Tempesta di sabbia").storm_seconds), "nube %.2f -> %.2f, tempesta %.2f -> %.2f" % [cloud_before, combat._clouds[0][0], storm_before, combat._storms[0][0]])
	_m33a_clear_field()


# Il tempo a frame: 300 nemici, e le 7 reazioni del passo che scattano tutte
# insieme su 7 gruppi attorno al domatore. Si misura il ciclo dell'orda con
# gli stati del passo e senza (stessa folla, il tempo di gioco non scorre), a
# blocchi alternati: vale il blocco migliore di ognuno.
func _test_m33a_time() -> void:
	var group: String = "Tempo a frame (M33a)"
	await _m33a_setup()
	var t: Vector2 = horde._tamer_pos
	var points: Array[Vector2] = []
	for k: int in M33A_PERF_ENEMIES - horde._count:
		points.append(t + Vector2.from_angle(k * 2.39996323) * (3.0 + 13.0 * sqrt(float(k) / M33A_PERF_ENEMIES)))
	var ids: PackedInt32Array = _place(STATIC, points)
	for i: int in ids:
		_walk(i, M33A_WALK * 0.5, M33A_STRIKE)
	var reactions: Array[ReactionData] = []
	for reaction_name: String in EXPECTED_M33A:
		reactions.append(_reaction(reaction_name))
	_fired.clear()
	for k: int in reactions.size():
		var center: Vector2 = t + Vector2.from_angle(TAU * k / reactions.size()) * M33A_PERF_RING
		horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, center, center, M33A_PERF_AREA, AttackInfo.new(0.0, reactions[k].element_a, false))
		var launch: AttackInfo = AttackInfo.new(0.0, reactions[k].element_b, false)
		launch.can_react = true
		launch.source = SOURCE
		horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, center, center, M33A_PERF_AREA, launch)
	await _frames(3)
	var touched: int = 0
	for i: int in horde._count:
		if horde._glass_left[i] > 0.0 or horde._tree_left[i] > 0.0 or horde._lift_left[i] > 0.0 or horde._graft_left[i] > 0.0 or horde._fuse_group[i] != -1:
			touched += 1
	var names: PackedStringArray = PackedStringArray()
	for item: Array in _fired:
		names.append((item[0] as ReactionData).display_name)
	_check(group, "con %d nemici scattano le 7 reazioni insieme (%d nemici con uno stato del passo, una nube, una tempesta)" % [horde._count, touched], horde._count >= M33A_PERF_ENEMIES and _fired.size() == reactions.size() and touched >= 30 and combat.m33a_cloud_count() == 1 and combat.m33a_storm_centers().size() == 1, ", ".join(names))
	var fog: Array = [horde._fog_centers, horde._fog_radii, horde._fog_speeds, horde._fog_turns]
	var storms: Array = [horde._storm_centers, horde._storm_radii, horde._storm_pulls]
	var with_ms: float = INF
	var without_ms: float = INF
	for block: int in M33A_PERF_BLOCKS:
		horde._m33a_on = true
		horde.on_vapor_clouds_changed(fog[0], fog[1], fog[2], fog[3])
		horde.on_sandstorms_changed(storms[0], storms[1], storms[2])
		var start: int = Time.get_ticks_usec()
		for k: int in M33A_PERF_ROUNDS:
			horde._update_enemies(0.0)
		with_ms = minf(with_ms, (Time.get_ticks_usec() - start) / 1000.0 / M33A_PERF_ROUNDS)
		horde._m33a_on = false
		horde.on_vapor_clouds_changed(PackedVector2Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array())
		horde.on_sandstorms_changed(PackedVector2Array(), PackedFloat32Array(), PackedFloat32Array())
		start = Time.get_ticks_usec()
		for k: int in M33A_PERF_ROUNDS:
			horde._update_enemies(0.0)
		without_ms = minf(without_ms, (Time.get_ticks_usec() - start) / 1000.0 / M33A_PERF_ROUNDS)
	horde._m33a_on = true
	horde.on_vapor_clouds_changed(fog[0], fog[1], fog[2], fog[3])
	horde.on_sandstorms_changed(storms[0], storms[1], storms[2])
	print("  tempo a frame dell'orda: %.3f ms con le 7 reazioni del passo M33a (%d nemici toccati), %.3f ms senza" % [with_ms, touched, without_ms])
	_check(group, "le 7 reazioni insieme costano meno di %.1f ms a frame in più" % M33A_PERF_MAX_EXTRA_MS, with_ms - without_ms < M33A_PERF_MAX_EXTRA_MS, "%.3f ms con, %.3f senza" % [with_ms, without_ms])
	_m33a_clear_field()


# --- Passo M33a: aiuti ----------------------------------------------------------

# Nell'altro ordine (segno del secondo elemento, tecnica del primo): la stessa
# reazione, e quello che fa si vede (made).
func _m33a_other_order(reaction: ReactionData, made: Callable) -> void:
	var group: String = "%s%s" % [reaction.display_name, _order_text(reaction, 1)]
	var ids: PackedInt32Array = await _m33a_setup()
	_react(ids[0], reaction, 1)
	_check_fired(group, reaction, 1)
	await _frames(2)
	_check(group, "fa la stessa cosa", made.call(), "")
	_m33a_clear_field()


# Toglie nubi, tempeste e blocchi del passo, poi tutti i nemici (come _setup).
func _m33a_setup() -> PackedInt32Array:
	_m33a_clear_field()
	# Le aree di prima (la pozza delle carte dura 5 s) finiscono a tempo di
	# gioco: si aspetta a tempo, non a frame.
	await _m33a_wait_until(func() -> bool: return combat._burns.is_empty(), 8.0)
	var ids: PackedInt32Array = await _setup()
	_tamer_damage = 0.0
	_knocked = 0
	_kills.clear()
	return ids


func _m33a_clear_field() -> void:
	combat._clouds.clear()
	combat._emit_clouds()
	combat._storms.clear()
	combat.sandstorms_changed.emit(PackedVector2Array(), PackedFloat32Array(), PackedFloat32Array())
	horde._fuse_groups.clear()


# La posa: per le reazioni del passo i nemici camminano (e colpiscono), così si
# vede come cambia il loro modo di muoversi.
func _m33a_pose_extras(reaction: ReactionData, ids: PackedInt32Array) -> void:
	if not EXPECTED_M33A.has(reaction.display_name):
		return
	_m33a_clear_field()
	for i: int in ids:
		_walk(i, M33A_WALK * 0.6, M33A_STRIKE)


func _walk(i: int, speed: float, damage: float = 0.0) -> void:
	horde._speed[i] = speed
	horde._attack_damage[i] = damage


# Un colpo senza elemento, segno né stati, dell'autore della prova.
func _strike_plain(i: int, damage: float) -> void:
	var attack: AttackInfo = AttackInfo.new(damage, null, false)
	attack.leaves_mark = false
	attack.source = SOURCE
	_hit_one(i, attack)


# Il nemico vivo che sta (quasi) in point, -1 se non c'è.
func _index_at(point: Vector2) -> int:
	for i: int in horde._count:
		if horde._hp[i] > 0.0 and horde._pos[i].distance_to(point) <= 0.01:
			return i
	return -1


func _far_of(grafted: int) -> int:
	for i: int in horde._count:
		if i != grafted and horde._hp[i] > 0.0:
			return i
	return -1


func _m33a_wait_until(done: Callable, seconds: float) -> void:
	var end: float = _time + seconds + 1.0
	while not done.call() and _time < end:
		await get_tree().process_frame


func _near_by(value: float, expected: float, tolerance: float) -> bool:
	return absf(value - expected) <= tolerance


# Dopo le carte (passo M33a): Corrente ampia solleva anche chi è più lontano,
# Radici tenaci tiene l'albero più a lungo.
func _test_m33a_cards() -> void:
	var group: String = "Carte (M33a)"
	var lift_card: ReactionData = horde._reactions[type_chart.reactions.find(_reaction("Corrente ascensionale"))]
	var ids: PackedInt32Array = await _m33a_setup()
	var reach: int = _place(STATIC, [_at(TARGET + Vector2(0.0, lift_card.radius - 0.2))])[0]
	_react(ids[0], _reaction("Corrente ascensionale"), 0)
	_check(group, "Corrente ampia: solleva anche chi è a %s (prima il raggio era %s)" % [_num(lift_card.radius - 0.2), _num(_reaction("Corrente ascensionale").radius)], horde._lift_left[reach] > 0.0 and lift_card.radius - 0.2 > _reaction("Corrente ascensionale").radius + horde.enemy_types[STATIC].radius, "")
	var tree_card: ReactionData = horde._reactions[type_chart.reactions.find(_reaction("Radici"))]
	ids = await _m33a_setup()
	_react(ids[0], _reaction("Radici"), 0)
	_check(group, "Radici tenaci: resta albero %s s (prima %s)" % [_num(tree_card.tree_seconds), _num(_reaction("Radici").tree_seconds)], _near(horde._tree_left[ids[0]], tree_card.tree_seconds) and tree_card.tree_seconds > _reaction("Radici").tree_seconds, "%.2f s" % horde._tree_left[ids[0]])
	_m33a_clear_field()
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
	all.merge(EXPECTED_M33A)
	all.merge(EXPECTED_M33B)
	return all
