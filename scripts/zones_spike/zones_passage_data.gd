class_name ZonesPassageData
extends Resource
## Un passaggio "Vai tu!" (docs/PIANO_OSTACOLI.md, sezione 4): un posto dove riesce ad
## andare solo chi è fatto in un certo modo. I file sono in data/zones_spike/passage_*.tres.

enum Kind { TUNNEL, BOULDER, LEDGE }

@export var kind: Kind = Kind.TUNNEL
@export var display_name: String = ""
@export var color: Color = Color.WHITE
## Chi ci riesce, per esteso e in due parole (per la mappa).
@export var who: String = ""
@export var short_who: String = ""
## La chiamata: "C'è un cunicolo" + da che parte.
@export var call: String = ""
## Gli stadi che ci riescono (0 = il primo); con needs_wings conta invece se vola o galleggia.
@export var from_stage: int = 0
@export var to_stage: int = 2
@export var needs_wings: bool = false
## Chi ci riesce a ogni stadio.
@export var always: Array[MonsterData] = []
## I nemici che ci stanno (sotto al masso).
@export var guards: int = 0


## Se questo mostro, a questo stadio, ci riesce.
func fits(monster: MonsterData, stage: int) -> bool:
	if monster == null:
		return false
	if always.has(monster):
		return true
	if needs_wings:
		if monster.stages.is_empty():
			return monster.floats
		# Chi vola o galleggia, e chi ha le ali anche se di solito cammina (la sfinge).
		return monster.stages[clampi(stage, 0, monster.stages.size() - 1)].floats \
			or monster.body_parts_at(stage).any(func(part: BodyPartData) -> bool: return part.part == TechniqueData.BodyPart.WINGS)
	return stage >= from_stage and stage <= to_stage


## I pezzi del simbolo, in un quadrato di lato 1 attorno allo zero: un arco, un masso in cima a
## una discesa, uno sperone con sopra un'ala.
func parts() -> Array[PackedVector2Array]:
	match kind:
		Kind.BOULDER:
			var rock: PackedVector2Array = PackedVector2Array()
			for n: int in 9:
				rock.append(Vector2(-0.18, -0.2) + Vector2.from_angle(n * TAU / 9.0) * (0.32 if n % 2 == 0 else 0.27))
			return [rock, PackedVector2Array([Vector2(-0.5, 0.14), Vector2(-0.1, 0.16), Vector2(0.52, 0.5), Vector2(-0.5, 0.5)])]
		Kind.LEDGE:
			return [PackedVector2Array([Vector2(-0.4, 0.08), Vector2(0.4, 0.08), Vector2(0.24, 0.24), Vector2(0.3, 0.5), Vector2(-0.3, 0.5), Vector2(-0.22, 0.24)]),
					PackedVector2Array([Vector2(-0.5, -0.5), Vector2(-0.16, -0.42), Vector2(0.0, -0.24), Vector2(0.16, -0.42), Vector2(0.5, -0.5), Vector2(0.2, -0.24), Vector2(0.0, -0.06), Vector2(-0.2, -0.24)])]
	var arch: PackedVector2Array = PackedVector2Array([Vector2(-0.48, 0.46)])
	for n: int in 9:
		arch.append(Vector2(0.0, 0.0) + Vector2.from_angle(PI + n * PI / 8.0) * 0.48)
	arch.append(Vector2(0.48, 0.46))
	arch.append(Vector2(0.24, 0.46))
	for n: int in 9:
		arch.append(Vector2(0.0, 0.04) + Vector2.from_angle(-n * PI / 8.0) * 0.24)
	arch.append(Vector2(-0.24, 0.46))
	return [arch]
