class_name DuelCaptive
extends RefCounted
## L'attacco speciale di chi si porta via il domatore (docs/superpowers/specs/2026-12-29-padrone-a-cuccia-design.md).
## Quando si annuncia arriva piano, gli posa la zampa sulla testa; un nero, e il domatore è dalla sua parte della
## radura, sotto la zampa, con la squadra lontana. Ci resta per tutto il giro. Se il boss va a terra è libero; se no
## stringe, lo piega e gli apre la bocca davanti: si sceglie chi interviene guardando da dentro la gola.
## Come DuelMoments è un pezzo del regista, non un sistema a parte. Vale per ogni attacco con captures acceso e ogni
## corpo che lo sa fare (BossModel.captures). Numeri in data/config/duel_stage.tres, gruppo "Sotto la zampa": le
## inquadrature lì sono contate da lui, col boss davanti (look_at: di lato, in alto, verso il boss; turn: 0 = di fianco).

const Kind = DuelSparks.Kind

var stage: DuelStage

## Vero da quando il nero lo porta via a quando torna al suo posto.
var _on: bool = false
## L'avviso si è spento: se in questo fotogramma non comincia l'attacco, è libero.
var _slipping: bool = false
## Vero dalla prima volta che lo si è visto arrivare: le altre volte la scena è più corta.
var _seen: bool = false
## Si sta avvicinando: a che velocità, e da dove a dove (distanza dal domatore).
var _walks: float = 0.0
var _far: Vector2 = Vector2.ZERO
var _place: Vector3 = Vector3.ZERO
var _own: Vector3 = Vector3.ZERO
## L'inquadratura dalla gola: si prende una volta, se no respirerebbe con lui.
var _throat: DuelShot
var _scene: int = 0


func _init(director: DuelStage) -> void:
	stage = director


## Un duello nuovo: niente resta di quello di prima.
func rest() -> void:
	_on = false
	stage.captive_changed.emit(false)
	_slipping = false
	_seen = false
	_walks = 0.0
	_throat = null
	_scene += 1


## Vero se quest'attacco si porta via il domatore, con questo corpo.
func takes(attack: BossAttackData) -> bool:
	return attack != null and attack.captures and stage.boss_figure().model().captures()


## Vero finché il domatore è sotto la zampa.
func is_on() -> bool:
	return _on


## Dove sta il domatore quando è sotto la zampa: di fianco alla strada di chi corre addosso al boss.
func place() -> Vector3:
	var config: DuelStageConfig = stage.numbers()
	return config.boss_at - config.line().rotated(Vector3.UP, deg_to_rad(config.captive_turn)) * config.captive_near


func _tamer() -> DuelTamer:
	return stage.figure_of(DuelStage.TAMER) as DuelTamer


# --- Un turno prima: arriva, e se lo porta via ---

func take() -> void:
	var config: DuelStageConfig = stage.numbers()
	_scene += 1
	_own = _tamer().home if not _on else _own
	_show_fruits(false)
	_place = place()
	_slipping = false
	stage.darken(config.special_dark, config.captive_come * 0.6)
	stage.light_eyes(config.roar_eyes, config.captive_come * 0.6)
	var at: float = 0.0
	if not _seen:
		_seen = true
		_come()
		at = config.captive_come
	_at(at, _caress)
	_at(at + config.captive_caress, _carry_off)
	stage.occupy(at + config.captive_caress + config.captive_rest)


# Da adesso, se intanto non è successo altro.
func _at(seconds: float, what: Callable) -> void:
	var scene: int = _scene
	if seconds <= 0.0:
		what.call()
		return
	stage.later(seconds, func() -> void:
		if scene == _scene:
			what.call())


# Campo largo, di fianco: lui da solo, e il boss che gli viene incontro piano.
func _come() -> void:
	var config: DuelStageConfig = stage.numbers()
	_blink()
	_far = Vector2(config.captive_from, config.captive_near + 1.2)
	_walks = config.captive_walk
	_stand_off(_far.x)
	stage.boss_figure().walks(_walks)
	stage.clear_ground(DuelStage.TAMER)
	var wide: DuelShot = _framed(config.captive_come_shot, _own)
	_cut_to(wide)
	stage.look(config.pushed(wide, config.captive_push), config.captive_come * 1.3, DuelStage.TAMER)
	stage.only(DuelStage.TAMER, 0.0)
	stage.boss_growled.emit()


