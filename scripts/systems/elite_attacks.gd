class_name EliteAttacks
extends Node
## Sistema Attacchi degli élite (fase 3, passo E3): l'élite usa contro il
## domatore le tecniche della sua linea (EnemyData.elite_techniques), a turno,
## con l'area segnata a terra un attimo prima, così si può schivare (deciso da
## Davide il 2026-12-03).
## Ogni elite_attack_interval secondi di gioco l'élite sceglie la prossima
## tecnica che arriva fino al domatore (a turno, ma salta quella che da lì non
## ci arriva: tocca a lei la volta dopo) e la mira verso di lui (o verso dove
## sta andando): l'area resta segnata per elite_telegraph_seconds, poi il colpo
## parte e fa danno al domatore solo se è ancora dentro. I colpi degli élite
## non toccano i nemici (nemmeno l'élite stesso): qui non si chiede mai danno
## all'orda. A terra, stordito, terrorizzato o morto, l'élite non attacca, e il
## colpo che stava caricando si perde. Unica eccezione: il pestone del Colosso della brughiera (ZonesHorde).
## Vita dei mostri (passo V3): il colpo ferisce anche i mostri della squadra
## che sono dentro l'area quando parte (non la talpa sotto terra); il danno lo
## toglie MonsterHealth (segnale monster_struck).
## L'élite vive negli array dell'orda: qui si sa di lui solo dai segnali
## (elite_spawned, elites_changed). Tutto scorre in secondi di gioco (sim_speed).

## Un élite ha cominciato un attacco: l'area è segnata a terra per "seconds"
## secondi di gioco. attack: numero dell'attacco; elite: numero dell'élite.
## Le aree sono una o più della stessa forma: per ognuna a[k] e b[k] come nei
## colpi delle tecniche (CIRCLE: a = b = centro, size = raggio; LINE: da a a b,
## size = larghezza; CONE: a = punta, b = centro del bordo lontano, size =
## apertura in gradi).
signal attack_telegraphed(attack: int, elite: int, technique: TechniqueData, shape: TechniqueData.Shape, a: PackedVector2Array, b: PackedVector2Array, size: float, seconds: float)
## Il colpo è partito. color: il colore degli effetti (la scala dei nemici).
## hit_tamer: il domatore era dentro l'area.
signal attack_landed(attack: int, elite: int, technique: TechniqueData, shape: TechniqueData.Shape, a: PackedVector2Array, b: PackedVector2Array, size: float, color: Color, hit_tamer: bool)
## L'attacco non parte più: l'élite è andato a terra, è stato stordito o
## terrorizzato, o è morto mentre caricava.
signal attack_cancelled(attack: int, elite: int)
signal attack_postponed(attack: int, seconds: float)
## Il colpo ha preso il domatore: da collegare a take_damage del domatore,
## come il tamer_hit dell'orda.
signal tamer_hit(damage: float)
## Vita dei mostri (passo V3): il colpo ha preso un mostro della squadra che
## era dentro l'area. damage: prima di debolezze e difese (le fa MonsterHealth);
## attack_type: l'elemento della mossa; physical: se lo para la Difesa.
## Da collegare a on_monster_struck di MonsterHealth.
signal monster_struck(monster: int, damage: float, attack_type: TypeData, physical: bool)
## Vita dei mostri (passo V4): l'attacco "attack" ha come bersaglio il mostro
## "monster" (active vero quando l'area viene segnata, falso quando il colpo
## parte o si perde). Per il segno sopra la sua testa (TargetMarks).
signal monster_targeted(monster: int, attack: int, active: bool)
## Salta su! (pipistrello): carrier porta via mate dall'attacco che sta per abbattersi, in to.
signal mate_hopped(carrier: int, mate: int, to: Vector2)
## La testa finta del diavolo spinoso monster ha preso il colpo dell'élite, al posto di chi aveva accanto.
signal head_struck(monster: int, elite: int)
## Aria buona: la campana di monster si è presa il colpo, e si rompe.
signal bell_struck(monster: int)
## Il colpo di un élite ha preso il castello del granchio monster.
signal castle_struck(monster: int)
## Mai dove pensi: il colpo dell'élite elite è andato a vuoto contro monster, che era per aria.
signal blow_dodged(monster: int, elite: int)
## Il colpo di un élite ha preso il pezzo id di monster (planaria).
signal piece_struck(monster: int, id: int, damage: float, attack_type: TypeData, physical: bool)

