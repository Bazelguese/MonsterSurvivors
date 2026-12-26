class_name DuelEdge
extends Resource
## Il bordo dei riquadri di un elemento nella schermata del duello (docs/
## PIANO_INTERVENTI.md, sezione 6): fiamme, onda, blocchi rotti... I profili sono
## punti (x = dove lungo il lato, da 0 a 1; y = quanto sporge, da 0 a 1); li
## disegna DuelEdgeBrush. Uno per elemento, in data/duel_edges/, elencati in
## data/config/duel_hud.tres.

## Di quale elemento è (vuoto = quello del domatore, e di chi non ne ha).
@export var type: TypeData

@export_group("Profili")
## I lati corti della carta, dal basso in alto.
@export var side: PackedVector2Array = PackedVector2Array()
## La punta di una striscia: come side, ma con pochi denti.
@export var tip: PackedVector2Array = PackedVector2Array()
## I lati lunghi: un pezzo che si ripete.
@export var rim: PackedVector2Array = PackedVector2Array()
## Curve invece di spigoli.
@export var smooth: bool = false

@export_group("Misure (pixel)")
@export var side_depth: float = 56.0
@export var tip_depth: float = 30.0
@export var rim_depth: float = 8.0
## Quanto è lungo un pezzo di rim, circa.
@export var rim_step: float = 90.0
## Il lato lungo di sopra ha anche lui il suo rim (chi cola solo di sotto no).
@export var rim_above: bool = true

@export_group("Movimento")
## Quanto si allungano e si accorciano i denti (0 = fermo), quante volte al
## secondo, e quanto un dente è in ritardo su quello dopo (giri).
@export_range(0.0, 1.0, 0.05) var sway: float = 0.2
@export var pace: float = 1.0
@export var ripple: float = 1.0
## Scatta da una forma all'altra invece di ondeggiare.
@export var jumpy: bool = false
