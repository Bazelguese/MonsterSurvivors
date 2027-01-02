class_name DuelStage
extends Node3D
## Il regista del duello col boss (docs/PIANO_BOSS.md, docs/PIANO_REGIA_DUELLO.md):
## ascolta i segnali del duello e muove figure (DuelFigure), camera
## (DuelCamera), segni a terra (DuelFront), bagliori (DuelSparks) e radura
## (DuelScenery); le azioni dei mostri le gioca DuelActs (passo G4). Non decide
## niente. Posti, inquadrature, tempi e luce stanno in data/config/duel_stage.tres.
## Nessuno cambia posto: chi ha la parola (il mostro di turno, o il bersaglio
## del boss) lo dicono il cerchio e il filo di luce e un piccolo zoom.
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
## Quanto corrono gli effetti del gioco: come la scena, quasi fermi nel fermo
## d'impatto.
signal effects_pace_changed(pace: float)
signal tamer_position_changed(tamer_position: Vector3)
## Una mossa è partita: stessi argomenti di technique_launched della squadra
## (per i cerchi a = b = centro; per linee e coni a = inizio, b = fine; senza
## mira a = b = origin).
signal technique_shown(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2)
## Il disegno di una mossa nel punto in cui colpisce: stessi argomenti di
## hit_area_shown del combattimento. Serve alle mosse che nella partita si
## disegnano dopo il lancio (atterraggi, trappole che scattano, cristalli).
signal area_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet)
## Prima e dopo il disegno di un colpo del boss: va visto allo specchio, perché i disegni
## nascono per colpire da sinistra a destra.
signal mirror_changed(mirrored: bool)
## I disegni chiesti da qui in poi stanno più in alto (o in basso) di così: i colpi dei frutti.
signal hits_raised(height: float)
## Un colpo è arrivato sul boss: stessi argomenti di enemies_hit dell'orda.
signal hits_shown(positions: PackedVector2Array, amounts: PackedFloat32Array, colors: PackedColorArray, weak: PackedByteArray)
## Un lampo su tutto lo schermo (al massimo uno ogni flash_gap secondi): quanto
## è forte sta nella trasparenza.
signal screen_flashed(color: Color)
## Lo schermo parte dal nero e si apre in seconds secondi.
signal curtain_opened(seconds: float)
## Lo schermo diventa nero di colpo, ci resta shut secondi e si riapre in opens; lids = come una palpebra.
signal screen_blinked(shut: float, opens: float, lids: bool)
## Il duello riparte dall'ultima cosa che si vedeva nella partita, che si scioglie in tanti secondi.
signal frame_opened(frame: Texture2D, seconds: float)
## Un titolo grande a tutto schermo per seconds secondi, e via tutto prima del tempo.
signal title_shown(title: String, subtitle: String, color: Color, seconds: float)
signal cut_cleared
## Il taglio a tutto schermo per seconds secondi: i musi ({face, mirrored, eyes =
## dove ha gli occhi nel disegno, color}), da sinistra a destra, e il titolo.
signal cut_shown(faces: Array[Dictionary], title: String, color: Color, seconds: float)
## Il boss ruggisce (per i suoni).
signal boss_roared
## Qualcuno parte di corsa o cade a terra lì (x, z): la polvere dei passi.
signal ground_kicked(at: Vector2)
## Dove sono sullo schermo la testa del boss e quella del domatore (da 0 a 1).
signal anchors_changed(boss: Vector2, tamer: Vector2)
## Dove si vedono i piedi di chi ha la parola (da 0 a 1 sullo schermo) con
## la camera com'è adesso: nome e ventaglio delle mosse ci stanno attaccati.
signal front_anchor_changed(at: Vector2)
## La terra appena davanti a chi si guarda, come front_anchor_changed: da lì nasce il ventaglio.
signal menu_root_changed(at: Vector2)
## Il boss tiene il domatore sotto la zampa, o l'ha lasciato (DuelCaptive).
signal captive_changed(held: bool)
## Vita dei mostri (V9): dove sta sullo schermo (da 0 a 1) la testa del
## bersaglio dell'attacco del boss, il domatore o un mostro: lì nascono le scritte.
signal target_anchor_changed(at: Vector2)
## Il colpo che prende tutti è arrivato anche su questo mostro: quanto, e dov'è sullo schermo.
signal swept_shown(damage: int, at: Vector2)
## Interventi: la testa di chi è nel mirino del boss, da 0 a 1 sullo schermo.
signal threat_anchor_changed(at: Vector2)
## Il boss minaccia mentre si sceglie: ringhia, o sbatte la zampa.
signal boss_growled
## Il boss attacca e si sceglie chi interviene: la schermata cambia pelle, e
## torna com'era quando si è scelto. strong = è il primo attacco del turno.
signal alarm_changed(on: bool, strong: bool)
## Durante l'allarme il tempo del mondo rallenta di colpo, e poi riparte.
signal time_slowed(slow: bool)
## Subito prima dell'allarme: chi prenderà i colpi, col muso da mostrare (vedi
## face_of; who = 0 il domatore, che ha solo quello, i+1 il mostro i).
signal prey_changed(faces: Array[Dictionary])
signal boss_stomped
## Il boss abbaia: il suono è del suo corpo (BossBodyData.voice_sound).
signal boss_called(sound: SoundData)
## Che corpo ha il boss: chi fa i suoni usa i suoi, se ne ha. E le sue voci (BossModel).
signal boss_dressed(body: BossBodyData)
signal boss_voiced(sound: SoundData, pitch: float, quieter: float, from: float)
signal boss_voice_held(sound: SoundData, level: float)
## La camera ha fatto uno stacco (solo con DuelFlow).
signal camera_cut

## La corruzione dei nemici (data/config/corruption.tres): da lì la luce degli occhi del boss.
## Senza, il boss resta tinto di viola.
@export var corruption: CorruptionConfig
## I numeri della scena. Senza, si usano quelli del gioco.
@export var config: DuelStageConfig

## In quanti passi si cerca il posto per la testa di un boss molto alto.
const ROOM_STEPS: int = 24
const NECKS: NeckMap = preload("res://data/config/necks.tres")
const DEFAULT_CONFIG: DuelStageConfig = preload("res://data/config/duel_stage.tres")
## Il domatore, dove di solito c'è il numero di un mostro.
const TAMER: int = -1
## La luce del domatore quando dà un ordine.
const ORDER_COLOR: Color = Color(1.0, 0.82, 0.25)
## La camera guarda tutti, non uno solo.
const EVERYONE: int = -2
## In quanti passi si restringe la vista dei colpi, se la strada è troppa.
const AMPLE_STEPS: int = 5
## L'anello: parte largo così tante volte il bersaglio e si stringe fino a 1.
const RING_START: float = 3.4
const RING_RADIUS: float = 1.05
## L'anello dello scudo sta appena dentro quello del bersaglio.
const SHIELD_RING_SCALE: float = 0.86
const PARRY_COLOR: Color = Color(1.0, 0.85, 0.3)
const DODGE_COLOR: Color = Color(1.0, 1.0, 1.0)
const LOST_COLOR: Color = Color(0.7, 0.72, 0.8)
const TAKEN_COLOR: Color = Color(1.0, 0.25, 0.2)
const WASTED_COLOR: Color = Color(0.45, 0.45, 0.5)
const SHIELD_COLOR: Color = Color(0.45, 0.75, 1.0)
const HEAL_COLOR: Color = Color(0.35, 0.8, 0.45)
const EARTH_COLOR: Color = Color(0.62, 0.46, 0.3)
## Vita dei mostri (V9): un mostro KO è steso e spento.
const KO_TINT: Color = Color(0.42, 0.42, 0.5)
## I lampi degli stati che hanno un elemento.
const LONE_COLORS: Dictionary[String, Color] = {"bruciatura": Color(1.0, 0.42, 0.15), "scarica": Color(1.0, 0.88, 0.3)}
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
# Gli stessi, prima di adattarli al corpo del boss (_fit_views).
var _plain: DuelStageConfig
var _scenery: DuelScenery
var _root: Node3D
var _setup: DuelSetup
## I mostri con lo scheletro si muovono con le ossa.
var _bones: bool = true
## Gli scheletri che potrebbero servire a duello aperto: tenuti qui restano in memoria.
var _spare_bones: Array[RigData] = []
var _camera: DuelCamera
var _shake_share: float = 1.0
var _front: DuelFront
var _sparks: DuelSparks
var _fruit_view: DuelFruitView
## Il frutto che ha appena colpito: ha il suo scoppio, il suo danno non fa il lampo.
var _fruit_struck: String = ""
var _acts: DuelActs = DuelActs.new(self)
var _moments: DuelMoments = DuelMoments.new(self)
var _order_scenes: DuelOrderScenes = DuelOrderScenes.new(self)
var _help_scenes: DuelHelpScenes = DuelHelpScenes.new(self)
var _moods: DuelMoods = DuelMoods.new(self)
var _alarm: DuelAlarm = DuelAlarm.new(self)
var _dark_scenes: DuelDarkScenes = DuelDarkScenes.new(self)
var _blow_scenes: DuelBlowViews = DuelBlowViews.new(self)
var _quiet_views: DuelQuietViews = DuelQuietViews.new(self)
## Vero nel turno del boss.
var _boss_turn: bool = false
## Chi può ancora agire, chi ha agito per ultimo, chi si sta rialzando per un
## ordine (EVERYONE = nessuno) e quali voci usano l'ordine attivo.
var _can_act: PackedInt32Array = PackedInt32Array()
var _last_actor: int = EVERYONE
var _rescued: int = EVERYONE
var _boosts: PackedStringArray = PackedStringArray()
var _boss_data: BossData
## Le voci di chi ha la parola che adesso chiudono.
var _closes: PackedByteArray = PackedByteArray()
## La camera è attaccata agli occhi del boss (il duello che si apre da lì).
var _follows_eyes: bool = false
var _anim_time: float = 0.0
var _tamer: DuelTamer
var _boss: DuelBoss
var _fighters: Array[DuelFigure] = []
## Come si chiamava chi ha appena cambiato forma.
var _name_before: String = ""
## Lo stadio di ogni mostro adesso (la medusa che salva torna indietro).
var _stages: PackedInt32Array = PackedInt32Array()
## Il posto a terra di ogni mostro, e chi ha la parola (TAMER = il domatore).
var _places: PackedVector3Array = PackedVector3Array()
var _speaker: int = 0
## L'inquadratura della scelta di adesso, e di chi è: {near, who} (vuoto = nessuna).
var _choice_view: DuelShot
var _view_of: Array = []
## La generale (si sceglie chi agisce) o la camera addosso (si sceglie cosa fa).
var _overview: bool = true
## A chi serve ogni voce da scegliere, e quella col cursore.
var _aims: PackedInt32Array = PackedInt32Array()
var _row: int = -1
## Chi si vede da solo (EVERYONE = si vedono tutti).
var _alone: int = EVERYONE
## Chi si è fatto da parte in quest'inquadratura, per non coprire il protagonista.
var _aside: Array[int] = []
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
## Gli effetti che partono da soli: per quanto ancora, e quanti se ne sono visti.
var _lone_left: float = 0.0
var _lone_count: int = 0
## Il boss è finito in una trappola: i prossimi danni sono il morso.
var _trap_open: bool = false
## La mossa che ha appena risposto col suo disegno: il suo danno non fa il lampo.
var _answered: String = ""
## Le mosse lanciate prima che stanno per colpire di nuovo col loro disegno: il
## nome e la versione da duello.
var _strikes_again: Dictionary[String, DuelMoveData] = {}
## Vero se quelle mosse colpiscono insieme a un'altra (Rend): il boss incassa
## come dice lei, una volta sola.
var _wounds: bool = false
## Per quanto ancora le figure restano quasi ferme (il fermo d'impatto).
var _frozen_left: float = 0.0
## Per quanto ancora tutta la scena va al rallentatore.
var _slow_left: float = 0.0
## Quando c'è stato l'ultimo lampo grande (come _anim_time).
var _last_flash: float = -INF
## La scossa di un colpo preso, che aspetta l'ultimo colpo dell'attacco.
var _shake_waiting: float = 0.0
## Il boss è sotto metà vita: il cielo resta rosso.
var _enraged: bool = false
## La regola del boss: è piantato a terra; l'attacco in corso prende tutti.
var _planted: bool = false
## La schermata è in allarme, e il prossimo allarme è il primo del turno.
var _alarmed: bool = false
var _slowed: bool = false
var _first_alarm: bool = true
var _sweeping: bool = false
## Chi prende i colpi dell'attacco in corso (DuelBlows.Spread) e, se ognuno ha il suo bersaglio, quale
## (0 = domatore, i+1) e quali di questi colpi può fermare chi interviene.
var _spread: int = DuelBlows.Spread.ONE
var _drawn: PackedInt32Array = PackedInt32Array()
## I bersagli dei colpi che devono ancora arrivare (-1 = arrivato).
var _due: PackedInt32Array = PackedInt32Array()
var _guarded: PackedByteArray = PackedByteArray()
## Il bersaglio di quei colpi: chi interviene pensa a lui.
var _guarding: int = TAMER
## Un cerchio rosso a testa, per gli attacchi che ne prendono più d'uno (0 = domatore, i+1).
var _marks: Array[DuelFront] = []
## L'ultimo colpo dell'attacco in corso è stato parato.
var _parried_last: bool = false
## L'ultimo posto di chi ha la parola detto all'interfaccia.
var _front_seen: Vector2 = Vector2.INF
## Interventi: si sta scegliendo chi interviene; il cerchio rosso sotto il
## bersaglio; i colpi in volo (colpo -> scia); chi è nel mirino (0 = il
## domatore, i+1, -1 = nessuno); il boss si carica.
var _helping: bool = false
var _aim: DuelFront
var _bolts: Dictionary[int, int] = {}
## Il buio: non si vede chi punta, e l'attacco che farà.
var _dark: bool = false
var _hidden_attack: BossAttackData
## È appena tornata la luce: lui compare, e fino ad allora chi risponde aspetta.
var _appearing: bool = false
var _threat: int = -1
## Nel mirino ci sono tutti.
var _threat_everyone: bool = false
var _threat_seen: Vector2 = Vector2.INF
## Vero se l'ultima volta si è detto dov'è, falso se si è detto che non si vede.
var _threat_told: bool = true
var _charged: bool = false
## Vero se la sua regola l'ha caricato: il prossimo colpo prende tutti.
var _loaded: bool = false
## La presa del boss in 3D.
var _grab: DuelGrab = DuelGrab.new(self)
var _captive: DuelCaptive = DuelCaptive.new(self)
var _leash: DuelLeash = DuelLeash.new(self)
## L'attacco annunciato: al buio non si sa ancora su chi.
var _coming: BossAttackData
## L'attacco del boss in corso, o l'ultimo.
var _attack: BossAttackData


func _process(delta: float) -> void:
	_anim_time += delta
	if _boss != null:
		_boss.paint(&"anim_time", _anim_time)
	for ring: Dictionary in _rings:
		ring["left"] = maxf(ring["left"] - delta, 0.0)
		var share: float = ring["left"] / ring["total"]
		var scale_now: float = lerpf(1.0, RING_START, share)
		(ring["node"] as MeshInstance3D).scale = Vector3(scale_now, 1.0, scale_now)
	_advance(delta * _speed)
	if _boss != null:
		_moods.advance(delta * _speed, is_choosing())
		_alarm.advance(delta * _speed)
	if _follows_eyes:
		look_in_eyes(0.0)
	if not _bolts.is_empty():
		_pull_bolts()
	_grab.advance(delta * _speed)
	_captive.advance(delta * _speed)
	_leash.advance(delta * _speed)
	_emit_front_anchor()
	_emit_threat_anchor()


# L'orologio della scena: cose rimandate e fine di quello che si mostra.
func _advance(delta: float) -> void:
	for task: Dictionary in _later.duplicate():
		task["left"] -= delta
		if task["left"] <= 0.0 and _later.has(task):
			_later.erase(task)
			(task["what"] as Callable).call()
	_lone_left = maxf(_lone_left - delta, 0.0)
	if _frozen_left > 0.0:
		_frozen_left -= delta
		if _frozen_left <= 0.0:
			_refresh_pace()
	if _slow_left > 0.0:
		_slow_left -= delta
		if _slow_left <= 0.0:
			_refresh_pace()
	if _busy_left > 0.0:
		_busy_left -= delta
		if _busy_left <= 0.0:
			_busy_left = 0.0
			scene_busy_changed.emit(false, 0.0)


