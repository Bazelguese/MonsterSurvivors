class_name MixedMovesTwoTest
extends MixedMovesTest
## La seconda serie delle mosse a due scheletri (docs/nuovo_sistema/mosse_miste_seconda_serie.md),
## ognuna con la sua alterazione, e le cinque mosse di prima il cui caso speciale adesso fa
## succedere qualcosa. Lanciate dalla squadra vera nell'arena.
## Scena: scenes/tests/test_mixed_moves_two.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, fiamma, pozza, fango, nettare, vento, scossa, schegge, capro,
##                   morso, masso, grazia, ariete o raggio
##   --shots=<cartella> fotografa ogni mossa mentre agisce (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const SECOND: Dictionary = {
	"fire/backdraft": ["agnello", "clamidosauro", "falena", "fregata", "furetto_mascherato", "grillo", "pescepalla"], "water/flash_flood": ["axolotl", "canocchia", "elefante", "medusa_ciclope", "ragno", "rana", "squalo"], "earth/mud_pack": ["elefante", "formica", "granchio", "lombrico", "talpa_geode"],
	"nature/nectar_theft": ["bruco", "cactus", "cavalluccio", "diavolo", "formica", "lumaca_felce", "upupa"], "air/crosswind": ["calamaro", "colibri_vortice", "leone", "rana", "scoiattolo", "sfinge"], "lightning/jump_start": ["barracuda", "geco", "ghepardo", "lemure", "lombrico", "lucciola", "rana_pescatrice"],
	"metal/shrapnel": ["bruco", "chitone", "istrice", "scorpione", "squalo", "tartaruga_cyborg", "vespa"], "corruption/scapegoat": ["coniglio", "cuculo", "falena", "lucciola", "planaria", "tasso_occhi"],
}
const SECOND_GROUPS: PackedStringArray = ["dati", "fiamma", "pozza", "fango", "nettare", "vento", "scossa", "schegge", "capro", "morso", "masso", "grazia", "ariete", "raggio"]
const SECOND_EXPECTED: int = 77
const DRAFT: String = "fire/backdraft"
const FLOOD: String = "water/flash_flood"
const MUD: String = "earth/mud_pack"
const NECTAR: String = "nature/nectar_theft"
const WIND: String = "air/crosswind"
const JUMP: String = "lightning/jump_start"
const SHARDS: String = "metal/shrapnel"
const GOAT: String = "corruption/scapegoat"
const BITE: String = "body/chomp"
const BOULDER: String = "earth/boulder_toss"
const GRACE: String = "metal/coup_de_grace"
const RAM: String = "body/battering_ram"
const BEAM: String = "body/eye_beam"
const HIT: String = "common/assalto"


func _moves() -> Dictionary:
	return SECOND


func _groups() -> PackedStringArray:
	return SECOND_GROUPS


func _expected() -> int:
	return SECOND_EXPECTED


func _known() -> Array:
	return SECOND.keys() + [HIT, "common/buca", BITE, BOULDER, GRACE, RAM, BEAM, TORCH, WAVE, ROOT]


# --- Backdraft ---

