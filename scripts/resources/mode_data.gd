class_name ModeData
extends Resource
## Una modalità che si apre dal titolo (TitleScreen).

@export var title: String = ""
## Cosa ci si fa, in una frase o due.
@export_multiline var note: String = ""
@export_file("*.tscn") var scene: String = ""
## Il tasto che la apre senza passare dall'elenco: l'azione e la lettera da scrivere.
@export var action: StringName = &""
@export var key: String = ""
## È ancora in prova: si scrive accanto al nome.
@export var is_trial: bool = false
