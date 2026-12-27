class_name MenuRow
extends RefCounted
## Una striscia di un menu: cosa c'è scritto, il valore (vuoto = non c'è) e quanta è tinta.

var id: StringName = &""
var text: String = ""
var value: String = ""
var share: float = 1.0


static func of(new_id: StringName, new_text: String, new_value: String = "", new_share: float = 1.0) -> MenuRow:
	var row: MenuRow = MenuRow.new()
	row.id = new_id
	row.text = new_text
	row.value = new_value
	row.share = new_share
	return row
