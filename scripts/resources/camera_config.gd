class_name CameraConfig
extends Resource
## Impostazioni della camera: angolo e distanza stanno solo qui.
## I valori veri sono in data/config/camera.tres.
##
## La camera non ruota mai in orizzontale. In Focus si avvicina e si abbassa
## (deciso da Davide il 2026-12-03): tutti gli sprite seguono la sua inclinazione.

## Oltre questa distanza un raggio quasi orizzontale viene tagliato.
const MAX_VIEW_DISTANCE: float = 500.0

@export_group("Vista classica")
## Inclinazione verso il basso: 90 = dall'alto a piombo, 0 = orizzontale.
@export_range(10.0, 90.0, 0.5, "degrees") var tilt_degrees: float = 0.0
## Distanza della camera dal punto che guarda (i piedi del domatore).
@export_range(1.0, 100.0, 0.1) var distance: float = 0.0
## Apertura verticale dell'obiettivo: più è alta, più si vede.
@export_range(1.0, 120.0, 0.5, "degrees") var fov_degrees: float = 0.0

@export_group("Focus: mostro in risalto")
## Inclinazione e distanza quando la ruota è aperta su un mostro.
@export_range(10.0, 90.0, 0.5, "degrees") var focus_tilt_degrees: float = 0.0
@export_range(1.0, 100.0, 0.1) var focus_distance: float = 0.0
## Dove sta il mostro sullo schermo, da sinistra (0) a destra (1): la ruota è a destra.
@export_range(0.0, 1.0, 0.01) var focus_subject_screen_x: float = 0.5

@export_group("Focus: mira")
## Inclinazione mentre si mira una tecnica: la camera si allontana quanto
## basta per far vedere tutta la gittata, senza superare aim_max_distance.
@export_range(10.0, 90.0, 0.5, "degrees") var aim_tilt_degrees: float = 0.0
## Spazio in più attorno alla gittata (in unità).
@export_range(0.0, 20.0, 0.1) var aim_margin: float = 0.0
@export_range(1.0, 100.0, 0.1) var aim_max_distance: float = 0.0

@export_group("Raffica")
## Inclinazione durante la raffica: la camera inquadra un colpo alla volta.
@export_range(10.0, 90.0, 0.5, "degrees") var burst_tilt_degrees: float = 0.0
## Spazio in più attorno al mostro e all'area del colpo (in unità).
@export_range(0.0, 20.0, 0.1) var burst_margin: float = 0.0
@export_range(1.0, 100.0, 0.1) var burst_max_distance: float = 0.0
## Quota dello schermo coperta in alto e in basso dalle bande nere del cinema
## (focus_cinema.tres): l'inquadratura di mira e raffica sta tra le bande
## (2026-12-04: prima il colpo finiva sotto la banda di sopra).
@export_range(0.0, 0.4, 0.005) var band_screen_top: float = 0.0
@export_range(0.0, 0.4, 0.005) var band_screen_bottom: float = 0.0
## Secondi dopo l'ultimo colpo della raffica prima di tornare alla vista classica.
@export_range(0.0, 5.0, 0.05) var burst_hold_seconds: float = 0.0
## Regia di ogni colpo (2026-12-04, da far scegliere a Davide guardando i
## video): durante la carica (windup_seconds in time.tres) primo piano basso
## sul mostro che sta per lanciare, che si avvicina ancora un poco; poi
## FOLLOW: al lancio la camera corre lungo la mossa fino all'area e si allarga;
## CUT: al lancio stacco netto sull'area (e stacco netto anche sul primo piano).
enum BurstStyle { FOLLOW, CUT }
@export var burst_style: BurstStyle = BurstStyle.FOLLOW
## Il primo piano della carica: inclinazione, distanza, spazio attorno al
## mostro (unità) e di quanto si avvicina ancora durante la carica (quota).
@export_range(10.0, 90.0, 0.5, "degrees") var windup_tilt_degrees: float = 30.0
@export_range(2.0, 40.0, 0.1) var windup_distance: float = 7.0
@export_range(0.0, 0.6, 0.01) var windup_push: float = 0.15
@export_range(0.05, 3.0, 0.01) var windup_push_seconds: float = 0.45
## FOLLOW: in quanti secondi veri la camera va dal mostro all'area, e quanto
## in fretta insegue quel punto (più alto = più attaccata).
@export_range(0.05, 2.0, 0.01) var follow_seconds: float = 0.4
@export_range(1.0, 40.0, 0.5) var follow_speed: float = 14.0
## FOLLOW: la camera parte prima del colpo, così lo vede cadere invece di
## arrivare dopo (Davide, 2026-12-23). A gioco ancora fermo ci mette travel_seconds
## se il colpo arriva a travel_full_distance unità dal mostro o più lontano, in
## proporzione se è più vicino. 0 = parte al lancio, come prima.
@export_range(0.0, 2.0, 0.01) var travel_seconds: float = 0.0
@export_range(0.5, 40.0, 0.5) var travel_full_distance: float = 6.0