## La scena resta occupata per seconds secondi: il duello aspetta.
func occupy(seconds: float) -> void:
	_busy_left = maxf(_busy_left, seconds)
	if _busy_left > 0.0:
		scene_busy_changed.emit(true, _busy_left)


## Quanto manca perché la scena sia libera.
func busy_left() -> float:
	return _busy_left


## Fa what fra seconds secondi della scena.
func later(seconds: float, what: Callable) -> void:
	_later.append({"left": seconds, "what": what})


## Da collegare al segnale shake_share_changed delle Opzioni.
func on_shake_share_changed(share: float) -> void:
	_shake_share = share
	if _camera != null:
		_camera.shake_share = share


## Da collegare al segnale pace_changed del duello: Invio tenuto, tutto corre.
func on_pace_changed(speed: float) -> void:
	_speed = speed
	_refresh_pace()


## L'allarme ha rallentato il mondo, o l'ha fatto ripartire.
func refresh_pace() -> void:
	_refresh_pace()


# Camera, segni e bagliori corrono come la scena, più piano col rallentatore;
# figure ed effetti, nel fermo d'impatto, quasi si fermano. L'allarme rallenta
# il mondo (radura, effetti, respiri), mai la camera e i segni a terra.
func _refresh_pace() -> void:
	var pace: float = _speed * (lerpf(1.0, _numbers.slow_pace, _numbers.slow_strength) if _slow_left > 0.0 else 1.0)
	var slowed: float = pace * (_numbers.hit_stop_pace if _frozen_left > 0.0 else 1.0)
	var world: float = _alarm.pace()
	var slow: bool = _alarm.phase() == DuelAlarm.Phase.CREEP
	if slow != _slowed:
		_slowed = slow
		time_slowed.emit(slow)
	effects_pace_changed.emit(slowed * world)
	if _root == null:
		return
	# Sempre in movimento: il mondo rallenta e lei gli gira attorno, come nell'allarme.
	_camera.speed = _speed if _numbers.flow != null else pace
	_front.speed = pace
	_aim.speed = pace
	for mark: DuelFront in _marks:
		mark.speed = pace
	_sparks.speed = pace * world
	_fruit_view.speed = slowed * world
	_scenery.speed = pace * world
	for figure: DuelFigure in _fighters + [_tamer, _boss]:
		figure.speed = slowed
		figure.drag = world


func on_duel_started(setup: DuelSetup, boss: BossData) -> void:
	if _root != null:
		_root.queue_free()
	_root = Node3D.new()
	add_child(_root)
	_rings.clear()
	_fighters.clear()
	_later.clear()
	_knocked_out.clear()
	_can_act.clear()
	_last_actor = EVERYONE
	_rescued = EVERYONE
	_boosts = PackedStringArray()
	_monster_shields.clear()
	_mounds.clear()
	_bolts.clear()
	_helping = false
	_threat = -1
	_threat_everyone = false
	_dark = false
	_hidden_attack = null
	_appearing = false
	_threat_seen = Vector2.INF
	_threat_told = true
	_charged = false
	_loaded = false
	_busy_left = 0.0
	_shake_waiting = 0.0
	_parried_last = false
	_enraged = false
	_shield = false
	_barrier = false
	_target = TAMER
	_speaker = 0
	_choice_view = null
	_view_of = []
	_overview = true
	_aims.clear()
	_row = -1
	_alone = EVERYONE
	_aside = []
	_lone_left = 0.0
	_trap_open = false
	_strikes_again.clear()
	_lone_count = 0
	_frozen_left = 0.0
	_slow_left = 0.0
	_last_flash = -INF
	_acts.rest()
	_moments.rest()
	_order_scenes.expect(EVERYONE, null, 1)
	_help_scenes.rest()
	_moods.rest()
	_alarm.rest()
	_captive.rest()
	_leash.rest()
	_lower_alarm()
	_first_alarm = true
	_closes.clear()
	_setup = setup
	_boss_data = boss
	_boss = null
	_numbers = config if config != null else DEFAULT_CONFIG
	_numbers = _numbers.played()
	_plain = _numbers
	# --no-bones: le prove si possono rifare anche col disegno intero.
	_bones = _numbers.bones and not OS.get_cmdline_user_args().has("--no-bones")
	_scenery = DuelScenery.new()
	_scenery.name = "Scenery"
	_root.add_child(_scenery)
	_scenery.build(_numbers)
	_front = DuelFront.new()
	_front.name = "Front"
	_root.add_child(_front)
	_front.setup(_numbers)
	_aim = DuelFront.new()
	_aim.name = "Aim"
	_root.add_child(_aim)
	_aim.setup(_numbers)
	_marks.clear()
	for k: int in setup.fighters.size() + 1:
		var mark: DuelFront = DuelFront.new()
		mark.name = "Mark%d" % k
		_root.add_child(mark)
		mark.setup(_numbers)
		_marks.append(mark)
	_sparks = DuelSparks.new()
	_sparks.name = "Sparks"
	_root.add_child(_sparks)
	_sparks.setup(_numbers)
	_fruit_struck = ""
	_fruit_view = DuelFruitView.new()
	_fruit_view.name = "Fruits"
	_root.add_child(_fruit_view)
	_fruit_view.setup(self, _numbers)
	_tamer = DuelTamer.new()
	_tamer.name = "Tamer"
	_root.add_child(_tamer)
	_tamer.dress(setup.tamer_class, setup.tamer_look, _numbers.tamer_height, _numbers.tamer_at, _numbers)
	_places = _numbers.places(setup.fighters.size()).duplicate()
	_stages.clear()
	_spare_bones.clear()
	for i: int in mini(setup.fighters.size(), _places.size()):
		var fighter: DuelFighter = setup.fighters[i]
		var stage: int = fighter.stage - 1
		_stages.append(fighter.stage)
		_fighters.append(_add_figure("Fighter%d" % i, fighter.monster.sprite_at(stage), _sprite_size(fighter.monster, stage), _places[i], not _faces_right(fighter.monster, stage), RigFigure.new()))
		_wear_bones(i)
		if not setup.reserve.is_empty():
			_keep_bones(fighter)
		# Chi salvandosi torna allo stadio 1 (la medusa) avrà pronto anche quel corpo: caricarlo a metà scena farebbe uno scatto.
		if fighter.monster.rescue_from_stage > 0 and stage > 0:
			_spare_bones.append(fighter.monster.rig_at(0))
	# Chi è in riserva entra a duello aperto: il suo corpo si carica adesso.
	for fighter: DuelFighter in setup.reserve:
		_keep_bones(fighter)
	_boss = DuelBoss.new()
	_boss.name = "Boss"
	_root.add_child(_boss)
	_boss.dress(boss, corruption, _numbers)
	_boss.model().sound_wanted.connect(boss_voiced.emit)
	_boss.model().sound_held.connect(boss_voice_held.emit)
	boss_dressed.emit(_boss.body())
	if _boss.voice() != null:
		_boss.voice().called.connect(_on_boss_called)
	_fit_views()
	_boss.model().changed_body.connect(_fit_views)
	_target_ring = _add_ring(Color.WHITE)
	_target_ring.visible = false
	_shield_ring = _add_ring(SHIELD_COLOR)
	_shield_ring.scale = Vector3(SHIELD_RING_SCALE, 1.0, SHIELD_RING_SCALE)
	_shield_ring.visible = false
	_camera = DuelCamera.new()
	_camera.shake_share = _shake_share
	_camera.name = "Camera"
	_root.add_child(_camera)
	_camera.view_changed.connect(_on_view_changed)
	_camera.cut.connect(camera_cut.emit)
	_camera.setup(_numbers)
	_camera.current = true
	_refresh_pace()
	_dim_waiting(0.0)
	tamer_position_changed.emit(_tamer.home)
	_emit_anchors()
	if _numbers.entrance:
		if setup.boss_starts_down and setup.opens_on_eyes:
			_moments.enter_on_eyes(setup.last_frame)
		elif setup.boss_starts_down:
			_moments.enter_floored()
		else:
			_moments.enter()


## Da collegare al segnale skip_requested dell'interfaccia: Invio durante
## l'entrata del boss.
func on_skip_requested() -> void:
	_moments.skip()


# La camera ha cambiato angolo: si girano sprite, anelli, radura ed effetti.
func _on_view_changed(tilt: float, turn: float) -> void:
	# Con la camera che guarda in su gli sprite restano dritti in piedi.
	var upright: float = maxf(tilt, 0.0)
	_basis = CameraConfig.sprite_basis(upright, turn)
	for figure: DuelFigure in _fighters + [_tamer, _boss] + _mounds.values():
		figure.face(upright, turn)
	_sparks.face(_basis)
	_fruit_view.face(_basis)
	for ring: MeshInstance3D in _all_rings():
		_face_ring(ring)
	_place_rings()
	_scenery.face(turn)
	tilt_changed.emit(maxf(tilt, _numbers.effects_tilt_min))
	turn_changed.emit(turn)


# --- Chi ha la parola ---

## Dove ha i piedi, a riposo, il mostro fighter (-1 = il domatore). Nessuno
## cambia posto durante il duello: solo finché durano i colpi chi interviene può
## stare davanti a un altro (DuelHelpScenes), e questo è dove sta adesso.
func place_of(fighter: int) -> Vector3:
	return figure_of(fighter).home


## Il suo posto, anche se adesso è davanti a un altro.
func own_place(fighter: int) -> Vector3:
	return _places[fighter] if fighter >= 0 and fighter < _places.size() else _tamer.home


## Vero se può muoversi: non è KO né sottoterra.
func can_move(fighter: int) -> bool:
	return not _knocked_out.has(fighter) and not _mounds.has(fighter)


## Chi ha la parola: il mostro di turno o il bersaglio del boss (-1 = il
## domatore). Lo indicano il cerchio e il filo di luce.
func speaker() -> int:
	return _speaker


## La figura del mostro fighter (-1 = il domatore).
func figure_of(fighter: int) -> DuelFigure:
	return _fighters[fighter] if fighter >= 0 and fighter < _fighters.size() else _tamer


# La parola passa a who: ci vanno il cerchio e il filo, lui resta dov'è.
func _give_floor(who: int) -> void:
	_speaker = who if who < _fighters.size() else TAMER
	_front.point_at(place_of(_speaker))
	if _boss != null:
		_boss.watch(figure_of(_speaker))


## L'inquadratura shot portata alle spalle di who, col boss davanti a lui: nei
## dati guarda il primo posto.
func shot_on(shot: DuelShot, who: int) -> DuelShot:
	if who == TAMER and _captive.is_on():
		return _captive.order_view()
	return _numbers.follow(shot, place_of(who), figure_of(who).side)


# --- La camera mentre si sceglie (docs/PIANO_ORDINI_DOMATORE.md, sezione 3) ---

## Da collegare al segnale overview_changed dell'interfaccia: si guardano tutti
## per scegliere chi agisce (on), o si è addosso a uno per scegliere cosa fa.
func on_overview_changed(on: bool) -> void:
	if on == _overview:
		return
	_overview = on
	if not _view_of.is_empty() and _camera != null and _camera.aim() == _choice_view:
		_frame_choice()


## Da collegare al segnale choice_aims_offered del duello: a chi serve ogni voce.
func on_choice_aims_offered(aims: PackedInt32Array) -> void:
	_aims = aims
	_row = -1


## Da collegare al segnale row_watched dell'interfaccia: il cursore è su questa voce.
func on_row_watched(row: int) -> void:
	_row = row
	if not _overview and not _helping and not _view_of.is_empty() and _camera.aim() == _choice_view:
		_frame_choice()


## Chi si guarda da vicino con la voce di adesso: chi agisce se va sul boss o se
## il bersaglio si sceglie dopo, il compagno a cui serve, o tutti.
func watched() -> int:
	if _helping or _row < 0 or _row >= _aims.size() or _aims[_row] == DuelSystem.AIM_BOSS:
		return _speaker
	return EVERYONE if _aims[_row] == DuelSystem.AIM_SQUAD else _aims[_row] - 1


# Da dove si guarda il domatore che dà un ordine.
func _order_view() -> DuelShot:
	return _captive.choice_view() if _captive.is_on() else _numbers.order_shot


# Porta la camera dove serve per scegliere, se non c'è già.
func _frame_choice() -> void:
	var near: bool = not _overview or _helping
	var who: int = watched() if near else _speaker
	# Il domatore si sceglie con tutti in vista: se l'ordine serve a un mostro ci
	# si sporge verso di lui, nessuno sparisce.
	var with_all: bool = who == TAMER or (_speaker == TAMER and not _helping)
	var goal: Array = [near and who != EVERYONE and (who == TAMER or not with_all), who]
	if goal == _view_of and _camera.aim() == _choice_view:
		return
	var was_near: bool = not _view_of.is_empty() and _view_of[0]
	var seconds: float = _numbers.choice_seconds
	if goal[0]:
		_choice_view = _order_view() if who == TAMER else _alarm.view_of(who) if _helping and _alarm.phase() != DuelAlarm.Phase.NONE else shot_on(_numbers.choice_shot, who)
		if was_near:
			seconds = _numbers.swap_seconds
	else:
		_choice_view = _numbers.leaning(place_of(who) if who != EVERYONE else _numbers.wide_shot.look_at)
		if not was_near and not _view_of.is_empty():
			seconds = _numbers.lean_seconds
	_choice_view = roomy(_choice_view)
	_view_of = goal
	var sway: float = 1.0
	if _numbers.flow != null and not goal[0]:
		sway = _numbers.flow.general_sway
		seconds = _unless_far(_choice_view, seconds)
	_camera.go(_choice_view, seconds, sway)
	var hides: bool = goal[0] and not with_all
	if _numbers.flow != null and not hides and seconds > 0.0 and not _aside.is_empty():
		# Tornando indietro passerebbe in mezzo a chi ricompare: compaiono quando li ha superati.
		later(seconds * 0.55, func() -> void:
			if goal == _view_of and _camera.aim() == _choice_view:
				_show_only(EVERYONE, _numbers.show_seconds))
	else:
		_show_only(who if hides else EVERYONE, _numbers.hide_seconds if hides else _numbers.show_seconds)
	_front.light(element_color(_speaker), 1.0, 0.0 if goal[0] else _numbers.thread_dim)
	_emit_anchors()


## Chi si vede (EVERYONE = tutti): gli altri spariscono in dissolvenza, con ombra,
## anelli e mucchietti di terra. Il boss si vede sempre.
func _show_only(who: int, seconds: float, aside: Array[int] = []) -> void:
	_alone = who
	_aside = aside
	for i: int in range(TAMER, _fighters.size()):
		figure_of(i).appear(is_seen(i), seconds)
		if _mounds.has(i):
			(_mounds[i] as DuelFigure).appear(is_seen(i), seconds)
	_show_rings()
	_threat_seen = Vector2.INF


## Una scena in cui cerchio e filo a terra non servono; il boss guarda solo who.
func clear_ground(who: int) -> void:
	_front.light(_numbers.threat_color, 0.0, 0.0)
	_boss.watch(figure_of(who))


## Si vede solo who (EVERYONE = tutti).
func only(who: int, seconds: float) -> void:
	_show_only(who, seconds)


## Il domatore non si vede per tanti secondi: la camera gli passa attraverso.
func hide_tamer(seconds: float) -> void:
	_show_only(EVERYONE, _numbers.hide_seconds, [TAMER] as Array[int])
	later(seconds, func() -> void:
		if _alone == EVERYONE and _aside == ([TAMER] as Array[int]):
			_show_only(EVERYONE, _numbers.show_seconds))


## Vero se il mostro (-1 = il domatore) adesso si vede.
func is_seen(who: int) -> bool:
	if who == TAMER and _captive.is_on():
		return true
	if _leash.is_on() and who == _leash.who():
		return true
	return (_alone == EVERYONE or _alone == who) and not _aside.has(who)


