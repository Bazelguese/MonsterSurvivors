class_name CardScene
extends Node
## Il regista delle carte del level-up (docs/superpowers/specs/2026-12-29-carte-dove-si-gioca-design.md): il gioco
## è già fermo e la telecamera scende in mezzo all'orda, accanto a chi riceve la carta guardata; se se ne guarda
## un'altra va da quell'altro. Le carte ci sono da subito: non si aspetta mai la telecamera. Presa una carta, chi
## la riceve esulta e si torna a giocare. Solo segnali e conti, tempo vero.
## Gira anche la mossa da imparare, che il mostro prova lì dov'è (MoveTrial): dentro le carte, o da sola; il patto
## (PactFilm) e i premi delle roccaforti (PrizeFilm).
## plays spento, o senza config: le due schermate restano quelle coi raggi.

## La scena c'è, dalla prima carta fino a quando si torna (schermata delle carte, interfaccia).
signal filming_changed(active: bool)
## La cornice c'è e l'interfaccia no: come filming_changed, ma se intanto si apre la mossa da imparare no.
signal framing_changed(active: bool)
## Chi disegna nel mondo si nasconde.
signal staged_changed(active: bool)
## Al Tempo: il gioco resta fermo, anche un attimo dopo l'ultima carta.
signal held_changed(active: bool)
## Alla Squadra: chi riceve questa carta (risponde con cast_told); da che parte lo si guarda; ed esulta; e la fine.
signal cast_wanted(card: CardData, turn: float, config: CardSceneConfig)
signal cast_seen(turn: float, tint: Color)
signal cast_cheered
signal cast_released
## Al domatore: la carta era sua.
signal tamer_cheered
## Al domatore: cosa guarda (Vector3.INF = finita), di quanto si vede farsi da parte.
signal watch_wanted(look: Vector3, aside: Vector2)
## Alla telecamera.
signal framed(look: Vector3, tilt: float, turn: float, distance: float, lens: float)
signal released(turn: float, at_once: bool)
## A orda e filtro.
signal shot_framed(points: PackedVector2Array, pad: float)
signal darkened(amount: float, dawn: float)
signal lit(spots: PackedVector3Array, glows: PackedVector3Array)
## A chi disegna erba e cespugli.
signal grass_parted(at: Vector2, way: Vector2, radius: float, amount: float)
## Alla schermata: il lampo di chi prende la carta (0-1).
signal flashed(amount: float)

# --- La mossa da imparare (MoveTrial) ---
## C'è una mossa in prova: le altre schermate si nascondono, e il fantasma della mira la disegna intera. lasting =
## quanto resta al più un disegno, pace = quanto va piano.
signal trial_changed(active: bool, lasting: float, pace: float)
## Alla Squadra: chi la prova (risponde con cast_told); il gesto; dove si vede; il balzo indietro; chi ci sta in mezzo.
signal trial_wanted(monster: int, config: CardSceneConfig)
signal trial_acted(move: TechniqueData, seconds: Vector3)
signal trial_posed(at: Vector2, lift: float, looks_right: bool)
signal trial_leapt(seconds: float)
signal lane_told(from: Vector2, to: Vector2)
## Al fantasma: la mossa parte (null = via tutto). picks = chi prende un colpo a testa.
signal trial_drawn(move: TechniqueData, origin: Vector2, a: Vector2, b: Vector2, picks: PackedVector2Array)
## Al suono, la prima volta: come un lancio vero.
signal trial_sounded(slot: int, move: TechniqueData, origin: Vector2, a: Vector2, b: Vector2)
## A chi disegna attorno al domatore: dove si vede.
signal trial_tamer_moved(at: Vector3)
## All'orda: chi c'è (risponde con crowd_told), chi lampeggia adesso; e all'orda e al filtro, cosa si guarda.
signal crowd_wanted
signal crowd_flashed(numbers: PackedInt32Array)
signal trial_framed(points: PackedVector2Array, pad: float)
## Alla Bardatura, se è il mostro cavalcato a provarla: si muove anche a gioco fermo.
signal steed_paced(sim_speed: float)

