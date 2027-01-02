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
## Sul posto prende un nemico solo, finché un frutto non lo fa più grande.
@export var one_only: bool = false
## Quando la sua riserva è piena (la luce della lucciola) prende comunque tutti quelli dentro.
@export var broad_full: bool = false
## Parte dal domatore, torna da lui e gli gira attorno, dovunque sia il mostro (sfinge, coniglio).
@export var from_tamer: bool = false
## Quanti altri nemici raggiunge saltando dopo il primo (lemure), e da quanto lontano.
@export var jumps: int = 0
@export var jump_range: float = 0.0
## Salta solo quando la sua riserva è piena (il pelo dello scoiattolo): se no colpisce e basta.
@export var jumps_full: bool = false
## L'attacco di sempre resta (la scia della lumaca): i colpi che volano sono in più.
@export var keeps_trail: bool = false
## Secondi fra un colpo e l'altro; 0 = quelli dell'attacco di sempre.
@export var every: float = 0.0
## Quanto fa un colpo rispetto all'attacco di sempre.
@export var power: float = 1.0
## Quanti colpi partono insieme in un attacco, ognuno sul suo bersaglio (i due occhi del cavalluccio, le
## tre spine del diavolo): il raggio, che è uno solo, li vale tutti.
@export var together: int = 1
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
## Un frutto che rimpicciolisce il colpo dato sul posto non scende sotto questa parte di com'è: chi ce
## l'ha già piccolo prenderebbe un nemico solo.
@export var least_size: float = 0.0
@export_group("Nel duello")
## Il colpo addosso al boss (tools/vfx_duel_base.py) e il raggio di Susinferno.
@export var duel_sheet: VfxSheet
@export var duel_beam: VfxSheet
## Come il boss lo incassa, e dopo quanti secondi dal primo arrivano gli altri colpi.
@export var duel_reaction: DuelMoveData.Reaction = DuelMoveData.Reaction.PUSH
@export var duel_beats: PackedFloat32Array = PackedFloat32Array()
@export var duel_beam_beats: PackedFloat32Array = PackedFloat32Array()
## Esce da terra (gli spuntoni): più grande cresce dai piedi, e i colpi in più stanno di lato.
@export var duel_rooted: bool = false

## Per il regista del duello: il colpo (o il raggio) come se fosse quello di una mossa.
func duel_hit(beam: bool = false) -> DuelMoveData:
	var sheet: VfxSheet = duel_beam if beam else duel_sheet
	if sheet == null:
		return null
	var made: DuelMoveData = DuelMoveData.new()
	made.hit_sheet = sheet
	made.reaction = DuelMoveData.Reaction.SHOCK if beam else duel_reaction
	made.hit_beats = duel_beam_beats if beam else duel_beats
	return made
