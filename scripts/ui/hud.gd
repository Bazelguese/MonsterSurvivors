class_name Hud
extends CanvasLayer
## HUD di gioco: la barra del Focus, un velo sullo schermo mentre il Focus è
## aperto e una casella per ogni mostro della squadra: il tasto che lo sceglie
## nella ruota del Focus ([1], [2], [3]) col suo nome, e sotto le sue tecniche
## (da 1 a 4) con la loro ricarica. Nella casella ci sono anche il livello e la
## barretta dell'esperienza (se nella scena ci sono i Livelli dei mostri;
## quando sale di livello la scritta diventa "Liv. N!" per un attimo), il nome
## della passiva attiva, a che punto è l'evoluzione ("Evolve: Liv. 5",
## "Frammenti 3/10 · o Liv. 12"), sotto il prossimo obiettivo delle mosse
## ("Rallenta 37/100 → Downpour") e, per il lemure, la batteria. Sotto il
## nome di una tecnica, i pallini dei potenziamenti presi (un gruppo per tipo,
## del colore del tipo: passo M9 del piano delle mosse). Gira a tempo reale.
## Dal 2026-12-19 in veste Elettrico (passo U1): caselle inclinate del colore
## dell'elemento con la luce attorno, barre inclinate, scritte coi caratteri
## della veste (ElectricUi) e col bordo scuro.
## Le caselle complete descritte qui sopra sono la "scheda": compaiono al posto dei musi tenendo premuto
## Tab (azione hud_details), fuori dal Focus.
## Dal 2026-12-27 (smalto, passo S1 di docs/superpowers/specs/2026-12-27-interfaccia-smalto-design.md) al
## posto delle caselle ci sono i musi in basso a sinistra (HudStrip), e il medaglione del domatore in
## alto a sinistra (TamerMedal) con sotto la riserva; l'esperienza è un filo lungo il bordo basso.
## Dal 2026-12-26 (deciso da Davide, bozzetti 1 e 2 di docs/bozze/interfaccia): ogni zona dello
## schermo ha un solo compito. Al centro in alto una cosa sola (HudCenter), sotto il radar gli
## avvisi (HudNotices), sopra la squadra un tasto (HudPrompt), sotto il domatore quello che dura
## (HudConditions), sotto il Focus la barra dell'All-Out (AllOutBar). Chi ha qualcosa da dire manda un
## HudMessage a on_message_told e non sceglie un posto.

## Larghezza minima della casella di un mostro; i nomi lunghi vanno a capo.
## I riquadri occupati dai cartelli: chi scrive sul mondo ci passa sotto (HudPiece.below).
signal boards_changed(boards: Array[Rect2])
## Il volto del domatore com'è vestito, e la stoffa della sua sciarpa: per le carte che riceve lui.
signal tamer_pictured(face: Texture2D, cloth: EnamelTones)

const PANEL_WIDTH: float = 326.0
## La scheda di Tab (smalto): margini dentro la lastra, e le grandezze delle scritte.
const SHEET_PAD: Vector2 = Vector2(18.0, 14.0)
const SHEET_NAME: int = 36
const SHEET_TEXT: int = 24
## Per quanti secondi la scritta del livello resta accesa dopo una salita.
const LEVEL_UP_SECONDS: float = 1.3
const LEVEL_UP_COLOR: Color = Color(1.0, 0.88, 0.35)
const EVOLUTION_COLOR: Color = Color(0.7, 1.0, 0.75, 0.9)
const VALUES_COLOR: Color = Color(0.86, 0.9, 1.0, 0.92)
const GOAL_COLOR: Color = Color(0.75, 0.88, 1.0, 0.9)
## Vita dei mostri (V8): colore della vita, della vita bassa (sotto questa
## parte della massima) e di "a terra".
const LIFE_COLOR: Color = Color(0.55, 1.0, 0.6)
const LOW_LIFE_COLOR: Color = Color(1.0, 0.6, 0.35)
const LOW_LIFE_SHARE: float = 0.35
const DOWN_COLOR: Color = Color(0.72, 0.72, 0.8)

## In Focus le caselle dei mostri scivolano giù di tanto (pixel) e svaniscono.
const SLOTS_SLIDE_DISTANCE: float = 60.0
const SLOTS_SLIDE_SECONDS: float = 0.2
## I pallini dei potenziamenti: lato (pixel), spazio fra due pallini e fra due tipi.
const UPGRADE_DOT_SIZE: float = 10.0
const UPGRADE_DOT_GAP: int = 3
const UPGRADE_GROUP_GAP: float = 9.0
## Di quanto la fila dei pallini rientra, per stare sotto il nome (pixel).
const UPGRADE_ROW_INDENT: int = 30

## I tipi di potenziamento delle mosse, per il colore dei pallini. Vuoto: pallini dorati.
@export var move_upgrades: MoveUpgradesConfig
## Vita dei mostri (V8): per quanti secondi sta a terra un mostro (il conto
## alla rovescia nella sua casella).
@export var health_config: MonsterHealthConfig

@onready var _veil: ColorRect = %FocusVeil
@onready var _slots: HBoxContainer = %TechniqueSlots
@onready var _clock: Label = %RunClock

# I segnali possono arrivare prima che l'HUD sia pronto: i valori si tengono
# qui e si mostrano appena possibile.
var _amount: float = 0.0
var _maximum: float = 1.0
var _active: bool = false
var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _names: PackedStringArray = PackedStringArray()  # nome dello stadio di ogni mostro
# Batteria: per ogni mostro che ce l'ha, Vector2i(carica, capienza).
var _battery: Dictionary = {}
var _battery_bars: Dictionary = {}  # mostro -> ProgressBar nella sua prima casella
var _battery_labels: Dictionary = {}  # mostro -> Label
var _gauges: Dictionary = {}  # mostro -> [nome, quanto, massimo] (calore, anelli, sigilli)
var _gauge_bars: Dictionary = {}
var _gauge_labels: Dictionary = {}
var _ardor: Dictionary = {}  # mostro -> Vector2(ardore, massimo)
var _ardor_bars: Dictionary = {}  # mostro -> ProgressBar nella sua casella
var _ardor_labels: Dictionary = {}  # mostro -> Label
var _heartbeat: Dictionary = {}  # mostro -> Vector2(battito, massimo)
var _heartbeat_bars: Dictionary = {}  # mostro -> ProgressBar nella sua casella
var _heartbeat_labels: Dictionary = {}  # mostro -> Label
var _burrow: Dictionary = {}  # mostro -> Vector2(carica sotto terra, massimo)
var _burrow_bars: Dictionary = {}  # mostro -> ProgressBar nella sua casella
var _burrow_labels: Dictionary = {}  # mostro -> Label
var _hunger: Dictionary = {}  # mostro -> Vector2(fame, massimo)
var _hunger_bars: Dictionary = {}  # mostro -> ProgressBar nella sua casella
var _hunger_labels: Dictionary = {}  # mostro -> Label
# Livello di ogni mostro: Vector3(livello, esperienza, quanta ne serve).
var _levels: Dictionary = {}
var _level_bars: Dictionary = {}  # mostro -> ProgressBar nella sua prima casella
var _level_labels: Dictionary = {}  # mostro -> Label
var _level_up_left: Dictionary = {}  # mostro -> secondi reali di "Liv. N!" che restano
var _passive_names: PackedStringArray = PackedStringArray()  # passiva attiva di ogni mostro ("" = nessuna)
# Evoluzione: mostro -> testo ("" = stadio finale), e le scritte nelle caselle.
var _evolution_texts: Dictionary = {}
var _evolution_labels: Dictionary = {}
# Le dieci statistiche di ogni mostro (sistema nuovo) e la loro scritta.
var _values: Dictionary[int, PackedFloat32Array] = {}
var _values_labels: Dictionary[int, Label] = {}
# Obiettivi delle mosse: mostro -> testo ("" = nessuno che si conta), e le scritte.
var _goal_texts: Dictionary = {}
var _goal_labels: Dictionary = {}
## Vita dei mostri (passo V8): vita e vita massima di ogni mostro (Vector2),
## chi è a terra (mostro -> secondi al rialzo), e le righe della casella.
var _monster_life: Dictionary = {}
var _monster_down: Dictionary = {}
var _life_bars: Dictionary = {}  # mostro -> ProgressBar
var _life_labels: Dictionary = {}  # mostro -> Label
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _queue: PackedInt32Array = PackedInt32Array()
var _run_elapsed: float = -1.0
var _run_duration: float = 0.0
var _cooldown_labels: Array[Label] = []
# I potenziamenti presi da ogni tecnica (technique_upgrades_changed), e la
# fila dei loro pallini sotto il nome.
var _upgrades: Array = []
# La riserva (R3): chi è in campo, posto per posto (vuoto = tutti). Una casella
# per posto.
var _field: PackedInt32Array = PackedInt32Array()
var _upgrade_boxes: Array[HBoxContainer] = []

