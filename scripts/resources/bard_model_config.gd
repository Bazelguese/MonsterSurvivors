class_name BardModelConfig
extends Resource
## Come si vede la Bardatura, la bestia da sella (BardModel): la luce che le scorre dentro. Il ferro prende la
## luce del domatore (light).

@export var light: TamerModelConfig

@export_group("La luce dentro")
## Quanto si vedono le onde, e quanto la luce respira.
@export_range(0.0, 1.0) var flow_strength: float = 0.24
@export_range(0.0, 1.0) var breath: float = 0.06
@export var breath_seconds: float = 2.6
## Quanto l'orlo è più chiaro del mezzo.
@export_range(0.0, 1.0) var rim: float = 0.22
## Da che punto (0 = radice, 1 = punta) fiato, fiamme e vento si sfaldano a quadretti.
@export_range(0.0, 1.0) var fray_from: float = 0.4
## Quanto si accende a slancio pieno.
@export_range(0.0, 1.0) var full_glow: float = 0.18

@export_group("I passi")
## Quanto è lungo un giro di trotto, di piccolo galoppo e di galoppo (unità): li scrive il forno (STRIDES in
## tools/bard_moves.py), se cambiano lì si cambiano qui.
@export var trot_stride: float = 2.6
@export var canter_stride: float = 3.5
@export var gallop_stride: float = 4.7
## Fin dove trotta, e a che velocità è tutta piccolo galoppo e tutta galoppo.
@export var trot_most: float = 6.8
@export var canter_speed: float = 8.0
@export var gallop_speed: float = 12.0
## In quanto passa dal trotto al galoppo.
@export var gait_seconds: float = 0.22
## Sotto questa velocità è ferma.
@export var still_speed: float = 0.4

@export_group("Partire, fermarsi, girare")
@export var start_blend: float = 0.13
## Da che punto del giro parte: le zampe dietro spingono.
@export_range(0.0, 1.0) var start_phase: float = 0.04
## Lo strappo di chi parte: quanto si impenna, quanto la richiama giù, quanto si smorza.
@export var rear_push: float = 150.0
@export var rear_spring: float = 90.0
@export var rear_brake: float = 13.0
## Frena puntando le zampe se correva da almeno tanti secondi.
@export var brake_after: float = 0.45
@export var brake_blend: float = 0.10
@export var stand_blend: float = 0.22
@export var turn_degrees_per_second: float = 420.0
## Quanto si piega verso l'interno (gradi, per ogni grado al secondo che gira), al massimo, e quanto in fretta.
@export var lean_per_turn: float = 0.075
@export var lean_most: float = 15.0
@export var lean_speed: float = 9.0
## Il muso: quanto anticipa la curva, quanto gira al massimo, quanto è svelto.
@export var look_ahead: float = 0.12
@export var look_most: float = 46.0
@export var look_speed: float = 11.0
## La coda: quanto resta indietro in curva, quanto al massimo, quanto è svelta a tornare.
@export var tail_lag: float = 0.10
@export var tail_most: float = 34.0
@export var tail_speed: float = 14.0

@export_group("Da ferma e colpita")
## Dopo quanti secondi gratta il terreno o scuote la testa (0 = mai).
@export var gesture_after: Vector2 = Vector2(4.0, 9.0)
@export var shy_blend: float = 0.06
@export var shiver_seconds: float = 0.55
@export var shiver_degrees: float = 3.2

@export_group("Il domatore in sella")
## Di quanto il suo galoppo viene dopo quello della bestia (parti del giro): quando il dorso scende lui si alza.
@export_range(0.0, 1.0) var rider_late: float = 0.13
## Quanto è grande (oggi sui mostri è 0,7) e di quanto affonda nel cuoio.
@export var rider_size: float = 1.0
@export var rider_sinks: float = 0.02

@export_group("Spirito e finimenti")
## In quanti secondi le crepe si spengono (o si accendono) quando lo spirito esce (o rientra).
@export var settle_seconds: float = 0.5

@export_group("La trasformazione")
## Il ferro: quanto dura il montaggio rispetto alla salita (1 = finisce quando si è in sella), e in quanti secondi si monta
## quando in sella ci si è già (la grande carica, chi subentra).
@export var build_share: float = 1.0
@export var build_quick: float = 0.36
## Il dorso raccoglie il domatore a questo punto del montaggio (0-1); prima lei è bassa così (unità), poi si alza.
@export_range(0.0, 1.0) var pick_up: float = 0.34
@export var low: float = 0.68
## Quando la testiera scatta, si abbassa di tanto e torna su.
@export var settle_dip: float = 0.07
## Lo smontaggio: in quanti secondi si ripiega, dalla testa agli zoccoli, posando il domatore.
@export var undo_seconds: float = 0.30
## A che altezza ha i fianchi il domatore in piedi: finché la sella è più in basso resta lì.
@export var surge_hips: float = 0.8
## La luce corre dal petto alla coda in tanti secondi, e ci torna in tanti.
@export var fill_seconds: float = 0.26
@export var drain_seconds: float = 0.12
## Quanto si accende in quel momento, e in quanti secondi si calma.
@export_range(0.0, 1.0) var flash: float = 0.5
@export var flash_seconds: float = 0.4
## I pezzi che cadono: quanto restano a terra, in quanto spariscono, quanto pesano e quanto rimbalzano.
@export var fall_seconds: float = 0.85
@export var fall_fade: float = 0.35
@export var fall_gravity: float = 17.0
@export_range(0.0, 1.0) var fall_bounce: float = 0.34
## Entrando in una roccaforte a slancio pieno volano avanti: quanto veloci.
@export var throw_speed: float = 13.0
## La luce che corre fra il mostro e la bestia: quante scintille, in quanti secondi.
@export var spark_count: int = 34
@export var spark_seconds: float = 0.34

@export_group("Nella partita")
## Il segno di ogni elemento, e quello di quando non se ne sa uno.
@export var signs: Array[BardSignData] = []
@export var neutral: BardSignData
## Nel Focus, quando si sceglie il mostro che ti porta, si vede lui: in quanti secondi veri lei si dissolve.
@export var fade_seconds: float = 0.18


## Il segno dei mostri di questo elemento.
func sign_of(element: TypeData) -> BardSignData:
	for sign: BardSignData in signs:
		if sign.element == element:
			return sign
	return neutral
