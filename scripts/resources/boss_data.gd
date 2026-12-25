class_name BossData
extends Resource
## Il boss del duello: una creatura di una linea, corrotta e più grande, con
## due elementi. Un file .tres per boss in data/bosses/.

@export var display_name: String = ""
## La creatura (per lo sprite).
@export var monster: MonsterData
## Lo stadio della creatura, da 1 a 3.
@export_range(1, 3) var stage: int = 3
## I suoi elementi (due): decidono debolezze e resistenze.
@export var types: Array[TypeData] = []
@export var max_hp: float = 0.0
## Squilibrio: quanti colpi (mosse sulla debolezza, contrattacchi) servono per
## mandarlo a terra. 0 = non va mai a terra.
@export var stagger_hits: int = 0
## Di quanti colpi si allunga la barra ogni volta che si rialza.
@export var stagger_growth: int = 0
## Altezza dello sprite, in unità.
@export var sprite_size: float = 0.0
## Quanto sta sospeso da terra, in unità (0 = ci appoggia i piedi).
@export var hover: float = 0.0
## E mentre, da vicino, si sceglie cosa fare: si alza a guardare e poi scende a combattere
## (0 = resta com'è). Serve a chi ha gli occhi in basso, che il menu coprirebbe.
@export var hover_watching: float = 0.0
## La parte del corpo che sta davanti, bianca su nero, nello stesso riquadro dello sprite:
## nella sagoma corrotta non si leggerebbe (vuoto = non serve).
@export var front_shape: Texture2D
## I suoi attacchi, nell'ordine in cui li usa (a giro).
@export var attacks: Array[BossAttackData] = []
## La mossa della sua linea che usa da gigante, nella tana (docs/PIANO_TANA.md, sezione 3).
@export var line_move: TechniqueData
## L'attacco speciale, sempre sul domatore, che si vede arrivare un turno prima
## (docs/PIANO_INTERVENTI.md, sezione 3). Vuoto = non ne ha.
@export var special: BossAttackData
