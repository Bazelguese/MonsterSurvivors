class_name BossVisitData
extends Resource
## Come un boss si fa vivo nella brughiera prima della tana (docs/superpowers/specs/2027-01-01-eventi-brughiera-design.md,
## sezione 4). Uno per corpo (campo visit di BossBodyData), in data/bosses/visits/, scritti da
## tools/boss_visits.py. Le regole sono di ZonesVisit, il disegno di ZonesVisitView. Qui il suo nome non si dice mai.

## STALKER: una figura ferma che a ogni buio è più vicina. MASKS: maschere in cerchio, e una si gira in
## ritardo. HANDS: mani che escono da terra e afferrano.
enum Form { STALKER, MASKS, HANDS }

@export var form: Form = Form.STALKER
@export var display_name: String = ""
## Le frasi: prima che cominci; quando comincia; cosa fare (con il conto in fondo, se ce n'è uno: "%d su %d");
## cosa costa lasciarlo fare; quando ci si riesce; quando no.
@export var call_line: String = ""
@export var start_line: String = ""
@export var task: String = ""
@export var price: String = ""
@export var won_line: String = ""
@export var lost_line: String = ""
@export var lost_more: String = ""
## L'inquadratura con cui comincia.
@export var shot: ZonesShot
## Quanto dura al massimo (secondi), quante cose vanno fatte, quanto è largo da colpire, quanto è alto (unità).
@export var seconds: float = 60.0
@export var needs: int = 3
@export var width: float = 1.4
@export var tall: float = 5.6
## Quanto Focus torna a ogni mossa a segno: lontano dalle battaglie si ricarica piano, e chi spreca un colpo lo sente.
@export var focus_back: float = 25.0
## Quanto si allontana intanto la telecamera.
@export var camera: float = 1.2
## E fino a quanti gradi si abbassa, da sola, perché lo si veda (il mouse la riprende).
@export var tilt: float = 36.0
@export var appear_sound: SoundData
@export var act_sound: SoundData
@export var hit_sound: SoundData
@export var wrong_sound: SoundData
@export var leave_sound: SoundData

@export_group("Chi si avvicina al buio")
## A che distanza sta a ogni buio, e ogni quanti secondi. Finite le distanze è arrivato.
@export var steps: PackedFloat32Array = PackedFloat32Array()
@export var every: float = 12.0
## E di quanti gradi sta di lato rispetto a dove si guarda: ricompare sempre dove lo si vede, mai dietro alle
## scritte in mezzo.
@export var sides: PackedFloat32Array = PackedFloat32Array()
## In quanti secondi si spegne la luna, quanto resta spenta, in quanti torna.
@export var blink: Vector3 = Vector3(0.1, 0.35, 0.3)
## Come sta a ogni distanza (movimenti del suo corpo).
@export var poses: PackedStringArray = PackedStringArray()
## Per quanto si vede la mano posata, e per quanto quel mostro resta lì.
@export var touch_seconds: float = 2.2
@export var keeps_seconds: float = 30.0

@export_group("Le maschere")
@export var count: int = 7
@export var ring: float = 9.0
## Si girano quando il domatore si è spostato di tanto (unità), al più ogni tanti secondi; quella in ritardo dopo tanto.
@export var turn_step: float = 1.3
@export var turn_every: float = 1.2
@export var turn_seconds: float = 0.13
@export var late: float = 0.6
## Di quanti gradi si piegano di lato girandosi, e quanto al massimo si voltano via da chi guarda lo schermo.
@export var lean: float = 16.0
@export var look_most: float = 55.0
## Sbagliando: quanti ne arrivano, da quanto lontano, e per quanto le maschere restano sotto terra.
@export var crowd: int = 20
@export var crowd_from: float = 15.0
@export var sunk_seconds: float = 1.4

@export_group("Le mani")
@export var hands: int = 3
## Fra una e l'altra; quanto prima si vede il cerchio; quanto restano fuori; quanto è largo il cerchio.
@export var apart: float = 9.0
@export var warning: float = 2.5
@export var out_seconds: float = 15.0
@export var radius: float = 3.0
## Quante mosse la spezzano.
@export var hits: int = 2
@export var damage: float = 12.0
@export var shove: float = 5.0
## Quanto tiene in alto chi ha preso, e quanto è più grande della mano del duello.
@export var lift: float = 1.9
@export var grow: float = 2.0


## Le distanze finiscono qui: poi è arrivato.
func arrives_after() -> float:
	return every * steps.size()