func _test_fiamma() -> void:
	var live: TechniqueData = _live(FERRET, DRAFT)
	var from: Vector2 = _at(FERRET)
	var i: int = _place(from + Vector2(4.5, 0.0), LIFE, true)
	var burning: int = _place(from + Vector2(-4.5, 0.0), LIFE, true)
	var near: int = _place(from + Vector2(-2.8, 0.2), LIFE, true)
	var far: int = _place(from + Vector2(0.0, live.radius + 3.0), LIFE, true)
	_burn(burning)
	await _launch(FERRET, DRAFT, from, from)
	await _frames(4)
	await _photo("risucchio")
	await _frames(40)
	_check(_horde._pos[i].distance_to(from) < 2.0 and _horde._pos[i].distance_to(from) > 0.5, "li tira a sé, senza passargli attraverso", _horde._pos[i].distance_to(from))
	_check(_horde._hp[i] > LIFE * 0.99 and _horde._state[i] == 0, "non ferisce e non manda a terra", [_horde._hp[i], _horde._state[i]])
	_check(_horde._status[i] & Horde.STATUS_BURN != 0 and _horde._status[near] & Horde.STATUS_BURN != 0, "chi arriva prende fuoco", [_horde._status[i], _horde._status[near]])
	_check(_horde._pos[far].distance_to(from) > live.radius + 2.0 and _horde._status[far] == 0, "chi è lontano resta dov'è", [_horde._pos[far].distance_to(from), _horde._status[far]])
	await _clear()
	# Chi bruciava accende chi sfiora per strada.
	from = _at(FERRET)
	burning = _place(from + Vector2(live.radius - 0.2, 0.0), LIFE, true)
	var beside: int = _place(from + Vector2(live.radius - 1.2, 0.6))
	_burn(burning)
	await _launch(FERRET, DRAFT, from, from)
	await _frames(30)
	_check(_horde._status[beside] & Horde.STATUS_BURN != 0, "chi bruciava accende chi gli sta accanto", _horde._status[beside])
	await _clear()
	_alter(FERRET, DRAFT)
	var at: Vector2 = from + Vector2(6.0, 0.0)
	i = _place(at + Vector2(3.0, 0.0), LIFE, true)
	await _launch(FERRET, DRAFT, at, at)
	await _frames(40)
	_check(_horde._pos[i].distance_to(at) < 2.0, "alterazione: li tira verso il punto scelto", _horde._pos[i].distance_to(at))
	await _clear()


# --- Flash Flood ---

func _test_pozza() -> void:
	var live: TechniqueData = _live(JELLY, FLOOD)
	var from: Vector2 = _at(JELLY)
	var at: Vector2 = from + Vector2(3.5, 0.0)
	var i: int = _place(at)
	await _launch(JELLY, FLOOD, from, from + Vector2(live.attack_range, 0.0))
	await _frames(20)
	await _photo("pozza")
	var hp: float = _horde._hp[i]
	_check(hp < LIFE and _marked_by(i, "water"), "l'onda ferisce e lascia il segno", [hp, _horde._mark[i]])
	_check(_combat._count_things() == 1, "la pozza è una cosa in campo", _combat._count_things())
	var later: int = _place(at + Vector2(0.5, 0.5))
	await _frames(30)
	_check(_marked_by(later, "water") and _horde._hp[later] == LIFE, "chi ci entra dopo è bagnato, senza ferirsi", [_horde._mark[later], _horde._hp[later]])
	var counts: Array = []
	for k: int in 4:
		await _launch(FERRET, HIT, at, at)
		await _frames(40)
		await _until(_marked_by.bind(i, "water"), 20)
		counts.append(_marked_by(i, "water"))
		await _ready_again(FERRET)
	_check(counts == [true, true, false, false], "dopo una reazione il segno torna: tre reazioni a testa", counts)
	await _frames(int(live.duration * 60.0))
	var dry: int = _place(at)
	await _frames(20)
	_check(_horde._mark[dry] == 0 and _combat._count_things() == 0, "dopo %.0f secondi si asciuga" % live.duration, [_horde._mark[dry], _combat._count_things()])
	await _clear()
	_alter(JELLY, FLOOD)
	i = _place(at)
	await _launch(JELLY, FLOOD, from, from + Vector2(live.attack_range, 0.0))
	await _frames(20)
	await _launch(FERRET, HIT, at, at)
	await _frames(90)
	_check(_marked_by(i, "fire"), "alterazione: la pozza prende l'elemento dell'ultima mossa", _horde._mark[i])
	await _photo("pozza_di_fuoco")
	await _frames(int(live.duration * 60.0))
	await _clear()


# --- Mud Pack ---

