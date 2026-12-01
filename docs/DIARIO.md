# Diario di lavoro

Una voce per ogni compito: data, cosa è stato fatto, cosa resta aperto.

## 2026-12-01 — Fase 0, passo 0: scheletro del progetto

- Fatto: progetto Godot 4.7 (renderer Compatibility), cartelle di `CLAUDE.md`, `docs/DESIGN.md`, scena `scenes/main.tscn` ancora vuota.
- Aperto: nell'export del design mancano i diagrammi (ciclo dei tipi, zone, ciclo di combattimento, piano a 4 fasi con i gate). I gate delle fasi 1-3 vanno riscritti a parole prima della fase 1.
- Prossimo: passo 1, arena, camera e domatore.

## 2026-12-01 — Fase 0, passo 1: arena, camera e domatore

- Fatto: pavimento a griglia di 200×200 unità, domatore (capsula bianca) che si muove con WASD e si ferma al bordo, camera fissa in diagonale che lo segue. Angolo, distanza e apertura della camera sono in `data/config/camera.tres`; HP e velocità del domatore in `data/config/tamer.tres`; lato dell'arena in `data/config/arena.tres`. Scena di prova: `scenes/tests/test_tamer.tscn`.
- Verificato da riga di comando: nessun errore di script, velocità 6 unità/s, schermo largo 24 unità al centro (32 in alto, 19 in basso, perché la camera è prospettica).
- Aperto: gli HP del domatore esistono ma non si vedono ancora (l'overlay arriva al passo 2). I numeri di domatore, arena e camera sono proposte iniziali, non vengono dal design.
- Prossimo: passo 2, sistema Tempo e overlay di debug.
