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
