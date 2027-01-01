extends Node3D
## Prova dei mostri con lo scheletro nel duello vero (docs/PIANO_SCHELETRI.md, passi SK2 e SK3):
## i tre stadi di una linea insieme, davanti al boss (--line=furetto|talpa|tartaruga|tasso|medusa|colibri|lumaca|lemure; senza, il furetto). Controlla che ogni momento abbia il suo
## movimento, che il colpo arrivi quando arrivava col disegno intero, che restino a terra coi KO,
## che gli umori (stanco, paura, pronto, gioia, sussulto) muovano le ossa e non tutta la figura,
## che il cambio di stadio e l'interruttore (F6) cambino corpo.
## Opzioni dopo "--": --quit-at-end (codice 1 se qualcosa non va);
## --film=<cartella> niente controlli: fotografa ogni momento (vuole lo schermo e --fixed-fps 60), con --who=0..2 di uno solo;
## --tour niente controlli: li fa vedere uno dopo l'altro, da registrare con --write-movie
## (--who=0..2 uno solo, 3 = tutti insieme; con --moods solo gli umori, da vicino); --boss=<nome>.

const DUEL_SCENE: PackedScene = preload("res://scenes/boss_duel.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_famiglie.tres")
## Le linee con le ossa: i dati del mostro e come si chiamano i file degli scheletri.
const LINES: Dictionary = {
	"furetto": [preload("res://data/monsters/furetto_mascherato.tres"), "furetto"],
	"talpa": [preload("res://data/monsters/talpa_geode.tres"), "talpa_geode"],
	"tartaruga": [preload("res://data/monsters/tartaruga_cyborg.tres"), "tartaruga"],
	"tasso": [preload("res://data/monsters/tasso_occhi.tres"), "tasso"],
	"medusa": [preload("res://data/monsters/medusa_ciclope.tres"), "medusa_ciclope"],
	"colibri": [preload("res://data/monsters/colibri_vortice.tres"), "colibri_vortice"],
	"lumaca": [preload("res://data/monsters/lumaca_felce.tres"), "lumaca_felce"],
	"lemure": [preload("res://data/monsters/lemure.tres"), "lemure"],
	"falena": [preload("res://data/monsters/falena.tres"), "falena"],
	"scarabeo": [preload("res://data/monsters/scarabeo.tres"), "scarabeo"],
	"barracuda": [preload("res://data/monsters/barracuda.tres"), "barracuda"],
	"sfinge": [preload("res://data/monsters/sfinge.tres"), "sfinge"],
	"squalo": [preload("res://data/monsters/squalo.tres"), "squalo"],
	"lombrico": [preload("res://data/monsters/lombrico.tres"), "lombrico"],
	"coniglio": [preload("res://data/monsters/coniglio.tres"), "coniglio"],
	"leone": [preload("res://data/monsters/leone.tres"), "leone"],
	"agnello": [preload("res://data/monsters/agnello.tres"), "agnello"],
	"scorpione": [preload("res://data/monsters/scorpione.tres"), "scorpione"],
	"pipistrello": [preload("res://data/monsters/pipistrello.tres"), "pipistrello"],
	"axolotl": [preload("res://data/monsters/axolotl.tres"), "axolotl"],
	"cavalluccio": [preload("res://data/monsters/cavalluccio.tres"), "cavalluccio"],
	"cervo": [preload("res://data/monsters/cervo.tres"), "cervo"],
	"scoiattolo": [preload("res://data/monsters/scoiattolo.tres"), "scoiattolo"],
	"clamidosauro": [preload("res://data/monsters/clamidosauro.tres"), "clamidosauro"],
	"elefante": [preload("res://data/monsters/elefante.tres"), "elefante"],
	"pescepalla": [preload("res://data/monsters/pescepalla.tres"), "pescepalla"],
	"upupa": [preload("res://data/monsters/upupa.tres"), "upupa"],
	"formica": [preload("res://data/monsters/formica.tres"), "formica"],
	"cuculo": [preload("res://data/monsters/cuculo.tres"), "cuculo"],
	"martin": [preload("res://data/monsters/martin.tres"), "martin"],
	"istrice": [preload("res://data/monsters/istrice.tres"), "istrice"],
	"lucciola": [preload("res://data/monsters/lucciola.tres"), "lucciola"],
	"ghepardo": [preload("res://data/monsters/ghepardo.tres"), "ghepardo"],
	"rana": [preload("res://data/monsters/rana.tres"), "rana"],
	"gipeto": [preload("res://data/monsters/gipeto.tres"), "gipeto"],
	"bruco": [preload("res://data/monsters/bruco.tres"), "bruco"],
	"grillo": [preload("res://data/monsters/grillo.tres"), "grillo"],
	"canocchia": [preload("res://data/monsters/canocchia.tres"), "canocchia"],
	"casuario": [preload("res://data/monsters/casuario.tres"), "casuario"],
	"diavolo": [preload("res://data/monsters/diavolo.tres"), "diavolo"],
	"cactus": [preload("res://data/monsters/cactus.tres"), "cactus"],
	"calamaro": [preload("res://data/monsters/calamaro.tres"), "calamaro"],
	"rana_pescatrice": [preload("res://data/monsters/rana_pescatrice.tres"), "rana_pescatrice"],
	"chitone": [preload("res://data/monsters/chitone.tres"), "chitone"],
	"vespa": [preload("res://data/monsters/vespa.tres"), "vespa"],
	"planaria": [preload("res://data/monsters/planaria.tres"), "planaria"],
	"fregata": [preload("res://data/monsters/fregata.tres"), "fregata"],
	"ragno": [preload("res://data/monsters/ragno.tres"), "ragno"],
	"megattera": [preload("res://data/monsters/megattera.tres"), "megattera"],
	"granchio": [preload("res://data/monsters/granchio.tres"), "granchio"],
	"ratto_canguro": [preload("res://data/monsters/ratto_canguro.tres"), "ratto_canguro"],
	"serpente": [preload("res://data/monsters/serpente.tres"), "serpente"],
	"geco": [preload("res://data/monsters/geco.tres"), "geco"],
	"stella_canestro": [preload("res://data/monsters/stella_canestro.tres"), "stella_canestro"],
}
## Le mosse del filmato: quelle della linea (chi non c'è fa quelle dei controlli).
const SHOWN: Dictionary = {
	"talpa": ["body/flurry", "signatures/undermine", "earth/boulder_toss", "signatures/fault_line"],
	"tartaruga": ["body/chomp", "signatures/clamp_down", "metal/railshot", "signatures/bear_trap"],
	"tasso": ["body/chomp", "signatures/ravage", "body/rend", "corruption/shadow_brood"],
	"medusa": ["body/eye_beam", "signatures/transfix", "water/downpour", "body/evil_eye"],
	"colibri": ["body/feather_dart", "signatures/heartpiercer", "signatures/wing_frenzy", "air/dust_devil"],
	"lumaca": ["body/tangle", "signatures/unfurl", "nature/thorn_volley", "nature/bramble_patch"],
	"lemure": ["body/whiplash", "signatures/blow_a_fuse", "lightning/forked_lightning", "lightning/skybolt"],
}
const CONFIG: DuelStageConfig = preload("res://data/config/duel_stage.tres")
## Una mossa per coreografia, e il movimento che le tocca.
const MOVES: Dictionary = {
	"fleche": [preload("res://data/moves/signatures/fleche.tres"), "hit"],
	"undermine": [preload("res://data/moves/signatures/undermine.tres"), "leap"],
	"flame_lance": [preload("res://data/moves/fire/flame_lance.tres"), "cast"],
	"powder_keg": [preload("res://data/moves/fire/powder_keg.tres"), "place"],
	"skybolt": [preload("res://data/moves/lightning/skybolt.tres"), "call"],
	"second_wind": [preload("res://data/moves/air/second_wind.tres"), "help"],
}

