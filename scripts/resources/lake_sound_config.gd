class_name LakeSoundConfig
extends Resource
## Musica e suoni del lago delle domande (LakeSound): quale suono per ogni momento, con che note e quando
## (data/config/lake_sounds.tres). Il letto di musica e le note di ogni domanda stanno nella sua
## inquadratura (LakeShot, "Il suono"). I file li fa tools/lake_bake.py. Le note sono numeri MIDI (62 = Re).

@export_group("Il lago")
## Il vento basso e quello che sibila: quanto si sentono lo dice il vento della scena.
@export var wind_low: SoundData
@export var wind_high: SoundData
## Una goccia ogni tanto (secondi, da - a). Senza vento tacciono anche loro.
@export var drop: SoundData
@export var drop_every: Vector2 = Vector2(2.4, 5.6)
@export var opening: SoundData
## Quando il mondo si capovolge, e quando il temporale lampeggia (dopo quanto arriva il tuono).
@export var turning: SoundData
@export var thunder: SoundData
@export var thunder_after: float = 0.7
## In quanto un letto di musica arriva, e in quanto se ne va.
@export var bed_in: float = 3.0
@export var bed_out: float = 2.2
## Usciti dal lago.
@export var close_seconds: float = 1.6

@export_group("L'arpa")
## La stessa arpa, bassa e alta: il gioco le intona. Da quale nota si usa quella alta.
@export var harp: SoundData
@export var harp_note: int = 62
@export var harp_high: SoundData
@export var harp_high_note: int = 74
@export var harp_high_from: int = 71
@export var harp_gap: float = 0.55
## Quanto più piano quando si scorre fra le risposte.
@export var look_db: float = -7.0
## Una nota per ogni risposta che si guarda.
@export var look_notes: PackedInt32Array = PackedInt32Array([62, 65, 69, 74])
## Quando risponde: il cerchio che parte dai suoi piedi.
@export var reply: SoundData

@export_group("Le sciarpe")
## Una nota per sciarpa: quando si srotola e quando la si guarda.
@export var scarf_notes: PackedInt32Array = PackedInt32Array([62, 65, 69, 70, 74, 77, 81, 86])
## Srotolandosi suonano tutte in fila: quanto più piano.
@export var scarf_db: float = -4.5
@export var violin: SoundData
@export var cloth: SoundData
@export var swish: SoundData
## Quando gli passa davanti: quota del tempo fra l'arrivo e la fine dei giri.
@export var swish_at: PackedFloat32Array = PackedFloat32Array([0.05, 0.38, 0.72])
@export var tug: SoundData

@export_group("Chi non ama nessuno")
@export var moon_out: SoundData
@export var moon_out_after: float = 0.9
@export var violin_alone: SoundData
## Le sole due note mentre scende la nera.
@export var alone_notes: PackedInt32Array = PackedInt32Array([50, 57])
## La sua musica è più piano e l'arpa più bassa (semitoni).
@export var alone_bed_db: float = -5.0
@export var alone_shift: int = -12

@export_group("La paura")
## Il cuore: ogni quanto batte appena arriva la luna rossa, e quando si aspetta ancora.
@export var heart: SoundData
@export var heart_every: Vector2 = Vector2(1.25, 0.52)
@export var heart_seconds: float = 20.0
## Il secondo colpo: dopo quanto, quanto più acuto e quanto più piano.
@export var heart_second: Vector3 = Vector3(0.24, 1.15, -4.0)

@export_group("Il riflesso e i mostri")
@export var lost: SoundData
@export var step: SoundData
## Una nota quando ognuno è arrivato, e quando lo si guarda.
@export var monster_notes: PackedInt32Array = PackedInt32Array([62, 69, 74])
@export var monster_look_notes: PackedInt32Array = PackedInt32Array([69, 74, 78])
@export var ending: SoundData
