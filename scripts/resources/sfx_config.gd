class_name SfxConfig
extends Resource
## I suoni del Focus e della raffica (chiesti da Davide il 2026-12-04 per il
## pathos della scena). Ogni voce dice quali file suonare; vuota = silenzio.
## Due serie già pronte: data/config/sfx.tres (suoni scaricati CC0 dove ci
## sono, quelli del forno per il resto) e data/config/sfx_baked.tres (solo
## quelli del forno, tools/sfx_bake.py). Si sceglie nel nodo AudioSystem.

## Volume di tutti i suoni insieme.
@export_range(-40.0, 12.0, 0.5) var master_db: float = 0.0

@export_group("Focus")
@export var focus_open: SfxEntry
@export var focus_close: SfxEntry

@export_group("Menu del Focus")
@export var menu_move: SfxEntry
@export var menu_switch: SfxEntry
@export var menu_select: SfxEntry
@export var menu_back: SfxEntry
@export var queue_confirm: SfxEntry

@export_group("Raffica")
@export var announce: SfxEntry
@export var cut_in: SfxEntry
@export var impact: SfxEntry
@export var knockdown: SfxEntry
@export var reaction: SfxEntry
@export var finale: SfxEntry
## Per quanti secondi dopo un colpo della raffica suonano "a terra" e
## "reazione" (fuori dalla raffica i colpi di base non suonano).
@export_range(0.05, 2.0, 0.01) var burst_window: float = 0.4