func _test_fango() -> void:
	var live: TechniqueData = _live(FERRET, MUD)
	_health._set_life(JELLY, _health.max_life_of(JELLY) * 0.5)
	await _launch(FERRET, MUD, _at(JELLY), _at(JELLY))
	await _frames(3)
	await _photo("fango_mostro")
	_check(_near(_share(JELLY), 0.5 + live.heal_fraction, 0.01), "cura chi è stato scelto", _share(JELLY))
	var elite: int = _elite(_at(JELLY) + Vector2(6.0, 0.0))
	var close: int = _place(_at(JELLY) + Vector2(1.2, 0.0))
	await _frames(3)
	var had: float = _health.life_of(JELLY)
	var hit: float = _health.max_life_of(JELLY) * 0.2
	_horde._mixed.elite_landed(_horde._elite_id[elite])
	_health.on_monster_struck(JELLY, hit, null, true)
	await _frames(3)
	var first: float = had - _health.life_of(JELLY)
	_check(_horde._status[elite] & Horde.STATUS_UNBALANCED != 0 and _horde._status[close] & Horde.STATUS_UNBALANCED != 0, "chi l'ha dato e chi gli è vicino restano sbilanciati", [_horde._status[elite], _horde._status[close]])
	had = _health.life_of(JELLY)
	_health.on_monster_struck(JELLY, hit, null, true)
	var second: float = had - _health.life_of(JELLY)
	_check(_near(first / second, 1.0 - live.guard_share, 0.06), "il primo colpo fa la metà, il secondo passa intero", [first, second])
	_health.on_squad_healed()
	await _clear()
	# Sul domatore, coi nemici che lo toccano davvero.
	_tamer.on_heal_requested(1.0)
	await _launch(FERRET, MUD, _tamer_at(), _tamer_at())
	await _frames(3)
	var i: int = _place(_tamer_at() + Vector2(0.5, 0.0))
	await _until(func() -> bool: return _horde._status[i] & Horde.STATUS_UNBALANCED != 0, 300)
	await _photo("fango_domatore")
	_check(_horde._status[i] & Horde.STATUS_UNBALANCED != 0, "sul domatore: chi lo tocca resta sbilanciato", _horde._status[i])
	_check(_combat._guard == null, "e la crosta finisce lì", _combat._guard)
	_tamer.on_heal_requested(1.0)
	await _clear()
	_knock_out(BIRD)
	await _launch(FERRET, MUD, _at(JELLY), _at(JELLY))
	await _frames(3)
	_check(_health.is_down(BIRD), "non rialza nessuno")
	_health._revive(BIRD, false, 1.0)
	_health.on_squad_healed()
	await _clear()
	_alter(FERRET, MUD)
	_health._set_life(JELLY, _health.max_life_of(JELLY) * 0.5)
	await _launch(FERRET, MUD, _at(JELLY), _at(JELLY))
	await _frames(3)
	had = _health.life_of(JELLY)
	_check(_near(_share(JELLY), 0.5, 0.001), "alterazione: non cura", _share(JELLY))
	for k: int in 2:
		_health.on_monster_struck(JELLY, hit * 0.5, null, true)
	_check(_near((had - _health.life_of(JELLY)) / second, 1.0 - live.guard_share, 0.06), "ma regge due colpi", [had - _health.life_of(JELLY), second])
	_health.on_squad_healed()
	await _clear()


# --- Nectar Theft ---

