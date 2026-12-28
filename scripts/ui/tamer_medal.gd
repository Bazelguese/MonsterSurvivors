class_name TamerMedal
extends Control
## Il domatore, in alto a sinistra (smalto; dal passo S2b lo schermo "respira"): il suo volto in un rombo del
## colore della sciarpa, la vita e il Focus come due fili, col numero
## del Focus che si può spendere. Quando la vita è poca il filo cresce in una lama rossa col suo numero, e il rombo diventa rosso. Dopo un colpo la vita lascia per un
## attimo la scia chiara di quanto si è perso.
## Con details (Tab) si leggono tutti i numeri coi loro massimi, e il livello della squadra.
## Solo disegno: i numeri glieli dà l'HUD. Se la vita non si sa (scene senza domatore) c'è solo il Focus.

const TURN: float = -0.03
const CENTER: Vector2 = Vector2(80.0, 84.0)
const REACH: float = 70.0
## La vita: il filo, e la lama in cui cresce.
const LIFE_AT: Vector2 = Vector2(134.0, 46.0)
const LIFE_AREA: Vector2 = Vector2(310.0, 18.0)
const LIFE_WIDE_AT: Vector2 = Vector2(122.0, 36.0)
const LIFE_WIDE: Vector2 = Vector2(400.0, 42.0)
const LIFE_TIP: float = 32.0
const LIFE_NUMBER: Vector2 = Vector2(508.0, 76.0)
const LIFE_SIZE: int = 68
## Con Tab il numero ha anche il massimo: più piccolo, per stare nella lama.
const LIFE_FULL_NUMBER: Vector2 = Vector2(500.0, 62.0)
const LIFE_FULL_SIZE: int = 46
## Il Focus; sotto c'è la barra dell'All-Out (AllOutBar).
const FOCUS_AT: Vector2 = Vector2(137.0, 81.0)
const FOCUS_AREA: Vector2 = Vector2(225.0, 13.0)
const FOCUS_NUMBER: Vector2 = Vector2(376.0, 93.0)
const FOCUS_SIZE: int = 40
## Di quanto scende il Focus quando la vita cresce.
const FOCUS_DROP: float = 8.0
const LEVEL_AT: Vector2 = Vector2(552.0, 60.0)
const LEVEL_SIZE: int = 30
const LEVEL_STEP: float = 30.0
## La riga che nel Focus prende il posto dell'All-Out (a che punto è la classe).
const NOTE_AT: Vector2 = Vector2(144.0, 134.0)
## Del ritratto (256 pixel): il pezzo che si vede, dove va e quanto è largo.
const FACE: Rect2 = Rect2(20.0, 14.0, 230.0, 204.0)
const FACE_CENTER: Vector2 = Vector2(82.0, 73.0)
const FACE_WIDTH: float = 137.0
const DIAMOND: PackedVector2Array = [Vector2(80, 14), Vector2(150, 84), Vector2(80, 154), Vector2(10, 84)]
const FACE_CLIP: PackedVector2Array = [Vector2(-10, -30), Vector2(178, -30), Vector2(145, 84), Vector2(80, 142), Vector2(15, 84)]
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
# Quanto è cresciuta la vita, 0-1.
var _swell: float = 0.0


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
	var wanted: float = 1.0 if _low() or (_details and _life >= 0) else 0.0
	if _swell != wanted:
		_swell = move_toward(_swell, wanted, delta / HudNews.CONFIG.swell_seconds)
		_is_stale = true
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


## Chi è il domatore: il suo ritratto e la stoffa della sua sciarpa, di cui è il rombo.
func set_picture(picture: Texture2D, cloth: EnamelTones) -> void:
	_picture = picture
	_cloth = cloth
	_is_stale = true


func fade_level(alpha: float) -> void:
	_level_ink.modulate.a = alpha


func life_share() -> float:
	return _life / float(_life_max) if _life >= 0 else 0.0


