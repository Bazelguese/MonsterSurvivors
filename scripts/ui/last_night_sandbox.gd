class_name LastNightSandbox
extends RefCounted
## Per le prove della notte scorsa: un file loro, mai quello vero di chi gioca. enter() in _enter_tree, leave()
## alla fine. Il numero del programma nel nome: due prove insieme non si disturbano.


static func enter() -> void:
	LastNight.file = "user://notte_prova_%d.json" % OS.get_process_id()
	LastNight.on_trial = true
	LastNight.forget()


## Una partita persa così: i file dei mostri con lo stadio ("furetto:2", 0 = il primo).
static func lose(team: PackedStringArray, where: String, tamer_class: ClassData = null, look: TamerLook = null) -> void:
	var story: RunStory = RunStory.new()
	for one: String in team:
		var member: RunStory.Member = RunStory.Member.new()
		member.monster = load("res://data/monsters/%s.tres" % one.get_slice(":", 0))
		member.stage = int(one.get_slice(":", 1)) if ":" in one else 0
		story.squad.append(member)
	story.fielded = story.squad.size()
	story.fell_at = where
	story.tamer_class = tamer_class
	story.look = look
	LastNight.keep(story)


static func leave() -> void:
	LastNight.forget()