# Chi, in quest'inquadratura, starebbe fra la camera e star, davanti agli occhi
# del boss, o sulla strada fra lui e star (dove passano i colpi).
func _in_the_way(shot: DuelShot, star: int, partner: int = EVERYONE) -> Array[int]:
	var out: Array[int] = []
	if star == EVERYONE:
		return out
	var boss: Rect2 = shot.seen(_alarm.place(), _boss.side, 0.84)
	var eyes: Rect2 = _boss.eyes_zone(boss)
	for i: int in range(TAMER, _fighters.size()):
		var body: Rect2 = seen_in(shot, i)
		if i == star or i == partner or not body.has_area() or (i == TAMER and _captive.is_on()):
			continue
		var nearer: bool = shot.depth_of(place_of(i)) < maxf(shot.depth_of(place_of(star)), _numbers.too_near)
		var lane: Vector3 = Geometry3D.get_closest_point_to_segment(place_of(i), place_of(star), _numbers.boss_at)
		if nearer or body.intersects(eyes) or lane.distance_to(place_of(i)) < _numbers.lane + _boss.body().lane_more:
			out.append(i)
	return out


# Il corpo di una figura in un'inquadratura; il domatore è più stretto del suo disegno.
func seen_in(shot: DuelShot, who: int) -> Rect2:
	return shot.seen(place_of(who), figure_of(who).side, 0.42 if who == TAMER else 0.84)


# Gli anelli degli scudi, solo attorno a chi si vede.
func _show_rings() -> void:
	_shield_ring.visible = (_shield or _barrier) and is_seen(TAMER)
	for fighter: int in _monster_shields:
		(_monster_shields[fighter] as MeshInstance3D).visible = is_seen(fighter)


# Chi non ha la parola è più scuro.
func _dim_waiting(seconds: float) -> void:
	for i: int in _fighters.size():
		if not _knocked_out.has(i):
			_fighters[i].set_tint(_tint_of(i), seconds)


func _tint_of(fighter: int) -> Color:
	return Color.WHITE if fighter == _speaker or (_helping and fighter == _target) else _numbers.waiting_tint


func element_color(fighter: int) -> Color:
	var type: TypeData = _setup.fighters[fighter].monster.primary_type if fighter >= 0 and fighter < _setup.fighters.size() else null
	return type.color if type != null else Color.WHITE


# --- Il turno del giocatore ---

func on_choices_offered(fighter: int, _names: PackedStringArray, _elements: Array[TypeData], _costs: PackedFloat32Array, _damages: PackedInt32Array, _matchups: PackedInt32Array, _affordable: PackedByteArray, _reactions: PackedStringArray, _notes: PackedStringArray) -> void:
	_acts.rest()
	# Il duello non ha aspettato l'entrata: finisce qui.
	_moments.skip()
	_give_floor(fighter)
	_tamer.rest()
	_frame_choice()
	_moods.gather()
	_dim_waiting(_numbers.dim_seconds)
	_front.light(element_color(fighter), 1.0, 0.0 if _view_of[0] else _numbers.thread_dim)


## Da collegare al segnale orders_offered del duello: tocca al domatore, e la
## camera va addosso a lui come a un mostro.
func on_orders_offered(_rows: Array[DuelOrders.Row]) -> void:
	_acts.rest()
	_moments.skip()
	_give_floor(TAMER)
	_tamer.rest()
	_frame_choice()
	_moods.gather()
	_dim_waiting(_numbers.dim_seconds)
	_front.light(ORDER_COLOR, 1.0, 0.0)


## Da collegare al segnale order_given del duello: la scena dell'ordine
## (DuelOrderScenes). L'All-Out ha la sua, che parte da all_out_incoming.
func on_order_given(order: DuelOrderData, target: int, element: TypeData) -> void:
	_rescued = target - 1 if order.kind == DuelOrderData.Kind.RESCUE else EVERYONE
	_front.light(ORDER_COLOR, 1.0, 0.0)
	_order_scenes.play(order, target, element, _last_actor, _can_act)


## Da collegare al segnale swap_incoming del duello: chi entra con l'ordine che arriva
## subito dopo, e al posto di chi.
func on_swap_incoming(slot: int, comer: DuelFighter, stage: int) -> void:
	_order_scenes.expect(slot, comer, stage)


## Da collegare al segnale swap_played del duello: chi ha agito esce da solo (Hit and Run).
func on_swap_played() -> void:
	_order_scenes.slip_out()


## Da collegare al segnale fighter_swapped del duello: il cambio è fatto. Se la scena non
## l'ha già mostrato (le prove senza scena), la figura cambia adesso.
func on_fighter_swapped(slot: int, comer: DuelFighter, stage: int) -> void:
	if slot < 0 or slot >= _fighters.size():
		return
	_order_scenes.arrive()
	_stages[slot] = stage
	_moods.please(slot, false)
	figure_of(slot).set_tint(_tint_of(slot), _numbers.dim_seconds)


## Il mostro slot diventa comer: disegno, ossa e misura, in piedi.
func dress_fighter(slot: int, comer: DuelFighter, stage: int) -> void:
	var data: MonsterData = comer.monster
	var figure: RigFigure = _fighters[slot] as RigFigure
	_knocked_out.erase(slot)
	figure.stand_again()
	figure.show_sprite(data.sprite_at(stage - 1), _sprite_size(data, stage - 1), not _faces_right(data, stage - 1))
	_wear(figure, data, stage - 1)
	_place_rings()


# Tiene in memoria gli scheletri che questo mostro può usare nel duello.
func _keep_bones(fighter: DuelFighter) -> void:
	_spare_bones.append(fighter.monster.rig_at(fighter.stage - 1))
	if fighter.monster.rescue_from_stage > 0:
		_spare_bones.append(fighter.monster.rig_at(0))


## Da collegare al segnale who_can_act_changed del duello.
func on_who_can_act_changed(can_act: PackedByteArray, _current: int) -> void:
	_can_act.clear()
	for i: int in mini(can_act.size(), _fighters.size()):
		if can_act[i] == 1:
			_can_act.append(i)


## Da collegare al segnale choice_boosts_offered del duello: quali voci usano
## l'ordine attivo.
func on_choice_boosts_offered(texts: PackedStringArray) -> void:
	_boosts = texts


## Da collegare al segnale choice_marks_offered del duello: quali voci chiudono.
func on_choice_marks_offered(_roles: PackedInt32Array, closes: PackedByteArray) -> void:
	_closes = closes


## Da collegare al segnale support_aimed del duello: su chi va scudo, cura o
## protezione (0 = il domatore, i+1 = il mostro i). Arriva prima della conferma.
func on_support_aimed(target: int) -> void:
	_acts.aim_support(target - 1)


## Da collegare al segnale base_look_told del duello: come i frutti cambiano il suo attacco base.
func on_base_look_told(_fighter: int, look: FruitRecipe) -> void:
	_acts.dress_base(look)


## Da collegare al segnale action_confirmed del duello: il domatore dà
## l'ordine, il mostro si carica e la sua coreografia parte.
func on_action_confirmed(fighter: int, choice: int, element: TypeData, _hits_boss: bool) -> void:
	_tamer.order()
	var color: Color = element.color if element != null else element_color(fighter)
	_front.light(color, 1.0, _numbers.thread_bright)
	if fighter >= 0 and fighter < _fighters.size():
		_acts.begin(fighter, choice, color, choice < _closes.size() and _closes[choice] == 1 and not DuelMoveData.strikes_later(move_of(fighter, choice)))
		if choice < _boosts.size() and not _boosts[choice].is_empty():
			_order_scenes.spent(fighter)
	_last_actor = fighter
	# Se la mossa si ripete da sola, il taglio non torna.
	_closes.clear()
	# Un elenco nuovo: quello arrivato è lo stesso della schermata.
	_boosts = PackedStringArray()


## Il colpo è arrivato: i numeri nascono adesso.
func on_action_resolved(fighter: int, choice: int, element: TypeData, damage: int, matchup: int) -> void:
	_acts.land(fighter, choice, element.color if element != null else element_color(fighter), true, matchup)
	if matchup > 0:
		_moods.please(fighter, false)
	# Un colpo disegnato per il duello ha già il suo lampo: niente stellina ai
	# piedi del boss.
	if not _acts.drew_hit():
		_show_hit(element, damage, matchup)


## Una mossa senza colpo è arrivata su chi la riceve.
func on_support_resolved(fighter: int, choice: int, _family: int) -> void:
	var move: TechniqueData = move_of(fighter, choice)
	_acts.land(fighter, choice, move.type.color if move != null and move.type != null else element_color(fighter), false, 0)


## Da collegare al segnale counter_incoming del duello: il mostro parte.
func on_counter_incoming(fighter: int, element: TypeData) -> void:
	_moments.counter(fighter, element.color if element != null else element_color(fighter))


## Il contrattacco è arrivato: i numeri nascono adesso.
func on_counter_resolved(fighter: int, element: TypeData, damage: int, matchup: int) -> void:
	hurt_boss_view(element.color if element != null else element_color(fighter), true)
	freeze(_numbers.hit_stop_seconds)
	quake(_numbers.good_shake)
	_show_hit(element, damage, matchup)
	occupy(_numbers.base_seconds)


## Da collegare al segnale all_out_incoming del duello: tutta la squadra parte.
func on_all_out_incoming() -> void:
	_tamer.order()
	_front.light(PARRY_COLOR, 1.0, _numbers.thread_bright)
	_moments.all_out()


## L'All-Out è arrivato: i numeri nascono adesso.
func on_all_out_resolved(_damage: int) -> void:
	_moments.all_out_landed()


## Chi è sottoterra esce (out) per un momento di tutta la squadra, o ci torna.
func surface(out: bool) -> void:
	for fighter: int in _mounds:
		_fighters[fighter].dig(not out)
		(_mounds[fighter] as DuelFigure).visible = not out
		if out:
			_burst(_places[fighter], EARTH_COLOR, 1.0, 0.0)


## Scatta sul boss senza carica (All-Out). Chi è KO resta steso.
func dash_in(fighter: int) -> void:
	if fighter < _fighters.size() and not _knocked_out.has(fighter):
		_fighters[fighter].strike(reach_of(fighter), 0.0, _numbers.quick_dash, _numbers.back_seconds)


# --- Gli attrezzi delle coreografie (DuelActs) ---

func numbers() -> DuelStageConfig:
	return _numbers


func sparks() -> DuelSparks:
	return _sparks


## Il colore del primo elemento del boss.
func element_color_of_boss() -> Color:
	return ElectricUi.vivid(_boss_data.types[0].color) if not _boss_data.types.is_empty() else SHIELD_COLOR


func moods() -> DuelMoods:
	return _moods


func quiet_views() -> DuelQuietViews:
	return _quiet_views


## Quanti mostri sono in campo, in piedi o a terra.
func fighter_count() -> int:
	return _fighters.size()


## Come la camera riprende i colpi del boss.
func blow_scenes() -> DuelBlowViews:
	return _blow_scenes


func captive() -> DuelCaptive:
	return _captive


## Il domatore è in un altro posto: filo, anelli, effetti e scritte con lui.
func tamer_moved() -> void:
	_front.start_from(_tamer.home)
	_aim.start_from(_tamer.home)
	tamer_position_changed.emit(_tamer.home)
	_place_rings()
	_emit_anchors()


func leash() -> DuelLeash:
	return _leash


## La sciarpa che il domatore ha addosso, e un'altra qualunque con cui confrontarla (LeashCloth.dye).
func scarf_of_tamer() -> Array[Texture2D]:
	var wardrobe: GearWardrobeData = _tamer.model().wardrobe
	var worn: Texture2D = _setup.tamer_look.scarf(_setup.tamer_class, wardrobe) if _setup.tamer_look != null else wardrobe.scarves[0]
	return [worn, wardrobe.scarves[1] if worn == wardrobe.scarves[0] else wardrobe.scarves[0]]


## Dove passa un cappio nel disegno del mostro fighter (NeckMap).
func neck_of(fighter: int) -> Vector4:
	return NECKS.neck_of(_setup.fighters[fighter].monster.sprite_at(_stages[fighter] - 1))


## Chi prende i colpi si sta spostando: le scritte su di lui lo seguono.
func follow_target() -> void:
	_emit_target_anchor()


## Il cerchio a terra sotto a chi prende i colpi va dov'è lui adesso.
func circle_follows(at: Vector3) -> void:
	_front.point_at(at)


func alarm() -> DuelAlarm:
	return _alarm


## Dove sta il boss, o dove sta per essere: il suo posto, ma quando attacca si fa avanti.
func boss_place() -> Vector3:
	return _alarm.place()


## La regola del boss lo tiene piantato a terra.
func is_planted() -> bool:
	return _planted


## Vero se il giocatore sta scegliendo (anche chi interviene) e la scena è libera.
func is_choosing() -> bool:
	return not _view_of.is_empty() and _busy_left <= 0.0 and _camera.aim() == _choice_view and not _camera.is_held()


## Chi ha nel mirino il boss adesso (TAMER = il domatore, EVERYONE = nessuno).
func aimed_at() -> int:
	if _helping:
		return EVERYONE if _dark else _target
	return _threat - 1 if _threat >= 0 else EVERYONE


func is_enraged() -> bool:
	return _enraged


## La luce degli occhi del boss quando non minaccia: di più se è pronto a colpire.
func resting_eyes() -> float:
	return _numbers.prepare_eyes if _helping else 1.0


func moments() -> DuelMoments:
	return _moments


## Il muso del mostro fighter, per il taglio a tutto schermo.
func face_of(fighter: int) -> Dictionary:
	var data: MonsterData = _setup.fighters[fighter].monster
	var level: int = _stages[fighter] - 1
	var texture: Texture2D = data.sprite_at(level)
	var mirrored: bool = not _faces_right(data, level)
	return {"face": texture, "mirrored": mirrored, "eyes": corruption.eyes_middle(texture, mirrored) if corruption != null else CorruptionConfig.NO_EYES, "color": element_color(fighter)}


func name_of(fighter: int) -> String:
	return _setup.fighters[fighter].monster.name_at(_stages[fighter] - 1)


## Per quanto è ancora occupata la scena.
func busy_for() -> float:
	return _busy_left


func camera() -> DuelCamera:
	return _camera


func fruit_view() -> DuelFruitView:
	return _fruit_view


## Il disegno del mostro allo stadio di adesso, e se va specchiato: {face, mirrored}.
func picture_of(fighter: int) -> Dictionary:
	var data: MonsterData = _setup.fighters[fighter].monster
	return {"face": data.sprite_at(_stages[fighter] - 1), "mirrored": not _faces_right(data, _stages[fighter] - 1)}


func boss_figure() -> DuelBoss:
	return _boss


func boss_name() -> String:
	return _boss_data.title()


## Dove sono gli occhi del boss: vedi DuelBoss.
func eyes_point() -> Vector3:
	return _boss.eyes_point()


func eyes_boxes() -> Array[Rect2]:
	return _boss.eyes_boxes()


func eyes_seen(shot: DuelShot, feet: Vector3, degrees: float) -> Rect2:
	return _boss.eyes_seen(shot, feet, degrees, get_viewport().get_visible_rect().size)


## La stessa inquadratura, ma con posto per la testa di un boss molto più alto degli altri: la camera guarda più
## in su e si allarga. Per gli altri, o se lui non c'entra, è quella di prima.
func roomy(shot: DuelShot) -> DuelShot:
	var top: Vector2 = _boss.crown()
	if top.x <= 0.0:
		return shot
	var place: Vector3 = _alarm.place()
	var way: Vector3 = shot.eye() - place
	way.y = 0.0
	var head: Vector3 = place + Vector3.UP * top.x + way.normalized() * top.y
	var seen: Vector2 = _boss.seen_at(shot, head, get_viewport().get_visible_rect().size)
	if seen == Vector2.INF or seen.x < 0.0 or seen.x > 1.0 or seen.y >= _numbers.tall_top:
		return shot
	var out: DuelShot = shot.duplicate() as DuelShot
	out.source = shot.origin()
	for k: int in range(1, ROOM_STEPS + 1):
		var share: float = float(k) / ROOM_STEPS
		out.tilt = shot.tilt - _numbers.tall_tilt_most * share
		out.fov = shot.fov + _numbers.tall_lens_most * share
		if _boss.seen_at(out, head, get_viewport().get_visible_rect().size).y >= _numbers.tall_top:
			break
	return out


## Quanto è largo lo schermo rispetto a quanto è alto.
func screen_shape() -> float:
	return get_viewport().get_visible_rect().size.aspect()


## Le cose rimandate non si fanno più.
func drop_plans() -> void:
	_later.clear()


## La scena finisce fra seconds secondi, anche se aveva detto di più.
func free_in(seconds: float) -> void:
	_busy_left = seconds
	scene_busy_changed.emit(true, seconds)


