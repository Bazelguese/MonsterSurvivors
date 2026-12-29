class_name ChoirModelConfig
extends Resource
## Il Coro, il boss fatto di maschere (ChoirModel): com'è messo il corpo, dove stanno le maschere, come
## seguono chi le guarda, il volto grande, colori e luce. Misure a grandezza 1, da moltiplicare per size.

@export var size: float = 2.7

@export_group("La stoffa")
## La strada del corpo, dalla coda alla cima del collo.
@export var spine: PackedVector3Array = PackedVector3Array()
## Quando è caduto vuoto, sotto il volto grande.
@export var fallen: PackedVector3Array = PackedVector3Array()
## Quanto è schiacciata quando è vuota (parte dell'altezza).
@export var fallen_flat: float = 0.24
## Quanto è grossa lungo la strada: parte (0-1) e raggio. Come GIRTH di tools/choir_model.py.
@export var girth: PackedVector2Array = PackedVector2Array()
## Quanto striscia sul posto, e quanto ondeggia la cima.
@export var crawl: float = 0.07
@export var sway: float = 0.30
## Quando si sposta davvero (creep): di quanto le spire vanno di lato e si alzano, quante onde per unità di strada e
## lungo il corpo, e in quanti secondi comincia e smette.
@export var creep_side: float = 0.20
@export var creep_lift: float = 0.10
@export var creep_wave: float = 2.6
@export var creep_turns: float = 1.15
@export var creep_ease: float = 0.35
## Il respiro: di quanto si gonfia e quanto in fretta (radianti al secondo).
@export var breath: float = 0.05
@export var breath_speed: float = 2.4

## Da quale punto della strada comincia il collo (quello che i movimenti spostano), e quanta strada c'è ancora
## dietro la coda, per quando il collo si ritira.
@export var neck_root: int = 5
@export var tail_more: PackedVector3Array = PackedVector3Array([Vector3(1.5, 0.08, 0.6), Vector3(1.9, 0.08, -0.4), Vector3(1.8, 0.09, -1.2)])
## Dove si affloscia quando resta vuota (a terra), dalla coda alla cima.
@export var slump: PackedVector3Array = PackedVector3Array()

@export_group("I movimenti")
## In quanto passa da un movimento all'altro; quanto dura il tratto prima di un colpo che va sempre alla sua
## velocità, e quante volte più svelto può caricare al massimo.
@export var blend_seconds: float = 0.25
@export var poise_seconds: float = 0.55
@export var strike_tail: float = 0.22
@export var load_rate_most: float = 2.4
## Oltre quanto di lato sta il bersaglio perché l'Abbraccio gli si chiuda attorno dall'altra parte.
@export var hook_from: float = 0.4
## Quando si voltano non lo fanno insieme: quanto è sparpagliata l'onda (parti della durata di una voltata), e
## quando si accendono gli occhi uno dopo l'altro.
@export var turn_wave: float = 0.6
@export var lit_wave: float = 7.0
## Colpito: di quanti gradi sbattono le maschere, in quanto tornano, e quanto in là si sente il colpo.
@export var knock: float = 55.0
@export var knock_seconds: float = 0.5
@export var knock_reach: float = 1.5
## Il gonfiore nella stoffa: quanto è lungo (parte della strada).
@export var bulge_long: float = 0.07
## Quando la sua maschera è caduta una mano la cerca: in quanto comincia e smette (parti al secondo), gradi,
## spostamento, quanto in fretta.
@export var hand_speed: float = 2.5
@export var grope: float = 34.0
@export var grope_reach: float = 0.12
@export var grope_speed: float = 5.5
## Quanto è scura la stoffa vista da dentro.
@export var inside: float = 0.34

@export_group("Le maschere che cadono")
## Quanto accelerano; quanto stanno larghe a terra (parti della loro grandezza); fin dove possono finire, e
## quanto al massimo davanti; quanto in fuori sono spinte; quanto restano storte (gradi).
@export var drop_gravity: float = 9.0
@export var drop_apart: float = 1.12
@export var drop_reach: float = 3.6
@export var drop_front: float = 3.0
@export var drop_push: float = 0.7
@export var drop_lean: float = 16.0
## Il rimbalzo: quanto alto per ogni secondo di caduta, e quanto dura; e quanto tremano (gradi).
@export var bounce: float = 0.22
@export var bounce_seconds: float = 0.2
@export var rattle: float = 22.0
## Quanto è curva la strada di una maschera che vola.
@export var fly_arc: float = 0.5
## Tornano al loro posto: quanto è sparpagliata la partenza, e quanto dura il volo.
@export var gather_wave: float = 0.7
@export var gather_seconds: float = 0.75

