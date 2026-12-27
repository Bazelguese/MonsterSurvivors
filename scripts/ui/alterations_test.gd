extends CanvasLayer
## Scena di prova delle alterazioni delle mosse (passo M10 del piano delle
## mosse; scenes/tests/test_alterations.tscn): le famiglie "di numeri"
## (Scambio, Stato più forte, Raffica). Squadra: talpa (Ciottolo: Fault Line,
## Chomp, Caltrops; la prova le fa imparare a turno le mosse da provare al
## posto di Caltrops), medusa (Gocciolo: Ripple, Sea Spray), lemure
## (Scintilla: Skybolt, Quick Charge). Niente al caso: nessun nemico (salvo
## quelli messi a mano, inchiodati), attacchi base fermi, nessuna esperienza,
## le carte le manda la prova. Scrive ogni controllo nel pannello Output
## ("[ok]" oppure "[NO]").
##
## 1. I dati: 2 alterazioni per ognuno dei 17 gesti in
##    data/config/move_alterations.tres, le sei famiglie coi loro colori; nel
##    gioco solo Scambio, Stato più forte e Raffica, ognuna coi suoi numeri;
##    le firme senza alterazioni; quali alterazioni nel gioco ha ogni mossa di
##    catalogo (scritte a mano dalle tabelle di MOSSE.md).
## 2. Scambio e Stato più forte: ognuna, sulla sua mossa, cambia la copia
##    base esattamente come dice (e niente altro, né le altre mosse), una
##    volta sola.
## 3. Raffica: ognuna, presa, non cambia niente; nella raffica vale solo
##    nella posizione che dice (prima, ultima, per ogni altra, stesso
##    elemento), cambia solo i suoi numeri e solo per quel lancio.
## 4. Le regole: contano nei 3 tipi insieme ai numeri, mai sulle firme, mai
##    quelle non ancora nel gioco.
## 5. Le offerte della progressione: alterazioni giuste, coi loro testi
##    ("Flare: se nella raffica c'è un'altra tecnica di Fuoco, area doppia").
## 6. Pallini del colore della famiglia (un rombo nella lista del Focus, un
##    quadratino nell'HUD);
##    la Raffica di Flare nel colpo vero del combattimento.
## 7. Nel mondo, con nemici messi a mano: Flare che finisce chi brucia ridà il
##    doppio del Focus, Whiplash colpisce solo con la punta, Sea Spray rallenta il doppio.
## 8. Forma e Finale nella squadra (passo M20; il resto di Forma, Finale e
##    Scia è in test_moves_fire_bite): Chomp col Finale del colpo singolo
##    forte (se uccide la ricarica si dimezza, se no no), con la sua Forma e
##    quella del gesto (morde chi ha lo stato, e il vicino prende metà);
##    Hot Breath che diventa un cerchio attorno al mostro (la squadra lo
##    lancia senza mira, il combattimento colpisce il cerchio giusto).
## 9. Forma e Finale della Terra e degli artigli nella squadra (passo M22; il
##    resto è in test_moves_earth_claws): Tremor con la Forma dell'onda (la
##    squadra la fa partire dal domatore, non dal mostro), Flurry col Finale
##    del colpo singolo forte (un graffio che uccide dimezza la ricarica).
## 10. Aria e Fulmine nella squadra (passo M26; il resto è in
##    test_moves_air_lightning): Overclock (la prossima tecnica della squadra
##    si ricarica subito; col suo Scambio le prossime due; finito il tempo non
##    più), Quick Charge con la sua Forma (solo il lemure, il doppio), Skybolt
##    col suo Finale (su un carico si ricarica subito), Needlestorm con la
##    Forma del colpo singolo forte (un secondo ago, metà danno, al vicino).
## Alla fine: "Alterazioni: tutto come previsto (N controlli)." Con
## -- --quit-at-end si chiude da sola. Pose (niente controlli dopo, la scena
## resta ferma lì): --pose=1 le carte del level-up con le alterazioni;
## --pose=2 la lista del Focus e l'HUD coi rombi.

## Le carte mandate direttamente alla squadra (come farebbe la progressione).
signal card_applied(card: CardData)

