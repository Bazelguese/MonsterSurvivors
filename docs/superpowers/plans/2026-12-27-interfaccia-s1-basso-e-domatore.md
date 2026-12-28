# Lo smalto, S1: il basso e il domatore

**Spec:** `docs/superpowers/specs/2026-12-27-interfaccia-smalto-design.md`, bozzetti in `docs/bozze/interfaccia/15_mentre_giochi/`.
**Via libera di Davide:** 2026-12-27, "Approvo, fai S1".

## Pezzi

| File | Compito |
|---|---|
| `shaders/enamel.gdshader`, `shaders/enamel_ink.gdshader` | lastre, gemme, raggi, stoffa a pixel grossi; la scritta scura sul pieno e chiara sul vuoto |
| `scripts/ui/enamel_sheet.gd` (`EnamelSheet`) | il foglio: ogni pezzo è una riga di una texture, un materiale solo |
| `scripts/ui/enamel.gd` (`Enamel`), `data/config/enamel.tres` | tavolozze, carattere, scritte, musi |
| `scripts/ui/tamer_medal.gd` (`TamerMedal`) | il domatore, al posto dello spicchio di destra |
| `scripts/ui/reserve_strip.gd` | la riserva a gemme, al posto dello spicchio di sinistra |
| `scripts/ui/hud_strip.gd`, `scripts/ui/all_out_badge.gd` | la squadra e l'All-Out |
| `scripts/ui/hud.gd` | riempie i pezzi; scheda di Tab; filo dell'esperienza |
| campo `face_rect` di `StageData` | dove sta il muso in ogni disegno |

## Regole (scelte di Claude, dove la spec non dice)

- **Convivenza col vecchio fino a S2:** radar già a destra, orologio alla sua sinistra, avvisi sotto al radar, condizioni sotto al domatore, il centro spostato di 160 pixel.
- **Nel Focus** resta il medaglione, senza livello e riserva; i tasti si leggono nella banda nera in basso.
- **Mentre si sceglie** la squadra si rimpicciolisce (0,62), All-Out e domatore se ne vanno.
- **Con Tab** ogni numero ha il suo massimo e si apre la scheda dei mostri.
- Si riscolpisce solo quando cambia quello che si vede.

## Passi

- [x] Attrezzi e vetrina (`test_enamel`)
- [x] Medaglione, riserva, squadra, All-Out, esperienza nel gioco
- [x] Scheda di Tab
- [x] Prove aggiornate
- [x] Partite automatiche intere coi menu (arena, canyon, brughiera)
- [x] Giudizio di Davide (2026-12-27: "Va bene, fai S2")
