class_name ChoirFighterConfig
extends Resource
## Come sta nel duello il Coro (ChoirFighter): quello che ha solo lui, oltre ai numeri di BossModelConfig.
## Un file: data/config/choir_fighter_own.tres. Dove ci sono due numeri: col corpo, col volto grande.

@export_group("I colpi")
## Con che movimento del Coro fa ognuno dei suoi attacchi; e, per gli attacchi che non sono qui, ogni gesto
## (i nomi di BossModel: slam, sweep, snap, grab, pound, cast).
@export var attack_moves: Dictionary[BossAttackData, StringName] = {}
@export var gesture_moves: Dictionary[String, StringName] = {}
## Una raffica è un movimento solo: se il suo prossimo colpo arriva già quando serve (a meno di tanti
## secondi), non ricomincia.
@export var same_run_seconds: float = 0.12
## In quanto il collo segue un bersaglio che si è spostato.
@export var follow_seconds: float = 0.15

## Mentre minaccia, il collo si tende al massimo verso un punto a tante unità da lui: a farsi sotto è già il corpo.
@export var threat_reach: float = 4.0
## Quando la camera ci arriva di colpo da vicino: per quanti secondi le maschere si sono già sistemate.
@export var settle_seconds: float = 1.2
## Quanto ondeggiano ancora gli occhi mentre minaccia (unità): la camera ne tiene conto.
@export var eyes_wander: float = 0.22
## Arrivato nell'agguato continua a ondeggiare: per quanti secondi la camera impara dove finiscono gli occhi.
@export var wander_seconds: float = 6.0

## Quello che manda addosso da lontano, l'enigma e lo speciale in arrivo.
@export var voices: ChoirVoicesConfig
## Quello che si sente (vuoto = i suoni di tutti i boss).
@export var sounds: ChoirSoundConfig

@export_group("Nella tana")
## Che movimento del Coro fa per ogni nome che gli chiede il gigante (ZonesGiantBody): i colpi per gesto, il resto intero.
@export var lair_moves: Dictionary[StringName, StringName] = {}
## A che parte del corpo (0-1) sta la testa che batte a terra.
@export var head_at: float = 0.96
## Quanto è largo, attorno alla testa colpita, il lampo della mossa che la prende (unità): il resto del corpo non si accende.
@export var head_flash: float = 4.5
## Quanti gradi di giro valgono come un'unità di strada: anche voltandosi striscia.
@export var creep_degrees: float = 12.0
## Se in un fotogramma si sposta più di così (unità) è uno stacco, non strada.
@export var creep_most: float = 3.0

@export_group("Quando aspetta")
## Per quanto guardano chi hanno scelto, prima di tornare a guardare chi ha la parola.
@export var point_seconds: float = 1.6
## Oltre quanti gradi in un fotogramma un cambio di camera è uno stacco: le maschere sono già voltate.
@export var cut_degrees: float = 12.0
## Nella tana, e se si sposta di colpo di tante unità.
@export var cut_far: float = 2.0
## A terra con le facce su: con la telecamera più vicina di così a quella che si guarda, nessuna si sposta più.
@export var lies_still: float = 3.0
## La bocca: quanto sotto gli occhi (volte la distanza fra loro).
@export var mouth_low: float = 1.1

@export_group("Metà vita e fine")
## Che pezzi di metà vita vanno più svelti che nella vetrina: da, a (secondi del movimento), quante volte. Il volo
## delle maschere e parte dell'attesa; la voltata, gli occhi che si accendono e la bocca no.
@export var split_spans: PackedVector3Array = PackedVector3Array([Vector3(0.0, 1.7, 1.25), Vector3(4.3, 5.1, 1.35)])
## Quando, nella sua fine, gli occhi si spengono: da - a.
@export var eyes_out_body: Vector2 = Vector2(5.0, 6.7)
@export var eyes_out_face: Vector2 = Vector2(5.6, 7.2)