## Quanto si sposta al più un osso in un fotogramma mentre un umore arriva o passa (pixel del disegno,
## che è alto 256). Il battito delle ali da solo ne fa 15; uno scatto vero ne farebbe più di 50.
const CALM_STEP: float = 20.0

var _scene: Node3D
var _duel: DuelSystem
var _stage: DuelStage
var _checks: int = 0
var _failures: int = 0
var _label: Label
var _monster: MonsterData
var _file: String
var _line: String = "furetto"


func _ready() -> void:
	(load("res://data/config/duel.tres") as DuelConfig).interventions = false
	(load("res://data/config/duel.tres") as DuelConfig).orders = false
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	var film: String = ""
	var who: int = -1
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--film="):
			film = option.trim_prefix("--film=")
		elif option.begins_with("--line="):
			_line = option.trim_prefix("--line=")
		elif option.begins_with("--who="):
			who = option.trim_prefix("--who=").to_int()
	_monster = LINES[_line][0]
	_file = LINES[_line][1]
	if OS.get_cmdline_user_args().has("--tour"):
		await _tour(who)
		get_tree().quit()
		return
	if not film.is_empty():
		RenderingServer.render_loop_enabled = false
		for fighter: int in 3:
			if who < 0 or who == fighter:
				await _film(film, fighter)
		get_tree().quit()
		return
	_check("prima del duello nessuno scheletro è caricato", LINES.values().all(func(entry: Array) -> bool: return (entry[0] as MonsterData).stages.all(func(stage: StageData) -> bool: return not stage.rig.is_empty() and not ResourceLoader.has_cached(stage.rig))))
	await _check_wearing()
	for fighter: int in 3:
		await _check_moves(fighter)
	await _check_hurt()
	await _check_down()
	await _check_moods()
	await _check_stage()
	print("Le ossa nel duello, %s: %s (%d controlli)." % [_line, "tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


# --- I controlli ---

func _check_wearing() -> void:
	await _open([1, 2, 3])
	for fighter: int in 3:
		var figure: RigFigure = _figure(fighter)
		_check("%s: ha il corpo del suo stadio" % _name(fighter), figure.body != null and figure.body.data == _monster.rig_at(fighter)
				and figure.body.data.resource_path.get_file() == "%s_%d.tres" % [_file, fighter + 1])
		_check("%s: il disegno intero non si vede, il corpo sì" % _name(fighter), figure.layers == 0 and figure.body.is_visible_in_tree())
		_check("%s: da fermo fa il movimento da fermo" % _name(fighter), figure.body.clip == figure.move_name("stand"))
		_check("%s: il corpo è alto quanto il disegno" % _name(fighter), is_equal_approx(figure.body.global_basis.y.length(), figure.side), "%.2f e %.2f" % [figure.body.global_basis.y.length(), figure.side])
		_check("%s: guarda il boss" % _name(fighter), _looks_at_boss(figure))
		var flat: bool = _footing(figure) == Footing.none()
		_check("%s: l'ombra parte da dove poggia, o è staccata se sta sospeso" % _name(fighter), flat == _monster.stages[fighter].floats)
		figure.paint(&"gone", 0.5)
		var skin: ShaderMaterial = figure.get("_skin")
		var shade: ShaderMaterial = figure.get("_shade")
		_check("%s: sparendo spariscono corpo e ombra" % _name(fighter), skin.get_shader_parameter(&"gone") == 0.5 and shade.get_shader_parameter(&"gone") == 0.5)
		figure.paint(&"gone", 0.0)
	# L'interruttore, due volte.
	_stage.on_bones_toggled()
	_check("interruttore spento: tutti col disegno intero", range(3).all(func(i: int) -> bool: return _figure(i).body == null and _figure(i).layers == 1))
	_stage.on_bones_toggled()
	_check("interruttore acceso: tutti con le ossa", range(3).all(func(i: int) -> bool: return _figure(i).body != null and _figure(i).layers == 0))
	var plain: DuelSetup = SQUAD.duplicate() as DuelSetup
	plain.fighters = plain.fighters.duplicate()
	plain.fighters[0] = plain.fighters[0].duplicate() as DuelFighter
	# Tutte le linee hanno le ossa: a questa copia si tolgono.
	var bare: MonsterData = _monster.duplicate() as MonsterData
	var stages: Array[StageData] = []
	for stage: StageData in _monster.stages:
		var copy: StageData = stage.duplicate() as StageData
		copy.rig = ""
		stages.append(copy)
	bare.stages = stages
	plain.fighters[0].monster = bare
	await _open_with(plain)
	_check("chi non ha lo scheletro resta col disegno", _figure(0).body == null and _figure(0).layers == 1 and _figure(1).body != null)


# Il guardo è verso il boss: il muso (x + delle ossa) va dalla sua parte.
func _looks_at_boss(figure: RigFigure) -> bool:
	var to_boss: Vector3 = _stage.boss_place() - figure.home
	return -signf(figure.body.global_basis.x.dot(to_boss)) > 0.0


func _check_moves(fighter: int) -> void:
	for title: String in MOVES:
		var hits: Array[float] = []
		for bones: bool in [true, false]:
			await _open([1, 2, 3], fighter, MOVES[title][0], bones)
			var figure: RigFigure = _figure(fighter)
			hits.append(await _play_move(figure, title, MOVES[title][1] if bones else "", fighter))
		_check("%s, %s: il colpo arriva quando arrivava col disegno" % [_name(fighter), title], absf(hits[0] - hits[1]) < 0.03, "%.2f e %.2f s" % [hits[0], hits[1]])


# Gioca la mossa; ritorna quando il duello ne ha dato il risultato (secondi dalla conferma).
func _play_move(figure: RigFigure, title: String, role: String, fighter: int) -> float:
	var clock: Array[float] = [0.0]
	var done: Array[float] = [-1.0]
	var mark: Callable = func(..._args: Array) -> void:
		if done[0] < 0.0:
			done[0] = clock[0]
	_duel.action_resolved.connect(mark)
	_duel.support_resolved.connect(mark)
	var seen: bool = false
	var broken: bool = false
	var hit_at: float = -1.0
	_duel.on_action_chosen(1)
	while clock[0] < 2.6:
		await get_tree().process_frame
		clock[0] += get_process_delta_time()
		if figure.body == null:
			continue
		if figure.body.clip == figure.move_name(role):
			seen = true
			var beats: PackedFloat32Array = (figure.body.data.clips[String(figure.body.clip)] as Dictionary)["beats"]
			if hit_at < 0.0 and figure.body.clip_time >= beats[1] - 0.001:
				hit_at = clock[0]
		broken = broken or not figure.body.global_transform.is_finite()
	if not role.is_empty():
		_check("%s, %s: fa il suo movimento" % [_name(fighter), title], seen and not broken, role)
		_check("%s, %s: e torna fermo" % [_name(fighter), title], figure.body.clip == figure.move_name("stand"), String(figure.body.clip))
		if role in ["hit", "leap"]:
			_check("%s, %s: il morso arriva col colpo" % [_name(fighter), title], absf(hit_at - done[0]) < 0.05, "%.2f e %.2f s" % [hit_at, done[0]])
		elif role in ["cast", "place"]:
			_check("%s, %s: lancia o posa prima che il colpo arrivi" % [_name(fighter), title], hit_at > 0.0 and hit_at < done[0] + 0.02, "%.2f e %.2f s" % [hit_at, done[0]])
	return done[0]


func _check_hurt() -> void:
	await _open([1, 2, 3])
	for fighter: int in 3:
		var figure: RigFigure = _figure(fighter)
		figure.recoil(Vector3.LEFT * 0.4, 0.2)
		_check("%s: prima del colpo non si piega" % _name(fighter), figure.body.clip == figure.move_name("stand"))
		await _pause(0.3)
		_check("%s: colpito incassa" % _name(fighter), figure.body.clip == figure.move_name("hurt"), String(figure.body.clip))
		figure.lunge(Vector3.LEFT * 0.6, 0.1, 0.2)
		_check("%s: schiva" % _name(fighter), figure.body.clip == figure.move_name("dodge"))
		figure.hop_home(0.6, 0.4)
		_check("%s: balza" % _name(fighter), figure.body.clip == figure.move_name("hop"))
		# Fermo d'impatto: si ferma anche il corpo.
		var before: float = figure.body.clip_time
		figure.speed = 0.0
		figure.advance(0.2)
		_check("%s: nel fermo d'impatto si ferma" % _name(fighter), is_equal_approx(figure.body.clip_time, before))
		figure.speed = 1.0


func _check_down() -> void:
	await _open([1, 2, 3])
	for fighter: int in 3:
		var figure: RigFigure = _figure(fighter)
		figure.fall()
		await _pause(1.6)
		var lying: float = figure.body.clip_time
		_check("%s: a terra resta nell'ultima posa" % _name(fighter), figure.body.clip == figure.move_name("fall") and is_equal_approx(lying, figure.body.clip_seconds(figure.body.clip)))
		_check("%s: a terra l'ombra parte da dove è steso" % _name(fighter), _footing(figure) == Footing.of_fallen(figure.body, figure.is_mirrored()) and _footing(figure) != Footing.none())
		figure.recoil(Vector3.LEFT * 0.3)
		figure.gather(0.2, 0.2)
		await _pause(0.2)
		_check("%s: a terra non fa altro" % _name(fighter), figure.body.clip == figure.move_name("fall"))
		_stage.on_bones_toggled()
		_stage.on_bones_toggled()
		_check("%s: riaccese le ossa è ancora a terra" % _name(fighter), figure.body.clip == figure.move_name("fall") and figure.body.clip_time > 0.9)
		figure.rise()
		_check("%s: si rialza" % _name(fighter), figure.body.clip == figure.move_name("rise"))
		await _pause(maxf(1.5, figure.body.clip_seconds(figure.body.clip) + 0.15))  # chi è maestoso ci mette di più
		_check("%s: e torna fermo" % _name(fighter), figure.body.clip == figure.move_name("stand"))
		var shade: ShaderMaterial = figure.get("_shade")
		_check("%s: e l'ombra torna quella di prima, sotto di lui" % _name(fighter), (_footing(figure) == Footing.none()) == _monster.stages[fighter].floats
				and (shade.get_shader_parameter(&"footing_at") as Vector3).distance_to(figure.feet) < 0.01 and shade.get_shader_parameter(&"footing_share") == 1.0)


# Gli umori (passo SK4): si mettono sopra al movimento da fermo e muovono le ossa, non la figura.
func _check_moods() -> void:
	await _open([1, 2, 3])
	for fighter: int in 3:
		var figure: RigFigure = _figure(fighter)
		var named: String = _name(fighter)
		_check("%s: ha un movimento per ogni umore" % named, ["tired", "scared", "ready", "joy", "triumph", "flinch"].all(func(role: String) -> bool: return figure.move_name(role) != figure.move_name("stand")))
		figure.tire(0.0)
		figure.calm(0.01)
		await _pause(0.6)
		for lasting: Array in [["tired", figure.tire], ["scared", figure.cower], ["ready", figure.brace]]:
			var still: PackedVector2Array = _places(figure)
			(lasting[1] as Callable).call(1.0)
			var jump: float = await _quietly(figure, 0.9)
			_check("%s, %s: ci arriva piano, senza scatti" % [named, lasting[0]], jump < CALM_STEP, "al più %.1f pixel a fotogramma, %s" % [jump, _mover])
			_check("%s, %s: si muovono le ossa" % [named, lasting[0]], _weight(figure, lasting[0]) > 0.9 and _farthest(figure, still) > 6.0, "%.0f pixel" % _farthest(figure, still))
			_check("%s, %s: la figura resta dritta e alta uguale" % [named, lasting[0]], figure.body.global_basis.y.normalized().dot(figure.get("_view").y) > 0.9999 and is_equal_approx(figure.body.global_basis.y.length(), figure.side))
			figure.cast(Vector3.LEFT * 0.2, 0.25, 0.3)
			await _pause(0.3)
			_check("%s, %s: mentre agisce non conta" % [named, lasting[0]], figure.body.moods.is_empty() and figure.body.clip == figure.move_name("cast"))
			await _pause(figure.body.clip_seconds(figure.body.clip) + 0.6)
			_check("%s, %s: e poi torna" % [named, lasting[0]], _weight(figure, lasting[0]) > 0.9)
			(lasting[1] as Callable).call(0.0)
			jump = await _quietly(figure, 0.9)
			_check("%s, %s: e passa piano" % [named, lasting[0]], jump < CALM_STEP and _weight(figure, lasting[0]) < 0.05, "al più %.1f pixel a fotogramma, %s" % [jump, _mover])
		for gesture: DuelGesture in [CONFIG.joy, CONFIG.great_joy, CONFIG.flinch]:
			figure.play(gesture, CONFIG.line(), 1.0)
			await _pause(gesture.seconds() * 0.3)
			var during: float = _weight(figure, gesture.role)
			await _pause(gesture.seconds() * 0.7 + 0.1)
			_check("%s, %s: lo fanno le ossa, e dura quanto il gesto" % [named, gesture.role], during > 0.9 and figure.body.moods.is_empty(), "%.2f" % during)
		# Chi esulta e viene colpito smette di esultare.
		figure.play(CONFIG.great_joy, CONFIG.line(), 1.0)
		await _pause(0.2)
		figure.recoil(Vector3.LEFT * 0.4)
		await _pause(0.25)
		_check("%s: colpito smette di esultare" % named, figure.body.moods.is_empty() and figure.body.clip == figure.move_name("hurt"))
		figure.tire(1.0)
		await _pause(1.2)
		figure.fall()
		await _pause(0.2)
		_check("%s: a terra niente umori" % named, figure.body.moods.is_empty())
		figure.play(CONFIG.joy, CONFIG.line(), 1.0)
		await _pause(0.1)
		_check("%s: e nemmeno gesti" % named, figure.body.moods.is_empty())
		figure.rise()


func _weight(figure: RigFigure, role: String) -> float:
	for mood: Array in figure.body.moods:
		if mood[0] == figure.move_name(role):
			return mood[1]
	return 0.0


func _places(figure: RigFigure) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in figure.body.data.bone_names.size():
		out.append(figure.body.moved(i))
	return out


# L'osso che si è mosso di più nell'ultimo confronto.
var _mover: String = ""


func _farthest(figure: RigFigure, before: PackedVector2Array, shown: PackedByteArray = PackedByteArray()) -> float:
	var out: float = 0.0
	for i: int in before.size():
		if shown.is_empty() or (shown[i] == 1 and figure.body.is_shown(i)):
			var far: float = figure.body.moved(i).distance_to(before[i])
			if far > out:
				out = far
				_mover = figure.body.data.bone_names[i]
	return out


# Aspetta, e dice di quanto si è spostato al più un osso da un fotogramma all'altro.
func _quietly(figure: RigFigure, seconds: float) -> float:
	var worst: float = 0.0
	var left: float = seconds
	while left > 0.0:
		var before: PackedVector2Array = _places(figure)
		# Un osso spento, o rimpicciolito a un punto, non si vede: può cambiare posto di colpo.
		var shown: PackedByteArray = PackedByteArray()
		for i: int in before.size():
			shown.append(1 if figure.body.is_shown(i) else 0)
		await get_tree().process_frame
		left -= get_process_delta_time()
		var far: float = _farthest(figure, before, shown)
		if far >= CALM_STEP and OS.get_cmdline_user_args().has("--tell"):
			print("      scatto a %.2f secondi dalla fine: %s, %.0f pixel" % [left, _mover, far])
		worst = maxf(worst, far)
	return worst


func _check_stage() -> void:
	await _open([1, 2, 3])
	# La medusa che salva torna allo stadio 1 a metà di un attacco: quel corpo dev'essere già in memoria.
	if _monster.rescue_from_stage > 0:
		await _open([3, 3, 3])
		var spare: Array = _stage.get("_spare_bones")
		_check("chi può tornare allo stadio 1 ha pronto anche quel corpo", spare.size() == 3 and spare.all(func(rig: RigData) -> bool: return rig == _monster.rig_at(0)))
		_stage.on_fighter_stage_changed(0, 1)
		await _pause(0.1)
		_check("e quando ci torna lo indossa, voltato verso il boss", _figure(0).body.data == _monster.rig_at(0) and _looks_at_boss(_figure(0)))
		await _open([1, 2, 3])
	_stage.on_fighter_stage_changed(0, 2)
	await _pause(0.1)
	_check("cambio di stadio: cambia corpo", _figure(0).body.data == _monster.rig_at(1) and is_equal_approx(_figure(0).body.global_basis.y.length(), _figure(0).side))


# --- Le foto e il filmato ---

func _film(folder: String, fighter: int) -> void:
	for title: String in MOVES:
		await _open([1, 2, 3], fighter, MOVES[title][0])
		var numbers: DuelAct = CONFIG.numbers_of(CONFIG.act_of(MOVES[title][0] as TechniqueData), false)
		_duel.on_action_chosen(1)
		await _strip("%s/%d_%s.png" % [folder, fighter, title], [numbers.charge * 0.95, numbers.charge + numbers.travel * 0.5, numbers.impact() + 0.05, numbers.impact() + 0.3])
	await _open([1, 2, 3], fighter)
	_stage.on_overview_changed(false)
	await _pause(0.6)
	_figure(fighter).fall()
	await _strip("%s/%d_ko.png" % [folder, fighter], [0.15, 0.35, 0.8, 1.4])


func _strip(path: String, moments: Array) -> void:
	var clock: float = 0.0
	var strip: Image = null
	for k: int in moments.size():
		while clock < (moments[k] as float):
			await get_tree().process_frame
			clock += get_process_delta_time()
		# Si disegnano solo i fotogrammi delle foto (vuole --fixed-fps 60).
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		clock += get_process_delta_time() * 2.0
		RenderingServer.render_loop_enabled = false
		var photo: Image = get_viewport().get_texture().get_image()
		photo.resize(960, 540, Image.INTERPOLATE_BILINEAR)
		if strip == null:
			strip = Image.create_empty(1920, 1080, false, photo.get_format())
		strip.blit_rect(photo, Rect2i(0, 0, 960, 540), Vector2i(960 * (k % 2), 540 * (k / 2)))
	strip.save_png(path)


func _tour(who: int) -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(40.0, 310.0 if who == 3 else 90.0)
	_label.add_theme_font_size_override(&"font_size", 34)
	_label.add_theme_constant_override(&"outline_size", 12)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_label)
	var shown: Array = MOVES.values().map(func(entry: Array) -> TechniqueData: return entry[0] as TechniqueData)
	if SHOWN.has(_line):
		shown = (SHOWN[_line] as Array).map(func(path: String) -> TechniqueData: return load("res://data/moves/%s.tres" % path) as TechniqueData)
	for fighter: int in [2, 1, 0]:
		if who >= 0 and who != fighter:
			continue
		if OS.get_cmdline_user_args().has("--moods"):
			await _tour_moods(fighter)
			continue
		for move: TechniqueData in shown:
			await _open([1, 2, 3], fighter, move)
			_label.text = "%s: %s" % [_name(fighter), move.display_name]
			await _pause(0.7)
			_duel.on_action_chosen(1)
			await _pause(1.9)
	if who >= 0 and who != 3 or OS.get_cmdline_user_args().has("--moods"):
		return
	# Tutti insieme, nella vista generale.
	await _open([1, 2, 3])
	for step: Array in [["Fermi", "", 2.4], ["Colpiti", "recoil", 1.3], ["Schivano", "lunge", 1.3], ["A terra", "fall", 2.2], ["Si rialzano", "rise", 2.0], ["Festeggiano", "hop_home", 1.2]]:
		_label.text = step[0]
		for fighter: int in 3:
			var figure: RigFigure = _figure(fighter)
			match step[1]:
				"recoil":
					figure.recoil(Vector3.LEFT * CONFIG.recoil_distance)
					figure.flash(0.0)
				"lunge":
					figure.lunge(Vector3.LEFT * 0.7, CONFIG.dodge_seconds.x, CONFIG.dodge_seconds.y)
				"fall", "rise":
					figure.call(step[1])
				"hop_home":
					figure.hop_home(figure.side * 0.28, 0.45)
		await _pause(step[2])


func _tour_moods(fighter: int) -> void:
	await _open([1, 2, 3], fighter)
	_stage.on_overview_changed(false)
	_label.text = _name(fighter)
	var figure: RigFigure = _figure(fighter)
	await _pause(0.8)
	for step: Array in [["è stanco", figure.tire, 1.9], ["ha paura", figure.cower, 1.7], ["è pronto a intervenire", figure.brace, 1.6]]:
		_label.text = "%s %s" % [_name(fighter), step[0]]
		(step[1] as Callable).call(1.0)
		await _pause(step[2])
		(step[1] as Callable).call(0.0)
		await _pause(0.35)
	for step: Array in [["esulta", CONFIG.joy], ["trionfa", CONFIG.great_joy], ["trasale", CONFIG.flinch]]:
		_label.text = "%s %s" % [_name(fighter), step[0]]
		figure.play(step[1], CONFIG.line(), 1.0)
		await _pause((step[1] as DuelGesture).seconds() + 0.35)


# --- Gli attrezzi ---

func _open(stages: Array, actor: int = 0, move: TechniqueData = null, bones: bool = true) -> void:
	var setup: DuelSetup = SQUAD.duplicate() as DuelSetup
	var squad: Array[DuelFighter] = []
	for stage: int in stages:
		var fighter: DuelFighter = SQUAD.fighters[1].duplicate() as DuelFighter
		fighter.monster = _monster
		fighter.stage = stage
		if move != null:
			fighter.moves = [move] as Array[TechniqueData]
		squad.append(fighter)
	setup.fighters = squad
	await _open_with(setup, bones)
	while _duel.get("_actor") as int != actor:
		_duel.on_fighter_selected(1)
	_duel.set("_focus", 999.0)
	var lost: PackedFloat32Array = PackedFloat32Array()
	lost.resize(stages.size() + 1)
	lost.fill(5.0)
	_duel.set("_life_lost", lost)
	_duel.set("_tamer_hp", 40)
	for k: int in 3:
		await get_tree().process_frame


func _open_with(setup: DuelSetup, bones: bool = true) -> void:
	if _scene != null:
		_scene.queue_free()
		await get_tree().process_frame
	_scene = DUEL_SCENE.instantiate() as Node3D
	add_child(_scene)
	_duel = _scene.get_node(^"DuelSystem") as DuelSystem
	_stage = _scene.get_node(^"DuelStage") as DuelStage
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--boss="):
			_duel.boss = load("res://data/bosses/%s.tres" % option.trim_prefix("--boss=")) as BossData
	_duel.boss = _duel.boss.duplicate() as BossData
	_duel.boss.max_hp = 90000
	_duel.start(setup)
	if not bones:
		_stage.on_bones_toggled()
	await get_tree().process_frame


func _name(fighter: int) -> String:
	return _monster.stages[fighter].display_name


func _footing(figure: RigFigure) -> PackedFloat32Array:
	return (figure.get("_shade") as ShaderMaterial).get_shader_parameter(&"footing")


func _figure(fighter: int) -> RigFigure:
	return (_stage.get("_fighters") as Array)[fighter] as RigFigure


func _pause(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	if not good:
		_failures += 1
	print("[%s] %s%s" % ["ok" if good else "NO", what, "" if detail.is_empty() else ": " + detail])
