class_name DuelGate
extends Node
## Il passaggio dalla partita al duello col boss (docs/PIANO_BOSS.md, passo
## D5). Durante la partita ascolta i segnali degli altri sistemi e tiene
## aggiornata la "fotografia" della squadra: mostri, stadio, Potenza, mosse
## coi potenziamenti sul danno, vita del domatore, Focus, carica dell'All-Out.
## Quando la partita chiede il boss (a tempo scaduto) mette da parte la
## fotografia, annuncia il duello e, finito l'annuncio, apre la scena del
## duello, che la prende da qui.

## La fotografia per la scena del duello: la lascia la partita, la prende (e
## la toglie) la scena del duello.
static var pending: DuelSetup
## Il boss del duello di prova, e quello di ogni altra prova se si scrive --boss=<nome del
## file in data/bosses/> (vuoto = quello della scena).
static var practice_boss: BossData = asked_boss()

@export var config: DuelConfig
## Per sapere quanto vale un potenziamento del danno di una mossa.
@export var move_upgrades: MoveUpgradesConfig
## La scena del duello. Vuoto = niente duello: la partita finisce come prima.
@export_file("*.tscn") var duel_scene: String = ""
## Dove si torna finito il duello. Vuoto = la scena di gioco.
@export_file("*.tscn") var back_scene: String = ""

## Il duello sta per cominciare: per seconds secondi (veri) c'è l'annuncio.
signal duel_announced(seconds: float)
## Niente duello (scena non data, o la partita è dentro un'altra scena, come
## nella partita automatica): la partita finisce con la vittoria, come prima.
signal duel_skipped

const DAMAGE_UPGRADE: StringName = &"damage"
## Un annuncio più corto di così vuol dire: si passa subito, senza nero né suono.
const AT_ONCE: float = 0.2
## Quanto si aspetta allora: il tempo di vedere l'ultimo fotogramma.
const LAST_LOOK: float = 0.03

var _monsters: Array[MonsterData] = []
var _stages: PackedInt32Array = PackedInt32Array()
var _powers: PackedFloat32Array = PackedFloat32Array()
## Le dieci statistiche di ogni mostro, come le manda la Squadra (scala nuova).
var _values: Dictionary[int, PackedFloat32Array] = {}
## La passiva di ogni mostro, come le manda la Squadra.
var _passives: Array[PassiveData] = []
var _fruits: Array = []
## Le tecniche della squadra e a quale mostro appartengono, come le manda la Squadra.
var _techniques: Array[TechniqueData] = []
var _technique_slots: PackedInt32Array = PackedInt32Array()
## I potenziamenti di ogni tecnica (tipo -> quante volte), nello stesso ordine.
var _upgrades: Array = []
var _tamer_class: ClassData
var _tamer_look: TamerLook
var _tamer_hp: int = 0
var _tamer_max_hp: int = 0
## Vita dei mostri (V9), per mostro: [vita massima, difesa, difesa magica] dalla
## Squadra, la vita da MonsterHealth, e chi è a terra.
var _vitals: Dictionary = {}
var _life: Dictionary = {}
var _down: Dictionary = {}
## Quanto è piena la meccanica della linea di ogni mostro (ardore, battito,
## batteria, carica, fame), da 0 a 1: nel duello diventa tacche.
var _line_shares: Dictionary = {}
## Gli elementi delle ossa del gipeto, per mostro.
var _trophies: Dictionary = {}

## La riserva (R3): chi è in campo, dal segnale field_changed della riserva
## (vuoto = tutti), nell'ordine dei posti, e chi in riserva: nel duello può entrare
## con un cambio.
var _field: PackedInt32Array = PackedInt32Array()
var _reserve: PackedInt32Array = PackedInt32Array()


# Chi del campo è andato via da solo (i passaggi della brughiera): per il duello c'è.
var _away: int = -1


## Da ZonesPassages (-1 = nessuno).
func on_away_changed(monster: int) -> void:
	_away = monster


