# Segni a terra: piano

**Goal:** i segni dei colpi in arrivo come li ha scelti Davide, nel gioco vero.

**Architecture:** uno shader (`danger_mark`) disegna forma, interno e bordo; `MarkLook` (dati) dice come; `GroundMark` è un segno posato a terra. Lo usano `EliteTelegraphs` e `ZonesTrickView`.

**Spec:** `docs/superpowers/specs/2026-12-28-segni-a-terra-design.md`

## Global Constraints
- Il segno si vede solo dentro l'area di `EliteAttacks.inside` (tolleranza 0,1).
- Niente numeri d'aspetto negli script: stanno in `data/marks/*.tres`.
- `moor_mark` resta per l'ombra della madre e per l'eco della mira.

## Review Focus
- Cerchi piccoli (colpi sparsi degli élite): l'alone non deve riempirli tutti.
- Più aree insieme e aree che spariscono: niente segni rimasti accesi.
- Un segno sul pendio non entra nel terreno.
- Il segno del boss e quello di una trappola insieme: ognuno col suo aspetto.
- Il domatore dentro il segno: la sua luce resta visibile.

### Task 1: `GroundMark`, `MarkLook`, shader
Files: `shaders/danger_mark.gdshader`, `scripts/resources/mark_look.gd`, `scripts/ui/ground_mark.gd`, `data/marks/{boss,elite,place}.tres`, `data/config/shader_warmup.tres`; prova `scenes/tests/test_ground_marks.tscn`.
Produces: `GroundMark.make(look: MarkLook, terrain: TerrainData) -> GroundMark`; `lay(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, share: float, harms: bool, clock: float, hole: float = 0.0, sweep: float = 0.0)` (size come in `EliteAttacks.inside`); `triangles() -> PackedVector3Array`.
- [ ] Prova: dall'alto, per ogni aspetto e forma, i pixel accesi stanno dentro l'area e il bordo si vede tutto attorno. Fallisce, poi passa.

### Task 2: élite
Files: `scripts/ui/elite_telegraphs.gd`, `scenes/elite_telegraphs.tscn`, `elite_attacks_config.gd` e `.tres` (via i campi non più usati, `telegraph_color` rosso), prove `elite_attacks_test.gd`, `hills_marks_test.gd`.
- [ ] `test_elite_attacks`, `test_terrain_marks`, `test_ground_marks` passano.

### Task 3: brughiera
Files: `ZonesTricks.Mark.is_boss`, `zones_giant.gd`, `zones_trick_view.gd`, `tools/moor_scene.py`, `scenes/moor.tscn`, `zones_checks.gd`.
- [ ] `test_zones_checks` gruppi giant, blows, surface, tricks, tricks_new, storm, errands; foto prima e dopo.

### Task 4: `CLAUDE.md`, `docs/DESIGN.md` (solo la decisione), `docs/DIARIO.md`, video.
