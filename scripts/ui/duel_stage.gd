class_name DuelStage
extends Node3D
## Il regista del duello col boss (docs/PIANO_BOSS.md, docs/PIANO_REGIA_DUELLO.md):
## ascolta i segnali del duello e muove figure (DuelFigure), camera
## (DuelCamera), segni a terra (DuelFront) e radura (DuelScenery). Non decide
## niente. Posti, inquadrature, tempi e luce stanno in data/config/duel_stage.tres.
## La punta (passo G2): il posto davanti al domatore è di chi ha la parola, il
## mostro di turno o il bersaglio del boss; chi c'era si scambia di posto con lui.
## Finché mostra qualcosa la scena si dichiara occupata (scene_busy_changed) e il
## duello aspetta. Coi colpi del boss in arrivo la camera è ferma.
## Il boss è corrotto come i nemici dell'orda (shader duel_boss, occhi rossi);
## ogni mossa manda il suo disegno agli effetti del gioco (technique_shown e
## hits_shown, per AttackEffects); anchors_changed dice all'interfaccia dove
## sono boss e domatore sullo schermo.

## L'inclinazione della camera, per gli effetti (come tilt_changed della camera del gioco).
signal tilt_changed(tilt_degrees: float)
## Quanto è girata la camera, per gli effetti (come turn_changed della camera del gioco).
signal turn_changed(turn_degrees: float)
## La scena sta mostrando qualcosa (al massimo per limit secondi) o ha finito.
signal scene_busy_changed(busy: bool, limit: float)
signal tamer_position_changed(tamer_position: Vector3)
## Una mossa è partita: stessi argomenti di technique_launched della squadra
## (per i cerchi a = b = centro; per linee e coni a = inizio, b = fine; senza
## mira a = b = origin).
signal technique_shown(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2)
## Il disegno di una mossa nel punto in cui colpisce: stessi argomenti di
## hit_area_shown del combattimento. Serve alle mosse che nella partita si
## disegnano dopo il lancio (atterraggi, trappole che scattano, cristalli).
signal area_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet)
## Un colpo è arrivato sul boss: stessi argomenti di enemies_hit dell'orda.
signal hits_shown(positions: PackedVector2Array, amounts: PackedFloat32Array, colors: PackedColorArray, weak: PackedByteArray)
## Dove sono sullo schermo la testa del boss e quella del domatore (da 0 a 1).
signal anchors_changed(boss: Vector2, tamer: Vector2)
## Dove si vede la punta della formazione (i piedi, da 0 a 1 sullo schermo) con
## la camera com'è adesso: nome e ventaglio delle mosse ci stanno attaccati.
signal front_anchor_changed(at: Vector2)
## Vita dei mostri (V9): dove sta sullo schermo (da 0 a 1) la testa del
## bersaglio dell'attacco del boss, il domatore o un mostro: lì nascono le scritte.
signal target_anchor_changed(at: Vector2)

## La corruzione dei nemici (data/config/corruption.tres) e lo shader del boss.
## Senza, il boss resta tinto di viola.
@export var corruption: CorruptionConfig
@export var boss_shader: Shader
## I numeri della scena. Senza, si usano quelli del gioco.
@export var config: DuelStageConfig

const DEFAULT_CONFIG: DuelStageConfig = preload("res://data/config/duel_stage.tres")
## Il domatore, dove di solito c'è il numero di un mostro.
const TAMER: int = -1
## Fin dove arriva chi scatta verso il boss.
const LUNGE_TO_BOSS: float = 3.0
## Quanto davanti al boss si vedono i colpi: al centro li coprirebbe lui.
const HIT_BEFORE_BOSS: float = 1.5
## Quanto restano larghi quando arrivano dal boss i mostri che scattano insieme.
const LUNGE_SPREAD: float = 0.25
## Quanto ci mette a tornare al suo posto chi ha colpito.
const BACK_SECONDS: float = 0.3
## Lo scatto senza carica: contrattacco, All-Out, scoppi in ritardo.
const QUICK_DASH: float = 0.12
const DIM_SECONDS: float = 0.25
const BOSS_TINT: Color = Color(0.62, 0.42, 0.9)
## Gli scoppi sul boss si misurano su questa altezza, non sulla sua: con lui
## così grande coprirebbero tutto.
const BOSS_BURST: float = 3.2
## Il boss a terra: più largo e schiacciato; e quando svanisce.
const DOWNED_SHAPE: Vector2 = Vector2(1.15, 0.45)
const GONE_SHAPE: Vector2 = Vector2(1.15, 0.05)
## L'anello: parte largo così tante volte il bersaglio e si stringe fino a 1.
const RING_START: float = 3.4
const RING_RADIUS: float = 1.05
## L'anello dello scudo sta appena dentro quello del bersaglio.
const SHIELD_RING_SCALE: float = 0.86
const PARRY_COLOR: Color = Color(1.0, 0.85, 0.3)
const DODGE_COLOR: Color = Color(1.0, 1.0, 1.0)
const TAKEN_COLOR: Color = Color(1.0, 0.25, 0.2)
const WASTED_COLOR: Color = Color(0.45, 0.45, 0.5)
const SHIELD_COLOR: Color = Color(0.45, 0.75, 1.0)
const HEAL_COLOR: Color = Color(0.35, 0.8, 0.45)
const EARTH_COLOR: Color = Color(0.62, 0.46, 0.3)
## Vita dei mostri (V9): un mostro KO è steso e spento.
const KO_TINT: Color = Color(0.42, 0.42, 0.5)
## Le mosse che nella partita mostrano il disegno quando il colpo arriva, non
## al lancio (lo manda il combattimento): nel duello lo mostra la scena.
const LATE_DRAWN_EFFECTS: Array[TechniqueData.Effect] = [
	TechniqueData.Effect.LEAP_AND_BURN, TechniqueData.Effect.BURROW, TechniqueData.Effect.CRYSTAL_RAIN,
	TechniqueData.Effect.TRAP, TechniqueData.Effect.FLURRY, TechniqueData.Effect.DISCHARGE,
	TechniqueData.Effect.BOLT_RAIN, TechniqueData.Effect.DAMAGE_AND_BURN,
]
## Il raggio più piccolo con cui si disegna un colpo sul boss.
const MIN_AREA_RADIUS: float = 1.2

