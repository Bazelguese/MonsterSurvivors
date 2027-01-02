class_name FirstScreenConfig
extends Resource
## Misure e tempi della prima schermata (ShopStage e FirstPage), in pixel dello schermo 1920x1080. I valori veri
## sono in data/config/first_screen.tres.

@export_group("La via")
## Da dove si arriva la prima volta, e dove ci si ferma: allo schedario e dal domatore (nell'ordine di
## FirstState.Step). Contate dal domatore, che sta nella sartoria (WardrobeStageConfig.place).
@export var arrival: LakeShot
@export var shots: Array[LakeShot] = []
## La prima volta: dopo quanti secondi entrano le scritte.
@export var words_after: float = 0.0
@export var fade_seconds: float = 0.0
## Quanto è scuro dietro le scritte, in ogni passo.
@export var shades: PackedFloat32Array = PackedFloat32Array()
## Di quanti gradi è voltato il domatore.
@export var tamer_turn: float = 0.0

@export_group("Chi parte, accanto al domatore")
## Dove stanno i piedi, contati da lui, dal primo in squadra.
@export var mate_places: PackedVector3Array = PackedVector3Array()
## Quanto sono grandi rispetto a quanto lo sono in partita (uno solo, o una squadra), e la luce del posto su di loro.
@export var mate_share: float = 1.0
@export var mates_share: float = 1.0
@export var mate_tint: Color = Color.WHITE
## Da quanto lontano arrivano (pixel), in quanto, e quanto prima che la telecamera si fermi.
@export var mate_from: float = 0.0
@export var mate_seconds: float = 1.0
@export var mate_early: float = 0.0

@export_group("Lo schedario")
## Il primo rombo, il passo fra uno e l'altro (le file pari rientrano di mezzo), quanto è grande e quanto lo è
## quello guardato. Per quanti in fila è disegnato: se sono di più si stringono.
@export var grid_from: Vector2 = Vector2.ZERO
@export var grid_step: Vector2 = Vector2.ZERO
@export var grid_radius: float = 0.0
@export var looked_radius: float = 0.0
@export var grid_columns: int = 1
## "Chi ha più…": quanti restano accesi.
@export var heat_count: int = 0

@export_group("Movimento")
## In quanto entrano i pezzi, e in quanto si passa da un mostro all'altro.
@export var enter_seconds: float = 1.0
@export var turn_seconds: float = 1.0
## Dopo quanti secondi chi si guarda esulta (chi scorre in fretta non fa esultare tutti).
@export var greet_after: float = 0.0