# --- Il patto (PactFilm) ---
## Alla schermata: la scena si gira (o no); le scritte si possono leggere; il nome di chi è libera ("" = via).
signal pact_filmed_changed(active: bool)
signal pact_ready_changed(active: bool)
signal pact_named(text: String, tones: EnamelTones)
## A EliteReturn: serve questa creatura (risponde con creature_told; -1 = finito); cosa guarda e da che parte sta
## meglio; è libera o di nuovo corrotta; si vede o no; dove sono i suoi occhi adesso (risponde con eye_told).
signal creature_wanted(elite: int)
signal creature_led(look: Vector2, by_eye: bool)
signal creature_freed(free: bool, at_once: bool)
signal creature_shown(active: bool)
signal eye_wanted
## Lo strappo, a chi ne ha bisogno: i sei punti (su uno schermo di 1920 x 1080), fin dove è sceso, quanto pesano le due
## tinte, i colori di lei, da quanto dura. Senza punti = non c'è più.
signal torn(points: PackedVector2Array, tip: float, force: float, tones: EnamelTones, clock: float)
## Al fondale: dove sta.
signal wall_placed(place: Transform3D)
## Alla Squadra: questi mostri in fila (risponde con row_told; nessuno = via tutti); dove e verso chi guardano; quale è
## in luce; chi se ne va (-1 = nessuno).
signal row_wanted(monsters: PackedInt32Array, config: PactFilmConfig)
signal row_placed(spots: PackedVector2Array, toward: Vector2, turn: float)
signal row_lit(index: int)
signal row_left(index: int)
## Al domatore: tende la mano; la sua luce è di questo colore (quota 0 = la sua).
signal hand_offered(active: bool)
signal tamer_lit(color: Color, share: float)
signal sound_wanted(sound: SoundData)
## All'orda: quanto sta largo chi è davanti a chi si guarda, e da quanto dietro conta come davanti.
signal front_cleared(clear: float, front_gap: float)

# --- I premi delle roccaforti (PrizeFilm) ---
## Alla schermata: la scena si gira (o no); le scritte si possono leggere; la luce è arrivata, il premio si può dare.
signal prize_filmed_changed(active: bool)
signal prize_ready_changed(active: bool)
signal prize_given
## La luce, a ogni fotogramma (null = spenta).
signal prize_lit(glow: PrizeGlow)
## Alla Squadra: tutti attorno alla luce (risponde con circle_told); i posti di chi aspetta; chi viene avanti (-1 =
## nessuno) e se si può scegliere; chi prova le mosse, da solo (-1 = ha finito); esulta; si riparte da lì.
signal circle_wanted(config: PrizeFilmConfig)
signal circle_placed(seats: PackedVector2Array, home: Vector2, turn: float)
signal circle_called(monster: int, front: Vector2, can: bool)
signal circle_tried(monster: int)
signal circle_cheered(monster: int)
## Il mostro che è davanti è coperto dal suo corpo di luce: il suo non si vede.
signal circle_veiled(active: bool)
signal circle_settled
signal monster_put(monster: int, at: Vector2)
## Al domatore: finita la scena è davvero lì, dove lo si è visto.
signal tamer_put(at: Vector2)
## Alla scena dell'evoluzione, che comincia da questa: da che parte guardava chi gioca.
signal based(turn: float)

const LONGEST_STEP: float = 0.05
## Quante luci riceve l'orda (VolumeEffects.LIGHTS).
const LIGHTS: int = 8
const PERSON: float = 0.6
const RIDER: float = 1.8
## Chi è steso è basso: il suo mezzo starebbe dentro il margine tenuto sul terreno.
const LOW: float = 0.55

## Una vista: punto guardato, inclinazione, giro, distanza, lente.
class View:
	var look: Vector3 = Vector3.ZERO
	var tilt: float = 0.0
	var turn: float = 0.0
	var distance: float = 1.0
	var lens: float = 36.0

@export var config: CardSceneConfig
## La mossa da imparare; vuoto = la schermata coi raggi.
@export var trial_config: MoveTrialConfig
## Il patto; vuoto = la schermata coi raggi.
@export var pact_config: PactFilmConfig
## I premi (solo dove ci sono le roccaforti); vuoto = la schermata coi raggi.
@export var prize_config: PrizeFilmConfig
@export var terrain: TerrainData
## La mappa con le rocce (canyon, bosco); vuoto = solo il terreno.
@export var map_shape: MapShape
@export var plays: bool = true

