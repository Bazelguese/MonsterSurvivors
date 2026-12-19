class_name FocusCutInConfig
extends Resource
## La presentazione alla chiusura del Focus (FocusCutIn), in veste Elettrico
## (2026-12-19): il titolo COSTELLAZIONE e una scheda per tecnica in coda, a
## gioco fermo, prima della raffica. I valori veri sono in
## data/config/focus_cut_in.tres. (I campi degli stili di prima, tolti con la
## veste Elettrico, non ci sono più.)

## Quanto dura la presentazione (secondi veri: il gioco resta fermo).
@export_range(0.1, 4.0, 0.01) var electric_seconds: float = 1.8
## Quanto si scurisce il gioco dietro (0 = niente, 1 = nero).
@export_range(0.0, 1.0, 0.01) var dim_alpha: float = 0.5
## L'altezza di riferimento del ritratto del mostro (pixel; le schede lo
## rimpiccioliscono alla loro misura).
@export_range(40.0, 1080.0, 1.0) var portrait_height: float = 400.0
## Quanto dura il lampo d'entrata del mostro (secondi).
@export_range(0.0, 1.0, 0.01) var flash_seconds: float = 0.0


## Per quanti secondi veri il gioco resta fermo alla chiusura del Focus, con
## tante tecniche in coda.
func pause_seconds(_queue_size: int) -> float:
	return electric_seconds
