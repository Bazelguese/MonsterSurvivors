extends "res://scripts/ui/autoplay_test.gd"
## La partita automatica sulla brughiera (docs/PIANO_ZONE.md, prova 1): sale in
## sella, va alla roccaforte più vicina ancora nemica, ci gira dentro finché è
## libera, prende i fuggiaschi (con --pact dopo il patto) e passa alla prossima. Usa Focus, carte ed evoluzioni come la partita
## automatica normale, con le stesse opzioni. In fondo scrive, per ogni
## roccaforte, quanto ci ha messo e quanti ne ha battuti al secondo.
## Con --lair-after=N, libere N roccaforti va alla tana ed entra (con --duel si gioca
## anche il duello): scrive quanto è forte la squadra e quanto il boss.
## Con --save-setup=<file.tres> salva la squadra con cui arriva al boss, per
## test_duel_balance.tscn -- --setup=<file.tres>.
## Con --surface=S a S secondi l'orologio salta alle 20:00 e sbuca il gigante.
## Con --giant=F si va subito dal gigante, con F di Focus: scrive quanto dura.
## Con --skip-to=S, quando sono tutte libere l'orologio salta a S secondi.
## Con --errand-only=N va subito a tutte quelle del tipo N (ZonesErrandData.Kind; 4 = i passaggi).
## Con --errands va anche alle attività: a quelle più vicine della prossima roccaforte, e,
## quando sono tutte libere, a quelle che restano. Scrive quanto ci mette a ognuna.
## Con --events va anche agli eventi (senza, ci sono lo stesso ma li lascia stare);
## --event-every=S li fa arrivare dopo S, 2S e 3S secondi invece che a 5, 10 e 15 minuti.
## Con --obstacles rompe gli ostacoli mirando, se può. Per misurare quanto si accorcia una
## battaglia: --break rompe ogni ostacolo appena entra (il primo elemento; --break=1 il secondo),
## --no-obstacles li toglie (senza, un colpo di passaggio può romperli), --life-lost=X prova
## un'altra parte di vita tolta, --obstacle-kind=0..3 mette solo quel tipo (ZonesObstacleData.Kind)
## e --freed=N chiude dopo N roccaforti libere.
## Con --riders in sella va a turno su tutti, e ogni tanto cambia in corsa (senza, sempre sul primo).
## Con --offers la squadra è quella offerta: il primo di --squad, poi sempre a caso.
## tools/godot.sh --headless --fixed-fps 30 --path . scenes/tests/test_zones_autoplay.tscn -- --seconds=600 --quit-at-end

@onready var _war: ZonesWar = $Main/ZonesWar
@onready var _ride: ZonesRide = $Main/ZonesRide
@onready var _prizes: ZonesPrizes = $Main/ZonesPrizes
@onready var _prize_screen: ZonesPrizeScreen = $Main/ZonesPrizeScreen
@onready var _tricks: ZonesTricks = $Main/ZonesTricks
@onready var _giant: ZonesGiant = $Main/ZonesGiant
@onready var _visit: ZonesVisit = $Main/ZonesVisit
@onready var _wisps: ZonesWisps = $Main/ZonesWisps
@onready var _relics: ZonesRelics = $Main/ZonesRelics
@onready var _altars: ZonesAltars = $Main/ZonesAltars
@onready var _relic_screen: ZonesRelicScreen = $Main/ZonesRelicScreen
@onready var _errands: ZonesErrands = $Main/ZonesErrands
@onready var _passages: ZonesPassages = $Main/ZonesPassages
@onready var _events: ZonesEvents = $Main/ZonesEvents
@onready var _obstacles: ZonesObstacles = $Main/ZonesObstacles
@onready var _moor_horde: ZonesHorde = $Main/Horde
@onready var _hud: Hud = $Main/Hud

## Dentro gira attorno al centro: a che parte del raggio, e quanto avanti guarda.
const CIRCLE_SHARE: float = 0.5
const CIRCLE_STEP: float = 0.5
## Col guardiano in campo gira attorno a lui, a questa distanza.
const AWAKE_CIRCLE: float = 11.0
const GUARDIAN_CIRCLE: float = 5.5
## Da solo con chi batte a terra attorno a sé (la medusa): addosso alla creatura, se no non ci arriva.
const FIRST_CIRCLE: float = 2.5
const FIRST_AFTER: float = 5.0
## Va a prendere un premio acceso se è lontano meno di così (la Cura solo da ferito).
const PRIZE_FAR: float = 60.0
const PRIZE_SHOW_SECONDS: float = 0.8
const RARE_CHASE: float = 45.0
const RARE_BESIDE: float = 10.0
const RARE_LEAD: float = 25.0
## A quanto si avvicina al boss che si fa vivo.
const VISIT_NEAR: float = 8.0
const MOUNT_FROM: float = 20.0
## Nella nebbia che arriva aspetta a tanto dal centro.
const FOG_WAIT: float = 44.0
## Quanto lontano aspetta la fine della guerra fra corrotti.
const WAR_WAIT: float = 27.0
## La guerra: quanto dietro alla prima schiera si mette.
const WAR_BEHIND: float = 15.0
## La stella: quanti secondi prima esce dall'ombra.
const STAR_LEAVES: float = 2.4
const MOUNT_EVERY: float = 1.0
## Con --riders, dopo tanti secondi in sella passa a un altro.
const RIDER_SECONDS: float = 6.0
## Dopo tanti secondi accanto a un'attività non finita se ne va.
const ERRAND_PATIENCE: float = 60.0

## Dal gigante: a che distanza gli gira attorno, e quanto lontano sta dalla zampa.
const GIANT_CIRCLE: float = 8.0
const PAW_KEEP: float = 1.5

## Oltre questi avvisi in fila la partita automatica dice quali sono.
const ONE_PIECE: Array[String] = ["All-Out e domatore", "luogo e righe", "domatore e riserva"]
const LONG_QUEUE: int = 4
var _bard_watch: BardWatch
var _all_ride: bool = false
var _rider: int = -1
var _rode: float = 0.0
var _most_waiting: int = 0
var _most_notices: int = 0
var _hud_clashes: int = 0
var _clashed: Dictionary[String, int] = {}  # quali zone si sono toccate, e per quanti fotogrammi
var _touching: Array[String] = []  # quelle che si toccavano al fotogramma prima
var _lair_after: int = 99
var _sleepy: bool = false
var _giant_focus: float = -1.0
var _giant_from: float = -1.0
var _slams: int = 0
var _caught: int = 0
var _real: float = 0.0
var _lair_wait: float = 0.0
var _skip_to: float = -1.0
# A questo secondo l'orologio salta a poco prima delle 20:00: sbuca il gigante.
var _surface_at: float = -1.0
var _target: int = -1
var _entered_at: Dictionary[int, float] = {}
var _army_at: Dictionary[int, int] = {}
var _kills: int = 0
var _kills_at: Dictionary[int, int] = {}
var _lines: PackedStringArray = PackedStringArray()
var _mount_wait: float = 0.0
var _rare_meet: Vector2 = Vector2.ZERO
var _rare_seconds: float = 0.0
var _colossus_seconds: float = 0.0
var _most_alive: int = 0
var _trampled: int = 0
var _alive_sum: float = 0.0
var _alive_time: float = 0.0
var _guardian_at: Vector2 = Vector2.INF
var _called_at: float = 0.0
var _stopped: int = 0
var _alarms: int = 0
var _prize_wait: float = 0.0
var _prize_open: bool = false
var _bell_wait: float = 0.0
var _place_hits: int = 0
var _place_hurt: float = 0.0
var _echoes: int = 0
var _bells: int = 0
var _dried: int = 0
var _with_errands: bool = false
var _errand_only: int = -1
var _errand: int = -1
var _errand_from: Dictionary[int, float] = {}
var _errands_done: int = 0
var _last_errand: float = 0.0
var _break: int = -1
var _freed_goal: int = 99
var _with_obstacles: bool = false
var _with_events: bool = false
var _storm_from: float = INF
var _storm_under: float = 0.0
var _storm_bolts: int = 0
var _storm_hits: int = 0
# Il quarto che cambia: secondi dentro, Focus dai fiori, scottature di domatore e mostri, bruciati.
var _quarter_seconds: float = 0.0
var _quarter_from: float = INF
var _flower_focus: float = 0.0
var _burns: Vector3i = Vector3i.ZERO
var _jumps: int = 0
var _event_every: float = -1.0
var _gift_levels: int = 0
var _event_only: int = -1
var _last_night: PackedStringArray = PackedStringArray()
var _visit_ran: bool = false
var _usual_focus: float = 0.0
var _deal_wait: float = 0.0
var _event_count: int = 0
# Gli scatti (--frames): quando è cominciato il fotogramma, quanti nodi c'erano, le durate di tutti.
var _frame_from: int = 0
var _frame_nodes: int = 0
var _frame_times: PackedFloat32Array = PackedFloat32Array()
const SLOW_FRAME_MS: float = 16.0


