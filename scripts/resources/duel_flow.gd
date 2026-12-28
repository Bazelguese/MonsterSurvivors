class_name DuelFlow
extends Resource
## La camera del duello sempre in movimento
## (docs/superpowers/specs/2026-12-28-camera-duello-design.md). Se DuelStageConfig ha
## questo nel campo flow la camera non scatta e non si ferma; vuoto = la camera di
## prima. I valori sono in data/config/duel_flow.tres.

## In quanti pezzi si misura la strada della camera.
const CURVE_STEPS: int = 16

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
## Chi posa qualcosa a terra resta davanti alla camera: per lui si alza solo di tanto.
@export_range(0.0, 1.0, 0.05) var tall_place: float = 0.25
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

## Chi si carica si vede da vicino, col boss dietro: la camera si abbassa, al più di tanti gradi, finché gli
## occhi del boss stanno sotto questa parte dello schermo (se no dietro c'è un corpo senza testa).
@export_range(0.0, 0.3, 0.01) var face_top: float = 0.07
@export var face_tilt: float = 11.0
## Con le bande nere (CHIUDE!, All-Out) ancora più giù: ne coprono tanta parte.
@export_range(0.0, 0.2, 0.01) var face_bands: float = 0.08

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

@export_group("I colpi del boss")
## Un colpo, o una raffica: mentre arriva la camera gira di tanti gradi e si avvicina di tanta parte.
@export var blow_turn: float = 8.0
@export_range(0.0, 0.5, 0.01) var blow_near: float = 0.05
## Avvicinandosi alza lo sguardo di tante unità: il boss, colpendo, si alza anche lui. Per lo stesso
## motivo di fianco sta un po' più lontana (tante volte la distanza).
@export var blow_up: float = 0.45
@export var blow_wide: float = 1.08
## La spazzata: quanto si sporge verso il primo e poi verso l'ultimo, quanto si avvicina, e da quanti
## secondi prima a quanti dopo l'impatto passa dall'uno all'altro.
@export_range(0.0, 1.0, 0.01) var sweep_lean: float = 0.2
@export_range(0.0, 0.5, 0.01) var sweep_near: float = 0.07
@export var sweep_seconds: Vector2 = Vector2(0.45, 0.35)
## Il boss colpisce con la voce: mentre si gonfia, quanto si sporge verso la gola e quanto si avvicina;
## da quanti secondi prima che abbai a quanti dopo l'impatto torna a far vedere tutti e due.
@export_range(0.0, 1.0, 0.01) var voice_lean: float = 0.72
@export_range(0.0, 0.6, 0.01) var voice_near: float = 0.36
## E di quante unità guarda più in alto della gola: gonfiandosi alza la testa.
@export var voice_up: float = 0.9
@export var voice_early: float = 0.18
@export var voice_late: float = 0.04
## Se la strada è lunga, quante volte il tempo che ci metterebbe andando al suo massimo.
@export var voice_calm: float = 1.25
## I pugni a terra: quanto si sporge su ogni bersaglio e quanto si avvicina.
@export_range(0.0, 1.0, 0.01) var pound_lean: float = 0.22
@export_range(0.0, 0.5, 0.01) var pound_near: float = 0.09
## Quanto posto in più si lascia sopra gli occhi del boss (parte dello schermo): colpendo si alza.
@export_range(0.0, 0.2, 0.01) var eyes_room: float = 0.05
## I piedi di chi prende il colpo stanno sopra questa parte dello schermo: sotto ci sono le caselle.
@export_range(0.5, 1.0, 0.01) var low_line: float = 0.83
## La presa: attorno al volto, mentre lo guarda, e in quanti secondi torna giù con lui
## (di solito, e al massimo se la strada è lunga: poi arriva lo schianto).
@export var grab_turn: float = 7.0
@export_range(0.0, 0.5, 0.01) var grab_near: float = 0.0
@export var grab_back: Vector2 = Vector2(0.55, 0.85)
## L'attacco speciale: attorno al boss che si carica.
@export var special_turn: float = 7.0
@export_range(0.0, 0.5, 0.01) var special_near: float = 0.09

