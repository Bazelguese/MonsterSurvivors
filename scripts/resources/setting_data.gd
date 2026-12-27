class_name SettingData
extends Resource
## Una voce delle opzioni: un numero fra due limiti, o una scelta fra parole.
## Sono elencate in data/config/settings.tres (SettingsConfig).

## Il nome con cui si salva e con cui gli altri la chiedono: non si traduce.
@export var id: StringName = &""
@export var display_name: String = ""
@export var lowest: int = 0
@export var highest: int = 10
## Il valore di partenza: con tutte le voci qui, il gioco è come lo ha tarato Davide.
@export var start: int = 0
## Una parola per valore, da lowest in su. Vuoto = si legge il numero.
@export var words: PackedStringArray = PackedStringArray()
## Una riga che la spiega, e quella che si legge quando non si può cambiare.
@export var note: String = ""
@export var locked_note: String = ""


func value_text(value: int) -> String:
	return str(value) if words.is_empty() else words[clampi(value - lowest, 0, words.size() - 1)]


## Quanta stoffa è tinta: una scelta fra parole è tinta tutta.
func share(value: int) -> float:
	return 1.0 if not words.is_empty() or highest <= 0 else float(value) / highest
