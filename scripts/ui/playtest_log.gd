class_name PlaytestLog
extends CanvasLayer
## Registro di playtest: conta come viene usato il Focus durante una run e a
## fine run mostra un riepilogo, lo stampa nel pannello Output di Godot e lo
## aggiunge a un file. Serve a misurare il gate della fase 1: "il Focus si usa
## da solo ogni 15-30 s, senza restare sempre acceso". Gira a tempo reale.

## Il bersaglio del gate: secondi reali tra un uso del Focus e il successivo.
const GATE_MIN_SECONDS: float = 15.0
const GATE_MAX_SECONDS: float = 30.0
const LOG_FOLDER: String = "user://playtest"
const LOG_FILE: String = "user://playtest/registro.txt"

@onready var _panel: PanelContainer = %SummaryPanel
@onready var _text: Label = %SummaryText

var _running: bool = true
var _real_seconds: float = 0.0
var _focus_open: bool = false
var _focus_seconds: float = 0.0
var _openings: int = 0
var _useful_openings: int = 0  # aperture con almeno una tecnica confermata
var _queued_in_this_opening: int = 0
var _from_queue: int = 0
var _direct: int = 0
var _defeated: int = 0

var _squad_names: PackedStringArray = PackedStringArray()
var _all_outs: int = 0
var _level: int = 0
var _rerolls: int = 0
var _cards_chosen: PackedStringArray = PackedStringArray()
var _cards_discarded: PackedStringArray = PackedStringArray()
var _class_name: String = ""
var _reactions: int = 0


func _ready() -> void:
	_panel.visible = false


func _process(delta: float) -> void:
	if not _running:
		return
	_real_seconds += delta
	if _focus_open:
		_focus_seconds += delta


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	if not _running or active == _focus_open:
		return
	_focus_open = active
	if active:
		_openings += 1
		_queued_in_this_opening = 0
	elif _queued_in_this_opening > 0:
		_useful_openings += 1


## Da collegare al segnale technique_queued della squadra.
func on_technique_queued() -> void:
	_queued_in_this_opening += 1


## Da collegare al segnale technique_unqueued della squadra.
func on_technique_unqueued() -> void:
	_queued_in_this_opening = maxi(_queued_in_this_opening - 1, 0)


## Da collegare al segnale technique_launched della squadra.
func on_technique_launched(_slot: int, _technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2, from_queue: bool) -> void:
	if not _running:
		return
	if from_queue:
		_from_queue += 1
	else:
		_direct += 1


## Da collegare al segnale enemies_defeated dell'orda.
func on_enemies_defeated(total: int) -> void:
	_defeated = total


## Da collegare al segnale xp_changed della progressione.
func on_xp_changed(_xp: float, _needed: float, level: int) -> void:
	_level = level


## Da collegare al segnale cards_resolved della progressione: le carte scelte
## e quelle scartate (anche con una rimescolata) finiscono nel registro.
func on_cards_resolved(chosen: CardData, discarded: Array[CardData]) -> void:
	if not _running:
		return
	if chosen != null:
		_cards_chosen.append(chosen.display_name)
	else:
		_rerolls += 1
	for card: CardData in discarded:
		_cards_discarded.append(card.display_name)


## Da collegare al segnale class_chosen della schermata di scelta.
func on_class_chosen(tamer_class: ClassData) -> void:
	_class_name = tamer_class.display_name


## Da collegare al segnale reactions_triggered dell'orda.
func on_reactions_triggered(_reaction: ReactionData, positions: PackedVector2Array, _links: PackedVector2Array) -> void:
	if _running:
		_reactions += positions.size()


## Da collegare al segnale all_out_hit del sistema All-Out.
func on_all_out_hit() -> void:
	if _running:
		_all_outs += 1


## Da collegare al segnale squad_chosen della schermata di scelta: la squadra
## finisce nel registro.
func on_squad_chosen(monsters: Array[MonsterData]) -> void:
	_squad_names.clear()
	for data: MonsterData in monsters:
		_squad_names.append(data.display_name)


