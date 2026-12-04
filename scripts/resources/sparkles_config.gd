class_name SparklesConfig
extends Resource
## Scintillii in stile Octopath (chiesti da Davide il 2026-12-03): pulviscolo
## luminoso attorno al mostro in Focus e un lampo di luce dove cade ogni
## tecnica. I valori veri sono in data/config/sparkles.tres.

@export_group("Pulviscolo in Focus")
## Quanti granelli di luce, in quanto spazio attorno al mostro (unità) e fino a che altezza.
@export_range(0, 200, 1) var mote_count: int = 0
@export_range(0.1, 20.0, 0.1) var mote_radius: float = 1.0
@export_range(0.1, 10.0, 0.1) var mote_height: float = 1.0
## Quanto salgono al secondo (unità) e quanto vive ognuno (secondi veri).
@export_range(0.0, 5.0, 0.01) var mote_rise: float = 0.0
@export_range(0.2, 10.0, 0.1) var mote_lifetime: float = 1.0
## Grandezza in pixel e colore.
@export_range(0.5, 20.0, 0.1) var mote_size: float = 2.0
@export var mote_color: Color = Color.WHITE
## Quanto in fretta compaiono e spariscono con il Focus.
@export_range(0.5, 50.0, 0.1) var fade_speed: float = 4.0

@export_group("Lampo delle tecniche")
## Quanto dura (secondi veri), quanto si allarga (pixel) e quanti raggi ha.
@export_range(0.05, 3.0, 0.01) var flash_seconds: float = 0.4
@export_range(10.0, 800.0, 1.0) var flash_radius: float = 100.0
@export_range(0, 32, 1) var flash_rays: int = 0
## Quanto il colore del lampo va verso il bianco (0 = colore dell'elemento).
@export_range(0.0, 1.0, 0.01) var flash_whiten: float = 0.5

@export_group("Particelle per elemento")
## Lo stile delle particelle per ogni elemento del mostro scelto; un elemento
## che non c'è usa il pulviscolo dorato qui sopra.
@export var element_styles: Array[MoteStyle] = []
