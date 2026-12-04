class_name SfxEntry
extends Resource
## Un suono del gioco: uno o più file (se sono più di uno se ne sceglie uno a
## caso ogni volta), il volume e quanto varia l'altezza da una volta all'altra.

@export var streams: Array[AudioStream] = []
@export_range(-40.0, 12.0, 0.5) var volume_db: float = 0.0
## Variazione casuale dell'altezza (0.1 = fino al 10% più acuto o più grave).
@export_range(0.0, 0.5, 0.01) var pitch_random: float = 0.0