## Quanto prima dell'impatto, in secondi di gioco.
const HOP_LEAD: float = 0.35

@export var config: EliteAttacksConfig
## Per non mirare troppo lontano: la velocità stimata del domatore non supera
## la sua velocità massima.
@export var tamer_data: TamerData
## La mappa con gli ostacoli: l'area segnata finisce dove l'élite può arrivare davvero (vuoto =
## arriva dove mira).
@export var map_shape: MapShape
## Per sapere a cosa resiste chi si mette in mezzo (Ci penso io).
@export var type_chart: TypeChart

var _sim_speed: float = 1.0
var _tamer_pos: Vector2 = Vector2.ZERO
var _last_tamer_pos: Vector2 = Vector2.ZERO
var _tamer_velocity: Vector2 = Vector2.ZERO
## Dove sono i mostri della squadra, e chi è sotto terra (la talpa: lì sotto i
## colpi degli élite non la prendono).
var _monster_pos: PackedVector2Array = PackedVector2Array()
var _underground: Dictionary = {}
## Chi è a terra (KO): non si mira (lo dice MonsterHealth).
var _knocked_out: Dictionary = {}
## Per stimare dove sta andando ogni mostro (come per il domatore).
var _last_monster_pos: PackedVector2Array = PackedVector2Array()
var _monster_velocity: PackedVector2Array = PackedVector2Array()
var _positions_sim_delta: float = 0.0
var _attack_serial: int = 0
## Provocatore: mostro -> per quanti secondi di gioco ancora lo mirano tutti.
var _taunts: Dictionary[int, float] = {}
## Luce amara: élite -> [il mostro che non vuole più mirare, per quanto, fin dove sta chi gli è accanto].
var _bitter: Dictionary[int, Array] = {}
## Bluff: mostro -> per quanti secondi di gioco nessuno lo mira.
var _bluffs: Dictionary[int, float] = {}
## La testa finta del diavolo spinoso: mostro -> [dov'è, fin dove protegge, quanti morsi può prendere].
var _heads: Dictionary[int, Array] = {}
## Chi si mette in mezzo, e fin dove; e gli elementi di ogni mostro.
## Salta su!: chi può farlo: [ogni quanto, quanto manca].
var _hops: Dictionary[int, Vector2] = {}
var _covers: Dictionary[int, float] = {}
var _elements: Dictionary = {}
## numero dell'élite -> stato (vedi _new_state).
var _elites: Dictionary = {}


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	# Dove sta andando il domatore (in unità al secondo di gioco).
	if sim_delta > 0.0:
		_tamer_velocity = (_tamer_pos - _last_tamer_pos) / sim_delta
		if tamer_data != null:
			_tamer_velocity = _tamer_velocity.limit_length(tamer_data.move_speed)
	_last_tamer_pos = _tamer_pos
	_positions_sim_delta += sim_delta
	for monster: int in _taunts.keys():
		_taunts[monster] -= sim_delta
		if _taunts[monster] <= 0.0:
			_taunts.erase(monster)
	for monster: int in _bluffs.keys():
		_bluffs[monster] -= sim_delta
		if _bluffs[monster] <= 0.0:
			_bluffs.erase(monster)
	for id: int in _bitter.keys():
		_bitter[id][1] -= sim_delta
		if _bitter[id][1] <= 0.0 or not _elites.has(id):
			_bitter.erase(id)
	for carrier: int in _hops:
		_hops[carrier].y -= sim_delta
	for id: int in _elites.keys():
		var state: Dictionary = _elites[id]
		var kind: EnemyData = state["kind"]
		if state["downed"] or state["held"] or _quiet.has(id):
			continue
		if state["attack"] >= 0:
			state["left"] -= sim_delta
			if not _hops.is_empty() and state["left"] <= HOP_LEAD:
				_hop_out(state)
			if state["left"] <= 0.0:
				_land(id, state)
			continue
		state["cooldown"] -= sim_delta
		if state["cooldown"] <= 0.0:
			state["cooldown"] = 0.0
			_try_attack(id, state, kind)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)


