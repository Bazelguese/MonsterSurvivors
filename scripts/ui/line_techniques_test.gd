extends CanvasLayer
## Scena di prova del passo 19: le 16 tecniche dello stadio 1 delle 8 linee,
## aggiornata col passo M2 delle mosse: ora sono mosse coi nomi inglesi, e
## Second Wind (gruppo 2) spinge tutta la squadra, Chomp (gruppo 3) morde un
## nemico solo e fa più danno su chi ha già lo stato del suo elemento, e nel
## gruppo 3 il lemure usa Tail Sweep, una mossa del corpo che prende
## l'elemento della sua coda (Fulmine) e non quello del file (Fuoco).
## Mette in squadra tre mostri (Tab passa al gruppo successivo; da riga di
## comando -- --group=2), fa arrivare nemici e lancia da sola le 6 tecniche
## della squadra, una dopo l'altra (P ferma e riavvia il lancio automatico).
## Si possono lanciare anche a mano, dal Focus (Spazio, poi 1-3 o A / D per
## il mostro e clic sulla tecnica). Il lancio automatico mette la tecnica in
## coda a Focus chiuso, così parte subito (il lancio diretto non c'è più).
## Ogni lancio, automatico o a mano, viene controllato: area e statistiche,
## danno, stati portati sul nemico, e quello che fa di speciale la tecnica
## (scatto arrivato, scudo, velocità, raffica, catena, tagliola, corrotti,
## spinta, terrore). Il risultato di ogni lancio si legge nel pannello Output;
## dopo report_after secondi c'è il resoconto del gruppo:
## "Mosse di oggi: tutto come previsto (gruppo N, M controlli)." oppure cosa no.
## Dal passo M4 (quattro posti) a inizio run un mostro ha le firme del suo
## stadio 1 più le mosse d'inizio: per provare sempre le stesse 16 mosse, la
## prova sceglie per ognuno le mosse d'inizio (set_start_moves) che insieme
## alle firme fanno le 2 tecniche dello stadio 1 di prima (OLD_STAGE_ONE), e le
## lancia nell'ordine di prima (le firme ora stanno nei primi posti: con un
## altro ordine Second Wind partiva sopra Wing Frenzy e sulla Srotolata, e le
## misure di velocità si mescolavano).
## Dal passo M13 Wing Frenzy non è più un potenziamento a tempo: porta il
## battito del colibrì al massimo (si controlla quello, e che non colpisce).
## La tagliola (2026-12-05) si controlla sui colpi di QUELLA tagliola: quale
## tagliola è scattata lo dice il combattimento (trap_removed col suo centro,
## subito prima di trap_sprung), quanti nemici ha preso lo dice l'orda
## (enemies_struck della tagliola, nello stesso momento); il danno è il numero
## sul punto del nemico preso. Prima contava tutti i numeri grigi uguali al
## danno della tagliola per un fattore: anche il morso base della tartaruga
## (9 x 1,4 = 12,6, uguale a 8,4 x corrotto x armatura rotta), e un nemico
## preso, morto per altri colpi, veniva cercato fra i vicini.
## Con -- --quit-at-end si chiude da sola dopo il resoconto.

const EFFECT_NAMES: PackedStringArray = ["danno", "danno e area a terra", "scatto", "illusione", "scudo", "spinta", "cura e scotta", "stordisce", "gorgo", "All-Out", "scatto con scia di fuoco", "scatto verso il domatore", "potenziamento", "catena", "trappola", "balzo", "pioggia", "sotto terra", "pioggia di cristalli", "ventaglio di foglie", "aghi", "potenziamento alla squadra", "fulmini attorno", "raffica di graffi", "scarica della batteria", "battito al massimo"]
## Le 2 tecniche dello stadio 1 di ogni linea prima del passo M4, in ordine:
## le firme le ha già, le altre la prova le dà come mosse d'inizio.
const OLD_STAGE_ONE: Dictionary = {
	"res://data/monsters/furetto_mascherato.tres": ["res://data/moves/fire/blaze_trail.tres", "res://data/moves/signatures/riposte.tres"],
	"res://data/monsters/medusa_ciclope.tres": ["res://data/moves/signatures/transfix.tres", "res://data/moves/water/bubble_guard.tres"],
	"res://data/monsters/talpa_geode.tres": ["res://data/moves/signatures/fault_line.tres", "res://data/moves/earth/boulder_toss.tres"],
	"res://data/monsters/lumaca_felce.tres": ["res://data/moves/air/second_wind.tres", "res://data/moves/signatures/unfurl.tres"],
	"res://data/monsters/colibri_vortice.tres": ["res://data/moves/body/feather_dart.tres", "res://data/moves/signatures/wing_frenzy.tres"],
	"res://data/monsters/lemure.tres": ["res://data/moves/lightning/skybolt.tres", "res://data/moves/lightning/forked_lightning.tres"],
	"res://data/monsters/tartaruga_cyborg.tres": ["res://data/moves/signatures/bear_trap.tres", "res://data/moves/signatures/clamp_down.tres"],
	"res://data/monsters/tasso_occhi.tres": ["res://data/moves/signatures/third_eye.tres", "res://data/moves/body/chomp.tres"],
}
## Gruppo 3: il terzo mostro della lista (il lemure) entra con la sola Tail
## Sweep come mossa d'inizio (il lemure non ha firme col file): una mossa del
## corpo il cui file è di Fuoco (del furetto), ma che in mano al lemure è di
## Fulmine, l'elemento della sua coda (MOSSE.md, "Catalogo del corpo").
const BODY_GROUP: int = 2
const BODY_SLOT: int = 2
const BODY_MOVE_PATH: String = "res://data/moves/body/tail_sweep.tres"
## Dopo il lancio, per quanti secondi di gioco i colpi di quell'elemento
## contano per quella tecnica.
const HIT_WINDOW: float = 0.35
const HIT_FRAMES: int = 2
## Tolleranza relativa sul danno dei colpi (la Corruzione e le statistiche
## moltiplicano dei float).
const DAMAGE_TOLERANCE: float = 0.02
## Tolleranza sulle misure (unità).
const SIZE_TOLERANCE: float = 0.01
## Uno scatto è arrivato se il mostro passa così vicino al punto d'arrivo.
const ARRIVE_TOLERANCE: float = 0.3
## Il nemico preso dalla tagliola è inchiodato: niente lo sposta, neanche la
## calca, quindi resta esattamente sul punto. Lo si cerca lì, con questo
## margine (il vicino più stretto, per la calca, sta a un raggio di nemico).
## Si guarda a ogni frame fino a 0,4 dello stordimento; se sparisce prima
## dev'essere morto lì (enemies_defeated_by su quel punto), altrimenti si è
## mosso.
const IMMOBILE_TOLERANCE: float = 0.05
## Quanti frame aspettare la notizia della morte del nemico preso (l'orda
## toglie i morti al frame dopo) prima di dire che si è mosso.
const DEATH_NEWS_FRAMES: int = 3
## Quanto lontano mettere le tagliole della prova del massimo (nessun nemico).
const FAR_AWAY: Vector2 = Vector2(400.0, 400.0)

# Il gruppo resta tra un ricaricamento della scena e l'altro.
static var _group: int = 0
static var _args_read: bool = false
static var _quit_at_end: bool = false

## Le 8 linee a gruppi di tre, uno dopo l'altro.
@export var squads: Array[MonsterData] = []
@export var squad: Squad
@export var tamer: Tamer
@export var horde: Horde
@export var combat: CombatSystem
@export var time_system: TimeSystem
## Ogni quanti secondi arrivano altri nemici, e quanti; solo se in tutto sono
## meno di max_enemies.
@export var spawn_every: float = 2.0
@export var spawn_amount: int = 30
@export var max_enemies: int = 160
## Ogni quanti secondi di gioco parte la tecnica successiva, e per quanto al
## massimo aspetta che un nemico sia a tiro.
@export var cast_every: float = 3.5
@export var wait_for_target: float = 4.0
## A che secondo di gioco la prova apre il Focus da sola, mette in coda una
## tecnica per mostro (come farebbe la mira) e lo richiude (0 = mai).
@export var focus_round_at: float = 24.0
## Dopo quanti secondi di gioco scrivere il resoconto (0 = mai).
@export var report_after: float = 48.0

