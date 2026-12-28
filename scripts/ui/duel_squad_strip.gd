class_name DuelSquadStrip
extends DuelHudPart
## La squadra, in basso a sinistra: una casella per mostro (faccina, vita,
## tacche, KO, scudo, chi ha già agito, chi è preso di mira) e una per il
## domatore. Si vede sempre.

const FACE: float = 82.0
const TEXT_LEFT: float = 84.0
const TAG_SIZE: int = 17
const TARGET_COLOR: Color = Color(1.0, 0.3, 0.42)

var _blink: float = 0.0
## Per casella: quanto è alzata (0-1), quanto le resta da tremare (1-0), e la
## vita che aveva.
var _lift: PackedFloat32Array = PackedFloat32Array()
var _shake: PackedFloat32Array = PackedFloat32Array()
var _had: PackedFloat32Array = PackedFloat32Array()
## Per casella, la parte di vita persa da poco: resta chiara e si accorcia piano.
var _trail: PackedFloat32Array = PackedFloat32Array()
## Quali caselle vanno alzate: lo dice il disegno.
var _lit: PackedByteArray = PackedByteArray()


## Dove sta la casella index (dopo l'ultimo mostro, quella del domatore).
func cell_rect(index: int) -> Rect2:
	return Rect2(config.squad_corner + Vector2((config.cell_size.x + config.cell_gap) * index, 0.0), config.cell_size)


func area() -> Rect2:
	return cell_rect(0).merge(cell_rect(state.fighter_count()))


## Quanto è spostata adesso una casella: alzata, o scossa da un colpo.
func cell_offset(index: int) -> Vector2:
	if index >= _lift.size():
		return Vector2.ZERO
	var out: Vector2 = _cell_leaves(index) + Vector2(0.0, -config.cell_lift * _spring(_lift[index], config.lift_snap if _lit[index] == 1 else 0.0))
	# Mentre l'anello si stringe sta tutto fermo.
	if state.ring < 0 and _shake[index] > 0.0:
		var beat: float = TAU * config.shake_beat * config.shake_seconds * (1.0 - _shake[index])
		out += Vector2(cos(beat), 0.45 * sin(beat * 1.3)) * config.shake_pixels * _shake[index] * _shake[index]
	return out


# Ogni casella se ne va per conto suo: a lame una dopo l'altra, e quella che un ordine tocca resta.
func leave_offset() -> Vector2:
	return Vector2.ZERO


func _cell_leaves(index: int) -> Vector2:
	return leave_way * _leave_share(_cell_gone(index))


func _cell_gone(index: int) -> float:
	return state.gone[leave_slot + index] if leave_slot + index < state.gone.size() else 0.0


# Finché una casella si muove si ridisegna; tornata l'ultima, si vede chi è stato colpito.
func gone() -> float:
	if state == null or state.setup == null:
		return 0.0
	var most: float = 0.0
	for i: int in state.fighter_count() + 1:
		most = maxf(most, _cell_gone(i))
	return most


func _is_out() -> bool:
	return range(state.fighter_count() + 1).all(func(i: int) -> bool: return _cell_gone(i) > 0.5)


# Chi ha perso vita da prima: la sua casella trema. Se la schermata è via, quando torna.
func refresh() -> void:
	super()
	if state == null or state.setup == null or gone() > 0.0:
		return
	var count: int = state.fighter_count() + 1
	if _lift.size() != count:
		_lift.resize(count)
		_lift.fill(0.0)
		_shake.resize(count)
		_shake.fill(0.0)
		_lit.resize(count)
		_lit.fill(0)
		_had.resize(count)
		_had.fill(0.0)
		_trail.resize(count)
		_trail.fill(0.0)
	for i: int in count:
		var life: float = float(state.tamer_hp) if i == count - 1 else (state.life.get(i, Vector2.ZERO) as Vector2).x
		# Dopo un cambio la vita non c'è ancora: quella nuova non è un colpo.
		if life < _had[i] - 0.01 and (i == count - 1 or state.life.has(i)):
			_shake[i] = 1.0
		_had[i] = life


# Alza, abbassa e scuote le caselle.
func _move_cells(delta: float) -> void:
	for i: int in _lift.size():
		var goal: float = float(_lit[i])
		if _lift[i] != goal:
			# Con l'anello che si stringe ci va subito, e resta ferma.
			_lift[i] = goal if state.ring >= 0 else move_toward(_lift[i], goal, delta / maxf(config.lift_seconds, 0.01))
			queue_redraw()
		if _shake[i] > 0.0 and state.ring < 0:
			_shake[i] = maxf(_shake[i] - delta / maxf(config.shake_seconds, 0.01), 0.0)
			queue_redraw()


