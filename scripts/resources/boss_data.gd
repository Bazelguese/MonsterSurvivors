class_name BossData
extends Resource
## Il boss, nei numeri: due elementi, vita, attacchi, regola. Come si vede e come si chiama lo dice il
## suo corpo (BossBodyData). Un file .tres per boss in data/bosses/.

## Il nome del set di elementi e attacchi, dalla creatura da cui viene. A schermo c'è quello del corpo.
@export var display_name: String = ""
## Il suo corpo in 3D (vuoto = solo i numeri: lo fa qualche prova, senza scena).
@export var body: BossBodyData
## I suoi elementi (due): decidono debolezze e resistenze.
@export var types: Array[TypeData] = []
@export var max_hp: float = 0.0
## Squilibrio: quanti colpi (mosse sulla debolezza, contrattacchi) servono per
## mandarlo a terra. 0 = non va mai a terra.
@export var stagger_hits: int = 0
## Di quanti colpi si allunga la barra ogni volta che si rialza.
@export var stagger_growth: int = 0
## I suoi attacchi, nell'ordine in cui li usa (a giro).
@export var attacks: Array[BossAttackData] = []
## La mossa della sua linea che usa da gigante, nella tana (docs/PIANO_TANA.md, sezione 3).
@export var line_move: TechniqueData
## Il disegno di quella mossa nella tana, se nella partita non ne ha uno (vuoto = quello della mossa).
@export var lair_line_sheet: VfxSheet
## L'attacco speciale, sempre sul domatore, che si vede arrivare un turno prima
## (docs/PIANO_INTERVENTI.md, sezione 3). Vuoto = non ne ha.
@export var special: BossAttackData
## La sua regola (docs/PIANO_BOSS_SORTEGGIO.md, sezione 2). Vuoto = non ne ha.
@export var rule: BossRuleData


## I suoi attacchi, a giro: quelli del set, più quelli che ha il suo corpo.
func attack_list() -> Array[BossAttackData]:
	return attacks + body.attacks if body != null else attacks


## Come si chiama chi si vede.
func title() -> String:
	return body.display_name if body != null else display_name


## Lo stesso, in mezzo a una frase.
func title_inside() -> String:
	return body.name_inside if body != null else display_name


## Il disegno della mossa della linea nella tana.
func line_sheet() -> VfxSheet:
	return lair_line_sheet if lair_line_sheet != null else line_move.vfx_sheet


## Come si chiama la parte che resta piantata nella tana ("la mano").
func lair_part() -> String:
	return body.lair_part


## Come si chiama nella tana il colpo col cerchio.
func lair_blow() -> String:
	return body.lair_blow


## I suoi elementi, a parole: con lo stesso corpo per tutti sono quello che cambia da un boss all'altro.
func elements_text() -> String:
	return " e ".join(types.map(func(type: TypeData) -> String: return type.display_name))
