class_name EvolutionSystem
extends Node
## Sistema Evoluzione: quando un mostro della squadra passa allo stadio
## successivo (DESIGN.md, "I mostri", "Evoluzione"; il modo di ogni linea è in
## MOSTRI.md e nei dati di ogni stadio, StageData).
##
## Ascolta i segnali degli altri sistemi (livelli dei mostri, uccisioni e
## terrore dall'orda, batteria dalla squadra, All-Out, oggetti raccolti) e
## tiene il conto della condizione di ogni mostro verso il prossimo stadio:
## - LEVEL: al livello X del mostro;
## - FEAT: un'impresa fatta dal mostro stesso N volte, o il livello di riserva;
## - ITEMS: N oggetti raccolti dal domatore, o il livello di riserva. Gli
##   oggetti li fa cadere questo sistema (item_drop_requested) dai nemici del
##   tipo giusto sconfitti, solo finché servono a un mostro in squadra;
## - ALL_OUT_AFTER_LEVEL: il primo All-Out che colpisce dopo il livello X.
## I conti dell'impresa e degli oggetti valgono per il prossimo stadio e
## ripartono da zero a ogni evoluzione.
##
## Medusa immortale (passo M18): quando un mostro torna allo stadio 1 per
## salvare il domatore (tamer_saved della Squadra), rifà le condizioni da
## capo ma più in fretta: per ogni stadio servono regrowth volte i livelli che
## di solito separano quello stadio dal precedente (contati dal livello a cui
## è tornato, o a cui è arrivato allo stadio di prima) e regrowth volte le
## imprese e gli oggetti (arrotondati per eccesso, almeno 1). Tornato allo
## stadio finale, le condizioni tornano quelle di sempre.
##
## Arrivato alla condizione, il mostro evolve da solo, appena si può: a Focus
## chiuso, con la coda delle tecniche vuota e senza una scelta di carte aperta.
## Il gioco si ferma (evolution_changed), si vede il mostro che cambia e si
## sceglie la strada (evolution_offered, poi on_confirmed dalla schermata);
## allora chiede alla squadra di cambiare stadio (stage_change_requested). La
## passiva resta quella di sempre. Se evolvono due mostri insieme, uno dopo l'altro.

## A che punto è il mostro monster verso il prossimo stadio, in poche parole
## per l'HUD ("Evolve: Liv. 5", "Terrore 23/50 · o Liv. 12"); vuoto se è allo
## stadio finale.
signal progress_changed(monster: int, text: String)
## Un'evoluzione è cominciata (il gioco deve fermarsi) o è finita.
signal evolution_changed(active: bool)
## Il mostro monster evolve dallo stadio from_stage a to_stage (0 = il primo):
## la schermata mostra il cambio. how dice come ci è
## arrivato, in parole.
signal evolution_offered(monster: int, data: MonsterData, from_stage: int, to_stage: int, how: String)
## Subito prima di evolution_offered: le strade fra cui scegliere (sistema nuovo
## della crescita, stats_config). Vuoto = nessuna scelta.
signal paths_offered(paths: Array[GrowthPathData])
## Subito prima di stage_change_requested: la strada scelta per quello stadio.
signal path_chosen(monster: int, stage: int, path: GrowthPathData)
## Confermato: la squadra porti il mostro monster allo stadio stage.
signal stage_change_requested(monster: int, stage: int)
## Il mostro monster è evoluto (per il registro di playtest e le prove).
signal evolved(monster: int, stage: int, old_name: String, new_name: String, how: String)
## Un nemico sconfitto lascia a terra un oggetto che serve al mostro monster.
signal item_drop_requested(position: Vector2, monster: int, color: Color)
## Gli oggetti a terra del mostro monster non servono più (è evoluto).
signal items_cleared(monster: int)

