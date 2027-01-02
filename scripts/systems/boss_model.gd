class_name BossModel
extends Node3D
## Il corpo del boss in 3D (tools/boss_model.py lo sforna in art/boss/, i movimenti sono in
## tools/boss_moves.py), con la massa di buio nella gabbia delle costole. Lo veste col suo shader,
## passa da un movimento all'altro e porta la mano che colpisce sul bersaglio vero. Va col tempo di
## chi lo usa (on_sim_speed_changed). Nel duello lo usa DuelBoss.
## Numeri: data/config/boss_model.tres.

## Il momento grosso di un movimento (config.strike_at): il colpo arriva, il corpo tocca terra, la
## faccia si apre. at = dove, nel mondo.
signal landed(id: StringName, at: Vector3)
## Ha cambiato corpo (chi ne ha più d'uno: body_count).
signal changed_body()
## Nella presa: la mano si è chiusa su chi c'era.
signal gripped()
## Le sue voci, per chi ne ha di sue: un suono da far partire (tono, quanto più piano in dB, da che suo secondo), e uno che si ripete,
## forte tanto (0 = spento).
signal sound_wanted(sound: SoundData, pitch: float, quieter: float, from: float)
signal sound_held(sound: SoundData, level: float)

@export var config: BossModelConfig
@export var shade_config: SpriteShadeConfig
@export var model_scene: PackedScene
@export var cloth: Texture2D
@export var body_shader: Shader
@export var shadow_shader: Shader

const IDLE: StringName = &"idle"
const TWITCH: StringName = &"twitch"
const POINT: StringName = &"point"
const POINT_LEFT: StringName = &"pointL"
const CAST: StringName = &"cast"
## Il colpo da lontano dopo il primo, per chi ce l'ha: riparte da dov'è, senza ricaricarsi.
const AGAIN: StringName = &"again"
const RUN: StringName = &"run"
const LOOM: StringName = &"loom"
const HIT: StringName = &"hit"
## La mano destra incastrata a terra: ci resta finché non lo si libera (pin). Nella tana anche la sinistra.
const STUCK: StringName = &"stuck"
const STUCK_LEFT: StringName = &"stuckL"
## Nella tana: dorme, si sveglia, cammina piano, si impenna e urla, esce dalla terra.
const ASLEEP: StringName = &"asleep"
const WAKE: StringName = &"wake"
const WALK: StringName = &"walk"
const ROAR: StringName = &"roar"
## Solo nella scena in cui entra nella tana: esce piano (una mano, poi le altre, poi il corpo), abbassa il
## volto fino a un uomo, dà l'ordine.
const ARISE: StringName = &"arise"
const BOW: StringName = &"bow"
## Chinato, studia chi ha davanti: gira in tondo.
const LEER: StringName = &"leer"
const COMMAND: StringName = &"command"
const FALL: StringName = &"fall"
const DOWNED: StringName = &"downed"
## A terra, creduto finito: il volto torna su di scatto.
const STIR: StringName = &"stir"
const RISE: StringName = &"rise"
const SPLIT: StringName = &"split"
const DIE: StringName = &"die"
## I tre colpi da vicino: ognuno con la mano sinistra (L) o destra (R); schiaccia e afferra anche
## con tutte e due (BOTH).
const SLAM: String = "slam"
## Si abbatte da sopra di sé, col braccio disteso (l'ingresso nella tana).
const CRUSH: String = "crush"
const SWEEP: String = "sweep"
const SNAP: String = "snap"
## Un pugno a terra, di quelli dati uno dietro l'altro.
const POUND: String = "pound"
## Tiene sotto la zampa il domatore (attacco speciale): gliela posa sulla testa, ce la lascia, stringe; poi la bocca.
const CARESS: StringName = &"caress"
const UNDER: StringName = &"hold"
const SQUEEZE: StringName = &"squeeze"
const MAW: String = "maw"
## Tiene qualcuno per la sciarpa: la prende, aspetta con la stoffa tesa, poi i suoi strattoni, uno dopo l'altro (sempre R).
const GRASP: StringName = &"grasp"
const LEASH: String = "leash"
const LEASH_READY: StringName = &"ready_leashR"
const YANKS: PackedStringArray = [LEASH, "tug", "hoist"]
const BOTH: String = "B"
## In agguato prima di un colpo: questo davanti al suo nome (ready_slamL, ready_cast).
const READY: String = "ready_"
## La presa: afferra, si porta al volto chi ha preso, lo guarda, lo schianta (L o R).
const GRAB: String = "grab"
## Gli si chiude addosso, per chi lo sa fare.
const ENGULF: String = "engulf"
## Gli ossi che dicono dove sono gli occhi, e le due metà del volto.
const EYE_BONES: PackedStringArray = ["eyeL", "eyeR"]
const FACE_BONES: PackedStringArray = ["maskL", "maskR"]
## Gli ossi che portano notizie dai movimenti: vedi tools/boss_moves.py.
const AIM_BONE: String = "aim"
const TARGET_BONE: String = "target"
const GLOW_BONE: String = "glow"
const HOLD_BONE: String = "hold"
## Un movimento che non si vede mai: il pugno attorno a chi è stretto e a chi è largo. Da lì si
## prendono le dita e il punto in cui si tiene.
const FISTS: StringName = &"fists"
const FIST_LOOKS: int = 5
## Di quanti gradi la mano che tiene sta di traverso, e quanto gira quando preme a terra: come in
## tools/boss_moves.py (TILT, press_turn).
const HAND_TILT: float = 14.0
const PRESS_DEGREES: float = 84.0
const CAGE_BONE: String = "cage"
## Quanti occhi ha la massa.
const CAGE_EYES: int = 7

