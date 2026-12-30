extends SceneTree
## Cerca negli scheletri le ossa che girano troppo: di scatto (tanti gradi al secondo) o quasi un giro intero. Non sa se e' giusto (una fiamma,
## una capriola, una molla possono): dice cosa andare a guardare sui fogli verdi. Una mano che compare qui di solito e' una ventola.
## Uso: tools/godot.sh --headless --path . --script res://tools/rig_snap.gd -- [pezzo del nome] [gradi al secondo, 3600]


func _init() -> void:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var wanted: String = words[0] if words.size() > 0 else ""
	var most: float = words[1].to_float() if words.size() > 1 else 3600.0
	for file: String in DirAccess.get_files_at("res://data/rig"):
		if not file.ends_with(".tres") or not file.contains(wanted):
			continue
		var rig: RigData = load("res://data/rig/" + file)
		for clip: String in rig.clips:
			for i: int in rig.bone_names.size():
				var turn: PackedFloat32Array = _whole_turn(rig, rig.clips[clip]["tracks"], i)
				if turn.size() < 3:
					continue
				var least: float = turn[0]
				var highest: float = turn[0]
				var fastest: float = 0.0
				for n: int in range(1, turn.size()):
					least = minf(least, turn[n])
					highest = maxf(highest, turn[n])
					fastest = maxf(fastest, absf(wrapf(turn[n] - turn[n - 1], -180.0, 180.0)))
				fastest *= (turn.size() - 1) / float(rig.clips[clip]["seconds"])
				if fastest > most or highest - least > 300.0:
					print("%s %s %s: %d gradi in tutto, %d al secondo" % [file.trim_suffix(".tres"), clip, rig.bone_names[i], highest - least, fastest])
	quit()


## Di quanto e' girato un osso a ogni fotogramma, contando quelli che lo portano (il bacino no: una capriola non conta).
func _whole_turn(rig: RigData, tracks: Dictionary, i: int) -> PackedFloat32Array:
	var sum: PackedFloat32Array = []
	if not tracks.has(rig.bone_names[i] + ".giro"):
		return sum
	while i > 0 and rig.bone_parents[i] > 0:
		var turn: Variant = tracks.get(rig.bone_names[i] + ".giro")
		if turn != null and turn.size() > 1:
			if sum.is_empty():
				sum.resize(turn.size())
			for n: int in mini(sum.size(), turn.size()):
				sum[n] += turn[n]
		i = rig.bone_parents[i]
	return sum
