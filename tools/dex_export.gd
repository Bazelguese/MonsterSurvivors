extends SceneTree
## Esporta in JSON i dati veri del gioco per il "Registro del domatore"
## (tools/dex_mostri.py): le linee di data/monsters/ con stadi, statistiche,
## passive, mosse coi loro numeri e le frasi che il gioco stesso scrive
## (TechniqueInfo), più tabella dei tipi e reazioni di data/types/chart.tres.
## Uso: tools/godot.sh --headless --path . --script res://tools/dex_export.gd -- <file.json>

const CHART: TypeChart = preload("res://data/types/chart.tres")
const ZONES: PackedStringArray = ["Attorno", "Campo", "Perimetro"]
const STATS: PackedStringArray = ["Potenza", "Velocità d'attacco", "Ricarica", "Area", "Portata", "Velocità di movimento", "Vita", "Difesa", "Difesa magica", "Affinità"]
const GESTURES: PackedStringArray = ["", "colpo su un punto", "salto su un punto", "scatto in linea", "linea lunga", "cono", "onda attorno a sé", "colpo singolo forte", "area che resta", "pioggia", "catena", "risucchio", "trappola", "esca", "protezione del domatore", "potenziamento", "evocazione", "barriera"]
const SHAPES: PackedStringArray = ["linea", "cerchio", "cono", "senza mira"]
const KINDS: PackedStringArray = ["", "firma", "elemento", "corpo"]
const PARTS: PackedStringArray = ["", "morso", "artigli e zampe", "coda", "ali", "occhi", "corpo e guscio", "tentacoli e appendici"]
const FEATS: PackedStringArray = ["", "colpi finali a un élite", "nemici sconfitti con una tecnica", "nemici risucchiati", "batterie piene", "nemici terrorizzati", "nemici corrotti sconfitti"]
const BASE_ATTACKS: PackedStringArray = ["proiettile", "colpo a terra", "cono", "colpo che insegue", "scintilla che rimbalza", "radici", "getto", "scoppio", "artigli", "scia", "sguardo da lontano", "scheggia vicino al domatore"]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://dex_game.json"
	var lines: Dictionary = {}
	for file: String in DirAccess.get_files_at("res://data/monsters"):
		if file.get_extension() != "tres":
			continue
		var data: MonsterData = load("res://data/monsters/" + file) as MonsterData
		if data != null:
			lines[file.get_basename()] = _line(data)
	var text: String = JSON.stringify({"lines": lines, "types": _types()}, " ", false)
	var f: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	print("dex_export: %d linee scritte in %s" % [lines.size(), out])
	quit()


func _line(data: MonsterData) -> Dictionary:
	var stats: Array = []
	for s: int in STATS.size():
		stats.append(data.stat_value(s as MonsterData.Stat))
	var stages: Array = []
	for k: int in data.stages.size():
		var stage: StageData = data.stages[k]
		var passives: Array = []
		# Le passive valgono per tutta la partita: stanno col primo stadio.
		if k == 0:
			for p: PassiveData in data.all_passives():
				passives.append({"name": p.display_name, "text": p.full_text()})
		var signatures: Array = []
		for e: MoveEntry in stage.signatures:
			if e.exists():
				signatures.append(_move(e.move, data, k))
		var parts: Array = []
		for part: BodyPartData in stage.body_parts:
			parts.append({"part": PARTS[part.part], "element": part.type.display_name if part.type != null else ""})
		stages.append({"name": data.name_at(k), "passives": passives, "signatures": signatures,
			"parts": parts, "evolution": _evolution(stage)})
	var start: Array = []
	for e: MoveEntry in data.start_moves:
		if e.exists():
			start.append(_move(e.move, data, 0))
	var level: Array = []
	for e: MoveEntry in data.level_moves:
		if e.exists():
			level.append({"level": e.level, "move": _move(e.move, data, 0)})
	for e: MoveEntry in data.stage_moves:
		if e.exists():
			level.append({"level": 0, "stage": e.stage, "move": _move(e.move, data, e.stage - 1)})
	var goal: Array = []
	for e: MoveEntry in data.goal_moves:
		if e.exists():
			goal.append({"goal": "%d %s" % [e.goal_count, e.goal_text], "move": _move(e.move, data, 0)})
	var duel_line: Dictionary = {}
	if data.duel_line != null:
		duel_line = {"name": data.duel_line.display_name, "max": data.duel_line.maximum}
	return {
		"name": data.display_name, "role": data.role, "element": data.primary_type.display_name,
		"zone": ZONES[data.zone], "stats": stats, "stat_names": STATS,
		"growth": [STATS[data.growth_main_a], STATS[data.growth_main_b]],
		"base_attack": {"kind": BASE_ATTACKS[data.base_attack_kind] if data.base_attack_kind < BASE_ATTACKS.size() else "",
			"damage": data.base_damage, "interval": data.base_attack_interval, "range": data.base_attack_range},
		"stages": stages, "start": start, "level": level, "goal": goal, "duel_line": duel_line,
	}


