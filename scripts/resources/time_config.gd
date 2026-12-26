class_name TimeConfig
extends Resource
## Velocità del tempo di gioco. I valori veri sono in data/config/time.tres.

## Velocità normale della simulazione.
@export_range(0.0, 2.0, 0.01) var normal_speed: float = 0.0
## Velocità della simulazione mentre il Focus è attivo.
@export_range(0.0, 2.0, 0.01) var focus_speed: float = 0.0

@export_group("Barra del Focus")
## Quanto Focus sta nella barra piena.
@export var focus_max: float = 0.0
## Quanto Focus c'è all'inizio.
@export var focus_start: float = 0.0
## Focus ricaricato da solo per ogni secondo di gioco.
@export var focus_regen_per_second: float = 0.0
## Focus speso per ogni tecnica confermata.
@export var focus_cost_per_technique: float = 0.0
## Sequenze (deciso da Davide il 2026-12-05): ogni tecnica in più dello stesso
## mostro nella stessa coda costa questo Focus in più per ogni sua tecnica già
## in coda (seconda +10, terza +20). Segnaposto.
@export_range(0.0, 100.0, 0.5) var focus_cost_repeat: float = 0.0
## Focus ricaricato da ogni knockdown di un nemico comune.
@export var focus_per_knockdown: float = 0.0
## Focus ricaricato da ogni knockdown di un élite (invece di quello sopra).
@export var focus_per_elite_knockdown: float = 0.0
## Focus ricaricato quando un élite viene sconfitto (deciso da Davide il
## 2026-12-03: "una ricarica del Focus").
@export var focus_per_elite_defeat: float = 0.0

@export_group("Raffica")
## Dopo la raffica (coda vuota), quanti secondi veri prima che il Focus si
## possa riaprire: il tempo che la camera torni alla vista classica.
@export_range(0.0, 5.0, 0.05) var focus_reopen_delay: float = 0.0
## Ralenti sul colpo (era il colpo fermo; ralenti deciso da Davide il
## 2026-12-04 perché la tecnica si vedesse): a ogni colpo della raffica il
## gioco va a questa velocità per tanti secondi veri (0 secondi = niente).
@export_range(0.0, 1.0, 0.01) var hit_stop_seconds: float = 0.0
@export_range(0.0, 1.0, 0.01) var hit_stop_speed: float = 0.0
## Il ralenti dell'ultimo colpo della raffica, più lungo (secondi veri).
@export_range(0.0, 2.0, 0.01) var finale_hit_stop_seconds: float = 0.0

## Carica prima di ogni colpo della raffica (2026-12-04, Davide: il mostro e la
## sua mossa devono essere protagonisti): il gioco si ferma per tanti secondi
## veri mentre la camera è in primo piano sul mostro che sta per lanciare
## (0 = niente carica). Il colpo parte appena finisce: launch_interval in
## squad.tres deve essere appena più lungo del ralenti (hit_stop_seconds per
## hit_stop_speed), così il colpo dopo non parte durante il ralenti.
@export_range(0.0, 2.0, 0.01) var windup_seconds: float = 0.0
## Un colpo lento (salto, scavo, miccia) ha il suo ralenti quando arriva, non
## quando parte: lo si aspetta al massimo per tanti secondi di gioco.
@export_range(0.0, 5.0, 0.05) var impact_wait_max: float = 1.0

@export_group("Schermate che aspettano")
## Le schermate che fermano il gioco (carte, evoluzione, boss) non si aprono nel
## Focus, nella raffica e nell'All-Out (Davide, 2026-12-23): dopo che la camera è
## tornata alla vista classica passano ancora tanti secondi veri.
@export_range(0.0, 3.0, 0.05) var scene_rest_seconds: float = 0.0
## Quanto resta in scena l'All-Out dopo il colpo (secondi di gioco).
@export_range(0.0, 5.0, 0.05) var all_out_show_seconds: float = 0.0