## La mossa della voce choice (null = l'attacco base).
func move_of(fighter: int, choice: int) -> TechniqueData:
	if _setup == null or fighter < 0 or fighter >= _setup.fighters.size() or choice <= 0 or choice > _setup.fighters[fighter].moves.size():
		return null
	return _setup.fighters[fighter].moves[choice - 1]


## Com'è fatto l'attacco base del mostro (null = non ha un colpo disegnato).
func base_shot_of(fighter: int) -> BaseShotData:
	if not _numbers.base_hits or _setup == null or fighter < 0 or fighter >= _setup.fighters.size():
		return null
	return _setup.fighters[fighter].monster.base_shot


## Il domatore e i mostri in piedi.
func standing() -> PackedInt32Array:
	var all: PackedInt32Array = PackedInt32Array([TAMER])
	for i: int in _fighters.size():
		if not _knocked_out.has(i):
			all.append(i)
	return all


## La camera va su un'inquadratura di una scena: tornano tutti, e l'interfaccia sa
## dove saranno le figure. star è il protagonista: chi starebbe davanti a lui o
## agli occhi del boss si fa da parte, cioè non si vede (EVERYONE = nessuno in
## particolare, si vedono tutti). partner = chi è in scena con lui, e resta.
func look(shot: DuelShot, seconds: float, star: int = EVERYONE, partner: int = EVERYONE) -> void:
	shot = roomy(shot)
	_view_of = []
	_show_only(EVERYONE, _numbers.show_seconds, _in_the_way(shot, star, partner))
	_camera.go(shot, seconds)
	_emit_anchors()


## Un movimento solo che passa da queste inquadrature (DuelCamera.travel). as_is = sono già pensate per l'altezza del boss.
func travel(shots: Array[DuelShot], times: PackedFloat32Array, star: int = EVERYONE, partner: int = EVERYONE, as_is: bool = false) -> void:
	_view_of = []
	if not as_is:
		var with_room: Array[DuelShot] = []
		for shot: DuelShot in shots:
			with_room.append(roomy(shot))
		shots = with_room
	var aside: Array[int] = []
	for shot: DuelShot in shots:
		for who: int in _in_the_way(shot, star, partner):
			if not aside.has(who):
				aside.append(who)
	_show_only(EVERYONE, _numbers.show_seconds, aside)
	_camera.travel(shots, times)
	_emit_anchors()


## Per tanti secondi non si vede chi starebbe fra la camera e who in quest'inquadratura,
## o sulla strada che la camera fa per andare dove sta andando: poi ricompare.
func clear_way(shot: DuelShot, who: int, seconds: float) -> void:
	var goal: DuelShot = _camera.aim()
	var aside: Array[int] = _in_the_way(shot, who)
	for i: int in range(TAMER, _fighters.size()):
		var body: Vector3 = place_of(i) + Vector3.UP * figure_of(i).side * 0.5
		if i != who and not aside.has(i) and Geometry3D.get_closest_point_to_segment(body, shot.eye(), goal.eye()).distance_to(body) < _numbers.too_near * 0.5:
			aside.append(i)
	_show_only(EVERYONE, _numbers.hide_seconds, aside)
	later(seconds, func() -> void:
		if _camera.aim() == goal:
			_show_only(EVERYONE, _numbers.show_seconds))


# Quanto ci mette la camera ad andarci se non c'è nessuno da seguire: niente (uno
# stacco) se la strada è lunga.
func _unless_far(shot: DuelShot, seconds: float) -> float:
	var far: bool = _numbers.flow != null and _camera.position.distance_to(shot.eye()) > _numbers.flow.cut_distance
	return 0.0 if far else seconds


## Cerchio e filo di luce passano a who, di questo colore.
func light_floor(who: int, color: Color) -> void:
	_give_floor(who)
	_front.light(color, 1.0, _numbers.thread_bright)


## Il cielo rosso quanto amount, in seconds secondi.
func redden(amount: float, seconds: float) -> void:
	_scenery.set_rage(amount, seconds)


## Il domatore ordina.
func order() -> void:
	_tamer.order()


## Il domatore ha vinto.
func tamer_wins() -> void:
	_tamer.win()


## Il domatore abbassa la mano.
func rest_tamer() -> void:
	_tamer.rest()


func is_buried(fighter: int) -> bool:
	return _mounds.has(fighter)


## Una scossa della camera (forza generale in shake_strength).
func quake(amount: float) -> void:
	_camera.shake(amount)


## Il fermo d'impatto: figure ed effetti quasi fermi per seconds secondi.
func freeze(seconds: float) -> void:
	if seconds <= 0.0:
		return
	_frozen_left = maxf(_frozen_left, seconds)
	_refresh_pace()


## Il rallentatore: tutta la scena va piano per seconds secondi del suo
## orologio, che non rallenta (così una scena dura quanto ha detto). Mai coi
## colpi del boss in arrivo.
func slow(seconds: float) -> void:
	if _camera.is_held() or seconds <= 0.0:
		return
	_slow_left = maxf(_slow_left, seconds)
	_refresh_pace()


## Un lampo su tutto lo schermo, se da quello di prima è passato abbastanza.
func flash_screen(color: Color) -> void:
	if _numbers.flash_strength > 0.0 and _may_flash():
		screen_flashed.emit(Color(color, _numbers.flash_strength))


# Un lampo grande adesso si può (due nello stesso istante sono uno solo).
func _may_flash() -> bool:
	if _anim_time != _last_flash and _anim_time - _last_flash < _numbers.flash_gap:
		return false
	_last_flash = _anim_time
	return true


## La polvere di chi parte di corsa o cade a terra.
func kick_ground(at: Vector3) -> void:
	ground_kicked.emit(Vector2(at.x, at.z))


## Il boss sente il colpo: lampo, contraccolpo, stella d'impatto; col fendente
## se chi colpisce gli è addosso.
func hurt_boss_view(color: Color, close: bool, delay: float = 0.0, bright: bool = true) -> void:
	if bright and _may_flash():
		_boss.flash(delay)
	_boss.shake(_numbers.boss_shake, delay)
	_boss.recoil(_numbers.line() * _numbers.recoil_distance * _numbers.boss_recoil, delay)
	_sparks.flash(DuelSparks.Kind.STAR, hit_point(), color, _numbers.star_size, 0.28, delay)
	if close:
		_sparks.flash(DuelSparks.Kind.SLASH, hit_point(), color, _numbers.star_size * 1.15, 0.24, delay)


## Fin dove corre il mostro fighter: davanti al boss, un po' dalla sua parte.
func reach_of(fighter: int) -> Vector3:
	var line: Vector3 = _numbers.line()
	var aside: Vector3 = _places[fighter] - _numbers.tamer_at
	aside = (aside - line * aside.dot(line)) * _numbers.reach_spread
	return _numbers.boss_at - line * _numbers.reach_before_boss + aside


## Dove arrivano i colpi: sul boss, un passo davanti a lui.
func hit_point() -> Vector3:
	return _boss.middle() - _numbers.line() * _numbers.hit_before_boss


## Dove una mossa mette quello che lascia a terra: davanti al boss, o davanti
## alla squadra per le barriere.
func spot_of(fighter: int, choice: int) -> Vector3:
	var move: TechniqueData = move_of(fighter, choice)
	if move != null and move.gesture == TechniqueData.Gesture.BARRIER:
		return _numbers.tamer_at + _numbers.line() * _numbers.barrier_step
	return hit_ground()


## Il punto a terra sotto i colpi.
func hit_ground() -> Vector3:
	return _alarm.place() - _numbers.line() * _numbers.hit_before_boss


## Contro i suoi occhi mentre è a terra.
func look_in_eyes(seconds: float) -> void:
	var shot: DuelShot = _numbers.downed_eyes_shot.duplicate() as DuelShot
	shot.look_at = _boss.eyes_point() + _numbers.downed_eyes_shot.look_at
	_camera.go(shot, seconds, 1.0)


## Ci resta agganciata finché non si dice di no.
func follow_eyes(on: bool) -> void:
	_follows_eyes = on


## Entra a terra, a questo secondo dello scatto con cui ha rialzato il volto.
func boss_wakes(from: float) -> void:
	_boss.wakes_from = from
	_boss.go_down(true, true)
	_boss.pose()


## L'inquadratura del boss a terra e dell'All-Out: più larga se sono in quattro.
func look_close(seconds: float) -> void:
	look(with_face(_numbers.crowd_shot if _fighters.size() > 3 else _numbers.close_shot, true), seconds)


## La stessa inquadratura, guardata un po' più dal basso se la testa del boss in piedi uscirebbe in alto.
## bands = ci sono le bande nere.
func with_face(shot: DuelShot, bands: bool = false) -> DuelShot:
	if _numbers.flow == null or _boss.model().is_down():
		return shot
	var out: DuelShot = shot
	var top: float = _numbers.flow.face_top + (_numbers.flow.face_bands if bands else 0.0)
	var most: float = _numbers.flow.face_tilt + _boss.body().face_tilt_more
	for lower: int in ceili(most) + 1:
		if lower > 0:
			out = shot.duplicate() as DuelShot
			out.source = shot.origin()
			out.tilt -= minf(lower, most)
		if eyes_seen(out, boss_place(), 0.0).position.y >= top:
			break
	return out


## La reazione: due onde coi colori dei suoi elementi, e la mossa è buona.
func on_reaction_triggered(reaction: ReactionData, _damage: int, _effect: int) -> void:
	var first: Color = reaction.element_a.color if reaction.element_a != null else Color.WHITE
	var second: Color = reaction.element_b.color if reaction.element_b != null else Color.WHITE
	_sparks.flash(DuelSparks.Kind.RING, hit_point(), first, _numbers.star_size * 1.8, 0.45, 0.08)
	_sparks.flash(DuelSparks.Kind.RING, hit_point(), second, _numbers.star_size * 1.3, 0.45, 0.16)
	_acts.make_good(first)


# Il boss va a terra (sdraiato e schiacciato) o si rialza.
func on_boss_downed(down: bool) -> void:
	_moods.boss_down(down)
	if down:
		_loaded = false
		_boss.charge(_charged)
	if _planted:
		_planted = false
	# Entra già a terra: ci sta da subito, senza la scena della caduta.
	var enters: bool = down and _moments.is_entering()
	var waits: float = _boss.go_down(down, enters)
	if waits > 0.0:
		occupy(waits)
	if down and not enters:
		_moments.downed()


## Da collegare al segnale move_closed del duello: la mossa incassa, il colpo
## si sente di più (se è un colpo: una cura che incassa non scuote il boss).
func on_move_closed(fighter: int, _choice: int, _text: String) -> void:
	_moods.please(fighter, true)
	if not _acts.strikes():
		return
	_acts.make_good(PARRY_COLOR)
	_moments.close(PARRY_COLOR, _acts.drew_hit())


# La Raffica: una stella in più per ogni colpo dopo il primo.
func on_flurry_resolved(hits: int, _damage_each: int) -> void:
	if _acts.drew_hit():
		return
	for k: int in range(1, hits):
		_sparks.flash(DuelSparks.Kind.STAR, around_boss(k), Color.WHITE, _numbers.star_size * 0.5, 0.2, _numbers.flurry_step * k)
		_boss.shake(_numbers.boss_shake * 0.5, _numbers.flurry_step * k)


## Da collegare al segnale boss_state_damage del duello: scariche, trappole,
## creature, colpi che tornano. Un lampo piccolo in un punto a caso del boss.
func on_boss_state_damage(kind: String, _damage: int) -> void:
	if _trap_open:
		_acts.land_trap()
		return
	if _struck_again(kind):
		return
	if kind == DuelRelics.BOLT:
		_boss.react(_numbers.reactions[DuelMoveData.Reaction.SHOCK], _numbers.line(), _numbers.again_strength, 1.0)
		return
	if kind == _answered:
		_answered = ""
		return
	if kind == _fruit_struck:
		_fruit_struck = ""
		return
	_spark_on_boss(LONE_COLORS.get(kind, SHIELD_COLOR))


## Da collegare al segnale fruits_left_changed del duello: quello che gli attacchi base coi frutti
## hanno lasciato sul campo.
func on_fruits_left_changed(left: Array[DuelFruits.Mark]) -> void:
	_fruit_view.on_left_changed(left)


## Da collegare al segnale fruit_incoming del duello: stanno per colpire da sole.
func on_fruit_incoming(marks: Array[DuelFruits.Mark]) -> void:
	occupy(_fruit_view.incoming(marks))


## Da collegare al segnale fruit_struck del duello: il suo scoppio al posto del lampo.
func on_fruit_struck(mark: DuelFruits.Mark) -> void:
	_fruit_struck = mark.fruit.display_name
	_fruit_view.struck(mark)
	if mark.fruit.duel == FruitData.Duel.RETURN:
		# Lo prende alle spalle.
		_boss.react(_numbers.reactions[DuelMoveData.Reaction.PUSH], -_numbers.line(), _numbers.again_strength, 1.0)
	else:
		_boss.shake(_numbers.boss_shake * 0.4, 0.0)


## Da collegare al segnale move_struck del duello: un colpo che torna senza danno,
## oppure una mossa che risponde in mezzo all'attacco del boss. Qui la scena non
## si occupa e la camera non trema: gli anelli stanno correndo.
func on_move_struck(move: TechniqueData) -> void:
	if _struck_again(move.display_name):
		return
	var data: DuelMoveData = DuelStageConfig.duel_of(move)
	if data != null and data.trigger_sheet != null:
		# Buca: Spallata ce l'ha spinto dentro prima del suo turno.
		show_trap(data.trigger_sheet, 0.0, move.type.color)
		later(_numbers.sheet_leads.get(data.trigger_sheet, 0.0), func() -> void:
			_boss.react(_numbers.reactions[DuelMoveData.Reaction.TRIP], _numbers.line(), 1.0, 1.0))
		return
	if data == null or data.answer_sheet == null:
		return
	_answered = move.display_name
	show_hit(data.answer_sheet, move.type.color)
	_boss.react(_numbers.reactions[data.reaction], _numbers.line(), _numbers.again_strength, 1.0)


## Da collegare al segnale reaction_worked del duello: il disegno della reazione, subito dopo
## quello della mossa che l'ha fatta scattare; quando colpisce ancora, da solo.
func on_reaction_worked(data: DuelReactionData, _text: String, again: bool) -> void:
	if again:
		_answered = data.reaction.display_name
		show_hit(data.again(), data.element.color)
		_boss.react(_numbers.reactions[DuelMoveData.Reaction.SHOCK], _numbers.line(), _numbers.again_strength, 1.0)
		return
	later(_numbers.reaction_after, show_hit.bind(data.sheet, data.element.color))
	occupy(_numbers.reaction_after + _numbers.reaction_seconds)


# Vero se il danno è di una mossa che si è appena rivista: il boss incassa come
# al lancio, senza il lampo piccolo.
func _struck_again(kind: String) -> bool:
	for title: String in _strikes_again:
		if kind.begins_with(title):
			if not _wounds:
				react_boss(_strikes_again[title], _numbers.again_strength)
			occupy(_numbers.again_after)
			_strikes_again.erase(title)
			return true
	return false


## Da collegare al segnale linger_ticked del duello.
func on_linger_ticked(_damage: int, element: TypeData, move: TechniqueData = null) -> void:
	if move != null and _struck_again(move.display_name):
		return
	_spark_on_boss(element.color if element != null else SHIELD_COLOR)


## Da collegare al segnale burn_ticked del duello.
func on_burn_ticked(_damage: int) -> void:
	_spark_on_boss(TAKEN_COLOR)


## Da collegare al segnale lone_moment_started del duello: gli effetti che
## partono da soli arrivano adesso, tutti insieme; un momento breve.
func on_lone_moment_started() -> void:
	_lone_left = _numbers.lone_seconds
	_lone_count = 0
	if _boss_turn and _quiet_views.on():
		_quiet_views.lone()
	occupy(_numbers.lone_seconds)


## Da collegare al segnale bolt_incoming del duello: il fulmine del Parafulmine.
func on_bolt_incoming(element: TypeData) -> void:
	show_hit(_numbers.bolt_sheet, element.color)
	occupy(_numbers.lead_of_sheet(_numbers.bolt_sheet))


## Da collegare al segnale burst_incoming del duello.
func on_burst_incoming(fighter: int, choice: int, element: TypeData) -> void:
	_acts.begin_burst(move_of(fighter, choice), element.color if element != null else element_color(fighter))


