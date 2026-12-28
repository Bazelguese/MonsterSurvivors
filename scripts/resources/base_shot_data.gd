class_name BaseShotData
extends Resource
## La versione che vola dell'attacco base di un mostro: il gesto che si stacca da lui e viaggia,
## quando un frutto gli dà una strada. Uno per mostro in data/base_shots/, scritti da
## tools/fruits.py. Chi non ce l'ha non può mangiare frutti.

## Il disegno del colpo in volo, e quello di un pezzo di raggio.
@export var sheet: VfxSheet
@export var beam_sheet: VfxSheet
## Il raggio per cui il disegno è fatto (un'onda no: ogni fotogramma è una misura).
@export var drawn_radius: float = 0.4
## Raggio del colpo, in unità.
@export var radius: float = 0.4
## Unità al secondo, e fin dove arriva.
@export var speed: float = 10.0
@export var reach: float = 7.0
## È un'onda: invece di andare avanti si allarga (la medusa).
@export var spreads: bool = false
## Trapassa, invece di fermarsi sul primo.
@export var pierces: bool = true
## Vola già di suo, anche senza una strada.
@export var flies: bool = false
@export var orbit_radius: float = 2.0
## Quanto stanno larghi due colpi uno accanto all'altro (un'onda invece parte dopo).
@export var copy_gap: float = 0.0
@export_group("Come attacca")
## Sul posto è un cerchio sul nemico (spuntone, graffio), non attorno al mostro.
@export var at_target: bool = false
## Quanti altri nemici raggiunge saltando dopo il primo (lemure), e da quanto lontano.
@export var jumps: int = 0
@export var jump_range: float = 0.0
## L'attacco di sempre resta (la scia della lumaca): i colpi che volano sono in più.
@export var keeps_trail: bool = false
## Secondi fra un colpo e l'altro; 0 = quelli dell'attacco di sempre.
@export var every: float = 0.0
## Quanto fa un colpo rispetto all'attacco di sempre.
@export var power: float = 1.0
@export_group("Disegno")
## Non è un disegno che si sposta: a ogni passo ne nasce uno, in piedi a terra, e questi sono quelli
## che si vedono ancora dietro, sempre più giù (la fila di spuntoni). 0 = un disegno che vola.
@export var wake: int = 0
@export_group("Raggio (Susinferno)")
@export var beam_length: float = 5.0
@export var beam_width: float = 0.5
## Gradi al secondo: chi insegue si gira verso il nemico, chi no gira in tondo.
@export var beam_spin: float = 180.0
@export var beam_chases: bool = true
## Va di nemico in nemico invece che dritto (l'arco del lemure).
@export var beam_chains: bool = false
## Il suo disegno sta in piedi a terra, un pezzo per tratto (la cresta della talpa).
@export var beam_stands: bool = false
