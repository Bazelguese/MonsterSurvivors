class_name EvolutionSceneConfig
extends Resource
## I numeri della scena dell'evoluzione (EvolutionScene): tempi e inquadrature dei due stadi, e la luce,
## che è la stessa per tutti i mostri.

@export var second: EvolutionTiming
@export var third: EvolutionTiming

@export_group("Per saltarla")
## Da quanti secondi dall'inizio Invio e il clic la saltano.
@export var skip_from: float = 0.33
@export var skip_text: String = "INVIO salta"

@export_group("Telecamera")
@export var lens: float = 34.0
## Il punto guardato: a che altezza del mostro nuovo.
@export_range(0.0, 1.0, 0.01) var look_height: float = 0.46
## Quanta parte dello schermo può prendere al massimo in larghezza.
@export_range(0.1, 1.0, 0.01) var widest: float = 0.62
## Per trovare un lato libero: quanti versi prova, quanto pesa girare (mezzo giro) e quanto pesa un
## compagno davanti, contro una collina che copre.
@export var ways: int = 24
@export var turn_weight: float = 0.8
@export var people_weight: float = 0.5

@export_group("La luce")
## Il corpo fatto di luce, il suo bordo e i raggi, la luce sul prato e su chi è vicino.
@export var cream: Color = Color(1.0, 0.98, 0.9)
@export var gold: Color = Color(1.0, 0.8, 0.5)
@export var warm: Color = Color(1.0, 0.72, 0.36)
## I fiori di luce: ognuno prende uno di questi colori.
@export var flowers: PackedColorArray = PackedColorArray()
@export var flower_count: int = 90
@export var spark_count: int = 90
@export var petal_count: int = 70
## Fin dove arriva (in grandezze del mostro nuovo) e quanto è forte: mentre lo riempie, nel cambio, quando si
## apre, alla fine.
@export var light_reach: float = 3.0
@export var light_strengths: Vector4 = Vector4(0.5, 0.7, 1.2, 0.35)
## Di quanto si solleva da terra mentre è luce, e quanto cresce a ogni nota (in altezze del mostro).
@export var float_height: float = 0.14
@export var pulse: float = 0.06

@export_group("Attorno")
## Quanto si scurisce il resto (0-1) mentre la luce si raccoglie. Quando si apre, tutto si schiarisce
## (dawn_tint di hd2d.tres).
@export_range(0.0, 1.0, 0.01) var darkness: float = 0.6
## I compagni mentre è buio.
@export var mates_tint: Color = Color(0.6, 0.6, 0.68)
## Il domatore più vicino di così (unità, oltre alla metà del mostro nuovo) si vede farsi da parte.
@export var elbow_room: float = 0.7
## In quanti secondi la musica tace e torna.
@export var music_out: float = 0.5
@export var music_back: float = 1.2

@export_group("Il corpo nuovo")
## Quanto salta esultando, in altezze del mostro (il gesto è "triumph").
@export var jump: float = 0.16

@export_group("Suoni")
## La luce sale; una nota a ogni cambio di sagoma, in fila; la luce si apre; il nome.
@export var glow_sound: SoundData
@export var notes: Array[SoundData] = []
@export var bloom_sound: SoundData
@export var name_sound: SoundData


## I tempi per arrivare a uno stadio (da 0).
func timing_for(to_stage: int) -> EvolutionTiming:
	return third if to_stage >= 2 else second

