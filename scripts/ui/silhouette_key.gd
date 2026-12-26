class_name SilhouetteKey
extends Node
## Tasto di debug (F11) della partita nel canyon: spegne e riaccende le sagome di domatore e
## mostri coperti dalla mappa. Serve a misurare quanto costano: la copia della profondità che
## chiedono alla scheda video c'è finché un alleato ha la sagoma addosso, coperto o no.

## Le sagome sono state accese (vero) o spente.
signal silhouettes_toggled(shown: bool)

var _shown: bool = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_silhouettes"):
		_shown = not _shown
		silhouettes_toggled.emit(_shown)
		print("Sagome: %s" % ("accese" if _shown else "spente"))