const TALPA: int = 0
const MEDUSA: int = 1
const LEMURE: int = 2
const FAULT_LINE: TechniqueData = preload("res://data/moves/signatures/fault_line.tres")
const CHOMP: TechniqueData = preload("res://data/moves/body/chomp.tres")
const CALTROPS: TechniqueData = preload("res://data/moves/metal/caltrops.tres")
const RIPPLE: TechniqueData = preload("res://data/moves/water/ripple.tres")
const SEA_SPRAY: TechniqueData = preload("res://data/moves/water/sea_spray.tres")
const SKYBOLT: TechniqueData = preload("res://data/moves/lightning/skybolt.tres")
const QUICK_CHARGE: TechniqueData = preload("res://data/moves/lightning/quick_charge.tres")
const FLARE: TechniqueData = preload("res://data/moves/fire/flare.tres")
const BOULDER: TechniqueData = preload("res://data/moves/earth/boulder_toss.tres")
const GRAVE_BURST: TechniqueData = preload("res://data/moves/corruption/grave_burst.tres")
const TREMOR: TechniqueData = preload("res://data/moves/earth/tremor.tres")
const FLURRY: TechniqueData = preload("res://data/moves/body/flurry.tres")
const TAIL_SWEEP: TechniqueData = preload("res://data/moves/body/tail_sweep.tres")
const WHIPLASH: TechniqueData = preload("res://data/moves/body/whiplash.tres")
const HOT_BREATH: TechniqueData = preload("res://data/moves/fire/hot_breath.tres")
const OVERCLOCK: TechniqueData = preload("res://data/moves/lightning/overclock.tres")
const NEEDLESTORM: TechniqueData = preload("res://data/moves/air/needlestorm.tres")
const FEATHER_DART: TechniqueData = preload("res://data/moves/body/feather_dart.tres")
const BLOODLUST: TechniqueData = preload("res://data/moves/corruption/bloodlust.tres")
const WITHER: TechniqueData = preload("res://data/moves/corruption/wither.tres")
## Le alterazioni nel gioco di ogni mossa di catalogo (le 2 del gesto, meno le
## sostituite, e le sue), scritte a mano dalle tabelle di MOSSE.md: le
## famiglie fatte nel passo M10 (Scambio, Stato più forte, Raffica) e, dal
## passo M20, Forma, Finale e Scia delle mosse di Fuoco e del morso (più
## Whiplash, che è nella lista del furetto); dal passo M21 quelle delle mosse
## d'Acqua e degli occhi (e lo Scambio delle protezioni, mossa per mossa), dal
## passo M22 quelle della Terra e degli artigli, dal passo M23 quelle delle
## barriere (Rampart, Hedgehog), dal passo M24 quelle della Natura e dei
## tentacoli, dal passo M25 quelle delle evocazioni (Sproutlings, Shadow Brood),
## dal passo M26 quelle dell'Aria, del Fulmine e delle ali, dal passo M27
## quelle del Metallo (e la Scia di Battering Ram).
const EXPECTED: Dictionary = {
	"res://data/moves/fire/flare.tres": ["point_strike_shape", "point_strike_burst", "flare_stronger"],
	"res://data/moves/fire/blaze_trail.tres": ["dash_burst", "blaze_trail_trade", "blaze_trail_finale"],
	"res://data/moves/fire/flame_lance.tres": ["long_line_shape", "long_line_burst", "flame_lance_finale"],
	"res://data/moves/fire/hot_breath.tres": ["cone_shape", "cone_burst", "hot_breath_trade"],
	"res://data/moves/fire/fan_the_flames.tres": ["cone_shape", "cone_burst", "fan_the_flames_trade"],
	"res://data/moves/fire/lava_flow.tres": ["long_line_shape", "long_line_burst", "lava_flow_shape"],
	"res://data/moves/fire/powder_keg.tres": ["point_strike_shape", "point_strike_burst", "powder_keg_finale"],
	"res://data/moves/fire/wildfire.tres": ["lingering_shape", "lingering_trade", "wildfire_finale"],
	"res://data/moves/water/water_jet.tres": ["long_line_shape", "long_line_burst", "water_jet_shape"],
	"res://data/moves/water/sea_spray.tres": ["cone_shape", "cone_burst", "sea_spray_stronger"],
	"res://data/moves/water/rogue_wave.tres": ["cone_shape", "cone_burst", "rogue_wave_trade"],
	"res://data/moves/water/ripple.tres": ["ring_shape", "ring_burst", "ripple_finale"],
	"res://data/moves/water/downpour.tres": ["rain_shape", "rain_burst", "downpour_clouds"],
	"res://data/moves/water/bubble_guard.tres": ["guard_finale", "guard_trade", "bubble_guard_trade"],
	"res://data/moves/water/hot_spring.tres": ["guard_finale", "guard_trade", "hot_spring_shape"],
	"res://data/moves/water/ebb_tide.tres": ["guard_finale", "guard_trade", "ebb_tide_finale"],
	"res://data/moves/earth/boulder_toss.tres": ["point_strike_shape", "point_strike_burst", "boulder_toss_finale"],
	"res://data/moves/earth/upheaval.tres": ["point_strike_shape", "point_strike_burst", "upheaval_trade"],
	"res://data/moves/earth/ground_pound.tres": ["leap_shape", "leap_trade", "ground_pound_burst"],
	"res://data/moves/earth/tremor.tres": ["ring_shape", "ring_burst", "tremor_stronger"],
	"res://data/moves/earth/sinkhole.tres": ["lingering_shape", "lingering_trade", "sinkhole_finale"],
	"res://data/moves/earth/crystal_shower.tres": ["rain_shape", "rain_burst", "crystal_shower_finale"],
	"res://data/moves/nature/spore_burst.tres": ["cone_shape", "cone_burst", "spore_burst_stronger"],
	"res://data/moves/nature/thorn_volley.tres": ["cone_shape", "cone_burst", "thorn_volley_burst"],
	"res://data/moves/nature/bramble_patch.tres": ["lingering_shape", "lingering_trade", "bramble_patch_shape"],
	"res://data/moves/nature/fairy_ring.tres": ["lingering_shape", "lingering_trade", "fairy_ring_finale"],
	"res://data/moves/nature/puffball.tres": ["trap_shape", "puffball_finale"],
	"res://data/moves/nature/flytrap.tres": ["trap_shape", "trap_trade", "flytrap_shape"],
	"res://data/moves/nature/honeypot.tres": ["lure_shape", "lure_finale", "honeypot_trade"],
	"res://data/moves/air/slipstream.tres": ["dash_trail", "dash_burst", "slipstream_finale"],
	"res://data/moves/air/wind_shear.tres": ["long_line_shape", "long_line_burst", "wind_shear_finale"],
	"res://data/moves/air/needlestorm.tres": ["single_strike_shape", "single_strike_finale", "needlestorm_trade"],
	"res://data/moves/air/second_wind.tres": ["boost_shape", "boost_burst", "second_wind_trade"],
	"res://data/moves/air/sirocco.tres": ["cone_shape", "cone_burst", "sirocco_stronger"],
	"res://data/moves/air/headwind.tres": ["cone_shape", "cone_burst", "headwind_shape"],
	"res://data/moves/air/downdraft.tres": ["single_strike_shape", "single_strike_finale", "downdraft_trade"],
	"res://data/moves/air/dust_devil.tres": ["pull_finale", "pull_trade", "dust_devil_stronger"],
	"res://data/moves/lightning/skybolt.tres": ["point_strike_shape", "point_strike_burst", "skybolt_finale"],
	"res://data/moves/lightning/ball_lightning.tres": ["point_strike_shape", "point_strike_burst", "ball_lightning_trade"],
	"res://data/moves/lightning/flash_step.tres": ["dash_trail", "dash_burst", "flash_step_finale"],
	"res://data/moves/lightning/static_pulse.tres": ["ring_shape", "ring_burst", "static_pulse_stronger"],
	"res://data/moves/lightning/forked_lightning.tres": ["chain_shape", "chain_burst", "forked_lightning_shape"],
	"res://data/moves/lightning/thunderhead.tres": ["rain_shape", "rain_burst", "thunderhead_shape"],
	"res://data/moves/lightning/quick_charge.tres": ["boost_shape", "boost_burst", "quick_charge_shape"],
	"res://data/moves/lightning/overclock.tres": ["boost_shape", "boost_burst", "overclock_trade"],
	"res://data/moves/metal/can_opener.tres": ["single_strike_shape", "single_strike_finale", "can_opener_trade"],
	"res://data/moves/metal/caltrops.tres": ["trap_shape", "caltrops_shape"],
	"res://data/moves/metal/bayonet_charge.tres": ["dash_burst", "bayonet_charge_trail", "bayonet_charge_finale"],
	"res://data/moves/metal/railshot.tres": ["long_line_shape", "long_line_burst", "railshot_stronger"],
	"res://data/moves/metal/coup_de_grace.tres": ["single_strike_shape", "single_strike_finale", "coup_de_grace_shape"],
	"res://data/moves/metal/ironclad.tres": ["guard_finale", "guard_trade", "ironclad_trade"],
	"res://data/moves/metal/tripwire.tres": ["trap_shape", "tripwire_shape"],
	"res://data/moves/metal/hedgehog.tres": ["barrier_finale", "hedgehog_trade", "hedgehog_stronger"],
	"res://data/moves/earth/rampart.tres": ["barrier_shape", "barrier_finale", "rampart_trade"],
	# Passo M28: la Corruzione (Forma e Finale dei gesti, e le proprie).
	"res://data/moves/corruption/grave_burst.tres": ["point_strike_shape", "point_strike_burst", "grave_burst_trade"],
	"res://data/moves/corruption/miasma.tres": ["cone_shape", "cone_burst", "miasma_stronger"],
	"res://data/moves/corruption/contagion.tres": ["chain_shape", "chain_burst", "contagion_finale"],
	"res://data/moves/corruption/blight.tres": ["lingering_shape", "lingering_trade", "blight_trade"],
	"res://data/moves/corruption/bloodlust.tres": ["boost_shape", "boost_burst", "bloodlust_finale"],
	"res://data/moves/corruption/wither.tres": ["single_strike_shape", "single_strike_finale", "wither_trade"],
	# Passo M25: le evocazioni (Forma e Finale del gesto, e le proprie).
	"res://data/moves/nature/sproutlings.tres": ["summon_shape", "summon_finale", "sproutlings_shape"],
	"res://data/moves/corruption/shadow_brood.tres": ["summon_shape", "summon_finale", "shadow_brood_trade"],
	"res://data/moves/body/battering_ram.tres": ["dash_trail", "dash_burst", "battering_ram_trade"],
	"res://data/moves/body/chomp.tres": ["single_strike_shape", "single_strike_finale", "chomp_shape"],
	"res://data/moves/body/feather_dart.tres": ["long_line_shape", "long_line_burst"],
	"res://data/moves/body/wing_buffet.tres": ["cone_shape", "cone_burst", "wing_buffet_trade"],
	"res://data/moves/body/flurry.tres": ["single_strike_shape", "single_strike_finale", "flurry_burst"],
	"res://data/moves/body/rend.tres": ["cone_shape", "cone_burst", "rend_stronger"],
	"res://data/moves/body/tail_sweep.tres": ["ring_burst", "tail_sweep_stronger", "tail_sweep_trade"],
	"res://data/moves/body/tangle.tres": ["cone_shape", "cone_burst", "tangle_trade"],
	"res://data/moves/body/grapple.tres": ["pull_finale", "pull_trade", "grapple_trade"],
	"res://data/moves/body/whiplash.tres": ["long_line_burst", "whiplash_trade", "whiplash_finale"],
	"res://data/moves/body/evil_eye.tres": ["single_strike_shape", "evil_eye_burst", "evil_eye_trade"],
	"res://data/moves/body/eye_beam.tres": ["long_line_shape", "long_line_burst", "eye_beam_trade"],
}
## Le famiglie fatte nel passo M10: le sole che un gesto può accendere per
## tutte le sue mosse (in_game). Forma, Finale e Scia dei gesti si accendono
## mossa per mossa (TechniqueData.gesture_alterations_ready, dal passo M20).
const NUMBER_FAMILIES: Array[MoveAlterationData.Family] = [MoveAlterationData.Family.STRONGER_STATE, MoveAlterationData.Family.TRADE, MoveAlterationData.Family.BURST]
## Offerte simulate nella parte 5.
const SIMULATED_OFFERS: int = 1500
const NUMBER_TOLERANCE: float = 0.0005
const SECONDS_TOLERANCE: float = 0.1
const WAIT_LIMIT: float = 6.0
const TAMER_HP: int = 100000
const KILL_DAMAGE: float = 100000000.0
## Gli intervalli fra i colpi della raffica, accorciati per la prova.
const LAUNCH_INTERVAL: float = 0.05
## Dove si mira un cerchio: a questa distanza dal mostro, lontano dal domatore.
const CIRCLE_AIM: float = 3.0
## Nel mondo: dove stanno i nemici, rispetto al mostro (lontano dal domatore).
const WORLD_GAP: float = 12.0
const NEAR_ON_LINE: float = 1.2
const FAR_ON_LINE: float = 0.9
const SPRAY_DISTANCE: float = 2.0
## Passo M20: dove stanno i due nemici davanti a Chomp (dentro il suo cono).
const CHOMP_NEAR: float = 1.0
const CHOMP_FAR: float = 1.8
## Passo M26: il secondo nemico di Needlestorm, di lato rispetto al primo.
const NEEDLE_SIDE: float = 1.5
const NEEDLE_TARGET_HP: float = 5000.0
## Posa 1: quante offerte al massimo per trovarne una di sole alterazioni.
const POSE_DRAWS: int = 20000

@export var squad_members: Array[MonsterData] = []
@export var squad: Squad
@export var horde: Horde
@export var combat: CombatSystem
@export var tamer: Tamer
@export var hud: Hud
@export var wheel: TechniqueWheel
@export var progression: ProgressionSystem
@export var level_up_screen: LevelUpScreen

var _quit_at_end: bool = false
var _pose: int = 0
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _time: float = 0.0
var _label: Label
var _attacks_frozen: bool = true

