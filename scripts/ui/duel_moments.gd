class_name DuelMoments
extends RefCounted
## I momenti forti del duello (docs/PIANO_REGIA_DUELLO.md, passo G5): quelli
## che si prendono la scena intera. Come DuelActs è un pezzo del regista, non un
## sistema a parte: lo crea DuelStage, di cui usa figure, camera, bagliori e
## orologio. Tempi e inquadrature stanno in data/config/duel_stage.tres.

const Kind = DuelSparks.Kind

var stage: DuelStage

var _entering: bool = false


func _init(director: DuelStage) -> void:
	stage = director


## Un duello nuovo: niente resta di quello di prima.
func rest() -> void:
	_entering = false


# --- L'entrata: gli occhi, il ruggito, la camera che arretra ---

func is_entering() -> bool:
	return _entering


func enter() -> void:
	var config: DuelStageConfig = stage.numbers()
	var times: Vector3 = config.entrance_times
	_entering = true
	var eyes: DuelShot = config.eyes_shot.duplicate() as DuelShot
	eyes.look_at = stage.eyes_point()
	stage.camera().go(eyes, 0.0, 1.0)
	stage.camera().advance(0.0)
	stage.curtain_opened.emit(config.curtain_seconds)
	stage.light_eyes(config.prepare_eyes, times.x)
	stage.later(times.x, func() -> void:
		stage.look(config.roar_shot, config.roar_look_seconds)
		roar(stage.boss_name(), "", times.y + config.roar_look_seconds))
	stage.later(times.x + times.y, _step_back.bind(times.z))
	stage.occupy(times.x + times.y + times.z)


# La camera arretra fino alla scelta, il boss si ricompone.
func _step_back(seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.camera().go(config.choice_shot, seconds, 1.0)
	stage.boss_figure().hop_home(0.0, config.dim_seconds)
	stage.light_eyes(1.0, config.dim_seconds)
	stage.later(seconds, func() -> void: _entering = false)


## Invio, o il duello che non aspetta: l'entrata finisce qui.
func skip() -> void:
	if not _entering:
		return
	_entering = false
	stage.drop_plans()
	stage.cut_cleared.emit()
	_step_back(stage.numbers().skip_seconds)
	stage.free_in(stage.numbers().skip_seconds)


## Il boss si alza in tutta la sua altezza e ruggisce: scossa, onde, occhi
## accesi, la squadra spinta indietro, e il titolo a tutto schermo.
func roar(title: String, subtitle: String, seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	var boss: DuelFigure = stage.boss_figure()
	boss.rear_up(config.roar_look_seconds)
	stage.light_eyes(config.roar_eyes, 0.1)
	stage.boss_roared.emit()
	stage.title_shown.emit(title, subtitle, config.threat_color, seconds)
	for k: int in 3:
		stage.sparks().flash(Kind.RING, stage.eyes_point() - config.line() * 0.6, config.threat_color, boss.side * (0.9 + 0.45 * k), 0.55, 0.12 * k)
		stage.later(config.shake_seconds * 0.9 * k, stage.quake.bind(config.roar_shake))
	for who: int in stage.standing():
		stage.figure_of(who).recoil(-config.line() * config.recoil_distance * 0.8, 0.1)


# --- Il taglio a tutto schermo: CHIUDE! e All-Out ---

## I musi di who a tutto schermo, col titolo.
func show_cut(who: PackedInt32Array, title: String, color: Color) -> void:
	var faces: Array[Dictionary] = []
	for fighter: int in who:
		faces.append(stage.face_of(fighter))
	stage.cut_shown.emit(faces, title, color, stage.numbers().cut_seconds)


## Una mossa che chiude è arrivata: rallentatore, lampo, due onde d'oro.
func close(color: Color) -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.slow(config.slow_seconds)
	stage.flash_screen(color)
	for k: int in 2:
		stage.sparks().flash(Kind.RING, stage.hit_point(), DuelStage.PARRY_COLOR, config.star_size * (1.5 + 0.5 * k), 0.4, 0.1 * (k + 1))


## L'All-Out: tutti si raccolgono, i musi a tutto schermo, poi partono uno
## dopo l'altro. La scena resta occupata finché arriva l'ultimo.
func all_out() -> void:
	var config: DuelStageConfig = stage.numbers()
	var who: PackedInt32Array = stage.standing()
	who.remove_at(who.find(DuelStage.TAMER))
	stage.look(config.squad_shot, config.all_out_charge)
	for fighter: int in who:
		var figure: DuelFigure = stage.figure_of(fighter)
		figure.set_tint(Color.WHITE)
		figure.gather(config.all_out_charge, config.cut_seconds)
		stage.sparks().flash(Kind.HALO, figure.middle(), DuelStage.PARRY_COLOR, figure.side * 1.5, config.all_out_charge * 1.3)
	stage.later(config.all_out_charge, show_cut.bind(who, "ALL-OUT!", DuelStage.PARRY_COLOR))
	var go: float = config.all_out_charge + config.cut_seconds
	stage.later(go, stage.look_close.bind(config.quick_dash + config.all_out_stagger * who.size()))
	for k: int in who.size():
		var leaves: float = go + config.all_out_stagger * k
		stage.later(leaves, stage.dash_in.bind(who[k]))
		if k < who.size() - 1:
			stage.later(leaves + config.quick_dash, stage.hurt_boss_view.bind(stage.element_color(who[k]), true))
	stage.occupy(go + config.all_out_stagger * maxi(who.size() - 1, 0) + config.quick_dash)


## L'All-Out è arrivato: tutto si ferma sul colpo di tutti insieme.
func all_out_landed() -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.hurt_boss_view(Color.WHITE, true)
	stage.look_close(config.impact_seconds)
	stage.slow(config.slow_seconds)
	stage.flash_screen(Color.WHITE)
	stage.quake(config.roar_shake)
	for k: int in 3:
		stage.sparks().flash(Kind.RING, stage.hit_point(), DuelStage.PARRY_COLOR, config.star_size * (1.6 + 0.6 * k), 0.5, 0.06 * k)
	stage.sparks().flash(Kind.STAR, stage.hit_point(), Color.WHITE, config.star_size * 2.2, 0.4)
	stage.occupy(config.all_out_seconds)
