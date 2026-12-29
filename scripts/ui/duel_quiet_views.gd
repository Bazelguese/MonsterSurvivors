class_name DuelQuietViews
extends RefCounted
## Come la camera riprende quello che non è una mossa né un colpo del boss
## (docs/superpowers/specs/2026-12-28-camera-duello-design.md, passo K4): gli ordini del
## domatore, gli effetti che partono da soli, chi va a terra. Come DuelBlowViews è un pezzo del
## regista: lo crea DuelStage. Solo con la camera sempre in movimento; numeri in DuelFlow,
## "Ordini, effetti da soli e KO".

const Kind = DuelOrderData.Kind

var stage: DuelStage


func _init(director: DuelStage) -> void:
	stage = director


## Vero se la camera è quella sempre in movimento.
func on() -> bool:
	return stage.numbers().flow != null


## Quanto ci mette la camera: seconds con quella di prima, flowing con questa.
func seconds(before: float, flowing: float) -> float:
	return flowing if on() else before


# --- Gli ordini ---

## Un ordine è un movimento solo: dal domatore che chiama a quello che l'ordine cambia. whos =
## i mostri che tocca, in ordine (-1 = il domatore; vuoto = il boss); call = quanto dura la
## chiamata, lasts = tutta la scena.
func order(kind: Kind, whos: PackedInt32Array, call: float, lasts: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	var flow: DuelFlow = config.flow
	var called: DuelShot = config.pushed(config.order_shot, config.order_push)
	var rest: float = lasts - call
	match kind:
		Kind.FOCUS:
			var breath: DuelShot = flow.around(config.order_shot, flow.order_turn, flow.order_breath)
			if flow.seconds_for(stage.camera().place(), config.order_shot) <= call * 0.5:
				# Prima finisce di arrivare: se no, con chi sceglie in fretta, la corsa che ha la porta troppo in basso.
				stage.travel([config.order_shot, breath], PackedFloat32Array([call * 0.5, lasts]))
			else:
				stage.travel([breath], PackedFloat32Array([lasts]))
		Kind.WEAK_NOTCHES:
			var target: DuelShot = config.crowd_shot
			# La barra del boss resta: chi chiama si guarda senza avvicinarsi, se no gli occhi ci finiscono sotto.
			_leg([flow.around(config.order_shot, 0.0, 0.0), flow.around(target, 0.0, flow.order_near * 0.5)], [call, lasts])
		Kind.LAST_BOOST, Kind.SAME_ELEMENT:
			# Scorre lungo la squadra, dal primo all'ultimo che risponde.
			_leg([called, _over(whos[0] if not whos.is_empty() else DuelStage.TAMER), _over(whos[-1] if not whos.is_empty() else DuelStage.TAMER)], [call, call + rest * 0.45, lasts])
		Kind.SWAP:
			# Accompagna chi esce fino al domatore, e chi entra fino al suo posto.
			var place: Vector3 = stage.own_place(whos[0])
			var beside: Vector3 = stage.figure_of(DuelStage.TAMER).home.lerp(place, config.swap_beside)
			_leg([called, _on(beside), _on(place)], [call, call + rest * config.swap_leave_share, lasts])
		_:
			if whos[0] == DuelStage.TAMER:
				order(Kind.FOCUS, whos, call, lasts)
			else:
				_leg([called, _on(stage.figure_of(whos[0]).home)], [call, lasts])


## Lo stesso cambio, ma chi ha colpito esce da sé: si parte da dov'è la camera.
func slip_out(slot: int, lasts: float) -> void:
	_leg([_on(stage.own_place(slot))], [lasts])


# Un viaggio che non corre: se la strada è lunga le tappe arrivano un po' dopo.
func _leg(shots: Array[DuelShot], times: Array) -> void:
	var flow: DuelFlow = stage.numbers().flow
	var from: DuelShot = stage.camera().place()
	var at: PackedFloat32Array = PackedFloat32Array()
	var before: float = 0.0
	for k: int in shots.size():
		# Di passaggio non frena: gli basta meno che per partire e fermarsi.
		var needs: float = flow.seconds_for(from, shots[k]) * (1.0 if shots.size() == 1 else flow.pass_haste)
		at.append(maxf(times[k], before + needs))
		before = at[k]
		from = shots[k]
	stage.travel(shots, at)


# La generale, sporta su un posto e più vicina.
func _on(place: Vector3) -> DuelShot:
	var flow: DuelFlow = stage.numbers().flow
	return _leaned(stage.numbers().wide_shot, place, flow.order_lean, flow.order_near)


# La squadra, sporta verso uno di loro.
func _over(who: int) -> DuelShot:
	var flow: DuelFlow = stage.numbers().flow
	return _leaned(stage.numbers().squad_shot, stage.figure_of(who).home, flow.order_lean * 0.5, flow.order_near * 0.5)


func _leaned(shot: DuelShot, place: Vector3, share: float, near: float) -> DuelShot:
	var out: DuelShot = stage.numbers().pushed(shot, near)
	out.look_at += Vector3(place.x - out.look_at.x, 0.0, place.z - out.look_at.z) * share
	return out


# --- Gli effetti che partono da soli ---

## La parola passa al boss: la camera si allontana piano da lui, ma lo tiene in mezzo, così
## quello che gli succede da solo si vede senza tornarci sopra.
func pass_to_boss(lasts: float) -> void:
	stage.look(_boss_view(), lasts)


## Qualcosa colpisce il boss da solo: gli si gira attorno mentre arriva. Torna fra quanti
## secondi lo si vede: se la camera era sui nostri ci va più svelta, e il colpo l'aspetta.
func lone() -> float:
	var flow: DuelFlow = stage.numbers().flow
	var view: DuelShot = flow.around(_boss_view(), flow.lone_turn, flow.lone_near)
	view.look_at.y += flow.orbit_up
	if _sees_boss():
		stage.look(view, flow.lone_look)
		return 0.0
	var needs: float = maxf(flow.seconds_for(stage.camera().place(), view), flow.lone_back)
	stage.look(view, needs)
	return needs * flow.lone_wait


## Quanto ci mette ad andare sul boss per l'ultimo colpo: before con la camera di prima, con
## questa quanto serve per non correre.
func to_boss(before: float) -> float:
	if not on():
		return before
	return maxf(before, stage.numbers().flow.seconds_for(stage.camera().place(), _boss_view()))


func _sees_boss() -> bool:
	var camera: DuelCamera = stage.camera()
	var screen: Rect2 = Rect2(Vector2.ZERO, camera.get_viewport().get_visible_rect().size)
	return not camera.is_position_behind(stage.eyes_point()) and screen.grow(-screen.size.y * 0.05).has_point(camera.unproject_position(stage.eyes_point()))


func _boss_view() -> DuelShot:
	var config: DuelStageConfig = stage.numbers()
	return config.crowd_shot if stage.fighter_count() > 3 else config.close_shot