var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _upgrades: Array = []  # dall'ultimo technique_upgrades_changed
var _launched: Dictionary = {}  # slot -> [numeri al lancio, a, b]
var _areas: Array = []  # [frame, forma, a, b, grandezza, colpo]
var _test_move: TechniqueData = CALTROPS  # la mossa da provare di Ciottolo, al posto di Caltrops


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.offset_right = -16.0
	_label.offset_top = 16.0
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	squad.techniques_ready.connect(_on_techniques)
	squad.techniques_changed.connect(_on_techniques)
	squad.technique_upgrades_changed.connect(func(upgrades: Array) -> void: _upgrades = upgrades)
	squad.technique_launched.connect(func(slot: int, technique: TechniqueData, _origin: Vector2, a: Vector2, b: Vector2) -> void:
		_launched[slot] = [_props(technique), a, b])
	combat.area_damage_requested.connect(func(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
		_areas.append([Engine.get_process_frames(), shape, a, b, size, attack]))
	tamer.data.max_hp = TAMER_HP
	tamer.on_heal_requested(1.0)
	# Solo carte di potenziamento (numeri e alterazioni), nessuna esperienza.
	var config: ProgressionConfig = progression.config.duplicate() as ProgressionConfig
	config.xp_per_enemy = 0.0
	config.monster_share = 1.0
	config.reaction_share = 0.0
	config.tamer_share = 0.0
	config.monster_new_move_share = 0.0
	config.monster_upgrade_share = 1.0
	config.monster_stat_share = 0.0
	config.monster_level_share = 0.0
	config.monster_xp_share = 0.0
	progression.config = config
	# La raffica parte più fitta (solo per la prova: le regole sono le stesse).
	var squad_config: SquadConfig = squad.config.duplicate() as SquadConfig
	squad_config.launch_interval = LAUNCH_INTERVAL
	squad.config = squad_config
	squad.set_start_moves(TALPA, [CHOMP, CALTROPS] as Array[TechniqueData])
	squad.set_start_moves(MEDUSA, [RIPPLE, SEA_SPRAY] as Array[TechniqueData])
	squad.set_start_moves(LEMURE, [SKYBOLT, QUICK_CHARGE] as Array[TechniqueData])
	squad.on_squad_chosen(squad_members)
	_run.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	if tamer.hp > 0 and tamer.hp * 2 < tamer.data.max_hp:
		tamer.on_heal_requested(1.0)
	# Attacchi base fermi (la prova sposta in avanti il loro prossimo colpo).
	if _attacks_frozen and squad._attack_timer.size() == squad_members.size():
		for m: int in squad_members.size():
			squad._attack_timer[m] = INF


func _run() -> void:
	print("Alterazioni: prova%s" % ("" if _pose == 0 else " (posa %d)" % _pose))
	await _wait(0.5)
	for m: int in squad_members.size():
		squad.set_passive(m, null)
	await _wait(0.3)
	if _pose == 1:
		_pose_cards()
		return
	if _pose == 2:
		_pose_focus_list()
		return
	_test_data()
	_test_permanent()
	await _test_burst()
	# Passo M26: Overclock provato nella raffica può essere rimasto armato.
	squad._overclock_charges = 0
	_test_rules()
	_test_offers()
	await _test_dots_and_combat()
	await _test_world()
	await _test_part_f()
	await _test_part_f_earth()
	await _test_part_f_air()
	await _test_part_f_corruption()
	_report()


# --- 1. I dati ---------------------------------------------------------------

func _test_data() -> void:
	var group: String = "dati"
	var rules: MoveUpgradesConfig = _rules()
	var families: MoveAlterationsConfig = rules.alterations
	_check(group, "Squadra, progressione, HUD e lista del Focus leggono le stesse alterazioni (data/config/move_alterations.tres)", families != null and progression.squad_config.move_upgrades.alterations == families and hud.move_upgrades.alterations == families and wheel.move_upgrades.alterations == families, "")
	if families == null:
		return
	var bad_gestures: PackedStringArray = PackedStringArray()
	var ids: Dictionary = {}
	for gesture: int in range(1, TechniqueData.Gesture.size()):
		var list: Array[MoveAlterationData] = families.of_gesture(gesture as TechniqueData.Gesture)
		if list.size() != 2:
			bad_gestures.append("%s: %d" % [TechniqueData.Gesture.keys()[gesture], list.size()])
		for alteration: MoveAlterationData in list:
			ids[alteration.id] = true
	_check(group, "2 alterazioni per ognuno dei 17 gesti (%d in tutto, chiavi tutte diverse)" % families.gesture_alterations.size(), bad_gestures.is_empty() and families.gesture_alterations.size() == 34 and ids.size() == 34, ", ".join(bad_gestures))
	_check(group, "sei famiglie coi loro nomi e colori (%s)" % ", ".join(families.family_names), families.family_names.size() == MoveAlterationData.Family.size() and families.family_colors.size() == MoveAlterationData.Family.size(), "")
	# Tutte le alterazioni scritte: quelle nel gioco per almeno una mossa
	# cambiano numeri che le mosse hanno; quelle fuori non cambiano niente.
	# Un gesto accende per tutte le sue mosse (in_game) solo le famiglie di
	# numeri; Forma, Finale e Scia del gesto solo mossa per mossa.
	var all: Array[MoveAlterationData] = families.gesture_alterations.duplicate()
	var ready: Dictionary = {}
	for move: TechniqueData in _all_move_files():
		for alteration: MoveAlterationData in move.alterations:
			all.append(alteration)
		for alteration: MoveAlterationData in families.alterations_for(move):
			if families.is_in_game(alteration, move):
				ready[alteration] = true
	var wrong: PackedStringArray = PackedStringArray()
	var in_game: int = 0
	var by_move: int = 0
	for alteration: MoveAlterationData in all:
		var ok: bool = alteration.id != &"" and alteration.short_name != "" and alteration.text != ""
		if alteration.gesture != TechniqueData.Gesture.NONE and alteration.in_game:
			ok = ok and NUMBER_FAMILIES.has(alteration.family)
		if alteration.in_game or ready.has(alteration):
			in_game += 1
			if not alteration.in_game:
				by_move += 1
			ok = ok and not alteration.changes.is_empty()
			ok = ok and (alteration.family == MoveAlterationData.Family.BURST) == (alteration.burst != MoveAlterationData.Burst.NONE)
			for property: String in alteration.properties():
				ok = ok and property in TechniqueData.new()
		else:
			ok = ok and alteration.changes.is_empty()
		if not ok:
			wrong.append(String(alteration.id))
	_check(group, "%d alterazioni scritte, %d nel gioco (%d del gesto accese solo per alcune mosse): coi numeri che le mosse hanno; i gesti accendono per tutti solo Scambio, Stato più forte e Raffica" % [all.size(), in_game, by_move], wrong.is_empty() and in_game > 20 and by_move == 23, ", ".join(wrong))
	var signatures_with: PackedStringArray = PackedStringArray()
	var signatures: int = 0
	for move: TechniqueData in _all_move_files():
		if move.move_kind == TechniqueData.MoveKind.SIGNATURE:
			signatures += 1
			if not families.alterations_for(move).is_empty() or not move.alterations.is_empty():
				signatures_with.append(move.display_name)
	_check(group, "le %d firme non hanno alterazioni (risposta 4 di Davide)" % signatures, signatures_with.is_empty() and signatures >= 16, ", ".join(signatures_with))
	var table: PackedStringArray = PackedStringArray()
	for path: String in EXPECTED.keys():
		var move: TechniqueData = load(path) as TechniqueData
		var got: PackedStringArray = PackedStringArray()
		for alteration: MoveAlterationData in rules.alteration_options_for(move, {}):
			got.append(alteration.id)
		if got != PackedStringArray(EXPECTED[path]):
			table.append("%s: %s invece di %s" % [move.display_name, ", ".join(got), ", ".join(PackedStringArray(EXPECTED[path]))])
	_check(group, "quali alterazioni nel gioco ha ognuna delle %d mosse di catalogo" % EXPECTED.size(), table.is_empty(), "; ".join(table))
	var outside: PackedStringArray = PackedStringArray()
	for move: TechniqueData in _all_move_files():
		if move.move_kind != TechniqueData.MoveKind.SIGNATURE and not EXPECTED.has(move.resource_path):
			outside.append(move.display_name)
	if not outside.is_empty():
		print("  (mosse di catalogo fuori dalla tabella della prova: %s)" % ", ".join(outside))
	var flare_all: PackedStringArray = PackedStringArray()
	for alteration: MoveAlterationData in families.alterations_for(FLARE):
		flare_all.append("%s%s" % [alteration.id, "" if alteration.in_game else " (non ancora)"])
	_check(group, "Flare ha le 3 di MOSSE.md: tre colpi a triangolo (Forma, per tutto il gesto non ancora), area doppia in raffica, Focus doppio se finisce chi brucia (%s)" % ", ".join(flare_all), flare_all == PackedStringArray(["point_strike_shape (non ancora)", "point_strike_burst", "flare_stronger"]), "")
	var shape: MoveAlterationData = rules.alteration_of(FLARE, &"point_strike_shape")
	# (Dal passo M28 anche Grave Burst li accende: si prova con una sua copia
	# che non li accende per sé, senza gesture_alterations_ready.)
	var bare_grave: TechniqueData = GRAVE_BURST.duplicate() as TechniqueData
	bare_grave.gesture_alterations_ready = PackedInt32Array()
	_check(group, "i tre colpi a triangolo sono nel gioco per Flare (accesi da lei, passo M20), Boulder Toss (passo M22) e Grave Burst (passo M28), ma non per una mossa dello stesso gesto che non li accende per sé", families.is_in_game(shape, FLARE) and families.is_in_game(shape, BOULDER) and families.is_in_game(shape, GRAVE_BURST) and not families.is_in_game(shape, bare_grave) and not rules.alteration_options_for(bare_grave, {}).has(shape), "")
	var blaze: Array[MoveAlterationData] = families.alterations_for(load("res://data/moves/fire/blaze_trail.tres") as TechniqueData)
	_check(group, "Blaze Trail: la Scia del gesto sostituita dalle sue (%d alterazioni, nessuna scia del gesto)" % blaze.size(), not blaze.any(func(a: MoveAlterationData) -> bool: return a.id == &"dash_trail") and blaze.any(func(a: MoveAlterationData) -> bool: return a.id == &"blaze_trail_trade"), "")


# --- 2. Scambio e Stato più forte -----------------------------------------------

func _test_permanent() -> void:
	var group: String = "scambio e stato più forte"
	var rules: MoveUpgradesConfig = _rules()
	var tested: int = 0
	for path: String in EXPECTED.keys():
		var move: TechniqueData = load(path) as TechniqueData
		var permanent: Array[MoveAlterationData] = rules.alteration_options_for(move, {}).filter(func(a: MoveAlterationData) -> bool: return a.is_permanent())
		if permanent.is_empty():
			continue
		_put_on_talpa(move)
		var slot: int = _slot_of(TALPA, move)
		for alteration: MoveAlterationData in permanent:
			tested += 1
			var bases_before: Array = _all_props(squad._technique_bases)
			var lives_before: Array = _all_props(_techniques)
			var expected: Dictionary = _model(squad._technique_bases[slot], alteration, 1)
			_send(move, alteration.id, TALPA)
			var bases_after: Array = _all_props(squad._technique_bases)
			var lives_after: Array = _all_props(_techniques)
			var base_wrong: PackedStringArray = _diff(expected, bases_after[slot])
			var live_changed: PackedStringArray = _diff(lives_before[slot], lives_after[slot])
			var others: PackedStringArray = PackedStringArray()
			for k: int in _techniques.size():
				if k != slot and (not _diff(bases_before[k], bases_after[k]).is_empty() or not _diff(lives_before[k], lives_after[k]).is_empty()):
					others.append(_techniques[k].display_name)
			var only_its: bool = not live_changed.is_empty() and Array(live_changed).all(func(p: String) -> bool: return alteration.properties().has(p))
			_check(group, "%s, %s (%s): base come dice, in campo cambia solo %s, le altre mosse no" % [move.display_name, alteration.short_name, _family(alteration), ", ".join(live_changed)], base_wrong.is_empty() and only_its and others.is_empty(), "base diversa: %s; altre: %s" % [", ".join(base_wrong), ", ".join(others)])
			var once: Array = _all_props(_techniques)
			_send(move, alteration.id, TALPA)
			_check(group, "%s, %s: presa una volta; la seconda carta non cambia niente" % [move.display_name, alteration.short_name], int(_taken(slot).get(alteration.id, 0)) == 1 and _diff_all(once, _all_props(_techniques)).is_empty(), str(_taken(slot)))
	_check(group, "provate %d alterazioni di Scambio e Stato più forte" % tested, tested >= 17, "")


# --- 3. Raffica --------------------------------------------------------------------

func _test_burst() -> void:
	var group: String = "raffica"
	var rules: MoveUpgradesConfig = _rules()
	var tested: int = 0
	for path: String in EXPECTED.keys():
		var move: TechniqueData = load(path) as TechniqueData
		var bursts: Array[MoveAlterationData] = rules.alteration_options_for(move, {}).filter(func(a: MoveAlterationData) -> bool: return not a.is_permanent())
		if bursts.is_empty():
			continue
		_put_on_talpa(move)
		var slot: int = _slot_of(TALPA, move)
		for alteration: MoveAlterationData in bursts:
			# Una mossa con due Raffiche (Thorn Volley, passo M24): ognuna da
			# sola, sulla mossa rimessa da capo.
			if alteration != bursts[0]:
				_restart_on_talpa(move)
				slot = _slot_of(TALPA, move)
			tested += 1
			var before: Array = _all_props(_techniques)
			var bases: Array = _all_props(squad._technique_bases)
			_send(move, alteration.id, TALPA)
			_check(group, "%s, %s: presa, conta (%s) ma non cambia niente fuori dalla raffica" % [move.display_name, alteration.short_name, str(_taken(slot))], int(_taken(slot).get(alteration.id, 0)) == 1 and _diff_all(before, _all_props(_techniques)).is_empty() and _diff_all(bases, _all_props(squad._technique_bases)).is_empty(), "")
			await _check_burst(move, alteration)
	_check(group, "provate %d alterazioni di Raffica" % tested, tested >= 25, "")


# Le due raffiche di un'alterazione: una dove vale (i numeri al lancio come
# dice, con le volte giuste) e una dove no (i numeri al lancio quelli di
# sempre); dopo ogni lancio la mossa in campo torna com'era.
func _check_burst(move: TechniqueData, alteration: MoveAlterationData) -> void:
	var group: String = "raffica"
	var mine: Array = [TALPA, move]
	var other: Array = [MEDUSA, RIPPLE]
	var third: Array = [LEMURE, SKYBOLT]
	var cases: Array = []  # [descrizione, raffica, volte attese]
	match alteration.burst:
		MoveAlterationData.Burst.FIRST:
			cases = [["prima di due", [mine, other], 1], ["seconda di due", [other, mine], 0]]
		MoveAlterationData.Burst.LAST:
			cases = [["ultima di due", [other, mine], 1], ["prima di due", [mine, other], 0]]
		MoveAlterationData.Burst.PER_OTHER:
			cases = [["con altre due", [mine, other, third], 2], ["da sola", [mine], 0]]
		MoveAlterationData.Burst.SAME_ELEMENT:
			cases = [["con un'altra di %s" % move.type.display_name, [mine, [MEDUSA, move]], 1], ["con una d'Acqua", [mine, other], 0]]
	if alteration.burst == MoveAlterationData.Burst.SAME_ELEMENT:
		squad.on_move_learned(MEDUSA, move, SEA_SPRAY)
	for case: Array in cases:
		var slot: int = _slot_of(TALPA, move)
		await _wait_free()
		var live_before: Dictionary = _props(_techniques[slot])
		var expected: Dictionary = _model(_techniques[slot], alteration, case[2])
		var launched: Dictionary = await _burst(case[1])
		var got: Array = launched.get(slot, [])
		var wrong: PackedStringArray = _diff(expected, got[0]) if not got.is_empty() else PackedStringArray(["non è partita"])
		var changed: PackedStringArray = _diff(live_before, got[0]) if not got.is_empty() else PackedStringArray()
		var said: String = ("cambia %s" % ", ".join(changed)) if case[2] > 0 else "niente cambia"
		_check(group, "%s, %s, %s: %s" % [move.display_name, alteration.short_name, case[0], said], wrong.is_empty() and (case[2] == 0) == changed.is_empty(), ", ".join(wrong))
		_check(group, "%s, %s, %s: dopo il lancio la mossa torna com'era" % [move.display_name, alteration.short_name, case[0]], _diff(live_before, _props(_techniques[_slot_of(TALPA, move)])).is_empty(), ", ".join(_diff(live_before, _props(_techniques[_slot_of(TALPA, move)]))))
		# Una linea o un cono più lunghi arrivano più lontano.
		if case[2] > 0 and alteration.properties().has("attack_range") and not got.is_empty():
			var length: float = (got[1] as Vector2).distance_to(got[2])
			_check(group, "%s, %s: il cono arriva lontano quanto la gittata nuova (%.2f)" % [move.display_name, alteration.short_name, length], _near(length, float(expected["attack_range"])), "attesa %.2f" % float(expected["attack_range"]))
	if alteration.burst == MoveAlterationData.Burst.SAME_ELEMENT:
		squad.on_move_learned(MEDUSA, SEA_SPRAY, move)


# --- 4. Le regole -------------------------------------------------------------------

func _test_rules() -> void:
	var group: String = "regole"
	var rules: MoveUpgradesConfig = _rules()
	# Tre tipi di numeri: l'alterazione non entra più.
	_put_on_talpa(BOULDER)
	var boulder: int = _slot_of(TALPA, BOULDER)
	for id: StringName in [&"damage", &"area", &"cooldown"]:
		card_applied.emit(CardData.upgrade_card(BOULDER, id, TALPA))
	var before: Array = _all_props(_techniques)
	_send(BOULDER, &"point_strike_burst", TALPA)
	_check(group, "Boulder Toss con 3 tipi di numeri: l'alterazione non entra (%s)" % str(_taken(boulder)), _taken(boulder).size() == 3 and not _taken(boulder).has(&"point_strike_burst") and _diff_all(before, _all_props(_techniques)).is_empty(), "")
	_check(group, "e la progressione non la propone", not _options_of(TALPA, BOULDER).has(&"point_strike_burst"), ", ".join(_options_of(TALPA, BOULDER)))
	# Tre alterazioni: niente più numeri.
	_put_on_talpa(TAIL_SWEEP)
	var sweep: int = _slot_of(TALPA, TAIL_SWEEP)
	_check(group, "Tail Sweep, prima: la progressione propone numeri e 3 alterazioni (%s)" % ", ".join(_options_of(TALPA, TAIL_SWEEP)), _options_of(TALPA, TAIL_SWEEP).has(&"damage") and _options_of(TALPA, TAIL_SWEEP).has(&"tail_sweep_trade"), "")
	for id: StringName in [&"ring_burst", &"tail_sweep_stronger", &"tail_sweep_trade"]:
		_send(TAIL_SWEEP, id, TALPA)
	before = _all_props(_techniques)
	card_applied.emit(CardData.upgrade_card(TAIL_SWEEP, &"damage", TALPA))
	_check(group, "Tail Sweep con 3 alterazioni: il danno non entra più (%s)" % str(_taken(sweep)), _taken(sweep).size() == 3 and not _taken(sweep).has(&"damage") and _diff_all(before, _all_props(_techniques)).is_empty(), "")
	_check(group, "e la progressione non propone più niente per Tail Sweep", _options_of(TALPA, TAIL_SWEEP).is_empty(), ", ".join(_options_of(TALPA, TAIL_SWEEP)))
	# Le firme no.
	before = _all_props(_techniques)
	_send(FAULT_LINE, &"point_strike_burst", TALPA)
	_send(FAULT_LINE, &"cone_burst", TALPA)
	var fault: int = _slot_of(TALPA, FAULT_LINE)
	_check(group, "Fault Line (firma): nessuna alterazione entra, né la progressione ne propone", _taken(fault).is_empty() and _diff_all(before, _all_props(_techniques)).is_empty() and _options_of(TALPA, FAULT_LINE).all(func(id: StringName) -> bool: return rules.kind(id) != null), str(_taken(fault)))
	# Quelle non ancora nel gioco no: lo Scambio di Feather Dart (la piuma
	# trapassa già senza perdere danno: resta fuori, passo M26). Prima del
	# passo M28 la prova usava i tre colpi a triangolo di Grave Burst, che
	# ora li accende.
	_put_on_talpa(FEATHER_DART)
	var dart: int = _slot_of(TALPA, FEATHER_DART)
	var dart_before: Dictionary = _taken(dart).duplicate()
	before = _all_props(_techniques)
	_send(FEATHER_DART, &"feather_dart_trade", TALPA)
	_check(group, "Feather Dart: il suo Scambio (non ancora nel gioco) non entra né si propone", _taken(dart) == dart_before and _diff_all(before, _all_props(_techniques)).is_empty() and not _options_of(TALPA, FEATHER_DART).has(&"feather_dart_trade"), str(_taken(dart)))
	_put_on_talpa(FLARE)


# --- 5. Offerte -----------------------------------------------------------------------

func _test_offers() -> void:
	var group: String = "offerte"
	var rules: MoveUpgradesConfig = _rules()
	# Ciottolo ha Flare (senza niente), Gocciolo Ripple e Sea Spray, Scintilla
	# Skybolt e Quick Charge.
	var bad: PackedStringArray = PackedStringArray()
	var seen: Dictionary = {}
	var alterations: int = 0
	var flare_card: CardData = null
	for n: int in SIMULATED_OFFERS:
		for card: CardData in progression._draw([]):
			if card.kind != CardData.Kind.UPGRADE or rules.kind(card.upgrade) != null:
				continue
			alterations += 1
			var k: int = _slot_of(card.monster, card.technique)
			var alteration: MoveAlterationData = rules.alteration_of(card.technique, card.upgrade)
			var ok: bool = k != -1 and alteration != null and alteration == card.alteration and rules.alterations.is_in_game(alteration, card.technique) and rules.can_take(_taken(k), alteration.id, 1)
			var element: TypeData = _techniques[k].type if k != -1 else null
			ok = ok and card.display_name == "%s: %s" % [card.technique.display_name, alteration.short_name]
			ok = ok and card.description.begins_with(alteration.sentence(element))
			ok = ok and progression._target_text(card).contains("alterazione: %s" % rules.alterations.family_name(alteration.family))
			if not ok and bad.size() < 5:
				bad.append("%s / %s" % [card.display_name, card.description.replace("\n", " ")])
			seen["%d|%s|%s" % [card.monster, card.technique.resource_path, card.upgrade]] = true
			if card.technique == FLARE and card.upgrade == &"point_strike_burst":
				flare_card = card
	_check(group, "%d offerte: %d carte di alterazione, ognuna di una mossa del mostro, nel gioco, non presa, col suo testo" % [SIMULATED_OFFERS, alterations], bad.is_empty() and alterations > 0, "; ".join(bad))
	var missing: PackedStringArray = PackedStringArray()
	for m: int in squad_members.size():
		for option: Array in progression.upgrade_options_of(m):
			if option[1] is MoveAlterationData and not seen.has("%d|%s|%s" % [m, (option[0] as TechniqueData).resource_path, (option[1] as MoveAlterationData).id]):
				missing.append("%s %s" % [(option[0] as TechniqueData).display_name, (option[1] as MoveAlterationData).id])
	_check(group, "escono tutte le alterazioni possibili", missing.is_empty(), ", ".join(missing))
	var text: String = flare_card.description.replace("\n", " · ") if flare_card != null else ""
	var target: String = progression._target_text(flare_card) if flare_card != null else ""
	_check(group, "la carta di Flare: \"%s\" / \"%s\" / \"%s\"" % [flare_card.display_name if flare_card != null else "", target, text], flare_card != null and text.begins_with("Se nella raffica c'è un'altra tecnica di Fuoco, area doppia.") and target.contains("alterazione: Raffica"), "")


# --- 6. Pallini e Raffica nel colpo vero ---------------------------------------------------

func _test_dots_and_combat() -> void:
	var group: String = "pallini"
	var rules: MoveUpgradesConfig = _rules()
	var flare: int = _slot_of(TALPA, FLARE)
	card_applied.emit(CardData.upgrade_card(FLARE, &"damage", TALPA))
	_send(FLARE, &"point_strike_burst", TALPA)
	_send(FLARE, &"flare_stronger", TALPA)
	_check(group, "Flare: danno 1, area doppia in raffica, Focus doppio (%s)" % str(_taken(flare)), _taken(flare).size() == 3, "")
	_check(group, "HUD: sotto Flare tre gruppi da un pallino (\"%s\")" % hud.shown_upgrades(flare), hud.shown_upgrades(flare) == "1 1 1", "")
	var burst: MoveAlterationData = rules.alteration_of(FLARE, &"point_strike_burst")
	var stronger: MoveAlterationData = rules.alteration_of(FLARE, &"flare_stronger")
	_check(group, "il colore dei rombi è quello della famiglia (Raffica, Stato più forte), quello del danno resta suo", rules.color_of(&"point_strike_burst", _techniques[flare], Color.BLACK) == rules.alterations.family_color(burst.family) and rules.color_of(&"flare_stronger", _techniques[flare], Color.BLACK) == rules.alterations.family_color(stronger.family) and rules.color_of(&"damage", _techniques[flare], Color.BLACK) == rules.kind(&"damage").color and rules.is_alteration(&"flare_stronger", _techniques[flare]) and not rules.is_alteration(&"damage", _techniques[flare]), "")
	wheel.on_focus_changed(true)
	wheel._current = TALPA
	wheel._cursor = squad.moves_of(TALPA).find(FLARE)
	var shown: Dictionary = wheel.shown()
	var footer: String = shown.footer
	_check(group, "lista del Focus: i pallini di Flare e in fondo \"%s\"" % footer, (shown.upgrades as PackedStringArray)[wheel._cursor] == "1 1 1" and footer.contains("Danno 1/3") and footer.contains("Area doppia in raffica") and footer.contains("Focus doppio se finisce chi brucia"), str(shown.upgrades))
	wheel.on_focus_changed(false)
	# La Raffica di Flare arriva al combattimento: con un'altra tecnica di
	# Fuoco il colpo è grande il doppio, con una d'Acqua no.
	group = "raffica nel colpo"
	squad.on_move_learned(MEDUSA, FLARE, SEA_SPRAY)
	var radius: float = _techniques[flare].radius
	for case: Array in [["con Flare di Gocciolo", [[TALPA, FLARE], [MEDUSA, FLARE]], 2.0], ["con Ripple", [[TALPA, FLARE], [MEDUSA, RIPPLE]], 1.0]]:
		_areas.clear()
		await _burst(case[1])
		var sizes: PackedFloat32Array = PackedFloat32Array()
		for area: Array in _areas:
			if (area[5] as AttackInfo).technique == _techniques[flare]:
				sizes.append(area[4])
		_check(group, "Flare di Ciottolo %s: il colpo del combattimento ha raggio %s (mossa %.2f)" % [case[0], str(sizes), radius], sizes.size() == 1 and _near(sizes[0], radius * case[2]), "atteso %.2f" % (radius * case[2]))


# --- 7. Nel mondo -------------------------------------------------------------------------

func _test_world() -> void:
	var group: String = "nel mondo"
	await _clear()
	var away: Vector2 = _away_from_tamer(TALPA)
	var side: Vector2 = away.orthogonal()
	var origin: Vector2 = squad._world_positions[TALPA]
	# Flare: Gocciolo senza alterazione, Ciottolo col Focus doppio se finisce chi brucia.
	var spots: PackedVector2Array = PackedVector2Array([origin + away * WORLD_GAP, origin + away * WORLD_GAP + side * WORLD_GAP])
	var burning: PackedInt32Array = _place(spots)
	var plain: int = _slot_of(MEDUSA, FLARE)
	var strong: int = _slot_of(TALPA, FLARE)
	for i: int in burning:
		horde._apply_burn(i, 0.1, 3.0, false)
		horde._hp[i] = 1.0
	var back: PackedFloat32Array = PackedFloat32Array()
	var listen: Callable = func(amount: float) -> void: back.append(amount)
	horde.focus_returned.connect(listen)
	combat.on_technique_launched(plain, _techniques[plain], squad._world_positions[MEDUSA], spots[0], spots[0])
	combat.on_technique_launched(strong, _techniques[strong], origin, spots[1], spots[1])
	horde.focus_returned.disconnect(listen)
	_check(group, "Flare finisce uno che brucia: senza alterazione torna il suo Focus, con lei il doppio (%s)" % str(back), back == PackedFloat32Array([FLARE.burning_focus, FLARE.burning_focus * 2.0]), "")
	await _clear()
	# Whiplash: prima colpisce tutta la linea, con lo Scambio solo la punta
	# (e la linea è lunga il doppio).
	_put_on_talpa(WHIPLASH)
	var whip: int = _slot_of(TALPA, WHIPLASH)
	var short_length: float = _techniques[whip].attack_range
	var long_length: float = short_length * 2.0
	var near_at: Vector2 = origin + away * NEAR_ON_LINE
	var far_at: Vector2 = origin + away * long_length * FAR_ON_LINE
	var targets: PackedInt32Array = _place(PackedVector2Array([near_at, far_at]))
	var hp: PackedFloat32Array = PackedFloat32Array([horde._hp[targets[0]], horde._hp[targets[1]]])
	combat.on_technique_launched(whip, _techniques[whip], origin, origin, origin + away * short_length)
	await _wait(0.05)
	_check(group, "Whiplash di prima: prende il nemico vicino, non arriva a quello lontano", horde._hp[targets[0]] < hp[0] and is_equal_approx(horde._hp[targets[1]], hp[1]), "vita %.1f → %.1f, %.1f → %.1f" % [hp[0], horde._hp[targets[0]], hp[1], horde._hp[targets[1]]])
	_send(WHIPLASH, &"whiplash_trade", TALPA)
	hp = PackedFloat32Array([horde._hp[targets[0]], horde._hp[targets[1]]])
	combat.on_technique_launched(whip, _techniques[whip], origin, origin, origin + away * _techniques[whip].attack_range)
	await _wait(0.05)
	_check(group, "Whiplash lunga il doppio (%.2f → %.2f), solo la punta: il vicino no, il lontano sì" % [short_length, _techniques[whip].attack_range], _near(_techniques[whip].attack_range, long_length) and is_equal_approx(horde._hp[targets[0]], hp[0]) and horde._hp[targets[1]] < hp[1], "vita %.1f → %.1f, %.1f → %.1f" % [hp[0], horde._hp[targets[0]], hp[1], horde._hp[targets[1]]])
	await _clear()
	# Sea Spray: il rallentato dura il doppio.
	_put_on_talpa(SEA_SPRAY)
	var spray: int = _slot_of(TALPA, SEA_SPRAY)
	var slowed: PackedInt32Array = _place(PackedVector2Array([origin + away * SPRAY_DISTANCE]))
	combat.on_technique_launched(spray, _techniques[spray], origin, origin, origin + away * _techniques[spray].attack_range)
	await _wait(0.05)
	var first: float = horde._slow_left[slowed[0]]
	await _clear()
	_send(SEA_SPRAY, &"sea_spray_stronger", TALPA)
	slowed = _place(PackedVector2Array([origin + away * SPRAY_DISTANCE]))
	combat.on_technique_launched(spray, _techniques[spray], origin, origin, origin + away * _techniques[spray].attack_range)
	await _wait(0.05)
	var second: float = horde._slow_left[slowed[0]]
	# Letti tutti e due un attimo dopo il colpo: col doppio la differenza è
	# proprio la durata di prima.
	var seconds: float = SEA_SPRAY.slow_seconds
	_check(group, "Sea Spray: rallentato per %.2f s, con Stato più forte %.2f s (%.1f s in più: il doppio)" % [first, second, second - first], first > seconds - SECONDS_TOLERANCE * 2.0 and absf(second - first - seconds) <= SECONDS_TOLERANCE, "file %.1f s" % seconds)
	await _clear()


# --- 8. Forma e Finale nella squadra (passo M20) ---------------------------------------

func _test_part_f() -> void:
	var group: String = "forma e finale nella squadra"
	await _clear()
	var away: Vector2 = _away_from_tamer(TALPA)
	var origin: Vector2 = squad._world_positions[TALPA]
	# Chomp da capo (la parte 2 gli ha già dato le sue alterazioni).
	_put_on_talpa(CHOMP)
	var chomp: int = _slot_of(TALPA, CHOMP)
	var cooldown: float = _techniques[chomp].cooldown
	_send(CHOMP, &"single_strike_finale", TALPA)
	_check(group, "Chomp prende il Finale del colpo singolo forte (%s)" % str(_taken(chomp)), _taken(chomp).has(&"single_strike_finale") and is_equal_approx(_techniques[chomp].kill_recharge, 0.5), "")
	# Il morso uccide: la ricarica che resta si dimezza.
	var fragile: PackedInt32Array = _place(PackedVector2Array([origin + away * CHOMP_NEAR]))
	horde._hp[fragile[0]] = 1.0
	await _burst([[TALPA, CHOMP]])
	await _wait(0.05)
	var halved: float = squad._cooldown_left[chomp]
	_check(group, "Chomp uccide: la ricarica riparte da metà (%.2f s su %.2f)" % [halved, cooldown], horde._hp[fragile[0]] <= 0.0 and halved <= cooldown * 0.5 + SECONDS_TOLERANCE and halved >= cooldown * 0.5 - 0.5, "")
	await _clear()
	# Il morso non uccide: la ricarica resta intera.
	var tough: PackedInt32Array = _place(PackedVector2Array([origin + away * CHOMP_NEAR]))
	await _burst([[TALPA, CHOMP]])
	await _wait(0.05)
	var whole: float = squad._cooldown_left[chomp]
	_check(group, "Chomp non uccide: la ricarica resta intera (%.2f s su %.2f)" % [whole, cooldown], horde._hp[tough[0]] > 0.0 and whole > cooldown * 0.75, "")
	await _clear()
	# La Forma del gesto e quella di Chomp: due nemici senza stato davanti,
	# il vicino prende il morso pieno e quello dopo metà.
	_send(CHOMP, &"chomp_shape", TALPA)
	_send(CHOMP, &"single_strike_shape", TALPA)
	_check(group, "Chomp con le sue 3 alterazioni (%s)" % str(_taken(chomp)), _taken(chomp).size() == 3 and _techniques[chomp].strongest_state_target and is_equal_approx(_techniques[chomp].second_target, 0.5), "")
	var pair: PackedInt32Array = _place(PackedVector2Array([origin + away * CHOMP_NEAR, origin + away * CHOMP_FAR]))
	var hp: PackedFloat32Array = PackedFloat32Array([horde._hp[pair[0]], horde._hp[pair[1]]])
	await _burst([[TALPA, CHOMP]])
	await _wait(0.05)
	var lost_near: float = hp[0] - horde._hp[pair[0]]
	var lost_far: float = hp[1] - horde._hp[pair[1]]
	_check(group, "senza stati: il più vicino prende il morso (%.1f), il secondo metà (%.1f)" % [lost_near, lost_far], lost_near > 0.0 and _near(lost_far, lost_near * 0.5), "")
	await _clear()
	# Il più lontano ha già lo stato del morso (in mano alla talpa: %s): è lui
	# il morso pieno (e lo stato lo fa più forte), il vicino prende metà.
	var state: TypeData.ElementState = _techniques[chomp].type.element_state
	pair = _place(PackedVector2Array([origin + away * CHOMP_NEAR, origin + away * CHOMP_FAR]))
	_give_state(pair[1], state)
	hp = PackedFloat32Array([horde._hp[pair[0]], horde._hp[pair[1]]])
	await _burst([[TALPA, CHOMP]])
	await _wait(0.05)
	var lost_fresh: float = hp[0] - horde._hp[pair[0]]
	var lost_marked: float = hp[1] - horde._hp[pair[1]]
	_check(group, "con lo stato (%s) sul più lontano: morde lui (%.1f, più del morso pieno %.1f), il vicino prende metà (%.1f)" % [_techniques[chomp].type.display_name, lost_marked, lost_near, lost_fresh], lost_marked > lost_near and _near(lost_fresh, lost_near * 0.5), "")
	await _clear()
	# Hot Breath: il cono diventa un cerchio attorno al mostro, più corto.
	_put_on_talpa(HOT_BREATH)
	var breath: int = _slot_of(TALPA, HOT_BREATH)
	var reach: float = squad._technique_bases[breath].attack_range
	_send(HOT_BREATH, &"cone_shape", TALPA)
	var live: TechniqueData = _techniques[breath]
	_check(group, "Hot Breath, cerchio attorno a sé: senza mira, raggio %.2f (0,6 volte la gittata %.2f)" % [squad._technique_bases[breath].radius, reach], live.shape == TechniqueData.Shape.NO_AIM and _near(squad._technique_bases[breath].radius, reach * 0.6) and live.radius > 0.0, "")
	_areas.clear()
	var launched: Dictionary = await _burst([[TALPA, HOT_BREATH]])
	var got: Array = launched.get(breath, [])
	var circles: int = 0
	for area: Array in _areas:
		var attack: AttackInfo = area[5]
		if attack.technique == live and area[1] == TechniqueData.Shape.CIRCLE and _near(area[4], live.radius) and (area[2] as Vector2).distance_to(got[1] if not got.is_empty() else Vector2.INF) <= 0.01:
			circles += 1
	_check(group, "la squadra lo lancia dal mostro (a = b = dov'è) e il combattimento colpisce il cerchio attorno a lui", not got.is_empty() and (got[1] as Vector2).is_equal_approx(got[2]) and circles == 1, "%d cerchi" % circles)
	await _clear()
	await _test_part_f_water()


# Passo M21: Ripple con la Forma dell'onda attorno a sé parte dal domatore.
func _test_part_f_water() -> void:
	var group: String = "forma e finale nella squadra"
	_put_on_talpa(RIPPLE)
	var ripple: int = _slot_of(TALPA, RIPPLE)
	var tamer_at: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	_check(group, "Ripple senza la Forma: la squadra lo lancia dal mostro, lontano dal domatore", squad._world_positions[TALPA].distance_to(tamer_at) > _techniques[ripple].radius, "")
	_send(RIPPLE, &"ring_shape", TALPA)
	var live: TechniqueData = _techniques[ripple]
	_areas.clear()
	var launched: Dictionary = await _burst([[TALPA, RIPPLE]])
	var got: Array = launched.get(ripple, [])
	var circles: int = 0
	for area: Array in _areas:
		var attack: AttackInfo = area[5]
		if attack.technique == live and area[1] == TechniqueData.Shape.CIRCLE and _near(area[4], live.radius) and (area[2] as Vector2).distance_to(tamer_at) <= 0.01:
			circles += 1
	_check(group, "Ripple, parte dal domatore: la squadra lo lancia dal domatore (a = b = dov'è lui) e il combattimento colpisce il cerchio attorno a lui", live.from_tamer and not got.is_empty() and (got[1] as Vector2).distance_to(tamer_at) <= 0.01 and (got[2] as Vector2).distance_to(tamer_at) <= 0.01 and circles == 1, "%d cerchi" % circles)
	await _clear()


# --- 9. Forma e Finale della Terra e degli artigli nella squadra (passo M22) ----------

func _test_part_f_earth() -> void:
	var group: String = "terra e artigli nella squadra"
	await _clear()
	var tamer_at: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	# Tremor: con la Forma dell'onda parte dal domatore, non dal mostro.
	_put_on_talpa(TREMOR)
	var tremor: int = _slot_of(TALPA, TREMOR)
	var plain: Dictionary = await _burst([[TALPA, TREMOR]])
	var got: Array = plain.get(tremor, [])
	_check(group, "Tremor senza: la squadra lo lancia dal mostro", not got.is_empty() and (got[1] as Vector2).distance_to(squad._hold_position[TALPA]) <= 0.01 and (got[1] as Vector2).distance_to(tamer_at) > 0.5, str(got.slice(1)))
	_send(TREMOR, &"ring_shape", TALPA)
	var live: TechniqueData = _techniques[tremor]
	_check(group, "Tremor prende la Forma dell'onda (%s)" % str(_taken(tremor)), _taken(tremor).has(&"ring_shape") and live.from_tamer and live.shape == TechniqueData.Shape.NO_AIM, "")
	_areas.clear()
	var launched: Dictionary = await _burst([[TALPA, TREMOR]])
	got = launched.get(tremor, [])
	tamer_at = Vector2(tamer.global_position.x, tamer.global_position.z)
	var circles: int = 0
	for area: Array in _areas:
		var attack: AttackInfo = area[5]
		if attack.technique == live and area[1] == TechniqueData.Shape.CIRCLE and _near(area[4], live.radius) and (area[2] as Vector2).distance_to(tamer_at) <= 0.01:
			circles += 1
	_check(group, "Tremor con: la squadra lo lancia dal domatore (a = b = dov'è) e il combattimento colpisce il cerchio attorno a lui", not got.is_empty() and (got[1] as Vector2).distance_to(tamer_at) <= 0.01 and (got[1] as Vector2).is_equal_approx(got[2]) and circles == 1, "%d cerchi" % circles)
	await _clear()
	# Flurry col Finale del colpo singolo forte: il graffio che uccide dimezza
	# la ricarica che resta; se nessuno muore resta intera.
	_put_on_talpa(FLURRY)
	var flurry: int = _slot_of(TALPA, FLURRY)
	var cooldown: float = _techniques[flurry].cooldown
	_send(FLURRY, &"single_strike_finale", TALPA)
	_check(group, "Flurry prende il Finale del colpo singolo forte (%s)" % str(_taken(flurry)), _taken(flurry).has(&"single_strike_finale") and is_equal_approx(_techniques[flurry].kill_recharge, 0.5), "")
	var origin: Vector2 = squad._world_positions[TALPA]
	var away: Vector2 = _away_from_tamer(TALPA)
	var fragile: PackedInt32Array = _place(PackedVector2Array([origin + away * CHOMP_NEAR]))
	horde._hp[fragile[0]] = 1.0
	await _burst([[TALPA, FLURRY]])
	await _wait(0.05)
	var halved: float = squad._cooldown_left[flurry]
	_check(group, "un graffio di Flurry uccide: la ricarica riparte da metà (%.2f s su %.2f)" % [halved, cooldown], horde._hp[fragile[0]] <= 0.0 and halved <= cooldown * 0.5 + SECONDS_TOLERANCE and halved >= cooldown * 0.5 - 0.5, "")
	await _clear()
	var tough: PackedInt32Array = _place(PackedVector2Array([origin + away * CHOMP_NEAR]))
	await _burst([[TALPA, FLURRY]])
	await _wait(0.05)
	var whole: float = squad._cooldown_left[flurry]
	_check(group, "Flurry non uccide: la ricarica resta intera (%.2f s su %.2f)" % [whole, cooldown], horde._hp[tough[0]] > 0.0 and whole > cooldown * 0.75, "")
	await _clear()


# --- 10. Aria e Fulmine nella squadra (passo M26) -------------------------------------

func _test_part_f_air() -> void:
	var group: String = "aria e fulmine nella squadra"
	await _clear()
	squad._overclock_charges = 0
	var skybolt: int = _slot_of(LEMURE, SKYBOLT)
	var ripple: int = _slot_of(MEDUSA, RIPPLE)
	var quick: int = _slot_of(LEMURE, QUICK_CHARGE)
	# Overclock: la prossima mossa della squadra parte due volte.
	_put_on_talpa(OVERCLOCK)
	var overclock: int = _slot_of(TALPA, OVERCLOCK)
	var twice: Array = []
	var note: Callable = func(slot: int, _move: TechniqueData, _origin: Vector2, a: Vector2, _b: Vector2, share: float) -> void: twice.append([slot, a, share])
	squad.technique_repeated.connect(note)
	await _burst([[LEMURE, SKYBOLT]])
	await _wait(0.6)
	_check(group, "senza Overclock: Skybolt parte una volta sola", twice.is_empty(), str(twice))
	await _burst([[TALPA, OVERCLOCK], [LEMURE, SKYBOLT], [MEDUSA, RIPPLE]])
	await _wait(0.6)
	_check(group, "Overclock, poi Skybolt e Ripple: Skybolt parte due volte nello stesso punto, la seconda vale metà; Ripple no", twice.size() == 1 and twice[0][0] == skybolt and _near(twice[0][2], _techniques[overclock].overclock_share) and squad._overclock_charges == 0, str(twice))
	_check(group, "le ricariche partono una volta sola, da intere (%.2f, %.2f, %.2f s)" % [squad._cooldown_left[skybolt], squad._cooldown_left[ripple], squad._cooldown_left[overclock]], squad._cooldown_left[skybolt] > _techniques[skybolt].cooldown * 0.4 and squad._cooldown_left[overclock] > _techniques[overclock].cooldown * 0.8, "")
	_check(group, "Overclock non mette potenziamenti a tempo", squad._boosts.is_empty(), str(squad._boosts.size()))
	# Il danno: chi sta nel punto prende il colpo, e poi metà.
	await _clear()
	squad._overclock_charges = 1
	squad._overclock_left = 10.0
	squad._overclock_share = 0.5
	var struck: Array = []
	var hear: Callable = func(_s: TechniqueData.Shape, _a: Vector2, _b: Vector2, _z: float, attack: AttackInfo) -> void:
		if attack.technique == _techniques[skybolt]:
			struck.append(attack.damage)
	combat.area_damage_requested.connect(hear)
	await _burst([[LEMURE, SKYBOLT]])
	await _wait(0.6)
	combat.area_damage_requested.disconnect(hear)
	_check(group, "il secondo colpo fa metà del primo (%s)" % str(struck), struck.size() == 2 and _near(struck[1], struck[0] * 0.5), "")
	# Quello che potenzia non parte due volte: dura di più.
	squad._overclock_charges = 1
	squad._overclock_left = 10.0
	twice.clear()
	await _burst([[LEMURE, QUICK_CHARGE]])
	var lasts: float = squad._boosts[0][4] if not squad._boosts.is_empty() else 0.0
	_check(group, "Quick Charge con Overclock dura una volta e mezza (%.2f s)" % lasts, twice.is_empty() and lasts > _techniques[quick].duration * 1.3 and lasts <= _techniques[quick].duration * 1.5 + 0.01, "")
	squad._overclock_charges = 0
	# Col suo Scambio: le prossime due, e la sua ricarica doppia.
	var cooldown: float = _techniques[overclock].cooldown
	_send(OVERCLOCK, &"overclock_trade", TALPA)
	_check(group, "Overclock con lo Scambio: due mosse e ricarica doppia (%.2f s)" % _techniques[overclock].cooldown, _techniques[overclock].overclock_count == 2 and _near(_techniques[overclock].cooldown, cooldown * 2.0), "")
	twice.clear()
	await _burst([[TALPA, OVERCLOCK], [LEMURE, SKYBOLT], [MEDUSA, RIPPLE]])
	await _wait(0.6)
	_check(group, "Overclock con lo Scambio, poi Skybolt e Ripple: partono due volte tutte e due", twice.size() == 2 and squad._overclock_charges == 0, str(twice))
	# Finito il suo tempo, Overclock non vale più.
	await _burst([[TALPA, OVERCLOCK]])
	var armed: bool = squad._overclock_charges == 2 and squad._overclock_left > _techniques[overclock].duration - 0.5
	squad._overclock_left = 0.1
	await _wait(0.3)
	twice.clear()
	await _burst([[LEMURE, SKYBOLT]])
	await _wait(0.6)
	_check(group, "Overclock lanciato da solo resta armato %.0f s; finito il tempo, Skybolt parte una volta sola" % _techniques[overclock].duration, armed and squad._overclock_charges == 0 and twice.is_empty(), str(twice))
	_check(group, "la lista del Focus lo dice: \"%s\"" % TechniqueInfo.describe(_techniques[overclock]), TechniqueInfo.describe(_techniques[overclock]).contains("le prossime 2 mosse della squadra partono due volte"), "")
	squad.technique_repeated.disconnect(note)
	await _clear()
	# Quick Charge con la sua Forma: solo il lemure, ma il doppio.
	await _burst([[LEMURE, QUICK_CHARGE]])
	var speeds: Array = range(squad_members.size()).map(func(m: int) -> float: return squad._recharge_speed(m, -1))
	_check(group, "Quick Charge senza: ricariche +50%% per tutti (%s)" % str(speeds), speeds.all(func(v: float) -> bool: return _near(v, QUICK_CHARGE.recharge_speed)), "")
	_send(QUICK_CHARGE, &"quick_charge_shape", LEMURE)
	await _burst([[LEMURE, QUICK_CHARGE]])
	speeds = range(squad_members.size()).map(func(m: int) -> float: return squad._recharge_speed(m, -1))
	var doubled: float = 1.0 + (QUICK_CHARGE.recharge_speed - 1.0) * 2.0
	_check(group, "Quick Charge con la sua Forma: solo il lemure, ricariche x%.2f; gli altri niente (%s)" % [doubled, str(speeds)], _near(speeds[LEMURE], doubled) and _near(speeds[TALPA], 1.0) and _near(speeds[MEDUSA], 1.0), "")
	await _clear()
	# Skybolt col suo Finale: se prende un nemico carico si ricarica subito
	# (lo impara Ciottolo, che resta fermo dove mira la prova).
	_put_on_talpa(SKYBOLT)
	var bolt: int = _slot_of(TALPA, SKYBOLT)
	_send(SKYBOLT, &"skybolt_finale", TALPA)
	# (Prima finiscono i potenziamenti di Quick Charge, che la raffica aspetta:
	# il carico messo a mano non deve scadere intanto.)
	await _wait_free()
	var center: Vector2 = _aim(bolt)[0]
	var charged: PackedInt32Array = _place(PackedVector2Array([center]))
	_give_state(charged[0], TypeData.ElementState.CHARGED)
	await _burst([[TALPA, SKYBOLT]])
	await _wait(0.05)
	_check(group, "Skybolt col Finale su un nemico carico: la scarica scatta e si ricarica subito (%.2f s)" % squad._cooldown_left[bolt], _taken(bolt).has(&"skybolt_finale") and is_zero_approx(squad._cooldown_left[bolt]), str(_taken(bolt)))
	await _clear()
	_place(PackedVector2Array([center]))
	await _burst([[TALPA, SKYBOLT]])
	await _wait(0.05)
	_check(group, "Skybolt col Finale su un nemico non carico: la ricarica resta (%.2f s)" % squad._cooldown_left[bolt], squad._cooldown_left[bolt] > _techniques[bolt].cooldown * 0.5, "")
	await _clear()
	# Needlestorm con la Forma del colpo singolo forte: un secondo ago, con
	# metà danno, al nemico più vicino al primo.
	_put_on_talpa(NEEDLESTORM)
	var storm: int = _slot_of(TALPA, NEEDLESTORM)
	var aim: Vector2 = _aim(storm)[0]
	var side: Vector2 = (aim - squad._world_positions[TALPA]).normalized().orthogonal() * NEEDLE_SIDE
	var pair: PackedInt32Array = _place(PackedVector2Array([aim, aim + side]))
	for i: int in pair:
		horde._hp[i] = NEEDLE_TARGET_HP
	var hp: PackedFloat32Array = PackedFloat32Array([horde._hp[pair[0]], horde._hp[pair[1]]])
	await _burst([[TALPA, NEEDLESTORM]])
	await _wait(_techniques[storm].duration + 0.6)
	var plain_first: float = hp[0] - horde._hp[pair[0]]
	_check(group, "Needlestorm senza: tutti gli aghi sul primo (%.1f), niente al vicino" % plain_first, plain_first > 0.0 and is_equal_approx(horde._hp[pair[1]], hp[1]), "%.1f" % (hp[1] - horde._hp[pair[1]]))
	await _clear()
	_send(NEEDLESTORM, &"single_strike_shape", TALPA)
	pair = _place(PackedVector2Array([aim, aim + side]))
	for i: int in pair:
		horde._hp[i] = NEEDLE_TARGET_HP
	hp = PackedFloat32Array([horde._hp[pair[0]], horde._hp[pair[1]]])
	await _burst([[TALPA, NEEDLESTORM]])
	await _wait(_techniques[storm].duration + 0.6)
	var first: float = hp[0] - horde._hp[pair[0]]
	var second: float = hp[1] - horde._hp[pair[1]]
	_check(group, "Needlestorm con la Forma: il primo prende gli aghi pieni (%.1f), il vicino un ago a metà per ognuno (%.1f)" % [first, second], _near(first, plain_first) and _near(second, first * 0.5), "")
	await _clear()


# --- 11. Corruzione nella squadra (passo M28) ------------------------------------------

func _test_part_f_corruption() -> void:
	var group: String = "corruzione nella squadra"
	await _clear()
	squad._overclock_charges = 0
	# Bloodlust: tutta la squadra fa più danno (Potenza) finché dura, e il
	# domatore prende più danno; finito, tutto come prima.
	_put_on_talpa(BLOODLUST)
	var lust: int = _slot_of(TALPA, BLOODLUST)
	var before: Array = range(squad_members.size()).map(func(m: int) -> float: return squad._stat_multiplier(m, MonsterData.Stat.POWER))
	var ripple: int = _slot_of(MEDUSA, RIPPLE)
	var ripple_damage: float = _techniques[ripple].damage
	await _burst([[TALPA, BLOODLUST]])
	var during: Array = range(squad_members.size()).map(func(m: int) -> float: return squad._stat_multiplier(m, MonsterData.Stat.POWER))
	var all_up: bool = true
	for m: int in squad_members.size():
		all_up = all_up and _near(during[m], before[m] * BLOODLUST.boost_multiplier)
	_check(group, "Bloodlust: la Potenza di tutta la squadra x%s (%s), e Ripple della medusa fa più danno (%.1f invece di %.1f)" % [str(BLOODLUST.boost_multiplier), str(during), _techniques[ripple].damage, ripple_damage], all_up and _near(_techniques[ripple].damage, ripple_damage * BLOODLUST.boost_multiplier), "")
	_check(group, "Bloodlust: intanto il domatore prende x%s il danno" % str(1.0 + BLOODLUST.tamer_damage_taken), _near(tamer.vulnerability(), 1.0 + BLOODLUST.tamer_damage_taken), str(tamer.vulnerability()))
	await _wait(_techniques[lust].duration + 0.3)
	var after: Array = range(squad_members.size()).map(func(m: int) -> float: return squad._stat_multiplier(m, MonsterData.Stat.POWER))
	_check(group, "Bloodlust finito (%.0f s): la Potenza torna com'era e il domatore prende il danno di sempre" % _techniques[lust].duration, after == before and _near(tamer.vulnerability(), 1.0) and _near(_techniques[ripple].damage, ripple_damage), str(after))
	# Wither col suo Scambio: il domatore paga al lancio, dalla squadra.
	_put_on_talpa(WITHER)
	var wither: int = _slot_of(TALPA, WITHER)
	_send(WITHER, &"wither_trade", TALPA)
	var center: Vector2 = _aim(wither)[0]
	_place(PackedVector2Array([center]))
	tamer.on_heal_requested(1.0)
	var hp: int = tamer.hp
	await _burst([[TALPA, WITHER]])
	var cost: int = ceili(tamer.data.max_hp * _techniques[wither].tamer_life_cost)
	_check(group, "Wither con lo Scambio: lanciato dalla squadra, il domatore paga %d HP (il %.0f%%)" % [cost, _techniques[wither].tamer_life_cost * 100.0], _taken(wither).has(&"wither_trade") and hp - tamer.hp == cost and cost > 0, "%d" % (hp - tamer.hp))
	tamer.on_heal_requested(1.0)
	await _clear()


# Mette sul nemico i lo stato state, come se un colpo glielo avesse dato.
func _give_state(i: int, state: TypeData.ElementState) -> void:
	match state:
		TypeData.ElementState.BURN:
			horde._burn_dps[i] = 3.0
			horde._burn_left[i] = 3.0
		TypeData.ElementState.UNBALANCED:
			horde._unbalance_left[i] = 3.0
		TypeData.ElementState.ARMOR_BROKEN:
			horde._armor_bonus[i] = 0.2
			horde._armor_left[i] = 3.0
		TypeData.ElementState.CORRUPTED:
			horde._corrupt_left[i] = 3.0
		TypeData.ElementState.CHARGED:
			horde._charge_left[i] = 3.0
	horde._status[i] |= Horde._state_bit(state)


# --- Pose -------------------------------------------------------------------------------

func _pose_cards() -> void:
	_put_on_talpa(FLARE)
	# Carte finché ne escono tre di alterazione (Flare, Sea Spray, Skybolt...).
	var cards: Array[CardData] = []
	for n: int in POSE_DRAWS:
		cards = progression._draw([])
		if cards.all(func(c: CardData) -> bool: return c.alteration != null):
			break
	var targets: PackedStringArray = PackedStringArray()
	for card: CardData in cards:
		targets.append(progression._target_text(card))
	level_up_screen.on_cards_offered(2, cards, targets, 0)
	_label.text = "Alterazioni: le carte del level-up"


func _pose_focus_list() -> void:
	_put_on_talpa(TAIL_SWEEP)
	card_applied.emit(CardData.upgrade_card(TAIL_SWEEP, &"damage", TALPA))
	card_applied.emit(CardData.upgrade_card(TAIL_SWEEP, &"damage", TALPA))
	_send(TAIL_SWEEP, &"tail_sweep_trade", TALPA)
	_send(TAIL_SWEEP, &"ring_burst", TALPA)
	card_applied.emit(CardData.upgrade_card(CHOMP, &"area", TALPA))
	_send(RIPPLE, &"ring_burst", MEDUSA)
	wheel.on_focus_changed(true)
	wheel._current = TALPA
	wheel._cursor = squad.moves_of(TALPA).find(TAIL_SWEEP)
	wheel._canvas.queue_redraw()
	_label.text = "Alterazioni: rombi nella lista del Focus e nell'HUD"


# --- Segnali e aiuti ---------------------------------------------------------------------

func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func _rules() -> MoveUpgradesConfig:
	return squad.config.move_upgrades


# Ciottolo impara move al posto della mossa da provare di prima (perde le
# sue carte: riparte dal file).
func _put_on_talpa(move: TechniqueData) -> void:
	if move == _test_move:
		return
	if squad.moves_of(TALPA).has(move):
		# Ciottolo ce l'ha già fra le sue (Chomp): la rimette da capo, senza
		# potenziamenti, passando per un'altra mossa (una mossa non entra due volte).
		var spare: TechniqueData = BOULDER if not squad.moves_of(TALPA).has(BOULDER) else RIPPLE
		squad.on_move_learned(TALPA, spare, move)
		squad.on_move_learned(TALPA, move, spare)
		return
	squad.on_move_learned(TALPA, move, _test_move)
	_test_move = move


# Rimette da capo la mossa move di Ciottolo, senza potenziamenti, passando
# per un'altra mossa (una mossa non entra due volte).
func _restart_on_talpa(move: TechniqueData) -> void:
	var spare: TechniqueData = BOULDER if not squad.moves_of(TALPA).has(BOULDER) else RIPPLE
	squad.on_move_learned(TALPA, spare, move)
	squad.on_move_learned(TALPA, move, spare)


# Una carta di alterazione mandata alla squadra (CardData.upgrade_card con la
# chiave dell'alterazione).
func _send(move: TechniqueData, id: StringName, monster: int) -> void:
	card_applied.emit(CardData.upgrade_card(move, id, monster))


# Le chiavi che la progressione propone alla mossa move del mostro monster.
func _options_of(monster: int, move: TechniqueData) -> Array[StringName]:
	var ids: Array[StringName] = []
	for option: Array in progression.upgrade_options_of(monster):
		if option[0] == move:
			ids.append((option[1] as MoveUpgradeData).id if option[1] is MoveUpgradeData else (option[1] as MoveAlterationData).id)
	return ids


# Una raffica: le tecniche [mostro, mossa] messe in coda nel Focus in
# quell'ordine, poi il Focus si chiude. Risponde quello che è partito:
# slot -> [numeri al lancio, a, b].
func _burst(entries: Array) -> Dictionary:
	await _wait_free()
	_launched.clear()
	var slots: PackedInt32Array = PackedInt32Array()
	for entry: Array in entries:
		var slot: int = _slot_of(entry[0], entry[1])
		slots.append(slot)
		squad._cooldown_left[slot] = 0.0
	squad.on_focus_changed(true)
	for slot: int in slots:
		var aim: Array = _aim(slot)
		squad.on_technique_confirmed(slot, aim[0], aim[1])
	squad.on_focus_changed(false)
	var waited: float = 0.0
	while waited < WAIT_LIMIT and not Array(slots).all(func(s: int) -> bool: return _launched.has(s)):
		await get_tree().process_frame
		waited += get_process_delta_time()
	return _launched.duplicate()


# Dove mira la tecnica slot (come la mira del Focus): un cerchio a poca
# distanza dal mostro, una linea o un cono lunghi quanto la gittata, lontano
# dal domatore.
func _aim(slot: int) -> Array:
	var monster: int = _owner_slots[slot]
	var at: Vector2 = squad._world_positions[monster]
	var away: Vector2 = _away_from_tamer(monster)
	var technique: TechniqueData = _techniques[slot]
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			var center: Vector2 = at + away * minf(CIRCLE_AIM, technique.attack_range)
			return [center, center]
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			return [at, at + away * technique.attack_range]
	return [at, at]


func _away_from_tamer(monster: int) -> Vector2:
	var tamer_at: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	var away: Vector2 = squad._world_positions[monster] - tamer_at
	return away.normalized() if away.length() > 0.1 else Vector2.RIGHT


func _wait_free() -> void:
	var waited: float = 0.0
	# Anche i potenziamenti a tempo (Second Wind, Quick Charge) devono essere
	# finiti: quando finiscono le mosse in campo si ricalcolano.
	while waited < WAIT_LIMIT * 3.0 and (squad._held.has(1) or squad._arriving.has(1) or not squad._queue_slots.is_empty() or not squad._boosts.is_empty()):
		await get_tree().process_frame
		waited += get_process_delta_time()


# Toglie tutti i nemici e aspetta che l'orda li tolga dagli array.
func _clear() -> void:
	var at: Vector2 = Vector2(tamer.global_position.x, tamer.global_position.z)
	var kill: AttackInfo = AttackInfo.new(KILL_DAMAGE, null, false)
	kill.leaves_mark = false
	horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 1000.0, kill)
	await _wait(0.3)