@export_group("Le maschere sul corpo")
@export var mask_size: float = 0.5
## Sul collo: quante, dove comincia la prima (parte della strada), ogni quanto, e a che gradi dal davanti.
@export var neck_count: int = 14
@export var neck_from: float = 0.985
@export var neck_step: float = 0.026
@export var neck_degrees: PackedFloat32Array = PackedFloat32Array()
## Sulle spire: le stesse cose.
@export var coil_count: int = 24
@export var coil_from: float = 0.6
@export var coil_step: float = 0.0225
@export var coil_degrees: PackedFloat32Array = PackedFloat32Array()
## Quanto stanno staccate dalla stoffa.
@export var gap: float = 0.30
## E quanto cambia da una all'altra (parte di gap).
@export var gap_wild: float = 0.35
## Quanto sono in luce quelle in fondo alla coda (in cima sempre 1).
@export var coil_light: float = 0.5
## Dove si coprono stanno una sull'altra come tegole: quanto dista chi sta davanti (parte della loro
## grandezza), quanto si possono scostare al massimo, e quanto in fretta.
@export var tile: float = 0.66
@export var most_lift: float = 0.6
@export var lift_speed: float = 9.0
## Quanto stanno storte (gradi, al massimo o quasi) e quanto in basso possono arrivare.
@export var crooked: float = 7.0
@export var lowest: float = 0.27

## Girano attorno alla stoffa, non saltano dall'altra parte: quanto in fretta (e al massimo quanti radianti al
## secondo), e di quanto si spostano al massimo in un secondo rispetto alla stoffa.
@export var side_speed: float = 14.0
@export var side_most: float = 5.0
@export var shift_most: float = 4.2

## Col bersaglio a un passo, quanto guardano tutte nello stesso verso invece che ognuna verso di lui (0-1).
@export_range(0.0, 1.0, 0.05) var together: float = 0.65
## E quanto stanno più larghe attorno alla stoffa (volte i loro gradi).
@export var inward_wide: float = 1.6

@export_group("Le braccia")
## Ogni maschera è retta da una mano: dove sta il polso, da che parte continua il braccio a polso dritto e qual è il
## lato largo del polso, per chi la prende di lato e per chi da sopra la fronte (tools/choir_limbs.py: si cambiano
## insieme). Poi quanto è lungo il braccio, quanto il gomito va di lato e all'indietro. In parti di una maschera.
@export var arm_wrist: Vector3 = Vector3(-0.235, -0.195, -0.235)
@export var arm_wrist_top: Vector3 = Vector3(0.02, -0.245, -0.235)
@export var arm_way: Vector3 = Vector3(-0.8, -0.3, -0.52)
@export var arm_way_top: Vector3 = Vector3(0.0, -0.85, -0.53)
@export var arm_wide: Vector3 = Vector3(-0.351, 0.936, 0.0)
@export var arm_wide_top: Vector3 = Vector3(1.0, 0.0, 0.0)
@export var arm_length: float = 1.7
@export var arm_bend: Vector2 = Vector2(0.5, -0.3)
## Sotto la prima altezza (nel mondo) il gomito sta in alto, sopra la seconda pende.
@export var arm_low: Vector2 = Vector2(1.0, 2.6)
## Quanto più giù lungo la strada esce dalla stoffa, e quanto in fuori (1 = a filo della stoffa).
@export var arm_back: float = 0.02
@export var arm_root: float = 0.8
## Ogni braccio gira il gomito per non passare nella faccia di un'altra maschera: quanto le sta lontano (parte
## della loro grandezza), quanti ne ripensano a ogni fotogramma, e quanto in fretta si sposta.
@export var arm_clear: float = 0.56
@export var arm_thinks: int = 2
@export var arm_speed: float = 5.0
## Le braccia cadono una dopo l'altra (sparse in tanti secondi): quanto penzolano prima di staccarsi.
@export var limp_wave: float = 0.45
@export var limp_seconds: float = 0.3
## Si tirano la maschera dentro la stoffa, dalla coda alla cima: quanto sono sparse, e quanto ci mette ognuna. E
## quanto ci mette un braccio a tornare su da terra.
@export var slide_wave: float = 0.7
@export var slide_seconds: float = 0.45
@export var limb_back_seconds: float = 0.6

