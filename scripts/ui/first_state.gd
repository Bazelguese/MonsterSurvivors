class_name FirstState
extends RefCounted
## Quello che la prima schermata mostra in questo momento: lo riempie SquadSelect, lo disegnano
## FirstPage (le scritte) e SunsetStage (la scena).

enum Step { WHO, MOVES, CLASS }

var step: Step = Step.WHO
## Si sceglie un mostro solo (brughiera): quello in luce è quello che parte.
var single: bool = false
var monsters: Array[MonsterData] = []
## Chi è in luce, e chi è sotto il mouse (-1 = nessuno).
var looked: int = 0
var pointed: int = -1
## Chi è in squadra, nell'ordine della fila; in quanti si va con la classe di adesso; chi non ci sta.
var team: PackedInt32Array = PackedInt32Array()
var places: int = 0
var left_out: PackedInt32Array = PackedInt32Array()
## Chi non c'è ancora nella collezione (vuoto = si hanno tutti): di lui si sa solo l'elemento. E l'ultimo
## preso, con cui non si è ancora partiti (-1 = nessuno).
var missing_lines: PackedInt32Array = PackedInt32Array()
var newest: int = -1
## Una domanda a cui rispondere sì o no prima di tutto il resto ("" = niente).
var sure: String = ""
## Cosa rompe sulla mappa ("" = niente).
var note: String = ""

var passives: Array[PassiveData] = []
var passive: int = 0
var moves: Array[TechniqueData] = []
var picked: PackedInt32Array = PackedInt32Array()
var move_count: int = 0
## La mossa di cui si legge tutto.
var told: int = 0
## Coi colpi legati si legge anche il carattere.
var has_characters: bool = false

var classes: Array[ClassData] = []
var class_index: int = -1
var class_sizes: PackedInt32Array = PackedInt32Array()
var look: TamerLook
## Cosa indossa, a parole ("" = niente guardaroba).
var worn: String = ""

## Cosa fa Invio, e cosa manca per partire ("" = niente).
var go: String = ""
var missing: String = ""
## Le prove: [azione, tasto, cosa apre].
var trials: Array[PackedStringArray] = []
var trials_open: bool = false
## Da qui Esc torna al titolo.
var has_title: bool = false


func is_missing(index: int) -> bool:
	return missing_lines.has(index)


func monster() -> MonsterData:
	return monsters[looked]


func tamer_class() -> ClassData:
	return classes[maxi(class_index, 0)]