var _filming: bool = false
var _aimed: bool = false
var _cast: CardCast
# Di una coppia: il punto guardato è già quello in mezzo ai due.
var _is_centered: bool = false
var _card: CardData
var _tones: EnamelTones
var _goal: View = View.new()
var _now: View = View.new()
var _pace: View = View.new()
# Da che parte guardava chi gioca: lì si torna.
var _base: float = 0.0
var _clock: float = 0.0
var _dark: float = 0.0
var _flash: float = 0.0
# Presa la carta: quanto manca alla fine dell'esultanza e a quando riparte il gioco (sotto zero = no).
var _cheer_left: float = -1.0
var _back_left: float = -1.0
var _staged: bool = false
var _speed: float = 1.0
var _back_wanted: float = 0.0
var _parted: float = 0.0
var _parted_way: Vector2 = Vector2.ZERO
var _parted_at: Vector2 = Vector2.ZERO
var _parted_wide: float = 0.0
# Costruzioni, rocce e ostacoli, per chi li ha disegnati.
var _boxes: Dictionary[StringName, Array] = {}
var _tamer: Vector2 = Vector2.ZERO
var _boss_called: bool = false
var _learning: bool = false
var _framing: bool = false
# Le carte sono aperte, e quale si guarda.
var _cards_open: bool = false
var _index: int = 0
# Sotto c'è un'altra schermata che tiene fermo il gioco (evoluzione, patto).
var _others: int = 0
var _trial: MoveTrial
var _film: PactFilm
var _gift: PrizeFilm
# Il patto aspetta che finisca la mossa da imparare che gli si è aperta sopra.
var _pact_waits: PactLook
var _tamer_height: float = 0.0


func _ready() -> void:
	if trial_config != null:
		_trial = MoveTrial.new(self, trial_config)
	if pact_config != null and _trial != null:
		_film = PactFilm.new(self, pact_config)
	if prize_config != null and _trial != null:
		_gift = PrizeFilm.new(self, prize_config)
	# Dopo telecamera, squadra ed effetti: l'ultima parola è la sua.
	process_priority = 100


func _process(delta: float) -> void:
	if _filming or _back_left >= 0.0 or _flash > 0.0:
		advance(minf(delta, LONGEST_STEP))


# --- Dalla progressione e dalla schermata ---

## Da collegare al segnale level_up_changed: si apre, o è stata presa l'ultima carta.
func on_level_up_changed(active: bool) -> void:
	_cards_open = active
	if active:
		if _roll():
			filming_changed.emit(true)
			_tell_framing()
	elif _filming and _cheer_left < 0.0 and not _is_trying() and _field_film() == null:
		# Chiusa senza prendere niente.
		_finish()
		_let_go()


# Si comincia a girare. Falso se non si può, o se si girava già.
func _roll() -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not plays or config == null or _boss_called or _filming or camera == null:
		return false
	_filming = true
	_aimed = false
	# Se stava ancora tornando, si torna a dov'era diretta.
	if _back_left < 0.0:
		_base = camera.rotation_degrees.y
	_back_left = -1.0
	held_changed.emit(true)
	return true


## Da collegare al segnale card_watched della schermata: si guarda questa, dei colori tones (numero index in fila).
func on_card_watched(index: int, card: CardData, tones: EnamelTones) -> void:
	if not _filming:
		return
	_card = card
	_index = index
	_tones = tones
	# Prima la mossa da imparare che le sta sopra.
	if _is_trying():
		return
	_cast = null
	_is_centered = false
	_stage(true)
	var offset: float = config.offsets[index % config.offsets.size()] if not config.offsets.is_empty() else 0.0
	cast_wanted.emit(card, _base + offset, config)
	if _cast == null:
		return
	if not _aimed:
		_open()
	_aim(offset)


## Da collegare al segnale cards_offered: ce ne sono altre, si resta.
func on_cards_offered(_level: int, _cards: Array[CardData], _targets: PackedStringArray, _rerolls_left: int) -> void:
	_cheer_left = -1.0


## Da collegare al segnale cards_resolved: presa (null = rimescolate).
func on_cards_resolved(chosen: CardData, _discarded: Array[CardData]) -> void:
	if chosen == null or not _filming or _cast == null or _is_trying():
		return
	_flash = 1.0
	_cheer_left = clampf(_clock * config.cheer_share, config.cheer_least, config.cheer_seconds)
	_back_wanted = config.back_seconds * _cheer_left / config.cheer_seconds
	cast_cheered.emit()
	if _cast.kind == CardCast.Kind.TAMER:
		tamer_cheered.emit()


## Da collegare al segnale boss_requested di RunSystem.
func on_boss_requested(_elapsed: float = 0.0) -> void:
	_boss_called = true