## Da collegare al segnale traps_incoming del duello.
func on_traps_incoming(moves: Array[TechniqueData]) -> void:
	_trap_open = _acts.begin_traps(moves)


## Da collegare al segnale trap_told del duello: una trappola che non ferisce (Buca).
func on_trap_told(_text: String) -> void:
	if _trap_open:
		_acts.land_trap()


## Da collegare al segnale strikes_incoming del duello: le mosse che hanno il
## loro disegno si rivedono addosso al boss, e i numeri arrivano al colpo. Più
## mosse insieme colpiscono nello stesso momento; due uguali si vedono una volta.
func on_strikes_incoming(moves: Array[TechniqueData], growths: PackedInt32Array) -> void:
	_wounds = false
	occupy(_show_strikes(moves, growths, _quiet_views.lone() if _quiet_views.on() and not moves.is_empty() else 0.0))


## Da collegare al segnale wounds_incoming del duello: le mosse che restano si
## rivedono nel momento in cui arriva il colpo di chi agisce. La scena è già
## occupata fino a lì.
func on_wounds_incoming(moves: Array[TechniqueData], growths: PackedInt32Array) -> void:
	_wounds = true
	_show_strikes(moves, growths, _acts.time_to_impact())


# Fa partire i disegni di queste mosse in modo che battano insieme, non prima di
# earliest secondi. Restituisce fra quanto battono.
func _show_strikes(moves: Array[TechniqueData], growths: PackedInt32Array, earliest: float) -> float:
	_strikes_again.clear()
	var shown: Dictionary[int, float] = {}
	var bite: float = earliest
	for k: int in moves.size():
		var sheet: VfxSheet = DuelStageConfig.again_sheet_of(moves[k])
		if sheet == null or _strikes_again.has(moves[k].display_name):
			continue
		_strikes_again[moves[k].display_name] = DuelStageConfig.duel_of(moves[k])
		shown[k] = _numbers.lead_of_sheet(sheet)
		bite = maxf(bite, shown[k])
	# Le aree che restano si dividono il posto; creature e colpi che tornano no.
	var areas: Array[int] = shown.keys().filter(func(k: int) -> bool: return DuelStageConfig.duel_of(moves[k]).effect_of(DuelMoveEffect.Kind.LINGER) != null)
	var crowd: float = maxf(pow(_numbers.again_crowd, areas.size() - 1), _numbers.again_smallest) if areas.size() > 1 else 1.0
	for k: int in shown:
		var scaling: float = 1.0 + _numbers.again_growth * growths[k]
		var aside: float = 0.0
		if areas.size() > 1 and areas.has(k):
			scaling *= crowd
			aside = (float(areas.find(k)) / (areas.size() - 1) - 0.5) * _numbers.again_spread * _boss.side
		later(bite - shown[k], show_hit.bind(DuelStageConfig.again_sheet_of(moves[k]), moves[k].type.color, scaling, aside))
	return bite


## Dove stanno le trappole che scattano: sotto il passo del boss.
func trap_point() -> Vector3:
	return _numbers.boss_at - _numbers.line() * _numbers.trap_before_boss


## Una trappola che scatta, spostata di lato di aside (lungo lo schermo).
func show_trap(sheet: VfxSheet, aside: float, color: Color) -> void:
	var at: Vector2 = _flat(trap_point() + _basis.x * aside)
	area_shown.emit(TechniqueData.Shape.CIRCLE, at, at, _numbers.trap_size, color, TechniqueData.Vfx.AUTO, sheet)


## Il colpo disegnato per il duello, addosso al boss e in scala con lui (a terra
## è più basso, e il disegno anche); scaling lo
## allarga, aside lo sposta di lato lungo lo schermo, rise lo alza.
func show_hit(sheet: VfxSheet, color: Color, scaling: float = 1.0, aside: float = 0.0, rise: float = 0.0) -> void:
	var toward: Vector3 = Vector3(_basis.z.x, 0.0, _basis.z.z).normalized()
	var at: Vector2 = _flat(_alarm.place() + toward * _numbers.hit_ahead + _basis.x * aside)
	var low: float = lerpf(_boss.rest_squash.y, 1.0, 0.35)
	if rise != 0.0:
		hits_raised.emit(rise * low)
	area_shown.emit(TechniqueData.Shape.CIRCLE, at, at, _boss.side * _numbers.hit_size_share * scaling * low, color, TechniqueData.Vfx.AUTO, sheet)
	if rise != 0.0:
		hits_raised.emit(0.0)


## Quello che si posa ai piedi del boss e scatterà più avanti: resta dietro a chi lo posa.
func show_laid(sheet: VfxSheet, color: Color) -> void:
	var toward: Vector3 = Vector3(_basis.z.x, 0.0, _basis.z.z).normalized()
	var at: Vector2 = _flat(_alarm.place() + toward * _numbers.laid_ahead)
	area_shown.emit(TechniqueData.Shape.CIRCLE, at, at, _boss.side * _numbers.hit_size_share, color, TechniqueData.Vfx.AUTO, sheet)


## Un disegno in piedi in un punto del campo, grande size, un passo verso la camera.
func show_sheet(sheet: VfxSheet, spot: Vector3, size: float, color: Color) -> void:
	var at: Vector2 = _flat(spot + Vector3(_basis.z.x, 0.0, _basis.z.z).normalized() * size * 0.4)
	area_shown.emit(TechniqueData.Shape.CIRCLE, at, at, size, color, TechniqueData.Vfx.AUTO, sheet)


## Il disegno di un colpo del boss addosso a una figura.
func show_boss_blow(sheet: VfxSheet, figure: DuelFigure, size: float, color: Color) -> void:
	mirror_changed.emit(true)
	show_sheet(sheet, figure.home, size, color)
	mirror_changed.emit(false)


## Scudo, bolla o cura attorno a una figura (sheet null = niente).
func wear(who: int, sheet: VfxSheet, color: Color) -> void:
	if sheet != null:
		var figure: DuelFigure = figure_of(who)
		show_sheet(sheet, figure.home, figure.side * _numbers.worn_share, color)


## L'orologio della scena, per sapere se un disegno dura ancora.
func clock() -> float:
	return _anim_time


## Il boss incassa come dice la mossa, una volta per ogni colpo del disegno.
## Niente lampo bianco: coprirebbe il colpo.
func react_boss(move: DuelMoveData, strength: float) -> void:
	_react_once(move, strength, 1.0)
	for k: int in move.hit_beats.size():
		later(move.hit_beats[k], _react_once.bind(move, strength * _numbers.hit_beat_strength, -1.0 if k % 2 == 0 else 1.0))


func _react_once(move: DuelMoveData, strength: float, side_way: float) -> void:
	var how: DuelReaction = _numbers.reactions[move.reaction]
	_boss.react(how, _numbers.line(), strength, side_way if how.swings else 1.0)
	quake(_numbers.hit_quake * strength)


# Un danno senza nessuno che colpisce: un lampo sul boss, ognuno al suo posto;
# se sono tanti insieme, uno dopo l'altro.
func _spark_on_boss(color: Color) -> void:
	var delay: float = minf(_lone_count * _numbers.lone_step, _numbers.lone_seconds * 0.6) if _lone_left > 0.0 else 0.0
	_sparks.flash(DuelSparks.Kind.STAR, around_boss(_lone_count), color, _numbers.star_size * 0.6, 0.25, delay)
	_boss.shake(_numbers.boss_shake * 0.4, delay)
	_lone_count += 1


## Un punto sul boss, ogni volta da un'altra parte.
func around_boss(k: int) -> Vector3:
	var angle: float = k * 2.4 + 0.6
	return hit_point() + _basis.x * cos(angle) * _boss.side * 0.16 + _basis.y * sin(angle) * _boss.side * 0.18


# --- Il turno del boss ---

## Da collegare al segnale turn_changed del duello: la scena passa al boss.
func on_side_changed(side: DuelSystem.Side, _round: int) -> void:
	_lower_alarm()
	_first_alarm = true
	_trap_open = false
	_boss_turn = side == DuelSystem.Side.BOSS
	# Prima di metà vita il cielo è rosso solo mentre attacca, e meno.
	if not _enraged:
		_scenery.set_rage(_numbers.attack_rage if side == DuelSystem.Side.BOSS else 0.0, _numbers.rage_seconds)
	if side != DuelSystem.Side.BOSS:
		return
	_tamer.rest()
	_front.light(_numbers.threat_color, 0.35, 0.0)
	if _quiet_views.on():
		_quiet_views.pass_to_boss(_numbers.pass_seconds)
	else:
		look(_numbers.wide_shot, _numbers.pass_seconds)
	_moods.gather()
	occupy(_numbers.pass_seconds)


## Da collegare al segnale boss_enraged del duello: ruggisce, e il cielo resta rosso.
func on_boss_enraged(attacks: int) -> void:
	_enraged = true
	_scenery.set_rage(1.0, _numbers.rage_seconds)
	_moments.enraged(attacks, _setup.boss_stays_calm)


## Da collegare al segnale boss_rule_changed del duello: l'elemento della regola è addosso a lui finché vale.
func on_boss_rule_changed(_notes: PackedStringArray, element: TypeData) -> void:
	_boss.bear(element)


## Da collegare al segnale boss_rule_worked del duello: la regola del boss si vede addosso a lui.
func on_boss_rule_worked(event: int, _text: String, element: TypeData) -> void:
	var color: Color = element.color if element != null else _numbers.threat_color
	_sweeping = event == DuelBossRule.Event.SWEEPS
	match event:
		DuelBossRule.Event.FULL, DuelBossRule.Event.SWEEPS:
			_sparks.flash(DuelSparks.Kind.DRAW, _boss.middle(), color, _boss.side * 1.7, _numbers.dim_seconds)
			_boss.shake(_numbers.boss_shake, 0.0)
			_loaded = true
			_boss.charge(true)
		DuelBossRule.Event.STUCK, DuelBossRule.Event.FREED:
			_planted = event == DuelBossRule.Event.STUCK
			_settle_boss(_boss.plant(_planted))
			if _planted:
				kick_ground(_boss.home)
		DuelBossRule.Event.FAILED:
			pass
		DuelBossRule.Event.DARKENS:
			pass
		_:
			if event == DuelBossRule.Event.ASKED:
				_boss.bear(element)
				_boss.ask()
			_sparks.flash(DuelSparks.Kind.RING, _boss.sign_point(), color, _boss.side * 0.9, 0.45)


# Il boss ci mette tanto a mettersi come vuole la sua regola: lo si guarda, e il duello aspetta.
func _settle_boss(seconds: float) -> void:
	occupy(seconds)
	var road: Array[DuelShot] = _boss.body().pin_road
	if seconds <= 0.0 or road.is_empty() or _numbers.flow == null:
		return
	var times: PackedFloat32Array = PackedFloat32Array()
	var arrives: float = _numbers.flow.seconds_for(_camera.place(), road[0])
	for k: int in road.size():
		times.append(maxf(seconds * (k + 1) / road.size(), arrives + k * 0.5))
	travel(road, times, EVERYONE, EVERYONE, _boss.body().roads_as_they_are)


## Da collegare al segnale gaze_told del duello: prima che si spenga la luna guarda ognuno di loro, e su
## chi sta per colpire si ferma di più. Tutto il resto deve essere uguale per tutti.
func on_gaze_told(over: PackedInt32Array, prey: int, seconds: Vector2) -> void:
	_dark_scenes.gaze(over, prey, seconds)


## Il boss fissa who: sotto di lui si accende il cerchio rosso, e lui si ritrae. EVERYONE = nessuno.
func stare_at(who: int) -> void:
	_give_floor(TAMER if who == EVERYONE else who)
	_front.light(_numbers.threat_color, 0.0 if who == EVERYONE else 1.0, 0.0)
	if who != EVERYONE:
		_moods.flinch(who)


## Dove ha gli occhi il boss quando sta fermo al suo posto.
func rest_eyes_point() -> Vector3:
	return _boss.rest_eyes_point()


## Il boss è comparso addosso a chi colpirà, già in agguato; o è di nuovo al suo posto.
func boss_lurks() -> void:
	_boss.pose()
	_boss.lurk()


func boss_is_back() -> void:
	_boss.stand_still()
	_leash.drop()


## Un istante di nero.
func go_black(seconds: float) -> void:
	screen_blinked.emit(seconds * 0.6, seconds * 0.4, false)


## Da collegare al segnale darkness_changed del duello: finché si sceglie non si vede chi punta, e niente
## della scena lo deve dire. Quando la luce torna il bersaglio arriva con boss_target_changed.
func on_darkness_changed(on: bool, _guess: int) -> void:
	_dark = on
	if on:
		_forget_target(TAMER)
		_front.light(_numbers.threat_color, 0.0, 0.0)
	else:
		_appearing = true


## Da collegare al segnale fighter_swept del duello: l'attacco che prende tutti.
func on_fighter_swept(fighter: int, damage: int) -> void:
	var figure: DuelFigure = _fighters[fighter]
	swept_shown.emit(damage, _camera.project_at_arrival(figure.home + Vector3.UP * (figure.side * 0.6)))
	if damage <= 0:
		_burst(figure.middle(), SHIELD_COLOR, 1.2, 0.0)
		return
	figure.flash(0.0, TAKEN_COLOR)
	if _boss.hits_by_hand():
		_boss.hand_lands(figure, not _knocked_out.has(fighter))
		return
	if _boss.uses_voice():
		_boss.voice_lands(figure, not _knocked_out.has(fighter))
		return
	figure.shake(_numbers.boss_shake, 0.0)
	figure.recoil(-_numbers.line() * _numbers.recoil_distance)


## Da collegare al segnale boss_slept del duello: ciondola, e il turno passa.
func on_boss_slept() -> void:
	_moments.slept()


## Vita dei mostri (V9): da collegare al segnale boss_target_changed del duello.
## Il cerchio rosso va sotto al bersaglio, un mostro o il domatore.
func on_boss_target_changed(fighter: int) -> void:
	_forget_target(fighter)
	_give_floor(_target)
	_dim_waiting(_numbers.dim_seconds)
	_front.light(_numbers.threat_color, 1.0, 0.0)
	_moods.shrink(_target)
	_place_rings()
	_emit_target_anchor()
	if _hidden_attack != null:
		# È tornata la luce: adesso si vede con che braccio, e su chi.
		_boss.choose(_hidden_attack, place_of(_target), false)
		_hidden_attack = null


# Un attacco nuovo, su fighter: di quello di prima non resta niente.
func _forget_target(fighter: int) -> void:
	_sweeping = false
	_spread = DuelBlows.Spread.ONE
	_drawn = PackedInt32Array()
	_due = PackedInt32Array()
	_guarded = PackedByteArray()
	_light_marks()
	_trap_open = false
	_target = fighter if fighter < _fighters.size() else TAMER


## Da collegare al segnale blows_told del duello: l'attacco ne prende più d'uno, e ognuno ha il suo
## cerchio rosso a terra. Arriva di nuovo se qualcuno si mette in mezzo.
func on_blows_told(spread: int, targets: PackedInt32Array) -> void:
	_spread = spread
	_drawn = targets.duplicate()
	_due = targets.duplicate()
	if _guarded.is_empty():
		_guarding = _target
		for who: int in targets:
			_guarded.append(int(who == _target + 1))
	_light_marks()


## Vero se il colpo in corso prende tutti, domatore e mostri.
func takes_everyone() -> bool:
	return _spread == DuelBlows.Spread.ALL


# Vero se i colpi vanno su più d'uno: si guarda la squadra intera.
func _is_wide() -> bool:
	return _sweeping or _spread != DuelBlows.Spread.ONE


# Vero se chi interviene non può fermare il colpo hit: ci passa attraverso, o non lo riguarda.
func _is_open(hit: int) -> bool:
	return takes_everyone() or _help_scenes.misses() or (_spread == DuelBlows.Spread.SCATTERED and hit < _guarded.size() and _guarded[hit] == 0)


# I cerchi rossi: sotto chi deve ancora prendere un colpo.
func _light_marks() -> void:
	for k: int in _marks.size():
		var lit: bool = _due.has(k) if _spread == DuelBlows.Spread.SCATTERED else (takes_everyone() and (k == 0 or can_move(k - 1)))
		_marks[k].point_at(place_of(k - 1))
		_marks[k].light(_numbers.threat_color, 1.0 if lit else 0.0, 0.0)


