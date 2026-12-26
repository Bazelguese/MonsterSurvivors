class_name DuelReactionRule
extends Resource
## Che effetto lascia una reazione nel duello col boss, oltre allo scoppio di
## danno (docs/PIANO_BOSS.md). Nella partita le reazioni fanno cose legate
## allo spazio (nubi, alberi, tempeste): nel duello ognuna ne prende uno di
## questi tre, o nessuno. L'elenco è in data/config/duel.tres.

## NONE: solo il danno. VULNERABLE: il boss prende più danno fino alla fine
## del giro dopo. BURN: danno all'inizio dei suoi prossimi turni. DAZED: nel
## suo prossimo turno gli anelli compaiono prima e le finestre sono più larghe.
enum Effect { NONE, VULNERABLE, BURN, DAZED }

@export var reaction: ReactionData
@export var effect: Effect = Effect.NONE