# Mette nemici di prova nei punti dati, inchiodati; risponde i loro indici.
func _place(points: PackedVector2Array) -> PackedInt32Array:
	var first: int = horde._count
	horde.spawn(points.size(), 0)
	var indices: PackedInt32Array = PackedInt32Array()
	for k: int in points.size():
		var i: int = first + k
		horde._pos[i] = points[k]
		horde._knock[i] = Vector2.ZERO
		horde._pin_left[i] = INF
		indices.append(i)
	return indices


func _slot_of(monster: int, move: TechniqueData) -> int:
	for k: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[k] == monster and _techniques[k].source_file() == move:
			return k
	return -1


func _taken(k: int) -> Dictionary:
	return _upgrades[k] if k >= 0 and k < _upgrades.size() else {}


func _family(alteration: MoveAlterationData) -> String:
	return _rules().alterations.family_name(alteration.family)


# I numeri (e i sì e no) di una mossa: nome -> valore.
func _props(technique: TechniqueData) -> Dictionary:
	var values: Dictionary = {}
	for property: Dictionary in technique.get_property_list():
		if property.usage & PROPERTY_USAGE_STORAGE != 0 and property.type in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL]:
			values[property.name] = technique.get(property.name)
	return values


func _all_props(list: Array[TechniqueData]) -> Array:
	var all: Array = []
	for technique: TechniqueData in list:
		all.append(_props(technique))
	return all


