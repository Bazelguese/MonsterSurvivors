class_name BossData
extends Resource
## Il boss del duello: una creatura di una linea, corrotta e più grande, con
## due elementi. Un file .tres per boss in data/bosses/.

## Vero se i boss si vedono col loro corpo in 3D, dappertutto. Una prova lanciata con --sprites usa
## ancora le creature di prima.
static var bodies: bool = not OS.get_cmdline_user_args().has("--sprites")

@export var display_name: String = ""
## Il suo corpo in 3D (vuoto = lo sprite della creatura).
@export var body: BossBodyData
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
## Come si muove da gigante (vuoto = resta dov'è e colpisce con una zampa a parte).
@export var lair: BossLairData
## L'attacco speciale, sempre sul domatore, che si vede arrivare un turno prima
## (docs/PIANO_INTERVENTI.md, sezione 3). Vuoto = non ne ha.
@export var special: BossAttackData
## La sua regola (docs/PIANO_BOSS_SORTEGGIO.md, sezione 2). Vuoto = non ne ha.
@export var rule: BossRuleData


## I suoi attacchi di adesso, a giro: quelli della creatura, più quelli che ha solo il suo corpo.
func attack_list() -> Array[BossAttackData]:
	return attacks + shown_body().attacks if shown_body() != null else attacks


## Il corpo con cui si vede adesso (null = lo sprite).
func shown_body() -> BossBodyData:
	return body if bodies else null


## Come si chiama chi si vede.
func title() -> String:
	return shown_body().display_name if shown_body() != null else display_name


## Lo stesso, in mezzo a una frase.
func title_inside() -> String:
	return shown_body().name_inside if shown_body() != null else display_name


## Il nome da gridare: senza "corrotto".
func short_name() -> String:
	return title().trim_suffix(" corrotto").trim_suffix(" corrotta")


## Il disegno della mossa della linea nella tana.
func line_sheet() -> VfxSheet:
	return lair.line_sheet if lair != null and lair.line_sheet != null else line_move.vfx_sheet


## Come si chiama la parte che resta piantata nella tana ("la zampa").
func lair_part() -> String:
	return shown_body().lair_part if shown_body() != null else lair.part if lair != null else "la zampa"


## I suoi elementi, a parole: con lo stesso corpo per tutti sono quello che cambia da un boss all'altro.
func elements_text() -> String:
	return " e ".join(types.map(func(type: TypeData) -> String: return type.display_name))


## Come si chiama nella tana il colpo col cerchio.
func lair_blow() -> String:
	return shown_body().lair_blow if shown_body() != null else lair.blow if lair != null else "Zampata"