## Da collegare al segnale cast_told della Squadra: ecco chi è.
func on_cast_told(cast: CardCast) -> void:
	_cast = cast
	if _trial != null:
		_trial.on_cast_told(cast)


## Da collegare al segnale learning_changed del sistema Mosse: può aprirsi sopra le carte, o da sola. Va collegato
## prima di EvolutionScene, che finita la proposta comincia la sua scena.
func on_learning_changed(active: bool) -> void:
	_learning = active
	_tell_framing()
	if active and _is_gifting():
		# La mossa del premio non ha posto: si chiede quale lascia, senza tornare su.
		_gift.stop()
		prize_filmed_changed.emit(false)
	if active or (not _filming and _pact_waits == null):
		return
	var tried: bool = _is_trying()
	_end_trial()
	if _pact_waits != null:
		_begin_pact()
		return
	if _cards_open and _card != null:
		# Alle carte si va da qui, senza tornare su in mezzo.
		on_card_watched(_index, _card, _tones)
	if _cards_open or not tried:
		return
	_finish()
	if _others > 0:
		_let_go()
	else:
		_back_left = config.back_seconds


## Da collegare al segnale move_watched della schermata: il mostro prova questa mossa.
func on_move_watched(monster: int, data: MonsterData, stage: int, move: TechniqueData) -> void:
	if _trial == null or not _learning:
		return
	_roll()
	if not _filming:
		return
	_cheer_left = -1.0
	_stage(true)
	if not _trial.watch(monster, data, stage, move):
		# Qui non c'è (è in riserva): la schermata si guarda coi raggi.
		_end_trial()
		if not _cards_open:
			_finish()
			_let_go()


# --- Il patto ---

## Da collegare al segnale pact_changed: finito, la telecamera torna e il gioco riparte.
func on_pact_changed(active: bool) -> void:
	on_other_changed(active)
	if active:
		return
	_pact_waits = null
	if not _is_dealing():
		return
	_end_trial()
	_film.stop()
	_finish()
	pact_filmed_changed.emit(false)
	if _others > 0:
		_let_go()
	else:
		_back_left = config.back_seconds


## Da collegare al segnale watched della schermata del patto: si guarda questo.
func on_pact_watched(look: PactLook) -> void:
	if _film == null:
		return
	if _is_dealing():
		_film.watch(look)
		return
	_pact_waits = look
	if _learning and _is_trying():
		pact_filmed_changed.emit(true)
		pact_ready_changed.emit(false)
		return
	_begin_pact()


## Da collegare al segnale hurried: non si aspetta più.
func on_pact_hurried() -> void:
	if _is_dealing():
		_film.hurry()


func on_creature_told(cast: CardCast) -> void:
	if _film != null:
		_film.on_creature_told(cast)


func on_eye_told(eye: Vector3, rim: Vector3) -> void:
	if _film != null:
		_film.on_eye_told(eye, rim)


func on_row_told(can: bool, sides: PackedFloat32Array, tallest: float) -> void:
	if _film != null:
		_film.on_row_told(can, sides, tallest)


func _is_dealing() -> bool:
	return _film != null and _film.is_on()


func _begin_pact() -> void:
	var look: PactLook = _pact_waits
	_pact_waits = null
	var can: bool = _film.finds(look.elite)
	if can:
		_roll()
		can = _filming
		if not can:
			creature_wanted.emit(-1)
	if can:
		_cheer_left = -1.0
		_stage(true)
		steed_paced.emit(1.0)
		can = _film.start(look)
		if not can:
			steed_paced.emit(0.0)
			_finish()
			_let_go()
	pact_filmed_changed.emit(can)


## Per le prove.
func film() -> PactFilm:
	return _film


## Chi si sta guardando: dal patto, che non lo chiede alla Squadra.
func hold_cast(cast: CardCast) -> void:
	_cast = cast


# --- I premi ---

## Da collegare al segnale watched della schermata dei premi: si guarda questo.
func on_prize_watched(look: PrizeLook) -> void:
	if _is_gifting():
		_gift.watch(look)
		return
	var can: bool = _gift != null and look.at.is_finite()
	if can:
		var was_filming: bool = _filming
		can = _roll()
		if can:
			_cheer_left = -1.0
			_stage(true)
			steed_paced.emit(1.0)
			can = _gift.start(look)
			if not can and not was_filming:
				steed_paced.emit(0.0)
				_finish()
				_let_go()
	prize_filmed_changed.emit(can)