func _test_nettare() -> void:
	var live: TechniqueData = _live(FERRET, NECTAR)
	var from: Vector2 = _at(FERRET)
	var at: Vector2 = from + Vector2(2.5, 0.0)
	var i: int = _place(at)
	await _launch(JELLY, HIT, at, at)
	var usual: float = await _big_hit(i)
	await _clear()
	i = _place(at)
	await _launch(FERRET, NECTAR, from, from + Vector2(live.attack_range, 0.0))
	await _frames(10)
	_check(_horde._hp[i] < LIFE and _squad._mixed.nectar == 0.0 and _horde._status[i] == 0, "senza indeboliti è una puntura e basta", [_horde._hp[i], _squad._mixed.nectar])
	await _ready_again(FERRET)
	var weak: PackedInt32Array = [i]
	for k: int in 2:
		weak.append(_place(at + Vector2(0.0, 0.8 - 1.6 * k)))
	for k: int in weak:
		_weaken(k)
	await _launch(FERRET, NECTAR, from, from + Vector2(live.attack_range, 0.0))
	await _photo("nettare")
	await _frames(10)
	_check(_near(_squad._mixed.nectar, live.reap_each * 3.0, 0.005), "tre indeboliti: +%d%% alla prossima mossa" % roundi(live.reap_each * 300.0), _squad._mixed.nectar)
	_check(Array(weak).all(func(k: int) -> bool: return _horde._status[k] & Horde.STATUS_WEAKENED != 0), "e restano indeboliti")
	_check(_marked("nectar") == [JELLY, BIRD] and _wheel.tab_note(JELLY).begins_with("NETTARE") and _wheel.tab_note(FERRET) == "", "si vede sui compagni e nella lista", [_marked("nectar"), _wheel.tab_note(JELLY)])
	var given: float = _squad._mixed.nectar
	await _launch(FERRET, HIT, at, at)
	await _frames(30)
	_check(_squad._mixed.nectar == given, "una sua mossa non la prende", _squad._mixed.nectar)
	await _clear()
	i = _place(at)
	_squad._mixed._pour(FERRET, given)
	await _launch(JELLY, HIT, at, at)
	var full: float = await _big_hit(i)
	_check(_near(full / usual, 1.0 + given, 0.09) and _squad._mixed.nectar == 0.0 and _marked("nectar").is_empty(), "la medusa colpisce più forte, una volta", [usual, full, given])
	await _clear()
	for k: int in 6:
		_weaken(_place(at + Vector2(0.4 * (k % 2), 0.5 * (k / 2) - 0.5)))
	await _launch(FERRET, NECTAR, from, from + Vector2(live.attack_range, 0.0))
	await _frames(10)
	_check(_near(_squad._mixed.nectar, live.reap_max, 0.005), "al massimo +%d%%" % roundi(live.reap_max * 100.0), _squad._mixed.nectar)
	_squad._mixed._pour(-1, 0.0)
	await _clear()
	_alter(FERRET, NECTAR)
	_weaken(_place(at))
	await _launch(FERRET, NECTAR, from, from + Vector2(live.attack_range, 0.0))
	await _frames(10)
	_check(_time._hurry > 0.0 and _squad._mixed.nectar == 0.0, "alterazione: il Focus torna più in fretta", [_time._hurry, _time._hurry_left])
	await _frames(int(_live(FERRET, NECTAR).duration * 60.0) + 10)
	_check(_time._hurry == 0.0, "per qualche secondo", _time._hurry)
	await _clear()


# --- Crosswind ---

func _test_vento() -> void:
	var live: TechniqueData = _live(FERRET, WIND)
	await _launch(FERRET, WIND, _at(JELLY), _at(JELLY))
	await _frames(3)
	await _photo("vento_mostro")
	var elite: int = _elite(_at(JELLY) + Vector2(6.0, 0.0))
	var had: float = _health.life_of(JELLY)
	var hit: float = _health.max_life_of(JELLY) * 0.1
	_horde._mixed.elite_landed(_horde._elite_id[elite])
	for k: int in live.shield_hits:
		_health.on_monster_struck(JELLY, hit, null, true)
	await _frames(3)
	_check(_near(_health.life_of(JELLY), had, 0.01), "i primi %d colpi non fanno niente" % live.shield_hits, [had, _health.life_of(JELLY)])
	_check(_horde._status[elite] & Horde.STATUS_CONFUSED != 0, "chi li ha dati resta confuso", _horde._status[elite])
	_health.on_monster_struck(JELLY, hit, null, true)
	_check(_health.life_of(JELLY) < had - hit * 0.5, "il quarto passa", [had, _health.life_of(JELLY)])
	_health.on_squad_healed()
	await _clear()
	_tamer.on_heal_requested(1.0)
	await _launch(FERRET, WIND, _tamer_at(), _tamer_at())
	await _frames(3)
	var hp: int = _tamer.hp
	var i: int = _place(_tamer_at() + Vector2(0.5, 0.0))
	await _until(func() -> bool: return _horde._status[i] & Horde.STATUS_CONFUSED != 0, 300)
	await _photo("vento_domatore")
	_check(_horde._status[i] & Horde.STATUS_CONFUSED != 0 and _tamer.hp == hp, "sul domatore: chi lo tocca non lo ferisce e resta confuso", [_horde._status[i], hp, _tamer.hp])
	_tamer.on_heal_requested(1.0)
	await _frames(int(live.duration * 60.0))
	await _clear()
	_alter(FERRET, WIND)
	await _launch(FERRET, WIND, _at(FERRET), _at(FERRET))
	await _frames(3)
	await _photo("vento_tutti")
	var losses: Array = []
	for m: int in 3:
		had = _health.life_of(m)
		_health.on_monster_struck(m, hit, null, true)
		losses.append(_near(_health.life_of(m), had, 0.01))
		_health.on_monster_struck(m, hit, null, true)
		losses.append(_health.life_of(m) < had - 0.01)
	_check(losses.all(func(held: bool) -> bool: return held), "alterazione: tutti i mostri, un colpo a testa", losses)
	_health.on_squad_healed()
	await _clear()


