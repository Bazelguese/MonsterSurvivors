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
## Dal 2026-12-21 (deciso da Davide, "lo schermo basso è troppo occupato"):
## in basso c'è la striscia (HudStrip): una casella bassa per mostro coi numeri
## che servono a colpo d'occhio. Le caselle complete descritte qui sopra sono
## la "scheda": compaiono al posto della striscia tenendo premuto Tab (azione
## hud_details), fuori dal Focus. Sotto la striscia: l'esperienza della squadra.
## Dal 2026-12-24 (deciso da Davide, esempio "A"): vita del domatore e Focus
## non sono più due barre sotto la striscia ma lo spicchio nell'angolo in basso
## a destra (TamerDial); in quello a sinistra c'è la riserva (ReserveStrip).

## Larghezza minima della casella di un mostro; i nomi lunghi vanno a capo.
const PANEL_WIDTH: float = 330.0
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
const UPGRADE_ROW_INDENT: int = 20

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

# All-Out: barra in alto al centro, invito a lanciarlo e lampo quando colpisce.
# La barra compare solo se nella scena c'è il sistema All-Out.
const ALL_OUT_COLOR: Color = Color(1.0, 0.75, 0.2)
## Il colore della barra del Focus (veste Elettrico).
const FLASH_SECONDS: float = 0.35
var _all_out_bar: ProgressBar
var _all_out_value: Label
var _all_out_prompt: Label
var _class_label: Label
var _xp_bar: ProgressBar
var _xp_label: Label
var _xp: float = -1.0
var _xp_needed: float = 1.0
var _xp_level: int = 1
# Ondate: elemento dominante in corso e annuncio del prossimo, sotto l'orologio.
var _wave_label: Label
var _wave_icon: ColorRect
var _next_label: Label
var _next_icon: ColorRect
var _wave_announce_left: float = 0.0
var _wave_announce_name: String = ""
var _sim_speed: float = 1.0
var _class_text: String = ""
var _flash: ColorRect
var _all_out_charge: float = -1.0
var _all_out_max: float = 1.0
var _all_out_next: float = 1.0
var _flash_left: float = 0.0
# Reazioni: il nome dell'ultima, per un attimo, sotto l'invito dell'All-Out.
const REACTION_SECONDS: float = 1.6
var _reaction_label: Label
var _reaction_left: float = 0.0
var _pulse: float = 0.0
# Élite: l'annuncio al centro, con il conto alla rovescia, e poi "è arrivato".
const ELITE_ARRIVED_SECONDS: float = 2.5
var _elite_banner: EliteBanner
var _elite_left: float = 0.0  # secondi di gioco all'arrivo (annuncio acceso)
var _elite_arrived_left: float = 0.0  # secondi reali di "è arrivato" che restano
var _elite_name: String = ""
var _run_over: bool = false  # a run finita gli annunci degli élite non si accendono più
var _elite_element: TypeData
# Attacchi degli élite in carica: "Attenzione" e il nome della tecnica.
const WARNING_COLOR: Color = Color(1.0, 0.42, 0.55)
var _warning_label: Label
var _warnings: Dictionary = {}  # numero dell'attacco -> nome della tecnica
# Patto della rinuncia: l'avviso "level-up saltato", per qualche secondo vero.
const NOTICE_SECONDS: float = 2.5
const NOTICE_COLOR: Color = Color(1.0, 0.85, 0.45)
var _notice_label: Label
var _notice_left: float = 0.0


## L'annuncio di un élite: al centro dello schermo, in alto, un riquadro
## inclinato del colore del suo elemento col titolo in corsivo e sotto un
## foglietto bianco (veste Elettrico, 2026-12-19).
class EliteBanner extends Control:
	var title: String = ""
	var line: String = ""
	var accent: Color = Color.WHITE
	var pulse: float = 0.0

	func _draw() -> void:
		var tint: Color = ElectricUi.vivid(accent)
		var glow: float = 0.8 + 0.2 * sin(pulse * 7.0)
		var plate: Rect2 = Rect2(Vector2(0.0, 0.0), Vector2(size.x, 66.0))
		ElectricUi.panel(self, plate, tint, true, glow)
		var font: Font = ElectricUi.title_font()
		var title_size: int = ElectricUi.fit(font, title.to_upper(), 54, size.x - 60.0, 2.0, 24)
		ElectricUi.say(self, Vector2(size.x * 0.5, 33.0 + title_size * 0.3), title.to_upper(), title_size, ElectricUi.ink_on(tint), tint, 0.5, 2.0)
		var note: Rect2 = Rect2(Vector2(30.0, 76.0), Vector2(size.x - 60.0, 40.0))
		ElectricUi.note(self, note, tint)
		var line_size: int = ElectricUi.fit(ElectricUi.small_font(), line, 22, note.size.x - 40.0, 0.5, 12)
		ElectricUi.write(self, Vector2(size.x * 0.5, note.position.y + 27.0), line, line_size, ElectricUi.style().black, 0.5, 0.5)


