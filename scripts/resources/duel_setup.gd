class_name DuelSetup
extends Resource
## La "fotografia" della squadra che la partita consegna al duello col boss.
## Nel passo D1 è scritta a mano in data/duel/.

## Contro chi (vuoto = il boss della scena del duello).
@export var boss: BossData
@export var fighters: Array[DuelFighter] = []
## Chi è in riserva: può entrare con l'ordine "Cambia" (docs/PIANO_CAMBIO_DUELLO.md).
@export var reserve: Array[DuelFighter] = []
## Squadra scritta a mano: il livello dei suoi mostri. Le loro statistiche si ricavano da
## qui (DuelFighter.grown) invece che dai numeri scritti. 0 = i numeri scritti.
@export var level: int = 0
@export var tamer_hp: int = 0
@export var tamer_max_hp: int = 0
## Il Focus con cui si arriva.
@export var focus: float = 0.0
## Quanto Focus massimo ha in più di quello del duello (un premio della mappa delle zone).
@export var focus_bonus: float = 0.0
## La carica dell'All-Out con cui si arriva.
@export var all_out_charge: float = 0.0
## La classe del domatore: porta il suo ordine (vuota = DuelConfig.default_class).
@export var tamer_class: ClassData
## Cosa indossa il domatore (vuoto = gli abiti della classe).
@export var tamer_look: TamerLook
## Quanto è forte il boss rispetto ai suoi dati: vita e danno (la mappa delle zone,
## dove cresce col tempo; altrove 1).
@export var boss_life_multiplier: float = 1.0
@export var boss_damage_multiplier: float = 1.0
## Il boss comincia già a terra (è appena caduto nella tana, mappa delle zone).
@export var boss_starts_down: bool = false
## Il duello riparte dagli occhi del boss, dov'è finita la scena in cui cade (ZonesEntrance), e l'ultima
## cosa che si vedeva lì (null = non c'è, per esempio senza schermo).
var opens_on_eyes: bool = false
var last_frame: Texture2D
## Quanti colpi di Squilibrio ha già preso, appena è in piedi (le roccaforti liberate).
@export var boss_notches: int = 0
## Quanto più piano si stringono gli anelli, e quanto è più larga la finestra per premere
## (la vena degli occhi, mappa delle zone; altrove 1).
@export var ring_ease: float = 1.0
## Le altre vene spezzate: l'elemento a cui il boss non resiste più (vena del guscio), se
## sotto metà vita resta agli attacchi di prima (collera), se salta il primo turno in cui
## attaccherebbe (sonno).
@export var boss_bare_to: TypeData
@export var boss_stays_calm: bool = false
@export var boss_sleeps: bool = false
## I cimeli presi nella mappa delle zone (DuelRelics), e quello che serve loro: il segno
## scelto per il boss, le roccaforti libere, le creature dei branchi salvati.
@export var relics: Array[RelicData] = []
@export var relic_mark: TypeData
@export var relic_freed: int = 0
@export var relic_pack: int = 0
## La scena in cui si torna finito il duello (vuoto = quella di gioco).
@export_file("*.tscn") var back_scene: String = ""


## La stessa squadra per la classe: tanti mostri quanti ne porta in campo, dai primi.
func for_class(tamer: ClassData) -> DuelSetup:
	var out: DuelSetup = duplicate() as DuelSetup
	out.tamer_class = tamer
	if tamer != null and tamer.field_monsters > 0:
		out.fighters = fighters.slice(0, tamer.field_monsters)
	return out


## La stessa squadra con una delle tre passive di ogni mostro (2 = la nascosta): per le
## squadre di prova.
func with_passives(which: int) -> DuelSetup:
	var out: DuelSetup = duplicate() as DuelSetup
	out.fighters = _with_passive(fighters, which)
	out.reserve = _with_passive(reserve, which)
	return out


static func _with_passive(list: Array[DuelFighter], which: int) -> Array[DuelFighter]:
	var out: Array[DuelFighter] = []
	for fighter: DuelFighter in list:
		var one: DuelFighter = fighter.duplicate() as DuelFighter
		var all: Array[PassiveData] = one.monster.all_passives()
		one.passive = all[which] if which >= 0 and which < all.size() else null
		out.append(one)
	return out


## La squadra pronta per il duello: con un livello, le statistiche di mostri veri.
func grown(stats: MonsterStatsConfig) -> DuelSetup:
	if level <= 0 or stats == null:
		return self
	var out: DuelSetup = duplicate() as DuelSetup
	var all: Array[DuelFighter] = []
	for fighter: DuelFighter in fighters:
		all.append(fighter.grown(stats, level))
	out.fighters = all
	var outside: Array[DuelFighter] = []
	for fighter: DuelFighter in reserve:
		outside.append(fighter.grown(stats, level))
	out.reserve = outside
	out.level = 0
	return out