var _skeleton: Skeleton3D
var _player: AnimationPlayer
var _mesh: MeshInstance3D
var _paint: ShaderMaterial
var _shadow: ShaderMaterial
var _sim_speed: float = 1.0
var _bones: Dictionary[String, int] = {}
## Il volto aperto: come stanno le due metà, e se resta così.
var _face_open: bool = false
var _open_turns: Array[Quaternion] = []
var _open_places: Array[Vector3] = []
## Chi colpisce o indica, nel mondo, e la mano portata fuori posto nel fotogramma prima.
var _target: Vector3 = Vector3.ZERO
var _has_target: bool = false
var _moved_hands: PackedStringArray = PackedStringArray()
var _down: bool = false
var _pinned: bool = false
## Il movimento in cui resta in agguato (vuoto = nessuno).
var _poised: StringName = &""
## Quanto è accesa la mano che minaccia (0-1), e quale (L, R o B).
var _menace: float = 0.0
var _menacing: String = ""
## Con che colore si accende la mano piantata (nero = per niente): nella tana dice che è da colpire.
var open_color: Color = Color.BLACK
## Quanto resta accesa la massa anche se non fa niente (0-1): si sta caricando.
var ember: float = 0.0
## A che velocità carica il colpo, e fino a che secondo: da lì in poi va alla sua.
var _rate: float = 1.0
var _loaded_at: float = 0.0
## Da quanto la mano è stata fermata (INF = non lo è).
var _bounced: float = INF
var _at: float = 0.0
## Da quanto si muove: la luce della massa va e viene con questo.
var _clock: float = 0.0
var _has_landed: bool = false
var _has_gripped: bool = false
var _next_twitch: float = INF
## Com'è una mano che tiene, da stretta a larga: dita, punto in cui tiene (dal polso), metà larghezza.
class Fist:
	var fingers: Dictionary[String, Quaternion] = {}
	var point: Vector3 = Vector3.ZERO
	var half: float = 0.0


## Per ogni mano grande davanti: i suoi pugni, e com'è girata quando è di piatto.
var _fists: Dictionary[String, Array] = {"FL": [], "FR": []}
var _flat_turns: Dictionary[String, Basis] = {}
## Vero se la mano va proprio sul punto dato, qualunque strada faccia il gesto: nella tana, dove il corpo
## le si mette davanti da solo.
var exact: bool = false
## Da lontano: quanti secondi passano da quando il colpo scatta a quando arriva. Lo dice chi lo fa attaccare.
var flight: float = 0.0
## Il duello è finito: le sue voci tacciono.
var quiet: bool = false
## Da fermo ogni tanto fa un gesto; in una scena no, i gesti li decide la regia.
var restless: bool = true
## Vero se le sue braccia si allungano di più: l'attacco ne prende più d'uno.
var far_reach: bool = false
## La presa in corso: verso chi guarda si gira la mano (nel mondo), quanto è grande e quanto è larga.
var hold_view: Basis = Basis.IDENTITY
var _hold_size: float = 1.35
var _hold_wide: float = 0.5
var _grip: Transform3D = Transform3D.IDENTITY
## La polvere in cui si disfa la massa quando è vinto, e da che secondo del movimento è cominciata
## la sua fine.
var _dust: BossDust
var _died_from: float = 0.0


func _ready() -> void:
	scale = Vector3.ONE * config.size
	var model: Node = model_scene.instantiate()
	add_child(model)
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for k: int in _skeleton.get_bone_count():
		_bones[_skeleton.get_bone_name(k)] = k
	_player = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	# Il tempo glielo dà chi lo usa.
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for id: String in _player.get_animation_list():
		if _loops(id):
			_player.get_animation(id).loop_mode = Animation.LOOP_LINEAR
	_shadow = ShaderMaterial.new()
	_shadow.shader = shadow_shader
	_shadow.render_priority = -1
	shade(&"shadow_reach", shade_config.shadow_reach)
	shade(&"shadow_color", shade_config.shadow_color)
	shade(&"ground_height", shade_config.ground_height)
	_mesh = model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_dress()
	_dust = BossDust.new()
	add_child(_dust)
	_dust.setup(config)
	_learn_face()
	_learn_fists()
	reset()


func _process(delta: float) -> void:
	advance(delta * _sim_speed)
	breathe(delta, not quiet)


## I suoni che si ripetono, col tempo vero; awake = falso: il gioco è fermo o lui non c'è, e tacciono.
func breathe(_seconds: float, _awake: bool) -> void:
	pass


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Avanti di tanti secondi: lo chiama lui a ogni fotogramma, o una prova che lo muove a passi.
func advance(seconds: float) -> void:
	if not _player.is_playing() and current_movement() != DIE:
		_start(resting())
	if current_movement() == IDLE and restless:
		_next_twitch -= seconds
		if _next_twitch <= 0.0:
			_start(TWITCH)
	_let_go()
	_clock += seconds
	_bounced += seconds
	_move_on(seconds)
	_light_menace(seconds)
	_finish_pose()
	var id: StringName = current_movement()
	if not _has_gripped and config.grip_at.has(id) and _at >= config.grip_at[id] - 0.001:
		_has_gripped = true
		gripped.emit()
	if not _has_landed and config.strike_at.has(id) and _at >= strike_time(id) - 0.001:
		_has_landed = true
		landed.emit(id, strike_point())


# Avanti nel movimento: finché carica un colpo va alla velocità che serve per arrivare in tempo.
func _move_on(seconds: float) -> void:
	if _rate != 1.0:
		var loading: float = minf(seconds, maxf(_loaded_at - _at, 0.0) / _rate)
		_player.speed_scale = _rate
		_player.advance(loading)
		_at += loading * _rate
		seconds -= loading
		if seconds <= 0.0:
			return
		_rate = 1.0
		_player.speed_scale = 1.0
	_player.advance(seconds)
	_at += seconds * absf(_player.speed_scale)


