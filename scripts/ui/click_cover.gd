class_name ClickCover
extends RefCounted
## Per le prove: chi si mangerebbe un clic in quel punto dello schermo. Giocando, nel Focus il clic che
## conferma la mira arriva al gioco solo se nessun pezzo dell'interfaccia se lo prende: una schermata che
## si chiude e lascia un foglio vuoto ma acceso (mouse_filter di norma = STOP) blocca tutte le mosse da
## mirare, senza che si veda niente. Torna i nomi, vuoto = il clic passa.


static func over(root: Node, at: Vector2) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	_walk(root, at, names, root)
	return names


static func _walk(node: Node, at: Vector2, names: PackedStringArray, root: Node) -> void:
	# Un altro schermo (le immagini dei menu) non riceve i clic di questo.
	if node is SubViewport:
		return
	if node is CanvasLayer and not (node as CanvasLayer).visible:
		return
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	var piece: Control = node as Control
	if piece != null and piece.mouse_filter == Control.MOUSE_FILTER_STOP and piece.get_global_rect().has_point(at):
		names.append(str(root.get_path_to(piece)))
	for child: Node in node.get_children():
		_walk(child, at, names, root)
