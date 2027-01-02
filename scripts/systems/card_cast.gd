class_name CardCast
extends RefCounted
## Chi riceve la carta che si guarda: lo dice la Squadra (SquadCards) al regista (CardScene).

## Un mostro, i due di una reazione, il domatore (o la bestia che lo porta), tutta la squadra.
enum Kind { MONSTER, PAIR, TAMER, SQUAD }

var kind: Kind = Kind.SQUAD
## I numeri dei mostri che si guardano; di una coppia il primo resta dov'è, l'altro gli corre accanto.
var who: PackedInt32Array = PackedInt32Array()
## Dove sta (a terra), quant'è largo e alto.
var at: Vector2 = Vector2.ZERO
var size: Vector2 = Vector2.ONE
## Di una coppia: quanto a destra del primo va l'altro. at è il primo finché il regista non sa da che parte si
## guarda, poi il punto in mezzo.
var gap: float = 0.0
## Si guarda il domatore con la bestia che lo porta (anche se la carta è del mostro che c'è dentro).
var rides: bool = false
## Il domatore è in sella a qualcuno: non può farsi da parte.
var tamer_rides: bool = false
## Per la mossa da imparare (MoveTrial): può fare il gesto (non è a terra), e passa sopra l'acqua.
var can_act: bool = true
var floats: bool = false
## Per il patto (PactFilm): a che stadio è la creatura.
var stage: int = 0


func is_group() -> bool:
	return kind == Kind.PAIR or kind == Kind.SQUAD
