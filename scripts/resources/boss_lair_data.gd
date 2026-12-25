class_name BossLairData
extends Resource
## Come si muove un boss da gigante, nella tana (docs/PIANO_BOSS_SORTEGGIO.md): va lui sul
## bersaglio e ci pianta una parte del corpo. Le regole restano quelle di ZonesGiant.
## Un boss senza questi dati colpisce con una zampa a parte, restando dov'è (Rampasso).

## BURROW scava e sbuca lì, PLUNGE sale e piomba, LEAP salta.
enum Way { BURROW, PLUNGE, LEAP }

@export var way: Way = Way.LEAP
## La parte che resta piantata, con l'articolo ("la testa"): al femminile, come le frasi.
@export var part: String = "la zampa"
## Come si chiama il colpo col cerchio ("Sbuca da sotto").
@export var blow: String = "Zampata"
## Dov'è quella parte nello sprite, in frazioni della sua altezza: quanto davanti al centro e
## quanto sopra i piedi.
@export var touch: Vector2 = Vector2(0.3, 0.0)
## Quanto si china in avanti quando è piantata, in gradi.
@export var lean: float = 12.0
## Quanto sta sospeso quando è calmo, in unità.
@export var hover: float = 0.0
## Il disegno della mossa della linea, se nella partita non ne ha uno suo (vuoto = il suo).
@export var line_sheet: VfxSheet