# La vita che si perderebbe lampeggia finché si sceglie chi interviene; l'occhio
# batte.
func _live(delta: float) -> void:
	_move_cells(delta)
	_move_trails(delta)
	if gone() > 0.0:
		queue_redraw()
	if state.helping or shows_eye(0 if state.threat >= DuelSystem.THREAT_ALL else state.threat):
		_blink += delta
		queue_redraw()


# La vita persa raggiunge la barra, come nella targa del boss.
func _move_trails(delta: float) -> void:
	if gone() > 0.0:
		return
	for i: int in _trail.size():
		var share: float = _share_of(i)
		if _trail[i] < share:
			_trail[i] = share
		elif _trail[i] > share:
			_trail[i] = move_toward(_trail[i], share, delta * maxf(_trail[i] - share, 0.04) * 3.0 / config.life_trail_seconds)
			queue_redraw()


# Quanta vita ha una casella (0-1).
func _share_of(index: int) -> float:
	if index >= state.fighter_count():
		return clampf(float(state.tamer_hp) / state.tamer_max_hp, 0.0, 1.0)
	var life: Vector2 = state.life.get(index, Vector2.ONE)
	return 0.0 if state.knocked.has(index) else clampf(life.x / maxf(life.y, 1.0), 0.0, 1.0)


func _paint() -> void:
	for i: int in state.fighter_count():
		_paint_monster(i)
	_paint_tamer()
	if state.boost:
		_tag(config.squad_corner + _cell_leaves(0) + Vector2(6.0, config.cell_size.y + 14.0), "squadra potenziata", GOLD, 20)


# Il fondo di una casella; lit = è il momento di questo (chi agisce, o chi è
# preso di mira). Torna il punto da cui si disegna il resto.
func _cell(index: int, color: Color, lit: bool, off: bool) -> Vector2:
	var rect: Rect2 = cell_rect(index)
	if index < _lit.size():
		_lit[index] = 1 if lit else 0
	rect.position += cell_offset(index)
	_slab(rect.grow(4.0), Color(color, 0.95) if lit else INK, 14.0)
	_slab(rect, ElectricUi.dim(color).darkened(0.25) if lit else Color(0.09, 0.08, 0.17, 0.94), 14.0)
	_slab(Rect2(rect.position + Vector2(-4.0, rect.size.y - 6.0), Vector2(rect.size.x, 6.0)), GREY.darkened(0.4) if off else color, 2.0)
	return rect.position