# All-Out: la targhetta (solo se nella scena c'è il sistema All-Out) e il lampo quando colpisce.
const FLASH_SECONDS: float = 0.35
var _all_out: AllOutBar
# Le zone dello schermo, e il foglio che le tiene: via mentre si sceglie.
var _board: Control
var _center: HudCenter
var _notices: HudNotices
var _boards: Array[Rect2] = []
var _prompt: HudPrompt
var _conditions: HudConditions
var _alert: HudAlert
var _choosing: bool = false
var _clock_total: Label
var _xp_line: EnamelSheet
var _xp_look: String = ""
var _xp: float = -1.0
var _xp_needed: float = 1.0
var _xp_level: int = 1
# Ondate: il conto alla rovescia di quella che arriva (secondi di gioco).
var _wave_left: float = 0.0
var _wave_next: HudMessage
var _sim_speed: float = 1.0
var _class_text: String = ""
var _flash: ColorRect
var _all_out_charge: float = -1.0
var _all_out_max: float = 1.0
var _all_out_next: float = 1.0
var _flash_left: float = 0.0
# Reazioni: il nome dell'ultima, per un attimo, sotto il centro.
const REACTION_SECONDS: float = 1.6
var _reaction_label: Label
var _reaction_left: float = 0.0
var _pulse: float = 0.0
# Élite: il conto alla rovescia fra gli avvisi, e poi "è arrivato".
const ELITE_ARRIVED_SECONDS: float = 2.5
var _elite_left: float = 0.0  # secondi di gioco all'arrivo (annuncio acceso)
var _elite_arrived_left: float = 0.0  # secondi reali di "è arrivato" che restano
var _elite_name: String = ""
var _run_over: bool = false  # a run finita gli annunci degli élite non si accendono più
var _elite_element: TypeData
# Attacchi degli élite in carica: "Attenzione" e il nome della tecnica.
const WARNING_COLOR: Color = Color(1.0, 0.42, 0.55)
var _warnings: Dictionary = {}  # numero dell'attacco -> nome della tecnica
# Patto della rinuncia: l'avviso "level-up saltato", per qualche secondo vero.
const NOTICE_SECONDS: float = 2.5
const NOTICE_COLOR: Color = Color(1.0, 0.85, 0.45)
var _notice: String = ""
var _notice_left: float = 0.0


var _slots_tween: Tween = null
var _camera_busy: bool = false

## Il filo dell'esperienza lungo il bordo basso: quanto è alto, e quanto lo è il suo fondo.
const XP_TALL: float = 6.0
const XP_BACK: float = 9.0
## L'azione che, tenuta premuta, mostra la scheda completa al posto della striscia.
const DETAILS_ACTION: StringName = &"hud_details"
## Cosa si vede in basso: la striscia, la scheda completa (Tab) o niente (Focus e raffica).
enum BottomView { STRIP, DETAILS, NONE }
var _strip: HudStrip
# Quello che serve solo mentre si gioca (orologio, All-Out, ondate, esperienza, avvisi): nel
# Focus e nella raffica svanisce tutto insieme (chiesto da Davide il 2026-12-26).
var _play: Control
# Il domatore: volto, vita e Focus, in alto a sinistra.
var _medal: TamerMedal
## Il ritratto di quando nessuno ha ancora detto che classe è (le scene di prova).
@export var plain_face: Texture2D
@export var wardrobe: GearWardrobeData
var _look: TamerLook = TamerLook.new()
var _strip_drop: float = 0.0  # di quanto la striscia è scesa (pixel)
# Qualcosa è cambiato: la striscia si riempie una volta sola, al prossimo frame.
var _strip_dirty: bool = false
var _bottom_view: BottomView = BottomView.STRIP
var _details_held: bool = false
var _sprites: Array[Texture2D] = []
var _tamer_hp: int = -1
var _tamer_max_hp: int = 1
# La ricarica più lunga vista da quando la mossa è partita: quanto è piena la barretta.
var _cooldown_peaks: PackedFloat32Array = PackedFloat32Array()

func _ready() -> void:
	add_to_group(HudCurtain.IN_MENU)
	_build_play()
	_build_slots()
	_build_labels()
	_build_zones()
	_build_strip()
	_dress()
	_refresh()
	_show_bottom(_wanted_bottom(), true)


# Il foglio delle scritte della partita, sopra al velo; ci entra anche l'orologio della scena.
func _build_play() -> void:
	_play = Control.new()
	_play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_play)
	_clock.reparent(_play, false)


# Lo smalto per orologio, reazioni e scheda di Tab; il resto tiene il tema comune.
func _dress() -> void:
	for child: Node in get_children():
		if child is Control:
			(child as Control).theme = ElectricUi.theme()
	# La scheda di Tab è già di smalto: il suo carattere e l'ombra netta.
	var paper: Theme = Theme.new()
	paper.default_font = Enamel.CONFIG.font
	paper.set_color(&"font_shadow_color", &"Label", Enamel.CONFIG.shadow)
	paper.set_constant(&"shadow_offset_x", &"Label", 2)
	paper.set_constant(&"shadow_offset_y", &"Label", 2)
	paper.set_constant(&"line_spacing", &"Label", -4)
	_slots.theme = paper
	for label: Label in [_clock, _clock_total, _reaction_label]:
		label.theme = paper
		label.add_theme_constant_override(&"outline_size", 0)
	_clock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_clock.offset_left = -CLOCK_RIGHT - CLOCK_WIDE
	_clock.offset_right = -CLOCK_RIGHT
	_clock.offset_top = 8.0
	_clock.offset_bottom = 64.0
	_clock.rotation = -0.03
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.add_theme_font_size_override(&"font_size", 42)
	_clock.add_theme_color_override(&"font_color", Enamel.CONFIG.paper)
	for label: Label in [_clock, _reaction_label]:
		label.add_theme_constant_override(&"shadow_offset_x", 4)
		label.add_theme_constant_override(&"shadow_offset_y", 4)


func _process(delta: float) -> void:
	_pulse += delta
	var step: float = delta / HudCurtain.FADE_SECONDS
	_play.modulate.a = move_toward(_play.modulate.a, 1.0 if _playing() else 0.0, step)
	# Il medaglione resta nel Focus: dice quanto Focus c'è da spendere. Mentre si sceglie se ne va.
	_medal.modulate.a = move_toward(_medal.modulate.a, 0.0 if (_camera_busy or _choosing) and not _active else 1.0, step)
	_medal.fade_level(_play.modulate.a)
	var held: bool = InputMap.has_action(DETAILS_ACTION) and Input.is_action_pressed(DETAILS_ACTION)
	if held != _details_held:
		_details_held = held
		_medal.set_details(held)
		_clock_total.visible = held and _clock.visible
		_show_bottom(_wanted_bottom())
	if _strip_dirty:
		_refresh_strip()
	_board.modulate.a = move_toward(_board.modulate.a, 0.0 if _choosing or _run_over else 1.0, step)
	# Mentre si sceglie se ne vanno anche All-Out e orologio: starebbero sotto le scritte della scelta.
	_all_out.modulate.a = _board.modulate.a
	_clock.modulate.a = _board.modulate.a
	_clock_total.modulate.a = _board.modulate.a
	# La squadra resta, più piccola: chi sceglie vuole vederne la vita, ma le fasce arrivano fin quasi a lì.
	var small: float = lerpf(HudStrip.SMALL, 1.0, smoothstep(0.0, 1.0, _board.modulate.a)) if not _run_over else 1.0
	_strip.pivot_offset = Vector2(0.0, _strip.size.y)
	_strip.scale = Vector2.ONE * small
	# La scheda di Tab arriva dove sta il tasto: finché si tiene premuto, il tasto le lascia il posto.
	_prompt.modulate.a = move_toward(_prompt.modulate.a, 0.0 if _details_held else 1.0, step)
	for zone: HudPiece in [_center, _notices, _conditions]:
		zone.running = _playing() and not _choosing
	if _notices.running:
		_notices.run(delta)
	_tell_boards()
	if _wave_next != null:
		# Il conto alla rovescia segue il tempo di gioco, come l'orologio della run.
		_wave_left = maxf(_wave_left - delta * _sim_speed, 0.0)
		_wave_next.seconds = _wave_left
	if _elite_name != "" and (_playing() or _elite_arrived_left <= 0.0):
		_update_elite(delta)
	if _notice_left > 0.0 and _playing():
		_notice_left -= delta
	if _reaction_left > 0.0:
		_reaction_left -= delta
		_reaction_label.visible = _reaction_left > 0.0
		_reaction_label.modulate.a = clampf(_reaction_left / 0.4, 0.0, 1.0)
	if not _level_up_left.is_empty():
		for monster: int in _level_up_left.keys():
			_level_up_left[monster] -= delta
			if _level_up_left[monster] <= 0.0:
				_level_up_left.erase(monster)
		_refresh_levels()
		_strip_dirty = true
	if _flash_left > 0.0:
		_flash_left -= delta
		_flash.visible = _flash_left > 0.0
		_flash.color.a = 0.8 * maxf(_flash_left, 0.0) / FLASH_SECONDS


## Da collegare al segnale charge_changed del sistema All-Out.
func on_all_out_charge_changed(charge: float, maximum: float, next_multiplier: float) -> void:
	_all_out_charge = charge
	_all_out_max = maximum
	_all_out_next = next_multiplier
	_refresh()


## Da collegare al segnale reactions_triggered dell'orda: scrive per un attimo
## il nome della reazione e quanti nemici l'hanno fatta.
func on_reactions_triggered(reaction: ReactionData, positions: PackedVector2Array, _links: PackedVector2Array, _source: int) -> void:
	_reaction_label.text = "%s  x%d" % [reaction.display_name, positions.size()]
	_reaction_label.add_theme_color_override(&"font_color", reaction.element_a.color.lerp(reaction.element_b.color, 0.5).lightened(0.3))
	_reaction_left = REACTION_SECONDS