# I numeri che la mossa technique avrebbe con l'alterazione presa times volte.
func _model(technique: TechniqueData, alteration: MoveAlterationData, times: int) -> Dictionary:
	var copy: TechniqueData = technique.duplicate() as TechniqueData
	alteration.apply_to(copy, times)
	return _props(copy)


# I nomi dei numeri diversi fra before e after.
func _diff(before: Dictionary, after: Dictionary) -> PackedStringArray:
	var list: PackedStringArray = PackedStringArray()
	for key: String in before.keys():
		var a: Variant = before[key]
		var b: Variant = after.get(key)
		if typeof(a) == TYPE_FLOAT or typeof(b) == TYPE_FLOAT:
			if not _near(float(b), float(a)):
				list.append(key)
		elif a != b:
			list.append(key)
	return list


func _diff_all(before: Array, after: Array) -> PackedStringArray:
	var list: PackedStringArray = PackedStringArray()
	if before.size() != after.size():
		return PackedStringArray(["mosse diverse"])
	for k: int in before.size():
		for key: String in _diff(before[k], after[k]):
			list.append("%d/%s" % [k, key])
	return list


func _all_move_files() -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for folder: String in DirAccess.get_directories_at("res://data/moves"):
		if folder == "test":
			continue
		for file: String in DirAccess.get_files_at("res://data/moves/" + folder):
			if file.ends_with(".tres"):
				var move: TechniqueData = load("res://data/moves/%s/%s" % [folder, file]) as TechniqueData
				if move != null:
					list.append(move)
	return list


func _near(value: float, expected: float) -> bool:
	return absf(value - expected) <= NUMBER_TOLERANCE * maxf(absf(expected), 0.0001)


func _wait(seconds: float) -> void:
	var end: float = _time + seconds
	while _time < end:
		await get_tree().process_frame


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  [%s] %s: %s (%s)" % ["ok" if ok else "NO", group, what, detail])
	if not ok:
		_failures.append("%s: %s (%s)" % [group, what, detail])


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Alterazioni: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Alterazioni: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	_label.text = "Alterazioni: %s" % ("tutto come previsto" if _failures.is_empty() else "%d problemi" % _failures.size())
	if _quit_at_end:
		get_tree().quit()
