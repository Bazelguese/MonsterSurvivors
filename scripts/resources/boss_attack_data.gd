class_name BossAttackData
extends Resource
## Un attacco del boss nel duello: una serie di colpi sul domatore, ognuno da
## schivare o parare a tempo. Un file .tres per attacco in data/bosses/attacks/.

## Come colpisce chi ha un corpo in 3D: una mano enorme schiaccia, spazza o si chiude come una mascella;
## da lontano indica, e il colpo parte dalla massa nella gabbia. La presa: afferra, si porta al volto chi
## ha preso, lo guarda e lo schianta a terra dov'era (il colpo è lo schianto). I pugni battono a terra uno
## dietro l'altro. La bocca: si spalanca davanti a chi teneva sotto la zampa, e morde. Il guinzaglio: prende qualcuno per la
## sciarpa, si allontana e lo tira a sé a strattoni (DuelLeash; chi non lo sa fare, BossModel.leashes, si chiude come una mascella).
## Addosso: gli si chiude sopra con tutto il corpo, se lo tiene dentro e lo lascia cadere (chi non lo sa fare, BossModel.engulfs, idem).
enum Gesture { SLAM, SWEEP, SNAP, CAST, GRAB, POUND, MAW, LEASH, ENGULF }

@export var display_name: String = ""
## Per colore e suono, e (vita dei mostri, V9) per debolezze e resistenze del
## mostro che colpisce: il domatore non ha debolezze.
@export var type: TypeData
## Vita dei mostri (V9): colpo fisico (lo para la Difesa) o magico (la Difesa magica).
@export var physical: bool = true
## Il disegno del colpo addosso al bersaglio (vuoto = solo la sua luce):
## si vede se il colpo arriva intero, non se un intervento lo ferma o lo devia.
@export var hit_sheet: VfxSheet
## Danno di ogni colpo che va a segno.
@export var damage_per_hit: float = 0.0
## L'attacco speciale: toglie al domatore questa parte della sua vita massima (e
## mai di più); damage_per_hit non conta. 0 = un attacco normale.
@export_range(0.0, 1.0, 0.05) var tamer_life_share: float = 0.0
## Il ritmo: per ogni colpo, i secondi (veri) dall'inizio dell'attacco (il
## primo) o dal colpo prima (gli altri) al momento in cui colpisce.
@export var hit_delays: PackedFloat32Array = PackedFloat32Array()
## Quanto ci mette l'anello a stringersi sul domatore: compare così tanti
## secondi prima del colpo.
@export var ring_seconds: float = 0.0
## Il gesto con cui lo fa.
@export var gesture: Gesture = Gesture.SLAM
## Con tutte e due le mani grandi (solo chi schiaccia o si chiude).
@export var both_hands: bool = false
## Ogni colpo su un bersaglio a caso, domatore o mostro in piedi (solo per chi ha un corpo).
@export var scattered: bool = false
## Attacco speciale: quando si annuncia, un turno prima, il boss si porta via il domatore e lo tiene sotto la zampa
## finché non attacca o non va a terra (solo chi ha un corpo che lo sa fare: BossModel.captures; se no è uno speciale come gli altri).
@export var captures: bool = false