# Alle spalle di lui: la zampa si alza e gli si posa sulla testa; la camera sale piano verso le due facce.
func _caress() -> void:
	var config: DuelStageConfig = stage.numbers()
	_walks = 0.0
	_blink()
	_stand_off(config.captive_near)
	stage.boss_figure().keep_under(BossModel.CARESS, _own, true)
	stage.clear_ground(DuelStage.TAMER)
	_cut_to(_framed(config.captive_back_shot, _own))
	stage.look(_framed(config.captive_side_shot, _own), config.captive_caress, DuelStage.TAMER)
	stage.only(DuelStage.TAMER, 0.0)
	_tamer().under_paw = true
	_at(config.captive_touch, func() -> void:
		_tamer().jounce(config.captive_nudge.x, config.captive_nudge.y)
		stage.quake(config.captive_shake))


# Nero secco. Quando torna la luce sono dall'altra parte, lontano dalla squadra.
func _carry_off() -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.screen_blinked.emit(config.captive_dark.x, config.captive_dark.y, false)
	_on = true
	stage.captive_changed.emit(true)
	_show_fruits(true)
	stage.boss_figure().rush = Vector3.ZERO
	_put(_place)
	stage.boss_figure().keep_under(BossModel.UNDER, _place, true)
	stage.look(order_view(), 0.0)
	stage.only(DuelStage.EVERYONE, 0.0)
	stage.refresh_target()


