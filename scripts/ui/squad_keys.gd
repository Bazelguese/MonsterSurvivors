class_name SquadKeys
extends RefCounted
## Per le prove e le partite automatiche: sceglie la squadra nella prima schermata (SquadSelect). Un elenco di tasti
## come si leggeva prima dello schedario, per esempio Z, 1, 2, 3, Invio: le lettere sono la classe, i numeri i primi
## mostri del roster (1 = il primo; chi era rimasto dall'ultima volta se ne va), Invio = parti. I mostri li prende da sé, perché nello schedario non hanno un
## tasto; le lettere e Invio sono tasti veri. I tasti dello schedario li prova test_squad_screen.

const MOST_ENTERS: int = 4


static func play(asker: Node, keys: Array) -> void:
	var tree: SceneTree = asker.get_tree()
	var select: SquadSelect = tree.root.find_children("*", "SquadSelect", true, false)[0] as SquadSelect
	var goes: bool = false
	if keys.any(func(code: int) -> bool: return code >= KEY_1 and code <= KEY_8):
		select._order.clear()
	for code: Variant in keys:
		if code >= KEY_1 and code <= KEY_8:
			select.take(code - KEY_1)
			await tree.process_frame
		elif code == KEY_ENTER:
			goes = true
		else:
			await tap(tree, code)
	for n: int in MOST_ENTERS if goes else 0:
		# La scena può cambiare, o la schermata chiudersi, al primo Invio buono.
		if not is_instance_valid(select) or not select._open:
			return
		await tap(tree, KEY_ENTER)


static func tap(tree: SceneTree, code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await tree.process_frame
		await tree.process_frame