## Medusa immortale: cosa dice l'HUD di chi, allo stadio finale, è pronta a
## salvare il domatore.
const RESCUE_READY_TEXT: String = "Pronta a salvare il domatore"
## Come si chiama ogni impresa nell'HUD (StageData.Feat). Le tecniche usano il
## loro nome.
const FEAT_WORDS: Dictionary = {
	StageData.Feat.ELITE_FINAL_BLOW: "Colpo finale a un élite",
	StageData.Feat.BATTERY_FULL: "Batteria piena",
	StageData.Feat.ENEMIES_TERRIFIED: "Terrore",
	StageData.Feat.CORRUPTED_KILLS: "Corrotti sconfitti",
	StageData.Feat.OMENS_PLACED: "Presagi",
	StageData.Feat.ELITE_APPEARS: "Compare un élite",
	StageData.Feat.GAUGE_FILLED: "Riserva piena",
	StageData.Feat.BURNED_NEARBY: "Caduti nel fuoco vicino",
	StageData.Feat.RIDDLES_SOLVED: "Enigmi risolti",
	StageData.Feat.GAUGE_GAINED: "Raccolti",
	StageData.Feat.GAUGE_SPENT: "Staccate",
	StageData.Feat.TAMER_HEALED: "Cure al domatore",
	StageData.Feat.GAUGE_SPENT_FULL: "Firma da piena",
	StageData.Feat.ARMOR_BROKEN: "Armature rotte",
	StageData.Feat.CORRUPTED_HIGH: "Corrotti col sorriso largo",
	StageData.Feat.SEEDS_SOWN: "Seminati",
	StageData.Feat.FLOWERS_GROWN: "Denti di leone",
	StageData.Feat.TWIN_HITS: "Due schizzi su due nemici",
	StageData.Feat.GARDEN_WEAKENED: "Indeboliti coi ciuffi",
	StageData.Feat.FRILL_SECONDS: "Secondi a collare aperto",
	StageData.Feat.PRINTS_TAKEN: "Impronte prese",
	StageData.Feat.ASH_LEFT: "Mucchietti di cenere",
	StageData.Feat.PREY_FELLED: "Prede cadute",
	StageData.Feat.FOOLED: "Nemici ingannati",
	StageData.Feat.FOOLED_LOUD: "Ingannati con Big Mouth",
	StageData.Feat.SHOALS_HIT: "Tuffi in un banco da 15",
	StageData.Feat.QUILLS_PLANTED: "Aculei piantati",
	StageData.Feat.PINCUSHIONS: "Nemici con 5 aculei",
	StageData.Feat.DAZZLED_LIT: "Abbagliati con la luce accesa",
	StageData.Feat.DAZZLED: "Nemici abbagliati",
	StageData.Feat.BREATHLESS: "Volte senza fiato",
	StageData.Feat.CHASE_KILLS: "Prede raggiunte",
	StageData.Feat.GAUGE_FULL_SECONDS: "Secondi di calma piena",
	StageData.Feat.TROPHIES_HELD: "Trofei",
	StageData.Feat.COCOONS_SPUN: "Bozzoli coi fili",
	StageData.Feat.WRAPPED: "Chiusi con All Wrapped Up",
	StageData.Feat.RIVALS_BEATEN: "Incontri vinti",
	StageData.Feat.BUBBLES_POPPED: "Bolle scoppiate",
	StageData.Feat.BUBBLES_COLORED: "Bolle dei compagni scoppiate",
	StageData.Feat.STONES_KICKED: "Sassi calciati",
	StageData.Feat.LONG_KICK: "Calci da 6 nemici",
	StageData.Feat.HEAD_BITES: "Morsi alla testa finta",
	StageData.Feat.HEAD_ELITE_BITES: "Élite ingannati",
}

## Per la mappa delle zone: di quanti livelli un'impresa può anticipare il livello di
## riserva (feat_lead). Vuoto: quando capita, come sempre.
@export var levels_config: MonsterLevelsConfig
## Le strade della crescita (sistema nuovo: wide_scale acceso). Vuoto: nessuna.
@export var stats_config: MonsterStatsConfig