## Da collegare al segnale monster_positions_changed della Squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	# Dove sta andando ogni mostro, dal tempo di gioco passato dall'ultima volta.
	_monster_velocity.resize(positions.size())
	for m: int in positions.size():
		if m < _last_monster_pos.size() and _positions_sim_delta > 0.0:
			_monster_velocity[m] = (positions[m] - _last_monster_pos[m]) / _positions_sim_delta
		else:
			_monster_velocity[m] = Vector2.ZERO
	_last_monster_pos = positions
	_positions_sim_delta = 0.0
	_monster_pos = positions


## Da collegare ai segnali monster_knocked_out e monster_revived di
## MonsterHealth: un mostro a terra non si sceglie come bersaglio.
func on_monster_knocked_out(monster: int) -> void:
	_knocked_out[monster] = true


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_knocked_out.erase(monster)

## La riserva (R3): chi è in campo, dal segnale field_changed della riserva
## (vuoto = tutti). Chi è fuori si salta.
var _field: PackedInt32Array = PackedInt32Array()


## Da collegare al segnale field_changed della riserva.
func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field


## Da collegare al segnale elite_damaged_by dell'orda: quanto danno ogni
## mostro ha fatto a ogni élite (per scegliere chi mirare).
func on_elite_damaged_by(id: int, source: int, amount: float) -> void:
	if not _elites.has(id) or source < 0:
		return
	var dealt_by: Dictionary = _elites[id]["dealt_by"]
	dealt_by[source] = (dealt_by.get(source, 0.0) as float) + amount


## Da collegare al segnale burrow_changed della Squadra.
func on_burrow_changed(monster: int, underground: bool, _position: Vector2) -> void:
	if underground:
		_underground[monster] = true
	else:
		_underground.erase(monster)


## Da collegare al segnale elite_spawned dell'orda.
func on_elite_spawned(id: int, kind: EnemyData, at: Vector2) -> void:
	if kind.elite_techniques.is_empty():
		return  # un élite senza tecniche non attacca
	_elites[id] = {
		"kind": kind,
		"pos": at,
		"downed": false,
		"held": false,  # stordito, terrorizzato o confuso
		"dealt": 1.0,  # quanto vale il suo danno (corrotto: di più; indebolito: di meno)
		"cooldown": kind.elite_attack_interval,
		"next": 0,  # la prossima tecnica da provare, a turno
		"attack": -1,  # l'attacco in carica (-1 = nessuno)
		"technique": null,
		"shape": TechniqueData.Shape.CIRCLE,
		"a": PackedVector2Array(),
		"b": PackedVector2Array(),
		"size": 0.0,
		"left": 0.0,
		"dealt_by": {},  # mostro -> danno che gli ha fatto (vita dei mostri, V4)
		"count": 0,  # attacchi partiti finora (per "uno su tre")
		"target": -1,  # il mostro mirato dall'attacco in carica (-1 = il domatore)
	}


## Da collegare al segnale elites_changed dell'orda: dove sono gli élite vivi
## e chi è a terra, stordito o terrorizzato. Chi non c'è più è morto.
func on_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, _hps: PackedFloat32Array, _max_hps: PackedFloat32Array, _staggers: PackedInt32Array, _stagger_maxes: PackedInt32Array, downed: PackedByteArray, _heights: PackedFloat32Array, held: PackedByteArray) -> void:
	var alive: Dictionary = {}
	for n: int in ids.size():
		var id: int = ids[n]
		alive[id] = true
		if not _elites.has(id):
			continue
		var state: Dictionary = _elites[id]
		state["pos"] = positions[n]
		var down: bool = downed[n] == 1
		if down and not state["downed"]:
			# Appena andato a terra: il colpo in carica si perde, e rialzato
			# aspetta di nuovo un giro intero.
			_cancel(id, state)
			state["cooldown"] = (state["kind"] as EnemyData).elite_attack_interval
		state["downed"] = down
		# Stordito, terrorizzato o confuso: come a terra, il colpo in carica si perde e,
		# quando torna libero, aspetta di nuovo un giro intero.
		var stopped: bool = held[n] == 1
		if stopped and not state["held"]:
			_cancel(id, state)
			state["cooldown"] = (state["kind"] as EnemyData).elite_attack_interval
		state["held"] = stopped
	for id: int in _elites.keys():
		if not alive.has(id):
			_cancel(id, _elites[id])
			_elites.erase(id)


