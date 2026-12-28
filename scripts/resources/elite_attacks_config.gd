class_name EliteAttacksConfig
extends Resource
## Numeri comuni degli attacchi telegrafati degli élite (sistema EliteAttacks,
## disegno in EliteTelegraphs). Quelli di ogni élite (tecniche, ogni quanto,
## per quanto è segnata l'area, danno) sono nei suoi dati (EnemyData, gruppo
## "Attacchi dell'élite"). I valori veri sono in data/config/elite_attacks.tres.

## Gli effetti dei colpi degli élite si colorano con la scala di questo
## elemento (i nemici non hanno i colori del loro elemento: sono corrotti).
@export var strike_element: TypeData

@export_group("Bersaglio: un mostro")
## Vita dei mostri (passo V4): un attacco su tanti (3 = il terzo, il sesto...)
## l'élite lo manda sul mostro che gli ha fatto più danno, invece che sul
## domatore. 0 = mai.
@export var monster_target_every: int = 0

@export_group("Colpi sparsi")
## Thunderhead (BOLT_RAIN) e Crystal Shower (CRYSTAL_RAIN): invece di un
## cerchio solo, tanti cerchi piccoli (raggio hit_radius della tecnica) sparsi
## nel raggio della tecnica attorno al punto mirato, il primo proprio lì.
@export var scatter_strikes: int = 0

@export_group("Ostacoli della mappa")
## Se un ostacolo lascia a una carica meno strada di così (unità), l'élite non la comincia: prova
## l'altra mossa, o aspetta di avere spazio.
@export var min_charge_run: float = 0.0

@export_group("Area segnata a terra")
## Il colore del "!" sopra il mostro preso di mira (TargetMarks): quello delle aree, che si
## disegnano con data/marks/elite.tres.
@export var telegraph_color: Color = Color.WHITE