## Da collegare al segnale xp_changed della progressione: la barra
## dell'esperienza in fondo allo schermo.
func on_xp_changed(xp: float, needed: float, level: int) -> void:
	_xp = xp
	_xp_needed = needed
	_xp_level = level
	_refresh()


## Da collegare al segnale wave_changed del sistema Run: sotto il radar resta scritto
## l'elemento dominante dell'ondata in corso.
func on_wave_changed(element: TypeData, share: float) -> void:
	_wave_next = null
	_notices.put(&"wave", null)
	var text: String = "Ondata mista"
	if element != null:
		text = "Ondata di %s" % element.display_name if share >= 1.0 else "Ondata: soprattutto %s" % element.display_name
	_conditions.put(&"wave", HudMessage.say(text, "", element.color if element != null else Color.WHITE))


## Da collegare al segnale wave_announced del sistema Run: avvisa quale
## ondata sta per arrivare, con il colore del suo elemento.
func on_wave_announced(element: TypeData, seconds: float) -> void:
	_wave_left = seconds
	_wave_next = HudMessage.say("Nuova ondata", element.display_name if element != null else "Mista", element.color if element != null else Color.WHITE)
	_wave_next.seconds = seconds
	_notices.put(&"wave", _wave_next)


## Da collegare al segnale elite_announced del sistema Run: fra gli avvisi
## l'élite che arriva, con il conto alla rovescia.
func on_elite_announced(kind: EnemyData, seconds: float) -> void:
	if _run_over:
		return
	var stage: StageData = kind.stage_data()
	_elite_name = stage.display_name if stage != null else kind.display_name
	_elite_element = kind.types[0] if not kind.types.is_empty() else null
	_elite_left = seconds
	_elite_arrived_left = 0.0
	_update_elite(0.0)


## Da collegare al segnale elite_requested del sistema Run: l'élite è
## arrivato; l'annuncio lo dice per un attimo e poi sparisce.
func on_elite_requested(kind: EnemyData) -> void:
	if _run_over:
		return
	if _elite_name == "":
		var stage: StageData = kind.stage_data()
		_elite_name = stage.display_name if stage != null else kind.display_name
		_elite_element = kind.types[0] if not kind.types.is_empty() else null
	_elite_left = 0.0
	_elite_arrived_left = ELITE_ARRIVED_SECONDS
	_update_elite(0.0)


## Da collegare al segnale run_ended del sistema Run: a run finita l'annuncio
## dell'élite (anche quello che stava per arrivare) e la scritta degli
## attacchi in carica si spengono, e non tornano.
func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_run_over = true
	_elite_name = ""
	_elite_left = 0.0
	_elite_arrived_left = 0.0
	_warnings.clear()
	_refresh_warning()
	_notices.clear()


## Da collegare al segnale attack_telegraphed di EliteAttacks: finché l'area
## è segnata a terra, fra gli avvisi c'è scritto "Attenzione".
func on_elite_attack_telegraphed(attack: int, _elite: int, technique: TechniqueData, _shape: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, _seconds: float) -> void:
	if _run_over:
		return
	_warnings[attack] = technique.display_name
	_refresh_warning()


## Da collegare al segnale attack_landed di EliteAttacks.
func on_elite_attack_landed(attack: int, _elite: int, _technique: TechniqueData, _shape: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, _color: Color, _hit_tamer: bool) -> void:
	_warnings.erase(attack)
	_refresh_warning()


## Da collegare al segnale attack_cancelled di EliteAttacks.
func on_elite_attack_cancelled(attack: int, _elite: int) -> void:
	_warnings.erase(attack)
	_refresh_warning()


## Da collegare al segnale level_up_skipped della progressione (Patto della
## rinuncia): un avviso, il gioco non si ferma.
func on_level_up_skipped(level: int, reason: String) -> void:
	var why: String = "  ·  %s" % reason if reason != "" else ""
	_notice = "Livello %d  ·  scelta delle carte saltata%s" % [level, why]
	_notice_left = NOTICE_SECONDS
	_notices.put(&"", HudMessage.say("Livello %d" % level, "Scelta delle carte saltata%s" % why, NOTICE_COLOR))


## Per le prove: l'avviso del level-up saltato ("" se è spento).
func notice() -> String:
	return _notice if _notice_left > 0.0 else ""


## Per le prove: la scritta dell'attacco di un élite in carica ("" se è spenta).
func elite_warning() -> String:
	return "ATTENZIONE · %s" % " · ".join(_warned()) if not _warnings.is_empty() else ""


func _warned() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for technique_name: String in _warnings.values():
		if not names.has(technique_name):
			names.append(technique_name)
	return names


func _refresh_warning() -> void:
	var message: HudMessage = null
	if not _warnings.is_empty():
		message = HudMessage.say("Attenzione", " · ".join(_warned()), WARNING_COLOR)
		message.danger = true
	_alert.put(&"attack", message)


## Per le prove: il testo dell'annuncio dell'élite ("" se è spento).
func elite_announcement() -> String:
	if _elite_name == "":
		return ""
	var element_name: String = _elite_element.display_name if _elite_element != null else ""
	if _elite_arrived_left > 0.0:
		return "ÉLITE! | %s · %s è arrivato" % [_elite_name, element_name]
	return "ÉLITE IN ARRIVO | %s · %s — tra %d s" % [_elite_name, element_name, maxi(ceili(_elite_left), 1)]


# Il conto alla rovescia segue il tempo di gioco, "è arrivato" il tempo reale.
func _update_elite(delta: float) -> void:
	var color: Color = _elite_element.color if _elite_element != null else ElectricUi.style().white
	var line: String = "%s · %s" % [_elite_name, _elite_element.display_name if _elite_element != null else ""]
	var message: HudMessage = HudMessage.say("Élite in arrivo", line, color)
	if _elite_arrived_left > 0.0:
		_elite_arrived_left -= delta
		message.title = "Élite!"
		message.line = "%s è arrivato" % line
	else:
		_elite_left = maxf(_elite_left - delta * _sim_speed, 0.0)
		message.seconds = maxf(_elite_left, 1.0)
	if _elite_arrived_left <= 0.0 and message.seconds < 0.0:
		_elite_name = ""
		message = null
	_notices.put(&"elite", message)


## Da collegare al segnale class_status_changed del sistema All-Out: la classe
## e a che punto è la sua regola, sopra la barra dell'All-Out.
func on_class_status_changed(text: String) -> void:
	_class_text = text
	_refresh()


# Chi il boss tiene fermo nella brughiera.
var _seized: PackedInt32Array = PackedInt32Array()
var _seized_word: String = "preso"


## Da collegare al segnale barred_changed della sfida: chi sta fermo non è preso, guarda.
func on_barred_changed(active: bool) -> void:
	_seized_word = "guarda" if active else "preso"


## Da collegare al segnale seized_changed della squadra.
func on_seized_changed(monsters: PackedInt32Array) -> void:
	_seized = monsters
	_strip_dirty = true


# Classe: chi rientra, e quanto vale la sua prossima mossa.
var _returning: PackedInt32Array = PackedInt32Array()
var _return_bonus: float = 0.0


## Da collegare al segnale returning_changed del combattimento.
func on_returning_changed(monsters: PackedInt32Array, bonus: float) -> void:
	_returning = monsters
	_return_bonus = bonus
	_strip_dirty = true


# Chi sta per partire da solo, e cosa si legge sopra il suo muso.
var _fuming: Dictionary[int, String] = {}


## Da collegare al segnale fuming_changed della squadra (montone).
func on_fuming_changed(monster: int, text: String) -> void:
	_fuming.erase(monster)
	if text != "":
		_fuming[monster] = text
	_strip_dirty = true


# Quante trappole porta addosso ogni mostro.
var _carried: Dictionary[int, int] = {}


## Da collegare al segnale carried_traps_changed del combattimento (Attaccaticcio).
func on_carried_traps_changed(monster: int, count: int) -> void:
	_carried[monster] = count
	_strip_dirty = true


## Da collegare al segnale all_out_hit del sistema All-Out: lampo a tutto schermo.
func on_all_out_hit() -> void:
	_flash_left = FLASH_SECONDS


## Da collegare al segnale focus_amount_changed del sistema Tempo.
func on_focus_amount_changed(amount: float, maximum: float) -> void:
	_amount = amount
	_maximum = maximum
	_refresh()


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	_active = active
	_refresh()
	_show_bottom(_wanted_bottom())


## Da collegare al segnale view_mode_changed della camera: le caselle restano
## via anche nella raffica, finché la camera non è tornata alla vista classica.
func on_view_mode_changed(mode: int) -> void:
	_camera_busy = mode != CameraRig.Mode.CLASSIC
	_refresh()
	_show_bottom(_wanted_bottom())


# Si sta giocando: niente Focus e telecamera nella vista classica.
func _playing() -> bool:
	return not _active and not _camera_busy


## Vero se le scritte della partita (orologio, All-Out, esperienza...) si vedono. Per le prove.
func play_shown() -> bool:
	return _play.modulate.a > 0.0


