class_name ZonesSoloConfig
extends Resource
## I numeri della prova "partire da soli" (docs/superpowers/plans/2026-12-27-collezione-q1-partire-da-soli.md):
## la creatura che aspetta vicino alla partenza. I valori veri sono in data/config/zones_solo.tres.
## Dove questa risorsa manca (la partita di sempre) la creatura non c'è. Segnaposto.

## Vita (HP veri, non una parte di quella degli élite) e danni: ogni quanto tocca il
## domatore, e quanto fa la sua mossa a domatore e mostri.
@export var creature_life: float = 0.0
@export var creature_touch: float = 0.0
@export var creature_blow: float = 0.0
## Lato del disegno e raggio, in unità: è piccola, come sarà in squadra.
@export var creature_size: float = 1.0
@export var creature_radius: float = 0.4
@export var creature_speed: float = 1.0
## Quante sono, e quanto sono lontane fra loro le direzioni in cui stanno (gradi).
@export var tracks: int = 0
@export var tracks_apart: float = 0.0
## Quanto è lontana dalla partenza, da quanto a quanto, e quanto sta alla larga da luoghi,
## tana e attività.
@export var creature_far: Vector2 = Vector2.ZERO
@export var creature_clear: float = 0.0
## Se ne sta ferma finché il domatore non le arriva così vicino, o la colpisce.
@export var creature_near: float = 0.0
## A terra aspetta (secondi di gioco: più della partita intera); rifiutato il patto, o se
## scappa, dopo quanto non c'è più.
@export var creature_waits: float = 0.0
@export var creature_leaves: float = 0.0