## I numeri in uso (config, o quelli del gioco se manca).
var _numbers: DuelStageConfig = DEFAULT_CONFIG
var _scenery: DuelScenery
var _root: Node3D
var _setup: DuelSetup
var _camera: DuelCamera
var _front: DuelFront
var _anim_time: float = 0.0
var _tamer: DuelFigure
var _boss: DuelFigure
var _fighters: Array[DuelFigure] = []
## Il posto a terra di ogni mostro adesso, chi sta in punta (TAMER = il
## domatore) e il mostro che gli ha lasciato la punta.
var _places: PackedVector3Array = PackedVector3Array()
var _in_front: int = 0
var _spared: int = -1
## L'angolo degli sprite adesso.
var _basis: Basis = Basis.IDENTITY
var _target_ring: MeshInstance3D
## Vita dei mostri (V9): il bersaglio dell'attacco del boss (-1 = il domatore)
## e chi è KO.
var _target: int = TAMER
var _knocked_out: Dictionary = {}
## Vita dei mostri (V10): l'anello dello scudo di ogni mostro che ce l'ha.
var _monster_shields: Dictionary = {}
## I mucchietti di terra di chi è sottoterra.
var _mounds: Dictionary = {}
## L'anello azzurro attorno al domatore finché ha lo scudo.
var _shield_ring: MeshInstance3D
var _shield: bool = false
var _barrier: bool = false
## Gli anelli in arrivo: {node, hit, left, total}.
var _rings: Array[Dictionary] = []
## Quanto corre la scena, per quanto è ancora occupata, le cose da fare più
## tardi ({left, what}).
var _speed: float = 1.0
var _busy_left: float = 0.0
var _later: Array[Dictionary] = []
## Chi si è caricato e sta andando a colpire (-1 = nessuno).
var _striking: int = -1
## La scossa di un colpo preso, che aspetta l'ultimo colpo dell'attacco.
var _shake_waiting: float = 0.0
var _eyes: Tween
## L'ultimo posto della punta detto all'interfaccia.
var _front_seen: Vector2 = Vector2.INF


func _process(delta: float) -> void:
	_anim_time += delta
	if _boss != null and _boss.material_override is ShaderMaterial:
		(_boss.material_override as ShaderMaterial).set_shader_parameter(&"anim_time", _anim_time)
	for ring: Dictionary in _rings:
		ring["left"] = maxf(ring["left"] - delta, 0.0)
		var share: float = ring["left"] / ring["total"]
		var scale_now: float = lerpf(1.0, RING_START, share)
		(ring["node"] as MeshInstance3D).scale = Vector3(scale_now, 1.0, scale_now)
	_advance(delta * _speed)
	_emit_front_anchor()


# L'orologio della scena: cose rimandate e fine di quello che si mostra.
func _advance(delta: float) -> void:
	for task: Dictionary in _later.duplicate():
		task["left"] -= delta
		if task["left"] <= 0.0 and _later.has(task):
			_later.erase(task)
			(task["what"] as Callable).call()
	if _busy_left > 0.0:
		_busy_left -= delta
		if _busy_left <= 0.0:
			_busy_left = 0.0
			scene_busy_changed.emit(false, 0.0)


# La scena resta occupata per seconds secondi: il duello aspetta.
func _occupy(seconds: float) -> void:
	_busy_left = maxf(_busy_left, seconds)
	if _busy_left > 0.0:
		scene_busy_changed.emit(true, _busy_left)


func _after(seconds: float, what: Callable) -> void:
	_later.append({"left": seconds, "what": what})


## Da collegare al segnale pace_changed del duello: Invio tenuto, tutto corre.
func on_pace_changed(speed: float) -> void:
	_speed = speed
	if _root == null:
		return
	_camera.speed = speed
	_front.speed = speed
	for figure: DuelFigure in _fighters + [_tamer, _boss]:
		figure.speed = speed


