# Il Coro, passo C1: il corpo

> Lo esegue Claude in questa sessione (superpowers:executing-plans). Progetto: `docs/superpowers/specs/2026-12-27-boss-coro-design.md`.

**Scopo:** stoffa e maschere leggere, il volto grande fermo, in una vetrina dove girargli attorno mentre le facce ti seguono. Il gioco non cambia.

**Come:** la stoffa è un tubo con 30 ossa, messe in fila lungo una linea a ogni fotogramma. Le maschere sono la stessa forma ripetuta (un `MultiMesh`), ognuna con posto, bocca, occhi e colore suoi. Bocca disegnata dallo shader, così si apre in modo continuo.

## Vincoli
- Solo file nuovi: niente `if` o modifiche nei file del gioco, in `model_core.py` o nella chat de L'ultimo domatore.
- Occhi sempre rossi. Niente sangue. Tempo di chi lo usa, mai `TIME` né `Engine.time_scale`. Numeri nei dati.
- Una maschera al massimo 90 triangoli (fatta: 70); prima metà al massimo 5.000 in tutto, col volto al massimo 10.500.

## Cose che potrebbero andare storte (ognuna ha il suo controllo)
- Giri la camera di colpo dietro di lui: le maschere scivolano senza passare dentro la stoffa.
- Lo guardi da molto in alto o da vicino: le facce restano voltate verso di te.
- Il gioco è fermo (velocità 0): non si muove niente.
- Cambi bersaglio: tutte pronte, una in ritardo, che poi arriva.
- Le maschere si infilano una nell'altra, o sotto terra.

## Lavori
1. **Forno** `tools/choir_model.py` (`--check`, `--preview <cartella>`) → `art/choir/`: `sheath.glb/.png`, `mask.glb/.png`. Controlli: triangoli, faccia davanti al suo retro, tessuti pieni, due sfornate uguali.
2. **Corpo** `ChoirModel` (`scripts/systems/choir_model.gd`, `scenes/choir_model.tscn`), numeri `ChoirModelConfig` (`data/config/choir_model.tres`), shader `choir_body`, `choir_mask`, `choir_shadow`. Interfaccia per i passi dopo: `see_from(occhio)`, `watch(punto)`, `watch_viewer()`, `set_form(BODY|FACE)`, `set_expression(CALM|GAPE|SMILE)`, `open_mouths(quanto)`, `mark(colore)`, `eyes()`, `triangles()`, `on_sim_speed_changed(v)`, `advance(secondi)`.
3. **Vetrina** `scenes/tests/test_choir_model.tscn` (`scripts/ui/choir_model_test.gd`): radura del duello, squadra davanti per la misura, fps a schermo. `--check`, `--shots=<cartella>`, `--tour`.
4. Guardarlo nel motore (vicino, lontano, dall'alto, di lato, volto), correggere, foto e video per Davide, diario, CLAUDE.md.
