class_name ZonesGaitData
extends Resource
## Come corre in sella un mostro di questo elemento (docs/PIANO_STRADA.md, sezione 4). I file
## sono in data/zones_spike/gait_*.tres, scritti da GAITS di tools/moor_data.py. Vale a slancio
## pieno e senza premere niente (MASK vale appena si sale).

## FLAMES: scia di fiamme. SOAK: chi è travolto resta col segno dell'elemento. PLOW: travolge più
## largo. BLOOM: i fiori danno di più. SWIFT: slancio pieno prima. SPARKS: scosse ai lati.
## RAM: butta a terra anche gli élite. MASK: pattuglie e colonne non lo riconoscono.
enum Kind { FLAMES, SOAK, PLOW, BLOOM, SWIFT, SPARKS, RAM, MASK }

@export var kind: Kind = Kind.FLAMES
@export var element: TypeData
@export var display_name: String = ""
## Cosa fa, in una frase corta.
@export var hint: String = ""
## Quante volte: la larghezza (PLOW), il Focus dei fiori (BLOOM).
@export var factor: float = 1.0
## Danno di ogni colpo (FLAMES, SPARKS), quanto è larga la scia o quanto arrivano le scosse.
@export var damage: float = 0.0
@export var reach: float = 0.0
## Ogni quanto colpisce, in secondi di gioco.
@export var every: float = 0.0
## Quanto dura: la scia, lo slancio che si riempie (SWIFT), per quanto lo stesso élite non
## ricade (RAM), per quanto lo riconoscono dopo che ha travolto (MASK).
@export var seconds: float = 0.0
@export var sheet: VfxSheet