func on_duel_started(setup: DuelSetup, boss: BossData) -> void:
	if _root != null:
		_root.queue_free()
	_root = Node3D.new()
	add_child(_root)
	_rings.clear()
	_fighters.clear()
	_later.clear()
	_knocked_out.clear()
	_monster_shields.clear()
	_mounds.clear()
	_busy_left = 0.0
	_shake_waiting = 0.0
	_shield = false
	_barrier = false
	_target = TAMER
	_in_front = 0
	_spared = -1
	_striking = -1
	_setup = setup
	_boss = null
	_numbers = config if config != null else DEFAULT_CONFIG
	_scenery = DuelScenery.new()
	_scenery.name = "Scenery"
	_root.add_child(_scenery)
	_scenery.build(_numbers)
	_front = DuelFront.new()
	_front.name = "Front"
	_root.add_child(_front)
	_front.setup(_numbers)
	# Il domatore: la sagoma provvisoria, finché non c'è il disegno vero.
	_tamer = _add_figure("Tamer", _numbers.tamer_idle, _numbers.tamer_height, _numbers.tamer_at, false)
	_places = _numbers.places(setup.fighters.size()).duplicate()
	for i: int in mini(setup.fighters.size(), _places.size()):
		var fighter: DuelFighter = setup.fighters[i]
		var stage: int = fighter.stage - 1
		_fighters.append(_add_figure("Fighter%d" % i, fighter.monster.sprite_at(stage), _sprite_size(fighter.monster, stage), _places[i], not _faces_right(fighter.monster, stage)))
	var boss_stage: int = boss.stage - 1
	_boss = _add_figure("Boss", boss.monster.sprite_at(boss_stage), boss.sprite_size, _numbers.boss_at, _faces_right(boss.monster, boss_stage))
	_boss.set_tint(BOSS_TINT)
	_corrupt_boss(boss.monster.sprite_at(boss_stage), _faces_right(boss.monster, boss_stage))
	_target_ring = _add_ring(Color.WHITE)
	_target_ring.visible = false
	_shield_ring = _add_ring(SHIELD_COLOR)
	_shield_ring.scale = Vector3(SHIELD_RING_SCALE, 1.0, SHIELD_RING_SCALE)
	_shield_ring.visible = false
	_camera = DuelCamera.new()
	_camera.name = "Camera"
	_root.add_child(_camera)
	_camera.view_changed.connect(_on_view_changed)
	_camera.setup(_numbers)
	_camera.current = true
	on_pace_changed(_speed)
	_dim_waiting(0.0)
	tamer_position_changed.emit(_tamer.home)
	_emit_anchors()


# La camera ha cambiato angolo: si girano sprite, anelli, radura ed effetti.
func _on_view_changed(tilt: float, turn: float) -> void:
	# Con la camera che guarda in su gli sprite restano dritti in piedi.
	var upright: float = maxf(tilt, 0.0)
	_basis = CameraConfig.sprite_basis(upright, turn)
	for figure: DuelFigure in _fighters + [_tamer, _boss] + _mounds.values():
		figure.face(upright, turn)
	for ring: MeshInstance3D in _all_rings():
		_face_ring(ring)
	_place_rings()
	_scenery.face(turn)
	tilt_changed.emit(maxf(tilt, _numbers.effects_tilt_min))
	turn_changed.emit(turn)


# --- La punta ---

## Dove ha i piedi, a riposo, il mostro fighter (-1 = il domatore).
func place_of(fighter: int) -> Vector3:
	return figure_of(fighter).home


## Chi sta in punta: un mostro, o -1 = il domatore.
func in_front() -> int:
	return _in_front


## La figura del mostro fighter (-1 = il domatore).
func figure_of(fighter: int) -> DuelFigure:
	return _fighters[fighter] if fighter >= 0 and fighter < _fighters.size() else _tamer


# who va in punta; chi c'era prende il suo posto.
func _seat(who: int) -> void:
	if who == _in_front or who >= _fighters.size() or _fighters.is_empty():
		return
	var tip: Vector3 = _numbers.front()
	if who == TAMER:
		_spared = _in_front
		_move_to(_in_front, _numbers.spare_at, false)
	elif _in_front == TAMER:
		_move_to(TAMER, _numbers.tamer_at, false)
		if _spared != who:
			_move_to(_spared, _places[who], false)
		_spared = -1
	else:
		_move_to(_in_front, _places[who], false)
	_move_to(who, tip, true)
	_in_front = who


func _move_to(who: int, place: Vector3, leads: bool) -> void:
	var figure: DuelFigure = figure_of(who)
	figure.home = place
	if who >= 0:
		_places[who] = place
	if _knocked_out.has(who):
		figure.slide_home(_numbers.hop_seconds)
	else:
		figure.hop_home(_numbers.hop_height * (1.0 if leads else 0.45), _numbers.hop_seconds)
	if _mounds.has(who):
		var mound: DuelFigure = _mounds[who]
		mound.home = place
		mound.slide_home(_numbers.hop_seconds)
	if who == TAMER:
		tamer_position_changed.emit(place)
		_emit_anchors()
	_place_rings()