# La squadra, uno per slot.
var _squad: Array[MonsterData] = []
var _stage: PackedInt32Array = PackedInt32Array()  # stadio di ogni mostro (0 = il primo)
var _level: PackedInt32Array = PackedInt32Array()  # livello di ogni mostro
# Il conto dell'impresa o degli oggetti verso il prossimo stadio.
var _progress: PackedInt32Array = PackedInt32Array()
# Mostri arrivati alla condizione che aspettano il loro turno: [mostro, come].
var _pending: Array = []
# Un mostro preso col patto non è ancora arrivato: si aspetta di vederlo.
var _traveling: bool = false
# Medusa immortale: quanto valgono le condizioni mentre ricresce (0 = non
# ricresce, condizioni di sempre) e da che livello si contano i livelli del
# prossimo stadio.
var _regrowth: PackedFloat32Array = PackedFloat32Array()
var _regrow_level: PackedInt32Array = PackedInt32Array()
# Le strade scelte da ogni mostro ({stadio: strada}): la medusa tornata polipo
# riprende quella che aveva. E quelle offerte adesso, con quella scelta.
var _paths: Dictionary[int, Dictionary] = {}
var _offered: Array[GrowthPathData] = []
var _path: GrowthPathData
# L'evoluzione aperta adesso (-1 = nessuna).
var _current: int = -1
var _current_how: String = ""
# A che stadio porta: di solito il prossimo.
var _current_to: int = 0
var _focus_active: bool = false
var _scene: bool = false
var _queue_busy: bool = false
var _level_up_active: bool = false
var _run_over: bool = false

## La riserva (R3): chi è in campo, dal segnale field_changed della riserva
## (vuoto = tutti). Chi è fuori non fa
## imprese e non evolve: aspetta di tornare.
var _field: PackedInt32Array = PackedInt32Array()


## Da collegare al segnale field_changed della riserva.
func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field


func _process(_delta: float) -> void:
	_try_start()


## Da collegare al segnale techniques_ready della squadra: da qui si sa chi c'è
## in squadra, e in che slot.
func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	var squad: Array[MonsterData] = []
	for k: int in owners.size():
		var slot: int = owner_slots[k]
		while squad.size() <= slot:
			squad.append(null)
		squad[slot] = owners[k]
	_squad = squad
	_ensure_size(_squad.size())
	_stage.fill(0)
	_progress.fill(0)
	_regrowth.fill(0.0)
	_paths.clear()
	_pending.clear()
	for monster: int in _squad.size():
		_check(monster)
		_emit_progress(monster)


## Da collegare al segnale monster_replaced della squadra (patto di
## reclutamento): nello slot monster c'è un mostro nuovo, allo stadio 1, al
## livello level. Le imprese e gli oggetti ripartono da zero (gli oggetti a
## terra del vecchio non servono più); se il livello basta, evolve subito,
## con le sue schermate una dopo l'altra.
func on_monster_replaced(monster: int, data: MonsterData, level: int, _passive: PassiveData) -> void:
	if monster < 0 or data == null:
		return
	_ensure_size(monster + 1)
	while _squad.size() <= monster:
		_squad.append(null)
	_squad[monster] = data
	_stage[monster] = 0
	_level[monster] = maxi(level, 1)
	_progress[monster] = 0
	_regrowth[monster] = 0.0
	_paths.erase(monster)
	var k: int = 0
	while k < _pending.size():
		if _pending[k][0] == monster:
			_pending.remove_at(k)
		else:
			k += 1
	items_cleared.emit(monster)
	_check(monster)
	_emit_progress(monster)


## Da collegare al segnale level_changed dei Livelli dei mostri.
func on_monster_level_changed(monster: int, level: int, _xp: float, _needed: float) -> void:
	if monster < 0:
		return
	_ensure_size(monster + 1)
	if _level[monster] == level:
		return
	_level[monster] = level
	_check(monster)
	_emit_progress(monster)