@export_group("Ordini, effetti da soli e KO")
## Quante volte più lunga la scena di un ordine: la camera va dal domatore a quello che cambia
## in un movimento solo.
@export var order_times: float = 1.15
## Ma mai più di tanti secondi per colpa sua.
@export var order_most: float = 1.7
## Quanto si sporge verso chi l'ordine tocca e quanto gli si avvicina.
@export_range(0.0, 1.0, 0.01) var order_lean: float = 0.3
@export_range(0.0, 0.5, 0.01) var order_near: float = 0.16
## Quando il domatore si concentra: quanto gli gira attorno, e quanto gli si avvicina (sotto
## zero si allarga: più da vicino il mostro davanti coprirebbe gli occhi del boss).
@export var order_turn: float = -6.0
@export_range(-0.3, 0.5, 0.01) var order_breath: float = -0.08
## Un effetto parte da solo: quanto gira attorno al boss, quanto gli si avvicina, in quanti secondi.
@export var lone_turn: float = 9.0
@export_range(0.0, 0.5, 0.01) var lone_near: float = 0.1
@export var lone_look: float = 1.2
## Se il boss era fuori dallo schermo: in quanti secondi ci torna, e dopo quale parte il colpo arriva.
@export var lone_back: float = 0.75
@export_range(0.0, 1.0, 0.05) var lone_wait: float = 0.7
## Uno dei nostri va a terra (o si salva), il boss va a terra, ruggisce, dorme: in quanti
## secondi la camera ci arriva.
@export var fall_look: float = 0.8
## Il nome di chi è caduto compare dopo questa parte del viaggio: prima lo coprirebbe.
@export_range(0.0, 1.0, 0.05) var fall_title: float = 0.6
@export var down_look: float = 0.85
@export var roar_look: float = 0.6
@export var sleep_look: float = 0.8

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
## Dove passa soltanto non frena: a una tappa le basta questa parte del tempo.
@export_range(0.3, 1.0, 0.05) var pass_haste: float = 0.6
## Più in basso di così (unità da terra) l'occhio non va: passando fra due inquadrature basse
## finirebbe sotto il terreno.
@export var lowest: float = 0.4
## Con l'anello da premere si ferma in tanti secondi, senza strappo.
@export var still_seconds: float = 0.12


## Quanti secondi ci vogliono per andare da un'inquadratura all'altra senza correre
## troppo. A metà strada la camera va quasi al doppio della velocità media (PEAK).
func seconds_for(from: DuelShot, to: DuelShot) -> float:
	# La strada è una curva: girando attorno a qualcuno in certi tratti l'occhio corre di più.
	var most: float = 0.0
	var last: Vector3 = from.eye()
	for k: int in range(1, CURVE_STEPS + 1):
		var at: float = float(k) / CURVE_STEPS
		var next: Vector3 = DuelShot.between(from, to, at * at * at * (10.0 - 15.0 * at + 6.0 * at * at)).eye()
		most = maxf(most, next.distance_to(last) * CURVE_STEPS)
		last = next
	return maxf(most / fastest, DuelCamera.PEAK * absf(to.turn - from.turn) / fastest_turn)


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
	out.order_times = to.order_times.duplicate()
	for kind: int in out.order_times:
		out.order_times[kind] = maxf(to.order_times[kind], minf(to.order_times[kind] * order_times, order_most))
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


## La stessa inquadratura, girata di tanti gradi e più vicina di tanta parte.
func around(shot: DuelShot, turn: float, near: float) -> DuelShot:
	var out: DuelShot = shot.duplicate() as DuelShot
	out.source = shot.origin()
	out.turn += turn
	out.distance *= 1.0 - near
	return out


## Girata attorno al boss per il colpo buono.
func orbited(shot: DuelShot) -> DuelShot:
	var out: DuelShot = lifted(shot)
	out.turn += orbit
	return out


## Un'inquadratura sul boss, più larga e più in alto: il volto resta nello schermo.
func lifted(shot: DuelShot) -> DuelShot:
	var out: DuelShot = shot.duplicate() as DuelShot
	out.source = shot.origin()
	out.distance *= orbit_room
	out.look_at.y += orbit_up
	return out