# --- Jump Start ---

func _test_scossa() -> void:
	var live: TechniqueData = _live(FERRET, JUMP)
	_health._set_life(JELLY, _health.max_life_of(JELLY) * 0.4)
	await _launch(FERRET, JUMP, _at(JELLY), _at(JELLY))
	await _frames(3)
	_check(_near(_share(JELLY), 0.4 + live.heal_fraction, 0.01), "senza cariche è una cura piccola", _share(JELLY))
	await _ready_again(FERRET)
	_health._set_life(JELLY, _health.max_life_of(JELLY) * 0.4)
	var ids: PackedInt32Array = []
	for k: int in 3:
		ids.append(_place(_at(FERRET) + Vector2(2.0 + 0.7 * k, 0.5)))
		_charge(ids[k])
	var far: int = _place(_at(FERRET) + Vector2(live.takes_radius + 3.0, 0.0))
	_charge(far)
	var slot: int = _slot(JELLY, HIT)
	_squad._cooldown_left[slot] = 5.0
	await _launch(FERRET, JUMP, _at(JELLY), _at(JELLY))
	await _photo("scossa")
	await _frames(3)
	_check(_near(_share(JELLY), 0.4 + live.heal_fraction + live.takes_charge * 3.0, 0.01), "tre cariche: ognuna cura di più", _share(JELLY))
	_check(Array(ids).all(func(k: int) -> bool: return _horde._status[k] & Horde.STATUS_CHARGED == 0) and _horde._status[far] & Horde.STATUS_CHARGED != 0, "i vicini tornano normali, i lontani no")
	_check(_squad._cooldown_left[slot] < 5.0 - live.quickens + 0.05, "con tre le mosse di chi è curato sono pronte prima", [_squad._cooldown_left[slot], live.quickens])
	_health.on_squad_healed()
	await _clear()
	_health._set_life(JELLY, _health.max_life_of(JELLY) * 0.4)
	for k: int in 9:
		_charge(_place(_at(FERRET) + Vector2(1.5 + 0.4 * k, 1.0)))
	await _launch(FERRET, JUMP, _at(JELLY), _at(JELLY))
	await _frames(3)
	_check(_near(_share(JELLY), 0.4 + live.heal_fraction + live.takes_max, 0.01), "al massimo +%d%%" % roundi(live.takes_max * 100.0), _share(JELLY))
	var kept: int = range(_horde._count).filter(func(k: int) -> bool: return _horde._status[k] & Horde.STATUS_CHARGED != 0).size()
	_check(kept == 4, "e non ne prende più di quelle che servono", kept)
	await _clear()
	_tamer.take_damage(_tamer.data.max_hp * 0.5)
	var hp: int = _tamer.hp
	await _launch(FERRET, JUMP, _tamer_at(), _tamer_at())
	await _frames(3)
	_check(_near(float(_tamer.hp - hp) / _tamer.data.max_hp, live.heal_fraction, 0.02), "anche sul domatore", [hp, _tamer.hp])
	_tamer.on_heal_requested(1.0)
	await _clear()
	_alter(FERRET, JUMP)
	_health._set_life(JELLY, _health.max_life_of(JELLY) * 0.4)
	_squad._battery[BIRD] = 2
	await _launch(FERRET, JUMP, _at(JELLY), _at(JELLY))
	await _frames(3)
	_check(_squad._battery[BIRD] == 0 and _near(_share(JELLY), 0.4 + live.heal_fraction + live.takes_charge * 2.0, 0.01), "alterazione: prende anche le scintille dei compagni", [_squad._battery[BIRD], _share(JELLY)])
	_health.on_squad_healed()
	await _clear()


