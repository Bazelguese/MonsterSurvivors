class_name EvolutionSceneConfig
extends Resource
## I numeri della scena dell'evoluzione (EvolutionScene): tempi e inquadrature dei due stadi, gli involucri
## degli elementi, e tutto ciò che è uguale per tutti.

@export var second: EvolutionTiming
@export var third: EvolutionTiming
@export var shells: Array[EvolutionShellData] = []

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

@export_group("Attorno")
## Quanto si scurisce il resto (0-1), e i compagni.
@export_range(0.0, 1.0, 0.01) var darkness: float = 0.75
@export var mates_tint: Color = Color(0.5, 0.5, 0.58)
## Il domatore più vicino di così (unità, oltre alla metà del mostro nuovo) si vede farsi da parte.
@export var elbow_room: float = 0.7
## In quanti secondi la musica tace e torna.
@export var music_out: float = 0.5
@export var music_back: float = 1.2

@export_group("Il corpo nuovo")
## Quanto salta esultando, in altezze del mostro (il gesto è "triumph").
@export var jump: float = 0.16
@export var beat_sound: SoundData
@export var name_sound: SoundData


## I tempi per arrivare a uno stadio (da 0).
func timing_for(to_stage: int) -> EvolutionTiming:
	return third if to_stage >= 2 else second


## L'involucro di un mostro (il primo elemento, se ne ha due); null = niente scena.
func shell_for(data: MonsterData) -> EvolutionShellData:
	for shell: EvolutionShellData in shells:
		if shell.type == data.primary_type:
			return shell
	return null