var _slots_tween: Tween = null
var _camera_busy: bool = false

## La striscia (2026-12-21): dove sta, quanto è alta, e la barra dell'esperienza
## sotto (larga come le caselle, ma mai più di XP_BAR_WIDTH: con quattro mostri
## il suo numero finirebbe sotto lo spicchio del domatore).
const STRIP_BOTTOM: float = 44.0
const STRIP_WIDTH: float = 1100.0
const XP_BAR_TOP: float = 30.0
const XP_BAR_HEIGHT: float = 8.0
const XP_BAR_WIDTH: float = 1040.0
const XP_COLOR: Color = Color(1.0, 0.88, 0.4)
## L'azione che, tenuta premuta, mostra la scheda completa al posto della striscia.
const DETAILS_ACTION: StringName = &"hud_details"
## Cosa si vede in basso: la striscia, la scheda completa (Tab) o niente (Focus e raffica).
enum BottomView { STRIP, DETAILS, NONE }
var _strip: HudStrip
# Quello che serve solo mentre si gioca (orologio, All-Out, ondate, esperienza, avvisi): nel
# Focus e nella raffica svanisce tutto insieme (chiesto da Davide il 2026-12-26).
var _play: Control
# Lo spicchio del domatore: vita e Focus, nell'angolo in basso a destra.
var _dial: TamerDial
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
	_build_play()
	_build_slots()
	_build_all_out()
	_build_strip()
	_dress()
	_layout_xp()
	_refresh()
	_show_bottom(_wanted_bottom(), true)


# Il foglio delle scritte della partita, sopra al velo; ci entra anche l'orologio della scena.
func _build_play() -> void:
	_play = Control.new()
	_play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_play)
	_clock.reparent(_play, false)


# La veste Elettrico per quello che sta nella scena (l'orologio) e il tema
# comune per tutte le scritte.
func _dress() -> void:
	for child: Node in get_children():
		if child is Control:
			(child as Control).theme = ElectricUi.theme()
	ElectricUi.dress_label(_clock, 44, ElectricUi.style().white, true)


func _process(delta: float) -> void:
	_pulse += delta
	var step: float = delta / HudCurtain.FADE_SECONDS
	_play.modulate.a = move_toward(_play.modulate.a, 1.0 if _playing() else 0.0, step)
	# Lo spicchio resta nel Focus: dice quanto Focus c'è da spendere.
	_dial.modulate.a = move_toward(_dial.modulate.a, 0.0 if _camera_busy and not _active else 1.0, step)
	_class_label.modulate.a = _dial.modulate.a
	var held: bool = InputMap.has_action(DETAILS_ACTION) and Input.is_action_pressed(DETAILS_ACTION)
	if held != _details_held:
		_details_held = held
		_show_bottom(_wanted_bottom())
	if _strip_dirty:
		_refresh_strip()
	if _all_out_prompt.visible:
		_all_out_prompt.modulate.a = 0.6 + 0.4 * sin(_pulse * 6.0)
	if _next_label.visible:
		# Il conto alla rovescia segue il tempo di gioco, come l'orologio della run.
		_wave_announce_left = maxf(_wave_announce_left - delta * _sim_speed, 0.0)
		_next_label.text = "Tra %d s: %s" % [ceili(_wave_announce_left), _wave_announce_name]
		_next_label.modulate.a = 0.65 + 0.35 * sin(_pulse * 8.0)
	if _elite_banner.visible and (_playing() or _elite_arrived_left <= 0.0):
		_update_elite_banner(delta)
	if _warning_label.visible:
		_warning_label.modulate.a = 0.7 + 0.3 * sin(_pulse * 10.0)
	# Un avviso arrivato durante il Focus o la raffica aspetta di potersi leggere.
	if _notice_left > 0.0 and _playing():
		_notice_left -= delta
		_notice_label.visible = _notice_left > 0.0
		_notice_label.modulate.a = clampf(_notice_left / 0.5, 0.0, 1.0)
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