# Chi non ha la parola è più scuro.
func _dim_waiting(seconds: float) -> void:
	for i: int in _fighters.size():
		if not _knocked_out.has(i):
			_fighters[i].set_tint(_tint_of(i), seconds)


func _tint_of(fighter: int) -> Color:
	return Color.WHITE if fighter == _in_front else _numbers.waiting_tint


func _element_color(fighter: int) -> Color:
	var type: TypeData = _setup.fighters[fighter].monster.primary_type if fighter >= 0 and fighter < _setup.fighters.size() else null
	return type.color if type != null else Color.WHITE


# --- Il turno del giocatore ---

func on_choices_offered(fighter: int, _names: PackedStringArray, _elements: Array[TypeData], _costs: PackedFloat32Array, _damages: PackedInt32Array, _matchups: PackedInt32Array, _affordable: PackedByteArray, _reactions: PackedStringArray, _notes: PackedStringArray) -> void:
	_striking = -1
	if _camera.aim() != _numbers.choice_shot:
		_camera.go(_numbers.choice_shot, 0.45, 1.0)
		_emit_anchors()
	if fighter != _in_front:
		_camera.push(_numbers.front())
	_seat(fighter)
	_dim_waiting(DIM_SECONDS)
	_show_tamer(_numbers.tamer_idle)
	_front.light(_element_color(fighter), 1.0, _numbers.thread_dim)


## Da collegare al segnale action_confirmed del duello: il domatore dà
## l'ordine, il mostro si carica e, se deve colpire, corre dal boss.
func on_action_confirmed(fighter: int, _choice: int, element: TypeData, hits_boss: bool) -> void:
	_show_tamer(_numbers.tamer_order)
	_front.light(element.color if element != null else _element_color(fighter), 1.0, _numbers.thread_bright)
	_camera.go(_numbers.confirm_shot, _numbers.charge_seconds)
	_emit_anchors()
	var charge: float = _numbers.charge_seconds
	if not hits_boss or fighter >= _fighters.size():
		if fighter < _fighters.size():
			_fighters[fighter].gather(charge)
		_occupy(charge)
		return
	_striking = fighter
	_fighters[fighter].strike(_reach(fighter), charge, _numbers.dash_seconds, BACK_SECONDS)
	# La camera lo segue lungo la linea.
	_after(charge, _follow_strike.bind(_numbers.dash_seconds + 0.12))
	_occupy(charge + _numbers.dash_seconds)


func on_action_resolved(fighter: int, choice: int, element: TypeData, damage: int, matchup: int) -> void:
	if fighter == _striking:
		_occupy(_numbers.base_seconds if choice == 0 else _numbers.move_seconds)
	_strike(fighter)
	_show_move(fighter, choice)
	_show_hit(element, damage, matchup)


func on_counter_resolved(fighter: int, element: TypeData, damage: int, matchup: int) -> void:
	_strike(fighter)
	_show_hit(element, damage, matchup)
	_occupy(_numbers.base_seconds)


# Tutta la squadra scatta sul boss.
func on_all_out_resolved(_damage: int) -> void:
	for i: int in _fighters.size():
		_strike(i)
		if not _knocked_out.has(i):
			_fighters[i].set_tint(Color.WHITE)
	_burst(_boss.middle(), Color.WHITE, BOSS_BURST * 0.55, 0.12)
	_show_tamer(_numbers.tamer_order)
	_front.light(PARRY_COLOR, 1.0, _numbers.thread_bright)
	_go_close(0.15)
	_occupy(_numbers.all_out_seconds)


# Il colpo arriva sul boss. Chi si è già caricato sta arrivando; gli altri
# scattano adesso (contrattacco, All-Out, scoppi in ritardo).
func _strike(fighter: int) -> void:
	var hit_in: float = 0.0
	if fighter != _striking and fighter < _fighters.size() and not _knocked_out.has(fighter):  # chi è KO resta steso
		_fighters[fighter].strike(_reach(fighter), 0.0, QUICK_DASH, BACK_SECONDS)
		hit_in = QUICK_DASH
	_striking = -1
	_follow_strike(0.15)
	_boss.flash(hit_in)
	_boss.shake(0.25, hit_in)


func _follow_strike(seconds: float) -> void:
	_camera.go(_numbers.strike_shot, seconds)
	_emit_anchors()


# L'inquadratura del boss a terra e dell'All-Out: più larga se sono in quattro.
func _go_close(seconds: float) -> void:
	_camera.go(_numbers.crowd_shot if _fighters.size() > 3 else _numbers.close_shot, seconds)
	_emit_anchors()