func on_prize_hurried() -> void:
	if _is_gifting():
		_gift.hurry()


## Da collegare al segnale accepted: scelto, la luce va da lui. Quando c'è arrivata prize_given.
func on_prize_accepted() -> void:
	if _is_gifting():
		_gift.give()


## Da collegare al segnale left: più tardi.
func on_prize_left() -> void:
	_close_gift()


## La luce è arrivata: il premio è suo. Se comincia un'evoluzione, o una mossa chiede un posto, si va di là da qui.
func hand_prize() -> void:
	var look: PrizeLook = _gift.shown_look()
	var front: Vector2 = _gift.front_of(look.monster)
	# Chi entra in campo entra a scena finita.
	if look.page == PrizeLook.Page.PLACE:
		_close_gift()
	else:
		_gift.settle()
	prize_given.emit()
	if look.page == PrizeLook.Page.PLACE and look.in_field and look.monster >= 0:
		monster_put.emit(look.monster, front)
	_close_gift()


func _is_gifting() -> bool:
	return _gift != null and _gift.is_on()


func _close_gift() -> void:
	if not _is_gifting():
		return
	_gift.stop()
	steed_paced.emit(0.0)
	_finish()
	prize_filmed_changed.emit(false)
	_back_left = config.back_seconds


## Per le prove.
func gift() -> PrizeFilm:
	return _gift


# Il patto o un premio, se se ne sta girando uno.
func _field_film() -> FieldFilm:
	return _film if _is_dealing() else (_gift if _is_gifting() else null)


func _is_trying() -> bool:
	return _trial != null and _trial.is_on()


func _end_trial() -> void:
	if not _is_trying():
		return
	end_trial_look()
	steed_paced.emit(0.0)


## La prova finisce, la scena no (il patto cambia pagina).
func end_trial_look() -> void:
	_trial.stop()
	trial_tamer_moved.emit(Vector3(_tamer.x, _tamer_height, _tamer.y))


## Da collegare al segnale evolution_changed.
func on_other_changed(active: bool) -> void:
	_others = maxi(_others + (1 if active else -1), 0)
	if active and _is_gifting():
		# Evolve: la sua scena comincia adesso, da qui.
		_gift.stop()
		steed_paced.emit(0.0)
		based.emit(_base)
		_finish()
		prize_filmed_changed.emit(false)
		_let_go()


func on_circle_told(can: bool, sizes: PackedVector2Array, down: PackedByteArray, floats: PackedByteArray, out: PackedByteArray, full: PackedByteArray, rides: bool) -> void:
	if _gift != null:
		_gift.on_circle_told(can, sizes, down, floats, out, full, rides)


## Da collegare al segnale crowd_told dell'orda.
func on_crowd_told(places: PackedVector2Array, numbers: PackedInt32Array) -> void:
	if _trial != null:
		_trial.on_crowd_told(places, numbers)
	if _film != null:
		_film.on_crowd_told(places)


func _tell_framing() -> void:
	if _framing != (_filming and _cards_open and not _learning):
		_framing = not _framing
		framing_changed.emit(_framing)


# --- Cosa c'è attorno ---

## Da collegare al segnale boxed di chi disegna cose solide.
func on_boxed(from: StringName, boxes: Array[Transform3D]) -> void:
	_boxes[from] = boxes


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)
	_tamer_height = at.y


## Per le prove.
func is_filming() -> bool:
	return _filming


func shown_cast() -> CardCast:
	return _cast


func goal() -> View:
	return _goal


func trial() -> MoveTrial:
	return _trial


# --- Per la mossa in prova ---

func tamer_spot() -> Vector2:
	return _tamer


func aspect() -> float:
	var view: Vector2 = get_viewport().get_visible_rect().size
	return view.x / maxf(view.y, 1.0)


## Da che parte si sta guardando adesso.
func shown_turn() -> float:
	return _now.turn if _aimed else _base


func boxes_near(at: Vector3, reach: float) -> Array[Transform3D]:
	var boxes: Array[Transform3D] = []
	for from: StringName in _boxes:
		boxes.append_array(SightLine.near_boxes(at, reach, _boxes[from]))
	return boxes


## La telecamera va a questa vista, alla velocità speed.
func go_to(view: View, speed: float) -> void:
	if not _aimed:
		_open()
	_goal = view
	_hurry(speed)


