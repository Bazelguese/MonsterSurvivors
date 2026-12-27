class_name TamerMedal
extends Control
## Il domatore, in alto a sinistra (smalto, passo S1): il suo volto in un medaglione, la vita come una lama
## rossa e sotto il Focus che si può spendere, coi loro numeri. Quando la vita è poca il medaglione diventa
## rosso. Dopo un colpo la lama lascia per un attimo la scia chiara di quanto si è perso.
## Accanto al Focus il livello della squadra. Con details (Tab) ogni numero dice anche il suo massimo.
## Solo disegno: i numeri glieli dà l'HUD. Se la vita non si sa (scene senza domatore) c'è solo il Focus.

const TURN: float = -0.035
const CENTER: Vector2 = Vector2(122.0, 122.0)
const REACH: float = 118.0
const LIFE_AT: Vector2 = Vector2(196.0, 34.0)
const LIFE_AREA: Vector2 = Vector2(520.0, 56.0)
const LIFE_TIP: float = 46.0
const LIFE_NUMBER: Vector2 = Vector2(646.0, 78.0)
const LIFE_SIZE: int = 86
const FOCUS_AT: Vector2 = Vector2(204.0, 100.0)
const FOCUS_AREA: Vector2 = Vector2(372.0, 40.0)
const FOCUS_TIP: float = 32.0
const FOCUS_NUMBER: Vector2 = Vector2(520.0, 131.0)
const FOCUS_SIZE: int = 54
const LEVEL_AT: Vector2 = Vector2(586.0, 128.0)
const LEVEL_SIZE: int = 30
const LEVEL_STEP: float = 30.0
## La riga che nel Focus prende il posto della riserva (a che punto è la classe).
const NOTE_AT: Vector2 = Vector2(264.0, 184.0)
const CLOTH_AT: Vector2 = Vector2(44.0, 158.0)
const CLOTH_AREA: Vector2 = Vector2(42.0, 140.0)
## Del ritratto (256 pixel): il pezzo che si vede, dove va e quanto è largo.
const FACE: Rect2 = Rect2(20.0, 14.0, 230.0, 204.0)
const FACE_CENTER: Vector2 = Vector2(126.0, 101.0)
const FACE_WIDTH: float = 232.0
const BACK: PackedVector2Array = [Vector2(-10, -10), Vector2(760, -10), Vector2(716, 26), Vector2(728, 96), Vector2(704, 134), Vector2(560, 146), Vector2(470, 160), Vector2(452, 196), Vector2(300, 206), Vector2(230, 190), Vector2(190, 236), Vector2(-10, 214)]
const DIAMOND: PackedVector2Array = [Vector2(122, 4), Vector2(240, 122), Vector2(122, 240), Vector2(4, 122)]
const FACE_CLIP: PackedVector2Array = [Vector2(-20, -60), Vector2(290, -60), Vector2(232, 122), Vector2(122, 222), Vector2(14, 122)]
## Sotto questa parte della vita massima medaglione e numero diventano rossi.
const LOW_SHARE: float = 0.3
## La scia di un colpo: quanto resta ferma e quanto in fretta si chiude (parti di barra al secondo).
const TRAIL_WAIT: float = 0.3
const TRAIL_SPEED: float = 0.9
const KICK: float = 9.0
const KICK_SECONDS: float = 0.22

var _life: int = -1
var _life_max: int = 1
var _focus: float = 0.0
var _focus_max: float = 1.0
var _level: int = 0
var _xp: Vector2 = Vector2.ZERO
var _details: bool = false
var _note: String = ""
var _picture: Texture2D
var _cloth: EnamelTones
var _trail: float = 0.0
var _trail_wait: float = 0.0
var _kick_left: float = 0.0
var _sheet: EnamelSheet
var _ink: Control
# Il livello della squadra: si vede solo giocando, il resto anche nel Focus.
var _level_ink: Control
var _is_stale: bool = true


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet = EnamelSheet.new()
	add_child(_sheet)
	_ink = _paper(_draw_ink)
	_ink.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_level_ink = _paper(_draw_level)


func _paper(painter: Callable) -> Control:
	var paper: Control = Control.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.draw.connect(painter)
	add_child(paper)
	return paper


func _process(delta: float) -> void:
	if _trail > life_share():
		_trail_wait -= delta
		if _trail_wait <= 0.0:
			_trail = maxf(_trail - TRAIL_SPEED * delta, life_share())
			_is_stale = true
	if _kick_left > 0.0:
		_kick_left = maxf(_kick_left - delta, 0.0)
		position = Vector2(0.0, KICK * sin(_kick_left * 60.0) * _kick_left / KICK_SECONDS)
	if _is_stale:
		_is_stale = false
		_carve()
		_ink.queue_redraw()
		_level_ink.queue_redraw()


