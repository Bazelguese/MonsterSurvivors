class_name EliteReturnConfig
extends Resource
## L'élite battuto torna piccolo (EliteReturn e l'orda): tempi, colori e suoni. I valori veri sono in
## data/config/elite_return.tres. I secondi sono di gioco.

@export_group("Tempi")
## In quale parte del primo tempo il viola se ne va (poi il disegno si schiarisce), e quanto si schiarisce.
@export_range(0.1, 1.0, 0.01) var shed_share: float = 0.8
@export_range(0.0, 1.0, 0.01) var shed_glow: float = 0.6
## Il viola si stacca (da quando è caduto); poi la sagoma scende di stadio e si rimette in piedi.
@export var shed_seconds: float = 0.65
@export var change_seconds: float = 0.75
## Quando la sagoma scende di uno stadio, in parti del suo tempo: se è uno solo, e se sono due.
@export var one_step: float = 0.45
@export var two_steps: Vector2 = Vector2(0.26, 0.62)
## In quanti secondi tornano i colori.
@export var wake_seconds: float = 0.35

@export_group("Dopo")
## Il domatore più vicino di così (unità) lo fa stare dritto; più lontano, è stanco.
@export var near: float = 3.0
## Chi non è preso: dopo il saluto scappa a questa velocità, per tanti secondi, e svanisce negli ultimi.
@export var flee_speed: float = 6.5
@export var flee_seconds: float = 2.4
## Chi va in riserva: corre dal domatore a questa velocità, al massimo per tanti secondi.
@export var join_speed: float = 8.0
@export var join_seconds: float = 2.5
@export var fade_seconds: float = 0.45
## Quanto salta quando esulta, in altezze sue.
@export var jump: float = 0.22

@export_group("Aspetto")
## La sagoma (dall'alto ai piedi).
@export var cream: Color = Color(0.9, 0.86, 0.76)
@export var gold: Color = Color(0.86, 0.66, 0.4)
## I brandelli di corruzione: quanti, il colore e l'orlo.
@export var shred_count: int = 46
@export var shred_color: Color = Color(0.16, 0.07, 0.25)
@export var shred_edge: Color = Color(0.55, 0.33, 0.78)

@export_group("Suoni")
@export var shed_sound: SoundData
## Una nota per stadio che scende, e l'ultima quando apre gli occhi.
@export var notes: Array[SoundData] = []
@export var wake_sound: SoundData


## Quando cambiano le sagome, in parti del tempo, per scendere di tanti stadi.
func beats(steps: int) -> PackedFloat32Array:
	match steps:
		0:
			return PackedFloat32Array()
		1:
			return PackedFloat32Array([one_step])
	return PackedFloat32Array([two_steps.x, two_steps.y])
