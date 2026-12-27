# Boss in 3D, passo B3: nel duello

**Scopo:** il corpo nuovo sta nel duello al posto dello sprite: aspetta, viene colpito, va a terra, si infuria, perde; targa e ritratti sono suoi. Attacchi e allarme sono B4, la tana B5.

**Progetto:** `docs/superpowers/specs/2026-12-26-boss-3d-design.md` (decisioni di Davide comprese).

## Regole
- Nessun numero del duello cambia. Con `BossData.bodies` spento il duello è quello di prima, e le sue prove passano uguali.
- Mai un `if` sul nome del boss: corpo, nome e ritratto stanno in `BossBodyData`, campo `body` di `BossData`.
- Il corpo va col tempo della scena (`speed * drag`), mai con quello del motore.

## Pezzi
1. **Forno.** Nel tessuto ogni occhio della gabbia ha il suo posto nella fila in cui si spegne (alfa 40, 48, ... 88). In `die` la massa esce dalla gabbia dopo il crollo e scivola a terra davanti.
2. **`BossModel`.** Shader con lampo, tinta, sparizione, luci degli effetti, occhi accesi; `cage_gone` (massa che si disfa), `eyes_out` (occhi spenti, in fila), polvere viola (`BossDust`, un MultiMesh mosso dallo shader). Una foto per i ritratti.
3. **`BossBodyData`** (scena, nome, nome in mezzo a una frase, altezza, ritratto) e `BossData.title()`, `shown_body()`.
4. **`DuelBoss`** (lo sprite di oggi: corruzione e occhi escono da `DuelStage`) e **`DuelBossBody`** (il corpo). Il regista chiede a loro: `go_down`, `slump`, `roar`, `enrage`, `perish`, `light_eyes`, `eyes_point`, `eyes_boxes`, `eyes_seen`, `body_box`.
5. **Targa, annunci, roccaforti:** `title()` al posto di `display_name`; `ZonesReveal` dà la sagoma finché non si sa chi è.
6. **Per guardarlo:** nel duello di prova (tasto B) Tab, dopo i quattro, arriva a lui.

## Prove
- `scenes/tests/test_duel_boss_body.tscn`: sta al suo posto e guarda la squadra; colpito; a terra e su; metà vita (faccia aperta che resta); fermo d'impatto; vittoria (massa fuori, occhi in fila, corpo che resta); targa; occhi mai coperti con 2, 3, 4 mostri; `--shots=`, `--tour`.
- Tutte le `test_duel_*` col corpo spento (niente è cambiato) e acceso (`--body`).
- `test_zones_checks -- --only=boss` coi due modi.

## Da guardare con attenzione
- Un colpo mentre è già a terra non lo deve rimettere in piedi.
- Metà vita mentre è a terra, e vittoria mentre è a terra o mentre si infuria.
- Invio che salta l'entrata.
- Il duello che comincia col boss già a terra (dopo il gigante).
- Un secondo duello nella stessa seduta: volto chiuso, occhi accesi.
