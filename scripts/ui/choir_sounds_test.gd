extends "res://scripts/ui/duel_boss_attacks_test.gd"
## Prova delle voci del Coro (ChoirSound, tools/choir_bake.py): ogni suono parte nel suo movimento al suo
## secondo e una volta sola, dove deve tacere tace, e nel duello e nella tana suona i suoi al posto di quelli di tutti.
##   tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_choir_sounds.tscn -- --boss=coro --quit-at-end
## --only=moves|blows|quiet|start|others|duel. Con --boss-torn il duello comincia già col volto grande.

const FIGHTER: PackedScene = preload("res://scenes/duel_choir_body.tscn")
const NUMBERS: ChoirSoundConfig = preload("res://data/config/choir_sounds.tres")
const BODY: BossBodyData = preload("res://data/bosses/bodies/coro.tres")
const STEP: float = 1.0 / 60.0

## Quello che ha chiesto: che suono, a che secondo del movimento.
var _said: Array[Dictionary] = []
var _levels: Dictionary[SoundData, float] = {}


func _ready() -> void:
	CONFIG.set(&"interventions", true)
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	_config = DuelStage.DEFAULT_CONFIG
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	var groups: Dictionary[String, Callable] = {"moves": _check_moves, "blows": _check_blows, "quiet": _check_quiet, "start": _check_start, "others": _check_others, "duel": _check_duel}
	for title: String in groups:
		if only.is_empty() or only == title:
			await groups[title].call()
	OS.remove_logger(errors)
	_check("nessun errore in tutta la prova", errors.count == 0, errors.told())
	print("Le voci del Coro: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


# Il corpo da solo, mosso a mano.
func _alone(form: int) -> ChoirFighter:
	var him: ChoirFighter = FIGHTER.instantiate() as ChoirFighter
	add_child(him)
	him.set_process(false)
	him.wear_body(form)
	_said.clear()
	_levels.clear()
	him.sound_wanted.connect(func(sound: SoundData, pitch: float, quieter: float, from: float) -> void: _said.append({"from": from, "left": him.get("_choir").next_hit_in(), "sound": sound, "at": _choir(him).position_in_movement(), "move": _choir(him).current_movement(), "pitch": pitch, "quieter": quieter}))
	him.sound_held.connect(func(sound: SoundData, level: float) -> void: _levels[sound] = level)
	return him


func _choir(him: ChoirFighter) -> ChoirModel:
	return him.get("_choir") as ChoirModel


func _go_on(him: ChoirFighter, seconds: float) -> void:
	for k: int in ceili(seconds / STEP):
		him.advance(STEP)
		him.breathe(STEP, true)


func _check_moves() -> void:
	var known: PackedStringArray = PackedStringArray()
	for move: ChoirMove in (load("res://data/config/choir_moves.tres") as ChoirMovesData).moves:
		known.append(String(move.id))
	for name_: StringName in NUMBERS.murmurs:
		_check("il borbottio di %s: il movimento c'è" % name_, known.has(String(name_)) or known.has(String(name_) + ChoirModel.OF_FACE))
	for form: int in 2:
		for cue: ChoirCue in NUMBERS.cues:
			var own: bool = String(cue.movement).ends_with(ChoirModel.OF_FACE)
			var plain: StringName = StringName(String(cue.movement).trim_suffix(ChoirModel.OF_FACE))
			if own and form == 0 or not own and form == 1 and (cue.movement == &"split" or NUMBERS.cues.any(func(other: ChoirCue) -> bool: return other.movement == StringName(String(plain) + ChoirModel.OF_FACE))):
				continue
			if not known.has(String(cue.movement)):
				_check("%s: il movimento c'è" % cue.movement, false)
				continue
			var him: ChoirFighter = _alone(form)
			if cue.movement == &"split":
				him.split()
			else:
				_choir(him).play(plain)
			_go_on(him, cue.at + 0.6)
			var times: PackedFloat32Array = PackedFloat32Array()
			for said: Dictionary in _said:
				if said["sound"] == cue.sound and absf(float(said["at"]) - cue.at) < 0.08:
					times.append(said["at"])
			_check("%s, %s a %.2f: una volta, al suo momento" % ["volto" if form == 1 else "corpo", String(cue.movement), cue.at], times.size() == 1, "%d volte, %s" % [times.size(), times])
			him.free()
	_low_voice()


# I colpi, partiti dall'agguato e in quanti secondi vuole il duello: il suono batte col colpo.
func _check_blows() -> void:
	for form: int in 2:
		for cue: ChoirCue in NUMBERS.cues:
			if cue.lands < 0.0:
				continue
			for seconds: float in [0.0, 0.45, 0.9, 1.6, 3.2]:
				var him: ChoirFighter = _alone(form)
				_choir(him).poise(StringName("ready_" + cue.movement), Vector3(0.0, 0.0, 4.0))
				_go_on(him, 0.8)
				_said.clear()
				_choir(him).strike(cue.movement, Vector3(0.0, 0.0, 4.0), seconds)
				_go_on(him, maxf(seconds, 2.6) + 0.2)
				var mine: Array[Dictionary] = _said.filter(func(said: Dictionary) -> bool: return said["sound"] == cue.sound)
				var off: float = absf((cue.lands - float(mine[0]["from"])) / float(mine[0]["pitch"]) - float(mine[0]["left"])) if not mine.is_empty() else INF
				_check("%s, %s in %.2f s: batte col colpo" % ["volto" if form == 1 else "corpo", cue.movement, seconds], mine.size() == 1 and off < 0.02, "%d volte, fuori di %.3f" % [mine.size(), off])
				him.free()


func _low_voice() -> void:
	var low: ChoirFighter = _alone(1)
	_choir(low).play(&"hit")
	_go_on(low, 0.3)
	_check("il volto grande ha la voce più grave", not _said.is_empty() and is_equal_approx(_said[0]["pitch"], NUMBERS.face_pitch))
	low.free()


func _check_quiet() -> void:
	var him: ChoirFighter = _alone(0)
	_go_on(him, 1.6)
	_check("da fermo borbottano", _levels[NUMBERS.murmur] > 0.95, "%.2f" % _levels[NUMBERS.murmur])
	_check("nessuno sussurra senza enigma", _levels[NUMBERS.whisper] == 0.0)
	_choir(him).play(&"stare")
	_go_on(him, 0.4)
	_check("quando ti fissano tacciono", _levels[NUMBERS.murmur] == 0.0, "%.2f" % _levels[NUMBERS.murmur])
	# Ogni tanto si volta di scatto, e allora borbottano piano: si guarda il momento più forte.
	var most: float = 0.0
	for k: int in 100:
		_go_on(him, 0.1)
		most = maxf(most, _levels[NUMBERS.murmur])
	_check("poi ricominciano", most > 0.95, "%.2f" % most)
	him.mark(Color.RED)
	_go_on(him, 1.0)
	_check("con l'enigma una sussurra", _levels[NUMBERS.whisper] == 1.0)
	_choir(him).play(&"fall")
	_go_on(him, 0.4)
	_check("se cade tace anche quella", _levels[NUMBERS.whisper] == 0.0)
	him.unmark()
	_go_on(him, 1.0)
	_check("e senza smette", _levels[NUMBERS.whisper] == 0.0)
	for k: int in 40:
		him.breathe(STEP, false)
	_check("a gioco fermo tacciono", _levels[NUMBERS.murmur] == 0.0 and _levels[NUMBERS.drag] == 0.0)
	him.free()
	# Lo stesso movimento due volte di fila suona due volte; saltato a metà, no.
	var again: ChoirFighter = _alone(0)
	_choir(again).play(&"hit")
	_go_on(again, 0.3)
	_choir(again).play(&"hit")
	_go_on(again, 0.3)
	_check("colpito due volte, due lamenti", _said.filter(func(s: Dictionary) -> bool: return s["move"] == &"hit").size() == 2, "%d" % _said.size())
	again.free()


func _check_start() -> void:
	# Nella tana striscia: si sente solo se si sposta.
	var him: ChoirFighter = _alone(0)
	him.exact = true
	_go_on(him, 0.5)
	_check("fermo non striscia", _levels[NUMBERS.drag] == 0.0)
	for k: int in 90:
		him.position.x += 6.0 * STEP
		him.advance(STEP)
		him.breathe(STEP, true)
	_check("se si sposta si sente strisciare", _levels[NUMBERS.drag] > 0.5, "%.2f" % _levels[NUMBERS.drag])
	_go_on(him, 2.0)
	_check("fermo di nuovo, più niente", _levels[NUMBERS.drag] == 0.0, "%.3f" % _levels[NUMBERS.drag])
	him.free()


func _check_others() -> void:
	for file: String in DirAccess.get_files_at("res://data/bosses/bodies"):
		var body: BossBodyData = load("res://data/bosses/bodies/" + file) as BossBodyData
		if body == BODY:
			_check("il Coro ha tutti i suoi suoni", body.roar_sound != null and body.growl_sound != null and body.stomp_sound != null and body.lair_hit != null and body.lair_slams.size() == 3 and not body.lair_slams.has(null))
		else:
			_check("%s suona come prima" % file, body.roar_sound == null and body.growl_sound == null and body.stomp_sound == null and body.lair_hit == null and body.lair_slams.is_empty())
	for file: String in DirAccess.get_files_at("res://data/sounds"):
		if file.begins_with("choir_"):
			var sound: SoundData = load("res://data/sounds/" + file) as SoundData
			_check("%s c'è" % file, sound != null and sound.stream != null and sound.stream.get_length() > 0.5)


# Nel duello vero: ogni attacco suona i suoi, e il sistema dei suoni li riceve davvero.
func _check_duel() -> void:
	var boss: BossData = DuelGate.asked_boss()
	_check("si prova con --boss=coro", boss != null and boss.body == BODY)
	for attack: BossAttackData in boss.attack_list():
		await _reach_with(attack, 3, 1)
		var sounds: SoundSystem = _stage.get_parent().get_node("Sounds") as SoundSystem
		_check("%s: il duello usa i suoi suoni" % attack.display_name, sounds.get("_boss_body") == BODY)
		var heard: Array[SoundData] = []
		var counts: Dictionary[SoundData, int] = {}
		_stage.boss_voiced.connect(func(sound: SoundData, _p: float, _q: float, _from: float) -> void:
			heard.append(sound)
			counts[sound] = counts.get(sound, 0) + 1)
		var over: Array[bool] = [false]
		_duel.boss_attack_finished.connect(func() -> void: over[0] = true, CONNECT_ONE_SHOT)
		var hits: Array[int] = [0]
		# Quando arriva il primo colpo, e quando ci arriva il suono (secondi veri).
		var beats: Array[float] = [-1.0]
		var promised: Dictionary[SoundData, float] = {}
		_stage.boss_voiced.connect(func(sound: SoundData, pitch: float, _q: float, from: float) -> void: promised[sound] = _clock - from / pitch)
		_duel.hit_resolved.connect(func(_h: int, _r: int, _d: int) -> void:
			beats[0] = _clock if beats[0] < 0.0 else beats[0]
			hits[0] += 1)
		_duel.on_action_chosen(0)
		var played: bool = false
		for k: int in 900:
			await get_tree().process_frame
			played = played or heard.any(func(s: SoundData) -> bool: return sounds.playing_count(s) > 0)
			if over[0]:
				break
		var names: String = ", ".join(heard.map(func(s: SoundData) -> String: return s.caption))
		_check("%s: si sente" % attack.display_name, not heard.is_empty() and played, names)
		var sung: int = 0
		for song: SoundData in NUMBERS.songs:
			sung += counts.get(song, 0)
		_check("%s: una voce del Canone per colpo, o nessuna" % attack.display_name, sung == 0 or sung == hits[0], "%d voci, %d colpi" % [sung, hits[0]])
		if attack == boss.attack_list()[-1]:
			# Perso o vinto, finito il duello tace.
			_duel.duel_ended.emit(false)
			await _settle(40)
			_check("finito il duello tacciono", sounds.held_db(NUMBERS.murmur) == -80.0 and sounds.held_db(NUMBERS.whisper) == -80.0, "%.1f" % sounds.held_db(NUMBERS.murmur))
		var move: StringName = (_model() as ChoirFighter).call("_move_of", "cast") if (_model() as ChoirFighter).get("_attack_move") == &"" else (_model() as ChoirFighter).get("_attack_move")
		for cue: ChoirCue in NUMBERS.cues:
			if cue.lands >= 0.0 and cue.movement == move:
				_check("%s: si sente la sua voce (%s)" % [attack.display_name, cue.sound.caption], counts.has(cue.sound), names)
				if counts.has(cue.sound) and (cue.arrives or cue.movement == &"embrace"):
					var pitch: float = NUMBERS.face_pitch if (_model() as ChoirFighter).worn_body() == 1 else 1.0
					var off: float = promised[cue.sound] + cue.lands / pitch - beats[0]
					_check("%s: batte quando il colpo arriva" % attack.display_name, absf(off) < 0.1, "%.3f" % off)
		for sound: SoundData in counts:
			_check("%s: %s una volta sola" % [attack.display_name, sound.caption], counts[sound] == 1 or NUMBERS.songs.has(sound), "%d" % counts[sound])