func part_grass(at: Vector2, way: Vector2, radius: float) -> void:
	_parted = 0.0
	_parted_at = at
	_parted_way = way
	_parted_wide = radius


# --- La ripresa ---

func _open() -> void:
	_aimed = true
	_clock = 0.0
	var camera: Camera3D = get_viewport().get_camera_3d()
	var distance: float = camera.global_position.distance_to(_middle())
	_now = View.new()
	_now.look = camera.global_position - camera.global_basis.z * distance
	_now.tilt = -camera.rotation_degrees.x
	_now.turn = _base
	_now.distance = distance
	_now.lens = camera.fov
	_pace = View.new()
	_pace.distance = 0.0
	_pace.lens = 0.0


func _middle() -> Vector3:
	return TerrainData.ground(terrain, _cast.at, _cast.size.y * 0.5)


func _aim(offset: float) -> void:
	var half: float = tan(deg_to_rad(config.lens * 0.5))
	var is_group: bool = _cast.is_group()
	var tall: float = _cast.size.y / (2.0 * half * (config.group_share if is_group else config.shares.y))
	var distance: float = maxf(maxf(tall, _cast.size.x / (2.0 * half * config.shares.x * aspect())), config.nearest)
	var tilt: float = config.group_tilt if is_group else config.tilt + absf(offset) * config.tilt_per_degree
	var free: Vector2 = _clearest(_base + offset, tilt, distance)
	var turn: float = free.x
	tilt = free.y
	var way: Basis = Basis(Vector3.UP, deg_to_rad(turn))
	_cast.at += Vector2(way.x.x, way.x.z) * _cast.gap * 0.5
	_is_centered = true
	# Lui a sinistra, le carte a destra.
	var wide: float = 2.0 * distance * half * aspect()
	_goal = View.new()
	_goal.look = _middle() + way.x * wide * (0.5 - (config.subject_x.y if is_group else config.subject_x.x)) - Vector3.UP * distance * half * 2.0 * config.subject_up
	_goal.tilt = tilt
	_goal.turn = turn
	_goal.distance = distance
	_goal.lens = config.lens
	_hurry(config.speed)
	part_grass(_cast.at, Vector2(way.z.x, way.z.z) * distance * 1.1, _cast.size.x + 0.8)
	shot_framed.emit(PackedVector2Array([_cast.at]), maxf(_cast.size.x, _cast.size.y) * 0.6)
	cast_seen.emit(turn, config.mates_tint)
	var watched: Vector3 = _eye() if _cast.kind == CardCast.Kind.TAMER or _cast.rides else _middle()
	watch_wanted.emit(watched, _step_aside(way, distance))


# Quanto svelta: se la strada è tanta ci mette di più. Una molla fa al massimo strada x velocità / e; se gira e si
# sposta insieme la strada è la somma, non la distanza fra i due punti.
func _hurry(speed: float) -> void:
	# Dalla parte più corta.
	_goal.turn = _now.turn + rad_to_deg(angle_difference(deg_to_rad(_now.turn), deg_to_rad(_goal.turn)))
	var swing: float = absf(_goal.turn - _now.turn)
	# Quanto è largo il giro: chi parte dall'alto ne fa uno più grande di quello d'arrivo.
	var wide: float = maxf(_goal.distance, (_now.distance * cos(deg_to_rad(_now.tilt)) + _goal.distance * cos(deg_to_rad(_goal.tilt))) * 0.5)
	var path: float = maxf(eye_of(_now).distance_to(eye_of(_goal)), _now.look.distance_to(_goal.look) + wide * deg_to_rad(swing))
	_speed = minf(speed, minf(config.fastest.x * exp(1.0) / maxf(path, 0.01), config.fastest.y * exp(1.0) / maxf(swing, 0.01)))


func _eye() -> Vector3:
	return eye_of(_goal)


static func eye_of(view: View) -> Vector3:
	return view.look + Basis(Vector3.UP, deg_to_rad(view.turn)) * CameraConfig.eye_offset_for(view.tilt, view.distance)


