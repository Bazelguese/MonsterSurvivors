class_name FocusCutInConfig
extends Resource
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