## Fa un movimento. I colpi da vicino si chiedono con strike.
func play(id: StringName) -> void:
	_has_target = false
	_start(id)


## A uno stacco: è già in quella posa, senza passarci.
func cut_to(id: StringName) -> void:
	_has_target = false
	_start(id, 0.0)


## Il prossimo movimento lo fa verso target (INF = verso nessuno). Chi non ha un collo da tendere non lo ascolta.
func reach_toward(_target_point: Vector3) -> void:
	pass


## Gli occhi di uno solo, se ha più facce: quella che una scena guarda da vicino.
func eyes_of_one() -> PackedVector3Array:
	return eyes()


## Fermo dov'è, subito.
func stop_here() -> void:
	_poised = &""
	cut_to(resting())


func _loops(id: String) -> bool:
	return StringName(id) in config.looping or id.begins_with(READY)


## In agguato per il colpo id ("slamL", "cast"...): ci resta finché non colpisce o non si calma. target
## serve a chi indica.
func poise(id: StringName, target: Vector3) -> void:
	_poised = StringName(READY + id)
	_start(_poised, config.poise_seconds)
	_target = target
	_has_target = true


func is_poised() -> bool:
	return not _poised.is_empty()


## Lascia l'agguato.
func calm() -> void:
	var held: bool = is_poised() and current_movement() == _poised
	_poised = &""
	if held:
		play(resting())


## Indica qualcuno (point) o gli tira da lontano (cast).
func aim(id: StringName, target: Vector3) -> void:
	_start(id)
	_target = target
	_has_target = true


## Da che parte sta un punto: la mano che ci arriva meglio.
func side_of(target: Vector3) -> String:
	return "L" if to_local(target).x > 0.0 else "R"


## Colpisce da vicino: kind = SLAM, SWEEP o SNAP, con la mano side ("L", "R", BOTH; vuoto = quella dalla
## parte del bersaglio). La mano arriva fra seconds secondi (0 = quando le viene). Dice tra quanti.
func strike(kind: String, target: Vector3, seconds: float = 0.0, side: String = "") -> float:
	var id: StringName = StringName(kind + (side if not side.is_empty() else side_of(target)))
	return _aim_in(id, target, seconds)


## A che secondo del movimento arriva quel colpo.
func strike_time(id: StringName) -> float:
	return config.strike_at[id]


## Il prossimo colpo prende tutti questi punti insieme (vuoto = uno solo). Falso se questo corpo non sa farlo da
## fermo: allora la mano segue la strada che le si dice.
func sweep_row(_points: PackedVector3Array) -> bool:
	return false


## Fra quanti secondi dal colpo la mano passa da chi sta in at (sweep_row).
func row_reaches(_at_point: Vector3) -> float:
	return 0.0


## Con che mano dà quel colpo ("FL", "FR"...; vuoto = nessuna).
func hand_of(id: StringName) -> String:
	return config.strike_hand.get(id, "")


## Tira da lontano: il colpo lascia la gabbia fra seconds secondi (0 = quando gli viene).
func cast_at(target: Vector3, seconds: float = 0.0) -> float:
	var again: bool = current_movement() in [CAST, AGAIN] and config.strike_at.has(AGAIN)
	return _aim_in(AGAIN if again else CAST, target, seconds)


func _aim_in(id: StringName, target: Vector3, seconds: float) -> float:
	var hits: float = strike_time(id)
	if seconds <= 0.0:
		aim(id, target)
		return hits
	# L'ultimo tratto è sempre alla sua velocità; il resto si stringe o si allunga, e se non basta
	# comincia già un po' caricato.
	var tail: float = minf(config.strike_tail, seconds * 0.6)
	var rate: float = (hits - tail) / (seconds - tail)
	# Chi era in agguato per questo colpo ha già il braccio carico.
	var from: float = 0.0
	var blend: float = minf(config.blend_seconds, seconds * 0.45)
	if current_movement() == StringName(READY + id):
		from = minf(config.loaded_at.get(id.trim_suffix("L").trim_suffix("R").trim_suffix(BOTH), 0.0), hits - tail - 0.01)
		rate = (hits - tail - from) / (seconds - tail)
		# Dall'agguato alla carica ci va con calma, per tutto il tempo che c'è: di fretta il braccio guizza.
		blend = maxf(blend, seconds - tail)
		# Chi afferra ha la mano a posto prima di chiuderla.
		if config.grip_at.has(id):
			blend = minf(blend, maxf(config.grip_at[id] - tail - from, 0.05) / rate)
	_poised = &""
	if rate > config.load_rate_most:
		rate = config.load_rate_most
		from = maxf(hits - tail - rate * (seconds - tail), from)
	_start(id, blend * rate)
	_player.seek(from)
	_at = from
	_rate = rate
	_loaded_at = hits - tail
	_target = target
	_has_target = true
	return seconds


## Vero mentre tiene qualcuno in mano: da quando lo afferra a poco dopo che l'ha schiantato.
func is_gripping() -> bool:
	return _has_gripped and config.grip_at.has(current_movement()) and _at < config.strike_at[current_movement()] + 0.4


## Prepara la mano per chi è largo width (unità): più grande e più aperta, entro i suoi limiti. Dice
## quanto lui va stretto di lato perché ci stia.
func fit_grip(width: float) -> float:
	var most: float = _fists["FL"][-1].half * 2.0 * config.size
	var least: float = _fists["FL"][0].half * 2.0 * config.size
	_hold_size = clampf(width / lerpf(least, most, config.grip_open), config.grip_grow.x, config.grip_grow.y)
	var tight: float = clampf(most * _hold_size / maxf(width, 0.01), config.grip_squeeze, 1.0)
	_hold_wide = clampf(inverse_lerp(least, most, width * tight / _hold_size), 0.0, 1.0)
	return tight


