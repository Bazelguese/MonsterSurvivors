class_name RosterLines
extends RefCounted
## Per le prove: i file di tutte le linee del gioco ("falena"), nell'ordine del roster. Una linea nuova
## entra da sola in tutte le prove che le passano in rassegna.

const ROSTER: RosterData = preload("res://data/config/roster.tres")


static func files() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	for monster: MonsterData in ROSTER.monsters:
		all.append(monster.resource_path.get_file().get_basename())
	return all