## Da collegare al segnale elites_dealt_changed dell'orda: quanto vale il
## danno di ogni élite per i suoi stati (corrotto, indebolito).
func on_elites_dealt_changed(ids: PackedInt32Array, multipliers: PackedFloat32Array) -> void:
	for n: int in ids.size():
		if _elites.has(ids[n]):
			_elites[ids[n]]["dealt"] = multipliers[n]


## Quanti attacchi sono in carica adesso (per le scene di prova).
func charging_count() -> int:
	var count: int = 0
	for state: Dictionary in _elites.values():
		if state["attack"] >= 0:
			count += 1
	return count


# Sceglie la prossima tecnica (a turno) che arriva fino al bersaglio e la
# mira. Il bersaglio è il domatore; un attacco su monster_target_every è il
# mostro che ha fatto più danno all'élite (vita dei mostri, V4): se nessun
# mostro gliene ha fatto, o nessuna tecnica arriva fino a lui, l'élite attacca
# il domatore e riprova col mostro all'attacco dopo. Se nessuna tecnica
# arriva al domatore, riprova al prossimo frame.
func _try_attack(id: int, state: Dictionary, kind: EnemyData) -> void:
	var taunter: int = _taunter(state["pos"])
	if taunter >= 0 and _start_attack(id, state, kind, _monster_pos[taunter], _lead_of(taunter), taunter):
		return
	var piece: Vector2 = _tempting(state["pos"])
	if piece.is_finite() and _start_attack(id, state, kind, piece, Vector2.ZERO, -1):
		return
	if _shuns(id, -1):
		# Luce amara: il domatore è nella luce. Cerca un mostro fuori, se no aspetta.
		var outside: int = _nearest_outside(id, state["pos"])
		if outside >= 0:
			_start_attack(id, state, kind, _monster_pos[outside], _lead_of(outside), outside)
		return
	var every: int = config.monster_target_every if config != null else 0
	if every > 0 and (state["count"] as int) % every == every - 1:
		var monster: int = _strongest_attacker(id, state)
		if monster >= 0:
			if _start_attack(id, state, kind, _monster_pos[monster], _lead_of(monster), monster):
				return
		# Niente mostro da mirare: attacca il domatore, e il prossimo resta del mostro.
		if _start_attack(id, state, kind, _tamer_pos, _tamer_velocity, -1):
			state["count"] = (state["count"] as int) - 1
		return
	_start_attack(id, state, kind, _tamer_pos, _tamer_velocity, -1)


func _lead_of(monster: int) -> Vector2:
	return _monster_velocity[monster] if monster < _monster_velocity.size() else Vector2.ZERO


## Da collegare al segnale elite_embittered della Squadra (Luce amara).
func on_elite_embittered(elite: int, monster: int, seconds: float, radius: float) -> void:
	_bitter[elite] = [monster, seconds, radius]


# Se l'élite id non mira il mostro who (-1 = il domatore): è chi l'ha abbagliato, o gli sta accanto.
func _shuns(id: int, who: int) -> bool:
	if not _bitter.has(id):
		return false
	var light: int = _bitter[id][0]
	if light == who:
		return true
	if not _can_target(light):
		return false
	return (_tamer_pos if who < 0 else _monster_pos[who]).distance_to(_monster_pos[light]) <= _bitter[id][2]


# Il mostro più vicino ad at che l'élite id può ancora mirare (-1 = nessuno).
func _nearest_outside(id: int, at: Vector2) -> int:
	var best: int = -1
	for monster: int in _monster_pos.size():
		if _can_target(monster) and not _shuns(id, monster) and (best == -1 or at.distance_squared_to(_monster_pos[monster]) < at.distance_squared_to(_monster_pos[best])):
			best = monster
	return best


## Da collegare al segnale bluffed della Squadra (Bluff).
func on_bluffed(monster: int, seconds: float) -> void:
	_bluffs[monster] = seconds


## Da collegare ai segnali head_offered e head_gone della Squadra.
func on_head_offered(monster: int, at: Vector2, radius: float, bites: int, _sting: float, _affinity: float) -> void:
	_heads[monster] = [at, radius, bites]


func on_head_gone(monster: int) -> void:
	_heads.erase(monster)


## Da collegare al segnale pieces_placed della Squadra: i pezzi della planaria: [di chi, numero, dove, se si mirano prima].
func on_pieces_placed(places: Array[Array]) -> void:
	_pieces = places


