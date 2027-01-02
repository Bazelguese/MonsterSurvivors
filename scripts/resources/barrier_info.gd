class_name BarrierInfo
extends RefCounted
## Una barriera in campo (passo M23: Rampart, Hedgehog; MOSSE.md, "Le
## barriere"). La crea il combattimento (TechniqueData.barrier_at), che ne
## tiene vita e durata e manda l'elenco di quelle in campo col segnale
## barriers_changed: l'orda la usa come ostacolo (i nemici si fermano e la
## colpiscono), BarrierView la disegna. Chi la riceve la legge e basta.

## Il numero della barriera (non si ripete nella partita).
var id: int = -1
## Anello (true) o muro.
var ring: bool = false
## Muro: il punto di mezzo. Anello: il centro.
var center: Vector2 = Vector2.ZERO
## Muro: la direzione lungo il muro (lunghezza 1).
var direction: Vector2 = Vector2.RIGHT
## Muro: metà della lunghezza.
var half_length: float = 0.0
## Anello: il raggio (a metà della fascia).
var radius: float = 0.0
## Lo spessore del muro o della fascia dell'anello.
var thickness: float = 0.0
## Hedgehog: il colpo che prende ogni nemico che la colpisce (null = nessuno).
var thorns: AttackInfo
## Quello che prende, una volta, chi ci sbatte contro (null = niente).
var bumps: AttackInfo
## È un mostro in persona: non si disegna e non si rompe.
var in_person: bool = false
## È il castello del granchio: non lo rompono i colpi, e lo disegna qualcun altro.
var castle: bool = false
## Il colore dell'elemento (per il disegno).
var color: Color = Color.WHITE
## Chi l'ha alzata (lo slot del mostro).
var source: int = AttackInfo.SOURCE_NONE
## La vita all'inizio e i secondi di gioco che dura (per chi la disegna).
var life: float = 0.0
var seconds: float = 0.0


## Muro: i due capi [inizio, fine]. Anello: il centro due volte.
func ends() -> PackedVector2Array:
	if ring:
		return PackedVector2Array([center, center])
	return PackedVector2Array([center - direction * half_length, center + direction * half_length])
