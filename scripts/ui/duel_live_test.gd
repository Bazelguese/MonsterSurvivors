extends "res://scripts/ui/duel_hud_test.gd"
## Prova della schermata viva (docs/PIANO_INTERVENTI.md, passo N4): i bordi degli
## elementi, il ventaglio che nasce dai piedi del mostro e ci rientra, le caselle
## che scattano. Le scritte non devono muoversi, e con l'anello sta tutto fermo.
##   tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_duel_live.tscn -- --quit-at-end
## --only=edges|root|swap|cells|still: solo quel gruppo.
## --film=<cartella>: i fotogrammi di un cambio di mostro, di una mossa scelta e di
## un colpo preso (serve lo schermo: xvfb-run; --with=... come in test_duel_hud).
## Con --movie, insieme a --write-movie, gioca le stesse cose per un video.

const ELEMENTS: PackedStringArray = ["fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption"]
## Quanto sono alte al massimo le lettere di una striscia.
const STRIP_LETTERS: float = 26.0


func _ready() -> void:
	(load("res://data/config/duel.tres") as DuelConfig).interventions = false
	(load("res://data/config/duel.tres") as DuelConfig).orders = false
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
		if arg.begins_with("--film=") or arg == "--movie":
			await _film(arg.trim_prefix("--film=") if arg != "--movie" else "")
			get_tree().quit()
			return
	var groups: Dictionary[String, Callable] = {"edges": _check_edges, "root": _check_root, "swap": _check_swap, "cells": _check_cells, "still": _check_still}
	for title: String in groups:
		if only.is_empty() or only == title:
			await groups[title].call()
	print("Schermata viva: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _strip() -> DuelSquadStrip:
	return _hud.get("_parts")["squad"] as DuelSquadStrip


func _meters() -> DuelMeters:
	return _hud.get("_parts")["meters"] as DuelMeters


# --- I bordi ---

func _check_edges() -> void:
	var config: DuelHudConfig = load("res://data/config/duel_hud.tres") as DuelHudConfig
	var seen: Array[DuelEdge] = []
	for title: String in ELEMENTS:
		var type: TypeData = load("res://data/types/%s.tres" % title) as TypeData
		var edge: DuelEdge = config.edge_of(type)
		_check("%s ha il suo bordo" % type.display_name, edge != null and edge.type == type)
		seen.append(edge)
	_check("il domatore ha il suo", config.edge_of(null) != null and config.edge_of(null).type == null)
	seen.append(config.edge_of(null))
	var air: float = (config.row_size.y - STRIP_LETTERS) * 0.5 + config.row_gap
	for edge: DuelEdge in seen:
		var who: String = edge.type.display_name if edge.type != null else "domatore"
		for profile: PackedVector2Array in ([edge.side, edge.tip, edge.rim] as Array[PackedVector2Array]):
			if profile.is_empty():
				continue
			var shape: Array = DuelEdgeBrush.shape_of(profile, edge.smooth)
			_check("%s: il profilo si riempie tutto" % who, (shape[1] as PackedInt32Array).size() == ((shape[0] as PackedVector2Array).size() - 2) * 3, "%d punti, %d triangoli" % [(shape[0] as PackedVector2Array).size(), (shape[1] as PackedInt32Array).size() / 3])
			var most: float = 0.0
			for point: Vector2 in shape[0]:
				most = maxf(most, point.y)
			_check("%s: nessun dente più lungo del dovuto" % who, most <= 1.12, str(most))
		_check("%s: i denti di sopra e di sotto non toccano le scritte vicine" % who, edge.rim_depth + 7.0 * DuelEdgeBrush.RIM_LINE <= air + 1.0, "%.1f su %.1f" % [edge.rim_depth, air])
		var right: float = config.fan_room.position.x + config.card_size.x + 10.0 + edge.side_depth * DuelEdgeBrush.FAR_SIDE + 7.0
		_check("%s: la carta coi denti sta nello schermo" % who, right <= SCREEN.end.x, str(right))
		for other: DuelEdge in seen:
			_check("%s: il suo disegno è solo suo" % who, other == edge or other.side != edge.side)


# --- Da dove nasce ---

func _check_root() -> void:
	for count: int in [2, 3, 4]:
		await _open(_squad(count))
		await _go_near()
		for i: int in count:
			while _hud.state.fighter != i:
				_press(&"move_right")
			await _settle()
			var who: String = "%d mostri, sul %d" % [count, i + 1]
			var camera: Camera3D = _stage.get("_camera") as Camera3D
			var feet: Vector2 = camera.unproject_position(_stage.place_of(i))
			var tails: Array[Array] = _fan().tails()
			_check("%s: una coda sola, arrivata in fondo" % who, tails.size() == 1 and tails[0][3] == 1.0, str(tails))
			var root: Vector2 = tails[0][0]
			_check("%s: la coda parte davanti ai suoi piedi" % who, SCREEN.has_point(root) and root.x > feet.x - 1.0 and root.x < _hud.config.fan_room.position.x, "%s, piedi %s" % [root, feet])
			_check("%s: arriva alla carta" % who, _fan().row_rect(_hud.state.cursor).has_point(tails[0][1]), str(tails[0][1]))
			_check("%s: è del colore della carta" % who, tails[0][2] == _hud.state.row_color(_hud.state.cursor))
			var middle: Vector2 = camera.unproject_position(_stage.figure_of(i).middle())
			_check("%s: la coda non gli passa sul corpo" % who, root.x > middle.x, "%s, corpo %s" % [root, middle])


# --- Il ventaglio di prima rientra, quello nuovo scatta fuori ---

func _check_swap() -> void:
	await _open(_squad(3))
	await _go_near()
	_press(&"ui_cancel")
	await _settle()
	_press(&"focus_accept")
	await _settle(9)
	_check("si entra: i nomi della generale non restano sopra alle mosse", (_hud.get("_parts")["roster"] as DuelHudPart).modulate.a < 0.05, str((_hud.get("_parts")["roster"] as DuelHudPart).modulate.a))
	await _settle()
	var before: String = _hud.state.names[1]
	_press(&"move_right")
	_check("cambio di mostro: quello di prima rientra", _fan().get("_old") != null and _fan().tails().size() >= 1)
	_check("chi rientra è quello di prima", (_fan().get("_old") as DuelHudState).names[1] == before)
	await _settle(2)
	_check("chi rientra non si legge più", not _joined("fan").contains(before.replace(" ", "")), _joined("fan"))
	var asked: Array[int] = []
	_hud.action_chosen.connect(func(choice: int) -> void: asked.append(choice))
	await _settle()
	_check("dopo un attimo c'è solo quello nuovo", _fan().get("_old") == null and _fan().tails().size() == 1)
	_check("e si legge", _joined("fan").contains(_hud.state.names[1].replace(" ", "")), _joined("fan"))
	# In fretta: due cambi di fila e subito la mossa.
	_press(&"move_right")
	_press(&"move_right")
	_press(&"pick_1")
	_check("si può scegliere anche mentre si apre", asked == [0], str(asked))
	await _settle(20)
	_check("scelta la mossa, il ventaglio è rientrato", _fan().get("_old") == null and _joined("fan").is_empty() and _fan().tails().is_empty(), _joined("fan"))
	# Tutti i movimenti a zero: si gioca lo stesso.
	var quiet: DuelHudConfig = _hud.config.duplicate() as DuelHudConfig
	for title: StringName in [&"edge_motion", &"edge_rest", &"stir_seconds", &"fan_snap", &"fan_wait", &"fan_stagger", &"fan_fold_seconds", &"shake_pixels", &"shake_seconds", &"lift_seconds", &"lift_snap", &"focus_kick", &"focus_kick_seconds", &"all_out_beat", &"all_out_swell"]:
		quiet.set(title, 0.0)
	await _open(_squad(3))
	for part: DuelHudPart in (_hud.get("_parts") as Dictionary).values():
		part.config = quiet
	await _go_near()
	var clock: float = _fan().get("_clock")
	_press(&"move_right")
	await _settle()
	_check("con tutto a zero: si legge, e i bordi sono fermi", _joined("fan").contains(_hud.state.names[1].replace(" ", "")) and is_equal_approx(_fan().get("_clock"), clock), _joined("fan"))


# --- Le caselle ---

func _check_cells() -> void:
	await _open(_squad(3))
	var strip: DuelSquadStrip = _strip()
	_check("all'inizio non trema nessuno", _farthest(strip) <= _hud.config.cell_lift + 0.01)
	_check("chi è scelto è alzato, gli altri no", is_equal_approx(strip.cell_offset(0).y, -_hud.config.cell_lift) and strip.cell_offset(1) == Vector2.ZERO, "%s %s" % [strip.cell_offset(0), strip.cell_offset(1)])
	_hud.on_fighter_life_changed(1, 80.0, 90.0)
	await _settle(40)
	# Una cura non scuote.
	_hud.on_fighter_life_changed(1, 88.0, 90.0)
	await _settle(2)
	_check("chi viene curato non trema", strip.cell_offset(1) == Vector2.ZERO)
	_hud.on_fighter_life_changed(1, 40.0, 90.0)
	var most: float = 0.0
	for k: int in 12:
		await get_tree().process_frame
		most = maxf(most, strip.cell_offset(1).length())
	_check("chi è colpito trema", most > 3.0 and most <= _hud.config.shake_pixels * 1.2, str(most))
	_check("e solo lui", strip.cell_offset(2) == Vector2.ZERO)
	await _settle()
	_check("poi si ferma", strip.cell_offset(1) == Vector2.ZERO, str(strip.cell_offset(1)))
	_hud.on_tamer_hp_changed(60, 100)
	await _settle(3)
	_check("anche il domatore", strip.cell_offset(3) != Vector2.ZERO)
	# Con l'anello che si stringe sta tutto fermo.
	_hud.on_tamer_ring_started(DuelSystem.Ring.SPECIAL, 1.0, Color.RED)
	await _settle(2)
	_check("con l'anello: fermo", strip.cell_offset(3) == Vector2.ZERO or strip.cell_offset(3) == Vector2(0.0, -_hud.config.cell_lift), str(strip.cell_offset(3)))
	_hud.on_tamer_ring_ended(DuelSystem.Ring.SPECIAL, true)
	# Focus: un colpo quando si riempie, e solo allora.
	_check("Focus: nessun colpo da solo", _meters().get("_kick") == 0.0)
	_hud.on_focus_changed(60.0, 100.0)
	_hud.on_focus_changed(80.0, 100.0)
	_check("Focus: nessun colpo se non è pieno", _meters().get("_kick") == 0.0)
	_hud.on_focus_changed(100.0, 100.0)
	_check("Focus: il colpo quando si riempie", _meters().get("_kick") == 1.0)
	await _settle()
	_check("Focus: poi si ferma", _meters().get("_kick") == 0.0)
	_hud.on_focus_changed(100.0, 100.0)
	_check("Focus: già pieno, niente", _meters().get("_kick") == 0.0)
	# All-Out: batte solo quando si può lanciare.
	var beat: float = _meters().get("_beat")
	await _settle(5)
	_check("All-Out non pronto: fermo", _meters().get("_beat") == beat)
	_hud.on_all_out_changed(100.0, 100.0)
	await _settle(5)
	_check("All-Out pronto: batte", (_meters().get("_beat") as float) > beat)
	_hud.on_turn_changed(DuelSystem.Side.BOSS, 1)
	await _settle(2)
	beat = _meters().get("_beat")
	await _settle(5)
	_check("All-Out nel turno del boss: fermo", _meters().get("_beat") == beat)


func _farthest(strip: DuelSquadStrip) -> float:
	var out: float = 0.0
	for i: int in 4:
		out = maxf(out, strip.cell_offset(i).length())
	return out


# --- I bordi si muovono, le scritte no ---

func _check_still() -> void:
	for near: bool in [false, true]:
		await _open(_squad(4))
		if near:
			await _go_near()
		await _settle()
		var part: String = "fan" if near else "roster"
		var who: String = "da vicino" if near else "nella generale"
		var one: DuelHudPart = _hud.get("_parts")[part] as DuelHudPart
		var clock: float = one.get("_clock")
		var texts: String = _places(part)
		for k: int in 5:
			await _settle(9)
			_check("%s: le scritte restano dove sono" % who, _places(part) == texts, _places(part))
		_check("%s: i bordi si muovono" % who, (one.get("_clock") as float) > clock)


func _places(part: String) -> String:
	var out: PackedStringArray = PackedStringArray()
	for line: Dictionary in _hud.shown_texts(part):
		out.append("%s %s" % [line["text"], (line["rect"] as Rect2).position.round()])
	return " | ".join(out)


# --- Da guardare ---

func _film(folder: String) -> void:
	RenderingServer.render_loop_enabled = false
	await _open(_squad(3))
	_duel.set_process(true)
	RenderingServer.render_loop_enabled = true
	print("TAGLIO %d" % Engine.get_process_frames())
	var steps: Array = [[&"", 14, "generale"], [&"focus_accept", 26, "entra"], [&"move_down", 12, "voce"], [&"move_right", 26, "cambia"], [&"move_right", 26, "ancora"], [&"ui_cancel", 14, "indietro"], [&"move_right", 12, "scelto"], [&"hit", 16, "colpito"], [&"full", 24, "pieno"]]
	for step: Array in steps:
		match step[0]:
			&"":
				pass
			&"hit":
				_hud.on_fighter_life_changed(1, 30.0, 98.0)
				_hud.on_focus_changed(70.0, 100.0)
			&"full":
				_hud.on_focus_changed(100.0, 100.0)
				_hud.on_all_out_changed(100.0, 100.0)
			_:
				_press(step[0])
		# In un video ogni passo resta più a lungo, per farlo guardare.
		for k: int in (step[1] as int) * (1 if not folder.is_empty() else 2):
			await RenderingServer.frame_post_draw
			if not folder.is_empty() and (k < 12 or k % 6 == 0):
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [folder, step[2], k])
			await get_tree().process_frame
	print("FINE %d" % Engine.get_process_frames())
