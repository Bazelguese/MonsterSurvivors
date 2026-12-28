class_name FocusCutInConfig
extends Resource
## La presentazione alla chiusura del Focus (FocusCutIn): il titolo e una scheda
## per tecnica in coda, a gioco fermo, prima della raffica. I valori veri sono in
## data/config/focus_cut_in.tres.

## Quanto dura la presentazione (secondi veri: il gioco resta fermo).
@export_range(0.1, 4.0, 0.01) var show_seconds: float = 1.8
## Quanto si scurisce il gioco dietro (0 = niente, 1 = nero).
@export_range(0.0, 1.0, 0.01) var dim_alpha: float = 0.5
## Quanto dura il lampo d'entrata del mostro (secondi).
@export_range(0.0, 1.0, 0.01) var flash_seconds: float = 0.0


## Per quanti secondi veri il gioco resta fermo alla chiusura del Focus, con
## tante tecniche in coda.
func pause_seconds(_queue_size: int) -> float:
	return show_seconds
