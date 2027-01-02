class_name DuelBlowViews
extends RefCounted
## Come la camera sempre in movimento riprende gli attacchi del boss
## (docs/superpowers/specs/2026-12-28-camera-duello-design.md, passo K3). Un colpo solo, o una
## raffica: gira attorno a chi lo prende e stringe fino all'ultimo. Una spazzata: segue la mano dal
## primo all'ultimo. I pugni a terra: si sporge su ogni bersaglio insieme al suo pugno. La presa e
## l'attacco speciale hanno la loro. Come DuelAlarm è un pezzo del regista: lo crea DuelStage, e lavora
## solo se c'è DuelFlow, dove stanno i numeri (gruppo "I colpi del boss").
## Le inquadrature si stringono da sole finché ci stanno gli occhi del boss, sotto la sua barra e fuori
## dai foglietti, e chi prende i colpi.

## Di quanto si riduce il movimento per volta, se qualcosa uscirebbe dallo schermo.
const STEPS: int = 8
## Quanto del corpo di chi si guarda deve stare nello schermo.
const IN_VIEW: float = 0.8
## Se le manca di più (secondi) la camera non è ancora arrivata.
const ON_THE_WAY: float = 0.1

var stage: DuelStage


func _init(director: DuelStage) -> void:
	stage = director


## Partono i colpi: impacts = fra quanti secondi arriva ognuno, first e last = da chi a chi passa una
## spazzata, drawn = chi prende ogni pugno (vuoto = non sono pugni), voice = colpisce con la voce.
func begin(aimed: int, impacts: PackedFloat32Array, all: bool, first: int, last: int, drawn: PackedInt32Array, voice: bool = false) -> void:
	var flow: DuelFlow = stage.numbers().flow
	if flow == null or impacts.is_empty():
		return
	var shots: Array[DuelShot] = []
	var times: PackedFloat32Array = PackedFloat32Array()
	if not drawn.is_empty():
		for hit: int in mini(drawn.size(), impacts.size()):
			shots.append(_leaning([drawn[hit]], flow.pound_lean, flow.pound_near))
			times.append(impacts[hit])
	elif all:
		# Chi passa con la mano da una parte all'altra; se il colpo arriva da lontano su tutti gira soltanto.
		var ends: float = impacts[-1] + flow.sweep_seconds.y
		if stage.boss_figure().hits_by_hand() and stage.boss_figure().model().worn_body() > 0 and not stage.boss_figure().body().sweep_torn.is_empty():
			# Da dietro la squadra, bassa: quello che spazza le passa davanti.
			var body: BossBodyData = stage.boss_figure().body()
			for k: int in body.sweep_torn.size():
				shots.append(stage.framed(body.sweep_torn[k], DuelStage.TAMER))
				times.append(impacts[-1] + body.sweep_torn_times[k])
			unhurried(shots, times)
		elif first != last:
			shots.append(_leaning([first], flow.sweep_lean, flow.sweep_near))
			times.append(maxf(impacts[-1] - flow.sweep_seconds.x, 0.2))
			shots.append(_leaning([last], flow.sweep_lean, flow.sweep_near))
			times.append(ends)
		else:
			shots.append(_around(stage.roomy(stage.numbers().wide_shot), stage.standing()))
			times.append(ends)
	else:
		var ends: float = impacts[-1] + flow.settle
		# Se sta ancora arrivando dove si vedono i colpi, prima ci arriva: se no, di corsa, passerebbe oltre.
		var left: float = stage.camera().time_left()
		if left > ON_THE_WAY and left < ends - flow.settle:
			shots.append(stage.camera().aim())
			times.append(left)
		if voice:
			# Gli sta addosso mentre si gonfia; poi torna indietro insieme alla sua voce, in un movimento solo.
			var calls: float = maxf(impacts[0] - stage.boss_figure().body().voice_seconds - flow.voice_early, 0.2)
			var close: DuelShot = stage.throat_shot(aimed)
			close.distance *= 1.0 - flow.blow_near
			# Se la strada è lunga sta meno vicina: quando il colpo arriva deve già farlo vedere, senza correre.
			var back: float = impacts[0] + flow.voice_late - calls
			var wide: DuelShot = stage.blow_on(aimed)
			close = DuelShot.between(wide, close, minf(back / (flow.seconds_for(close, wide) * flow.voice_calm), 1.0))
			shots = [close, wide]
			times = PackedFloat32Array([calls, calls + back])
			shots.append(_around(stage.blow_on(aimed), PackedInt32Array([aimed])))
			times.append(maxf(ends, times[1] + 0.3))
			# Chi arriva da lontano (da chi interviene) non fa in tempo a passare dalla gola: va dritto dove arriva il colpo.
			if flow.seconds_for(stage.camera().place(), close) > calls:
				shots.remove_at(0)
				times.remove_at(0)
			stage.camera().travel(shots, times, 0.0, false)
			return
		shots.append(_around(stage.camera().aim(), PackedInt32Array([aimed])))
		times.append(ends)
	stage.camera().travel(shots, times, 0.0, not drawn.is_empty())


## Un viaggio scritto a tempo, che parte da dove la camera è adesso: se alla prima inquadratura non fa in tempo ad
## arrivare senza correre la salta, e dove serve arriva più tardi.
func unhurried(shots: Array[DuelShot], times: PackedFloat32Array) -> void:
	var flow: DuelFlow = stage.numbers().flow
	var place: DuelShot = stage.camera().place()
	while shots.size() > 1 and flow.seconds_for(place, shots[0]) > times[0] and flow.seconds_for(place, shots[1]) <= times[1]:
		shots.remove_at(0)
		times.remove_at(0)
	for k: int in shots.size():
		times[k] = maxf(times[k], flow.seconds_for(place, shots[k]) if k == 0 else times[k - 1] + 0.3)


