class_name TypeData
extends Resource
## Un tipo elementale. Nella fase 0 serve solo per nome e colore:
## debolezze e regole dei tipi arrivano nella fase 1.

@export var display_name: String = ""
@export var color: Color = Color.WHITE
## Per quanti secondi di gioco ogni colpo di questo tipo lascia il nemico
## bagnato (Acqua: 4; 0 = non bagna).
@export var wet_seconds: float = 0.0