## Vero se sa chiudersi addosso a qualcuno con tutto il corpo.
func engulfs() -> bool:
	return false


## Chi sta per afferrare: quanto è alto il punto da cui lo tiene, e quanto è grande (unità).
func fit_prey(_up: float, _side: float) -> void:
	pass


## Quanto si stringe chi tiene (larghezza, altezza), se lo decide lui; zero = come dicono i dati del corpo.
func grip_shape() -> Vector2:
	return Vector2.ZERO


## Fra quanti secondi, da adesso, il movimento in corso sarà a quel suo secondo.
func seconds_until(moment: float) -> float:
	return maxf(minf(moment, _loaded_at) - _at, 0.0) / maxf(_rate, 0.01) + maxf(moment - maxf(_loaded_at, _at), 0.0) if _rate != 1.0 else maxf(moment - _at, 0.0)


## Dove tiene chi ha in mano (nel mondo) e quanto lo ha girato: dritto davanti a chi guarda, o steso
## sotto il palmo.
func grip() -> Transform3D:
	return _grip


## La mano che sta colpendo ("FL", "FR", "FB"), vuoto = nessuna.
func striking_arm() -> String:
	return hand_of(current_movement())


## Chi deve guardare quando non sta attaccando nessuno (nel mondo). Chi non sa girare la testa non fa niente.
func watch(_at_point: Vector3) -> void:
	pass


## Che attacco sta per fare (null = nessuno): serve a chi ne ha uno diverso per ognuno.
func announce(_attack: BossAttackData) -> void:
	pass


## Da adesso lo si guarda da eye, di colpo: serve a chi si volta verso chi guarda.
func meet_view(_eye: Vector3) -> void:
	pass


## Il bersaglio del colpo in corso si è spostato.
func retarget(target: Vector3) -> void:
	_target = target


## Vero per chi ha un modo suo di colpire da lontano: allora la luce in volo e il disegno del colpo non si
## vedono, e il duello gli dice con shoot da dove passa ogni colpo (road: una parte della strada, 0-1 -> il
## punto) e a che parte del suo tempo è (clock; meno di zero = è arrivato). stop_shots = qualcosa li ferma.
func shoots() -> bool:
	return false


func shoot(_beat: int, _road: Callable, _when: Callable, _color: Color) -> void:
	pass


func stop_shots() -> void:
	pass


## Che colore prende per un attimo chi incassa un suo colpo da lontano (trasparente = nessuno), e quante schegge saltano.
func shot_stone() -> Color:
	return Color.TRANSPARENT


func shot_chips() -> int:
	return 0


func shot_hold() -> float:
	return 0.0


## La sua regola ha un elemento (l'enigma): chi sa farlo se lo mette addosso. marked_point = dove (INF = da nessuna parte).
func mark(_color: Color) -> void:
	pass


func unmark() -> void:
	pass


func marked_point() -> Vector3:
	return Vector3.INF


## La mano è stata fermata: rimbalza indietro.
func rebound() -> void:
	_bounced = 0.0


## Vero se sta colpendo o tirando, da quando carica a quando la mano torna.
func is_striking() -> bool:
	return _has_target and config.strike_at.has(current_movement())


## Una mano resta incastrata a terra, o si libera.
func pin(on: bool) -> void:
	_pinned = on
	if not _down and not is_dying():
		play(resting())


func is_pinned() -> bool:
	return _pinned


## Quanto gli ci vuole, da adesso, per mettersi come vuole la sua regola: la scena lo aspetta.
func pin_seconds() -> float:
	return 0.0


## Una mossa gli ha preso la mano rimasta a terra: chi sa farlo se ne accorge.
func flinch(_at_point: Vector3) -> void:
	pass


## Resta con la mano side ("L" o "R") incastrata a terra in quel punto.
func hold_down(side: String, target: Vector3) -> void:
	_poised = &""
	_start(STUCK_LEFT if side == "L" else STUCK)
	_target = target
	_has_target = true


## Corre alla velocità data (nel mondo, al secondo; meno di zero = indietreggia).
func run(speed: float) -> void:
	_stride(RUN, speed / config.run_speed)


## Lo stesso, piano: una mano alla volta.
func walk(speed: float) -> void:
	_stride(WALK, speed / config.walk_speed)


func _stride(id: StringName, rate: float) -> void:
	_poised = &""
	if current_movement() != id:
		play(id)
	_player.speed_scale = rate / scale.x


## Le braccia cedono e resta a terra, finché non si chiama rise.
func fall() -> void:
	_poised = &""
	_pinned = false
	play(FALL)
	_down = true


## È già a terra, senza la caduta.
func lie() -> void:
	_poised = &""
	play(DOWNED)
	_player.advance(0.0)
	_down = true


func is_down() -> bool:
	return _down


## È vinto: le braccia si spezzano, la massa esce e si disfa, gli occhi si spengono. Se era a terra
## comincia da quando il corpo è già basso.
func die() -> void:
	_poised = &""
	_died_from = death_start()
	_has_target = false
	_pinned = false
	ember = 0.0
	_start(DIE, config.die_blend_seconds if _down or _died_from > 0.0 else -1.0)
	_player.seek(_died_from)
	_at = _died_from


## Da che secondo comincerebbe la sua fine adesso.
func death_start() -> float:
	return config.die_from_down if resting() == DOWNED else 0.0


func is_dying() -> bool:
	return current_movement() == DIE


## Quanto si è disfatta la massa (0-1), e quanti occhi si sono spenti (nove in tutto).
func cage_gone() -> float:
	return smoothstep(config.melt_at.x, config.melt_at.y, _at) if is_dying() else 0.0


func eyes_out() -> float:
	if not is_dying():
		return 0.0
	return CAGE_EYES * clampf(inverse_lerp(config.eyes_out_at.x, config.eyes_out_at.y, _at), 0.0, 1.0) + 2.0 * clampf(inverse_lerp(config.face_out_at.x, config.face_out_at.y, _at), 0.0, 1.0)


