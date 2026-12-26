class_name ElementSounds
extends Resource
## I suoni di un elemento: l'attacco base dei mostri di quell'elemento e le
## sue tecniche. Un file per elemento in data/sounds/elements/; l'elenco sta
## in data/config/sounds.tres.

@export var element: TypeData
## Ogni attacco base di questo elemento (suona spesso: corto e leggero).
@export var attack: SoundData
## Ogni tecnica lanciata di questo elemento.
@export var technique: SoundData