## Da collegare al segnale wave_changed del sistema Run: sotto l'orologio
## compare l'elemento dominante dell'ondata in corso.
func on_wave_changed(element: TypeData, share: float) -> void:
	_wave_announce_left = 0.0
	_wave_label.visible = true
	_wave_icon.visible = element != null
	if element == null:
		_wave_label.text = "Ondata mista"
		_wave_label.add_theme_color_override(&"font_color", Color.WHITE)
	else:
		_wave_icon.color = element.color
		_wave_label.text = "Ondata di %s" % element.display_name if share >= 1.0 else "Ondata: soprattutto %s" % element.display_name
		_wave_label.add_theme_color_override(&"font_color", element.color.lightened(0.35))
	_next_label.visible = false
	_next_icon.visible = false


## Da collegare al segnale wave_announced del sistema Run: avvisa quale
## ondata sta per arrivare, con il colore del suo elemento.
func on_wave_announced(element: TypeData, seconds: float) -> void:
	_wave_announce_left = seconds
	_wave_announce_name = element.display_name if element != null else "mista"
	_next_label.visible = true
	_next_icon.visible = element != null
	_next_label.add_theme_color_override(&"font_color", element.color.lightened(0.35) if element != null else Color.WHITE)
	if element != null:
		_next_icon.color = element.color


## Da collegare al segnale elite_announced del sistema Run: al centro, in
## alto, l'annuncio dell'élite che arriva, con il conto alla rovescia.
func on_elite_announced(kind: EnemyData, seconds: float) -> void:
	if _run_over:
		return
	var stage: StageData = kind.stage_data()
	_elite_name = stage.display_name if stage != null else kind.display_name
	_elite_element = kind.types[0] if not kind.types.is_empty() else null
	_elite_left = seconds
	_elite_arrived_left = 0.0
	_elite_banner.visible = true
	_update_elite_banner(0.0)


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
	_elite_banner.visible = true
	_update_elite_banner(0.0)


## Da collegare al segnale run_ended del sistema Run: a run finita l'annuncio
## dell'élite (anche quello che stava per arrivare) e la scritta degli
## attacchi in carica si spengono, e non tornano.
func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_run_over = true
	_elite_banner.visible = false
	_elite_name = ""
	_elite_left = 0.0
	_elite_arrived_left = 0.0
	_warnings.clear()
	_refresh_warning()


## Da collegare al segnale attack_telegraphed di EliteAttacks: finché l'area
## è segnata a terra, sotto l'annuncio degli élite c'è scritto "Attenzione".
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
## rinuncia): un avviso breve al centro, il gioco non si ferma.
func on_level_up_skipped(level: int, reason: String) -> void:
	var why: String = "  ·  %s" % reason if reason != "" else ""
	_notice_label.text = "Livello %d  ·  scelta delle carte saltata%s" % [level, why]
	_notice_left = NOTICE_SECONDS
	_notice_label.modulate.a = 1.0
	_notice_label.visible = true


## Per le prove: l'avviso a schermo del level-up saltato ("" se è spento).
func notice() -> String:
	return _notice_label.text if _notice_label != null and _notice_label.visible else ""


## Per le prove: la scritta dell'attacco di un élite in carica ("" se è spenta).
func elite_warning() -> String:
	return _warning_label.text if _warning_label != null and _warning_label.visible else ""


func _refresh_warning() -> void:
	_warning_label.visible = not _warnings.is_empty()
	if _warnings.is_empty():
		return
	var names: PackedStringArray = PackedStringArray()
	for technique_name: String in _warnings.values():
		if not names.has(technique_name):
			names.append(technique_name)
	_warning_label.text = "ATTENZIONE · %s" % " · ".join(names)


## Per le prove: il testo dell'annuncio dell'élite ("" se è spento).
func elite_announcement() -> String:
	if _elite_banner == null or not _elite_banner.visible:
		return ""
	return "%s | %s" % [_elite_banner.title, _elite_banner.line]