var _pieces: Array[Array] = []


## Da collegare al segnale shelters_told della Squadra: le campane che riparano (Aria buona): [di chi, dove, raggio].
func on_shelters_told(shelters: Array[Array]) -> void:
	_shelters = shelters


var _shelters: Array[Array] = []


## Da collegare al segnale castles_told della Squadra: i castelli del granchio: [di chi, dove, quanto larghi].
func on_castles_told(castles: Array[Array]) -> void:
	_castles = castles


var _castles: Array[Array] = []


## Da collegare al segnale dodgers_told della Squadra: chi, adesso, fa andare a vuoto i colpi.
func on_dodgers_told(monsters: PackedInt32Array) -> void:
	_dodgers = monsters


## Da collegare al segnale watchers_changed della sfida (brughiera): chi guarda non si mira e non si colpisce.
func on_watchers_changed(monsters: PackedInt32Array) -> void:
	_watchers = monsters


## Da collegare al segnale elite_quieted dell'orda della brughiera: lo sfidante che aspetta, o scappa, non attacca.
func on_elite_quieted(elite: int, active: bool) -> void:
	if not active:
		_quiet.erase(elite)
		return
	_quiet[elite] = true
	if _elites.has(elite):
		_cancel(elite, _elites[elite])


var _watchers: PackedInt32Array = PackedInt32Array()
var _quiet: Dictionary[int, bool] = {}


## Da collegare al segnale elite_blinded dell'orda: sbaglia il prossimo attacco.
func on_elite_blinded(elite: int) -> void:
	_blinded[elite] = true


var _dodgers: PackedInt32Array = PackedInt32Array()
var _blinded: Dictionary[int, bool] = {}


# Se una campana si prende il colpo che arriva a chi sta in at. broken ricorda quali, per questo colpo.
func _bell_takes(at: Vector2, broken: Dictionary[int, bool]) -> bool:
	for bell: Array in _shelters:
		if at.distance_to(bell[1]) <= bell[2]:
			broken[bell[0]] = true
			return true
	return false