## Da collegare al segnale enemies_defeated_by dell'orda: le imprese di chi dà
## il colpo finale (corrotti sconfitti, uccisioni con una tecnica, colpo
## finale a un élite) e gli
## oggetti che cadono dai nemici del tipo giusto.
func on_enemies_defeated_by(sources: PackedInt32Array, techniques: Array[TechniqueData], kinds: Array[EnemyData], corrupted: PackedByteArray, _causes: PackedByteArray, positions: PackedVector2Array) -> void:
	if _run_over:
		return
	var changed: PackedByteArray = PackedByteArray()
	changed.resize(_squad.size())
	changed.fill(0)
	for monster: int in _squad.size():
		var next: StageData = _next_stage(monster)
		if next == null or _is_waiting(monster) or ReserveSystem.is_out(_field, monster):
			continue
		if next.evolution == StageData.Evolution.FEAT:
			for k: int in sources.size():
				if sources[k] != monster:
					continue
				match next.evolution_feat:
					StageData.Feat.CORRUPTED_KILLS:
						if corrupted[k] == 1:
							_progress[monster] += 1
							changed[monster] = 1
					StageData.Feat.TECHNIQUE_KILLS:
						if _is_feat_technique(next, techniques[k]):
							_progress[monster] += 1
							changed[monster] = 1
					StageData.Feat.ELITE_FINAL_BLOW:
						# Il colpo finale a un élite (furetto, stadio 3): con
						# qualunque colpo del mostro, anche bruciatura o reazione.
						if kinds[k] != null and kinds[k].elite:
							_progress[monster] += 1
							changed[monster] = 1
		elif next.evolution == StageData.Evolution.ITEMS and next.item_dropped_by != null and _progress[monster] < _needed_count(monster, next):
			for k: int in kinds.size():
				if kinds[k] != null and kinds[k].types.has(next.item_dropped_by) and randf() < next.item_drop_chance:
					item_drop_requested.emit(positions[k], monster, next.item_color)
	for monster: int in changed.size():
		if changed[monster] == 1:
			_check(monster)
			_emit_progress(monster)


## Da collegare al segnale enemies_terrified dell'orda: l'impresa del tasso
## conta i nemici terrorizzati dai suoi colpi.
func on_enemies_terrified(count: int, source: int) -> void:
	_count_feat(source, StageData.Feat.ENEMIES_TERRIFIED, count)


## Da collegare al segnale battery_filled della squadra (lemure).
func on_battery_filled(monster: int) -> void:
	_count_feat(monster, StageData.Feat.BATTERY_FULL, 1)


## Da collegare al segnale omens_placed dell'orda (falena).
func on_omens_placed(count: int, source: int) -> void:
	_count_feat(source, StageData.Feat.OMENS_PLACED, count)


## Da collegare al segnale gauge_filled della squadra (calore, anelli).
func on_gauge_filled(monster: int) -> void:
	_count_feat(monster, StageData.Feat.GAUGE_FILLED, 1)


## Da collegare al segnale burned_nearby della squadra (scarabeo).
func on_burned_nearby(count: int, monster: int) -> void:
	_count_feat(monster, StageData.Feat.BURNED_NEARBY, count)


## Da collegare al segnale deed_done di squadra e orda: quello che non ha un segnale suo. Il
## nome è quello dell'impresa.
func on_deed_done(deed: StringName, count: int, monster: int) -> void:
	if StageData.Feat.has(String(deed)):
		var feat: StageData.Feat = StageData.Feat[String(deed)]
		if feat == StageData.Feat.TROPHIES_HELD and monster >= 0 and monster < _progress.size():
			count -= _progress[monster]  # quanti ne ha adesso, non quanti in più
		_count_feat(monster, feat, count)


## Da collegare al segnale riddle_solved della squadra (sfinge).
func on_riddle_solved(monster: int, _seals: int) -> void:
	_count_feat(monster, StageData.Feat.RIDDLES_SOLVED, 1)


## Da collegare al segnale enemies_struck dell'orda: quanti nemici prende la mossa
## dell'impresa (barracuda).
func on_enemies_struck(count: int, source: int, technique: TechniqueData) -> void:
	var next: StageData = _next_stage(source) if technique != null and source >= 0 and source < _squad.size() else null
	if next != null and next.evolution_feat == StageData.Feat.TECHNIQUE_STRIKES and _is_feat_technique(next, technique):
		_count_feat(source, StageData.Feat.TECHNIQUE_STRIKES, count)


## Da collegare al segnale elite_spawned dell'orda: chi evolve quando compare un élite, dal
## livello evolution_level in su (falena).
func on_elite_spawned(_id: int, _kind: EnemyData, _position: Vector2) -> void:
	for monster: int in _squad.size():
		var next: StageData = _next_stage(monster)
		if next != null and _level[monster] >= _needed_level(monster, next.evolution_level):
			_count_feat(monster, StageData.Feat.ELITE_APPEARS, 1)


