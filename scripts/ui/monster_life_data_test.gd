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
	"res://data/monsters/falena.tres",
	"res://data/monsters/scarabeo.tres",
	"res://data/monsters/barracuda.tres",
	"res://data/monsters/sfinge.tres",
	"res://data/monsters/squalo.tres",
	"res://data/monsters/lombrico.tres",
	"res://data/monsters/coniglio.tres",
	"res://data/monsters/leone.tres",
	"res://data/monsters/agnello.tres",
	"res://data/monsters/scorpione.tres",
	"res://data/monsters/pipistrello.tres",
	"res://data/monsters/axolotl.tres",
	"res://data/monsters/cavalluccio.tres",
	"res://data/monsters/cervo.tres",
	"res://data/monsters/scoiattolo.tres",
	"res://data/monsters/clamidosauro.tres",
	"res://data/monsters/elefante.tres",
	"res://data/monsters/pescepalla.tres",
	"res://data/monsters/upupa.tres",
	"res://data/monsters/formica.tres",
	"res://data/monsters/cuculo.tres",
	"res://data/monsters/martin.tres",
	"res://data/monsters/istrice.tres",
	"res://data/monsters/lucciola.tres",
	"res://data/monsters/ghepardo.tres",
	"res://data/monsters/rana.tres",
	"res://data/monsters/gipeto.tres",
	"res://data/monsters/bruco.tres",
	"res://data/monsters/grillo.tres",
	"res://data/monsters/canocchia.tres",
	"res://data/monsters/casuario.tres",
	"res://data/monsters/diavolo.tres",
	"res://data/monsters/cactus.tres",
	"res://data/monsters/calamaro.tres",
	"res://data/monsters/rana_pescatrice.tres",
	"res://data/monsters/chitone.tres",
	"res://data/monsters/vespa.tres",
	"res://data/monsters/planaria.tres",
	"res://data/monsters/fregata.tres",
	"res://data/monsters/ragno.tres",
	"res://data/monsters/megattera.tres",
	"res://data/monsters/granchio.tres",
	"res://data/monsters/ratto_canguro.tres",
	"res://data/monsters/serpente.tres",
	"res://data/monsters/geco.tres",
	"res://data/monsters/stella_canestro.tres",
]
## Vita, Difesa e Difesa magica delle schede di docs/MOSTRI.md, nello stesso ordine.
const SHEET: Array[Vector3i] = [
	Vector3i(3, 2, 2), Vector3i(2, 2, 4), Vector3i(3, 4, 2), Vector3i(4, 3, 3),
	Vector3i(2, 1, 3), Vector3i(3, 2, 3), Vector3i(5, 5, 2), Vector3i(4, 3, 2),
	Vector3i(3, 1, 3), Vector3i(3, 4, 2), Vector3i(3, 2, 2), Vector3i(3, 3, 3),
	Vector3i(4, 4, 1), Vector3i(4, 2, 3), Vector3i(2, 2, 3), Vector3i(3, 2, 3),
	Vector3i(4, 3, 2), Vector3i(4, 5, 1), Vector3i(2, 2, 2), Vector3i(5, 1, 3),
	Vector3i(2, 3, 3), Vector3i(3, 2, 2), Vector3i(2, 1, 3), Vector3i(2, 2, 1),
	Vector3i(5, 3, 2), Vector3i(4, 4, 3), Vector3i(2, 1, 4), Vector3i(4, 5, 3),
	Vector3i(5, 2, 2), Vector3i(2, 1, 1), Vector3i(3, 4, 1), Vector3i(1, 1, 3),
	Vector3i(3, 2, 2), Vector3i(3, 2, 3), Vector3i(3, 3, 2), Vector3i(2, 3, 2),
	Vector3i(3, 3, 2), Vector3i(3, 3, 2), Vector3i(3, 2, 1), Vector3i(5, 4, 3),
	Vector3i(4, 3, 1), Vector3i(1, 1, 2), Vector3i(3, 2, 2), Vector3i(4, 5, 2),
	Vector3i(1, 3, 1), Vector3i(5, 2, 4), Vector3i(1, 1, 1), Vector3i(3, 3, 2),
	Vector3i(5, 2, 2), Vector3i(4, 5, 3), Vector3i(2, 3, 3), Vector3i(2, 1, 2), Vector3i(3, 2, 2), Vector3i(4, 3, 2),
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
	_check(PROGRESSION.life_stats_in_cards, "la carta statistica propone anche Vita e difese (acceso dal passo V5)")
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
	_check(count == 10, "le statistiche sono 10 (sono %d)" % count)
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
	_check(_near(STATS.max_life(3), 70.0) and _near(STATS.max_life(1), 40.0) and _near(STATS.max_life(5), 110.0), "vita: 40 a 1, 70 a 3, 110 a 5")
	_check(_near(STATS.max_life(2, 0.2), 66.0), "vita 2 con +20% di crescita: 66")
	# Difesa alla League of Legends: punti / (punti + 100), 20 punti per valore.
	_check(_near(STATS.defense_share(1), 20.0 / 120.0) and _near(STATS.defense_share(3), 60.0 / 160.0) and _near(STATS.defense_share(5), 0.5),
			"difesa: toglie il 17%% a 1 (%.3f), il 38%% a 3 (%.3f), il 50%% a 5 (%.3f)" % [STATS.defense_share(1), STATS.defense_share(3), STATS.defense_share(5)])
	_check(_near(STATS.defense_share(5, 1.0), 200.0 / 300.0), "difesa 5 con +100%%: toglie il 67%% (%.3f), ogni punto rende meno" % STATS.defense_share(5, 1.0))
	_check(STATS.defense_share(5, 50.0) < 1.0 and STATS.defense_share(5, 50.0) > 0.95, "anche enorme non toglie mai tutto il danno (%.4f)" % STATS.defense_share(5, 50.0))
	# Ogni punto vale la stessa vita in più: con 100 punti si regge il doppio, con 200 il triplo.
	_check(_near(1.0 / (1.0 - STATS.defense_share(5)), 2.0) and _near(1.0 / (1.0 - STATS.defense_share(5, 1.0)), 3.0), "100 punti = vita che regge il doppio, 200 punti = il triplo")


func _check_damage() -> void:
	var medusa: MonsterData = load(MONSTERS[1])
	var lumaca: MonsterData = load(MONSTERS[3])
	var tasso: MonsterData = load(MONSTERS[7])
	var fleche: TechniqueData = load("res://data/moves/signatures/fleche.tres")
	var downpour: TechniqueData = load("res://data/moves/water/downpour.tres")
	# Flèche (Fuoco, fisica) da 15 sulla medusa (Acqua, Difesa 2 = 40 punti): resiste, poi x100/140.
	var on_medusa: float = MonsterStatsConfig.damage_to_monster(15.0, fleche.type, medusa.elements(), STATS.defense_share(medusa.defense), CHART)
	_check(_near(on_medusa, 7.5 * 100.0 / 140.0), "Flèche da 15 sulla medusa: metà (resiste al Fuoco), poi x100/140 di Difesa = %.2f (atteso 5,36)" % on_medusa)
	# Sulla lumaca (Natura, Difesa 3 = 60 punti): debole al Fuoco, x1,5, poi x100/160.
	var on_lumaca: float = MonsterStatsConfig.damage_to_monster(15.0, fleche.type, lumaca.elements(), STATS.defense_share(lumaca.defense), CHART)
	_check(_near(on_lumaca, 22.5 * 100.0 / 160.0), "Flèche da 15 sulla lumaca: x1,5 (debole al Fuoco), poi x100/160 di Difesa = %.2f (atteso 14,06)" % on_lumaca)
	# Downpour (Acqua, magica) sul tasso (Corruzione, Difesa magica 2 = 40 punti): neutro, x100/140.
	var on_tasso: float = MonsterStatsConfig.damage_to_monster(15.0, downpour.type, tasso.elements(), STATS.defense_share(tasso.magic_defense), CHART)
	_check(_near(on_tasso, 15.0 * 100.0 / 140.0), "Downpour da 15 sul tasso: neutro, x100/140 di Difesa magica = %.2f (atteso 10,71)" % on_tasso)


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