# Nel Focus, della classe e dell'All-Out, solo quello che conta per scegliere la mossa;
# giocando niente (la carica e il raddoppio stanno in AllOutBar).
func _class_line() -> String:
	var parts: PackedStringArray = PackedStringArray()
	if _class_text.contains("·"):
		parts.append(_class_text)
	if _all_out_next > 1.0:
		parts.append("prossima tecnica x%d" % int(_all_out_next))
	return "  ·  ".join(parts)


# Cosa va mostrato in basso adesso. In Focus e nella raffica niente (deciso
# da Davide il 2026-12-04: le stesse informazioni sono nella lista del Focus).
func _wanted_bottom() -> BottomView:
	if not _playing():
		return BottomView.NONE
	return BottomView.DETAILS if _details_held else BottomView.STRIP


## Vero se si vede la scheda completa (tasto Tab) al posto della striscia. Per le prove.
func details_shown() -> bool:
	return _bottom_view == BottomView.DETAILS


## Vero se si vede la striscia. Per le prove.
func strip_shown() -> bool:
	return _bottom_view == BottomView.STRIP


## Le scritte della casella della striscia del mostro in quel posto della
## squadra (vedi HudStrip.shown; vuoto se non c'è). Per le prove.
func strip_card(monster: int) -> Dictionary:
	if _strip_dirty:
		_refresh_strip()
	return _strip.shown(_strip_order().find(monster))


# La striscia scivola giù e svanisce; la scheda svanisce soltanto (cresce con
# le mosse: spostarla la faceva finire sopra la barra del Focus).
func _show_bottom(view: BottomView, at_once: bool = false) -> void:
	if not is_node_ready() or (view == _bottom_view and not at_once):
		return
	_bottom_view = view
	if _slots_tween != null:
		_slots_tween.kill()
		_slots_tween = null
	var strip_alpha: float = 1.0 if view == BottomView.STRIP else 0.0
	var strip_drop: float = 0.0 if view == BottomView.STRIP else SLOTS_SLIDE_DISTANCE
	var slots_alpha: float = 1.0 if view == BottomView.DETAILS else 0.0
	if view == BottomView.DETAILS:
		_slots.visible = true
	if at_once:
		_strip.modulate.a = strip_alpha
		_set_strip_drop(strip_drop)
		_slots.modulate.a = slots_alpha
		_slots.visible = view == BottomView.DETAILS
		return
	_slots_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slots_tween.tween_property(_strip, "modulate:a", strip_alpha, SLOTS_SLIDE_SECONDS)
	_slots_tween.tween_method(_set_strip_drop, _strip_drop, strip_drop, SLOTS_SLIDE_SECONDS)
	_slots_tween.tween_property(_slots, "modulate:a", slots_alpha, SLOTS_SLIDE_SECONDS)
	if view != BottomView.DETAILS:
		_slots_tween.chain().tween_callback(func() -> void: _slots.visible = false)


func _set_strip_drop(drop: float) -> void:
	_strip_drop = drop
	_strip.offset_top = drop
	_strip.offset_bottom = drop


# La squadra e il domatore. Li riempiono _refresh_strip e _refresh.
func _build_strip() -> void:
	_strip = HudStrip.new()
	_strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_strip)
	move_child(_strip, _slots.get_index())
	_set_strip_drop(0.0)
	# Il medaglione: sotto alle scritte del Focus, sopra al velo.
	_medal = TamerMedal.new()
	_medal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_medal)
	move_child(_medal, _strip.get_index())
	_medal.set_picture(plain_face, Enamel.cloth_of(wardrobe.scarves[0]) if wardrobe != null else null)


## Per le prove: il domatore (volto, vita, Focus, livello della squadra).
func tamer_medal() -> TamerMedal:
	return _medal


## Da collegare al segnale look_chosen della scelta della squadra (arriva prima di class_chosen): cosa indossa.
func on_look_chosen(look: TamerLook) -> void:
	_look = look


## Da collegare al segnale class_chosen: il volto del medaglione è quello della classe, o, vestito dal
## guardaroba, un ritratto fatto sul momento.
func on_class_chosen(tamer_class: ClassData) -> void:
	var cloth: EnamelTones = Enamel.cloth_of(_look.scarf(tamer_class, wardrobe))
	_medal.set_picture(tamer_class.tamer_face, cloth)
	tamer_pictured.emit(tamer_class.tamer_face, cloth)
	if _look.is_plain():
		return
	var view: TamerView = TamerView.new()
	add_child(view)
	var face: Texture2D = await view.portrait(_look, tamer_class)
	if face != null:
		_medal.set_picture(face, cloth)
		tamer_pictured.emit(face, cloth)
	view.queue_free()


# Il filo dell'esperienza, lungo tutto il bordo basso.
func _refresh_xp() -> void:
	_medal.set_level(_xp_level if _xp >= 0.0 else 0, maxf(_xp, 0.0), _xp_needed)
	var view: Vector2 = _xp_line.size
	var full: float = xp_share() * view.x
	var look: String = "%d %d %s" % [int(_xp >= 0.0), int(full), view]
	if look == _xp_look:
		return
	_xp_look = look
	_xp_line.begin()
	if _xp >= 0.0:
		_xp_line.flat(PackedVector2Array([Vector2(0.0, view.y - XP_BACK), Vector2(view.x, view.y - XP_BACK), view, Vector2(0.0, view.y)]), Enamel.CONFIG.ink)
		if full >= 1.0:
			_xp_line.flat(PackedVector2Array([Vector2(0.0, view.y - XP_TALL), Vector2(full, view.y - XP_TALL), Vector2(full, view.y), Vector2(0.0, view.y)]), Enamel.CONFIG.charge.tones[2])
	_xp_line.commit()


## Quanto è pieno il filo dell'esperienza, 0-1.
func xp_share() -> float:
	return clampf(_xp / maxf(_xp_needed, 0.001), 0.0, 1.0)


## Da collegare al segnale hp_changed del domatore: la sua vita, nel medaglione.
func on_tamer_hp_changed(hp: int, max_hp: int) -> void:
	_tamer_hp = maxi(hp, 0)
	_tamer_max_hp = maxi(max_hp, 1)
	if is_node_ready():
		_refresh()


## Da collegare al segnale monster_sprites_changed della squadra: la faccina
## di ogni mostro nella striscia è lo sprite del suo stadio.
func on_monster_sprites_changed(sprites: Array[Texture2D]) -> void:
	_sprites = sprites
	_strip_dirty = true


# I mostri nell'ordine della squadra (come le caselle della scheda).
func _strip_order() -> PackedInt32Array:
	# Con la riserva: solo chi è in campo, posto per posto.
	if not _field.is_empty() and not _techniques.is_empty():
		return _field
	var order: PackedInt32Array = PackedInt32Array()
	for k: int in _techniques.size():
		var who: int = _owner_slots[k] if k < _owner_slots.size() else 0
		if not order.has(who):
			order.append(who)
	return order


# La meccanica della linea del mostro: nome, valore, massimo ("" = nessuna).
func _gauge_of(monster: int) -> Array:
	if _battery.has(monster):
		return ["Batteria", float(_battery[monster].x), float(_battery[monster].y)]
	if _ardor.has(monster):
		return ["Ardore", _ardor[monster].x, _ardor[monster].y]
	if _heartbeat.has(monster):
		return ["Battito", _heartbeat[monster].x, _heartbeat[monster].y]
	if _burrow.has(monster):
		return ["Carica", _burrow[monster].x, _burrow[monster].y]
	if _gauges.has(monster):
		return [_gauges[monster][0], _gauges[monster][1], _gauges[monster][2]]
	if _hunger.has(monster):
		return ["Fame", _hunger[monster].x, _hunger[monster].y]
	return ["", 0.0, 1.0]


# Riempie la striscia con quello che l'HUD sa adesso.
func _refresh_strip() -> void:
	_strip_dirty = false
	var cards: Array[HudStrip.Card] = []
	var order: PackedInt32Array = _strip_order()
	for monster: int in order:
		var card: HudStrip.Card = HudStrip.Card.new()
		var data: MonsterData = null
		for k: int in _techniques.size():
			if _owner_slots[k] != monster:
				continue
			if data == null:
				data = _owners[k]
			var left: float = _cooldowns[k] if k < _cooldowns.size() else 0.0
			var peak: float = _cooldown_peaks[k] if k < _cooldown_peaks.size() else 0.0
			var place: int = _queue.find(k)
			var state: HudStrip.PipState = HudStrip.PipState.READY
			if _monster_down.has(monster):
				state = HudStrip.PipState.DOWN
			elif place != -1:
				state = HudStrip.PipState.QUEUED
			elif left > 0.0:
				state = HudStrip.PipState.COOLING
			card.pip_states.append(state)
			card.pip_shares.append(1.0 - left / peak if peak > 0.0 else 1.0)
		if data == null:
			continue
		card.key = order.find(monster) + 1
		card.element = data.primary_type
		card.sprite = _sprites[monster] if monster < _sprites.size() and _sprites[monster] != null else data.sprite
		card.face = data.face_of(card.sprite)
		if _monster_life.has(monster):
			card.life = _monster_life[monster].x
			card.max_life = _monster_life[monster].y
		card.is_down = _monster_down.has(monster)
		if _returning.has(monster):
			card.tag = ClassData.return_text(_return_bonus).to_lower()
		if _level_up_left.has(monster) and _levels.has(monster):
			card.tag = "livello %d!" % int(_levels[monster].x)
		if _carried.get(monster, 0) > 0:
			card.tag = "1 trappola" if _carried[monster] == 1 else "%d trappole" % _carried[monster]
		if _fuming.has(monster):
			card.tag = _fuming[monster]
		if _seized.has(monster):
			card.tag = _seized_word
		var gauge: Array = _gauge_of(monster)
		if gauge[0] != "":
			card.gauge = clampf(gauge[1] / maxf(gauge[2], 0.001), 0.0, 1.0)
		cards.append(card)
	_strip.set_cards(cards)


