class_name LinkShot
extends RefCounted
## Una mossa della raffica in volo (colpi legati): la prepara la squadra e la
## dà all'orda appena prima di lanciare. L'orda riconosce i suoi colpi dalla
## tecnica (AttackInfo.technique).

## La tecnica lanciata: la stessa copia che portano i suoi colpi.
var technique: TechniqueData
## I caratteri che valgono nel suo posto in coda (LinkRules.active_at).
var active: Array[MoveCharacterData.Id] = []
## La sua gemma (null = nessuna).
var gem: MoveGemData
## La mossa prima aveva Nodo doppio: chi è già legato la prende due volte.
var double_hit: bool = false
## Se è l'ultima della coda.
var last: bool = false
## Se al lancio colpisce (TechniqueData.strikes_at_launch): se no non lega e
## non spezza, nemmeno dopo.
var strikes: bool = true
## Il punto mirato: il centro di chi non colpisce.
var point: Vector2 = Vector2.ZERO
## Fra quanti secondi di gioco arriva il colpo. Zero solo se colpisce proprio
## al lancio: l'orda lo dà subito per arrivato.
var landing: float = 0.0

# --- Lo stato del volo: lo scrive solo l'orda (HordeLinks) ---
## Il colpo di lancio è arrivato, anche a vuoto.
var landed: bool = false
## Ha preso qualcuno (o i legati, con Gancio).
var hit: bool = false
## È già corsa lungo i fili: succede una volta sola.
var ran: bool = false
## Qualcuno è andato a terra (Domino).
var fell: bool = false
## Chiusa: i colpi che arrivano ancora legano soltanto.
var closed: bool = false
## Secondi di gioco prima di chiudersi.
var clock: float = 0.0
## I fili fino a questo numero c'erano già al suo primo colpo ("di prima").
var mark: int = 0
## Quanti ne ha uccisi (Raccolto).
var kills: int = 0
## Il primo colpo a segno (Detonatore) e la media dei centri dei colpi (Perno).
var attack: AttackInfo
var center: Vector2 = Vector2.ZERO
var pieces: int = 0


func has(id: MoveCharacterData.Id) -> bool:
	return active.has(id)


## Quanti secondi di gioco aspetta la mossa dopo, prima di partire (0 = niente):
## che il colpo arrivi e, con Perno, che si chiuda e abbia finito di tirare. Lo
## usano la squadra e l'anteprima.
func wait_seconds(config: LinksConfig) -> float:
	if last:
		return 0.0
	var seconds: float = landing
	if has(MoveCharacterData.Id.PIVOT):
		seconds += config.pull_seconds
		if strikes:
			seconds += config.settle_seconds
	return minf(seconds, config.landing_wait_max)


func has_gem(id: MoveGemData.Id) -> bool:
	return gem != null and gem.id == id


## Un altro pezzo a segno, col suo centro.
func add_piece(at: Vector2) -> void:
	pieces += 1
	center += (at - center) / pieces
