class_name GateTestConfig
extends Resource
## Impostazioni del test del gate della fase 0.
## I valori veri sono in data/config/gate_test.tres.

## Nemici che devono essere a schermo durante la misura.
@export var target_on_screen: int = 0
## Fps da tenere per superare il gate.
@export var target_fps: float = 0.0
## Quota di tolleranza sugli fps (0.02 = 2%): serve quando lo schermo
## blocca il gioco esattamente alla sua frequenza.
@export_range(0.0, 0.2, 0.01) var fps_tolerance: float = 0.0
## Nemici in più tenuti in campo come riserva, per rimpiazzare quelli sconfitti.
@export var reserve: int = 0
## Per quanti secondi i nemici a schermo devono restare sopra il bersaglio
## prima che parta la misura.
@export var settle_seconds: float = 0.0
## Durata della misura, in secondi.
@export var measure_seconds: float = 0.0
