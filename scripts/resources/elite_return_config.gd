class_name EliteReturnConfig
extends Resource
## L'élite battuto torna piccolo (EliteReturn e l'orda): tempi, colori e suoni. I valori veri sono in
## data/config/elite_return.tres. I secondi sono di gioco.

@export_group("Tempi")
## Resta a terra fermo un attimo; poi si strizza a battiti, scende di stadio e si rimette in piedi.
@export var hold_seconds: float = 0.12
@export var change_seconds: float = 1.35
## Quando batte, in parti di quel tempo: se scende di uno stadio (o di nessuno), e se scende di due.
@export var one_step: float = 0.42
@export var two_steps: Vector2 = Vector2(0.27, 0.68)
## Un battito: in quanti secondi si strizza, in quanti si riapre, e quanto trema dopo.
@export var squeeze_seconds: float = 0.2
@export var open_seconds: float = 0.13
@export var ring_seconds: float = 0.3
## Col patto: in quanti secondi il viola si stacca, e dopo quanti esulta.
@export var clean_seconds: float = 0.6
@export var joy_after: float = 0.4

@export_group("Dopo")
## Il domatore più vicino di così (unità) lo mette in guardia; più lontano, è stanco.
@export var near: float = 3.0
## Chi non è preso scappa a questa velocità, per tanti secondi, e svanisce negli ultimi.
@export var flee_speed: float = 6.5
@export var flee_seconds: float = 2.4
## Chi va in riserva: corre dal domatore a questa velocità, al massimo per tanti secondi.
@export var join_speed: float = 8.0
@export var join_seconds: float = 2.5
@export var fade_seconds: float = 0.45
## Quanto salta quando esulta, in altezze sue.
@export var jump: float = 0.22

@export_group("Aspetto")
## Quanto si strizza al massimo (1 = fino al cuore), quanto si gonfia prima, quanto trema (in altezze sue).
@export var crush: float = 0.85
@export var swell: float = 0.16
@export var shake: float = 0.025
## Il fumo di ogni battito: quante nuvole, il colore, la parte in luce e l'orlo.
@export var smoke_count: int = 30
@export var smoke_color: Color = Color(0.12, 0.05, 0.2)
@export var smoke_light: Color = Color(0.36, 0.2, 0.52)
@export var smoke_edge: Color = Color(0.62, 0.4, 0.86)
## I brandelli di corruzione che si staccano col patto: quanti, il colore e l'orlo.
@export var shred_count: int = 22
@export var shred_color: Color = Color(0.16, 0.07, 0.25)
@export var shred_edge: Color = Color(0.55, 0.33, 0.78)

@export_group("Suoni")
## Uno per battito, e il verso del piccolo quando si rimette in piedi.
@export var beat_sounds: Array[SoundData] = []
@export var growl_sound: SoundData
## Col patto: il viola che si stacca, e il piccolo che esulta.
@export var shed_sound: SoundData
@export var joy_sound: SoundData


## Quando batte, in secondi, per scendere di tanti stadi. Batte sempre almeno una volta.
func beats(steps: int) -> PackedFloat32Array:
	if steps < 2:
		return PackedFloat32Array([one_step * change_seconds])
	return PackedFloat32Array([two_steps.x * change_seconds, two_steps.y * change_seconds])
