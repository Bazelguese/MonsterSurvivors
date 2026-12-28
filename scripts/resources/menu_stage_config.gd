class_name MenuStageConfig
extends Resource
## Misure, tempi e colori della pausa e delle opzioni: dove sta il domatore, come si aprono le
## strisce della sua sciarpa. I valori veri sono in data/config/menu_stage.tres.

@export_group("Domatore")
@export var tamer_scene: PackedScene
@export var tamer_size: float = 1.0
## Dove sta e da che parte guarda: nella pausa a sinistra, nelle opzioni a destra.
@export var fan_place: Vector3
@export var fan_way: Vector2
@export var side_place: Vector3
@export var side_way: Vector2

@export_group("Camera")
@export var look_at: Vector3
@export var distance: float = 3.0
@export_range(-60.0, 60.0, 0.5, "degrees") var tilt: float = 0.0
@export_range(10.0, 90.0, 0.5, "degrees") var fov: float = 36.0

@export_group("Strisce a ventaglio")
## Da dove partono, e verso dove guarda il ventaglio (gradi sopra l'orizzontale).
@export var neck: Vector3
@export var fan_middle: float = 0.0
## Mezza apertura di una striscia e di quella scelta, in gradi; lo spazio totale non passa fan_widest.
@export var fan_step: float = 0.0
@export var fan_step_chosen: float = 0.0
@export var fan_widest: float = 0.0
## Sotto questa parte del loro spicchio le strisce si fanno anche più sottili, se no si coprono i nomi.
@export var fan_snug: float = 1.0
@export var fan_length: float = 0.0
@export var fan_length_chosen: float = 0.0
@export var fan_width: float = 0.0
@export var fan_width_chosen: float = 0.0
@export var fan_root_width: float = 0.0
## Dove comincia la scritta, lungo la striscia.
@export var fan_name_at: float = 0.0
@export var fan_name_at_chosen: float = 0.0
## Più le strisce sono sottili, più il nome comincia in fuori, dove sono lontane fra loro.
@export var fan_name_out: float = 0.0
## Una scritta lunga può cominciare prima, ma non di così, e finisce sempre prima della punta.
@export var fan_name_earliest: float = 0.0
@export var fan_tip: float = 0.0

@export_group("Strisce in fila")
@export var side_from: Vector3
@export var side_step: float = 0.0
## Quanto è alta al massimo la fila, dalla prima striscia all'ultima: con più voci le strisce si stringono.
@export var side_tallest: float = 0.0
@export var side_angle: float = 0.0
@export var side_length: float = 0.0
@export var side_length_chosen: float = 0.0
@export var side_width: float = 0.0
@export var side_width_chosen: float = 0.0
@export var side_letter: float = 0.2
@export var side_name_at: float = 0.0
@export var side_value_end: float = 0.0

@export_group("Mouse")
## Appena aperta una pagina i clic non contano: il secondo di un doppio clic cadrebbe lì.
@export var click_wait: float = 0.0
## Quanti pixel deve muoversi il mouse prima di scegliere lui: ricompare a metà schermo, dove
## una mano che trema prenderebbe la striscia sbagliata.
@export var hover_from: float = 0.0

@export_group("Stoffa")
@export var fan_lit: float = 0.5
@export var side_lit: float = 0.6
@export var chosen_lit: float = 1.1
@export var fold: float = 0.3
@export var fold_chosen: float = 0.4
## Quanto in fretta corrono le pieghe (0 = ferme).
@export var wind: float = 0.0
## Quanto la striscia scelta sta davanti alle altre.
@export var forward: float = 0.0
## La scritta: altezza rispetto alla striscia, e di quanto sale.
@export var letter_share: float = 0.86
@export var letter_lift: float = 0.1
@export var font: Font

@export_group("Tempi")
@export var fade_seconds: float = 0.2
@export var unroll_seconds: float = 0.35
@export var unroll_gap: float = 0.03
## Quanto in fretta le strisce vanno al loro posto (al secondo).
@export var follow: float = 14.0
