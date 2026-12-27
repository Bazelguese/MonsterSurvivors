class_name CommonMovesData
extends Resource
## Le mosse comuni (docs/nuovo_sistema/mosse.md): le può imparare qualunque
## mostro, dallo stesso livello. I valori veri sono in data/config/common_moves.tres,
## che ogni mostro ha nel campo common_moves (MonsterData).

## Una riga per mossa: level 0 = c'è dall'inizio, fra le mosse d'inizio partita;
## se no il livello del mostro da cui le carte "mossa nuova" la possono dare.
@export var entries: Array[MoveEntry] = []


## Le mosse che un mostro di livello level può avere; from: solo da questo livello in su.
func moves_at(level: int, from: int = 0) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for entry: MoveEntry in entries:
		if entry != null and entry.exists() and entry.level <= level and entry.level >= from:
			list.append(entry.move)
	return list
