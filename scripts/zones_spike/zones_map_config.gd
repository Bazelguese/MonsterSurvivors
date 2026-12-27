class_name ZonesMapConfig
extends Resource
## Le misure della mappa, un libro aperto coi pop-up
## (docs/superpowers/specs/2026-12-27-mappa-libro-design.md): camera, luce, figure di carta, nomi,
## colonna a destra e tempi. Le quote sono in unità del libro (tools/book_model.py).

@export_group("Camera")
@export var fov: float = 30.0
@export var tilt: float = 52.0
@export var distance: float = 11.3
## Il punto della pagina al centro dello schermo.
@export var look_at: Vector2 = Vector2(1.28, 0.12)

@export_group("Apertura")
## Quanto dura la prima volta, le altre, e quanto ci mette a chiudersi.
@export var open_seconds: float = 1.5
@export var again_seconds: float = 0.8
@export var close_seconds: float = 0.28
## Quanto è chiuso ogni metà all'inizio, in gradi, e di quanto i pop-up passano il segno alzandosi.
@export var shut_degrees: float = 84.0
@export var pop_back: float = 1.7
## Da dove passa la camera, e cosa guarda; l'ultimo punto è la vista della mappa.
@export var open_fov: float = 38.0
@export var open_eyes: PackedVector3Array = PackedVector3Array()
@export var open_aims: PackedVector3Array = PackedVector3Array()
## Il domatore: quanto è grande accanto al libro, dove tiene il libro (nelle sue misure), dove lo reggono le
## mani (quanto lontane dal dorso da chiuso e da aperto, quanto sotto la copertina, quanto verso di sé),
## quanto le dita stanno aperte, quanto china la testa.
@export var tamer_size: float = 13.0
@export var book_held: Vector3 = Vector3(0.0, 1.1, 0.4)
@export var grip: Vector4 = Vector4(1.7, 2.5, 0.62, 0.9)
## Quanto un guanto può entrare nel libro, mentre si apre e poi visto dall'alto: chi sporge di più (campanelle) sta più in basso.
@export var grip_into: Vector2 = Vector2(0.5, 0.1)
@export var grip_open: float = 0.3
@export var head_bow: float = 24.0
## Più vicino di così alla camera, quando gli passa sopra, si dissolve: con certi elmi coprirebbe la pagina.
@export var tamer_near: float = 9.7
## Quando la camera è sulla pagina: di quanto si è tirato indietro il corpo, dove resta la sinistra (dal
## dorso, sotto la copertina, verso di sé) e di quanto si è abbassata la destra, che ha lasciato il libro.
@export var tamer_leaves: Vector3 = Vector3(0.0, -5.2, 3.0)
@export var left_stays: Vector3 = Vector3(1.6, 0.7, 1.9)
@export var right_leaves: Vector3 = Vector3(1.0, -3.0, 3.5)

@export_group("Mano")
## Il puntatore: quanto è girata la mano, quanto il dorso guarda verso chi gioca (come un cursore: sul libro
## l'ombra resta di una mano posata), e quanto sta sopra la pagina.
@export var hand_turn: float = 24.0
@export var hand_slope: float = 40.0
@export var hand_over: float = 0.07
## Quanto in fretta va da una cosa all'altra coi tasti e quanto segue il mouse; quanto si alza andando, e al
## massimo; quanto dura il colpetto; da quanto lontano arriva.
@export var hand_follow: float = 18.0
@export var mouse_follow: float = 75.0
@export var hand_lift: float = 0.02
@export var hand_lift_most: float = 0.22
@export var hand_tap_seconds: float = 0.22
@export var hand_away: float = 0.7
## La mano presa al modello: quanto è ingrandita e più chiara che in partita; nelle misure del modello, dal
## polso, dove si taglia il polsino, dove cominciano le dita, quanto sono lunghe, quanto si chiudono, e quanto l'indice va oltre le nocche.
@export var hand_size: float = 3.5
@export var hand_light: float = 1.6
@export var cuff: float = 0.15
@export var knuckle: float = 0.08
@export var finger_length: float = 0.085
@export var fist_degrees: float = 165.0
@export var index_length: float = 0.112

@export_group("Luce")
## La lanterna: da dove viene e dove punta, quanto è forte e larga.
@export var lamp_at: Vector3 = Vector3(-4.6, 6.0, 1.9)
@export var lamp_to: Vector3 = Vector3(0.2, 0.0, 0.0)
@export var lamp_color: Color = Color(1.0, 0.86, 0.7)
@export var lamp_energy: float = 6.6
@export var lamp_angle: float = 44.0
@export var night_color: Color = Color(0.42, 0.52, 0.66)
@export var night_energy: float = 0.36
@export var lair_color: Color = Color(1.0, 0.25, 0.6)
@export var lair_energy: float = 0.75
## Quanto brilla la tana, chiusa e aperta.
@export var lair_shut: float = 0.12
@export var lair_open: float = 0.8

