class_name SpatialGrid
extends RefCounted
## Griglia spaziale: divide un rettangolo del campo in celle quadrate e ricorda chi sta in
## ogni cella. Così per trovare i vicini di un nemico si guardano solo le celle
## accanto, non tutta l'orda. Sostituisce la fisica di Godot.
##
## Ogni cella tiene il primo elemento (head); ogni elemento indica il successivo
## nella stessa cella (next). -1 vuol dire "nessuno".
## Chi sta fuori dal rettangolo finisce nella cella di bordo più vicina.

var cols: int = 0
var rows: int = 0
var head: PackedInt32Array = PackedInt32Array()
var next: PackedInt32Array = PackedInt32Array()

var _inv_cell_size: float = 1.0
var _offset_x: float = 0.0
var _offset_y: float = 0.0


func _init(area: Rect2, cell_size: float, capacity: int) -> void:
	_inv_cell_size = 1.0 / cell_size
	# Una cella di bordo in più per lato: i vicini esistono sempre.
	cols = ceili(area.size.x / cell_size) + 2
	rows = ceili(area.size.y / cell_size) + 2
	_offset_x = cell_size - area.position.x
	_offset_y = cell_size - area.position.y
	head.resize(cols * rows)
	next.resize(capacity)
	clear()


func clear() -> void:
	head.fill(-1)


## La cella che contiene il punto p (x = X del mondo, y = Z del mondo).
func cell_of(p: Vector2) -> int:
	var cx: int = clampi(int((p.x + _offset_x) * _inv_cell_size), 1, cols - 2)
	var cy: int = clampi(int((p.y + _offset_y) * _inv_cell_size), 1, rows - 2)
	return cy * cols + cx
