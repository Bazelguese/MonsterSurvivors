class_name FocusCutInConfig
extends Resource

## Come si presentano i mostri alla chiusura del Focus (2026-12-04, da far
## scegliere a Davide guardando i video):
## SEQUENCE: annuncio e un cut-in per tecnica, uno alla volta (gioco fermo);
## GROUP: un solo cut-in con tutti i mostri insieme (gioco fermo, breve);
## SIDE: nessuna pausa, a ogni colpo della raffica entra di lato il ritratto
##   di chi lancia mentre si vede la scena;
## BOTH: un gruppo cortissimo, poi i ritratti a lato.
enum Style { SEQUENCE, GROUP, SIDE, BOTH, ELECTRIC }
## I cut-in alla chiusura del Focus (stile Persona, chiesti da Davide il
## 2026-12-03): uno per ogni tecnica in coda, a gioco fermo, prima della
## raffica. I valori veri sono in data/config/focus_cut_in.tres.

@export_group("Tempi (secondi veri)")
## Quanto dura il cut-in di una tecnica.
@export_range(0.1, 3.0, 0.01) var seconds_each: float = 0.5
## Pausa dopo l'ultimo cut-in, prima che riparta il tempo.
@export_range(0.0, 2.0, 0.01) var end_seconds: float = 0.0
## Quanto ci mettono la fascia e il mostro a entrare (e, alla fine, a uscire).
@export_range(0.01, 1.0, 0.01) var slide_seconds: float = 0.1

@export_group("Aspetto")
## Quanto si scurisce il gioco dietro (0 = niente, 1 = nero).
@export_range(0.0, 1.0, 0.01) var dim_alpha: float = 0.5
## Inclinazione della fascia, in gradi.
@export_range(-45.0, 45.0, 0.5) var band_angle_degrees: float = 0.0
## Altezza della fascia e del ritratto del mostro, in pixel dello schermo di riferimento (1920x1080).
@export_range(40.0, 1080.0, 1.0) var band_height: float = 200.0
@export_range(40.0, 1080.0, 1.0) var portrait_height: float = 400.0
## Grandezza del nome della tecnica, in pixel.
@export_range(12, 200, 1) var title_size: int = 64

@export_group("Teatro (2026-12-04)")
## L'annuncio prima dei cut-in: quanto dura (secondi veri; 0 = niente), cosa
## dice e quanto è grande la scritta.
@export_range(0.0, 3.0, 0.01) var announce_seconds: float = 0.0
@export var announce_text: String = "ASSALTO"
@export_range(20, 300, 1) var announce_size: int = 120
## Il nome della tecnica si scrive lettera per lettera in tanti secondi.
@export_range(0.0, 2.0, 0.01) var type_seconds: float = 0.0
## Di quanto si avvicina il mostro durante il cut-in (quota) e quanto dura il
## suo lampo d'entrata (secondi).
@export_range(0.0, 0.5, 0.01) var portrait_zoom: float = 0.0
@export_range(0.0, 1.0, 0.01) var flash_seconds: float = 0.0
## Quanto si vede la raggiera del colore dell'elemento dietro (0-1).
@export_range(0.0, 1.0, 0.01) var burst_alpha: float = 0.0

@export_group("Stile")
@export var style: Style = Style.SEQUENCE
## Quanto dura il cut-in di gruppo (secondi veri), e quanto quello corto di BOTH.
@export_range(0.1, 3.0, 0.01) var group_seconds: float = 1.0
@export_range(0.1, 3.0, 0.01) var both_group_seconds: float = 0.6
## Veste Elettrico (2026-12-19): quanto dura la presentazione con le schede.
@export_range(0.1, 4.0, 0.01) var electric_seconds: float = 1.8
## Il ritratto a lato: quanto resta a schermo e quanto è alto (pixel).
@export_range(0.1, 3.0, 0.01) var side_seconds: float = 0.8
@export_range(40.0, 1080.0, 1.0) var side_portrait_height: float = 330.0


## Per quanti secondi veri il gioco resta fermo alla chiusura del Focus, con
## tante tecniche in coda.
func pause_seconds(queue_size: int) -> float:
	match style:
		Style.GROUP:
			return group_seconds
		Style.BOTH:
			return both_group_seconds
		Style.ELECTRIC:
			return electric_seconds
		Style.SIDE:
			return 0.0
	return announce_seconds + queue_size * seconds_each + end_seconds


## Se a ogni colpo della raffica entra il ritratto a lato.
func shows_side() -> bool:
	return style == Style.SIDE or style == Style.BOTH