## Il boss si carica per l'attacco speciale: la camera gli si avvicina piano, girandogli attorno.
func special_charges(seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	var close: DuelShot = config.roar_shot.duplicate() as DuelShot
	close.source = config.roar_shot
	close.turn += config.flow.special_turn
	close.distance *= 1.0 - config.flow.special_near
	var arrives: float = minf(config.flow.seconds_for(stage.camera().place(), config.roar_shot), seconds * 0.5)
	stage.travel([config.roar_shot, close], PackedFloat32Array([arrives, seconds + config.flow.settle]))


## La presa: su, addosso al volto, attorno a lui, e poi giù con lo schianto. close = il volto da vicino,
## home = l'inquadratura dei colpi; i tempi da adesso.
func grab(close: DuelShot, home: DuelShot, arrives: float, leaves: float, who: int) -> void:
	var flow: DuelFlow = stage.numbers().flow
	var around: DuelShot = close.duplicate() as DuelShot
	around.source = close.origin()
	around.turn += flow.grab_turn * (signf(home.turn - close.turn) if home.turn != close.turn else 1.0)
	around.distance *= 1.0 - flow.grab_near
	arrives = clampf(flow.seconds_for(stage.camera().place(), close), arrives, leaves * 0.6)
	# Parte senza fermarsi: metà della corsa la fa mentre se ne va da lui.
	var back: float = leaves + clampf(flow.seconds_for(around, home), flow.grab_back.x, flow.grab_back.y)
	# Mentre schianta si alza anche lui: un po' più da lontano.
	var last: DuelShot = home.duplicate() as DuelShot
	last.source = home.origin()
	last.distance *= flow.blow_wide
	last.look_at.y += flow.blow_up * 0.5
	stage.travel([close, around, last], PackedFloat32Array([arrives, leaves, back]), who)


# shot girata attorno a quello che guarda e più vicina, finché tutti quelli che contano si vedono.
func _around(shot: DuelShot, who: PackedInt32Array) -> DuelShot:
	var flow: DuelFlow = stage.numbers().flow
	# Prima gira quanto può, poi si avvicina quanto può.
	var turned: DuelShot = _widest(func(share: float) -> DuelShot:
		var out: DuelShot = shot.duplicate() as DuelShot
		out.source = shot.origin()
		out.turn -= flow.blow_turn * share
		return out, who, true)
	return _widest(func(share: float) -> DuelShot:
		var out: DuelShot = turned.duplicate() as DuelShot
		out.source = shot.origin()
		out.distance *= 1.0 - flow.blow_near * share
		out.look_at.y += flow.blow_up * share
		return out, who)


# L'inquadratura larga sporta verso chi prende il colpo.
func _leaning(who: Array[int], lean: float, near: float) -> DuelShot:
	var wide: DuelShot = stage.roomy(stage.numbers().wide_shot)
	var at: Vector3 = stage.place_of(who[0])
	return _widest(func(share: float) -> DuelShot:
		var out: DuelShot = wide.duplicate() as DuelShot
		out.source = wide.origin()
		out.look_at += Vector3(at.x - wide.look_at.x, 0.0, at.z - wide.look_at.z) * lean * share
		out.distance *= 1.0 - near * share
		out.look_at.y += stage.numbers().flow.blow_up * share
		return out, PackedInt32Array(who))


# Il movimento più ampio (both_ways = anche dall'altra parte) in cui ci stanno ancora il boss e chi
# prende il colpo: si vedono bene, o almeno quanto senza muoversi.
func _widest(make: Callable, who: PackedInt32Array, both_ways: bool = false) -> DuelShot:
	var still: DuelShot = make.call(0.0)
	for k: int in STEPS:
		for way: float in ([1.0, -1.0] if both_ways else [1.0]):
			var shot: DuelShot = make.call((1.0 - float(k) / STEPS) * way)
			if _shows(shot, still, who):
				return shot
	return still


# Vero se in shot si vedono gli occhi del boss, dove sarà per colpire, e chi c'è in who, o almeno
# quanto in still.
func _shows(shot: DuelShot, still: DuelShot, who: PackedInt32Array) -> bool:
	var config: DuelStageConfig = stage.numbers()
	var eyes: Rect2 = stage.eyes_seen(shot, stage.boss_place(), 0.0)
	var before: Rect2 = stage.eyes_seen(still, stage.boss_place(), 0.0)
	var room: float = config.flow.eyes_room
	if eyes.position.y < minf(config.alarm_eyes_top + room, before.position.y) or eyes.end.y > 1.0 or eyes.position.x < 0.0 or eyes.end.x > 1.0:
		return false
	if eyes.end.x > maxf(config.alarm_eyes_corner.x, before.end.x) and eyes.position.y < config.alarm_eyes_corner.y + room:
		return false
	var low: float = 1.0 - 2.0 * config.flow.low_line
	return Array(who).all(func(one: int) -> bool:
		return _seen_part(shot, one) >= minf(IN_VIEW, _seen_part(still, one)) and stage.seen_in(shot, one).position.y >= minf(low, stage.seen_in(still, one).position.y))


# Quanta parte del suo corpo sta nello schermo.
func _seen_part(shot: DuelShot, who: int) -> float:
	var wide: float = stage.screen_shape()
	var body: Rect2 = stage.seen_in(shot, who)
	return body.intersection(Rect2(-wide, -1.0, wide * 2.0, 2.0)).get_area() / body.get_area() if body.has_area() else 0.0