# Partendo da soli (scenes/moor_solo.tscn): si segue la traccia di --creature, o la più vicina; --only-first
# chiude al patto. --stroll, da filmare: si sta fermi un momento, poi si va a piedi sulle impronte.
var _first: ZonesFirst
var _only_first: bool = false
var _wants_new: bool = false
var _stroll: bool = false
const STROLL_STILL: float = 5.0
const STROLL_TURN: float = 0.9
var _first_told: float = 0.0
var _first_downs: int = 0
var _first_met: float = -1.0
var _first_fell: float = -1.0
var _first_taken: bool = false


func _enter_tree() -> void:
	CollectionSandbox.enter()
	LastNightSandbox.enter()
	# --last-night=furetto_mascherato:1,geco:2: l'ultima partita l'ha persa chi aveva questi.
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--last-night="):
			_last_night = arg.trim_prefix("--last-night=").split(",")
			LastNightSandbox.lose(_last_night, "alla Fonte calda")
	# --creature=<nome del file>: nella collezione manca solo lei, quindi è fra le tre, ed è quella che si segue.
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--creature="):
			_wants_new = true
			CollectionSandbox.lack(arg.trim_prefix("--creature="), ($Main/SquadSelect as SquadSelect).roster.monsters)
	($Main/SquadSelect as ZonesSquadSelect).questions_first = false
	($Main/SquadSelect as ZonesSquadSelect).offers = "--offers" in OS.get_cmdline_user_args()


func _exit_tree() -> void:
	CollectionSandbox.leave()
	LastNightSandbox.leave()


func _choose_squad() -> void:
	await super()
	if _first != null:
		return
	var screen: ZonesOfferScreen = $Main/ZonesOfferScreen
	await _wait(PRIZE_SHOW_SECONDS)
	while screen.page() != ZonesOfferScreen.Page.CLOSED:
		_log("offerte: %s" % ", ".join(screen.monsters().map(func(one: MonsterData) -> String: return one.name_at(0))))
		await _key(KEY_1 + randi() % screen.monsters().size())
		await _wait(PRIZE_SHOW_SECONDS)
		await _key(KEY_ENTER)
		await _wait(PRIZE_SHOW_SECONDS)


