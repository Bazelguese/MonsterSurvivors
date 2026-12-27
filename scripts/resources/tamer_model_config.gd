class_name TamerModelConfig
extends Resource
## Il domatore in 3D: come si muove, come prende luce, com'è fatta la sua ombra.
## I valori veri sono in data/config/tamer_model.tres. Forme, tessuto e movimenti
## stanno invece nel forno (tools/tamer_model.py).

@export_group("Movimenti")
## I movimenti che si ripetono; gli altri si fermano sull'ultima posa.
@export var looping: Array[StringName] = []
## Quelli che, finiti, lasciano il posto a fermo o corsa ("a terra" no: ci resta).
@export var passing: Array[StringName] = []
## Come sta da fermo e il gesto che fa ogni tanto (nel duello sono altri), e quanti secondi prima della fine
## di un gesto comincia a tornarci.
@export var resting: StringName = &"idle"
@export var gesture: StringName = &"glance"
@export var settle_seconds: float = 0.0
## La corsa è disegnata per questa velocità: più piano, passi più lenti.
@export var run_speed: float = 6.0
## A che velocità è fatta la camminata lenta delle scene (WALK_SPEED in tools/tamer_moves.py).
@export var walk_speed: float = 1.15
@export var run_slowest: float = 0.55
## Sotto questa velocità sta fermo.
@export var still_speed: float = 0.4
## Secondi per passare da un movimento all'altro; il colpo entra di scatto.
@export var blend_seconds: float = 0.14
@export var hit_blend_seconds: float = 0.03
## Quanto in fretta si gira verso dove cammina (gradi al secondo).
@export var turn_degrees_per_second: float = 720.0
## Colpito tante volte di fila non si piega ogni volta: secondi fra una e l'altra (il lampo sì).
@export var hit_rest_seconds: float = 0.0
## Frena puntando i piedi solo se ha corso almeno così (secondi): un tocco di tasto no.
@export var brake_after_seconds: float = 0.25
@export var brake_blend_seconds: float = 0.07
## Da che punto del giro comincia la corsa (0-1): il piede dietro che spinge.
@export_range(0.0, 1.0, 0.01) var run_start: float = 0.0
## Fermo da un po', fa un gesto suo: dopo quanti secondi, a caso fra i due (0 = mai).
@export var glance_after: Vector2 = Vector2.ZERO

@export_group("Il corpo si piega")
## Quando parte, frena o gira si inclina: spinta (gradi al secondo per ogni unità di velocità
## cambiata), quanto torna dritto in fretta, quanto oscilla, e al massimo quanti gradi.
@export var lean_push: float = 0.0
## Quanta di quella spinta resta quando rallenta o si ferma.
@export var lean_brake_share: float = 0.2
@export var lean_stiffness: float = 120.0
@export var lean_damping: float = 14.0
@export var lean_limit: float = 20.0

@export_group("Stoffa")
## Molla: quanto torna in fretta alla sua posa. Aria: quanto la frena, quindi quanto resta indietro.
## Smorza: quanto smette in fretta di oscillare, senza restare indietro.
## Limite: di quanti gradi al massimo si scosta dalla posa.
@export var coat_stiffness: float = 190.0
@export var coat_air: float = 4.0
@export var coat_damping: float = 5.0
@export_range(0.0, 120.0, 1.0) var coat_limit: float = 50.0
## Il peso del cappotto, quanto è più molle ogni pezzo di quello sopra, e quanto lo gonfia l'aria in
## corsa (a onde, col ritmo di flap_speed).
@export var coat_weight: float = 0.0
@export_range(0.05, 1.0, 0.01) var coat_soft: float = 1.0
@export var coat_flap: float = 0.0
@export var scarf_stiffness: float = 100.0
@export var scarf_air: float = 6.0
@export var scarf_damping: float = 6.0
@export_range(0.0, 120.0, 1.0) var scarf_limit: float = 60.0
## Il vento, nel mondo (unità al secondo), e lo sbattere quando corre: forza e velocità.
@export var wind: Vector3 = Vector3.ZERO
@export var flap: float = 0.0
@export var flap_speed: float = 16.0
## Quanto il cappotto sta lontano dal centro di una gamba, per non attraversarla: dal ginocchio in
## giù, e in cima alla coscia (poco, se no sul fianco sporge come una gonna col cerchio).
@export var leg_radius: float = 0.15
## Quanto di più dal ginocchio in giù, se il vestito non ha lo spacco dietro.
@export var closed_room: float = 0.02
## E quante volte in più si rifanno i conti: la stoffa tira tutta attorno.
@export var closed_rounds: int = 2
## Quanto un lato si porta dietro l'altro (1 = tutto: ma allora tira anche il davanti).
@export var closed_drag: float = 0.8
@export var hip_radius: float = 0.12
## Quanto si può allungare fra una fila e l'altra, e quante volte per passo si rifanno i conti.
@export_range(1.0, 2.0, 0.01) var coat_stretch: float = 1.15
@export_range(1, 6) var coat_rounds: int = 2
## Quanto un pezzo di cappotto può piegarsi verso l'altra gamba, in parte della sua lunghezza.
@export_range(0.0, 1.0, 0.01) var coat_inward: float = 0.1
## Fin dove la cintola, col cappotto appeso, segue il busto che si gira (gradi, dal bacino). Le gambe
## restano dov'erano: se girasse di più, una falda finirebbe davanti all'altra gamba.
@export_range(0.0, 180.0, 1.0) var coat_twist: float = 25.0
## Quanto il cappotto va subito con lui quando si volta o cambia velocità di scatto (0 = resta tutto
## indietro).
@export_range(0.0, 1.0, 0.01) var coat_carry: float = 0.5
## Quanto veloce può muoversi il cappotto rispetto a lui, in unità al secondo.
@export var coat_fastest: float = 4.0
## In quanti passi si divide ogni sessantesimo di secondo.
@export_range(1, 4) var cloth_steps: int = 2
## Quanto le code della sciarpa stanno lontane dal centro di un braccio e dalla schiena (quanto è
## grossa la schiena lo misura TamerCloth sul modello: con la mantellina lo è di più).
@export var arm_radius: float = 0.14
@export var back_gap: float = 0.04
## Oltre questo salto in un fotogramma la stoffa viene dietro senza sbandare.
@export var cloth_jump: float = 1.0