## Da collegare al segnale run_ended del sistema Run.
func on_run_ended(survived: bool, elapsed: float) -> void:
	if not _running:
		return
	# Un Focus ancora aperto alla fine conta, se dentro c'era almeno una tecnica.
	if _focus_open and _queued_in_this_opening > 0:
		_useful_openings += 1
	_running = false
	var report: String = _build_report(survived, elapsed)
	_text.text = report + ("\n\nR: nuova run con la stessa squadra\nC: cambia squadra" if not _squad_names.is_empty() else "\n\nR: nuova run")
	_text.add_theme_color_override(&"font_color", Color(0.6, 1.0, 0.6) if survived else Color(1.0, 0.65, 0.5))
	_panel.visible = true
	print(report)
	_save(report)


func _build_report(survived: bool, elapsed: float) -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("=== Run del %s ===" % Time.get_datetime_string_from_system(false, true))
	if survived:
		lines.append("Esito: SOPRAVVISSUTO fino a %s di gioco" % _clock(elapsed))
	else:
		lines.append("Esito: SCONFITTA a %s di gioco" % _clock(elapsed))
	if not _squad_names.is_empty():
		lines.append("Squadra: %s" % ", ".join(_squad_names))
	if _class_name != "":
		lines.append("Classe: %s" % _class_name)
	lines.append("Durata reale: %s" % _clock(_real_seconds))
	lines.append("Focus aperto %d volte, di cui %d con almeno una tecnica" % [_openings, _useful_openings])
	if _useful_openings > 0:
		var every: float = _real_seconds / _useful_openings
		var verdict: String = "nel bersaglio del gate"
		if every < GATE_MIN_SECONDS:
			verdict = "più spesso del bersaglio del gate"
		elif every > GATE_MAX_SECONDS:
			verdict = "più di rado del bersaglio del gate"
		lines.append("Focus usato in media ogni %.0f s reali: %s (%d-%d s)" % [every, verdict, int(GATE_MIN_SECONDS), int(GATE_MAX_SECONDS)])
	else:
		lines.append("Focus mai usato per lanciare una tecnica (il gate chiede ogni %d-%d s)" % [int(GATE_MIN_SECONDS), int(GATE_MAX_SECONDS)])
	var share: float = 100.0 * _focus_seconds / maxf(_real_seconds, 0.001)
	var per_minute: float = _openings / maxf(_real_seconds / 60.0, 0.001)
	lines.append("Tempo con il Focus aperto: %.0f%% della run, %.1f aperture al minuto" % [share, per_minute])
	lines.append("Tecniche lanciate: %d dalla coda del Focus, %d con i tasti" % [_from_queue, _direct])
	lines.append("All-Out lanciati: %d" % _all_outs)
	if _level > 0:
		lines.append("Livello raggiunto: %d, rimescolate usate: %d" % [_level, _rerolls])
		lines.append("Carte scelte: %s" % (", ".join(_cards_chosen) if not _cards_chosen.is_empty() else "nessuna"))
		lines.append("Carte scartate: %s" % (", ".join(_cards_discarded) if not _cards_discarded.is_empty() else "nessuna"))
	lines.append("Nemici che hanno fatto una reazione: %d" % _reactions)
	lines.append("Nemici sconfitti: %d" % _defeated)
	return "\n".join(lines)


func _clock(seconds: float) -> String:
	var whole: int = int(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]


# Aggiunge il riepilogo in fondo al file del registro, così le run si accumulano.
func _save(report: String) -> void:
	DirAccess.make_dir_recursive_absolute(LOG_FOLDER)
	var file: FileAccess = FileAccess.open(LOG_FILE, FileAccess.READ_WRITE if FileAccess.file_exists(LOG_FILE) else FileAccess.WRITE)
	if file == null:
		push_warning("Registro di playtest: non riesco a scrivere il file %s" % LOG_FILE)
		return
	file.seek_end()
	file.store_string(report + "\n\n")
	file.close()
	print("Registro salvato in: ", ProjectSettings.globalize_path(LOG_FILE))
