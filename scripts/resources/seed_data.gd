class_name SeedData
extends Resource
## I semi della criniera del leone (docs/nuovo_sistema/gli_altri_mostri.md): quanto fanno quando
## germogliano, quanto resta il dente di leone e quanti semi soffia. Sta nel campo seeds di
## GaugeData; le regole le fa HordeSeeds.

## Ogni mossa di questo elemento ne lascia uno su ogni nemico che prende.
@export var sowing_element: TypeData
## Il germoglio: dopo quanti secondi, di che elemento è, quanto ferisce.
@export var sprout_seconds: float = 4.0
@export var sprout_element: TypeData
@export var sprout_damage: float = 5.0
## Il dente di leone: quanti secondi resta, quanti semi soffia alla fine e fin dove, quanti ne
## possono stare sul campo.
@export var flower_seconds: float = 8.0
@export var blow_count: int = 2
@export var blow_radius: float = 4.5
@export var flowers_max: int = 20
@export var flower_size: float = 0.45
@export var flower_sheet: VfxSheet
## Il soffio quando i semi partono.
@export var blow_sheet: VfxSheet