func _ready() -> void:
	super()
	_first = get_node_or_null("Main/ZonesFirst")
	if _first != null:
		_watch_first()
	get_tree().process_frame.connect(_watch_hud)
	_bard_watch = BardWatch.new()
	add_child(_bard_watch)
	_bard_watch.setup($Main)
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--stroll":
			_stroll = true
		if arg == "--only-first":
			_only_first = true
		elif arg.begins_with("--lair-after="):
			_lair_after = int(arg.trim_prefix("--lair-after="))
		elif arg.begins_with("--giant="):
			_giant_focus = arg.trim_prefix("--giant=").to_float()
			_lair_after = 0
		elif arg == "--sleepy":
			# Come se la vena del sonno fosse già spezzata.
			_sleepy = true
		elif arg == "--riders":
			_all_ride = true
			get_tree().process_frame.connect(_change_rider)
		elif arg == "--frames":
			get_tree().process_frame.connect(_watch_frame)
		elif arg.begins_with("--skip-to="):
			_skip_to = arg.trim_prefix("--skip-to=").to_float()
		elif arg.begins_with("--surface="):
			_surface_at = arg.trim_prefix("--surface=").to_float()
		elif arg == "--break" or arg.begins_with("--break="):
			_break = arg.trim_prefix("--break").trim_prefix("=").to_int()
		elif arg == "--no-obstacles":
			($Main/ZonesDraw as ZonesDraw).with_obstacles = false
		elif arg == "--no-storm":
			($Main/ZonesDraw as ZonesDraw).with_storm = false
		elif arg.begins_with("--life-lost="):
			for kind: ZonesObstacleData in _war.config.obstacle_kinds:
				kind.life_lost = arg.trim_prefix("--life-lost=").to_float()
		elif arg.begins_with("--obstacle-kind="):
			var draw: ZonesDraw = $Main/ZonesDraw
			draw.config.obstacle_kinds = [draw.config.obstacle_kinds[arg.trim_prefix("--obstacle-kind=").to_int()]]
		elif arg.begins_with("--freed="):
			_freed_goal = arg.trim_prefix("--freed=").to_int()
		elif arg == "--obstacles":
			_with_obstacles = true
		elif arg == "--errands":
			_with_errands = true
		elif arg.begins_with("--errand-only="):
			_with_errands = true
			_errand_only = int(arg.trim_prefix("--errand-only="))
		elif arg == "--events":
			_with_events = true
		elif arg.begins_with("--event-every="):
			_event_every = arg.trim_prefix("--event-every=").to_float()
		elif arg.begins_with("--rare-life="):
			_war.config.rare_life = arg.trim_prefix("--rare-life=").to_float()
		elif arg.begins_with("--colossus-life="):
			_war.config.colossus_life = arg.trim_prefix("--colossus-life=").to_float()
		elif arg.begins_with("--levels="):
			_gift_levels = arg.trim_prefix("--levels=").to_int()
		elif arg.begins_with("--event-only="):
			_event_only = arg.trim_prefix("--event-only=").to_int()
	$Main/ZonesStorm.under_changed.connect(func(active: bool) -> void:
		if not active and _storm_from < INF:
			_storm_under += _run_clock - _storm_from
		_storm_from = _run_clock if active else INF
		_log("TEMPORALE  %s a %.0f s" % ["sotto" if active else "fuori", _run_clock]))
	$Main/ZonesStorm.bolt_fallen.connect(func(at: Vector2, _core: float, _radius: float, _damage: float, _edge: float, _element: TypeData, _pass: int) -> void:
		_storm_bolts += 1
		_log("TEMPORALE  fulmine a %.0f unità, a %.0f s" % [at.distance_to(_tamer_pos), _run_clock]))
	$Main/ZonesStorm.tamer_struck.connect(func(_damage: float) -> void: _storm_hits += 1)
	$Main/ZonesQuarter.inside_changed.connect(func(quarter: ZonesQuarterData) -> void:
		if quarter == null and _quarter_from < INF:
			_quarter_seconds += _run_clock - _quarter_from
		_quarter_from = _run_clock if quarter != null else INF)
	$Main/Pickups.focus_flower_collected.connect(func(amount: float) -> void: _flower_focus += amount)
	$Main/ZonesQuarter.tamer_struck.connect(func(_damage: float) -> void: _burns.x += 1)
	$Main/ZonesQuarter.monster_struck.connect(func(_who: int, _damage: float, _type: TypeData, _physical: bool) -> void: _burns.y += 1)
	$Main/Horde.enemies_defeated_by.connect(func(_sources: PackedInt32Array, _techniques: Array[TechniqueData], _kinds: Array[EnemyData], _corrupted: PackedByteArray, causes: PackedByteArray, _positions: PackedVector2Array) -> void:
		_burns.z += causes.count(Horde.KILL_OVER_TIME))
	$Main/Horde.chain_struck.connect(func(links: PackedVector2Array, _type: TypeData) -> void: _jumps += links.size() / 2)
	$Main/ZonesDraw.run_drawn.connect(func(drawn: ZonesConfig) -> void:
		if drawn.quarter != null:
			_log("QUARTO  %s %s: %s" % [drawn.quarter.display_name, drawn.quarter.side(), ", ".join(drawn.strongholds.filter(func(place: StrongholdData) -> bool: return drawn.quarter.has(place.center)).map(func(place: StrongholdData) -> String: return "%s (%d)" % [place.display_name, place.army]))])
		if _event_every > 0.0:
			for k: int in drawn.event_times.size():
				drawn.event_times[k] = _event_every * (k + 1)
		if _event_only >= 0:
			_same_event(drawn))
	_events.event_shown.connect(func(show: ZonesEvents.Show) -> void:
		if show != null and show.count / 50 > _event_count / 50:
			_log("evento: %d a terra, restano %.0f s" % [show.count, show.left])
		if show != null:
			_event_count = show.count)
	_watch_trials()
	_events.told.connect(func(what: String, more: String, _color: Color) -> void: _log("EVENTO  %s (%s) a %.0f s" % [what, more, _run_clock]))
	_events.event_finished.connect(func(event: ZonesEventData, won: bool) -> void:
		if event.kind == ZonesEventData.Kind.RARE:
			_log("CREATURA RARA  vita rimasta %.2f, vicina per %.0f s, livelli %s" % [_events._show.life, _rare_seconds, _monster_level.values()])
			_rare_seconds = 0.0
		elif event.kind == ZonesEventData.Kind.COLOSSUS:
			_log("COLOSSO  vita rimasta %.2f, vicino per %.0f s, restavano %.0f s, livelli %s" % [_events._show.life, _colossus_seconds, _events._show.left, _monster_level.values()])
			_colossus_seconds = 0.0
		_log("EVENTO  %s: %s, a terra %d, domatore al %d%%, eserciti %s" % [event.display_name, "riuscito" if won else "lasciato", _event_count, roundi(_hp_fraction * 100.0), _war._armies]))
	_obstacles.ground_changed.connect(func(index: int, ground: ZonesGroundData, _life: float) -> void: _log("OSTACOLO  %s: %s a %.0f s" % [_place(index).display_name, ground.display_name, _run_clock]))
	_obstacles.pair_struck.connect(func(_at: Vector2, _radius: float, _element: TypeData, _attack: AttackInfo) -> void: _log("OSTACOLO  reazione della coppia"))
	$Main/ZonesGuard.stronghold_emptied.connect(func(index: int) -> void: _log("%s svuotata: libera a %.0f s" % [_place(index).display_name, _run_clock]))
	_errands.finished.connect(func(errand: int) -> void:
		_errands_done += 1
		_last_errand = _run_clock
		_log("ATTIVITÀ %s finita a %.0f s, in %.0f s" % [_war.config.errands[errand].title(), _run_clock, _run_clock - _errand_from.get(errand, _run_clock)]))
	_passages.told.connect(func(what: String, more: String, _color: Color) -> void: _log("PASSAGGIO  %s %s, a %.0f s" % [what, more, _run_clock]))
	_errands.call_changed.connect(func(errand: int) -> void:
		if errand >= 0:
			_log("chiamata: %s a %.0f s" % [_war.config.errands[errand].title(), _run_clock]))
	$Main/Summons.told.connect(func(what: String, _more: String, _color: Color) -> void: _log("%s a %.0f s" % [what, _run_clock]))
	$Main/RunSystem.boss_requested.connect(func(elapsed: float) -> void:
		var setup: DuelSetup = $Main/DuelGate.snapshot()
		for arg: String in OS.get_cmdline_user_args():
			if arg.begins_with("--save-setup="):
				ResourceSaver.save(setup, arg.trim_prefix("--save-setup="))
		_log("AL BOSS a %.0f s: %s, Squilibrio già preso %d, vita x%.2f, danno x%.2f; squadra %s" % [elapsed, setup.boss.display_name, setup.boss_notches, setup.boss_life_multiplier, setup.boss_damage_multiplier,
				setup.fighters.map(func(who: DuelFighter) -> String: return "%s stadio %d potenza %.2f mosse %d" % [who.monster.name_at(who.stage - 1), who.stage, who.power_multiplier, who.moves.size()])]))
	if _sleepy:
		$Main/ZonesErrands.sleep_broken.emit()
	# Il boss che si fa vivo: quali mosse lo prendono.
	_time.shot_landed.connect(func(_slot: int, move: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
		if _visit.is_running():
			var at: ZonesVisit.Guest = _visit.best_target()
			_log("VISITA  %s: %s, Focus %.0f" % [move.display_name, "nessuno da colpire" if at == null else ("a segno" if ZonesGiant.reaches(move, origin, a, b, at.at, _visit._visit.width) else "fuori di %.1f (gittata %.1f)" % [a.distance_to(at.at), move.attack_range]), _focus]))
	_visit.monster_seized.connect(func(monster: int, at: Vector2, _lift: float) -> void: _log("VISITA  mostro %d %s" % [monster, "preso" if at.is_finite() else "libero"]))
	_giant.phase_changed.connect(func(phase: ZonesGiant.Phase) -> void:
		if _giant_from < 0.0 and phase in [ZonesGiant.Phase.DOZING, ZonesGiant.Phase.CALM]:
			_log("è uscito con %d tacche" % _giant.hits)
			_giant_from = _real
			if _giant_focus >= 0.0:
				_time.on_focus_granted(_giant_focus - _time.focus)
			_log("IL GIGANTE è uscito: %d mostri, domatore al %d%%" % [_field.size(), roundi(_hp_fraction * 100.0)])
		elif phase == ZonesGiant.Phase.FALLING:
			_log("IL GIGANTE cade dopo %.0f s di gioco: %d zampate, %d prese, domatore al %d%%, a terra %d mostri" % [_real - _giant_from, _slams, _caught, roundi(_hp_fraction * 100.0), _down.size()]))
	_giant.slammed.connect(func(_at: Vector2, hit_tamer: bool) -> void:
		_slams += 1
		_caught += 1 if hit_tamer else 0)
	_time.shot_landed.connect(func(_slot: int, move: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
		if _giant.is_fighting():
			_log("mossa %s: %s, zampa a %.1f da chi lancia e a %.1f dal punto" % [move.display_name,
					"a segno" if _giant.open_paw() != Vector2.INF and ZonesGiant.reaches(move, origin, a, b, _giant.open_paw(), _war.config.paw_radius) else ("non colpisce" if not move.strikes_at_launch() else ("zampa alzata" if _giant.open_paw() == Vector2.INF else "FUORI")),
					origin.distance_to(_giant._paw), a.distance_to(_giant._paw)]))
	_giant.blow_chosen.connect(func(blow: ZonesGiant.Blow, _from: Vector2, _to: Vector2, again: bool) -> void: _log("colpo: %s%s" % [ZonesGiant.Blow.keys()[blow], ", di fila" if again else ""]))
	_giant.enraged.connect(func() -> void: _log("SI ARRABBIA"))
	_giant.surfaced.connect(func(at: Vector2) -> void:
		_log("SBUCA IL GIGANTE a %s, %d roccaforti libere" % [at.round(), _war.freed_count()])
		_giant_from = _real)
	_giant.stagger_changed.connect(func(hits: int, maximum: int) -> void: _log("tacche %d/%d, focus %.0f" % [hits, maximum, _focus]))
	$Main/ZonesLair.choice_changed.connect(func(active: bool) -> void:
		if active:
			# Le scritte entrano dopo che si è guardata la soglia; col Seme testardo c'è anche la pagina del segno.
			var screen: ZonesLairScreen = $Main/ZonesLairScreen
			for page: int in 2:
				await _wait(PRIZE_SHOW_SECONDS)
				while screen.is_open() and not screen.is_ready_to_pick():
					await _wait(0.1)
				if screen.is_open():
					await _key(KEY_1))
	_moor_horde.band_lost.connect(func(_band: int, amount: int) -> void: _kills += amount)
	_moor_horde.trampled.connect(func(count: int, _center: Vector2) -> void: _trampled += count)
	_moor_horde.place_hit.connect(func(count: int) -> void: _place_hits += count)
	_tricks.tamer_struck.connect(func(damage: float) -> void: _place_hurt += damage)
	_tricks.echo_shown.connect(func(_from: Vector2, _to: Vector2, _color: Color) -> void: _echoes += 1)
	_tricks.crowd_called.connect(func(_index: int) -> void: _bells += 1)
	_tricks.gates_changed.connect(func(_index: int, _gates: PackedVector2Array) -> void: _dried += 1)
	_war.stronghold_entered.connect(_on_entered)
	_prizes.prize_taken.connect(func(index: int, prize: ZonesPrizeData) -> void: _log("premio %s di %s preso a %.0f s, livelli %s" % [prize.display_name, _place(index).display_name, _run_clock, _monster_level.values()]))
	# Anche il passaggio può chiedere quale mossa scordata riprendere.
	for asker: Node in [_prizes, _passages]:
		asker.connect(&"choice_changed", func(active: bool) -> void:
			_prize_open = active
			if active:
				_choose_prize())
	_relics.relics_offered.connect(func(offers: Array[RelicData], _place_name: String) -> void: _choose_relic(offers))
	_relics.relic_placed.connect(func(altar: int, relic: RelicData) -> void: _log("altare %d (%s), a %.0f s: %s" % [altar, _altars.altars()[altar].from, _run_clock, relic.display_name]))
	_relics.trade_offered.connect(func(owned: Array[RelicData]) -> void: _give_relic(owned))
	_war.stronghold_freed.connect(_on_freed)
	_moor_horde.elites_changed.connect(func(_ids: PackedInt32Array, positions: PackedVector2Array, _hps: PackedFloat32Array, _m: PackedFloat32Array, _s: PackedInt32Array, _t: PackedInt32Array, _d: PackedByteArray, _h: PackedFloat32Array, _k: PackedByteArray) -> void:
		_guardian_at = positions[0] if not positions.is_empty() else Vector2.INF)
	$Main/ZonesGuard.guardian_called.connect(func(_index: int) -> void: _called_at = _run_clock)
	$Main/ZonesGuard.guardian_fell.connect(func(index: int) -> void: _log("guardiano di %s: battuto in %.0f s" % [_place(index).display_name, _run_clock - _called_at]))
	_war.fugitives_left.connect(func(targets: PackedInt32Array, _each: int) -> void: _log("fuggiaschi: %d gruppi a %.0f s" % [targets.size(), _run_clock]))
	_war.fugitives_stopped.connect(func(target: int) -> void:
		_stopped += 1
		_log("fuggiaschi per %s: fermati a %.0f s" % [_place(target).display_name, _run_clock]))
	_war.alarm_raised.connect(func(target: int, _amount: int) -> void:
		_alarms += 1
		_log("fuggiaschi per %s: arrivati a %.0f s, ora %d" % [_place(target).display_name, _run_clock, _war.army(target)]))
	_war.column_departed.connect(func(target: int, size: int) -> void: _log("colonna di %d verso %s a %.0f s" % [size, _place(target).display_name, _run_clock]))


# La creatura che si segue (null = nessuna, o è già a terra).
func _followed() -> ZonesFirst.Track:
	if _first == null:
		return null
	var best: ZonesFirst.Track = null
	for k: int in _first.tracks().size():
		var one: ZonesFirst.Track = _first.tracks()[k]
		if not one.state in [ZonesFirst.State.WAITING, ZonesFirst.State.OUT] or (_first.chosen() >= 0 and k != _first.chosen()):
			continue
		if _wants_new and _first.chosen() < 0 and one.is_known:
			continue
		if best == null or _tamer_pos.distance_to(one.at) < _tamer_pos.distance_to(best.at):
			best = one
	return best


# Sulle impronte, poco più avanti di dove si è, con la telecamera che si gira verso di lei.
func _strolled(one: ZonesFirst.Track, delta: float) -> Vector2:
	_since_focus = 0.0
	if _run_clock < STROLL_STILL:
		return _tamer_pos
	var drawn: ZonesConfig = _first.config
	var k: int = _first.tracks().find(one)
	var ahead: Vector2 = CameraConfig.turn_ground(drawn.first_spots[k] - drawn.start, -_tamer._view_turn)
	($Main/CameraRig as CameraRig)._look_turn -= rad_to_deg(Vector2.UP.angle_to(ahead)) * minf(delta * STROLL_TURN, 1.0)
	var along: float = (_tamer_pos - drawn.start).dot(drawn.start.direction_to(drawn.first_spots[k]))
	return ZonesTracksView.road(maxf(along + 4.0, 5.0), drawn.start, drawn.first_spots[k], k, _first.solo)


# Accanto alla prima creatura si resta a piedi: chi porta non combatte.
func _fights_first() -> bool:
	var one: ZonesFirst.Track = _followed()
	return one != null and _tamer_pos.distance_to(one.at) < MOUNT_FROM


# Quanto ci si mette a trovarla, a batterla e a fare il patto.
func _watch_first() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--creature-life="):
			for kind: EnemyData in _moor_horde._firsts.values():
				kind.max_hp = arg.trim_prefix("--creature-life=").to_float()
	$Main/MonsterHealth.monster_knocked_out.connect(func(_monster: int) -> void: _first_downs += 1)
	_moor_horde.elites_changed.connect(func(_ids: PackedInt32Array, positions: PackedVector2Array, hps: PackedFloat32Array, maxes: PackedFloat32Array, _s: PackedInt32Array, _t: PackedInt32Array, _d: PackedByteArray, _h: PackedFloat32Array, _k: PackedByteArray) -> void:
		if _run_clock > _first_told + 10.0 and _first.chosen() >= 0 and _first.tracks()[_first.chosen()].state == ZonesFirst.State.OUT and not hps.is_empty():
			_first_told = _run_clock
			_log("prima creatura: vita %.0f/%.0f a %.0f unità, %s" % [hps[-1], maxes[-1], positions[-1].distance_to(_tamer_pos), _first.tracks()[_first.chosen()].kind.monster.name_at(0)]))
	_first.tracks_changed.connect(func(tracks: Array[ZonesFirst.Track], chosen: int) -> void:
		if chosen < 0:
			return
		var state: ZonesFirst.State = tracks[chosen].state
		var kind: EnemyData = tracks[chosen].kind
		if _first_met < 0.0:
			_first_met = _run_clock
			_log("tracce: %s; si segue %s" % [", ".join(tracks.map(func(one: ZonesFirst.Track) -> String: return one.kind.monster.name_at(0))), kind.monster.name_at(0)])
		if state == ZonesFirst.State.DOWN and _first_fell < 0.0:
			_first_fell = _run_clock
		elif state == ZonesFirst.State.TAKEN and not _first_taken:
			_first_taken = true
			_log("PRIMA CREATURA: %s, raggiunta a %.0f s, a terra in %.0f s, il mostro a terra %d volte, patto a %.0f s, domatore al %d%%" % [kind.monster.name_at(0), _first_met, _first_fell - _first_met, _first_downs, _run_clock, roundi(_hp_fraction * 100.0)])
			if _only_first:
				await _wait(FIRST_AFTER)  # il tempo di vederla arrivare
				get_tree().quit(0))


func _walk(delta: float, can_move: bool) -> void:
	_most_alive = maxi(_most_alive, _enemy_count)
	if _surface_at >= 0.0 and _run_clock > _surface_at:
		_surface_at = -1.0
		$Main/RunSystem.on_clock_skipped(3.0)
	if _giant_focus >= 0.0 and _giant.phase == ZonesGiant.Phase.HIDDEN and _run_clock > 1.0:
		_tap(KEY_F7)
	# Contro il gigante il Focus si tiene per la zampa piantata.
	if _visit.is_running():
		var target: ZonesVisit.Guest = _visit.best_target()
		_focus_every = 0.0 if target != null and target.at.distance_to(_tamer_pos) < VISIT_NEAR + 2.0 else 1000.0
	elif _visit_ran:
		_focus_every = _usual_focus
	if _visit.is_running() != _visit_ran:
		_visit_ran = _visit.is_running()
	if not _visit_ran:
		_usual_focus = _focus_every
	if _giant.is_fighting():
		_focus_every = 0.0 if _giant.is_open() else 1000.0
	_real += delta * _time.sim_speed
	if _gift_levels > 0:
		# Per misurare un evento come lo troverebbe chi gioca da qualche minuto.
		$Main/MonsterLevels.on_levels_shared(_gift_levels)
		_gift_levels = 0
	if not can_move:
		_release_moves()
		return
	if _war._inside >= 0:
		_alive_sum += _enemy_count * delta
		_alive_time += delta
	if _target < 0 or _war.is_free(_target):
		_target = _next()
	var goal: Vector2 = Vector2.ZERO
	if _target >= 0:
		var center: Vector2 = _place(_target).center
		var from: Vector2 = _tamer_pos - center
		var away: float = _place(_target).depth(_tamer_pos)
		goal = center
		if away <= 0.0 and _guardian_at != Vector2.INF:
			goal = _guardian_at + Vector2.from_angle((_tamer_pos - _guardian_at).angle() + CIRCLE_STEP) * GUARDIAN_CIRCLE
		elif away <= 0.0:
			goal = center + _place(_target).rim(from.angle() + CIRCLE_STEP) * CIRCLE_SHARE
			if _wants_obstacle(_target):
				goal = _place(_target).obstacle_at()
				goal += goal.direction_to(center) * 5.0
				if _obstacles.prompt() != "":
					_tap(KEY_E)
		elif away > MOUNT_FROM and _ride.mounted() < 0 and not _fights_first() and not (_stroll and _followed() != null):
			_mount_wait -= delta
			if _mount_wait <= 0.0:
				_mount_wait = MOUNT_EVERY
				_tap(_rider_key())
		var bell: ZonesTricks.Site = _tricks.site_of(StrongholdData.Landmark.TOWER)
		_bell_wait -= delta
		if bell != null and away <= 0.0 and bell.index == _target and bell.left <= 0.0 and _guardian_at == Vector2.INF:
			goal = bell.spot(0)
			if _tricks.can_ring() and _bell_wait <= 0.0:
				_bell_wait = 1.0
				_tap(KEY_E)
	# Prima la prima creatura: tutto il resto, e la sella, aspettano.
	var followed: ZonesFirst.Track = _followed()
	_errand = _wanted_errand() if _with_errands and _war._inside < 0 and followed == null else -1
	if _errand >= 0:
		goal = _errands.spots()[_errand]
		var far: float = _tamer_pos.distance_to(goal)
		if far < 20.0:
			if not _errand_from.has(_errand):
				_errand_from[_errand] = _run_clock
			if _war.config.errands[_errand].kind < ZonesErrandData.Kind.VEIN:
				goal = _guardian_at if _guardian_at != Vector2.INF else goal
				goal += Vector2.from_angle((_tamer_pos - goal).angle() + CIRCLE_STEP) * GUARDIAN_CIRCLE
			elif _war.config.errands[_errand].passage != null:
				if far < _war.config.passage_reach and _passages.can_send(_errand):
					_tap(KEY_E)
			else:
				goal += Vector2.from_angle((_tamer_pos - goal).angle() + CIRCLE_STEP) * 3.5
		elif far > MOUNT_FROM and _ride.mounted() < 0:
			_mount_wait -= delta
			if _mount_wait <= 0.0:
				_mount_wait = MOUNT_EVERY
				_tap(_rider_key())
	var chased: ZonesWar.March = _chased()
	if _war._inside < 0 and chased != null and followed == null:
		# Va dove saranno quando li raggiunge.
		goal = chased.center
		if not chased.waiting:
			var ahead: float = minf(_tamer_pos.distance_to(chased.center) / _war.config.gallop_speed, 6.0)
			goal += chased.center.direction_to(_place(chased.place).center) * _war.config.flee_speed * ahead
		if _ride.mounted() < 0:
			_mount_wait -= delta
			if _mount_wait <= 0.0:
				_mount_wait = MOUNT_EVERY
				_tap(_rider_key())
	var prize: int = _wanted_prize()
	if _skip_to > _run_clock and _war.freed_count() == _war.config.strongholds.size() and prize < 0 and _pact_target() < 0 and _errand < 0:
		_log("l'orologio salta a %.0f s" % _skip_to)
		$Main/RunSystem._elapsed = _skip_to
		_skip_to = -1.0
	if _war._inside < 0 and prize >= 0:
		goal = _prizes.spot(prize)
		_prize_wait -= delta
		if _prizes._prompt == prize and _prize_wait <= 0.0:
			_prize_wait = 1.0
			_prize_tries[prize] = _prize_tries.get(prize, 0) + 1
			_tap(KEY_E)
	elif _war._inside < 0 and _wanted_altar() >= 0:
		var altar: int = _wanted_altar()
		goal = _altars.altars()[altar].at
		_prize_wait -= delta
		if _altars._prompt == altar and _prize_wait <= 0.0:
			_prize_wait = 1.0
			_altar_tries[altar] = _altar_tries.get(altar, 0) + 1
			_tap(KEY_E)
	elif _war._inside < 0 and chased == null and _war.freed_count() >= _lair_after and _errand < 0:
		goal = _war.config.lair
		_lair_wait -= delta
		if $Main/ZonesLair._prompt and _lair_wait <= 0.0:
			_lair_wait = 1.0
			_tap(KEY_E)
	if _with_events and _events.current() != null and followed == null:
		goal = _event_goal(goal, delta)
	if _giant.is_fighting():
		# Gli gira attorno; esce dall'area, e non torna sotto la zampa.
		var spot: Vector2 = _giant.spot()
		goal = spot + Vector2.from_angle((_tamer_pos - spot).angle() + CIRCLE_STEP) * GIANT_CIRCLE
		if _giant.phase == ZonesGiant.Phase.WARNING:
			goal = _giant_escape()
		elif _giant.is_open():
			goal = _tamer_pos
	if followed != null:
		goal = followed.at
		var gap: float = _tamer_pos.distance_to(goal)
		if gap < 20.0:
			goal += Vector2.from_angle((_tamer_pos - goal).angle() + CIRCLE_STEP) * (FIRST_CIRCLE if $Main/Squad.monsters[0].base_attack_kind == MonsterData.BaseAttack.GROUND_SLAM else GUARDIAN_CIRCLE)
		elif _stroll:
			goal = _strolled(followed, delta)
		elif gap > MOUNT_FROM and _ride.mounted() < 0:
			_mount_wait -= delta
			if _mount_wait <= 0.0:
				_mount_wait = MOUNT_EVERY
				_tap(_rider_key())
	if _pact_target() >= 0:
		goal = _defeated_bodies[_pact_target()]
	var fallen: Array = _fallen_in_field()
	if not fallen.is_empty() and fallen[0] < _positions.size():
		goal = _positions[fallen[0]]
	goal = _clear_way(goal)
	var way: Vector2 = CameraConfig.turn_ground(goal - _tamer_pos, -_tamer._view_turn)
	# In diagonale solo se serve davvero: così si va dritti e lo slancio cresce.
	var most: float = maxf(absf(way.x), absf(way.y))
	_hold_key(KEY_D, way.x > maxf(0.3, most * 0.4))
	_hold_key(KEY_A, way.x < -maxf(0.3, most * 0.4))
	_hold_key(KEY_S, way.y > maxf(0.3, most * 0.4))
	_hold_key(KEY_W, way.y < -maxf(0.3, most * 0.4))


# Dove puntare davvero per arrivare lì (nella brughiera non c'è niente che ferma).
func _clear_way(goal: Vector2) -> Vector2:
	return goal


# Dove andare per l'evento: al raduno ci gira dentro, dal guardiano a caccia attorno, nella
# carica avanti e indietro nel campo.
func _event_goal(usual: Vector2, delta: float) -> Vector2:
	var show: ZonesEvents.Show = _events.current()
	if show.event.kind == ZonesEventData.Kind.HUNT:
		if show.phase != ZonesEvents.Phase.RUNNING or _guardian_at == Vector2.INF or _tamer_pos.distance_to(_guardian_at) > 25.0:
			return usual
		return _guardian_at + Vector2.from_angle((_tamer_pos - _guardian_at).angle() + CIRCLE_STEP) * GUARDIAN_CIRCLE
	if show.event.kind == ZonesEventData.Kind.CHARGE and show.phase == ZonesEvents.Phase.RUNNING:
		return show.at + Vector2.from_angle(show.left * 0.9) * (12.0 + 14.0 * absf(sin(show.left * 0.7)))
	match show.event.kind:
		ZonesEventData.Kind.VISIT:
			return _visit_goal()
		ZonesEventData.Kind.WISPS:
			return _wisps_goal(delta)
		ZonesEventData.Kind.STAR:
			if show.phase == ZonesEvents.Phase.RUNNING:
				# Ci gira dentro perché gli corrano dietro, poi esce.
				var round_it: float = (_tamer_pos - show.at).angle()
				return show.at + Vector2.from_angle(round_it) * 30.0 if show.left < STAR_LEAVES else show.at + Vector2.from_angle(round_it + CIRCLE_STEP) * 6.0
		ZonesEventData.Kind.CHALLENGE:
			if show.phase == ZonesEvents.Phase.RUNNING:
				return show.at + Vector2.from_angle((_tamer_pos - show.at).angle() + CIRCLE_STEP) * 2.5
		ZonesEventData.Kind.LAST_NIGHT:
			if show.phase == ZonesEvents.Phase.RUNNING:
				return _haunt_goal(show)
		ZonesEventData.Kind.AWAKENING:
			# Dentro al luogo, girando: gli corrono dietro.
			return show.at + Vector2.from_angle((_tamer_pos - show.at).angle() + CIRCLE_STEP) * AWAKE_CIRCLE if _tamer_pos.distance_to(show.at) < 30.0 else show.at
		ZonesEventData.Kind.MOON:
			return usual
		ZonesEventData.Kind.FOG:
			if show.count > 0:
				return usual
			if show.phase == ZonesEvents.Phase.CALLING and _tamer_pos.distance_to(show.at) < FOG_WAIT:
				return _tamer_pos
		ZonesEventData.Kind.MUSTER:
			if show.fighting:
				return usual
			if show.phase == ZonesEvents.Phase.CALLING and _tamer_pos.distance_to(show.at) < FOG_WAIT:
				return _tamer_pos
		ZonesEventData.Kind.WAR:
			# Aiuta la seconda: va alle spalle della prima. Poi ci gira in mezzo.
			var from: Vector2 = show.at.direction_to(_config_of(show).center)
			if show.phase == ZonesEvents.Phase.CALLING or show.fighting:
				if show.fighting:
					return show.at + from.rotated(0.5 * sin(show.left)) * (WAR_BEHIND if show.picked < 0 else 9.0)
				if _tamer_pos.distance_to(show.at) < WAR_WAIT:
					return show.at + from * WAR_WAIT
			elif _tamer_pos.distance_to(show.at) < 14.0:
				return show.at + Vector2.from_angle((_tamer_pos - show.at).angle() + CIRCLE_STEP) * GUARDIAN_CIRCLE
		ZonesEventData.Kind.ASSAULT:
			# Resta dov'è, girando in tondo.
			return usual if show.phase == ZonesEvents.Phase.CALLING else show.at + Vector2.from_angle((_tamer_pos - show.at).angle() + CIRCLE_STEP) * GUARDIAN_CIRCLE
		ZonesEventData.Kind.RARE:
			return _rare_goal(show, delta)
		ZonesEventData.Kind.THIEVES:
			if show.phase == ZonesEvents.Phase.CALLING:
				return usual
			if not show.robbed:
				return _tamer_pos
	if show.event.kind == ZonesEventData.Kind.COLOSSUS and _tamer_pos.distance_to(show.at) < 20.0 and show.phase == ZonesEvents.Phase.RUNNING:
		_colossus_seconds += delta * _sim_speed
	_deal_wait -= delta
	if _events._prompt and _deal_wait <= 0.0:
		_deal_wait = 1.0
		_tap(KEY_E)
	if _tamer_pos.distance_to(show.at) > MOUNT_FROM and _ride.mounted() < 0:
		_mount_wait -= delta
		if _mount_wait <= 0.0:
			_mount_wait = MOUNT_EVERY
			_tap(_rider_key())
	if show.event.kind in [ZonesEventData.Kind.RALLY, ZonesEventData.Kind.GUSHER, ZonesEventData.Kind.STORM, ZonesEventData.Kind.COLOSSUS] and _tamer_pos.distance_to(show.at) < 14.0:
		return show.at + Vector2.from_angle((_tamer_pos - show.at).angle() + CIRCLE_STEP) * GUARDIAN_CIRCLE
	return show.at


# La notte scorsa: gira attorno al più vicino dei suoi.
func _haunt_goal(show: ZonesEvents.Show) -> Vector2:
	var near: Vector2 = show.at
	var far: float = INF
	for i: int in _moor_horde._count:
		if _moor_horde._ghosts.has(_moor_horde._elite_id[i]) and _moor_horde._hp[i] > 0.0 and _moor_horde._pos[i].distance_to(_tamer_pos) < far:
			far = _moor_horde._pos[i].distance_to(_tamer_pos)
			near = _moor_horde._pos[i]
	return near + Vector2.from_angle((_tamer_pos - near).angle() + CIRCLE_STEP) * GUARDIAN_CIRCLE


# Il boss che si fa vivo: va verso chi può colpire, a portata di mosse; fuori dai cerchi; e fra le maschere gira in tondo.
func _visit_goal() -> Vector2:
	var target: ZonesVisit.Guest = _visit.best_target()
	for guest: ZonesVisit.Guest in _visit.guests():
		if guest.state == ZonesVisit.State.WARNING and guest.at.distance_to(_tamer_pos) < _visit._visit.radius + 1.5:
			return guest.at + (_tamer_pos - guest.at).normalized() * 12.0 if _tamer_pos != guest.at else _tamer_pos + Vector2(12.0, 0.0)
	if target == null or target.at.distance_to(_tamer_pos) < VISIT_NEAR:
		return _tamer_pos + Vector2.from_angle(_run_clock * 1.5) * 4.0
	return target.at


# I fuochi fatui: in sella, di luce in luce; in fondo prende quella che ha davanti.
func _wisps_goal(delta: float) -> Vector2:
	_mount_wait -= delta
	var arrived: bool = _wisps.state() == ZonesWisps.State.ARRIVED
	if _ride.mounted() < 0 and not arrived and _mount_wait <= 0.0:
		_mount_wait = MOUNT_EVERY
		_tap(_rider_key())
	_deal_wait -= delta
	if arrived and _wisps._near != null and _deal_wait <= 0.0:
		_deal_wait = 1.0
		_tap(KEY_E)
	return _wisps.next_step() if _wisps.state() != ZonesWisps.State.NONE else _tamer_pos


# Chi viene senza prezzo: solo le sue mosse.
func _take_gift(_id: int, kind: EnemyData, offer: PactOfferData) -> void:
	_busy = true
	await _wait(PACT_SHOW_SECONDS)
	if _pact_screen.shown_page() == "mostri":
		await _key(KEY_1)
		await _wait(STEP_SECONDS)
	if _pact_screen.shown_page() == "mosse":
		var moves: String = await _choose_recruit_moves(_monster_count())
		_log("FUOCHI  viene %s, livello %d (%s)" % [kind.monster.name_at(0), roundi(offer.amount), moves])
	_busy = false


# Che squadra si è trovata la sfida, e quanto ci si mette: per misurarla.
func _watch_trials() -> void:
	var dare: ZonesChallenge = $Main/ZonesChallenge
	var began: Array[float] = [0.0]
	dare.champion_measured.connect(func(life: float) -> void:
		began[0] = _run_clock
		_log("SFIDA   %s, livello %d, contro %.0f di vita" % [dare.name_of_fighter(), $Main/MonsterLevels.level_of(dare._fighter), life]))
	dare.challenge_ended.connect(func(won: bool, why: String) -> void: _log("SFIDA   %s in %.1f s, allo sfidante resta %d%% (%s)" % ["vinta" if won else "persa", _run_clock - began[0], roundi(dare._share * 100.0), why]))
	($Main/ZonesStar as ZonesStar).star_landed.connect(func(count: int) -> void: _log("STELLA  %d sotto" % count))
	var told: Array[int] = [0]
	($Main/ZonesStar as ZonesStar).progressed.connect(func(count: int, left: float) -> void:
		if roundi(left / 3.0) != told[0]:
			told[0] = roundi(left / 3.0)
			_log("STELLA  fra %.0f s: %d sotto, %d nel gruppo, il domatore a %.0f" % [left, count, _moor_horde.band_alive(_war._host.band) if _war._host != null else 0, _tamer_pos.distance_to(_events.current().at)]))
	var haunt: ZonesHaunt = $Main/ZonesHaunt
	var down: Array[int] = [0]
	haunt.ghost_wanted.connect(func(n: int, _at: Vector2, life: float, share: float) -> void: _log("NOTTE   %s, vita x%.1f, al %d%%" % [haunt._kinds[n].monster.name_at(LastNight.read().members[n].stage), life, roundi(share * 100.0)]))
	haunt.progressed.connect(func(fallen: int, total: int) -> void:
		if fallen != down[0]:
			down[0] = fallen
			_log("NOTTE   %d a terra su %d, restano %.0f s, domatore al %d%%" % [fallen, total, _events._show.left, roundi(_hp_fraction * 100.0)]))
	haunt.haunt_ended.connect(func(_won: bool, _waiting: int) -> void:
		if not _last_night.is_empty() and _event_only == ZonesEventData.Kind.LAST_NIGHT:
			LastNightSandbox.lose.call_deferred(_last_night, "alla Fonte calda"))
	_wisps.trail_ended.connect(func(won: bool) -> void: _log("FUOCHI  %s, %d luci su %d, in sella %s" % ["presa" if won else "persi", _wisps._reached, roundi(_events.config.wisp_length / _events.config.wisp_step), _ride.mounted() >= 0]))
	_wisps.gift_offered.connect(_take_gift)
	_wisps.trail_entered.connect(func() -> void: _log("FUOCHI  comincia"))
	_wisps.sound_wanted.connect(func(sound: SoundData) -> void:
		if sound == _wisps.found_sound:
			_log("FUOCHI  in fondo"))


# La prima delle due che si fanno la guerra.
func _config_of(show: ZonesEvents.Show) -> StrongholdData:
	return _events.config.strongholds[show.rivals.x]


# La creatura rara: aspetta in sella dove passa, girandoci attorno per tenere lo slancio, e quando
# arriva le corre accanto.
func _rare_goal(show: ZonesEvents.Show, delta: float) -> Vector2:
	if _ride.mounted() < 0:
		_mount_wait -= delta
		if _mount_wait <= 0.0:
			_mount_wait = MOUNT_EVERY
			_tap(_rider_key())
	if show.phase == ZonesEvents.Phase.CALLING:
		_rare_meet = show.at
	var far: float = _tamer_pos.distance_to(show.at)
	if show.phase == ZonesEvents.Phase.RUNNING and far < RARE_BESIDE:
		_rare_seconds += delta * _sim_speed
	if show.phase == ZonesEvents.Phase.RUNNING and far < RARE_CHASE:
		# Va dove sarà quando la raggiunge; accanto, le resta poco davanti.
		return show.at + show.from.direction_to(show.to) * clampf(far, RARE_BESIDE * 0.6, RARE_LEAD)
	if _tamer_pos.distance_to(_rare_meet) > 12.0:
		return _rare_meet
	return _rare_meet + Vector2.from_angle((_tamer_pos - _rare_meet).angle() + CIRCLE_STEP) * GUARDIAN_CIRCLE


# Con --event-only=N: sempre lo stesso evento, per misurarlo; chi vuole un cimelio ne ha due.
func _same_event(drawn: ZonesConfig) -> void:
	var one: ZonesEventData = drawn.events.filter(func(event: ZonesEventData) -> bool: return event.kind == _event_only)[0]
	var same: Array[ZonesEventData] = []
	for act: int in drawn.event_times.size():
		var copy: ZonesEventData = one.duplicate()
		copy.act = act
		same.append(copy)
	drawn.events = same
	if _event_only == ZonesEventData.Kind.VISIT:
		drawn.visit_window = Vector2(drawn.event_times[0], 1200.0)
		drawn.visit_apart = 0.0
		drawn.event_times = PackedFloat32Array([INF, INF, INF])
	if _event_only == ZonesEventData.Kind.COLOSSUS:
		# Una libera subito, la più vicina: se no non esce.
		_war._free.call_deferred(0)
	if _event_only in [ZonesEventData.Kind.TRADER, ZonesEventData.Kind.THIEVES]:
		for n: int in 2:
			_relics.take.call_deferred(drawn.relics[n])


func _place(index: int) -> StrongholdData:
	return _war.config.strongholds[index]


func _next() -> int:
	var best: int = -1
	for k: int in _war.config.strongholds.size():
		if not _war.is_free(k) and (best < 0 or _tamer_pos.distance_to(_place(k).center) < _tamer_pos.distance_to(_place(best).center)):
			best = k
	return best


# Con --obstacles: c'è ancora, e la squadra lo sa rompere.
func _wants_obstacle(k: int) -> bool:
	return _with_obstacles and _place(k).obstacle != null and _obstacles.state_of(k) == ZonesObstacles.State.STANDING and _obstacles.keys_of(k) > 0


# L'attività dove andare: la più vicina, se è più vicina della prossima roccaforte (-1 = nessuna).
func _wanted_errand() -> int:
	if _errand >= 0 and _is_worth(_errand):
		return _errand
	var best: int = -1
	var spots: PackedVector2Array = _errands.spots()
	var limit: float = INF if _next() < 0 or _errand_only >= 0 else _tamer_pos.distance_to(_place(_next()).center) * 0.75
	for k: int in spots.size():
		if _is_worth(k) and _tamer_pos.distance_to(spots[k]) < minf(limit, INF if best < 0 else _tamer_pos.distance_to(spots[best])):
			best = k
	return best


# Da fare; e se è un passaggio, solo se adesso c'è chi ci va.
func _is_worth(errand: int) -> bool:
	if _errand_only >= 0 and _war.config.errands[errand].kind != _errand_only:
		return false
	# Una pietra vuole una mossa sua, e senza nemici attorno il bot non apre il Focus: dopo un po' lascia perdere.
	if _errand_only < 0 and _errand_from.has(errand) and _run_clock - _errand_from[errand] > ERRAND_PATIENCE:
		return false
	return not _errands.is_done(errand) and (_war.config.errands[errand].passage == null or _passages.can_send(errand))


# Quante volte si è provato a prendere ogni premio: se non serve a nessuno si lascia lì.
const PRIZE_TRIES: int = 4
var _prize_tries: Dictionary[int, int] = {}


# Il premio acceso da andare a prendere (-1 = nessuno).
func _wanted_prize() -> int:
	for k: int in _war.config.strongholds.size():
		if _prizes.state_of(k) == ZonesPrizes.State.LIT and _tamer_pos.distance_to(_prizes.spot(k)) < PRIZE_FAR:
			if _prize_tries.get(k, 0) >= PRIZE_TRIES:
				continue
			if _place(k).prize.kind != ZonesPrizeData.Kind.CURE or _prizes._tamer_hurt or _prizes._hurt.values().has(true):
				return k
	return -1


# L'altare che aspetta, il più vicino (-1 = nessuno). Se nessun cimelio serve si lascia lì.
var _altar_tries: Dictionary[int, int] = {}


func _wanted_altar() -> int:
	var best: int = -1
	for k: int in _altars.altars().size():
		var altar: ZonesAltars.Altar = _altars.altars()[k]
		if altar.state != ZonesAltars.State.WAITING or _altar_tries.get(k, 0) >= PRIZE_TRIES or _altars._over:
			continue
		if best < 0 or _tamer_pos.distance_to(altar.at) < _tamer_pos.distance_to(_altars.altars()[best].at):
			best = k
	return best


# Il primo dei tre: basta che la partita vada avanti con cimeli diversi.
func _choose_relic(offers: Array[RelicData]) -> void:
	_log("cimeli offerti a %.0f s: %s" % [_run_clock, ", ".join(offers.map(func(one: RelicData) -> String: return one.display_name))])
	while not _relics.offers().is_empty():
		await _wait(PRIZE_SHOW_SECONDS)
		if _relic_screen.is_open():
			await _key(KEY_1)


# Al viandante si dà il primo.
func _give_relic(owned: Array[RelicData]) -> void:
	_log("al viandante: %s" % owned[0].display_name)
	while _relic_screen.is_giving():
		await _wait(PRIZE_SHOW_SECONDS)
		if _relic_screen.is_giving():
			await _key(KEY_1)


# La scelta: il primo che si può, e la prima mossa.
func _choose_prize() -> void:
	while _prize_open:
		await _wait(PRIZE_SHOW_SECONDS)
		if _prize_screen.page() == ZonesPrizeScreen.Page.CLOSED:
			continue
		for k: int in _prize_screen.choice_count():
			if _prize_screen.can_pick(k):
				await _key(KEY_1 + k)
				break


# Il gruppo di fuggiaschi più vicino (null = nessuno).
func _chased() -> ZonesWar.March:
	var best: ZonesWar.March = null
	for march: ZonesWar.March in _war.marches():
		if march.kind == ZonesWar.Kind.FUGITIVES and (best == null or _tamer_pos.distance_to(march.center) < _tamer_pos.distance_to(best.center)):
			best = march
	return best


func _on_entered(index: int) -> void:
	if not _entered_at.has(index):
		_entered_at[index] = _run_clock
		_army_at[index] = _war.army(index)
		_kills_at[index] = _kills
		if _break >= 0:
			_obstacles.debug_break(index, _break)
		_log("dentro %s a %.0f s: %d" % [_place(index).display_name, _run_clock, _war.army(index)])


func _on_freed(index: int) -> void:
	var seconds: float = maxf(_run_clock - _entered_at.get(index, _run_clock), 0.1)
	var beaten: int = _kills - int(_kills_at.get(index, _kills))
	_lines.append("%s: libera a %.0f s, in %.0f s, %d battuti (%.1f al secondo), livelli %s" % [_place(index).display_name, _run_clock, seconds, beaten, beaten / seconds, _monster_level.values()])
	_log(_lines[-1])
	if _war.freed_count() >= _freed_goal:
		get_tree().quit()


func _report() -> void:
	super()
	for line: String in _lines:
		_log("ROCCAFORTE  " + line)
	_log("BRUGHIERA  battuti %d in %.0f s, travolti %d, al massimo %d vivi, in media %.0f dentro le roccaforti, fuggiaschi fermati %d e arrivati %d, eserciti %s" % [
		_kills, _run_clock, _trampled, _most_alive, _alive_sum / maxf(_alive_time, 0.1), _stopped, _alarms, _war._armies])
	_log("TEMPORALE  sotto %.0f s, fulmini %d, sul domatore %d" % [_storm_under + (_run_clock - _storm_from if _storm_from < INF else 0.0), _storm_bolts, _storm_hits])
	_log("QUARTO  dentro %.0f s; Focus dai fiori %.0f; scottature: domatore %d, mostri %d; caduti nel tempo %d; salti del Fulmine %d" % [_quarter_seconds + (_run_clock - _quarter_from if _quarter_from < INF else 0.0), _flower_focus, _burns.x, _burns.y, _burns.z, _jumps])
	_log("ATTIVITÀ  finite %d, l'ultima a %.0f s; boss con vita x%.2f, attacco speciale diviso %.2f; creature del branco %d" % [_errands_done, _last_errand, $Main/DuelGate.snapshot().boss_life_multiplier, $Main/DuelGate.snapshot().special_ease, $Main/Summons.fighting()])
	_log("INTERFACCIA  avvisi insieme al massimo %d, in fila al massimo %d, zone che si toccano %d volte %s" % [_most_notices, _most_waiting, _hud_clashes, _clashed if _hud_clashes > 0 else ""])
	_log("LUOGHI  nemici colpiti %d, danno al domatore %.0f, echi del Cerchio %d, campane %d, pozze chiuse %d" % [_place_hits, _place_hurt, _echoes, _bells, _dried])
	for line: String in _bard_watch.told():
		_log(line)


# Il punto più vicino fuori dall'area che sta per colpire, senza uscire dalla battaglia.
func _giant_escape() -> Vector2:
	if not _giant.threatens(_tamer_pos):
		return _tamer_pos
	for far: int in range(1, 24):
		for n: int in 24:
			var at: Vector2 = _tamer_pos + Vector2.from_angle(TAU * n / 24.0) * far * 0.75
			if at.distance_to(_giant._home) < _war.config.lair_radius - 1.5 and not _giant.threatens(at) \
					and not _giant.threatens(_tamer_pos.move_toward(at, far * 0.75 + PAW_KEEP * 0.5)):
				return at
	return _giant._home


# Con la zampa piantata si mira a lei; prima ci si tiene pronti.
func _aim_screen_point(slot: int) -> Vector2:
	var paw: Vector2 = _giant.open_paw()
	if _visit.best_target() != null:
		paw = _visit.best_target().at
	if paw == Vector2.INF:
		if _war._inside >= 0 and _wants_obstacle(_war._inside) and _tamer_pos.distance_to(_place(_war._inside).obstacle_at()) < 12.0:
			_aim_note = "sull'ostacolo"
			return get_viewport().get_camera_3d().unproject_position(TerrainData.ground(_tamer.terrain, _place(_war._inside).obstacle_at())).clamp(AIM_SCREEN_MIN, AIM_SCREEN_MAX)
		if _errand >= 0 and _war.config.errands[_errand].kind in [ZonesErrandData.Kind.VEIN, ZonesErrandData.Kind.STONE] and _tamer_pos.distance_to(_errands.spots()[_errand]) < 12.0:
			_aim_note = "sull'attività"
			return get_viewport().get_camera_3d().unproject_position(TerrainData.ground(_tamer.terrain, _errands.spots()[_errand])).clamp(AIM_SCREEN_MIN, AIM_SCREEN_MAX)
		return super(slot)
	_aim_note = "sulla zampa"
	var on_screen: Vector2 = get_viewport().get_camera_3d().unproject_position(TerrainData.ground(_tamer.terrain, paw))
	return on_screen.clamp(AIM_SCREEN_MIN, AIM_SCREEN_MAX)


# Le zone dello schermo: quanto è lunga la fila degli avvisi, e se due zone si toccano.
func _watch_hud() -> void:
	var notices: HudNotices = _hud.piece(HudMessage.Zone.NOTICE)
	if notices.waiting() > _most_waiting:
		_most_waiting = notices.waiting()
		if _most_waiting > LONG_QUEUE:
			_log("INTERFACCIA  in fila %d avvisi: %s" % [_most_waiting, " | ".join(notices.waiting_titles())])
	_most_notices = maxi(_most_notices, notices.shown().size())
	# Solo mentre si gioca: nel Focus, nella raffica e nelle scelte questi pezzi non si vedono.
	if _hud._play.modulate.a < 1.0 or _hud._board.modulate.a < 1.0:
		return
	var center: HudCenter = _hud.piece(HudMessage.Zone.CENTER)
	var radar: MinimapConfig = (_hud.get_parent().get_node(^"Minimap") as Minimap).config
	var wide: float = get_viewport().get_visible_rect().size.x
	var rects: Dictionary[String, Rect2] = {
		"luogo": center.plate_frame(), "righe": center.rows_frame(), "pericolo": _hud.alert().frame(), "avvisi": notices.frame(),
		"tasto": _hud.piece(HudMessage.Zone.PROMPT).frame(), "ciò che dura": _hud.piece(HudMessage.Zone.CONDITION).frame(),
		"All-Out": _hud.all_out_bar().frame(), "domatore": _hud.tamer_medal().shown()["rect"], "squadra": _hud._strip.frame(),
		"orologio": _hud.clock_frame(), "riserva": (_hud.get_parent().get_node(^"ReserveStrip") as ReserveStrip).shown()["rect"],
		"radar": Rect2(wide - radar.margin.x - radar.diameter, radar.margin.y, radar.diameter, radar.diameter + 32.0)}
	var names: Array[String] = rects.keys()
	var touching: Array[String] = []
	for a: int in names.size():
		for b: int in range(a + 1, names.size()):
			var pair: String = "%s e %s" % [names[a], names[b]]
			# Le righe stanno attaccate al luogo, la riserva dentro la macchia del domatore: sono un pezzo solo.
			if pair in ONE_PIECE or not rects[names[a]].has_area() or not rects[names[b]].has_area() or not rects[names[a]].intersects(rects[names[b]]):
				continue
			# Un cartello appena cambiato: chi gli sta attorno si sposta al fotogramma dopo.
			touching.append(pair)
			if pair not in _touching:
				continue
			_hud_clashes += 1
			if not _clashed.has(pair):
				_log("INTERFACCIA  si toccano %s: %s %s (%s)" % [pair, rects[names[a]], rects[names[b]], center.shown().title if center.shown() != null else "niente al centro"])
			_clashed[pair] = _clashed.get(pair, 0) + 1
	_touching = touching


# Il tasto di chi lo porta: il primo, o con --riders uno a turno.
func _rider_key() -> Key:
	if _all_ride:
		_rider = (_rider + 1) % maxi(_field.size(), 1)
	return KEY_1 + maxi(_rider, 0) as Key


# Mai a gioco fermo o mentre il bot sta scegliendo qualcosa: lì lo stesso tasto prende una carta, o torna indietro.
func _change_rider() -> void:
	if _ride._busy or _busy or _ride._sim_speed <= 0.0:
		return
	_rode = _rode + get_process_delta_time() if _ride.mounted() >= 0 else 0.0
	if _rode > RIDER_SECONDS:
		_rode = 0.0
		_tap(_rider_key())


# Quanto è durato davvero ogni fotogramma (solo i conti: senza schermo non si disegna).
func _watch_frame() -> void:
	var now: int = Time.get_ticks_usec()
	var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	if _frame_from > 0:
		var took: float = (now - _frame_from) / 1000.0
		_frame_times.append(took)
		if took > SLOW_FRAME_MS:
			print("SCATTO  %.1f ms a %.1f s: nemici %d, nodi %+d (%d)" % [took, _run_clock, _enemy_count, nodes - _frame_nodes, nodes])
		if _frame_times.size() % 3000 == 0:
			var sorted: PackedFloat32Array = _frame_times.duplicate()
			sorted.sort()
			print("FOTOGRAMMI  %d: metà sotto %.1f ms, 99 su 100 sotto %.1f, il peggiore %.1f" % [sorted.size(), sorted[sorted.size() / 2], sorted[sorted.size() * 99 / 100], sorted[-1]])
	_frame_from = now
	_frame_nodes = nodes