# Il pezzo che l'élite in at mira prima di tutti (Quale sono io?; INF = nessuno).
func _tempting(at: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	for piece: Array in _pieces:
		if piece[3] and (not best.is_finite() or at.distance_squared_to(piece[2]) < at.distance_squared_to(best)):
			best = piece[2]
	return best


# Se una testa finta si prende il colpo che sta per arrivare in at a who (-1 = il domatore). saves ricorda chi l'ha già
# preso: lo stesso colpo si paga una volta sola.
func _head_takes(at: Vector2, who: int, saves: Dictionary[int, bool]) -> bool:
	for monster: int in _heads:
		var head: Array = _heads[monster]
		if monster != who and (saves.has(monster) or head[2] > 0) and at.distance_to(head[0]) <= head[1]:
			saves[monster] = true
			return true
	return false


## Da collegare al segnale taunted della Squadra (Provocatore).
func on_taunted(monster: int, seconds: float) -> void:
	_taunts[monster] = seconds


# Chi sta provocando, fra quelli che si possono mirare: il più vicino a at (-1 = nessuno).
func _taunter(at: Vector2) -> int:
	var best: int = -1
	for monster: int in _taunts:
		if _can_target(monster) and (best == -1 or at.distance_squared_to(_monster_pos[monster]) < at.distance_squared_to(_monster_pos[best])):
			best = monster
	return best


## Da collegare al segnale active_passives_changed della Squadra.
func on_attack_delayed(attack: int, seconds: float) -> void:
	for state: Dictionary in _elites.values():
		if state["attack"] == attack:
			state["left"] = (state["left"] as float) + seconds
			attack_postponed.emit(attack, seconds)


func on_passives_changed(passives: Array[PassiveData]) -> void:
	_covers.clear()
	for carrier: int in _hops.keys():
		if carrier >= passives.size() or passives[carrier] == null or passives[carrier].effect != PassiveData.Effect.HOP_ON:
			_hops.erase(carrier)
	for monster: int in passives.size():
		if passives[monster] != null and passives[monster].effect == PassiveData.Effect.HOP_ON and not _hops.has(monster):
			_hops[monster] = Vector2(passives[monster].interval, 0.0)
		if passives[monster] != null and passives[monster].effect == PassiveData.Effect.COVERS:
			_covers[monster] = passives[monster].radius


## Da collegare al segnale monster_vitals_changed della Squadra: gli elementi di ognuno.
func on_monster_vitals_changed(monster: int, _max_life: float, _defense_cut: float, _magic_cut: float, elements: Array[TypeData]) -> void:
	_elements[monster] = elements


# Chi prende il colpo al posto del mostro mirato: vicino a lui, resiste, e la mossa ci arriva
# (-1 = nessuno).
func _cover_for(monster: int, technique: TechniqueData, from: Vector2) -> int:
	if monster < 0 or type_chart == null or _covers.has(monster):
		return -1
	for cover: int in _covers:
		if _can_target(cover) and _monster_pos[cover].distance_to(_monster_pos[monster]) <= _covers[cover] and from.distance_to(_monster_pos[cover]) <= _reach(technique) \
				and type_chart.matchup(technique.type, _elements.get(cover, [] as Array[TypeData])) < 0:
			return cover
	return -1


# Salta su!: l'attacco sta per abbattersi. Chi è pronto porta fuori un compagno che c'è dentro.
func _hop_out(state: Dictionary) -> void:
	for mate: int in _monster_pos.size():
		if not _can_target(mate) or not inside(state["shape"], state["a"], state["b"], state["size"], _monster_pos[mate]):
			continue
		for carrier: int in _hops:
			if carrier == mate or _hops[carrier].y > 0.0 or not _can_target(carrier):
				continue
			var to: Vector2 = _way_out(state, _monster_pos[mate])
			if to.is_finite():
				_hops[carrier].y = _hops[carrier].x
				mate_hopped.emit(carrier, mate, to)
				return


# Il punto più vicino a from fuori dall'attacco, con un po' di margine (INF = troppo grande).
func _way_out(state: Dictionary, from: Vector2) -> Vector2:
	var cone: bool = state["shape"] == TechniqueData.Shape.CONE
	for step: int in 7:
		for turn: int in 12:
			var spot: Vector2 = from + Vector2.from_angle((_tamer_pos - from).angle() + TAU * turn / 12) * (1.5 + step)
			if map_shape != null and not map_shape.is_free(spot, false):
				continue
			if not inside(state["shape"], state["a"], state["b"], (state["size"] as float) + (24.0 if cone else 1.0), spot):
				return spot
	return Vector2.INF


# Un mostro si può mirare se è in campo, in piedi e non sotto terra.
func _can_target(monster: int) -> bool:
	if _bluffs.has(monster) or _watchers.has(monster):
		return false
	return monster < _monster_pos.size() and not _knocked_out.has(monster) and not _underground.has(monster) and not ReserveSystem.is_out(_field, monster)


# Prova a far partire un attacco verso "target" (che si muove a "velocity"):
# falso se nessuna tecnica ci arriva. monster: il mostro mirato (-1 = il domatore).
func _start_attack(id: int, state: Dictionary, kind: EnemyData, target: Vector2, velocity: Vector2, monster: int) -> bool:
	var techniques: Array[TechniqueData] = kind.elite_techniques
	var from: Vector2 = state["pos"]
	var distance: float = from.distance_to(target)
	for step: int in techniques.size():
		var index: int = (state["next"] + step) % techniques.size()
		var technique: TechniqueData = techniques[index]
		if technique == null or distance > _reach(technique):
			continue
		var aim: Vector2 = target + velocity * kind.elite_aim_lead_seconds
		var cover: int = _cover_for(monster, technique, from)
		if cover >= 0:
			monster = cover
			aim = _monster_pos[cover]
		_aim(state, technique, from, aim)
		# Contro un ostacolo non ha dove caricare: come una tecnica che non ci arriva.
		if map_shape != null and _is_charge(technique) and from.distance_to(state["b"][0]) < config.min_charge_run:
			continue
		state["next"] = index + 1
		_attack_serial += 1
		state["attack"] = _attack_serial
		state["technique"] = technique
		state["left"] = kind.elite_telegraph_seconds
		state["count"] = (state["count"] as int) + 1
		state["target"] = monster
		attack_telegraphed.emit(state["attack"], id, technique, state["shape"], state["a"], state["b"], state["size"], kind.elite_telegraph_seconds)
		if monster >= 0:
			monster_targeted.emit(monster, state["attack"], true)
		return true
	return false


# Il mostro che ha fatto più danno a questo élite, fra quelli che si possono
# mirare (non a terra, non sotto terra). -1 se nessuno gliene ha fatto.
func _strongest_attacker(id: int, state: Dictionary) -> int:
	var best: int = -1
	var best_damage: float = 0.0
	var dealt_by: Dictionary = state["dealt_by"]
	for monster: int in dealt_by:
		if not _can_target(monster) or _shuns(id, monster):
			continue
		var amount: float = dealt_by[monster]
		if amount > best_damage:
			best_damage = amount
			best = monster
	return best


# Fin dove arriva una tecnica dall'élite: oltre, non la usa.
static func _reach(technique: TechniqueData) -> float:
	match technique.shape:
		TechniqueData.Shape.CIRCLE, TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			return technique.attack_range
	# Senza mira: il cerchio attorno all'élite (Thunderhead: quello in cui cadono i fulmini).
	return technique.radius


## Vero se la tecnica sposta l'élite fino al punto del colpo: un balzo o una carica.
static func moves_elite(technique: TechniqueData) -> bool:
	return technique.dash_speed > 0.0 and (technique.effect == TechniqueData.Effect.LEAP_AND_BURN or _is_charge(technique))


static func _is_charge(technique: TechniqueData) -> bool:
	return technique.effect == TechniqueData.Effect.DASH or technique.effect == TechniqueData.Effect.DASH_AND_BURN


# Le aree dell'attacco, dalla forma della tecnica. Sulla mappa balzi e cariche finiscono dove
# l'élite può arrivare, e linee e coni al bordo; le altre aree restano dove sono mirate, anche
# sopra acqua e rocce (deciso da Davide).
func _aim(state: Dictionary, technique: TechniqueData, from: Vector2, aim: Vector2) -> void:
	var a: PackedVector2Array = PackedVector2Array()
	var b: PackedVector2Array = PackedVector2Array()
	var shape: TechniqueData.Shape = technique.shape
	var size: float = technique.radius
	var toward: Vector2 = aim - from
	var direction: Vector2 = toward.normalized() if toward.length_squared() > 0.0001 else Vector2.RIGHT
	var scatter: bool = config.scatter_strikes > 1 and technique.hit_radius > 0.0 \
			and (technique.effect == TechniqueData.Effect.BOLT_RAIN or technique.effect == TechniqueData.Effect.CRYSTAL_RAIN)
	match shape:
		TechniqueData.Shape.LINE:
			a.append(from)
			b.append(from + direction * technique.attack_range)
			size = technique.width
		TechniqueData.Shape.CONE:
			a.append(from)
			b.append(from + direction * technique.attack_range)
			size = technique.angle_degrees
		_:
			# Cerchi: sul punto mirato (non oltre la gittata) o, senza mira,
			# attorno all'élite. Thunderhead cade attorno al domatore.
			var center: Vector2 = from + toward.limit_length(technique.attack_range)
			if shape == TechniqueData.Shape.NO_AIM:
				center = aim if technique.effect == TechniqueData.Effect.BOLT_RAIN else from
			shape = TechniqueData.Shape.CIRCLE
			if scatter:
				size = technique.hit_radius
				var spread: float = maxf(technique.radius - size, 0.0)
				var count: int = config.scatter_strikes
				var turn: float = _attack_serial * 1.1  # ogni attacco sparso un po' diverso
				for k: int in count:
					var point: Vector2 = center
					if k > 0:
						point += Vector2.from_angle(turn + k * 2.39996) * spread * sqrt(float(k) / (count - 1))
					a.append(point)
					b.append(point)
			else:
				a.append(center)
				b.append(center)
	if map_shape != null and (moves_elite(technique) or shape != TechniqueData.Shape.CIRCLE):
		var floats: bool = (state["kind"] as EnemyData).is_floating()
		for k: int in a.size():
			var points: PackedVector2Array = LaunchForecast.kept(technique, from, a[k], b[k], map_shape, floats)
			a[k] = points[0]
			b[k] = points[1]
	state["shape"] = shape
	state["a"] = a
	state["b"] = b
	state["size"] = size


# Il colpo parte: danno al domatore solo se è ancora dentro.
func _land(id: int, state: Dictionary) -> void:
	var kind: EnemyData = state["kind"]
	var saves: Dictionary[int, bool] = {}
	var broken: Dictionary[int, bool] = {}
	var blind: bool = _blinded.erase(id)
	var hit: bool = not blind and inside(state["shape"], state["a"], state["b"], state["size"], _tamer_pos) and not _head_takes(_tamer_pos, -1, saves) and not _bell_takes(_tamer_pos, broken)
	var attack: int = state["attack"]
	state["attack"] = -1
	state["cooldown"] = kind.elite_attack_interval
	_end_target(state, attack)
	var color: Color = config.strike_element.color if config.strike_element != null else Color.WHITE
	attack_landed.emit(attack, id, state["technique"], state["shape"], state["a"], state["b"], state["size"], color, hit)
	var damage: float = kind.elite_attack_damage * (state["dealt"] as float)
	if blind:
		return
	if hit:
		tamer_hit.emit(damage)
	# Vita dei mostri: anche i mostri dentro l'area prendono il colpo.
	var technique: TechniqueData = state["technique"]
	for m: int in _monster_pos.size():
		if ReserveSystem.is_out(_field, m):
			continue
		if _underground.has(m) or _watchers.has(m):
			continue
		if _dodgers.has(m) and inside(state["shape"], state["a"], state["b"], state["size"], _monster_pos[m]):
			blow_dodged.emit(m, id)
			continue
		if inside(state["shape"], state["a"], state["b"], state["size"], _monster_pos[m]) and not _head_takes(_monster_pos[m], m, saves) and not _bell_takes(_monster_pos[m], broken):
			monster_struck.emit(m, damage, technique.type, technique.is_physical())
	for piece: Array in _pieces.duplicate():
		if inside(state["shape"], state["a"], state["b"], state["size"], piece[2]) and not _head_takes(piece[2], piece[0], saves) and not _bell_takes(piece[2], broken):
			piece_struck.emit(piece[0], piece[1], damage, technique.type, technique.is_physical())
	for castle: Array in _castles.duplicate():
		if _touches(state, castle[1], castle[2]):
			castle_struck.emit(castle[0])
	for monster: int in saves:
		head_struck.emit(monster, id)
	for monster: int in broken:
		_shelters = _shelters.filter(func(bell: Array) -> bool: return bell[0] != monster)
		bell_struck.emit(monster)


func _cancel(id: int, state: Dictionary) -> void:
	if state["attack"] < 0:
		return
	var attack: int = state["attack"]
	state["attack"] = -1
	_end_target(state, attack)
	attack_cancelled.emit(attack, id)


# Se il colpo prende una cosa tonda in at, larga radius: il suo centro, o un punto del bordo.
func _touches(state: Dictionary, at: Vector2, radius: float) -> bool:
	if inside(state["shape"], state["a"], state["b"], state["size"], at):
		return true
	return range(8).any(func(k: int) -> bool: return inside(state["shape"], state["a"], state["b"], state["size"], at + Vector2.from_angle(TAU * k / 8.0) * radius))


# L'attacco è partito o si è perso: il mostro mirato non lo è più.
func _end_target(state: Dictionary, attack: int) -> void:
	var monster: int = state["target"]
	state["target"] = -1
	if monster >= 0:
		monster_targeted.emit(monster, attack, false)


## Vero se il punto è dentro almeno una delle aree (stesse regole dei colpi
## delle tecniche; per il domatore conta il suo centro).
static func inside(shape: TechniqueData.Shape, a: PackedVector2Array, b: PackedVector2Array, size: float, point: Vector2) -> bool:
	for k: int in a.size():
		var rel: Vector2 = point - a[k]
		var span: Vector2 = b[k] - a[k]
		var length: float = span.length()
		var direction: Vector2 = span / length if length > 0.0001 else Vector2.RIGHT
		match shape:
			TechniqueData.Shape.LINE:
				var along: float = rel.dot(direction)
				if along >= 0.0 and along <= length and absf(rel.cross(direction)) <= size * 0.5:
					return true
			TechniqueData.Shape.CONE:
				var distance: float = rel.length()
				if distance <= length and (distance < 0.0001 or absf(direction.angle_to(rel)) <= deg_to_rad(size) * 0.5):
					return true
			_:
				if rel.length_squared() <= size * size:
					return true
	return false