## Da collegare al segnale techniques_ready della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owners = owners
	_owner_slots = owner_slots
	_cooldown_peaks.clear()
	if is_node_ready():
		_build_slots()
		_refresh()


## Da collegare al segnale technique_upgrades_changed della squadra: i
## pallini dei potenziamenti sotto il nome di ogni tecnica.
func on_technique_upgrades_changed(upgrades: Array) -> void:
	_upgrades = upgrades.duplicate(true)
	if is_node_ready():
		_refresh_upgrades()


## I pallini sotto la tecnica k (nell'ordine di techniques_ready), contati:
## "2 1" = un gruppo di 2 e uno di 1 (vuoto: nessuno). Per le prove.
func shown_upgrades(k: int) -> String:
	if k < 0 or k >= _upgrade_boxes.size() or _upgrade_boxes[k] == null or not (_upgrade_boxes[k].get_parent() as Control).visible:
		return ""
	var parts: PackedStringArray = PackedStringArray()
	for group: Node in _upgrade_boxes[k].get_children():
		if group.is_queued_for_deletion():
			continue
		var dots: int = 0
		for dot: Node in group.get_children():
			if not dot.is_queued_for_deletion():
				dots += 1
		parts.append(str(dots))
	return " ".join(parts)


## Da collegare al segnale monster_names_changed della squadra: il nome del
## mostro nelle caselle è quello del suo stadio.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names
	if is_node_ready():
		_build_slots()
		_refresh()


## Da collegare al segnale passives_changed della squadra: il nome della
## passiva attiva di ogni mostro, nella sua prima casella.
func on_passives_changed(passives: Array[PassiveData]) -> void:
	_passive_names.clear()
	for passive: PassiveData in passives:
		_passive_names.append(passive.display_name if passive != null else "")
	if is_node_ready():
		_build_slots()
		_refresh()


## Da collegare al segnale progress_changed dell'evoluzione: a che punto è il
## mostro verso il prossimo stadio, sotto la passiva.
func on_evolution_progress_changed(monster: int, text: String) -> void:
	var known: bool = _evolution_texts.has(monster)
	_evolution_texts[monster] = text
	if is_node_ready():
		if not known:
			_build_slots()
		_refresh()


## Da collegare al segnale goal_progress_changed del sistema Mosse: il
## prossimo obiettivo del mostro, sotto la riga dell'evoluzione.
func on_goal_progress_changed(monster: int, text: String) -> void:
	var known: bool = _goal_texts.has(monster)
	_goal_texts[monster] = text
	if is_node_ready():
		if not known:
			_build_slots()
		_refresh()


## Il testo dell'obiettivo mostrato adesso nella casella del mostro (vuoto se
## non si vede). Per le prove.
func shown_goal(monster: int) -> String:
	var label: Label = _goal_labels.get(monster, null)
	return label.text if label != null and label.visible else ""


## Da collegare al segnale battery_changed della squadra.
func on_battery_changed(monster: int, charge: int, capacity: int) -> void:
	var known: bool = _battery.has(monster)
	if capacity <= 0:
		# Il mostro non ha più la batteria (patto: al suo posto ne è entrato un altro).
		_battery.erase(monster)
		if known and is_node_ready():
			_build_slots()
			_refresh()
		return
	_battery[monster] = Vector2i(charge, capacity)
	if is_node_ready():
		if not known:
			_build_slots()
		_refresh()


## Da collegare al segnale ardor_changed della squadra (furetto).
func on_ardor_changed(monster: int, ardor: float, maximum: float) -> void:
	var known: bool = _ardor.has(monster)
	if maximum <= 0.0:
		# Il mostro non ha più l'ardore (patto: al suo posto ne è entrato un altro).
		_ardor.erase(monster)
		if known and is_node_ready():
			_build_slots()
			_refresh()
		return
	_ardor[monster] = Vector2(ardor, maximum)
	if is_node_ready():
		if not known:
			# Le caselle rifatte da capo: si riscrive tutto, non solo questa riga.
			_build_slots()
			_refresh()
		else:
			_refresh_ardor()
	_refresh_gauges()


## Da collegare al segnale heartbeat_changed della squadra (colibrì).
func on_heartbeat_changed(monster: int, beat: float, maximum: float) -> void:
	var known: bool = _heartbeat.has(monster)
	if maximum <= 0.0:
		# Il mostro non ha più il battito (patto: al suo posto ne è entrato un altro).
		_heartbeat.erase(monster)
		if known and is_node_ready():
			_build_slots()
			_refresh()
		return
	_heartbeat[monster] = Vector2(beat, maximum)
	if is_node_ready():
		if not known:
			# Le caselle rifatte da capo: si riscrive tutto, non solo questa riga.
			_build_slots()
			_refresh()
		else:
			_refresh_heartbeat()


## Da collegare al segnale burrow_charge_changed della squadra (talpa, dallo
## stadio 2).
func on_burrow_charge_changed(monster: int, charge: float, maximum: float) -> void:
	var known: bool = _burrow.has(monster)
	if maximum <= 0.0:
		# Il mostro non ha la carica (la talpa allo stadio 1, o il patto).
		_burrow.erase(monster)
		if known and is_node_ready():
			_build_slots()
			_refresh()
		return
	_burrow[monster] = Vector2(charge, maximum)
	if is_node_ready():
		if not known:
			# Le caselle rifatte da capo: si riscrive tutto, non solo questa riga.
			_build_slots()
			_refresh()
		else:
			_refresh_burrow()


## Da collegare al segnale hunger_changed della squadra (tasso, passo M17).
func on_hunger_changed(monster: int, hunger: float, maximum: float) -> void:
	var known: bool = _hunger.has(monster)
	if maximum <= 0.0:
		# Il mostro non ha più la fame (patto: al suo posto ne è entrato un altro).
		_hunger.erase(monster)
		if known and is_node_ready():
			_build_slots()
			_refresh()
		return
	_hunger[monster] = Vector2(hunger, maximum)
	if is_node_ready():
		if not known:
			# Le caselle rifatte da capo: si riscrive tutto, non solo questa riga.
			_build_slots()
			_refresh()
		else:
			_refresh_hunger()


## Da collegare al segnale gauge_changed della squadra (calore, anelli, sigilli).
func on_gauge_changed(monster: int, value: float, maximum: float) -> void:
	var known: bool = _gauges.has(monster)
	if maximum <= 0.0:
		_gauges.erase(monster)
	else:
		_gauges[monster] = [_gauge_name(monster), value, maximum]
	if not is_node_ready():
		return
	if known != _gauges.has(monster):
		_build_slots()
		_refresh()
	else:
		_refresh_gauges()


# Come si legge la riserva del mostro: "7/10", "34", "accesa".
func _gauge_words(monster: int, value: float, maximum: float) -> String:
	for k: int in _owners.size():
		if _owner_slots[k] == monster and _owners[k].gauge != null:
			return _owners[k].gauge.told(value, maximum)
	return GaugeData.text(value, maximum)


func _gauge_name(monster: int) -> String:
	for k: int in _owners.size():
		if _owner_slots[k] == monster and _owners[k].gauge != null:
			return _owners[k].gauge.display_name
	return ""


## Il testo della riserva nella casella del mostro (vuoto se non ce l'ha). Per le prove.
func shown_gauge(monster: int) -> String:
	var label: Label = _gauge_labels.get(monster, null)
	return label.text if label != null else ""


## Il testo della fame nella casella del mostro (vuoto se non ce l'ha). Per le prove.
func shown_hunger(monster: int) -> String:
	var label: Label = _hunger_labels.get(monster, null)
	return label.text if label != null else ""


## Il testo della carica sotto terra nella casella del mostro (vuoto se non
## ce l'ha). Per le prove.
func shown_burrow_charge(monster: int) -> String:
	var label: Label = _burrow_labels.get(monster, null)
	return label.text if label != null else ""


## Il testo del battito nella casella del mostro (vuoto se non ce l'ha). Per le prove.
func shown_heartbeat(monster: int) -> String:
	var label: Label = _heartbeat_labels.get(monster, null)
	return label.text if label != null else ""


## Il testo dell'ardore nella casella del mostro (vuoto se non ce l'ha). Per le prove.
func shown_ardor(monster: int) -> String:
	var label: Label = _ardor_labels.get(monster, null)
	return label.text if label != null else ""


## Da collegare al segnale level_changed dei Livelli dei mostri.
func on_monster_level_changed(monster: int, level: int, xp: float, needed: float) -> void:
	var known: bool = _levels.has(monster)
	_levels[monster] = Vector3(level, xp, needed)
	if is_node_ready():
		if not known:
			_build_slots()
		_refresh()


## Da collegare al segnale monster_values_changed della squadra (sistema nuovo):
## le dieci statistiche del mostro, nella scheda che si apre con Tab.
func on_monster_values_changed(monster: int, values: PackedFloat32Array) -> void:
	_values[monster] = values
	if _values_labels.has(monster) and is_instance_valid(_values_labels[monster]):
		_values_labels[monster].text = shown_values(monster)


