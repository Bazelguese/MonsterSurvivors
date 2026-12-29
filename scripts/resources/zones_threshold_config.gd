class_name ZonesThresholdConfig
extends Resource
## La soglia della tana, dove si conferma di entrare (data/config/zones_threshold.tres): le inquadrature e i tempi.
## Punti e gradi sono contati come in ZonesShot. Di ogni inquadratura la coppia da-a è il respiro lento della
## telecamera finché si resta lì; di enter valgono anche luce, domatore e mostri.

## Da dove scende la telecamera, guardando "Entra adesso", guardando "Non ancora", e scegliendo il segno del Seme testardo.
@export var descent: ZonesShot
@export var enter: ZonesShot
@export var wait: ZonesShot
@export var mark: ZonesShot
## Dove si butta la telecamera quando si entra, dalla soglia e dalla pagina del segno.
@export var plunge: ZonesShot
@export var mark_plunge: ZonesShot
## In quanti secondi si spegne il gioco, e in quanti poi ci si vede.
@export var shut_seconds: float = 0.22
@export var open_seconds: float = 0.4
## Dopo quanti secondi entrano le scritte: sulla soglia, e nella pagina del segno.
@export var words_after: float = 2.5
@export var mark_words_after: float = 1.7
## Quanto è pronta la telecamera quando si guarda dall'altra parte, e quando va alla sciarpa (secondi).
@export var turn_smooth: float = 0.36
@export var mark_smooth: float = 0.5
## Girando gli passa più vicino di tanto (unità), guardando per un momento lui.
@export var turn_pull: float = 2.6
@export var turn_look: Vector3 = Vector3(0.0, 1.2, 25.0)
## Ogni quanti secondi il respiro ricomincia.
@export var breath_seconds: float = 17.0
## L'erba si apre qui davanti, per tanto (unità).
@export var grass_at: Vector2 = Vector2(0.0, 23.5)
@export var grass_wide: float = 9.0
@export var hush_seconds: float = 1.0
@export var music_back_seconds: float = 0.5

@export_group("Suoni")
@export var wind_sound: SoundData
@export var turn_sound: SoundData
@export var plunge_sound: SoundData
