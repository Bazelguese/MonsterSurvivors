class_name RunStory
extends RefCounted
## Il racconto di una partita: le tappe col loro minuto, la squadra com'era alla fine e i numeri che
## contano. Lo riempiono StoryKeeper (la partita), ZonesStory (la brughiera) e la scena del duello col
## boss; lo disegna EndScreen. Solo dati e le loro frasi.

enum Genre { START, STRONGHOLD, PACT, EVOLUTION, EVENT, RELIC, ELITE, BOSS }

## Quanto conta la prima tappa di ogni genere, e quanto meno conta ognuna di quelle dopo: così in poche
## tappe c'è un po' di tutto. Nell'ordine di Genre; partenza e boss ci sono sempre.
const WEIGHTS: PackedFloat32Array = [100.0, 5.0, 4.6, 4.2, 3.4, 2.6, 3.0, 100.0]
const NEXT_ONES: PackedFloat32Array = [0.0, 0.45, 0.7, 0.6, 0.7, 0.7, 0.6, 0.0]
## Come si contano le tappe lasciate fuori: una, più d'una.
const COUNTED: Dictionary[Genre, Array] = {
	Genre.STRONGHOLD: ["una roccaforte", "roccaforti"],
	Genre.PACT: ["un patto", "patti"],
	Genre.EVOLUTION: ["un'evoluzione", "evoluzioni"],
	Genre.EVENT: ["un evento", "eventi"],
	Genre.RELIC: ["un cimelio", "cimeli"],
	Genre.ELITE: ["un élite", "élite"],
}


## Una cosa successa.
class Step:
	var genre: Genre
	var seconds: float = 0.0
	var text: String = ""
	var picture: Texture2D
	## Se è un luogo (una creatura si vede più piccola), e il punto dell'immagine che sta sulla strada, in
	## parti: per una creatura sono i piedi.
	var is_place: bool = false
	var foot: Vector2 = Vector2(0.5, 0.94)
	## L'evento, che si disegna da solo il suo simbolo.
	var event: ZonesEventData
	## Conta un po' di più delle altre del suo genere (lo stadio di un'evoluzione).
	var bonus: float = 0.0
	## Chi (per un patto e un'evoluzione): il numero del mostro.
	var monster: int = -1

	static func of(what: Genre, when: float, words: String, image: Texture2D = null) -> Step:
		var step: Step = Step.new()
		step.genre = what
		step.seconds = when
		step.text = words
		step.picture = image
		return step


## Uno della squadra, com'è alla fine.
class Member:
	var monster: MonsterData
	## 0 = il primo.
	var stage: int = 0
	var level: int = 1


var steps: Array[Step] = []
var squad: Array[Member] = []
## Quanti della squadra erano in campo (i primi), com'era vestito il domatore e che classe era.
var fielded: int = 0
var look: TamerLook
var tamer_class: ClassData
## Se persa, chi l'ha persa torna nella partita dopo (LastNight).
var comes_back: bool = false
var won: bool = false
## Le linee nuove della collezione, nell'ordine in cui sono arrivate.
var kept: Array[MonsterData] = []
## Quanto è durata la partita, in secondi di gioco.
var seconds: float = 0.0
var defeated: int = 0
## Le roccaforti liberate e quante ce n'erano (0 = una partita senza roccaforti: si contano gli élite).
var freed: int = 0
var strongholds: int = 0
var elites: int = 0
## Il colpo più grosso di un mostro, e di chi.
var best_hit: float = 0.0
var best_name: String = ""
## Dove ti hanno preso ("alla Fonte calda"; vuoto = non si dice), e se era a terra tutta la squadra.
var fell_at: String = ""
var squad_down: bool = false
## Il duello col boss: com'è chiamato (vuoto = non ci si è arrivati), in mezzo a una frase, e i giri.
var boss_name: String = ""
var boss_inside: String = ""
var duel_rounds: int = 0
## Le miniature della mappa da cui si viene: lì c'è la tana.
var art: ZonesMapArt = preload("res://data/zones_spike/map_art.tres")
## Cosa fa davvero "riparti": nella brughiera si riparte col primo mostro e gli altri si scelgono.
var again_text: String = "Riparti con la stessa squadra"


func add(step: Step) -> void:
	steps.append(step)


func hit(amount: float, who: String) -> void:
	if amount > best_hit:
		best_hit = amount
		best_name = who


## Le tappe che si vedono, al massimo tante, nell'ordine in cui sono successe.
func shown(most: int) -> Array[Step]:
	var counts: Dictionary[Genre, int] = {}
	var ranked: Array[Step] = steps.duplicate()
	# Dentro a un genere prima chi conta di più, poi chi è successo prima.
	ranked.sort_custom(func(a: Step, b: Step) -> bool: return a.bonus > b.bonus if a.bonus != b.bonus else steps.find(a) < steps.find(b))
	var worth: Dictionary[Step, float] = {}
	for step: Step in ranked:
		var before: int = counts.get(step.genre, 0)
		counts[step.genre] = before + 1
		worth[step] = WEIGHTS[step.genre] - NEXT_ONES[step.genre] * before + step.bonus
	ranked.sort_custom(func(a: Step, b: Step) -> bool: return worth[a] > worth[b] if worth[a] != worth[b] else steps.find(a) < steps.find(b))
	var kept: Array[Step] = ranked.slice(0, most)
	return steps.filter(func(step: Step) -> bool: return kept.has(step))