@export_group("Luoghi")
## Il colore del cartoncino: dei nemici, libero, senza esercito, la tana.
@export var held_card: Color = Color(0.235, 0.18, 0.227)
@export var free_card: Color = Color(0.275, 0.376, 0.282)
@export var quiet_card: Color = Color(0.36, 0.345, 0.31)
@export var lair_card: Color = Color(0.235, 0.157, 0.204)
## La tinta delle costruzioni di un luogo libero (alfa = quanta), e quanto è più piccolo un luogo senza esercito.
@export var free_tint: Color = Color(0.78, 1.0, 0.8, 0.8)
@export var quiet_size: float = 0.8
## Guardato: di quanto cresce e di quanto si alza.
@export var looked_size: float = 1.12
@export var looked_rise: float = 0.1
@export var follow: float = 11.0

@export_group("Figure di carta")
## Quanti nemici per ogni figura, quante figure al massimo; quanto sono alte loro, il guardiano, il domatore e la Quercia.
@export var enemies_each: float = 80.0
@export var enemies_most: int = 11
@export var enemy_tall: float = 0.2
@export var guardian_tall: float = 0.36
@export var tamer_tall: float = 0.6
@export var oak_tall: float = 0.72
## Di quanto sono piegate indietro, perché da sopra si vedano intere.
@export var lean: float = 24.0
## I gettoni di attività, altari ed eventi.
@export var token_size: float = 0.21
@export var event_size: float = 0.30
@export var token_looked: float = 1.75
@export var event_looked: float = 1.35

@export_group("Quarto e temporale")
## Quanti pezzi di carta ha il quarto che cambia, e quanto sono grandi: ginestra, fuoco, acqua, rovi.
@export var quarter_counts: PackedInt32Array = PackedInt32Array()
@export var quarter_sizes: PackedFloat32Array = PackedFloat32Array()
## Di quanto crescono quando lo si guarda.
@export var quarter_grown: float = 1.45
@export var cloud_lift: float = 0.62
@export var cloud_size: float = 0.75

@export_group("Colonna a destra")
@export var page_left: float = 1372.0
@export var page_top: float = 196.0
@export var page_width: float = 488.0
@export var page_bottom: float = 1010.0
@export var title_size: int = 108
@export var lead_size: int = 36
@export var line_size: int = 27
@export var small_size: int = 23
## Sotto questa grandezza niente si scrive.
@export var least_size: int = 19

@export_group("Cartellini")
@export var name_size: int = 27
@export var small_name_size: int = 22
@export var name_gap: float = 5.0

@export_group("Segno")
## La bandierina sul libro: quanto è alta, da quanto in alto cade, in quanto tempo, e a quanti pixel la si prende per toglierla.
@export var flag_tall: float = 0.6
@export var flag_drop: float = 0.7
@export var flag_seconds: float = 0.34
@export var flag_reach: float = 34.0
## Il filo: quanto è grosso, quanto sta sopra la pagina, in quanto tempo si stende.
@export var thread_half: float = 0.023
@export var thread_lift: float = 0.045
@export var thread_seconds: float = 0.55
## La strada: quanto pesa camminare nell'erba invece che su un sentiero, quanta strada in più vale passare
## in mezzo a una roccaforte nemica, ogni quante unità la si cerca di nuovo.
@export var off_road: float = 1.5
@export var enemy_toll: float = 90.0
@export var route_step: float = 3.0
## In partita: arrivati a tanto il segno sparisce, quanto può spostarsi una banda fra un avviso e l'altro.
@export var mark_near: float = 7.0
@export var march_step: float = 12.0
## La freccia a terra: colore, quanto è lontana dal domatore, quanto avanti guarda lungo la strada, quanto
## in fretta gira e compare.
@export var mark_color: Color = Color(1.0, 0.62, 0.16)
@export var arrow_far: float = 4.6
@export var arrow_ahead: float = 16.0
@export var arrow_turn: float = 7.0
@export var arrow_fade: float = 0.3

@export_group("Tempi e mouse")
@export var fade_seconds: float = 0.18
## Come nella pausa: appena aperta il mouse non sceglie finché non si muove di tanto.
@export var hover_from: float = 60.0
@export var mouse_reach: float = 46.0


## Dove si vede un punto del libro, in pixel di uno schermo grande così.
func spot_of(at: Vector3, frame: Vector2) -> Vector2:
	var seen: Vector3 = view().affine_inverse() * at
	var zoom: float = frame.y * 0.5 / tan(deg_to_rad(fov) * 0.5)
	return frame * 0.5 + Vector2(seen.x, -seen.y) * zoom / -seen.z


func view() -> Transform3D:
	var turned: Basis = Basis(Vector3.RIGHT, -deg_to_rad(tilt))
	return Transform3D(turned, Vector3(look_at.x, 0.0, look_at.y) + turned.z * distance)