# Il conto alla rovescia segue il tempo di gioco, "è arrivato" il tempo reale.
func _update_elite_banner(delta: float) -> void:
	var element_name: String = _elite_element.display_name if _elite_element != null else ""
	if _elite_arrived_left > 0.0:
		_elite_arrived_left -= delta
		if _elite_arrived_left <= 0.0:
			_elite_banner.visible = false
			_elite_name = ""
			return
		_elite_banner.title = "ÉLITE!"
		_elite_banner.line = "%s · %s è arrivato" % [_elite_name, element_name]
		_elite_banner.modulate.a = clampf(_elite_arrived_left / 0.5, 0.0, 1.0)
	else:
		_elite_left = maxf(_elite_left - delta * _sim_speed, 0.0)
		_elite_banner.title = "ÉLITE IN ARRIVO"
		_elite_banner.line = "%s · %s — tra %d s" % [_elite_name, element_name, maxi(ceili(_elite_left), 1)]
		_elite_banner.modulate.a = 1.0
	_elite_banner.accent = _elite_element.color if _elite_element != null else ElectricUi.style().white
	_elite_banner.pulse = _pulse
	_elite_banner.queue_redraw()


## Da collegare al segnale class_status_changed del sistema All-Out: la classe
## e a che punto è la sua regola, sopra la barra dell'All-Out.
func on_class_status_changed(text: String) -> void:
	_class_text = text
	_refresh()


# Classe: chi rientra, e quanto vale la sua prossima mossa.
var _returning: PackedInt32Array = PackedInt32Array()
var _return_bonus: float = 0.0


## Da collegare al segnale returning_changed del combattimento.
func on_returning_changed(monsters: PackedInt32Array, bonus: float) -> void:
	_returning = monsters
	_return_bonus = bonus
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


# Nel Focus, della classe e dell'All-Out, solo quello che conta per scegliere la mossa.
func _class_line() -> String:
	if _playing():
		return _class_text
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
	_strip.offset_top = -(STRIP_BOTTOM + HudStrip.CARD_SIZE.y) + drop
	_strip.offset_bottom = -STRIP_BOTTOM + drop


# La striscia: sopra le barre, al centro. La riempie _refresh_strip.
func _build_strip() -> void:
	_strip = HudStrip.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_strip.offset_left = -STRIP_WIDTH * 0.5
	_strip.offset_right = STRIP_WIDTH * 0.5
	add_child(_strip)
	move_child(_strip, _slots.get_index())
	_set_strip_drop(0.0)
	# Lo spicchio del domatore: sotto alle scritte del Focus, sopra al velo.
	_dial = TamerDial.new()
	_dial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dial)
	move_child(_dial, _strip.get_index())


## Per le prove: lo spicchio del domatore (vita e Focus).
func tamer_dial() -> TamerDial:
	return _dial


# La barra dell'esperienza della squadra sotto la striscia, col suo numero a
# destra: larga come le caselle dei mostri, fino a XP_BAR_WIDTH.
func _layout_xp() -> void:
	var cards: int = maxi(_strip.card_count(), 1)
	var total: float = minf(cards * HudStrip.CARD_SIZE.x + (cards - 1) * HudStrip.CARD_GAP, XP_BAR_WIDTH)
	_xp_bar.offset_left = -total * 0.5
	_xp_bar.offset_right = total * 0.5
	_xp_bar.offset_top = -XP_BAR_TOP
	_xp_bar.offset_bottom = -XP_BAR_TOP + XP_BAR_HEIGHT
	_xp_label.offset_left = total * 0.5 + 14.0
	_xp_label.offset_right = total * 0.5 + 320.0
	_xp_label.offset_top = -XP_BAR_TOP - 10.0
	_xp_label.offset_bottom = -XP_BAR_TOP + XP_BAR_HEIGHT + 10.0