func _paint_monster(i: int) -> void:
	var fighter: DuelFighter = state.setup.fighters[i]
	var knocked: bool = state.knocked.has(i)
	var acted: bool = state.has_acted(i)
	var aimed: bool = state.is_aimed(i + 1)
	var turn: bool = (state.side == DuelSystem.Side.PLAYER or state.helping) and state.fighter == i and not acted and not knocked
	acted = acted or state.has_helped(i)
	var color: Color = TARGET_COLOR if aimed else state.fighter_color(i)
	var at: Vector2 = _cell(i, color, aimed or turn, knocked)
	var face: Texture2D = _face(fighter.monster, state.stage_of(i))
	if face != null:
		var shade: Color = Color(0.4, 0.4, 0.5) if knocked else (Color(0.62, 0.62, 0.72) if acted else Color.WHITE)
		var facing: bool = fighter.monster.stages[state.stage_of(i) - 1].sprite_faces_right if fighter.monster.stages.size() >= state.stage_of(i) else fighter.monster.sprite_faces_right
		_draw_face(face, Rect2(at + Vector2(2.0, -14.0), Vector2(FACE, FACE)), Rect2(Vector2.ZERO, face.get_size()), shade, not facing)
	var room: float = config.cell_size.x - TEXT_LEFT - 12.0
	var title: String = state.fighter_name(i)
	_title(at + Vector2(TEXT_LEFT, 27.0), title, ElectricUi.fit(ElectricUi.title_font(), title, 27, room, 0.5, 16), GREY if knocked else CREAM)
	var life: Vector2 = state.life.get(i, Vector2.ONE)
	_life(at, room, i, 0.0 if knocked else life.x / maxf(life.y, 1.0), "KO" if knocked else "%d / %d" % [roundi(life.x), roundi(life.y)], LIFE, _loss(i + 1) / maxf(life.y, 1.0))
	var line: Array = state.line_of(i)
	if not line.is_empty():
		var width: float = _small(at + Vector2(TEXT_LEFT - 1.0, 67.0), line[0], 15, GREY if knocked else CREAM)
		_notches(at + Vector2(TEXT_LEFT + width + 12.0, 62.0), 0 if knocked else line[1], line[2], 6.0, GOLD)
	# I cartellini, sul bordo alto da destra.
	var tags: Array[Array] = []
	if aimed:
		tags.append([state.aimed_text(i + 1), TARGET_COLOR])
	if state.shielded.has(i):
		tags.append(["scudo", SHIELD])
	if state.dug.get(i, false):
		tags.append(["sotto terra", Color(0.85, 0.66, 0.36)])
	# Chi ha preparato lo dice al posto di "ha agito".
	var opening: DuelOpeningData = state.prepared_by(i)
	if opening != null and state.side == DuelSystem.Side.PLAYER:
		tags.append([opening.done_text, opening.color])
		# L'ha fatto difendendo: se ha agito si dice lo stesso.
		if acted and state.guarded.has(i):
			tags.append(["ha agito", GREY])
	elif acted:
		tags.append(["è intervenuto" if state.side == DuelSystem.Side.BOSS else "ha agito", GREY])
	if not state.return_text(i).is_empty() and not knocked:
		tags.append([state.return_text(i), GOLD])
	if (state.cheers.get(i, 0.0) as float) > 0.0 and not knocked:
		tags.append(["incoraggiato %s" % ClassData.percent(state.cheers[i]), GOLD])
	if state.honed.get(i, false) and not knocked:
		tags.append(["affilato", GOLD])
	if state.passive_tags.has(i + 1) and not knocked:
		tags.append([state.passive_tags[i + 1], color.lightened(0.25)])
	if state.helps_fully(i):
		tags.append(["forza piena", GOLD])
	_add_help_tags(tags, i + 1)
	_tags(at, tags)
	if shows_eye(i + 1):
		_paint_eye(at)


func _paint_tamer() -> void:
	var aimed: bool = state.is_aimed(0)
	var at: Vector2 = _cell(state.fighter_count(), TARGET_COLOR if aimed else DuelHudState.TAMER_COLOR, aimed or state.is_tamer_picked(), false)
	var face: Texture2D = state.tamer_face(config.tamer_face)
	if face != null:
		_draw_face(face, Rect2(at + Vector2(2.0, -14.0), Vector2(FACE, FACE)), config.tamer_face_region, Color.WHITE, false)
	var room: float = config.cell_size.x - TEXT_LEFT - 12.0
	_title(at + Vector2(TEXT_LEFT, 27.0), "Domatore", 27, CREAM)
	_life(at, room, state.fighter_count(), float(state.tamer_hp) / state.tamer_max_hp, "%d / %d" % [state.tamer_hp, state.tamer_max_hp], LIFE, _loss(0) / state.tamer_max_hp)
	# Nel turno del giocatore qui sotto ci sono le azioni che restano; la barriera
	# diventa un cartellino.
	var counts: bool = state.actions_total > 0 and state.side == DuelSystem.Side.PLAYER and not state.ended
	if counts:
		var width: float = _small(at + Vector2(TEXT_LEFT - 1.0, 68.0), "azioni", 17, CREAM)
		_notches(at + Vector2(TEXT_LEFT + width + 14.0, 62.0), state.actions_left, state.actions_total, 6.0, GOLD)
	elif state.barrier > 0:
		_small(at + Vector2(TEXT_LEFT - 1.0, 68.0), "barriera %d" % state.barrier, 17, SHIELD)
	var tags: Array[Array] = []
	if aimed:
		tags.append([state.aimed_text(0), TARGET_COLOR])
	if state.shield:
		tags.append(["scudo: annulla un colpo", SHIELD])
	if counts and state.barrier > 0:
		tags.append(["barriera %d" % state.barrier, SHIELD])
	if state.passive_tags.has(0):
		tags.append([state.passive_tags[0], SHIELD])
	# L'ordine che aspetta la sua mossa, o che per questo giro è già dato.
	if not state.order_text.is_empty():
		tags.append([state.order_text, DuelHudState.TAMER_COLOR])
	elif state.is_order_given():
		tags.append(["ordine dato", GREY])
	_add_help_tags(tags, 0)
	_tags(at, tags)
	if shows_eye(0):
		_paint_eye(at)