var _monsters: Array[MonsterData] = []
var _techniques: Array[TechniqueData] = []  # quelle in campo, dalla squadra
var _sources: Array[TechniqueData] = []  # i file, stesso ordine
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _label: Label
var _time: float = 0.0  # secondi di gioco
var _sim_speed: float = 1.0
var _focus_active: bool = false
var _auto: bool = true
var _spawn_left: float = 0.0
var _cast_left: float = 2.0
var _waited: float = 0.0
var _next_slot: int = 0  # in _cast_order
# Gli slot nell'ordine in cui lanciarli: quello dello stadio 1 di prima.
var _cast_order: PackedInt32Array = PackedInt32Array()
var _reported: bool = false
var _enemy_count: int = 0
var _tamer_pos: Vector2 = Vector2.ZERO
var _positions: PackedVector2Array = PackedVector2Array()
# Strada dei mostri: per ognuno, [tempo, posizione] degli ultimi secondi.
var _history: Array = [[], [], []]
# Tempi degli attacchi base lanciati da ogni mostro (per la Frenesia).
var _shots: Array = [[], [], []]
# L'ultimo potenziamento partito per ogni mostro: [tempo, moltiplicatore]. La
# squadra lo segnala appena prima che la tecnica parta.
var _last_boost: Array = [[-INF, 1.0], [-INF, 1.0], [-INF, 1.0]]
var _burn_ends: int = 0
# I controlli fatti una volta all'inizio (elementi e nomi) e cosa non va.
var _static_checks: int = 0
var _static_problems: PackedStringArray = PackedStringArray()

# Quello che il combattimento fa mentre una tecnica parte.
var _capturing: bool = false
var _cap_areas: Array = []
var _cap_links: int = 0
# Quanti nemici l'orda dice di aver colpito col colpo di lancio (enemies_struck:
# arriva subito, non a fine frame come i numeri del danno).
var _cap_struck: int = 0
# Il frame in cui la prova ha segnato i nemici prima di Chomp: i suoi colpi
# senza danno (dello stesso colore) non sono di nessuna tecnica.
var _prep_frame: int = -100
var _cap_terrified: int = 0
var _cap_shield: bool = false
var _cap_traps: int = -1
var _cap_front: float = INF

# Un controllo per ogni lancio (Dictionary), e lo stato di ogni tecnica:
# 0 = non ancora, 1 = in prova, 2 = tutto bene, 3 = qualcosa non va.
var _checks: Array = []
var _status: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0])
var _last_problems: Array = [[], [], [], [], [], []]
# Prova del massimo delle tagliole.
var _max_test_done: bool = false
var _max_traps_seen: int = 0
var _trap_count: int = 0
# La tagliola che sta scattando: il centro dell'ultima tolta (il combattimento
# la toglie subito prima di dire trap_sprung) e i nemici presi dalle tagliole
# dall'ultimo scatto (enemies_struck arriva durante il colpo, prima).
var _removed_trap_center: Vector2 = Vector2.INF
var _trap_struck: int = 0
# Il giro di Focus fatto dalla prova: 0 = da fare, 1 = aperto, 2 = in coda, 3 = fatto.
var _focus_step: int = 0
var _focus_wait: float = 0.0
var _focus_queued: int = 0
var _round_slots: PackedInt32Array = PackedInt32Array()  # messe in coda dal giro di Focus, non ancora partite


func _ready() -> void:
	if not _args_read:
		_args_read = true
		for arg: String in OS.get_cmdline_user_args():
			if arg.begins_with("--group="):
				_group = maxi(arg.trim_prefix("--group=").to_int() - 1, 0)
			elif arg == "--quit-at-end":
				_quit_at_end = true
	var groups: int = maxi(int(squads.size() / 3.0), 1)
	_group = _group % groups
	for k: int in 3:
		var data: MonsterData = squads[_group * 3 + k]
		_monsters.append(data)
		var start: Array[TechniqueData] = []
		for move: TechniqueData in _old_moves(k):
			if not data.signature_moves_at(0).has(move):
				start.append(move)
		squad.set_start_moves(k, start)
	_label = Label.new()
	# In alto a destra: a sinistra c'è il pannello di debug, in basso l'HUD.
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.offset_right = -16.0
	_label.offset_top = 16.0
	_label.add_theme_font_size_override(&"font_size", 20)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	# L'ordine conta: prima del combattimento, il combattimento, dopo. Così
	# tutto quello che il combattimento chiede per una tecnica si vede qui.
	squad.technique_launched.connect(_before_launch)
	squad.technique_launched.connect(combat.on_technique_launched)
	squad.technique_launched.connect(_after_launch)
	squad.monster_positions_changed.connect(combat.on_monster_positions_changed)
	squad.techniques_ready.connect(_on_techniques_ready)
	squad.technique_cooldowns_changed.connect(func(remaining: PackedFloat32Array) -> void: _cooldowns = remaining)
	squad.monster_positions_changed.connect(_on_monster_positions_changed)
	squad.base_attack_fired.connect(_on_base_attack_fired)
	squad.base_area_attack_fired.connect(_on_base_area_attack_fired)
	squad.boost_changed.connect(_on_boost_changed)
	combat.area_damage_requested.connect(_on_area_damage_requested)
	combat.shield_changed.connect(_on_shield_changed)
	combat.traps_changed.connect(_on_traps_changed)
	combat.trap_removed.connect(func(center: Vector2) -> void: _removed_trap_center = center)
	combat.trap_sprung.connect(_on_trap_sprung)
	horde.enemy_count_changed.connect(func(count: int) -> void: _enemy_count = count)
	horde.enemies_hit.connect(_on_enemies_hit)
	# Solo i colpi delle tecniche (dal passo M12 anche la stoccata del furetto
	# a segno manda enemies_struck, senza tecnica, per l'ardore).
	horde.enemies_struck.connect(func(count: int, _source: int, technique: TechniqueData) -> void: _cap_struck += count if _capturing and technique != null else 0)
	# I nemici presi da una tagliola: l'orda lo dice durante il colpo dello scatto.
	horde.enemies_struck.connect(func(count: int, _source: int, technique: TechniqueData) -> void: _trap_struck += count if technique != null and technique.effect == TechniqueData.Effect.TRAP else 0)
	horde.enemies_defeated_by.connect(_on_enemies_defeated_by)
	horde.chain_struck.connect(_on_chain_struck)
	horde.enemies_terrified.connect(func(count: int, _source: int) -> void: _cap_terrified += count if _capturing else 0)
	horde.burns_ended.connect(func(positions: PackedVector2Array, _max_hps: PackedFloat32Array, _died: PackedByteArray, _sources: PackedInt32Array, _elites: PackedByteArray) -> void: _burn_ends += positions.size())
	horde.tamer_hit.connect(_on_tamer_hit)
	tamer.hp_changed.connect(_on_tamer_hp_changed)
	tamer.damaged.connect(_on_tamer_damaged)
	tamer.position_changed.connect(func(p: Vector3) -> void: _tamer_pos = Vector2(p.x, p.z))
	time_system.sim_speed_changed.connect(func(speed: float) -> void: _sim_speed = speed)
	time_system.focus_changed.connect(func(active: bool) -> void: _focus_active = active)
	squad.on_squad_chosen(_monsters)
	horde.spawn(spawn_amount * 2)
	_spawn_left = spawn_every
	var names: PackedStringArray = PackedStringArray()
	for data: MonsterData in _monsters:
		names.append(data.display_name)
	print("Mosse di oggi: gruppo %d di %d: %s." % [_group + 1, groups, ", ".join(names)])
	for slot: int in _techniques.size():
		var technique: TechniqueData = _techniques[slot]
		print("  %d. %s (%s, %s), di %s." % [slot + 1, technique.display_name, technique.type.display_name, EFFECT_NAMES[technique.effect], _monsters[_owner_slots[slot]].display_name])
	_check_elements()


# Prima di tutto: ogni mossa in campo ha l'elemento giusto (quello del file;
# per le mosse del corpo quello della parte del corpo del mostro) e il nome
# inglese della sua riga nella scheda del mostro.
func _check_elements() -> void:
	for slot: int in _techniques.size():
		var technique: TechniqueData = _techniques[slot]
		var source: TechniqueData = _sources[slot]
		var data: MonsterData = _monsters[_owner_slots[slot]]
		var expected: TypeData = source.type
		if source.move_kind == TechniqueData.MoveKind.BODY:
			expected = data.body_part_type(0, source.body_part)
		var ok: bool = technique.type == expected
		var named: bool = _listed_name(data, source) == technique.display_name
		_static_checks += 2
		print("%s (%s): elemento %s (atteso %s, il file dice %s): %s; nome della scheda \"%s\": %s." % [technique.display_name, data.display_name, technique.type.display_name, expected.display_name, source.type.display_name, "ok" if ok else "NO", _listed_name(data, source), "ok" if named else "NO"])
		if not ok:
			_static_problems.append("%s: elemento %s invece di %s" % [technique.display_name, technique.type.display_name, expected.display_name])
		if not named:
			_static_problems.append("%s: nella scheda del mostro si chiama \"%s\"" % [technique.display_name, _listed_name(data, source)])
	if _group == BODY_GROUP:
		var body: int = _sources.find(load(BODY_MOVE_PATH) as TechniqueData)
		var lightning: bool = body != -1 and _techniques[body].type != _sources[body].type
		_static_checks += 1
		print("Tail Sweep in mano al lemure: di %s, il file è di %s: %s." % [_techniques[body].type.display_name if body != -1 else "-", _sources[body].type.display_name if body != -1 else "-", "ok" if lightning else "NO"])
		if not lightning:
			_static_problems.append("Tail Sweep del lemure: non prende l'elemento della coda")