## Da collegare al segnale hp_changed del domatore: la sua vita, nello spicchio.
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
			card.pip_colors.append(_techniques[k].type.color if _techniques[k].type != null else Color.WHITE)
			card.pip_seconds.append(left)
			card.pip_shares.append(1.0 - left / peak if peak > 0.0 else 1.0)
			card.pip_places.append(place + 1)
		if data == null:
			continue
		card.key = order.find(monster) + 1
		card.title = _name_of(monster, data)
		card.color = ElectricUi.vivid(data.primary_type.color) if data.primary_type != null else Color.WHITE
		card.sprite = _sprites[monster] if monster < _sprites.size() and _sprites[monster] != null else data.sprite
		if _levels.has(monster):
			var info: Vector3 = _levels[monster]
			card.level = int(info.x)
			card.xp_share = info.y / maxf(info.z, 0.001)
			card.level_flash = _level_up_left.has(monster)
		if _monster_life.has(monster):
			card.life = _monster_life[monster].x
			card.max_life = _monster_life[monster].y
		if _monster_down.has(monster):
			card.down_seconds = maxf(_monster_down[monster], 0.0)
			card.down_total = maxf(_knockout_seconds(), 0.001)
		card.tag = ClassData.return_text(_return_bonus) if _returning.has(monster) else ""
		var gauge: Array = _gauge_of(monster)
		card.gauge_name = gauge[0]
		card.gauge = gauge[1]
		card.gauge_max = gauge[2]
		cards.append(card)
	_strip.set_cards(cards)
	_layout_xp()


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


