class_name DuelThreatEye
extends DuelHudPart
## "Nel mirino": nel turno del giocatore, un occhio rosso sopra chi riceverà il
## primo attacco del boss (docs/PIANO_INTERVENTI.md, sezione 5). Si sposta mentre
## si gioca, e batte più forte se il bersaglio ha poca vita.

const EYE: Color = Color(1.0, 0.16, 0.24)
const LID_POINTS: int = 14

## La testa di chi è nel mirino (0-1 sullo schermo), e dove sta l'occhio adesso.
var _head: Vector2 = Vector2.INF
var _at_now: Vector2 = Vector2.INF
var _beat: float = 0.0


func wanted() -> bool:
	return state.with_help and state.threat >= 0 and state.side == DuelSystem.Side.PLAYER and not state.ended and not state.in_scene and _head.is_finite()


## La testa di chi è nel mirino, da 0 a 1 sullo schermo.
func look_at_head(at: Vector2) -> void:
	_head = at


func area() -> Rect2:
	if _open <= 0.5 or not wanted() or not _at_now.is_finite():
		return Rect2()
	var box: Vector2 = Vector2(config.eye_width, config.eye_width * 0.62)
	return Rect2(_at_now - box * 0.5, box)


# Vero se chi è nel mirino rischia grosso.
func _in_danger() -> bool:
	if state.threat == 0:
		return float(state.tamer_hp) / state.tamer_max_hp <= config.eye_danger_life
	var life: Vector2 = state.life.get(state.threat - 1, Vector2.ONE)
	return life.x / maxf(life.y, 1.0) <= config.eye_danger_life


func _live(delta: float) -> void:
	if not wanted():
		return
	var goal: Vector2 = _head * get_viewport_rect().size - Vector2(0.0, config.eye_above)
	_at_now = _at_now.lerp(goal, 1.0 - exp(-config.popup_follow * delta)) if _at_now.is_finite() else goal
	_beat += delta * (config.eye_beat_danger if _in_danger() else config.eye_beat)
	queue_redraw()


func _paint() -> void:
	if not _at_now.is_finite():
		return
	# Un battito: si gonfia in fretta e torna piano.
	var pulse: float = pow(1.0 - fposmod(_beat, 1.0), 3.0)
	var half: float = config.eye_width * 0.5 * (1.0 + pulse * (0.22 if _in_danger() else 0.1))
	_lay(_at_now)
	draw_colored_polygon(_lids(half * 1.5), Color(EYE, 0.16 + 0.22 * pulse))
	draw_colored_polygon(_lids(half * 1.14), INK)
	draw_colored_polygon(_lids(half), EYE.darkened(0.35))
	draw_circle(Vector2.ZERO, half * 0.42, EYE.lightened(0.15 + 0.3 * pulse))
	draw_colored_polygon(PackedVector2Array([Vector2(0.0, -half * 0.4), Vector2(half * 0.11, 0.0), Vector2(0.0, half * 0.4), Vector2(-half * 0.11, 0.0)]), INK)


# La sagoma dell'occhio, a mandorla, larga due volte half.
func _lids(half: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for k: int in LID_POINTS:
		var x: float = lerpf(-1.0, 1.0, float(k) / LID_POINTS)
		out.append(Vector2(x * half, -(1.0 - x * x) * half * 0.56))
	for k: int in LID_POINTS:
		var x: float = lerpf(1.0, -1.0, float(k) / LID_POINTS)
		out.append(Vector2(x * half, (1.0 - x * x) * half * 0.46))
	return out