# Fin dove corre il mostro fighter: davanti al boss, un po' dalla sua parte.
func _reach(fighter: int) -> Vector3:
	var line: Vector3 = _numbers.line()
	var aside: Vector3 = _places[fighter] - _numbers.tamer_at
	aside = (aside - line * aside.dot(line)) * LUNGE_SPREAD
	return _numbers.boss_at - line * LUNGE_TO_BOSS + aside


func _show_tamer(pose: Texture2D) -> void:
	_tamer.show_sprite(pose, _numbers.tamer_height, false)


# Una mossa senza colpo: chi la usa fa un saltello sul posto.
func on_support_resolved(fighter: int, choice: int, _family: int) -> void:
	_show_move(fighter, choice)
	if fighter < _fighters.size() and fighter != _striking:
		_fighters[fighter].hop_home(0.5, 0.3)
	_occupy(_numbers.support_seconds)


# La reazione: uno scoppio più grande, del colore dei suoi due elementi.
func on_reaction_triggered(reaction: ReactionData, _damage: int, _effect: int) -> void:
	_burst(_boss.middle(), reaction.element_a.color if reaction.element_a != null else Color.WHITE, BOSS_BURST * 0.5, 0.22)
	_burst(_boss.middle(), reaction.element_b.color if reaction.element_b != null else Color.WHITE, BOSS_BURST * 0.35, 0.3)


# Il boss va a terra (sdraiato e schiacciato) o si rialza.
func on_boss_downed(down: bool) -> void:
	_boss.settle(DOWNED_SHAPE if down else Vector2.ONE, 0.25)
	if down:
		_go_close(0.2)


## Da collegare al segnale move_closed del duello: la mossa incassa, il colpo
## si sente di più.
func on_move_closed(_fighter: int, _choice: int, _text: String) -> void:
	_camera.shake(0.3)
	for k: int in 3:
		_burst(_boss.middle(), PARRY_COLOR, 1.2 + 0.5 * k, 0.08 * k)


# La Raffica: uno scoppio in più per ogni colpo dopo il primo.
func on_flurry_resolved(hits: int, _damage_each: int) -> void:
	for k: int in range(1, hits):
		_burst(_boss.middle() + Vector3(randf_range(-0.6, 0.6), randf_range(-0.5, 0.5), 0.0), Color.WHITE, BOSS_BURST * 0.18, 0.1 + 0.1 * k)


## Da collegare al segnale boss_state_damage del duello: scariche, trappole,
## creature, colpi che tornano. Un lampo piccolo in un punto a caso del boss.
func on_boss_state_damage(_kind: String, _damage: int) -> void:
	_burst(_boss.middle() + Vector3(randf_range(-0.7, 0.7), randf_range(-0.6, 0.8), 0.0), SHIELD_COLOR, 0.6, 0.0)


# --- Il turno del boss ---

## Da collegare al segnale turn_changed del duello: la scena passa al boss.
func on_side_changed(side: DuelSystem.Side, _round: int) -> void:
	if side != DuelSystem.Side.BOSS:
		return
	_show_tamer(_numbers.tamer_idle)
	_front.light(_numbers.threat_color, 0.35, 0.0)
	_camera.go(_numbers.defense_shot, _numbers.pass_seconds)
	_emit_anchors()
	_occupy(_numbers.pass_seconds)


## Vita dei mostri (V9): da collegare al segnale boss_target_changed del duello.
## Il bersaglio, un mostro o il domatore, va in punta.
func on_boss_target_changed(fighter: int) -> void:
	_target = fighter if fighter < _fighters.size() else TAMER
	_seat(_target)
	_dim_waiting(DIM_SECONDS)
	_front.light(_numbers.threat_color, 1.0, 0.0)
	_place_rings()
	_emit_target_anchor()


## Da collegare al segnale boss_preparing del duello: il boss si alza e gli
## occhi si accendono, mentre il bersaglio va in punta.
func on_boss_preparing(_attack: BossAttackData, _index: int) -> void:
	_camera.go(_numbers.defense_shot, _numbers.prepare_seconds * 0.7)
	_emit_anchors()
	_emit_target_anchor()
	_boss.rear_up(_numbers.prepare_seconds * 0.8)
	_light_eyes(_numbers.prepare_eyes, _numbers.prepare_seconds * 0.6)
	_occupy(_numbers.prepare_seconds)


func on_boss_attack_started(_attack: BossAttackData, _index: int) -> void:
	# Da qui all'ultimo colpo la camera è ferma. Il boss si fa avanti e torna.
	_camera.hold()
	_boss.lunge(-_numbers.line() * 0.8, 0.15, 0.3)


## Da collegare al segnale boss_attack_finished del duello.
func on_boss_attack_finished() -> void:
	_camera.release()
	_light_eyes(1.0, 0.3)
	if _shake_waiting > 0.0:
		_camera.shake(_shake_waiting)
		_shake_waiting = 0.0