## Le statistiche come si leggono nella scheda, dalla prima all'ultima, due per riga: la scheda resta bassa.
func shown_values(monster: int) -> String:
	var rows: PackedStringArray = PackedStringArray()
	if _values.has(monster):
		for k: int in MonsterData.STAT_ORDER.size():
			var stat: int = MonsterData.STAT_ORDER[k]
			var text: String = "%s %d" % [MonsterData.STAT_SHORT[stat], roundi(_values[monster][stat])]
			if k % 2 == 0:
				rows.append(text)
			else:
				rows[-1] += " · " + text
	return "\n".join(rows)


## Da collegare al segnale leveled_up dei Livelli dei mostri: la scritta del
## livello si accende per un attimo.
func on_monster_leveled_up(monster: int, _level: int) -> void:
	_level_up_left[monster] = LEVEL_UP_SECONDS
	_strip_dirty = true


## Da collegare al segnale technique_cooldowns_changed della squadra.
func on_technique_cooldowns_changed(remaining: PackedFloat32Array) -> void:
	_cooldowns = remaining
	_cooldown_peaks.resize(remaining.size())
	for k: int in remaining.size():
		_cooldown_peaks[k] = maxf(_cooldown_peaks[k], remaining[k]) if remaining[k] > 0.0 else 0.0
	_refresh()


## Da collegare al segnale run_clock_changed del sistema Run.
func on_run_clock_changed(elapsed: float, duration: float) -> void:
	_run_elapsed = elapsed
	_run_duration = duration
	_refresh()


## Da collegare al segnale field_changed della riserva.
func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field
	if is_node_ready() and not _techniques.is_empty():
		_build_slots()
		_refresh()


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue = slots
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	_medal.set_focus(_amount, _maximum)
	if _tamer_hp >= 0:
		_medal.set_life(_tamer_hp, _tamer_max_hp)
	_veil.visible = _active
	_clock.visible = _run_elapsed >= 0.0
	if _run_elapsed >= 0.0:
		_clock.text = "%d:%02d" % [int(_run_elapsed) / 60, int(_run_elapsed) % 60]
		_clock_total.text = "/ %d:%02d" % [int(_run_duration) / 60, int(_run_duration) % 60]
	_clock_total.visible = _clock.visible and _details_held  # la durata: con Tab, come gli altri massimi
	_all_out.set_charge(_all_out_charge, _all_out_max, _all_out_next)
	_strip.set_charged(_all_out.is_ready())
	_refresh_xp()
	_medal.set_note("" if _playing() else _class_line())
	_refresh_levels()
	for monster: int in _evolution_labels:
		var evolution: Label = _evolution_labels[monster]
		var text: String = _evolution_texts.get(monster, "")
		evolution.text = text
		evolution.visible = text != ""
		evolution.add_theme_color_override(&"font_color", LEVEL_UP_COLOR if text.ends_with("!") else EVOLUTION_COLOR)
	for monster: int in _goal_labels:
		var goal: Label = _goal_labels[monster]
		goal.text = _goal_texts.get(monster, "")
		goal.visible = goal.text != ""
	_refresh_ardor()
	_refresh_heartbeat()
	_refresh_burrow()
	_refresh_hunger()
	for monster: int in _battery_bars:
		var battery: Vector2i = _battery.get(monster, Vector2i.ZERO)
		var bar: ProgressBar = _battery_bars[monster]
		bar.max_value = maxi(battery.y, 1)
		bar.value = battery.x
		(_battery_labels[monster] as Label).text = "Batteria %d/%d" % [battery.x, battery.y]
	_refresh_life()
	for k: int in _cooldown_labels.size():
		var left: float = _cooldowns[k] if k < _cooldowns.size() else 0.0
		var label: Label = _cooldown_labels[k]
		if label == null:
			continue
		var place: int = _queue.find(k)
		if k < _owner_slots.size() and _monster_down.has(_owner_slots[k]):
			label.text = "a terra"
			label.modulate = DOWN_COLOR
		elif place != -1:
			label.text = "in coda (%d)" % (place + 1)
			label.modulate = Color(0.6, 0.9, 1.0)
		else:
			label.text = "pronta" if left <= 0.0 else "%.1f s" % left
			label.modulate = Color(0.6, 1.0, 0.6) if left <= 0.0 else Color(1.0, 0.75, 0.4)
	_strip_dirty = true


# Una casella per mostro: in alto il tasto che lo sceglie nella ruota del
# Focus e il nome, poi livello, passiva e batteria, e sotto una riga per ogni
# sua tecnica (da 1 a 4): quadratino del colore del tipo, nome, ricarica.
# Il bordo in alto ha il colore dell'elemento del mostro.
func _build_slots() -> void:
	for child: Node in _slots.get_children():
		child.queue_free()
	_cooldown_labels.clear()
	_cooldown_labels.resize(_techniques.size())
	_upgrade_boxes.clear()
	_upgrade_boxes.resize(_techniques.size())
	_battery_bars.clear()
	_battery_labels.clear()
	_gauge_bars.clear()
	_gauge_labels.clear()
	_ardor_bars.clear()
	_ardor_labels.clear()
	_heartbeat_bars.clear()
	_heartbeat_labels.clear()
	_burrow_bars.clear()
	_burrow_labels.clear()
	_hunger_bars.clear()
	_hunger_labels.clear()
	_level_bars.clear()
	_level_labels.clear()
	_evolution_labels.clear()
	_values_labels.clear()
	_goal_labels.clear()
	_life_bars.clear()
	_life_labels.clear()
	# I mostri nell'ordine della squadra, con le loro tecniche.
	var order: PackedInt32Array = PackedInt32Array()
	for k: int in _techniques.size():
		var who: int = _owner_slots[k] if k < _owner_slots.size() else 0
		if not order.has(who) and not ReserveSystem.is_out(_field, who):
			order.append(who)
	if not _field.is_empty():
		order = _field
	for monster: int in order:
		var data: MonsterData = null
		for k: int in _techniques.size():
			if _owner_slots[k] == monster:
				data = _owners[k]
				break
		if data == null:
			continue
		var tones: PackedColorArray = Enamel.element(data.primary_type).tones
		var color: Color = tones[3]
		var panel: PanelContainer = PanelContainer.new()
		var margins: StyleBoxEmpty = StyleBoxEmpty.new()
		margins.content_margin_left = SHEET_PAD.x
		margins.content_margin_right = SHEET_PAD.x
		margins.content_margin_top = SHEET_PAD.y
		margins.content_margin_bottom = SHEET_PAD.y
		panel.add_theme_stylebox_override(&"panel", margins)
		panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
		panel.size_flags_vertical = Control.SIZE_SHRINK_END
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# La lastra dietro: segue la misura delle righe.
		var stone: EnamelSheet = EnamelSheet.new()
		panel.add_child(stone)
		stone.resized.connect(_carve_panel.bind(stone, Enamel.element(data.primary_type)))
		var box: VBoxContainer = VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override(&"separation", 0)
		panel.add_child(box)
		# In alto il tasto e il nome, e a destra il livello.
		var header: HBoxContainer = HBoxContainer.new()
		header.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(header)
		var title: Label = _make_label("%d  %s" % [order.find(monster) + 1, _name_of(monster, data)], SHEET_NAME, Enamel.CONFIG.paper)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.custom_minimum_size = Vector2(PANEL_WIDTH - 130.0, 0.0)
		header.add_child(title)
		if _levels.has(monster):
			_add_level(header, box, monster, color)
		if _monster_life.has(monster):
			# Vita dei mostri (V8): "Vita 88/100" e la barretta, o "A TERRA".
			var life_label: Label = _make_label("", SHEET_TEXT, LIFE_COLOR)
			life_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			box.add_child(life_label)
			var life_bar: ProgressBar = _thin_bar(LIFE_COLOR)
			box.add_child(life_bar)
			_life_labels[monster] = life_label
			_life_bars[monster] = life_bar
		if monster < _passive_names.size() and _passive_names[monster] != "":
			var passive: Label = _make_label(_passive_names[monster], SHEET_TEXT, Color(0.85, 0.8, 1.0, 0.9))
			passive.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			passive.custom_minimum_size = Vector2(PANEL_WIDTH - SHEET_PAD.x * 2.0, 0.0)
			box.add_child(passive)
		if _values.has(monster):
			var values: Label = _make_label("", SHEET_TEXT, VALUES_COLOR)
			values.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			values.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			values.custom_minimum_size = Vector2(PANEL_WIDTH - 20.0, 0.0)
			values.text = shown_values(monster)
			box.add_child(values)
			_values_labels[monster] = values
		if _evolution_texts.has(monster):
			var evolution: Label = _make_label("", SHEET_TEXT, EVOLUTION_COLOR)
			evolution.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			evolution.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			evolution.custom_minimum_size = Vector2(PANEL_WIDTH - SHEET_PAD.x * 2.0, 0.0)
			box.add_child(evolution)
			_evolution_labels[monster] = evolution
		if _goal_texts.has(monster):
			var goal: Label = _make_label("", SHEET_TEXT, GOAL_COLOR)
			goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			goal.custom_minimum_size = Vector2(PANEL_WIDTH - SHEET_PAD.x * 2.0, 0.0)
			box.add_child(goal)
			_goal_labels[monster] = goal
		if _battery.has(monster):
			_add_battery(box, monster, color)
		if _ardor.has(monster):
			var ardor_label: Label = _make_label("", SHEET_TEXT, color)
			box.add_child(ardor_label)
			var ardor_bar: ProgressBar = _thin_bar(color)
			box.add_child(ardor_bar)
			_ardor_bars[monster] = ardor_bar
			_ardor_labels[monster] = ardor_label
		if _heartbeat.has(monster):
			var beat_label: Label = _make_label("", SHEET_TEXT, color)
			box.add_child(beat_label)
			var beat_bar: ProgressBar = _thin_bar(color)
			box.add_child(beat_bar)
			_heartbeat_bars[monster] = beat_bar
			_heartbeat_labels[monster] = beat_label
		if _burrow.has(monster):
			var burrow_label: Label = _make_label("", SHEET_TEXT, color)
			box.add_child(burrow_label)
			var burrow_bar: ProgressBar = _thin_bar(color)
			box.add_child(burrow_bar)
			_burrow_bars[monster] = burrow_bar
			_burrow_labels[monster] = burrow_label
		if _gauges.has(monster):
			_gauge_labels[monster] = _make_label("", SHEET_TEXT, color)
			box.add_child(_gauge_labels[monster])
			_gauge_bars[monster] = _thin_bar(color)
			box.add_child(_gauge_bars[monster])
		if _hunger.has(monster):
			var hunger_label: Label = _make_label("", SHEET_TEXT, color)
			box.add_child(hunger_label)
			var hunger_bar: ProgressBar = _thin_bar(color)
			box.add_child(hunger_bar)
			_hunger_bars[monster] = hunger_bar
			_hunger_labels[monster] = hunger_label
		for k: int in _techniques.size():
			if _owner_slots[k] == monster:
				box.add_child(_technique_row(k))
				box.add_child(_upgrade_row(k))
		_slots.add_child(panel)
	_refresh_upgrades()