@export_group("Dove guardano")
## Quanto in fretta scivolano sulla stoffa per restare dalla parte di chi guarda: in cima e in coda.
@export var slide_top: float = 3.2
@export var slide_tail: float = 1.4
## In quanto si voltano verso qualcun altro, e quanto dopo si volta quella in ritardo.
@export var turn_seconds: float = 0.13
@export var late_seconds: float = 0.85
## Quale è in ritardo (0 = quella in cima).
@export var late: int = 5
## Quella che sorride: caduto, è nei suoi occhi che si finisce.
@export var smiler: int = 6

@export_group("Il volto grande")
## Dove sta il centro del volto e quanto è alto (dove stanno le maschere: data/config/choir_face.tres).
@export var face_center: Vector3 = Vector3(0.0, 2.15, 0.1)
@export var face_height: float = 3.7
## Quanto le maschere seguono la pelle del volto invece di guardare tutte dritto (0-1).
@export_range(0.0, 1.0, 0.05) var face_follow: float = 0.3
## Quanto è grande una maschera del volto rispetto al suo posto: un filo meno, così due vicine non si toccano girandosi.
@export var face_scale: float = 1.0
## Di quanti gradi al massimo guardano di lato, e quanto rimpiccioliscono di schiena.
@export var face_aside: float = 22.0
@export var face_back: float = 0.1
## Chi sta più avanti o più indietro si scosta di poco verso chi guarda, così da lì nessuna copre un'altra (1 = del
## tutto, 0 = ferme): fino a quanti gradi di lato, e da quanto vicino (altezze del volto).
@export_range(0.0, 1.0, 0.05) var face_clear: float = 1.0
@export var face_clear_side: float = 34.0
@export var face_clear_near: float = 1.3
## Di che colore sono in ombra e in luce, e quanto brillano i loro occhi (i due grandi restano accesi).
@export var face_shadow: Color = Color(0.10, 0.07, 0.16)
@export var face_light: Color = Color(1.0, 0.97, 0.92)
@export var face_eyes: float = 0.55
## Le maschere che fanno i denti.
@export var tooth_color: Color = Color(1.0, 0.94, 0.78)
## Quanto in fretta il volto si gira verso chi guarda.
@export var face_turn: float = 1.6
## Cambia volto: un'onda lo attraversa in face_wave secondi, e ogni maschera ci mette face_flip a voltarsi e
## altrettanto a rigirarsi, già al suo posto nuovo.
@export var face_wave: float = 0.3
@export var face_flip: float = 0.09
## Chi nel volto nuovo ha il posto vicino (al più tante volte la sua grandezza) non si volta: ci scivola, in circa
## face_glide secondi.
@export var face_glide_most: float = 1.35
@export var face_glide: float = 0.055
## Di quanto scende la mandibola quando cade del tutto (parte dell'altezza del volto).
@export var face_jaw: float = 0.05
## A riposo: i volti che tiene, uno dopo l'altra, e ogni quanti secondi cambia.
@export var rest_looks: PackedInt32Array = PackedInt32Array([0, 0, 3])
@export var rest_look_seconds: float = 6.5
## Quanto è più chiara, fra tutte le altre, quella che porta il colore dell'enigma.
@export var mark_light: float = 1.7
## In mezzo alla sua bocca aperta (volto alto 1): da lì esce quello che canta.
@export var face_mouth: Vector3 = Vector3(0.0, -0.21, 0.06)
## Le pupille: quanto sono più grandi delle altre, quanto si spostano dentro l'occhio (parte della sua mezza
## misura) e quanto stanno in fuori.
@export var pupil_scale: float = 1.7
@export var pupil_reach: Vector2 = Vector2(0.4, 0.25)
@export var pupil_ahead: float = 0.035

