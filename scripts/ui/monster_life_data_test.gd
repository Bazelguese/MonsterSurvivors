extends Control
## Prova del passo V1 della vita dei mostri: i dati. Le tre statistiche nuove
## (Vita, Difesa, Difesa magica) delle 8 linee, i conti di vita e difesa,
## debolezze e resistenze sui mostri, l'etichetta fisico/magico delle mosse
## degli élite. Nel gioco non cambia ancora niente.
## Opzioni dopo "--":
##   --quit-at-end   si chiude da sola dopo i controlli (codice 1 se qualcosa non va)

const STATS: MonsterStatsConfig = preload("res://data/config/monster_stats.tres")
const CHART: TypeChart = preload("res://data/types/chart.tres")
const PROGRESSION: ProgressionConfig = preload("res://data/config/progression.tres")
const MONSTERS: Array[String] = [
	"res://data/monsters/furetto_mascherato.tres",
	"res://data/monsters/medusa_ciclope.tres",
	"res://data/monsters/talpa_geode.tres",
	"res://data/monsters/lumaca_felce.tres",
	"res://data/monsters/colibri_vortice.tres",
	"res://data/monsters/lemure.tres",
	"res://data/monsters/tartaruga_cyborg.tres",
	"res://data/monsters/tasso_occhi.tres",
]
## Vita, Difesa e Difesa magica delle schede di docs/MOSTRI.md, nello stesso ordine.
const SHEET: Array[Vector3i] = [
	Vector3i(3, 2, 2), Vector3i(2, 2, 4), Vector3i(3, 4, 2), Vector3i(4, 3, 3),
	Vector3i(2, 1, 3), Vector3i(3, 2, 3), Vector3i(5, 5, 2), Vector3i(4, 3, 2),
]
## Le 16 mosse degli élite e se sono fisiche (DESIGN.md, "Vita dei mostri").
const ELITE_MOVES: Dictionary = {
	"res://data/moves/body/tail_sweep.tres": true,
	"res://data/moves/body/feather_dart.tres": true,
	"res://data/moves/body/battering_ram.tres": true,
	"res://data/moves/signatures/fleche.tres": true,
	"res://data/moves/signatures/ravage.tres": true,
	"res://data/moves/signatures/heartpiercer.tres": true,
	"res://data/moves/signatures/undermine.tres": true,
	"res://data/moves/signatures/maelstrom.tres": false,
	"res://data/moves/signatures/frond_fan.tres": false,
	"res://data/moves/water/downpour.tres": false,
	"res://data/moves/earth/crystal_shower.tres": false,
	"res://data/moves/nature/bramble_patch.tres": false,
	"res://data/moves/lightning/skybolt.tres": false,
	"res://data/moves/lightning/thunderhead.tres": false,
	"res://data/moves/metal/hedgehog.tres": false,
	"res://data/moves/corruption/grave_burst.tres": false,
}
const TOLERANCE: float = 0.001

var _checks: int = 0
var _failed: int = 0
var _lines: PackedStringArray = []


func _ready() -> void:
	_check_stats_list()
	_check_monsters()
	_check_numbers()
	_check_damage()
	_check_elite_moves()
	_check(not PROGRESSION.life_stats_in_cards, "la carta statistica non propone ancora Vita e difese (si accende col passo V5)")
	var summary: String = "Vita dei mostri, dati: %s (%d controlli%s)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed]
	print(summary)
	_show(summary)
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	var line: String = ("[ok] " if ok else "[NO] ") + what
	print(line)
	_lines.append(line)


func _near(a: float, b: float) -> bool:
	return absf(a - b) <= TOLERANCE


func _check_stats_list() -> void:
	var count: int = MonsterData.Stat.size()
	_check(count == 9, "le statistiche sono 9 (sono %d)" % count)
	_check(MonsterData.STAT_NAMES.size() == count and MonsterData.STAT_EFFECTS.size() == count, "ognuna ha nome e descrizione")
	_check(MonsterData.STAT_NAMES[MonsterData.Stat.LIFE] == "Vita" and MonsterData.STAT_NAMES[MonsterData.Stat.DEFENSE] == "Difesa" and MonsterData.STAT_NAMES[MonsterData.Stat.MAGIC_DEFENSE] == "Difesa magica", "le ultime tre sono Vita, Difesa e Difesa magica")
	_check(int(MonsterData.Stat.MOVE_SPEED) == 5, "le prime sei restano coi loro numeri (Velocità di movimento è ancora la 5)")