# --- Shrapnel ---

func _test_schegge() -> void:
	var live: TechniqueData = _live(FERRET, SHARDS)
	var at: Vector2 = _at(FERRET) + Vector2(5.0, 0.0)
	var i: int = _place(at)
	await _launch(FERRET, SHARDS, at, at)
	await _until(func() -> bool: return _horde._hp[i] < LIFE)
	await _frames(5)
	_check(_horde._hp[i] < LIFE and _combat._count_things() == 0 and _horde._status[i] & Horde.STATUS_ARMOR_BROKEN == 0, "con l'armatura intera è un colpo e basta", [_horde._hp[i], _combat._count_things()])
	await _clear()
	for k: int in 7:
		_crack(_place(at + Vector2(0.5 * (k % 3) - 0.5, 0.5 * (k / 3) - 0.5)))
	await _launch(FERRET, SHARDS, at, at)
	await _frames(15)
	await _photo("schegge")
	_check(_combat._count_things() == 5, "un mucchio per ognuno con l'armatura rotta, al massimo cinque", _combat._count_things())
	var still: int = _place(at)
	await _frames(30)
	_check(_horde._hp[still] == LIFE, "chi ci sta fermo sopra non si ferisce", _horde._hp[still])
	for k: int in 12:
		_horde._pos[still] += Vector2(0.1, 0.0)
		await _frames(2)
	_check(_horde._hp[still] < LIFE, "chi ci cammina sì", _horde._hp[still])
	await _launch(JELLY, WAVE, _at(JELLY), at)
	await _frames(60)
	_check(_combat._count_things() == 5, "l'onda di Flotsam le porta, e restano cinque", _combat._count_things())
	await _photo("schegge_portate")
	await _frames(int(live.shed_seconds * 60.0))
	_check(_combat._count_things() == 0, "dopo %.0f secondi spariscono" % live.shed_seconds, _combat._count_things())
	await _clear()
	_alter(FERRET, SHARDS)
	i = _place(at + Vector2(1.2, 0.0))
	_crack(i)
	var near: int = _place(at + Vector2(1.0 + live.radius, 0.0))
	await _launch(FERRET, SHARDS, at, at)
	await _frames(20)
	await _photo("schegge_volanti")
	_check(_combat._count_things() == 0 and _horde._hp[near] < LIFE, "alterazione: volano subito sui vicini", [_combat._count_things(), _horde._hp[near]])
	await _clear()


# --- Scapegoat ---