## Nemici risucchiati da una tecnica (impresa della medusa col Gorgo). Da
## collegare al segnale che lo dirà, quando il Gorgo della medusa ci sarà
## (passo 26): quanti, chi ha lanciato la tecnica e quale tecnica.
func on_enemies_pulled(count: int, source: int, technique: TechniqueData) -> void:
	if source < 0 or source >= _squad.size():
		return
	var next: StageData = _next_stage(source)
	if next != null and next.evolution_feat == StageData.Feat.TECHNIQUE_PULLS and _is_feat_technique(next, technique):
		_count_feat(source, StageData.Feat.TECHNIQUE_PULLS, count)


## Da collegare al segnale item_collected degli oggetti a terra: il domatore
## ha raccolto un oggetto che serve al mostro monster.
func on_item_collected(monster: int) -> void:
	if monster < 0 or monster >= _squad.size() or _is_waiting(monster):
		return
	var next: StageData = _next_stage(monster)
	if next == null or next.evolution != StageData.Evolution.ITEMS:
		return
	_progress[monster] += 1
	_check(monster)
	_emit_progress(monster)


## Da collegare al segnale all_out_hit del sistema All-Out: chi evolve col
## primo All-Out dopo un livello (lemure allo stadio 3) evolve adesso.
func on_all_out_hit() -> void:
	if _run_over:
		return
	for monster: int in _squad.size():
		var next: StageData = _next_stage(monster)
		if next == null or next.evolution != StageData.Evolution.ALL_OUT_AFTER_LEVEL or _is_waiting(monster) or ReserveSystem.is_out(_field, monster):
			continue
		if _level[monster] >= _needed_level(monster, next.evolution_level):
			_pending.append([monster, "All-Out al livello %d" % _level[monster]])
			_emit_progress(monster)


## Da collegare al segnale tamer_saved della Squadra (medusa immortale): il
## mostro monster ha salvato il domatore ed è tornato allo stadio stage.
## Ricresce da lì: le condizioni del prossimo stadio ripartono da zero e
## valgono regrowth volte tanto (vedi in cima). Se aspettava di evolvere, non
## aspetta più.
func on_tamer_saved(monster: int, stage: int, regrowth: float) -> void:
	if monster < 0 or monster >= _squad.size() or _squad[monster] == null or monster == _current:
		return
	_stage[monster] = clampi(stage, 0, maxi(_squad[monster].stages.size() - 1, 0))
	_progress[monster] = 0
	_regrowth[monster] = clampf(regrowth, 0.01, 1.0)
	_regrow_level[monster] = _level[monster]
	var k: int = 0
	while k < _pending.size():
		if _pending[k][0] == monster:
			_pending.remove_at(k)
		else:
			k += 1
	items_cleared.emit(monster)
	_check(monster)
	_emit_progress(monster)


## Il premio di una roccaforte: il mostro sale di stadio subito, a qualunque livello
## (appena il gioco lo permette).
func on_stage_gifted(monster: int) -> void:
	if not _run_over and _next_stage(monster) != null:
		_pending.append([monster, "premio della roccaforte"])
		_emit_progress(monster)
		# Subito: la scena del premio passa direttamente a quella dell'evoluzione.
		_try_start(monster)


## Il patto di un raduno o col Colosso (mappa delle zone): il mostro nuovo arriva già allo stadio
## stage (da 0), con una schermata sola. Vale anche se è andato in riserva.
func on_stage_ensured(monster: int, stage: int, how: String) -> void:
	if _run_over or _stage[monster] >= stage or _next_stage(monster) == null:
		return
	for k: int in range(_pending.size() - 1, -1, -1):
		if _pending[k][0] == monster:
			_pending.remove_at(k)
	_pending.append([monster, how, true, mini(stage, _squad[monster].stages.size() - 1)])
	_emit_progress(monster)


## Da collegare al segnale focus_changed del sistema Tempo: in Focus si aspetta.
func on_focus_changed(active: bool) -> void:
	_focus_active = active


## Da collegare al segnale scene_changed del sistema Tempo: si aspetta anche che
## finiscano la raffica (l'ultimo colpo e il ritorno della camera) e l'All-Out.
func on_scene_changed(active: bool) -> void:
	_scene = active


## Da collegare al segnale technique_queue_changed della squadra: con una
## tecnica in coda si aspetta che parta (le tecniche non cambiano sotto la coda).
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue_busy = not slots.is_empty()


