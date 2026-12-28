class_name DuelFlow
extends Resource
## La camera del duello sempre in movimento
## (docs/superpowers/specs/2026-12-28-camera-duello-design.md). Se DuelStageConfig ha
## questo nel campo flow la camera non scatta e non si ferma; vuoto = la camera di
## prima. I valori sono in data/config/duel_flow.tres.

## In quanti pezzi si misura la strada della camera.
const CURVE_STEPS: int = 8

@export_group("Le azioni")
## Quante volte più lunghe la carica e il viaggio del colpo: la camera scende sul
## mostro e parte con lui in un movimento solo.
@export var charge_times: float = 2.0
@export var travel_times: float = 1.6
## Quanto dopo l'impatto la camera finisce di arrivare (il doppio, se viene da lontano).
@export var settle: float = 0.25
## Se la strada è lunga la camera lascia chi si carica prima che parta: al più presto a
## questa parte della carica.
@export_range(0.2, 1.0, 0.05) var early: float = 0.75
## I modi di riprendere la stessa azione, uno dopo l'altro: di quanto gira e si alza
## la camera sul mostro (x, y, gradi) e sul boss (z, w).
@export var ways: Array[Vector4] = []
## Quanto più in alto guarda se chi colpisce salta.
@export var leap_up: float = 0.5
## E quanto di più, rispetto ai suoi colpi (blow_up del corpo), per un boss dal volto alto.
@export_range(0.0, 1.0, 0.05) var tall_up: float = 0.45
## L'attacco base, più corto, gira solo di questa parte.
@export_range(0.0, 1.0, 0.05) var base_turn: float = 0.5
## Il colpo buono: il mondo rallenta per tanti secondi, a questo passo, e intanto la
## camera gira attorno al boss di tanti gradi.
@export var slow_seconds: float = 0.55
@export_range(0.05, 1.0, 0.01) var slow_pace: float = 0.12
## L'attacco base, che si usa più spesso, rallenta solo per questa parte.
@export_range(0.0, 1.0, 0.05) var base_slow: float = 0.45
@export var orbit: float = 18.0
@export var orbit_seconds: float = 1.0
## Quanto più da lontano e più in alto guarda, perché il volto del boss resti sotto la sua barra.
@export var orbit_room: float = 1.18
@export var orbit_up: float = 0.45

@export_group("La scelta")
@export var choice_seconds: float = 0.75
@export var swap_seconds: float = 0.45
@export var lean_seconds: float = 0.8
@export_range(0.0, 1.0, 0.01) var lean_share: float = 0.12
@export_range(0.0, 0.5, 0.01) var lean_near: float = 0.09
## Quante volte più larga ondeggia la vista generale rispetto a quella da vicino.
@export var general_sway: float = 2.0

@export_group("Il turno del boss")
@export var help_charge: float = 0.5
@export var help_move: float = 0.5
@export var help_dash: float = 0.45

@export_group("Il movimento")
## Arrivata, continua a girare piano fino a tanti gradi e ad avvicinarsi fino a tanta
## parte della distanza; in tanti secondi fa due terzi della strada.
@export var drift_turn: float = 6.0
@export_range(0.0, 0.3, 0.01) var drift_near: float = 0.05
@export var drift_seconds: float = 2.0
## Se non c'è nessuno da seguire e la strada è più lunga di così (unità), stacco.
@export var cut_distance: float = 8.0
## Un viaggio che correrebbe di più (unità e gradi al secondo) dura di più, al massimo
## tante volte tanto. Quelli che inseguono un colpo no: devono arrivare con lui.
@export var fastest: float = 30.0
@export var fastest_turn: float = 130.0
@export_range(1.0, 3.0, 0.05) var longest: float = 2.5
## Con l'anello da premere si ferma in tanti secondi, senza strappo.
@export var still_seconds: float = 0.12


## Quanti secondi ci vogliono per andare da un'inquadratura all'altra senza correre
## troppo. A metà strada la camera va quasi al doppio della velocità media (PEAK).
func seconds_for(from: DuelShot, to: DuelShot) -> float:
	# La strada è una curva: girando attorno a qualcuno è più lunga della linea dritta.
	var long: float = 0.0
	var last: Vector3 = from.eye()
	for k: int in range(1, CURVE_STEPS + 1):
		var next: Vector3 = DuelShot.between(from, to, float(k) / CURVE_STEPS).eye()
		long += next.distance_to(last)
		last = next
	return DuelCamera.PEAK * maxf(long / fastest, absf(to.turn - from.turn) / fastest_turn)


## I numeri della scena con questi al posto dei loro.
func applied(to: DuelStageConfig) -> DuelStageConfig:
	var out: DuelStageConfig = to.duplicate() as DuelStageConfig
	for what: StringName in [&"choice_seconds", &"swap_seconds", &"lean_seconds", &"lean_share", &"lean_near", &"help_charge", &"help_move", &"help_dash", &"slow_pace"]:
		out.set(what, get(what))
	for what: StringName in [&"base_act", &"assault", &"leap", &"shot", &"sky", &"place", &"support"]:
		var act: DuelAct = (to.get(what) as DuelAct).duplicate() as DuelAct
		act.charge *= charge_times
		act.travel *= travel_times
		out.set(what, act)
	return out


## L'inquadratura girata e alzata secondo il modo numero way; on_boss = quella d'arrivo.
## share = solo in parte (l'attacco base è troppo corto per girare tanto).
func bent(shot: DuelShot, way: int, on_boss: bool, share: float = 1.0) -> DuelShot:
	if ways.is_empty():
		return shot
	var by: Vector4 = ways[way % ways.size()] * share
	var out: DuelShot = shot.duplicate() as DuelShot
	out.source = shot.origin()
	out.turn += by.z if on_boss else by.x
	out.tilt += by.w if on_boss else by.y
	return out


## La stessa inquadratura, girata attorno a quello che guarda.
func orbited(shot: DuelShot) -> DuelShot:
	var out: DuelShot = shot.duplicate() as DuelShot
	out.source = shot.origin()
	out.turn += orbit
	out.distance *= orbit_room
	out.look_at.y += orbit_up
	return out
