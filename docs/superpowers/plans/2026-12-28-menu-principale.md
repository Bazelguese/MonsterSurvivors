# Menù principale e caricamenti: piano

**Obiettivo:** `docs/superpowers/specs/2026-12-28-menu-principale-design.md`.

**Come è fatto:** `LoadingScreen` (`scripts/ui/loading_screen.gd`, `scenes/loading_screen.tscn`) si attacca alla radice, copre, legge la scena in sottofondo, la mette al posto di quella di prima tenendo il gioco in pausa, aspetta `ShaderWarmup`, si toglie. `TitleScreen` (`scripts/ui/title_screen.gd`, `scenes/title.tscn`) è la scena d'avvio. Sfondo comune `DuskBackdrop`. Numeri e modalità in `data/config/title.tres` e `loading.tres`.

- [ ] 1. **Musica che continua** (`sounds.gd`): `play_music` riprende da dov'era se un'altra copia la sta suonando o l'ha appena lasciata.
- [ ] 2. **`ShaderWarmup`**: `progressed(share)` e `hurry(per_frame)`.
- [ ] 3. **`LoadingScreen`**: `travel(da, scena, nome)` e `prepare(scena)`; senza schermo legge tutto d'un colpo, così le prove a passo fisso non cambiano.
- [ ] 4. **`TitleScreen`** con le due pagine, il boss letto in sottofondo, le opzioni della pausa (`PauseMenu.open_options`).
- [ ] 5. **Ritorni**: `SquadSelect` perde l'elenco delle prove e Esc va al titolo; pausa, fine partita, duello di prova, hub, vetrina.
- [ ] 6. **Prove**: `test_title.tscn` nuova; `test_start_scene`, `test_squad_screen`, `test_pause_menu`, `test_end_screen`, `test_collection`, `test_collection_tour`, `test_hub`, `test_shader_warmup`, `test_zones_checks --only=trip`.
- [ ] 7. Foto e filmato, `CLAUDE.md`, `DESIGN.md`, `DIARIO.md`, PR.