@export_group("Rotazione")
## Nel Focus e nella raffica la camera gira a destra o sinistra (deciso da
## Davide il 2026-12-04; nel gioco normale mai). Focus: di quanti gradi gira
## verso il lato in cui sta il mostro scelto rispetto al domatore.
@export_range(0.0, 90.0, 0.5, "degrees") var focus_turn_degrees: float = 20.0
## Raffica: di quanti gradi gira attorno al mostro alla fine della carica (a un
## colpo da un lato, al colpo dopo dall'altro; la carica parte da metà), e che
## quota ne resta alla fine del viaggio verso l'area.
@export_range(0.0, 90.0, 0.5, "degrees") var burst_turn_degrees: float = 20.0
@export_range(0.0, 1.0, 0.01) var burst_turn_keep: float = 0.3
## Colpi della raffica (2026-12-04): scatto in avanti (quota della distanza)
## e scossa (unità) a ogni colpo, più forti sul colpo finale; la scossa cresce
## con i nemici mandati a terra, fino a shake_max. punch_recovery: quanto in
## fretta lo scatto torna a zero (quota al secondo).
@export_range(0.0, 0.8, 0.01) var punch: float = 0.0
@export_range(0.0, 0.8, 0.01) var finale_punch: float = 0.0
@export_range(0.1, 10.0, 0.05) var punch_recovery: float = 1.0
@export_range(0.0, 2.0, 0.01) var shake: float = 0.0
@export_range(0.0, 2.0, 0.01) var finale_shake: float = 0.0
@export_range(0.0, 0.5, 0.005) var shake_per_knockdown: float = 0.0
@export_range(0.0, 3.0, 0.01) var shake_max: float = 0.0
@export_range(0.0, 2.0, 0.01) var shake_seconds: float = 0.0
## Quanto resta sul colpo finale prima del ritorno.
@export_range(0.0, 3.0, 0.05) var finale_hold_seconds: float = 0.0
## Dopo il colpo finale la camera torna alla vista classica con calma: la
## prontezza del ritorno (come transition_speed, ma più bassa = più lento).
@export_range(0.5, 50.0, 0.1) var return_speed: float = 1.0

@export_group("Passaggi")
## Quanto in fretta la camera raggiunge la nuova inquadratura: più è alto,
## più è svelta (9 = arriva quasi del tutto in circa 0,35 secondi).
@export_range(0.5, 50.0, 0.1) var transition_speed: float = 1.0


## Posizione della camera rispetto al punto che guarda.
func eye_offset() -> Vector3:
	return eye_offset_for(tilt_degrees, distance)


## Come eye_offset, con un'inclinazione e una distanza qualsiasi.
## La direzione degli sprite rivolti alla camera (niente billboard): inclinati
## come lei e girati a destra o sinistra come lei (la camera gira solo nel
## Focus e nella raffica, deciso da Davide il 2026-12-04). x = destra dello
## schermo, y = su dello schermo, z = verso la camera.
static func sprite_basis(tilt_deg: float, turn_deg: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(turn_deg)) * Basis(Vector3.RIGHT, deg_to_rad(-tilt_deg))


## Un vettore del terreno (x = X, y = Z del mondo) girato di turn_deg gradi come
## gira la camera (stesso verso della rotazione attorno all'asse verticale).
static func turn_ground(v: Vector2, turn_deg: float) -> Vector2:
	var r: float = deg_to_rad(turn_deg)
	return Vector2(v.x * cos(r) + v.y * sin(r), -v.x * sin(r) + v.y * cos(r))


static func eye_offset_for(tilt_deg: float, dist: float) -> Vector3:
	var tilt: float = deg_to_rad(tilt_deg)
	return Vector3(0.0, sin(tilt), cos(tilt)) * dist


## Il punto del terreno che si vede in un punto dello schermo, relativo al
## punto guardato (x = X del mondo, y = Z del mondo), nella vista classica.
## uv va da (0, 0) in alto a sinistra a (1, 1) in basso a destra;
## aspect è larghezza diviso altezza dello schermo.
func ground_point(uv: Vector2, aspect: float) -> Vector2:
	return ground_point_for(uv, aspect, tilt_degrees, distance)


## Come ground_point, con un'inclinazione e una distanza qualsiasi.
func ground_point_for(uv: Vector2, aspect: float, tilt_deg: float, dist: float) -> Vector2:
	var tilt: float = deg_to_rad(tilt_deg)
	var half_height: float = tan(deg_to_rad(fov_degrees) * 0.5)
	var forward: Vector3 = Vector3(0.0, -sin(tilt), -cos(tilt))
	var up: Vector3 = Vector3(0.0, cos(tilt), -sin(tilt))
	var direction: Vector3 = forward \
			+ Vector3.RIGHT * ((uv.x * 2.0 - 1.0) * half_height * aspect) \
			+ up * ((1.0 - uv.y * 2.0) * half_height)
	direction = direction.normalized()
	var eye: Vector3 = eye_offset_for(tilt_deg, dist)
	var reach: float = MAX_VIEW_DISTANCE
	if direction.y < -0.001:
		reach = minf(eye.y / -direction.y, MAX_VIEW_DISTANCE)
	var hit: Vector3 = eye + direction * reach
	return Vector2(hit.x, hit.z)