## La vita del domatore. Ridisegna solo se cambia quello che si vede.
func set_life(life: int, maximum: int) -> void:
	if life == _life and maximum == _life_max:
		return
	if _life > life:
		_trail = maxf(_trail, life_share())
		_trail_wait = TRAIL_WAIT
		_kick_left = KICK_SECONDS
	_life = life
	_life_max = maxi(maximum, 1)
	_trail = maxf(_trail, life_share())
	_is_stale = true


## Il Focus che si può spendere.
func set_focus(amount: float, maximum: float) -> void:
	var most: float = maxf(maximum, 0.001)
	if int(amount) == int(_focus) and is_equal_approx(most, _focus_max):
		return
	_focus = amount
	_focus_max = most
	_is_stale = true


## Il livello della squadra (0 = non si sa) e la sua esperienza.
func set_level(level: int, xp: float, needed: float) -> void:
	if level == _level and _xp == Vector2(floorf(xp), ceilf(needed)):
		return
	_level = level
	_xp = Vector2(floorf(xp), ceilf(needed))
	_is_stale = true


## Tab tenuto premuto: anche i massimi.
func set_details(shown_now: bool) -> void:
	_is_stale = _is_stale or shown_now != _details
	_details = shown_now


## Una riga sotto le barre, al posto della riserva ("" = niente).
func set_note(text: String) -> void:
	_is_stale = _is_stale or text != _note
	_note = text


## Chi è il domatore: il ritratto e la stoffa della sua sciarpa.
func set_picture(picture: Texture2D, cloth: EnamelTones) -> void:
	_picture = picture
	_cloth = cloth
	_is_stale = true


func fade_level(alpha: float) -> void:
	_level_ink.modulate.a = alpha


func life_share() -> float:
	return _life / float(_life_max) if _life >= 0 else 0.0


## Per le prove: "life", "focus", "level" e "note" come si leggono ("" se non si sa), "life_share" e
## "focus_share", "low" (poca vita, tutto rosso), "rect" (dove sta sullo schermo) e "face" (il ritratto).
func shown() -> Dictionary:
	return {"life": _life_text(), "focus": _focus_text(), "level": _level_text(), "note": _note, "life_share": life_share(),
			"focus_share": _focus / _focus_max, "low": _low(), "face": _picture, "rect": Rect2(global_position, Vector2(LIFE_AT.x + LIFE_AREA.x, CENTER.y + REACH))}


func _life_text() -> String:
	if _life < 0:
		return ""
	return "%d/%d" % [_life, _life_max] if _details else str(_life)


func _focus_text() -> String:
	return "%d/%d" % [int(_focus), int(_focus_max)] if _details else str(int(_focus))


func _level_text() -> String:
	if _level <= 0:
		return ""
	return "livello %d\n%d/%d" % [_level, int(_xp.x), int(_xp.y)] if _details else "livello %d" % _level


func _low() -> bool:
	return _life >= 0 and _life < _life_max * LOW_SHARE


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	_sheet.begin()
	_sheet.flat(BACK, colors.ink)
	if _cloth != null:
		_sheet.cloth(CLOTH_AT, CLOTH_AREA, _cloth, 3.0)
	if _life >= 0:
		_bar(LIFE_AT, LIFE_AREA, LIFE_TIP, 12.0, colors.life, life_share(), _trail)
	_bar(FOCUS_AT, FOCUS_AREA, FOCUS_TIP, 11.0, colors.focus, _focus / _focus_max, 0.0)
	_sheet.plate(DIAMOND, colors.life if _low() else colors.charge, 21.0, Vector2(4.0, 40.0), Vector2(240.0, 40.0), 180.0)
	_sheet.commit()


func _bar(at: Vector2, area: Vector2, tip: float, frame_width: float, tones: EnamelTones, share: float, trail: float) -> void:
	# Il pieno comincia dietro il medaglione, dove la lama si vede davvero.
	var from: Vector2 = at + Vector2(32.0, 2.0).rotated(TURN)
	var to: Vector2 = at + Vector2(area.x - 24.0, 2.0).rotated(TURN)
	_sheet.plate(Enamel.blade(at, area, TURN, tip), tones, frame_width, from, to, area.y - 6.0, EnamelSheet.FULL if share >= 1.0 else share, trail if trail > share else 0.0)


func _draw_ink() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	Enamel.face(_ink, _picture, FACE, FACE_CENTER, FACE_WIDTH, FACE_CLIP)
	Enamel.write(_ink, LIFE_NUMBER, _life_text(), LIFE_SIZE, colors.danger if _low() else colors.paper, 1.0, TURN)
	Enamel.write(_ink, FOCUS_NUMBER, _focus_text(), FOCUS_SIZE, colors.paper, 1.0, TURN)
	Enamel.write(_ink, NOTE_AT, _note, LEVEL_SIZE, colors.bright, 0.0, TURN)


func _draw_level() -> void:
	var rows: PackedStringArray = _level_text().split("\n")
	for k: int in rows.size():
		Enamel.write(_level_ink, LEVEL_AT + Vector2(0.0, k * LEVEL_STEP), rows[k], LEVEL_SIZE, Enamel.CONFIG.bright, 0.0, TURN)