## "E anche due patti e un cimelio" (vuoto se si vede tutto).
func left_out(most: int) -> String:
	var kept: Array[Step] = shown(most)
	var counts: Dictionary[Genre, int] = {}
	for step: Step in steps:
		if not kept.has(step):
			counts[step.genre] = counts.get(step.genre, 0) + 1
	var parts: PackedStringArray = PackedStringArray()
	for genre: Genre in COUNTED:
		var many: int = counts.get(genre, 0)
		if many > 0:
			parts.append(COUNTED[genre][0] if many == 1 else "%d %s" % [many, COUNTED[genre][1]])
	return "" if parts.is_empty() else "E anche %s." % listed(parts)


## Tutto il racconto in poche righe, per il pannello Output e le partite automatiche.
func told(most: int) -> String:
	var lines: PackedStringArray = PackedStringArray(["%s. %s" % [title(), sentence()]])
	for step: Step in shown(most):
		lines.append("  %s %s" % [clock(step.seconds), step.text])
	lines.append("  " + left_out(most))
	if not kept.is_empty():
		lines.append("  " + kept_line())
	for row: PackedStringArray in numbers():
		lines.append("  %s %s" % [row[0], row[1]])
	lines.append("  squadra: %s" % ", ".join(squad.map(func(member: Member) -> String: return "%s %d" % [member.monster.name_at(member.stage), member.level])))
	return "\n".join(lines)


## Chi da adesso resta ("" = nessuno di nuovo). Oltre i quattro i nomi non ci starebbero: si contano.
func kept_line() -> String:
	if kept.is_empty():
		return ""
	if kept.size() > 4:
		return "%d mostri nuovi sono con te per sempre." % kept.size()
	var names: PackedStringArray = PackedStringArray(kept.map(func(data: MonsterData) -> String: return data.name_at(0)))
	return "%s %s con te per sempre." % [listed(names), "è" if names.size() == 1 else "sono"]


func title() -> String:
	return "L'alba" if won else "La notte"


## Come è finita.
func sentence() -> String:
	var after: String = "dopo %s" % duration(seconds)
	if not boss_name.is_empty():
		if won:
			return "Hai battuto %s %s, in %s di duello." % [boss_inside, after, _rounds()]
		return "%s ti ha fermato %s, al giro %d del duello." % [boss_name, after, maxi(duel_rounds, 1)]
	if won:
		return "Hai resistito %s." % duration(seconds)
	var where: String = "" if fell_at.is_empty() else " " + fell_at
	return "%s%s, %s." % ["Hanno steso tutta la squadra" if squad_down else "Ti hanno preso", where, after]


## I numeri: [quanto, cosa].
func numbers() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = [PackedStringArray([thousands(defeated), "nemico battuto" if defeated == 1 else "nemici battuti"])]
	if strongholds > 0:
		rows.append(PackedStringArray(["%d su %d" % [freed, strongholds], "roccaforti liberate"]))
	else:
		rows.append(PackedStringArray([str(elites), "élite battuti" if elites != 1 else "élite battuto"]))
	if best_hit >= 1.0:
		rows.append(PackedStringArray([thousands(roundi(best_hit)), "il colpo più grosso%s" % ("" if best_name.is_empty() else ", di " + best_name)]))
	return rows


## "13 minuti e 24", "1 minuto", "42 secondi".
static func duration(time: float) -> String:
	var whole: int = floori(time)
	var minutes: int = whole / 60
	var rest: int = whole % 60
	if minutes == 0:
		return "1 secondo" if rest == 1 else "%d secondi" % rest
	var text: String = "1 minuto" if minutes == 1 else "%d minuti" % minutes
	return text if rest == 0 else "%s e %d" % [text, rest]


static func clock(time: float) -> String:
	return "%d:%02d" % [floori(time) / 60, floori(time) % 60]


## 12300 -> "12.300".
static func thousands(value: int) -> String:
	var digits: String = str(value)
	var out: String = ""
	while digits.length() > 3:
		out = ".%s%s" % [digits.right(3), out]
		digits = digits.left(-3)
	return digits + out


func _rounds() -> String:
	return "un giro" if duel_rounds <= 1 else "%d giri" % duel_rounds


## "una cosa, un'altra e la terza".
static func listed(parts: PackedStringArray) -> String:
	if parts.size() == 1:
		return parts[0]
	return "%s e %s" % [", ".join(parts.slice(0, -1)), parts[-1]]
