class_name RosterLines
extends RefCounted
## Per le prove: i file di tutte le linee del gioco ("falena"), nell'ordine del roster. Una linea nuova
## entra da sola in tutte le prove che le passano in rassegna.

const ROSTER: RosterData = preload("res://data/config/roster.tres")
## Chi non mangia ancora i frutti dell'attacco base: gli manca la scheda in data/base_shots/. Quando
## arriva va tolto da qui (lo controlla test_fruit_eight, gruppo schede).
const NO_FRUITS_YET: PackedStringArray = ["cavalluccio", "cervo", "scoiattolo", "clamidosauro", "elefante", "pescepalla", "upupa", "formica", "cuculo", "martin", "istrice", "lucciola", "ghepardo", "rana", "gipeto", "bruco", "grillo", "canocchia", "casuario", "diavolo", "cactus", "calamaro", "rana_pescatrice", "chitone", "vespa", "planaria", "fregata", "ragno", "megattera", "granchio", "ratto_canguro", "serpente", "geco", "stella_canestro"]


static func files() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	for monster: MonsterData in ROSTER.monsters:
		all.append(monster.resource_path.get_file().get_basename())
	return all


## Solo chi mangia i frutti dell'attacco base.
static func eaters() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	for line: String in files():
		if not NO_FRUITS_YET.has(line):
			all.append(line)
	return all
