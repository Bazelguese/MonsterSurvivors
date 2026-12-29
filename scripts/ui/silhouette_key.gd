class_name SilhouetteKey
extends Node
## Tasto di debug (F11) della partita nel canyon: spegne e riaccende le sagome di domatore,
## mostri e nemici coperti dalla mappa. Serve a misurare quanto costano: un disegno in più di
## ogni figura, che la scheda video non può scartare in anticipo dove non è coperta, perché la
## sagoma scrive da sé la sua distanza (DEPTH). Il segno che lascia la mappa resta acceso: non è
## quindi il costo intero.

## Le sagome sono state accese (vero) o spente.
signal silhouettes_toggled(shown: bool)

var _shown: bool = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_silhouettes"):
		_shown = not _shown
		silhouettes_toggled.emit(_shown)
		print("Sagome: %s" % ("accese" if _shown else "spente"))
