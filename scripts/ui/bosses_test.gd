extends Node
## Prova dei boss (docs/PIANO_BOSS_SORTEGGIO.md, passo S1): scenes/tests/test_bosses.tscn.
## Ogni file di data/bosses/ è completo (occhi segnati, attacchi e disegni che il gioco ha,
## speciale, mossa della linea, tana), e nel duello di prova Tab li fa girare tutti.
## Opzioni (dopo --): --shots=<cartella> fotografa ognuno (con uno schermo), --quit-at-end.
## L'ultima riga dice "Boss: tutto come previsto (N controlli)." o quanti sono sbagliati.

const FOLDER: String = "res://data/bosses/"
const DUEL: String = "res://scenes/tests/test_boss_duel.tscn"
const EFFECTS: AttackEffectsConfig = preload("res://data/config/attack_effects.tres")
const CORRUPTION: CorruptionConfig = preload("res://data/config/corruption.tres")
const CHART: TypeChart = preload("res://data/types/chart.tres")
## Un occhio acceso, nella maschera: di sicuro più di così.
const LIT: int = 200
const FRAMES: int = 150

var _checks: int = 0
var _wrong: int = 0
var _shots: String = ""


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	var names: Dictionary[String, bool] = {}
	for file: String in DirAccess.get_files_at(FOLDER):
		if file.trim_suffix(".remap").ends_with(".tres"):
			var boss: BossData = load(FOLDER + file.trim_suffix(".remap"))
			_check_data(boss)
			names[boss.display_name] = true
	_check("hanno tutti un nome diverso", names.size() >= 4, str(names.keys()))
	await _check_tab(names)
	print("Boss: %s (%d controlli)." % ["tutto come previsto" if _wrong == 0 else "%d ERRORI" % _wrong, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(1 if _wrong > 0 else 0)


func _check_data(boss: BossData) -> void:
	var who: String = boss.display_name
	var sprite: Texture2D = boss.monster.sprite_at(boss.stage - 1)
	_check("%s: ha un disegno" % who, sprite != null)
	_check("%s: ha gli occhi segnati, sempre rossi" % who, Array(CORRUPTION.eye_mask(sprite).get_data()).any(func(v: int) -> bool: return v >= LIT))
	_check("%s: due elementi, vita, Squilibrio, altezza" % who, boss.types.size() == 2 and boss.max_hp > 0.0 and boss.stagger_hits > 0 and boss.sprite_size > 0.0)
	_check("%s: qualcosa lo mette a terra" % who, _weaknesses(boss) > 0)
	_check("%s: almeno quattro attacchi" % who, boss.attacks.size() >= 4)
	for attack: BossAttackData in boss.attacks:
		_check("%s, %s: elemento, danno, colpi" % [who, attack.display_name], attack.type != null and attack.damage_per_hit > 0.0 and not attack.hit_delays.is_empty() and attack.ring_seconds > 0.0)
		_check("%s, %s: è di un suo elemento, o del corpo" % [who, attack.display_name], boss.types.has(attack.type) or attack.physical)
		_check("%s, %s: il suo disegno c'è nel gioco" % [who, attack.display_name], attack.hit_sheet == null or EFFECTS.library.has(attack.hit_sheet))
	_check("%s: l'attacco speciale, col suo disegno" % who, boss.special != null and boss.special.tamer_life_share > 0.0 and EFFECTS.library.has(boss.special.hit_sheet))
	_check("%s: la mossa della linea è di un suo elemento" % who, boss.line_move != null and boss.types.has(boss.line_move.type))
	_check("%s: nella tana si sa cosa resta piantato" % who, boss.lair_part().begins_with("la ") or boss.lair_part().begins_with("l'"), boss.lair_part())


func _weaknesses(boss: BossData) -> int:
	var found: int = 0
	for file: String in DirAccess.get_files_at("res://data/types/"):
		var type: TypeData = load("res://data/types/" + file.trim_suffix(".remap")) as TypeData
		if type != null and CHART.hits_weakness(type, boss.types):
			found += 1
	return found


# Tab nel duello di prova: un boss alla volta, per secondo chi ha il corpo in 3D, e dopo l'ultimo si ricomincia.
func _check_tab(names: Dictionary[String, bool]) -> void:
	get_tree().root.add_child.call_deferred((load(DUEL) as PackedScene).instantiate())
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = get_tree().root.get_child(-1)
	var seen: PackedStringArray = PackedStringArray()
	for k: int in names.size() + 2:
		# Con uno schermo si disegna solo il fotogramma della foto.
		RenderingServer.render_loop_enabled = false
		for n: int in FRAMES if not _shots.is_empty() else 10:
			await get_tree().process_frame
		if not _shots.is_empty():
			# Salta l'entrata: nella foto c'è la scelta, con tutta la schermata.
			for down: bool in [true, false]:
				var skip: InputEventAction = InputEventAction.new()
				skip.action = &"focus_accept"
				skip.pressed = down
				Input.parse_input_event(skip)
			for n: int in FRAMES:
				await get_tree().process_frame
		var boss: BossData = get_tree().current_scene.get("_boss")
		seen.append(boss.title())
		if not _shots.is_empty():
			RenderingServer.force_draw()
			get_viewport().get_texture().get_image().save_png("%s/boss_%d.png" % [_shots, k])
		var tab: InputEventKey = InputEventKey.new()
		tab.physical_keycode = KEY_TAB
		tab.keycode = KEY_TAB
		tab.pressed = true
		Input.parse_input_event(tab)
		await get_tree().process_frame
		await get_tree().process_frame
	_check("Tab li fa vedere tutti e poi ricomincia", names.keys().all(func(who: String) -> bool: return seen.has(who)) and seen[1] == (load("res://data/bosses/rampasso.tres") as BossData).body.display_name and seen[0] == seen[-1], str(seen))


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_wrong += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, " — " + detail if not detail.is_empty() else ""])