## Da collegare al segnale traveling_changed di EliteReturn.
func on_traveling_changed(active: bool) -> void:
	_traveling = active


## Da collegare al segnale level_up_changed della progressione: mentre si
## sceglie una carta si aspetta; dopo si evolve.
func on_level_up_changed(active: bool) -> void:
	_level_up_active = active


## Da collegare al segnale run_ended del sistema Run: a run finita non si evolve più.
func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_run_over = true


## Da collegare al segnale path_picked della schermata dell'evoluzione, che
## arriva prima di confirmed: la strada scelta fra quelle offerte.
func on_path_picked(index: int) -> void:
	if _current >= 0 and not _offered.is_empty():
		_path = _offered[clampi(index, 0, _offered.size() - 1)]


# Le strade da offrire al mostro per lo stadio stage: alcune a caso, o nessuna
# (spente, o già scelta: la medusa che ricresce).
func _draw_paths(monster: int, stage: int) -> Array[GrowthPathData]:
	var drawn: Array[GrowthPathData] = []
	if stats_config == null or not stats_config.wide_scale or (_paths.get(monster, {}) as Dictionary).has(stage):
		return drawn
	drawn.assign(stats_config.paths)
	drawn.shuffle()
	drawn.resize(mini(drawn.size(), maxi(stats_config.paths_offered, 0)))
	return drawn


## Da collegare al segnale confirmed della schermata dell'evoluzione: il mostro evolve.
func on_confirmed() -> void:
	if _current < 0:
		return
	var monster: int = _current
	var data: MonsterData = _squad[monster]
	var from_stage: int = _stage[monster]
	var to_stage: int = _current_to
	var had_items: bool = data.stages[from_stage + 1].evolution == StageData.Evolution.ITEMS
	_current = -1
	_stage[monster] = to_stage
	_progress[monster] = 0
	# Medusa immortale: mentre ricresce, i livelli del prossimo stadio si
	# contano da qui; tornata allo stadio finale, condizioni di sempre.
	if _regrowth[monster] > 0.0:
		_regrow_level[monster] = _level[monster]
		if to_stage >= data.stages.size() - 1:
			_regrowth[monster] = 0.0
	if not _offered.is_empty():
		var path: GrowthPathData = _path if _path != null else _offered[0]
		var chosen: Dictionary = _paths.get_or_add(monster, {})
		chosen[to_stage] = path
		path_chosen.emit(monster, to_stage, path)
	stage_change_requested.emit(monster, to_stage)
	if had_items:
		items_cleared.emit(monster)
	evolved.emit(monster, to_stage, data.name_at(from_stage), data.name_at(to_stage), _current_how)
	evolution_changed.emit(false)
	# Il prossimo stadio potrebbe essere già raggiunto (per esempio coi livelli).
	_check(monster)
	_emit_progress(monster)


## Il testo dell'HUD del mostro monster adesso (lo stesso di progress_changed).
## Mentre ricresce (medusa immortale) dice "Ricresce:" invece di "Evolve:";
## allo stadio finale, chi può salvare il domatore lo dice.
func progress_text(monster: int) -> String:
	var next: StageData = _next_stage(monster)
	if next == null:
		if monster >= 0 and monster < _squad.size() and _squad[monster] != null:
			var from_stage: int = _squad[monster].rescue_from_stage
			if from_stage > 0 and _stage[monster] + 1 >= from_stage:
				return RESCUE_READY_TEXT
		return ""
	var word: String = "Ricresce" if _regrowth[monster] > 0.0 else "Evolve"
	if _is_waiting(monster):
		return "%s: pronto!" % word
	var fallback_level: int = _needed_level(monster, next.fallback_level)
	var fallback: String = "  ·  o Liv. %d" % fallback_level if fallback_level > 0 else ""
	var count: int = _needed_count(monster, next)
	if count > 0 and _progress[monster] >= count and _level[monster] < _feat_level(monster, next):
		return "%s: impresa fatta, al Liv. %d" % [word, _feat_level(monster, next)]
	match next.evolution:
		StageData.Evolution.LEVEL:
			return "%s: Liv. %d" % [word, _needed_level(monster, next.evolution_level)]
		StageData.Evolution.FEAT:
			if not _feat_possible(next):
				return "%s: Liv. %d" % [word, fallback_level] if fallback_level > 0 else ""
			return "%s: %s %d/%d%s" % [word, _feat_word(next), _progress[monster], count, fallback]
		StageData.Evolution.ITEMS:
			return "%s: %s %d/%d%s" % [word, next.item_short_name.capitalize(), _progress[monster], count, fallback]
		StageData.Evolution.ALL_OUT_AFTER_LEVEL:
			var level: int = _needed_level(monster, next.evolution_level)
			if _level[monster] < level:
				return "%s: All-Out dal Liv. %d" % [word, level]
			return "%s: lancia un All-Out!" % word
	return ""


