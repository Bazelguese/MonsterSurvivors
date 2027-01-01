class_name SquadGlimpses
extends RefCounted
## Quello che c'è da vedere delle due linee del dodicesimo gruppo: i più e i meno del geco, le bocche della stella canestro.
## Come SquadSights: lo riempie la Squadra a ogni fotogramma; chi lo disegna legge soltanto, e dagli elenchi di ciò che è
## appena successo toglie quello che ha disegnato.

## I nemici col segno: [dove, quanto è alto, segno (1 più, -1 meno), quanto gli resta (0-1), di che geco è, verso dove va
## (INF = non va da nessuna parte), se ci vola con Opposites Attract, se è un élite].
var poles: Array[Array] = []
## Chi è rimasto attaccato dopo uno scontro: [dove, dove, quanto gli resta (0-1)]. Le code a terra: [dove, quanto le resta
## (0-1), di che geco è].
var stuck_pairs: Array[Array] = []
var tails: Array[Array] = []
## La mano che userà ogni geco: chi → 1 o -1. A chi ha battuto il cinque: compagno → [geco, quanto gli resta (0-1)]. Il segno
## del domatore (0 = nessuno), e fin dove tiene lontani gli altri.
var hands: Dictionary[int, int] = {}
var fives: Dictionary[int, Array] = {}
var tamer_sign: int = 0
var tamer_room: float = 0.0
## Appena successo: uno scontro [dove, quanto largo, se è forte]; il cinque [geco, compagno]; una coda persa [geco, dove].
var clashes: Array[Array] = []
var claps: Array[Array] = []
var tail_drops: Array[Array] = []

## Le braccia che tengono qualcuno: [di che stella, quale bocca (0-2), dove sta chi tengono, quanto è alto, quanto manca
## (0-1), se è nella rete]. Le bocche di ogni stella: chi → una voce per bocca [fame (0-1, a 1 morde un compagno), quanto è
## ancora piena (0-1), se ha qualcuno, quanto manca al regalo di un élite (0-1, a 1 arriva)].
var arms: Array[Array] = []
var mouths: Dictionary[int, Array] = {}
## La rete aperta: [di che stella, da dove, verso dove, metà dell'angolo, quanto è lunga, quanto manca (0-1), quanti ne
## tiene, quanti al massimo]. Se la quarta bocca è pronta: chi → vero o falso (solo chi può averla pronta è vero).
var nets: Array[Array] = []
var fourth_ready: Dictionary[int, bool] = {}
## Appena successo: un morso [stella, bocca, dove, se è a un élite o del boccone troppo grosso]; un regalo che vola [stella,
## quale (0 vita, 1 Focus, 2 ricarica), da dove, a chi (TechniqueData.ALLY_TAMER = il domatore), quante volte vale]; il
## morso a un compagno [stella, bocca, a chi]; la quarta bocca [stella, dove, chi scappa entro].
var bites: Array[Array] = []
var gifts: Array[Array] = []
var nibbles: Array[Array] = []
var fourth_bites: Array[Array] = []
