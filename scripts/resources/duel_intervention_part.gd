class_name DuelInterventionPart
extends Resource
## Un pezzo di un intervento (docs/PIANO_INTERVENTI.md, sezione 4): cosa fa la
## mossa quando un mostro la usa nel turno del boss. Accanto a ogni tipo c'è
## scritto quali campi usa. Il numero di un pezzo è amount; bonus lo fa crescere
## (o, con only_if, decide se il pezzo c'è).

enum Kind {
	CUT,  ## il bersaglio prende amount in meno (0.3 = -30%); span
	TAKE,  ## il colpo lo prende chi interviene, con amount in meno; span REST = anche gli attacchi che restano nel turno
	DAMAGE,  ## amount al boss, count colpi; chain; span: fine attacco, a ogni colpo, o anche a ogni attacco che resta
	BOSS_LIFE,  ## toglie al boss amount della sua vita massima
	LOSE_HITS,  ## count colpi dell'attacco sono persi: gli ultimi, o i primi con from_first
	HOLD,  ## un mostro non può andare KO con questo attacco (sul domatore: hold_on_tamer_cut)
	SHIELD,  ## il bersaglio assorbe amount della sua vita massima; before = prima del colpo
	HEAL,  ## who recupera amount della vita massima
	TURN_BACK,  ## il bersaglio riprende amount di quello che ha perso con questo attacco, e se è caduto si rialza
	STATE,  ## lascia al boss lo stato state (NONE = quello dell'elemento della mossa), count volte; span: fine attacco o a ogni colpo
	PUSH,  ## un colpo di Squilibrio (al massimo uno per turno del boss, fra tutti)
	EXPOSED,  ## boss scoperto per count mosse di altri
	HOOK,  ## il boss finisce all'amo di chi interviene
	EFFECT,  ## effect, come se lo posasse la mossa
	FOCUS,  ## amount di Focus
	NOTCHES,  ## count tacche a chi interviene (meno di zero = le spende; -99 = tutte, anche se non ne ha)
	NEXT_STRONGER,  ## il prossimo intervento vale amount volte
	AGAIN,  ## un compagno che è già intervenuto può farlo di nuovo
	SELF_COST,  ## chi interviene perde amount di vita (non può cadere per questo)
	TAMER_COST,  ## il domatore perde amount della vita massima; se non può pagarlo non si usa
	SPLIT,  ## amount del colpo lo prende chi interviene
	THORNS,  ## amount di quello che prende chi interviene torna al boss
	CHEAPER,  ## nel turno dopo le mosse del bersaglio costano amount Focus in meno (se è il domatore: di chi interviene)
	STRONGER,  ## nel turno dopo il bersaglio, se è un mostro, fa amount di danno in più
	GIVE_BACK,  ## quello che ferma lo scudo dell'intervento torna al boss a fine attacco: amount a scudo finito, in proporzione se ne resta
	REFLECT,  ## amount di quello che l'attacco avrebbe fatto al bersaglio torna al boss
}
## Quando vale: adesso (o a fine attacco), a ogni colpo dell'attacco, anche per gli
## attacchi che restano in questo turno, solo per l'attacco dopo.
enum Span { NOW, EACH_HIT, REST, NEXT }
enum Who { TARGET, SELF, OTHERS }

@export var kind: Kind = Kind.CUT
@export var amount: float = 0.0
@export var count: int = 1
@export var span: Span = Span.NOW
@export var who: Who = Who.TARGET
## Una condizione, come quelle delle mosse: usa when, at_least, maximum, share,
## multiply, per_count, hits_per_count ed extra_hits.
@export var bonus: DuelMoveBonus
## Il pezzo c'è solo se la condizione di bonus è vera.
@export var only_if: bool = false
## Un colpo per ogni stato diverso del boss, entro i limiti di duel.tres.
@export var chain: bool = false
@export var from_first: bool = false
@export var before: bool = false
@export var state: TypeData.ElementState = TypeData.ElementState.NONE
@export var effect: DuelMoveEffect
## Solo da questo stadio in su di chi interviene.
@export_range(1, 3) var from_stage: int = 1