# Quello che riguarda gli interventi: lo scudo che assorbe, chi è nel mirino, e
# mentre si sceglie quanto perderebbe (0 = domatore, i+1 = mostro i).
func _add_help_tags(tags: Array[Array], who: int) -> void:
	if (state.soaks.get(who, 0) as int) > 0:
		tags.append(["scudo %d" % state.soaks[who], SHIELD])
	if state.side == DuelSystem.Side.PLAYER and state.is_threatened(who) and not state.ended:
		tags.append(["nel mirino?" if state.is_threat_unknown() else "nel mirino", TARGET_COLOR])
	var end: DuelInterventions.Outcome = state.outcome()
	if end == null:
		return
	if end.falls.has(who):
		tags.append([("se punta qui: KO" if not end.cases.is_empty() else "andrebbe KO") if who > 0 else ("se punta qui: fine" if not end.cases.is_empty() else "cadrebbe"), TARGET_COLOR])
	elif _loss(who) > 0.0:
		tags.append(["se punta qui −%d" % roundi(_loss(who)) if not end.cases.is_empty() else "−%d" % roundi(_loss(who)), TARGET_COLOR])
	if (end.heals.get(who, 0) as int) > 0:
		tags.append(["+%d" % end.heals[who], LIFE])


# Quanta vita perderebbe con la voce col cursore.
func _loss(who: int) -> float:
	var end: DuelInterventions.Outcome = state.outcome()
	return float(end.losses.get(who, 0)) if end != null else 0.0


# loss: la parte di vita che si perderebbe, che lampeggia in fondo alla barra.
func _life(at: Vector2, room: float, index: int, share: float, text: String, color: Color, loss: float = 0.0) -> void:
	var bar: Rect2 = Rect2(at + Vector2(TEXT_LEFT + 2.0, 35.0), Vector2(room, 16.0))
	_bar(bar, share, color, _trail[index] if index < _trail.size() else 0.0)
	if loss > 0.0:
		var gone: float = minf(loss, share)
		_slab(Rect2(bar.position + Vector2(bar.size.x * (share - gone), 0.0), Vector2(bar.size.x * gone, bar.size.y)), Color(TARGET_COLOR, 0.65 + 0.35 * sin(_blink * config.loss_blink)), 6.0)
	_small(Vector2(bar.get_center().x, bar.end.y - 2.0), text, 17, CREAM, 0.5, INK)


## Chi è nel mirino e adesso non si vede ha l'occhio del boss nella sua casella.
func shows_eye(who: int) -> bool:
	return who >= 0 and state.with_help and state.is_threatened(who) and not (who > 0 and state.knocked.has(who - 1)) and state.side == DuelSystem.Side.PLAYER and not state.threat_in_view and not state.ended


func _paint_eye(at: Vector2) -> void:
	var pulse: float = pow(1.0 - fposmod(_blink * config.eye_beat, 1.0), 3.0)
	_lay(at + Vector2(30.0, -24.0))
	if state.is_threat_unknown():
		# Non si sa chi: al posto dell'occhio c'è la domanda.
		_title(Vector2(0.0, 14.0), "?", roundi(config.eye_cell_width * (0.85 + 0.12 * pulse)), TARGET_COLOR, 0.5, INK)
		_lay(Vector2.ZERO)
		return
	_eye(config.eye_cell_width * 0.5 * (1.0 + 0.12 * pulse), pulse)
	_lay(Vector2.ZERO)


# Uno sopra l'altro, dal bordo alto della casella.
func _tags(at: Vector2, tags: Array[Array]) -> void:
	for k: int in tags.size():
		_tag(at + Vector2(config.cell_size.x - 2.0, -23.0 - (TAG_SIZE + 13.0) * k), tags[k][0], tags[k][1], TAG_SIZE, 1.0)


# La faccina guarda sempre a destra, verso il boss.
func _draw_face(texture: Texture2D, rect: Rect2, region: Rect2, shade: Color, mirrored: bool) -> void:
	if mirrored:
		rect.size.x = -rect.size.x
	draw_texture_rect_region(texture, rect, region, shade)


func _face(monster: MonsterData, stage: int) -> Texture2D:
	if stage <= monster.stages.size() and monster.stages[stage - 1].sprite != null:
		return monster.stages[stage - 1].sprite
	return monster.sprite