## Da collegare al segnale hit_turned del duello: il colpo che arriva adesso è su target.
func on_hit_turned(target: int) -> void:
	_target = target - 1
	_place_rings()
	_emit_target_anchor()


## Da collegare al segnale boss_preparing del duello: il boss si alza e gli
## occhi si accendono, mentre la camera si sporge verso il bersaglio.
func on_boss_preparing(attack: BossAttackData, _index: int) -> void:
	_coming = attack
	if _dark:
		_hidden_attack = attack
		_boss.choose(null, Vector3.ZERO, false)
		occupy(_numbers.lights_out_seconds * 0.4)
		return
	if _is_special(attack) and _captive.is_on():
		_boss.choose(attack, place_of(TAMER), false)
		light_eyes(_numbers.prepare_eyes, _numbers.prepare_seconds * 0.6)
		_captive.squeeze()
		return
	if _leash.takes(attack) and not _is_wide():
		light_eyes(_numbers.prepare_eyes, _numbers.prepare_seconds * 0.6)
		_leash.take(_target)
		_boss.choose(attack, place_of(_target), false)
		return
	var view: DuelShot = shot_on(_numbers.defense_shot, _speaker)
	look(view, _unless_far(view, _numbers.prepare_seconds * 0.7), _speaker)
	_boss.choose(attack, place_of(_drawn[0] - 1 if _spread == DuelBlows.Spread.SCATTERED and not _drawn.is_empty() else _target), _sweeping or takes_everyone())
	_boss.prepare(place_of(_target), _numbers.prepare_seconds * 0.8)
	light_eyes(_numbers.prepare_eyes, _numbers.prepare_seconds * 0.6)
	occupy(_numbers.prepare_seconds)
	if _is_special(attack):
		_moments.special_comes()


func on_boss_attack_started(attack: BossAttackData, _index: int) -> void:
	# Da qui all'ultimo colpo la camera è ferma. Il boss si fa avanti e torna.
	_slow_left = 0.0
	_refresh_pace()
	_moods.relax()
	_camera.hold()
	_attack = attack
	var seconds: float = 0.0
	var impacts: PackedFloat32Array = PackedFloat32Array()
	for delay: float in attack.hit_delays if attack != null else PackedFloat32Array():
		seconds += delay
		impacts.append(seconds)
	_boss.set_prey(figure_of(_target))
	# Prima la camera: la mano va dalla parte da cui si guarderà. Nella presa parte quando lo ha in pugno.
	if _leash.is_on():
		_leash.pulls(impacts, _yank_share())
	elif attack != null and not _boss.will_seize(attack, _sweeping or takes_everyone()) and not _captive.is_on():
		var passes: Vector2i = _sweep_ends()
		_blow_scenes.begin(_target, impacts, takes_everyone() or _sweeping, passes.x, passes.y, _drawn_whos(), _boss.will_call(attack, _sweeping or takes_everyone()))
		_emit_anchors()
	_boss.pass_over(_sweep_path())
	_boss.scatter(_blow_spots())
	_boss.attack(attack, _blow_spot(attack), _alarm.way(), impacts, attack.ring_seconds if attack != null else 0.0, _sweeping or takes_everyone())
	var grabs: bool = attack != null and _boss.seizes()
	if grabs:
		_grab.begin(_target, _camera.aim())
	_help_scenes.attack_starts(seconds, maxf(seconds - _numbers.grab_help_before, 0.0) if grabs else 0.0)


# Dove arriva la mano del boss: addosso a chi la prende, dalla parte della camera (se no lo sprite la
# coprirebbe), con l'altezza del suo corpo; o un po' prima, contro quello che la ferma.
func _blow_spot(attack: BossAttackData = _attack) -> Vector3:
	var spot: Vector3 = _help_scenes.blow_spot(_target)
	if attack != null and attack.gesture != BossAttackData.Gesture.CAST and _help_scenes.lands_whole():
		return _spot_on(_target)
	var back: Vector3 = boss_place() - spot
	back.y = 0.0
	return spot + back.normalized() * figure_of(_target).side * _numbers.hand_before


# Addosso a who, dalla parte della camera, in mezzo al corpo.
func _spot_on(who: int) -> Vector3:
	var front: Vector3 = _camera.aim().view().z * Vector3(1.0, 0.0, 1.0)
	var spot: Vector3 = place_of(who)
	return spot + front.normalized() * figure_of(who).side * _numbers.hand_front + Vector3.UP * (figure_of(who).middle().y - spot.y)


# Dove cade ognuno dei colpi a bersagli diversi (vuoto = vanno tutti nello stesso punto).
func _blow_spots() -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	if _spread == DuelBlows.Spread.SCATTERED:
		for hit: int in _drawn.size():
			if _is_open(hit):
				out.append(_spot_on(_drawn[hit] - 1))
			else:
				var now: int = _target
				_target = _guarding
				out.append(_blow_spot())
				_target = now
	return out


# Dove passa la mano che prende tutti: i mostri in fila, da un capo all'altro, visti dal boss.
func _sweep_path() -> PackedVector3Array:
	if not takes_everyone():
		return PackedVector3Array()
	var ends: Vector2i = _sweep_ends()
	var row: PackedVector3Array = PackedVector3Array([_spot_on(ends.x)])
	var between: Array[int] = []
	between.assign(Array(standing()).filter(func(who: int) -> bool: return who != TAMER and who != ends.x and who != ends.y and can_move(who)))
	between.sort_custom(func(a: int, b: int) -> bool: return place_of(a).dot(_across()) < place_of(b).dot(_across()))
	for who: int in between:
		row.append(_spot_on(who))
	row.append(_spot_on(ends.y))
	return row


func _across() -> Vector3:
	return (boss_place() - _numbers.tamer_at).cross(Vector3.UP).normalized()


# Da chi a chi passa quella mano (lo stesso due volte = non passa da nessuna parte).
func _sweep_ends() -> Vector2i:
	if not takes_everyone():
		return Vector2i(TAMER, TAMER)
	var across: Vector3 = _across()
	var first: int = TAMER
	var last: int = TAMER
	for who: int in standing():
		if who != TAMER and can_move(who):
			first = who if first == TAMER or place_of(who).dot(across) < place_of(first).dot(across) else first
			last = who if last == TAMER or place_of(who).dot(across) > place_of(last).dot(across) else last
	return Vector2i(first, last)


# Chi prende ogni pugno a terra: quello sorteggiato, o chi si è messo in mezzo (vuoto = non sono pugni).
func _drawn_whos() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	if _spread == DuelBlows.Spread.SCATTERED:
		for hit: int in _drawn.size():
			out.append(_drawn[hit] - 1 if _is_open(hit) else _guarding)
	return out


## Dov'è la mano che colpisce.
func hand_point() -> Vector3:
	return _boss.throws_from(0) if _boss.hits_by_hand() else hit_point()


## Un'inquadratura contata dal posto di who, col boss davanti (look_at: di lato, in alto, verso il boss; turn: 0 = di
## fianco, -90 = da dietro who).
func framed(shot: DuelShot, who: int) -> DuelShot:
	var at: Vector3 = own_place(who)
	var way: Vector3 = (boss_place() - at) * Vector3(1.0, 0.0, 1.0)
	way = way.normalized()
	var across: Vector3 = way.cross(Vector3.UP)
	var out: DuelShot = shot.duplicate() as DuelShot
	out.source = shot
	out.look_at = at + across * shot.look_at.x + Vector3.UP * shot.look_at.y + way * shot.look_at.z
	out.turn = shot.turn + rad_to_deg(atan2(across.x, across.z))
	return out


## Un'altra inquadratura anche se la camera è ferma per i colpi in arrivo, e poi di nuovo ferma: solo
## per la presa, che ha il tempo di farla.
func look_through_hold(shot: DuelShot, seconds: float, star: int) -> void:
	_camera.release()
	look(shot, seconds, star)
	later(seconds + 0.02, func() -> void:
		if _grab.is_holding() and _camera.aim() == shot:
			_camera.hold())


# Vero se è l'attacco speciale del boss.
func _is_special(attack: BossAttackData) -> bool:
	return attack != null and attack == _boss_data.special


## Da collegare al segnale boss_attack_finished del duello.
func on_boss_attack_finished() -> void:
	_grab.over()
	_spread = DuelBlows.Spread.ONE
	_light_marks()
	_camera.release()
	_emit_anchors()
	light_eyes(1.0, _numbers.dim_seconds)
	if _shake_waiting > 0.0:
		_camera.shake(_shake_waiting)
		_shake_waiting = 0.0
	_moments.attack_over(figure_of(_target) if _parried_last else null)
	_parried_last = false
	_help_scenes.attack_over()
	_leash.over()
	_alarm.go_home()
	if _sweeping:
		_loaded = false
	_boss.charge(_charged or _loaded)
	if _is_special(_attack):
		_moments.special_over()
		if _captive.is_on():
			_captive.bitten()


# --- Interventi (docs/PIANO_INTERVENTI.md): il boss aspetta, qualcuno aiuta ---

## Da collegare al segnale interventions_offered del duello: la parola va a chi
## può intervenire, e sotto il bersaglio resta il cerchio rosso.
func on_interventions_offered(fighter: int, _rows: Array[DuelInterventions.Row]) -> void:
	if _helping and fighter == _speaker:
		return
	if not _helping:
		# Se ne prende più d'uno va verso il mezzo della squadra, dove c'è il domatore.
		_alarm.start(TAMER if _is_wide() else _target, _dark)
		_raise_alarm()
	_helping = true
	_give_floor(fighter)
	if _alarmed:
		_moods.brace(fighter)
	_dim_waiting(_numbers.dim_seconds)
	if not _dark:
		_aim.point_at(place_of(_target))
		_aim.light(_numbers.threat_color, 1.0, 0.0)
	_frame_choice()


# Lo dice alla schermata; il lampo rosso c'è solo al primo attacco del turno.
func _raise_alarm() -> void:
	if not _numbers.alarm:
		return
	_alarmed = true
	prey_changed.emit(_prey())
	alarm_changed.emit(true, _first_alarm)
	if _first_alarm and not _dark and _numbers.alarm_flash.a > 0.0 and _may_flash():
		screen_flashed.emit(_numbers.alarm_flash)
	_first_alarm = false


# Il bersaglio, e se il colpo prende tutti anche gli altri mostri in piedi.
func _prey() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _dark:
		return [{"who": DuelAlarmPrey.UNKNOWN, "face": null, "mirrored": false, "eyes": Vector2.ZERO, "color": Color(0.3, 0.3, 0.36)}]
	for who: int in standing():
		var takes: bool = _drawn.has(who + 1) or (_sweeping and who != TAMER and can_move(who)) or (takes_everyone() and (who == TAMER or can_move(who)))
		if who != _target and not takes:
			continue
		var one: Dictionary = face_of(who) if who != TAMER else {}
		one["who"] = who + 1
		out.append(one)
	return out


func _lower_alarm() -> void:
	if _alarmed:
		_alarmed = false
		alarm_changed.emit(false, false)


## Da collegare al segnale intervention_confirmed del duello: parte la scena
## dell'intervento (DuelHelpScenes); se si incassa la camera va su chi è nel mirino.
func on_intervention_confirmed(fighter: int, choice: int, _style: int, element: TypeData, aimed: int) -> void:
	_helping = false
	_view_of = []
	if _appearing and _leash.takes(_coming) and not _is_wide():
		_leash.appear(_target)
		_boss.choose(_coming, place_of(_target), false)
	elif _appearing:
		_alarm.appear(_target)
	_alarm.release()
	_lower_alarm()
	_moods.relax()
	_show_only(EVERYONE, _numbers.show_seconds)
	_aim.light(_numbers.threat_color, 0.0, 0.0)
	if _captive.is_on():
		_captive.answered()
	elif _leash.is_on() and not _appearing:
		_leash.answered()
	if _appearing:
		_dark_scenes.appear(_target)
		later(_dark_scenes.appear_seconds(), func() -> void:
			_answer(fighter, choice, element, aimed)
			_appearing = false)
	else:
		_answer(fighter, choice, element, aimed)


# Chi interviene si carica e parte; se si incassa la camera va su chi prenderà i colpi.
func _answer(fighter: int, choice: int, element: TypeData, aimed: int) -> void:
	if fighter >= 0 and fighter < _fighters.size():
		var color: Color = element.color if element != null else element_color(fighter)
		_tamer.order()
		_front.light(color, 1.0, _numbers.thread_bright)
		_help_scenes.begin(fighter, choice, color, aimed - 1, _target, _appearing or _captive.is_on() or _leash.is_on())
		later(_numbers.help_charge, _face_the_blow)
	else:
		_help_scenes.nobody()
		_face_the_blow()
		_look_at_blow(_numbers.choice_seconds)


# La camera va alle spalle di chi prenderà i colpi, prima che partano: dopo è ferma.
func _look_at_blow(seconds: float) -> void:
	if _captive.is_on():
		return
	var shot: DuelShot = everyone_shot() if _is_wide() else blow_views(_target)[-1]
	if not _is_wide() and _numbers.flow != null and _boss.about_to_call():
		shot = throat_shot(_target)
	if not _is_wide() and _boss.hits_by_hand():
		shot = _roomier(shot, _target, seconds)
	if shot.eye().is_equal_approx(_camera.aim().eye()):
		return
	look(shot, seconds, EVERYONE if _is_wide() else _target)
	# Se per non correre ci mette di più, i colpi la aspettano (l'ultimo pezzo può farlo mentre partono).
	occupy(maxf(seconds, _camera.time_left() - _numbers.flow.settle) if _numbers.flow != null else seconds)


## La camera va dove si vedranno i colpi su aimed: dentro ci sono lui, chi lo aiuta
## (partner) e il boss, uno accanto all'altro.
func show_blow(aimed: int, partner: int, seconds: float) -> void:
	if _captive.is_on():
		# La camera ci è già, e spinge piano: si vedono solo lui e chi gli salta davanti.
		var others: Array[int] = []
		for i: int in _fighters.size():
			if i != partner:
				others.append(i)
		_show_only(EVERYONE, _numbers.show_seconds, others)
		return
	if _leash.is_on():
		# Lui, chi lo tiene e chi aiuta: nessun altro sulla strada della stoffa.
		var others: Array[int] = []
		for i: int in range(TAMER, _fighters.size()):
			if i != partner and i != aimed:
				others.append(i)
		look(_leash.blow_view(), seconds, aimed, partner)
		_show_only(EVERYONE, _numbers.show_seconds, others)
		return
	# Un attacco che ne prende più d'uno si vede con tutti nell'inquadratura.
	var shot: DuelShot = blow_view(aimed)
	if _is_wide():
		look(shot, seconds)
		return
	shot = _roomier(shot, aimed, seconds)
	look(shot, seconds, aimed, partner)
	if _numbers.flow != null:
		_camera.steer(-1.0)
	# Chi spunterebbe appena dal bordo si fa da parte.
	var frame: Rect2 = Rect2(-DuelStageConfig.FRAME_SIDE * 1.3, -1.0, DuelStageConfig.FRAME_SIDE * 2.6, 2.0)
	var aside: Array[int] = _aside.duplicate()
	for i: int in range(TAMER, _fighters.size()):
		var body: Rect2 = seen_in(shot, i)
		if i != aimed and i != partner and not aside.has(i) and body.has_area() and body.intersection(frame).get_area() < body.get_area() * 0.5:
			aside.append(i)
	_show_only(EVERYONE, _numbers.show_seconds, aside)


# La vista dei colpi larga e alta quanto piace a questo boss (blow_ample), o quanto si può: ci si arriva in seconds
# senza correre, e aimed non finisce in fondo allo schermo.
func _roomier(shot: DuelShot, aimed: int, seconds: float) -> DuelShot:
	var torn: bool = _boss.model().worn_body() > 0
	var ample: Vector2 = _boss.body().blow_torn_ample if torn else _boss.body().blow_ample
	if _numbers.flow == null or ample == Vector2.ZERO or (_is_special(_coming) and not torn):
		return shot
	var least: Vector2 = _boss.body().blow_torn if torn else Vector2(_boss.body().blow_room, _boss.body().blow_up)
	var low: float = minf(1.0 - 2.0 * _numbers.flow.low_line, seen_in(shot, aimed).position.y)
	for k: int in AMPLE_STEPS:
		var share: float = 1.0 - float(k) / AMPLE_STEPS
		var wider: DuelShot = shot.duplicate() as DuelShot
		wider.source = shot.origin()
		wider.distance *= lerpf(1.0, ample.x / maxf(least.x, 1.0), share)
		wider.look_at.y += (ample.y - least.y) * share
		if _numbers.flow.seconds_for(_camera.place(), wider) <= seconds and seen_in(wider, aimed).position.y >= low:
			return wider
	return shot