# Il nome della mossa nelle schede delle 8 linee (firme e liste), prima in
# quella del mostro data; "" se non c'è. Serve guardarle tutte: la prova dà a
# un mostro anche mosse che non sono nella sua lista (Second Wind della
# lumaca, ora del colibrì; Tail Sweep del lemure).
func _listed_name(data: MonsterData, move: TechniqueData) -> String:
	var lines: Array[MonsterData] = [data]
	lines.append_array(squads)
	for line: MonsterData in lines:
		var entries: Array[MoveEntry] = line.signatures_at(2)
		entries.append_array(line.start_moves)
		entries.append_array(line.level_moves)
		entries.append_array(line.goal_moves)
		for entry: MoveEntry in entries:
			if entry.move == move:
				return entry.planned_name
	return ""


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_TAB:
		_group += 1
		get_tree().reload_current_scene()
	elif key.physical_keycode == KEY_P:
		_auto = not _auto


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_time += sim_delta
	_spawn_left -= sim_delta
	if _spawn_left <= 0.0:
		_spawn_left = spawn_every
		if _enemy_count < max_enemies:
			horde.spawn(spawn_amount)
	if not _max_test_done and _time >= 0.5:
		_max_test_done = true
		_test_trap_limit()
	_update_focus_round(delta)
	if _auto and not _focus_active and not _techniques.is_empty():
		_cast_left -= sim_delta
		if _cast_left <= 0.0:
			_try_auto_cast(sim_delta)
	for check: Dictionary in _checks:
		if not check.done:
			_update_check(check)
	if report_after > 0.0 and not _reported and _time >= report_after:
		_reported = true
		_report()
	_update_label()


# --- Lancio automatico ------------------------------------------------------

# Lancia la tecnica di turno appena c'è un nemico a tiro (o dopo
# wait_for_target secondi): la mette in coda a Focus chiuso, quindi parte
# subito, come una raffica di una tecnica sola. Se è in ricarica passa oltre.
func _try_auto_cast(sim_delta: float) -> void:
	var slot: int = _cast_order[_next_slot] if _next_slot < _cast_order.size() else _next_slot
	var technique: TechniqueData = _techniques[slot]
	var monster: int = _owner_slots[slot]
	if slot < _cooldowns.size() and _cooldowns[slot] > 0.0:
		_next_slot = (_next_slot + 1) % _techniques.size()
		return
	var origin: Vector2 = _positions[monster] if monster < _positions.size() else _tamer_pos
	var nearest: Vector2 = horde.nearest_enemy_position(origin, 1000.0)
	_waited += sim_delta
	if not _in_reach(technique, origin, nearest) and _waited < wait_for_target:
		return
	var target: Array = _aim(technique, origin, nearest)
	if technique.state_damage_multiplier != 1.0:
		_state_around(technique, target[1], technique.attack_range)
	squad.on_technique_confirmed(slot, target[0], target[1])
	_waited = 0.0
	_cast_left = cast_every
	_next_slot = (_next_slot + 1) % _techniques.size()


# Il giro di Focus: apre il Focus col suo tasto, conferma una tecnica pronta
# per ogni mostro (quello che fa la mira col clic), poi lo richiude e la coda
# parte. I controlli di quei lanci dicono "dal Focus".
func _update_focus_round(delta: float) -> void:
	match _focus_step:
		0:
			if focus_round_at > 0.0 and _time >= focus_round_at and not _focus_active:
				_press_focus()
				_focus_step = 1
		1:
			if _focus_active:
				# Una tecnica pronta per mostro; in coda per ultime quelle che
				# spostano i nemici (spinte, gorghi), così non svuotano l'area
				# delle altre prima che partano.
				var picks: Array = []  # [slot, a, b]
				for monster: int in 3:
					for slot: int in _cast_order:
						if _owner_slots[slot] != monster or (slot < _cooldowns.size() and _cooldowns[slot] > 0.0):
							continue
						var origin: Vector2 = _positions[monster]
						var nearest: Vector2 = horde.nearest_enemy_position(origin, 1000.0)
						if not _in_reach(_techniques[slot], origin, nearest):
							continue
						var target: Array = _aim(_techniques[slot], origin, nearest)
						picks.append([slot, target[0], target[1]])
						break
				picks.sort_custom(func(x: Array, y: Array) -> bool: return not _displaces(_techniques[x[0]]) and _displaces(_techniques[y[0]]))
				for pick: Array in picks:
					squad.on_technique_confirmed(pick[0], pick[1], pick[2])
					_round_slots.append(pick[0])
					_focus_queued += 1
				print("t=%5.1f s  Focus aperto dalla prova: %d tecniche in coda." % [_time, _focus_queued])
				_focus_wait = 0.4
				_focus_step = 2
		2:
			_focus_wait -= delta
			if _focus_wait <= 0.0:
				_press_focus()
				_focus_step = 3


# Se la tecnica sposta i nemici (li spinge o li trascina): nel giro di Focus va
# in coda dopo le altre.
func _displaces(technique: TechniqueData) -> bool:
	return technique.knockback_distance > 0.0 or technique.effect in [TechniqueData.Effect.KNOCKBACK, TechniqueData.Effect.PULL, TechniqueData.Effect.LEAF_FAN]


# Il tasto del Focus, come se lo premesse il giocatore.
func _press_focus() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = &"focus"
	event.pressed = true
	Input.parse_input_event(event)
	var release: InputEventAction = InputEventAction.new()
	release.action = &"focus"
	release.pressed = false
	Input.parse_input_event(release)


# Se la tecnica, lanciata adesso, prenderebbe il nemico più vicino.
func _in_reach(technique: TechniqueData, origin: Vector2, nearest: Vector2) -> bool:
	if not nearest.is_finite():
		return false
	var distance: float = origin.distance_to(nearest)
	match technique.effect:
		TechniqueData.Effect.SHIELD:
			return horde.nearest_enemy_position(_tamer_pos, 2.0).is_finite()
		TechniqueData.Effect.STAT_BOOST:
			return true
		TechniqueData.Effect.DASH_TO_TAMER:
			return horde.nearest_enemy_position(_tamer_pos, technique.dash_land_distance + technique.radius * 0.6).is_finite()
		TechniqueData.Effect.CHAIN:
			return distance <= technique.attack_range
		TechniqueData.Effect.KNOCKBACK:
			if technique.shape == TechniqueData.Shape.NO_AIM:
				return distance <= technique.radius * 0.7
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			return distance <= technique.attack_range
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			return distance <= technique.attack_range * 0.8
	return true


# I punti della mira verso il nemico più vicino, come li darebbe la mira vera.
func _aim(technique: TechniqueData, origin: Vector2, nearest: Vector2) -> Array:
	var toward: Vector2 = nearest if nearest.is_finite() else origin + Vector2.UP
	# Uno scudo si può dare anche a un mostro: qui va al domatore.
	if technique.effect == TechniqueData.Effect.SHIELD:
		return [_tamer_pos, _tamer_pos]
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			var center: Vector2 = origin + (toward - origin).limit_length(technique.attack_range)
			return [center, center]
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			var direction: Vector2 = toward - origin
			direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.UP
			return [origin, origin + direction * technique.attack_range]
	return [origin, origin]


# Prima di Chomp: i nemici davanti al mostro prendono lo stato dell'elemento
# del morso (un colpo senza danno né segno che porta solo lo stato, come lo
# lascerebbe una mossa di quell'elemento), così si vede il danno doppio.
func _state_around(technique: TechniqueData, center: Vector2, radius: float) -> void:
	if technique.element_state() == TypeData.ElementState.NONE:
		push_warning("Prova: %s non lascia uno stato." % technique.display_name)
		return
	var attack: AttackInfo = AttackInfo.new(0.0, null, false)
	attack.leaves_mark = false
	technique.fill_states(attack)
	_prep_frame = Engine.get_process_frames()
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, center, center, radius, attack)