# Fa partire la prima evoluzione in attesa, se niente lo impedisce.
# gifted = chi ha appena avuto il premio (-1 = nessuno): lui non aspetta che finisca quello che si sta guardando.
func _try_start(gifted: int = -1) -> void:
	if _current >= 0 or _traveling or _pending.is_empty() or _focus_active or _queue_busy or (_scene and gifted < 0) or _level_up_active or _run_over:
		return
	# Il primo che è in campo: chi è in riserva aspetta di tornare.
	var first: int = -1
	for k: int in _pending.size():
		if gifted >= 0 and _pending[k][0] != gifted:
			continue
		if (_pending[k] as Array).size() > 2 or not ReserveSystem.is_out(_field, _pending[k][0]):
			first = k
			break
	if first == -1:
		return
	var entry: Array = _pending.pop_at(first)
	var monster: int = entry[0]
	if _next_stage(monster) == null:
		return
	_current = monster
	_current_how = entry[1]
	_current_to = entry[3] if entry.size() > 3 else _stage[monster] + 1
	evolution_changed.emit(true)
	_offered = _draw_paths(monster, _current_to)
	_path = null
	paths_offered.emit(_offered)
	evolution_offered.emit(monster, _squad[monster], _stage[monster], _current_to, _current_how)


# Se il mostro è arrivato alla condizione del prossimo stadio, si mette in
# attesa del suo turno (ALL_OUT_AFTER_LEVEL scatta solo in on_all_out_hit).
func _check(monster: int) -> void:
	if monster >= _squad.size() or _squad[monster] == null or _is_waiting(monster):
		return
	var next: StageData = _next_stage(monster)
	if next == null:
		return
	var how: String = ""
	var level: int = _level[monster]
	var count: int = _needed_count(monster, next)
	match next.evolution:
		StageData.Evolution.LEVEL:
			var needed: int = _needed_level(monster, next.evolution_level)
			if level >= needed:
				how = "livello %d" % needed
		StageData.Evolution.FEAT, StageData.Evolution.ITEMS:
			var done: bool = count > 0 and _progress[monster] >= count
			if next.evolution == StageData.Evolution.FEAT and not _feat_possible(next):
				done = false
			if level < _feat_level(monster, next):
				done = false
			var fallback_level: int = _needed_level(monster, next.fallback_level)
			if done and next.evolution == StageData.Evolution.FEAT:
				# Minuscola solo l'iniziale: il nome della mossa (inglese) resta com'è.
				var word: String = _feat_word(next)
				how = "impresa: %s%s %d" % [word.left(1).to_lower(), word.substr(1), count]
			elif done:
				how = "%s raccolti: %d" % [next.item_name, count]
			elif fallback_level > 0 and level >= fallback_level:
				how = "riserva: livello %d" % fallback_level
	if how != "":
		if _regrowth[monster] > 0.0:
			how = "ricrescita, %s" % how
		_pending.append([monster, how])


func _count_feat(monster: int, feat: StageData.Feat, amount: int) -> void:
	if _run_over or amount <= 0 or monster < 0 or monster >= _squad.size() or _is_waiting(monster) or ReserveSystem.is_out(_field, monster):
		return
	var next: StageData = _next_stage(monster)
	if next == null or next.evolution != StageData.Evolution.FEAT or next.evolution_feat != feat:
		return
	_progress[monster] += amount
	_check(monster)
	_emit_progress(monster)