func rise() -> void:
	play(RISE)


## La faccia si apre in due, e resta aperta.
func split() -> void:
	_poised = &""
	play(SPLIT)


## Dopo quanti secondi di split arriva il momento forte.
func split_seconds() -> float:
	return config.strike_at[SPLIT]


## Quanti corpi ha, e quale si vede (chi è uno solo: sempre lo 0). wear_body lo cambia di colpo, senza scena.
func body_count() -> int:
	return 1


func worn_body() -> int:
	return 0


func wear_body(_which: int) -> void:
	pass


## Le pose in cui può stare sospeso sul bersaglio, per chi deve tenerne gli occhi nello schermo.
func looming() -> Array[StringName]:
	return [LOOM]


## E quali di quelle può prendere adesso, se sa già che attacco farà.
func looming_now() -> Array[StringName]:
	return looming()


## Vero se in quelle pose si tende verso il bersaglio: allora gli occhi stanno da quella parte, non dritti davanti.
func leans_to_target() -> bool:
	return false


## In che momenti di quella posa vanno guardati gli occhi, per sapere dove possono finire (share va da 0 a 1).
func looming_moment(pose: StringName, share: float) -> float:
	return length_of(pose) * share


## Di quanto gli occhi vanno ancora in giro in quelle pose (unità), per chi non sta mai fermo.
func eyes_wander() -> float:
	return 0.0


## Vero se adesso, col corpo che ha, sa tenere qualcuno sotto la zampa.
func captures() -> bool:
	return false


## Fa questo movimento (CARESS, UNDER, SQUEEZE) su chi sta in at, che da adesso tiene. at_once = è già in quella posa.
func keep_under(_id: StringName, _at: Vector3, _at_once: bool) -> void:
	pass


## Davanti a chi teneva, con la bocca aperta: da lì parte il morso.
func gape(_at: Vector3) -> void:
	pass


## Non lo tiene più.
func let_captive_go() -> void:
	pass


## Vero se sa tenere qualcuno per la sciarpa e tirarlo a sé.
func leashes() -> bool:
	return false


## Fa questo movimento (GRASP, LEASH_READY) verso chi sta in at, che da adesso tiene: resta piantato dov'è, girato verso di
## lui, fino a let_captive_go. at_once = è già in quella posa.
func hold_leash(_id: StringName, _at: Vector3, _at_once: bool) -> void:
	pass


## Dove stringe la stoffa, nel mondo.
func leash_point() -> Vector3:
	return throat()


## Dov'è la gola, e verso dove si apre la bocca (la punta del muso).
func mouth() -> PackedVector3Array:
	return PackedVector3Array([throat(), throat()])


## Colpisce col muso, non con una mano (chi morde davvero).
func bites() -> bool:
	return false


## Da dove esce quello che tira da lontano, nel mondo.
func throat() -> Vector3:
	return joint(CAGE_BONE)


## Da capo: in piedi, calmo, col volto chiuso.
func reset() -> void:
	_poised = &""
	_face_open = false
	_down = false
	_pinned = false
	ember = 0.0
	_bounced = INF
	_has_target = false
	_let_go()
	_skeleton.reset_bone_poses()
	_player.stop()
	_start(IDLE, 0.0)
	advance(0.0)


func resting() -> StringName:
	return DOWNED if _down else STUCK if _pinned else _poised if is_poised() else IDLE


func current_movement() -> StringName:
	return _player.current_animation if _player.is_playing() else _player.assigned_animation


## Il movimento vero, per chi sotto lo stesso nome ne ha di diversi.
func real_movement() -> StringName:
	return current_movement()


## A che secondo è del movimento.
func position_in_movement() -> float:
	return _player.current_animation_position if _player.is_playing() else _at


func movements() -> PackedStringArray:
	return _player.get_animation_list()


## Quanto dura un movimento.
func length_of(id: StringName) -> float:
	return _player.get_animation(id).length


func is_face_open() -> bool:
	return _face_open


## Quanto le due metà del volto sono lontane da dove stanno chiuse (a grandezza 1).
func face_gap() -> float:
	var gap: float = 0.0
	for bone: String in FACE_BONES:
		gap += _news(bone).distance_to(_skeleton.get_bone_rest(_bones[bone]).origin)
		gap += _skeleton.get_bone_pose_rotation(_bones[bone]).get_angle() * 0.1
	return gap


## Dove colpisce la mano adesso, nel mondo: il centro della zampata, non il polso.
func strike_point() -> Vector3:
	var id: StringName = current_movement()
	if hand_of(id).is_empty() or hand_of(id).begins_with("S"):
		return global_position
	return palm(hand_of(id))


## Il centro di una mano ("FL", "FR"...; "FB" = in mezzo alle due grandi), nel mondo.
func palm(arm: String) -> Vector3:
	if arm.ends_with(BOTH):
		return (palm("FL") + palm("FR")) * 0.5
	var hand: Transform3D = _skeleton.get_bone_global_pose(_bones["hand" + arm])
	var fingers: Vector3 = _skeleton.get_bone_global_pose(_bones["f%s1a" % arm]).origin
	return _skeleton.global_transform * fingers.lerp(hand.origin, 0.2)


func body() -> MeshInstance3D:
	return _mesh


## Le ossa (per BossHand, che ne usa un braccio solo).
func skeleton() -> Skeleton3D:
	return _skeleton


## Come stanno le dita di quella mano quando tiene qualcosa largo wide (0-1): osso → rotazione.
func fist(arm: String, wide: float) -> Dictionary[String, Quaternion]:
	return (_fists[arm][roundi(wide * (FIST_LOOKS - 1))] as Fist).fingers