func _move(m: TechniqueData, owner: MonsterData, stage: int) -> Dictionary:
	# Le mosse del corpo hanno l'elemento della parte del corpo di chi le usa.
	var element: TypeData = m.element_in(owner, stage)
	return {
		"key": m.source_file().resource_path.trim_prefix("res://data/moves/").trim_suffix(".tres"),
		"name": m.display_name, "element": element.display_name if element != null else "",
		"kind": KINDS[m.move_kind], "gesture": GESTURES[m.gesture] if m.gesture < GESTURES.size() else "",
		"shape": SHAPES[m.shape], "cooldown": m.cooldown, "range": m.attack_range, "radius": m.radius,
		"text": TechniqueInfo.describe(m, element), "character": TechniqueInfo.character_line(m),
		"duel": TechniqueInfo.duel_line(m), "help": TechniqueInfo.help_line(m),
	}


# Come si dice l'impresa: le prime con FEATS, quelle dei mostri entrati dopo qui.
func _feat(stage: StageData) -> String:
	var n: int = stage.evolution_count
	var move: String = stage.feat_technique.display_name if stage.feat_technique != null else "una mossa"
	match stage.evolution_feat:
		StageData.Feat.ELITE_FINAL_BLOW:
			return "con il colpo finale a un élite" if n == 1 else "con %d colpi finali a un élite" % n
		StageData.Feat.OMENS_PLACED: return "con %d presagi" % n
		StageData.Feat.ELITE_APPEARS: return "quando compare un élite"
		StageData.Feat.GAUGE_FILLED: return "con la riserva piena %d volte" % n
		StageData.Feat.BURNED_NEARBY: return "con %d caduti nel fuoco vicino" % n
		StageData.Feat.TECHNIQUE_STRIKES: return "con %d colpi di %s" % [n, move]
		StageData.Feat.RIDDLES_SOLVED: return "con %d enigmi risolti" % n
		StageData.Feat.GAUGE_GAINED: return "con %d anelli accesi" % n
		StageData.Feat.GAUGE_SPENT_FULL: return "con la firma lanciata da piena %d volte" % n
		StageData.Feat.ARMOR_BROKEN: return "con %d armature rotte" % n
		StageData.Feat.CORRUPTED_HIGH: return "con %d corrotti col sorriso largo" % n
		StageData.Feat.SEEDS_SOWN: return "con %d semi" % n
		StageData.Feat.FLOWERS_GROWN: return "con %d denti di leone" % n
	if stage.evolution_feat < FEATS.size():
		return "con %d %s" % [n, FEATS[stage.evolution_feat]]
	return "con %d imprese" % n


func _evolution(stage: StageData) -> String:
	var fallback: String = "" if stage.fallback_level <= 0 else ", o al livello %d" % stage.fallback_level
	match stage.evolution:
		StageData.Evolution.LEVEL:
			return "evolve al livello %d" % stage.evolution_level
		StageData.Evolution.FEAT:
			return "evolve %s%s" % [_feat(stage), fallback]
		StageData.Evolution.ITEMS:
			return "evolve con %d %s%s" % [stage.evolution_count, stage.item_name, fallback]
		StageData.Evolution.ALL_OUT_AFTER_LEVEL:
			return "evolve al primo All-Out dopo il livello %d" % stage.evolution_level
	return ""


func _types() -> Dictionary:
	var weak: Dictionary = {}
	var resist: Dictionary = {}
	for d: TypeData in CHART.elements():
		var w: Array = []
		var r: Array = []
		for a: TypeData in CHART.elements():
			if CHART.is_weak_to(d, a):
				w.append(a.display_name)
			var defender: Array[TypeData] = [d]
			if CHART.is_resisted(a, defender):
				r.append(a.display_name)
		weak[d.display_name] = w
		resist[d.display_name] = r
	var reactions: Array = []
	for x: ReactionData in CHART.reactions:
		reactions.append({"name": x.display_name, "a": x.element_a.display_name, "b": x.element_b.display_name, "text": x.description})
	return {"weak": weak, "resist": resist, "reactions": reactions,
		"weakness": CHART.weakness_multiplier, "resistance": CHART.resistance_multiplier}
