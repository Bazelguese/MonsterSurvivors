class_name ZonesEntranceConfig
extends Resource
## La scena in cui il boss entra nella tana: le inquadrature e i numeri comuni (data/config/zones_entrance.tres).

@export var shots: Array[ZonesShot] = []
## Dove esce il boss, verso il varco: è alle spalle del domatore.
@export var boss_ahead: float = 5.6
## Da che parte guarda quando la scena è finita (gradi: 180 = verso il fondo, dove sta il domatore).
@export var boss_facing: float = 180.0
## E da che parte guarda la telecamera quando si ricomincia a giocare: verso di lui (0 = verso il varco).
@export var leaves_heading: float = 0.0
## Con quale mano dà l'ordine e colpisce, e quanto ci mette a calare.
@export var hand: String = "L"
@export var slam_seconds: float = 0.55
## Quanto trema la terra al colpo, e quanto valgono le mani che si piantano prima.
@export var shake: float = 0.9
## Le bande nere, in parti dello schermo; in quanti secondi arrivano e se ne vanno.
@export_range(0.0, 0.2, 0.005) var bars: float = 0.075
@export var bars_seconds: float = 0.6
## In quanti secondi, alla fine, la luce torna quella della brughiera.
@export var leaves_seconds: float = 0.9
@export var hush_seconds: float = 1.2
@export var music_back_seconds: float = 0.5
## La musica torna col nome, non col colpo.
@export var music_at_name: bool = false
## Da che secondo si può saltare, e quando compare la scritta.
@export var skip_from: float = 0.4
@export var skip_text_at: float = 1.2

@export_group("Suoni")
@export var snatch_sound: SoundData
@export var hand_sound: SoundData
@export var plant_sound: SoundData
@export var slam_sound: SoundData
## Un mostro gli prende la mano.
@export var parry_sound: SoundData

@export_group("Sciarpa nella terra")
@export var scarf_tall: float = 1.35
@export var scarf_wide: float = 0.12
## In quanti secondi la terra se la mangia.
@export var scarf_goes_in: float = 0.16


## Quanto dura tutta.
func seconds() -> float:
	var sum: float = 0.0
	for shot: ZonesShot in shots:
		sum += shot.seconds
	return sum