## Le statistiche come si leggono nella scheda, dalla prima all'ultima.
func shown_values(monster: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if _values.has(monster):
		for stat: int in MonsterData.STAT_ORDER:
			# Lo spazio che non va a capo tiene il numero col suo nome.
			parts.append(("%s %d" % [MonsterData.STAT_NAMES[stat], roundi(_values[monster][stat])]).replace(" ", "\u00a0"))
	return " · ".join(parts)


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
	_dial.set_focus(_amount, _maximum)
	if _tamer_hp >= 0:
		_dial.set_life(_tamer_hp, _tamer_max_hp)
	_veil.visible = _active
	_clock.visible = _run_elapsed >= 0.0
	if _run_elapsed >= 0.0:
		_clock.text = "%d:%02d / %d:%02d" % [int(_run_elapsed) / 60, int(_run_elapsed) % 60, int(_run_duration) / 60, int(_run_duration) % 60]
	_all_out_bar.visible = _all_out_charge >= 0.0
	if _all_out_charge >= 0.0:
		var full: bool = _all_out_charge >= _all_out_max
		_all_out_bar.max_value = _all_out_max
		_all_out_bar.value = _all_out_charge
		_all_out_value.text = "ALL-OUT  %d%s" % [int(_all_out_charge), "   (prossima tecnica x%d)" % int(_all_out_next) if _all_out_next > 1.0 else ""]
		_all_out_prompt.visible = full
	_xp_bar.visible = _xp >= 0.0
	if _xp >= 0.0:
		_xp_bar.max_value = _xp_needed
		_xp_bar.value = _xp
		_xp_label.text = "Livello %d · %d/%d" % [_xp_level, floori(_xp), ceili(_xp_needed)]
	_xp_label.visible = _xp >= 0.0
	_class_label.text = _class_line()
	_class_label.visible = _all_out_charge >= 0.0 and _class_label.text != ""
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
		var color: Color = ElectricUi.vivid(data.primary_type.color) if data.primary_type != null else Color.WHITE
		# Veste Elettrico: una casella inclinata del colore del mostro (più
		# spento e un po' trasparente, per vedere il gioco sotto), bordo acceso
		# e luce attorno.
		var style: StyleBoxFlat = ElectricUi.box(Color(ElectricUi.dim(color).darkened(0.35), 0.86), color, Color(color, 0.3), 0.08, 2, 10.0)
		var panel: PanelContainer = PanelContainer.new()
		panel.add_theme_stylebox_override(&"panel", style)
		panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box: VBoxContainer = VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override(&"separation", 3)
		panel.add_child(box)
		# In alto il tasto e il nome, e a destra il livello.
		var header: HBoxContainer = HBoxContainer.new()
		header.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(header)
		var title: Label = _make_label("%d  %s" % [order.find(monster) + 1, _name_of(monster, data).to_upper()], 26, ElectricUi.style().white)
		ElectricUi.dress_label(title, 26, ElectricUi.style().white, true)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.custom_minimum_size = Vector2(PANEL_WIDTH - 110.0, 0.0)
		header.add_child(title)
		if _levels.has(monster):
			_add_level(header, box, monster, color)
		if _monster_life.has(monster):
			# Vita dei mostri (V8): "Vita 88/100" e la barretta, o "A TERRA".
			var life_label: Label = _make_label("", 15, LIFE_COLOR)
			life_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			box.add_child(life_label)
			var life_bar: ProgressBar = _thin_bar(LIFE_COLOR)
			box.add_child(life_bar)
			_life_labels[monster] = life_label
			_life_bars[monster] = life_bar
		if monster < _passive_names.size() and _passive_names[monster] != "":
			var passive: Label = _make_label(_passive_names[monster], 14, Color(0.85, 0.8, 1.0, 0.9))
			passive.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			passive.custom_minimum_size = Vector2(PANEL_WIDTH - 20.0, 0.0)
			box.add_child(passive)
		if _values.has(monster):
			var values: Label = _make_label("", 14, VALUES_COLOR)
			values.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			values.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			values.custom_minimum_size = Vector2(PANEL_WIDTH - 20.0, 0.0)
			values.text = shown_values(monster)
			box.add_child(values)
			_values_labels[monster] = values
		if _evolution_texts.has(monster):
			var evolution: Label = _make_label("", 14, EVOLUTION_COLOR)
			evolution.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			evolution.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			evolution.custom_minimum_size = Vector2(PANEL_WIDTH - 20.0, 0.0)
			box.add_child(evolution)
			_evolution_labels[monster] = evolution
		if _goal_texts.has(monster):
			var goal: Label = _make_label("", 14, GOAL_COLOR)
			goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			goal.custom_minimum_size = Vector2(PANEL_WIDTH - 20.0, 0.0)
			box.add_child(goal)
			_goal_labels[monster] = goal
		if _battery.has(monster):
			_add_battery(box, monster, color)
		if _ardor.has(monster):
			var ardor_label: Label = _make_label("", 15, color.lightened(0.4))
			box.add_child(ardor_label)
			var ardor_bar: ProgressBar = _thin_bar(color)
			box.add_child(ardor_bar)
			_ardor_bars[monster] = ardor_bar
			_ardor_labels[monster] = ardor_label
		if _heartbeat.has(monster):
			var beat_label: Label = _make_label("", 15, color.lightened(0.4))
			box.add_child(beat_label)
			var beat_bar: ProgressBar = _thin_bar(color)
			box.add_child(beat_bar)
			_heartbeat_bars[monster] = beat_bar
			_heartbeat_labels[monster] = beat_label
		if _burrow.has(monster):
			var burrow_label: Label = _make_label("", 15, color.lightened(0.4))
			box.add_child(burrow_label)
			var burrow_bar: ProgressBar = _thin_bar(color)
			box.add_child(burrow_bar)
			_burrow_bars[monster] = burrow_bar
			_burrow_labels[monster] = burrow_label
		if _hunger.has(monster):
			var hunger_label: Label = _make_label("", 15, color.lightened(0.4))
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


# La riga di una tecnica nella casella del suo mostro.
func _technique_row(k: int) -> HBoxContainer:
	var technique: TechniqueData = _techniques[k]
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 8)
	var swatch: ColorRect = ColorRect.new()
	swatch.color = ElectricUi.vivid(technique.type.color)
	swatch.custom_minimum_size = Vector2(12.0, 12.0)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(swatch)
	var title: Label = _make_label(technique.display_name, 18, Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.custom_minimum_size = Vector2(PANEL_WIDTH - 140.0, 0.0)
	row.add_child(title)
	var cooldown: Label = _make_label("pronta", 16, Color.WHITE)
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
	var label: Label = _make_label("", 16, Color(1.0, 1.0, 1.0, 0.85))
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
	bar.custom_minimum_size = Vector2(0.0, 8.0)
	ElectricUi.dress_bar(bar, color.lightened(0.2), 1.0)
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
	var label: Label = _make_label("", 15, color.lightened(0.4))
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


# Barra dell'All-Out in alto al centro, con l'invito sotto e il lampo sopra tutto.
func _build_all_out() -> void:
	_all_out_bar = ProgressBar.new()
	_all_out_bar.show_percentage = false
	_all_out_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_all_out_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_all_out_bar.offset_left = -260.0
	_all_out_bar.offset_right = 260.0
	_all_out_bar.offset_top = 84.0
	_all_out_bar.offset_bottom = 114.0
	ElectricUi.dress_bar(_all_out_bar, ALL_OUT_COLOR)
	_all_out_bar.visible = false
	_play.add_child(_all_out_bar)
	_all_out_value = _make_label("ALL-OUT  0", 24, Color.WHITE)
	ElectricUi.dress_label(_all_out_value, 24, ElectricUi.style().white, true)
	_all_out_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_all_out_value.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_all_out_bar.add_child(_all_out_value)
	_xp_bar = ProgressBar.new()
	_xp_bar.show_percentage = false
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	# Gialla (2026-12-21): verde si confondeva con la vita. Misure in _layout_xp.
	ElectricUi.dress_bar(_xp_bar, XP_COLOR, 1.0)
	_xp_bar.visible = false
	_play.add_child(_xp_bar)
	_xp_label = _make_label("Livello 1", 18, Color.WHITE)
	ElectricUi.dress_label(_xp_label, 18, ElectricUi.style().white)
	_xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_xp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_xp_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_xp_label.visible = false
	_play.add_child(_xp_label)
	_wave_label = _corner_label(78.0, 26)
	_wave_icon = _corner_icon(84.0)
	_next_label = _corner_label(116.0, 30)
	_next_icon = _corner_icon(124.0)
	_class_label = _make_label("", 20, Color(1.0, 1.0, 1.0, 0.85))
	_class_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_class_label.add_theme_constant_override(&"outline_size", 6)
	_class_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_class_label.offset_left = -400.0
	_class_label.offset_right = 400.0
	_class_label.offset_top = 52.0
	_class_label.offset_bottom = 82.0
	_class_label.visible = false
	add_child(_class_label)
	_all_out_prompt = _make_label("ALL-OUT PRONTO: premi Q", 44, ALL_OUT_COLOR)
	ElectricUi.dress_label(_all_out_prompt, 44, ALL_OUT_COLOR, true)
	_all_out_prompt.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_all_out_prompt.offset_left = -400.0
	_all_out_prompt.offset_right = 400.0
	_all_out_prompt.offset_top = 122.0
	_all_out_prompt.offset_bottom = 170.0
	_all_out_prompt.visible = false
	_play.add_child(_all_out_prompt)
	_reaction_label = _make_label("", 52, Color.WHITE)
	ElectricUi.dress_label(_reaction_label, 52, ElectricUi.style().white, true)
	_reaction_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_reaction_label.offset_left = -500.0
	_reaction_label.offset_right = 500.0
	_reaction_label.offset_top = 176.0
	_reaction_label.offset_bottom = 232.0
	_reaction_label.visible = false
	_play.add_child(_reaction_label)
	_notice_label = _make_label("", 40, NOTICE_COLOR)
	ElectricUi.dress_label(_notice_label, 40, NOTICE_COLOR, true)
	_notice_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_notice_label.offset_left = -600.0
	_notice_label.offset_right = 600.0
	# Sotto l'avviso degli attacchi degli élite.
	_notice_label.offset_top = 306.0
	_notice_label.offset_bottom = 350.0
	_notice_label.visible = false
	_play.add_child(_notice_label)
	_elite_banner = EliteBanner.new()
	_elite_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_elite_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_elite_banner.offset_left = -330.0
	_elite_banner.offset_right = 330.0
	_elite_banner.offset_top = 240.0
	_elite_banner.offset_bottom = 360.0
	_elite_banner.visible = false
	_play.add_child(_elite_banner)
	_warning_label = _make_label("", 46, WARNING_COLOR)
	ElectricUi.dress_label(_warning_label, 46, WARNING_COLOR, true)
	_warning_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_warning_label.offset_left = -500.0
	_warning_label.offset_right = 500.0
	# Dove sta l'annuncio degli élite: quando un élite attacca è già spento.
	_warning_label.offset_top = 250.0
	_warning_label.offset_bottom = 298.0
	_warning_label.visible = false
	_play.add_child(_warning_label)
	_flash = ColorRect.new()
	_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.visible = false
	add_child(_flash)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


# Una scritta in alto a destra, sotto l'orologio della run.
func _corner_label(top: float, size: int) -> Label:
	var label: Label = _make_label("", size, Color.WHITE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ElectricUi.dress_label(label, size + 6, ElectricUi.style().white, true)
	label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	label.offset_left = -560.0
	label.offset_right = -64.0
	label.offset_top = top
	label.offset_bottom = top + 40.0
	label.visible = false
	_play.add_child(label)
	return label


# Il quadratino col colore dell'elemento, a destra della sua scritta.
func _corner_icon(top: float) -> ColorRect:
	var icon: ColorRect = ColorRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	icon.offset_left = -52.0
	icon.offset_right = -24.0
	icon.offset_top = top
	icon.offset_bottom = top + 28.0
	icon.visible = false
	_play.add_child(icon)
	return icon
