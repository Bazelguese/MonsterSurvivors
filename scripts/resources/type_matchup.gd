class_name TypeMatchup
extends Resource
## Una riga della tabella degli elementi: a quali elementi è debole questo.

@export var element: TypeData
## Gli elementi che colpiscono la sua debolezza.
@export var weak_to: Array[TypeData] = []