func _test_capro() -> void:
	var live: TechniqueData = _live(FERRET, GOAT)
	var at: Vector2 = _at(FERRET) + Vector2(6.0, 0.0)
	var goat: int = _place(at)
	var i: int = _place(at + Vector2(3.0, 0.0), LIFE, true)
	_horde._speed[i] = 2.0
	await _launch(FERRET, GOAT, at, at)
	await _frames(60)
	await _photo("capro")
	_check(_horde._status[goat] & Horde.STATUS_CORRUPTED != 0 and _horde._state[goat] == 0, "chi è segnato resta corrotto, senza ferirsi per il colpo", _horde._status[goat])
	_check(_horde._mixed.lured[i] == 1, "chi gli sta attorno va da lui", [_horde._mixed.lured[i], _horde._pos[i]])
	_check((_game.get_node("TargetMarks") as TargetMarks)._bait_quads[0].visible, "e un segno sopra la testa lo dice")
	await _until(func() -> bool: return _horde._hp[goat] < LIFE, 400)
	_check(_horde._hp[goat] < LIFE, "e lo attacca", _horde._hp[goat])
	_horde._hp[goat] = 1.0
	await _launch(JELLY, HIT, at, at)
	await _until(func() -> bool: return not _horde._mixed.baits_on, 200)
	await _frames(2)
	var left: int = _horde._count - 1
	_check(_horde._status[left] & Horde.STATUS_STUN != 0, "se cade, gli altri restano fermi a cercarlo", _horde._status[left])
	await _clear()
	var elite: int = _elite(at)
	i = _place(at + Vector2(2.0, 0.0), LIFE, true)
	await _ready_again(FERRET)
	await _launch(FERRET, GOAT, at, at)
	await _frames(20)
	_check(_horde._status[elite] & Horde.STATUS_CORRUPTED != 0 and _horde._mixed.lured[i] == 0, "un élite si corrompe e basta", [_horde._status[elite], _horde._mixed.lured[i]])
	await _clear()
	_alter(FERRET, GOAT)
	goat = _place(at)
	var other: int = _place(at + Vector2(1.5, 0.0), LIFE, true)
	_horde._speed[other] = 2.0
	await _launch(FERRET, GOAT, at, at)
	await _frames(20)
	_check(_horde._status[other] & Horde.STATUS_CORRUPTED != 0 and _horde._mixed.lured[goat] == 1 and _horde._mixed.lured[other] == 1, "alterazione: due, uno contro l'altro", [_horde._status[other], _horde._mixed.lured[goat], _horde._mixed.lured[other]])
	await _frames(int(live.bait_seconds * 60.0) + 30)
	_check(not _horde._mixed.baits_on, "dopo %.0f secondi finisce" % live.bait_seconds)
	await _clear()


# --- Le cinque di prima ---

func _test_morso() -> void:
	var from: Vector2 = _at(FERRET)
	var at: Vector2 = from + Vector2(1.5, 0.0)
	var i: int = _place(at)
	_burn(i)
	await _launch(FERRET, BITE, from, at)
	await _frames(10)
	await _photo("morso")
	_check(_horde._status[i] & Horde.STATUS_BURN == 0, "Chomp mangia lo stato", _horde._status[i])
	_check(_marked("fang") == [FERRET], "e un dente dice chi ce l'ha", _marked("fang"))
	var other: int = _place(at + Vector2(0.0, 4.0))
	var base: AttackInfo = AttackInfo.new(1.0, _live(FERRET, BITE).type, true)
	base.source = FERRET
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[other], _horde._pos[other], 0.5, base)
	_check(_horde._status[other] & Horde.STATUS_BURN != 0, "i suoi attacchi base adesso lo lasciano", _horde._status[other])
	await _frames(int(_live(FERRET, BITE).chews_seconds * 60.0) + 10)
	_check(_marked("fang").is_empty(), "poi finisce", _marked("fang"))
	await _clear()


func _test_masso() -> void:
	var at: Vector2 = _at(FERRET) + Vector2(5.0, 0.0)
	var i: int = _place(at)
	var next: int = _place(at + Vector2(5.0, 0.0))
	await _launch(FERRET, BOULDER, at, at)
	await _frames(90)
	_check(_horde._hp[i] < LIFE and _horde._hp[next] == LIFE, "Boulder Toss: di solito si ferma lì", [_horde._hp[i], _horde._hp[next]])
	await _ready_again(FERRET)
	_unbalance(i)
	_horde._pos[next] = at + (at - _at(FERRET)).normalized() * 5.0
	await _launch(FERRET, BOULDER, at, at)
	await _until(func() -> bool: return _horde._hp[next] < LIFE)
	await _photo("masso")
	_check(_horde._hp[next] < LIFE, "con uno sbilanciato nel mezzo rotola sul nemico dopo", _horde._hp[next])
	await _clear()


