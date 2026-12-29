class_name BossModelConfig
extends Resource
## Come si vede e come si muove il boss in 3D (BossModel). Un file:
## data/config/boss_model.tres.

## Quante volte più grande del modello (alto 2,24): così è alto quanto i boss di prima.
@export var size: float = 1.0
## Che posto occupa per chi gli gira attorno (solids): quanto è largo ogni pezzo, e quanto dev'essere lungo per contare.
@export var solid_wide: float = 0.45
@export var solid_least: float = 0.35
## Da dove arriva il chiarore, visto da chi guarda.
@export var light_from: Vector3 = Vector3(-0.6, 0.75, 0.45)
## Per quanto si moltiplica il tessuto in ombra, a mezza luce e in luce.
@export var tone_dark: Vector3 = Vector3.ONE
@export var tone_middle: Vector3 = Vector3.ONE
@export var tone_light: Vector3 = Vector3.ONE
## Dove si passa da un tono all'altro: scuro-medio (x, y), medio-chiaro (z, w).
@export var steps: Vector4 = Vector4(0.25, 0.6, 0.55, 0.92)
## Il filo di luce della luna sui bordi.
@export var rim_color: Vector3 = Vector3.ONE
@export var rim_strength: float = 0.0
@export_range(0.0, 1.0) var rim_from: float = 0.35
## Quanto brillano gli occhi, i suoi e quelli nella gabbia.
@export var eye_boost: Vector3 = Vector3.ONE
## La massa nella gabbia quando si accende: colore, forza, fin dove rischiara (nel mondo, a grandezza 1).
@export var cage_color: Vector3 = Vector3(0.6, 0.2, 1.0)
@export var cage_glow: float = 1.0
## Quanto è accesa quando non fa niente (0-1), e in quanti secondi va e viene.
@export_range(0.0, 1.0) var cage_rest: float = 0.0
@export var cage_rest_seconds: float = 4.0
@export var cage_reach: float = 0.9

## La mano che sta per colpire si accende mentre aspetta: colore, forza, fin dove risale sul braccio (a
## grandezza 1), in quanti secondi si accende e si spegne.
@export var menace_color: Vector3 = Vector3(1.0, 0.2, 0.12)
@export var menace_strength: float = 1.0
@export var menace_reach: float = 0.75
@export var menace_seconds: float = 0.3

@export_group("Movimenti")
## I movimenti che si ripetono.
@export var looping: Array[StringName] = []
## In quanti secondi si passa a un movimento: quello normale, e quelli che fanno eccezione.
@export var blend_seconds: float = 0.2
@export var blends: Dictionary[StringName, float] = {}
## Dopo quanti secondi succede la cosa grossa di ogni movimento: il colpo arriva, il corpo tocca
## terra, la faccia si apre. Vengono da tools/boss_moves.py (lo controlla la vetrina).
@export var strike_at: Dictionary[StringName, float] = {}
## Nell'ingresso (arise): in che secondi una mano buca la terra o ci si pianta, quale, e quando esce il corpo.
@export var arise_at: Array[float] = []
@export var arise_hands: Array[String] = []
@export var arise_out_at: float = 5.0
## Nella presa, il secondo in cui la mano si chiude.
@export var grip_at: Dictionary[StringName, float] = {}
## Quanto cresce una mano grande mentre cala.
@export var strike_grow: float = 1.7
## Nella presa cresce quanto serve per chi tiene: da x a y. Chi è ancora più largo si stringe, al
## massimo fino a questa parte.
@export var grip_grow: Vector2 = Vector2(1.2, 1.8)
@export_range(0.3, 1.0, 0.05) var grip_squeeze: float = 0.7
## Quanto è aperta la mano su chi tiene (0 = la più stretta): meno è, più le punte gli arrivano davanti.
@export_range(0.0, 1.0, 0.05) var grip_open: float = 0.3
## Quanto può allungarsi il braccio che afferra.
@export var grip_stretch: float = 1.4
## Un colpo a tempo: gli ultimi secondi vanno sempre alla sua velocità, e prima carica al massimo
## tante volte più svelto.
@export var strike_tail: float = 0.25
@export var load_rate_most: float = 2.2
## La mano fermata: quanto rimbalza indietro (x) e in su (y), a grandezza 1, e in quanti secondi.
@export var bounce: Vector2 = Vector2(0.45, 0.6)
@export var bounce_seconds: float = 0.4
## In quanti secondi si mette in agguato: questi vanno col tempo vero, poi il mondo lo rallenta.
@export var poise_seconds: float = 0.3
## Chi era in agguato ha già il braccio carico: da che secondo di ogni colpo riparte.
@export var loaded_at: Dictionary[String, float] = {}
## Quale mano va sul bersaglio.
@export var strike_hand: Dictionary[StringName, String] = {}
## Quanto può allungarsi un braccio per arrivarci.
@export var stretch: float = 1.25
## Lo stesso quando in un attacco solo ne prende più d'uno: c'è sempre chi sta lontano.
@export var far_stretch: float = 1.55
## Quanto cresce il pugno che batte a terra.
@export var pound_grow: float = 2.1
## Quanto può girare una mano piccola per indicare (gradi).
@export var point_degrees: float = 60.0
## La velocità del suolo a cui la corsa è fatta, a grandezza 1.
@export var run_speed: float = 5.625
## E quella del passo lento, nella tana.
@export var walk_speed: float = 0.6
## Nella tana, quanto sta sopra il punto colpito il polso della mano a terra (a grandezza 1).
@export var wrist_height: float = 0.06
## Ogni quanti secondi, aspettando, fa uno scatto: da, a.
@export var twitch_every: Vector2 = Vector2(6.0, 12.0)

@export_group("La sua fine")
## Se era già a terra comincia da qui, passandoci in tanti secondi.
@export var die_from_down: float = 2.6
@export var die_blend_seconds: float = 0.35
## Da quando a quando la massa si disfa, si spengono i suoi occhi e poi quelli del volto (secondi
## dall'inizio della fine).
@export var melt_at: Vector2 = Vector2(4.0, 5.5)
@export var eyes_out_at: Vector2 = Vector2(4.1, 5.1)
@export var face_out_at: Vector2 = Vector2(5.3, 5.8)
## Come si allarga la massa mentre si disfa.
@export var melt_shape: Vector3 = Vector3(1.35, 0.7, 1.35)
## La polvere: quanti granelli, quanto è grande uno, in quanti secondi sale e sparisce, fin dove
## arriva (tutto a grandezza 1), e di che colore.
@export var dust_count: int = 160
@export var dust_size: float = 0.022
@export var dust_seconds: float = 1.5
@export var dust_reach: float = 0.75
@export var dust_color: Color = Color(0.55, 0.25, 0.95)