# La lastra di una casella della scheda: ferro attorno, dentro il buio, e in alto la fascia del suo elemento.
func _carve_panel(stone: EnamelSheet, tones: EnamelTones) -> void:
	# Sopra al nome il carattere lascia dello spazio: la lastra comincia più in basso.
	var from: Vector2 = Vector2(-SHEET_PAD.x, 4.0)
	var to: Vector2 = stone.size + SHEET_PAD
	stone.begin()
	stone.plate(PackedVector2Array([from + Vector2(6.0, -6.0), Vector2(to.x, from.y - 14.0), to + Vector2(-6.0, 0.0), Vector2(from.x, to.y - 4.0)]), Enamel.dimmed(tones), 12.0,
			from, Vector2(to.x, from.y), to.y - from.y, 0.0)
	stone.flat(PackedVector2Array([from + Vector2(16.0, 4.0), Vector2(to.x - 12.0, from.y - 2.0), Vector2(to.x - 13.0, 38.0), Vector2(from.x + 15.0, 42.0)]), tones.tones[1])
	stone.flat(PackedVector2Array([Vector2(from.x + 15.0, 42.0), Vector2(to.x - 13.0, 38.0), Vector2(to.x - 13.0, 44.0), Vector2(from.x + 15.0, 48.0)]), tones.tones[3])
	stone.commit()


