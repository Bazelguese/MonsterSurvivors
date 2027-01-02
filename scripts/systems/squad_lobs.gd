class_name SquadLobs
extends RefCounted
## Gli attacchi base che volano in alto e cadono: la palla di fango dell'elefante (BaseAttack.LOB), la
## favilla dell'upupa (EMBER) e l'osso del gipeto (BONE). Colpiscono dove cadono, dopo base_attack_flight secondi. È un pezzo
## della Squadra: i segnali sono i suoi. In volo le disegna SignView (l'osso YarnView).

class Ball:
	var owner: int = -1
	var ember: bool = false
	var bone: bool = false
	## La pallina del granchio, e quanto vale rispetto al suo attacco base.
	var sand: bool = false
	var worth: float = 1.0
	var from: Vector2
	var to: Vector2
	## Da che altezza parte, e quanto in alto passa.
	var up: float = 0.0
	var height: float = 0.0
	var time: float = 0.0
	var total: float = 0.1
	var size: float = 1.0

var _squad: Squad
var balls: Array[Ball] = []


func _init(squad: Squad) -> void:
	_squad = squad


func clear() -> void:
	balls.clear()


func drop(m: int) -> void:
	balls = balls.filter(func(ball: Ball) -> bool: return ball.owner != m)


## Il mostro m tira da origin al più vicino entro reach (l'osso del gipeto sceglie da sé). Risponde dove (INF = nessuno).
func throw(m: int, data: MonsterData, origin: Vector2, reach: float, area: float) -> Vector2:
	var drops: bool = data.base_attack_kind == MonsterData.BaseAttack.BONE
	var target: Vector2 = _squad._trophies.target(m, data, origin, reach) if drops else _squad._fruits.aim(m, data, origin, reach)
	if not target.is_finite():
		return target
	var ball: Ball = Ball.new()
	ball.owner = m
	ball.bone = drops
	ball.ember = data.base_attack_kind == MonsterData.BaseAttack.EMBER
	ball.from = origin
	ball.to = target
	var tall: float = _squad._sprite_size(m)
	ball.up = tall * (0.85 if ball.ember else 0.6)
	ball.height = data.base_attack_height
	ball.total = maxf(data.base_attack_flight, 0.02)
	ball.size = data.base_attack_radius * area
	balls.append(ball)
	return target


## Il mostro m tira una pallina da from fino a to, forte worth volte il suo attacco base.
func toss(m: int, from: Vector2, to: Vector2, data: MonsterData, area: float, worth: float) -> void:
	var ball: Ball = Ball.new()
	ball.owner = m
	ball.sand = true
	ball.worth = worth
	ball.from = from
	ball.to = to
	ball.up = 0.6
	ball.height = data.base_attack_height
	ball.total = maxf(data.base_attack_flight, 0.02)
	ball.size = data.base_attack_radius * area
	balls.append(ball)


func advance(sim_delta: float) -> void:
	if sim_delta <= 0.0:
		return
	for k: int in range(balls.size() - 1, -1, -1):
		var ball: Ball = balls[k]
		ball.time += sim_delta
		if ball.time < ball.total:
			continue
		balls.remove_at(k)
		if ball.owner < _squad.monsters.size():
			var blow: AttackInfo = _squad._base_attack(ball.owner, _squad.monsters[ball.owner])
			blow.damage *= ball.worth
			_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, ball.to, ball.to, ball.size, blow)


## Dov'è adesso una palla: il punto a terra e quanto è alta.
static func place_of(ball: Ball) -> Vector3:
	var share: float = clampf(ball.time / ball.total, 0.0, 1.0)
	var at: Vector2 = ball.from.lerp(ball.to, share)
	return Vector3(at.x, lerpf(ball.up, 0.1, share) + sin(share * PI) * ball.height, at.y)