# Le viste vanno bene per com'è adesso: dritto è alto, a quattro zampe bastano quelle di tutti.
func _fit_views() -> void:
	_numbers = _plain.for_body(_boss.body()) if _boss.model().worn_body() == 0 else _plain.for_low_body(_boss.body())


## Un attacco su tutti: la vista larga; più larga e più alta per chi si butta addosso con tutto il corpo, se no la testa
## resta fuori.
func everyone_shot() -> DuelShot:
	if _boss.body().blow_room <= 1.0:
		return _numbers.wide_shot
	var shot: DuelShot = _numbers.wide_shot.duplicate() as DuelShot
	shot.source = _numbers.wide_shot.origin()
	shot.distance *= _boss.body().wide_room
	shot.look_at.y += _boss.body().wide_up
	return shot


## Da dove si vedono i colpi su aimed quando qualcuno interviene.
func blow_view(aimed: int) -> DuelShot:
	return everyone_shot() if _is_wide() else blow_on(aimed)


## Da dove si guarderà un attacco su aimed: di fianco, e (l'ultima) mentre il colpo parte. Chi si butta addosso con
## tutto il corpo si guarda di fianco dall'inizio.
func blow_views(aimed: int) -> Array[DuelShot]:
	if _boss.body().blow_room > 1.0 and _boss.hits_by_hand():
		return [blow_on(aimed)]
	return [blow_on(aimed), shot_on(_numbers.defense_shot, aimed)]


## I colpi su aimed, visti di fianco. Mai più da vicino, nemmeno per i mostri
## piccoli: gli occhi del boss finirebbero sotto i cartellini.
func blow_on(aimed: int) -> DuelShot:
	if aimed == TAMER and _captive.is_on():
		return _captive.blow_view()
	if _leash.is_on():
		return _leash.blow_view()
	var shot: DuelShot = _numbers.follow(_numbers.blow_shot, own_place(aimed), _numbers.full_side)
	if _numbers.flow != null:
		shot.distance *= _numbers.flow.blow_wide
	# Chi si butta addosso con tutto il corpo ha bisogno di più posto.
	if _boss.body().blow_room > 1.0:
		var room: Vector2 = Vector2(_boss.body().blow_room, _boss.body().blow_up)
		if _boss.model().worn_body() > 0 and _boss.body().blow_torn != Vector2.ZERO:
			room = _boss.body().blow_torn
			shot.fov += _boss.body().blow_torn_lens
		elif _is_special(_coming) and _boss.body().blow_special != Vector2.ZERO:
			room = _boss.body().blow_special
		shot.distance *= room.x
		shot.look_at.y += room.y
	return shot


## Il boss sta per colpire aimed con la voce: la sua gola da vicino. Quando abbaia la camera torna a
## blow_on insieme all'onda (DuelBlowViews).
func throat_shot(aimed: int) -> DuelShot:
	var shot: DuelShot = blow_on(aimed)
	shot.look_at = shot.look_at.lerp(_boss.voice().throat.call(), _numbers.flow.voice_lean)
	shot.look_at.y += _numbers.flow.voice_up
	shot.distance *= 1.0 - _numbers.flow.voice_near
	return shot


# La parola passa a chi prenderà i colpi.
func _face_the_blow() -> void:
	_give_floor(_target)
	_front.light(_numbers.threat_color, 1.0, 0.0)
	_dim_waiting(_numbers.dim_seconds)


## Da collegare al segnale hits_moved del duello: i colpi li prende un altro.
func on_hits_moved(target: int) -> void:
	if _appearing:
		later(_dark_scenes.appear_seconds(), on_hits_moved.bind(target))
		return
	var aimed: int = _target
	_target = target - 1
	_guarding = _target
	_help_scenes.steps_in(_target, aimed)
	refresh_target()


## Chi prende i colpi si è spostato: anelli, cerchio a terra e scritte con lui.
func refresh_target() -> void:
	_front.point_at(place_of(_speaker))
	_place_rings()
	_emit_target_anchor()
	_boss.blow_moves(_blow_spot())
	_boss.scatter(_blow_spots())


## Da collegare al segnale hit_launched del duello: un colpo in volo, senza anello.
func on_hit_launched(hit: int, seconds: float, color: Color) -> void:
	_bolts[hit] = _throw_bolt(seconds, color, _numbers.special_bolt if _is_special(_attack) else 1.0)
	if _boss.hits_by_hand() or _boss.uses_voice():
		_sparks.hide_bolt(_bolts[hit])
	_give_shot(hit, _bolts[hit], color)
	if _boss.uses_voice():
		_boss.voice().send(hit, seconds - _boss.body().voice_seconds, figure_of(_target).middle(), color)
	if takes_everyone() or not _is_open(hit):
		_help_scenes.hit_flies(_bolts[hit], seconds, hit)
	_pull_bolts()
	if _is_special(_attack):
		_moments.special_flies(_attack, seconds)
	elif _draws_blow():
		later(maxf(seconds - _numbers.lead_of_sheet(_attack.hit_sheet), 0.0), _draw_blow.bind(_attack, _target))


# Se il boss colpisce da lontano a modo suo, la luce fa la strada senza farsi vedere e lui la segue.
func _give_shot(beat: int, bolt: int, color: Color) -> void:
	if _boss.shoots():
		_sparks.hide_bolt(bolt)
		_boss.shoot(beat, func(along: float) -> Vector3: return _sparks.point_of(bolt, along), _sparks.progress.bind(bolt), color)


# Il boss abbaia: la radura si corica dove passa la sua voce.
func _on_boss_called(from: Vector3, to: Vector3, seconds: float, reach: float) -> void:
	_scenery.gust(from, to, seconds, reach, _boss.body().voice_force)
	if _boss.body().voice_sound != null:
		boss_called.emit(_boss.body().voice_sound)


## Da collegare al segnale sweep_launched del duello: il colpo che prende tutti.
func on_sweep_launched(fighters: PackedInt32Array, seconds: float) -> void:
	if _attack == null or _boss.hits_by_hand() or _boss.uses_voice():
		return
	if _attack.hit_sheet != null and not _boss.shoots() and _help_scenes.lands_whole():
		for i: int in fighters:
			later(maxf(seconds - _numbers.lead_of_sheet(_attack.hit_sheet), 0.0), _draw_blow.bind(_attack, i))


# La luce di un colpo esce dalla mano che cala, o dalla gabbia, finché non è partita.
func _pull_bolts() -> void:
	for hit: int in _bolts:
		var at: Vector3 = _boss.throws_from(hit)
		if at.is_finite():
			_sparks.pull(_bolts[hit], at)


# Vero se si vede il disegno dell'attacco: ce l'ha, e nessuno lo ferma prima che arrivi.
func _draws_blow() -> bool:
	return _attack != null and _attack.hit_sheet != null and _help_scenes.lands_whole() and not _boss.hits_by_hand() and not _boss.uses_voice() and not _boss.shoots()


# Il colpo del boss addosso a chi lo prende.
func _draw_blow(attack: BossAttackData, who: int) -> void:
	var figure: DuelFigure = figure_of(who)
	show_boss_blow(attack.hit_sheet, figure, maxf(figure.side, _numbers.blow_least) * _numbers.blow_size, attack.type.color)


# Un colpo parte dal boss e arriva sul bersaglio fra seconds secondi.
func _throw_bolt(seconds: float, color: Color, width: float = 1.0) -> int:
	return _sparks.fly(hit_point() + Vector3.UP * _boss.side * _numbers.bolt_from, figure_of(_target).middle(), color, _numbers.bolt_width * width, maxf(seconds, 0.01), _numbers.bolt_arc, true, true)


## Da collegare al segnale tamer_stood del duello: il colpo mortale non lo ha steso.
func on_tamer_stood() -> void:
	_burst(_tamer.middle(), PARRY_COLOR, 1.8, 0.0)
	_moments.stood()


# L'anello di un colpo sparisce, con la sua scia.
func _drop_ring(hit: int) -> void:
	for i: int in _rings.size():
		if _rings[i]["hit"] == hit:
			(_rings[i]["node"] as MeshInstance3D).queue_free()
			_sparks.stop(_rings[i]["bolt"])
			_rings.remove_at(i)
			break
	_target_ring.visible = not _rings.is_empty()


## Da collegare al segnale intervention_ending del duello: finiti i colpi, sta
## per arrivare quello che fa l'intervento.
func on_intervention_ending(_fighter: int, _choice: int, _element: TypeData) -> void:
	_help_scenes.ending()


## Da collegare al segnale intervention_struck del duello: il colpo sul boss, a fine
## attacco o (Bramble Patch, Needlestorm...) a ogni colpo del boss.
func on_intervention_struck(fighter: int, _choice: int, element: TypeData, damage: int, matchup: int) -> void:
	if _help_scenes.struck():
		return
	hurt_boss_view(element.color if element != null else element_color(fighter), false)
	_show_hit(element, damage, matchup)
	if not _camera.is_held():
		occupy(_numbers.help_after)


## Da collegare al segnale fighter_paid del duello: chi interviene ci rimette.
func on_fighter_paid(fighter: int, damage: int) -> void:
	if damage > 0 and fighter < _fighters.size() and not _knocked_out.has(fighter):
		_fighters[fighter].flash(0.0, TAKEN_COLOR)
		_fighters[fighter].shake(_numbers.boss_shake, 0.0)


## Da collegare al segnale soak_changed del duello.
func on_soak_changed(target: int, amount: int) -> void:
	if amount > 0:
		_burst(figure_of(target - 1).middle(), SHIELD_COLOR, 1.0, 0.0)


## Da collegare al segnale threat_changed del duello: chi è nel mirino.
func on_threat_changed(target: int) -> void:
	# In pericolo ci sono tutti, o non si sa chi: lui guarda il domatore, e i segni sono sulle caselle.
	if target >= DuelSystem.THREAT_ALL:
		_threat = 0
		_threat_everyone = true
		_threat_told = false
		threat_anchor_changed.emit(Vector2.INF)
		return
	_threat_everyone = false
	_threat = target
	# Un sussulto solo se si sposta mentre si gioca, non a ogni giro.
	if is_choosing() and target >= 0:
		_moods.flinch(target - 1)
	_threat_seen = Vector2.INF


## Da collegare al segnale special_warned del duello: il boss si carica per
## tutto il turno, con gli occhi accesi.
func on_special_warned(attack: BossAttackData, active: bool) -> void:
	_charged = active
	light_eyes(1.0, _numbers.dim_seconds)
	# Chi tiene il domatore sotto la zampa lo dice con quella: la gola accesa non serve.
	_boss.charge((_charged and not _captive.takes(attack)) or _loaded)
	if active:
		if _captive.takes(attack):
			_captive.take()
		else:
			_moments.special_charges()
	else:
		_captive.warning_off()
		darken(0.0, _numbers.rage_seconds)


## Il cielo si scurisce quanto amount, in seconds secondi.
func darken(amount: float, seconds: float) -> void:
	_scenery.set_dark(amount, seconds)


# Dove sta sullo schermo la testa di chi è nel mirino.
func _emit_threat_anchor() -> void:
	if _threat < 0 or _threat_everyone or _camera == null or not _camera.is_inside_tree():
		return
	var figure: DuelFigure = figure_of(_threat - 1)
	var top: Vector3 = figure.home + _basis.y * figure.side + Vector3.UP * figure.hop_height()
	if not is_seen(_threat - 1) or _camera.is_position_behind(top):
		if _threat_told:
			_threat_told = false
			threat_anchor_changed.emit(Vector2.INF)
		return
	_threat_told = true
	var at: Vector2 = _camera.unproject_position(top) / get_viewport().get_visible_rect().size
	if not at.is_equal_approx(_threat_seen):
		_threat_seen = at
		threat_anchor_changed.emit(at)


## Quanto brillano gli occhi del boss, in volte la loro luce di sempre: non si
## spengono mai.
func light_eyes(times: float, seconds: float) -> void:
	# Finché si carica restano accesi.
	_boss.light_eyes(maxf(times, _numbers.prepare_eyes if _charged else 1.0), seconds)


func on_hit_incoming(hit: int, seconds: float, color: Color) -> void:
	var node: MeshInstance3D = _add_ring(color)
	node.position = figure_of(_target).middle()
	node.scale = Vector3(RING_START, 1.0, RING_START)
	# C'è da premere a tempo.
	_camera.still(true)
	# Il colpo parte dal boss e arriva quando l'anello si chiude.
	var bolt: int = _throw_bolt(seconds, color)
	_rings.append({"node": node, "bolt": bolt, "hit": hit, "left": seconds, "total": maxf(seconds, 0.01)})
	_target_ring.visible = true


