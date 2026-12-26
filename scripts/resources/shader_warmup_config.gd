class_name ShaderWarmupConfig
extends Resource
## Gli shader da preparare prima che la partita cominci (sistema ShaderWarmup). La scheda
## video compila uno shader la prima volta che lo disegna, e in partita quell'attesa si vede
## come uno scatto. I valori veri sono in data/config/shader_warmup.tres.
## Uno shader nuovo della partita va aggiunto qui (lo controlla test_shader_warmup).

## Gli shader del gioco, in scena o sullo schermo.
@export var shaders: Array[Shader] = []
## I materiali semplici fatti nel codice: uno per ogni combinazione usata.
@export var materials: Array[Material] = []
## Quanti se ne preparano per fotogramma, e per quanti fotogrammi restano disegnati.
@export var per_frame: int = 1
@export var frames_shown: int = 3
## Il puntino con cui si disegnano: quanto è grande e quanto sta davanti alla camera, in unità.
@export var dot_size: float = 0.002
@export var dot_distance: float = 1.0