# Per quanto può essere moltiplicato il danno di un colpo dagli stati che
# fanno prendere più danno: niente, corrotto, armatura rotta (quella delle
# mosse di Metallo), tutti e due.
func _taken_factors() -> PackedFloat32Array:
	var corrupted: float = 1.0 + horde.states_config.corrupted_damage_taken_bonus if horde.states_config != null else 1.0
	var broken: float = 1.0 + _metal_armor_bonus()
	return PackedFloat32Array([1.0, corrupted, broken, corrupted * broken])


func _metal_armor_bonus() -> float:
	for element: TypeData in horde.type_chart.elements():
		if element.element_state == TypeData.ElementState.ARMOR_BROKEN:
			return element.state_amount
	return 0.0


# La tagliola ha un massimo a terra: se ne posano 4 lontano da tutti e ne
# devono restare max_active.
func _test_trap_limit() -> void:
	for slot: int in _techniques.size():
		var technique: TechniqueData = _techniques[slot]
		if technique.effect != TechniqueData.Effect.TRAP:
			continue
		_max_traps_seen = 0
		for k: int in technique.max_active + 1:
			var far: Vector2 = FAR_AWAY + Vector2(k * 3.0, 0.0)
			combat.on_technique_launched(slot, technique, far, far, far)
		var ok: bool = _trap_count == technique.max_active and _max_traps_seen <= technique.max_active
		print("%s: posate %d tagliole lontano, a terra ne restano %d (al massimo %d): %s." % [technique.display_name, technique.max_active + 1, _trap_count, technique.max_active, "ok" if ok else "NO"])
		if not ok:
			push_error("%s: a terra ci sono %d tagliole invece di %d." % [technique.display_name, _trap_count, technique.max_active])


# --- Cosa succede a ogni lancio ------------------------------------------------

func _before_launch(_slot: int, technique: TechniqueData, _origin: Vector2, a: Vector2, b: Vector2) -> void:
	# Chomp: il nemico più vicino davanti, prima che il morso lo tocchi.
	_cap_front = _front_distance(a, b, technique.angle_degrees) if technique.single_target and technique.shape == TechniqueData.Shape.CONE else INF
	_capturing = true
	_cap_areas.clear()
	_cap_links = 0
	_cap_terrified = 0
	_cap_struck = 0
	_cap_shield = false
	_cap_traps = -1