func _check_monsters() -> void:
	for k: int in MONSTERS.size():
		var data: MonsterData = load(MONSTERS[k])
		var got := Vector3i(data.stat_value(MonsterData.Stat.LIFE), data.stat_value(MonsterData.Stat.DEFENSE), data.stat_value(MonsterData.Stat.MAGIC_DEFENSE))
		_check(got == SHEET[k], "%s: Vita %d, Difesa %d, Difesa magica %d, come nella scheda" % [data.display_name, got.x, got.y, got.z])
	var furetto: MonsterData = load(MONSTERS[0])
	_check(furetto.stat_value(MonsterData.Stat.MOVE_SPEED) == furetto.movement, "Velocità di movimento si legge ancora giusta (%d)" % furetto.movement)


func _check_numbers() -> void:
	_check(_near(STATS.max_life(3), 100.0) and _near(STATS.max_life(1), 60.0) and _near(STATS.max_life(5), 160.0), "vita: 60 a 1, 100 a 3, 160 a 5")
	_check(_near(STATS.max_life(2, 0.2), 96.0), "vita 2 con +20% di crescita: 96")
	_check(_near(STATS.defense_share(1), 0.1) and _near(STATS.defense_share(3), 0.3) and _near(STATS.defense_share(5), 0.5), "difesa: toglie il 10% a 1, il 30% a 3, il 50% a 5")
	_check(_near(STATS.defense_share(5, 1.0), 0.75), "difesa 5 con +100%: si ferma al 75%")


func _check_damage() -> void:
	var medusa: MonsterData = load(MONSTERS[1])
	var lumaca: MonsterData = load(MONSTERS[3])
	var tasso: MonsterData = load(MONSTERS[7])
	var fleche: TechniqueData = load("res://data/moves/signatures/fleche.tres")
	var downpour: TechniqueData = load("res://data/moves/water/downpour.tres")
	# Flèche (Fuoco, fisica) da 15 sulla medusa (Acqua, Difesa 2): resiste, poi -20%.
	var on_medusa: float = MonsterStatsConfig.damage_to_monster(15.0, fleche.type, medusa.elements(), STATS.defense_share(medusa.defense), CHART)
	_check(_near(on_medusa, 6.0), "Flèche da 15 sulla medusa: metà (resiste al Fuoco), poi -20%% di Difesa = %.2f (atteso 6)" % on_medusa)
	# Sulla lumaca (Natura, Difesa 3): debole al Fuoco, x1,5, poi -30%.
	var on_lumaca: float = MonsterStatsConfig.damage_to_monster(15.0, fleche.type, lumaca.elements(), STATS.defense_share(lumaca.defense), CHART)
	_check(_near(on_lumaca, 15.75), "Flèche da 15 sulla lumaca: x1,5 (debole al Fuoco), poi -30%% di Difesa = %.2f (atteso 15,75)" % on_lumaca)
	# Downpour (Acqua, magica) sul tasso (Corruzione, Difesa magica 2): neutro, -20%.
	var on_tasso: float = MonsterStatsConfig.damage_to_monster(15.0, downpour.type, tasso.elements(), STATS.defense_share(tasso.magic_defense), CHART)
	_check(_near(on_tasso, 12.0), "Downpour da 15 sul tasso: neutro, -20%% di Difesa magica = %.2f (atteso 12)" % on_tasso)


func _check_elite_moves() -> void:
	var physical: int = 0
	for path: String in ELITE_MOVES:
		var move: TechniqueData = load(path)
		var want: bool = ELITE_MOVES[path]
		_check(move.is_physical() == want, "%s è %s" % [move.display_name, "fisica" if want else "magica"])
		if move.is_physical():
			physical += 1
	_check(physical == 7, "delle 16 mosse degli élite 7 sono fisiche e 9 magiche (fisiche: %d)" % physical)
	var chomp: TechniqueData = load("res://data/moves/body/chomp.tres")
	_check(chomp.is_physical(), "regola: una mossa del corpo senza etichetta (Chomp) è fisica")


func _show(summary: String) -> void:
	var label := Label.new()
	label.text = summary + "\n\n" + "\n".join(_lines)
	label.position = Vector2(24, 24)
	label.add_theme_font_size_override("font_size", 15)
	add_child(label)
