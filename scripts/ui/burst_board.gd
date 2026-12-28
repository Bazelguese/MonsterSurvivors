class_name BurstBoard
extends HudPiece
## Nella raffica, in alto: quanti ne ha presi il colpo, e cosa gli è successo (smalto, passo S3). Un numero
## grande e poche parole. Solo disegno: FocusCinema dice cosa. Tempo reale.

const AT: Vector2 = Vector2(856.0, 108.0)
const NUMBER: int = 180
const WORD: int = 84
const LINE: int = 46
const LINE_STEP: float = 52.0
const TURN: float = -0.04
const POP_SECONDS: float = 0.12
const FADE: float = 0.25
const REACTION: Color = Color(1.0, 0.62, 0.88)
const INTERLOCK: Color = Color(0.6, 1.0, 0.85)

var _hits: int = 0
var _lines: Array[Array] = []  # [testo, colore]
var _age: float = INF
var _seconds: float = 1.0


## hits = quanti colpiti; weak = quanti deboli; down = quanti a terra; reactions = le reazioni partite;
## locks = gli incastri scattati.
func show_shot(hits: int, weak: int, down: int, reactions: PackedStringArray, locks: PackedStringArray, seconds: float) -> void:
	_hits = hits
	_lines.clear()
	if weak > 0:
		_lines.append(["tutti deboli" if weak >= hits and hits > 1 else "debole!" if hits <= 1 else "%d deboli" % weak, Enamel.CONFIG.bright])
	if down > 0:
		_lines.append(["%d a terra" % down, Enamel.CONFIG.paper])
	for reaction: String in reactions:
		_lines.append([reaction, REACTION])
	for lock: String in locks:
		_lines.append(["incastro: %s" % lock, INTERLOCK])
	_seconds = seconds
	_age = INF if hits <= 0 and _lines.is_empty() else 0.0


## Le scritte di adesso ("" = niente). Per le prove.
func shown() -> String:
	if _age >= _seconds:
		return ""
	return " | ".join(PackedStringArray([("%d %s" % [_hits, _word()]) if _hits > 0 else ""] + _lines.map(func(line: Array) -> String: return line[0])))


func _word() -> String:
	return "colpito" if _hits == 1 else "colpiti"


func _process(delta: float) -> void:
	_age += delta
	visible = _age < _seconds
	if not visible:
		return
	pivot_offset = AT + Vector2(200.0, 80.0)
	scale = Vector2.ONE * (1.0 + 0.4 * maxf(1.0 - _age / POP_SECONDS, 0.0))
	modulate.a = clampf((_seconds - _age) / FADE, 0.0, 1.0)
	super(delta)


func _signature() -> String:
	return "%d %s" % [_hits, _lines]


func _head_wide() -> float:
	return Enamel.wide(str(_hits), NUMBER) + 14.0 if _hits > 0 else 0.0


func _carve() -> void:
	var wide: float = _head_wide() + (Enamel.wide(_word(), WORD) if _hits > 0 else 0.0)
	for line: Array in _lines:
		wide = maxf(wide, _head_wide() + Enamel.wide(line[0], LINE))
	var tall: float = maxf(84.0 + LINE_STEP * _lines.size(), 128.0 if _hits > 0 else 0.0)
	_sheet.flat(PackedVector2Array([AT + Vector2(-34.0, 6.0), AT + Vector2(wide * 0.3, -22.0), AT + Vector2(wide + 40.0, -34.0), AT + Vector2(wide + 56.0, tall * 0.5),
			AT + Vector2(wide + 14.0, tall + 6.0), AT + Vector2(-8.0, tall + 34.0)]), Enamel.CONFIG.ink)


func _write() -> void:
	var x: float = AT.x + _head_wide()
	if _hits > 0:
		Enamel.write(_ink, Vector2(AT.x, AT.y + 128.0), str(_hits), NUMBER, EnamelLetters.GOLD, 0.0, TURN)
		Enamel.write(_ink, Vector2(x, AT.y + 60.0), _word(), WORD, Enamel.CONFIG.paper, 0.0, TURN)
	for k: int in _lines.size():
		Enamel.write(_ink, Vector2(x + 4.0, AT.y + 60.0 + LINE_STEP * (k + 1)), _lines[k][0], LINE, _lines[k][1], 0.0, TURN)