## Per le prove: "life" (il numero, che si legge solo se è poca o con Tab: "grown"), "focus", "level" (solo con
## Tab) e "note" come si leggono ("" se non si sa), "life_share" e "focus_share", "low" (poca vita, tutto
## rosso), "rect" (dove sta sullo schermo) e "face" (il ritratto).
func shown() -> Dictionary:
	var wide: float = LIFE_WIDE_AT.x + LIFE_WIDE.x if _swell > 0.0 else LIFE_AT.x + LIFE_AREA.x + 10.0
	return {"life": _life_text(), "focus": _focus_text(), "level": _level_text(), "note": _note, "life_share": life_share(), "grown": _swell >= 1.0,
			"focus_share": _focus / _focus_max, "low": _low(), "face": _picture, "rect": Rect2(global_position - position, Vector2(wide, CENTER.y + REACH + 6.0))}


func _life_text() -> String:
	if _life < 0:
		return ""
	return "%d/%d" % [_life, _life_max] if _details else str(_life)


func _focus_text() -> String:
	return "%d/%d" % [int(_focus), int(_focus_max)] if _details else str(int(_focus))


func _level_text() -> String:
	return "livello %d\n%d/%d" % [_level, int(_xp.x), int(_xp.y)] if _details and _level > 0 else ""


func _low() -> bool:
	return _life >= 0 and _life < _life_max * LOW_SHARE


func _carve() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	_sheet.begin()
	if _life >= 0 and _swell > 0.0:
		var at: Vector2 = LIFE_AT.lerp(LIFE_WIDE_AT, _swell)
		var area: Vector2 = LIFE_AREA.lerp(LIFE_WIDE, _swell)
		_sheet.plate(Enamel.blade(at, area, TURN, LIFE_TIP), colors.life, 7.0, at + Vector2(22.0, 1.0).rotated(TURN), at + Vector2(area.x - 16.0, 1.0).rotated(TURN), area.y - 6.0,
				EnamelSheet.FULL if life_share() >= 1.0 else life_share(), _trail if _trail > life_share() else 0.0)
	elif _life >= 0:
		_sheet.thread(LIFE_AT, LIFE_AREA, colors.life, life_share(), _trail, TURN)
	_sheet.thread(FOCUS_AT + Vector2(0.0, FOCUS_DROP * _swell), FOCUS_AREA, colors.focus, _focus / _focus_max, 0.0, TURN)
	_sheet.flat(Enamel.shifted(DIAMOND, Vector2(5.0, 7.0)), colors.shadow)
	_sheet.rays(DIAMOND, colors.life if _low() else (_cloth if _cloth != null else colors.charge), CENTER, 0.2, REACH)
	_sheet.commit()


func _draw_ink() -> void:
	var colors: EnamelConfig = Enamel.CONFIG
	Enamel.face(_ink, _picture, FACE, FACE_CENTER, FACE_WIDTH, FACE_CLIP)
	if _swell >= 1.0:
		Enamel.write(_ink, LIFE_FULL_NUMBER if _details else LIFE_NUMBER, _life_text(), LIFE_FULL_SIZE if _details else LIFE_SIZE, colors.danger if _low() else colors.paper, 1.0, TURN)
	Enamel.write(_ink, FOCUS_NUMBER + Vector2(0.0, FOCUS_DROP * _swell), _focus_text(), FOCUS_SIZE, colors.paper, 0.0, TURN)
	Enamel.write(_ink, NOTE_AT, _note, LEVEL_SIZE, colors.bright, 0.0, TURN)


func _draw_level() -> void:
	var rows: PackedStringArray = _level_text().split("\n")
	for k: int in rows.size():
		Enamel.write(_level_ink, LEVEL_AT + Vector2(0.0, k * LEVEL_STEP), rows[k], LEVEL_SIZE, Enamel.CONFIG.bright, 0.0, TURN)
