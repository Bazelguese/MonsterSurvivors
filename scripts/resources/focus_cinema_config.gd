class_name FocusCinemaConfig
extends Resource
## La regia del Focus e della raffica (chiesta da Davide il 2026-12-04, perché
## la scena mancava di pathos): bande nere, entrata nel Focus, scritte sui
## colpi, lampo del colpo finale. I valori veri sono in data/config/focus_cinema.tres.

@export_group("Bande nere")
## Altezza delle bande in alto e in basso, in pixel dello schermo di riferimento (1920x1080).
@export_range(0.0, 300.0, 1.0) var band_top: float = 120.0
@export_range(0.0, 300.0, 1.0) var band_bottom: float = 100.0
## Quanto ci mettono a entrare e uscire (secondi veri).
@export_range(0.05, 2.0, 0.01) var band_seconds: float = 0.25

@export_group("Entrata nel Focus")
## L'onda di luce che parte dal domatore: quanto dura e fin dove arriva (pixel).
@export_range(0.05, 3.0, 0.01) var wave_seconds: float = 0.5
@export_range(50.0, 3000.0, 10.0) var wave_radius: float = 1400.0
@export var wave_color: Color = Color(0.75, 0.88, 1.0, 1.0)
## Le linee di velocità verso il centro: quante e quanto durano.
@export_range(0, 200, 1) var speed_lines: int = 48
@export_range(0.05, 3.0, 0.01) var speed_lines_seconds: float = 0.5
## Il lampo bianco all'entrata (0 = niente).
@export_range(0.0, 1.0, 0.01) var entry_flash: float = 0.35

@export_group("Banda dell'entrata (veste Elettrico)")
## Una banda diagonale del colore del mostro attraversa lo schermo con la scritta
## FOCUS, insieme all'onda (deciso da Davide il 2026-12-19). Durata (secondi),
## altezza della banda e grandezza della scritta.
@export_range(0.1, 3.0, 0.01) var entry_band_seconds: float = 1.1
@export_range(20.0, 400.0, 1.0) var entry_band_height: float = 130.0
@export_range(10, 300, 1) var entry_band_text_size: int = 150
## Dove passa la banda: quota dell'altezza dello schermo (0 in alto, 1 in basso).
@export_range(0.0, 1.0, 0.01) var entry_band_height_share: float = 0.78
## Quante righe veloci bianche corrono attorno alla banda.
@export_range(0, 40, 1) var entry_band_streaks: int = 8

@export_group("Scritte sui colpi")
## Per quanti secondi dopo un colpo si contano colpiti, nemici a terra e reazioni.
@export_range(0.05, 2.0, 0.01) var count_window: float = 0.3
## Quanto restano a schermo e di quanto salgono (pixel).
@export_range(0.2, 5.0, 0.05) var callout_seconds: float = 1.1
@export_range(0.0, 300.0, 1.0) var callout_rise: float = 60.0
## Grandezza delle scritte grandi e piccole.
@export_range(10, 200, 1) var callout_size: int = 56
@export_range(10, 200, 1) var callout_small_size: int = 30
@export var weak_color: Color = Color(1.0, 0.85, 0.25, 1.0)
@export var knockdown_color: Color = Color(1.0, 0.55, 0.25, 1.0)
@export var reaction_color: Color = Color(1.0, 0.55, 0.9, 1.0)
@export var interlock_color: Color = Color(0.6, 1.0, 0.85, 1.0)

@export_group("Colpo finale")
## Il lampo bianco sull'ultimo colpo della raffica: quanto è forte e quanto dura.
@export_range(0.0, 1.0, 0.01) var finale_flash: float = 0.7
@export_range(0.05, 2.0, 0.01) var finale_flash_seconds: float = 0.35