# Il livello che serve al mostro per una condizione che di solito chiede il
# livello level (0 = nessuno). Mentre ricresce (medusa immortale): dal livello
# da cui si conta, regrowth volte i livelli che di solito separano il
# prossimo stadio da quello in cui è (almeno 1).
func _needed_level(monster: int, level: int) -> int:
	if level <= 0 or _regrowth[monster] <= 0.0:
		return level
	var gap: int = maxi(level - _stage_level(_squad[monster], _stage[monster]), 1)
	return _regrow_level[monster] + maxi(ceili(gap * _regrowth[monster] - 0.0001), 1)


# Il livello prima del quale l'impresa fatta non basta ancora (0 = nessuno).
func _feat_level(monster: int, next: StageData) -> int:
	if levels_config == null or levels_config.feat_lead <= 0 or next.fallback_level <= 0 or next.evolution not in [StageData.Evolution.FEAT, StageData.Evolution.ITEMS]:
		return 0
	return _needed_level(monster, next.fallback_level) - levels_config.feat_lead


# Quante volte serve l'impresa o quanti oggetti (mentre ricresce, regrowth
# volte tanto, arrotondato per eccesso, almeno 1).
func _needed_count(monster: int, next: StageData) -> int:
	if _regrowth[monster] <= 0.0 or next.evolution_count <= 0:
		return next.evolution_count
	return maxi(ceili(next.evolution_count * _regrowth[monster] - 0.0001), 1)


# Il livello a cui di solito si arriva allo stadio stage (0 = il primo: 1):
# quello della condizione a livello, o il livello di riserva; senza nessuno
# dei due, quello dello stadio prima.
static func _stage_level(data: MonsterData, stage: int) -> int:
	if data == null or stage <= 0 or stage >= data.stages.size():
		return 1
	var stage_data: StageData = data.stages[stage]
	match stage_data.evolution:
		StageData.Evolution.LEVEL, StageData.Evolution.ALL_OUT_AFTER_LEVEL:
			return stage_data.evolution_level
		StageData.Evolution.FEAT, StageData.Evolution.ITEMS:
			if stage_data.fallback_level > 0:
				return stage_data.fallback_level
	return _stage_level(data, stage - 1)


# Il prossimo stadio del mostro (null se è all'ultimo o non ha stadi).
func _next_stage(monster: int) -> StageData:
	if monster < 0 or monster >= _squad.size() or _squad[monster] == null:
		return null
	var stages: Array[StageData] = _squad[monster].stages
	var next: int = _stage[monster] + 1
	return stages[next] if next < stages.size() else null


# In attesa di evolvere, o con la schermata aperta.
func _is_waiting(monster: int) -> bool:
	if _current == monster:
		return true
	for entry: Array in _pending:
		if entry[0] == monster:
			return true
	return false


# Se l'impresa si può compiere nel gioco: un'impresa di tecnica senza la
# tecnica nei dati non conta niente (vale la riserva).
static func _feat_possible(stage: StageData) -> bool:
	match stage.evolution_feat:
		StageData.Feat.NONE:
			return false
		StageData.Feat.TECHNIQUE_KILLS, StageData.Feat.TECHNIQUE_PULLS:
			return stage.feat_technique != null
	return true


static func _is_feat_technique(stage: StageData, technique: TechniqueData) -> bool:
	return technique != null and stage.feat_technique != null and technique.source_file() == stage.feat_technique


static func _feat_word(stage: StageData) -> String:
	match stage.evolution_feat:
		StageData.Feat.TECHNIQUE_KILLS:
			return "Sconfitti con %s" % stage.feat_technique.display_name
		StageData.Feat.TECHNIQUE_PULLS:
			return "Risucchiati con %s" % stage.feat_technique.display_name
	return FEAT_WORDS.get(stage.evolution_feat, "Impresa")


func _emit_progress(monster: int) -> void:
	if monster < _squad.size():
		progress_changed.emit(monster, progress_text(monster))


func _ensure_size(count: int) -> void:
	if _stage.size() >= count:
		return
	var old: int = _stage.size()
	_stage.resize(count)
	_level.resize(count)
	_progress.resize(count)
	_regrowth.resize(count)
	_regrow_level.resize(count)
	for k: int in range(old, count):
		_stage[k] = 0
		_level[k] = 1
		_progress[k] = 0
		_regrowth[k] = 0.0
		_regrow_level[k] = 1