# Il boss a tanta distanza dal domatore, davanti a lui.
func _stand_off(far: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.boss_figure().rush = _own + config.line() * far - config.boss_at


# Il domatore è lì, senza averci messo un passo, e guarda il boss.
func _put(at: Vector3) -> void:
	var figure: DuelTamer = _tamer()
	figure.home = at
	figure.feet = at
	var way: Vector3 = stage.numbers().boss_at - at
	figure.model().face_now(Vector2(way.x, way.z))
	figure.pose()
	stage.tamer_moved()


func advance(delta: float) -> void:
	if _walks > 0.0:
		_far.x = maxf(_far.x - _walks * delta, _far.y)
		_stand_off(_far.x)
	if _slipping:
		release()


# --- È libero ---

## L'avviso si è spento: o attacca adesso, o ha perso l'attacco.
func warning_off() -> void:
	if _on:
		_slipping = true
	elif _walks > 0.0 or _tamer().under_paw:
		release()


## Un nero, e il domatore è di nuovo al suo posto.
func release() -> void:
	var config: DuelStageConfig = stage.numbers()
	_slipping = false
	_walks = 0.0
	_throat = null
	_scene += 1
	stage.screen_blinked.emit(config.captive_dark.x * 0.6, config.captive_dark.y, false)
	_on = false
	stage.captive_changed.emit(false)
	_show_fruits(true)
	_tamer().under_paw = false
	_tamer().bow(0.0, 0.0)
	stage.boss_figure().rush = Vector3.ZERO
	stage.boss_figure().let_captive_go()
	_put(_own)
	stage.only(DuelStage.EVERYONE, 0.0)
	stage.refresh_target()


# --- Il suo turno ---

## Le dita stringono, lui si piega, la bocca si apre: poi si guarda da lì dentro.
func squeeze() -> void:
	var config: DuelStageConfig = stage.numbers()
	_show_fruits(false)
	_slipping = false
	_scene += 1
	stage.darken(1.0, config.captive_squeeze)
	_blink()
	_cut_to(_framed(config.captive_squeeze_shot, _place))
	stage.look(config.pushed(_framed(config.captive_squeeze_shot, _place), config.captive_push), config.captive_squeeze + config.captive_gape, DuelStage.TAMER)
	stage.only(DuelStage.TAMER, 0.0)
	stage.boss_figure().keep_under(BossModel.SQUEEZE, _place, false)
	_at(config.captive_bend.x, func() -> void:
		_tamer().bow(config.captive_bow, config.captive_bend.y)
		stage.quake(config.captive_shake))
	_at(config.captive_squeeze, func() -> void:
		stage.boss_figure().gape(_place)
		stage.boss_roared.emit())
	_at(config.captive_squeeze + config.captive_gape, func() -> void:
		_blink()
		stage.look(throat_view(), 0.0)
		# Il velo dell'allarme è già nero: qui dentro la radura resta accesa, se no i denti non si vedono.
		stage.darken(config.captive_throat_dark, 0.0)
		stage.only(DuelStage.TAMER, 0.0))
	stage.occupy(config.captive_squeeze + config.captive_gape + 0.05)


## Si è scelto chi interviene (o nessuno): si esce dalla gola, di fianco, dove si vedono i denti e lui.
func answered() -> void:
	_blink()
	_throat = null
	_cut_to(blow_view())
	stage.look(stage.numbers().pushed(blow_view(), stage.numbers().captive_push), stage.numbers().captive_strike, DuelStage.TAMER)
	stage.darken(1.0, 0.0)


## Il morso è passato: un attimo per vederlo, poi il nero.
func bitten() -> void:
	var config: DuelStageConfig = stage.numbers()
	_at(config.captive_linger, func() -> void:
		release()
		# Era il suo turno: si torna a guardare la squadra intera, col domatore al suo posto.
		stage.look(stage.everyone_shot(), 0.0))
	stage.occupy(config.captive_linger + config.captive_dark.x + config.captive_dark.y)


# --- Da dove lo si guarda ---

## Quando tocca a lui dare un ordine: lui, la zampa, e in fondo la squadra.
func order_view() -> DuelShot:
	return _framed(stage.numbers().captive_order_shot, _place)


## La stessa cosa mentre si sceglie l'ordine: si vedono tutti, sporti verso di lui.
func choice_view() -> DuelShot:
	return stage.numbers().leaning(_place)


## Il morso, di fianco.
func blow_view() -> DuelShot:
	return _framed(stage.numbers().captive_blow_shot, _place)


## Da dentro la gola: i denti attorno, e lui in mezzo.
func throat_view() -> DuelShot:
	if _throat == null:
		var config: DuelStageConfig = stage.numbers()
		var ends: PackedVector3Array = stage.boss_figure().model().mouth()
		var way: Vector3 = (_place - config.boss_at).normalized()
		var eye: Vector3 = ends[0].lerp(ends[1], config.captive_throat.z) + Vector3.UP * config.captive_throat.y + way.cross(Vector3.UP) * config.captive_throat.x
		_throat = DuelDarkScenes.seen_from(eye, _place + Vector3.UP * config.captive_throat_aim, config.captive_throat_fov, config.captive_throat_roll)
	return _throat


# Un'inquadratura contata da chi sta in at, col boss davanti.
func _framed(shot: DuelShot, at: Vector3) -> DuelShot:
	var boss: Vector3 = stage.numbers().boss_at
	var way: Vector3 = (boss - at) * Vector3(1.0, 0.0, 1.0)
	way = way.normalized()
	var across: Vector3 = way.cross(Vector3.UP)
	var out: DuelShot = shot.duplicate() as DuelShot
	out.source = shot
	out.look_at = at + across * shot.look_at.x + Vector3.UP * shot.look_at.y + way * shot.look_at.z
	out.turn = shot.turn + rad_to_deg(atan2(across.x, across.z))
	return out


# Quello che gli attacchi base coi frutti hanno lasciato sul campo si vede solo nel giro: da così vicino
# coprirebbe lui e la bocca.
func _show_fruits(shown: bool) -> void:
	stage.fruit_view().visible = shown


# Uno stacco vero: la camera è già lì, e da lì può ripartire.
func _cut_to(shot: DuelShot) -> void:
	stage.look(shot, 0.0, DuelStage.TAMER)
	stage.camera().advance(0.0)


func _blink() -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.screen_blinked.emit(config.blink_shut, config.blink_opens, false)