# Quanto brillano gli occhi del boss, in volte la loro luce di sempre: non si
# spengono mai.
func _light_eyes(times: float, seconds: float) -> void:
	if corruption == null:
		return
	var material: ShaderMaterial = _boss.material_override as ShaderMaterial
	var now: float = material.get_shader_parameter(&"eye_glow")
	if _eyes != null and _eyes.is_valid():
		_eyes.kill()
	_eyes = _boss.create_tween()
	_eyes.tween_method(func(glow: float) -> void: material.set_shader_parameter(&"eye_glow", glow), now, corruption.eye_glow * maxf(times, 1.0), seconds)


func on_hit_incoming(hit: int, seconds: float, color: Color) -> void:
	var node: MeshInstance3D = _add_ring(color)
	node.position = figure_of(_target).middle()
	node.scale = Vector3(RING_START, 1.0, RING_START)
	_rings.append({"node": node, "hit": hit, "left": seconds, "total": maxf(seconds, 0.01)})
	_target_ring.visible = true


# Pressione fuori tempo: l'anello di quel colpo diventa grigio.
func on_hit_wasted(hit: int) -> void:
	for ring: Dictionary in _rings:
		if ring["hit"] == hit:
			((ring["node"] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = WASTED_COLOR
			return


func on_hit_resolved(hit: int, result: int, _damage: int) -> void:
	# Vita dei mostri (V10): il boss confuso si colpisce da solo.
	if result == DuelSystem.Defense.SELF:
		_burst(_boss.middle() + Vector3.UP, TAKEN_COLOR, 1.2, 0.0)
		_boss.shake(0.2, 0.0)
		return
	for i: int in _rings.size():
		if _rings[i]["hit"] == hit:
			(_rings[i]["node"] as MeshInstance3D).queue_free()
			_rings.remove_at(i)
			break
	_target_ring.visible = not _rings.is_empty()
	var figure: DuelFigure = figure_of(_target)
	var stands: bool = not _knocked_out.has(_target)
	match result:
		DuelSystem.Defense.PARRIED:
			_burst(figure.middle(), PARRY_COLOR, 1.3, 0.0)
			if stands:
				figure.bounce()
		DuelSystem.Defense.BLOCKED:
			_burst(figure.middle(), SHIELD_COLOR, 1.2, 0.0)
		DuelSystem.Defense.DODGED:
			_burst(figure.middle(), DODGE_COLOR, 0.7, 0.0)
			if stands:
				figure.lunge(-_numbers.line(), 0.08, 0.22)
		_:
			_burst(figure.middle(), TAKEN_COLOR, 1.0, 0.0)
			# Coi colpi in arrivo la camera non trema: la scossa arriva alla fine.
			_shake_waiting = maxf(_shake_waiting, 0.18)
			if stands:
				figure.flash(0.0, TAKEN_COLOR)
				figure.shake(0.2, 0.0)


# --- Vita, scudi e stato dei mostri ---

## Vita dei mostri (V9): da collegare al segnale fighter_knocked_out del duello.
func on_fighter_knocked_out(fighter: int) -> void:
	if fighter < 0 or fighter >= _fighters.size():
		return
	_knocked_out[fighter] = true
	_fighters[fighter].fall()
	_fighters[fighter].set_tint(KO_TINT)


## Vita dei mostri (V10): da collegare al segnale fighter_revived del duello.
func on_fighter_revived(fighter: int) -> void:
	if fighter < 0 or fighter >= _fighters.size():
		return
	_knocked_out.erase(fighter)
	_fighters[fighter].rise()
	_fighters[fighter].set_tint(_tint_of(fighter))
	_burst(_places[fighter], HEAL_COLOR, 1.0, 0.0)


func on_shield_changed(active: bool) -> void:
	_shield = active
	_shield_ring.visible = _shield or _barrier


## Da collegare al segnale barrier_changed del duello: l'anello dello scudo
## attorno al domatore, finché la barriera regge.
func on_barrier_changed(amount: int) -> void:
	_barrier = amount > 0
	_shield_ring.visible = _shield or _barrier


func on_tamer_healed(_amount: int) -> void:
	_burst(_tamer.middle(), HEAL_COLOR, 0.9, 0.0)


## Vita dei mostri (V10): da collegare al segnale fighter_shield_changed del duello.
func on_fighter_shield_changed(fighter: int, active: bool) -> void:
	if fighter < 0 or fighter >= _fighters.size():
		return
	if active and not _monster_shields.has(fighter):
		var ring: MeshInstance3D = _add_ring(SHIELD_COLOR)
		ring.scale = Vector3(SHIELD_RING_SCALE, 1.0, SHIELD_RING_SCALE)
		_monster_shields[fighter] = ring
		_place_rings()
	elif not active and _monster_shields.has(fighter):
		(_monster_shields[fighter] as MeshInstance3D).queue_free()
		_monster_shields.erase(fighter)


## Vita dei mostri (V10): da collegare al segnale fighter_stage_changed del duello
## (la medusa che salva torna allo stadio 1: cambia disegno e altezza).
func on_fighter_stage_changed(fighter: int, stage: int) -> void:
	if fighter < 0 or fighter >= _fighters.size() or _setup == null:
		return
	var data: MonsterData = _setup.fighters[fighter].monster
	_fighters[fighter].show_sprite(data.sprite_at(stage - 1), _sprite_size(data, stage - 1), not _faces_right(data, stage - 1))
	_place_rings()
	_burst(_places[fighter], SHIELD_COLOR, 1.4, 0.0)


## Da collegare al segnale fighter_dug del duello: la talpa va sottoterra, al suo
## posto resta un mucchietto di terra, e poi ne esce.
func on_fighter_dug(fighter: int, under: bool) -> void:
	if fighter < 0 or fighter >= _fighters.size():
		return
	_fighters[fighter].dig(under)
	_burst(_places[fighter], EARTH_COLOR, 1.0, 0.0)
	if under and not _mounds.has(fighter):
		var mound: DuelFigure = _add_figure("Mound%d" % fighter, _numbers.mound, _numbers.mound_height, _places[fighter], false)
		mound.speed = _speed
		mound.face(maxf(_camera.aim().tilt, 0.0), _camera.aim().turn)
		_mounds[fighter] = mound
		_occupy(_numbers.dig_seconds)
	elif not under and _mounds.has(fighter):
		(_mounds[fighter] as DuelFigure).queue_free()
		_mounds.erase(fighter)


## Da collegare al segnale lights_changed degli effetti a volume: scoppi e
## fulmini accendono la radura, i mostri, il domatore e il boss.
func on_effect_lights_changed(spots: PackedVector3Array, glows: PackedVector3Array) -> void:
	if _scenery == null or _boss == null:
		return
	_scenery.set_lights(spots, glows)
	for figure: DuelFigure in _fighters + [_tamer, _boss] + _mounds.values():
		DuelScenery.teach_lights(figure.material_override as ShaderMaterial, spots, glows, _numbers.light_gain)


func on_duel_ended(won: bool) -> void:
	_camera.release()
	_camera.go(_numbers.wide_shot, 0.6)
	_front.light(Color.WHITE, 0.0, 0.0)
	for ring: Dictionary in _rings:
		(ring["node"] as MeshInstance3D).queue_free()
	_rings.clear()
	_target_ring.visible = false
	if won:
		# Il boss si accascia e svanisce.
		_boss.settle(GONE_SHAPE, 0.9)
	else:
		# Il domatore cade a terra.
		_tamer.fall()


## Per le prove: dov'è l'anello del bersaglio.
func target_position() -> Vector3:
	return _target_ring.position


## Per le prove: chi è steso.
func knocked_out_fighters() -> Array:
	return _knocked_out.keys()


# --- Costruzione ---

# Una figura in piedi sul terreno. mirrored = specchiata in orizzontale.
func _add_figure(title: String, texture: Texture2D, height: float, ground: Vector3, mirrored: bool) -> DuelFigure:
	var figure: DuelFigure = DuelFigure.new()
	figure.name = title
	_root.add_child(figure)
	figure.setup(texture, height, ground, mirrored, _numbers)
	return figure


# Un anello in piedi attorno a una figura, rivolto alla camera e sempre
# davanti a tutto: con la camera così bassa, steso a terra sarebbe una riga.
func _add_ring(color: Color) -> MeshInstance3D:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = RING_RADIUS - 0.07
	torus.outer_radius = RING_RADIUS
	torus.rings = 64
	torus.ring_segments = 6
	var material: StandardMaterial3D = _flat_material(color, true)
	material.no_depth_test = true
	material.render_priority = 10
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = material
	_face_ring(ring)
	_root.add_child(ring)
	return ring


func _face_ring(ring: MeshInstance3D) -> void:
	var size: Vector3 = ring.scale
	ring.basis = _basis * Basis(Vector3.RIGHT, PI * 0.5)
	ring.scale = size


func _all_rings() -> Array:
	var all: Array = [_target_ring, _shield_ring] + _monster_shields.values()
	for ring: Dictionary in _rings:
		all.append(ring["node"])
	return all


# Ogni anello attorno alla sua figura.
func _place_rings() -> void:
	var aimed: Vector3 = figure_of(_target).middle()
	_target_ring.position = aimed
	for ring: Dictionary in _rings:
		(ring["node"] as MeshInstance3D).position = aimed
	_shield_ring.position = _tamer.middle()
	for fighter: int in _monster_shields:
		(_monster_shields[fighter] as MeshInstance3D).position = _fighters[fighter].middle()


func _flat_material(color: Color, transparent: bool) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	if transparent:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _faces_right(monster: MonsterData, stage: int) -> bool:
	if monster.stages.is_empty():
		return monster.sprite_faces_right
	return monster.stages[clampi(stage, 0, monster.stages.size() - 1)].sprite_faces_right


func _sprite_size(monster: MonsterData, stage: int) -> float:
	if monster.stages.is_empty():
		return monster.sprite_size
	return monster.stages[clampi(stage, 0, monster.stages.size() - 1)].sprite_size


# --- Piccoli effetti ---

# Uno scoppio: una palla del colore dato che si allarga e svanisce.
func _burst(at: Vector3, color: Color, radius: float, delay: float) -> void:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	var material: StandardMaterial3D = _flat_material(Color(color, 0.7), true)
	var burst: MeshInstance3D = MeshInstance3D.new()
	burst.mesh = ball
	burst.material_override = material
	burst.position = at + _basis.z * 0.4
	burst.scale = Vector3.ONE * 0.2
	_root.add_child(burst)
	var grow: Tween = burst.create_tween()
	grow.tween_interval(delay)
	grow.tween_property(burst, ^"scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	grow.parallel().tween_property(material, ^"albedo_color:a", 0.0, 0.18)
	grow.tween_callback(burst.queue_free)


# Il boss corrotto: lo sprite passa nello shader della corruzione dei nemici,
# con la maschera dei suoi occhi (sempre rossi).
func _corrupt_boss(texture: Texture2D, faces_right: bool) -> void:
	if corruption == null or boss_shader == null or texture == null:
		return
	var image: Image = texture.get_image()
	image.generate_mipmaps()
	var stack: Texture2DArray = Texture2DArray.new()
	stack.create_from_images([image])
	var eyes: Texture2DArray = Texture2DArray.new()
	eyes.create_from_images([corruption.eye_mask(texture)])
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = boss_shader
	material.set_shader_parameter(&"sprites", stack)
	material.set_shader_parameter(&"eye_masks", eyes)
	# Il boss guarda a sinistra, verso la squadra: specchiato se il disegno guarda a destra.
	material.set_shader_parameter(&"mirrored", -1.0 if faces_right else 1.0)
	material.set_shader_parameter(&"flash", 0.0)
	material.set_shader_parameter(&"anim_time", 0.0)
	corruption.apply(material)
	_boss.material_override = material


# Dice agli effetti del gioco di disegnare la mossa: dal mostro al boss.
func _show_move(fighter: int, choice: int) -> void:
	if _setup == null or choice <= 0 or fighter >= _setup.fighters.size() or fighter >= _places.size():
		return
	var moves: Array[TechniqueData] = _setup.fighters[fighter].moves
	if choice > moves.size():
		return
	var move: TechniqueData = moves[choice - 1]
	var origin: Vector2 = Vector2(_places[fighter].x, _places[fighter].z)
	var target: Vector2 = _hit_point()
	if move.shape == TechniqueData.Shape.CIRCLE or move.effect == TechniqueData.Effect.CHAIN:
		# Le catene non hanno mira: nella partita partono dal primo nemico.
		technique_shown.emit(fighter, move, origin, target, target)
	elif move.shape == TechniqueData.Shape.NO_AIM:
		technique_shown.emit(fighter, move, origin, origin, origin)
	else:
		technique_shown.emit(fighter, move, origin, origin, target)
	if LATE_DRAWN_EFFECTS.has(move.effect) or move.gesture == TechniqueData.Gesture.SUMMON or move.grab_count > 0:
		var color: Color = move.type.color if move.type != null else Color.WHITE
		area_shown.emit(TechniqueData.Shape.CIRCLE, target, target, maxf(move.radius, MIN_AREA_RADIUS), color, move.vfx, move.vfx_sheet)


# Dove si vedono i colpi sul boss (x, z): un passo davanti a lui.
func _hit_point() -> Vector2:
	var at: Vector3 = _numbers.boss_at - _numbers.line() * HIT_BEFORE_BOSS
	return Vector2(at.x, at.z)


# Dice agli effetti del gioco che un colpo è arrivato sul boss.
func _show_hit(element: TypeData, damage: int, matchup: int) -> void:
	hits_shown.emit(PackedVector2Array([_hit_point()]), PackedFloat32Array([float(damage)]),
			PackedColorArray([element.color if element != null else Color.WHITE]), PackedByteArray([1 if matchup > 0 else 0]))


# Dove saranno sullo schermo boss e domatore quando la camera arriva dove sta
# andando: l'interfaccia ci mette le scritte, che così nascono al posto giusto
# anche mentre l'inquadratura cambia.
func _emit_anchors() -> void:
	if _camera == null or _boss == null or not is_inside_tree():
		return
	var up: Vector3 = _camera.aim().view().y
	anchors_changed.emit(_camera.project_at_arrival(_boss.home + up * _boss.side), _camera.project_at_arrival(_tamer.home + up * _tamer.side))


# Dove sta sullo schermo la punta: il ventaglio e il nome ci stanno accanto.
func _emit_front_anchor() -> void:
	if _camera == null or not _camera.is_inside_tree():
		return
	var at: Vector2 = _camera.unproject_position(_numbers.front()) / get_viewport().get_visible_rect().size
	if not at.is_equal_approx(_front_seen):
		_front_seen = at
		front_anchor_changed.emit(at)


# Dove sta sullo schermo la testa del bersaglio (come _emit_anchors).
func _emit_target_anchor() -> void:
	if _camera == null or not is_inside_tree():
		return
	var figure: DuelFigure = figure_of(_target)
	target_anchor_changed.emit(_camera.project_at_arrival(figure.home + Vector3.UP * (figure.side * 0.6)))
