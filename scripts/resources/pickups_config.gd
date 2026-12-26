class_name PickupsConfig
extends Resource
## Gli oggetti a terra che il domatore raccoglie passandoci sopra (per ora i
## frammenti di cristallo della talpa). I valori veri sono in
## data/config/pickups.tres. Segnaposto. Quanti ne cadono e quali è scritto nei
## dati dello stadio del mostro (StageData, "ITEMS").

## Il domatore raccoglie un oggetto quando ci passa a meno di tanto (unità).
@export var pickup_radius: float = 0.0
## Quanti oggetti possono stare a terra insieme: con uno in più sparisce il più vecchio.
@export var max_items: int = 0
## Grandezza del cristallo (unità, dalla punta in basso a quella in alto).
@export var item_size: float = 0.0
## A che altezza galleggia, quanto sale e scende e in quanti secondi di gioco.
@export var hover_height: float = 0.0
@export var bob_height: float = 0.0
@export var bob_seconds: float = 0.0
## Quanto gira su sé stesso, in gradi al secondo di gioco.
@export var spin_degrees_per_second: float = 0.0
## Il cerchio chiaro a terra sotto l'oggetto: raggio in unità.
@export var ground_ring_radius: float = 0.0

@export_group("Passo M33b: i fiori della Fioritura")
## Quanti fiori possono stare a terra insieme: con uno in più sparisce il più
## vecchio. Quanto Focus dà ognuno e quanto restano lo dice la reazione.
@export var max_flowers: int = 0
## Grandezza di un fiore (unità, da una punta di petalo all'altra) e quanto
## gira su sé stesso (gradi al secondo di gioco).
@export var flower_size: float = 0.0
@export var flower_spin_degrees_per_second: float = 0.0