# Da che parte guardarlo, e quanto dall'alto: da dove si guardava, o dal lato libero più vicino; in un posto
# stretto si sale.
func _clearest(wanted: float, tilt: float, distance: float) -> Vector2:
	var solids: PackedVector3Array = SightLine.around(_cast.at, distance, PackedVector3Array(), terrain, map_shape)
	var boxes: Array[Transform3D] = boxes_near(_middle(), distance)
	var tries: Array[Vector3] = []
	for n: int in config.ways:
		var turned: float = config.way_step * ceili(n * 0.5) * (1.0 if n % 2 == 0 else -1.0)
		for rise: float in config.rises:
			tries.append(Vector3(wanted + turned, tilt + rise, absf(turned) * config.turn_weight + rise * config.rise_weight))
	tries.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z < b.z)
	var best: Vector2 = Vector2(wanted, tilt)
	var least: float = INF
	for one: Vector3 in tries:
		if one.z >= least:
			break
		var cost: float = one.z + covered(one.x, one.y, distance, solids, boxes) + _rider(Basis(Vector3.UP, deg_to_rad(one.x)), distance)
		if cost < least - 0.001:
			least = cost
			best = Vector2(one.x, one.y)
	return best


## Quanto lo copre quello che sta fermo, guardato così. Lui, le sue estremità, e un po' di terra davanti.
func covered(turn: float, tilt: float, distance: float, solids: PackedVector3Array, boxes: Array[Transform3D]) -> float:
	var way: Basis = Basis(Vector3.UP, deg_to_rad(turn))
	var anchor: Vector2 = _cast.at + Vector2(way.x.x, way.x.z) * _cast.gap * (0.5 if not _is_centered else 0.0)
	var middle: Vector3 = TerrainData.ground(terrain, anchor, _cast.size.y * 0.5)
	var wide: float = 2.0 * distance * tan(deg_to_rad(config.lens * 0.5)) * 16.0 / 9.0
	var look: Vector3 = middle + way.x * wide * (0.5 - config.subject_x.x)
	var eye: Vector3 = look + way * CameraConfig.eye_offset_for(tilt, distance)
	var side: Vector3 = way.x * _cast.size.x * 0.45
	var up: Vector3 = Vector3.UP * _cast.size.y * 0.42
	var points: PackedVector3Array = PackedVector3Array([middle, middle + side, middle - side, middle + up, middle - up * 0.8, middle + side - up * 0.6, middle - side - up * 0.6, look, look - way.x * wide * 0.45])
	return SightLine.hidden(eye, middle + Vector3.UP * maxf(LOW - _cast.size.y * 0.5, 0.0), terrain, map_shape, solids) + SightLine.boxed(eye, points, boxes) * config.solid_weight


# Quanto copre il domatore in sella, che non può farsi da parte. I compagni davanti non si vedono: non contano.
func _rider(way: Basis, distance: float) -> float:
	if not _cast.tamer_rides or _cast.rides or _cast.kind == CardCast.Kind.TAMER:
		return 0.0
	var toward: Vector2 = Vector2(way.z.x, way.z.z)
	var off: Vector2 = _tamer - _cast.at
	var ahead: float = off.dot(toward)
	if ahead < 0.15 or ahead > distance * 1.3 or absf(off.cross(toward)) > _cast.size.x * 0.5 + RIDER:
		return 0.0
	return config.person_weight


# Il domatore che gli sta addosso, o davanti anche solo di lato, si vede di fianco, un po' più indietro: a sinistra, dove non ci sono carte.
func _step_aside(way: Basis, distance: float) -> Vector2:
	if _cast.tamer_rides or _cast.kind == CardCast.Kind.TAMER or _cast.kind == CardCast.Kind.SQUAD:
		return Vector2.ZERO
	var toward: Vector2 = Vector2(way.z.x, way.z.z)
	var right: Vector2 = Vector2(way.x.x, way.x.z)
	var off: Vector2 = _tamer - _cast.at
	var ahead: float = off.dot(toward)
	var beside: float = absf(off.dot(right))
	var blocks: bool = ahead > -1.2 and beside < _cast.size.x * 0.5 + PERSON
	var looms: bool = ahead > 0.0 and beside < distance
	if ahead > distance * 1.3 or not (blocks or looms):
		return Vector2.ZERO
	return _cast.at - right * (_cast.size.x * 0.5 + PERSON * 1.6) - toward * 1.4 - _tamer