func _test_grazia() -> void:
	var at: Vector2 = _at(FERRET) + Vector2(4.0, 0.0)
	var i: int = _place(at)
	await _launch(FERRET, GRACE, at, at)
	await _frames(60)
	var usual: float = LIFE - _horde._hp[i]
	await _clear()
	i = _place(at)
	_horde._hp[i] = _horde._kind_max_hp[_horde._type[i]] * 0.2 + usual
	await _launch(FERRET, GRACE, at, at)
	await _frames(60)
	_check(_horde._count == 1 and _horde._hp[0] > 0.0, "Coup de Grâce: al 20% di vita non lo finisce", [_horde._count])
	await _clear()
	i = _place(at)
	_horde._hp[i] = _horde._kind_max_hp[_horde._type[i]] * 0.2 + usual
	_weaken(i)
	var near: int = _place(at + Vector2(1.5, 0.0))
	await _launch(FERRET, GRACE, at, at)
	await _until(func() -> bool: return _horde._count == 1)
	await _frames(3)
	_check(_horde._count == 1 and _horde._status[0] & Horde.STATUS_TERROR != 0, "se è indebolito sì, e i vicini si spaventano", [_horde._count, _horde._status[0], near])
	await _clear()


func _test_ariete() -> void:
	var from: Vector2 = _at(FERRET)
	var end: Vector2 = from + Vector2(7.0, 0.0)
	var i: int = _place(from + Vector2(2.0, 0.2), LIFE, true)
	var slow: int = _place(from + Vector2(3.0, -0.2), LIFE, true)
	_slow(slow)
	await _launch(FERRET, RAM, from, end)
	await _frames(50)
	await _photo("ariete")
	_check(absf(_horde._pos[i].y - from.y) > 1.0, "Battering Ram: chi non è lento va da parte", _horde._pos[i])
	_check(_horde._pos[slow].x > from.x + 6.0 and absf(_horde._pos[slow].y - from.y) < 1.0, "chi è lento lo porta fino in fondo", _horde._pos[slow])
	await _clear()


func _test_raggio() -> void:
	var from: Vector2 = _at(FERRET)
	var first: int = _place(from + Vector2(2.0, 0.0))
	var middle: int = _place(from + Vector2(5.0, 0.0))
	var last: int = _place(from + Vector2(9.0, 0.0))
	_burn(first)
	_slow(first)
	await _launch(FERRET, BEAM, from, from + Vector2(10.0, 0.0))
	await _frames(10)
	await _photo("raggio")
	var both: int = Horde.STATUS_BURN | Horde.STATUS_SLOW
	_check(_horde._status[last] & both == both and _horde._status[middle] & both == 0, "Eye Beam: gli stati del primo passano all'ultimo", [_horde._status[first], _horde._status[middle], _horde._status[last]])
	await _clear()


# --- Aiuti ---

func _elite(at: Vector2) -> int:
	_horde.on_elite_requested(_horde.enemy_types.filter(func(data: EnemyData) -> bool: return data.elite)[0])
	var i: int = _horde._count - 1
	_horde._pos[i] = at
	_horde._speed[i] = 0.0
	_horde._hp[i] = LIFE
	_horde._pin_left[i] = INF
	return i


func _marked_by(i: int, element: String) -> bool:
	return _horde._mark[i] == _horde._type_bit[load("res://data/types/%s.tres" % element)]


func _burn(i: int) -> void:
	_horde._status[i] |= Horde.STATUS_BURN
	_horde._burn_left[i] = 20.0
	_horde._burn_dps[i] = 1.0


func _slow(i: int) -> void:
	_horde._status[i] |= Horde.STATUS_SLOW
	_horde._slow_left[i] = 20.0


func _weaken(i: int) -> void:
	_horde._status[i] |= Horde.STATUS_WEAKENED
	_horde._weaken_left[i] = 20.0


func _charge(i: int) -> void:
	_horde._status[i] |= Horde.STATUS_CHARGED
	_horde._charge_left[i] = 20.0


func _crack(i: int) -> void:
	_horde._status[i] |= Horde.STATUS_ARMOR_BROKEN
	_horde._armor_left[i] = 20.0


func _unbalance(i: int) -> void:
	_horde._status[i] |= Horde.STATUS_UNBALANCED
	_horde._unbalance_left[i] = 20.0


func _clear() -> void:
	_combat._leaps.clear()
	await super._clear()
