class_name SquadMixed
extends RefCounted
## Le mosse a due scheletri nella partita, la parte che riguarda la Squadra: chi ha in
## mano la fiamma (Pass the Torch), chi è affilato (Whetstone), la rincorsa dopo aver
## calpestato chi è steso (Stampede), chi colpisce ed esce dal campo (Hit and Run).
## È un pezzo della Squadra: i segnali sono i suoi. Quello che succede ai colpi e alle
## cose sul campo sta in CombatMixed.

## Quanto si aspetta, finito lo scatto, che il colpo di chi esce dica se ha preso.
const LEAVE_GRACE: float = 0.4


## La fiamma accesa: chi l'ha passata, di che elemento, quanto brucia, per quante mosse.
class Flame:
	var giver: int = -1
	var element: TypeData
	var strength: float = 1.0
	var uses: int = 0


## Uno che, colpito il nemico, va in riserva.
class Leaver:
	var entering: int = -1
	var technique: TechniqueData
	var struck: bool = false
	var waited: float = 0.0


var flame: Flame
## Nectar Theft: quanto varrà in più la prossima mossa di un compagno, e chi l'ha data.
var nectar: float = 0.0
var _nectar_giver: int = -1
var _squad: Squad
var _sharp: Dictionary[int, float] = {}
var _leavers: Dictionary[int, Leaver] = {}
## La riserva, e chi si è scelto di far entrare per ogni mossa.
var _reserve: PackedInt32Array = PackedInt32Array()
var _entrants: Dictionary[TechniqueData, int] = {}
## Chi è entrato con l'alterazione di Hit and Run: quanto vale in più la sua prima mossa.
var _fresh: Dictionary[int, float] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func advance(sim_delta: float) -> void:
	for monster: int in _sharp.keys():
		_sharp[monster] -= sim_delta
		if _sharp[monster] <= 0.0:
			_sharp.erase(monster)
			_tell_sharp()
	if sim_delta > 0.0:
		_update_leavers(sim_delta)


## La mossa slot del mostro sta per partire: prende la fiamma di un compagno, poi accende
## o affila lei. Arriva appena prima di technique_launched.
func launched(monster: int, slot: int, technique: TechniqueData) -> void:
	if _fresh.has(monster):
		_squad.technique_empowered.emit(slot, 1.0 + _fresh[monster])
		if technique.effect == TechniqueData.Effect.NEEDLE_STORM:
			_squad.on_needles_strengthened(slot, 1.0 + _fresh[monster])
		_fresh.erase(monster)
	if drinks(monster, technique):
		_squad.technique_empowered.emit(slot, 1.0 + nectar)
		if technique.effect == TechniqueData.Effect.NEEDLE_STORM:
			_squad.on_needles_strengthened(slot, 1.0 + nectar)
		_pour(-1, 0.0)
	if takes_flame(monster, technique, flame):
		_squad.flame_lent.emit(slot, flame.element, flame.strength)
		_squad.lend_storm(slot, flame.element, flame.strength)
		flame.uses -= 1
		if flame.uses <= 0:
			flame = null
		_tell_flame()
	if technique.flame_uses > 0:
		flame = lit_by(monster, technique)
		_tell_flame()
	if technique.sharpens():
		for mate: int in sharpened_by(monster, technique, _squad._world_positions[monster]):
			_sharp[mate] = maxf(_sharp.get(mate, 0.0), technique.duration)
		_tell_sharp()
	if technique.swaps_out:
		var entering: int = entrant(technique)
		if entering >= 0:
			var leaver: Leaver = Leaver.new()
			leaver.entering = entering
			leaver.technique = technique
			_leavers[monster] = leaver


# --- Pass the Torch ----------------------------------------------------------

static func lit_by(monster: int, technique: TechniqueData) -> Flame:
	var fire: Flame = Flame.new()
	fire.giver = monster
	fire.element = technique.type
	fire.strength = technique.affinity * technique.flame_share
	fire.uses = technique.flame_uses
	return fire


## Se la mossa del mostro brucerà con la fiamma fire: ci vuole un altro, e una mossa che ferisce.
static func takes_flame(monster: int, technique: TechniqueData, fire: Flame) -> bool:
	return fire != null and fire.giver != monster and technique.hurts()


func _tell_flame() -> void:
	_squad.flame_changed.emit(flame.giver if flame != null else -1, flame.uses if flame != null else 0)


# --- Nectar Theft -------------------------------------------------------------

## Se la mossa del mostro prende la forza bevuta: ci vuole un altro, e una mossa che ferisce.
func drinks(monster: int, technique: TechniqueData) -> bool:
	return nectar > 0.0 and monster != _nectar_giver and technique.hurts()


func _pour(giver: int, bonus: float) -> void:
	_nectar_giver = giver
	nectar = bonus
	_squad.nectar_changed.emit(giver, bonus)


static func nectar_note(bonus: float) -> String:
	return "Ha bevuto il nettare: +%d%%" % roundi(bonus * 100.0)


# --- Whetstone ---------------------------------------------------------------

## Chi è affilato lo resta di più.
func lengthen(seconds: float) -> void:
	for monster: int in _sharp:
		_sharp[monster] += seconds


func is_sharp(monster: int) -> bool:
	return _sharp.has(monster)


## Chi affila la mossa del mostro, lanciata da at: i compagni in piedi più vicini.
func sharpened_by(monster: int, technique: TechniqueData, at: Vector2) -> PackedInt32Array:
	if technique.sharpen_self:
		return PackedInt32Array([monster])
	var mates: Array = []
	for m: int in _squad.monsters.size():
		if m != monster and _in_play(m):
			mates.append([at.distance_squared_to(_squad._world_positions[m]), m])
	mates.sort()
	var out: PackedInt32Array = PackedInt32Array()
	for k: int in mini(mates.size(), technique.sharpen_count):
		out.append(mates[k][1])
	return out