## Un passo (le prove lo chiamano da sé).
func advance(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta / config.flash_seconds, 0.0)
		flashed.emit(_flash)
	if _back_left >= 0.0:
		_back_left -= delta
		if _back_left < 0.0:
			_let_go()
	if not _filming or _cast == null:
		return
	_clock += delta
	if _cheer_left >= 0.0:
		_cheer_left -= delta
		if _cheer_left < 0.0:
			_finish()
			_back_left = _back_wanted
			return
	var tries: bool = _is_trying()
	if tries:
		_trial.advance(delta)
	if _field_film() != null:
		_field_film().advance(delta)
		if not _filming:
			return  # è finito proprio adesso
	_move(delta)
	var film: FieldFilm = _field_film()
	_dark = move_toward(_dark, film.darkness() if film != null else trial_config.darkness if tries else config.darkness, delta / config.dark_seconds)
	darkened.emit(_dark, film.dawn() if film != null else 0.0)
	if _is_dealing():
		_film.tear()
	if _parted < 1.0:
		_parted = move_toward(_parted, 1.0, delta / config.part_seconds)
		grass_parted.emit(_parted_at, _parted_way, _parted_wide, _parted)
	_shine()


# La molla smorzata.
func _move(delta: float) -> void:
	_now.look = _sprung(_now.look, _goal.look, _pace.look, delta)
	_pace.look = _last_pace
	_now.tilt = _sprung(_now.tilt, _goal.tilt, _pace.tilt, delta)
	_pace.tilt = _last_pace
	_now.turn = _sprung(_now.turn, _goal.turn, _pace.turn, delta)
	_pace.turn = _last_pace
	_now.distance = _sprung(_now.distance, _goal.distance, _pace.distance, delta)
	_pace.distance = _last_pace
	_now.lens = _sprung(_now.lens, _goal.lens, _pace.lens, delta)
	_pace.lens = _last_pace
	var sway: Vector2 = trial_config.sway if _is_trying() else config.sway
	var jolt: Vector3 = _trial.jolt(_clock) if _is_trying() else Vector3.ZERO
	if _field_film() != null:
		sway = _field_film().sway()
		jolt += _field_film().jolt(_clock)
	framed.emit(_now.look + jolt, _now.tilt + sin(_clock * 0.7) * sway.y, _now.turn + sin(_clock * 0.55) * sway.x, _now.distance, _now.lens)


var _last_pace: Variant

func _sprung(at: Variant, goal_at: Variant, pace: Variant, delta: float) -> Variant:
	# La formula esatta: non esplode coi fotogrammi lenti.
	var gap: Variant = at - goal_at
	var pull: Variant = (pace + gap * _speed) * delta
	var decay: float = exp(-_speed * delta)
	_last_pace = (pace - pull * _speed) * decay
	return goal_at + (gap + pull) * decay


func _shine() -> void:
	var spots: PackedVector3Array = PackedVector3Array()
	var glows: PackedVector3Array = PackedVector3Array()
	spots.resize(LIGHTS)
	glows.resize(LIGHTS)
	if _is_trying():
		_trial.shine(spots, glows)
	elif _field_film() != null:
		_field_film().shine(spots, glows)
	elif _tones != null:
		var color: Color = _tones.tones[2]
		spots[0] = Vector3(_cast.at.x, _cast.at.y, config.glow_reach)
		glows[0] = Vector3(color.r, color.g, color.b) * config.glow * (1.0 + _flash)
	lit.emit(spots, glows)


# La telecamera torna alla sua vista e tutto riprende il suo posto.
func _finish() -> void:
	_filming = false
	_card = null
	_tell_framing()
	_cheer_left = -1.0
	_dark = 0.0
	if not _aimed:
		# Anche se non c'era niente da inquadrare (chi impara è in riserva) la squadra era già in posa.
		cast_released.emit()
		filming_changed.emit(false)
		return
	_aimed = false
	released.emit(_base, false)
	shot_framed.emit(PackedVector2Array(), 0.0)
	darkened.emit(0.0, 0.0)
	var none: PackedVector3Array = PackedVector3Array()
	none.resize(LIGHTS)
	lit.emit(none, none)
	grass_parted.emit(Vector2.ZERO, Vector2.ZERO, 0.0, 0.0)
	watch_wanted.emit(Vector3.INF, Vector2.ZERO)
	cast_released.emit()
	filming_changed.emit(false)


# Il gioco riparte, e solo adesso tornano colpi, numeri e rovi: con la telecamera ancora in basso le starebbero davanti.
func _let_go() -> void:
	_back_left = -1.0
	_stage(false)
	held_changed.emit(false)


func _stage(active: bool) -> void:
	if _staged != active:
		_staged = active
		staged_changed.emit(active)