@export_group("Metà vita")
## Il cappuccio nasce in cima al collo: quanto è grande appena si vede (alto, largo, profondo; parti di quello finito),
## e quanto la larghezza resta indietro mentre si apre (è una fessura).
@export var hood_from: Vector3 = Vector3(0.12, 0.05, 0.2)
@export var hood_slit: float = 0.45
## La stoffa del corpo ci finisce dentro dalla coda: quanto la cima resta indietro.
@export var drain_wave: float = 0.9
## Le facce affiorano dal buio, dal centro all'orlo: quanto sono sparse, da quanto in fondo (parti dell'altezza del
## volto), quanto sono piccole all'inizio, e quanto conta il caso rispetto all'ordine.
@export var surface_wave: float = 2.6
@export var surface_deep: float = 0.3
@export var surface_small: float = 0.55
@export var surface_wild: float = 0.45
## Agitate: quanto si guardano attorno, quanto in fretta, e quanto aprono la bocca.
@export var unrest_look: float = 0.42
@export var unrest_speed: float = 7.0
@export var unrest_mouth: float = 0.7
## Le mani che aprono il cappuccio: quanto sono grandi (volte quelle del corpo), quanto sono sparse, da quanto in fondo
## e da quanto verso il centro vengono (parti dell'altezza e della larghezza del volto), e quanto tremano tirando (gradi).
@export var hold_size: float = 1.5
@export var hold_wave: float = 0.8
@export var hold_deep: float = 0.10
@export var hold_in: float = 0.42
@export var hold_tremble: float = 4.0
## Il primo cambio di volto parte dagli occhi e va in fuori, più piano degli altri (secondi).
@export var ripple_seconds: float = 0.6
@export_group("Colori e luce")
@export var light_from: Vector3 = Vector3(-0.6, 0.75, 0.45)
@export var tone_dark: Vector3 = Vector3(0.30, 0.27, 0.42)
@export var tone_middle: Vector3 = Vector3(0.72, 0.66, 0.80)
@export var tone_light: Vector3 = Vector3(1.22, 1.12, 1.08)
## Da dove a dove si passa dallo scuro al medio (x, y) e dal medio al chiaro (z, w).
@export var steps: Vector4 = Vector4(0.25, 0.60, 0.55, 0.92)
@export var moon_direction: Vector3 = Vector3(0.7, 0.2, -0.7)
@export var rim_color: Vector3 = Vector3(0.62, 0.52, 1.0)
@export var rim_strength: float = 2.0
@export var rim_from: float = 0.35
@export var eye_boost: Vector3 = Vector3(1.6, 1.0, 1.0)
## Le maschere che fanno la pupilla del volto: di che rosso; e quanto prende colore una maschera tinta.
@export var pupil_color: Color = Color(1.0, 0.1, 0.06)
@export_range(0.0, 1.0, 0.05) var tint: float = 0.9
## L'ombra: quanto si allunga per ogni unità di altezza, e di che colore.
@export var shadow_reach: Vector2 = Vector2(0.4, 0.7)
@export var shadow_color: Color = Color(0.0, 0.0, 0.02, 0.5)
@export var shadow_lift: float = 0.03


## Il polso di una mano secondo la presa (1 e -1 di lato, 2 da sopra), nel suo spazio.
func wrist_of(grip: float) -> Vector3:
	return arm_wrist_top if grip > 1.5 else arm_wrist * Vector3(grip, 1.0, 1.0)


## Da che parte continua il suo braccio, a polso dritto.
func way_of(grip: float) -> Vector3:
	return (arm_way_top if grip > 1.5 else arm_way * Vector3(grip, 1.0, 1.0)).normalized()


## Il lato largo del suo polso, di traverso al braccio (specchiata, guarda dall'altra parte: come nel forno).
func wide_of(grip: float) -> Vector3:
	var way: Vector3 = way_of(grip)
	var wide: Vector3 = arm_wide_top if grip > 1.5 else arm_wide * Vector3(grip, 1.0, 1.0) * grip
	return (wide - way * wide.dot(way)).normalized()