func _after_launch(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	_capturing = false
	# Partita dal giro di Focus della prova, o dal lancio automatico?
	var from_queue: bool = _round_slots.has(slot)
	if from_queue:
		_round_slots.remove_at(_round_slots.find(slot))
	var monster: int = _owner_slots[slot]
	var check: Dictionary = {
		"slot": slot, "monster": monster, "time": _time, "frame": Engine.get_process_frames(), "origin": origin, "a": a, "b": b,
		"from_queue": from_queue,
		# Copia dei numeri in campo al lancio, e il colpo chiesto all'orda.
		"tech": technique.duplicate(), "areas": _cap_areas.duplicate(),
		"links": _cap_links, "terrified": _cap_terrified, "shield": _cap_shield, "traps": _cap_traps, "struck": _cap_struck,
		"tamer": _tamer_pos, "hits": 0, "zero_hits": 0, "doubled": 0, "plain": 0,
		"dash_min": INF, "done": false, "notes": PackedStringArray(), "problems": PackedStringArray(),
		"burn_ends": _burn_ends, "ground": 0, "boost_on": 0.0, "boost_off": false,
		"near_before": INF, "spring_time": -1.0, "spring_point": Vector2.ZERO, "spring_hits": 0,
		"spring_frame": -1, "spring_damage": 0, "spring_others": 0,
		"spring_attack": null, "attempts": 0, "damaged": 0,
	}
	match technique.effect:
		TechniqueData.Effect.KNOCKBACK:
			var near: Vector2 = _nearest_movable(a, true)
			check.near_before = a.distance_to(near) if near.is_finite() else INF
		TechniqueData.Effect.STAT_BOOST:
			if is_equal_approx(_last_boost[monster][0], _time):
				check.boost_on = _last_boost[monster][1]
			check.speed_before = _path_speed(monster, _time - 1.5, _time)
			check.shots_before = _count_shots(monster, _time - technique.duration, _time)
		TechniqueData.Effect.SQUAD_BOOST:
			# I potenziamenti dati da questo lancio, a ogni mostro (li tiene la squadra).
			check.given = _boosts_of(slot, monster)
			check.speed_before = _path_speed(monster, _time - 1.5, _time)
		TechniqueData.Effect.HEARTBEAT_RUSH:
			# Wing Frenzy (dal passo M13): il battito del colibrì al lancio.
			check.beat = squad.heartbeat_of(monster)
		TechniqueData.Effect.TRAP:
			# Dove sono le tagliole di questo lancio: lo scatto è suo solo se
			# il combattimento toglie una di queste.
			check.trap_centers = CombatSystem.trap_spots(technique, origin, a)
	if technique.single_target and technique.shape == TechniqueData.Shape.CONE:
		check.front_distance = _cap_front
		check.hit_distance = INF
	_checks.append(check)
	if _status[slot] == 0:
		_status[slot] = 1


func _on_area_damage_requested(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if _capturing:
		_cap_areas.append([shape, a, b, size, attack])
		return
	# Fiamme a terra del furetto: le copie del colpo, con la bruciatura.
	if attack.burn_seconds > 0.0 and not attack.can_react:
		for check: Dictionary in _checks:
			if not check.done and (check.tech as TechniqueData).type == attack.attack_type:
				check.ground += 1
	# Una tagliola che scatta: un nemico solo, stordito.
	if attack.single_target and attack.stun_seconds > 0.0:
		for check: Dictionary in _checks:
			if not check.done and (check.tech as TechniqueData).effect == TechniqueData.Effect.TRAP and check.spring_attack == null and (check.tech as TechniqueData).type == attack.attack_type:
				check.spring_attack = attack
				break


func _on_shield_changed(active: bool) -> void:
	if _capturing and active:
		_cap_shield = true


func _on_traps_changed(count: int) -> void:
	_trap_count = count
	_max_traps_seen = maxi(_max_traps_seen, count)
	if _capturing:
		_cap_traps = count


# Una tagliola è scattata su point: è del lancio che l'aveva posata lì (il
# centro della tagliola appena tolta), e i nemici presi sono quelli che l'orda
# ha appena contato per una tagliola. Gli scatti di tagliole di lanci già
# controllati (o di quelle della prova del massimo) non contano.
func _on_trap_sprung(point: Vector2) -> void:
	var struck: int = _trap_struck
	_trap_struck = 0
	for check: Dictionary in _checks:
		if check.done or (check.tech as TechniqueData).effect != TechniqueData.Effect.TRAP or check.spring_time >= 0.0:
			continue
		var mine: bool = false
		for center: Vector2 in check.get("trap_centers", PackedVector2Array()):
			mine = mine or center.is_equal_approx(_removed_trap_center)
		if not mine:
			continue
		check.spring_time = _time
		check.spring_frame = Engine.get_process_frames()
		check.spring_point = point
		check.spring_hits = struck
		return


# Nemici morti: se uno era sul punto di una tagliola scattata e ancora
# guardata, è il nemico preso, morto lì (quindi fermo fino ad allora).
func _on_enemies_defeated_by(_sources: PackedInt32Array, _techniques: Array[TechniqueData], _kinds: Array[EnemyData], _corrupted: PackedByteArray, _causes: PackedByteArray, positions: PackedVector2Array) -> void:
	for check: Dictionary in _checks:
		if check.done or check.spring_time < 0.0 or check.has("died_at"):
			continue
		for position: Vector2 in positions:
			if position.distance_to(check.spring_point) <= IMMOBILE_TOLERANCE:
				check.died_at = _time
				break


func _on_chain_struck(links: PackedVector2Array, _attack_type: TypeData) -> void:
	if _capturing:
		_cap_links += int(links.size() / 2.0)


func _on_boost_changed(monster: int, _stat: MonsterData.Stat, multiplier: float) -> void:
	if multiplier > 1.0:
		_last_boost[monster] = [_time, multiplier]
	for check: Dictionary in _checks:
		if check.done or check.monster != monster or (check.tech as TechniqueData).effect != TechniqueData.Effect.STAT_BOOST:
			continue
		if multiplier > 1.0:
			check.boost_on = multiplier
		else:
			check.boost_off = true


func _on_enemies_hit(positions: PackedVector2Array, amounts: PackedFloat32Array, colors: PackedColorArray, _weak: PackedByteArray) -> void:
	for check: Dictionary in _checks:
		if check.done:
			continue
		var technique: TechniqueData = check.tech
		# I numeri del danno arrivano a fine frame: contano quelli entro
		# HIT_WINDOW secondi di gioco, o nei primi frame dopo il lancio (con la
		# macchina carica un frame può valere molti secondi di gioco).
		var counting: bool = _time - check.time <= HIT_WINDOW or Engine.get_process_frames() - int(check.frame) <= HIT_FRAMES
		var spring: bool = check.spring_time >= 0.0 and (_time - check.spring_time <= HIT_WINDOW or Engine.get_process_frames() - int(check.spring_frame) <= HIT_FRAMES)
		if not counting and not spring:
			continue
		var damage: float = technique.damage
		for n: int in amounts.size():
			if not colors[n].is_equal_approx(technique.type.color):
				continue
			var amount: float = amounts[n]
			if damage <= 0.0:
				# I segni messi dalla prova prima di Chomp (questo frame o il dopo) non contano.
				if counting and amount <= 0.0 and Engine.get_process_frames() - _prep_frame > 1:
					check.zero_hits += 1
				continue
			# Senza stati o con quelli che fanno prendere più danno (corrotto,
			# armatura rotta delle mosse di Metallo), anche raddoppiato.
			var plain: bool = false
			var doubled: bool = false
			for factor: float in _taken_factors():
				plain = plain or _near(amount, damage * factor)
				doubled = doubled or (technique.state_damage_multiplier != 1.0 and _near(amount, damage * technique.state_damage_multiplier * factor))
				# Bear Trap scatta più forte su chi è già all'amo (passo M15).
				plain = plain or (spring and technique.hooked_damage_multiplier != 1.0 and _near(amount, damage * technique.hooked_damage_multiplier * factor))
			if spring:
				# Il numero del colpo della tagliola sta sul nemico preso; gli
				# altri uguali (il morso base della tartaruga) non sono suoi.
				if plain and positions[n].distance_to(check.spring_point) <= IMMOBILE_TOLERANCE:
					check.spring_damage += 1
				elif plain:
					check.spring_others += 1
				continue
			if not plain and not doubled:
				continue
			if counting:
				check.hits += 1
				if check.has("hit_distance"):
					check.hit_distance = minf(check.hit_distance, (check.origin as Vector2).distance_to(positions[n]))
				if doubled:
					check.doubled += 1
				elif plain:
					check.plain += 1


func _on_tamer_hit(damage: float) -> void:
	if damage <= 0.0:
		return
	for check: Dictionary in _checks:
		if not check.done and (check.tech as TechniqueData).effect == TechniqueData.Effect.SHIELD:
			check.attempts += 1


func _on_tamer_damaged(_amount: int) -> void:
	for check: Dictionary in _checks:
		if not check.done and (check.tech as TechniqueData).effect == TechniqueData.Effect.SHIELD:
			check.damaged += 1


func _on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_positions = positions
	for k: int in mini(positions.size(), 3):
		var history: Array = _history[k]
		history.append([_time, positions[k]])
		while history.size() > 2 and history[0][0] < _time - 8.0:
			history.pop_front()
	for check: Dictionary in _checks:
		if check.done or _time - check.time > 1.5:
			continue
		var technique: TechniqueData = check.tech
		var target: Vector2
		match technique.effect:
			TechniqueData.Effect.DASH_AND_BURN:
				target = check.b
			TechniqueData.Effect.DASH_TO_TAMER:
				target = check.a
			_:
				continue
		check.dash_min = minf(check.dash_min, positions[check.monster].distance_to(target))


func _on_base_attack_fired(_origin: Vector2, _direction: Vector2, attack: AttackInfo, _homing: bool, _max_range: float, _bounces: int, _bounce_range: float) -> void:
	_count_base_shot(attack.attack_type)


func _on_base_area_attack_fired(_shape: TechniqueData.Shape, _a: Vector2, _b: Vector2, _size: float, attack: AttackInfo) -> void:
	_count_base_shot(attack.attack_type)


func _count_base_shot(attack_type: TypeData) -> void:
	for k: int in 3:
		if _monsters[k].primary_type == attack_type:
			(_shots[k] as Array).append(_time)
			return


func _on_techniques_ready(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots
	# Le firme coi file (dal passo M11 anche Blow a Fuse del lemure) possono
	# portare le tecniche di un gruppo a più di 6.
	while _status.size() < techniques.size():
		_status.append(0)
		_last_problems.append([])
	_sources.clear()
	for technique: TechniqueData in techniques:
		_sources.append(technique.source_file())
	# L'ordine di lancio: per ogni mostro le sue mosse nell'ordine di prima, poi
	# quelle che non c'erano (la Tail Sweep del lemure).
	_cast_order.clear()
	for monster: int in _monsters.size():
		for move: TechniqueData in _old_moves(monster):
			var slot: int = _sources.find(move)
			if slot != -1 and owner_slots[slot] == monster:
				_cast_order.append(slot)
	for slot: int in _sources.size():
		if not _cast_order.has(slot):
			_cast_order.append(slot)


# Il domatore non deve morire: qui conta vedere le tecniche.
func _on_tamer_hp_changed(hp: int, max_hp: int) -> void:
	if hp * 2 < max_hp:
		tamer.on_heal_requested(1.0)


# --- Controlli -----------------------------------------------------------------

# Guarda il lancio mentre succede, e quando è il momento scrive com'è andata.
func _update_check(check: Dictionary) -> void:
	var technique: TechniqueData = check.tech
	var age: float = _time - check.time
	match technique.effect:
		TechniqueData.Effect.SQUAD_BOOST:
			if age >= 1.8 and not check.has("speed_during"):
				check.speed_during = _path_speed(check.monster, check.time + 0.3, _time)
			if age >= technique.duration + 0.2 and not check.has("left_after"):
				check.left_after = _boosts_of(check.slot, check.monster).size()
		TechniqueData.Effect.KNOCKBACK:
			if age >= 0.5 and not check.has("near_after"):
				var near: Vector2 = _nearest_movable(check.a, false)
				check.near_after = (check.a as Vector2).distance_to(near) if near.is_finite() else INF
		TechniqueData.Effect.STAT_BOOST:
			if age >= 1.8 and not check.has("speed_during"):
				check.speed_during = _path_speed(check.monster, check.time + 0.3, _time)
		TechniqueData.Effect.TRAP:
			_watch_trapped(check, technique)
			# Sparito dal punto: si aspetta di sapere se è morto lì.
			if check.has("missing_frame") and not check.has("died_at") and Engine.get_process_frames() - int(check.missing_frame) <= DEATH_NEWS_FRAMES:
				return
	if age >= _check_length(check) and Engine.get_process_frames() - int(check.frame) > HIT_FRAMES and Engine.get_process_frames() - int(check.spring_frame) > HIT_FRAMES:
		_finish(check)


# Il nemico preso dalla tagliola, a ogni frame fino a 0,4 dello stordimento:
# è ancora esattamente sul punto? Quando non c'è più si segna il frame (morto
# lì, o si è mosso: lo dice enemies_defeated_by).
func _watch_trapped(check: Dictionary, technique: TechniqueData) -> void:
	if check.spring_time < 0.0 or check.has("missing_frame") or check.has("immobile"):
		return
	var point: Vector2 = check.spring_point
	var still: Vector2 = horde.nearest_enemy_position(point, 100.0)
	var distance: float = point.distance_to(still) if still.is_finite() else INF
	if distance > IMMOBILE_TOLERANCE:
		check.missing_frame = Engine.get_process_frames()
		check.still_distance = distance
		return
	if _time - check.spring_time >= technique.stun_seconds * 0.4:
		check.still_distance = distance
		check.immobile = true


# Quanti secondi di gioco serve guardare un lancio.
func _check_length(check: Dictionary) -> float:
	var technique: TechniqueData = check.tech
	match technique.effect:
		TechniqueData.Effect.DASH_AND_BURN, TechniqueData.Effect.DASH_TO_TAMER:
			return technique.duration + technique.burn_seconds + 1.0
		TechniqueData.Effect.SHIELD:
			return technique.duration - 0.1
		TechniqueData.Effect.STAT_BOOST:
			return technique.duration + 0.3
		TechniqueData.Effect.SQUAD_BOOST:
			return technique.duration + 0.3
		TechniqueData.Effect.TRAP:
			# Se è scattata, si aspetta di vedere se il nemico resta fermo.
			if check.spring_time >= 0.0:
				return check.spring_time - check.time + technique.stun_seconds * 0.4 + 0.1
			return technique.duration + 0.5
		TechniqueData.Effect.KNOCKBACK:
			return 0.6
	return HIT_WINDOW + 0.1


func _finish(check: Dictionary) -> void:
	check.done = true
	var technique: TechniqueData = check.tech
	var slot: int = check.slot
	var notes: PackedStringArray = check.notes
	var problems: PackedStringArray = check.problems
	_check_stats(check, notes, problems)
	var area: Array = _launch_area(check)
	var attack: AttackInfo = area[4] if not area.is_empty() else null
	match technique.effect:
		TechniqueData.Effect.DASH_AND_BURN, TechniqueData.Effect.DASH_TO_TAMER:
			_check_damage(check, notes, problems)
			_check_burn(check, attack, notes, problems)
			var target: Vector2 = check.b if technique.effect == TechniqueData.Effect.DASH_AND_BURN else check.a
			notes.append("scatto arrivato a %.2f dal punto d'arrivo" % check.dash_min)
			_expect(check.dash_min <= ARRIVE_TOLERANCE, "lo scatto non è arrivato (%.2f dal punto)" % check.dash_min, problems)
			if technique.effect == TechniqueData.Effect.DASH_TO_TAMER:
				var from_tamer: float = target.distance_to(check.tamer)
				notes.append("atterra a %.2f dal domatore (atteso %.2f)" % [from_tamer, technique.dash_land_distance])
				_expect(absf(from_tamer - technique.dash_land_distance) <= SIZE_TOLERANCE * 10.0, "atterra a %.2f dal domatore invece di %.2f" % [from_tamer, technique.dash_land_distance], problems)
				_expect(not area.is_empty() and area[0] == TechniqueData.Shape.CIRCLE and (area[1] as Vector2).is_equal_approx(target), "il colpo non è un cerchio dove atterra", problems)
		TechniqueData.Effect.STUN:
			notes.append("%d nemici storditi per %.1f s" % [check.struck, attack.stun_seconds if attack != null else 0.0])
			_expect(attack != null and attack.stun_seconds > 0.0, "il colpo non stordisce", problems)
			_expect(check.struck > 0, "non ha preso nessun nemico", problems)
		TechniqueData.Effect.SHIELD:
			notes.append("scudo acceso: %s; colpi dei nemici %d, danni presi dal domatore %d" % ["sì" if check.shield else "no", check.attempts, check.damaged])
			_expect(check.shield, "lo scudo non si è acceso", problems)
			_expect(check.damaged == 0, "con lo scudo il domatore ha preso %d colpi" % check.damaged, problems)
		TechniqueData.Effect.STAT_BOOST:
			_check_boost(check, notes, problems)
		TechniqueData.Effect.SQUAD_BOOST:
			_check_squad_boost(check, notes, problems)
		TechniqueData.Effect.KNOCKBACK:
			_check_damage(check, notes, problems)
			notes.append("spinta %.1f; nemico più vicino da %.2f a %.2f" % [attack.knockback if attack != null else 0.0, check.near_before, check.get("near_after", INF)])
			_expect(attack != null and is_equal_approx(attack.knockback, technique.knockback_distance), "il colpo non spinge", problems)
			_expect(check.get("near_after", 0.0) > check.near_before, "i nemici non sono stati spinti via", problems)
		TechniqueData.Effect.CHAIN:
			_check_damage(check, notes, problems)
			notes.append("catena: %d salti (attesi %d), %d nemici colpiti" % [check.links, technique.chain_jumps, check.hits])
			_expect(check.links == technique.chain_jumps, "la catena ha fatto %d salti invece di %d" % [check.links, technique.chain_jumps], problems)
			_expect(check.hits == technique.chain_jumps + 1, "la catena ha colpito %d nemici invece di %d" % [check.hits, technique.chain_jumps + 1], problems)
		TechniqueData.Effect.TRAP:
			_check_trap(check, notes, problems)
		TechniqueData.Effect.HEARTBEAT_RUSH:
			# Wing Frenzy: porta il battito al massimo, senza colpire.
			var maximum: float = _monsters[check.monster].heartbeat_max
			notes.append("battito al lancio %.1f su %.1f" % [check.get("beat", 0.0), maximum])
			_expect(maximum > 0.0 and is_equal_approx(check.get("beat", 0.0), maximum), "il battito non è al massimo (%.1f su %.1f)" % [check.get("beat", 0.0), maximum], problems)
			_expect(area.is_empty(), "ha colpito", problems)
		_:
			if technique.damage > 0.0:
				_check_damage(check, notes, problems)
			if technique.downed_damage_multiplier != 1.0:
				notes.append("danno x%.0f sui nemici a terra" % (attack.downed_multiplier if attack != null else 0.0))
				_expect(attack != null and is_equal_approx(attack.downed_multiplier, technique.downed_damage_multiplier), "il colpo non fa più danno a chi è a terra", problems)
			# Clamp Down (passo M15): il colpo sa del danno enorme su chi è all'amo.
			if technique.hooked_damage_multiplier != 1.0:
				notes.append("danno x%.1f sui nemici all'amo" % (attack.hooked_multiplier if attack != null else 0.0))
				_expect(attack != null and is_equal_approx(attack.hooked_multiplier, technique.hooked_damage_multiplier), "il colpo non fa più danno a chi è all'amo", problems)
			if technique.state_damage_multiplier != 1.0:
				notes.append("su chi ha già lo stato del suo elemento: %d colpi doppi, %d normali" % [check.doubled, check.plain])
				_expect(attack != null and is_equal_approx(attack.state_multiplier, technique.state_damage_multiplier), "il colpo non sa del danno doppio su chi ha lo stato", problems)
				_expect(check.doubled > 0, "nessun colpo doppio su chi ha lo stato", problems)
			if technique.single_target:
				notes.append("un nemico solo: %d colpiti" % check.hits)
				_expect(attack != null and attack.single_target, "il colpo non è su un nemico solo", problems)
				_expect(check.hits == 1, "ha colpito %d nemici invece di 1" % check.hits, problems)
				if technique.shape == TechniqueData.Shape.CONE:
					notes.append("morso a %.2f dal mostro; il più vicino davanti era a %.2f" % [check.hit_distance, check.front_distance])
					_expect(check.front_distance < INF and check.hit_distance <= check.front_distance + SIZE_TOLERANCE * 5.0, "non ha morso il nemico più vicino davanti", problems)
			if technique.terror_seconds > 0.0:
				notes.append("%d nemici terrorizzati per %.1f s; numeri del danno %d; lascia il segno: %s" % [check.terrified, attack.terror_seconds if attack != null else 0.0, check.zero_hits, "sì" if attack != null and attack.leaves_mark else "no"])
				_expect(attack != null and attack.terror_seconds > 0.0 and check.terrified > 0, "nessun nemico terrorizzato", problems)
				_expect(attack != null and not attack.leaves_mark and check.zero_hits == 0, "il colpo corrompe o fa danno", problems)
	var ok: bool = problems.is_empty()
	var how: String = "dal Focus" if check.from_queue else "automatico"
	print("t=%5.1f s  %s (%s, %s): %s%s" % [check.time, technique.display_name, _monsters[check.monster].display_name, how, "ok" if ok else "NO", ("; " + "; ".join(notes)) if not notes.is_empty() else ""])
	for problem: String in problems:
		print("    problema: %s" % problem)
	# Una tecnica è a posto se almeno un lancio è andato bene.
	if ok:
		_status[slot] = 2
	elif _status[slot] != 2:
		_status[slot] = 3
		_last_problems[slot] = problems


# Il primo colpo chiesto all'orda durante il lancio (vuoto se nessuno).
func _launch_area(check: Dictionary) -> Array:
	var areas: Array = check.areas
	return areas[0] if not areas.is_empty() else []


# Numeri in campo = file per le statistiche del mostro (passo 15), e l'area
# chiesta all'orda ha quelle misure.
func _check_stats(check: Dictionary, notes: PackedStringArray, problems: PackedStringArray) -> void:
	var technique: TechniqueData = check.tech
	var source: TechniqueData = _sources[check.slot]
	var k: int = check.monster
	var power: float = _multiplier(k, MonsterData.Stat.POWER)
	var area_m: float = _multiplier(k, MonsterData.Stat.AREA)
	var reach: float = _multiplier(k, MonsterData.Stat.REACH)
	_expect(is_equal_approx(technique.damage, source.damage * power), "danno %.2f invece di %.2f (Potenza)" % [technique.damage, source.damage * power], problems)
	_expect(is_equal_approx(technique.radius, source.radius * area_m) and is_equal_approx(technique.width, source.width * area_m), "raggio o larghezza non seguono l'Area", problems)
	_expect(is_equal_approx(technique.attack_range, source.attack_range * reach) and is_equal_approx(technique.chain_range, source.chain_range * reach), "gittata non segue la Portata", problems)
	# La bruciatura: quella della mossa o, se non ne ha, quella del suo elemento.
	var burn: float = source.burn_damage_per_second
	if burn <= 0.0 and technique.type != null and technique.type.element_state == TypeData.ElementState.BURN:
		burn = technique.type.state_amount
	_expect(is_equal_approx(technique.burn_damage_per_second, burn * power), "danno nel tempo non segue la Potenza", problems)
	var area: Array = _launch_area(check)
	if area.is_empty():
		return
	var a: Vector2 = area[1]
	var b: Vector2 = area[2]
	var size: float = area[3]
	match technique.shape:
		TechniqueData.Shape.LINE:
			notes.append("linea lunga %.2f e larga %.2f" % [a.distance_to(b), size])
			_expect(absf(a.distance_to(b) - technique.attack_range) <= SIZE_TOLERANCE and is_equal_approx(size, technique.width), "la linea non è lunga %.2f e larga %.2f" % [technique.attack_range, technique.width], problems)
		TechniqueData.Shape.CONE:
			notes.append("cono lungo %.2f e aperto %.0f gradi" % [a.distance_to(b), size])
			_expect(absf(a.distance_to(b) - technique.attack_range) <= SIZE_TOLERANCE and is_equal_approx(size, technique.angle_degrees), "il cono non è lungo %.2f e aperto %.0f" % [technique.attack_range, technique.angle_degrees], problems)
		TechniqueData.Shape.CIRCLE:
			var from_monster: float = (check.origin as Vector2).distance_to(a)
			notes.append("cerchio di raggio %.2f a %.2f dal mostro" % [size, from_monster])
			_expect(is_equal_approx(size, technique.radius) and from_monster <= technique.attack_range + SIZE_TOLERANCE, "il cerchio non ha raggio %.2f entro %.2f" % [technique.radius, technique.attack_range], problems)
		TechniqueData.Shape.NO_AIM:
			# Senza mira ma con un'area: un cerchio attorno al mostro (o dove atterra,
			# o sul primo nemico del lampo).
			notes.append("cerchio di raggio %.2f" % size)
			_expect(area[0] == TechniqueData.Shape.CIRCLE and is_equal_approx(size, technique.radius), "senza mira: il cerchio non ha raggio %.2f" % technique.radius, problems)
			if technique.effect == TechniqueData.Effect.KNOCKBACK:
				_expect(a.is_equal_approx(check.origin), "il cerchio non è attorno al mostro", problems)


# Il colpo di lancio ha preso qualcuno: i numeri del danno giusto (che l'orda
# manda a fine frame) o, se non sono arrivati in tempo, il conto dell'orda
# stessa nel momento del colpo (enemies_struck, per le tecniche che fanno reagire).
func _check_damage(check: Dictionary, notes: PackedStringArray, problems: PackedStringArray) -> void:
	var technique: TechniqueData = check.tech
	notes.append("%d nemici colpiti da %.1f (l'orda ne conta %d)" % [check.hits, technique.damage, check.struck])
	_expect(check.hits > 0 or check.struck > 0, "non ha colpito nessuno", problems)


# Fuoco del furetto: il colpo e le fiamme a terra danno la bruciatura.
func _check_burn(check: Dictionary, attack: AttackInfo, notes: PackedStringArray, problems: PackedStringArray) -> void:
	var technique: TechniqueData = check.tech
	var ended: int = _burn_ends - int(check.burn_ends)
	notes.append("bruciatura %.1f al s per %.1f s; fiamme a terra: %d scatti; bruciature finite dopo: %d" % [attack.burn_damage_per_second if attack != null else 0.0, attack.burn_seconds if attack != null else 0.0, check.ground, ended])
	if technique.element_state() != TypeData.ElementState.BURN:
		# Blaze Trail dal passo N7: la striscia scotta, ma non lascia la bruciatura.
		_expect(attack != null and is_zero_approx(attack.burn_damage_per_second), "il colpo dà una bruciatura che non ha", problems)
		return
	_expect(attack != null and is_equal_approx(attack.burn_damage_per_second, technique.burn_damage_per_second) and attack.burn_seconds > 0.0, "il colpo non dà la bruciatura", problems)
	_expect(check.ground > 0, "niente fiamme a terra (o senza bruciatura)", problems)
	_expect(ended > 0, "nessuna bruciatura arrivata sui nemici", problems)


# Slancio (velocità di movimento) e Frenesia d'ali (velocità d'attacco).
func _check_boost(check: Dictionary, notes: PackedStringArray, problems: PackedStringArray) -> void:
	var technique: TechniqueData = check.tech
	_expect(is_equal_approx(check.boost_on, technique.boost_multiplier), "il potenziamento non è partito (x%.2f)" % check.boost_on, problems)
	_expect(check.boost_off, "il potenziamento non è finito", problems)
	if technique.boost_stat == MonsterData.Stat.MOVE_SPEED:
		var before: float = check.speed_before
		var during: float = check.get("speed_during", 0.0)
		var ratio: float = during / before if before > 0.0 else 0.0
		notes.append("velocità da %.2f a %.2f unità al s (x%.2f, atteso x%.1f)" % [before, during, ratio, technique.boost_multiplier])
		_expect(absf(ratio - technique.boost_multiplier) <= technique.boost_multiplier * 0.15, "la velocità è cambiata di x%.2f invece di x%.1f" % [ratio, technique.boost_multiplier], problems)
	elif technique.boost_stat == MonsterData.Stat.ATTACK_SPEED:
		var before_shots: int = check.shots_before
		var during_shots: int = _count_shots(check.monster, check.time, check.time + technique.duration)
		var ratio_shots: float = float(during_shots) / before_shots if before_shots > 0 else 0.0
		notes.append("attacchi base in %.0f s: prima %d, durante %d (x%.2f, atteso fino a x%.1f)" % [technique.duration, before_shots, during_shots, ratio_shots, technique.boost_multiplier])
		_expect(ratio_shots >= technique.boost_multiplier * 0.7, "la raffica non parte più spesso (x%.2f)" % ratio_shots, problems)


# Second Wind (e Quick Charge): ogni mostro della squadra, lui compreso, ha i
# potenziamenti del lancio (le statistiche coi loro moltiplicatori e la
# ricarica), per la durata; finita, non c'è più niente. Se spinge il
# movimento, il mostro che la lancia si muove più in fretta.
func _check_squad_boost(check: Dictionary, notes: PackedStringArray, problems: PackedStringArray) -> void:
	var technique: TechniqueData = check.tech
	var given: Array = check.given
	var expected: Array = []  # [statistica, moltiplicatore, ricarica]
	expected.append([technique.boost_stat, technique.boost_multiplier, technique.recharge_speed])
	if not is_equal_approx(technique.second_boost_multiplier, 1.0):
		expected.append([technique.second_boost_stat, technique.second_boost_multiplier, 1.0])
	var right: int = 0
	for m: int in _monsters.size():
		for want: Array in expected:
			for boost: Array in given:
				if boost[0] == m and boost[2] == want[0] and is_equal_approx(boost[3], want[1]) and is_equal_approx(boost[5], want[2]) and absf(boost[4] - technique.duration) <= 0.05:
					right += 1
					break
	var wanted: int = _monsters.size() * expected.size()
	notes.append("potenziamenti alla squadra: %d giusti su %d (%d mostri x %d)" % [right, wanted, _monsters.size(), expected.size()])
	_expect(right == wanted and given.size() == wanted, "la squadra ha %d potenziamenti giusti su %d (dati %d)" % [right, wanted, given.size()], problems)
	_expect(check.get("left_after", -1) == 0, "dopo %.1f s restano %d potenziamenti" % [technique.duration, check.get("left_after", -1)], problems)
	for want: Array in expected:
		if want[0] == MonsterData.Stat.MOVE_SPEED and want[1] > 1.0:
			var before: float = check.speed_before
			var during: float = check.get("speed_during", 0.0)
			var ratio: float = during / before if before > 0.0 else 0.0
			notes.append("velocità di chi la lancia da %.2f a %.2f unità al s (x%.2f, atteso x%.1f)" % [before, during, ratio, want[1]])
			_expect(absf(ratio - want[1]) <= want[1] * 0.15, "la velocità è cambiata di x%.2f invece di x%.1f" % [ratio, want[1]], problems)


# I potenziamenti a tempo che la tecnica dello slot del mostro giver dà adesso
# (tutti i mostri). Ogni voce come nella squadra: [mostro, slot, statistica,
# moltiplicatore, secondi rimasti, ricarica, chi lo dà].
func _boosts_of(slot: int, giver: int) -> Array:
	var list: Array = []
	for boost: Array in squad._boosts:
		if boost[1] == slot and boost[6] == giver:
			list.append(boost.duplicate())
	return list


# Il morso di un nemico solo (Chomp, cono da a verso b, aperto degrees):
# quanto è lontano dalla punta il nemico più vicino che sta davanti, dentro
# l'apertura del cono (senza il margine dell'ingombro). Si guarda appena prima
# del morso; si cercano uno dopo l'altro, dal più vicino, con la funzione di
# domanda dell'orda (INF = nessuno).
func _front_distance(a: Vector2, b: Vector2, degrees: float) -> float:
	var half: float = deg_to_rad(degrees) * 0.5
	var skip: float = 0.0
	for k: int in 40:
		var next: Vector2 = horde.nearest_enemy_position(a, a.distance_to(b), skip)
		if not next.is_finite():
			return INF
		if absf((b - a).angle_to(next - a)) <= half:
			return a.distance_to(next)
		skip = a.distance_to(next) + 0.001
	return INF


func _check_trap(check: Dictionary, notes: PackedStringArray, problems: PackedStringArray) -> void:
	var technique: TechniqueData = check.tech
	var attack: AttackInfo = check.spring_attack
	notes.append("tagliole a terra dopo il lancio: %d" % check.traps)
	_expect(check.traps > 0 and check.areas.is_empty(), "la tagliola non è stata posata (o ha colpito subito)", problems)
	if check.spring_time < 0.0:
		_expect(false, "nessun nemico ha calpestato la tagliola in %.0f s" % technique.duration, problems)
		return
	# Fermo: visto sul punto fino a 0,4 dello stordimento, oppure sparito
	# perché è morto lì (fermo finché è vissuto; se l'ha ucciso la tagliola
	# stessa non c'è niente da tenere fermo).
	var died_there: bool = check.has("missing_frame") and check.has("died_at")
	var still: String = "sì"
	if died_there:
		still = "morto sul punto dopo %.2f s, fermo fino ad allora" % (float(check.died_at) - float(check.spring_time))
	elif not check.get("immobile", false):
		still = "no (a %.2f dal punto)" % check.get("still_distance", INF)
	notes.append("scattata dopo %.1f s su %d nemico (numeri del suo danno sul nemico preso: %d; numeri uguali di altri colpi attorno: %d); immobilizzato %.1f s: %s; armatura rotta +%d%% per %.1f s" % [check.spring_time - check.time, check.spring_hits, check.spring_damage, check.spring_others, attack.stun_seconds if attack != null else 0.0, still, roundi(attack.armor_break_bonus * 100.0) if attack != null else 0, attack.armor_break_seconds if attack != null else 0.0])
	_expect(check.spring_hits == 1, "la tagliola ha preso %d nemici invece di 1" % check.spring_hits, problems)
	_expect(check.spring_damage == 1, "sul nemico preso %d numeri col danno della tagliola invece di 1" % check.spring_damage, problems)
	_expect(attack != null and attack.single_target and is_equal_approx(attack.stun_seconds, technique.stun_seconds), "la tagliola non immobilizza", problems)
	# Bear Trap lascia l'armatura rotta, lo stato del Metallo (i numeri del Metallo).
	_expect(attack != null and attack.armor_break_seconds > 0.0 and is_equal_approx(attack.armor_break_seconds, technique.type.state_seconds) and is_equal_approx(attack.armor_break_bonus, technique.type.state_amount), "la tagliola non rompe l'armatura", problems)
	_expect(check.get("immobile", false) or died_there, "il nemico preso non è rimasto fermo (a %.2f dal punto)" % check.get("still_distance", INF), problems)


func _report() -> void:
	var problems: PackedStringArray = _static_problems.duplicate()
	for slot: int in _techniques.size():
		var technique: TechniqueData = _techniques[slot]
		match _status[slot]:
			0, 1:
				problems.append("%s: nessun lancio controllato." % technique.display_name)
			3:
				problems.append("%s: %s." % [technique.display_name, "; ".join(_last_problems[slot])])
	var from_focus: int = 0
	for check: Dictionary in _checks:
		if check.from_queue and check.done and (check.problems as PackedStringArray).is_empty():
			from_focus += 1
	print("Dal Focus: %d tecniche in coda, %d partite e controllate senza problemi." % [_focus_queued, from_focus])
	if focus_round_at > 0.0 and (_focus_queued == 0 or from_focus < _focus_queued):
		problems.append("Focus: messe in coda %d tecniche, ne sono partite bene %d." % [_focus_queued, from_focus])
	var count: int = _static_checks
	for check: Dictionary in _checks:
		if check.done:
			count += 1
	if problems.is_empty():
		print("Mosse di oggi: tutto come previsto (gruppo %d, %d controlli)." % [_group + 1, count])
	else:
		print("Mosse di oggi: qualcosa non va (gruppo %d):" % (_group + 1))
		for problem: String in problems:
			push_error(problem)
	if _quit_at_end:
		get_tree().quit()


# --- Aiuti ---------------------------------------------------------------------

func _expect(ok: bool, failure: String, problems: PackedStringArray) -> void:
	if not ok:
		problems.append(failure)


func _near(amount: float, expected: float) -> bool:
	return absf(amount - expected) <= expected * DAMAGE_TOLERANCE + 0.01


# Il moltiplicatore della statistica stat del mostro k allo stadio 1, senza
# potenziamenti (solo la scala da 1 a 5).
func _multiplier(k: int, stat: MonsterData.Stat) -> float:
	var config: MonsterStatsConfig = squad.stats_config
	if config == null:
		return 1.0
	return config.scale_multipliers[_monsters[k].stat_value(stat)]


# Strada fatta dal mostro fra due momenti, divisa per il tempo: unità al
# secondo di gioco.
func _path_speed(monster: int, from_time: float, to_time: float) -> float:
	var history: Array = _history[monster]
	var length: float = 0.0
	var previous: Variant = null
	var first: float = INF
	var last: float = -INF
	for entry: Array in history:
		if entry[0] < from_time or entry[0] > to_time:
			continue
		if previous != null:
			length += (previous as Vector2).distance_to(entry[1])
		previous = entry[1]
		first = minf(first, entry[0])
		last = maxf(last, entry[0])
	return length / (last - first) if last > first else 0.0


func _count_shots(monster: int, from_time: float, to_time: float) -> int:
	var count: int = 0
	for t: float in _shots[monster]:
		if t >= from_time and t < to_time:
			count += 1
	return count


func _update_label() -> void:
	var lines: PackedStringArray = PackedStringArray()
	var marks: PackedStringArray = ["-", "...", "ok", "NO"]
	for slot: int in _techniques.size():
		var technique: TechniqueData = _techniques[slot]
		var ready: String = "pronta" if slot >= _cooldowns.size() or _cooldowns[slot] <= 0.0 else "%.1f s" % _cooldowns[slot]
		lines.append("%d  %s (%s) - %s - %s   %s" % [slot + 1, technique.display_name, _monsters[_owner_slots[slot]].display_name, EFFECT_NAMES[technique.effect], ready, marks[_status[slot]]])
	lines.append("Tagliole a terra: %d   Nemici: %d" % [_trap_count, _enemy_count])
	lines.append("")
	lines.append("Lancio automatico: %s (P)   Tab: altro gruppo   Spazio: Focus (1-3 o A / D, clic)   WASD: muovi il domatore" % ("sì" if _auto else "no"))
	_label.text = "\n".join(lines)


# Le tecniche dello stadio 1 di prima del mostro numero k della squadra (i
# file, in ordine); nel gruppo 3 il lemure ha solo Tail Sweep.
func _old_moves(k: int) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	if _group == BODY_GROUP and k == BODY_SLOT:
		list.append(load(BODY_MOVE_PATH) as TechniqueData)
		return list
	for path: String in OLD_STAGE_ONE.get(_monsters[k].resource_path, []):
		list.append(load(path) as TechniqueData)
	return list


# Passo M34: il nemico vivo più vicino a point che una spinta può spostare.
# Chi è fermo per Fermo immagine (Corruzione + Fulmine: i graffi del tasso
# lasciano il segno della Corruzione, Tail Sweep del lemure è di Fulmine)
# non si sposta per design: non conta; al lancio non conta nemmeno chi ha il
# segno della Corruzione (si fermerà). Lettura dei dati dell'orda, solo prova.
func _nearest_movable(point: Vector2, skip_corruption_mark: bool) -> Vector2:
	var corruption_mark: int = 0
	if skip_corruption_mark:
		for element: TypeData in horde.type_chart.elements():
			if element.element_state == TypeData.ElementState.CORRUPTED:
				corruption_mark = horde._type_index[element]
	var best: Vector2 = Horde.NO_ENEMY
	var best_sq: float = INF
	for i: int in horde._count:
		if horde._hp[i] <= 0.0 or horde._freeze_left[i] > 0.0:
			continue
		if corruption_mark != 0 and horde._mark[i] == corruption_mark:
			continue
		var dist_sq: float = horde._pos[i].distance_squared_to(point)
		if dist_sq < best_sq:
			best_sq = dist_sq
			best = horde._pos[i]
	return best
