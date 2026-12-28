class_name TitleConfig
extends Resource
## Il titolo (TitleScreen): modalità, posti, misure e tempi, in pixel dello schermo 1920x1080.
## I valori veri sono in data/config/title.tres.

## La partita vera, che si apre con Parti e si legge in sottofondo.
@export var main_mode: ModeData
@export var modes: Array[ModeData] = []

@export_group("Scena")
## Il boss: centro, piedi, altezza dell'immagine sullo schermo; quanto mondo ci sta e a che altezza sta il centro.
@export var boss_place: Vector3 = Vector3.ZERO
@export var boss_wide: float = 1.0
@export var boss_world: float = 8.0
@export var boss_middle: float = 3.4
@export var boss_turn: float = 0.0
## Il domatore, di spalle: centro, piedi, altezza; quanto è voltato (180 = di schiena).
@export var tamer_place: Vector3 = Vector3.ZERO
@export var tamer_turn: float = 180.0
@export var tamer_light: float = 0.6

@export_group("Tempi")
## Il boss viene fuori dal sole quando è pronto; con Parti se ne va, e i suoi occhi per ultimi.
@export var boss_in: float = 1.0
@export var boss_out: float = 0.5
@export var words_in: float = 0.5
@export var words_out: float = 0.25
## Dopo quanti fotogrammi si comincia a leggere il gioco: prima si deve vedere il titolo.
@export var read_after: int = 10
## Il secondo di un doppio clic non conta.
@export var click_wait: float = 0.3

@export_group("Scritte")
@export var left: float = 90.0
@export var name_lines: PackedStringArray = PackedStringArray()
@export var name_size: int = 176
@export var name_y: float = 240.0
@export var name_step: float = 152.0
@export var row_size: int = 64
@export var row_y: float = 566.0
@export var row_step: float = 88.0
## La pagina delle modalità.
@export var heading_size: int = 112
@export var heading_y: float = 170.0
@export var mode_size: int = 58
@export var mode_y: float = 300.0
@export var mode_step: float = 80.0
@export var note_y: float = 846.0
@export var note_size: int = 30
@export var note_wide: float = 700.0