## Da collegare al segnale field_changed della riserva.
func on_field_changed(field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_field = field
	_reserve = reserve
var _focus: float = 0.0
var _charge: float = 0.0
var _boss_life: float = 1.0
var _focus_bonus: float = 0.0
var _boss_damage: float = 1.0
var _boss_floored: bool = false
var _boss: BossData
var _boss_notches: int = 0
var _special_ease: float = 1.0
var _boss_bare_to: TypeData
var _boss_calm: bool = false
var _boss_sleeps: bool = false
var _relics: Array[RelicData] = []
var _relic_mark: TypeData
var _freed: int = 0
var _pack: int = 0
var _all_out_gift: bool = false
var _announced: bool = false
## Secondi (veri) che restano all'annuncio; meno di zero = nessun annuncio.
var _announce_left: float = -1.0
## La scena in cui il boss cade si sta giocando: il duello riparte da lì.
var _on_eyes: bool = false


func _process(delta: float) -> void:
	if _announce_left < 0.0:
		return
	_announce_left -= delta
	if _announce_left <= 0.0:
		_announce_left = -1.0
		if _on_eyes and pending != null:
			pending.last_frame = _seen_now()
		if _open_duel() != OK:
			# La scena del duello non si apre: meglio finire la partita che restare fermi.
			push_error("Passaggio al duello: non riesco ad aprire %s" % duel_scene)
			pending = null
			duel_skipped.emit()


## Da collegare al segnale squad_chosen della scelta della squadra.
func on_squad_chosen(monsters: Array[MonsterData]) -> void:
	_monsters = monsters.duplicate()


## Da collegare al segnale class_chosen della scelta della squadra.
func on_class_chosen(tamer_class: ClassData) -> void:
	_tamer_class = tamer_class


## Da collegare al segnale look_chosen della scelta della squadra.
func on_look_chosen(look: TamerLook) -> void:
	_tamer_look = look


## Da collegare ai segnali techniques_ready e techniques_changed della squadra.
func on_techniques_changed(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques.duplicate()
	_technique_slots = owner_slots.duplicate()
	# I mostri si ricavano anche da qui, se la scelta della squadra non è passata.
	for k: int in owner_slots.size():
		var slot: int = owner_slots[k]
		while _monsters.size() <= slot:
			_monsters.append(null)
		if k < owners.size() and owners[k] != null:
			_monsters[slot] = owners[k]


## Da collegare al segnale technique_upgrades_changed della squadra.
func on_technique_upgrades_changed(upgrades: Array) -> void:
	_upgrades = upgrades.duplicate(true)


## Da collegare al segnale monster_stages_changed della squadra (stadi da 0).
func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages.duplicate()


## Da collegare al segnale power_multipliers_changed della squadra.
func on_power_multipliers_changed(multipliers: PackedFloat32Array) -> void:
	_powers = multipliers.duplicate()


## Da collegare al segnale monster_values_changed della squadra: le dieci statistiche.
func on_monster_values_changed(monster: int, values: PackedFloat32Array) -> void:
	_values[monster] = values.duplicate()


## Da collegare al segnale passives_changed della squadra.
func on_passives_changed(passives: Array[PassiveData]) -> void:
	_passives = passives.duplicate()


## Da collegare al segnale fruits_changed della squadra: per mostro, i suoi FruitRecipe.Eaten.
func on_fruits_changed(fruits: Array) -> void:
	_fruits = fruits.duplicate(true)


## Da collegare al segnale monster_replaced della squadra (patto).
func on_monster_replaced(monster: int, data: MonsterData, _level: int, _passive: PassiveData) -> void:
	while _monsters.size() <= monster:
		_monsters.append(null)
	_monsters[monster] = data
	_line_shares.erase(monster)
	_trophies.erase(monster)


## Da collegare al segnale trophies_told della squadra (gipeto).
func on_trophies_told(monster: int, elements: Array[TypeData]) -> void:
	_trophies[monster] = elements


## Da collegare ai segnali ardor_changed, battery_changed, heartbeat_changed,
## burrow_charge_changed e hunger_changed della squadra.
func on_line_meter_changed(monster: int, value: float, maximum: float) -> void:
	_line_shares[monster] = clampf(value / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0


## Vita dei mostri (V9): da collegare al segnale monster_vitals_changed della Squadra.
func on_monster_vitals_changed(monster: int, max_life: float, defense_cut: float, magic_cut: float, _elements: Array[TypeData]) -> void:
	_vitals[monster] = [max_life, defense_cut, magic_cut]


## Da collegare ai segnali life_changed, monster_knocked_out e monster_revived di MonsterHealth.
func on_monster_life_changed(monster: int, life: float, _max_life: float) -> void:
	_life[monster] = life


func on_monster_knocked_out(monster: int) -> void:
	_down[monster] = true


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_down.erase(monster)


## Da collegare al segnale hp_changed del domatore.
func on_tamer_hp_changed(hp: int, max_hp: int) -> void:
	_tamer_hp = hp
	_tamer_max_hp = max_hp


## Da collegare al segnale focus_amount_changed del sistema Tempo.
func on_focus_amount_changed(amount: float, _maximum: float) -> void:
	_focus = amount


## Da collegare al segnale charge_changed dell'All-Out.
func on_all_out_charge_changed(charge: float, _maximum: float, _next_multiplier: float) -> void:
	_charge = charge


## Da collegare al segnale focus_gifted dei premi (mappa delle zone).
func on_focus_gifted(amount: float) -> void:
	_focus_bonus += amount


## Da collegare al segnale strength_changed della tana (mappa delle zone): quanto è
## forte adesso il boss, rispetto ai suoi dati.
func on_boss_strength_changed(life: float, damage: float) -> void:
	_boss_life = life
	_boss_damage = damage


## Da collegare ai segnali boss_drawn del sorteggio e notches_changed di quello che si sa del
## boss (mappa delle zone): contro chi, e quanti colpi di Squilibrio ha già preso.
func on_boss_drawn(boss: BossData) -> void:
	_boss = boss


func on_boss_notches_changed(count: int) -> void:
	_boss_notches = count


## Da collegare al segnale boss_floored del gigante (mappa delle zone): il duello
## comincia col boss a terra.
func on_boss_floored() -> void:
	_boss_floored = true


## Da collegare al segnale eyes_broken delle attività (mappa delle zone): nel duello
## l'attacco speciale è più debole.
func on_eyes_broken(ease_more: float) -> void:
	_special_ease = ease_more


## Da collegare ai segnali shell_broken, rage_broken e sleep_broken delle attività (mappa
## delle zone): cosa perde il boss (DuelSetup).
func on_shell_broken(element: TypeData) -> void:
	_boss_bare_to = element


func on_rage_broken() -> void:
	_boss_calm = true


func on_sleep_broken() -> void:
	_boss_sleeps = true


## Da collegare ai segnali relics_changed dei cimeli, mark_chosen della conferma della
## tana, stronghold_freed della guerra e pack_changed dei branchi (mappa delle zone).
func on_relics_changed(owned: Array[RelicData]) -> void:
	_relics = owned


func on_mark_chosen(element: TypeData) -> void:
	_relic_mark = element


func on_stronghold_freed(_index: int) -> void:
	_freed += 1


func on_stronghold_retaken(_index: int, _size: int) -> void:
	_freed -= 1


func on_pack_changed(count: int) -> void:
	_pack = count


## Da collegare al segnale all_out_gifted degli eventi (mappa delle zone): il duello
## comincia con l'All-Out pieno.
func on_all_out_gifted() -> void:
	_all_out_gift = true


## Da collegare al segnale fall_started di ZonesEntrance: il boss cade, e finita la scena c'è il duello.
## Intanto si comincia a leggerlo dal disco, così il passaggio è breve.
func on_fall_started() -> void:
	_on_eyes = true
	if not duel_scene.is_empty() and owner == get_tree().current_scene:
		ResourceLoader.load_threaded_request(duel_scene)


func _open_duel() -> Error:
	if _on_eyes:
		var ready_scene: PackedScene = ResourceLoader.load_threaded_get(duel_scene) as PackedScene
		if ready_scene != null:
			return get_tree().change_scene_to_packed(ready_scene)
	return get_tree().change_scene_to_file(duel_scene)


# Quello che c'è adesso sullo schermo; senza schermo (le prove) niente.
func _seen_now() -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	var seen: Image = get_viewport().get_texture().get_image()
	return ImageTexture.create_from_image(seen) if seen != null and not seen.is_empty() else null


## Da collegare al segnale boss_requested della partita: il tempo è scaduto.
func on_boss_requested(_elapsed: float) -> void:
	if _announced:
		return
	_announced = true
	# Dentro un'altra scena (partita automatica) o senza scena del duello non
	# si cambia scena: la partita finisce come prima.
	if duel_scene.is_empty() or config == null or owner != get_tree().current_scene:
		duel_skipped.emit()
		return
	pending = snapshot()
	pending.opens_on_eyes = _on_eyes
	_announce_left = LAST_LOOK if _on_eyes else maxf(config.entry_announce_seconds, 0.01)
	duel_announced.emit(_announce_left)


## La fotografia della squadra com'è adesso.
func snapshot() -> DuelSetup:
	var setup: DuelSetup = DuelSetup.new()
	var fighters: Array[DuelFighter] = []
	var team: PackedInt32Array = _field.duplicate()
	if _away >= 0 and not team.has(_away):
		team.append(_away)
	if team.is_empty():
		team = PackedInt32Array(range(_monsters.size()))
	for i: int in team:
		if i < _monsters.size() and _monsters[i] != null:
			fighters.append(_fighter_of(i))
	var outside: Array[DuelFighter] = []
	for i: int in _reserve:
		if i < _monsters.size() and _monsters[i] != null and not team.has(i):
			outside.append(_fighter_of(i))
	setup.reserve = outside
	setup.fighters = fighters
	setup.tamer_hp = _tamer_hp
	setup.tamer_max_hp = _tamer_max_hp
	setup.focus = _focus
	setup.focus_bonus = _focus_bonus
	# Troppa: il duello la riporta al suo massimo.
	setup.all_out_charge = INF if _all_out_gift else _charge
	setup.tamer_class = _tamer_class
	setup.tamer_look = _tamer_look
	setup.boss_life_multiplier = _boss_life
	setup.boss_damage_multiplier = _boss_damage
	setup.boss_starts_down = _boss_floored
	setup.boss = _boss
	setup.boss_notches = _boss_notches
	setup.special_ease = _special_ease
	setup.boss_bare_to = _boss_bare_to
	setup.boss_stays_calm = _boss_calm
	setup.boss_sleeps = _boss_sleeps
	setup.back_scene = back_scene
	setup.relics = _relics
	setup.relic_mark = _relic_mark
	setup.relic_freed = _freed
	setup.relic_pack = _pack
	return setup


# Il mostro i com'è adesso.
func _fighter_of(i: int) -> DuelFighter:
	var fighter: DuelFighter = DuelFighter.new()
	fighter.monster = _monsters[i]
	fighter.stage = clampi((_stages[i] if i < _stages.size() else 0) + 1, 1, 3)
	fighter.power_multiplier = _powers[i] if i < _powers.size() else 1.0
	fighter.values = _values.get(i, PackedFloat32Array())
	var moves: Array[TechniqueData] = []
	var factors: PackedFloat32Array = PackedFloat32Array()
	for k: int in _techniques.size():
		if k < _technique_slots.size() and _technique_slots[k] == i:
			moves.append(_techniques[k])
			factors.append(_damage_factor(k))
	fighter.moves = moves
	fighter.move_damage_factors = factors
	fighter.passive = _passives[i] if i < _passives.size() else null
	for eaten: FruitRecipe.Eaten in (_fruits[i] if i < _fruits.size() else []):
		fighter.fruits.append(eaten.fruit)
		if eaten.ripe:
			fighter.ripe.append(eaten.fruit)
	fighter.line_share = _line_shares.get(i, -1.0) as float
	if _trophies.has(i):
		# Anche le ossa che aveva prestato.
		fighter.trophies.assign(_trophies[i])
		if fighter.monster.duel_line != null:
			fighter.line_share = clampf(float(fighter.trophies.size()) / fighter.monster.duel_line.maximum, 0.0, 1.0)
	# Vita dei mostri (V9): vita e difese di adesso; chi è a terra entra con
	# vita 0 (il duello gliene dà una parte, knocked_out_entry_share).
	if _vitals.has(i):
		var vitals: Array = _vitals[i]
		fighter.max_life = vitals[0]
		fighter.defense_cut = vitals[1]
		fighter.magic_cut = vitals[2]
		fighter.life = 0.0 if _down.has(i) else (_life.get(i, -1.0) as float)
	return fighter


# Di quanto i potenziamenti presi in partita alzano il danno della tecnica k.
func _damage_factor(k: int) -> float:
	if k >= _upgrades.size() or move_upgrades == null:
		return 1.0
	var times: int = (_upgrades[k] as Dictionary).get(DAMAGE_UPGRADE, 0)
	if times <= 0:
		return 1.0
	for kind: MoveUpgradeData in move_upgrades.kinds:
		if kind.id == DAMAGE_UPGRADE:
			return 1.0 + kind.step * times
	return 1.0


## Il boss scritto con --boss=, o niente.
static func asked_boss() -> BossData:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--boss="):
			return load("res://data/bosses/%s.tres" % arg.trim_prefix("--boss=")) as BossData
	return null