func _in_play(m: int) -> bool:
	return not _squad._is_out(m) and not _squad._is_down(m) and _squad._arriving[m] == 0


func _tell_sharp() -> void:
	_squad.sharpened_changed.emit(PackedInt32Array(_sharp.keys()))


# --- Stampede ----------------------------------------------------------------

## L'orda dice che la mossa del mostro source ha calpestato altri nemici stesi: la
## rincorsa vale per quelli presi finora in questo lancio, e riparte da capo.
func reaped(source: int, reap: AttackInfo.Reap) -> void:
	if reap.gift == TechniqueData.ReapGift.NEXT_STRONGER and reap.given > 0.0:
		_pour(source, reap.given)
	if not reap.hastes() or reap.given <= 0.0:
		return
	var slot: int = _squad._techniques.find(reap.technique)
	for m: int in _squad.monsters.size():
		if _in_play(m):
			_squad._add_boost(m, slot, MonsterData.Stat.MOVE_SPEED, 1.0 + reap.given, reap.seconds, 1.0, source)
			_squad._add_boost(m, slot, MonsterData.Stat.ATTACK_SPEED, 1.0 + reap.given, reap.seconds, 1.0, source)


# --- Hit and Run -------------------------------------------------------------

## La riserva è cambiata.
func reserve_changed(reserve: PackedInt32Array) -> void:
	_reserve = reserve


## Chi può entrare adesso, nell'ordine della riserva: chi è a terra no.
func ready_reserve() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for m: int in _reserve:
		if not _squad._is_down(m) and _squad._arriving[m] == 0:
			out.append(m)
	return out


## Chi entrerà con questa mossa (-1 = nessuno: il mostro torna al suo posto).
func entrant(technique: TechniqueData) -> int:
	var ready: PackedInt32Array = ready_reserve()
	var chosen: int = _entrants.get(technique, -1)
	return chosen if ready.has(chosen) else ready[0] if not ready.is_empty() else -1


## Il giocatore vuole un altro al posto di quello di adesso.
func next_entrant(technique: TechniqueData) -> void:
	var ready: PackedInt32Array = ready_reserve()
	if ready.size() > 1:
		_entrants[technique] = ready[(ready.find(entrant(technique)) + 1) % ready.size()]


## Il colpo di source ha preso qualcuno.
func struck(source: int, technique: TechniqueData) -> void:
	if _leavers.has(source) and _leavers[source].technique == technique:
		_leavers[source].struck = true


# Chi ha finito lo scatto e non ha altre mosse in coda esce; se non ha preso nessuno resta.
func _update_leavers(sim_delta: float) -> void:
	for monster: int in _leavers.keys():
		var leaver: Leaver = _leavers[monster]
		if _squad._is_down(monster) or _squad._is_out(monster) or _squad._run_over:
			_leavers.erase(monster)
			continue
		if _squad._dashing[monster] == 1 or _squad._queued_count(monster) > 0:
			continue
		if not leaver.struck:
			leaver.waited += sim_delta
			if leaver.waited > LEAVE_GRACE:
				_leavers.erase(monster)
			continue
		_leavers.erase(monster)
		var entering: int = leaver.entering if ready_reserve().has(leaver.entering) else entrant(leaver.technique)
		if entering < 0:
			continue
		if leaver.technique.swap_boost > 0.0:
			_fresh[entering] = leaver.technique.swap_boost
		_squad.slipped_out.emit(monster, entering, leaver.technique.swap_recharge_times)


## Quanto vale in più la prima mossa di chi è appena entrato (0 = niente).
func fresh_bonus(monster: int) -> float:
	return _fresh.get(monster, 0.0)


# --- Tutte -------------------------------------------------------------------

## Il mostro va via dal campo, o arriva una creatura nuova al suo posto.
func forget(monster: int) -> void:
	_fresh.erase(monster)
	_leavers.erase(monster)
	if _sharp.erase(monster):
		_tell_sharp()


## Cosa cambierà di questa mossa, da leggere mentre si mira ("" = niente). fire è la
## fiamma come sarà a quel punto della coda, sharp chi sarà affilato.
func note_for(monster: int, technique: TechniqueData, from: Vector2, fire: Flame, sharp: Dictionary) -> String:
	var said: PackedStringArray = PackedStringArray()
	if technique.swaps_out:
		var entering: int = entrant(technique)
		if entering < 0:
			said.append("Nessuno in riserva: resta in campo")
		else:
			said.append("Poi entra %s%s" % [_name(entering), "  ·  G: un altro" if ready_reserve().size() > 1 else ""])
	if technique.sharpens():
		var names: PackedStringArray = PackedStringArray()
		for mate: int in sharpened_by(monster, technique, from):
			names.append(_name(mate))
		said.append("Affila %s" % " e ".join(names) if not names.is_empty() else "Nessun compagno da affilare")
	if takes_flame(monster, technique, fire):
		said.append("Ha la fiamma: lascia anche la bruciatura")
	if technique.hurts() and sharp.has(monster) and not technique.ignores_resistance:
		said.append("Affilato: le resistenze non contano")
	if _fresh.has(monster):
		said.append("Appena entrato: +%d%%" % roundi(_fresh[monster] * 100.0))
	return "  ·  ".join(said)


func sharp_now() -> Dictionary:
	return _sharp.duplicate()


func _name(monster: int) -> String:
	return _squad.monsters[monster].name_at(_squad._stage[monster])