## Dove sono gli occhi, nel mondo.
func eyes() -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	for bone: String in EYE_BONES:
		out.append(joint(bone))
	return out


## Dov'è adesso un osso, nel mondo.
func joint(bone: String) -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_bones[bone]).origin


## Quanto è accesa la massa nella gabbia (0-1).
func glow() -> float:
	return _news(GLOW_BONE).y


## Quanti triangoli si disegnano.
func triangles() -> int:
	var count: int = 0
	for surface: int in _mesh.mesh.get_surface_count():
		count += (_mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return count


## Un numero dello shader del corpo.
func paint(what: StringName, value: Variant) -> void:
	_paint.set_shader_parameter(what, value)


## Il rilievo su cui sta: l'ombra ci si posa sopra.
func teach(terrain: TerrainData) -> void:
	TerrainData.teach(terrain, _shadow)


## Un numero dello shader dell'ombra.
func shade(what: StringName, value: Variant) -> void:
	_shadow.set_shader_parameter(what, value)


func _start(id: StringName, blend: float = -1.0) -> void:
	# Chi si alza o ricomincia ad agire non è più a terra; chi ha aperto la faccia la tiene aperta.
	if id != DOWNED and id != FALL and id != HIT and id != STIR:
		_down = false
	if current_movement() == SPLIT and _at >= config.strike_at.get(SPLIT, INF):
		_face_open = true
	if id == IDLE:
		_next_twitch = randf_range(config.twitch_every.x, config.twitch_every.y)
	_rate = 1.0
	_player.speed_scale = 1.0
	_player.play(id, blend if blend >= 0.0 else config.blends.get(id, config.blend_seconds))
	if not _loops(id):
		_player.seek(0.0)
	_at = 0.0
	_has_landed = false
	_has_gripped = false


# Quello che il movimento non sa: la mano sul bersaglio vero, il volto aperto, la massa accesa.
func _finish_pose() -> void:
	if _face_open and current_movement() != SPLIT:
		# Chi apre la maschera per guardare, se l'ha già aperta la richiude e la riapre.
		var share: float = 1.0 - clampf(_news(GLOW_BONE).x, 0.0, 1.0)
		for k: int in FACE_BONES.size():
			var rest: Transform3D = _skeleton.get_bone_rest(_bones[FACE_BONES[k]])
			_skeleton.set_bone_pose_rotation(_bones[FACE_BONES[k]], rest.basis.get_rotation_quaternion().slerp(_open_turns[k], share))
			_skeleton.set_bone_pose_position(_bones[FACE_BONES[k]], rest.origin.lerp(_open_places[k], share))
	var weight: float = _news(AIM_BONE).y
	if _has_target and maxf(weight, _news(AIM_BONE).x) > 0.001 and not hand_of(current_movement()).is_empty():
		var arm: String = hand_of(current_movement())
		for each: String in ["FL", "FR"] if arm.ends_with(BOTH) else [arm]:
			_reach(each, weight)
	paint(&"cage_glow", maxf(maxf(glow(), ember), config.cage_rest * (0.8 + 0.2 * sin(_clock * TAU / config.cage_rest_seconds))) * config.cage_glow)
	var gone: float = cage_gone()
	paint(&"cage_gone", gone)
	paint(&"eyes_out", eyes_out())
	# Mentre si disfa si allarga a terra.
	_skeleton.set_bone_pose_scale(_bones[CAGE_BONE], Vector3.ONE.lerp(config.melt_shape, gone))
	_dust.show_at(_at - config.melt_at.x if is_dying() else -1.0, joint(CAGE_BONE))
	paint(&"cage_at", joint(CAGE_BONE))
	paint(&"menace_a", _menace_at("L" if _menacing != "R" else "R"))
	paint(&"menace_b", _menace_at("R") if _menacing == BOTH else Vector4.ZERO)


# Dov'è la mano grande che minaccia da quella parte (nel mondo), e quanto è accesa.
func _menace_at(side: String) -> Vector4:
	if _menace <= 0.0:
		return Vector4.ZERO
	var at: Vector3 = joint("handF" + side)
	return Vector4(at.x, at.y, at.z, _menace)


# Si accende in agguato e resta accesa finché il colpo non arriva.
func _light_menace(delta: float) -> void:
	var id: String = String(current_movement())
	var waits: bool = is_poised() and id == String(_poised)
	var arm: String = hand_of(StringName(id.trim_prefix(READY)))
	var on: bool = arm.begins_with("F") and (waits or (_menace > 0.0 and is_striking() and not _has_landed and not _has_gripped))
	if open_color != Color.BLACK:
		var stuck: bool = _has_target and id in [String(STUCK), String(STUCK_LEFT)]
		if stuck or on:
			paint(&"menace_color", Vector3(open_color.r, open_color.g, open_color.b) if stuck else config.menace_color * config.menace_strength)
		on = on or stuck
	if on:
		_menacing = arm.right(1)
	_menace = move_toward(_menace, 1.0 if on else 0.0, delta / maxf(config.menace_seconds, 0.01))


## Che posto occupa adesso, nel mondo, a pezzi (come SightLine.boxes_of): per chi deve girargli attorno.
func solids() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for k: int in _skeleton.get_bone_count():
		var parent: int = _skeleton.get_bone_parent(k)
		# Le ossa attaccate alla radice portano notizie, non corpo; dita e occhi stanno già dentro gli altri pezzi.
		if parent < 0 or _skeleton.get_bone_parent(parent) < 0:
			continue
		var from: Vector3 = _skeleton.global_transform * _skeleton.get_bone_global_pose(parent).origin
		var to: Vector3 = _skeleton.global_transform * _skeleton.get_bone_global_pose(k).origin
		if from.distance_to(to) > config.solid_least:
			out.append(SightLine.limb(from, to, config.solid_wide))
	return out


func _news(bone: String) -> Vector3:
	return _skeleton.get_bone_pose_position(_bones[bone])


# Porta la mano dal punto del movimento a quello vero, tanto quanto dice weight.
func _reach(arm: String, weight: float) -> void:
	var shoulder: Vector3 = _skeleton.get_bone_global_pose(_bones["arm" + arm]).origin
	var wrist: Vector3 = _skeleton.get_bone_global_pose(_bones["hand" + arm]).origin
	var there: Vector3 = _skeleton.global_transform.affine_inverse() * _target
	var planned: Vector3 = _news(TARGET_BONE)
	if arm.begins_with("S"):
		# Una mano piccola indica: conta il verso, non il punto.
		var turn: Quaternion = Quaternion((planned - shoulder).normalized(), (there - shoulder).normalized())
		var most: float = deg_to_rad(config.point_degrees)
		turn = Quaternion.IDENTITY.slerp(turn, weight * minf(1.0, most / maxf(turn.get_angle(), 0.001)))
		_put_hand(arm, shoulder + turn * (wrist - shoulder), Basis(turn))
		return
	var to: Vector3 = wrist + (there - planned) * weight
	if exact and not config.grip_at.has(current_movement()):
		# Le nocche sul punto: il polso sta dietro, dalla parte della spalla.
		var knuckles: Vector3 = _skeleton.get_bone_global_pose(_bones["f%s1a" % arm]).origin - wrist
		var turned: float = Vector2(there.x - shoulder.x, there.z - shoulder.z).angle_to(Vector2(wrist.x - shoulder.x, wrist.z - shoulder.z))
		to = wrist.lerp(there - Basis(Vector3.UP, turned) * (knuckles * Vector3(0.8, 0.0, 0.8)) + Vector3.UP * config.wrist_height, weight)
	# La mano che cala cresce, attorno al suo centro e non al polso.
	var holds: bool = config.grip_at.has(current_movement())
	var grown: float = lerpf(1.0, _hold_size if holds else (config.pound_grow if String(current_movement()).begins_with(POUND) else config.strike_grow), maxf(weight, _news(AIM_BONE).x))
	var hold: Vector3 = _news(HOLD_BONE)
	var flat_turn: Basis = Basis.IDENTITY
	if holds:
		# Di piatto dietro a chi tiene, rivolta a chi guarda: così le dita gli girano attorno, mai dentro.
		var seen: Basis = _skeleton.global_basis.orthonormalized().inverse() * hold_view
		flat_turn = seen * Basis(Vector3.RIGHT, deg_to_rad(PRESS_DEGREES * hold.y)) * Basis(Vector3.BACK, deg_to_rad(-HAND_TILT if arm == "FL" else HAND_TILT))
		to = wrist.lerp(there - flat_turn * _grip_point(arm) * grown, weight)
	else:
		to -= (_skeleton.get_bone_global_pose(_bones["f%s1a" % arm]).origin - wrist) * Vector3(0.8, 0.0, 0.8) * (grown - 1.0)
	if _bounced < config.bounce_seconds:
		# Su e indietro, di colpo, poi ricade.
		var share: float = _bounced / config.bounce_seconds
		var kick: float = sin(PI * sqrt(share)) * weight
		to += (Vector3.UP * config.bounce.y + (shoulder - to).slide(Vector3.UP).normalized() * config.bounce.x) * kick
	# Troppo lontano: la mano batte sulla strada, alla stessa altezza.
	var longest: float = _length("fore" + arm) + _length("hand" + arm)
	longest *= (config.grip_stretch if holds else (config.far_stretch if far_reach else config.stretch)) * 0.98
	var flat: Vector3 = Vector3(to.x - shoulder.x, 0.0, to.z - shoulder.z)
	var most_flat: float = sqrt(maxf(longest * longest - pow(to.y - shoulder.y, 2.0), 0.01))
	if flat.length() > most_flat:
		flat = flat.normalized() * most_flat
		to = Vector3(shoulder.x + flat.x, to.y, shoulder.z + flat.z)
	var before: Vector2 = Vector2(wrist.x - shoulder.x, wrist.z - shoulder.z)
	_put_hand(arm, to, Basis(Vector3.UP, -before.angle_to(Vector2(flat.x, flat.z))))
	if holds:
		_close_on(arm, flat_turn, hold)
	_skeleton.set_bone_pose_scale(_bones["hand" + arm], Vector3.ONE * grown)
	if holds:
		var around: Basis = hold_view * Basis(Vector3.RIGHT, deg_to_rad(PRESS_DEGREES * hold.y)) * hold_view.inverse()
		var at: Vector3 = _skeleton.get_bone_global_pose(_bones["hand" + arm]).origin + flat_turn * _grip_point(arm) * grown
		_grip = Transform3D(around, _skeleton.global_transform * at)


# Gira la mano di piatto e le chiude le dita attorno a chi tiene.
func _close_on(arm: String, flat_turn: Basis, hold: Vector3) -> void:
	var id: int = _bones["hand" + arm]
	var parent: Basis = _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(id)).basis.orthonormalized()
	var turn: Quaternion = (parent.inverse() * flat_turn * _flat_turns[arm]).get_rotation_quaternion()
	_skeleton.set_bone_pose_rotation(id, _skeleton.get_bone_pose_rotation(id).slerp(turn, clampf(hold.z, 0.0, 1.0)))
	if hold.x <= 0.0:
		return
	var at: float = _hold_wide * (FIST_LOOKS - 1)
	var k: int = mini(int(at), FIST_LOOKS - 2)
	var tight: Fist = _fists[arm][k]
	var loose: Fist = _fists[arm][k + 1]
	for finger: String in tight.fingers:
		var closed: Quaternion = tight.fingers[finger].slerp(loose.fingers[finger], at - k)
		_skeleton.set_bone_pose_rotation(_bones[finger], _skeleton.get_bone_pose_rotation(_bones[finger]).slerp(closed, clampf(hold.x, 0.0, 1.0)))


