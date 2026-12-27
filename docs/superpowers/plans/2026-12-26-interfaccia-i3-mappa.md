# Interfaccia I3: la Mappa

**Spec:** `docs/superpowers/specs/2026-12-26-interfaccia-brughiera-design.md` ("La mappa"), bozzetto `docs/bozze/interfaccia/5_mappa.jpg`.
**Via libera di Davide:** 2026-12-26, "Va bene, fai I3".

## Cosa fa

M (o "Mappa" dalla pausa) ferma il gioco e apre un plastico della brughiera vera visto di sbieco. Ogni luogo è una miniatura sulla sua zolla: occhi rossi se è dei nemici, verde se è libero. A destra si legge tutto di ciò che si guarda. WASD sposta lo sguardo, Tab cambia gruppo (luoghi, in giro, cimeli), il mouse guarda qualunque cosa, Esc o M richiude.

## Pezzi

| File | Compito |
|---|---|
| `scripts/zones_spike/zones_map_bake.gd`, `scenes/tests/moor_map_bake.tscn` | fotografa la brughiera vera: tavolo, e ogni luogo nemico e libero |
| `tools/moor_map.py` | lancia le foto, ritaglia zolle e tavolo, scrive `art/moor/map/` e `data/zones_spike/map_art.tres` |
| `scripts/zones_spike/zones_map_config.gd`, `data/config/zones_map.tres` | misure e tempi (camera del plastico compresa: la usano forno e gioco) |
| `scripts/zones_spike/zones_map_state.gd` | quello che la mappa sa, riempito dai segnali |
| `scripts/zones_spike/zones_map_thing.gd` | una cosa che si può guardare: dov'è, come si chiama, cosa se ne legge |
| `scripts/zones_spike/zones_map_facts.gd` | dallo stato all'elenco delle cose |
| `scripts/zones_spike/zones_map_names.gd` | dove stanno i nomi senza coprirsi |
| `scripts/zones_spike/zones_map_board.gd` | il plastico |
| `scripts/zones_spike/zones_map_page.gd` | la colonna a destra |
| `scripts/zones_spike/zones_map.gd` | il nodo: segnali, apertura, tasti, mouse |
| `scripts/zones_spike/zones_map_checks.gd`, `scenes/tests/test_zones_map.tscn` | la prova |

Cambiano `pause_menu.gd` (M diretta), `zones_hud.gd` (perde la mappa vecchia; il radar resta suo), chi ascoltava `map_toggled`, `tools/moor_scene.py`.

## Regole

- Il gioco è fermo davvero, quindi l'interfaccia della partita è nascosta come nella pausa.
- Nessuna informazione della mappa vecchia va persa: la prova la cerca una per una.
- Un'informazione nuova è una riga di `ZonesMapFacts`, mai una scritta disegnata a parte.
- La mappa svela del boss solo quello che dice `Sight`.

## Scelte di Claude

- I cimeli per ora restano qui, terzo gruppo di Tab, finché I5 non dà loro la loro pagina.
- Quello che resta in giro è in segni d'osso, come nel bozzetto; il colore resta a evento, temporale, quarto e chi marcia.
- Se una cosa finita (attività fatta) resta sulla mappa è solo spenta, e non si guarda.
- M mentre non si può mettere in pausa (Focus, raffica, scelte) non fa niente, come Esc.

## Passi

- [x] 1. Forno: tavolo e miniature
- [x] 2. Stato, cose e nomi, con la prova (senza schermo)
- [x] 3. Plastico, colonna, tasti e mouse
- [x] 4. Pausa, collegamenti, via la mappa vecchia; prove esistenti adattate
- [x] 5. Foto e filmato contro il bozzetto
- [x] 6. Tutte le prove toccate, revisione
- [x] 7. CLAUDE.md, diario, commit, PR
