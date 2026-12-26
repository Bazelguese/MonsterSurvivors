class_name TreeData
extends Resource
## Un albero generico (PROVA, fuori dal gioco): il modello, i punti dove può crescere un frutto e di
## quali tipi può darne. Quale frutto e in quali punti lo decide il caso. I file in data/trees/ li
## scrive tools/tree_model.py dalle ricette di tools/tree_generic.py: si cambiano lì.

@export var display_name: String = ""
@export var model: PackedScene
@export var cloth: Texture2D
## Da dove pende un frutto: dove il suo picciolo tocca il ramo, rispetto al piede dell'albero.
@export var spots: PackedVector3Array = PackedVector3Array()
## I tipi di frutto che può dare: gli altri mai.
@export var types: Array[TypeData] = []
## Quanti frutti insieme, dal meno al più.
@export var fruits_least: int = 3
@export var fruits_most: int = 5