func _grip_point(arm: String) -> Vector3:
	var at: float = _hold_wide * (FIST_LOOKS - 1)
	var k: int = mini(int(at), FIST_LOOKS - 2)
	return (_fists[arm][k] as Fist).point.lerp((_fists[arm][k + 1] as Fist).point, at - k)


# Le mani che tengono, una volta sola: le dice il movimento FISTS.
func _learn_fists() -> void:
	_player.play(FISTS, 0.0)
	for k: int in FIST_LOOKS:
		_player.seek(float(k) / (FIST_LOOKS - 1), true)
		var left: Vector3 = _news(TARGET_BONE) - _skeleton.get_bone_global_pose(_bones["handFL"]).origin
		for arm: String in _fists:
			var fist: Fist = Fist.new()
			fist.point = left * Vector3(1.0 if arm == "FL" else -1.0, 1.0, 1.0)
			fist.half = _news(HOLD_BONE).x
			for finger: int in 5:
				for part: String in ["a", "b"]:
					var bone: String = "f%s%d%s" % [arm, finger, part]
					fist.fingers[bone] = _skeleton.get_bone_pose_rotation(_bones[bone])
			_fists[arm].append(fist)
			_flat_turns[arm] = _skeleton.get_bone_global_pose(_bones["hand" + arm]).basis.orthonormalized()