# Pressione fuori tempo: l'anello di quel colpo diventa grigio.
func on_hit_wasted(hit: int) -> void:
	for ring: Dictionary in _rings:
		if ring["hit"] == hit:
			((ring["node"] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = WASTED_COLOR
			return


func help_scenes() -> DuelHelpScenes:
	return _help_scenes


# Quanta parte di uno strattone arriva a chi è al guinzaglio, con chi è intervenuto.
func _yank_share() -> float:
	if _help_scenes.takes_it():
		return 0.0
	return _numbers.leash_weaker if _help_scenes.stops_blow() else 1.0


func on_hit_resolved(hit: int, result: int, _damage: int) -> void:
	# Vita dei mostri (V10): il boss confuso si colpisce da solo.
	if result == DuelSystem.Defense.SELF:
		_burst(_boss.middle() + Vector3.UP, TAKEN_COLOR, 1.2, 0.0)
		_boss.shake(_numbers.boss_shake, 0.0)
		_boss.blow_stopped()
		_parried_last = false
		return
	_drop_ring(hit)
	if _bolts.has(hit):
		_help_scenes.hit_lands(_attack.type.color if _attack != null and _attack.type != null else TAKEN_COLOR)
	_sparks.stop(_bolts.get(hit, 0))
	_bolts.erase(hit)
	_parried_last = result == DuelSystem.Defense.PARRIED
	var open: bool = _is_open(hit)
	if _spread == DuelBlows.Spread.SCATTERED and hit < _drawn.size():
		_due[hit] = -1
		_light_marks()
	if _parried_last or (takes_everyone() and result == DuelSystem.Defense.LOST) or (not takes_everyone() and result == DuelSystem.Defense.BLOCKED) or (not open and _help_scenes.stops_blow()):
		_boss.blow_stopped()
	if _leash.is_on():
		_leash.hit(result in [DuelSystem.Defense.PARRIED, DuelSystem.Defense.DODGED, DuelSystem.Defense.LOST, DuelSystem.Defense.BLOCKED], _yank_share())
	var figure: DuelFigure = figure_of(_target)
	var stands: bool = not _knocked_out.has(_target)
	var by_hand: bool = _boss.hits_by_hand()
	if _spread == DuelBlows.Spread.SCATTERED:
		_shake_ground()
	if by_hand:
		var whole: bool = (open or _help_scenes.lands_whole()) and not result in [DuelSystem.Defense.PARRIED, DuelSystem.Defense.DODGED, DuelSystem.Defense.LOST]
		_grab.lands(not whole)
	match result:
		DuelSystem.Defense.PARRIED:
			_burst(figure.middle(), PARRY_COLOR, 1.3, 0.0)
			if stands:
				figure.bounce()
		DuelSystem.Defense.BLOCKED:
			_burst(figure.middle(), SHIELD_COLOR, 1.2, 0.0)
		DuelSystem.Defense.LOST:
			_burst(figure.middle(), LOST_COLOR, 0.7, 0.0)
		DuelSystem.Defense.DODGED:
			_burst(figure.middle(), DODGE_COLOR, 0.7, 0.0)
			if stands:
				figure.lunge(-_numbers.line() * _numbers.dodge_step, _numbers.dodge_seconds.x, _numbers.dodge_seconds.y)
		_:
			if by_hand and (open or _help_scenes.lands_whole()):
				# Il colpo è la mano: lui incassa come vuole il gesto, e saltano schegge.
				_shake_waiting = maxf(_shake_waiting, _numbers.hand_shake)
				if stands:
					figure.flash(0.0, TAKEN_COLOR)
				_boss.hand_lands(figure, stands)
				# Mai prima di un altro colpo: la mano resterebbe indietro.
				if _bolts.is_empty() and not _boss.strikes_again():
					freeze(_numbers.hand_freeze)
				return
			if _boss.uses_voice() and (open or _help_scenes.lands_whole()):
				# La voce lo butta indietro: niente lampi, si vede lui.
				_shake_waiting = maxf(_shake_waiting, _numbers.hand_shake)
				if stands:
					figure.flash(0.0, TAKEN_COLOR)
				_boss.voice_lands(figure, stands)
				if _bolts.is_empty() and not _boss.strikes_again():
					freeze(_numbers.hand_freeze)
				return
			var by_shot: bool = _boss.shoots() and _help_scenes.lands_whole()
			if not _draws_blow() and not by_hand and not by_shot:
				_burst(figure.middle(), TAKEN_COLOR, 1.0, 0.0)
			# Coi colpi in arrivo la camera non trema: la scossa arriva alla fine.
			_shake_waiting = maxf(_shake_waiting, _numbers.hurt_shake)
			var turned: bool = by_shot and _boss.shot_lands(figure, stands)
			if stands:
				if not turned:
					figure.flash(0.0, TAKEN_COLOR)
				figure.shake(_numbers.boss_shake, 0.0)
				figure.recoil(-_numbers.line() * _numbers.recoil_distance)


# Un pugno a terra: trema tutto, e chi non è stato colpito sobbalza.
func _shake_ground() -> void:
	if _rings.is_empty():
		_camera.shake(_numbers.pound_shake, true)
	for who: int in standing():
		if who != _target and (who == TAMER or can_move(who)):
			figure_of(who).jounce(_numbers.pound_jounce.x, _numbers.pound_jounce.y)


# --- Vita, scudi e stato dei mostri ---

## Da collegare ai segnali fighter_life_changed e tamer_hp_changed del duello:
## chi è messo male si vede.
func on_fighter_life_changed(fighter: int, life: float, most: float) -> void:
	if fighter >= 0 and fighter < _fighters.size():
		_moods.feels(fighter, life / maxf(most, 1.0))


func on_tamer_hp_changed(hp: int, most: int) -> void:
	if _tamer != null:
		_moods.feels(TAMER, float(hp) / maxi(most, 1))


## Vita dei mostri (V9): da collegare al segnale fighter_knocked_out del duello.
func on_fighter_knocked_out(fighter: int) -> void:
	if fighter < 0 or fighter >= _fighters.size():
		return
	_knocked_out[fighter] = true
	_help_scenes.fallen(fighter)
	_leash.loses(fighter)
	_fighters[fighter].fall()
	_fighters[fighter].set_tint(KO_TINT)
	_moments.fallen(fighter)


## Vita dei mostri (V10): da collegare al segnale fighter_revived del duello.
func on_fighter_revived(fighter: int) -> void:
	if fighter < 0 or fighter >= _fighters.size():
		return
	_knocked_out.erase(fighter)
	_fighters[fighter].rise()
	if fighter == _rescued:
		_rescued = EVERYONE
		_order_scenes.risen(fighter)
		return
	_fighters[fighter].set_tint(_tint_of(fighter))
	_burst(_places[fighter], HEAL_COLOR, 1.0, 0.0)


func on_shield_changed(active: bool) -> void:
	_shield = active
	_show_rings()


## Da collegare al segnale barrier_changed del duello: l'anello dello scudo
## attorno al domatore, finché la barriera regge.
func on_barrier_changed(amount: int) -> void:
	_barrier = amount > 0
	_show_rings()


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
		_show_rings()
	elif not active and _monster_shields.has(fighter):
		(_monster_shields[fighter] as MeshInstance3D).queue_free()
		_monster_shields.erase(fighter)


## Vita dei mostri (V10): da collegare al segnale fighter_stage_changed del duello
## (la medusa che salva torna allo stadio 1: cambia disegno e altezza).
func on_fighter_stage_changed(fighter: int, stage: int) -> void:
	if fighter < 0 or fighter >= _fighters.size() or _setup == null:
		return
	var data: MonsterData = _setup.fighters[fighter].monster
	_name_before = name_of(fighter)
	_stages[fighter] = stage
	_fighters[fighter].show_sprite(data.sprite_at(stage - 1), _sprite_size(data, stage - 1), not _faces_right(data, stage - 1))
	_wear_bones(fighter)
	_place_rings()
	_burst(_places[fighter], SHIELD_COLOR, 1.4, 0.0)


## Da collegare al segnale fighter_saved del duello (arriva dopo il cambio di forma).
func on_fighter_saved(fighter: int, saved_tamer: bool) -> void:
	_moments.saved(fighter, _name_before, saved_tamer)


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
		occupy(_numbers.dig_seconds)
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
		figure.take_lights(spots, glows)


## Da collegare a duel_ended: niente più voci sotto la schermata della fine.
func on_duel_ended(_won: bool) -> void:
	_boss.model().quiet = true


## Da collegare al segnale duel_ending del duello: la scena finale. Quello che
## stava per succedere non succede più.
func on_duel_ending(won: bool) -> void:
	_fruit_view.clear()
	_moods.relax()
	_moods.hush()
	_camera.release()
	_help_scenes.go_home()
	_alarm.go_home(true)
	if won:
		_captive.warning_off()
	_front.light(Color.WHITE, 0.0, 0.0)
	for ring: Dictionary in _rings:
		(ring["node"] as MeshInstance3D).queue_free()
		_sparks.stop(ring["bolt"])
	_rings.clear()
	for bolt: int in _bolts.values():
		_sparks.stop(bolt)
	_bolts.clear()
	_aim.light(Color.WHITE, 0.0, 0.0)
	_target_ring.visible = false
	_shield = false
	_barrier = false
	_shield_ring.visible = false
	for ring: MeshInstance3D in _monster_shields.values():
		ring.queue_free()
	_monster_shields.clear()
	_parried_last = false
	drop_plans()
	if won:
		_moments.won()
	else:
		_moments.lost()


## Per le prove: dov'è l'anello del bersaglio.
func target_position() -> Vector3:
	return _target_ring.position


## Per le prove: chi è steso.
func knocked_out_fighters() -> Array:
	return _knocked_out.keys()


# --- Costruzione ---

# Una figura in piedi sul terreno. mirrored = specchiata in orizzontale.
func _add_figure(title: String, texture: Texture2D, height: float, ground: Vector3, mirrored: bool, figure: DuelFigure = DuelFigure.new()) -> DuelFigure:
	figure.name = title
	_root.add_child(figure)
	figure.setup(texture, height, ground, mirrored, _numbers)
	return figure


# Un mostro che ha lo scheletro si muove con quello, se le ossa sono accese.
func _wear_bones(fighter: int) -> void:
	_wear(_fighters[fighter] as RigFigure, _setup.fighters[fighter].monster, _stages[fighter] - 1)


func _wear(figure: RigFigure, data: MonsterData, stage: int) -> void:
	figure.wear(data.rig_at(stage) if _bones else null, data.sprite_at(stage), not _faces_right(data, stage))
	figure.root(data.sprite_at(stage), not _faces_right(data, stage), data.stages[stage].floats if stage < data.stages.size() else data.floats)


## Da collegare al segnale bones_toggled del tasto di debug (BonesKey): tutti con le ossa, o tutti
## col disegno intero.
func on_bones_toggled() -> void:
	_bones = not _bones
	print("Ossa dei mostri: %s" % ("accese" if _bones else "spente"))
	for fighter: int in _fighters.size():
		_wear_bones(fighter)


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

# Uno scoppio di luce: un alone e un'onda del colore dato.
func _burst(at: Vector3, color: Color, radius: float, delay: float) -> void:
	_sparks.flash(DuelSparks.Kind.HALO, at, color, radius * 3.0, 0.3, delay)
	_sparks.flash(DuelSparks.Kind.RING, at, color, radius * 2.4, 0.32, delay)


## Dice agli effetti del gioco di disegnare la mossa, nei punti veri della
## scena: le linee e i coni dal mostro al boss, il resto dove arriva.
func show_move(fighter: int, choice: int) -> void:
	var move: TechniqueData = move_of(fighter, choice)
	if move == null or fighter >= _places.size():
		return
	var origin: Vector2 = _flat(_places[fighter])
	var target: Vector2 = _flat(spot_of(fighter, choice))
	var act: DuelMoveData.Act = _numbers.act_of(move)
	if (act == DuelMoveData.Act.ASSAULT or act == DuelMoveData.Act.LEAP) and not DuelStageConfig.is_dash(move):
		# Chi è corso dal boss colpisce da lì: morsi e artigli stanno addosso al
		# boss, non a metà campo.
		origin = _flat(reach_of(fighter))
		if move.shape == TechniqueData.Shape.CONE or move.shape == TechniqueData.Shape.LINE:
			target = origin + origin.direction_to(_flat(_numbers.boss_at)) * _numbers.close_length
	if move.radius > _numbers.area_radius_max:
		# Solo il disegno: la mossa vera resta com'è.
		move = move.duplicate() as TechniqueData
		move.radius = _numbers.area_radius_max
	if act == DuelMoveData.Act.SUPPORT and move.shape == TechniqueData.Shape.CIRCLE and _acts.wearer() >= 0:
		# Scapegoat: nella partita segna un nemico, qui il compagno che prenderà la colpa.
		var blamed: DuelFigure = figure_of(_acts.wearer())
		area_shown.emit(TechniqueData.Shape.CIRCLE, _flat(blamed.home), _flat(blamed.home), blamed.side * _numbers.worn_share, move.type.color, move.vfx, move.vfx_sheet)
	elif move.shape == TechniqueData.Shape.CIRCLE or move.effect == TechniqueData.Effect.CHAIN:
		# Le catene non hanno mira: nella partita partono dal primo nemico.
		technique_shown.emit(fighter, move, origin, target, target)
	elif _acts.wearer() >= 0 and (move.effect == TechniqueData.Effect.SHIELD or move.effect == TechniqueData.Effect.HEAL_AND_SCALD):
		# Gli effetti del gioco li disegnano sempre sul domatore: qui li porta un mostro.
		var figure: DuelFigure = figure_of(_acts.wearer())
		var sheet: VfxSheet = move.vfx_sheet
		if sheet == null:
			sheet = _numbers.shield_sheet if move.effect == TechniqueData.Effect.SHIELD else _numbers.heal_sheet
		area_shown.emit(TechniqueData.Shape.CIRCLE, _flat(figure.home), _flat(figure.home), figure.side * _numbers.worn_share, move.type.color, move.vfx, sheet)
	elif move.helps_ally() and not _acts.receivers().is_empty():
		# Incoraggia, Lecca ferite, Riparo: il disegno è su chi riceve.
		var helped: DuelFigure = figure_of(_acts.receivers()[0])
		area_shown.emit(TechniqueData.Shape.CIRCLE, _flat(helped.home), _flat(helped.home), helped.side * _numbers.worn_share, move.type.color, move.vfx, move.vfx_sheet)
	elif move.shape == TechniqueData.Shape.NO_AIM:
		# Nella partita sta attorno a chi la usa: qui dove deve arrivare.
		var around: Vector2 = origin if act == DuelMoveData.Act.SUPPORT else target
		technique_shown.emit(fighter, move, around, around, around)
	else:
		technique_shown.emit(fighter, move, origin, origin, target)
	if move.effect == TechniqueData.Effect.CRYSTAL_RAIN:
		_rain_crystals(move, target)
	elif move.effect == TechniqueData.Effect.NEEDLE_STORM:
		_volley(move, origin, target)
	elif move.grab_count > 0:
		# Il tentacolo si allunga dal mostro fino al boss, come nella partita.
		area_shown.emit(TechniqueData.Shape.LINE, origin, target, move.hit_radius, move.type.color, TechniqueData.Vfx.BEAM, move.vfx_sheet)
	elif LATE_DRAWN_EFFECTS.has(move.effect) or move.gesture == TechniqueData.Gesture.SUMMON:
		var color: Color = move.type.color if move.type != null else Color.WHITE
		area_shown.emit(TechniqueData.Shape.CIRCLE, target, target, maxf(move.radius, MIN_AREA_RADIUS), color, move.vfx, _late_sheet(move))


# Una trappola senza un disegno suo mostra la tagliola aperta a terra.
func _late_sheet(move: TechniqueData) -> VfxSheet:
	return _numbers.trap_sheet if move.vfx_sheet == null and move.effect == TechniqueData.Effect.TRAP else move.vfx_sheet


# Gli aghi: nella partita sono proiettili veri, qui raffiche che attraversano il campo.
func _volley(move: TechniqueData, origin: Vector2, target: Vector2) -> void:
	for k: int in _numbers.volleys:
		later(_numbers.flurry_step * k, func() -> void:
			area_shown.emit(TechniqueData.Shape.CONE, origin, target, _numbers.volley_degrees, move.type.color, move.vfx, _numbers.needle_sheet))


# Come nella partita: tanti cristalli piccoli, uno dopo l'altro attorno al punto.
func _rain_crystals(move: TechniqueData, target: Vector2) -> void:
	for k: int in _numbers.crystals:
		var at: Vector2 = target + Vector2.from_angle(k * 2.4) * _numbers.crystal_spread * (float(k) / maxi(_numbers.crystals - 1, 1))
		later(_numbers.flurry_step * k, func() -> void:
			area_shown.emit(TechniqueData.Shape.CIRCLE, at, at, MIN_AREA_RADIUS, move.type.color, move.vfx, move.vfx_sheet))


func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


# Dice agli effetti del gioco che un colpo è arrivato sul boss.
func _show_hit(element: TypeData, damage: int, matchup: int) -> void:
	hits_shown.emit(PackedVector2Array([_flat(hit_ground())]), PackedFloat32Array([float(damage)]),
			PackedColorArray([element.color if element != null else Color.WHITE]), PackedByteArray([1 if matchup > 0 else 0]))


# Dove saranno sullo schermo boss e domatore quando la camera arriva dove sta
# andando: l'interfaccia ci mette le scritte, che così nascono al posto giusto
# anche mentre l'inquadratura cambia.
func _emit_anchors() -> void:
	if _camera == null or _boss == null or not is_inside_tree():
		return
	var up: Vector3 = _camera.aim().view().y
	# Dopo un colpo buono, per chi ha il volto più in basso nello schermo.
	var aside: float = 0.0
	if _boss.model().worn_body() > 0:
		aside = _boss.body().words_aside_torn if _camera.aim().origin() in [_numbers.impact_shot.origin(), _numbers.strike_shot.origin()] else 0.0
	elif _numbers != _plain and _camera.aim().origin() == _numbers.impact_shot.origin():
		aside = _boss.body().words_aside
	anchors_changed.emit(_camera.project_at_arrival(_alarm.place() + up * _boss.side) - Vector2(aside, 0.0), _camera.project_at_arrival(_tamer.home + up * _tamer.side))
	_emit_target_anchor()


# Dove ha i piedi sullo schermo chi si guarda: ventaglio e nome ci stanno accanto.
func _emit_front_anchor() -> void:
	if _camera == null or not _camera.is_inside_tree():
		return
	var feet: Vector3 = place_of(_alone if _alone != EVERYONE else _speaker)
	if _helping and _captive.is_on():
		# Dalla gola chi interviene non si vede: il menu nasce dal domatore.
		feet = _tamer.home
	elif _helping and _leash.is_on():
		# Si guarda dal suo pugno: chi interviene può essere fuori dallo schermo.
		feet = figure_of(_leash.who()).home
	if _camera.is_position_behind(feet):
		return
	var at: Vector2 = _camera.unproject_position(feet) / get_viewport().get_visible_rect().size
	if not at.is_equal_approx(_front_seen):
		_front_seen = at
		front_anchor_changed.emit(at)
		var who: DuelFigure = figure_of(_alone if _alone != EVERYONE else _speaker)
		menu_root_changed.emit(_camera.unproject_position(feet + _basis.x * who.side * _numbers.menu_from) / get_viewport().get_visible_rect().size)


# Dove sta sullo schermo la testa del bersaglio (come _emit_anchors).
func _emit_target_anchor() -> void:
	if _camera == null or not is_inside_tree():
		return
	var figure: DuelFigure = figure_of(_target)
	target_anchor_changed.emit(_camera.project_at_arrival(figure.home + figure.rush + Vector3.UP * (figure.side * 0.6)))