@export_group("Gesti in movimento")
## Mentre corre o è in sella un ordine o un colpo lo fa solo la parte alta: in quanti secondi prende e
## lascia il corpo, quanto forte è il colpo (1 = come da fermo).
@export var over_in_seconds: float = 0.1
@export var over_out_seconds: float = 0.3
@export_range(0.0, 1.0, 0.05) var over_hit: float = 1.0
## Fin dove il busto si gira verso il bersaglio, a che velocità, e quanto resta piegato avanti (gradi).
@export var over_turn_degrees: float = 80.0
@export var over_turn_speed: float = 360.0
@export var over_lean: float = 0.0

@export_group("In sella")
## In sella è più piccolo, così non copre chi lo porta. seated_hips = quanto è alto, nella posa in
## sella, il punto con cui poggia sul dorso (unità, a grandezza piena).
@export var seated_size: float = 1.0
@export var seated_hips: float = 0.0
## Quanto si inclina con il disegno del mostro (0 = dritto nel mondo, 1 = come lui).
@export_range(0.0, 1.0, 0.05) var seated_tilt: float = 0.0
## Il mostro è disegnato di fianco: andando verso la telecamera o via da lei il domatore si gira al
## massimo di tanto (gradi) dal verso in cui guarda lui.
@export var seated_turn: float = 90.0
## Quanto pesano cappotto e sciarpa in sella (1 = come a piedi): poco, e il cappotto resta steso sulla
## groppa invece di coprire le gambe. Al galoppo e da fermo.
@export_range(0.0, 1.0, 0.05) var seated_weight: float = 1.0
@export_range(0.0, 1.0, 0.05) var seated_weight_still: float = 1.0
## Quanto più lontana dalle gambe sta la stoffa in sella, dove le cosce sono alzate: in tutto, e in cima
## alla coscia.
@export var seated_room: float = 0.0
@export var seated_hip_room: float = 0.0
## Il molleggio: il dorso sale e scende, lui gli va dietro con un attimo di ritardo. Molla, freno, e
## quanto può staccarsi o schiacciarsi (unità).
@export var seated_spring: float = 400.0
@export var seated_brake: float = 20.0
@export var seated_loose: float = 0.0

@export_group("Luce")
## Da dove arriva, vista da chi guarda: x destra, y alto, z verso la camera.
@export var light_from: Vector3 = Vector3(-0.45, 0.75, 0.5)
## Tre toni: colore di ognuno, dove si passa al successivo (0-1) e quanto è
## morbido il passaggio (poco = cartone animato).
@export var tone_dark: Color = Color.WHITE
@export var tone_middle: Color = Color.WHITE
@export var tone_light: Color = Color.WHITE
@export_range(0.0, 1.0, 0.01) var step_low: float = 0.4
@export_range(0.0, 1.0, 0.01) var step_high: float = 0.7
@export_range(0.01, 0.5, 0.01) var step_soft: float = 0.02
## Luce di bordo: il filo chiaro che stacca la figura dal fondo.
@export var rim_color: Color = Color.WHITE
@export_range(0.0, 2.0, 0.01) var rim_strength: float = 0.0
@export_range(0.0, 1.0, 0.01) var rim_from: float = 0.7
@export var rim_direction: Vector3 = Vector3(0.5, 0.8, -0.2)
@export var hit_color: Color = Color.WHITE
@export var hit_flash_seconds: float = 0.12

@export_group("Luce ai piedi")
## Lo fa trovare subito in mezzo all'orda: colore e forza (alfa), raggio (0 = niente).
@export var feet_light: Color = Color.WHITE
@export var feet_light_radius: float = 0.0
## 0 = disco dal bordo netto, 1 = sfuma come una lanterna.
@export_range(0.0, 1.0, 0.05) var feet_light_softness: float = 1.0

@export_group("Contorno")
@export var outline_color: Color = Color.BLACK
## In pixel dello schermo; 0 = niente contorno.
@export_range(0.0, 6.0, 0.1) var outline_pixels: float = 0.0


## Dà la sua luce a un materiale con lo shader tamer_model: la usano anche i cimeli in 3D, che
## devono sembrare dello stesso mondo.
func light_up(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"light_from", light_from)
	material.set_shader_parameter(&"tone_dark", tone_dark)
	material.set_shader_parameter(&"tone_middle", tone_middle)
	material.set_shader_parameter(&"tone_light", tone_light)
	material.set_shader_parameter(&"step_low", step_low)
	material.set_shader_parameter(&"step_high", step_high)
	material.set_shader_parameter(&"step_soft", step_soft)
	material.set_shader_parameter(&"rim_direction", rim_direction)
	material.set_shader_parameter(&"rim_color", rim_color)
	material.set_shader_parameter(&"rim_strength", rim_strength)
	material.set_shader_parameter(&"rim_from", rim_from)