# Due ossa che tengono la loro misura, il gomito dalla parte in cui già era: è lo stesso conto di
# arm_to in tools/boss_moves.py.
func _put_hand(arm: String, wrist: Vector3, turn: Basis) -> void:
	var ids: Array[int] = [_bones["arm" + arm], _bones["fore" + arm], _bones["hand" + arm]]
	var now: Array[Transform3D] = []
	for id: int in ids:
		now.append(_skeleton.get_bone_global_pose(id))
	var shoulder: Vector3 = now[0].origin
	var upper: float = _length("fore" + arm)
	var fore: float = _length("hand" + arm)
	var far: float = shoulder.distance_to(wrist)
	var pull: float = maxf(1.0, far / ((upper + fore) * 0.995))
	upper *= pull
	fore *= pull
	far = maxf(far, absf(upper - fore) * 1.02)
	var line: Vector3 = (wrist - shoulder).normalized()
	var angle: float = clampf((upper * upper + far * far - fore * fore) / (2.0 * upper * far), -1.0, 1.0)
	var side: Vector3 = turn * (now[1].origin - shoulder)
	side = (side - line * side.dot(line)).normalized()
	var elbow: Vector3 = shoulder + (line * angle + side * sqrt(1.0 - angle * angle)) * upper
	var plane: Vector3 = side.cross(line)
	var old_plane: Vector3 = (now[1].origin - shoulder).cross(now[2].origin - shoulder)
	var bases: Array[Basis] = [
		_frame(elbow - shoulder, plane) * _frame(now[1].origin - shoulder, old_plane).transposed() * now[0].basis,
		_frame(wrist - elbow, plane) * _frame(now[2].origin - now[1].origin, old_plane).transposed() * now[1].basis,
		turn * now[2].basis]
	var parent: Basis = _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(ids[0])).basis
	for k: int in ids.size():
		_skeleton.set_bone_pose_rotation(ids[k], (parent.inverse() * bases[k]).get_rotation_quaternion())
		if k > 0:
			_skeleton.set_bone_pose_position(ids[k], _skeleton.get_bone_rest(ids[k]).origin * pull)
		parent = bases[k]
	_moved_hands.append(arm)


# Il braccio portato fuori posto torna della sua misura: il resto lo rimette il movimento.
func _let_go() -> void:
	for arm: String in _moved_hands:
		for part: String in ["fore", "hand"]:
			var id: int = _bones[part + arm]
			_skeleton.set_bone_pose_position(id, _skeleton.get_bone_rest(id).origin)
			_skeleton.set_bone_pose_scale(id, Vector3.ONE)
	_moved_hands.clear()


func _length(bone: String) -> float:
	return _skeleton.get_bone_rest(_bones[bone]).origin.length()


func _frame(way: Vector3, across: Vector3) -> Basis:
	var y: Vector3 = way.normalized()
	var x: Vector3 = (across - y * across.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


# Come stanno le due metà del volto quando è aperto: lo dice la fine del movimento.
func _learn_face() -> void:
	_player.play(SPLIT)
	_player.seek(_player.get_animation(SPLIT).length, true)
	for bone: String in FACE_BONES:
		_open_turns.append(_skeleton.get_bone_pose_rotation(_bones[bone]))
		_open_places.append(_skeleton.get_bone_pose_position(_bones[bone]))


func _dress() -> void:
	_paint = ShaderMaterial.new()
	_paint.shader = body_shader
	paint(&"cloth", cloth)
	for what: StringName in [&"light_from", &"tone_dark", &"tone_middle", &"tone_light", &"steps", &"rim_color", &"rim_strength", &"rim_from", &"eye_boost", &"cage_color"]:
		paint(what, config.get(what))
	paint(&"cage_reach", config.cage_reach * config.size)
	paint(&"menace_color", config.menace_color * config.menace_strength)
	paint(&"menace_reach", config.menace_reach * config.size)
	_paint.next_pass = _shadow
	_mesh.material_override = _paint
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# L'ombra finisce lontano dal corpo: senza margine sparirebbe quando lui esce dallo schermo.
	_mesh.extra_cull_margin = 4.0


## Quello che appoggia a terra (vuoto = non serve saperlo), e l'altezza sotto cui è appoggiato.
func soles() -> PackedStringArray:
	return PackedStringArray()


func sole_height(_foot: String) -> float:
	return 0.0