static func _flat_box(color: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	return box


# La riga di una tecnica nella casella del suo mostro.
func _technique_row(k: int) -> HBoxContainer:
	var technique: TechniqueData = _techniques[k]
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 8)
	var swatch: ColorRect = ColorRect.new()
	swatch.color = Enamel.element(technique.type).tones[2]
	swatch.custom_minimum_size = Vector2(15.0, 15.0)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(swatch)
	var title: Label = _make_label(technique.display_name, SHEET_TEXT, Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.custom_minimum_size = Vector2(PANEL_WIDTH - 140.0, 0.0)
	row.add_child(title)
	var cooldown: Label = _make_label("pronta", SHEET_TEXT, Color.WHITE)
	cooldown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cooldown.custom_minimum_size = Vector2(90.0, 0.0)
	row.add_child(cooldown)
	_cooldown_labels[k] = cooldown
	return row


# Sotto la riga di una tecnica, la fila dei pallini dei suoi potenziamenti
# (allineata al nome, nascosta se non ce ne sono).
func _upgrade_row(k: int) -> MarginContainer:
	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override(&"margin_left", UPGRADE_ROW_INDENT)
	margin.visible = false
	var dots: HBoxContainer = HBoxContainer.new()
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.add_theme_constant_override(&"separation", roundi(UPGRADE_GROUP_GAP))
	margin.add_child(dots)
	_upgrade_boxes[k] = dots
	return margin


# I pallini dei potenziamenti sotto ogni tecnica: un gruppo per tipo preso,
# un pallino per volta, del colore del tipo. Un'alterazione (passo M10) è un
# quadratino solo, del colore della sua famiglia (nella lista del Focus un rombo).
func _refresh_upgrades() -> void:
	for k: int in _upgrade_boxes.size():
		var box: HBoxContainer = _upgrade_boxes[k]
		if box == null:
			continue
		for child: Node in box.get_children():
			box.remove_child(child)
			child.queue_free()
		var taken: Dictionary = _upgrades[k] if k < _upgrades.size() else {}
		var move: TechniqueData = _techniques[k] if k < _techniques.size() else null
		for id: StringName in taken.keys():
			var color: Color = move_upgrades.color_of(id, move, LEVEL_UP_COLOR) if move_upgrades != null else LEVEL_UP_COLOR
			var diamond: bool = move_upgrades != null and move_upgrades.is_alteration(id, move)
			var group: HBoxContainer = HBoxContainer.new()
			group.mouse_filter = Control.MOUSE_FILTER_IGNORE
			group.add_theme_constant_override(&"separation", UPGRADE_DOT_GAP)
			for n: int in int(taken[id]):
				group.add_child(_upgrade_dot(color, diamond))
			box.add_child(group)
		(box.get_parent() as Control).visible = not taken.is_empty()


# Un pallino tondo di un potenziamento (diamond: quadrato, per un'alterazione;
# i contenitori non lasciano girare i figli, quindi niente rombo qui).
func _upgrade_dot(color: Color, diamond: bool = false) -> Panel:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(0 if diamond else roundi(UPGRADE_DOT_SIZE * 0.5))
	style.border_color = Color(0.0, 0.0, 0.0, 0.6)
	style.set_border_width_all(1)
	var dot: Panel = Panel.new()
	dot.add_theme_stylebox_override(&"panel", style)
	dot.custom_minimum_size = Vector2(UPGRADE_DOT_SIZE, UPGRADE_DOT_SIZE)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return dot


# Il livello di un mostro: una scritta e una barretta dell'esperienza.
# La scritta va nella riga del nome (header), la barretta sotto.
func _add_level(header: HBoxContainer, box: VBoxContainer, monster: int, color: Color) -> void:
	var label: Label = _make_label("", SHEET_TEXT, Color(1.0, 1.0, 1.0, 0.85))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(label)
	var bar: ProgressBar = _thin_bar(color.lightened(0.25))
	bar.custom_minimum_size = Vector2(0.0, 6.0)
	box.add_child(bar)
	_level_bars[monster] = bar
	_level_labels[monster] = label


func _refresh_levels() -> void:
	for monster: int in _level_bars:
		var info: Vector3 = _levels.get(monster, Vector3(1.0, 0.0, 1.0))
		var bar: ProgressBar = _level_bars[monster]
		bar.max_value = maxf(info.z, 0.001)
		bar.value = info.y
		var label: Label = _level_labels[monster]
		var flashing: bool = _level_up_left.has(monster)
		label.text = "Liv. %d%s" % [int(info.x), "!" if flashing else ""]
		label.add_theme_color_override(&"font_color", LEVEL_UP_COLOR if flashing else Color(1.0, 1.0, 1.0, 0.85))


# Una barretta sottile del colore dato su fondo chiaro trasparente.
# Vita dei mostri (V8): la riga della vita di ogni mostro nella sua casella.
func _refresh_life() -> void:
	for monster: int in _life_labels:
		var label: Label = _life_labels[monster]
		var bar: ProgressBar = _life_bars[monster]
		var life: Vector2 = _monster_life.get(monster, Vector2.ZERO)
		bar.max_value = maxf(life.y, 1.0)
		bar.value = life.x
		if _monster_down.has(monster):
			label.text = "A TERRA · si rialza fra %d s" % ceili(maxf(_monster_down[monster], 0.0))
			label.add_theme_color_override(&"font_color", DOWN_COLOR)
		else:
			label.text = "Vita %d/%d" % [roundi(life.x), roundi(life.y)]
			label.add_theme_color_override(&"font_color", LIFE_COLOR if life.x >= life.y * LOW_LIFE_SHARE else LOW_LIFE_COLOR)


## Da collegare al segnale life_changed di MonsterHealth.
func on_monster_life_changed(monster: int, life: float, max_life: float) -> void:
	var first: bool = not _monster_life.has(monster)
	_monster_life[monster] = Vector2(life, max_life)
	# La squadra può mandarla prima che l'HUD sia pronto: le caselle le farà _ready.
	if first and not _techniques.is_empty() and is_node_ready():
		_build_slots()
	_refresh()


## Da collegare ai segnali monster_knocked_out, monster_revived e
## revive_progress_changed di MonsterHealth.
func on_monster_knocked_out(monster: int) -> void:
	_monster_down[monster] = _knockout_seconds()
	_refresh()


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_monster_down.erase(monster)
	_refresh()


func on_revive_progress_changed(monster: int, self_share: float, _tamer_share: float) -> void:
	if _monster_down.has(monster):
		_monster_down[monster] = (1.0 - self_share) * _knockout_seconds()
		_refresh()


func _knockout_seconds() -> float:
	return health_config.knockout_seconds if health_config != null else 0.0


func _thin_bar(color: Color) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size = Vector2(0.0, 12.0)
	bar.add_theme_stylebox_override(&"fill", _flat_box(color))
	bar.add_theme_stylebox_override(&"background", _flat_box(Enamel.CONFIG.empty.tones[0]))
	return bar


# L'ardore di ogni mostro che ce l'ha: "Ardore 7/10" e la barretta.
func _refresh_ardor() -> void:
	_strip_dirty = true
	for monster: int in _ardor_bars:
		var ardor: Vector2 = _ardor.get(monster, Vector2.ZERO)
		var bar: ProgressBar = _ardor_bars[monster]
		bar.max_value = maxf(ardor.y, 0.001)
		bar.value = ardor.x
		(_ardor_labels[monster] as Label).text = "Ardore %d/%d" % [floori(ardor.x + 0.001), roundi(ardor.y)]


# La riserva di ogni mostro che ce l'ha: "Calore 7/10" e la barretta.
func _refresh_gauges() -> void:
	_strip_dirty = true
	for monster: int in _gauge_bars:
		var gauge: Array = _gauges.get(monster, ["", 0.0, 0.0])
		(_gauge_bars[monster] as ProgressBar).max_value = maxf(gauge[2], 0.001)
		(_gauge_bars[monster] as ProgressBar).value = gauge[1]
		(_gauge_labels[monster] as Label).text = "%s %s" % [_gauge_name(monster), _gauge_words(monster, gauge[1], gauge[2])]


# Il battito di ogni mostro che ce l'ha: "Battito 7/10" e la barretta.
func _refresh_heartbeat() -> void:
	_strip_dirty = true
	for monster: int in _heartbeat_bars:
		var beat: Vector2 = _heartbeat.get(monster, Vector2.ZERO)
		var bar: ProgressBar = _heartbeat_bars[monster]
		bar.max_value = maxf(beat.y, 0.001)
		bar.value = beat.x
		(_heartbeat_labels[monster] as Label).text = "Battito %d/%d" % [floori(beat.x + 0.001), roundi(beat.y)]


# La carica sotto terra di ogni mostro che ce l'ha: "Carica 7/10" e la barretta.
func _refresh_burrow() -> void:
	_strip_dirty = true
	for monster: int in _burrow_bars:
		var charge: Vector2 = _burrow.get(monster, Vector2.ZERO)
		var bar: ProgressBar = _burrow_bars[monster]
		bar.max_value = maxf(charge.y, 0.001)
		bar.value = charge.x
		(_burrow_labels[monster] as Label).text = "Carica %d/%d" % [floori(charge.x + 0.001), roundi(charge.y)]


# La fame di ogni mostro che ce l'ha: "Fame 7/10" e la barretta.
func _refresh_hunger() -> void:
	_strip_dirty = true
	for monster: int in _hunger_bars:
		var hunger: Vector2 = _hunger.get(monster, Vector2.ZERO)
		var bar: ProgressBar = _hunger_bars[monster]
		bar.max_value = maxf(hunger.y, 0.001)
		bar.value = hunger.x
		(_hunger_labels[monster] as Label).text = "Fame %d/%d" % [floori(hunger.x + 0.001), roundi(hunger.y)]


# La batteria di un mostro: una scritta e una barretta del colore del suo elemento.
func _add_battery(box: VBoxContainer, monster: int, color: Color) -> void:
	var label: Label = _make_label("", SHEET_TEXT, color)
	box.add_child(label)
	var bar: ProgressBar = _thin_bar(color)
	box.add_child(bar)
	_battery_bars[monster] = bar
	_battery_labels[monster] = label


# Il nome del mostro monster: quello del suo stadio, se è arrivato.
func _name_of(monster: int, data: MonsterData) -> String:
	if monster < _names.size():
		return _names[monster]
	return data.display_name


func _make_label(text: String, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## Dove finiscono il tempo e, con Tab, a sinistra, la durata della partita: accanto al radar.
const CLOCK_RIGHT: float = 274.0
const CLOCK_WIDE: float = 140.0
## Dove cominciano le cifre dentro il riquadro dell'orologio, e quanto sono alte.
const CLOCK_DIGITS: Vector2 = Vector2(16.0, 34.0)


## Dove stanno le cifre dell'orologio: il riquadro della scritta è più alto di loro.
func clock_frame() -> Rect2:
	var all: Rect2 = _clock.get_global_rect()
	return Rect2(all.position.x, all.position.y + CLOCK_DIGITS.x, all.size.x, CLOCK_DIGITS.y)


# Le zone dello schermo di gioco: dentro _play, così Focus e raffica le nascondono.
func _build_zones() -> void:
	_board = Control.new()
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play.add_child(_board)
	_center = HudCenter.new()
	_notices = HudNotices.new()
	_prompt = HudPrompt.new()
	_conditions = HudConditions.new()
	_alert = HudAlert.new()
	for piece: HudPiece in [_center, _notices, _prompt, _conditions, _alert]:
		_board.add_child(piece)
	_all_out = AllOutBar.new()
	_play.add_child(_all_out)


## Da collegare al segnale message_told di chi ha qualcosa da dire (null = non più).
func on_message_told(zone: HudMessage.Zone, source: StringName, message: HudMessage) -> void:
	if zone == HudMessage.Zone.NOTICE:
		_tell_notice(source, message)
	else:
		piece(zone).put(source, message)


## Da collegare al segnale notices_open_changed delle opzioni.
func on_notices_open_changed(opens: bool) -> void:
	_notices.opens_alone = opens


# Un pericolo ha la sua lastra a sinistra; il resto va fra gli avvisi, col muso se parla un mostro.
func _tell_notice(source: StringName, message: HudMessage) -> void:
	var is_danger: bool = message != null and message.danger
	if source != &"":
		_alert.put(source, message if is_danger else null)
		if is_danger:
			_notices.put(source, null)
			return
	if message != null and message.face == null:
		_give_face(message)
	_notices.put(source, message)


# Chi parla: il mostro detto dal messaggio, o quello nominato nel titolo.
func _give_face(message: HudMessage) -> void:
	var who: int = message.speaker
	for monster: int in _names.size() if who < 0 else 0:
		if not _names[monster].is_empty() and message.title.contains(_names[monster]):
			who = monster
	if who < 0 or who >= _sprites.size() or _sprites[who] == null:
		return
	message.face = _sprites[who]
	for k: int in _owner_slots.size():
		if _owner_slots[k] == who:
			message.face_rect = _owners[k].face_of(_sprites[who])
			return


## Da collegare al segnale choosing_changed del Tempo: mentre si sceglie le zone spariscono.
func on_choosing_changed(active: bool) -> void:
	_choosing = active



## La lastra dei pericoli.
func alert() -> HudAlert:
	return _alert


# Dove stanno i cartelli adesso, per chi scrive sul mondo.
func _tell_boards() -> void:
	var boards: Array[Rect2] = []
	for zone: HudPiece in [_center, _notices, _conditions, _alert, _all_out]:
		if zone.frame().has_area():
			boards.append(zone.frame())
	boards.append(_medal.shown()["rect"])
	if _strip.card_count() > 0:
		boards.append(_strip.frame())
	if boards != _boards:
		_boards = boards
		boards_changed.emit(boards)


## Il pezzo di una zona.
func piece(zone: HudMessage.Zone) -> HudPiece:
	match zone:
		HudMessage.Zone.CENTER:
			return _center
		HudMessage.Zone.NOTICE:
			return _notices
		HudMessage.Zone.PROMPT:
			return _prompt
	return _conditions


## Per le prove: la barra dell'All-Out.
func all_out_bar() -> AllOutBar:
	return _all_out


func _build_labels() -> void:
	_xp_line = EnamelSheet.new()
	_play.add_child(_xp_line)
	_reaction_label = _make_label("", 52, Color.WHITE)
	_reaction_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_reaction_label.offset_left = -500.0
	_reaction_label.offset_right = 500.0
	# Sotto il centro e le sue due righe.
	_reaction_label.offset_top = 176.0
	_reaction_label.offset_bottom = 232.0
	_reaction_label.visible = false
	_play.add_child(_reaction_label)
	_clock_total = _make_label("", 34, Enamel.CONFIG.bright)
	_clock_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock_total.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	# Al posto delle cose che durano, che finché si tiene premuto Tab stanno sotto.
	_clock_total.offset_left = -CLOCK_RIGHT - CLOCK_WIDE
	_clock_total.offset_right = -CLOCK_RIGHT
	_clock_total.offset_top = 54.0
	_clock_total.offset_bottom = 94.0
	_clock_total.visible = false
	_play.add_child(_clock_total)
	_flash = ColorRect.new()
	_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.visible = false
	add_child(_flash)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed
